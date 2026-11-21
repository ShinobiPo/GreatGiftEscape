--!strict
-- Paste the entire file into the Command Bar in the marked GGE dev place in Edit mode.
local RunService = game:GetService("RunService")
local world = game:GetService("Workspace")

assert(
	RunService:IsStudio() and not RunService:IsRunning()
		and world:GetAttribute("GGE_DevPlace") == true and game.PlaceId ~= 70715757226964,
	"[GGE:VillageBuilder] Run only in Edit mode in the marked Gift Escape dev place."
)

local OWNER_ATTRIBUTE = "GGE_GeneratedBy"
local OWNER_VALUE = "GreatGiftEscape.VillageBuilder"
local rootClasses: { [string]: string } = {
	Village = "Folder",
	PresentSpawns = "Folder",
	Sleigh = "Model",
	VillainSpawn = "Part",
	LobbySpawn = "SpawnLocation",
}

-- Check every root before changing Workspace, including duplicate names and
-- unowned descendants (for example, a hand-placed prop within a generated folder).
local previous: { [string]: Instance } = {}
for _, child in world:GetChildren() do
	local expectedClass = rootClasses[child.Name]
	if expectedClass then
		assert(
			not previous[child.Name] and child.ClassName == expectedClass
				and child:GetAttribute(OWNER_ATTRIBUTE) == OWNER_VALUE,
			"[GGE:VillageBuilder] Refusing to replace conflicting Workspace object " .. child.Name
		)
		for _, descendant in child:GetDescendants() do
			assert(
				descendant:GetAttribute(OWNER_ATTRIBUTE) == OWNER_VALUE,
				"[GGE:VillageBuilder] Refusing to remove unowned object " .. descendant:GetFullName()
			)
		end
		previous[child.Name] = child
	end
end

local function identify(instance: Instance, name: string)
	instance.Name = name
	instance:SetAttribute(OWNER_ATTRIBUTE, OWNER_VALUE)
end

local function part(parent: Instance?, name: string, size: Vector3, position: Vector3, color: Color3): Part
	local block = Instance.new("Part")
	identify(block, name)
	block.Anchored = true
	block.Size = size
	block.Position = position
	block.Color = color
	block.Parent = parent
	return block
end

local function makeMarker(block: Part)
	block.Transparency = 1
	block.CanCollide = false
	block.CanTouch = false
	block.CanQuery = false
end

local snow = Color3.fromRGB(228, 241, 249)
local ice = Color3.fromRGB(160, 198, 216)
local red = Color3.fromRGB(173, 53, 65)
local green = Color3.fromRGB(39, 112, 91)
local gold = Color3.fromRGB(242, 191, 69)

-- Build detached so the existing map stays intact until all replacements are ready.
local village = Instance.new("Folder")
identify(village, "Village")

local halfWidth, halfDepth = 88, 72
local wallHeight, gateWidth = 10, 20
part(village, "Snowfield", Vector3.new(2 * halfWidth, 2, 2 * halfDepth), Vector3.new(0, -1, 0), snow)
part(village, "NorthWall", Vector3.new(2 * halfWidth, wallHeight, 2), Vector3.new(0, wallHeight / 2, -halfDepth + 1), ice)
for _, side in { -1, 1 } do
	local label = if side == -1 then "West" else "East"
	part(village, label .. "Wall", Vector3.new(2, wallHeight, 2 * halfDepth), Vector3.new(side * (halfWidth - 1), wallHeight / 2, 0), ice)

	local southWidth = halfWidth - gateWidth / 2
	part(village, "South" .. label .. "Wall", Vector3.new(southWidth, wallHeight, 2), Vector3.new(side * (halfWidth - southWidth / 2), wallHeight / 2, halfDepth - 1), ice)
end

part(village, "LobbyWalkway", Vector3.new(gateWidth, 2, 24), Vector3.new(0, -1, 84), ice)
part(village, "LobbyPlatform", Vector3.new(36, 2, 24), Vector3.new(0, -1, 108), snow)

-- Closed cabins sit between the marker rows, leaving streets open on all sides.
for _, x in { -36, 36 } do
	for _, z in { -36, 12, 36 } do
		local name = string.format("Cabin_%d_%d", x, z)
		local color = if x < 0 then red else green
		part(village, name, Vector3.new(12, 9, 12), Vector3.new(x, 4.5, z), color)
		part(village, name .. "_SnowCap", Vector3.new(13, 1, 13), Vector3.new(x, 9.5, z), snow)
	end
end

local presentSpawns = Instance.new("Folder")
identify(presentSpawns, "PresentSpawns")
local spawnColumns, spawnRows = 8, 5
for row = 1, spawnRows do
	for column = 1, spawnColumns do
		local index = (row - 1) * spawnColumns + column
		local x = (column - (spawnColumns + 1) / 2) * 18
		local z = (row - (spawnRows + 1) / 2) * 24
		local marker = part(presentSpawns, string.format("PresentSpawn_%02d", index), Vector3.one, Vector3.new(x, 0.5, z), snow)
		makeMarker(marker)
	end
end

local sleigh = Instance.new("Model")
identify(sleigh, "Sleigh")
part(sleigh, "Body", Vector3.new(16, 3, 6), Vector3.new(0, 2, -65), red)
part(sleigh, "Backrest", Vector3.new(16, 3, 1), Vector3.new(0, 5, -67.5), red)
for _, x in { -6, 6 } do
	local name = if x < 0 then "LeftRunner" else "RightRunner"
	part(sleigh, name, Vector3.new(1.5, 0.5, 8), Vector3.new(x, 0.25, -65), gold)
end
local bankZone = part(sleigh, "BankZone", Vector3.new(14, 0.2, 6), Vector3.new(0, 0.1, -57), gold)
bankZone.Material = Enum.Material.Neon
bankZone.CanCollide = false

local villainSpawn = part(nil, "VillainSpawn", Vector3.one, Vector3.new(0, 0.5, 24), snow)
makeMarker(villainSpawn)

local lobbySpawn = Instance.new("SpawnLocation")
identify(lobbySpawn, "LobbySpawn")
lobbySpawn.Anchored = true
lobbySpawn.Neutral = true
lobbySpawn.Duration = 0
lobbySpawn.Size = Vector3.new(6, 0.4, 6)
lobbySpawn.CFrame = CFrame.lookAt(Vector3.new(0, 0.2, 108), Vector3.new(0, 0.2, 0))
lobbySpawn.Color = green

for _, oldRoot in previous do
	oldRoot:Destroy()
end
local newRoots: { Instance } = { village, presentSpawns, sleigh, villainSpawn, lobbySpawn }
for _, newRoot in newRoots do
	newRoot.Parent = world
end

print(string.format("[GGE:VillageBuilder] Built village with %d present markers.", spawnColumns * spawnRows))
