import Qt.labs.folderlistmodel
import Qt5Compat.GraphicalEffects
import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.Animations
import qs.Asura
import qs.Services

Item {
    id: root

    property color surfaceContainer: Colors.cfg.surfaceContainer
    property color primary: Colors.cfg.primary
    property bool showOnlyFavorites: false
    property string appliedWallpaperUrl: ""
    property real scrollAccumulator: 0
    property bool externalSearchBar: false
    property string currentSubPath: ""
    property bool _pendingScrollToActive: true
    readonly property string activeModeIcon: "wallpaper"
    readonly property string placeholderText: I18n.tr("Search wallpapers…")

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

    function setExternalQuery(txt) {
        var next = String(txt || "");
        if (searchInput && searchInput.text !== next)
            searchInput.text = next;
    }

    function clearSearch() {
        if (searchInput)
            searchInput.text = "";
    }

    function movePrev() {
        if (carousel && carousel.count > 0 && carousel.currentIndex > 0)
            carousel.decrementCurrentIndex();
    }

    function moveNext() {
        if (carousel && carousel.count > 0 && carousel.currentIndex < carousel.count - 1)
            carousel.incrementCurrentIndex();
    }

    function currentModelItem() {
        if (!carousel || carousel.currentIndex < 0 || carousel.currentIndex >= itemsModel.count)
            return null;
        return itemsModel.get(carousel.currentIndex);
    }

    function enterFolder(folderName) {
        if (!folderName)
            return;
        root._pendingScrollToActive = true;
        root.currentSubPath = root.isInSubfolder ? (root.currentSubPath + "/" + folderName) : folderName;
        root.clearSearch();
    }

    function goBack() {
        if (!root.isInSubfolder)
            return;
        root._pendingScrollToActive = true;
        var lastSlash = root.currentSubPath.lastIndexOf("/");
        root.currentSubPath = lastSlash >= 0 ? root.currentSubPath.substring(0, lastSlash) : "";
        root.clearSearch();
    }

    function navigateToSubPath(subPath) {
        var target = String(subPath || "");
        if (target === root.currentSubPath)
            return;
        root._pendingScrollToActive = true;
        root.currentSubPath = target;
        root.clearSearch();
    }

    function activateItemAt(idx) {
        if (idx < 0 || idx >= itemsModel.count)
            return;
        var item = itemsModel.get(idx);
        if (!item)
            return;
        if (item.entryType === "back") {
            root.goBack();
        } else if (item.entryType === "folder") {
            root.enterFolder(item.fileName);
        } else if (item.entryType === "wallpaper") {
            carousel.currentIndex = idx;
            carousel.applyWallpaper(item.fileUrl);
        }
    }

    function activateCurrentItem() {
        if (!carousel || carousel.currentIndex < 0)
            return;
        activateItemAt(carousel.currentIndex);
    }

    function handleKeyEvent(event) {
        if (event.key === Qt.Key_Escape) {
            MenuService.closeAll();
            event.accepted = true;
        } else if (event.key === Qt.Key_Left || event.key === Qt.Key_Up) {
            root.movePrev();
            event.accepted = true;
        } else if (event.key === Qt.Key_Right || event.key === Qt.Key_Down) {
            root.moveNext();
            event.accepted = true;
        } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
            root.activateCurrentItem();
            event.accepted = true;
        } else if (event.key === Qt.Key_Backspace && searchInput.text === "" && root.isInSubfolder) {
            root.goBack();
            event.accepted = true;
        } else if (event.key === Qt.Key_Tab || event.key === Qt.Key_Backtab) {
            root.toggleFavoritesFilter();
            event.accepted = true;
        } else if (event.key === Qt.Key_Control) {
            root.favoriteCurrentItem();
            event.accepted = true;
        }
    }

    function isFavorite(pathOrName) {
        if (!pathOrName || !Config.cfg || !Config.cfg.favoriteWallpapers)
            return false;

        var clean = pathOrName.toString().replace(/^file:\/\//, "").trim();
        var name = clean.substring(clean.lastIndexOf("/") + 1);
        var favs = Config.cfg.favoriteWallpapers;
        for (var i = 0; i < favs.length; i++) {
            var f = favs[i].toString().replace(/^file:\/\//, "").trim();
            var fName = f.substring(f.lastIndexOf("/") + 1);
            if (f === clean || fName === name)
                return true;
        }
        return false;
    }

    function toggleFavorite(pathOrName) {
        if (!pathOrName || !Config.cfg)
            return;

        var clean = pathOrName.toString().replace(/^file:\/\//, "").trim();
        var name = clean.substring(clean.lastIndexOf("/") + 1);
        var favs = Config.toArray(Config.cfg.favoriteWallpapers);
        var foundIdx = -1;
        for (var i = 0; i < favs.length; i++) {
            var f = favs[i].toString().replace(/^file:\/\//, "").trim();
            var fName = f.substring(f.lastIndexOf("/") + 1);
            if (f === clean || fName === name) {
                foundIdx = i;
                break;
            }
        }
        if (foundIdx !== -1)
            favs.splice(foundIdx, 1);
        else
            favs.push(name);
        Config.cfg.favoriteWallpapers = favs;
        Config.save();
        if (root.showOnlyFavorites)
            Qt.callLater(root.rebuildModel);
    }

    function favoriteCurrentItem() {
        var item = currentModelItem();
        if (item && item.entryType === "wallpaper" && item.fileUrl)
            toggleFavorite(item.fileUrl);
    }

    function toggleFavoritesFilter() {
        showOnlyFavorites = !showOnlyFavorites;
        root._pendingScrollToActive = true;
        rebuildModel();
    }

    function findCurrentWallpaperIndex() {
        if (itemsModel.count === 0 || !Config.cfg || !Config.cfg.wallpaper)
            return -1;

        var target = Config.cfg.wallpaper.toString().replace(/^file:\/\//, "").trim();
        var targetFile = target.substring(target.lastIndexOf("/") + 1);
        for (var i = 0; i < itemsModel.count; i++) {
            var item = itemsModel.get(i);
            if (!item || item.entryType !== "wallpaper")
                continue;
            if (item.filePath && item.filePath.toString().replace(/^file:\/\//, "").trim() === target)
                return i;
            if (item.fileUrl && item.fileUrl.toString().replace(/^file:\/\//, "").trim() === target)
                return i;
            if (item.fileName && targetFile && item.fileName === targetFile)
                return i;
        }
        return -1;
    }

    function jumpToIndex(idx) {
        if (!carousel || carousel.count === 0)
            return;
        var clamped = Math.max(0, Math.min(idx, carousel.count - 1));
        var prevDuration = carousel.highlightMoveDuration;
        carousel.highlightMoveDuration = 0;
        carousel.currentIndex = clamped;
        carousel.positionViewAtIndex(clamped, ListView.Center);
        carousel.highlightMoveDuration = prevDuration;
    }

    function scrollToCurrentWallpaper() {
        if (!carousel || carousel.count === 0)
            return;
        var idx = findCurrentWallpaperIndex();
        if (idx >= 0)
            jumpToIndex(idx);
        else
            jumpToIndex(0);
    }

    function rebuildModel() {
        var q = searchInput ? searchInput.text.trim().toLowerCase() : "";
        var prevIndex = carousel ? carousel.currentIndex : 0;

        itemsModel.clear();

        if (root.isInSubfolder) {
            itemsModel.append({
                "entryType": "back",
                "fileName": I18n.tr("Back"),
                "filePath": "",
                "fileUrl": ""
            });
        }

        var folders = [];
        var wallpapers = [];
        for (var i = 0; i < rawFolderModel.count; i++) {
            var isDir = rawFolderModel.get(i, "fileIsDir");
            var fName = String(rawFolderModel.get(i, "fileName") || "");
            var fPath = String(rawFolderModel.get(i, "filePath") || "");
            var fUrl = String(rawFolderModel.get(i, "fileUrl") || "");

            if (!fName || fName === "." || fName === "..")
                continue;
            if (q !== "" && fName.toLowerCase().indexOf(q) === -1)
                continue;

            if (isDir) {
                if (!root.showOnlyFavorites) {
                    folders.push({
                        "entryType": "folder",
                        "fileName": fName,
                        "filePath": fPath,
                        "fileUrl": ""
                    });
                }
            } else {
                if (root.showOnlyFavorites && !(root.isFavorite(fPath) || root.isFavorite(fName)))
                    continue;
                wallpapers.push({
                    "entryType": "wallpaper",
                    "fileName": fName,
                    "filePath": fPath,
                    "fileUrl": fUrl
                });
            }
        }

        for (var f = 0; f < folders.length; f++)
            itemsModel.append(folders[f]);
        for (var w = 0; w < wallpapers.length; w++)
            itemsModel.append(wallpapers[w]);

        if (itemsModel.count === 0)
            return;

        if (root._pendingScrollToActive && q === "") {
            root._pendingScrollToActive = false;
            Qt.callLater(root.scrollToCurrentWallpaper);
        } else {
            var nextIdx = prevIndex < 0 ? 0 : Math.min(prevIndex, itemsModel.count - 1);
            Qt.callLater(function() {
                root.jumpToIndex(nextIdx);
            });
        }
    }

    function focusSearchInput() {
        if (!root.externalSearchBar && searchInput)
            searchInput.forceActiveFocus();
    }

    Timer {
        id: focusAndScrollTimer
        interval: 16
        repeat: false
        onTriggered: {
            if (root && !root.externalSearchBar && searchInput)
                searchInput.forceActiveFocus();
            if (root && typeof root.scrollToCurrentWallpaper === "function")
                root.scrollToCurrentWallpaper();
        }
    }

    implicitWidth: 1050
    implicitHeight: root.externalSearchBar ? 350 : 395
    Component.onCompleted: {
        focusAndScrollTimer.restart();
    }
    onVisibleChanged: {
        if (visible) {
            root._pendingScrollToActive = true;
            root.currentSubPath = "";
            if (searchInput)
                searchInput.text = "";
            rebuildModel();
            focusAndScrollTimer.restart();
        }
    }

    MenuEntrance {
        id: wpEntrance

        active: root.visible
        duration: 320
        startOffsetY: 12
    }

    Rectangle {
        anchors.fill: parent
        color: "transparent"
        radius: 12
    }

    Rectangle {
        id: searchContainer

        visible: !root.externalSearchBar
        anchors.top: parent.top
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.margins: {
            bottom: 10;
        }
        width: 700
        height: root.externalSearchBar ? 0 : 45
        radius: Config.m3PillRadius(height)
        color: searchInput.activeFocus ? Qt.lighter(Colors.m3SurfaceContainerHigh, 1.06) : Colors.m3SurfaceContainerHigh
        opacity: wpEntrance.opacity

        Behavior on color {
            ColorAnimation {
                duration: 140
                easing.type: Easing.OutCubic
            }
        }

        MouseArea {
            anchors.fill: parent
            onClicked: searchInput.forceActiveFocus()
        }

        RowLayout {
            spacing: 8

            anchors {
                fill: parent
                leftMargin: 14
                rightMargin: 10
            }

            Text {
                text: "search"
                font.pixelSize: 16
                font.family: "Material Symbols Rounded"
                color: root.primary
                opacity: searchInput.activeFocus ? 0.85 : 0.5
                Layout.alignment: Qt.AlignVCenter

                Behavior on opacity {
                    NumberAnimation {
                        duration: 150
                    }
                }
            }

            TextInput {
                id: searchInput

                focus: true
                Layout.fillWidth: true
                Layout.fillHeight: true
                verticalAlignment: TextInput.AlignVCenter
                color: root.primary
                selectionColor: Qt.alpha(root.primary, 0.25)
                selectedTextColor: root.primary
                font.pixelSize: 15
                font.family: "GeistMono Nerd Font Propo"
                clip: true
                onTextChanged: root.rebuildModel()
                Keys.onEscapePressed: (event) => {
                    MenuService.closeAll();
                    event.accepted = true;
                }
                Keys.onLeftPressed: (event) => {
                    root.movePrev();
                    event.accepted = true;
                }
                Keys.onRightPressed: (event) => {
                    root.moveNext();
                    event.accepted = true;
                }
                Keys.onUpPressed: (event) => {
                    root.movePrev();
                    event.accepted = true;
                }
                Keys.onDownPressed: (event) => {
                    root.moveNext();
                    event.accepted = true;
                }
                Keys.onReturnPressed: (event) => {
                    root.activateCurrentItem();
                    event.accepted = true;
                }
                Keys.onEnterPressed: (event) => {
                    root.activateCurrentItem();
                    event.accepted = true;
                }
                Keys.onTabPressed: (event) => {
                    root.toggleFavoritesFilter();
                    event.accepted = true;
                }
                Keys.onPressed: (event) => {
                    if (event.key === Qt.Key_Backspace && searchInput.text === "" && root.isInSubfolder) {
                        root.goBack();
                        event.accepted = true;
                        return;
                    }
                    if (event.key === Qt.Key_Control) {
                        root.favoriteCurrentItem();
                        event.accepted = true;
                        return;
                    }
                    if (event.key === Qt.Key_Tab || event.key === Qt.Key_Backtab) {
                        root.toggleFavoritesFilter();
                        event.accepted = true;
                        return;
                    }
                }

                Text {
                    text: I18n.tr("Search wallpapers…")
                    color: root.primary
                    opacity: 0.35
                    font.pixelSize: 15
                    font.family: "GeistMono Nerd Font Propo"
                    visible: searchInput.text === ""
                    anchors.verticalCenter: parent.verticalCenter
                }
            }

            Item {
                Layout.preferredWidth: 28
                Layout.preferredHeight: 28
                visible: searchInput.text.length > 0

                Rectangle {
                    anchors.fill: parent
                    radius: Config.m3PillRadius(height)
                    color: wpClearMa.containsMouse ? Qt.alpha(root.primary, 0.16) : "transparent"
                }

                Text {
                    anchors.centerIn: parent
                    text: "close"
                    font.pixelSize: 16
                    font.family: "Material Symbols Rounded"
                    color: root.primary
                    opacity: wpClearMa.containsMouse ? 0.9 : 0.6
                }

                MouseArea {
                    id: wpClearMa
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        searchInput.text = "";
                        searchInput.forceActiveFocus();
                    }
                }
            }
        }

        transform: Translate {
            y: wpEntrance.offsetY
        }
    }

    Rectangle {
        id: folderBreadcrumb

        visible: root.isInSubfolder
        anchors.top: searchContainer.bottom
        anchors.topMargin: root.isInSubfolder ? (root.externalSearchBar ? 4 : 6) : 0
        anchors.horizontalCenter: parent.horizontalCenter
        implicitWidth: Math.min(parent.width - 40, breadcrumbRow.implicitWidth + 24)
        height: root.isInSubfolder ? 28 : 0
        radius: 14
        color: Qt.alpha(Colors.m3SurfaceContainerHigh, 0.9)
        border.color: Qt.alpha(root.primary, 0.25)
        border.width: 1
        opacity: wpEntrance.opacity
        z: 150

        RowLayout {
            id: breadcrumbRow

            anchors.centerIn: parent
            spacing: 4

            Text {
                text: "folder_open"
                font.family: "Material Symbols Rounded"
                font.pixelSize: 15
                color: root.primary
                Layout.alignment: Qt.AlignVCenter
            }

            Rectangle {
                implicitWidth: rootCrumbText.implicitWidth + 10
                implicitHeight: 20
                radius: 10
                color: rootCrumbMa.containsMouse ? Qt.alpha(root.primary, 0.16) : "transparent"
                Layout.alignment: Qt.AlignVCenter

                Text {
                    id: rootCrumbText
                    anchors.centerIn: parent
                    text: I18n.tr("Wallpapers")
                    font.pixelSize: 12
                    color: rootCrumbMa.containsMouse ? root.primary : Colors.cfg.textSecondary
                }

                MouseArea {
                    id: rootCrumbMa
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.navigateToSubPath("")
                }
            }

            Repeater {
                model: root.breadcrumbSegments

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
                        id: segRect
                        readonly property bool isLast: index === root.breadcrumbSegments.length - 1
                        implicitWidth: segText.implicitWidth + 10
                        implicitHeight: 20
                        radius: 10
                        color: (!segRect.isLast && segMa.containsMouse) ? Qt.alpha(root.primary, 0.16) : "transparent"
                        Layout.alignment: Qt.AlignVCenter

                        Text {
                            id: segText
                            anchors.centerIn: parent
                            text: modelData
                            font.pixelSize: 12
                            font.bold: segRect.isLast
                            color: segRect.isLast ? root.primary : (segMa.containsMouse ? root.primary : Colors.cfg.textSecondary)
                        }

                        MouseArea {
                            id: segMa
                            anchors.fill: parent
                            enabled: !segRect.isLast
                            hoverEnabled: true
                            cursorShape: segRect.isLast ? Qt.ArrowCursor : Qt.PointingHandCursor
                            onClicked: {
                                var target = root.breadcrumbSegments.slice(0, index + 1).join("/");
                                root.navigateToSubPath(target);
                            }
                        }
                    }
                }
            }
        }
    }

    Rectangle {
        id: appliedToast

        anchors.top: folderBreadcrumb.bottom
        anchors.topMargin: 2
        anchors.horizontalCenter: parent.horizontalCenter
        implicitWidth: toastRow.implicitWidth + 24
        height: 28
        radius: 14
        color: Qt.alpha(Colors.cfg.background, 0.95)
        border.color: root.primary
        border.width: 1.5
        z: 200
        opacity: 0
        scale: 0.8
        visible: opacity > 0.001

        RowLayout {
            id: toastRow

            anchors.centerIn: parent
            spacing: 6

            Text {
                text: "󰄬"
                font.family: "GeistMono Nerd Font Propo"
                font.pixelSize: 14
                color: root.primary
            }

            Text {
                text: I18n.tr("Wallpaper Applied")
                font.pixelSize: 12
                font.bold: true
                color: Colors.cfg.textBright || "white"
            }
        }

        SequentialAnimation {
            id: appliedToastAnim

            ParallelAnimation {
                NumberAnimation {
                    target: appliedToast
                    property: "opacity"
                    from: 0
                    to: 1
                    duration: 180
                    easing.type: Easing.OutQuad
                }

                NumberAnimation {
                    target: appliedToast
                    property: "scale"
                    from: 0.8
                    to: 1
                    duration: 200
                    easing.type: Easing.OutBack
                }
            }

            PauseAnimation {
                duration: 900
            }

            ParallelAnimation {
                NumberAnimation {
                    target: appliedToast
                    property: "opacity"
                    from: 1
                    to: 0
                    duration: 250
                    easing.type: Easing.InQuad
                }

                NumberAnimation {
                    target: appliedToast
                    property: "scale"
                    from: 1
                    to: 0.9
                    duration: 250
                }
            }
        }
    }

    FolderListModel {
        id: rawFolderModel

        folder: root.currentFolderUrl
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
                Qt.callLater(root.rebuildModel);
        }
        onCountChanged: {
            if (status === FolderListModel.Ready)
                Qt.callLater(root.rebuildModel);
        }
    }

    ListModel {
        id: itemsModel
    }

    ListView {
        id: carousel

        function applyWallpaper(url) {
            if (!url)
                return;

            var cleanPath = url.toString().replace("file://", "");
            console.log("New wallpaper: " + cleanPath);
            root.appliedWallpaperUrl = url.toString();
            appliedToastAnim.restart();
            try {
                Config.cfg.wallpaper = cleanPath;
                Config.save();
                if (Config.cfg.colorsAutoGenerate)
                    Colors.generateDynamicColors(cleanPath, Config.cfg.isDarkMode, Config.cfg.scheme);
                else
                    Colors.applyThemeFromWallpaper(cleanPath, Config.cfg.isDarkMode);
            } catch (e) {
                console.log(e);
            }
        }

        anchors.top: folderBreadcrumb.bottom
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: shortcutsBar.top
        anchors.topMargin: root.isInSubfolder ? 6 : 14
        anchors.bottomMargin: 6
        anchors.leftMargin: 20
        anchors.rightMargin: 20
        clip: true
        orientation: ListView.Horizontal
        spacing: 0
        keyNavigationWraps: false
        boundsBehavior: Flickable.StopAtBounds
        snapMode: ListView.SnapToItem
        preferredHighlightBegin: (width - 320) / 2
        preferredHighlightEnd: (width + 320) / 2
        highlightRangeMode: ListView.StrictlyEnforceRange
        highlightMoveDuration: 280
        highlightMoveVelocity: -1
        maximumFlickVelocity: 1200
        cacheBuffer: 1280
        opacity: wpEntrance.opacity
        scale: wpEntrance.scale
        model: itemsModel

        Keys.onLeftPressed: root.movePrev()
        Keys.onRightPressed: root.moveNext()
        Keys.onUpPressed: root.movePrev()
        Keys.onDownPressed: root.moveNext()
        Keys.onReturnPressed: root.activateCurrentItem()
        Keys.onEnterPressed: root.activateCurrentItem()
        Keys.onTabPressed: (event) => {
            root.toggleFavoritesFilter();
            event.accepted = true;
        }
        Keys.onPressed: (event) => {
            if (event.key === Qt.Key_Backspace && searchInput.text === "" && root.isInSubfolder) {
                root.goBack();
                event.accepted = true;
            } else if (event.key === Qt.Key_Control) {
                root.favoriteCurrentItem();
                event.accepted = true;
            } else if (event.key === Qt.Key_Tab || event.key === Qt.Key_Backtab) {
                root.toggleFavoritesFilter();
                event.accepted = true;
            }
        }

        Text {
            anchors.centerIn: parent
            visible: root.showOnlyFavorites && itemsModel.count === (root.isInSubfolder ? 1 : 0) && !root.isInSubfolder
            text: I18n.tr("No favorite wallpapers yet\nPress 'Ctrl' to favorite a wallpaper")
            horizontalAlignment: Text.AlignHCenter
            font.pixelSize: 15
            color: root.primary
            opacity: 0.7
        }

        MouseArea {
            anchors.fill: parent
            propagateComposedEvents: true
            acceptedButtons: Qt.NoButton
            onWheel: function(wheel) {
                scrollAccumulator += wheel.angleDelta.y ? wheel.angleDelta.y : wheel.angleDelta.x;
                var sensitivity = 120;
                if (scrollAccumulator <= -sensitivity) {
                    root.moveNext();
                    scrollAccumulator = 0;
                } else if (scrollAccumulator >= sensitivity) {
                    root.movePrev();
                    scrollAccumulator = 0;
                }
            }
        }

        transform: Translate {
            y: (1 - wpEntrance.progress) * 16
        }

        delegate: Item {
            id: delegateRoot

            readonly property string itemType: model.entryType || "wallpaper"
            readonly property string imageUrl: model.fileUrl || ""
            readonly property string itemName: model.fileName || ""
            readonly property bool isCurrent: ListView.isCurrentItem
            readonly property real itemCenterX: x + width * 0.5
            readonly property real viewCenterX: carousel.contentX + carousel.width * 0.5
            readonly property real distSlots: Math.abs(itemCenterX - viewCenterX) / 320.0

            width: 320
            height: 240
            y: Math.max(0, (carousel.height - height) * 0.5)
            scale: Math.max(0.4, 1.0 - distSlots * 0.3)
            opacity: distSlots <= 1.0
                ? Math.max(0.0, 1.0 - distSlots * 0.4)
                : Math.max(0.0, 0.6 - (distSlots - 1.0) * 0.2)
            z: Math.round(Math.max(0, 100 - distSlots * 50))

            Item {
                id: cardWrapper

                width: 320
                height: 200
                anchors.top: parent.top
                anchors.horizontalCenter: parent.horizontalCenter

                // Wallpaper preview card
                Item {
                    anchors.fill: parent
                    visible: delegateRoot.itemType === "wallpaper"

                    Image {
                        id: originalImage

                        anchors.fill: parent
                        source: delegateRoot.itemType === "wallpaper" ? delegateRoot.imageUrl : ""
                        fillMode: Image.PreserveAspectCrop
                        sourceSize: Qt.size(Math.round(width * Screen.devicePixelRatio), Math.round(height * Screen.devicePixelRatio))
                        asynchronous: true
                        smooth: true
                        mipmap: true
                        visible: false
                    }

                    Rectangle {
                        id: imageMask

                        anchors.fill: parent
                        radius: 25
                        visible: false
                    }

                    OpacityMask {
                        anchors.fill: parent
                        source: originalImage
                        maskSource: imageMask
                    }
                }

                // Folder item (icon + name, no card background)
                Item {
                    anchors.fill: parent
                    visible: delegateRoot.itemType === "folder"

                    ColumnLayout {
                        anchors.centerIn: parent
                        width: parent.width - 24
                        spacing: 4

                        Text {
                            Layout.alignment: Qt.AlignHCenter
                            text: "folder"
                            font.family: "Material Symbols Rounded"
                            font.pixelSize: 112
                            color: delegateRoot.isCurrent ? root.primary : Qt.alpha(root.primary, 0.78)

                            Behavior on color {
                                ColorAnimation { duration: 160 }
                            }
                        }

                        Text {
                            Layout.alignment: Qt.AlignHCenter
                            Layout.fillWidth: true
                            horizontalAlignment: Text.AlignHCenter
                            text: delegateRoot.itemName
                            font.pixelSize: 16
                            font.bold: true
                            elide: Text.ElideRight
                            color: delegateRoot.isCurrent ? (Colors.cfg.textBright || "white") : Colors.cfg.text

                            Behavior on color {
                                ColorAnimation { duration: 160 }
                            }
                        }
                    }
                }

                // Back item (index 0 inside subfolders, icon + name, no card background)
                Item {
                    anchors.fill: parent
                    visible: delegateRoot.itemType === "back"

                    ColumnLayout {
                        anchors.centerIn: parent
                        width: parent.width - 24
                        spacing: 4

                        Text {
                            Layout.alignment: Qt.AlignHCenter
                            text: "arrow_back"
                            font.family: "Material Symbols Rounded"
                            font.pixelSize: 96
                            color: delegateRoot.isCurrent ? root.primary : Qt.alpha(root.primary, 0.78)

                            Behavior on color {
                                ColorAnimation { duration: 160 }
                            }
                        }

                        Text {
                            Layout.alignment: Qt.AlignHCenter
                            text: I18n.tr("Back")
                            font.pixelSize: 16
                            font.bold: true
                            color: delegateRoot.isCurrent ? (Colors.cfg.textBright || "white") : Colors.cfg.text

                            Behavior on color {
                                ColorAnimation { duration: 160 }
                            }
                        }

                        Text {
                            Layout.alignment: Qt.AlignHCenter
                            Layout.fillWidth: true
                            horizontalAlignment: Text.AlignHCenter
                            text: root.parentFolderLabel
                            font.pixelSize: 11
                            elide: Text.ElideRight
                            color: Colors.cfg.textSecondary
                            opacity: 0.85
                        }
                    }
                }

                Rectangle {
                    id: flashOverlay

                    anchors.fill: parent
                    radius: 25
                    color: root.primary
                    opacity: 0
                    z: 5
                }

                Rectangle {
                    id: checkmarkBadge

                    anchors.centerIn: parent
                    width: 52
                    height: 52
                    radius: 26
                    color: Qt.alpha(Colors.cfg.background, 0.9)
                    border.color: root.primary
                    border.width: 2
                    opacity: 0
                    scale: 0.5
                    z: 6

                    Text {
                        anchors.centerIn: parent
                        text: "󰄬"
                        font.family: "GeistMono Nerd Font Propo"
                        font.pixelSize: 26
                        color: root.primary
                    }
                }

                Rectangle {
                    id: starBadge

                    readonly property bool isFav: delegateRoot.itemType === "wallpaper" && (root.isFavorite(delegateRoot.imageUrl) || root.isFavorite(delegateRoot.itemName))

                    visible: delegateRoot.itemType === "wallpaper"
                    anchors.top: parent.top
                    anchors.right: parent.right
                    anchors.margins: 10
                    width: 32
                    height: 32
                    radius: 16
                    color: isFav ? Qt.alpha(Colors.cfg.background, 0.85) : (starMa.containsMouse ? Qt.alpha(Colors.cfg.background, 0.75) : "transparent")
                    border.color: isFav ? (Colors.cfg.warning || "#F5A97F") : Qt.alpha(Colors.cfg.text, 0.25)
                    border.width: isFav ? 1.5 : (starMa.containsMouse ? 1 : 0)
                    z: 10
                    scale: isFav ? 1 : (starMa.containsMouse ? 1.15 : 0.85)
                    opacity: (isFav || starMa.containsMouse || delegateRoot.isCurrent) ? 1 : 0

                    Text {
                        anchors.centerIn: parent
                        text: starBadge.isFav ? "󰓎" : "󰓍"
                        font.family: "Material Symbols Rounded"
                        font.pixelSize: 18
                        color: starBadge.isFav ? (Colors.cfg.warning || "#F5A97F") : Colors.cfg.text
                    }

                    MouseArea {
                        id: starMa

                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            root.toggleFavorite(delegateRoot.imageUrl);
                        }
                    }

                    Behavior on scale {
                        NumberAnimation {
                            duration: 180
                            easing.type: Easing.OutBack
                        }
                    }

                    Behavior on opacity {
                        NumberAnimation {
                            duration: 150
                        }
                    }
                }

                SequentialAnimation {
                    id: cardApplyAnim

                    ParallelAnimation {
                        NumberAnimation {
                            target: flashOverlay
                            property: "opacity"
                            from: 0.6
                            to: 0
                            duration: 400
                            easing.type: Easing.OutQuad
                        }

                        NumberAnimation {
                            target: checkmarkBadge
                            property: "opacity"
                            from: 1
                            to: 0
                            duration: 600
                            easing.type: Easing.InQuad
                        }

                        NumberAnimation {
                            target: checkmarkBadge
                            property: "scale"
                            from: 0.5
                            to: 1.2
                            duration: 250
                            easing.type: Easing.OutBack
                        }

                        SequentialAnimation {
                            NumberAnimation {
                                target: cardWrapper
                                property: "scale"
                                to: 0.94
                                duration: 100
                                easing.type: Easing.OutQuad
                            }

                            NumberAnimation {
                                target: cardWrapper
                                property: "scale"
                                to: 1.06
                                duration: 180
                                easing.type: Easing.OutBack
                            }

                            NumberAnimation {
                                target: cardWrapper
                                property: "scale"
                                to: 1
                                duration: 150
                                easing.type: Easing.InOutQuad
                            }
                        }
                    }
                }

                Connections {
                    function onAppliedWallpaperUrlChanged() {
                        if (delegateRoot.itemType === "wallpaper" && root.appliedWallpaperUrl !== "" && (root.appliedWallpaperUrl === delegateRoot.imageUrl || root.appliedWallpaperUrl.indexOf(delegateRoot.itemName) !== -1))
                            cardApplyAnim.restart();
                    }

                    target: root
                }

                Rectangle {
                    visible: delegateRoot.itemType === "wallpaper"
                    anchors.fill: parent
                    color: "transparent"
                    radius: 25
                    border.color: "light gray"
                    border.width: delegateRoot.isCurrent ? 4 : 0

                    Behavior on border.width {
                        NumberAnimation {
                            duration: 200
                        }
                    }
                }
            }

            Text {
                visible: delegateRoot.itemType === "wallpaper"
                anchors.top: cardWrapper.top
                anchors.topMargin: 12
                anchors.horizontalCenter: parent.horizontalCenter
                width: cardWrapper.width - 64
                horizontalAlignment: Text.AlignHCenter
                elide: Text.ElideRight
                text: delegateRoot.itemName
                font.pixelSize: 14
                font.bold: true
                color: delegateRoot.isCurrent ? "white" : "#a6adc8"

                Behavior on color {
                    ColorAnimation {
                        duration: 200
                    }
                }
            }

            TapHandler {
                onTapped: {
                    carousel.focus = true;
                    root.activateItemAt(index);
                }
            }
        }
    }

    Rectangle {
        id: shortcutsBar

        anchors.bottom: parent.bottom
        anchors.bottomMargin: 8
        anchors.horizontalCenter: parent.horizontalCenter
        implicitWidth: shortcutsRow.implicitWidth + 32
        height: 30
        radius: 15
        color: Qt.alpha(Colors.cfg.surfaceContainer, 0.65)
        border.color: Qt.alpha(root.primary, 0.15)
        border.width: 1

        RowLayout {
            id: shortcutsRow

            anchors.centerIn: parent
            spacing: 16

            RowLayout {
                spacing: 6

                Rectangle {
                    implicitWidth: 38
                    implicitHeight: 20
                    radius: 6
                    color: Qt.alpha(root.primary, 0.15)
                    border.color: Qt.alpha(root.primary, 0.3)
                    border.width: 1

                    RowLayout {
                        anchors.centerIn: parent
                        spacing: 2

                        Text {
                            text: "󰁍"
                            font.family: "GeistMono Nerd Font Propo"
                            font.pixelSize: 11
                            color: root.primary
                        }

                        Text {
                            text: "󰁔"
                            font.family: "GeistMono Nerd Font Propo"
                            font.pixelSize: 11
                            color: root.primary
                        }
                    }
                }

                Text {
                    text: I18n.tr("Navigate")
                    font.pixelSize: 11
                    color: Colors.cfg.textSecondary
                }
            }

            RowLayout {
                spacing: 6

                Rectangle {
                    implicitWidth: 26
                    implicitHeight: 20
                    radius: 6
                    color: Qt.alpha(root.primary, 0.15)
                    border.color: Qt.alpha(root.primary, 0.3)
                    border.width: 1

                    Text {
                        anchors.centerIn: parent
                        text: "󰌑"
                        font.family: "GeistMono Nerd Font Propo"
                        font.pixelSize: 12
                        color: root.primary
                    }
                }

                Text {
                    text: {
                        var idx = carousel.currentIndex;
                        if (idx >= 0 && idx < itemsModel.count) {
                            var it = itemsModel.get(idx);
                            if (it && it.entryType === "back")
                                return I18n.tr("Back");
                            if (it && it.entryType === "folder")
                                return I18n.tr("Open");
                        }
                        return I18n.tr("Apply");
                    }
                    font.pixelSize: 11
                    color: Colors.cfg.textSecondary
                }
            }

            RowLayout {
                spacing: 6

                Rectangle {
                    implicitWidth: 32
                    implicitHeight: 20
                    radius: 6
                    color: Qt.alpha(root.primary, 0.15)
                    border.color: Qt.alpha(root.primary, 0.3)
                    border.width: 1

                    Text {
                        anchors.centerIn: parent
                        text: "Ctrl"
                        font.pixelSize: 10
                        font.bold: true
                        color: root.primary
                    }
                }

                RowLayout {
                    spacing: 4

                    Text {
                        text: "󰓎"
                        font.family: "Material Symbols Rounded"
                        font.pixelSize: 13
                        color: Colors.cfg.warning || "#F5A97F"
                    }

                    Text {
                        text: I18n.tr("Favorite")
                        font.pixelSize: 11
                        color: Colors.cfg.textSecondary
                    }
                }
            }

            Item {
                implicitWidth: tabRow.implicitWidth
                implicitHeight: 20

                RowLayout {
                    id: tabRow

                    anchors.fill: parent
                    spacing: 6

                    Rectangle {
                        implicitWidth: 34
                        implicitHeight: 20
                        radius: 6
                        color: root.showOnlyFavorites ? root.primary : Qt.alpha(root.primary, 0.15)
                        border.color: root.showOnlyFavorites ? root.primary : Qt.alpha(root.primary, 0.3)
                        border.width: 1

                        Text {
                            anchors.centerIn: parent
                            text: "Tab"
                            font.pixelSize: 10
                            font.bold: true
                            color: root.showOnlyFavorites ? Colors.cfg.on_primary : root.primary
                        }
                    }

                    RowLayout {
                        spacing: 4

                        Text {
                            text: "󰓎"
                            font.family: "Material Symbols Rounded"
                            font.pixelSize: 12
                            color: root.showOnlyFavorites ? root.primary : Colors.cfg.textSecondary
                        }

                        Text {
                            text: root.showOnlyFavorites ? I18n.tr("Favorites (Active)") : I18n.tr("Filter Favorites")
                            font.pixelSize: 11
                            font.bold: root.showOnlyFavorites
                            color: root.showOnlyFavorites ? root.primary : Colors.cfg.textSecondary
                        }
                    }
                }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.toggleFavoritesFilter()
                }
            }

            RowLayout {
                spacing: 6

                Rectangle {
                    implicitWidth: 28
                    implicitHeight: 20
                    radius: 6
                    color: Qt.alpha(root.primary, 0.15)
                    border.color: Qt.alpha(root.primary, 0.3)
                    border.width: 1

                    Text {
                        anchors.centerIn: parent
                        text: "Esc"
                        font.pixelSize: 10
                        font.bold: true
                        color: root.primary
                    }
                }

                Text {
                    text: I18n.tr("Close")
                    font.pixelSize: 11
                    color: Colors.cfg.textSecondary
                }
            }
        }
    }
}
