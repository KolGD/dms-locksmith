import hashlib
import importlib.util
import os
from pathlib import Path
import subprocess
import tempfile
import unittest

ROOT = Path(__file__).resolve().parents[1]
spec = importlib.util.spec_from_file_location("adapter", ROOT / "tools/prepare-dms-adapter.py")
adapter = importlib.util.module_from_spec(spec)
spec.loader.exec_module(adapter)

class IntegrationTest(unittest.TestCase):
    def test_patch_is_reproducible_and_keeps_native_input(self):
        # Reconstruct exact upstream file from our checked-in patch using an optional fixture.
        fixture = Path(os.environ.get("DMS_SOURCE", "/tmp/locksmith-dms/LockAuthWidget.qml"))
        service_fixture = fixture / adapter.SERVICE_REL if fixture.is_dir() else fixture.with_name("PluginService.qml")
        screen_fixture = fixture / adapter.SCREEN_REL if fixture.is_dir() else fixture.with_name("LockScreenContent.qml")
        layer_fixture = fixture / adapter.LAYER_REL if fixture.is_dir() else fixture.with_name("WidgetEditLayer.qml")
        if fixture.is_dir():
            fixture = fixture / adapter.REL
        if not all(path.is_file() for path in (fixture, service_fixture, screen_fixture, layer_fixture)):
            self.skipTest("Set DMS_SOURCE to an unmodified DMS v2.1.2 checkout")
        original = fixture.read_text()
        service_source = service_fixture.read_text()
        self.assertEqual(hashlib.sha256(original.encode()).hexdigest(), adapter.EXPECTED)
        self.assertEqual(hashlib.sha256(service_source.encode()).hexdigest(), adapter.SERVICE_EXPECTED)
        updated = adapter.patched(original)
        start = "                FocusScope {\n                    id: passwordField"
        end = "                KeyboardController {"
        before = original[original.index(start):original.index(end)]
        after = updated[updated.index(start):updated.index(end)]
        # Empty Backspace styling and the reveal controls leave native input and submission intact.
        hook = """                        if (cursorPosition === 0) {
                            if (text.length === 0 && locksmithLoader.item)
                                locksmithLoader.item.emptyBackspace();
                            return;
                        }"""
        after = after.replace(hook, "                        if (cursorPosition === 0)\n                            return;")
        after = after.replace("""                            if (root.dismissLocksmithInput()) {
                                event.accepted = true;
                                return;
                            }
""", "")
        after = after.replace("""                            if (root.locksmithHideUntilTyping && !root.showPasswordField) {
                                root.lockHost.setInputRevealed(true);
                                event.accepted = true;
                                return;
                            }
""", "")
        self.assertEqual(before, after)
        with tempfile.TemporaryDirectory() as folder:
            target = Path(folder) / adapter.REL
            target.parent.mkdir(parents=True)
            target.write_text(original)
            service = Path(folder) / adapter.SERVICE_REL
            service.parent.mkdir(parents=True)
            service.write_text(service_source)
            screen = Path(folder) / adapter.SCREEN_REL
            screen.write_text(screen_fixture.read_text())
            layer = Path(folder) / adapter.LAYER_REL
            layer.parent.mkdir(parents=True)
            layer.write_text(layer_fixture.read_text())
            subprocess.run(["git", "apply", str(ROOT / "integration/dms-v2.1.2.patch")], cwd=folder, check=True)
            self.assertEqual(target.read_text(), updated)
            self.assertEqual(service.read_text(), adapter.patched_service(service_source))
            self.assertEqual(screen.read_text(), adapter.patched_lock_screen(screen_fixture.read_text()))
            self.assertEqual(layer.read_text(), adapter.patched_widget_layer(layer_fixture.read_text()))
        # Only the count crosses the visual boundary.
        self.assertIn('value: root.demoMode ? 6 : root.passwordBuffer.length', updated)
        self.assertNotIn('passwordBuffer:', (ROOT / "integration/DmsFieldAdapter.qml").read_text())
        self.assertIn('return root.pam.authPromptText;\n                        if (root.locksmithReady)\n'
                      '                            return locksmithLoader.item.placeholderText;', updated)
        self.assertNotIn("root.locksmithReady && passwordBox.focusRingShown", updated)
        self.assertIn("ringWidth: root.locksmithReady ? 0 : Theme.avatarRingWidth", updated)
        self.assertIn("return focusRingShown ? Math.max(Theme.outlineWidth, Theme.focusRingWidth)", updated)
        self.assertIn('kind: root.unlocking ? "success" : "busy"', updated)
        self.assertIn("visible: locksmithStatus.status !== Loader.Ready && (root.pam?.authBusy ?? false)", updated)
        keyboard_code = """                    onClicked: {
                        if (keyboardController.isKeyboardActive)
                            keyboardController.hide();
                        else
                            keyboardController.show();
                    }"""
        self.assertIn(keyboard_code, original)
        self.assertIn(keyboard_code, updated)
        self.assertIn('kind: "keyboard"\n                        button: true\n'
                      '                        highlighted: keyboardController.isKeyboardActive', updated)
        self.assertIn("running: root.locksmithAutoHideSeconds > 0 && root.inputRevealed\n", updated)
        self.assertIn("onPasswordBufferChanged: {\n        if (locksmithAutoHide.running)\n            locksmithAutoHide.restart()", updated)
        self.assertIn("opacity: 1 - passwordBox.opacity", updated)
        self.assertIn("Builtins.DesktopClockWidget {", updated)
        self.assertIn('config: root.locksmithClockInstance?.config ?? { style: "expressive" }', updated)
        self.assertIn('property: "hostFieldShown"\n                        value: root.showPasswordField', updated)
        self.assertIn("yScale: root.locksmithPose?.[3] ?? 1", updated)
        self.assertIn("yScale: root.locksmithClockScale.y", updated)
        self.assertIn("anchors.topMargin: Theme.spacingS + root.locksmithClockOverhang", updated)
        self.assertIn("Theme.spacingS + locksmithClockOverhang + belowField.implicitHeight", updated)

    def test_rejects_other_upstream_versions(self):
        with tempfile.TemporaryDirectory() as folder:
            path = Path(folder) / "LockAuthWidget.qml"
            path.write_text("Item {}")
            result = subprocess.run(["python3", str(ROOT / "tools/prepare-dms-adapter.py"), str(path)],
                                    capture_output=True, text=True)
            self.assertNotEqual(result.returncode, 0)
            self.assertIn("does not match DMS v2.1.2", result.stderr)

if __name__ == "__main__":
    unittest.main()
