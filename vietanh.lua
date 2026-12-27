-- VietAnh Hub v25 | Thêm Auto Random Trái (thử quay liên tục) + Giữ luồng đảo/ESP/nhặt rương + Icon tròn VA
local P = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local WS = game:GetService("Workspace")
local HS = game:GetService("RunService")
local VU = game:GetService("VirtualUser")
local VIM = game:GetService("VirtualInputManager")
local UIS = game:GetService("UserInputService")

local LP = P.LocalPlayer
local Rem = RS:FindFirstChild("Remotes")
local CF = Rem and Rem:FindFirstChild("CommF_")

pcall(function()
	local pg = LP:FindFirstChild("PlayerGui")
	if pg and pg:FindFirstChild("VA_Debug") then pg.VA_Debug:Destroy() end
end)

local S = {
	Quest = false,
	FarmSelectedIsland = false,
	BringMob = true,
	AutoChest = false,
	AutoFruit = false,
	AutoRollFruit = false,
	EspMob = false,
	EspPlayer = false,
	EspFruit = true,
	Noclip = true,
	Buso = true,
	Obs = false,
	FlySpeed = 340,
	FarmHeight = 6.5,
	BringRadius = 240,
	SelectedIsland = nil,
}

pcall(function()
	LP.Idled:Connect(function()
		VU:CaptureController()
		VU:ClickButton2(Vector2.new())
	end)
end)

-- ═══ UI + ICON TRÒN VA ═══
local G = Instance.new("ScreenGui")
G.Name = "VietAnh_Hub"
G.ResetOnSpawn = false
pcall(function() G.Parent = game:GetService("CoreGui") end)
if not G.Parent then
	pcall(function() G.Parent = LP:WaitForChild("PlayerGui") end)
end

local cam = WS.CurrentCamera
local vp = cam and cam.ViewportSize or Vector2.new(1280, 720)
local w = math.clamp(math.floor(vp.X * 0.74), 350, 580)
local h = math.clamp(math.floor(vp.Y * 0.8), 260, 430)

local M = Instance.new("Frame")
M.Size = UDim2.new(0, w, 0, h)
M.Position = UDim2.new(0.5, -math.floor(w / 2), 0.5, -math.floor(h / 2))
M.BackgroundColor3 = Color3.fromRGB(18, 18, 22)
M.BorderSizePixel = 0; M.Active = true; M.Draggable = true; M.Parent = G
Instance.new("UICorner", M).CornerRadius = UDim.new(0, 8)

local TB = Instance.new("Frame")
TB.Size = UDim2.new(1, 0, 0, 34); TB.BackgroundColor3 = Color3.fromRGB(30, 30, 38)
TB.BorderSizePixel = 0; TB.Parent = M
Instance.new("UICorner", TB).CornerRadius = UDim.new(0, 8)

local TTL = Instance.new("TextLabel")
TTL.Size = UDim2.new(1, -195, 1, 0); TTL.Position = UDim2.new(0, 12, 0, 0)
TTL.BackgroundTransparency = 1; TTL.Text = "VietAnh Hub v25"
TTL.TextColor3 = Color3.fromRGB(230, 230, 240); TTL.Font = Enum.Font.GothamBold
TTL.TextSize = 14; TTL.TextXAlignment = Enum.TextXAlignment.Left; TTL.Parent = TB

local ST = Instance.new("TextLabel")
ST.Size = UDim2.new(0, 165, 1, 0); ST.Position = UDim2.new(1, -200, 0, 0)
ST.BackgroundTransparency = 1; ST.Text = "Chờ bật..."
ST.TextColor3 = Color3.fromRGB(120, 210, 255); ST.Font = Enum.Font.Gotham
ST.TextSize = 11; ST.TextXAlignment = Enum.TextXAlignment.Right; TTL.Parent = TB
ST.Parent = TB

