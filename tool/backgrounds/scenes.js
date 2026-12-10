// Las 10 escenas. Cada una dibuja sobre un Canvas de W x H.
const { hash, fbm1 } = require('./canvas.js');

// ---------- helpers de escena ----------
function stars(c, yMax, density, seed, colors = ['#fff6d5', '#c9d4ff']) {
  for (let y = 0; y < yMax; y++) for (let x = 0; x < c.w; x++) {
    const h = hash(x, y, seed);
    if (h < density) c.set(x, y, colors[h < density / 3 ? 1 : 0]);
  }
}
function cloud(c, x, y, w, col, shade) {
  for (let i = 0; i < w; i += 3) {
    const r = 2 + Math.round(2 * Math.sin((i / w) * Math.PI));
    c.disc(x + i, y - r + 2, r, col);
  }
  c.hline(x - 1, x + w + 1, y + 2, shade);
}
function pine(c, x, base, h, col, dark, trunk) {
  c.rect(x - 1, base - 2, 2, 3, trunk);
  for (let k = 0; k < 3; k++) {
    const top = base - h + (k * h) / 4, bot = base - 2 - (2 - k) * (h / 5);
    const half = (h / 3.2) * (0.6 + k * 0.25);
    c.tri(x, top, x - half, bot, x + half, bot, col);
    c.hline(Math.round(x - half + 1), Math.round(x), Math.round(bot), dark);
  }
}

// ---------- 1. Castillo ----------
function castle(c) {
  const W = c.w, H = c.h;
  c.gradient(0, 84, ['#1b1035', '#2d1b52', '#5a2d6e', '#a2477a', '#e07a6a', '#f5b36b']);
  stars(c, 50, 0.012, 1);
  c.disc(100, 22, 9, '#fff1c9'); c.disc(97, 20, 8, null);
  for (let i = 0; i < 3; i++) c.disc(104 - i * 2, 19 + i * 3, 1, '#e8d7a8');
  // colinas lejanas
  c.fillBelow((x) => 78 + fbm1(x / 18, 3) * 12, '#3a2050', 100);
  c.fillBelow((x) => 88 + fbm1(x / 12, 9) * 8, '#2a1840', 110);
  // castillo
  const stone = '#4b3b63', dark = '#2e2343', light = '#6a5885', roof = '#8c2f3f', roofD = '#5c1d2b', win = '#ffd36b';
  const baseY = 96;
  c.rect(30, 62, 68, baseY - 62, stone);
  for (let x = 30; x < 98; x += 6) c.rect(x, 58, 4, 4, stone); // almenas
  c.rect(30, 62, 68, 2, light);
  // torres
  const tower = (x, w, top) => {
    c.rect(x, top, w, baseY - top, stone);
    c.rect(x, top, 2, baseY - top, light);
    c.rect(x + w - 2, top, 2, baseY - top, dark);
    c.tri(x + w / 2, top - 18, x - 3, top, x + w + 3, top, roof);
    c.tri(x + w / 2, top - 18, x + w / 2, top, x + w + 3, top, roofD);
    c.vline(Math.round(x + w / 2), top - 24, top - 18, '#2e2343');
    c.rect(Math.round(x + w / 2) + 1, top - 24, 4, 3, '#d8434b');
    for (let wy = top + 6; wy < baseY - 10; wy += 11) c.rect(x + w / 2 - 1, wy, 3, 5, win);
  };
  tower(20, 14, 44); tower(94, 14, 44); tower(56, 16, 34);
  // portón
  c.rect(58, 78, 12, 18, '#1a1226'); c.disc(64, 78, 6, '#1a1226');
  for (let x = 59; x < 70; x += 3) c.vline(x, 74, 95, '#3d2b1c');
  for (const wx of [40, 48, 80, 88]) c.rect(wx, 70, 3, 5, win);
  // ladrillos
  for (let y = 66; y < baseY; y += 5) for (let x = 30 + ((y / 5) % 2) * 3; x < 98; x += 7) c.set(x, y, dark);
  // pasto
  c.fillBelow((x) => 96 + Math.round(fbm1(x / 6, 4) * 3), (x, y) => (hash(x, y, 2) < 0.15 ? '#2f5a35' : '#244a2c'));
  c.gradient(110, H - 1, ['#244a2c', '#17331f']);
  // camino
  for (let y = 96; y < H; y++) { const half = 6 + (y - 96) * 0.9; c.hline(Math.round(64 - half), Math.round(64 + half), y, hash(0, y, 5) < 0.5 ? '#7a6248' : '#8a7052'); }
}

