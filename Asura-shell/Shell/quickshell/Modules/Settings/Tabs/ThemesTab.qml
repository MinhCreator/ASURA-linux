import "../Components"
import QtQuick
import QtQuick.Layouts
import qs.Asura
import qs.Services

ColumnLayout {
    id: tabRoot

    required property var settingsRoot
    readonly property var root: settingsRoot

    Layout.fillWidth: true
    spacing: 22

    SettingSectionHeader {
        icon: "auto_awesome"
        title: I18n.tr("Themes")
        description: I18n.tr("Manage your saved visual themes or browse community themes")
    }

    SettingNavGroup {
        SettingNavItem {
            icon: "style"
            title: I18n.tr("My themes")
            description: I18n.tr("Saved visual styles: wallpaper, colors, bar, windows, and launcher")
            statusText: (PresetService.themes && PresetService.themes.length > 0)
                ? I18n.tr("%1 saved").arg(PresetService.themes.length)
                : ""
            onClicked: root.pushSubpage("my_themes", I18n.tr("My themes"), "style")
        }

        SettingNavItem {
            icon: "storefront"
            title: I18n.tr("Theme Store")
            description: I18n.tr("Discover and install curated community themes for Asura")
            isInConstruction: true
            showDivider: false
            onClicked: root.pushSubpage("theme_store", I18n.tr("Theme Store"), "storefront")
        }
    }
}

