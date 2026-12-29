#!/usr/bin/env python3
"""Migrate all qsTr(...) calls in Quickshell QML files to I18n.tr(...)."""

from __future__ import annotations

import pathlib
import re
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent / "Asura-shell" / "Shell" / "quickshell"
QSTR_RE = re.compile(r"\bqsTr\(")
IMPORT_LINE_RE = re.compile(r"^\s*import\s+.+$")


def ensure_asura_import(content: str, file_path: pathlib.Path) -> str:
    if file_path.parent.name == "Asura":
        return content
    if "import qs.Asura" in content:
        return content

    lines = content.splitlines(keepends=True)
    last_import_idx = -1
    for i, line in enumerate(lines):
        if IMPORT_LINE_RE.match(line):
            last_import_idx = i
        elif line.strip() and not line.strip().startswith("//") and not line.strip().startswith("pragma "):
            break

    import_stmt = "import qs.Asura\n"
    if last_import_idx >= 0:
        lines.insert(last_import_idx + 1, import_stmt)
    else:
        lines.insert(0, import_stmt)
    return "".join(lines)


def main() -> int:
    modified_files = 0
    total_replacements = 0
    imports_added = 0

    for qml_file in sorted(ROOT.rglob("*.qml")):
        original = qml_file.read_text(encoding="utf-8")
        new_text, count = QSTR_RE.subn("I18n.tr(", original)
        if count == 0:
            continue

        with_import = ensure_asura_import(new_text, qml_file)
        if with_import != new_text:
            imports_added += 1

        qml_file.write_text(with_import, encoding="utf-8")
        modified_files += 1
        total_replacements += count

    print(
        f"Migrated {total_replacements} qsTr() calls across {modified_files} files "
        f"(added 'import qs.Asura' to {imports_added} files)."
    )
    return 0


if __name__ == "__main__":
    sys.exit(main())
