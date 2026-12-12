-- Aim + ESP control panel (rebuilt, ESP fixed)
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local waited = 0
while not Players.LocalPlayer and waited < 20 do
	task.wait(0.25)
	waited += 0.25
end

local localPlayer = Players.LocalPlayer
assert(localPlayer, "No LocalPlayer - join a server first")

local playerGui = localPlayer:WaitForChild("PlayerGui", 15)
assert(playerGui, "No PlayerGui")

local moveMouse = mousemoverel
	or (syn and syn.mouse_move)
	or (fluxus and fluxus.mousemoverel)

local EXCLUDE = Enum.RaycastFilterType.Exclude
	or Enum.RaycastFilterType.Blacklist

local genv = (getgenv and getgenv()) or _G

if genv.AssistControlCenter then
	pcall(function()
		genv.AssistControlCenter.conn:Disconnect()
		genv.AssistControlCenter.gui:Destroy()
	end)
	genv.AssistControlCenter = nil
end

pcall(function()
	RunService:UnbindFromRenderStep("AssistControlCenter_Update")
end)

local settings = {
	AimEnabled = false,
	AimToggleKey = Enum.KeyCode.LeftAlt,
	AimPart = "Head",
	AimMode = "Projectile",
	Prediction = true,
	VisibilityCheck = true,
	AimIgnoreTeammates = true,
	ShowFOV = true,
	AimFOV = 180,
	AimMaxDistance = 900,
	AimResponsiveness = 12,
	ProjectileSpeed = 700,

	ESPEnabled = false,
	ESPToggleKey = Enum.KeyCode.F2,
	ESPBoxes = true,
	ESPHealthBars = true,
	ESPNames = true,
	ESPHideTeammates = false,
	ESPTeamColors = true,
	ESPMaxDistance = 2000,
}

local THEME = {
	Background = Color3.fromRGB(14, 16, 22),
	Titlebar = Color3.fromRGB(19, 22, 30),
	Sidebar = Color3.fromRGB(17, 19, 26),
	Card = Color3.fromRGB(25, 28, 38),
	Hover = Color3.fromRGB(36, 40, 53),
	Accent = Color3.fromRGB(99, 102, 241),
	Text = Color3.fromRGB(237, 239, 247),
	Muted = Color3.fromRGB(145, 151, 170),
	Border = Color3.fromRGB(48, 53, 69),
}

local function create(className, properties, parent)
	local object = Instance.new(className)

	for property, value in pairs(properties or {}) do
		object[property] = value
	end

	object.Parent = parent
	return object
end

local function addCorner(object, radius)
	create("UICorner", { CornerRadius = UDim.new(0, radius) }, object)
end

local function addStroke(object, color)
	create("UIStroke", { Color = color or THEME.Border, Thickness = 1 }, object)
end

----------------------------------------------------------------------
-- Root GUI
----------------------------------------------------------------------

local screenGui = create("ScreenGui", {
	Name = "AssistControlCenter",
	ResetOnSpawn = false,
	IgnoreGuiInset = true,
	DisplayOrder = 999999,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
})

if not pcall(function()
	screenGui.Parent = game:GetService("CoreGui")
end) then
	screenGui.Parent = playerGui
end

local espContainer = create("Frame", {
	Name = "ESPContainer",
	Size = UDim2.fromScale(1, 1),
	BackgroundTransparency = 1,
	Visible = false,
	ZIndex = 1,
}, screenGui)

local fovCircle = create("Frame", {
	Name = "FOV",
	AnchorPoint = Vector2.new(0.5, 0.5),
	BackgroundTransparency = 1,
	Visible = false,
	ZIndex = 5,
}, screenGui)

create("UICorner", { CornerRadius = UDim.new(1, 0) }, fovCircle)
create("UIStroke", { Color = THEME.Accent, Thickness = 1, Transparency = 0.35 }, fovCircle)