// ---------- 2. Atardecer en el pastizal ----------
function sunsetField(c) {
  const W = c.w, H = c.h;
  c.gradient(0, 80, ['#2b1d4a', '#6b2f5e', '#c2475a', '#f07a45', '#ffb84d', '#ffe08a']);
  // sol con franjas
  for (let y = -16; y <= 16; y++) for (let x = -16; x <= 16; x++) {
    if (x * x + y * y > 16 * 16 + 8) continue;
    const yy = 76 + y;
    if (y > 2 && ((y + 2) % 4 === 0 || (y > 8 && (y + 1) % 3 === 0))) continue;
    c.set(64 + x, yy, y < -6 ? '#fff4b0' : '#ffd36b');
  }
  cloud(c, 10, 30, 26, '#f08a7a', '#b8506a'); cloud(c, 84, 22, 30, '#f5a07a', '#c2586a'); cloud(c, 40, 50, 18, '#ffc48a', '#e07a5a');
  // horizonte
  c.fillBelow((x) => 80 + fbm1(x / 20, 7) * 4, '#5a3a3a', 84);
  // pastizal con degradé
  c.gradient(84, H - 1, ['#8a6a3a', '#6e5a2c', '#4a4424', '#2c2c18']);
  for (let y = 86; y < H; y += 1) for (let x = 0; x < W; x++) if (hash(x, y, 8) < 0.08) c.set(x, y, '#b08a48');
  // árbol solitario
  const tx = 100;
  c.rect(tx, 62, 3, 22, '#2a1a1a'); c.line(tx + 1, 70, tx - 8, 62, '#2a1a1a'); c.line(tx + 2, 68, tx + 9, 60, '#2a1a1a');
  for (let i = 0; i < 40; i++) { const a = hash(i, 1, 9) * Math.PI * 2, r = hash(i, 2, 9) * 14; c.disc(Math.round(tx + Math.cos(a) * r * 1.2), Math.round(56 + Math.sin(a) * r * 0.6), 3, '#2a1a24'); }
  // briznas en primer plano
  for (let x = 0; x < W; x += 1) {
    const hgt = 8 + Math.round(hash(x, 0, 12) * 18);
    const lean = Math.round((hash(x, 1, 12) - 0.5) * 6);
    c.line(x, H - 1, x + lean, H - 1 - hgt, hash(x, 2, 12) < 0.5 ? '#1e1a10' : '#2c2414');
  }
  // luciérnagas
  for (let i = 0; i < 10; i++) c.set(Math.round(hash(i, 3, 4) * W), 92 + Math.round(hash(i, 4, 4) * 20), '#fff4b0');
}

