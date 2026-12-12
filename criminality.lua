--[[ AIM CONTROL - standalone
     Drop-in replacement for the original criminality.lua, which needed an
     external AimPredictor and never attached its solve function.

     Run it in an executor. RightShift toggles assist. Insert shows/hides. ]]

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local CONFIG = {
	Fov = 150,             -- pixels from crosshair
	MaxDistance = 900,     -- studs
	Smoothness = 9,        -- 4 = snappy, 15 = human
	ProjectileSpeed = 700, -- raise for faster guns, lower for slow ones
	Gravity = 40,          -- bullet drop compensation
	TeamCheck = true,
	WallCheck = true,
	ToggleKey = Enum.KeyCode.RightShift,
}

-- Wait for the client instead of erroring on nil.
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
if genv.AimControl then
	pcall(function()
		genv.AimControl.conn:Disconnect()
		genv.AimControl.gui:Destroy()
	end)
	genv.AimControl = nil
end

local state = {
	Enabled = false,
	AimPart = "Head",
}

----------------------------------------------------------------------
-- Panel
----------------------------------------------------------------------

local screenGui = Instance.new("ScreenGui")
screenGui.Name = "AimControlPanel"
screenGui.ResetOnSpawn = false
screenGui.IgnoreGuiInset = true
screenGui.DisplayOrder = 999999
screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling

if not pcall(function()
	screenGui.Parent = game:GetService("CoreGui")
end) then
	screenGui.Parent = playerGui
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
	create("UICorner", { CornerRadius = UDim.new(0, radius) }, object)
end

local main = create("Frame", {
	Name = "Main",
	Size = UDim2.fromOffset(230, 148),
	Position = UDim2.fromOffset(30, 120),
	BackgroundColor3 = Color3.fromRGB(22, 24, 30),
	BorderSizePixel = 0,
	Active = true,
}, screenGui)

addCorner(main, 8)
create("UIStroke", { Color = Color3.fromRGB(65, 70, 85), Thickness = 1 }, main)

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
	toggleButton.Text = state.Enabled and "Assist: ON" or "Assist: OFF"
	toggleButton.BackgroundColor3 = state.Enabled
		and Color3.fromRGB(40, 125, 80)
		or Color3.fromRGB(48, 51, 62)

	partButton.Text = "Target: " .. state.AimPart

	if not state.Enabled then
		statusLabel.Text = "Disabled"
	end
end

toggleButton.Activated:Connect(function()
	state.Enabled = not state.Enabled
	refreshPanel()
end)

partButton.Activated:Connect(function()
	state.AimPart = state.AimPart == "Head" and "Torso" or "Head"
	refreshPanel()
end)

closeButton.Activated:Connect(function()
	main.Visible = false
end)

UserInputService.InputBegan:Connect(function(input, processed)
	if processed then
		return
	end

	if input.KeyCode == Enum.KeyCode.Insert then
		main.Visible = not main.Visible
	elseif input.KeyCode == CONFIG.ToggleKey then
		state.Enabled = not state.Enabled
		refreshPanel()
	end
end)

-- Drag by the title bar.
local dragging, dragStart, startPos = false, Vector3.zero, main.Position

titleBar.InputBegan:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 then
		dragging = true
		dragStart = input.Position
		startPos = main.Position
	end
end)

UserInputService.InputChanged:Connect(function(input)
	if not dragging or input.UserInputType ~= Enum.UserInputType.MouseMovement then
		return
	end

	local delta = input.Position - dragStart
	main.Position = UDim2.new(
		startPos.X.Scale, startPos.X.Offset + delta.X,
		startPos.Y.Scale, startPos.Y.Offset + delta.Y
	)
end)

UserInputService.InputEnded:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 then
		dragging = false
	end
end)

----------------------------------------------------------------------
-- Prediction
----------------------------------------------------------------------

local function getAimPart(character)
	if state.AimPart == "Torso" then
		return character:FindFirstChild("UpperTorso")
			or character:FindFirstChild("Torso")
			or character:FindFirstChild("HumanoidRootPart")
	end

	return character:FindFirstChild("Head")
		or character:FindFirstChild("UpperTorso")
		or character:FindFirstChild("Torso")
end

