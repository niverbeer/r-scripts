--=====================================================================
--  SAKURA STAND | SAFE FLY + GUI
--  Client-side. Press F (or tap FLY) to toggle.
--  Speed 50-90 is the safe band. Anything past ~150 can get flagged.
--=====================================================================

local Players  = game:GetService("Players")
local RunService = game:GetService("RunService")
local UIS      = game:GetService("UserInputService")

local LP  = Players.LocalPlayer
local Cam = workspace.CurrentCamera

if _G.__SakuraFly and _G.__SakuraFly.destroy then pcall(_G.__SakuraFly.destroy) end

local S = {
    on     = false,
    speed  = 70,
    key    = Enum.KeyCode.F,
    keys   = {fwd=false, back=false, left=false, right=false, up=false, down=false},
    conns  = {},
    drag   = false,
    sdrag  = false,
}

local function hum()
    local c = LP.Character
    return c and c:FindFirstChildOfClass("Humanoid")
end

local function root()
    local c = LP.Character
    return c and c:FindFirstChild("HumanoidRootPart")
end

--==================== MOVEMENT ====================

local function step(dt)
    local r, h = root(), hum()
    if not r or not h then return end
    r.AssemblyLinearVelocity = Vector3.zero

    local dir = Vector3.zero
    if S.keys.fwd   then dir += Cam.CFrame.LookVector  end
    if S.keys.back  then dir -= Cam.CFrame.LookVector  end
    if S.keys.left  then dir -= Cam.CFrame.RightVector end
    if S.keys.right then dir += Cam.CFrame.RightVector end
    if S.keys.up    then dir += Vector3.yAxis          end
    if S.keys.down  then dir -= Vector3.yAxis          end

    if dir.Magnitude > 0 then
        r.CFrame = r.CFrame + dir.Unit * S.speed * dt
    end
end

--==================== TOGGLE ====================

local updateUI

local function setOn(v)
    if v == S.on then return end
    local r, h = root(), hum()

    if v then
        if not r or not h then return end
        S.on = true
        h.PlatformStand = true
        r.AssemblyLinearVelocity = Vector3.zero
        S.conns.loop = RunService.RenderStepped:Connect(step)
    else
        S.on = false
        if S.conns.loop then
            S.conns.loop:Disconnect()
            S.conns.loop = nil
        end
        for k in pairs(S.keys) do S.keys[k] = false end
        if r and h then
            h.PlatformStand = false
            r.AssemblyLinearVelocity = Vector3.zero
            -- second pass kills the launch-into-the-air fling
            task.delay(0.3, function()
                local r2, h2 = root(), hum()
                if r2 then r2.AssemblyLinearVelocity = Vector3.zero end
                if h2 and not S.on then h2.PlatformStand = false end
            end)
        end
    end
    if updateUI then updateUI() end
end

--==================== GUI ====================

local function mk(cls, props, parent)
    local o = Instance.new(cls)
    for k, val in pairs(props) do o[k] = val end
    o.Parent = parent
    return o
end

local gui = mk("ScreenGui", {
    Name = "SakuraFly",
    ResetOnSpawn = false,
    IgnoreGuiInset = true,
    ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
}, LP:WaitForChild("PlayerGui"))
S.gui = gui

local main = mk("Frame", {
    Size = UDim2.fromOffset(210, 212),
    Position = UDim2.new(0.5, 0, 0.16, 0),
    AnchorPoint = Vector2.new(0.5, 0),
    BackgroundColor3 = Color3.fromRGB(20, 19, 26),
    BorderSizePixel = 0,
}, gui)
mk("UICorner", {CornerRadius = UDim.new(0, 8)}, main)
mk("UIStroke", {Color = Color3.fromRGB(46, 42, 56), Thickness = 1}, main)

-- title / drag bar
local bar = mk("Frame", {
    Size = UDim2.new(1, 0, 0, 28),
    BackgroundColor3 = Color3.fromRGB(28, 26, 36),
    BorderSizePixel = 0,
}, main)
mk("UICorner", {CornerRadius = UDim.new(0, 8)}, bar)
mk("TextLabel", {
    Size = UDim2.new(1, -12, 1, 0),
    Position = UDim2.fromOffset(10, 0),
    BackgroundTransparency = 1,
    Font = Enum.Font.GothamBold,
    TextSize = 11,
    TextXAlignment = Enum.TextXAlignment.Left,
    TextColor3 = Color3.fromRGB(255, 123, 176),
    Text = "SAKURA FLY",
}, bar)

