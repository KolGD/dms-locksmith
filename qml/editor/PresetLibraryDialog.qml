import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "../core"
import "../core/Strings.js" as Strings

Dialog {
    id: root
    required property PresetLibrary library
    required property SettingsStore store
    property string language: "en"
    property string selectedName: ""
    readonly property int selectedIndex: library.entries.findIndex(entry => entry.name === selectedName)
    function tr(text) {
        return Strings.translate(language, text);
    }
    modal: true
    title: tr("Мои пресеты")

    onOpened: {
        library.error = "";
        if (selectedIndex < 0 && library.entries.length)
            selectedName = library.entries[0].name;
        nameInput.text = "";
    }

    contentItem: ColumnLayout {
        spacing: 10
        ComboBox {
            Layout.fillWidth: true
            model: root.library.entries.map(entry => entry.name)
            currentIndex: root.selectedIndex
            enabled: count > 0
            displayText: count ? currentText : root.tr("У вас пока нет пресетов")
            onActivated: index => root.selectedName = root.library.entries[index].name
            Accessible.name: root.tr("Мои пресеты")
        }
        Flow {
            Layout.fillWidth: true
            spacing: 4
            Button {
                text: root.tr("Применить")
                enabled: root.selectedIndex >= 0
                onClicked: {
                    if (root.store.importDocument(JSON.stringify(root.library.entries[root.selectedIndex].document)))
                        root.close();
                }
            }
            Button {
                text: root.tr("Обновить")
                enabled: root.selectedIndex >= 0
                onClicked: root.library.update(root.selectedIndex, root.store.document)
            }
            Button {
                text: root.tr("Удалить")
                enabled: root.selectedIndex >= 0
                onClicked: confirmDelete.open()
            }
        }
        TextField {
            id: nameInput
            Layout.fillWidth: true
            placeholderText: root.tr("Имя пресета")
            maximumLength: 60
        }
        Label {
            Layout.fillWidth: true
            visible: root.library.error !== ""
            wrapMode: Text.WordWrap
            text: root.tr(root.library.error)
        }
        Flow {
            Layout.fillWidth: true
            spacing: 4
            Button {
                text: root.tr("Сохранить новый")
                highlighted: true
                enabled: nameInput.text.trim() !== ""
                onClicked: {
                    if (root.library.add(nameInput.text, root.store.document)) {
                        root.selectedName = nameInput.text.trim();
                        nameInput.clear();
                    }
                }
            }
            Button {
                text: root.tr("Переименовать")
                enabled: root.selectedIndex >= 0 && nameInput.text.trim() !== ""
                onClicked: {
                    if (root.library.rename(root.selectedIndex, nameInput.text)) {
                        root.selectedName = nameInput.text.trim();
                        nameInput.clear();
                    }
                }
            }
            Button {
                text: root.tr("Закрыть окно")
                onClicked: root.close()
            }
        }
    }

    Dialog {
        id: confirmDelete
        parent: Overlay.overlay
        anchors.centerIn: parent
        modal: true
        title: root.tr("Удалить пресет?")
        contentItem: Label {
            text: root.selectedName
        }
        footer: DialogButtonBox {
            Button {
                text: root.tr("Удалить")
                DialogButtonBox.buttonRole: DialogButtonBox.AcceptRole
            }
            Button {
                text: root.tr("Отмена")
                DialogButtonBox.buttonRole: DialogButtonBox.RejectRole
            }
        }
        onAccepted: {
            const index = root.selectedIndex;
            root.library.remove(index);
            root.selectedName = root.library.entries[Math.min(index, root.library.entries.length - 1)]?.name ?? "";
        }
    }
}
