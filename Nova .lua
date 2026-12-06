--[[
    Nova Hub | Fling Things and People | Delta + Linoria
    لغة: عربي / English
]]

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local Lighting = game:GetService("Lighting")
local StarterGui = game:GetService("StarterGui")
local lp = Players.LocalPlayer
local cam = workspace.CurrentCamera
local mouse = lp:GetMouse()

local genv = (getgenv and getgenv()) or _G
if genv.NovaHubUnload then pcall(genv.NovaHubUnload) end

local Library -- يتحمل لاحقا
local conns, cleanups = {}, {}
local function connect(sig, fn) local c = sig:Connect(fn) table.insert(conns, c) return c end
local function onCleanup(fn) table.insert(cleanups, fn) end

-- ================= ادوات =================
local function guiParent()
    if gethui then
        local ok, h = pcall(gethui)
        if ok and h then return h end
    end
    local ok = pcall(function() return game:GetService("CoreGui").Name end)
    if ok then return game:GetService("CoreGui") end
    return lp:WaitForChild("PlayerGui")
end
local parentGui = guiParent()
for _, n in ipairs({ "NovaLang", "NovaLoad", "NovaToggle", "NovaFov" }) do
    local o = parentGui:FindFirstChild(n)
    if o then o:Destroy() end
end

local function new(cls, props, parent)
    local o = Instance.new(cls)
    for k, v in pairs(props or {}) do o[k] = v end
    if parent then o.Parent = parent end
    return o
end
local function tw(o, t, props, style, dir)
    local tween = TweenService:Create(o, TweenInfo.new(t, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out), props)
    tween:Play()
    return tween
end
local function corner(o, r) return new("UICorner", { CornerRadius = UDim.new(0, r or 8) }, o) end
local function getRoot() local c = lp.Character return c and c:FindFirstChild("HumanoidRootPart") end
local function getHead() local c = lp.Character return c and c:FindFirstChild("Head") end
local function notify(text) pcall(function() Library:Notify(text, 4) end) end

-- ================= الترجمة =================
local LANG = "ar"
local T = { ar = {}, en = {} }
local function tr(k, ar, en) T.ar[k] = ar T.en[k] = en end
local function L(k) return (T[LANG] and T[LANG][k]) or T.en[k] or k end

tr("loading", "جاري التحميل", "Loading")
tr("loaded", "تم تحميل Nova Hub", "Nova Hub loaded")
tr("no_parts", "ما لقيت اشياء حرة مناسبة قريبة", "No suitable free parts nearby")
tr("tab_home", "البداية", "Home")
tr("tab_ctrl", "التحكم بالاشياء", "Object Control")
tr("tab_pro", "مميزات Pro", "Pro Features")
tr("tab_avatar", "تأثيرات السكن", "Avatar Effects")
tr("tab_settings", "الاعدادات", "Settings")
tr("gb_profile", "ملفك الشخصي", "Your Profile")
tr("gb_welcome", "ترحيب", "Welcome")
tr("p_display", "الاسم الظاهر: ", "Display name: ")
tr("p_user", "اسم المستخدم: ", "Username: ")
tr("p_id", "الايدي: ", "User ID: ")
tr("p_age", "عمر الحساب (يوم): ", "Account age (days): ")
tr("welcome_text", "اهلا بك في Nova hub، استمتع بالمميزات لكن لا نخبي هذا الشيء:", "Welcome to Nova hub, enjoy the features, but we won't hide this:")
tr("warn", "استخدامك قد يؤدي الى باند! ⚠️", "Your use may get you BANNED! ⚠️")
-- التحكم
tr("gb_select", "تحديد الاشياء", "Select objects")
tr("gb_color", "اللون والخامة", "Color & material")
tr("gb_fx", "التأثيرات", "Effects")
tr("gb_bulk", "تطبيق جماعي", "Bulk apply")
tr("sel_mode", "وضع التحديد (اضغط على اي شيء)", "Select mode (tap any object)")
tr("sel_none", "المحدد: لا شيء", "Selected: none")
tr("sel_name", "المحدد: ", "Selected: ")
tr("auto_apply", "تطبيق تلقائي عند التحديد", "Auto apply on select")
tr("color", "اللون", "Color")
tr("fx_color", "لون التأثير", "Effect color")
tr("material", "الخامة", "Material")
tr("transparency", "الشفافية", "Transparency")
tr("fx_type", "نوع التأثير", "Effect type")
tr("btn_apply_color", "تطبيق اللون والخامة", "Apply color & material")
tr("btn_apply_fx", "تطبيق التأثير", "Apply effect")
tr("btn_remove_fx", "ازالة التأثير", "Remove effect")
tr("btn_reset", "اعادة الشيء لاصله", "Reset object")
tr("radius", "نصف القطر", "Radius")
tr("btn_apply_near", "تطبيق على القريب", "Apply to nearby")
tr("btn_apply_all", "تطبيق على كل الماب", "Apply to whole map")
tr("btn_reset_all", "اعادة كل شيء", "Reset everything")
tr("fx_glow", "توهج", "Glow")
tr("fx_red", "توهج احمر", "Red glow")
tr("fx_pulse", "توهج نابض", "Pulse glow")
tr("fx_outline", "اطار نيون", "Neon outline")
tr("fx_fire", "نار", "Fire")
tr("fx_smoke", "دخان", "Smoke")
tr("fx_sparkles", "بريق", "Sparkles")
tr("fx_embers", "جمرات متطايرة", "Embers aura")
tr("fx_rainbow", "قوس قزح", "Rainbow")
-- Pro
tr("gb_pro", "مميزات Pro", "Pro features")
tr("gb_pro2", "الامساك والاشباح", "Grab & ghosts")
tr("parkour", "بناء عشوائي (باركور)", "Random build (parkour)")
tr("quality", "جودة احترافية (واقعية)", "Pro quality (realistic)")
tr("aimbot", "ايمبوت + ESP قوس قزح", "Aimbot + rainbow ESP")
tr("aim_smooth", "نعومة التصويب", "Aim smoothness")
tr("aim_fov", "مجال التصويب", "Aim FOV")
tr("aim_part", "الجزء المستهدف", "Target part")
tr("part_head", "الراس", "Head")
tr("part_body", "الجسم", "Body")
tr("grab", "امساك الاشياء القريبة", "Grab nearby things")
tr("grab_mode", "الوضع", "Mode")
tr("mode_orbit", "تدور حولي", "Orbit me")
tr("mode_spin", "تدور مكانها", "Spin in place")
tr("grab_speed", "سرعة الدوران", "Spin speed")
tr("grab_range", "المدى", "Range")
tr("grab_count", "اقصى عدد", "Max parts")
tr("ghosts", "جودة الاشباح", "Ghost quality")
tr("ghost_count", "عدد الاشباح", "Ghost count")
-- السكن
tr("gb_avatar", "تأثيرات سكنك", "Your avatar effects")
tr("gb_avatar2", "اعدادات البلوكات", "Block settings")
tr("fx_orbit", "تأثير البلوكات (تدور حولي)", "Block effect (orbit me)")
tr("fx_firehat", "قبعة النار السوداء", "Black fire hat")
tr("fx_blockhat", "قبعة البلوكات", "Block hat")
tr("orbit_count", "عدد البلوكات", "Block count")
tr("orbit_radius", "نصف القطر", "Radius")
tr("orbit_speed", "السرعة", "Speed")
-- الاعدادات
tr("gb_menu", "القائمة", "Menu")
tr("unload", "اغلاق السكربت", "Unload script")
tr("menu_key", "مفتاح القائمة", "Menu key")