local function solve(character, muzzle, shooterVelocity)
	local part = getAimPart(character)
	if not part then
		return nil
	end

	local speed = CONFIG.ProjectileSpeed
	local relPos = part.Position - muzzle
	local relVel = part.AssemblyLinearVelocity or Vector3.zero

	if shooterVelocity then
		relVel -= shooterVelocity
	end

	-- |relPos + relVel * t| = speed * t
	local a = relVel:Dot(relVel) - speed * speed
	local b = 2 * relPos:Dot(relVel)
	local c = relPos:Dot(relPos)

	local t

	if math.abs(a) < 1e-3 then
		if math.abs(b) < 1e-3 then
			return nil
		end

		t = -c / b
	else
		local disc = b * b - 4 * a * c
		if disc < 0 then
			return nil
		end

		local sq = math.sqrt(disc)
		local t1 = (-b - sq) / (2 * a)
		local t2 = (-b + sq) / (2 * a)

		t = math.min(t1, t2)
		if t <= 0 then
			t = math.max(t1, t2)
		end
	end

	if not t or t ~= t or t <= 0 or t > 4 then
		return nil
	end

	local aim = part.Position + relVel * t
	if CONFIG.Gravity > 0 then
		aim += Vector3.new(0, 0.5 * CONFIG.Gravity * t * t, 0)
	end

	return aim, t
end

----------------------------------------------------------------------
-- Targeting
----------------------------------------------------------------------

local function findTarget()
	local camera = Workspace.CurrentCamera
	if not camera then
		return nil
	end

	local viewport = camera.ViewportSize
	local center = Vector2.new(viewport.X * 0.5, viewport.Y * 0.5)
	local best, bestDist = nil, CONFIG.Fov

	for _, plr in ipairs(Players:GetPlayers()) do
		if plr ~= localPlayer then
			local char = plr.Character
			local hum = char and char:FindFirstChildOfClass("Humanoid")

			local skip = CONFIG.TeamCheck
				and plr.Team ~= nil
				and plr.Team == localPlayer.Team

			if char and hum and hum.Health > 0 and not skip then
				local part = getAimPart(char)

				if part
					and (part.Position - camera.CFrame.Position).Magnitude <= CONFIG.MaxDistance
				then
					local screen, onScreen = camera:WorldToViewportPoint(part.Position)

					if onScreen then
						local dist = (Vector2.new(screen.X, screen.Y) - center).Magnitude

						if dist < bestDist then
							local clear = true

							if CONFIG.WallCheck then
								local params = RaycastParams.new()
								params.FilterType = EXCLUDE
								params.FilterDescendantsInstances = {
									localPlayer.Character,
									char,
								}

								clear = Workspace:Raycast(
									camera.CFrame.Position,
									part.Position - camera.CFrame.Position,
									params
								) == nil
							end

							if clear then
								best, bestDist = plr, dist
							end
						end
					end
				end
			end
		end
	end

	return best
end

----------------------------------------------------------------------
-- Loop
----------------------------------------------------------------------

local function step(dt)
	if not state.Enabled then
		return
	end

	local camera = Workspace.CurrentCamera
	local character = localPlayer.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")

	if not camera or not root then
		return
	end

	local target = findTarget()

	if not target then
		statusLabel.Text = "No target"
		return
	end

	local targetChar = target.Character
	local aimPoint, predictionTime = targetChar and solve(
		targetChar,
		camera.CFrame.Position,
		root.AssemblyLinearVelocity
	)

	if not aimPoint then
		statusLabel.Text = "No intercept solution"
		return
	end

	if moveMouse then
		local screen, onScreen = camera:WorldToViewportPoint(aimPoint)

		if not onScreen then
			return
		end

		local alpha = 1 - math.exp(-CONFIG.Smoothness * dt)
		local viewport = camera.ViewportSize

		moveMouse(
			(screen.X - viewport.X * 0.5) * alpha,
			(screen.Y - viewport.Y * 0.5) * alpha
		)
	else
		camera.CFrame = camera.CFrame:Lerp(
			CFrame.lookAt(camera.CFrame.Position, aimPoint),
			1 - math.exp(-CONFIG.Smoothness * dt)
		)
	end

	statusLabel.Text = string.format("%s | %.0f ms", target.Name, predictionTime * 1000)
end

local broken = false

local conn = RunService.RenderStepped:Connect(function(dt)
	if broken then
		return
	end

	local ok, err = pcall(step, dt)

	if not ok then
		broken = true
		statusLabel.Text = "ERR: " .. tostring(err)
		warn("[AimControl] " .. tostring(err))
	end
end)

refreshPanel()
genv.AimControl = { conn = conn, gui = screenGui }
print("[AimControl] ready")
