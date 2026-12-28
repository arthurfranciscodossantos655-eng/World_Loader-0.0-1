-- Chão em Parts totalmente plano, colorido pelo que existe no lugar
-- (água, parques, matas, areia, estacionamentos...). Cada célula é cortada exatamente
-- sobre as divisas do mapa, para as bordas saírem retas (sem serrilhado).
local Triangle = require(script.Parent:WaitForChild("Triangle"))
local CreatePart = require(script.Parent:WaitForChild("CreatePart"))
local Architecture = require(script.Parent:WaitForChild("Architecture"))
local Buildings = require(script.Parent:WaitForChild("Buildings"))

local Ground = {}

local SNAP = 0.05 -- studs: cortes mais finos que isso são ignorados
local MAX_PART = 2048 -- limite de tamanho de uma Part

local function paint(priority: number, r: number, g: number, b: number, material: string)
	return { priority = priority, color = Color3.fromRGB(r, g, b), material = material }
end

local DEFAULT = paint(0, 118, 122, 98, "Ground")
local WATER = paint(9, 52, 100, 150, "Glass")

local PAINTS = {
	natural = {
		water = WATER,
		beach = paint(7, 214, 194, 145, "Sand"),
		sand = paint(7, 214, 194, 145, "Sand"),
		wood = paint(4, 52, 86, 40, "Grass"),
		scrub = paint(3, 86, 110, 60, "Grass"),
		grassland = paint(3, 96, 132, 62, "Grass"),
		wetland = paint(3, 80, 108, 84, "Mud"),
		bare_rock = paint(5, 120, 116, 108, "Rock"),
	},
	leisure = {
		swimming_pool = paint(8, 60, 130, 200, "Glass"),
		pitch = paint(6, 60, 138, 64, "Grass"),
		park = paint(3, 82, 142, 60, "Grass"),
		garden = paint(3, 82, 142, 60, "Grass"),
		golf_course = paint(3, 92, 150, 68, "Grass"),
	},
	amenity = {
		parking = paint(6, 92, 92, 94, "Asphalt"),
	},
	landuse = {
		reservoir = WATER,
		basin = WATER,
		forest = paint(4, 52, 86, 40, "Grass"),
		grass = paint(3, 92, 132, 58, "Grass"),
		meadow = paint(2, 100, 136, 62, "Grass"),
		farmland = paint(2, 158, 142, 90, "Ground"),
		cemetery = paint(2, 100, 124, 90, "Grass"),
		residential = paint(1, 138, 134, 122, "Concrete"),
		commercial = paint(1, 146, 140, 134, "Concrete"),
		retail = paint(1, 146, 140, 134, "Concrete"),
		industrial = paint(1, 128, 124, 122, "Concrete"),
		railway = paint(2, 108, 94, 80, "Pebble"),
	},
}

local function paintOf(tags)
	local best
	for key, values in PAINTS do
		local found = tags[key] and values[tags[key]]
		if found and (not best or found.priority > best.priority) then
			best = found
		end
	end
	return best
end

