---
name: roblox-gfx
description: Create or revise Roblox GFX from reference images using Roblox Studio and Blender. Use for photos, screenshots, illustrations or sketches that guide a full scene, thumbnail, banner, portrait, transparent cutout or multi-character composition. Match the requested pose, framing, setting, lighting and visual style with editable assets. Also use for avatar posing, relighting and re-export. Never use AI-generated imagery.
---

# Reference-based Roblox GFX

## Start with the user's image

1. Identify what the user wants to borrow from each reference. A reference can guide the whole scene or just one element, such as the pose, lens, lighting or layout. Follow explicit changes over details in the image.
2. Read the shot before choosing a preset. Identify the aspect ratio, crop, subject placement, camera height, perspective, silhouettes, contact points, foreground and background layers, key light direction, color and contrast.
3. Choose the output from the request. For a complete scene, block out the camera, subjects, environment and props together in Blender. For an isolated avatar, use the transparent portrait workflow. Use the optional multi-avatar helper only when the shot calls for several characters.
4. Keep the original avatar appearance by default. Add faceless styling, bloom, type, logos or organized rows only when the reference or user calls for them. Examples never supply defaults for a different project.
5. Compare a direct camera preview to the reference. Correct framing and pose first, then lighting, materials and smaller details. Preserve approved choices across revisions. Follow the review gate below before the final render.

For full scenes and game thumbnails, read [Scene and thumbnail review](references/scene-review.md) before blocking. Apply the setting, physical placement, interaction and readability checks before sharing. Include a direct small render for game thumbnails.

For revisions, start from the latest editable scene, including live manual edits. Save a new version and change only the requested elements and necessary dependencies. Keep prior versions intact.

## Avatar wardrobe

- Reuse the matching Studio export with the original clothes and accessories. A reference uniform alone does not authorize changing the avatar. Never fabricate clothes or wearable overlays in Blender, paint over an atlas or hide the outfit under substitute geometry.
- When a wardrobe change is requested, find suitable real Roblox avatar items in the catalog. Verify the creator, asset ID, rig compatibility and permitted use. Equip them on a temporary avatar in Studio before exporting. Preserve unrelated items and record the changes in `SOURCES.md`.
- For a changed outfit, run the Studio helper in two stages. Apply verified IDs to the avatar description before creating the model and omit the deferred export block on the first call. Inspect the equipped model, then select and export that same model without rebuilding it. Use a fresh `GFX_OUTPUT` root for the new OBJ, MTL and textures so the original export survives. If the new look cannot be verified, retain the original and report the limitation.

## Mandatory avatar proportions

- Preserve the original Roblox proportions in every draft, preview and final. Treat the head, torso and each limb as rigid pieces. Never stretch, squash, resize, taper, bend or deform them, even off camera. Keep accessories at their original size. This applies to bones, IK stretch, object transforms, modifiers and mesh edits.
- Use Blender's Move gizmo arrows (G) and Rotate (R), or equivalent translations and rotations in scripts. Move parts independently as needed. Slight separation at the shoulders, hips or neck is fine, even when visible. Exact joint contact is optional. Use the pose and camera to match the reference.
- Before sharing, compare each part's local dimensions and evaluated scale with the original unposed build. Rotation changes the world bounding box. If a part was stretched, restore its original geometry and scale before repositioning it.

## Mandatory artwork rules

- Never use AI-generated or AI-edited imagery at any stage, including drafts, previews, textures, decals, skies, logos, effects, backgrounds and finals. Do not call image generators, inpainting, generative fill or AI upscalers. Importing or tracing generated artwork inside a scene does not make it acceptable.
- Create, arrange, light, render and composite artwork exclusively in Blender or Roblox Studio. Use editable geometry, native text, materials, shaders, lighting, particles, Studio UI and Blender compositor nodes. Use Blender for the final render when requested. Native compositing may combine verified Blender renders or Studio captures.
- Use references only for visual guidance. Never crop, paste, project or embed reference pixels into the artwork. Use the real Studio avatar export and its original textures. Verify the origin of imported models and their textures. Use native materials or rebuild questionable elements if provenance is unknown.
- Scripts may drive Blender through bpy or Studio through Luau, manage files and perform read-only validation. Never draw, assemble, retouch, resize, recolor or rewrite images with external apps, standalone code or pixel buffers, including Pillow, OpenCV, ImageMagick, NumPy pixel edits or canvas. This also applies to title cards and review sheets.
- Before sharing, check active materials, world, compositor, sequencer and linked or packed inputs. Verify the source of each visible image. Render or capture directly from the editable scene and deliver that unmodified output. Keep the source scene and state which app produced the result. If blocked, explain what is missing and stay within these tools.

