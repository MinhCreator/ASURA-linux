import importlib.util
import os
import pathlib
import tempfile
import unittest


def _load_context_status():
    path = (
        pathlib.Path(__file__).resolve().parent.parent
        / "Asura-shell"
        / "Shell"
        / "quickshell"
        / "Services"
        / "context_status.py"
    )
    spec = importlib.util.spec_from_file_location("context_status", path)
    mod = importlib.util.module_from_spec(spec)
    assert spec and spec.loader
    spec.loader.exec_module(mod)
    return mod


class TestContextStatus(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.mod = _load_context_status()

    def test_idle_empty_objects(self):
        result = self.mod.parse_pipewire_objects([])
        self.assertEqual(result, {"micApps": [], "camApps": [], "screenApps": []})

    def test_mic_filters_cava_monitors_and_suspended(self):
        objects = [
            {
                "id": 10,
                "type": "PipeWire:Interface:Node",
                "info": {
                    "state": "running",
                    "props": {
                        "media.class": "Stream/Input/Audio",
                        "application.name": "Discord",
                        "node.name": "discord-input",
                    },
                },
            },
            {
                "id": 11,
                "type": "PipeWire:Interface:Node",
                "info": {
                    "state": "running",
                    "props": {
                        "media.class": "Stream/Input/Audio",
                        "application.name": "cava",
                        "node.name": "cava-monitor",
                    },
                },
            },
            {
                "id": 12,
                "type": "PipeWire:Interface:Node",
                "info": {
                    "state": "running",
                    "props": {
                        "media.class": "Stream/Input/Audio",
                        "application.name": "OBS",
                        "stream.capture.sink": "true",
                    },
                },
            },
            {
                "id": 13,
                "type": "PipeWire:Interface:Node",
                "info": {
                    "state": "suspended",
                    "props": {
                        "media.class": "Stream/Input/Audio",
                        "application.name": "Firefox",
                    },
                },
            },
        ]
        result = self.mod.parse_pipewire_objects(objects)
        self.assertEqual(result["micApps"], ["Discord"])
        self.assertEqual(result["camApps"], [])
        self.assertEqual(result["screenApps"], [])

    def test_screenshare_does_not_trigger_camera(self):
        objects = [
            {
                "id": 65,
                "type": "PipeWire:Interface:Node",
                "info": {
                    "state": "suspended",
                    "props": {
                        "media.class": "Video/Source",
                        "node.name": "v4l2_input.usb",
                        "device.api": "v4l2",
                        "media.role": "Camera",
                    },
                },
            },
            {
                "id": 100,
                "type": "PipeWire:Interface:Node",
                "info": {
                    "state": "running",
                    "props": {
                        "media.class": "Video/Source",
                        "node.name": "xdph-streaming",
                        "application.name": "xdg-desktop-portal-hyprland",
                    },
                },
            },
            {
                "id": 101,
                "type": "PipeWire:Interface:Node",
                "info": {
                    "state": "running",
                    "props": {
                        "media.class": "Stream/Input/Video",
                        "application.name": "Vivaldi",
                    },
                },
            },
            {
                "id": 200,
                "type": "PipeWire:Interface:Link",
                "info": {
                    "output-node-id": 100,
                    "input-node-id": 101,
                    "state": "active",
                },
            },
        ]
        result = self.mod.parse_pipewire_objects(objects)
        self.assertEqual(result["screenApps"], ["Vivaldi"])
        self.assertEqual(result["camApps"], [])
        self.assertEqual(result["micApps"], [])

    def test_pipewire_camera_and_screenshare_simultaneous(self):
        objects = [
            {
                "id": 65,
                "type": "PipeWire:Interface:Node",
                "info": {
                    "state": "running",
                    "props": {
                        "media.class": "Video/Source",
                        "node.name": "v4l2_input.usb",
                        "device.api": "v4l2",
                        "media.role": "Camera",
                    },
                },
            },
            {
                "id": 66,
                "type": "PipeWire:Interface:Node",
                "info": {
                    "state": "running",
                    "props": {
                        "media.class": "Stream/Input/Video",
                        "application.name": "Snapshot",
                    },
                },
            },
            {
                "id": 100,
                "type": "PipeWire:Interface:Node",
                "info": {
                    "state": "running",
                    "props": {
                        "media.class": "Video/Source",
                        "node.name": "xdph-streaming",
                        "application.name": "xdg-desktop-portal-hyprland",
                    },
                },
            },
            {
                "id": 101,
                "type": "PipeWire:Interface:Node",
                "info": {
                    "state": "running",
                    "props": {
                        "media.class": "Stream/Input/Video",
                        "application.name": "Discord",
                    },
                },
            },
            {
                "id": 200,
                "type": "PipeWire:Interface:Link",
                "info": {"output-node-id": 65, "input-node-id": 66, "state": "active"},
            },
            {
                "id": 201,
                "type": "PipeWire:Interface:Link",
                "info": {"output-node-id": 100, "input-node-id": 101, "state": "active"},
            },
        ]
        result = self.mod.parse_pipewire_objects(objects)
        self.assertEqual(result["camApps"], ["Snapshot"])
        self.assertEqual(result["screenApps"], ["Discord"])

    def test_v4l2_direct_camera_detection_and_filtering(self):
        with tempfile.TemporaryDirectory() as tmp:
            proc_root = os.path.join(tmp, "proc")
            sys_base = os.path.join(tmp, "sys")

            os.makedirs(os.path.join(sys_base, "video0"))
            with open(os.path.join(sys_base, "video0", "name"), "w", encoding="utf-8") as f:
                f.write("Integrated Webcam\n")

            os.makedirs(os.path.join(sys_base, "video10"))
            with open(os.path.join(sys_base, "video10", "name"), "w", encoding="utf-8") as f:
                f.write("Hardware Video Decoder Codec\n")

            # Process 1001: Vivaldi using webcam /dev/video0
            os.makedirs(os.path.join(proc_root, "1001", "fd"))
            os.symlink("/dev/video0", os.path.join(proc_root, "1001", "fd", "42"))
            with open(os.path.join(proc_root, "1001", "comm"), "w", encoding="utf-8") as f:
                f.write("vivaldi-bin\n")

            # Process 1002: pipewire holding /dev/video0 (must be ignored)
            os.makedirs(os.path.join(proc_root, "1002", "fd"))
            os.symlink("/dev/video0", os.path.join(proc_root, "1002", "fd", "12"))
            with open(os.path.join(proc_root, "1002", "comm"), "w", encoding="utf-8") as f:
                f.write("pipewire\n")

            # Process 1003: mpv using hardware codec /dev/video10 (must be ignored)
            os.makedirs(os.path.join(proc_root, "1003", "fd"))
            os.symlink("/dev/video10", os.path.join(proc_root, "1003", "fd", "9"))
            with open(os.path.join(proc_root, "1003", "comm"), "w", encoding="utf-8") as f:
                f.write("mpv\n")

            apps = self.mod.probe_v4l2_camera_apps(proc_root=proc_root, sys_base=sys_base)
            self.assertEqual(apps, ["Vivaldi"])


if __name__ == "__main__":
    unittest.main()
