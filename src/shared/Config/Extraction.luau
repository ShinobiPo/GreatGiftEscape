--!strict

type Position = { x: number, y: number, z: number }
type Point = { id: string, position: Position, radius: number }

-- Placeholder points on open village streets. S2-2 owns tuning and channel settings.
local Extraction: { POINTS: { Point } } = {
	POINTS = {
		{ id = "west", position = { x = -20, y = 3, z = -12 }, radius = 6 },
		{ id = "east", position = { x = 20, y = 3, z = 24 }, radius = 6 },
	},
}

return Extraction
