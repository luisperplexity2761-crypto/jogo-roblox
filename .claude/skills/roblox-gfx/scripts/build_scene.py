"""Build a GFX scene: rig template + a Studio OBJ export of one avatar.

  blender -b <rig.blend> --disable-autoexec --python-exit-code 1 \
      --python build_scene.py -- <username> [--rig <rig.blend>]

or from the Blender MCP:  build_scene.build(username)  (opens the rig, so the live file changes).

What it does (each step is a trap someone hit):
  * imports the OBJ with split-by-GROUP: Studio writes one group per part (body parts
    are named after the model, e.g. Gfxroblox1..6; accessory handles Handle, Handle1...)
  * body parts are recognised by GEOMETRY (they sit exactly on the R6 rest boxes), not
    by name, and bound to the deform armature with CHILD_OF like the rig's own meshes.
    The Studio body meshes are kept (not the rig's) because Studio packs body, face,
    clothing and accessories into ONE atlas whose layout changes per avatar: the rig's
    UVs only match the atlas it was made with.
  * every other group is an accessory: attached to the nearest part's control bone
    with the rig's own RBX_R6_CHILD_OF convention
  * rebuild limb and torso boxes with rounded edges and the Studio UVs
  * body materials: alpha disconnected (opaque), linear filtering, subtle fabric bump
  * legs switched to FK (settings empties' "IK/FK" = 0.0, keyed) so a pose is plain
    per-joint angles like Roblox itself
"""
import bpy, bmesh, os, sys
from mathutils import Vector, Matrix
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from gfx_common import (CTRL, DEFORM, PARTS, PART_BOX, ACCESSORY_BONE, LEG_SWITCH,
                        POSE_FRAME, GFX_COLL, user_dir, rig_path)



def _box(o):
    pts = [o.matrix_world @ Vector(c) for c in o.bound_box]
    mn = Vector((min(p.x for p in pts), min(p.y for p in pts), min(p.z for p in pts)))
    mx = Vector((max(p.x for p in pts), max(p.y for p in pts), max(p.z for p in pts)))
    return mn, mx


def _match_part(o, tol=0.07):
    mn, mx = _box(o)
    for part, (a, b) in PART_BOX.items():
        if all(abs(mn[i] - a[i]) < tol and abs(mx[i] - b[i]) < tol for i in range(3)):
            if part == "Head" and o.name.lower().startswith("handle"):
                continue
            return part
    return None


def _nearest_part(o):
    mn, mx = _box(o)
    c = (mn + mx) / 2
    best, bd = "Torso", 1e9
    for part, (a, b) in PART_BOX.items():
        d = Vector([max(a[i] - c[i], 0, c[i] - b[i]) for i in range(3)]).length
        # prefer the head for anything whose centre is above the shoulders
        if part == "Head" and c.z > 4.0:
            d -= 0.5
        if d < bd - 1e-6:
            best, bd = part, d
    return best


def _child_of(obj, arm, bone, name="CHILD_OF"):
    for con in list(obj.constraints):
        if con.type == "CHILD_OF":
            obj.constraints.remove(con)
    con = obj.constraints.new("CHILD_OF")
    con.name, con.target, con.subtarget = name, arm, bone
    con.inverse_matrix = (arm.matrix_world @ arm.pose.bones[bone].matrix).inverted_safe()
    return con


