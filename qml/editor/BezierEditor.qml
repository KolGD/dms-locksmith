import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "../core"

ColumnLayout {
    id: root
    required property SettingsStore store
    Canvas {
        id: chart
        Layout.fillWidth: true
        Layout.preferredHeight: 170
        onWidthChanged: requestPaint()
        onPaint: {
            let c = getContext("2d"), s = root.store.appearance, w = width - 36, h = 95, bottom = 135;
            c.reset();
            c.clearRect(0, 0, width, height);
            c.fillStyle = "#17151e";
            c.fillRect(0, 0, width, height);
            c.strokeStyle = "#494254";
            c.lineWidth = 1;
            c.beginPath();
            c.moveTo(18, bottom - h);
            c.lineTo(18, bottom);
            c.lineTo(width - 18, bottom);
            c.stroke();
            c.strokeStyle = "#8b76b4";
            c.beginPath();
            c.moveTo(18, bottom);
            c.lineTo(18 + s.x1 * w, bottom - s.y1 * h);
            c.moveTo(width - 18, bottom - h);
            c.lineTo(18 + s.x2 * w, bottom - s.y2 * h);
            c.stroke();
            c.strokeStyle = "#d0bfff";
            c.lineWidth = 2.5;
            c.beginPath();
            c.moveTo(18, bottom);
            c.bezierCurveTo(18 + s.x1 * w, bottom - s.y1 * h, 18 + s.x2 * w, bottom - s.y2 * h, width - 18, bottom - h);
            c.stroke();
            c.fillStyle = "#d0bfff";
            [[s.x1, s.y1], [s.x2, s.y2]].forEach(function (p) {
                c.beginPath();
                c.arc(18 + p[0] * w, bottom - p[1] * h, 4, 0, Math.PI * 2);
                c.fill();
            });
        }
    }
    Label {
        Layout.fillWidth: true
        wrapMode: Text.WordWrap
        text: "cubic-bezier(" + [root.store.appearance.x1, root.store.appearance.y1, root.store.appearance.x2, root.store.appearance.y2].map(function (v) {
            return v.toFixed(2);
        }).join(", ") + ")"
        color: "#bca3eb"
    }
    Connections {
        target: root.store
        function onDocumentChanged() {
            chart.requestPaint();
        }
    }
}
