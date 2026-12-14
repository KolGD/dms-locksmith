import QtQuick
import QtQuick.Controls
import QtQuick.Controls.Material
import QtQuick.Layouts
import qs.Common
import "qml/core"
import "qml/editor"
import "qml/core/Strings.js" as Strings

FocusScope {
    id: root
    Material.theme: Theme.surfaceContainer.hslLightness < 0.5 ? Material.Dark : Material.Light
    Material.foreground: Theme.surfaceText
    Material.accent: Theme.primary

    property var pluginService: null
    readonly property string pluginId: "locksmith"
    readonly property bool adapterAvailable: (pluginService?.locksmithFieldAdapterVersion ?? 0) >= 2
    property bool adapterEnabled: false
    property bool reloading: false
    property bool saving: false
    property string language: "en"
    function tr(text) {
        return Strings.translate(language, text);
    }

    implicitHeight: content.implicitHeight

    SettingsStore {
        id: settingsStore
        onEdited: root.persist("document", document)
    }

    function reload() {
        if (!pluginService || saving)
            return;
        reloading = true;
        const saved = pluginService.loadPluginData(pluginId, "document", null);
        if (saved) {
            if (JSON.stringify(saved) !== JSON.stringify(settingsStore.document) && !settingsStore.importDocument(JSON.stringify(saved)))
                editor.notice = Strings.presetError(language, settingsStore.error);
        } else {
            settingsStore.reset();
        }
        const savedPresets = pluginService.loadPluginData(pluginId, "customPresets", []);
        editor.library.restore(savedPresets);
        adapterEnabled = pluginService.loadPluginData(pluginId, "fieldAdapterEnabled", false) === true;
        language = pluginService.loadPluginData(pluginId, "language", "en") === "ru" ? "ru" : "en";
        editor.fieldPreview = pluginService.loadPluginData(pluginId, "previewMode", "field") !== "full";
        reloading = false;
    }

    function persist(key, value) {
        if (!pluginService || reloading)
            return;
        saving = true;
        pluginService.savePluginData(pluginId, key, value);
        saving = false;
    }

    function selectField(useLocksmith) {
        if (!pluginService || (useLocksmith && !adapterAvailable))
            return;
        pluginService.savePluginData(pluginId, "fieldAdapterEnabled", useLocksmith);
    }

    onPluginServiceChanged: reload()
    Component.onCompleted: reload()
    Connections {
        target: root.pluginService
        function onPluginDataChanged(changedId) {
            if (changedId === root.pluginId)
                root.reload();
        }
    }

    ColumnLayout {
        id: content
        width: parent.width
        spacing: 10

        Label {
            text: root.tr("Поле пароля на экране блокировки")
            color: Theme.surfaceText
            font.bold: true
            wrapMode: Text.WordWrap
            Layout.fillWidth: true
        }

        ButtonGroup {
            id: fieldModes
        }
        RadioButton {
            objectName: "locksmithModeStock"
            text: root.tr("Стандартное поле DMS")
            ButtonGroup.group: fieldModes
            checked: !root.adapterAvailable || !root.adapterEnabled
            onClicked: root.selectField(false)
        }
        RadioButton {
            objectName: "locksmithModeCustom"
            text: "Locksmith"
            ButtonGroup.group: fieldModes
            enabled: root.adapterAvailable
            checked: root.adapterAvailable && root.adapterEnabled
            onClicked: root.selectField(true)
        }
        Label {
            Layout.fillWidth: true
            wrapMode: Text.WordWrap
            color: Theme.surfaceText
            opacity: .8
            text: root.tr(root.adapterAvailable ? "Возврат к стандартному полю" : "Нужен патч DMS")
        }

        LabsEditor {
            id: editor
            objectName: "locksmithSettingsEditor"
            Layout.fillWidth: true
            embedded: true
            language: root.language
            store: settingsStore
            onLanguageSelected: value => root.pluginService?.savePluginData(root.pluginId, "language", value)
            onFieldPreviewChanged: root.persist("previewMode", fieldPreview ? "field" : "full")
            onLibraryEdited: root.persist("customPresets", library.entries)
            Connections {
                target: editor
                ignoreUnknownSignals: true
                // A running DMS can retain the previous editor after a plugin reload.
                function onFieldPreviewSelected(fieldOnly) {
                    editor.fieldPreview = fieldOnly;
                }
            }
            dmsPalette: [Theme.surfaceContainer, Theme.surfaceText, Theme.primary, Theme.secondary, Theme.tertiary]
            dmsWallpaper: {
                const path = SettingsData.lockScreenWallpaperPath || SessionData.getMonitorWallpaperImage(Theme.wallpaperSourceScreen);
                return path && path[0] === "/" ? "file://" + path.split("/").map(encodeURIComponent).join("/") : "";
            }
        }
    }
}
