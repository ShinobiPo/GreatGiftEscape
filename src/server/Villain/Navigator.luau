--!strict
local PathfindingService = game:GetService("PathfindingService")

local Navigator = {}

function Navigator.HorizontalDistance(a: Vector3, b: Vector3): number
	return Vector2.new(a.X - b.X, a.Z - b.Z).Magnitude
end

function Navigator.new(
	admitPath: () -> boolean,
	inBounds: (Vector3) -> boolean,
	agentRadius: number,
	agentHeight: number,
	targetMove: number,
	waypointRadius: number
)
	local generation = 0
	local busy = false
	local waypoints: { PathWaypoint }? = nil
	local destination: Vector3? = nil
	local index, lastIssued = 1, 0
	local failed = false
	local navigation = {}

	function navigation.Reset()
		generation += 1
		waypoints, destination = nil, nil
		failed = false
		index, lastIssued = 1, 0
	end

	function navigation.Follow(humanoid: Humanoid, root: Part, goal: Vector3): string
		if Navigator.HorizontalDistance(root.Position, goal) <= waypointRadius then
			return "arrived"
		end
		if failed then
			return "failed"
		end

		local oldGoal = destination
		if not busy and (not oldGoal or (goal - oldGoal).Magnitude >= targetMove) and admitPath() then
			busy = true
			destination = goal
			local ticket = generation
			local start = root.Position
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
				local points = if ok and path.Status == Enum.PathStatus.Success
					then path:GetWaypoints()
					else {}
				path:Destroy()
				busy = false
				if ticket ~= generation then
					return
				end
				for _, point in points do
					if not inBounds(point.Position) then
						failed = true
						return
					end
				end
				failed = #points == 0
				waypoints = points
				index, lastIssued = 1, 0
			end)
		end

		local points = waypoints
		if points then
			while
				points[index]
				and Navigator.HorizontalDistance(root.Position, points[index].Position) <= waypointRadius
			do
				index += 1
			end
			local point = points[index]
			if not point then
				waypoints, destination = nil, nil
			elseif index ~= lastIssued then
				lastIssued = index
				humanoid:MoveTo(point.Position)
			end
		end
		return "moving"
	end

	return navigation
end

return Navigator
