"""Cheat to camera: move and rotate rigid avatar parts so they read best from the ONE render camera.

  cheat.apply([{"op": "slide", "part": "right_arm", "k": 0.85}, ...])   # keyed at POSE_FRAME
  cheat.audit()                                                        # measured flags + suggested ops

Preserve avatar dimensions. Intentional joint gaps are allowed. Apply after camera setup.
Only independent props may be scaled.

Ops (degrees, studs):
  slide         k | depth   translate along camera ray (size compensation for props only)
  toward        studs       along the camera ray, no size compensation: same spot, bigger
  screen_move   x, y        in the picture plane through the joint (camera right / up)
  screen_rotate deg         about the view axis through the joint (+ = counter-clockwise)
  unforeshorten amount      rotate a limb toward the picture plane (0..1 of the way)
  face_camera   deg         turn a box about its long axis so a face reads, not an edge
  scale         s           independent prop scale only
  reattach      -           put the joint back on its socket's camera ray at its current depth
"""
import bpy, json, math, os, sys
from mathutils import Vector, Matrix, Quaternion
from mathutils.bvhtree import BVHTree
from bpy_extras.object_utils import world_to_camera_view
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from gfx_common import CTRL, DEFORM, POSE_FRAME

# part -> (move bone, scale bone, mesh object, deform bone of the part)
PARTS = {
    "right_arm": ("RightArm_FK", "RightArm_Positioner", "GFX_Right Arm", "Right Arm"),
    "left_arm":  ("LeftArm_FK", "LeftArm_Positioner", "GFX_Left Arm", "Left Arm"),
    "right_leg": ("RightLeg_FK", "RightLeg_Positioner", "GFX_Right Leg", "Right Leg"),
    "left_leg":  ("LeftLeg_FK", "LeftLeg_Positioner", "GFX_Left Leg", "Left Leg"),
    "head":      ("Head", "Head", "GFX_Head", "Head"),
    "torso":     ("LowerTorso-FK", "PrimaryTorso_Positioner", "GFX_Torso", "Torso"),
}
LIMBS = ["right_arm", "left_arm", "right_leg", "left_leg"]


def _arm():
    return bpy.data.objects[CTRL]


def _upd():
    bpy.context.view_layer.update()


def _cam():
    return bpy.context.scene.camera


def _C():
    return _cam().matrix_world.translation.copy()


def _pts(obj):
    dg = bpy.context.evaluated_depsgraph_get()
    ev = obj.evaluated_get(dg)
    me = ev.to_mesh()
    p = [ev.matrix_world @ v.co for v in me.vertices]
    ev.to_mesh_clear()
    return p


def _prop(part):
    return bpy.data.objects[part.split(":", 1)[1]] if part.startswith("prop:") else None


def pivot(part):
    """World position of the part's joint (shoulder / hip / neck / waist), or a prop's centre."""
    o = _prop(part)
    if o:
        p = _pts(o)
        return (Vector(map(min, *p)) + Vector(map(max, *p))) / 2
    arm = _arm()
    pb = arm.pose.bones[PARTS[part][1]]
    return (arm.matrix_world @ pb.matrix).translation.copy()


