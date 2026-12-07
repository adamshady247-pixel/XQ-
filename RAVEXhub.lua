--[[
    RAVEX hub | Fling Things and People
    الاقسام: حسابك | مميزات | Spawn | تاثيرات على الماب | اعدادات
    تنبيه: هذا السكربت يستعمل ريموتات اللعبة (مسك/استدعاء)، فيه خطر باند. استعمله على مسؤوليتك.
]]

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local Lighting = game:GetService("Lighting")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")
local SoundService = game:GetService("SoundService")
local RepStorage = game:GetService("ReplicatedStorage")
local VirtualUser = game:GetService("VirtualUser")
local lp = Players.LocalPlayer

local genv = (getgenv and getgenv()) or _G
if genv.RavexUnload then pcall(genv.RavexUnload) end

-- ================= الاعدادات =================
local CONFIG = {
    STICKER = "rbxassetid://128868366421011",   -- ملصق شاشة التحميل
    CLOSE_IMAGE = nil,                          -- اختياري: صورة زر الاغلاق مثل "rbxassetid://123"
    SCREAM_SOUND = "rbxassetid://9125713501",   -- صوت الصراخ (غيّر الرقم اذا ما اشتغل)
    LAUGH_SOUND = "rbxassetid://9119713951",    -- صوت الضحك (غيّر الرقم اذا ما اشتغل)
    RAIN_SOUND = "rbxassetid://9120386436",
    LOAD_SECONDS = 5.5,
}

local conns, cleanups, Updaters = {}, {}, {}
local function connect(sig, fn) local c = sig:Connect(fn) table.insert(conns, c) return c end
local function onCleanup(fn) table.insert(cleanups, fn) end

local function new(cls, props, parent)
    local o = Instance.new(cls)
    for k, v in pairs(props or {}) do o[k] = v end
    if parent then o.Parent = parent end
    return o
end
local function corner(o, r) return new("UICorner", { CornerRadius = UDim.new(0, r) }, o) end
local function getRoot() local c = lp.Character return c and c:FindFirstChild("HumanoidRootPart") end
local function getHum() local c = lp.Character return c and c:FindFirstChildOfClass("Humanoid") end
local function getCam() return workspace.CurrentCamera end

local notifyFn = function() end
local function notify(t) pcall(notifyFn, t) end

local function guiParent()
    if gethui then
        local ok, h = pcall(gethui)
        if ok and h then return h end
    end
    local ok = pcall(function() return game:GetService("CoreGui").Name end)
    if ok then return game:GetService("CoreGui") end
    return lp:WaitForChild("PlayerGui")
end

local function playSnd(id, vol)
    if not id or id == "" then return end
    local s = new("Sound", { SoundId = id, Volume = vol or 1 }, SoundService)
    task.spawn(function()
        local t0 = os.clock()
        while not s.IsLoaded and os.clock() - t0 < 4 do task.wait(0.1) end
        if s.IsLoaded then s:Play() Debris:AddItem(s, math.max(s.TimeLength, 1) + 1) else s:Destroy() end
    end)
    return s
end

local function inChar(p)
    local m = p:FindFirstAncestorOfClass("Model")
    while m do
        if m:FindFirstChildOfClass("Humanoid") then return true end
        m = m:FindFirstAncestorOfClass("Model")
    end
    return false
end

-- ================= الثيم =================
local Theme = { accent = Color3.fromRGB(140, 90, 255), mode = "purple" }
local accentObjs = {}
local function bindAccent(obj, prop)
    table.insert(accentObjs, { obj, prop })
    obj[prop] = Theme.accent
end
local function setAccent(c)
    Theme.accent = c
    for i = #accentObjs, 1, -1 do
        local e = accentObjs[i]
        if e[1].Parent then e[1][e[2]] = c else table.remove(accentObjs, i) end
    end
end

-- ================= ريموتات اللعبة =================
local R = {}
local function findRemote(names)
    for _, d in ipairs(RepStorage:GetDescendants()) do
        if d:IsA("RemoteEvent") or d:IsA("RemoteFunction") then
            local n = d.Name:lower()
            for _, w in ipairs(names) do if n == w then return d end end
        end
    end
end
local function loadRemotes()
    R.create = R.create or findRemote({ "creategrabline" })
    R.owner = R.owner or findRemote({ "setnetworkowner" })
    R.destroy = R.destroy or findRemote({ "destroygrabline" })
    R.spawn = R.spawn or findRemote({ "spawntoyremotefunction", "spawntoy" })
end
local function fire(r, ...)
    if not r then return false end
    local a = table.pack(...)
    return (pcall(function()
        if r:IsA("RemoteFunction") then r:InvokeServer(table.unpack(a, 1, a.n)) else r:FireServer(table.unpack(a, 1, a.n)) end
    end))
end
local function grab(part)
    fire(R.create, part, part.CFrame)
    fire(R.owner, part, part.CFrame)
end
local function drop(part) fire(R.destroy, part) end

local function holdAt(part, cf, secs)
    local t0 = os.clock()
    while os.clock() - t0 < secs and part.Parent do
        part.CFrame = cf
        pcall(function() part.AssemblyLinearVelocity = Vector3.zero end)
        RunService.Heartbeat:Wait()
    end
end

-- يجيب الجزء قدامك. اذا ما قدر من مكانك: ينتقل له، يمسكه، يرجع لمكانك ويحطه قدامك
local function fetchPart(part)
    loadRemotes()
    if not (R.create and R.owner) then notify("ما لقيت ريموتات المسك في الماب") return false end
    local root = getRoot()
    if not (root and part and part.Parent) then return false end
    local origin = root.CFrame
    local front = origin * CFrame.new(0, 0, -7)
    local function done() return part.Parent and (part.Position - front.Position).Magnitude < 10 end
    if (part.Position - root.Position).Magnitude <= 30 then
        grab(part) task.wait(0.15) holdAt(part, front, 0.35)
        if done() then drop(part) return true end
        drop(part)
    end
    root = getRoot()
    if not (root and part.Parent) then return false end
    root.CFrame = CFrame.new(part.Position + Vector3.new(0, 3, 5))
    task.wait(0.12)
    grab(part) task.wait(0.15)
    root = getRoot()
    if root then root.CFrame = origin end
    holdAt(part, front, 0.5)
    drop(part)
    return done()
end

-- ================= حسابك: علامة توثيق وبلس =================
local Tag = { verified = false, plus = false, mod = setmetatable({}, { __mode = "k" }), tick = 0 }
local function glyphs()
    return (Tag.verified and utf8.char(0xE000) or "") .. (Tag.plus and utf8.char(0xE001) or "")
