import json
import os
import tempfile
import unittest

from bridge_core import (
    BridgeAuthorizer,
    BridgeConfig,
    StateEvaluator,
    TokenStore,
    parse_ha_climate_state,
    parse_ha_light_state,
    parse_ha_spotify_state,
)


class BridgeCoreTests(unittest.TestCase):
    def test_authorizer_constant_time_and_allowlist(self) -> None:
        cfg = BridgeConfig(
            device_secret="super-secret-value",
            allowed_containers=("minecraft", "media-server"),
        )
        auth = BridgeAuthorizer(cfg)
        self.assertTrue(auth.is_authorized("Bearer super-secret-value", None))
        self.assertTrue(auth.is_authorized(None, "super-secret-value"))
        self.assertFalse(auth.is_authorized("Bearer wrong", None))
        self.assertFalse(auth.is_authorized(None, None))

        self.assertTrue(auth.is_container_allowed("minecraft"))
        self.assertFalse(auth.is_container_allowed("portainer"))
        self.assertFalse(auth.is_container_allowed("minecraft; rm -rf /"))
        self.assertFalse(auth.is_container_allowed("../etc/passwd"))

    def test_priority_order_and_printer_disconnected(self) -> None:
        music = {"configured": True, "isPlaying": True, "title": "Midnight", "artist": "Synth"}
        lights = {"configured": True, "isOn": True, "brightnessPercent": 70, "rgbColor": [180, 140, 255]}
        ac = {"configured": True, "isOn": True, "mode": "cool", "targetTemp": 22.0, "currentTemp": 24.0}
        healthy = [{"name": "minecraft", "status": "running", "isHealthy": True, "detail": "Running"}]
        broken = [{"name": "minecraft", "status": "exited", "isHealthy": False, "detail": "Status: exited"}]

        snap_music = StateEvaluator.build_status_snapshot(music=music, lights=lights, ac=ac, containers=healthy)
        self.assertFalse(snap_music["printerConnected"])
        self.assertEqual(snap_music["printerMessage"], "no printer connected")
        island_music = StateEvaluator.evaluate_island_state(snap_music)
        self.assertEqual(island_music["state"], "music")
        self.assertIn("Midnight", island_music["line"])

        snap_trouble = StateEvaluator.build_status_snapshot(music=music, lights=lights, ac=ac, containers=broken)
        island_trouble = StateEvaluator.evaluate_island_state(snap_trouble)
        self.assertEqual(island_trouble["state"], "nasTrouble")
        self.assertEqual(island_trouble["targetContainer"], "minecraft")

    def test_diff_only_push_and_payload_under_4kb(self) -> None:
        s1 = {"state": "music", "title": "Vibing", "line": "Song A", "trailingText": "♪", "targetContainer": None}
        s2 = dict(s1)
        s3 = dict(s1, line="Song B")

        self.assertTrue(StateEvaluator.should_push(None, s1))
        self.assertFalse(StateEvaluator.should_push(s1, s2))
        self.assertTrue(StateEvaluator.should_push(s1, s3))

        raw = StateEvaluator.build_apns_payload("update", s3)
        self.assertLess(len(raw), 4096)
        decoded = json.loads(raw.decode("utf-8"))
        self.assertEqual(decoded["aps"]["content-state"]["line"], "Song B")

    def test_ha_parsers_lights_ac_and_spotify(self) -> None:
        light = parse_ha_light_state({"state": "on", "attributes": {"brightness": 128, "rgb_color": [255, 200, 120]}})
        self.assertTrue(light["configured"])
        self.assertTrue(light["isOn"])
        self.assertEqual(light["brightnessPercent"], 50)
        self.assertEqual(light["rgbColor"], [255, 200, 120])

        ac = parse_ha_climate_state({"state": "cool", "attributes": {"temperature": 22, "current_temperature": 24.5}})
        self.assertTrue(ac["configured"])
        self.assertTrue(ac["isOn"])
        self.assertEqual(ac["mode"], "cool")
        self.assertEqual(ac["targetTemp"], 22.0)
        self.assertEqual(ac["currentTemp"], 24.5)

        ac_off = parse_ha_climate_state({"state": "off", "attributes": {}})
        self.assertFalse(ac_off["isOn"])

        spotify = parse_ha_spotify_state({"state": "playing", "attributes": {"media_title": "Test", "media_artist": "Artist"}})
        self.assertTrue(spotify["isPlaying"])
        self.assertEqual(spotify["title"], "Test")

    def test_token_store_permissions(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            path = os.path.join(tmp, "tokens.json")
            store = TokenStore(path)
            valid_tok = "a" * 64
            saved = store.update(activity_token=valid_tok, push_to_start_token="not-hex")
            self.assertEqual(saved["activityPushToken"], valid_tok)
            self.assertIsNone(saved["pushToStartToken"])
            mode = os.stat(path).st_mode & 0o777
            self.assertEqual(mode, 0o600)


if __name__ == "__main__":
    unittest.main()
