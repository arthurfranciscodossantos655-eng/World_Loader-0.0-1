-- Prédios com o volume real, no estilo do Blosm (Blender): partes, alturas, telhados,
-- cores e pátios, a partir das etiquetas "Simple 3D Buildings" do OpenStreetMap.
-- Não cria janelas, portas nem ornamentos.
local Triangle = require(script.Parent:WaitForChild("Triangle"))

local Architecture = {}

local THICKNESS = 0.15 -- espessura (studs) das faces de telhado e empena
local ROOF_DEFAULT_COLOR = Color3.fromRGB(150, 82, 66)

type Point = { x: number, z: number }

-- Leitura das etiquetas ------------------------------------------------------

-- "12", "12 m", "12,5" ou "40'" (pés) -> metros
function Architecture.meters(value: any): number?
	if type(value) ~= "string" and type(value) ~= "number" then
		return nil
	end
	local text = string.gsub(tostring(value), ",", ".")
	local number = tonumber(string.match(text, "^%s*(%-?%d+%.?%d*)"))
	if not number then
		return nil
	end
	if string.find(text, "'", 1, true) or string.find(text, "ft", 1, true) then
		number *= 0.3048
	end
	return number
end

local COLORS = {
	white = "#f0f0ec", black = "#2b2b2b", grey = "#9a9a9a", gray = "#9a9a9a", lightgrey = "#c9c9c9",
	lightgray = "#c9c9c9", darkgrey = "#5c5c5c", darkgray = "#5c5c5c", silver = "#c0c0c0",
	red = "#b5453a", darkred = "#7e2a22", maroon = "#7a2f2f", orange = "#d98a45", brown = "#8a5a3c",
	beige = "#ddcdaa", tan = "#cfb28c", cream = "#efe4c4", yellow = "#e3c45a", green = "#5f8f5a",
	darkgreen = "#3d6440", blue = "#4d74a8", lightblue = "#a9c6de", darkblue = "#2f4a73",
	pink = "#dc9ca0", purple = "#7c5a8c",
}

function Architecture.color(value: any): Color3?
	if type(value) ~= "string" then
		return nil
	end
	local text = string.lower((string.gsub(value, "[%s_%-]", "")))
	text = COLORS[text] or text
	local hex = string.match(text, "^#(%x+)$")
	if hex and #hex == 3 then
		hex = string.gsub(hex, "%x", "%0%0")
	end
	if hex and #hex == 6 then
		return Color3.fromHex(hex)
	end
	return nil
end

local MATERIALS = {
	brick = "Brick", bricks = "Brick", concrete = "Concrete", cement_block = "Concrete",
	stone = "Slate", sandstone = "Sandstone", limestone = "Limestone", marble = "Marble",
	granite = "Granite", wood = "WoodPlanks", timber_framing = "WoodPlanks", metal = "Metal",
	copper = "Metal", steel = "Metal", glass = "Glass", mirror = "Glass", plaster = "SmoothPlastic",
	roof_tiles = "ClayRoofTiles", tile = "ClayRoofTiles", tiles = "ClayRoofTiles", slate = "Slate",
	tar_paper = "Asphalt", asphalt = "Asphalt", gravel = "Pebble", thatch = "Grass", grass = "Grass",
}

local function material(value: any): Enum.Material?
	local name = type(value) == "string" and MATERIALS[string.lower(value)]
	if not name then
		return nil
	end
	local ok, result = pcall(function()
		return (Enum.Material :: any)[name]
	end)
	return if ok then result else nil
end

local COMPASS = {
	N = 0, NNE = 22.5, NE = 45, ENE = 67.5, E = 90, ESE = 112.5, SE = 135, SSE = 157.5,
	S = 180, SSW = 202.5, SW = 225, WSW = 247.5, W = 270, WNW = 292.5, NW = 315, NNW = 337.5,
}

local ROOF_ALIASES = {
	gabled = "gabled", ["half-hipped"] = "gabled", gambrel = "gabled", saltbox = "gabled", round = "gabled",
	hipped = "hipped", mansard = "hipped",
	pyramidal = "pyramidal", conical = "pyramidal", cone = "pyramidal",
	dome = "dome", onion = "dome",
	skillion = "skillion", lean_to = "skillion",
}

-- Geometria no plano ---------------------------------------------------------

