#!/usr/bin/env python3
"""Timezone inspection and switching helper for Asura Shell Onboarding.

Uses Python's stdlib zoneinfo + systemd's timedatectl (with pkexec fallback)
to list human-friendly city timezones with live UTC offsets and apply changes.
"""

from __future__ import annotations

import datetime
import json
import os
import subprocess
import sys
import zoneinfo
from typing import Any

VALID_REGIONS = {
    "Africa",
    "America",
    "Asia",
    "Atlantic",
    "Australia",
    "Europe",
    "Indian",
    "Pacific",
}

POPULAR_TIMEZONES = {
    "America/Sao_Paulo",
    "America/New_York",
    "America/Chicago",
    "America/Denver",
    "America/Los_Angeles",
    "America/Mexico_City",
    "America/Argentina/Buenos_Aires",
    "America/Bogota",
    "America/Toronto",
    "Europe/London",
    "Europe/Lisbon",
    "Europe/Madrid",
    "Europe/Paris",
    "Europe/Berlin",
    "Europe/Rome",
    "Europe/Amsterdam",
    "Europe/Warsaw",
    "Europe/Istanbul",
    "Asia/Tokyo",
    "Asia/Seoul",
    "Asia/Shanghai",
    "Asia/Singapore",
    "Asia/Kolkata",
    "Asia/Dubai",
    "Australia/Sydney",
    "Pacific/Auckland",
    "Africa/Johannesburg",
    "UTC",
}

FRIENDLY_CITY_OVERRIDES = {
    "Sao_Paulo": "São Paulo",
    "Belem": "Belém",
    "Maceio": "Maceió",
    "Cuiaba": "Cuiabá",
    "Santarem": "Santarém",
    "Bogota": "Bogotá",
    "Mexico_City": "Mexico City",
    "Buenos_Aires": "Buenos Aires",
    "New_York": "New York",
    "Los_Angeles": "Los Angeles",
    "Kolkata": "Kolkata / New Delhi",
    "Zurich": "Zürich",
}


def get_current_timezone() -> str:
    try:
        res = subprocess.run(
            ["timedatectl", "show", "-p", "Timezone", "--value"],
            capture_output=True,
            text=True,
            timeout=2.0,
            check=False,
        )
        if res.returncode == 0 and res.stdout.strip():
            return res.stdout.strip()
    except Exception:
        pass

    try:
        link = os.path.realpath("/etc/localtime")
        marker = "/zoneinfo/"
        if marker in link:
            return link.split(marker, 1)[1].strip()
    except OSError:
        pass

    try:
        with open("/etc/timezone", "r", encoding="utf-8") as f:
            tz = f.read().strip()
            if tz:
                return tz
    except OSError:
        pass

    return "UTC"


def format_utc_offset(td: datetime.timedelta | None) -> tuple[str, int]:
    if td is None:
        return "UTC+00:00", 0
    total_mins = int(td.total_seconds() // 60)
    sign = "+" if total_mins >= 0 else "-"
    abs_mins = abs(total_mins)
    hours, mins = divmod(abs_mins, 60)
    return f"UTC{sign}{hours:02d}:{mins:02d}", total_mins


def build_timezone_entry(tz_id: str, now_utc: datetime.datetime) -> dict[str, Any] | None:
    try:
        zi = zoneinfo.ZoneInfo(tz_id)
        local_dt = now_utc.astimezone(zi)
        offset_str, offset_mins = format_utc_offset(local_dt.utcoffset())
    except Exception:
        return None

    if tz_id == "UTC":
        region = "UTC"
        city = "UTC"
    else:
        parts = tz_id.split("/")
        region = parts[0]
        raw_city = parts[-1]
        city = FRIENDLY_CITY_OVERRIDES.get(raw_city, raw_city.replace("_", " "))

    return {
        "id": tz_id,
        "city": city,
        "region": region,
        "offset": offset_str,
        "offsetMinutes": offset_mins,
        "label": f"{city} ({offset_str})",
        "popular": tz_id in POPULAR_TIMEZONES,
    }


def list_timezones() -> list[dict[str, Any]]:
    now_utc = datetime.datetime.now(datetime.timezone.utc)
    available = zoneinfo.available_timezones()
    entries: list[dict[str, Any]] = []

    for tz_id in sorted(available):
        if tz_id != "UTC":
            if "/" not in tz_id:
                continue
            region = tz_id.split("/", 1)[0]
            if region not in VALID_REGIONS:
                continue
            if tz_id.startswith("posix/") or tz_id.startswith("right/"):
                continue
        entry = build_timezone_entry(tz_id, now_utc)
        if entry is not None:
            entries.append(entry)

    entries.sort(key=lambda e: (not e["popular"], e["offsetMinutes"], e["city"].lower()))
    return entries


def set_system_timezone(tz_id: str) -> dict[str, Any]:
    tz_clean = (tz_id or "").strip()
    if not tz_clean or tz_clean not in zoneinfo.available_timezones():
        return {"ok": False, "timezone": get_current_timezone(), "error": f"Invalid timezone: {tz_clean}"}

    # Try direct timedatectl first (succeeds silently if user has polkit privilege)
    try:
        res = subprocess.run(
            ["timedatectl", "set-timezone", tz_clean],
            capture_output=True,
            text=True,
            timeout=5.0,
            check=False,
        )
        if res.returncode == 0:
            return {"ok": True, "timezone": tz_clean, "error": ""}
    except Exception:
        pass

    # Fallback via pkexec (triggers desktop polkit authentication dialog)
    try:
        res = subprocess.run(
            ["pkexec", "timedatectl", "set-timezone", tz_clean],
            capture_output=True,
            text=True,
            timeout=45.0,
            check=False,
        )
        if res.returncode == 0:
            return {"ok": True, "timezone": tz_clean, "error": ""}
        err = (res.stderr or res.stdout or "Authentication cancelled").strip()
        return {"ok": False, "timezone": get_current_timezone(), "error": err}
    except Exception as e:
        return {"ok": False, "timezone": get_current_timezone(), "error": str(e)}


def main(argv: list[str] | None = None) -> int:
    args = argv if argv is not None else sys.argv[1:]
    cmd = args[0] if args else "get"

    if cmd == "get":
        payload = {
            "current": get_current_timezone(),
            "timezones": list_timezones(),
        }
        print(json.dumps(payload, ensure_ascii=False))
        return 0

    if cmd == "set" and len(args) >= 2:
        result = set_system_timezone(args[1])
        print(json.dumps(result, ensure_ascii=False))
        return 0 if result.get("ok") else 1

    print(json.dumps({"ok": False, "error": "Usage: timezone_manager.py [get | set <IANA_TZ>]"}))
    return 1


if __name__ == "__main__":
    sys.exit(main())
