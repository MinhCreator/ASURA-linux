#!/usr/bin/env python3
"""Lightweight contextual status probe for Asura Shell.

Inspects PipeWire (pw-dump) for active microphone, camera, and screencast
streams (correlating PipeWire links so screen-sharing video streams never
trigger the camera indicator), inspects /proc/*/fd for direct V4L2 (/dev/video*)
camera usage (browsers, Discord, OBS, etc.), plus Caffeine (hypridle),
Game Mode (/tmp/gamemode_on), and active NetworkManager VPN connections.
Prints a single compact JSON object to stdout.
"""

from __future__ import annotations

import json
import os
import subprocess
import sys
from typing import Any

IGNORED_AUDIO_APPS = {
    "cava",
    "easyeffects",
    "pavucontrol",
    "pulseaudio volume control",
    "pipewire",
    "wireplumber",
    "quickshell",
    "asura",
    "asura-shell",
}

IGNORED_V4L2_PROCS = {
    "pipewire",
    "pipewire-pulse",
    "wireplumber",
    "xdg-desktop-portal",
    "xdg-desktop-portal-hyprland",
    "xdg-desktop-portal-gtk",
    "xdg-desktop-portal-wlr",
    "systemd-udevd",
    "udevd",
}

NON_CAMERA_V4L2_KEYWORDS = (
    "codec",
    "decoder",
    "encoder",
    "mem2mem",
    "m2m",
    "isp",
    "vivid",
)

KNOWN_PROC_NAMES = {
    "vivaldi-bin": "Vivaldi",
    "vivaldi": "Vivaldi",
    "chrome": "Chrome",
    "chromium": "Chromium",
    "brave": "Brave",
    "firefox": "Firefox",
    "firefox-bin": "Firefox",
    "librewolf": "LibreWolf",
    "zen-bin": "Zen Browser",
    "obs": "OBS",
    "discord": "Discord",
    "vesktop": "Vesktop",
    "zoom": "Zoom",
    "teams": "Teams",
    "slack": "Slack",
    "telegram-desktop": "Telegram",
    "snapshot": "Snapshot",
    "cheese": "Cheese",
    "guvcview": "Guvcview",
    "mpv": "mpv",
    "vlc": "VLC",
    "ffmpeg": "FFmpeg",
}


def _clean_app_name(props: dict[str, Any]) -> str:
    for key in ("application.name", "node.description", "node.nick", "media.name", "node.name"):
        val = props.get(key)
        if isinstance(val, str) and val.strip():
            return val.strip()
    return "Application"


def _is_screen_source(props: dict[str, Any]) -> bool:
    media_class = str(props.get("media.class") or "")
    node_name = str(props.get("node.name") or "").lower()
    media_name = str(props.get("media.name") or "").lower()
    app_lower = _clean_app_name(props).lower()
    return (
        "xdg-desktop-portal" in node_name
        or "xdg-desktop-portal" in app_lower
        or "screencast" in media_name
        or "screen-cast" in media_name
        or "xdph-streaming" in node_name
        or (
            "Video/Source" in media_class
            and ("portal" in node_name or "hyprland" in node_name or "screen" in media_name)
        )
    )


def _is_camera_source(props: dict[str, Any]) -> bool:
    if _is_screen_source(props):
        return False
    media_class = str(props.get("media.class") or "")
    node_name = str(props.get("node.name") or "").lower()
    media_role = str(props.get("media.role") or "").lower()
    device_api = str(props.get("device.api") or "").lower()
    return media_class == "Video/Source" and (
        "v4l2" in node_name
        or "libcamera" in node_name
        or device_api in ("v4l2", "libcamera")
        or media_role == "camera"
    )


