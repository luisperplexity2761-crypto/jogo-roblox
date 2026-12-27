"""GFX camera: angle + lens, distance solved from the POSED character's real extent.

  camera.setup(yaw=20, pitch=8, lens=70, aspect="portrait", margin=1.15, roll=0)

yaw: 0 = straight in front of the character, + = orbit toward the character's RIGHT (+X).
pitch: + = camera above, looking down. roll: dutch tilt in degrees.
aspect: "portrait" (4:5), "square", "landscape" (16:9) or [w, h].
Framing projects every evaluated vertex of the avatar (accessories included) into the
camera, so a raised arm or a tall hat can never fall outside the frame, then
centres the silhouette with lens shift. No magic fit multipliers.
"""
import bpy, math, os, sys
from mathutils import Vector, Euler, Matrix
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from gfx_common import GFX_COLL

ASPECTS = {"portrait": (4, 5), "square": (1, 1), "landscape": (16, 9)}


def _points(only=None):
    dg = bpy.context.evaluated_depsgraph_get()
    pts = []
    for o in bpy.context.scene.objects:
        if o.type != "MESH" or o.hide_render or not ("gfx_part" in o or "gfx_accessory" in o):
            continue
        if only and o.get("gfx_part") != only:
            continue
        ev = o.evaluated_get(dg)
        me = ev.to_mesh()
        mw = ev.matrix_world
        pts.extend(mw @ v.co for v in me.vertices)
        ev.to_mesh_clear()
    return pts


def setup(yaw=0.0, pitch=8.0, lens=70.0, aspect="portrait", margin=1.15, roll=0.0, res_long=1024,
          focus="bbox", dof=None):
    """focus: 'bbox' (silhouette centre), 'head' or 'chest' - the point the camera aims at (framing
    still fits the whole silhouette via lens shift). dof: {"fstop": 2.8, "focus": "head"} or None."""
    sc = bpy.context.scene
    cam = bpy.data.objects.get("GFX_Camera")
    if cam is None:
        cam = bpy.data.objects.new("GFX_Camera", bpy.data.cameras.new("GFX_Camera"))
        c = bpy.data.collections.get(GFX_COLL)
        (c or sc.collection).objects.link(cam)
    sc.camera = cam
    w, h = ASPECTS.get(aspect, aspect) if not isinstance(aspect, (list, tuple)) else aspect
    if w >= h:
        sc.render.resolution_x, sc.render.resolution_y = res_long, round(res_long * h / w)
    else:
        sc.render.resolution_x, sc.render.resolution_y = round(res_long * w / h), res_long
    sc.render.resolution_percentage = 100
    cd = cam.data
    cd.lens, cd.sensor_fit = lens, "AUTO"
    cd.shift_x = cd.shift_y = 0.0
    cd.clip_start, cd.clip_end = 0.1, 500

    pts = _points()
    if not pts:
        raise RuntimeError("no GFX avatar meshes found (run build_scene first)")
    mn = Vector(map(min, *pts)); mx = Vector(map(max, *pts))
    centre = (mn + mx) / 2
    if focus in ("head", "chest"):
        hp = _points("Head" if focus == "head" else "Torso")
        if hp:
            centre = (Vector(map(min, *hp)) + Vector(map(max, *hp))) / 2
    # orientation: camera looks along -Z of its own frame
    yr, pr = math.radians(yaw), math.radians(pitch)
    fwd = -Vector((math.sin(yr) * math.cos(pr), math.cos(yr) * math.cos(pr), math.sin(pr)))  # cam -> target
    rot = fwd.to_track_quat("-Z", "Y").to_matrix().to_4x4() @ Matrix.Rotation(math.radians(roll), 4, "Z")
    R = rot.to_3x3()
    Rt = R.transposed()
    # half-FOV tangents
    sw = cd.sensor_width
    tan_long = (sw / 2) / lens
    rx, ry = sc.render.resolution_x, sc.render.resolution_y
    tx, ty = (tan_long, tan_long * ry / rx) if rx >= ry else (tan_long * rx / ry, tan_long)
    loc = [Rt @ (p - centre) for p in pts]  # camera-frame coords relative to centre (x right, y up, z toward camera)
    d = max(max(p.z + abs(p.x) * margin / tx, p.z + abs(p.y) * margin / ty) for p in loc)
    shift = Vector((0, 0))
    for _ in range(4):
        xs = [p.x / (d - p.z) for p in loc]
        ys = [p.y / (d - p.z) for p in loc]
        cx, cy = (max(xs) + min(xs)) / 2, (max(ys) + min(ys)) / 2
        spanx, spany = (max(xs) - min(xs)) / 2, (max(ys) - min(ys)) / 2
        s = max(spanx * margin / tx, spany * margin / ty)
        shift = Vector((cx, cy))
        d = d * s if abs(s - 1) > 1e-4 else d
    cam.matrix_world = Matrix.Translation(centre) @ rot @ Matrix.Translation((0, 0, d))
    # lens shift is in units of the longer sensor side; ndc tangent -> shift
    cd.shift_x = shift.x / (2 * tan_long)
    cd.shift_y = shift.y / (2 * tan_long)
    _dof(cam, dof)
    sc["gfx_camera"] = repr(dict(yaw=yaw, pitch=pitch, lens=lens, aspect=aspect, margin=margin, roll=roll,
                                 focus=focus, dof=dof))
    sc["gfx_margin"] = margin
    return {"distance": round(d, 3), "centre": [round(x, 3) for x in centre],
            "shift": [round(cd.shift_x, 4), round(cd.shift_y, 4)],
            "resolution": [rx, ry], "bounds": [list(mn), list(mx)]}


