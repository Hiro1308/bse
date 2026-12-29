// Logos 8-bit de los bancos (32x32, fondo transparente fuera del azulejo).
// Uso, desde la raíz del repo:  node tool/banks/gen_bank_logos.js
// Salida: assets/banks/<id>.png. Son íconos estilizados, no los logos oficiales:
// color de marca + inicial / forma reconocible.
const fs = require('fs');
const path = require('path');
const { encode } = require('../backgrounds/png.js');

const N = 32;
const hex = (h) => { const n = parseInt(h.slice(1), 16); return [(n >> 16) & 255, (n >> 8) & 255, n & 255, 255]; };
const mix = (a, b, t) => a.map((v, i) => (i === 3 ? 255 : Math.round(v + (b[i] - v) * t)));

// Letras 3x5 (y algunas más anchas) para los nombres.
const FONT = {
  B: ['##.', '#.#', '##.', '#.#', '##.'],
  V: ['#.#', '#.#', '#.#', '#.#', '.#.'],
  A: ['.#.', '#.#', '###', '#.#', '#.#'],
  R: ['##.', '#.#', '##.', '#.#', '#.#'],
  O: ['.#.', '#.#', '#.#', '#.#', '.#.'],
  U: ['#.#', '#.#', '#.#', '#.#', '###'],
  i: ['#', '.', '#', '#', '#'],
  t: ['.#.', '###', '.#.', '.#.', '.##'],
  a: ['...', '##.', '.##', '#.#', '###'],
  ú: ['.#.', '#..', '#.#', '#.#', '###'].map((r, k) => (k === 0 ? '..#' : r)),
  p: ['##.', '#.#', '##.', '#..', '#..'],
  r: ['...', '#.#', '##.', '#..', '#..'],
  e: ['.#.', '#.#', '###', '#..', '.##'],
  x: ['...', '#.#', '.#.', '#.#', '#.#'],
};
// ú: acento arriba + u
FONT['ú'] = ['..#', '.#.', '#.#', '#.#', '###'];

function canvas() { return new Array(N * N).fill(null); }
function set(px, x, y, c) { if (x >= 0 && y >= 0 && x < N && y < N) px[y * N + x] = c; }

/// Azulejo biselado con esquinas redondeadas.
function tile(px, base, outline) {
  const light = mix(base, [255, 255, 255, 255], 0.35);
  const dark = mix(base, [0, 0, 0, 255], 0.35);
  const r = 4; // radio de esquina
  const inside = (x, y) => {
    const cx = x < r ? r : x > N - 1 - r ? N - 1 - r : x;
    const cy = y < r ? r : y > N - 1 - r ? N - 1 - r : y;
    return (x - cx) ** 2 + (y - cy) ** 2 <= r * r + 1;
  };
  for (let y = 0; y < N; y++) for (let x = 0; x < N; x++) {
    if (!inside(x, y)) continue;
    const edge = !inside(x - 1, y) || !inside(x + 1, y) || !inside(x, y - 1) || !inside(x, y + 1);
    let c = base;
    if (edge) c = outline;
    else if (!inside(x, y - 2) || !inside(x - 2, y)) c = light; // borde iluminado
    else if (!inside(x, y + 2) || !inside(x + 2, y)) c = dark;  // borde en sombra
    set(px, x, y, c);
  }
}

/// Dibuja un bitmap ('#' encendido) con sombra de 1px abajo-derecha.
function stamp(px, rows, x0, y0, color, shadow, scale = 1) {
  for (const [dx, dy, c] of shadow ? [[1, 1, shadow], [0, 0, color]] : [[0, 0, color]]) {
    rows.forEach((row, j) => [...row].forEach((ch, i) => {
      if (ch !== '#') return;
      for (let sy = 0; sy < scale; sy++) for (let sx = 0; sx < scale; sx++) {
        set(px, x0 + i * scale + sx + dx * scale, y0 + j * scale + sy + dy * scale, c);
      }
    }));
  }
}

