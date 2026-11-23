--!strict
-- Visual tokens and small builders from the Figma gameplay UI (GGE / Components).
-- Source of truth for the look: https://www.figma.com/design/vHpGlYYxeGqWIfccfgECsd (desktop 2-130, mobile 2-371).
local Theme = {}

Theme.Colors = {
	Ink = Color3.fromHex("111C2B"),
	Panel = Color3.fromHex("192A3B"),
	Stroke = Color3.fromHex("2C4157"),
	Snow = Color3.fromHex("F5F7F2"),
	Muted = Color3.fromHex("9FB0C2"),
	Cranberry = Color3.fromHex("F16675"),
	Evergreen = Color3.fromHex("4BC89C"),
	Gold = Color3.fromHex("FFD27A"),
	Cyan = Color3.fromHex("80EBF4"),
	Track = Color3.fromHex("2A3B4E"),
}

Theme.Risk = {
	Safe = Theme.Colors.Evergreen,
	Low = Theme.Colors.Cyan,
	Medium = Theme.Colors.Gold,
	High = Theme.Colors.Cranberry,
	Unknown = Theme.Colors.Muted,
}

-- Barlow Condensed and Inter are not built into Roblox; Oswald and Builder Sans are the closest
-- built-in condensed display and UI faces.
Theme.Display = Font.fromEnum(Enum.Font.Oswald)
Theme.UI = Font.new("rbxasset://fonts/families/BuilderSans.json", Enum.FontWeight.Medium)
Theme.UIBold = Font.new("rbxasset://fonts/families/BuilderSans.json", Enum.FontWeight.Bold)

Theme.Radius = 12
Theme.Gap = 8
Theme.Margin = 16

function Theme.Panel(parent: Instance, name: string, size: Vector2): Frame
	local frame = Instance.new("Frame")
	frame.Name = name
	frame.Size = UDim2.fromOffset(size.X, size.Y)
	frame.BackgroundColor3 = Theme.Colors.Ink
	frame.BackgroundTransparency = 0.08
	frame.BorderSizePixel = 0
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, Theme.Radius)
	corner.Parent = frame
	local stroke = Instance.new("UIStroke")
	stroke.Name = "Stroke"
	stroke.Color = Theme.Colors.Stroke
	stroke.Thickness = 1
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Parent = frame
	frame.Parent = parent
	return frame
end

function Theme.Text(
	parent: Instance,
	name: string,
	font: Font,
	size: number,
	color: Color3,
	position: UDim2,
	frameSize: UDim2,
	align: Enum.TextXAlignment?
): TextLabel
	local text = Instance.new("TextLabel")
	text.Name = name
	text.BackgroundTransparency = 1
	text.FontFace = font
	text.TextSize = size
	text.TextColor3 = color
	text.Position = position
	text.Size = frameSize
	text.TextXAlignment = align or Enum.TextXAlignment.Left
	text.TextYAlignment = Enum.TextYAlignment.Center
	text.TextTruncate = Enum.TextTruncate.AtEnd
	text.Text = ""
	text.Parent = parent
	return text
end

-- A rounded progress bar; returns the track and the fill (size the fill's X scale).
function Theme.Bar(
	parent: Instance,
	name: string,
	color: Color3,
	position: UDim2,
	size: UDim2
): (Frame, Frame)
	local track = Instance.new("Frame")
	track.Name = name
	track.BackgroundColor3 = Theme.Colors.Track
	track.BorderSizePixel = 0
	track.Position = position
	track.Size = size
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(1, 0)
	corner.Parent = track
	local fill = Instance.new("Frame")
	fill.Name = "Fill"
	fill.BackgroundColor3 = color
	fill.BorderSizePixel = 0
	fill.Size = UDim2.fromScale(1, 1)
	corner:Clone().Parent = fill
	fill.Parent = track
	track.Parent = parent
	return track, fill
end

return Theme
