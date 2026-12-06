--[[
    Nova Hub | Brookhaven RP | WindUI
    الاقسام: محرك البلوكات | سكنات | تاثيرات الخريطة | حماية | اعدادات
]]

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local Lighting = game:GetService("Lighting")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")
local SoundService = game:GetService("SoundService")
local HttpService = game:GetService("HttpService")
local RepStorage = game:GetService("ReplicatedStorage")
local lp = Players.LocalPlayer
local mouse = lp:GetMouse()
local function getCam() return workspace.CurrentCamera end

local genv = (getgenv and getgenv()) or _G
if genv.NovaBHUnload then pcall(genv.NovaBHUnload) end

-- ================= الاعدادات (عدّلها اذا احتجت) =================
local CONFIG = {
    -- ريموت لبس الاكسسوارات في اللعبة. اتركه nil ليبحث عنه السكربت تلقائيا
    -- مثال: WearRemote = game:GetService("ReplicatedStorage").Remotes.Wear
    WearRemote = nil,
    NormalSkinUser = "2zaid_2",
    RAIN_SOUND = "rbxassetid://9120386436",    -- غيّر الرقم اذا ما اشتغل الصوت
    THUNDER_SOUND = "rbxassetid://5946153246", -- غيّر الرقم اذا ما اشتغل الصوت
    SKIN_PICK = 5,                              -- كم قطعة تلبس من نتائج الكتالوج
    SKIN_KEYWORDS = {
        random = { "hoodie", "jacket", "hat", "wings", "mask", "crown", "backpack", "scarf", "glasses", "sword", "horns", "cape" },
        gojo = { "gojo", "satoru gojo", "jujutsu kaisen gojo" },
        fish = { "fish", "shark", "goldfish", "fish head" },
        pro = { "samurai", "cyber", "armor", "knight", "ninja", "dark lord" },
    },
}

local WindUI
local conns, cleanups, Updaters = {}, {}, {}
local function connect(sig, fn) local c = sig:Connect(fn) table.insert(conns, c) return c end
local function onCleanup(fn) table.insert(cleanups, fn) end

-- ================= ادوات =================
local function new(cls, props, parent)
    local o = Instance.new(cls)
    for k, v in pairs(props or {}) do o[k] = v end
    if parent then o.Parent = parent end
    return o
end
local function getChar() return lp.Character end
local function getRoot() local c = lp.Character return c and c:FindFirstChild("HumanoidRootPart") end
local function getHead() local c = lp.Character return c and c:FindFirstChild("Head") end
local function getHum() local c = lp.Character return c and c:FindFirstChildOfClass("Humanoid") end
local function notify(text)
    pcall(function() WindUI:Notify({ Title = "Nova Hub", Content = text, Duration = 4 }) end)
end
local function playSnd(id, vol, loop)
    if not id or id == "" then return end
    local s = new("Sound", { SoundId = id, Volume = vol or 1, Looped = loop or false }, SoundService)
    task.spawn(function()
        local t0 = os.clock()
        while not s.IsLoaded and os.clock() - t0 < 4 do task.wait(0.1) end
        if s.IsLoaded then s:Play() if not loop then Debris:AddItem(s, math.max(s.TimeLength, 1) + 1) end
        else notify("الصوت ما اشتغل، غيّر رقمه في CONFIG") s:Destroy() end
    end)
    return s
end

-- ================= اختيار الاشياء الصالحة للتحريك =================
local function inChar(p)
    local m = p:FindFirstAncestorOfClass("Model")
    while m do
        if m:FindFirstChildOfClass("Humanoid") then return true end
        m = m:FindFirstAncestorOfClass("Model")
    end
    return false
end

local occCache = setmetatable({}, { __mode = "k" })
local function modelOccupied(m)
    if occCache[m] ~= nil then return occCache[m] end
    local r = false
    for _, d in ipairs(m:GetDescendants()) do
        if (d:IsA("Seat") or d:IsA("VehicleSeat")) and d.Occupant then r = true break end
    end
    occCache[m] = r
    return r
end
local function clearOccCache() occCache = setmetatable({}, { __mode = "k" }) end

-- يتجنب: الشخصيات، والمركبات اللي فيها احد جالس
local Holder = { held = {} }
local function canTake(p)
    if not p:IsA("BasePart") or p:IsA("Terrain") then return false end
    if Holder.held[p] or inChar(p) then return false end
    if (p:IsA("Seat") or p:IsA("VehicleSeat")) and p.Occupant then return false end
    local m = p:FindFirstAncestorOfClass("Model")
    if m and modelOccupied(m) then return false end
    return true
end

local function boostSim()
    pcall(function() sethiddenproperty(lp, "SimulationRadius", 1e9) end)
    pcall(function() sethiddenproperty(lp, "MaxSimulationRadius", 1e9) end)
    pcall(function() lp.MaximumSimulationRadius = 1e9 end)
end

function Holder.add(part, owner, collide)
    if Holder.held[part] then return end
    local rec = { owner = owner, anchored = part.Anchored, cf = part.CFrame, cc = part.CanCollide, target = part.CFrame }
    if not part.Anchored then
        local att = new("Attachment", { Name = "NovaAtt" }, part)
        rec.att = att
        rec.ap = new("AlignPosition", {
            Mode = Enum.PositionAlignmentMode.OneAttachment, Attachment0 = att, MaxForce = math.huge,
            MaxVelocity = math.huge, Responsiveness = 60, Position = part.Position,
        }, part)
        rec.ao = new("AlignOrientation", {
            Mode = Enum.OrientationAlignmentMode.OneAttachment, Attachment0 = att, MaxTorque = math.huge,
            Responsiveness = 60, CFrame = part.CFrame,
        }, part)
    end
    if collide == false then part.CanCollide = false end
    Holder.held[part] = rec
end
function Holder.setTarget(part, cf)
    local r = Holder.held[part]
    if r then r.target = cf end
end
function Holder.release(owner, keepPos)
    for part, r in pairs(Holder.held) do
        if r.owner == owner then
            if r.ap then r.ap:Destroy() end
            if r.ao then r.ao:Destroy() end
            if r.att then r.att:Destroy() end
            if part.Parent then
                part.CanCollide = r.cc
                if r.anchored and not keepPos then part.CFrame = r.cf end
            end
            Holder.held[part] = nil
        end
    end
end
onCleanup(function() for _, o in ipairs({ "mover", "chairs", "cars", "planes", "shield", "bubble", "pyramid" }) do Holder.release(o) end end)

-- يرجع قائمة: الحرة (تظهر للناس) اولا ثم المثبتة (محلية)
local function findBlocks(origin, range, count, minDim, maxDim, needCollide)
    local params = OverlapParams.new()
    params.MaxParts = 900
    clearOccCache()
    local free, fixed = {}, {}
    for _, p in ipairs(workspace:GetPartBoundsInRadius(origin, range, params)) do
        if canTake(p) then
            local s = p.Size
            local md, mn = math.max(s.X, s.Y, s.Z), math.min(s.X, s.Y, s.Z)
            if md <= maxDim and md >= minDim and (not needCollide or (p.CanCollide and mn >= 0.3)) then
                table.insert(p.Anchored and fixed or free, p)
            end
        end
    end
    local function byDist(a, b) return (a.Position - origin).Magnitude < (b.Position - origin).Magnitude end
    table.sort(free, byDist)
    table.sort(fixed, byDist)
    local res = {}
    for _, p in ipairs(free) do if #res < count then table.insert(res, p) end end
    local nFree = #res
    for _, p in ipairs(fixed) do if #res < count then table.insert(res, p) end end
    return res, nFree
end

local function findSeats()
    clearOccCache()
    local free, fixed = {}, {}
    for _, d in ipairs(workspace:GetDescendants()) do
        if d:IsA("Seat") and canTake(d) then
            local m = d:FindFirstAncestorOfClass("Model")
            local isCarSeat = false
            while m do
                if m:FindFirstChildWhichIsA("VehicleSeat", true) then isCarSeat = true break end
                m = m:FindFirstAncestorOfClass("Model")
                if m == workspace then break end
            end
            if not isCarSeat then table.insert(d.Anchored and fixed or free, d) end
        end
    end
    return free, fixed
end

