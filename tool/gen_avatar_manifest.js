// Regenera assets/avatar_manifest.json (equivalente a manifest.py, sin Python).
// Uso, desde la raíz del repo:  node tool/gen_avatar_manifest.js
// Hay que correrlo cada vez que se agregan o borran PNG en assets/avatar/.
const fs = require('fs');
const path = require('path');

const ASSETS_DIR = 'assets';
const AVATAR_DIR = path.join(ASSETS_DIR, 'avatar');
const OUT_FILE = path.join(ASSETS_DIR, 'avatar_manifest.json');
const VALID_EXTS = new Set(['.png', '.webp', '.jpg', '.jpeg']);
const IGNORE_DIRS = new Set(['.git', '.dart_tool', 'build', '__MACOSX']);
const IGNORE_FILES = new Set(['Thumbs.db', '.DS_Store']);

function walk(dir, out) {
  for (const entry of fs.readdirSync(dir, { withFileTypes: true })) {
    const full = path.join(dir, entry.name);
    if (entry.isDirectory()) {
      if (IGNORE_DIRS.has(entry.name) || entry.name.startsWith('.')) continue;
      walk(full, out);
    } else {
      if (IGNORE_FILES.has(entry.name) || entry.name.startsWith('.')) continue;
      if (!VALID_EXTS.has(path.extname(entry.name).toLowerCase())) continue;
      const relAssets = path.relative(ASSETS_DIR, full).split(path.sep).join('/');
      const relAvatar = path.relative(AVATAR_DIR, full).split(path.sep);
      const parts = relAvatar.slice(0, -1).filter((p) => p !== 'adult');
      out.push({ path: `${ASSETS_DIR}/${relAssets}`, parts, file: entry.name });
    }
  }
}

if (!fs.existsSync(AVATAR_DIR)) throw new Error(`No existe la carpeta: ${AVATAR_DIR}`);
const items = [];
walk(AVATAR_DIR, items);
items.sort((a, b) => (a.path < b.path ? -1 : a.path > b.path ? 1 : 0));
fs.writeFileSync(OUT_FILE, JSON.stringify({ items }, null, 2) + '\n', 'utf8');
console.log(`Manifest generado: ${OUT_FILE} (${items.length} items)`);
