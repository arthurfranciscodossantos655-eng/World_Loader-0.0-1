-- Logo do WorldLoader: um marcador de mapa sobre um quadrado em degradê.
-- Na janela ela é desenhada com Frames, então não precisa de upload.
local Logo = {}

-- Ícone do botão na barra do Studio. Depois de enviar WorldLoader_logo.png para o Roblox,
-- troque o número abaixo pelo ID da imagem.
Logo.TOOLBAR_ICON = "rbxassetid://78133964354631"

local TOP = Color3.fromRGB(79, 124, 255)
local BOTTOM = Color3.fromRGB(139, 92, 246)
local WHITE = Color3.fromRGB(255, 255, 255)

-- medidas numa grade de 36 x 36
local function shape(parent: Instance, x: number, y: number, width: number, height: number, color: Color3, radius: number, zindex: number): Frame
	local frame = Instance.new("Frame")
	frame.BorderSizePixel = 0
	frame.BackgroundColor3 = color
	frame.AnchorPoint = Vector2.new(0.5, 0.5)
	frame.Position = UDim2.fromScale(x / 36, y / 36)
	frame.Size = UDim2.fromScale(width / 36, height / 36)
	frame.ZIndex = zindex
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(radius, 0)
	corner.Parent = frame
	frame.Parent = parent
	return frame
end

function Logo.create(parent: Instance, size: number): Frame
	local tile = Instance.new("Frame")
	tile.Name = "Logo"
	tile.BorderSizePixel = 0
	tile.BackgroundColor3 = WHITE
	tile.Size = UDim2.fromOffset(size, size)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0.28, 0)
	corner.Parent = tile
	local gradient = Instance.new("UIGradient")
	gradient.Color = ColorSequence.new(TOP, BOTTOM)
	gradient.Rotation = 45
	gradient.Parent = tile

	shape(tile, 18, 30.5, 14, 2.5, WHITE, 0.5, 1).BackgroundTransparency = 0.6 -- sombra no chão
	shape(tile, 18, 19.36, 9, 9, WHITE, 0, 2).Rotation = 45 -- ponta do marcador
	shape(tile, 18, 13, 18, 18, WHITE, 0.5, 3) -- cabeça
	shape(tile, 18, 13, 7, 7, Color3.fromRGB(105, 110, 250), 0.5, 4) -- furo

	tile.Parent = parent
	return tile
end

return Logo
