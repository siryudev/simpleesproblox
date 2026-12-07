-- RESAH SIMPLE ESP v4 — red enemies, hidden teammates, players + bots
-- RightShift hide | F9 unload
-- Enemies (players and bots) are red. Teammates are hidden when both teams exist.
-- If either team is nil, nothing is hidden — the check is a no-op.

if getgenv().resah_simple and getgenv().resah_simple.unload then
    pcall(getgenv().resah_simple.unload)
end

local Players      = game:GetService("Players")
local RunService   = game:GetService("RunService")
local Workspace    = game:GetService("Workspace")
local UIS          = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")

local Player = Players.LocalPlayer
local Camera = Workspace.CurrentCamera

-- emerald panel chrome, red ESP lines
local EMERALD      = Color3.fromRGB(16, 185, 129)
local EMERALD_DARK = Color3.fromRGB(6, 40, 30)
local EMERALD_MID  = Color3.fromRGB(10, 75, 55)
local EMERALD_DIM  = Color3.fromRGB(12, 52, 40)
local EMERALD_TXT  = Color3.fromRGB(170, 255, 220)
local EMERALD_SOFT = Color3.fromRGB(120, 200, 170)

local COL_TARGET   = Color3.fromRGB(255, 60, 70)   -- red, every enemy

local settings = {
    EspEnabled    = false,
    EspBox        = true,
    EspBones      = true,
    EspName       = true,
    EspHealth     = true,
    EspDist       = true,
    EspTracer     = false,
    EspMaxTargets = 12,
    EspWallFade   = false,
    EspFadeDur    = 1.0,
    EspBoneR6     = true,
    EspBoneR15    = true,
    EspMaxDist    = 800,
    ScanMode      = "BOTH",   -- BOTH | PLAYERS | NPCS
    IncludeSelf   = false,
    TeamCheck     = true,     -- hide same-team players
}

