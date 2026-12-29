import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import qs.Animations
import qs.Asura
import qs.Services
import "LauncherVariants.js" as LauncherVariants
import "LauncherUtils.js" as LauncherUtils

Item {
    id: root

    property bool isOpen: false
    property bool externalSearchBar: false
    property bool searchAtBottom: false
    property string launcherMode: Config.effectiveLauncherMode
    readonly property var variantMeta: LauncherVariants.getVariant(launcherMode)
    readonly property bool hasCoverVariant: Boolean(variantMeta && variantMeta.coverComponent && variantMeta.coverComponent !== "")
    readonly property bool showingCover: hasCoverVariant
        && Boolean(variantMeta.hideDefaultListWhenIdle)
        && coverLoader.status !== Loader.Error
        && !showingShellOutput
        && !gridMode
        && !isSearching
        && commandSubMode === ""
    property real uiScale: 1.1
    property real introItems: 0
    readonly property real charSlotWidth: charMetrics.width > 0 ? charMetrics.width : 11.4 * uiScale
    property real scrollOffset: 0
    property string searchQuery: ""
    property int selectedIndex: 0
    property string shellOutput: ""
    property bool showingShellOutput: false
    property string commandSubMode: ""
    property bool gridMode: false
    readonly property int gridCols: Math.max(3, Math.floor((panelW - Math.round(24 * uiScale)) / Math.round(92 * uiScale)))

    readonly property var allApps: {
        var hiddenList = Config.cfg ? Config.toArray(Config.cfg.launcherHiddenApps) : [];
        return DesktopEntries.applications.values.filter(function(e) {
            if (!e || !e.id)
                return false;
            var normId = e.id.replace(/\.desktop$/i, "");
            for (var i = 0; i < hiddenList.length; i++) {
                var normHidden = String(hiddenList[i] || "").replace(/\.desktop$/i, "");
                if (normHidden === normId)
                    return false;
            }
            return true;
        }).sort(function(a, b) {
            return (a.name || "").localeCompare(b.name || "");
        });
    }

    function syncLauncherIcons() {
        var icons = [];
        var list = allApps || [];
        for (var i = 0; i < list.length; i++) {
            if (list[i] && list[i].icon)
                icons.push(list[i].icon);
        }
        if (icons.length > 0)
            GtkThemeService.resolveIcons(icons);
    }

    onAllAppsChanged: syncLauncherIcons()

    readonly property string trimmedQuery: searchQuery.trim()
    readonly property bool isSearching: trimmedQuery !== ""
    readonly property bool isCommandMode: trimmedQuery.startsWith(">")
    readonly property bool isCalculatorMode: trimmedQuery.startsWith("=")
    readonly property bool isShellMode: trimmedQuery.startsWith("!")
    readonly property bool isWebSearchMode: trimmedQuery.startsWith("?")
    readonly property bool isClipboardMode: /^(cb|clip)(\s|$)/i.test(trimmedQuery)
    readonly property bool isWindowMode: trimmedQuery.startsWith("@")
    readonly property bool isQuickTaskMode: trimmedQuery.startsWith("+") || /^todo(\s|$)/i.test(trimmedQuery)
    readonly property bool isQuickTimerMode: /^(timer|pomo|pomodoro|stopwatch)(\s|$)/i.test(trimmedQuery)
    readonly property bool isEmojiMode: trimmedQuery.startsWith(":") || /^emoji(\s|$)/i.test(trimmedQuery)
    readonly property string activeModeIcon: isCalculatorMode ? "calculate"
        : isShellMode ? "terminal"
        : isCommandMode ? "keyboard_command_key"
        : isWebSearchMode ? "public"
        : isClipboardMode ? "content_paste"
        : isWindowMode ? "tab"
        : isQuickTaskMode ? "add_task"
        : isQuickTimerMode ? "timer"
        : isEmojiMode ? "mood"
        : (gridMode ? "apps" : "search")
    readonly property string placeholderText: gridMode ? I18n.tr("All Applications") : I18n.tr("Search apps…")

    function copyToClipboard(txt) {
        var val = String(txt || "");
        if (val.length === 0)
            return;
        if (typeof Quickshell.clipboardText !== "undefined")
            Quickshell.clipboardText = val;
        Quickshell.execDetached(["wl-copy", "--", val]);
    }

    onIsClipboardModeChanged: {
        if (isClipboardMode)
            ClipboardService.refresh();
    }

    property var _pendingFocusToplevel: null
    property string _pendingFocusAddr: ""
    property string _pendingFocusWs: ""
    property bool caffeineActive: false
    property bool gameModeActive: false
    property var _tzOffsetCache: ({})
    property string _tzPendingName: ""
    property string _tzStdoutBuf: ""

    function requestTimezoneOffset(tzName) {
        if (!tzName || _tzOffsetCache[tzName] !== undefined)
            return;
        if (launcherTzProc.running && _tzPendingName === tzName)
            return;
        _tzPendingName = tzName;
        _tzStdoutBuf = "";
        var py = "import json,sys\nfrom datetime import datetime\nfrom zoneinfo import ZoneInfo\n"
            + "tz=sys.argv[1]\noff=datetime.now().astimezone().astimezone(ZoneInfo(tz)).utcoffset()\n"
            + "print(json.dumps({tz: int(off.total_seconds()//60) if off is not None else 0}))";
        launcherTzProc.running = false;
        launcherTzProc.command = ["python3", "-c", py, tzName];
        launcherTzProc.running = true;
    }

    Process {
        id: launcherTzProc

        stdout: SplitParser {
            onRead: (data) => {
                root._tzStdoutBuf += data;
            }
        }
        onExited: (exitCode) => {
            if (exitCode !== 0 || root._tzStdoutBuf.trim().length === 0)
                return;
            try {
                var parsed = JSON.parse(root._tzStdoutBuf.trim());
                if (parsed && typeof parsed === "object") {
                    var next = Object.assign({}, root._tzOffsetCache, parsed);
                    root._tzOffsetCache = next;
                }
            } catch (e) {
            }
        }
    }

    function refreshControlToggleStates() {
        if (!checkCaffeineProc.running)
            checkCaffeineProc.running = true;
        if (!checkGameModeProc.running)
            checkGameModeProc.running = true;
    }

    Process {
        id: checkCaffeineProc

        command: ["pidof", "hypridle"]
        running: false
        onExited: (exitCode) => {
            root.caffeineActive = (exitCode !== 0);
            running = false;
        }
    }

    Process {
        id: checkGameModeProc

        command: ["test", "-f", "/tmp/gamemode_on"]
        running: false
        onExited: (exitCode) => {
            root.gameModeActive = (exitCode === 0);
            running = false;
        }
    }

    Process {
        id: runCaffeineProc

        command: [
            "bash", "-c",
            "if [ -f \"$HOME/.config/hypr/scripts/caffeine.sh\" ]; then bash \"$HOME/.config/hypr/scripts/caffeine.sh\"; elif pidof hypridle >/dev/null 2>&1; then pkill hypridle; else nohup hypridle >/dev/null 2>&1 & fi"
        ]
        running: false
        onExited: {
            running = false;
            checkCaffeineProc.running = true;
        }
    }

    Process {
        id: runGameModeProc

        command: [
            "bash", "-c",
            "if [ -f \"$HOME/.config/hypr/scripts/gamemode.sh\" ]; then bash \"$HOME/.config/hypr/scripts/gamemode.sh\"; elif [ -f /tmp/gamemode_on ]; then rm -f /tmp/gamemode_on && hyprctl reload; else touch /tmp/gamemode_on && hyprctl reload; fi"
        ]
        running: false
        onExited: {
            running = false;
            checkGameModeProc.running = true;
        }
    }

    Timer {
        id: windowFocusTimer

        interval: 80
        repeat: false
        onTriggered: {
            var tl = root._pendingFocusToplevel;
            var addr = root._pendingFocusAddr;
            var ws = root._pendingFocusWs;
            root._pendingFocusToplevel = null;
            root._pendingFocusAddr = "";
            root._pendingFocusWs = "";
            if (ws !== "")
                Hyprland.dispatch("workspace " + ws);
            if (tl && tl.wayland)
                tl.wayland.activate();
            if (addr !== "")
                Hyprland.dispatch("focuswindow address:" + addr);
        }
    }

    onIsWindowModeChanged: {
        if (isWindowMode)
            Hyprland.refreshToplevels();
    }

    function parseDurationSeconds(raw) {
        var s = (raw || "").trim().toLowerCase();
        if (s.length === 0)
            return 0;
        if (/^\d+$/.test(s))
            return parseInt(s, 10) * 60;
        var total = 0;
        var matched = false;
        var re = /(\d+)\s*(h|hr|hrs|m|min|mins|s|sec|secs)/g;
        var m;
        while ((m = re.exec(s)) !== null) {
            matched = true;
            var val = parseInt(m[1], 10);
            var unit = m[2].charAt(0);
            if (unit === "h")
                total += val * 3600;
            else if (unit === "m")
                total += val * 60;
            else if (unit === "s")
                total += val;
        }
        return matched ? total : 0;
    }

    function formatTimerDuration(secs) {
        var s = Math.max(0, Math.round(secs || 0));
        var h = Math.floor(s / 3600);
        var m = Math.floor((s % 3600) / 60);
        var r = s % 60;
        if (h > 0)
            return h + "h" + (m > 0 ? (" " + m + "m") : "");
        if (m > 0)
            return m + "m" + (r > 0 ? (" " + r + "s") : "");
        return r + "s";
    }

    IpcHandler {
        target: "applauncher"
        function search(query: string) {
            root.searchQuery = query;
            searchInput.text = query;
        }
    }
    function getBaseCommands() {
        var cfg = Config.cfg;
        var isDynamic = cfg ? cfg.colorsAutoGenerate : false;
        var currentScheme = cfg ? cfg.scheme : "";
        var currentTheme = cfg ? cfg.theme : "";
        var menus = [];
        menus.push({
            "isCommand": true,
            "switchesView": true,
            "customIcon": true,
            "id": "cmd_wallpaper",
            "name": I18n.tr("Wallpaper"),
            "icon": "󰸉",
            "badge": "",
            "execute": function() {
                root.requestWallpaper();
            }
        });
        menus.push({
            "isCommand": true,
            "switchesView": true,
            "customIcon": true,
            "id": "cmd_presets",
            "name": I18n.tr("Themes"),
            "icon": "󰸌",
            "badge": "",
            "execute": function() {
                root.requestPresets();
            }
        });
        menus.push({
            "isCommand": true,
            "customIcon": true,
            "id": "cmd_lock",
            "name": I18n.tr("Lock Screen"),
            "icon": "󰌾",
            "badge": "",
            "execute": function() {
                root.hideLauncher();
                LockScreenService.lock();
            }
        });
        menus.push({
            "isCommand": true,
            "customIcon": true,
            "id": "cmd_config",
            "name": I18n.tr("Settings"),
            "icon": "󰒓",
            "badge": "",
            "execute": function() {
                root.hideLauncher();
                root.requestOpenMenu("controlpanel", "system");
            }
        });
        menus.push({
            "isCommand": true,
            "customIcon": true,
            "id": "cmd_shortcuts_keybinds_atalhos",
            "name": I18n.tr("Shortcuts & Keybinds"),
            "icon": "󰌌",
            "badge": "OSD",
            "execute": function() {
                root.hideLauncher();
                MenuService.openShortcutsOverlay(root.focusedMonitorName);
            }
        });
        menus.push({
            "isCommand": true,
            "customIcon": true,
            "id": "cmd_dark",
            "name": I18n.tr("Dark Mode"),
            "icon": "󰖔",
            "badge": cfg && cfg.isDarkMode ? "on" : "off",
            "execute": function() {
                if (Config.cfg) {
                    Config.cfg.isDarkMode = true;
                    Config.save();
                }
            }
        });
        menus.push({
            "isCommand": true,
            "customIcon": true,
            "id": "cmd_light",
            "name": I18n.tr("Light Mode"),
            "icon": "󰖙",
            "badge": cfg && !cfg.isDarkMode ? "on" : "off",
            "execute": function() {
                if (Config.cfg) {
                    Config.cfg.isDarkMode = false;
                    Config.save();
                }
            }
        });
        menus.push({
            "isCommand": true,
            "customIcon": true,
            "stayOpen": true,
            "id": "cmd_palette",
            "name": I18n.tr("Palette"),
            "icon": "󰏘",
            "badge": isDynamic ? "dynamic" : currentTheme,
            "execute": function() {
                root.commandSubMode = "palette";
            }
        });
        menus.push({
            "isCommand": true,
            "customIcon": true,
            "stayOpen": true,
            "id": "cmd_scheme",
            "name": I18n.tr("Scheme"),
            "icon": "󰸌",
            "badge": isDynamic ? currentScheme : "",
            "execute": function() {
                root.commandSubMode = "scheme";
            }
        });
        menus.push({
            "isCommand": true,
            "customIcon": true,
            "id": "cmd_tasks_todo_tarefas",
            "name": I18n.tr("Open Tasks (TODO.md)"),
            "icon": "󰄲",
            "badge": "TASKS",
            "execute": function() {
                root.hideLauncher();
                TaskService.openTodoFile();
            }
        });
        menus.push({
            "isCommand": true,
            "customIcon": true,
            "stayOpen": true,
            "id": "cmd_power_menu_desligar",
            "name": I18n.tr("Power Menu"),
            "icon": "󰐥",
            "badge": "POWER",
            "execute": function() {
                root.commandSubMode = "power";
            }
        });
        menus.push({
            "isCommand": true,
            "customIcon": true,
            "id": "cmd_suspend",
            "name": I18n.tr("Suspend"),
            "icon": "󰤄",
            "badge": "POWER",
            "execute": function() {
                root.hideLauncher();
                Quickshell.execDetached(["systemctl", "suspend"]);
            }
        });
        menus.push({
            "isCommand": true,
            "customIcon": true,
            "id": "cmd_hibernate",
            "name": I18n.tr("Hibernate"),
            "icon": "󰒲",
            "badge": "POWER",
            "execute": function() {
                root.hideLauncher();
                Quickshell.execDetached(["systemctl", "hibernate"]);
            }
        });
        menus.push({
            "isCommand": true,
            "customIcon": true,
            "id": "cmd_logout",
            "name": I18n.tr("Log Out"),
            "icon": "󰍃",
            "badge": "SESSION",
            "execute": function() {
                root.hideLauncher();
                Quickshell.execDetached(["killall", "Hyprland"]);
            }
        });
        menus.push({
            "isCommand": true,
            "customIcon": true,
            "id": "cmd_reboot",
            "name": I18n.tr("Reboot"),
            "icon": "󰜉",
            "badge": "POWER",
            "execute": function() {
                root.hideLauncher();
                Quickshell.execDetached(["systemctl", "reboot"]);
            }
        });
        menus.push({
            "isCommand": true,
            "customIcon": true,
            "id": "cmd_shutdown",
            "name": I18n.tr("Shut Down"),
            "icon": "󰐥",
            "badge": "POWER",
            "execute": function() {
                root.hideLauncher();
                Quickshell.execDetached(["systemctl", "poweroff"]);
            }
        });
        menus.push({
            "isCommand": true,
            "customIcon": true,
            "id": "cmd_wifi_toggle",
            "name": I18n.tr("Toggle Wi-Fi"),
            "icon": WifiService.wifiEnabled ? "wifi" : "wifi_off",
            "badge": WifiService.wifiEnabled ? "on" : "off",
            "execute": function() {
                WifiService.toggleWifi(!WifiService.wifiEnabled);
                root.hideLauncher();
            }
        });
        menus.push({
            "isCommand": true,
            "customIcon": true,
            "id": "cmd_bluetooth_toggle",
            "name": I18n.tr("Toggle Bluetooth"),
            "icon": BluetoothService.bluetoothEnabled ? "bluetooth" : "bluetooth_disabled",
            "badge": BluetoothService.bluetoothEnabled ? "on" : "off",
            "execute": function() {
                BluetoothService.togglePower();
                root.hideLauncher();
            }
        });
        menus.push({
            "isCommand": true,
            "customIcon": true,
            "id": "cmd_night_light_toggle",
            "name": I18n.tr("Toggle Night Light"),
            "icon": "nightlight",
            "badge": NightLightService.active ? "on" : "off",
            "execute": function() {
                NightLightService.toggle();
                root.hideLauncher();
            }
        });
        menus.push({
            "isCommand": true,
            "customIcon": true,
            "id": "cmd_caffeine_toggle",
            "name": I18n.tr("Toggle Caffeine"),
            "icon": "coffee",
            "badge": root.caffeineActive ? "on" : "off",
            "execute": function() {
                if (!runCaffeineProc.running)
                    runCaffeineProc.running = true;
                root.hideLauncher();
            }
        });
        menus.push({
            "isCommand": true,
            "customIcon": true,
            "id": "cmd_gamemode_toggle",
            "name": I18n.tr("Toggle Game Mode"),
            "icon": "gamepad",
            "badge": root.gameModeActive ? "on" : "off",
            "execute": function() {
                if (!runGameModeProc.running)
                    runGameModeProc.running = true;
                root.hideLauncher();
            }
        });
        menus.push({
            "isCommand": true,
            "customIcon": true,
            "id": "cmd_mic_toggle",
            "name": I18n.tr("Toggle Microphone"),
            "icon": AudioService.micMuted ? "mic_off" : "mic",
            "badge": AudioService.micMuted ? "off" : "on",
            "execute": function() {
                AudioService.toggleMicMute();
                root.hideLauncher();
            }
        });
        var dndActive = (Config.cfg && Config.cfg.alertsPopups !== undefined) ? !Config.cfg.alertsPopups : false;
        menus.push({
            "isCommand": true,
            "customIcon": true,
            "id": "cmd_dnd_toggle",
            "name": I18n.tr("Toggle Do Not Disturb"),
            "icon": dndActive ? "do_not_disturb_on" : "do_not_disturb_off",
            "badge": dndActive ? "on" : "off",
            "execute": function() {
                Config.cfg.alertsPopups = !Config.cfg.alertsPopups;
                Config.save();
                root.hideLauncher();
            }
        });
        menus.push({
            "isCommand": true,
            "customIcon": true,
            "id": "cmd_recorder_toggle",
            "name": I18n.tr("Toggle Screen Recording"),
            "icon": RecorderService.isRecording ? "stop" : "screen_record",
            "badge": RecorderService.isRecording ? "on" : "off",
            "execute": function() {
                RecorderService.toggleRecording();
                root.hideLauncher();
            }
        });
        menus.push({
            "isCommand": true,
            "customIcon": true,
            "id": "cmd_power_profile_performance",
            "name": I18n.tr("Power Profile: Performance"),
            "icon": "bolt",
            "badge": PowerProfileService.currentProfile === "performance" ? "active" : "",
            "execute": function() {
                PowerProfileService.setProfile("performance");
                root.hideLauncher();
            }
        });
        menus.push({
            "isCommand": true,
            "customIcon": true,
            "id": "cmd_power_profile_balanced",
            "name": I18n.tr("Power Profile: Balanced"),
            "icon": "balance",
            "badge": PowerProfileService.currentProfile === "balanced" ? "active" : "",
            "execute": function() {
                PowerProfileService.setProfile("balanced");
                root.hideLauncher();
            }
        });
        menus.push({
            "isCommand": true,
            "customIcon": true,
            "id": "cmd_power_profile_saver",
            "name": I18n.tr("Power Profile: Power Saver"),
            "icon": "eco",
            "badge": PowerProfileService.currentProfile === "power-saver" ? "active" : "",
            "execute": function() {
                PowerProfileService.setProfile("power-saver");
                root.hideLauncher();
            }
        });
        menus.push({
            "isCommand": true,
            "customIcon": true,
            "stayOpen": true,
            "id": "cmd_language_idioma",
            "name": I18n.tr("Language"),
            "icon": "translate",
            "badge": I18n.language,
            "execute": function() {
                root.commandSubMode = "language";
                root.searchQuery = "";
                searchInput.text = "";
                root.selectedIndex = 0;
            }
        });
        menus.push({
            "isCommand": true,
            "customIcon": true,
            "id": "cmd_emoji_picker",
            "name": I18n.tr("Emoji Picker"),
            "icon": "mood",
            "badge": ":",
            "execute": function() {
                root.setExternalQuery(":");
            }
        });
        menus.push({
            "isCommand": true,
            "customIcon": true,
            "id": "cmd_open_clipboard",
            "name": I18n.tr("Open Clipboard History"),
            "icon": "content_paste",
            "badge": "",
            "execute": function() {
                root.requestOpenMenu("clipboard", "");
            }
        });
        menus.push({
            "isCommand": true,
            "customIcon": true,
            "id": "cmd_pomodoro_toggle",
            "name": TimerService.pomodoroRunning ? I18n.tr("Pause Pomodoro") : I18n.tr("Start Pomodoro"),
            "icon": "timelapse",
            "badge": root.formatTimerDuration(TimerService.pomodoroSecondsLeft),
            "execute": function() {
                TimerService.activeMode = "pomodoro";
                TimerService.togglePomodoro();
                root.hideLauncher();
            }
        });
        menus.push({
            "isCommand": true,
            "customIcon": true,
            "id": "cmd_stopwatch_toggle",
            "name": TimerService.stopwatchRunning ? I18n.tr("Pause Stopwatch") : I18n.tr("Start Stopwatch"),
            "icon": "pace",
            "badge": root.formatTimerDuration(TimerService.stopwatchSeconds),
            "execute": function() {
                TimerService.activeMode = "stopwatch";
                TimerService.toggleStopwatch();
                root.hideLauncher();
            }
        });
        menus.push({
            "isCommand": true,
            "customIcon": true,
            "id": "cmd_timer_toggle",
            "name": TimerService.timerRunning ? I18n.tr("Pause Timer") : I18n.tr("Start Timer"),
            "icon": "timer",
            "badge": root.formatTimerDuration(TimerService.timerSecondsLeft),
            "execute": function() {
                TimerService.activeMode = "timer";
                TimerService.toggleTimer();
                root.hideLauncher();
            }
        });
        menus.push({
            "isCommand": true,
            "customIcon": true,
            "id": "cmd_open_timer",
            "name": I18n.tr("Open Timer & Pomodoro"),
            "icon": "timer",
            "badge": "",
            "execute": function() {
                root.requestOpenMenu("controlpanel", "timer");
            }
        });
        menus.push({
            "isCommand": true,
            "customIcon": true,
            "id": "cmd_open_notifications",
            "name": I18n.tr("Open Notifications"),
            "icon": "notifications",
            "badge": "",
            "execute": function() {
                root.requestOpenMenu("controlpanel", "notifications");
            }
        });
        menus.push({
            "isCommand": true,
            "customIcon": true,
            "id": "cmd_reload",
            "name": I18n.tr("Reload Asura"),
            "icon": "󰑓",
            "badge": "",
            "execute": function() {
                Quickshell.reload(true);
            }
        });
        return menus;
    }

    readonly property var filteredApps: {
        var q = searchQuery.trim();
        if (isEmojiMode) {
            var emojiFilter = q.startsWith(":") ? q.substring(1).trim() : q.replace(/^emoji\s*/i, "").trim();
            var matches = LauncherUtils.searchEmojis(emojiFilter);
            var emojiResults = [];
            for (var ei = 0; ei < matches.length; ei++) {
                (function(em) {
                    emojiResults.push({
                        "isCommand": true,
                        "isEmoji": true,
                        "customIcon": false,
                        "isCalculator": false,
                        "id": "emoji_" + ei,
                        "name": em.n,
                        "emojiGlyph": em.e,
                        "badge": "EMOJI",
                        "icon": "",
                        "execute": function() {
                            root.copyToClipboard(em.e);
                            root.hideLauncher();
                            AppLauncherState.hide();
                        }
                    });
                })(matches[ei]);
            }
            if (emojiResults.length === 0) {
                emojiResults.push({
                    "isCommand": true,
                    "customIcon": true,
                    "isCalculator": false,
                    "id": "emoji_empty",
                    "name": I18n.tr("No emojis matching \"%1\"").arg(emojiFilter),
                    "badge": "EMOJI",
                    "icon": "mood",
                    "execute": function() {}
                });
            }
            return emojiResults;
        }
        if (isClipboardMode) {
            var cbFilter = q.replace(/^(cb|clip)\s*/i, "").trim().toLowerCase();
            var cbItems = ClipboardService.items || [];
            var cbResults = [];
            for (var ci = 0; ci < cbItems.length && cbResults.length < 15; ci++) {
                var item = cbItems[ci];
                var label = String(item.preview || item.text || "").replace(/\s+/g, " ").trim();
                if (label.length === 0)
                    label = item.isImage ? "Image" : ("Clipboard #" + item.id);
                if (cbFilter.length === 0 || label.toLowerCase().indexOf(cbFilter) !== -1) {
                    (function(entryId, entryLabel, isImg) {
                        cbResults.push({
                            "isCommand": true,
                            "customIcon": true,
                            "isCalculator": false,
                            "id": "clip_" + entryId,
                            "name": entryLabel,
                            "badge": isImg ? "IMG" : "CLIP",
                            "icon": isImg ? "image" : "content_paste",
                            "execute": function() {
                                ClipboardService.pasteItem(entryId);
                                root.hideLauncher();
                            }
                        });
                    })(item.id, label, Boolean(item.isImage));
                }
            }
            if (cbResults.length === 0) {
                cbResults.push({
                    "isCommand": true,
                    "customIcon": true,
                    "isCalculator": false,
                    "id": "clip_empty",
                    "name": cbFilter.length > 0 ? I18n.tr("No clipboard items matching \"%1\"").arg(cbFilter) : I18n.tr("Clipboard history is empty"),
                    "badge": "CLIP",
                    "icon": "content_paste",
                    "execute": function() {}
                });
            }
            return cbResults;
        }
        if (isWindowMode) {
            var winFilter = q.substring(1).trim().toLowerCase();
            var tls = (Hyprland.toplevels && Hyprland.toplevels.values) ? Hyprland.toplevels.values : [];
            var winResults = [];
            for (var wi = 0; wi < tls.length; wi++) {
                var tl = tls[wi];
                if (!tl)
                    continue;
                if (!tl.workspace || tl.workspace.id === undefined || tl.workspace.id <= 0)
                    continue;
                if (tl.lastIpcObject && (tl.lastIpcObject.mapped === false || tl.lastIpcObject.hidden === true))
                    continue;
                var wTitle = String(tl.title || "").trim();
                var wClass = String((tl.lastIpcObject && tl.lastIpcObject.class) ? tl.lastIpcObject.class : (tl.appId || "")).trim();
                if (wTitle === "" || wClass === "")
                    continue;
                var wsId = tl.workspace.id;
                var rawAddr = tl.address ? String(tl.address).replace(/^0x/, "") : "";
                if (rawAddr === "")
                    continue;
                var fullAddr = "0x" + rawAddr;
                if (winFilter.length === 0
                    || wTitle.toLowerCase().indexOf(winFilter) !== -1
                    || wClass.toLowerCase().indexOf(winFilter) !== -1) {
                    (function(targetTl, targetAddr, displayTitle, displayClass, displayWs) {
                        winResults.push({
                            "isCommand": true,
                            "customIcon": true,
                            "isCalculator": false,
                            "id": "win_" + targetAddr,
                            "name": displayTitle !== "" ? displayTitle : (displayClass !== "" ? displayClass : "Window"),
                            "badge": displayWs !== "" ? ("WS " + displayWs) : "WIN",
                            "icon": "tab",
                            "execute": function() {
                                root._pendingFocusToplevel = targetTl;
                                root._pendingFocusAddr = targetAddr;
                                root._pendingFocusWs = displayWs !== "" ? String(displayWs) : "";
                                root.hideLauncher();
                                AppLauncherState.hide();
                                windowFocusTimer.restart();
                            }
                        });
                    })(tl, fullAddr, wTitle, wClass, wsId);
                }
            }
            if (winResults.length === 0) {
                winResults.push({
                    "isCommand": true,
                    "customIcon": true,
                    "isCalculator": false,
                    "id": "win_empty",
                    "name": winFilter.length > 0 ? I18n.tr("No open windows matching \"%1\"").arg(winFilter) : I18n.tr("No open windows"),
                    "badge": "WIN",
                    "icon": "tab",
                    "execute": function() {}
                });
            }
            return winResults;
        }
        if (isQuickTaskMode) {
            var taskTitle = q.startsWith("+") ? q.substring(1).trim() : q.replace(/^todo\s*/i, "").trim();
            return [{
                "isCommand": true,
                "customIcon": true,
                "isCalculator": false,
                "id": "quick_task_add",
                "name": taskTitle.length > 0 ? I18n.tr("Add task: %1").arg(taskTitle) : I18n.tr("Type a task title to add for today..."),
                "badge": "Today",
                "icon": "add_task",
                "execute": function() {
                    if (taskTitle.length === 0)
                        return;
                    var now = new Date();
                    var dateKey = TaskService.formatDateKey(now.getFullYear(), now.getMonth(), now.getDate());
                    TaskService.addTask(taskTitle, dateKey, "", "", false, "none");
                    root.hideLauncher();
                }
            }];
        }
        if (isQuickTimerMode) {
            var lowerQ = q.toLowerCase();
            if (lowerQ.startsWith("pomo")) {
                var pomoStatus = TimerService.pomodoroRunning
                    ? ("Pause • " + root.formatTimerDuration(TimerService.pomodoroSecondsLeft))
                    : ("Start • " + root.formatTimerDuration(TimerService.pomodoroSecondsLeft));
                return [{
                    "isCommand": true,
                    "customIcon": true,
                    "isCalculator": false,
                    "id": "quick_pomo_toggle",
                    "name": TimerService.pomodoroRunning ? I18n.tr("Pause Pomodoro") : I18n.tr("Start Pomodoro"),
                    "badge": pomoStatus,
                    "icon": "timelapse",
                    "execute": function() {
                        TimerService.activeMode = "pomodoro";
                        TimerService.togglePomodoro();
                        root.hideLauncher();
                    }
                }, {
                    "isCommand": true,
                    "customIcon": true,
                    "isCalculator": false,
                    "id": "quick_pomo_reset",
                    "name": I18n.tr("Reset Pomodoro"),
                    "badge": "POMO",
                    "icon": "restart_alt",
                    "execute": function() {
                        TimerService.resetPomodoro();
                        root.hideLauncher();
                    }
                }];
            }
            if (lowerQ.startsWith("stopwatch")) {
                return [{
                    "isCommand": true,
                    "customIcon": true,
                    "isCalculator": false,
                    "id": "quick_sw_toggle",
                    "name": TimerService.stopwatchRunning ? I18n.tr("Pause Stopwatch") : I18n.tr("Start Stopwatch"),
                    "badge": root.formatTimerDuration(TimerService.stopwatchSeconds),
                    "icon": "pace",
                    "execute": function() {
                        TimerService.activeMode = "stopwatch";
                        TimerService.toggleStopwatch();
                        root.hideLauncher();
                    }
                }];
            }
            var durArg = q.replace(/^timer\s*/i, "").trim();
            var secs = root.parseDurationSeconds(durArg);
            if (secs > 0) {
                var durLabel = root.formatTimerDuration(secs);
                return [{
                    "isCommand": true,
                    "customIcon": true,
                    "isCalculator": false,
                    "id": "quick_timer_start_" + secs,
                    "name": I18n.tr("Start %1 timer").arg(durLabel),
                    "badge": durLabel,
                    "icon": "timer",
                    "execute": function() {
                        TimerService.activeMode = "timer";
                        TimerService.setTimerDuration(secs);
                        TimerService.startTimer();
                        root.hideLauncher();
                    }
                }];
            }
            var timerList = [];
            if (TimerService.timerRunning || TimerService.timerSecondsLeft !== TimerService.timerTotalSeconds) {
                timerList.push({
                    "isCommand": true,
                    "customIcon": true,
                    "isCalculator": false,
                    "id": "quick_timer_toggle",
                    "name": TimerService.timerRunning ? I18n.tr("Pause current timer") : I18n.tr("Resume current timer"),
                    "badge": root.formatTimerDuration(TimerService.timerSecondsLeft),
                    "icon": TimerService.timerRunning ? "pause" : "play_arrow",
                    "execute": function() {
                        TimerService.activeMode = "timer";
                        TimerService.toggleTimer();
                        root.hideLauncher();
                    }
                });
            }
            var presets = [5, 15, 25];
            for (var pi = 0; pi < presets.length; pi++) {
                (function(mins) {
                    timerList.push({
                        "isCommand": true,
                        "customIcon": true,
                        "isCalculator": false,
                        "id": "quick_timer_preset_" + mins,
                        "name": I18n.tr("Start %1m timer").arg(mins),
                        "badge": mins + "m",
                        "icon": "timer",
                        "execute": function() {
                            TimerService.activeMode = "timer";
                            TimerService.setTimerDuration(mins * 60);
                            TimerService.startTimer();
                            root.hideLauncher();
                        }
                    });
                })(presets[pi]);
            }
            return timerList;
        }
        if (isShellMode) {
            var shellCommand = q.substring(1).trim();
            return [{
                "isShell": true,
                "isCommand": false,
                "isCalculator": false,
                "customIcon": true,
                "id": "shell_command",
                "name": shellCommand !== "" ? shellCommand : I18n.tr("Type a command..."),
                "icon": "",
                "execute": function() {
                    root.executeShellCommand(shellCommand);
                }
            }];
        }
        if (isWebSearchMode) {
            var webQuery = q.substring(1).trim();
            return [{
                "isWebSearch": true,
                "customIcon": true,
                "isCommand": false,
                "isCalculator": false,
                "id": "web_search",
                "name": webQuery !== "" ? I18n.tr("Search web for \"%1\"").arg(webQuery) : I18n.tr("Type to search the web..."),
                "expression": webQuery,
                "badge": "WEB",
                "icon": "󰖟",
                "execute": function() {
                    if (webQuery !== "") {
                        root.executeWebSearch(webQuery);
                    }
                }
            }];
        }
        if (isCalculatorMode) {
            var calculation = root.calculateExpression(q);
            return [{
                "isCalculator": true,
                "customIcon": true,
                "isCommand": false,
                "id": "calculator_result",
                "name": calculation,
                "expression": q.substring(1).trim(),
                "badge": q.substring(1).trim(),
                "icon": "󰃬",
                "execute": function() {
                    if (calculation && calculation !== "Erro" && typeof Quickshell.clipboardText !== "undefined") {
                        Quickshell.clipboardText = calculation;
                    }
                }
            }];
        }
        if (isCommandMode || root.commandSubMode === "palette" || root.commandSubMode === "scheme" || root.commandSubMode === "power" || root.commandSubMode === "language") {
            var cmdQuery = isCommandMode ? q.substring(1).trim().toLowerCase() : q.toLowerCase();
            if (root.commandSubMode === "language") {
                var langItems = [{
                    "isCommand": true,
                    "customIcon": true,
                    "stayOpen": true,
                    "id": "cmd_back",
                    "name": I18n.tr("Back to Commands"),
                    "icon": "arrow_back",
                    "badge": "",
                    "execute": function() {
                        root.commandSubMode = "";
                        root.searchQuery = ">";
                        searchInput.text = ">";
                        root.selectedIndex = 0;
                    }
                }];
                var langs = I18n.availableLanguages;
                for (var li = 0; li < langs.length; li++) {
                    (function(lang) {
                        langItems.push({
                            "isCommand": true,
                            "customIcon": true,
                            "stayOpen": true,
                            "id": "cmd_lang_" + lang.code,
                            "name": lang.nativeName + (lang.nativeName !== lang.englishName ? (" (" + lang.englishName + ")") : ""),
                            "icon": "translate",
                            "badge": I18n.language === lang.code ? "active" : lang.code,
                            "execute": function() {
                                I18n.setLanguage(lang.code);
                            }
                        });
                    })(langs[li]);
                }
                if (cmdQuery === "")
                    return langItems;
                return langItems.filter(function(c) {
                    return c.id === "cmd_back" || c.name.toLowerCase().indexOf(cmdQuery) !== -1 || c.id.toLowerCase().indexOf(cmdQuery) !== -1;
                });
            }
            var schemes = ["tonal-spot", "content", "expressive", "fidelity", "fruit-salad", "monochrome", "neutral", "rainbow", "vibrant"];
            var cfg = Config.cfg;
            var pinnedList = (Colors.pinnedPalettes && Array.isArray(Colors.pinnedPalettes)) ? Colors.pinnedPalettes : [];
            var isDynamic = cfg ? cfg.colorsAutoGenerate : false;
            var currentScheme = cfg ? cfg.scheme : "";
            var currentTheme = cfg ? cfg.theme : "";
            var allPals = Colors.allPalettes || {
            };
            var backItem = {
                "isCommand": true,
                "customIcon": true,
                "stayOpen": true,
                "id": "cmd_back",
                "name": "Back",
                "icon": "󰁍",
                "badge": "",
                "execute": function() {
                    root.commandSubMode = "";
                }
            };
            if (root.commandSubMode === "palette") {
                var palItems = [backItem];
                palItems.push({
                    "isCommand": true,
                    "customIcon": true,
                    "stayOpen": true,
                    "id": "cmd_palette_dynamic",
                    "name": I18n.tr("Dynamic Palette"),
                    "icon": "󰏘",
                    "badge": isDynamic ? "on" : "off",
                    "execute": function() {
                        if (!Config.cfg)
                            return ;

                        Config.cfg.colorsAutoGenerate = !Config.cfg.colorsAutoGenerate;
                        Config.save();
                        if (Config.cfg.colorsAutoGenerate) {
                            if (Config.cfg.wallpaper)
                                Colors.generateDynamicColors(Config.cfg.wallpaper, Config.cfg.isDarkMode, Config.cfg.scheme);

                        } else {
                            if (Config.cfg.wallpaper)
                                Colors.suggestPaletteFromWallpaper(Config.cfg.wallpaper, Config.cfg.isDarkMode);

                        }
                    }
                });
                for (var pi = 0; pi < pinnedList.length; pi++) {
                    (function(pid) {
                        var pal = allPals[pid] || {
                        };
                        var palColor = pal.base0D || pal.base08 || "#89b4fa";
                        var palBg = pal.base00 || "#1e1e2e";
                        var palColors = [pal.base08, pal.base0B, pal.base0D, pal.base0E].filter(Boolean);
                        var isActive = !isDynamic && currentTheme === pid;
                        palItems.push({
                            "isCommand": true,
                            "customIcon": false,
                            "id": "cmd_palette_" + pid,
                            "name": pid.charAt(0).toUpperCase() + pid.slice(1).replace(/-/g, " "),
                            "icon": "",
                            "badge": isActive ? "active" : "",
                            "paletteData": {
                                "color": palColor,
                                "bg": palBg,
                                "swatches": palColors
                            },
                            "execute": function() {
                                if (!Config.cfg)
                                    return ;

                                Config.cfg.colorsAutoGenerate = false;
                                Config.cfg.theme = pid;
                                Config.save();
                                Colors.loadPalette(pid);
                                if (Config.cfg.wallpaper)
                                    Colors.updateWallpaperMapping(Config.cfg.wallpaper, pid, Config.cfg.isDarkMode);

                            }
                        });
                    })(pinnedList[pi]);
                }
                if (cmdQuery === "")
                    return palItems;

                return palItems.filter(function(c) {
                    return (c.id === "cmd_back" || c.name.toLowerCase().indexOf(cmdQuery) !== -1);
                });
            }
            if (root.commandSubMode === "scheme") {
                var schItems = [backItem];
                for (var si = 0; si < schemes.length; si++) {
                    (function(sc) {
                        var isActive = isDynamic && currentScheme === sc;
                        schItems.push({
                            "isCommand": true,
                            "customIcon": true,
                            "id": "cmd_scheme_" + sc,
                            "name": sc.charAt(0).toUpperCase() + sc.slice(1).replace(/-/g, " "),
                            "icon": "󰸌",
                            "badge": isActive ? "active" : "",
                            "execute": function() {
                                if (Config.cfg) {
                                    Config.cfg.scheme = sc;
                                    Config.cfg.colorsAutoGenerate = true;
                                    Config.save();
                                }
                            }
                        });
                    })(schemes[si]);
                }
                if (cmdQuery === "")
                    return schItems;

                return schItems.filter(function(c) {
                    return (c.id === "cmd_back" || c.name.toLowerCase().indexOf(cmdQuery) !== -1);
                });
            }
            if (root.commandSubMode === "power") {
                var powerItems = [backItem];
                powerItems.push({
                    "isCommand": true,
                    "customIcon": true,
                    "id": "cmd_power_lock",
                    "name": "Lock",
                    "icon": "󰌾",
                    "badge": "SECURITY",
                    "execute": function() {
                        root.hideLauncher();
                        LockScreenService.lock();
                    }
                });
                powerItems.push({
                    "isCommand": true,
                    "customIcon": true,
                    "id": "cmd_power_suspend",
                    "name": I18n.tr("Suspend"),
                    "icon": "󰤄",
                    "badge": "POWER",
                    "execute": function() {
                        root.hideLauncher();
                        Quickshell.execDetached(["systemctl", "suspend"]);
                    }
                });
                powerItems.push({
                    "isCommand": true,
                    "customIcon": true,
                    "id": "cmd_power_hibernate",
                    "name": I18n.tr("Hibernate"),
                    "icon": "󰒲",
                    "badge": "POWER",
                    "execute": function() {
                        root.hideLauncher();
                        Quickshell.execDetached(["systemctl", "hibernate"]);
                    }
                });
                powerItems.push({
                    "isCommand": true,
                    "customIcon": true,
                    "id": "cmd_power_logout",
                    "name": I18n.tr("Log Out"),
                    "icon": "󰍃",
                    "badge": "SESSION",
                    "execute": function() {
                        root.hideLauncher();
                        Quickshell.execDetached(["killall", "Hyprland"]);
                    }
                });
                powerItems.push({
                    "isCommand": true,
                    "customIcon": true,
                    "id": "cmd_power_reboot",
                    "name": I18n.tr("Reboot"),
                    "icon": "󰜉",
                    "badge": "POWER",
                    "execute": function() {
                        root.hideLauncher();
                        Quickshell.execDetached(["systemctl", "reboot"]);
                    }
                });
                powerItems.push({
                    "isCommand": true,
                    "customIcon": true,
                    "id": "cmd_power_shutdown",
                    "name": I18n.tr("Shut Down"),
                    "icon": "󰐥",
                    "badge": "POWER",
                    "execute": function() {
                        root.hideLauncher();
                        Quickshell.execDetached(["systemctl", "poweroff"]);
                    }
                });
                powerItems.push({
                    "isCommand": true,
                    "customIcon": true,
                    "id": "cmd_power_menu_widget",
                    "name": I18n.tr("Open Bar Power Menu"),
                    "icon": "󰐥",
                    "badge": "BAR",
                    "execute": function() {
                        root.hideLauncher();
                        MenuService.toggleRightMenuRequested("power", MenuService.getFocusedMonitorName());
                    }
                });
                if (cmdQuery === "")
                    return powerItems;

                return powerItems.filter(function(c) {
                    return (c.id === "cmd_back" || c.name.toLowerCase().indexOf(cmdQuery) !== -1 || c.id.toLowerCase().indexOf(cmdQuery) !== -1);
                });
            }
            var menus = root.getBaseCommands();
            if (cmdQuery === "")
                return menus;

            return menus.filter(function(c) {
                return (c.name.toLowerCase().indexOf(cmdQuery) !== -1 || c.id.toLowerCase().indexOf(cmdQuery) !== -1);
            });
        }
        var qLower = q.toLowerCase();
        var hiddenList = Config.cfg ? Config.toArray(Config.cfg.launcherHiddenApps) : [];
        var vals = DesktopEntries.applications.values.filter(function(e) {
            if (!e || !e.id)
                return false;
            var normId = e.id.replace(/\.desktop$/i, "");
            for (var i = 0; i < hiddenList.length; i++) {
                var normHidden = String(hiddenList[i] || "").replace(/\.desktop$/i, "");
                if (normHidden === normId)
                    return false;
            }
            return true;
        });
        if (qLower === "") {
            var recent = AppLauncherState.recentIds;
            return vals.slice().sort(function(a, b) {
                var ai = recent.indexOf(a.id);
                var bi = recent.indexOf(b.id);
                if (ai !== -1 && bi !== -1)
                    return ai - bi;

                if (ai !== -1)
                    return -1;

                if (bi !== -1)
                    return 1;

                return a.name.localeCompare(b.name);
            });
        }
        var matchingApps = vals.filter(function(e) {
            if (e.name.toLowerCase().indexOf(qLower) !== -1)
                return true;

            if (e.genericName && e.genericName.toLowerCase().indexOf(qLower) !== -1)
                return true;

            for (var i = 0; i < e.keywords.length; i++) {
                if (e.keywords[i].toLowerCase().indexOf(qLower) !== -1)
                    return true;

            }
            return false;
        }).sort(function(a, b) {
            return a.name.localeCompare(b.name);
        });

        var matchingCommands = [];
        if (Config.cfg && Config.cfg.launcherCommandsNoPrefix) {
            var baseCmds = root.getBaseCommands();
            matchingCommands = baseCmds.filter(function(c) {
                return (c.name.toLowerCase().indexOf(qLower) !== -1 || c.id.toLowerCase().indexOf(qLower) !== -1);
            });
        }

        var utilityItems = [];
        var colorRes = LauncherUtils.parseColorQuery(q);
        if (colorRes) {
            utilityItems.push({
                "isCommand": true,
                "isHeroCard": true,
                "heroSwatchColor": colorRes.swatch,
                "heroIcon": "palette",
                "customIcon": true,
                "isCalculator": false,
                "id": "color_hex",
                "name": colorRes.hex,
                "expression": colorRes.rgb + "  •  " + colorRes.hsl,
                "badge": "HEX",
                "icon": "palette",
                "execute": function() {
                    root.copyToClipboard(colorRes.hex);
                    root.hideLauncher();
                    AppLauncherState.hide();
                }
            });
            utilityItems.push({
                "isCommand": true,
                "customIcon": true,
                "isCalculator": false,
                "id": "color_rgb",
                "name": colorRes.rgb,
                "badge": "RGB",
                "icon": "content_copy",
                "execute": function() {
                    root.copyToClipboard(colorRes.rgb);
                    root.hideLauncher();
                    AppLauncherState.hide();
                }
            });
            utilityItems.push({
                "isCommand": true,
                "customIcon": true,
                "isCalculator": false,
                "id": "color_hsl",
                "name": colorRes.hsl,
                "badge": "HSL",
                "icon": "content_copy",
                "execute": function() {
                    root.copyToClipboard(colorRes.hsl);
                    root.hideLauncher();
                    AppLauncherState.hide();
                }
            });
        }

        if (utilityItems.length === 0) {
            var unitRes = LauncherUtils.convertUnits(q);
            if (unitRes) {
                utilityItems.push({
                    "isCommand": true,
                    "isHeroCard": true,
                    "heroIcon": "straighten",
                    "customIcon": true,
                    "isCalculator": false,
                    "id": "unit_convert",
                    "name": unitRes.result,
                    "expression": unitRes.expression,
                    "badge": "UNIT",
                    "icon": "straighten",
                    "execute": function() {
                        root.copyToClipboard(unitRes.copyText);
                        root.hideLauncher();
                        AppLauncherState.hide();
                    }
                });
            }
        }

        if (utilityItems.length === 0) {
            var use24 = (Config.cfg && Config.cfg.clock24h !== undefined) ? Config.cfg.clock24h : false;
            var worldTimeRes = LauncherUtils.parseWorldTimeQuery(q, new Date(), root._tzOffsetCache, use24);
            if (worldTimeRes) {
                if (!worldTimeRes.hasExactOffset)
                    Qt.callLater(function() { root.requestTimezoneOffset(worldTimeRes.tz); });
                utilityItems.push({
                    "isCommand": true,
                    "isHeroCard": true,
                    "heroIcon": "public",
                    "customIcon": true,
                    "isCalculator": false,
                    "id": "world_time_" + worldTimeRes.tz,
                    "name": worldTimeRes.result,
                    "expression": worldTimeRes.expression,
                    "badge": "TIME",
                    "icon": "public",
                    "execute": function() {
                        root.copyToClipboard(worldTimeRes.copyText);
                        root.hideLauncher();
                        AppLauncherState.hide();
                    }
                });
            }
        }

        if (utilityItems.length === 0) {
            var dateRes = LauncherUtils.parseDateQuery(q, new Date());
            if (dateRes) {
                utilityItems.push({
                    "isCommand": true,
                    "isHeroCard": true,
                    "heroIcon": "calendar_today",
                    "customIcon": true,
                    "isCalculator": false,
                    "id": "date_convert",
                    "name": dateRes.result,
                    "expression": dateRes.expression,
                    "badge": "DATE",
                    "icon": "calendar_today",
                    "execute": function() {
                        root.copyToClipboard(dateRes.copyText);
                        root.hideLauncher();
                        AppLauncherState.hide();
                    }
                });
            }
        }

        var calcItems = [];
        if (utilityItems.length === 0 && Config.cfg && Config.cfg.launcherCalculatorNoPrefix) {
            var hasMathOp = /[+\-*\/%^]|(sqrt|sin|cos|tan|abs|ceil|floor|round|log|pi)\b/i.test(q);
            if (hasMathOp) {
                var calcVal = root.calculateExpression(q);
                if (calcVal !== "" && calcVal !== "Erro") {
                    calcItems.push({
                        "isCalculator": true,
                        "customIcon": true,
                        "isCommand": false,
                        "id": "calculator_result",
                        "name": calcVal,
                        "expression": q,
                        "badge": q,
                        "icon": "󰃬",
                        "execute": function() {
                            root.copyToClipboard(calcVal);
                        }
                    });
                }
            }
        }

        var webItems = [];
        if (Config.cfg && Config.cfg.launcherWebSearchNoPrefix && q !== "") {
            webItems.push({
                "isWebSearch": true,
                "customIcon": true,
                "isCommand": false,
                "isCalculator": false,
                "id": "web_search_direct",
                "name": I18n.tr("Search web for \"%1\"").arg(q),
                "expression": q,
                "badge": "WEB",
                "icon": "󰖟",
                "execute": function() {
                    root.executeWebSearch(q);
                }
            });
        }

        return utilityItems.concat(calcItems).concat(matchingCommands).concat(matchingApps).concat(webItems);
    }
    readonly property color background: Colors.m3Surface
    readonly property color primary: Colors.cfg.primary
    readonly property color text: Colors.cfg.textBright
    property int maxVisible: 7
    readonly property int itemH: Math.round(42 * uiScale)
    property int panelW: Math.round(LauncherVariants.STANDARD_WIDTH * uiScale)
    readonly property int _searchChromeH: externalSearchBar ? Math.round(24 * uiScale) : Math.round(88 * uiScale)
    readonly property int _coverContentH: (coverLoader.item && coverLoader.item.implicitHeight > 0)
        ? Math.ceil(coverLoader.item.implicitHeight)
        : Math.round(230 * uiScale)
    readonly property bool _firstIsHero: filteredApps.length > 0 && Boolean(filteredApps[0] && (filteredApps[0].isCalculator || filteredApps[0].isHeroCard))
    readonly property int _heroItemH: Math.round(92 * uiScale)
    readonly property int panelH: showingShellOutput
        ? (_searchChromeH + Math.round(308 * uiScale))
        : (root.gridMode
            ? (_searchChromeH + Math.round(340 * uiScale))
            : (root.showingCover
                ? (_searchChromeH + _coverContentH)
                : (_searchChromeH + (_firstIsHero
                    ? (_heroItemH + Math.max(0, Math.min(filteredApps.length - 1, maxVisible - 2)) * itemH)
                    : (Math.min(filteredApps.length, maxVisible) * itemH)))))

    function setExternalQuery(txt) {
        var next = String(txt || "");
        if (searchInput.text !== next)
            searchInput.text = next;
        root.searchQuery = next;
        if (next.length > 0) {
            root.showingShellOutput = false;
            root.gridMode = false;
        }
    }

    function clearSearch() {
        searchInput.text = "";
        root.searchQuery = "";
        charModel.clear();
        root.scrollOffset = 0;
    }

    function toggleGridMode() {
        root.gridMode = !root.gridMode;
        if (root.gridMode) {
            clearSearch();
            root.showingShellOutput = false;
            root.selectedIndex = 0;
            if (gridFlickable) {
                gridScrollAnim.stop();
                gridFlickable.contentY = 0;
            }
        }
    }

    function focusSearch() {
        if (root.isOpen && !root.externalSearchBar)
            searchInput.forceActiveFocus();
    }

    function handleKeyEvent(event) {
        if (event.key === Qt.Key_Up) {
            root.navigate(root.gridMode ? -root.gridCols : -1);
            event.accepted = true;
        } else if (event.key === Qt.Key_Down) {
            root.navigate(root.gridMode ? root.gridCols : 1);
            event.accepted = true;
        } else if (event.key === Qt.Key_Left) {
            if (root.gridMode) {
                root.navigate(-1);
                event.accepted = true;
            }
        } else if (event.key === Qt.Key_Right) {
            if (root.gridMode) {
                root.navigate(1);
                event.accepted = true;
            }
        } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
            if (root.gridMode) {
                if (root.allApps.length > 0 && root.selectedIndex >= 0 && root.selectedIndex < root.allApps.length)
                    root.launchEntry(root.allApps[root.selectedIndex]);
            } else if (root.filteredApps.length > 0) {
                root.launchEntry(root.filteredApps[root.selectedIndex]);
            }
            event.accepted = true;
        } else if (event.key === Qt.Key_Escape) {
            if (root.showingShellOutput) {
                root.showingShellOutput = false;
            } else if (root.commandSubMode !== "") {
                root.commandSubMode = "";
            } else if (root.gridMode) {
                root.gridMode = false;
            } else {
                AppLauncherState.hide();
                root.hideLauncher();
                MenuService.closeAll();
            }
            event.accepted = true;
        } else if (event.key === Qt.Key_A && (event.modifiers & Qt.ControlModifier)) {
            root.toggleGridMode();
            event.accepted = true;
        }
    }

    signal requestWallpaper()
    signal requestPresets()
    signal hideLauncher()
    signal requestOpenMenu(string name, string tab)

    function executeShellCommand(command) {
        command = command.trim();
        if (command === "")
            return ;

        shellOutput = "Executando: " + command + "\n\n";
        showingShellOutput = true;
        shellProcess.shellCommand = command;
        shellProcess.running = true;
    }

    function getItemProgress(idx) {
        if (introItems >= 1)
            return 1;

        if (introItems <= 0)
            return 0;

        let start = Math.min(idx, 10) * 0.04;
        let p = Math.min(1, Math.max(0, (introItems - start) / 0.42));
        if (p <= 0)
            return 0;

        if (p >= 1)
            return 1;

        let c1 = 0.85;
        let c3 = c1 + 1;
        return (1 + c3 * Math.pow(p - 1, 3) + c1 * Math.pow(p - 1, 2));
    }

    function getItemOpacity(idx) {
        if (introItems >= 1)
            return 1;

        if (introItems <= 0)
            return 0;

        let start = Math.min(idx, 10) * 0.04;
        let p = Math.min(1, Math.max(0, (introItems - start) / 0.28));
        return p;
    }

    function restartItemsIntro() {
        introItems = 0;
        itemsIntroSequence.restart();
    }

    function updateScroll() {
        if (typeof fieldArea === "undefined" || !fieldArea)
            return ;

        let visibleW = fieldArea.width;
        if (visibleW <= 0)
            return ;

        let totalW = searchInput.text.length * charSlotWidth;
        let curX = searchInput.cursorPosition * charSlotWidth;
        let curScreenX = curX + scrollOffset;
        let margin = Math.round(20 * uiScale);
        if (curScreenX < margin)
            scrollOffset = Math.min(0, margin - curX);
        else if (curScreenX > visibleW - margin)
            scrollOffset = Math.min(0, visibleW - margin - curX);
        else if (totalW + scrollOffset < visibleW && scrollOffset < 0)
            scrollOffset = Math.min(0, visibleW - totalW);
    }

    function syncCharModel() {
        let str = searchInput.text;
        let oldCount = charModel.count;
        let newCount = str.length;
        let prefix = 0;
        while (prefix < oldCount && prefix < newCount && charModel.get(prefix).char === str[prefix])
            prefix++;

        let suffix = 0;
        while (suffix < (oldCount - prefix) && suffix < (newCount - prefix) && charModel.get(oldCount - 1 - suffix).char === str[newCount - 1 - suffix])
            suffix++;

        let deleteCount = oldCount - prefix - suffix;
        if (deleteCount > 0)
            charModel.remove(prefix, deleteCount);

        let insertStr = str.slice(prefix, newCount - suffix);
        for (let i = 0; i < insertStr.length; i++) {
            charModel.insert(prefix + i, {
                "char": insertStr[i]
            });
        }
    }

    function calculateExpression(expression) {
        var expr = expression.trim();
        if (expr.startsWith("="))
            expr = expr.substring(1).trim();

        if (expr === "")
            return "";

        if (!/^[0-9+\-\*\/%().,\s^a-zA-Z]+$/.test(expr))
            return "Erro";

        expr = expr.replace(/,/g, ".");
        expr = expr.replace(/\^/g, "**");
        expr = expr.replace(/\bsqrt\s*\(/gi, "Math.sqrt(");
        expr = expr.replace(/\bsin\s*\(/gi, "Math.sin(");
        expr = expr.replace(/\bcos\s*\(/gi, "Math.cos(");
        expr = expr.replace(/\btan\s*\(/gi, "Math.tan(");
        expr = expr.replace(/\babs\s*\(/gi, "Math.abs(");
        expr = expr.replace(/\bceil\s*\(/gi, "Math.ceil(");
        expr = expr.replace(/\bfloor\s*\(/gi, "Math.floor(");
        expr = expr.replace(/\bround\s*\(/gi, "Math.round(");
        expr = expr.replace(/\blog\s*\(/gi, "Math.log(");
        expr = expr.replace(/\bpi\b/gi, "Math.PI");
        expr = expr.replace(/\be\b/g, "Math.E");
        var remaining = expr.replace(/Math\.(sqrt|sin|cos|tan|abs|ceil|floor|round|log|PI|E)/g, "").replace(/[\d+\-\*\/%().\s]/g, "");
        if (remaining !== "")
            return "Erro";

        try {
            var result = Function('"use strict"; return (' + expr + ')')();
            if (!isFinite(result))
                return "Erro";

            if (Math.abs(result - Math.round(result)) < 1e-09)
                return String(Math.round(result));

            return String(Number(result.toFixed(10)));
        } catch (e) {
            return "Erro";
        }
    }

    function executeWebSearch(query) {
        query = (query || "").trim();
        if (query === "")
            return ;

        var searchUrl = "https://www.google.com/search?q=" + encodeURIComponent(query);
        Qt.openUrlExternally(searchUrl);
    }

    function launchEntry(entry) {
        if (!entry)
            return ;

        if (entry.isWebSearch) {
            entry.execute();
            root.searchQuery = "";
            searchInput.text = "";
            charModel.clear();
            scrollOffset = 0;
            hideLauncher();
            AppLauncherState.hide();
            return ;
        }

        if (entry.isCalculator) {
            if (entry.name && entry.name !== "Erro" && typeof Quickshell.clipboardText !== "undefined") {
                Quickshell.clipboardText = entry.name;
            }
            root.searchQuery = "";
            searchInput.text = "";
            charModel.clear();
            scrollOffset = 0;
            hideLauncher();
            AppLauncherState.hide();
            return ;
        }

        if (entry.isShell) {
            entry.execute();
            root.searchQuery = "";
            searchInput.text = "";
            charModel.clear();
            scrollOffset = 0;
            return ;
        }
        if (entry.isCommand) {
            if (entry.switchesView) {
                root.searchQuery = "";
                searchInput.text = "";
                charModel.clear();
                scrollOffset = 0;
                entry.execute();
                return ;
            }
            entry.execute();
            if (entry.stayOpen) {
                root.selectedIndex = 0;
                return ;
            }
            root.searchQuery = "";
            searchInput.text = "";
            charModel.clear();
            scrollOffset = 0;
            AppLauncherState.hide();
            hideLauncher();
            return ;
        }
        AppLauncherState.recordLaunch(entry.id);
        entry.execute();
        root.searchQuery = "";
        searchInput.text = "";
        charModel.clear();
        scrollOffset = 0;
        hideLauncher();
        AppLauncherState.hide();
    }

    NumberAnimation {
        id: gridScrollAnim
        target: gridFlickable
        property: "contentY"
        duration: 160
        easing.type: Easing.OutCubic
    }

    function ensureGridIndexVisible(idx, animated) {
        if (!gridFlickable || idx < 0)
            return ;

        var total = root.allApps.length;
        if (total === 0)
            return ;

        var row = Math.floor(idx / root.gridCols);
        var tileH = Math.round(76 * root.uiScale);
        var spacing = Math.round(6 * root.uiScale);
        var rowTop = row * (tileH + spacing);
        var rowBottom = rowTop + tileH;
        var viewH = gridFlickable.height > 0 ? gridFlickable.height : Math.round(340 * root.uiScale);
        var contentH = gridFlow ? gridFlow.implicitHeight : 0;
        var maxScroll = Math.max(0, contentH - viewH);

        var targetY = gridFlickable.contentY;
        if (rowTop < gridFlickable.contentY) {
            targetY = Math.max(0, rowTop);
        } else if (rowBottom > gridFlickable.contentY + viewH) {
            var neededY = rowBottom - viewH;
            targetY = maxScroll > 0 ? Math.min(maxScroll, neededY) : neededY;
        }

        if (targetY !== gridFlickable.contentY) {
            if (animated !== false) {
                gridScrollAnim.stop();
                gridScrollAnim.to = targetY;
                gridScrollAnim.restart();
            } else {
                gridScrollAnim.stop();
                gridFlickable.contentY = targetY;
            }
        }
    }

    function navigate(delta) {
        if (root.gridMode) {
            var total = root.allApps.length;
            if (total === 0)
                return ;

            var next = root.selectedIndex + delta;
            root.selectedIndex = Math.max(0, Math.min(total - 1, next));
            root.ensureGridIndexVisible(root.selectedIndex);
        } else {
            if (filteredApps.length === 0)
                return ;

            selectedIndex = (selectedIndex + delta + filteredApps.length) % filteredApps.length;
            listView.positionViewAtIndex(selectedIndex, ListView.Contain);
        }
    }

    onGridModeChanged: {
        if (gridMode) {
            selectedIndex = 0;
            if (gridFlickable) {
                gridScrollAnim.stop();
                gridFlickable.contentY = 0;
            }
        }
    }

    onSelectedIndexChanged: {
        if (root.gridMode && gridFlickable && gridFlickable.visible) {
            root.ensureGridIndexVisible(root.selectedIndex);
        }
    }

    Component.onCompleted: {
        // Created already open (e.g. lazily/async-loaded inside the bar popout host):
        // onIsOpenChanged never fires, so run the open-state setup here.
        if (root.isOpen) {
            syncLauncherIcons();
            restartItemsIntro();
        }
        Qt.callLater(function() {
            if (root.isOpen && !root.externalSearchBar)
                searchInput.forceActiveFocus();
        });
    }
    onIsOpenChanged: {
        if (isOpen) {
            syncLauncherIcons();
            refreshControlToggleStates();
            searchInput.text = "";
            root.searchQuery = "";
            root.selectedIndex = 0;
            root.gridMode = false;
            root.commandSubMode = "";
            charModel.clear();
            scrollOffset = 0;
            restartItemsIntro();
            Qt.callLater(function() {
                if (root.isOpen && !root.externalSearchBar)
                    searchInput.forceActiveFocus();
            });
        } else {
            searchInput.focus = false;
            root.commandSubMode = "";
            root.gridMode = false;
        }
    }
    implicitWidth: panelW
    implicitHeight: panelH
    width: panelW
    height: panelH
    enabled: isOpen
    onFilteredAppsChanged: {
        if (!root.gridMode) {
            selectedIndex = 0;
            restartItemsIntro();
        }
    }

    Process {
        id: shellProcess

        property string shellCommand: ""

        command: ["sh", "-c", shellCommand]
        onExited: function(exitCode, exitStatus) {
            root.shellOutput += "\n\nExit code: " + exitCode;
            console.log("Command finished:", exitCode);
        }

        stdout: StdioCollector {
            onStreamFinished: {
                root.shellOutput += text;
                console.log("Command output:", text);
            }
        }

        stderr: StdioCollector {
            onStreamFinished: {
                root.shellOutput += text;
                console.log("Command error:", text);
            }
        }

    }

    MenuEntrance {
        id: launcherEntrance

        active: root.isOpen && root.visible
        duration: 0
        startOffsetY: 0
        startScale: 1.0
    }

    SequentialAnimation {
        id: itemsIntroSequence

        running: false

        PauseAnimation {
            duration: 30
        }

        NumberAnimation {
            target: root
            property: "introItems"
            from: 0
            to: 1
            duration: 480
            easing.type: Easing.Linear
        }

    }

    TextMetrics {
        id: charMetrics

        font.pixelSize: Math.round(15 * uiScale)
        font.family: "GeistMono Nerd Font Propo"
        text: "M"
    }

    ListModel {
        id: charModel
    }

    Rectangle {
        id: panel

        anchors.fill: parent
        color: "transparent"
        clip: true

        Rectangle {
            id: searchBox

            property real focusPop: 1

            visible: !root.externalSearchBar
            z: 2
            opacity: launcherEntrance.opacity
            height: Math.round(45 * uiScale)
            y: root.searchAtBottom
                ? Math.max(Math.round(8 * uiScale), parent.height - height - Math.round(10 * uiScale))
                : Math.round(10 * uiScale)
            anchors.left: parent.left
            anchors.leftMargin: Math.round(12 * uiScale)
            anchors.right: parent.right
            anchors.rightMargin: Math.round(12 * uiScale)
            radius: Config.m3PillRadius(height)
            color: searchInput.activeFocus ? Qt.lighter(Colors.m3SurfaceContainerHigh, 1.06) : Colors.m3SurfaceContainerHigh

            transform: Translate {
                y: root.searchAtBottom ? -launcherEntrance.offsetY : launcherEntrance.offsetY
            }

            Behavior on color { ColorAnimation { duration: 140; easing.type: Easing.OutCubic } }

                SequentialAnimation {
                    id: focusPopAnim
                    PauseAnimation { duration: 1 }
                }

                RowLayout {
                    spacing: Math.round(8 * uiScale)

                    anchors {
                        fill: parent
                        leftMargin: Math.round(14 * uiScale)
                        rightMargin: Math.round(10 * uiScale)
                    }

                    Text {
                        text: root.isCalculatorMode ? "calculate" : root.isShellMode ? "terminal" : root.isCommandMode ? "keyboard_command_key" : root.isWebSearchMode ? "public" : (root.gridMode ? "apps" : "search")
                        font.pixelSize: Math.round(16 * uiScale)
                        font.family: "Material Symbols Rounded"
                        color: root.primary
                        opacity: searchInput.activeFocus ? 0.85 : 0.5
                        Layout.alignment: Qt.AlignVCenter

                        Behavior on opacity {
                            NumberAnimation {
                                duration: 150
                            }

                        }

                    }

                    Item {
                        id: fieldArea

                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        clip: true
                        onWidthChanged: root.updateScroll()

                        Text {
                            anchors.fill: parent
                            text: root.gridMode ? "All Applications" : (root.isSearching ? "" : "Search apps…")
                            color: root.primary
                            opacity: (searchInput.text.length === 0 && charModel.count === 0) ? (root.gridMode ? 0.6 : 0.35) : 0
                            font.pixelSize: Math.round(15 * uiScale)
                            font.family: "GeistMono Nerd Font Propo"
                            verticalAlignment: Text.AlignVCenter
                            visible: opacity > 0.001

                            Behavior on opacity {
                                NumberAnimation {
                                    duration: 150
                                }

                            }

                        }

                        ListView {
                            id: charRow

                            height: parent.height
                            anchors.verticalCenter: parent.verticalCenter
                            orientation: ListView.Horizontal
                            interactive: false
                            boundsBehavior: Flickable.StopAtBounds
                            spacing: 0
                            width: contentWidth
                            x: root.scrollOffset + 2
                            model: charModel

                            Behavior on x {
                                NumberAnimation {
                                    duration: 160
                                    easing.type: Easing.OutQuad
                                }

                            }

                            add: Transition {
                                ParallelAnimation {
                                    NumberAnimation {
                                        property: "scale"
                                        from: 0.3
                                        to: 1
                                        duration: 380
                                        easing.type: Easing.OutBack
                                        easing.overshoot: 2.5
                                    }

                                    NumberAnimation {
                                        property: "y"
                                        from: Math.round(10 * uiScale)
                                        to: 0
                                        duration: 380
                                        easing.type: Easing.OutBack
                                        easing.overshoot: 2
                                    }

                                    NumberAnimation {
                                        property: "opacity"
                                        from: 0
                                        to: 1
                                        duration: 120
                                        easing.type: Easing.OutCubic
                                    }

                                }

                            }

                            remove: Transition {
                                ParallelAnimation {
                                    NumberAnimation {
                                        property: "scale"
                                        to: 0.3
                                        duration: 160
                                        easing.type: Easing.InBack
                                    }

                                    NumberAnimation {
                                        property: "y"
                                        to: Math.round(-8 * uiScale)
                                        duration: 160
                                        easing.type: Easing.InCubic
                                    }

                                    NumberAnimation {
                                        property: "opacity"
                                        to: 0
                                        duration: 140
                                        easing.type: Easing.InCubic
                                    }

                                }

                            }

                            displaced: Transition {
                                NumberAnimation {
                                    properties: "x,y"
                                    duration: 220
                                    easing.type: Easing.OutBack
                                    easing.overshoot: 1.5
                                }

                            }

                            delegate: Item {
                                id: slot

                                width: root.charSlotWidth
                                height: charRow.height
                                transformOrigin: Item.Center

                                Text {
                                    anchors.centerIn: parent
                                    text: model.char
                                    color: root.primary
                                    font.pixelSize: Math.round(15 * uiScale)
                                    font.family: "GeistMono Nerd Font Propo"
                                }

                            }

                        }

                        Rectangle {
                            id: caretRect

                            width: Math.max(2, Math.round(2 * uiScale))
                            height: Math.round(18 * uiScale)
                            color: root.primary
                            visible: searchInput.activeFocus && root.isOpen
                            anchors.verticalCenter: parent.verticalCenter
                            x: root.scrollOffset + 2 + (searchInput.cursorPosition * root.charSlotWidth)

                            Behavior on x {
                                NumberAnimation {
                                    duration: 160
                                    easing.type: Easing.OutQuad
                                }

                            }

                            SequentialAnimation on opacity {
                                running: searchInput.activeFocus && root.isOpen
                                loops: Animation.Infinite

                                NumberAnimation {
                                    to: 0
                                    duration: 120
                                    easing.type: Easing.InQuad
                                }

                                PauseAnimation {
                                    duration: 350
                                }

                                NumberAnimation {
                                    to: 1
                                    duration: 120
                                    easing.type: Easing.OutQuad
                                }

                                PauseAnimation {
                                    duration: 350
                                }

                            }

                        }

                        TextInput {
                            id: searchInput

                            focus: true
                            anchors.fill: parent
                            color: "transparent"
                            selectionColor: "transparent"
                            selectedTextColor: "transparent"
                            font.pixelSize: Math.round(15 * uiScale)
                            font.family: "GeistMono Nerd Font Propo"
                            verticalAlignment: TextInput.AlignVCenter
                            clip: true
                            cursorVisible: false
                            onActiveFocusChanged: {
                                if (activeFocus)
                                    focusPopAnim.restart();

                            }
                            onCursorPositionChanged: root.updateScroll()
                            onTextChanged: {
                                root.searchQuery = text;
                                if (text.length > 0) {
                                    root.showingShellOutput = false;
                                    root.gridMode = false;
                                }

                                root.syncCharModel();
                                root.updateScroll();
                            }
                            Keys.onPressed: function(event) {
                                root.handleKeyEvent(event);
                            }
                        }

                    }

                    Item {
                        id: clearBtn

                        Layout.preferredWidth: Math.round(28 * uiScale)
                        Layout.preferredHeight: Math.round(28 * uiScale)
                        visible: searchInput.text.length > 0
                        opacity: searchInput.text.length > 0 ? 1 : 0
                        scale: clearMa.pressed ? 0.88 : (clearMa.containsMouse ? 1.08 : 1)

                        Rectangle {
                            anchors.fill: parent
                            radius: Config.scaledRadius(14 * uiScale)
                            color: clearMa.containsMouse ? Qt.alpha(root.primary, 0.15) : "transparent"

                            Text {
                                anchors.centerIn: parent
                                text: "close"
                                font.pixelSize: Math.round(13 * uiScale)
                                font.family: "Material Symbols Rounded"
                                color: root.primary
                            }

                            Behavior on color {
                                ColorAnimation {
                                    duration: 150
                                }

                            }

                        }

                        MouseArea {
                            id: clearMa

                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                searchInput.text = "";
                                root.searchQuery = "";
                                charModel.clear();
                                root.scrollOffset = 0;
                                searchInput.forceActiveFocus();
                            }
                        }

                        Behavior on opacity {
                            NumberAnimation {
                                duration: 120
                                easing.type: Easing.OutCubic
                            }

                        }

                        Behavior on scale {
                            NumberAnimation {
                                duration: 120
                                easing.type: Easing.OutCubic
                            }

                        }

                    }

                    Rectangle {
                        id: gridToggleBtn

                        Layout.preferredWidth: Math.round(28 * uiScale)
                        Layout.preferredHeight: Math.round(28 * uiScale)
                        radius: Config.m3PillRadius(width)
                        color: (gridToggleMa.containsMouse || root.gridMode) ? Colors.m3SecondaryContainer : "transparent"

                        Grid {
                            anchors.centerIn: parent
                            columns: 3
                            rowSpacing: Math.max(1, Math.round(2 * uiScale))
                            columnSpacing: Math.max(1, Math.round(2 * uiScale))

                            Repeater {
                                model: 9

                                Rectangle {
                                    width: Math.max(2, Math.round(3 * uiScale))
                                    height: Math.max(2, Math.round(3 * uiScale))
                                    radius: 1
                                    color: (gridToggleMa.containsMouse || root.gridMode) ? Colors.m3OnSecondaryContainer : Qt.alpha(root.text, 0.5)

                                    Behavior on color {
                                        ColorAnimation {
                                            duration: 120
                                            easing.type: Easing.OutCubic
                                        }
                                    }
                                }
                            }
                        }

                        MouseArea {
                            id: gridToggleMa

                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                root.gridMode = !root.gridMode;
                                if (root.gridMode) {
                                    if (searchInput.text.length > 0) {
                                        searchInput.text = "";
                                        root.searchQuery = "";
                                        charModel.clear();
                                        root.scrollOffset = 0;
                                    }
                                    root.showingShellOutput = false;
                                    root.selectedIndex = 0;
                                    if (gridFlickable) {
                                        gridScrollAnim.stop();
                                        gridFlickable.contentY = 0;
                                    }
                                }
                                searchInput.forceActiveFocus();
                            }
                        }

                        Behavior on color {
                            ColorAnimation {
                                duration: 120
                                easing.type: Easing.OutCubic
                            }
                        }
                    }

                }

            Behavior on scale {
                NumberAnimation {
                    duration: 250
                    easing.type: Easing.OutQuint
                }
            }
        }

        Column {
            id: resultsColumn
            spacing: Math.round(4 * uiScale)
            opacity: launcherEntrance.opacity

            anchors {
                top: parent.top
                topMargin: root.externalSearchBar
                    ? Math.round(10 * uiScale)
                    : (root.searchAtBottom ? Math.round(10 * uiScale) : (searchBox.height + Math.round(20 * uiScale)))
                left: parent.left
                leftMargin: Math.round(12 * uiScale)
                right: parent.right
                rightMargin: Math.round(12 * uiScale)
            }

            Rectangle {
                id: shellOutputBox

                visible: root.showingShellOutput
                width: parent.width
                height: Math.round(300 * uiScale)
                radius: Config.m3CardRadius
                color: Colors.m3SurfaceContainer
                clip: true

                Flickable {
                    anchors.fill: parent
                    anchors.margins: Math.round(14 * uiScale)
                    clip: true
                    contentWidth: width
                    contentHeight: outputText.height
                    interactive: true

                    Text {
                        id: outputText

                        width: parent.width
                        text: root.shellOutput
                        color: root.text
                        font.pixelSize: Math.round(12 * uiScale)
                        font.family: "Google Sans"
                        wrapMode: Text.Wrap
                        textFormat: Text.PlainText
                    }

                }

            }

            Loader {
                id: coverLoader
                active: root.hasCoverVariant
                visible: root.showingCover
                width: parent.width
                height: visible ? (item ? item.implicitHeight : 0) : 0
                source: root.hasCoverVariant ? Qt.resolvedUrl(root.variantMeta.coverComponent) : ""
                onStatusChanged: {
                    if (status === Loader.Error) {
                        console.warn("[AppLauncher] Failed to load cover variant:", source);
                    }
                }
                onLoaded: {
                    if (item) {
                        item.launcher = root;
                        item.isOpen = Qt.binding(function() { return root.isOpen; });
                        item.uiScale = Qt.binding(function() { return root.uiScale; });
                    }
                }
            }

            ListView {
                id: listView

                readonly property bool hasCalcFirst: root._firstIsHero
                readonly property int calcItemH: root._heroItemH

                visible: !root.showingShellOutput && !root.gridMode && !root.showingCover
                width: parent.width
                height: hasCalcFirst
                    ? (calcItemH + Math.max(0, Math.min(root.filteredApps.length - 1, root.maxVisible - 2)) * root.itemH)
                    : (Math.min(root.filteredApps.length, root.maxVisible) * root.itemH)
                model: root.filteredApps
                clip: true
                interactive: false
                cacheBuffer: 240

                Rectangle {
                    id: morphHighlight

                    readonly property bool selIsCalc: listView.hasCalcFirst && root.selectedIndex === 0
                    property real targetY: {
                        if (root.selectedIndex < 0 || root.filteredApps.length === 0)
                            return Math.round(2 * uiScale);
                        if (listView.hasCalcFirst && root.selectedIndex > 0)
                            return listView.calcItemH + (root.selectedIndex - 1) * root.itemH + Math.round(2 * uiScale);
                        return root.selectedIndex * root.itemH + Math.round(2 * uiScale);
                    }

                    parent: listView.contentItem
                    z: 0
                    visible: opacity > 0.001
                    opacity: (listView.count > 0 && root.selectedIndex >= 0) ? 1 : 0
                    x: 0
                    width: listView.width
                    height: (selIsCalc ? listView.calcItemH : root.itemH) - Math.round(4 * uiScale)
                    radius: Config.m3ItemRadius
                    color: Colors.m3SecondaryContainer
                    y: targetY

                    Behavior on y {
                        NumberAnimation {
                            duration: 160
                            easing.type: Easing.OutCubic
                        }

                    }

                    Behavior on opacity {
                        NumberAnimation {
                            duration: 150
                            easing.type: Easing.OutCubic
                        }

                    }

                }

                MouseArea {
                    anchors.fill: parent
                    z: -1
                    onWheel: function(wheel) {
                        if (wheel.angleDelta.y < 0)
                            root.navigate(1);
                        else
                            root.navigate(-1);
                    }
                }

                Text {
                    anchors.centerIn: parent
                    visible: opacity > 0.001
                    opacity: root.filteredApps.length === 0 ? 0.35 : 0
                    text: I18n.tr("No apps found")
                    color: root.text

                    font {
                        pixelSize: Math.round(15 * uiScale)
                        family: "Google Sans"
                    }

                    Behavior on opacity {
                        NumberAnimation {
                            duration: 200
                        }

                    }

                }

                delegate: Item {
                    id: appRow

                    readonly property bool sel: root.selectedIndex === index
                    readonly property bool isCalcItem: Boolean(modelData && (modelData.isCalculator || modelData.isHeroCard))
                    readonly property bool isEmojiItem: Boolean(modelData && modelData.isEmoji)
                    readonly property bool isToggleItem: Boolean(modelData && (modelData.isToggle === true || modelData.badge === "on" || modelData.badge === "off"))
                    readonly property bool toggleChecked: Boolean(modelData && (modelData.toggleState === true || modelData.badge === "on"))
                    readonly property bool isRecent: !root.isSearching && AppLauncherState.recentIds.indexOf(modelData.id) !== -1 && AppLauncherState.recentIds.indexOf(modelData.id) < 5

                    width: listView.width
                    height: isCalcItem ? listView.calcItemH : root.itemH
                    z: 1
                    opacity: root.getItemOpacity(index)

                    Item {
                        id: appRowContent

                        anchors.fill: parent
                        scale: rowMa.pressed ? 0.98 : 1

                        Rectangle {
                            radius: Config.m3ItemRadius
                            color: Colors.m3SurfaceContainerHigh
                            opacity: rowMa.containsMouse && !appRow.sel ? 1 : 0

                            anchors {
                                fill: parent
                                topMargin: Math.round(2 * uiScale)
                                bottomMargin: Math.round(2 * uiScale)
                            }

                            Behavior on opacity {
                                NumberAnimation {
                                    duration: 120
                                }

                            }

                        }

                        // Hero Calculator Result Card
                        RowLayout {
                            visible: appRow.isCalcItem
                            anchors {
                                fill: parent
                                leftMargin: Math.round(14 * uiScale)
                                rightMargin: Math.round(14 * uiScale)
                                topMargin: Math.round(8 * uiScale)
                                bottomMargin: Math.round(8 * uiScale)
                            }
                            spacing: Math.round(14 * uiScale)

                            Rectangle {
                                implicitWidth: Math.round(44 * uiScale)
                                implicitHeight: Math.round(44 * uiScale)
                                radius: Config.m3PillRadius(width)
                                color: (modelData && modelData.heroSwatchColor)
                                    ? modelData.heroSwatchColor
                                    : (appRow.sel
                                        ? Qt.alpha(Colors.m3OnSecondaryContainer, 0.14)
                                        : Qt.alpha(root.primary, 0.16))
                                border.width: (modelData && modelData.heroSwatchColor) ? 2 : 0
                                border.color: Qt.alpha(Colors.cfg.textBright, 0.35)

                                Text {
                                    visible: !(modelData && modelData.heroSwatchColor)
                                    anchors.centerIn: parent
                                    text: (modelData && modelData.heroIcon) ? modelData.heroIcon : "calculate"
                                    font.family: "Material Symbols Rounded"
                                    font.pixelSize: Math.round(22 * uiScale)
                                    color: appRow.sel ? Colors.m3OnSecondaryContainer : root.primary
                                }
                            }

                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: Math.round(2 * uiScale)

                                Text {
                                    Layout.fillWidth: true
                                    visible: Boolean(modelData && modelData.expression && modelData.expression.length > 0)
                                    text: (modelData && modelData.isCalculator)
                                        ? ((modelData.expression || "") + " =")
                                        : (modelData && modelData.expression ? modelData.expression : "")
                                    font.family: "Google Sans"
                                    font.pixelSize: Math.round(12 * uiScale)
                                    font.weight: Font.Medium
                                    color: appRow.sel
                                        ? Qt.alpha(Colors.m3OnSecondaryContainer, 0.72)
                                        : Colors.cfg.textSecondary
                                    elide: Text.ElideRight
                                }

                                Text {
                                    Layout.fillWidth: true
                                    text: modelData ? modelData.name : ""
                                    font.family: "Google Sans"
                                    font.pixelSize: Math.round((modelData && modelData.name && modelData.name.length > 16 ? 20 : 28) * uiScale)
                                    font.weight: Font.Bold
                                    color: appRow.sel ? Colors.m3OnSecondaryContainer : root.primary
                                    elide: Text.ElideRight
                                }
                            }

                            Rectangle {
                                visible: Boolean(modelData && modelData.name && modelData.name !== "Erro")
                                implicitWidth: copyHintRow.implicitWidth + Math.round(14 * uiScale)
                                implicitHeight: Math.round(24 * uiScale)
                                radius: Config.m3PillRadius(height)
                                color: appRow.sel
                                    ? Qt.alpha(Colors.m3OnSecondaryContainer, 0.14)
                                    : Colors.m3SurfaceContainerHigh

                                Row {
                                    id: copyHintRow
                                    anchors.centerIn: parent
                                    spacing: Math.round(4 * uiScale)

                                    Text {
                                        anchors.verticalCenter: parent.verticalCenter
                                        text: "content_copy"
                                        font.family: "Material Symbols Rounded"
                                        font.pixelSize: Math.round(12 * uiScale)
                                        color: appRow.sel ? Colors.m3OnSecondaryContainer : Colors.cfg.textSecondary
                                    }

                                    Text {
                                        anchors.verticalCenter: parent.verticalCenter
                                        text: I18n.tr("Copy")
                                        font.family: "Google Sans"
                                        font.pixelSize: Math.round(10 * uiScale)
                                        font.weight: Font.DemiBold
                                        color: appRow.sel ? Colors.m3OnSecondaryContainer : Colors.cfg.textSecondary
                                    }
                                }
                            }
                        }

                        Row {
                            visible: !appRow.isCalcItem
                            spacing: Math.round(12 * uiScale)

                            anchors {
                                fill: parent
                                leftMargin: Math.round(8 * uiScale) + (appRow.sel ? Math.round(4 * uiScale) : 0)
                                rightMargin: Math.round(8 * uiScale)
                            }

                            Rectangle {
                                width: Math.round(36 * uiScale)
                                height: Math.round(36 * uiScale)
                                radius: Config.m3PillRadius(width)
                                anchors.verticalCenter: parent.verticalCenter
                                color: modelData.paletteData ? (modelData.paletteData.bg || "#1e1e2e") : "transparent"
                                border.color: modelData.paletteData ? (modelData.paletteData.color || "#89b4fa") : "transparent"
                                border.width: modelData.paletteData ? Math.round(2 * uiScale) : 0

                                Text {
                                    anchors.centerIn: parent
                                    visible: appRow.isEmojiItem
                                    text: (modelData && modelData.emojiGlyph) ? modelData.emojiGlyph : ""
                                    font.pixelSize: Math.round(22 * uiScale)
                                }

                                Text {
                                    anchors.centerIn: parent
                                    visible: modelData.customIcon === true && !modelData.paletteData && !appRow.isEmojiItem
                                    text: modelData.icon || ""
                                    color: appRow.sel ? Colors.m3OnSecondaryContainer : root.primary

                                    font {
                                        pixelSize: Math.round(19 * uiScale)
                                        family: "Material Symbols Rounded"
                                    }

                                    Behavior on color {
                                        ColorAnimation {
                                            duration: 120
                                        }

                                    }

                                }

                                Row {
                                    anchors.centerIn: parent
                                    spacing: Math.round(3 * uiScale)
                                    visible: !!modelData.paletteData

                                    Repeater {
                                        model: modelData.paletteData ? (modelData.paletteData.swatches || []) : []

                                        delegate: Rectangle {
                                            required property var modelData

                                            width: Math.round(6 * uiScale)
                                            height: Math.round(6 * uiScale)
                                            radius: Math.round(3 * uiScale)
                                            color: modelData || "transparent"
                                        }

                                    }

                                }

                                Image {
                                    id: appIcon

                                    anchors.centerIn: parent
                                    visible: modelData.customIcon !== true && !modelData.paletteData
                                    width: Math.round(32 * uiScale)
                                    height: Math.round(32 * uiScale)
                                    sourceSize.width: Math.round(32 * uiScale)
                                    sourceSize.height: Math.round(32 * uiScale)
                                    asynchronous: true
                                    cache: true
                                    source: modelData.icon !== "" ? IconService.resolveLauncherIcon(modelData.icon) : ""
                                    smooth: true
                                    mipmap: true
                                }

                                Text {
                                    anchors.centerIn: parent
                                    visible: modelData.customIcon !== true && !modelData.paletteData && appIcon.status !== Image.Ready
                                    text: modelData.name.charAt(0).toUpperCase()
                                    color: appRow.sel ? Colors.m3OnSecondaryContainer : root.primary

                                    font {
                                        pixelSize: Math.round(15 * uiScale)
                                        family: "Google Sans"
                                        weight: Font.Bold
                                    }

                                    Behavior on color {
                                        ColorAnimation {
                                            duration: 120
                                        }

                                    }

                                }

                            }

                            Row {
                                anchors.verticalCenter: parent.verticalCenter
                                spacing: Math.round(8 * uiScale)

                                Text {
                                    text: modelData.name
                                    color: appRow.sel ? Colors.m3OnSecondaryContainer : root.text
                                    anchors.verticalCenter: parent.verticalCenter

                                    font {
                                        pixelSize: Math.round(13 * uiScale)
                                        family: "Google Sans"
                                        weight: appRow.sel ? Font.DemiBold : Font.Normal
                                    }

                                    Behavior on color {
                                        ColorAnimation {
                                            duration: 120
                                        }

                                    }

                                }

                                Rectangle {

                                    visible: !appRow.isToggleItem && typeof modelData.badge === "string" && modelData.badge.length > 0
                                    anchors.verticalCenter: parent.verticalCenter
                                    height: Math.round(18 * uiScale)
                                    width: badgeText.implicitWidth + Math.round(12 * uiScale)
                                    radius: Config.m3PillRadius(height)
                                    color: {
                                        var b = modelData.badge || "";
                                        if (b === "on" || b === "active" || b === "WEB")
                                            return appRow.sel ? Qt.alpha(Colors.m3OnSecondaryContainer, 0.2) : Colors.m3SecondaryContainer;

                                        return appRow.sel ? Qt.alpha(Colors.m3OnSecondaryContainer, 0.16) : Colors.m3SurfaceContainerHigh;
                                    }

                                    Text {
                                        id: badgeText

                                        anchors.centerIn: parent
                                        text: modelData.badge || ""
                                        font.pixelSize: Math.round(9 * uiScale)
                                        font.bold: true
                                        color: {
                                            var b = modelData.badge || "";
                                            if (b === "on" || b === "active" || b === "WEB")
                                                return Colors.m3OnSecondaryContainer;

                                            return appRow.sel ? Colors.m3OnSecondaryContainer : Colors.cfg.textSecondary;
                                        }
                                    }

                                }

                            }

                            Behavior on anchors.leftMargin {
                                NumberAnimation {
                                    duration: 150
                                    easing.type: Easing.OutCubic
                                }

                            }

                        }

                        // Right-aligned M3 Toggle Switch for toggle commands
                        Rectangle {
                            visible: appRow.isToggleItem && !appRow.isCalcItem
                            anchors.right: parent.right
                            anchors.rightMargin: Math.round(12 * uiScale)
                            anchors.verticalCenter: parent.verticalCenter
                            width: Math.round(40 * uiScale)
                            height: Math.round(22 * uiScale)
                            radius: Config.m3PillRadius(height)
                            color: appRow.toggleChecked
                                ? Colors.cfg.primary
                                : (appRow.sel
                                    ? Qt.alpha(Colors.m3OnSecondaryContainer, 0.22)
                                    : Qt.alpha(Colors.m3SurfaceContainerHigh, Math.max(0.75, Config.effectiveGeneralOpacity)))

                            Behavior on color { ColorAnimation { duration: 160; easing.type: Easing.OutCubic } }

                            Rectangle {
                                width: Math.round(16 * uiScale)
                                height: Math.round(16 * uiScale)
                                radius: width / 2
                                anchors.verticalCenter: parent.verticalCenter
                                x: appRow.toggleChecked
                                    ? (parent.width - width - Math.round(3 * uiScale))
                                    : Math.round(3 * uiScale)
                                color: appRow.toggleChecked
                                    ? Colors.cfg.on_primary
                                    : (appRow.sel ? Colors.m3OnSecondaryContainer : Colors.cfg.textSecondary)

                                Behavior on x { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }
                            }
                        }

                        MouseArea {
                            id: rowMa

                            anchors.fill: parent
                            hoverEnabled: true
                            onEntered: root.selectedIndex = index
                            onClicked: root.launchEntry(modelData)
                            onWheel: function(wheel) {
                                if (wheel.angleDelta.y < 0)
                                    root.navigate(1);
                                else
                                    root.navigate(-1);
                            }
                        }

                        Behavior on scale {
                            NumberAnimation {
                                duration: 120
                                easing.type: Easing.OutCubic
                            }

                        }

                    }

                    transform: Translate {
                        x: -20 * root.uiScale * (1 - root.getItemProgress(index))
                    }

                }

            }

            Flickable {
                id: gridFlickable

                visible: !root.showingShellOutput && root.gridMode
                width: parent.width
                height: Math.round(340 * uiScale)
                clip: true
                contentWidth: width
                contentHeight: gridFlow.implicitHeight
                boundsBehavior: Flickable.StopAtBounds

                Flow {
                    id: gridFlow

                    width: parent.width
                    spacing: Math.round(6 * uiScale)

                    Repeater {
                        model: root.allApps

                        delegate: Rectangle {
                            id: gridTile

                            required property int index
                            required property var modelData

                            readonly property bool isSelected: index === root.selectedIndex

                            width: gridFlow.width > 0 ? Math.floor((gridFlow.width - (root.gridCols - 1) * gridFlow.spacing) / root.gridCols) : Math.round(80 * uiScale)
                            height: Math.round(76 * uiScale)
                            radius: Config.m3ItemRadius
                            color: isSelected
                                ? Colors.m3SecondaryContainer
                                : (tileArea.containsMouse ? Colors.m3SurfaceContainerHigh : Colors.m3SurfaceContainer)

                            Behavior on color { ColorAnimation { duration: 120; easing.type: Easing.OutCubic } }

                            Column {
                                anchors.centerIn: parent
                                spacing: Math.round(4 * uiScale)
                                width: parent.width - Math.round(8 * uiScale)

                                Image {
                                    id: tileAppIcon

                                    anchors.horizontalCenter: parent.horizontalCenter
                                    width: Math.round(30 * uiScale)
                                    height: Math.round(30 * uiScale)
                                    sourceSize.width: Math.round(30 * uiScale)
                                    sourceSize.height: Math.round(30 * uiScale)
                                    asynchronous: true
                                    cache: true
                                    source: (modelData && modelData.icon) ? IconService.resolveLauncherIcon(modelData.icon) : ""
                                    smooth: true
                                    mipmap: true
                                }

                                Text {
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    visible: tileAppIcon.status !== Image.Ready
                                    text: (modelData && modelData.name) ? modelData.name.charAt(0).toUpperCase() : "?"
                                    font.family: "Google Sans"
                                    font.pixelSize: Math.round(16 * uiScale)
                                    font.bold: true
                                    color: root.primary
                                }

                                Text {
                                    width: parent.width
                                    text: (modelData && modelData.name) || ""
                                    font.family: "Google Sans"
                                    font.pixelSize: Math.round(10 * uiScale)
                                    font.weight: gridTile.isSelected ? Font.DemiBold : Font.Normal
                                    color: gridTile.isSelected ? Colors.m3OnSecondaryContainer : root.text
                                    horizontalAlignment: Text.AlignHCenter
                                    elide: Text.ElideRight
                                    maximumLineCount: 1
                                }

                            }

                            MouseArea {
                                id: tileArea

                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    root.launchEntry(modelData);
                                }
                            }

                        }

                    }

                }

            }

            Item {
                width: 1
                height: Math.round(4 * uiScale)
            }

            transform: Translate {
                y: launcherEntrance.offsetY
            }

        }

        Behavior on height {
            NumberAnimation {
                duration: 240
                easing.type: Easing.OutCubic
            }

        }

        Behavior on opacity {
            NumberAnimation {
                duration: 180
                easing.type: Easing.OutCubic
            }

        }

        Behavior on scale {
            NumberAnimation {
                duration: 180
                easing.type: Easing.OutCubic
            }

        }

    }

}
