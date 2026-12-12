--=====================================================================
--  NICKS-ESPADA  |  SAKURA STAND FLY + TP
--  Client-side. Press F (or tap FLY) to toggle fly.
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
    tab    = "fly",
    keys   = {fwd=false, back=false, left=false, right=false, up=false, down=false},
    conns  = {},
    drag   = false,
    sdrag  = false,
    ents   = {},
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

--==================== TELEPORT ====================

local function resolvePos(obj)
    if not obj then return nil end
    if obj:IsA("BasePart") then return obj.Position end
    local pp = obj.PrimaryPart
    if pp then return pp.Position end
    local h = obj:FindFirstChildOfClass("Humanoid")
    if h then
        local hrp = obj:FindFirstChild("HumanoidRootPart")
        if hrp then return hrp.Position end
    end
    local p = obj:FindFirstChildWhichIsA("BasePart", true)
    return p and p.Position or nil
end

local function tpTo(pos)
    local r = root()
    if not r or not pos then return end
    local target = pos + Vector3.new(2, 3, 2)
    r.AssemblyLinearVelocity = Vector3.zero
    r.CFrame = CFrame.new(target)
    task.delay(0.1, function()
        local r2 = root()
        if r2 then r2.AssemblyLinearVelocity = Vector3.zero end
    end)
end

local function collect()
    local out = {}
    for _, pl in ipairs(Players:GetPlayers()) do
        if pl ~= LP and pl.Character then
            local hrp = pl.Character:FindFirstChild("HumanoidRootPart")
            if hrp then
                table.insert(out, {name = pl.Name, obj = hrp, tag = "P"})
            end
        end
    end
    for _, d in ipairs(workspace:GetDescendants()) do
        if #out > 600 then break end
        if d:IsA("Model") and d ~= LP.Character and not d:FindFirstAncestorOfClass("Model") then
            local ok = d.PrimaryPart or d:FindFirstChildOfClass("Humanoid")
            if ok then
                table.insert(out, {name = d.Name, obj = d, tag = "E"})
            end
        end
    end
    table.sort(out, function(a, b)
        if a.tag ~= b.tag then return a.tag == "P" end
        return a.name:lower() < b.name:lower()
    end)
    S.ents = out
end

--==================== GUI ====================

local function mk(cls, props, parent)
    local o = Instance.new(cls)
    for k, val in pairs(props) do o[k] = val end
    o.Parent = parent
    return o
end

local gui = mk("ScreenGui", {
    Name = "NicksEspada",
    ResetOnSpawn = false,
    IgnoreGuiInset = true,
    ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
}, LP:WaitForChild("PlayerGui"))
S.gui = gui

local main = mk("Frame", {
    Size = UDim2.fromOffset(230, 352),
    Position = UDim2.new(0.5, 0, 0.10, 0),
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
    Text = "nicks-espada",
}, bar)

-- tabs
local tabRow = mk("Frame", {
    Size = UDim2.new(1, -12, 0, 24),
    Position = UDim2.fromOffset(6, 32),
    BackgroundTransparency = 1,
}, main)
mk("UIListLayout", {
    FillDirection = Enum.FillDirection.Horizontal,
    Padding = UDim.new(0, 6),
    SortOrder = Enum.SortOrder.LayoutOrder,
}, tabRow)

local function tabBtn(order, label, id)
    local b = mk("TextButton", {
        Size = UDim2.fromOffset(106, 24),
        LayoutOrder = order,
        BackgroundColor3 = Color3.fromRGB(33, 31, 43),
        BorderSizePixel = 0,
        Font = Enum.Font.GothamBold,
        TextSize = 11,
        TextColor3 = Color3.fromRGB(150, 145, 165),
        Text = label,
        AutoButtonColor = false,
    }, tabRow)
    mk("UICorner", {CornerRadius = UDim.new(0, 6)}, b)
    b.MouseButton1Click:Connect(function()
        S.tab = id
        if id == "tp" then collect(); refreshList() end
        updateUI()
    end)
    return b
