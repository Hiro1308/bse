from __future__ import annotations
import argparse
from pathlib import Path
from collections import defaultdict

DEFAULT_ROOT = "assets"
DEFAULT_PREFIX = "assets/avatar"  # podés cambiar a "assets/avatar/body/addons/tail"
DEFAULT_DEPTH = 4                 # cuántos segmentos desde el prefijo querés listar como "nodos"


def norm_posix(p: Path) -> str:
    return p.as_posix().rstrip("/") + "/"


def within_prefix(path_str: str, prefix: str) -> bool:
    prefix = prefix.rstrip("/") + "/"
    return path_str.startswith(prefix)


def main() -> None:
    ap = argparse.ArgumentParser()
    ap.add_argument("--root", default=DEFAULT_ROOT, help="Carpeta raíz (default: assets)")
    ap.add_argument("--prefix", default=DEFAULT_PREFIX, help="Prefijo a listar (default: assets/avatar)")
    ap.add_argument("--depth", type=int, default=DEFAULT_DEPTH,
                    help="Niveles desde el prefijo a considerar (default: 4). "
                         "Ej: prefix assets/avatar/body/addons/tail y depth=3 produce tail/<type>/<variant>/")
    ap.add_argument("--include-empty", action="store_true",
                    help="Incluye carpetas aunque estén vacías (por default solo las que existen y se ven en disco)")
    args = ap.parse_args()

    root = Path(args.root).resolve()
    prefix = args.prefix.replace("\\", "/").rstrip("/")
    depth = max(1, args.depth)

    if not root.exists():
        raise SystemExit(f"No existe: {root}")

    # Construimos el conjunto de todas las carpetas reales bajo root
    all_dirs = []
    for d in root.rglob("*"):
        if d.is_dir():
            # ignorar ocultos y basura típica
            if any(part.startswith(".") for part in d.parts):
                continue
            all_dirs.append(d)

    # Normalizamos a "assets/..." (relativo al cwd)
    cwd = Path.cwd().resolve()
    rel_dirs = []
    for d in all_dirs:
        try:
            rel = d.relative_to(cwd).as_posix()
        except ValueError:
            # si corrés desde otro lugar, caemos a relativo al root
            rel = d.relative_to(root).as_posix()
            rel = f"{Path(args.root).as_posix()}/{rel}".replace("\\", "/")
        rel_dirs.append(rel.rstrip("/"))

    # Filtramos por prefijo
    rel_dirs = [p for p in rel_dirs if within_prefix(p + "/", prefix)]
    rel_dirs = sorted(set(rel_dirs))

    # Queremos listar "nodos" hasta depth desde el prefijo, y opcionalmente sus hijos inmediatos
    # Ej:
    # prefix = assets/avatar/body/addons/tail
    # depth=2 => tail/<type>/
    # depth=3 => tail/<type>/<variant>/
    # depth=4 => tail/<type>/<variant>/<maybe-bg-fg>/
    pref_parts = prefix.split("/")
    pref_len = len(pref_parts)

    # nodes: conjunto de directorios truncados al depth pedido
    nodes = set()
    for d in rel_dirs:
        parts = d.split("/")
        if len(parts) <= pref_len:
            continue
        take = min(pref_len + depth, len(parts))
        nodes.add("/".join(parts[:take]))

    nodes = sorted(nodes)

    # armamos árbol padre->hijos con esos nodes
    children = defaultdict(list)
    node_set = set(nodes)

    def parent_of(node: str) -> str | None:
        parts = node.split("/")
        if len(parts) <= pref_len:
            return None
        # el padre es el node truncado a un segmento menos, pero solo si existe en node_set
        for i in range(len(parts) - 1, pref_len, -1):
            cand = "/".join(parts[:i])
            if cand in node_set:
                return cand
        return None

    roots = []
    for n in nodes:
        p = parent_of(n)
        if p is None:
            roots.append(n)
        else:
            children[p].append(n)

    for k in list(children.keys()):
        children[k].sort()

    # imprime YAML como lista con indent
    def print_node(n: str, indent: int) -> None:
        print("  " * indent + f"- {n}/")
        for ch in children.get(n, []):
            print_node(ch, indent + 1)

    for r in roots:
        print_node(r, 0)


if __name__ == "__main__":
    main()
