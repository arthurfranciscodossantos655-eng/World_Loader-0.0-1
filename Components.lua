-- Kit visual da interface.
local Theme = require(script.Parent.Theme)
local Tooltip = require(script.Parent.Tooltip)
local Store = require(script.Parent.Parent.Store)

local Components = {}

Components.FONT = Enum.Font.BuilderSans
Components.FONT_MEDIUM = Enum.Font.BuilderSansMedium
Components.FONT_BOLD = Enum.Font.BuilderSansBold

function Components.create(className: string, props: { [string]: any }?, children: { Instance }?): any
	local instance = Instance.new(className)
	local parent = nil
	if instance:IsA("GuiObject") then
		instance.BorderSizePixel = 0
	end
	if props then
		for key, value in props do
			if key == "Parent" then
				parent = value
			else
				(instance :: any)[key] = value
			end
		end
	end
	if children then
		for _, child in children do
			child.Parent = instance
		end
	end
	instance.Parent = parent
	return instance
end

local create = Components.create

Components.tooltip = Tooltip.attach

function Components.corner(parent: Instance, radius: number?)
	return create("UICorner", { CornerRadius = UDim.new(0, radius or 8), Parent = parent })
end

function Components.stroke(parent: Instance, token: string?)
	local stroke = create("UIStroke", { Thickness = 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Parent = parent })
	Theme.bind(stroke, { Color = token or "Border" })
	return stroke
end

function Components.padding(parent: Instance, all: number, horizontal: number?)
	local h = UDim.new(0, horizontal or all)
	local v = UDim.new(0, all)
	return create("UIPadding", { PaddingLeft = h, PaddingRight = h, PaddingTop = v, PaddingBottom = v, Parent = parent })
end

function Components.list(parent: Instance, spacing: number, horizontal: boolean?)
	return create("UIListLayout", {
		Padding = UDim.new(0, spacing),
		SortOrder = Enum.SortOrder.LayoutOrder,
		FillDirection = if horizontal then Enum.FillDirection.Horizontal else Enum.FillDirection.Vertical,
		VerticalAlignment = if horizontal then Enum.VerticalAlignment.Center else Enum.VerticalAlignment.Top,
		Parent = parent,
	})
end

-- Contêiner transparente que cresce na vertical conforme o conteúdo.
function Components.stack(parent: Instance?, spacing: number, order: number?)
	local frame = create("Frame", {
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		LayoutOrder = order or 0,
		Parent = parent,
	})
	Components.list(frame, spacing)
	return frame
end

function Components.label(props: { [string]: any }, token: string?)
	local label = create("TextLabel", {
		BackgroundTransparency = 1,
		Font = Components.FONT,
		TextSize = 14,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextWrapped = true,
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
	})
	Theme.bind(label, { TextColor3 = token or "Text" })
	for key, value in props do
		if key ~= "Parent" then
			(label :: any)[key] = value
		end
	end
	label.Parent = props.Parent
	return label
end

local VARIANTS = {
	primary = { base = "Accent", hover = "AccentHover", text = "OnAccent" },
	secondary = { base = "SurfaceAlt", hover = "Hover", text = "Text" },
	soft = { base = "AccentSoft", hover = "Hover", text = "Accent" },
	danger = { base = "SurfaceAlt", hover = "Hover", text = "Danger" },
}

function Components.button(props: { [string]: any }, variant: string?, onClick: (() -> ())?)
	local style = VARIANTS[variant or "secondary"]
	local button = create("TextButton", {
		AutoButtonColor = false,
		Font = Components.FONT_BOLD,
		TextSize = 14,
		TextTruncate = Enum.TextTruncate.AtEnd,
		Size = UDim2.new(1, 0, 0, 36),
	})
	Components.corner(button, 12)
	Theme.bind(button, { BackgroundColor3 = style.base, TextColor3 = style.text })
	for key, value in props do
		if key ~= "Parent" and key ~= "Tooltip" then
			(button :: any)[key] = value
		end
	end
	if props.Tooltip then
		Tooltip.attach(button, props.Tooltip)
	end
	button.MouseEnter:Connect(function()
		Theme.bind(button, { BackgroundColor3 = style.hover })
	end)
	button.MouseLeave:Connect(function()
		Theme.bind(button, { BackgroundColor3 = style.base })
	end)
	if onClick then
		button.MouseButton1Click:Connect(onClick)
	end
	button.Parent = props.Parent
	return button