-- fly button
local btn = mk("TextButton", {
    Size = UDim2.fromOffset(186, 30),
    Position = UDim2.fromOffset(12, 36),
    BackgroundColor3 = Color3.fromRGB(40, 37, 50),
    BorderSizePixel = 0,
    Font = Enum.Font.GothamBold,
    TextSize = 12,
    TextColor3 = Color3.fromRGB(200, 195, 215),
    Text = "FLY: OFF",
    AutoButtonColor = false,
}, main)
mk("UICorner", {CornerRadius = UDim.new(0, 6)}, btn)

-- speed label + slider
mk("TextLabel", {
    Size = UDim2.fromOffset(90, 14),
    Position = UDim2.fromOffset(12, 74),
    BackgroundTransparency = 1,
    Font = Enum.Font.Gotham,
    TextSize = 10,
    TextXAlignment = Enum.TextXAlignment.Left,
    TextColor3 = Color3.fromRGB(130, 125, 145),
    Text = "SPEED",
}, main)

local valLbl = mk("TextLabel", {
    Size = UDim2.fromOffset(90, 14),
    Position = UDim2.fromOffset(108, 74),
    BackgroundTransparency = 1,
    Font = Enum.Font.GothamBold,
    TextSize = 10,
    TextXAlignment = Enum.TextXAlignment.Right,
    TextColor3 = Color3.fromRGB(255, 123, 176),
    Text = "70",
}, main)

local track = mk("Frame", {
    Size = UDim2.fromOffset(186, 6),
    Position = UDim2.fromOffset(12, 90),
    BackgroundColor3 = Color3.fromRGB(40, 37, 50),
    BorderSizePixel = 0,
}, main)
mk("UICorner", {CornerRadius = UDim.new(0, 3)}, track)

local fill = mk("Frame", {
    Size = UDim2.fromScale((S.speed - 10) / 190, 1),
    BackgroundColor3 = Color3.fromRGB(255, 123, 176),
    BorderSizePixel = 0,
}, track)
mk("UICorner", {CornerRadius = UDim.new(0, 3)}, fill)

-- keybind
local kb = mk("TextButton", {
    Size = UDim2.fromOffset(186, 22),
    Position = UDim2.fromOffset(12, 104),
    BackgroundColor3 = Color3.fromRGB(33, 31, 43),
    BorderSizePixel = 0,
    Font = Enum.Font.Gotham,
    TextSize = 10,
    TextColor3 = Color3.fromRGB(160, 155, 175),
    Text = "Toggle key: F",
    AutoButtonColor = false,
}, main)
mk("UICorner", {CornerRadius = UDim.new(0, 6)}, kb)

-- movement pad
local PADX, PADY = 26, 134
local function padBtn(col, row, label, key)
    local b = mk("TextButton", {
        Size = UDim2.fromOffset(22, 22),
        Position = UDim2.fromOffset(PADX + col * 23, PADY + row * 23),
        BackgroundColor3 = Color3.fromRGB(40, 37, 50),
        BorderSizePixel = 0,
        Font = Enum.Font.GothamBold,
        TextSize = 11,
        TextColor3 = Color3.fromRGB(200, 195, 215),
        Text = label,
        AutoButtonColor = false,
    }, main)
    mk("UICorner", {CornerRadius = UDim.new(0, 5)}, b)

    b.InputBegan:Connect(function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1
        or i.UserInputType == Enum.UserInputType.Touch then
            S.keys[key] = true
            b.BackgroundColor3 = Color3.fromRGB(255, 123, 176)
        end
    end)
    local function up()
        S.keys[key] = false
        b.BackgroundColor3 = Color3.fromRGB(40, 37, 50)
    end
    b.InputEnded:Connect(up)
    b.MouseLeave:Connect(up)
    return b
end

padBtn(1, 0, "^", "fwd")
padBtn(0, 1, "<", "left")
padBtn(2, 1, ">", "right")
padBtn(1, 2, "v", "back")

local upBtn = mk("TextButton", {
    Size = UDim2.fromOffset(60, 30),
    Position = UDim2.fromOffset(112, 134),
    BackgroundColor3 = Color3.fromRGB(40, 37, 50),
    BorderSizePixel = 0,
    Font = Enum.Font.GothamBold,
    TextSize = 10,
    TextColor3 = Color3.fromRGB(200, 195, 215),
    Text = "UP",
    AutoButtonColor = false,
}, main)
mk("UICorner", {CornerRadius = UDim.new(0, 5)}, upBtn)

local dnBtn = mk("TextButton", {
    Size = UDim2.fromOffset(60, 30),
    Position = UDim2.fromOffset(112, 170),
    BackgroundColor3 = Color3.fromRGB(40, 37, 50),
    BorderSizePixel = 0,
    Font = Enum.Font.GothamBold,
    TextSize = 10,
    TextColor3 = Color3.fromRGB(200, 195, 215),
    Text = "DOWN",
    AutoButtonColor = false,
}, main)
mk("UICorner", {CornerRadius = UDim.new(0, 5)}, dnBtn)

