-- Responsible for managin generation of all parts

-- Modules
local Coordinates = require(script.Parent:WaitForChild("Coordinates"))
local WayOperations = require(script.Parent:WaitForChild("WayOperations"))
local Settings = require(script.Parent:WaitForChild("Settings"))
local Triangle = require(script.Parent:WaitForChild("Triangle"))
local Elevation = require(script.Parent:WaitForChild("Elevation"))
local Architecture = require(script.Parent:WaitForChild("Architecture"))
local Buildings = require(script.Parent:WaitForChild("Buildings"))
local Ground = require(script.Parent:WaitForChild("Ground"))

-- Services
local CS = game:GetService("CollectionService")


-- Ordem fixa de prioridade: com pairs() o resultado mudava de uma execução para outra.
local TAG_PRIORITY = { "building", "building:part", "highway", "railway", "barrier", "man_made", "natural", "leisure", "amenity", "parking", "landuse" }

local function deepCopy(source)
	local copy = {}
	for key, value in source do
		copy[key] = if type(value) == "table" then deepCopy(value) else value
	end
	return copy
end

local function orderedKeys(source)
	local keys, known = {}, {}
	for _, key in TAG_PRIORITY do
		if source[key] then
			table.insert(keys, key)
			known[key] = true
		end
	end
	local custom = {}
	for key in source do
		if not known[key] then
			table.insert(custom, key)
		end
	end
	table.sort(custom)
	table.move(custom, 1, #custom, #keys + 1, keys)
	return keys
end

local function findProperties(source, tags)
	for _, key in orderedKeys(source) do
		local value = tags[key]
		local category = source[key]
		if not value or type(category) ~= "table" then
			continue
		end
		local entry = category[value] or category["nil"]
		if type(entry) ~= "table" then
			continue
		end
		if entry.operation then
			return entry
		elseif entry.disabled then
			return nil
		end
		-- categoria aninhada (ex.: leisure=pitch + surface=clay)
		local nested = findProperties(entry, tags)
		if nested then
			return nested
		end
	end
	return nil
end


local function GenerateWorld(data: any, offsetVector: Vector2, baseSize: Vector3, basePos: Vector3, elevationMode: string, worldScale: number)

	-- First we need to get GenerationRules and WayProperties

	local folder = script.Parent.Parent.EditableModules
	local WP_module = folder:FindFirstChild("WayProperties") or folder:FindFirstChildOfClass("ModuleScript")
	-- cópia: o módulo do usuário não é alterado entre uma geração e outra
	local WP = deepCopy(require(WP_module))

	local EP = Settings.getProperties()
	local GenerationRules = Settings.getGenerationRules()
	-- Here i just manually connect editedProperties to WayProperties

	-- Guildings
	for _,tag in {"building","building:part"} do
		local T = WP[tag]["nil"]
		T.disabled = not EP["Building"]["Enabled"]
		T.heightPerFloor = EP["Building"]["Height per floor"]
		T.defaultHeight = EP["Building"]["Default Height"]
		T.color = EP["Building"]["Color"]
		T.material = EP["Building"]["Material"]
		T.realArchitecture = EP["Building"]["Real Architecture"]
		T.realColors = EP["Building"]["Real Colors"]

		WP[tag]["nil"] = T
	end

	-- Roads
	for tag,T in WP["highway"] do

		if tag == "path" or tag == "pedestrian" or tag == "footway" then
			T.disabled = not EP["Road"]["Sidewalk Enabled"]
			T.color = EP["Road"]["Sidewalk Color"]
			T.material = EP["Road"]["Sidewalk Material"]
		elseif tag == "track" then
			T.disabled = not EP["Road"]["Rural Road Enabled"]
			T.color = EP["Road"]["Rural Road Color"]
			T.material = EP["Road"]["Rural Road Material"]
		else
			T.disabled = not EP["Road"]["Road Enabled"]
			T.color = EP["Road"]["Road Color"]
			T.material = EP["Road"]["Road Material"]
		end

		WP["highway"][tag] = T

	end

	-- Rails (pain)
	for _,tag in {"rail","light_rail","tram","disused"} do
		local T = WP["railway"][tag]
		if not T or not (T.ballast and T.rails and T.ties) then continue end

		T.gauge = EP["Rail"]["Rail Gauge"]

		T.disabled = not EP["Rail"]["Enabled"]
		T.ballast.color = EP["Rail"]["Ballast Color"]
		T.ballast.material = EP["Rail"]["Ballast Material"]
		T.ballast.height = EP["Rail"]["Ballast Height"]
		T.ballast.width = EP["Rail"]["Ballast Width"]

		T.rails.color = EP["Rail"]["Rail Color"]
		T.rails.material = EP["Rail"]["Rail Material"]

		T.ties.ties3D = EP["Rail"]["3D Ties"]
		T.ties.texture = EP["Rail"]["Tie Texture"]
		T.ties.color = EP["Rail"]["Tie Color"]
		T.ties.material = EP["Rail"]["Tie Material"]

		if EP["Rail"]["Rail Mesh"] == true then
			T.rails.mesh = "RealisticRail" 
		else
			T.rails.mesh = "Rail"
		end

		WP["railway"][tag] = T

	end

	for _,tag in {"barrier"} do
		local T = WP[tag]["nil"]

		T.disabled = not EP["Barrier"]["Enabled"]
		T.color = EP["Barrier"]["Color"]
		T.material = EP["Barrier"]["Material"]
		T.height = EP["Barrier"]["Height"]
		T.width = EP["Barrier"]["Width"]

		WP[tag]["nil"] = T
	end

	local WayProperties = WP

	-- Creating or repairing OSM folder
	local function getFolder(parent: Instance, name: string): Instance
		local found = parent:FindFirstChild(name)
		if not found then
			found = Instance.new("Folder")
			found.Name = name
			found.Parent = parent
		end
		return found
	end

	local Corefolder = getFolder(workspace, "World")
	getFolder(Corefolder, "Invalid")

	local xOff = offsetVector.X
	local yOff = offsetVector.Y

	local nodes = {}
	local ways = {}
	local relations = {}

	local printableWays = {}

	for i,element in data["elements"] do

		if element["type"] == "node" then

			local lat = element["lat"]
			local lon = element["lon"]

			local id = element["id"]

			data["elements"][i]["v2"] = Coordinates.toRobloxOffset(lat,lon,xOff,yOff)
			nodes[id] = i

		elseif element["type"] == "way" then

			local id = element["id"]
			ways[id] = i

			table.insert(printableWays,element)

		elseif element["type"] == "relation" then

			local id = element["id"]
			relations[id] = i

		end

	end
	

	local Map = data["elevation"]
	local terrain = game.Workspace.Terrain
	local elevationOffset = Elevation.getElevationOffset()
	local elevationMultiplier = GenerationRules["Elevation multiplier"]

	local transform_to_terrain = true

	-- "ground": modo plano com chão em Parts. Para ruas e prédios é igual ao modo de elevação.
	local groundMode = elevationMode == "ground"
	local sink = 0
	if groundMode then
		elevationMode = "elevation"
		sink = 1.5 * worldScale

		-- encosta o ponto mais baixo do relevo na peça base
		local lowest = Elevation.lowest()
		if lowest and elevationMultiplier > 0 then
			Elevation.setElevationOffset((basePos.Y + baseSize.Y / 2 + 1 + sink) / elevationMultiplier - lowest)
			elevationOffset = Elevation.getElevationOffset()
		end

		local key = string.format("OSM_ground:%d_%d_%d_%d", basePos.X, basePos.Z, baseSize.X, baseSize.Z)
		if #CS:GetTagged(key) == 0 then
			local model = Ground.build({
				map = Map,
				elements = data["elements"],
				nodes = nodes,
				ways = ways,
				parent = getFolder(getFolder(workspace, "World"), "Ground"),
				offset = elevationOffset,
				multiplier = elevationMultiplier,
				sink = sink,
				scale = worldScale,
			})
			CS:AddTag(model, key)
		end
	end

	if elevationMode == "terrain" then

		for a = 1,#Map - 1 do

			task.wait()

			for b = 1,#Map[a] - 1 do
				
				-- When converting triangles to parts, there are visible lines along their edges, makes terrain look less seemless
				-- To fix this, I make them a bit bigger, forcing them to blend together with other triangles
				-- Also add the elevation offset - if someone were to generate mount everest, it will be generated from around the zero Y-level
				
				local v1 = (Map[a][b]["v3"] + Vector3.new(0,elevationOffset,0)) * Vector3.new(1,elevationMultiplier,1) + Vector3.new(worldScale,0,-worldScale)
				local v2 = (Map[a+1][b]["v3"] + Vector3.new(0,elevationOffset,0)) * Vector3.new(1,elevationMultiplier,1) + Vector3.new(worldScale,0,worldScale)
				local v3 = (Map[a][b+1]["v3"]  + Vector3.new(0,elevationOffset,0)) * Vector3.new(1,elevationMultiplier,1) + Vector3.new(-worldScale,0,-worldScale)
				local v4 = (Map[a+1][b+1]["v3"]  + Vector3.new(0,elevationOffset,0)) * Vector3.new(1,elevationMultiplier,1) + Vector3.new(-worldScale,0,worldScale)

				local tris1 = Triangle(workspace.World,v1,v2,v4)
				local tris2 = Triangle(workspace.World,v1,v3,v4)

				if transform_to_terrain then
					for i,Tt in {tris1,tris2} do
						for j,t in Tt do

							t.Color = Color3.new(0.141176, 0.266667, 0.101961)
							t.Material = Enum.Material.Grass
							t.Size = Vector3.new(4,t.Size.Y,t.Size.Z)
							t.Position -= Vector3.new(0,4,0)

							terrain:FillWedge(t.CFrame,t.Size,Enum.Material.Grass)

							t:Destroy()

						end
					end
				end

			end 
		end
	end


	local function GenerateWay(i: number,corners: {CFrame},properties: any)

		-- Variables
		local way = data["elements"][i]
		local wayId = way["id"]

		if not properties or properties["disabled"] then
			return
		end


		if elevationMode ~= "flat" and (properties.operation == "area" or properties.operation == "rail" and not groundMode) then
			return
		end

		if properties.operation == "area" and GenerationRules["Areas"] == false then
			return
		end

		-- Checks if it alredy exists
		local addToExistingModel = false
		local duplicates = CS:GetTagged("OSM_id:"..wayId)
		for _,duplicate in duplicates do -- duplicate is always just one
			if duplicate:HasTag("WorldLoaderInProgress") then
				addToExistingModel = true
			else
				return
			end
		end

		-- Creates the model
		local positions = {}
		local model = Instance.new("Model")


		for _,nodeId in way["nodes"] do
			local j = nodes[nodeId]

			if not j then
				continue 
			end

			local v2 = data["elements"][j]["v2"]
			local v3 = Vector3.new(v2.X,0,v2.Y)
			table.insert(positions,v3)
		end


		local tags = way["tags"]
		
		-- WayOperations (with SimpleOperations) do all of the work of creating the visuals
		local parts = WayOperations[properties.operation](tags,model,properties,positions,corners,GenerationRules,data["elevation"],elevationMode)


		if elevationMode == "terrain" then
			if parts and #parts > 0 and properties.operation == "way" then

				for _,part in parts do
					if part:IsA("BasePart") and properties.operation == "way" then
						
						-- Sometimes fails because of invalid cframe or size
						pcall(function()
							terrain:FillBlock(part.CFrame,part.Size + Vector3.new(0,4,0),Enum.Material.Asphalt)
						end)
						
					end
				end

				model:Destroy()
				return true -- Returning something, if i dont return anything then task.wait() doesnt happen, leading to potential crashes

			end
		end


		if not parts or #parts == 0 then
			model:Destroy()
			return
		end

		-- engrossa ruas e cercas para baixo, até o chão
		if groundMode and properties.operation ~= "building" and properties.operation ~= "rail" then
			for _, part in parts do
				if part.Parent == model and part:IsA("Part") and part.Shape ~= Enum.PartType.Wedge then
					part.Size += Vector3.new(0, sink, 0)
					part.CFrame = part.CFrame * CFrame.new(0, -sink / 2, 0)
				end
			end
		end

		local children = model:GetChildren()

		-- Sometimes parts spawn with very big negative height, we need to get rid of those
		for _,p in children do
			if p:IsA("BasePart") and p.Position.Y < -100000 then
				p:Destroy()
			end
		end

		if #model:GetChildren() == 0 then
			model:Destroy()
			return
		end
		
		if addToExistingModel then --merge this model with model of same OSM way id ("OSM_id:"..number tag)
			
			local newParts = model:GetChildren()
			local originalParts = duplicates[1]:GetChildren()
			for _,newPart: Part in newParts do
				
				local partFound = false
				
				for _,originalPart in originalParts do
					
					-- GetPivot funciona com Parts e com os Models de trilho (que não têm CFrame)
					if newPart:GetPivot():FuzzyEq(originalPart:GetPivot(), 0.01) then
						partFound = true
						break
					end
					
				end
				
				if partFound then
					newPart:Destroy()
				else
					newPart.Parent = duplicates[1]
				end
			end
			
			model:Destroy()
			return true
			
		else
			model.Parent = getFolder(Corefolder, properties.parent or "Invalid")
			
			if tags and tags["name"] then
				model.Name = tags.name
			end
		end

		-- OSM_id tag makes sure that everytime we are creating a new object, we can check if it already exists
		-- If it already exists, we check if it has WorldLoaderInPorgress, if yes, we merge those two objects,
		-- if no, the new object gets destroyed
		CS:AddTag(model,"OSM_id:"..wayId)
		CS:AddTag(model,"WorldLoaderInProgress")

		return true
		
	end
	
	
	local corners = {
		basePos + Vector3.new(baseSize.X/2,0,baseSize.Z/2),
		basePos + Vector3.new(baseSize.X/2,0,-baseSize.Z/2),
		basePos + Vector3.new(-baseSize.X/2,0,-baseSize.Z/2),
		basePos + Vector3.new(-baseSize.X/2,0,baseSize.Z/2)
	}

	local iter = 0

	-- arquitetura real: decide quais contornos são substituídos por partes ou relações
	local buildingSettings = WayProperties["building"]["nil"]
	local skip, multipolygons = {}, {}
	if buildingSettings.realArchitecture and not buildingSettings.disabled then
		skip, multipolygons = Buildings.prepare(data["elements"], nodes, ways, Architecture)
	end

	local ok, err = pcall(function()
		for id,i in ways do

			local tags = data["elements"][i]["tags"]
			local properties = tags and findProperties(WayProperties, tags)

			if not properties or skip[id] or tags["building:part"] == "no" and not tags["building"] then
				continue
			end

			if GenerateWay(i,corners,properties) then
				iter += 1

				-- If safe mode then give then wait more often
				if iter % 10 == 0 or (GenerationRules["Safe mode (slower generation)"] and iter % 3 == 0) then
					task.wait()
				end
			end

		end

		-- prédios com pátio ou contorno em vários pedaços (relações multipolygon)
		for _,building in multipolygons do
			local tag = "OSM_rel:"..building.id
			if #CS:GetTagged(tag) > 0 then
				continue
			end
			local ground = 0
			if elevationMode ~= "flat" then
				local center = Architecture.centroid(building.outer)
				local hit = Elevation.getOffsetPosition(Vector3.new(center.x,0,center.z), data["elevation"])
				if not hit then
					continue
				end
				ground = hit.Y
			end
			local model = Instance.new("Model")
			local parts = Architecture.build({
				model = model,
				tags = building.tags,
				properties = buildingSettings,
				outer = building.outer,
				holes = building.holes,
				scale = worldScale,
				ground = ground,
				underground = if elevationMode ~= "flat" then 15 * worldScale else 0,
			})
			if #parts == 0 then
				model:Destroy()
				continue
			end
			model.Name = building.tags.name or "Model"
			model:SetAttribute("OSM_type","building")
			model.Parent = getFolder(Corefolder, buildingSettings.parent or "Buildings")
			CS:AddTag(model,tag)
			iter += 1
			if iter % 10 == 0 or (GenerationRules["Safe mode (slower generation)"] and iter % 3 == 0) then
				task.wait()
			end
		end
	end)

	-- Remove as marcas mesmo se houver erro; senão a próxima geração mesclaria modelos errados
	for _,m in CS:GetTagged("WorldLoaderInProgress") do
		CS:RemoveTag(m,"WorldLoaderInProgress")
	end

	if not ok then
		error(err, 0)
	end

	return true

end

return GenerateWorld