-- Aba "Mapa": local, área, relevo, mundo gerado e geração.
local ChangeHistoryService = game:GetService("ChangeHistoryService")
local Selection = game:GetService("Selection")

local UI = require(script.Parent.Components)
local t = require(script.Parent.Parent.I18n).t
local Theme = require(script.Parent.Theme)
local Toast = require(script.Parent.Toast)
local Modules = script.Parent.Parent
local Store = require(Modules.Store)
local History = require(Modules.History)
local Coordinates = require(Modules.Coordinates)
local CoordParser = require(Modules.CoordParser)
local WorldManager = require(Modules.WorldManager)
local WidgetModule = require(Modules.WidgetModule)
local GetData = require(Modules.GetData)
local GenerateWorld = require(Modules.GenerateWorld)

local Objects = Modules.Parent.Objects
local EditableModules = Modules.Parent.EditableModules
local plugin = script:FindFirstAncestorWhichIsA("Plugin")
local create = UI.create

local MAX_HISTORY = 100
local MAX_SELECTED = 10
local SMALL_PART = 100
local RO_SCALE = 0.13
local BIG_AREA_METERS = 2000
local AREA_SIZES = { 500, 1000, 2000 }
local RECENT = 3

local MODES = {
	{ id = "flat", text = "Plano", name = "Plano", description = "Sem relevo. É o único modo que gera áreas (parques, água...)." },
	{ id = "elevation", text = "Elevação", name = "Somente elevação", description = "Relevo real nas ruas e prédios. Sem terreno e sem áreas. Download mais demorado." },
	{ id = "terrain", text = "Terrain", name = "Terrain do Roblox", description = "Usa o Terrain nativo; ruas viram terreno. Gera só prédios e trilhos." },
}

local module = {}

local function modeOf(id: string)
	for _, mode in MODES do
		if mode.id == id then
			return mode
		end
	end
	return MODES[1]
end

-- Campo vazio vale 1; qualquer outro texto precisa ser um número positivo.
local function parseScale(text: string): number?
	if string.match(text, "^%s*$") then
		return 1
	end
	local scale = tonumber((string.gsub(text, ",", ".")))
	if scale and scale > 0 and scale < math.huge then
		return scale
	end
	return nil
end

local function findAddress(datas): string
	for _, data in datas do
		for _, element in data.elements do
			local tags = element.tags
			if tags and tags["addr:city"] and tags["addr:country"] then
				local address = tags["addr:country"] .. ", " .. tags["addr:city"]
				local place = tags["addr:suburb"] or tags["addr:place"]
				return if place then address .. ", " .. place else address
			end
		end
	end
	return "Sem nome"
end

local function loadHistory()
	local history = {}
	local saved = plugin:GetSetting("GenerationHistory")
	if type(saved) == "table" then
		for _, entry in saved do
			if type(entry) == "table" and type(entry[1]) == "string" and type(entry[3]) == "string" and tonumber(entry[4]) then
				table.insert(history, entry)
			end
		end
	end
	return history
end

-- Entrada: {endereço, data, "lat, lon", escala, modo}. Mesma coordenada e escala = mesma entrada.
local function saveToHistory(address: string, latLon: string, scale: number, mode: string)
	local history = loadHistory()
	for i = #history, 1, -1 do
		if history[i][3] == latLon and history[i][4] == scale then
			table.remove(history, i)
		end
	end
	table.insert(history, { address, os.date(), latLon, scale, mode })
	while #history > MAX_HISTORY do
		table.remove(history, 1)
	end
	plugin:SetSetting("GenerationHistory", history)
end

local function removeFromHistory(target)
	local history = loadHistory()
	for i = #history, 1, -1 do
		if history[i][3] == target[3] and history[i][4] == target[4] then
			table.remove(history, i)
		end
	end
	plugin:SetSetting("GenerationHistory", history)
end

local function selectedParts(): { BasePart }
	local parts = {}
	for _, object in Selection:Get() do
		if object:IsA("BasePart") and not object:IsA("Terrain") then
			table.insert(parts, object)
		end
	end
	return parts
end