-- ================= اختيار اللغة =================
local function chooseLanguage()
    local result
    local gui = new("ScreenGui", { Name = "NovaLang", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 2000 }, parentGui)
    local bg = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0 }, gui)
    new("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.fromRGB(70, 26, 130), Color3.fromRGB(14, 5, 34)) }, bg)
    local card = new("Frame", {
        AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
        Size = UDim2.fromOffset(330, 250), BackgroundColor3 = Color3.fromRGB(26, 12, 48), BorderSizePixel = 0,
    }, bg)
    corner(card, 18)
    new("UIStroke", { Color = Color3.fromRGB(150, 90, 255), Thickness = 2 }, card)
    local sc = new("UIScale", { Scale = 0 }, card)
    new("TextLabel", {
        BackgroundTransparency = 1, Size = UDim2.new(1, -20, 0, 70), Position = UDim2.fromOffset(10, 14),
        Text = "اختر اللغة\nChoose your language", TextColor3 = Color3.new(1, 1, 1),
        Font = Enum.Font.GothamBold, TextSize = 20,
    }, card)
    local function langBtn(text, y, code)
        local b = new("TextButton", {
            Size = UDim2.new(1, -50, 0, 56), Position = UDim2.fromOffset(25, y),
            BackgroundColor3 = Color3.fromRGB(88, 44, 160), Text = text, TextColor3 = Color3.new(1, 1, 1),
            Font = Enum.Font.GothamBold, TextSize = 20, AutoButtonColor = false,
        }, card)
        corner(b, 12)
        b.MouseEnter:Connect(function() tw(b, 0.15, { BackgroundColor3 = Color3.fromRGB(125, 70, 220) }) end)
        b.MouseLeave:Connect(function() tw(b, 0.15, { BackgroundColor3 = Color3.fromRGB(88, 44, 160) }) end)
        b.MouseButton1Click:Connect(function() result = code end)
    end
    langBtn("🇸🇦  العربية", 100, "ar")
    langBtn("🇺🇲  English", 168, "en")
    tw(sc, 0.5, { Scale = 1 }, Enum.EasingStyle.Back)
    repeat task.wait() until result
    tw(sc, 0.3, { Scale = 0 }, Enum.EasingStyle.Back, Enum.EasingDirection.In)
    task.wait(0.15)
    tw(bg, 0.35, { BackgroundTransparency = 1 })
    task.wait(0.4)
    gui:Destroy()
    return result
end

-- ================= شاشة التحميل: غربان تكوّن اسم السكربت =================
local FONT5 = {
    N = { "10001", "11001", "10101", "10101", "10011", "10001", "10001" },
    O = { "01110", "10001", "10001", "10001", "10001", "10001", "01110" },
    V = { "10001", "10001", "10001", "10001", "01010", "01010", "00100" },
    A = { "00100", "01010", "10001", "10001", "11111", "10001", "10001" },
}

local function newCrow(parent, s)
    local c = new("Frame", {
        AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(s * 1.4, s * 0.8),
        BackgroundTransparency = 1, Position = UDim2.fromOffset(-100, -100),
    }, parent)
    local function wing(ax)
        local w = new("Frame", {
            Size = UDim2.fromOffset(s * 0.75, s * 0.2), AnchorPoint = Vector2.new(ax, 0.5),
            Position = UDim2.fromScale(0.5, 0.5), BackgroundColor3 = Color3.fromRGB(8, 4, 16), BorderSizePixel = 0,
        }, c)
        corner(w, 99)
        return w
    end
    local l, r = wing(1), wing(0)
    local body = new("Frame", {
        Size = UDim2.fromOffset(s * 0.4, s * 0.55), AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromScale(0.5, 0.5), BackgroundColor3 = Color3.fromRGB(16, 8, 26), BorderSizePixel = 0,
    }, c)
    corner(body, 99)
    local eye = new("Frame", {
        Size = UDim2.fromOffset(math.max(2, s * 0.1), math.max(2, s * 0.1)), AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromScale(0.5, 0.32), BackgroundColor3 = Color3.fromRGB(255, 40, 60), BorderSizePixel = 0,
    }, body)
    corner(eye, 99)
    return { frame = c, l = l, r = r }
end

local function playLoading()
    local vp = cam.ViewportSize
    local gui = new("ScreenGui", { Name = "NovaLoad", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 1900 }, parentGui)
    local bg = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, BackgroundTransparency = 1 }, gui)
    new("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.fromRGB(92, 36, 168), Color3.fromRGB(16, 6, 38)) }, bg)
    tw(bg, 0.5, { BackgroundTransparency = 0 })
    local moon = new("Frame", {
        AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.84, 0.18), Size = UDim2.fromOffset(110, 110),
        BackgroundColor3 = Color3.fromRGB(215, 190, 255), BackgroundTransparency = 0.55, BorderSizePixel = 0,
    }, bg)
    corner(moon, 999)
    local layer = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 }, bg)

    local cols, rows = 23, 7
    local cell = math.max(10, math.floor(math.min(vp.X * 0.82 / cols, vp.Y * 0.38 / rows)))
    local x0 = vp.X / 2 - cols * cell / 2 + cell / 2
    local y0 = vp.Y * 0.42 - rows * cell / 2 + cell / 2

    local targets = {}
    for li, ch in ipairs({ "N", "O", "V", "A" }) do
        for r = 1, 7 do
            for c = 1, 5 do
                if FONT5[ch][r]:sub(c, c) == "1" then
                    table.insert(targets, Vector2.new(x0 + ((li - 1) * 6 + (c - 1)) * cell, y0 + (r - 1) * cell))
                end
            end
        end
    end

    local crows = {}
    for _, tgt in ipairs(targets) do
        local a = math.random() * math.pi * 2
        local sp = Vector2.new(vp.X / 2 + math.cos(a) * vp.X * 0.75, vp.Y / 2 + math.sin(a) * vp.Y * 0.75)
        table.insert(crows, {
            ui = newCrow(layer, cell * 0.95), start = sp, target = tgt,
            delay = math.random() * 1.4, dur = 1.8 + math.random() * 0.7,
            phase = math.random() * 6.28, amp = (math.random() - 0.5) * vp.Y * 0.6,
        })
    end

    local titleY = y0 + (rows - 0.5) * cell + 14
    local title = new("TextLabel", {
        BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromOffset(vp.X / 2, titleY),
        Size = UDim2.fromOffset(vp.X, 40), Text = "NOVA HUB", TextColor3 = Color3.new(1, 1, 1),
        Font = Enum.Font.GothamBlack, TextSize = math.clamp(cell * 1.5, 18, 34), TextTransparency = 1,
    }, bg)
    local sub = new("TextLabel", {
        BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromOffset(vp.X / 2, titleY + 42),
        Size = UDim2.fromOffset(vp.X, 24), Text = "", TextColor3 = Color3.fromRGB(205, 180, 255),
        Font = Enum.Font.GothamMedium, TextSize = 16, TextTransparency = 1,
    }, bg)

    local t0 = os.clock()
    local scatter, sT0 = false, 0
    local conn
    conn = RunService.RenderStepped:Connect(function()
        local now = os.clock() - t0
        sub.Text = L("loading") .. string.rep(".", math.floor(now * 3) % 4)
        for _, cr in ipairs(crows) do
            local pos, flap
            if not scatter then
                local p = math.clamp((now - cr.delay) / cr.dur, 0, 1)
                local e = 1 - (1 - p) ^ 3
                local dv = cr.target - cr.start
                local perp = Vector2.new(-dv.Y, dv.X)
                perp = perp.Magnitude > 0 and perp.Unit or Vector2.new(0, 1)
                pos = cr.start:Lerp(cr.target, e) + perp * math.sin(p * math.pi) * cr.amp * (1 - p * 0.5)
                if p >= 1 then
                    pos = pos + Vector2.new(0, math.sin(now * 2 + cr.phase) * 1.2)
                    flap = math.sin(now * 2.5 + cr.phase) * 5
                else
                    flap = math.sin(now * 22 + cr.phase) * 40
                end
            else
                local q = math.clamp((os.clock() - sT0) / 1.0, 0, 1)
                pos = cr.target + cr.fly * (q * q)
                flap = math.sin(now * 24 + cr.phase) * 42
            end
            cr.ui.frame.Position = UDim2.fromOffset(pos.X, pos.Y)
            cr.ui.l.Rotation = flap
            cr.ui.r.Rotation = -flap
        end
    end)

    task.wait(3.8)
    tw(title, 0.6, { TextTransparency = 0 })
    tw(sub, 0.6, { TextTransparency = 0 })
    task.wait(1.6)
    local center = Vector2.new(vp.X / 2, vp.Y / 2)
    for _, cr in ipairs(crows) do
        local d = cr.target - center
        d = d.Magnitude > 1 and d.Unit or Vector2.new(0, -1)
        cr.fly = (d + Vector2.new((math.random() - 0.5) * 0.8, -0.6)).Unit * vp.Magnitude
    end
    scatter, sT0 = true, os.clock()
    tw(title, 0.4, { TextTransparency = 1 })
    tw(sub, 0.4, { TextTransparency = 1 })
    task.wait(1.1)
    tw(bg, 0.5, { BackgroundTransparency = 1 })
    tw(moon, 0.5, { BackgroundTransparency = 1 })
    task.wait(0.6)
    conn:Disconnect()
    gui:Destroy()
