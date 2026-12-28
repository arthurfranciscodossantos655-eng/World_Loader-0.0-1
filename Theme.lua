-- Tokens de cor (claro/escuro) e atualização automática quando o tema do Studio muda.
local Studio = settings().Studio

local Theme = {}

local palettes = {
	Dark = {
		Background = Color3.fromRGB(18, 19, 22),
		Surface = Color3.fromRGB(18, 19, 22),
		SurfaceAlt = Color3.fromRGB(30, 32, 37),
		Hover = Color3.fromRGB(44, 47, 54),
		Border = Color3.fromRGB(46, 49, 57),
		Text = Color3.fromRGB(242, 243, 245),
		TextMuted = Color3.fromRGB(150, 155, 168),
		Accent = Color3.fromRGB(242, 243, 245),
		AccentHover = Color3.fromRGB(212, 214, 220),
		AccentSoft = Color3.fromRGB(34, 36, 42),
		OnAccent = Color3.fromRGB(18, 19, 22),
		Success = Color3.fromRGB(62, 201, 142),
		Warning = Color3.fromRGB(240, 170, 75),
		Danger = Color3.fromRGB(244, 105, 110),
	},
	Light = {
		Background = Color3.fromRGB(255, 255, 255),
		Surface = Color3.fromRGB(255, 255, 255),
		SurfaceAlt = Color3.fromRGB(244, 245, 247),
		Hover = Color3.fromRGB(232, 233, 238),
		Border = Color3.fromRGB(230, 231, 236),
		Text = Color3.fromRGB(22, 24, 29),
		TextMuted = Color3.fromRGB(107, 112, 128),
		Accent = Color3.fromRGB(22, 24, 29),
		AccentHover = Color3.fromRGB(46, 50, 59),
		AccentSoft = Color3.fromRGB(242, 243, 246),
		OnAccent = Color3.fromRGB(255, 255, 255),
		Success = Color3.fromRGB(18, 133, 90),
		Warning = Color3.fromRGB(176, 105, 10),
		Danger = Color3.fromRGB(200, 45, 55),
	},
}

local bindings: { [Instance]: { [string]: string } } = {}
local listeners = {}

local mode = "light" -- "light" | "dark" | "auto" (segue o Studio)

local function currentName(): string
	if mode == "dark" then
		return "Dark"
	elseif mode == "light" then
		return "Light"
	end
	return if Studio.Theme.Name == "Light" then "Light" else "Dark"
end

function Theme.getMode(): string
	return mode
end

function Theme.isDark(): boolean
	return currentName() == "Dark"
end

function Theme.get(token: string): Color3
	return palettes[currentName()][token]
end

local function apply(instance: Instance, map)
	local palette = palettes[currentName()]
	for property, token in map do
		(instance :: any)[property] = palette[token]
	end
end

-- Liga propriedades de cor a tokens. Chamar de novo apenas troca os tokens informados.
function Theme.bind(instance: Instance, map: { [string]: string })
	local current = bindings[instance]
	if not current then
		current = {}
		bindings[instance] = current
		instance.Destroying:Connect(function()
			bindings[instance] = nil
		end)
	end
	for property, token in map do
		current[property] = token
	end
	apply(instance, current)
end

function Theme.onChanged(callback: () -> ())
	table.insert(listeners, callback)
	return function()
		local index = table.find(listeners, callback)
		if index then
			table.remove(listeners, index)
		end
	end
end

local function refresh()
	for instance, map in bindings do
		apply(instance, map)
	end
	for _, callback in listeners do
		callback()
	end
end

function Theme.setMode(value: string)
	mode = if value == "dark" or value == "auto" then value else "light"
	refresh()
end

function Theme.start(maid)
	maid:Give(Studio.ThemeChanged:Connect(refresh))
	maid:Give(function()
		table.clear(bindings)
		table.clear(listeners)
	end)
end

return Theme
