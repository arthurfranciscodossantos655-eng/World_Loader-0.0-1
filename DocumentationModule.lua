local UI = require(script.Parent.Components)
local t = require(script.Parent.Parent.I18n).t

local module = {}

local LINK = "https://devforum.roblox.com/t/worldloader-plugin-documentation/3187419?u=goodbadred"

local AUTHOR = "animation_spoofer"
local INSPIRATION_LINK = "https://devforum.roblox.com/t/worldloader-plugin-import-real-life-places-into-studio/3190878"

local MAP_STEPS = "1. Permita pedidos HTTP quando o Studio pedir.\n2. Cole as coordenadas ou um link do Google Maps / OpenStreetMap.\n3. Selecione Parts ou crie uma área base.\n4. Clique em Baixar e gerar."

local TIPS = "• Ctrl+Z desfaz e Ctrl+Y refaz.\n• Dá para definir um atalho para abrir o painel em Arquivo > Avançado > Personalizar atalhos.\n• Em Mundo gerado você enquadra, seleciona ou apaga cada categoria."

function module.start(holder: Frame)
	local page = UI.page(holder)
	page.Visible = true

	local docs = UI.card(page, t("Documentação"), 1)
	UI.label({ Text = t("Clique na caixa e copie o link (Ctrl+C)."), LayoutOrder = 1, Parent = docs }, "TextMuted")
	local linkbox = UI.input({ Text = LINK, TextEditable = false, TextXAlignment = Enum.TextXAlignment.Left, LayoutOrder = 2, Parent = docs })
	linkbox.Focused:Connect(function()
		linkbox.CursorPosition = #linkbox.Text + 1
		linkbox.SelectionStart = 1
	end)

	local map = UI.card(page, t("Gerar um mapa real"), 2)
	UI.label({ Text = t(MAP_STEPS), LineHeight = 1.25, Parent = map })

	local tips = UI.card(page, t("Atalhos e dicas"), 3)
	UI.label({ Text = t(TIPS), LineHeight = 1.25, Parent = tips })

	local credits = UI.card(page, t("Créditos"), 4)
	UI.label({ Text = t("Feito por %s", AUTHOR), LayoutOrder = 1, Parent = credits })
	UI.label({ Text = t("Inspirado em Plugin WorldLoader de KIingacgoodbadred"), LayoutOrder = 2, Parent = credits }, "TextMuted")
	local source = UI.input({ Text = INSPIRATION_LINK, TextEditable = false, TextXAlignment = Enum.TextXAlignment.Left, LayoutOrder = 3, Parent = credits })
	source.Focused:Connect(function()
		source.CursorPosition = #source.Text + 1
		source.SelectionStart = 1
	end)
	-- exigido pela licença dos dados do mapa
	UI.label({ Text = "© OpenStreetMap contributors (ODbL)", TextSize = 11, LayoutOrder = 4, Parent = credits }, "TextMuted")
end

return module
