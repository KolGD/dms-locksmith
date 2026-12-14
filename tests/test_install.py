import os
from pathlib import Path
import shutil
import subprocess
import tempfile
import unittest
from test_integration import adapter


ROOT = Path(__file__).resolve().parents[1]


class InstallerTest(unittest.TestCase):
    def setUp(self):
        workspace = tempfile.TemporaryDirectory(prefix="locksmith-install-")
        self.addCleanup(workspace.cleanup)
        self.base = Path(workspace.name)
        self.config = self.base / "config space"
        self.data = self.base / "data space"
        self.bin = self.base / "bin"
        self.bin.mkdir()
        self.link = self.config / "dms/plugins/Locksmith"
        self.env = dict(os.environ, XDG_CONFIG_HOME=str(self.config), XDG_DATA_HOME=str(self.data),
                        PATH=f"{self.bin}{os.pathsep}{os.environ['PATH']}")
        self.executable("dms", '#!/bin/sh\nprintf "dms v2.1.2\\n"\n')

    def executable(self, name, text):
        program = self.bin / name
        program.write_text(text)
        program.chmod(0o755)

    def install(self, *arguments):
        return subprocess.run(["bash", str(ROOT / "install.sh"), *arguments], cwd=self.base,
                              env=self.env, capture_output=True, text=True)

    def test_register_again_and_remove_owned_symlink(self):
        self.assertEqual(self.install().returncode, 0)
        self.assertEqual(self.link.resolve(), ROOT)
        self.assertEqual(self.install("--plugin-only").returncode, 0)
        settings = self.config / "dms/plugin_settings.json"
        settings.write_text('{"locksmith":{}}\n')
        self.assertEqual(self.install("--uninstall").returncode, 0)
        self.assertFalse(self.link.is_symlink())
        self.assertEqual(settings.read_text(), '{"locksmith":{}}\n')

    def test_preserve_an_unrelated_installation(self):
        self.link.mkdir(parents=True)
        marker = self.link / "plugin.json"
        marker.write_text("{}")
        for args in ((), ("--uninstall",)):
            self.assertNotEqual(self.install(*args).returncode, 0)
            self.assertEqual(marker.read_text(), "{}")

    def test_refuse_unmatched_dms_before_installing(self):
        self.executable("dms", '#!/bin/sh\nprintf "dms v2.1.3\\n"\n')
        result = self.install("--with-adapter")
        self.assertNotEqual(result.returncode, 0)
        self.assertIn("adapter requires DMS 2.1.2", result.stderr)
        self.assertFalse(self.config.exists())
        self.assertFalse(self.data.exists())

    def test_prepare_and_reuse_patched_checkout(self):
        source = Path(os.environ.get("DMS_SOURCE", "/tmp/locksmith-dms/LockAuthWidget.qml"))
        files = [adapter.REL, adapter.SERVICE_REL, adapter.SCREEN_REL, adapter.LAYER_REL]
        upstream = [source / name if source.is_dir() else source.with_name(Path(name).name) for name in files]
        if not all(path.is_file() for path in upstream):
            self.skipTest("Set DMS_SOURCE to an unmodified DMS v2.1.2 checkout")

        fixture = self.base / "upstream"
        for original, name in zip(upstream, files):
            destination = fixture / name
            destination.parent.mkdir(parents=True, exist_ok=True)
            shutil.copy(original, destination)
        (fixture / "quickshell/shell.qml").write_text("import QtQuick\nItem {}\n")
        (fixture / "quickshell/DCommon").mkdir()
        git = shutil.which("git")
        subprocess.run([git, "init", "-q", str(fixture)], check=True)
        self.env.update(LOCKSMITH_TEST_GIT=git, LOCKSMITH_TEST_SOURCE=str(fixture))
        # Mock the network checkout and its revision metadata. Apply the real patch using Git.
        self.executable("git", """#!/usr/bin/env bash
set -euo pipefail
if [[ $1 == clone ]]; then
    cp -a -- "$LOCKSMITH_TEST_SOURCE" "${@: -1}"
elif [[ $1 == -C && $3 == rev-parse ]]; then
    printf '43255a46ea01e9d0de1fe8ce9897c0d71566b2a8\\n'
elif [[ $1 == -C && $3 == submodule ]]; then
    printf ' 0877466a25b8e191a865bf75d0e500de6351ae04 dux-qml-common\\n'
elif [[ $1 == -C && $3 == show && $4 == HEAD:* ]]; then
    cat -- "$LOCKSMITH_TEST_SOURCE/${4#HEAD:}"
else
    exec "$LOCKSMITH_TEST_GIT" "$@"
fi
""")
        result = self.install("--with-adapter")
        self.assertEqual(result.returncode, 0, result.stderr)
        checkout = self.data / "locksmith/dux-shell-v2.1.2"
        self.assertIn("locksmithFieldAdapterVersion: 2", (checkout / "quickshell/Services/PluginService.qml").read_text())
        self.assertEqual(self.link.resolve(), ROOT)
        (checkout / adapter.REL).write_text(adapter.legacy_auth_widget(upstream[0].read_text()))
        shutil.copy(upstream[2], checkout / adapter.SCREEN_REL)
        shutil.copy(upstream[3], checkout / adapter.LAYER_REL)
        result = self.install("--with-adapter")
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual((checkout / adapter.REL).read_text(), adapter.patched(upstream[0].read_text()))
        (checkout / adapter.REL).write_text(adapter.motion_auth_widget(upstream[0].read_text()))
        result = self.install("--with-adapter")
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual((checkout / adapter.REL).read_text(), adapter.patched(upstream[0].read_text()))
        self.assertEqual((checkout / adapter.SCREEN_REL).read_text(), adapter.patched_lock_screen(upstream[2].read_text()))
        self.assertEqual((checkout / adapter.LAYER_REL).read_text(), adapter.patched_widget_layer(upstream[3].read_text()))
        (checkout / adapter.REL).write_text(adapter.idle_auth_widget(upstream[0].read_text()))
        result = self.install("--with-adapter")
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual((checkout / adapter.REL).read_text(), adapter.patched(upstream[0].read_text()))
        (checkout / adapter.REL).write_text(adapter.clock_auth_widget(upstream[0].read_text()))
        shutil.copy(upstream[3], checkout / adapter.LAYER_REL)
        result = self.install("--with-adapter")
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual((checkout / adapter.REL).read_text(), adapter.patched(upstream[0].read_text()))
        drop_in = self.config / "systemd/user/dms.service.d/90-locksmith.conf"
        self.assertFalse(drop_in.exists())
        drop_in.parent.mkdir(parents=True)
        other_override = drop_in.with_name("override.conf")
        other_override.write_text("[Service]\nEnvironment=QS_ICON_THEME=breeze-dark\n")
        drop_in.write_text("user override\n")
        result = self.install("--with-adapter", "--systemd")
        self.assertNotEqual(result.returncode, 0)
        self.assertEqual(drop_in.read_text(), "user override\n")
        drop_in.unlink()

        for _ in range(2):
            result = self.install("--with-adapter", "--systemd")
            self.assertEqual(result.returncode, 0, result.stderr)
            self.assertIn("already applied", result.stdout)
            self.assertIn(f'Environment="DMS_SHELL_DIR={checkout / "quickshell"}"\n', drop_in.read_text())

        result = self.install("--uninstall")
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertFalse(drop_in.exists())
        self.assertFalse(self.link.exists())
        self.assertTrue(checkout.exists())
        self.assertEqual(other_override.read_text(), "[Service]\nEnvironment=QS_ICON_THEME=breeze-dark\n")
