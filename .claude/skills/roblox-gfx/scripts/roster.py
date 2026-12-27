"""Assemble individually posed Studio avatars into one editable Blender scene."""

import json
import re
from pathlib import Path
from tempfile import TemporaryDirectory

import bpy
from mathutils import Vector

import build_scene
import camera
import faceless
import light_presets
import looks
import pose
from gfx_common import PARTS, gfx_root


def _members():
    return [
        o for o in bpy.context.scene.objects if "gfx_part" in o or "gfx_accessory" in o
    ]


def check():
    bpy.context.view_layer.update()
    dg = bpy.context.evaluated_depsgraph_get()
    objects = _members()
    for obj in objects:
        ev = obj.evaluated_get(dg)
        bounds = [x for v in ev.bound_box for x in v]
        if (
            max(abs(x - y) for x, y in zip(bounds, obj["gfx_bounds"])) > 1e-4
            or (ev.matrix_world.to_scale() - Vector(obj["gfx_scale"])).length > 1e-4
        ):
            raise ValueError(f"Changed proportions on {obj.name}")
    return {"rigid_parts_checked": len(objects)}


def _snapshot(player, look, path):
    # Isolate rigs so identical bone names, materials and skin caches cannot collide.
    user = player["username"]
    report = build_scene.build(user, save=False)
    if report.get("missing_body_parts"):
        raise ValueError(f"{user}: {report}")
    bpy.context.view_layer.update()
    objects = _members()
    for obj in objects:
        obj["gfx_bounds"] = [x for v in obj.bound_box for x in v]
        obj["gfx_scale"] = list(obj.matrix_world.to_scale())
    pose.apply_pose(player.get("pose", {}))
    looks.materials(look.get("materials"), look.get("toon"))
    report["faceless"] = faceless.apply(player["faceless"], objects)
    check()
    collection = bpy.data.collections.new("Player")
    root = bpy.data.objects.new("Player root", None)
    collection.objects.link(root)
    bodies = {}
    copies = []
    for obj in objects:
        copy = bpy.data.objects.new(obj.name + " posed", obj.data.copy())
        collection.objects.link(copy)
        for key in ("gfx_part", "gfx_accessory", "gfx_bounds", "gfx_scale"):
            if key in obj:
                copy[key] = obj[key]
        for index, slot in enumerate(obj.material_slots):
            copy.data.materials[index] = slot.material
            for node in slot.material.node_tree.nodes:
                if (
                    node.type == "TEX_IMAGE"
                    and node.image
                    and not node.image.packed_file
                ):
                    node.image.pack()
        copy.hide_render = copy.hide_viewport = obj.hide_render
        if "gfx_part" in obj:
            bodies[obj["gfx_part"]] = copy
        copies.append((copy, obj.matrix_world.copy()))
    if set(bodies) != set(PARTS):
        raise ValueError(f"Incomplete body for {user}")
    matrices = dict(copies)
    for copy, matrix in copies:
        parent = bodies[copy["gfx_accessory"]] if "gfx_accessory" in copy else root
        copy.parent = parent
        copy.matrix_basis = (
            matrices[parent].inverted() @ matrix if parent != root else matrix
        )
    bpy.data.libraries.write(str(path), {collection})
    report.pop("scene", None)
    return report


def build(filename):
    if not bpy.app.background:
        raise RuntimeError(
            "Build rosters in a separate background process to preserve live edits"
        )
    path = Path(filename).resolve()
    spec = json.loads(path.read_text())
    players = spec["players"]
    name = spec["name"]
    if (
        not re.fullmatch(r"[A-Za-z0-9_-]+", name)
        or not isinstance(players, list)
        or not players
    ):
        raise ValueError("Provide a simple output name and at least one player")
    output = Path(gfx_root()).resolve() / name / "scene.blend"
    if output.exists():
        raise FileExistsError(f"Choose a new roster name to preserve {output}")
    look_name = spec.get("look", "semi-realistic")
    look = looks.load(look_name)
    for player in players:
        user = player["username"]
        if not re.fullmatch(r"[A-Za-z0-9_]+", user) or user.lower() == name.lower():
            raise ValueError(f"Invalid or conflicting username: {user}")
        directory = Path(gfx_root()) / user / "export"
        if not list(directory.glob("*.obj")) or not list(directory.glob("*.mtl")):
            raise FileNotFoundError(f"Missing Studio OBJ or MTL in {directory}")
        for mtl in directory.glob("*.mtl"):
            for line in mtl.read_text().splitlines():
                if (
                    line.startswith("map_")
                    and not (directory / line.split(maxsplit=1)[1]).is_file()
                ):
                    raise FileNotFoundError(f"Missing texture in {mtl}: {line}")
        player.setdefault("faceless", spec.get("faceless", False))
        preset = player.get("pose")
        if isinstance(preset, str) and preset.endswith(".json"):
            player["pose"] = str(path.parent / preset)
    reports = []
    with TemporaryDirectory() as tmp:
        paths = [Path(tmp) / f"{i}.blend" for i in range(len(players))]
        for player, file in zip(players, paths):
            reports.append(_snapshot(player, look, file))
        bpy.ops.wm.read_factory_settings(use_empty=True)
        sc = bpy.context.scene
        sc["gfx_roster"] = json.dumps(spec)
        sc["gfx_username"] = name
        for i, (player, file) in enumerate(zip(players, paths)):
            with bpy.data.libraries.load(str(file), link=False) as (src, dst):
                dst.collections = [src.collections[0]]
            group = dst.collections[0]
            group.name = f"{i + 1:02d} {player['username']}"
            sc.collection.children.link(group)
            root = next(o for o in group.objects if o.type == "EMPTY")
            root.name = group.name
            x = ((len(players) - 1) / 2 - i) * 4.6
            root.location = player.get("position", [x, 0, 0])
    check()
    sc["gfx_look"] = look_name
    sc["gfx_shadow"] = "none"
    sc.render.engine = look["engine"]
    sc["gfx_engine"] = sc.render.engine
    sc.render.film_transparent = True
    sc.view_settings.view_transform = look["color"]["view"]
    sc.view_settings.look = look["color"].get("look", "None")
    sc.view_settings.exposure = look["color"].get("exposure", 0)
    lights = light_presets.apply(
        spec.get("lights", "studio-warm"), shadow_catcher=False
    )
    mn, mx = light_presets.character_bounds()
    factor = max(1, (mx.x - mn.x) / 8)
    center = Vector(lights["target"])
    for key in lights["lights"]:
        lamp = sc.objects[key]
        lamp.location = center + (lamp.location - center) * factor
        lamp.data.energy *= factor**2
        if lamp.data.type == "AREA":
            lamp.data.size *= factor
            lamp.data.size_y *= factor
    camera.setup(
        **{"aspect": "landscape", "pitch": 3, "lens": 90, **spec.get("camera", {})}
    )
    sc["gfx_post"] = json.dumps(look.get("post", {}))
    if "glow" in spec:
        looks.glow(spec["glow"])
    else:
        looks.post_setup()
    output.parent.mkdir(parents=True, exist_ok=True)
    bpy.ops.wm.save_as_mainfile(filepath=str(output))
    return {"scene": str(output), "players": reports}
