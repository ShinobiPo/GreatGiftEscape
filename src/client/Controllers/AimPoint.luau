--!strict
-- One viewport coordinate for the reticle, confirmed hit feedback and shot intent.
-- No client-side damage or authority. The server still casts its own ray.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local AimMode = require(Shared.Combat.AimMode)

local AimPoint = {}

function AimPoint.ScreenPoint(camera: Camera): Vector2
	local centered = AimMode.UsesCenter(
		UserInputService:GetLastInputType().Name,
		UserInputService.MouseEnabled,
		UserInputService.MouseBehavior == Enum.MouseBehavior.LockCenter
	)
	return if centered then camera.ViewportSize / 2 else UserInputService:GetMouseLocation()
end

function AimPoint.Direction(camera: Camera, character: Model, origin: Vector3, range: number): Vector3?
	local point = AimPoint.ScreenPoint(camera)
	local ray = camera:ViewportPointToRay(point.X, point.Y)
	local excluded: { Instance } = { character }
	for _, name in { "Presents", "DroppedGifts" } do
		local folder = Workspace:FindFirstChild(name)
		if folder then
			table.insert(excluded, folder)
		end
	end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = excluded
	local distance = range + (ray.Origin - origin).Magnitude
	-- Cover between the camera and the shooter can cross the reticle during a shoulder transition.
	-- Start the convergence ray at the shooter plane; the server still tests cover from the body.
	local start = math.max(0, (origin - ray.Origin):Dot(ray.Direction))
	local castOrigin = ray.Origin + ray.Direction * start
	local hit = Workspace:Raycast(castOrigin, ray.Direction * (distance - start), params)
	local target = if hit then hit.Position else ray.Origin + ray.Direction * distance
	local direction = target - origin
	if direction.Magnitude <= 0.01 or direction:Dot(ray.Direction) <= 0 then
		return ray.Direction.Unit
	end
	return direction.Unit
end

return AimPoint
