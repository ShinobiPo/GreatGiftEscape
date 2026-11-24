--!strict

local Config = require("../src/shared/Config/GameConfig")
local Zones = require("../src/shared/World/Zones")

local bounds = Config.Outpost.BOUNDS
assert(Zones.IsInSafeZone({ x = 0, y = 3, z = 108 }))
assert(Zones.IsInSafeZone({ x = bounds.minX, y = 3, z = bounds.maxZ }))
assert(not Zones.IsInSafeZone({ x = bounds.maxX + 1, y = 3, z = 108 }))
assert(not Zones.IsInSafeZone({ x = 0, y = 3, z = bounds.minZ - 1 }))

local points = Zones.ListExtractionPoints()
assert(#points == 2 and points[1].id ~= points[2].id)
local village = Config.Villain.BOUNDS
for _, point in points do
	local pos, radius = point.position, point.radius
	assert(radius > 0)
	assert(pos.x - radius >= village.minX and pos.x + radius <= village.maxX)
	assert(pos.z - radius >= village.minZ and pos.z + radius <= village.maxZ)
	local lookup = assert(Zones.GetExtractionPoint(point.id))
	assert(lookup.position.x == pos.x and lookup.position.y == pos.y and lookup.position.z == pos.z)
	assert(lookup.radius == radius)
	assert(Zones.IsInExtractionRadius(point.id, pos))
	assert(Zones.IsInExtractionRadius(point.id, { x = pos.x + radius, y = pos.y, z = pos.z }))
	assert(not Zones.IsInExtractionRadius(point.id, { x = pos.x, y = pos.y + radius + 1, z = pos.z }))

	local dx = pos.x - math.clamp(pos.x, bounds.minX, bounds.maxX)
	local dz = pos.z - math.clamp(pos.z, bounds.minZ, bounds.maxZ)
	assert(dx ^ 2 + dz ^ 2 > radius ^ 2, "Extraction footprint overlaps the Outpost")
end

local a, b = points[1], points[2]
local dx, dz = a.position.x - b.position.x, a.position.z - b.position.z
assert(dx ^ 2 + dz ^ 2 > (a.radius + b.radius) ^ 2, "Extraction footprints overlap")
assert(Zones.GetExtractionPoint("missing") == nil)
assert(not Zones.IsInExtractionRadius("missing", a.position))
local originalX = a.position.x
a.position.x = originalX + 1
assert(assert(Zones.GetExtractionPoint(a.id)).position.x == originalX)

-- Map-provided points (Northpole Depot pads) replace the config list, and can be cleared again.
Zones.UseExtractionPoints({
	{ id = "south courtyard", position = { x = 22, y = 3, z = -230 }, radius = 8 },
	{ id = "west forest", position = { x = -236, y = 3, z = -496 }, radius = 8 },
})
assert(#Zones.ListExtractionPoints() == 2 and Zones.GetExtractionPoint("south courtyard"))
assert(Zones.IsInExtractionRadius("west forest", { x = -230, y = 3, z = -496 }))
assert(Zones.GetExtractionPoint(points[1].id) == nil, "config points replaced")
Zones.UseExtractionPoints(nil)
assert(Zones.GetExtractionPoint(points[1].id) ~= nil, "config points restored")

print("Zones tests passed")
