--[[
    AED (MMV)
    كل التاثيرات محلية: تظهر عندك انت فقط، واللاعبين الحقيقيين ما يتاثرون.
]]

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")
local lp = Players.LocalPlayer
local mouse = lp:GetMouse()

local genv = (getgenv and getgenv()) or _G
if genv.AEDUnload then pcall(genv.AEDUnload) end

local State = { lang = "en", lock = false }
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
local function circle(o) return new("UICorner", { CornerRadius = UDim.new(0.5, 0) }, o) end
local function rnd(a, b) return a + math.random() * (b - a) end
local function getCam() return workspace.CurrentCamera end
local function getRoot() local c = lp.Character return c and c:FindFirstChild("HumanoidRootPart") end
local function guiParent()
    if gethui then
        local ok, h = pcall(gethui)
        if ok and h then return h end
    end
    local ok = pcall(function() return game:GetService("CoreGui").Name end)
    if ok then return game:GetService("CoreGui") end
    return lp:WaitForChild("PlayerGui")
end
local notifyFn = function() end
local function notify(t) pcall(notifyFn, t) end

-- ================= اللغات =================
local S = {
    en = {
        title = "AED (MMV)", tab_admin = "Admin", tab_set = "Settings",
        dryer = "Hair Dryer", dryer_d = "Gives you a hair dryer. Tap it to turn on, aim at players",
        laser = "Blue Laser", laser_d = "Gives you a blue laser. Tap on a player to hit",
        pick = "Pick a player", dino = "Spawn dinosaur", dino_d = "A dinosaur eats the selected player",
        space = "Send to space", space_d = "Time portal pulls a copy of the player in",
        clear = "Clear effects", clear_d = "Removes everything and shows players again",
        lang = "Language", lock = "Lock UI", lock_d = "You can never move the window",
        got = "Added to your backpack", need = "Pick a player first",
        pick_lang = "Choose language  |  اختر اللغة",
    },
    ar = {
        title = "AED (MMV)", tab_admin = "ادمن", tab_set = "الإعدادات",
        dryer = "استشوار", dryer_d = "يعطيك استشوار. اضغط عشان يشتغل ووجهه على اللاعبين",
        laser = "ليزر ازرق", laser_d = "يعطيك ليزر ازرق. اضغط على لاعب عشان تضربه",
        pick = "اختر لاعب", dino = "استدعاء ديناصور", dino_d = "ديناصور ياكل اللاعب المختار",
        space = "نقل للفضاء", space_d = "بوابة زمنية تسحب نسخة من اللاعب",
        clear = "مسح التأثيرات", clear_d = "يمسح كل شيء ويرجع اللاعبين",
        lang = "اللغة", lock = "تثبيت الواجهة", lock_d = "ما تقدر تحرك الواجهة ابدا",
        got = "وصلتك الاداة في الشنطة", need = "اختر لاعب اول",
        pick_lang = "Choose language  |  اختر اللغة",
    },
}
local function T(k) return S[State.lang][k] or k end

-- ================= الثيم =================
local Theme = { accent = Color3.fromRGB(70, 150, 255) }
local binds = {}
local BLACK, WHITE = Color3.new(0, 0, 0), Color3.new(1, 1, 1)
local function bindAccent(obj, prop, fn)
    table.insert(binds, { obj, prop, fn })
    obj[prop] = fn and fn(Theme.accent) or Theme.accent
end
local function dark(k) return function(c) return c:Lerp(BLACK, k) end end

-- ================= مجلد التاثيرات =================
local FXF = new("Folder", { Name = "AED_FX" }, workspace)
onCleanup(function() FXF:Destroy() end)

local function groundAt(pos)
    local params = RaycastParams.new()
    params.FilterType = Enum.RaycastFilterType.Exclude
    params.FilterDescendantsInstances = { lp.Character, FXF }
    local r = workspace:Raycast(pos + Vector3.new(0, 4, 0), Vector3.new(0, -60, 0), params)
    return r and r.Position.Y or nil
end

-- ================= اخفاء / نسخ شخصية محليا =================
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
local function cloneAccessories(ch)
    local out = {}
    for _, a in ipairs(ch:GetChildren()) do
        if a:IsA("Accessory") then
            local h = a:FindFirstChild("Handle")
            if h then
                local c = h:Clone()
                for _, d in ipairs(c:GetDescendants()) do if d:IsA("BaseScript") or d:IsA("Weld") or d:IsA("WeldConstraint") or d:IsA("Attachment") and false then d:Destroy() end end
                c.Anchored, c.CanCollide = false, true
                table.insert(out, c)
            end
        end
    end
    return out
end
local function dropAccessories(list, pos)
    for _, c in ipairs(list) do
        c.CFrame = CFrame.new(pos + Vector3.new(rnd(-3, 3), rnd(2, 5), rnd(-3, 3)))
        c.Parent = FXF
        c.AssemblyLinearVelocity = Vector3.new(rnd(-8, 8), rnd(6, 14), rnd(-8, 8))
        Debris:AddItem(c, 40)
    end
end

-- ================= دمى (نسخ محلية للاعبين) =================
local Puppets = {}
local function bubble(p, text)
    if not (p.model and p.model.Parent) then return end
    local head = p.model:FindFirstChild("Head")
    if not head then return end
    if p.bub then p.bub:Destroy() end
    local g = new("BillboardGui", { Adornee = head, Size = UDim2.fromOffset(150, 38), StudsOffset = Vector3.new(0, 3.2, 0), AlwaysOnTop = true }, head)
    local f = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE, BorderSizePixel = 0 }, g)
    corner(f, 12)
    new("TextLabel", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = text, Font = Enum.Font.GothamBold, TextSize = 18, TextColor3 = Color3.fromRGB(20, 20, 30) }, f)
    p.bub = g
    Debris:AddItem(g, 2.4)
end
local function finalRelease(plr)
    local p = Puppets[plr]
    if not p then return end
    Puppets[plr] = nil
    if p.model then pcall(function() p.model:Destroy() end) end
    if p.portal then pcall(function() p.portal.model:Destroy() end) end
    pcall(p.restore)
