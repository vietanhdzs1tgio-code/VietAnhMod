-- VietAnh Hub v16 | Sửa lỗi đánh không mất máu + Căn hitbox + Icon tròn VA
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

local S = {
	Quest = false, Attack = false, Chest = false, Fruit = false,
	BringMob = false, -- Mặc định TẮT để tránh làm quái lệch hitbox; bật khi cần gom
	God = false, Noclip = false, Buso = true, Obs = false,
	Range = 650, FlySpeed = 290, FarmHeight = 5.5, BringRadius = 140,
	HitMode = "Hover", -- "Hover" (trên đầu sát tầm) hoặc "Behind" (sau lưng)
}

pcall(function()
	LP.Idled:Connect(function()
		VU:CaptureController()
		VU:ClickButton2(Vector2.new())
	end)
end)

-- ═══ UI (CoreGui -> PlayerGui + Icon tròn VA) ═══
local G = Instance.new("ScreenGui")
G.Name = "VietAnh_Hub"
G.ResetOnSpawn = false
pcall(function() G.Parent = game:GetService("CoreGui") end)
if not G.Parent then
	pcall(function() G.Parent = LP:WaitForChild("PlayerGui") end)
end

local cam = WS.CurrentCamera
local vp = cam and cam.ViewportSize or Vector2.new(1280, 720)
local w = math.clamp(math.floor(vp.X * 0.72), 340, 560)
local h = math.clamp(math.floor(vp.Y * 0.78), 250, 420)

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
TTL.Size = UDim2.new(1, -155, 1, 0); TTL.Position = UDim2.new(0, 12, 0, 0)
TTL.BackgroundTransparency = 1; TTL.Text = "VietAnh Hub v16"
TTL.TextColor3 = Color3.fromRGB(230, 230, 240); TTL.Font = Enum.Font.GothamBold
TTL.TextSize = 14; TTL.TextXAlignment = Enum.TextXAlignment.Left; TTL.Parent = TB

local ST = Instance.new("TextLabel")
ST.Size = UDim2.new(0, 125, 1, 0); ST.Position = UDim2.new(1, -160, 0, 0)
ST.BackgroundTransparency = 1; ST.Text = "Chờ bật..."
ST.TextColor3 = Color3.fromRGB(120, 210, 255); ST.Font = Enum.Font.Gotham
ST.TextSize = 11; ST.TextXAlignment = Enum.TextXAlignment.Right; ST.Parent = TB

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
TabBar.CanvasSize = UDim2.new(0, 480, 0, 0); TabBar.Parent = M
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
	b.Size = UDim2.new(0, 82, 0, 26); b.BackgroundColor3 = Color3.fromRGB(40, 40, 52)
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
	local l = Instance.new("TextLabel"); l.Size = UDim2.new(0.72, 0, 1, 0); l.BackgroundTransparency = 1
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

