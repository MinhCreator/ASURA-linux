import glob
import json
import os
import subprocess
import sys
import tempfile
import unittest

REPO_ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
GENERATOR_SCRIPT = os.path.join(
    REPO_ROOT,
    "Asura-shell",
    "Shell",
    "quickshell",
    "scripts",
    "colors",
    "generate_colors_material.py",
)
WALLPAPERS_DIR = os.path.join(
    REPO_ROOT,
    "Asura-shell",
    "Shell",
    "quickshell",
    "Assets",
    "Wallpapers",
)


def _find_python_with_materialyoucolor():
    candidates = [
        sys.executable,
        os.path.expanduser("~/.local/state/quickshell/.venv/bin/python"),
        os.path.expanduser("~/.local/state/quickshell/.venv/bin/python3"),
    ]
    for py in candidates:
        if not py or not os.path.isfile(py):
            continue
        res = subprocess.run(
            [py, "-c", "import materialyoucolor, PIL"],
            capture_output=True,
            text=True,
        )
        if res.returncode == 0:
            return py
    return None


def _hex_to_hct_hue(hex_str: str, py_bin: str) -> float:
    code = (
        "from materialyoucolor.hct import Hct; "
        f"h = '{hex_str.lstrip('#')}'; "
        "argb = (0xFF << 24) | int(h, 16); "
        "print(Hct.from_int(argb).hue)"
    )
    res = subprocess.run([py_bin, "-c", code], capture_output=True, text=True, check=True)
    return float(res.stdout.strip())


def _hue_diff(a: float, b: float) -> float:
    d = abs((a - b) % 360.0)
    return min(d, 360.0 - d)


def _run_generator(py_bin: str, args: list) -> dict:
    with tempfile.NamedTemporaryFile(suffix=".json", delete=False) as tf:
        out_path = tf.name
    try:
        cmd = [py_bin, GENERATOR_SCRIPT, "--json-output", out_path] + args
        res = subprocess.run(cmd, capture_output=True, text=True)
        if res.returncode != 0:
            raise AssertionError(
                f"Generator failed ({res.returncode}):\nSTDOUT: {res.stdout}\nSTDERR: {res.stderr}"
            )
        with open(out_path, "r", encoding="utf-8") as f:
            return json.load(f)
    finally:
        if os.path.exists(out_path):
            os.unlink(out_path)


class TestColorSchemes(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.py_bin = _find_python_with_materialyoucolor()
        if not cls.py_bin:
            raise unittest.SkipTest("materialyoucolor/PIL environment not available")

    def _get_role_hues(self, data: dict):
        return (
            _hex_to_hct_hue(data["primary"], self.py_bin),
            _hex_to_hct_hue(data["secondary"], self.py_bin),
            _hex_to_hct_hue(data["tertiary"], self.py_bin),
        )

    def test_fidelity_indigo_uses_real_wallpaper_accents_not_yellow(self):
        wp = os.path.join(WALLPAPERS_DIR, "abstract", "indigo.png")
        data = _run_generator(self.py_bin, ["--path", wp, "--mode", "dark", "--scheme", "scheme-fidelity"])
        p_h, s_h, t_h = self._get_role_hues(data)

        # Tertiary (GPU) must match the real coral accent (~10.5 deg), never yellow (70-130 deg)
        self.assertLessEqual(_hue_diff(t_h, 10.5), 15.0, f"Expected coral tertiary, got H={t_h:.1f} ({data['tertiary']})")
        self.assertFalse(70.0 <= t_h <= 130.0, f"Tertiary fell into alien yellow range: H={t_h:.1f}")

        # CPU (primary), RAM (secondary), and GPU (tertiary) must all be clearly separated
        self.assertGreaterEqual(_hue_diff(p_h, s_h), 24.0, f"Primary/Secondary too close: {p_h:.1f} vs {s_h:.1f}")
        self.assertGreaterEqual(_hue_diff(p_h, t_h), 35.0, f"Primary/Tertiary too close: {p_h:.1f} vs {t_h:.1f}")
        self.assertGreaterEqual(_hue_diff(s_h, t_h), 24.0, f"Secondary/Tertiary too close: {s_h:.1f} vs {t_h:.1f}")

    def test_fidelity_all_abstract_wallpapers_separate_cpu_ram_gpu(self):
        abstract_wps = sorted(glob.glob(os.path.join(WALLPAPERS_DIR, "abstract", "*.png")))
        self.assertGreaterEqual(len(abstract_wps), 10)
        for wp in abstract_wps:
            with self.subTest(wallpaper=os.path.basename(wp)):
                data = _run_generator(self.py_bin, ["--path", wp, "--mode", "dark", "--scheme", "scheme-fidelity"])
                p_h, s_h, t_h = self._get_role_hues(data)
                self.assertGreaterEqual(_hue_diff(p_h, s_h), 22.0, f"{wp}: P/S too close ({p_h:.1f} vs {s_h:.1f})")
                self.assertGreaterEqual(_hue_diff(p_h, t_h), 30.0, f"{wp}: P/T too close ({p_h:.1f} vs {t_h:.1f})")
                self.assertGreaterEqual(_hue_diff(s_h, t_h), 22.0, f"{wp}: S/T too close ({s_h:.1f} vs {t_h:.1f})")

    def test_fidelity_seed_color_only_uses_analogous_fallback_not_opposite(self):
        data = _run_generator(self.py_bin, ["--color", "#514FB6", "--mode", "dark", "--scheme", "scheme-fidelity"])
        p_h, s_h, t_h = self._get_role_hues(data)
        self.assertFalse(70.0 <= t_h <= 130.0, f"Seed-only fidelity invented yellow: H={t_h:.1f}")
        self.assertGreaterEqual(_hue_diff(p_h, s_h), 24.0)
        self.assertGreaterEqual(_hue_diff(p_h, t_h), 35.0)

    def test_fruit_salad_separates_primary_and_secondary(self):
        for rel in ("abstract/indigo.png", "landscape/highland-forest.jpg"):
            wp = os.path.join(WALLPAPERS_DIR, rel)
            with self.subTest(wallpaper=rel):
                data = _run_generator(self.py_bin, ["--path", wp, "--mode", "dark", "--scheme", "scheme-fruit-salad"])
                p_h, s_h, _t_h = self._get_role_hues(data)
                self.assertGreaterEqual(_hue_diff(p_h, s_h), 20.0, f"{rel}: fruit-salad P/S too close ({p_h:.1f} vs {s_h:.1f})")


if __name__ == "__main__":
    unittest.main()