end

-- ================= نظام الامساك (Holder) =================
local Holder = { held = {} }
local Updaters = {}

local function boostSim()
    pcall(function() sethiddenproperty(lp, "SimulationRadius", 1e9) end)
    pcall(function() sethiddenproperty(lp, "MaxSimulationRadius", 1e9) end)
    pcall(function() lp.MaximumSimulationRadius = 1e9 end)
end

local function isCharPart(p)
    local m = p:FindFirstAncestorOfClass("Model")
    while m do
        if m:FindFirstChildOfClass("Humanoid") then return true end
        m = m:FindFirstAncestorOfClass("Model")
    end
    return false
end

local function findParts(origin, range, count, minDim, maxDim, opts)
    opts = opts or {}
    local params = OverlapParams.new()
    params.MaxParts = 800
    local res = {}
    for _, p in ipairs(workspace:GetPartBoundsInRadius(origin, range, params)) do
        if p:IsA("BasePart") and not p:IsA("Terrain") and not Holder.held[p]
            and (opts.anchored or not p.Anchored)
            and (not opts.collide or p.CanCollide)
            and p.Name ~= "NovaGhostPart" and not isCharPart(p) then
            local s = p.Size
            local md = math.max(s.X, s.Y, s.Z)
            local mn = math.min(s.X, s.Y, s.Z)
            if md <= maxDim and md >= minDim and (not opts.minThick or mn >= opts.minThick) then
                table.insert(res, p)
            end
        end
    end
    table.sort(res, function(a, b) return (a.Position - origin).Magnitude < (b.Position - origin).Magnitude end)
    while #res > count do table.remove(res) end
    return res
end

function Holder.add(part, owner, collide)
    if Holder.held[part] then return end
    local rec = { owner = owner, anchored = part.Anchored, cf = part.CFrame, cc = part.CanCollide, target = part.CFrame }
    if not part.Anchored then
        local att = new("Attachment", { Name = "NovaAtt" }, part)
        rec.att = att
        rec.ap = new("AlignPosition", {
            Mode = Enum.PositionAlignmentMode.OneAttachment, Attachment0 = att, MaxForce = math.huge,
            MaxVelocity = math.huge, Responsiveness = 50, RigidityEnabled = false, Position = part.Position,
        }, part)
        rec.ao = new("AlignOrientation", {
            Mode = Enum.OrientationAlignmentMode.OneAttachment, Attachment0 = att, MaxTorque = math.huge,
            Responsiveness = 50, CFrame = part.CFrame,
        }, part)
    end
    if collide == false then part.CanCollide = false end
    Holder.held[part] = rec
end

function Holder.setTarget(part, cf)
    local r = Holder.held[part]
    if r then r.target = cf end
end

function Holder.release(owner)
    for part, r in pairs(Holder.held) do
        if r.owner == owner then
            if r.ap then r.ap:Destroy() end
            if r.ao then r.ao:Destroy() end
            if r.att then r.att:Destroy() end
            if part.Parent then
                part.CanCollide = r.cc
                if r.anchored then part.CFrame = r.cf end
            end
            Holder.held[part] = nil
        end
    end
end

onCleanup(function()
    for _, o in ipairs({ "park", "grab", "orb", "hat" }) do Holder.release(o) end
end)

-- ================= الاضاءة (جودة + اشباح) =================
local Q = { on = false }
local Ghosts = { on = false, list = {}, count = 5, cd = 0 }
local LightOrig = {}
for _, k in ipairs({ "Brightness", "ClockTime", "Ambient", "OutdoorAmbient", "ExposureCompensation", "FogEnd", "FogStart", "FogColor",
    "GlobalShadows", "EnvironmentDiffuseScale", "EnvironmentSpecularScale", "ShadowSoftness", "ColorShift_Top", "ColorShift_Bottom" }) do
    pcall(function() LightOrig[k] = Lighting[k] end)
