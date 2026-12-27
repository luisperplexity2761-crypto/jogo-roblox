"""Looks: the SURFACE + GRADE axis of a GFX (lights are the other axis, light_presets.py).

  looks.apply("shiny")                  # engine, colour management, materials, shadow, post, default lights
  looks.apply("toon", lights=False)     # keep the current light rig

Preset presets/look-<name>.json:
{ "engine": "CYCLES" | "BLENDER_EEVEE",
  "color": {"view": "AgX", "look": "AgX - Medium High Contrast", "exposure": 0},
  "materials": {"roughness", "specular", "accessory_roughness", "bump",
                "coat": {"weight", "roughness", "ior"}, "sheen": {"weight", "roughness"},
                "skin_sss": {"weight", "scale"}},
  "shadow": "catcher" | "blob" | "none",
  "toon": {"bands": [[pos, value], ...]},          # present = toon shading (Eevee)
  "lights": "studio-warm", "world": {...light_presets world block...},
  "post": {"bloom": {"threshold", "strength", "size", "type"},
           "grade": {"temperature", "tint", "saturation"}, "vignette": 0..1,
           "outline": {"px": 3, "color": [r,g,b]}} }
Gloss is highlight SHAPE: a shiny look needs big strip lights (lights-strip-gloss), never small
hard lights. Toon needs Eevee (Shader to RGB does nothing in Cycles) and a blob shadow
(Eevee ignores shadow catchers).
"""
import bpy, json, math, os, sys
from mathutils import Vector
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from gfx_common import PRESETS, GFX_COLL

LOOKS = ["matte", "cartoony", "shiny", "semi-realistic", "realistic", "toon"]


def load(name):
    p = name if os.path.exists(str(name)) else os.path.join(PRESETS, f"look-{name}.json")
    return json.load(open(p))


def _gfx_mats():
    seen = {}
    for o in bpy.context.scene.objects:
        if o.type == "MESH" and ("gfx_part" in o or "gfx_accessory" in o) and not o.get("gfx_prop"):
            for m in o.data.materials:
                if m and m.node_tree and m.name not in seen:
                    seen[m.name] = (m, "gfx_accessory" in o)
    return list(seen.values())


def _set(node, name, v):
    if name in node.inputs:
        node.inputs[name].default_value = v


def apply(name="matte", lights=True):
    L, sc = load(name), bpy.context.scene
    sc["gfx_look"] = name
    sc["gfx_shadow"] = L.get("shadow", "catcher")
    eng = L.get("engine", "CYCLES")
    sc["gfx_engine"] = eng
    sc.render.engine = eng
    import light_presets
    out = {"look": name, "engine": eng}
    if lights and L.get("lights"):
        out["lights"] = light_presets.apply(L["lights"], shadow_catcher=sc["gfx_shadow"] == "catcher")["lights"]
    if L.get("world"):
        light_presets.set_world(L["world"])
    c = L.get("color", {})
    vs = sc.view_settings
    vs.view_transform = c.get("view", "AgX")
    vs.look = c.get("look", "None") if vs.view_transform == "AgX" else "None"
    vs.exposure = c.get("exposure", 0.0)
    out["materials"] = materials(L.get("materials", {}), L.get("toon"))
    shadow(sc["gfx_shadow"])
    sc["gfx_post"] = json.dumps(L.get("post", {}))
    return out


# ------------------------------------------------------------------ materials

def skin_rgb():
    """Linear RGB of the avatar's skin: median of the head atlas under the head mesh's top faces
    (always skin, never the face decal). Cached on the scene."""
    sc = bpy.context.scene
    if "gfx_skin" in sc:
        return list(sc["gfx_skin"])
    head = next((o for o in sc.objects if o.get("gfx_part") == "Head"), None)
    if head is None or not head.data.uv_layers:
        return None
    mat = head.data.materials[0] if head.data.materials else None
    tex = next((n for n in mat.node_tree.nodes if n.type == "TEX_IMAGE"), None) if mat else None
    if tex is None or tex.image is None:
        return None
    import numpy as np
    img = tex.image
    if not img.has_data:
        img.reload()
    _ = len(img.pixels)          # forces the buffer to load; size reads (0, 0) before that
    w, h = img.size
    if not w or not h:
        return None
    px = np.empty(w * h * 4, np.float32)
    img.pixels.foreach_get(px)
    px = px.reshape(h, w, 4)
    uv = head.data.uv_layers.active.data
    cols = []
    for poly in head.data.polygons:
        if poly.normal.z > 0.9:
            u = sum(uv[i].uv.x for i in poly.loop_indices) / poly.loop_total
            v = sum(uv[i].uv.y for i in poly.loop_indices) / poly.loop_total
            cols.append(px[min(h - 1, int(v % 1 * h)), min(w - 1, int(u % 1 * w)), :3])
    if not cols:
        return None
    srgb = np.median(np.array(cols), axis=0)
    lin = [float(c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4) for c in srgb]
    if img.colorspace_settings.name.lower() not in ("srgb", "srgb - display"):
        lin = [float(c) for c in srgb]
    sc["gfx_skin"] = lin
    return lin


