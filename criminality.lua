local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local localPlayer = Players.LocalPlayer
local playerGui = localPlayer:WaitForChild("PlayerGui")

local settings = {
	Enabled = false,
	Boxes = true,
	HealthBars = true,
	Names = true,

	ShowTeammates = true,
	UseTeamColors = true,
	MaxDistance = 2000, -- Studs; math.huge means unlimited

	ToggleKey = Enum.KeyCode.F4,
}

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

local oldGui = playerGui:FindFirstChild("DeveloperESP")
if oldGui then
	oldGui:Destroy()
end

local screenGui = create("ScreenGui", {
	Name = "DeveloperESP",
	ResetOnSpawn = false,
	IgnoreGuiInset = true,
	DisplayOrder = 50,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
}, playerGui)

-- ESP drawings are kept separate from the settings window.
local worldContainer = create("Frame", {
	Name = "ESPContainer",
	Size = UDim2.fromScale(1, 1),
	BackgroundTransparency = 1,
	Visible = false,
}, screenGui)

----------------------------------------------------------------------
-- Settings window
----------------------------------------------------------------------

local panel = create("Frame", {
	Name = "Settings",
	Size = UDim2.fromOffset(270, 252),
	Position = UDim2.fromOffset(30, 110),
	BackgroundColor3 = Color3.fromRGB(22, 24, 30),
	BorderSizePixel = 0,
	Active = true,
}, screenGui)

addCorner(panel, 8)

create("UIStroke", {
	Color = Color3.fromRGB(65, 70, 85),
	Thickness = 1,
}, panel)

local titleBar = create("Frame", {
	Name = "TitleBar",
	Size = UDim2.new(1, 0, 0, 32),
	BackgroundColor3 = Color3.fromRGB(32, 35, 44),
	BorderSizePixel = 0,
	Active = true,
}, panel)

addCorner(titleBar, 8)

create("TextLabel", {
	Size = UDim2.new(1, -42, 1, 0),
	Position = UDim2.fromOffset(11, 0),
	BackgroundTransparency = 1,
	Text = "ESP CONTROL",
	TextColor3 = Color3.fromRGB(235, 237, 245),
	TextSize = 13,
	Font = Enum.Font.GothamMedium,
	TextXAlignment = Enum.TextXAlignment.Left,
}, titleBar)

local closeButton = create("TextButton", {
	AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.new(1, -4, 0, 4),
	Size = UDim2.fromOffset(24, 24),
	BackgroundColor3 = Color3.fromRGB(48, 51, 62),
	Text = "X",
	TextColor3 = Color3.fromRGB(240, 240, 245),
	TextSize = 12,
	Font = Enum.Font.GothamBold,
	BorderSizePixel = 0,
}, titleBar)

addCorner(closeButton, 5)

local function makeButton(yOffset, height)
	local button = create("TextButton", {
		Position = UDim2.fromOffset(10, yOffset),
		Size = UDim2.fromOffset(250, height),
		BackgroundColor3 = Color3.fromRGB(48, 51, 62),
		TextColor3 = Color3.fromRGB(240, 240, 245),
		TextSize = 13,
		Font = Enum.Font.GothamMedium,
		BorderSizePixel = 0,
	}, panel)

	addCorner(button, 5)
	return button
end

local masterButton = makeButton(42, 30)
local boxesButton = makeButton(80, 28)
local healthButton = makeButton(114, 28)
local namesButton = makeButton(148, 28)
local keybindButton = makeButton(186, 30)

local statusLabel = create("TextLabel", {
	Position = UDim2.fromOffset(10, 224),
	Size = UDim2.fromOffset(250, 20),
	BackgroundTransparency = 1,
	TextColor3 = Color3.fromRGB(165, 170, 185),
	TextSize = 12,
	Font = Enum.Font.Gotham,
	Text = "ESP disabled",
}, panel)

local awaitingKeybind = false

local function styleOption(button, label, enabled)
	button.Text = label .. (enabled and ": ON" or ": OFF")
	button.BackgroundColor3 = enabled
		and Color3.fromRGB(40, 125, 80)
		or Color3.fromRGB(48, 51, 62)
end

local function refreshPanel()
	styleOption(masterButton, "ESP", settings.Enabled)
	styleOption(boxesButton, "Boxes", settings.Boxes)
	styleOption(healthButton, "Health bars", settings.HealthBars)
	styleOption(namesButton, "Names", settings.Names)

	if awaitingKeybind then
		keybindButton.Text = "Press a key... (Esc cancels)"
		statusLabel.Text = "Waiting for a keybind"
	else
		keybindButton.Text = "Toggle key: " .. settings.ToggleKey.Name
		statusLabel.Text = settings.Enabled
			and "ESP enabled"
			or "ESP disabled"
	end