end
pcall(function() LightOrig.Technology = gethiddenproperty(Lighting, "Technology") end)
local lightFx = {}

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
        if k == "Technology" then
            pcall(function() sethiddenproperty(Lighting, "Technology", v) end)
        else
            setL(k, v)
        end
    end
    for _, o in ipairs(lightFx) do o:Destroy() end
    lightFx = {}

    if Q.on then
        pcall(function() sethiddenproperty(Lighting, "Technology", Enum.Technology.Future) end)
        setL("Brightness", 2.2)
        setL("EnvironmentDiffuseScale", 1)
        setL("EnvironmentSpecularScale", 1)
        setL("GlobalShadows", true)
        setL("ShadowSoftness", 0.15)
        setL("ExposureCompensation", 0.15)
        addFx("BloomEffect", { Intensity = 0.4, Size = 24, Threshold = 1 })
        addFx("SunRaysEffect", { Intensity = 0.15, Spread = 0.8 })
        addFx("ColorCorrectionEffect", { Contrast = 0.12, Saturation = 0.2, TintColor = Color3.fromRGB(255, 248, 240) })
        addFx("DepthOfFieldEffect", { FarIntensity = 0.12, FocusDistance = 70, InFocusRadius = 45, NearIntensity = 0 })
        addFx("Atmosphere", { Density = 0.3, Offset = 0.25, Color = Color3.fromRGB(199, 175, 160), Decay = Color3.fromRGB(104, 112, 124), Glare = 0.3, Haze = 1.2 })
        pcall(function() settings().Rendering.QualityLevel = Enum.QualityLevel.Level21 end)
    end
    if Ghosts.on then
        setL("Brightness", 0)
        setL("ClockTime", 0)
        setL("Ambient", Color3.fromRGB(6, 6, 16))
        setL("OutdoorAmbient", Color3.fromRGB(6, 6, 16))
        setL("FogColor", Color3.fromRGB(4, 3, 12))
        setL("FogStart", 10)
        setL("FogEnd", 170)
        setL("ExposureCompensation", -0.5)
        addFx("ColorCorrectionEffect", { TintColor = Color3.fromRGB(170, 175, 255), Saturation = -0.35, Contrast = 0.1, Brightness = -0.03 })
    end
end
onCleanup(function() Q.on = false Ghosts.on = false applyLighting() end)

-- ================= الاشباح =================
local function groundY(x, y, z)
    local params = RaycastParams.new()
    params.FilterType = Enum.RaycastFilterType.Exclude
    params.FilterDescendantsInstances = { lp.Character }
    local r = workspace:Raycast(Vector3.new(x, y + 60, z), Vector3.new(0, -220, 0), params)
    return r and r.Position.Y or y
end

local function makeGhost(pos)
    local m = new("Model", { Name = "NovaGhost" })
    local parts = {}
    local function gp(shape, size, off, color, mat, base)
        local p = new("Part", {
            Name = "NovaGhostPart", Shape = shape, Size = size, Color = color, Material = mat, Anchored = true,
            CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false, Transparency = 1,
        }, m)
        table.insert(parts, { part = p, off = off, base = base })
        return p
    end
    local white, black = Color3.fromRGB(235, 240, 255), Color3.fromRGB(5, 5, 10)
    local body = gp(Enum.PartType.Ball, Vector3.new(4, 5.2, 4), Vector3.new(0, 0, 0), white, Enum.Material.Neon, 0.35)
    gp(Enum.PartType.Ball, Vector3.new(3.2, 3, 3.2), Vector3.new(0, -2.5, 0.2), white, Enum.Material.Neon, 0.55)
    gp(Enum.PartType.Ball, Vector3.new(2, 2, 2), Vector3.new(0, -4, 0.6), white, Enum.Material.Neon, 0.75)
    gp(Enum.PartType.Ball, Vector3.new(0.7, 0.95, 0.5), Vector3.new(-0.85, 0.7, -1.8), black, Enum.Material.SmoothPlastic, 0)
    gp(Enum.PartType.Ball, Vector3.new(0.7, 0.95, 0.5), Vector3.new(0.85, 0.7, -1.8), black, Enum.Material.SmoothPlastic, 0)
    gp(Enum.PartType.Ball, Vector3.new(0.9, 1.3, 0.5), Vector3.new(0, -0.7, -1.85), black, Enum.Material.SmoothPlastic, 0)
    local light = new("PointLight", { Color = Color3.fromRGB(170, 200, 255), Range = 18, Brightness = 0 }, body)
    m.Parent = workspace
    return {
        model = m, parts = parts, light = light, pos = pos, born = os.clock(), life = 4 + math.random() * 3,
        vel = Vector3.new(math.random(-10, 10) / 10, 0, math.random(-10, 10) / 10), seed = math.random() * 6,
    }
end

local function clearGhosts()
    for _, g in ipairs(Ghosts.list) do g.model:Destroy() end
    Ghosts.list = {}
end
onCleanup(clearGhosts)

Updaters.ghosts = function(dt, t)
    if not Ghosts.on then
        if #Ghosts.list > 0 then clearGhosts() end
        return
    end
    local root = getRoot()
    if not root then return end
    if #Ghosts.list < Ghosts.count and t > Ghosts.cd then
        Ghosts.cd = t + 0.6
        local a, d = math.random() * math.pi * 2, 30 + math.random() * 80
        local x, z = root.Position.X + math.cos(a) * d, root.Position.Z + math.sin(a) * d
        local y = groundY(x, root.Position.Y, z) + 4 + math.random() * 3
        table.insert(Ghosts.list, makeGhost(Vector3.new(x, y, z)))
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
            local bob = math.sin(t * 1.3 + g.seed) * 0.6
            local p = g.pos + Vector3.new(0, bob, 0)
            local base = CFrame.lookAt(p, Vector3.new(root.Position.X, p.Y, root.Position.Z))
            for _, e in ipairs(g.parts) do
                e.part.CFrame = base * CFrame.new(e.off)
                e.part.Transparency = 1 - (1 - e.base) * alpha
            end
            g.light.Brightness = 1.6 * alpha
        end
    end
end

-- ================= الايمبوت + ESP =================
local Aim = { on = false, smooth = 30, fov = 250, part = 1 }
local esp = {}
local fovGui = new("ScreenGui", { Name = "NovaFov", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 800, Enabled = false }, parentGui)
local fovCircle = new("Frame", {
    AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
    Size = UDim2.fromOffset(500, 500), BackgroundTransparency = 1,
}, fovGui)
corner(fovCircle, 999)
local fovStroke = new("UIStroke", { Thickness = 1.5, Color = Color3.new(1, 1, 1) }, fovCircle)

local function removeEsp(plr)
    local r = esp[plr]
    if r then
        r.hl:Destroy()
        r.gui:Destroy()
        esp[plr] = nil
    end
end
local function clearEsp() for plr in pairs(esp) do removeEsp(plr) end end
onCleanup(function() clearEsp() fovGui:Destroy() pcall(function() RunService:UnbindFromRenderStep("NovaAim") end) end)

local function makeEsp(plr, ch)
    local head = ch:FindFirstChild("Head") or ch:FindFirstChild("HumanoidRootPart")
    local hl = new("Highlight", {
        Adornee = ch, FillTransparency = 0.6, OutlineTransparency = 0, DepthMode = Enum.HighlightDepthMode.AlwaysOnTop,
    }, ch)
    local g = new("BillboardGui", {
        Adornee = head, Size = UDim2.fromOffset(160, 24), StudsOffset = Vector3.new(0, 2.6, 0), AlwaysOnTop = true,
    }, parentGui)
    local txt = new("TextLabel", {
        BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Font = Enum.Font.GothamBold, TextSize = 14,
        TextStrokeTransparency = 0.3, Text = plr.DisplayName,
    }, g)
    esp[plr] = { char = ch, hl = hl, gui = g, text = txt }
end

