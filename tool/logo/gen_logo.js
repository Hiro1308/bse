// Logo pixel-art de Brownight Stake Equalizer.
// Uso, desde la raíz del repo:  node tool/logo/gen_logo.js
// Genera assets/branding/logo.png (1x, fondo transparente) y
// tool/logo/preview.png (x4 sobre fondo de madera, para revisar).
const fs = require('fs');
const path = require('path');
const { encode } = require('../backgrounds/png.js');

const W = 156, H = 92;
const px = new Array(W * H).fill(null); // null = transparente

const hex = (h) => { const n = parseInt(h.slice(1), 16); return [(n >> 16) & 255, (n >> 8) & 255, n & 255]; };
const set = (x, y, c) => { x = Math.round(x); y = Math.round(y); if (x < 0 || y < 0 || x >= W || y >= H) return; px[y * W + x] = c ? hex(c) : null; };
const get = (x, y) => (x < 0 || y < 0 || x >= W || y >= H ? null : px[y * W + x]);
const rect = (x, y, w, h, c) => { for (let j = 0; j < h; j++) for (let i = 0; i < w; i++) set(x + i, y + j, c); };
const hash = (x, y, s = 0) => { let h = (x * 374761393 + y * 668265263 + s * 982451653) >>> 0; h = Math.imul(h ^ (h >>> 13), 1274126177) >>> 0; return ((h ^ (h >>> 16)) >>> 0) / 4294967296; };

// ---------- Fuente pixel 5x7 ----------
const FONT = {
  A: ['.###.', '#...#', '#...#', '#####', '#...#', '#...#', '#...#'],
  B: ['####.', '#...#', '#...#', '####.', '#...#', '#...#', '####.'],
  E: ['#####', '#....', '#....', '####.', '#....', '#....', '#####'],
  G: ['.###.', '#...#', '#....', '#.###', '#...#', '#...#', '.###.'],
  H: ['#...#', '#...#', '#...#', '#####', '#...#', '#...#', '#...#'],
  I: ['###', '.#.', '.#.', '.#.', '.#.', '.#.', '###'],
  K: ['#...#', '#..#.', '#.#..', '##...', '#.#..', '#..#.', '#...#'],
  L: ['#....', '#....', '#....', '#....', '#....', '#....', '#####'],
  N: ['#...#', '##..#', '#.#.#', '#..##', '#...#', '#...#', '#...#'],
  O: ['.###.', '#...#', '#...#', '#...#', '#...#', '#...#', '.###.'],
  Q: ['.###.', '#...#', '#...#', '#...#', '#.#.#', '#..#.', '.##.#'],
  R: ['####.', '#...#', '#...#', '####.', '#.#..', '#..#.', '#...#'],
  S: ['.####', '#....', '#....', '.###.', '....#', '....#', '####.'],
  T: ['#####', '..#..', '..#..', '..#..', '..#..', '..#..', '..#..'],
  U: ['#...#', '#...#', '#...#', '#...#', '#...#', '#...#', '.###.'],
  W: ['#...#', '#...#', '#...#', '#.#.#', '#.#.#', '##.##', '#...#'],
  Z: ['#####', '....#', '...#.', '..#..', '.#...', '#....', '#####'],
  ' ': ['...', '...', '...', '...', '...', '...', '...'],
};
const textWidth = (t, scale, gap) => [...t].reduce((w, ch, i) => w + FONT[ch][0].length * scale + (i ? gap : 0), 0);
// Devuelve la máscara de píxeles del texto (para poder aplicar efectos).
function textMask(t, x0, y0, scale, gap) {
  const mask = new Set();
  let x = x0;
  for (const ch of t) {
    const g = FONT[ch];
    g.forEach((row, gy) => [...row].forEach((c, gx) => {
      if (c !== '#') return;
      for (let j = 0; j < scale; j++) for (let i = 0; i < scale; i++) mask.add((y0 + gy * scale + j) * W + x + gx * scale + i);
    }));
    x += g[0].length * scale + gap;
  }
  return mask;
}
const inMask = (m, x, y) => m.has(y * W + x);

// Contorno de 1 px alrededor de todo lo dibujado hasta ahora.
function outlineAll(c) {
  const add = [];
  for (let y = 0; y < H; y++) for (let x = 0; x < W; x++) {
    if (get(x, y)) continue;
    if (get(x - 1, y) || get(x + 1, y) || get(x, y - 1) || get(x, y + 1)) add.push([x, y]);
  }
  for (const [x, y] of add) set(x, y, c);
}

