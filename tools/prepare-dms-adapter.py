#!/usr/bin/env python3
"""Stage the minimal visual patch. Never writes to the supplied DMS checkout."""
import argparse
import difflib
import hashlib
from pathlib import Path
import subprocess

REL = "quickshell/Modules/Lock/Widgets/LockAuthWidget.qml"
SERVICE_REL = "quickshell/Services/PluginService.qml"
SCREEN_REL = "quickshell/Modules/Lock/LockScreenContent.qml"
LAYER_REL = "quickshell/Modules/Plugins/WidgetEditLayer.qml"
# Upstream tag v2.1.2, commit 43255a46ea01e9d0de1fe8ce9897c0d71566b2a8.
EXPECTED = "054efb23beac923578940c4c0d894b04f98f41453e6cc63b1f96cd6fad3ae5a1"
SERVICE_EXPECTED = "d3c9acf5f56804ea3c9045e2b67fe2a6af4e52fda1f6a5ca47ca199be2bfd1ae"
SCREEN_EXPECTED = "d529fac1d160bcd5d325453c053a1b475b7b53dd3606325a05745dddf9d9e5a7"
LAYER_EXPECTED = "dd34e263a7f4abc1d56dfba39546dac20f0f3caab4cfdd93c1cac0ff9c9274ec"

