-- Diálogos (carregando, erro, confirmação, listas) desenhados dentro da própria janela do plugin.
local RunService = game:GetService("RunService")

local Theme = require(script.Parent.UI.Theme)
local UI = require(script.Parent.UI.Components)
local create = UI.create
local t = require(script.Parent.I18n).t

local LOADING_ICON = "rbxassetid://100596139540826"
local ERROR_ICON = "rbxassetid://102505264519025"

local module = {}

local host: GuiObject
local widget: DockWidgetPluginGui
local current = {} -- um diálogo por camada: menu, loading, message

local LAYERS = { menu = 40, loading = 50, message = 60 }

function module.init(root: GuiObject, dockWidget: DockWidgetPluginGui, maid)
	host = root
	widget = dockWidget
	maid:Give(function()
		for _, dialog in table.clone(current) do
			dialog:Kill()
		end
	end)
end

local Dialog = {}
Dialog.__index = Dialog

function Dialog:Kill()
	if self.dead then
		return
	end
	self.dead = true
	if self.spin then
		self.spin:Disconnect()
		self.spin = nil
	end
	if current[self.layer] == self then
		current[self.layer] = nil
	end
	self.overlay:Destroy()
	if self.onClosed then
		local callback = self.onClosed
		self.onClosed = nil
		task.spawn(callback)
	end
end

-- Cria o fundo escurecido e o cartão central de uma camada.
local function open(layer: string, closeOnBackdrop: boolean?)
	if current[layer] then
		current[layer]:Kill()
	end
	widget.Enabled = true

	local dialog = setmetatable({ layer = layer }, Dialog)

	local overlay = create("TextButton", {
		Name = layer,
		Text = "",
		AutoButtonColor = false,
		BackgroundColor3 = Color3.new(0, 0, 0),
		BackgroundTransparency = 0.4,
		Size = UDim2.fromScale(1, 1),
		ZIndex = LAYERS[layer],
		Parent = host,
	})

	local card = create("TextButton", { -- TextButton para o clique não vazar para o fundo
		Text = "",
		AutoButtonColor = false,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.new(1, -32, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		Parent = overlay,
	})
	Theme.bind(card, { BackgroundColor3 = "Surface" })
	UI.corner(card, 12)
	UI.stroke(card)
	UI.padding(card, 16)
	UI.list(card, 12).HorizontalAlignment = Enum.HorizontalAlignment.Center

	if closeOnBackdrop then
		overlay.MouseButton1Click:Connect(function()
			dialog:Kill()
		end)
	end

	dialog.overlay = overlay
	dialog.card = card
	current[layer] = dialog
	return dialog
end

local function addIcon(dialog, image: string, token: string)
	local icon = create("ImageLabel", {
		BackgroundTransparency = 1,
		Size = UDim2.fromOffset(48, 48),
		Image = image,
		LayoutOrder = 1,
		Parent = dialog.card,
	})
	Theme.bind(icon, { ImageColor3 = token })
	return icon
end

-- TextBox somente leitura: permite copiar links e mensagens de erro.
local function addMessage(dialog, text: string)
	local box = create("TextBox", {
		BackgroundTransparency = 1,
		TextEditable = false,
		ClearTextOnFocus = false,
		MultiLine = true,
		TextWrapped = true,
		Font = UI.FONT,
		TextSize = 13,
		Text = text,
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		LayoutOrder = 2,
		Parent = dialog.card,
	})
	Theme.bind(box, { TextColor3 = "Text" })
	return box
end

local LoadingMethods = setmetatable({}, Dialog)
LoadingMethods.__index = LoadingMethods

function LoadingMethods:ChangeText(text: string)
	if not self.dead then
		self.message.Text = text
	end
end

-- Com onCancel o botão cancela a operação; sem ele, apenas oculta o diálogo.
function module.loading(text: string, onCancel: (() -> ())?)
	local dialog = open("loading")
	setmetatable(dialog, LoadingMethods)
	dialog.icon = addIcon(dialog, LOADING_ICON, "Accent")
	dialog.message = addMessage(dialog, text)
	UI.button({ Text = if onCancel then t("Cancelar") else t("Ocultar"), LayoutOrder = 3, Parent = dialog.card }, "secondary", function()
		dialog:Kill()
		if onCancel then
			onCancel()
		end
	end)
	dialog.spin = RunService.Heartbeat:Connect(function(deltaTime)
		dialog.icon.Rotation += deltaTime * 300
	end)
	return dialog
end

local function message(text: string, image: string, token: string)
	local dialog = open("message")
	addIcon(dialog, image, token)
	addMessage(dialog, text)
	UI.button({ Text = "OK", LayoutOrder = 3, Parent = dialog.card }, "primary", function()
		dialog:Kill()
	end)
	return dialog
end

function module.error(text: string)
	return message(text, ERROR_ICON, "Danger")
end

-- Pausa a thread até o usuário responder. Fechar ou substituir o diálogo conta como "não".
function module.confirm(text: string): boolean
	local thread = coroutine.running()
	local answer = false
	local dialog = open("message")
	addIcon(dialog, ERROR_ICON, "Warning")
	addMessage(dialog, text)

	local buttons = create("Frame", {
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 0, 36),
		LayoutOrder = 3,
		Parent = dialog.card,
	})
	UI.list(buttons, 8, true)
	UI.button({ Text = t("Cancelar"), Size = UDim2.new(0.5, -4, 1, 0), LayoutOrder = 1, Parent = buttons }, "secondary", function()
		dialog:Kill()
	end)
	UI.button({ Text = t("Continuar"), Size = UDim2.new(0.5, -4, 1, 0), LayoutOrder = 2, Parent = buttons }, "primary", function()
		answer = true
		dialog:Kill()
	end)

	dialog.onClosed = function()
		if coroutine.status(thread) == "suspended" then
			task.spawn(thread, answer)
		end
	end

	return coroutine.yield()