local CB = Instance.new("TextButton")
CB.Size = UDim2.new(0, 28, 0, 28); CB.Position = UDim2.new(1, -32, 0, 3)
CB.BackgroundColor3 = Color3.fromRGB(200, 60, 60); CB.BorderSizePixel = 0
CB.Text = "X"; CB.TextColor3 = Color3.new(1, 1, 1); CB.Font = Enum.Font.GothamBold
CB.TextSize = 14; CB.Parent = TB
Instance.new("UICorner", CB).CornerRadius = UDim.new(0, 6)
CB.MouseButton1Click:Connect(function() M.Visible = false end)

local TabBar = Instance.new("ScrollingFrame")
TabBar.Size = UDim2.new(1, -12, 0, 30); TabBar.Position = UDim2.new(0, 6, 0, 36)
TabBar.BackgroundTransparency = 1; TabBar.ScrollBarThickness = 0
TabBar.CanvasSize = UDim2.new(0, 720, 0, 0); TabBar.Parent = M
local TabL = Instance.new("UIListLayout")
TabL.FillDirection = Enum.FillDirection.Horizontal; TabL.Padding = UDim.new(0, 4); TabL.Parent = TabBar

local Cont = Instance.new("Frame")
Cont.Size = UDim2.new(1, -12, 1, -78); Cont.Position = UDim2.new(0, 6, 0, 72)
Cont.BackgroundColor3 = Color3.fromRGB(24, 24, 30); Cont.BorderSizePixel = 0; Cont.Parent = M
Instance.new("UICorner", Cont).CornerRadius = UDim.new(0, 6)

local CS = Instance.new("ScrollingFrame")
CS.Size = UDim2.new(1, 0, 1, 0); CS.BackgroundTransparency = 1
CS.ScrollBarThickness = 4; CS.CanvasSize = UDim2.new(0, 0, 0, 0); CS.Parent = Cont

local Pages = {}
local function tab(name)
	local b = Instance.new("TextButton")
	b.Size = UDim2.new(0, 86, 0, 26); b.BackgroundColor3 = Color3.fromRGB(40, 40, 52)
	b.BorderSizePixel = 0; b.Text = name; b.TextColor3 = Color3.fromRGB(220, 220, 230)
	b.Font = Enum.Font.Gotham; b.TextSize = 11; b.Parent = TabBar
	Instance.new("UICorner", b).CornerRadius = UDim.new(0, 5)
	local p = Instance.new("Frame")
	p.Size = UDim2.new(1, -16, 0, 0); p.Position = UDim2.new(0, 8, 0, 8)
	p.BackgroundTransparency = 1; p.Visible = false; p.Parent = CS
	local l = Instance.new("UIListLayout"); l.Padding = UDim.new(0, 5); l.SortOrder = Enum.SortOrder.LayoutOrder; l.Parent = p
	Pages[name] = p
	b.MouseButton1Click:Connect(function()
		for n, pg in pairs(Pages) do pg.Visible = (n == name) end
		CS.CanvasSize = UDim2.new(0, 0, 0, p.Size.Y.Offset + 16)
	end)
	return p
end

local function toggle(p, txt, init, cb)
	local row = Instance.new("Frame"); row.Size = UDim2.new(1, 0, 0, 28); row.BackgroundTransparency = 1; row.Parent = p
	local l = Instance.new("TextLabel"); l.Size = UDim2.new(0.74, 0, 1, 0); l.BackgroundTransparency = 1
	l.Text = txt; l.TextColor3 = Color3.fromRGB(220, 220, 230); l.Font = Enum.Font.Gotham; l.TextSize = 12; l.TextXAlignment = Enum.TextXAlignment.Left; l.Parent = row
	local b = Instance.new("TextButton"); b.Size = UDim2.new(0, 48, 0, 22); b.Position = UDim2.new(1, -48, 0, 3)
	b.BackgroundColor3 = init and Color3.fromRGB(80, 200, 120) or Color3.fromRGB(60, 60, 72)
	b.BorderSizePixel = 0; b.Text = init and "BẬT" or "TẮT"; b.TextColor3 = Color3.new(1, 1, 1); b.Font = Enum.Font.GothamBold; b.TextSize = 11; b.Parent = row
	Instance.new("UICorner", b).CornerRadius = UDim.new(0, 5)
	local st = init
	b.MouseButton1Click:Connect(function()
		st = not st
		b.BackgroundColor3 = st and Color3.fromRGB(80, 200, 120) or Color3.fromRGB(60, 60, 72)
		b.Text = st and "BẬT" or "TẮT"
		cb(st)
	end)
