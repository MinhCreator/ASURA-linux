import json
import pathlib
import re
import unittest

from scripts.i18n_audit import (
    QS_ROOT,
    TARGET_LANGUAGES,
    TRANSLATIONS_DIR,
    extract_keys,
    find_raw_qstr,
    scan_unwrapped,
    validate_all,
)


class TestI18nCoverage(unittest.TestCase):
    def test_zero_raw_qstr_calls_remaining(self):
        hits = find_raw_qstr()
        self.assertEqual(
            hits,
            [],
            f"Found remaining raw qsTr() calls (use I18n.tr() instead): {hits[:5]}",
        )

    def test_zero_unwrapped_ui_strings(self):
        unwrapped = scan_unwrapped()
        self.assertEqual(
            unwrapped,
            [],
            f"Found unwrapped UI strings: {unwrapped[:10]}",
        )

    def test_config_default_language_is_english(self):
        cfg_text = (QS_ROOT / "Asura" / "Config.qml").read_text(encoding="utf-8")
        self.assertRegex(cfg_text, r'property\s+string\s+language\s*:\s*"en"')

    def test_i18n_available_languages_match_translation_files(self):
        i18n_text = (QS_ROOT / "Asura" / "I18n.qml").read_text(encoding="utf-8")
        codes = re.findall(r'"code"\s*:\s*"([^"]+)"', i18n_text)
        self.assertEqual(codes[0], "en", "English must be the first/default language")
        expected = ["en"] + TARGET_LANGUAGES
        self.assertEqual(codes, expected)

        for code in expected:
            path = TRANSLATIONS_DIR / f"{code}.json"
            self.assertTrue(path.is_file(), f"Missing translation file: {path}")
            data = json.loads(path.read_text(encoding="utf-8"))
            self.assertIsInstance(data, dict)
            self.assertGreater(len(data), 1000)

    def test_all_languages_complete_and_valid(self):
        keys = extract_keys()
        errors = validate_all(keys)
        self.assertEqual(errors, [], "i18n validation errors:\n" + "\n".join(errors))


if __name__ == "__main__":
    unittest.main()
