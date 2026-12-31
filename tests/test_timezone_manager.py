import datetime
import importlib.util
import pathlib
import unittest


def _load_timezone_manager():
    path = (
        pathlib.Path(__file__).resolve().parent.parent
        / "Asura-shell"
        / "Shell"
        / "quickshell"
        / "Services"
        / "timezone_manager.py"
    )
    spec = importlib.util.spec_from_file_location("timezone_manager", path)
    mod = importlib.util.module_from_spec(spec)
    assert spec and spec.loader
    spec.loader.exec_module(mod)
    return mod


class TestTimezoneManager(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.mod = _load_timezone_manager()

    def test_format_utc_offset(self):
        self.assertEqual(self.mod.format_utc_offset(datetime.timedelta(hours=-3)), ("UTC-03:00", -180))
        self.assertEqual(self.mod.format_utc_offset(datetime.timedelta(hours=5, minutes=30)), ("UTC+05:30", 330))
        self.assertEqual(self.mod.format_utc_offset(datetime.timedelta(0)), ("UTC+00:00", 0))

    def test_list_timezones_includes_popular_cities(self):
        entries = self.mod.list_timezones()
        self.assertGreater(len(entries), 100)
        by_id = {e["id"]: e for e in entries}
        self.assertIn("America/Sao_Paulo", by_id)
        self.assertEqual(by_id["America/Sao_Paulo"]["city"], "São Paulo")
        self.assertTrue(by_id["America/Sao_Paulo"]["popular"])
        self.assertIn("UTC", by_id)

    def test_rejects_invalid_timezone(self):
        res = self.mod.set_system_timezone("Invalid/Nowhere")
        self.assertFalse(res["ok"])
        self.assertIn("Invalid timezone", res["error"])


if __name__ == "__main__":
    unittest.main()
