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
    property string selectedBaseCode: ""

    readonly property string primarySpec: KeyboardService.parseSpec(KeyboardService.primaryLayout || "us").spec
    readonly property string primaryBase: KeyboardService.parseSpec(KeyboardService.primaryLayout || "us").base.toLowerCase()

    readonly property string effectiveSelectedBase: {
        if (root.selectedBaseCode.length > 0)
            return root.selectedBaseCode.toLowerCase();
        return root.primaryBase || "us";
    }

    function _variantMatches(v, q) {
        if (!v || !q)
            return true;
        var vc = String(v.code || "").toLowerCase();
        var vn = String(v.name || "").toLowerCase();
        var vs = String(v.spec || "").toLowerCase();
        return vc.indexOf(q) !== -1 || vn.indexOf(q) !== -1 || vs.indexOf(q) !== -1;
    }

    readonly property var filteredLanguages: {
        var all = KeyboardService.allAvailableLayouts || [];
        var q = root.searchQuery.trim().toLowerCase();
        var prim = root.primaryBase;
        var out = [];

        for (var i = 0; i < all.length; i++) {
            var item = all[i];
            if (!item)
                continue;
            var code = String(item.code || "").toLowerCase();
            var name = String(item.name || "").toLowerCase();
            var vars = Array.isArray(item.variants) ? item.variants : [];

            if (q.length > 0) {
                var baseMatch = (code.indexOf(q) !== -1 || name.indexOf(q) !== -1);
                var anyVarMatch = false;
                if (!baseMatch) {
                    for (var v = 0; v < vars.length; v++) {
                        if (root._variantMatches(vars[v], q)) {
                            anyVarMatch = true;
                            break;
                        }
                    }
                }
                if (baseMatch || anyVarMatch)
                    out.push(item);
            } else if (item.isPopular || code === prim) {
                out.push(item);
            }
        }

        out.sort(function(a, b) {
            var aPrim = String(a.code || "").toLowerCase() === prim ? 0 : 1;
            var bPrim = String(b.code || "").toLowerCase() === prim ? 0 : 1;
            if (aPrim !== bPrim)
                return aPrim - bPrim;
            return String(a.name || "").localeCompare(String(b.name || ""));
        });
        return out;
    }

    readonly property var visibleVariants: {
        var base = root.effectiveSelectedBase;
        var langs = root.filteredLanguages;
        var foundInFiltered = false;
        for (var i = 0; i < langs.length; i++) {
            if (String(langs[i].code || "").toLowerCase() === base) {
                foundInFiltered = true;
                break;
            }
        }
        if (!foundInFiltered && langs.length > 0)
            base = String(langs[0].code || "").toLowerCase();

        var vars = KeyboardService.getVariantsFor(base);
        var q = root.searchQuery.trim().toLowerCase();
        if (!q)
            return vars;

        var obj = KeyboardService.getLayoutObject(base);
        var baseName = obj ? String(obj.name || "").toLowerCase() : "";
        if (base.indexOf(q) !== -1 || baseName.indexOf(q) !== -1)
            return vars;

        var matched = [];
        for (var j = 0; j < vars.length; j++) {
            if (root._variantMatches(vars[j], q))
                matched.push(vars[j]);
        }
        return matched.length > 0 ? matched : vars;
    }

    readonly property string displayedBaseCode: {
        var base = root.effectiveSelectedBase;
        var langs = root.filteredLanguages;
        for (var i = 0; i < langs.length; i++) {
            if (String(langs[i].code || "").toLowerCase() === base)
                return base;
        }
        return langs.length > 0 ? String(langs[0].code || "").toLowerCase() : base;
    }

    onIsActiveChanged: {
        if (isActive)
            root.selectedBaseCode = root.primaryBase;
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: 12

        // Step heading
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 4

            Text {
                text: I18n.tr("Choose your keyboard")
                font.family: "Google Sans"
                font.pixelSize: 22
                font.bold: true
                color: Colors.cfg.textBright
            }

            Text {
                Layout.fillWidth: true
                text: I18n.tr("Pick your language on the left, then choose the exact layout variant on the right and test typing below.")
                font.family: "Google Sans"
                font.pixelSize: 13
                color: Colors.cfg.textSecondary
                wrapMode: Text.WordWrap
            }
        }

        // OutlinedTextField search + tonal active layout pill
        RowLayout {
            Layout.fillWidth: true
            spacing: 10

            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: 40
                radius: 20
                color: Colors.m3SurfaceContainerLow
                border.width: searchInput.activeFocus ? 2 : 1
                border.color: searchInput.activeFocus ? Colors.cfg.primary : Qt.alpha(Colors.cfg.outlineVariant, 0.55)

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 14
                    anchors.rightMargin: 12
                    spacing: 8

                    Text {
                        text: "search"
                        font.family: "Material Symbols Rounded"
                        font.pixelSize: 17
                        color: searchInput.activeFocus ? Colors.cfg.primary : Colors.cfg.textSecondary
                    }

                    TextInput {
                        id: searchInput

                        Layout.fillWidth: true
                        font.family: "Google Sans"
                        font.pixelSize: 13
                        color: Colors.cfg.textBright
                        selectionColor: Qt.alpha(Colors.cfg.primary, 0.35)
                        clip: true
                        onTextChanged: root.searchQuery = text

                        Text {
                            anchors.fill: parent
                            verticalAlignment: Text.AlignVCenter
                            text: I18n.tr("Search language or variant (e.g. br, abnt2, us, intl, thinkpad, colemak)...")
                            font.family: "Google Sans"
                            font.pixelSize: 12
                            color: Colors.cfg.textSecondary
                            visible: searchInput.text.length === 0
                            elide: Text.ElideRight
                        }
                    }

                    Text {
                        visible: searchInput.text.length > 0
                        text: "close"
                        font.family: "Material Symbols Rounded"
                        font.pixelSize: 16
                        color: Colors.cfg.textSecondary

                        MouseArea {
                            anchors.fill: parent
                            anchors.margins: -4
                            cursorShape: Qt.PointingHandCursor
                            onClicked: searchInput.text = ""
                        }
                    }
                }
            }

            Rectangle {
                implicitWidth: Math.min(270, activePillRow.implicitWidth + 24)
                implicitHeight: 40
                radius: 20
                color: Colors.m3SecondaryContainer

                RowLayout {
                    id: activePillRow

                    anchors.centerIn: parent
                    width: Math.min(implicitWidth, parent.width - 20)
                    spacing: 6

                    Text {
                        text: KeyboardService.getLayoutFlag(root.primarySpec)
                        font.pixelSize: 14
                    }

                    Text {
                        Layout.fillWidth: true
                        text: KeyboardService.getDisplayName(root.primarySpec)
                        font.family: "Google Sans"
                        font.pixelSize: 12
                        font.bold: true
                        color: Colors.m3OnSecondaryContainer
                        elide: Text.ElideRight
                    }
                }
            }
        }

        // 2-pane M3 tonal selector: Languages (left) -> Variants (right), zero borders
        RowLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: 12

            // Left pane: Languages
            Rectangle {
                Layout.preferredWidth: 310
                Layout.fillHeight: true
                radius: 18
                color: Colors.m3SurfaceContainerLow
                clip: true

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 10
                    spacing: 8

                    Text {
                        Layout.leftMargin: 8
                        text: I18n.tr("Language / Region")
                        font.family: "Google Sans"
                        font.pixelSize: 11
                        font.bold: true
                        color: Colors.cfg.textSecondary
                    }

                    ListView {
                        id: langList

                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        spacing: 4
                        clip: true
                        boundsBehavior: Flickable.StopAtBounds
                        model: root.filteredLanguages

                        ScrollBar.vertical: ScrollBar {
                            policy: ScrollBar.AsNeeded
                        }

                        delegate: Rectangle {
                            id: langRow

                            required property var modelData
                            readonly property string baseCode: String(modelData.code || "").toLowerCase()
                            readonly property bool isSelected: baseCode === root.displayedBaseCode
                            readonly property int varCount: Array.isArray(modelData.variants) ? modelData.variants.length : 1

                            width: langList.width - 4
                            height: 44
                            radius: 12
                            color: isSelected
                                ? Colors.m3SecondaryContainer
                                : (langMouse.containsMouse ? Colors.m3SurfaceContainerHigh : Colors.m3SurfaceContainer)

                            Behavior on color {
                                ColorAnimation {
                                    duration: Motion.dur(120)
                                }
                            }

                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: 12
                                anchors.rightMargin: 10
                                spacing: 8

                                Text {
                                    text: langRow.modelData.flag || "🌐"
                                    font.pixelSize: 16
                                }

                                Text {
                                    Layout.fillWidth: true
                                    text: langRow.modelData.name || langRow.baseCode.toUpperCase()
                                    font.family: "Google Sans"
                                    font.pixelSize: 12
                                    font.bold: langRow.isSelected
                                    color: langRow.isSelected ? Colors.m3OnSecondaryContainer : Colors.cfg.textBright
                                    elide: Text.ElideRight
                                }

                                Rectangle {
                                    visible: langRow.varCount > 1
                                    implicitWidth: Math.max(22, countTxt.implicitWidth + 10)
                                    implicitHeight: 20
                                    radius: 10
                                    color: langRow.isSelected
                                        ? Qt.alpha(Colors.m3OnSecondaryContainer, 0.14)
                                        : Colors.m3SurfaceContainerHigh

                                    Text {
                                        id: countTxt

                                        anchors.centerIn: parent
                                        text: String(langRow.varCount)
                                        font.family: "Google Sans"
                                        font.pixelSize: 10
                                        font.bold: true
                                        color: langRow.isSelected ? Colors.m3OnSecondaryContainer : Colors.cfg.textSecondary
                                    }
                                }
                            }

                            MouseArea {
                                id: langMouse

                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    root.selectedBaseCode = langRow.baseCode;
                                    if (langRow.baseCode !== root.primaryBase)
                                        KeyboardService.setPrimaryLayout(langRow.modelData.code);
                                }
                            }
                        }
                    }
                }
            }

            // Right pane: Variants for selected language
            Rectangle {
                Layout.fillWidth: true
                Layout.fillHeight: true
                radius: 18
                color: Colors.m3SurfaceContainerLow
                clip: true

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 10
                    spacing: 8

                    RowLayout {
                        Layout.fillWidth: true
                        Layout.leftMargin: 8
                        Layout.rightMargin: 8

                        Text {
                            text: I18n.tr("Layout variants")
                            font.family: "Google Sans"
                            font.pixelSize: 11
                            font.bold: true
                            color: Colors.cfg.textSecondary
                            Layout.fillWidth: true
                        }

                        Text {
                            text: KeyboardService.getLayoutName(root.displayedBaseCode)
                            font.family: "Google Sans"
                            font.pixelSize: 11
                            font.bold: true
                            color: Colors.cfg.primary
                        }
                    }

                    ListView {
                        id: variantList

                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        spacing: 5
                        clip: true
                        boundsBehavior: Flickable.StopAtBounds
                        model: root.visibleVariants

                        ScrollBar.vertical: ScrollBar {
                            policy: ScrollBar.AsNeeded
                        }

                        delegate: Rectangle {
                            id: varRow

                            required property var modelData
                            readonly property string varSpec: String(modelData.spec || "")
                            readonly property bool isActiveSpec: varSpec.toLowerCase() === root.primarySpec.toLowerCase()

                            width: variantList.width - 4
                            height: 46
                            radius: 12
                            color: isActiveSpec
                                ? Colors.m3SecondaryContainer
                                : (varMouse.containsMouse ? Colors.m3SurfaceContainerHigh : Colors.m3SurfaceContainer)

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
                                        Layout.fillWidth: true
                                        text: varRow.modelData.name || varRow.varSpec
                                        font.family: "Google Sans"
                                        font.pixelSize: 12
                                        font.bold: varRow.isActiveSpec
                                        color: varRow.isActiveSpec ? Colors.m3OnSecondaryContainer : Colors.cfg.textBright
                                        elide: Text.ElideRight
                                    }

                                    Text {
                                        text: varRow.modelData.code ? varRow.varSpec : (varRow.varSpec + " · " + I18n.tr("Default"))
                                        font.family: "Google Sans"
                                        font.pixelSize: 10
                                        color: varRow.isActiveSpec
                                            ? Qt.alpha(Colors.m3OnSecondaryContainer, 0.78)
                                            : Colors.cfg.textSecondary
                                    }
                                }

                                Rectangle {
                                    visible: varRow.isActiveSpec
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
                                id: varMouse

                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: KeyboardService.setPrimaryLayout(varRow.varSpec)
                            }
                        }
                    }
                }
            }
        }

        // Live typing test box (tonal outer container, OutlinedTextField inner input)
        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: 84
            radius: 16
            color: Colors.m3SurfaceContainerLow

            ColumnLayout {
                anchors.fill: parent
                anchors.leftMargin: 16
                anchors.rightMargin: 16
                anchors.topMargin: 8
                anchors.bottomMargin: 8
                spacing: 6

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 8

                    Text {
                        text: "edit_note"
                        font.family: "Material Symbols Rounded"
                        font.pixelSize: 17
                        color: Colors.cfg.primary
                    }

                    Text {
                        text: I18n.tr("Live keyboard test")
                        font.family: "Google Sans"
                        font.pixelSize: 12
                        font.bold: true
                        color: Colors.cfg.textBright
                    }

                    Item {
                        Layout.fillWidth: true
                    }

                    Text {
                        text: I18n.tr("Try: ç  á  ã  é  ñ  /  ?  @")
                        font.family: "Google Sans"
                        font.pixelSize: 11
                        color: Colors.cfg.textSecondary
                    }
                }

                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 38
                    radius: 12
                    color: Colors.m3Surface
                    border.width: testField.activeFocus ? 2 : 1
                    border.color: testField.activeFocus ? Colors.cfg.primary : Qt.alpha(Colors.cfg.outlineVariant, 0.55)

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 12
                        anchors.rightMargin: 10
                        spacing: 8

                        TextInput {
                            id: testField

                            Layout.fillWidth: true
                            font.family: "Google Sans"
                            font.pixelSize: 14
                            color: Colors.cfg.textBright
                            selectionColor: Qt.alpha(Colors.cfg.primary, 0.35)
                            clip: true

                            Text {
                                anchors.fill: parent
                                verticalAlignment: Text.AlignVCenter
                                text: I18n.tr("Type here to test your keys live...")
                                font.family: "Google Sans"
                                font.pixelSize: 13
                                color: Colors.cfg.textSecondary
                                visible: testField.text.length === 0
                                elide: Text.ElideRight
                            }
                        }

                        Text {
                            visible: testField.text.length > 0
                            text: "backspace"
                            font.family: "Material Symbols Rounded"
                            font.pixelSize: 16
                            color: Colors.cfg.textSecondary

                            MouseArea {
                                anchors.fill: parent
                                anchors.margins: -4
                                cursorShape: Qt.PointingHandCursor
                                onClicked: testField.text = ""
                            }
                        }
                    }
                }
            }
        }
    }
}