end

local function btn(p, txt, cb)
	local b = Instance.new("TextButton"); b.Size = UDim2.new(1, 0, 0, 28); b.BackgroundColor3 = Color3.fromRGB(45, 45, 58)
	b.BorderSizePixel = 0; b.Text = txt; b.TextColor3 = Color3.fromRGB(220, 220, 230); b.Font = Enum.Font.Gotham; b.TextSize = 12; b.Parent = p
	Instance.new("UICorner", b).CornerRadius = UDim.new(0, 5)
	b.MouseButton1Click:Connect(cb)
end

local function slider(p, txt, mn, mx, init, cb)
	local row = Instance.new("Frame"); row.Size = UDim2.new(1, 0, 0, 40); row.BackgroundTransparency = 1; row.Parent = p
	local l = Instance.new("TextLabel"); l.Size = UDim2.new(1, 0, 0, 16); l.BackgroundTransparency = 1
	l.Text = txt .. ": " .. tostring(init); l.TextColor3 = Color3.fromRGB(220, 220, 230); l.Font = Enum.Font.Gotham; l.TextSize = 12; l.TextXAlignment = Enum.TextXAlignment.Left; l.Parent = row
	local bar = Instance.new("Frame"); bar.Size = UDim2.new(1, 0, 0, 8); bar.Position = UDim2.new(0, 0, 0, 22); bar.BackgroundColor3 = Color3.fromRGB(60, 60, 72); bar.BorderSizePixel = 0; bar.Parent = row
	Instance.new("UICorner", bar).CornerRadius = UDim.new(0, 4)
	local fill = Instance.new("Frame"); fill.Size = UDim2.new((init - mn) / (mx - mn), 0, 1, 0); fill.BackgroundColor3 = Color3.fromRGB(80, 180, 255); fill.BorderSizePixel = 0; fill.Parent = bar
	Instance.new("UICorner", fill).CornerRadius = UDim.new(0, 4)
	local drag = false
	bar.InputBegan:Connect(function(i) if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then drag = true end end)
	UIS.InputEnded:Connect(function(i) if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then drag = false end end)
	UIS.InputChanged:Connect(function(i)
		if drag and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then
			local rel = math.clamp((i.Position.X - bar.AbsolutePosition.X) / bar.AbsoluteSize.X, 0, 1)
			local v = math.floor(mn + (mx - mn) * rel)
			fill.Size = UDim2.new(rel, 0, 1, 0); l.Text = txt .. ": " .. tostring(v); cb(v)
		end
	end)
end

