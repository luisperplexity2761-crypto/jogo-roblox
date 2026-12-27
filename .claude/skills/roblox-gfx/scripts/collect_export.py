"""Gather a Studio OBJ export into gfx/<username>/export/, wherever the user saved it.

  python3 collect_export.py <username> <path/to/saved.obj>

The user names the file and picks the folder in Studio's save sheet, so the OBJ can be
anywhere and called anything. Studio writes, next to it, the .mtl (named on the OBJ's
`mtllib` line) and texture PNGs with GENERIC names (e.g. Handle1_diff.png) that the
next export into the same folder overwrites - so they are found by reading the .mtl,
never by globbing, and moved right away. The OBJ is renamed gfx_<username>.obj and its
mtllib line updated. If the user saved straight into the export folder, nothing moves.
"""
import os, shutil, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from gfx_common import user_dir


def _mtllib(obj):
    with open(obj, errors="ignore") as f:
        for _ in range(50):
            line = f.readline()
            if line.startswith("mtllib "):
                return line.split(None, 1)[1].strip()
    return None


def collect(username, obj_path):
    obj_path = os.path.abspath(os.path.expanduser(obj_path))
    if not os.path.exists(obj_path):
        raise SystemExit(f"not found: {obj_path}")
    src = os.path.dirname(obj_path)
    dst = os.path.join(user_dir(username), "export")
    base = f"gfx_{username}"
    mtl_name = _mtllib(obj_path) or os.path.splitext(os.path.basename(obj_path))[0] + ".mtl"
    mtl_path = os.path.join(src, mtl_name)
    maps = []
    if os.path.exists(mtl_path):
        for line in open(mtl_path, errors="ignore"):
            parts = line.split()
            if parts and parts[0].startswith("map_") and parts[-1] not in maps:
                maps.append(parts[-1])
    else:
        print("WARNING no .mtl next to the OBJ:", mtl_path)

    moved, missing = [], []

    def move(a, b):
        if os.path.abspath(a) == os.path.abspath(b):
            return
        shutil.move(a, b)
        moved.append(os.path.basename(b))

    for m in maps:
        p = os.path.join(src, m)
        if os.path.exists(p):
            move(p, os.path.join(dst, m))
        elif not os.path.exists(os.path.join(dst, m)):
            missing.append(m)
    if os.path.exists(mtl_path):
        move(mtl_path, os.path.join(dst, base + ".mtl"))
    out_obj = os.path.join(dst, base + ".obj")
    move(obj_path, out_obj)
    # point the OBJ at the renamed .mtl
    lines = open(out_obj, errors="ignore").read().splitlines(True)
    for i, line in enumerate(lines[:50]):
        if line.startswith("mtllib "):
            lines[i] = f"mtllib {base}.mtl\n"
            break
    open(out_obj, "w").writelines(lines)
    print("COLLECTED", out_obj, "moved:", moved, "missing:", missing)
    return {"obj": out_obj, "moved": moved, "missing_textures": missing}


if __name__ == "__main__":
    a = sys.argv[1:]
    if len(a) < 2:
        raise SystemExit(__doc__)
    collect(a[0], a[1])