end

local flyTab = tabBtn(1, "FLY", "fly")
local tpTab  = tabBtn(2, "TP", "tp")

--==================== FLY PAGE ====================

local flyPage = mk("Frame", {
    Size = UDim2.new(1, -12, 1, -68),
    Position = UDim2.fromOffset(6, 62),
    BackgroundTransparency = 1,
}, main)

local btn = mk("TextButton", {
    Size = UDim2.fromOffset(218, 30),
    Position = UDim2.fromOffset(0, 0),
    BackgroundColor3 = Color3.fromRGB(40, 37, 50),
    BorderSizePixel = 0,
    Font = Enum.Font.GothamBold,
    TextSize = 12,
    TextColor3 = Color3.fromRGB(200, 195, 215),
    Text = "FLY: OFF",
    AutoButtonColor = false,
}, flyPage)
mk("UICorner", {CornerRadius = UDim.new(0, 6)}, btn)

mk("TextLabel", {
    Size = UDim2.fromOffset(90, 14),
    Position = UDim2.fromOffset(0, 40),
    BackgroundTransparency = 1,
    Font = Enum.Font.Gotham,
    TextSize = 10,
    TextXAlignment = Enum.TextXAlignment.Left,
    TextColor3 = Color3.fromRGB(130, 125, 145),
    Text = "SPEED",
}, flyPage)

local valLbl = mk("TextLabel", {
    Size = UDim2.fromOffset(90, 14),
    Position = UDim2.fromOffset(128, 40),
    BackgroundTransparency = 1,
    Font = Enum.Font.GothamBold,
    TextSize = 10,
    TextXAlignment = Enum.TextXAlignment.Right,
    TextColor3 = Color3.fromRGB(255, 123, 176),
    Text = "70",
}, flyPage)

local track = mk("Frame", {
    Size = UDim2.fromOffset(218, 6),
    Position = UDim2.fromOffset(0, 56),
    BackgroundColor3 = Color3.fromRGB(40, 37, 50),
    BorderSizePixel = 0,
}, flyPage)
mk("UICorner", {CornerRadius = UDim.new(0, 3)}, track)

local fill = mk("Frame", {
    Size = UDim2.fromScale((S.speed - 10) / 190, 1),
    BackgroundColor3 = Color3.fromRGB(255, 123, 176),
    BorderSizePixel = 0,
}, track)
mk("UICorner", {CornerRadius = UDim.new(0, 3)}, fill)

local kb = mk("TextButton", {
    Size = UDim2.fromOffset(218, 22),
    Position = UDim2.fromOffset(0, 70),
    BackgroundColor3 = Color3.fromRGB(33, 31, 43),
    BorderSizePixel = 0,
    Font = Enum.Font.Gotham,
    TextSize = 10,
    TextColor3 = Color3.fromRGB(160, 155, 175),
    Text = "Toggle key: F",
    AutoButtonColor = false,
}, flyPage)
mk("UICorner", {CornerRadius = UDim.new(0, 6)}, kb)

local function smallToggle(x, label)
    local b = mk("TextButton", {
        Size = UDim2.fromOffset(106, 22),
        Position = UDim2.fromOffset(x, 98),
        BackgroundColor3 = Color3.fromRGB(33, 31, 43),
        BorderSizePixel = 0,
        Font = Enum.Font.Gotham,
        TextSize = 10,
        TextColor3 = Color3.fromRGB(160, 155, 175),
        Text = label,
        AutoButtonColor = false,
    }, flyPage)
    mk("UICorner", {CornerRadius = UDim.new(0, 6)}, b)
    return b
end

local faceBtn = smallToggle(0,   "Face cam: ON")
local animBtn = smallToggle(112, "Pose: OFF")