def far_end(part):
    """Mean of the part's vertices farthest from its joint (the hand / foot / top of head)."""
    o = _prop(part) or bpy.data.objects[PARTS[part][2]]
    P = pivot(part)
    d = sorted(_pts(o), key=lambda q: (q - P).length)
    k = max(4, len(d) // 8)
    return sum(d[-k:], Vector()) / k


def _world_xform(part, T):
    """Apply world-space matrix T to a part (to its FK bone, or to a prop object)."""
    o = _prop(part)
    if o:
        K = o.matrix_world @ o.matrix_basis.inverted()        # whatever the constraints add
        o.matrix_basis = K.inverted() @ T @ o.matrix_world
    else:
        arm = _arm()
        pb = arm.pose.bones[PARTS[part][0]]
        pb.matrix = arm.matrix_world.inverted() @ T @ (arm.matrix_world @ pb.matrix)
    _upd()


def _scale(part, s):
    o = _prop(part)
    if o and "gfx_part" not in o and "gfx_accessory" not in o:
        P = pivot(part)
        _world_xform(part, Matrix.Translation(P) @ Matrix.Scale(s, 4) @ Matrix.Translation(-P))
        return
    raise ValueError("Avatar proportions are fixed. Move or rotate the part instead.")


def _rot_about(part, P, axis, ang):
    _world_xform(part, Matrix.Translation(P) @ Matrix.Rotation(ang, 4, axis.normalized()) @ Matrix.Translation(-P))


# ---------------------------------------------------------------- sockets (where a joint belongs)

def _rest():
    """Each part's joint and its parent's deform matrix in the rig's rest key (frame 0), cached."""
    sc = bpy.context.scene
    if "gfx_rest_sockets" in sc:
        return json.loads(sc["gfx_rest_sockets"])
    cur, arm, dfm = sc.frame_current, _arm(), bpy.data.objects[DEFORM]
    sc.frame_set(0)
    out = {"torso_m": [list(r) for r in (dfm.matrix_world @ dfm.pose.bones["Torso"].matrix)],
           "head_m": [list(r) for r in (dfm.matrix_world @ dfm.pose.bones["Head"].matrix)]}
    for part, (_, sb, _, _) in PARTS.items():
        if part != "torso":
            out[part] = list((arm.matrix_world @ arm.pose.bones[sb].matrix).translation)
    sc["gfx_rest_sockets"] = json.dumps(out)
    sc.frame_set(cur)
    return out


def socket(part):
    """Where this part's joint sits on the torso NOW (rest joint carried by the torso)."""
    r = _rest()
    dfm = bpy.data.objects[DEFORM]
    now = dfm.matrix_world @ dfm.pose.bones["Torso"].matrix
    return now @ Matrix(r["torso_m"]).inverted() @ Vector(r[part])


# ---------------------------------------------------------------- ops

def slide(part, k=None, depth=None):
    C, P = _C(), pivot(part)
    if k is None:
        dist = (P - C).length
        k = (dist + float(depth or 0)) / dist
    k = float(k)
    _world_xform(part, Matrix.Translation((k - 1) * (P - C)))
    if _prop(part) is not None:
        _scale(part, k)
    return {"k": round(k, 4)}


def toward(part, studs):
    C, P = _C(), pivot(part)
    _world_xform(part, Matrix.Translation((C - P).normalized() * float(studs)))


def screen_move(part, x=0.0, y=0.0):
    R = _cam().matrix_world.to_3x3()
    _world_xform(part, Matrix.Translation(R.col[0] * float(x) + R.col[1] * float(y)))


def screen_rotate(part, deg):
    P = pivot(part)
    _rot_about(part, P, _C() - P, math.radians(float(deg)))


def unforeshorten(part, amount=0.5):
    P = pivot(part)
    d = (far_end(part) - P).normalized()
    v = (P - _C()).normalized()
    dv = d.dot(v)
    axis = d.cross(v)
    if axis.length < 1e-6:                          # aimed dead along the ray: tip it upward
        axis = d.cross(_cam().matrix_world.to_3x3().col[1])
    phi = math.asin(min(1.0, abs(dv)))
    _rot_about(part, P, axis, -math.copysign(1, dv) * float(amount) * phi)
    return {"was_deg_off_plane": round(math.degrees(phi), 1)}


def face_camera(part, deg=15):
    P = pivot(part)
    d = (far_end(part) - P).normalized()
    arm = _arm()
    m = (arm.matrix_world @ arm.pose.bones[PARTS[part][1]].matrix).to_3x3()
    to_cam = (_C() - P)
    to_cam = (to_cam - d * to_cam.dot(d)).normalized()
    best = None
    for ax in (m.col[0], m.col[2], -m.col[0], -m.col[2]):
        n = (ax - d * ax.dot(d)).normalized()
        ang = math.atan2(n.cross(to_cam).dot(d), n.dot(to_cam))
        if best is None or abs(ang) < abs(best):
            best = ang
    lim = math.radians(float(deg))
    _rot_about(part, P, d, max(-lim, min(lim, best)))
    return {"turned_deg": round(math.degrees(max(-lim, min(lim, best))), 1)}


def scale(part, s):
    _scale(part, float(s))


def reattach(part):
    C, P, S = _C(), pivot(part), socket(part)
    target = C + (S - C).normalized() * (P - C).length
    _world_xform(part, Matrix.Translation(target - P))


OPS = {"slide": slide, "toward": toward, "screen_move": screen_move, "screen_rotate": screen_rotate,
       "unforeshorten": unforeshorten, "face_camera": face_camera, "scale": scale, "reattach": reattach}


def apply(cheats, frame=POSE_FRAME):
    """Run cheat ops in order (needs the camera set) and key the result. Stored as intent in
    scene['gfx_cheats']: re-applying a pose resets them, re-running cheats rebuilds them."""
    sc = bpy.context.scene
    if sc.camera is None:
        raise RuntimeError("set the camera (camera.setup) before cheating to it")
    sc.frame_set(frame)
    _rest()
    done = []
    for c in cheats or []:
        c = dict(c)
        op, part = c.pop("op"), c.pop("part")
        r = OPS[op](part, **c)
        done.append({"op": op, "part": part, **c, **(r or {})})
    import pose as gfx_pose
    gfx_pose.lock_live_pose(frame)
    for o in bpy.data.objects:
        if o.get("gfx_prop"):
            for path in ("location", "rotation_euler", "scale"):
                o.keyframe_insert(path, frame=frame)
    sc["gfx_cheats"] = json.dumps(cheats or [])
    sc["gfx_cheats_applied"] = True
    return done


# ---------------------------------------------------------------- audit

def _px(p):
    sc = bpy.context.scene
    q = world_to_camera_view(sc, sc.camera, p)
    return Vector((q.x * sc.render.resolution_x, (1 - q.y) * sc.render.resolution_y)), q.z


def _hull(pts):
    pts = sorted(set((round(p[0], 2), round(p[1], 2)) for p in pts))
    if len(pts) < 3:
        return pts
    def cross(o, a, b):
        return (a[0] - o[0]) * (b[1] - o[1]) - (a[1] - o[1]) * (b[0] - o[0])
    lo, hi = [], []
    for p in pts:
        while len(lo) >= 2 and cross(lo[-2], lo[-1], p) <= 0:
            lo.pop()
        lo.append(p)
    for p in reversed(pts):
        while len(hi) >= 2 and cross(hi[-2], hi[-1], p) <= 0:
            hi.pop()
        hi.append(p)
    return lo[:-1] + hi[:-1]


def _inside(h, p):
    if len(h) < 3:
        return False
    for i in range(len(h)):
        a, b = h[i], h[(i + 1) % len(h)]
        if (b[0] - a[0]) * (p[1] - a[1]) - (b[1] - a[1]) * (p[0] - a[0]) < 0:
            return False
    return True


def _seg_dist(p, a, b):
    ab = (b[0] - a[0], b[1] - a[1])
    L = ab[0] ** 2 + ab[1] ** 2 or 1e-9
    t = max(0, min(1, ((p[0] - a[0]) * ab[0] + (p[1] - a[1]) * ab[1]) / L))
    return math.hypot(p[0] - a[0] - t * ab[0], p[1] - a[1] - t * ab[1])


def _hull_gap(h1, h2):
    """0 if the hulls overlap, else the smallest px distance between them."""
    if any(_inside(h2, p) for p in h1) or any(_inside(h1, p) for p in h2):
        return 0.0
    d = 1e9
    for A, B in ((h1, h2), (h2, h1)):
        for p in A:
            for i in range(len(B)):
                d = min(d, _seg_dist(p, B[i], B[(i + 1) % len(B)]))
    return d


def _visible(p, objs, tol=0.06):
    """Is world point p the first thing the camera ray hits (within tol), among render objects?"""
    sc, C = bpy.context.scene, _C()
    d = p - C
    hit, loc, _, _, ob, _ = sc.ray_cast(bpy.context.evaluated_depsgraph_get(), C, d.normalized(), distance=d.length + tol)
    return bool(hit) and (loc - p).length < tol, (ob.name if hit and ob else None)


def audit(gap_px=3.0, stub=0.55):
    sc = bpy.context.scene
    cam = sc.camera
    rx = max(sc.render.resolution_x, sc.render.resolution_y)
    f_px = cam.data.lens / cam.data.sensor_width * rx
    flags, info = [], {}
    proj = {}
    for part, (_, _, mesh, _) in PARTS.items():
        o = bpy.data.objects.get(mesh)
        if o:
            pts = _pts(o)[::max(1, len(_pts(o)) // 400)]
            proj[part] = _hull([_px(p)[0] for p in pts])
    # foreshortening + joint gaps
    for part in LIMBS + ["head"]:
        P, E = pivot(part), far_end(part)
        (p2, zp), (e2, ze) = _px(P), _px(E)
        if part in LIMBS:
            ratio = (e2 - p2).length / ((E - P).length * f_px / max(1e-6, (zp + ze) / 2))
            info[part] = {"screen_ratio": round(ratio, 2), "screen_angle": round(math.degrees(math.atan2(-(e2 - p2).y, (e2 - p2).x)), 1),
                          "screen_len": round((e2 - p2).length, 1)}
            if ratio < stub:
                flags.append({"flag": "foreshortening", "part": part, "value": round(ratio, 2),
                              "suggest": [{"op": "unforeshorten", "part": part, "amount": 0.5}]})
        S = socket(part)
        s2, _ = _px(S)
        g = (s2 - p2).length
        if g > gap_px:
            vis, _ = _visible((P + S) / 2, None)
            if vis or g > 4 * gap_px:
                flags.append({"flag": "joint_gap", "part": part, "value": round(g, 1),
                              "suggest": [{"op": "reattach", "part": part}]})
    # merged limb (lost inside the torso silhouette)
    th = proj.get("torso", [])
    for part in LIMBS:
        h = proj.get(part, [])
        if h and th:
            share = sum(_inside(th, p) for p in h) / len(h)
            info.setdefault(part, {})["inside_torso"] = round(share, 2)
            if share > 0.7:
                flags.append({"flag": "merged_limb", "part": part, "value": round(share, 2),
                              "suggest": [{"op": "screen_move", "part": part, "x": 0.3 if "right" in part else -0.3, "y": 0}]})
    # tangents (kissing edges)
    names = list(proj)
    for i in range(len(names)):
        for j in range(i + 1, len(names)):
            g = _hull_gap(proj[names[i]], proj[names[j]])
            if 0 < g < 4:
                flags.append({"flag": "tangent", "parts": [names[i], names[j]], "value": round(g, 1),
                              "suggest": [{"op": "screen_move", "part": names[i] if names[i] != "torso" else names[j], "x": 0.15, "y": 0}]})
    # twinning
    for a, b in (("right_arm", "left_arm"), ("right_leg", "left_leg")):
        A, B = info.get(a, {}), info.get(b, {})
        if "screen_angle" in A and "screen_angle" in B:
            da = abs(((A["screen_angle"] - (180 - B["screen_angle"])) + 180) % 360 - 180)
            dl = abs(A["screen_len"] - B["screen_len"]) / max(A["screen_len"], B["screen_len"], 1e-6)
            if da < 8 and dl < 0.1:
                flags.append({"flag": "twinning", "parts": [a, b], "value": round(da, 1),
                              "suggest": [{"op": "screen_rotate", "part": b, "deg": 12}]})
    # face visibility
    r = _rest()
    hd = bpy.data.objects[DEFORM]
    hm_now = hd.matrix_world @ hd.pose.bones["Head"].matrix
    M = hm_now @ Matrix(r["head_m"]).inverted()   # cached rest: never frame_set here (live edits)
    vis = tot = 0
    for x in (-0.3, -0.1, 0.1, 0.3):
        for z in (4.2, 4.4, 4.6):
            p = M @ Vector((x, 0.6, z))
            n = (M.to_3x3() @ Vector((0, 1, 0))).normalized()
            tot += 1
            if n.dot((_C() - p).normalized()) > 0.05 and _visible(p, None, tol=0.12)[0]:
                vis += 1
    info["face_visible"] = round(vis / tot, 2)
    if vis / tot < 0.6:
        flags.append({"flag": "face", "value": round(vis / tot, 2),
                      "suggest": [{"op": "screen_rotate", "part": "head", "deg": 0}, "turn head/root toward camera"]})
    # visible clipping between body parts (away from the joints)
    flags += _visible_clips()
    # props
    head_h = _span_y(proj.get("head", []))
    for o in bpy.data.objects:
        if o.get("gfx_prop") and not o.hide_render:
            ph = _span_y(_hull([_px(p)[0] for p in _pts(o)[::5]]))
            ratio = ph / max(head_h, 1e-6)
            info["prop:" + o.name] = {"vs_head": round(ratio, 2)}
            if ratio < 0.6:
                flags.append({"flag": "prop_size", "part": "prop:" + o.name, "value": round(ratio, 2),
                              "suggest": [{"op": "scale", "part": "prop:" + o.name, "s": round(0.8 / max(ratio, 0.1), 2)}]})
    return {"ok": not flags, "flags": flags, "measures": info}


def _span_y(h):
    return (max(p[1] for p in h) - min(p[1] for p in h)) if h else 0.0


def _visible_clips(max_pts=6):
    out = []
    dg = bpy.context.evaluated_depsgraph_get()
    trees = {}
    for part, (_, _, mesh, _) in PARTS.items():
        o = bpy.data.objects.get(mesh)
        if o:
            ev = o.evaluated_get(dg)
            trees[part] = (BVHTree.FromObject(ev, dg), ev)
    names = list(trees)
    for i in range(len(names)):
        for j in range(i + 1, len(names)):
            a, b = names[i], names[j]
            pairs = trees[a][0].overlap(trees[b][0])
            if not pairs:
                continue
            ev = trees[a][1]
            me = ev.to_mesh()
            pts = [ev.matrix_world @ me.polygons[fi].center for fi, _ in pairs[:200]]
            ev.to_mesh_clear()
            joint = [socket(p) for p in (a, b) if p != "torso"]
            pts = [p for p in pts if all((p - s).length > 0.7 for s in joint)]
            seen = sum(_visible(p, None, tol=0.08)[0] for p in pts[:40])
            if seen >= max_pts:
                out.append({"flag": "visible_clip", "parts": [a, b], "value": seen,
                            "suggest": [{"op": "slide", "part": b if b != "torso" else a, "depth": 0.3}]})
    return out
