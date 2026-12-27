"""Shared constants for the roblox-gfx scripts (rig names measured 2026-12-18).

Rig: Aeresei "R6 IK + FK Blender Rig V2.5". Two armatures:
  __PrimaryArmature  - the control rig (40 bones). POSE THIS ONE.
  InternalArmature   - slave R6 deform bones, constraint-driven. Never pose it.
Body meshes bind to InternalArmature bones with CHILD_OF; accessories bind to
__PrimaryArmature bones with a CHILD_OF named RBX_R6_CHILD_OF (the rig's own
convention, so its "Attach Accessories" UI recognises them).

Blender space: front = +Y, character's right = +X, up = +Z, feet at z=0,
HumanoidRootPart at z=3 - identical to a Studio OBJ export of a model whose
HumanoidRootPart sits at (0,3,0), imported with forward=-Z, up=Y.
"""
import os

SKILL_DIR = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
PRESETS = os.path.join(SKILL_DIR, "presets")

CTRL = "__PrimaryArmature"
DEFORM = "InternalArmature"
POSE_FRAME = 1          # the rig's rest pose is keyed at frame 0; GFX pose lives at frame 1
GFX_COLL = "GFX"        # our collection: avatar meshes, lights, camera, target

PARTS = ["Torso", "Head", "Right Arm", "Left Arm", "Right Leg", "Left Leg"]

# rest boxes in Blender space (min, max) - used to recognise body groups in the OBJ
PART_BOX = {
    "Torso":     ((-1.0, -0.5, 2.0), (1.0, 0.5, 4.0)),
    "Right Arm": ((1.0, -0.5, 2.0), (2.0, 0.5, 4.0)),
    "Left Arm":  ((-2.0, -0.5, 2.0), (-1.0, 0.5, 4.0)),
    "Right Leg": ((0.0, -0.5, 0.0), (1.0, 0.5, 2.0)),
    "Left Leg":  ((-1.0, -0.5, 0.0), (0.0, 0.5, 2.0)),
    "Head":      ((-0.6, -0.6, 3.9), (0.6, 0.6, 5.1)),
}

# accessory attach bones on the CONTROL rig (the rig's own accessoryBoneList)
ACCESSORY_BONE = {
    "Head": "Head", "Torso": "PrimaryTorso_Positioner",
    "Right Arm": "RightArm_Positioner", "Left Arm": "LeftArm_Positioner",
    "Right Leg": "RightLeg_Positioner", "Left Leg": "LeftLeg_Positioner",
}

# settings empties whose custom props drive the rig's IK/FK constraints (0.0 = FK)
LEG_SWITCH = ["Right Leg", "Left Leg"]


def local_setting(key, env=None, default=None):
    """A machine-specific setting: env var first, then a '- <key>: value' line in LOCAL.md
    (yours, never shipped; copy LOCAL.example.md), then the default."""
    if env and os.environ.get(env):
        return os.path.expanduser(os.environ[env])
    local = os.path.join(SKILL_DIR, "LOCAL.md")
    if os.path.exists(local):
        for line in open(local):
            if line.strip().lower().startswith(f"- {key.lower()}:"):
                return os.path.expanduser(line.split(":", 1)[1].strip())
    return default


def gfx_root():
    """Output root: GFX_OUTPUT, LOCAL.md 'Output root', else ~/Documents/roblox-gfx."""
    return local_setting("Output root", "GFX_OUTPUT", os.path.expanduser("~/Documents/roblox-gfx"))


def rig_path():
    """The Aeresei R6 IK+FK rig .blend (not redistributed: download it from its DevForum thread)."""
    p = local_setting("R6 rig .blend", "GFX_RIG")
    if not p or not os.path.exists(p):
        raise SystemExit("R6 rig not found: set GFX_RIG or '- R6 rig .blend: <path>' in LOCAL.md "
                         "(download: https://devforum.roblox.com/t/r6-ik-fk-blender-rig-v25/3586405)")
    return p


def user_dir(username):
    d = os.path.join(gfx_root(), username)
    os.makedirs(os.path.join(d, "export"), exist_ok=True)
    return d