def _dof(cam, dof):
    cd = cam.data
    cd.dof.use_dof = bool(dof)
    if not dof:
        return
    cd.dof.aperture_fstop = float(dof.get("fstop", 2.8))
    pts = _points({"head": "Head", "chest": "Torso"}.get(dof.get("focus", "head"), "Head")) or _points()
    c = (Vector(map(min, *pts)) + Vector(map(max, *pts))) / 2
    cd.dof.focus_object = None
    cd.dof.focus_distance = (cam.matrix_world.translation - c).length


def project(cam, pts):
    """Camera-frame tangents (x/-z, y/-z) of world points: what the lens sees, independent of lens."""
    inv = cam.matrix_world.inverted()
    out = []
    for p in pts:
        q = inv @ p
        if q.z < -1e-6:
            out.append((q.x / -q.z, q.y / -q.z))
    return out


def refit(margin=None, cam=None, pts=None):
    """Re-frame WITHOUT moving the camera: solve focal length + lens shift only. Perspective
    depends only on the camera position, so every ray-based cheat (cheat.slide/toward/reattach)
    stays exact. Use after cheats instead of setup()."""
    sc = bpy.context.scene
    cam = cam or sc.camera
    margin = margin or sc.get("gfx_margin", 1.15)
    t = project(cam, pts if pts is not None else _points())
    if not t:
        raise RuntimeError("nothing in front of the camera")
    xs, ys = [p[0] for p in t], [p[1] for p in t]
    cx, cy = (max(xs) + min(xs)) / 2, (max(ys) + min(ys)) / 2
    sx, sy = (max(xs) - min(xs)) / 2, (max(ys) - min(ys)) / 2
    rx, ry = sc.render.resolution_x, sc.render.resolution_y
    ax, ay = (1.0, ry / rx) if rx >= ry else (rx / ry, 1.0)
    tan_long = max(sx * margin / ax, sy * margin / ay)
    cd = cam.data
    cd.sensor_fit = "AUTO"
    cd.lens = (cd.sensor_width / 2) / tan_long
    cd.shift_x, cd.shift_y = cx / (2 * tan_long), cy / (2 * tan_long)
    return {"lens": round(cd.lens, 2), "shift": [round(cd.shift_x, 4), round(cd.shift_y, 4)],
            "camera_location": [round(x, 4) for x in cam.matrix_world.translation]}
