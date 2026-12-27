"""Named light rigs for GFX, read from presets/lights-<name>.json.

  light_presets.apply("studio-warm", shadow_catcher=True)

Every light is an AREA (or SPOT) aimed by a TRACK_TO at the empty GFX_Target, which
sits at the character's centre. So when the user drags a light around in Blender to
tweak it, it keeps pointing at the character.

Preset JSON:
{
  "look": "AgX - High Contrast", "exposure": 0.0,
  "world": {"color": [r,g,b], "strength": 0.25},
  "lights": [ {"name": "Key", "type": "AREA", "energy": 900, "color": [1,0.92,0.82],
               "size": 4.0, "az": -35, "el": 30, "dist": 9, "shadow": true} ... ]
}
az/el are degrees around the character: az 0 = in front of it, + = toward the
character's RIGHT side (+X), 180 = behind; el + = above. dist in studs from GFX_Target.
"""
import bpy, json, math, os, sys
from mathutils import Vector
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from gfx_common import PRESETS, GFX_COLL


def _coll():
    sc = bpy.context.scene
    c = bpy.data.collections.get(GFX_COLL) or bpy.data.collections.new(GFX_COLL)
    if c.name not in sc.collection.children:
        sc.collection.children.link(c)
    return c


def character_bounds():
    """World AABB of every render-visible GFX avatar mesh, evaluated (posed, with modifiers)."""
    dg = bpy.context.evaluated_depsgraph_get()
    mn, mx = Vector((1e9,) * 3), Vector((-1e9,) * 3)
    for o in bpy.context.scene.objects:
        if o.type != "MESH" or o.hide_render or not ("gfx_part" in o or "gfx_accessory" in o):
            continue
        ev = o.evaluated_get(dg)
        for c in ev.bound_box:
            p = ev.matrix_world @ Vector(c)
            mn = Vector(map(min, mn, p))
            mx = Vector(map(max, mx, p))
    return mn, mx


def target():
    t = bpy.data.objects.get("GFX_Target")
    if t is None:
        t = bpy.data.objects.new("GFX_Target", None)
        t.empty_display_type, t.empty_display_size = "SPHERE", 0.3
        _coll().objects.link(t)
    mn, mx = character_bounds()
    t.location = (mn + mx) / 2
    return t


def load(name):
    p = name if os.path.exists(str(name)) else os.path.join(PRESETS, f"lights-{name}.json")
    return json.load(open(p))


def _set_look(sc, look):
    vs = sc.view_settings
    vs.view_transform = "AgX"
    for cand in (look, look.replace("AgX - ", ""), "AgX - " + look):
        try:
            vs.look = cand
            return cand
        except TypeError:
            continue
    return None


def apply(name="studio-warm", shadow_catcher=True):
    p, sc = load(name), bpy.context.scene
    tgt = target()
    c = _coll()
    for o in [o for o in bpy.data.objects if o.get("gfx_light")]:
        bpy.data.objects.remove(o, do_unlink=True)
    made = []
    for L in p["lights"]:
        ld = bpy.data.lights.new(f"GFX_{L['name']}", L.get("type", "AREA"))
        ld.energy, ld.color = L["energy"], L.get("color", [1, 1, 1])
        if ld.type == "AREA":
            ld.shape = "DISK" if L.get("disk") else "RECTANGLE"
            ld.size = L.get("size", 3.0)
            ld.size_y = L.get("size_y", ld.size)
        elif ld.type == "SPOT":
            ld.spot_size = math.radians(L.get("spot", 45))
            ld.shadow_soft_size = L.get("size", 0.5)
        ld.use_shadow = L.get("shadow", True)   # only the key should shadow the catcher:
        # rims sit behind the character and would throw long shadows toward the camera,
        # which shows up as a grey haze over the whole floor of the transparent PNG
        if hasattr(ld, "use_soft_falloff"):
            ld.use_soft_falloff = True
        o = bpy.data.objects.new(f"GFX_{L['name']}", ld)
        o["gfx_light"] = name
        o.visible_camera = False   # a big area light near the frame edge shows as faint alpha
        az, el, dist = math.radians(L["az"]), math.radians(L["el"]), L["dist"]
        o.location = tgt.location + Vector((math.sin(az) * math.cos(el),
                                            math.cos(az) * math.cos(el),
                                            math.sin(el))) * dist
        con = o.constraints.new("TRACK_TO")
        con.target, con.track_axis, con.up_axis = tgt, "TRACK_NEGATIVE_Z", "UP_Y"
        c.objects.link(o)
        made.append(o.name)
    set_world(p["world"])
    if "gfx_look" in sc:
        # a look owns materials, colour management and the shadow type: lights only light
        look, mats = sc.view_settings.look, "kept (look %s)" % sc["gfx_look"]
        import looks
        looks.shadow(sc.get("gfx_shadow", "catcher"))
    else:
        look = _set_look(sc, p.get("look", "AgX - Medium High Contrast"))
        sc.view_settings.exposure = p.get("exposure", 0.0)
        mats = apply_materials(p.get("materials", {}))
        shadow_catcher_toggle(shadow_catcher)
    sc["gfx_lights"] = name
    return {"lights": made, "look": look, "materials": mats, "target": list(tgt.location)}


