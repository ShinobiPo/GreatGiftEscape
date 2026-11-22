--!strict
local Leaderboard = {}

export type Stats = {
	userId: number,
	name: string,
	giftsBanked: number,
	coinsBanked: number,
	lastBankTime: number,
}

export type Entry = { name: string, giftsBanked: number, coinsBanked: number, rank: number }
export type Rankings = { top: { Entry }, byUserId: { [number]: Entry } }

function Leaderboard.Build(stats: { [number]: Stats }, topLimit: number): Rankings
	local sorted: { Stats } = {}
	for _, entry in stats do
		if entry.giftsBanked > 0 then
			table.insert(sorted, entry)
		end
	end
	table.sort(sorted, function(a, b)
		if a.giftsBanked ~= b.giftsBanked then
			return a.giftsBanked > b.giftsBanked
		end
		if a.coinsBanked ~= b.coinsBanked then
			return a.coinsBanked > b.coinsBanked
		end
		if a.lastBankTime ~= b.lastBankTime then
			return a.lastBankTime < b.lastBankTime
		end
		return a.userId < b.userId
	end)

	local result: Rankings = { top = {}, byUserId = {} }
	for rank, statsEntry in sorted do
		local entry = {
			name = statsEntry.name,
			giftsBanked = statsEntry.giftsBanked,
			coinsBanked = statsEntry.coinsBanked,
			rank = rank,
		}
		result.byUserId[statsEntry.userId] = entry
		if rank <= topLimit then
			table.insert(result.top, entry)
		end
	end
	return result
end

return Leaderboard
