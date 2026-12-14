pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import "../core/Catalog.js" as Catalog
import "../core/Engine.js" as Engine
import "../core/Strings.js" as Strings
import "../core/WallpaperPalette.js" as WallpaperPalette

Item {
    id: root
    property var document: Engine.fresh(Catalog)
    readonly property var settings: document.appearance
    property var wallpaperPalette: null
    readonly property var wallpaperColors: settings?.paletteSync && wallpaperPalette ? WallpaperPalette.forField(wallpaperPalette) : null
    readonly property var s: Object.assign({}, settings, wallpaperColors)
    property int characterCount: 0
    property string authState: "idle"
    property bool shown: true
    property var externalFieldShown: null
    readonly property bool fieldShown: externalFieldShown === null ? shown : externalFieldShown
    property bool followingHost: false
    property bool fieldOnly: false
    property bool showOwnStatusText: true
    property bool previewControls: false
    property bool previewKeyboardOpen: false
    property string uiLanguage: "en"
    function tr(text) {
        return Strings.translate(uiLanguage, text);
    }
    property bool maskVisible: true
    property real maskLeft: 42
    property real maskRight: 50
    property int cursorPosition: characterCount
    property bool allSelected: false
    property color selectionColor: s.line
    property color selectedInk: s.color
    property url avatarSource: ""
    property string hintText: tr("Демонстрационный ввод")
    property string placeholderText: settings.showPlaceholder ? tr("Пароль") : ""
    property date clockTime: new Date()
    property string clockText: Qt.formatTime(clockTime, "hh:mm")
    property string dateText: Qt.formatDate(clockTime, Qt.locale(uiLanguage).dateFormat(Locale.LongFormat))
    property var forcedPose: null
    property var activeGlyphs: []
    property var ghosts: []
    readonly property int renderedCount: activeGlyphs.length
    readonly property int ghostCount: ghosts.length
    readonly property int displayLimit: Math.max(0, Math.min(128, Math.floor((slotViewport.width + s.gap - cursorInset) / slotPitch)))
    readonly property real slotSize: s.size * 1.48
    readonly property real slotPitch: slotSize + s.gap
    readonly property real cursorInset: fieldOnly ? 4 : 0
    readonly property bool canDrawMask: maskVisible && document.layers["Password Input"].visible && displayLimit > 0
    readonly property int firstVisibleSlot: Engine.clamp(cursorPosition - Math.floor(renderedCount / 2), 0, Math.max(0, characterCount - renderedCount))
    readonly property real rowWidth: renderedCount * slotSize + Math.max(0, renderedCount - 1) * s.gap
    readonly property real rowX: s.style === "Graphite Underline" || s.style === "Amber CRT" ? Math.min(7, Math.max(0, slotViewport.width - rowWidth - cursorInset)) : Math.max(0, (slotViewport.width - rowWidth) / 2)
    readonly property real maskCursorX: maskCursorPosition.x
    readonly property real maskCursorOffsetY: maskCursorPosition.y
    readonly property point maskCursorPosition: {
        if (!renderedCount)
            return Qt.point(0, 0);
        const offset = Engine.clamp(cursorPosition - firstVisibleSlot, 0, renderedCount);
        const x = rowX + offset * slotPitch - (offset > 0 ? s.gap / 2 : 2);
        const layer = document.layers["Password Input"];
        const center = fieldWidth / 2;
        const scaled = center + (slotViewport.x + x - center) * layer.scale / 100;
        return Qt.point(Engine.clamp(scaled + layer.x + shake - slotViewport.x, 0, slotViewport.width - 2), layer.y);
    }
    property real gradientPosition: 50
    property int gradientDirection: 1
    property real transitionT: 1
    property bool closing: false
    property bool transitioning: false
    property var transitionFrom: [0, 0, 1, 1, 0, 1, 0, 0]
    property point clockScaleFrom: Qt.point(1, 1)
    property point clockScaleTo: Qt.point(1, 1)
    readonly property var widgetPose: {
        if (s.reduced || !transitioning)
            return fieldShown ? [0, 0, 1, 1, 0, 1, 0, 0] : [0, 0, 1, 1, 0, 0, 0, 0];
        return transitionPose();
    }
    function transitionPose() {
        const raw = Engine.widget(transitionT, closing ? s.closeMotion : s.openMotion, Catalog.motions, s, closing);
        return raw.map(function (v, i) {
            return Engine.mix(transitionFrom[i], v, transitionT);
        });
    }
    readonly property point clockScale: s.reduced || !transitioning ? Qt.point(1, 1) : transitionClockScale()
    function transitionClockScale() {
        const t = Engine.clamp(Engine.ease(transitionT, s), 0, 1);
        return Qt.point(Engine.mix(clockScaleFrom.x, clockScaleTo.x, t), Engine.mix(clockScaleFrom.y, clockScaleTo.y, t));
    }
    readonly property var paintPose: externalFieldShown === null ? widgetPose : [0, 0, 1, 1, 0, 1, widgetPose[6], widgetPose[7]]
    property string reaction: ""
    property real reactionT: 1
    readonly property real reactionWave: s.reduced ? 0 : Math.sin(reactionT * Math.PI) * (1 - reactionT)
    readonly property real shake: {
        if (s.reduced)
            return 0;
        if (reaction === "error" && s.errorMotion !== "Красный импульс")
            return Math.sin(reactionT * Math.PI * (s.errorMotion === "Двойной сдвиг" ? 4 : 7)) * (1 - reactionT) * 10;
        if (reaction === "empty" && s.emptyMotion === "Лёгкий толчок")
            return -reactionWave * 8;
        return 0;
    }
    signal submitRequested
    signal keyboardRequested
    signal activateRequested

    implicitWidth: s.width
    implicitHeight: fieldOnly ? s.height : s.height + (document.layers.Avatar.visible && !sideAvatar ? s.avatarSize + 10 : 0) + 38
    readonly property bool sideAvatar: s.style === "Bento Lock" || s.style === "Paper Key"
    readonly property real fieldX: fieldOnly ? 0 : s.style === "Bento Lock" && document.layers.Avatar.visible ? 66 : s.style === "Keyhole" ? width * .055 : 0
    readonly property real fieldY: fieldOnly || sideAvatar ? 0 : document.layers.Avatar.visible ? s.avatarSize + 10 : s.style === "Velvet Ribbon" ? 22 : 0
    readonly property real fieldWidth: width - fieldX - (!fieldOnly && s.style === "Paper Key" && document.layers.Avatar.visible ? 52 : !fieldOnly && s.style === "Keyhole" ? width * .055 : 0)
    readonly property real fieldHeight: fieldOnly ? height : s.height
    readonly property bool stackedControls: s.style === "Pearl Stack" && !fieldOnly
    readonly property bool previewKeyboardVisible: previewControls && authState !== "processing" && authState !== "success"
    readonly property real previewKeyboardRightMargin: fieldOnly || stackedControls || !document.layers["Submit Button"].visible ? 8 : 44
    readonly property real previewControlReserve: previewControls ? previewKeyboardRightMargin + 28 : 0

    function newGlyph(animated) {
        const glyph = glyphComponent.createObject(glyphContainer) as Symbol;
        glyph.retired.connect(retire);
        glyph.enter(animated);
        return glyph;
    }
    function reconcile(countDelta) {
        const target = Math.min(displayLimit, Math.max(0, characterCount));
        const live = activeGlyphs.slice();
        let removed = [];
        if (countDelta > 0) {
            // If the row is full, make room for the incoming masks on the right.
            const arrivals = Math.min(countDelta, target);
            live.splice(0, Math.max(0, live.length + arrivals - target)).forEach(function (glyph) {
                glyph.destroy();
            });
        } else if (countDelta < 0) {
            const exits = Math.min(live.length, Math.max(live.length - target, -countDelta));
            removed = live.splice(live.length - exits);
        } else if (live.length > target) {
            live.splice(target).forEach(function (glyph) {
                glyph.destroy();
            });
        }
        // After deleting from a full row, the masks revealed to the left
        // already existed in the password. They should appear without an entry effect.
        while (live.length < target) {
            if (countDelta < 0)
                live.unshift(newGlyph(false));
            else
                live.push(newGlyph(countDelta > 0));
        }
        if (removed.length) {
            ghosts = ghosts.concat(removed);
            removed.forEach(function (glyph, index) {
                glyph.remove(index, removed.length, characterCount === 0);
            });
            // Activity can outpace a long cascade. Bound the number of retained render items.
            ghosts.slice(0, Math.max(0, ghosts.length - 128)).forEach(retire);
        }
        activeGlyphs = live;
        layoutGlyphs();
    }
    function retire(glyph) {
        ghosts = ghosts.filter(function (g) {
            return g !== glyph;
        });
        glyph.destroy();
    }
    function layoutGlyphs() {
        activeGlyphs.forEach(function (g, i) {
            g.slotIndex = firstVisibleSlot + i;
            g.x = rowX + i * slotPitch;
            g.y = (glyphContainer.height - g.height) / 2;
            g.positioned = true;
        });
    }
    function react(kind) {
        reactionAnimation.stop();
        reaction = kind;
        if (s.reduced || kind === "idle" || kind === "success" || (kind === "empty" && s.emptyMotion === "Без эффекта")) {
            reactionT = 1;
            return;
        }
        reactionT = 0;
        reactionAnimation.start();
    }
    onCharacterCountChanged: {
        const countDelta = characterCount - previousCount;
        if (characterCount > previousCount && s.pillGradient) {
            for (let i = previousCount; i < characterCount && i < previousCount + 4096; i++) {
                let next = Engine.nextGradient(gradientPosition, gradientDirection, s.pillStep);
                gradientPosition = next.position;
                gradientDirection = next.direction;
            }
        }
        previousCount = characterCount;
        reconcile(countDelta);
    }
    property int previousCount: 0
    onDisplayLimitChanged: if (glyphContainer)
        reconcile(0)
    onSlotSizeChanged: layoutGlyphs()
    onFirstVisibleSlotChanged: layoutGlyphs()
    onRowXChanged: layoutGlyphs()
    onDocumentChanged: {
        if (!glyphContainer || !s)
            return;
        layoutGlyphs();
        if (s.reduced) {
            ghosts.slice().forEach(function (g) {
                g.finish();
            });
            activeGlyphs.forEach(function (g) {
                g.finish();
            });
            transitionAnimation.stop();
            transitioning = false;
            reactionAnimation.stop();
            reactionT = 1;
        }
    }
    onAuthStateChanged: {
        react(authState);
        if (authState === "success")
            shown = false;
        else if (fieldOnly && !previewControls && authState === "idle")
            shown = true;
    }
    function startTransition(open) {
        if (!s?.openMotion)
            return;
        const from = transitioning ? transitionPose() : (open ? Engine.widget(0, s.openMotion, Catalog.motions, s, false) : [0, 0, 1, 1, 0, 1, 0, 0]);
        const hiddenPose = Engine.widget(0, open ? s.openMotion : s.closeMotion, Catalog.motions, s, false);
        const collapsedClock = Qt.point(Engine.clamp(Math.abs(hiddenPose[2]), 0, 1), Engine.clamp(Math.abs(hiddenPose[3]), 0, 1));
        const fromClock = transitioning ? transitionClockScale() : open ? Qt.point(1, 1) : collapsedClock;
        transitionAnimation.stop();
        transitionFrom = from;
        clockScaleFrom = fromClock;
        clockScaleTo = open ? collapsedClock : Qt.point(1, 1);
        closing = !open;
        transitionT = 0;
        transitioning = !s.reduced;
        if (!s.reduced)
            transitionAnimation.start();
        else
            transitionT = 1;
    }
    onShownChanged: if (externalFieldShown === null)
        startTransition(shown)
    onExternalFieldShownChanged: {
        if (followingHost && externalFieldShown !== null) {
            startTransition(externalFieldShown);
        } else {
            // A newly attached lock surface already has its initial visibility.
            transitionAnimation.stop();
            transitioning = false;
            transitionT = 1;
        }
        followingHost = externalFieldShown !== null;
    }
    Component.onCompleted: reconcile(0)
    Component {
        id: glyphComponent
        Symbol {
            id: glyph
            settings: root.allSelected && !glyph.deleting ? Object.assign({}, root.s, {
                ink: root.selectedInk
            }) : root.s
            frames: root.document.timelines
            entryViewportHeight: glyphContainer.height
            width: root.slotSize
            height: width * (root.s.style === "Waveform" ? (slotIndex % 3 === 0 ? 1.35 : slotIndex % 3 === 2 ? .7 : 1) : root.s.style === "Ice Shards" && slotIndex % 2 === 1 ? .76 : 1)
            forcedPose: root.forcedPose
            Behavior on x {
                enabled: glyph.positioned && root.s.reflow && !root.s.reduced && !glyph.deleting
                NumberAnimation {
                    duration: 180
                    easing.type: Easing.OutQuad
                }
            }
        }
    }
    NumberAnimation {
        id: transitionAnimation
        target: root
        property: "transitionT"
        to: 1
        duration: root.closing ? root.s.closeTime : root.s.openTime
        onFinished: root.transitioning = false
    }
    NumberAnimation {
        id: reactionAnimation
        target: root
        property: "reactionT"
        to: 1
        duration: root.reaction === "processing" ? 520 : root.reaction === "empty" ? 200 : 260
    }

    Column {
        id: idleDisplay
        objectName: "locksmithIdleDisplay"
        anchors.centerIn: parent
        visible: (!root.fieldOnly || root.previewControls) && root.settings.idle !== "Пусто" && opacity > 0
        opacity: 1 - Engine.clamp(root.widgetPose[5], 0, 1)
        spacing: root.fieldOnly ? 4 : 8
        transform: Scale {
            origin.x: idleDisplay.width / 2
            origin.y: idleDisplay.height / 2
            xScale: root.clockScale.x
            yScale: root.clockScale.y
        }
        Timer {
            running: idleDisplay.visible && root.settings.idle === "Часы"
            interval: 60000 - root.clockTime.getTime() % 60000
            repeat: true
            onRunningChanged: if (running)
                root.clockTime = new Date()
            onTriggered: root.clockTime = new Date()
        }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: root.settings.idle === "Часы" ? root.clockText : root.settings.idle === "Иконка" ? "◇" : "Locksmith"
            color: "#f4edff"
            font.pixelSize: root.fieldOnly ? 32 : 48
            font.weight: Font.Medium
        }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: root.settings.idle === "Часы" ? root.dateText : root.tr("Нажмите для открытия")
            color: "#d1c5e6"
            font.pixelSize: 12
        }
    }
    Item {
        id: cropViewport
        x: root.width * root.paintPose[6] / 100
        y: root.height * root.paintPose[6] / 100
        width: Math.max(0, root.width - x * 2)
        height: Math.max(0, root.height - y * 2)
        clip: root.paintPose[6] > 0
        Item {
            id: content
            x: -cropViewport.x
            y: -cropViewport.y
            width: root.width
            height: root.height
            opacity: Engine.clamp(root.paintPose[5], 0, 1)
            enabled: root.fieldShown
            transform: [
                Translate {
                    x: root.paintPose[0] + root.shake
                    y: root.paintPose[1]
                },
                Scale {
                    origin.x: content.width / 2
                    origin.y: content.height / 2
                    xScale: root.paintPose[2] * (root.reaction === "empty" && root.s.emptyMotion === "Пружина" ? 1 - root.reactionWave * .12 : 1)
                    yScale: root.paintPose[3] * (root.reaction === "empty" && root.s.emptyMotion === "Пружина" ? 1 + root.reactionWave * .12 : 1)
                },
                Rotation {
                    origin.x: content.width / 2
                    origin.y: content.height / 2
                    angle: root.paintPose[4]
                }
            ]
            layer.enabled: root.paintPose[7] > 0
            layer.effect: MultiEffect {
                blurEnabled: true
                blurMax: 32
                blur: Math.min(1, root.paintPose[7] / 16)
                autoPaddingEnabled: true
            }
            VisualLayer {
                id: backgroundLayer
                spec: root.document.layers["Password Background"]
                x: root.fieldX
                y: root.fieldY
                width: root.fieldWidth - (root.s.style === "Split Capsule" && !root.fieldOnly ? 42 : 0)
                height: root.fieldHeight
                FieldBackdrop {
                    anchors.fill: parent
                    settings: root.s
                    wallpaperSynced: root.wallpaperColors !== null
                    opacity: root.s.alpha / 100
                    position: root.gradientPosition
                    Behavior on position {
                        enabled: !root.s.reduced
                        NumberAnimation {
                            duration: root.s.pillTime
                            easing.type: Easing.OutCubic
                        }
                    }
                }
                Rectangle {
                    anchors.fill: parent
                    radius: root.s.radius
                    color: "transparent"
                    border.color: root.authState === "error" ? "#ff6a82" : root.s.line
                    border.width: root.authState === "error" ? 2 : 1
                    opacity: root.authState === "error" ? 1 : root.reaction === "empty" && root.s.emptyMotion === "Вспышка рамки" ? root.reactionWave * 2 : 0
                }
                Rectangle {
                    anchors.fill: parent
                    radius: root.s.radius
                    color: "#ff4660"
                    opacity: root.reaction === "error" ? root.reactionWave * .6 : 0
                }
                Item {
                    anchors.fill: parent
                    clip: true
                    Rectangle {
                        x: -width + (parent.width + width) * root.reactionT
                        width: parent.width * .3
                        height: parent.height
                        color: root.s.line
                        opacity: root.reaction === "processing" && root.s.waitMotion === "Сканирующий блик" ? root.reactionWave * .8 : 0
                        gradient: Gradient {
                            orientation: Gradient.Horizontal
                            GradientStop {
                                position: 0
                                color: "transparent"
                            }
                            GradientStop {
                                position: .5
                                color: root.s.line
                            }
                            GradientStop {
                                position: 1
                                color: "transparent"
                            }
                        }
                    }
                }
                Rectangle {
                    anchors.fill: parent
                    radius: root.s.radius
                    color: "white"
                    opacity: root.reaction === "processing" && root.s.waitMotion === "Мягкое дыхание" ? root.reactionWave * .22 : 0
                }
            }
            VisualLayer {
                spec: root.document.layers.Avatar
                visible: spec.visible && !root.fieldOnly
                x: root.sideAvatar ? (root.s.style === "Paper Key" ? root.fieldWidth : 0) : (root.width - width) / 2
                y: root.sideAvatar ? (root.fieldHeight - height) / 2 : 0
                width: root.sideAvatar ? (root.s.style === "Paper Key" ? 52 : 56) : root.s.avatarSize
                height: width
                Rectangle {
                    anchors.fill: parent
                    radius: root.s.style === "Frost Frame" || root.s.style === "Bento Lock" ? 16 : root.s.style === "Paper Key" ? 4 : width / 2
                    color: root.s.paletteSync ? root.s.line : root.s.style === "Paper Key" ? "#c7aa7e" : root.s.style === "Solar Dial" ? "#432724" : root.s.style === "Bento Lock" ? "#e4a7b9" : root.s.style === "Frost Frame" ? "#a0c9dc" : "#6d52a2"
                    border.width: root.s.style === "Circular" || root.s.style === "Solar Dial" ? 3 : 1
                    border.color: root.s.line
                    Image {
                        anchors.fill: parent
                        anchors.margins: 3
                        source: root.avatarSource
                        fillMode: Image.PreserveAspectCrop
                        visible: source.toString() !== ""
                        clip: true
                    }
                    Text {
                        anchors.centerIn: parent
                        text: "LS"
                        visible: root.avatarSource.toString() === ""
                        color: root.s.paletteSync ? root.s.color : root.s.style === "Solar Dial" ? "#ffe0a5" : root.s.style === "Paper Key" ? "#35291f" : root.s.style === "Bento Lock" ? "#321a2b" : root.s.style === "Frost Frame" ? "#162c49" : "#ffffff"
                        font.pixelSize: 16
                    }
                }
            }
            VisualLayer {
                spec: root.document.layers["Lock Icon"]
                visible: spec.visible && !root.fieldOnly
                x: root.fieldX + (root.s.style === "Redline" ? root.fieldWidth - 34 : root.s.style === "Copper Relay" ? -10 : 12)
                y: root.fieldY + (root.fieldHeight - height) / 2
                width: 22
                height: 24
                Rectangle {
                    anchors.centerIn: parent
                    width: 31
                    height: 31
                    radius: 16
                    color: "#442b26"
                    border.color: root.s.line
                    visible: root.s.style === "Copper Relay"
                }
                FieldMark {
                    anchors.centerIn: parent
                    width: 20
                    height: 20
                    kind: "lock"
                    lockMark: root.s.icon
                    ink: root.s.ink
                }
            }
            VisualLayer {
                id: inputLayer
                spec: root.document.layers["Password Input"]
                visible: root.canDrawMask
                x: root.fieldX
                y: root.fieldY
                width: root.fieldWidth
                height: root.fieldHeight
                Item {
                    id: slotViewport
                    x: root.fieldOnly ? root.maskLeft : root.document.layers["Lock Icon"].visible && root.s.style !== "Redline" ? 40 : 12
                    y: root.s.style === "Pearl Stack" && !root.fieldOnly ? 4 : 0
                    width: Math.max(0, parent.width - x - Math.max(root.previewControlReserve, root.fieldOnly ? root.maskRight : root.stackedControls ? 12 : root.document.layers["Submit Button"].visible ? 48 : root.s.style === "Redline" ? 40 : 12))
                    height: root.s.style === "Pearl Stack" && !root.fieldOnly ? 32 : parent.height
                    clip: true
                    Rectangle {
                        objectName: "locksmithMaskSelection"
                        x: root.rowX - 2
                        anchors.verticalCenter: parent.verticalCenter
                        width: root.rowWidth + 4
                        height: Math.min(parent.height - 2, root.slotSize + 4)
                        radius: 4
                        color: root.selectionColor
                        visible: root.allSelected && root.renderedCount > 0
                    }
                    Item {
                        id: glyphContainer
                        anchors.fill: parent
                        transform: Translate {
                            y: root.reaction === "processing" && root.s.waitMotion === "Бегущая точка" ? -root.reactionWave * 10 : 0
                        }
                        onWidthChanged: root.layoutGlyphs()
                        onHeightChanged: root.layoutGlyphs()
                    }
                    Text {
                        anchors.centerIn: parent
                        width: parent.width
                        horizontalAlignment: Text.AlignHCenter
                        elide: Text.ElideRight
                        visible: root.showOwnStatusText && root.characterCount === 0
                        color: root.s.ink
                        opacity: .75
                        font.pixelSize: 12
                        text: root.authState === "processing" ? root.tr("Обработка…") : root.placeholderText
                    }
                    Rectangle {
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.bottom: parent.bottom
                        height: 1
                        color: root.s.line
                        opacity: .45
                        visible: root.s.style === "Ultra Minimal"
                    }
                }
            }
            VisualLayer {
                spec: root.document.layers["Submit Button"]
                visible: spec.visible && !root.fieldOnly
                x: root.fieldX + (root.s.style === "Pearl Stack" ? (root.fieldWidth - width) / 2 : root.fieldWidth - width - 6)
                y: root.fieldY + (root.s.style === "Pearl Stack" ? root.fieldHeight - height - 6 : (root.fieldHeight - height) / 2)
                width: root.s.style === "Pearl Stack" ? root.fieldWidth * .72 : 32
                height: 30
                Rectangle {
                    anchors.fill: parent
                    radius: root.s.style === "Carbon Rail" || root.s.style === "Signal Tape" ? 3 : 12
                    color: root.s.line
                    opacity: .6
                }
                FieldMark {
                    anchors.centerIn: parent
                    width: 22
                    height: 22
                    kind: "submit"
                    ink: root.s.ink
                }
                MouseArea {
                    anchors.fill: parent
                    enabled: root.authState !== "processing"
                    onClicked: root.submitRequested()
                }
            }
            Item {
                visible: root.previewControls
                z: root.document.layers["Submit Button"].order + 1
                x: root.fieldX + root.fieldWidth - width - root.previewKeyboardRightMargin
                y: root.fieldY + (root.stackedControls ? 8 : (root.fieldHeight - height) / 2)
                width: 24
                height: 24
                FieldMark {
                    anchors.fill: parent
                    kind: root.authState === "processing" ? "busy" : "keyboard"
                    visible: root.previewKeyboardVisible || root.authState === "processing"
                    button: root.previewKeyboardVisible
                    highlighted: root.previewKeyboardOpen
                    reducedMotion: root.s.reduced
                    ink: root.s.ink
                    accent: root.s.line
                }
                MouseArea {
                    objectName: "locksmithPreviewKeyboardButton"
                    anchors.fill: parent
                    enabled: root.previewKeyboardVisible
                    activeFocusOnTab: enabled
                    Accessible.role: Accessible.Button
                    Accessible.name: root.tr("Экранная клавиатура")
                    Accessible.onPressAction: root.keyboardRequested()
                    Keys.onReturnPressed: root.keyboardRequested()
                    Keys.onSpacePressed: root.keyboardRequested()
                    onClicked: root.keyboardRequested()
                }
            }
            VisualLayer {
                spec: root.document.layers["Hint Text"]
                visible: spec.visible && !root.fieldOnly
                x: 0
                y: root.s.style === "Velvet Ribbon" ? 0 : root.fieldY + root.fieldHeight + 10
                width: root.width
                height: 18
                Text {
                    anchors.centerIn: parent
                    color: root.s.style === "Velvet Ribbon" ? "#f4c0d5" : "#d3c8e5"
                    opacity: .7
                    font.pixelSize: 12
                    text: root.hintText
                }
            }
            VisualLayer {
                spec: root.document.layers["Notifications Indicator"]
                visible: spec.visible && !root.fieldOnly
                x: 0
                y: root.fieldY + root.fieldHeight + 30
                width: root.width
                height: 18
                Text {
                    anchors.centerIn: parent
                    color: root.s.ink
                    font.pixelSize: 12
                    text: root.tr("2 уведомления")
                }
            }
        }
    }
}
