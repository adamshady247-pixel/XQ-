--[[ XQ | Delta | تم الانشاء من قبل hauy577 ]]

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local TextChatService = game:GetService("TextChatService")
local StarterGui = game:GetService("StarterGui")
local HttpService = game:GetService("HttpService")
local RepStorage = game:GetService("ReplicatedStorage")
local lp = Players.LocalPlayer

-- ================= أدوات مساعدة =================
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
for _, n in ipairs({ "XQ_Loading", "XQ_Main" }) do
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

local BG = Color3.fromRGB(14, 14, 18)
local PANEL = Color3.fromRGB(24, 24, 30)
local PANEL2 = Color3.fromRGB(38, 38, 48)
local TEXT = Color3.new(1, 1, 1)
local DIM = Color3.fromRGB(165, 165, 180)

-- نظام الالوان
local accentFns = {}
local accent = Color3.fromRGB(150, 0, 15)
local function reg(fn) table.insert(accentFns, fn) fn(accent) end
local function setAccent(c)
    accent = c
    for _, f in ipairs(accentFns) do f(c) end
end

local function label(parent, text, size, pos, props)
    local l = new("TextLabel", {
        BackgroundTransparency = 1, Text = text, TextColor3 = TEXT,
        Font = Enum.Font.GothamMedium, TextSize = 14, Size = size,
        Position = pos or UDim2.new(), TextXAlignment = Enum.TextXAlignment.Left,
    }, parent)
    for k, v in pairs(props or {}) do l[k] = v end
    return l
end

local function button(parent, text, size, pos, color)
    local b = new("TextButton", {
        Text = text, Size = size, Position = pos or UDim2.new(),
        BackgroundColor3 = color or PANEL2, TextColor3 = TEXT,
        Font = Enum.Font.GothamBold, TextSize = 13, AutoButtonColor = true,
    }, parent)
    corner(b, 8)
    return b
end

local conns = {}
local function connect(sig, fn)
    local c = sig:Connect(fn)
    table.insert(conns, c)
    return c
end

local function drag(handle, target)
    local dragging, startI, startP
    handle.InputBegan:Connect(function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
            dragging = true
            startI = i.Position
            startP = target.Position
            i.Changed:Connect(function()
                if i.UserInputState == Enum.UserInputState.End then dragging = false end
            end)
        end
    end)
    connect(UIS.InputChanged, function(i)
        if dragging and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then
            local d = i.Position - startI
            target.Position = UDim2.new(startP.X.Scale, startP.X.Offset + d.X, startP.Y.Scale, startP.Y.Offset + d.Y)
        end
    end)
end

-- ================= المنطق =================
local function getHum() local c = lp.Character return c and c:FindFirstChildOfClass("Humanoid") end
local function getRoot() local c = lp.Character return c and c:FindFirstChild("HumanoidRootPart") end
local function rootOf(p) local c = p and p.Character return c and c:FindFirstChild("HumanoidRootPart") end

-- ارسال للشات (يدعم الشات الجديد والقديم)
local function sendChat(msg)
    local ok = pcall(function()
        if TextChatService.ChatVersion == Enum.ChatVersion.TextChatService then
            TextChatService.TextChannels.RBXGeneral:SendAsync(msg)
        else
            error("legacy")
        end
    end)
    if not ok then
        pcall(function()
            RepStorage.DefaultChatSystemChatEvents.SayMessageRequest:FireServer(msg, "All")
        end)
    end
end

