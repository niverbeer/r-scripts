--=====================================================================
--  SAKURA STAND | SAFE FLY + GUI  (v2 - camera-facing)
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
    face   = true,
    anim   = false,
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

--==================== POSE ANIM ====================

local fallTrack

local function stopFall()
    if fallTrack then
        pcall(function() fallTrack:Stop() end)
        fallTrack = nil
    end
end

local function playFall()
    stopFall()
    local h = hum()
    local an = h and h:FindFirstChildOfClass("Animator")
    if not an then return end
    local a = Instance.new("Animation")
    a.AnimationId = "rbxassetid://507767714"
    local ok, t = pcall(function() return an:LoadAnimation(a) end)
    if ok and t then
        t:Play()
        fallTrack = t
    end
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

    local pos = r.Position
    if dir.Magnitude > 0 then
        pos += dir.Unit * S.speed * dt
    end

    if S.face then
        local look = Cam.CFrame.LookVector
        local flat = Vector3.new(look.X, 0, look.Z)
        if flat.Magnitude > 0.001 then
            r.CFrame = CFrame.lookAt(pos, pos + flat.Unit)
        else
            r.CFrame = CFrame.new(pos) * r.CFrame.Rotation
        end
    else
        r.CFrame = CFrame.new(pos) * r.CFrame.Rotation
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
        if S.anim then playFall() end
    else
        S.on = false
        if S.conns.loop then
            S.conns.loop:Disconnect()
            S.conns.loop = nil
        end
        stopFall()
        for k in pairs(S.keys) do S.keys[k] = false end
        if r and h then
            h.PlatformStand = false
            r.AssemblyLinearVelocity = Vector3.zero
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
    Size = UDim2.fromOffset(210, 240),
    Position = UDim2.new(0.5, 0, 0.12, 0),
    AnchorPoint = Vector2.new(0.5, 0),
    BackgroundColor3 = Color3.fromRGB(20, 19, 26),
    BorderSizePixel = 0,
}, gui)
mk("UICorner", {CornerRadius = UDim.new(0, 8)}, main)
mk("UIStroke", {Color = Color3.fromRGB(46, 42, 56), Thickness = 1}, main)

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

mk("TextLabel", {
    Size = UDim2.fromOffset(90, 14),
    Position = UDim2.fromOffset(12, 74),
    BackgroundTransparency = 1,
   
