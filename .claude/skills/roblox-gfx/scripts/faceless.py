"""Replace just the head material. Never edit a shared Studio atlas."""

import math

import bpy
from mathutils import Matrix
import looks


def apply(options=True, objects=None):
    """Run on an individual rig before assembling a group."""
    if options is False:
        return {}
    cfg = {} if options is True else options
    if not isinstance(cfg, dict) or set(cfg) - {"hide", "skin", "reverse"}:
        raise ValueError("faceless expects a boolean or hide, skin and reverse options")
    objects = list(bpy.context.scene.objects if objects is None else objects)
    heads = [o for o in objects if o.get("gfx_part") == "Head"]
    if len(heads) != 1:
        raise ValueError("Apply faceless to one prepared player at a time")
    head = heads[0]
    accessories = {o.name: o for o in objects if o.get("gfx_accessory") == "Head"}
    hide = cfg.get("hide", [])
    if not isinstance(hide, list) or set(hide) - accessories.keys():
        raise ValueError(f"Choose head accessories from {list(accessories)}")
    if not head.get("gfx_faceless"):
        rgb = cfg.get("skin")
        if rgb is None:
            rgb = looks.skin_rgb()
        if rgb is None or len(rgb) != 3 or not all(0 <= v <= 1 for v in rgb):
            raise ValueError("Supply skin as three linear RGB values in [0, 1]")
        mat = bpy.data.materials.new("GFX_Faceless")
        mat.use_nodes = True
        mat.diffuse_color = (*rgb, 1)
        shader = mat.node_tree.nodes.get("Principled BSDF")
        shader.inputs["Base Color"].default_value = (*rgb, 1)
        shader.inputs["Roughness"].default_value = 0.75
        shader.inputs["Specular IOR Level"].default_value = 0.3
        mat["gfx_body"] = True
        for slot in head.material_slots:
            slot.link = "OBJECT"
            slot.material = mat
        head["gfx_faceless"] = True
    if cfg.get("reverse", False) and not head.get("gfx_reversed"):
        # Studio head geometry is centered on the vertical rest axis.
        head.matrix_basis = Matrix.Rotation(math.pi, 4, "Z") @ head.matrix_basis
        head["gfx_reversed"] = True
    for name in hide:
        accessories[name].hide_render = accessories[name].hide_viewport = True
    return {
        "skin": list(head.active_material.diffuse_color[:3]),
        "hidden": hide,
        "head_accessories": list(accessories),
        "reverse": bool(head.get("gfx_reversed")),
    }
