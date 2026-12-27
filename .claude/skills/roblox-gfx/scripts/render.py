"""Preview and final renders, plus the automatic checks.

  render.preview(path=None, samples=32, res_long=1024)   -> gfx/<user>/preview_NN.png
  render.final(path=None, samples=256, res_long=3000)    -> gfx/<user>/final.png  (RGBA 16-bit)
  render.check(path)                                      -> dict, raises on failure if strict

Both renders: Cycles (GPU/Metal when available), Film Transparent, PNG RGBA, at
POSE_FRAME. Before rendering, the live pose is LOCKED into keys (pose.lock_live_pose)
so a manual tweak in the Blender UI survives the frame re-evaluation at render time.
Resolution keeps the camera's aspect; only the long side changes.
"""
import bpy, os, sys, glob, math
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from gfx_common import POSE_FRAME, CTRL, user_dir
import pose as gfx_pose


def _gpu(sc):
    try:
        prefs = bpy.context.preferences.addons["cycles"].preferences
        for kind in ("METAL", "OPTIX", "CUDA", "HIP", "ONEAPI"):   # first backend with a GPU wins
            try:
                prefs.compute_device_type = kind
            except TypeError:
                continue
            prefs.get_devices()
            if any(d.type != "CPU" for d in prefs.devices):
                break
        prefs.get_devices()
        for d in prefs.devices:
            d.use = d.type != "CPU"
        sc.cycles.device = "GPU" if any(d.use for d in prefs.devices) else "CPU"
    except Exception:
        sc.cycles.device = "CPU"


