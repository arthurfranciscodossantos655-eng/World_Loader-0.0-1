-- Aba "Properties": presets, pré-visualizações, campos e saves.
local Theme = require(script.Parent.Theme)
local UI = require(script.Parent.Components)
local t = require(script.Parent.Parent.I18n).t
local ColorPicker = require(script.Parent.ColorPicker)
local Presets = require(script.Parent.Presets)
local Preview = require(script.Parent.PreviewModule)
local Toast = require(script.Parent.Toast)
local Settings = require(script.Parent.Parent.Settings)
local WidgetModule = require(script.Parent.Parent.WidgetModule)

local create = UI.create
local Previews = script.Parent.Parent.Parent.Objects.Previews

local SECTIONS = {
	{ category = "Generation Rules", title = "Regras de geração", fields = {
		{ "Ro-Scale", "toggle" },
		{ "Ro-Scale Ties", "toggle" },
		{ "Ro-Scale Ballast", "toggle" },
		{ "Track Handles", "toggle" },
		{ "Areas", "toggle" },
		{ "Safe mode (slower generation)", "toggle" },
		{ "Elevation multiplier", "number" },
		{ "Train platform height multiplier", "number" },
	} },
	{ category = "Building", title = "Prédios", fields = {
		{ "Enabled", "toggle" },
		{ "Default Height", "number", unit = "m" },
		{ "Color", "color" },
		{ "Material", "item", "Material" },
		{ "Height per floor", "number", unit = "m" },
		{ "Real Architecture", "toggle" },
		{ "Real Colors", "toggle" },
	} },
	{ category = "Road", title = "Ruas", fields = {
		{ "Road Enabled", "toggle" },
		{ "Road Color", "color" },
		{ "Road Material", "item", "Material" },
		{ "Sidewalk Enabled", "toggle" },
		{ "Sidewalk Color", "color" },
		{ "Sidewalk Material", "item", "Material" },
		{ "Rural Road Enabled", "toggle" },
		{ "Rural Road Color", "color" },
		{ "Rural Road Material", "item", "Material" },
	} },
	{ category = "Rail", title = "Trilhos", fields = {
		{ "Enabled", "toggle" },
		{ "Ballast Height", "number", unit = "m" },
		{ "Ballast Width", "number", unit = "m" },
		{ "Ballast Color", "color" },
		{ "Ballast Material", "item", "Material" },
		{ "Rail Gauge", "number", unit = "m" },
		{ "Rail Mesh", "toggle" },
		{ "Rail Color", "color" },
		{ "Rail Material", "item", "Material" },
		{ "Tie Texture", "item", "Tie Texture" },
		{ "3D Ties", "toggle" },
		{ "Tie Color", "color" },
		{ "Tie Material", "item", "Material" },
	} },
	{ category = "Barrier", title = "Cercas e barreiras", fields = {
		{ "Enabled", "toggle" },
		{ "Color", "color" },
		{ "Material", "item", "Material" },
		{ "Height", "number", unit = "m" },
		{ "Width", "number", unit = "m" },
	} },
}

-- Só os rótulos são traduzidos; as chaves salvas continuam as mesmas.
local LABELS = {
	["Ro-Scale"] = "Ro-Scale",
	["Ro-Scale Ties"] = "Dormentes Ro-Scale",
	["Ro-Scale Ballast"] = "Lastro Ro-Scale",
	["Track Handles"] = "Alças nos trilhos",
	["Areas"] = "Gerar áreas",
	["Safe mode (slower generation)"] = "Modo seguro (mais lento)",
	["Elevation multiplier"] = "Multiplicador de elevação",
	["Train platform height multiplier"] = "Altura da plataforma (×)",
	["Enabled"] = "Ativado",
	["Default Height"] = "Altura padrão",
	["Height per floor"] = "Altura por andar",
	["Real Architecture"] = "Arquitetura real",
	["Real Colors"] = "Cores reais do mapa",
	["Color"] = "Cor",
	["Material"] = "Material",
	["Road Enabled"] = "Ruas ativadas",
	["Road Color"] = "Cor da rua",
	["Road Material"] = "Material da rua",
	["Sidewalk Enabled"] = "Calçadas ativadas",
	["Sidewalk Color"] = "Cor da calçada",
	["Sidewalk Material"] = "Material da calçada",
	["Rural Road Enabled"] = "Estradas rurais",
	["Rural Road Color"] = "Cor da estrada rural",
	["Rural Road Material"] = "Material da estrada rural",
	["Ballast Height"] = "Altura do lastro",
	["Ballast Width"] = "Largura do lastro",
	["Ballast Color"] = "Cor do lastro",
	["Ballast Material"] = "Material do lastro",
	["Rail Gauge"] = "Bitola",
	["Rail Mesh"] = "Mesh realista",
	["Rail Color"] = "Cor do trilho",
	["Rail Material"] = "Material do trilho",
	["Tie Texture"] = "Textura do dormente",
	["3D Ties"] = "Dormentes 3D",
	["Tie Color"] = "Cor do dormente",
	["Tie Material"] = "Material do dormente",
	["Height"] = "Altura",
	["Width"] = "Largura",
}

