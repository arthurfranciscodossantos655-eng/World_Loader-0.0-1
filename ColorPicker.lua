-- Seletor de cor HSV/RGB/HEX (reescrito; baseado na ideia do módulo de Brambus230605).
local Theme = require(script.Parent.Theme)
local UI = require(script.Parent.Components)
local t = require(script.Parent.Parent.I18n).t
local create = UI.create

local ColorPicker = {}

local host: GuiObject
local widget: DockWidgetPluginGui
local active: (() -> ())? = nil -- fecha o seletor aberto (cancelando)

function ColorPicker.init(root: GuiObject, dockWidget: DockWidgetPluginGui, maid)
	host = root
	widget = dockWidget
	maid:Give(function()
		if active then
			active()
		end
	end)
end

-- onDone só é chamado quando o usuário confirma com OK; Cancel mantém a cor original.
function ColorPicker.open(title: string, initial: Color3, onDone: (Color3) -> ())
	if active then
		active()
	end

	local hue, sat, val = initial:ToHSV()
	local color = initial
	local connections: { RBXScriptConnection } = {}
	local capture: TextButton? = nil

	local overlay = create("TextButton", {
		Text = "",
		AutoButtonColor = false,
		BackgroundColor3 = Color3.new(0, 0, 0),
		BackgroundTransparency = 0.4,
		Size = UDim2.fromScale(1, 1),
		ZIndex = 45,
		Parent = host,
	})

	local card = create("ScrollingFrame", {
		Active = true,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.new(1, -32, 1, -32),
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollBarThickness = 4,
		Parent = overlay,
	})
	create("UISizeConstraint", { MaxSize = Vector2.new(420, 470), Parent = card })
	Theme.bind(card, { BackgroundColor3 = "Surface" })
	UI.corner(card, 12)
	UI.stroke(card)
	UI.padding(card, 14)
	UI.list(card, 10)

	UI.label({ Text = title, Font = UI.FONT_BOLD, TextSize = 15, LayoutOrder = 1, Parent = card })

	local pickers = create("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 170), LayoutOrder = 2, Parent = card })

	local square = create("TextButton", {
		Text = "",
		AutoButtonColor = false,
		BackgroundColor3 = Color3.new(1, 1, 1),
		Size = UDim2.new(1, -36, 1, 0),
		Parent = pickers,
	})
	local rainbow = {}
	for i = 0, 6 do
		table.insert(rainbow, ColorSequenceKeypoint.new(i / 6, Color3.fromHSV(i / 6, 1, 1)))
	end
	create("UIGradient", { Color = ColorSequence.new(rainbow), Parent = square })

	local whiteLayer = create("Frame", { BackgroundColor3 = Color3.new(1, 1, 1), Size = UDim2.fromScale(1, 1), Parent = square })
	create("UIGradient", {
		Rotation = 90,
		Transparency = NumberSequence.new(1, 0),
		Parent = whiteLayer,
	})
	local cursor = create("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Size = UDim2.fromOffset(12, 12),
		BackgroundTransparency = 1,
		ZIndex = 2,
		Parent = square,
	})
	UI.corner(cursor, 6)
	create("UIStroke", { Thickness = 2, Color = Color3.new(0, 0, 0), Parent = cursor })

	local slider = create("TextButton", {
		Text = "",
		AutoButtonColor = false,
		BackgroundColor3 = Color3.new(1, 1, 1),
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.fromScale(1, 0),
		Size = UDim2.new(0, 24, 1, 0),
		Parent = pickers,
	})
	local sliderGradient = create("UIGradient", { Rotation = 90, Parent = slider })
	local sliderCursor = create("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Size = UDim2.new(1, 8, 0, 4),
		BackgroundColor3 = Color3.new(1, 1, 1),
		Parent = pickers,
	})
	create("UIStroke", { Thickness = 1, Color = Color3.new(0, 0, 0), Parent = sliderCursor })

	local grid = create("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 3, Parent = card })
	create("UIGridLayout", {
		CellSize = UDim2.new(1 / 3, -6, 0, 46),
		CellPadding = UDim2.fromOffset(9, 6),
		SortOrder = Enum.SortOrder.LayoutOrder,
		Parent = grid,
	})

	local boxes: { [string]: TextBox } = {}
	for index, name in { "Hue", "Sat", "Val", "Red", "Green", "Blue" } do
		local cell = create("Frame", { BackgroundTransparency = 1, LayoutOrder = index, Parent = grid })
		UI.label({ Text = t(({ Hue = "Matiz", Sat = "Saturação", Val = "Brilho", Red = "Vermelho", Green = "Verde", Blue = "Azul" })[name]), TextSize = 11, Parent = cell }, "TextMuted")
		boxes[name] = UI.input({ Position = UDim2.new(0, 0, 0, 16), Size = UDim2.new(1, 0, 0, 30), Parent = cell })
	end

	local hexRow = create("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 32), LayoutOrder = 4, Parent = card })
	local before = create("Frame", { BackgroundColor3 = initial, Size = UDim2.new(0, 34, 1, 0), Parent = hexRow })
	UI.corner(before, 6)
	local preview = create("Frame", { Position = UDim2.fromOffset(40, 0), Size = UDim2.new(0, 34, 1, 0), Parent = hexRow })
	UI.corner(preview, 6)
	UI.stroke(preview)
	boxes.HEX = UI.input({ Position = UDim2.fromOffset(84, 0), Size = UDim2.new(1, -84, 1, 0), Parent = hexRow })

	local function refresh()
		preview.BackgroundColor3 = color
		cursor.Position = UDim2.fromScale(hue, 1 - sat)
		sliderCursor.Position = UDim2.new(1, -12, 1 - val, 0)
		sliderGradient.Color = ColorSequence.new(Color3.fromHSV(hue, sat, 1), Color3.new(0, 0, 0))
		boxes.Hue.Text = tostring(math.round(hue * 359))
		boxes.Sat.Text = tostring(math.round(sat * 255))
		boxes.Val.Text = tostring(math.round(val * 255))
		boxes.Red.Text = tostring(math.round(color.R * 255))
		boxes.Green.Text = tostring(math.round(color.G * 255))
		boxes.Blue.Text = tostring(math.round(color.B * 255))
		boxes.HEX.Text = "#" .. string.upper(color:ToHex())
	end

	local function setHSV(h: number, s: number, v: number)
		hue, sat, val = h, s, v
		color = Color3.fromHSV(h, s, v)
		refresh()
	end

	local function setColor(newColor: Color3)
		color = newColor
		hue, sat, val = newColor:ToHSV()
		refresh()
	end

	for _, name in { "Hue", "Sat", "Val" } do
		boxes[name].FocusLost:Connect(function()
			local number = tonumber(boxes[name].Text)
			if not number or number ~= number then
				refresh()
				return
			end
			local limit = if name == "Hue" then 359 else 255
			local alpha = math.clamp(number, 0, limit) / limit
			setHSV(
				if name == "Hue" then alpha else hue,
				if name == "Sat" then alpha else sat,
				if name == "Val" then alpha else val
			)
		end)
	end

	for _, name in { "Red", "Green", "Blue" } do
		boxes[name].FocusLost:Connect(function()
			local number = tonumber(boxes[name].Text)
			if not number or number ~= number then
				refresh()
				return
			end
			local alpha = math.clamp(number, 0, 255) / 255
			setColor(Color3.new(
				if name == "Red" then alpha else color.R,
				if name == "Green" then alpha else color.G,
				if name == "Blue" then alpha else color.B
			))
		end)
	end

	boxes.HEX.FocusLost:Connect(function()
		local ok, result = pcall(Color3.fromHex, boxes.HEX.Text)
		if ok then
			setColor(result)
		else
			refresh()
		end
	end)

	local function stopDrag()
		if capture then
			capture:Destroy()
			capture = nil
		end
	end

	-- Arraste: uma camada invisível recebe o mouse até o botão ser solto.
	local function beginDrag(area: GuiObject, apply: (number, number) -> ())
		local function update(x: number, y: number)
			local size = area.AbsoluteSize
			if size.X <= 0 or size.Y <= 0 then
				return
			end
			apply(
				math.clamp((x - area.AbsolutePosition.X) / size.X, 0, 1),
				math.clamp((y - area.AbsolutePosition.Y) / size.Y, 0, 1)
			)
		end

		stopDrag()
		local mouse = widget:GetRelativeMousePosition()
		update(mouse.X, mouse.Y)

		local layer = create("TextButton", { Text = "", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 100, Parent = overlay })
		capture = layer
		layer.MouseMoved:Connect(update)
		layer.MouseButton1Up:Connect(stopDrag)
		layer.MouseButton1Down:Connect(stopDrag)
		layer.MouseLeave:Connect(stopDrag)
		layer.InputEnded:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.MouseButton1 then
				stopDrag()
			end
		end)
	end

	local function makeDraggable(area: GuiButton, apply: (number, number) -> ())
		area.MouseButton1Down:Connect(function()
			beginDrag(area, apply)
		end)
		area.InputEnded:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.MouseButton1 then
				stopDrag()
			end
		end)
	end

	makeDraggable(square, function(x, y)
		setHSV(x, 1 - y, val)
	end)
	makeDraggable(slider, function(_, y)
		setHSV(hue, sat, 1 - y)
	end)

	table.insert(connections, widget.WindowFocusReleased:Connect(stopDrag))

	local function close()
		active = nil
		stopDrag()
		for _, connection in connections do
			connection:Disconnect()
		end
		overlay:Destroy()
	end
	active = close

	local buttons = create("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 36), LayoutOrder = 5, Parent = card })
	UI.list(buttons, 8, true)
	UI.button({ Text = t("Cancelar"), Size = UDim2.new(0.5, -4, 1, 0), LayoutOrder = 1, Parent = buttons }, "secondary", close)
	UI.button({ Text = "OK", Size = UDim2.new(0.5, -4, 1, 0), LayoutOrder = 2, Parent = buttons }, "primary", function()
		local chosen = color
		close()
		onDone(chosen)
	end)

	refresh()
end

return ColorPicker
