import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import qs.Asura
import qs.Modules.Bar.Applets

Item {
    id: root

    readonly property bool isVertical: Config.isBarVertical
    property color textColor: Colors.cfg.text
    property real iconSize: Math.round(20 * ((typeof Config !== "undefined" && Config.barIconScale !== undefined) ? Config.barIconScale : 1))

    implicitWidth: isVertical ? Math.round(22 * Config.barIconScale) : (appsIcon.implicitWidth + Math.round(12 * Config.barIconScale))
    implicitHeight: isVertical ? Math.round(22 * Config.barIconScale) : appsIcon.implicitHeight
    Layout.preferredWidth: implicitWidth
    Layout.preferredHeight: implicitHeight
    Layout.alignment: Qt.AlignVCenter

    Text {
        id: appsIcon

        anchors.centerIn: parent
        text: "apps"
        color: root.textColor
        font.family: "Material Symbols Rounded"
        font.pixelSize: root.iconSize
        verticalAlignment: Text.AlignVCenter
        horizontalAlignment: Text.AlignHCenter
    }
}
