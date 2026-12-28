-- Notificações temporárias no canto inferior da janela.
local Theme = require(script.Parent.Theme)

local Toast = {}

local container: Frame
local widget: DockWidgetPluginGui
local timers: { [Instance]: thread } = {}
local order = 0

local COLORS = { success = "Success", error = "Danger", warning = "Warning", info = "Accent" }
local MAX_VISIBLE = 3

local function dismiss(toast: Instance)
	local timer = timers[toast]
	timers[toast] = nil
	if timer and timer ~= coroutine.running() and coroutine.status(timer) == "suspended" then
		task.cancel(timer)
	end
	toast:Destroy()
end

function Toast.init(root: GuiObject, dockWidget: DockWidgetPluginGui, maid)
	widget = dockWidget
	container = Instance.new("Frame")
	container.Name = "Toasts"
	container.BackgroundTransparency = 1
	container.AnchorPoint = Vector2.new(0.5, 1)
	container.Position = UDim2.new(0.5, 0, 1, -122)
	container.Size = UDim2.new(1, -24, 0, 0)
	container.AutomaticSize = Enum.AutomaticSize.Y
	container.ZIndex = 80
	container.Parent = root

	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, 6)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = container

	maid:Give(function()
		for toast in table.clone(timers) do
			dismiss(toast)
		end
	end)
end

-- kind: "success" | "error" | "warning" | "info". action = { text, run } (ex.: Desfazer)
function Toast.show(message: string, kind: string?, action: { text: string, run: () -> () }?)
	widget.Enabled = true
	order += 1

	local visible = {}
	for toast in timers do
		table.insert(visible, toast)
	end
	table.sort(visible, function(a: any, b: any)
		return a.LayoutOrder < b.LayoutOrder
	end)
	for i = 1, #visible - MAX_VISIBLE + 1 do
		dismiss(visible[i])
	end

	local toast = Instance.new("TextButton")
	toast.Text = ""
	toast.AutoButtonColor = false
	toast.BorderSizePixel = 0
	toast.Size = UDim2.new(1, 0, 0, 0)
	toast.AutomaticSize = Enum.AutomaticSize.Y
	toast.LayoutOrder = order
	Theme.bind(toast, { BackgroundColor3 = "SurfaceAlt" })

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 8)
	corner.Parent = toast

	local stroke = Instance.new("UIStroke")
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Thickness = 1.5
	stroke.Parent = toast
	Theme.bind(stroke, { Color = COLORS[kind or "info"] })

	local padding = Instance.new("UIPadding")
	padding.PaddingTop = UDim.new(0, 10)
	padding.PaddingBottom = UDim.new(0, 10)
	padding.PaddingLeft = UDim.new(0, 12)
	padding.PaddingRight = UDim.new(0, 12)
	padding.Parent = toast

	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.BuilderSansMedium
	label.TextSize = 14
	label.TextWrapped = true
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.Text = message
	label.Size = UDim2.new(1, if action then -92 else 0, 0, 0)
	label.AutomaticSize = Enum.AutomaticSize.Y
	label.Parent = toast
	Theme.bind(label, { TextColor3 = "Text" })

	if action then
		local button = Instance.new("TextButton")
		button.BackgroundTransparency = 1
		button.Font = Enum.Font.BuilderSansBold
		button.TextSize = 14
		button.Text = action.text
		button.AnchorPoint = Vector2.new(1, 0.5)
		button.Position = UDim2.fromScale(1, 0.5)
		button.Size = UDim2.fromOffset(84, 22)
		button.Parent = toast
		Theme.bind(button, { TextColor3 = "Accent" })
		button.MouseButton1Click:Connect(function()
			dismiss(toast)
			action.run()
		end)
	end

	toast.MouseButton1Click:Connect(function()
		dismiss(toast)
	end)
	toast.Parent = container
	timers[toast] = task.delay(if action then 7 else 4, dismiss, toast)
end

return Toast
