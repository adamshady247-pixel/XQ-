--[[ Admin Hammer v4 | Delta | محلي فقط ]]

-- ===== الاعدادات =====
local HAMMER_MODEL_ID = nil                      -- رقم موديل مطرقة (اختياري)
local SOUND_ID = "rbxasset://sounds/collide.wav" -- غيره لرقم صوت: "rbxassetid://..."
local SOUND_VOLUME = 2
local PIECE_SIZE = 0.6        -- حجم القطعة (اصغر = اصغر)
local MAX_PIECES = 320        -- اقصى عدد قطع للبلوك الواحد
local PIECE_LIFETIME = 4      -- ثواني قبل ما تختفي القطع
local FALL_TIME = 3.5         -- مدة سقوط اللاعب (محليا)
local BIG_SIZE = 8            -- البلوك اللي اطول بعد فيه >= هذا الرقم يتشقق اول
local HITS_TO_BREAK = 3       -- عدد الضربات للبلوكات الكبيرة

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")
local lp = Players.LocalPlayer
local mouse = lp:GetMouse()

local function isCharacterPart(p)
    local m = p:FindFirstAncestorOfClass("Model")
    return m and m:FindFirstChildOfClass("Humanoid") ~= nil
end

-- ===== مؤثرات =====
local function playSound(pos, vol, speed)
    local a = Instance.new("Part")
    a.Anchored = true
    a.CanCollide = false
    a.CanQuery = false
    a.Transparency = 1
    a.Size = Vector3.new(0.1, 0.1, 0.1)
    a.Position = pos
    a.Parent = workspace
    local s = Instance.new("Sound")
    s.SoundId = SOUND_ID
    s.Volume = vol or SOUND_VOLUME
    s.PlaybackSpeed = speed or (0.85 + math.random() * 0.3)
    s.RollOffMaxDistance = 150
    s.Parent = a
    s:Play()
    Debris:AddItem(a, 3)
end

local function impactRing(pos)
    local ring = Instance.new("Part")
    ring.Shape = Enum.PartType.Ball
    ring.Anchored = true
    ring.CanCollide = false
    ring.CanQuery = false
    ring.CanTouch = false
    ring.Material = Enum.Material.Neon
    ring.Color = Color3.fromRGB(255, 190, 110)
    ring.Transparency = 0.35
    ring.Size = Vector3.new(1, 1, 1)
    ring.Position = pos
    ring.Parent = workspace
    TweenService:Create(ring, TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
        Size = Vector3.new(9, 9, 9), Transparency = 1,
    }):Play()
    Debris:AddItem(ring, 0.5)
end

local function dust(pos, color, amount)
    local a = Instance.new("Part")
    a.Anchored = true
    a.CanCollide = false
    a.CanQuery = false
    a.Transparency = 1
    a.Size = Vector3.new(0.1, 0.1, 0.1)
    a.Position = pos
    a.Parent = workspace
    local e = Instance.new("ParticleEmitter")
    e.Color = ColorSequence.new(color)
    e.Rate = 0
    e.Lifetime = NumberRange.new(0.4, 0.8)
    e.Speed = NumberRange.new(6, 14)
    e.SpreadAngle = Vector2.new(180, 180)
    e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.5), NumberSequenceKeypoint.new(1, 0) })
    e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.2), NumberSequenceKeypoint.new(1, 1) })
    e.Parent = a
    e:Emit(amount or 18)
    Debris:AddItem(a, 1.5)
end

local function shake(power)
    local hum = lp.Character and lp.Character:FindFirstChildOfClass("Humanoid")
    if not hum then return end
    task.spawn(function()
        local t0 = os.clock()
        while os.clock() - t0 < 0.18 do
            local k = 1 - (os.clock() - t0) / 0.18
            hum.CameraOffset = Vector3.new((math.random() - 0.5) * power * k, (math.random() - 0.5) * power * k, 0)
            RunService.RenderStepped:Wait()
        end
        hum.CameraOffset = Vector3.zero
    end)
end

-- ===== سقوط اللاعبين (محلي) =====
local falling = {}

