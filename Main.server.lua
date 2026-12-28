-- WorldLoader 0.0.1-2 por animation_spoofer
-- Inspirado em Plugin WorldLoader de KIingacgoodbadred:
-- https://devforum.roblox.com/t/worldloader-plugin-import-real-life-places-into-studio/3190878

--[[
Partes do código vêm do WorldLoader original, distribuído sob a licença MIT.
A licença exige que este aviso acompanhe as cópias:

MIT License
Copyright (c) 2024 Klingac

Permission is hereby granted, free of charge, to any person obtaining a copy of this software
and associated documentation files (the "Software"), to deal in the Software without restriction,
including without limitation the rights to use, copy, modify, merge, publish, distribute,
sublicense, and/or sell copies of the Software, and to permit persons to whom the Software is
furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all copies or
substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR IMPLIED, INCLUDING
BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY, FITNESS FOR A PARTICULAR PURPOSE AND
NONINFRINGEMENT. IN NO EVENT SHALL THE AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM,
DAMAGES OR OTHER LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE SOFTWARE.

Outros componentes: texturas de dormentes por BuildIntoTrains, seletor de cor baseado no de
Brambus230605, triangulação de polígonos de https://2dengine.com/doc/polygons.html
]]

-- Para mudar o visual das peças geradas, veja WayProperties na pasta EditableModules

-- Dados: https://www.openstreetmap.org/copyright e https://api.opentopodata.org

------------------------------------------------------------------------------------------------

local VERSION = "0.0.1-2"

local Modules = script.Parent:WaitForChild("Modules")
local Maid = require(Modules.Maid)
local UIManager = require(Modules.UI.UIManager)

local I18n = require(Modules.I18n)
local Logo = require(Modules.UI.Logo)
local t = I18n.t
I18n.init(plugin)

local maid = Maid.new()

local toolbar = plugin:CreateToolbar("WorldLoader")
local toolbarButton = toolbar:CreateButton("Open", VERSION .. " por animation_spoofer", Logo.TOOLBAR_ICON)
toolbarButton.ClickableWhenViewportHidden = true

local widgetInfo = DockWidgetPluginGuiInfo.new(
	Enum.InitialDockState.Float,
	false, -- começa fechado
	false,
	440,
	640,
	360,
	480
)

local interface = plugin:CreateDockWidgetPluginGuiAsync("WorldLoader", widgetInfo)
interface.Title = "WorldLoader " .. VERSION
interface.Name = "WorldLoader Core"
interface.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
maid:Give(interface)

-- Mantém o botão da toolbar sincronizado com a janela (inclusive ao fechar no "X").
local function syncButton()
	toolbarButton:SetActive(interface.Enabled)
end

maid:Give(toolbarButton.Click:Connect(function()
	interface.Enabled = not interface.Enabled
end))
maid:Give(interface:GetPropertyChangedSignal("Enabled"):Connect(syncButton))
syncButton()

-- Atalho configurável em Arquivo > Avançado > Personalizar atalhos
local toggleAction = plugin:CreatePluginAction("WorldLoaderToggle", t("WorldLoader: abrir/fechar"), t("Abre ou fecha o painel do WorldLoader"), Logo.TOOLBAR_ICON, true)
maid:Give(toggleAction.Triggered:Connect(function()
	interface.Enabled = not interface.Enabled
end))

maid:Give(plugin.Unloading:Connect(function()
	maid:Clean()
end))

UIManager.start(interface, maid, VERSION)
