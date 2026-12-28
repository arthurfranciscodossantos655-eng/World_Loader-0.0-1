-- Monta a janela: cabeçalho, abas e páginas.
local Modules = script.Parent.Parent
local I18n = require(Modules.I18n)
local t = I18n.t
local Maid = require(Modules.Maid)
local UIFolder = script.Parent
local Logo = require(UIFolder.Logo)

local Theme = require(UIFolder.Theme)
local UI = require(UIFolder.Components)
local ColorPicker = require(UIFolder.ColorPicker)
local HomeModule = require(UIFolder.HomeModule)
local PropertiesModule = require(UIFolder.PropertiesModule)
local DocumentationModule = require(UIFolder.DocumentationModule)
local FavoritesModule = require(UIFolder.FavoritesModule)
local Toast = require(UIFolder.Toast)
local Tooltip = require(UIFolder.Tooltip)
local Store = require(Modules.Store)
local History = require(Modules.History)
local WidgetModule = require(Modules.WidgetModule)
local Settings = require(Modules.Settings)

local create = UI.create
local plugin = script:FindFirstAncestorWhichIsA("Plugin")

local HEADER = 56

local PAGES = {
	{ name = "Home", text = "Início", module = HomeModule },
	{ name = "Properties", text = "Ajustes", module = PropertiesModule },
	{ name = "Favorites", text = "Favoritos", module = FavoritesModule },
	{ name = "Documentation", text = "Ajuda", module = DocumentationModule },
}

local THEMES = { { id = "light", text = "Claro" }, { id = "dark", text = "Escuro" }, { id = "auto", text = "Automático (Studio)" } }

local module = {}

-- Monta toda a interface. Chamada de novo quando o idioma muda.
local function build(interface: DockWidgetPluginGui, maid, version: string, rebuild: () -> ())
	local root = create("Frame", { Name = "Root", Size = UDim2.fromScale(1, 1), ClipsDescendants = true })
	Theme.bind(root, { BackgroundColor3 = "Background" })
	maid:Give(root)

	WidgetModule.init(root, interface, maid)
	ColorPicker.init(root, interface, maid)
	Toast.init(root, interface, maid)
	Tooltip.init(root, maid)

	local header = create("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, HEADER), Parent = root })

	local logo = Logo.create(header, 28)
	logo.Position = UDim2.fromOffset(20, 14)
	local title = UI.label({ Font = UI.FONT_BOLD, TextSize = 16, Size = UDim2.new(1, -160, 0, 28), AutomaticSize = Enum.AutomaticSize.None, TextTruncate = Enum.TextTruncate.AtEnd, TextWrapped = false, Parent = header })

	local content = create("Frame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(0, HEADER), Size = UDim2.new(1, 0, 1, -HEADER), Parent = root })

	local pages = {}
	local back: TextButton
	local function show(selected: string)
		Store.set("ui", "tab", selected)
		for _, info in PAGES do
			local active = info.name == selected
			pages[info.name].Visible = active
			if active then
				local home = selected == "Home"
				logo.Visible = home
				back.Visible = not home
				title.Text = if home then "WorldLoader" else t(info.text)
				title.Position = UDim2.fromOffset(if home then 56 else 58, 14)
			end
		end
	end

	back = UI.button({ Text = "←", TextSize = 18, Position = UDim2.fromOffset(16, 12), Size = UDim2.fromOffset(32, 32), Tooltip = t("Voltar"), Parent = header }, "secondary", function()
		show("Home")
	end)

	local function themeMenu()
		local items = {}
		for _, option in THEMES do
			table.insert(items, {
				title = t(option.text),
				selected = option.id == Theme.getMode(),
				onClick = function()
					Theme.setMode(option.id)
					Store.set("ui", "theme", option.id)
				end,
			})
		end
		WidgetModule.menu(t("Tema"), items)
	end

	local function historyAction(action: () -> ())
		return function()
			if History.isBusy() then
				Toast.show(t("Aguarde a operação em andamento terminar."), "warning")
			else
				action()
			end
		end
	end

	local menuButton = UI.button({ Text = "", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -16, 0, 12), Size = UDim2.fromOffset(32, 32), Tooltip = "Menu", Parent = header }, "secondary", function()
		local items = {}
		for _, info in PAGES do
			table.insert(items, {
				title = t(info.text),
				selected = pages[info.name].Visible,
				onClick = function()
					show(info.name)
				end,
			})
		end
		table.insert(items, { title = t("Tema"), onClick = themeMenu })
		table.insert(items, { title = t("Desfazer (Ctrl+Z)"), onClick = historyAction(History.undo) })
		table.insert(items, { title = t("Refazer (Ctrl+Y)"), onClick = historyAction(History.redo) })
		WidgetModule.menu(`WorldLoader {version}`, items)
	end)
	menuButton.Name = "MenuButton"
	for line = -1, 1 do
		local bar = create("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, line * 5), Size = UDim2.fromOffset(14, 2), Parent = menuButton })
		Theme.bind(bar, { BackgroundColor3 = "Text" })
	end

	UI.button({
		Text = string.upper(I18n.get()),
		TextSize = 12,
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -56, 0, 12),
		Size = UDim2.fromOffset(32, 32),
		Tooltip = t("Idioma"),
		Parent = header,
	}, "soft", function()
		if History.isBusy() then
			Toast.show(t("Aguarde a operação em andamento terminar."), "warning")
			return
		end
		local items = {}
		for _, language in I18n.LANGUAGES do
			table.insert(items, {
				title = language.name,
				selected = language.id == I18n.get(),
				onClick = function()
					if language.id ~= I18n.get() then
						I18n.set(language.id)
						Store.set("ui", "language", language.id)
						rebuild()
					end
				end,
			})
		end
		WidgetModule.menu(t("Idioma"), items)
	end)

	for _, info in PAGES do
		pages[info.name] = create("Frame", { Name = info.name, BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Parent = content })
	end

	-- a última página precisa ser lida antes que os módulos gravem algo
	local last = Store.get("ui").tab
	for _, info in PAGES do
		info.module.start(pages[info.name], maid)
	end
	show(if pages[last] then last else "Home")
	root.Parent = interface
end

function module.start(interface: DockWidgetPluginGui, maid, version: string)
	Store.start(plugin, maid) -- primeiro: é o último a ser limpo e grava o que falta
	Theme.start(maid)
	Settings.start(plugin, maid)
	History.start(maid)
	Theme.setMode(Store.get("ui").theme)

	local uiMaid = Maid.new()
	maid:Give(function()
		uiMaid:Clean()
	end)

	local function rebuild()
		uiMaid:Clean()
		build(interface, uiMaid, version, rebuild)
	end
	rebuild()
end

return module
