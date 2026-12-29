import "../Components"
import QtQuick
import QtQuick.Layouts
import qs.Asura
import qs.Components
import qs.Services

ColumnLayout {
    id: tabRoot

    required property var settingsRoot
    readonly property var root: settingsRoot

    Layout.fillWidth: true
    spacing: 22

    Component.onCompleted: {
        BrightnessService.refresh();
        MonitorService.refresh();
    }

    SettingSectionHeader {
        icon: "desktop_windows"
        title: I18n.tr("Display")
        description: I18n.tr("Screen brightness, Night Light color temperature, and multi-monitor layout")
    }

    SettingCard {
        SettingSlider {
            title: I18n.tr("Brightness")
            description: BrightnessService.available
                ? I18n.tr("Adjust built-in display backlight brightness")
                : I18n.tr("No hardware backlight detected (external desktop monitor)")
            from: 1
            to: 100
            stepSize: 1
            unit: "%"
            value: BrightnessService.brightness
            customValueText: BrightnessService.brightness + "%"
            showReset: true
            resetValue: 75
            onValueModified: (val) => {
                if (BrightnessService.available)
                    BrightnessService.setBrightness(Math.round(val));
            }
            onValueCommitted: (val) => {
                if (BrightnessService.available)
                    BrightnessService.setBrightness(Math.round(val));
            }
        }

        SettingDivider {}

        SettingToggle {
            icon: "bedtime"
            title: I18n.tr("Night Light Mode")
            description: I18n.tr("Warm up screen colors to reduce eye strain at night")
            checked: NightLightService.active
            onToggled: (newState) => {
                NightLightService.setEnabled(newState);
                root.showToast(newState ? I18n.tr("Night Light enabled") : I18n.tr("Night Light disabled"), "bedtime");
            }
        }

        ColumnLayout {
            visible: NightLightService.active
            Layout.fillWidth: true
            spacing: 6

            Text {
                text: I18n.tr("Warmth Temperature")
                font.family: "Google Sans"
                font.pixelSize: 12
                font.bold: true
                color: Colors.cfg.textSecondary
            }

            SettingPills {
                currentValue: NightLightService.temperature
                fillWidth: true
                model: [
                    { "label": "2800K (Warm)", "val": 2800 },
                    { "label": "3500K (Default)", "val": 3500 },
                    { "label": "4000K (Mild)", "val": 4000 },
                    { "label": "4500K (Subtle)", "val": 4500 }
                ]
                onSelected: (val) => {
                    NightLightService.setTemperature(val);
                }
            }
        }

        SettingDivider {}

        SettingToggle {
            icon: "schedule"
            title: I18n.tr("Schedule Night Light")
            description: I18n.tr("Automatically turn on at %1 and off at %2")
                .arg(NightLightService.formatTime(NightLightService.startHour, NightLightService.startMinute))
                .arg(NightLightService.formatTime(NightLightService.endHour, NightLightService.endMinute))
            checked: NightLightService.scheduleEnabled
            onToggled: (newState) => {
                NightLightService.setScheduleEnabled(newState);
                root.showToast(
                    newState
                        ? I18n.tr("Night Light scheduled (%1 – %2)")
                            .arg(NightLightService.formatTime(NightLightService.startHour, NightLightService.startMinute))
                            .arg(NightLightService.formatTime(NightLightService.endHour, NightLightService.endMinute))
                        : I18n.tr("Night Light schedule disabled"),
                    "schedule"
                );
            }
        }

        ColumnLayout {
            visible: NightLightService.scheduleEnabled
            Layout.fillWidth: true
            spacing: 10

            RowLayout {
                Layout.fillWidth: true
                spacing: 10

                // Turn On time picker
                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: 62
                    radius: Config.m3ItemRadius
                    color: Colors.m3SurfaceContainerHigh

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 14
                        anchors.rightMargin: 10
                        spacing: 10

                        Text {
                            text: "nights_stay"
                            font.family: "Material Symbols Rounded"
                            font.pixelSize: 20
                            color: Colors.cfg.primary
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 1

                            Text {
                                text: I18n.tr("Turn On")
                                font.family: "Google Sans"
                                font.pixelSize: 11
                                color: Colors.cfg.textSecondary
                            }

                            Text {
                                text: NightLightService.formatTime(NightLightService.startHour, NightLightService.startMinute)
                                font.family: "Google Sans"
                                font.pixelSize: 15
                                font.bold: true
                                color: Colors.cfg.textBright
                            }
                        }

                        Rectangle {
                            implicitWidth: 30
                            implicitHeight: 30
                            radius: Config.m3PillRadius(width)
                            color: startMinusH.hovered ? Colors.m3SecondaryContainer : Colors.m3SurfaceContainer

                            Behavior on color { ColorAnimation { duration: 140 } }

                            HoverHandler { id: startMinusH }

                            Text {
                                anchors.centerIn: parent
                                text: "remove"
                                font.family: "Material Symbols Rounded"
                                font.pixelSize: 16
                                color: startMinusH.hovered ? Colors.m3OnSecondaryContainer : Colors.cfg.textBright
                            }

                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: NightLightService.stepStartMinutes(-30)
                            }
                        }

                        Rectangle {
                            implicitWidth: 30
                            implicitHeight: 30
                            radius: Config.m3PillRadius(width)
                            color: startPlusH.hovered ? Colors.m3SecondaryContainer : Colors.m3SurfaceContainer

                            Behavior on color { ColorAnimation { duration: 140 } }

                            HoverHandler { id: startPlusH }

                            Text {
                                anchors.centerIn: parent
                                text: "add"
                                font.family: "Material Symbols Rounded"
                                font.pixelSize: 16
                                color: startPlusH.hovered ? Colors.m3OnSecondaryContainer : Colors.cfg.textBright
                            }

                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: NightLightService.stepStartMinutes(30)
                            }
                        }
                    }
                }

                // Turn Off time picker
                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: 62
                    radius: Config.m3ItemRadius
                    color: Colors.m3SurfaceContainerHigh

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 14
                        anchors.rightMargin: 10
                        spacing: 10

                        Text {
                            text: "wb_sunny"
                            font.family: "Material Symbols Rounded"
                            font.pixelSize: 20
                            color: Colors.cfg.secondary
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 1

                            Text {
                                text: I18n.tr("Turn Off")
                                font.family: "Google Sans"
                                font.pixelSize: 11
                                color: Colors.cfg.textSecondary
                            }

                            Text {
                                text: NightLightService.formatTime(NightLightService.endHour, NightLightService.endMinute)
                                font.family: "Google Sans"
                                font.pixelSize: 15
                                font.bold: true
                                color: Colors.cfg.textBright
                            }
                        }

                        Rectangle {
                            implicitWidth: 30
                            implicitHeight: 30
                            radius: Config.m3PillRadius(width)
                            color: endMinusH.hovered ? Colors.m3SecondaryContainer : Colors.m3SurfaceContainer

                            Behavior on color { ColorAnimation { duration: 140 } }

                            HoverHandler { id: endMinusH }

                            Text {
                                anchors.centerIn: parent
                                text: "remove"
                                font.family: "Material Symbols Rounded"
                                font.pixelSize: 16
                                color: endMinusH.hovered ? Colors.m3OnSecondaryContainer : Colors.cfg.textBright
                            }

                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: NightLightService.stepEndMinutes(-30)
                            }
                        }

                        Rectangle {
                            implicitWidth: 30
                            implicitHeight: 30
                            radius: Config.m3PillRadius(width)
                            color: endPlusH.hovered ? Colors.m3SecondaryContainer : Colors.m3SurfaceContainer

                            Behavior on color { ColorAnimation { duration: 140 } }

                            HoverHandler { id: endPlusH }

                            Text {
                                anchors.centerIn: parent
                                text: "add"
                                font.family: "Material Symbols Rounded"
                                font.pixelSize: 16
                                color: endPlusH.hovered ? Colors.m3OnSecondaryContainer : Colors.cfg.textBright
                            }

                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: NightLightService.stepEndMinutes(30)
                            }
                        }
                    }
                }
            }

            RowLayout {
                Layout.fillWidth: true
                visible: NightLightService.startHour !== 19 || NightLightService.startMinute !== 0 || NightLightService.endHour !== 6 || NightLightService.endMinute !== 0

                Item { Layout.fillWidth: true }

                SettingButton {
                    icon: "restart_alt"
                    variant: "ghost"
                    compact: true
                    onClicked: NightLightService.resetScheduleDefaults()
                }
            }
        }
    }

    SettingNavGroup {
        SettingNavItem {
            icon: "monitor"
            title: I18n.tr("Monitors")
            description: I18n.tr("Resolution, refresh rate, scaling, mirroring, and arrangement canvas")
            statusText: (MonitorService.monitors && MonitorService.monitors.length > 0)
                ? I18n.tr("%1 display(s)").arg(MonitorService.monitors.length)
                : ""
            showDivider: false
            onClicked: root.pushSubpage("monitors", I18n.tr("Monitors"), "monitor")
        }
    }
}