local function fallEffect(plr)
    if falling[plr] then return end
    local char = plr.Character
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    local root = char and char:FindFirstChild("HumanoidRootPart")
    if not (char and hum and root) then return end

    pcall(function() char.Archivable = true end)
    local clone = char:Clone()
    if not clone then return end
    falling[plr] = true

    for _, d in ipairs(clone:GetDescendants()) do
        if d:IsA("BaseScript") then d:Destroy() end
    end
    local chum = clone:FindFirstChildOfClass("Humanoid")
    local croot = clone:FindFirstChild("HumanoidRootPart")
    if not (chum and croot) then clone:Destroy() falling[plr] = nil return end

    chum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
    chum.PlatformStand = true
    for _, p in ipairs(clone:GetDescendants()) do
        if p:IsA("BasePart") then p.Anchored = false end
    end

    local hidden = {}
    for _, o in ipairs(char:GetDescendants()) do
        if o:IsA("BasePart") or o:IsA("Decal") or o:IsA("Texture") then
            hidden[o] = o.Transparency
            o.Transparency = 1
        end
    end
    local dist = hum.DisplayDistanceType
    hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None

    clone.Parent = workspace
    clone:PivotTo(char:GetPivot())
    croot.AssemblyLinearVelocity = Vector3.new(math.random(-6, 6), -8, math.random(-6, 6))
    croot.AssemblyAngularVelocity = Vector3.new(math.random(-6, 6), math.random(-3, 3), math.random(-6, 6))

    task.delay(FALL_TIME, function()
        clone:Destroy()
        for o, t in pairs(hidden) do
            if o and o.Parent then o.Transparency = t end
        end
        if hum and hum.Parent then hum.DisplayDistanceType = dist end
        falling[plr] = nil
    end)
end

local function playersOn(part)
    local list = {}
    local size, cf = part.Size, part.CFrame
    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= lp then
            local r = plr.Character and plr.Character:FindFirstChild("HumanoidRootPart")
            if r then
                local l = cf:PointToObjectSpace(r.Position)
                if math.abs(l.X) <= size.X / 2 + 1 and math.abs(l.Z) <= size.Z / 2 + 1
                    and l.Y >= -size.Y / 2 - 1 and l.Y <= size.Y / 2 + 5 then
                    table.insert(list, plr)
                end
            end
        end
    end
    return list
end

-- ===== تفتيت البلوك =====
local shattered = setmetatable({}, { __mode = "k" })
local hitCount = setmetatable({}, { __mode = "k" })
local crackFolders = setmetatable({}, { __mode = "k" })

local function clearCracks(p)
    local f = crackFolders[p]
    if f then f:Destroy() end
    crackFolders[p] = nil
    hitCount[p] = nil
end

local function shatter(p, hitPos)
    if shattered[p] then return end
    shattered[p] = true
    clearCracks(p)

    local victims = playersOn(p)
    local size, cf = p.Size, p.CFrame

    local total = {
        math.max(1, math.floor(size.X / PIECE_SIZE + 0.5)),
        math.max(1, math.floor(size.Y / PIECE_SIZE + 0.5)),
        math.max(1, math.floor(size.Z / PIECE_SIZE + 0.5)),
    }
    local cell = Vector3.new(size.X / total[1], size.Y / total[2], size.Z / total[3])

    -- البلوكات الكبيرة: القطع تطلع حول مكان الضربة فقط
    local keep = { total[1], total[2], total[3] }
    local guard = 0
    while keep[1] * keep[2] * keep[3] > MAX_PIECES and guard < 500 do
        guard = guard + 1
        local mi = 1
        if keep[2] > keep[mi] then mi = 2 end
        if keep[3] > keep[mi] then mi = 3 end
        keep[mi] = math.max(1, math.floor(keep[mi] * 0.9))
    end

    local lhit = hitPos and cf:PointToObjectSpace(hitPos) or Vector3.zero
    local axes = { "X", "Y", "Z" }
    local starts = {}
    for i, ax in ipairs(axes) do
        local s = size[ax]
        local idx = math.floor((lhit[ax] + s / 2) / (s / total[i]))
        starts[i] = math.clamp(idx - math.floor(keep[i] / 2), 0, total[i] - keep[i])
    end

    local folder = Instance.new("Folder")
    folder.Name = "XQ_Debris"
    folder.Parent = workspace
    Debris:AddItem(folder, PIECE_LIFETIME)

    for ix = 0, keep[1] - 1 do
        for iy = 0, keep[2] - 1 do
            for iz = 0, keep[3] - 1 do
                local off = Vector3.new(
                    -size.X / 2 + (starts[1] + ix + 0.5) * cell.X,
                    -size.Y / 2 + (starts[2] + iy + 0.5) * cell.Y,
                    -size.Z / 2 + (starts[3] + iz + 0.5) * cell.Z
                )
                local piece = Instance.new("Part")
                piece.Size = cell
                piece.Color = p.Color
                piece.Material = p.Material
                piece.Transparency = p.Transparency
                piece.Reflectance = p.Reflectance
                piece.TopSurface = Enum.SurfaceType.Smooth
                piece.BottomSurface = Enum.SurfaceType.Smooth
                piece.CFrame = cf * CFrame.new(off)
                piece.Parent = folder

                local dir = cf:VectorToWorldSpace(off)
                dir = dir.Magnitude > 0.01 and dir.Unit or Vector3.new(0, 1, 0)
                piece.AssemblyLinearVelocity = dir * math.random(8, 22) + Vector3.new(0, math.random(6, 16), 0)
                piece.AssemblyAngularVelocity = Vector3.new(math.random(-14, 14), math.random(-14, 14), math.random(-14, 14))
            end
        end
    end

    p.CanCollide = false
    p.CanQuery = false
    p.CanTouch = false
    p.Transparency = 1
    for _, d in ipairs(p:GetDescendants()) do
        if d:IsA("Decal") or d:IsA("Texture") then d.Transparency = 1 end
    end

    local center = hitPos or cf.Position
    playSound(center)
    dust(center, p.Color, 18)

    for _, plr in ipairs(victims) do
        task.spawn(fallEffect, plr)
    end