local function aimStep()
    if not Aim.on then return end
    local t = os.clock()
    local idx = 0
    local best, bestD = nil, math.huge
    local vp = cam.ViewportSize
    local center = Vector2.new(vp.X / 2, vp.Y / 2)
    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= lp then
            idx = idx + 1
            local ch = plr.Character
            local hum = ch and ch:FindFirstChildOfClass("Humanoid")
            local root = ch and ch:FindFirstChild("HumanoidRootPart")
            if ch and hum and hum.Health > 0 and root then
                local rec = esp[plr]
                if rec and rec.char ~= ch then removeEsp(plr) rec = nil end
                if not rec then makeEsp(plr, ch) rec = esp[plr] end
                local col = Color3.fromHSV((t * 0.3 + idx * 0.11) % 1, 1, 1)
                rec.hl.FillColor, rec.hl.OutlineColor = col, col
                rec.text.TextColor3 = col
                rec.text.Text = plr.DisplayName .. " [" .. math.floor((root.Position - cam.CFrame.Position).Magnitude) .. "m]"
                local ap = (Aim.part == 1 and ch:FindFirstChild("Head")) or root
                local sp, onScreen = cam:WorldToViewportPoint(ap.Position)
                if onScreen then
                    local d = (Vector2.new(sp.X, sp.Y) - center).Magnitude
                    if d < Aim.fov and d < bestD then best, bestD = ap, d end
                end
            else
                removeEsp(plr)
            end
        end
    end
    fovStroke.Color = Color3.fromHSV((t * 0.3) % 1, 1, 1)
    if best then
        local goal = CFrame.lookAt(cam.CFrame.Position, best.Position)
        cam.CFrame = cam.CFrame:Lerp(goal, math.clamp(1 - Aim.smooth / 101, 0.03, 1))
    end
end

local function setAim(on)
    Aim.on = on
    fovGui.Enabled = on
    pcall(function() RunService:UnbindFromRenderStep("NovaAim") end)
    if on then
        RunService:BindToRenderStep("NovaAim", Enum.RenderPriority.Camera.Value + 1, aimStep)
    else
        clearEsp()
    end
end
connect(Players.PlayerRemoving, removeEsp)

-- ================= الباركور =================
local Park = { on = false, parts = {}, nodes = {}, dir = Vector3.new(0, 0, -1) }

local function nextNode(prev, dir, first)
    if first then return prev + dir * 5, dir end
    local nd = CFrame.Angles(0, math.rad(math.random(-40, 40)), 0):VectorToWorldSpace(dir)
    return prev + nd * (math.random(80, 105) / 10) + Vector3.new(0, math.random(-15, 35) / 10, 0), nd
end

local function parkStop()
    Holder.release("park")
    Park.parts, Park.nodes = {}, {}
end

local function parkStart()
    boostSim()
    local root = getRoot()
    if not root then return false end
    local list = findParts(root.Position, 350, 14, 3, 40, { anchored = true, collide = true, minThick = 0.4 })
    if #list < 5 then notify(L("no_parts")) return false end
    local look = cam.CFrame.LookVector
    local d = Vector3.new(look.X, 0, look.Z)
    Park.dir = d.Magnitude > 0.1 and d.Unit or Vector3.new(0, 0, -1)
    local pos = root.Position - Vector3.new(0, 3.6, 0)
    for i, p in ipairs(list) do
        Holder.add(p, "park", true)
        pos, Park.dir = nextNode(pos, Park.dir, i == 1)
        table.insert(Park.parts, p)
        table.insert(Park.nodes, pos)
    end
    return true
end

