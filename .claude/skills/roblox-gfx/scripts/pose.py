"""Apply a GFX pose (JSON, degrees, character-relative names) as KEYFRAMES at POSE_FRAME.

  pose.apply_pose(spec_or_path)     # writes keys, returns a report
  pose.lock_live_pose()             # bake whatever is on screen (the user's manual edits) into keys
  pose.read_pose()                  # current control values, as a raw spec

Never pose-and-render on this rig: '__PrimaryArmature' carries 'ArmatureAction' (289
F-curves, rest pose at frame 0) that Blender re-evaluates at render time and on every
frame change. Un-keyed edits vanish. So everything here is keyed at POSE_FRAME (1).

Spec (every field optional; angles in degrees, measured on the rig 2026-12-18):
{
  "root":      {"turn": 0, "lean_back": 0, "lean_left": 0, "offset": [x, y, z]},
  "torso":     {"lean_back": 0, "turn_left": 0, "lean_left": 0},     # pivots at the hips
  "chest":     {"fwd": 0, "side": 0},        # upper-torso bend in studs (0.5 ~ 18 deg); side + = toward its left
  "head":      {"look_up": 0, "turn_left": 0, "tilt_left": 0},
  "right_arm": {"forward": 0, "out": 0, "twist": 0},
  "left_arm":  {"forward": 0, "out": 0, "twist": 0},
  "right_leg": {"forward": 0, "out": 0, "twist": 0},
  "left_leg":  {"forward": 0, "out": 0, "twist": 0},
  "raw": {"BoneName": {"rot": [x, y, z], "loc": [x, y, z]}}          # bone-local, escape hatch
}
Conventions (front = +Y, character's right = +X):
  arm  forward + = raise in front; out + = raise sideways away from the body; twist = about the limb
  leg  forward + = swing the leg forward (a kick); out + = spread sideways
  torso turn_left + = chest turns toward the character's LEFT; lean_back + = leans back
  root turn + = whole character turns toward its left (the camera then sees its right side)
Arm/leg angles are about the SHOULDER/HIP joint exactly as Roblox's Motor6Ds pivot.
"""
import bpy, json, math, os, sys
from mathutils import Euler, Quaternion, Vector
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from gfx_common import CTRL, POSE_FRAME, PRESETS

# (bone, mode, {semantic: (axis, sign)})   axis 0/1/2 = bone-local X/Y/Z; loc maps carry unit scale
MAP = {
    "root":      ("MasterControl", "rot", {"lean_back": (0, 1), "turn": (1, 1), "lean_left": (2, 1)}),
    "torso":     ("LowerTorso-FK", "rot", {"lean_back": (0, 1), "turn_left": (1, 1), "lean_left": (2, 1)}),
    "chest":     ("UpperTorso-IKTarget", "loc", {"fwd": (1, 1), "side": (0, -1)}),
    "head":      ("Head", "rot", {"look_up": (0, 1), "turn_left": (1, 1), "tilt_left": (2, 1)}),
    "right_arm": ("RightArm_FK", "rot", {"forward": (0, 1), "out": (2, -1), "twist": (1, 1)}),
    "left_arm":  ("LeftArm_FK", "rot", {"forward": (0, 1), "out": (2, 1), "twist": (1, -1)}),
    "right_leg": ("RightLeg_FK", "rot", {"forward": (0, -1), "out": (2, 1), "twist": (1, 1)}),
    "left_leg":  ("LeftLeg_FK", "rot", {"forward": (0, -1), "out": (2, -1), "twist": (1, -1)}),
}
# MasterControl's location axes: local X -> world +X, local Y -> world +Z, local Z -> world -Y
ROOT_LOC = lambda off: Vector((off[0], off[2], -off[1]))
CONTROLLED = sorted({v[0] for v in MAP.values()})
# Reset legacy scale keys when applying a rigid pose.
SCALE_BONES = ["RightArm_Positioner", "LeftArm_Positioner", "RightLeg_Positioner",
               "LeftLeg_Positioner", "PrimaryTorso_Positioner", "Head"]


def _arm():
    return bpy.data.objects[CTRL]


