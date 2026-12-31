import importlib.util
import pathlib
import unittest


def _load_keyboard_manager():
    path = (
        pathlib.Path(__file__).resolve().parent.parent
        / "Asura-shell"
        / "Shell"
        / "quickshell"
        / "Services"
        / "keyboard_manager.py"
    )
    spec = importlib.util.spec_from_file_location("keyboard_manager", path)
    mod = importlib.util.module_from_spec(spec)
    assert spec and spec.loader
    spec.loader.exec_module(mod)
    return mod


class TestKeyboardManager(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.mod = _load_keyboard_manager()

    def test_parse_layout_spec(self):
        self.assertEqual(self.mod.parse_layout_spec("br"), ("br", ""))
        self.assertEqual(self.mod.parse_layout_spec("us(intl)"), ("us", "intl"))
        self.assertEqual(self.mod.parse_layout_spec("br(thinkpad)"), ("br", "thinkpad"))
        self.assertEqual(self.mod.parse_layout_spec("pt()"), ("pt", ""))

    def test_split_layouts_and_variants(self):
        self.assertEqual(
            self.mod.split_layouts_and_variants(["br", "us(intl)", "us(colemak)"]),
            ("br,us,us", ",intl,colemak"),
        )
        self.assertEqual(
            self.mod.split_layouts_and_variants(["br", "us"]),
            ("br,us", ""),
        )
        self.assertEqual(
            self.mod.split_layouts_and_variants([]),
            ("us", ""),
        )

    def test_combine_layouts_and_variants(self):
        self.assertEqual(
            self.mod.combine_layouts_and_variants("br,us,us", ",intl,colemak"),
            ["br", "us(intl)", "us(colemak)"],
        )
        self.assertEqual(
            self.mod.combine_layouts_and_variants("br,us", "[[EMPTY]]"),
            ["br", "us"],
        )
        self.assertEqual(
            self.mod.combine_layouts_and_variants("us,br", "intl"),
            ["us(intl)", "br"],
        )

    def test_evdev_catalog_populates_variants(self):
        catalog = self.mod.load_layouts_catalog()
        by_code = {item["code"]: item for item in catalog}
        self.assertIn("br", by_code)
        self.assertIn("us", by_code)
        br_vars = [v["code"] for v in by_code["br"]["variants"]]
        us_vars = [v["code"] for v in by_code["us"]["variants"]]
        self.assertEqual(br_vars[0], "")
        self.assertEqual(by_code["br"]["variants"][0]["name"], "Default (ABNT2)")
        self.assertIn("nodeadkeys", br_vars)
        self.assertIn("thinkpad", br_vars)
        self.assertEqual(us_vars[0], "")
        self.assertIn("intl", us_vars)
        self.assertEqual(us_vars[1], "intl")


if __name__ == "__main__":
    unittest.main()