Updaters.park = function()
    if not Park.on then return end
    local root = getRoot()
    if not root then return end
    for i, p in ipairs(Park.parts) do Holder.setTarget(p, CFrame.new(Park.nodes[i])) end
    local first = Park.nodes[1]
    if first and (root.Position - first).Magnitude > 38 then
        local part = table.remove(Park.parts, 1)
        table.remove(Park.nodes, 1)
        local np, nd = nextNode(Park.nodes[#Park.nodes], Park.dir)
        if np.Y > root.Y + 45 then np = Vector3.new(np.X, root.Y + 20, np.Z) end
        Park.dir = nd
        table.insert(Park.parts, part)
        table.insert(Park.nodes, np)
    end
end

-- ================= امساك الاشياء القريبة =================
local Grab = { on = false, mode = 1, speed = 6, range = 40, count = 20, parts = {}, angle = 0, base = {} }

local function grabStop()
    Holder.release("grab")
    Grab.parts, Grab.base = {}, {}
end

local function grabStart()
    boostSim()
    local root = getRoot()
    if not root then return false end
    local list = findParts(root.Position, Grab.range, Grab.count, 0.5, 14, {})
    if #list == 0 then notify(L("no_parts")) return false end
    for _, p in ipairs(list) do
        Holder.add(p, "grab", false)
        Grab.base[p] = p.Position
        table.insert(Grab.parts, p)
    end
    return true
end

Updaters.grab = function(dt, t)
    if not Grab.on then return end
    local root = getRoot()
    if not root then return end
    Grab.angle = Grab.angle + dt * Grab.speed * 0.5
    local n = math.max(#Grab.parts, 1)
    for i, p in ipairs(Grab.parts) do
        if p.Parent then
            if Grab.mode == 1 then
                local ring = (i - 1) % 3
                local a = Grab.angle * (ring % 2 == 0 and 1 or -1) + i * (math.pi * 2 / n)
                local r = 6 + ring * 3
                local pos = root.Position + Vector3.new(math.cos(a) * r, 2 + ring + math.sin(t * 1.5 + i) * 1.2, math.sin(a) * r)
                Holder.setTarget(p, CFrame.new(pos) * CFrame.Angles(t * 2, t * 1.5, 0))
            else
                local base = Grab.base[p] or p.Position
                Grab.base[p] = base
                Holder.setTarget(p, CFrame.new(base) * CFrame.Angles(0, Grab.angle * 2, Grab.angle))
            end
        end
    end
end

-- ================= تأثيرات السكن =================
local Orb = { on = false, parts = {}, count = 10, radius = 8, speed = 3, angle = 0 }
local Hat = { on = false, parts = {}, angle = 0 }
local FireHat = { on = false, holder = nil }

local function orbStop() Holder.release("orb") Orb.parts = {} end
local function orbStart()
    boostSim()
    local root = getRoot()
    if not root then return false end
    local list = findParts(root.Position, 120, Orb.count, 0.5, 6, {})
    if #list == 0 then notify(L("no_parts")) return false end
    for _, p in ipairs(list) do Holder.add(p, "orb", false) table.insert(Orb.parts, p) end
    return true
end

local function hatStop() Holder.release("hat") Hat.parts = {} end
local function hatStart()
    boostSim()
    local root = getRoot()
    if not root then return false end
    local list = findParts(root.Position, 120, 8, 0.5, 3, {})
    if #list == 0 then notify(L("no_parts")) return false end
    for _, p in ipairs(list) do Holder.add(p, "hat", false) table.insert(Hat.parts, p) end
    return true
end

Updaters.avatar = function(dt, t)
    local root = getRoot()
    if not root then return end
    if Orb.on then
        Orb.angle = Orb.angle + dt * Orb.speed * 0.15
        local n = math.max(#Orb.parts, 1)
        for i, p in ipairs(Orb.parts) do
            if p.Parent then
                local ring = (i - 1) % 3
                local a = Orb.angle * (ring % 2 == 0 and 1 or -1) + i * (math.pi * 2 / n)
                local r = Orb.radius + ring * 1.5
                local pos = root.Position + Vector3.new(math.cos(a) * r, 0.5 + ring * 1.4 + math.sin(t * 0.8 + i) * 0.6, math.sin(a) * r)
                Holder.setTarget(p, CFrame.new(pos) * CFrame.Angles(t * 0.6, t * 0.4, 0))
            end
        end
    end
    if Hat.on then
        Hat.angle = Hat.angle + dt * 0.5
        local head = getHead() or root
        local n = math.max(#Hat.parts, 1)
        for i, p in ipairs(Hat.parts) do
            if p.Parent then
                local a = Hat.angle + i * (math.pi * 2 / n)
                local pos = head.Position + Vector3.new(math.cos(a) * 1.9, 3.6 + math.sin(t * 0.9 + i) * 0.4, math.sin(a) * 1.9)
                Holder.setTarget(p, CFrame.new(pos) * CFrame.Angles(0, a, 0))
            end
        end
    end
end

local function fireHatOff()
    if FireHat.holder then FireHat.holder:Destroy() FireHat.holder = nil end
end
local function fireHatOn()
    fireHatOff()
    local head = getHead()
    if not head then return end
    local h = new("Part", {
        Name = "NovaFireHat", Size = Vector3.new(0.4, 0.4, 0.4), Transparency = 1, CanCollide = false,
        CanQuery = false, Massless = true, CFrame = head.CFrame * CFrame.new(0, 1.1, 0),
    }, lp.Character)
    new("WeldConstraint", { Part0 = head, Part1 = h }, h)
    new("Fire", { Size = 7, Heat = 10, Color = Color3.new(0, 0, 0), SecondaryColor = Color3.fromRGB(70, 0, 110) }, h)
    new("Smoke", { Color = Color3.fromRGB(10, 0, 20), Opacity = 0.3, RiseVelocity = 3, Size = 3 }, h)
    FireHat.holder = h
end
onCleanup(function()
    Orb.on, Hat.on, Grab.on, Park.on = false, false, false, false
    fireHatOff()
end)

connect(lp.CharacterAdded, function()
    task.wait(1)
    if FireHat.on then fireHatOn() end
end)

-- ================= تحكم بالاشياء (لون / خامة / تأثيرات) =================
local Ctrl = { select = false, auto = false, sel = nil, fx = "glow", mat = "Plastic", trans = 0, radius = 40 }
local originals, fxRec, pulseList, rainbowList = {}, {}, {}, {}

local selHL = new("Highlight", {
    FillTransparency = 1, OutlineColor = Color3.new(1, 1, 1), OutlineTransparency = 0,
    DepthMode = Enum.HighlightDepthMode.AlwaysOnTop,
}, parentGui)
onCleanup(function() selHL:Destroy() end)

local function opt(idx)
    local O = (Library and Library.Options) or (getgenv and getgenv().Options)
    return O and O[idx]
end

local function clearFx(p)
    local r = fxRec[p]
    if r then
        for _, i in ipairs(r) do i:Destroy() end
        fxRec[p] = nil
    end
    pulseList[p] = nil
    rainbowList[p] = nil
end

local function applyFx(p, id, color, lite)
    clearFx(p)
    local inst = {}
    local function add(i, parent) i.Parent = parent or p table.insert(inst, i) return i end
    local big = math.clamp(p.Size.Magnitude / 4, 1, 8)
    if id == "glow" or id == "red" or id == "pulse" or id == "rainbow" then
        local c = (id == "red") and Color3.fromRGB(255, 30, 30) or color
        local hl = add(new("Highlight", { Adornee = p, FillColor = c, OutlineColor = c, FillTransparency = 0.55, OutlineTransparency = 0 }))
        local pl
        if not lite then
            pl = add(new("PointLight", { Color = c, Range = 10 + big * 2, Brightness = 2.5, Shadows = false }))
        end
        if id == "pulse" then pulseList[p] = { hl = hl, pl = pl } end
        if id == "rainbow" then rainbowList[p] = { hl = hl, pl = pl } end
    elseif id == "outline" then
        add(new("Highlight", {
            Adornee = p, FillTransparency = 1, OutlineColor = color, OutlineTransparency = 0,
            DepthMode = Enum.HighlightDepthMode.AlwaysOnTop,
        }))
    elseif id == "fire" then
        add(new("Fire", { Size = math.clamp(big * 2.5, 3, 20), Heat = 8, Color = color, SecondaryColor = color:Lerp(Color3.new(0, 0, 0), 0.45) }))
    elseif id == "smoke" then
        add(new("Smoke", { Color = color, Size = big, Opacity = 0.5, RiseVelocity = 6 }))
    elseif id == "sparkles" then
        add(new("Sparkles", { SparkleColor = color }))
    elseif id == "embers" then
        local e = new("ParticleEmitter", {
            Color = ColorSequence.new(color), LightEmission = 1, Rate = math.clamp(p.Size.Magnitude * 3, 15, 60),
            Lifetime = NumberRange.new(1.2, 2), Speed = NumberRange.new(3, 7), SpreadAngle = Vector2.new(60, 60),
            EmissionDirection = Enum.NormalId.Top, Acceleration = Vector3.new(0, 2, 0),
            Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.35), NumberSequenceKeypoint.new(1, 0) }),
            Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(1, 1) }),
        })
        pcall(function() e.Shape = Enum.ParticleEmitterShape.Box e.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume end)
        add(e)
    end
    fxRec[p] = inst
end

Updaters.fx = function(dt, t)
    for p, r in pairs(pulseList) do
        if p.Parent and r.hl.Parent then
            local s = math.sin(t * 3)
            r.hl.FillTransparency = 0.45 + 0.25 * s
            if r.pl then r.pl.Brightness = 2.5 + 1.5 * s end
        else
            pulseList[p] = nil
        end
    end
    for p, r in pairs(rainbowList) do
        if p.Parent and r.hl.Parent then
            local c = Color3.fromHSV((t * 0.3) % 1, 1, 1)
            r.hl.FillColor, r.hl.OutlineColor = c, c
            if r.pl then r.pl.Color = c end
        else
            rainbowList[p] = nil
        end
    end
end

local function saveOrig(p)
    if not originals[p] then originals[p] = { p.Color, p.Material, p.Transparency, p.Reflectance } end
end
local function restoreOrig(p)
    local o = originals[p]
    if o and p.Parent then
        p.Color, p.Material, p.Transparency, p.Reflectance = o[1], o[2], o[3], o[4]
    end
    originals[p] = nil
    clearFx(p)
end
local function applyColor(p)
    saveOrig(p)
    p.Color = opt("CtrlColor").Value
    pcall(function() p.Material = Enum.Material[Ctrl.mat] end)
    p.Transparency = Ctrl.trans
end
local function applyEffect(p, lite)
    saveOrig(p)
    applyFx(p, Ctrl.fx, opt("CtrlFxColor").Value, lite)
end

local function nearbyParts(radius, cap)
    local root = getRoot()
    local res = {}
    if not root then return res end
    local params = OverlapParams.new()
    params.MaxParts = cap
    for _, p in ipairs(workspace:GetPartBoundsInRadius(root.Position, radius, params)) do
        if not p:IsA("Terrain") then table.insert(res, p) end
    end
    return res
end

