-- This code expects your existing variable:
-- local predictor = AimPredictor.new({ ... })

local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")

local localPlayer = Players.LocalPlayer
local playerGui = localPlayer:WaitForChild("PlayerGui")

local settings = {
	Enabled = false,
	AimPart = "Head",
}

predictor.AimPart = settings.AimPart

-- Prevent duplicate GUIs if the script is rerun during testing.
local existingGui = playerGui:FindFirstChild("AimAssistPanel")
if existingGui then
	existingGui:Destroy()
end

local function create(className, properties, parent)
	local object = Instance.new(className)

	for property, value in pairs(properties) do
		object[property] = value
	end

	object.Parent = parent
	return object
end

local function addCorner(object, radius)
	create("UICorner", {
		CornerRadius = UDim.new(0, radius),
	}, object)
end

local screenGui = create("ScreenGui", {
	Name = "AimAssistPanel",
	ResetOnSpawn = false,
	DisplayOrder = 20,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
}, playerGui)

local main = create("Frame", {
	Name = "Main",
	Size = UDim2.fromOffset(230, 148),
	Position = UDim2.fromOffset(30, 120),
	BackgroundColor3 = Color3.fromRGB(22, 24, 30),
	BorderSizePixel = 0,
	Active = true,
}, screenGui)

addCorner(main, 8)

create("UIStroke", {
	Color = Color3.fromRGB(65, 70, 85),
	Thickness = 1,
}, main)

local titleBar = create("Frame", {
	Name = "TitleBar",
	Size = UDim2.new(1, 0, 0, 30),
	BackgroundColor3 = Color3.fromRGB(32, 35, 44),
	BorderSizePixel = 0,
	Active = true,
}, main)

addCorner(titleBar, 8)

create("TextLabel", {
	Size = UDim2.new(1, -38, 1, 0),
	Position = UDim2.fromOffset(10, 0),
	BackgroundTransparency = 1,
	Text = "AIM CONTROL",
	TextColor3 = Color3.fromRGB(235, 237, 245),
	TextSize = 13,
	TextXAlignment = Enum.TextXAlignment.Left,
	Font = Enum.Font.GothamMedium,
}, titleBar)

local closeButton = create("TextButton", {
	Name = "Close",
	AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.new(1, -4, 0, 3),
	Size = UDim2.fromOffset(24, 24),
	BackgroundColor3 = Color3.fromRGB(48, 51, 62),
	Text = "X",
	TextColor3 = Color3.fromRGB(235, 235, 240),
	TextSize = 12,
	Font = Enum.Font.GothamBold,
	BorderSizePixel = 0,
	AutoButtonColor = true,
}, titleBar)

addCorner(closeButton, 5)

local toggleButton = create("TextButton", {
	Position = UDim2.fromOffset(10, 40),
	Size = UDim2.fromOffset(210, 28),
	BackgroundColor3 = Color3.fromRGB(48, 51, 62),
	TextColor3 = Color3.fromRGB(240, 240, 245),
	TextSize = 13,
	Font = Enum.Font.GothamMedium,
	BorderSizePixel = 0,
}, main)

addCorner(toggleButton, 5)

local partButton = create("TextButton", {
	Position = UDim2.fromOffset(10, 74),
	Size = UDim2.fromOffset(210, 28),
	BackgroundColor3 = Color3.fromRGB(48, 51, 62),
	TextColor3 = Color3.fromRGB(240, 240, 245),
	TextSize = 13,
	Font = Enum.Font.GothamMedium,
	BorderSizePixel = 0,
}, main)

addCorner(partButton, 5)

local statusLabel = create("TextLabel", {
	Position = UDim2.fromOffset(10, 108),
	Size = UDim2.fromOffset(210, 28),
	BackgroundTransparency = 1,
	TextColor3 = Color3.fromRGB(165, 170, 185),
	TextSize = 12,
	Font = Enum.Font.Gotham,
	TextTruncate = Enum.TextTruncate.AtEnd,
}, main)

local function refreshPanel()
	toggleButton.Text = settings.Enabled
		and "Assist: ON"
		or "Assist: OFF"

	toggleButton.BackgroundColor3 = settings.Enabled
		and Color3.fromRGB(40, 125, 80)
		or Color3.fromRGB(48, 51, 62)

	partButton.Text = "Target: " .. settings.AimPart
	statusLabel.Text = settings.Enabled and "Ready" or "Disabled"
end

toggleButton.Activated:Connect(function()
	settings.Enabled = not settings.Enabled
	refreshPanel()
end)

partButton.Activated:Connect(function()
	settings.AimPart = settings.AimPart == "Head"
		and "Torso"
		or "Head"

	predictor.AimPart = settings.AimPart
	refreshPanel()
end)

-- X only hides the interface; Insert brings it back.
closeButton.Activated:Connect(function()
	main.Visible = false
end)

UserInputService.InputBegan:Connect(function(input, gameProcessed)
	if gameProcessed then
		return
	end

	if input.KeyCode == Enum.KeyCode.Insert then
		main.Visible = not main.Visible
	end
end)

-- Dragging using the upper bar only.
local dragging = false
local dragStart = Vector3.zero
local startingPosition = main.Position

titleBar.InputBegan:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 then
		dragging = true
		dragStart = input.Position
		startingPosition = main.Position
	end
end)

UserInputService.InputChanged:Connect(function(input)
	if not dragging then
		return
	end

	if input.UserInputType ~= Enum.UserInputType.MouseMovement then
		return
	end

	local delta = input.Position - dragStart

	main.Position = UDim2.new(
		startingPosition.X.Scale,
		startingPosition.X.Offset + delta.X,
		startingPosition.Y.Scale,
		startingPosition.Y.Offset + delta.Y
	)
end)

UserInputService.InputEnded:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 then
		dragging = false
	end
end)

-- Call this from your existing aiming update instead of predictor:Solve().
local function solveAim(character, muzzlePosition, shooterVelocity)
	if not settings.Enabled then
		return nil
	end

	predictor.AimPart = settings.AimPart

	local solution = predictor:Solve(
		character,
		muzzlePosition,
		shooterVelocity
	)

	if not solution then
		statusLabel.Text = "No valid target"
		return nil
	end

	if not solution.Reachable then
		statusLabel.Text = "No intercept solution"
	else
		statusLabel.Text = string.format(
			"%s | %.0f ms lead",
			character.Name,
			solution.PredictionTime * 1000
		)
	end

	return solution
end

refreshPanel()