end

masterButton.Activated:Connect(function()
	settings.Enabled = not settings.Enabled
	refreshPanel()
end)

boxesButton.Activated:Connect(function()
	settings.Boxes = not settings.Boxes
	refreshPanel()
end)

healthButton.Activated:Connect(function()
	settings.HealthBars = not settings.HealthBars
	refreshPanel()
end)

namesButton.Activated:Connect(function()
	settings.Names = not settings.Names
	refreshPanel()
end)

keybindButton.Activated:Connect(function()
	awaitingKeybind = true
	refreshPanel()
end)

-- X hides only the panel. It does not disable ESP.
closeButton.Activated:Connect(function()
	panel.Visible = false
end)

UserInputService.InputBegan:Connect(function(input, gameProcessed)
	if awaitingKeybind then
		if input.UserInputType ~= Enum.UserInputType.Keyboard then
			return
		end

		if input.KeyCode == Enum.KeyCode.Escape then
			awaitingKeybind = false
			refreshPanel()
			return
		end

		-- Insert remains reserved for opening/closing the panel.
		if input.KeyCode == Enum.KeyCode.Insert then
			keybindButton.Text = "Insert is reserved"
			return
		end

		if input.KeyCode ~= Enum.KeyCode.Unknown then
			settings.ToggleKey = input.KeyCode
			awaitingKeybind = false
			refreshPanel()
		end

		return
	end

	-- Do not toggle while typing in chat or another text field.
	if gameProcessed then
		return
	end

	if input.KeyCode == Enum.KeyCode.Insert then
		panel.Visible = not panel.Visible
	elseif input.KeyCode == settings.ToggleKey then
		settings.Enabled = not settings.Enabled
		refreshPanel()
	end
end)

----------------------------------------------------------------------
-- Title-bar dragging
----------------------------------------------------------------------

local dragging = false
local dragStart = Vector3.zero
local startingPosition = panel.Position