function word(text, scale = 1) {
  const glyphs = [...text].map((ch) => FONT[ch]);
  const rows = [];
  for (let j = 0; j < 5; j++) rows.push(glyphs.map((g) => g[j]).join('.'));
  return rows;
}

function centered(px, rows, color, shadow, scale = 1, dy = 0) {
  const w = Math.max(...rows.map((r) => r.length)) * scale;
  const h = rows.length * scale;
  stamp(px, rows, Math.floor((N - w) / 2), Math.floor((N - h) / 2) + dy, color, shadow, scale);
}

const BANKS = {
  // Itaú: azulejo naranja, "itaú" en azul.
  itau() {
    const px = canvas();
    tile(px, hex('#ec7000'), hex('#3a1c00'));
    // recuadro azul interior
    for (let y = 9; y < 23; y++) for (let x = 5; x < 27; x++) {
      const corner = (x === 5 || x === 26) && (y === 9 || y === 22);
      if (!corner) set(px, x, y, hex('#003a8f'));
    }
    centered(px, word('itaú'), hex('#ffd200'), null, 1, 0);
    return px;
  },
  // Santander: rojo con la llama blanca.
  santander() {
    const px = canvas();
    tile(px, hex('#ec0000'), hex('#4a0000'));
    const flame = [
      '.....#......',
      '....##......',
      '...###...#..',
      '...####.##..',
      '..#####.###.',
      '..#####.###.',
      '.######.####',
      '.##########.',
      '.##.#####...',
      '..##........',
      '...#######..',
      '..#########.',
      '.###########',
      '..#########.',
    ];
    centered(px, flame, hex('#ffffff'), hex('#8a0000'), 1, 0);
    return px;
  },
  // BBVA: azul marino, "BBVA" en blanco con subrayado celeste.
  bbva() {
    const px = canvas();
    tile(px, hex('#072146'), hex('#000a1c'));
    centered(px, word('BBVA'), hex('#ffffff'), hex('#000a1c'), 1, -2);
    for (let x = 8; x < 24; x++) set(px, x, 19, hex('#1973b8'));
    return px;
  },
  // Scotiabank: rojo con la "S" gruesa en blanco.
  scotiabank() {
    const px = canvas();
    tile(px, hex('#ec111a'), hex('#4a0004'));
    const s = [
      '..######..',
      '.########.',
      '###....###',
      '###.......',
      '.#######..',
      '..#######.',
      '.......###',
      '###....###',
      '.########.',
      '..######..',
    ];
    centered(px, s, hex('#ffffff'), hex('#8a000a'), 1, 0);
    // detalle: el punto del globo de la marca
    set(px, 15, 10, hex('#ec111a'));
    return px;
  },
  // Prex: violeta, "prex" en blanco.
  prex() {
    const px = canvas();
    tile(px, hex('#5b2be0'), hex('#1a0650'));
    centered(px, word('prex'), hex('#ffffff'), hex('#1a0650'), 1, 0);
    return px;
  },
  // BROU: azul, "BROU" en blanco y un sol amarillo.
  brou() {
    const px = canvas();
    tile(px, hex('#00428f'), hex('#001536'));
    centered(px, word('BROU'), hex('#ffffff'), hex('#001536'), 1, 3);
    const sun = ['.#.#.', '#####', '.###.', '#####', '.#.#.'];
    centered(px, sun, hex('#ffcd00'), null, 1, -5);
    return px;
  },
};

const out = path.join('assets', 'banks');
fs.mkdirSync(out, { recursive: true });
for (const [id, draw] of Object.entries(BANKS)) {
  const px = draw();
  const buf = Buffer.alloc(N * N * 4);
  px.forEach((c, i) => { if (c) c.forEach((v, k) => { buf[i * 4 + k] = v; }); });
  fs.writeFileSync(path.join(out, `${id}.png`), encode(N, N, buf));
  console.log('ok', id);
}
