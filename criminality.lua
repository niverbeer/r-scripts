local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")

local localPlayer = Players.LocalPlayer
local playerGui = localPlayer:WaitForChild("PlayerGui")

local AimPredictor = require(
	ReplicatedStorage:WaitForChild("AimPredictor")
)

local predictor = AimPredictor.new({
	AimPart = "Head",
	Mode = "Projectile", -- Use "Hitscan" for instant weapons
	ProjectileSpeed = 700, -- Match YOUR weapon
	MaxPredictionTime = 1,
	UseAcceleration = false,
	ExtraLeadTime = 0,
})

local state = {
	Aim = {
		Enabled = false,
		Key = Enum.KeyCode.F3,
		Part = "Head",
		Prediction = true,
		HoldRMB = true,
		WallCheck = true,
		TeamCheck = true,
		ShowFOV = true,
		FOV = 180,
		Smoothing = 18,
		MaxDistance = 900,
	},

	ESP = {
		Enabled = false,
		Key = Enum.KeyCode.F4,
		Boxes = true,
		HealthBars = true,
		Names = true,
		ShowTeammates = true,
		UseTeamColors = true,
		MaxDistance = 1500,
	},
}

----------------------------------------------------------------------
-- Your game's integration points
----------------------------------------------------------------------

local GameAdapter = {}

function GameAdapter.CanAssist()
	local character = localPlayer.Character
	local humanoid = character
		and character:FindFirstChildOfClass("Humanoid")

	return humanoid ~= nil and humanoid.Health > 0
end

function GameAdapter.GetMuzzlePosition()
	-- Replace this with your equipped weapon's real muzzle position.
	-- Camera position is only a fallback.
	local camera = workspace.CurrentCamera
	return camera and camera.CFrame.Position or nil
end

function GameAdapter.GetShooterVelocity()
	local character = localPlayer.Character
	local root = character
		and character:FindFirstChild("HumanoidRootPart")

	return root and root.AssemblyLinearVelocity or Vector3.zero
end

function GameAdapter.ApplyAim(aimPoint, deltaTime)
	-- Generic camera integration.
	-- For best recoil compatibility, replace this with your weapon
	-- controller's pre-recoil aiming function.
	local camera = workspace.CurrentCamera
	if not camera then
		return
	end

	local current = camera.CFrame
	local goal = CFrame.lookAt(current.Position, aimPoint)

	local alpha = 1 - math.exp(
		-state.Aim.Smoothing * deltaTime
	)

	camera.CFrame = current:Lerp(goal, alpha)
end

----------------------------------------------------------------------
-- Interface helpers
----------------------------------------------------------------------

local theme = {
	Background = Color3.fromRGB(13, 16, 24),
	Surface = Color3.fromRGB(20, 24, 35),
	SurfaceHover = Color3.fromRGB(27, 32, 46),
	Sidebar = Color3.fromRGB(17, 20, 30),
	Stroke = Color3.fromRGB(44, 52, 72),
	Text = Color3.fromRGB(237, 241, 250),
	Muted = Color3.fromRGB(137, 148, 170),
	Accent = Color3.fromRGB(105, 125, 255),
	Good = Color3.fromRGB(60, 207, 142),
	Danger = Color3.fromRGB(240, 91, 108),
}

local function new(className, properties, parent)
	local object = Instance.new(className)

	for property, value in pairs(properties or {}) do
		object[property] = value
	end

	object.Parent = parent
	return object
end

local function addCorner(object, radius)
	return new("UICorner", {
		CornerRadius = UDim.new(0, radius),
	}, object)
end

local function addStroke(object, color, thickness, transparency)
	return new("UIStroke", {
		Color = color or theme.Stroke,
		Thickness = thickness or 1,
		Transparency = transparency or 0,
	}, object)
end

local function tween(object, duration, properties)
	local animation = TweenService:Create(
		object,
		TweenInfo.new(
			duration,
			Enum.EasingStyle.Quad,
			Enum.EasingDirection.Out
		),
		properties
	)

	animation:Play()
	return animation
end

for _, name in ipairs({
	"AssistControlSuite",
	"DeveloperESP",
	"AimAssistPanel",
}) do
	local old = playerGui:FindFirstChild(name)
	if old then
		old:Destroy()
	end
end

local screenGui = new("ScreenGui", {
	Name = "AssistControlSuite",
	ResetOnSpawn = false,
	IgnoreGuiInset = true,
	DisplayOrder = 60,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
}, playerGui)

