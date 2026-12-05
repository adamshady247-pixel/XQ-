-- Exact F3X Empty Decal Map + Spinning Black Banner + Scatter + Kill All + Avatar All
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TextChatService = game:GetService("TextChatService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local lp = Players.LocalPlayer
local playerGui = lp:WaitForChild("PlayerGui")

local DECAL_ID = "rbxassetid://114938976896193"
local TARGET_AVATAR_USER = "hauy577"
local BANNER_TEXT = "Spend your time here, the original game is ruined!"

for _, name in ipairs({ "CustomF3XHubGui", "RuinedBannerGui" }) do
	local old = playerGui:FindFirstChild(name)
	if old then old:Destroy() end
end

local scatterActive = false
local scatteredItems = {}
local customMapFolder = nil

local function sendChatMessage(msg)
	if not msg or msg == "" then return end
	if TextChatService.ChatVersion == Enum.ChatVersion.TextChatService then
		local channels = TextChatService:FindFirstChild("TextChannels")
		local general = channels and (channels:FindFirstChild("RBXGeneral") or channels:FindFirstChild("General"))
		if general and general.SendAsync then
			pcall(function()
				general:SendAsync(msg)
			end)
			return
		end
	end
	local legacyEvent = ReplicatedStorage:FindFirstChild("DefaultChatSystemChatEvents")
	local sayMsg = legacyEvent and legacyEvent:FindFirstChild("SayMessageRequest")
	if sayMsg then
		pcall(function()
			sayMsg:FireServer(msg, "All")
		end)
	end
end

local function getF3XSyncRemote()
	local tool = lp.Backpack:FindFirstChildWhichIsA("Tool", true)
		or (lp.Character and lp.Character:FindFirstChildWhichIsA("Tool", true))
	if tool then
		for _, desc in ipairs(tool:GetDescendants()) do
			if desc:IsA("RemoteFunction") and desc.Name == "SyncAPI" then
				return desc
			end
		end
	end
	for _, desc in ipairs(ReplicatedStorage:GetDescendants()) do
		if desc:IsA("RemoteFunction") and desc.Name == "SyncAPI" then
			return desc
		end
	end
	return nil
end

local function attachDecalToAllFaces(part)
	local faces = {
		Enum.NormalId.Front,
		Enum.NormalId.Back,
		Enum.NormalId.Top,
		Enum.NormalId.Bottom,
		Enum.NormalId.Left,
		Enum.NormalId.Right,
	}
	for _, face in ipairs(faces) do
		local decal = Instance.new("Decal")
		decal.Name = "CustomDecal_114938976896193"
		decal.Texture = DECAL_ID
		decal.Face = face
		decal.Parent = part
	end
end

local function f3xCreatePart(syncRemote, shape, cf, parent)
	local ok, part = pcall(function()
		return syncRemote:InvokeServer("CreatePart", shape or "Normal", cf, parent or workspace)
	end)
	if ok and typeof(part) == "Instance" and part:IsA("BasePart") then
		return part
	end
	return nil
end

local function f3xConfigureDecalPart(syncRemote, part, size, cf)
	if not part then return end
	pcall(function()
		syncRemote:InvokeServer("SyncResize", { { Part = part, Size = size, CFrame = cf } })
	end)
	for _, face in ipairs({
		Enum.NormalId.Front,
		Enum.NormalId.Back,
		Enum.NormalId.Top,
		Enum.NormalId.Bottom,
		Enum.NormalId.Left,
		Enum.NormalId.Right,
	}) do
		pcall(function()
			syncRemote:InvokeServer("CreateAssets", { { Part = part, AssetType = "Decal", Texture = DECAL_ID, Face = face } })
		end)
	end
end

local function f3xRemoveParts(syncRemote, partsList)
	if not syncRemote or #partsList == 0 then return end
	local ok = pcall(function()
		syncRemote:InvokeServer("Remove", partsList)
	end)
	if not ok then
		local wrapped = {}
		for _, p in ipairs(partsList) do
			table.insert(wrapped, { Part = p })
		end
		pcall(function()
			syncRemote:InvokeServer("Remove", wrapped)
		end)
	end
end

local function showSpinningBlackBanner()
	local oldBanner = playerGui:FindFirstChild("RuinedBannerGui")
	if oldBanner then oldBanner:Destroy() end

	local bGui = Instance.new("ScreenGui")
	bGui.Name = "RuinedBannerGui"
	bGui.ResetOnSpawn = false
	bGui.IgnoreGuiInset = true
	bGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	bGui.Parent = playerGui

	local holder = Instance.new("Frame")
	holder.Size = UDim2.new(0, 440, 0, 74)
	holder.Position = UDim2.new(0.5, -220, 0.22, 0)
	holder.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
	holder.BorderSizePixel = 0
	holder.ZIndex = 30
	holder.Parent = bGui

	Instance.new("UICorner", holder).CornerRadius = UDim.new(0, 12)
	local stroke = Instance.new("UIStroke", holder)
	stroke.Thickness = 2
	stroke.Color = Color3.fromRGB(220, 35, 35)

	local label = Instance.new("TextLabel")
	label.Size = UDim2.new(1, -16, 1, -10)
	label.Position = UDim2.new(0, 8, 0, 5)
	label.BackgroundTransparency = 1
	label.Text = BANNER_TEXT
	label.TextColor3 = Color3.fromRGB(255, 255, 255)
	label.Font = Enum.Font.GothamBlack
	label.TextSize = 15
	label.TextWrapped = true
	label.ZIndex = 31
	label.Parent = holder

	task.spawn(function()
		local angle = 0
		while bGui and bGui.Parent and holder and holder.Parent do
			angle = (angle + 1.8) % 360
			holder.Rotation = angle
			local t = os.clock() * 1.4
			holder.Position = UDim2.new(0.5, -220 + math.cos(t) * 45, 0.24, math.sin(t * 1.3) * 28)
			task.wait(0.02)
		end
	end)
end

-- 1) انشاء المكان (يحذف الخريطة الأصلية ويسوي خريطة فاضية فيها فقط بلوكات عشوائية بالملصق + العبارة)
local function createEmptyDecalPlace()
	showSpinningBlackBanner()

	local syncRemote = getF3XSyncRemote()
	local partsToRemove = {}
	for _, obj in ipairs(workspace:GetDescendants()) do
		if obj:IsA("BasePart") and not obj:IsDescendantOf(lp.Character or workspace) then
			local isPlrPart = false
			for _, p in ipairs(Players:GetPlayers()) do
				if p.Character and obj:IsDescendantOf(p.Character) then
					isPlrPart = true
					break
				end
			end
			if not isPlrPart then
				table.insert(partsToRemove, obj)
			end
		end
	end

	if syncRemote and #partsToRemove > 0 then
		f3xRemoveParts(syncRemote, partsToRemove)
	else
		for _, p in ipairs(partsToRemove) do
			pcall(function()
				p:Destroy()
			end)
		end
	end

	if customMapFolder and customMapFolder.Parent then
		customMapFolder:Destroy()
	end
	customMapFolder = Instance.new("Folder")
	customMapFolder.Name = "EmptyDecalMap"
	customMapFolder.Parent = workspace

	for i = 1, 24 do
		local sz = Vector3.new(math.random(7, 15), math.random(5, 13), math.random(7, 15))
		local cf = CFrame.new(
			math.random(-70, 70),
			math.random(2, 30),
			math.random(-70, 70)
		)

		local blk = Instance.new("Part")
		blk.Name = "DecalRandomBlock_" .. i
		blk.Size = sz
		blk.CFrame = cf
		blk.Anchored = true
		blk.CanCollide = true
		blk.Color = Color3.fromRGB(25, 25, 25)
		blk.Parent = customMapFolder
		attachDecalToAllFaces(blk)

		if syncRemote then
			local fPart = f3xCreatePart(syncRemote, "Normal", cf, customMapFolder)
			if fPart then
				f3xConfigureDecalPart(syncRemote, fPart, sz, cf)
			end
		end
	end
