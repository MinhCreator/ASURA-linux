import QtQuick
import QtQuick.Layouts
import qs.Animations
import qs.Asura
import qs.Services

Item {
    id: root

    property bool isActive: false
    property int activeDesk: 0

    Timer {
        interval: 1600
        repeat: true
        running: root.isActive && !Motion.reduce
        onTriggered: root.activeDesk = (root.activeDesk + 1) % 3
    }

    component Keycap: Rectangle {
        property string label: ""

        implicitWidth: Math.max(28, capText.implicitWidth + 14)
        implicitHeight: 24
        radius: 8
        color: Colors.m3SurfaceContainerHigh

        Text {
            id: capText

            anchors.centerIn: parent
            text: parent.label
            font.family: "Google Sans"
            font.pixelSize: 11
            font.bold: true
            color: Colors.cfg.textBright
        }
    }

    component ShortcutLine: RowLayout {
        property string keys: ""
        property string desc: ""

        Layout.fillWidth: true
        spacing: 8

        Keycap {
            label: parent.keys
        }

        Text {
            text: parent.desc
            font.family: "Google Sans"
            font.pixelSize: 12
            color: Colors.cfg.textSecondary
            Layout.fillWidth: true
            elide: Text.ElideRight
        }
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: 12

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 4

            Text {
                text: I18n.tr("Essential shortcuts to feel right at home")
                font.family: "Google Sans"
                font.pixelSize: 22
                font.bold: true
                color: Colors.cfg.textBright
            }

            Text {
                Layout.fillWidth: true
                text: I18n.tr("You don't need to memorize everything at once — these everyday shortcuts cover apps, workspaces, windows, and Asura panels:")
                font.family: "Google Sans"
                font.pixelSize: 13
                color: Colors.cfg.textSecondary
                wrapMode: Text.WordWrap
            }
        }

        GridLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            columns: 2
            columnSpacing: 14
            rowSpacing: 14

            // Card 1: Quick Apps & Launcher
            Rectangle {
                Layout.fillWidth: true
                Layout.fillHeight: true
                radius: 20
                color: Colors.m3SurfaceContainer

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 16
                    spacing: 10

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 10

                        Rectangle {
                            width: 38
                            height: 38
                            radius: 19
                            color: Colors.m3IconContainer

                            Text {
                                anchors.centerIn: parent
                                text: "apps"
                                font.family: "Material Symbols Rounded"
                                font.pixelSize: 20
                                color: Colors.cfg.primary
                            }
                        }

                        Text {
                            text: I18n.tr("Launcher & quick apps")
                            font.family: "Google Sans"
                            font.pixelSize: 15
                            font.bold: true
                            color: Colors.cfg.textBright
                            Layout.fillWidth: true
                            elide: Text.ElideRight
                        }
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 6

                        ShortcutLine {
                            keys: "Super"
                            desc: I18n.tr("Open universal launcher")
                        }

                        ShortcutLine {
                            keys: "Super + T"
                            desc: I18n.tr("Open terminal")
                        }

                        ShortcutLine {
                            keys: "Super + B"
                            desc: I18n.tr("Open web browser")
                        }

                        ShortcutLine {
                            keys: "Super + E"
                            desc: I18n.tr("Open file manager")
                        }

                        ShortcutLine {
                            keys: "Super + C"
                            desc: I18n.tr("Open text editor")
                        }
                    }

                    Item { Layout.fillHeight: true }
                }
            }

            // Card 2: Workspaces (switch & move windows)
            Rectangle {
                Layout.fillWidth: true
                Layout.fillHeight: true
                radius: 20
                color: Colors.m3SurfaceContainer

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 16
                    spacing: 10

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 10

                        Rectangle {
                            width: 38
                            height: 38
                            radius: 19
                            color: Qt.alpha(Colors.cfg.tertiary, 0.16)

                            Text {
                                anchors.centerIn: parent
                                text: "view_carousel"
                                font.family: "Material Symbols Rounded"
                                font.pixelSize: 20
                                color: Colors.cfg.tertiary
                            }
                        }

                        Text {
                            text: I18n.tr("Separate desks for each task")
                            font.family: "Google Sans"
                            font.pixelSize: 15
                            font.bold: true
                            color: Colors.cfg.textBright
                            Layout.fillWidth: true
                            elide: Text.ElideRight
                        }
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 6

                        ShortcutLine {
                            keys: "Super + 1–5"
                            desc: I18n.tr("Switch to another workspace")
                        }

                        ShortcutLine {
                            keys: "Alt + 1–5"
                            desc: I18n.tr("Move active window to workspace")
                        }
                    }

                    Text {
                        Layout.fillWidth: true
                        text: I18n.tr("Keep each activity on its own clean screen — for example, browser on 1, work on 2, and music or chat on 3.")
                        font.family: "Google Sans"
                        font.pixelSize: 11
                        color: Colors.cfg.textSecondary
                        wrapMode: Text.WordWrap
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 8

                        Repeater {
                            model: [
                                { "num": "1", "label": I18n.tr("Web") },
                                { "num": "2", "label": I18n.tr("Work") },
                                { "num": "3", "label": I18n.tr("Media") }
                            ]

                            delegate: Rectangle {
                                required property var modelData
                                required property int index
                                readonly property bool current: index === root.activeDesk

                                Layout.fillWidth: true
                                implicitHeight: 26
                                radius: 13
                                color: current ? Colors.m3SecondaryContainer : Colors.m3SurfaceContainerHigh

                                Behavior on color { ColorAnimation { duration: Motion.dur(160) } }

                                Text {
                                    anchors.centerIn: parent
                                    text: modelData.num + " · " + modelData.label
                                    font.family: "Google Sans"
                                    font.pixelSize: 11
                                    font.bold: current
                                    color: current ? Colors.m3OnSecondaryContainer : Colors.cfg.textSecondary
                                }
                            }
                        }
                    }

                    Item { Layout.fillHeight: true }
                }
            }

            // Card 3: Window Controls
            Rectangle {
                Layout.fillWidth: true
                Layout.fillHeight: true
                radius: 20
                color: Colors.m3SurfaceContainer

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 16
                    spacing: 10

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 10

                        Rectangle {
                            width: 38
                            height: 38
                            radius: 19
                            color: Qt.alpha(Colors.cfg.secondary, 0.16)

                            Text {
                                anchors.centerIn: parent
                                text: "web_asset"
                                font.family: "Material Symbols Rounded"
                                font.pixelSize: 20
                                color: Colors.cfg.secondary
                            }
                        }

                        Text {
                            text: I18n.tr("Everyday window controls")
                            font.family: "Google Sans"
                            font.pixelSize: 15
                            font.bold: true
                            color: Colors.cfg.textBright
                            Layout.fillWidth: true
                            elide: Text.ElideRight
                        }
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 6

                        ShortcutLine {
                            keys: "Super + Q"
                            desc: I18n.tr("Close the current app")
                        }

                        ShortcutLine {
                            keys: "Super + W"
                            desc: I18n.tr("Float or snap a window freely")
                        }

                        ShortcutLine {
                            keys: "Super + F"
                            desc: I18n.tr("Expand app to full screen")
                        }

                        ShortcutLine {
                            keys: "Super + Tab"
                            desc: I18n.tr("Switch window layout mode")
                        }
                    }

                    Item { Layout.fillHeight: true }
                }
            }

            // Card 4: Asura Panels & Tools
            Rectangle {
                Layout.fillWidth: true
                Layout.fillHeight: true
                radius: 20
                color: Colors.m3SurfaceContainer

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 16
                    spacing: 10

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 10

                        Rectangle {
                            width: 38
                            height: 38
                            radius: 19
                            color: Qt.alpha(Colors.cfg.success, 0.16)

                            Text {
                                anchors.centerIn: parent
                                text: "tune"
                                font.family: "Material Symbols Rounded"
                                font.pixelSize: 20
                                color: Colors.cfg.success
                            }
                        }

                        Text {
                            text: I18n.tr("Asura panels & quick tools")
                            font.family: "Google Sans"
                            font.pixelSize: 15
                            font.bold: true
                            color: Colors.cfg.textBright
                            Layout.fillWidth: true
                            elide: Text.ElideRight
                        }
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 6

                        ShortcutLine {
                            keys: "Super + A"
                            desc: I18n.tr("Open Control Panel")
                        }

                        ShortcutLine {
                            keys: "Super + V"
                            desc: I18n.tr("Open clipboard history")
                        }

                        ShortcutLine {
                            keys: "Super + Shift + W"
                            desc: I18n.tr("Open wallpaper selector")
                        }

                        ShortcutLine {
                            keys: "Super + Shift + S"
                            desc: I18n.tr("Take a screenshot")
                        }

                        ShortcutLine {
                            keys: "Super + L"
                            desc: I18n.tr("Lock screen")
                        }
                    }

                    Item { Layout.fillHeight: true }
                }
            }
        }
    }
}