def _baseline():
    """Each controlled bone's value in the rig's rest key (frame 0), cached on the scene."""
    sc, arm = bpy.context.scene, _arm()
    if "gfx_baseline" in sc:
        return json.loads(sc["gfx_baseline"])
    cur = sc.frame_current
    sc.frame_set(0)
    base = {b: {"q": list(arm.pose.bones[b].rotation_quaternion), "l": list(arm.pose.bones[b].location)}
            for b in CONTROLLED}
    sc["gfx_baseline"] = json.dumps(base)
    sc.frame_set(cur)
    return base


def load(spec):
    if isinstance(spec, dict):
        return spec
    p = spec if os.path.exists(spec) else os.path.join(PRESETS, f"pose-{spec}.json")
    return json.load(open(p))


def apply_pose(spec, frame=POSE_FRAME):
    spec, arm, sc = load(spec), _arm(), bpy.context.scene
    base = _baseline()
    vals = {b: {"rot": [0.0, 0.0, 0.0], "loc": [0.0, 0.0, 0.0]} for b in CONTROLLED}
    for group, (bone, mode, axes) in MAP.items():
        g = spec.get(group, {})
        for key, (ax, sign) in axes.items():
            if key in g:
                vals[bone][mode][ax] += sign * float(g[key])
        if group == "root" and "offset" in g:
            vals[bone]["loc"] = list(ROOT_LOC(g["offset"]))
    raw = spec.get("raw", {})
    for bone, rv in raw.items():
        vals.setdefault(bone, {"rot": [0.0] * 3, "loc": [0.0] * 3})
        for k in ("rot", "loc"):
            if k in rv:
                vals[bone][k] = [float(x) for x in rv[k]]
    for bone, v in vals.items():
        pb = arm.pose.bones[bone]
        b = base.get(bone, {"q": list(pb.rotation_quaternion), "l": list(pb.location)})
        pb.rotation_mode = "QUATERNION"
        pb.rotation_quaternion = Quaternion(b["q"]) @ Euler([math.radians(x) for x in v["rot"]], "XYZ").to_quaternion()
        pb.location = Vector(b["l"]) + Vector(v["loc"])
        pb.keyframe_insert("rotation_quaternion", frame=frame)
        pb.keyframe_insert("location", frame=frame)
    # cheats are re-applied from intent after the camera is set: start from clean scale
    for bone in SCALE_BONES:
        pb = arm.pose.bones.get(bone)
        if pb:
            pb.scale = (1.0, 1.0, 1.0)
            pb.keyframe_insert("scale", frame=frame)
    sc.frame_set(frame)
    sc["gfx_pose"] = json.dumps(spec)
    if "gfx_cheats_applied" in sc:
        del sc["gfx_cheats_applied"]
    return {"frame": frame, "bones": {b: v for b, v in vals.items() if any(v["rot"]) or any(v["loc"])}}


def lock_live_pose(frame=None):
    """Key every control bone at its CURRENT on-screen value (keeps the user's manual tweaks)."""
    sc, arm = bpy.context.scene, _arm()
    frame = sc.frame_current if frame is None else frame
    n = 0
    for pb in arm.pose.bones:
        pb.keyframe_insert("rotation_quaternion", frame=frame)
        pb.keyframe_insert("location", frame=frame)
        pb.keyframe_insert("scale", frame=frame)
        n += 1
    return {"locked_bones": n, "frame": frame}


def read_pose():
    """Current control values as bone-local degrees relative to the rest key (a 'raw' spec)."""
    arm, base = _arm(), _baseline()
    out = {}
    for bone in CONTROLLED:
        pb = arm.pose.bones[bone]
        dq = Quaternion(base[bone]["q"]).inverted() @ pb.rotation_quaternion
        e = [round(math.degrees(x), 2) for x in dq.to_euler("XYZ")]
        l = [round(x, 4) for x in (pb.location - Vector(base[bone]["l"]))]
        if any(abs(x) > 0.01 for x in e) or any(abs(x) > 1e-4 for x in l):
            out[bone] = {"rot": e, "loc": l}
    return {"raw": out}


if __name__ == "__main__":
    a = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    print("POSE", apply_pose(a[0]), flush=True)
    bpy.ops.wm.save_mainfile()