end
local function freePuppet(plr, hiddenFor)
    local p = Puppets[plr]
    if not p then return end
    if hiddenFor then
        p.mode = "hidden"
        if p.model then p.model:Destroy() p.model = nil end
        if p.portal then p.portal.model:Destroy() p.portal = nil end
        task.delay(hiddenFor, function() if Puppets[plr] == p then finalRelease(plr) end end)
    else
        finalRelease(plr)
    end
end
local function newPuppet(plr, mode)
    if Puppets[plr] then return nil end
    local ch = plr.Character
    local root = ch and ch:FindFirstChild("HumanoidRootPart")
    if not root then return nil end
    local c = cloneChar(ch)
    if not c then return nil end
    c.Parent = FXF
    local p = { plr = plr, model = c, restore = hideChar(ch), mode = mode, cf = root.CFrame, vel = Vector3.zero, av = Vector3.zero, t = 0, life = 4 }
    Puppets[plr] = p
    return p
end
onCleanup(function() for plr in pairs(Puppets) do finalRelease(plr) end end)
connect(Players.PlayerRemoving, function(plr) finalRelease(plr) end)

local function posOf(plr)
    local p = Puppets[plr]
    if p and p.model and p.mode ~= "dead" then return p.cf.Position end
    local ch = plr.Character
    local r = ch and ch:FindFirstChild("HumanoidRootPart")
    return r and r.Position
end

-- ================= استشوار =================
local Dryer = { on = false, tool = nil, nozzle = nil, emitter = nil }
local function giveDryer()
    local bp = lp:FindFirstChild("Backpack")
    if not bp then return end
    local old = bp:FindFirstChild("Hair Dryer") or (lp.Character and lp.Character:FindFirstChild("Hair Dryer"))
    if old then old:Destroy() end
    local tool = new("Tool", { Name = "Hair Dryer", RequiresHandle = true, CanBeDropped = false, ToolTip = "Tap to toggle the wind" })
    local h = new("Part", { Name = "Handle", Size = Vector3.new(0.9, 1.2, 2.4), Color = Color3.fromRGB(235, 90, 160), Material = Enum.Material.SmoothPlastic, CanCollide = false }, tool)
    new("Part", { Name = "Nozzle", Size = Vector3.new(1.1, 1.1, 0.5), Color = Color3.fromRGB(40, 40, 50), Material = Enum.Material.Metal, CanCollide = false, Massless = true, CFrame = h.CFrame * CFrame.new(0, 0.1, -1.4) }, tool)
    new("WeldConstraint", { Part0 = h, Part1 = tool.Nozzle }, tool.Nozzle)
    tool.Activated:Connect(function() Dryer.on = not Dryer.on end)
    tool.Unequipped:Connect(function() Dryer.on = false end)
    Dryer.tool = tool
    tool.Parent = bp
    notify(T("got"))
end
local function ensureNozzle()
    if Dryer.nozzle and Dryer.nozzle.Parent then return end
    Dryer.nozzle = new("Part", { Size = Vector3.new(1, 1, 1), Transparency = 1, Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false }, FXF)
    Dryer.emitter = new("ParticleEmitter", {
        Color = ColorSequence.new(Color3.fromRGB(235, 245, 255)), Rate = 0, Lifetime = NumberRange.new(0.4, 0.7), Speed = NumberRange.new(55, 70),
        SpreadAngle = Vector2.new(14, 14), EmissionDirection = Enum.NormalId.Front, Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.3), NumberSequenceKeypoint.new(1, 1.4) }),
        Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.5), NumberSequenceKeypoint.new(1, 1) }), LightEmission = 0.4,
    }, Dryer.nozzle)
