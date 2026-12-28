-- Gets Data from apis

-- Modules
local WidgetModule = require(script.Parent.WidgetModule)
local t = require(script.Parent.I18n).t
local Coordinates = require(script.Parent.Coordinates)
local Elevation = require(script.Parent.Elevation)
local Toast = require(script.Parent.UI.Toast)

-- Services
local HS = game:GetService("HttpService")

-- The terrain api has a limit of 100 locations per request and 1 request per second
local LIMIT_PER_URL = 100
local REQUEST_INTERVAL = 1.1
local MAX_ATTEMPTS = 8

local lastElevationRequest = 0

-- Errors are reported locally; no project keys or user data are sent to third parties.
local function fetchJSON(url: string): (any, string?)
	local ok, response = pcall(function()
		return HS:GetAsync(url)
	end)
	if not ok then
		return nil, tostring(response)
	end
	local decodeOK, data = pcall(function()
		return HS:JSONDecode(response)
	end)
	if not decodeOK or type(data) ~= "table" then
		return nil, "invalid JSON response"
	end
	return data, nil
end

local function fetchElevation(url: string): ({any}?, string?)
	local lastError
	for attempt = 1, MAX_ATTEMPTS do
		-- respeita o limite da API e aumenta a espera após falhas
		local waitFor = lastElevationRequest + REQUEST_INTERVAL * math.min(attempt, 4) - os.clock()
		if waitFor > 0 then
			task.wait(waitFor)
		end
		lastElevationRequest = os.clock()

		local data, err = fetchJSON(url)
		if data and type(data.results) == "table" and data.results[1] then
			return data.results, nil
		end
		lastError = err or "invalid response"
	end
	return nil, lastError
end

local function getV3(result: any, offsetVector: Vector2, worldScale: number): Vector3
	--convert meters to studs
	local height = (tonumber(result.elevation) or 0) * 3.57 * worldScale
	local v2 = Coordinates.toRobloxOffset(result.location.lat, result.location.lng, offsetVector.X, offsetVector.Y)
	return Vector3.new(v2.X, height, v2.Y)
end

-- Servidores públicos do Overpass (mesmos dados do OpenStreetMap). Se um recusar, tenta o próximo.
local OVERPASS_SERVERS = {
	"https://overpass.private.coffee/api/interpreter",
	"https://overpass-api.de/api/interpreter",
	"https://maps.vk.com/osm/tools/overpass/api/interpreter",
}
local TILE_METERS = 1500 -- áreas maiores são baixadas em pedaços
local lastGoodServer = 1

local function queryServer(url: string, coords: string): ({any}?, string?)
	local query = "[out:json][timeout:90];"
		.. "(node(" .. coords .. ");way(" .. coords .. ");)->.a;out body;>;out skel qt;"
		.. "(rel[!network](bw.a)(" .. coords .. "););out body;"

	local data, err = fetchJSON(url .. "?data=" .. HS:UrlEncode(query))
	if not data or type(data.elements) ~= "table" then
		return nil, err or "invalid response"
	end
	if data.remark then
		if #data.elements == 0 then
			return nil, tostring(data.remark)
		end
		warn("[WorldLoader] OpenStreetMap may have returned partial data: " .. tostring(data.remark))
	end
	return data.elements, nil
end

local function getTile(coords: string): ({any}?, string?)
	local errors = {}
	for attempt = 0, #OVERPASS_SERVERS - 1 do
		local index = (lastGoodServer - 1 + attempt) % #OVERPASS_SERVERS + 1
		local url = OVERPASS_SERVERS[index]
		local elements, err = queryServer(url, coords)
		if elements then
			lastGoodServer = index
			return elements, nil
		end
		local host = string.match(url, "//([^/]+)") or url
		local reason = string.sub(tostring(err), 1, 90)
		warn(`[WorldLoader] {host} failed: {err}`)
		table.insert(errors, `{host}: {reason}`)
		-- sem permissão de HTTP não adianta tentar os outros
		if string.find(string.lower(reason), "not enabled", 1, true) then
			break
		end
		task.wait(1)
	end
	return nil, table.concat(errors, "\n")
end

-- Baixa a área inteira, dividindo em blocos e juntando sem repetir elementos.
local function getOSM(south: number, west: number, north: number, east: number, progress: (number, number) -> ()): ({any}?, string?)
	local height = (north - south) * 111320
	local width = (east - west) * 111320 * math.cos(math.rad((north + south) / 2))
	local rows = math.max(1, math.ceil(height / TILE_METERS))
	local columns = math.max(1, math.ceil(width / TILE_METERS))

	local elements, seen = {}, {}
	for row = 0, rows - 1 do
		for column = 0, columns - 1 do
			progress(row * columns + column + 1, rows * columns)
			-- 5 casas decimais (~1 m); com 3 casas a borda podia deslocar dezenas de metros
			local coords = string.format("%.5f,%.5f,%.5f,%.5f",
				south + (north - south) * row / rows,
				west + (east - west) * column / columns,
				south + (north - south) * (row + 1) / rows,
				west + (east - west) * (column + 1) / columns)
			local tile, err = getTile(coords)
			if not tile then
				return nil, err
			end
			for _, element in tile do
				local key = tostring(element.type) .. tostring(element.id)
				local position = seen[key]
				if not position then
					table.insert(elements, element)
					seen[key] = #elements
				elseif element.tags and not elements[position].tags then
					elements[position] = element
				end
			end
		end
	end
	return elements, nil
end

local function timeLeftText(seconds: number): string
	if seconds <= 59 then
		return t("Menos de 1 minuto")
	end
	local minutes = math.round(seconds / 60)
	return t("%s min", minutes)
end