local PADX, PADY = 22, 128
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
    }, flyPage)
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
    Position = UDim2.fromOffset(112, 128),
    BackgroundColor3 = Color3.fromRGB(40, 37, 50),
    BorderSizePixel = 0,
    Font = Enum.Font.GothamBold,
    TextSize = 10,
    TextColor3 = Color3.fromRGB(200, 195, 215),
    Text = "UP",
    AutoButtonColor = false,
}, flyPage)
mk("UICorner", {CornerRadius = UDim.new(0, 5)}, upBtn)

local dnBtn = mk("TextButton", {
    Size = UDim2.fromOffset(60, 30),
    Position = UDim2.fromOffset(112, 164),
    BackgroundColor3 = Color3.fromRGB(40, 37, 50),
    BorderSizePixel = 0,
    Font = Enum.Font.GothamBold,
    TextSize = 10,
    TextColor3 = Color3.fromRGB(200, 195, 215),
    Text = "DOWN",
    AutoButtonColor = false,
}, flyPage)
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

--==================== TP PAGE ====================

local tpPage = mk("Frame", {
    Size = UDim2.new(1, -12, 1, -68),
    Position = UDim2.fromOffset(6, 62),
    BackgroundTransparency = 1,
    Visible = false,
}, main)

local search = mk("TextBox", {
    Size = UDim2.fromOffset(160, 24),
    Position = UDim2.fromOffset(0, 0),
    BackgroundColor3 = Color3.fromRGB(33, 31, 43),
    BorderSizePixel = 0,
    Font = Enum.Font.Gotham,
    TextSize = 11,
    PlaceholderText = "search...",
    PlaceholderColor3 = Color3.fromRGB(110, 105, 125),
    TextColor3 = Color3.fromRGB(220, 215, 230),
    Text = "",
    ClearTextOnFocus = false,
}, tpPage)
mk("UICorner", {CornerRadius = UDim.new(0, 6)}, search)

local refresh = mk("TextButton", {
    Size = UDim2.fromOffset(52, 24),
    Position = UDim2.fromOffset(166, 0),
    BackgroundColor3 = Color3.fromRGB(33, 31, 43),
    BorderSizePixel = 0,
    Font = Enum.Font.GothamBold,
    TextSize = 10,
    TextColor3 = Color3.fromRGB(160, 155, 175),
    Text = "RESCAN",
    AutoButtonColor = false,
}, tpPage)
mk("UICorner", {CornerRadius = UDim.new(0, 6)}, refresh)

local countLbl = mk("TextLabel", {
    Size = UDim2.fromOffset(218, 14),
    Position = UDim2.fromOffset(0, 28),
    BackgroundTransparency = 1,
    Font = Enum.Font.Gotham,
    TextSize = 9,
    TextXAlignment = Enum.TextXAlignment.Left,
    TextColor3 = Color3.fromRGB(110, 105, 125),
    Text = "0 entries",
}, tpPage)

local list = mk("ScrollingFrame", {
    Size = UDim2.fromOffset(218, 214),
    Position = UDim2.fromOffset(0, 44),
    BackgroundColor3 = Color3.fromRGB(26, 24, 33),
    BorderSizePixel = 0,
    ScrollBarThickness = 3,
    ScrollBarImageColor3 = Color3.fromRGB(255, 123, 176),
    CanvasSize = UDim2.new(),
    AutomaticCanvasSize = Enum.AutomaticSize.Y,
}, tpPage)
mk("UICorner", {CornerRadius = UDim.new(0, 6)}, list)
mk("UIListLayout", {Padding = UDim.new(0, 2), SortOrder = Enum.SortOrder.LayoutOrder}, list)
mk("UIPadding", {PaddingTop = UDim.new(0, 4), PaddingLeft = UDim.new(0, 4), PaddingRight = UDim.new(0, 4)}, list)

