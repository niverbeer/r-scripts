-- Aim + ESP control panel (hardened / self-diagnosing)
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
assert(localPlayer, "LocalPlayer never appeared - are you actually in a server?")

local playerGui = localPlayer:WaitForChild("PlayerGui", 15)
assert(playerGui, "PlayerGui never appeared")

local moveMouse = mousemoverel
	or (syn and syn.mouse_move)
	or (fluxus and fluxus.mousemoverel)

local EXCLUDE = Enum.RaycastFilterType.Exclude
	or Enum.RaycastFilterType.Blacklist

print("[AssistControlCenter] booting, playerGui ok")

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
	ESPToggleKey = Enum.KeyCode.F4,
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
-- GUI first, so it always renders
----------------------------------------------------------------------

local oldGui = playerGui:FindFirstChild("AssistControlCenter")
if oldGui then
	oldGui:Destroy()
end

pcall(function()
	RunService:UnbindFromRenderStep("AssistControlCenter_Update")
end)

local screenGui = create("ScreenGui", {
	Name = "AssistControlCenter",
	ResetOnSpawn = false,
	IgnoreGuiInset = true,
	DisplayOrder = 100,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
}, playerGui)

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
	if settings[key] == value then
		refresh()
		return
	end

	settings[key] = value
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

aimTab.Activated:Connect(function() selectPage("Aim") end)
espTab.Activated:Connect(function() selectPage("ESP") end)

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
print("[AssistControlCenter] GUI built")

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
			startingPosition.X.Scale,
			startingPosition.X.Offset + delta.X,
			startingPosition.Y.Scale,
			startingPosition.Y.Offset + delta.Y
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

	if gameProcessed then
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
-- Logic (guarded)
----------------------------------------------------------------------

local bootOk, bootErr = pcall(function()
	local visuals = {}

	local function isTeammate(targetPlayer)
		return localPlayer.Team ~= nil and targetPlayer.Team == localPlayer.Team
	end

	local function createVisual(targetPlayer)
		if targetPlayer == localPlayer or visuals[targetPlayer] then
			return
		end

		local holder = create("Frame", {
			Name = targetPlayer.Name,
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 1,
			Visible = false,
		}, espContainer)

		local box = create("Frame", { BackgroundTransparency = 1, Visible = false, ZIndex = 2 }, holder)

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

		visuals[targetPlayer] = {
			Holder = holder,
			Box = box,
			BoxStroke = boxStroke,
			HealthBackground = healthBackground,
			HealthFill = healthFill,
			NameLabel = nameLabel,
		}
	end

	for _, player in ipairs(Players:GetPlayers()) do
		createVisual
