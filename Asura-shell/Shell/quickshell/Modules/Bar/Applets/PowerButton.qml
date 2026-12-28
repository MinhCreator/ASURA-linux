import QtQuick
import QtQuick.Effects
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland

import qs.Asura
import qs.Modules.Bar.Applets

Item {
    id: root

    property color color1: Colors.cfg.secondary
    property color warningColor: Colors.cfg.warning

    property alias primary: root.color1
    property alias secondary: root.color1
    property alias warning: root.warningColor

    signal clicked()

    readonly property bool isVertical: Config.isBarVertical
    property real iconHeight: Math.round(22 * ((typeof Config !== "undefined" && Config.barIconScale !== undefined) ? Config.barIconScale : 1))
    property real iconWidth: Math.round(iconHeight * (710 / 790))
    readonly property string logoPath: {
        if (typeof Quickshell !== "undefined" && typeof Quickshell.shellPath === "function") {
            var p = Quickshell.shellPath("Assets/ASURA-LOGO.svg");
            if (p)
                return p.toString();
        }
        return Qt.resolvedUrl("../../../Assets/ASURA-LOGO.svg").toString();
    }

    implicitWidth: isVertical ? Math.round(22 * Config.barIconScale) : (iconWidth + Math.round(14 * Config.barIconScale))
    implicitHeight: isVertical ? Math.round(22 * Config.barIconScale) : iconHeight

    Layout.preferredWidth: implicitWidth
    Layout.preferredHeight: implicitHeight

    Behavior on implicitWidth {
        NumberAnimation {
            duration: 250
            easing.type: Easing.OutCubic
        }
    }

    HoverHandler {
        id: hoverHandler
    }

    readonly property bool isHovered: hoverHandler.hovered

    property alias hovered: root.isHovered
    property alias opened: root.isHovered

    MouseArea {
        anchors.fill: parent

        cursorShape: Qt.PointingHandCursor

        onClicked: {
            root.clicked()
        }
    }

    Rectangle {
        id: capsuleBackground

        anchors.fill: parent

        radius: Config.barInnerRadius(Math.min(width, height))

        color: root.warningColor

        opacity: root.isHovered ? 0.2 : 0

        Behavior on opacity {
            NumberAnimation {
                duration: 250
                easing.type: Easing.OutCubic
            }
        }
    }

    Image {
        id: logoImg

        anchors.centerIn: parent
        width: root.iconWidth
        height: root.iconHeight
        source: root.logoPath
        sourceSize.width: 256
        sourceSize.height: 256
        fillMode: Image.PreserveAspectFit
        smooth: true
        mipmap: true
        asynchronous: false
        visible: logoImg.status === Image.Ready
        layer.enabled: visible
        layer.textureSize: Qt.size(256, 256)
        layer.smooth: true
        layer.mipmap: true

        layer.effect: MultiEffect {
            colorization: 1
            colorizationColor: root.isHovered ? root.warningColor : root.color1
        }
    }

    Icon {
        id: powerFallbackIcon

        anchors.centerIn: parent
        visible: logoImg.status !== Image.Ready
        name: "power_settings_new"
        color: root.isHovered ? root.warningColor : root.color1
    }
}
