import "../Components"
import QtQuick
import QtQuick.Layouts
import qs.Asura

ColumnLayout {
    id: tabRoot

    required property var settingsRoot
    readonly property var root: settingsRoot

    Layout.fillWidth: true
    Layout.rightMargin: 10
    spacing: 18

    SettingSectionHeader {
        icon: "translate"
        title: I18n.tr("Language")
        description: I18n.tr("Choose the display language for menus, settings, bar, and launcher")
    }

    Rectangle {
        Layout.fillWidth: true
        implicitHeight: langListCol.implicitHeight + 16
        radius: Config.m3CardRadius
        color: root.surface

        ColumnLayout {
            id: langListCol

            anchors {
                left: parent.left
                right: parent.right
                top: parent.top
                margins: 8
            }
            spacing: 4

            Repeater {
                model: I18n.availableLanguages

                delegate: Rectangle {
                    id: langRow

                    required property var modelData
                    readonly property bool isSelected: I18n.language === modelData.code

                    Layout.fillWidth: true
                    implicitHeight: 54
                    radius: Config.m3ItemRadius
                    color: isSelected
                        ? Colors.m3SecondaryContainer
                        : (rowMa.containsMouse ? Colors.m3SurfaceContainerHigh : "transparent")

                    Behavior on color { ColorAnimation { duration: 140 } }

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 14
                        anchors.rightMargin: 14
                        spacing: 12

                        Rectangle {
                            Layout.preferredWidth: 34
                            Layout.preferredHeight: 34
                            Layout.alignment: Qt.AlignVCenter
                            radius: Config.m3PillRadius(34)
                            color: langRow.isSelected
                                ? Colors.cfg.primary
                                : Qt.alpha(Colors.m3SurfaceContainerHigh, Math.max(0.7, Config.effectiveGeneralOpacity))

                            Text {
                                anchors.centerIn: parent
                                text: langRow.isSelected ? "check" : "translate"
                                font.family: "Material Symbols Rounded"
                                font.pixelSize: 18
                                color: langRow.isSelected ? Colors.cfg.on_primary : Colors.cfg.textSecondary
                            }
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            Layout.alignment: Qt.AlignVCenter
                            spacing: 2

                            Text {
                                Layout.fillWidth: true
                                text: langRow.modelData.nativeName
                                horizontalAlignment: Text.AlignLeft
                                font.family: "Google Sans"
                                font.pixelSize: 13
                                font.weight: langRow.isSelected ? Font.Bold : Font.Medium
                                color: langRow.isSelected ? Colors.m3OnSecondaryContainer : Colors.cfg.textBright
                                elide: Text.ElideRight
                            }

                            Text {
                                Layout.fillWidth: true
                                text: langRow.modelData.code === "en"
                                    ? I18n.tr("Default")
                                    : (langRow.modelData.englishName + " • " + langRow.modelData.code)
                                horizontalAlignment: Text.AlignLeft
                                font.family: "Google Sans"
                                font.pixelSize: 11
                                color: langRow.isSelected
                                    ? Qt.alpha(Colors.m3OnSecondaryContainer, 0.78)
                                    : Colors.cfg.textSecondary
                                elide: Text.ElideRight
                            }
                        }

                        Rectangle {
                            visible: langRow.isSelected
                            Layout.preferredWidth: activeText.implicitWidth + 16
                            Layout.preferredHeight: 22
                            Layout.alignment: Qt.AlignVCenter
                            radius: 11
                            color: Qt.alpha(Colors.cfg.primary, 0.18)

                            Text {
                                id: activeText
                                anchors.centerIn: parent
                                text: I18n.tr("Active")
                                font.family: "Google Sans"
                                font.pixelSize: 10
                                font.bold: true
                                color: Colors.cfg.primary
                            }
                        }
                    }

                    MouseArea {
                        id: rowMa

                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: I18n.setLanguage(langRow.modelData.code)
                    }
                }
            }
        }
    }
}