local function findVehicles(wantPlane)
    clearOccCache()
    local free, fixed, seen = {}, {}, {}
    for _, d in ipairs(workspace:GetDescendants()) do
        if d:IsA("VehicleSeat") and canTake(d) then
            local m = d:FindFirstAncestorOfClass("Model")
            if m and not seen[m] then
                seen[m] = true
                local n = m.Name:lower()
                local isPlane = (n:find("plane") or n:find("jet") or n:find("heli") or n:find("aircraft")) ~= nil
                if isPlane == wantPlane and not modelOccupied(m) then
                    table.insert(d.Anchored and fixed or free, d)
                end
            end
        end
    end
    return free, fixed
end

-- ================= مجموعات الدوران / الاشكال حول الشخصية =================
local Groups = {}
local function releaseGroup(name) Holder.release(name) Groups[name] = nil end
local function setGroup(name, units, cfg)
    releaseGroup(name)
    boostSim()
    for _, u in ipairs(units) do Holder.add(u, name, cfg.collide) end
    Groups[name] = { units = units, cfg = cfg, angle = 0 }
end

Updaters.groups = function(dt, t)
    local root = getRoot()
    if not root then return end
    for _, g in pairs(Groups) do
        g.angle = g.angle + dt * g.cfg.speed
        local n = math.max(#g.units, 1)
        for i, u in ipairs(g.units) do
            if u.Parent then
                local pos = root.Position + g.cfg.offset(i, n, t, g.angle)
                local cf
                if g.cfg.face then
                    cf = CFrame.lookAt(pos, root.Position)
                else
                    cf = CFrame.new(pos) * CFrame.Angles(0, -g.angle * (g.cfg.spin or 1), 0)
                end
                Holder.setTarget(u, cf)
            end
        end
    end
end

local function describe(name, n, nFree)
    return string.format("%s: %d (يظهر للناس: %d، محلي: %d)", name, n, nFree, n - nFree)
end

-- ================= الاضاءة المشتركة =================
local LS = { quality = false, ghosts = false, rain = false, dark = false, burn = false }
local LightOrig, lightFx = {}, {}
for _, k in ipairs({ "Brightness", "ClockTime", "Ambient", "OutdoorAmbient", "ExposureCompensation", "FogEnd", "FogStart", "FogColor",
    "GlobalShadows", "EnvironmentDiffuseScale", "EnvironmentSpecularScale", "ShadowSoftness" }) do
    pcall(function() LightOrig[k] = Lighting[k] end)
end
pcall(function() LightOrig.Technology = gethiddenproperty(Lighting, "Technology") end)

local function setL(k, v) pcall(function() Lighting[k] = v end) end
local function addFx(cls, props)
    local o = Instance.new(cls)
    for k, v in pairs(props) do pcall(function() o[k] = v end) end
    o.Name = "NovaFX_" .. cls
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

    if LS.quality then
        pcall(function() sethiddenproperty(Lighting, "Technology", Enum.Technology.Future) end)
        setL("Brightness", 2.2) setL("EnvironmentDiffuseScale", 1) setL("EnvironmentSpecularScale", 1)
        setL("GlobalShadows", true) setL("ShadowSoftness", 0.15) setL("ExposureCompensation", 0.15)
        addFx("BloomEffect", { Intensity = 0.4, Size = 24, Threshold = 1 })
        addFx("SunRaysEffect", { Intensity = 0.15, Spread = 0.8 })
        addFx("ColorCorrectionEffect", { Contrast = 0.12, Saturation = 0.2, TintColor = Color3.fromRGB(255, 248, 240) })
        addFx("DepthOfFieldEffect", { FarIntensity = 0.12, FocusDistance = 70, InFocusRadius = 45, NearIntensity = 0 })
        addFx("Atmosphere", { Density = 0.3, Offset = 0.25, Color = Color3.fromRGB(199, 175, 160), Decay = Color3.fromRGB(104, 112, 124), Glare = 0.3, Haze = 1.2 })
        pcall(function() settings().Rendering.QualityLevel = Enum.QualityLevel.Level21 end)
    end
    if LS.rain then
        setL("Brightness", 0.8)
        setL("Ambient", Color3.fromRGB(60, 66, 82)) setL("OutdoorAmbient", Color3.fromRGB(60, 66, 82))
        setL("FogColor", Color3.fromRGB(80, 86, 100)) setL("FogStart", 40) setL("FogEnd", 420)
        addFx("Atmosphere", { Density = 0.5, Color = Color3.fromRGB(150, 156, 170), Haze = 2.2 })
        addFx("ColorCorrectionEffect", { TintColor = Color3.fromRGB(190, 200, 225), Saturation = -0.2 })
    end
    if LS.ghosts then
        setL("Brightness", 0.2) setL("ClockTime", 0)
        setL("Ambient", Color3.fromRGB(14, 14, 28)) setL("OutdoorAmbient", Color3.fromRGB(14, 14, 28))
        setL("FogColor", Color3.fromRGB(6, 5, 16)) setL("FogStart", 20) setL("FogEnd", 260)
        addFx("ColorCorrectionEffect", { TintColor = Color3.fromRGB(180, 185, 255), Saturation = -0.3, Contrast = 0.08 })
    end
    if LS.dark then
        setL("Brightness", 0) setL("ClockTime", 0)
        setL("Ambient", Color3.fromRGB(3, 3, 8)) setL("OutdoorAmbient", Color3.fromRGB(3, 3, 8))
        setL("FogColor", Color3.fromRGB(2, 2, 6)) setL("FogStart", 10) setL("FogEnd", 150)
        setL("ExposureCompensation", -0.6)
    end
    if LS.burn then
        setL("Ambient", Color3.fromRGB(90, 40, 20)) setL("OutdoorAmbient", Color3.fromRGB(110, 50, 25))
        setL("FogColor", Color3.fromRGB(70, 30, 15)) setL("FogStart", 60) setL("FogEnd", 500)
        addFx("ColorCorrectionEffect", { TintColor = Color3.fromRGB(255, 175, 125), Contrast = 0.1 })
        addFx("BloomEffect", { Intensity = 0.5, Size = 30, Threshold = 0.9 })
    end
end
onCleanup(function() for k in pairs(LS) do LS[k] = false end applyLighting() end)

local function groundY(x, y, z)
    local params = RaycastParams.new()
    params.FilterType = Enum.RaycastFilterType.Exclude
    params.FilterDescendantsInstances = { lp.Character }
    local r = workspace:Raycast(Vector3.new(x, y + 60, z), Vector3.new(0, -220, 0), params)
    return r and r.Position.Y or y
end

-- ================= اخفاء شخصية لاعب محليا =================
local function hideChar(ch)
    local saved = {}
    for _, o in ipairs(ch:GetDescendants()) do
        if o:IsA("BasePart") or o:IsA("Decal") or o:IsA("Texture") then saved[o] = o.Transparency o.Transparency = 1 end
    end
    local hum = ch:FindFirstChildOfClass("Humanoid")
    local dist = hum and hum.DisplayDistanceType
    if hum then hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None end
    return function()
        for o, t in pairs(saved) do if o and o.Parent then o.Transparency = t end end
        if hum and hum.Parent then hum.DisplayDistanceType = dist end
    end
end

local function cloneChar(ch)
    pcall(function() ch.Archivable = true end)
    local c = ch:Clone()
    if not c then return nil end
    for _, d in ipairs(c:GetDescendants()) do
        if d:IsA("BaseScript") then d:Destroy() end
        if d:IsA("BasePart") then d.Anchored = true d.CanCollide = false end
    end
    local h = c:FindFirstChildOfClass("Humanoid")
    if h then h.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None end
    return c
end

-- ================= الاشباح =================
local Ghosts = { list = {}, count = 5, cd = 0 }
local function makeGhost(pos)
    local m = new("Model", { Name = "NovaGhost" })
    local parts = {}
    local function gp(size, off, color, mat, base)
        local p = new("Part", {
            Shape = Enum.PartType.Ball, Size = size, Color = color, Material = mat, Anchored = true,
            CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false, Transparency = 1,
        }, m)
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

Updaters.ghosts = function(dt, t)
    if not LS.ghosts then if #Ghosts.list > 0 then clearGhosts() end return end
    local root = getRoot()
    if not root then return end
    if #Ghosts.list < Ghosts.count and t > Ghosts.cd then
        Ghosts.cd = t + 0.6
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
end

-- ================= مطر وعواصف الخريطة =================
local Rain = { part = nil, sound = nil, nextFlash = 0 }
local function lightning()
    local cc = new("ColorCorrectionEffect", { Brightness = 0.55, Contrast = 0.2 }, Lighting)
    TweenService:Create(cc, TweenInfo.new(0.5), { Brightness = 0 }):Play()
    Debris:AddItem(cc, 0.7)
    task.delay(math.random(5, 20) / 10, function() playSnd(CONFIG.THUNDER_SOUND, 1.6) end)
end
local function rainStop()
    LS.rain = false
    if Rain.part then Rain.part:Destroy() Rain.part = nil end
    if Rain.sound then Rain.sound:Destroy() Rain.sound = nil end
    applyLighting()
end
local function rainStart()
    rainStop()
    LS.rain = true
    applyLighting()
    local p = new("Part", { Size = Vector3.new(140, 1, 140), Anchored = true, Transparency = 1, CanCollide = false, CanQuery = false, CanTouch = false }, workspace)
    new("ParticleEmitter", {
        Color = ColorSequence.new(Color3.fromRGB(170, 190, 225)), Rate = 1800, Lifetime = NumberRange.new(1.2, 1.6),
        Speed = NumberRange.new(70, 90), EmissionDirection = Enum.NormalId.Bottom, SpreadAngle = Vector2.new(4, 4),
        Size = NumberSequence.new(0.12), Transparency = NumberSequence.new(0.45), LightEmission = 0.2,
        Acceleration = Vector3.new(8, -30, 0), Shape = Enum.ParticleEmitterShape.Box,
    }, p)
    Rain.part = p
    Rain.sound = playSnd(CONFIG.RAIN_SOUND, 1.2, true)
    Rain.nextFlash = os.clock() + 3
end
onCleanup(rainStop)
Updaters.rain = function(dt, t)
    if not Rain.part then return end
    Rain.part.CFrame = CFrame.new(getCam().CFrame.Position + Vector3.new(0, 45, 0))
    if t > Rain.nextFlash then Rain.nextFlash = t + math.random(6, 14) lightning() end
end

-- ================= حرق الخريطة =================
local Burn = { on = false, fires = {}, queue = {}, help = {}, tracks = {} }
local RUN_R15, RUN_R6 = "rbxassetid://507767714", "rbxassetid://180426354"

local function burnStop()
    Burn.on = false
    LS.burn = false
    applyLighting()
    for _, f in ipairs(Burn.fires) do f:Destroy() end
    Burn.fires, Burn.queue = {}, {}
    for _, h in pairs(Burn.help) do h.gui:Destroy() end
    Burn.help = {}
    for _, tr in pairs(Burn.tracks) do pcall(function() tr:Stop() end) end
    Burn.tracks = {}
end
local function burnStart()
    burnStop()
    local root = getRoot()
    if not root then return end
    Burn.on = true
    LS.burn = true
    applyLighting()
    local params = OverlapParams.new()
    params.MaxParts = 1200
    local list = {}
    for _, p in ipairs(workspace:GetPartBoundsInRadius(root.Position, 380, params)) do
        if p:IsA("BasePart") and not p:IsA("Terrain") and not inChar(p) and p.Transparency < 0.9 and p.Size.Magnitude > 1.5 then
            table.insert(list, p)
        end
    end
    table.sort(list, function(a, b) return (a.Position - root.Position).Magnitude < (b.Position - root.Position).Magnitude end)
    for i = 1, math.min(#list, 320) do Burn.queue[i] = list[i] end
end
onCleanup(burnStop)local function addHelp(plr, idx)
    local ch = plr.Character
    local head = ch and ch:FindFirstChild("Head")
    if not head then return end
    local g = new("BillboardGui", { Adornee = head, Size = UDim2.fromOffset(120, 36), StudsOffset = Vector3.new(0, 3, 0), AlwaysOnTop = true }, head)
    local l = new("TextLabel", {
        BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Text = "help", Font = Enum.Font.GothamBlack,
        TextSize = 28, TextColor3 = Color3.fromRGB(255, 20, 20), TextStrokeTransparency = 0.2, TextStrokeColor3 = Color3.new(0, 0, 0),
    }, g)
    Burn.help[plr] = { gui = g, label = l, char = ch, seed = idx * 0.37 }
end
local function addRun(plr)
    local ch = plr.Character
    local hum = ch and ch:FindFirstChildOfClass("Humanoid")
    local animator = hum and (hum:FindFirstChildOfClass("Animator") or new("Animator", {}, hum))
    if not animator then return end
    local a = new("Animation", { AnimationId = hum.RigType == Enum.HumanoidRigType.R15 and RUN_R15 or RUN_R6 })
    local ok, tr = pcall(function() return animator:LoadAnimation(a) end)
    if ok and tr then tr.Looped = true tr.Priority = Enum.AnimationPriority.Action4 tr:Play(0.2, 1, 1.8) Burn.tracks[plr] = tr end
end

local fireTick = 0
Updaters.burn = function(dt, t)
    if not Burn.on then return end
    for _ = 1, 3 do
        local p = table.remove(Burn.queue, 1)
        if not p then break end
        if p.Parent then
            local sz = math.clamp(p.Size.Magnitude * 0.7, 4, 22)
            local f = new("Fire", { Size = sz, Heat = 9, Color = Color3.fromRGB(255, 140, 20), SecondaryColor = Color3.fromRGB(190, 20, 0) }, p)
            table.insert(Burn.fires, f)
            if #Burn.fires % 8 == 0 then table.insert(Burn.fires, new("PointLight", { Color = Color3.fromRGB(255, 120, 30), Range = 24, Brightness = 2 }, p)) end
        end
    end
    fireTick = fireTick + dt
    if fireTick > 1.5 then
        fireTick = 0
        local idx = 0
        for _, plr in ipairs(Players:GetPlayers()) do
            if plr ~= lp then
                idx = idx + 1
                local h = Burn.help[plr]
                if h and h.char ~= plr.Character then h.gui:Destroy() Burn.help[plr] = nil Burn.tracks[plr] = nil h = nil end
                if not h and plr.Character then addHelp(plr, idx) addRun(plr) end
            end
        end
    end
    for _, h in pairs(Burn.help) do
        local c = (t * 0.8 + h.seed) % 1
        h.label.TextTransparency = c < 0.15 and (1 - c / 0.15) or (c > 0.7 and (c - 0.7) / 0.3 or 0)
        h.gui.StudsOffset = Vector3.new(0, 2.6 + c * 1.6, 0)
    end
end

-- ================= الكائنات الغريبة =================
local Creat = { on = false, list = {}, victims = {} }

local function makeCreature(pos)
    local m = new("Model", { Name = "NovaCreature" })
    local entries = {}
    local black = Color3.fromRGB(7, 7, 11)
    local red = Color3.fromRGB(255, 0, 0)
    local function P(size, shape, color, neon)
        return new("Part", {
            Size = size, Shape = shape or Enum.PartType.Block, Color = color or black,
            Material = neon and Enum.Material.Neon or Enum.Material.SmoothPlastic, Anchored = true,
            CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false,
        }, m)
    end
    local function fixed(size, off, shape, color, neon)
        entries[#entries + 1] = { p = P(size, shape, color, neon), off = off }
    end
    local function limb(size, pivot, phase, amp, arm)
        entries[#entries + 1] = { p = P(size), pivot = pivot, len = size.Y, phase = phase, amp = amp, arm = arm }
    end
    fixed(Vector3.new(1.8, 9, 1.3), CFrame.new(0, 15, 0))
    fixed(Vector3.new(2.4, 2.8, 2.4), CFrame.new(0, 20.6, 0), Enum.PartType.Ball)
    fixed(Vector3.new(0.5, 0.5, 0.3), CFrame.new(-0.55, 20.9, -1.15), Enum.PartType.Ball, red, true)
    fixed(Vector3.new(0.5, 0.5, 0.3), CFrame.new(0.55, 20.9, -1.15), Enum.PartType.Ball, red, true)
    fixed(Vector3.new(1.3, 0.2, 0.2), CFrame.new(0, 19.8, -1.2), nil, red, true)
    limb(Vector3.new(0.7, 10.5, 0.7), Vector3.new(-0.6, 10.5, 0), 0, 0.6, false)
    limb(Vector3.new(0.7, 10.5, 0.7), Vector3.new(0.6, 10.5, 0), math.pi, 0.6, false)
    limb(Vector3.new(0.55, 11, 0.55), Vector3.new(-1.2, 19, 0), math.pi, 0.5, true)
    limb(Vector3.new(0.55, 11, 0.55), Vector3.new(1.2, 19, 0), 0, 0.5, true)
    local light = new("PointLight", { Color = red, Range = 22, Brightness = 1.5 }, entries[2].p)
    m.Parent = workspace
    return { model = m, entries = entries, pos = pos, yaw = 0, walk = 0, state = "walk", t0 = 0, cooldown = 0, gy = pos.Y, gyT = 0, light = light }
end

local function creatureRelease(c)
    if c.clone then c.clone:Destroy() c.clone = nil end
    if c.restore then c.restore() c.restore = nil end
    if c.victim then Creat.victims[c.victim] = nil c.victim = nil end
end
local function creaturesStop()
    Creat.on = false
    for _, c in ipairs(Creat.list) do creatureRelease(c) c.model:Destroy() end
    Creat.list = {}
    LS.dark = false
    applyLighting()
end
local function creaturesStart()
    creaturesStop()
    local root = getRoot()
    if not root then return false end
    Creat.on = true
    LS.dark = true
    applyLighting()
    for i = 1, 3 do
        local a, d = math.random() * math.pi * 2, 70 + math.random() * 50
        local x, z = root.Position.X + math.cos(a) * d, root.Position.Z + math.sin(a) * d
        table.insert(Creat.list, makeCreature(Vector3.new(x, groundY(x, root.Position.Y, z), z)))
    end
    return true
end
onCleanup(creaturesStop)

Updaters.creatures = function(dt, t)
    if not Creat.on then return end
    local root = getRoot()
    for _, c in ipairs(Creat.list) do
        if t - c.gyT > 0.4 then c.gyT = t c.gy = groundY(c.pos.X, c.pos.Y + 4, c.pos.Z) end
        local armAngle = nil

        if c.state == "walk" then
            local best, bd
            for _, plr in ipairs(Players:GetPlayers()) do
                if plr ~= lp and not Creat.victims[plr] then
                    local r = plr.Character and plr.Character:FindFirstChild("HumanoidRootPart")
                    if r then
                        local d = (r.Position - c.pos).Magnitude
                        if not bd or d < bd then best, bd = plr, d end
                    end
                end
            end
            local goal = best and best.Character.HumanoidRootPart.Position or (root and root.Position)
            if goal then
                local dir = Vector3.new(goal.X - c.pos.X, 0, goal.Z - c.pos.Z)
                if dir.Magnitude > 6 then
                    dir = dir.Unit
                    c.pos = c.pos + dir * 6 * dt
                    c.yaw = math.atan2(-dir.X, -dir.Z)
                    c.walk = c.walk + dt * 3
                end
            end
            c.pos = Vector3.new(c.pos.X, c.gy, c.pos.Z)
            if best and bd < 9 and t > c.cooldown then
                local ch = best.Character
                c.state, c.t0, c.victim = "grab", t, best
                Creat.victims[best] = true
                c.restore = hideChar(ch)
                c.clone = cloneChar(ch)
                if c.clone then c.clone.Parent = workspace end
            end
        elseif c.state == "grab" then
            local e = t - c.t0
            armAngle = 1.35
            if c.clone then
                local base = CFrame.new(c.pos) * CFrame.Angles(0, c.yaw, 0)
                local lift = math.clamp(e / 3.2, 0, 1)
                local hand = base * CFrame.new(0, 15 + lift * 5.5, -5 + lift * 4.2)
                pcall(function()
                    c.clone:PivotTo(hand * CFrame.Angles(math.rad(70 * lift), 0, 0))
                    c.clone:ScaleTo(math.max(1 - lift * 0.95, 0.05))
                end)
            end
            if e > 3.4 then
                if c.clone then c.clone:Destroy() c.clone = nil end
                c.state, c.t0 = "eat", t
            end
        elseif c.state == "eat" then
            armAngle = 0.2
            if t - c.t0 > 5 then
                creatureRelease(c)
                c.state, c.cooldown = "walk", t + 8
            end
        end

        local base = CFrame.new(c.pos) * CFrame.Angles(0, c.yaw, 0)
        for _, e in ipairs(c.entries) do
            if e.pivot then
                local ang = math.sin(c.walk + e.phase) * e.amp
                if e.arm and armAngle then ang = armAngle end
                e.p.CFrame = base * CFrame.new(e.pivot) * CFrame.Angles(ang, 0, 0) * CFrame.new(0, -e.len / 2, 0)
            else
                e.p.CFrame = base * e.off
            end
        end
    end
end

-- ================= دماء وعاصفة على الشخصية (محلي) =================
local Blood, Storm = { part = nil }, { part = nil, light = nil, nextFlash = 0 }

local function bloodOff() if Blood.part then Blood.part:Destroy() Blood.part = nil end end
local function bloodOn()
    bloodOff()
    local head = getHead()
    if not head then return false end
    local p = new("Part", {
        Name = "NovaBlood", Size = Vector3.new(1.4, 0.2, 1.4), Transparency = 1, CanCollide = false, CanQuery = false,
        Massless = true, CFrame = head.CFrame * CFrame.new(0, 2.4, 0),
    }, lp.Character)
    new("WeldConstraint", { Part0 = head, Part1 = p }, p)
    new("ParticleEmitter", {
        Color = ColorSequence.new(Color3.fromRGB(160, 0, 12), Color3.fromRGB(85, 0, 5)), Rate = 40,
        Lifetime = NumberRange.new(1.2, 1.8), Speed = NumberRange.new(0, 1), SpreadAngle = Vector2.new(18, 18),
        EmissionDirection = Enum.NormalId.Bottom, Acceleration = Vector3.new(0, -20, 0),
        Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.32), NumberSequenceKeypoint.new(1, 0.18) }),
        Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.8, 0.1), NumberSequenceKeypoint.new(1, 1) }),
    }, p)
    Blood.part = p
