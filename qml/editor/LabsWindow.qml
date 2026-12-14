import QtQuick
import QtQuick.Controls
import QtQuick.Controls.Material
import QtQuick.Dialogs
import Quickshell.Io
import Quickshell
import QtCore as QtCore
import "../core/Strings.js" as Strings

ApplicationWindow {
    id: root
    width: 1100
    height: 800
    minimumWidth: 560
    minimumHeight: 680
    visible: true
    title: "Locksmith Labs"
    color: "#15141d"
    Material.theme: Material.Dark
    Material.accent: "#d1bfff"
    Material.primary: "#252330"
    property string pendingContent: ""
    function tr(text) {
        return Strings.translate(preferences.language, text);
    }
    QtCore.Settings {
        id: preferences
        location: "file://" + Quickshell.statePath("locksmith-labs.ini")
        property string language: "en"
        property string customPresets: "[]"
    }
    LabsEditor {
        id: editor
        anchors.fill: parent
        language: preferences.language
        Component.onCompleted: {
            try {
                library.restore(JSON.parse(preferences.customPresets));
            } catch (error) {
                library.restore([]);
            }
        }
        onLanguageSelected: value => preferences.language = value
        onLibraryEdited: preferences.customPresets = JSON.stringify(library.entries)
        onSaveRequested: function (content) {
            root.pendingContent = content;
            saveDialog.open();
        }
        onLoadRequested: openDialog.open()
        onWallpaperRequested: wallpaperDialog.open()
    }
    FileDialog {
        id: saveDialog
        title: root.tr("Сохранить пресет")
        fileMode: FileDialog.SaveFile
        defaultSuffix: "json"
        nameFilters: ["Locksmith (*.json)"]
        onAccepted: {
            writer.path = selectedFile.toString();
            writer.setText(root.pendingContent);
        }
    }
    FileDialog {
        id: openDialog
        title: root.tr("Открыть пресет")
        nameFilters: ["Locksmith (*.json)"]
        onAccepted: {
            reader.path = selectedFile.toString();
            reader.reload();
        }
    }
    FileDialog {
        id: wallpaperDialog
        title: root.tr("Обои для предпросмотра")
        nameFilters: [root.tr("Изображения") + " (*.png *.jpg *.jpeg *.webp)"]
        onAccepted: {
            editor.customWallpaper = selectedFile;
            sampler.loadImage(selectedFile);
        }
    }
    FileView {
        id: writer
        atomicWrites: true
        onSaveFailed: function (error) {
            editor.notice = root.tr("Не удалось сохранить: ") + error;
        }
    }
    FileView {
        id: reader
        onLoaded: {
            if (!editor.store.importDocument(text()))
                editor.notice = Strings.presetError(preferences.language, editor.store.error);
            else
                editor.notice = "Пресет загружен";
        }
        onLoadFailed: function (error) {
            editor.notice = root.tr("Не удалось прочитать: ") + error;
        }
    }
    Canvas {
        id: sampler
        visible: false
        width: 48
        height: 48
        onImageLoaded: {
            if (!isImageLoaded(editor.customWallpaper))
                return;
            let c = getContext("2d");
            c.reset();
            c.drawImage(editor.customWallpaper, 0, 0, 48, 48);
            let pixels = c.getImageData(0, 0, 48, 48).data, bins = {};
            for (let i = 0; i < pixels.length; i += 4) {
                if (pixels[i + 3] < 192)
                    continue;
                let key = [pixels[i] >> 5, pixels[i + 1] >> 5, pixels[i + 2] >> 5].join(",");
                let b = bins[key] || {
                    count: 0,
                    total: [0, 0, 0]
                };
                b.count++;
                for (let j = 0; j < 3; j++)
                    b.total[j] += pixels[i + j];
                bins[key] = b;
            }
            let colors = [];
            Object.keys(bins).map(function (k) {
                return bins[k];
            }).sort(function (a, b) {
                return b.count - a.count;
            }).forEach(function (b) {
                let color = b.total.map(function (v) {
                    return v / b.count;
                });
                if (colors.length < 3 && colors.every(function (other) {
                    return Math.hypot(color[0] - other[0], color[1] - other[1], color[2] - other[2]) > 62;
                }))
                    colors.push(color);
            });
            if (!colors.length) {
                editor.notice = "Не удалось получить палитру";
                return;
            }
            let a = colors[0], b = colors[1] || a, d = colors[2] || b;
            function tint(src, target = src, f = 0) {
                return "#" + src.map(function (v, i) {
                    return Math.round(v + (target[i] - v) * f).toString(16).padStart(2, "0");
                }).join("");
            }
            editor.customPalette = [tint(a, [20, 17, 31], .75), tint(b, [255, 248, 255], .61), tint(a), tint(b), tint(d)];
            // Custom images belong to preview state, not the portable preset enum.
            editor.store.setValue("paletteSync", true);
            sampler.unloadImage(editor.customWallpaper);
        }
    }
}