def set_world(w):
    """World block: {"color": [r,g,b], "strength": s} or {"hdri": "studio.exr", "strength": s,
    "rotation": deg}. HDRIs are Blender's bundled studio lights (no downloads); the film is
    transparent, so the HDRI only lights and reflects, it never shows."""
    sc = bpy.context.scene
    wd = sc.world or bpy.data.worlds.new("GFX_World")
    sc.world = wd
    wd.use_nodes = True
    nt = wd.node_tree
    bg = next((n for n in nt.nodes if n.type == "BACKGROUND"), None) or nt.nodes.new("ShaderNodeBackground")
    env = nt.nodes.get("GFX_HDRI")
    for l in list(bg.inputs["Color"].links):
        nt.links.remove(l)
    bg.inputs["Strength"].default_value = w.get("strength", 0.5)
    if w.get("hdri"):
        path = w["hdri"] if os.path.isabs(w["hdri"]) else os.path.join(
            bpy.utils.system_resource("DATAFILES", path="studiolights/world"), w["hdri"])
        if env is None:
            env = nt.nodes.new("ShaderNodeTexEnvironment"); env.name = "GFX_HDRI"
            mp, tc = nt.nodes.new("ShaderNodeMapping"), nt.nodes.new("ShaderNodeTexCoord")
            mp.name = "GFX_HDRI_Map"
            nt.links.new(tc.outputs["Generated"], mp.inputs["Vector"])
            nt.links.new(mp.outputs["Vector"], env.inputs["Vector"])
            env.location, mp.location, tc.location = (-300, 300), (-500, 300), (-700, 300)
        env.image = bpy.data.images.load(path, check_existing=True)
        nt.nodes["GFX_HDRI_Map"].inputs["Rotation"].default_value[2] = math.radians(w.get("rotation", 0))
        nt.links.new(env.outputs["Color"], bg.inputs["Color"])
    else:
        bg.inputs["Color"].default_value = (*w.get("color", [0.5, 0.5, 0.5]), 1)
    return w


MATTE = {"roughness": 0.9, "specular": 0.15, "bump": 0.04, "accessory_roughness": 0.8}


def apply_materials(m=None):
    """The GFX surface look. The references read as MATTE soft plastic: broad soft
    highlights, never glossy hot spots. Gloss comes from low roughness + a high
    specular level + small hard lights, so the look lives here next to the lights.
      roughness            body Principled roughness (0.9 = matte)
      specular             Specular IOR Level (0.5 is Blender's default; 0.15 kills sheen)
      bump                 fabric noise bump strength on clothing (0 = off)
      accessory_roughness  hats, hair, etc.
    """
    m = {**MATTE, **(m or {})}
    done = set()
    for o in bpy.context.scene.objects:
        acc = "gfx_accessory" in o
        if not (acc or "gfx_part" in o) or o.type != "MESH":
            continue
        for mat in o.data.materials:
            if not mat or mat.name in done or not mat.node_tree:
                continue
            done.add(mat.name)
            nt = mat.node_tree
            for n in nt.nodes:
                if n.type == "BSDF_PRINCIPLED":
                    n.inputs["Roughness"].default_value = m["accessory_roughness"] if acc else m["roughness"]
                    if "Specular IOR Level" in n.inputs:
                        n.inputs["Specular IOR Level"].default_value = m["specular"]
                    for k in ("Coat Weight", "Sheen Weight"):
                        if k in n.inputs:
                            n.inputs[k].default_value = 0.0
                elif n.name == "GFX_FabricBump":
                    n.inputs["Strength"].default_value = m["bump"]
                    n.mute = m["bump"] <= 0
    return {"materials": len(done), **m}


def fit_catcher_to_camera(pad=0.03, max_radius=6.0, min_radius=2.4):
    """Shrink (or grow, up to max_radius) the shadow-catcher disk so it projects INSIDE
    the frame: wherever the disk crosses the frame edge the PNG edge picks up faint alpha
    (world occlusion and noise on the catcher), and the corners are no longer clean."""
    from bpy_extras.object_utils import world_to_camera_view
    sc, o = bpy.context.scene, bpy.data.objects.get("GFX_ShadowCatcher")
    if o is None or o.hide_render or sc.camera is None:
        return None
    verts = [v.co.copy() for v in o.data.vertices]
    r0 = max(v.length for v in verts) or 1.0

    def fits(scale):
        mw = o.matrix_world.copy()
        for v in verts:
            p = world_to_camera_view(sc, sc.camera, mw.to_translation() + v * scale)
            if p.z <= 0 or not (pad < p.x < 1 - pad and pad < p.y < 1 - pad):
                return False
        return True
    lo, hi = 0.0, max_radius / r0
    for _ in range(20):
        mid = (lo + hi) / 2
        lo, hi = (mid, hi) if fits(mid) else (lo, mid)
    lo = max(lo, min_radius / r0)   # never shrink below a useful contact-shadow footprint
    o.scale = (lo, lo, 1.0)
    return round(lo * r0, 3)


def shadow_catcher_toggle(on=True, radius=3.2):
    """A DISK under the feet, not a big plane: the world's ambient occlusion darkens a
    catcher everywhere near the character, and a plane reaching the frame corners leaves
    them semi-opaque. A disk keeps the contact shadow and leaves the corners at alpha 0."""
    o = bpy.data.objects.get("GFX_ShadowCatcher")
    if o is None and on:
        import bmesh
        me = bpy.data.meshes.new("GFX_ShadowCatcher")
        bm = bmesh.new()
        bmesh.ops.create_circle(bm, cap_ends=True, segments=64, radius=radius)
        bm.to_mesh(me)
        bm.free()
        o = bpy.data.objects.new("GFX_ShadowCatcher", me)
        _coll().objects.link(o)
    if o is not None:
        o.is_shadow_catcher = on
        o.hide_render = not on
        o.hide_viewport = not on
        mn, mx = character_bounds()
        if mn.z < 1e8:
            o.location = ((mn.x + mx.x) / 2, (mn.y + mx.y) / 2, mn.z)
    return on