local main = create("Frame", {
	Name = "Main",
	Size = UDim2.fromOffset(540, 380),
	Position = UDim2.new(0.5, -270, 0.5, -190),
	BackgroundColor3 = THEME.Background,
	BorderSizePixel = 0,
	Active = true,
	ZIndex = 10,
}, screenGui)

addCorner(main, 10)
addStroke(main)

create("Frame", {
	Position = UDim2.fromOffset(10, 0),
	Size = UDim2.new(1, -20, 0, 2),
	BackgroundColor3 = THEME.Accent,
	BorderSizePixel = 0,
}, main)

local titleBar = create("Frame", {
	Size = UDim2.new(1, 0, 0, 46),
	BackgroundColor3 = THEME.Titlebar,
	BorderSizePixel = 0,
	Active = true,
}, main)

addCorner(titleBar, 10)

create("Frame", {
	Position = UDim2.fromOffset(14, 15),
	Size = UDim2.fromOffset(14, 14),
	BackgroundColor3 = THEME.Accent,
	BorderSizePixel = 0,
}, titleBar)

create("TextLabel", {
	Position = UDim2.fromOffset(39, 7),
	Size = UDim2.fromOffset(250, 18),
	BackgroundTransparency = 1,
	Text = "CONTROL CENTER",
	TextColor3 = THEME.Text,
	TextSize = 13,
	Font = Enum.Font.GothamBold,
	TextXAlignment = Enum.TextXAlignment.Left,
}, titleBar)

local activityLabel = create("TextLabel", {
	Position = UDim2.fromOffset(39, 25),
	Size = UDim2.fromOffset(300, 13),
	BackgroundTransparency = 1,
	Text = "READY",
	TextColor3 = THEME.Muted,
	TextSize = 10,
	Font = Enum.Font.Gotham,
	TextXAlignment = Enum.TextXAlignment.Left,
}, titleBar)

local closeButton = create("TextButton", {
	AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.new(1, -10, 0, 10),
	Size = UDim2.fromOffset(26, 26),
	BackgroundColor3 = THEME.Card,
	Text = "×",
	TextColor3 = THEME.Text,
	TextSize = 20,
	Font = Enum.Font.GothamMedium,
	BorderSizePixel = 0,
}, titleBar)

addCorner(closeButton, 6)

closeButton.Activated:Connect(function()
	main.Visible = false
end)

create("Frame", {
	Position = UDim2.fromOffset(0, 46),
	Size = UDim2.new(0, 116, 1, -46),
	BackgroundColor3 = THEME.Sidebar,
	BorderSizePixel = 0,
}, main)

local aimTab = create("TextButton", {
	Position = UDim2.fromOffset(10, 59),
	Size = UDim2.fromOffset(96, 35),
	BackgroundColor3 = THEME.Accent,
	Text = "AIM",
	TextColor3 = THEME.Text,
	TextSize = 12,
	Font = Enum.Font.GothamBold,
	BorderSizePixel = 0,
}, main)

local espTab = create("TextButton", {
	Position = UDim2.fromOffset(10, 101),
	Size = UDim2.fromOffset(96, 35),
	BackgroundColor3 = THEME.Card,
	Text = "ESP",
	TextColor3 = THEME.Muted,
	TextSize = 12,
	Font = Enum.Font.GothamBold,
	BorderSizePixel = 0,
}, main)

addCorner(aimTab, 6)
addCorner(espTab, 6)

create("TextLabel", {
	AnchorPoint = Vector2.new(0, 1),
	Position = UDim2.new(0, 12, 1, -12),
	Size = UDim2.fromOffset(96, 34),
	BackgroundTransparency = 1,
	Text = "INSERT\nHIDE MENU",
	TextColor3 = THEME.Muted,
	TextSize = 10,
	Font = Enum.Font.Gotham,
}, main)

