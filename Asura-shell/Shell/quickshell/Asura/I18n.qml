import QtQuick
import Quickshell
import Quickshell.Io
pragma Singleton

Singleton {
    id: root

    readonly property var availableLanguages: [
        { "code": "en", "nativeName": "English", "englishName": "English", "qtLocale": "en_US" },
        { "code": "pt_BR", "nativeName": "Português (Brasil)", "englishName": "Portuguese (Brazil)", "qtLocale": "pt_BR" },
        { "code": "es", "nativeName": "Español", "englishName": "Spanish", "qtLocale": "es_ES" },
        { "code": "fr", "nativeName": "Français", "englishName": "French", "qtLocale": "fr_FR" },
        { "code": "de", "nativeName": "Deutsch", "englishName": "German", "qtLocale": "de_DE" },
        { "code": "ja", "nativeName": "日本語", "englishName": "Japanese", "qtLocale": "ja_JP" },
        { "code": "hi", "nativeName": "हिन्दी", "englishName": "Hindi", "qtLocale": "hi_IN" }
    ]

    readonly property string language: {
        var raw = (typeof Config !== "undefined" && Config.cfg && Config.cfg.language)
            ? String(Config.cfg.language)
            : "en";
        return isSupportedLanguage(raw) ? raw : "en";
    }

    readonly property var currentLanguageMeta: {
        for (var i = 0; i < availableLanguages.length; i++) {
            if (availableLanguages[i].code === language)
                return availableLanguages[i];
        }
        return availableLanguages[0];
    }

    readonly property string qtLocaleName: currentLanguageMeta ? currentLanguageMeta.qtLocale : "en_US"
    readonly property var qtLocale: Qt.locale(qtLocaleName)

    property var catalog: ({})
    property int revision: 0

    readonly property string translationsDir: {
        if (typeof Quickshell !== "undefined" && typeof Quickshell.shellPath === "function") {
            return Quickshell.shellPath("Translations").toString().replace(/^file:\/\//, "").replace(/^file:/, "");
        }
        return Qt.resolvedUrl("../Translations").toString().replace(/^file:\/\//, "").replace(/^file:/, "");
    }

    readonly property string catalogPath: language === "en" ? "" : (translationsDir + "/" + language + ".json")

    readonly property var monthNames: [
        tr("January"), tr("February"), tr("March"), tr("April"),
        tr("May"), tr("June"), tr("July"), tr("August"),
        tr("September"), tr("October"), tr("November"), tr("December")
    ]

    readonly property var shortMonthNames: [
        tr("Jan"), tr("Feb"), tr("Mar"), tr("Apr"),
        tr("May"), tr("Jun"), tr("Jul"), tr("Aug"),
        tr("Sep"), tr("Oct"), tr("Nov"), tr("Dec")
    ]

    readonly property var dayNames: [
        tr("Sunday"), tr("Monday"), tr("Tuesday"), tr("Wednesday"),
        tr("Thursday"), tr("Friday"), tr("Saturday")
    ]

    readonly property var shortDayNames: [
        tr("Sun"), tr("Mon"), tr("Tue"), tr("Wed"),
        tr("Thu"), tr("Fri"), tr("Sat")
    ]

    function weekDayInitials(mondayFirst) {
        var _r = root.revision;
        var days = shortDayNames;
        var out = [];
        for (var i = 0; i < 7; i++) {
            var idx = mondayFirst ? ((i + 1) % 7) : i;
            var s = String(days[idx] || "");
            out.push(s.length > 0 ? s.charAt(0).toUpperCase() : "");
        }
        return out;
    }

    function isSupportedLanguage(code) {
        for (var i = 0; i < availableLanguages.length; i++) {
            if (availableLanguages[i].code === code)
                return true;
        }
        return false;
    }

    function setLanguage(code) {
        if (!isSupportedLanguage(code))
            code = "en";
        if (typeof Config !== "undefined" && Config.cfg) {
            if (Config.cfg.language !== code) {
                Config.cfg.language = code;
                Config.save();
            }
        }
    }

    function tr(key) {
        var _r = root.revision;
        if (key === undefined || key === null)
            return "";
        var k = String(key);
        if (root.language === "en" || !root.catalog)
            return k;
        var val = root.catalog[k];
        if (typeof val === "string" && val.length > 0)
            return val;
        return k;
    }

    function trf(key, args) {
        var out = tr(key);
        if (!args || !Array.isArray(args))
            return out;
        for (var i = 0; i < args.length; i++) {
            out = out.split("%" + (i + 1)).join(String(args[i]));
        }
        return out;
    }

    function formatDate(dateObj, fmt) {
        var _r = root.revision;
        if (!dateObj)
            return "";
        try {
            if (typeof dateObj.toLocaleDateString === "function")
                return dateObj.toLocaleDateString(root.qtLocale, fmt);
        } catch (e) {
        }
        return Qt.formatDate(dateObj, fmt);
    }

    function applyCatalogText(rawText) {
        if (root.language === "en") {
            root.catalog = ({});
            root.revision += 1;
            return;
        }
        if (!rawText || rawText.trim().length === 0) {
            root.catalog = ({});
            root.revision += 1;
            return;
        }
        try {
            var parsed = JSON.parse(rawText);
            if (parsed && typeof parsed === "object") {
                root.catalog = parsed;
                root.revision += 1;
                return;
            }
        } catch (e) {
            console.warn("[I18n] Failed to parse translation catalog for", root.language, e);
        }
        root.catalog = ({});
        root.revision += 1;
    }

    onLanguageChanged: {
        if (language === "en") {
            root.catalog = ({});
            root.revision += 1;
        } else if (catalogFile.path === root.catalogPath && root.catalogPath !== "") {
            catalogFile.reload();
        }
    }

    FileView {
        id: catalogFile

        path: root.catalogPath
        preload: true
        blockLoading: true
        onLoaded: {
            root.applyCatalogText(catalogFile.text());
        }
        onLoadFailed: (error) => {
            if (root.language !== "en") {
                console.warn("[I18n] Could not load translation file:", path, error);
                root.catalog = ({});
                root.revision += 1;
            }
        }
    }
}