// ---------- 3. Taller mecánico ----------
function garage(c) {
  const W = c.w, H = c.h;
  // pared de ladrillo
  c.rect(0, 0, W, 92, '#5c6470');
  for (let y = 0; y < 92; y += 6) {
    c.hline(0, W - 1, y, '#4a515c');
    for (let x = ((y / 6) % 2) * 6; x < W; x += 12) c.vline(x, y, y + 5, '#4a515c');
  }
  for (let y = 0; y < 92; y++) for (let x = 0; x < W; x++) if (hash(x, y, 31) < 0.04) c.set(x, y, '#6c7480');
  // ventana alta
  c.rect(84, 8, 34, 18, '#2a3a4a'); c.rect(85, 9, 32, 16, '#7fb0d0'); c.vline(101, 9, 24, '#2a3a4a'); c.hline(85, 116, 16, '#2a3a4a');
  c.line(88, 22, 96, 10, '#b8dcef'); c.line(104, 22, 110, 12, '#b8dcef');
  // panel de herramientas
  c.rect(8, 14, 62, 34, '#a07a4a'); c.rect(8, 14, 62, 1, '#c09868');
  for (let y = 18; y < 46; y += 4) for (let x = 12; x < 68; x += 4) c.set(x, y, '#6e5230');
  // llave inglesa
  c.line(14, 40, 24, 22, '#c8ccd4'); c.line(15, 40, 25, 22, '#9aa0a8'); c.ring(25, 20, 3, '#c8ccd4'); c.set(26, 19, '#a07a4a'); c.set(27, 18, '#a07a4a');
  // martillo
  c.rect(33, 24, 2, 18, '#7a4a2a'); c.rect(29, 21, 10, 4, '#9aa0a8'); c.rect(29, 21, 10, 1, '#c8ccd4');
  // destornilladores
  for (const [x, col] of [[46, '#d8434b'], [51, '#e8b84a'], [56, '#4a8ad0']]) { c.rect(x, 22, 3, 8, col); c.vline(x + 1, 30, 42, '#c8ccd4'); }
  // pinza
  c.line(62, 22, 64, 40, '#9aa0a8'); c.line(66, 22, 64, 40, '#9aa0a8');
  // estante con latas
  c.rect(84, 40, 38, 2, '#6e5230'); c.rect(84, 58, 38, 2, '#6e5230');
  for (const [x, col] of [[86, '#d8434b'], [93, '#3a8a4a'], [100, '#e8b84a'], [108, '#4a8ad0'], [115, '#d8434b']]) { c.rect(x, 32, 5, 8, col); c.rect(x, 32, 5, 1, '#c8ccd4'); c.rect(x + 1, 35, 3, 2, '#f0e8d0'); }
  for (const [x, col] of [[88, '#2a2a2a'], [98, '#7a3a2a'], [110, '#3a3a5a']]) { c.rect(x, 48, 8, 10, col); c.rect(x + 2, 46, 3, 2, col); }
  // lámpara colgante y luz
  c.vline(48, 0, 54, '#2a2a2a'); c.tri(48, 54, 40, 60, 56, 60, '#3a4a3a'); c.rect(46, 60, 5, 2, '#fff4b0');
  for (let y = 62; y < H; y++) for (let x = 0; x < W; x++) { const d = Math.abs(x - 48) - (y - 62) * 0.6; if (d < 0 && c.dither(x, y, 0.18)) c.set(x, y, '#d8d0a8'); }
  // piso de cemento
  c.gradient(92, H - 1, ['#7a7a74', '#6a6a64', '#55554f']);
  c.hline(0, W - 1, 92, '#3e3e3a');
  for (let x = 0; x < W; x += 32) c.line(x, 92, x - 16, H - 1, '#5e5e58');
  // mancha de aceite
  for (let y = -3; y <= 3; y++) for (let x = -9; x <= 9; x++) if ((x * x) / 81 + (y * y) / 9 < 1 && hash(x, y, 3) < 0.85) c.set(70 + x, 112 + y, '#2e2e2c');
  // pila de neumáticos
  for (let k = 0; k < 3; k++) {
    const y = 106 - k * 10, x0 = 6, w = 28;
    // neumático visto de costado: banda redondeada con dibujo y llanta
    c.rect(x0 + 1, y, w - 2, 9, '#1c1c1c'); c.rect(x0, y + 1, w, 7, '#1c1c1c');
    for (let x = x0 + 2; x < x0 + w - 2; x += 3) c.vline(x, y + 1, y + 7, '#2c2c2c');
    c.hline(x0 + 2, x0 + w - 3, y, '#3c3c3c');
    c.rect(x0 + 9, y + 3, 10, 3, '#8a9098'); c.hline(x0 + 9, x0 + 18, y + 3, '#b8bec6');
    c.hline(x0 + 1, x0 + w - 2, y + 9, '#3e3e3a');
  }
  // gato hidráulico rojo
  c.rect(98, 104, 22, 6, '#c0392b'); c.rect(98, 104, 22, 1, '#e05a4a'); c.disc(101, 112, 2, '#1e1e1e'); c.disc(117, 112, 2, '#1e1e1e'); c.line(118, 104, 124, 92, '#9aa0a8');
  // caja de herramientas
  c.rect(40, 100, 24, 14, '#c0392b'); c.rect(40, 100, 24, 2, '#e05a4a'); c.hline(42, 61, 106, '#8a2a20'); c.rect(48, 97, 8, 3, '#2a2a2a');
}