end

-- ===== التشققات (للبلوكات الكبيرة) =====
local function surfaceAt(target, hitPos)
    local cam = workspace.CurrentCamera
    local origin = cam.CFrame.Position
    local params = RaycastParams.new()
    params.FilterType = Enum.RaycastFilterType.Include
    params.FilterDescendantsInstances = { target }
    local dir = hitPos - origin
    if dir.Magnitude > 0.01 then
        local res = workspace:Raycast(origin, dir.Unit * (dir.Magnitude + 5), params)
        if res then return res.Position, res.Normal end
    end
    return hitPos, (origin - hitPos).Unit
end

local function crackSegment(folder, part, a, b, n, thickness)
    local len = (b - a).Magnitude
    if len < 0.05 then return end
    -- لازم يكون داخل حدود البلوك
    local h = part.Size / 2 + Vector3.new(0.1, 0.1, 0.1)
    for _, pt in ipairs({ a, b }) do
        local l = part.CFrame:PointToObjectSpace(pt)
        if math.abs(l.X) > h.X or math.abs(l.Y) > h.Y or math.abs(l.Z) > h.Z then return end
    end
    local mid = (a + b) / 2 + n * 0.03
    local c = Instance.new("Part")
    c.Size = Vector3.new(thickness, 0.06, len)
    c.Color = Color3.fromRGB(14, 14, 18)
    c.Material = Enum.Material.SmoothPlastic
    c.Transparency = 0.1
    c.CanCollide = false
    c.CanQuery = false
    c.CanTouch = false
    c.Massless = true
    c.TopSurface = Enum.SurfaceType.Smooth
    c.BottomSurface = Enum.SurfaceType.Smooth
    c.CFrame = CFrame.lookAt(mid, mid + (b - a), n)
    c.Parent = folder
    local w = Instance.new("Weld")
    w.Part0 = part
    w.Part1 = c
    w.C0 = part.CFrame:ToObjectSpace(c.CFrame)
    w.Parent = c
end

local function growCracks(part, center, n, level)
    local folder = crackFolders[part]
    if not folder then
        folder = Instance.new("Folder")
        folder.Name = "XQ_Cracks"
        folder.Parent = workspace
        crackFolders[part] = folder
    end

    local ref = math.abs(n.Y) < 0.9 and Vector3.yAxis or Vector3.xAxis
    local u = n:Cross(ref).Unit
    local v = n:Cross(u).Unit
    local s = part.Size
    local sc = math.clamp(math.max(s.X, s.Y, s.Z) / 14, 1, 2)

    local arms = level == 1 and 3 or 6
    local R = (level == 1 and 1.8 or 3.6) * sc
    local segs = level == 1 and 3 or 4
    local branchChance = level == 1 and 0.3 or 0.8
    local thick = level == 1 and 0.07 or 0.11

    for i = 1, arms do
        local ang = (i - 1) * (2 * math.pi / arms) + (math.random() - 0.5) * 0.8
        local p = center
        local segLen = R / segs
        for _ = 1, segs do
            ang = ang + (math.random() - 0.5) * 1.2
            local d = u * math.cos(ang) + v * math.sin(ang)
            local q = p + d * segLen * (0.8 + math.random() * 0.5)
            crackSegment(folder, part, p, q, n, thick)
            if math.random() < branchChance then
                local ba = ang + (math.random() < 0.5 and -1 or 1) * (0.5 + math.random() * 0.5)
                local bd = u * math.cos(ba) + v * math.sin(ba)
                local bq = p + bd * segLen * (0.5 + math.random() * 0.6)
                crackSegment(folder, part, p, bq, n, thick * 0.8)
                if level >= 2 and math.random() < 0.5 then
                    local ba2 = ba + (math.random() - 0.5) * 1.2
                    local bd2 = u * math.cos(ba2) + v * math.sin(ba2)
                    crackSegment(folder, part, bq, bq + bd2 * segLen * 0.5, n, thick * 0.6)
                end
            end
            p = q
        end
    end
