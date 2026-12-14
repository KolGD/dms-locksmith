import QtQuick

Canvas {
    id: root
    required property var settings
    property bool wallpaperSynced: false
    property real position: 50
    onSettingsChanged: requestPaint()
    onWallpaperSyncedChanged: requestPaint()
    onPositionChanged: requestPaint()
    onWidthChanged: requestPaint()
    onHeightChanged: requestPaint()
    onPaint: {
        let c = getContext("2d"), s = settings, w = width, h = height, r = Math.min(s.radius, h / 2, w / 2);
        c.reset();
        c.clearRect(0, 0, w, h);
        let polygons = {
            "Sci-Fi HUD": [[0, 0], [.94, 0], [1, .29], [1, 1], [.05, 1], [0, .7]],
            "Redline": [[0, 0], [.96, 0], [1, .24], [1, 1], [0, 1]],
            "Velvet Ribbon": [[0, 0], [1, 0], [.96, .5], [1, 1], [0, 1], [.04, .5]],
            "Prism": [[.08, 0], [.91, 0], [1, .48], [.93, 1], [.08, 1], [0, .48]],
            "Ice Shards": [[.05, .06], [.89, 0], [1, .29], [.96, .91], [.08, 1], [0, .66]]
        };
        let polygon = polygons[s.style];
        function outline() {
            c.beginPath();
            let inset = s.stroke / 2;
            if (polygon) {
                polygon.forEach(function (p, i) {
                    if (!i)
                        c.moveTo(inset + p[0] * (w - s.stroke), inset + p[1] * (h - s.stroke));
                    else
                        c.lineTo(inset + p[0] * (w - s.stroke), inset + p[1] * (h - s.stroke));
                });
            } else {
                c.moveTo(r, inset);
                c.lineTo(w - r, inset);
                c.quadraticCurveTo(w - inset, inset, w - inset, r);
                c.lineTo(w - inset, h - r);
                c.quadraticCurveTo(w - inset, h - inset, w - r, h - inset);
                c.lineTo(r, h - inset);
                c.quadraticCurveTo(inset, h - inset, inset, h - r);
                c.lineTo(inset, r);
                c.quadraticCurveTo(inset, inset, r, inset);
            }
            c.closePath();
        }
        outline();
        c.save();
        c.clip();
        c.fillStyle = s.color;
        c.fillRect(0, 0, w, h);
        if (s.pillGradient) {
            let offset = -w * 1.1 * position / 100;
            let g = c.createLinearGradient(offset, 0, offset + w * 2.1, 0);
            g.addColorStop(0, s.pillA);
            g.addColorStop(.44, s.pillB);
            g.addColorStop(1, s.pillC);
            c.fillStyle = g;
            c.fillRect(0, 0, w, h);
        } else if (s.style === "Aurora" || s.style === "Prism") {
            let glow = c.createLinearGradient(0, 0, w, h);
            glow.addColorStop(0, s.color);
            glow.addColorStop(.5, wallpaperSynced ? s.pillB : s.style === "Prism" ? "#4e8a9c" : "#8464a6");
            glow.addColorStop(1, s.color);
            c.fillStyle = glow;
            c.fillRect(0, 0, w, h);
        }
        if (s.style === "Carbon Rail" || s.style === "Amber CRT" || s.style === "Signal Tape") {
            c.strokeStyle = s.style === "Amber CRT" ? "#30ffbd5f" : "#15ffffff";
            c.lineWidth = 1;
            for (let i = 0; i < Math.max(w, h); i += 6) {
                c.beginPath();
                if (s.style === "Carbon Rail") {
                    c.moveTo(i, -10);
                    c.lineTo(i - 40, h + 10);
                } else {
                    c.moveTo(0, i);
                    c.lineTo(w, i);
                }
                c.stroke();
            }
        }
        if (s.style === "Ice Shards" || s.style === "Velvet Ribbon" || s.style === "Neumorphism" || s.style === "Floating Glass") {
            let sheen = c.createLinearGradient(0, 0, s.style === "Ice Shards" ? w : 0, h);
            sheen.addColorStop(0, s.style === "Neumorphism" ? "#90000000" : "#40ffffff");
            sheen.addColorStop(.49, "#00000000");
            sheen.addColorStop(1, "#30000000");
            c.fillStyle = sheen;
            c.fillRect(0, 0, w, h);
        }
        c.restore();
        outline();
        c.strokeStyle = s.line;
        c.lineWidth = s.stroke;
        if (s.style === "Graphite Underline" || s.style === "Fragments" || s.style === "Ultra Minimal") {
            c.beginPath();
            c.moveTo(1, h - 1);
            c.lineTo(w - 1, h - 1);
            if (s.style === "Fragments") {
                c.moveTo(1, 1);
                c.lineTo(w - 1, 1);
            }
            c.lineWidth = s.style === "Graphite Underline" ? 2 : 1;
        }
        if (s.stroke > 0 || s.style === "Fragments" || s.style === "Ultra Minimal")
            c.stroke();
        if (s.style === "Frost Frame") {
            c.strokeStyle = "#80e5f8ff";
            c.lineWidth = 1;
            c.strokeRect(6, 6, w - 12, h - 12);
        }
        if (s.style === "Redline") {
            c.fillStyle = s.line;
            c.fillRect(0, 0, 6, h);
        }
    }
}
