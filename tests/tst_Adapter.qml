import QtQuick
import QtTest
import qs.Services
import qs.Common
import "../integration"
import "../qml/core/Catalog.js" as Catalog
import "../qml/core/Engine.js" as Engine
import ".." as Project

Item {
    width: 1100
    height: 900
    DmsFieldAdapter {
        id: adapter
        width: 300
        height: 52
    }
    Project.Settings {
        id: settingsPanel
        width: 560
        height: implicitHeight
        visible: false
        pluginService: PluginService
    }
    Project.LocksmithPlugin {
        pluginId: "locksmith"
        pluginService: PluginService
    }
    Loader {
        id: reopenedCard
        active: false
        sourceComponent: Project.Settings {
            width: 560
            height: implicitHeight
            visible: false
            pluginService: PluginService
        }
    }
    TestCase {
        name: "DmsAdapter"
        when: windowShown
        function test_embeddedEditorUsesCardWidthAndHeight() {
            settingsPanel.visible = true;
            const editor = findChild(settingsPanel, "locksmithSettingsEditor");
            const language = findChild(settingsPanel, "locksmithLanguage");
            verify(editor.embedded);
            verify(editor.fieldPreview);
            verify(editor.width <= settingsPanel.width);
            verify(editor.preview.width > 0);
            verify(settingsPanel.height > editor.height);
            language.activated(1);
            compare(editor.language, "ru");
            language.activated(0);
            compare(editor.language, "en");
            const styleHeight = settingsPanel.height;
            editor.tab = "Character Lab";
            tryVerify(() => settingsPanel.height > styleHeight);
            const longHeight = settingsPanel.height;
            editor.tab = "Стиль";
            tryVerify(() => settingsPanel.height < longHeight);
            settingsPanel.visible = false;
        }
        function test_cursorSelectionAndStockFallback() {
            var visual = findChild(adapter, "locksmithFieldVisual");
            var selection = findChild(adapter, "locksmithMaskSelection");
            adapter.characterCount = 60;
            compare(visual.firstVisibleSlot, 60 - visual.renderedCount);
            adapter.cursorPosition = 0;
            compare(visual.firstVisibleSlot, 0);
            var startX = adapter.cursorX;
            adapter.cursorPosition = 2;
            verify(adapter.cursorX > startX);
            adapter.cursorPosition = 60;
            verify(adapter.cursorX < adapter.width - adapter.maskLeft - adapter.maskRight);
            adapter.allSelected = true;
            verify(selection.visible);
            compare(visual.activeGlyphs[0].settings.ink, Theme.onPrimary);
            adapter.width = adapter.maskLeft + adapter.maskRight;
            verify(!adapter.canDrawMask);
            verify(!selection.visible);
            adapter.width = 300;
            var hiddenInput = Engine.fresh(Catalog);
            hiddenInput.layers["Password Input"].visible = false;
            PluginService.savePluginData("locksmith", "document", hiddenInput);
            verify(!adapter.canDrawMask);
            PluginService.savePluginData("locksmith", "document", Engine.fresh(Catalog));
            verify(adapter.canDrawMask);
            adapter.allSelected = false;
            adapter.characterCount = 0;
            adapter.cursorPosition = Qt.binding(function () {
                return adapter.characterCount;
            });
        }
        function test_optInIndependentOfPluginEnabled() {
            PluginService.savePluginData("locksmith", "enabled", true);
            PluginService.savePluginData("locksmith", "fieldAdapterEnabled", false);
            settingsPanel.visible = true;
            const stock = findChild(settingsPanel, "locksmithModeStock");
            const custom = findChild(settingsPanel, "locksmithModeCustom");
            PluginService.locksmithFieldAdapterVersion = 0;
            verify(!settingsPanel.adapterAvailable);
            verify(!custom.enabled);
            verify(stock.checked);
            verify(!settingsPanel.adapterEnabled);
            PluginService.locksmithFieldAdapterVersion = 2;
            mouseClick(custom);
            verify(settingsPanel.adapterEnabled);
            verify(custom.checked);
            mouseClick(stock);
            verify(!settingsPanel.adapterEnabled);
            verify(stock.checked);
            verify(PluginService.loadPluginData("locksmith", "enabled", false));
            settingsPanel.visible = false;
        }
        function test_previewModesApplyImmediatelyAndSurviveReopening() {
            PluginService.savePluginData("locksmith", "document", Engine.fresh(Catalog));
            PluginService.savePluginData("locksmith", "fieldAdapterEnabled", false);
            PluginService.savePluginData("locksmith", "previewMode", "field");
            settingsPanel.visible = true;
            const editor = findChild(settingsPanel, "locksmithSettingsEditor");
            const selector = findChild(editor, "locksmithPreviewMode");
            const fieldHeight = editor.preview.height;
            verify(editor.preview.fieldOnly);

            selector.forceActiveFocus();
            keyClick(Qt.Key_Down);
            tryCompare(editor.preview, "fieldOnly", false);
            verify(editor.preview.height > fieldHeight);
            compare(PluginService.loadPluginData("locksmith", "previewMode", ""), "full");
            verify(!PluginService.loadPluginData("locksmith", "fieldAdapterEnabled", true));

            reopenedCard.active = true;
            const reloaded = findChild(reopenedCard.item, "locksmithSettingsEditor");
            compare(findChild(reloaded, "locksmithPreviewMode").currentIndex, 1);
            verify(!reloaded.preview.fieldOnly);

            keyClick(Qt.Key_Up);
            tryCompare(editor.preview, "fieldOnly", true);
            compare(editor.preview.height, fieldHeight);
            compare(PluginService.loadPluginData("locksmith", "previewMode", ""), "field");
            reopenedCard.active = false;
            settingsPanel.visible = false;
        }
        function test_languageAndNativePlaceholder() {
            PluginService.savePluginData("locksmith", "language", "en");
            compare(adapter.placeholderText, "Password…");
            PluginService.savePluginData("locksmith", "language", "ru");
            compare(settingsPanel.language, "ru");
            compare(adapter.placeholderText, "Пароль…");
            const doc = Engine.fresh(Catalog);
            doc.appearance.showPlaceholder = false;
            PluginService.savePluginData("locksmith", "document", doc);
            compare(adapter.placeholderText, "");
            PluginService.savePluginData("locksmith", "language", "en");
            PluginService.savePluginData("locksmith", "document", Engine.fresh(Catalog));
        }
        function test_presetLibraryPersistsSeparateFromFieldSelection() {
            const editor = findChild(settingsPanel, "locksmithSettingsEditor");
            editor.store.setValue("style", "Porcelain");
            verify(editor.library.add("Morning", editor.store.document));
            editor.store.setValue("style", "Classic Pill");
            verify(!editor.library.add("morning", editor.store.document));
            verify(editor.library.rename(0, "Evening"));
            const stored = PluginService.loadPluginData("locksmith", "customPresets", []);
            compare(stored[0].document.appearance.style, "Porcelain");
            editor.library.restore([]);
            settingsPanel.reload();
            compare(editor.library.entries[0].name, "Evening");
            verify(editor.store.importDocument(JSON.stringify(editor.library.entries[0].document)));
            compare(editor.store.appearance.style, "Porcelain");
            editor.library.update(0, Engine.fresh(Catalog));
            compare(editor.library.entries[0].document.appearance.style, "Classic Pill");
            editor.library.remove(0);
            compare(PluginService.loadPluginData("locksmith", "customPresets", []).length, 0);
        }
        function test_countsStateAndPalette() {
            const doc = Engine.fresh(Catalog);
            doc.appearance.autoHide = 5;
            PluginService.savePluginData("locksmith", "document", doc);
            compare(adapter.autoHideSeconds, 5);
            var visual = findChild(adapter, "locksmithFieldVisual");
            verify(visual !== null);
            adapter.characterCount = 5;
            compare(visual.characterCount, 5);
            verify(visual.renderedCount > 0);
            adapter.authState = "processing";
            compare(visual.authState, "processing");
            adapter.authState = "error";
            adapter.characterCount = 0;
            adapter.emptyBackspace();
            adapter.authState = "success";
            verify(!visual.shown);
            adapter.authState = "idle";
            verify(visual.shown);
            adapter.maskVisible = false;
            verify(!visual.maskVisible);
            adapter.maskVisible = true;
        }
        function test_reloadAndBadDataFallback() {
            var doc = Engine.applyStyle(Engine.fresh(Catalog), "Porcelain", Catalog);
            PluginService.savePluginData("locksmith", "document", doc);
            compare(adapter.document.appearance.style, "Porcelain");
            PluginService.savePluginData("locksmith", "document", {
                version: 999
            });
            compare(adapter.document.appearance.style, "Classic Pill");
            PluginService.savePluginData("locksmith", "document", Engine.fresh(Catalog));
            settingsPanel.reload();
        }
        function test_startShapeIsVisibleAtEntryAndUpdatesFromSettings() {
            const editor = findChild(settingsPanel, "locksmithSettingsEditor");
            const visual = findChild(adapter, "locksmithFieldVisual");
            const startSpec = Catalog.specs["Character Lab"].find(spec => spec.key === "start");
            const original = adapter.document;
            const doc = Engine.fresh(Catalog);
            doc.appearance.distance = 45;
            PluginService.savePluginData("locksmith", "document", doc);
            editor.tab = "Character Lab";
            const sample = findChild(editor, "startShapeSample");
            verify(sample);

            for (const shape of ["Полоса", "Звезда"]) {
                editor.write(startSpec, shape);
                compare(sample.pose.from, shape);
                adapter.characterCount = 0;
                adapter.characterCount = 1;
                const glyph = visual.activeGlyphs[0];
                compare(glyph.pose.from, shape);
                verify(glyph.pose.y > 0);
                verify(glyph.pose.y + glyph.height * glyph.pose.scale / 200 <= adapter.height / 2);
                glyph.finish();
                compare(glyph.pose.from, doc.appearance.end);
            }

            adapter.characterCount = 0;
            editor.tab = "Стиль";
            PluginService.savePluginData("locksmith", "document", original);
        }
        function test_hostReducedMotion() {
            var visual = findChild(adapter, "locksmithFieldVisual");
            Theme.currentAnimationBaseDuration = 0;
            verify(visual.s.reduced);
            Theme.currentAnimationBaseDuration = 250;
        }
        function test_nativeFieldUsesSelectedOpeningMotion() {
            const visual = findChild(adapter, "locksmithFieldVisual");
            const doc = Engine.fresh(Catalog);
            doc.appearance.openMotion = "GNOME Dialog";
            doc.appearance.openTime = 140;
            doc.appearance.closeMotion = "GNOME Dialog";
            PluginService.savePluginData("locksmith", "document", doc);
            adapter.hostFieldShown = false;
            verify(!visual.transitioning);
            compare(adapter.hostFieldPose[5], 0);

            adapter.hostFieldShown = true;
            verify(visual.transitioning);
            compare(adapter.hostFieldPose[3], 0.025);
            compare(visual.paintPose[3], 1);
            compare(adapter.hostClockScale.y, 1);
            visual.transitionT = 0.25;
            verify(adapter.hostClockScale.y > 0.025 && adapter.hostClockScale.y < 1);
            tryCompare(visual, "transitioning", false);
            compare(adapter.hostFieldPose[3], 1);
            compare(adapter.hostFieldPose[5], 1);
            adapter.hostFieldShown = false;
            compare(adapter.hostClockScale.y, 0.025);
            visual.transitionT = 0.25;
            verify(adapter.hostClockScale.y > 0.025 && adapter.hostClockScale.y < 1);
            tryCompare(visual, "transitioning", false);
            compare(adapter.hostClockScale.y, 1);
            adapter.hostFieldShown = null;
        }
        function test_nativeStatusMarkRespectsReducedMotion() {
            const mark = createTemporaryObject(adapter.fieldMark, adapter, {
                kind: "busy"
            });
            verify(mark);
            tryVerify(() => mark.phase > 0);
            Theme.currentAnimationBaseDuration = 0;
            verify(mark.reducedMotion);
            const phase = mark.phase;
            wait(80);
            compare(mark.phase, phase);
            Theme.currentAnimationBaseDuration = 250;
        }
        function test_repeatedAuthFailureReplaysEffect() {
            var visual = findChild(adapter, "locksmithFieldVisual");
            adapter.authState = "error";
            tryCompare(visual, "reactionT", 1);
            adapter.authFailed();
            compare(visual.reaction, "error");
            compare(visual.reactionT, 0);
            tryCompare(visual, "reactionT", 1);
            adapter.authState = "idle";
        }
    }
}
