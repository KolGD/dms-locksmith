pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "../core"
import "../core/Catalog.js" as Catalog
import "../core/Engine.js" as Engine
import "../core/Strings.js" as Strings

ColumnLayout {
    id: root
    required property SettingsStore store
    property string language: "en"
    function tr(text) {
        return Strings.translate(language, text);
    }
    property string eventName: "Ввод"
    property int selected: 1
    property real scrub: 45
    readonly property var frames: store.timelines[eventName]
    readonly property var current: frames[Math.min(selected, frames.length - 1)]
    readonly property var pose: Engine.timeline(scrub / 100, frames, store.appearance)
    property string error: ""
    spacing: 10
    function edit(key, value) {
        let f = Engine.clone(frames);
        if (key === "at" && f.some(function (v, i) {
            return i !== root.selected && v.at === value;
        })) {
            error = "Время этого кадра уже занято";
            return;
        }
        error = "";
        f[selected][key] = value;
        store.setFrames(eventName, f);
    }
    ComboBox {
        Layout.fillWidth: true
        model: [root.tr("Ввод"), root.tr("Удаление")]
        onActivated: {
            root.eventName = currentIndex === 0 ? "Ввод" : "Удаление";
            root.selected = 0;
        }
    }
    CheckBox {
        text: root.tr("Использовать таймлайн при вводе и стирании")
        checked: root.store.appearance.useTimeline
        onToggled: root.store.setValue("useTimeline", checked)
    }
    Slider {
        id: scrubber
        Layout.fillWidth: true
        from: 0
        to: 100
        value: root.scrub
        onMoved: {
            player.stop();
            root.scrub = value;
        }
    }
    Label {
        text: Math.round(root.scrub) + "% · " + Math.round(root.scrub / 100 * (root.eventName === "Ввод" ? root.store.appearance.addTime : root.store.appearance.deleteTime)) + root.tr(" мс")
        color: "#bca3eb"
    }
    Flow {
        Layout.fillWidth: true
        spacing: 4
        Repeater {
            model: root.frames
            Button {
                required property int index
                required property var modelData
                text: "◆ " + modelData.at + "%"
                highlighted: root.selected === index
                onClicked: {
                    player.stop();
                    root.selected = index;
                    root.scrub = modelData.at;
                }
            }
        }
    }
    Repeater {
        model: [
            {
                type: "range",
                key: "at",
                label: "Время кадра",
                min: 0,
                max: 100,
                step: 1,
                unit: "%"
            },
            {
                type: "select",
                key: "shape",
                label: "Форма",
                values: Catalog.shapeNames
            },
            {
                type: "range",
                key: "x",
                label: "Положение X",
                min: -70,
                max: 70,
                step: 1,
                unit: " px"
            },
            {
                type: "range",
                key: "y",
                label: "Положение Y",
                min: -70,
                max: 70,
                step: 1,
                unit: " px"
            },
            {
                type: "range",
                key: "scale",
                label: "Масштаб",
                min: 0,
                max: 200,
                step: 1,
                unit: "%"
            },
            {
                type: "range",
                key: "opacity",
                label: "Непрозрачность",
                min: 0,
                max: 100,
                step: 1,
                unit: "%"
            },
            {
                type: "range",
                key: "rotate",
                label: "Вращение",
                min: -180,
                max: 180,
                step: 5,
                unit: "°"
            }
        ]
        PropertyControl {
            required property var modelData
            language: root.language
            spec: modelData
            value: root.current[modelData.key]
            onEdited: function (value) {
                root.edit(modelData.key, value);
            }
        }
    }
    RowLayout {
        Button {
            text: root.tr("Проиграть")
            highlighted: true
            onClicked: {
                root.scrub = 0;
                if (root.store.appearance.reduced)
                    root.scrub = 100;
                else
                    player.restart();
            }
        }
        Button {
            text: root.tr("+ Кадр")
            enabled: root.frames.length < 12
            onClicked: {
                let f = Engine.clone(root.frames), at = Math.round(root.scrub);
                while (at <= 100 && f.some(function (v) {
                    return v.at === at;
                }))
                    at++;
                if (at > 100) {
                    root.error = "Выберите свободное время кадра";
                    return;
                }
                f.push(Object.assign({}, root.current, {
                    at: at
                }));
                root.store.setFrames(root.eventName, f);
                root.selected = f.length - 1;
            }
        }
        Button {
            text: root.tr("− Кадр")
            enabled: root.frames.length > 2
            onClicked: {
                let f = Engine.clone(root.frames);
                f.splice(root.selected, 1);
                root.selected = Math.min(root.selected, f.length - 1);
                root.store.setFrames(root.eventName, f);
            }
        }
    }
    Label {
        text: root.tr(root.error)
        visible: text !== ""
        color: "#ff9cb0"
        wrapMode: Text.WordWrap
        Layout.fillWidth: true
    }
    NumberAnimation {
        id: player
        target: root
        property: "scrub"
        to: 100
        duration: root.eventName === "Ввод" ? root.store.appearance.addTime : root.store.appearance.deleteTime
    }
}