end

local function stormOff() if Storm.part then Storm.part:Destroy() Storm.part = nil Storm.light = nil end end
local function stormOn()
    stormOff()
    local head = getHead()
    if not head then return false end
    local p = new("Part", {
        Name = "NovaStorm", Size = Vector3.new(9, 1, 9), Transparency = 1, CanCollide = false, CanQuery = false,
        Massless = true, CFrame = head.CFrame * CFrame.new(0, 11, 0),
    }, lp.Character)
    new("WeldConstraint", { Part0 = head, Part1 = p }, p)
    for _, o in ipairs({ { 0, 0, 0, 7 }, { -3.2, 0.4, 1, 5.5 }, { 3.2, 0.2, -1, 5.8 }, { 1, 0.9, 2.2, 4.6 }, { -1.5, 0.8, -2.2, 4.4 } }) do
        local c = new("Part", {
            Shape = Enum.PartType.Ball, Size = Vector3.new(o[4], o[4] * 0.55, o[4]), Color = Color3.fromRGB(55, 58, 68),
            Material = Enum.Material.SmoothPlastic, CanCollide = false, CanQuery = false, Massless = true, CastShadow = false,
            CFrame = p.CFrame * CFrame.new(o[1], o[2], o[3]),
        }, p)
        new("WeldConstraint", { Part0 = p, Part1 = c }, c)
    end
    new("ParticleEmitter", {
        Color = ColorSequence.new(Color3.fromRGB(170, 190, 225)), Rate = 380, Lifetime = NumberRange.new(0.9, 1.2),
        Speed = NumberRange.new(38, 48), EmissionDirection = Enum.NormalId.Bottom, SpreadAngle = Vector2.new(6, 6),
        Size = NumberSequence.new(0.12), Transparency = NumberSequence.new(0.35), LightEmission = 0.3,
        Acceleration = Vector3.new(14, -40, 0), Shape = Enum.ParticleEmitterShape.Box,
    }, p)
    Storm.light = new("PointLight", { Color = Color3.fromRGB(190, 210, 255), Range = 30, Brightness = 0 }, p)
    Storm.part = p
    Storm.nextFlash = os.clock() + 2