local errorBar = create("TextLabel", {
	AnchorPoint = Vector2.new(0, 1),
	Position = UDim2.new(0, 10, 1, -4),
	Size = UDim2.new(1, -20, 0, 34),
	BackgroundTransparency = 1,
	Text = "",
	TextColor3 = Color3.fromRGB(255, 118, 118),
	TextSize = 10,
	Font = Enum.Font.Code,
	TextWrapped = true,
	TextXAlignment = Enum.TextXAlignment.Left,
	Visible = false,
	ZIndex = 30,
}, main)

local function showError(err)
	main.Visible = true
	errorBar.Visible = true
	errorBar.Text = "ERR: " .. tostring(err)
	activityLabel.Text = "ERROR"
	warn("[AssistControlCenter] " .. tostring(err))
end

local refreshers = {}
local bindingKey = nil
local activeSlider = nil

local function refresh()
	for _, callback in ipairs(refreshers) do
		callback()
	end
end

local function setSetting(key, value)
	if settings[key] ~= value then
		settings[key] = value
	end

	refresh()
end

local function makePage()
	local page = create("ScrollingFrame", {
		Position = UDim2.fromOffset(128, 56),
		Size = UDim2.new(1, -138, 1, -76),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollBarThickness = 3,
		ScrollBarImageColor3 = THEME.Accent,
		Visible = false,
	}, main)

	create("UIListLayout", {
		Padding = UDim.new(0, 7),
		SortOrder = Enum.SortOrder.LayoutOrder,
	}, page)

	create("UIPadding", {
		PaddingRight = UDim.new(0, 7),
		PaddingBottom = UDim.new(0, 7),
	}, page)

	return page
end

local aimPage = makePage()
local espPage = makePage()

local function selectPage(selected)
	aimPage.Visible = selected == "Aim"
	espPage.Visible = selected == "ESP"

	aimTab.BackgroundColor3 = selected == "Aim" and THEME.Accent or THEME.Card
	aimTab.TextColor3 = selected == "Aim" and THEME.Text or THEME.Muted
	espTab.BackgroundColor3 = selected == "ESP" and THEME.Accent or THEME.Card
	espTab.TextColor3 = selected == "ESP" and THEME.Text or THEME.Muted
end

aimTab.Activated:Connect(function()
	selectPage("Aim")
end)

espTab.Activated:Connect(function()
	selectPage("ESP")
end)

local function makeRow(parent, height)
	local row = create("Frame", {
		Size = UDim2.new(1, 0, 0, height or 36),
		BackgroundColor3 = THEME.Card,
		BorderSizePixel = 0,
	}, parent)

	addCorner(row, 6)
	return row
end

local function makeLabel(row, text)
	create("TextLabel", {
		Position = UDim2.fromOffset(11, 0),
		Size = UDim2.new(1, -112, 1, 0),
		BackgroundTransparency = 1,
		Text = text,
		TextColor3 = THEME.Text,
		TextSize = 12,
		Font = Enum.Font.GothamMedium,
		TextXAlignment = Enum.TextXAlignment.Left,
	}, row)
end

local function makeToggle(parent, text, key)
	local row = makeRow(parent, 36)
	makeLabel(row, text)

	local button = create("TextButton", {
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -10, 0.5, 0),
		Size = UDim2.fromOffset(50, 23),
		BackgroundColor3 = THEME.Hover,
		Text = "",
		BorderSizePixel = 0,
	}, row)

	addCorner(button, 12)

	local knob = create("Frame", {
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 3, 0.5, 0),
		Size = UDim2.fromOffset(17, 17),
		BackgroundColor3 = THEME.Text,
		BorderSizePixel = 0,
	}, button)

	addCorner(knob, 9)

	button.Activated:Connect(function()
		setSetting(key, not settings[key])
	end)

	table.insert(refreshers, function()
		local enabled = settings[key]

		button.BackgroundColor3 = enabled and THEME.Accent or THEME.Hover

		TweenService:Create(knob, TweenInfo.new(0.12), {
			Position = enabled and UDim2.new(1, -20, 0.5, 0) or UDim2.new(0, 3, 0.5, 0),
		}):Play()
	end)
end