end
local function scanRoots()
    local roots = {}
    local ok, cg = pcall(function() return game:GetService("CoreGui") end)
    if ok and cg then
        for _, c in ipairs(cg:GetChildren()) do
            if not c.Name:find("RAVEX") then table.insert(roots, c) end
        end
    end
    local pg = lp:FindFirstChild("PlayerGui")
    if pg then
        for _, c in ipairs(pg:GetChildren()) do
            if not c.Name:find("RAVEX") then table.insert(roots, c) end
        end
    end
    return roots
end
Updaters.tag = function(dt, t)
    if t - Tag.tick < 1.2 then return end
    Tag.tick = t
    local g = glyphs()
    local hum = getHum()
    if hum then
        local want = g ~= "" and (lp.DisplayName .. " " .. g) or lp.DisplayName
        if hum.DisplayName ~= want then pcall(function() hum.DisplayName = want end) end
    end
    local base = lp.DisplayName
    for d, b in pairs(Tag.mod) do
        if not d.Parent then
            Tag.mod[d] = nil
        elseif g == "" then
            d.Text = b
            Tag.mod[d] = nil
        else
            local want = b .. " " .. g
            if d.Text ~= want then
                if d.Text == b or d.Text:sub(1, #b + 1) == b .. " " then d.Text = want else Tag.mod[d] = nil end
            end
        end
    end
    if g == "" then return end
    for _, root in ipairs(scanRoots()) do
        for _, d in ipairs(root:GetDescendants()) do
            if (d:IsA("TextLabel") or d:IsA("TextButton")) and d.Text == base and not Tag.mod[d] then
                Tag.mod[d] = base
                d.Text = base .. " " .. g
            end
        end
    end
end
onCleanup(function()
    Tag.verified, Tag.plus = false, false
    for d, b in pairs(Tag.mod) do if d.Parent then d.Text = b end end
    local hum = getHum()
    if hum then pcall(function() hum.DisplayName = lp.DisplayName end) end
end)

-- ================= مميزات =================
local ESP = { on = false, objs = {}, tick = 0 }
local function espClear(plr)
    local o = ESP.objs[plr]
    if o then pcall(function() o.hl:Destroy() o.gui:Destroy() end) ESP.objs[plr] = nil end
end
Updaters.esp = function(dt, t)
    if t - ESP.tick < 0.25 then return end
    ESP.tick = t
    if not ESP.on then
        for plr in pairs(ESP.objs) do espClear(plr) end
        return
    end
    local root = getRoot()
    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= lp then
            local ch = plr.Character
            local head = ch and ch:FindFirstChild("Head")
            local o = ESP.objs[plr]
            if o and (o.ch ~= ch or not head) then espClear(plr) o = nil end
            if ch and head and not o then
                local hl = new("Highlight", { Adornee = ch, FillTransparency = 0.6, OutlineTransparency = 0, DepthMode = Enum.HighlightDepthMode.AlwaysOnTop }, ch)
                local gui = new("BillboardGui", { Adornee = head, Size = UDim2.fromOffset(140, 30), StudsOffset = Vector3.new(0, 2.6, 0), AlwaysOnTop = true }, head)
                local lb = new("TextLabel", {
                    BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Font = Enum.Font.GothamBold, TextSize = 14,
                    TextStrokeTransparency = 0.3, Text = plr.DisplayName,
                }, gui)
                o = { hl = hl, gui = gui, lb = lb, ch = ch }
                ESP.objs[plr] = o
            end
            if o then
                o.hl.FillColor = Theme.accent
                o.hl.OutlineColor = Theme.accent
                o.lb.TextColor3 = Theme.accent
                local r2 = ch:FindFirstChild("HumanoidRootPart")
                local d = (root and r2) and math.floor((r2.Position - root.Position).Magnitude) or 0
                o.lb.Text = plr.DisplayName .. " [" .. d .. "]"
            end
        end
    end
    for plr in pairs(ESP.objs) do if not plr.Parent then espClear(plr) end end
end
onCleanup(function() for plr in pairs(ESP.objs) do espClear(plr) end end)

local AFK = { on = false }
local function setAFK(v)
    AFK.on = v
    pcall(function()
        for _, c in ipairs(getconnections(lp.Idled)) do
            if v then c:Disable() else c:Enable() end
        end
    end)
end
connect(lp.Idled, function()
    if AFK.on then
        pcall(function() VirtualUser:CaptureController() VirtualUser:ClickButton2(Vector2.new()) end)
    end
end)
task.spawn(function()
    while task.wait(60) do
        if not AFK.on then continue end
        pcall(function() VirtualUser:CaptureController() VirtualUser:ClickButton2(Vector2.new()) end)
    end
end)
onCleanup(function() setAFK(false) end)

-- قائمة اللاعبين والتحكم
local Sel = { player = nil, toy = nil, toyText = "", item = nil }

local function selChar()
    local p = Sel.player
    local ch = p and p.Parent and p.Character
    return ch, ch and ch:FindFirstChild("HumanoidRootPart"), ch and ch:FindFirstChildOfClass("Humanoid")
end
local function bringPlayer()
    local ch, r = selChar()
    if not r then notify("اختر لاعب اول") return end
    local ok = fetchPart(r)
    notify(ok and "تم جلب اللاعب" or "ما قدرت اجيبه")
end
local function gotoPlayer()
    local ch, r = selChar()
    local root = getRoot()
    if not (r and root) then notify("اختر لاعب اول") return end
    root.CFrame = r.CFrame * CFrame.new(0, 0, 4)
end
local Spec = { on = false }
local function toggleSpectate()
    local cam = getCam()
    if Spec.on then
        Spec.on = false
        local h = getHum()
        if h then cam.CameraSubject = h end
        return
    end
    local ch, r, hum = selChar()
    if not hum then notify("اختر لاعب اول") return end
    Spec.on = true
    cam.CameraSubject = hum
end
local function copyId()
    local p = Sel.player
    if not p then notify("اختر لاعب اول") return end
    if setclipboard then setclipboard(tostring(p.UserId)) notify("تم نسخ الايدي") else notify("الايدي: " .. p.UserId) end
end

-- مسك لاعبين من بعيد
local Far = { on = false, range = 70, held = nil }
connect(UIS.InputBegan, function(i, gpe)
    if gpe or not Far.on then return end
    if i.UserInputType ~= Enum.UserInputType.MouseButton1 and i.UserInputType ~= Enum.UserInputType.Touch then return end
    local cam, root = getCam(), getRoot()
    if not root then return end
    local ray = cam:ViewportPointToRay(i.Position.X, i.Position.Y)
    local params = RaycastParams.new()
    params.FilterType = Enum.RaycastFilterType.Exclude
    params.FilterDescendantsInstances = { lp.Character }
    local res = workspace:Raycast(ray.Origin, ray.Direction * 500, params)
    local part = res and res.Instance
    local m = part and part:FindFirstAncestorOfClass("Model")
    local plr = m and Players:GetPlayerFromCharacter(m)
    if plr and (part.Position - root.Position).Magnitude <= Far.range then
        loadRemotes()
        Far.held = part
        grab(part)
    end
end)
connect(UIS.InputEnded, function(i)
    if Far.held and (i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch) then
        drop(Far.held)
        Far.held = nil
    end
end)

-- استدعاء الاشياء من القائمة
local function toyNames()
    local names, seen = {}, {}
    for _, fname in ipairs({ "Toys", "ToyModels", "MenuToys", "Items" }) do
        local f = RepStorage:FindFirstChild(fname)
        if f then
            for _, c in ipairs(f:GetChildren()) do
                if (c:IsA("Model") or c:IsA("BasePart") or c:IsA("Folder")) and not seen[c.Name] then
                    seen[c.Name] = true
                    table.insert(names, c.Name)
                end
            end
        end
    end
    table.sort(names)
    return names
end
local function spawnToy(name)
    loadRemotes()
    if not name or name == "" then notify("اختر او اكتب اسم الشيء") return end
    if not R.spawn then notify("ما لقيت ريموت الاستدعاء") return end
    local root = getRoot()
    if not root then return end
    local cf = root.CFrame * CFrame.new(0, 2, -8)
    local ok = fire(R.spawn, name, CFrame.new(cf.Position, cf.Position + root.CFrame.LookVector), Vector3.new(0, 90, 0))
    notify(ok and ("تم استدعاء " .. name) or "فشل الاستدعاء (تحقق من الاسم)")
end

-- ================= Spawn: اشياء الماب =================
local function looseObjects()
    local map = {}
    for _, d in ipairs(workspace:GetDescendants()) do
        if d:IsA("BasePart") and not d.Anchored and not d:IsA("Terrain") and d.Name ~= "Handle" and not inChar(d) and d.Size.Magnitude <= 60 then
            local m = d:FindFirstAncestorOfClass("Model")
            if m == workspace then m = nil end
            local name = m and m.Name or d.Name
            local e = map[name]
            if not e then e = { name = name, parts = {} } map[name] = e end
            table.insert(e.parts, d)
        end
    end
    local list = {}
    for _, e in pairs(map) do table.insert(list, e) end
    table.sort(list, function(a, b) return a.name < b.name end)
    return list
end
local function nearestPart(e)
    local root = getRoot()
    local best, bd
    for _, p in ipairs(e.parts) do
        if p.Parent and root then
            local d = (p.Position - root.Position).Magnitude
            if not bd or d < bd then best, bd = p, d end
        end
    end
    return best
end
local FetchBusy = false
local function fetchItem(e)
    if FetchBusy then notify("انتظر العملية الحالية") return end
    local p = e and nearestPart(e)
    if not p then notify("ما لقيت الشيء، حدّث القائمة") return end
    FetchBusy = true
    task.spawn(function()
        local ok = fetchPart(p)
        notify(ok and "تم الاستدعاء" or "ما قدرت اجيبه")
        FetchBusy = false
    end)
end
local function fetchAll()
    if FetchBusy then notify("انتظر العملية الحالية") return end
    FetchBusy = true
    task.spawn(function()
        local list = looseObjects()
        local n, okc = 0, 0
        for _, e in ipairs(list) do
            for _, p in ipairs(e.parts) do
                if n >= 60 then break end
                if p.Parent then
                    n = n + 1
                    if fetchPart(p) then okc = okc + 1 end
                    task.wait(0.1)
                end
            end
        end
        notify(string.format("انتهى: %d من %d", okc, n))
        FetchBusy = false-- ================= تاثيرات الماب =================
local LS = { red = false, ghost = false, real = false }
local LightOrig, lightFx = {}, {}
for _, k in ipairs({ "Brightness", "ClockTime", "Ambient", "OutdoorAmbient", "ExposureCompensation", "FogEnd", "FogStart", "FogColor",
    "GlobalShadows", "EnvironmentDiffuseScale", "EnvironmentSpecularScale", "ShadowSoftness", "ColorShift_Top" }) do
    pcall(function() LightOrig[k] = Lighting[k] end)
end
pcall(function() LightOrig.Technology = gethiddenproperty(Lighting, "Technology") end)
local function setL(k, v) pcall(function() Lighting[k] = v end) end
local function addFx(cls, props)
    local o = Instance.new(cls)
    for k, v in pairs(props) do pcall(function() o[k] = v end) end
    o.Name = "RAVEX_FX_" .. cls
    o.Parent = Lighting
    table.insert(lightFx, o)
    return o
end
local function applyLighting()
    for k, v in pairs(LightOrig) do
        if k == "Technology" then pcall(function() sethiddenproperty(Lighting, "Technology", v) end) else setL(k, v) end
    end
    for _, o in ipairs(lightFx) do o:Destroy() end
    lightFx = {}
    if LS.real then
        pcall(function() sethiddenproperty(Lighting, "Technology", Enum.Technology.Future) end)
        setL("Brightness", 2.6) setL("ClockTime", 14.2) setL("GlobalShadows", true) setL("ShadowSoftness", 0.18)
        setL("EnvironmentDiffuseScale", 1) setL("EnvironmentSpecularScale", 1) setL("ExposureCompensation", 0.25)
        setL("Ambient", Color3.fromRGB(80, 78, 74)) setL("OutdoorAmbient", Color3.fromRGB(125, 120, 112))
        setL("ColorShift_Top", Color3.fromRGB(255, 240, 214))
        addFx("BloomEffect", { Intensity = 0.55, Size = 32, Threshold = 0.9 })
        addFx("SunRaysEffect", { Intensity = 0.14, Spread = 0.85 })
        addFx("ColorCorrectionEffect", { Contrast = 0.16, Saturation = 0.28, Brightness = 0.02, TintColor = Color3.fromRGB(255, 248, 236) })
        addFx("DepthOfFieldEffect", { FarIntensity = 0.1, FocusDistance = 90, InFocusRadius = 60, NearIntensity = 0 })
        addFx("Atmosphere", { Density = 0.22, Offset = 0.1, Color = Color3.fromRGB(205, 195, 180), Decay = Color3.fromRGB(150, 130, 110), Glare = 0.25, Haze = 0.7 })
        pcall(function() settings().Rendering.QualityLevel = Enum.QualityLevel.Level21 end)
        pcall(function() workspace.Terrain.Decoration = true workspace.Terrain.WaterReflectance = 1 workspace.Terrain.WaterTransparency = 0.8 end)
    end
    if LS.ghost then
        setL("Brightness", 1) setL("ClockTime", 19.5)
        setL("Ambient", Color3.fromRGB(45, 45, 62)) setL("OutdoorAmbient", Color3.fromRGB(50, 50, 70))
        setL("FogColor", Color3.fromRGB(20, 20, 32)) setL("FogStart", 60) setL("FogEnd", 520)
        addFx("ColorCorrectionEffect", { TintColor = Color3.fromRGB(215, 215, 240), Saturation = -0.2 })
    end
    if LS.red then
        setL("ClockTime", 18) setL("Brightness", 1.4)
        setL("Ambient", Color3.fromRGB(100, 12, 12)) setL("OutdoorAmbient", Color3.fromRGB(120, 16, 16))
        setL("FogColor", Color3.fromRGB(110, 8, 8)) setL("FogStart", 80) setL("FogEnd", 700)
        addFx("Atmosphere", { Density = 0.55, Offset = 0.3, Color = Color3.fromRGB(255, 40, 40), Decay = Color3.fromRGB(150, 0, 0), Glare = 0, Haze = 2.6 })
        addFx("ColorCorrectionEffect", { TintColor = Color3.fromRGB(255, 150, 150), Saturation = 0.1, Contrast = 0.08 })
    end
end
onCleanup(function() for k in pairs(LS) do LS[k] = false end applyLighting() end)

-- مطر احمر
local Rain = { part = nil, sound = nil }
local function rainStop()
    if Rain.part then Rain.part:Destroy() Rain.part = nil end
    if Rain.sound then Rain.sound:Destroy() Rain.sound = nil end
end
local function redOn()
    rainStop()
    LS.red = true
    applyLighting()
    local p = new("Part", { Size = Vector3.new(140, 1, 140), Anchored = true, Transparency = 1, CanCollide = false, CanQuery = false, CanTouch = false }, workspace)
    new("ParticleEmitter", {
        Color = ColorSequence.new(Color3.fromRGB(220, 0, 10)), Rate = 1800, Lifetime = NumberRange.new(1.2, 1.6),
        Speed = NumberRange.new(70, 90), EmissionDirection = Enum.NormalId.Bottom, SpreadAngle = Vector2.new(4, 4),
        Size = NumberSequence.new(0.14), Transparency = NumberSequence.new(0.3), LightEmission = 0.5,
        Acceleration = Vector3.new(8, -30, 0), Shape = Enum.ParticleEmitterShape.Box,
    }, p)
    Rain.part = p
    Rain.sound = new("Sound", { SoundId = CONFIG.RAIN_SOUND, Volume = 1, Looped = true }, SoundService)
    Rain.sound:Play()
end
local function redOff()
    LS.red = false
    rainStop()
    applyLighting()
end
Updaters.rain = function()
    if Rain.part then Rain.part.CFrame = CFrame.new(getCam().CFrame.Position + Vector3.new(0, 45, 0)) end
end
onCleanup(rainStop)

-- اشباح + تفجيع
local Ghosts = { list = {}, cd = 0, count = 5 }
local function groundY(x, y, z)
    local params = RaycastParams.new()
    params.FilterType = Enum.RaycastFilterType.Exclude
    params.FilterDescendantsInstances = { lp.Character }
    local r = workspace:Raycast(Vector3.new(x, y + 60, z), Vector3.new(0, -220, 0), params)
    return r and r.Position.Y or y
end
local function makeGhost(pos)
    local m = new("Model", { Name = "RAVEX_Ghost" })
    local parts = {}
    local function gp(size, off, color, mat, base)
        local p = new("Part", { Shape = Enum.PartType.Ball, Size = size, Color = color, Material = mat, Anchored = true,
            CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false, Transparency = 1 }, m)
        table.insert(parts, { part = p, off = off, base = base })
        return p
    end
    local white, black = Color3.fromRGB(235, 240, 255), Color3.fromRGB(5, 5, 10)
    local body = gp(Vector3.new(4, 5.2, 4), Vector3.new(0, 0, 0), white, Enum.Material.Neon, 0.35)
    gp(Vector3.new(3.2, 3, 3.2), Vector3.new(0, -2.5, 0.2), white, Enum.Material.Neon, 0.55)
    gp(Vector3.new(2, 2, 2), Vector3.new(0, -4, 0.6), white, Enum.Material.Neon, 0.75)
    gp(Vector3.new(0.7, 0.95, 0.5), Vector3.new(-0.85, 0.7, -1.8), black, Enum.Material.SmoothPlastic, 0)
    gp(Vector3.new(0.7, 0.95, 0.5), Vector3.new(0.85, 0.7, -1.8), black, Enum.Material.SmoothPlastic, 0)
    gp(Vector3.new(0.9, 1.3, 0.5), Vector3.new(0, -0.7, -1.85), black, Enum.Material.SmoothPlastic, 0)
    local light = new("PointLight", { Color = Color3.fromRGB(170, 200, 255), Range = 18, Brightness = 0 }, body)
    m.Parent = workspace
    return { model = m, parts = parts, light = light, pos = pos, born = os.clock(), life = 4 + math.random() * 3,
        vel = Vector3.new(math.random(-10, 10) / 10, 0, math.random(-10, 10) / 10), seed = math.random() * 6 }
end
local function clearGhosts() for _, g in ipairs(Ghosts.list) do g.model:Destroy() end Ghosts.list = {} end
onCleanup(clearGhosts)

local Scare = { gui = nil, nextAt = 0 }
local function jumpscare()
    if Scare.gui then return end
    local gui = new("ScreenGui", { Name = "RAVEX_Scare", IgnoreGuiInset = true, DisplayOrder = 5000, ResetOnSpawn = false }, guiParent())
    Scare.gui = gui
    local bg = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0), BorderSizePixel = 0 }, gui)
    local face = new("Frame", {
        AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.16, 0.32),
        BackgroundColor3 = Color3.fromRGB(232, 232, 240), BorderSizePixel = 0,
    }, bg)
    new("UICorner", { CornerRadius = UDim.new(0.5, 0) }, face)
    local function oval(px, py, sx, sy, color)
        local f = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(px, py), Size = UDim2.fromScale(sx, sy), BackgroundColor3 = color, BorderSizePixel = 0 }, face)
        new("UICorner", { CornerRadius = UDim.new(0.5, 0) }, f)
        return f
    end
    local black = Color3.new(0, 0, 0)
    oval(0.3, 0.34, 0.22, 0.2, black)
    oval(0.7, 0.34, 0.22, 0.2, black)
    oval(0.3, 0.34, 0.07, 0.07, Color3.fromRGB(255, 0, 0))
    oval(0.7, 0.34, 0.07, 0.07, Color3.fromRGB(255, 0, 0))
    oval(0.5, 0.72, 0.5, 0.36, black)
    playSnd(CONFIG.SCREAM_SOUND, 10)
    task.delay(0.4, function() playSnd(CONFIG.LAUGH_SOUND, 6) end)
    task.spawn(function()
        TweenService:Create(face, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Size = UDim2.fromScale(0.5, 1) }):Play()
        local t0 = os.clock()
        while os.clock() - t0 < 1.4 and gui.Parent do
            face.Position = UDim2.fromScale(0.5 + (math.random() - 0.5) * 0.03, 0.5 + (math.random() - 0.5) * 0.03)
            task.wait(0.03)
        end
        gui:Destroy()
        Scare.gui = nil
    end)
