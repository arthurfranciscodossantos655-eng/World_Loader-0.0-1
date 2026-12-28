-- Estado das propriedades e regras de geração, separado da interface.
local HttpService = game:GetService("HttpService")

local Presets = require(script.Parent.UI.Presets)
local Store = require(script.Parent.Store)

local Settings = {}

local SAVES_KEY = "PropertySaves"

local materials = { "Plastic", "SmoothPlastic", "Neon", "Wood", "WoodPlanks", "Marble", "Slate", "Concrete", "Asphalt", "Granite", "Brick", "Pebble", "Cobblestone", "CorrodedMetal", "DiamondPlate", "Foil", "Metal", "Grass", "Sand", "Fabric", "Ice" }

Settings.ITEM_TYPES = {
	["Material"] = materials,
	["Tie Texture"] = { "ConcreteTies", "WoodenTies" },
}

-- Valores mínimos: zero ou negativo em certos campos travava o Studio (loop de passo 0).
local MINIMUMS = {
	["Default Height"] = 0.1,
	["Height per floor"] = 0.1,
	["Height"] = 0.01,
	["Width"] = 0.01,
	["Ballast Height"] = 0.001,
	["Ballast Width"] = 0.1,
	["Rail Gauge"] = 0.1,
	["Elevation multiplier"] = 0,
	["Train platform height multiplier"] = 0.01,
}

local values: { [string]: { [string]: any } } = {}
local listeners = {}
local plugin: Plugin

local function sanitize(key: string, value: any, default: any): any
	local expected = typeof(default)
	if expected == "number" then
		local number = tonumber(value)
		if not number or number ~= number or math.abs(number) == math.huge then
			return default
		end
		return math.max(number, MINIMUMS[key] or -math.huge)
	elseif expected == "Color3" then
		if typeof(value) == "Color3" then
			return value
		elseif type(value) == "table" and type(value[1]) == "number" and type(value[2]) == "number" and type(value[3]) == "number" then
			return Color3.new(value[1], value[2], value[3])
		end
		return default
	end
	if typeof(value) ~= expected then
		return default
	end
	-- um save corrompido com material/textura inexistente quebrava a pré-visualização
	local options = if string.find(key, "Material") then materials elseif key == "Tie Texture" then Settings.ITEM_TYPES["Tie Texture"] else nil
	if options and not table.find(options, value) then
		return default
	end
	return value
end

local function notify(category: string)
	for _, callback in listeners do
		callback(category)
	end
end

-- Aplica um preset ou um save; chaves ausentes (saves antigos) recebem o padrão.
function Settings.apply(category: string, source: { [string]: any }?)
	local defaults = Presets[category][1]
	local target = values[category] or {}
	values[category] = target
	for key, default in defaults do
		if key ~= "Preset Name" then
			local raw = if source then source[key] else nil
			target[key] = if raw == nil then default else sanitize(key, raw, default)
		end
	end
	notify(category)
end

function Settings.set(category: string, key: string, value: any)
	values[category][key] = sanitize(key, value, values[category][key])
	notify(category)
end

function Settings.get(category: string, key: string): any
	return values[category][key]
end

function Settings.getProperties()
	return values
end

function Settings.getGenerationRules()
	return values["Generation Rules"]
end

function Settings.onChanged(callback: (string) -> ())
	table.insert(listeners, callback)
	return function()
		local index = table.find(listeners, callback)
		if index then
			table.remove(listeners, index)
		end
	end
end

-- Versão compatível com JSON (cores viram {r, g, b})
function Settings.serialize()
	local snapshot = {}
	for category, entries in values do
		local copy = {}
		for key, value in entries do
			copy[key] = if typeof(value) == "Color3" then { value.R, value.G, value.B } else value
		end
		snapshot[category] = copy
	end
	return snapshot
end

function Settings.restore(snapshot: any)
	if type(snapshot) ~= "table" then
		return
	end
	for category in Presets do
		local source = snapshot[category]
		Settings.apply(category, if type(source) == "table" then source else nil)
	end
end

function Settings.start(pluginObject: Plugin, maid)
	plugin = pluginObject
	Settings.restore(Store.getProperties()) -- últimos valores usados
	Settings.onChanged(function()
		Store.setProperties(Settings.serialize())
	end)
	maid:Give(function()
		table.clear(listeners)
	end)
end

local function readSaves(): { any }
	local raw = plugin:GetSetting(SAVES_KEY)
	if type(raw) ~= "string" then
		return {}
	end
	local ok, decoded = pcall(function()
		return HttpService:JSONDecode(raw)
	end)
	return if ok and type(decoded) == "table" then decoded else {}
end

-- Lista no formato {nome, data, valores}
function Settings.listSaves(): { any }
	local result = {}
	for _, entry in readSaves() do
		if type(entry) == "table" and type(entry[1]) == "string" and type(entry[3]) == "table" then
			table.insert(result, entry)
		end
	end
	return result
end

function Settings.save(name: string): boolean
	local saves = readSaves()
	for _, entry in saves do
		if type(entry) == "table" and entry[1] == name then
			return false
		end
	end

	table.insert(saves, { name, os.date(), Settings.serialize() })
	plugin:SetSetting(SAVES_KEY, HttpService:JSONEncode(saves))
	return true
end

function Settings.load(entry: { any })
	Settings.restore(entry[3])
end

for category in Presets do
	Settings.apply(category, nil)
end

return Settings