-- شات وهمي محلي
local NAME_COLORS = { "#FD2943", "#01A2FF", "#02B857", "#A75EB8", "#F5A25D", "#F7D13E", "#FA6A9F", "#E3C7E4" }
local function nameColor(n)
    local h = 0
    for i = 1, #n do h = (h * 31 + n:byte(i)) % 997 end
    return NAME_COLORS[h % #NAME_COLORS + 1]
end
local function esc(s)
    return (s:gsub("&", "&amp;"):gsub("<", "&lt;"):gsub(">", "&gt;"))
end

local function fakeChat(plr, text)
    local name = plr.DisplayName
    pcall(function()
        if TextChatService.ChatVersion == Enum.ChatVersion.TextChatService then
            local ch = TextChatService.TextChannels:FindFirstChild("RBXGeneral")
            ch:DisplaySystemMessage(string.format('<font color="%s"><b>%s:</b></font> %s', nameColor(name), esc(name), esc(text)))
        else
            StarterGui:SetCore("ChatMakeSystemMessage", {
                Text = name .. ": " .. text, Color = Color3.new(1, 1, 1),
                Font = Enum.Font.SourceSansBold, TextSize = 18,
            })
        end
    end)
    local head = plr.Character and plr.Character:FindFirstChild("Head")
    if head then
        local ok = pcall(function()
            if TextChatService.ChatVersion == Enum.ChatVersion.TextChatService then
                TextChatService:DisplayBubble(head, text)
            else
                error("legacy")
            end
        end)
        if not ok then
            pcall(function() game:GetService("Chat"):Chat(head, text, Enum.ChatColor.White) end)
        end
    end
end

-- سرعة وطيران
local speedOn, speedVal, savedWalk = false, 50, 16
local flyOn, flySpeed = false, 60
local upHeld, downHeld = false, false
local bv, bg
local flyGuiFrame
local setFlyUI = function() end

local function stopFly()
    flyOn = false
    if bv then bv:Destroy() bv = nil end
    if bg then bg:Destroy() bg = nil end
    local h = getHum()
    if h then h.PlatformStand = false end
    if flyGuiFrame then flyGuiFrame.Visible = false end
end

local function startFly()
    local h, r = getHum(), getRoot()
    if not (h and r) then return false end
    stopFly()
    flyOn = true
    bv = new("BodyVelocity", { MaxForce = Vector3.new(9e8, 9e8, 9e8), Velocity = Vector3.zero }, r)
    bg = new("BodyGyro", { MaxTorque = Vector3.new(9e8, 9e8, 9e8), P = 9e4, CFrame = r.CFrame }, r)
    h.PlatformStand = true
    if flyGuiFrame then flyGuiFrame.Visible = true end
    return true
end

-- الاوامر
local CMD = {}
local kicked, dances, brings, jails, frozen = {}, {}, {}, {}, {}
local viewing = false

local function hideListEntry(plr, vis)
    pcall(function()
        local e = game:GetService("CoreGui"):FindFirstChild("p_" .. plr.UserId, true)
        if e then e.Visible = vis end
    end)
end

CMD.kick = function(plr)
    if kicked[plr] then
        kicked[plr] = nil
        if plr.Character then plr.Character.Parent = workspace end
        hideListEntry(plr, true)
    else
        kicked[plr] = true
        if plr.Character then plr.Character.Parent = nil end
        hideListEntry(plr, false)
    end
end

CMD.kill = function(plr)
    local c = plr.Character
    local hum = c and c:FindFirstChildOfClass("Humanoid")
    local r = rootOf(plr)
    if not (c and hum and r) then return end
    local s = new("Sound", { SoundId = "rbxasset://sounds/uuhhh.mp3", Volume = 2 }, r)
    s:Play()
    hum.Health = 0
    pcall(function() hum:ChangeState(Enum.HumanoidStateType.Dead) end)
    c:BreakJoints()
    for _, p in ipairs(c:GetDescendants()) do
        if p:IsA("BasePart") then
            p.Anchored = false
            p.AssemblyLinearVelocity = Vector3.new(math.random(-30, 30), math.random(15, 40), math.random(-30, 30))
            p.AssemblyAngularVelocity = Vector3.new(math.random(-15, 15), math.random(-15, 15), math.random(-15, 15))
        end
    end
end

CMD.bring = function(plr)
    if brings[plr] then brings[plr]:Disconnect() brings[plr] = nil return end
    brings[plr] = RunService.Heartbeat:Connect(function()
        local r, m = rootOf(plr), getRoot()
        if r and m then
            r.CFrame = m.CFrame * CFrame.new(0, 0, -5) * CFrame.Angles(0, math.pi, 0)
        end
    end)
end

CMD.jail = function(plr)
    if jails[plr] then
        jails[plr].conn:Disconnect()
        jails[plr].model:Destroy()
        jails[plr] = nil
        return
    end
    local r = rootOf(plr)
    if not r then return end
    local center = r.Position
    local model = new("Model", { Name = "XQ_Jail" }, workspace)
    local function wall(size, off)
        new("Part", {
            Size = size, Position = center + off, Anchored = true, CanCollide = true,
            Material = Enum.Material.Glass, Color = Color3.fromRGB(110, 110, 125), Transparency = 0.4,
        }, model)
    end
    wall(Vector3.new(0.6, 8, 8), Vector3.new(4, 1.2, 0))
    wall(Vector3.new(0.6, 8, 8), Vector3.new(-4, 1.2, 0))
    wall(Vector3.new(8, 8, 0.6), Vector3.new(0, 1.2, 4))
    wall(Vector3.new(8, 8, 0.6), Vector3.new(0, 1.2, -4))
    wall(Vector3.new(8.6, 0.6, 8.6), Vector3.new(0, -3.1, 0))
    wall(Vector3.new(8.6, 0.6, 8.6), Vector3.new(0, 5.5, 0))
    local conn = RunService.Heartbeat:Connect(function()
        local rr = rootOf(plr)
        if rr and (rr.Position - center).Magnitude > 3.5 then
            rr.CFrame = CFrame.new(center)
        end
    end)
    jails[plr] = { model = model, conn = conn }
end

CMD.goto = function(plr)
    local r, m = rootOf(plr), getRoot()
    if r and m then m.CFrame = r.CFrame * CFrame.new(0, 0, 3) end
end

CMD.view = function(plr)
    local cam = workspace.CurrentCamera
    if viewing then
        viewing = false
        cam.CameraSubject = getHum()
    else
        local c = plr.Character
        local h = c and c:FindFirstChildOfClass("Humanoid")
        if h then
            viewing = true
            cam.CameraSubject = h
        end
    end
end

CMD.freeze = function(plr)
    if frozen[plr] then frozen[plr]:Disconnect() frozen[plr] = nil return end
    local r = rootOf(plr)
    if not r then return end
    local cf = r.CFrame
    frozen[plr] = RunService.Heartbeat:Connect(function()
        local rr = rootOf(plr)
        if rr then
            rr.CFrame = cf
            rr.AssemblyLinearVelocity = Vector3.zero
        end
    end)
end

local DANCE_R15 = "rbxassetid://507771019"
local DANCE_R6 = "rbxassetid://182435998"

CMD.dance = function(plr)
    if dances[plr] then
        local d = dances[plr]
        d.conn:Disconnect()
        if d.clone then d.clone:Destroy() end
        for o, t in pairs(d.hidden) do
            if o and o.Parent then o.Transparency = t end
        end
        if d.hum and d.hum.Parent then d.hum.DisplayDistanceType = d.dist end
        dances[plr] = nil
        return
    end
    local char = plr.Character
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    if not (char and hum) then return end
    pcall(function() char.Archivable = true end)
    local clone = char:Clone()
    if not clone then return end
    for _, d in ipairs(clone:GetDescendants()) do
        if d:IsA("Script") or d:IsA("LocalScript") or d:IsA("ModuleScript") then d:Destroy() end
    end
    clone.Name = plr.Name .. "_XQ"
    local chum = clone:FindFirstChildOfClass("Humanoid")
    local croot = clone:FindFirstChild("HumanoidRootPart")
    if not (chum and croot) then clone:Destroy() return end
    for _, p in ipairs(clone:GetDescendants()) do
        if p:IsA("BasePart") then p.Anchored = false p.CanCollide = false end
    end
    croot.Anchored = true
    clone.Parent = workspace
    clone:PivotTo(char:GetPivot())

    local animator = chum:FindFirstChildOfClass("Animator") or new("Animator", {}, chum)
    local anim = new("Animation", { AnimationId = (hum.RigType == Enum.HumanoidRigType.R15) and DANCE_R15 or DANCE_R6 })
    local track = animator:LoadAnimation(anim)
    track.Looped = true
    track:Play()

    local hidden = {}
    for _, o in ipairs(char:GetDescendants()) do
        if o:IsA("BasePart") or o:IsA("Decal") or o:IsA("Texture") then
            hidden[o] = o.Transparency
            o.Transparency = 1
        end
    end
    local dist = hum.DisplayDistanceType
    hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None

    local conn = RunService.Heartbeat:Connect(function()
        local c = plr.Character
        if c ~= char or not char.Parent then
            CMD.dance(plr)
            return
        end
        clone:PivotTo(char:GetPivot())
    end)
    dances[plr] = { clone = clone, conn = conn, hidden = hidden, hum = hum, dist = dist }
end

local CMDLIST = { "kick", "kill", "dance", "bring", "jail", "goto", "view", "freeze" }

local function cleanup()
    stopFly()
    local h = getHum()
    if speedOn and h then h.WalkSpeed = savedWalk end
    speedOn = false
    for p in pairs(kicked) do CMD.kick(p) end
    for p in pairs(dances) do CMD.dance(p) end
    for p in pairs(brings) do CMD.bring(p) end
    for p in pairs(jails) do CMD.jail(p) end
    for p in pairs(frozen) do CMD.freeze(p) end
    if viewing then viewing = false workspace.CurrentCamera.CameraSubject = getHum() end
    for _, c in ipairs(conns) do c:Disconnect() end
end

-- ScriptBlox
local httpRequest = (syn and syn.request) or (http and http.request) or http_request or request
local function httpGet(url)
    if httpRequest then
        local ok, res = pcall(httpRequest, { Url = url, Method = "GET" })
        if ok and res and res.Body then return res.Body end
    end
    local ok, res = pcall(function() return game:HttpGet(url, true) end)
    if ok then return res end
end

local function searchScripts(q)
    local url
    if q and q ~= "" then
        url = "https://scriptblox.com/api/script/search?q=" .. HttpService:UrlEncode(q) .. "&max=20"
    else
        url = "https://scriptblox.com/api/script/fetch?page=1"
    end
    local body = httpGet(url)
    if not body then return nil end
    local ok, data = pcall(HttpService.JSONDecode, HttpService, body)
    if ok and data and data.result and data.result.scripts then return data.result.scripts end
end

local function getScriptCode(s)
    if s.script and s.script ~= "" then return s.script end
    if s.slug then
        local body = httpGet("https://scriptblox.com/api/script/" .. s.slug)
        if body then
            local ok, data = pcall(HttpService.JSONDecode, HttpService, body)
            if ok and data and data.script then
                local sc = data.script
                if type(sc) == "table" then return sc.script end
                return sc
            end
            if ok and data and data.result and data.result.script then
                local sc = data.result.script
                if type(sc) == "table" then return sc.script end
                return sc
            end
        end
    end
end

-- ================= واجهة التحميل =================
local loadGui = new("ScreenGui", { Name = "XQ_Loading", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 1000 }, parentGui)
local ov = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 1, BorderSizePixel = 0 }, loadGui)
local circ = new("Frame", {
    AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
    Size = UDim2.fromOffset(0, 0), BackgroundColor3 = Color3.new(0, 0, 0), BorderSizePixel = 0,
}, ov)
corner(circ, 999)
local stroke = new("UIStroke", { Thickness = 5, Color = Color3.new(1, 1, 1) }, circ)
local grad = new("UIGradient", {
    Transparency = NumberSequence.new({
        NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.3, 0.6),
        NumberSequenceKeypoint.new(0.4, 0), NumberSequenceKeypoint.new(0.41, 1),
        NumberSequenceKeypoint.new(1, 1),
    }),
}, stroke)