def legacy_auth_widget(source):
    def replace(old, new):
        nonlocal source
        if source.count(old) != 1:
            raise ValueError("Unexpected source context: " + old[:80])
        source = source.replace(old, new, 1)

    replace("    property int typedCount: 0", """    // Optional Locksmith visual adapter. Missing/disabled plugin leaves stock visuals intact.
    property bool locksmithOptIn: PluginService.loadPluginData("locksmith", "fieldAdapterEnabled", false) === true
    readonly property bool locksmithRequested: locksmithOptIn && PluginService.isPluginLoaded("locksmith")
        && !(lockHost?.greeterPreview ?? false)
    readonly property bool locksmithReady: locksmithLoader.status === Loader.Ready
        && (locksmithLoader.item?.adapterVersion ?? 0) >= 2
    readonly property bool locksmithMaskActive: locksmithReady && (locksmithLoader.item?.canDrawMask ?? false)
    readonly property Component locksmithMark: locksmithReady ? (locksmithLoader.item.fieldMark ?? null) : null

    // Artwork only. The parent DMS control owns its input and accessible action.
    component LocksmithControl: Loader {
        id: control
        required property string kind
        property bool button: false
        property bool highlighted: false
        anchors.centerIn: parent
        width: Math.min(parent.width, 24)
        height: Math.min(parent.height, 24)
        Binding {
            target: control.item
            property: "kind"
            value: control.kind
            when: control.status === Loader.Ready
        }
        Binding {
            target: control.item
            property: "button"
            value: control.button
            when: control.status === Loader.Ready
        }
        Binding {
            target: control.item
            property: "highlighted"
            value: control.highlighted
            when: control.status === Loader.Ready
        }
    }

    property int typedCount: 0""")
    replace('readonly property string style: cfg.style ?? "expressive"',
            'readonly property string style: locksmithReady ? "pill" : (cfg.style ?? "expressive")')
    replace('    implicitWidth: ring ? ringSize : Math.min(LockMetrics.passwordRowWidth, (lockHost?.width ?? LockMetrics.passwordRowWidth) - Theme.spacingXL * 2)',
            '''    readonly property real locksmithRowWidth: locksmithReady
        ? locksmithLoader.item.fieldWidth
            + (showProfileImage && locksmithLoader.item.showAvatar ? locksmithLoader.item.avatarSize + Theme.spacingM : 0)
        : LockMetrics.passwordRowWidth
    implicitWidth: ring ? ringSize : Math.min(locksmithRowWidth, (lockHost?.width ?? locksmithRowWidth) - Theme.spacingXL * 2)''')
    replace('                Layout.preferredWidth: LockMetrics.avatarSize',
            '                Layout.preferredWidth: root.locksmithReady ? locksmithLoader.item.avatarSize : LockMetrics.avatarSize')
    replace('                ringWidth: Theme.avatarRingWidth',
            '                ringWidth: root.locksmithReady ? 0 : Theme.avatarRingWidth')
    replace('                Layout.preferredHeight: LockMetrics.fieldHeight\n                imageSource:',
            '                Layout.preferredHeight: root.locksmithReady ? locksmithLoader.item.avatarSize : LockMetrics.fieldHeight\n                imageSource:')
    replace('                visible: root.showProfileImage && !root.ring',
            '                visible: root.showProfileImage && !root.ring && (!root.locksmithReady || locksmithLoader.item.showAvatar)')
    replace('            Layout.fillWidth: true\n\n            DCircularImage {',
            '''            Layout.fillWidth: true
            Layout.maximumWidth: root.locksmithReady ? root.locksmithRowWidth : Infinity
            Layout.alignment: root.locksmithReady ? Qt.AlignHCenter : Qt.AlignLeft

            DCircularImage {''')
    replace("            errorShake.restart();", """            if (root.locksmithReady)
                locksmithLoader.item.authFailed();
            else
                errorShake.restart();""")
    replace("                        if (cursorPosition === 0)\n                            return;\n                        const pos = cursorPosition;\n                        root.lockHost.passwordEdited(text.slice(0, pos - 1)",
            """                        if (cursorPosition === 0) {
                            if (text.length === 0 && locksmithLoader.item)
                                locksmithLoader.item.emptyBackspace();
                            return;
                        }
                        const pos = cursorPosition;
                        root.lockHost.passwordEdited(text.slice(0, pos - 1)""")
    replace("Layout.preferredHeight: root.ring ? 0 : LockMetrics.fieldHeight",
            "Layout.preferredHeight: root.locksmithReady ? Math.max(Theme.buttonHeightXS, locksmithLoader.item.fieldHeight) : (root.ring ? 0 : LockMetrics.fieldHeight)")
    replace('                color: {\n                    if (!root.contained)',
            '                color: {\n                    if (root.locksmithReady)\n                        return "transparent";\n                    if (!root.contained)')
    replace('                border.width: {\n                    if (!root.contained)',
            '                border.width: {\n                    if (root.locksmithReady)\n                        return 0;\n                    if (!root.contained)')
    replace("                Item {\n                    id: dotViewport", """                Connections {
                    target: PluginService
                    function onPluginDataChanged(pluginId) {
                        if (pluginId === "locksmith")
                            root.locksmithOptIn = PluginService.loadPluginData("locksmith", "fieldAdapterEnabled", false) === true;
                    }
                }

                Loader {
                    id: locksmithLoader
                    anchors.fill: parent
                    active: root.locksmithRequested
                    source: active
                        ? PluginService.pluginComponentUrl("locksmith", PluginService.getPluginPath("locksmith") + "/integration/DmsFieldAdapter.qml")
                        : ""
                    // Native input, reveal, keyboard, security-key and submit controls stay above this item.
                    Binding {
                        target: locksmithLoader.item
                        property: "characterCount"
                        value: root.demoMode ? 6 : root.passwordBuffer.length
                        when: root.locksmithReady
                    }
                    Binding {
                        target: locksmithLoader.item
                        property: "authState"
                        value: root.unlocking ? "success" : root.authenticating ? "processing" : root.failed ? "error" : "idle"
                        when: root.locksmithReady
                    }
                    Binding {
                        target: locksmithLoader.item
                        property: "maskVisible"
                        value: !passwordBox.showPassword && !root.unlocking && !(root.pam?.u2fPending ?? false)
                        when: root.locksmithReady
                    }
                    Binding {
                        target: locksmithLoader.item
                        property: "maskLeft"
                        value: passwordViewport.x
                        when: root.locksmithReady
                    }
                    Binding {
                        target: locksmithLoader.item
                        property: "maskRight"
                        value: passwordBox.width - passwordViewport.x - passwordViewport.width
                        when: root.locksmithReady
                    }
                    Binding {
                        target: locksmithLoader.item
                        property: "cursorPosition"
                        value: root.demoMode ? 6 : passwordField.cursorPosition
                        when: root.locksmithReady
                    }
                    Binding {
                        target: locksmithLoader.item
                        property: "allSelected"
                        value: passwordField.allSelected
                        when: root.locksmithReady
                    }
                }

                Item {
                    id: dotViewport""")
    replace('                        return I18n.tr("Password", "lock screen password field placeholder") + "…";',
            '''                        if (root.locksmithReady)
                            return locksmithLoader.item.placeholderText;
                        return I18n.tr("Password", "lock screen password field placeholder") + "…";''')
    replace("                        onTextChanged: {\n                            cursorPosition = passwordField.cursorPosition;",
            """                        // Keep native layout, input focus and selection when the mask takes over.
                        visible: !root.locksmithMaskActive

                        onTextChanged: {
                            cursorPosition = passwordField.cursorPosition;""")
    replace("                        x: passwordDisplay.x + passwordDisplay.cursorRectangle.x",
            """                        x: root.locksmithMaskActive
                            ? (locksmithLoader.item?.cursorX ?? passwordDisplay.x + passwordDisplay.cursorRectangle.x)
                            : passwordDisplay.x + passwordDisplay.cursorRectangle.x""")
    replace("                        y: passwordDisplay.y + passwordDisplay.cursorRectangle.y",
            """                        y: passwordDisplay.y + passwordDisplay.cursorRectangle.y
                            + (root.locksmithMaskActive ? (locksmithLoader.item?.cursorOffsetY ?? 0) : 0)""")
    replace("                    visible: !root.dots && !root.ring && !root.minimal",
            """                    visible: !root.dots && !root.ring && !root.minimal
                        && (root.locksmithMark === null || lockIcon.name !== "lock" || locksmithLoader.item.showLockIcon)""")
    replace("                    DIcon {\n                        id: lockIcon",
            """                    LocksmithControl {
                        id: locksmithLock
                        sourceComponent: root.locksmithMark
                        kind: lockIcon.name === "hourglass_empty" ? "pending" : lockIcon.name
                        visible: !(root.pam?.authBusy ?? false)
                    }

                    DIcon {
                        id: lockIcon""")
    replace("                        visible: !(root.morph && root.authenticating)\n                        name: {",
            """                        visible: locksmithLock.status !== Loader.Ready && !(root.morph && root.authenticating)
                        name: {""")

    # Retain each LockActionButton, anchored space, tooltip and event handler.
    def named_action(original_name, kind, identifier, *, highlighted="false"):
        replace(f"                    iconName: {original_name}\n                    buttonSize:",
                f"""                    iconName: {identifier}.status === Loader.Ready ? "" : ({original_name})
                    LocksmithControl {{
                        id: {identifier}
                        sourceComponent: root.locksmithMark
                        kind: {kind}
                        button: true
                        highlighted: {highlighted}
                    }}
                    buttonSize:""")

    named_action('parent.showPassword ? "visibility_off" : "visibility"',
                 'passwordBox.showPassword ? "hide" : "reveal"', "locksmithReveal",
                 highlighted="passwordBox.showPassword")
    named_action('"passkey"', '"passkey"', "locksmithKey")
    named_action('"keyboard"', '"keyboard"', "locksmithKeyboard",
                 highlighted="keyboardController.isKeyboardActive")
    named_action('"keyboard_return"', '"submit"', "locksmithSubmit")
    replace('                    visible: !root.demoMode && !root.ring && !root.minimal && !(root.pam?.authBusy ?? false) && !root.unlocking && !(root.pam?.u2fPending ?? false)\n                    enabled: visible && root.showPasswordField',
            '''                    visible: (!root.demoMode || root.locksmithMark !== null) && !root.ring && !root.minimal && !(root.pam?.authBusy ?? false) && !root.unlocking && !(root.pam?.u2fPending ?? false)
                    enabled: !root.demoMode && visible && root.showPasswordField''')
    replace('                    DIcon {\n                        anchors.centerIn: parent\n                        name: "check_circle"',
            '''                    LocksmithControl {
                        id: locksmithStatus
                        sourceComponent: root.locksmithMark
                        kind: root.unlocking ? "success" : "busy"
                    }

                    DIcon {
                        anchors.centerIn: parent
                        name: "check_circle"''')
    replace('                        visible: root.unlocking\n\n                        opacity: root.unlocking',
            '''                        visible: locksmithStatus.status !== Loader.Ready && root.unlocking

                        opacity: root.unlocking''')
    replace('                        visible: (root.pam?.authBusy ?? false) && !root.unlocking\n                        running: visible',
            '''                        visible: locksmithStatus.status !== Loader.Ready && (root.pam?.authBusy ?? false) && !root.unlocking
                        running: visible''')
    return source

