import QtQuick
import QtQuick.Layouts
import qs.Animations
import qs.Asura
import qs.Services

Item {
    id: root

    implicitWidth: 320
    implicitHeight: Math.max(110, Math.min(420, mainColumn.implicitHeight + 28))
    clip: true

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

    onVisibleChanged: {
        ContextStatusService.menuOpen = visible;
        if (visible)
            ContextStatusService.refresh();
    }

    Component.onDestruction: {
        ContextStatusService.menuOpen = false;
    }

    MenuEntrance {
        id: menuEntrance

        active: root.visible
        duration: 0
        startOffsetY: 0
        startScale: 1.0
    }

    ColumnLayout {
        id: mainColumn

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.margins: 14
        spacing: 10
        opacity: menuEntrance.opacity

        RowLayout {
            Layout.fillWidth: true
            spacing: 8

            Text {
                text: I18n.tr("Active Status")
                font.family: "Google Sans"
                font.pixelSize: 16
                font.bold: true
                color: Colors.cfg.textBright
                Layout.fillWidth: true
            }

            Rectangle {
                visible: ContextStatusService.activeCount > 0
                implicitWidth: Math.max(22, countLabel.implicitWidth + 12)
                implicitHeight: 20
                radius: 10
                color: Qt.alpha(Colors.cfg.primary, 0.16)

                Text {
                    id: countLabel

                    anchors.centerIn: parent
                    text: String(ContextStatusService.activeCount)
                    font.family: "Google Sans"
                    font.pixelSize: 11
                    font.bold: true
                    color: Colors.cfg.primary
                }
            }
        }

        Rectangle {
            visible: !ContextStatusService.hasActiveItems
            Layout.fillWidth: true
            Layout.preferredHeight: 54
            radius: 12
            color: Qt.alpha(Colors.cfg.text, 0.04)
            border.color: Qt.alpha(Colors.cfg.text, 0.08)

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 12
                anchors.rightMargin: 12
                spacing: 10

                Text {
                    text: "check_circle"
                    font.family: "Material Symbols Rounded"
                    font.pixelSize: 18
                    color: Colors.cfg.success
                }

                Text {
                    text: I18n.tr("No active indicators")
                    font.family: "Google Sans"
                    font.pixelSize: 12
                    color: Qt.alpha(Colors.cfg.text, 0.78)
                    Layout.fillWidth: true
                    elide: Text.ElideRight
                }
            }
        }

        ColumnLayout {
            visible: ContextStatusService.hasActiveItems
            Layout.fillWidth: true
            spacing: 8

            Repeater {
                model: ContextStatusService.activeItems

                delegate: Rectangle {
                    id: itemCard

                    required property var modelData
                    readonly property color accentColor: root.toneColor(modelData.tone)

                    Layout.fillWidth: true
                    implicitHeight: cardRow.implicitHeight + 16
                    radius: 12
                    color: Qt.alpha(Colors.cfg.text, 0.04)
                    border.color: Qt.alpha(Colors.cfg.text, 0.08)

                    RowLayout {
                        id: cardRow

                        anchors.fill: parent
                        anchors.leftMargin: 10
                        anchors.rightMargin: 10
                        anchors.topMargin: 8
                        anchors.bottomMargin: 8
                        spacing: 10

                        Rectangle {
                            implicitWidth: 30
                            implicitHeight: 30
                            radius: 15
                            color: Qt.alpha(itemCard.accentColor, 0.16)
                            Layout.alignment: Qt.AlignVCenter

                            Text {
                                anchors.centerIn: parent
                                text: itemCard.modelData.icon
                                font.family: "Material Symbols Rounded"
                                font.pixelSize: 17
                                color: itemCard.accentColor
                            }
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            Layout.alignment: Qt.AlignVCenter
                            spacing: 1

                            Text {
                                text: itemCard.modelData.title
                                font.family: "Google Sans"
                                font.pixelSize: 13
                                font.bold: true
                                color: Colors.cfg.textBright
                                Layout.fillWidth: true
                                elide: Text.ElideRight
                            }

                            Text {
                                visible: Boolean(itemCard.modelData.subtitle && itemCard.modelData.subtitle.length > 0)
                                text: itemCard.modelData.subtitle || ""
                                font.family: "Google Sans"
                                font.pixelSize: 11
                                color: Qt.alpha(Colors.cfg.text, 0.72)
                                Layout.fillWidth: true
                                elide: Text.ElideRight
                            }
                        }

                        Rectangle {
                            id: actionBtn

                            visible: Boolean(itemCard.modelData.actionLabel && itemCard.modelData.actionLabel.length > 0)
                            implicitWidth: Math.max(56, actionText.implicitWidth + 18)
                            implicitHeight: 26
                            radius: 13
                            color: actionMouse.containsMouse
                                ? Qt.alpha(itemCard.accentColor, 0.26)
                                : Qt.alpha(itemCard.accentColor, 0.14)
                            border.color: Qt.alpha(itemCard.accentColor, 0.28)
                            Layout.alignment: Qt.AlignVCenter

                            Behavior on color {
                                ColorAnimation {
                                    duration: 120
                                }
                            }

                            Text {
                                id: actionText

                                anchors.centerIn: parent
                                text: itemCard.modelData.actionLabel || ""
                                font.family: "Google Sans"
                                font.pixelSize: 11
                                font.bold: true
                                color: itemCard.accentColor
                            }

                            MouseArea {
                                id: actionMouse

                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: ContextStatusService.triggerAction(
                                    itemCard.modelData.id,
                                    itemCard.modelData.actionTarget
                                )
                            }
                        }
                    }
                }
            }
        }
    }
}