end
onCleanup(function() bloodOff() stormOff() end)

Updaters.storm = function(dt, t)
    if not Storm.part or not Storm.light then return end
    if t > Storm.nextFlash then
        Storm.nextFlash = t + math.random(3, 8)
        Storm.light.Brightness = 9
        task.delay(math.random(5, 20) / 10, function() playSnd(CONFIG.THUNDER_SOUND, 0.9) end)
    end
    Storm.light.Brightness = math.max(Storm.light.Brightness - dt * 18, 0)
end

connect(lp.CharacterAdded, function()
    task.wait(1.2)
    if Blood.want then bloodOn() end
    if Storm.want then stormOn() end
end)

-- ================= السكنات =================
local function reqGet(url)
    local r = request or http_request or (syn and syn.request) or (http and http.request)
    if r then
        local ok, res = pcall(r, { Url = url, Method = "GET" })
        if ok and res and res.Body then return res.Body end
    end
    local ok, body = pcall(function() return game:HttpGet(url) end)
    if ok then return body end
end

local function searchCatalog(keyword)
    local body = reqGet("https://catalog.roproxy.com/v1/search/items?keyword=" .. HttpService:UrlEncode(keyword) .. "&limit=30")
    if not body then return nil end
    local ok, data = pcall(HttpService.JSONDecode, HttpService, body)
    if not ok or type(data) ~= "table" or not data.data then return nil end
    local ids = {}
    for _, it in ipairs(data.data) do
        if it.itemType == "Asset" or it.itemType == nil then table.insert(ids, it.id) end
    end
    return ids