def _setup(samples, res_long, depth):
    sc = bpy.context.scene
    sc.render.engine = sc.get("gfx_engine", "CYCLES")   # a look may pick Eevee (toon)
    if sc.render.engine == "CYCLES":
        _gpu(sc)
        sc.cycles.samples = samples
        sc.cycles.use_adaptive_sampling = True
        sc.cycles.use_denoising = True
        try:
            sc.cycles.denoiser = "OPENIMAGEDENOISE"
        except TypeError:
            pass
    else:
        sc.eevee.taa_render_samples = max(16, samples // 2)
    sc.render.film_transparent = True
    rx, ry = sc.render.resolution_x, sc.render.resolution_y
    if rx >= ry:
        sc.render.resolution_x, sc.render.resolution_y = res_long, round(res_long * ry / rx)
    else:
        sc.render.resolution_x, sc.render.resolution_y = round(res_long * rx / ry), res_long
    sc.render.resolution_percentage = 100
    ims = sc.render.image_settings
    ims.file_format, ims.color_mode, ims.color_depth = "PNG", "RGBA", depth
    ims.compression = 15


def _render(path, samples, res_long, depth):
    sc = bpy.context.scene
    if sc.frame_current != POSE_FRAME:
        sc.frame_set(POSE_FRAME)
    if "gfx_roster" in sc:
        import roster
        roster.check()
    else:
        gfx_pose.lock_live_pose(POSE_FRAME)
    import light_presets
    light_presets.fit_catcher_to_camera()
    keep = (sc.render.resolution_x, sc.render.resolution_y)
    _setup(samples, res_long, depth)
    import looks
    looks.post_setup(px_scale=res_long / 1024)
    sc.render.filepath = os.path.abspath(path)  # relative paths resolve against the .blend
    bpy.ops.render.render(write_still=True)
    sc.render.resolution_x, sc.render.resolution_y = keep[0], keep[1]
    if not os.path.exists(path):
        raise RuntimeError(f"render reported done but {path} does not exist")
    return path


def _user():
    return bpy.context.scene.get("gfx_username", "unknown")


def preview(path=None, samples=32, res_long=1024):
    d = user_dir(_user())
    if path is None:
        n = len([p for p in glob.glob(os.path.join(d, "preview_*.png")) if not p.endswith("_onbg.png")]) + 1
        path = os.path.join(d, f"preview_{n:02d}.png")
    _render(path, samples, res_long, "8")
    return {"path": path, "check": check(path, strict=False)}


def final(path=None, samples=256, res_long=3000):
    d = user_dir(_user())
    path = path or os.path.join(d, "final.png")
    _render(path, samples, res_long, "16")
    r = check(path, strict=False)
    if bpy.data.filepath:
        bpy.ops.wm.save_mainfile()
    return {"path": path, "check": r}


def check(path, strict=True, edge_px=3):
    """RGBA, transparent corners, silhouette clear of the frame edge, accessories bound."""
    img = bpy.data.images.load(path, check_existing=False)
    try:
        import numpy as np
        w, h = img.size
        px = np.empty(w * h * 4, dtype=np.float32)
        img.pixels.foreach_get(px)
        a = px.reshape(h, w, 4)[:, :, 3]
        res = {"size": [w, h], "channels": img.channels, "depth": img.depth}
        res["rgba"] = img.channels == 4
        corners = [a[0, 0], a[0, -1], a[-1, 0], a[-1, -1]]
        res["corner_alpha_max"] = float(max(corners))
        ys, xs = np.nonzero(a > 0.02)
        if len(xs) == 0:
            res["empty"] = True
        # the silhouette edge test uses the MESHES projected through the camera, not
        # alpha: a shadow-catcher shadow legitimately reaches the frame edge
        res.update(_projected_clearance(w, h, edge_px))
        res["transparent_fraction"] = round(float((a < 0.01).mean()), 3)
        res["ok"] = bool(res["rgba"] and res["corner_alpha_max"] < 0.01
                         and res["clear_of_edges"] and not res.get("empty"))
    finally:
        bpy.data.images.remove(img)
    res["unbound_accessories"] = unbound_accessories()
    res["ok"] = res.get("ok", False) and not res["unbound_accessories"]
    if strict and not res["ok"]:
        raise RuntimeError(f"render check failed: {res}")
    return res


def _projected_clearance(w, h, edge_px):
    from bpy_extras.object_utils import world_to_camera_view
    sc = bpy.context.scene
    cam = sc.camera
    dg = bpy.context.evaluated_depsgraph_get()
    xs, ys = [], []
    for o in sc.objects:
        if o.type != "MESH" or o.hide_render or not ("gfx_part" in o or "gfx_accessory" in o):
            continue
        ev = o.evaluated_get(dg)
        me = ev.to_mesh()
        for v in me.vertices:
            p = world_to_camera_view(sc, cam, ev.matrix_world @ v.co)
            xs.append(p.x * w)
            ys.append((1 - p.y) * h)
        ev.to_mesh_clear()
    if not xs:
        return {"clear_of_edges": False, "silhouette_box": None}
    box = [round(min(xs)), round(min(ys)), round(max(xs)), round(max(ys))]
    return {"silhouette_box": box,
            "clear_of_edges": box[0] > edge_px and box[1] > edge_px and box[2] < w - edge_px and box[3] < h - edge_px,
            "margins_px": [box[0], box[1], w - box[2], h - box[3]]}


def unbound_accessories():
    ctrl = bpy.data.objects.get(CTRL)
    bad = []
    for o in bpy.data.objects:
        if "gfx_accessory" in o:
            ok = any(c.type == "CHILD_OF" and c.target == ctrl and c.subtarget in ctrl.pose.bones
                     and c.influence > 0.99 for c in o.constraints)
            if "gfx_roster" in bpy.context.scene:
                ok = o.parent is not None and o.parent.get("gfx_part") == o["gfx_accessory"]
            if not ok:
                bad.append(o.name)
    return bad


def _workbench(path, cam, res_long, flat=False):
    """Quick Workbench render through `cam` (no cheats re-keyed, no post). Restores the scene."""
    sc = bpy.context.scene
    keep = dict(engine=sc.render.engine, cam=sc.camera, rx=sc.render.resolution_x, ry=sc.render.resolution_y,
                comp=sc.render.use_compositing, ft=sc.render.film_transparent)
    hidden = [o for o in (bpy.data.objects.get("GFX_ShadowCatcher"), bpy.data.objects.get("GFX_BlobShadow"))
              if o and not o.hide_render]
    for o in hidden:
        o.hide_render = True
    sh = sc.display.shading
    kshade = (sh.light, sh.color_type, tuple(sh.single_color), sh.show_shadows)
    try:
        sc.render.engine, sc.camera = "BLENDER_WORKBENCH", cam
        sc.render.use_compositing, sc.render.film_transparent = False, True
        rx, ry = keep["rx"], keep["ry"]
        sc.render.resolution_x, sc.render.resolution_y = ((res_long, round(res_long * ry / rx)) if rx >= ry
                                                          else (round(res_long * rx / ry), res_long))
        if flat:
            sh.light, sh.color_type, sh.single_color, sh.show_shadows = "FLAT", "SINGLE", (0, 0, 0), False
        else:
            sh.light, sh.color_type, sh.show_shadows = "STUDIO", "TEXTURE", False
        ims = sc.render.image_settings
        ims.file_format, ims.color_mode, ims.color_depth = "PNG", "RGBA", "8"
        sc.render.filepath = os.path.abspath(path)
        bpy.ops.render.render(write_still=True)
    finally:
        sc.render.engine, sc.camera = keep["engine"], keep["cam"]
        sc.render.resolution_x, sc.render.resolution_y = keep["rx"], keep["ry"]
        sc.render.use_compositing, sc.render.film_transparent = keep["comp"], keep["ft"]
        sh.light, sh.color_type, sh.single_color, sh.show_shadows = kshade
        for o in hidden:
            o.hide_render = False
    return path


def witness(orbit=75.0, res_long=768, path=None):
    """Return two unmodified Blender renders for reviewing the pose."""
    import camera as gfx_camera, light_presets
    from mathutils import Matrix
    sc, d = bpy.context.scene, user_dir(_user())
    if path is None:
        n = 1
        while any(glob.glob(os.path.join(d, f"witness_{n:02d}*.png"))):
            n += 1
        path = os.path.join(d, f"witness_{n:02d}.png")
    main = sc.camera
    tgt = light_presets.target().location.copy()
    w = bpy.data.objects.get("GFX_WitnessCam") or bpy.data.objects.new("GFX_WitnessCam", bpy.data.cameras.new("GFX_WitnessCam"))
    if w.name not in sc.collection.objects:
        sc.collection.objects.link(w)
    rot = Matrix.Translation(tgt) @ Matrix.Rotation(math.radians(orbit), 4, "Z") @ Matrix.Translation(-tgt)
    w.matrix_world = rot @ main.matrix_world
    w.data.sensor_width = main.data.sensor_width
    gfx_camera.refit(cam=w)
    try:
        orbit_path = os.path.splitext(path)[0] + "_orbit.png"
        return {"main": _workbench(path, main, res_long),
                "orbit": _workbench(orbit_path, w, res_long)}
    finally:
        bpy.data.objects.remove(w, do_unlink=True)


def silhouette(px=150, path=None):
    """Flat black silhouette from the main camera at icon size (Roblox shows icons at 150 px):
    if the pose doesn't read here, no lighting will save it."""
    sc, d = bpy.context.scene, user_dir(_user())
    path = path or os.path.join(d, "silhouette.png")
    return _workbench(path, sc.camera, px, flat=True)
