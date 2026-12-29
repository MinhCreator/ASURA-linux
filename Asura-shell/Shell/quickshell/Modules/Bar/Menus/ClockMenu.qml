import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import qs.Animations
import qs.Asura
import qs.Services

Item {
    id: root

    property color primary: Colors.cfg.primary
    property color secondary: Colors.cfg.secondary
    property color background: Colors.m3Surface
    property color surfaceContainer: Colors.m3SurfaceContainer
    property color surfaceContainerHigh: Colors.m3SurfaceContainerHigh
    property color on_primary: Colors.cfg.on_primary
    property color textColor: Colors.cfg.textBright
    property color textSecondary: Colors.cfg.textSecondary
    property color borderColor: Colors.cfg.outlineVariant
    property color errorColor: Colors.cfg.error

    readonly property bool clock24h: (Config.cfg && Config.cfg.clock24h !== undefined) ? Config.cfg.clock24h : false
    readonly property bool weekStartsOnMonday: Boolean(Config.cfg && Config.cfg.weekStartsOnMonday)
    readonly property var configuredClocks: (Config.cfg && Array.isArray(Config.cfg.clockWorldClocks))
        ? Config.cfg.clockWorldClocks
        : []
    readonly property bool showWorldClocksCard: configuredClocks.length > 0 || addingClock

    property var now: new Date()
    property int displayedYear: now.getFullYear()
    property int displayedMonth: now.getMonth()
    property int selectedYear: now.getFullYear()
    property int selectedMonth: now.getMonth()
    property int selectedDay: now.getDate()

    property bool addingClock: false
    property string clockSearchQuery: ""
    property var tzOffsets: ({})
    property string _tzStdoutBuf: ""

    readonly property var monthNames: I18n.monthNames
    readonly property var shortMonthNames: I18n.shortMonthNames
    readonly property var weekHeaders: I18n.weekDayInitials(weekStartsOnMonday)

    readonly property var worldClockCatalog: [
        { "tz": "UTC", "label": "UTC", "region": "Coordinated Universal Time", "fallback": 0 },
        { "tz": "America/Sao_Paulo", "label": "São Paulo", "region": "Brazil", "fallback": -180 },
        { "tz": "America/Buenos_Aires", "label": "Buenos Aires", "region": "Argentina", "fallback": -180 },
        { "tz": "America/Santiago", "label": "Santiago", "region": "Chile", "fallback": -240 },
        { "tz": "America/Bogota", "label": "Bogotá", "region": "Colombia", "fallback": -300 },
        { "tz": "America/Lima", "label": "Lima", "region": "Peru", "fallback": -300 },
        { "tz": "America/Mexico_City", "label": "Mexico City", "region": "Mexico", "fallback": -360 },
        { "tz": "America/New_York", "label": "New York", "region": "United States", "fallback": -300 },
        { "tz": "America/Chicago", "label": "Chicago", "region": "United States", "fallback": -360 },
        { "tz": "America/Denver", "label": "Denver", "region": "United States", "fallback": -420 },
        { "tz": "America/Los_Angeles", "label": "Los Angeles", "region": "United States", "fallback": -480 },
        { "tz": "America/Toronto", "label": "Toronto", "region": "Canada", "fallback": -300 },
        { "tz": "America/Vancouver", "label": "Vancouver", "region": "Canada", "fallback": -480 },
        { "tz": "Europe/London", "label": "London", "region": "United Kingdom", "fallback": 0 },
        { "tz": "Europe/Lisbon", "label": "Lisbon", "region": "Portugal", "fallback": 0 },
        { "tz": "Europe/Madrid", "label": "Madrid", "region": "Spain", "fallback": 60 },
        { "tz": "Europe/Paris", "label": "Paris", "region": "France", "fallback": 60 },
        { "tz": "Europe/Berlin", "label": "Berlin", "region": "Germany", "fallback": 60 },
        { "tz": "Europe/Rome", "label": "Rome", "region": "Italy", "fallback": 60 },
        { "tz": "Europe/Amsterdam", "label": "Amsterdam", "region": "Netherlands", "fallback": 60 },
        { "tz": "Europe/Zurich", "label": "Zurich", "region": "Switzerland", "fallback": 60 },
        { "tz": "Europe/Stockholm", "label": "Stockholm", "region": "Sweden", "fallback": 60 },
        { "tz": "Europe/Warsaw", "label": "Warsaw", "region": "Poland", "fallback": 60 },
        { "tz": "Europe/Athens", "label": "Athens", "region": "Greece", "fallback": 120 },
        { "tz": "Europe/Istanbul", "label": "Istanbul", "region": "Turkey", "fallback": 180 },
        { "tz": "Europe/Moscow", "label": "Moscow", "region": "Russia", "fallback": 180 },
        { "tz": "Africa/Cairo", "label": "Cairo", "region": "Egypt", "fallback": 120 },
        { "tz": "Africa/Johannesburg", "label": "Johannesburg", "region": "South Africa", "fallback": 120 },
        { "tz": "Asia/Dubai", "label": "Dubai", "region": "UAE", "fallback": 240 },
        { "tz": "Asia/Kolkata", "label": "Mumbai", "region": "India", "fallback": 330 },
        { "tz": "Asia/Bangkok", "label": "Bangkok", "region": "Thailand", "fallback": 420 },
        { "tz": "Asia/Singapore", "label": "Singapore", "region": "Singapore", "fallback": 480 },
        { "tz": "Asia/Hong_Kong", "label": "Hong Kong", "region": "China", "fallback": 480 },
        { "tz": "Asia/Shanghai", "label": "Shanghai", "region": "China", "fallback": 480 },
        { "tz": "Asia/Seoul", "label": "Seoul", "region": "South Korea", "fallback": 540 },
        { "tz": "Asia/Tokyo", "label": "Tokyo", "region": "Japan", "fallback": 540 },
        { "tz": "Australia/Sydney", "label": "Sydney", "region": "Australia", "fallback": 600 },
        { "tz": "Pacific/Auckland", "label": "Auckland", "region": "New Zealand", "fallback": 720 }
    ]

    readonly property bool isViewingToday: selectedYear === now.getFullYear()
        && selectedMonth === now.getMonth()
        && selectedDay === now.getDate()
        && displayedYear === now.getFullYear()
        && displayedMonth === now.getMonth()

    readonly property var calendarCells: buildCalendarCells(displayedYear, displayedMonth, weekStartsOnMonday, now)

    readonly property var selectedDayTasks: (TaskService.allTasks.length >= 0)
        ? TaskService.getTasksForDate(selectedYear, selectedMonth, selectedDay)
        : []

    readonly property int selectedDayPendingCount: {
        var count = 0;
        var list = selectedDayTasks;
        for (var i = 0; i < list.length; i++) {
            if (!list[i].done)
                count++;
        }
        return count;
    }

    readonly property string selectedDateLabel: {
        if (selectedYear === now.getFullYear() && selectedMonth === now.getMonth() && selectedDay === now.getDate())
            return I18n.tr("Today's Agenda");
        var d = new Date(selectedYear, selectedMonth, selectedDay);
        return I18n.formatDate(d, "ddd, dd MMM");
    }

    readonly property var filteredCatalog: {
        var q = clockSearchQuery.trim().toLowerCase();
        if (q.length === 0)
            return worldClockCatalog;
        var out = [];
        for (var i = 0; i < worldClockCatalog.length; i++) {
            var item = worldClockCatalog[i];
            if (item.label.toLowerCase().indexOf(q) !== -1
                || item.region.toLowerCase().indexOf(q) !== -1
                || item.tz.toLowerCase().indexOf(q) !== -1) {
                out.push(item);
            }
        }
        return out;
    }

    implicitWidth: 360
    implicitHeight: root.showWorldClocksCard ? 586 : 468
    clip: true

    function buildCalendarCells(year, month, mondayFirst, refNow) {
        var cells = [];
        var firstDay = new Date(year, month, 1);
        var startDow = firstDay.getDay();
        if (mondayFirst)
            startDow = (startDow + 6) % 7;

        var daysInMonth = new Date(year, month + 1, 0).getDate();
        var prevMonthDate = new Date(year, month, 0);
        var daysInPrevMonth = prevMonthDate.getDate();
        var prevYear = prevMonthDate.getFullYear();
        var prevMonth = prevMonthDate.getMonth();

        var nextMonthDate = new Date(year, month + 1, 1);
        var nextYear = nextMonthDate.getFullYear();
        var nextMonth = nextMonthDate.getMonth();

        var tY = refNow.getFullYear();
        var tM = refNow.getMonth();
        var tD = refNow.getDate();

        for (var i = 0; i < 42; i++) {
            var cY, cM, cD, inM;
            if (i < startDow) {
                cY = prevYear;
                cM = prevMonth;
                cD = daysInPrevMonth - startDow + 1 + i;
                inM = false;
            } else if (i < startDow + daysInMonth) {
                cY = year;
                cM = month;
                cD = i - startDow + 1;
                inM = true;
            } else {
                cY = nextYear;
                cM = nextMonth;
                cD = i - (startDow + daysInMonth) + 1;
                inM = false;
            }
            cells.push({
                "year": cY,
                "month": cM,
                "day": cD,
                "inMonth": inM,
                "isToday": (cY === tY && cM === tM && cD === tD)
            });
        }
        return cells;
    }

    function goToToday() {
        var d = new Date();
        now = d;
        displayedYear = d.getFullYear();
        displayedMonth = d.getMonth();
        selectedYear = d.getFullYear();
        selectedMonth = d.getMonth();
        selectedDay = d.getDate();
    }

    function stepMonth(delta) {
        var d = new Date(displayedYear, displayedMonth + delta, 1);
        displayedYear = d.getFullYear();
        displayedMonth = d.getMonth();
    }

    function selectCell(cell) {
        selectedYear = cell.year;
        selectedMonth = cell.month;
        selectedDay = cell.day;
        if (!cell.inMonth) {
            displayedYear = cell.year;
            displayedMonth = cell.month;
        }
    }

    function submitQuickTask() {
        var title = quickTaskInput.text.trim();
        if (title.length === 0)
            return;
        var dateKey = TaskService.formatDateKey(selectedYear, selectedMonth, selectedDay);
        TaskService.addTask(title, dateKey, "", "", false, "none");
        quickTaskInput.text = "";
    }

    function hasWorldClock(tz) {
        var list = configuredClocks;
        for (var i = 0; i < list.length; i++) {
            if (list[i] && list[i].tz === tz)
                return true;
        }
        return false;
    }

    function toggleWorldClock(entry) {
        var list = configuredClocks.slice();
        var idx = -1;
        for (var i = 0; i < list.length; i++) {
            if (list[i] && list[i].tz === entry.tz) {
                idx = i;
                break;
            }
        }
        if (idx >= 0) {
            list.splice(idx, 1);
        } else {
            list.push({ "tz": entry.tz, "label": entry.label });
        }
        Config.cfg.clockWorldClocks = list;
        Config.save();
        refreshTimezoneOffsets();
    }

    function removeWorldClock(tz) {
        var list = configuredClocks.slice();
        var next = [];
        for (var i = 0; i < list.length; i++) {
            if (list[i] && list[i].tz !== tz)
                next.push(list[i]);
        }
        Config.cfg.clockWorldClocks = next;
        Config.save();
    }

    function findFallbackOffset(tz) {
        for (var i = 0; i < worldClockCatalog.length; i++) {
            if (worldClockCatalog[i].tz === tz)
                return worldClockCatalog[i].fallback;
        }
        return 0;
    }

    function computeWorldClockInfo(tz, refNow) {
        var localOffsetMin = -refNow.getTimezoneOffset();
        var targetOffsetMin = (tzOffsets && tzOffsets[tz] !== undefined)
            ? tzOffsets[tz]
            : findFallbackOffset(tz);
        var diffMin = targetOffsetMin - localOffsetMin;
        var targetDate = new Date(refNow.getTime() + diffMin * 60000);

        var timeText = Qt.formatTime(targetDate, root.clock24h ? "HH:mm" : "hh:mm AP");

        var localDayVal = Date.UTC(refNow.getFullYear(), refNow.getMonth(), refNow.getDate());
        var targetDayVal = Date.UTC(targetDate.getFullYear(), targetDate.getMonth(), targetDate.getDate());
        var dayDiff = Math.round((targetDayVal - localDayVal) / 86400000);
        var dayBadge = dayDiff > 0 ? "+1d" : (dayDiff < 0 ? "-1d" : "");

        var offsetText = I18n.tr("Local");
        if (diffMin !== 0) {
            var sign = diffMin > 0 ? "+" : "-";
            var absMin = Math.abs(diffMin);
            var hrs = Math.floor(absMin / 60);
            var rem = absMin % 60;
            offsetText = rem > 0
                ? (sign + hrs + ":" + (rem < 10 ? "0" : "") + rem)
                : (sign + hrs + "h");
        }

        return {
            "timeText": timeText,
            "offsetText": offsetText,
            "dayBadge": dayBadge
        };
    }

    function refreshTimezoneOffsets() {
        var list = configuredClocks;
        if (!list || list.length === 0)
            return;
        var tzArgs = [];
        for (var i = 0; i < list.length; i++) {
            if (list[i] && list[i].tz)
                tzArgs.push(list[i].tz);
        }
        if (tzArgs.length === 0)
            return;

        var pyScript = "import json,sys\nfrom datetime import datetime\nfrom zoneinfo import ZoneInfo\n"
            + "now=datetime.now().astimezone()\nout={}\n"
            + "for tz in sys.argv[1:]:\n"
            + "  try:\n"
            + "    off=now.astimezone(ZoneInfo(tz)).utcoffset()\n"
            + "    out[tz]=int(off.total_seconds()//60) if off is not None else 0\n"
            + "  except Exception:\n"
            + "    pass\n"
            + "print(json.dumps(out))";

        var cmd = ["python3", "-c", pyScript].concat(tzArgs);
        root._tzStdoutBuf = "";
        tzOffsetProc.running = false;
        tzOffsetProc.command = cmd;
        tzOffsetProc.running = true;
    }

    onVisibleChanged: {
        if (visible) {
            addingClock = false;
            clockSearchQuery = "";
            goToToday();
            refreshTimezoneOffsets();
        }
    }

    Process {
        id: tzOffsetProc

        stdout: SplitParser {
            onRead: (data) => {
                root._tzStdoutBuf += data;
            }
        }
        onExited: (exitCode) => {
            if (exitCode !== 0 || root._tzStdoutBuf.trim().length === 0)
                return;
            try {
                var parsed = JSON.parse(root._tzStdoutBuf.trim());
                if (parsed && typeof parsed === "object")
                    root.tzOffsets = parsed;
            } catch (e) {
            }
        }
    }

    Timer {
        interval: 1000
        running: root.visible
        repeat: true
        onTriggered: {
            var d = new Date();
            if (d.getMinutes() !== root.now.getMinutes() || d.getDate() !== root.now.getDate())
                root.now = d;
        }
    }

    MenuEntrance {
        id: clockEntrance

        active: root.visible
        duration: 0
        startOffsetY: 0
        startScale: 1.0
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 14
        spacing: 10
        opacity: clockEntrance.opacity

        transform: Translate {
            y: clockEntrance.offsetY
        }

        // 1. Header: Full Date + Live Time + Today button
        RowLayout {
            Layout.fillWidth: true
            Layout.preferredHeight: 36
            spacing: 8

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 1

                Text {
                    text: I18n.formatDate(root.now, "dddd, dd MMM")
                    font.family: "Google Sans"
                    font.pixelSize: 15
                    font.weight: Font.DemiBold
                    color: root.textColor
                    elide: Text.ElideRight
                    Layout.fillWidth: true
                }

                Text {
                    text: Qt.formatTime(root.now, root.clock24h ? "HH:mm" : "hh:mm AP")
                        + " • " + root.now.getFullYear()
                    font.family: "Google Sans"
                    font.pixelSize: 11
                    font.weight: Font.Medium
                    color: root.textSecondary
                }
            }

            Rectangle {
                visible: !root.isViewingToday
                implicitWidth: todayLabel.implicitWidth + 16
                implicitHeight: 24
                radius: 12
                color: todayMa.containsMouse ? Qt.alpha(root.primary, 0.24) : Qt.alpha(root.primary, 0.14)

                Text {
                    id: todayLabel

                    anchors.centerIn: parent
                    text: I18n.tr("Today")
                    font.family: "Google Sans"
                    font.pixelSize: 11
                    font.weight: Font.DemiBold
                    color: root.primary
                }

                MouseArea {
                    id: todayMa

                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.goToToday()
                }
            }

            Rectangle {
                implicitWidth: 26
                implicitHeight: 26
                radius: 8
                color: {
                    if (root.addingClock)
                        return Qt.alpha(root.primary, 0.2);
                    if (globeMa.containsMouse)
                        return root.surfaceContainerHigh;
                    return "transparent";
                }

                Text {
                    anchors.centerIn: parent
                    text: "public"
                    font.family: "Material Symbols Rounded"
                    font.pixelSize: 16
                    color: (root.addingClock || root.configuredClocks.length > 0) ? root.primary : root.textSecondary
                }

                MouseArea {
                    id: globeMa

                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        root.addingClock = !root.addingClock;
                        root.clockSearchQuery = "";
                        if (root.addingClock)
                            Qt.callLater(function() { clockSearchInput.forceActiveFocus(); });
                    }
                }
            }
        }

        // 2. Interactive Month Calendar Card
        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: 222
            radius: 14
            color: root.surfaceContainer

            ColumnLayout {
                id: calColumn

                anchors.fill: parent
                anchors.margins: 10
                spacing: 4

                RowLayout {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 26
                    spacing: 4

                    Text {
                        text: root.monthNames[root.displayedMonth] + " " + root.displayedYear
                        font.family: "Google Sans"
                        font.pixelSize: 13
                        font.weight: Font.DemiBold
                        color: root.textColor
                        Layout.leftMargin: 4
                        Layout.fillWidth: true
                    }

                    Rectangle {
                        implicitWidth: 26
                        implicitHeight: 26
                        radius: 8
                        color: prevMa.containsMouse ? root.surfaceContainerHigh : "transparent"

                        Text {
                            anchors.centerIn: parent
                            text: "chevron_left"
                            font.family: "Material Symbols Rounded"
                            font.pixelSize: 18
                            color: root.textColor
                        }

                        MouseArea {
                            id: prevMa

                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.stepMonth(-1)
                        }
                    }

                    Rectangle {
                        implicitWidth: 26
                        implicitHeight: 26
                        radius: 8
                        color: nextMa.containsMouse ? root.surfaceContainerHigh : "transparent"

                        Text {
                            anchors.centerIn: parent
                            text: "chevron_right"
                            font.family: "Material Symbols Rounded"
                            font.pixelSize: 18
                            color: root.textColor
                        }

                        MouseArea {
                            id: nextMa

                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.stepMonth(1)
                        }
                    }
                }

                // Weekday headers
                GridLayout {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 16
                    columns: 7
                    uniformCellWidths: true
                    rowSpacing: 0
                    columnSpacing: 2

                    Repeater {
                        model: root.weekHeaders

                        Text {
                            required property string modelData
                            Layout.fillWidth: true
                            Layout.preferredWidth: 0
                            Layout.preferredHeight: 16
                            text: modelData
                            font.family: "Google Sans"
                            font.pixelSize: 10
                            font.weight: Font.DemiBold
                            color: root.textSecondary
                            horizontalAlignment: Text.AlignHCenter
                            verticalAlignment: Text.AlignVCenter
                        }
                    }
                }

                // 6x7 Day grid
                GridLayout {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    columns: 7
                    uniformCellWidths: true
                    rowSpacing: 2
                    columnSpacing: 2

                    Repeater {
                        model: root.calendarCells

                        delegate: Rectangle {
                            id: dayCell

                            required property var modelData
                            readonly property bool isSelected: modelData.year === root.selectedYear
                                && modelData.month === root.selectedMonth
                                && modelData.day === root.selectedDay
                            readonly property bool hasPending: (TaskService.allTasks.length >= 0)
                                && TaskService.hasPendingTasksOnDate(modelData.year, modelData.month, modelData.day)
                            readonly property bool hasAnyTask: (TaskService.allTasks.length >= 0)
                                && TaskService.hasTasksOnDate(modelData.year, modelData.month, modelData.day)

                            Layout.fillWidth: true
                            Layout.preferredWidth: 0
                            Layout.preferredHeight: 23
                            radius: 7
                            color: {
                                if (modelData.isToday)
                                    return root.primary;
                                if (isSelected)
                                    return root.surfaceContainerHigh;
                                if (cellMa.containsMouse)
                                    return Qt.alpha(root.surfaceContainerHigh, 0.7);
                                return "transparent";
                            }
                            border.width: (isSelected && !modelData.isToday) ? 1 : 0
                            border.color: Qt.alpha(root.primary, 0.65)

                            Text {
                                anchors.centerIn: parent
                                anchors.verticalCenterOffset: dayCell.hasAnyTask ? -2 : 0
                                text: modelData.day
                                font.family: "Google Sans"
                                font.pixelSize: 11
                                font.weight: (modelData.isToday || dayCell.isSelected) ? Font.Bold : Font.Medium
                                color: {
                                    if (modelData.isToday)
                                        return root.on_primary;
                                    if (!modelData.inMonth)
                                        return Qt.alpha(root.textSecondary, 0.45);
                                    return root.textColor;
                                }
                            }

                            Rectangle {
                                visible: dayCell.hasAnyTask
                                anchors.horizontalCenter: parent.horizontalCenter
                                anchors.bottom: parent.bottom
                                anchors.bottomMargin: 2
                                width: 4
                                height: 4
                                radius: 2
                                color: {
                                    if (modelData.isToday)
                                        return root.on_primary;
                                    return dayCell.hasPending
                                        ? root.primary
                                        : Qt.alpha(root.textSecondary, 0.55);
                                }
                            }

                            MouseArea {
                                id: cellMa

                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: root.selectCell(modelData)
                            }
                        }
                    }
                }
            }
        }

        // 3. Selected Day Agenda (TaskService)
        Rectangle {
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.minimumHeight: 112
            radius: 14
            color: root.surfaceContainer

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 10
                spacing: 6

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 6

                    Text {
                        text: root.selectedDateLabel
                        font.family: "Google Sans"
                        font.pixelSize: 12
                        font.weight: Font.DemiBold
                        color: root.textColor
                        Layout.fillWidth: true
                        elide: Text.ElideRight
                    }

                    Rectangle {
                        visible: root.selectedDayPendingCount > 0
                        implicitWidth: Math.max(18, pendingCountText.implicitWidth + 10)
                        implicitHeight: 18
                        radius: 9
                        color: Qt.alpha(root.primary, 0.16)

                        Text {
                            id: pendingCountText

                            anchors.centerIn: parent
                            text: root.selectedDayPendingCount
                            font.family: "Google Sans"
                            font.pixelSize: 10
                            font.weight: Font.Bold
                            color: root.primary
                        }
                    }
                }

                Item {
                    Layout.fillWidth: true
                    Layout.fillHeight: true

                    Text {
                        visible: root.selectedDayTasks.length === 0
                        anchors.centerIn: parent
                        text: I18n.tr("No tasks for this day")
                        font.family: "Google Sans"
                        font.pixelSize: 11
                        color: Qt.alpha(root.textSecondary, 0.75)
                    }

                    ListView {
                        id: agendaList

                        visible: root.selectedDayTasks.length > 0
                        anchors.fill: parent
                        clip: true
                        spacing: 4
                        boundsBehavior: Flickable.StopAtBounds
                        model: root.selectedDayTasks

                        delegate: Rectangle {
                            id: taskRow

                            required property var modelData
                            readonly property bool isDone: Boolean(modelData.done)

                            width: agendaList.width
                            height: 26
                            radius: 8
                            color: rowHover.hovered ? root.surfaceContainerHigh : "transparent"

                            HoverHandler {
                                id: rowHover
                            }

                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: 6
                                anchors.rightMargin: 4
                                spacing: 6

                                Rectangle {
                                    implicitWidth: 16
                                    implicitHeight: 16
                                    radius: 5
                                    color: taskRow.isDone ? root.primary : "transparent"
                                    border.width: taskRow.isDone ? 0 : 1.5
                                    border.color: (modelData.priority && modelData.priority !== "none")
                                        ? TaskService.getPriorityColor(modelData.priority)
                                        : Qt.alpha(root.textSecondary, 0.7)

                                    Text {
                                        visible: taskRow.isDone
                                        anchors.centerIn: parent
                                        text: "check"
                                        font.family: "Material Symbols Rounded"
                                        font.pixelSize: 12
                                        color: root.on_primary
                                    }

                                    MouseArea {
                                        anchors.fill: parent
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: TaskService.toggleTask(modelData.id)
                                    }
                                }

                                Text {
                                    Layout.fillWidth: true
                                    text: modelData.text || ""
                                    font.family: "Google Sans"
                                    font.pixelSize: 12
                                    font.strikeout: taskRow.isDone
                                    color: taskRow.isDone ? Qt.alpha(root.textSecondary, 0.6) : root.textColor
                                    elide: Text.ElideRight

                                    MouseArea {
                                        anchors.fill: parent
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: TaskService.toggleTask(modelData.id)
                                    }
                                }

                                Text {
                                    visible: Boolean(modelData.startTime && modelData.startTime.length > 0)
                                    text: visible ? TaskService.formatDisplayTime(modelData.startTime) : ""
                                    font.family: "Google Sans"
                                    font.pixelSize: 10
                                    color: root.textSecondary
                                }

                                Rectangle {
                                    visible: rowHover.hovered
                                    implicitWidth: 20
                                    implicitHeight: 20
                                    radius: 6
                                    color: delTaskMa.containsMouse ? Qt.alpha(root.errorColor, 0.16) : "transparent"

                                    Text {
                                        anchors.centerIn: parent
                                        text: "close"
                                        font.family: "Material Symbols Rounded"
                                        font.pixelSize: 13
                                        color: delTaskMa.containsMouse ? root.errorColor : root.textSecondary
                                    }

                                    MouseArea {
                                        id: delTaskMa

                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: TaskService.removeTask(modelData.id)
                                    }
                                }
                            }
                        }
                    }
                }

                // Inline Quick-Add Task Input
                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: 28
                    radius: 9
                    color: root.surfaceContainerHigh
                    border.width: quickTaskInput.activeFocus ? 1 : 0
                    border.color: Qt.alpha(root.primary, 0.7)

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 8
                        anchors.rightMargin: 4
                        spacing: 6

                        Item {
                            Layout.fillWidth: true
                            Layout.fillHeight: true

                            Text {
                                visible: quickTaskInput.text.length === 0
                                anchors.verticalCenter: parent.verticalCenter
                                anchors.left: parent.left
                                text: I18n.tr("Add task for this day...")
                                font.family: "Google Sans"
                                font.pixelSize: 11
                                color: Qt.alpha(root.textSecondary, 0.7)
                            }

                            TextInput {
                                id: quickTaskInput

                                anchors.fill: parent
                                verticalAlignment: TextInput.AlignVCenter
                                font.family: "Google Sans"
                                font.pixelSize: 12
                                color: root.textColor
                                selectionColor: Qt.alpha(root.primary, 0.35)
                                clip: true
                                onAccepted: root.submitQuickTask()
                            }
                        }

                        Rectangle {
                            implicitWidth: 20
                            implicitHeight: 20
                            radius: 6
                            color: addTaskMa.containsMouse ? Qt.alpha(root.primary, 0.22) : "transparent"

                            Text {
                                anchors.centerIn: parent
                                text: "add"
                                font.family: "Material Symbols Rounded"
                                font.pixelSize: 15
                                color: quickTaskInput.text.trim().length > 0 ? root.primary : root.textSecondary
                            }

                            MouseArea {
                                id: addTaskMa

                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: root.submitQuickTask()
                            }
                        }
                    }
                }
            }
        }

        // 4. World Clocks Card (List + Inline City Picker)
        Rectangle {
            visible: root.showWorldClocksCard
            Layout.fillWidth: true
            Layout.preferredHeight: 122
            radius: 14
            color: root.surfaceContainer

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 10
                spacing: 6

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 6

                    Text {
                        text: root.addingClock ? I18n.tr("Add World Clock") : I18n.tr("World Clocks")
                        font.family: "Google Sans"
                        font.pixelSize: 12
                        font.weight: Font.DemiBold
                        color: root.textColor
                        Layout.fillWidth: true
                    }

                    Rectangle {
                        implicitWidth: 22
                        implicitHeight: 22
                        radius: 7
                        color: togglePickerMa.containsMouse ? root.surfaceContainerHigh : "transparent"

                        Text {
                            anchors.centerIn: parent
                            text: root.addingClock ? "close" : "add"
                            font.family: "Material Symbols Rounded"
                            font.pixelSize: 15
                            color: root.addingClock ? root.primary : root.textSecondary
                        }

                        MouseArea {
                            id: togglePickerMa

                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                root.addingClock = !root.addingClock;
                                root.clockSearchQuery = "";
                                if (root.addingClock)
                                    Qt.callLater(function() { clockSearchInput.forceActiveFocus(); });
                            }
                        }
                    }
                }

                // Mode A: Configured World Clocks List
                Item {
                    visible: !root.addingClock
                    Layout.fillWidth: true
                    Layout.fillHeight: true

                    Text {
                        visible: root.configuredClocks.length === 0
                        anchors.centerIn: parent
                        text: I18n.tr("Click + to add a timezone")
                        font.family: "Google Sans"
                        font.pixelSize: 11
                        color: Qt.alpha(root.textSecondary, 0.75)
                    }

                    ListView {
                        id: worldClockList

                        visible: root.configuredClocks.length > 0
                        anchors.fill: parent
                        clip: true
                        spacing: 2
                        boundsBehavior: Flickable.StopAtBounds
                        model: root.configuredClocks

                        delegate: Rectangle {
                            id: wcRow

                            required property var modelData
                            readonly property var info: root.computeWorldClockInfo(modelData.tz, root.now)

                            width: worldClockList.width
                            height: 22
                            radius: 7
                            color: wcHover.hovered ? root.surfaceContainerHigh : "transparent"

                            HoverHandler {
                                id: wcHover
                            }

                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: 6
                                anchors.rightMargin: 4
                                spacing: 6

                                Text {
                                    text: modelData.label || modelData.tz
                                    font.family: "Google Sans"
                                    font.pixelSize: 12
                                    font.weight: Font.Medium
                                    color: root.textColor
                                    elide: Text.ElideRight
                                    Layout.fillWidth: true
                                }

                                Text {
                                    text: wcRow.info.offsetText
                                        + (wcRow.info.dayBadge.length > 0 ? (" " + wcRow.info.dayBadge) : "")
                                    font.family: "Google Sans"
                                    font.pixelSize: 10
                                    color: root.textSecondary
                                }

                                Text {
                                    text: wcRow.info.timeText
                                    font.family: "Google Sans"
                                    font.pixelSize: 12
                                    font.weight: Font.DemiBold
                                    color: root.primary
                                }

                                Rectangle {
                                    visible: wcHover.hovered
                                    implicitWidth: 18
                                    implicitHeight: 18
                                    radius: 5
                                    color: rmClockMa.containsMouse ? Qt.alpha(root.errorColor, 0.16) : "transparent"

                                    Text {
                                        anchors.centerIn: parent
                                        text: "close"
                                        font.family: "Material Symbols Rounded"
                                        font.pixelSize: 12
                                        color: rmClockMa.containsMouse ? root.errorColor : root.textSecondary
                                    }

                                    MouseArea {
                                        id: rmClockMa

                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: root.removeWorldClock(modelData.tz)
                                    }
                                }
                            }
                        }
                    }
                }

                // Mode B: Inline City / Timezone Picker
                ColumnLayout {
                    visible: root.addingClock
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    spacing: 4

                    Rectangle {
                        Layout.fillWidth: true
                        implicitHeight: 24
                        radius: 8
                        color: root.surfaceContainerHigh

                        Item {
                            anchors.fill: parent
                            anchors.leftMargin: 8
                            anchors.rightMargin: 8

                            Text {
                                visible: clockSearchInput.text.length === 0
                                anchors.verticalCenter: parent.verticalCenter
                                anchors.left: parent.left
                                text: I18n.tr("Search city or region...")
                                font.family: "Google Sans"
                                font.pixelSize: 11
                                color: Qt.alpha(root.textSecondary, 0.7)
                            }

                            TextInput {
                                id: clockSearchInput

                                anchors.fill: parent
                                verticalAlignment: TextInput.AlignVCenter
                                font.family: "Google Sans"
                                font.pixelSize: 11
                                color: root.textColor
                                selectionColor: Qt.alpha(root.primary, 0.35)
                                clip: true
                                onTextChanged: root.clockSearchQuery = text
                            }
                        }
                    }

                    ListView {
                        id: catalogList

                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        clip: true
                        spacing: 2
                        boundsBehavior: Flickable.StopAtBounds
                        model: root.filteredCatalog

                        delegate: Rectangle {
                            id: catRow

                            required property var modelData
                            readonly property bool isAdded: root.hasWorldClock(modelData.tz)

                            width: catalogList.width
                            height: 22
                            radius: 6
                            color: catMa.containsMouse ? root.surfaceContainerHigh : "transparent"

                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: 6
                                anchors.rightMargin: 6
                                spacing: 6

                                Text {
                                    text: modelData.label
                                    font.family: "Google Sans"
                                    font.pixelSize: 11
                                    font.weight: catRow.isAdded ? Font.DemiBold : Font.Normal
                                    color: catRow.isAdded ? root.primary : root.textColor
                                }

                                Text {
                                    text: modelData.region
                                    font.family: "Google Sans"
                                    font.pixelSize: 10
                                    color: root.textSecondary
                                    elide: Text.ElideRight
                                    Layout.fillWidth: true
                                }

                                Text {
                                    text: catRow.isAdded ? "check" : "add"
                                    font.family: "Material Symbols Rounded"
                                    font.pixelSize: 13
                                    color: catRow.isAdded ? root.primary : root.textSecondary
                                }
                            }

                            MouseArea {
                                id: catMa

                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: root.toggleWorldClock(modelData)
                            }
                        }
                    }
                }
            }
        }
    }
}
