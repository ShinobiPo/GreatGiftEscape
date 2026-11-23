--!strict
-- Pure per-player shield records (no Instances), shared by ShieldService and the Luau CLI tests.
local ShieldState = {}

export type Tier = { id: string, label: string, capacity: number, price: number, speedMultiplier: number }
export type Shield = { tier: Tier, capacity: number }

function ShieldState.new(tiers: { Tier })
	local byId: { [string]: Tier } = {}
	for _, tier in tiers do
		byId[tier.id] = tier
	end
	local shields: { [any]: Shield } = {}
	local store = {}

	function store.Tier(id: unknown): Tier?
		return if type(id) == "string" then byId[id] else nil
	end

	function store.Get(key: any): Shield?
		local shield = shields[key]
		return if shield then { tier = shield.tier, capacity = shield.capacity } else nil
	end

	-- A purchase must raise the player's protection: an equal or weaker tier than what is left is refused,
	-- so repeated taps cannot spend coins for nothing.
	function store.CanBuy(key: any, id: unknown): (boolean, string?)
		local tier = store.Tier(id)
		if not tier then
			return false, "tier"
		end
		local current = shields[key]
		if current and current.capacity >= tier.capacity then
			return false, "owned"
		end
		return true, nil
	end

	function store.Equip(key: any, tier: Tier)
		shields[key] = { tier = tier, capacity = tier.capacity }
	end

	-- Consumes shield before health. Returns the absorbed amount, the damage left for health,
	-- and whether this hit broke the shield.
	function store.Absorb(key: any, damage: number): (number, number, boolean)
		local shield = shields[key]
		if not shield or damage <= 0 then
			return 0, math.max(damage, 0), false
		end
		local absorbed = math.min(shield.capacity, damage)
		shield.capacity -= absorbed
		local broken = shield.capacity <= 0
		if broken then
			shields[key] = nil
		end
		return absorbed, damage - absorbed, broken
	end

	function store.SpeedMultiplier(key: any): number
		local shield = shields[key]
		return if shield then shield.tier.speedMultiplier else 1
	end

	function store.Clear(key: any): boolean
		local had = shields[key] ~= nil
		shields[key] = nil
		return had
	end

	return store
end

return ShieldState
