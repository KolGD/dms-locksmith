import QtQuick
import "Catalog.js" as Catalog
import "Engine.js" as Engine

QtObject {
    id: root
    property var entries: []
    property string error: ""
    signal edited

    function restore(saved) {
        const valid = [];
        const names = new Set();
        if (Array.isArray(saved)) {
            for (const entry of saved) {
                const name = typeof entry?.name === "string" ? entry.name.trim() : "";
                if (!name || name.length > 60 || names.has(name.toLowerCase()))
                    continue;
                try {
                    valid.push({
                        name: name,
                        document: Engine.validate(entry.document, Catalog)
                    });
                    names.add(name.toLowerCase());
                } catch (e) {
                    // Keep the other valid entries if one saved record is damaged.
                }
            }
        }
        entries = valid;
    }

    function commit(updated) {
        entries = updated;
        error = "";
        edited();
    }

    function validName(value, exceptIndex) {
        const name = value.trim();
        if (!name || name.length > 60) {
            error = "Введите имя длиной от 1 до 60 символов.";
            return "";
        }
        if (entries.some((entry, index) => index !== exceptIndex && entry.name.toLowerCase() === name.toLowerCase())) {
            error = "Пресет с таким именем уже есть.";
            return "";
        }
        return name;
    }

    function add(name, doc) {
        const checked = validName(name, -1);
        if (!checked)
            return false;
        commit(entries.concat([
            {
                name: checked,
                document: Engine.clone(doc)
            }
        ]));
        return true;
    }

    function rename(index, name) {
        if (!entries[index])
            return false;
        const checked = validName(name, index);
        if (!checked)
            return false;
        const updated = entries.slice();
        updated[index] = {
            name: checked,
            document: entries[index].document
        };
        commit(updated);
        return true;
    }

    function update(index, doc) {
        if (!entries[index])
            return;
        const updated = entries.slice();
        updated[index] = {
            name: entries[index].name,
            document: Engine.clone(doc)
        };
        commit(updated);
    }

    function remove(index) {
        if (!entries[index])
            return;
        commit(entries.filter((entry, position) => position !== index));
    }
}