def idle_auth_widget(source):
    source = legacy_auth_widget(source)
    source = source.replace(
        '|| unlocking || failed || (pam?.u2fPending ?? false) || currentAuthFeedbackText() !== ""',
        '''|| unlocking || (pam?.u2fPending ?? false)
        || (locksmithHideUntilTyping && (pam?.awaitingUserInput ?? false))
        || ((!locksmithHideUntilTyping || !locksmithDismissed || authFeedbackIsHint()) && (failed || currentAuthFeedbackText() !== ""))''',
        1,
    )
    source = source.replace(
        "    // Artwork only. The parent DMS control owns its input and accessible action.",
        """    readonly property bool locksmithHideUntilTyping: locksmithReady && !demoMode && passwordVisibility === "typing"
    readonly property int locksmithAutoHideSeconds: locksmithHideUntilTyping ? (locksmithLoader.item?.autoHideSeconds ?? 0) : 0
    property bool locksmithDismissed: false

    onInputRevealedChanged: {
        if (inputRevealed)
            locksmithDismissed = false;
    }

    Timer {
        id: locksmithAutoHide
        interval: root.locksmithAutoHideSeconds * 1000
        running: root.locksmithAutoHideSeconds > 0 && root.inputRevealed && root.passwordBuffer.length === 0
            && !root.authenticating && !root.unlocking && !(root.pam?.u2fPending ?? false)
            && !(root.pam?.awaitingUserInput ?? false) && !keyboardController.isKeyboardActive
        onTriggered: {
            root.locksmithDismissed = true;
            root.lockHost.setInputRevealed(false);
        }
    }

    function dismissLocksmithInput() {
        if (!locksmithHideUntilTyping || unlocking)
            return false;
        if (pam?.u2fPending) {
            pam.cancelU2fPending();
            return true;
        }
        if (keyboardController.isKeyboardActive)
            keyboardController.hide();
        if (authenticating || (pam?.awaitingUserInput ?? false))
            return true;
        passwordField.clear();
        passwordBox.showPassword = false;
        locksmithDismissed = true;
        lockHost.setInputRevealed(false);
        focusPasswordField();
        return true;
    }

    // Artwork only. The parent DMS control owns its input and accessible action.""",
        1,
    )
    source = source.replace(
        "        function onAuthFailed() {\n",
        "        function onAuthFailed() {\n            root.locksmithDismissed = false;\n",
        1,
    )
    source = source.replace(
        "                        if (event.key === Qt.Key_Escape) {\n",
        """                        if (event.key === Qt.Key_Escape) {
                            if (root.dismissLocksmithInput()) {
                                event.accepted = true;
                                return;
                            }
""",
        1,
    )
    return source.replace(
        "                    Keys.onEscapePressed: {\n                        keyboardController.hide();",
        """                    Keys.onEscapePressed: {
                        if (root.dismissLocksmithInput())
                            return;
                        keyboardController.hide();""",
        1,
    )