end

-- Linha com botões de mesma largura.
function Components.buttonRow(parent: Instance, order: number, height: number?)
	local row = create("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, height or 34), LayoutOrder = order, Parent = parent })
	Components.list(row, 6, true)
	return row
end

function Components.share(count: number): UDim2
	return UDim2.new(1 / count, -math.ceil(6 * (count - 1) / count), 1, 0)
end

-- Seletor de opções lado a lado. Retorna a função que marca a opção ativa.
function Components.segmented(parent: Instance, order: number, options: { { id: any, text: string, tip: string? } }, onSelect: (any) -> ())
	local holder = create("Frame", { Size = UDim2.new(1, 0, 0, 36), LayoutOrder = order, Parent = parent })
	Theme.bind(holder, { BackgroundColor3 = "SurfaceAlt" })
	Components.corner(holder, 10)
	Components.padding(holder, 3)
	Components.list(holder, 3, true)

	local buttons = {}
	for index, option in options do
		local button = create("TextButton", {
			AutoButtonColor = false,
			Text = option.text,
			Font = Components.FONT_BOLD,
			TextSize = 13,
			Size = UDim2.new(1 / #options, -math.ceil(3 * (#options - 1) / #options), 1, 0),
			LayoutOrder = index,
			Parent = holder,
		})
		Components.corner(button, 8)
		Theme.bind(button, { BackgroundColor3 = "Accent" })
		if option.tip then
			Tooltip.attach(button, option.tip)
		end
		button.MouseButton1Click:Connect(function()
			onSelect(option.id)
		end)
		buttons[index] = button
	end

	return function(selected: any)
		for index, option in options do
			local active = option.id == selected
			buttons[index].BackgroundTransparency = if active then 0 else 1
			Theme.bind(buttons[index], { TextColor3 = if active then "OnAccent" else "TextMuted" })
		end
	end
end

function Components.input(props: { [string]: any })
	local box = create("TextBox", {
		ClearTextOnFocus = false,
		Font = Components.FONT_MEDIUM,
		TextSize = 14,
		Text = "",
		Size = UDim2.new(1, 0, 0, 38),
		ClipsDescendants = true,
	})
	Components.corner(box, 9)
	local stroke = Components.stroke(box)
	Theme.bind(box, { BackgroundColor3 = "SurfaceAlt", TextColor3 = "Text", PlaceholderColor3 = "TextMuted" })
	Components.padding(box, 0, 10)
	for key, value in props do
		if key ~= "Parent" then
			(box :: any)[key] = value
		end
	end
	box.Focused:Connect(function()
		Theme.bind(stroke, { Color = "Accent" })
	end)
	box.FocusLost:Connect(function()
		Theme.bind(stroke, { Color = "Border" })
	end)
	box.Parent = props.Parent
	return box
end

export type CardOptions = { id: string?, badge: string?, collapsible: boolean?, startClosed: boolean? }

-- Cartão com título. Retorna o corpo, o cartão e uma função para abrir/fechar.
function Components.card(parent: Instance, title: string, order: number, options: CardOptions?)
	local settings: CardOptions = options or {}
	local card = create("Frame", {
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		LayoutOrder = order,
		Parent = parent,
	})
	Theme.bind(card, { BackgroundColor3 = "Surface" })
	Components.corner(card, 12)
	Components.stroke(card)
	Components.padding(card, 14)
	Components.list(card, 12)

	local header = create("TextButton", {
		Name = "Header",
		BackgroundTransparency = 1,
		AutoButtonColor = false,
		Text = "",
		Size = UDim2.new(1, 0, 0, 22),
		LayoutOrder = 0,
		Parent = card,
	})

	local offset = 0
	if settings.badge then
		offset = 32
		local badge = create("TextLabel", {
			Text = settings.badge,
			Font = Components.FONT_BOLD,
			TextSize = 13,
			Size = UDim2.fromOffset(22, 22),
			Parent = header,
		})
		Theme.bind(badge, { BackgroundColor3 = "AccentSoft", TextColor3 = "Accent" })
		Components.corner(badge, 11)
	end
	Components.label({
		Text = title,
		Font = Components.FONT_BOLD,
		TextSize = 16,
		Position = UDim2.fromOffset(offset, 0),
		Size = UDim2.new(1, -offset - 24, 1, 0),
		AutomaticSize = Enum.AutomaticSize.None,
		Parent = header,
	})

	local body = Components.stack(card, 10, 1)
	local setOpen = function(_open: boolean) end

	if settings.collapsible then
		local chevron = Components.label({
			TextSize = 20,
			TextXAlignment = Enum.TextXAlignment.Right,
			Size = UDim2.new(1, 0, 1, 0),
			AutomaticSize = Enum.AutomaticSize.None,
			Parent = header,
		}, "TextMuted")

		setOpen = function(open: boolean)
			body.Visible = open
			chevron.Text = if open then "−" else "+"
		end

		-- lembra quais seções ficaram abertas
		local collapsed = Store.get("ui").collapsed
		local id = settings.id or title
		local saved = collapsed[id]
		setOpen(if saved == nil then not settings.startClosed else not saved)
		header.MouseButton1Click:Connect(function()
			setOpen(not body.Visible)
			collapsed[id] = not body.Visible
			Store.touch("ui")
		end)
	end

	return body, card, setOpen
end

-- Linha "rótulo à esquerda, controle à direita".
function Components.row(parent: Instance, text: string, order: number)
	local row = create("Frame", {
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 0, 32),
		LayoutOrder = order,
		Parent = parent,
	})
	Components.label({
		Text = text,
		Size = UDim2.new(0.58, -8, 1, 0),
		AutomaticSize = Enum.AutomaticSize.None,
		Parent = row,
	})
	local slot = create("Frame", {
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.fromScale(1, 0),
		Size = UDim2.fromScale(0.42, 1),
		Parent = row,
	})
	return slot, row
end

function Components.toggle(parent: Instance, onClick: () -> ())
	local button = create("TextButton", {
		Text = "",
		AutoButtonColor = false,
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.fromScale(1, 0.5),
		Size = UDim2.fromOffset(42, 24),
		Parent = parent,
	})
	Components.corner(button, 12)
	local knob = create("Frame", {
		AnchorPoint = Vector2.new(0, 0.5),
		Size = UDim2.fromOffset(18, 18),
		Parent = button,
	})
	Components.corner(knob, 9)
	button.MouseButton1Click:Connect(onClick)

	return function(value: boolean)
		Theme.bind(button, { BackgroundColor3 = if value then "Accent" else "Hover" })
		Theme.bind(knob, { BackgroundColor3 = if value then "OnAccent" else "Background" })
		knob.Position = if value then UDim2.new(1, -21, 0.5, 0) else UDim2.new(0, 3, 0.5, 0)
	end
end

function Components.page(parent: Instance)
	local page = create("ScrollingFrame", {
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, 1),
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollingDirection = Enum.ScrollingDirection.Y,
		ScrollBarThickness = 4,
		VerticalScrollBarInset = Enum.ScrollBarInset.ScrollBar,
		Visible = false,
		Parent = parent,
	})
	Theme.bind(page, { ScrollBarImageColor3 = "Hover" })
	Components.padding(page, 16, 20)
	Components.list(page, 10)
	return page
