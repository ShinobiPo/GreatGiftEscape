--!strict
-- Shield Economy v1: server-owned shield purchases at Santa's Outpost and shield-first damage.
-- Session-only. Coins come from extraction (DataService); nothing is saved.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local config = require(Shared.Config.Shields)
local Remotes = require(Shared.Remotes)
local Zones = require(Shared.World.Zones)
local Log = require(Shared.Util.Log)
local ShieldState = require(script.Parent.ShieldState)

type DataService = typeof(require(script.Parent.DataService))
type RoundService = typeof(require(script.Parent.RoundService))
type MovementGuard = typeof(require(script.Parent.MovementGuard))

local data: DataService
local round: RoundService
local movement: MovementGuard
local shields = ShieldState.new(config.TIERS)
local changed: RemoteEvent? = nil
local notice: RemoteEvent? = nil

local ShieldService = {}

-- Fires (player, damage) for every validated incoming hit, before shields absorb it. ExtractionService
-- uses it to interrupt a contested extraction.
local damaged = Instance.new("BindableEvent")
ShieldService.Damaged = damaged.Event

function ShieldService.Init(services: { [string]: any })
	data = services.DataService
	round = services.RoundService
	movement = services.MovementGuard
end

local function publish(player: Player, event: string)
	local remote = changed
	if not remote or player.Parent ~= Players then
		return
	end
	local shield = shields.Get(player)
	if shield then
		remote:FireClient(player, shield.tier.id, shield.capacity, shield.tier.capacity, event)
	else
		remote:FireClient(player, nil, 0, 0, event)
	end
end

-- Applies incoming damage to the player's shield first. Returns the damage left for health,
-- the amount the shield absorbed and whether it broke. Callers have already validated the hit.
function ShieldService.Absorb(player: Player, damage: number): (number, number, boolean)
	if damage > 0 then
		damaged:Fire(player, damage)
	end
	local absorbed, remaining, broken = shields.Absorb(player, damage)
	if absorbed > 0 then
		publish(player, if broken then "broken" else "hit")
		if broken and notice then
			notice:FireClient(player, "shield", "Your shield broke!")
		end
	end
	return remaining, absorbed, broken
end

-- Modest mobility trade-off of the equipped tier (1 without a shield). ExtractionService applies it.
function ShieldService.GetSpeedMultiplier(player: Player): number
	return shields.SpeedMultiplier(player)
end

function ShieldService.Start()
	local folder = ReplicatedStorage:WaitForChild(Remotes.FOLDER_NAME)
	local purchase = folder:WaitForChild(Remotes.PURCHASE_SHIELD) :: RemoteEvent
	local coinsChanged = folder:WaitForChild(Remotes.COINS_CHANGED) :: RemoteEvent
	local noticeRemote = folder:WaitForChild(Remotes.NOTICE) :: RemoteEvent
	changed = folder:WaitForChild(Remotes.SHIELD_CHANGED) :: RemoteEvent
	notice = noticeRemote

	local nextPurchase: { [Player]: number } = {}
	local rejectionTimes: { [Player]: { [string]: number } } = {}

	local function reject(player: Player, reason: string, now: number)
		local times = rejectionTimes[player]
		if not times then
			times = {}
			rejectionTimes[player] = times
		end
		if now >= (times[reason] or -math.huge) then
			times[reason] = now + config.REJECTION_LOG_INTERVAL
			Log.info("ShieldService", string.format("reject %s by %d", reason, player.UserId))
		end
	end

	purchase.OnServerEvent:Connect(function(player: Player, tierId: unknown, ...: unknown)
		if player.Parent ~= Players then
			return
		end
		local now = os.clock()
		if now < (nextPurchase[player] or 0) then
			reject(player, "rate", now)
			return
		end
		nextPurchase[player] = now + config.PURCHASE_INTERVAL
		if select("#", ...) ~= 0 or type(tierId) ~= "string" then
			reject(player, "args", now)
			return
		end
		local phase = round.GetState()
		if not config.PURCHASE_PHASES[phase] then
			reject(player, "round", now)
			return
		end
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if not character or not root or not root:IsA("BasePart") or not humanoid or humanoid.Health <= 0 then
			reject(player, "alive", now)
			return
		end
		local p = root.Position
		if
			not movement.Observe(player, character, root)
			or not Zones.IsInSafeZone({ x = p.X, y = p.Y, z = p.Z })
		then
			reject(player, "location", now)
			return
		end
		local ok, reason = shields.CanBuy(player, tierId)
		local tier = shields.Tier(tierId)
		if not ok or not tier then
			reject(player, reason or "tier", now)
			return
		end
		-- Spend and equip in the same non-yielding path: no second request can interleave.
		local spent, balance = data.SpendCoins(player, tier.price)
		if not spent then
			reject(player, "coins", now)
			noticeRemote:FireClient(
				player,
				"shield",
				string.format("Not enough coins for the %s.", tier.label)
			)
			return
		end
		shields.Equip(player, tier)
		coinsChanged:FireClient(player, balance)
		publish(player, "equipped")
		noticeRemote:FireClient(player, "shield", string.format("%s equipped.", tier.label))
		Log.info(
			"ShieldService",
			string.format(
				"bought %s by %d -> -%d coins (left %d)",
				tier.id,
				player.UserId,
				tier.price,
				balance
			)
		)
	end)

	-- Shields are lost on death; a new character starts without one.
	local function watch(player: Player, character: Model)
		local humanoid = character:WaitForChild("Humanoid", 10)
		if humanoid and humanoid:IsA("Humanoid") then
			humanoid.Died:Once(function()
				if shields.Clear(player) then
					publish(player, "cleared")
				end
			end)
		end
	end
	local function bind(player: Player)
		player.CharacterAdded:Connect(function(character)
			watch(player, character)
		end)
		if player.Character then
			task.spawn(watch, player, player.Character)
		end
	end
	Players.PlayerAdded:Connect(bind)
	for _, player in Players:GetPlayers() do
		bind(player)
	end
	Players.PlayerRemoving:Connect(function(player)
		shields.Clear(player)
		nextPurchase[player] = nil
		rejectionTimes[player] = nil
	end)
end

return ShieldService