def clock_auth_widget(source):
    source = idle_auth_widget(source)
    source = source.replace(
        'import qs.Services\n', 'import qs.Services\nimport qs.Widgets as Widgets\n', 1,
    ).replace(
        '|| inputRevealed || passwordBuffer.length > 0 || authenticating',
        '|| inputRevealed || (!locksmithHideUntilTyping && passwordBuffer.length > 0) || authenticating',
        1,
    ).replace(
        ' && root.inputRevealed && root.passwordBuffer.length === 0',
        ' && root.inputRevealed',
        1,
    ).replace(
        '            root.locksmithDismissed = true;\n            root.lockHost.setInputRevealed(false)',
        '            root.locksmithDismissed = true;\n            passwordBox.showPassword = false;\n            root.lockHost.setInputRevealed(false)',
        1,
    ).replace(
        '    onPasswordBufferChanged: {\n',
        '    onPasswordBufferChanged: {\n        if (locksmithAutoHide.running)\n            locksmithAutoHide.restart();\n',
        1,
    ).replace(
        '                        case Qt.Key_Enter:\n                            accepted();',
        '''                        case Qt.Key_Enter:
                            if (root.locksmithHideUntilTyping && !root.showPasswordField) {
                                root.lockHost.setInputRevealed(true);
                                event.accepted = true;
                                return;
                            }
                            accepted();''',
        1,
    )
    anchor = """    MouseArea {
        anchors.fill: parent
        visible: !root.demoMode && !root.showPasswordField"""
    return source.replace(anchor, """    Widgets.ClockContent {
        anchors.centerIn: parent
        opacity: 1 - passwordBox.opacity
        visible: root.locksmithHideUntilTyping && opacity > 0
        displayMode: "time"
        textColor: Theme.lockScreenContentColor
        fontSize: Theme.fontSizeXLarge * 2
    }

""" + anchor, 1)

