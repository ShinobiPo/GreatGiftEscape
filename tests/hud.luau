--!strict

local Extraction = require("../src/shared/Config/Extraction")
local Hud = require("../src/shared/Config/Hud")
local Outpost = require("../src/shared/Config/Outpost")
local Village = require("../src/shared/Config/Village")
local HudModel = require("../src/shared/Hud/HudModel")

local function zone(x: number, z: number)
	return HudModel.ZoneAt(
		{ x = x, y = 3, z = z },
		Outpost.BOUNDS,
		Village.DISTRICTS,
		Hud.DISTRICTS,
		Hud.OUTPOST_LABEL,
		Hud.OPEN_GROUND_LABEL
	)
end

-- Every configured district has a player-facing label, and its centre resolves to it.
for name, district in Village.DISTRICTS do
	local labels = assert(Hud.DISTRICTS[name], "missing HUD label for " .. name)
	local b = district.bounds
	local found = zone((b.minX + b.maxX) / 2, (b.minZ + b.maxZ) / 2)
	assert(found.label == labels.label and found.risk == labels.risk, name)
end
local ob = Outpost.BOUNDS
local safe = zone((ob.minX + ob.maxX) / 2, (ob.minZ + ob.maxZ) / 2)
assert(safe.label == Hud.OUTPOST_LABEL and safe.risk == "Safe")
assert(zone(0, 1000).label == Hud.OPEN_GROUND_LABEL)

-- Threat priority: chase on me > search for me > chase nearby > nothing.
local me = 7
local here = { x = 0, y = 3, z = 0 }
local near = { x = 10, y = 3, z = 10 }
local far = { x = 200, y = 3, z = 0 }
assert(HudModel.ThreatFor(me, here, {}, 45) == nil)
assert(HudModel.ThreatFor(me, here, { { position = far, pursuit = "Chase", targetUserId = 9 } }, 45) == nil)
local nearby =
	assert(HudModel.ThreatFor(me, here, { { position = near, pursuit = "Chase", targetUserId = 9 } }, 45))
assert(nearby.text == "Hunting nearby" and nearby.level == "medium")
local search = assert(HudModel.ThreatFor(me, here, {
	{ position = near, pursuit = "Chase", targetUserId = 9 },
	{ position = far, pursuit = "Investigate", targetUserId = me },
}, 45))
assert(search.text == "Searching for you")
local hunted = assert(HudModel.ThreatFor(me, here, {
	{ position = far, pursuit = "Search", targetUserId = me },
	{ position = far, pursuit = "Chase", targetUserId = me },
}, 45))
assert(hunted.text == "Hunting you" and hunted.level == "high")
assert(HudModel.ThreatFor(me, here, { { position = near, pursuit = "Patrol", targetUserId = 0 } }, 45) == nil)

-- Extraction countdown mirrors the server channel: arrival + base + per gift.
local arrival, base, per = Extraction.ARRIVAL_SECONDS, Extraction.BASE_SECONDS, Extraction.PER_GIFT_SECONDS
local total = arrival + base + per * 4
local seconds, arriving = HudModel.ExtractionCountdown(4, 0, arrival, base, per)
assert(seconds == math.ceil(total) and arriving)
seconds, arriving = HudModel.ExtractionCountdown(4, (arrival + 0.5) / total, arrival, base, per)
assert(not arriving and seconds == math.ceil(total - arrival - 0.5))
seconds = HudModel.ExtractionCountdown(4, 1, arrival, base, per)
assert(seconds == 0)
seconds = HudModel.ExtractionCountdown(4, 2, arrival, base, per)
assert(seconds == 0)

assert(HudModel.Clock(18) == "00:18" and HudModel.Clock(185) == "03:05" and HudModel.Clock(-3) == "00:00")
assert(
	HudModel.Fraction(78, 100) == 0.78 and HudModel.Fraction(5, 0) == 0 and HudModel.Fraction(150, 100) == 1
)

print("hud tests passed")
