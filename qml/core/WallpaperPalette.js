.pragma library

function tone(color, maxSaturation, lightness) {
    return Qt.hsla(Math.max(0, color.hslHue), Math.min(maxSaturation, color.hslSaturation), lightness, 1);
}

function blend(base, accent, amount) {
    return Qt.rgba(base.r + (accent.r - base.r) * amount,
                   base.g + (accent.g - base.g) * amount,
                   base.b + (accent.b - base.b) * amount, 1);
}

function forField(palette) {
    const [surface, text, primary, secondary, tertiary] = palette.map(color => Qt.color(color));
    const light = surface.hslLightness >= 0.5;
    const base = tone(surface, 0.16, light ? 0.94 : 0.16);
    const ink = tone(text, 0.12, light ? 0.12 : 0.94);
    const secondaryTint = blend(primary, secondary, 0.48);
    const tertiaryTint = blend(primary, tertiary, 0.48);

    // Text roles from DMS stay separate from the tints used to paint the field.
    // Mix the other accents with the primary hue to soften abrupt shifts across the gradient.
    return {
        color: base.toString(),
        ink: ink.toString(),
        line: blend(base, ink, 0.4).toString(),
        pillA: tone(primary, 0.24, light ? 0.87 : 0.20).toString(),
        pillB: tone(secondaryTint, 0.20, light ? 0.91 : 0.24).toString(),
        pillC: tone(tertiaryTint, 0.24, light ? 0.85 : 0.27).toString(),
        tileColor: tone(primary, 0.24, light ? 0.75 : 0.35).toString(),
        tileAlt: tone(tertiaryTint, 0.20, light ? 0.80 : 0.31).toString()
    };
}
