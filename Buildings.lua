-- Organiza os dados do OpenStreetMap antes de construir os prédios:
--  * um contorno coberto por "building:part" não é desenhado por cima das partes;
--  * relações multipolygon viram contornos fechados, com os pátios.
local Buildings = {}

-- Fração mínima da planta coberta por partes para o contorno ser substituído.
local COVERAGE = 0.5

local function points(elements, nodes, ids)
	local result = {}
	for _, id in ids do
		local index = nodes[id]
		if index then
			local v2 = elements[index].v2
			table.insert(result, { x = v2.X, z = v2.Y })
		end
	end
	return result
end

local function isTrue(value: any): boolean
	return value ~= nil and value ~= "no"
end

-- Junta os pedaços (listas de ids de nós) em anéis fechados; descarta os incompletos.
function Buildings.assemble(segments: { { number } }): { { number } }
	local rings = {}
	local pending = table.clone(segments)
	while #pending > 0 do
		local ring = table.clone(table.remove(pending) :: { number })
		local joined = true
		while ring[1] ~= ring[#ring] and joined do
			joined = false
			for index, segment in pending do
				local last = ring[#ring]
				if segment[1] == last then
					table.move(segment, 2, #segment, #ring + 1, ring)
				elseif segment[#segment] == last then
					for i = #segment - 1, 1, -1 do
						table.insert(ring, segment[i])
					end
				else
					continue
				end
				table.remove(pending, index)
				joined = true
				break
			end
		end
		if #ring > 3 and ring[1] == ring[#ring] then
			table.insert(rings, ring)
		end
	end
	return rings
end

-- Retorna (ids de vias que não devem ser extrudadas, prédios vindos de relações).
function Buildings.prepare(elements, nodes, ways, Architecture)
	local skip: { [number]: boolean } = {}
	local multipolygons = {}
	local parts, outlines = {}, {}

	for _, element in elements do
		local tags = element.tags
		if element.type ~= "relation" or not tags or tags.type ~= "multipolygon" then
			continue
		end
		if not isTrue(tags.building) and not isTrue(tags["building:part"]) then
			continue
		end

		local outerSegments, innerSegments, outerWays = {}, {}, {}
		for _, member in element.members or {} do
			if member.type ~= "way" then
				continue
			end
			local index = ways[member.ref]
			if not index then
				continue
			end
			local inner = member.role == "inner"
			table.insert(if inner then innerSegments else outerSegments, elements[index].nodes)
			if not inner then
				table.insert(outerWays, member.ref)
			end
		end

		local outers = Buildings.assemble(outerSegments)
		if #outers == 0 then
			continue
		end
		local holes = {}
		for _, ring in Buildings.assemble(innerSegments) do
			table.insert(holes, Architecture.clean(points(elements, nodes, ring), true))
		end

		for number, ring in outers do
			local outer = Architecture.clean(points(elements, nodes, ring))
			if #outer < 3 then
				continue
			end
			local own = {}
			for _, hole in holes do
				if #hole >= 3 and Architecture.inside(hole[1], outer) then
					table.insert(own, hole)
				end
			end
			local building = { id = `{element.id}:{number}`, tags = tags, outer = outer, holes = own }
			table.insert(multipolygons, building)
			table.insert(if isTrue(tags["building:part"]) then parts else outlines, { building = building, ring = outer })
		end
		for _, ref in outerWays do
			skip[ref] = true
		end
	end

	for id, index in ways do
		local way = elements[index]
		local tags = way.tags
		if not tags or skip[id] or not way.nodes then
			continue
		end
		local isPart = isTrue(tags["building:part"])
		if not isPart and not isTrue(tags.building) then
			continue
		end
		local ring = Architecture.clean(points(elements, nodes, way.nodes))
		if #ring >= 3 then
			table.insert(if isPart then parts else outlines, { id = id, ring = ring })
		end
	end

	for _, part in parts do
		part.center = Architecture.centroid(part.ring)
		part.area = Architecture.area(part.ring)
	end

	for _, outline in outlines do
		local covered = 0
		for _, part in parts do
			if Architecture.inside(part.center, outline.ring) then
				covered += part.area
			end
		end
		if covered >= Architecture.area(outline.ring) * COVERAGE then
			if outline.building then
				table.remove(multipolygons, table.find(multipolygons, outline.building))
			else
				skip[outline.id] = true
			end
		end
	end

	return skip, multipolygons
end

return Buildings
