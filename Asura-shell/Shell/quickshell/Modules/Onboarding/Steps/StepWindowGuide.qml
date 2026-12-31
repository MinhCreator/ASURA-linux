import QtQuick
import QtQuick.Layouts
import qs.Animations
import qs.Asura
import qs.Services

Item {
    id: root

    property bool isActive: false
    property int animPhase: 0

    readonly property string activeLayout: {
        var l = String(WindowService.layoutMode || WindowModeService.currentLayout || "dwindle").toLowerCase();
        if (l === "scrolling" || l === "master" || l === "dwindle")
            return l;
        return "dwindle";
    }

    function pickLayout(layoutId) {
        WindowService.updateSetting("layout", layoutId);
        WindowModeService.setLayout(layoutId);
        root.animPhase = 0;
    }

    Timer {
        interval: 1700
        repeat: true
        running: root.isActive && !Motion.reduce
        onTriggered: root.animPhase = (root.animPhase + 1) % 3
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: 14

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 4

            Text {
                text: I18n.tr("How your windows organize themselves")
                font.family: "Google Sans"
                font.pixelSize: 22
                font.bold: true
                color: Colors.cfg.textBright
            }

            Text {
                Layout.fillWidth: true
                text: I18n.tr("Instead of piling up on top of each other, windows in Asura arrange themselves neatly on screen. Pick the style that feels most natural to you:")
                font.family: "Google Sans"
                font.pixelSize: 13
                color: Colors.cfg.textSecondary
                wrapMode: Text.WordWrap
            }
        }

        // Three interactive illustrated layout cards (pure M3 secondaryContainer selection, zero borders)
        RowLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: 12

            // 1. Smart Grid (dwindle)
            Rectangle {
                id: dwindleCard

                readonly property bool selected: root.activeLayout === "dwindle"
                readonly property int p: root.animPhase

                Layout.fillWidth: true
                Layout.fillHeight: true
                radius: 20
                color: selected
                    ? Colors.m3SecondaryContainer
                    : (dwindleMouse.containsMouse ? Colors.m3SurfaceContainerHigh : Colors.m3SurfaceContainer)

                Behavior on color { ColorAnimation { duration: Motion.dur(140) } }

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 16
                    spacing: 12

                    // Animated mini-screen (recessed tonal surface)
                    Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 150
                        radius: 14
                        color: Colors.m3SurfaceContainerLowest
                        clip: true

                        Rectangle {
                            anchors.top: parent.top
                            anchors.left: parent.left
                            anchors.right: parent.right
                            height: 10
                            color: Qt.alpha(Colors.cfg.text, 0.08)
                        }

                        Item {
                            anchors.fill: parent
                            anchors.topMargin: 16
                            anchors.leftMargin: 8
                            anchors.rightMargin: 8
                            anchors.bottomMargin: 8

                            Rectangle {
                                x: 0
                                y: 0
                                width: dwindleCard.p === 0 ? parent.width : (parent.width * 0.5 - 3)
                                height: parent.height
                                radius: 8
                                color: Qt.alpha(Colors.cfg.primary, 0.28)

                                Behavior on width { NumberAnimation { duration: Motion.dur(360); easing.type: Easing.OutCubic } }

                                Text {
                                    anchors.centerIn: parent
                                    text: "language"
                                    font.family: "Material Symbols Rounded"
                                    font.pixelSize: 22
                                    color: Colors.cfg.primary
                                }
                            }

                            Rectangle {
                                x: parent.width * 0.5 + 3
                                y: 0
                                width: parent.width * 0.5 - 3
                                height: dwindleCard.p === 2 ? (parent.height * 0.5 - 3) : parent.height
                                opacity: dwindleCard.p >= 1 ? 1.0 : 0.0
                                radius: 8
                                color: Qt.alpha(Colors.cfg.tertiary, 0.26)

                                Behavior on height { NumberAnimation { duration: Motion.dur(360); easing.type: Easing.OutCubic } }
                                Behavior on opacity { NumberAnimation { duration: Motion.dur(260) } }

                                Text {
                                    anchors.centerIn: parent
                                    text: "description"
                                    font.family: "Material Symbols Rounded"
                                    font.pixelSize: 20
                                    color: Colors.cfg.tertiary
                                }
                            }

                            Rectangle {
                                x: parent.width * 0.5 + 3
                                y: parent.height * 0.5 + 3
                                width: parent.width * 0.5 - 3
                                height: parent.height * 0.5 - 3
                                opacity: dwindleCard.p === 2 ? 1.0 : 0.0
                                radius: 8
                                color: Qt.alpha(Colors.cfg.secondary, 0.28)

                                Behavior on opacity { NumberAnimation { duration: Motion.dur(260) } }

                                Text {
                                    anchors.centerIn: parent
                                    text: "chat"
                                    font.family: "Material Symbols Rounded"
                                    font.pixelSize: 18
                                    color: Colors.cfg.secondary
                                }
                            }
                        }
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 6

                        Text {
                            text: I18n.tr("Smart Grid")
                            font.family: "Google Sans"
                            font.pixelSize: 15
                            font.bold: true
                            color: dwindleCard.selected ? Colors.m3OnSecondaryContainer : Colors.cfg.textBright
                            Layout.fillWidth: true
                        }

                        Rectangle {
                            visible: dwindleCard.selected
                            width: 22
                            height: 22
                            radius: 11
                            color: Colors.cfg.primary

                            Text {
                                anchors.centerIn: parent
                                text: "check"
                                font.family: "Material Symbols Rounded"
                                font.pixelSize: 14
                                color: Colors.cfg.on_primary
                            }
                        }
                    }

                    Text {
                        Layout.fillWidth: true
                        text: I18n.tr("Automatically splits the screen as you open new apps so everything stays visible side by side.")
                        font.family: "Google Sans"
                        font.pixelSize: 12
                        color: dwindleCard.selected
                            ? Qt.alpha(Colors.m3OnSecondaryContainer, 0.82)
                            : Colors.cfg.textSecondary
                        wrapMode: Text.WordWrap
                    }

                    Item { Layout.fillHeight: true }
                }

                MouseArea {
                    id: dwindleMouse

                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.pickLayout("dwindle")
                }
            }

            // 2. Sliding Strip (scrolling)
            Rectangle {
                id: scrollingCard

                readonly property bool selected: root.activeLayout === "scrolling"
                readonly property int p: root.animPhase

                Layout.fillWidth: true
                Layout.fillHeight: true
                radius: 20
                color: selected
                    ? Colors.m3SecondaryContainer
                    : (scrollingMouse.containsMouse ? Colors.m3SurfaceContainerHigh : Colors.m3SurfaceContainer)

                Behavior on color { ColorAnimation { duration: Motion.dur(140) } }

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 16
                    spacing: 12

                    Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 150
                        radius: 14
                        color: Colors.m3SurfaceContainerLowest
                        clip: true

                        Rectangle {
                            anchors.top: parent.top
                            anchors.left: parent.left
                            anchors.right: parent.right
                            height: 10
                            color: Qt.alpha(Colors.cfg.text, 0.08)
                        }

                        Item {
                            anchors.fill: parent
                            anchors.topMargin: 16
                            anchors.leftMargin: 8
                            anchors.rightMargin: 8
                            anchors.bottomMargin: 8
                            clip: true

                            Row {
                                id: stripRow

                                spacing: 6
                                height: parent.height
                                x: scrollingCard.p === 0 ? 0 : (scrollingCard.p === 1 ? -54 : -108)

                                Behavior on x {
                                    NumberAnimation {
                                        duration: Motion.dur(440)
                                        easing.type: Easing.InOutCubic
                                    }
                                }

                                Repeater {
                                    model: [
                                        { "icon": "language", "tone": "primary" },
                                        { "icon": "description", "tone": "tertiary" },
                                        { "icon": "music_note", "tone": "secondary" }
                                    ]

                                    delegate: Rectangle {
                                        required property var modelData

                                        width: 112
                                        height: stripRow.height
                                        radius: 8
                                        color: modelData.tone === "primary"
                                            ? Qt.alpha(Colors.cfg.primary, 0.28)
                                            : (modelData.tone === "tertiary" ? Qt.alpha(Colors.cfg.tertiary, 0.26) : Qt.alpha(Colors.cfg.secondary, 0.28))

                                        Text {
                                            anchors.centerIn: parent
                                            text: modelData.icon
                                            font.family: "Material Symbols Rounded"
                                            font.pixelSize: 22
                                            color: modelData.tone === "primary"
                                                ? Colors.cfg.primary
                                                : (modelData.tone === "tertiary" ? Colors.cfg.tertiary : Colors.cfg.secondary)
                                        }
                                    }
                                }
                            }
                        }
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 6

                        Text {
                            text: I18n.tr("Sliding Strip")
                            font.family: "Google Sans"
                            font.pixelSize: 15
                            font.bold: true
                            color: scrollingCard.selected ? Colors.m3OnSecondaryContainer : Colors.cfg.textBright
                            Layout.fillWidth: true
                        }

                        Rectangle {
                            visible: scrollingCard.selected
                            width: 22
                            height: 22
                            radius: 11
                            color: Colors.cfg.primary

                            Text {
                                anchors.centerIn: parent
                                text: "check"
                                font.family: "Material Symbols Rounded"
                                font.pixelSize: 14
                                color: Colors.cfg.on_primary
                            }
                        }
                    }

                    Text {
                        Layout.fillWidth: true
                        text: I18n.tr("Lines up full-height windows side by side like pages on a ribbon that glide smoothly left and right.")
                        font.family: "Google Sans"
                        font.pixelSize: 12
                        color: scrollingCard.selected
                            ? Qt.alpha(Colors.m3OnSecondaryContainer, 0.82)
                            : Colors.cfg.textSecondary
                        wrapMode: Text.WordWrap
                    }

                    Item { Layout.fillHeight: true }
                }

                MouseArea {
                    id: scrollingMouse

                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.pickLayout("scrolling")
                }
            }

            // 3. Focus + Side Stack (master)
            Rectangle {
                id: masterCard

                readonly property bool selected: root.activeLayout === "master"
                readonly property int p: root.animPhase

                Layout.fillWidth: true
                Layout.fillHeight: true
                radius: 20
                color: selected
                    ? Colors.m3SecondaryContainer
                    : (masterMouse.containsMouse ? Colors.m3SurfaceContainerHigh : Colors.m3SurfaceContainer)

                Behavior on color { ColorAnimation { duration: Motion.dur(140) } }

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 16
                    spacing: 12

                    Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 150
                        radius: 14
                        color: Colors.m3SurfaceContainerLowest
                        clip: true

                        Rectangle {
                            anchors.top: parent.top
                            anchors.left: parent.left
                            anchors.right: parent.right
                            height: 10
                            color: Qt.alpha(Colors.cfg.text, 0.08)
                        }

                        Item {
                            anchors.fill: parent
                            anchors.topMargin: 16
                            anchors.leftMargin: 8
                            anchors.rightMargin: 8
                            anchors.bottomMargin: 8

                            Rectangle {
                                x: 0
                                y: 0
                                width: masterCard.p === 0 ? parent.width : (parent.width * 0.62 - 3)
                                height: parent.height
                                radius: 8
                                color: Qt.alpha(Colors.cfg.primary, 0.28)

                                Behavior on width { NumberAnimation { duration: Motion.dur(360); easing.type: Easing.OutCubic } }

                                Text {
                                    anchors.centerIn: parent
                                    text: "work"
                                    font.family: "Material Symbols Rounded"
                                    font.pixelSize: 24
                                    color: Colors.cfg.primary
                                }
                            }

                            Rectangle {
                                x: parent.width * 0.62 + 3
                                y: 0
                                width: parent.width * 0.38 - 3
                                height: masterCard.p === 2 ? (parent.height * 0.5 - 3) : parent.height
                                opacity: masterCard.p >= 1 ? 1.0 : 0.0
                                radius: 8
                                color: Qt.alpha(Colors.cfg.tertiary, 0.26)

                                Behavior on height { NumberAnimation { duration: Motion.dur(360); easing.type: Easing.OutCubic } }
                                Behavior on opacity { NumberAnimation { duration: Motion.dur(260) } }

                                Text {
                                    anchors.centerIn: parent
                                    text: "chat"
                                    font.family: "Material Symbols Rounded"
                                    font.pixelSize: 18
                                    color: Colors.cfg.tertiary
                                }
                            }

                            Rectangle {
                                x: parent.width * 0.62 + 3
                                y: parent.height * 0.5 + 3
                                width: parent.width * 0.38 - 3
                                height: parent.height * 0.5 - 3
                                opacity: masterCard.p === 2 ? 1.0 : 0.0
                                radius: 8
                                color: Qt.alpha(Colors.cfg.secondary, 0.28)

                                Behavior on opacity { NumberAnimation { duration: Motion.dur(260) } }

                                Text {
                                    anchors.centerIn: parent
                                    text: "music_note"
                                    font.family: "Material Symbols Rounded"
                                    font.pixelSize: 18
                                    color: Colors.cfg.secondary
                                }
                            }
                        }
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 6

                        Text {
                            text: I18n.tr("Focus + Side Stack")
                            font.family: "Google Sans"
                            font.pixelSize: 15
                            font.bold: true
                            color: masterCard.selected ? Colors.m3OnSecondaryContainer : Colors.cfg.textBright
                            Layout.fillWidth: true
                        }

                        Rectangle {
                            visible: masterCard.selected
                            width: 22
                            height: 22
                            radius: 11
                            color: Colors.cfg.primary

                            Text {
                                anchors.centerIn: parent
                                text: "check"
                                font.family: "Material Symbols Rounded"
                                font.pixelSize: 14
                                color: Colors.cfg.on_primary
                            }
                        }
                    }

                    Text {
                        Layout.fillWidth: true
                        text: I18n.tr("Keeps your main app large and centered in focus while secondary apps stack cleanly on the side.")
                        font.family: "Google Sans"
                        font.pixelSize: 12
                        color: masterCard.selected
                            ? Qt.alpha(Colors.m3OnSecondaryContainer, 0.82)
                            : Colors.cfg.textSecondary
                        wrapMode: Text.WordWrap
                    }

                    Item { Layout.fillHeight: true }
                }

                MouseArea {
                    id: masterMouse

                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.pickLayout("master")
                }
            }
        }

        // Tonal reassurance tip banner (borderless)
        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: 50
            radius: 14
            color: Colors.m3SurfaceContainerHigh

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 16
                anchors.rightMargin: 16
                spacing: 10

                Text {
                    text: "tips_and_updates"
                    font.family: "Material Symbols Rounded"
                    font.pixelSize: 20
                    color: Colors.cfg.primary
                }

                Text {
                    Layout.fillWidth: true
                    text: I18n.tr("Prefer a free-floating window like on Windows or macOS? Press Super + W anytime to float a window or snap it right back.")
                    font.family: "Google Sans"
                    font.pixelSize: 12
                    color: Colors.cfg.textBright
                    wrapMode: Text.WordWrap
                }
            }
        }
    }
}