// ---------- Banner (cinta de madera) para el subtítulo ----------
function banner(y, h, x0, x1) {
  rect(x0, y, x1 - x0, h, '#8a5a32');
  for (let x = x0; x < x1; x++) { set(x, y, '#b07a48'); set(x, y + h - 1, '#5e3a1e'); if (hash(x, 0, 3) < 0.18) set(x, y + 2 + Math.floor(hash(x, 1, 3) * (h - 4)), '#7a4c28'); }
  // colas de la cinta con muesca
  for (const side of [-1, 1]) {
    const ex = side < 0 ? x0 - 1 : x1;
    for (let k = 0; k < 9; k++) {
      const x = ex + side * k;
      for (let j = 2; j < h + 2; j++) {
        const notch = Math.abs(j - (h / 2 + 1)) < (k - 4) * 0.9; // V al final
        if (k > 4 && notch) continue;
        set(x, y + j, j === 2 ? '#8a5a32' : j === h + 1 ? '#3e2412' : '#6e4424');
      }
    }
  }
  // remaches
  for (const x of [x0 + 3, x1 - 4]) { set(x, y + Math.floor(h / 2), '#e8b84a'); }
}

// ---------- Brownie ----------
function brownie(cx, by) {
  const w = 50, sideH = 15, depth = 9; // frente w x sideH, profundidad isométrica
  const x0 = cx - w / 2 - 3, top = by - sideH;
  // cara derecha
  for (let k = 0; k < depth; k++) for (let j = 0; j < sideH; j++) set(x0 + w + k, top + j - k, j > sideH - 4 ? '#3a1c0c' : '#4e2814');
  // cara superior (paralelogramo)
  for (let k = 0; k < depth; k++) for (let i = 0; i < w; i++) set(x0 + i + k, top - k - 1, '#5e3018');
  // frente con capas y migas
  for (let j = 0; j < sideH; j++) for (let i = 0; i < w; i++) {
    const r = hash(i, j, 7);
    set(x0 + i, top + j, r < 0.1 ? '#4a2412' : r < 0.2 ? '#a0603a' : j > sideH - 4 ? '#5a2e16' : j === sideH - 4 ? '#c8945a' : '#7a4424');
  }
  // fudge brillante arriba con gotas sobre el frente
  for (let k = 0; k < depth; k++) for (let i = 1; i < w - 1; i++) set(x0 + i + k, top - k - 1, k === depth - 1 || i < 2 ? '#3a1a0a' : '#2e1406');
  for (let i = 0; i < w; i++) {
    set(x0 + i, top, '#2e1406');
    const drip = hash(i, 9, 2);
    const len = drip < 0.15 ? 4 : drip < 0.35 ? 2 : drip < 0.6 ? 1 : 0;
    for (let j = 1; j <= len; j++) set(x0 + i, top + j, '#2e1406');
    if (len >= 4) set(x0 + i, top + len + 1, '#2e1406');
  }
  for (let j = 0; j < sideH - 3; j++) if (hash(0, j, 5) < 0.6) set(x0 + w, top + j - 1, '#2e1406');
  // brillos del fudge
  for (let i = 4; i < 18; i++) set(x0 + i + 5, top - 5, '#6a3820');
  for (let i = 7; i < 12; i++) set(x0 + i + 6, top - 6, '#b8784a');
  set(x0 + 30 + 2, top - 3, '#7a4428'); set(x0 + 31 + 2, top - 3, '#7a4428');
  // nueces / chips sobre el fudge
  for (const [i, k] of [[28, 2], [12, 1], [40, 5], [22, 6], [34, 3]]) { set(x0 + i + k, top - k - 1, '#c8945a'); set(x0 + i + k + 1, top - k - 1, '#e0b078'); }
  // azúcar impalpable
  for (let n = 0; n < 14; n++) { const i = Math.floor(hash(n, 1, 11) * (w - 4)) + 2, k = Math.floor(hash(n, 2, 11) * (depth - 1)); set(x0 + i + k, top - k - 1, '#f4ead8'); }

}