end

local function findWear()
    if CONFIG.WearRemote then return CONFIG.WearRemote end
    local best
    for _, d in ipairs(RepStorage:GetDescendants()) do
        if d:IsA("RemoteEvent") or d:IsA("RemoteFunction") then
            local n = d.Name:lower()
            if n == "wear" then return d end
            if not best and (n:find("wear") or n:find("outfit") or n:find("accessor")) then best = d end
        end
    end
    return best
end

local function wearVisible(id)
    local r = findWear()
    if not r then return false end
    return (pcall(function()
        if r:IsA("RemoteFunction") then r:InvokeServer(id) else r:FireServer(id) end
    end))
end

local function wearLocal(id)
    local char = lp.Character
    local hum = getHum()
    if not (char and hum) then return false end
    local ok, objs = pcall(function() return game:GetObjects("rbxassetid://" .. tostring(id)) end)
    if not ok or not objs then return false end
    for _, o in ipairs(objs) do
        if o:IsA("Accessory") then
            hum:AddAccessory(o)
        elseif o:IsA("Shirt") or o:IsA("Pants") or o:IsA("ShirtGraphic") then
            for _, c in ipairs(char:GetChildren()) do if c.ClassName == o.ClassName then c:Destroy() end end
            o.Parent = char
        elseif o:IsA("Decal") then
            local h = getHead()
            local f = h and h:FindFirstChildOfClass("Decal")
            if f then f.Texture = o.Texture end
            o:Destroy()
        else
            o:Destroy()
        end
    end
    return true
end