def parse_pipewire_objects(objects: list[dict[str, Any]]) -> dict[str, list[str]]:
    """Extract running microphone, camera, and screen-sharing app lists from pw-dump JSON."""
    mic_apps: list[str] = []
    cam_apps: list[str] = []
    screen_apps: list[str] = []

    seen_mic: set[str] = set()
    seen_cam: set[str] = set()
    seen_screen: set[str] = set()

    # Pass 1: Index all nodes and classify video sources
    screen_source_ids: set[int] = set()
    cam_source_ids: set[int] = set()
    running_screen_source_ids: set[int] = set()
    running_cam_source_ids: set[int] = set()
    running_nodes: list[tuple[int | None, dict[str, Any]]] = []

    for obj in objects:
        if not isinstance(obj, dict) or obj.get("type") != "PipeWire:Interface:Node":
            continue
        node_id = obj.get("id")
        info = obj.get("info") or {}
        props = info.get("props") or {}
        is_running = info.get("state") == "running"

        if isinstance(node_id, int):
            if _is_screen_source(props):
                screen_source_ids.add(node_id)
                if is_running:
                    running_screen_source_ids.add(node_id)
            elif _is_camera_source(props):
                cam_source_ids.add(node_id)
                if is_running:
                    running_cam_source_ids.add(node_id)

        if is_running:
            running_nodes.append((node_id if isinstance(node_id, int) else None, props))

    # Pass 2: Build input_node -> set[output_node] graph from PipeWire links
    input_to_outputs: dict[int, set[int]] = {}
    for obj in objects:
        if not isinstance(obj, dict) or obj.get("type") != "PipeWire:Interface:Link":
            continue
        info = obj.get("info") or {}
        props = info.get("props") or {}
        out_id = info.get("output-node-id", props.get("link.output.node"))
        in_id = info.get("input-node-id", props.get("link.input.node"))
        try:
            out_int = int(out_id)
            in_int = int(in_id)
        except (TypeError, ValueError):
            continue
        input_to_outputs.setdefault(in_int, set()).add(out_int)

    # Pass 3: Classify running nodes cleanly without confusing screencast streams with camera
    linked_screen_consumers = False
    linked_cam_consumers = False

    for node_id, props in running_nodes:
        media_class = str(props.get("media.class") or "")
        node_name = str(props.get("node.name") or "").lower()
        media_name = str(props.get("media.name") or "").lower()
        media_role = str(props.get("media.role") or "").lower()
        app_name = _clean_app_name(props)
        app_lower = app_name.lower()

        if media_class == "Stream/Input/Video":
            linked_outputs = input_to_outputs.get(node_id, set()) if node_id is not None else set()
            is_linked_to_screen = bool(linked_outputs & screen_source_ids)
            is_linked_to_cam = bool(linked_outputs & cam_source_ids)

            if is_linked_to_screen or (
                not is_linked_to_cam
                and bool(running_screen_source_ids)
                and not bool(running_cam_source_ids)
            ):
                linked_screen_consumers = True
                if app_lower not in seen_screen:
                    seen_screen.add(app_lower)
                    screen_apps.append(app_name)
            elif is_linked_to_cam or media_role == "camera" or "camera" in media_name or "webcam" in media_name:
                linked_cam_consumers = True
                if app_lower not in seen_cam:
                    seen_cam.add(app_lower)
                    cam_apps.append(app_name)
            continue

        if media_class == "Stream/Input/Audio":
            if str(props.get("stream.capture.sink") or "").lower() == "true":
                continue
            if "monitor" in media_name or "monitor" in node_name:
                continue
            if app_lower in IGNORED_AUDIO_APPS or any(ign in app_lower for ign in ("cava", "visualizer")):
                continue
            if app_lower not in seen_mic:
                seen_mic.add(app_lower)
                mic_apps.append(app_name)

    # Fallback labels when a Video/Source is running without a named Stream/Input/Video consumer
    if running_screen_source_ids and not linked_screen_consumers:
        for node_id, props in running_nodes:
            if node_id in running_screen_source_ids:
                app_name = _clean_app_name(props)
                app_lower = app_name.lower()
                label = "Screen Cast" if ("portal" in app_lower or "xdph" in app_lower) else app_name
                key = label.lower()
                if key not in seen_screen:
                    seen_screen.add(key)
                    screen_apps.append(label)

    if running_cam_source_ids and not linked_cam_consumers:
        for node_id, props in running_nodes:
            if node_id in running_cam_source_ids:
                label = _clean_app_name(props)
                key = label.lower()
                if key not in seen_cam:
                    seen_cam.add(key)
                    cam_apps.append(label)

    return {
        "micApps": mic_apps,
        "camApps": cam_apps,
        "screenApps": screen_apps,
    }


def _is_camera_v4l2_device(dev_path: str, sys_base: str = "/sys/class/video4linux") -> bool:
    dev_name = os.path.basename(dev_path)
    name_file = os.path.join(sys_base, dev_name, "name")
    try:
        with open(name_file, "r", encoding="utf-8", errors="ignore") as f:
            hw_name = f.read().strip().lower()
        if any(kw in hw_name for kw in NON_CAMERA_V4L2_KEYWORDS):
            return False
    except OSError:
        pass
    return True


def _friendly_proc_name(comm: str, cmdline: str = "") -> str:
    low_comm = comm.strip().lower()
    if low_comm in KNOWN_PROC_NAMES:
        return KNOWN_PROC_NAMES[low_comm]
    low_cmd = cmdline.lower()
    for token, pretty in (
        ("vivaldi", "Vivaldi"),
        ("chromium", "Chromium"),
        ("google-chrome", "Chrome"),
        ("brave", "Brave"),
        ("firefox", "Firefox"),
        ("vesktop", "Vesktop"),
        ("discord", "Discord"),
        ("zoom", "Zoom"),
        ("slack", "Slack"),
        ("teams", "Teams"),
        ("obs", "OBS"),
    ):
        if token in low_cmd:
            return pretty
    cleaned = comm.strip()
    if cleaned.endswith("-bin"):
        cleaned = cleaned[:-4]
    return cleaned[:1].upper() + cleaned[1:] if cleaned else "Camera"


