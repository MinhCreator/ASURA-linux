import QtQuick
import QtQuick.Layouts
import qs.Animations
import qs.Asura
import qs.Services

Item {
    id: root

    property bool isActive: false

    readonly property bool isDark: Config.cfg ? Boolean(Config.cfg.isDarkMode) : true
    readonly property bool autoColors: Config.cfg ? Boolean(Config.cfg.colorsAutoGenerate) : true
    readonly property string barPos: Config.barPosition

    function applyDarkMode(dark) {
        if (!Config.cfg || Config.cfg.isDarkMode === dark)
            return;
        Config.cfg.isDarkMode = dark;
        Config.save();
        if (Config.cfg.colorsAutoGenerate && Config.cfg.wallpaper)
            Colors.generateDynamicColors(Config.cfg.wallpaper, dark, Config.cfg.scheme || "fidelity");
        else if (Config.cfg.wallpaper)
            Colors.suggestPaletteFromWallpaper(Config.cfg.wallpaper, dark);
    }

    function applyWallpaperFile(filename) {
        if (!Config.cfg)
            return;
        var full = OnboardingService.wallpaperFullPath(filename);
        Config.cfg.wallpaper = full;
        Config.save();
        Config.applyWallpaper();
        if (Config.cfg.colorsAutoGenerate)
            Colors.generateDynamicColors(full, Config.cfg.isDarkMode, Config.cfg.scheme || "fidelity");
    }

    function isWallpaperSelected(filename) {
        var cur = String(Config.wallpaperCleanPath || "");
        return cur.endsWith("/" + filename) || cur === filename;
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: 14

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 4

            Text {
                text: I18n.tr("Make it yours")
                font.family: "Google Sans"
                font.pixelSize: 22
                font.bold: true
                color: Colors.cfg.textBright
            }

            Text {
                Layout.fillWidth: true
                text: I18n.tr("Pick your preferred look — Asura adapts colors automatically and you can customize everything further anytime.")
                font.family: "Google Sans"
                font.pixelSize: 13
                color: Colors.cfg.textSecondary
                wrapMode: Text.WordWrap
            }
        }

        // Row 1: Theme Tone + Bar Position (pure M3 tonal containers, zero outer outlines)
        RowLayout {
            Layout.fillWidth: true
            spacing: 14

            // Theme Tone Card
            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: 136
                radius: 20
                color: Colors.m3SurfaceContainerLow

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 14
                    spacing: 10

                    Text {
                        text: I18n.tr("Theme tone")
                        font.family: "Google Sans"
                        font.pixelSize: 13
                        font.bold: true
                        color: Colors.cfg.textBright
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        spacing: 10

                        // Dark card
                        Rectangle {
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            radius: 16
                            color: root.isDark ? Colors.m3SecondaryContainer : "#1A1D26"

                            Behavior on color {
                                ColorAnimation { duration: Motion.dur(140) }
                            }

                            Rectangle {
                                visible: root.isDark
                                anchors.top: parent.top
                                anchors.right: parent.right
                                anchors.margins: 8
                                width: 20
                                height: 20
                                radius: 10
                                color: Colors.cfg.primary

                                Text {
                                    anchors.centerIn: parent
                                    text: "check"
                                    font.family: "Material Symbols Rounded"
                                    font.pixelSize: 13
                                    color: Colors.cfg.on_primary
                                }
                            }

                            ColumnLayout {
                                anchors.centerIn: parent
                                spacing: 4

                                Text {
                                    Layout.alignment: Qt.AlignHCenter
                                    text: "dark_mode"
                                    font.family: "Material Symbols Rounded"
                                    font.pixelSize: 22
                                    color: root.isDark ? Colors.m3OnSecondaryContainer : "#C8CDD8"
                                }

                                Text {
                                    Layout.alignment: Qt.AlignHCenter
                                    text: I18n.tr("Dark")
                                    font.family: "Google Sans"
                                    font.pixelSize: 12
                                    font.bold: true
                                    color: root.isDark ? Colors.m3OnSecondaryContainer : "#E8ECF5"
                                }
                            }

                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: root.applyDarkMode(true)
                            }
                        }

                        // Softened Light card (muted, comfortable tone instead of harsh white glare)
                        Rectangle {
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            radius: 16
                            color: !root.isDark ? Colors.m3SecondaryContainer : "#CFD5E2"

                            Behavior on color {
                                ColorAnimation { duration: Motion.dur(140) }
                            }

                            Rectangle {
                                visible: !root.isDark
                                anchors.top: parent.top
                                anchors.right: parent.right
                                anchors.margins: 8
                                width: 20
                                height: 20
                                radius: 10
                                color: Colors.cfg.primary

                                Text {
                                    anchors.centerIn: parent
                                    text: "check"
                                    font.family: "Material Symbols Rounded"
                                    font.pixelSize: 13
                                    color: Colors.cfg.on_primary
                                }
                            }

                            ColumnLayout {
                                anchors.centerIn: parent
                                spacing: 4

                                Text {
                                    Layout.alignment: Qt.AlignHCenter
                                    text: "light_mode"
                                    font.family: "Material Symbols Rounded"
                                    font.pixelSize: 22
                                    color: !root.isDark ? Colors.m3OnSecondaryContainer : "#373E4F"
                                }

                                Text {
                                    Layout.alignment: Qt.AlignHCenter
                                    text: I18n.tr("Light")
                                    font.family: "Google Sans"
                                    font.pixelSize: 12
                                    font.bold: true
                                    color: !root.isDark ? Colors.m3OnSecondaryContainer : "#222735"
                                }
                            }

                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: root.applyDarkMode(false)
                            }
                        }
                    }
                }
            }

            // Bar Position Card
            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: 136
                radius: 20
                color: Colors.m3SurfaceContainerLow

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 14
                    spacing: 10

                    Text {
                        text: I18n.tr("Bar position")
                        font.family: "Google Sans"
                        font.pixelSize: 13
                        font.bold: true
                        color: Colors.cfg.textBright
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        spacing: 8

                        Repeater {
                            model: [
                                { "pos": "top", "label": I18n.tr("Top") },
                                { "pos": "bottom", "label": I18n.tr("Bottom") },
                                { "pos": "left", "label": I18n.tr("Side") }
                            ]

                            delegate: Rectangle {
                                id: posCard

                                required property var modelData
                                readonly property bool isSelected: (modelData.pos === "left")
                                    ? (root.barPos === "left" || root.barPos === "right")
                                    : (root.barPos === modelData.pos)

                                Layout.fillWidth: true
                                Layout.fillHeight: true
                                radius: 16
                                color: isSelected
                                    ? Colors.m3SecondaryContainer
                                    : (posMouse.containsMouse ? Colors.m3SurfaceContainerHigh : Colors.m3SurfaceContainer)

                                Behavior on color {
                                    ColorAnimation { duration: Motion.dur(140) }
                                }

                                ColumnLayout {
                                    anchors.centerIn: parent
                                    spacing: 6

                                    // Mini screen diagram (tonal recessed canvas)
                                    Rectangle {
                                        Layout.alignment: Qt.AlignHCenter
                                        width: 52
                                        height: 34
                                        radius: 7
                                        color: Colors.m3SurfaceContainerLowest

                                        Rectangle {
                                            radius: 2
                                            color: posCard.isSelected ? Colors.cfg.primary : Colors.cfg.textSecondary
                                            x: 3
                                            y: posCard.modelData.pos === "bottom" ? (parent.height - 8) : 3
                                            width: posCard.modelData.pos === "left" ? 6 : (parent.width - 6)
                                            height: posCard.modelData.pos === "left" ? (parent.height - 6) : 5
                                        }
                                    }

                                    Text {
                                        Layout.alignment: Qt.AlignHCenter
                                        text: posCard.modelData.label
                                        font.family: "Google Sans"
                                        font.pixelSize: 11
                                        font.bold: posCard.isSelected
                                        color: posCard.isSelected ? Colors.m3OnSecondaryContainer : Colors.cfg.textBright
                                    }
                                }

                                MouseArea {
                                    id: posMouse

                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: {
                                        if (Config.cfg) {
                                            Config.cfg.barPosition = posCard.modelData.pos;
                                            Config.save();
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }

        // Row 2: Wallpaper gallery + Adaptive Colors tonal chip
        Rectangle {
            Layout.fillWidth: true
            Layout.fillHeight: true
            radius: 20
            color: Colors.m3SurfaceContainerLow

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 14
                spacing: 10

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 10

                    Text {
                        text: I18n.tr("Wallpaper & dynamic colors")
                        font.family: "Google Sans"
                        font.pixelSize: 13
                        font.bold: true
                        color: Colors.cfg.textBright
                        Layout.fillWidth: true
                    }

                    // M3 FilterChip for adaptive colors (pure tonal, no outline)
                    Rectangle {
                        implicitWidth: autoRow.implicitWidth + 22
                        implicitHeight: 32
                        radius: 16
                        color: root.autoColors
                            ? Colors.m3SecondaryContainer
                            : (autoMouse.containsMouse ? Colors.m3SurfaceContainerHigh : Colors.m3SurfaceContainer)

                        Behavior on color {
                            ColorAnimation { duration: Motion.dur(140) }
                        }

                        RowLayout {
                            id: autoRow

                            anchors.centerIn: parent
                            spacing: 6

                            Text {
                                text: root.autoColors ? "check" : "palette"
                                font.family: "Material Symbols Rounded"
                                font.pixelSize: 15
                                color: root.autoColors ? Colors.m3OnSecondaryContainer : Colors.cfg.textSecondary
                            }

                            Text {
                                text: I18n.tr("Match colors to wallpaper")
                                font.family: "Google Sans"
                                font.pixelSize: 11
                                font.bold: true
                                color: root.autoColors ? Colors.m3OnSecondaryContainer : Colors.cfg.textSecondary
                            }
                        }

                        MouseArea {
                            id: autoMouse

                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                if (!Config.cfg)
                                    return;
                                var next = !Config.cfg.colorsAutoGenerate;
                                Config.cfg.colorsAutoGenerate = next;
                                Config.save();
                                if (next && Config.cfg.wallpaper)
                                    Colors.generateDynamicColors(Config.cfg.wallpaper, Config.cfg.isDarkMode, Config.cfg.scheme || "fidelity");
                            }
                        }
                    }
                }

                // 6-card borderless wallpaper gallery with smooth bottom scrim for label readability
                GridLayout {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    columns: 3
                    columnSpacing: 10
                    rowSpacing: 10

                    Repeater {
                        model: OnboardingService.bundledWallpapers

                        delegate: Rectangle {
                            id: wpCard

                            required property var modelData
                            readonly property bool isSelected: root.isWallpaperSelected(modelData.file)

                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            radius: 16
                            color: Colors.m3SurfaceContainerLowest
                            clip: true

                            Image {
                                anchors.fill: parent
                                source: "file://" + OnboardingService.wallpaperFullPath(wpCard.modelData.file)
                                fillMode: Image.PreserveAspectCrop
                                asynchronous: true
                                sourceSize.width: 360
                                sourceSize.height: 200
                            }

                            // Soft selection tint overlay instead of heavy outer border
                            Rectangle {
                                anchors.fill: parent
                                color: Qt.alpha(Colors.cfg.primary, wpCard.isSelected ? 0.14 : (wpMouse.containsMouse ? 0.08 : 0.0))

                                Behavior on color {
                                    ColorAnimation { duration: Motion.dur(140) }
                                }
                            }

                            // Smooth multi-stop bottom scrim so wallpaper labels are always crisp and readable
                            Rectangle {
                                anchors.left: parent.left
                                anchors.right: parent.right
                                anchors.bottom: parent.bottom
                                height: 46
                                gradient: Gradient {
                                    GradientStop { position: 0.0; color: "transparent" }
                                    GradientStop { position: 0.45; color: Qt.rgba(0, 0, 0, 0.36) }
                                    GradientStop { position: 1.0; color: Qt.rgba(0, 0, 0, 0.78) }
                                }
                            }

                            Text {
                                anchors.left: parent.left
                                anchors.leftMargin: 12
                                anchors.bottom: parent.bottom
                                anchors.bottomMargin: 8
                                text: wpCard.modelData.label
                                font.family: "Google Sans"
                                font.pixelSize: 12
                                font.bold: true
                                color: "#FFFFFF"
                            }

                            // Filled M3 check badge
                            Rectangle {
                                visible: wpCard.isSelected
                                anchors.top: parent.top
                                anchors.right: parent.right
                                anchors.margins: 8
                                width: 24
                                height: 24
                                radius: 12
                                color: Colors.cfg.primary

                                Text {
                                    anchors.centerIn: parent
                                    text: "check"
                                    font.family: "Material Symbols Rounded"
                                    font.pixelSize: 15
                                    color: Colors.cfg.on_primary
                                }
                            }

                            MouseArea {
                                id: wpMouse

                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: root.applyWallpaperFile(wpCard.modelData.file)
                            }
                        }
                    }
                }
            }
        }
    }
}