local selLabel
local function setSelected(p)
    Ctrl.sel = p
    selHL.Adornee = p
    if selLabel then selLabel:SetText(p and (L("sel_name") .. p.Name) or L("sel_none")) end
    if p and Ctrl.auto then
        applyColor(p)
        applyEffect(p, false)
    end
end

connect(UIS.InputBegan, function(input, gpe)
    if gpe or not Ctrl.select then return end
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
        local t = mouse.Target
        if t and t:IsA("BasePart") and not t:IsA("Terrain") then setSelected(t) end
    end
end)

onCleanup(function()
    for p in pairs(originals) do restoreOrig(p) end
    for p in pairs(fxRec) do clearFx(p) end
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
    for _, fn in pairs(Updaters) do fn(dt, t) end
end)

-- ================= البداية: لغة + تحميل =================
LANG = chooseLanguage()
playLoading()

-- ================= Linoria =================
local repo = "https://raw.githubusercontent.com/violin-suzutsuki/LinoriaLib/main/"
local okLib, libOrErr = pcall(function() return loadstring(game:HttpGet(repo .. "Library.lua"))() end)
if not okLib or not libOrErr then
    pcall(function()
        StarterGui:SetCore("SendNotification", { Title = "Nova Hub", Text = (LANG == "ar") and "فشل تحميل Linoria" or "Failed to load Linoria", Duration = 6 })
    end)
    return
end
Library = libOrErr

local Window = Library:CreateWindow({ Title = "Nova Hub", Center = true, AutoShow = true, TabPadding = 8, MenuFadeTime = 0.25 })
local Tabs = {
    Home = Window:AddTab(L("tab_home")),
    Ctrl = Window:AddTab(L("tab_ctrl")),
    Pro = Window:AddTab(L("tab_pro")),
    Avatar = Window:AddTab(L("tab_avatar")),
    Settings = Window:AddTab(L("tab_settings")),
}

-- ---------- البداية ----------
do
    local gb = Tabs.Home:AddLeftGroupbox(L("gb_profile"))
    pcall(function()
        local holder = new("Frame", { Size = UDim2.new(1, 0, 0, 84), BackgroundTransparency = 1 }, gb.Container)
        local img = new("ImageLabel", {
            Size = UDim2.fromOffset(72, 72), Position = UDim2.fromOffset(4, 6),
            BackgroundColor3 = Color3.fromRGB(30, 30, 30), BorderSizePixel = 0,
        }, holder)
        corner(img, 36)
        task.spawn(function()
            local ok, url = pcall(Players.GetUserThumbnailAsync, Players, lp.UserId, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size150x150)
            if ok then img.Image = url end
        end)
        local function line(y, text, size)
            new("TextLabel", {
                BackgroundTransparency = 1, Position = UDim2.fromOffset(86, y), Size = UDim2.new(1, -90, 0, 18),
                Text = text, TextColor3 = Library.FontColor or Color3.new(1, 1, 1), Font = Library.Font or Enum.Font.Code,
                TextSize = size or 14, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd,
            }, holder)
        end
        line(6, L("p_display") .. lp.DisplayName, 15)
        line(28, L("p_user") .. lp.Name)
        line(48, L("p_id") .. lp.UserId)
        line(66, L("p_age") .. lp.AccountAge)
        gb:Resize()
    end)

    local wb = Tabs.Home:AddRightGroupbox(L("gb_welcome"))
    wb:AddLabel(L("welcome_text"), true)
    local warn = wb:AddLabel(L("warn"), true)
    pcall(function() warn.TextLabel.TextColor3 = Color3.fromRGB(255, 50, 50) end)
end

