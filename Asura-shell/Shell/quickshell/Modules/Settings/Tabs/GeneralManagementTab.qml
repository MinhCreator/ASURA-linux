import "../Components"
import QtQuick
import QtQuick.Layouts
import qs.Asura

ColumnLayout {
    id: tabRoot

    required property var settingsRoot
    readonly property var root: settingsRoot

    Layout.fillWidth: true
    Layout.rightMargin: 10
    spacing: 18

    SettingSectionHeader {
        icon: "tune"
        title: I18n.tr("General management")
        description: I18n.tr("Interface language, input devices, and keyboard layouts")
    }

    ColumnLayout {
        Layout.fillWidth: true
        spacing: 8

        Text {
            text: I18n.tr("System & Input")
            font.family: "Google Sans"
            font.pixelSize: 12
            font.weight: Font.DemiBold
            color: root.textMuted
            Layout.leftMargin: 4
        }

        SettingNavGroup {
            SettingNavItem {
                icon: "translate"
                title: I18n.tr("Language")
                description: I18n.tr("Display language for menus, settings, bar, and launcher")
                statusText: I18n.currentLanguageMeta ? I18n.currentLanguageMeta.nativeName : "English"
                onClicked: root.pushSubpage("language", I18n.tr("Language"), "translate")
            }

            SettingNavItem {
                icon: "keyboard"
                title: I18n.tr("Mouse & Keyboard")
                description: I18n.tr("Input devices, touchpad gestures, and keyboard layouts")
                showDivider: false
                onClicked: root.pushSubpage("keyboard", I18n.tr("Mouse & Keyboard"), "keyboard")
            }
        }
    }

    SettingSectionHeader {
        icon: "schedule"
        title: I18n.tr("Clock & Time Format")
        description: I18n.tr("Time standard (12h / 24h) and calendar week configuration")
    }

    SettingCard {
        SettingToggle {
            icon: "schedule"
            title: I18n.tr("24-Hour Time Format")
            checked: !!(Config.cfg && Config.cfg.clock24h)
            onToggled: (newState) => {
                Config.cfg.clock24h = newState;
                Config.save();
            }
        }

        SettingDivider {}

        SettingToggle {
            icon: "calendar_month"
            title: I18n.tr("Start Week on Monday")
            checked: !!(Config.cfg && Config.cfg.weekStartsOnMonday)
            onToggled: (newState) => {
                Config.cfg.weekStartsOnMonday = newState;
                Config.save();
            }
        }
    }

    SettingSectionHeader {
        icon: "videocam"
        title: I18n.tr("Desktop & System Paths")
        description: I18n.tr("Directories and file paths for system screen recordings and media captures")
    }

    SettingCard {
        RowLayout {
            Layout.fillWidth: true
            spacing: 12

            Text {
                text: "videocam"
                font.pixelSize: 22
                font.family: "Material Symbols Rounded"
                color: root.color1
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 2

                Text {
                    text: I18n.tr("Screen Recordings Folder")
                    font.family: "Google Sans"
                    font.pixelSize: 12
                    font.bold: true
                    color: root.textColor
                }

                Text {
                    text: (Config.cfg && Config.cfg.recordingsFolder) ? Config.cfg.recordingsFolder : "~/Videos/Recordings"
                    font.family: "Google Sans"
                    font.pixelSize: 10
                    color: root.textMuted
                    elide: Text.ElideMiddle
                    Layout.fillWidth: true
                }
            }

            SettingButton {
                icon: "folder_open"
                text: I18n.tr("Browse")
                variant: "secondary"
                compact: true
                onClicked: root.selectRecordingsFolderProc.running = true
            }

            SettingButton {
                visible: Config.cfg && Config.cfg.recordingsFolder && Config.cfg.recordingsFolder !== "~/Videos/Recordings"
                icon: "restart_alt"
                variant: "secondary"
                compact: true
                onClicked: {
                    Config.cfg.recordingsFolder = "~/Videos/Recordings";
                    Config.save();
                }
            }
        }
    }
}