-- ═══ BẢNG NHIỆM VỤ THEO LEVEL ═══
local Q = {
	{1, 9, "Bandit", "BanditQuest1", 1, Vector3.new(1059, 16, 1546), Vector3.new(1145, 17, 1630)},
	{10, 14, "Monkey", "JungleQuest", 1, Vector3.new(-1598, 37, 153), Vector3.new(-1448, 67, 11)},
	{15, 29, "Gorilla", "JungleQuest", 2, Vector3.new(-1598, 37, 153), Vector3.new(-1129, 40, -525)},
	{30, 39, "Pirate", "BuggyQuest1", 1, Vector3.new(-1141, 4, 3831), Vector3.new(-1103, 13, 3896)},
	{40, 59, "Brute", "BuggyQuest1", 2, Vector3.new(-1141, 4, 3831), Vector3.new(-1140, 14, 4322)},
	{60, 74, "Desert Bandit", "DesertQuest", 1, Vector3.new(894, 6, 4392), Vector3.new(924, 6, 4481)},
	{75, 89, "Desert Officer", "DesertQuest", 2, Vector3.new(894, 6, 4392), Vector3.new(1608, 8, 4371)},
	{90, 99, "Snow Bandit", "SnowQuest", 1, Vector3.new(1389, 88, -1298), Vector3.new(1354, 87, -1393)},
	{100, 119, "Snowman", "SnowQuest", 2, Vector3.new(1389, 88, -1298), Vector3.new(1201, 144, -1550)},
	{120, 149, "Chief Petty Officer", "MarineQuest2", 1, Vector3.new(-5039, 27, 4324), Vector3.new(-4881, 22, 4273)},
	{150, 174, "Sky Bandit", "SkyQuest", 1, Vector3.new(-4839, 717, -2619), Vector3.new(-4953, 295, -2899)},
	{175, 189, "Dark Master", "SkyQuest", 2, Vector3.new(-4839, 717, -2619), Vector3.new(-5259, 391, -2229)},
	{190, 209, "Prisoner", "PrisonerQuest", 1, Vector3.new(5308, 1, 475), Vector3.new(5098, 0, 474)},
	{210, 249, "Dangerous Prisoner", "PrisonerQuest", 2, Vector3.new(5308, 1, 475), Vector3.new(5654, 15, 866)},
	{250, 274, "Toga Warrior", "ColosseumQuest", 1, Vector3.new(-1580, 6, -2982), Vector3.new(-1820, 51, -2740)},
	{275, 299, "Gladiator", "ColosseumQuest", 2, Vector3.new(-1580, 6, -2982), Vector3.new(-1292, 56, -3339)},
	{300, 324, "Military Soldier", "MagmaQuest", 1, Vector3.new(-5313, 10, 8515), Vector3.new(-5411, 11, 8454)},
	{325, 374, "Military Spy", "MagmaQuest", 2, Vector3.new(-5313, 10, 8515), Vector3.new(-5802, 86, 8828)},
	{375, 399, "Fishman Warrior", "FishmanQuest", 1, Vector3.new(61122, 18, 1569), Vector3.new(60878, 18, 1509)},
	{400, 449, "Fishman Commando", "FishmanQuest", 2, Vector3.new(61122, 18, 1569), Vector3.new(61922, 18, 1493)},
	{450, 474, "God's Guard", "SkyExp1Quest", 1, Vector3.new(-4721, 843, -1949), Vector3.new(-4710, 845, -1927)},
	{475, 524, "Shanda", "SkyExp1Quest", 2, Vector3.new(-7859, 5544, -381), Vector3.new(-7678, 5566, -497)},
	{525, 549, "Royal Squad", "SkyExp2Quest", 1, Vector3.new(-7906, 5634, -1411), Vector3.new(-7624, 5658, -1467)},
	{550, 624, "Royal Soldier", "SkyExp2Quest", 2, Vector3.new(-7906, 5634, -1411), Vector3.new(-7836, 5645, -1790)},
	{625, 649, "Galley Pirate", "FountainQuest", 1, Vector3.new(5259, 37, 4050), Vector3.new(5551, 78, 3930)},
	{650, 9999, "Galley Captain", "FountainQuest", 2, Vector3.new(5259, 37, 4050), Vector3.new(5441, 42, 4950)},
}

local function root() local c = LP.Character; return c and c:FindFirstChild("HumanoidRootPart") end
local function hum() local c = LP.Character; return c and c:FindFirstChildOfClass("Humanoid") end
local function lvl()
	local ok, v = pcall(function() return LP.Data.Level.Value end)
	if ok and v then return v end
	local ls = LP:FindFirstChild("leaderstats")
	return (ls and ls:FindFirstChild("Level") and ls.Level.Value) or 1
