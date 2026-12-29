import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import Qt5Compat.GraphicalEffects
import Quickshell
import Quickshell.Io
import qs.Asura
import qs.Services
import qs.Animations

Item {
    id: root

    property color background: Colors.m3Surface
    property color surfaceContainer: Colors.m3SurfaceContainer
    property color primary: Colors.cfg.primary
    property color on_primary: Colors.cfg.on_primary
    property color textColor: Colors.cfg.textBright
    property color textSecondary: Colors.cfg.textSecondary
    property color secondary: Colors.cfg.secondary
    property color warning: Colors.cfg.warning
    property color errorColor: Colors.cfg.error
    property color success: Colors.cfg.success

    implicitWidth: 236
    implicitHeight: Math.max(220, menuColumn.implicitHeight + 16)
    clip: true

    function executeAction(cmdArray) {
        sysCmdProc.command = cmdArray;
        sysCmdProc.running = false;
        sysCmdProc.running = true;
    }

    Process {
        id: sysCmdProc

        command: []
    }

    MenuEntrance {
        id: powerEntrance

        active: root.visible
        duration: 0
        startOffsetY: 0
        startScale: 1.0
    }

    component MenuDivider: Item {
        Layout.fillWidth: true
        implicitHeight: 9

        Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.leftMargin: 6
            anchors.rightMargin: 6
            height: 1
            color: Qt.alpha(Colors.cfg.outlineVariant, 0.35)
        }
    }

    component PowerMenuRow: Rectangle {
        id: rowRoot

        property string iconText: ""
        property string titleText: ""
        property bool isCritical: false
        property int fillDuration: 650
        property real fillLevel: 0.0
        property bool isTriggered: false
        property real shakeX: 0.0
        property real holdHintPulse: 0.0

        readonly property color fillAccent: isCritical ? root.errorColor : root.primary
        readonly property color hoverBg: isCritical
            ? Qt.alpha(root.errorColor, 0.14)
            : Colors.m3SurfaceContainerHigh
        readonly property color progressFill: isCritical
            ? Qt.alpha(root.errorColor, 0.36)
            : Qt.alpha(root.primary, 0.28)
        readonly property color activeGlyphColor: (isCritical && (rowHover.hovered || fillLevel > 0.01))
            ? root.errorColor
            : ((rowHover.hovered || fillLevel > 0.01) ? root.textColor : root.textSecondary)
        readonly property color activeLabelColor: (isCritical && fillLevel > 0.15)
            ? root.errorColor
            : root.textColor

        signal triggered()

        Layout.fillWidth: true
        implicitHeight: 32
        radius: Math.min(height * 0.5, Config.m3ItemRadius)
        clip: true
        color: (rowHover.hovered || fillLevel > 0.001) ? hoverBg : "transparent"

        Behavior on color {
            ColorAnimation {
                duration: Motion.dur(120)
            }
        }

        Rectangle {
            id: pillMask

            anchors.fill: parent
            radius: rowRoot.radius
            color: "white"
            visible: false
        }

        Item {
            id: fillContent

            anchors.fill: parent
            visible: false

            Rectangle {
                anchors.left: parent.left
                anchors.top: parent.top
                anchors.bottom: parent.bottom
                width: parent.width * rowRoot.fillLevel
                color: rowRoot.progressFill
            }
        }

        OpacityMask {
            anchors.fill: parent
            source: fillContent
            maskSource: pillMask
            visible: rowRoot.fillLevel > 0.001
        }

        RowLayout {
            id: contentRow

            anchors.fill: parent
            anchors.leftMargin: 10
            anchors.rightMargin: 10
            spacing: 10
            transform: Translate {
                x: rowRoot.shakeX
            }

            Text {
                Layout.preferredWidth: 18
                horizontalAlignment: Text.AlignHCenter
                text: rowRoot.iconText
                font.pixelSize: 16
                font.family: "Material Symbols Rounded"
                color: rowRoot.activeGlyphColor

                Behavior on color {
                    ColorAnimation {
                        duration: Motion.dur(120)
                    }
                }
            }

            Text {
                Layout.fillWidth: true
                text: rowRoot.titleText
                font.pixelSize: 12
                font.weight: Font.Medium
                font.family: "Google Sans"
                color: rowRoot.activeLabelColor
                elide: Text.ElideRight

                Behavior on color {
                    ColorAnimation {
                        duration: Motion.dur(120)
                    }
                }
            }

            Text {
                id: holdHint

                text: I18n.tr("Hold")
                font.pixelSize: 10
                font.weight: rowRoot.holdHintPulse > 0.1 ? Font.DemiBold : Font.Normal
                font.family: "Google Sans"
                color: rowRoot.holdHintPulse > 0.1
                    ? rowRoot.fillAccent
                    : Qt.alpha(root.textSecondary, 0.72)
                opacity: (rowHover.hovered || rowRoot.fillLevel > 0.001 || rowRoot.holdHintPulse > 0.01)
                    ? (rowRoot.holdHintPulse > 0.1 ? 1.0 : 0.9)
                    : 0.0

                Behavior on opacity {
                    NumberAnimation {
                        duration: Motion.dur(120)
                        easing.type: Easing.OutCubic
                    }
                }
            }
        }

        HoverHandler {
            id: rowHover
        }

        MouseArea {
            id: rowMouse

            anchors.fill: parent
            hoverEnabled: true
            cursorShape: rowRoot.isTriggered ? Qt.ArrowCursor : Qt.PointingHandCursor

            onPressed: {
                if (!rowRoot.isTriggered) {
                    shakeAnim.stop();
                    rowRoot.shakeX = 0.0;
                    drainAnim.stop();
                    fillAnim.start();
                }
            }

            onReleased: {
                if (!rowRoot.isTriggered && rowRoot.fillLevel < 1.0) {
                    var wasQuickTap = rowRoot.fillLevel > 0.0 && rowRoot.fillLevel < 0.35;
                    fillAnim.stop();
                    drainAnim.start();
                    if (wasQuickTap) {
                        if (!Motion.reduce)
                            shakeAnim.restart();
                        hintPulseAnim.restart();
                    }
                }
            }

            onCanceled: {
                if (!rowRoot.isTriggered && rowRoot.fillLevel < 1.0) {
                    fillAnim.stop();
                    drainAnim.start();
                }
            }
        }

        NumberAnimation {
            id: fillAnim

            target: rowRoot
            property: "fillLevel"
            to: 1.0
            duration: rowRoot.fillDuration * (1.0 - rowRoot.fillLevel)
            easing.type: Easing.Linear

            onFinished: {
                rowRoot.isTriggered = true;
                rowRoot.triggered();
                autoResetTimer.restart();
            }
        }

        NumberAnimation {
            id: drainAnim

            target: rowRoot
            property: "fillLevel"
            to: 0.0
            duration: Motion.dur(180) * rowRoot.fillLevel
            easing.type: Easing.OutQuad
        }

        SequentialAnimation {
            id: shakeAnim

            NumberAnimation { target: rowRoot; property: "shakeX"; to: -4; duration: Motion.dur(35); easing.type: Easing.OutQuad }
            NumberAnimation { target: rowRoot; property: "shakeX"; to: 4; duration: Motion.dur(45); easing.type: Easing.InOutQuad }
            NumberAnimation { target: rowRoot; property: "shakeX"; to: -2; duration: Motion.dur(40); easing.type: Easing.InOutQuad }
            NumberAnimation { target: rowRoot; property: "shakeX"; to: 2; duration: Motion.dur(35); easing.type: Easing.InOutQuad }
            NumberAnimation { target: rowRoot; property: "shakeX"; to: 0; duration: Motion.dur(30); easing.type: Easing.OutQuad }
        }

        SequentialAnimation {
            id: hintPulseAnim

            NumberAnimation { target: rowRoot; property: "holdHintPulse"; to: 1.0; duration: Motion.dur(80); easing.type: Easing.OutQuad }
            PauseAnimation { duration: Motion.dur(160) }
            NumberAnimation { target: rowRoot; property: "holdHintPulse"; to: 0.0; duration: Motion.dur(220); easing.type: Easing.OutCubic }
        }

        Timer {
            id: autoResetTimer

            interval: 1200
            repeat: false
            onTriggered: {
                rowRoot.isTriggered = false;
                rowRoot.fillLevel = 0.0;
            }
        }
    }

    ColumnLayout {
        id: menuColumn

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.margins: 8
        spacing: 2
        opacity: powerEntrance.opacity
        scale: powerEntrance.scale
        transform: Translate {
            y: powerEntrance.offsetY
        }

        // Group 1: Sleep states
        PowerMenuRow {
            iconText: "bedtime"
            titleText: I18n.tr("Suspend")
            onTriggered: root.executeAction(["systemctl", "suspend"])
        }

        PowerMenuRow {
            iconText: "ac_unit"
            titleText: I18n.tr("Hibernate")
            onTriggered: root.executeAction(["systemctl", "hibernate"])
        }

        MenuDivider {}

        // Group 2: Critical power actions
        PowerMenuRow {
            iconText: "restart_alt"
            titleText: I18n.tr("Reboot")
            isCritical: true
            onTriggered: root.executeAction(["systemctl", "reboot"])
        }

        PowerMenuRow {
            iconText: "power_settings_new"
            titleText: I18n.tr("Shut Down")
            isCritical: true
            onTriggered: root.executeAction(["systemctl", "poweroff"])
        }

        MenuDivider {}

        // Group 3: Session actions
        PowerMenuRow {
            iconText: "lock"
            titleText: I18n.tr("Lock")
            onTriggered: LockScreenService.lock()
        }

        PowerMenuRow {
            iconText: "logout"
            titleText: I18n.tr("Log Out")
            onTriggered: root.executeAction(["killall", "Hyprland"])
        }
    }
}
