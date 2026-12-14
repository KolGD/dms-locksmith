pragma ComponentBehavior: Bound

import QtQuick
import QtTest
import "../qml/components"
import "../qml/core/Catalog.js" as Catalog
import "../qml/core/Engine.js" as Engine

Rectangle {
    id: root
    width: 1440
    height: 2000
    color: "#15141d"
    Grid {
        x: 12
        y: 12
        columns: 4
        spacing: 8
        Repeater {
            model: Object.keys(Catalog.styles)
            Rectangle {
                required property string modelData
                width: 348
                height: 210
                color: "#201b2c"
                radius: 12
                border.color: "#39324b"
                Text {
                    x: 14
                    y: 10
                    text: modelData
                    color: "#d6c3ed"
                    font.pixelSize: 13
                }
                LocksmithWidget {
                    anchors.centerIn: parent
                    anchors.verticalCenterOffset: 10
                    width: Math.min(implicitWidth, parent.width - 20)
                    height: implicitHeight
                    characterCount: 4
                    document: {
                        let doc = Engine.applyStyle(Engine.fresh(Catalog), modelData, Catalog);
                        doc.appearance.reduced = true;
                        doc.appearance.pillGradient = false;
                        return doc;
                    }
                }
            }
        }
    }
    TestCase {
        name: "PresetGallery"
        when: windowShown
        function test_captureGallery() {
            wait(300);
            let done = false;
            root.grabToImage(function (result) {
                result.saveToFile("/tmp/locksmith-presets.png");
                done = true;
            });
            tryVerify(function () {
                return done;
            });
        }
    }
}