-- ═══ BẢNG ĐẢO & NPC ═══
local Islands = {
	{"Đảo Khởi Đầu", 1, 9, {"bandit", "bang cuop", "băng cướp", "son tac"}, "BanditQuest1", 1, Vector3.new(1059, 16, 1546), Vector3.new(1145, 17, 1630)},
	{"Đảo Khỉ", 10, 29, {"monkey", "gorilla", "khi", "khỉ", "dot", "đột"}, "JungleQuest", 1, Vector3.new(-1598, 37, 153), Vector3.new(-1448, 67, 11)},
	{"Đảo Hải Tặc", 30, 59, {"pirate", "brute", "hai tac", "hải tặc", "con do", "côn đồ"}, "BuggyQuest1", 1, Vector3.new(-1141, 4, 3831), Vector3.new(-1140, 14, 4322)},
	{"Sa Mạc", 60, 89, {"desert", "sa mac", "sa mạc", "si quan", "sĩ quan"}, "DesertQuest", 1, Vector3.new(894, 6, 4392), Vector3.new(924, 6, 4481)},
	{"Đảo Tuyết", 90, 119, {"snow", "snowman", "tuyet", "tuyết", "nguoi tuyet"}, "SnowQuest", 1, Vector3.new(1389, 88, -1298), Vector3.new(1354, 87, -1393)},
	{"Tổng Bộ Hải Quân", 120, 149, {"chief", "marine", "hai quan", "hải quân"}, "MarineQuest2", 1, Vector3.new(-5039, 27, 4324), Vector3.new(-4881, 22, 4273)},
	{"Đảo Trên Trời", 150, 189, {"sky", "dark master", "tren troi", "trên trời"}, "SkyQuest", 1, Vector3.new(-4839, 717, -2619), Vector3.new(-4953, 295, -2899)},
	{"Nhà Tù", 190, 249, {"prisoner", "tu nhan", "tù nhân"}, "PrisonerQuest", 1, Vector3.new(5308, 1, 475), Vector3.new(5098, 0, 474)},
	{"Đấu Trường", 250, 299, {"toga", "gladiator", "dau truong"}, "ColosseumQuest", 1, Vector3.new(-1580, 6, -2982), Vector3.new(-1820, 51, -2740)},
	{"Làng Magma", 300, 374, {"military", "magma"}, "MagmaQuest", 1, Vector3.new(-5313, 10, 8515), Vector3.new(-5411, 11, 8454)},
	{"Đảo Người Cá", 375, 449, {"fishman", "nguoi ca"}, "FishmanQuest", 1, Vector3.new(61122, 18, 1569), Vector3.new(60878, 18, 1509)},
	{"Thượng Tầng Trời", 450, 624, {"god", "shanda", "royal"}, "SkyExp1Quest", 1, Vector3.new(-4721, 843, -1949), Vector3.new(-7678, 5566, -497)},
	{"Thành Phố Nước", 625, 699, {"galley", "fountain"}, "FountainQuest", 1, Vector3.new(5259, 37, 4050), Vector3.new(5551, 78, 3930)},
	{"Vương Quốc Hoa Hồng (Sea 2)", 700, 774, {"raider", "mercenary"}, "Area1Quest", 1, Vector3.new(-427, 73, 1836), Vector3.new(-685, 73, 2475)},
	{"Tàu Cướp Biển (Sea 2)", 775, 874, {"swan", "factory"}, "Area2Quest", 1, Vector3.new(638, 73, 918), Vector3.new(1050, 120, 1250)},
	{"Cảng Hải Tặc (Sea 3)", 1500, 9999, {"pirate million", "pistol"}, "PiratePortQuest", 1, Vector3.new(-290, 44, 5580), Vector3.new(-340, 44, 5950)},
}
S.SelectedIsland = Islands[4]

local function root() local c = LP.Character; return c and c:FindFirstChild("HumanoidRootPart") end
local function hum() local c = LP.Character; return c and c:FindFirstChildOfClass("Humanoid") end
local function lvl()
	local ok, v = pcall(function() return LP.Data.Level.Value end)
	if ok and v then return v end
	local ls = LP:FindFirstChild("leaderstats")
	return (ls and ls:FindFirstChild("Level") and ls.Level.Value) or 1
