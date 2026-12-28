-- Entende coordenadas digitadas ou coladas de links do Google Maps e do OpenStreetMap.
local CoordParser = {}

local NUMBER = "(%-?%d+%.?%d*)"

local URL_PATTERNS = {
	"!3d" .. NUMBER .. "!4d" .. NUMBER, -- marcador do Google Maps (mais preciso que o @)
	"mlat=" .. NUMBER .. "&mlon=" .. NUMBER, -- marcador do OpenStreetMap
	"[?&]q=" .. NUMBER .. "," .. NUMBER,
	"[?&]query=" .. NUMBER .. "," .. NUMBER,
	"[?&]ll=" .. NUMBER .. "," .. NUMBER,
	"@" .. NUMBER .. "," .. NUMBER,
	"#map=%d+%.?%d*/" .. NUMBER .. "/" .. NUMBER,
}

local function valid(lat: number?, lon: number?): (number?, number?)
	if not lat or not lon or not (math.abs(lat) <= 85) or not (math.abs(lon) <= 180) then
		return nil, nil
	end
	return lat, lon
end

function CoordParser.parse(text: string): (number?, number?)
	local decoded = string.gsub(string.gsub(string.gsub(text, "%%2[Cc]", ","), "%%20", " "), "°", "")

	if string.find(decoded, "http", 1, true) or string.find(decoded, "/", 1, true) then
		for _, pattern in URL_PATTERNS do
			local lat, lon = string.match(decoded, pattern)
			if lat then
				return valid(tonumber(lat), tonumber(lon))
			end
		end
		return nil, nil
	end

	local clean = string.match(decoded, "^%s*%(?%s*(.-)%s*%)?%s*$") :: string

	-- "48.15, 17.11" | "48.15 17.11" | "48.15; 17.11" | "48.15° N, 17.11° E"
	local lat, latSide, lon, lonSide = string.match(clean, "^" .. NUMBER .. "%s*([NSns]?)%s*[,;%s]%s*" .. NUMBER .. "%s*([EWOewo]?)$")
	if lat then
		local a, b = tonumber(lat) :: number, tonumber(lon) :: number
		if latSide == "S" or latSide == "s" then
			a = -math.abs(a)
		end
		if string.match(lonSide, "^[WOwo]$") then
			b = -math.abs(b)
		end
		return valid(a, b)
	end

	-- vírgula decimal: "48,150; 17,117" ou "48,150 17,117"
	local latInt, latDec, lonInt, lonDec = string.match(clean, "^(%-?%d+),(%d+)%s*[;%s]%s*(%-?%d+),(%d+)$")
	if latInt then
		return valid(tonumber(latInt .. "." .. latDec), tonumber(lonInt .. "." .. lonDec))
	end

	return nil, nil
end

return CoordParser
