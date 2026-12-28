"""Core logic for night-shift-bridge (pure Python 3 standard library).

Never logs private keys, JWT bearer tokens, APNs device tokens, or HA tokens.
"""

from __future__ import annotations

import base64
import dataclasses
import hmac
import http.client
import json
import os
import re
import socket
import subprocess
import tempfile
import threading
import time
import urllib.error
import urllib.parse
import urllib.request
from typing import Any

SAFE_CONTAINER_RE = re.compile(r"^[A-Za-z0-9][A-Za-z0-9_.-]{0,127}$")
HEX_TOKEN_RE = re.compile(r"^[0-9a-fA-F]{32,512}$")


def b64url(data: bytes) -> str:
    return base64.urlsafe_b64encode(data).rstrip(b"=").decode("ascii")


def der_to_raw_rs(der: bytes) -> bytes:
    if len(der) < 8 or der[0] != 0x30:
        raise ValueError("Unexpected DER sequence header from openssl")
    idx = 2 if der[1] < 0x80 else 2 + (der[1] & 0x7F)
    if der[idx] != 0x02:
        raise ValueError("Expected ASN.1 INTEGER for r")
    r_len = der[idx + 1]
    r = int.from_bytes(der[idx + 2 : idx + 2 + r_len], "big")
    idx = idx + 2 + r_len
    if der[idx] != 0x02:
        raise ValueError("Expected ASN.1 INTEGER for s")
    s_len = der[idx + 1]
    s = int.from_bytes(der[idx + 2 : idx + 2 + s_len], "big")
    return r.to_bytes(32, "big") + s.to_bytes(32, "big")


@dataclasses.dataclass(frozen=True)
class BridgeConfig:
    device_secret: str = ""
    apns_key_path: str = "/run/secrets/apns.p8"
    apns_key_id: str = ""
    apns_team_id: str = ""
    apns_bundle_id: str = "dev.nyxnightshift.app"
    apns_sandbox: bool = False
    ha_base_url: str = ""
    ha_token: str = ""
    ha_spotify_entity_id: str = ""
    ha_light_entity_id: str = ""
    ha_light_domain: str = "light"
    ha_light_service: str = "toggle"
    ha_climate_entity_id: str = ""
    docker_socket_path: str = "/var/run/docker.sock"
    allowed_containers: tuple[str, ...] = ()
    token_store_path: str = "/data/tokens.json"
    poll_interval_seconds: int = 20

    @classmethod
    def from_env(cls, env: dict[str, str] | None = None) -> "BridgeConfig":
        src = os.environ if env is None else env
        raw_containers = src.get("ALLOWED_CONTAINERS", "")
        containers = tuple(
            name.strip()
            for name in raw_containers.split(",")
            if name.strip() and SAFE_CONTAINER_RE.match(name.strip())
        )
        poll_raw = src.get("POLL_INTERVAL_SECONDS", "20").strip()
        try:
            poll_interval = max(10, min(300, int(poll_raw)))
        except ValueError:
            poll_interval = 20

        return cls(
            device_secret=src.get("BRIDGE_DEVICE_SECRET", "").strip(),
            apns_key_path=src.get("APNS_KEY_PATH", "/run/secrets/apns.p8").strip(),
            apns_key_id=src.get("APNS_KEY_ID", "").strip(),
            apns_team_id=src.get("APNS_TEAM_ID", "").strip(),
            apns_bundle_id=src.get("APNS_BUNDLE_ID", "dev.nyxnightshift.app").strip(),
            apns_sandbox=src.get("APNS_SANDBOX", "false").strip().lower() in {"1", "true", "yes"},
            ha_base_url=src.get("HA_BASE_URL", "").strip().rstrip("/"),
            ha_token=src.get("HA_TOKEN", "").strip(),
            ha_spotify_entity_id=src.get("HA_SPOTIFY_ENTITY_ID", "").strip(),
            ha_light_entity_id=src.get("HA_LIGHT_ENTITY_ID", "").strip(),
            ha_light_domain=src.get("HA_LIGHT_DOMAIN", "light").strip() or "light",
            ha_light_service=src.get("HA_LIGHT_SERVICE", "toggle").strip() or "toggle",
            ha_climate_entity_id=src.get("HA_CLIMATE_ENTITY_ID", "").strip(),
            docker_socket_path=src.get("DOCKER_SOCKET_PATH", "/var/run/docker.sock").strip(),
            allowed_containers=containers,
            token_store_path=src.get("TOKEN_STORE_PATH", "/data/tokens.json").strip(),
            poll_interval_seconds=poll_interval,
        )