local conns = {}
local track = function(c) conns[#conns+1] = c end

local cachedChars = {}
local lastCacheAt = 0
local CACHE_INTERVAL = 0.20

-- ============ UI ============

local Screen = Instance.new("ScreenGui")
Screen.Name = "RESAH_SIMPLE_ESP"
Screen.ResetOnSpawn = false
Screen.IgnoreGuiInset = true
Screen.DisplayOrder = 999
Screen.Parent = Player:WaitForChild("PlayerGui")

local Main = Instance.new("Frame")
Main.Size = UDim2.fromOffset(280, 474)
Main.Position = UDim2.new(0.5, -140, 0.5, -237)
Main.BackgroundColor3 = EMERALD_DARK
Main.BorderSizePixel = 0
Main.Active = true
Main.ClipsDescendants = true
Main.Parent = Screen
Instance.new("UICorner", Main).CornerRadius = UDim.new(0, 10)

local Stroke = Instance.new("UIStroke", Main)
Stroke.Color = EMERALD
Stroke.Thickness = 1.5

local Title = Instance.new("TextLabel")
Title.Size = UDim2.new(1, 0, 0, 42)
Title.BackgroundColor3 = EMERALD_MID
Title.Text = "R E S A H   S I M P L E   E S P"
Title.TextColor3 = EMERALD_TXT
Title.Font = Enum.Font.GothamBold
Title.TextSize = 14
Title.ZIndex = 3
Title.Parent = Main

local Page = Instance.new("ScrollingFrame")
Page.Size = UDim2.new(1, 0, 1, -42)
Page.Position = UDim2.fromOffset(0, 42)
Page.BackgroundTransparency = 1
Page.BorderSizePixel = 0
Page.ScrollBarThickness = 4
Page.ScrollBarImageColor3 = EMERALD
Page.CanvasSize = UDim2.new(0, 0, 0, 0)
Page.ScrollingDirection = Enum.ScrollingDirection.Y
Page.Parent = Main

local function createButton(text, y, h)
    local B = Instance.new("TextButton")
    B.Size = UDim2.new(1, -30, 0, h or 30)
    B.Position = UDim2.fromOffset(15, y)
    B.BackgroundColor3 = EMERALD_DIM
    B.TextColor3 = EMERALD_TXT
    B.Text = text
    B.Font = Enum.Font.GothamBold
    B.TextSize = 11
    B.Active = true
    B.AutoButtonColor = true
    B.Parent = Page
    Instance.new("UICorner", B).CornerRadius = UDim.new(0, 6)
    return B
end

local function makeSlider(labelText, y, minV, maxV, initV, onChange)
    local label = Instance.new("TextLabel")
    label.Size = UDim2.new(1, -30, 0, 16)
    label.Position = UDim2.fromOffset(15, y)
    label.BackgroundTransparency = 1
    label.TextColor3 = EMERALD_SOFT
    label.Font = Enum.Font.GothamBold
    label.TextSize = 11
    label.TextXAlignment = Enum.TextXAlignment.Left
    label.Text = labelText:format(initV)
    label.Parent = Page

    local trk = Instance.new("Frame")
    trk.Size = UDim2.new(1, -30, 0, 6)
    trk.Position = UDim2.fromOffset(15, y + 20)
    trk.BackgroundColor3 = EMERALD_DIM
    trk.BorderSizePixel = 0
    trk.Parent = Page
    Instance.new("UICorner", trk).CornerRadius = UDim.new(0, 3)

    local fillF = Instance.new("Frame")
    fillF.Size = UDim2.new(0, 0, 1, 0)
    fillF.BackgroundColor3 = EMERALD
    fillF.BorderSizePixel = 0
    fillF.Parent = trk
    Instance.new("UICorner", fillF).CornerRadius = UDim.new(0, 3)

    local th = Instance.new("Frame")
    th.Size = UDim2.fromOffset(12, 12)
    th.AnchorPoint = Vector2.new(0.5, 0.5)
    th.Position = UDim2.new(0, 0, 0.5, 0)
    th.BackgroundColor3 = EMERALD_TXT
    th.BorderSizePixel = 0
    th.ZIndex = 3
    th.Parent = trk
    Instance.new("UICorner", th).CornerRadius = UDim.new(1, 0)

    local function setV(v)
        v = math.clamp(math.floor(v + 0.5), minV, maxV)
        onChange(v)
        label.Text = labelText:format(v)
        local a = (v - minV) / (maxV - minV)
        fillF.Size = UDim2.new(a, 0, 1, 0)
        th.Position = UDim2.new(a, 0, 0.5, 0)
    end
    setV(initV)

    local sliding = false
    local function moveThumb(x)
        local abs = trk.AbsolutePosition.X
        local w = trk.AbsoluteSize.X
        local a = math.clamp((x - abs) / w, 0, 1)
        setV(minV + a * (maxV - minV))
    end
    track(th.InputBegan:Connect(function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1
           or i.UserInputType == Enum.UserInputType.Touch then sliding = true end
    end))
    track(trk.InputBegan:Connect(function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1
           or i.UserInputType == Enum.UserInputType.Touch then
            sliding = true; moveThumb(i.Position.X)
        end
    end))
    track(UIS.InputChanged:Connect(function(i)
        if sliding and (i.UserInputType == Enum.UserInputType.MouseMovement
                        or i.UserInputType == Enum.UserInputType.Touch) then
            moveThumb(i.Position.X)
        end
    end))
    track(UIS.InputEnded:Connect(function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1
           or i.UserInputType == Enum.UserInputType.Touch then sliding = false end
    end))
    return { set = setV }
end

-- ============ Toast ============

local ToastHolder = Instance.new("Frame")
ToastHolder.Size = UDim2.fromOffset(220, 240)
ToastHolder.Position = UDim2.new(1, -230, 1, -250)
ToastHolder.BackgroundTransparency = 1
ToastHolder.Parent = Screen

local activeToasts = {}
local function relayoutToasts()
    for i, t in ipairs(activeToasts) do
        t.Position = UDim2.new(0, 0, 1, -((#activeToasts - i + 1) * 32))
    end
end
local function showToast(text)
    local t = Instance.new("Frame")
    t.Size = UDim2.new(1, 0, 0, 28)
    t.BackgroundColor3 = EMERALD_DIM
    t.BorderSizePixel = 0
    t.Parent = ToastHolder
    Instance.new("UICorner", t).CornerRadius = UDim.new(0, 5)
    local s = Instance.new("UIStroke", t)
    s.Color = EMERALD; s.Thickness = 1
    local lbl = Instance.new("TextLabel")
    lbl.Size = UDim2.new(1, -16, 1, 0)
    lbl.Position = UDim2.fromOffset(8, 0)
    lbl.BackgroundTransparency = 1
    lbl.TextColor3 = EMERALD_TXT
    lbl.Font = Enum.Font.GothamBold
    lbl.TextSize = 11
    lbl.TextXAlignment = Enum.TextXAlignment.Left
    lbl.Text = text
    lbl.Parent = t
    table.insert(activeToasts, t)
    relayoutToasts()
    task.spawn(function()
        task.wait(1.6)
        TweenService:Create(t, TweenInfo.new(0.4), {BackgroundTransparency = 1}):Play()
        TweenService:Create(s, TweenInfo.new(0.4), {Transparency = 1}):Play()
        TweenService:Create(lbl, TweenInfo.new(0.4), {TextTransparency = 1}):Play()
        task.wait(0.45)
        for i, toast in ipairs(activeToasts) do
            if toast == t then table.remove(activeToasts, i); break end
        end
        t:Destroy(); relayoutToasts()
    end)
end

-- ============ Controls ============

local EspBtn       = createButton("ESP: OFF", 5)
local EspBoxBtn    = createButton("BOX: ON", 39)
local EspBonesBtn  = createButton("BONES: ON", 73)
local EspNameBtn   = createButton("NAME: ON", 107)
local EspHealthBtn = createButton("HEALTH: ON", 141)
local EspDistBtn   = createButton("DIST: ON", 175)
local EspTracerBtn = createButton("TRACER: OFF", 209)
local EspFadeBtn   = createButton("FADE WALLS: OFF", 243)
local EspR6Btn     = createButton("R6 BONES: ON", 277)
local EspR15Btn    = createButton("R15 BONES: ON", 311)
local TeamCheckBtn = createButton("TEAM CHECK: ON", 345)
local ModeBtn      = createButton("TARGET: BOTH", 379)

makeSlider("MAX ESP TARGETS  %d", 419, 1, 40, settings.EspMaxTargets, function(v) settings.EspMaxTargets = v end)
makeSlider("FADE DURATION  %.1fs", 463, 1, 50, math.floor(settings.EspFadeDur * 10), function(v) settings.EspFadeDur = v / 10 end)
makeSlider("ESP MAX DIST  %d", 507, 50, 2000, settings.EspMaxDist, function(v) settings.EspMaxDist = v end)

local Hint = Instance.new("TextLabel")
Hint.Size = UDim2.new(1, -30, 0, 56)
Hint.Position = UDim2.fromOffset(15, 551)
Hint.BackgroundTransparency = 1
Hint.TextColor3 = EMERALD_SOFT
Hint.Font = Enum.Font.Gotham
Hint.TextSize = 10
Hint.TextWrapped = true
Hint.TextXAlignment = Enum.TextXAlignment.Left
Hint.TextYAlignment = Enum.TextYAlignment.Top
Hint.Text = "Enemies red. Teammates hidden when both teams exist. Players + bots.\nRightShift hide | F9 unload."
Hint.Parent = Page

Page.CanvasSize = UDim2.new(0, 0, 0, 619)

-- ============ Target logic ============

local function isCharacter(model)
    if not model:IsA("Model") then return false end
    local hum  = model:FindFirstChildOfClass("Humanoid")
    local root = model:FindFirstChild("HumanoidRootPart")
    if not (hum and root) then return false end
    return hum.Health > 0
end

local function refreshCache()
    cachedChars = {}
    local seen = {}
    for _, m in ipairs(Workspace:GetDescendants()) do
        if isCharacter(m) and not seen[m] then
            seen[m] = true
            cachedChars[#cachedChars+1] = m
        end
    end
    lastCacheAt = os.clock()
end

-- players AND bots pass; you are excluded;
-- teammates hidden ONLY when both teams are non-nil and equal
local function passesFilters(model)
    local plr = Players:GetPlayerFromCharacter(model)
    if plr then
        if plr == Player and not settings.IncludeSelf then return false end
        if settings.ScanMode == "NPCS" then return false end
        if settings.TeamCheck
           and Player.Team ~= nil
           and plr.Team ~= nil
           and plr.Team == Player.Team then
            return false
        end
    else
        if settings.ScanMode == "PLAYERS" then return false end
    end
    return true
end

-- ============ ESP ============

local esp = {
    objects = {},
    faded   = {},
    usingDrawing = (typeof(Drawing) == "table" and typeof(Drawing.new) == "function"),
    pool = {},
}

local function espGet(kind)
    if not esp.usingDrawing then return nil end
    local p = esp.pool[kind]
    if p and #p > 0 then
        local h = table.remove(p)
        h.Visible = true
        return h
    end
    local ok, h = pcall(function() return Drawing.new(kind) end)
    if not ok or not h then return nil end
    h.Visible = true
    return h
end

local function espFree(kind, h)
    if not h then return end
    h.Visible = false
    if esp.usingDrawing then
        esp.pool[kind] = esp.pool[kind] or {}
        table.insert(esp.pool[kind], h)
    else
        pcall(function() h:Destroy() end)
    end
end

local R15_PAIRS = {
    {"Head","UpperTorso"},
    {"UpperTorso","LowerTorso"},
    {"UpperTorso","LeftUpperArm"},{"LeftUpperArm","LeftLowerArm"},{"LeftLowerArm","LeftHand"},
    {"UpperTorso","RightUpperArm"},{"RightUpperArm","RightLowerArm"},{"RightLowerArm","RightHand"},
    {"LowerTorso","LeftUpperLeg"},{"LeftUpperLeg","LeftLowerLeg"},{"LeftLowerLeg","LeftFoot"},
    {"LowerTorso","RightUpperLeg"},{"RightUpperLeg","RightLowerLeg"},{"RightLowerLeg","RightFoot"},
}
local R6_PAIRS = {
    {"Head","Torso"},
    {"Torso","Left Arm"},{"Torso","Right Arm"},
    {"Torso","Left Leg"},{"Torso","Right Leg"},
}

local function bonePairsFor(model)
    local hum = model:FindFirstChildOfClass("Humanoid")
    if not hum then return nil, nil end
    if hum.RigType == Enum.HumanoidRigType.R15 then
        if not settings.EspBoneR15 then return nil, nil end
        return R15_PAIRS, "R15"
    else
        if not settings.EspBoneR6 then return nil, nil end
        return R6_PAIRS, "R6"
    end
end

local function project(pos)
    local sp, on = Camera:WorldToViewportPoint(pos)
    if not on or sp.Z <= 0 then return nil end
    return Vector2.new(sp.X, sp.Y)
end

local function espAcquire(model)
    local rec = esp.objects[model]
    if rec then return rec end
    rec = { model = model, bonesSig = nil, lines = {} }
    if esp.usingDrawing then
        rec.box    = espGet("Square")
        rec.name   = espGet("Text")
        rec.health = espGet("Text")
        rec.dist   = espGet("Text")
        rec.tracer = espGet("Line")
        if rec.box then
            pcall(function() rec.box.Thickness = 1; rec.box.Filled = false end)
        end
        if rec.name then
            pcall(function()
                rec.name.Size = 14; rec.name.Center = false
                rec.name.Outline = true; rec.name.OutlineColor = Color3.new(0,0,0)
            end)
        end
        if rec.health then
            pcall(function()
                rec.health.Size = 12; rec.health.Center = false
                rec.health.Outline = true
            end)
        end
        if rec.dist then
            pcall(function()
                rec.dist.Size = 11; rec.dist.Center = false
                rec.dist.Outline = true
            end)
        end
        if rec.tracer then pcall(function() rec.tracer.Thickness = 1 end) end
    end
    esp.objects[model] = rec
    return rec
end

local function espRelease(model)
    local rec = esp.objects[model]
    if not rec then return end
    espFree("Square", rec.box)
    espFree("Text",   rec.name)
    espFree("Text",   rec.health)
    espFree("Text",   rec.dist)
    espFree("Line",   rec.tracer)
    for _, ln in ipairs(rec.lines) do espFree("Line", ln) end
    rec.lines = {}
    esp.objects[model] = nil
end

local function fadeWall(part)
    if not part or not part:IsA("BasePart") then return end
    if Player.Character and part:IsDescendantOf(Player.Character) then return end
    local rec = esp.faded[part]
    if not rec then
        rec = { orig = part.LocalTransparencyModifier }
        esp.faded[part] = rec
    end
    part.LocalTransparencyModifier = 0.55
    rec.until_ = os.clock() + settings.EspFadeDur
end

local function restoreFaded()
    local now = os.clock()
    for part, rec in pairs(esp.faded) do
        if not part.Parent or now > rec.until_ then
            if part.Parent then pcall(function() part.LocalTransparencyModifier = rec.orig end) end
            esp.faded[part] = nil
        end
    end
end

local function espTick()
    if not esp.usingDrawing then return end
    local now = os.clock()
    if now - lastCacheAt > CACHE_INTERVAL then refreshCache() end
    restoreFaded()

    local c = Camera.ViewportSize / 2
    local camPos = Camera.CFrame.Position
    local maxD = settings.EspMaxDist

    local cands = {}
    for i = 1, #cachedChars do
        local m = cachedChars[i]
        if m.Parent and passesFilters(m) then
            local root = m:FindFirstChild("HumanoidRootPart")
            if root then
                local dist = (camPos - root.Position).Magnitude
                if dist <= maxD then
                    cands[#cands+1] = { m = m, d = dist, root = root }
                end
            end
        end
    end
    table.sort(cands, function(a,b) return a.d < b.d end)
    local cap = math.min(#cands, settings.EspMaxTargets)

    local seen = {}
    for i = 1, cap do seen[cands[i].m] = true end
    for m in pairs(esp.objects) do
        if not seen[m] or not m.Parent then espRelease(m) end
    end

    for i = 1, cap do
        local m    = cands[i].m
        local root = cands[i].root
        local rec  = espAcquire(m)
        local col  = COL_TARGET

        local head = m:FindFirstChild("Head")
        local top  = head and (head.Position + Vector3.new(0, head.Size.Y/2, 0))
                     or (root.Position + Vector3.new(0, 2, 0))
        local bot  = root.Position - Vector3.new(0, root.Size.Y/2, 0)
        local half = root.Size / 2
        local corners = {
            Vector3.new(-half.X, 0, -half.Z), Vector3.new(half.X, 0, -half.Z),
            Vector3.new(-half.X, 0,  half.Z), Vector3.new(half.X, 0,  half.Z),
        }
        local minX, minY, maxX, maxY = math.huge, math.huge, -math.huge, -math.huge
        local anyOn = false
        for _, off in ipairs(corners) do
            local w = Vector3.new(bot.X + off.X, bot.Y, bot.Z + off.Z)
            local p = project(w)
            if p then anyOn = true
                if p.X < minX then minX = p.X end
                if p.Y < minY then minY = p.Y end
                if p.X > maxX then maxX = p.X end
                if p.Y > maxY then maxY = p.Y end
            end
            local pt = project(Vector3.new(w.X, top.Y, w.Z))
            if pt then anyOn = true
                if pt.X < minX then minX = pt.X end
                if pt.Y < minY then minY = pt.Y end
                if pt.X > maxX then maxX = pt.X end
                if pt.Y > maxY then maxY = pt.Y end
            end
        end

        if settings.EspBox and rec.box and anyOn then
            rec.box.Visible = true
            rec.box.Color = col
            rec.box.Position = Vector2.new(minX, minY)
            rec.box.Size = Vector2.new(math.max(maxX-minX,1), math.max(maxY-minY,1))
        elseif rec.box then
            rec.box.Visible = false
        end

        if settings.EspName and rec.name and anyOn then
            local plr = Players:GetPlayerFromCharacter(m)
            rec.name.Visible = true
            rec.name.Position = Vector2.new(minX, minY - 18)
            rec.name.Text = plr and plr.Name or m.Name
            rec.name.Color = col
        elseif rec.name then
            rec.name.Visible = false
        end

        if settings.EspHealth and rec.health and anyOn then
            local hum = m:FindFirstChildOfClass("Humanoid")
            if hum and hum.MaxHealth > 0 then
                local frac = math.clamp(hum.Health / hum.MaxHealth, 0, 1)
                rec.health.Visible = true
                rec.health.Position = Vector2.new(minX, minY - 32)
                rec.health.Text = ("%d%%"):format(math.floor(frac * 100))
                rec.health.Color = Color3.fromRGB(
                    math.floor(255*(1-frac)), math.floor(255*frac), 40)
            else
                rec.health.Visible = false
            end
        elseif rec.health then
            rec.health.Visible = false
        end

        if settings.EspDist and rec.dist and anyOn then
            rec.dist.Visible = true
            rec.dist.Position = Vector2.new(maxX + 4, minY)
            rec.dist.Text = ("%dm"):format(math.floor(cands[i].d))
            rec.dist.Color = col
        elseif rec.dist then
            rec.dist.Visible = false
        end

        if settings.EspTracer and rec.tracer and anyOn then
            rec.tracer.Visible = true
            rec.tracer.Color = col
            rec.tracer.From = Vector2.new(c.X, Camera.ViewportSize.Y)
            rec.tracer.To   = Vector2.new((minX+maxX)/2, maxY)
        elseif rec.tracer then
            rec.tracer.Visible = false
        end

        if settings.EspBones then
            local pairs_, sig = bonePairsFor(m)
            if pairs_ then
                if rec.bonesSig ~= sig then
                    for _, ln in ipairs(rec.lines) do espFree("Line", ln) end
                    rec.lines = {}
                    for _ = 1, #pairs_ do
                        rec.lines[#rec.lines+1] = espGet("Line")
                    end
                    rec.bonesSig = sig
                end
                for idx, pair in ipairs(pairs_) do
                    local a = m:FindFirstChild(pair[1])
                    local b = m:FindFirstChild(pair[2])
                    local ln = rec.lines[idx]
                    if a and b and ln and a:IsA("BasePart") and b:IsA("BasePart") then
                        local pa = project(a.Position)
                        local pb = project(b.Position)
                        if pa and pb then
                            ln.Visible = true
                            ln.Color = col
                            ln.Thickness = 1
                            ln.From = pa
                            ln.To   = pb
                        else
                            ln.Visible = false
                        end
                    elseif ln then
                        ln.Visible = false
                    end
                end
            else
                for _, ln in ipairs(rec.lines) do ln.Visible = false end
            end
        else
            for _, ln in ipairs(rec.lines) do ln.Visible = false end
        end

        if settings.EspWallFade and anyOn then
            local params = RaycastParams.new()
            params.FilterType = Enum.RaycastFilterType.Exclude
            local ex = { m }
            if Player.Character then table.insert(ex, Player.Character) end
            params.FilterDescendantsInstances = ex
            local hit = Workspace:Raycast(camPos, root.Position - camPos, params)
            if hit and hit.Instance then fadeWall(hit.Instance) end
        end
    end
end

-- ============ Bindings ============

track(EspBtn.MouseButton1Click:Connect(function()
    settings.EspEnabled = not settings.EspEnabled
    EspBtn.Text = "ESP: " .. (settings.EspEnabled and "ON" or "OFF")
    EspBtn.BackgroundColor3 = settings.EspEnabled and EMERALD_MID or EMERALD_DIM
    if not settings.EspEnabled then
        for m in pairs(esp.objects) do espRelease(m) end
    end
    showToast("ESP " .. (settings.EspEnabled and "ON" or "OFF"))
end))

track(EspBoxBtn.MouseButton1Click:Connect(function()
    settings.EspBox = not settings.EspBox
    EspBoxBtn.Text = "BOX: " .. (settings.EspBox and "ON" or "OFF")
end))
track(EspBonesBtn.MouseButton1Click:Connect(function()
    settings.EspBones = not settings.EspBones
    EspBonesBtn.Text = "BONES: " .. (settings.EspBones and "ON" or "OFF")
end))
track(EspNameBtn.MouseButton1Click:Connect(function()
    settings.EspName = not settings.EspName
    EspNameBtn.Text = "NAME: " .. (settings.EspName and "ON" or "OFF")
end))
track(EspHealthBtn.MouseButton1Click:Connect(function()
    settings.EspHealth = not settings.EspHealth
    EspHealthBtn.Text = "HEALTH: " .. (settings.EspHealth and "ON" or "OFF")
end))
track(EspDistBtn.MouseButton1Click:Connect(function()
    settings.EspDist = not settings.EspDist
    EspDistBtn.Text = "DIST: " .. (settings.EspDist and "ON" or "OFF")
end))
track(EspTracerBtn.MouseButton1Click:Connect(function()
    settings.EspTracer = not settings.EspTracer
    EspTracerBtn.Text = "TRACER: " .. (settings.EspTracer and "ON" or "OFF")
end))
track(EspFadeBtn.MouseButton1Click:Connect(function()
    settings.EspWallFade = not settings.EspWallFade
    EspFadeBtn.Text = "FADE WALLS: " .. (settings.EspWallFade and "ON" or "OFF")
    showToast("FADE WALLS " .. (settings.EspWallFade and "ON" or "OFF"))
end))
track(EspR6Btn.MouseButton1Click:Connect(function()
    settings.EspBoneR6 = not settings.EspBoneR6
    EspR6Btn.Text = "R6 BONES: " .. (settings.EspBoneR6 and "ON" or "OFF")
end))
track(EspR15Btn.MouseButton1Click:Connect(function()
    settings.EspBoneR15 = not settings.EspBoneR15
    EspR15Btn.Text = "R15 BONES: " .. (settings.EspBoneR15 and "ON" or "OFF")
end))
track(TeamCheckBtn.MouseButton1Click:Connect(function()
    settings.TeamCheck = not settings.TeamCheck
    TeamCheckBtn.Text = "TEAM CHECK: " .. (settings.TeamCheck and "ON" or "OFF")
    showToast("TEAM CHECK " .. (settings.TeamCheck and "ON" or "OFF"))
end))
track(ModeBtn.MouseButton1Click:Connect(function()
    if settings.ScanMode == "BOTH" then settings.ScanMode = "PLAYERS"
    elseif settings.ScanMode == "PLAYERS" then settings.ScanMode = "NPCS"
    else settings.ScanMode = "BOTH" end
    ModeBtn.Text = "TARGET: " .. settings.ScanMode
end))

-- ============ Input ============

local function isTyping()
    local ok, focused = pcall(function() return UIS:GetFocusedTextBox() end)
    return ok and focused ~= nil
end

track(UIS.InputBegan:Connect(function(i, gp)
    if gp then return end
    if i.KeyCode == Enum.KeyCode.RightShift then
        Screen.Enabled = not Screen.Enabled
        return
    end
    if i.KeyCode == Enum.KeyCode.F9 then
        if getgenv().resah_simple and getgenv().resah_simple.unload then
            getgenv().resah_simple.unload()
        end
        return
    end
end))

-- ============ Live loop ============

local __tickErrShown = false
track(RunService.RenderStepped:Connect(function()
    Camera = Workspace.CurrentCamera
    if not settings.EspEnabled then return end
    local ok, err = pcall(espTick)
    if not ok and not __tickErrShown then
        __tickErrShown = true
        print("[RESAH SIMPLE ESP] espTick error:", err)
    end
end))

-- ============ Drag ============

local dragging, dragStart, startPosition
track(Title.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1
       or input.UserInputType == Enum.UserInputType.Touch then
        dragging = true; dragStart = input.Position; startPosition = Main.Position
    end
end))
track(UIS.InputChanged:Connect(function(input)
    if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement
                     or input.UserInputType == Enum.UserInputType.Touch) then
        local delta = input.Position - dragStart
        Main.Position = UDim2.new(
            startPosition.X.Scale, startPosition.X.Offset + delta.X,
            startPosition.Y.Scale, startPosition.Y.Offset + delta.Y)
    end
end))
track(UIS.InputEnded:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1
       or input.UserInputType == Enum.UserInputType.Touch then dragging = false end
end))

-- ============ Debug ============

getgenv().resah_simple_debug = function()
    Camera = Workspace.CurrentCamera
    refreshCache()
    print("[RESAH SIMPLE ESP] debug")
    print("  cached =", #cachedChars, "esp =", settings.EspEnabled,
          "drawing =", esp.usingDrawing, "scanMode =", settings.ScanMode)
    print("  myTeam =", Player.Team and Player.Team.Name or "none",
          "teamCheck =", settings.TeamCheck)
    print("  espObjects =", (function() local n=0; for _ in pairs(esp.objects) do n=n+1 end; return n end)())
    print("  fadedParts =", (function() local n=0; for _ in pairs(esp.faded) do n=n+1 end; return n end)())
    local shown, hiddenTeam = 0, 0
    for _, m in ipairs(cachedChars) do
        if passesFilters(m) then
            shown = shown + 1
        else
            local plr = Players:GetPlayerFromCharacter(m)
            if plr and plr ~= Player
               and Player.Team ~= nil and plr.Team ~= nil
               and plr.Team == Player.Team then
                hiddenTeam = hiddenTeam + 1
            end
        end
    end
    print("  passFilters =", shown, "/", #cachedChars, " hiddenByTeam =", hiddenTeam)
end

-- ============ Unload ============

local function unload()
    for m in pairs(esp.objects) do espRelease(m) end
    esp.objects = {}
    for part, rec in pairs(esp.faded) do
        if part.Parent then pcall(function() part.LocalTransparencyModifier = rec.orig end) end
    end
    esp.faded = {}
    for _, list in pairs(esp.pool) do
        for _, h in ipairs(list) do pcall(function() h:Remove() end) end
    end
    esp.pool = {}
    for _, c in ipairs(conns) do pcall(function() c:Disconnect() end) end
    conns = {}
    pcall(function() Screen:Destroy() end)
    getgenv().resah_simple = nil
    getgenv().resah_simple_debug = nil
    print("[RESAH SIMPLE ESP] unloaded")
end

getgenv().resah_simple = {
    settings = settings,
    esp      = esp,
    unload   = unload,
}

print("[RESAH SIMPLE ESP] v4 loaded :: red enemies + team check :: RightShift hide | F9 unload")