def probe_v4l2_camera_apps(proc_root: str = "/proc", sys_base: str = "/sys/class/video4linux") -> list[str]:
    """Scan /proc/<pid>/fd for user applications holding a /dev/video* camera open."""
    apps: list[str] = []
    seen: set[str] = set()
    try:
        entries = os.listdir(proc_root)
    except OSError:
        return apps

    for pid in entries:
        if not pid.isdigit():
            continue
        fd_dir = os.path.join(proc_root, pid, "fd")
        try:
            fds = os.listdir(fd_dir)
        except OSError:
            continue

        has_camera_fd = False
        for fd in fds:
            try:
                target = os.readlink(os.path.join(fd_dir, fd))
            except OSError:
                continue
            if target.startswith("/dev/video") and _is_camera_v4l2_device(target, sys_base=sys_base):
                has_camera_fd = True
                break

        if not has_camera_fd:
            continue

        try:
            with open(os.path.join(proc_root, pid, "comm"), "r", encoding="utf-8", errors="ignore") as f:
                comm = f.read().strip()
        except OSError:
            continue

        low_comm = comm.lower()
        if not low_comm or low_comm in IGNORED_V4L2_PROCS or low_comm.startswith("xdg-desktop-portal"):
            continue

        cmdline = ""
        try:
            with open(os.path.join(proc_root, pid, "cmdline"), "r", encoding="utf-8", errors="ignore") as f:
                cmdline = f.read().replace("\x00", " ").strip()
        except OSError:
            pass

        label = _friendly_proc_name(comm, cmdline)
        key = label.lower()
        if key not in seen:
            seen.add(key)
            apps.append(label)

    return apps


def probe_pipewire() -> dict[str, list[str]]:
    try:
        res = subprocess.run(
            ["pw-dump"],
            capture_output=True,
            text=True,
            timeout=1.5,
            check=False,
        )
        if res.returncode == 0 and res.stdout.strip():
            data = json.loads(res.stdout)
            if isinstance(data, list):
                return parse_pipewire_objects(data)
    except Exception:
        pass
    return {"micApps": [], "camApps": [], "screenApps": []}


def is_process_running(proc_name: str) -> bool:
    """Check /proc directly for a process comm without spawning a subprocess."""
    try:
        for entry in os.listdir("/proc"):
            if not entry.isdigit():
                continue
            try:
                with open(f"/proc/{entry}/comm", "r", encoding="utf-8", errors="ignore") as f:
                    if f.read().strip() == proc_name:
                        return True
            except OSError:
                continue
    except OSError:
        pass
    return False


def probe_vpns() -> list[str]:
    vpns: list[str] = []
    try:
        res = subprocess.run(
            ["nmcli", "-t", "-f", "NAME,TYPE,STATE", "connection", "show", "--active"],
            capture_output=True,
            text=True,
            timeout=1.5,
            check=False,
        )
        if res.returncode == 0:
            for line in res.stdout.splitlines():
                parts = line.split(":")
                if len(parts) >= 3:
                    name, ctype, state = parts[0].strip(), parts[1].strip().lower(), parts[2].strip().lower()
                    if state == "activated" and ctype in ("vpn", "wireguard"):
                        vpns.append(name)
    except Exception:
        pass
    return vpns


def collect_status() -> dict[str, Any]:
    pw = probe_pipewire()
    cam_apps = list(pw["camApps"])
    seen_cam = {a.lower() for a in cam_apps}
    for app in probe_v4l2_camera_apps():
        if app.lower() not in seen_cam:
            seen_cam.add(app.lower())
            cam_apps.append(app)

    # Caffeine is active when hypridle is NOT running (matching DashboardTab / AppLauncher)
    caffeine_active = not is_process_running("hypridle")
    gamemode_active = os.path.exists("/tmp/gamemode_on")
    vpns = probe_vpns()

    return {
        "micApps": pw["micApps"],
        "camApps": cam_apps,
        "screenApps": pw["screenApps"],
        "caffeineActive": caffeine_active,
        "gameModeActive": gamemode_active,
        "vpnNames": vpns,
    }


def main() -> int:
    print(json.dumps(collect_status(), ensure_ascii=False))
    return 0


if __name__ == "__main__":
    sys.exit(main())