local PRESET_NAMES = { Default = "Padrão", Realistic = "Realista" }

local module = {}
local overlayHost: GuiObject

local function lightViewport(viewport: ViewportFrame)
	local dark = Theme.isDark()
	viewport.Ambient = if dark then Color3.fromRGB(221, 221, 198) else Color3.fromRGB(200, 200, 200)
	viewport.LightColor = if dark then Color3.fromRGB(213, 213, 213) else Color3.fromRGB(140, 140, 140)
	Theme.bind(viewport, { BackgroundColor3 = "SurfaceAlt" })
end

local function maximize(viewport: ViewportFrame)
	local overlay = create("TextButton", {
		Text = "",
		AutoButtonColor = false,
		BackgroundColor3 = Color3.new(0, 0, 0),
		BackgroundTransparency = 0.3,
		Size = UDim2.fromScale(1, 1),
		ZIndex = 30,
		Parent = overlayHost,
	})
	local clone = viewport:Clone()
	local maxImage = clone:FindFirstChild("MaxImage")
	if maxImage then
		maxImage:Destroy()
	end
	clone.AnchorPoint = Vector2.new(0.5, 0.5)
	clone.Position = UDim2.fromScale(0.5, 0.5)
	clone.Size = UDim2.fromScale(0.9, 0.9)
	create("UIAspectRatioConstraint", { AspectRatio = 1, Parent = clone })
	lightViewport(clone)
	clone.Parent = overlay

	local function close()
		overlay:Destroy()
	end
	overlay.MouseButton1Click:Connect(close)
	local button = clone:FindFirstChild("Button")
	if button then
		button.MouseButton1Click:Connect(close)
	end
end

local function buildField(body: Instance, category: string, field, order: number): (() -> (), GuiObject, string)
	local key, kind = field[1], field[2]
	local label = if field.unit then `{t(LABELS[key])} ({field.unit})` else t(LABELS[key])
	local slot, row = UI.row(body, label, order)
	local searchable = string.lower(t(LABELS[key]) .. " " .. key)
	local function result(refresh: () -> ())
		return refresh, row, searchable
	end

	if kind == "toggle" then
		local set = UI.toggle(slot, function()
			Settings.set(category, key, not Settings.get(category, key))
		end)
		return result(function()
			set(Settings.get(category, key))
		end)
	elseif kind == "number" then
		local box = UI.input({ Size = UDim2.fromScale(1, 1), TextXAlignment = Enum.TextXAlignment.Right, Parent = slot })
		local function refresh()
			box.Text = tostring(Settings.get(category, key))
		end
		box.FocusLost:Connect(function()
			-- aceita vírgula decimal; texto inválido volta ao valor anterior
			Settings.set(category, key, (string.gsub(box.Text, ",", ".")))
		end)
		return result(refresh)
	elseif kind == "color" then
		local button = create("TextButton", { Text = "", AutoButtonColor = false, Size = UDim2.fromScale(1, 1), Parent = slot })
		UI.corner(button, 8)
		UI.stroke(button)
		button.MouseButton1Click:Connect(function()
			ColorPicker.open(t(LABELS[key]), Settings.get(category, key), function(color)
				Settings.set(category, key, color)
			end)
		end)
		return result(function()
			button.BackgroundColor3 = Settings.get(category, key)
		end)
	end

	local button = UI.button({ Size = UDim2.fromScale(1, 1), Parent = slot }, "secondary", function()
		local items = {}
		for _, option in Settings.ITEM_TYPES[field[3]] do
			table.insert(items, {
				title = option,
				selected = option == Settings.get(category, key),
				onClick = function()
					Settings.set(category, key, option)
				end,
			})
		end
		WidgetModule.menu(t(LABELS[key]), items)
	end)
	return result(function()
		button.Text = Settings.get(category, key) .. "  ▾"
	end)
end

