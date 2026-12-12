local genv = (getgenv and getgenv()) or _G
local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local localPlayer = Players.LocalPlayer
local playerGui = localPlayer:WaitForChild("PlayerGui")

local EXCLUDE = Enum.RaycastFilterType.Exclude or Enum.RaycastFilterType.Blacklist
local moveMouse = mousemoverel
	or (syn and syn.mouse_move)
	or (fluxus and fluxus.mousemoverel)

if genv.CrimAim then
	pcall(function()
		genv.CrimAim.conn:Disconnect()
		genv.CrimAim.gui:Destroy()
	end)
	genv.CrimAim = nil
end

local AimPredictor = {}
AimPredictor.__index = AimPredictor

function AimPredictor.new(config)
	config = config or {}
	local self = setmetatable({}, AimPredictor)
	self.AimPart = config.AimPart or "Head"
	self.ProjectileSpeed = config.ProjectileSpeed or 700
	self.Gravity = config.Gravity or 40
	return self
end

function AimPredictor:Solve(targetCharacter, muzzlePosition, shooterVelocity)
	local part = targetCharacter:FindFirstChild(self.AimPart)
		or targetCharacter:FindFirstChild("HumanoidRootPart")
	if not part then return nil end

	local speed = self.ProjectileSpeed
	local relPos = part.Position - muzzlePosition
	local relVel = part.AssemblyLinearVelocity or Vector3.zero
	if shooterVelocity then relVel = relVel - shooterVelocity end

	local a = relVel:Dot(relVel) - speed * speed
	local b = 2 * relPos:Dot(relVel)
	local c = relPos:Dot(relPos)

	local t
	if math.abs(a) < 1e-3 then
		if math.abs(b) < 1e-3 then
			return { Position = part.Position, PredictionTime = 0, Reachable = false }
		end
		t = -c / b
	else
		local disc = b * b - 4 * a * c
		if disc < 0 then
			return { Position = part.Position, PredictionTime = 0, Reachable = false }
		end
		local sq = math.sqrt(disc)
		local t1, t2 = (-b - sq) / (2 * a), (-b + sq) / (2 * a)
		t = math.min(t1, t2)
		if t <= 0 then t = math.max(t1, t2) end
	end

	if not t or t ~= t or t <= 0 or t > 4 then
		return { Position = part.Position, PredictionTime = 0, Reachable = false }
	end

	local aim = part.Position + relVel * t
	if self.Gravity > 0 then
		aim = aim + Vector3.new(0, 0.5 * self.Gravity * t * t, 0)
	end

	return { Position = aim, PredictionTime = t, Reachable = true }
end

local settings = {
	Enabled = false, AimPart = "Head", Fov = 200, Smoothness = 8,
	ProjectileSpeed = 700, Gravity = 40, TeamCheck = true, WallCheck = true,
}
local fovSteps = { 80, 140, 200, 300, 450 }
local speedSteps = { 300, 500, 700, 900, 1200 }

local predictor = AimPredictor.new({
	AimPart = settings.AimPart,
	ProjectileSpeed = settings.ProjectileSpeed,
	Gravity = settings.Gravity,
})

local old = playerGui:FindFirstChild("AimAssistPanel")
if old then old:Destroy() end

local function create(class, props, parent)
	local o = Instance.new(class)
	for k, v in pairs(props) do o[k] = v end
	o.Parent = parent
	return o
end

local function corner(o, r)
	create("UICorner", { CornerRadius = UDim.new(0, r) }, o)
end

local screenGui = create("ScreenGui", {
	Name = "AimAssistPanel", ResetOnSpawn = false,
	DisplayOrder = 999, IgnoreGuiInset = true,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
}, playerGui)

local main = create("Frame", {
	Size = UDim2.fromOffset(230, 212),
	Position = UDim2.fromOffset(30, 120),
	BackgroundColor3 = Color3.fromRGB(22, 24, 30),
	BorderSizePixel = 0, Active = true,
}, screenGui)
corner(main, 8)
create("UIStroke", { Color = Color3.fromRGB(65, 70, 85), Thickness = 1 }, main)

local titleBar = create("Frame", {
	Size = UDim2.new(1, 0, 0, 30),
	BackgroundColor3 = Color3.fromRGB(32, 35, 44),
	BorderSizePixel = 0, Active = true,
}, main)
corner(titleBar, 8)

create("TextLabel", {
	Size = UDim2.new(1, -38, 1, 0), Position = UDim2.fromOffset(10, 0),
	BackgroundTransparency = 1, Text = "AIM CONTROL",
	TextColor3 = Color3.fromRGB(235, 237, 245), TextSize = 13,
	TextXAlignment = Enum.TextXAlignment.Left, Font = Enum.Font.GothamMedium,
}, titleBar)

local closeButton = create("TextButton", {
	AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -4, 0, 3),
	Size = UDim2.fromOffset(24, 24), BackgroundColor3 = Color3.fromRGB(48, 51, 62),
	Text = "X", TextColor3 = Color3.fromRGB(235, 235, 240), TextSize = 12,
	Font = Enum.Font.GothamBold, BorderSizePixel = 0,
}, titleBar)
corner(closeButton, 5)

local function makeButton(y, text)
	local b = create("TextButton", {
		Position = UDim2.fromOffset(10, y), Size = UDim2.fromOffset(210, 28),
		BackgroundColor3 = Color3.fromRGB(48, 51, 62), Text = text,
		TextColor3 = Color3.fromRGB(240, 240, 245), TextSize = 13,
		Font = Enum.Font.GothamMedium, BorderSizePixel = 0,
	}, main)
	corner(b, 5)
	return b
end

