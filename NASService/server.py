#!/usr/bin/env python3
"""night-shift-bridge HTTP server + diff-only APNs poller.

Fixed allowlisted routes only — never accepts arbitrary shell commands.
Bind behind an HTTPS reverse proxy (127.0.0.1:8787 on host).
"""

from __future__ import annotations

import json
import sys
import threading
import time
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from typing import Any

from bridge_core import (
    APNsClient,
    BridgeAuthorizer,
    BridgeConfig,
    DockerSocketClient,
    HomeAssistantClient,
    StateEvaluator,
    TokenStore,
    parse_ha_climate_state,
    parse_ha_light_state,
    parse_ha_spotify_state,
)


class BridgeRuntime:
    def __init__(self, config: BridgeConfig) -> None:
        self.config = config
        self.authorizer = BridgeAuthorizer(config)
        self.tokens = TokenStore(config.token_store_path)
        self.apns = APNsClient(config)
        self.ha = HomeAssistantClient(config)
        self.docker = DockerSocketClient(config, self.authorizer)
        self._last_pushed_state: dict[str, Any] | None = None
        self._lock = threading.Lock()

    def collect_status(self) -> dict[str, Any]:
        music = parse_ha_spotify_state(self.ha.get_entity_state(self.config.ha_spotify_entity_id))
        lights = parse_ha_light_state(self.ha.get_entity_state(self.config.ha_light_entity_id))
        ac = parse_ha_climate_state(self.ha.get_entity_state(self.config.ha_climate_entity_id))
        containers = self.docker.list_allowed_statuses()
        return StateEvaluator.build_status_snapshot(
            music=music,
            lights=lights,
            ac=ac,
            containers=containers,
        )

    def poll_once(self) -> None:
        snapshot = self.collect_status()
        next_state = StateEvaluator.evaluate_island_state(snapshot)
        with self._lock:
            should_send = StateEvaluator.should_push(self._last_pushed_state, next_state)
        if not should_send or not self.apns.is_configured:
            return

        saved_tokens = self.tokens.load()
        activity_token = saved_tokens.get("activityPushToken")
        start_token = saved_tokens.get("pushToStartToken")

        sent = False
        if activity_token:
            ok, status = self.apns.send(token=activity_token, mode="update", content_state=next_state)
            print(f"[poll] APNs update status={status} ok={ok}", flush=True)
            sent = ok
        if not sent and start_token:
            ok, status = self.apns.send(token=start_token, mode="start", content_state=next_state)
            print(f"[poll] APNs start status={status} ok={ok}", flush=True)
            sent = ok

        if sent:
            with self._lock:
                self._last_pushed_state = next_state


def make_handler(runtime: BridgeRuntime) -> type[BaseHTTPRequestHandler]:
    class Handler(BaseHTTPRequestHandler):
        def log_message(self, fmt: str, *args: Any) -> None:
            # Intentionally omit request bodies/headers from logs.
            sys.stdout.write(f"[http] {self.command} {self.path} -> {fmt % args}\n")
            sys.stdout.flush()

        def _send_json(self, status: int, body: dict[str, Any]) -> None:
            raw = json.dumps(body).encode("utf-8")
            self.send_response(status)
            self.send_header("Content-Type", "application/json")
            self.send_header("Content-Length", str(len(raw)))
            self.end_headers()
            self.wfile.write(raw)

        def _read_json(self) -> dict[str, Any]:
            try:
                length = int(self.headers.get("Content-Length", "0"))
            except ValueError:
                return {}
            if length <= 0 or length > 8192:
                return {}
            raw = self.rfile.read(length)
            try:
                parsed = json.loads(raw.decode("utf-8"))
                return parsed if isinstance(parsed, dict) else {}
            except (UnicodeDecodeError, json.JSONDecodeError):
                return {}

        def _check_auth(self) -> bool:
            if runtime.authorizer.is_authorized(
                self.headers.get("Authorization"),
                self.headers.get("X-NightShift-Key"),
            ):
                return True
            self._send_json(401, {"error": "Unauthorized"})
            return False

        def do_GET(self) -> None:  # noqa: N802
            if self.path == "/health":
                self._send_json(200, {"ok": True})
                return
            if self.path == "/status":
                if not self._check_auth():
                    return
                self._send_json(200, runtime.collect_status())
                return
            self._send_json(404, {"error": "Not found"})

        def do_POST(self) -> None:  # noqa: N802
            if not self._check_auth():
                return

            if self.path == "/tokens":
                body = self._read_json()
                runtime.tokens.update(
                    activity_token=body.get("activityPushToken"),
                    push_to_start_token=body.get("pushToStartToken"),
                )
                self._send_json(200, {"ok": True, "message": "Tokens synced."})
                return

            if self.path == "/action/next-song":
                try:
                    ok, msg = runtime.ha.next_spotify_track()
                    self._send_json(200 if ok else 400, {"ok": ok, "message": msg})
                except Exception as exc:
                    self._send_json(502, {"ok": False, "message": str(exc)[:120]})
                return

            if self.path == "/action/lights":
                try:
                    ok, msg = runtime.ha.toggle_lights()
                    self._send_json(200 if ok else 400, {"ok": ok, "message": msg})
                except Exception as exc:
                    self._send_json(502, {"ok": False, "message": str(exc)[:120]})
                return

            if self.path == "/action/ac-toggle":
                try:
                    ok, msg = runtime.ha.toggle_ac()
                    self._send_json(200 if ok else 400, {"ok": ok, "message": msg})
                except Exception as exc:
                    self._send_json(502, {"ok": False, "message": str(exc)[:120]})
                return

            if self.path == "/action/restart-container":
                body = self._read_json()
                name = str(body.get("container", "")).strip()
                ok, code, msg = runtime.docker.restart_container(name)
                self._send_json(code, {"ok": ok, "message": msg})
                return

            self._send_json(404, {"error": "Not found"})

    return Handler


def poller_loop(runtime: BridgeRuntime, stop_event: threading.Event) -> None:
    while not stop_event.is_set():
        try:
            runtime.poll_once()
        except Exception as exc:
            print(f"[poll] error: {exc}", flush=True)
        stop_event.wait(runtime.config.poll_interval_seconds)


def main() -> int:
    config = BridgeConfig.from_env()
    if not config.device_secret:
        print("WARNING: BRIDGE_DEVICE_SECRET is empty — all authenticated endpoints will return 401.", flush=True)
    runtime = BridgeRuntime(config)
    stop_event = threading.Event()
    thread = threading.Thread(target=poller_loop, args=(runtime, stop_event), daemon=True)
    thread.start()

    server = ThreadingHTTPServer(("0.0.0.0", 8787), make_handler(runtime))
    print("night-shift-bridge listening on 0.0.0.0:8787", flush=True)
    try:
        server.serve_forever()
    except KeyboardInterrupt:
        stop_event.set()
        server.server_close()
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
