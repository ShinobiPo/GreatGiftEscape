--!strict
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local config = require(Shared.Config.GameConfig).Sleigh
local Log = require(Shared.Util.Log)
local Remotes = require(Shared.Remotes)

type DataService = typeof(require(script.Parent.DataService))
type RoundService = typeof(require(script.Parent.RoundService))
type MovementGuard = typeof(require(script.Parent.MovementGuard))
local movement: MovementGuard
local data: DataService
local round: RoundService
local BankService = {}

function BankService.Init(services: { [string]: any })
	data = services.DataService
	movement = services.MovementGuard
	round = services.RoundService
end

local function distanceToBox(position: Vector3, part: BasePart): number
	local point = part.CFrame:PointToObjectSpace(position)
	local half = part.Size / 2
	local nearest = Vector3.new(
		math.clamp(point.X, -half.X, half.X),
		math.clamp(point.Y, -half.Y, half.Y),
		math.clamp(point.Z, -half.Z, half.Z)
	)
	return (point - nearest).Magnitude
end

function BankService.Start()
	local zone = Workspace:WaitForChild("Sleigh"):WaitForChild("BankZone")
	assert(zone:IsA("BasePart"), "Workspace.Sleigh.BankZone must be a BasePart")
	local folder = ReplicatedStorage:WaitForChild(Remotes.FOLDER_NAME)
	local requestBank = folder:WaitForChild(Remotes.REQUEST_BANK) :: RemoteEvent
	local coinsChanged = folder:WaitForChild(Remotes.COINS_CHANGED) :: RemoteEvent
	local carryChanged = folder:WaitForChild(Remotes.CARRY_CHANGED) :: RemoteEvent

	local attempts: { [Player]: { number } } = {}
	local rejectionTimes: { [Player]: { [string]: number } } = {}
	Players.PlayerRemoving:Connect(function(player)
		attempts[player] = nil
		rejectionTimes[player] = nil
	end)

	local function admit(player: Player): boolean
		local now = os.clock()
		local times = attempts[player]
		if not times then
			times = {}
			attempts[player] = times
		end
		while times[1] and now - times[1] >= 1 do
			table.remove(times, 1)
		end
		if #times >= config.BANK_REQUESTS_PER_SECOND then
			return false
		end
		table.insert(times, now)
		return true
	end

	local function reject(player: Player, reason: string)
		local now = os.clock()
		local times = rejectionTimes[player]
		if not times then
			times = {}
			rejectionTimes[player] = times
		end
		local last = times[reason]
		if not last or now - last >= config.REJECTION_LOG_INTERVAL then
			times[reason] = now
			Log.info("BankService", string.format("reject %s by %d", reason, player.UserId))
		end
	end

	local function bank(player: Player, ...: unknown)
		if player.Parent ~= Players then
			return
		end
		if not admit(player) then
			reject(player, "rate")
			return
		end
		if select("#", ...) ~= 0 then
			reject(player, "args")
			return
		end
		if not round.IsRoundActive() then
			reject(player, "round")
			return
		end
		local character = player.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if not character or not humanoid or humanoid.Health <= 0 or not root or not root:IsA("BasePart") then
			reject(player, "alive")
			return
		end
		local position = root.Position
		if not movement.Observe(player, character, position) then
			reject(player, "speed")
			return
		end
		if
			not (
				zone:IsDescendantOf(Workspace)
				and distanceToBox(position, zone) <= config.BANK_RANGE + config.BANK_TOLERANCE
			)
		then
			reject(player, "distance")
			return
		end

		local count, value, coins, capacity = data.BankCarried(player)
		if count == 0 then
			reject(player, "empty")
			return
		end
		coinsChanged:FireClient(player, coins)
		carryChanged:FireClient(player, 0, capacity)
		Log.info(
			"BankService",
			string.format("bank by %d -> %d gifts, +%d coins (total %d)", player.UserId, count, value, coins)
		)
	end

	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "BankPrompt"
	prompt.ActionText = "Bank gifts"
	prompt.ObjectText = "Sleigh"
	prompt.HoldDuration = 0
	prompt.MaxActivationDistance = config.BANK_RANGE
	prompt.Triggered:Connect(bank)
	requestBank.OnServerEvent:Connect(bank)
	prompt.Parent = zone
end

return BankService