def _skin_mask(nt, tex, skin):
    """Value 1 on texels close to the skin colour, 0 elsewhere (one atlas, so no material split)."""
    m = nt.nodes.get("GFX_SkinMask")
    if m is None:
        rgb = nt.nodes.new("ShaderNodeRGB"); rgb.name = "GFX_SkinRGB"; rgb.location = (-700, 300)
        dist = nt.nodes.new("ShaderNodeVectorMath"); dist.operation = "DISTANCE"; dist.name = "GFX_SkinDist"
        dist.location = (-500, 300)
        m = nt.nodes.new("ShaderNodeMapRange"); m.name = "GFX_SkinMask"; m.location = (-300, 300)
        m.inputs["From Min"].default_value, m.inputs["From Max"].default_value = 0.04, 0.16
        m.inputs["To Min"].default_value, m.inputs["To Max"].default_value = 1.0, 0.0
        nt.links.new(tex.outputs["Color"], dist.inputs[0])
        nt.links.new(rgb.outputs["Color"], dist.inputs[1])
        nt.links.new(dist.outputs["Value"], m.inputs["Value"])
    nt.nodes["GFX_SkinRGB"].outputs["Color"].default_value = (*skin, 1)
    return m


def _toon_group(bands):
    g = bpy.data.node_groups.get("GFX_Toon")
    if g is None:
        g = bpy.data.node_groups.new("GFX_Toon", "ShaderNodeTree")
        g.interface.new_socket("Color", in_out="INPUT", socket_type="NodeSocketColor")
        g.interface.new_socket("Alpha", in_out="INPUT", socket_type="NodeSocketFloat")
        g.interface.new_socket("Shader", in_out="OUTPUT", socket_type="NodeSocketShader")
        n = g.nodes
        gi, go = n.new("NodeGroupInput"), n.new("NodeGroupOutput")
        dif, s2r = n.new("ShaderNodeBsdfDiffuse"), n.new("ShaderNodeShaderToRGB")
        ramp = n.new("ShaderNodeValToRGB"); ramp.name = "Bands"
        mul = n.new("ShaderNodeMix"); mul.data_type = "RGBA"; mul.blend_type = "MULTIPLY"
        mul.inputs["Factor"].default_value = 1.0
        em, tr, mix = n.new("ShaderNodeEmission"), n.new("ShaderNodeBsdfTransparent"), n.new("ShaderNodeMixShader")
        L = g.links.new
        L(dif.outputs[0], s2r.inputs[0]); L(s2r.outputs["Color"], ramp.inputs["Fac"])
        L(gi.outputs["Color"], mul.inputs[6]); L(ramp.outputs["Color"], mul.inputs[7])
        L(mul.outputs[2], em.inputs["Color"])
        L(gi.outputs["Alpha"], mix.inputs[0]); L(tr.outputs[0], mix.inputs[1]); L(em.outputs[0], mix.inputs[2])
        L(mix.outputs[0], go.inputs["Shader"])
        for i, nd in enumerate((gi, dif, s2r, ramp, mul, em, mix, go)):
            nd.location = (i * 220, 0)
        tr.location = (5 * 220, -200)
    ramp = g.nodes["Bands"].color_ramp
    ramp.interpolation = "CONSTANT"
    while len(ramp.elements) > 1:
        ramp.elements.remove(ramp.elements[-1])
    for i, (pos, val) in enumerate(bands):
        e = ramp.elements[0] if i == 0 else ramp.elements.new(pos)
        e.position, e.color = pos, (val, val, val, 1)
    return g