local function validateSelection(): { BasePart }?
	local selected = Selection:Get()
	if #selected == 0 then
		Toast.show(t("Selecione uma ou mais Parts, ou crie uma área base no passo 2."), "error")
		return nil
	end
	if #selected > MAX_SELECTED then
		if not WidgetModule.confirm(t("Muitas peças selecionadas: gerar em várias pode travar o Studio. O recomendado é no máximo %s por vez. Deseja continuar?", MAX_SELECTED)) then
			return nil
		end
	end
	for _, part in selected do
		if not part:IsA("BasePart") or part:IsA("Terrain") then
			Toast.show(t('"%s" não é uma Part. Selecione apenas Parts.', part.Name), "error")
			return nil
		end
	end
	for _, part in selected do
		if part.Size.X < SMALL_PART or part.Size.Z < SMALL_PART then
			if not WidgetModule.confirm(t('A peça "%s" talvez seja pequena demais. Deseja continuar?', part.Name)) then
				return nil
			end
		end
		if part.Orientation ~= Vector3.zero then
			if not WidgetModule.confirm(t('A peça "%s" precisa ter orientação 0,0,0. Ela será corrigida, mas a geração pode sair dos limites da peça. Deseja continuar?', part.Name)) then
				return nil
			end
		end
	end
	return selected
end

local session: any = nil