local function makeKeybind(parent, text, key)
	local row = makeRow(parent, 36)
	makeLabel(row, text)

	local button = create("TextButton", {
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -10, 0.5, 0),
		Size = UDim2.fromOffset(82, 24),
		BackgroundColor3 = THEME.Hover,
		TextColor3 = THEME.Text,
		TextSize = 11,
		Font = Enum.Font.GothamBold,
		BorderSizePixel = 0,
	}, row)

	addCorner(button, 5)

	button.Activated:Connect(function()
		bindingKey = key
		refresh()
	end)

	table.insert(refreshers, function()
		button.Text = bindingKey == key and "PRESS KEY" or settings[key].Name
	end)
end

local function makeChoice(parent, text, key, choices)
	local row = makeRow(parent, 36)
	makeLabel(row, text)

	local button = create("TextButton", {
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -10, 0.5, 0),
		Size = UDim2.fromOffset(82, 24),
		BackgroundColor3 = THEME.Hover,
		TextColor3 = THEME.Text,
		TextSize = 11,
		Font = Enum.Font.GothamBold,
		BorderSizePixel = 0,
	}, row)

	addCorner(button, 5)

	button.Activated:Connect(function()
		local index = table.find(choices, settings[key]) or 1
		setSetting(key, choices[index % #choices + 1])
	end)

	table.insert(refreshers, function()
		button.Text = settings[key]
	end)
end

local function makeSlider(parent, text, key, minimum, maximum, step, suffix)
	local row = makeRow(parent, 51)

	create("TextLabel", {
		Position = UDim2.fromOffset(11, 5),
		Size = UDim2.new(1, -90, 0, 18),
		BackgroundTransparency = 1,
		Text = text,
		TextColor3 = THEME.Text,
		TextSize = 12,
		Font = Enum.Font.GothamMedium,
		TextXAlignment = Enum.TextXAlignment.Left,
	}, row)

	local valueLabel = create("TextLabel", {
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -11, 0, 5),
		Size = UDim2.fromOffset(85, 18),
		BackgroundTransparency = 1,
		TextColor3 = THEME.Muted,
		TextSize = 11,
		Font = Enum.Font.GothamBold,
		TextXAlignment = Enum.TextXAlignment.Right,
	}, row)

	local bar = create("TextButton", {
		Position = UDim2.fromOffset(11, 32),
		Size = UDim2.new(1, -22, 0, 7),
		BackgroundColor3 = THEME.Hover,
		Text = "",
		BorderSizePixel = 0,
		AutoButtonColor = false,
	}, row)

	addCorner(bar, 4)

	local fill = create("Frame", {
		Size = UDim2.fromScale(0, 1),
		BackgroundColor3 = THEME.Accent,
		BorderSizePixel = 0,
	}, bar)

	addCorner(fill, 4)

	local function updateFromX(x)
		if bar.AbsoluteSize.X <= 0 then
			return
		end

		local alpha = math.clamp((x - bar.AbsolutePosition.X) / bar.AbsoluteSize.X, 0, 1)
		local raw = minimum + (maximum - minimum) * alpha
		local value = minimum + math.floor((raw - minimum) / step + 0.5) * step

		setSetting(key, math.clamp(value, minimum, maximum))
	end

	bar.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 then
			activeSlider = updateFromX
			updateFromX(input.Position.X)
		end
	end)

	table.insert(refreshers, function()
		local value = settings[key]
		fill.Size = UDim2.fromScale((value - minimum) / (maximum - minimum), 1)
		valueLabel.Text = tostring(value) .. (suffix or "")
	end)
end