end
local function qFor(l)
	for _, q in ipairs(Q) do if l >= q[1] and l <= q[2] then return q end end
	return Q[#Q]
end

-- ═══ BAY CÓ LỰC GIỮ ═══
local TargetPos = nil
local function ensureHover()
	local r = root(); if not r then return end
	local bv = r:FindFirstChild("VA_Hover")
	if not bv then
		bv = Instance.new("BodyVelocity")
		bv.Name = "VA_Hover"
		bv.MaxForce = Vector3.new(1e6, 1e6, 1e6)
		bv.Velocity = Vector3.zero
		bv.Parent = r
	end
end
local function stopFly()
	TargetPos = nil
	local r = root()
	if r and r:FindFirstChild("VA_Hover") then r.VA_Hover:Destroy() end
	local h = hum(); if h then h.PlatformStand = false end
end
local function setFlyTarget(pos)
	TargetPos = pos
	ensureHover()
end

HS.Heartbeat:Connect(function(dt)
	local r, h = root(), hum()
	if not r or not h then return end
	if TargetPos then
		h.PlatformStand = true
		ensureHover()
		local cur = r.Position
		local delta = TargetPos - cur
		local dist = delta.Magnitude
		if dist > 3 then
			local step = math.min(dist, S.FlySpeed * math.min(dt, 0.05))
			local nextPos = cur + delta.Unit * step
			r.AssemblyLinearVelocity = Vector3.zero
			r.CFrame = CFrame.lookAt(nextPos, TargetPos)
		else
			r.AssemblyLinearVelocity = Vector3.zero
		end
	elseif r:FindFirstChild("VA_Hover") then
		stopFly()
	end
	if S.God then h.Health = h.MaxHealth end
	if S.Noclip or TargetPos ~= nil then
		local c = LP.Character
		if c then for _, p in ipairs(c:GetDescendants()) do if p:IsA("BasePart") then p.CanCollide = false end end end
	end
end)

-- ═══ KIỂM TRA NHIỆM VỤ ═══
local function getQuestGui()
	local pg = LP:FindFirstChild("PlayerGui")
	local main = pg and pg:FindFirstChild("Main")
	return main and main:FindFirstChild("Quest")
end
local function hasQuestActive()
	local qGui = getQuestGui()
	return qGui and qGui.Visible == true
end
local function isQuestDone(qMobKey)
	local qGui = getQuestGui()
	if not qGui or not qGui.Visible then return true end
	local title = qGui:FindFirstChild("Container") and qGui.Container:FindFirstChild("QuestTitle")
	if title and title:IsA("TextLabel") and title.Text ~= "" then
		if not title.Text:lower():find(qMobKey:lower(), 1, true) then
			return true
		end
	end
	return false
end

-- ═══ TÌM QUÁI & HITBOX ĐÁNH ═══
local function matchMob(name, key)
	local ln = name:lower()
	local lk = key:lower()
	return ln == lk or ln:find(lk, 1, true) ~= nil
end

local function collectMatchingMobs(mobKey)
	local out = {}
	local folder = WS:FindFirstChild("Enemies")
	local src = folder and folder:GetChildren() or {}
	for _, m in ipairs(src) do
		if m:IsA("Model") and matchMob(m.Name, mobKey) then
			local h = m:FindFirstChildOfClass("Humanoid")
			local r = m:FindFirstChild("HumanoidRootPart")
			if h and r and h.Health > 0 then
				table.insert(out, m)
			end
		end
	end
	return out
end

local function bringMobsSoft(mobs, centerPos)
	if not S.BringMob then return end
	for _, m in ipairs(mobs) do
		local mr = m:FindFirstChild("HumanoidRootPart")
		local mh = m:FindFirstChildOfClass("Humanoid")
		if mr and mh and mh.Health > 0 and (mr.Position - centerPos).Magnitude <= S.BringRadius then
			pcall(function()
				mr.CanCollide = false
				mr.CFrame = CFrame.new(centerPos + Vector3.new(math.random(-4, 4), 0, math.random(-4, 4)))
			end)
		end
	end
end

local lastBuso = 0
local function ensureBuso()
	if not S.Buso or tick() - lastBuso < 8 then return end
	lastBuso = tick()
	local c = LP.Character
	if c and not c:FindFirstChild("HasBuso") then
		if CF then pcall(function() CF:InvokeServer("Buso") end) end
		pcall(function()
			VIM:SendKeyEvent(true, Enum.KeyCode.J, false, game)
			task.wait(0.05)
			VIM:SendKeyEvent(false, Enum.KeyCode.J, false, game)
		end)
	end
end

local function equipBestWeapon()
	local c = LP.Character; local h = hum()
	if not c or not h then return nil end
	local equipped = c:FindFirstChildOfClass("Tool")
	if equipped then return equipped end
	local bp = LP:FindFirstChild("Backpack"); if not bp then return nil end
	for _, t in ipairs(bp:GetChildren()) do
		if t:IsA("Tool") and (t.ToolTip == "Melee" or t.Name:lower():find("combat")) then
			pcall(function() h:EquipTool(t) end)
			return t
		end
	end
	local fallback = bp:FindFirstChildOfClass("Tool")
	if fallback then pcall(function() h:EquipTool(fallback) end) end
	return fallback
end

local function hitMobOnce(mob)
	ensureBuso()
	local tool = equipBestWeapon()
	if tool then
		pcall(function() tool:Activate() end)
	end
	pcall(function()
		VU:CaptureController()
		VU:Button1Down(Vector2.new(0, 0))
		task.wait(0.025)
		VU:Button1Up(Vector2.new(0, 0))
	end)
end

local function computeFarmPos(mobRoot)
	if S.HitMode == "Behind" then
		return (mobRoot.CFrame * CFrame.new(0, 1.5, 4.2)).Position
	end
	return mobRoot.Position + Vector3.new(0, S.FarmHeight, 0)
end

-- ═══ VÒNG LẶP CHÍNH ═══
task.spawn(function()
	while task.wait(0.14) do
		if S.Quest then
			pcall(function()
				local q = qFor(lvl())
				local r = root(); if not r then return end
				local mobKey, qName, qId, npcPos, mobPos = q[3], q[4], q[5], q[6], q[7]

				if not hasQuestActive() or isQuestDone(mobKey) then
					ST.Text = "Nhận: " .. mobKey
					if (r.Position - npcPos).Magnitude > 18 then
						setFlyTarget(npcPos + Vector3.new(0, 4, 0))
						return
					end
					if CF then pcall(function() CF:InvokeServer("StartQuest", qName, qId) end) end
					task.wait(0.35)
					return
				end

				local mobs = collectMatchingMobs(mobKey)
				if #mobs > 0 then
					local target = mobs[1]
					local mr = target:FindFirstChild("HumanoidRootPart")
					if mr then
						local farmPos = computeFarmPos(mr)
						ST.Text = "Đánh " .. #mobs .. " " .. mobKey
						if (r.Position - farmPos).Magnitude > 12 then
							setFlyTarget(farmPos)
						else
							TargetPos = farmPos
							r.CFrame = CFrame.lookAt(farmPos, mr.Position)
						end
						bringMobsSoft(mobs, mr.Position)
						hitMobOnce(target)
					end
				else
					ST.Text = "Bay bãi: " .. mobKey
					setFlyTarget(mobPos + Vector3.new(0, 14, 0))
				end
			end)
		elseif S.Attack then
			pcall(function()
				local r = root(); if not r then return end
				local folder = WS:FindFirstChild("Enemies")
				local best, bestD = nil, S.Range
				if folder then
					for _, m in ipairs(folder:GetChildren()) do
						local h = m:FindFirstChildOfClass("Humanoid")
						local mr = m:FindFirstChild("HumanoidRootPart")
						if m:IsA("Model") and h and mr and h.Health > 0 then
							local d = (mr.Position - r.Position).Magnitude
							if d < bestD then best, bestD = m, d end
						end
					end
				end
				if best and best:FindFirstChild("HumanoidRootPart") then
					local mr = best.HumanoidRootPart
					local farmPos = computeFarmPos(mr)
					if (r.Position - farmPos).Magnitude > 12 then
						setFlyTarget(farmPos)
					else
						TargetPos = farmPos
						r.CFrame = CFrame.lookAt(farmPos, mr.Position)
					end
					hitMobOnce(best)
				end
			end)
		else
			ST.Text = "Tắt"
		end
	end
end)

task.spawn(function()
	while task.wait(2.5) do
		if S.Obs then
			pcall(function()
				VIM:SendKeyEvent(true, Enum.KeyCode.E, false, game)
				task.wait(0.05)
				VIM:SendKeyEvent(false, Enum.KeyCode.E, false, game)
			end)
		end
	end
end)

-- ═══ GẮN UI ═══
local FP = tab("Nông Trại")
toggle(FP, "Tự động làm nhiệm vụ (Auto Lv)", false, function(v) S.Quest = v; if not v and not S.Attack then stopFly() end end)
toggle(FP, "Tự động đánh quái quanh đây", false, function(v) S.Attack = v; if not v and not S.Quest then stopFly() end end)
toggle(FP, "Gom quái (tắt nếu mất máu)", false, function(v) S.BringMob = v end)
toggle(FP, "Chế độ đứng sau lưng (BẬT=Sau, TẮT=Trên)", false, function(v) S.HitMode = v and "Behind" or "Hover" end)
slider(FP, "Độ cao bay trên đầu", 3, 14, 5.5, function(v) S.FarmHeight = v end)
slider(FP, "Bán kính gom quái", 60, 260, 140, function(v) S.BringRadius = v end)

local HP = tab("Haki")
toggle(HP, "Tự bật Buso", true, function(v) S.Buso = v end)
toggle(HP, "Tự bật Quan sát", false, function(v) S.Obs = v end)

local MP = tab("Khác")
toggle(MP, "Bất Tử", false, function(v) S.God = v end)
toggle(MP, "Xuyên Tường", false, function(v) S.Noclip = v end)
slider(MP, "Tốc độ bay", 140, 450, 290, function(v) S.FlySpeed = v end)
btn(MP, "Dừng bay ngay", function() stopFly() end)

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

print("[VietAnh Hub v16] loaded OK")