end

-- Opções grandes, uma embaixo da outra. Retorna a função que marca a escolhida.
function Components.options(parent: Instance, order: number, options: { { id: any, text: string, sub: string? } }, onSelect: (any) -> ())
	local holder = Components.stack(parent, 8, order)
	local strokes, checks = {}, {}
	for index, option in options do
		local button = create("TextButton", {
			AutoButtonColor = false,
			Text = "",
			Size = UDim2.new(1, 0, 0, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			LayoutOrder = index,
			Parent = holder,
		})
		Theme.bind(button, { BackgroundColor3 = "Background" })
		Components.corner(button, 12)
		strokes[index] = Components.stroke(button)
		Components.padding(button, 12, 14)
		Components.list(button, 3)
		Components.label({ Text = option.text, Font = Components.FONT_BOLD, TextSize = 15, LayoutOrder = 1, Parent = button })
		if option.sub then
			Components.label({ Text = option.sub, TextSize = 12, LayoutOrder = 2, Parent = button }, "TextMuted")
		end
		button.MouseButton1Click:Connect(function()
			onSelect(option.id)
		end)
		checks[index] = button
	end

	return function(selected: any)
		for index, option in options do
			local active = option.id == selected
			strokes[index].Thickness = if active then 2 else 1
			Theme.bind(strokes[index], { Color = if active then "Text" else "Border" })
			Theme.bind(checks[index], { BackgroundColor3 = if active then "AccentSoft" else "Background" })
		end
	end
end

return Components
