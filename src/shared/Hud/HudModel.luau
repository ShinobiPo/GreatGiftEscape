--!strict
-- Pure HUD view-model helpers: no Instances, so the Luau CLI tests can run them.

export type Position = { x: number, y: number, z: number }
export type Bounds = { minX: number, maxX: number, minZ: number, maxZ: number }
export type Zone = { label: string, risk: string }
export type Guard = { position: Position, pursuit: string, targetUserId: number }
export type Threat = { level: string, text: string }

local HudModel = {}

local function inside(bounds: Bounds, pos: Position): boolean
	return pos.x >= bounds.minX and pos.x <= bounds.maxX and pos.z >= bounds.minZ and pos.z <= bounds.maxZ
end

-- Resolves the risk zone shown in the signal chip. The Outpost wins over any district.
function HudModel.ZoneAt(
	pos: Position,
	outpost: Bounds,
	districts: { [string]: { bounds: Bounds } },
	labels: { [string]: Zone },
	outpostLabel: string,
	openLabel: string
): Zone
	if inside(outpost, pos) then
		return { label = outpostLabel, risk = "Safe" }
	end
	local names = {}
	for name in districts do
		table.insert(names, name)
	end
	table.sort(names)
	for _, name in names do
		if inside(districts[name].bounds, pos) then
			local zone = labels[name]
			return if zone
				then { label = zone.label, risk = zone.risk }
				else { label = name, risk = "Unknown" }
		end
	end
	return { label = openLabel, risk = "Low" }
end

-- Chase on this player beats a search for this player, which beats a chase on someone nearby.
function HudModel.ThreatFor(userId: number, pos: Position, guards: { Guard }, nearbyStuds: number): Threat?
	local searching, nearby = false, false
	for _, guard in guards do
		if guard.targetUserId == userId and guard.pursuit == "Chase" then
			return { level = "high", text = "Hunting you" }
		elseif
			guard.targetUserId == userId and (guard.pursuit == "Investigate" or guard.pursuit == "Search")
		then
			searching = true
		elseif guard.pursuit == "Chase" then
			local dx, dz = guard.position.x - pos.x, guard.position.z - pos.z
			if dx * dx + dz * dz <= nearbyStuds * nearbyStuds then
				nearby = true
			end
		end
	end
	if searching then
		return { level = "medium", text = "Searching for you" }
	elseif nearby then
		return { level = "medium", text = "Hunting nearby" }
	end
	return nil
end

-- Mirrors ExtractionService's channel length: arrival + base + per carried gift.
-- Returns the whole seconds left and whether Santa is still on the way.
function HudModel.ExtractionCountdown(
	carried: number,
	progress: number,
	arrivalSeconds: number,
	baseSeconds: number,
	perGiftSeconds: number
): (number, boolean)
	local duration = arrivalSeconds + baseSeconds + perGiftSeconds * math.max(carried, 0)
	local elapsed = duration * math.clamp(progress, 0, 1)
	return math.max(0, math.ceil(duration - elapsed - 1e-6)), elapsed < arrivalSeconds
end

function HudModel.Clock(seconds: number): string
	local whole = math.max(0, math.floor(seconds))
	return string.format("%02d:%02d", whole // 60, whole % 60)
end

-- Fill fraction for bars, safe against zero or missing maxima.
function HudModel.Fraction(value: number, maximum: number): number
	if maximum <= 0 then
		return 0
	end
	return math.clamp(value / maximum, 0, 1)
end

return HudModel
