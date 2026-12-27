"""Headless driver: run any GFX steps in order on a scene.

  blender -b [scene.blend] --disable-autoexec --python-exit-code 1 --python gfx_cli.py -- \\
      [build <username> | roster <manifest.json>] [pose <name|path.json>] [look <name>] [glow <level>] [faceless [options.json]] [lights <name>] [noshadow] \\
      [camera yaw=10 pitch=6 lens=70 aspect=portrait focus=head] [cheat [path.json]] [refit] \\
      [audit] [preview] [witness] [silhouette] [final] [save]

Order inside `preview`: camera (from the pose's "camera" block if not set) -> the pose's
"cheats" (if not applied yet) -> camera.refit -> audit -> render. From the Blender MCP use the
modules directly instead (see SKILL.md), so the user's open window shows the result.
"""
import bpy, os, sys, json
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import roster, faceless, build_scene, pose, light_presets, camera, render, cheat, looks

a = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
i, shadow, out = 0, True, {}
cam_spec, cheats = None, None


def _cheats_now():
    global cheats
    if cheats and not bpy.context.scene.get("gfx_cheats_applied"):
        out["cheat"] = cheat.apply(cheats)
        out["refit"] = camera.refit()


while i < len(a):
    t = a[i]
    if "gfx_roster" in bpy.context.scene and t in {"pose", "cheat", "look", "faceless"}:
        raise ValueError(f"{t} requires a single rig. Set player poses, look and faces before assembly.")
    if t == "roster":
        out["roster"] = roster.build(a[i+1])
        i += 2
    elif t == "glow":
        out["glow"] = looks.glow(a[i+1])
        i += 2
    elif t == "faceless":
        i += 1
        options = True
        if i < len(a) and a[i].endswith(".json"):
            with open(a[i]) as f:
                options = json.load(f)
            i += 1
        out["faceless"] = faceless.apply(options)
    elif t == "build":
        out["build"] = build_scene.build(a[i + 1], open_rig=True); i += 2
    elif t == "pose":
        spec = pose.load(a[i + 1]); out["pose"] = pose.apply_pose(spec)
        cam_spec = spec.get("camera", cam_spec)
        cheats = spec.get("cheats", cheats); i += 2
    elif t == "look":
        out["look"] = looks.apply(a[i + 1]); i += 2
    elif t == "lights":
        out["lights"] = light_presets.apply(a[i + 1], shadow_catcher=shadow); i += 2
    elif t == "noshadow":
        shadow = False; looks.shadow("none"); i += 1
    elif t == "camera":
        kv = {}
        i += 1
        while i < len(a) and "=" in a[i]:
            k, v = a[i].split("=", 1)
            kv[k] = v if k in ("aspect", "focus") else float(v); i += 1
        out["camera"] = camera.setup(**kv)
    elif t == "cheat":
        if i + 1 < len(a) and a[i + 1].endswith(".json"):
            cheats = json.load(open(a[i + 1])); cheats = cheats.get("cheats", cheats) if isinstance(cheats, dict) else cheats
            i += 1
        if "camera" not in out and (cam_spec is not None or "gfx_camera" not in bpy.context.scene):
            out["camera"] = camera.setup(**(cam_spec or {}))
        bpy.context.scene.pop("gfx_cheats_applied", None)
        _cheats_now(); i += 1
    elif t == "refit":
        out["refit"] = camera.refit(); i += 1
    elif t == "audit":
        out["audit"] = roster.check() if "gfx_roster" in bpy.context.scene else cheat.audit()
        i += 1
    elif t == "preview":
        if "camera" not in out and (cam_spec is not None or "gfx_camera" not in bpy.context.scene):
            out["camera"] = camera.setup(**(cam_spec or {}))
        _cheats_now()
        if "lights" not in out and "look" not in out and not bpy.data.objects.get("GFX_Key"):
            out["lights"] = light_presets.apply("studio-warm", shadow_catcher=shadow)
        out["audit"] = roster.check() if "gfx_roster" in bpy.context.scene else cheat.audit()
        out["preview"] = render.preview(); i += 1
    elif t == "witness":
        out["witness"] = render.witness(); i += 1
    elif t == "silhouette":
        out["silhouette"] = render.silhouette(); i += 1
    elif t == "final":
        out["final"] = render.final(); i += 1
    elif t == "save":
        bpy.ops.wm.save_mainfile(); i += 1
    else:
        raise SystemExit(f"unknown step {t}")
print("GFX_RESULT " + json.dumps(out, default=str), flush=True)
