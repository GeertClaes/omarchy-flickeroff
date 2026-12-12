// Apple-style monochrome Touch Bar icons, drawn on a Canvas (crisp, recolourable).
import QtQuick

Item {
    id: c
    property string kind: ""
    property color color: "#cdd6f4"
    readonly property real ss: 3          // oversampling for crisp edges
    width: 28
    height: 28

    Canvas {
    id: cv
    width: c.width * c.ss
    height: c.height * c.ss
    scale: 1 / c.ss
    transformOrigin: Item.TopLeft
    antialiasing: true
    Connections { target: c; function onKindChanged() { cv.requestPaint() } function onColorChanged() { cv.requestPaint() } }
    function rrect(ctx, x, y, w, h, r) {
        ctx.beginPath();
        ctx.moveTo(x + r, y);
        ctx.lineTo(x + w - r, y); ctx.arcTo(x + w, y, x + w, y + r, r);
        ctx.lineTo(x + w, y + h - r); ctx.arcTo(x + w, y + h, x + w - r, y + h, r);
        ctx.lineTo(x + r, y + h); ctx.arcTo(x, y + h, x, y + h - r, r);
        ctx.lineTo(x, y + r); ctx.arcTo(x, y, x + r, y, r);
        ctx.closePath();
    }
    function ray(ctx, a, r0, r1, cx, cy) {
        ctx.moveTo(cx + Math.cos(a) * r0, cy + Math.sin(a) * r0);
        ctx.lineTo(cx + Math.cos(a) * r1, cy + Math.sin(a) * r1);
    }
    function sun(ctx, rc, r0, r1) {
        ctx.beginPath(); ctx.arc(0, 0, rc, 0, Math.PI * 2); ctx.stroke();
        ctx.beginPath();
        for (var i = 0; i < 8; i++) ray(ctx, i * Math.PI / 4, r0, r1, 0, 0);
        ctx.stroke();
    }
    function speaker(ctx) {
        ctx.beginPath();
        ctx.moveTo(-11, -3); ctx.lineTo(-7.5, -3); ctx.lineTo(-2.5, -7.5);
        ctx.lineTo(-2.5, 7.5); ctx.lineTo(-7.5, 3); ctx.lineTo(-11, 3);
        ctx.closePath(); ctx.fill();
    }
    function waves(ctx, radii) {
        for (var i = 0; i < radii.length; i++) {
            ctx.beginPath();
            ctx.arc(-2.5, 0, radii[i], -0.75, 0.75);
            ctx.stroke();
        }
    }
    function tri(ctx, x, dir) {   // dir -1 = points left, 1 = points right
        ctx.beginPath();
        if (dir < 0) { ctx.moveTo(x + 9, -6); ctx.lineTo(x, 0); ctx.lineTo(x + 9, 6); }
        else { ctx.moveTo(x, -6); ctx.lineTo(x + 9, 0); ctx.lineTo(x, 6); }
        ctx.closePath(); ctx.fill();
    }

    onPaint: {
        var ctx = getContext("2d");
        ctx.reset();
        ctx.scale(c.ss, c.ss);
        ctx.translate(14, 14);
        ctx.strokeStyle = c.color; ctx.fillStyle = c.color;
        ctx.lineWidth = 1.8; ctx.lineCap = "round"; ctx.lineJoin = "round";
        var i;
        switch (c.kind) {
        case "brightDown": sun(ctx, 2.6, 5.0, 6.8); break;
        case "brightUp":   sun(ctx, 4.4, 7.0, 10.2); break;
        case "mission":
            ctx.globalAlpha = 1;
            rrect(ctx, -6.5, -9.5, 13, 5.5, 1.2); ctx.fill();
            rrect(ctx, -11, -2, 9, 8, 1.2); ctx.fill();
            rrect(ctx, 2, -2, 9, 8, 1.2); ctx.fill();
            break;
        case "launchpad":
            for (var r = 0; r < 3; r++) for (var q = 0; q < 3; q++) {
                rrect(ctx, -10.2 + q * 7.6, -10.2 + r * 7.6, 5.2, 5.2, 1.3); ctx.fill();
            }
            break;
        case "kbdDown":
            rrect(ctx, -10, 3.5, 20, 4, 1.5); ctx.fill();
            ctx.beginPath();
            for (i = -1; i <= 1; i++) ray(ctx, -Math.PI / 2 + i * 0.85, 4, 7.5, 0, 2);
            ctx.stroke();
            break;
        case "kbdUp":
            rrect(ctx, -10, 3.5, 20, 4, 1.5); ctx.fill();
            ctx.beginPath();
            for (i = -2; i <= 2; i++) ray(ctx, -Math.PI / 2 + i * 0.62, 4.5, 11, 0, 2);
            ctx.stroke();
            break;
        case "rewind": tri(ctx, -10, -1); tri(ctx, -1, -1); break;
        case "forward": tri(ctx, -8, 1); tri(ctx, 1, 1); break;
        case "playpause":
            tri(ctx, -11, 1);
            rrect(ctx, 2, -6, 3.2, 12, 0.8); ctx.fill();
            rrect(ctx, 7.5, -6, 3.2, 12, 0.8); ctx.fill();
            break;
        case "mute":
            speaker(ctx);
            ctx.beginPath(); ctx.moveTo(2.5, -4); ctx.lineTo(10, 4); ctx.moveTo(10, -4); ctx.lineTo(2.5, 4); ctx.stroke();
            break;
        case "volDown": speaker(ctx); waves(ctx, [6]); break;
        case "volUp":   speaker(ctx); waves(ctx, [5.5, 8.5, 11.5]); break;
        }
    }
    }
}
