# Night Shift NAS Bridge (`night-shift-bridge`)

One lightweight Python 3 Docker container that:
1. Polls **Home Assistant** for live **Spotify** (`media_player`), **Lights** (`light`), and **A/C** (`climate`) states so Nyx's room and Dynamic Island mirror your real room.
2. Monitors **only** the Docker containers listed in `ALLOWED_CONTAINERS`.
3. Sends APNs Live Activity pushes **only when state genuinely changes** (keeps payloads `< 4 KB`).
4. Exposes a strictly fixed-list authenticated HTTP API behind your HTTPS reverse proxy.
5. Keeps the 3D printer status honestly as `"no printer connected"` until your printer is wired in.

## Quick Setup (on your NAS)
1. Copy `NASService/` to a private folder on your NAS.
2. Place your APNs `.p8` key at `./secrets/AuthKey.p8` (never commit it).
3. Copy `.env.example` to `.env` and fill in your values locally on the NAS.
4. Point your HTTPS reverse proxy to `http://127.0.0.1:8787`.
5. Run:
   ```sh
   docker compose up -d --build
   ```
6. Open **Night Shift → Island → NAS & Home Bridge** on your iPhone, enter your HTTPS URL and `BRIDGE_DEVICE_SECRET`, and tap **Test & Sync Tokens**.