// ---------- Balanza con monedas ----------
function bigCoin(cx, cy) {
  const r = 5;
  for (let y = -r; y <= r; y++) for (let x = -r; x <= r; x++) {
    const d = x * x + y * y;
    if (d > r * r + 2) continue;
    set(cx + x, cy + y, d > (r - 1) * (r - 1) + 1 ? (x + y > 0 ? '#a8741c' : '#fff0a0') : '#e8b84a');
  }
  const dollar = ['.#.', '###', '#..', '###', '..#', '###', '.#.'];
  dollar.forEach((row, j) => [...row].forEach((c, i) => { if (c === '#') set(cx - 1 + i, cy - 3 + j, '#8a5a14'); }));
}
function miniBrownie(cx, bottomY) {
  const w = 13, h = 6, d = 3, x0 = cx - Math.floor(w / 2) - 1, top = bottomY - h + 1;
  for (let k = 0; k < d; k++) for (let j = 0; j < h; j++) set(x0 + w + k, top + j - k, '#4e2814');
  for (let j = 0; j < h; j++) for (let i = 0; i < w; i++) {
    const r = hash(i + cx, j, 7);
    set(x0 + i, top + j, r < 0.12 ? '#4a2412' : r < 0.24 ? '#a0603a' : j === h - 2 ? '#c8945a' : '#7a4424');
  }
  for (let k = 0; k < d; k++) for (let i = 0; i < w; i++) set(x0 + i + k, top - k - 1, '#2e1406');
  for (let i = 0; i < w; i++) { set(x0 + i, top, '#2e1406'); if (hash(i + cx, 3, 2) < 0.3) set(x0 + i, top + 1, '#2e1406'); }
  for (let i = 2; i < 6; i++) set(x0 + i + 1, top - 2, '#b8784a');
  set(x0 + 9, top - 2, '#e0b078'); set(x0 + 5, top - 3, '#f4ead8'); set(x0 + 11, top - 1, '#f4ead8');
}
function coinStack(cx, baseY, n) {
  for (let k = 0; k < n; k++) {
    const y = baseY - k * 2;
    for (let i = -3; i <= 3; i++) { set(cx + i, y, '#a8741c'); set(cx + i, y - 1, Math.abs(i) === 3 ? '#e8b84a' : '#ffe08a'); }
    set(cx - 4, y, '#a8741c'); set(cx + 4, y, '#a8741c');
    set(cx - 4, y - 1, '#e8b84a'); set(cx + 4, y - 1, '#e8b84a');
  }
  // "$" chiquito brillando en la moneda de arriba
  const ty = baseY - (n - 1) * 2 - 1;
  set(cx - 1, ty, '#fff6d0'); set(cx + 1, ty, '#fff6d0');
}
function balance(cx, baseY) {
  const gold = '#e8b84a', dark = '#a8741c', light = '#fff0a0';
  const postTop = baseY - 24;
  // pie
  rect(cx - 5, baseY - 1, 11, 2, dark); rect(cx - 3, baseY - 3, 7, 2, gold);
  // poste
  for (let y = postTop; y < baseY - 3; y++) { set(cx, y, gold); set(cx + 1, y, dark); set(cx - 1, y, light); }
  // remate
  bigCoin(cx, postTop - 6);
  // brazo horizontal (nivelado = igualado)
  const half = 24, beamY = postTop + 1;
  for (let x = cx - half; x <= cx + half; x++) { set(x, beamY, gold); set(x, beamY + 1, dark); set(x, beamY - 1, Math.abs(x - cx) < 3 ? gold : null); }
  for (let x = cx - half; x <= cx + half; x++) set(x, beamY - 1, null);
  for (let x = cx - half + 1; x < cx + half; x++) set(x, beamY - 1, light);
  // platos colgando con monedas
  for (const side of [-1, 1]) {
    const px0 = cx + side * (half - 2), panY = beamY + 17;
    // cuerdas en V
    for (let j = 1; j < 16; j++) { const t = j / 16; set(px0 - Math.round(10 * t), beamY + 1 + j, '#c8945a'); set(px0 + Math.round(10 * t), beamY + 1 + j, '#c8945a'); }
    // plato
    for (let i = -11; i <= 11; i++) set(px0 + i, panY, i < -6 ? light : gold);
    for (let i = -10; i <= 10; i++) set(px0 + i, panY + 1, gold);
    for (let i = -8; i <= 8; i++) set(px0 + i, panY + 2, dark);
    for (let i = -5; i <= 5; i++) set(px0 + i, panY + 3, dark);
    miniBrownie(px0, panY - 1);
  }
}

// ---------- Composición ----------
const outline = '#1e0e06';