function module.start(holder: Frame, maid)
	local page = UI.page(holder)
	page.Visible = true
	overlayHost = holder.Parent.Parent :: GuiObject

	local refreshers: { [string]: () -> () } = {}
	local searchSections = {}
	local searchBox = UI.input({ PlaceholderText = t("Buscar ajuste (ex.: cor, trilho, altura)"), TextXAlignment = Enum.TextXAlignment.Left, LayoutOrder = 0, Parent = page })

	for order, section in SECTIONS do
		local category = section.category
		local body, card, setOpen = UI.card(page, t(section.title), order, { id = section.title, collapsible = true, startClosed = order > 1 })
		local fieldRefreshers = {}
		local viewport: ViewportFrame? = nil

		local template = Previews:FindFirstChild(category)
		local presets = Presets[category]

		if template then
			local top = create("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 140), LayoutOrder = 0, Parent = body })
			local view = template:Clone()
			view.Position = UDim2.new()
			view.Size = UDim2.fromOffset(140, 140)
			lightViewport(view)
			view.Parent = top
			viewport = view
			maid:Give(Theme.onChanged(function()
				lightViewport(view)
			end))
			view.Button.MouseButton1Click:Connect(function()
				maximize(view)
			end)

			local presetList = create("ScrollingFrame", {
				BackgroundTransparency = 1,
				Position = UDim2.fromOffset(150, 0),
				Size = UDim2.new(1, -150, 1, 0),
				CanvasSize = UDim2.new(),
				AutomaticCanvasSize = Enum.AutomaticSize.Y,
				ScrollBarThickness = 3,
				Parent = top,
			})
			UI.list(presetList, 6)
			UI.label({ Text = "PRESETS", TextSize = 11, Font = UI.FONT_BOLD, Parent = presetList }, "TextMuted")
			for index, preset in presets do
				UI.button({ Text = if PRESET_NAMES[preset["Preset Name"]] then t(PRESET_NAMES[preset["Preset Name"]]) else preset["Preset Name"], Size = UDim2.new(1, -4, 0, 30), LayoutOrder = index, Tooltip = t("Aplicar este preset"), Parent = presetList }, "secondary", function()
					Settings.apply(category, preset)
				end)
			end
		else
			UI.button({ Text = t("Restaurar padrão"), LayoutOrder = 100, Parent = body }, "secondary", function()
				Settings.apply(category, presets[1])
			end)
		end

		local rows = {}
		for index, field in section.fields do
			local refresh, row, searchable = buildField(body, category, field, index)
			table.insert(fieldRefreshers, refresh)
			table.insert(rows, { row = row, text = searchable })
		end
		table.insert(searchSections, {
			card = card,
			setOpen = setOpen,
			rows = rows,
			body = body,
			title = string.lower(t(section.title)),
		})

		refreshers[category] = function()
			for _, refresh in fieldRefreshers do
				refresh()
			end
			if viewport then
				Preview.update(category, viewport, Settings.getProperties()[category])
			end
		end
		refreshers[category]()
	end

	maid:Give(Settings.onChanged(function(category)
		local refresh = refreshers[category]
		if refresh then
			refresh()
		end
	end))

	-- Busca: mostra só as linhas que combinam e abre as seções encontradas
	local openBefore = nil
	searchBox:GetPropertyChangedSignal("Text"):Connect(function()
		local query = string.lower((string.match(searchBox.Text, "^%s*(.-)%s*$") :: string))
		if query ~= "" and not openBefore then
			openBefore = {}
			for _, section in searchSections do
				openBefore[section] = section.body.Visible
			end
		end
		for _, section in searchSections do
			local wholeSection = string.find(section.title, query, 1, true) ~= nil
			local any = false
			for _, entry in section.rows do
				entry.row.Visible = query == "" or wholeSection or string.find(entry.text, query, 1, true) ~= nil
				any = any or entry.row.Visible
			end
			section.card.Visible = any
			if query ~= "" then
				section.setOpen(true)
			elseif openBefore then
				section.setOpen(openBefore[section])
			end
		end
		if query == "" then
			openBefore = nil
		end
	end)

	-- Salvar e carregar
	local saves = UI.card(page, t("Saves de propriedades"), 100, { id = "Saves de propriedades", collapsible = true, startClosed = true })
	local nameBox = UI.input({ PlaceholderText = t("Nome do save"), LayoutOrder = 1, Parent = saves })
	UI.button({ Text = t("Salvar"), LayoutOrder = 2, Parent = saves }, "primary", function()
		local name = nameBox.Text
		if string.match(name, "^%s*$") then
			Toast.show(t("Erro: dê um nome ao save."), "error")
		elseif Settings.save(name) then
			Toast.show(t('Save "%s" criado!', name), "success")
		else
			Toast.show(t('Erro: já existe um save chamado "%s".', name), "error")
		end
	end)
	UI.button({ Text = t("Carregar"), LayoutOrder = 3, Parent = saves }, "secondary", function()
		local entries = Settings.listSaves()
		if #entries == 0 then
			Toast.show(t("Nenhum save de propriedades encontrado."), "info")
			return
		end
		local items = {}
		for _, entry in entries do
			table.insert(items, {
				title = entry[1],
				subtitle = tostring(entry[2]),
				onClick = function()
					Settings.load(entry)
					Toast.show(t('Save "%s" carregado.', entry[1]), "success")
				end,
			})
		end
		WidgetModule.menu(t("Carregar save"), items)
	end)
end

return module