class BridgeAuthorizer:
    def __init__(self, config: BridgeConfig) -> None:
        self._config = config

    def is_authorized(self, auth_header: str | None, api_key_header: str | None) -> bool:
        secret = self._config.device_secret
        if not secret:
            return False
        candidate = ""
        if auth_header and auth_header.lower().startswith("bearer "):
            candidate = auth_header[7:].strip()
        elif api_key_header:
            candidate = api_key_header.strip()
        if not candidate:
            return False
        return hmac.compare_digest(candidate, secret)

    def is_container_allowed(self, name: str) -> bool:
        cleaned = (name or "").strip()
        if not cleaned or not SAFE_CONTAINER_RE.match(cleaned):
            return False
        return cleaned in self._config.allowed_containers


def parse_ha_light_state(entity_json: dict[str, Any] | None) -> dict[str, Any]:
    if not entity_json:
        return {"configured": False, "isOn": False, "brightnessPercent": None, "rgbColor": None}
    state = str(entity_json.get("state", "off")).lower()
    attrs = entity_json.get("attributes") or {}
    raw_bri = attrs.get("brightness")
    bri_pct: int | None = None
    if isinstance(raw_bri, (int, float)):
        bri_pct = max(0, min(100, int(round((float(raw_bri) / 255.0) * 100.0))))
    rgb: list[int] | None = None
    raw_rgb = attrs.get("rgb_color")
    if isinstance(raw_rgb, list) and len(raw_rgb) == 3:
        try:
            rgb = [max(0, min(255, int(v))) for v in raw_rgb]
        except (TypeError, ValueError):
            rgb = None
    return {
        "configured": True,
        "isOn": state == "on",
        "brightnessPercent": bri_pct,
        "rgbColor": rgb,
    }


def parse_ha_climate_state(entity_json: dict[str, Any] | None) -> dict[str, Any]:
    if not entity_json:
        return {"configured": False, "isOn": False, "mode": "off", "targetTemp": None, "currentTemp": None}
    mode = str(entity_json.get("state", "off")).lower()
    attrs = entity_json.get("attributes") or {}
    raw_target = attrs.get("temperature")
    raw_current = attrs.get("current_temperature")
    target = float(raw_target) if isinstance(raw_target, (int, float)) else None
    current = float(raw_current) if isinstance(raw_current, (int, float)) else None
    return {
        "configured": True,
        "isOn": mode not in {"off", "unavailable", "unknown"},
        "mode": mode,
        "targetTemp": target,
        "currentTemp": current,
    }


def parse_ha_spotify_state(entity_json: dict[str, Any] | None) -> dict[str, Any]:
    if not entity_json:
        return {"configured": False, "isPlaying": False, "title": None, "artist": None}
    state = str(entity_json.get("state", "")).lower()
    attrs = entity_json.get("attributes") or {}
    title = attrs.get("media_title")
    artist = attrs.get("media_artist")
    return {
        "configured": True,
        "isPlaying": state == "playing",
        "title": str(title) if title else None,
        "artist": str(artist) if artist else None,
    }


