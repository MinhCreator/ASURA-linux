#!/usr/bin/env python3
"""Audit, extract, and validate Asura Shell i18n keys and translations."""

from __future__ import annotations

import argparse
import json
import pathlib
import re
import sys
from collections import defaultdict

REPO_ROOT = pathlib.Path(__file__).resolve().parent.parent
QS_ROOT = REPO_ROOT / "Asura-shell" / "Shell" / "quickshell"
TRANSLATIONS_DIR = QS_ROOT / "Translations"

TARGET_LANGUAGES = ["pt_BR", "es", "fr", "de", "ja", "hi"]

# Matches I18n.tr("..."), I18n.trf("..."), _tr("..."), and tr("...") inside I18n.qml
TR_CALL_RE = re.compile(
    r"""(?:\bI18n\.trf?|\b_tr|\btr)\(\s*(?:"((?:[^"\\]|\\.)*)"|'((?:[^'\\]|\\.)*)')"""
)
RAW_QSTR_RE = re.compile(r"\bqsTr\(")
PLACEHOLDER_RE = re.compile(r"%[1-9]")

# Matches UI text property assignments with plain string literals
UNWRAPPED_PROP_RE = re.compile(
    r"""^\s*(?:text|title|description|label|placeholderText|subtitle|summary|hint|statusText)\s*:\s*"((?:[^"\\]|\\.)*)"\s*$"""
)

NON_TRANSLATABLE_EXACT = {
    "", " ", "•", "·", "-", "—", "+", "×", "/", ":", ".", "...", "?", "!", "%",
    "Asura", "Asura Shell", "ASURA", "Hyprland", "Quickshell", "Wayland", "Linux",
    "Wi-Fi", "Bluetooth", "UTC", "GMT", "HEX", "RGB", "HSL", "DPI", "FPS", "Hz",
    "CPU", "RAM", "GPU", "SSD", "NVMe", "DNS", "VPN", "IPv4", "IPv6", "MAC",
    "SSID", "BSSID", "HTTP", "HTTPS", "SSH", "GTK", "Qt", "M3", "24h", "12h",
    "AM", "PM", "dwindle", "master", "scrolling", "Google Sans",
    "Material Symbols Rounded", "JetBrainsMono Nerd Font", "JetBrains Mono",
    "Roboto", "Inter", "Sans", "Monospace", "Ctrl", "Alt", "Shift", "Super",
    "Enter", "Esc", "ESC", "Tab", "Space", "Meta", "OK", "ID", "URL", "JSON", "QML",
    "px", "ms", "dB", "GHz", "MHz", "MB", "GB", "TB", "KB", "KiB", "MiB", "GiB",
    "M", "T", "W", "F", "S", "D", "Q", "L",
    "PID", "MEM", "VRR", "• Base16",
}


def unescape_js_string(raw: str) -> str:
    return (
        raw.replace(r"\"", '"')
        .replace(r"\'", "'")
        .replace(r"\n", "\n")
        .replace(r"\t", "\t")
        .replace(r"\\", "\\")
    )


def is_material_icon_or_code(s: str) -> bool:
    if s in NON_TRANSLATABLE_EXACT:
        return True
    stripped = s.strip()
    if not stripped:
        return True
    # Pure numbers, punctuation, box-drawing chars, formats like 00:00, 100%, 24x24, +1d, -3h
    if re.fullmatch(r"[\d\s.,:%+\-×x/()\[\]{}#°•·|<>_=~@!?'\"\\─│┌┐└┘├┤┬┴┼]+", stripped):
        return True
    # Paths / URLs / Hex colors
    if stripped.startswith(("/", "~/", "file://", "http://", "https://", "#")):
        return True
    # Pure lowercase snake_case or single lowercase word (Material icon names, enum ids)
    if re.fullmatch(r"[a-z0-9_]+", stripped):
        return True
    # Single char or Private Use Area glyph / emoji
    if len(stripped) <= 2 and not stripped.isalpha():
        return True
    if any(0xE000 <= ord(ch) <= 0xF8FF or ord(ch) >= 0xF0000 for ch in stripped):
        return True
    # Date/time format strings like "HH:mm", "ddd, dd/MM"
    if re.fullmatch(r"[dMyHhmsAPap\s/:.,\-]+", stripped) and any(
        tok in stripped for tok in ("HH", "hh", "mm", "dd", "MM", "yy", "ddd")
    ):
        return True
    return False


