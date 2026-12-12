"""Web 层（FastAPI）接口测试。

复用 test_device 的 FakeTransport 思路模拟设备，
用 TestClient 验证 REST 接口与状态流转（无需真机/蓝牙）。
fastapi/httpx 未安装时整组跳过。
"""
import struct
import sys
import tempfile
import unittest
from pathlib import Path
from types import SimpleNamespace
from unittest.mock import create_autospec, patch

from bleak.backends.scanner import AdvertisementData

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))

try:
    from fastapi.testclient import TestClient
    HAS_FASTAPI = True
except ImportError:
    HAS_FASTAPI = False

from recorder import protocol as P


class FakeTransport:
    """与 test_device.FakeTransport 一致：handler 返回应答帧列表。"""

    def __init__(self, recorder, handler) -> None:
        self._recorder = recorder
        self._handler = handler
        self._seq = 0
        self.is_connected = True
        self.mtu = 247
        self.payload_size = 244

    async def write_frame(self, frame: bytes, *, atomic: bool = False):
        data = frame[6:]
        type_, cmd, body = data[0], data[1], data[2:]
        for resp_data in self._handler(type_, cmd, body) or []:
            self._seq = (self._seq + 1) & 0xFF
            resp = P.build_frame(self._seq, resp_data)
            for i in range(0, len(resp), 20):
                self._recorder._feed_main(resp[i:i + 20])

    async def disconnect(self):
        self.is_connected = False


def handler(type_, cmd, body):
    if (type_, cmd) == (P.TYPE_CONTROL, P.CTRL_GET_BATTERY):
        return [bytes([P.TYPE_CONTROL, P.CTRL_BATTERY_RESP, 62])]
    if (type_, cmd) == (P.TYPE_CONTROL, P.CTRL_GET_CAPACITY):
        return [bytes([P.TYPE_CONTROL, P.CTRL_CAPACITY_RESP])
                + struct.pack("<II", 1000, 2000)]
    if (type_, cmd) == (P.TYPE_CONTROL, P.CTRL_GET_VERSION):
        return [bytes([P.TYPE_CONTROL, P.CTRL_VERSION_RESP]) + b"V1.0.0"]
    if (type_, cmd) == (P.TYPE_FILE, P.FILE_LIST_REQ):
        entry = struct.pack(">II", 9, 18620) + \
            b"call20260728-211836.".ljust(20, b"\x00")
        return [bytes([P.TYPE_FILE, P.FILE_LIST_DATA])
                + struct.pack(">I", 1) + entry,
                bytes([P.TYPE_FILE, P.FILE_LIST_DONE, 0])]
    if (type_, cmd) == (P.TYPE_FILE, P.FILE_IMPORT_REQ):
        name = body[4:].split(b"\x00", 1)[0]
        payload = b"RIFF" + struct.pack("<I", 36) + b"WAVE" + b"x" * 32
        return [bytes([P.TYPE_FILE, P.FILE_IMPORT_START]) + name,
                bytes([P.TYPE_FILE, P.FILE_DATA]) + payload,
                bytes([P.TYPE_FILE, P.FILE_IMPORT_END, P.IMPORT_END_OK])]


