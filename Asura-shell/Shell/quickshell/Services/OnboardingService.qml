pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.Asura

Singleton {
    id: root

    property bool visible: false
    property int currentStep: 0
    readonly property int totalSteps: 9
    readonly property int shortcutsChallengeStep: 7
    property string targetMonitor: ""

    property bool shortcutsChallengeCompleted: false
    property bool shortcutsChallengeTimedOut: false
    property int shortcutsChallengeRemaining: 15
    readonly property bool canAdvanceCurrentStep: currentStep !== shortcutsChallengeStep
        || shortcutsChallengeCompleted
        || shortcutsChallengeTimedOut

    property string currentTimezone: ""
    property var availableTimezones: []
    property bool timezoneLoading: false
    property bool timezoneBusy: false
    property string timezoneError: ""
    property bool timezoneAppliedOnce: false

    property bool _autoCheckDone: false

    readonly property string timezoneScriptPath: {
        var p = (typeof Quickshell.shellPath === "function")
            ? Quickshell.shellPath("Services/timezone_manager.py").toString()
            : (Quickshell.env("HOME") + "/.local/share/asura/Shell/quickshell/Services/timezone_manager.py");
        return p.replace(/^file:\/\//, "").replace(/^file:/, "");
    }

    readonly property string wallpapersDir: {
        var p = (typeof Quickshell.shellPath === "function")
            ? Quickshell.shellPath("Assets/Wallpapers").toString()
            : (Quickshell.env("HOME") + "/.local/share/asura/Shell/quickshell/Assets/Wallpapers");
        return p.replace(/^file:\/\//, "").replace(/^file:/, "");
    }

    readonly property var bundledWallpapers: [
        { "file": "abstract/indigo.png", "label": "Indigo" },
        { "file": "abstract/indigo-light.png", "label": "Indigo Light" },
        { "file": "abstract/midnight.png", "label": "Midnight" },
        { "file": "abstract/turquoise.png", "label": "Turquoise" },
        { "file": "landscape/highland-forest.jpg", "label": "Forest" },
        { "file": "landscape/spacex-orbit.jpg", "label": "Orbit" }
    ]

    function wallpaperFullPath(filename) {
        return root.wallpapersDir + "/" + filename;
    }

    function resetShortcutsChallenge() {
        root.shortcutsChallengeCompleted = false;
        root.shortcutsChallengeTimedOut = false;
        root.shortcutsChallengeRemaining = 15;
    }

    function markShortcutsChallengeCompleted() {
        root.shortcutsChallengeCompleted = true;
        root.shortcutsChallengeRemaining = 0;
    }

    function open(monitorName) {
        MenuService.closeAll();
        root.targetMonitor = (monitorName && monitorName !== "") ? monitorName : MenuService.getFocusedMonitorName();
        root.currentStep = 0;
        root.timezoneError = "";
        root.resetShortcutsChallenge();
        root.visible = true;
        KeyboardService.loadSettings();
        WindowService.refresh();
        if (root.availableTimezones.length === 0)
            root.loadTimezones();
    }

    function close(markCompleted) {
        if (markCompleted !== false && Config.cfg) {
            if (Config.cfg.onboardingCompleted !== true) {
                Config.cfg.onboardingCompleted = true;
                Config.save();
            }
        }
        root.visible = false;
    }

    function toggle(monitorName) {
        if (root.visible)
            root.close(false);
        else
            root.open(monitorName);
    }

    function nextStep() {
        if (!root.canAdvanceCurrentStep)
            return;
        if (root.currentStep < root.totalSteps - 1)
            root.currentStep++;
        else
            root.close(true);
    }

    function prevStep() {
        if (root.currentStep > 0)
            root.currentStep--;
    }

    function goToStep(stepIdx) {
        var clamped = Math.max(0, Math.min(root.totalSteps - 1, stepIdx));
        if (clamped > root.shortcutsChallengeStep && !root.canAdvanceCurrentStep)
            return;
        root.currentStep = clamped;
    }

    function loadTimezones() {
        if (tzGetProc.running)
            return;
        root.timezoneLoading = true;
        tzGetProc.command = ["python3", root.timezoneScriptPath, "get"];
        tzGetProc.running = true;
    }

    function setTimezone(tzId) {
        if (!tzId || root.timezoneBusy)
            return;
        if (tzId === root.currentTimezone) {
            root.timezoneError = "";
            return;
        }
        root.timezoneBusy = true;
        root.timezoneError = "";
        tzSetProc.command = ["python3", root.timezoneScriptPath, "set", String(tzId)];
        tzSetProc.running = false;
        tzSetProc.running = true;
    }

    function _checkFirstBoot() {
        if (root._autoCheckDone || !Config.ready || !Config.cfg)
            return;
        root._autoCheckDone = true;
        if (Config.cfg.onboardingCompleted === false)
            firstBootTimer.start();
    }

    Timer {
        id: firstBootTimer

        interval: 600
        repeat: false
        onTriggered: {
            if (Config.cfg && Config.cfg.onboardingCompleted === false && !root.visible)
                root.open("");
        }
    }

    Timer {
        id: challengeCountdownTimer

        interval: 1000
        repeat: true
        running: root.visible
            && root.currentStep === root.shortcutsChallengeStep
            && !root.shortcutsChallengeCompleted
            && !root.shortcutsChallengeTimedOut
        onTriggered: {
            if (root.shortcutsChallengeRemaining > 1) {
                root.shortcutsChallengeRemaining--;
            } else {
                root.shortcutsChallengeRemaining = 0;
                root.shortcutsChallengeTimedOut = true;
            }
        }
    }

    Connections {
        target: MenuService

        function onToggleShortcutsOverlayRequested() {
            if (root.visible && root.currentStep === root.shortcutsChallengeStep)
                root.markShortcutsChallengeCompleted();
        }

        function onOpenShortcutsOverlayRequested() {
            if (root.visible && root.currentStep === root.shortcutsChallengeStep)
                root.markShortcutsChallengeCompleted();
        }
    }

    Connections {
        target: Config
        function onReadyChanged() {
            root._checkFirstBoot();
        }
    }

    Component.onCompleted: {
        root._checkFirstBoot();
    }

    Process {
        id: tzGetProc

        command: []
        stdout: StdioCollector {
            onStreamFinished: {
                root.timezoneLoading = false;
                if (!text || text.trim() === "")
                    return;
                try {
                    var parsed = JSON.parse(text.trim());
                    if (parsed.current)
                        root.currentTimezone = parsed.current;
                    if (Array.isArray(parsed.timezones))
                        root.availableTimezones = parsed.timezones;
                } catch (e) {
                }
            }
        }
        onExited: root.timezoneLoading = false
    }

    Process {
        id: tzSetProc

        command: []
        stdout: StdioCollector {
            onStreamFinished: {
                root.timezoneBusy = false;
                if (!text || text.trim() === "")
                    return;
                try {
                    var parsed = JSON.parse(text.trim());
                    if (parsed.timezone)
                        root.currentTimezone = parsed.timezone;
                    if (parsed.ok) {
                        root.timezoneError = "";
                        root.timezoneAppliedOnce = true;
                    } else {
                        root.timezoneError = parsed.error || I18n.tr("Could not change system timezone");
                    }
                } catch (e) {
                }
            }
        }
        onExited: root.timezoneBusy = false
    }

    IpcHandler {
        target: "onboarding"

        function open() {
            root.open("");
        }

        function close() {
            root.close(false);
        }

        function toggle() {
            root.toggle("");
        }
    }
}
