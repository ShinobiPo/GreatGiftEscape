--!strict
local PresentTypes = {}

export type Catalogue = {
	[string]: { coinValue: number, spawnWeight: number, color: { number }, size: { number } },
}

-- Normalized roll in [0, 1), with zero-weight entries excluded.
function PresentTypes.Pick(catalogue: Catalogue, roll: number): string
	local total = 0
	for _, presentType in catalogue do
		total += presentType.spawnWeight
	end
	assert(total > 0, "Present catalogue needs a positive spawn weight")

	local remaining = roll * total
	local lastType: string? = nil
	for typeId, presentType in catalogue do
		local weight = presentType.spawnWeight
		if weight > 0 then
			lastType = typeId
			if remaining < weight then
				return typeId
			end
			remaining -= weight
		end
	end

	-- Protect the upper boundary from floating-point rounding.
	return assert(lastType, "Present catalogue needs a selectable type")
end

return PresentTypes