> Paths and tools live in `LOCAL.md` next to this file (rig .blend, Blender app, output root).
> Read it first. If it is missing, copy `LOCAL.example.md` to `LOCAL.md` and ask the user for the
> paths (or use env vars `GFX_RIG`, `GFX_OUTPUT`).
>
> Needs: Blender 5.x (tested 5.3) with the Blender MCP add-on for live review, Roblox Studio with
> its MCP server, and the Aeresei R6 IK+FK rig (free, not bundled:
> https://devforum.roblox.com/t/r6-ik-fk-blender-rig-v25/3586405).

## Reuse models for environments and props

1. Break the reference into the subject, foreground, background and props. Check the workspace for matching Studio exports and existing scenes first. For missing pieces, look for free, human-made 3D models before building from scratch. Favor models that match the silhouette, scale and style from the render camera. Compare available models from the camera before building missing environment or prop details. Try another verified source when the first kit lacks a major asset.
2. Start with [Kenney](https://kenney.nl/assets) for Blender-compatible geometry, including the [Nature Kit](https://kenney.nl/assets/nature-kit) and [Racing Kit](https://kenney.nl/assets/racing-kit). Search the [Roblox Creator Store](https://create.roblox.com/store/models) for Studio models. Other verified sources are welcome. Tell the user which sites and models you plan to use before assembling the scene.
3. Verify the creator, license and texture provenance for each asset. Check permission for the intended render, modifications, export to Blender and sharing editable source files as applicable. A free listing alone does not establish those permissions. Skip unclear assets. Import geometry without running third-party scripts. Replace unverified textures with native materials.
4. Arrange, rescale, recolor and light environment and prop geometry in Blender or Studio. Keep it editable in named collections or folders. Compare a direct camera render against the reference for framing, contact, occlusion and depth. Keep the review and approval steps.
5. Save `SOURCES.md` beside the scene with creator, source links, asset filenames or IDs, license evidence, required credits and changes. Include required attribution with delivery. Distinguish models actually used from sites only searched. Provide the direct PNG and editable scene when permitted.

For full scenes, compose all subjects, props and scenery in one editable scene.
Use its camera and native render settings. The avatar helper below handles one
character at a time and assumes a transparent cutout. Reuse a verified matching
OBJ, MTL and textures when available unless the user requests a fresh export.
Skip step 1 in that case. For a complete scene, use its own render command
after approval and verify framing and source inputs instead of transparent corners.

## Pipeline (per character)

Outputs: `<output root>/<username>/` -> `export/` (OBJ, MTL, atlas PNG), `scene.blend`,
`preview_NN.png` (direct Blender output), `final.png`.

1. **Studio: build + export. MCP only - never computer control.** The user fills in the
   save dialog; you wait.
   - Start the watcher FIRST, in the background (Bash `run_in_background`), so its start
     time predates the save:
     `python3 scripts/wait_for_export.py --timeout 900`
     It waits for any new `.obj` (+ its `.mtl`) to finish writing in Documents, Desktop,
     Downloads or the output root (a few folders deep; add `--dir PATH` for elsewhere)
     and prints `EXPORT_OBJ <path>`.
   - For wardrobe changes follow [Avatar wardrobe](#avatar-wardrobe). For the original outfit, run `scripts/studio_load_avatar.luau` with `execute_luau` (Edit) after replacing
     `USERNAME`. It builds the R6 model with HumanoidRootPart at (0,3,0), strips package
     meshes, selects it and calls `PluginManager():ExportSelection()` deferred. Studio's
     save dialog opens.
   - Tell the user, then **stop and wait**: "The Export Selection dialog is open in
     Studio - type a name (suggestion `gfx_<username>.obj`), pick a folder (suggestion
     `<output root>/<username>/export/`), press Save." Do not poll, take screenshots or
     touch the dialog. The watcher finishing (or the user saying where they saved it)
     is your signal. On TIMEOUT, ask the user for the path.
   - `python3 scripts/collect_export.py <username> <EXPORT_OBJ path>` moves the OBJ,
     its .mtl and the textures the .mtl names (generic names like `Handle1_diff.png`,
     overwritten by the next export into the same folder) into `export/` as
     `gfx_<username>.obj`.
2. **Build the scene** (headless, ~1 s):
   ```
   "<Blender>" -b --disable-autoexec --python-exit-code 1 --python scripts/gfx_cli.py -- build <username> save
   ```
   Opens the rig, hides the rig's own body meshes, imports the OBJ split by group, binds
   the six Studio body parts to the deform bones, attaches accessories to the nearest
   part's control bone, rounds the torso and limbs, and sets legs to FK. Check the printed report: all six body
   parts found, each accessory on a sensible part.
   - For old scenes with a thin inner rectangle, rebuild from the original export in a
     separate output directory. Copy the export folder there under the username and set
     `GFX_OUTPUT` to the new root. Reapply the pose and lighting. Rendering an existing
     scene keeps its old geometry. Preserve manual edits in the original file.
3. **Pose from the reference.** Look at the reference, write `gfx/<username>/pose.json`
   (schema in `scripts/pose.py`; examples `presets/pose-*.json`), including a `"camera"`
   block matched to the reference angle. Render, compare side by side with the
   reference, correct, repeat. Treat test renders as internal checks unless the user asks to see them.
   ```
   ... gfx_cli.py -- pose <path|preset> lights studio-warm preview save
   ```
   Run against the scene: put `"<.../scene.blend>"` right after `-b`, and drop `build`.
4. **Cheat to camera** (see section below): `audit`, add `"cheats"` to pose.json, preview +
   `witness`, inspect the direct main and orbit renders separately. Intentional joint gaps are advisory and need no approval. Resolve other flags or get user acceptance.
5. **Look + lights** (two axes): `look <name>` = engine, colour management, materials, shadow
   type, compositor post and a default light rig (`presets/look-*.json`): `matte` (default,
   = v1), `cartoony`, `shiny`, `semi-realistic`, `realistic`, `toon`. Then optionally `lights <rig>` to
   change only the light mood: `studio-warm`, `poster-red-rim`, `poster-blue-rim`,
   `strip-gloss`, `hdri-soft`, `hdri-outdoor`, `toon-key`. `lights` alone (no look) still sets
   materials like v1. `noshadow` drops the shadow.
6. **Review gate - STOP.** Resolve visible mistakes and verify inputs before presenting the preview. Protect unsaved edits before opening another file. Open the scene in the user's Blender (MCP:
   `bpy.ops.wm.open_mainfile(filepath=...)`), send the preview, and wait. The user may
   tweak bones/lights/camera by hand or ask in chat.
7. **Final** only when the user says so. From the MCP in the LIVE scene (keeps their edits):
   ```python
   import sys; sys.path.insert(0, "<skill>/scripts")
   import importlib, render; importlib.reload(render)
   result = render.final()        # locks the on-screen pose into keys first
   ```
   Report `check`: `ok` needs RGBA, corner alpha 0, silhouette clear of the frame
   edges (projected meshes), every accessory bound. Send `final.png`.

From the MCP every module works on the live file the same way (`pose.apply_pose`,
`light_presets.apply`, `camera.setup`, `render.preview`). Prefer the live path once the
user is reviewing, so what they see is what renders.

## Optional multi-avatar scenes

Run `roster` in a separate headless Blender process for multiple avatars in one editable scene. Open its saved scene for live review. Start from [roster-example.json](presets/roster-example.json). Collect or reuse one verified Studio export per username under the same output root. Keep every player's OBJ, MTL and atlas files together in their own export folder. Do not merge folders with colliding Handle filenames.

```bash
blender -b --factory-startup --disable-autoexec --python-exit-code 1 \
  --python scripts/gfx_cli.py -- roster cast.json preview save
```

- Set a fresh output `name`. The builder refuses to overwrite an existing roster scene. It poses each rig separately and copies the posed parts and packed materials into named collections in `<output root>/<name>/scene.blend`. The resulting roster uses rigid meshes parented to player empties. Use the source pose to change joint angles, or move and rotate the editable parts directly. No live armatures are carried into the roster.
- List `players` in screen order. Optional `position` is [X,Y,Z] in studs. Positive X moves left in the default camera, positive Y moves toward the lens and Z raises the player. Omit positions for an evenly spaced row. For two rows, lift the back row and bring the front row forward. Choose each `pose` by preset name, inline pose object or JSON path relative to the manifest. The roster uses one top-level camera, look and light rig. Individual pose cameras and cheats are ignored.
- Review all heads for overlaps, hidden features and stray accessories. Check the output of `audit` for rigid dimensions and scale, and inspect the camera from the side. Add typography, logos and scenery separately in Blender when requested. Use the scene's own render settings for full scenes. The CLI preview and final helpers produce transparent cutouts.
- To revise a saved group scene, open its scene and use `glow subtle preview save`, for example. Avoid running `roster` again over user edits. Follow the same approval gate as a portrait.

### Faceless controls

For a single player run `build USER pose confident look matte faceless glow subtle preview save`. Apply `faceless` after material and light setup. For a multi-avatar scene set `faceless` globally or override it per player. Default is false. Keep hair, eyewear and hats. The head gets a separate material and the Studio atlas stays intact.

Use `faceless options.json` or a player's `faceless` object for special cases. Example options are `{"hide":["Handle4"],"reverse":true,"skin":[0.72,0.42,0.25]}`. All three keys are optional. Inspect each export first. Hide only verified face overlays by exact object name from the build report. Never reuse these example IDs blindly. For sculpted expressions, `reverse` turns only the head 180 degrees beneath the accessories. Confirm the back is blank and the silhouette still fits. Supply linear RGB in [0,1] if automatic skin sampling misses. Start from the original export to restore a face or change the baked roster settings.

### Glow controls

Use `glow off|subtle|medium|strong` or a strength from 0 to 1 after choosing the look. Omit it for the preset default. The roster accepts the same values in `glow`. For live review run `looks.glow("subtle")` on the skill's compositor. This rebuilds the skill post nodes while retaining the preset grade, vignette and outline. Preserve manually edited node trees separately. Inspect faces, text contrast, edge glow and corner transparency before approval.

## Cheat to camera (scripts/cheat.py)

Judge the pose from the render camera while preserving the original proportions.
Keep intentional joint offsets. Check for distracting intersections and unintended floating.
Apply pose.json adjustments after camera setup, then refit the framing. The CLI `preview` does camera -> cheats -> refit -> audit -> render.

```json
"cheats": [{"op": "unforeshorten", "part": "right_arm", "amount": 0.5},
           {"op": "screen_move", "part": "right_arm", "y": -0.15},
           {"op": "slide", "part": "left_arm", "depth": 0.4}]
```
Parts: `head torso right_arm left_arm right_leg left_leg prop:<object>`.

| op | params | use |
|---|---|---|
| `slide` | `k` or `depth` | translate avatar parts in depth at fixed physical size. Props retain size compensation |
| `toward` | `studs` | same spot, bigger: forced-perspective fist/foot/prop at the lens |
| `screen_move` | `x`,`y` studs | open negative space, fix tangents |
| `screen_rotate` | `deg` | change the 2D angle only |
| `unforeshorten` | `amount` 0..1 | limb aimed at the lens reads as a stub: tip it toward the picture plane |
| `face_camera` | `deg` | box seen edge-on: turn a face to camera |
| `scale` | `s` | separate props only. Forbidden for avatar parts and accessories |
| `reattach` | - | put a moved joint back on its socket's ray (gap hidden) |

`cheat.audit()` flags with measured values + suggested ops: `foreshortening` (screen/true
length < 0.55), `joint_gap` (> 3 px and visible), `visible_clip`, `face` (< 60% visible),
`merged_limb` (> 70% inside the torso silhouette), `tangent` (edges 0-4 px apart), `twinning`,
`prop_size` (< 0.6 of head height). `render.witness()` = main view | 75 deg orbit (shows the
cheat off-camera); `render.silhouette()` = 150 px black mask (icon read).
For foreshortening, rotate the limb toward the picture plane or change the camera.
Check contact shadows after moving parts. Use reattach only when it improves the pose.
Lens: 85-135 mm flattens depth (slides invisible, safest for heavy cheats); 24-35 mm close and
low exaggerates near parts by itself; 50-70 mm neutral. Camera extras: `focus` (`bbox`/`head`/
`chest`), `dof` `{"fstop": 2.8, "focus": "head"}` (off by default: blur halos alpha edges).

## Looks (scripts/looks.py)

| look | engine / view | surface | shadow | post |
|---|---|---|---|---|
| matte | Cycles, AgX MHC | rough 0.9, spec 0.15 | catcher | - |
| cartoony | Cycles, AgX Punchy +0.15 EV | rough 0.55, spec 0.35 | catcher | saturation 1.15, light bloom |
| shiny | Cycles, AgX Punchy | rough 0.35, coat 0.8 @ 0.05 | catcher | light bloom |
| semi-realistic | Cycles, AgX Base | rough 0.75, skin SSS 0.15, sheen 0.08 | blob | bloom, warm grade, vignette |
| realistic | Cycles, AgX Base | rough 0.8, skin SSS 0.25, sheen 0.1, bump 0.15 | blob | vignette |
| toon | Eevee, Standard | 3 flat bands (Shader to RGB) | blob | 4 px sticker outline |

Skin SSS uses a skin mask: the head atlas colour under the head's top faces, matched per texel
(one atlas holds skin and clothes). Post is built in `scene.compositing_node_group`; bloom
alpha = max(alpha, glow) so glow survives on the transparent PNG; outline px scales with the
render size.

## Pose spec cheat sheet (degrees; front = +Y, character's right = +X)

| group | keys |
|---|---|
| root (whole body) | `turn` (+ toward its left), `lean_back`, `lean_left`, `offset` [x,y,z] |
| torso (pivots at hips) | `lean_back`, `turn_left`, `lean_left` |
| chest | `fwd`, `side` (studs; 0.5 ~ 18 deg) |
| head | `look_up`, `turn_left`, `tilt_left` |
| right_arm / left_arm | `forward` (raise in front), `out` (raise sideways), `twist` |
| right_leg / left_leg | `forward` (kick forward), `out` (spread), `twist` |
| raw | `{"Bone": {"rot": [x,y,z], "loc": [...]}}` bone-local escape hatch |

Arm `forward: 90` = pointing straight ahead; `forward: 170, out: 10` = arm up beside the
head (hand near the ear, as in a "gun up" pose). Angles compound X->Y->Z.
Camera: `yaw` (+ orbits toward its right), `pitch` (+ looks down), `lens`, `aspect`
(portrait/square/landscape), `margin` (1.15), `roll`.

## Rig facts (measured 2026-12-18, Aeresei R6 IK+FK v2.5, Blender 4.5 and 5.3 identical)

- Two armatures: **pose `__PrimaryArmature`**, never `InternalArmature` (slave, constraint-driven).
- Working controls: `MasterControl`, `LowerTorso-FK`, `UpperTorso-IKTarget` (loc only),
  `Head`, `RightArm_FK`/`LeftArm_FK`, `RightLeg_FK`/`LeftLeg_FK` (only with legs in FK),
  leg IK targets. **Inert:** `Spine`, `Torso_FK`, `UpperTorso-IKTarget` rotation,
  leg FK bones while legs are in IK.
- IK/FK switches are custom props on the settings EMPTIES (`Right Leg`, `Left Leg`,
  `Right Arm`, ...: `"IK/FK"`, 0.0 = FK). Ships arms FK, legs IK. build_scene sets legs
  FK and keys it.
- `ArmatureAction` (289 F-curves, rest at frame 0) overwrites un-keyed poses at render.
  The GFX pose is keyed at **frame 1**; `render` re-keys the on-screen pose first.
- Rig body meshes' `hide_render` is **driven** by the BodyType setting: exclude their
  collections instead (build_scene does).
- Embedded scripts (RigBootstrap/Events/Utilities/Settings/Selector) were reviewed:
  UI panels, appearance save/load to the Blender config dir, sync handlers. No network,
  no subprocess. They load fine in 5.3. No "Cautioned" add-on is referenced.

## Traps found building this

1. **Studio packs body, face, clothing and accessories into ONE atlas whose layout
   changes per avatar.** The rig's "Choose Rig Texture" only fits the atlas it was made
   with. Use Studio's own body meshes (their UVs match) bound to the rig's bones.
2. **The "double square" giveaway.** Roblox's own R6 meshes are a flat box with a ~0.065-stud
   45 deg chamfer and hardened normals: a flat panel in a thin frame. Copying that (thin bevel +
   harden normals) reads as a raw export, and viewers spot it as automated. Subdivision on
   Studio's triangulated boxes pinches into ovals. `build_scene.rounded_body` rebuilds each body
   box as a quad grid with a wide 8-segment bevel (0.15 limbs, 0.18 torso), sets EXACT normals of
   the ideal rounded box (averaged smooth normals drew an inner rectangle under rim lights), and
   re-projects UVs per side, clamped 1.5 texels inside each island (or edge lines bleed in from
   the atlas neighbour). Reserve the bevel width before spacing grid cuts. Otherwise
   Blender clamps the bevel to one cell and the normals draw an inset frame. Inspect the
   chest and arms under rim light. If a line remains, compare with a plain material on a
   temporary copy to distinguish shading from painted shirt borders.
3. **Gloss kills the look.** The references are matte soft plastic. Roughness ~0.9,
   Specular IOR Level ~0.15, big soft area lights, AgX Medium High Contrast. Small hard
   rims + roughness 0.6 + High Contrast read as shiny vinyl.
4. Rim lights behind the character cast long shadows TOWARD the camera: a grey haze over
   the whole floor of the PNG. Only the key casts shadows.
5. A big shadow-catcher plane leaves the corners semi-opaque (world occlusion + noise).
   Use a disk sized to stay in frame (min 2.4 studs). If alpha checks fail, adjust the
   catcher or use native compositor nodes and render again. Never rewrite the PNG.
6. Area lights are visible to camera rays by default; a big one near the frame edge
   puts faint alpha down a whole edge. Lights get `visible_camera = False`.
7. Judge "nothing cropped" from the projected meshes, not alpha: the contact shadow may
   legitimately reach the frame.
8. First Cycles render on a machine compiles Metal kernels (~2 min); later ones take seconds.
9. Relative render paths resolve against the .blend: everything uses absolute paths.
10. Keep FK, Positioner, Head and mesh scales at their original values. Replace any legacy
    avatar scale operations with translations or rotations before applying a saved pose.
11. Copying a scene.blend elsewhere loses its relative texture paths (magenta avatar): copy
    `export/` beside it.
12. HDRI worlds make the Cycles shadow catcher show a hard grey disk (world occlusion): HDRI
    looks use the `blob` shadow. Eevee ignores catchers too; the blob material must be BLENDED
    (DITHERED is noisy).
13. Blender 5.x compositor: vector sockets are 2D, Glare/SetAlpha modes are menu inputs, math
    and mix are `ShaderNodeMath`/`ShaderNodeMix`, the tree is a node group.
