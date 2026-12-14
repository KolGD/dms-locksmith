pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import "../core/Catalog.js" as Catalog
import "../core/Engine.js" as Engine

Item {
    id: root
    property var settings: Catalog.state
    property var frames: Catalog.timelines
    property var motionSettings: settings
    property real progress: 1
    property bool deleting: false
    property int removalIndex: 0
    property int removalCount: 1
    property bool bulk: false
    property real drift: 0
    property real entryViewportHeight: Infinity
    property bool positioned: false
    property int slotIndex: 0
    property var departure: Engine.rest(settings)
    property var forcedPose: null
    property real wait: 0
    property real targetX: x
    readonly property var pose: {
        if (forcedPose)
            return forcedPose;
        if (motionSettings.useTimeline && (deleting || progress < 1))
            return Engine.timeline(progress, frames[deleting ? "Удаление" : "Ввод"], motionSettings);
        if (deleting)
            return Engine.leaving(progress, motionSettings, Catalog.deleteMotions, departure, removalIndex, removalCount, bulk, Catalog.addMotions);
        if (progress >= 1)
            return Engine.rest(settings);
        const entry = Engine.entering(progress, motionSettings, Catalog.addMotions, drift);
        // Keep the entry shape inside the clipped row while it moves into place.
        const travel = Math.max(0, (entryViewportHeight - height * entry.scale / 100) / 2);
        entry.y = Engine.clamp(entry.y, -travel, travel);
        return entry;
    }
    signal retired(var glyph)

    opacity: Engine.clamp(pose.opacity / 100, 0, 1)
    transform: [
        Translate {
            x: root.pose.x
            y: root.pose.y
        },
        Rotation {
            origin.x: root.width / 2
            origin.y: root.height / 2
            angle: root.pose.rotate
        },
        Scale {
            origin.x: root.width / 2
            origin.y: root.height / 2
            xScale: root.pose.scale / 100
            yScale: xScale
        }
    ]
    layer.enabled: pose.blur > 0
    layer.effect: MultiEffect {
        blurEnabled: true
        blurMax: 16
        blur: Math.min(1, root.pose.blur / 8)
        autoPaddingEnabled: true
    }
    function enter(animated) {
        motionSettings = Engine.clone(settings);
        drift = settings.variation * (Math.random() * 2 - 1);
        progress = animated && !settings.reduced ? 0 : 1;
        if (progress === 0)
            sequence.restart();
    }
    function remove(i, count, all) {
        let current = Engine.clone(pose);
        sequence.stop();
        motionSettings = Engine.clone(settings);
        departure = current;
        removalIndex = i;
        removalCount = count;
        bulk = all;
        deleting = true;
        progress = 0;
        wait = Engine.delay(motionSettings, i, count, all);
        if (settings.reduced) {
            progress = 1;
            retired(root);
        } else
            sequence.restart();
    }
    function finish() {
        sequence.stop();
        progress = 1;
        if (deleting)
            retired(root);
    }
    SequentialAnimation {
        id: sequence
        PauseAnimation {
            duration: root.deleting ? root.wait : 0
        }
        NumberAnimation {
            target: root
            property: "progress"
            to: 1
            duration: root.deleting ? root.motionSettings.deleteTime : root.motionSettings.addTime
        }
        ScriptAction {
            script: {
                if (root.deleting)
                    root.retired(root);
            }
        }
    }
    onPoseChanged: canvas.requestPaint()
    onSettingsChanged: canvas.requestPaint()
    onWidthChanged: canvas.requestPaint()
    onHeightChanged: canvas.requestPaint()
    Repeater {
        model: 7
        Rectangle {
            required property int index
            visible: root.deleting && root.motionSettings.deleteMotion === "Particle Burst" && !root.settings.reduced
            width: 4
            height: 4
            radius: 2
            color: root.settings.ink
            x: root.width / 2 + Math.cos(index * Math.PI * 2 / 7) * root.settings.distance * root.progress
            y: root.height / 2 + Math.sin(index * Math.PI * 2 / 7) * root.settings.distance * root.progress
            opacity: 1 - root.progress
        }
    }
    Canvas {
        id: canvas
        // Padding keeps tile pulses, outlines and glows clear of the texture edge.
        x: -32
        y: -32
        width: root.width + 64
        height: root.height + 64
        renderTarget: Canvas.Image
        onPaint: {
            let c = getContext("2d"), s = root.settings, p = root.pose;
            c.reset();
            c.clearRect(0, 0, width, height);
            c.translate(width / 2, height / 2);
            function rounded(w, h, r) {
                let x = -w / 2, y = -h / 2;
                r = Math.min(r, w / 2, h / 2);
                c.beginPath();
                c.moveTo(x + r, y);
                c.lineTo(x + w - r, y);
                c.quadraticCurveTo(x + w, y, x + w, y + r);
                c.lineTo(x + w, y + h - r);
                c.quadraticCurveTo(x + w, y + h, x + w - r, y + h);
                c.lineTo(x + r, y + h);
                c.quadraticCurveTo(x, y + h, x, y + h - r);
                c.lineTo(x, y + r);
                c.quadraticCurveTo(x, y, x + r, y);
                c.closePath();
            }
            if (s.background !== "Без подложки") {
                c.save();
                c.globalAlpha = s.tileAlpha / 100;
                c.scale(p.bg * s.tileScale / 100, p.bg * s.tileScale / 100);
                let side = root.width, h = root.height;
                let radius = s.background === "Плашка" ? 2 : s.background === "Матовый" ? 4 : 9;
                if (s.tileShape === "Круг")
                    radius = side / 2;
                if (s.tileShape === "Квадрат")
                    radius = 2;
                if (s.tileShape === "Овал") {
                    h *= .62;
                    radius = h / 2;
                }
                if (s.tileShape === "Ромб" || s.tileShape === "Из пресета" && s.background === "Ромб") {
                    c.rotate(Math.PI / 4);
                    side *= .68;
                    h = side;
                    radius = 2;
                }
                rounded(side, h, radius);
                let gradient = c.createLinearGradient(-side / 2, -h / 2, side / 2, h / 2);
                gradient.addColorStop(0, s.tileColor);
                gradient.addColorStop(1, s.tileAlt);
                c.fillStyle = s.background === "Градиент" ? gradient : s.tileColor;
                if (s.background === "Стекло")
                    c.globalAlpha *= .3;
                if (s.background === "Матовый")
                    c.globalAlpha *= .55;
                if (s.background === "Капсула")
                    c.globalAlpha *= .4;
                if (s.background === "Свечение" || s.background === "Импульс") {
                    c.shadowColor = s.tileColor;
                    c.shadowBlur = 12;
                    c.globalAlpha *= .5;
                }
                if (s.background !== "Обводка")
                    c.fill();
                c.shadowBlur = 0;
                c.lineWidth = s.tileStroke;
                c.strokeStyle = s.tileColor;
                if (s.tileStroke > 0)
                    c.stroke();
                c.restore();
            }
            c.save();
            c.rotate(s.rotation * Math.PI / 180);
            c.scale(root.width / 32 * s.ratio / 100, root.height / 32);
            let points = Engine.contour(p.from, p.to, p.morph);
            let ring = Engine.mix(p.from === "Кольцо" ? .57 : 0, p.to === "Кольцо" ? .57 : 0, p.morph);
            c.beginPath();
            points.forEach(function (v, i) {
                if (i === 0)
                    c.moveTo(v[0], v[1]);
                else
                    c.lineTo(v[0], v[1]);
            });
            c.closePath();
            if (ring > 0) {
                for (let j = points.length - 1; j >= 0; j--) {
                    let v = points[j];
                    if (j === points.length - 1)
                        c.moveTo(v[0] * ring, v[1] * ring);
                    else
                        c.lineTo(v[0] * ring, v[1] * ring);
                }
                c.closePath();
            }
            c.fillStyle = s.ink;
            c.strokeStyle = s.ink;
            c.lineWidth = s.outline;
            c.shadowColor = s.ink;
            c.shadowBlur = s.glow;
            c.fill();
            if (s.outline > 0)
                c.stroke();
            c.restore();
        }
    }
}
