// Draws the icons of both apps from the Mac app's art, as `macos/Sources/NovrinClanKeep/AppIcon.swift` does: node tools/icons.ts
// Their results are in the repository; this runs again only when the art changes.
import { mkdirSync } from "node:fs";
import { dirname, join } from "node:path";
import sharp, { type Sharp } from "sharp";

const root = join(import.meta.dirname, ".."), art = join(root, "../macos/Sources/NovrinClanKeep/Art/icon.png");

// Coordinates are the Mac icon's: 1024 wide, its tile 824 in the middle. The scene reaches beyond the tile, for Android.
const colours = `
  <linearGradient id="sky" gradientUnits="userSpaceOnUse" x1="0" y1="100" x2="0" y2="924"><stop stop-color="#3CC0B2"/><stop offset="1" stop-color="#14707A"/></linearGradient>
  <radialGradient id="sun" gradientUnits="userSpaceOnUse" cx="512" cy="446" r="430"><stop offset="0.047" stop-color="#FFE6A0" stop-opacity="0.8"/><stop offset="1" stop-color="#FFE6A0" stop-opacity="0"/></radialGradient>
  <linearGradient id="hill" x1="0" y1="0" x2="0" y2="1"><stop stop-color="#9AD552"/><stop offset="1" stop-color="#2F7A36"/></linearGradient>
  <linearGradient id="edge" x1="0" y1="0" x2="0" y2="1"><stop stop-color="#fff" stop-opacity="0.6"/><stop offset="1" stop-color="#fff" stop-opacity="0.1"/></linearGradient>
  <clipPath id="tile"><rect x="100" y="100" width="824" height="824" rx="185"/></clipPath>`;
const scene = `<rect x="-200" y="-200" width="1424" height="1424" fill="url(#sky)"/><rect x="-200" y="-200" width="1424" height="1424" fill="url(#sun)"/><ellipse cx="512" cy="942" rx="620" ry="310" fill="url(#hill)"/>`;
const svg = (size: number, box: string, body: string) => Buffer.from(`<svg xmlns="http://www.w3.org/2000/svg" width="${size}" height="${size}" viewBox="${box}"><defs>${colours}</defs>${body}</svg>`);

/** The Keep, `width` of `size` wide in the middle, above its shadow. */
async function keep(size: number, width: number) {
  const picture = await sharp(art).resize(width, width, { fit: "inside" }).png().toBuffer();
  const { width: w, height: h } = await sharp(picture).metadata(), at = { left: Math.round((size - w) / 2), top: Math.round((size - h) / 2) };
  const empty = { create: { width: size, height: size, channels: 4 as const, background: { r: 0, g: 0, b: 0, alpha: 0 } } };
  const alpha = await sharp(await sharp(empty).composite([{ input: picture, left: at.left, top: at.top + Math.round(size * 14 / 1024) }]).png().toBuffer())
    .blur(Math.max(0.5, size * 9 / 1024)).extractChannel("alpha").linear(0.35, 0).raw().toBuffer();
  const shadow = await sharp({ create: { width: size, height: size, channels: 3, background: "#000" } }).joinChannel(alpha, { raw: { width: size, height: size, channels: 1 } }).png().toBuffer();
  return sharp(empty).composite([{ input: shadow }, { input: picture, ...at }]).png().toBuffer();
}
async function save(file: string, picture: Sharp) {
  const to = join(root, file);
  mkdirSync(dirname(to), { recursive: true });
  await picture.toFile(to);
  console.log(file);
}

// Windows shows icons without a margin, so the tile fills the picture.
const n = 512, tile = svg(n, "100 100 824 824", `<g clip-path="url(#tile)">${scene}</g><rect x="103" y="103" width="818" height="818" rx="182" fill="none" stroke="url(#edge)" stroke-width="6"/>`);
await save("desktop/assets/icon.png", sharp(tile).composite([{ input: await keep(n, Math.round(n * 0.94)) }]).png({ compressionLevel: 9 }));

// Android's layers are 108 dp, of which 72 are seen and a circle of 66 is sure: 432 pixels at four to a dp.
const a = 432, side = 824 * 108 / 72, from = 512 - side / 2, res = "android/app/src/main/res/drawable-xxxhdpi";
await save(`${res}/icon_back.webp`, sharp(svg(a, `${from} ${from} ${side} ${side}`, scene)).removeAlpha().webp({ quality: 92 }));
await save(`${res}/icon_front.webp`, sharp(await keep(a, 4 * 62)).webp({ quality: 92, alphaQuality: 95 }));