class StateEvaluator:
    @staticmethod
    def build_status_snapshot(
        *,
        music: dict[str, Any],
        lights: dict[str, Any],
        ac: dict[str, Any],
        containers: list[dict[str, Any]],
    ) -> dict[str, Any]:
        troubled = next((c for c in containers if not c.get("isHealthy", True)), None)
        return {
            "isConnected": True,
            "isPlayingMusic": bool(music.get("isPlaying", False)),
            "nowPlayingTitle": music.get("title"),
            "nowPlayingArtist": music.get("artist"),
            "lights": lights,
            "ac": ac,
            "containers": containers,
            "troubledContainer": troubled["name"] if troubled else None,
            "troubledReason": troubled.get("detail") if troubled else None,
            "printerConnected": False,
            "printerMessage": "no printer connected",
        }

    @staticmethod
    def evaluate_island_state(snapshot: dict[str, Any]) -> dict[str, Any]:
        """Priority order: nasTrouble > music > idle (printer stays disconnected until H3C arrives)."""
        troubled = snapshot.get("troubledContainer")
        if troubled:
            reason = snapshot.get("troubledReason") or "stopped unexpectedly"
            return {
                "state": "nasTrouble",
                "title": "A container fell over",
                "line": f"{troubled}: {reason}"[:120],
                "trailingText": "!",
                "hoodieColor": "gothicBlack",
                "targetContainer": str(troubled),
            }

        if snapshot.get("isPlayingMusic"):
            track = snapshot.get("nowPlayingTitle") or "Playing music"
            artist = snapshot.get("nowPlayingArtist")
            line = f"{track} — {artist}" if artist else str(track)
            return {
                "state": "music",
                "title": "Vibing with you",
                "line": line[:120],
                "trailingText": "♪",
                "hoodieColor": "gothicBlack",
                "targetContainer": None,
            }

        return {
            "state": "idle",
            "title": "Night Shift",
            "line": "Everything's calm on the NAS.",
            "trailingText": "··",
            "hoodieColor": "gothicBlack",
            "targetContainer": None,
        }

    @staticmethod
    def state_signature(content_state: dict[str, Any]) -> tuple[Any, ...]:
        return (
            content_state.get("state"),
            content_state.get("title"),
            content_state.get("line"),
            content_state.get("trailingText"),
            content_state.get("targetContainer"),
        )

    @classmethod
    def should_push(cls, previous: dict[str, Any] | None, current: dict[str, Any]) -> bool:
        if previous is None:
            return current.get("state") in {"nasTrouble", "music"}
        return cls.state_signature(previous) != cls.state_signature(current)

    @staticmethod
    def build_apns_payload(mode: str, content_state: dict[str, Any], label: str = "Night Shift") -> bytes:
        now = int(time.time())
        aps: dict[str, Any] = {
            "timestamp": now,
            "event": mode,
            "content-state": content_state,
        }
        if mode == "start":
            aps["attributes-type"] = "NightShiftAttributes"
            aps["attributes"] = {"label": label}
            aps["alert"] = {
                "title": str(content_state.get("title", "Night Shift")),
                "body": str(content_state.get("line", "")),
            }
        elif mode == "end":
            aps["dismissal-date"] = now

        payload = json.dumps({"aps": aps}, separators=(",", ":")).encode("utf-8")
        if len(payload) >= 4096:
            raise ValueError(f"APNs payload too large ({len(payload)} bytes; max < 4096)")
        return payload


class TokenStore:
    def __init__(self, path: str) -> None:
        self._path = path
        self._lock = threading.Lock()

    def load(self) -> dict[str, str | None]:
        with self._lock:
            try:
                with open(self._path, "r", encoding="utf-8") as fh:
                    data = json.load(fh)
                    return {
                        "activityPushToken": data.get("activityPushToken"),
                        "pushToStartToken": data.get("pushToStartToken"),
                    }
            except (FileNotFoundError, json.JSONDecodeError, OSError):
                return {"activityPushToken": None, "pushToStartToken": None}

    def update(self, activity_token: str | None = None, push_to_start_token: str | None = None) -> dict[str, str | None]:
        with self._lock:
            current: dict[str, str | None] = {"activityPushToken": None, "pushToStartToken": None}
            try:
                with open(self._path, "r", encoding="utf-8") as fh:
                    loaded = json.load(fh)
                    current["activityPushToken"] = loaded.get("activityPushToken")
                    current["pushToStartToken"] = loaded.get("pushToStartToken")
            except (FileNotFoundError, json.JSONDecodeError, OSError):
                pass

            if activity_token and HEX_TOKEN_RE.match(activity_token.strip()):
                current["activityPushToken"] = activity_token.strip().lower()
            if push_to_start_token and HEX_TOKEN_RE.match(push_to_start_token.strip()):
                current["pushToStartToken"] = push_to_start_token.strip().lower()

            parent = os.path.dirname(self._path)
            if parent:
                os.makedirs(parent, exist_ok=True)
            fd = os.open(self._path, os.O_WRONLY | os.O_CREAT | os.O_TRUNC, 0o600)
            with os.fdopen(fd, "w", encoding="utf-8") as fh:
                json.dump(current, fh)
            return current


