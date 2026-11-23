--!strict
local Carry = {
	BASE_CAPACITY = 5,
	-- Capacity upgrades bought with coins (M2). Index = upgrade level.
	UPGRADES = {
		{ capacity = 8, cost = 100 },
		{ capacity = 12, cost = 300 },
		{ capacity = 18, cost = 800 },
	},
}

return Carry