makeToggle(aimPage, "Enable aim assist", "AimEnabled")
makeKeybind(aimPage, "Aim toggle key", "AimToggleKey")
makeChoice(aimPage, "Target part", "AimPart", {"Head", "Torso"})
makeChoice(aimPage, "Weapon mode", "AimMode", {"Projectile", "Hitscan"})
makeToggle(aimPage, "Movement prediction", "Prediction")
makeToggle(aimPage, "Visibility check", "VisibilityCheck")
makeToggle(aimPage, "Ignore teammates", "AimIgnoreTeammates")
makeToggle(aimPage, "Show FOV circle", "ShowFOV")
makeSlider(aimPage, "Target FOV", "AimFOV", 20, 600, 5, " px")
makeSlider(aimPage, "Maximum distance", "AimMaxDistance", 100, 2000, 50, " st")
makeSlider(aimPage, "Responsiveness", "AimResponsiveness", 1, 30, 1)
makeSlider(aimPage, "Projectile speed", "ProjectileSpeed", 50, 2000, 25)

makeToggle(espPage, "Enable ESP", "ESPEnabled")
makeKeybind(espPage, "ESP toggle key", "ESPToggleKey")
makeToggle(espPage, "Boxes", "ESPBoxes")
makeToggle(espPage, "Health bars", "ESPHealthBars")
makeToggle(espPage, "Names and distance", "ESPNames")
makeToggle(espPage, "Hide teammates", "ESPHideTeammates")
makeToggle(espPage, "Use team colors", "ESPTeamColors")
makeSlider(espPage, "Render distance", "ESPMaxDistance", 100, 5000, 100, " st")

selectPage("Aim")
refresh()

----------------------------------------------------------------------
-- Input
----------------------------------------------------------------------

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
	if input.UserInputType ~= Enum.UserInputType.MouseMovement then
		return
	end

	if activeSlider then
		activeSlider(input.Position.X)
	end

	if dragging then
		local delta = input.Position - dragStart
		main.Position = UDim2.new(
			startingPosition.X.Scale, startingPosition.X.Offset + delta.X,
			startingPosition.Y.Scale, startingPosition.Y.Offset + delta.Y
		)
	end
end)

UserInputService.InputEnded:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 then
		dragging = false
		activeSlider = nil
	end
end)

UserInputService.InputBegan:Connect(function(input, gameProcessed)
	if bindingKey then
		if input.UserInputType ~= Enum.UserInputType.Keyboard then
			return
		end

		local selectedBinding = bindingKey
		bindingKey = nil

		if input.KeyCode ~= Enum.KeyCode.Escape
			and input.KeyCode ~= Enum.KeyCode.Insert
			and input.KeyCode ~= Enum.KeyCode.Unknown
		then
			settings[selectedBinding] = input.KeyCode
		end

		refresh()
		return
	end

	-- Deliberately ignore gameProcessed: Criminality sinks its own input.
	if UserInputService:GetFocusedTextBox() then
		return
	end

	if input.KeyCode == Enum.KeyCode.Insert then
		main.Visible = not main.Visible
	elseif input.KeyCode == settings.AimToggleKey then
		setSetting("AimEnabled", not settings.AimEnabled)
	elseif input.KeyCode == settings.ESPToggleKey then
		setSetting("ESPEnabled", not settings.ESPEnabled)
	end
end)

----------------------------------------------------------------------
-- Logic
----------------------------------------------------------------------

