pragma ComponentBehavior: Bound

import QtQuick
import qs.Common
import qs.Services
import "../qml/core"
import "../qml/components"
import "../qml/core/Engine.js" as Engine

Item {
    id: root
    readonly property int adapterVersion: 2
    // The entire interface from the stock field: no text, keys, PAM or lock host.
    property int characterCount: 0
    property string authState: "idle"
    property bool maskVisible: true
    property real maskLeft: 40
    property real maskRight: 100
    property int cursorPosition: characterCount
    property bool allSelected: false
    property var hostFieldShown: null
    readonly property bool drivesHostTransition: true
    readonly property var hostFieldPose: visual.widgetPose
    readonly property point hostClockScale: visual.clockScale
    readonly property bool canDrawMask: visual.canDrawMask
    // Measured from the left edge of DMS's native password viewport.
    readonly property real cursorX: visual.maskCursorX
    readonly property real cursorOffsetY: visual.maskCursorOffsetY
    readonly property var document: store.document
    readonly property real fieldHeight: store.appearance.height
    readonly property real fieldWidth: store.appearance.width
    readonly property int autoHideSeconds: store.appearance.autoHide
    // The first v2 host patch reads this during reload. New hosts draw only the preset border.
    readonly property real fieldRadius: store.appearance.radius
    readonly property bool showAvatar: store.layers.Avatar.visible
    readonly property real avatarSize: store.appearance.avatarSize
    readonly property Component fieldMark: markComponent
    readonly property bool showLockIcon: store.layers["Lock Icon"].visible
    property string language: "en"
    readonly property string placeholderText: !store.appearance.showPlaceholder ? "" : language === "ru" ? "Пароль…" : "Password…"
    SettingsStore {
        id: store
    }
    function reload() {
        const saved = PluginService.loadPluginData("locksmith", "document", null);
        if (!saved) {
            store.reset();
        } else {
            const serialized = JSON.stringify(saved);
            if (serialized !== JSON.stringify(store.document) && !store.importDocument(serialized))
                store.reset();
        }
        language = PluginService.loadPluginData("locksmith", "language", "en") === "ru" ? "ru" : "en";
    }
    function emptyBackspace() {
        visual.react("empty");
    }
    function authFailed() {
        visual.react("error");
    }
    Component.onCompleted: reload()
    Connections {
        target: PluginService
        function onPluginDataChanged(id) {
            if (id === "locksmith")
                root.reload();
        }
    }
    Component {
        id: markComponent
        FieldMark {
            ink: visual.s.ink
            accent: visual.s.line
            lockMark: visual.s.icon
            reducedMotion: visual.s.reduced
        }
    }
    LocksmithWidget {
        id: visual
        objectName: "locksmithFieldVisual"
        anchors.fill: parent
        document: {
            let doc = Engine.clone(store.document);
            if (Theme.currentAnimationBaseDuration <= 0)
                doc.appearance.reduced = true;
            return doc;
        }
        fieldOnly: true
        externalFieldShown: root.hostFieldShown
        showOwnStatusText: false
        uiLanguage: root.language
        maskVisible: root.maskVisible
        maskLeft: root.maskLeft
        maskRight: root.maskRight
        characterCount: root.characterCount
        cursorPosition: root.cursorPosition
        allSelected: root.allSelected
        selectionColor: Theme.primary
        selectedInk: Theme.onPrimary
        authState: root.authState
        placeholderText: ""
        wallpaperPalette: [Theme.surfaceContainer, Theme.surfaceText, Theme.primary, Theme.secondary, Theme.tertiary]
    }
}