for _, pair in ipairs({{upBtn, "up"}, {dnBtn, "down"}}) do
    local b, key = pair[1], pair[2]
    b.InputBegan:Connect(function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1
        or i.UserInputType == Enum.UserInputType.Touch then
            S.keys[key] = true
            b.BackgroundColor3 = Color3.fromRGB(255, 123, 176)
        end
    end)
    local function up() S.keys[key] = false; b.BackgroundColor3 = Color3.fromRGB(40, 37, 50) end
    b.InputEnded:Connect(up)
    b.MouseLeave:Connect(up)
end

updateUI = function()
    if S.on then
        btn.Text = "FLY: ON"
        btn.BackgroundColor3 = Color3.fromRGB(255, 123, 176)
        btn.TextColor3 = Color3.fromRGB(25, 20, 28)
    else
        btn.Text = "FLY: OFF"
        btn.BackgroundColor3 = Color3.fromRGB(40, 37, 50)
        btn.TextColor3 = Color3.fromRGB(200, 195, 215)
    end
    valLbl.Text = tostring(S.speed)
    fill.Size = UDim2.fromScale((S.speed - 10) / 190, 1)
    kb.Text = "Toggle key: " .. S.key.Name
end

btn.MouseButton1Click:Connect(function() setOn(not S.on) end)

--==================== INPUT ====================

S.conns.began = UIS.InputBegan:Connect(function(i, gp)
    if gp or UIS:GetFocusedTextBox() then return end
    if i.KeyCode == S.key then setOn(not S.on) return end
    local m = ({
        [Enum.KeyCode.W] = "fwd", [Enum.KeyCode.S] = "back",
        [Enum.KeyCode.A] = "left", [Enum.KeyCode.D] = "right",
        [Enum.KeyCode.Space] = "up", [Enum.KeyCode.LeftControl] = "down",
    })[i.KeyCode]
    if m then S.keys[m] = true end
end)

S.conns.ended = UIS.InputEnded:Connect(function(i)
    local m = ({
        [Enum.KeyCode.W] = "fwd", [Enum.KeyCode.S] = "back",
        [Enum.KeyCode.A] = "left", [Enum.KeyCode.D] = "right",
        [Enum.KeyCode.Space] = "up", [Enum.KeyCode.LeftControl] = "down",
    })[i.KeyCode]
    if m then S.keys[m] = false end
end)

-- keybind capture
local capturing = false
kb.MouseButton1Click:Connect(function()
    capturing = true
    kb.Text = "press a key..."
end)

S.conns.capture = UIS.InputBegan:Connect(function(i)
    if not capturing then return end
    if i.UserInputType ~= Enum.UserInputType.Keyboard then return end
    S.key = i.KeyCode
    capturing = false
    updateUI()
end)

--==================== DRAG + SLIDER ====================

bar.InputBegan:Connect(function(i)
    if i.UserInputType == Enum.UserInputType.MouseButton1
    or i.UserInputType == Enum.UserInputType.Touch then
        S.drag = true
    end
end)

track.InputBegan:Connect(function(i)
    if i.UserInputType == Enum.UserInputType.MouseButton1
    or i.UserInputType == Enum.UserInputType.Touch then
        S.sdrag = true
    end
end)

S.conns.changed = UIS.InputChanged:Connect(function(i)
    if i.UserInputType == Enum.UserInputType.MouseMovement
    or i.UserInputType == Enum.UserInputType.Touch then
        local pos = i.Position

        if S.drag then
            local off = main.Parent.AbsoluteSize
            main.Position = UDim2.fromOffset(
                math.clamp(pos.X, 0, off.X - main.AbsoluteSize.X),
                math.clamp(pos.Y, 0, off.Y - main.AbsoluteSize.Y)
            )
        end

        if S.sdrag then
            local rel = (pos.X - track.AbsolutePosition.X) / track.AbsoluteSize.X
            S.speed = math.clamp(math.floor(10 + rel * 190), 10, 200)
            updateUI()
        end
    end
end)

S.conns.up = UIS.InputEnded:Connect(function(i)
    if i.UserInputType == Enum.UserInputType.MouseButton1
    or i.UserInputType == Enum.UserInputType.Touch then
        S.drag, S.sdrag = false, false
    end
end)

--==================== RESPAWN GUARD ====================

S.conns.char = LP.CharacterAdded:Connect(function()
    setOn(false)
    task.wait(0.5)
end)

--==================== CLEANUP ====================

_G.__SakuraFly = {
    destroy = function()
        setOn(false)
        for _, c in pairs(S.conns) do
            if typeof(c) == "RBXScriptConnection" then pcall(function() c:Disconnect() end) end
        end
        if gui then gui:Destroy() end
        _G.__SakuraFly = nil
    end
}

updateUI()
