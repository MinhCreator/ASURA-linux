import QtQuick
import QtQuick.Layouts
import qs.Asura
import qs.Services

Item {
    id: root

    readonly property bool isVertical: Config.isBarVertical
    readonly property bool hasContent: ContextStatusService.hasActiveItems
    readonly property bool isHovered: hoverHandler.hovered

    signal clicked()

    function toneColor(tone) {
        if (tone === "error")
            return Colors.cfg.error;
        if (tone === "warning")
            return Colors.cfg.warning;
        if (tone === "success")
            return Colors.cfg.success;
        if (tone === "secondary")
            return Colors.cfg.secondary;
        if (tone === "tertiary")
            return Colors.cfg.tertiary;
        return Colors.cfg.primary;
    }

    visible: hasContent || DesktopWidgetService.diyModeActive
    implicitWidth: visible
        ? (isVertical
            ? Math.round(28 * Config.barIconScale)
            : Math.round(contentGrid.implicitWidth + 12 * Config.barIconScale))
        : 0
    implicitHeight: visible
        ? (isVertical
            ? Math.round(contentGrid.implicitHeight + 12 * Config.barIconScale)
            : Math.round(26 * Config.barIconScale))
        : 0

    Rectangle {
        anchors.fill: parent
        radius: Math.round(10 * Config.barIconScale)
        color: root.isHovered ? Qt.alpha(Colors.cfg.text, 0.12) : "transparent"

        Behavior on color {
            ColorAnimation {
                duration: 140
            }
        }
    }

    GridLayout {
        id: contentGrid

        anchors.centerIn: parent
        columns: root.isVertical ? 1 : -1
        rows: root.isVertical ? -1 : 1
        columnSpacing: root.isVertical ? 0 : Math.round(5 * Config.barIconScale)
        rowSpacing: root.isVertical ? Math.round(5 * Config.barIconScale) : 0

        Repeater {
            model: root.hasContent ? ContextStatusService.activeItems : []

            delegate: Text {
                id: iconGlyph

                required property var modelData
                readonly property bool shouldPulse: modelData.id === "recording" || modelData.id === "screen"

                text: modelData.icon
                font.family: "Material Symbols Rounded"
                font.pixelSize: Math.round(15 * Config.barIconScale)
                color: root.toneColor(modelData.tone)
                Layout.alignment: Qt.AlignHCenter | Qt.AlignVCenter

                SequentialAnimation on opacity {
                    running: root.visible && iconGlyph.shouldPulse
                    loops: Animation.Infinite
                    NumberAnimation {
                        from: 1.0
                        to: 0.45
                        duration: 900
                        easing.type: Easing.InOutSine
                    }
                    NumberAnimation {
                        from: 0.45
                        to: 1.0
                        duration: 900
                        easing.type: Easing.InOutSine
                    }
                }
            }
        }

        Text {
            visible: !root.hasContent && DesktopWidgetService.diyModeActive
            text: "sensors"
            font.family: "Material Symbols Rounded"
            font.pixelSize: Math.round(15 * Config.barIconScale)
            color: Qt.alpha(Colors.cfg.text, 0.55)
            Layout.alignment: Qt.AlignHCenter | Qt.AlignVCenter
        }
    }

    HoverHandler {
        id: hoverHandler
    }

    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
    }
}
