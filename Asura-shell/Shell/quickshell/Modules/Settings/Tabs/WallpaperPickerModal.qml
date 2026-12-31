import Qt.labs.folderlistmodel
import Qt5Compat.GraphicalEffects
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import qs.Asura
import qs.Services
import "../Components"

Item {
    id: wallpaperPickerModalRoot

    required property var settingsRoot
    readonly property var root: settingsRoot

    property string searchQuery: ""
    property string currentSubPath: ""
    property int totalEntriesCount: 0
    property int shownEntriesCount: 0

    readonly property string rootFolderPath: {
        var home = String(Quickshell.env("HOME") || "");
        var cfg = (Config.cfg && Config.cfg.wallpaperFolder) ? String(Config.cfg.wallpaperFolder).trim() : "/Pictures/Wallpapers";
        var full = "";
        if (cfg.indexOf("~/") === 0)
            full = home + cfg.substring(1);
        else if (home.length > 0 && cfg.indexOf(home) === 0)
            full = cfg;
        else if (cfg.indexOf("/") === 0)
            full = home + cfg;
        else
            full = home + "/" + cfg;
        while (full.length > 1 && full.charAt(full.length - 1) === "/")
            full = full.substring(0, full.length - 1);
        return full;
    }

    readonly property bool isInSubfolder: currentSubPath.length > 0
    readonly property string currentFolderPath: isInSubfolder ? (rootFolderPath + "/" + currentSubPath) : rootFolderPath
    readonly property string currentFolderUrl: "file://" + currentFolderPath
    readonly property var breadcrumbSegments: isInSubfolder ? currentSubPath.split("/") : []
    readonly property string parentFolderLabel: {
        if (!isInSubfolder)
            return "";
        var segs = breadcrumbSegments;
        if (segs.length <= 1)
            return I18n.tr("Wallpapers");
        return segs[segs.length - 2];
    }

    function cleanWallpaperName(rawName) {
        if (!rawName)
            return "";
        return String(rawName).replace(/\.[^/.]+$/, "").replace(/[_-]+/g, " ").trim();
    }

    function enterFolder(folderName) {
        if (!folderName)
            return;
        currentSubPath = isInSubfolder ? (currentSubPath + "/" + folderName) : folderName;
        searchQuery = "";
        if (wpSearchInput)
            wpSearchInput.text = "";
        if (wpGridView)
            wpGridView.contentY = 0;
    }

    function goBack() {
        if (!isInSubfolder)
            return;
        var lastSlash = currentSubPath.lastIndexOf("/");
        currentSubPath = lastSlash >= 0 ? currentSubPath.substring(0, lastSlash) : "";
        searchQuery = "";
        if (wpSearchInput)
            wpSearchInput.text = "";
        if (wpGridView)
            wpGridView.contentY = 0;
    }

    function navigateToSubPath(subPath) {
        var target = String(subPath || "");
        if (target === currentSubPath)
            return;
        currentSubPath = target;
        searchQuery = "";
        if (wpSearchInput)
            wpSearchInput.text = "";
        if (wpGridView)
            wpGridView.contentY = 0;
    }

    function refreshCurrentFolder() {
        var current = rawFolderModel.folder;
        rawFolderModel.folder = "";
        rawFolderModel.folder = current;
        if (root && typeof root.refreshWallpapers === "function")
            root.refreshWallpapers();
    }

    function rebuildModel() {
        var q = (wallpaperPickerModalRoot.searchQuery || "").trim().toLowerCase();
        itemsModel.clear();

        if (wallpaperPickerModalRoot.isInSubfolder) {
            itemsModel.append({
                "entryType": "back",
                "name": I18n.tr("Back"),
                "path": ""
            });
        }

        var total = 0;
        var folders = [];
        var wallpapers = [];
        for (var i = 0; i < rawFolderModel.count; i++) {
            var isDir = rawFolderModel.get(i, "fileIsDir");
            var fName = String(rawFolderModel.get(i, "fileName") || "");
            var fPath = String(rawFolderModel.get(i, "filePath") || "");

            if (!fName || fName === "." || fName === "..")
                continue;

            total++;
            if (q !== "" && fName.toLowerCase().indexOf(q) === -1)
                continue;

            if (isDir) {
                folders.push({
                    "entryType": "folder",
                    "name": fName,
                    "path": fPath
                });
            } else {
                wallpapers.push({
                    "entryType": "wallpaper",
                    "name": fName,
                    "path": fPath
                });
            }
        }

        for (var f = 0; f < folders.length; f++)
            itemsModel.append(folders[f]);
        for (var w = 0; w < wallpapers.length; w++)
            itemsModel.append(wallpapers[w]);

        wallpaperPickerModalRoot.totalEntriesCount = total;
        wallpaperPickerModalRoot.shownEntriesCount = folders.length + wallpapers.length;
    }

    anchors.fill: parent
    visible: opacity > 0
    z: 99992
    opacity: root.showWallpaperPickerModal ? 1 : 0

    onSearchQueryChanged: rebuildModel()

    onVisibleChanged: {
        if (!visible) {
            wallpaperPickerModalRoot.searchQuery = "";
            wallpaperPickerModalRoot.currentSubPath = "";
            if (wpSearchInput)
                wpSearchInput.text = "";
        } else {
            Qt.callLater(rebuildModel);
        }
    }

    Behavior on opacity {
        NumberAnimation { duration: 150; easing.type: Easing.OutCubic }
    }

    FolderListModel {
        id: rawFolderModel

        folder: wallpaperPickerModalRoot.currentFolderUrl
        showDirs: true
        showFiles: true
        showDotAndDotDot: false
        showHidden: false
        showDirsFirst: true
        sortField: FolderListModel.Name
        caseSensitive: false
        nameFilters: ["*.png", "*.jpg", "*.jpeg", "*.webp", "*.svg", "*.bmp"]

        onStatusChanged: {
            if (status === FolderListModel.Ready)
                Qt.callLater(wallpaperPickerModalRoot.rebuildModel);
        }
        onCountChanged: {
            if (status === FolderListModel.Ready)
                Qt.callLater(wallpaperPickerModalRoot.rebuildModel);
        }
    }

    ListModel {
        id: itemsModel
    }

    Rectangle {
        anchors.fill: parent
        color: Qt.rgba(0, 0, 0, 0.65)

        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: root.closeWallpaperPicker()
        }
    }

    Rectangle {
        id: modalCard

        readonly property int modalRadius: Math.min(36, Math.round(Config.effectiveGeneralRadius * 1.2))

        anchors.centerIn: parent
        width: Math.min(920, parent.width - 48)
        height: Math.min(parent.height - 56, 680)
        radius: modalRadius
        color: Colors.m3Surface
        clip: true

        MouseArea {
            anchors.fill: parent
            // Prevent clicks inside card from closing modal
        }

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 24
            spacing: 14

            // Header Row (left: icon + title/count/path, right: actions pinned to end)
            RowLayout {
                Layout.fillWidth: true
                spacing: 14

                Rectangle {
                    implicitWidth: 42
                    implicitHeight: 42
                    radius: Config.m3PillRadius(width)
                    color: Colors.m3IconContainer

                    Text {
                        anchors.centerIn: parent
                        text: "wallpaper"
                        font.family: "Material Symbols Rounded"
                        font.pixelSize: 21
                        color: Colors.cfg.primary
                    }
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 3

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 10

                        Text {
                            text: I18n.tr("Wallpaper Selector")
                            font.family: "Google Sans Flex, Google Sans, sans-serif"
                            font.pixelSize: 17
                            font.bold: true
                            color: Colors.cfg.textBright
                        }

                        Rectangle {
                            implicitWidth: countText.implicitWidth + 16
                            implicitHeight: 22
                            radius: Config.m3PillRadius(height)
                            color: Colors.m3SecondaryContainer

                            Text {
                                id: countText
                                anchors.centerIn: parent
                                text: {
                                    var total = wallpaperPickerModalRoot.totalEntriesCount;
                                    var shown = wallpaperPickerModalRoot.shownEntriesCount;
                                    if (wallpaperPickerModalRoot.searchQuery.trim() !== "")
                                        return I18n.tr("%1 / %2").arg(shown).arg(total);
                                    return I18n.tr("%1 files").arg(total);
                                }
                                font.family: "Google Sans"
                                font.pixelSize: 11
                                font.bold: true
                                color: Colors.m3OnSecondaryContainer
                            }
                        }

                        Item { Layout.fillWidth: true }
                    }

                    Text {
                        Layout.fillWidth: true
                        text: wallpaperPickerModalRoot.currentFolderPath
                        font.family: "Google Sans"
                        font.pixelSize: 11
                        color: Colors.cfg.textSecondary
                        elide: Text.ElideMiddle
                    }
                }

                // Right-aligned actions
                RowLayout {
                    Layout.alignment: Qt.AlignRight | Qt.AlignVCenter
                    spacing: 8

                    SettingButton {
                        text: I18n.tr("Import Manually")
                        icon: "add_photo_alternate"
                        variant: "primary"
                        compact: true
                        onClicked: {
                            if (root.importWpProc)
                                root.importWpProc.running = true;
                        }
                    }

                    SettingButton {
                        text: I18n.tr("Refresh")
                        icon: "refresh"
                        variant: "secondary"
                        compact: true
                        onClicked: wallpaperPickerModalRoot.refreshCurrentFolder()
                    }

                    Rectangle {
                        implicitWidth: 34
                        implicitHeight: 34
                        radius: Config.m3PillRadius(width)
                        color: closeHover.hovered ? Qt.alpha(Colors.cfg.error, 0.18) : Colors.m3SurfaceContainer

                        Behavior on color { ColorAnimation { duration: 120; easing.type: Easing.OutCubic } }

                        Text {
                            anchors.centerIn: parent
                            text: "close"
                            font.family: "Material Symbols Rounded"
                            font.pixelSize: 18
                            color: closeHover.hovered ? Colors.cfg.error : Colors.cfg.textBright
                        }

                        HoverHandler { id: closeHover }
                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.closeWallpaperPicker()
                        }
                    }
                }
            }

            // Real Pill Search Bar (radius: height / 2, borderless, one surface level above modal)
            Rectangle {
                Layout.fillWidth: true
                implicitHeight: 42
                radius: height / 2
                color: wpSearchInput.activeFocus ? Colors.m3SurfaceContainerHigh : Colors.m3SurfaceContainer

                Behavior on color { ColorAnimation { duration: 120; easing.type: Easing.OutCubic } }

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 16
                    anchors.rightMargin: 12
                    spacing: 10

                    Text {
                        text: "search"
                        font.family: "Material Symbols Rounded"
                        font.pixelSize: 18
                        color: wpSearchInput.activeFocus ? Colors.m3OnSecondaryContainer : Colors.cfg.textSecondary
                    }

                    TextInput {
                        id: wpSearchInput

                        Layout.fillWidth: true
                        font.family: "Google Sans"
                        font.pixelSize: 13
                        color: Colors.cfg.textBright
                        clip: true
                        selectByMouse: true
                        text: wallpaperPickerModalRoot.searchQuery
                        onTextChanged: wallpaperPickerModalRoot.searchQuery = text

                        Text {
                            anchors.left: parent.left
                            anchors.verticalCenter: parent.verticalCenter
                            visible: parent.text === "" && !parent.activeFocus
                            text: I18n.tr("Search wallpapers...")
                            font.family: "Google Sans"
                            font.pixelSize: 13
                            color: Qt.alpha(Colors.cfg.textSecondary, 0.72)
                        }
                    }

                    Rectangle {
                        visible: wallpaperPickerModalRoot.searchQuery !== ""
                        implicitWidth: 22
                        implicitHeight: 22
                        radius: 11
                        color: wpClearMa.containsMouse ? Colors.m3SecondaryContainer : Qt.alpha(Colors.cfg.text, 0.12)

                        Text {
                            anchors.centerIn: parent
                            text: "close"
                            font.family: "Material Symbols Rounded"
                            font.pixelSize: 13
                            color: wpClearMa.containsMouse ? Colors.m3OnSecondaryContainer : Colors.cfg.textSecondary
                        }

                        MouseArea {
                            id: wpClearMa
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                wallpaperPickerModalRoot.searchQuery = "";
                                wpSearchInput.text = "";
                            }
                        }
                    }
                }
            }

            // Folder Breadcrumb Pill (visible when inside a subfolder)
            Rectangle {
                visible: wallpaperPickerModalRoot.isInSubfolder
                Layout.alignment: Qt.AlignLeft
                implicitWidth: Math.min(modalCard.width - 48, modalCrumbRow.implicitWidth + 24)
                implicitHeight: 30
                radius: 15
                color: Colors.m3SurfaceContainerHigh
                border.color: Qt.alpha(Colors.cfg.primary, 0.25)
                border.width: 1

                RowLayout {
                    id: modalCrumbRow

                    anchors.centerIn: parent
                    spacing: 4

                    Text {
                        text: "folder_open"
                        font.family: "Material Symbols Rounded"
                        font.pixelSize: 15
                        color: Colors.cfg.primary
                        Layout.alignment: Qt.AlignVCenter
                    }

                    Rectangle {
                        implicitWidth: modalRootCrumbText.implicitWidth + 10
                        implicitHeight: 22
                        radius: 11
                        color: modalRootCrumbMa.containsMouse ? Qt.alpha(Colors.cfg.primary, 0.16) : "transparent"
                        Layout.alignment: Qt.AlignVCenter

                        Text {
                            id: modalRootCrumbText
                            anchors.centerIn: parent
                            text: I18n.tr("Wallpapers")
                            font.family: "Google Sans"
                            font.pixelSize: 12
                            color: modalRootCrumbMa.containsMouse ? Colors.cfg.primary : Colors.cfg.textSecondary
                        }

                        MouseArea {
                            id: modalRootCrumbMa
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: wallpaperPickerModalRoot.navigateToSubPath("")
                        }
                    }

                    Repeater {
                        model: wallpaperPickerModalRoot.breadcrumbSegments

                        RowLayout {
                            spacing: 4
                            Layout.alignment: Qt.AlignVCenter

                            Text {
                                text: "chevron_right"
                                font.family: "Material Symbols Rounded"
                                font.pixelSize: 14
                                color: Colors.cfg.textSecondary
                                opacity: 0.7
                                Layout.alignment: Qt.AlignVCenter
                            }

                            Rectangle {
                                id: modalSegRect
                                readonly property bool isLast: index === wallpaperPickerModalRoot.breadcrumbSegments.length - 1
                                implicitWidth: modalSegText.implicitWidth + 10
                                implicitHeight: 22
                                radius: 11
                                color: (!modalSegRect.isLast && modalSegMa.containsMouse) ? Qt.alpha(Colors.cfg.primary, 0.16) : "transparent"
                                Layout.alignment: Qt.AlignVCenter

                                Text {
                                    id: modalSegText
                                    anchors.centerIn: parent
                                    text: modelData
                                    font.family: "Google Sans"
                                    font.pixelSize: 12
                                    font.bold: modalSegRect.isLast
                                    color: modalSegRect.isLast ? Colors.cfg.primary : (modalSegMa.containsMouse ? Colors.cfg.primary : Colors.cfg.textSecondary)
                                }

                                MouseArea {
                                    id: modalSegMa
                                    anchors.fill: parent
                                    enabled: !modalSegRect.isLast
                                    hoverEnabled: true
                                    cursorShape: modalSegRect.isLast ? Qt.ArrowCursor : Qt.PointingHandCursor
                                    onClicked: {
                                        var target = wallpaperPickerModalRoot.breadcrumbSegments.slice(0, index + 1).join("/");
                                        wallpaperPickerModalRoot.navigateToSubPath(target);
                                    }
                                }
                            }
                        }
                    }
                }
            }

            // Grid Content Area
            Item {
                id: gridHost
                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true

                // Empty State (only when at root and empty)
                ColumnLayout {
                    anchors.centerIn: parent
                    visible: itemsModel.count === 0
                    spacing: 12

                    Rectangle {
                        Layout.alignment: Qt.AlignHCenter
                        implicitWidth: 56
                        implicitHeight: 56
                        radius: Config.m3PillRadius(width)
                        color: Colors.m3SurfaceContainer

                        Text {
                            anchors.centerIn: parent
                            text: wallpaperPickerModalRoot.searchQuery.trim() !== "" ? "search_off" : "image_not_supported"
                            font.family: "Material Symbols Rounded"
                            font.pixelSize: 28
                            color: Colors.cfg.textSecondary
                        }
                    }

                    Text {
                        Layout.alignment: Qt.AlignHCenter
                        text: wallpaperPickerModalRoot.searchQuery.trim() !== ""
                            ? I18n.tr("No wallpapers match \"%1\"").arg(wallpaperPickerModalRoot.searchQuery.trim())
                            : I18n.tr("No wallpapers found in the current folder")
                        font.family: "Google Sans"
                        font.pixelSize: 13
                        color: Colors.cfg.textSecondary
                    }

                    SettingButton {
                        Layout.alignment: Qt.AlignHCenter
                        visible: wallpaperPickerModalRoot.searchQuery.trim() === ""
                        text: I18n.tr("Import Manually")
                        icon: "add_photo_alternate"
                        variant: "primary"
                        compact: true
                        onClicked: {
                            if (root.importWpProc)
                                root.importWpProc.running = true;
                        }
                    }
                }

                // Exact 3-column 16:9 GridView filling 100% of available width with zero right gap
                GridView {
                    id: wpGridView

                    readonly property int gridGap: 14
                    readonly property int halfGap: 7

                    anchors.top: parent.top
                    anchors.bottom: parent.bottom
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.leftMargin: -halfGap
                    anchors.rightMargin: -halfGap
                    anchors.topMargin: -halfGap

                    visible: itemsModel.count > 0
                    model: itemsModel
                    cellWidth: Math.floor(width / 3)
                    cellHeight: Math.round((cellWidth - gridGap) * 9.0 / 16.0) + gridGap
                    bottomMargin: 28
                    clip: true
                    boundsBehavior: Flickable.StopAtBounds
                    cacheBuffer: 420

                    WheelHandler {
                        acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
                        onWheel: (event) => {
                            var delta = event.angleDelta.y;
                            if (delta === 0)
                                return;
                            var step = (delta / 120) * 160;
                            var maxY = Math.max(0, wpGridView.contentHeight + wpGridView.bottomMargin - wpGridView.height);
                            wpGridView.contentY = Math.max(0, Math.min(maxY, wpGridView.contentY - step));
                        }
                    }

                    delegate: Item {
                        id: wpCell

                        readonly property string itemType: model.entryType || "wallpaper"
                        readonly property string itemName: model.name || ""
                        readonly property string itemPath: model.path || ""

                        width: wpGridView.cellWidth
                        height: wpGridView.cellHeight

                        Item {
                            id: wpItemCard

                            readonly property bool isSelected: wpCell.itemType === "wallpaper" && Config.wallpaperCleanPath === wpCell.itemPath
                            readonly property int cardRadius: Config.m3ItemRadius

                            anchors.fill: parent
                            anchors.margins: wpGridView.halfGap

                            // Wallpaper preview card
                            Item {
                                anchors.fill: parent
                                visible: wpCell.itemType === "wallpaper"

                                Item {
                                    id: maskedLayer
                                    anchors.fill: parent
                                    visible: false

                                    Rectangle {
                                        anchors.fill: parent
                                        color: Colors.m3SurfaceContainer

                                        Text {
                                            visible: cardImg.status !== Image.Ready
                                            anchors.centerIn: parent
                                            text: "wallpaper"
                                            font.family: "Material Symbols Rounded"
                                            font.pixelSize: 30
                                            color: Qt.alpha(Colors.cfg.primary, 0.35)
                                        }
                                    }

                                    Image {
                                        id: cardImg
                                        anchors.fill: parent
                                        source: wpCell.itemType === "wallpaper" ? Config.toFileUrl(wpCell.itemPath) : ""
                                        fillMode: Image.PreserveAspectCrop
                                        sourceSize: Qt.size(Math.round(width * Screen.devicePixelRatio), Math.round(height * Screen.devicePixelRatio))
                                        asynchronous: true
                                        smooth: true
                                        mipmap: true
                                    }

                                    // Subtle bottom gradient + clean filename ONLY on hover (120ms OutCubic)
                                    Rectangle {
                                        anchors.left: parent.left
                                        anchors.right: parent.right
                                        anchors.bottom: parent.bottom
                                        height: 44
                                        opacity: cardMouse.containsMouse ? 1.0 : 0.0

                                        Behavior on opacity {
                                            NumberAnimation { duration: 120; easing.type: Easing.OutCubic }
                                        }

                                        gradient: Gradient {
                                            GradientStop { position: 0.0; color: "transparent" }
                                            GradientStop { position: 1.0; color: Qt.rgba(0, 0, 0, 0.72) }
                                        }

                                        Text {
                                            anchors.left: parent.left
                                            anchors.right: parent.right
                                            anchors.bottom: parent.bottom
                                            anchors.leftMargin: 10
                                            anchors.rightMargin: 10
                                            anchors.bottomMargin: 8
                                            text: wallpaperPickerModalRoot.cleanWallpaperName(wpCell.itemName)
                                            font.family: "Google Sans"
                                            font.pixelSize: 11
                                            font.weight: Font.Medium
                                            color: "#ffffff"
                                            elide: Text.ElideRight
                                        }
                                    }
                                }

                                Rectangle {
                                    id: cardMask
                                    anchors.fill: parent
                                    radius: wpItemCard.cardRadius
                                    visible: false
                                }

                                OpacityMask {
                                    anchors.fill: parent
                                    source: maskedLayer
                                    maskSource: cardMask
                                }

                                // Clean selection border (2px primary) & subtle tonal hover outline (1.5px, 120ms)
                                Rectangle {
                                    anchors.fill: parent
                                    radius: wpItemCard.cardRadius
                                    color: "transparent"
                                    border.color: wpItemCard.isSelected
                                        ? Colors.cfg.primary
                                        : (cardMouse.containsMouse ? Qt.alpha(Colors.cfg.primary, 0.55) : "transparent")
                                    border.width: wpItemCard.isSelected ? 2 : (cardMouse.containsMouse ? 1.5 : 0)

                                    Behavior on border.color {
                                        ColorAnimation { duration: 120; easing.type: Easing.OutCubic }
                                    }
                                }

                                // Selection Checkmark Badge (top-right)
                                Rectangle {
                                    visible: wpItemCard.isSelected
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
                                        font.bold: true
                                        color: Colors.cfg.on_primary
                                    }
                                }
                            }

                            // Folder item (icon + name, no card background)
                            Item {
                                anchors.fill: parent
                                visible: wpCell.itemType === "folder"

                                ColumnLayout {
                                    anchors.centerIn: parent
                                    width: parent.width - 16
                                    spacing: 2

                                    Text {
                                        Layout.alignment: Qt.AlignHCenter
                                        text: "folder"
                                        font.family: "Material Symbols Rounded"
                                        font.pixelSize: 84
                                        scale: cardMouse.containsMouse ? 1.06 : 1.0
                                        color: cardMouse.containsMouse ? Colors.cfg.primary : Qt.alpha(Colors.cfg.primary, 0.82)

                                        Behavior on scale {
                                            NumberAnimation { duration: 140; easing.type: Easing.OutCubic }
                                        }
                                        Behavior on color {
                                            ColorAnimation { duration: 140 }
                                        }
                                    }

                                    Text {
                                        Layout.alignment: Qt.AlignHCenter
                                        Layout.fillWidth: true
                                        horizontalAlignment: Text.AlignHCenter
                                        text: wpCell.itemName
                                        font.family: "Google Sans"
                                        font.pixelSize: 13
                                        font.bold: true
                                        elide: Text.ElideRight
                                        color: cardMouse.containsMouse ? Colors.cfg.textBright : Colors.cfg.text
                                    }
                                }
                            }

                            // Back item (index 0 inside subfolders, icon + name, no card background)
                            Item {
                                anchors.fill: parent
                                visible: wpCell.itemType === "back"

                                ColumnLayout {
                                    anchors.centerIn: parent
                                    width: parent.width - 16
                                    spacing: 2

                                    Text {
                                        Layout.alignment: Qt.AlignHCenter
                                        text: "arrow_back"
                                        font.family: "Material Symbols Rounded"
                                        font.pixelSize: 72
                                        scale: cardMouse.containsMouse ? 1.06 : 1.0
                                        color: cardMouse.containsMouse ? Colors.cfg.primary : Qt.alpha(Colors.cfg.primary, 0.82)

                                        Behavior on scale {
                                            NumberAnimation { duration: 140; easing.type: Easing.OutCubic }
                                        }
                                        Behavior on color {
                                            ColorAnimation { duration: 140 }
                                        }
                                    }

                                    Text {
                                        Layout.alignment: Qt.AlignHCenter
                                        text: I18n.tr("Back")
                                        font.family: "Google Sans"
                                        font.pixelSize: 13
                                        font.bold: true
                                        color: cardMouse.containsMouse ? Colors.cfg.textBright : Colors.cfg.text
                                    }

                                    Text {
                                        Layout.alignment: Qt.AlignHCenter
                                        Layout.fillWidth: true
                                        horizontalAlignment: Text.AlignHCenter
                                        text: wallpaperPickerModalRoot.parentFolderLabel
                                        font.family: "Google Sans"
                                        font.pixelSize: 11
                                        elide: Text.ElideRight
                                        color: Colors.cfg.textSecondary
                                    }
                                }
                            }

                            MouseArea {
                                id: cardMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    if (wpCell.itemType === "back") {
                                        wallpaperPickerModalRoot.goBack();
                                    } else if (wpCell.itemType === "folder") {
                                        wallpaperPickerModalRoot.enterFolder(wpCell.itemName);
                                    } else {
                                        Config.cfg.wallpaper = wpCell.itemPath;
                                        Config.save();
                                        if (Config.cfg.colorsAutoGenerate)
                                            Colors.generateDynamicColors(wpCell.itemPath, Config.cfg.isDarkMode, Config.cfg.scheme);
                                        root.showToast(I18n.tr("Wallpaper applied: ") + wallpaperPickerModalRoot.cleanWallpaperName(wpCell.itemName), "wallpaper");
                                    }
                                }
                            }
                        }
                    }
                }

                // Soft bottom scroll fade matching modal base surface
                Rectangle {
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.bottom: parent.bottom
                    height: 36
                    z: 5
                    visible: wpGridView.visible && (wpGridView.contentY + wpGridView.height < wpGridView.contentHeight + wpGridView.bottomMargin - 4)

                    gradient: Gradient {
                        GradientStop { position: 0.0; color: "transparent" }
                        GradientStop { position: 1.0; color: Colors.m3Surface }
                    }
                }
            }
        }
    }
}