local function signedArea(ring: { Point }): number
	local sum = 0
	local previous = ring[#ring]
	for _, point in ring do
		sum += previous.x * point.z - point.x * previous.z
		previous = point
	end
	return sum / 2
end

function Architecture.area(ring: { Point }): number
	return math.abs(signedArea(ring))
end

local function same(a: Point, b: Point): boolean
	return math.abs(a.x - b.x) < 1e-4 and math.abs(a.z - b.z) < 1e-4
end

-- Remove repetidos (inclusive o ponto final igual ao primeiro) e força a orientação.
function Architecture.clean(points: { any }, clockwise: boolean?): { Point }
	local ring = {}
	for _, p in points do
		local point = if typeof(p) == "Vector3" then { x = p.X, z = p.Z } else { x = p.x, z = p.z }
		if #ring == 0 or not same(ring[#ring], point) then
			table.insert(ring, point)
		end
	end
	while #ring > 1 and same(ring[1], ring[#ring]) do
		table.remove(ring)
	end
	local isClockwise = #ring >= 3 and signedArea(ring) < 0
	if #ring >= 3 and isClockwise ~= (clockwise == true) then
		local reversed = {}
		for i = #ring, 1, -1 do
			table.insert(reversed, ring[i])
		end
		return reversed
	end
	return ring
end

function Architecture.inside(point: Point, ring: { Point }): boolean
	local result = false
	local previous = ring[#ring]
	for _, current in ring do
		if (current.z > point.z) ~= (previous.z > point.z)
			and point.x < (previous.x - current.x) * (point.z - current.z) / (previous.z - current.z) + current.x
		then
			result = not result
		end
		previous = current
	end
	return result
end

function Architecture.centroid(ring: { Point }): Point
	local x, z = 0, 0
	for _, p in ring do
		x += p.x
		z += p.z
	end
	return { x = x / #ring, z = z / #ring }
end

local function cross(a: Point, b: Point, c: Point): number
	return (b.x - a.x) * (c.z - a.z) - (b.z - a.z) * (c.x - a.x)
end

local function segmentsCross(a: Point, b: Point, c: Point, d: Point): boolean
	local d1, d2 = cross(a, b, c), cross(a, b, d)
	local d3, d4 = cross(c, d, a), cross(c, d, b)
	return d1 * d2 < 0 and d3 * d4 < 0
end

local function onSegment(a: Point, b: Point, p: Point): boolean
	if same(p, a) or same(p, b) or math.abs(cross(a, b, p)) > 1e-6 then
		return false
	end
	return (p.x - a.x) * (p.x - b.x) + (p.z - a.z) * (p.z - b.z) <= 0
end

-- O corte a partir de ring[i] até b sai para dentro do polígono?
local function inCone(ring: { Point }, i: number, b: Point): boolean
	local n = #ring
	local a, before, after = ring[i], ring[(i - 2) % n + 1], ring[i % n + 1]
	if cross(a, after, before) >= 0 then
		return cross(a, b, before) > 0 and cross(b, a, after) > 0
	end
	return not (cross(a, b, after) >= 0 and cross(b, a, before) >= 0)
end

-- Liga cada pátio ao contorno externo por um "corte", virando um polígono só.
local function bridge(outer: { Point }, holes: { { Point } }): { Point }
	local ring = table.clone(outer)
	for index, hole in holes do
		local best, bestOuter, bestHole = math.huge, nil, nil
		for i, a in ring do
			for j, b in hole do
				local distance = (a.x - b.x) ^ 2 + (a.z - b.z) ^ 2
				if distance >= best or not inCone(ring, i, b) or not inCone(hole, j, a) then
					continue
				end
				local blocked = false
				local rings = { ring }
				table.move(holes, index, #holes, 2, rings)
				for _, other in rings do
					local previous = other[#other]
					for _, current in other do
						if segmentsCross(a, b, previous, current) or onSegment(a, b, current) then
							blocked = true
							break
						end
						previous = current
					end
					if blocked then
						break
					end
				end
				if not blocked then
					best, bestOuter, bestHole = distance, i, j
				end
			end
		end
		if bestOuter then
			local merged = table.move(ring, 1, bestOuter, 1, {})
			for offset = 0, #hole do
				table.insert(merged, table.clone(hole[(bestHole - 1 + offset) % #hole + 1]))
			end
			table.insert(merged, table.clone(ring[bestOuter]))
			table.move(ring, bestOuter + 1, #ring, #merged + 1, merged)
			ring = merged
		end
	end
	return ring
end

-- Corte de orelhas; aceita os vértices duplicados criados pelos pátios.
function Architecture.triangulate(outer: { Point }, holes: { { Point } }?): { { Point } }
	local ring = if holes and #holes > 0 then bridge(outer, holes) else table.clone(outer)
	local triangles = {}
	local guard = #ring * #ring + 10
	local i = 1
	while #ring > 3 and guard > 0 do
		guard -= 1
		local n = #ring
		i = (i - 1) % n + 1
		local a, b, c = ring[(i - 2) % n + 1], ring[i], ring[i % n + 1]
		local turn = cross(a, b, c)
		local ear = turn > -1e-9
		if ear and turn > 1e-9 then
			for _, p in ring do
				if not (same(p, a) or same(p, b) or same(p, c))
					and cross(a, b, p) >= 0 and cross(b, c, p) >= 0 and cross(c, a, p) >= 0
				then
					ear = false
					break
				end
			end
		end
		if ear then
			if turn > 1e-9 then
				table.insert(triangles, { a, b, c })
			end
			table.remove(ring, i)
		else
			i += 1
		end
	end
	if #ring == 3 and math.abs(cross(ring[1], ring[2], ring[3])) > 1e-9 then
		table.insert(triangles, { ring[1], ring[2], ring[3] })
	end
	return triangles
end

-- Retângulo de menor área que envolve a planta: define a direção da cumeeira.
local function frameOf(ring: { Point })
	local best
	local previous = ring[#ring]
	for _, current in ring do
		local dx, dz = current.x - previous.x, current.z - previous.z
		local length = math.sqrt(dx * dx + dz * dz)
		previous = current
		if length < 1e-6 then
			continue
		end
		dx, dz = dx / length, dz / length
		local minU, maxU, minV, maxV = math.huge, -math.huge, math.huge, -math.huge
		for _, p in ring do
			local u, v = p.x * dx + p.z * dz, -p.x * dz + p.z * dx
			minU, maxU = math.min(minU, u), math.max(maxU, u)
			minV, maxV = math.min(minV, v), math.max(maxV, v)
		end
		local area = (maxU - minU) * (maxV - minV)
		if not best or area < best.area - 1e-6 then
			best = { area = area, ux = dx, uz = dz, halfU = (maxU - minU) / 2, halfV = (maxV - minV) / 2, midU = (maxU + minU) / 2, midV = (maxV + minV) / 2 }
		end
	end
	if best and best.halfV > best.halfU then
		-- u é sempre o lado comprido
		best.ux, best.uz = -best.uz, best.ux
		best.halfU, best.halfV = best.halfV, best.halfU
		best.midU, best.midV = best.midV, -best.midU
	end
	return best
end

-- Recorta o polígono (em coordenadas u, v) mantendo a*u + b*v + c >= 0.
local function clip(polygon: { any }, a: number, b: number, c: number): { any }
	local result = {}
	local previous = polygon[#polygon]
	for _, current in polygon do
		local d0 = a * previous.u + b * previous.v + c
		local d1 = a * current.u + b * current.v + c
		if (d0 >= 0) ~= (d1 >= 0) then
			local t = d0 / (d0 - d1)
			table.insert(result, { u = previous.u + (current.u - previous.u) * t, v = previous.v + (current.v - previous.v) * t })
		end
		if d1 >= 0 then
			table.insert(result, current)
		end
		previous = current
	end
	return result
end

-- Criação das Parts ----------------------------------------------------------

local function emit(model: Instance, parts: { BasePart }, a: Vector3, b: Vector3, c: Vector3, color: Color3, mat: Enum.Material, thickness: number)
	for _, wedge in Triangle(nil, a, b, c) do
		wedge.Size = Vector3.new(thickness, wedge.Size.Y, wedge.Size.Z)
		wedge.Color = color
		wedge.Material = mat
		wedge.Name = "BuildingPart"
		wedge:SetAttribute("OSM_type", "building_part")
		wedge.Parent = model
		table.insert(parts, wedge)
	end
end

local function at(p: Point, y: number): Vector3
	return Vector3.new(p.x, y, p.z)
end

-- Bloco vertical com a forma da planta.
local function prism(model, parts, outer, holes, bottom: number, top: number, color, mat)
	if top - bottom < 0.01 then
		return
	end
	local middle = (top + bottom) / 2
	for _, t in Architecture.triangulate(outer, holes) do
		emit(model, parts, at(t[1], middle), at(t[2], middle), at(t[3], middle), color, mat, top - bottom)
	end
end

-- Telhados feitos de planos (duas águas, quatro águas, uma água).
local function planarRoof(model, parts, ring, shape: string, base: number, roofHeight: number, tags, frame, roof, wall)
	local ux, uz = frame.ux, frame.uz
	local halfU, halfV, midU, midV = frame.halfU, frame.halfV, frame.midU, frame.midV
	if shape == "gabled" and tags["roof:orientation"] == "across" then
		ux, uz = -uz, ux
		halfU, halfV = halfV, halfU
		midU, midV = midV, -midU
	end

	local function toLocal(p: Point)
		return { u = p.x * ux + p.z * uz - midU, v = -p.x * uz + p.z * ux - midV }
	end
	local function toWorld(p, y: number): Vector3
		local u, v = p.u + midU, p.v + midV
		return Vector3.new(u * ux - v * uz, y, u * uz + v * ux)
	end

	local regions, heightAt, creases
	if shape == "gabled" then
		regions = { { { 0, 1, 0 } }, { { 0, -1, 0 } } }
		creases = { { 0, 1, 0 } }
		heightAt = function(p)
			return roofHeight * math.max(0, 1 - math.abs(p.v) / halfV)
		end
	elseif shape == "hipped" then
		local k = halfU - halfV
		regions = {
			{ { 0, 1, 0 }, { -1, 1, k }, { 1, 1, k } },
			{ { 0, -1, 0 }, { -1, -1, k }, { 1, -1, k } },
			{ { 1, -1, -k }, { 1, 1, -k } },
			{ { -1, -1, -k }, { -1, 1, -k } },
		}
		creases = { { 0, 1, 0 }, { 1, -1, -k }, { 1, 1, -k }, { -1, -1, -k }, { -1, 1, -k } }
		heightAt = function(p)
			return roofHeight * math.clamp(math.min(halfV - math.abs(p.v), halfU - math.abs(p.u)) / halfV, 0, 1)
		end
	else -- skillion: roof:direction é para onde a água escorre
		local direction = tags["roof:direction"]
		local degrees = tonumber(direction) or COMPASS[string.upper(tostring(direction or ""))]
		local dx, dz
		if degrees then
			-- no Roblox deste plugin, leste é -X e norte é +Z
			dx, dz = -math.sin(math.rad(degrees)), math.cos(math.rad(degrees))
		else
			dx, dz = -uz, ux
		end
		local low, high = math.huge, -math.huge
		for _, p in ring do
			local d = p.x * dx + p.z * dz
			low, high = math.min(low, d), math.max(high, d)
		end
		regions, creases = { {} }, {}
		heightAt = function(p)
			local w = toWorld(p, 0)
			return roofHeight * math.clamp((high - (w.X * dx + w.Z * dz)) / math.max(high - low, 1e-6), 0, 1)
		end
	end

	local footprint = {}
	for _, p in ring do
		table.insert(footprint, toLocal(p))
	end

	for _, region in regions do
		local polygon = footprint
		for _, plane in region do
			polygon = clip(polygon, plane[1], plane[2], plane[3])
			if #polygon < 3 then
				break
			end
		end
		if #polygon < 3 then
			continue
		end
		local flat = {}
		for _, p in polygon do
			table.insert(flat, { x = p.u, z = p.v })
		end
		for _, t in Architecture.triangulate(Architecture.clean(flat)) do
			local corners = {}
			for i = 1, 3 do
				local p = { u = t[i].x, v = t[i].z }
				corners[i] = toWorld(p, base + heightAt(p))
			end
			emit(model, parts, corners[1], corners[2], corners[3], roof.color, roof.material, THICKNESS)
		end
	end

	-- empenas: fecham o vão entre o topo da parede e o telhado
	local previous = footprint[#footprint]
	for _, current in footprint do
		local cuts = { 0, 1 }
		for _, plane in creases do
			local d0 = plane[1] * previous.u + plane[2] * previous.v + plane[3]
			local d1 = plane[1] * current.u + plane[2] * current.v + plane[3]
			if (d0 >= 0) ~= (d1 >= 0) then
				table.insert(cuts, d0 / (d0 - d1))
			end
		end
		table.sort(cuts)
		for i = 1, #cuts - 1 do
			local function point(t: number)
				return { u = previous.u + (current.u - previous.u) * t, v = previous.v + (current.v - previous.v) * t }
			end
			local a, b = point(cuts[i]), point(cuts[i + 1])
			local ha, hb = heightAt(a), heightAt(b)
			if ha > 0.01 then
				emit(model, parts, toWorld(a, base), toWorld(b, base), toWorld(a, base + ha), wall.color, wall.material, THICKNESS)
			end
			if hb > 0.01 then
				local third = if ha > 0.01 then toWorld(a, base + ha) else toWorld(a, base)
				emit(model, parts, toWorld(b, base), toWorld(b, base + hb), third, wall.color, wall.material, THICKNESS)
			end
		end
		previous = current
	end
end

-- Telhados em anéis (pirâmide, cone, cúpula): a planta encolhe até o topo.
local function ringRoof(model, parts, ring, shape: string, base: number, roofHeight: number, roof)
	local center = Architecture.centroid(ring)
	local steps = if shape == "dome" then 4 else 1
	local function vertex(p: Point, step: number): Vector3
		local t = step / steps
		local scale, rise
		if shape == "dome" then
			scale, rise = math.cos(t * math.pi / 2), math.sin(t * math.pi / 2)
		else
			scale, rise = 1 - t, t
		end
		return Vector3.new(center.x + (p.x - center.x) * scale, base + roofHeight * rise, center.z + (p.z - center.z) * scale)
	end
	for step = 0, steps - 1 do
		local previous = ring[#ring]
		for _, current in ring do
			local a, b = vertex(previous, step), vertex(current, step)
			local c, d = vertex(current, step + 1), vertex(previous, step + 1)
			emit(model, parts, a, b, c, roof.color, roof.material, THICKNESS)
			if step < steps - 1 then
				emit(model, parts, a, c, d, roof.color, roof.material, THICKNESS)
			end
			previous = current
		end
	end
end

-- Construção -------------------------------------------------------------------

export type Options = {
	model: Instance,
	tags: { [string]: string },
	properties: any,
	outer: { Point },
	holes: { { Point } }?,
	scale: number,
	ground: number, -- Y do chão
	underground: number, -- quanto descer abaixo do chão (mapas com relevo)
}

function Architecture.build(options: Options): { BasePart }
	local tags, properties, model = options.tags, options.properties, options.model
	local ring = Architecture.clean(options.outer)
	local parts = {}
	if #ring < 3 then
		return parts
	end
	local holes = {}
	for _, hole in options.holes or {} do
		local cleaned = Architecture.clean(hole, true)
		if #cleaned >= 3 then
			table.insert(holes, cleaned)
		end
	end

	local toStuds = options.scale / 0.28
	local perLevel = properties.heightPerFloor or 3
	local shape = ROOF_ALIASES[tags["roof:shape"] or ""]
	if #holes > 0 then
		shape = nil -- telhado inclinado sobre pátio não é suportado: fica plano
	end
	local frame = frameOf(ring)
	if not frame or frame.halfV < 1e-3 then
		shape = nil
	end

	-- alturas em metros. "height" já inclui o telhado; "building:levels" não.
	local roofHeight = 0
	if shape then
		local levels = Architecture.meters(tags["roof:levels"])
		roofHeight = Architecture.meters(tags["roof:height"])
			or (if levels and levels > 0 then levels * perLevel else nil)
			or math.clamp(frame.halfV / toStuds * (if shape == "dome" then 1 else 0.6), 0.8, if shape == "dome" then 30 else 4.5)
	end

	local bottom = Architecture.meters(tags["min_height"])
		or (Architecture.meters(tags["building:min_level"]) or 0) * perLevel

	local height = Architecture.meters(tags["height"]) or Architecture.meters(tags["building:height"])
	local top -- topo das paredes
	if height and height > 0 then
		roofHeight = math.min(roofHeight, height - bottom)
		top = height - roofHeight
	else
		local levels = Architecture.meters(tags["building:levels"])
		top = if levels and levels > 0 then levels * perLevel else math.max(properties.defaultHeight, bottom + perLevel)
	end
	top = math.max(top, bottom)

	local wall = { color = properties.color, material = properties.material }
	local roof = { color = properties.color, material = properties.material }
	if shape then
		roof.color = ROOF_DEFAULT_COLOR
		roof.material = Enum.Material.Slate
	end
	if properties.realColors ~= false then
		wall.color = Architecture.color(tags["building:colour"]) or Architecture.color(tags["building:color"]) or wall.color
		wall.material = material(tags["building:material"]) or wall.material
		roof.color = Architecture.color(tags["roof:colour"]) or Architecture.color(tags["roof:color"]) or (if shape then roof.color else wall.color)
		roof.material = material(tags["roof:material"]) or (if shape then roof.material else wall.material)
	end

	local low = options.ground + bottom * toStuds
	if bottom <= 0 then
		low -= options.underground
	end
	local high = options.ground + top * toStuds
	prism(model, parts, ring, holes, low, high, wall.color, wall.material)

	-- laje de outra cor quando o telhado plano tem cor própria
	if not shape and (roof.color ~= wall.color or roof.material ~= wall.material) then
		prism(model, parts, ring, holes, high, high + THICKNESS, roof.color, roof.material)
	end

	if shape and roofHeight > 0 then
		if shape == "pyramidal" or shape == "dome" then
			ringRoof(model, parts, ring, shape, high, roofHeight * toStuds, roof)
		else
			planarRoof(model, parts, ring, shape, high, roofHeight * toStuds, tags, frame, roof, wall)
		end
	end

	return parts
end

return Architecture