local xq = label(circ, "XQ", UDim2.fromScale(1, 0.38), UDim2.fromScale(0, 0.2), {
    Font = Enum.Font.GothamBlack, TextScaled = true, TextXAlignment = Enum.TextXAlignment.Center, TextTransparency = 1,
})
local credit = label(circ, "تم الانشاء من قبل hauy577", UDim2.fromScale(0.86, 0.1), UDim2.fromScale(0.07, 0.62), {
    TextScaled = true, TextXAlignment = Enum.TextXAlignment.Center, TextColor3 = DIM, TextTransparency = 1,
})

local spin = RunService.RenderStepped:Connect(function(dt)
    grad.Rotation = (grad.Rotation + dt * 300) % 360
end)

tw(ov, 0.35, { BackgroundTransparency = 0.2 })
tw(circ, 0.7, { Size = UDim2.fromOffset(200, 200) }, Enum.EasingStyle.Back)
task.wait(0.6)
tw(xq, 0.5, { TextTransparency = 0 })
tw(credit, 0.5, { TextTransparency = 0 })
task.wait(2.6)
tw(xq, 0.3, { TextTransparency = 1 })
tw(credit, 0.3, { TextTransparency = 1 })
tw(circ, 0.5, { Size = UDim2.fromOffset(0, 0) }, Enum.EasingStyle.Back, Enum.EasingDirection.In)
tw(ov, 0.5, { BackgroundTransparency = 1 })
task.wait(0.6)
spin:Disconnect()
loadGui:Destroy()

