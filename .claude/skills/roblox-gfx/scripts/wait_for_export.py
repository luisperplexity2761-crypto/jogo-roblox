"""Wait for the user to finish Studio's Export Selection dialog, then print the OBJ path.

  python3 wait_for_export.py [--timeout 900] [--dir PATH ...]

Start this BEFORE triggering the export (run it in the background), so its start time
predates the save. The USER types the file name and picks the folder in Studio's
save sheet - nothing here touches the dialog. It polls for any .obj written after it
started, in the usual places (Documents, Desktop, Downloads, the GFX output root,
each searched a few folders deep) plus any --dir given, and waits until that file and
its .mtl have stopped growing. Prints `EXPORT_OBJ <path>` and exits 0, or exits 1 on
timeout (the user can then just say where they saved it).
"""
import os, sys, time
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from gfx_common import gfx_root

HOME = os.path.expanduser("~")
DEFAULT_DIRS = [os.path.join(HOME, d) for d in ("Documents", "Desktop", "Downloads")]
MAX_DEPTH = 4
SKIP = {"Library", ".Trash", "node_modules", ".git", "Applications"}


def _walk(root, depth=MAX_DEPTH):
    try:
        with os.scandir(root) as it:
            for e in it:
                if e.name.startswith(".") or e.name in SKIP:
                    continue
                if e.is_file(follow_symlinks=False) and e.name.lower().endswith(".obj"):
                    yield e.path
                elif depth > 0 and e.is_dir(follow_symlinks=False):
                    yield from _walk(e.path, depth - 1)
    except (PermissionError, FileNotFoundError, NotADirectoryError):
        return


def _mtl_for(obj):
    """The .mtl the OBJ names in its mtllib line, else same stem."""
    try:
        with open(obj, errors="ignore") as f:
            for _ in range(50):
                line = f.readline()
                if line.startswith("mtllib "):
                    return os.path.join(os.path.dirname(obj), line.split(None, 1)[1].strip())
    except OSError:
        pass
    return os.path.splitext(obj)[0] + ".mtl"


def wait(dirs, since, timeout=900, poll=2.0):
    deadline = time.time() + timeout
    last = {}
    while time.time() < deadline:
        for d in dirs:
            for p in _walk(d):
                try:
                    st = os.stat(p)
                except OSError:
                    continue
                if st.st_mtime < since:
                    continue
                mtl = _mtl_for(p)
                sizes = (st.st_size, os.path.getsize(mtl) if os.path.exists(mtl) else -1)
                if last.get(p) == sizes and sizes[0] > 0 and sizes[1] >= 0:
                    return p          # unchanged across two polls -> Studio finished writing
                last[p] = sizes
        time.sleep(poll)
    return None


if __name__ == "__main__":
    a = sys.argv[1:]
    timeout = float(a[a.index("--timeout") + 1]) if "--timeout" in a else 900
    extra = [os.path.expanduser(a[i + 1]) for i, t in enumerate(a) if t == "--dir"]
    dirs = list(dict.fromkeys(extra + DEFAULT_DIRS + [gfx_root()]))
    since = time.time() - 1
    print("WAITING for a new .obj in:", ", ".join(dirs), flush=True)
    p = wait(dirs, since, timeout)
    if p is None:
        print("TIMEOUT: no new .obj appeared", flush=True)
        sys.exit(1)
    print("EXPORT_OBJ", p, flush=True)
