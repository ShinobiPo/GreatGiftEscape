--!strict
local event = Instance.new("BindableEvent")

local Noise = { Heard = event.Event }

function Noise.Emit(position: Vector3, player: Player?, duration: number?, struckGuard: Model?)
	event:Fire(position, player, duration, struckGuard)
end

return Noise