-- ================= الواجهة الرئيسية =================
local vp = workspace.CurrentCamera.ViewportSize
local W = math.clamp(vp.X * 0.82, 380, 600)
local H = math.clamp(vp.Y * 0.84, 250, 340)

local gui = new("ScreenGui", { Name = "XQ_Main", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 900 }, parentGui)
local win = new("Frame", {
    AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
    Size = UDim2.fromOffset(W, H), BackgroundColor3 = BG, BorderSizePixel = 0, Visible = false,
}, gui)
corner(win, 14)
local winStroke = new("UIStroke", { Thickness = 2, Color = accent }, win)
reg(function(c) winStroke.Color = c end)
local winScale = new("UIScale", { Scale = 0 }, win)

-- شريط العنوان
local titleBar = new("Frame", { Size = UDim2.new(1, 0, 0, 36), BackgroundColor3 = PANEL, BorderSizePixel = 0 }, win)
corner(titleBar, 14)
local titleText = label(titleBar, "XQ", UDim2.new(1, 0, 1, 0), nil, {
    Font = Enum.Font.GothamBlack, TextSize = 20, TextXAlignment = Enum.TextXAlignment.Center,
})
reg(function(c) titleText.TextColor3 = c end)
drag(titleBar, win)

local gearBtn = button(titleBar, "⚙️", UDim2.fromOffset(28, 28), UDim2.fromOffset(6, 4))
gearBtn.TextSize = 16
local minBtn = button(titleBar, "-", UDim2.fromOffset(28, 28), UDim2.new(1, -66, 0, 4))
local closeBtn = button(titleBar, "X", UDim2.fromOffset(28, 28), UDim2.new(1, -34, 0, 4), Color3.fromRGB(190, 50, 50))

-- الشريط الجانبي
local side = new("Frame", { Size = UDim2.new(0, 104, 1, -44), Position = UDim2.fromOffset(6, 40), BackgroundColor3 = PANEL, BorderSizePixel = 0 }, win)
corner(side, 10)
new("UIListLayout", { Padding = UDim.new(0, 5), SortOrder = Enum.SortOrder.LayoutOrder }, side)
new("UIPadding", { PaddingTop = UDim.new(0, 6), PaddingLeft = UDim.new(0, 5), PaddingRight = UDim.new(0, 5) }, side)

local content = new("Frame", { Size = UDim2.new(1, -118, 1, -48), Position = UDim2.fromOffset(112, 42), BackgroundTransparency = 1 }, win)

local pages, tabBtns = {}, {}
local currentPage

local function newPage(name)
    local p = new("CanvasGroup", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Visible = false }, content)
    pages[name] = p
    return p
end

local function showPage(name)
    currentPage = name
    for n, p in pairs(pages) do
        if n ~= name then p.Visible = false end
    end
    local p = pages[name]
    p.GroupTransparency = 1
    p.Position = UDim2.fromOffset(0, 18)
    p.Visible = true
    tw(p, 0.3, { GroupTransparency = 0, Position = UDim2.new() })
    for n, b in pairs(tabBtns) do
        b.BackgroundColor3 = (n == name) and accent or PANEL2
    end
end
reg(function()
    for n, b in pairs(tabBtns) do
        b.BackgroundColor3 = (n == currentPage) and accent or PANEL2
    end
end)

local TABS = {
    { "Welcome", "👋 Welcome" }, { "Client", "⚡ Client" }, { "Player", "👥 Player" },
    { "Chat", "💬 Chat" }, { "Scripts", "📜 Scripts" },
}
for i, t in ipairs(TABS) do
    local b = button(side, t[2], UDim2.new(1, 0, 0, 34))
    b.LayoutOrder = i
    b.TextSize = 12
    tabBtns[t[1]] = b
    pages[t[1]] = nil
    b.MouseButton1Click:Connect(function() showPage(t[1]) end)
end

-- ---------- Welcome ----------
local wPage = newPage("Welcome")
local welcomeBox = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = PANEL, BorderSizePixel = 0 }, wPage)
corner(welcomeBox, 12)
local welcomeText = label(welcomeBox, "", UDim2.new(1, -20, 0, 120), UDim2.new(0, 10, 0.5, -60), {
    RichText = true, TextWrapped = true, TextScaled = false, TextSize = 22, Font = Enum.Font.GothamBold,
    TextXAlignment = Enum.TextXAlignment.Center, TextColor3 = Color3.new(1, 1, 1), TextTransparency = 1,
})
welcomeText.Text = "اهلا بك في <b>XQ</b>\nتم الانشاء بواسطه <b>hauy577</b>\nو مجموعه متطوره اخرى"
local welcomeScale = new("UIScale", { Scale = 0.15 }, welcomeText)