@unittest.skipUnless(HAS_FASTAPI, "未安装 fastapi/httpx")
class TestWebApi(unittest.TestCase):

    def setUp(self):
        from recorder import web
        self._tmp = tempfile.TemporaryDirectory()
        self.app = web.create_app(Path(self._tmp.name))
        self.client = TestClient(self.app)

    def tearDown(self):
        self._tmp.cleanup()

    def test_status_initially_disconnected(self):
        r = self.client.get("/api/status")
        self.assertEqual(r.status_code, 200)
        data = r.json()
        self.assertFalse(data["connected"])
        self.assertEqual(data["files"], [])

    def test_scan_decodes_w20_broadcast_and_connects_by_scan_index(self):
        device = SimpleNamespace(address="CB18A537-00B7-4585-B613-DC01F46B7890",
                                 name=None)
        # 文档的完整 0xFF 字段是 08 FF 34 27 01 63 4D AF 89。
        adv = AdvertisementData("W20", {0x2734: bytes.fromhex("01 63 4D AF 89")},
                                {}, [], None, -45, ())
        with patch("recorder.ble.BleakScanner.discover",
                   return_value={device.address: (device, adv)}):
            r = self.client.post("/api/scan", json={})
        self.assertEqual(r.status_code, 200)
        self.assertEqual(r.json(), [{
            "index": 0, "name": "W20", "address": device.address,
            "product_type": 0x01, "advertised_mac": "12:34:56:78:9A:BC",
        }])

        with patch("recorder.device.Recorder.connect") as connect, \
                patch("recorder.device.Recorder.sync_time"):
            r = self.client.post("/api/connect", json={"target": 0})
        self.assertEqual(r.status_code, 200)
        connect.assert_awaited_once_with(device)

    def test_scan_displays_system_address_for_type_03(self):
        device = SimpleNamespace(address="system-address", name="CB08")
        adv = AdvertisementData(None, {0xFD36: bytes.fromhex("72 01 63 4D AF")},
                                {}, [], None, -45, ())
        with patch("recorder.ble.BleakScanner.discover",
                   return_value={device.address: (device, adv)}):
            r = self.client.post("/api/scan", json={})
        self.assertEqual(r.status_code, 200)
        self.assertEqual(r.json(), [{
            "index": 0, "name": "CB08", "address": device.address,
        }])

    def test_scan_preserves_legacy_display_and_filters_unknown_type(self):
        legacy = SimpleNamespace(address="legacy-address", name="CB08")
        other = SimpleNamespace(address="other-address", name="Other")
        discovered = {
            legacy.address: (legacy, AdvertisementData(
                None, {0x2734: b"\x01"}, {}, [], None, -45, ())),
            other.address: (other, AdvertisementData(
                None, {0x2737: bytes.fromhex("01 63 4D AF 89")}, {}, [], None, -45, ())),
        }
        legacy_result = {"index": 0, "name": "CB08", "address": legacy.address}
        other_result = {"index": 1, "name": "Other", "address": other.address}
        with patch("recorder.ble.BleakScanner.discover", return_value=discovered):
            r = self.client.post("/api/scan", json={})
            compat = self.client.post("/api/scan", json={"compat": True})
        self.assertEqual(r.json(), [legacy_result])
        self.assertEqual(compat.json(), [legacy_result, other_result])

    def test_command_requires_connection(self):
        r = self.client.get("/api/info")
        self.assertEqual(r.status_code, 400)
        self.assertIn("尚未连接", r.json()["error"])

    def test_info_and_smoke_display_sn_as_text(self):
        from recorder import web

        recorder = create_autospec(web.Recorder, instance=True)
        recorder.output_dir = Path(self._tmp.name)
        recorder.is_connected = True
        recorder.get_battery.return_value = 62
        recorder.get_capacity.return_value = (1000, 2000)
        recorder.get_version.return_value = "V1.0.0"
        recorder.get_auth_code.return_value = b"sD1A1C4000000\x00\x00"
        recorder.record_state.return_value = 2
        recorder.record_time.return_value = (0, 0)
        recorder.record_filename.return_value = ""
        recorder.get_gain.return_value = 1
        recorder.get_file_list.return_value = []
        with patch.object(web, "Recorder", return_value=recorder):
            client = TestClient(web.create_app(Path(self._tmp.name)))

        info = client.get("/api/info")
        self.assertEqual(info.status_code, 200)
        self.assertEqual(info.json().get("sn"), "sD1A1C4000000")
        self.assertEqual(info.json()["auth"],
                         recorder.get_auth_code.return_value.hex(" "))

        smoke = client.post("/api/smoke")
        self.assertEqual(smoke.status_code, 200)
        self.assertIn({"label": "SN", "value": "sD1A1C4000000", "ok": True},
                      smoke.json())

    def test_transcribe_rejects_missing_local_file(self):
        r = self.client.post("/api/transcribe",
                             json={"name": "nope.wav", "language": "auto"})
        self.assertEqual(r.status_code, 400)
        self.assertIn("不存在", r.json()["error"])

    def test_transcribe_rejects_path_traversal(self):
        r = self.client.post(
            "/api/transcribe",
            json={"name": "../协议.md", "language": "auto"})
        self.assertEqual(r.status_code, 400)

    def test_raw_rejects_bad_params(self):
        r = self.client.post("/api/raw",
                             json={"type": "x", "cmd": 3, "params": ""})
        self.assertEqual(r.status_code, 400)

    def test_local_list_and_static_download(self):
        wav = Path(self._tmp.name) / "a.wav"
        wav.write_bytes(b"RIFF" + struct.pack("<I", 4) + b"WAVE")
        r = self.client.get("/api/local")
        names = [f["name"] for f in r.json()]
        self.assertIn("a.wav", names)
        r2 = self.client.get("/downloads/a.wav")
        self.assertEqual(r2.status_code, 200)
        self.assertEqual(r2.content, wav.read_bytes())

    def test_index_served(self):
        r = self.client.get("/")
        self.assertEqual(r.status_code, 200)
        self.assertIn("QS668", r.text)


@unittest.skipUnless(HAS_FASTAPI, "未安装 fastapi/httpx")
class TestWebWithFakeDevice(unittest.IsolatedAsyncioTestCase):
    """直连 Recorder + FakeTransport，验证 web 层用到的设备调用链。"""

    async def test_battery_and_files_roundtrip(self):
        import asyncio
        from recorder.device import Recorder
        with tempfile.TemporaryDirectory() as tmp:
            rec = Recorder(output_dir=Path(tmp))
            rec.transport = FakeTransport(rec, handler)
            rec._loop = asyncio.get_running_loop()
            self.assertEqual(await rec.get_battery(), 62)
            files = await rec.get_file_list(timeout=3)
            self.assertEqual(len(files), 1)
            result = await rec.download(files[0])
            self.assertTrue(result.is_wav)
            self.assertTrue(result.path.exists())


if __name__ == "__main__":
    unittest.main(verbosity=2)