end

-- 2) تناثر الصور
local function clearScatteredItems()
	for _, item in ipairs(scatteredItems) do
		if item.part and item.part.Parent then
			item.part:Destroy()
		end
	end
	table.clear(scatteredItems)
end

local function spawnScatterDecalPart(pos)
	local p = Instance.new("Part")
	p.Name = "ScatteredDecalProjectile"
	p.Size = Vector3.new(4.2, 4.2, 4.2)
	p.Shape = Enum.PartType.Block
	p.Color = Color3.fromRGB(25, 25, 25)
	p.Material = Enum.Material.SmoothPlastic
	p.Anchored = false
	p.CanCollide = false
	p.Massless = true
	p.CFrame = CFrame.new(pos)
	p.Parent = workspace

	attachDecalToAllFaces(p)

	local bv = Instance.new("BodyVelocity")
	bv.MaxForce = Vector3.new(1e5, 1e5, 1e5)
	bv.Velocity = Vector3.zero
	bv.Parent = p

	p.Touched:Connect(function(hit)
		if not scatterActive or not hit or not hit.Parent then return end
		local targetPlr = Players:GetPlayerFromCharacter(hit.Parent)
		if targetPlr and targetPlr ~= lp then
			local tHum = hit.Parent:FindFirstChildOfClass("Humanoid")
			local tRoot = hit.Parent:FindFirstChild("HumanoidRootPart")
			if tHum and tHum.Health > 0 then
				pcall(function()
					tHum:TakeDamage(18)
				end)
				if tHum.Health <= 22 then
					pcall(function()
						tHum.Health = 0
					end)
				end
			end
			if tRoot then
				pcall(function()
					tRoot.AssemblyLinearVelocity = Vector3.new(0, 55, 0)
				end)
			end
		end
	end)

	table.insert(scatteredItems, { part = p, bv = bv, lastHit = 0 })