local function playWelcome()
    welcomeScale.Scale = 0.15
    welcomeText.TextTransparency = 1
    tw(welcomeScale, 2.4, { Scale = 1 }, Enum.EasingStyle.Quint)
    tw(welcomeText, 1.4, { TextTransparency = 0 })
end

-- ---------- Client ----------
local cliPage = newPage("Client")
local cliScroll = new("ScrollingFrame", {
    Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, BorderSizePixel = 0,
    ScrollBarThickness = 3, AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(),
}, cliPage)
new("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }, cliScroll)

local function section(title, default, btnText, onToggle, onValue)
    local f = new("Frame", { Size = UDim2.new(1, -6, 0, 92), BackgroundColor3 = PANEL, BorderSizePixel = 0 }, cliScroll)
    corner(f, 10)
    label(f, title, UDim2.new(1, -16, 0, 22), UDim2.fromOffset(10, 6), { Font = Enum.Font.GothamBold, TextSize = 15 })
    local box = new("TextBox", {
        Size = UDim2.new(0.4, 0, 0, 34), Position = UDim2.fromOffset(10, 44), BackgroundColor3 = BG,
        Text = tostring(default), TextColor3 = TEXT, Font = Enum.Font.GothamBold, TextSize = 15, ClearTextOnFocus = false,
    }, f)
    corner(box, 8)
    local state = false
    local b = button(f, btnText .. "  [OFF]", UDim2.new(0.55, -14, 0, 34), UDim2.new(0.45, 0, 0, 44))
    local function paint()
        b.Text = btnText .. (state and "  [ON]" or "  [OFF]")
        b.BackgroundColor3 = state and accent or PANEL2
    end
    reg(paint)
    box.FocusLost:Connect(function()
        local v = tonumber(box.Text) or default
        v = math.clamp(v, 1, 500)
        box.Text = tostring(v)
        onValue(v)
    end)
    b.MouseButton1Click:Connect(function()
        state = not state
        paint()
        local ok = onToggle(state)
        if ok == false then state = false paint() end
    end)
    return function(v) state = v paint() end
end

section("⚡ السرعة", 50, "تفعيل السرعة", function(on)
    speedOn = on
    local h = getHum()
    if on then
        if h then savedWalk = h.WalkSpeed end
    else
        if h then h.WalkSpeed = savedWalk end
    end
end, function(v) speedVal = v end)

setFlyUI = section("🕊️ الطيران (للجوال)", 60, "تفعيل الطيران", function(on)
    if on then return startFly() else stopFly() end
end, function(v) flySpeed = v end)

label(cliScroll, "عند الطيران تظهر ازرار ▲ ▼ على الشاشة للصعود والنزول، وعصا الحركة تحركك باتجاه الكاميرا.", UDim2.new(1, -10, 0, 40), nil, {
    TextWrapped = true, TextSize = 12, TextColor3 = DIM,
})

-- ازرار الطيران على الشاشة
flyGuiFrame = new("Frame", {
    Size = UDim2.fromOffset(64, 134), Position = UDim2.new(1, -84, 0.5, -67),
    BackgroundTransparency = 1, Visible = false,
}, gui)
local function holdBtn(text, y, setter)
    local b = button(flyGuiFrame, text, UDim2.fromOffset(60, 60), UDim2.fromOffset(2, y), Color3.fromRGB(20, 20, 26))
    b.TextSize = 24
    b.BackgroundTransparency = 0.15
    local s = new("UIStroke", { Thickness = 2, Color = accent }, b)
    reg(function(c) s.Color = c end)
    b.MouseButton1Down:Connect(function() setter(true) end)
    b.MouseButton1Up:Connect(function() setter(false) end)
    b.MouseLeave:Connect(function() setter(false) end)
end
holdBtn("▲", 0, function(v) upHeld = v end)
holdBtn("▼", 70, function(v) downHeld = v end)

-- ---------- Player ----------
local pPage = newPage("Player")
local listFrame = new("ScrollingFrame", {
    Size = UDim2.new(0.5, -4, 1, 0), BackgroundColor3 = PANEL, BorderSizePixel = 0,
    ScrollBarThickness = 3, AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(),
}, pPage)
corner(listFrame, 10)
new("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder, HorizontalAlignment = Enum.HorizontalAlignment.Center }, listFrame)
new("UIPadding", { PaddingTop = UDim.new(0, 4) }, listFrame)

local panel = new("Frame", {
    Size = UDim2.new(0.5, -4, 1, 0), Position = UDim2.new(0.5, 4, 0, 0), BackgroundColor3 = PANEL, BorderSizePixel = 0,
}, pPage)
corner(panel, 10)
local selLabel = label(panel, "اختر لاعب من القائمة", UDim2.new(1, -16, 0, 40), UDim2.fromOffset(8, 4), {
    Font = Enum.Font.GothamBold, TextSize = 13, TextWrapped = true,
})
local grid = new("ScrollingFrame", {
    Size = UDim2.new(1, -12, 1, -50), Position = UDim2.fromOffset(6, 46), BackgroundTransparency = 1, BorderSizePixel = 0,
    ScrollBarThickness = 3, AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(),
}, panel)
new("UIGridLayout", { CellSize = UDim2.new(0.5, -4, 0, 34), CellPadding = UDim2.fromOffset(4, 4), SortOrder = Enum.SortOrder.LayoutOrder }, grid)

local selected, chatTarget
local entries, chips = {}, {}

for i, name in ipairs(CMDLIST) do
    local b = button(grid, ";" .. name, UDim2.new(), nil)
    b.LayoutOrder = i
    b.MouseButton1Click:Connect(function()
        if not selected or not selected.Parent then
            selLabel.Text = "اختر لاعب اولا"
            return
        end
        sendChat(";" .. name .. " " .. selected.Name)
        pcall(CMD[name], selected)
    end)
end

-- ---------- Chat ----------
local chPage = newPage("Chat")
label(chPage, "اختر لاعب:", UDim2.new(1, 0, 0, 20), UDim2.fromOffset(4, 0), { Font = Enum.Font.GothamBold })
local chipsFrame = new("ScrollingFrame", {
    Size = UDim2.new(1, 0, 0, 40), Position = UDim2.fromOffset(0, 22), BackgroundColor3 = PANEL, BorderSizePixel = 0,
    ScrollBarThickness = 0, ScrollingDirection = Enum.ScrollingDirection.X,
    AutomaticCanvasSize = Enum.AutomaticSize.X, CanvasSize = UDim2.new(),
}, chPage)
corner(chipsFrame, 10)
new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 6), VerticalAlignment = Enum.VerticalAlignment.Center }, chipsFrame)
new("UIPadding", { PaddingLeft = UDim.new(0, 6) }, chipsFrame)