def materials(m=None, toon=None):
    base = {"roughness": 0.9, "specular": 0.15, "bump": 0.04, "accessory_roughness": 0.8}
    m = {**base, **(m or {})}
    coat, sheen, sss = m.get("coat", {}), m.get("sheen", {}), m.get("skin_sss", {})
    skin = skin_rgb() if sss.get("weight") else None
    g = _toon_group(toon.get("bands", [[0, 0.55], [0.35, 0.8], [0.7, 1.0]])) if toon else None
    n_done = 0
    for mat, acc in _gfx_mats():
        nt = mat.node_tree
        bsdf = next((n for n in nt.nodes if n.type == "BSDF_PRINCIPLED"), None)
        out = next((n for n in nt.nodes if n.type == "OUTPUT_MATERIAL"), None)
        tex = next((n for n in nt.nodes if n.type == "TEX_IMAGE"), None)
        if bsdf is None or out is None:
            continue
        n_done += 1
        _set(bsdf, "Roughness", m["accessory_roughness"] if acc else m["roughness"])
        _set(bsdf, "Specular IOR Level", m["specular"])
        _set(bsdf, "Coat Weight", coat.get("weight", 0.0))
        _set(bsdf, "Coat Roughness", coat.get("roughness", 0.03))
        _set(bsdf, "Coat IOR", coat.get("ior", 1.5))
        _set(bsdf, "Sheen Weight", 0.0 if acc else sheen.get("weight", 0.0))
        _set(bsdf, "Sheen Roughness", sheen.get("roughness", 0.5))
        for l in list(bsdf.inputs["Subsurface Weight"].links):
            nt.links.remove(l)
        _set(bsdf, "Subsurface Weight", 0.0)
        if skin and tex and not acc:
            mask = _skin_mask(nt, tex, skin)
            mask.inputs["To Min"].default_value = float(sss["weight"])
            nt.links.new(mask.outputs["Result"], bsdf.inputs["Subsurface Weight"])
            _set(bsdf, "Subsurface Scale", float(sss.get("scale", 0.03)))
        for n in nt.nodes:
            if n.name == "GFX_FabricBump":
                n.inputs["Strength"].default_value = m["bump"]
                n.mute = m["bump"] <= 0
        # surface: toon group or the Principled
        surf = out.inputs["Surface"]
        for l in list(surf.links):
            nt.links.remove(l)
        if g:
            tn = nt.nodes.get("GFX_ToonNode") or nt.nodes.new("ShaderNodeGroup")
            tn.name, tn.node_tree = "GFX_ToonNode", g
            tn.location = (out.location.x - 250, out.location.y - 250)
            if tex:
                nt.links.new(tex.outputs["Color"], tn.inputs["Color"])
            else:
                tn.inputs["Color"].default_value = bsdf.inputs["Base Color"].default_value
            a_links = bsdf.inputs["Alpha"].links
            if a_links:
                nt.links.new(a_links[0].from_socket, tn.inputs["Alpha"])
            else:
                tn.inputs["Alpha"].default_value = 1.0
            nt.links.new(tn.outputs["Shader"], surf)
        else:
            nt.links.new(bsdf.outputs["BSDF"], surf)
    return {"materials": n_done, "skin": [round(c, 3) for c in skin] if skin else None, "toon": bool(g),
            **{k: v for k, v in m.items() if not isinstance(v, dict)}}


# ------------------------------------------------------------------ shadows

def shadow(mode):
    """catcher = Cycles shadow catcher disk; blob = soft gradient disk (any engine); none."""
    import light_presets
    sc = bpy.context.scene
    sc["gfx_shadow"] = mode
    light_presets.shadow_catcher_toggle(mode == "catcher" and sc.render.engine == "CYCLES")
    o = bpy.data.objects.get("GFX_BlobShadow")
    if mode != "blob":
        if o:
            o.hide_render = o.hide_viewport = True
        return mode
    if o is None:
        import bmesh
        me = bpy.data.meshes.new("GFX_BlobShadow")
        bm = bmesh.new()
        bmesh.ops.create_circle(bm, cap_ends=True, segments=64, radius=1.0)
        bm.to_mesh(me); bm.free()
        o = bpy.data.objects.new("GFX_BlobShadow", me)
        light_presets._coll().objects.link(o)
        mat = bpy.data.materials.new("GFX_BlobShadow")
        mat.use_nodes = True
        nt = mat.node_tree
        nt.nodes.clear()
        tc, grad, ramp = nt.nodes.new("ShaderNodeTexCoord"), nt.nodes.new("ShaderNodeTexGradient"), nt.nodes.new("ShaderNodeValToRGB")
        grad.gradient_type = "SPHERICAL"
        ramp.color_ramp.elements[0].position, ramp.color_ramp.elements[0].color = 0.0, (0, 0, 0, 1)
        ramp.color_ramp.elements[1].position, ramp.color_ramp.elements[1].color = 0.75, (0.55, 0.55, 0.55, 1)
        tr, em, mix, outn = (nt.nodes.new("ShaderNodeBsdfTransparent"), nt.nodes.new("ShaderNodeEmission"),
                             nt.nodes.new("ShaderNodeMixShader"), nt.nodes.new("ShaderNodeOutputMaterial"))
        em.inputs["Color"].default_value = (0, 0, 0, 1)
        nt.links.new(tc.outputs["Object"], grad.inputs["Vector"])
        nt.links.new(grad.outputs["Fac"], ramp.inputs["Fac"])
        nt.links.new(ramp.outputs["Color"], mix.inputs[0])      # 0 at the rim -> transparent
        nt.links.new(tr.outputs[0], mix.inputs[1]); nt.links.new(em.outputs[0], mix.inputs[2])
        nt.links.new(mix.outputs[0], outn.inputs["Surface"])
        if hasattr(mat, "surface_render_method"):
            mat.surface_render_method = "BLENDED"   # Eevee: DITHERED leaves noise on the PNG
        me.materials.append(mat)
        o.visible_shadow = False
    o.hide_render = o.hide_viewport = False
    mn, mx = light_presets.character_bounds()
    r = max(1.2, min(3.0, max(mx.x - mn.x, mx.y - mn.y) / 2 * 1.1))
    o.location = ((mn.x + mx.x) / 2, (mn.y + mx.y) / 2, mn.z + 0.003)
    o.scale = (r, r, 1)
    return mode