end

local function toggleScatterDecals()
	scatterActive = not scatterActive
	if not scatterActive then
		clearScatteredItems()
		return
	end

	for _, plr in ipairs(Players:GetPlayers()) do
		if plr.Character then
			local tRoot = plr.Character:FindFirstChild("HumanoidRootPart")
			local basePos = tRoot and tRoot.Position or Vector3.new(0, 10, 0)
			for _ = 1, 7 do
				spawnScatterDecalPart(basePos + Vector3.new(
					math.random(-12, 12),
					math.random(2, 10),
					math.random(-12, 12)
				))
			end
		end
	end
end

RunService.Heartbeat:Connect(function(dt)
	if not scatterActive then return end

	for i = #scatteredItems, 1, -1 do
		local entry = scatteredItems[i]
		local part = entry.part
		local bv = entry.bv
		if not part or not part.Parent or not bv or not bv.Parent then
			table.remove(scatteredItems, i)
		else
			local nearestRoot, nearestHum, bestDist = nil, nil, math.huge
			for _, plr in ipairs(Players:GetPlayers()) do
				if plr ~= lp and plr.Character then
					local tRoot = plr.Character:FindFirstChild("HumanoidRootPart")
					local tHum = plr.Character:FindFirstChildOfClass("Humanoid")
					if tRoot and tHum and tHum.Health > 0 then
						local d = (tRoot.Position - part.Position).Magnitude
						if d < bestDist then
							bestDist = d
							nearestRoot = tRoot
							nearestHum = tHum
						end
					end
				end
			end

			if nearestRoot then
				local toTarget = nearestRoot.Position - part.Position
				local dir = toTarget.Magnitude > 0.1 and toTarget.Unit or Vector3.zero
				bv.Velocity = dir * 48
				part.CFrame = part.CFrame * CFrame.Angles(dt * 4, dt * 6, 0)

				if bestDist <= 5.5 and nearestHum and (os.clock() - entry.lastHit >= 0.45) then
					entry.lastHit = os.clock()
					pcall(function()
						nearestHum:TakeDamage(20)
					end)
					if nearestHum.Health <= 20 then
						pcall(function()
							nearestHum.Health = 0
						end)
					end
				end
			else
				bv.Velocity = Vector3.zero
			end
		end
	end
end)

-- ====================== UI ======================
local gui = Instance.new("ScreenGui")
gui.Name = "CustomF3XHubGui"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = playerGui

local mainFrame = Instance.new("Frame")
mainFrame.Size = UDim2.new(0, 220, 0, 228)
mainFrame.Position = UDim2.new(0, 18, 0.28, 0)
mainFrame.BackgroundColor3 = Color3.fromRGB(14, 14, 16)
mainFrame.BorderSizePixel = 0
mainFrame.Active = true
mainFrame.Draggable = true
mainFrame.Parent = gui

Instance.new("UICorner", mainFrame).CornerRadius = UDim.new(0, 12)
local stroke = Instance.new("UIStroke", mainFrame)
stroke.Thickness = 2
stroke.Color = Color3.fromRGB(220, 40, 40)

local title = Instance.new("TextLabel")
title.Size = UDim2.new(1, -16, 0, 32)
title.Position = UDim2.new(0, 8, 0, 6)
title.BackgroundTransparency = 1
title.Text = "F3X & ADMIN PANEL"
title.TextColor3 = Color3.fromRGB(255, 255, 255)
title.Font = Enum.Font.GothamBlack
title.TextSize = 14
title.Parent = mainFrame

local function makeActionBtn(text, yPos, onClick)
	local btn = Instance.new("TextButton")
	btn.Size = UDim2.new(1, -24, 0, 38)
	btn.Position = UDim2.new(0, 12, 0, yPos)
	btn.BackgroundColor3 = Color3.fromRGB(26, 26, 30)
	btn.Text = text
	btn.TextColor3 = Color3.fromRGB(255, 255, 255)
	btn.Font = Enum.Font.GothamBold
	btn.TextSize = 13
	btn.AutoButtonColor = false
	btn.Parent = mainFrame

	Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 8)
	local bStroke = Instance.new("UIStroke", btn)
	bStroke.Thickness = 1.2
	bStroke.Color = Color3.fromRGB(140, 30, 30)

	btn.MouseButton1Click:Connect(function()
		onClick(btn)
	end)
	return btn
end

makeActionBtn("انشاء المكان", 44, function()
	createEmptyDecalPlace()
end)

makeActionBtn("تناثر الصور", 88, function(b)
	toggleScatterDecals()
	b.Text = scatterActive and "تناثر الصور • ON" or "تناثر الصور"
end)

makeActionBtn("kill all", 132, function()
	sendChatMessage(";kill all")
end)

makeActionBtn("Avatar all", 176, function()
	sendChatMessage(";morph all " .. TARGET_AVATAR_USER)
end)