// ---------- 4. Bosque ----------
function forest(c) {
  const W = c.w, H = c.h;
  c.gradient(0, 70, ['#a8d8c8', '#c8e8c0', '#e8f0c0']);
  const layers = [
    { base: 70, h: 30, col: '#8ab89a', dark: '#7aa88a', n: 14, seed: 1 },
    { base: 84, h: 40, col: '#5a8a6a', dark: '#4a7a5a', n: 11, seed: 2 },
    { base: 100, h: 52, col: '#2f5e44', dark: '#244e38', n: 8, seed: 3 },
  ];
  for (const L of layers) {
    c.rect(0, L.base - 4, W, H - L.base + 4, L.col);
    for (let i = 0; i < L.n; i++) {
      const x = Math.round(((i + hash(i, 0, L.seed) * 0.6) / L.n) * (W + 16) - 8);
      pine(c, x, L.base, L.h * (0.75 + hash(i, 1, L.seed) * 0.4), L.col, L.dark, L.dark);
    }
  }
  // rayos de luz
  for (let y = 0; y < H; y++) for (let x = 0; x < W; x++) {
    const band = (x - y * 0.5) % 34;
    if (band > 0 && band < 5 && c.dither(x, y, 0.12)) c.set(x, y, '#f4f0c0');
  }
  // suelo
  c.gradient(100, H - 1, ['#3e6a3a', '#2e5430', '#22422a']);
  for (let y = 100; y < H; y++) for (let x = 0; x < W; x++) if (hash(x, y, 77) < 0.05) c.set(x, y, '#5a8a4a');
  // troncos en primer plano
  for (const tx of [6, 112]) { c.rect(tx, 0, 10, 112, '#3a2a1e'); c.rect(tx, 0, 2, 112, '#5a4030'); for (let y = 4; y < 110; y += 7) c.hline(tx + 3, tx + 7, y, '#2a1e14'); }
  // hongos
  for (const [x, y] of [[40, 112], [48, 116], [84, 110]]) { c.rect(x, y, 2, 4, '#f0e8d0'); c.disc(x + 1, y, 3, '#d8434b'); c.hline(x - 2, x + 4, y + 1, '#d8434b'); c.set(x, y - 1, '#fff'); c.set(x + 2, y, '#fff'); }
  // flores
  for (let i = 0; i < 18; i++) c.set(Math.round(20 + hash(i, 5, 2) * 88), 104 + Math.round(hash(i, 6, 2) * 20), hash(i, 7, 2) < 0.5 ? '#f0e070' : '#f0a0c0');
}

// ---------- 5. Taberna ----------
function tavern(c) {
  const W = c.w, H = c.h;
  // pared de tablas
  for (let x = 0; x < W; x++) {
    const plank = Math.floor(x / 11);
    const col = hash(plank, 0, 5) < 0.5 ? '#6a4228' : '#5e3a22';
    for (let y = 0; y < 90; y++) c.set(x, y, x % 11 === 0 ? '#3a2214' : (hash(x, y, 6) < 0.05 ? '#7a5032' : col));
  }
  c.rect(0, 28, W, 4, '#3a2214'); c.rect(0, 28, W, 1, '#8a5a38');
  // chimenea de piedra con fuego
  c.rect(40, 38, 48, 52, '#7a7068');
  for (let y = 38; y < 90; y += 6) for (let x = 40 + ((y / 6) % 2) * 4; x < 88; x += 8) { c.rect(x, y, 7, 5, '#8a8078'); c.hline(x, x + 6, y, '#9a9088'); }
  c.rect(36, 34, 56, 5, '#5a3a22'); c.rect(36, 34, 56, 1, '#8a5a38');
  c.rect(50, 58, 28, 32, '#1a1010'); c.disc(64, 58, 14, '#1a1010'); c.rect(50, 58, 28, 1, '#1a1010');
  // fuego
  for (let y = 66; y < 90; y++) for (let x = 52; x < 77; x++) {
    const fx = (x - 64) / 12, h = 1 - (y - 66) / 24;
    const v = 1 - Math.abs(fx) * 1.3 - h * 0.9 + (hash(x, y, 9) - 0.5) * 0.35;
    if (v > 0.5) c.set(x, y, '#fff2a0'); else if (v > 0.25) c.set(x, y, '#ffb43a'); else if (v > 0.02) c.set(x, y, '#e0502a');
  }
  c.rect(54, 86, 20, 3, '#4a2a18');
  // resplandor del fuego en la pared
  for (let y = 30; y < H; y++) for (let x = 0; x < W; x++) { const d = Math.hypot(x - 64, y - 78); if (d > 30 && d < 56 && c.dither(x, y, 0.12 * (1 - (d - 30) / 26))) c.set(x, y, '#c08040'); }
  // escudo y espadas sobre la chimenea
  c.line(52, 14, 76, 30, '#c8ccd4'); c.line(76, 14, 52, 30, '#c8ccd4');
  c.rect(58, 12, 12, 14, '#8c2f3f'); c.tri(58, 26, 70, 26, 64, 31, '#8c2f3f'); c.rect(63, 14, 2, 14, '#e8b84a'); c.hline(60, 67, 18, '#e8b84a');
  // faroles
  for (const lx of [16, 112]) { c.vline(lx, 0, 12, '#2a1a10'); c.rect(lx - 3, 12, 7, 9, '#2a1a10'); c.rect(lx - 2, 13, 5, 7, '#ffd36b'); c.disc(lx, 16, 6, null); for (let y = 6; y < 28; y++) for (let x = lx - 10; x <= lx + 10; x++) if (Math.hypot(x - lx, y - 16) < 10 && c.dither(x, y, 0.25) && !(Math.abs(x - lx) <= 3 && y >= 12 && y <= 21)) c.set(x, y, '#a8703a'); c.rect(lx - 2, 13, 5, 7, '#ffd36b'); }
  // piso
  c.gradient(90, H - 1, ['#4a2c1a', '#3a2214', '#2a180e']);
  for (let y = 92; y < H; y += 5) c.hline(0, W - 1, y, '#2a180e');
  // barriles
  const barrel = (x, y) => { c.rect(x, y, 16, 20, '#7a4a28'); c.rect(x - 1, y + 3, 18, 14, '#7a4a28'); c.rect(x, y, 3, 20, '#9a6a3a'); for (const yy of [y + 3, y + 16]) c.hline(x - 1, x + 16, yy, '#3a3a3a'); c.disc(x + 8, y + 10, 1, '#2a180e'); };
  barrel(4, 94); barrel(20, 98); barrel(10, 76);
  // mesa con jarras
  c.rect(84, 100, 40, 4, '#8a5a32'); c.rect(84, 100, 40, 1, '#aa7a4a'); c.rect(88, 104, 3, 16, '#5a3a22'); c.rect(116, 104, 3, 16, '#5a3a22');
  for (const mx of [92, 106]) { c.rect(mx, 92, 7, 8, '#c8a060'); c.rect(mx, 92, 7, 2, '#fff4e0'); c.ring(mx + 8, 96, 2, '#c8a060'); }
}

