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

    Component.onCompleted: {
        WifiService.refresh();
        WifiService.refreshVpns();
        WifiService.refreshDns();
    }

    SettingSectionHeader {
        icon: "wifi"
        title: I18n.tr("Network")
        description: I18n.tr("Manage Wi-Fi, airplane mode, hotspot, VPN, and DNS configuration")
    }

    SettingCard {
        SettingToggle {
            icon: "airplanemode_active"
            title: I18n.tr("Airplane Mode")
            description: I18n.tr("Disable all wireless radios (Wi-Fi, Bluetooth, and WWAN)")
            checked: WifiService.airplaneMode
            onToggled: (newState) => {
                WifiService.setAirplaneMode(newState);
                root.showToast(newState ? I18n.tr("Enabling Airplane Mode...") : I18n.tr("Disabling Airplane Mode..."), "airplanemode_active");
            }
        }
    }

    SettingNavGroup {
        SettingNavItem {
            icon: WifiService.getNetworkIcon()
            title: I18n.tr("Wi-Fi")
            description: WifiService.connected
                ? I18n.tr("Connected to %1").arg(WifiService.activeSsid)
                : (WifiService.wifiEnabled ? I18n.tr("Enabled • Not connected") : I18n.tr("Disabled"))
            statusText: WifiService.connected ? (WifiService.activeSignal + "%") : (WifiService.wifiEnabled ? I18n.tr("On") : I18n.tr("Off"))
            statusAccent: WifiService.connected
            onClicked: root.pushSubpage("wifi", I18n.tr("Wi-Fi"), "wifi")
        }

        SettingNavItem {
            icon: "wifi_tethering"
            title: I18n.tr("Hotspot")
            description: WifiService.hotspotActive
                ? I18n.tr("Broadcasting '%1'").arg(WifiService.hotspotSsid)
                : I18n.tr("Share your internet connection via Wi-Fi")
            statusText: WifiService.hotspotActive ? I18n.tr("Active") : I18n.tr("Off")
            statusAccent: WifiService.hotspotActive
            onClicked: root.pushSubpage("hotspot", I18n.tr("Hotspot"), "wifi_tethering")
        }

        SettingNavItem {
            icon: "vpn_lock"
            title: I18n.tr("VPN")
            description: I18n.tr("Manage NetworkManager VPN & WireGuard tunnels")
            statusText: {
                var active = (WifiService.vpnConnections || []).filter(function(v) { return v.active; });
                return active.length > 0 ? active[0].name : I18n.tr("Off");
            }
            statusAccent: (WifiService.vpnConnections || []).some(function(v) { return v.active; })
            onClicked: root.pushSubpage("vpn", I18n.tr("VPN"), "vpn_lock")
        }

        SettingNavItem {
            icon: "dns"
            title: I18n.tr("DNS")
            description: WifiService.dnsConnection
                ? I18n.tr("Connection: %1").arg(WifiService.dnsConnection)
                : I18n.tr("Configure custom DNS servers")
            statusText: WifiService.dnsAuto
                ? I18n.tr("Auto")
                : (WifiService.dnsConfigured.length > 0 ? WifiService.dnsConfigured[0] : I18n.tr("Custom"))
            statusAccent: !WifiService.dnsAuto
            showDivider: false
            onClicked: root.pushSubpage("dns", I18n.tr("DNS"), "dns")
        }
    }

    SettingCard {
        visible: WifiService.ethernetConnected

        RowLayout {
            Layout.fillWidth: true
            spacing: 12

            Rectangle {
                implicitWidth: 38
                implicitHeight: 38
                radius: 19
                color: Colors.m3IconContainer

                Text {
                    anchors.centerIn: parent
                    text: "lan"
                    font.family: "Material Symbols Rounded"
                    font.pixelSize: 19
                    color: Colors.cfg.primary
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 2

                Text {
                    text: WifiService.ethernetName || I18n.tr("Wired Ethernet")
                    font.family: "Google Sans"
                    font.pixelSize: 13
                    font.bold: true
                    color: Colors.cfg.textBright
                }

                Text {
                    text: WifiService.ethernetIp ? (I18n.tr("Connected • ") + WifiService.ethernetIp) : I18n.tr("Connected")
                    font.family: "Google Sans"
                    font.pixelSize: 11
                    color: Colors.cfg.textSecondary
                }
            }
        }
    }
}