end

local function chips(part, pos, n, count)
    local f = Instance.new("Folder")
    f.Name = "XQ_Chips"
    f.Parent = workspace
    Debris:AddItem(f, 2.5)
    for _ = 1, count do
        local sz = 0.18 + math.random() * 0.18
        local c = Instance.new("Part")
        c.Size = Vector3.new(sz, sz, sz)
        c.Color = part.Color
        c.Material = part.Material
        c.TopSurface = Enum.SurfaceType.Smooth
        c.BottomSurface = Enum.SurfaceType.Smooth
        c.CFrame = CFrame.new(pos + n * 0.2 + Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * 0.8)
        c.Parent = f
        c.AssemblyLinearVelocity = n * math.random(6, 14) + Vector3.new(math.random(-6, 6), math.random(2, 8), math.random(-6, 6))
        c.AssemblyAngularVelocity = Vector3.new(math.random(-12, 12), math.random(-12, 12), math.random(-12, 12))
    end
end

local function crackHit(part, hitPos, level)
    local pos, n = surfaceAt(part, hitPos)
    growCracks(part, pos, n, level)
    chips(part, pos, n, level == 1 and 6 or 12)
    dust(pos, part.Color, level == 1 and 6 or 12)
    playSound(pos, SOUND_VOLUME * 0.6, level == 1 and 1.3 or 1.1)
end

-- ===== انيميشن الضربة =====
local function outCubic(a) return 1 - (1 - a) ^ 3 end
local function inCubic(a) return a ^ 3 end

local function run(dur, easeFn, step)
    local t0 = os.clock()
    while true do
        local a = math.clamp((os.clock() - t0) / dur, 0, 1)
        step(easeFn(a))
        if a >= 1 then break end
        RunService.RenderStepped:Wait()
    end
end

local swinging = false

local function playSwing(tool, onImpact)
    local char = lp.Character
    local arm = char and char:FindFirstChild("RightUpperArm")
    local shoulder = arm and arm:FindFirstChild("RightShoulder")
    local c0 = shoulder and shoulder.C0
    local base = tool.Grip
    local g = shoulder and 1 or 2.2

    local function apply(armDeg, wristDeg)
        if shoulder and shoulder.Parent then
            shoulder.C0 = c0 * CFrame.Angles(math.rad(armDeg), 0, 0)
        end
        tool.Grip = base * CFrame.Angles(math.rad(wristDeg * g), 0, 0)
    end

    pcall(function()
        run(0.22, outCubic, function(e) apply(75 * e, -25 * e) end)
        task.wait(0.05)
        run(0.1, inCubic, function(e) apply(75 - 110 * e, -25 + 55 * e) end)
        task.spawn(onImpact)
        run(0.32, outCubic, function(e) apply(-35 * (1 - e), 30 * (1 - e)) end)
    end)

    if shoulder and shoulder.Parent then shoulder.C0 = c0 end
    tool.Grip = base
end

local function onSwing(tool)
    if swinging then return end
    swinging = true

    local target = mouse.Target
    local hitPos = mouse.Hit and mouse.Hit.Position

    playSwing(tool, function()
        if not (target and hitPos) then return end
        impactRing(hitPos)

        if target:IsA("BasePart") and target.CanQuery and not isCharacterPart(target) and not shattered[target] then
            local s = target.Size
            if math.max(s.X, s.Y, s.Z) >= BIG_SIZE then
                local n = (hitCount[target] or 0) + 1
                if n >= HITS_TO_BREAK then
                    shake(0.5)
                    shatter(target, hitPos)
                else
                    hitCount[target] = n
                    shake(0.25)
                    crackHit(target, hitPos, n)
                end
            else
                shake(0.5)
                shatter(target, hitPos)
            end
        end
    end)

    swinging = false
end

