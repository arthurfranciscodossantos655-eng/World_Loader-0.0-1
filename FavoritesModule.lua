-- Aba "Favoritos": salva, carrega e exclui o conjunto completo de configurações.
local UI = require(script.Parent.Components)
local t = require(script.Parent.Parent.I18n).t
local Toast = require(script.Parent.Toast)
local Modules = script.Parent.Parent
local Store = require(Modules.Store)
local Settings = require(Modules.Settings)
local History = require(Modules.History)
local WidgetModule = require(Modules.WidgetModule)

local create = UI.create

local module = {}

local function snapshot()
	return { properties = Settings.serialize(), home = Store.copy("home") }
end

local function apply(entry)
	if History.isBusy() then
		Toast.show(t("Aguarde a operação em andamento terminar."), "warning")
		return
	end
	Settings.restore(entry.data.properties)
	Store.replace("home", entry.data.home)
	Toast.show(t('Favorito "%s" carregado.', entry.name), "success")
end

function module.start(holder: Frame, maid)
	local page = UI.page(holder)
	page.Visible = true

	local new = UI.card(page, t("Novo favorito"), 1)
	UI.label({ Text = t("Guarda local, escala, relevo e todos os ajustes."), TextSize = 12, LayoutOrder = 1, Parent = new }, "TextMuted")
	local nameBox = UI.input({ PlaceholderText = t("Nome do favorito"), LayoutOrder = 2, Parent = new })

	UI.button({ Text = t("Salvar configuração atual"), LayoutOrder = 3, Parent = new }, "primary", function()
		local name = string.match(nameBox.Text, "^%s*(.-)%s*$")
		if name == "" then
			Toast.show(t("Erro: dê um nome ao favorito."), "error")
			return
		end
		for _, entry in Store.listFavorites() do
			if entry.name == name and not WidgetModule.confirm(t('Já existe o favorito "%s". Deseja substituir?', name)) then
				return
			end
		end
		Store.saveFavorite(name, snapshot())
		nameBox.Text = ""
		Toast.show(t('Favorito "%s" salvo!', name), "success")
	end)

	local list = UI.card(page, t("Meus favoritos"), 2)

	local function rebuild()
		for _, child in list:GetChildren() do
			if child:IsA("GuiObject") then
				child:Destroy()
			end
		end

		local favorites = Store.listFavorites()
		if #favorites == 0 then
			UI.label({ Text = t("Nenhum favorito salvo ainda."), Parent = list }, "TextMuted")
			return
		end

		for index, entry in favorites do
			local row = create("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 40), LayoutOrder = index, Parent = list })
			UI.button({ Text = entry.name, Size = UDim2.new(1, -46, 1, 0), TextXAlignment = Enum.TextXAlignment.Center, Tooltip = t("Carregar (salvo em %s)", entry.date), Parent = row }, "secondary", function()
				apply(entry)
			end)
			UI.button({ Text = "✕", AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(1, 0), Size = UDim2.new(0, 40, 1, 0), Tooltip = t("Excluir favorito"), Parent = row }, "secondary", function()
				local removed, position = Store.deleteFavorite(entry.name)
				if removed then
					Toast.show(t('Favorito "%s" excluído.', entry.name), "info", {
						text = t("Desfazer"),
						run = function()
							Store.restoreFavorite(removed, position :: number)
						end,
					})
				end
			end)
		end
	end

	maid:Give(Store.onChanged(function(section)
		if section == "favorites" then
			rebuild()
		end
	end))
	rebuild()
end

return module