local writeFrame = new("Frame", {
    Size = UDim2.new(1, 0, 0, 0), Position = UDim2.fromOffset(0, 68), BackgroundColor3 = PANEL,
    BorderSizePixel = 0, ClipsDescendants = true, Visible = false,
}, chPage)
corner(writeFrame, 10)
local targetLabel = label(writeFrame, "", UDim2.new(1, -16, 0, 22), UDim2.fromOffset(8, 4), { Font = Enum.Font.GothamBold, TextSize = 13 })
local chatBox = new("TextBox", {
    Size = UDim2.new(1, -16, 1, -72), Position = UDim2.fromOffset(8, 28), BackgroundColor3 = BG,
    TextColor3 = TEXT, PlaceholderText = "اكتب الرسالة هنا...", PlaceholderColor3 = DIM, Text = "",
    ClearTextOnFocus = false, MultiLine = true, TextWrapped = true,
    TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top,
    Font = Enum.Font.GothamMedium, TextSize = 15,
}, writeFrame)
corner(chatBox, 8)
local sendBtn = button(writeFrame, "ارسال", UDim2.fromOffset(110, 30), UDim2.new(1, -118, 1, -36))
reg(function(c) sendBtn.BackgroundColor3 = c end)

local function openWrite(plr)
    targetLabel.Text = "سيتحدث: " .. plr.DisplayName
    if not writeFrame.Visible then
        writeFrame.Visible = true
        writeFrame.Size = UDim2.new(1, 0, 0, 0)
        tw(writeFrame, 0.5, { Size = UDim2.new(1, 0, 1, -72) }, Enum.EasingStyle.Quint)
    end
end

local function doSend()
    local t = chatBox.Text
    if t == "" or not chatTarget or not chatTarget.Parent then return end
    fakeChat(chatTarget, t)
    chatBox.Text = ""
end
sendBtn.MouseButton1Click:Connect(doSend)

-- ---------- تحديث قائمة اللاعبين ----------
local function highlight()
    for p, e in pairs(entries) do e.BackgroundColor3 = (p == selected) and accent or PANEL2 end
    for p, c in pairs(chips) do c.BackgroundColor3 = (p == chatTarget) and accent or PANEL2 end
end
reg(highlight)

local function refreshPlayers()
    for _, e in pairs(entries) do e:Destroy() end
    for _, c in pairs(chips) do c:Destroy() end
    entries, chips = {}, {}
    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= lp then
            local e = new("TextButton", { Size = UDim2.new(1, -8, 0, 46), BackgroundColor3 = PANEL2, Text = "", AutoButtonColor = false }, listFrame)
            corner(e, 8)
            local img = new("ImageLabel", { Size = UDim2.fromOffset(36, 36), Position = UDim2.fromOffset(5, 5), BackgroundColor3 = BG, Image = "" }, e)
            corner(img, 18)
            label(e, p.DisplayName, UDim2.new(1, -50, 0, 18), UDim2.fromOffset(46, 4), {
                Font = Enum.Font.GothamBold, TextSize = 13, TextTruncate = Enum.TextTruncate.AtEnd,
            })
            label(e, "@" .. p.Name .. " • " .. p.UserId, UDim2.new(1, -50, 0, 14), UDim2.fromOffset(46, 24), {
                TextSize = 10, TextColor3 = DIM, TextTruncate = Enum.TextTruncate.AtEnd,
            })
            task.spawn(function()
                local ok, url = pcall(Players.GetUserThumbnailAsync, Players, p.UserId, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size100x100)
                if ok and img.Parent then img.Image = url end
            end)
            e.MouseButton1Click:Connect(function()
                selected = p
                selLabel.Text = p.DisplayName .. "\n@" .. p.Name .. " • ID: " .. p.UserId
                highlight()
            end)
            entries[p] = e

            local c = button(chipsFrame, p.DisplayName, UDim2.fromOffset(110, 30))
            c.TextTruncate = Enum.TextTruncate.AtEnd
            c.MouseButton1Click:Connect(function()
                chatTarget = p
                openWrite(p)
                highlight()
            end)
            chips[p] = c
        end
    end
    if selected and not entries[selected] then
        selected = nil
        selLabel.Text = "اختر لاعب من القائمة"
    end
    if chatTarget and not chips[chatTarget] then
        chatTarget = nil
        writeFrame.Visible = false
    end
    highlight()
