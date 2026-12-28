-- Ferramentas sobre o que já existe no mapa: área base, foco da câmera, seleção e limpeza.
local Selection = game:GetService("Selection")

local History = require(script.Parent.History)
local t = require(script.Parent.I18n).t

local WorldManager = {}

local LABELS = {
	Buildings = "Prédios",
	Highways = "Ruas",
	Railway = "Ferrovias",
	Barriers = "Cercas",
	Landuse = "Uso do solo",
	Natural = "Natureza",
	Leisure = "Lazer",
	ManMade = "Estruturas",
	Invalid = "Outros",
	Ground = "Terreno",
}

function WorldManager.label(name: string): string
	return if LABELS[name] then t(LABELS[name]) else name
end

-- Cria uma Part base, já selecionada, no ponto para onde a câmera olha.
function WorldManager.createArea(size: number): BasePart
	local focus = workspace.CurrentCamera.Focus.Position
	local part = Instance.new("Part")
	part.Name = "AreaWorldLoader"
	part.Anchored = true
	part.Size = Vector3.new(size, 1, size)
	part.Position = Vector3.new(math.round(focus.X), -0.5, math.round(focus.Z))
	part.Transparency = 0.6
	part.Color = Color3.fromRGB(88, 126, 255)
	part.Material = Enum.Material.SmoothPlastic

	History.record(t("Criar área"), function()
		part.Parent = workspace
	end)
	Selection:Set({ part })
	return part
end

-- Categorias geradas que têm algum objeto.
function WorldManager.categories(): { { folder: Instance, name: string, count: number } }
	local result = {}
	local world = workspace:FindFirstChild("World")
	if world then
		for _, folder in world:GetChildren() do
			local count = #folder:GetChildren()
			if folder:IsA("Folder") and count > 0 then
				table.insert(result, { folder = folder, name = folder.Name, count = count })
			end
		end
		table.sort(result, function(a, b)
			return a.count > b.count
		end)
	end
	return result
end

-- Move a câmera para enquadrar tudo que está dentro do objeto.
function WorldManager.focus(target: Instance): boolean
	local low, high
	local objects = target:GetDescendants()
	table.insert(objects, target)
	for _, object in objects do
		if object:IsA("BasePart") then
			local p, half = object.Position, object.Size.Magnitude / 2
			local a = p - Vector3.new(half, half, half)
			local b = p + Vector3.new(half, half, half)
			low = if low then Vector3.new(math.min(low.X, a.X), math.min(low.Y, a.Y), math.min(low.Z, a.Z)) else a
			high = if high then Vector3.new(math.max(high.X, b.X), math.max(high.Y, b.Y), math.max(high.Z, b.Z)) else b
		end
	end
	if not low then
		return false
	end
	local center = (low + high) / 2
	local distance = math.max((high - low).Magnitude * 0.6, 30)
	local camera = workspace.CurrentCamera
	camera.CFrame = CFrame.lookAt(center + Vector3.new(0, distance * 0.8, distance * 0.6), center)
	camera.Focus = CFrame.new(center)
	return true
end

function WorldManager.select(folder: Instance)
	Selection:Set(folder:GetChildren())
end

-- Parent = nil (em vez de Destroy) permite desfazer com Ctrl+Z.
function WorldManager.remove(target: Instance): boolean
	return History.record(t("Apagar %s", target.Name), function()
		target.Parent = nil
	end)
end

return WorldManager