// 1) Brownie arriba, centrado
balance(W / 2, 46);

// 2) Título BROWNIGHT: escala 2, relleno degradé crema -> dorado -> naranja,
//    extrusión marrón hacia abajo (efecto 3D) y contorno.
const title = 'BROWNIGHT';
const tScale = 2, tGap = 2, tw = textWidth(title, tScale, tGap);
const tx = Math.round((W - tw) / 2), ty = 48;
const tMask = textMask(title, tx, ty, tScale, tGap);
const tH = 7 * tScale;
// extrusión (3 px)
for (let d = 3; d >= 1; d--) for (const k of tMask) { const x = k % W, y = Math.floor(k / W); set(x, y + d, d === 3 ? '#3a1c0c' : '#6a3418'); }
const grad = ['#fff6d0', '#ffe08a', '#ffe08a', '#f5c04a', '#f5c04a', '#e8a032', '#e8a032', '#d47a22'];
for (const k of tMask) {
  const x = k % W, y = Math.floor(k / W), t = (y - ty) / tH;
  let c = grad[Math.min(grad.length - 1, Math.floor(t * grad.length))];
  set(x, y, c);
}
// brillo: primera fila de cada trazo más clara
for (const k of tMask) { const x = k % W, y = Math.floor(k / W); if (!inMask(tMask, x, y - 1) && y < ty + 6) set(x, y, '#ffffff'); }

// 3) Banner con STAKE EQUALIZER
const sub = 'STAKE EQUALIZER';
const sw = textWidth(sub, 1, 1);
const bx0 = Math.round((W - sw) / 2) - 6, bx1 = Math.round((W + sw) / 2) + 6, by = 70;
banner(by, 13, bx0, bx1);
const sMask = textMask(sub, Math.round((W - sw) / 2), by + 3, 1, 1);
for (const k of sMask) { const x = k % W, y = Math.floor(k / W); set(x + 1, y + 1, '#3e2412'); }
for (const k of sMask) { const x = k % W, y = Math.floor(k / W); set(x, y, '#fff0c8'); }

// 4) destellos
const sparkle = (x, y, c = '#fff6d0') => { set(x, y, c); set(x - 1, y, c); set(x + 1, y, c); set(x, y - 1, c); set(x, y + 1, c); };
sparkle(30, 12); sparkle(126, 12); set(22, 30, '#fff6d0'); set(134, 34, '#fff6d0');

// 5) contorno general
outlineAll(outline);

// ---------- Salida ----------
function toPng(scale, bg) {
  const w = W * scale, h = H * scale, buf = Buffer.alloc(w * h * 4);
  for (let y = 0; y < h; y++) for (let x = 0; x < w; x++) {
    const c = px[Math.floor(y / scale) * W + Math.floor(x / scale)], o = (y * w + x) * 4;
    const b = bg ? bg(x, y) : null;
    const v = c || b;
    if (v) { buf[o] = v[0]; buf[o + 1] = v[1]; buf[o + 2] = v[2]; buf[o + 3] = 255; }
  }
  return encode(w, h, buf);
}
// Recorta los márgenes transparentes para el asset.
let minX = W, minY = H, maxX = 0, maxY = 0;
for (let y = 0; y < H; y++) for (let x = 0; x < W; x++) if (px[y * W + x]) { minX = Math.min(minX, x); maxX = Math.max(maxX, x); minY = Math.min(minY, y); maxY = Math.max(maxY, y); }
fs.mkdirSync(path.join('assets', 'branding'), { recursive: true });
{
  const w = maxX - minX + 1, h = maxY - minY + 1, buf = Buffer.alloc(w * h * 4);
  for (let y = 0; y < h; y++) for (let x = 0; x < w; x++) { const c = px[(y + minY) * W + x + minX], o = (y * w + x) * 4; if (c) { buf[o] = c[0]; buf[o + 1] = c[1]; buf[o + 2] = c[2]; buf[o + 3] = 255; } }
  fs.writeFileSync(path.join('assets', 'branding', 'logo.png'), encode(w, h, buf));
  console.log(`logo.png ${w}x${h}`);
}
const wood = (x, y) => { const plank = Math.floor(y / 4 / 10); return hex(Math.floor(y / 4) % 10 === 0 ? '#2a180c' : plank % 2 ? '#4a2e1a' : '#553520'); };
fs.writeFileSync(path.join('tool', 'logo', 'preview.png'), toPng(4, wood));
