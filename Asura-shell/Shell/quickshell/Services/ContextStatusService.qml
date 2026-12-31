pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.Asura

Singleton {
    id: root

    property var micApps: []
    property var camApps: []
    property var screenApps: []
    property bool caffeineActive: false
    readonly property bool gameModeActive: Config.gameModeActive
    property var vpnNames: []
    property bool menuOpen: false

    readonly property bool recordingActive: RecorderService.isRecording
    readonly property bool dndActive: Config.cfg ? !Config.cfg.alertsPopups : false
    readonly property bool micActive: micApps.length > 0
    readonly property bool camActive: camApps.length > 0
    readonly property bool screenActive: screenApps.length > 0
    readonly property bool vpnActive: vpnNames.length > 0

    readonly property string scriptPath: (typeof Quickshell.shellPath === "function")
        ? Quickshell.shellPath("Services/context_status.py").toString()
        : (Quickshell.env("HOME") + "/.local/share/asura/Shell/quickshell/Services/context_status.py")

    readonly property var activeItems: {
        var items = [];

        if (root.recordingActive) {
            items.push({
                id: "recording",
                icon: "radio_button_checked",
                tone: "error",
                title: I18n.tr("Screen recording"),
                subtitle: RecorderService.recordingDisplayTime,
                actionLabel: I18n.tr("Stop"),
                actionTarget: ""
            });
        }

        if (root.screenActive) {
            items.push({
                id: "screen",
                icon: "screen_share",
                tone: "error",
                title: I18n.tr("Screen sharing"),
                subtitle: root.screenApps.join(", "),
                actionLabel: "",
                actionTarget: ""
            });
        }

        if (root.camActive) {
            items.push({
                id: "cam",
                icon: "videocam",
                tone: "success",
                title: I18n.tr("Camera in use"),
                subtitle: root.camApps.join(", "),
                actionLabel: "",
                actionTarget: ""
            });
        }

        if (root.micActive) {
            items.push({
                id: "mic",
                icon: AudioService.micMuted ? "mic_off" : "mic",
                tone: AudioService.micMuted ? "secondary" : "warning",
                title: AudioService.micMuted ? I18n.tr("Microphone muted") : I18n.tr("Microphone in use"),
                subtitle: root.micApps.join(", "),
                actionLabel: AudioService.micMuted ? I18n.tr("Unmute") : I18n.tr("Mute"),
                actionTarget: ""
            });
        }

        if (root.vpnActive) {
            items.push({
                id: "vpn",
                icon: "vpn_lock",
                tone: "primary",
                title: I18n.tr("VPN active"),
                subtitle: root.vpnNames.join(", "),
                actionLabel: I18n.tr("Disconnect"),
                actionTarget: root.vpnNames.length > 0 ? root.vpnNames[0] : ""
            });
        }

        if (root.dndActive) {
            items.push({
                id: "dnd",
                icon: "do_not_disturb_on",
                tone: "secondary",
                title: I18n.tr("Do Not Disturb"),
                subtitle: I18n.tr("Notifications paused"),
                actionLabel: I18n.tr("Disable"),
                actionTarget: ""
            });
        }

        if (root.caffeineActive) {
            items.push({
                id: "caffeine",
                icon: "coffee",
                tone: "primary",
                title: I18n.tr("Caffeine"),
                subtitle: I18n.tr("Keeping screen awake"),
                actionLabel: I18n.tr("Disable"),
                actionTarget: ""
            });
        }

        if (root.gameModeActive) {
            items.push({
                id: "gamemode",
                icon: "gamepad",
                tone: "tertiary",
                title: I18n.tr("Game Mode"),
                subtitle: I18n.tr("Performance optimizations active"),
                actionLabel: I18n.tr("Disable"),
                actionTarget: ""
            });
        }

        return items;
    }

    readonly property bool hasActiveItems: activeItems.length > 0
    readonly property int activeCount: activeItems.length

    function _arraysEqual(a, b) {
        if (!Array.isArray(a) || !Array.isArray(b) || a.length !== b.length)
            return false;
        for (var i = 0; i < a.length; i++) {
            if (a[i] !== b[i])
                return false;
        }
        return true;
    }

    function refresh() {
        if (probeProc.running)
            return;
        probeProc.running = true;
    }

    function triggerAction(itemId, target) {
        if (itemId === "recording") {
            stopRecording();
        } else if (itemId === "mic") {
            toggleMicMute();
        } else if (itemId === "dnd") {
            disableDnd();
        } else if (itemId === "caffeine") {
            disableCaffeine();
        } else if (itemId === "gamemode") {
            disableGameMode();
        } else if (itemId === "vpn") {
            disconnectVpn(target);
        }
    }

    function toggleMicMute() {
        AudioService.toggleMicMute();
    }

    function stopRecording() {
        if (RecorderService.isRecording)
            RecorderService.stopRecording();
    }

    function disableDnd() {
        if (Config.cfg)
            Config.cfg.alertsPopups = true;
    }

    function disableCaffeine() {
        root.caffeineActive = false;
        actionProc.command = [
            "bash", "-c",
            "if ! pidof hypridle >/dev/null 2>&1; then if [ -f \"$HOME/.config/hypr/scripts/caffeine.sh\" ]; then bash \"$HOME/.config/hypr/scripts/caffeine.sh\"; else nohup hypridle >/dev/null 2>&1 & fi; fi"
        ];
        actionProc.running = false;
        actionProc.running = true;
        postActionRefresh.restart();
    }

    function disableGameMode() {
        Config.setGameMode(false);
        postActionRefresh.restart();
    }

    function disconnectVpn(vpnName) {
        if (!vpnName || vpnName.length === 0)
            return;
        actionProc.command = ["nmcli", "connection", "down", String(vpnName)];
        actionProc.running = false;
        actionProc.running = true;
        postActionRefresh.restart();
    }

    Process {
        id: probeProc

        command: ["python3", root.scriptPath]

        stdout: StdioCollector {
            onStreamFinished: {
                if (!text || text.trim() === "")
                    return;
                try {
                    var data = JSON.parse(text.trim());
                    if (Array.isArray(data.micApps) && !root._arraysEqual(root.micApps, data.micApps))
                        root.micApps = data.micApps;
                    if (Array.isArray(data.camApps) && !root._arraysEqual(root.camApps, data.camApps))
                        root.camApps = data.camApps;
                    if (Array.isArray(data.screenApps) && !root._arraysEqual(root.screenApps, data.screenApps))
                        root.screenApps = data.screenApps;
                    if (typeof data.caffeineActive === "boolean" && root.caffeineActive !== data.caffeineActive)
                        root.caffeineActive = data.caffeineActive;
                    if (typeof data.gameModeActive === "boolean")
                        Config.syncGameModeState(data.gameModeActive);
                    if (Array.isArray(data.vpnNames) && !root._arraysEqual(root.vpnNames, data.vpnNames))
                        root.vpnNames = data.vpnNames;
                } catch (e) {
                }
            }
        }
    }

    Process {
        id: actionProc

        command: []
    }

    Timer {
        id: pollTimer

        interval: root.menuOpen ? 1500 : 3000
        repeat: true
        running: true
        triggeredOnStart: true
        onTriggered: root.refresh()
    }

    Timer {
        id: postActionRefresh

        interval: 450
        repeat: false
        onTriggered: root.refresh()
    }
}