function refreshList()
    for _, c in ipairs(list:GetChildren()) do
        if c:IsA("TextButton") then c:Destroy() end
    end
    local q = search.Text:lower()
    local shown = 0
    for _, e in ipairs(S.ents) do
        if shown >= 120 then break end
        if q == "" or e.name:lower():find(q, 1, true) then
            shown += 1
            local row = mk("TextButton", {
                Size = UDim2.new(1, 0, 0, 22),
                LayoutOrder = shown,
                BackgroundColor3 = Color3.fromRGB(35, 33, 44),
                BorderSizePixel = 0,
                Font = Enum.Font.Gotham,
                TextSize = 10,
                TextXAlignment = Enum.TextXAlignment.Left,
                TextTruncate = Enum.TextTruncate.AtEnd,
                TextColor3 = e.tag == "P" and Color3.fromRGB(140, 200, 255) or Color3.fromRGB(205, 200, 215),
                Text = "  " .. e.name,
                AutoButtonColor = false,
            }, list)
            mk("UICorner", {CornerRadius = UDim.new(0, 4)}, row)
            mk("UIPadding", {PaddingLeft = UDim.new(0, 4)}, row)
            row.MouseButton1Click:Connect(function()
                local p = resolvePos(e.obj)
                if p then tpTo(p) end
            end)
        end
    end
    countLbl.Text = string.format("%d shown / %d found", shown, #S.ents)
end

search:GetPropertyChangedSignal("Text"):Connect(refreshList)
refresh.MouseButton1Click:Connect(function()
    collect()
    refreshList()
end)

--==================== UI STATE ====================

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

    faceBtn.Text = "Face cam: " .. (S.face and "ON" or "OFF")
    faceBtn.TextColor3 = S.face and Color3.fromRGB(255, 123, 176) or Color3.fromRGB(160, 155, 175)

    animBtn.Text = "Pose: " .. (S.anim and "ON" or "OFF")
    animBtn.TextColor3 = S.anim and Color3.fromRGB(255, 123, 176) or Color3.fromRGB(160, 155, 175)

    flyPage.Visible = S.tab == "fly"
    tpPage.Visible = S.tab == "tp"

    flyTab.BackgroundColor3 = S.tab == "fly" and Color3.fromRGB(255, 123, 176) or Color3.fromRGB(33, 31, 43)
    flyTab.TextColor3 = S.tab == "fly" and Color3.fromRGB(25, 20, 28) or Color3.fromRGB(150, 145, 165)
    tpTab.BackgroundColor3 = S.tab == "tp" and Color3.fromRGB(255, 123, 176) or Color3.fromRGB(33, 31, 43)
    tpTab.TextColor3 = S.tab == "tp" and Color3.fromRGB(25, 20, 28) or Color3.fromRGB(150, 145, 165)
end

btn.MouseButton1Click:Connect(function() setOn(not S.on) end)

faceBtn.MouseButton1Click:Connect(function()
    S.face = not S.face
    updateUI()
end)

animBtn.MouseButton1Click:Connect(function()
    S.anim = not S.anim
    if S.on then
        if S.anim then playFall() else stopFall() end
    end
    updateUI()
end)

--==================== INPUT ====================

local KEYMAP = {
    [Enum.KeyCode.W] = "fwd", [Enum.KeyCode.S] = "back",
    [Enum.KeyCode.A] = "left", [Enum.KeyCode.D] = "right",
    [Enum.KeyCode.Space] = "up", [Enum.KeyCode.LeftControl] = "down",
}

S.conns.began = UIS.InputBegan:Connect(function(i, gp)
    if gp or UIS:GetFocusedTextBox() then return end
    if i.KeyCode == S.key then setOn(not S.on) return end
    local m = KEYMAP[i.KeyCode]
    if m then S.keys[m] = true end
end)

S.conns.ended = UIS.InputEnded:Connect(function(i)
    local m = KEYMAP[i.KeyCode]
    if m then S.keys[m] = false end
end)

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
        stopFall()
        for _, c in pairs(S.conns) do
            if typeof(c) == "RBXScriptConnection" then pcall(function() c:Disconnect() end) end
        end
        if gui then gui:Destroy() end
        _G.__SakuraFly = nil
    end
}

updateUI()