end
local function islandForLevel(l)
	for _, info in ipairs(Islands) do
		if l >= info[2] and l <= info[3] then return info end
	end
	return Islands[#Islands]
end

-- ═══ BAY DỨT ĐIỂM ═══
local DesiredPos, LookAtPos, FlyEnabled = nil, nil, false

local function ensureHover()
	local r = root(); if not r then return end
	if not r:FindFirstChild("VA_Hover") then
		local bv = Instance.new("BodyVelocity")
		bv.Name = "VA_Hover"; bv.MaxForce = Vector3.new(1e6, 1e6, 1e6); bv.Velocity = Vector3.zero; bv.Parent = r
	end
end

local function stopFly()
	FlyEnabled = false; DesiredPos = nil; LookAtPos = nil
	local r = root()
	if r and r:FindFirstChild("VA_Hover") then r.VA_Hover:Destroy() end
	local h = hum(); if h then h.PlatformStand = false end
end

HS.Heartbeat:Connect(function(dt)
	local r, h = root(), hum()
	if not r or not h then return end
	if FlyEnabled and DesiredPos then
		ensureHover()
		local cur = r.Position
		local delta = DesiredPos - cur
		local dist = delta.Magnitude
		local nextPos = dist > 4 and (cur + delta.Unit * math.min(dist, S.FlySpeed * math.min(dt, 0.05))) or DesiredPos
		r.AssemblyLinearVelocity = Vector3.zero
		r.CFrame = CFrame.lookAt(nextPos, LookAtPos or DesiredPos)
		if S.Noclip then
			local c = LP.Character
			if c then for _, p in ipairs(c:GetDescendants()) do if p:IsA("BasePart") then p.CanCollide = false end end end
		end
	elseif r:FindFirstChild("VA_Hover") then
		stopFly()
	end
end)

-- ═══ ESP ═══
local function clearEsp(obj)
	if obj:FindFirstChild("VA_HL") then obj.VA_HL:Destroy() end
	if obj:FindFirstChild("VA_Tag") then obj.VA_Tag:Destroy() end
end

local function applyEsp(model, text, color)
	local adornee = model.PrimaryPart or model:FindFirstChild("HumanoidRootPart") or model:FindFirstChild("Handle")
	if not adornee then return end
	if not model:FindFirstChild("VA_HL") then
		local hl = Instance.new("Highlight")
		hl.Name = "VA_HL"; hl.FillColor = color; hl.OutlineColor = Color3.new(1, 1, 1); hl.FillTransparency = 0.65; hl.Parent = model
	end
	if not model:FindFirstChild("VA_Tag") then
		local bg = Instance.new("BillboardGui")
		bg.Name = "VA_Tag"; bg.Size = UDim2.new(0, 140, 0, 22); bg.StudsOffset = Vector3.new(0, 3, 0); bg.AlwaysOnTop = true; bg.Parent = model
		local tl = Instance.new("TextLabel", bg); tl.Size = UDim2.new(1, 0, 1, 0); tl.BackgroundTransparency = 1; tl.TextColor3 = color; tl.Font = Enum.Font.GothamBold; tl.TextSize = 11
	end
	local r = root()
	if r and model.VA_Tag:FindFirstChildOfClass("TextLabel") then
		model.VA_Tag.TextLabel.Text = text .. " [" .. math.floor((adornee.Position - r.Position).Magnitude) .. "m]"
	end
end

task.spawn(function()
	while task.wait(0.6) do
		pcall(function()
			local ef = WS:FindFirstChild("Enemies")
			if ef then
				for _, m in ipairs(ef:GetChildren()) do
					if m:IsA("Model") then
						if S.EspMob then applyEsp(m, m.Name, Color3.fromRGB(255, 90, 90)) else clearEsp(m) end
					end
				end
			end
			for _, pl in ipairs(P:GetPlayers()) do
				if pl ~= LP and pl.Character then
					if S.EspPlayer then applyEsp(pl.Character, pl.Name, Color3.fromRGB(90, 200, 255)) else clearEsp(pl.Character) end
				end
			end
			for _, obj in ipairs(WS:GetChildren()) do
				if obj:IsA("Tool") and obj:FindFirstChild("Handle") then
					if S.EspFruit then applyEsp(obj, "Fruit: " .. obj.Name, Color3.fromRGB(255, 220, 70)) else clearEsp(obj) end
				end
			end
		end)
	end
end)

-- ═══ QUAY TRÁI (AUTO ROLL) ═══
local function rollFruitOnce()
	if not CF then return end
	pcall(function() CF:InvokeServer("Cousin", "Buy") end)
	pcall(function() CF:InvokeServer("Cousin", "Check") end)
end

task.spawn(function()
	while task.wait(4) do
		if S.AutoRollFruit then
			rollFruitOnce()
		end
	end
end)

-- ═══ NHẶT TRÁI & RƯƠNG ═══
local function findFruit()
	for _, obj in ipairs(WS:GetChildren()) do
		if obj:IsA("Tool") and obj:FindFirstChild("Handle") then return obj.Handle end
	end
	return nil
end

local function findChest()
	local best, bestD = nil, math.huge
	local r = root(); if not r then return nil end
	for _, obj in ipairs(WS:GetDescendants()) do
		if obj:IsA("BasePart") and obj.Name:lower():find("chest") and obj.Transparency < 1 then
			local d = (obj.Position - r.Position).Magnitude
			if d < bestD then best, bestD = obj, d end
		end
	end
	return best
end

-- ═══ QUÁI + GOM + ĐÁNH ═══
local function matchKeys(name, keys)
	local n = name:lower()
	for _, k in ipairs(keys) do
		if n:find(k, 1, true) then return true end
	end
	return false
end

local function collectIslandMobs(keys, mobPos)
	local out = {}
	local folder = WS:FindFirstChild("Enemies")
	if not folder then return out end
	for _, m in ipairs(folder:GetChildren()) do
		if m:IsA("Model") and matchKeys(m.Name, keys) then
			local h = m:FindFirstChildOfClass("Humanoid")
			local mr = m:FindFirstChild("HumanoidRootPart")
			if h and mr and h.Health > 0 and (mr.Position - mobPos).Magnitude <= 550 then
				table.insert(out, m)
			end
		end
	end
	return out
end

local function bringMobs(mobs, center)
	if not S.BringMob then return end
	for _, m in ipairs(mobs) do
		local mr = m:FindFirstChild("HumanoidRootPart")
		local mh = m:FindFirstChildOfClass("Humanoid")
		if mr and mh and mh.Health > 0 and (mr.Position - center).Magnitude <= S.BringRadius then
			pcall(function()
				mr.CanCollide = false; mr.AssemblyLinearVelocity = Vector3.zero
				mr.CFrame = CFrame.new(center + Vector3.new(math.random(-2, 2), 0, math.random(-2, 2)))
			end)
		end
	end
end

local lastBuso = 0
local function ensureBuso()
	if not S.Buso or tick() - lastBuso < 12 then return end
	lastBuso = tick()
	if CF then pcall(function() CF:InvokeServer("Buso") end) end
end

local function equipWeapon()
	local c = LP.Character; local h = hum()
	if not c or not h then return nil end
	local cur = c:FindFirstChildOfClass("Tool")
	if cur then return cur end
	local bp = LP:FindFirstChild("Backpack"); if not bp then return nil end
	for _, t in ipairs(bp:GetChildren()) do
		if t:IsA("Tool") and (t.ToolTip == "Melee" or t.Name:lower():find("combat") or t.Name:lower():find("vo") or t.Name:lower():find("võ")) then
			pcall(function() h:EquipTool(t) end); return t
		end
	end
	local anyT = bp:FindFirstChildOfClass("Tool")
	if anyT then pcall(function() h:EquipTool(anyT) end) end
	return anyT
end

local function triggerPromptsNear(pos)
	for _, obj in ipairs(WS:GetDescendants()) do
		if obj:IsA("ProximityPrompt") and obj.Parent and obj.Parent:IsA("BasePart") then
			if (obj.Parent.Position - pos).Magnitude <= 28 then
				pcall(function() fireproximityprompt(obj) end)
			end
		end
	end
end

local function hasQuestGui()
	local ok, vis = pcall(function()
		local pg = LP:FindFirstChild("PlayerGui")
		local q = pg and pg:FindFirstChild("Main") and pg.Main:FindFirstChild("Quest")
		return q and q.Visible == true
	end)
	return ok and vis
end

local lastQuestTry = 0
local function runIslandFarm(info, lockSelected)
	local r = root(); if not r then return end
	local name, _, _, keys, qName, qId, npcPos, mobPos =
		info[1], info[2], info[3], info[4], info[5], info[6], info[7], info[8]

	FlyEnabled = true
	if not hasQuestGui() then
		if (r.Position - npcPos).Magnitude > 18 then
			ST.Text = "NPC: " .. name
			DesiredPos = npcPos + Vector3.new(0, 5, 0); LookAtPos = npcPos
			return
		end
		DesiredPos = npcPos + Vector3.new(0, 4, 0); LookAtPos = npcPos
		if tick() - lastQuestTry > 1.4 then
			lastQuestTry = tick()
			if CF then pcall(function() CF:InvokeServer("StartQuest", qName, qId) end) end
			triggerPromptsNear(npcPos)
			task.wait(0.35)
		end
		if not lockSelected then return end
	end

	local mobs = collectIslandMobs(keys, mobPos)
	if #mobs > 0 then
		local anchor = mobs[1]:FindFirstChild("HumanoidRootPart")
		if anchor then
			ST.Text = "ĐÁNH " .. #mobs .. " | " .. name
			bringMobs(mobs, anchor.Position)
			DesiredPos = anchor.Position + Vector3.new(0, S.FarmHeight, 0); LookAtPos = anchor.Position
			ensureBuso()
			local tool = equipWeapon()
			if tool then pcall(function() tool:Activate() end) end
			pcall(function()
				VU:CaptureController(); VU:Button1Down(Vector2.new(0, 0)); task.wait(0.02); VU:Button1Up(Vector2.new(0, 0))
			end)
		end
	else
		ST.Text = "BAY: " .. name
		DesiredPos = mobPos + Vector3.new(0, 14, 0); LookAtPos = mobPos
	end
end

-- ═══ VÒNG LẶP CHÍNH ═══
task.spawn(function()
	while task.wait(0.14) do
		pcall(function()
			local r = root(); if not r then return end

			if S.AutoFruit then
				local fh = findFruit()
				if fh then
					FlyEnabled = true; ST.Text = "NHẶT TRÁI"
					DesiredPos = fh.Position + Vector3.new(0, 2, 0); LookAtPos = fh.Position
					return
				end
			end

			if S.Quest then
				runIslandFarm(islandForLevel(lvl()), false)
			elseif S.FarmSelectedIsland and S.SelectedIsland then
				runIslandFarm(S.SelectedIsland, true)
			elseif S.AutoChest then
				local ch = findChest()
				if ch then
					FlyEnabled = true; ST.Text = "NHẶT RƯƠNG"
					DesiredPos = ch.Position + Vector3.new(0, 2, 0); LookAtPos = ch.Position
				else
					ST.Text = "Hết rương"
				end
			else
				stopFly()
				ST.Text = "Tắt"
			end
		end)
	end
end)

task.spawn(function()
	while task.wait(2.5) do
		if S.Obs then
			pcall(function()
				VIM:SendKeyEvent(true, Enum.KeyCode.E, false, game); task.wait(0.05); VIM:SendKeyEvent(false, Enum.KeyCode.E, false, game)
			end)
		end
	end
end)

-- ═══ GẮN UI ═══
local FP = tab("Nông Trại")
toggle(FP, "Farm theo đảo đang chọn (Khóa đảo)", false, function(v)
	S.FarmSelectedIsland = v
	if v then S.Quest = false end
	if not S.Quest and not S.FarmSelectedIsland and not S.AutoChest then stopFly() end
end)
toggle(FP, "Tự động làm nhiệm vụ (Đúng Lv)", false, function(v)
	S.Quest = v
	if v then S.FarmSelectedIsland = false end
	if not S.Quest and not S.FarmSelectedIsland and not S.AutoChest then stopFly() end
end)
toggle(FP, "Tự động nhặt rương", false, function(v) S.AutoChest = v end)
toggle(FP, "Tự động nhặt trái", true, function(v) S.AutoFruit = v end)
toggle(FP, "Gom quái về 1 điểm", true, function(v) S.BringMob = v end)
slider(FP, "Độ cao bay trên đầu", 4, 14, 6.5, function(v) S.FarmHeight = v end)
slider(FP, "Bán kính gom quái", 80, 350, 240, function(v) S.BringRadius = v end)

local FR = tab("Trái")
toggle(FR, "Tự động quay trái (thử liên tục)", false, function(v) S.AutoRollFruit = v end)
btn(FR, "Quay trái 1 lần ngay", function() rollFruitOnce(); ST.Text = "Đã gửi quay trái" end)

local IP = tab("Đảo")
local selectedLabel = Instance.new("TextLabel")
selectedLabel.Size = UDim2.new(1, 0, 0, 24); selectedLabel.BackgroundTransparency = 1
selectedLabel.Text = "Đang chọn: " .. S.SelectedIsland[1]; selectedLabel.TextColor3 = Color3.fromRGB(120, 210, 255)
selectedLabel.Font = Enum.Font.GothamBold; selectedLabel.TextSize = 12; selectedLabel.TextXAlignment = Enum.TextXAlignment.Left; selectedLabel.Parent = IP
btn(IP, "Bay tới NPC đảo đang chọn", function()
	if S.SelectedIsland then
		S.Quest = false; S.FarmSelectedIsland = false; FlyEnabled = true
		DesiredPos = S.SelectedIsland[7] + Vector3.new(0, 4, 0); LookAtPos = S.SelectedIsland[7]
		ST.Text = "NPC: " .. S.SelectedIsland[1]
	end
end)
for _, info in ipairs(Islands) do
	btn(IP, info[1] .. " (Lv " .. info[2] .. "-" .. info[3] .. ")", function()
		S.SelectedIsland = info; selectedLabel.Text = "Đang chọn: " .. info[1]
	end)
end

local EP = tab("ESP")
toggle(EP, "ESP Trái ác quỷ", true, function(v) S.EspFruit = v end)
toggle(EP, "ESP Quái", false, function(v) S.EspMob = v end)
toggle(EP, "ESP Người chơi", false, function(v) S.EspPlayer = v end)

local HP = tab("Haki")
toggle(HP, "Tự bật Buso", true, function(v) S.Buso = v end)
toggle(HP, "Tự bật Quan sát", false, function(v) S.Obs = v end)

local MP = tab("Khác")
toggle(MP, "Xuyên Tường", true, function(v) S.Noclip = v end)
slider(MP, "Tốc độ bay", 180, 450, 340, function(v) S.FlySpeed = v end)
btn(MP, "Dừng bay ngay", function() S.Quest = false; S.FarmSelectedIsland = false; S.AutoChest = false; stopFly() end)

for _, pg in pairs(Pages) do
	local total = 0
	for _, c in ipairs(pg:GetChildren()) do if c:IsA("GuiObject") then total = total + c.Size.Y.Offset + 5 end end
	pg.Size = UDim2.new(1, -16, 0, total)
end
Pages["Nông Trại"].Visible = true
CS.CanvasSize = UDim2.new(0, 0, 0, Pages["Nông Trại"].Size.Y.Offset + 16)

local OB = Instance.new("TextButton")
OB.Size = UDim2.new(0, 50, 0, 50); OB.Position = UDim2.new(0, 10, 0.5, -25)
OB.BackgroundColor3 = Color3.fromRGB(30, 30, 38); OB.BorderSizePixel = 0
OB.Text = "VA"; OB.TextColor3 = Color3.fromRGB(80, 180, 255)
OB.Font = Enum.Font.GothamBold; OB.TextSize = 16; OB.Parent = G
Instance.new("UICorner", OB).CornerRadius = UDim.new(0, 25)
OB.MouseButton1Click:Connect(function() M.Visible = not M.Visible end)

print("[VietAnh Hub v25] loaded OK")