def rounded_body(o, radius=None, segments=8, cell=0.125):
    """Replace a Studio body box with a clean rounded box and re-project its UVs.

    Why: a thin bevel (+ harden normals) on Studio's triangulated box reads as a flat panel set
    in a frame - the "double square" viewers spot on automated GFX. Subdivision on that topology
    pinches into ovals. A quad grid with a wide multi-segment bevel spreads the curvature, and
    each new polygon takes its UVs from the ONE Studio side it faces, clamped to that side's
    island (bevel texels repeat the face's edge colour instead of smearing across the atlas)."""
    from mathutils.bvhtree import BVHTree
    from mathutils.geometry import barycentric_transform
    src = o.data
    bm0 = bmesh.new(); bm0.from_mesh(src)
    bmesh.ops.triangulate(bm0, faces=list(bm0.faces))
    uv0 = bm0.loops.layers.uv.active
    sides = {}
    for f in bm0.faces:
        n = f.normal
        k = max(range(3), key=lambda i: abs(n[i]))
        key = (k, 1 if n[k] > 0 else -1)
        sides.setdefault(key, []).append(f)
    atlas = (1024, 1024)
    for m in src.materials:
        t = next((n for n in (m.node_tree.nodes if m and m.node_tree else []) if n.type == "TEX_IMAGE" and n.image), None)
        if t:
            atlas = tuple(t.image.size) if all(t.image.size) else atlas
            break
    du, dv = (1.5 / size for size in atlas)       # keep bilinear filtering off the neighbouring atlas region (gold edge lines)
    side_data = {}
    for key, fs in sides.items():
        verts = [v.co.copy() for f in fs for v in f.verts]
        tris = [(i * 3, i * 3 + 1, i * 3 + 2) for i in range(len(fs))]
        us = [l[uv0].uv for f in fs for l in f.loops]
        box = (min(u.x for u in us) + du, min(u.y for u in us) + dv, max(u.x for u in us) - du, max(u.y for u in us) - dv)
        side_data[key] = (BVHTree.FromPolygons(verts, tris), fs, box)
    pts = [v.co for v in bm0.verts]
    mn = Vector(map(min, *pts)); mx = Vector(map(max, *pts))
    dims, ctr = mx - mn, (mn + mx) / 2
    if radius is None:   # Roblox's own R6 chamfer is ~0.065: go well past it or it reads as raw export
        radius = 0.18 if sorted(dims)[1] > 1.5 else 0.15
    bm = bmesh.new()
    # Leave a full bevel width at both ends. A uniform grid lets clamp_overlap
    # shrink the bevel to one cell while the custom normals still assume r.
    r = min(radius, min(dims) * 0.3)
    flat = [d - 2 * r for d in dims]
    cuts = [max(1, round(d / cell)) for d in flat]
    bmesh.ops.create_cube(bm, size=1.0)
    for v in bm.verts:
        v.co = Vector((v.co.x * dims.x, v.co.y * dims.y, v.co.z * dims.z)) + ctr
    for axis in range(3):     # cut the box into a grid along each axis
        for i in range(1, cuts[axis]):
            t = mn[axis] + r + flat[axis] * i / cuts[axis]
            no = Vector((0, 0, 0)); no[axis] = 1
            bmesh.ops.bisect_plane(bm, geom=bm.verts[:] + bm.edges[:] + bm.faces[:], plane_co=no * t, plane_no=no)
    bmesh.ops.bevel(bm, geom=[e for e in bm.edges if e.calc_face_angle(0) > 0.5], offset=r, segments=segments,
                    profile=0.5, affect="EDGES", clamp_overlap=True)
    bm.normal_update()
    uv = bm.loops.layers.uv.new("UVMap")
    for f in bm.faces:
        n = f.normal
        k = max(range(3), key=lambda i: abs(n[i]))
        key = (k, 1 if n[k] > 0 else -1)
        if key not in side_data:
            continue
        tree, fs, box = side_data[key]
        for l in f.loops:
            loc, _, idx, _ = tree.find_nearest(l.vert.co)
            tf = fs[idx]
            a, b, c = (x.vert.co for x in tf.loops)
            ua, ub, uc = (Vector((*x[uv0].uv, 0)) for x in tf.loops)
            u = barycentric_transform(loc, a, b, c, ua, ub, uc)
            l[uv].uv = (min(max(u.x, box[0]), box[2]), min(max(u.y, box[1]), box[3]))
        f.smooth = True
    mats = list(src.materials)
    me = bpy.data.meshes.new(src.name + "_round")
    bm.to_mesh(me); bm.free(); bm0.free()
    # exact normals of the ideal rounded box: (v - nearest point of the box shrunk by r).
    # Flat faces get their face normal right up to the curve, and the curve starts tangent, so
    # there is no shading break at the boundary (averaged smooth normals drew a rectangle there
    # under rim lights).
    lo, hi = mn + Vector((r, r, r)), mx - Vector((r, r, r))
    vn = []
    for v in me.vertices:
        q = Vector((min(max(v.co[i], lo[i]), hi[i]) for i in range(3)))
        d = v.co - q
        vn.append(d.normalized() if d.length > 1e-6 else Vector((0, 0, 1)))
    me.normals_split_custom_set_from_vertices(vn)
    for m in mats:
        me.materials.append(m)
    o.data = me
    for m in list(o.modifiers):
        if m.name == "GFX_Bevel":
            o.modifiers.remove(m)
    return {"cuts": cuts, "radius": round(r, 3), "faces": len(me.polygons)}


