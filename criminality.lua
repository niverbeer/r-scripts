--=====================================================================
--  NICKS-ESPADA  |  SAKURA STAND FLY + TP + DIM + FARM
--  Client-side. Press F (or tap FLY) to toggle fly.
--=====================================================================

local Players  = game:GetService("Players")
local RunService = game:GetService("RunService")
local UIS      = game:GetService("UserInputService")
local Tween    = game:GetService("TweenService")
local TeleportService = game:GetService("TeleportService")

local LP  = Players.LocalPlayer
local Cam = workspace.CurrentCamera

if _G.__SakuraFly and _G.__SakuraFly.destroy then pcall(_G.__SakuraFly.destroy) end

local MAIN_PLACE = 8534845015

local S = {
    on     = false,
    speed  = 70,
    key    = Enum.KeyCode.F,
    face   = true,
    anim   = false,
    tab    = "fly",
    dead   = false,
    keys   = {fwd=false, back=false, left=false, right=false, up=false, down=false},
    conns  = {},
    drag   = false,
    sdrag  = false,
    fdrag  = false,
    ents   = {},
    newSet = {},
    saved  = {},
    places = {},
    dims   = {},
    boxes  = {},
    farmOn = false,
    farmed = 0,
    delay  = 0.35,
    prompt = true,
    hit    = false,
    nameCache = setmetatable({}, {__mode = "k"}),
}

local buildDims, refreshDims, refreshList, refreshFarm

local function hum()
    local c = LP.Character
    return c and c:FindFirstChildOfClass("Humanoid")
end

local function root()
    local c = LP.Character
    return c and c:FindFirstChild("HumanoidRootPart")
end

--==================== NAME RESOLUTION ====================

local GENERIC = {
    Dummy=true, Model=true, NPC=true, Entity=true, Humanoid=true,
    Character=true, Rig=true, Part=true, Object=true, Hitbox=true,
    RootPart=true, Torso=true, Mesh=true, Folder=true, Body=true,
}

local function clean(s)
    if type(s) ~= "string" then return nil end
    s = s:gsub("<[^>]->", ""):gsub("%s+", " ")
    s = s:gsub("^%s+", ""):gsub("%s+$", "")
    if s == "" or #s > 44 then return nil end
    if s:match("^%d+$") then return nil end
    return s
end

local function guiText(node)
    for _, x in ipairs(node:GetDescendants()) do
        if x:IsA("TextLabel") then
            local t = clean(x.Text)
            if t then return t end
        end
    end
end

local function displayName(d)
    local cached = S.nameCache[d]
    if cached then return cached end
    local out
    for _, attr in ipairs({"DisplayName", "Name", "NPCName", "Title", "EntityName"}) do
        local ok, v = pcall(function() return d:GetAttribute(attr) end)
        if ok then
            local t = clean(v)
            if t then out = t break end
        end
    end
    if not out then
        for _, c in ipairs(d:GetChildren()) do
            if c:IsA("StringValue") and c.Value ~= ""
            and (c.Name == "Name" or c.Name == "DisplayName" or c.Name == "NPCName") then
                out = clean(c.Value)
                if out then break end
            end
        end
    end
    if not out then
        for _, c in ipairs(d:GetDescendants()) do
            if c:IsA("BillboardGui") or c:IsA("SurfaceGui") then
                local t = guiText(c)
                if t then out = t break end
            end
        end
    end
    if not out then
        local h = d:FindFirstChildOfClass("Humanoid")
        if h then out = clean(h.DisplayName) end
    end
    if not out and not GENERIC[d.Name] and #d.Name > 2 then out = clean(d.Name) end
    if not out then
        local p = d.Parent
        if p and p ~= workspace and not GENERIC[p.Name] then
            out = clean(d.Name .. " · " .. p.Name)
        end
    end
    out = out or d.Name
    S.nameCache[d] = out
    return out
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

local function joinPlace(id)
    id = tonumber(id)
    if not id or game.PlaceId == id then return end
    setOn(false)
    local ok = pcall(function() TeleportService:TeleportAsync(id, {LP}) end)
    if not ok then pcall(function() TeleportService:Teleport(id, LP) end) end
end

--==================== FARM ====================

local BOX_KEYS = {
    "box", "crate", "chest", "gift", "present",
    "parcel", "loot", "bag", "case",
}

