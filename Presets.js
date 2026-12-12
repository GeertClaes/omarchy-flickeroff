.pragma library

// Settings resolution for the FlickerOff plugin.
//
// Omarchy hands a bar widget its inline shell.json entry as a plain object
// (every key except "id"). resolve() turns that into one fully populated,
// clamped config object so the QML never has to guess at a missing or
// mistyped value. Pure JS on purpose: tests/presets.test.mjs runs it in node.

// Logical-pixel geometry measured on a 2020 13" MacBook Pro (eDP-1, 2048 wide,
// Touch Bar glass 185..1923 px). Every value here is a plain number a user can
// override with preset = "custom".
var PRESETS = {
  "mbp13-2020": {
    marginLeft: 185,         // left edge of the Touch Bar glass (F1 left edge)
    marginRight: 125,        // distance from the right screen edge to the glass end
    specialInsetLeft: 118,   // extra inset of the 10-icon layout inside the glass
    specialInsetRight: 127,
    bottomMargin: 6,         // gap between the strip and the screen's bottom edge
    fnInset: 46,             // outer margin of the F1-F12 row
    fnSpacing: 13,           // gap between F-keys
    keyGap: 11,              // gap between keys inside an icon group
    outerGroupGap: 78,       // gap after group 1 and before group 4
    midGroupGap: 82          // gap between the keyboard-backlight and media groups
  }
}

var GEOMETRY = [
  ["marginLeft", 0, 1200], ["marginRight", 0, 1200],
  ["specialInsetLeft", 0, 600], ["specialInsetRight", 0, 600],
  ["bottomMargin", 0, 200], ["fnInset", 0, 300], ["fnSpacing", 0, 80],
  ["keyGap", 0, 80], ["outerGroupGap", 0, 300], ["midGroupGap", 0, 300]
]

function toBool(value, fallback) {
  if (value === true || value === false) return value
  if (value === "true" || value === 1 || value === "1") return true
  if (value === "false" || value === 0 || value === "0") return false
  return fallback
}

function toInt(value, fallback, lo, hi) {
  var n = Math.round(Number(value))
  if (value === undefined || value === null || value === "" || isNaN(n)) n = fallback
  return Math.max(lo, Math.min(hi, n))
}

function toEnum(value, allowed, fallback) {
  return allowed.indexOf(value) !== -1 ? value : fallback
}

function resolve(settings) {
  var s = settings || {}
  var preset = toEnum(s.preset, ["mbp13-2020", "custom"], "mbp13-2020")
  var base = PRESETS["mbp13-2020"]

  var cfg = {
    preset: preset,

    // behaviour
    showBarIcon: toBool(s.showBarIcon, true),
    showOnStart: toBool(s.showOnStart, false),
    layout: toEnum(s.layout, ["auto", "media", "function"], "auto"),
    clickable: toBool(s.clickable, true),
    screenName: typeof s.screenName === "string" ? s.screenName : "eDP-1",

    // look
    followTheme: toBool(s.followTheme, true),
    showBackground: toBool(s.showBackground, false),
    backgroundOpacity: toInt(s.backgroundOpacity, 85, 0, 100),
    keyOpacity: toInt(s.keyOpacity, 100, 10, 100),
    stripHeight: toInt(s.stripHeight, 56, 24, 120),
    cornerRadius: toInt(s.cornerRadius, 11, 0, 40),
    iconScale: toInt(s.iconScale, 125, 50, 250),
    fnFontSize: toInt(s.fnFontSize, 16, 8, 40),
    showOutline: toBool(s.showOutline, false),
    padY: 4
  }

  for (var i = 0; i < GEOMETRY.length; i++) {
    var key = GEOMETRY[i][0]
    cfg[key] = preset === "custom"
      ? toInt(s[key], base[key], GEOMETRY[i][1], GEOMETRY[i][2])
      : base[key]
  }
  return cfg
}
