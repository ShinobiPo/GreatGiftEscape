--!strict

-- Studio uses a ModuleScript. The relative string path is for Luau CLI.
-- selene: allow(incorrect_standard_library_use)
local Extraction = if script
	then require(script.Parent.Parent.Config.Extraction)
	else require("../Config/Extraction")
-- selene: allow(incorrect_standard_library_use)
local Outpost = if script then require(script.Parent.Parent.Config.Outpost) else require("../Config/Outpost")

export type Position = { x: number, y: number, z: number }
export type Point = { id: string, position: Position, radius: number }

local Zones = {}

-- Map-provided extraction points (Northpole Depot ExtractionSpawns) replace the config list when set.
local override: { Point }? = nil

local function source(): { Point }
	return override or Extraction.POINTS
end

function Zones.UseExtractionPoints(points: { Point }?)
	if points then
		local list: { Point } = {}
		for _, point in points do
			assert(type(point.id) == "string" and point.radius > 0, "invalid extraction point")
			table.insert(
				list,
				{ id = point.id, position = table.clone(point.position), radius = point.radius }
			)
		end
		override = list
	else
		override = nil
	end
end

-- The Outpost covers the entire vertical column inside its horizontal bounds.
function Zones.IsInSafeZone(pos: Position): boolean
	local bounds = Outpost.BOUNDS
	return pos.x >= bounds.minX and pos.x <= bounds.maxX and pos.z >= bounds.minZ and pos.z <= bounds.maxZ
end

local function copyPoint(point: Point): Point
	return { id = point.id, position = table.clone(point.position), radius = point.radius }
end

local function findPoint(id: string): Point?
	for _, point in source() do
		if point.id == id then
			return point
		end
	end
	return nil
end

function Zones.GetExtractionPoint(id: string): Point?
	local point = findPoint(id)
	return if point then copyPoint(point) else nil
end

function Zones.ListExtractionPoints(): { Point }
	local points: { Point } = {}
	for _, point in source() do
		table.insert(points, copyPoint(point))
	end
	return points
end

function Zones.IsInExtractionRadius(id: string, pos: Position): boolean
	local point = findPoint(id)
	if not point then
		return false
	end

	local center = point.position
	-- Horizontal radius plus a height band lets players jump at the edge.
	return math.abs(pos.y - center.y) <= Extraction.HEIGHT_TOLERANCE
		and (pos.x - center.x) ^ 2 + (pos.z - center.z) ^ 2 <= point.radius ^ 2
end

return Zones
