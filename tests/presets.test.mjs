// node tests/presets.test.mjs
import { readFileSync } from "node:fs";
import assert from "node:assert/strict";

const src = readFileSync(new URL("../Presets.js", import.meta.url), "utf8").replace(/^\.pragma library/m, "");
const P = new Function(src + "; return { resolve, PRESETS };")();

// defaults = Bruno's tuned 13" 2020 geometry
const d = P.resolve({});
assert.deepEqual(
  [d.marginLeft, d.marginRight, d.specialInsetLeft, d.specialInsetRight, d.stripHeight, d.fnInset, d.fnSpacing, d.keyGap, d.outerGroupGap, d.midGroupGap, d.cornerRadius, d.iconScale],
  [185, 125, 118, 127, 56, 46, 13, 11, 78, 82, 11, 125]);
assert.equal(d.showBackground, false);
assert.equal(d.clickable, true);
assert.equal(d.layout, "auto");

// geometry overrides are ignored unless preset is custom
assert.equal(P.resolve({ marginLeft: 300 }).marginLeft, 185);
assert.equal(P.resolve({ preset: "custom", marginLeft: 300 }).marginLeft, 300);
assert.equal(P.resolve({ preset: "custom" }).marginLeft, 185);

// clamping and coercion
assert.equal(P.resolve({ stripHeight: 9999 }).stripHeight, 120);
assert.equal(P.resolve({ backgroundOpacity: -5 }).backgroundOpacity, 0);
assert.equal(P.resolve({ iconScale: "140" }).iconScale, 140);
assert.equal(P.resolve({ iconScale: "abc" }).iconScale, 125);
assert.equal(P.resolve({ showBackground: "true" }).showBackground, true);
assert.equal(P.resolve({ layout: "bogus" }).layout, "auto");
assert.equal(P.resolve(null).preset, "mbp13-2020");

console.log("presets: ok");
