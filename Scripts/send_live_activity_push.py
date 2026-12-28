#!/usr/bin/env python3
"""Send ActivityKit Live Activity push notifications via APNs HTTP/2.

Uses only Python 3 standard library plus /usr/bin/openssl and /usr/bin/curl.
Never logs or prints the private key or generated JWT bearer token.
"""

import argparse
import base64
import json
import os
import subprocess
import sys
import tempfile
import time

VALID_STATES = ["idle", "charging", "music", "timer", "printDone", "nasTrouble"]
VALID_HOODIES = ["gothicBlack", "plum", "midnightBlue", "charcoal"]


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


def make_jwt(key_path: str, key_id: str, team_id: str) -> str:
    header = {"alg": "ES256", "kid": key_id}
    claims = {"iss": team_id, "iat": int(time.time())}
    signing_input = (
        b64url(json.dumps(header, separators=(",", ":")).encode("utf-8"))
        + "."
        + b64url(json.dumps(claims, separators=(",", ":")).encode("utf-8"))
    )
    der_sig = subprocess.check_output(
        ["/usr/bin/openssl", "dgst", "-sha256", "-sign", key_path],
        input=signing_input.encode("ascii"),
    )
    return signing_input + "." + b64url(der_to_raw_rs(der_sig))


def build_payload(
    mode: str,
    state: str,
    title: str,
    line: str,
    trailing: str,
    hoodie: str,
    label: str = "Night Shift",
) -> dict:
    now = int(time.time())
    content_state = {
        "state": state,
        "title": title,
        "line": line,
        "trailingText": trailing,
        "hoodieColor": hoodie,
    }
    aps: dict = {
        "timestamp": now,
        "event": mode,
        "content-state": content_state,
    }
    if mode == "start":
        aps["attributes-type"] = "NightShiftAttributes"
        aps["attributes"] = {"label": label}
        aps["alert"] = {
            "title": title,
            "body": line,
        }
    elif mode == "end":
        aps["dismissal-date"] = now
    return {"aps": aps}


def main() -> int:
    parser = argparse.ArgumentParser(
        description="Send a Live Activity APNs push (start, update, or end)."
    )
    parser.add_argument("--mode", choices=["start", "update", "end"], required=True)
    parser.add_argument("--state", choices=VALID_STATES, default="idle")
    parser.add_argument("--title", default="Night Shift")
    parser.add_argument("--line", help="Subtitle line for the Live Activity")
    parser.add_argument("--word", help="Shorthand alias for --line")
    parser.add_argument("--trailing", default="··", help="Short right-side text (time, %, etc.)")
    parser.add_argument("--hoodie", choices=VALID_HOODIES, default="gothicBlack")
    parser.add_argument("--label", default="Night Shift", help="Static attribute label")
    parser.add_argument("--token", help="Hex APNs push token or push-to-start token")
    parser.add_argument("--key-path", help="Path to APNs .p8 private key (outside repo)")
    parser.add_argument("--key-id", help="10-character APNs Key ID")
    parser.add_argument("--team-id", help="10-character Apple Team ID")
    parser.add_argument("--bundle-id", default="dev.nyxnightshift.app")
    parser.add_argument(
        "--sandbox",
        action="store_true",
        help="Use APNs sandbox host (Xcode debug builds only; TestFlight uses production)",
    )
    parser.add_argument(
        "--dry-run",
        action="store_true",
        help="Print payload JSON, byte length, and APNs headers without signing or sending",
    )
    args = parser.parse_args()

    line_text = args.line or args.word or "Sleepy and content"

    payload_bytes = json.dumps(
        build_payload(
            args.mode,
            args.state,
            args.title,
            line_text,
            args.trailing,
            args.hoodie,
            args.label,
        ),
        separators=(",", ":"),
    ).encode("utf-8")

    if len(payload_bytes) >= 4096:
        print(f"ERROR: payload is {len(payload_bytes)} bytes (must be < 4096)", file=sys.stderr)
        return 2

    host = "https://api.sandbox.push.apple.com" if args.sandbox else "https://api.push.apple.com"
    topic = f"{args.bundle_id}.push-type.liveactivity"

    if args.dry_run:
        print(f"Host: {host}")
        print(f"Path: /3/device/<token>")
        print(f"apns-push-type: liveactivity")
        print(f"apns-topic: {topic}")
        print(f"apns-priority: 10")
        print(f"Payload bytes: {len(payload_bytes)} / 4096")
        print(payload_bytes.decode("utf-8"))
        return 0

    missing = [
        name
        for name, val in [
            ("--token", args.token),
            ("--key-path", args.key_path),
            ("--key-id", args.key_id),
            ("--team-id", args.team_id),
        ]
        if not val
    ]
    if missing:
        print(f"ERROR: missing required arguments: {', '.join(missing)}", file=sys.stderr)
        return 2

    key_path = os.path.expanduser(args.key_path)
    if not os.path.isfile(key_path):
        print(f"ERROR: key file not found: {key_path}", file=sys.stderr)
        return 2

    token = args.token.strip().lower()
    if any(ch not in "0123456789abcdef" for ch in token) or len(token) < 32:
        print("ERROR: --token must be a valid hex APNs token", file=sys.stderr)
        return 2

    jwt = make_jwt(key_path, args.key_id.strip(), args.team_id.strip())
    url = f"{host}/3/device/{token}"

    with tempfile.NamedTemporaryFile("w", prefix="apns_cfg_", delete=False) as cfg:
        os.chmod(cfg.name, 0o600)
        cfg.write(f'header = "authorization: bearer {jwt}"\n')
        cfg_path = cfg.name

    try:
        result = subprocess.run(
            [
                "/usr/bin/curl",
                "--http2",
                "-sS",
                "-i",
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
                payload_bytes.decode("utf-8"),
                url,
            ],
            capture_output=True,
            text=True,
            timeout=30,
        )
    finally:
        try:
            os.remove(cfg_path)
        except OSError:
            pass

    if result.returncode != 0:
        print(f"curl error ({result.returncode}): {result.stderr.strip()}", file=sys.stderr)
        return result.returncode

    lines = result.stdout.splitlines()
    status_line = lines[0] if lines else "(no status)"
    print(f"Status: {status_line}")
    for line in lines[1:]:
        if line.lower().startswith("apns-id:"):
            print(line)
        if line == "":
            break
    if "" in lines:
        body = "\n".join(lines[lines.index("") + 1 :]).strip()
        if body:
            print(f"Body: {body}")
    return 0 if " 200" in status_line else 1


if __name__ == "__main__":
    raise SystemExit(main())
