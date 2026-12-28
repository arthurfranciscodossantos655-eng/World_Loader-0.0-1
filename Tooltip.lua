-- Dicas exibidas ao passar o mouse sobre um controle.
local Theme = require(script.Parent.Theme)

local Tooltip = {}

local root: GuiObject?
local bubble: TextLabel?
local timer: thread? = nil
local owner: GuiObject? = nil

local DELAY = 0.45

local function hide()
	if timer then
		if coroutine.status(timer) == "suspended" then
			task.cancel(timer)
		end
		timer = nil
	end
	owner = nil
	if bubble then
		bubble.Visible = false
	end
end

function Tooltip.init(rootFrame: GuiObject, maid)
	root = rootFrame

	local label = Instance.new("TextLabel")
	label.Name = "Tooltip"
	label.Visible = false
	label.Font = Enum.Font.BuilderSans
	label.TextSize = 13
	label.TextWrapped = true
	label.BorderSizePixel = 0
	label.AutomaticSize = Enum.AutomaticSize.Y
	label.ZIndex = 90
	label.Parent = rootFrame
	Theme.bind(label, { BackgroundColor3 = "Text", TextColor3 = "Background" })

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 6)
	corner.Parent = label

	local padding = Instance.new("UIPadding")
	padding.PaddingTop = UDim.new(0, 6)
	padding.PaddingBottom = UDim.new(0, 6)
	padding.PaddingLeft = UDim.new(0, 8)
	padding.PaddingRight = UDim.new(0, 8)
	padding.Parent = label

	bubble = label
	maid:Give(function()
		hide()
		bubble = nil
		root = nil
	end)
end

local function show(target: GuiObject, text: string)
	if not root or not bubble or not target.Parent then
		return
	end
	local width = math.min(240, root.AbsoluteSize.X - 16)
	local position = target.AbsolutePosition - root.AbsolutePosition
	local size = target.AbsoluteSize
	local x = math.clamp(position.X + size.X / 2 - width / 2, 8, math.max(8, root.AbsoluteSize.X - width - 8))
	local above = position.Y + size.Y + 60 > root.AbsoluteSize.Y

	bubble.Text = text
	bubble.Size = UDim2.fromOffset(width, 0)
	bubble.AnchorPoint = Vector2.new(0, if above then 1 else 0)
	bubble.Position = UDim2.fromOffset(x, if above then position.Y - 4 else position.Y + size.Y + 4)
	bubble.Visible = true
end

function Tooltip.attach(target: GuiButton, text: string)
	target.MouseEnter:Connect(function()
		hide()
		owner = target
		timer = task.delay(DELAY, function()
			timer = nil
			show(target, text)
		end)
	end)
	target.MouseLeave:Connect(function()
		if owner == target then
			hide()
		end
	end)
	target.MouseButton1Down:Connect(hide)
	target.Destroying:Connect(function()
		if owner == target then
			hide()
		end
	end)
end

return Tooltip