local toggleButton = makeButton(40, "Assist: OFF")
local partButton = makeButton(74, "Target: Head")
local fovButton = makeButton(108, "FOV: 200")
local speedButton = makeButton(142, "Speed: 700")

local statusLabel = create("TextLabel", {
	Position = UDim2.fromOffset(10, 176), Size = UDim2.fromOffset(210, 28),
	BackgroundTransparency = 1, TextColor3 = Color3.fromRGB(165, 170, 185),
	TextSize = 12, Font = Enum.Font.Gotham, TextTruncate = Enum.TextTruncate.AtEnd,
}, main)

local function refreshPanel()
	toggleButton.Text = settings.Enabled and "Assist: ON" or "Assist: OFF"
	toggleButton.BackgroundColor3 = settings.Enabled
		and Color3.fromRGB(40, 125, 80) or Color3.fromRGB(48, 51, 62)
	partButton.Text = "Target: " .. settings.AimPart
	fovButton.Text = "FOV: " .. settings.Fov
	speedButton.Text = "Speed: " .. settings.ProjectileSpeed
	statusLabel.Text = settings.Enabled and "Ready" or "Disabled"
end

local function cycle(list, cur)
	for i, v in ipairs(list) do
		if v == cur then return list[i % #list + 1] end
	end
	return list[1]
end

toggleButton.Activated:Connect(function()
	settings.Enabled = not settings.Enabled
	refreshPanel()
end)
partButton.Activated:Connect(function()
	settings.AimPart = settings.AimPart == "Head" and "Torso" or "Head"
	predictor.AimPart = settings.AimPart
	refreshPanel()
end)
fovButton.Activated:Connect(function()
	settings.Fov = cycle(fovSteps, settings.Fov)
	refreshPanel()
end)
speedButton.Activated:Connect(function()
	settings.ProjectileSpeed = cycle(speedSteps, settings.ProjectileSpeed)
	predictor.ProjectileSpeed = settings.ProjectileSpeed
	refreshPanel()
end)
closeButton.Activated:Connect(function()
	main.Visible = false
end)

UserInputService.InputBegan:Connect(function(input, processed)
	if processed then return end
	if input.KeyCode == Enum.KeyCode.Insert then
		main.Visible = not main.Visible
	elseif input.KeyCode == Enum.KeyCode.RightShift then
		settings.Enabled = not settings.Enabled
		refreshPanel()
	end
end)

local dragging, dragStart, startPos = false, Vector3.zero, main.Position

titleBar.InputBegan:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 then
		dragging = true
		dragStart = input.Position
		startPos = main.Position
	end
end)

UserInputService.InputChanged:Connect(function(input)
	if not dragging or input.UserInputType ~= Enum.UserInputType.MouseMovement then return end
	local d = input.Position - dragStart
	main.Position = UDim2.new(
		startPos.X.Scale, startPos.X.Offset + d.X,
		startPos.Y.Scale, startPos.Y.Offset + d.Y
	)
end)

UserInputService.InputEnded:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 then dragging = false end
end)

local function screenCenter()
	local v = workspace.CurrentCamera.ViewportSize
	return Vector2.new(v.X / 2, v.Y / 2)
end

local function passesFilters(plr, char, part)
	if settings.TeamCheck and plr.Team and plr.Team == localPlayer.Team then
		return false
	end
	if settings.WallCheck then
		local params = RaycastParams.new()
		params.FilterType = EXCLUDE
		params.FilterDescendantsInstances = { localPlayer.Character, char }
		local origin = workspace.CurrentCamera.CFrame.Position
		if workspace:Raycast(origin, part.Position - origin, params) then
			return false
		end
	end
	return true
end

local function getTarget()
	local camera = workspace.CurrentCamera
	if not camera then return nil end
	local center = screenCenter()
	local best, bestDist = nil, settings.Fov
	for _, plr in ipairs(Players:GetPlayers()) do
		if plr ~= localPlayer then
			local char = plr.Character
			local hum = char and char:FindFirstChildOfClass("Humanoid")
			if char and hum and hum.Health > 0 then
				local part = char:FindFirstChild(settings.AimPart)
					or char:FindFirstChild("HumanoidRootPart")
				if part then
					local screen, onScreen = camera:WorldToViewportPoint(part.Position)
					if onScreen then
						local dist = (Vector2.new(screen.X, screen.Y) - center).Magnitude
						if dist < bestDist and passesFilters(plr, char, part) then
							best, bestDist = plr, dist
						end
					end
				end
			end
		end
	end
	return best
end

local conn = RunService.RenderStepped:Connect(function(dt)
	if not settings.Enabled then return end
	local camera = workspace.CurrentCamera
	local lChar = localPlayer.Character
	local root = lChar and lChar:FindFirstChild("HumanoidRootPart")
	if not camera or not root then return end

	local target = getTarget()
	if not target then
		statusLabel.Text = "No target"
		return
	end

	local tChar = target.Character
	local part = tChar and (tChar:FindFirstChild(settings.AimPart)
		or tChar:FindFirstChild("HumanoidRootPart"))
	if not part then return end

	local solution = predictor:Solve(tChar, camera.CFrame.Position, root.AssemblyLinearVelocity)
	if not solution then return end

	if not solution.Reachable then
		statusLabel.Text = "No intercept solution"
	else
		statusLabel.Text = string.format("%s | %.0f ms", target.Name, solution.PredictionTime * 1000)
	end

	local screen, onScreen = camera:WorldToViewportPoint(solution.Position)
	if not onScreen or not moveMouse then return end

	local delta = Vector2.new(screen.X, screen.Y) - screenCenter()
	local alpha = 1 - math.exp(-settings.Smoothness * dt)
	moveMouse(delta.X * alpha, delta.Y * alpha)
end)

refreshPanel()
genv.CrimAim = { conn = conn, gui = screenGui }