def _body_material(mat, fabric=True):
    mat.use_nodes = True
    nt = mat.node_tree
    bsdf = next((n for n in nt.nodes if n.type == "BSDF_PRINCIPLED"), None)
    if bsdf is None:
        return
    for l in list(bsdf.inputs["Alpha"].links):
        nt.links.remove(l)
    bsdf.inputs["Alpha"].default_value = 1.0
    for n in nt.nodes:
        if n.type == "TEX_IMAGE":
            n.interpolation = "Linear"
            n.extension = "EXTEND"
    bsdf.inputs["Roughness"].default_value = 0.62
    if "Specular IOR Level" in bsdf.inputs:
        bsdf.inputs["Specular IOR Level"].default_value = 0.35
    if fabric and not any(n.name == "GFX_FabricBump" for n in nt.nodes):
        tc = nt.nodes.new("ShaderNodeTexCoord")
        noise = nt.nodes.new("ShaderNodeTexNoise")
        noise.name = "GFX_FabricNoise"
        noise.inputs["Scale"].default_value = 260.0
        noise.inputs["Detail"].default_value = 3.0
        bump = nt.nodes.new("ShaderNodeBump")
        bump.name = "GFX_FabricBump"
        bump.inputs["Strength"].default_value = 0.12
        bump.inputs["Distance"].default_value = 0.01
        nt.links.new(tc.outputs["Object"], noise.inputs["Vector"])
        nt.links.new(noise.outputs["Fac"], bump.inputs["Height"])
        nt.links.new(bump.outputs["Normal"], bsdf.inputs["Normal"])
        tc.location, noise.location, bump.location = (-900, -400), (-700, -400), (-450, -400)


def _accessory_material(mat):
    mat.use_nodes = True
    for n in mat.node_tree.nodes:
        if n.type == "TEX_IMAGE":
            n.interpolation = "Linear"
    bsdf = next((n for n in mat.node_tree.nodes if n.type == "BSDF_PRINCIPLED"), None)
    if bsdf:
        bsdf.inputs["Roughness"].default_value = 0.5


def set_legs_fk(fk=True):
    sc = bpy.context.scene
    for k in LEG_SWITCH:
        e = bpy.data.objects[k]
        e["IK/FK"] = 0.0 if fk else 1.0
        for f in (0, POSE_FRAME):
            e.keyframe_insert('["IK/FK"]', frame=f)


