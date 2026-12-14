import QtQuick
import "Catalog.js" as Catalog
import "Engine.js" as Engine

QtObject {
    id: root
    property var document: Engine.fresh(Catalog)
    readonly property var appearance: document.appearance
    readonly property var layers: document.layers
    readonly property var timelines: document.timelines
    property string error: ""
    signal edited

    function setValue(key, value) {
        if (key === "style") {
            document = Engine.applyStyle(document, value, Catalog);
            edited();
            return;
        }
        let d = Engine.clone(document);
        d.appearance[key] = value;
        if (key === "openMotion" && value.indexOf("GNOME") === 0)
            d.appearance.openTime = value === "GNOME Dialog" ? 100 : 150;
        if (key === "closeMotion" && value.indexOf("GNOME") === 0)
            d.appearance.closeTime = value === "GNOME Dialog" ? 100 : 150;
        document = d;
        edited();
    }
    function setLayer(name, key, value) {
        let d = Engine.clone(document);
        d.layers[name][key] = value;
        document = d;
        edited();
    }
    function setFrames(name, frames) {
        let d = Engine.clone(document);
        d.timelines[name] = frames;
        document = d;
        edited();
    }
    function importDocument(text) {
        try {
            document = Engine.validate(JSON.parse(text), Catalog);
            error = "";
            edited();
            return true;
        } catch (e) {
            error = String(e.message);
            return false;
        }
    }
    function exportDocument() {
        return JSON.stringify(document, null, 2);
    }
    function reset() {
        document = Engine.fresh(Catalog);
        error = "";
        edited();
    }
}
