// Mini motor de dibujo pixel-art (sin dependencias).
const { encode } = require('./png.js');

const hex = (h) => {
  const n = parseInt(h.replace('#', ''), 16);
  return [(n >> 16) & 255, (n >> 8) & 255, n & 255];
};

// Matriz de Bayer 4x4 para tramado ordenado (degradés retro).
const BAYER = [
  [0, 8, 2, 10],
  [12, 4, 14, 6],
  [3, 11, 1, 9],
  [15, 7, 13, 5],
];

function hash(x, y, s = 0) {
  let h = (x * 374761393 + y * 668265263 + s * 2147483647) >>> 0;
  h = Math.imul(h ^ (h >>> 13), 1274126177) >>> 0;
  return ((h ^ (h >>> 16)) >>> 0) / 4294967296;
}

// Ruido 1D suave (para siluetas de montañas, colinas, árboles).
function noise1(x, seed = 0) {
  const i = Math.floor(x), f = x - i;
  const a = hash(i, 0, seed), b = hash(i + 1, 0, seed);
  const t = f * f * (3 - 2 * f);
  return a + (b - a) * t;
}
function fbm1(x, seed = 0, oct = 4) {
  let v = 0, amp = 0.5, fr = 1, tot = 0;
  for (let o = 0; o < oct; o++) { v += noise1(x * fr, seed + o * 17) * amp; tot += amp; amp *= 0.5; fr *= 2; }
  return v / tot;
}

class Canvas {
  constructor(w, h) {
    this.w = w; this.h = h;
    this.px = new Array(w * h).fill(null).map(() => [0, 0, 0]);
  }
  set(x, y, c) {
    x = Math.round(x); y = Math.round(y);
    if (x < 0 || y < 0 || x >= this.w || y >= this.h || !c) return;
    this.px[y * this.w + x] = typeof c === 'string' ? hex(c) : c;
  }
  get(x, y) { return this.px[y * this.w + x]; }
  rect(x, y, w, h, c) { for (let yy = y; yy < y + h; yy++) for (let xx = x; xx < x + w; xx++) this.set(xx, yy, c); }
  hline(x0, x1, y, c) { for (let x = x0; x <= x1; x++) this.set(x, y, c); }
  vline(x, y0, y1, c) { for (let y = y0; y <= y1; y++) this.set(x, y, c); }
  line(x0, y0, x1, y1, c) {
    x0 = Math.round(x0); y0 = Math.round(y0); x1 = Math.round(x1); y1 = Math.round(y1);
    const dx = Math.abs(x1 - x0), sx = x0 < x1 ? 1 : -1, dy = -Math.abs(y1 - y0), sy = y0 < y1 ? 1 : -1;
    let err = dx + dy;
    for (;;) { this.set(x0, y0, c); if (x0 === x1 && y0 === y1) break; const e2 = 2 * err; if (e2 >= dy) { err += dy; x0 += sx; } if (e2 <= dx) { err += dx; y0 += sy; } }
  }
  disc(cx, cy, r, c) {
    for (let y = -r; y <= r; y++) for (let x = -r; x <= r; x++) if (x * x + y * y <= r * r + r * 0.6) this.set(cx + x, cy + y, c);
  }
  ring(cx, cy, r, c) {
    for (let y = -r; y <= r; y++) for (let x = -r; x <= r; x++) {
      const d = x * x + y * y; if (d <= r * r + r * 0.6 && d >= (r - 1) * (r - 1) + (r - 1) * 0.6) this.set(cx + x, cy + y, c);
    }
  }
  // Triángulo relleno (para techos, montañas, árboles).
  tri(ax, ay, bx, by, cx, cy, c) {
    const minX = Math.floor(Math.min(ax, bx, cx)), maxX = Math.ceil(Math.max(ax, bx, cx));
    const minY = Math.floor(Math.min(ay, by, cy)), maxY = Math.ceil(Math.max(ay, by, cy));
    const e = (px, py, x0, y0, x1, y1) => (px - x0) * (y1 - y0) - (py - y0) * (x1 - x0);
    for (let y = minY; y <= maxY; y++) for (let x = minX; x <= maxX; x++) {
      const px = x + 0.5, py = y + 0.5;
      const w0 = e(px, py, bx, by, cx, cy), w1 = e(px, py, cx, cy, ax, ay), w2 = e(px, py, ax, ay, bx, by);
      if ((w0 >= 0 && w1 >= 0 && w2 >= 0) || (w0 <= 0 && w1 <= 0 && w2 <= 0)) this.set(x, y, c);
    }
  }
  // Degradé vertical con tramado entre una lista de colores.
  gradient(y0, y1, colors, x0 = 0, x1 = this.w - 1) {
    const n = colors.length - 1;
    for (let y = y0; y <= y1; y++) {
      const t = (y - y0) / Math.max(1, y1 - y0) * n;
      const i = Math.min(n - 1, Math.floor(t)), f = t - i;
      for (let x = x0; x <= x1; x++) {
        const th = (BAYER[y & 3][x & 3] + 0.5) / 16;
        this.set(x, y, f > th ? colors[i + 1] : colors[i]);
      }
    }
  }
  // Rellena desde cada columna x hacia abajo a partir de topFn(x).
  fillBelow(topFn, c, yMax = this.h - 1) {
    for (let x = 0; x < this.w; x++) { const t = Math.round(topFn(x)); for (let y = Math.max(0, t); y <= yMax; y++) this.set(x, y, typeof c === 'function' ? c(x, y, t) : c); }
  }
  dither(x, y, f) { return f > (BAYER[y & 3][x & 3] + 0.5) / 16; }
  toPng(scale = 1) {
    const W = this.w * scale, H = this.h * scale, buf = Buffer.alloc(W * H * 4);
    for (let y = 0; y < H; y++) for (let x = 0; x < W; x++) {
      const c = this.px[Math.floor(y / scale) * this.w + Math.floor(x / scale)], o = (y * W + x) * 4;
      buf[o] = c[0]; buf[o + 1] = c[1]; buf[o + 2] = c[2]; buf[o + 3] = 255;
    }
    return encode(W, H, buf);
  }
}

module.exports = { Canvas, hash, noise1, fbm1, hex };