# ------------------------------------------------------------------ compositor post (Blender 5.x)

def post_setup(post=None, px_scale=1.0):
    """Build scene.compositing_node_group from a look's post block. Clean shadow noise in Blender before writing the render.
    Glow keeps its spill on a transparent PNG: alpha out = max(alpha, glow luminance)."""
    sc = bpy.context.scene
    post = json.loads(sc.get("gfx_post", "{}")) if post is None else post
    catcher = sc.objects.get("GFX_ShadowCatcher")
    cleanup = sc.render.film_transparent and catcher is not None and not catcher.hide_render
    if not post and not cleanup:
        if sc.compositing_node_group and sc.compositing_node_group.name == "GFX_Post":
            sc.compositing_node_group = None
        sc.render.use_compositing = False
        return None
    ng = bpy.data.node_groups.get("GFX_Post")
    if ng:
        bpy.data.node_groups.remove(ng)
    ng = bpy.data.node_groups.new("GFX_Post", "CompositorNodeTree")
    ng.interface.new_socket("Image", in_out="OUTPUT", socket_type="NodeSocketColor")
    N, L = ng.nodes, ng.links.new
    rl = N.new("CompositorNodeRLayers"); rl.scene = sc
    go = N.new("NodeGroupOutput")
    img, alpha = rl.outputs["Image"], rl.outputs["Alpha"]
    x = 0
    def place(n):
        nonlocal x
        x += 220; n.location = (x, 0); return n
    if cleanup:
        # Preserve faint contact shadows near the subject, suppress isolated speckle.
        core = place(N.new("ShaderNodeMath"))
        core.operation = "GREATER_THAN"
        core.inputs[1].default_value = 16 / 255
        L(alpha, core.inputs[0])
        near = place(N.new("CompositorNodeDilateErode"))
        near.inputs["Type"].default_value = "Distance"
        near.inputs["Size"].default_value = 6
        L(core.outputs[0], near.inputs["Mask"])
        mask = place(N.new("CompositorNodeSetAlpha"))
        mask.inputs["Type"].default_value = "Apply Mask"
        L(img, mask.inputs["Image"])
        L(near.outputs["Mask"], mask.inputs["Alpha"])
        img = mask.outputs["Image"]
        clean = place(N.new("ShaderNodeMath"))
        clean.operation = "MULTIPLY"
        L(alpha, clean.inputs[0])
        L(near.outputs["Mask"], clean.inputs[1])
        alpha = clean.outputs[0]
        if not post:
            go.location = (x + 220, 0)
            L(img, go.inputs[0])
            sc.compositing_node_group = ng
            sc.render.use_compositing = True
            return [n.bl_idname for n in N]
    b = post.get("bloom")
    if b:
        gl = place(N.new("CompositorNodeGlare"))
        gl.inputs["Type"].default_value = b.get("type", "Bloom")
        gl.inputs["Quality"].default_value = "High"
        for k, s in (("threshold", "Threshold"), ("strength", "Strength"), ("size", "Size")):
            if k in b:
                gl.inputs[s].default_value = b[k]
        L(img, gl.inputs["Image"])
        bw = place(N.new("CompositorNodeRGBToBW"))
        L(gl.outputs["Glare"], bw.inputs["Image"])
        mx = place(N.new("ShaderNodeMath")); mx.operation = "MAXIMUM"
        L(alpha, mx.inputs[0]); L(bw.outputs["Val"], mx.inputs[1])
        img, alpha = gl.outputs["Image"], mx.outputs["Value"]
    g = post.get("grade")
    if g:
        cb = place(N.new("CompositorNodeColorBalance"))
        cb.inputs["Type"].default_value = "White Point"
        # white point: output temperature/tint (the second pair); input stays neutral 6500 K
        temps = [s for s in cb.inputs if s.name == "Temperature"]
        tints = [s for s in cb.inputs if s.name == "Tint"]
        temps[0].default_value, temps[1].default_value = 6500, g.get("temperature", 6500)
        tints[0].default_value, tints[1].default_value = 0, g.get("tint", 0)
        L(img, cb.inputs["Image"])
        img = cb.outputs["Image"]
        if "saturation" in g:
            hs = place(N.new("CompositorNodeHueSat"))
            hs.inputs["Saturation"].default_value = g["saturation"]
            L(img, hs.inputs["Image"]); img = hs.outputs["Image"]
    v = post.get("vignette", 0)
    if v:
        em = place(N.new("CompositorNodeEllipseMask"))
        em.inputs["Size"].default_value = (0.95, 0.95)   # 5.x compositor vectors are 2D
        bl = place(N.new("CompositorNodeBlur"))
        bl.inputs["Size"].default_value = (300 * px_scale, 300 * px_scale)
        L(em.outputs["Mask"], bl.inputs["Image"])
        mr = place(N.new("ShaderNodeMapRange"))
        mr.inputs["To Min"].default_value = 1 - v
        bwm = place(N.new("CompositorNodeRGBToBW"))
        L(bl.outputs["Image"], bwm.inputs["Image"]); L(bwm.outputs["Val"], mr.inputs["Value"])
        mul = place(N.new("ShaderNodeMix")); mul.data_type = "RGBA"; mul.blend_type = "MULTIPLY"
        mul.inputs["Factor"].default_value = 1.0
        L(img, mul.inputs[6]); L(mr.outputs["Result"], mul.inputs[7])
        img = mul.outputs[2]
    sa = place(N.new("CompositorNodeSetAlpha"))
    sa.inputs["Type"].default_value = "Replace Alpha"
    L(img, sa.inputs["Image"]); L(alpha, sa.inputs["Alpha"])
    img = sa.outputs["Image"]
    o = post.get("outline")
    if o:
        de = place(N.new("CompositorNodeDilateErode"))
        de.inputs["Type"].default_value = "Distance"
        de.inputs["Size"].default_value = max(1, round(o.get("px", 3) * px_scale))
        L(alpha, de.inputs["Mask"])
        col = place(N.new("CompositorNodeRGB"))
        col.outputs["Color"].default_value = (*o.get("color", [0.02, 0.02, 0.03]), 1)
        sa2 = place(N.new("CompositorNodeSetAlpha"))
        sa2.inputs["Type"].default_value = "Apply Mask"
        L(col.outputs["Color"], sa2.inputs["Image"]); L(de.outputs["Mask"], sa2.inputs["Alpha"])
        ov = place(N.new("CompositorNodeAlphaOver"))
        L(sa2.outputs["Image"], ov.inputs["Background"]); L(img, ov.inputs["Foreground"])
        img = ov.outputs["Image"]
    go.location = (x + 220, 0)
    L(img, go.inputs[0])
    sc.compositing_node_group = ng
    sc.render.use_compositing = True
    return [n.bl_idname for n in N]


GLOW = {"off": 0, "subtle": 0.13, "medium": 0.23, "strong": 0.33}


def glow(level):
    """Override only bloom, preserving the selected look's other post effects."""
    strength = GLOW[level] if level in GLOW else float(level)
    if not 0 <= strength <= 1:
        raise ValueError("Glow must be off, subtle, medium, strong or 0..1")
    sc = bpy.context.scene
    post = json.loads(sc.get("gfx_post", "{}"))
    if strength:
        post["bloom"] = {"type": "Bloom", "strength": strength, "threshold": 1.38,
                         "size": 0.55 if strength <= 0.13 else 0.67}
    else:
        post.pop("bloom", None)
    sc["gfx_post"] = json.dumps(post)
    post_setup(post)
    return strength