def build(username, rig=None, open_rig=True, save=True):
    rig = rig or rig_path()
    d = user_dir(username)
    exp = os.path.join(d, "export")
    obj_path = os.path.join(exp, f"gfx_{username}.obj")
    if not os.path.exists(obj_path):
        objs = [f for f in os.listdir(exp) if f.endswith(".obj")]
        if len(objs) != 1:
            raise SystemExit(f"no OBJ in {exp}")
        obj_path = os.path.join(exp, objs[0])
    if open_rig:
        bpy.ops.wm.open_mainfile(filepath=rig, load_ui=False)
    sc = bpy.context.scene
    sc.frame_set(0)
    ctrl, deform = bpy.data.objects[CTRL], bpy.data.objects[DEFORM]

    # hide the rig's own body meshes (all body-type variants). Their hide_render is DRIVEN
    # by the rig's BodyType setting, so setting it does nothing: exclude their collections.
    rig_body_colls = set()
    for o in bpy.data.objects:
        if o.type == "MESH" and any(c.type == "CHILD_OF" and c.target == deform for c in o.constraints):
            rig_body_colls.update(c.name for c in o.users_collection)

    def _exclude(lc):
        if lc.collection.name in rig_body_colls:
            lc.exclude = True
        for ch in lc.children:
            _exclude(ch)
    _exclude(bpy.context.view_layer.layer_collection)
    if "POVCamera" in bpy.data.objects:
        bpy.data.objects["POVCamera"].hide_render = True

    coll = bpy.data.collections.get(GFX_COLL) or bpy.data.collections.new(GFX_COLL)
    if coll.name not in sc.collection.children:
        sc.collection.children.link(coll)
    av = bpy.data.collections.new(f"GFX_Avatar_{username}")
    coll.children.link(av)

    before = set(bpy.data.objects)
    bpy.ops.wm.obj_import(filepath=obj_path, forward_axis="NEGATIVE_Z", up_axis="Y",
                          use_split_groups=True, use_split_objects=False)
    new = [o for o in bpy.data.objects if o not in before and o.type == "MESH"]
    bpy.context.view_layer.update()

    report = {"body": {}, "accessories": {}}
    for o in new:
        for c in list(o.users_collection):
            c.objects.unlink(o)
        av.objects.link(o)
        part = _match_part(o)
        if part:
            o.name = f"GFX_{part}"
            o["gfx_part"] = part
            _child_of(o, deform, part)
            if part != "Head":
                rounded_body(o)
            for m in o.data.materials:
                if m and not m.get("gfx_body"):
                    _body_material(m, fabric=(part != "Head"))
                    m["gfx_body"] = True
            report["body"][part] = o.name
        else:
            part = _nearest_part(o)
            o["gfx_accessory"] = part
            o["_rbx_rig_accessory"] = True
            _child_of(o, ctrl, ACCESSORY_BONE[part], name="RBX_R6_CHILD_OF")
            for m in o.data.materials:
                if m and not m.get("gfx_body"):
                    _accessory_material(m)
            report["accessories"][o.name] = part
    # a material shared between a body part and an accessory got the body treatment;
    # that is fine (opaque) except for alpha cards - give accessories their own copy
    for o in new:
        if "gfx_accessory" in o:
            for i, m in enumerate(o.data.materials):
                if m and m.get("gfx_body"):
                    c = m.copy()
                    del c["gfx_body"]
                    o.data.materials[i] = c
                    _restore_alpha(c)
    missing = [p for p in PARTS if p not in report["body"]]
    if missing:
        report["missing_body_parts"] = missing

    set_legs_fk(True)
    sc.frame_set(POSE_FRAME)
    sc["gfx_username"] = username
    if save:
        bpy.ops.wm.save_as_mainfile(filepath=os.path.join(d, "scene.blend"))
    report["scene"] = os.path.join(d, "scene.blend")
    return report


def _restore_alpha(mat):
    nt = mat.node_tree
    bsdf = next((n for n in nt.nodes if n.type == "BSDF_PRINCIPLED"), None)
    tex = next((n for n in nt.nodes if n.type == "TEX_IMAGE"), None)
    if bsdf and tex and not bsdf.inputs["Alpha"].links:
        nt.links.new(tex.outputs["Alpha"], bsdf.inputs["Alpha"])
    # an accessory material does not need the fabric bump
    for n in list(nt.nodes):
        if n.name.startswith("GFX_Fabric"):
            nt.nodes.remove(n)


if __name__ == "__main__":
    a = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    if not a:
        raise SystemExit("usage: -- <username> [--rig path]")
    rig = a[a.index("--rig") + 1] if "--rig" in a else rig_path()
    r = build(a[0], rig=rig, open_rig=(bpy.data.filepath != os.path.abspath(rig)))
    print("BUILD", r, flush=True)
