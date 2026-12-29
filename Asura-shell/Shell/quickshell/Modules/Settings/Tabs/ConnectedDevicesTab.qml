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
        icon: "devices"
        title: I18n.tr("Connected devices")
        description: I18n.tr("Bluetooth peripherals, nearby sharing, and multi-device synchronization")
    }

    SettingNavGroup {
        SettingNavItem {
            icon: BluetoothService.bluetoothEnabled ? "bluetooth" : "bluetooth_disabled"
            title: I18n.tr("Bluetooth")
            description: BluetoothService.hasConnectedDevice
                ? I18n.tr("Connected to %1").arg(BluetoothService.activeDeviceName)
                : (BluetoothService.bluetoothEnabled ? I18n.tr("Enabled • Ready to pair") : I18n.tr("Disabled"))
            statusText: BluetoothService.hasConnectedDevice
                ? I18n.tr("%1 connected").arg(BluetoothService.connectedDevices.length)
                : (BluetoothService.bluetoothEnabled ? I18n.tr("On") : I18n.tr("Off"))
            statusAccent: BluetoothService.hasConnectedDevice
            onClicked: root.pushSubpage("bluetooth", I18n.tr("Bluetooth"), "bluetooth")
        }

        SettingNavItem {
            icon: "share"
            title: I18n.tr("Asura share")
            description: I18n.tr("Send files and links quickly to nearby devices")
            isInConstruction: true
            onClicked: root.pushSubpage("asura_share", I18n.tr("Asura share"), "share")
        }

        SettingNavItem {
            icon: "sync"
            title: I18n.tr("Asura sync")
            description: I18n.tr("Sync clipboard, notifications, and shell preferences across devices")
            isInConstruction: true
            showDivider: false
            onClicked: root.pushSubpage("asura_sync", I18n.tr("Asura sync"), "sync")
        }
    }
}

