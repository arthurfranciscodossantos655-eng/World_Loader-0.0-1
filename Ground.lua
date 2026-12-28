-- Chão em Parts (wedges) totalmente plano, colorido pelo que existe no lugar
-- (água, parques, matas, areia, estacionamentos...).
local Triangle = require(script.Parent:WaitForChild("Triangle"))
local Architecture = require(script.Parent:WaitForChild("Architecture"))
local Buildings = require(script.Parent:WaitForChild("Buildings"))

local Ground = {}

local SUBDIVISIONS = 4 -- só nas células onde o tipo de solo muda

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

local function emit(model: Instance, a: Vector3, b: Vector3, c: Vector3, style, thickness: number)
	local normal = (b - a):Cross(c - a)
	if normal.Magnitude < 1e-6 then
		return
	end
	normal = normal.Unit
	if normal.Y < 0 then
		normal = -normal
	end
	for _, wedge in Triangle(nil, a, b, c) do
		wedge.Size = Vector3.new(thickness, wedge.Size.Y, wedge.Size.Z)
		wedge.CFrame = wedge.CFrame + normal * (-thickness / 2) -- o topo fica na altura real
		wedge.Color = style.color
		wedge.Material = (Enum.Material :: any)[style.material]
		wedge.CanCollide = true
		wedge.Name = "Chao"
		wedge.Parent = model
	end
end

export type Options = {
	map: any, -- grade de elevação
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

	local function paintAt(x: number, z: number)
		local style = styleAt(areas, x, z)
		if style == DEFAULT and #coast > 0 and atSea(coast, x, z) then
			return WATER
		end
		return style
	end

	local function vertex(v: Vector3): Vector3
		return Vector3.new(v.X, (v.Y + options.offset) * options.multiplier - options.sink, v.Z)
	end

	local count = 0
	local function triangle(a: Vector3, b: Vector3, c: Vector3)
		-- a, b, c ainda com a altura bruta
		local x, z = (a.X + b.X + c.X) / 3, (a.Z + b.Z + c.Z) / 3
		local style = paintAt(x, z)
		emit(model, vertex(a), vertex(b), vertex(c), style, thickness)
		count += 1
		if count % 60 == 0 then
			task.wait()
		end
	end

	-- divide um triângulo plano em n*n menores, sem mudar o formato
	local function split(a: Vector3, b: Vector3, c: Vector3, n: number)
		local function at(i: number, j: number)
			return a + (b - a) * (i / n) + (c - a) * (j / n)
		end
		for i = 0, n - 1 do
			for j = 0, n - 1 - i do
				triangle(at(i, j), at(i + 1, j), at(i, j + 1))
				if i + j < n - 1 then
					triangle(at(i + 1, j), at(i + 1, j + 1), at(i, j + 1))
				end
			end
		end
	end

	local function mixed(a: Vector3, b: Vector3, c: Vector3): boolean
		local first
		for i = 0, SUBDIVISIONS do
			for j = 0, SUBDIVISIONS - i do
				local p = a + (b - a) * (i / SUBDIVISIONS) + (c - a) * (j / SUBDIVISIONS)
				-- um tico para dentro, para não testar em cima da borda
				p = p:Lerp((a + b + c) / 3, 0.02)
				local style = paintAt(p.X, p.Z)
				if first and style ~= first then
					return true
				end
				first = style
			end
		end
		return false
	end

	for i = 1, #map - 1 do
		for j = 1, #map[i] - 1 do
			local v1, v2 = map[i][j].v3, map[i + 1][j].v3
			local v3, v4 = map[i][j + 1].v3, map[i + 1][j + 1].v3
			-- mesma diagonal usada para apoiar ruas e prédios (Elevation.getPosition)
			for _, t in { { v1, v2, v4 }, { v1, v3, v4 } } do
				if mixed(t[1], t[2], t[3]) then
					split(t[1], t[2], t[3], SUBDIVISIONS)
				else
					triangle(t[1], t[2], t[3])
				end
			end
		end
	end

	model.Parent = options.parent
	return model
end

return Ground
