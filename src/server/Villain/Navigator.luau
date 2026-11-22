--!strict
local PathfindingService = game:GetService("PathfindingService")
local Workspace = game:GetService("Workspace")
local Policy = require(script.Parent.Policy)

local Navigator = {}

local function toPosition(position: Vector3): Policy.Position
	return { x = position.X, y = position.Y, z = position.Z }
end

function Navigator.HorizontalDistance(a: Vector3, b: Vector3): number
	return Vector2.new(a.X - b.X, a.Z - b.Z).Magnitude
end

function Navigator.Project(position: Vector3, depth: number, ray: RaycastParams): (Vector3?, Instance?)
	local hit = Workspace:Raycast(position, Vector3.new(0, -depth, 0), ray)
	if hit and hit.Normal.Y > 0 then
		return hit.Position, hit.Instance
	end
	return nil, nil
end

function Navigator.Fallbacks(
	center: Vector3,
	origin: Vector3,
	radii: { number },
	depth: number,
	ray: RaycastParams,
	usable: (Vector3) -> boolean
): { Vector3 }
	local goals = Policy.FallbackGoals(toPosition(center), toPosition(origin), radii, function(sample)
		-- Sample street level first. A ray from the carrier would hit the same roof again.
		local goal = Navigator.Project(Vector3.new(sample.x, origin.Y, sample.z), depth, ray)
		return if goal and usable(goal) then toPosition(goal) else nil
	end)
	local result = {}
	for _, point in goals do
		table.insert(result, Vector3.new(point.x, point.y, point.z))
	end
	return result
end

function Navigator.new(
	admitPath: () -> boolean,
	inBounds: (Vector3) -> boolean,
	agentRadius: number,
	agentHeight: number,
	targetMove: number,
	waypointRadius: number,
	rootHeight: number,
	verticalTolerance: number
)
	local generation = 0
	local busy = false
	local requestGoal: Vector3? = nil
	local result: { PathWaypoint }? = nil
	local waypoints: { PathWaypoint }? = nil
	local destination: Vector3? = nil
	local index, lastIssued = 1, 0
	local followGoal: Vector3?
	local arrivalRadius: number?
	local navigation = {}

	function navigation.Reset()
		generation += 1
		requestGoal, result, waypoints, destination = nil, nil, nil, nil
		index, lastIssued = 1, 0
		followGoal, arrivalRadius = nil, nil
	end

	function navigation.AtGoal(position: Vector3, goal: Vector3, radius: number?): boolean
		return Policy.AtFloorGoal(
			toPosition(position),
			toPosition(goal),
			rootHeight,
			radius or waypointRadius,
			verticalTolerance
		)
	end

	-- An empty result is a completed failure. Nil means the probe is still pending.
	function navigation.Probe(start: Vector3, goal: Vector3): { PathWaypoint }?
		if result and requestGoal == goal then
			local points = result
			result, requestGoal = nil, nil
			return points
		end
		if busy or not admitPath() then
			return nil
		end

		busy = true
		requestGoal = goal
		result = nil
		local ticket = generation
		task.spawn(function()
			local path = PathfindingService:CreatePath({
				AgentRadius = agentRadius,
				AgentHeight = agentHeight,
				AgentCanJump = false,
				AgentCanClimb = false,
			})
			local ok = pcall(function()
				path:ComputeAsync(start, goal)
			end)
			local points = if ok and path.Status == Enum.PathStatus.Success then path:GetWaypoints() else {}
			path:Destroy()
			busy = false
			if ticket ~= generation then
				return
			end
			for _, point in points do
				if not inBounds(point.Position) then
					result = {}
					return
				end
			end
			local finish = points[#points]
			result = if finish
					and Policy.AtFloorGoal(
						toPosition(finish.Position),
						toPosition(goal),
						0,
						waypointRadius,
						verticalTolerance
					)
				then points
				else {}
		end)
		return nil
	end

	function navigation.Use(goal: Vector3, points: { PathWaypoint }, radius: number?)
		destination, waypoints, arrivalRadius = goal, points, radius
		index, lastIssued = 1, 0
	end

	function navigation.Move(humanoid: Humanoid, root: Part): string
		local goal = destination
		if goal and navigation.AtGoal(root.Position, goal, arrivalRadius) then
			return "arrived"
		end
		local points = waypoints
		if points then
			-- The first waypoint is the path start, and Roblox may report it at root height.
			while
				points[index]
				and Navigator.HorizontalDistance(root.Position, points[index].Position) <= waypointRadius
			do
				index += 1
			end
			local point = points[index]
			if index ~= lastIssued then
				lastIssued = index
				if point then
					humanoid:MoveTo(point.Position)
				elseif goal and arrivalRadius then
					humanoid:MoveTo(goal)
				end
			end
		end
		return "moving"
	end

	function navigation.Follow(humanoid: Humanoid, root: Part, goal: Vector3): string
		if navigation.AtGoal(root.Position, goal) then
			return "arrived"
		end
		if destination and (goal - destination).Magnitude < targetMove then
			return navigation.Move(humanoid, root)
		end
		if not requestGoal then
			followGoal = goal
		end
		local pending = followGoal or goal
		local points = navigation.Probe(root.Position, pending)
		if points then
			followGoal = nil
			if #points == 0 then
				return "failed"
			end
			navigation.Use(pending, points)
		end
		return navigation.Move(humanoid, root)
	end

	return navigation
end

return Navigator