local skinBusy = false
local function wearFromKeywords(label, keywords)
    if skinBusy then return end
    skinBusy = true
    task.spawn(function()
        local pool = {}
        for _, k in ipairs(keywords) do table.insert(pool, k) end
        local ids
        while #pool > 0 and not (ids and #ids > 0) do
            local kw = table.remove(pool, math.random(#pool))
            notify("جاري جلب الكتالوج: " .. kw)
            ids = searchCatalog(kw)
        end
        if not ids or #ids == 0 then notify("ما لقيت نتائج من الكتالوج") skinBusy = false return end
        local picked = {}
        for _ = 1, math.min(CONFIG.SKIN_PICK, #ids) do table.insert(picked, table.remove(ids, math.random(#ids))) end
        local vis, loc = 0, 0
        for _, id in ipairs(picked) do
            if wearVisible(id) then vis = vis + 1 elseif wearLocal(id) then loc = loc + 1 end
            task.wait(0.35)
        end
        notify(string.format("%s: يظهر للناس %d، محلي %d", label, vis, loc))
        skinBusy = false
    end)
end

local ACC_FIELDS = { "HatAccessory", "HairAccessory", "FaceAccessory", "NeckAccessory", "ShoulderAccessory", "FrontAccessory", "BackAccessory", "WaistAccessory" }
local function wearUser(nameOrId)
    if skinBusy then return end
    skinBusy = true
    task.spawn(function()
        local uid = tonumber(nameOrId)
        if not uid then
            local ok, id = pcall(Players.GetUserIdFromNameAsync, Players, nameOrId)
            uid = ok and id or nil
        end
        if not uid then notify("ما لقيت الحساب") skinBusy = false return end
        local ok, desc = pcall(Players.GetHumanoidDescriptionFromUserId, Players, uid)
        if not ok or not desc then notify("فشل جلب السكن") skinBusy = false return end
        local ids = {}
        for _, f in ipairs(ACC_FIELDS) do
            for s in tostring(desc[f]):gmatch("%d+") do table.insert(ids, tonumber(s)) end
        end
        for _, f in ipairs({ "Shirt", "Pants", "GraphicTShirt", "Face" }) do
            if desc[f] and desc[f] ~= 0 then table.insert(ids, desc[f]) end
        end
        local vis = 0
        if findWear() then
            for _, id in ipairs(ids) do if wearVisible(id) then vis = vis + 1 end task.wait(0.3) end
        end
        if vis == 0 then
            local hum = getHum()
            if hum then pcall(function() hum:ApplyDescription(desc) end) end
            notify("تم تطبيق السكن محليا (ما لقيت ريموت اللبس في اللعبة)")
        else
            notify("تم لبس " .. vis .. " قطعة (تظهر للناس)")
        end
        skinBusy = false
    end)
end

-- ================= اداة محرك البلوكات =================
local Mover = { part = nil, dist = 0, rot = CFrame.new() }
local function dropMover()
    if Mover.part then Holder.release("mover", true) Mover.part = nil end
end
local function giveMover()
    local bp = lp:FindFirstChild("Backpack")
    if not bp then return end
    local old = bp:FindFirstChild("محرك البلوكات") or (lp.Character and lp.Character:FindFirstChild("محرك البلوكات"))
    if old then old:Destroy() end
    local tool = new("Tool", { Name = "محرك البلوكات", RequiresHandle = true, CanBeDropped = false, ToolTip = "اضغط على بلوك ثم حرّك المؤشر، اضغط مرة ثانية للتثبيت" })
    new("Part", { Name = "Handle", Size = Vector3.new(0.6, 0.6, 2.4), Color = Color3.fromRGB(130, 70, 255), Material = Enum.Material.Neon, CanCollide = false }, tool)
    tool.Activated:Connect(function()
        if Mover.part then dropMover() return end
        local t = mouse.Target
        if t and canTake(t) then
            boostSim()
            Mover.part = t
            Mover.rot = t.CFrame - t.CFrame.Position
            Mover.dist = (t.Position - getCam().CFrame.Position).Magnitude
            Holder.add(t, "mover", false)
        end
    end)
    tool.Unequipped:Connect(dropMover)
    tool.Parent = bp
    notify("وصلتك الاداة في الشنطة")
end
Updaters.mover = function()
    local p = Mover.part
    if not p then return end
    if not p.Parent then Mover.part = nil return end
    local ray = mouse.UnitRay
    Holder.setTarget(p, CFrame.new(ray.Origin + ray.Direction * Mover.dist) * Mover.rot)
end
connect(UIS.InputChanged, function(i)
    if Mover.part and i.UserInputType == Enum.UserInputType.MouseWheel then
        Mover.dist = math.clamp(Mover.dist + i.Position.Z * 3, 6, 400)
    end
end)
onCleanup(function() dropMover() local bp = lp:FindFirstChild("Backpack") local t = bp and bp:FindFirstChild("محرك البلوكات") if t then t:Destroy() end end)

-- ================= الحماية =================
local AF = { on = false }
connect(RunService.Stepped, function()
    if not AF.on then return end
    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= lp and plr.Character then
            for _, p in ipairs(plr.Character:GetChildren()) do
                if p:IsA("BasePart") then p.CanCollide = false end
            end
        end
    end
end)
Updaters.antifling = function()
    if not AF.on then return end
    local root, hum = getRoot(), getHum()
    if root and hum and not hum.SeatPart then
        if root.AssemblyLinearVelocity.Magnitude > 200 or root.AssemblyAngularVelocity.Magnitude > 70 then
            root.AssemblyLinearVelocity = Vector3.zero
            root.AssemblyAngularVelocity = Vector3.zero
        end
    end
endlocal function fibPoint(i, n)
    local y = 1 - (i - 0.5) / n * 2
    local r = math.sqrt(math.max(1 - y * y, 0))
    local phi = math.pi * (3 - math.sqrt(5)) * i
    return Vector3.new(math.cos(phi) * r, y, math.sin(phi) * r)
end

-- هرم مدرّج: حلقات من المكعبات تصغر كل ما طلعت
local function pyramidOffsets()
    local list = {}
    local layer = 0
    while true do
        local half = 6.5 - layer * 1.5
        local y = -2.5 + layer * 2.4
        if half < 1 then list[#list + 1] = Vector3.new(0, y, 0) break end
        local k = math.max(1, math.floor(2 * half / 2.4 + 0.5))
        local step = 2 * half / k
        for j = 0, k do
            local x = -half + j * step
            list[#list + 1] = Vector3.new(x, y, -half)
            list[#list + 1] = Vector3.new(x, y, half)
            if j > 0 and j < k then
                list[#list + 1] = Vector3.new(-half, y, x)
                list[#list + 1] = Vector3.new(half, y, x)
            end
        end
        layer = layer + 1
    end
    return list
end

-- ===== اشكال محلية: بلوكات ينشئها السكربت نفسه (ما تظهر الا لك) =====
local LocalShapes = {}

local function stopLocal(name)
    local s = LocalShapes[name]
    if s then s.folder:Destroy() LocalShapes[name] = nil end
end

local oldRelease = releaseGroup
local function releaseGroup(name)
    if LocalShapes[name] then stopLocal(name) else oldRelease(name) end
end
onCleanup(function() for k in pairs(LocalShapes) do stopLocal(k) end end)

local function val(v, i, n)
    if type(v) == "function" then return v(i, n) end
    return v
end

local function spawnShape(name, n, cfg)
    stopLocal(name)
    local folder = new("Folder", { Name = "NovaLocal_" .. name }, workspace)
    local parts = {}
    for i = 1, n do
        parts[i] = new("Part", {
            Shape = val(cfg.shape, i, n) or Enum.PartType.Block,
            Size = cfg.size(i, n), Color = cfg.color(i, n), Material = val(cfg.material, i, n),
            Transparency = val(cfg.transparency, i, n), Reflectance = val(cfg.reflectance, i, n) or 0,
            Anchored = true, CanCollide = true, CanQuery = false, CanTouch = false,
            CastShadow = false, TopSurface = Enum.SurfaceType.Smooth, BottomSurface = Enum.SurfaceType.Smooth,
        }, folder)
    end
    LocalShapes[name] = { folder = folder, parts = parts, cfg = cfg, angle = 0 }
end

-- سرعة دوران كل شكل (تتحكم فيها من السلايدر): الدوران = القيمة × 0.2 راديان بالثانية
local ShapeRot = { shield = 5, bubble = 6, pyramid = 3 }

Updaters.localShapes = function(dt, t)
    local root = getRoot()
    if not root then return end
    for name, s in pairs(LocalShapes) do
        s.angle = s.angle + dt * (ShapeRot[name] or 3) * 0.2
        local n = #s.parts
        for i, p in ipairs(s.parts) do
            local pos = root.Position + s.cfg.offset(i, n, t, s.angle)
            if s.cfg.face == "center" then
                p.CFrame = CFrame.lookAt(pos, root.Position)
            elseif s.cfg.face == "flat" then
                p.CFrame = CFrame.lookAt(pos, Vector3.new(root.Position.X, pos.Y, root.Position.Z))
            else
                p.CFrame = CFrame.new(pos) * CFrame.Angles(0, -s.angle, 0)
            end
        end
    end
end

local SHIELD_COLORS = { Color3.fromRGB(80, 170, 255), Color3.fromRGB(150, 90, 255), Color3.fromRGB(255, 90, 200) }

local function startShield()
    if not getRoot() then return false end
    spawnShape("shield", 36, {
        speed = 1.2, face = "flat", material = Enum.Material.Neon, transparency = 0.25,
        size = function(i)
            local layer = (i - 1) % 3
            local r = 5 + layer * 2.6
            return Vector3.new(2 * math.pi * r / 12 * 0.95, 2.6, 0.4)
        end,
        color = function(i) return SHIELD_COLORS[(i - 1) % 3 + 1] end,
        offset = function(i, n, t, a)
            local layer = (i - 1) % 3
            local cnt = math.max(math.ceil(n / 3), 1)
            local idx = math.floor((i - 1) / 3)
            local dir = (layer % 2 == 0) and 1 or -1
            local ang = dir * a * (1 + layer * 0.25) + idx * 2 * math.pi / cnt
            local r = 5 + layer * 2.6
            return Vector3.new(math.cos(ang) * r, -1 + layer * 1.8, math.sin(ang) * r)
        end,
    })
    notify("تم انشاء الحماية (محلية)")
end

local BUBBLE_TILES, BUBBLE_ORBS = 64, 6
local function startBubble()
    if not getRoot() then return false end
    spawnShape("bubble", BUBBLE_TILES + BUBBLE_ORBS, {
        face = "center",
        shape = function(i) return i > BUBBLE_TILES and Enum.PartType.Ball or Enum.PartType.Block end,
        material = function(i) return i > BUBBLE_TILES and Enum.Material.Neon or Enum.Material.Glass end,
        transparency = function(i) return i > BUBBLE_TILES and 0.1 or 0.45 end,
        reflectance = function(i) return i > BUBBLE_TILES and 0 or 0.15 end,
        size = function(i)
            if i > BUBBLE_TILES then return Vector3.new(1.6, 1.6, 1.6) end
            return Vector3.new(3.4, 3.4, 0.3)
        end,
        color = function(i)
            if i > BUBBLE_TILES then return Color3.fromHSV(((i - BUBBLE_TILES) / BUBBLE_ORBS) % 1, 0.7, 1) end
            return Color3.fromHSV(0.5 + 0.2 * (i / BUBBLE_TILES), 0.5, 1)
        end,
        offset = function(i, n, t, a)
            if i <= BUBBLE_TILES then
                local rot = CFrame.Angles(0.35, 0, 0) * CFrame.Angles(0, a, 0)
                return rot:VectorToWorldSpace(fibPoint(i, BUBBLE_TILES) * 8)
            end
            local j = i - BUBBLE_TILES
            local ring = (j - 1) % 3
            local ang = a * (1.8 + ring * 0.4) + j * 2 * math.pi / BUBBLE_ORBS
            local base = Vector3.new(math.cos(ang) * 6.2, 0, math.sin(ang) * 6.2)
            return CFrame.Angles(ring * 0.9, ring * 1.2, 0):VectorToWorldSpace(base)
        end,
    })
    notify("تم انشاء الفقاعة (محلية)")
end

local function startPyramid()
    if not getRoot() then return false end
    local offs = pyramidOffsets()
    spawnShape("pyramid", #offs, {
        speed = 0.35, material = Enum.Material.Metal, transparency = 0.1,
        size = function() return Vector3.new(2.4, 2.4, 2.4) end,
        color = function(i, n) return Color3.fromRGB(214, 172, 60):Lerp(Color3.fromRGB(255, 230, 140), i / n) end,
        offset = function(i, n, t, a)
            return CFrame.Angles(0, a, 0):VectorToWorldSpace(offs[i])
        end,
    })
    notify("تم انشاء الهرم (محليا)")
end

-- ================= سحب كراسي / سيارات / طيارات =================
local function pickUnits(free, fixed, maxN)
    local root = getRoot()
    local function byDist(a, b) return (a.Position - root.Position).Magnitude < (b.Position - root.Position).Magnitude end
    table.sort(free, byDist)
    table.sort(fixed, byDist)
    local res = {}
    for _, p in ipairs(free) do if #res < maxN then res[#res + 1] = p end end
    local nFree = #res
    for _, p in ipairs(fixed) do if #res < maxN then res[#res + 1] = p end end
    return res, nFree
end

local function startChairs()
    if not getRoot() then return false end
    local free, fixed = findSeats()
    local list, nFree = pickUnits(free, fixed, 12)
    if #list == 0 then notify("ما لقيت كراسي") return false end
    setGroup("chairs", list, {
        speed = 2.4, collide = false, spin = 1,
        offset = function(i, n, t, a)
            local ring = (i - 1) % 2
            local ang = a + i * 2 * math.pi / n
            local r = 2.6 + ring * 1.1
            return Vector3.new(math.cos(ang) * r, -0.6 + ring * 1.3 + math.sin(t * 2 + i) * 0.3, math.sin(ang) * r)
        end,
    })
    notify(describe("الكراسي", #list, nFree))
end

local function startCars()
    if not getRoot() then return false end
    local free, fixed = findVehicles(false)
    local list, nFree = pickUnits(free, fixed, 6)
    if #list == 0 then notify("ما لقيت سيارات فاضية") return false end
    setGroup("cars", list, {
        speed = 0.9, collide = false, spin = 1,
        offset = function(i, n, t, a)
            local ang = a + i * 2 * math.pi / n
            return Vector3.new(math.cos(ang) * 16, 0.5 + math.sin(t + i) * 0.5, math.sin(ang) * 16)
        end,
    })
    notify(describe("السيارات", #list, nFree))
end

local function startPlanes()
    if not getRoot() then return false end
    local free, fixed = findVehicles(true)
    local list, nFree = pickUnits(free, fixed, 5)
    if #list == 0 then notify("ما لقيت طيارات فاضية") return false end
    setGroup("planes", list, {
        speed = 0.8, collide = false, spin = 1,
        offset = function(i, n, t, a)
            local ang = a + i * 2 * math.pi / n
            return Vector3.new(math.cos(ang) * 11, 17 + math.sin(t * 1.2 + i) * 1.2, math.sin(ang) * 11)
        end,
    })
    notify(describe("الطيارات", #list, nFree))
end

-- ================= ادوات سريعة: سرعة وطيران للهواتف =================
local Quick = { speedOn = false, speed = 40, flyOn = false, flySpeed = 50, up = false, down = false, saved = 16 }
local flyBV, flyBG, flyGui

local function quickGuiParent()
    if gethui then
        local ok, h = pcall(gethui)
        if ok and h then return h end
    end
    local ok = pcall(function() return game:GetService("CoreGui").Name end)
    if ok then return game:GetService("CoreGui") end
    return lp:WaitForChild("PlayerGui")
end

local function ensureFlyGui()
    if flyGui and flyGui.Parent then return end
    flyGui = new("ScreenGui", { Name = "NovaFlyBtns", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 900, Enabled = false }, quickGuiParent())
    local frame = new("Frame", {
        AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -18, 0.5, 0),
        Size = UDim2.fromOffset(72, 156), BackgroundTransparency = 1,
    }, flyGui)
    local function holdBtn(text, y, key)
        local b = new("TextButton", {
            Size = UDim2.fromOffset(72, 72), Position = UDim2.fromOffset(0, y), Text = text, TextSize = 28,
            Font = Enum.Font.GothamBlack, TextColor3 = Color3.new(1, 1, 1), BackgroundColor3 = Color3.fromRGB(20, 20, 28),
            BackgroundTransparency = 0.2, AutoButtonColor = true,
        }, frame)
        new("UICorner", { CornerRadius = UDim.new(1, 0) }, b)
        new("UIStroke", { Color = Color3.fromRGB(130, 90, 255), Thickness = 2 }, b)
        local function isPress(i) return i.UserInputType == Enum.UserInputType.Touch or i.UserInputType == Enum.UserInputType.MouseButton1 end
        b.InputBegan:Connect(function(i) if isPress(i) then Quick[key] = true end end)
        b.InputEnded:Connect(function(i) if isPress(i) then Quick[key] = false end end)
    end
    holdBtn("▲", 0, "up")
    holdBtn("▼", 84, "down")
end

local function stopFly()
    Quick.flyOn = false
    Quick.up, Quick.down = false, false
    if flyBV then flyBV:Destroy() flyBV = nil end
    if flyBG then flyBG:Destroy() flyBG = nil end
    local h = getHum()
    if h then h.PlatformStand = false end
    if flyGui then flyGui.Enabled = false end
end

local function startFly()
    local h, r = getHum(), getRoot()
    if not (h and r) then return false end
    stopFly()
    Quick.flyOn = true
    flyBV = new("BodyVelocity", { MaxForce = Vector3.new(9e8, 9e8, 9e8), Velocity = Vector3.zero }, r)
    flyBG = new("BodyGyro", { MaxTorque = Vector3.new(9e8, 9e8, 9e8), P = 9e4, CFrame = r.CFrame }, r)
    h.PlatformStand = true
    ensureFlyGui()
    flyGui.Enabled = true
end

local function setSpeed(on)
    Quick.speedOn = on
    local h = getHum()
    if on then
        if h then Quick.saved = h.WalkSpeed end
    elseif h then
        h.WalkSpeed = Quick.saved
    end
end

Updaters.quick = function()
    local h, r = getHum(), getRoot()
    if Quick.speedOn and h then h.WalkSpeed = Quick.speed end
    if Quick.flyOn and h and r and flyBV and flyBV.Parent and flyBG then
        local look = getCam().CFrame.LookVector
        local flat = Vector3.new(look.X, 0, look.Z)
        local dir = h.MoveDirection
        local vel = dir * Quick.flySpeed
        if flat.Magnitude > 0.01 and dir.Magnitude > 0.1 then
            vel = vel + Vector3.new(0, look.Y * dir:Dot(flat.Unit) * Quick.flySpeed, 0)
        end
        vel = vel + Vector3.new(0, ((Quick.up and 1 or 0) - (Quick.down and 1 or 0)) * Quick.flySpeed, 0)
        flyBV.Velocity = vel
        if flat.Magnitude > 0.01 then flyBG.CFrame = CFrame.lookAt(r.Position, r.Position + flat) end
    end
end

connect(lp.CharacterAdded, function()
    task.wait(1)
    if Quick.flyOn then startFly() end
end)
onCleanup(function()
    stopFly()
    if Quick.speedOn then setSpeed(false) end
    if flyGui then flyGui:Destroy() flyGui = nil end
end)

-- ================= الحلقة الرئيسية =================
local simClock = 0
connect(RunService.Heartbeat, function(dt)
    local t = os.clock()
    local any = false
    for part, r in pairs(Holder.held) do
        any = true
        if not part.Parent then
            Holder.held[part] = nil
        elseif r.anchored then
            part.CFrame = part.CFrame:Lerp(r.target, 0.3)
        elseif r.ap and r.ao then
            r.ap.Position = r.target.Position
            r.ao.CFrame = r.target
        end
    end
    if any and t - simClock > 1 then simClock = t boostSim() end
    for _, fn in pairs(Updaters) do
        local ok, err = pcall(fn, dt, t)
        if not ok and not genv.NovaBHWarned then genv.NovaBHWarned = true warn("[NovaHub] " .. tostring(err)) end
    end
end)

-- ================= الواجهة: WindUI =================
local okLib, lib = pcall(function()
    return loadstring(game:HttpGet("https://github.com/Footagesus/WindUI/releases/latest/download/main.lua"))()
end)
if not okLib or not lib then
    warn("[NovaHub] فشل تحميل WindUI")
    return
end
WindUI = lib

local Window = WindUI:CreateWindow({
    Title = "Nova Hub", Icon = "sparkles", Author = "Brookhaven RP", Folder = "NovaHub",
    Size = UDim2.fromOffset(600, 470), Theme = "Dark", Transparent = true,
})
pcall(function() Window:SetToggleKey(Enum.KeyCode.RightShift) end)

local function safe(fn, ...)
    local ok, res = pcall(fn, ...)
    if not ok then warn("[NovaHub] " .. tostring(res)) notify("خطأ: " .. tostring(res)) end
    return ok, res
end

local function mkToggle(tab, title, desc, fn)
    local obj
    obj = tab:Toggle({
        Title = title, Desc = desc, Default = false, Value = false,
        Callback = function(v)
            local ok, res = safe(fn, v)
            if v and (not ok or res == false) and obj then pcall(function() obj:Set(false) end) end
        end,
    })
    return obj
end
local function mkButton(tab, title, desc, fn)
    return tab:Button({ Title = title, Desc = desc, Callback = function() safe(fn) end })
end

local function mkSlider(tab, title, min, max, default, fn)
    return tab:Slider({
        Title = title, Step = 1, Value = { Min = min, Max = max, Default = default },
        Callback = function(v)
            if type(v) == "table" then v = v.Value or v.Default end
            safe(fn, tonumber(v) or default)
        end,
    })
end

local TabBlocks = Window:Tab({ Title = "محرك البلوكات", Icon = "box" })
local TabSkins = Window:Tab({ Title = "سكنات", Icon = "user" })
local TabMap = Window:Tab({ Title = "تاثيرات الخريطة", Icon = "map" })
local TabProt = Window:Tab({ Title = "حماية", Icon = "shield" })
local TabQuick = Window:Tab({ Title = "ادوات سريعة", Icon = "zap" })
local TabSet = Window:Tab({ Title = "اعدادات", Icon = "settings" })

-- ---------- محرك البلوكات ----------
mkButton(TabBlocks, "اداة تحريك البلوكات", "اضغط على بلوك ثم حرّكه بالمؤشر (العجلة تقرّبه/تبعّده)، واضغط مرة ثانية لتثبيته", giveMover)
mkToggle(TabBlocks, "سحب كراسي", "كراسي الماب تدور حول شخصيتك. الحرة تظهر للناس، والمثبتة محلية", function(v)
    if v then return startChairs() else releaseGroup("chairs") end
end)
mkToggle(TabBlocks, "سحب سيارات", "سيارات فاضية (ما فيها احد) تدور حولك", function(v)
    if v then return startCars() else releaseGroup("cars") end
end)
mkToggle(TabBlocks, "سحب طيارات", "طيارات فاضية تدور فوق راسك", function(v)
    if v then return startPlanes() else releaseGroup("planes") end
end)

-- ---------- سكنات ----------
mkButton(TabSkins, "سكن عشوائي", "قطع عشوائية من الكتالوج", function() wearFromKeywords("سكن عشوائي", CONFIG.SKIN_KEYWORDS.random) end)
mkButton(TabSkins, "سكن جوجو", "قطع جوجو من الكتالوج", function() wearFromKeywords("سكن جوجو", CONFIG.SKIN_KEYWORDS.gojo) end)
mkButton(TabSkins, "سكن سمكة", "قطع سمكة من الكتالوج", function() wearFromKeywords("سكن سمكة", CONFIG.SKIN_KEYWORDS.fish) end)
mkButton(TabSkins, "سكن عادي", "سكن الحساب " .. CONFIG.NormalSkinUser, function() wearUser(CONFIG.NormalSkinUser) end)
mkButton(TabSkins, "سكن احترافي", "قطع احترافية من الكتالوج", function() wearFromKeywords("سكن احترافي", CONFIG.SKIN_KEYWORDS.pro) end)
mkButton(TabSkins, "رجوع لسكني", "محلي: يرجع شكلك الاصلي عندك", function()
    local hum = getHum()
    if not hum then return end
    task.spawn(function()
        local ok, d = pcall(Players.GetHumanoidDescriptionFromUserId, Players, lp.UserId)
        if ok and d then pcall(function() hum:ApplyDescription(d) end) end
    end)
end)
mkToggle(TabSkins, "تاثير الدماء", "محلي: دماء تنزل من فوق راسك، ما تشوفه الا انت", function(v)
    Blood.want = v
    if v then return bloodOn() else bloodOff() end
end)
mkToggle(TabSkins, "تاثير العواصف", "محلي: سحابة تمطر بقوة وعواصف جنب سكنك، ما تشوفها الا انت", function(v)
    Storm.want = v
    if v then return stormOn() else stormOff() end
end)

-- ---------- تاثيرات الخريطة ----------
mkToggle(TabMap, "جودة احترافية", "اضاءة وظلال واقعية جدا (محلي)", function(v) LS.quality = v applyLighting() end)
mkToggle(TabMap, "تاثير الاشباح", "الماب يظلم شوي واشباح تظهر وتختفي (محلي)", function(v) LS.ghosts = v applyLighting() end)
mkToggle(TabMap, "تاثير المطر والعواصف", "مطر وعواصف وبرق مع اصوات (محلي)", function(v)
    if v then rainStart() else rainStop() end
end)
mkToggle(TabMap, "حرق الخريطة", "نار تنتشر في كل مكان، واللاعبين يركضون ويطلع فوقهم help بالاحمر (محلي)", function(v)
    if v then burnStart() else burnStop() end
end)
mkToggle(TabMap, "كائنات غريبة", "ظلام وكائنات طويلة تمسك اللاعبين وتاكلهم (محلي)", function(v)
    if v then return creaturesStart() else creaturesStop() end
end)

-- ---------- حماية ----------
mkToggle(TabProt, "حماية البلوكات", "ثلاث طبقات من بلوكات السكربت تلف حولك (محلي)", function(v)
    if v then return startShield() else releaseGroup("shield") end
end)
mkToggle(TabProt, "منع تطير", "يوقف السرعة الخارقة ويمنع اصطدام اللاعبين فيك", function(v) AF.on = v end)
mkToggle(TabProt, "حماية فقاعات", "فقاعة كبيرة من بلوكات السكربت تدور حولك (محلي)", function(v)
    if v then return startBubble() else releaseGroup("bubble") end
end)
mkToggle(TabProt, "حماية الهرم", "هرم من بلوكات السكربت حولك (محلي)", function(v)
    if v then return startPyramid() else releaseGroup("pyramid") end
end)

mkSlider(TabProt, "سرعة دوران الفقاعة", 0, 30, ShapeRot.bubble, function(v) ShapeRot.bubble = v end)
mkSlider(TabProt, "سرعة دوران الحماية (3 طبقات)", 0, 30, ShapeRot.shield, function(v) ShapeRot.shield = v end)
mkSlider(TabProt, "سرعة دوران الهرم", 0, 30, ShapeRot.pyramid, function(v) ShapeRot.pyramid = v end)

-- ---------- ادوات سريعة ----------
mkToggle(TabQuick, "السرعة", "يغيّر سرعة المشي", function(v) setSpeed(v) end)
mkSlider(TabQuick, "قيمة السرعة", 16, 200, Quick.speed, function(v) Quick.speed = v end)
mkToggle(TabQuick, "الطيران (للهواتف)", "تظهر ازرار ▲ ▼ على الشاشة للصعود والنزول، وعصا الحركة تحركك باتجاه الكاميرا", function(v)
    if v then return startFly() else stopFly() end
end)
mkSlider(TabQuick, "سرعة الطيران", 10, 200, Quick.flySpeed, function(v) Quick.flySpeed = v end)

-- ---------- اعدادات ----------
local themeNames = {}
pcall(function() for name in pairs(WindUI:GetThemes()) do table.insert(themeNames, name) end end)
if #themeNames == 0 then themeNames = { "Dark", "Light", "Red", "Indigo", "Violet", "Sky", "Amber", "Emerald", "Rose", "Plant" } end
table.sort(themeNames)
TabSet:Dropdown({
    Title = "لون الواجهة", Values = themeNames, Value = "Dark",
    Callback = function(v)
        if type(v) == "table" then v = v.Title or v[1] end
        pcall(function() WindUI:SetTheme(v) end)
    end,
})
TabSet:Button({ Title = "اغلاق الواجهة", Desc = "يقفل الواجهة فقط", Callback = function() pcall(function() Window:Destroy() end) end })

-- ================= التنظيف عند اعادة التشغيل =================
genv.NovaBHUnload = function()
    for _, fn in ipairs(cleanups) do pcall(fn) end
    for _, c in ipairs(conns) do pcall(function() c:Disconnect() end) end
    for k in pairs(Groups) do releaseGroup(k) end
    pcall(function() Window:Destroy() end)
    genv.NovaBHUnload = nil
end

notify("تم تحميل Nova Hub")
