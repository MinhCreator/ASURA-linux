import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qs.Animations
import qs.Asura
import qs.Services

Item {
    id: root

    property bool isActive: false
    property string searchQuery: ""
    property date now: new Date()

    readonly property bool is24h: Boolean(Config.cfg && Config.cfg.clock24h)
    readonly property string clockFormat: (Config.cfg && Config.cfg.clockFormat) ? Config.cfg.clockFormat : "time_calendar"
    readonly property bool mondayFirst: Boolean(Config.cfg && Config.cfg.weekStartsOnMonday)

    readonly property string liveTimeText: {
        var d = root.now;
        var h = d.getHours();
        var m = d.getMinutes();
        var mm = m < 10 ? ("0" + m) : String(m);
        if (root.is24h) {
            var hh = h < 10 ? ("0" + h) : String(h);
            return hh + ":" + mm;
        }
        var suffix = h >= 12 ? "PM" : "AM";
        var h12 = h % 12;
        if (h12 === 0)
            h12 = 12;
        return h12 + ":" + mm + " " + suffix;
    }

    readonly property string liveDateText: {
        var d = root.now;
        var dayName = I18n.dayNames[d.getDay()] || "";
        var monthName = I18n.monthNames[d.getMonth()] || "";
        return dayName + ", " + d.getDate() + " " + monthName;
    }

    readonly property var filteredTimezones: {
        var list = OnboardingService.availableTimezones || [];
        var q = root.searchQuery.trim().toLowerCase();
        var cur = OnboardingService.currentTimezone || "";
        var out = [];

        for (var i = 0; i < list.length; i++) {
            var tz = list[i];
            if (!tz)
                continue;
            var idLow = String(tz.id || "").toLowerCase();
            var cityLow = String(tz.city || "").toLowerCase();
            var regLow = String(tz.region || "").toLowerCase();
            var offLow = String(tz.offset || "").toLowerCase();

            if (q.length > 0) {
                if (idLow.indexOf(q) !== -1 || cityLow.indexOf(q) !== -1 || regLow.indexOf(q) !== -1 || offLow.indexOf(q) !== -1)
                    out.push(tz);
            } else if (tz.popular || tz.id === cur) {
                out.push(tz);
            }
        }

        out.sort(function(a, b) {
            var aCur = a.id === cur ? 0 : 1;
            var bCur = b.id === cur ? 0 : 1;
            if (aCur !== bCur)
                return aCur - bCur;
            return (a.offsetMinutes || 0) - (b.offsetMinutes || 0);
        });
        return out;
    }

    Timer {
        interval: 1000
        repeat: true
        running: root.isActive
        triggeredOnStart: true
        onTriggered: root.now = new Date()
    }

    // Authentic Material Design 3 binary SegmentedButton
    component M3SegmentedButton: Rectangle {
        id: segRoot

        property string leftLabel: ""
        property string rightLabel: ""
        property bool leftSelected: true
        signal leftClicked()
        signal rightClicked()

        Layout.fillWidth: true
        implicitHeight: 38
        radius: 19
        color: Colors.m3SurfaceContainerHigh
        clip: true

        RowLayout {
            anchors.fill: parent
            anchors.margins: 3
            spacing: 3

            // Left segment
            Rectangle {
                Layout.fillWidth: true
                Layout.fillHeight: true
                radius: 16
                color: segRoot.leftSelected
                    ? Colors.m3SecondaryContainer
                    : (leftMouse.containsMouse ? Qt.alpha(Colors.cfg.text, 0.06) : "transparent")

                Behavior on color {
                    ColorAnimation {
                        duration: Motion.dur(140)
                    }
                }

                RowLayout {
                    anchors.centerIn: parent
                    spacing: 5

                    Text {
                        visible: segRoot.leftSelected
                        text: "check"
                        font.family: "Material Symbols Rounded"
                        font.pixelSize: 15
                        color: Colors.m3OnSecondaryContainer
                    }

                    Text {
                        text: segRoot.leftLabel
                        font.family: "Google Sans"
                        font.pixelSize: 12
                        font.bold: segRoot.leftSelected
                        color: segRoot.leftSelected ? Colors.m3OnSecondaryContainer : Colors.cfg.textBright
                    }
                }

                MouseArea {
                    id: leftMouse

                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: segRoot.leftClicked()
                }
            }

            // Right segment
            Rectangle {
                Layout.fillWidth: true
                Layout.fillHeight: true
                radius: 16
                color: !segRoot.leftSelected
                    ? Colors.m3SecondaryContainer
                    : (rightMouse.containsMouse ? Qt.alpha(Colors.cfg.text, 0.06) : "transparent")

                Behavior on color {
                    ColorAnimation {
                        duration: Motion.dur(140)
                    }
                }

                RowLayout {
                    anchors.centerIn: parent
                    spacing: 5

                    Text {
                        visible: !segRoot.leftSelected
                        text: "check"
                        font.family: "Material Symbols Rounded"
                        font.pixelSize: 15
                        color: Colors.m3OnSecondaryContainer
                    }

                    Text {
                        text: segRoot.rightLabel
                        font.family: "Google Sans"
                        font.pixelSize: 12
                        font.bold: !segRoot.leftSelected
                        color: !segRoot.leftSelected ? Colors.m3OnSecondaryContainer : Colors.cfg.textBright
                    }
                }

                MouseArea {
                    id: rightMouse

                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: segRoot.rightClicked()
                }
            }
        }
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: 14

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 4

            Text {
                text: I18n.tr("Time zone & clock")
                font.family: "Google Sans"
                font.pixelSize: 22
                font.bold: true
                color: Colors.cfg.textBright
            }

            Text {
                Layout.fillWidth: true
                text: I18n.tr("Set your time zone and choose how the clock and calendar should look.")
                font.family: "Google Sans"
                font.pixelSize: 13
                color: Colors.cfg.textSecondary
                wrapMode: Text.WordWrap
            }
        }

        RowLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: 16

            // Left column: Live clock preview + M3 SegmentedButtons
            ColumnLayout {
                Layout.preferredWidth: 324
                Layout.fillHeight: true
                spacing: 12

                // Live Clock Hero Card (tonal elevation, no border)
                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 150
                    radius: 20
                    color: Colors.m3SurfaceContainer

                    ColumnLayout {
                        anchors.centerIn: parent
                        width: parent.width - 24
                        spacing: 4

                        Text {
                            Layout.alignment: Qt.AlignHCenter
                            text: root.liveTimeText
                            font.family: "Google Sans"
                            font.pixelSize: 38
                            font.bold: true
                            color: Colors.cfg.primary
                        }

                        Text {
                            Layout.alignment: Qt.AlignHCenter
                            text: root.liveDateText
                            font.family: "Google Sans"
                            font.pixelSize: 13
                            color: Colors.cfg.textBright
                        }

                        Rectangle {
                            Layout.alignment: Qt.AlignHCenter
                            Layout.topMargin: 4
                            implicitWidth: tzBadgeRow.implicitWidth + 18
                            implicitHeight: 24
                            radius: 12
                            color: Colors.m3SurfaceContainerHigh

                            RowLayout {
                                id: tzBadgeRow

                                anchors.centerIn: parent
                                spacing: 5

                                Text {
                                    text: "public"
                                    font.family: "Material Symbols Rounded"
                                    font.pixelSize: 14
                                    color: Colors.cfg.primary
                                }

                                Text {
                                    text: OnboardingService.currentTimezone || "UTC"
                                    font.family: "Google Sans"
                                    font.pixelSize: 11
                                    font.bold: true
                                    color: Colors.cfg.textSecondary
                                }
                            }
                        }
                    }
                }

                // Clock options card (tonal surfaceContainerLow + M3 SegmentedButtons)
                Rectangle {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    radius: 20
                    color: Colors.m3SurfaceContainerLow

                    ColumnLayout {
                        anchors.fill: parent
                        anchors.margins: 16
                        spacing: 12

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 6

                            Text {
                                text: I18n.tr("Clock format")
                                font.family: "Google Sans"
                                font.pixelSize: 12
                                font.bold: true
                                color: Colors.cfg.textSecondary
                            }

                            M3SegmentedButton {
                                leftLabel: I18n.tr("24-hour")
                                rightLabel: I18n.tr("12-hour")
                                leftSelected: root.is24h
                                onLeftClicked: {
                                    if (Config.cfg) {
                                        Config.cfg.clock24h = true;
                                        Config.save();
                                    }
                                }
                                onRightClicked: {
                                    if (Config.cfg) {
                                        Config.cfg.clock24h = false;
                                        Config.save();
                                    }
                                }
                            }
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 6

                            Text {
                                text: I18n.tr("Bar display")
                                font.family: "Google Sans"
                                font.pixelSize: 12
                                font.bold: true
                                color: Colors.cfg.textSecondary
                            }

                            M3SegmentedButton {
                                leftLabel: I18n.tr("Date & Time")
                                rightLabel: I18n.tr("Time only")
                                leftSelected: root.clockFormat !== "time_only"
                                onLeftClicked: {
                                    if (Config.cfg) {
                                        Config.cfg.clockFormat = "time_calendar";
                                        Config.save();
                                    }
                                }
                                onRightClicked: {
                                    if (Config.cfg) {
                                        Config.cfg.clockFormat = "time_only";
                                        Config.save();
                                    }
                                }
                            }
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 6

                            Text {
                                text: I18n.tr("Week starts on")
                                font.family: "Google Sans"
                                font.pixelSize: 12
                                font.bold: true
                                color: Colors.cfg.textSecondary
                            }

                            M3SegmentedButton {
                                leftLabel: I18n.tr("Sunday")
                                rightLabel: I18n.tr("Monday")
                                leftSelected: !root.mondayFirst
                                onLeftClicked: {
                                    if (Config.cfg) {
                                        Config.cfg.weekStartsOnMonday = false;
                                        Config.save();
                                    }
                                }
                                onRightClicked: {
                                    if (Config.cfg) {
                                        Config.cfg.weekStartsOnMonday = true;
                                        Config.save();
                                    }
                                }
                            }
                        }

                        Item {
                            Layout.fillHeight: true
                        }
                    }
                }
            }

            // Right column: Searchable timezone list (tonal surfaceContainerLow + OutlinedTextField)
            Rectangle {
                Layout.fillWidth: true
                Layout.fillHeight: true
                radius: 20
                color: Colors.m3SurfaceContainerLow

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 14
                    spacing: 10

                    Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 40
                        radius: 20
                        color: Colors.m3Surface
                        border.width: tzSearch.activeFocus ? 2 : 1
                        border.color: tzSearch.activeFocus ? Colors.cfg.primary : Qt.alpha(Colors.cfg.outlineVariant, 0.55)

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 14
                            anchors.rightMargin: 12
                            spacing: 8

                            Text {
                                text: "search"
                                font.family: "Material Symbols Rounded"
                                font.pixelSize: 17
                                color: tzSearch.activeFocus ? Colors.cfg.primary : Colors.cfg.textSecondary
                            }

                            TextInput {
                                id: tzSearch

                                Layout.fillWidth: true
                                font.family: "Google Sans"
                                font.pixelSize: 13
                                color: Colors.cfg.textBright
                                clip: true
                                onTextChanged: root.searchQuery = text

                                Text {
                                    anchors.fill: parent
                                    verticalAlignment: Text.AlignVCenter
                                    text: I18n.tr("Search city or region (e.g. São Paulo, Lisbon, Tokyo)...")
                                    font.family: "Google Sans"
                                    font.pixelSize: 12
                                    color: Colors.cfg.textSecondary
                                    visible: tzSearch.text.length === 0
                                    elide: Text.ElideRight
                                }
                            }
                        }
                    }

                    // Status / error banner (tonal, borderless)
                    Rectangle {
                        visible: OnboardingService.timezoneBusy || OnboardingService.timezoneError.length > 0
                        Layout.fillWidth: true
                        Layout.preferredHeight: 32
                        radius: 10
                        color: OnboardingService.timezoneError.length > 0
                            ? Qt.alpha(Colors.cfg.error, 0.14)
                            : Qt.alpha(Colors.cfg.primary, 0.14)

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 10
                            anchors.rightMargin: 10
                            spacing: 6

                            Text {
                                text: OnboardingService.timezoneError.length > 0 ? "info" : "sync"
                                font.family: "Material Symbols Rounded"
                                font.pixelSize: 16
                                color: OnboardingService.timezoneError.length > 0 ? Colors.cfg.error : Colors.cfg.primary
                            }

                            Text {
                                Layout.fillWidth: true
                                text: OnboardingService.timezoneError.length > 0
                                    ? I18n.tr("Permission required to update system time zone")
                                    : I18n.tr("Applying time zone...")
                                font.family: "Google Sans"
                                font.pixelSize: 11
                                font.bold: true
                                color: OnboardingService.timezoneError.length > 0 ? Colors.cfg.error : Colors.cfg.primary
                                elide: Text.ElideRight
                            }
                        }
                    }

                    ListView {
                        id: tzList

                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        spacing: 5
                        clip: true
                        boundsBehavior: Flickable.StopAtBounds
                        model: root.filteredTimezones

                        ScrollBar.vertical: ScrollBar {
                            policy: ScrollBar.AsNeeded
                        }

                        delegate: Rectangle {
                            id: tzRow

                            required property var modelData
                            readonly property bool isCurrent: modelData.id === OnboardingService.currentTimezone

                            width: tzList.width - 6
                            height: 48
                            radius: 12
                            color: isCurrent
                                ? Colors.m3SecondaryContainer
                                : (tzMouse.containsMouse ? Colors.m3SurfaceContainerHigh : Colors.m3SurfaceContainer)

                            Behavior on color {
                                ColorAnimation {
                                    duration: Motion.dur(120)
                                }
                            }

                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: 12
                                anchors.rightMargin: 12
                                spacing: 10

                                ColumnLayout {
                                    Layout.fillWidth: true
                                    Layout.alignment: Qt.AlignVCenter
                                    spacing: 1

                                    Text {
                                        text: tzRow.modelData.city
                                        font.family: "Google Sans"
                                        font.pixelSize: 13
                                        font.bold: tzRow.isCurrent
                                        color: tzRow.isCurrent ? Colors.m3OnSecondaryContainer : Colors.cfg.textBright
                                        Layout.fillWidth: true
                                        elide: Text.ElideRight
                                    }

                                    Text {
                                        text: tzRow.modelData.region
                                        font.family: "Google Sans"
                                        font.pixelSize: 11
                                        color: tzRow.isCurrent
                                            ? Qt.alpha(Colors.m3OnSecondaryContainer, 0.78)
                                            : Colors.cfg.textSecondary
                                    }
                                }

                                Text {
                                    text: tzRow.modelData.offset
                                    font.family: "Google Sans"
                                    font.pixelSize: 12
                                    font.bold: true
                                    color: tzRow.isCurrent ? Colors.m3OnSecondaryContainer : Colors.cfg.textSecondary
                                }

                                Rectangle {
                                    visible: tzRow.isCurrent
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
                                id: tzMouse

                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                enabled: !OnboardingService.timezoneBusy
                                onClicked: OnboardingService.setTimezone(tzRow.modelData.id)
                            }
                        }
                    }
                }
            }
        }
    }
}
