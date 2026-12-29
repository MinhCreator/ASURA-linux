import Qt5Compat.GraphicalEffects
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import qs.Asura
import qs.Components
import qs.Services
import "../Components"

Item {
    id: appletConfigModalRoot

    required property var settingsRoot
    readonly property var root: settingsRoot

        anchors.fill: parent
        visible: root.showAppletConfigModal
        z: 99990
        opacity: root.showAppletConfigModal ? 1 : 0

        Behavior on opacity {
            NumberAnimation { duration: 180; easing.type: Easing.OutCubic }
        }

        readonly property bool currentAppletHasCapsule: {
            if (!root.activeConfigApplet || !root.activeConfigZone) return false;
            var dummy = BarAppletService.leftApplets.length + BarAppletService.centerApplets.length + BarAppletService.rightApplets.length;
            var list = (root.activeConfigZone === "left" ? BarAppletService.leftApplets :
                       (root.activeConfigZone === "center" ? BarAppletService.centerApplets : BarAppletService.rightApplets));
            if (list) {
                for (var i = 0; i < list.length; i++) {
                    if (list[i].id === root.activeConfigApplet.id) {
                        return BarAppletService.itemHasBackground(list[i]);
                    }
                }
            }
            return BarAppletService.itemHasBackground(root.activeConfigApplet);
        }

        function toggleCapsule() {
            if (!root.activeConfigApplet || !root.activeConfigZone) return;
            BarAppletService.toggleBackground(root.activeConfigZone, root.activeConfigApplet.id);
        }

        Rectangle {
            anchors.fill: parent
            color: Qt.rgba(0, 0, 0, 0.65)

            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: root.closeAppletConfigModal()
            }
        }

        Rectangle {
            id: appletModalCard
            anchors.centerIn: parent
            width: Math.min(520, parent.width - 40)
            height: Math.min(parent.height - 60, modalCol.implicitHeight + 36)
            radius: 16
            color: root.surface
            border.color: Qt.alpha(root.color1, 0.45)
            border.width: 0
            clip: true
            scale: root.showAppletConfigModal ? 1 : 0.95

            Behavior on scale {
                NumberAnimation { duration: 200; easing.type: Easing.OutBack }
            }

            MouseArea {
                anchors.fill: parent
            }

            Flickable {
                anchors.fill: parent
                anchors.margins: 18
                contentHeight: modalCol.implicitHeight
                clip: true
                boundsBehavior: Flickable.StopAtBounds

                ColumnLayout {
                    id: modalCol
                    width: parent.width
                    spacing: 14

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 12

                        Rectangle {
                            implicitWidth: 38
                            implicitHeight: 38
                            radius: 10
                            color: Qt.alpha(root.color1, 0.15)
                            border.color: Qt.alpha(root.color1, 0.35)
                            border.width: 0

                            Text {
                                anchors.centerIn: parent
                                text: root.activeConfigApplet ? BarAppletService.getAppletInfo(root.activeConfigApplet.type).icon : "widgets"
                                font.pixelSize: 18
                                font.family: "Material Symbols Rounded"
                                color: root.color1
                            }
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 2

                            RowLayout {
                                spacing: 8

                                Text {
                                    text: root.activeConfigApplet ? BarAppletService.getAppletInfo(root.activeConfigApplet.type).name : ""
                                    font.pixelSize: 14
                                    font.bold: true
                                    font.family: "Google Sans"
                                    color: root.textColor
                                }

                                Rectangle {
                                    implicitWidth: zoneBadgeText.implicitWidth + 10
                                    implicitHeight: 20
                                    radius: 6
                                    color: Qt.alpha(root.color2, 0.18)
                                    border.color: Qt.alpha(root.color2, 0.4)
                                    border.width: 0

                                    Text {
                                        id: zoneBadgeText
                                        anchors.centerIn: parent
                                        text: {
                                            if (root.activeConfigZone === "left") return I18n.tr("Left Zone");
                                            if (root.activeConfigZone === "center") return I18n.tr("Center Zone");
                                            return I18n.tr("Right Zone");
                                        }
                                        font.pixelSize: 9
                                        font.bold: true
                                        font.family: "Google Sans"
                                        color: root.color2
                                    }
                                }
                            }

                            Text {
                                text: root.activeConfigApplet ? BarAppletService.getAppletInfo(root.activeConfigApplet.type).description : ""
                                font.pixelSize: 10
                                font.family: "Google Sans"
                                color: root.textMuted
                                Layout.fillWidth: true
                                wrapMode: Text.WordWrap
                            }
                        }

                        SettingButton {
                            variant: "ghost"
                            icon: "close"
                            compact: true
                            onClicked: root.closeAppletConfigModal()
                        }
                    }

                    SettingDivider {
                        Layout.fillWidth: true
                    }

                    SettingCard {
                        Layout.fillWidth: true

                        SettingToggle {
                            icon: appletConfigModalRoot.currentAppletHasCapsule ? "crop_din" : "crop_free"
                            title: I18n.tr("Capsule Background")
                            description: I18n.tr("Enclose inside status capsule pill. Consecutive capsule applets merge into sleek connected pills.")
                            checked: appletConfigModalRoot.currentAppletHasCapsule
                            onToggled: (val) => appletConfigModalRoot.toggleCapsule()
                        }
                    }

                    ColumnLayout {
                        visible: root.activeConfigApplet && root.activeConfigApplet.type === "workspaces"
                        Layout.fillWidth: true
                        spacing: 12

                        SettingCard {
                            Layout.fillWidth: true

                            SettingSectionHeader {
                                title: I18n.tr("Workspace Switcher Configuration")
                                icon: "space_dashboard"
                                extraContent: Rectangle {
                                    implicitWidth: modalWsPreviewRow.implicitWidth + 14
                                    implicitHeight: 24
                                    radius: 6
                                    color: Qt.alpha(Colors.cfg.primary, 0.15)
                                    border.color: Qt.alpha(Colors.cfg.primary, 0.4)
                                    border.width: 0

                                    RowLayout {
                                        id: modalWsPreviewRow
                                        anchors.centerIn: parent
                                        spacing: 5

                                        Text {
                                            text: I18n.tr("Preview:")
                                            font.pixelSize: 9
                                            font.family: "Google Sans"
                                            color: root.textMuted
                                        }

                                        RowLayout {
                                            spacing: 4

                                            Repeater {
                                                model: Math.min(5, ((Config.cfg && Config.cfg.workspacesCount !== undefined) ? Math.max(1, Config.cfg.workspacesCount) : 3))

                                                Rectangle {
                                                    readonly property int wsNum: index + 1
                                                    implicitWidth: index === 0 ? (Config.cfg && Config.cfg.workspacesShowNumbers ? 22 : 16) : 10
                                                    implicitHeight: 12
                                                    radius: (!Config.cfg || Config.cfg.workspacesFollowBarRadius !== false) ? Config.barInnerRadius(Math.min(width, height)) : 100
                                                    color: index === 0 ? Colors.cfg.primary : Qt.alpha(Colors.cfg.primary, 0.4)

                                                    Text {
                                                        anchors.centerIn: parent
                                                        visible: index === 0 && Config.cfg && Config.cfg.workspacesShowNumbers
                                                        text: (Config.cfg && Config.cfg.workspacesNumberStyle === "common") ? wsNum.toString() : (wsNum === 1 ? "I" : (wsNum === 2 ? "II" : wsNum.toString()))
                                                        font.pixelSize: 8
                                                        font.bold: true
                                                        font.family: "Google Sans"
                                                        color: Colors.cfg.on_primary
                                                    }
                                                }
                                            }
                                        }
                                    }
                                }
                            }

                            SettingDivider { Layout.fillWidth: true }

                            SettingSlider {
                                title: I18n.tr("Default Workspaces Count")
                                description: I18n.tr("Number of default visible workspaces on the bar")
                                from: 1
                                to: 10
                                stepSize: 1
                                value: (Config.cfg && Config.cfg.workspacesCount !== undefined) ? Config.cfg.workspacesCount : 3
                                customValueText: Math.round(value).toString()
                                onMoved: (val) => {
                                    Config.cfg.workspacesCount = Math.round(val);
                                    Config.save();
                                }
                            }

                            SettingDivider { Layout.fillWidth: true }

                            SettingToggle {
                                title: I18n.tr("Workspace Numbering")
                                description: I18n.tr("Display numbers inside the active and hovered workspace nodes")
                                checked: Boolean(Config.cfg && Config.cfg.workspacesShowNumbers)
                                onToggled: (val) => {
                                    Config.cfg.workspacesShowNumbers = val;
                                    Config.save();
                                }
                            }

                            SettingDivider {
                                Layout.fillWidth: true
                                visible: Config.cfg && Config.cfg.workspacesShowNumbers
                            }

                            SettingPills {
                                visible: Config.cfg && Config.cfg.workspacesShowNumbers
                                model: [
                                    { id: "roman", label: I18n.tr("Roman (I, II)") },
                                    { id: "common", label: I18n.tr("Common (1, 2)") }
                                ]
                                currentValue: (Config.cfg && Config.cfg.workspacesNumberStyle) ? Config.cfg.workspacesNumberStyle : "roman"
                                onSelected: (val) => {
                                    Config.cfg.workspacesNumberStyle = val;
                                    Config.save();
                                }
                            }

                            SettingDivider { Layout.fillWidth: true }

                            SettingToggle {
                                title: I18n.tr("Follow Bar Curvature")
                                description: I18n.tr("Match workspace indicator corners to the bar curvature instead of always circular")
                                checked: (Config.cfg && Config.cfg.workspacesFollowBarRadius !== undefined) ? Config.cfg.workspacesFollowBarRadius : true
                                onToggled: (val) => {
                                    Config.cfg.workspacesFollowBarRadius = val;
                                    Config.save();
                                }
                            }
                        }
                    }

                    ColumnLayout {
                        visible: root.activeConfigApplet && root.activeConfigApplet.type === "clock"
                        Layout.fillWidth: true
                        spacing: 12

                        SettingCard {
                            Layout.fillWidth: true

                            SettingSectionHeader {
                                title: I18n.tr("Clock Display Format")
                                icon: "schedule"
                                extraContent: Rectangle {
                                    Layout.maximumWidth: 210
                                    implicitWidth: Math.min(210, modalClockPreviewRow.implicitWidth + 14)
                                    implicitHeight: 24
                                    radius: 6
                                    clip: true
                                    color: Qt.alpha(Colors.cfg.primary, 0.15)
                                    border.color: Qt.alpha(Colors.cfg.primary, 0.4)
                                    border.width: 0

                                    RowLayout {
                                        id: modalClockPreviewRow
                                        anchors.fill: parent
                                        anchors.leftMargin: 7
                                        anchors.rightMargin: 7
                                        spacing: 5

                                        Text {
                                            text: I18n.tr("Preview:")
                                            font.pixelSize: 9
                                            font.family: "Google Sans"
                                            color: root.textMuted
                                        }

                                        Text {
                                            Layout.fillWidth: true
                                            elide: Text.ElideRight
                                            text: {
                                                var now = new Date();
                                                var is24 = Boolean(Config.cfg && Config.cfg.clock24h);
                                                var timeFirst = Boolean(Config.cfg && Config.cfg.clockTimeFirst);
                                                var t = Qt.formatTime(now, is24 ? "HH:mm" : "hh:mm AP");
                                                var fmt = (Config.cfg && Config.cfg.clockFormat) ? Config.cfg.clockFormat : "time_calendar";
                                                if (fmt === "time_only") return t;
                                                var d = "";
                                                if (fmt === "time_day") d = Qt.formatDate(now, "ddd");
                                                else if (fmt === "time_day_month") d = Qt.formatDate(now, "dd MMM");
                                                else if (fmt === "time_full") d = Qt.formatDate(now, "dddd, dd MMM");
                                                else d = Qt.formatDate(now, "ddd, dd/MM");
                                                return timeFirst ? (t + " • " + d) : (d + " • " + t);
                                            }
                                            font.pixelSize: 10
                                            font.bold: true
                                            font.family: "GeistMono Nerd Font Propo"
                                            color: Colors.cfg.primary
                                        }
                                    }
                                }
                            }

                            SettingDivider { Layout.fillWidth: true }

                            Flow {
                                Layout.fillWidth: true
                                spacing: 6

                                Repeater {
                                    model: [
                                        { id: "time_calendar", label: I18n.tr("Calendar & Time") },
                                        { id: "time_only", label: I18n.tr("Only Time") },
                                        { id: "time_day", label: I18n.tr("Day & Time") },
                                        { id: "time_day_month", label: I18n.tr("Day, Month & Time") },
                                        { id: "time_full", label: I18n.tr("Full Date") }
                                    ]

                                    delegate: Rectangle {
                                        required property var modelData
                                        readonly property bool isSelected: ((Config.cfg && Config.cfg.clockFormat) ? Config.cfg.clockFormat : "time_calendar") === modelData.id
                                        implicitWidth: clkModalPillLbl.implicitWidth + 24
                                        implicitHeight: 32
                                        width: implicitWidth
                                        height: implicitHeight
                                        radius: Config.m3PillRadius(height)
                                        color: isSelected
                                            ? Colors.m3SecondaryContainer
                                            : (clkModalPillMa.containsMouse ? Qt.lighter(Colors.m3SurfaceContainerHigh, 1.08) : Colors.m3SurfaceContainerHigh)
                                        scale: clkModalPillMa.pressed ? 0.95 : 1.0

                                        Behavior on color { ColorAnimation { duration: 180; easing.type: Easing.OutCubic } }
                                        Behavior on scale { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }

                                        Text {
                                            id: clkModalPillLbl
                                            anchors.centerIn: parent
                                            text: modelData.label
                                            font.pixelSize: 12
                                            font.bold: isSelected
                                            font.family: "Google Sans"
                                            color: isSelected ? Colors.m3OnSecondaryContainer : (clkModalPillMa.containsMouse ? Colors.cfg.textBright : Colors.cfg.textSecondary)
                                        }

                                        MouseArea {
                                            id: clkModalPillMa
                                            anchors.fill: parent
                                            hoverEnabled: true
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: {
                                                Config.cfg.clockFormat = modelData.id;
                                                Config.save();
                                            }
                                        }
                                    }
                                }
                            }

                            SettingDivider { Layout.fillWidth: true }

                            SettingToggle {
                                title: I18n.tr("24-Hour Time Format")
                                description: I18n.tr("Show 16:30 instead of 04:30 PM")
                                checked: Boolean(Config.cfg && Config.cfg.clock24h)
                                onToggled: (val) => {
                                    Config.cfg.clock24h = val;
                                    Config.save();
                                }
                            }

                            SettingDivider {
                                Layout.fillWidth: true
                                visible: ((Config.cfg && Config.cfg.clockFormat) ? Config.cfg.clockFormat : "time_calendar") !== "time_only"
                            }

                            SettingToggle {
                                visible: ((Config.cfg && Config.cfg.clockFormat) ? Config.cfg.clockFormat : "time_calendar") !== "time_only"
                                title: I18n.tr("Invert Date & Time Order")
                                description: I18n.tr("Show time before date (default places time on the right)")
                                checked: Boolean(Config.cfg && Config.cfg.clockTimeFirst)
                                onToggled: (val) => {
                                    Config.cfg.clockTimeFirst = val;
                                    Config.save();
                                }
                            }
                        }
                    }

                    ColumnLayout {
                        visible: root.activeConfigApplet && (["cpu", "ram", "gpu", "disk"].indexOf(root.activeConfigApplet.type) !== -1)
                        Layout.fillWidth: true
                        spacing: 12

                        SettingCard {
                            Layout.fillWidth: true

                            SettingSectionHeader {
                                title: I18n.tr("Resource Display Mode")
                                icon: "memory"
                            }

                            SettingDivider { Layout.fillWidth: true }

                            SettingToggle {
                                title: I18n.tr("Hide Percentage / Values")
                                description: I18n.tr("Show only the circular progress ring and icon, hiding numeric labels")
                                checked: Boolean(Config.cfg && Config.cfg.hardwareHidePercent)
                                onToggled: (val) => {
                                    Config.cfg.hardwareHidePercent = val;
                                    Config.save();
                                }
                            }

                            SettingDivider { Layout.fillWidth: true }

                            SettingToggle {
                                title: I18n.tr("Show Absolute Values instead of Percentages")
                                description: I18n.tr("Display real units (e.g. GBs used for RAM and Disk, °C/GHz for CPU and GPU)")
                                checked: Boolean(Config.cfg && Config.cfg.hardwareShowAbsolute)
                                onToggled: (val) => {
                                    Config.cfg.hardwareShowAbsolute = val;
                                    Config.save();
                                }
                            }
                        }
                    }

                    SettingCard {
                        visible: root.activeConfigApplet && root.activeConfigApplet.type === "launcher"
                        Layout.fillWidth: true

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 12

                            Rectangle {
                                implicitWidth: 32
                                implicitHeight: 32
                                radius: 8
                                color: Qt.alpha(Colors.cfg.primary, 0.15)
                                border.color: Qt.alpha(Colors.cfg.primary, 0.35)
                                border.width: 0

                                Text {
                                    anchors.centerIn: parent
                                    text: "rocket_launch"
                                    font.pixelSize: 18
                                    font.family: "Material Symbols Rounded"
                                    color: Colors.cfg.primary
                                }
                            }

                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 2

                                Text {
                                    text: I18n.tr("Advanced Launcher Configuration")
                                    font.pixelSize: 11
                                    font.bold: true
                                    font.family: "Google Sans"
                                    color: Colors.cfg.textBright
                                }

                                Text {
                                    text: I18n.tr("Configure launcher mode (Classic, Compact, Zen) and position in the Launcher tab.")
                                    font.pixelSize: 9
                                    font.family: "Google Sans"
                                    color: Colors.cfg.textSecondary
                                }
                            }

                            SettingButton {
                                text: I18n.tr("Open Tab")
                                icon: "arrow_forward"
                                variant: "secondary"
                                compact: true
                                onClicked: {
                                    root.openTab("launcher");
                                    root.closeAppletConfigModal();
                                }
                            }
                        }
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 10

                        Item { Layout.fillWidth: true }

                        SettingButton {
                            text: I18n.tr("Done")
                            variant: "primary"
                            onClicked: root.closeAppletConfigModal()
                        }
                    }
                }
            }
        }
    }