// ---------- 6. Playa ----------
function beach(c) {
  const W = c.w, H = c.h;
  c.gradient(0, 66, ['#3a8ad8', '#5aa8e8', '#8ac8f0', '#c8e8f8']);
  c.disc(30, 22, 10, '#fff4b0'); c.disc(30, 22, 8, '#fffbe0');
  cloud(c, 70, 18, 28, '#ffffff', '#d8ecf8'); cloud(c, 96, 34, 18, '#ffffff', '#d8ecf8');
  // gaviotas
  for (const [x, y] of [[56, 30], [64, 26], [86, 46]]) { c.set(x, y, '#2a3a4a'); c.set(x + 1, y - 1, '#2a3a4a'); c.set(x + 2, y, '#2a3a4a'); c.set(x + 3, y - 1, '#2a3a4a'); c.set(x + 4, y, '#2a3a4a'); }
  // mar
  c.gradient(66, 92, ['#1a6aa8', '#2a8ac0', '#3aa8c8', '#5ac8c8']);
  for (let y = 68; y < 92; y += 3) for (let x = 0; x < W; x++) if (hash(x >> 2, y, 4) < 0.3) c.set(x, y, '#9ae0e8');
  // reflejo del sol
  for (let y = 67; y < 90; y += 2) { const w = 3 + (y - 67) / 4; c.hline(Math.round(30 - w), Math.round(30 + w), y, hash(y, 0, 1) < 0.6 ? '#fff4b0' : '#c8f0f0'); }
  // espuma y arena
  c.fillBelow((x) => 92 + Math.round(Math.sin(x / 7) * 2), '#f0f8f8', 96);
  c.fillBelow((x) => 95 + Math.round(Math.sin(x / 7) * 2), (x, y) => (hash(x, y, 6) < 0.08 ? '#d8b878' : '#ecd49a'));
  c.gradient(110, H - 1, ['#ecd49a', '#e0c488']);
  for (let y = 110; y < H; y++) for (let x = 0; x < W; x++) if (hash(x, y, 7) < 0.07) c.set(x, y, '#d0b070');
  // palmera
  let px = 104, py = H - 4;
  for (let i = 0; i < 46; i++) { const x = Math.round(px - Math.sin(i / 20) * 10), y = py - i; c.rect(x - 2, y, 5, 1, i % 4 === 0 ? '#6a4428' : '#8a5a34'); }
  const topX = Math.round(104 - Math.sin(45 / 20) * 10), topY = py - 46;
  for (const [dx, dy] of [[-22, 6], [22, 8], [-16, -10], [18, -8], [0, -16], [-26, 16], [26, 18]]) {
    for (let t = 0; t <= 1; t += 0.05) { const x = topX + dx * t, y = topY + dy * t + Math.sin(t * Math.PI) * -6 + t * t * 8; c.disc(Math.round(x), Math.round(y), 1, t < 0.5 ? '#2e8a3a' : '#3aa84a'); }
  }
  c.disc(topX - 2, topY + 3, 2, '#5a3a1a'); c.disc(topX + 2, topY + 4, 2, '#5a3a1a');
  // estrella de mar y caracol
  c.set(40, 116, '#e05a4a'); c.hline(38, 42, 117, '#e05a4a'); c.set(40, 118, '#e05a4a'); c.set(39, 119, '#e05a4a'); c.set(41, 119, '#e05a4a');
  c.disc(64, 120, 2, '#f0c0b0'); c.set(64, 120, '#c08070');
}