end
onCleanup(function() if Scare.gui then Scare.gui:Destroy() Scare.gui = nil end end)

local function ghostOn()
    LS.ghost = true
    Scare.nextAt = os.clock() + 12
    applyLighting()
end
local function ghostOff()
    LS.ghost = false
    clearGhosts()
    applyLighting()
end
Updaters.ghosts = function(dt, t)
    if not LS.ghost then return end
    local root = getRoot()
    if not root then return end
    if #Ghosts.list < Ghosts.count and t > Ghosts.cd then
        Ghosts.cd = t + 0.7
        local a, d = math.random() * math.pi * 2, 30 + math.random() * 80
        local x, z = root.Position.X + math.cos(a) * d, root.Position.Z + math.sin(a) * d
        table.insert(Ghosts.list, makeGhost(Vector3.new(x, groundY(x, root.Position.Y, z) + 4 + math.random() * 3, z)))
    end
    for i = #Ghosts.list, 1, -1 do
        local g = Ghosts.list[i]
        local age = os.clock() - g.born
        if age >= g.life then
            g.model:Destroy()
            table.remove(Ghosts.list, i)
        else
            local alpha = math.clamp(math.min(age / 0.9, (g.life - age) / 0.9), 0, 1)
            g.pos = g.pos + g.vel * dt
            local p = g.pos + Vector3.new(0, math.sin(t * 1.3 + g.seed) * 0.6, 0)
            local base = CFrame.lookAt(p, Vector3.new(root.Position.X, p.Y, root.Position.Z))
            for _, e in ipairs(g.parts) do
                e.part.CFrame = base * CFrame.new(e.off)
                e.part.Transparency = 1 - (1 - e.base) * alpha
            end
            g.light.Brightness = 1.6 * alpha
        end
    end
    local hum = getHum()
    if t > Scare.nextAt and hum and hum.MoveDirection.Magnitude > 0.1 then
        Scare.nextAt = t + math.random(25, 60)
        jumpscare()
    end