class APNsClient:
    def __init__(self, config: BridgeConfig) -> None:
        self._config = config

    @property
    def is_configured(self) -> bool:
        return bool(
            self._config.apns_key_id
            and self._config.apns_team_id
            and self._config.apns_key_path
            and os.path.isfile(self._config.apns_key_path)
        )

    def _make_jwt(self) -> str:
        header = {"alg": "ES256", "kid": self._config.apns_key_id}
        claims = {"iss": self._config.apns_team_id, "iat": int(time.time())}
        signing_input = (
            b64url(json.dumps(header, separators=(",", ":")).encode("utf-8"))
            + "."
            + b64url(json.dumps(claims, separators=(",", ":")).encode("utf-8"))
        )
        der_sig = subprocess.check_output(
            ["/usr/bin/openssl", "dgst", "-sha256", "-sign", self._config.apns_key_path],
            input=signing_input.encode("ascii"),
            timeout=10,
        )
        return signing_input + "." + b64url(der_to_raw_rs(der_sig))

    def send(self, *, token: str, mode: str, content_state: dict[str, Any]) -> tuple[bool, int]:
        if not self.is_configured or not HEX_TOKEN_RE.match(token):
            return (False, 0)
        payload = StateEvaluator.build_apns_payload(mode, content_state)
        jwt = self._make_jwt()
        host = "https://api.sandbox.push.apple.com" if self._config.apns_sandbox else "https://api.push.apple.com"
        topic = f"{self._config.apns_bundle_id}.push-type.liveactivity"
        url = f"{host}/3/device/{token.lower()}"

        with tempfile.NamedTemporaryFile("w", prefix="ns_apns_", delete=False) as cfg:
            os.chmod(cfg.name, 0o600)
            cfg.write(f'header = "authorization: bearer {jwt}"\n')
            cfg_path = cfg.name

        try:
            res = subprocess.run(
                [
                    "/usr/bin/curl",
                    "--http2",
                    "-sS",
                    "-o",
                    "/dev/null",
                    "-w",
                    "%{http_code}",
                    "-X",
                    "POST",
                    "-K",
                    cfg_path,
                    "-H",
                    "apns-push-type: liveactivity",
                    "-H",
                    f"apns-topic: {topic}",
                    "-H",
                    "apns-priority: 10",
                    "--data-binary",
                    payload.decode("utf-8"),
                    url,
                ],
                capture_output=True,
                text=True,
                timeout=20,
            )
            try:
                status = int(res.stdout.strip())
            except ValueError:
                status = 0
            return (200 <= status < 300, status)
        finally:
            try:
                os.remove(cfg_path)
            except OSError:
                pass


class HomeAssistantClient:
    def __init__(self, config: BridgeConfig) -> None:
        self._config = config

    @property
    def is_configured(self) -> bool:
        return bool(self._config.ha_base_url and self._config.ha_token)

    def _request_json(self, method: str, path: str, body: dict[str, Any] | None = None) -> Any:
        url = f"{self._config.ha_base_url}{path}"
        headers = {
            "Authorization": f"Bearer {self._config.ha_token}",
            "Content-Type": "application/json",
        }
        data = json.dumps(body).encode("utf-8") if body is not None else None
        req = urllib.request.Request(url, data=data, headers=headers, method=method)
        with urllib.request.urlopen(req, timeout=8) as resp:
            raw = resp.read().decode("utf-8")
            return json.loads(raw) if raw else {}

    def get_entity_state(self, entity_id: str) -> dict[str, Any] | None:
        if not self.is_configured or not entity_id:
            return None
        encoded = urllib.parse.quote(entity_id, safe="._-")
        try:
            return self._request_json("GET", f"/api/states/{encoded}")
        except (urllib.error.URLError, TimeoutError, json.JSONDecodeError, OSError):
            return None

    def next_spotify_track(self) -> tuple[bool, str]:
        if not self.is_configured or not self._config.ha_spotify_entity_id:
            return (False, "Spotify is not configured on the NAS bridge.")
        self._request_json(
            "POST",
            "/api/services/media_player/media_next_track",
            {"entity_id": self._config.ha_spotify_entity_id},
        )
        return (True, "Skipped to next track.")

    def toggle_lights(self) -> tuple[bool, str]:
        if not self.is_configured or not self._config.ha_light_entity_id:
            return (False, "Lights are not configured on the NAS bridge.")
        domain = self._config.ha_light_domain
        service = self._config.ha_light_service
        self._request_json(
            "POST",
            f"/api/services/{urllib.parse.quote(domain)}/{urllib.parse.quote(service)}",
            {"entity_id": self._config.ha_light_entity_id},
        )
        return (True, "Toggled lights.")

    def toggle_ac(self) -> tuple[bool, str]:
        if not self.is_configured or not self._config.ha_climate_entity_id:
            return (False, "A/C is not configured on the NAS bridge.")
        current = parse_ha_climate_state(self.get_entity_state(self._config.ha_climate_entity_id))
        service = "turn_off" if current.get("isOn") else "turn_on"
        self._request_json(
            "POST",
            f"/api/services/climate/{service}",
            {"entity_id": self._config.ha_climate_entity_id},
        )
        return (True, "Turned A/C off." if service == "turn_off" else "Turned A/C on.")