local function getElevation(corners1: {Vector2}, corners2: {Vector2}, offsetVector: Vector2, loadingWidget: any, centerLat: number, centerLon: number, worldScale: number, flat: boolean?): ({any}?, string?)

	local baseUrl = "https://api.opentopodata.org/v1/aster30m?locations="
	local resolution = 0.0003

	-- further from the equator we get, the more stretched out cooridnates become, so we need to correct it
	local resLat = resolution
	local resLon = resolution / math.cos(math.rad(corners1[1].X))

	-- Get a point in the middle of one of the parts that serves as an offset for all elevations
	if flat then
		Elevation.setElevationOffset(300)
	else
		local center, centerError = fetchElevation(baseUrl .. centerLat .. "," .. centerLon)
		if not center then
			return nil, centerError
		end
		Elevation.setElevationOffset(-getV3(center[1], offsetVector, worldScale).Y + 300)
	end

	-- Monta os lotes de cada área
	local areas = {}
	local totalChains = 0

	for i = 1, #corners1 do
		local corner1, corner2 = corners1[i], corners2[i]

		local diffX = corner1.X - corner2.X
		local diffY = corner2.Y - corner1.Y
		local nStepsX = math.max(1, math.floor(diffX / resLat + 0.5))
		local nStepsY = math.max(1, math.floor(diffY / resLon + 0.5))
		local stepX = diffX / nStepsX
		local stepY = diffY / nStepsY

		if flat then
			-- terreno totalmente reto: mesma grade, sempre com altura zero
			local map = {}
			for j = 0, nStepsX do
				map[j + 1] = {}
				for k = 0, nStepsY do
					local lat, lon = corner2.X + stepX * j, corner1.Y + stepY * k
					local point = { location = { lat = lat, lng = lon }, elevation = 0 }
					map[j + 1][k + 1] = { lat = lat, lon = lon, v3 = getV3(point, offsetVector, worldScale) }
				end
			end
			areas[i] = map
			continue
		end

		local chains = { {} }
		for j = 0, nStepsX do
			for k = 0, nStepsY do
				if #chains[#chains] >= LIMIT_PER_URL then
					table.insert(chains, {})
				end
				table.insert(chains[#chains], (corner2.X + stepX * j) .. "," .. (corner1.Y + stepY * k))
			end
		end

		areas[i] = chains
		totalChains += #chains
	end

	if flat then
		return areas, nil
	end

	local Maps = {}
	local usedChains = 0

	for _, chains in areas do
		local Legend = {}
		local Map = {}

		for _, chain in chains do
			local results, err = fetchElevation(baseUrl .. table.concat(chain, "%7C") .. "&interpolation=cubic")
			if not results then
				return nil, err
			end

			usedChains += 1
			loadingWidget:ChangeText(
				t("Ruas baixadas!\nBaixando dados de elevação...\n%s/%s\nTempo restante: %s", usedChains, totalChains, timeLeftText((totalChains - usedChains) * REQUEST_INTERVAL))
			)

			for _, result in results do
				local lat = result.location.lat
				local key = tostring(lat)
				if not Legend[key] then
					Legend[key] = #Map + 1
					Map[Legend[key]] = {}
				end
				table.insert(Map[Legend[key]], {
					lat = lat,
					lon = result.location.lng,
					v3 = getV3(result, offsetVector, worldScale),
				})
			end
		end

		table.insert(Maps, Map)
	end

	return Maps, nil
end


local function getData(corners1: {Vector2}, corners2: {Vector2}, offsetVector: Vector2, elevationMode: string, centerLat: number, centerLon: number, worldScale: number)

	local loadingWidget = WidgetModule.loading(t("Baixando dados das ruas..."))
	local datas = {}

	local streetStarted = os.clock()

	for i = 1, #corners1 do
		local corner1, corner2 = corners1[i], corners2[i]

		local elements, err = getOSM(corner2.X, corner1.Y, corner1.X, corner2.Y, function(current, total)
			if total > 1 then
				loadingWidget:ChangeText(t("Baixando dados das ruas...") .. ` {current}/{total}`)
			end
		end)
		if not elements then
			warn("[WorldLoader] OpenStreetMap request failed: " .. tostring(err))
			loadingWidget:Kill()
			WidgetModule.error(t("Não foi possível baixar as ruas. Possíveis causas:\n• Sem conexão com a internet\n• A área escolhida é grande demais\n• Muitos downloads seguidos (limite do servidor); tente em alguns minutos\n• Os pedidos HTTP não foram permitidos para este plugin") .. "\n\n" .. tostring(err))
			return nil
		end

		datas[i] = { elements = elements }
	end

	local summary = t("Dados baixados! Ruas: %ss", string.format("%.1f", os.clock() - streetStarted))

	if elevationMode ~= "flat" then
		local flat = elevationMode == "ground"
		if not flat then
			loadingWidget:ChangeText(t("Ruas baixadas!\nBaixando dados de elevação..."))
		end
		local elevationStarted = os.clock()

		Elevation.beginSession(centerLat .. "," .. centerLon .. "," .. worldScale .. (if flat then ",flat" else ""))
		local elevations, err = getElevation(corners1, corners2, offsetVector, loadingWidget, centerLat, centerLon, worldScale, flat)
		if not elevations then
			warn("[WorldLoader] Elevation request failed: " .. tostring(err))
			loadingWidget:Kill()
			WidgetModule.error(t("Não foi possível baixar a elevação. Verifique a internet e tente de novo."))
			return nil
		end

		for i, map in elevations do
			datas[i].elevation = map
			datas[i].flatGround = flat
			Elevation.addMapToAllMaps(map)
		end
		if not flat then
			summary ..= t(" · Elevação: %ss", string.format("%.1f", os.clock() - elevationStarted))
		end
	end

	loadingWidget:Kill()
	Toast.show(summary, "success")

	return datas
end

return getData
