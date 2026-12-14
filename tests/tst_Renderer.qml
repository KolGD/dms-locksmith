import QtQuick
import QtTest
import "../qml/components"
import "../qml/editor"
import "../qml/core"
import "../qml/core/Catalog.js" as Catalog
import "../qml/core/Engine.js" as Engine

Item {
    width: 1100
    height: 800
    SettingsStore {
        id: store
    }
    LocksmithWidget {
        id: widget
        width: 340
        height: 150
        document: store.document
        visible: false
    }
    LabsEditor {
        id: editor
        anchors.fill: parent
        visible: true
    }
    TestCase {
        name: "LocksmithRenderer"
        when: windowShown
        function init() {
            widget.characterCount = 0;
            widget.shown = true;
            widget.authState = "idle";
            store.reset();
            wait(1);
        }
        function test_independentRapidInputAndDeletion() {
            for (var i = 1; i <= 8; i++) {
                widget.characterCount = i;
                wait(12);
            }
            compare(widget.renderedCount, 8);
            for (i = 7; i >= 0; i--) {
                widget.characterCount = i;
                wait(12);
            }
            compare(widget.renderedCount, 0);
            widget.characterCount = 5;
            compare(widget.renderedCount, 5);
            tryCompare(widget, "ghostCount", 0, 1800);
            compare(widget.renderedCount, 5);
        }
        function test_clearAndReducedMotionInterrupt() {
            widget.characterCount = 8;
            wait(20);
            widget.characterCount = 0;
            verify(widget.ghostCount > 0);
            store.setValue("reduced", true);
            tryCompare(widget, "ghostCount", 0);
            widget.characterCount = 4;
            compare(widget.renderedCount, 4);
            compare(widget.activeGlyphs[0].progress, 1);
            widget.shown = false;
            widget.shown = true;
            compare(widget.widgetPose[5], 1);
        }
        function test_previewKeyboardUsesOnlyDemoInput() {
            editor.demoCount = 0;
            editor.preview.shown = true;
            const keyboard = findChild(editor, "locksmithPreviewKeyboardButton");
            mouseClick(keyboard);
            verify(editor.demoKeyboardOpen);
            mouseClick(findChild(editor, "locksmithPreviewKeyA"));
            compare(editor.demoCount, 1);
            mouseClick(findChild(editor, "locksmithPreviewKeyBackspace"));
            compare(editor.demoCount, 0);
            mouseClick(findChild(editor, "locksmithPreviewKeyEnter"));
            compare(editor.demoState, "processing");
            verify(!editor.demoKeyboardOpen);
            editor.demoState = "idle";
        }
        function test_clockTransitionInBothPreviewModes() {
            editor.store.reset();
            editor.tab = "Animation Lab";
            editor.store.setValue("closeMotion", "Expand X");
            const trigger = Catalog.specs["Animation Lab"].find(spec => spec.key === "trigger");
            const stage = findChild(editor, "locksmithPreviewStageInput");
            const clock = findChild(editor.preview, "locksmithIdleDisplay");
            for (const fieldOnly of [true, false]) {
                editor.fieldPreview = fieldOnly;
                editor.write(trigger, "Часы → поле");
                tryCompare(editor.preview, "transitioning", false);
                tryCompare(clock, "opacity", 1);
                verify(clock.visible);

                mouseClick(stage, 20, 48);
                tryCompare(editor.preview, "shown", true);
                tryCompare(clock, "visible", false);
                mouseClick(stage, 20, 48);
                tryCompare(editor.preview, "shown", false);
                tryCompare(clock, "opacity", 1);
            }

            editor.store.setValue("autoHide", 1);
            keyClick(Qt.Key_Return);
            tryCompare(editor.preview, "shown", true);
            tryCompare(editor.preview, "shown", false);
            tryCompare(clock, "opacity", 1);
            editor.store.setValue("autoHide", 0);
            mouseClick(stage, 20, 48);
            tryCompare(clock, "visible", false);
            const replay = findChild(editor, "locksmithReplayTransition");
            mouseClick(replay);
            compare(editor.preview.shown, false);
            tryCompare(clock, "opacity", 1);
            verify(!editor.preview.shown);
            tryCompare(editor.preview, "shown", true);
            tryCompare(clock, "visible", false);
            editor.tab = "Стиль";
            editor.store.reset();
        }
        function test_stateInterruptAndOverflow() {
            widget.characterCount = 1000;
            verify(widget.renderedCount <= 128);
            widget.authState = "processing";
            wait(20);
            widget.authState = "error";
            widget.characterCount = 0;
            wait(20);
            widget.authState = "idle";
            widget.characterCount = 3;
            widget.shown = false;
            wait(20);
            widget.shown = true;
            tryCompare(widget, "transitioning", false, 1800);
            tryCompare(widget, "ghostCount", 0, 1800);
            compare(widget.renderedCount, 3);
            compare(widget.widgetPose[5], 1);
        }
        function test_fullRowAnimatesNewInputAndDeletion() {
            const limit = widget.displayLimit;
            verify(limit > 1);
            widget.characterCount = limit + 2;
            compare(widget.renderedCount, limit);
            tryCompare(widget.activeGlyphs[limit - 1], "progress", 1);
            const oldLast = widget.activeGlyphs[limit - 1];
            widget.characterCount++;
            compare(widget.renderedCount, limit);
            compare(widget.activeGlyphs[limit - 2], oldLast);
            const newest = widget.activeGlyphs[limit - 1];
            compare(newest.progress, 0);
            widget.characterCount--;
            verify(newest.deleting);
            compare(widget.renderedCount, limit);
            compare(widget.activeGlyphs[0].progress, 1);
            compare(widget.activeGlyphs[limit - 1], oldLast);
            tryCompare(widget, "ghostCount", 0);
        }
        function test_gradientStops() {
            widget.characterCount = 1;
            var position = widget.gradientPosition;
            wait(300);
            compare(widget.gradientPosition, position);
            widget.characterCount = 0;
            compare(widget.gradientPosition, position);
        }
        function test_allPresetsAndLabs() {
            var names = Object.keys(Catalog.styles);
            compare(names.length, 34);
            names.forEach(function (name) {
                editor.store.setValue("style", name);
                wait(2);
                compare(editor.store.appearance.style, name);
                verify(editor.preview.width > 0);
            });
            Catalog.tabs.forEach(function (tab) {
                editor.tab = tab;
                wait(5);
            });
            editor.tab = "Стиль";
            editor.store.reset();
        }
        function test_paletteUpdates() {
            store.setValue("paletteSync", true);
            widget.wallpaperPalette = ["#111111", "#eeeeee", "#ff0000", "#00ff00", "#0000ff"];
            const red = Qt.color(widget.s.pillA);
            verify(red.r > red.b);
            verify(Qt.color(widget.s.ink).hslLightness > 0.9);
            checkPaletteContrast();

            widget.wallpaperPalette = ["#eeeeee", "#111111", "#0000ff", "#ff0000", "#00ff00"];
            const blue = Qt.color(widget.s.pillA);
            verify(blue.b > blue.r);
            verify(Qt.color(widget.s.ink).hslLightness < 0.2);
            checkPaletteContrast();

            widget.wallpaperPalette = ["#111111", "#eeeeee", "#777777", "#999999", "#000000"];
            compare(Qt.color(widget.s.pillA).hslSaturation, 0);
            store.setValue("paletteSync", false);
            compare(widget.s.pillA, store.appearance.pillA);
            compare(widget.s.tileColor, store.appearance.tileColor);
            compare(widget.s.ink, store.appearance.ink);
        }
        function checkPaletteContrast() {
            function luminance(color) {
                const c = Qt.color(color);
                function linear(x) {
                    return x <= 0.04045 ? x / 12.92 : Math.pow((x + 0.055) / 1.055, 2.4);
                }
                return 0.2126 * linear(c.r) + 0.7152 * linear(c.g) + 0.0722 * linear(c.b);
            }

            const ink = luminance(widget.s.ink);
            for (const role of ["color", "pillA", "pillB", "pillC", "tileColor", "tileAlt"]) {
                verify(Qt.color(widget.s[role]).hslSaturation <= 0.25, role);
                const fill = luminance(widget.s[role]);
                const contrast = (Math.max(ink, fill) + 0.05) / (Math.min(ink, fill) + 0.05);
                verify(contrast >= 4.5, role + " contrast: " + contrast);
            }
        }
        function test_capture() {
            editor.tab = "Стиль";
            editor.store.reset();
            editor.demoCount = 4;
            editor.store.setValue("reduced", true);
            wait(1000);
            var done = false;
            editor.grabToImage(function (result) {
                result.saveToFile("/tmp/locksmith-labs-preview.png");
                done = true;
            });
            tryVerify(function () {
                return done;
            });
        }
    }
}
