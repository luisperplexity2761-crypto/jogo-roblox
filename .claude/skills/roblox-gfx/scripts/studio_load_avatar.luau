-- roblox-gfx: build a user's avatar as an R6 model at the origin, select it, and open
-- Studio's Export Selection dialog. Run through the Studio MCP `execute_luau` (Edit).
-- Replace USERNAME below (and KEEP_PACKAGE if you want package body meshes).
-- The USER fills in the save dialog (name + folder); Claude never touches it. Start
-- wait_for_export.py in the background BEFORE running this, so it sees the new file.
--
-- Measured 2026-12-18:
--  * execute_luau has no `plugin` global, but PluginManager():ExportSelection() works and
--    opens the macOS "Export Selection" save sheet. It must be called deferred, or the
--    MCP call blocks until the dialog closes.
--  * The export keeps WORLD coordinates, so the model is placed with HumanoidRootPart at
--    (0,3,0): feet on y=0, which lands exactly on the Blender rig's rest pose.
--  * An R6 model's pivot is NOT its root (it sits 1.5 studs higher), so place by the root.
--  * CharacterMesh (package bodies) are removed by default: the rig is blocky R6.

local USERNAME = "USERNAME"
local KEEP_PACKAGE = false

local Players = game:GetService("Players")
local Selection = game:GetService("Selection")

local old = workspace:FindFirstChild("GFX_" .. USERNAME)
if old then old:Destroy() end

local userId = Players:GetUserIdFromNameAsync(USERNAME)
local desc = Players:GetHumanoidDescriptionFromUserId(userId)
local m = Players:CreateHumanoidModelFromDescription(desc, Enum.HumanoidRigType.R6)
m.Name = "GFX_" .. USERNAME
local hrp = m:WaitForChild("HumanoidRootPart")
m:PivotTo(CFrame.new(0, 3, 0) * hrp.CFrame:ToObjectSpace(m:GetPivot()))
m.Parent = workspace

if not KEEP_PACKAGE then
	for _, c in m:GetChildren() do
		if c:IsA("CharacterMesh") then c:Destroy() end
	end
end
-- the animate script / sounds are irrelevant to a static export
for _, d in m:GetDescendants() do
	if d:IsA("Script") or d:IsA("LocalScript") then d:Destroy() end
end

local accessories = {}
for _, a in m:GetChildren() do
	if a:IsA("Accessory") then table.insert(accessories, a.Name) end
end

Selection:Set({ m })
task.defer(function()
	local ok, err = pcall(function() PluginManager():ExportSelection() end)
	print("GFX_EXPORT_CALL", ok, err)
end)

return {
	userId = userId,
	accessories = accessories,
	suggested_name = "gfx_" .. USERNAME .. ".obj",
	note = "Save dialog is open in Studio: the user types any name, picks any folder, presses Save",
}