-- ===== شكل المطرقة =====
local function mkPart(parent, props)
    local p = Instance.new("Part")
    p.TopSurface = Enum.SurfaceType.Smooth
    p.BottomSurface = Enum.SurfaceType.Smooth
    p.CanCollide = false
    p.Massless = true
    for k, v in pairs(props) do p[k] = v end
    p.Parent = parent
    return p
end

local function weldTo(handle, part, cf)
    local w = Instance.new("Weld")
    w.Part0 = handle
    w.Part1 = part
    w.C0 = cf
    w.Parent = part
end

local GOLD = Color3.fromRGB(214, 172, 60)
local STEEL = Color3.fromRGB(58, 60, 70)
local RED = Color3.fromRGB(255, 45, 55)
local ALONG_Z = CFrame.Angles(0, math.rad(90), 0)

local function buildHammer()
    local tool = Instance.new("Tool")
    tool.Name = "Admin Hammer"
    tool.CanBeDropped = false
    tool.RequiresHandle = true
    tool.ToolTip = "اضغط في اي مكان للضرب"
    tool.GripForward = Vector3.new(-1, 0, 0)
    tool.GripRight = Vector3.new(0, 1, 0)
    tool.GripUp = Vector3.new(0, 0, 1)
    tool.GripPos = Vector3.new(0, 0, -1.0)

    local handle = mkPart(tool, { Name = "Handle", Size = Vector3.new(0.45, 0.45, 3.4), Transparency = 1 })

    weldTo(handle, mkPart(tool, {
        Shape = Enum.PartType.Cylinder, Size = Vector3.new(3.3, 0.36, 0.36),
        Color = Color3.fromRGB(98, 62, 34), Material = Enum.Material.Wood,
    }), ALONG_Z)

    for i = 0, 3 do
        weldTo(handle, mkPart(tool, {
            Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.18, 0.46, 0.46),
            Color = Color3.fromRGB(28, 24, 26), Material = Enum.Material.SmoothPlastic,
        }), CFrame.new(0, 0, -1.2 + i * 0.25) * ALONG_Z)
    end

    weldTo(handle, mkPart(tool, {
        Shape = Enum.PartType.Ball, Size = Vector3.new(0.7, 0.7, 0.7),
        Color = GOLD, Material = Enum.Material.Metal,
    }), CFrame.new(0, 0, -1.72))

    weldTo(handle, mkPart(tool, {
        Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.35, 0.62, 0.62),
        Color = GOLD, Material = Enum.Material.Metal,
    }), CFrame.new(0, 0, 1.15) * ALONG_Z)

    local headZ = 1.75
    weldTo(handle, mkPart(tool, {
        Size = Vector3.new(2.3, 1.05, 1.05), Color = STEEL, Material = Enum.Material.Metal,
    }), CFrame.new(0, 0, headZ))

    for _, s in ipairs({ -1, 1 }) do
        weldTo(handle, mkPart(tool, {
            Size = Vector3.new(0.55, 1.3, 1.3), Color = GOLD, Material = Enum.Material.Metal,
        }), CFrame.new(s * 1.425, 0, headZ))
        weldTo(handle, mkPart(tool, {
            Size = Vector3.new(0.1, 1.1, 1.1), Color = RED, Material = Enum.Material.Neon,
        }), CFrame.new(s * 0.7, 0, headZ))
    end

    local gem = mkPart(tool, {
        Shape = Enum.PartType.Ball, Size = Vector3.new(0.35, 0.35, 0.35),
        Color = RED, Material = Enum.Material.Neon,
    })
    weldTo(handle, gem, CFrame.new(0, 0.55, headZ))
    local light = Instance.new("PointLight")
    light.Color = Color3.fromRGB(255, 60, 60)
    light.Range = 8
    light.Brightness = 1.2
    light.Parent = gem

    return tool
end

local function loadModelHammer(id)
    local ok, objs = pcall(function() return game:GetObjects("rbxassetid://" .. tostring(id)) end)
    if not ok or not objs then return nil end
    for _, o in ipairs(objs) do
        if o:IsA("Tool") then return o end
        local t = o:FindFirstChildWhichIsA("Tool", true)
        if t then return t end
    end
end

-- ===== تشغيل =====
local old = lp:FindFirstChild("Backpack") and lp.Backpack:FindFirstChild("Admin Hammer")
if old then old:Destroy() end

local tool = HAMMER_MODEL_ID and loadModelHammer(HAMMER_MODEL_ID) or buildHammer()
tool.Name = "Admin Hammer"
tool.Activated:Connect(function() onSwing(tool) end)
tool.Parent = lp:WaitForChild("Backpack")