class _UnixSocketHTTPConnection(http.client.HTTPConnection):
    def __init__(self, socket_path: str, timeout: int = 8) -> None:
        super().__init__("localhost", timeout=timeout)
        self._socket_path = socket_path

    def connect(self) -> None:
        sock = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)
        sock.settimeout(self.timeout)
        sock.connect(self._socket_path)
        self.sock = sock


class DockerSocketClient:
    def __init__(self, config: BridgeConfig, authorizer: BridgeAuthorizer) -> None:
        self._config = config
        self._authorizer = authorizer

    @property
    def is_available(self) -> bool:
        return bool(self._config.allowed_containers and os.path.exists(self._config.docker_socket_path))

    def inspect_container(self, name: str) -> dict[str, Any]:
        if not self._authorizer.is_container_allowed(name):
            return {"name": name, "status": "forbidden", "isHealthy": False, "detail": "Not in allowlist"}
        if not os.path.exists(self._config.docker_socket_path):
            return {"name": name, "status": "unavailable", "isHealthy": True, "detail": "Docker socket missing"}
        conn = _UnixSocketHTTPConnection(self._config.docker_socket_path)
        try:
            quoted = urllib.parse.quote(name, safe="")
            conn.request("GET", f"/containers/{quoted}/json")
            resp = conn.getresponse()
            raw = resp.read().decode("utf-8")
            if resp.status != 200:
                return {"name": name, "status": "missing", "isHealthy": False, "detail": f"HTTP {resp.status}"}
            payload = json.loads(raw)
            state = payload.get("State") or {}
            status = str(state.get("Status", "unknown")).lower()
            is_running = status == "running"
            detail = "Running" if is_running else f"Status: {status}"
            return {"name": name, "status": status, "isHealthy": is_running, "detail": detail}
        except (OSError, json.JSONDecodeError, http.client.HTTPException) as exc:
            return {"name": name, "status": "error", "isHealthy": False, "detail": str(exc)[:80]}
        finally:
            conn.close()

    def list_allowed_statuses(self) -> list[dict[str, Any]]:
        if not self._config.allowed_containers:
            return []
        return [self.inspect_container(name) for name in self._config.allowed_containers]

    def restart_container(self, name: str) -> tuple[bool, int, str]:
        if not self._authorizer.is_container_allowed(name):
            return (False, 403, "Container is not in ALLOWED_CONTAINERS.")
        if not os.path.exists(self._config.docker_socket_path):
            return (False, 503, "Docker socket is not mounted.")
        conn = _UnixSocketHTTPConnection(self._config.docker_socket_path, timeout=20)
        try:
            quoted = urllib.parse.quote(name, safe="")
            conn.request("POST", f"/containers/{quoted}/restart")
            resp = conn.getresponse()
            resp.read()
            if resp.status in {200, 204}:
                return (True, 200, f"Restarted {name}.")
            return (False, 502, f"Docker returned HTTP {resp.status}.")
        except (OSError, http.client.HTTPException) as exc:
            return (False, 502, f"Docker error: {exc}")
        finally:
            conn.close()
