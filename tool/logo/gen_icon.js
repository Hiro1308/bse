// Ícono de la app: fondo de madera + brownie grande centrado.
// Uso, desde la raíz del repo:  node tool/logo/gen_icon.js
// Dibuja en 64x64 y exporta todos los tamaños de Android, iOS y web.
const fs = require('fs');
const path = require('path');
const { encode } = require('../backgrounds/png.js');

const N = 64;
const px = new Array(N * N).fill(null);
const hex = (h) => { const n = parseInt(h.slice(1), 16); return [(n >> 16) & 255, (n >> 8) & 255, n & 255]; };
const set = (x, y, c) => { if (x < 0 || y < 0 || x >= N || y >= N) return; px[y * N + x] = hex(c); };
const hash = (x, y, s = 0) => { let h = (x * 374761393 + y * 668265263 + s * 982451653) >>> 0; h = Math.imul(h ^ (h >>> 13), 1274126177) >>> 0; return ((h ^ (h >>> 16)) >>> 0) / 4294967296; };

// ---------- Madera: tablones horizontales con veta y clavos ----------
const PLANK = 8;
for (let y = 0; y < N; y++) for (let x = 0; x < N; x++) {
  const p = Math.floor(y / PLANK), yy = y % PLANK;
  const base = p % 2 ? '#7a4c2a' : '#8a5a32';
  let c = base;
  if (yy === 0) c = '#3b2314';                 // junta entre tablones
  else if (yy === 1) c = p % 2 ? '#9a6a3e' : '#a8784a'; // borde iluminado
  else if (yy === PLANK - 1) c = '#5e3a1e';    // borde en sombra
  else if (hash(Math.floor((x + p * 13) / 6), y, 4) < 0.22) c = p % 2 ? '#6e4424' : '#7a4c2a'; // veta
  // cortes verticales de tablón, desfasados
  if ((x + p * 23) % 40 === 0 && yy !== 0) c = '#3b2314';
  set(x, y, c);
}
for (let p = 0; p < N / PLANK; p++) for (const x of [3, N - 4]) { set(x, p * PLANK + 4, '#2a180c'); set(x, p * PLANK + 3, '#c8945a'); }

// ---------- Brownie ----------
// Mismas proporciones que el brownie del logo, grande y centrado.
const w = 46, sideH = 18, depth = 11;
const x0 = Math.round((N - (w + depth)) / 2), top = Math.round((N - (sideH + depth)) / 2) + depth;
const brownie = new Set(); // para el contorno
const bset = (x, y, c) => { set(x, y, c); brownie.add(y * N + x); };

// sombra sobre la madera
for (let y = -2; y <= 2; y++) for (let x = -31; x <= 31; x++) if ((x * x) / 961 + (y * y) / 4 <= 1) {
  const X = x0 + Math.round((w + depth) / 2) + x, Y = top + sideH + 1 + y;
  if (X >= 0 && X < N && Y < N) { const c = px[Y * N + X]; px[Y * N + X] = c.map((v) => Math.round(v * 0.6)); }
}
// cara derecha
for (let k = 0; k < depth; k++) for (let j = 0; j < sideH; j++) bset(x0 + w + k, top + j - k, j > sideH - 5 ? '#3a1c0c' : '#4e2814');
// frente con migas y capa clara
for (let j = 0; j < sideH; j++) for (let i = 0; i < w; i++) {
  const r = hash(i, j, 7);
  bset(x0 + i, top + j, r < 0.1 ? '#4a2412' : r < 0.2 ? '#a0603a' : j > sideH - 5 ? '#5a2e16' : j === sideH - 5 ? '#c8945a' : '#7a4424');
}
// tapa de fudge
for (let k = 0; k < depth; k++) for (let i = 0; i < w; i++) bset(x0 + i + k, top - k - 1, k === depth - 1 ? '#3a1a0a' : '#2e1406');
// chorreado sobre el frente
for (let i = 0; i < w; i++) {
  bset(x0 + i, top, '#2e1406');
  const d = hash(i, 9, 2), len = d < 0.15 ? 5 : d < 0.35 ? 3 : d < 0.6 ? 1 : 0;
  for (let j = 1; j <= len; j++) bset(x0 + i, top + j, '#2e1406');
  if (len >= 5) bset(x0 + i, top + len + 1, '#2e1406');
}
for (let j = 0; j < sideH - 5; j++) if (hash(0, j, 5) < 0.6) bset(x0 + w, top + j - 1, '#2e1406');
// brillo del fudge
for (let i = 5; i < 19; i++) bset(x0 + i + 6, top - 7, '#6a3820');
for (let i = 8; i < 13; i++) bset(x0 + i + 7, top - 8, '#b8784a');
// nueces y azúcar
for (const [i, k] of [[28, 2], [12, 1], [38, 6], [21, 7], [33, 4], [6, 5]]) { bset(x0 + i + k, top - k - 1, '#c8945a'); bset(x0 + i + k + 1, top - k - 1, '#e0b078'); }
for (let n = 0; n < 16; n++) { const i = Math.floor(hash(n, 1, 11) * (w - 4)) + 2, k = Math.floor(hash(n, 2, 11) * (depth - 1)); bset(x0 + i + k, top - k - 1, '#f4ead8'); }
// contorno oscuro alrededor del brownie
const edge = [];
for (const key of brownie) {
  const x = key % N, y = Math.floor(key / N);
  for (const [dx, dy] of [[1, 0], [-1, 0], [0, 1], [0, -1]]) { const k2 = (y + dy) * N + x + dx; if (!brownie.has(k2)) edge.push([x + dx, y + dy]); }
}
for (const [x, y] of edge) set(x, y, '#1e0e06');