end

-- ================= الحلقة الرئيسية =================
local rainbowT = 0
connect(RunService.Heartbeat, function(dt)
    local t = os.clock()
    if Theme.mode == "rainbow" then
        rainbowT = rainbowT + dt * 0.15
        setAccent(Color3.fromHSV(rainbowT % 1, 0.65, 1))
    end
    for _, fn in pairs(Updaters) do
        local ok, err = pcall(fn, dt, t)
        if not ok and not genv.RavexWarned then genv.RavexWarned = true warn("[RAVEX] " .. tostring(err)) end
    end
end)

-- ================= شاشة التحميل =================
local function showLoading(onDone)
    local gui = new("ScreenGui", { Name = "RAVEX_Loading", IgnoreGuiInset = true, DisplayOrder = 4000, ResetOnSpawn = false }, guiParent())
    local bg = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(8, 6, 16), BorderSizePixel = 0 }, gui)
    new("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.fromRGB(18, 10, 36), Color3.fromRGB(5, 4, 10)) }, bg)

    local holder = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(340, 330), BackgroundTransparency = 1 }, bg)
    local ringBox = new("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 0), Size = UDim2.fromOffset(160, 160), BackgroundTransparency = 1 }, holder)
    local fallback = new("TextLabel", {
        AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(110, 110), BackgroundTransparency = 1,
        Text = "R", Font = Enum.Font.GothamBlack, TextSize = 80,
    }, ringBox)
    bindAccent(fallback, "TextColor3")
    new("ImageLabel", {
        AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(110, 110),
        BackgroundTransparency = 1, Image = CONFIG.STICKER, ScaleType = Enum.ScaleType.Fit, ZIndex = 2,
    }, ringBox)
    local ring = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(150, 150), BackgroundTransparency = 1, ZIndex = 3 }, ringBox)
    new("UICorner", { CornerRadius = UDim.new(0.5, 0) }, ring)
    local stroke = new("UIStroke", { Thickness = 5, Color = Color3.new(1, 1, 1) }, ring)
    bindAccent(stroke, "Color")
    local grad = new("UIGradient", {
        Transparency = NumberSequence.new({
            NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.4, 0.15),
            NumberSequenceKeypoint.new(0.41, 1), NumberSequenceKeypoint.new(1, 1),
        }),
    }, stroke)

    local title = new("TextLabel", {
        AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 175), Size = UDim2.fromOffset(340, 50), BackgroundTransparency = 1,
        Text = "RAVEX hub", Font = Enum.Font.GothamBlack, TextSize = 44,
    }, holder)
    bindAccent(title, "TextColor3")
    local phrase = new("TextLabel", {
        AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 232), Size = UDim2.fromOffset(340, 24), BackgroundTransparency = 1,
        Text = "", Font = Enum.Font.GothamMedium, TextSize = 16, TextColor3 = Color3.fromRGB(200, 195, 215),
    }, holder)
    local barBg = new("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 272), Size = UDim2.fromOffset(240, 6), BackgroundColor3 = Color3.fromRGB(40, 34, 60), BorderSizePixel = 0 }, holder)
    corner(barBg, 3)
    local bar = new("Frame", { Size = UDim2.fromScale(0, 1), BorderSizePixel = 0 }, barBg)
    bindAccent(bar, "BackgroundColor3")
    corner(bar, 3)

    local spin = RunService.RenderStepped:Connect(function(dt) grad.Rotation = (grad.Rotation + dt * 360) % 360 end)
    local phrases = { "نظبط الاقسام...", "نظبط الازرار...", "نجهّز المميزات...", "نحمّل التأثيرات...", "نجهّز الواجهة...", "شوي ونخلص..." }
    task.spawn(function()
        TweenService:Create(bar, TweenInfo.new(CONFIG.LOAD_SECONDS, Enum.EasingStyle.Quad), { Size = UDim2.fromScale(1, 1) }):Play()
        local per = CONFIG.LOAD_SECONDS / #phrases
        for _, ph in ipairs(phrases) do phrase.Text = ph task.wait(per) end
        local fade = TweenInfo.new(0.5)
        for _, o in ipairs(gui:GetDescendants()) do
            if o:IsA("Frame") then TweenService:Create(o, fade, { BackgroundTransparency = 1 }):Play()
            elseif o:IsA("TextLabel") then TweenService:Create(o, fade, { TextTransparency = 1 }):Play()
            elseif o:IsA("ImageLabel") then TweenService:Create(o, fade, { ImageTransparency = 1 }):Play() end
        end
        task.wait(0.55)
        spin:Disconnect()
        gui:Destroy()
        onDone()
    end)
    onCleanup(function() pcall(function() spin:Disconnect() end) pcall(function() gui:Destroy() end) end)-- ================= الواجهة الرئيسية =================
local UI = { lock = false }
local BG, CARD, TXT, SUB = Color3.fromRGB(16, 13, 26), Color3.fromRGB(28, 23, 44), Color3.fromRGB(235, 232, 245), Color3.fromRGB(150, 144, 170)

local function buildUI()
    local gui = new("ScreenGui", { Name = "RAVEX_UI", ResetOnSpawn = false, DisplayOrder = 800 }, guiParent())
    local vp = getCam().ViewportSize
    local W, H = math.min(560, vp.X * 0.86), math.min(340, vp.Y * 0.86)
    local main = new("Frame", {
        AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(W, H),
        BackgroundColor3 = BG, BorderSizePixel = 0, Active = true, ClipsDescendants = true,
    }, gui)
    corner(main, 14)
    local ms = new("UIStroke", { Thickness = 2, Color = Theme.accent }, main)
    bindAccent(ms, "Color")

    -- شريط العنوان
    local top = new("Frame", { Size = UDim2.new(1, 0, 0, 42), BackgroundColor3 = CARD, BorderSizePixel = 0 }, main)
    local ttl = new("TextLabel", {
        Position = UDim2.fromOffset(14, 0), Size = UDim2.new(1, -70, 1, 0), BackgroundTransparency = 1, Text = "RAVEX hub",
        Font = Enum.Font.GothamBlack, TextSize = 20, TextXAlignment = Enum.TextXAlignment.Left,
    }, top)
    bindAccent(ttl, "TextColor3")

    -- زر الاغلاق الحديث (ازرار دائري بايقونة تشغيل/اطفاء مرسومة، او صورتك من CONFIG.CLOSE_IMAGE)
    local close = new("TextButton", {
        AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -8, 0.5, 0), Size = UDim2.fromOffset(30, 30),
        BackgroundColor3 = Color3.fromRGB(200, 40, 60), Text = "", AutoButtonColor = false,
    }, top)
    corner(close, 15)
    if CONFIG.CLOSE_IMAGE then
        new("ImageLabel", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(18, 18), BackgroundTransparency = 1, Image = CONFIG.CLOSE_IMAGE }, close)
    else
        local ringI = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.55, 0), Size = UDim2.fromOffset(14, 14), BackgroundTransparency = 1 }, close)
        corner(ringI, 7)
        new("UIStroke", { Thickness = 2, Color = Color3.new(1, 1, 1) }, ringI)
        new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, -8), Size = UDim2.fromOffset(6, 5), BackgroundColor3 = Color3.fromRGB(200, 40, 60), BorderSizePixel = 0 }, close)
        local line = new("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 5), Size = UDim2.fromOffset(2, 9), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0 }, close)
        corner(line, 1)
    end
    close.MouseEnter:Connect(function() TweenService:Create(close, TweenInfo.new(0.15), { BackgroundColor3 = Color3.fromRGB(235, 60, 80) }):Play() end)
    close.MouseLeave:Connect(function() TweenService:Create(close, TweenInfo.new(0.15), { BackgroundColor3 = Color3.fromRGB(200, 40, 60) }):Play() end)
    close.MouseButton1Click:Connect(function()
        TweenService:Create(main, TweenInfo.new(0.2), { Size = UDim2.fromOffset(W, 0) }):Play()
        task.wait(0.22)
        if genv.RavexUnload then genv.RavexUnload() end
    end)

    -- سحب النافذة
    local dragging, startIn, startPos
    top.InputBegan:Connect(function(i)
        if UI.lock then return end
        if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
            dragging, startIn, startPos = true, i.Position, main.Position
        end
    end)
    connect(UIS.InputChanged, function(i)
        if dragging and not UI.lock and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then
            local d = i.Position - startIn
            main.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y)
        end
    end)
    connect(UIS.InputEnded, function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then dragging = false end
    end)

    -- التبويبات
    local tabsF = new("ScrollingFrame", {
        Position = UDim2.fromOffset(8, 50), Size = UDim2.new(0, 112, 1, -58), BackgroundTransparency = 1, BorderSizePixel = 0,
        ScrollBarThickness = 0, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y,
    }, main)
    new("UIListLayout", { Padding = UDim.new(0, 6) }, tabsF)
    local content = new("Frame", { Position = UDim2.fromOffset(128, 50), Size = UDim2.new(1, -136, 1, -58), BackgroundTransparency = 1 }, main)

    local tabs = {}
    local function selectTab(t)
        for _, x in ipairs(tabs) do
            x.page.Visible = (x == t)
            x.btn.BackgroundColor3 = (x == t) and Theme.accent or CARD
            x.btn.TextColor3 = (x == t) and Color3.new(1, 1, 1) or SUB
        end
    end
    local function addTab(name)
        local btn = new("TextButton", {
            Size = UDim2.new(1, 0, 0, 34), BackgroundColor3 = CARD, Text = name, Font = Enum.Font.GothamBold, TextSize = 13,
            TextColor3 = SUB, AutoButtonColor = false, BorderSizePixel = 0,
        }, tabsF)
        corner(btn, 8)
        local page = new("ScrollingFrame", {
            Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 3,
            CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, Visible = false,
        }, content)
        new("UIListLayout", { Padding = UDim.new(0, 6) }, page)
        new("UIPadding", { PaddingRight = UDim.new(0, 6) }, page)
        local t = { btn = btn, page = page }
        table.insert(tabs, t)
        btn.MouseButton1Click:Connect(function() selectTab(t) end)
        return page
    end

    -- ---------- عناصر ----------
    local function row(page, h)
        local f = new("Frame", { Size = UDim2.new(1, 0, 0, h or 44), BackgroundColor3 = CARD, BorderSizePixel = 0 }, page)
        corner(f, 8)
        return f
    end
    local function labels(f, title, desc)
        new("TextLabel", {
            Position = UDim2.fromOffset(12, desc and 5 or 0), Size = UDim2.new(1, -80, 0, desc and 18 or 44), BackgroundTransparency = 1,
            Text = title, Font = Enum.Font.GothamBold, TextSize = 14, TextColor3 = TXT, TextXAlignment = Enum.TextXAlignment.Left,
        }, f)
        if desc then
            new("TextLabel", {
                Position = UDim2.fromOffset(12, 22), Size = UDim2.new(1, -80, 0, 16), BackgroundTransparency = 1,
                Text = desc, Font = Enum.Font.Gotham, TextSize = 11, TextColor3 = SUB, TextXAlignment = Enum.TextXAlignment.Left,
            }, f)
        end
    end
    local function toggle(page, title, desc, fn)
        local f = row(page)
        labels(f, title, desc)
        local sw = new("TextButton", {
            AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -12, 0.5, 0), Size = UDim2.fromOffset(44, 24),
            BackgroundColor3 = Color3.fromRGB(55, 50, 75), Text = "", AutoButtonColor = false,
        }, f)
        corner(sw, 12)
        local knob = new("Frame", { Position = UDim2.fromOffset(3, 3), Size = UDim2.fromOffset(18, 18), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0 }, sw)
        corner(knob, 9)
        local on = false
        local function set(v)
            on = v
            TweenService:Create(knob, TweenInfo.new(0.15), { Position = v and UDim2.fromOffset(23, 3) or UDim2.fromOffset(3, 3) }):Play()
            sw.BackgroundColor3 = v and Theme.accent or Color3.fromRGB(55, 50, 75)
        end
        sw.MouseButton1Click:Connect(function()
            local v = not on
            set(v)
            local ok, res = pcall(fn, v)
            if not ok then warn("[RAVEX] " .. tostring(res)) notify("خطأ: " .. tostring(res)) set(false)
            elseif v and res == false then set(false) end
        end)
        return { set = set }
    end
    local function button(page, title, fn, desc)
        local f = row(page, desc and 44 or 38)
        local b = new("TextButton", {
            Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "", AutoButtonColor = false,
        }, f)
        labels(f, title, desc)
        local arrow = new("TextLabel", {
            AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -12, 0.5, 0), Size = UDim2.fromOffset(20, 20), BackgroundTransparency = 1,
            Text = "›", Font = Enum.Font.GothamBlack, TextSize = 22,
        }, f)
        bindAccent(arrow, "TextColor3")
        b.MouseButton1Click:Connect(function()
            TweenService:Create(f, TweenInfo.new(0.1), { BackgroundColor3 = Color3.fromRGB(45, 38, 70) }):Play()
            task.delay(0.12, function() TweenService:Create(f, TweenInfo.new(0.15), { BackgroundColor3 = CARD }):Play() end)
            local ok, err = pcall(fn)
            if not ok then warn("[RAVEX] " .. tostring(err)) notify("خطأ: " .. tostring(err)) end
        end)
    end
    local function input(page, placeholder, fn)
        local f = row(page, 36)
        local tb = new("TextBox", {
            Position = UDim2.fromOffset(10, 4), Size = UDim2.new(1, -20, 1, -8), BackgroundTransparency = 1, Text = "", PlaceholderText = placeholder,
            PlaceholderColor3 = SUB, TextColor3 = TXT, Font = Enum.Font.Gotham, TextSize = 13, ClearTextOnFocus = false, TextXAlignment = Enum.TextXAlignment.Left,
        }, f)
        tb:GetPropertyChangedSignal("Text"):Connect(function() fn(tb.Text) end)
    end

    -- قائمة منسدلة صغيرة (تستعمل للاعبين وللاشياء). items = { {text=, sub=, icon=, value=} }
    local function picker(page, title, getItems, onPick)
        local box = new("Frame", { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1 }, page)
        new("UIListLayout", { Padding = UDim.new(0, 4) }, box)
        local head = new("TextButton", { Size = UDim2.new(1, 0, 0, 38), BackgroundColor3 = CARD, Text = "", AutoButtonColor = false, BorderSizePixel = 0 }, box)
        corner(head, 8)
        local hIcon = new("ImageLabel", { Position = UDim2.fromOffset(8, 8), Size = UDim2.fromOffset(22, 22), BackgroundTransparency = 1, Visible = false }, head)
        corner(hIcon, 11)
        local hText = new("TextLabel", {
            Position = UDim2.fromOffset(12, 0), Size = UDim2.new(1, -60, 1, 0), BackgroundTransparency = 1, Text = title,
            Font = Enum.Font.GothamBold, TextSize = 12, TextColor3 = TXT, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd,
        }, head)
        local hSub = new("TextLabel", {
            AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -26, 0.5, 0), Size = UDim2.fromOffset(80, 16), BackgroundTransparency = 1, Text = "",
            Font = Enum.Font.Gotham, TextSize = 10, TextColor3 = SUB, TextXAlignment = Enum.TextXAlignment.Right,
        }, head)
        local chev = new("TextLabel", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -8, 0.5, 0), Size = UDim2.fromOffset(16, 16), BackgroundTransparency = 1, Text = "▾", Font = Enum.Font.GothamBold, TextSize = 14 }, head)
        bindAccent(chev, "TextColor3")
        local list = new("ScrollingFrame", {
            Size = UDim2.new(1, 0, 0, 120), BackgroundColor3 = Color3.fromRGB(22, 18, 36), BorderSizePixel = 0, Visible = false,
            ScrollBarThickness = 3, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y,
        }, box)
        corner(list, 8)
        new("UIListLayout", { Padding = UDim.new(0, 2) }, list)
        new("UIPadding", { PaddingTop = UDim.new(0, 3), PaddingLeft = UDim.new(0, 3), PaddingRight = UDim.new(0, 3) }, list)
        local api = {}
        local function choose(it)
            hText.Text = it.text
            hSub.Text = it.sub or ""
            hIcon.Visible = it.icon ~= nil
            if it.icon then hIcon.Image = it.icon hText.Position = UDim2.fromOffset(36, 0) else hText.Position = UDim2.fromOffset(12, 0) end
            list.Visible = false
            pcall(onPick, it)
        end
        function api.refresh()
            for _, c in ipairs(list:GetChildren()) do if c:IsA("TextButton") then c:Destroy() end end
            local items = getItems()
            if #items == 0 then
                new("TextLabel", { Size = UDim2.new(1, 0, 0, 24), BackgroundTransparency = 1, Text = "ما في عناصر", Font = Enum.Font.Gotham, TextSize = 11, TextColor3 = SUB }, list)
            end
            for _, it in ipairs(items) do
                local b = new("TextButton", { Size = UDim2.new(1, 0, 0, 26), BackgroundColor3 = CARD, Text = "", AutoButtonColor = false, BorderSizePixel = 0 }, list)
                corner(b, 6)
                local tx = 6
                if it.icon then
                    local im = new("ImageLabel", { Position = UDim2.fromOffset(4, 3), Size = UDim2.fromOffset(20, 20), BackgroundTransparency = 1, Image = it.icon }, b)
                    corner(im, 10)
                    tx = 30
                end
                new("TextLabel", {
                    Position = UDim2.fromOffset(tx, 0), Size = UDim2.new(1, -tx - 70, 1, 0), BackgroundTransparency = 1, Text = it.text, Font = Enum.Font.GothamMedium,
                    TextSize = 12, TextColor3 = TXT, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd,
                }, b)
                new("TextLabel", {
                    AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -6, 0.5, 0), Size = UDim2.fromOffset(64, 14), BackgroundTransparency = 1, Text = it.sub or "",
                    Font = Enum.Font.Gotham, TextSize = 10, TextColor3 = SUB, TextXAlignment = Enum.TextXAlignment.Right,
                }, b)
                b.MouseButton1Click:Connect(function() choose(it) end)
            end
        end
        head.MouseButton1Click:Connect(function()
            list.Visible = not list.Visible
            if list.Visible then api.refresh() end
        end)
        return api
    end

    -- ---------- الواجهة: الاقسام ----------
    local pAcc = addTab("حسابك")
    local pFeat = addTab("مميزات")
    local pSpawn = addTab("Spawn")
    local pFx = addTab("تاثيرات الماب")
    local pSet = addTab("اعدادات")

    -- حسابك
    toggle(pAcc, "علامة التوثيق", "تظهر جنب اسمك في اللعبة والليدر بورد (عندك انت فقط)", function(v) Tag.verified = v Tag.tick = 0 end)
    toggle(pAcc, "علامة بلس", "علامة بلس جنب اسمك في اللعبة والليدر بورد (عندك انت فقط)", function(v) Tag.plus = v Tag.tick = 0 end)

    -- مميزات
    toggle(pFeat, "ESP على اللاعبين", "تحديد وأسماء ومسافة لكل اللاعبين", function(v) ESP.on = v end)
    toggle(pFeat, "منع الطرد بسبب الخمول", "يمنع روبلوكس يطردك لما تقف", function(v) setAFK(v) end)

    local toyPick = picker(pFeat, "اختر شيء للاستدعاء (خشبة...)", function()
        local out = {}
        for _, n in ipairs(toyNames()) do table.insert(out, { text = n, value = n }) end
        return out
    end, function(it) Sel.toy = it.value end)
    input(pFeat, "او اكتب اسم الشيء هنا", function(t) Sel.toyText = t end)
    button(pFeat, "استدعاء", function()
        spawnToy(Sel.toyText ~= "" and Sel.toyText or Sel.toy)
    end, "يجيب الشيء المختار قدامك (حقيقي من اللعبة)")

    local plrPick = picker(pFeat, "اختر لاعب", function()
        local out = {}
        for _, p in ipairs(Players:GetPlayers()) do
            if p ~= lp then
                table.insert(out, {
                    text = p.DisplayName, sub = tostring(p.UserId), value = p,
                    icon = "rbxthumb://type=AvatarHeadShot&id=" .. p.UserId .. "&w=48&h=48",
                })
            end
        end
        return out
    end, function(it) Sel.player = it.value end)
    button(pFeat, "Bring", bringPlayer, "ينتقل للاعب ويمسكه ويجيبه عندك")
    button(pFeat, "انتقال للاعب", gotoPlayer)
    button(pFeat, "مراقبة اللاعب (تشغيل/ايقاف)", toggleSpectate)
    button(pFeat, "نسخ الايدي", copyId)
    toggle(pFeat, "مسك لاعبين من بعيد", "اضغط على لاعب قريب (حتى 70 ستود) عشان تمسكه", function(v) Far.on = v end)

    -- Spawn
    local itemPick = picker(pSpawn, "اشياء الماب المرميه", function()
        local out = {}
        for _, e in ipairs(looseObjects()) do
            table.insert(out, { text = e.name, sub = "x" .. #e.parts, value = e })
        end
        return out
    end, function(it) Sel.item = it.value end)
    button(pSpawn, "استدعاء", function() fetchItem(Sel.item) end, "يجيب الشيء قدامك، واذا ما قدر ينتقل له ويرجعه")
    button(pSpawn, "استدعاء جميع الاشياء", fetchAll, "ينقل كل شيء قدامك واحد واحد (حتى 60)")

    -- تاثيرات
    toggle(pFx, "سماء حمراء ومطر احمر", "محلي: سماء واجواء حمراء ومطر احمر", function(v) if v then redOn() else redOff() end end)
    toggle(pFx, "تاثير الاشباح", "ظلام خفيف واشباح، وكل شوي تفجيع مفاجئ لك", function(v) if v then ghostOn() else ghostOff() end end)
    toggle(pFx, "جودة واقعية", "اضاءة وظلال وتفاصيل واقعية (Future) بدون صبغة زرقاء", function(v) LS.real = v applyLighting() end)

    -- اعدادات
    picker(pSet, "لون الواجهة", function()
        return {
            { text = "بنفسجي", value = "purple" }, { text = "زيتوني", value = "olive" },
            { text = "احمر", value = "red" }, { text = "قوس قزح", value = "rainbow" },
        }
    end, function(it)
        Theme.mode = it.value
        if it.value == "purple" then setAccent(Color3.fromRGB(140, 90, 255))
        elseif it.value == "olive" then setAccent(Color3.fromRGB(150, 160, 50))
        elseif it.value == "red" then setAccent(Color3.fromRGB(235, 55, 70)) end
    end)
    toggle(pSet, "تثبيت الواجهة", "ما تقدر تحرك الواجهة", function(v) UI.lock = v end)

    -- اشعارات صغيرة
    local toast = new("TextLabel", {
        AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -8), Size = UDim2.fromOffset(260, 26), BackgroundColor3 = Color3.fromRGB(10, 8, 18),
        BackgroundTransparency = 1, TextTransparency = 1, Text = "", Font = Enum.Font.GothamBold, TextSize = 12, TextColor3 = TXT, ZIndex = 10,
    }, main)
    corner(toast, 8)
    local token = 0
    notifyFn = function(text)
        token = token + 1
        local my = token
        toast.Text = text
        TweenService:Create(toast, TweenInfo.new(0.15), { BackgroundTransparency = 0.1, TextTransparency = 0 }):Play()
        task.delay(2.6, function()
            if my == token then TweenService:Create(toast, TweenInfo.new(0.3), { BackgroundTransparency = 1, TextTransparency = 1 }):Play() end
        end)
    end

    selectTab(tabs[1])
    main.Size = UDim2.fromOffset(W, 0)
    TweenService:Create(main, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Size = UDim2.fromOffset(W, H) }):Play()
    onCleanup(function() gui:Destroy() end)
    return gui
end

-- ================= التنظيف =================
genv.RavexUnload = function()
    for _, fn in ipairs(cleanups) do pcall(fn) end
    for _, c in ipairs(conns) do pcall(function() c:Disconnect() end) end
    conns, cleanups = {}, {}
    genv.RavexUnload = nil
end

showLoading(function()
    local ok, err = pcall(buildUI)
    if not ok then
        warn("[RAVEX] فشل بناء الواجهة: " .. tostring(err))
        pcall(function()
            game:GetService("StarterGui"):SetCore("SendNotification", { Title = "RAVEX hub", Text = "خطأ بالواجهة: " .. tostring(err), Duration = 10 })
        end)
    end
end)
end
    end)
end
