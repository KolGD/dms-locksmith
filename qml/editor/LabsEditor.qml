pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtQuick.Controls.Material
import "../core"
import "../components"
import "../core/Catalog.js" as Catalog
import "../core/Strings.js" as Strings

Item {
    id: root
    Material.theme: Material.Dark
    Material.accent: "#d1bfff"
    Material.primary: "#252330"
    property SettingsStore store: SettingsStore {}
    property PresetLibrary library: PresetLibrary {}
    property bool embedded: false
    property bool fieldPreview: embedded
    property string language: "en"
    signal languageSelected(string value)
    signal libraryEdited
    implicitHeight: embedded ? layout.implicitHeight + 24 : 0
    function tr(text) {
        return Strings.translate(language, text);
    }
    Connections {
        target: root.library
        function onEdited() {
            root.libraryEdited();
        }
    }
    property var dmsPalette: null
    property url dmsWallpaper: ""
    property url customWallpaper: ""
    property var customPalette: null
    property string tab: "Стиль"
    property string selectedLayer: "Avatar"
    property int demoCount: 4
    property bool demoKeyboardOpen: false
    property string demoState: "idle"
    property string notice: "Только демонстрационные символы"
    property string saveLabel: "Сохранить"
    property string loadLabel: "Открыть"
    property alias preview: previewWidget
    property var wallpapers: ({
            Nebula: ["#352945", "#d9b8fc", "#794ead", "#303e78", "#a44876"],
            Forest: ["#233b3c", "#a3efd1", "#2a7c64", "#2b486c", "#418584"],
            Ember: ["#492c35", "#ffd0b4", "#a74739", "#71365e", "#b86a48"],
            Glacier: ["#273c58", "#c4e9ff", "#536faa", "#325775", "#5a9eb3"]
        })
    readonly property var currentPalette: dmsPalette || (customWallpaper.toString() !== "" && customPalette ? customPalette : wallpapers[store.appearance.wallpaper] || wallpapers.Nebula)
    signal saveRequested(string content)
    signal loadRequested
    signal wallpaperRequested
    Rectangle {
        anchors.fill: parent
        color: "#15141d"
        z: -1
    }
    function add() {
        replay.stop();
        previewWidget.shown = true;
        demoState = "idle";
        demoCount = Math.min(128, demoCount + 1);
        scheduleAutoHide();
    }
    function remove() {
        sample.stop();
        if (demoCount > 0)
            demoCount--;
        else
            previewWidget.react("empty");
        scheduleAutoHide();
    }
    function scheduleAutoHide() {
        if (tab === "Animation Lab" && previewWidget.shown && store.appearance.autoHide > 0 && store.appearance.trigger !== "Всегда видно")
            hideTimer.restart();
        else
            hideTimer.stop();
    }
    function simulate(state) {
        stateTimer.stop();
        demoState = state;
        demoKeyboardOpen = false;
        previewWidget.shown = true;
        if (state === "error")
            demoCount = 0;
        if (state === "success")
            previewWidget.shown = false;
        notice = state === "error" ? "Демо · неверный пароль" : state === "processing" ? "Демо · обработка" : "Демо · успешно";
        stateTimer.restart();
    }
    function read(spec) {
        if (tab === "Widget Builder" && spec.key !== "layer")
            return store.layers[selectedLayer][spec.key];
        if (spec.key === "layer")
            return selectedLayer;
        let alias = {
            avatar: "Avatar",
            lock: "Lock Icon",
            submit: "Submit Button"
        }[spec.key];
        return alias ? store.layers[alias].visible : store.appearance[spec.key];
    }
    function write(spec, value) {
        if (spec.key === "layer") {
            selectedLayer = value;
            return;
        }
        if (tab === "Widget Builder") {
            store.setLayer(selectedLayer, spec.key, value);
            return;
        }
        let alias = {
            avatar: "Avatar",
            lock: "Lock Icon",
            submit: "Submit Button"
        }[spec.key];
        if (alias)
            store.setLayer(alias, "visible", value);
        else
            store.setValue(spec.key, value);
        if (spec.key === "trigger") {
            if (value === "Часы → поле")
                store.setValue("idle", "Часы");
            if (value === "Замок → поле")
                store.setValue("idle", "Иконка");
            replay.stop();
            previewWidget.shown = value === "Всегда видно";
        }
        if (spec.key === "idle") {
            replay.stop();
            previewWidget.shown = false;
        }
        if (spec.key === "wallpaper" && value !== "Custom")
            customWallpaper = "";
        if (["x1", "y1", "x2", "y2"].indexOf(spec.key) >= 0)
            store.setValue("easing", "Custom Bézier");
        scheduleAutoHide();
    }
    onTabChanged: {
        sample.stop();
        replay.stop();
        demoState = "idle";
        if (tab === "Deletion Lab")
            demoCount = 6;
        previewWidget.shown = tab !== "Animation Lab" || store.appearance.trigger === "Всегда видно";
        scheduleAutoHide();
    }
    onFieldPreviewChanged: if (tab !== "Animation Lab")
        previewWidget.shown = true
    Timer {
        id: sample
        interval: 86
        repeat: true
        property int remaining: 0
        onTriggered: {
            root.add();
            if (--remaining <= 0)
                stop();
        }
    }
    Timer {
        id: stateTimer
        interval: 900
        onTriggered: {
            root.demoState = "idle";
            root.notice = "Только демонстрационные символы";
        }
    }
    Timer {
        id: hideTimer
        interval: Math.max(1, root.store.appearance.autoHide) * 1000
        running: false
        onTriggered: previewWidget.shown = false
    }
    ColumnLayout {
        id: layout
        anchors.fill: parent
        anchors.margins: root.embedded ? 12 : 18
        spacing: 14
        RowLayout {
            Layout.fillWidth: true
            visible: !root.embedded
            Label {
                text: "◇"
                color: "#c3a7f5"
                font.pixelSize: 25
            }
            ColumnLayout {
                spacing: 0
                Label {
                    text: "Locksmith Labs"
                    font.pixelSize: 21
                    font.weight: Font.DemiBold
                }
                Label {
                    text: root.tr("DMS · редактор поля блокировки")
                    color: "#aaa1b9"
                    font.pixelSize: 12
                }
            }
            Item {
                Layout.fillWidth: true
            }
            Button {
                text: root.tr(root.loadLabel)
                onClicked: root.loadRequested()
            }
            Button {
                text: root.tr(root.saveLabel)
                highlighted: true
                onClicked: root.saveRequested(root.store.exportDocument())
            }
            Button {
                text: "JSON"
                onClicked: {
                    jsonText.text = root.store.exportDocument();
                    jsonDialog.open();
                }
            }
        }
        Flow {
            Layout.fillWidth: true
            spacing: 6
            ComboBox {
                objectName: "locksmithLanguage"
                model: ["English", "Русский"]
                currentIndex: root.language === "ru" ? 1 : 0
                Accessible.name: root.tr("Язык")
                onActivated: index => root.languageSelected(index === 1 ? "ru" : "en")
            }
            Button {
                text: root.tr("Мои пресеты")
                onClicked: presets.open()
            }
            Button {
                visible: root.embedded
                text: "JSON"
                onClicked: {
                    jsonText.text = root.store.exportDocument();
                    jsonDialog.open();
                }
            }
            ComboBox {
                objectName: "locksmithPreviewMode"
                visible: root.embedded
                model: [root.tr("Предпросмотр поля DMS"), root.tr("Предпросмотр лаборатории")]
                currentIndex: root.fieldPreview ? 0 : 1
                onActivated: index => root.fieldPreview = index === 0
            }
        }
        ComboBox {
            visible: root.embedded
            Layout.fillWidth: true
            model: Catalog.tabs.map(name => root.tr(name))
            currentIndex: Catalog.tabs.indexOf(root.tab)
            Accessible.name: root.tr("Раздел настроек")
            onActivated: index => root.tab = Catalog.tabs[index]
        }
        ScrollView {
            visible: !root.embedded
            Layout.fillWidth: true
            Layout.preferredHeight: 48
            ScrollBar.vertical.policy: ScrollBar.AlwaysOff
            Row {
                spacing: 4
                Repeater {
                    model: Catalog.tabs
                    Button {
                        required property string modelData
                        text: root.tr(modelData)
                        highlighted: root.tab === modelData
                        onClicked: root.tab = modelData
                    }
                }
            }
        }
        GridLayout {
            id: split
            Layout.fillWidth: true
            Layout.fillHeight: !root.embedded
            columns: root.embedded || root.width < 800 ? 1 : 2
            columnSpacing: 12
            rowSpacing: 12
            ColumnLayout {
                Layout.fillWidth: true
                Layout.fillHeight: !root.embedded
                Layout.preferredWidth: 560
                spacing: 12
                Rectangle {
                    id: stage
                    Layout.fillWidth: true
                    Layout.fillHeight: !root.embedded
                    Layout.preferredHeight: root.embedded ? Math.max(190, previewWidget.implicitHeight + 56) : 260
                    Layout.minimumHeight: root.embedded ? 160 : 220
                    color: "#171421"
                    border.color: "#39324b"
                    radius: 14
                    clip: true
                    gradient: Gradient {
                        GradientStop {
                            position: 0
                            color: root.currentPalette[0]
                        }
                        GradientStop {
                            position: 1
                            color: "#131322"
                        }
                    }
                    Image {
                        anchors.fill: parent
                        source: root.dmsWallpaper.toString() !== "" ? root.dmsWallpaper : root.customWallpaper
                        fillMode: Image.PreserveAspectCrop
                        opacity: .6
                    }
                    Canvas {
                        anchors.fill: parent
                        opacity: .13
                        onWidthChanged: requestPaint()
                        onHeightChanged: requestPaint()
                        onPaint: {
                            let c = getContext("2d");
                            c.reset();
                            c.clearRect(0, 0, width, height);
                            c.fillStyle = "#c8b8fa";
                            for (let x = 8; x < width; x += 19)
                                for (let y = 8; y < height; y += 19) {
                                    c.beginPath();
                                    c.arc(x, y, 1, 0, Math.PI * 2);
                                    c.fill();
                                }
                        }
                    }
                    MouseArea {
                        id: stageInput
                        objectName: "locksmithPreviewStageInput"
                        anchors.fill: parent
                        focus: !root.embedded
                        onClicked: {
                            forceActiveFocus();
                            replay.stop();
                            if (!previewWidget.shown)
                                previewWidget.shown = true;
                            else if (root.tab === "Animation Lab" && root.store.appearance.trigger !== "Всегда видно")
                                previewWidget.shown = false;
                        }
                        Keys.onPressed: function (event) {
                            if (event.modifiers & (Qt.ControlModifier | Qt.AltModifier | Qt.MetaModifier))
                                return;
                            if (event.isAutoRepeat && event.key !== Qt.Key_Backspace)
                                return;
                            if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                                replay.stop();
                                if (!previewWidget.shown) {
                                    if (root.store.appearance.trigger !== "Клик")
                                        previewWidget.shown = true;
                                } else
                                    root.simulate("processing");
                            } else if (event.key === Qt.Key_Escape) {
                                replay.stop();
                                if (root.store.appearance.trigger !== "Всегда видно")
                                    previewWidget.shown = false;
                            } else if (event.key === Qt.Key_Backspace)
                                root.remove();
                            else if (event.text.length === 1) {
                                if (previewWidget.shown)
                                    root.add();
                                else if (root.store.appearance.trigger === "Любая клавиша")
                                    root.add();
                            } else
                                return;
                            event.accepted = true;
                        }
                    }
                    LocksmithWidget {
                        id: previewWidget
                        anchors.centerIn: parent
                        width: Math.min(implicitWidth, parent.width - 30)
                        height: implicitHeight
                        document: root.store.document
                        fieldOnly: root.fieldPreview
                        previewControls: true
                        previewKeyboardOpen: root.demoKeyboardOpen
                        uiLanguage: root.language
                        placeholderText: root.store.appearance.showPlaceholder ? root.tr("Пароль") : ""
                        wallpaperPalette: root.currentPalette
                        characterCount: root.tab === "Таймлайн" ? 1 : root.demoCount
                        authState: root.demoState
                        forcedPose: root.tab === "Таймлайн" ? timeline.pose : null
                        onShownChanged: root.scheduleAutoHide()
                        onSubmitRequested: root.simulate("processing")
                        onKeyboardRequested: root.demoKeyboardOpen = !root.demoKeyboardOpen
                    }
                    Label {
                        anchors.left: parent.left
                        anchors.top: parent.top
                        anchors.margins: 14
                        text: root.embedded ? root.tr(root.fieldPreview ? "Предпросмотр поля DMS" : "Предпросмотр лаборатории").toUpperCase() : root.tr("ПРЕДПРОСМОТР")
                        font.pixelSize: 10
                        font.letterSpacing: 1.5
                        color: "#cbb7e5"
                    }
                    Label {
                        anchors.bottom: parent.bottom
                        anchors.horizontalCenter: parent.horizontalCenter
                        anchors.bottomMargin: 14
                        text: root.tr(!previewWidget.shown && root.store.appearance.idle === "Часы" ? "Нажмите на часы, чтобы открыть поле." : stageInput.activeFocus ? "Печатайте · Backspace · Enter · Escape" : "Нажмите на фон для демонстрационного ввода")
                        color: "#cbb7e5"
                        font.pixelSize: 11
                    }
                }
                Flow {
                    Layout.fillWidth: true
                    spacing: 4
                    visible: root.demoKeyboardOpen && previewWidget.shown
                    Repeater {
                        model: ["A", "B", "C", "D"]
                        Button {
                            required property string modelData
                            objectName: "locksmithPreviewKey" + modelData
                            text: modelData
                            onClicked: root.add()
                        }
                    }
                    Button {
                        objectName: "locksmithPreviewKeyBackspace"
                        text: "Backspace"
                        onClicked: root.remove()
                    }
                    Button {
                        objectName: "locksmithPreviewKeyEnter"
                        text: "Enter"
                        onClicked: root.simulate("processing")
                    }
                }
                Flow {
                    Layout.fillWidth: true
                    spacing: 5
                    Button {
                        text: root.tab === "Animation Lab" && root.store.appearance.idle === "Часы" ? root.tr(previewWidget.shown ? "Показать часы" : "Показать поле ввода") : root.tr(previewWidget.shown ? "Скрыть" : "Показать")
                        highlighted: true
                        onClicked: {
                            replay.stop();
                            previewWidget.shown = !previewWidget.shown;
                        }
                    }
                    Button {
                        objectName: "locksmithReplayTransition"
                        visible: root.tab === "Animation Lab" || root.tab === "Bézier"
                        text: root.tr("Проиграть переход")
                        onClicked: {
                            previewWidget.shown = false;
                            replay.restart();
                        }
                    }
                    Button {
                        text: root.tr("+ Символ")
                        onClicked: root.add()
                    }
                    Button {
                        text: root.tr("− Символ")
                        onClicked: root.remove()
                    }
                    Button {
                        text: root.tr("Очистить")
                        onClicked: {
                            sample.stop();
                            root.demoCount = 0;
                        }
                    }
                    Button {
                        text: root.tr("Серия ввода")
                        onClicked: {
                            sample.stop();
                            root.demoCount = 0;
                            sample.remaining = 6;
                            root.add();
                            sample.restart();
                        }
                    }
                }
                Flow {
                    Layout.fillWidth: true
                    spacing: 5
                    Button {
                        text: root.tr("Ошибка")
                        onClicked: root.simulate("error")
                    }
                    Button {
                        text: root.tr("Обработка")
                        onClicked: root.simulate("processing")
                    }
                    Button {
                        text: root.tr("Успех")
                        onClicked: root.simulate("success")
                    }
                    Button {
                        text: root.tr("Пустой Backspace")
                        onClicked: {
                            root.demoCount = 0;
                            previewWidget.react("empty");
                        }
                    }
                    Button {
                        text: root.tr("Заполнить")
                        onClicked: {
                            root.demoCount = 6;
                            previewWidget.shown = true;
                        }
                    }
                }
                Label {
                    Layout.fillWidth: true
                    wrapMode: Text.WordWrap
                    color: "#bcb0cd"
                    font.pixelSize: 12
                    text: root.tr(root.notice) + " · " + root.demoCount + root.tr(" символов")
                }
            }
            ScrollView {
                Layout.fillWidth: true
                Layout.fillHeight: !root.embedded
                Layout.preferredWidth: 370
                Layout.preferredHeight: root.embedded ? controls.implicitHeight : 330
                clip: true
                contentWidth: availableWidth
                contentHeight: controls.implicitHeight
                ScrollBar.vertical.policy: root.embedded ? ScrollBar.AlwaysOff : ScrollBar.AsNeeded
                ColumnLayout {
                    id: controls
                    width: parent.width
                    spacing: 12
                    Label {
                        text: root.tr(root.tab)
                        font.pixelSize: 17
                        font.weight: Font.DemiBold
                        Layout.topMargin: 4
                    }
                    Label {
                        visible: root.tab === "Градиент поля"
                        text: root.tr(root.dmsPalette ? "Палитра DMS следует за обоями в режиме Dynamic." : "Палитра демонстрационных обоев")
                        color: "#bcb0cd"
                        wrapMode: Text.WordWrap
                        Layout.fillWidth: true
                        font.pixelSize: 12
                    }
                    Label {
                        visible: root.tab === "Character Lab"
                        text: root.tr(root.store.appearance.reduced ? "При уменьшенном движении символ сразу принимает конечную форму." : root.store.appearance.useTimeline ? "При включённом таймлайне форму анимации задают ключевые кадры." : "Нажмите «+ Символ», чтобы увидеть переход от начальной формы к конечной.")
                        color: "#bcb0cd"
                        wrapMode: Text.WordWrap
                        Layout.fillWidth: true
                        font.pixelSize: 12
                    }
                    Label {
                        visible: root.embedded && root.tab === "Animation Lab"
                        text: root.tr("На экране блокировки часы и автоскрытие работают, если в настройках поля DMS выбрано «Скрывать до ввода».")
                        color: "#bcb0cd"
                        wrapMode: Text.WordWrap
                        Layout.fillWidth: true
                        font.pixelSize: 12
                    }
                    TimelineEditor {
                        id: timeline
                        language: root.language
                        visible: root.tab === "Таймлайн"
                        Layout.fillWidth: true
                        store: root.store
                    }
                    BezierEditor {
                        visible: root.tab === "Bézier"
                        Layout.fillWidth: true
                        store: root.store
                    }
                    Repeater {
                        model: Catalog.specs[root.tab] || []
                        PropertyControl {
                            id: control
                            required property var modelData
                            language: root.language
                            spec: modelData
                            value: root.read(modelData)
                            labelPreview: modelData.key === "start" || modelData.key === "end" ? shapeSample : null
                            onEdited: function (value) {
                                root.write(modelData, value);
                            }
                            Component {
                                id: shapeSample
                                Symbol {
                                    objectName: control.modelData.key + "ShapeSample"
                                    width: 24
                                    height: 24
                                    settings: Object.assign({}, Catalog.state, {
                                        end: control.value,
                                        background: "Без подложки"
                                    })
                                }
                            }
                        }
                    }
                    PropertyControl {
                        visible: root.tab === "Стиль"
                        language: root.language
                        spec: ({
                                type: "checkbox",
                                key: "showPlaceholder",
                                label: "Показывать надпись «Пароль»"
                            })
                        value: root.store.appearance.showPlaceholder
                        onEdited: value => root.store.setValue("showPlaceholder", value)
                    }
                    PropertyControl {
                        visible: root.tab === "Стиль"
                        language: root.language
                        spec: ({
                                type: "range",
                                key: "avatarSize",
                                label: "Размер аватара",
                                min: 16,
                                max: 120,
                                step: 1,
                                unit: " px"
                            })
                        value: root.store.appearance.avatarSize
                        onEdited: function (value) {
                            root.store.setValue("avatarSize", value);
                        }
                    }
                    Button {
                        visible: !root.embedded && root.tab === "Градиент поля"
                        text: root.tr("Открыть свои обои")
                        onClicked: root.wallpaperRequested()
                    }
                    Button {
                        text: root.tr("Сбросить настройки")
                        onClicked: root.store.reset()
                    }
                    Item {
                        Layout.preferredHeight: 15
                    }
                }
            }
        }
    }
    PresetLibraryDialog {
        id: presets
        parent: Overlay.overlay
        anchors.centerIn: parent
        width: Math.min(540, root.width - 20)
        language: root.language
        library: root.library
        store: root.store
    }
    Timer {
        id: replay
        interval: 600 + (root.store.appearance.reduced ? 0 : root.store.appearance.closeTime)
        onTriggered: previewWidget.shown = true
    }
    Dialog {
        id: jsonDialog
        parent: Overlay.overlay
        anchors.centerIn: parent
        width: Math.min(root.width - 30, 720)
        height: Math.min(root.height - 30, 620)
        modal: true
        title: root.tr("Пресет Locksmith · JSON v1")
        footer: DialogButtonBox {
            Button {
                text: root.tr("Закрыть окно")
                DialogButtonBox.buttonRole: DialogButtonBox.RejectRole
            }
        }
        ColumnLayout {
            anchors.fill: parent
            ScrollView {
                Layout.fillWidth: true
                Layout.fillHeight: true
                TextArea {
                    id: jsonText
                    selectByMouse: true
                    wrapMode: TextEdit.NoWrap
                    font.family: "monospace"
                    font.pixelSize: 12
                }
            }
            Label {
                visible: text !== ""
                text: Strings.presetError(root.language, root.store.error)
                color: "#ff9cb0"
                wrapMode: Text.WordWrap
                Layout.fillWidth: true
            }
            Button {
                text: root.tr("Применить JSON")
                highlighted: true
                onClicked: {
                    if (root.store.importDocument(jsonText.text))
                        jsonDialog.close();
                }
            }
        }
    }
}
