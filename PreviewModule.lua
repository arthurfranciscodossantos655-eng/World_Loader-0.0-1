-- Atualiza os modelos 3D de pré-visualização (ViewportFrames).
local Objects = script.Parent.Parent.Parent.Objects

-- Valores em metros; 1 stud = 0,28 m
local D = 0.28

local function show(object: any, visible: boolean)
	object.Transparency = if visible then 0 else 1
end

local updaters = {}

updaters["Building"] = function(viewport: ViewportFrame, T)
	for _, child in viewport.Building:GetChildren() do
		if not child:IsA("BasePart") then
			continue
		end
		show(child, T["Enabled"])
		local oldY = child.Position.Y
		local height = T["Default Height"] / D
		child.Position = Vector3.new(child.Position.X, oldY - child.Size.X / 2 + height / 2, child.Position.Z)
		child.Size = Vector3.new(height, child.Size.Y, child.Size.Z)
		child.Material = Enum.Material[T["Material"]]
		child.Color = T["Color"]
	end
end

updaters["Road"] = function(viewport: ViewportFrame, T)
	local model = viewport.Model
	for partName, prefix in { Road = "Road", Sidewalk = "Sidewalk", Rural = "Rural Road" } do
		local part = model[partName]
		part.Color = T[prefix .. " Color"]
		part.Material = Enum.Material[T[prefix .. " Material"]]
		show(part, T[prefix .. " Enabled"])
	end
end

updaters["Rail"] = function(viewport: ViewportFrame, T)
	local model = viewport.Model
	local ballast = model.Ballast
	local length = ballast.Size.Z
	local gauge = T["Rail Gauge"] / D
	local tieHeight = if T["3D Ties"] then 0.1 / D else 0
	local tieWidth = 0.4 / D
	local tiesWidth = gauge * 2

	ballast.Color = T["Ballast Color"]
	ballast.Material = Enum.Material[T["Ballast Material"]]
	ballast.Size = Vector3.new(T["Ballast Width"] / D, T["Ballast Height"] / D, length)
	show(ballast, T["Enabled"])

	local railSize = Vector3.new(0.2 / D, 0.2 / D, length)

	for _, rail in model.Rails:GetChildren() do
		local num = rail:GetAttribute("num")
		local side = if num == 1 then -1 else 1
		local x = side * gauge / 2 - side * railSize.X / 2
		rail.CFrame = ballast.CFrame * CFrame.new(x, railSize.Y / 2 + ballast.Size.Y / 2 + tieHeight, 0)
		rail.Color = T["Rail Color"]
		rail.Material = Enum.Material[T["Rail Material"]]
		show(rail, T["Enabled"])

		-- Mantém apenas uma mesh por trilho (antes as duas coexistiam)
		local realistic = rail:FindFirstChild("RealisticRail")
		local block = rail:FindFirstChildOfClass("BlockMesh")
		if T["Rail Mesh"] then
			if block then
				block:Destroy()
			end
			if not realistic then
				realistic = Objects.Assets.Meshes.RealisticRail:Clone()
				realistic.Parent = rail
			end
			realistic.Scale = railSize
			realistic.Offset = Vector3.zero
		else
			if realistic then
				realistic:Destroy()
			end
			if not block then
				local mesh = Objects.Assets.Meshes.Rail:Clone()
				mesh.Scale = Vector3.one
				mesh.Offset = Vector3.zero
				mesh.Parent = rail
			end
		end
	end

	local texturePart = model.TieTexturePart
	texturePart.Size = Vector3.new(T["Ballast Width"] / D * 0.6, 0.02, length)
	texturePart.Position = ballast.Position + Vector3.new(0, ballast.Size.Y / 2, 0)
	texturePart:ClearAllChildren()

	local texture = Objects.Assets.Textures[T["Tie Texture"]]:Clone()
	texture.Face = Enum.NormalId.Top
	texture.StudsPerTileU = tiesWidth
	texture.StudsPerTileV = tiesWidth * 0.4
	texture.Transparency = if T["3D Ties"] then 1 else 0
	texture.Parent = texturePart

	for _, tie in model.Ties:GetChildren() do
		tie.Material = Enum.Material[T["Tie Material"]]
		tie.Color = T["Tie Color"]
		tie.Size = Vector3.new(tiesWidth, tieHeight, tieWidth)
		local visible = T["3D Ties"] and T["Enabled"]
		show(tie, visible)
		if visible then
			tie.Position = Vector3.new(tie.Position.X, ballast.Position.Y + ballast.Size.Y / 2 + tie.Size.Y / 2, tie.Position.Z)
		end
	end
end

updaters["Barrier"] = function(viewport: ViewportFrame, T)
	local fence = viewport.Fence
	fence.Color = T["Color"]
	fence.Material = Enum.Material[T["Material"]]
	local oldY = fence.Position.Y
	local height = T["Height"] / D
	fence.Position = Vector3.new(fence.Position.X, oldY - fence.Size.Y / 2 + height / 2, fence.Position.Z)
	fence.Size = Vector3.new(T["Width"] / D, height, fence.Size.Z)
	show(fence, T["Enabled"])
end

local Preview = {}

function Preview.update(category: string, viewport: ViewportFrame, values)
	local updater = updaters[category]
	if updater then
		updater(viewport, values)
	end
end

return Preview