def motion_auth_widget(source):
    source = clock_auth_widget(source)
    source = source.replace(
        'import qs.Widgets as Widgets\n',
        'import qs.Modules.BuiltinDesktopPlugins as Builtins\n',
        1,
    ).replace(
        '    property bool locksmithDismissed: false',
        '''    readonly property bool locksmithAnimated: locksmithHideUntilTyping && (locksmithLoader.item?.drivesHostTransition ?? false)
    readonly property var locksmithPose: locksmithAnimated ? locksmithLoader.item?.hostFieldPose : null
    readonly property var locksmithClockInstance: SettingsData.lockWidgetInstance("desktopClock")
    readonly property var locksmithDateInstance: SettingsData.lockWidgetInstance("lockDate")
    property bool locksmithDismissed: false''',
        1,
    ).replace(
        '''                transform: Translate {
                    x: Math.max(-LockMetrics.shakeDistance, Math.min(LockMetrics.shakeDistance, passwordBox.errorOffset))
                }

                Layout.fillWidth''',
        '''                transform: [
                    Translate {
                        x: (root.locksmithPose?.[0] ?? 0) + Math.max(-LockMetrics.shakeDistance, Math.min(LockMetrics.shakeDistance, passwordBox.errorOffset))
                        y: root.locksmithPose?.[1] ?? 0
                    },
                    Scale {
                        origin.x: passwordBox.width / 2
                        origin.y: passwordBox.height / 2
                        xScale: root.locksmithPose?.[2] ?? 1
                        yScale: root.locksmithPose?.[3] ?? 1
                    },
                    Rotation {
                        origin.x: passwordBox.width / 2
                        origin.y: passwordBox.height / 2
                        angle: root.locksmithPose?.[4] ?? 0
                    }
                ]

                Layout.fillWidth''',
        1,
    ).replace(
        '''                Accessible.name: I18n.tr("Password")
                opacity: root.showPasswordField ? 1 : 0

                Behavior on opacity {''',
        '''                Accessible.name: I18n.tr("Password")
                opacity: root.locksmithPose?.[5] ?? (root.showPasswordField ? 1 : 0)

                Behavior on opacity {
                    enabled: !root.locksmithAnimated''',
        1,
    ).replace(
        '                    // Native input, reveal, keyboard, security-key and submit controls stay above this item.',
        '''                    Binding {
                        target: root.locksmithAnimated ? locksmithLoader.item : null
                        property: "hostFieldShown"
                        value: root.showPasswordField
                        when: root.locksmithAnimated
                    }
                    // Native input, reveal, keyboard, security-key and submit controls stay above this item.''',
        1,
    )
    return source.replace(
        '''    Widgets.ClockContent {
        anchors.centerIn: parent
        opacity: 1 - passwordBox.opacity
        visible: root.locksmithHideUntilTyping && opacity > 0
        displayMode: "time"
        textColor: Theme.lockScreenContentColor
        fontSize: Theme.fontSizeXLarge * 2
    }''',
        '''    Loader {
        anchors.centerIn: parent
        opacity: 1 - passwordBox.opacity
        active: root.locksmithHideUntilTyping && opacity > 0
        sourceComponent: Column {
            spacing: Theme.spacingS

            Builtins.DesktopClockWidget {
                id: idleClock
                width: Math.min(defaultWidth, root.lockHost?.width ?? defaultWidth)
                height: width * defaultHeight / defaultWidth
                lockScreen: true
                lockHost: root.lockHost
                instanceData: ({
                    config: root.locksmithClockInstance?.config ?? { style: "expressive" }
                })
            }

            LockDateWidget {
                anchors.right: parent.right
                visible: root.locksmithDateInstance !== null && root.locksmithDateInstance.enabled !== false && !idleClock.showDate
                lockHost: root.lockHost
                instanceData: root.locksmithDateInstance
            }
        }
    }''',
        1,
    )

