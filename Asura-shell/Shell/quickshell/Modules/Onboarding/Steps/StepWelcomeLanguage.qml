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

    // Group languages into balanced rows of 3 so the final row centers cleanly
    readonly property var languageRows: {
        var list = I18n.availableLanguages || [];
        var rows = [];
        for (var i = 0; i < list.length; i += 3) {
            rows.push(list.slice(i, i + 3));
        }
        return rows;
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: 22

        Item {
            Layout.fillHeight: true
            Layout.maximumHeight: 16
        }

        // Centered Asura hero logo with pure tonal M3 container (zero borders)
        Item {
            Layout.alignment: Qt.AlignHCenter
            implicitWidth: 112
            implicitHeight: 112

            Rectangle {
                anchors.centerIn: parent
                width: 112
                height: 112
                radius: 56
                color: Colors.m3SurfaceContainer
            }

            Rectangle {
                anchors.centerIn: parent
                width: 88
                height: 88
                radius: 44
                color: Colors.m3IconContainer
            }

            Image {
                id: asuraLogo

                anchors.centerIn: parent
                height: 58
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
        }

        // Welcome headline & friendly message
        ColumnLayout {
            Layout.fillWidth: true
            Layout.alignment: Qt.AlignHCenter
            spacing: 6

            Text {
                Layout.alignment: Qt.AlignHCenter
                text: I18n.tr("Welcome to Asura")
                font.family: "Google Sans"
                font.pixelSize: 28
                font.bold: true
                color: Colors.cfg.textBright
                horizontalAlignment: Text.AlignHCenter
            }

            Text {
                Layout.alignment: Qt.AlignHCenter
                Layout.maximumWidth: 560
                text: I18n.tr("Let's set up the essentials in a couple of minutes and show you how easy it is to move around. Start by choosing your language.")
                font.family: "Google Sans"
                font.pixelSize: 14
                color: Colors.cfg.textSecondary
                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.WordWrap
            }
        }

        // Balanced language selector rows (last row centered, pure M3 tonal fill, zero thick borders)
        ColumnLayout {
            Layout.alignment: Qt.AlignHCenter
            spacing: 10

            Repeater {
                model: root.languageRows

                delegate: Row {
                    required property var modelData

                    Layout.alignment: Qt.AlignHCenter
                    spacing: 10

                    Repeater {
                        model: modelData

                        delegate: Rectangle {
                            id: langCard

                            required property var modelData
                            readonly property bool isSelected: I18n.language === modelData.code

                            width: 214
                            height: 58
                            radius: 16
                            color: isSelected
                                ? Colors.m3SecondaryContainer
                                : (langMouse.containsMouse ? Colors.m3SurfaceContainerHigh : Colors.m3SurfaceContainer)

                            Behavior on color {
                                ColorAnimation {
                                    duration: Motion.dur(140)
                                }
                            }

                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: 16
                                anchors.rightMargin: 14
                                spacing: 10

                                ColumnLayout {
                                    Layout.fillWidth: true
                                    Layout.alignment: Qt.AlignVCenter
                                    spacing: 1

                                    Text {
                                        text: langCard.modelData.nativeName
                                        font.family: "Google Sans"
                                        font.pixelSize: 14
                                        font.bold: true
                                        color: langCard.isSelected ? Colors.m3OnSecondaryContainer : Colors.cfg.textBright
                                        Layout.fillWidth: true
                                        elide: Text.ElideRight
                                    }

                                    Text {
                                        text: langCard.modelData.englishName
                                        font.family: "Google Sans"
                                        font.pixelSize: 11
                                        color: langCard.isSelected
                                            ? Qt.alpha(Colors.m3OnSecondaryContainer, 0.78)
                                            : Colors.cfg.textSecondary
                                        Layout.fillWidth: true
                                        elide: Text.ElideRight
                                    }
                                }

                                Rectangle {
                                    visible: langCard.isSelected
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

                            MouseArea {
                                id: langMouse

                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: I18n.setLanguage(langCard.modelData.code)
                            }
                        }
                    }
                }
            }
        }

        Item {
            Layout.fillHeight: true
        }
    }
}
