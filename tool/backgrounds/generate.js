// Genera los fondos pixel-art en assets/backgrounds/ y una hoja de muestra.
// Uso, desde la raíz del repo:  node tool/backgrounds/generate.js
const fs = require('fs');
const path = require('path');
const { Canvas } = require('./canvas.js');
const { encode } = require('./png.js');
const scenes = require('./scenes.js');

const SIZE = 128; // resolución "real" del pixel art
const OUT = path.join('assets', 'backgrounds');
fs.mkdirSync(OUT, { recursive: true });

const rendered = [];
for (const [id, , draw] of scenes) {
  const c = new Canvas(SIZE, SIZE);
  draw(c);
  fs.writeFileSync(path.join(OUT, `${id}.png`), c.toPng(1));
  rendered.push(c);
}

// Hoja de muestra 5x2, escalada x3.
const S = 3, pad = 8, cols = 5, rows = Math.ceil(rendered.length / cols);
const cw = SIZE * S, W = cols * (cw + pad) + pad, H = rows * (cw + pad) + pad;
const buf = Buffer.alloc(W * H * 4);
for (let i = 0; i < W * H; i++) { buf[i * 4] = 30; buf[i * 4 + 1] = 18; buf[i * 4 + 2] = 10; buf[i * 4 + 3] = 255; }
rendered.forEach((c, k) => {
  const ox = pad + (k % cols) * (cw + pad), oy = pad + Math.floor(k / cols) * (cw + pad);
  for (let y = 0; y < cw; y++) for (let x = 0; x < cw; x++) {
    const p = c.px[Math.floor(y / S) * SIZE + Math.floor(x / S)], o = ((oy + y) * W + ox + x) * 4;
    buf[o] = p[0]; buf[o + 1] = p[1]; buf[o + 2] = p[2];
  }
});
fs.writeFileSync(path.join('tool', 'backgrounds', 'preview.png'), encode(W, H, buf));
console.log(`OK: ${rendered.length} fondos en ${OUT}`);
