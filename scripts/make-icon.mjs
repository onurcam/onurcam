// Generates the Paws Circle app icon (1024x1024 PNG) with no dependencies:
// warm terracotta gradient background, white paw print, 3x3 supersampling.
import { deflateSync } from "node:zlib";
import { writeFileSync } from "node:fs";

const SIZE = 1024;
const SS = 3; // supersample factor

// Brand colours (match PawTheme.accent family)
const top = [0xd9, 0x8f, 0x66];    // lighter warm terracotta
const bottom = [0xb8, 0x67, 0x40]; // deeper terracotta
const paw = [0xff, 0xf7, 0xef];    // warm white

// Paw geometry in 1024-space
const mainPad = { cx: 512, cy: 655, rx: 232, ry: 188, rot: 0 };
const toes = [
  { cx: 265, cy: 430, rx: 92, ry: 108, rot: -0.35 },
  { cx: 412, cy: 318, rx: 88, ry: 110, rot: -0.12 },
  { cx: 612, cy: 318, rx: 88, ry: 110, rot: 0.12 },
  { cx: 759, cy: 430, rx: 92, ry: 108, rot: 0.35 },
];
const shapes = [mainPad, ...toes];

function insideEllipse(x, y, e) {
  const dx = x - e.cx;
  const dy = y - e.cy;
  const cos = Math.cos(e.rot);
  const sin = Math.sin(e.rot);
  const lx = dx * cos + dy * sin;
  const ly = -dx * sin + dy * cos;
  return (lx * lx) / (e.rx * e.rx) + (ly * ly) / (e.ry * e.ry) <= 1;
}

const raw = Buffer.alloc(SIZE * (SIZE * 4 + 1));
for (let y = 0; y < SIZE; y++) {
  raw[y * (SIZE * 4 + 1)] = 0; // filter: none
  for (let x = 0; x < SIZE; x++) {
    // gradient by diagonal position
    const t = (x + y) / (2 * SIZE);
    const bg = [
      Math.round(top[0] + (bottom[0] - top[0]) * t),
      Math.round(top[1] + (bottom[1] - top[1]) * t),
      Math.round(top[2] + (bottom[2] - top[2]) * t),
    ];
    // supersampled paw coverage
    let hits = 0;
    for (let sy = 0; sy < SS; sy++) {
      for (let sx = 0; sx < SS; sx++) {
        const px = x + (sx + 0.5) / SS;
        const py = y + (sy + 0.5) / SS;
        if (shapes.some((s) => insideEllipse(px, py, s))) hits++;
      }
    }
    const a = hits / (SS * SS);
    const o = y * (SIZE * 4 + 1) + 1 + x * 4;
    raw[o] = Math.round(bg[0] + (paw[0] - bg[0]) * a);
    raw[o + 1] = Math.round(bg[1] + (paw[1] - bg[1]) * a);
    raw[o + 2] = Math.round(bg[2] + (paw[2] - bg[2]) * a);
    raw[o + 3] = 255;
  }
}

// --- minimal PNG encoder ---
const crcTable = Array.from({ length: 256 }, (_, n) => {
  let c = n;
  for (let k = 0; k < 8; k++) c = c & 1 ? 0xedb88320 ^ (c >>> 1) : c >>> 1;
  return c >>> 0;
});
const crc32 = (buf) => {
  let c = 0xffffffff;
  for (const b of buf) c = crcTable[(c ^ b) & 0xff] ^ (c >>> 8);
  return (c ^ 0xffffffff) >>> 0;
};
function chunk(type, data) {
  const len = Buffer.alloc(4);
  len.writeUInt32BE(data.length);
  const body = Buffer.concat([Buffer.from(type, "ascii"), data]);
  const crc = Buffer.alloc(4);
  crc.writeUInt32BE(crc32(body));
  return Buffer.concat([len, body, crc]);
}
const ihdr = Buffer.alloc(13);
ihdr.writeUInt32BE(SIZE, 0);
ihdr.writeUInt32BE(SIZE, 4);
ihdr[8] = 8;  // bit depth
ihdr[9] = 6;  // RGBA
const png = Buffer.concat([
  Buffer.from([0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a]),
  chunk("IHDR", ihdr),
  chunk("IDAT", deflateSync(raw, { level: 9 })),
  chunk("IEND", Buffer.alloc(0)),
]);

const out = process.argv[2] ?? "AppIcon.png";
writeFileSync(out, png);
console.log(`wrote ${out} (${png.length} bytes)`);
