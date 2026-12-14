import QtQuick
import Quickshell
import Quickshell.Io
// tools/test-quickshell.py stages this next to a copy of qml/core.
import "qml/core"

ShellRoot {
    id:root
    SettingsStore { id:store }
    FileView {
        id:writer
        atomicWrites:true
        onSaved: { reader.path=writer.path; reader.reload(); }
        onSaveFailed:function(error) { console.error("PERSISTENCE FAIL save",error); Qt.quit(); }
    }
    FileView {
        id:reader
        onLoaded: {
            store.reset();
            if (store.importDocument(text()) && store.appearance.style === "Solar Dial")
                console.warn("PERSISTENCE PASS");
            else console.error("PERSISTENCE FAIL load",store.error);
            Qt.quit();
        }
        onLoadFailed:function(error) { console.error("PERSISTENCE FAIL read",error); Qt.quit(); }
    }
    Component.onCompleted: {
        store.setValue("style","Solar Dial");
        writer.path=Quickshell.shellPath("test-preset.json");
        writer.setText(store.exportDocument());
    }
    Timer { interval:4000; running:true; onTriggered: { console.error("PERSISTENCE FAIL timeout"); Qt.quit(); } }
}
