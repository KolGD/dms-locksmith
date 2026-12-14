import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "../core/Strings.js" as Strings

ColumnLayout {
    id: root
    required property var spec
    property var value
    property Component labelPreview: null
    property string language: "en"
    function tr(s) {
        return Strings.translate(language, s);
    }
    signal edited(var value)
    spacing: 4
    Layout.fillWidth: true
    RowLayout {
        Layout.fillWidth: true
        Label {
            text: root.tr(root.spec.label)
            Layout.fillWidth: true
            wrapMode: Text.WordWrap
            color: "#ddd5eb"
            font.pixelSize: 12
        }
        Label {
            visible: root.spec.type === "range"
            text: (typeof root.value === "number" ? Number(root.value.toFixed(2)) : "") + root.tr(root.spec.unit || "")
            color: "#bca3eb"
            font.pixelSize: 12
        }
        Loader {
            active: root.labelPreview !== null
            visible: active
            sourceComponent: root.labelPreview
        }
    }
    ComboBox {
        visible: root.spec.type === "select"
        Layout.fillWidth: true
        model: (root.spec.values || []).map(value => root.tr(value))
        currentIndex: Math.max(0, (root.spec.values || []).indexOf(root.value))
        onActivated: index => root.edited(root.spec.values[index])
    }
    Slider {
        visible: root.spec.type === "range"
        Layout.fillWidth: true
        from: root.spec.min || 0
        to: root.spec.max || 1
        stepSize: root.spec.step || 1
        value: typeof root.value === "number" ? root.value : 0
        onMoved: root.edited(value)
    }
    Switch {
        visible: root.spec.type === "checkbox"
        checked: Boolean(root.value)
        text: root.tr(checked ? "Включено" : "Выключено")
        onToggled: root.edited(checked)
    }
    RowLayout {
        visible: root.spec.type === "color"
        Rectangle {
            Layout.preferredWidth: 24
            Layout.preferredHeight: 24
            radius: 6
            color: /^#[0-9a-fA-F]{6}$/.test(String(root.value)) ? root.value : "transparent"
            border.color: "#686074"
        }
        TextField {
            Layout.fillWidth: true
            text: String(root.value)
            maximumLength: 7
            placeholderText: "#aabbcc"
            selectByMouse: true
            onEditingFinished: {
                if (/^#[0-9a-fA-F]{6}$/.test(text))
                    root.edited(text);
                else
                    text = String(root.value);
            }
        }
    }
}