end

connect(Players.PlayerAdded, refreshPlayers)
connect(Players.PlayerRemoving, function(p)
    if dances[p] then CMD.dance(p) end
    if brings[p] then CMD.bring(p) end
    if jails[p] then CMD.jail(p) end
    if frozen[p] then CMD.freeze(p) end
    kicked[p] = nil
    task.defer(refreshPlayers)
end)
refreshPlayers()

-- ---------- Scripts ----------
local sPage = newPage("Scripts")
local searchBox = new("TextBox", {
    Size = UDim2.new(1, -84, 0, 32), BackgroundColor3 = PANEL, Text = "", PlaceholderText = "ابحث عن سكربت...",
    PlaceholderColor3 = DIM, TextColor3 = TEXT, Font = Enum.Font.GothamMedium, TextSize = 14, ClearTextOnFocus = false,
}, sPage)
corner(searchBox, 8)
local searchBtn = button(sPage, "بحث", UDim2.fromOffset(76, 32), UDim2.new(1, -76, 0, 0))
reg(function(c) searchBtn.BackgroundColor3 = c end)
local statusLbl = label(sPage, "", UDim2.new(1, 0, 0, 18), UDim2.fromOffset(2, 36), { TextSize = 12, TextColor3 = DIM })
local results = new("ScrollingFrame", {
    Size = UDim2.new(1, 0, 1, -58), Position = UDim2.fromOffset(0, 56), BackgroundColor3 = PANEL, BorderSizePixel = 0,
    ScrollBarThickness = 3, AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(),
}, sPage)
corner(results, 10)
new("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder, HorizontalAlignment = Enum.HorizontalAlignment.Center }, results)
new("UIPadding", { PaddingTop = UDim.new(0, 4) }, results)

local searching = false
local function doSearch()
    if searching then return end
    searching = true
    statusLbl.Text = "جاري البحث..."
    for _, c in ipairs(results:GetChildren()) do
        if c:IsA("Frame") then c:Destroy() end
    end
    local list = searchScripts(searchBox.Text)
    if not list then
        statusLbl.Text = "فشل الاتصال بالموقع"
        searching = false
        return
    end
    statusLbl.Text = "النتائج: " .. #list
    for i, s in ipairs(list) do
        local f = new("Frame", { Size = UDim2.new(1, -8, 0, 52), BackgroundColor3 = PANEL2, BorderSizePixel = 0, LayoutOrder = i }, results)
        corner(f, 8)
        label(f, tostring(s.title or "بدون عنوان"), UDim2.new(1, -78, 0, 22), UDim2.fromOffset(8, 4), {
            Font = Enum.Font.GothamBold, TextSize = 13, TextTruncate = Enum.TextTruncate.AtEnd,
        })
        local gname = (s.game and s.game.name) or (s.isUniversal and "Universal") or "?"
        label(f, gname .. (s.verified and "  ✔" or ""), UDim2.new(1, -78, 0, 18), UDim2.fromOffset(8, 28), {
            TextSize = 11, TextColor3 = DIM, TextTruncate = Enum.TextTruncate.AtEnd,
        })
        local run = button(f, "Run", UDim2.fromOffset(60, 32), UDim2.new(1, -66, 0, 10), Color3.fromRGB(50, 160, 90))
        run.MouseButton1Click:Connect(function()
            statusLbl.Text = "جاري التشغيل: " .. tostring(s.title)
            task.spawn(function()
                local code = getScriptCode(s)
                if not code then statusLbl.Text = "ما قدرت اجيب الكود" return end
                local fn, err = loadstring(code)
                if not fn then statusLbl.Text = "خطأ بالكود" return end
                local ok = pcall(fn)
                statusLbl.Text = ok and "تم التشغيل ✔" or "السكربت طلع فيه خطأ"
            end)
        end)
    end
    searching = false
end
searchBtn.MouseButton1Click:Connect(function() task.spawn(doSearch) end)
searchBox.FocusLost:Connect(function(enter) if enter then task.spawn(doSearch) end end)

-- ================= الاعدادات =================
local THEMES = {
    { "دماء", Color3.fromRGB(150, 0, 15) },
    { "زيتوني", Color3.fromRGB(110, 140, 40) },
    { "احمر", Color3.fromRGB(235, 35, 35) },
    { "ازرق", Color3.fromRGB(45, 125, 255) },
    { "قوس قزح", nil },
    { "قرمزي", Color3.fromRGB(220, 20, 70) },
}
local rainbow = false

local setFrame = new("Frame", {
    AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
    Size = UDim2.fromOffset(270, 210), BackgroundColor3 = BG, BorderSizePixel = 0, Visible = false,
}, gui)
corner(setFrame, 14)
local setStroke = new("UIStroke", { Thickness = 2, Color = accent }, setFrame)
reg(function(c) setStroke.Color = c end)
local setScale = new("UIScale", { Scale = 0 }, setFrame)
local setTitle = label(setFrame, "⚙️ الاعدادات - لون الواجهة", UDim2.new(1, -50, 0, 34), UDim2.fromOffset(12, 0), { Font = Enum.Font.GothamBold, TextSize = 14 })
local setClose = button(setFrame, "X", UDim2.fromOffset(26, 26), UDim2.new(1, -32, 0, 5), Color3.fromRGB(190, 50, 50))
drag(setTitle, setFrame)
local themeGrid = new("Frame", { Size = UDim2.new(1, -20, 1, -50), Position = UDim2.fromOffset(10, 40), BackgroundTransparency = 1 }, setFrame)
new("UIGridLayout", { CellSize = UDim2.new(0.5, -4, 0, 44), CellPadding = UDim2.fromOffset(6, 6) }, themeGrid)

for _, t in ipairs(THEMES) do
    local b = button(themeGrid, t[1], UDim2.new(), nil, t[2] or Color3.new(1, 1, 1))
    b.TextSize = 14
    if not t[2] then
        new("UIGradient", {
            Color = ColorSequence.new({
                ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 60, 60)), ColorSequenceKeypoint.new(0.25, Color3.fromRGB(255, 220, 50)),
                ColorSequenceKeypoint.new(0.5, Color3.fromRGB(60, 255, 100)), ColorSequenceKeypoint.new(0.75, Color3.fromRGB(60, 150, 255)),
                ColorSequenceKeypoint.new(1, Color3.fromRGB(200, 60, 255)),
            }),
        }, b)
    end
    b.MouseButton1Click:Connect(function()
        if t[2] then
            rainbow = false
            setAccent(t[2])
        else
            rainbow = true
        end
        tw(b, 0.12, { Size = UDim2.new(0.5, -10, 0, 38) })
        task.delay(0.12, function() tw(b, 0.15, { Size = UDim2.new(0.5, -4, 0, 44) }, Enum.EasingStyle.Back) end)
    end)