-- FOV circle
local fovCircle = new("Frame", {
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.fromOffset(360, 360),
	BackgroundTransparency = 1,
	Visible = false,
	ZIndex = 1,
}, screenGui)

new("UICorner", {
	CornerRadius = UDim.new(1, 0),
}, fovCircle)

addStroke(fovCircle, theme.Accent, 1, 0.45)

-- ESP container
local espContainer = new("Frame", {
	Size = UDim2.fromScale(1, 1),
	BackgroundTransparency = 1,
	Visible = false,
	ZIndex = 2,
}, screenGui)

-- Main window
local main = new("Frame", {
	Size = UDim2.fromOffset(590, 390),
	Position = UDim2.fromOffset(35, 80),
	BackgroundColor3 = theme.Background,
	BorderSizePixel = 0,
	Active = true,
	ClipsDescendants = true,
	ZIndex = 10,
}, screenGui)

addCorner(main, 12)
addStroke(main, theme.Stroke, 1)

new("UIGradient", {
	Color = ColorSequence.new({
		ColorSequenceKeypoint.new(
			0,
			Color3.fromRGB(19, 23, 35)
		),
		ColorSequenceKeypoint.new(
			1,
			Color3.fromRGB(11, 14, 22)
		),
	}),
	Rotation = 115,
}, main)

local uiScale = new("UIScale", {
	Scale = 1,
}, main)

-- Header
local header = new("Frame", {
	Size = UDim2.new(1, 0, 0, 52),
	BackgroundColor3 = Color3.fromRGB(22, 26, 39),
	BorderSizePixel = 0,
	Active = true,
}, main)

new("Frame", {
	Size = UDim2.new(1, 0, 0, 2),
	Position = UDim2.new(0, 0, 1, -2),
	BackgroundColor3 = theme.Accent,
	BorderSizePixel = 0,
}, header)

local logo = new("Frame", {
	Position = UDim2.fromOffset(14, 11),
	Size = UDim2.fromOffset(30, 30),
	BackgroundColor3 = theme.Accent,
	BorderSizePixel = 0,
}, header)

addCorner(logo, 8)

new("TextLabel", {
	Size = UDim2.fromScale(1, 1),
	BackgroundTransparency = 1,
	Text = "A",
	TextColor3 = Color3.new(1, 1, 1),
	TextSize = 17,
	Font = Enum.Font.GothamBold,
}, logo)

new("TextLabel", {
	Position = UDim2.fromOffset(54, 8),
	Size = UDim2.fromOffset(300, 20),
	BackgroundTransparency = 1,
	Text = "ASSIST CONTROL",
	TextColor3 = theme.Text,
	TextSize = 14,
	Font = Enum.Font.GothamBold,
	TextXAlignment = Enum.TextXAlignment.Left,
}, header)

new("TextLabel", {
	Position = UDim2.fromOffset(54, 28),
	Size = UDim2.fromOffset(300, 14),
	BackgroundTransparency = 1,
	Text = "DEVELOPER CONFIGURATION",
	TextColor3 = theme.Muted,
	TextSize = 10,
	Font = Enum.Font.GothamMedium,
	TextXAlignment = Enum.TextXAlignment.Left,
}, header)

local closeButton = new("TextButton", {
	AnchorPoint = Vector2.new(1, 0.5),
	Position = UDim2.new(1, -12, 0.5, 0),
	Size = UDim2.fromOffset(30, 30),
	BackgroundColor3 = theme.Surface,
	Text = "×",
	TextColor3 = theme.Muted,
	TextSize = 21,
	Font = Enum.Font.GothamMedium,
	BorderSizePixel = 0,
	AutoButtonColor = false,
}, header)

addCorner(closeButton, 7)

closeButton.MouseEnter:Connect(function()
	tween(closeButton, 0.12, {
		BackgroundColor3 = theme.Danger,
		TextColor3 = Color3.new(1, 1, 1),
	})
end)

closeButton.MouseLeave:Connect(function()
	tween(closeButton, 0.12, {
		BackgroundColor3 = theme.Surface,
		TextColor3 = theme.Muted,
	})
end)

-- Sidebar and content
local sidebar = new("Frame", {
	Position = UDim2.fromOffset(10, 62),
	Size = UDim2.fromOffset(112, 286),
	BackgroundColor3 = theme.Sidebar,
	BorderSizePixel = 0,
