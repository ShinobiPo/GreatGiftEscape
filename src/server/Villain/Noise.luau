--!strict
local event = Instance.new("BindableEvent")

local Noise = { Heard = event.Event }

function Noise.Emit(position: Vector3, player: Player?, duration: number?)
	event:Fire(position, player, duration)
end

return Noise