// ---------- 7. Montañas nevadas ----------
function snowyMountains(c) {
  const W = c.w, H = c.h;
  c.gradient(0, 80, ['#5a7ab8', '#7a9ac8', '#a8c0e0', '#d8e4f0']);
  // montañas lejanas
  c.fillBelow((x) => 50 + fbm1(x / 14, 21) * 26, (x, y, t) => (y < t + 6 + hash(x, 0, 3) * 3 ? '#f0f4fa' : '#8a9ac0'), 90);
  // montaña principal
  for (let x = 0; x < W; x++) {
    const t = 26 + Math.abs(x - 70) * 0.85 + fbm1(x / 6, 5) * 8;
    for (let y = Math.round(t); y < 116; y++) {
      const snow = y < t + 10 + hash(x, 1, 8) * 6 || (y < 60 && hash(x, y, 2) < 0.2);
      const shadeSide = x > 70 + (y - 26) * 0.2;
      c.set(x, y, snow ? (shadeSide ? '#c8d4ea' : '#ffffff') : (shadeSide ? '#4a5878' : '#6a7898'));
    }
  }
  // pinos nevados
  for (let i = 0; i < 12; i++) {
    const x = Math.round(hash(i, 0, 40) * W), base = 100 + Math.round(hash(i, 1, 40) * 14);
    pine(c, x, base, 18 + hash(i, 2, 40) * 12, '#2e5a4a', '#24483c', '#3a2a1e');
    c.hline(x - 2, x + 2, base - 14, '#ffffff');
  }
  // suelo nevado
  c.fillBelow((x) => 104 + Math.round(fbm1(x / 10, 2) * 6), (x, y) => (hash(x, y, 9) < 0.06 ? '#c8d4ea' : '#eef2fa'));
  // cabaña
  c.rect(16, 100, 22, 14, '#6a4228'); for (let y = 102; y < 114; y += 3) c.hline(16, 37, y, '#4a2c18');
  c.tri(27, 88, 12, 101, 42, 101, '#ffffff'); c.hline(13, 41, 101, '#c8d4ea');
  c.rect(24, 106, 6, 8, '#3a2214'); c.rect(32, 104, 4, 4, '#ffd36b');
  c.rect(34, 86, 3, 8, '#5a5a5a'); for (let i = 0; i < 4; i++) c.disc(36 + i * 2, 82 - i * 4, 1 + (i >> 1), '#d8dce8');
  // nieve cayendo
  for (let i = 0; i < 90; i++) c.set(Math.round(hash(i, 0, 60) * W), Math.round(hash(i, 1, 60) * H), '#ffffff');
}