local function collect(elements, nodes, ways)
	local areas = {}
	local coast = {}

	local function add(ids, style, holes)
		local ring = {}
		for _, id in ids do
			local index = nodes[id]
			if index then
				local v2 = elements[index].v2
				table.insert(ring, { x = v2.X, z = v2.Y })
			end
		end
		return ring, style, holes
	end

	for _, element in elements do
		local tags = element.tags
		if not tags then
			continue
		end
		if tags.natural == "coastline" and element.nodes then
			local line = add(element.nodes)
			for i = 1, #line - 1 do
				table.insert(coast, { a = line[i], b = line[i + 1] })
			end
		end
		local style = paintOf(tags)
		if not style then
			continue
		end
		if element.type == "way" and element.nodes and element.nodes[1] == element.nodes[#element.nodes] then
			local ring = add(element.nodes)
			table.insert(areas, { ring = ring, holes = {}, style = style })
		elseif element.type == "relation" and tags.type == "multipolygon" then
			local outer, inner = {}, {}
			for _, member in element.members or {} do
				local index = member.type == "way" and ways[member.ref]
				if index then
					table.insert(if member.role == "inner" then inner else outer, elements[index].nodes)
				end
			end
			local holes = {}
			for _, ids in Buildings.assemble(inner) do
				table.insert(holes, (add(ids)))
			end
			for _, ids in Buildings.assemble(outer) do
				local ring = add(ids)
				table.insert(areas, { ring = ring, holes = holes, style = style })
			end
		end
	end

	-- caixa envolvente, para descartar rápido o que está longe
	for i = #areas, 1, -1 do
		local area = areas[i]
		if #area.ring < 3 then
			table.remove(areas, i)
			continue
		end
		local minX, maxX, minZ, maxZ = math.huge, -math.huge, math.huge, -math.huge
		for _, p in area.ring do
			minX, maxX = math.min(minX, p.x), math.max(maxX, p.x)
			minZ, maxZ = math.min(minZ, p.z), math.max(maxZ, p.z)
		end
		area.minX, area.maxX, area.minZ, area.maxZ = minX, maxX, minZ, maxZ
	end
	return areas, coast
end

-- No OSM a linha da costa tem a terra à esquerda e a água à direita.
-- Aqui X cresce para o oeste e Z para o norte.
local function atSea(coast, x: number, z: number): boolean
	local nearest, strength, side = math.huge, 0, 0
	for _, segment in coast do
		local a, b = segment.a, segment.b
		local dx, dz, px, pz = b.x - a.x, b.z - a.z, x - a.x, z - a.z
		local length = dx * dx + dz * dz
		if length == 0 then
			continue
		end
		local along = math.clamp((px * dx + pz * dz) / length, 0, 1)
		local distance = (px - dx * along) ^ 2 + (pz - dz * along) ^ 2
		local cross = dz * px - dx * pz
		local weight = math.abs(cross) / math.sqrt(length)
		if distance < nearest - 1e-6 or (distance < nearest + 1e-6 and weight > strength) then
			nearest, strength, side = distance, weight, cross
		end
	end
	return side < 0
end

local function styleAt(areas, x: number, z: number)
	local best = DEFAULT
	local point = { x = x, z = z }
	for _, area in areas do
		if area.style.priority > best.priority
			and x >= area.minX and x <= area.maxX and z >= area.minZ and z <= area.maxZ
			and Architecture.inside(point, area.ring)
		then
			local inHole = false
			for _, hole in area.holes do
				if #hole >= 3 and Architecture.inside(point, hole) then
					inHole = true
					break
				end
			end
			if not inHole then
				best = area.style
			end
		end
	end
	return best
end

local function finish(part: BasePart, style)
	part.Color = style.color
	part.Material = (Enum.Material :: any)[style.material]
	part.CanCollide = true
	part.Name = "Chao"
end

-- Corta um polígono convexo pela reta que passa pelo segmento.
local function cut(polygon, segment, out)
	local a, b = segment.a, segment.b
	local dx, dz = b.x - a.x, b.z - a.z
	local length = math.sqrt(dx * dx + dz * dz)
	local sides, positive, negative = {}, false, false
	for i, p in polygon do
		local side = (dx * (p.z - a.z) - dz * (p.x - a.x)) / length
		if math.abs(side) < SNAP then
			side = 0
		end
		sides[i] = side
		positive = positive or side > 0
		negative = negative or side < 0
	end
	if not (positive and negative) then
		table.insert(out, polygon)
		return
	end

	local left, right, crossings = {}, {}, {}
	for i, p in polygon do
		local j = i % #polygon + 1
		local q, s1, s2 = polygon[j], sides[i], sides[j]
		if s1 >= 0 then
			table.insert(left, p)
		end
		if s1 <= 0 then
			table.insert(right, p)
		end
		if s1 == 0 then
			table.insert(crossings, p)
		elseif s1 * s2 < 0 then
			local alpha = s1 / (s1 - s2)
			local point = { x = p.x + (q.x - p.x) * alpha, z = p.z + (q.z - p.z) * alpha }
			table.insert(left, point)
			table.insert(right, point)
			table.insert(crossings, point)
		end
	end

	-- só corta se o segmento realmente passa por dentro do polígono (e não só a reta dele)
	local low, high = math.huge, -math.huge
	for _, p in crossings do
		local along = ((p.x - a.x) * dx + (p.z - a.z) * dz) / length
		low, high = math.min(low, along), math.max(high, along)
	end
	if math.min(high, length) - math.max(low, 0) < SNAP then
		table.insert(out, polygon)
		return
	end
	table.insert(out, left)
	table.insert(out, right)
end

export type Options = {
	map: any, -- grade de pontos (todos na mesma altura)
	elements: { any },
	nodes: { [number]: number },
	ways: { [number]: number },
	parent: Instance,
	offset: number, -- somado à altura bruta
	multiplier: number,
	sink: number, -- quanto o chão fica abaixo das ruas
	scale: number,
}

function Ground.build(options: Options): Model
	local map = options.map
	local areas, coast = collect(options.elements, options.nodes, options.ways)
	local model = Instance.new("Model")
	model.Name = "Terreno"
	local thickness = math.max(0.5, 3 * options.scale)
	local top = (map[1][1].v3.Y + options.offset) * options.multiplier - options.sink

	local function paintAt(x: number, z: number)
		local style = styleAt(areas, x, z)
		if style == DEFAULT and #coast > 0 and atSea(coast, x, z) then
			return WATER
		end
		return style
	end

	-- linhas da grade (a grade é alinhada aos eixos)
	local xs, zs = {}, {}
	for k, point in map[1] do
		xs[k] = point.v3.X
	end
	for j, row in map do
		zs[j] = row[1].v3.Z
	end
	table.sort(xs)
	table.sort(zs)

	-- todas as divisas, separadas pelas células que elas podem tocar
	local buckets = {}
	local function firstCell(lines, value: number): number
		local low, high = 1, #lines - 1
		while low < high do
			local middle = (low + high) // 2
			if lines[middle + 1] < value then
				low = middle + 1
			else
				high = middle
			end
		end
		return low
	end
	local function addSegment(a, b)
		if (a.x - b.x) ^ 2 + (a.z - b.z) ^ 2 < SNAP * SNAP then
			return
		end
		local x0, x1 = math.min(a.x, b.x), math.max(a.x, b.x)
		local z0, z1 = math.min(a.z, b.z), math.max(a.z, b.z)
		if x1 < xs[1] or x0 > xs[#xs] or z1 < zs[1] or z0 > zs[#zs] then
			return
		end
		local segment = { a = a, b = b }
		for i = firstCell(xs, x0), firstCell(xs, x1) do
			for j = firstCell(zs, z0), firstCell(zs, z1) do
				local key = (j - 1) * #xs + i
				buckets[key] = buckets[key] or {}
				table.insert(buckets[key], segment)
			end
		end
	end
	for _, area in areas do
		for i, p in area.ring do
			addSegment(p, area.ring[i % #area.ring + 1])
		end
		for _, hole in area.holes do
			for i, p in hole do
				addSegment(p, hole[i % #hole + 1])
			end
		end
	end
	for _, segment in coast do
		addSegment(segment.a, segment.b)
	end

	local count = 0
	local function breathe()
		count += 1
		if count % 60 == 0 then
			task.wait()
		end
	end

	local function block(x0: number, x1: number, z0: number, z1: number, style)
		local size = Vector3.new(x1 - x0, thickness, z1 - z0)
		finish(CreatePart(model, Vector3.new((x0 + x1) / 2, top - thickness / 2, (z0 + z1) / 2), size), style)
		breathe()
	end

	local function emit(polygon)
		local area, x, z = 0, 0, 0
		for i, p in polygon do
			local q = polygon[i % #polygon + 1]
			area += p.x * q.z - q.x * p.z
			x += p.x
			z += p.z
		end
		if math.abs(area) < 0.02 then
			return
		end
		local style = paintAt(x / #polygon, z / #polygon)
		local y = top - thickness / 2
		for i = 2, #polygon - 1 do
			local a, b, c = polygon[1], polygon[i], polygon[i + 1]
			for _, wedge in Triangle(model, Vector3.new(a.x, y, a.z), Vector3.new(b.x, y, b.z), Vector3.new(c.x, y, c.z)) do
				wedge.Size = Vector3.new(thickness, wedge.Size.Y, wedge.Size.Z)
				finish(wedge, style)
			end
		end
		breathe()
	end

	-- células sem divisa viram blocos; vizinhas da mesma cor são juntadas num bloco só
	local open = {} -- blocos que ainda podem crescer para o próximo z
	local function flush(run)
		block(run.x0, run.x1, run.z0, run.z1, run.style)
	end
	for j = 1, #zs - 1 do
		local runs, current = {}, nil
		for i = 1, #xs - 1 do
			local segments = buckets[(j - 1) * #xs + i]
			local x0, x1, z0, z1 = xs[i], xs[i + 1], zs[j], zs[j + 1]
			local pieces = { { { x = x0, z = z0 }, { x = x1, z = z0 }, { x = x1, z = z1 }, { x = x0, z = z1 } } }
			for _, segment in segments or {} do
				local nextPieces = {}
				for _, piece in pieces do
					cut(piece, segment, nextPieces)
				end
				pieces = nextPieces
			end
			if #pieces == 1 then
				local style = paintAt((x0 + x1) / 2, (z0 + z1) / 2)
				if current and current.style == style and current.x1 == x0 and x1 - current.x0 <= MAX_PART then
					current.x1 = x1
				else
					current = { x0 = x0, x1 = x1, z0 = z0, z1 = z1, style = style }
					table.insert(runs, current)
				end
			else
				current = nil
				for _, piece in pieces do
					emit(piece)
				end
			end
		end

		local stillOpen = {}
		for _, run in runs do
			local key = `{run.x0}:{run.x1}`
			local previous = open[key]
			if previous and previous.style == run.style and previous.z1 == run.z0 and run.z1 - previous.z0 <= MAX_PART then
				previous.z1 = run.z1
				stillOpen[key] = previous
				open[key] = nil
			else
				stillOpen[key] = run
			end
		end
		for _, run in open do
			flush(run)
		end
		open = stillOpen
	end
	for _, run in open do
		flush(run)
	end

	model.Parent = options.parent
	return model
end

return Ground