titleBar.InputBegan:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 then
		dragging = true
		dragStart = input.Position
		startingPosition = panel.Position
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

	panel.Position = UDim2.new(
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

----------------------------------------------------------------------
-- ESP visual construction
----------------------------------------------------------------------

local visuals = {}

local function createVisual(targetPlayer)
	if targetPlayer == localPlayer or visuals[targetPlayer] then
		return
	end

	local holder = create("Frame", {
		Name = targetPlayer.Name,
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		Visible = false,
	}, worldContainer)

	local box = create("Frame", {
		BackgroundTransparency = 1,
		Visible = false,
		ZIndex = 2,
	}, holder)

	local boxStroke = create("UIStroke", {
		Color = Color3.fromRGB(255, 255, 255),
		Thickness = 1.5,
		Transparency = 0,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
	}, box)

	local healthBackground = create("Frame", {
		BackgroundColor3 = Color3.fromRGB(15, 15, 18),
		BorderSizePixel = 0,
		Visible = false,
		ZIndex = 2,
	}, holder)

	create("UIStroke", {
		Color = Color3.fromRGB(0, 0, 0),
		Thickness = 1,
	}, healthBackground)

	local healthFill = create("Frame", {
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.fromScale(0, 1),
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Color3.fromRGB(65, 230, 110),
		BorderSizePixel = 0,
		ZIndex = 3,
	}, healthBackground)

	local nameLabel = create("TextLabel", {
		AnchorPoint = Vector2.new(0.5, 1),
		Size = UDim2.fromOffset(300, 18),
		BackgroundTransparency = 1,
		TextColor3 = Color3.fromRGB(255, 255, 255),
		TextStrokeColor3 = Color3.fromRGB(0, 0, 0),
		TextStrokeTransparency = 0.35,
		TextSize = 14,
		Font = Enum.Font.GothamMedium,
		TextXAlignment = Enum.TextXAlignment.Center,
		Visible = false,
		ZIndex = 3,
	}, holder)

	visuals[targetPlayer] = {
		Holder = holder,
		Box = box,
		BoxStroke = boxStroke,
		HealthBackground = healthBackground,
		HealthFill = healthFill,
		NameLabel = nameLabel,
	}
end

for _, targetPlayer in ipairs(Players:GetPlayers()) do
	createVisual(targetPlayer)
end

Players.PlayerAdded:Connect(createVisual)

Players.PlayerRemoving:Connect(function(targetPlayer)
	local visual = visuals[targetPlayer]

	if visual then
		visual.Holder:Destroy()
		visuals[targetPlayer] = nil
	end
end)

----------------------------------------------------------------------
-- Projection and rendering
----------------------------------------------------------------------

local function getScreenBounds(character, camera)
	local boundingCFrame, boundingSize = character:GetBoundingBox()
	local halfSize = boundingSize * 0.5

	local left = math.huge
	local top = math.huge
	local right = -math.huge
	local bottom = -math.huge

	-- Project all eight corners of the character's bounding box.
	for x = -1, 1, 2 do
		for y = -1, 1, 2 do
			for z = -1, 1, 2 do
				local localPoint = Vector3.new(
					halfSize.X * x,
					halfSize.Y * y,
					halfSize.Z * z
				)

				local worldPoint =
					boundingCFrame:PointToWorldSpace(localPoint)

				local screenPoint =
					camera:WorldToViewportPoint(worldPoint)

				if screenPoint.Z <= 0 then
					return nil
				end

				left = math.min(left, screenPoint.X)
				top = math.min(top, screenPoint.Y)
				right = math.max(right, screenPoint.X)
				bottom = math.max(bottom, screenPoint.Y)
			end
		end
	end

	return left, top, right, bottom
end

local function isTeammate(targetPlayer)
	return targetPlayer.Team ~= nil
		and targetPlayer.Team == localPlayer.Team
end

local function hideVisual(visual)
	visual.Holder.Visible = false
end

local function updateESP()
	worldContainer.Visible = settings.Enabled

	if not settings.Enabled then
		return
	end

	local camera = workspace.CurrentCamera
	if not camera then
		for _, visual in pairs(visuals) do
			hideVisual(visual)
		end
		return
	end

	for targetPlayer, visual in pairs(visuals) do
		local character = targetPlayer.Character
		local humanoid = character
			and character:FindFirstChildOfClass("Humanoid")
		local rootPart = character
			and character:FindFirstChild("HumanoidRootPart")

		if not character
			or not humanoid
			or not rootPart
			or humanoid.Health <= 0
			or (
				not settings.ShowTeammates
				and isTeammate(targetPlayer)
			)
		then
			hideVisual(visual)
			continue
		end

		local distance = (
			rootPart.Position - camera.CFrame.Position
		).Magnitude

		if distance > settings.MaxDistance then
			hideVisual(visual)
			continue
		end

		local rootScreenPoint, onScreen =
			camera:WorldToViewportPoint(rootPart.Position)

		if not onScreen or rootScreenPoint.Z <= 0 then
			hideVisual(visual)
			continue
		end

		local left, top, right, bottom =
			getScreenBounds(character, camera)

		if not left then
			hideVisual(visual)
			continue
		end

		local width = right - left
		local height = bottom - top

		if width < 2 or height < 2 then
			hideVisual(visual)
			continue
		end

		visual.Holder.Visible = true

		-- Rectangular box
		visual.Box.Visible = settings.Boxes
		visual.Box.Position = UDim2.fromOffset(left, top)
		visual.Box.Size = UDim2.fromOffset(width, height)

		visual.BoxStroke.Color = settings.UseTeamColors
			and targetPlayer.TeamColor.Color
			or Color3.fromRGB(255, 255, 255)

		-- Name and distance above the box
		visual.NameLabel.Visible = settings.Names
		visual.NameLabel.Position = UDim2.fromOffset(
			(left + right) * 0.5,
			top - 3
		)

		visual.NameLabel.Text = string.format(
			"%s  [%d]",
			targetPlayer.DisplayName,
			math.floor(distance + 0.5)
		)

		-- Vertical health bar on the left side
		visual.HealthBackground.Visible = settings.HealthBars
		visual.HealthBackground.Position =
			UDim2.fromOffset(left - 8, top)
		visual.HealthBackground.Size =
			UDim2.fromOffset(5, height)

		local maximumHealth = math.max(humanoid.MaxHealth, 1)
		local healthRatio = math.clamp(
			humanoid.Health / maximumHealth,
			0,
			1
		)

		visual.HealthFill.Size =
			UDim2.new(1, 0, healthRatio, 0)

		visual.HealthFill.BackgroundColor3 =
			Color3.fromRGB(235, 65, 65):Lerp(
				Color3.fromRGB(65, 230, 110),
				healthRatio
			)
	end
end

RunService.RenderStepped:Connect(updateESP)
refreshPanel()