local function findBoxes()
    local out, claimed = {}, {}
    for _, d in ipairs(workspace:GetDescendants()) do
        if #out >= 60 then break end
        if (d:IsA("BasePart") or d:IsA("Model"))
        and not (LP.Character and d:IsDescendantOf(LP.Character)) then
            local n = d.Name:lower()
            local hit = false
            for _, k in ipairs(BOX_KEYS) do
                if n:find(k, 1, true) then hit = true break end
            end
            if hit then
                local skip = false
                local a = d.Parent
                while a and a ~= workspace do
                    if claimed[a] then skip = true break end
                    a = a.Parent
                end
                if not skip then
                    local pos = resolvePos(d)
                    if pos then
                        claimed[d] = true
                        table.insert(out, {name = d.Name, obj = d, pos = pos})
                    end
                end
            end
        end
    end
    local r = root()
    if r then
        local p = r.Position
        table.sort(out, function(a, b)
            return (a.pos - p).Magnitude < (b.pos - p).Magnitude
        end)
    end
    return out
end

local function takeBox(b)
    local r = root()
    if not r then return end
    r.AssemblyLinearVelocity = Vector3.zero
    r.CFrame = CFrame.new(b.pos + Vector3.new(0, 2, 0))
    S.farmed += 1

    if S.prompt and fireproximityprompt then
        local p = b.obj:FindFirstChildWhichIsA("ProximityPrompt", true)
        if p then pcall(fireproximityprompt, p) end
    end

    local cd = b.obj:FindFirstChildWhichIsA("ClickDetector", true)
    if cd and fireclickdetector then pcall(fireclickdetector, cd) end

    if S.hit then
        local c = LP.Character
        local tool = c and c:FindFirstChildOfClass("Tool")
        if tool then pcall(function() tool:Activate() end) end
    end
end

local function setFarm(v)
    if v == S.farmOn then return end
    S.farmOn = v
    if v then
        setOn(false)
        task.spawn(function()
            while S.farmOn and not S.dead do
                local boxes = findBoxes()
                S.boxes = boxes
                refreshFarm()
                local r = root()
                for _, b in ipairs(boxes) do
                    if not S.farmOn or S.dead then break end
                    if b.obj.Parent and r and r.Parent then
                        if (b.pos - r.Position).Magnitude > 6 then
                            takeBox(b)
                        end
                        task.wait(S.delay)
                    end
                end
                task.wait(0.6)
            end
        end)
    end
    updateUI()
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

local toasts = mk("Frame", {
    Size = UDim2.fromOffset(240, 200),
    Position = UDim2.new(1, -16, 1, -16),
    AnchorPoint = Vector2.new(1, 1),
    BackgroundTransparency = 1,
}, gui)
mk("UIListLayout", {
    VerticalAlignment = Enum.VerticalAlignment.Bottom,
    Padding = UDim.new(0, 6),
    SortOrder = Enum.SortOrder.LayoutOrder,
}, toasts)

local function notify(name)
    while #toasts:GetChildren() > 4 do
        for _, c in ipairs(toasts:GetChildren()) do
            if c:IsA("Frame") then c:Destroy() break end
        end
    end
    local t = mk("Frame", {
        Size = UDim2.fromOffset(240, 32),
        BackgroundColor3 = Color3.fromRGB(24, 22, 30),
        BorderSizePixel = 0,
    }, toasts)
    mk("UICorner", {CornerRadius = UDim.new(0, 6)}, t)
    mk("UIStroke", {Color = Color3.fromRGB(255, 123, 176), Thickness = 1}, t)
    mk("Frame", {
        Size = UDim2.fromOffset(3, 32),
        BackgroundColor3 = Color3.fromRGB(255, 123, 176),
        BorderSizePixel = 0,
    }, t)
    local lbl = mk("TextLabel", {
        Size = UDim2.new(1, -16, 1, 0),
        Position = UDim2.fromOffset(10, 0),
        BackgroundTransparency = 1,
        Font = Enum.Font.Gotham,
        TextSize = 10,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextTruncate = Enum.TextTruncate.AtEnd,
        TextColor3 = Color3.fromRGB(235, 230, 245),
        Text = "NEW: " .. name,
    }, t)
    task.delay(4.2, function()
        if t and t.Parent then
            Tween:Create(t, TweenInfo.new(0.4), {BackgroundTransparency = 1}):Play()
            Tween:Create(lbl, TweenInfo.new(0.4), {TextTransparency = 1}):Play()
            task.wait(0.45)
            t:Destroy()
        end
    end)
end