// ---------- 8. Mazmorra ----------
function dungeon(c) {
  const W = c.w, H = c.h;
  c.rect(0, 0, W, H, '#2a2630');
  for (let y = 0; y < 96; y += 8) for (let x = ((y / 8) % 2) * 8 - 8; x < W; x += 16) {
    const v = hash(x, y, 12);
    c.rect(x + 1, y + 1, 14, 6, v < 0.33 ? '#4a4452' : v < 0.66 ? '#423c4a' : '#3a3442');
    c.hline(x + 1, x + 14, y + 1, '#5a5464');
  }
  // arco con puerta
  c.rect(46, 44, 36, 52, '#1a161e'); c.disc(64, 44, 18, '#1a161e');
  for (let a = 0; a <= Math.PI; a += 0.05) { const x = 64 + Math.cos(a) * 20, y = 44 - Math.sin(a) * 20; c.disc(Math.round(x), Math.round(y), 2, '#5a5464'); }
  c.rect(42, 44, 4, 52, '#5a5464'); c.rect(82, 44, 4, 52, '#5a5464');
  c.rect(50, 46, 28, 50, '#4a2e1c'); c.disc(64, 46, 14, '#4a2e1c');
  for (let x = 50; x < 78; x += 5) c.vline(x, 34, 95, '#3a2214');
  for (const y of [54, 80]) c.rect(48, y, 32, 3, '#3a3a40');
  c.disc(72, 70, 2, '#c8a040');
  // antorchas con resplandor
  for (const tx of [22, 106]) {
    for (let y = 20; y < 80; y++) for (let x = tx - 24; x <= tx + 24; x++) { const d = Math.hypot(x - tx, y - 42); if (d < 24 && c.dither(x, y, 0.35 * (1 - d / 24))) c.set(x, y, '#7a5030'); }
    c.rect(tx - 1, 44, 3, 12, '#5a3a22'); c.rect(tx - 2, 42, 5, 3, '#3a3a40');
    c.disc(tx, 38, 3, '#e0502a'); c.disc(tx, 37, 2, '#ffb43a'); c.set(tx, 36, '#fff2a0'); c.set(tx, 33, '#ffb43a');
  }
  // cadenas
  for (const cx of [10, 116]) for (let y = 0; y < 30; y += 3) { c.ring(cx, y, 1, '#6a6a74'); }
  // piso
  c.gradient(96, H - 1, ['#3a3442', '#2e2a36', '#221e28']);
  for (let y = 98; y < H; y += 7) for (let x = ((y / 7) % 2) * 10; x < W; x += 20) c.hline(x, x + 16, y, '#1a161e');
  // huesos y calavera
  c.rect(18, 114, 10, 2, '#e8e0c8'); c.disc(18, 115, 1, '#e8e0c8'); c.disc(28, 115, 1, '#e8e0c8');
  c.disc(104, 112, 4, '#e8e0c8'); c.rect(101, 114, 7, 3, '#e8e0c8'); c.set(102, 112, '#1a161e'); c.set(106, 112, '#1a161e'); c.set(103, 116, '#1a161e'); c.set(105, 116, '#1a161e');
  // charco
  for (let x = -8; x <= 8; x++) c.set(64 + x, 108 + (Math.abs(x) > 6 ? 1 : 0), '#3a4a6a');
}

// ---------- 9. Pueblo de noche ----------
function village(c) {
  const W = c.w, H = c.h;
  c.gradient(0, 80, ['#0e1430', '#1a2448', '#2a3a68', '#3a4e80']);
  stars(c, 60, 0.015, 9);
  c.disc(24, 20, 8, '#f4ecc8'); c.disc(22, 19, 2, '#d8cfa8'); c.disc(27, 23, 1, '#d8cfa8');
  c.fillBelow((x) => 70 + fbm1(x / 16, 13) * 10, '#1e2a40', 100);
  const house = (x, base, w, h, roofCol, wallCol) => {
    c.rect(x, base - h, w, h, wallCol);
    for (let y = base - h + 3; y < base; y += 4) c.hline(x, x + w - 1, y, '#3a3040');
    c.vline(x, base - h, base - 1, '#2a2230'); c.vline(x + w - 1, base - h, base - 1, '#2a2230');
    c.tri(x + w / 2, base - h - w * 0.55, x - 3, base - h + 1, x + w + 3, base - h + 1, roofCol);
    c.rect(x + 3, base - h + 4, 4, 4, '#ffd36b'); c.set(x + 5, base - h + 4, '#a8703a'); c.hline(x + 3, x + 6, base - h + 6, '#a8703a');
    if (w > 16) c.rect(x + w - 8, base - h + 4, 4, 4, '#ffd36b');
    c.rect(x + w / 2 - 2, base - 7, 5, 7, '#3a2214');
  };
  house(4, 98, 22, 20, '#6a2a3a', '#8a7a6a');
  house(30, 94, 18, 26, '#3a4a6a', '#9a8a72');
  house(78, 96, 24, 22, '#5a3a2a', '#8a7a6a');
  house(104, 100, 20, 18, '#6a2a3a', '#7a6a5a');
  // campanario
  c.rect(54, 46, 14, 52, '#6a6070'); c.tri(61, 26, 51, 47, 71, 47, '#3a4a6a'); c.rect(58, 52, 6, 8, '#ffd36b'); c.disc(61, 52, 3, '#ffd36b'); c.vline(61, 20, 26, '#c8a040'); c.hline(59, 63, 22, '#c8a040');
  // calle empedrada
  c.gradient(98, H - 1, ['#4a4458', '#3a3446', '#2a2636']);
  for (let y = 100; y < H; y += 4) for (let x = ((y / 4) % 2) * 4; x < W; x += 8) c.hline(x, x + 5, y, '#5a546a');
  // faroles con halo
  for (const lx of [26, 74, 118]) {
    for (let y = 70; y < 120; y++) for (let x = lx - 16; x <= lx + 16; x++) { const d = Math.hypot(x - lx, y - 84); if (d < 16 && c.dither(x, y, 0.3 * (1 - d / 16))) c.set(x, y, '#c8a060'); }
    c.vline(lx, 84, 112, '#1a1a22'); c.rect(lx - 2, 80, 5, 5, '#1a1a22'); c.rect(lx - 1, 81, 3, 3, '#fff2a0');
  }
  // gato en el techo
  c.rect(86, 66, 4, 3, '#0a0a12'); c.set(86, 65, '#0a0a12'); c.set(89, 65, '#0a0a12'); c.line(90, 68, 93, 64, '#0a0a12'); c.set(87, 67, '#ffd36b');
}

