import QtQuick
import QtQuick.Layouts
import qs.Asura

Rectangle {
    id: root

    property var searchTarget: null
    property string activeView: "launcher"
    property bool active: false
    property bool compact: false

    property color primary: Colors.cfg.primary
    property color textBright: Colors.cfg.textBright
    property color textColor: Colors.cfg.text

    signal requestClose()

    readonly property bool isSelectorMode: activeView === "wallpaper" || activeView === "presets"
    readonly property string defaultModeIcon: activeView === "wallpaper"
        ? "wallpaper"
        : (activeView === "presets" ? "palette" : "search")
    readonly property string defaultPlaceholder: activeView === "wallpaper"
        ? I18n.tr("Search wallpapers…")
        : (activeView === "presets" ? I18n.tr("Search themes…") : I18n.tr("Search apps…"))
    readonly property alias text: searchInput.text
    readonly property alias inputFocused: searchInput.activeFocus

    function focusInput() {
        if (root.active)
            searchInput.forceActiveFocus();
    }

    function clear() {
        searchInput.text = "";
        if (root.searchTarget && typeof root.searchTarget.clearSearch === "function")
            root.searchTarget.clearSearch();
        else if (root.searchTarget && typeof root.searchTarget.setExternalQuery === "function")
            root.searchTarget.setExternalQuery("");
    }

    implicitHeight: compact ? Math.max(24, Config.effectiveBarThickness - 6) : 45
    radius: Config.m3PillRadius(height)
    color: searchInput.activeFocus ? Qt.lighter(Colors.m3SurfaceContainerHigh, 1.06) : Colors.m3SurfaceContainerHigh

    Behavior on color {
        ColorAnimation {
            duration: 140
            easing.type: Easing.OutCubic
        }
    }

    onActiveChanged: {
        if (active) {
            searchInput.text = "";
            if (searchTarget && typeof searchTarget.setExternalQuery === "function")
                searchTarget.setExternalQuery("");
            Qt.callLater(function() {
                if (root.active)
                    searchInput.forceActiveFocus();
            });
        } else {
            searchInput.text = "";
            searchInput.focus = false;
        }
    }

    onActiveViewChanged: {
        if (!active)
            return;
        searchInput.text = "";
        if (searchTarget && typeof searchTarget.setExternalQuery === "function")
            searchTarget.setExternalQuery("");
        Qt.callLater(function() {
            if (root.active)
                searchInput.forceActiveFocus();
        });
    }

    onSearchTargetChanged: {
        if (active && searchTarget && typeof searchTarget.setExternalQuery === "function")
            searchTarget.setExternalQuery(searchInput.text);
    }

    MouseArea {
        anchors.fill: parent
        onClicked: searchInput.forceActiveFocus()
    }

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: root.compact ? 12 : 14
        anchors.rightMargin: root.compact ? 8 : 10
        spacing: 8

        Text {
            text: (root.searchTarget && root.searchTarget.activeModeIcon)
                ? root.searchTarget.activeModeIcon
                : root.defaultModeIcon
            font.family: "Material Symbols Rounded"
            font.pixelSize: root.compact ? Math.max(14, Math.round(root.height * 0.54)) : 16
            color: root.primary
            opacity: searchInput.activeFocus ? 0.92 : 0.60
            Layout.alignment: Qt.AlignVCenter

            Behavior on opacity {
                NumberAnimation { duration: 140; easing.type: Easing.OutCubic }
            }
        }

        Item {
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true

            Text {
                anchors.fill: parent
                text: (root.searchTarget && root.searchTarget.placeholderText)
                    ? root.searchTarget.placeholderText
                    : root.defaultPlaceholder
                color: root.primary
                opacity: searchInput.text.length === 0 ? 0.45 : 0.0
                font.family: "GeistMono Nerd Font Propo"
                font.pixelSize: root.compact ? Math.max(12, Math.round(root.height * 0.44)) : 14
                verticalAlignment: Text.AlignVCenter
                visible: opacity > 0.001
            }

            TextInput {
                id: searchInput
                anchors.fill: parent
                color: root.textBright
                selectionColor: Qt.alpha(root.primary, 0.35)
                selectedTextColor: root.textBright
                font.family: "Google Sans"
                font.pixelSize: root.compact ? Math.max(12, Math.round(root.height * 0.44)) : 15
                verticalAlignment: TextInput.AlignVCenter
                clip: true

                onTextChanged: {
                    if (root.active && root.searchTarget && typeof root.searchTarget.setExternalQuery === "function")
                        root.searchTarget.setExternalQuery(text);
                }

                Keys.onPressed: function(event) {
                    if (root.searchTarget && typeof root.searchTarget.handleKeyEvent === "function") {
                        root.searchTarget.handleKeyEvent(event);
                        if (!root.isSelectorMode && event.key === Qt.Key_A && (event.modifiers & Qt.ControlModifier))
                            searchInput.text = "";
                    } else if (event.key === Qt.Key_Escape) {
                        root.requestClose();
                        event.accepted = true;
                    }
                }
            }
        }

        Rectangle {
            readonly property real btnSize: root.compact ? Math.max(20, root.height - 6) : 28
            Layout.preferredWidth: btnSize
            Layout.preferredHeight: btnSize
            radius: Config.m3PillRadius(width)
            visible: searchInput.text.length > 0
            color: clearMa.containsMouse ? Qt.alpha(root.primary, 0.16) : "transparent"

            Text {
                anchors.centerIn: parent
                text: "close"
                font.family: "Material Symbols Rounded"
                font.pixelSize: root.compact ? 13 : 15
                color: root.primary
            }

            MouseArea {
                id: clearMa
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                    root.clear();
                    searchInput.forceActiveFocus();
                }
            }
        }

        Rectangle {
            readonly property real btnSize: root.compact ? Math.max(20, root.height - 6) : 28
            Layout.preferredWidth: btnSize
            Layout.preferredHeight: btnSize
            radius: Config.m3PillRadius(width)
            visible: !root.isSelectorMode
            readonly property bool isGrid: Boolean(root.searchTarget && root.searchTarget.gridMode)
            color: (gridMa.containsMouse || isGrid) ? Colors.m3SecondaryContainer : "transparent"

            Text {
                anchors.centerIn: parent
                text: "apps"
                font.family: "Material Symbols Rounded"
                font.pixelSize: root.compact ? 14 : 16
                color: (gridMa.containsMouse || parent.isGrid) ? Colors.m3OnSecondaryContainer : Qt.alpha(root.textColor, 0.65)
            }

            MouseArea {
                id: gridMa
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                    if (root.searchTarget && typeof root.searchTarget.toggleGridMode === "function") {
                        root.searchTarget.toggleGridMode();
                        if (root.searchTarget.gridMode)
                            searchInput.text = "";
                    }
                    searchInput.forceActiveFocus();
                }
            }
        }

        Rectangle {
            readonly property real btnSize: root.compact ? Math.max(20, root.height - 6) : 28
            Layout.preferredWidth: btnSize
            Layout.preferredHeight: btnSize
            radius: Config.m3PillRadius(width)
            visible: root.isSelectorMode
            readonly property bool isFavFilter: Boolean(root.searchTarget && root.searchTarget.showOnlyFavorites)
            color: (favMa.containsMouse || isFavFilter) ? Colors.m3SecondaryContainer : "transparent"

            Text {
                anchors.centerIn: parent
                text: "favorite"
                font.family: "Material Symbols Rounded"
                font.pixelSize: root.compact ? 14 : 16
                color: (favMa.containsMouse || parent.isFavFilter) ? Colors.m3OnSecondaryContainer : Qt.alpha(root.textColor, 0.65)
            }

            MouseArea {
                id: favMa
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                    if (root.searchTarget && typeof root.searchTarget.toggleFavoritesFilter === "function")
                        root.searchTarget.toggleFavoritesFilter();
                    searchInput.forceActiveFocus();
                }
            }
        }
    }
}
