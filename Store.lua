-- Persistência: últimos valores usados, opções marcadas e favoritos (plugin:SetSetting/GetSetting).
local PREFS_KEY = "WorldLoaderPrefs"
local FAVORITES_KEY = "WorldLoaderFavorites"
local SAVE_DELAY = 1

local DEFAULTS = {
	home = { latLon = "", scale = "", mode = "flat", terrain = true },
	ui = { tab = "Home", collapsed = {}, language = "", theme = "light", step = 1 },
}

local Store = {}

local plugin: Plugin
local data: any
local dirty = false
local pending: thread? = nil
local listeners = {}

local function deepCopy(value: any): any
	if type(value) ~= "table" then
		return value
	end
	local copy = {}
	for key, child in value do
		copy[key] = deepCopy(child)
	end
	return copy
end

-- Combina o que foi salvo com os padrões, descartando valores de tipo errado.
local function merge(default: any, saved: any): any
	if type(default) ~= "table" then
		return if type(saved) == type(default) then saved else default
	end
	if type(saved) ~= "table" then
		return deepCopy(default)
	end
	if next(default) == nil then
		return deepCopy(saved) -- dicionário livre (ex.: seções recolhidas)
	end
	local result = {}
	for key, child in default do
		result[key] = merge(child, saved[key])
	end
	return result
end

function Store.start(pluginObject: Plugin, maid)
	plugin = pluginObject
	local saved = plugin:GetSetting(PREFS_KEY)
	saved = if type(saved) == "table" then saved else {}
	data = merge(DEFAULTS, saved)
	data.properties = if type(saved.properties) == "table" then saved.properties else nil

	-- registrado primeiro = executado por último na limpeza
	maid:Give(function()
		Store.flush()
		table.clear(listeners)
	end)
end

function Store.flush()
	if pending then
		if coroutine.status(pending) == "suspended" then
			task.cancel(pending)
		end
		pending = nil
	end
	if dirty then
		dirty = false
		plugin:SetSetting(PREFS_KEY, data)
	end
end

local function schedule()
	dirty = true
	if not pending then
		pending = task.delay(SAVE_DELAY, function()
			pending = nil
			Store.flush()
		end)
	end
end

local function notify(section: string)
	for _, callback in listeners do
		callback(section)
	end
end

function Store.onChanged(callback: (string) -> ())
	table.insert(listeners, callback)
	return function()
		local index = table.find(listeners, callback)
		if index then
			table.remove(listeners, index)
		end
	end
end

function Store.get(section: string): any
	return data[section]
end

function Store.set(section: string, key: string, value: any)
	if data[section] and data[section][key] == value then
		return
	end
	data[section][key] = value
	schedule()
	notify(section)
end

-- Para valores aninhados já alterados no lugar (ex.: seções recolhidas).
function Store.touch(section: string)
	schedule()
	notify(section)
end

function Store.replace(section: string, values: any)
	data[section] = merge(DEFAULTS[section], values)
	schedule()
	notify(section)
end

function Store.defaults(section: string): any
	return deepCopy(DEFAULTS[section])
end

function Store.getProperties(): any
	return data.properties
end

function Store.setProperties(serialized: any)
	data.properties = serialized
	schedule()
end

function Store.copy(section: string): any
	return deepCopy(data[section])
end

-- Favoritos -----------------------------------------------------------------

function Store.listFavorites(): { any }
	local result = {}
	local saved = plugin:GetSetting(FAVORITES_KEY)
	if type(saved) == "table" then
		for _, entry in saved do
			if type(entry) == "table" and type(entry.name) == "string" and type(entry.data) == "table" then
				table.insert(result, entry)
			end
		end
	end
	return result
end

local function writeFavorites(favorites)
	plugin:SetSetting(FAVORITES_KEY, favorites)
	notify("favorites")
end

-- Salva ou substitui um favorito com o mesmo nome.
function Store.saveFavorite(name: string, favoriteData: any)
	local favorites = Store.listFavorites()
	local entry = { name = name, date = os.date("%d/%m/%Y %H:%M"), data = favoriteData }
	for index, existing in favorites do
		if existing.name == name then
			favorites[index] = entry
			writeFavorites(favorites)
			return
		end
	end
	table.insert(favorites, entry)
	writeFavorites(favorites)
end

function Store.deleteFavorite(name: string): (any, number?)
	local favorites = Store.listFavorites()
	for index, entry in favorites do
		if entry.name == name then
			table.remove(favorites, index)
			writeFavorites(favorites)
			return entry, index
		end
	end
	return nil, nil
end

function Store.restoreFavorite(entry: any, index: number)
	local favorites = Store.listFavorites()
	for _, existing in favorites do
		if existing.name == entry.name then
			return
		end
	end
	table.insert(favorites, math.clamp(index, 1, #favorites + 1), entry)
	writeFavorites(favorites)
end

return Store