-- ---------- التحكم بالاشياء ----------
do
    local left = Tabs.Ctrl:AddLeftGroupbox(L("gb_select"))
    left:AddToggle("CtrlSelect", { Text = L("sel_mode"), Default = false, Callback = function(v) Ctrl.select = v end })
    selLabel = left:AddLabel(L("sel_none"), true)
    left:AddToggle("CtrlAuto", { Text = L("auto_apply"), Default = false, Callback = function(v) Ctrl.auto = v end })

    local cb = Tabs.Ctrl:AddLeftGroupbox(L("gb_color"))
    cb:AddLabel(L("color")):AddColorPicker("CtrlColor", { Default = Color3.fromRGB(255, 40, 40), Title = L("color") })
    cb:AddDropdown("CtrlMat", {
        Values = { "Plastic", "SmoothPlastic", "Neon", "Glass", "ForceField", "Metal", "DiamondPlate", "Wood", "Marble", "Granite", "Ice", "Slate", "Foil" },
        Default = 1, Multi = false, Text = L("material"), Callback = function(v) Ctrl.mat = v end,
    })
    cb:AddSlider("CtrlTrans", { Text = L("transparency"), Default = 0, Min = 0, Max = 1, Rounding = 2, Compact = false, Callback = function(v) Ctrl.trans = v end })
    cb:AddButton({ Text = L("btn_apply_color"), Func = function() if Ctrl.sel then applyColor(Ctrl.sel) end end })

    local fxb = Tabs.Ctrl:AddRightGroupbox(L("gb_fx"))
    local fxIds = { "glow", "red", "pulse", "outline", "fire", "smoke", "sparkles", "embers", "rainbow" }
    local fxNames, fxByName = {}, {}
    for i, id in ipairs(fxIds) do
        fxNames[i] = L("fx_" .. id)
        fxByName[fxNames[i]] = id
    end
    fxb:AddDropdown("CtrlFx", { Values = fxNames, Default = 1, Multi = false, Text = L("fx_type"), Callback = function(v) Ctrl.fx = fxByName[v] or "glow" end })
    fxb:AddLabel(L("fx_color")):AddColorPicker("CtrlFxColor", { Default = Color3.fromRGB(255, 30, 30), Title = L("fx_color") })
    fxb:AddButton({ Text = L("btn_apply_fx"), Func = function() if Ctrl.sel then applyEffect(Ctrl.sel, false) end end })
    fxb:AddButton({ Text = L("btn_remove_fx"), Func = function() if Ctrl.sel then clearFx(Ctrl.sel) end end })
    fxb:AddButton({ Text = L("btn_reset"), Func = function() if Ctrl.sel then restoreOrig(Ctrl.sel) end end })

    local bulk = Tabs.Ctrl:AddRightGroupbox(L("gb_bulk"))
    bulk:AddSlider("CtrlRadius", { Text = L("radius"), Default = 40, Min = 5, Max = 300, Rounding = 0, Compact = false, Callback = function(v) Ctrl.radius = v end })
    bulk:AddButton({ Text = L("btn_apply_near"), Func = function()
        local list = nearbyParts(Ctrl.radius, 400)
        for _, p in ipairs(list) do applyColor(p) applyEffect(p, #list > 40) end
    end })
    bulk:AddButton({ Text = L("btn_apply_all"), Func = function()
        local n = 0
        for _, p in ipairs(workspace:GetDescendants()) do
            if p:IsA("BasePart") and not p:IsA("Terrain") and not isCharPart(p) then
                applyColor(p)
                applyEffect(p, true)
                n = n + 1
                if n >= 1500 then break end
                if n % 100 == 0 then task.wait() end
            end
        end
    end })
    bulk:AddButton({ Text = L("btn_reset_all"), Func = function()
        for p in pairs(originals) do restoreOrig(p) end
        for p in pairs(fxRec) do clearFx(p) end
    end })
end

-- ---------- مميزات Pro ----------
do
    local gb = Tabs.Pro:AddLeftGroupbox(L("gb_pro"))

    local parkT
    parkT = gb:AddToggle("ProPark", {
        Text = L("parkour"), Default = false,
        Callback = function(v)
            if v then
                if parkStart() then
                    Park.on = true
                else
                    Park.on = false
                    if parkT then parkT:SetValue(false) end
                end
            else
                Park.on = false
                parkStop()
            end
        end,
    })

    gb:AddToggle("ProQuality", {
        Text = L("quality"), Default = false,
        Callback = function(v) Q.on = v applyLighting() end,
    })

    gb:AddToggle("ProAim", { Text = L("aimbot"), Default = false, Callback = function(v) setAim(v) end })
    gb:AddSlider("ProAimSmooth", { Text = L("aim_smooth"), Default = 30, Min = 1, Max = 100, Rounding = 0, Compact = false, Callback = function(v) Aim.smooth = v end })
    gb:AddSlider("ProAimFov", {
        Text = L("aim_fov"), Default = 250, Min = 50, Max = 500, Rounding = 0, Compact = false,
        Callback = function(v)
            Aim.fov = v
            fovCircle.Size = UDim2.fromOffset(v * 2, v * 2)
        end,
    })
    gb:AddDropdown("ProAimPart", {
        Values = { L("part_head"), L("part_body") }, Default = 1, Multi = false, Text = L("aim_part"),
        Callback = function(v) Aim.part = (v == L("part_head")) and 1 or 2 end,
    })

    local rb = Tabs.Pro:AddRightGroupbox(L("gb_pro2"))

    local grabT
    grabT = rb:AddToggle("ProGrab", {
        Text = L("grab"), Default = false,
        Callback = function(v)
            if v then
                if grabStart() then
                    Grab.on = true
                else
                    Grab.on = false
                    if grabT then grabT:SetValue(false) end
                end
            else
                Grab.on = false
                grabStop()
            end
        end,
    })
    rb:AddDropdown("ProGrabMode", {
        Values = { L("mode_orbit"), L("mode_spin") }, Default = 1, Multi = false, Text = L("grab_mode"),
        Callback = function(v) Grab.mode = (v == L("mode_orbit")) and 1 or 2 end,
    })
    rb:AddSlider("ProGrabSpeed", { Text = L("grab_speed"), Default = 6, Min = 1, Max = 30, Rounding = 0, Compact = false, Callback = function(v) Grab.speed = v end })
    rb:AddSlider("ProGrabRange", { Text = L("grab_range"), Default = 40, Min = 10, Max = 100, Rounding = 0, Compact = false, Callback = function(v) Grab.range = v end })
    rb:AddSlider("ProGrabCount", { Text = L("grab_count"), Default = 20, Min = 1, Max = 60, Rounding = 0, Compact = false, Callback = function(v) Grab.count = v end })

    rb:AddToggle("ProGhosts", {
        Text = L("ghosts"), Default = false,
        Callback = function(v)
            Ghosts.on = v
            applyLighting()
        end,
    })
    rb:AddSlider("ProGhostCount", { Text = L("ghost_count"), Default = 5, Min = 1, Max = 12, Rounding = 0, Compact = false, Callback = function(v) Ghosts.count = v end })
end

-- ---------- تأثيرات السكن ----------
do
    local gb = Tabs.Avatar:AddLeftGroupbox(L("gb_avatar"))

    local orbT
    orbT = gb:AddToggle("AvOrbit", {
        Text = L("fx_orbit"), Default = false,
        Callback = function(v)
            if v then
                if orbStart() then
                    Orb.on = true
                else
                    Orb.on = false
                    if orbT then orbT:SetValue(false) end
                end
            else
                Orb.on = false
                orbStop()
            end
        end,
    })

    gb:AddToggle("AvFireHat", {
        Text = L("fx_firehat"), Default = false,
        Callback = function(v)
            FireHat.on = v
            if v then fireHatOn() else fireHatOff() end
        end,
    })

    local hatT
    hatT = gb:AddToggle("AvBlockHat", {
        Text = L("fx_blockhat"), Default = false,
        Callback = function(v)
            if v then
                if hatStart() then
                    Hat.on = true
                else
                    Hat.on = false
                    if hatT then hatT:SetValue(false) end
                end
            else
                Hat.on = false
                hatStop()
            end
        end,
    })

    local rb = Tabs.Avatar:AddRightGroupbox(L("gb_avatar2"))
    rb:AddSlider("AvCount", { Text = L("orbit_count"), Default = 10, Min = 1, Max = 30, Rounding = 0, Compact = false, Callback = function(v) Orb.count = v end })
    rb:AddSlider("AvRadius", { Text = L("orbit_radius"), Default = 8, Min = 4, Max = 25, Rounding = 0, Compact = false, Callback = function(v) Orb.radius = v end })
    rb:AddSlider("AvSpeed", { Text = L("orbit_speed"), Default = 3, Min = 1, Max = 20, Rounding = 0, Compact = false, Callback = function(v) Orb.speed = v end })
end

-- ---------- الاعدادات ----------
local toggleGui
do
    local mb = Tabs.Settings:AddLeftGroupbox(L("gb_menu"))
    mb:AddButton({ Text = L("unload"), Func = function() Library:Unload() end })
    mb:AddLabel(L("menu_key")):AddKeyPicker("MenuKeybind", { Default = "RightShift", NoUI = true, Text = L("menu_key") })
    local km = opt("MenuKeybind")
    if km then Library.ToggleKeybind = km end

    pcall(function()
        local ThemeManager = loadstring(game:HttpGet(repo .. "addons/ThemeManager.lua"))()
        ThemeManager:SetLibrary(Library)
        ThemeManager:SetFolder("NovaHub")
        ThemeManager:ApplyToTab(Tabs.Settings)
    end)

    -- زر عائم لفتح/اغلاق القائمة (للجوال)
    toggleGui = new("ScreenGui", { Name = "NovaToggle", ResetOnSpawn = false, DisplayOrder = 850 }, parentGui)
    local fb = new("TextButton", {
        Size = UDim2.fromOffset(46, 46), Position = UDim2.new(0, 14, 0.5, -23),
        BackgroundColor3 = Color3.fromRGB(88, 44, 160), Text = "N", TextColor3 = Color3.new(1, 1, 1),
        Font = Enum.Font.GothamBlack, TextSize = 22, AutoButtonColor = true,
    }, toggleGui)
    corner(fb, 23)
    new("UIStroke", { Color = Color3.fromRGB(190, 140, 255), Thickness = 2 }, fb)
    fb.MouseButton1Click:Connect(function() pcall(function() Library:Toggle() end) end)
end

-- ================= التنظيف =================
local function Cleanup()
    for _, fn in ipairs(cleanups) do pcall(fn) end
    for _, c in ipairs(conns) do pcall(function() c:Disconnect() end) end
    conns, cleanups = {}, {}
    pcall(function() toggleGui:Destroy() end)
    genv.NovaHubUnload = nil
end
genv.NovaHubUnload = function()
    Cleanup()
    pcall(function() Library:Unload() end)
end
Library:OnUnload(Cleanup)

Library:Notify(L("loaded"), 5)