local main = mk("Frame", {
    Size = UDim2.fromOffset(240, 366),
    Position = UDim2.new(0.5, 0, 0.08, 0),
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

local flyTab, tpTab, dimTab, farmTab

local function tabBtn(order, label, id)
    local b = mk("TextButton", {
        Size = UDim2.fromOffset(52, 24),
        LayoutOrder = order,
        BackgroundColor3 = Color3.fromRGB(33, 31, 43),
        BorderSizePixel = 0,
        Font = Enum.Font.GothamBold,
        TextSize = 9,
        TextColor3 = Color3.fromRGB(150, 145, 165),
        Text = label,
        AutoButtonColor = false,
    }, tabRow)
    mk("UICorner", {CornerRadius = UDim.new(0, 6)}, b)
    b.MouseButton1Click:Connect(function()
        S.tab = id
        if id == "tp" then
            S.newSet = {}
            refreshList()
        elseif id == "dim" then
            pcall(buildDims)
            refreshDims()
        elseif id == "farm" then
            refreshFarm()
        end
        updateUI()
    end)
    return b
end

flyTab  = tabBtn(1, "FLY", "fly")
tpTab   = tabBtn(2, "TP", "tp")
dimTab  = tabBtn(3, "DIM", "dim")
farmTab = tabBtn(4, "FARM", "farm")

--==================== FLY PAGE ====================

local flyPage = mk("Frame", {
    Size = UDim2.new(1, -12, 1, -68),
    Position = UDim2.fromOffset(6, 62),
    BackgroundTransparency = 1,
}, main)

local btn = mk("TextButton", {
    Size = UDim2.fromOffset(228, 30),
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
    Position = UDim2.fromOffset(138, 40),
    BackgroundTransparency = 1,
    Font = Enum.Font.GothamBold,
    TextSize = 10,
    TextXAlignment = Enum.TextXAlignment.Right,
    TextColor3 = Color3.fromRGB(255, 123, 176),
    Text = "70",
}, flyPage)

local track = mk("Frame", {
    Size = UDim2.fromOffset(228, 6),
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
    Size = UDim2.fromOffset(228, 22),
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

local function smallToggle(parent, x, y, w, label)
    local b = mk("TextButton", {
        Size = UDim2.fromOffset(w, 22),
        Position = UDim2.fromOffset(x, y),
        BackgroundColor3 = Color3.fromRGB(33, 31, 43),
        BorderSizePixel = 0,
        Font = Enum.Font.Gotham,
        TextSize = 10,
        TextColor3 = Color3.fromRGB(160, 155, 175),
        Text = label,
        AutoButtonColor = false,
    }, parent)
    mk("UICorner", {CornerRadius = UDim.new(0, 6)}, b)
    return b
end

local faceBtn = smallToggle(flyPage, 0, 98, 110, "Face cam: ON")
local animBtn = smallToggle(flyPage, 118, 98, 110, "Pose: OFF")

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
    local function up() S.keys[key] = false; b.BackgroundColor3 = Color3.fromRGB(40, 37, 50) end
    b.InputEnded:Connect(up)
    b.MouseLeave:Connect(up)
end

padBtn(1, 0, "^", "fwd")
padBtn(0, 1, "<", "left")
padBtn(2, 1, ">", "right")
padBtn(1, 2, "v", "back")

local upBtn = mk("TextButton", {
    Size = UDim2.fromOffset(60, 30),
    Position = UDim2.fromOffset(118, 128),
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
    Position = UDim2.fromOffset(118, 164),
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

local function makeSearch(parent, x, w)
    local box = mk("TextBox", {
        Size = UDim2.fromOffset(w, 24),
        Position = UDim2.fromOffset(x, 0),
        BackgroundColor3 = Color3.fromRGB(33, 31, 43),
        BorderSizePixel = 0,
        Font = Enum.Font.Gotham,
        TextSize = 11,
        PlaceholderText = "search...",
        PlaceholderColor3 = Color3.fromRGB(110, 105, 125),
        TextColor3 = Color3.fromRGB(220, 215, 230),
        Text = "",
        ClearTextOnFocus = false,
    }, parent)
    mk("UICorner", {CornerRadius = UDim.new(0, 6)}, box)
    return box
end

local search = makeSearch(tpPage, 0, 148)

local rescan = mk("TextButton", {
    Size = UDim2.fromOffset(74, 24),
    Position = UDim2.fromOffset(154, 0),
    BackgroundColor3 = Color3.fromRGB(33, 31, 43),
    BorderSizePixel = 0,
    Font = Enum.Font.GothamBold,
    TextSize = 10,
    TextColor3 = Color3.fromRGB(160, 155, 175),
    Text = "RESCAN",
    AutoButtonColor = false,
}, tpPage)
mk("UICorner", {CornerRadius = UDim.new(0, 6)}, rescan)

local countLbl = mk("TextLabel", {
    Size = UDim2.fromOffset(228, 14),
    Position = UDim2.fromOffset(0, 28),
    BackgroundTransparency = 1,
    Font = Enum.Font.Gotham,
    TextSize = 9,
    TextXAlignment = Enum.TextXAlignment.Left,
    TextColor3 = Color3.fromRGB(110, 105, 125),
    Text = "scanning...",
}, tpPage)

local list = mk("ScrollingFrame", {
    Size = UDim2.fromOffset(228, 230),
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

local prev = {}
local firstScan = true

local function collect()
    local out = {}
    local seen = {}
    local function add(name, obj, tag)
        local n = name
        if seen[name] then
            seen[name] += 1
            n = name .. " #" .. seen[name]
        else
            seen[name] = 1
        end
        table.insert(out, {name = n, obj = obj, tag = tag})
    end
    for _, pl in ipairs(Players:GetPlayers()) do
        if pl ~= LP and pl.Character then
            local hrp = pl.Character:FindFirstChild("HumanoidRootPart")
            if hrp then add(pl.DisplayName ~= "" and pl.DisplayName or pl.Name, hrp, "P") end
        end
    end
    for _, d in ipairs(workspace:GetDescendants()) do
        if #out > 600 then break end
        if d:IsA("Model") and d ~= LP.Character and not d:FindFirstAncestorOfClass("Model") then
            if d:FindFirstChildOfClass("Humanoid") or d.PrimaryPart then
                add(displayName(d), d, "E")
            end
        end
    end
    table.sort(out, function(a, b)
        if a.tag ~= b.tag then return a.tag == "P" end
        return a.name:lower() < b.name:lower()
    end)
    return out
end

local function scan()
    local out = collect()
    S.ents = out
    local names = {}
    for _, e in ipairs(out) do names[e.name] = true end
    if not firstScan then
        local added = 0
        for n in pairs(names) do
            if not prev[n] and added < 5 then
                added += 1
                S.newSet[n] = os.clock() + 20
                notify(n)
            end
        end
    end
    prev = names
    firstScan = false
    if S.tab == "tp" then refreshList() end
end

refreshList = function()
    for _, c in ipairs(list:GetChildren()) do
        if c:IsA("TextButton") then c:Destroy() end
    end
    local q = search.Text:lower()
    local shown = 0
    for _, e in ipairs(S.ents) do
        if shown >= 120 then break end
        if q == "" or e.name:lower():find(q, 1, true) then
            shown += 1
            local fresh = S.newSet[e.name] and S.newSet[e.name] > os.clock()
            local row = mk("TextButton", {
                Size = UDim2.new(1, 0, 0, 22),
                LayoutOrder = shown,
                BackgroundColor3 = fresh and Color3.fromRGB(48, 32, 44) or Color3.fromRGB(35, 33, 44),
                BorderSizePixel = 0,
                Font = Enum.Font.Gotham,
                TextSize = 10,
                TextXAlignment = Enum.TextXAlignment.Left,
                TextTruncate = Enum.TextTruncate.AtEnd,
                TextColor3 = fresh and Color3.fromRGB(255, 150, 195)
                    or (e.tag == "P" and Color3.fromRGB(140, 200, 255) or Color3.fromRGB(205, 200, 215)),
                Text = (fresh and "NEW  " or "  ") .. e.name,
                AutoButtonColor = false,
            }, list)
            mk("UICorner", {CornerRadius = UDim.new(0, 4)}, row)
            row.MouseButton1Click:Connect(function()
                local p = resolvePos(e.obj)
                if p then tpTo(p) end
            end)
        end
    end
    countLbl.Text = string.format("%d shown / %d found  |  auto 5s", shown, #S.ents)
end

search:GetPropertyChangedSignal("Text"):Connect(function()
    if S.tab == "tp" then refreshList() end
end)

rescan.MouseButton1Click:Connect(function()
    S.nameCache = setmetatable({}, {__mode = "k"})
    scan()
    refreshList()
end)

--==================== DIM PAGE ====================

local dimPage = mk("Frame", {
    Size = UDim2.new(1, -12, 1, -68),
    Position = UDim2.fromOffset(6, 62),
    BackgroundTransparency = 1,
    Visible = false,
}, main)

local dimSearch = makeSearch(dimPage, 0, 104)

local savePos = mk("TextButton", {
    Size = UDim2.fromOffset(58, 24),
    Position = UDim2.fromOffset(110, 0),
    BackgroundColor3 = Color3.fromRGB(33, 31, 43),
    BorderSizePixel = 0,
    Font = Enum.Font.GothamBold,
    TextSize = 9,
    TextColor3 = Color3.fromRGB(255, 123, 176),
    Text = "SAVE POS",
    AutoButtonColor = false,
}, dimPage)
mk("UICorner", {CornerRadius = UDim.new(0, 6)}, savePos)

local savePlace = mk("TextButton", {
    Size = UDim2.fromOffset(58, 24),
    Position = UDim2.fromOffset(170, 0),
    BackgroundColor3 = Color3.fromRGB(33, 31, 43),
    BorderSizePixel = 0,
    Font = Enum.Font.GothamBold,
    TextSize = 9,
    TextColor3 = Color3.fromRGB(190, 150, 255),
    Text = "SAVE DIM",
    AutoButtonColor = false,
}, dimPage)
mk("UICorner", {CornerRadius = UDim.new(0, 6)}, savePlace)

local dimCount = mk("TextLabel", {
    Size = UDim2.fromOffset(228, 14),
    Position = UDim2.fromOffset(0, 28),
    BackgroundTransparency = 1,
    Font = Enum.Font.Gotham,
    TextSize = 9,
    TextXAlignment = Enum.TextXAlignment.Left,
    TextColor3 = Color3.fromRGB(110, 105, 125),
    Text = "0 locations",
}, dimPage)

local dimList = mk("ScrollingFrame", {
    Size = UDim2.fromOffset(228, 230),
    Position = UDim2.fromOffset(0, 44),
    BackgroundColor3 = Color3.fromRGB(26, 24, 33),
    BorderSizePixel = 0,
    ScrollBarThickness = 3,
    ScrollBarImageColor3 = Color3.fromRGB(255, 123, 176),
    CanvasSize = UDim2.new(),
    AutomaticCanvasSize = Enum.AutomaticSize.Y,
}, dimPage)
mk("UICorner", {CornerRadius = UDim.new(0, 6)}, dimList)
mk("UIListLayout", {Padding = UDim.new(0, 2), SortOrder = Enum.SortOrder.LayoutOrder}, dimList)
mk("UIPadding", {PaddingTop = UDim.new(0, 4), PaddingLeft = UDim.new(0, 4), PaddingRight = UDim.new(0, 4)}, dimList)

local PLACES = {
    {name = "Hueco Mundo", id = 84838919023953},
    {name = "Main Map (leave dim)", id = MAIN_PLACE},
}

local DIM_NAMES = {
    "Hueco Mundo", "Las Noches", "Wall Eyes", "Forgotten Sanctuary",
    "Red Mist", "Depths", "The Pit", "Ruined City",
    "Highest Peak", "Hall of Heroes", "Forgotten Groves", "Abandoned Shrine",
    "Urahara", "Soul Society", "Seireitei", "Karakura",
    "Battlefield", "Skateboard Park", "Guild Building", "Dark Alley",
    "Back Alley", "Laboratory", "Side Park", "Library", "Forest",
    "Altar", "Basketball Court", "Cave", "BBQ3", "Shop", "Park",
}

local PORTAL_KEYS = {"portal", "teleport", "gate", "pad", "door", "waypoint", "sigil"}

local DIM_SET = {}
for _, n in ipairs(DIM_NAMES) do
    DIM_SET[n:lower():gsub("%s", "")] = n
end

local function norm(s)
    return (s:lower():gsub("%s", ""))
end

local function pathOf(d)
    local parts, a, depth = {}, d, 0
    while a and a ~= workspace and depth < 8 do
        table.insert(parts, a.Name)
        a = a.Parent
        depth += 1
    end
    return norm(table.concat(parts, "/"))
end

local function anchorOf(d)
    if d:IsA("BasePart") then
        return d.Position, d.Size.Magnitude
    elseif d:IsA("Model") then
        local ok, cf, size = pcall(function() return d:GetBoundingBox() end)
        if ok and cf then return cf.Position, size.Magnitude end
    elseif d:IsA("Folder") then
        local best, bestVol = nil, 0
        for _, x in ipairs(d:GetDescendants()) do
            if x:IsA("BasePart") then
                local v = x.Size.Magnitude
                if v > bestVol then best, bestVol = x.Position, v end
            end
        end
        return best, bestVol
    end
    return nil, 0
end

buildDims = function()
    local hits, portals = {}, {}
    for _, d in ipairs(workspace:GetDescendants()) do
        if d:IsA("BasePart") or d:IsA("Model") or d:IsA("Folder") then
            if not (LP.Character and d:IsDescendantOf(LP.Character)) then
                local key = norm(d.Name)
                local path = pathOf(d)
                if path ~= "" then
                    for k, display in pairs(DIM_SET) do
                        if #k > 3 and path:find(k, 1, true) then
                            local pos, vol = anchorOf(d)
                            if pos and vol > 20 and vol > (hits[k] and hits[k].vol or 0) then
                                hits[k] = {vol = vol, pos = pos, name = display}
                            end
                        end
                    end
                end
                if key ~= "" and #portals < 40 then
                    for _, pk in ipairs(PORTAL_KEYS) do
                        if key:find(pk, 1, true) then
                            local pos = resolvePos(d)
                            if pos then
                                local label = clean(d.Name) or "Portal"
                                local par = d.Parent and clean(d.Parent.Name)
                                if par then label ..= " · " .. par end
                                table.insert(portals, {name = label, pos = pos})
                            end
                            break
                        end
                    end
                end
            end
        end
    end
    local out = {}
    for _, p in ipairs(PLACES) do table.insert(out, {name = p.name, id = p.id, kind = "place"}) end
    for _, p in ipairs(S.places) do table.insert(out, {name = p.name, id = p.id, kind = "place", mine = true}) end
    for _, s in ipairs(S.saved) do table.insert(out, {name = s.name, pos = s.pos, kind = "saved"}) end
    for _, p in ipairs(portals) do table.insert(out, {name = p.name, pos = p.pos, kind = "portal"}) end
    local missing = 0
    for _, n in ipairs(DIM_NAMES) do
        local f = hits[norm(n)]
        if f then
            table.insert(out, {name = f.name, pos = f.pos, kind = "found"})
        else
            missing += 1
            table.insert(out, {name = n, pos = nil, kind = "none"})
        end
    end
    S.dims = out
    S.dimMissing = missing
end

refreshDims = function()
    for _, c in ipairs(dimList:GetChildren()) do
        if c:IsA("TextButton") then c:Destroy() end
    end
    local q = dimSearch.Text:lower()
    local shown, live = 0, 0
    local me = root()
    for _, d in ipairs(S.dims) do
        local isPlace = d.kind == "place"
        local found = isPlace or d.pos ~= nil
        if found then live += 1 end
        if q == "" or d.name:lower():find(q, 1, true) then
            shown += 1
            local txt, col, bg
            if isPlace then
                txt = "→ " .. d.name
                if d.id == game.PlaceId then txt ..= "  (you are here)" end
                col = Color3.fromRGB(200, 165, 255)
                bg = Color3.fromRGB(42, 36, 52)
            elseif not found then
                txt = "x " .. d.name .. "   —"
                col = Color3.fromRGB(110, 105, 125)
                bg = Color3.fromRGB(35, 33, 44)
            else
                txt = (d.kind == "saved" and "SAVED  " or (d.kind == "portal" and "PAD  " or "  ")) .. d.name
                if me then txt ..= "   " .. math.floor((d.pos - me.Position).Magnitude) .. "st" end
                col = d.kind == "saved" and Color3.fromRGB(255, 170, 205)
                    or (d.kind == "portal" and Color3.fromRGB(150, 220, 255) or Color3.fromRGB(205, 200, 215))
                bg = d.kind == "saved" and Color3.fromRGB(45, 34, 42) or Color3.fromRGB(35, 33, 44)
            end
            local row = mk("TextButton", {
                Size = UDim2.new(1, 0, 0, 22),
                LayoutOrder = shown,
                BackgroundColor3 = bg,
                BorderSizePixel = 0,
                Font = Enum.Font.Gotham,
                TextSize = 10,
                TextXAlignment = Enum.TextXAlignment.Left,
                TextTruncate = Enum.TextTruncate.AtEnd,
                TextColor3 = col,
                Text = txt,
                AutoButtonColor = false,
            }, dimList)
            mk("UICorner", {CornerRadius = UDim.new(0, 4)}, row)
            if isPlace then
                row.MouseButton1Click:Connect(function()
                    if d.id == game.PlaceId then notify("already in " .. d.name)
                    else joinPlace(d.id) end
                end)
            elseif found then
                row.MouseButton1Click:Connect(function() tpTo(d.pos) end)
            end
        end
    end
    dimCount.Text = string.format("%d tp-able / %d saved dims / %d missing", live, #S.places, S.dimMissing or 0)
end

dimSearch:GetPropertyChangedSignal("Text"):Connect(function()
    if S.tab == "dim" then refreshDims() end
end)

savePos.MouseButton1Click:Connect(function()
    local r = root()
    if not r then return end
    local nm = dimSearch.Text
    if nm == "" then nm = "Saved " .. (#S.saved + 1) end
    table.insert(S.saved, {name = nm, pos = r.Position})
    dimSearch.Text = ""
    pcall(buildDims)
    refreshDims()
end)

savePlace.MouseButton1Click:Connect(function()
    local nm = dimSearch.Text
    if nm == "" then nm = "Place " .. game.PlaceId end
    table.insert(S.places, {name = nm, id = game.PlaceId})
    dimSearch.Text = ""
    pcall(buildDims)
    refreshDims()
end)

--==================== FARM PAGE ====================

local farmPage = mk("Frame", {
    Size = UDim2.new(1, -12, 1, -68),
    Position = UDim2.fromOffset(6, 62),
    BackgroundTransparency = 1,
    Visible = false,
}, main)

local farmBtn = mk("TextButton", {
    Size = UDim2.fromOffset(228, 30),
    BackgroundColor3 = Color3.fromRGB(40, 37, 50),
    BorderSizePixel = 0,
    Font = Enum.Font.GothamBold,
    TextSize = 12,
    TextColor3 = Color3.fromRGB(200, 195, 215),
    Text = "FARM: OFF",
    AutoButtonColor = false,
}, farmPage)
mk("UICorner", {CornerRadius = UDim.new(0, 6)}, farmBtn)

mk("TextLabel", {
    Size = UDim2.fromOffset(90, 14),
    Position = UDim2.fromOffset(0, 40),
    BackgroundTransparency = 1,
    Font = Enum.Font.Gotham,
    TextSize = 10,
    TextXAlignment = Enum.TextXAlignment.Left,
    TextColor3 = Color3.fromRGB(130, 125, 145),
    Text = "DELAY",
}, farmPage)

local dVal = mk("TextLabel", {
    Size = UDim2.fromOffset(90, 14),
    Position = UDim2.fromOffset(138, 40),
    BackgroundTransparency = 1,
    Font = Enum.Font.GothamBold,
    TextSize = 10,
    TextXAlignment = Enum.TextXAlignment.Right,
    TextColor3 = Color3.fromRGB(255, 123, 176),
    Text = "0.35",
}, farmPage)

local fTrack = mk("Frame", {
    Size = UDim2.fromOffset(228, 6),
    Position = UDim2.fromOffset(0, 56),
    BackgroundColor3 = Color3.fromRGB(40, 37, 50),
    BorderSizePixel = 0,
}, farmPage)
mk("UICorner", {CornerRadius = UDim.new(0, 3)}, fTrack)

local fFill = mk("Frame", {
    Size = UDim2.fromScale((S.delay - 0.1) / 1.4, 1),
    BackgroundColor3 = Color3.fromRGB(255, 123, 176),
    BorderSizePixel = 0,
}, fTrack)
mk("UICorner", {CornerRadius = UDim.new(0, 3)}, fFill)

local promptBtn = smallToggle(farmPage, 0, 70, 110, "Prompt: ON")
local hitBtn = smallToggle(farmPage, 118, 70, 110, "Hit: OFF")

local farmCount = mk("TextLabel", {
    Size = UDim2.fromOffset(228, 14),
    Position = UDim2.fromOffset(0, 100),
    BackgroundTransparency = 1,
    Font = Enum.Font.Gotham,
    TextSize = 9,
    TextXAlignment = Enum.TextXAlignment.Left,
    TextColor3 = Color3.fromRGB(110, 105, 125),
    Text = "0 boxes / 0 taken",
}, farmPage)

local farmList = mk("ScrollingFrame", {
    Size = UDim2.fromOffset(228, 168),
    Position = UDim2.fromOffset(0, 116),
    BackgroundColor3 = Color3.fromRGB(26, 24, 33),
    BorderSizePixel = 0,
    ScrollBarThickness = 3,
    ScrollBarImageColor3 = Color3.fromRGB(255, 123, 176),
    CanvasSize = UDim2.new(),
    AutomaticCanvasSize = Enum.AutomaticSize.Y,
}, farmPage)
mk("UICorner", {CornerRadius = UDim.new(0, 6)}, farmList)
mk("UIListLayout", {Padding = UDim.new(0, 2), SortOrder = Enum.SortOrder.LayoutOrder}, farmList)
mk("UIPadding", {PaddingTop = UDim.new(0, 4), PaddingLeft = UDim.new(0, 4), PaddingRight = UDim.new(0, 4)}, farmList)

refreshFarm = function()
    for _, c in ipairs(farmList:GetChildren()) do
        if c:IsA("TextButton") then c:Destroy() end
    end
    local me = root()
    local n = 0
    for _, b in ipairs(S.boxes) do
        n += 1
        local dist = me and math.floor((b.pos - me.Position).Magnitude) or 0
        local row = mk("TextButton", {
            Size = UDim2.new(1, 0, 0, 22),
            LayoutOrder = n,
            BackgroundColor3 = Color3.fromRGB(35, 33, 44),
            BorderSizePixel = 0,
            Font = Enum.Font.Gotham,
            TextSize = 10,
            TextXAlignment = Enum.TextXAlignment.Left,
            TextTruncate = Enum.TextTruncate.AtEnd,
            TextColor3 = Color3.fromRGB(215, 205, 225),
            Text = "  " .. b.name .. "   " .. dist .. "st",
            AutoButtonColor = false,
        }, farmList)
        mk("UICorner", {CornerRadius = UDim.new(0, 4)}, row)
        row.MouseButton1Click:Connect(function() tpTo(b.pos) end)
    end
    farmCount.Text = string.format("%d boxes / %d taken", #S.boxes, S.farmed)
end

farmBtn.MouseButton1Click:Connect(function() setFarm(not S.farmOn) end)

promptBtn.MouseButton1Click:Connect(function()
    S.prompt = not S.prompt
    updateUI()
end)

hitBtn.MouseButton1Click:Connect(function()
    S.hit = not S.hit
    updateUI()
end)

fTrack.InputBegan:Connect(function(i)
    if i.UserInputType == Enum.UserInputType.MouseButton1
    or i.UserInputType == Enum.UserInputType.Touch then
        S.fdrag = true
    end
end)

--==================== UI STATE ====================

local function paintTab(b, active)
    b.BackgroundColor3 = active and Color3.fromRGB(255, 123, 176) or Color3.fromRGB(33, 31, 43)
    b.TextColor3 = active and Color3.fromRGB(25, 20, 28) or Color3.fromRGB(150, 145, 165)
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

    faceBtn.Text = "Face cam: " .. (S.face and "ON" or "OFF")
    faceBtn.TextColor3 = S.face and Color3.fromRGB(255, 123, 176) or Color3.fromRGB(160, 155, 175)
    animBtn.Text = "Pose: " .. (S.anim and "ON" or "OFF")
    animBtn.TextColor3 = S.anim and Color3.fromRGB(255, 123, 176) or Color3.fromRGB(160, 155, 175)

    if S.farmOn then
        farmBtn.Text = "FARM: ON"
        farmBtn.BackgroundColor3 = Color3.fromRGB(255, 123, 176)
        farmBtn.TextColor3 = Color3.fromRGB(25, 20, 28)
    else
        farmBtn.Text = "FARM: OFF"
        farmBtn.BackgroundColor3 = Color3.fromRGB(40, 37, 50)
        farmBtn.TextColor3 = Color3.fromRGB(200, 195, 215)
    end
    dVal.Text = string.format("%.2f", S.delay)
    fFill.Size = UDim2.fromScale((S.delay - 0.1) / 1.4, 1)
    promptBtn.Text = "Prompt: " .. (S.prompt and "ON" or "OFF")
    promptBtn.TextColor3 = S.prompt and Color3.fromRGB(255, 123, 176) or Color3.fromRGB(160, 155, 175)
    hitBtn.Text = "Hit: " .. (S.hit and "ON" or "OFF")
    hitBtn.TextColor3 = S.hit and Color3.fromRGB(255, 123, 176) or Color3.fromRGB(160, 155, 175)

    flyPage.Visible = S.tab == "fly"
    tpPage.Visible = S.tab == "tp"
    dimPage.Visible = S.tab == "dim"
    farmPage.Visible = S.tab == "farm"

    paintTab(flyTab, S.tab == "fly")
    paintTab(tpTab, S.tab == "tp")
    paintTab(dimTab, S.tab == "dim")
    paintTab(farmTab, S.tab == "farm")

    local n = 0
    local now = os.clock()
    for _, exp in pairs(S.newSet) do
        if exp > now then n += 1 end
    end
    tpTab.Text = n > 0 and ("TP(" .. n .. ")") or "TP"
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

--==================== DRAG + SLIDERS ====================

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

        if S.fdrag then
            local rel = (pos.X - fTrack.AbsolutePosition.X) / fTrack.AbsoluteSize.X
            S.delay = math.clamp(math.floor((0.1 + rel * 1.4) * 100 + 0.5) / 100, 0.1, 1.5)
            updateUI()
        end
    end
end)

S.conns.up = UIS.InputEnded:Connect(function(i)
    if i.UserInputType == Enum.UserInputType.MouseButton1
    or i.UserInputType == Enum.UserInputType.Touch then
        S.drag, S.sdrag, S.fdrag = false, false, false
    end
end)

--==================== LOOPS ====================

task.spawn(function()
    scan()
    while not S.dead do
        task.wait(5)
        if S.dead then break end
        pcall(scan)
    end
end)

task.spawn(function()
    while not S.dead do
        task.wait(1)
        local now = os.clock()
        local changed = false
        for k, exp in pairs(S.newSet) do
            if exp <= now then
                S.newSet[k] = nil
                changed = true
            end
        end
        if changed or S.tab == "tp" then updateUI() end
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
        S.dead = true
        S.farmOn = false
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