local bootOk, bootErr = pcall(function()
	local visuals = {}

	local function isTeammate(targetPlayer)
		return localPlayer.Team ~= nil and targetPlayer.Team == localPlayer.Team
	end

	-- Built lazily so load order, respawns and streaming can't leave holes.
	local function ensureVisual(targetPlayer)
		local visual = visuals[targetPlayer]

		if visual and visual.Holder.Parent then
			return visual
		end

		local holder = create("Frame", {
			Name = targetPlayer.Name,
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 1,
			Visible = false,
		}, espContainer)

		local box = create("Frame", {
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			Visible = false,
			ZIndex = 2,
		}, holder)

		local boxStroke = create("UIStroke", {
			Color = Color3.fromRGB(255, 255, 255),
			Thickness = 1.5,
			ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		}, box)

		local healthBackground = create("Frame", {
			BackgroundColor3 = Color3.fromRGB(15, 15, 18),
			BorderSizePixel = 0,
			Visible = false,
			ZIndex = 2,
		}, holder)

		addStroke(healthBackground, Color3.fromRGB(0, 0, 0))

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
			Visible = false,
			ZIndex = 3,
		}, holder)

		visual = {
			Holder = holder,
			Box = box,
			BoxStroke = boxStroke,
			HealthBackground = healthBackground,
			HealthFill = healthFill,
			NameLabel = nameLabel,
		}

		visuals[targetPlayer] = visual
		return visual
	end

	Players.PlayerRemoving:Connect(function(player)
		local visual = visuals[player]
		if visual then
			visual.Holder:Destroy()
			visuals[player] = nil
		end
	end)

	local function getScreenBounds(character, camera)
		local boundingCFrame, boundingSize = character:GetBoundingBox()
		local halfSize = boundingSize * 0.5

		local left, top = math.huge, math.huge
		local right, bottom = -math.huge, -math.huge

		for x = -1, 1, 2 do
			for y = -1, 1, 2 do
				for z = -1, 1, 2 do
					local point = boundingCFrame:PointToWorldSpace(
						Vector3.new(halfSize.X * x, halfSize.Y * y, halfSize.Z * z)
					)

					local screenPoint = camera:WorldToViewportPoint(point)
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

	local function updateESP()
		espContainer.Visible = settings.ESPEnabled

		if not settings.ESPEnabled then
			return
		end

		local camera = Workspace.CurrentCamera
		if not camera then
			return
		end

		local shown = 0

		for _, targetPlayer in ipairs(Players:GetPlayers()) do
			if targetPlayer == localPlayer then
				continue
			end

			local visual = ensureVisual(targetPlayer)
			local character = targetPlayer.Character
			local humanoid = character and character:FindFirstChildOfClass("Humanoid")
			local root = character and character:FindFirstChild("HumanoidRootPart")

			if not character or not humanoid or not root or humanoid.Health <= 0
				or (settings.ESPHideTeammates and isTeammate(targetPlayer))
			then
				visual.Holder.Visible = false
				continue
			end

			local distance = (root.Position - camera.CFrame.Position).Magnitude
			if distance > settings.ESPMaxDistance then
				visual.Holder.Visible = false
				continue
			end

			local rootScreen, onScreen = camera:WorldToViewportPoint(root.Position)
			if not onScreen or rootScreen.Z <= 0 then
				visual.Holder.Visible = false
				continue
			end

			local left, top, right, bottom = getScreenBounds(character, camera)
			if not left then
				visual.Holder.Visible = false
				continue
			end

			local width, height = right - left, bottom - top
			if width < 2 or height < 2 then
				visual.Holder.Visible = false
				continue
			end

			shown += 1
			visual.Holder.Visible = true

			visual.Box.Visible = settings.ESPBoxes
			visual.Box.Position = UDim2.fromOffset(left, top)
			visual.Box.Size = UDim2.fromOffset(width, height)
			visual.BoxStroke.Color = settings.ESPTeamColors
				and targetPlayer.TeamColor.Color
				or Color3.fromRGB(255, 255, 255)

			visual.NameLabel.Visible = settings.ESPNames
			visual.NameLabel.Position = UDim2.fromOffset((left + right) * 0.5, top - 3)
			visual.NameLabel.Text = string.format(
				"%s  [%d]",
				targetPlayer.DisplayName,
				math.floor(distance + 0.5)
			)

			visual.HealthBackground.Visible = settings.ESPHealthBars
			visual.HealthBackground.Position = UDim2.fromOffset(left - 8, top)
			visual.HealthBackground.Size = UDim2.fromOffset(5, height)

			local healthRatio = math.clamp(
				humanoid.Health / math.max(humanoid.MaxHealth, 1),
				0,
				1
			)

			visual.HealthFill.Size = UDim2.new(1, 0, healthRatio, 0)
			visual.HealthFill.BackgroundColor3 = Color3.fromRGB(235, 65, 65):Lerp(
				Color3.fromRGB(65, 230, 110),
				healthRatio
			)
		end

		if not settings.AimEnabled then
			activityLabel.Text = string.format("ESP - %d visible", shown)
		end
	end

	local movementSamples = {}
	local currentTarget = nil

	local aimRaycastParams = RaycastParams.new()
	aimRaycastParams.FilterType = EXCLUDE
	aimRaycastParams.IgnoreWater = true

	local function getAimPart(character)
		if settings.AimPart == "Torso" then
			return character:FindFirstChild("UpperTorso")
				or character:FindFirstChild("Torso")
				or character:FindFirstChild("HumanoidRootPart")
		end

		return character:FindFirstChild("Head")
			or character:FindFirstChild("UpperTorso")
			or character:FindFirstChild("Torso")
	end

	local function sampleVelocity(character, root)
		local now = os.clock()
		local sample = movementSamples[character]

		for trackedCharacter in pairs(movementSamples) do
			if not trackedCharacter.Parent then
				movementSamples[trackedCharacter] = nil
			end
		end

		if not sample then
			movementSamples[character] = {
				LastTime = now,
				LastPosition = root.Position,
				Velocity = root.AssemblyLinearVelocity,
			}
			return movementSamples[character].Velocity
		end

		local elapsed = now - sample.LastTime
		if elapsed < 1 / 240 then
			return sample.Velocity
		end

		sample.LastTime = now

		local dt = math.clamp(elapsed, 1 / 240, 0.25)
		local displacement = root.Position - sample.LastPosition
		sample.LastPosition = root.Position

		if displacement.Magnitude > 60 then
			sample.Velocity = root.AssemblyLinearVelocity
			return sample.Velocity
		end

		sample.Velocity = sample.Velocity:Lerp(displacement / dt, 1 - math.exp(-14 * dt))
		return sample.Velocity
	end

	local function solveInterceptTime(offset, velocity, projectileSpeed)
		if projectileSpeed <= 0 then
			return nil
		end

		local a = velocity:Dot(velocity) - projectileSpeed ^ 2
		local b = 2 * offset:Dot(velocity)
		local c = offset:Dot(offset)

		if c < 0.001 then
			return 0
		end

		if math.abs(a) < 1e-6 then
			if math.abs(b) < 1e-6 then
				return nil
			end
			local time = -c / b
			return time > 0 and time or nil
		end

		local discriminant = b * b - 4 * a * c
		if discriminant < 0 then
			return nil
		end

		local root = math.sqrt(discriminant)
		local t1 = (-b - root) / (2 * a)
		local t2 = (-b + root) / (2 * a)
		local best = math.huge

		if t1 > 0 then
			best = t1
		end

		if t2 > 0 and t2 < best then
			best = t2
		end

		return best < math.huge and best or nil
	end

	local function calculateAimPoint(character, root, aimPart, camera)
		local velocity = sampleVelocity(character, root)
		local predictionTime = 0

		if settings.Prediction and settings.AimMode == "Projectile" then
			predictionTime = solveInterceptTime(
				aimPart.Position - camera.CFrame.Position,
				velocity,
				settings.ProjectileSpeed
			)

			if not predictionTime then
				return nil
			end

			predictionTime = math.clamp(predictionTime, 0, 1.5)
		end

		return aimPart.Position + velocity * predictionTime, predictionTime
	end

	local function chooseTarget(camera)
		local filter = {}
		if localPlayer.Character then
			table.insert(filter, localPlayer.Character)
		end

		aimRaycastParams.FilterDescendantsInstances = filter

		local viewport = camera.ViewportSize
		local screenCenter = Vector2.new(viewport.X * 0.5, viewport.Y * 0.5)
		local bestPlayer, bestScore = nil, math.huge

		for _, targetPlayer in ipairs(Players:GetPlayers()) do
			if targetPlayer == localPlayer then
				continue
			end

			if settings.AimIgnoreTeammates and isTeammate(targetPlayer) then
				continue
			end

			local character = targetPlayer.Character
			local humanoid = character and character:FindFirstChildOfClass("Humanoid")
			local root = character and character:FindFirstChild("HumanoidRootPart")
			local aimPart = character and getAimPart(character)

			if not character or not humanoid or not root or not aimPart or humanoid.Health <= 0 then
				continue
			end

			local distance = (aimPart.Position - camera.CFrame.Position).Magnitude
			if distance > settings.AimMaxDistance then
				continue
			end

			local screenPoint, onScreen = camera:WorldToViewportPoint(aimPart.Position)
			if not onScreen or screenPoint.Z <= 0 then
				continue
			end

			local screenDistance = (
				Vector2.new(screenPoint.X, screenPoint.Y) - screenCenter
			).Magnitude

			if screenDistance > settings.AimFOV then
				continue
			end

			if settings.VisibilityCheck then
				local result = Workspace:Raycast(
					camera.CFrame.Position,
					aimPart.Position - camera.CFrame.Position,
					aimRaycastParams
				)

				if result and not result.Instance:IsDescendantOf(character) then
					continue
				end
			end

			local score = screenDistance + distance * 0.015

			if targetPlayer == currentTarget then
				score *= 0.85
			end

			if score < bestScore then
				bestScore = score
				bestPlayer = targetPlayer
			end
		end

		return bestPlayer
	end

	local function updateAim(deltaTime)
		local camera = Workspace.CurrentCamera

		if not camera then
			fovCircle.Visible = false
			currentTarget = nil
			return
		end

		local viewport = camera.ViewportSize

		fovCircle.Position = UDim2.fromOffset(viewport.X * 0.5, viewport.Y * 0.5)
		fovCircle.Size = UDim2.fromOffset(settings.AimFOV * 2, settings.AimFOV * 2)
		fovCircle.Visible = settings.AimEnabled and settings.ShowFOV

		if not settings.AimEnabled then
			currentTarget = nil
			if not settings.ESPEnabled then
				activityLabel.Text = "READY"
			end
			return
		end

		currentTarget = chooseTarget(camera)

		if not currentTarget then
			activityLabel.Text = "AIM - NO TARGET"
			return
		end

		local character = currentTarget.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		local aimPart = character and getAimPart(character)

		if not character or not root or not aimPart then
			activityLabel.Text = "AIM - INVALID TARGET"
			return
		end

		local aimPoint, predictionTime = calculateAimPoint(character, root, aimPart, camera)

		if not aimPoint then
			activityLabel.Text = "AIM - NO INTERCEPT"
			return
		end

		if (aimPoint - camera.CFrame.Position).Magnitude < 0.05 then
			return
		end

		local alpha = 1 - math.exp(-settings.AimResponsiveness * deltaTime)

		if moveMouse then
			local screenPoint, onScreen = camera:WorldToViewportPoint(aimPoint)

			if not onScreen then
				return
			end

			moveMouse(
				(screenPoint.X - viewport.X * 0.5) * alpha,
				(screenPoint.Y - viewport.Y * 0.5) * alpha
			)
		else
			camera.CFrame = camera.CFrame:Lerp(
				CFrame.lookAt(camera.CFrame.Position, aimPoint),
				alpha
			)
		end

		activityLabel.Text = string.format(
			"AIM - %s - %.0f ms",
			currentTarget.DisplayName,
			(predictionTime or 0) * 1000
		)
	end

	local loopBroken = false

	local conn = RunService:BindToRenderStep(
		"AssistControlCenter_Update",
		Enum.RenderPriority.Camera.Value + 1,
		function(deltaTime)
			if loopBroken then
				return
			end

			local ok, err = pcall(function()
				updateAim(deltaTime)
				updateESP()
			end)

			if not ok then
				loopBroken = true
				showError(err)
			end
		end
	)

	genv.AssistControlCenter = { conn = conn, gui = screenGui }
end)

if not bootOk then
	showError(bootErr)
end

print("[AssistControlCenter] ready")