def patched(source):
    source = motion_auth_widget(source)
    source = source.replace(
        '    readonly property var locksmithPose: locksmithAnimated ? locksmithLoader.item?.hostFieldPose : null',
        '''    readonly property var locksmithPose: locksmithAnimated ? locksmithLoader.item?.hostFieldPose : null
    readonly property point locksmithClockScale: locksmithAnimated ? (locksmithLoader.item?.hostClockScale ?? Qt.point(1, 1)) : Qt.point(1, 1)
    readonly property real locksmithClockOverhang: locksmithClock.active
        ? Math.max(0, locksmithClock.y + locksmithClock.height * (1 + locksmithClockScale.y) / 2 - passwordLayout.y - passwordLayout.height)
        : 0''',
        1,
    ).replace(
        '    readonly property real bottomOverflow: Theme.spacingS + Math.max(capsLockRow.implicitHeight, authFeedbackText.height)',
        '    readonly property real bottomOverflow: Theme.spacingS + locksmithClockOverhang + belowField.implicitHeight',
        1,
    ).replace(
        '        id: belowField\n        anchors.top: passwordLayout.bottom\n        anchors.topMargin: Theme.spacingS',
        '        id: belowField\n        anchors.top: passwordLayout.bottom\n        anchors.topMargin: Theme.spacingS + root.locksmithClockOverhang',
        1,
    )
    return source.replace(
        '''    Loader {
        anchors.centerIn: parent
        opacity: 1 - passwordBox.opacity
        active: root.locksmithHideUntilTyping && opacity > 0''',
        '''    Loader {
        id: locksmithClock
        anchors.centerIn: parent
        opacity: 1 - passwordBox.opacity
        active: root.locksmithHideUntilTyping && opacity > 0
        transform: Scale {
            origin.x: locksmithClock.width / 2
            origin.y: locksmithClock.height / 2
            xScale: root.locksmithClockScale.x
            yScale: root.locksmithClockScale.y
        }''',
        1,
    )

def patched_service(source):
    anchor = '    readonly property var log: Log.scoped("PluginService")\n'
    return source.replace(anchor, anchor + '    readonly property int locksmithFieldAdapterVersion: 2\n', 1)

def patched_lock_screen(source):
    anchor = "        if (event.key !== Qt.Key_Escape || !editorLoader.item)\n"
    return source.replace(anchor, """        if (event.key === Qt.Key_Escape && authWidget?.dismissLocksmithInput?.()) {
            event.accepted = true;
            return;
        }
""" + anchor, 1)

