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
}
