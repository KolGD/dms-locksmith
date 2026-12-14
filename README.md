# Locksmith Labs

Locksmith Labs is a QML plugin and standalone editor for the DMS lock screen. It lets you style the native password field, preview animations with sample input, and save your own presets. The editor opens in English and also supports Russian. [Инструкция по установке на русском](docs/install.md).

![Locksmith Labs showing the Classic Pill preset in the standalone editor](docs/preview.png)

## What it changes

- **Password field.** Choose from 34 built-in presets. Adjust the field size, border, colors, avatar, placeholder, and symbol backgrounds. The native field uses Locksmith icons and shows verification with pulsing dots. The keyboard button opens the DMS on-screen keyboard.
- **Clock and field transitions.** With **Hide until typing** enabled in DMS, the lock screen shows the time and date in the configured DMS clock style. Typing reveals the password field with your selected opening motion and keeps the first keystroke. **Esc** clears the input and brings back the clock. Optional auto-hide brings back the clock after a pause and preserves any text already entered.
- **Wallpaper colors.** Use custom colors or match the DMS palette. Locksmith uses muted tones for the field and adapts symbol colors to the light or dark theme. A three-color gradient can shift with each keystroke.
- **Symbol animation.** Edit the start and end shapes, morphs, entry and deletion effects, and reactions to an empty Backspace or incorrect password. Use keyframe timelines, Bézier easing, and reduced motion.
- **Preview and presets.** Switch between **DMS field preview** and **Full lab preview**. The full preview includes the **Widget Builder** layer editor. **My presets** saves named designs, and JSON import and export lets you share them or move them between DMS and the standalone lab.

DMS owns the password input, focus, keyboard layouts, IME, security-key prompts, and authentication. The Locksmith renderer receives the character count and visual state. The lock screen uses a single native password field.

## Install

Clone the repository and run the installer as your desktop user.

```sh
git clone https://github.com/KolGD/dms-locksmith.git
cd dms-locksmith
```

### Settings and preview

```sh
bash install.sh
dms ipc call plugin-scan scan
dms ipc call settings openWith plugin:locksmith
```

The settings are also available under **DMS Settings → Plugins → Locksmith Labs**. Enable the plugin at the top of its card.

### Native lock-screen field

The native adapter targets **DMS 2.1.2**. It requires Git and Python 3. The installer prepares a separate patched copy of the DMS QML interface.

If DMS runs as the user service `dms.service`, run these commands from an unlocked desktop. The service configuration keeps the path to the patched interface across reboots.

```sh
bash install.sh --with-adapter --systemd &&
    systemctl --user daemon-reload &&
    systemctl --user restart dms.service
```

If you start DMS with `dms run`, use `bash install.sh --with-adapter` and follow the [manual startup instructions](docs/install.md#3-подключить-оформление-к-штатному-полю).

Open the Locksmith Labs card and select **Locksmith** under **Lock screen password field**. With the default install path, you can open it directly using the same QML directory as the running shell.

```sh
locksmith_ui="${XDG_DATA_HOME:-$HOME/.local/share}/locksmith/dux-shell-v2.1.2/quickshell"
dms -c "$locksmith_ui" ipc call settings openWith plugin:locksmith
```

### Standalone lab

With Quickshell and the Qt Quick Controls, Dialogs, and Effects modules installed, run this from the repository.

```sh
QT_QUICK_CONTROLS_STYLE=Material qs -p .
```

Click the preview to type sample characters. **Backspace** deletes, **Enter** simulates verification, and **Esc** returns to the idle display.

## Configure and restore

- For the clock transition, open **DMS Settings → Security → Lock screen → Widgets → Password → Password field** and choose **Hide until typing**. Set opening and closing effects and the **Auto-hide** delay in Locksmith’s **Animation Lab**. The DMS **Clock** widget settings control the clock’s style and colors.
- For wallpaper matching, enable **Field gradient → Match wallpaper palette** in Locksmith and use **Dynamic** colors in DMS.
- To hide the ordinary placeholder, turn off **Style → Show the Password placeholder**. To save a design, open **My presets** and select **Save as new**.
- To restore the DMS appearance, choose **Standard DMS field** in the Locksmith card. To uninstall, run `bash install.sh --uninstall`. For service restart and rollback steps, see the [installation guide](docs/install.md#5-вернуть-стандартный-вид-или-удалить-плагин).

## Development

Run `make check` for the preset engine, installer, QML renderer, and adapter tests. Set `DMS_SOURCE` to an unmodified DMS 2.1.2 checkout to include patch regeneration and upgrade checks. See the [integration notes](docs/integration.md), [test guide](docs/testing.md), and [preset gallery](docs/presets.png).