DYNAMIC_EXTRA_KEYS = [
    # Base16 color category filter pills (Colors.availableCategories)
    "All", "Blue", "Cyan", "Purple", "Green", "Red", "Yellow", "Orange", "Monochrome",
    # Wallpaper transition style pills (AppearanceAdvancedSubpage)
    "Fade", "Wipe", "Wave", "Grow", "Center", "Outer", "Left", "Right", "Top", "Bottom", "Simple", "Random",
]


def extract_python_catalog_keys(keys: dict[str, list[str]]) -> None:
    import ast
    py_sources = [
        (QS_ROOT / "Services" / "default_apps_manager.py", ("title", "desc")),
        (QS_ROOT / "Services" / "shortcuts_manager.py", ("label", "hint")),
    ]
    for path, fields in py_sources:
        if not path.is_file():
            continue
        rel = str(path.relative_to(QS_ROOT))
        tree = ast.parse(path.read_text(encoding="utf-8"))
        for node in ast.walk(tree):
            if isinstance(node, ast.Dict):
                for k, v in zip(node.keys, node.values):
                    if (
                        isinstance(k, ast.Constant)
                        and k.value in fields
                        and isinstance(v, ast.Constant)
                        and isinstance(v.value, str)
                        and v.value.strip()
                    ):
                        if rel not in keys[v.value]:
                            keys[v.value].append(rel)
    for extra in DYNAMIC_EXTRA_KEYS:
        if "dynamic" not in keys[extra]:
            keys[extra].append("dynamic")


def extract_keys() -> dict[str, list[str]]:
    keys: dict[str, list[str]] = defaultdict(list)
    files = sorted(list(QS_ROOT.rglob("*.qml")) + list(QS_ROOT.rglob("*.js")))
    for path in files:
        rel = str(path.relative_to(QS_ROOT))
        text = path.read_text(encoding="utf-8", errors="ignore")
        for m in TR_CALL_RE.finditer(text):
            raw = m.group(1) if m.group(1) is not None else m.group(2)
            if raw is None:
                continue
            key = unescape_js_string(raw)
            if key and rel not in keys[key]:
                keys[key].append(rel)
    extract_python_catalog_keys(keys)
    return dict(sorted(keys.items(), key=lambda kv: kv[0]))


def find_raw_qstr() -> list[tuple[str, int, str]]:
    hits: list[tuple[str, int, str]] = []
    files = sorted(list(QS_ROOT.rglob("*.qml")) + list(QS_ROOT.rglob("*.js")))
    for path in files:
        rel = str(path.relative_to(QS_ROOT))
        for idx, line in enumerate(path.read_text(encoding="utf-8", errors="ignore").splitlines(), 1):
            if RAW_QSTR_RE.search(line):
                hits.append((rel, idx, line.strip()))
    return hits


def is_inside_icon_block(lines: list[str], line_idx: int) -> bool:
    """Check whether line_idx (0-based) belongs to a Text block using an icon font."""
    # Walk backwards to enclosing '{' and forwards to matching '}'
    depth = 0
    start = line_idx
    for i in range(line_idx, -1, -1):
        s = lines[i]
        depth += s.count("}") - s.count("{")
        if depth < 0:
            start = i
            break
    depth = 0
    end = line_idx
    for i in range(start, len(lines)):
        s = lines[i]
        depth += s.count("{") - s.count("}")
        if depth <= 0 and i >= line_idx:
            end = i
            break
    block = "\n".join(lines[start : end + 1])
    return "Material Symbols" in block


def scan_unwrapped() -> list[tuple[str, int, str]]:
    findings: list[tuple[str, int, str]] = []
    for path in sorted(QS_ROOT.rglob("*.qml")):
        if path.name == "I18n.qml":
            continue
        rel = str(path.relative_to(QS_ROOT))
        lines = path.read_text(encoding="utf-8", errors="ignore").splitlines()
        for idx, line in enumerate(lines, 1):
            if "i18n-ignore" in line:
                continue
            m = UNWRAPPED_PROP_RE.match(line)
            if not m:
                continue
            val = unescape_js_string(m.group(1))
            if is_material_icon_or_code(val):
                continue
            if is_inside_icon_block(lines, idx - 1):
                continue
            findings.append((rel, idx, val))
    return findings


