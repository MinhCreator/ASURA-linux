pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

Item {
    id: root

    property var activeLayouts: ["us"]
    property string primaryLayout: "us"
    property string kbOptions: "grp:win_space_toggle"
    property bool numlockByDefault: false
    property int repeatRate: 35
    property int repeatDelay: 250
    property var allAvailableLayouts: []
    property bool loading: false

    property real mouseSensitivity: 0.0
    property string mouseAccelProfile: ""
    property bool mouseNaturalScroll: false
    property bool mouseLeftHanded: false
    property real mouseScrollFactor: 1.0
    property int mouseFollowFocus: 1
    property bool touchpadNaturalScroll: true
    property bool touchpadDisableWhileTyping: true
    property bool touchpadTapToClick: true
    property real touchpadScrollFactor: 0.5
    property bool cursorNoWarps: false

    signal settingsLoaded()
    signal settingsUpdated()

    readonly property string scriptPath: {
        var p = (typeof Quickshell.shellPath === "function")
            ? Quickshell.shellPath("Services/keyboard_manager.py").toString()
            : (Quickshell.env("HOME") + "/.config/quickshell/Services/keyboard_manager.py");
        return p.replace(/^file:\/\//, "").replace(/^file:/, "");
    }

    readonly property string layoutsJsonPath: {
        var p = (typeof Quickshell.shellPath === "function")
            ? Quickshell.shellPath("Services/keyboard_layouts.json").toString()
            : (Quickshell.env("HOME") + "/.config/quickshell/Services/keyboard_layouts.json");
        return p.replace(/^file:\/\//, "").replace(/^file:/, "");
    }

    Timer {
        id: debounceApplyTimer
        interval: 60
        repeat: false
        onTriggered: root.dispatchApply()
    }

    Process {
        id: getSettingsProc
        command: ["python3", root.scriptPath, "get"]
        running: false

        stdout: SplitParser {
            splitMarker: ""
            onRead: (data) => {
                try {
                    var parsed = JSON.parse(data.trim());
                    if (parsed && typeof parsed === "object") {
                        if (parsed.layouts && Array.isArray(parsed.layouts)) {
                            root.activeLayouts = parsed.layouts.slice();
                            root.primaryLayout = parsed.primaryLayout || (parsed.layouts[0] || "us");
                        }
                        if (parsed.kbOptions !== undefined) root.kbOptions = parsed.kbOptions;
                        if (parsed.numlockByDefault !== undefined) root.numlockByDefault = parsed.numlockByDefault;
                        if (parsed.repeatRate !== undefined) root.repeatRate = parsed.repeatRate;
                        if (parsed.repeatDelay !== undefined) root.repeatDelay = parsed.repeatDelay;

                        if (parsed.mouseSensitivity !== undefined) root.mouseSensitivity = parsed.mouseSensitivity;
                        if (parsed.mouseAccelProfile !== undefined) root.mouseAccelProfile = parsed.mouseAccelProfile;
                        if (parsed.mouseNaturalScroll !== undefined) root.mouseNaturalScroll = parsed.mouseNaturalScroll;
                        if (parsed.mouseLeftHanded !== undefined) root.mouseLeftHanded = parsed.mouseLeftHanded;
                        if (parsed.mouseScrollFactor !== undefined) root.mouseScrollFactor = parsed.mouseScrollFactor;
                        if (parsed.mouseFollowFocus !== undefined) root.mouseFollowFocus = parsed.mouseFollowFocus;
                        if (parsed.touchpadNaturalScroll !== undefined) root.touchpadNaturalScroll = parsed.touchpadNaturalScroll;
                        if (parsed.touchpadDisableWhileTyping !== undefined) root.touchpadDisableWhileTyping = parsed.touchpadDisableWhileTyping;
                        if (parsed.touchpadTapToClick !== undefined) root.touchpadTapToClick = parsed.touchpadTapToClick;
                        if (parsed.touchpadScrollFactor !== undefined) root.touchpadScrollFactor = parsed.touchpadScrollFactor;
                        if (parsed.cursorNoWarps !== undefined) root.cursorNoWarps = parsed.cursorNoWarps;

                        if (parsed.allAvailableLayouts && Array.isArray(parsed.allAvailableLayouts)) {
                            root.allAvailableLayouts = parsed.allAvailableLayouts;
                        }
                        root.settingsLoaded();
                    }
                } catch (e) {
                    console.log("Failed to parse keyboard & mouse settings JSON:", e);
                }
                root.loading = false;
            }
        }

        onExited: {
            root.loading = false;
        }
    }

    Process {
        id: applySettingsProc
        running: false
        onExited: running = false
    }

    function loadSettings() {
        if (root.loading) return;
        root.loading = true;
        getSettingsProc.command = ["python3", root.scriptPath, "get"];
        getSettingsProc.running = true;
    }

    function parseSpec(spec) {
        var raw = String(spec || "").trim();
        if (!raw)
            return { "base": "", "variant": "", "spec": "" };
        var m = raw.match(/^([A-Za-z0-9_+-]+)\(([^)]*)\)$/);
        if (m) {
            var b = m[1].trim();
            var v = m[2].trim();
            return { "base": b, "variant": v, "spec": v ? (b + "(" + v + ")") : b };
        }
        return { "base": raw, "variant": "", "spec": raw };
    }

    function isLayoutActive(spec) {
        var target = parseSpec(spec).spec.toLowerCase();
        if (!target)
            return false;
        for (var i = 0; i < root.activeLayouts.length; i++) {
            if (parseSpec(root.activeLayouts[i]).spec.toLowerCase() === target)
                return true;
        }
        return false;
    }

    function getLayoutObject(spec) {
        var parsed = parseSpec(spec);
        var baseLow = parsed.base.toLowerCase();
        if (!baseLow)
            return null;
        for (var i = 0; i < root.allAvailableLayouts.length; i++) {
            if (String(root.allAvailableLayouts[i].code || "").toLowerCase() === baseLow) {
                return root.allAvailableLayouts[i];
            }
        }
        return {
            "code": parsed.base,
            "name": parsed.base.toUpperCase(),
            "flag": "🌐",
            "variants": [
                { "code": "", "spec": parsed.base, "name": "Default" }
            ]
        };
    }

    function getVariantsFor(baseCode) {
        var obj = getLayoutObject(baseCode);
        if (obj && Array.isArray(obj.variants) && obj.variants.length > 0)
            return obj.variants;
        var parsed = parseSpec(baseCode);
        if (!parsed.base)
            return [];
        return [{ "code": "", "spec": parsed.base, "name": "Default" }];
    }

    function getVariantCode(spec) {
        return parseSpec(spec).variant;
    }

    function getVariantName(spec) {
        var parsed = parseSpec(spec);
        if (!parsed.base)
            return "";
        var vars = getVariantsFor(parsed.base);
        var vLow = parsed.variant.toLowerCase();
        for (var i = 0; i < vars.length; i++) {
            if (String(vars[i].code || "").toLowerCase() === vLow)
                return vars[i].name || parsed.variant;
        }
        return parsed.variant;
    }

    function getLayoutName(spec) {
        var parsed = parseSpec(spec);
        var obj = getLayoutObject(parsed.base);
        return obj ? obj.name : (parsed.base ? parsed.base.toUpperCase() : "");
    }

    function getDisplayName(spec) {
        var parsed = parseSpec(spec);
        var baseName = getLayoutName(parsed.base);
        if (!parsed.variant)
            return baseName;
        var varName = getVariantName(parsed.spec);
        if (varName && varName.toLowerCase().indexOf(baseName.toLowerCase()) !== -1)
            return varName;
        return baseName + " (" + (varName || parsed.variant) + ")";
    }

    function getLayoutFlag(spec) {
        var obj = getLayoutObject(spec);
        return obj ? obj.flag : "🌐";
    }

    function addLayout(spec) {
        var norm = parseSpec(spec).spec;
        if (!norm || isLayoutActive(norm))
            return;
        var updated = root.activeLayouts.slice();
        updated.push(norm);
        root.activeLayouts = updated;
        root.primaryLayout = updated[0];
        root.queueApply();
    }

    function removeLayout(spec) {
        if (root.activeLayouts.length <= 1)
            return; // Prevent removing last layout
        var target = parseSpec(spec).spec.toLowerCase();
        var updated = [];
        for (var i = 0; i < root.activeLayouts.length; i++) {
            if (parseSpec(root.activeLayouts[i]).spec.toLowerCase() !== target) {
                updated.push(root.activeLayouts[i]);
            }
        }
        if (updated.length === 0)
            return;
        root.activeLayouts = updated;
        root.primaryLayout = updated[0];
        root.queueApply();
    }

    function makePrimary(spec) {
        var norm = parseSpec(spec).spec;
        if (!norm || root.activeLayouts.length === 0)
            return;
        var target = norm.toLowerCase();
        if (parseSpec(root.activeLayouts[0]).spec.toLowerCase() === target)
            return; // Already primary

        var updated = [norm];
        for (var i = 0; i < root.activeLayouts.length; i++) {
            if (parseSpec(root.activeLayouts[i]).spec.toLowerCase() !== target) {
                updated.push(root.activeLayouts[i]);
            }
        }
        root.activeLayouts = updated;
        root.primaryLayout = norm;
        root.queueApply();
    }

    // Replaces the current primary slot with `spec` (preserving any secondary layouts)
    // so trying variants in the Welcome Guide doesn't pile up stale layouts.
    function setPrimaryLayout(spec) {
        var norm = parseSpec(spec).spec;
        if (!norm)
            return;
        var target = norm.toLowerCase();
        if (root.activeLayouts.length > 0 && parseSpec(root.activeLayouts[0]).spec.toLowerCase() === target)
            return;
        var updated = [norm];
        for (var i = 1; i < root.activeLayouts.length; i++) {
            if (parseSpec(root.activeLayouts[i]).spec.toLowerCase() !== target)
                updated.push(root.activeLayouts[i]);
        }
        root.activeLayouts = updated;
        root.primaryLayout = norm;
        root.queueApply();
    }

    function moveUp(index) {
        if (index <= 0 || index >= root.activeLayouts.length) return;
        var updated = root.activeLayouts.slice();
        var temp = updated[index];
        updated[index] = updated[index - 1];
        updated[index - 1] = temp;
        root.activeLayouts = updated;
        root.primaryLayout = updated[0];
        root.queueApply();
    }

    function moveDown(index) {
        if (index < 0 || index >= root.activeLayouts.length - 1) return;
        var updated = root.activeLayouts.slice();
        var temp = updated[index];
        updated[index] = updated[index + 1];
        updated[index + 1] = temp;
        root.activeLayouts = updated;
        root.primaryLayout = updated[0];
        root.queueApply();
    }

    function setKbOption(opt) {
        if (root.kbOptions === opt) return;
        root.kbOptions = opt;
        root.queueApply();
    }

    function setNumlock(enabled) {
        if (root.numlockByDefault === enabled) return;
        root.numlockByDefault = enabled;
        root.queueApply();
    }

    function setRepeat(rate, delay) {
        root.repeatRate = rate;
        root.repeatDelay = delay;
        root.queueApply();
    }

    function setMouseSensitivity(val) {
        root.mouseSensitivity = Math.round(val * 100) / 100;
        root.queueApply();
    }

    function setMouseAccelProfile(val) {
        root.mouseAccelProfile = val;
        root.queueApply();
    }

    function setMouseNaturalScroll(val) {
        root.mouseNaturalScroll = val;
        root.queueApply();
    }

    function setMouseLeftHanded(val) {
        root.mouseLeftHanded = val;
        root.queueApply();
    }

    function setMouseScrollFactor(val) {
        root.mouseScrollFactor = Math.round(val * 10) / 10;
        root.queueApply();
    }

    function setMouseFollowFocus(val) {
        root.mouseFollowFocus = val;
        root.queueApply();
    }

    function setTouchpadNaturalScroll(val) {
        root.touchpadNaturalScroll = val;
        root.queueApply();
    }

    function setTouchpadDisableWhileTyping(val) {
        root.touchpadDisableWhileTyping = val;
        root.queueApply();
    }

    function setTouchpadTapToClick(val) {
        root.touchpadTapToClick = val;
        root.queueApply();
    }

    function setTouchpadScrollFactor(val) {
        root.touchpadScrollFactor = Math.round(val * 10) / 10;
        root.queueApply();
    }

    function setCursorNoWarps(val) {
        root.cursorNoWarps = val;
        root.queueApply();
    }

    function queueApply() {
        debounceApplyTimer.restart();
    }

    function dispatchApply() {
        var payload = {
            "layouts": root.activeLayouts,
            "kbOptions": root.kbOptions,
            "numlockByDefault": root.numlockByDefault,
            "repeatRate": root.repeatRate,
            "repeatDelay": root.repeatDelay,
            "mouseSensitivity": root.mouseSensitivity,
            "mouseAccelProfile": root.mouseAccelProfile,
            "mouseNaturalScroll": root.mouseNaturalScroll,
            "mouseLeftHanded": root.mouseLeftHanded,
            "mouseScrollFactor": root.mouseScrollFactor,
            "mouseFollowFocus": root.mouseFollowFocus,
            "touchpadNaturalScroll": root.touchpadNaturalScroll,
            "touchpadDisableWhileTyping": root.touchpadDisableWhileTyping,
            "touchpadTapToClick": root.touchpadTapToClick,
            "touchpadScrollFactor": root.touchpadScrollFactor,
            "cursorNoWarps": root.cursorNoWarps
        };

        var cmd = [
            "python3",
            root.scriptPath,
            "apply",
            JSON.stringify(payload)
        ];

        if (typeof Quickshell.execDetached === "function") {
            Quickshell.execDetached(cmd);
        } else {
            applySettingsProc.command = cmd;
            applySettingsProc.running = false;
            applySettingsProc.running = true;
        }
        root.settingsUpdated();
    }

    Component.onCompleted: {
        loadSettings();
    }
}
