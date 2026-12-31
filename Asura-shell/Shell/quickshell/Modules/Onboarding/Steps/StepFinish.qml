import QtQuick
import QtQuick.Effects
import QtQuick.Layouts
import Quickshell
import qs.Animations
import qs.Asura
import qs.Services

Item {
    id: root

    property bool isActive: false

    readonly property string logoPath: {
        if (typeof Quickshell !== "undefined" && typeof Quickshell.shellPath === "function") {
            var p = Quickshell.shellPath("Assets/ASURA-LOGO.svg");
            if (p)
                return p.toString();
        }
        return Qt.resolvedUrl("../../../Assets/ASURA-LOGO.svg").toString();
    }

    readonly property string layoutLabel: {
        var l = String(WindowService.layoutMode || WindowModeService.currentLayout || "dwindle").toLowerCase();
        if (l === "scrolling")
            return I18n.tr("Sliding Strip");
        if (l === "master")
            return I18n.tr("Focus + Side Stack");
        return I18n.tr("Smart Grid");
    }

    readonly property string barPosLabel: {
        if (Config.barPosition === "bottom")
            return I18n.tr("Bottom");
        if (Config.barPosition === "left" || Config.barPosition === "right")
            return I18n.tr("Side");
        return I18n.tr("Top");
    }

    component SummaryPill: Rectangle {
        id: pillRoot

        property string icon: ""
        property string label: ""
        property string value: ""

        Layout.fillWidth: true
        implicitHeight: 58
        radius: 16
        color: Colors.m3SurfaceContainer

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 14
            anchors.rightMargin: 14
            spacing: 12

            Rectangle {
                width: 36
                height: 36
                radius: 18
                color: Colors.m3IconContainer

                Text {
                    anchors.centerIn: parent
                    text: pillRoot.icon
                    font.family: "Material Symbols Rounded"
                    font.pixelSize: 18
                    color: Colors.cfg.primary
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                Layout.alignment: Qt.AlignVCenter
                spacing: 1

                Text {
                    text: pillRoot.label
                    font.family: "Google Sans"
                    font.pixelSize: 11
                    color: Colors.cfg.textSecondary
                }

                Text {
                    text: pillRoot.value
                    font.family: "Google Sans"
                    font.pixelSize: 13
                    font.bold: true
                    color: Colors.cfg.textBright
                    Layout.fillWidth: true
                    elide: Text.ElideRight
                }
            }
        }
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: 18

        Item {
            Layout.fillHeight: true
            Layout.maximumHeight: 10
        }

        // Celebratory Asura Logo badge (pure tonal elevation, no outer border)
        Item {
            Layout.alignment: Qt.AlignHCenter
            implicitWidth: 104
            implicitHeight: 104

            Rectangle {
                anchors.centerIn: parent
                width: 104
                height: 104
                radius: 52
                color: Colors.m3SurfaceContainer
            }

            Rectangle {
                anchors.centerIn: parent
                width: 82
                height: 82
                radius: 41
                color: Colors.m3IconContainer
            }

            Image {
                id: finishLogo

                anchors.centerIn: parent
                height: 52
                width: Math.round(height * (710 / 790))
                source: root.logoPath
                sourceSize.width: 256
                sourceSize.height: 256
                fillMode: Image.PreserveAspectFit
                smooth: true
                mipmap: true
                visible: status === Image.Ready
                layer.enabled: visible
                layer.textureSize: Qt.size(256, 256)
                layer.smooth: true

                layer.effect: MultiEffect {
                    colorization: 1.0
                    colorizationColor: Colors.cfg.primary
                }
            }

            Rectangle {
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                width: 28
                height: 28
                radius: 14
                color: Colors.cfg.success

                Text {
                    anchors.centerIn: parent
                    text: "check"
                    font.family: "Material Symbols Rounded"
                    font.pixelSize: 16
                    color: Colors.cfg.on_primary
                }
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            Layout.alignment: Qt.AlignHCenter
            spacing: 6

            Text {
                Layout.alignment: Qt.AlignHCenter
                text: I18n.tr("You're all set!")
                font.family: "Google Sans"
                font.pixelSize: 28
                font.bold: true
                color: Colors.cfg.textBright
            }

            Text {
                Layout.alignment: Qt.AlignHCenter
                Layout.maximumWidth: 560
                text: I18n.tr("Your workspace is ready to go. You can revisit this guide anytime in Settings → About.")
                font.family: "Google Sans"
                font.pixelSize: 14
                color: Colors.cfg.textSecondary
                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.WordWrap
            }
        }

        // Compact 2-column summary of configured choices
        GridLayout {
            Layout.alignment: Qt.AlignHCenter
            Layout.fillWidth: true
            Layout.maximumWidth: 680
            columns: 2
            columnSpacing: 10
            rowSpacing: 10

            SummaryPill {
                icon: "translate"
                label: I18n.tr("Language")
                value: I18n.currentLanguageMeta ? I18n.currentLanguageMeta.nativeName : "English"
            }

            SummaryPill {
                icon: "keyboard"
                label: I18n.tr("Keyboard")
                value: KeyboardService.getDisplayName(KeyboardService.primaryLayout)
            }

            SummaryPill {
                icon: "schedule"
                label: I18n.tr("Time zone & clock")
                value: (OnboardingService.currentTimezone || "UTC") + " · " + ((Config.cfg && Config.cfg.clock24h) ? "24h" : "12h")
            }

            SummaryPill {
                icon: "palette"
                label: I18n.tr("Appearance")
                value: ((Config.cfg && Config.cfg.isDarkMode) ? I18n.tr("Dark") : I18n.tr("Light")) + " · " + root.barPosLabel
            }

            SummaryPill {
                Layout.columnSpan: 2
                icon: "dashboard"
                label: I18n.tr("Window organization")
                value: root.layoutLabel
            }
        }

        // M3 TonalButton to explore full Settings
        Rectangle {
            Layout.alignment: Qt.AlignHCenter
            implicitWidth: openSetRow.implicitWidth + 30
            implicitHeight: 40
            radius: 20
            color: openSetMouse.containsMouse ? Qt.lighter(Colors.m3SecondaryContainer, 1.06) : Colors.m3SecondaryContainer

            Behavior on color { ColorAnimation { duration: Motion.dur(140) } }

            RowLayout {
                id: openSetRow

                anchors.centerIn: parent
                spacing: 8

                Text {
                    text: "settings"
                    font.family: "Material Symbols Rounded"
                    font.pixelSize: 16
                    color: Colors.m3OnSecondaryContainer
                }

                Text {
                    text: I18n.tr("Explore full Settings")
                    font.family: "Google Sans"
                    font.pixelSize: 12
                    font.bold: true
                    color: Colors.m3OnSecondaryContainer
                }
            }

            MouseArea {
                id: openSetMouse

                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                    OnboardingService.close(true);
                    MenuService.openSettingsTab("appearance");
                }
            }
        }

        Item {
            Layout.fillHeight: true
        }
    }
}