def write_en_catalog(keys: dict[str, list[str]]) -> None:
    TRANSLATIONS_DIR.mkdir(parents=True, exist_ok=True)
    en_path = TRANSLATIONS_DIR / "en.json"
    en_map = {k: k for k in keys}
    en_path.write_text(json.dumps(en_map, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")


def validate_all(keys: dict[str, list[str]]) -> list[str]:
    errors: list[str] = []

    raw_hits = find_raw_qstr()
    if raw_hits:
        errors.append(f"Found {len(raw_hits)} remaining raw qsTr() calls (first: {raw_hits[0][0]}:{raw_hits[0][1]}).")

    en_path = TRANSLATIONS_DIR / "en.json"
    if not en_path.is_file():
        errors.append("Missing Translations/en.json.")
    else:
        try:
            en_data = json.loads(en_path.read_text(encoding="utf-8"))
            en_keys = set(en_data.keys())
            code_keys = set(keys.keys())
            missing_en = sorted(code_keys - en_keys)
            extra_en = sorted(en_keys - code_keys)
            if missing_en:
                errors.append(f"en.json missing {len(missing_en)} keys (e.g. {missing_en[:3]}).")
            if extra_en:
                errors.append(f"en.json has {len(extra_en)} orphan keys (e.g. {extra_en[:3]}).")
        except Exception as exc:
            errors.append(f"Invalid JSON in en.json: {exc}")

    code_keys = set(keys.keys())
    for lang in TARGET_LANGUAGES:
        lang_path = TRANSLATIONS_DIR / f"{lang}.json"
        if not lang_path.is_file():
            errors.append(f"Missing Translations/{lang}.json.")
            continue
        try:
            data = json.loads(lang_path.read_text(encoding="utf-8"))
        except Exception as exc:
            errors.append(f"Invalid JSON in {lang}.json: {exc}")
            continue

        if not isinstance(data, dict):
            errors.append(f"{lang}.json must be a JSON object.")
            continue

        lang_keys = set(data.keys())
        missing = sorted(code_keys - lang_keys)
        orphan = sorted(lang_keys - code_keys)
        empty = sorted(k for k in code_keys if k in data and (not isinstance(data[k], str) or not data[k].strip()))

        if missing:
            errors.append(f"{lang}.json missing {len(missing)} keys (e.g. {missing[:3]}).")
        if orphan:
            errors.append(f"{lang}.json has {len(orphan)} orphan keys (e.g. {orphan[:3]}).")
        if empty:
            errors.append(f"{lang}.json has {len(empty)} empty values (e.g. {empty[:3]}).")

        bad_placeholders = []
        for k in code_keys:
            if k not in data or not isinstance(data[k], str):
                continue
            expected_ph = sorted(set(PLACEHOLDER_RE.findall(k)))
            actual_ph = sorted(set(PLACEHOLDER_RE.findall(data[k])))
            if expected_ph != actual_ph:
                bad_placeholders.append((k, expected_ph, actual_ph))
        if bad_placeholders:
            errors.append(
                f"{lang}.json has {len(bad_placeholders)} placeholder mismatches (e.g. {bad_placeholders[:2]})."
            )

    return errors


def main() -> int:
    parser = argparse.ArgumentParser(description="Audit and extract Asura Shell i18n strings.")
    parser.add_argument("--extract", action="store_true", help="Write Translations/en.json from source keys.")
    parser.add_argument("--scan-unwrapped", action="store_true", help="Report unwrapped UI string literals.")
    parser.add_argument("--check", action="store_true", help="Validate 100%% coverage and integrity.")
    args = parser.parse_args()

    keys = extract_keys()
    print(f"Extracted {len(keys)} unique I18n keys.")

    if args.extract:
        write_en_catalog(keys)
        print(f"Wrote {TRANSLATIONS_DIR / 'en.json'}.")

    if args.scan_unwrapped:
        unwrapped = scan_unwrapped()
        print(f"Found {len(unwrapped)} potential unwrapped UI strings:")
        by_file: dict[str, list[tuple[int, str]]] = defaultdict(list)
        for rel, line_no, val in unwrapped:
            by_file[rel].append((line_no, val))
        for rel, items in sorted(by_file.items()):
            print(f"  {rel} ({len(items)}):")
            for ln, val in items[:15]:
                print(f"    L{ln}: {val!r}")
            if len(items) > 15:
                print(f"    ... +{len(items) - 15} more")

    if args.check:
        errors = validate_all(keys)
        if errors:
            print("i18n validation FAILED:")
            for err in errors:
                print(f"  - {err}")
            return 1
        print("i18n validation PASSED (100% coverage across all 7 languages).")

    return 0


if __name__ == "__main__":
    sys.exit(main())
