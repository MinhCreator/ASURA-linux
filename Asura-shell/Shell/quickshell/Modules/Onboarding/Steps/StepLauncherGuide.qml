import Qt5Compat.GraphicalEffects
import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.Animations
import qs.Asura
import qs.Services

Item {
    id: root

    property bool isActive: false
    property bool paused: false
    property int currentClipIndex: 0
    property bool _clipLoopedOnce: false

    readonly property var clips: [
        {
            "id": "apps",
            "file": "Assets/Onboarding/launcher/apps.gif",
            "icon": "apps",
            "label": I18n.tr("Apps"),
            "hint": I18n.tr("Search & launch apps")
        },
        {
            "id": "calc",
            "file": "Assets/Onboarding/launcher/calc.gif",
            "icon": "calculate",
            "label": I18n.tr("Calculator"),
            "hint": "= 250 * 1.15"
        },
        {
            "id": "convert",
            "file": "Assets/Onboarding/launcher/convert.gif",
            "icon": "straighten",
            "label": I18n.tr("Converters"),
            "hint": "km→mi · #HEX · tz"
        },
        {
            "id": "toggles",
            "file": "Assets/Onboarding/launcher/toggles.gif",
            "icon": "tune",
            "label": I18n.tr("Quick Toggles"),
            "hint": I18n.tr("Wi-Fi, Game Mode, Dark Mode…")
        },
        {
            "id": "emoji",
            "file": "Assets/Onboarding/launcher/emoji.gif",
            "icon": "mood",
            "label": I18n.tr("Emojis"),
            "hint": ":rocket"
        },
        {
            "id": "tools",
            "file": "Assets/Onboarding/launcher/tools.gif",
            "icon": "bolt",
            "label": I18n.tr("Tools"),
            "hint": "+ · timer · ?"
        }
    ]

    readonly property var activeClip: clips[currentClipIndex] || clips[0]

    function resolveAssetUrl(relPath) {
        if (typeof Quickshell !== "undefined" && typeof Quickshell.shellPath === "function") {
            var p = Quickshell.shellPath(relPath);
            if (p)
                return p.toString();
        }
        return Qt.resolvedUrl("../../../" + relPath).toString();
    }

    function selectClip(idx) {
        autoAdvanceTimer.stop();
        _clipLoopedOnce = false;
        currentClipIndex = ((idx % clips.length) + clips.length) % clips.length;
        launcherGif.currentFrame = 0;
    }

    onIsActiveChanged: {
        if (!isActive)
            autoAdvanceTimer.stop();
        else
            _clipLoopedOnce = false;
    }

    Timer {
        id: autoAdvanceTimer

        interval: 350
        repeat: false
        onTriggered: {
            if (root.isActive && !root.paused && !Motion.reduce)
                root.selectClip(root.currentClipIndex + 1);
        }
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: 12

        // Header with prominent Super key badge
        RowLayout {
            Layout.fillWidth: true
            spacing: 14

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 4

                Text {
                    text: I18n.tr("One launcher for almost everything")
                    font.family: "Google Sans"
                    font.pixelSize: 22
                    font.bold: true
                    color: Colors.cfg.textBright
                }

                Text {
                    Layout.fillWidth: true
                    text: I18n.tr("Tap the Super (Windows) key anytime to launch apps, calculate math, convert units or colors, toggle settings, pick emojis, and run quick tools.")
                    font.family: "Google Sans"
                    font.pixelSize: 13
                    color: Colors.cfg.textSecondary
                    wrapMode: Text.WordWrap
                }
            }

            // Keycap callout badge
            Rectangle {
                Layout.alignment: Qt.AlignVCenter
                implicitWidth: keyBadgeRow.implicitWidth + 24
                implicitHeight: 42
                radius: 14
                color: Colors.m3SecondaryContainer

                RowLayout {
                    id: keyBadgeRow

                    anchors.centerIn: parent
                    spacing: 8

                    Text {
                        text: "keyboard"
                        font.family: "Material Symbols Rounded"
                        font.pixelSize: 18
                        color: Colors.m3OnSecondaryContainer
                    }

                    Text {
                        text: "Super"
                        font.family: "Google Sans"
                        font.pixelSize: 14
                        font.bold: true
                        color: Colors.m3OnSecondaryContainer
                    }
                }
            }
        }

        // Real AppLauncher GIF stage (switches cleanly per capability)
        Rectangle {
            id: gifStage

            Layout.fillWidth: true
            Layout.fillHeight: true
            radius: 22
            color: Colors.m3SurfaceContainer
            clip: true

            Item {
                id: gifFrame

                anchors.fill: parent
                anchors.margins: 10

                AnimatedImage {
                    id: launcherGif

                    anchors.fill: parent
                    source: root.resolveAssetUrl(root.activeClip.file)
                    fillMode: Image.PreserveAspectFit
                    smooth: true
                    asynchronous: true
                    cache: false
                    playing: root.isActive && !Motion.reduce && !root.paused
                    visible: false

                    onCurrentFrameChanged: {
                        if (!root.isActive || root.paused || Motion.reduce)
                            return;
                        if (frameCount > 2 && currentFrame >= frameCount - 1 && !root._clipLoopedOnce) {
                            root._clipLoopedOnce = true;
                            autoAdvanceTimer.restart();
                        }
                    }
                }

                Rectangle {
                    id: gifMask

                    anchors.fill: parent
                    radius: 16
                    visible: false
                }

                OpacityMask {
                    anchors.fill: parent
                    source: launcherGif
                    maskSource: gifMask
                    visible: launcherGif.status === AnimatedImage.Ready
                }

                Text {
                    anchors.centerIn: parent
                    visible: launcherGif.status !== AnimatedImage.Ready
                    text: root.activeClip.icon
                    font.family: "Material Symbols Rounded"
                    font.pixelSize: 36
                    color: Colors.cfg.textSecondary
                    opacity: 0.5
                }
            }

            // Active feature hint pill (top-left)
            Rectangle {
                anchors.left: parent.left
                anchors.top: parent.top
                anchors.margins: 16
                implicitWidth: hintRow.implicitWidth + 20
                implicitHeight: 28
                radius: 14
                color: Qt.alpha(Colors.m3SurfaceContainerHigh, 0.88)

                RowLayout {
                    id: hintRow

                    anchors.centerIn: parent
                    spacing: 6

                    Text {
                        text: root.activeClip.icon
                        font.family: "Material Symbols Rounded"
                        font.pixelSize: 14
                        color: Colors.cfg.primary
                    }

                    Text {
                        text: root.activeClip.label + " · " + root.activeClip.hint
                        font.family: "Google Sans"
                        font.pixelSize: 11
                        font.bold: true
                        color: Colors.cfg.textBright
                    }
                }
            }

            // Discreet Play / Pause toggle button (bottom-right)
            Rectangle {
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                anchors.margins: 16
                width: 34
                height: 34
                radius: 17
                color: Qt.alpha(Colors.m3SurfaceContainerHigh, pauseMouse.containsMouse ? 0.96 : 0.82)

                Behavior on color { ColorAnimation { duration: Motion.dur(140) } }

                Text {
                    anchors.centerIn: parent
                    text: root.paused ? "play_arrow" : "pause"
                    font.family: "Material Symbols Rounded"
                    font.pixelSize: 18
                    color: Colors.cfg.textBright
                }

                MouseArea {
                    id: pauseMouse

                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        root.paused = !root.paused;
                        if (root.paused)
                            autoAdvanceTimer.stop();
                    }
                }
            }
        }

        // Interactive M3 capability pills (click any pill to watch that feature's real GIF)
        RowLayout {
            Layout.fillWidth: true
            spacing: 7

            Repeater {
                model: root.clips

                delegate: Rectangle {
                    id: clipPill

                    required property var modelData
                    required property int index
                    readonly property bool selected: index === root.currentClipIndex

                    Layout.fillWidth: true
                    implicitHeight: 36
                    radius: 18
                    color: selected
                        ? Colors.m3SecondaryContainer
                        : (pillMouse.containsMouse ? Colors.m3SurfaceContainerHigh : Colors.m3SurfaceContainer)

                    Behavior on color { ColorAnimation { duration: Motion.dur(140) } }

                    RowLayout {
                        anchors.centerIn: parent
                        spacing: 5

                        Text {
                            text: clipPill.modelData.icon
                            font.family: "Material Symbols Rounded"
                            font.pixelSize: 15
                            color: clipPill.selected ? Colors.m3OnSecondaryContainer : Colors.cfg.textSecondary
                        }

                        Text {
                            text: clipPill.modelData.label
                            font.family: "Google Sans"
                            font.pixelSize: 12
                            font.bold: clipPill.selected
                            color: clipPill.selected ? Colors.m3OnSecondaryContainer : Colors.cfg.textBright
                        }
                    }

                    MouseArea {
                        id: pillMouse

                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.selectClip(clipPill.index)
                    }
                }
            }
        }
    }
}
