QT_BIN ?= /usr/lib/qt6/bin

.PHONY: preview check test import-reference format
preview:
	qs -p .

test:
	node tests/engine.test.mjs
	python3 -m unittest discover -s tests -p 'test_*.py'
	python3 tools/test-quickshell.py
	QT_QPA_PLATFORM=offscreen QT_QPA_PLATFORMTHEME=basic QT_QUICK_CONTROLS_STYLE=Material QSG_RHI_BACKEND=opengl $(QT_BIN)/qmltestrunner -input tests -import tests/mocks -o -,txt

check: test
	$(QT_BIN)/qmllint -I tests/mocks qml/core/*.qml qml/components/*.qml qml/editor/*.qml integration/DmsFieldAdapter.qml Settings.qml LocksmithPlugin.qml shell.qml

import-reference:
	node tools/import-reference.mjs
	node tools/export-schema.mjs

format:
	$(QT_BIN)/qmlformat -i qml/core/*.qml qml/components/*.qml qml/editor/*.qml integration/DmsFieldAdapter.qml Settings.qml LocksmithPlugin.qml shell.qml tests/*.qml
