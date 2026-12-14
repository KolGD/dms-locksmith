#!/usr/bin/env python3
"""Run real Quickshell FileView I/O in an isolated, offscreen test config."""
import os
from pathlib import Path
import shutil
import subprocess
import tempfile

root = Path(__file__).resolve().parents[1]
with tempfile.TemporaryDirectory(prefix="locksmith-qs-") as folder:
    base = Path(folder)
    config = base / "config"
    config.mkdir()
    shutil.copytree(root / "qml/core", config / "qml/core")
    shutil.copy(root / "tests/quickshell/shell.qml", config / "shell.qml")
    runtime = base / "runtime"
    runtime.mkdir(mode=0o700)
    env = dict(os.environ, XDG_RUNTIME_DIR=str(runtime), QT_QPA_PLATFORM="offscreen",
               QT_QPA_PLATFORMTHEME="basic", QT_QUICK_BACKEND="software",
               QT_QUICK_CONTROLS_STYLE="Material", XDG_CACHE_HOME=str(base / "cache"),
               XDG_DATA_HOME=str(base / "data"), XDG_STATE_HOME=str(base / "state"))
    env.pop("WAYLAND_DISPLAY", None)
    result = subprocess.run(["qs", "-p", str(config), "--no-color"], env=env, text=True,
                            stdout=subprocess.PIPE, stderr=subprocess.STDOUT, timeout=8)
    print(result.stdout)
    if result.returncode or "PERSISTENCE PASS" not in result.stdout or "PERSISTENCE FAIL" in result.stdout:
        raise SystemExit(1)
