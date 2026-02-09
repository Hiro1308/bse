import json
import os
from pathlib import Path

ASSETS_DIR = Path("assets")
AVATAR_DIR = ASSETS_DIR / "avatar"
OUT_FILE = ASSETS_DIR / "avatar_manifest.json"

# extensiones válidas (ajustá si tenés más)
VALID_EXTS = {".png", ".webp", ".jpg", ".jpeg"}

# carpetas a ignorar en el árbol
IGNORE_DIRS = {".git", ".dart_tool", "build", "__MACOSX"}
IGNORE_FILES = {"Thumbs.db", ".DS_Store"}

def is_ignored_dir(p: Path) -> bool:
    return p.name in IGNORE_DIRS or p.name.startswith(".")

def is_ignored_file(p: Path) -> bool:
    return p.name in IGNORE_FILES or p.name.startswith(".")

def build_manifest_items(root_dir: Path):
    items = []

    for dirpath, dirnames, filenames in os.walk(root_dir):
        dirpath = Path(dirpath)

        # filtra dirs ignorados
        dirnames[:] = [d for d in dirnames if not is_ignored_dir(Path(d))]

        for fname in filenames:
            fpath = dirpath / fname
            if is_ignored_file(fpath):
                continue

            if fpath.suffix.lower() not in VALID_EXTS:
                continue

            # path relativo desde assets/
            rel_from_assets = fpath.relative_to(ASSETS_DIR).as_posix()
            full_path = f"{ASSETS_DIR.as_posix()}/{rel_from_assets}"  # "assets/..."

            # parts: segmentos de carpeta desde "avatar/" hasta el archivo
            rel_from_avatar = fpath.relative_to(AVATAR_DIR)
            parts = list(rel_from_avatar.parts[:-1])  # sin filename

            # si aún existe "adult" en el path, lo descartamos de parts
            parts = [p for p in parts if p != "adult"]

            items.append({
                "path": full_path,
                "parts": parts,
                "file": fpath.name
            })

    # orden estable: por path
    items.sort(key=lambda x: x["path"])
    return items

def main():
    if not AVATAR_DIR.exists():
        raise SystemExit(f"No existe la carpeta: {AVATAR_DIR}")

    manifest = {"items": build_manifest_items(AVATAR_DIR)}

    OUT_FILE.parent.mkdir(parents=True, exist_ok=True)
    OUT_FILE.write_text(json.dumps(manifest, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")

    print(f"✅ Manifest generado: {OUT_FILE} ({len(manifest['items'])} items)")

if __name__ == "__main__":
    main()
