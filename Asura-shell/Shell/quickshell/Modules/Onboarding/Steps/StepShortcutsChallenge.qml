import QtQuick
import QtQuick.Layouts
import qs.Animations
import qs.Asura
import qs.Services

Item {
    id: root

    property bool isActive: false
    readonly property bool completed: OnboardingService.shortcutsChallengeCompleted
    readonly property bool timedOut: OnboardingService.shortcutsChallengeTimedOut
    readonly property bool unlocked: completed || timedOut
    readonly property int remaining: OnboardingService.shortcutsChallengeRemaining

    ColumnLayout {
        anchors.fill: parent
        spacing: 20

        Item {
            Layout.fillHeight: true
            Layout.maximumHeight: 16
        }

        // Icon badge
        Rectangle {
            Layout.alignment: Qt.AlignHCenter
            width: 72
            height: 72
            radius: 36
            color: root.completed ? Colors.m3SecondaryContainer : Colors.m3IconContainer

            Behavior on color { ColorAnimation { duration: Motion.dur(220) } }

            Text {
                anchors.centerIn: parent
                text: root.completed ? "check_circle" : "keyboard"
                font.family: "Material Symbols Rounded"
                font.pixelSize: 34
                color: root.completed ? Colors.m3OnSecondaryContainer : Colors.cfg.primary
            }
        }

        // Title & description
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 6

            Text {
                Layout.fillWidth: true
                horizontalAlignment: Text.AlignHCenter
                text: I18n.tr("All shortcuts, always one key away")
                font.family: "Google Sans"
                font.pixelSize: 24
                font.bold: true
                color: Colors.cfg.textBright
            }

            Text {
                Layout.alignment: Qt.AlignHCenter
                Layout.maximumWidth: 600
                Layout.fillWidth: true
                horizontalAlignment: Text.AlignHCenter
                text: I18n.tr("Whenever you forget a shortcut, you can open the visual cheat sheet from anywhere. Try pressing it now to unlock the next step:")
                font.family: "Google Sans"
                font.pixelSize: 13
                color: Colors.cfg.textSecondary
                wrapMode: Text.WordWrap
            }
        }

        // Central M3 tonal keycap card
        Rectangle {
            id: keyCard

            Layout.alignment: Qt.AlignHCenter
            Layout.preferredWidth: Math.min(parent.width, 460)
            implicitHeight: keyCardCol.implicitHeight + 44
            radius: 24
            color: root.completed ? Colors.m3SecondaryContainer : Colors.m3SurfaceContainer

            Behavior on color { ColorAnimation { duration: Motion.dur(220) } }

            ColumnLayout {
                id: keyCardCol

                anchors.centerIn: parent
                width: parent.width - 40
                spacing: 16

                Row {
                    Layout.alignment: Qt.AlignHCenter
                    spacing: 12

                    Rectangle {
                        implicitWidth: Math.max(88, superKeyText.implicitWidth + 32)
                        implicitHeight: 54
                        radius: 14
                        color: root.completed ? Colors.m3Surface : Colors.m3SurfaceContainerHigh

                        Text {
                            id: superKeyText
                            anchors.centerIn: parent
                            text: "Super"
                            font.family: "Google Sans"
                            font.pixelSize: 18
                            font.bold: true
                            color: Colors.cfg.textBright
                        }
                    }

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: "+"
                        font.family: "Google Sans"
                        font.pixelSize: 20
                        font.bold: true
                        color: root.completed ? Colors.m3OnSecondaryContainer : Colors.cfg.textSecondary
                    }

                    Rectangle {
                        implicitWidth: 58
                        implicitHeight: 54
                        radius: 14
                        color: root.completed ? Colors.m3Surface : Colors.m3SurfaceContainerHigh

                        Text {
                            anchors.centerIn: parent
                            text: "/"
                            font.family: "Google Sans"
                            font.pixelSize: 22
                            font.bold: true
                            color: Colors.cfg.primary
                        }
                    }
                }

                // Dynamic status pill
                Rectangle {
                    Layout.alignment: Qt.AlignHCenter
                    implicitWidth: Math.min(keyCardCol.width, statusRow.implicitWidth + 28)
                    implicitHeight: 34
                    radius: 17
                    color: root.completed
                        ? Colors.m3Surface
                        : Colors.m3SurfaceContainerHigh

                    RowLayout {
                        id: statusRow

                        anchors.centerIn: parent
                        spacing: 8

                        Text {
                            text: root.completed ? "verified" : (root.timedOut ? "lock_open" : "hourglass_top")
                            font.family: "Material Symbols Rounded"
                            font.pixelSize: 16
                            color: root.completed ? Colors.cfg.primary : Colors.cfg.textSecondary
                        }

                        Text {
                            text: root.completed
                                ? I18n.tr("Nice! You opened the keyboard shortcuts guide.")
                                : (root.timedOut
                                    ? I18n.tr("You can continue now — try Super + / anytime!")
                                    : I18n.tr("Press Super + / to continue (%1s)").arg(root.remaining))
                            font.family: "Google Sans"
                            font.pixelSize: 12
                            font.bold: root.completed
                            color: root.completed ? Colors.cfg.textBright : Colors.cfg.textSecondary
                        }
                    }
                }
            }
        }

        Text {
            Layout.alignment: Qt.AlignHCenter
            Layout.maximumWidth: 540
            Layout.fillWidth: true
            horizontalAlignment: Text.AlignHCenter
            visible: !root.completed
            text: I18n.tr("Tip: After viewing the shortcuts overlay, press Esc or Super + / to close it and return here.")
            font.family: "Google Sans"
            font.pixelSize: 11
            color: Colors.cfg.textSecondary
            wrapMode: Text.WordWrap
        }

        Item {
            Layout.fillHeight: true
        }
    }
}
