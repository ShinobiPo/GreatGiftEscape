--!strict
-- Paste the entire file into the Command Bar in the marked GGE dev place in Edit mode.
local RunService = game:GetService("RunService")
local world = game:GetService("Workspace")

assert(
	RunService:IsStudio()
		and not RunService:IsRunning()
		and world:GetAttribute("GGE_DevPlace") == true
		and game.PlaceId ~= 70715757226964,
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

-- Check every root before changing Workspace. Only inspect descendants of roots
-- that will be destroyed. A generated LobbySpawn is reused with its children intact.
local previous: { [string]: Instance } = {}
local previousLobby: SpawnLocation? = nil
for _, child in world:GetChildren() do
	local expectedClass = rootClasses[child.Name]
	if expectedClass then
		assert(
			not previous[child.Name]
				and child.ClassName == expectedClass
				and child:GetAttribute(OWNER_ATTRIBUTE) == OWNER_VALUE,
			"[GGE:VillageBuilder] Refusing to replace conflicting Workspace object " .. child.Name
		)
		previous[child.Name] = child
		if child:IsA("SpawnLocation") then
			previousLobby = child
			continue
		end
		for _, descendant in child:GetDescendants() do
			assert(
				descendant:GetAttribute(OWNER_ATTRIBUTE) == OWNER_VALUE,
				"[GGE:VillageBuilder] Refusing to remove unowned object " .. descendant:GetFullName()
			)
		end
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
local gateWidth = 20
local wallHeight, wallOverhang = 18, 2
local cabinEaveHeight = 17

local function addWall(name: string, width: number, depth: number, x: number, z: number): Part
	local wall =
		part(village, name, Vector3.new(width, wallHeight, depth), Vector3.new(x, wallHeight / 2, z), ice)
	local cap = part(
		village,
		name .. "_IceCap",
		Vector3.new(width + 2 * wallOverhang, 1, depth + 2 * wallOverhang),
		Vector3.new(x, wallHeight + 0.5, z),
		ice
	)
	assert(
		cap.CanCollide
			and cap.Position.X == wall.Position.X
			and cap.Position.Z == wall.Position.Z
			and cap.Position.Y - cap.Size.Y / 2 == wall.Position.Y + wall.Size.Y / 2
			and cap.Size.X >= wall.Size.X + 2 * wallOverhang
			and cap.Size.Z >= wall.Size.Z + 2 * wallOverhang,
		"[GGE:VillageBuilder] Missing wall overhang on " .. name
	)
	return wall
end

part(village, "Snowfield", Vector3.new(2 * halfWidth, 2, 2 * halfDepth), Vector3.new(0, -1, 0), snow)
local northWall = addWall("NorthWall", 2 * halfWidth, 2, 0, -halfDepth + 1)
for _, side in { -1, 1 } do
	local label = if side == -1 then "West" else "East"
	addWall(label .. "Wall", 2, 2 * halfDepth, side * (halfWidth - 1), 0)

	local southWidth = halfWidth - gateWidth / 2
	addWall("South" .. label .. "Wall", southWidth, 2, side * (halfWidth - southWidth / 2), halfDepth - 1)
end

local walkway = part(village, "LobbyWalkway", Vector3.new(gateWidth, 2, 24), Vector3.new(0, -1, 84), ice)
part(village, "LobbyPlatform", Vector3.new(36, 2, 24), Vector3.new(0, -1, 108), snow)

-- The floor is continuous from the spawn to the gate. Rails protect its exposed edges.
for _, side in { -1, 1 } do
	local label = if side == -1 then "West" else "East"
	local railWidth = 1
	local walkwayEdge = walkway.Position.X + side * walkway.Size.X / 2
	local walkwayRail = part(
		village,
		"LobbyWalkway" .. label .. "Rail",
		Vector3.new(railWidth, 4, walkway.Size.Z),
		Vector3.new(walkwayEdge - side * railWidth / 2, 2, walkway.Position.Z),
		ice
	)
	assert(
		walkwayRail.CanCollide
			and walkwayRail.Size.Z == walkway.Size.Z
			and walkwayRail.Position.Z == walkway.Position.Z
			and walkwayRail.Position.X + side * walkwayRail.Size.X / 2 == walkwayEdge
			and walkwayRail.Position.Y - walkwayRail.Size.Y / 2 == walkway.Position.Y + walkway.Size.Y / 2,
		"[GGE:VillageBuilder] Walkway rail must cover the full " .. label .. " edge."
	)
	part(
		village,
		"LobbyPlatform" .. label .. "Rail",
		Vector3.new(1, 4, 24),
		Vector3.new(side * 17.5, 2, 108),
		ice
	)
	part(
		village,
		"LobbyShoulder" .. label .. "Rail",
		Vector3.new(8, 4, 1),
		Vector3.new(side * 14, 2, 96.5),
		ice
	)
end
part(village, "LobbyBackRail", Vector3.new(36, 4, 1), Vector3.new(0, 2, 119.5), ice)

-- Closed cabins sit between the marker rows, leaving streets open on all sides.
for _, x in { -36, 36 } do
	for _, z in { -36, 12, 36 } do
		local name = string.format("Cabin_%d_%d", x, z)
		local color = if x < 0 then red else green
		part(
			village,
			name,
			Vector3.new(12, cabinEaveHeight, 12),
			Vector3.new(x, cabinEaveHeight / 2, z),
			color
		)
		part(
			village,
			name .. "_SnowCap",
			Vector3.new(13, 1, 13),
			Vector3.new(x, cabinEaveHeight + 0.5, z),
			snow
		)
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
		local marker = part(
			presentSpawns,
			string.format("PresentSpawn_%02d", index),
			Vector3.one,
			Vector3.new(x, 0.5, z),
			snow
		)
		makeMarker(marker)
	end
end

local sleigh = Instance.new("Model")
identify(sleigh, "Sleigh")
-- Studio measured the villain's front approach near Z -61. The deck ends at
-- Z -66, leaving 0.5 studs of margin within the 5.5-stud low-platform catch range.
local maxDeckDepth = 4
local sleighBody = part(sleigh, "Body", Vector3.new(16, 3, 4), Vector3.new(0, 2, -64), red)
sleigh.PrimaryPart = sleighBody

-- Extend the north wall across the former pocket so its floor cannot be occupied.
local wallFace = northWall.Position.Z + northWall.Size.Z / 2
local bodyRear = sleighBody.Position.Z - sleighBody.Size.Z / 2
local bodyFront = sleighBody.Position.Z + sleighBody.Size.Z / 2
assert(bodyRear > wallFace, "[GGE:VillageBuilder] Sleigh body must sit inside the north wall.")
local infill = part(
	sleigh,
	"RearInfill",
	Vector3.new(sleighBody.Size.X, northWall.Size.Y, bodyRear - wallFace),
	Vector3.new(sleighBody.Position.X, northWall.Position.Y, (wallFace + bodyRear) / 2),
	ice
)
assert(
	infill.CanCollide
		and infill.Position.Z - infill.Size.Z / 2 == wallFace
		and infill.Position.Z + infill.Size.Z / 2 == bodyRear
		and infill.Position.Y - infill.Size.Y / 2 == 0
		and infill.Position.Y + infill.Size.Y / 2 == northWall.Position.Y + northWall.Size.Y / 2
		and infill.Position.X == sleighBody.Position.X
		and infill.Size.X == sleighBody.Size.X,
	"[GGE:VillageBuilder] Sleigh rear infill must seal the north-wall pocket."
)
local backrest = part(sleigh, "Backrest", Vector3.new(16, 3, 1), Vector3.new(0, 5, bodyRear + 0.5), red)
backrest.CanCollide = false
for _, x in { -6, 6 } do
	local name = if x < 0 then "LeftRunner" else "RightRunner"
	part(sleigh, name, Vector3.new(1.5, 0.5, 5), Vector3.new(x, 0.25, -63.5), gold)
end
local bankZone = part(sleigh, "BankZone", Vector3.new(14, 0.2, 6), Vector3.new(0, 0.1, -57), gold)
bankZone.Material = Enum.Material.Neon
bankZone.CanCollide = false

-- Validate the detached, axis-aligned geometry before replacing the current map.
-- Include Studio's measured ledge climb allowance on top of a default R15 jump.
local maxLowSurface = 4
local maxFoothold = 5.6
local jumpHeight = 7.2
local ledgeClimbAllowance = 3
local maxReachableTop = maxFoothold + jumpHeight + ledgeClimbAllowance
for _, root in { village, sleigh } do
	for _, descendant in root:GetDescendants() do
		if descendant:IsA("BasePart") and descendant.CanCollide then
			local top = descendant.Position.Y + descendant.Size.Y / 2
			if root == sleigh and top <= maxLowSurface then
				local rear = descendant.Position.Z - descendant.Size.Z / 2
				assert(
					bodyFront - rear <= maxDeckDepth,
					"[GGE:VillageBuilder] Standable sleigh surface extends beyond the catchable deck: "
						.. descendant.Name
				)
			end
			assert(
				top <= maxLowSurface or top > maxReachableTop,
				"[GGE:VillageBuilder] Intermediate-height foothold on " .. descendant:GetFullName()
			)
		end
	end
end

local villainSpawn = part(nil, "VillainSpawn", Vector3.one, Vector3.new(0, 0.5, 24), snow)
makeMarker(villainSpawn)

local lobbySpawn = previousLobby or Instance.new("SpawnLocation")
identify(lobbySpawn, "LobbySpawn")
lobbySpawn.Anchored = true
lobbySpawn.Neutral = true
lobbySpawn.Duration = 0
lobbySpawn.Size = Vector3.new(6, 0.4, 6)
lobbySpawn.CFrame = CFrame.lookAt(Vector3.new(0, 0.2, 108), Vector3.new(0, 0.2, 0))
lobbySpawn.Color = green

for _, oldRoot in previous do
	if oldRoot ~= lobbySpawn then
		oldRoot:Destroy()
	end
end
local newRoots: { Instance } = { village, presentSpawns, sleigh, villainSpawn }
for _, newRoot in newRoots do
	newRoot.Parent = world
end

if not previousLobby then
	lobbySpawn.Parent = world
end

print(string.format("[GGE:VillageBuilder] Built village with %d present markers.", spawnColumns * spawnRows))
