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

-- Sync the exact source revision into the dev place before running the builder.
-- Require a fresh clone so another Edit-mode run reads the latest synced config.
local shared = game:GetService("ReplicatedStorage"):FindFirstChild("Shared")
local config = shared and shared:FindFirstChild("Config")
local outpostModule = config and config:FindFirstChild("Outpost")
assert(
	outpostModule and outpostModule:IsA("ModuleScript"),
	"[GGE:VillageBuilder] Sync Shared.Config.Outpost first."
)
local outpostConfig = outpostModule:Clone()
local layout = require(outpostConfig)
outpostConfig:Destroy()
local villageModule = assert(config:FindFirstChild("Village"), "Sync Shared.Config.Village first."):Clone()
local arena = require(villageModule)
villageModule:Destroy()
local worldModules = shared and shared:FindFirstChild("World")
local artModule = assert(
	worldModules and worldModules:FindFirstChild("VillageArt"),
	"Sync Shared.World.VillageArt first."
):Clone()
local art = require(artModule)
artModule:Destroy()

local OWNER_ATTRIBUTE = "GGE_GeneratedBy"
local OWNER_VALUE = "GreatGiftEscape.VillageBuilder"
local rootClasses: { [string]: string } = {
	Village = "Folder",
	Outpost = "Folder",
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

local halfWidth, halfDepth = arena.BOUNDS.maxX, arena.BOUNDS.maxZ
local north = arena.BOUNDS.minZ
local villageDepth = halfDepth - north
local centerZ = (halfDepth + north) / 2
local gateWidth = layout.WALKWAY_WIDTH
local wallHeight, wallOverhang = 18, 2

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

part(village, "Snowfield", Vector3.new(2 * halfWidth, 2, villageDepth), Vector3.new(0, -1, centerZ), snow)
local northWall = addWall("NorthWall", 2 * halfWidth, 2, 0, north + 1)
for _, side in { -1, 1 } do
	local label = if side == -1 then "West" else "East"
	addWall(label .. "Wall", 2, villageDepth, side * (halfWidth - 1), centerZ)

	local southWidth = halfWidth - gateWidth / 2
	addWall("South" .. label .. "Wall", southWidth, 2, side * (halfWidth - southWidth / 2), halfDepth - 1)
end

-- Santa's Outpost. The short, walled village threshold seals the floor seam
-- without putting any of the safe hub inside the villain's navigation bounds.
local outpost = Instance.new("Folder")
identify(outpost, "Outpost")
local bounds = layout.BOUNDS
local platformStart = layout.PLATFORM_START_Z
local platformWidth = bounds.maxX - bounds.minX
local platformCenter = (bounds.minX + bounds.maxX) / 2
local wallThickness = layout.WALL_THICKNESS
local wallTop = layout.WALL_HEIGHT
local halfWalkway = gateWidth / 2

local function floor(
	parent: Instance,
	name: string,
	width: number,
	x: number,
	front: number,
	back: number,
	color: Color3
)
	part(
		parent,
		name,
		Vector3.new(width, layout.FLOOR_THICKNESS, back - front),
		Vector3.new(x, -layout.FLOOR_THICKNESS / 2, (front + back) / 2),
		color
	)
end

local function barrier(
	parent: Instance,
	name: string,
	width: number,
	depth: number,
	x: number,
	z: number
): Part
	return part(parent, name, Vector3.new(width, wallTop, depth), Vector3.new(x, wallTop / 2, z), ice)
end

floor(village, "OutpostThreshold", gateWidth, 0, halfDepth, bounds.minZ, ice)
floor(outpost, "Walkway", gateWidth, 0, bounds.minZ, platformStart, ice)
floor(outpost, "Platform", platformWidth, platformCenter, platformStart, bounds.maxZ, snow)

for _, side in { -1, 1 } do
	local label = if side == -1 then "West" else "East"
	local walkwayWallX = side * (halfWalkway - wallThickness / 2)
	barrier(
		village,
		"OutpostThreshold" .. label,
		wallThickness,
		bounds.minZ - halfDepth,
		walkwayWallX,
		(halfDepth + bounds.minZ) / 2
	)
	barrier(
		outpost,
		"Walkway" .. label .. "Wall",
		wallThickness,
		platformStart - bounds.minZ,
		walkwayWallX,
		(bounds.minZ + platformStart) / 2
	)

	local edge = if side == -1 then bounds.minX else bounds.maxX
	barrier(
		outpost,
		"Platform" .. label .. "Wall",
		wallThickness,
		bounds.maxZ - platformStart,
		edge - side * wallThickness / 2,
		(platformStart + bounds.maxZ) / 2
	)
	-- Extend the shoulder to the inside edge of the walkway wall to seal the corner.
	local inner = side * (halfWalkway - wallThickness)
	barrier(
		outpost,
		"Shoulder" .. label .. "Wall",
		math.abs(edge - inner),
		wallThickness,
		(edge + inner) / 2,
		platformStart + wallThickness / 2
	)
end
barrier(outpost, "BackWall", platformWidth, wallThickness, platformCenter, bounds.maxZ - wallThickness / 2)

local gate = barrier(
	outpost,
	"Gate",
	gateWidth - 2 * wallThickness,
	layout.GATE_DEPTH,
	0,
	bounds.minZ + layout.GATE_DEPTH / 2
)
gate.Color = red
gate.CanTouch = false

local function pad(name: string, width: number, depth: number, x: number, z: number, color: Color3)
	local thickness = layout.PLOT_THICKNESS
	local block =
		part(outpost, name, Vector3.new(width, thickness, depth), Vector3.new(x, thickness / 2, z), color)
	block.CanCollide = false
end

local plotIndex = 0
for _, z in layout.PLOT_ROWS do
	for _, x in layout.PLOT_COLUMNS do
		plotIndex += 1
		pad(string.format("TreePlot_%02d", plotIndex), layout.PLOT_WIDTH, layout.PLOT_WIDTH, x, z, green)
	end
end
pad("PrepArea", layout.PREP_WIDTH, layout.PREP_DEPTH, platformCenter, layout.PREP_Z, ice)
local board = part(
	outpost,
	"Leaderboard",
	Vector3.new(layout.BOARD_WIDTH, layout.BOARD_HEIGHT, layout.BOARD_DEPTH),
	Vector3.new(platformCenter, layout.BOARD_HEIGHT / 2, bounds.maxZ - wallThickness - layout.BOARD_DEPTH / 2),
	gold
)
board.CanCollide = false

-- The square connects three district loops. Open ends turn cover into alternate routes.
local obstacles: { BasePart } = {}
local function cover(name: string, x: number, z: number, width: number, length: number, color: Color3)
	local block = part(village, name, Vector3.new(width, 18, length), Vector3.new(x, 9, z), color)
	table.insert(obstacles, block)
end

local buildings = Instance.new("Folder")
identify(buildings, "EnterableBuildings")
buildings.Parent = village

local function building(name: string, x: number, z: number, width: number, depth: number, color: Color3)
	local shell = Instance.new("Folder")
	identify(shell, name)
	shell.Parent = buildings
	local height = 18
	local doorWidth, doorHeight = 8, 9
	local windowWidth, sill, lintel = 6, 3.5, 10
	local halfX, halfZ = width / 2, depth / 2
	local windowZ = z + 2
	local function piece(label: string, size: Vector3, position: Vector3): Part
		local block = part(shell, label, size, position, color)
		table.insert(obstacles, block)
		return block
	end
	piece("Roof", Vector3.new(width + 1, 1, depth + 1), Vector3.new(x, height + 0.5, z))
	piece("WestWall", Vector3.new(1, height, depth), Vector3.new(x - halfX, height / 2, z))
	for _, side in { -1, 1 } do
		local edge = z + side * halfZ
		local label = if side < 0 then "North" else "South"
		local flank = (width - doorWidth) / 2
		for _, sign in { -1, 1 } do
			piece(
				label .. "Wall" .. sign,
				Vector3.new(flank, height, 1),
				Vector3.new(x + sign * (doorWidth + flank) / 2, height / 2, edge)
			)
		end
		piece(
			label .. "Header",
			Vector3.new(doorWidth, height - doorHeight, 1),
			Vector3.new(x, (height + doorHeight) / 2, edge)
		)
		local door = piece(
			label .. "Door",
			Vector3.new(doorWidth, doorHeight, 0.7),
			Vector3.new(x, doorHeight / 2, edge)
		)
		door:SetAttribute("GGEDoor", true)
		door.Color = green
		local modifier = Instance.new("PathfindingModifier")
		identify(modifier, "OpenableDoor")
		modifier.PassThrough = true
		modifier.Parent = door
	end

	local east = x + halfX
	local lowZ, highZ = z - halfZ, z + halfZ
	for _, edge in { lowZ, highZ } do
		local side = if edge < windowZ then -1 else 1
		local openingEdge = windowZ + side * windowWidth / 2
		piece(
			"EastWall" .. side,
			Vector3.new(1, height, math.abs(edge - openingEdge)),
			Vector3.new(east, height / 2, (edge + openingEdge) / 2)
		)
	end
	piece("Sill", Vector3.new(1, sill, windowWidth), Vector3.new(east, sill / 2, windowZ))
	piece(
		"WindowHeader",
		Vector3.new(1, height - lintel, windowWidth),
		Vector3.new(east, (height + lintel) / 2, windowZ)
	)
	local panel = piece(
		"WindowGuard",
		Vector3.new(0.7, lintel - sill, windowWidth),
		Vector3.new(east, (lintel + sill) / 2, windowZ)
	)
	panel.Transparency = 0.75
	panel.Material = Enum.Material.Glass
	for _, side in { -1, 1 } do
		local label = if side < 0 then "WindowInside" else "WindowOutside"
		makeMarker(part(shell, label, Vector3.one, Vector3.new(east + side * 3.5, 3.1, windowZ), ice))
	end
end

building("Snowy Cabin", -83, 34, 18, 16, red)
building("Toy Workshop", 84, 30, 20, 27, ice)
building("Gift Warehouse", 85, -106, 29, 23, gold)

for _, x in { -108, -83, -37 } do
	for _, z in { -13, 34 } do
		if x == -83 and z == 34 then
			continue
		end
		cover(string.format("Cabin_%d_%d", x, z), x, z, 15, 16, red)
	end
end
cover("TreeMarketWest", -16, 21, 8, 15, green)
cover("TreeMarketEast", 17, -5, 8, 14, green)
cover("TreeMarketNorth", -7, -38, 10, 8, green)
cover("WestExtractionScreen", -24, -13, 2, 11, green)
cover("EastExtractionScreen", 24, 53, 2, 11, red)
cover("FactoryWestWing", 34, 27, 19, 24, ice)
cover("FactoryLoading", 81, -14, 21, 18, red)
cover("FactoryEastWing", 118, -11, 11, 36, ice)
cover("FactoryStockroom", 35, -28, 18, 15, ice)
cover("VaultWestWall", -32, -81, 25, 7, gold)
cover("VaultEastWall", 28, -81, 19, 7, gold)
cover("VaultPackingWest", -27, -111, 19, 12, red)
cover("VaultPackingEast", 29, -111, 20, 12, red)
cover("VaultWestAnnex", -86, -110, 29, 23, ice)
cover("VaultWestScreen", -88, -68, 25, 7, ice)
cover("VaultEastScreen", 89, -67, 25, 7, ice)

local function station(name: string, x: number, z: number, color: Color3)
	local button = part(village, name, Vector3.new(2, 3, 2), Vector3.new(x, 1.5, z), color)
	button.CanCollide = false
end

station("CandyCaneSwitch", 56, 32, red)
station("IcePatchSwitch", -68, 33, ice)
station("NoiseDecoySwitch", -33, -66, gold)

local gateBarrier = part(village, "CandyCaneBarrier", Vector3.new(20, 12, 1), Vector3.new(60, 6, 37), red)
makeMarker(gateBarrier)
local icePatch = part(village, "IcePatch", Vector3.new(15, 0.1, 14), Vector3.new(-67, 0.05, 25), ice)
makeMarker(icePatch)
icePatch.Material = Enum.Material.Ice

local presentSpawns = Instance.new("Folder")
identify(presentSpawns, "PresentSpawns")
local markerCount = 0
for _, district in { "Neighborhood", "Factory", "Vault" } do
	local zone = arena.DISTRICTS[district].bounds
	local count = 0
	local columns = if district == "Vault" then 8 else 5
	for row = 1, 4 do
		for column = 1, columns do
			local x = zone.minX + (zone.maxX - zone.minX) * (column - 0.5) / columns
			local z = zone.minZ + (zone.maxZ - zone.minZ) * (row - 0.5) / 4
			local clear = true
			for _, obstacle in obstacles do
				if
					math.abs(x - obstacle.Position.X) < obstacle.Size.X / 2 + 5
					and math.abs(z - obstacle.Position.Z) < obstacle.Size.Z / 2 + 5
				then
					clear = false
					break
				end
			end
			if not clear then
				continue
			end
			count += 1
			markerCount += 1
			local marker = part(
				presentSpawns,
				string.format("%s_%02d", district, count),
				Vector3.one,
				Vector3.new(x, 0.5, z),
				snow
			)
			marker:SetAttribute("GiftDistrict", district)
			makeMarker(marker)
		end
	end
	assert(count >= 8, "Too few clear gift markers in " .. district)
end

for _, spec in
	{
		{ name = "CabinInterior", district = "Neighborhood", x = -83, z = 34 },
		{ name = "WorkshopInterior", district = "Factory", x = 84, z = 30 },
		{ name = "WarehouseInterior", district = "Vault", x = 85, z = -106 },
	}
do
	local marker = part(presentSpawns, spec.name, Vector3.one, Vector3.new(spec.x, 0.5, spec.z), snow)
	marker:SetAttribute("GiftDistrict", spec.district)
	makeMarker(marker)
	markerCount += 1
end

local sleigh = Instance.new("Model")
identify(sleigh, "Sleigh")
-- Studio measured the villain's front approach near Z -61. The deck ends at
-- Z -66, leaving 0.5 studs of margin within the 5.5-stud low-platform catch range.
local maxDeckDepth = 4
local sleighBody = part(sleigh, "Body", Vector3.new(16, 3, 4), Vector3.new(0, 2, north + 8), red)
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
	part(sleigh, name, Vector3.new(1.5, 0.5, 5), Vector3.new(x, 0.25, north + 8.5), gold)
end
local bankZone = part(sleigh, "BankZone", Vector3.new(14, 0.2, 6), Vector3.new(0, 0.1, north + 15), gold)
bankZone.Material = Enum.Material.Neon
bankZone.CanCollide = false

-- Validate the detached, axis-aligned geometry before replacing the current map.
-- Include Studio's measured ledge climb allowance on top of a default R15 jump.
local maxLowSurface = 4
local maxFoothold = 5.6
local jumpHeight = 7.2
local ledgeClimbAllowance = 3
local maxReachableTop = maxFoothold + jumpHeight + ledgeClimbAllowance
for _, root in { village, sleigh, outpost } do
	for _, descendant in root:GetDescendants() do
		if descendant:IsA("BasePart") and descendant.CanCollide then
			if descendant:GetAttribute("GGEDoor") or descendant.Name == "WindowGuard" then
				continue
			end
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

art.Build(village, outpost, identify)

local villainSpawn = part(nil, "VillainSpawn", Vector3.one, Vector3.new(-62, 0.5, 14), snow)
makeMarker(villainSpawn)

local lobbySpawn = previousLobby or Instance.new("SpawnLocation")
identify(lobbySpawn, "LobbySpawn")
lobbySpawn.Anchored = true
lobbySpawn.Neutral = true
lobbySpawn.Duration = 0
lobbySpawn.Size = Vector3.new(layout.SPAWN_WIDTH, layout.SPAWN_THICKNESS, layout.SPAWN_WIDTH)
local spawnPosition = Vector3.new(platformCenter, layout.SPAWN_THICKNESS / 2, layout.SPAWN_Z)
lobbySpawn.CFrame = CFrame.lookAt(spawnPosition, spawnPosition - Vector3.zAxis)
lobbySpawn.Color = green

for _, oldRoot in previous do
	if oldRoot ~= lobbySpawn then
		oldRoot:Destroy()
	end
end
local newRoots: { Instance } = { village, outpost, presentSpawns, sleigh, villainSpawn }
for _, newRoot in newRoots do
	newRoot.Parent = world
end

if not previousLobby then
	lobbySpawn.Parent = world
end

art.Light(game:GetService("Lighting"), identify)

print(string.format("[GGE:VillageBuilder] Built village with %d present markers.", markerCount))