local function readyText(): string
	if not session then
		return t("Nenhum dado baixado")
	end
	local address = if session.address == "Sem nome" then t("Sem nome") else session.address
	return t("● Pronto: %s · %s área(s) · escala %s", address, #session.datas, session.scale)
end

local function heading(page: Instance, title: string, subtitle: string)
	UI.label({ Text = title, Font = UI.FONT_BOLD, TextSize = 26, LayoutOrder = 1, Parent = page })
	UI.label({ Text = subtitle, LayoutOrder = 2, Parent = page }, "TextMuted")
end

local function section(page: Instance, text: string, order: number)
	UI.label({ Text = text, Font = UI.FONT_BOLD, LayoutOrder = order, Parent = page })
end

function module.start(holder: Frame, maid)
	local elevationMode = "flat"
	local setModeOption, setScaleOption
	local latLonBox: TextBox, scaleBox: TextBox
	local refreshSelection: () -> ()
	local refreshSummary: () -> ()
	local refreshRecent: () -> ()
	local goTo: (number) -> ()
	local generateAll: TextButton
	local currentStep = 1
	local terrainParts = true
	local setTerrain, terrainRow

	-- "Plano" com o terreno ligado cria um chão reto em Parts por baixo de tudo
	local function effectiveMode(): string
		return if elevationMode == "flat" and terrainParts then "ground" else elevationMode
	end
	local customScale = false

	-- Barra de progresso ------------------------------------------------------
	local progress = create("Frame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(20, 0), Size = UDim2.new(1, -40, 0, 14), Parent = holder })
	UI.list(progress, 6, true)
	local bars = {}
	for index = 1, 3 do
		local hit = create("TextButton", { Text = "", BackgroundTransparency = 1, Size = UI.share(3), LayoutOrder = index, Parent = progress })
		local bar = create("Frame", { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromScale(0, 0.5), Size = UDim2.new(1, 0, 0, 4), Parent = hit })
		UI.corner(bar, 2)
		hit.MouseButton1Click:Connect(function()
			goTo(index)
		end)
		bars[index] = bar
	end

	local pages = {}
	for index = 1, 3 do
		pages[index] = UI.page(holder)
		pages[index].Position = UDim2.fromOffset(0, 14)
	end

	-- Passo 1: local ----------------------------------------------------------
	local first = pages[1]
	heading(first, t("Onde fica o seu mapa?"), t("Cole as coordenadas ou um link do Google Maps."))
	latLonBox = UI.input({ PlaceholderText = "48.150, 17.117", TextSize = 17, Size = UDim2.new(1, 0, 0, 56), TextXAlignment = Enum.TextXAlignment.Left, LayoutOrder = 3, Parent = first })
	local coordStatus = UI.label({ TextSize = 13, Font = UI.FONT_MEDIUM, LayoutOrder = 4, Parent = first }, "TextMuted")
	section(first, t("Recentes"), 5)
	local recentList = UI.stack(first, 8, 6)
	local links = UI.buttonRow(first, 7)

	-- Passo 2: escala e área --------------------------------------------------
	local second = pages[2]
	heading(second, t("Qual o tamanho?"), t("Escolha a escala e a área do mapa."))
	section(second, t("Escala"), 3)
	setScaleOption = UI.options(second, 4, {
		{ id = 1, text = t("1:1 real"), sub = t("Tamanho real") },
		{ id = RO_SCALE, text = "Ro-scale", sub = t("Escala proporcional ao personagem (0.13)") },
		{ id = "custom", text = t("Outra"), sub = t("Digite a escala abaixo") },
	}, function(id)
		customScale = id == "custom"
		if customScale then
			setScaleOption("custom")
			scaleBox.Visible = true
			scaleBox:CaptureFocus()
		else
			scaleBox.Text = tostring(id)
		end
	end)
	scaleBox = UI.input({ PlaceholderText = t("Escala (vazio = 1)"), TextXAlignment = Enum.TextXAlignment.Left, LayoutOrder = 5, Parent = second })
	section(second, t("Área"), 6)
	local info = UI.stack(second, 4, 7)
	info.BackgroundTransparency = 0
	Theme.bind(info, { BackgroundColor3 = "SurfaceAlt" })
	UI.corner(info, 12)
	UI.padding(info, 12, 14)
	local selectionLabel = UI.label({ Font = UI.FONT_BOLD, LayoutOrder = 1, Parent = info })
	local selectionDetail = UI.label({ TextSize = 13, LayoutOrder = 2, Parent = info }, "TextMuted")
	UI.label({ Text = t("Criar uma área base onde a câmera está olhando:"), TextSize = 13, LayoutOrder = 8, Parent = second }, "TextMuted")
	local sizeRow = UI.buttonRow(second, 9, 40)

	-- Passo 3: relevo e geração -----------------------------------------------
	local third = pages[3]
	heading(third, t("Como é o relevo?"), t("Escolha e gere o seu mapa."))

	local function setMode(mode: string)
		elevationMode = modeOf(mode).id
		setModeOption(elevationMode)
		terrainRow.Visible = elevationMode == "flat"
		Store.set("home", "mode", elevationMode)
		if refreshSelection then
			refreshSelection()
		end
	end

	local modeOptions = {}
	for _, mode in MODES do
		table.insert(modeOptions, { id = mode.id, text = t(mode.text), sub = t(mode.description) })
	end
	setModeOption = UI.options(third, 3, modeOptions, setMode)
	terrainRow = UI.stack(third, 2, 3)
	local slot = UI.row(terrainRow, t("Terreno em Part (plano)"), 1)
	UI.label({ Text = t("Chão em Parts totalmente reto, com as cores do lugar (água, parques...)."), TextSize = 12, LayoutOrder = 2, Parent = terrainRow }, "TextMuted")
	setTerrain = UI.toggle(slot, function()
		terrainParts = not terrainParts
		setTerrain(terrainParts)
		Store.set("home", "terrain", terrainParts)
		refreshSelection()
	end)
	section(third, t("Resumo"), 4)
	local summaryLabel = UI.label({ TextSize = 13, LineHeight = 1.3, LayoutOrder = 5, Parent = third }, "TextMuted")
	section(third, t("Mundo gerado"), 6)
	local worldBody = UI.stack(third, 8, 7)

	-- Rodapé ------------------------------------------------------------------
	local footer = create("Frame", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Parent = holder })
	UI.padding(footer, 12, 20)
	UI.list(footer, 8)
	local dataLabel = UI.label({ Text = readyText(), TextSize = 12, Size = UDim2.new(1, 0, 0, 14), AutomaticSize = Enum.AutomaticSize.None, TextTruncate = Enum.TextTruncate.AtEnd, TextWrapped = false, LayoutOrder = 1, Parent = footer }, "TextMuted")
	local steps = UI.buttonRow(footer, 2, 32)
	local main = create("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 52), LayoutOrder = 3, Parent = footer })

	local back = UI.button({ Text = "←", TextSize = 20, Size = UDim2.new(0, 52, 1, 0), Tooltip = t("Voltar"), Parent = main }, "secondary", function()
		goTo(currentStep - 1)
	end)
	local nextButton = UI.button({ Text = t("Continuar") .. " →", TextSize = 16, Parent = main }, "primary", function()
		if currentStep == 1 and not CoordParser.parse(latLonBox.Text) then
			Toast.show(t("Coordenadas ausentes ou inválidas (ex.: 48.150, 17.117)."), "error")
			return
		end
		goTo(currentStep + 1)
	end)

	-- Informações ao vivo ------------------------------------------------------
	local function refreshCoords()
		local lat, lon = CoordParser.parse(latLonBox.Text)
		if lat then
			coordStatus.Text = t("✓ Local reconhecido: %s", string.format("%.5f, %.5f", lat, lon))
			Theme.bind(coordStatus, { TextColor3 = "Success" })
		elseif latLonBox.Text == "" then
			coordStatus.Text = t("Ex.: 48.150, 17.117")
			Theme.bind(coordStatus, { TextColor3 = "TextMuted" })
		else
			coordStatus.Text = t("✕ Não reconheci essas coordenadas")
			Theme.bind(coordStatus, { TextColor3 = "Danger" })
		end
	end

	local function refreshScale()
		local scale = parseScale(scaleBox.Text)
		local preset = if scale == 1 then 1 elseif scale == RO_SCALE then RO_SCALE else nil
		local option = if customScale or not preset then "custom" else preset
		setScaleOption(option)
		scaleBox.Visible = option == "custom"
	end

	refreshSummary = function()
		local lat, lon = CoordParser.parse(latLonBox.Text)
		summaryLabel.Text = table.concat({
			`{t("Local")}: {if lat then string.format("%.5f, %.5f", lat, lon) else "—"}`,
			`{t("Escala")}: {parseScale(scaleBox.Text) or "—"}`,
			`{t("Área")}: {selectionLabel.Text}`,
		}, "\n")
	end

	local function describeSelection()
		local parts = selectedParts()
		if #parts == 0 then
			selectionLabel.Text = t("Nenhuma Part selecionada")
			selectionDetail.Text = t("Selecione Parts no mapa ou crie uma abaixo.")
			return
		end
		local scale = parseScale(scaleBox.Text) or 1
		local studsPerMeter = 3 * scale -- mesma proporção usada em Coordinates
		local seconds = 0
		for _, part in parts do
			local width, depth = part.Size.X / studsPerMeter, part.Size.Z / studsPerMeter
			seconds += (width / 33.4 + 1) * (depth / 33.4 + 1) / 100 * 1.1
		end
		if #parts == 1 then
			local size = parts[1].Size
			selectionLabel.Text = `{parts[1].Name}: {math.round(size.X)} × {math.round(size.Z)} studs`
			selectionDetail.Text = t("≈ %s × %s m no mundo real", math.round(size.X / studsPerMeter), math.round(size.Z / studsPerMeter))
		else
			selectionLabel.Text = t("%s Parts selecionadas", #parts)
			selectionDetail.Text = t("Cada Part vira um pedaço do mapa.")
		end
		if effectiveMode() ~= "flat" and effectiveMode() ~= "ground" then
			selectionDetail.Text ..= t(" · elevação leva ~%s min", math.max(1, math.ceil(seconds / 60)))
		end
	end

	refreshSelection = function()
		describeSelection()
		refreshSummary()
	end

	for index, size in AREA_SIZES do
		UI.button({ Text = `+ {size}`, Size = UI.share(#AREA_SIZES), LayoutOrder = index, Tooltip = t("Cria uma base de %s × %s studs já selecionada", size, size), Parent = sizeRow }, "soft", function()
			if History.isBusy() then
				Toast.show(t("Aguarde a operação em andamento terminar."), "warning")
				return
			end
			WorldManager.createArea(size)
			Toast.show(t("Área de %s × %s criada e selecionada.", size, size), "success")
		end)
	end

	local function useEntry(entry)
		customScale = false
		latLonBox.Text = entry[3]
		scaleBox.Text = tostring(entry[4])
		setMode(entry[5] or "flat")
	end

	refreshRecent = function()
		for _, child in recentList:GetChildren() do
			if child:IsA("GuiObject") then
				child:Destroy()
			end
		end
		local saved = loadHistory()
		if #saved == 0 then
			UI.label({ Text = t("O histórico está vazio."), TextSize = 13, Parent = recentList }, "TextMuted")
			return
		end
		for i = #saved, math.max(1, #saved - RECENT + 1), -1 do
			local entry = saved[i]
			local name = if entry[1] == "Sem nome" then entry[3] else entry[1]
			local row = create("TextButton", { Text = "", AutoButtonColor = false, Size = UDim2.new(1, 0, 0, 44), LayoutOrder = #saved - i + 1, Parent = recentList })
			Theme.bind(row, { BackgroundColor3 = "Background" })
			UI.corner(row, 12)
			UI.stroke(row)
			UI.label({ Text = name, TextSize = 13, Position = UDim2.fromOffset(14, 0), Size = UDim2.new(1, -76, 1, 0), AutomaticSize = Enum.AutomaticSize.None, TextTruncate = Enum.TextTruncate.AtEnd, TextWrapped = false, Parent = row })
			UI.label({ Text = tostring(entry[4]), TextSize = 13, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -14, 0, 0), Size = UDim2.new(0, 48, 1, 0), AutomaticSize = Enum.AutomaticSize.None, TextXAlignment = Enum.TextXAlignment.Right, Parent = row }, "TextMuted")
			row.MouseButton1Click:Connect(function()
				useEntry(entry)
			end)
		end
	end

	latLonBox:GetPropertyChangedSignal("Text"):Connect(function()
		Store.set("home", "latLon", latLonBox.Text)
		refreshCoords()
		refreshSummary()
	end)
	scaleBox:GetPropertyChangedSignal("Text"):Connect(function()
		Store.set("home", "scale", scaleBox.Text)
		refreshScale()
		refreshSelection()
	end)
	maid:Give(Selection.SelectionChanged:Connect(refreshSelection))

	-- restaura os últimos valores (e reage a favoritos carregados)
	local restoring = false
	local function restore()
		local saved = Store.get("home")
		local latLon, scale, mode = saved.latLon, saved.scale, saved.mode
		terrainParts = saved.terrain
		setTerrain(terrainParts)
		restoring = true
		latLonBox.Text = latLon
		scaleBox.Text = scale
		setMode(mode)
		refreshCoords()
		refreshScale()
		restoring = false
	end
	restore()
	maid:Give(Store.onChanged(function(section)
		if section == "home" and not restoring then
			local saved = Store.get("home")
			if saved.latLon ~= latLonBox.Text or saved.scale ~= scaleBox.Text or saved.mode ~= elevationMode or saved.terrain ~= terrainParts then
				restore()
			end
		end
	end))

	local function openHistory()
		local history = loadHistory()
		if #history == 0 then
			Toast.show(t("O histórico está vazio."), "info")
			return
		end
		local items = {}
		for i = #history, 1, -1 do
			local entry = history[i]
			local mode = entry[5] or "flat" -- perfis antigos não têm modo de elevação
			table.insert(items, {
				title = if entry[1] == "Sem nome" then t("Sem nome") else entry[1],
				subtitle = t("%s\nCoordenadas: %s\nEscala: %s, Elevação: %s", entry[2], entry[3], entry[4], t(modeOf(mode).name)),
				onClick = function()
					useEntry(entry)
				end,
				onDelete = function()
					removeFromHistory(entry)
					refreshRecent()
					openHistory()
				end,
			})
		end
		WidgetModule.menu(t("Histórico"), items, {
			text = t("Limpar histórico"),
			run = function()
				if WidgetModule.confirm(t("Apagar todo o histórico?")) then
					plugin:SetSetting("GenerationHistory", {})
					refreshRecent()
					Toast.show(t("Histórico apagado."), "info")
				end
			end,
		})
	end
	UI.button({ Text = t("Histórico"), TextSize = 13, Size = UI.share(2), LayoutOrder = 1, Tooltip = t("Reaproveite locais de downloads anteriores"), Parent = links }, "secondary", openHistory)
	UI.button({ Text = t("Limpar campos"), TextSize = 13, Size = UI.share(2), LayoutOrder = 2, Parent = links }, "secondary", function()
		customScale = false
		latLonBox.Text = ""
		scaleBox.Text = ""
		setMode("flat")
	end)

	local function refreshWorld()
		for _, child in worldBody:GetChildren() do
			if child:IsA("GuiObject") then
				child:Destroy()
			end
		end
		local categories = WorldManager.categories()
		if #categories == 0 then
			UI.label({ Text = t("Nada gerado ainda."), TextSize = 13, Parent = worldBody }, "TextMuted")
			return
		end

		local function change(target: Instance, message: string)
			if History.isBusy() then
				Toast.show(t("Aguarde a operação em andamento terminar."), "warning")
				return
			end
			local recorded = WorldManager.remove(target)
			refreshWorld()
			Toast.show(message, "info", if recorded then { text = t("Desfazer"), run = History.undo } else nil)
		end

		for index, category in categories do
			local row = create("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 30), LayoutOrder = index, Parent = worldBody })
			UI.label({ Text = `{WorldManager.label(category.name)}  ({category.count})`, Size = UDim2.new(1, -166, 1, 0), AutomaticSize = Enum.AutomaticSize.None, Parent = row })
			local function action(text: string, x: number, width: number, variant: string, tip: string, run: () -> ())
				UI.button({ Text = text, TextSize = 13, Position = UDim2.new(1, x, 0, 0), Size = UDim2.new(0, width, 1, 0), Tooltip = tip, Parent = row }, variant, run)
			end
			action(t("Ver"), -160, 54, "secondary", t("Enquadrar na câmera"), function()
				WorldManager.focus(category.folder)
			end)
			action(t("Selecionar"), -102, 70, "secondary", t("Selecionar no Explorer"), function()
				WorldManager.select(category.folder)
			end)
			action("✕", -28, 28, "danger", t("Apagar esta categoria"), function()
				change(category.folder, t("%s apagado(s).", WorldManager.label(category.name)))
			end)
		end

		local all = UI.buttonRow(worldBody, 100)
		UI.button({ Text = t("Ver tudo"), Size = UI.share(2), LayoutOrder = 1, Parent = all }, "secondary", function()
			local world = workspace:FindFirstChild("World")
			if world then
				WorldManager.focus(world)
			end
		end)
		UI.button({ Text = t("Apagar tudo"), Size = UI.share(2), LayoutOrder = 2, Parent = all }, "danger", function()
			local world = workspace:FindFirstChild("World")
			if world then
				change(world, t("Mundo gerado apagado."))
			end
		end)
	end

	maid:Give(ChangeHistoryService.OnUndo:Connect(refreshWorld))
	maid:Give(ChangeHistoryService.OnRedo:Connect(refreshWorld))
	refreshWorld()
	refreshRecent()

	goTo = function(step: number)
		currentStep = math.clamp(step, 1, 3)
		Store.set("ui", "step", currentStep)
		for index, page in pages do
			page.Visible = index == currentStep
			Theme.bind(bars[index], { BackgroundColor3 = if index <= currentStep then "Text" else "Border" })
		end
		local last = currentStep == 3
		local height = if last then 134 else 76
		footer.Size = UDim2.new(1, 0, 0, height)
		for _, page in pages do
			page.Size = UDim2.new(1, 0, 1, -(height + 14))
		end
		dataLabel.Visible = last
		steps.Visible = last
		nextButton.Visible = not last
		back.Visible = currentStep > 1
		local offset = if currentStep > 1 then 60 else 0
		nextButton.Position = UDim2.fromOffset(offset, 0)
		nextButton.Size = UDim2.new(1, -offset, 1, 0)
		generateAll.Position = nextButton.Position
		generateAll.Size = nextButton.Size
		generateAll.Visible = last
		refreshSummary()
	end

	local function download(): boolean
		local lat, lon = CoordParser.parse(latLonBox.Text)
		if not lat or not lon then
			Toast.show(t("Coordenadas ausentes ou inválidas (ex.: 48.150, 17.117)."), "error")
			return false
		end
		local scale = parseScale(scaleBox.Text)
		if not scale then
			Toast.show(t("A escala deve ser um número maior que 0 (ex.: 1 ou 0.13)."), "error")
			return false
		end
		local selected = validateSelection()
		if not selected then
			return false
		end

		local largest = 0
		for _, base in selected do
			largest = math.max(largest, base.Size.X / (3 * scale), base.Size.Z / (3 * scale))
		end
		if largest > BIG_AREA_METERS and not WidgetModule.confirm(t("A área tem %s m de lado. Isso demora muito e pode travar o Studio. Deseja continuar?", math.round(largest))) then
			return false
		end

		session = nil
		dataLabel.Text = t("Baixando...")

		Coordinates.newScaler(scale, lat)
		local offsetVector = Coordinates.toRoblox(lat, lon)
		local mode = effectiveMode()
		local sizes, positions, corners1, corners2 = {}, {}, {}, {}

		History.record(t("Alinhar peças"), function()
			for _, base in selected do
				if base.Orientation ~= Vector3.zero then
					base.CFrame = CFrame.new(base.Position)
				end
			end
		end)

		for _, base in selected do
			local size, position = base.Size, base.Position
			table.insert(sizes, size)
			table.insert(positions, position)
			table.insert(corners1, Coordinates.toLatLon(offsetVector.X + position.X + size.X / 2, offsetVector.Y + position.Z + size.Z / 2))
			table.insert(corners2, Coordinates.toLatLon(offsetVector.X + position.X - size.X / 2, offsetVector.Y + position.Z - size.Z / 2))
		end

		local datas = GetData(corners1, corners2, offsetVector, mode, lat, lon, scale)
		if not datas then
			dataLabel.Text = t("Nenhum dado baixado")
			return false
		end

		local address = findAddress(datas)
		saveToHistory(address, lat .. ", " .. lon, scale, elevationMode)
		refreshRecent()
		Objects.Values.Scale.Value = scale
		session = { datas = datas, sizes = sizes, positions = positions, offsetVector = offsetVector, scale = scale }
		session.address = address
		dataLabel.Text = readyText()
		return true
	end

	local function generate()
		if not session then
			Toast.show(t("Baixe os dados primeiro (ou use Baixar e gerar)."), "error")
			return
		end

		local mode = effectiveMode()
		for _, data in session.datas do
			if mode ~= "flat" and (data.elevation == nil or data.flatGround ~= (mode == "ground")) then
				Toast.show(t("Você mudou o relevo. Baixe os dados novamente."), "error")
				return
			end
		end

		local wayProperties = EditableModules:FindFirstChild("WayProperties") or EditableModules:FindFirstChildOfClass("ModuleScript")
		if not wayProperties or not pcall(require, wayProperties) then
			WidgetModule.error(t("O módulo em EditableModules não foi encontrado ou não carregou corretamente."))
			return
		end

		local loading = WidgetModule.loading(t("Gerando..."))
		local started = os.clock()

		local ok, response = pcall(History.record, t("Gerar mapa"), function()
			for i, data in session.datas do
				loading:ChangeText(t("Gerando área %s de %s...", i, #session.datas))
				GenerateWorld(data, session.offsetVector, session.sizes[i], session.positions[i], mode, session.scale)
			end
		end)

		loading:Kill()
		refreshWorld()

		if not ok then
			WidgetModule.error(t("Ocorreu um erro inesperado. Tire um print do Output."))
			warn("[WorldLoader] " .. tostring(response))
			return
		end

		Toast.show(t("Mapa gerado com sucesso! (%ss)", string.format("%.1f", os.clock() - started)), "success", if response then { text = t("Desfazer"), run = History.undo } else nil)
	end

	-- Impede que um segundo clique rode em paralelo.
	local function exclusive(action: () -> ())
		return function()
			local started = History.exclusive(action, function(err)
				WidgetModule.error(t("Erro inesperado, veja a janela Output."))
				warn("[WorldLoader] " .. err)
			end)
			if not started then
				Toast.show(t("Aguarde a operação em andamento terminar."), "warning")
			end
		end
	end

	generateAll = UI.button({ Text = t("Baixar e gerar"), TextSize = 16, Tooltip = t("Faz tudo de uma vez. Ctrl+Z desfaz."), Parent = main }, "primary", exclusive(function()
		if download() then
			generate()
		end
	end))
	UI.button({ Text = t("Só baixar"), TextSize = 13, Size = UI.share(2), LayoutOrder = 1, Parent = steps }, "secondary", exclusive(function()
		download()
	end))
	UI.button({ Text = t("Só gerar"), TextSize = 13, Size = UI.share(2), LayoutOrder = 2, Tooltip = t("Usa os dados já baixados"), Parent = steps }, "secondary", exclusive(generate))

	goTo(Store.get("ui").step)
end

return module