def patched_widget_layer(source):
    anchor = "    readonly property string screenKey: SettingsData.getScreenDisplayName(screen)"
    source = source.replace(anchor, """    readonly property bool locksmithClockAtPassword: lockScreen && !editMode && !greeter && (lockHost?.authWidget?.locksmithHideUntilTyping ?? false)
    readonly property string locksmithClockId: locksmithClockAtPassword ? SettingsData.lockWidgetInstance("desktopClock")?.id ?? "" : ""
    readonly property string locksmithDateId: locksmithClockAtPassword ? SettingsData.lockWidgetInstance("lockDate")?.id ?? "" : ""
""" + anchor, 1)
    return source.replace(
        '            visible: liveInstanceData.enabled !== false && DesktopWidgetRegistry.showsOnScreen(liveInstanceData.config?.displayPreferences, root.screen)',
        '''            visible: liveInstanceData.enabled !== false
                && liveInstanceData.id !== root.locksmithClockId && liveInstanceData.id !== root.locksmithDateId
                && DesktopWidgetRegistry.showsOnScreen(liveInstanceData.config?.displayPreferences, root.screen)''',
        1,
    )

def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("source", type=Path, help="DMS v2.1.2 checkout or original LockAuthWidget.qml")
    parser.add_argument("--output", type=Path, default=Path(".build/dms-v2.1.2"))
    parser.add_argument("--upgrade", action="store_true", help="Also stage a delta from an earlier Locksmith patch in this checkout")
    args = parser.parse_args()
    path = args.source / REL if args.source.is_dir() else args.source
    service = args.source / SERVICE_REL if args.source.is_dir() else path.with_name("PluginService.qml")
    screen = args.source / SCREEN_REL if args.source.is_dir() else path.with_name("LockScreenContent.qml")
    layer = args.source / LAYER_REL if args.source.is_dir() else path.with_name("WidgetEditLayer.qml")
    inputs = []
    for src, rel, expected, transform, previous in (
        (path, REL, EXPECTED, patched, (legacy_auth_widget, idle_auth_widget, clock_auth_widget, motion_auth_widget)),
        (service, SERVICE_REL, SERVICE_EXPECTED, patched_service, ()),
        (screen, SCREEN_REL, SCREEN_EXPECTED, patched_lock_screen, ()),
        (layer, LAYER_REL, LAYER_EXPECTED, patched_widget_layer, ()),
    ):
        if not src.is_file():
            parser.error(f"Missing upstream source: {src}")
        current_bytes = src.read_bytes()
        original_bytes = current_bytes
        if args.upgrade and hashlib.sha256(original_bytes).hexdigest() != expected:
            upstream = subprocess.run(
                ["git", "-C", str(args.source), "show", f"HEAD:{rel}"],
                capture_output=True, check=False,
            )
            if upstream.returncode == 0:
                original_bytes = upstream.stdout
        if hashlib.sha256(original_bytes).hexdigest() != expected:
            parser.error(f"{src.name} does not match DMS v2.1.2")
        original = original_bytes.decode("utf-8")
        result = transform(original)
        current = current_bytes.decode("utf-8")
        if current not in (original, result) and not any(current == prior(original) for prior in previous):
            parser.error(f"{src.name} has changes outside the supported Locksmith patch")
        inputs.append((rel, original, current, result))
    patch = []
    upgrade = []
    for rel, original, current, result in inputs:
        dest = args.output / rel
        dest.parent.mkdir(parents=True, exist_ok=True)
        dest.write_text(result)
        patch.extend(difflib.unified_diff(original.splitlines(True), result.splitlines(True),
                                         fromfile="a/" + rel, tofile="b/" + rel))
        if args.upgrade:
            upgrade.extend(difflib.unified_diff(current.splitlines(True), result.splitlines(True),
                                                fromfile="a/" + rel, tofile="b/" + rel))
    (args.output / "locksmith.patch").write_text("".join(patch))
    if args.upgrade:
        (args.output / "upgrade.patch").write_text("".join(upgrade))
    print(f"Staged {len(inputs)} QML files and {args.output / 'locksmith.patch'}; source unchanged.")

if __name__ == "__main__":
    main()