end

export type MenuItem = { title: string, subtitle: string?, selected: boolean?, onClick: () -> (), onDelete: (() -> ())? }

-- Lista de opções rolável (histórico, materiais, saves, modos de elevação).
function module.menu(title: string, items: { MenuItem }, footer: { text: string, run: () -> () }?)
	local dialog = open("menu", true)
	UI.label({ Text = title, Font = UI.FONT_BOLD, TextSize = 15, LayoutOrder = 1, Parent = dialog.card })

	local scroll = create("ScrollingFrame", {
		BackgroundTransparency = 1,
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollingDirection = Enum.ScrollingDirection.Y,
		ScrollBarThickness = 5,
		VerticalScrollBarInset = Enum.ScrollBarInset.ScrollBar,
		LayoutOrder = 2,
		Parent = dialog.card,
	})
	Theme.bind(scroll, { ScrollBarImageColor3 = "Accent" })
	local layout = UI.list(scroll, 6)

	-- A altura acompanha o conteúdo, limitada à altura da janela.
	local function resize()
		local available = math.max(host.AbsoluteSize.Y - 210, 80)
		scroll.Size = UDim2.new(1, 0, 0, math.min(layout.AbsoluteContentSize.Y, available))
	end
	layout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(resize)
	local hostConnection = host:GetPropertyChangedSignal("AbsoluteSize"):Connect(resize)
	dialog.onClosed = function()
		hostConnection:Disconnect()
	end

	for index, item in items do
		local row = create("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = index, Parent = scroll })
		local button = UI.button({
			Text = "",
			Size = UDim2.new(1, if item.onDelete then -38 else 0, 0, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			Parent = row,
		}, "secondary", function()
			dialog:Kill()
			item.onClick()
		end)
		UI.padding(button, 8, 10)
		UI.list(button, 3)
		UI.label({ Text = item.title, Font = UI.FONT_MEDIUM, LayoutOrder = 1, Parent = button },
			if item.selected then "Accent" else "Text")
		if item.subtitle then
			UI.label({ Text = item.subtitle, TextSize = 12, LayoutOrder = 2, Parent = button }, "TextMuted")
		end
		if item.onDelete then
			UI.button({ Text = "✕", AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(1, 0), Size = UDim2.fromOffset(32, 32), Parent = row }, "danger", function()
				dialog:Kill()
				item.onDelete()
			end)
		end
	end

	if footer then
		UI.button({ Text = footer.text, LayoutOrder = 3, Parent = dialog.card }, "danger", function()
			dialog:Kill()
			footer.run()
		end)
	end

	resize()
	return dialog
end

return module