// ---------- 10. Cueva de cristales ----------
function crystalCave(c) {
  const W = c.w, H = c.h;
  c.gradient(0, H - 1, ['#140c24', '#1e1236', '#24163e', '#1a1030']);
  // paredes irregulares
  for (let y = 0; y < H; y++) {
    const l = 14 + fbm1(y / 10, 3) * 22, r = W - 14 - fbm1(y / 10, 4) * 22;
    for (let x = 0; x < W; x++) {
      if (x < l || x > r) c.set(x, y, hash(x, y, 5) < 0.12 ? '#4a3866' : '#33264c');
      if (Math.abs(x - l) < 1.5 || Math.abs(x - r) < 1.5) c.set(x, y, '#6a5490');
    }
  }
  // estalactitas
  for (let i = 0; i < 12; i++) { const x = Math.round(hash(i, 0, 8) * W), len = 8 + Math.round(hash(i, 1, 8) * 22); c.tri(x - 4, 0, x + 4, 0, x, len, '#2e2244'); c.vline(x - 1, 0, len - 4, '#3e3058'); }
  // cristales con brillo
  const crystal = (x, base, h, col, light, glow) => {
    for (let y = base - h - 10; y < base + 6; y++) for (let xx = x - 16; xx <= x + 16; xx++) { const d = Math.hypot(xx - x, (y - (base - h / 2)) * 0.8); if (d < 18 && c.dither(xx, y, 0.3 * (1 - d / 18))) c.set(xx, y, glow); }
    c.tri(x - 4, base, x + 4, base, x, base - h, col);
    c.tri(x, base, x + 4, base, x, base - h, light);
    c.vline(x - 1, base - h + 4, base - 2, '#ffffff');
  };
  crystal(30, 106, 38, '#3ac8e0', '#8af0ff', '#24506a');
  crystal(40, 108, 18, '#c84ae0', '#f08aff', '#4a2460');
  crystal(92, 106, 42, '#c84ae0', '#f08aff', '#4a2460');
  crystal(102, 108, 20, '#3ac8e0', '#8af0ff', '#24506a');
  c.disc(64, 104, 7, '#33264c'); c.rect(57, 104, 15, 6, '#33264c'); c.hline(58, 70, 98, '#6a5490');
  crystal(64, 100, 22, '#e8b84a', '#fff0a0', '#5a4a30');
  // lago subterráneo con reflejo
  c.gradient(108, H - 1, ['#1a3a5a', '#122a46', '#0c1e36']);
  for (let y = 110; y < H; y += 3) for (let x = 0; x < W; x++) if (hash(x >> 1, y, 3) < 0.12) c.set(x, y, '#3a6a8a');
  for (const [x, col] of [[30, '#3ac8e0'], [92, '#c84ae0']]) for (let y = 110; y < H; y += 2) if (hash(x, y, 1) < 0.8) c.hline(x - 2, x + 2, y, col);
  // destellos
  for (let i = 0; i < 26; i++) { const x = Math.round(hash(i, 0, 99) * W), y = Math.round(hash(i, 1, 99) * 100); c.set(x, y, '#ffffff'); if (i % 3 === 0) { c.set(x - 1, y, '#8af0ff'); c.set(x + 1, y, '#8af0ff'); c.set(x, y - 1, '#8af0ff'); c.set(x, y + 1, '#8af0ff'); } }
}

module.exports = [
  ['castle', 'Castillo', castle],
  ['sunset_field', 'Atardecer en el pastizal', sunsetField],
  ['garage', 'Taller mecánico', garage],
  ['forest', 'Bosque', forest],
  ['tavern', 'Taberna', tavern],
  ['beach', 'Playa', beach],
  ['snowy_mountains', 'Montañas nevadas', snowyMountains],
  ['dungeon', 'Mazmorra', dungeon],
  ['village_night', 'Pueblo de noche', village],
  ['crystal_cave', 'Cueva de cristales', crystalCave],
];