end

local setOpen = false
local function toggleSettings()
    setOpen = not setOpen
    if setOpen then
        setFrame.Visible = true
        setScale.Scale = 0
        tw(setScale, 0.4, { Scale = 1 }, Enum.EasingStyle.Back)
    else
        local t = tw(setScale, 0.25, { Scale = 0 }, Enum.EasingStyle.Back, Enum.EasingDirection.In)
        t.Completed:Connect(function() if not setOpen then setFrame.Visible = false end end)
    end
end
gearBtn.MouseButton1Click:Connect(toggleSettings)
setClose.MouseButton1Click:Connect(function() if setOpen then toggleSettings() end end)

-- ================= تصغير / اغلاق =================
local mini = button(gui, "XQ", UDim2.fromOffset(54, 54), UDim2.new(0, 14, 0.5, -27), Color3.fromRGB(10, 10, 12))
mini.Visible = false
mini.Font = Enum.Font.GothamBlack
mini.TextSize = 18
corner(mini, 27)
local miniStroke = new("UIStroke", { Thickness = 3, Color = accent }, mini)
reg(function(c) miniStroke.Color = c end)
drag(mini, mini)

local function openWindow()
    mini.Visible = false
    win.Visible = true
    winScale.Scale = 0
    tw(winScale, 0.55, { Scale = 1 }, Enum.EasingStyle.Back)
end
minBtn.MouseButton1Click:Connect(function()
    if setOpen then toggleSettings() end
    local t = tw(winScale, 0.3, { Scale = 0 }, Enum.EasingStyle.Back, Enum.EasingDirection.In)
    t.Completed:Connect(function()
        win.Visible = false
        mini.Visible = true
        mini.Size = UDim2.fromOffset(0, 0)
        tw(mini, 0.3, { Size = UDim2.fromOffset(54, 54) }, Enum.EasingStyle.Back)
    end)
end)
mini.MouseButton1Click:Connect(openWindow)

closeBtn.MouseButton1Click:Connect(function()
    cleanup()
    tw(setScale, 0.2, { Scale = 0 })
    local t = tw(winScale, 0.35, { Scale = 0 }, Enum.EasingStyle.Back, Enum.EasingDirection.In)
    t.Completed:Connect(function() gui:Destroy() end)
end)

-- ================= حلقة التحديث =================
local acc = 0
connect(RunService.Heartbeat, function(dt)
    local h = getHum()
    if speedOn and h then h.WalkSpeed = speedVal end

    if flyOn then
        local r = getRoot()
        if not (bv and bv.Parent and r and h) then
            stopFly()
            setFlyUI(false)
        else
            local cam = workspace.CurrentCamera
            local look = cam.CFrame.LookVector
            local flat = Vector3.new(look.X, 0, look.Z)
            local dir = h.MoveDirection
            local vel = dir * flySpeed
            if flat.Magnitude > 0.01 and dir.Magnitude > 0.1 then
                vel = vel + Vector3.new(0, look.Y * dir:Dot(flat.Unit) * flySpeed, 0)
            end
            vel = vel + Vector3.new(0, ((upHeld and 1 or 0) - (downHeld and 1 or 0)) * flySpeed, 0)
            bv.Velocity = vel
            if flat.Magnitude > 0.01 then
                bg.CFrame = CFrame.lookAt(r.Position, r.Position + flat)
            end
        end
    end

    if rainbow then setAccent(Color3.fromHSV((os.clock() * 0.25) % 1, 0.85, 1)) end

    acc = acc + dt
    if acc > 0.5 then
        acc = 0
        for p in pairs(kicked) do
            local c = p.Character
            if c and c.Parent then c.Parent = nil end
            hideListEntry(p, false)
        end
    end
end)

connect(lp.CharacterAdded, function()
    stopFly()
    setFlyUI(false)
    viewing = false
end)

-- ================= تشغيل =================
win.Visible = true
tw(winScale, 0.6, { Scale = 1 }, Enum.EasingStyle.Back)
showPage("Welcome")
task.delay(0.7, playWelcome)
task.spawn(doSearch)