end
local reactions = { "omg", "Admin??", "bro what", "STOP", "who did that" }
Updaters.dryer = function(dt, t)
    local tool = Dryer.tool
    local equipped = tool and tool.Parent == lp.Character and Dryer.on
    ensureNozzle()
    if not equipped then Dryer.emitter.Rate = 0 return end
    local handle = tool:FindFirstChild("Handle")
    if not handle then return end
    local dir = getCam().CFrame.LookVector
    local origin = handle.Position
    Dryer.nozzle.CFrame = CFrame.lookAt(origin + dir * 1.5, origin + dir * 3)
    Dryer.emitter.Rate = 220
    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= lp then
            local pos = posOf(plr)
            local p = Puppets[plr]
            if pos and (not p or p.mode == "blow" or p.mode == "portal") then
                local v = pos - origin
                if v.Magnitude <= 50 and v.Magnitude > 0.1 and v.Unit:Dot(dir) > 0.866 then
                    if not p then p = newPuppet(plr, "blow") end
                    if p then
                        p.vel = p.vel + dir * 160 * dt + Vector3.new(0, 30 * dt, 0)
                        if p.vel.Magnitude > 85 then p.vel = p.vel.Unit * 85 end
                        p.av = Vector3.new(rnd(-6, 6), rnd(-6, 6), rnd(-6, 6))
                        p.life = p.t + 3.5
                        if p.mode == "portal" and (not p.lastReact or p.t - p.lastReact > 3) then
                            p.lastReact = p.t
                            bubble(p, reactions[math.random(#reactions)])
                        end
                    end
                end
            end
        end
    end
end
onCleanup(function()
    Dryer.on = false
    if Dryer.tool then pcall(function() Dryer.tool:Destroy() end) end
end)

-- ================= ليزر ازرق =================
local function killPlayer(plr)
    if Puppets[plr] then return end
    local p = newPuppet(plr, "dead")
    if not p then return end
    local c = p.model
    for _, d in ipairs(c:GetDescendants()) do
        if d:IsA("Humanoid") then d:Destroy() end
    end
    for _, d in ipairs(c:GetDescendants()) do
        if d:IsA("JointInstance") or d:IsA("Weld") or d:IsA("WeldConstraint") then pcall(function() d:Destroy() end) end
    end
    local center = p.cf.Position
    for _, d in ipairs(c:GetDescendants()) do
        if d:IsA("BasePart") then
            d.Anchored = false
            d.CanCollide = d.Name ~= "HumanoidRootPart"
            local away = (d.Position - center)
            d.AssemblyLinearVelocity = (away.Magnitude > 0.1 and away.Unit or Vector3.yAxis) * rnd(8, 20) + Vector3.new(0, rnd(10, 24), 0)
            d.AssemblyAngularVelocity = Vector3.new(rnd(-10, 10), rnd(-10, 10), rnd(-10, 10))
            if d.Name:find("Torso") or d.Name:find("Arm") or d.Name:find("Leg") or d.Name == "Head" then
                local e = new("ParticleEmitter", {
                    Color = ColorSequence.new(Color3.fromRGB(150, 0, 12)), Rate = 45, Lifetime = NumberRange.new(0.5, 0.9), Speed = NumberRange.new(4, 9),
                    SpreadAngle = Vector2.new(180, 180), Size = NumberSequence.new(0.28), Transparency = NumberSequence.new(0.1, 1), Acceleration = Vector3.new(0, -25, 0),
                }, d)
                Debris:AddItem(e, 2.5)
                task.delay(1.4, function() if e.Parent then e.Rate = 0 end end)
            end
        end
    end
    local flash = new("Part", { Anchored = true, CanCollide = false, Transparency = 1, Position = center }, FXF)
    local pl = new("PointLight", { Color = Color3.fromRGB(80, 160, 255), Range = 24, Brightness = 6 }, flash)
    TweenService:Create(pl, TweenInfo.new(0.6), { Brightness = 0 }):Play()
    Debris:AddItem(flash, 1)
    task.delay(9, function()
        if Puppets[plr] == p then
            for _, d in ipairs(c:GetDescendants()) do if d:IsA("BasePart") then TweenService:Create(d, TweenInfo.new(1), { Transparency = 1 }):Play() end end
            task.wait(1.1)
            if Puppets[plr] == p then finalRelease(plr) end
        end
    end)
end

local Laser = { tool = nil }
local function giveLaser()
    local bp = lp:FindFirstChild("Backpack")
    if not bp then return end
    local old = bp:FindFirstChild("Blue Laser") or (lp.Character and lp.Character:FindFirstChild("Blue Laser"))
    if old then old:Destroy() end
    local tool = new("Tool", { Name = "Blue Laser", RequiresHandle = true, CanBeDropped = false, ToolTip = "Tap on a player" })
    local h = new("Part", { Name = "Handle", Size = Vector3.new(0.5, 0.5, 2.6), Color = Color3.fromRGB(40, 120, 255), Material = Enum.Material.Neon, CanCollide = false }, tool)
    tool.Activated:Connect(function()
        local ray = mouse.UnitRay
        local params = RaycastParams.new()
        params.FilterType = Enum.RaycastFilterType.Exclude
        params.FilterDescendantsInstances = { lp.Character, FXF }
        local res = workspace:Raycast(ray.Origin, ray.Direction * 400, params)
        local hitPos = res and res.Position or (ray.Origin + ray.Direction * 400)
        local from = h.Position
        local len = (hitPos - from).Magnitude
        local beam = new("Part", {
            Anchored = true, CanCollide = false, CanQuery = false, Material = Enum.Material.Neon, Color = Color3.fromRGB(60, 160, 255),
            Size = Vector3.new(0.35, 0.35, len), CFrame = CFrame.lookAt(from, hitPos) * CFrame.new(0, 0, -len / 2),
        }, FXF)
        TweenService:Create(beam, TweenInfo.new(0.25), { Transparency = 1, Size = Vector3.new(0.05, 0.05, len) }):Play()
        Debris:AddItem(beam, 0.3)
        local m = res and res.Instance and res.Instance:FindFirstAncestorOfClass("Model")
        local plr = m and Players:GetPlayerFromCharacter(m)
        if plr and plr ~= lp then killPlayer(plr) end
    end)
    Laser.tool = tool
    tool.Parent = bp
    notify(T("got"))
end
onCleanup(function() if Laser.tool then pcall(function() Laser.tool:Destroy() end) end end)

-- ================= تحديث الدمى (طيران / بوابة) =================
local function applyScale(model, s)
    pcall(function() model:ScaleTo(math.max(s, 0.05)) end)
end

local function buildPortal(frame)
    local m = new("Model", { Name = "AED_Portal" }, FXF)
    local segs, orbs = {}, {}
    local function part(size, shape, color, tr)
        return new("Part", { Size = size, Shape = shape or Enum.PartType.Block, Color = color, Material = Enum.Material.Neon, Transparency = tr or 0,
            Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false }, m)
    end
    for i = 1, 24 do
        segs[i] = part(Vector3.new(1.7, 2.2, 1.2), nil, Color3.fromHSV(0.7 + 0.1 * (i % 2), 0.8, 1))
    end
    local disc = part(Vector3.new(11, 11, 0.5), Enum.PartType.Ball, Color3.fromRGB(70, 30, 190), 0.2)
    local disc2 = part(Vector3.new(7, 7, 0.4), Enum.PartType.Ball, Color3.fromRGB(180, 80, 255), 0.35)
    for i = 1, 10 do orbs[i] = part(Vector3.new(0.7, 0.7, 0.7), Enum.PartType.Ball, Color3.fromRGB(150, 230, 255), 0.1) end
    new("PointLight", { Color = Color3.fromRGB(150, 90, 255), Range = 28, Brightness = 4 }, disc)
    return { model = m, segs = segs, disc = disc, disc2 = disc2, orbs = orbs, frame = frame, t = 0, s = 0 }
end
local function updatePortal(po, dt, scale)
    po.t = po.t + dt
    local s = scale
    local R = 6 * s
    for i, p in ipairs(po.segs) do
        local a = (i / #po.segs) * math.pi * 2 + po.t * 1.2
        p.CFrame = po.frame * CFrame.new(math.cos(a) * R, math.sin(a) * R, 0) * CFrame.Angles(0, 0, a)
        p.Size = Vector3.new(1.7 * s, 2.2 * s, 1.2 * s)
    end
    po.disc.Size = Vector3.new(11 * s, 11 * s, 0.5)
    po.disc.CFrame = po.frame
    po.disc2.Size = Vector3.new(7 * s, 7 * s, 0.4)
    po.disc2.CFrame = po.frame * CFrame.new(0, 0, 0.1)
    for i, o in ipairs(po.orbs) do
        local k = (po.t * 0.6 + i / #po.orbs) % 1
        local a = po.t * 3 + i
        local r = 5 * s * (1 - k)
        o.CFrame = po.frame * CFrame.new(math.cos(a) * r, math.sin(a) * r, -0.3)
        o.Transparency = 0.1 + 0.8 * k
    end
end

local function groundY(pos)
    return groundAt(pos)
end

Updaters.puppets = function(dt, t)
    for plr, p in pairs(Puppets) do
        if not p.model and p.mode ~= "hidden" then
            Puppets[plr] = nil
        elseif p.mode == "blow" and p.model then
            p.t = p.t + dt
            p.vel = p.vel + Vector3.new(0, -35, 0) * dt
            local pos = p.cf.Position + p.vel * dt
            local gy = groundY(pos)
            if gy and pos.Y < gy + 2.5 then
                pos = Vector3.new(pos.X, gy + 2.5, pos.Z)
                if p.vel.Y < 0 then p.vel = Vector3.new(p.vel.X * 0.85, 0, p.vel.Z * 0.85) end
            end
            p.cf = CFrame.new(pos) * (p.cf - p.cf.Position) * CFrame.Angles(p.av.X * dt, p.av.Y * dt, p.av.Z * dt)
            p.model:PivotTo(p.cf)
            if p.t > p.life then freePuppet(plr) end
        elseif p.mode == "portal" and p.model then
            p.t = p.t + dt
            local po = p.portal
            local center = po.frame.Position
            if p.sucked then
                p.suckT = p.suckT + dt
                local k = math.clamp(p.suckT / 0.8, 0, 1)
                local pos = p.cf.Position:Lerp(center, k * 0.35 + 0.05)
                p.cf = CFrame.new(pos) * (p.cf - p.cf.Position) * CFrame.Angles(0, dt * 14, dt * 9)
                p.model:PivotTo(p.cf)
                applyScale(p.model, 1 - k)
                updatePortal(po, dt, k < 1 and 1 or math.clamp(1 - (p.suckT - 0.8) / 0.5, 0, 1))
                if p.suckT > 1.3 then freePuppet(plr, 12) end
            else
                local grow = math.clamp(p.t / 0.8, 0, 1)
                updatePortal(po, dt, grow)
                if p.t > 0.35 and not p.said1 then p.said1 = true bubble(p, "What?") end
                if p.t > 1.6 and not p.said2 then p.said2 = true bubble(p, "Admin?") end
                local pos = p.cf.Position
                local toPortal = Vector3.new(center.X - pos.X, 0, center.Z - pos.Z)
                local flee = (-toPortal).Unit * 15
                local pull = toPortal.Unit * math.max(0, (p.t - 1) * 11)
                local move = (flee + pull) * (p.t > 0.5 and 1 or 0)
                p.vel = p.vel * 0.9
                local np = pos + (move + p.vel) * dt
                local gy = groundY(np)
                if gy then np = Vector3.new(np.X, gy + 3, np.Z) end
                local face = (move + p.vel)
                local look = face.Magnitude > 0.5 and CFrame.lookAt(np, np + Vector3.new(face.X, 0, face.Z)) or CFrame.new(np) * (p.cf - p.cf.Position)
                p.cf = look * CFrame.Angles(0, 0, math.sin(p.t * 9) * 0.08)
                p.model:PivotTo(p.cf)
                if toPortal.Magnitude < 4 and p.t > 2 then
                    p.sucked, p.suckT = true, 0
                    bubble(p, "Admin?!")
                end
            end
        end
    end
end

local function sendToSpace(plr)
    if Puppets[plr] then return end
    local p = newPuppet(plr, "portal")
    if not p then return end
    local back = p.cf.LookVector
    local pos = p.cf.Position + back * 11
    local gy = groundY(pos)
    if gy then pos = Vector3.new(pos.X, gy + 6, pos.Z) end
    p.portal = buildPortal(CFrame.lookAt(pos, p.cf.Position))
end

-- ================= ديناصور =================
local function makeDino(pos)
    local m = new("Model", { Name = "AED_Dino" }, FXF)
    local entries = {}
    local green, dgreen, white = Color3.fromRGB(66, 142, 72), Color3.fromRGB(42, 100, 54), Color3.fromRGB(245, 245, 235)
    local function P(size, shape, color, mat)
        return new("Part", { Size = size, Shape = shape or Enum.PartType.Block, Color = color or green, Material = mat or Enum.Material.SmoothPlastic,
            Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false }, m)
    end
    local function fixed(size, off, shape, color, mat) entries[#entries + 1] = { p = P(size, shape, color, mat), off = off } end
    local function head(size, off, shape, color, mat) entries[#entries + 1] = { p = P(size, shape, color, mat), off = off, head = true } end
    fixed(Vector3.new(8, 8.5, 14), CFrame.new(0, 9, 0), Enum.PartType.Ball)
    fixed(Vector3.new(3.4, 4.5, 5), CFrame.new(0, 12, -5.5) * CFrame.Angles(0.5, 0, 0))
    head(Vector3.new(4.2, 3, 6), CFrame.new(0, 0, 0))
    for i = 0, 3 do
        head(Vector3.new(0.4, 0.8, 0.4), CFrame.new(-1.5, -1.8, -1 - i * 1.2), nil, white)
        head(Vector3.new(0.4, 0.8, 0.4), CFrame.new(1.5, -1.8, -1 - i * 1.2), nil, white)
    end
    head(Vector3.new(0.9, 0.9, 0.9), CFrame.new(-1.5, 1.2, -1.5), Enum.PartType.Ball, Color3.fromRGB(255, 220, 40), Enum.Material.Neon)
    head(Vector3.new(0.9, 0.9, 0.9), CFrame.new(1.5, 1.2, -1.5), Enum.PartType.Ball, Color3.fromRGB(255, 220, 40), Enum.Material.Neon)
    local jaw = { p = P(Vector3.new(3.8, 0.9, 5.6), nil, dgreen), jaw = true }
    entries[#entries + 1] = jaw
    for i = 1, 4 do
        entries[#entries + 1] = { p = P(Vector3.new(3.4 - i * 0.5, 3.2 - i * 0.5, 4), nil, green), off = CFrame.new(0, 8.2 - i * 0.2, 6.5 + (i - 1) * 3.6), tail = i }
    end
    for _, sx in ipairs({ -1, 1 }) do
        entries[#entries + 1] = { p = P(Vector3.new(2.8, 6.5, 4), nil, dgreen), pivot = Vector3.new(sx * 2.8, 7, 1.5), len = 6.5, phase = sx > 0 and 0 or math.pi, leg = true }
        fixed(Vector3.new(1, 2.4, 1), CFrame.new(sx * 1.6, 11, -4.8) * CFrame.Angles(0.5, 0, 0), nil, dgreen)
    end
    local light = new("PointLight", { Color = Color3.fromRGB(255, 200, 60), Range = 14, Brightness = 0.6 }, entries[1].p)
    return { model = m, entries = entries, pos = pos, yaw = 0, walk = 0, state = "run", t0 = os.clock(), jaw = jaw, light = light }
end

local function startDino(plr)
    local ch = plr.Character
    local root = ch and ch:FindFirstChild("HumanoidRootPart")
    if not root or Puppets[plr] then return end
    local a = math.random() * math.pi * 2
    local pos = root.Position + Vector3.new(math.cos(a) * 55, 0, math.sin(a) * 55)
    local gy = groundY(pos)
    pos = Vector3.new(pos.X, gy or root.Position.Y - 3, pos.Z)
    local d = makeDino(pos)
    d.target = plr
    d.accs = cloneAccessories(ch)
    local alive = true
    local conn
    conn = RunService.Heartbeat:Connect(function(dt)
        if not alive then conn:Disconnect() return end
        local t = os.clock()
        local tr = plr.Character and plr.Character:FindFirstChild("HumanoidRootPart")
        local e = t - d.t0
        local open, lunge, pitch = 0.1 + math.sin(t * 3) * 0.05, 0, 0
        if d.state == "run" then
            if not tr then d.state, d.t0 = "leave", t return end
            local to = Vector3.new(tr.Position.X - d.pos.X, 0, tr.Position.Z - d.pos.Z)
            d.yaw = math.atan2(-to.X, -to.Z)
            if to.Magnitude > 9 then
                d.pos = d.pos + to.Unit * 40 * dt
                d.walk = d.walk + dt * 9
                local gy2 = groundY(d.pos)
                if gy2 then d.pos = Vector3.new(d.pos.X, gy2, d.pos.Z) end
            else
                d.state, d.t0 = "bite", t
                d.catchPos = tr.Position
                d.victim = newPuppet(plr, "eaten")
            end
        elseif d.state == "bite" then
            lunge = math.clamp(e / 0.3, 0, 1) * 5
            pitch = -0.3 * math.clamp(e / 0.3, 0, 1)
            open = e < 0.35 and 1 or 0.15
            local v = d.victim
            if v and v.model then
                local base = CFrame.new(d.pos) * CFrame.Angles(0, d.yaw, 0)
                local mouth = base * CFrame.new(0, 11 + math.min(e, 1.5) * 2.5, -6 - lunge + e * 2.5)
                v.cf = mouth * CFrame.Angles(math.rad(70) * math.min(e, 1), 0, 0)
                v.model:PivotTo(v.cf)
                applyScale(v.model, 1 - math.clamp((e - 0.4) / 1.4, 0, 1) * 0.95)
            end
            if e > 2 then
                dropAccessories(d.accs, d.catchPos or d.pos)
                d.accs = {}
                freePuppet(plr, 14)
                d.state, d.t0 = "eat", t
            end
        elseif d.state == "eat" then
            pitch = 0.5
            open = 0.3 + math.abs(math.sin(e * 6)) * 0.3
            if e > 2.2 then d.state, d.t0, d.yaw = "leave", t, d.yaw + math.pi * 0.8 end
        elseif d.state == "leave" then
            d.pos = d.pos + Vector3.new(-math.sin(d.yaw), 0, -math.cos(d.yaw)) * 14 * dt
            d.walk = d.walk + dt * 5
            local gy2 = groundY(d.pos)
            if gy2 then d.pos = Vector3.new(d.pos.X, gy2, d.pos.Z) end
            if e > 5 then alive = false d.model:Destroy() return end
        end
        if not d.model.Parent then alive = false return end
        local base = CFrame.new(d.pos) * CFrame.Angles(0, d.yaw, 0)
        local bob = math.abs(math.sin(d.walk)) * 0.6
        base = base * CFrame.new(0, bob, 0)
        local headCF = CFrame.new(0, 13.5, -8 - lunge) * CFrame.Angles(pitch, 0, 0)
        for _, en in ipairs(d.entries) do
            if en.leg then
                en.p.CFrame = base * CFrame.new(en.pivot) * CFrame.Angles(math.sin(d.walk + en.phase) * 0.6, 0, 0) * CFrame.new(0, -en.len / 2, 0)
            elseif en.tail then
                en.p.CFrame = base * CFrame.Angles(0, math.sin(t * 2.2) * 0.12 * en.tail, 0) * en.off
            elseif en.head then
                en.p.CFrame = base * headCF * en.off
            elseif en.jaw then
                en.p.CFrame = base * headCF * CFrame.new(0, -1.5, 0) * CFrame.Angles(-open, 0, 0) * CFrame.new(0, 0, -2.6)
            else
                en.p.CFrame = base * en.off
            end
        end
    end)
    table.insert(conns, conn)
end

local function clearAll()
    for plr in pairs(Puppets) do finalRelease(plr) end
    for _, c in ipairs(FXF:GetChildren()) do
        if c.Name == "AED_Dino" or c.Name == "AED_Portal" then c:Destroy() end
    end
end

-- ================= الحلقة الرئيسية =================
connect(RunService.Heartbeat, function(dt)
    local t = os.clock()
    for _, fn in pairs(Updaters) do
        local ok, err = pcall(fn, dt, t)
        if not ok and not genv.AEDWarned then genv.AEDWarned = true warn("[AED] " .. tostring(err)) end
    end
end)

-- ================= واجهة اللغة =================
local UIRef = { gui = nil, pos = nil }
local Sel = { player = nil }

local function showLangPicker(onPick)
    local gui = new("ScreenGui", { Name = "AED_Lang", ResetOnSpawn = false, DisplayOrder = 900, IgnoreGuiInset = true }, guiParent())
    onCleanup(function() pcall(function() gui:Destroy() end) end)
    local card = new("CanvasGroup", {
        AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(300, 170),
        BackgroundTransparency = 0.25, BorderSizePixel = 0, GroupTransparency = 1,
    }, gui)
    bindAccent(card, "BackgroundColor3", dark(0.88))
    corner(card, 18)
    local st = new("UIStroke", { Thickness = 2, Transparency = 0.15 }, card)
    bindAccent(st, "Color")
    new("TextLabel", {
        Position = UDim2.fromOffset(0, 12), Size = UDim2.new(1, 0, 0, 30), BackgroundTransparency = 1, Text = S.en.pick_lang,
        Font = Enum.Font.GothamBold, TextSize = 17, TextColor3 = WHITE,
    }, card)
    local function btn(x, flag, name, lang)
        local b = new("TextButton", {
            Position = UDim2.new(x, x == 0 and 18 or -18, 0, 56), AnchorPoint = Vector2.new(x, 0), Size = UDim2.new(0.5, -27, 0, 90),
            BackgroundTransparency = 0.4, BorderSizePixel = 0, Text = flag .. "\n" .. name, Font = Enum.Font.GothamBold, TextSize = 18,
            TextColor3 = WHITE, AutoButtonColor = false,
        }, card)
        bindAccent(b, "BackgroundColor3", dark(0.55))
        corner(b, 14)
        b.MouseButton1Click:Connect(function()
            State.lang = lang
            TweenService:Create(card, TweenInfo.new(0.25), { GroupTransparency = 1 }):Play()
            task.wait(0.28)
            gui:Destroy()
            onPick()
        end)
    end
    btn(0, "🇸🇦", "العربية", "ar")
    btn(1, "🇺🇸", "English", "en")
    TweenService:Create(card, TweenInfo.new(0.4, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { GroupTransparency = 0 }):Play()
end

-- ================= الواجهة الرئيسية =================
local function buildUI()
    if UIRef.gui then pcall(function() UIRef.gui:Destroy() end) end
    local ar = State.lang == "ar"
    local alignT = ar and Enum.TextXAlignment.Right or Enum.TextXAlignment.Left
    local gui = new("ScreenGui", { Name = "AED_UI", ResetOnSpawn = false, DisplayOrder = 800 }, guiParent())
    UIRef.gui = gui
    onCleanup(function() pcall(function() gui:Destroy() end) end)

    local vp = getCam().ViewportSize
    local W, H = math.min(500, vp.X * 0.88), math.min(330, vp.Y * 0.88)
    local main = new("CanvasGroup", {
        AnchorPoint = Vector2.new(0.5, 0.5), Position = UIRef.pos or UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(W * 0.85, H * 0.85),
        BackgroundTransparency = 0.25, BorderSizePixel = 0, Active = true, GroupTransparency = 1,
    }, gui)
    bindAccent(main, "BackgroundColor3", dark(0.9))
    corner(main, 18)
    local ms = new("UIStroke", { Thickness = 2, Transparency = 0.1 }, main)
    bindAccent(ms, "Color")

    local top = new("Frame", { Size = UDim2.new(1, 0, 0, 44), BackgroundTransparency = 0.5, BorderSizePixel = 0 }, main)
    bindAccent(top, "BackgroundColor3", dark(0.75))
    new("TextLabel", {
        Position = UDim2.fromOffset(ar and 56 or 16, 0), Size = UDim2.new(1, -72, 1, 0), BackgroundTransparency = 1, Text = T("title"),
        Font = Enum.Font.GothamBlack, TextSize = 21, TextColor3 = WHITE, TextXAlignment = alignT,
    }, top)

    local close = new("TextButton", {
        AnchorPoint = Vector2.new(ar and 0 or 1, 0.5), Position = UDim2.new(ar and 0 or 1, ar and 10 or -10, 0.5, 0), Size = UDim2.fromOffset(30, 30),
        BackgroundColor3 = Color3.fromRGB(200, 40, 60), Text = "", AutoButtonColor = false,
    }, top)
    circle(close)
    local ringI = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.55, 0), Size = UDim2.fromOffset(14, 14), BackgroundTransparency = 1 }, close)
    circle(ringI)
    new("UIStroke", { Thickness = 2, Color = WHITE }, ringI)
    new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, -8), Size = UDim2.fromOffset(6, 5), BackgroundColor3 = Color3.fromRGB(200, 40, 60), BorderSizePixel = 0 }, close)
    corner(new("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 5), Size = UDim2.fromOffset(2, 9), BackgroundColor3 = WHITE, BorderSizePixel = 0 }, close), 1)
    close.MouseButton1Click:Connect(function()
        TweenService:Create(main, TweenInfo.new(0.25), { GroupTransparency = 1 }):Play()
        task.wait(0.28)
        if genv.AEDUnload then genv.AEDUnload() end
    end)

    local dragging, startIn, startPos
    top.InputBegan:Connect(function(i)
        if State.lock then return end
        if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
            dragging, startIn, startPos = true, i.Position, main.Position
        end
    end)
    connect(UIS.InputChanged, function(i)
        if dragging and not State.lock and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then
            local d = i.Position - startIn
            main.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y)
            UIRef.pos = main.Position
        end
    end)
    connect(UIS.InputEnded, function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then dragging = false end
    end)

    local tabRow = new("Frame", { Position = UDim2.fromOffset(12, 50), Size = UDim2.new(1, -24, 0, 32), BackgroundTransparency = 1 }, main)
    new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 8), HorizontalAlignment = ar and Enum.HorizontalAlignment.Right or Enum.HorizontalAlignment.Left }, tabRow)
    local content = new("Frame", { Position = UDim2.fromOffset(12, 88), Size = UDim2.new(1, -24, 1, -98), BackgroundTransparency = 1 }, main)
    local tabs = {}
    local function selectTab(t)
        for _, x in ipairs(tabs) do
            x.page.Visible = (x == t)
            x.btn.BackgroundTransparency = (x == t) and 0.15 or 0.65
        end
    end
    local function addTab(name)
        local b = new("TextButton", { Size = UDim2.fromOffset(110, 32), BorderSizePixel = 0, Text = name, Font = Enum.Font.GothamBold, TextSize = 14, TextColor3 = WHITE, AutoButtonColor = false }, tabRow)
        bindAccent(b, "BackgroundColor3")
        corner(b, 10)
        local page = new("ScrollingFrame", {
            Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 3,
            CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, Visible = false,
        }, content)
        new("UIListLayout", { Padding = UDim.new(0, 8) }, page)
        new("UIPadding", { PaddingRight = UDim.new(0, 4), PaddingLeft = UDim.new(0, 4) }, page)
        local t = { btn = b, page = page }
        table.insert(tabs, t)
        b.MouseButton1Click:Connect(function() selectTab(t) end)
        return page
    end

    local function row(page, h)
        local f = new("Frame", { Size = UDim2.new(1, 0, 0, h or 46), BackgroundTransparency = 0.4, BorderSizePixel = 0 }, page)
        bindAccent(f, "BackgroundColor3", dark(0.78))
        corner(f, 12)
        local s = new("UIStroke", { Thickness = 1, Transparency = 0.65 }, f)
        bindAccent(s, "Color")
        return f
    end
    local function labels(f, title, desc)
        local x = ar and 20 or 14
        new("TextLabel", {
            Position = UDim2.fromOffset(x, desc and 5 or 0), Size = UDim2.new(1, -60, 0, desc and 20 or 46), BackgroundTransparency = 1,
            Text = title, Font = Enum.Font.GothamBold, TextSize = 14, TextColor3 = WHITE, TextXAlignment = alignT,
        }, f)
        if desc then
            new("TextLabel", {
                Position = UDim2.fromOffset(x, 25), Size = UDim2.new(1, -60, 0, 16), BackgroundTransparency = 1, Text = desc,
                Font = Enum.Font.Gotham, TextSize = 11, TextColor3 = Color3.fromRGB(185, 185, 205), TextXAlignment = alignT, TextTruncate = Enum.TextTruncate.AtEnd,
            }, f)
        end
    end
    local function button(page, title, desc, fn)
        local f = row(page, desc and 50 or 42)
        labels(f, title, desc)
        local b = new("TextButton", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "", AutoButtonColor = false }, f)
        b.MouseButton1Click:Connect(function()
            TweenService:Create(f, TweenInfo.new(0.1), { BackgroundTransparency = 0.1 }):Play()
            task.delay(0.12, function() TweenService:Create(f, TweenInfo.new(0.2), { BackgroundTransparency = 0.4 }):Play() end)
            local ok, err = pcall(fn)
            if not ok then warn("[AED] " .. tostring(err)) end
        end)
    end

    -- اختيار لاعب (صور مصغرة)
    local function playerPicker(page)
        local box = new("Frame", { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1 }, page)
        new("UIListLayout", { Padding = UDim.new(0, 4) }, box)
        local head = row(box, 44)
        local hb = new("TextButton", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "", AutoButtonColor = false }, head)
        local icon = new("ImageLabel", { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 10, 0.5, 0), Size = UDim2.fromOffset(28, 28), BackgroundTransparency = 1, Visible = false }, head)
        circle(icon)
        local hText = new("TextLabel", {
            Position = UDim2.fromOffset(14, 0), Size = UDim2.new(1, -50, 1, 0), BackgroundTransparency = 1, Text = T("pick"),
            Font = Enum.Font.GothamBold, TextSize = 14, TextColor3 = WHITE, TextXAlignment = alignT, TextTruncate = Enum.TextTruncate.AtEnd,
        }, head)
        new("TextLabel", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -12, 0.5, 0), Size = UDim2.fromOffset(20, 20), BackgroundTransparency = 1, Text = "▾", Font = Enum.Font.GothamBold, TextSize = 16, TextColor3 = WHITE }, head)
        local list = new("ScrollingFrame", {
            Size = UDim2.new(1, 0, 0, 140), BackgroundTransparency = 0.35, BorderSizePixel = 0, Visible = false,
            ScrollBarThickness = 3, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y,
        }, box)
        bindAccent(list, "BackgroundColor3", dark(0.82))
        corner(list, 12)
        local ls = new("UIStroke", { Thickness = 1.2, Transparency = 0.35 }, list)
        bindAccent(ls, "Color")
        new("UIListLayout", { Padding = UDim.new(0, 3) }, list)
        new("UIPadding", { PaddingTop = UDim.new(0, 5), PaddingLeft = UDim.new(0, 5), PaddingRight = UDim.new(0, 5), PaddingBottom = UDim.new(0, 5) }, list)
        local function refresh()
            for _, c in ipairs(list:GetChildren()) do if c:IsA("TextButton") then c:Destroy() end end
            for _, plr in ipairs(Players:GetPlayers()) do
                if plr ~= lp then
                    local b = new("TextButton", { Size = UDim2.new(1, 0, 0, 34), BackgroundTransparency = 0.6, BorderSizePixel = 0, Text = "", AutoButtonColor = false }, list)
                    bindAccent(b, "BackgroundColor3", dark(0.5))
                    corner(b, 8)
                    local im = new("ImageLabel", {
                        Position = UDim2.fromOffset(5, 4), Size = UDim2.fromOffset(26, 26), BackgroundTransparency = 1,
                        Image = "rbxthumb://type=AvatarHeadShot&id=" .. plr.UserId .. "&w=48&h=48",
                    }, b)
                    circle(im)
                    new("TextLabel", {
                        Position = UDim2.fromOffset(38, 0), Size = UDim2.new(1, -44, 1, 0), BackgroundTransparency = 1, Text = plr.DisplayName .. "  (@" .. plr.Name .. ")",
                        Font = Enum.Font.GothamMedium, TextSize = 13, TextColor3 = WHITE, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd,
                    }, b)
                    b.MouseButton1Click:Connect(function()
                        Sel.player = plr
                        hText.Text = plr.DisplayName
                        hText.Position = UDim2.fromOffset(46, 0)
                        icon.Image = im.Image
                        icon.Visible = true
                        list.Visible = false
                    end)
                end
            end
        end
        hb.MouseButton1Click:Connect(function()
            list.Visible = not list.Visible
            if list.Visible then refresh() end
        end)
    end

    local pAdmin = addTab(T("tab_admin"))
    local pSet = addTab(T("tab_set"))

    local function needPlayer()
        local p = Sel.player
        if not (p and p.Parent) then notify(T("need")) return nil end
        return p
    end

    button(pAdmin, T("dryer"), T("dryer_d"), giveDryer)
    button(pAdmin, T("laser"), T("laser_d"), giveLaser)
    playerPicker(pAdmin)
    button(pAdmin, T("dino"), T("dino_d"), function() local p = needPlayer() if p then startDino(p) end end)
    button(pAdmin, T("space"), T("space_d"), function() local p = needPlayer() if p then sendToSpace(p) end end)
    button(pAdmin, T("clear"), T("clear_d"), clearAll)

    local lr = row(pSet, 46)
    labels(lr, T("lang"))
    local function langBtn(lang, text, xoff)
        local b = new("TextButton", {
            AnchorPoint = Vector2.new(ar and 0 or 1, 0.5), Position = UDim2.new(ar and 0 or 1, xoff, 0.5, 0), Size = UDim2.fromOffset(84, 28),
            BorderSizePixel = 0, Text = text, Font = Enum.Font.GothamBold, TextSize = 13, TextColor3 = WHITE, AutoButtonColor = false,
            BackgroundTransparency = State.lang == lang and 0.1 or 0.7,
        }, lr)
        bindAccent(b, "BackgroundColor3")
        corner(b, 9)
        b.MouseButton1Click:Connect(function()
            if State.lang == lang then return end
            State.lang = lang
            buildUI()
        end)
    end
    if ar then langBtn("ar", "🇸🇦 العربية", 12) langBtn("en", "🇺🇸 English", 102)
    else langBtn("en", "🇺🇸 English", -102) langBtn("ar", "🇸🇦 العربية", -12) end

    local lk = row(pSet, 50)
    labels(lk, T("lock"), T("lock_d"))
    local sw = new("TextButton", {
        AnchorPoint = Vector2.new(ar and 0 or 1, 0.5), Position = UDim2.new(ar and 0 or 1, ar and 14 or -14, 0.5, 0), Size = UDim2.fromOffset(46, 24),
        BackgroundColor3 = Color3.fromRGB(70, 66, 90), Text = "", AutoButtonColor = false,
    }, lk)
    circle(sw)
    local knob = new("Frame", { Position = UDim2.fromOffset(3, 3), Size = UDim2.fromOffset(18, 18), BackgroundColor3 = WHITE, BorderSizePixel = 0 }, sw)
    circle(knob)
    local function setLock(v)
        State.lock = v
        TweenService:Create(knob, TweenInfo.new(0.15), { Position = v and UDim2.fromOffset(25, 3) or UDim2.fromOffset(3, 3) }):Play()
        sw.BackgroundColor3 = v and Theme.accent or Color3.fromRGB(70, 66, 90)
    end
    setLock(State.lock)
    sw.MouseButton1Click:Connect(function() setLock(not State.lock) end)

    local toast = new("TextLabel", {
        AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -8), Size = UDim2.fromOffset(240, 26), BackgroundColor3 = Color3.fromRGB(10, 8, 18),
        BackgroundTransparency = 1, TextTransparency = 1, Text = "", Font = Enum.Font.GothamBold, TextSize = 12, TextColor3 = WHITE,
    }, main)
    corner(toast, 8)
    local token = 0
    notifyFn = function(text)
        token = token + 1
        local my = token
        toast.Text = text
        TweenService:Create(toast, TweenInfo.new(0.15), { BackgroundTransparency = 0.1, TextTransparency = 0 }):Play()
        task.delay(2.4, function()
            if my == token then TweenService:Create(toast, TweenInfo.new(0.3), { BackgroundTransparency = 1, TextTransparency = 1 }):Play() end
        end)
    end

    selectTab(tabs[1])
    TweenService:Create(main, TweenInfo.new(0.45, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { GroupTransparency = 0, Size = UDim2.fromOffset(W, H) }):Play()
end

-- ================= التنظيف والتشغيل =================
genv.AEDUnload = function()
    for _, fn in ipairs(cleanups) do pcall(fn) end
    for _, c in ipairs(conns) do pcall(function() c:Disconnect() end) end
    conns, cleanups = {}, {}
    genv.AEDUnload = nil
end

showLangPicker(function()
    local ok, err = pcall(buildUI)
    if not ok then warn("[AED] " .. tostring(err)) end
end)
