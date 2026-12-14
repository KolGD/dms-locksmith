pragma ComponentBehavior: Bound

import QtQuick

Item {
    id: root
    property string kind: "lock"
    property string lockMark: ""
    property color ink: "#e6d5ff"
    property color accent: ink
    property bool button: false
    property bool highlighted: false
    property bool reducedMotion: false
    property real phase: 0

    implicitWidth: 24
    implicitHeight: 24

    Rectangle {
        anchors.fill: parent
        anchors.margins: 1
        radius: Math.min(width, height) * .3
        color: root.accent
        opacity: root.highlighted ? .35 : .16
        visible: root.button
    }

    NumberAnimation on phase {
        running: root.visible && root.kind === "busy" && !root.reducedMotion
        from: 0
        to: 1
        duration: 960
        loops: Animation.Infinite
    }

    Row {
        anchors.centerIn: parent
        spacing: Math.max(2, root.width / 9)
        visible: root.kind === "busy"
        Repeater {
            model: 3
            Rectangle {
                required property int index
                width: Math.max(2, root.width / 7)
                height: width
                radius: width / 2
                color: root.ink
                opacity: root.reducedMotion ? 1 : .35 + .65 * Math.max(0, Math.cos((root.phase - index / 3) * 2 * Math.PI))
            }
        }
    }

    Text {
        id: customLock
        anchors.centerIn: parent
        visible: root.kind === "lock" && root.lockMark !== "" && root.lockMark !== "◇"
        text: root.lockMark
        color: root.ink
        font.pixelSize: Math.min(root.height * .65, root.width * .83 / Math.max(1, text.length))
    }

    Canvas {
        id: glyph
        anchors.fill: parent
        visible: root.kind !== "busy" && !customLock.visible
        onWidthChanged: requestPaint()
        onHeightChanged: requestPaint()
        onVisibleChanged: if (visible)
            requestPaint()

        onPaint: {
            const ctx = getContext("2d");
            const scale = Math.min(width, height) / 24;
            ctx.reset();
            ctx.clearRect(0, 0, width, height);
            ctx.translate((width - 24 * scale) / 2, (height - 24 * scale) / 2);
            ctx.scale(scale, scale);
            ctx.strokeStyle = root.ink;
            ctx.fillStyle = root.ink;
            ctx.lineWidth = 1.4;
            ctx.lineCap = "round";
            ctx.lineJoin = "round";
            ctx.beginPath();

            function line(points) {
                ctx.moveTo(points[0], points[1]);
                for (let i = 2; i < points.length; i += 2)
                    ctx.lineTo(points[i], points[i + 1]);
            }

            switch (root.kind) {
            case "keyboard":
                ctx.roundedRect(4.25, 6.5, 15.5, 11, 2, 2);
                for (let x = 7; x <= 17; x += 2.5)
                    line([x, 10, x + .45, 10]);
                line([7, 13.5, 8, 13.5]);
                line([10.25, 13.5, 13.75, 13.5]);
                line([16, 13.5, 17, 13.5]);
                break;
            case "submit":
                line([5.75, 12, 17.5, 12]);
                line([13.25, 7.75, 17.5, 12, 13.25, 16.25]);
                break;
            case "reveal":
            case "hide":
                ctx.moveTo(4.5, 12);
                ctx.bezierCurveTo(8.5, 6.1, 15.5, 6.1, 19.5, 12);
                ctx.bezierCurveTo(15.5, 17.9, 8.5, 17.9, 4.5, 12);
                ctx.moveTo(14.25, 12);
                ctx.arc(12, 12, 2.25, 0, Math.PI * 2);
                if (root.kind === "hide")
                    line([6, 6, 18, 18]);
                break;
            case "passkey":
                ctx.moveTo(12.5, 10);
                ctx.arc(9, 10, 3.5, 0, Math.PI * 2);
                line([11.4, 12.6, 17.5, 18.6, 20, 16.1]);
                line([15.2, 16.2, 17.1, 14.3]);
                break;
            case "fingerprint":
            case "fingerprint_off":
                ctx.moveTo(5.5, 13);
                ctx.bezierCurveTo(5.5, 4.5, 18.5, 4.5, 18.5, 13);
                ctx.moveTo(8, 16);
                ctx.bezierCurveTo(8.5, 14.5, 7.5, 9, 12, 9);
                ctx.bezierCurveTo(16.5, 9, 16.5, 14, 15.25, 17.5);
                ctx.moveTo(10.25, 17.5);
                ctx.quadraticCurveTo(12, 15.5, 12, 12);
                if (root.kind === "fingerprint_off")
                    line([6, 6, 18, 18]);
                break;
            case "pending":
                line([8, 6, 16, 6, 16, 8.5, 12, 12, 16, 15.5, 16, 18, 8, 18, 8, 15.5, 12, 12, 8, 8.5, 8, 6]);
                break;
            case "success":
                line([6.5, 12, 10.5, 16, 17.5, 8.5]);
                break;
            default:
                ctx.roundedRect(6.75, 10, 10.5, 8, 2, 2);
                ctx.moveTo(9, 10);
                ctx.lineTo(9, 8.25);
                ctx.arc(12, 8.25, 3, Math.PI, 2 * Math.PI);
                ctx.lineTo(15, 10);
                line([12, 13.25, 12, 15]);
            }
            ctx.stroke();
        }
    }
    onKindChanged: glyph.requestPaint()
    onInkChanged: glyph.requestPaint()
}