// ---------- Exportar ----------
// Escalado: vecino más cercano si el tamaño es múltiplo de 64; si no,
// promedio por área desde la versión x16 (1024) para que no quede dentado.
const big = 1024, S = big / N;
function render(size) {
  const buf = Buffer.alloc(size * size * 4);
  for (let y = 0; y < size; y++) for (let x = 0; x < size; x++) {
    const o = (y * size + x) * 4;
    if (size % N === 0) {
      const c = px[Math.floor(y * N / size) * N + Math.floor(x * N / size)];
      buf[o] = c[0]; buf[o + 1] = c[1]; buf[o + 2] = c[2];
    } else {
      const x0 = x * big / size, x1 = (x + 1) * big / size, y0 = y * big / size, y1 = (y + 1) * big / size;
      let r = 0, g = 0, b = 0, a = 0;
      for (let yy = Math.floor(y0); yy < Math.ceil(y1); yy++) for (let xx = Math.floor(x0); xx < Math.ceil(x1); xx++) {
        const wgt = (Math.min(xx + 1, x1) - Math.max(xx, x0)) * (Math.min(yy + 1, y1) - Math.max(yy, y0));
        const c = px[Math.floor(yy / S) * N + Math.floor(xx / S)];
        r += c[0] * wgt; g += c[1] * wgt; b += c[2] * wgt; a += wgt;
      }
      buf[o] = Math.round(r / a); buf[o + 1] = Math.round(g / a); buf[o + 2] = Math.round(b / a);
    }
    buf[o + 3] = 255;
  }
  return encode(size, size, buf);
}
const out = (file, size) => { fs.mkdirSync(path.dirname(file), { recursive: true }); fs.writeFileSync(file, render(size)); };

// Android
for (const [d, s] of [['mdpi', 48], ['hdpi', 72], ['xhdpi', 96], ['xxhdpi', 144], ['xxxhdpi', 192]]) out(`android/app/src/main/res/mipmap-${d}/ic_launcher.png`, s);
// iOS
const ios = 'ios/Runner/Assets.xcassets/AppIcon.appiconset';
for (const [name, s] of [['20x20@1x', 20], ['20x20@2x', 40], ['20x20@3x', 60], ['29x29@1x', 29], ['29x29@2x', 58], ['29x29@3x', 87], ['40x40@1x', 40], ['40x40@2x', 80], ['40x40@3x', 120], ['60x60@2x', 120], ['60x60@3x', 180], ['76x76@1x', 76], ['76x76@2x', 152], ['83.5x83.5@2x', 167], ['1024x1024@1x', 1024]]) out(`${ios}/Icon-App-${name}.png`, s);
// Web
out('web/favicon.png', 32);
for (const s of [192, 512]) { out(`web/icons/Icon-${s}.png`, s); out(`web/icons/Icon-maskable-${s}.png`, s); }
// Copia grande para usar donde haga falta (tiendas, redes)
out('assets/branding/app_icon_1024.png', 1024);
// Vista previa: ícono + versión chica
out('tool/logo/icon_preview.png', 512);
console.log('OK');
