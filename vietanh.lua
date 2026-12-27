-- VietAnh Hub v13 | UI kiểu v12 (CoreGui -> PlayerGui) + Icon tròn VA + Tối ưu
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
	BringMob = true, God = false, Noclip = false, Buso = false, Obs = false,
	Ability = false, Race = false,
	ESP = {Mob = false, Player = false},
	Range = 350, FlySpeed = 260,
}

-- Chống AFK
pcall(function()
	LP.Idled:Connect(function()
		VU:CaptureController()
		VU:ClickButton2(Vector2.new())
	end)
end)

-- ═══ UI (giữ cách gắn an toàn của v12) ═══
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
M.BorderSizePixel = 0
M.Active = true
M.Draggable = true
M.Parent = G
Instance.new("UICorner", M).CornerRadius = UDim.new(0, 8)

local TB = Instance.new("Frame")
TB.Size = UDim2.new(1, 0, 0, 34)
TB.BackgroundColor3 = Color3.fromRGB(30, 30, 38)
TB.BorderSizePixel = 0
TB.Parent = M
Instance.new("UICorner", TB).CornerRadius = UDim.new(0, 8)

local TTL = Instance.new("TextLabel")
TTL.Size = UDim2.new(1, -80, 1, 0)
TTL.Position = UDim2.new(0, 12, 0, 0)
TTL.BackgroundTransparency = 1
TTL.Text = "VietAnh Hub v13"
TTL.TextColor3 = Color3.fromRGB(230, 230, 240)
TTL.Font = Enum.Font.GothamBold
TTL.TextSize = 14
TTL.TextXAlignment = Enum.TextXAlignment.Left
TTL.Parent = TB

local CB = Instance.new("TextButton")
CB.Size = UDim2.new(0, 28, 0, 28)
CB.Position = UDim2.new(1, -32, 0, 3)
CB.BackgroundColor3 = Color3.fromRGB(200, 60, 60)
CB.BorderSizePixel = 0
CB.Text = "X"
CB.TextColor3 = Color3.new(1, 1, 1)
CB.Font = Enum.Font.GothamBold
CB.TextSize = 14
CB.Parent = TB
Instance.new("UICorner", CB).CornerRadius = UDim.new(0, 6)
CB.MouseButton1Click:Connect(function() M.Visible = false end)

local TabBar = Instance.new("ScrollingFrame")
TabBar.Size = UDim2.new(1, -12, 0, 30)
TabBar.Position = UDim2.new(0, 6, 0, 36)
TabBar.BackgroundTransparency = 1
TabBar.ScrollBarThickness = 0
TabBar.CanvasSize = UDim2.new(0, 560, 0, 0)
TabBar.Parent = M
local TabL = Instance.new("UIListLayout")
TabL.FillDirection = Enum.FillDirection.Horizontal
TabL.Padding = UDim.new(0, 4)
TabL.Parent = TabBar

local Cont = Instance.new("Frame")
Cont.Size = UDim2.new(1, -12, 1, -78)
Cont.Position = UDim2.new(0, 6, 0, 72)
Cont.BackgroundColor3 = Color3.fromRGB(24, 24, 30)
Cont.BorderSizePixel = 0
Cont.Parent = M
Instance.new("UICorner", Cont).CornerRadius = UDim.new(0, 6)

local CS = Instance.new("ScrollingFrame")
CS.Size = UDim2.new(1, 0, 1, 0)
CS.BackgroundTransparency = 1
CS.ScrollBarThickness = 4
CS.CanvasSize = UDim2.new(0, 0, 0, 0)
CS.Parent = Cont
local CP = Instance.new("UIPadding")
CP.PaddingTop = UDim.new(0, 8)
CP.PaddingLeft = UDim.new(0, 8)
CP.PaddingRight = UDim.new(0, 8)
CP.PaddingBottom = UDim.new(0, 8)
CP.Parent = CS

local Pages = {}
local function tab(name)
	local b = Instance.new("TextButton")
	b.Size = UDim2.new(0, 76, 0, 26)
	b.BackgroundColor3 = Color3.fromRGB(40, 40, 52)
	b.BorderSizePixel = 0
	b.Text = name
	b.TextColor3 = Color3.fromRGB(220, 220, 230)
	b.Font = Enum.Font.Gotham
	b.TextSize = 11
	b.Parent = TabBar
	Instance.new("UICorner", b).CornerRadius = UDim.new(0, 5)

	local p = Instance.new("Frame")
	p.Size = UDim2.new(1, -16, 0, 0)
	p.Position = UDim2.new(0, 8, 0, 8)
	p.BackgroundTransparency = 1
	p.Visible = false
	p.Parent = CS
	local l = Instance.new("UIListLayout")
	l.Padding = UDim.new(0, 5)
	l.SortOrder = Enum.SortOrder.LayoutOrder
	l.Parent = p
	Pages[name] = p

	b.MouseButton1Click:Connect(function()
		for n, pg in pairs(Pages) do pg.Visible = (n == name) end
		CS.CanvasSize = UDim2.new(0, 0, 0, p.Size.Y.Offset + 16)
	end)
	return p
end

local function toggle(p, txt, init, cb)
	local row = Instance.new("Frame")
	row.Size = UDim2.new(1, 0, 0, 28)
	row.BackgroundTransparency = 1
	row.Parent = p
	local l = Instance.new("TextLabel")
	l.Size = UDim2.new(0.72, 0, 1, 0)
	l.BackgroundTransparency = 1
	l.Text = txt
	l.TextColor3 = Color3.fromRGB(220, 220, 230)
	l.Font = Enum.Font.Gotham
	l.TextSize = 12
	l.TextXAlignment = Enum.TextXAlignment.Left
	l.Parent = row
	local b = Instance.new("TextButton")
	b.Size = UDim2.new(0, 46, 0, 22)
	b.Position = UDim2.new(1, -46, 0, 3)
	b.BackgroundColor3 = init and Color3.fromRGB(80, 200, 120) or Color3.fromRGB(60, 60, 72)
	b.BorderSizePixel = 0
	b.Text = init and "BẬT" or "TẮT"
	b.TextColor3 = Color3.new(1, 1, 1)
	b.Font = Enum.Font.GothamBold
	b.TextSize = 11
	b.Parent = row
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
	local b = Instance.new("TextButton")
	b.Size = UDim2.new(1, 0, 0, 28)
	b.BackgroundColor3 = Color3.fromRGB(45, 45, 58)
	b.BorderSizePixel = 0
	b.Text = txt
	b.TextColor3 = Color3.fromRGB(220, 220, 230)
	b.Font = Enum.Font.Gotham
	b.TextSize = 12
	b.Parent = p
	Instance.new("UICorner", b).CornerRadius = UDim.new(0, 5)
	b.MouseButton1Click:Connect(cb)
end

local function slider(p, txt, mn, mx, init, cb)
	local row = Instance.new("Frame")
	row.Size = UDim2.new(1, 0, 0, 40)
	row.BackgroundTransparency = 1
	row.Parent = p
	local l = Instance.new("TextLabel")
	l.Size = UDim2.new(1, 0, 0, 16)
	l.BackgroundTransparency = 1
	l.Text = txt .. ": " .. tostring(init)
	l.TextColor3 = Color3.fromRGB(220, 220, 230)
	l.Font = Enum.Font.Gotham
	l.TextSize = 12
	l.TextXAlignment = Enum.TextXAlignment.Left
	l.Parent = row
	local bar = Instance.new("Frame")
	bar.Size = UDim2.new(1, 0, 0, 8)
	bar.Position = UDim2.new(0, 0, 0, 22)
	bar.BackgroundColor3 = Color3.fromRGB(60, 60, 72)
	bar.BorderSizePixel = 0
	bar.Parent = row
	Instance.new("UICorner", bar).CornerRadius = UDim.new(0, 4)
	local fill = Instance.new("Frame")
	fill.Size = UDim2.new((init - mn) / (mx - mn), 0, 1, 0)
	fill.BackgroundColor3 = Color3.fromRGB(80, 180, 255)
	fill.BorderSizePixel = 0
	fill.Parent = bar
	Instance.new("UICorner", fill).CornerRadius = UDim.new(0, 4)
	local drag = false
	bar.InputBegan:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then drag = true end
	end)
	UIS.InputEnded:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then drag = false end
	end)
	UIS.InputChanged:Connect(function(i)
		if drag and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then
			local rel = math.clamp((i.Position.X - bar.AbsolutePosition.X) / bar.AbsoluteSize.X, 0, 1)
			local v = math.floor(mn + (mx - mn) * rel)
			fill.Size = UDim2.new(rel, 0, 1, 0)
			l.Text = txt .. ": " .. tostring(v)
			cb(v)
		end
	end)
end

-- ═══ HELPERS ═══
local function root() local c = LP.Character; return c and c:FindFirstChild("HumanoidRootPart") end
local function hum() local c = LP.Character; return c and c:FindFirstChildOfClass("Humanoid") end
local function lvl()
	local ok, v = pcall(function() return LP.Data.Level.Value end)
	if ok and v then return v end
	local ls = LP:FindFirstChild("leaderstats")
	return (ls and ls:FindFirstChild("Level") and ls.Level.Value) or 1
end

-- {MinLv, MaxLv, MobName, QuestName, QuestId}
local Q = {
	{1, 9, "Bandit", "BanditQuest1", 1},
	{10, 14, "Monkey", "JungleQuest", 1},
	{15, 29, "Gorilla", "JungleQuest", 2},
	{30, 39, "Pirate", "BuggyQuest1", 1},
	{40, 59, "Brute", "BuggyQuest1", 2},
	{60, 74, "Desert Bandit", "DesertQuest", 1},
	{75, 89, "Desert Officer", "DesertQuest", 2},
	{90, 99, "Snow Bandit", "SnowQuest", 1},
	{100, 119, "Snowman", "SnowQuest", 2},
	{120, 149, "Chief Petty Officer", "MarineQuest2", 1},
	{150, 174, "Sky Bandit", "SkyQuest", 1},
	{175, 9999, "Dark Master", "SkyQuest", 2},
}
local function qFor(l)
	for _, q in ipairs(Q) do if l >= q[1] and l <= q[2] then return q end end
	return Q[#Q]
end

local flyConn = nil
local isFlying = false
local function stopFly()
	isFlying = false
	if flyConn then flyConn:Disconnect(); flyConn = nil end
	local h = hum(); if h then h.PlatformStand = false end
end
local function flyTo(pos)
	local r, h = root(), hum()
	if not r or not h then return end
	stopFly()
	isFlying = true
	h.PlatformStand = true
	flyConn = HS.Heartbeat:Connect(function(dt)
		local rt, hm = root(), hum()
		if not rt or not hm then stopFly(); return end
		local cur = rt.Position
		local dist = (pos - cur).Magnitude
		if dist < 6 then stopFly(); return end
		local dir = (pos - cur).Unit
		local step = math.min(dist, S.FlySpeed * math.min(dt, 0.05))
		rt.AssemblyLinearVelocity = Vector3.zero
		rt.CFrame = CFrame.new(cur + dir * step, pos)
	end)
end

local function isMobModel(v)
	return v.Name:find("%[Lv%.") ~= nil or v.Name:lower():find("lvl") ~= nil
end

local function isQuestNPC(v, qname)
	if isMobModel(v) then return false end
	return v.Name:lower():find(qname:lower(), 1, true) ~= nil
end

local function collectEnemies()
	local out = {}
	local folder = WS:FindFirstChild("Enemies")
	local src = folder and folder:GetChildren() or WS:GetChildren()
	for _, v in ipairs(src) do
		if v:IsA("Model") and v ~= LP.Character and not P:GetPlayerFromCharacter(v) then
			local h = v:FindFirstChildOfClass("Humanoid")
			local r = v:FindFirstChild("HumanoidRootPart")
			if h and r and h.Health > 0 then
				table.insert(out, v)
			end
		end
	end
	return out
end

local function nearestOf(list, rng, filter)
	local r = root(); if not r then return nil end
	local b, d0 = nil, rng or 1000
	for _, e in ipairs(list) do
		if not filter or filter(e) then
			local er = e:FindFirstChild("HumanoidRootPart")
			if er then
				local d = (er.Position - r.Position).Magnitude
				if d < d0 then b, d0 = e, d end
			end
		end
	end
	return b
end

local function equipWeapon()
	local c = LP.Character; if not c then return end
	if c:FindFirstChildOfClass("Tool") then return end
	local bp = LP:FindFirstChild("Backpack"); if not bp then return end
	for _, t in ipairs(bp:GetChildren()) do
		if t:IsA("Tool") then pcall(function() hum():EquipTool(t) end); return end
	end
end

local function atk()
	equipWeapon()
	local c = LP.Character
	local tool = c and c:FindFirstChildOfClass("Tool")
	if tool then
		pcall(function() tool:Activate() end)
	end
	pcall(function()
		VU:CaptureController()
		VU:ClickButton1(Vector2.new(0.5, 0.5))
	end)
end

local function attackMob(e)
	local r = root(); if not r or not e then return end
	local er = e:FindFirstChild("HumanoidRootPart"); if not er then return end
	local behind = er.CFrame * CFrame.new(0, 0, 3.5)
	if (r.Position - behind.Position).Magnitude > 10 and not isFlying then
		flyTo(behind.Position)
		return
	end
	for _ = 1, 8 do
		if not e.Parent or (not S.Quest and not S.Attack) then break end
		local h = e:FindFirstChildOfClass("Humanoid")
		if not h or h.Health <= 0 then break end
		local rt = root()
		if rt and er and er.Parent then
			rt.CFrame = er.CFrame * CFrame.new(0, 0, 3.5)
		end
		atk()
		task.wait(0.12)
	end
end

local function hasQuestVisible()
	local ok, vis = pcall(function()
		local pg = LP:FindFirstChild("PlayerGui")
		local q = pg and pg:FindFirstChild("Main") and pg.Main:FindFirstChild("Quest")
		return q and q.Visible
	end)
	return ok and vis
end

local function startQ(q)
	if CF then pcall(function() CF:InvokeServer("StartQuest", q[4], q[5]) end) end
end

-- ═══ LOOPS ═══
task.spawn(function()
	while task.wait(0.7) do
		if S.Quest then
			local q = qFor(lvl())
			if not hasQuestVisible() then
				startQ(q)
			end
			local list = collectEnemies()
			local mob = nearestOf(list, S.Range, function(v)
				return isMobModel(v) and v.Name:lower():find(q[3]:lower(), 1, true) ~= nil
			end) or nearestOf(list, 2000, function(v)
				return isMobModel(v) and v.Name:lower():find(q[3]:lower(), 1, true) ~= nil
			end)
			if mob then attackMob(mob) end
		end
	end
end)

task.spawn(function()
	while task.wait(0.25) do
		if S.Attack then
			local mob = nearestOf(collectEnemies(), S.Range, isMobModel)
			if mob then attackMob(mob) end
		end
	end
end)

local function scanChests()
	local t = {}
	for _, v in ipairs(WS:GetDescendants()) do
		if (v:IsA("BasePart") or v:IsA("Model")) and v.Name:lower():find("chest") then
			table.insert(t, v)
		end
	end
	return t
end

task.spawn(function()
	while task.wait(1.2) do
		if S.Chest and not S.Quest and not isFlying then
			local c = nearestOf(scanChests(), 700)
			if c then
				local part = c:IsA("BasePart") and c or (c:FindFirstChild("Handle") or c:FindFirstChildWhichIsA("BasePart"))
				if part then flyTo(part.Position + Vector3.new(0, 2, 0)) end
			end
		end
		if S.Fruit and not isFlying then
			local r = root()
			if r then
				for _, v in ipairs(WS:GetChildren()) do
					if (v:IsA("Tool") or v:IsA("Model")) and v.Name:lower():find("fruit") then
						local h = v:FindFirstChild("Handle")
						if h and (h.Position - r.Position).Magnitude < 400 then
							flyTo(h.Position + Vector3.new(0, 3, 0))
							break
						end
					end
				end
			end
		end
	end
end)

local function key(k)
	pcall(function()
		VIM:SendKeyEvent(true, k, false, game)
		task.wait(0.05)
		VIM:SendKeyEvent(false, k, false, game)
	end)
end
task.spawn(function()
	while task.wait(1.5) do
		if S.Buso then key(Enum.KeyCode.J) end
		if S.Obs then key(Enum.KeyCode.E) end
	end
end)

HS.Heartbeat:Connect(function()
	if S.God then local h = hum(); if h then h.Health = h.MaxHealth end end
	if S.Noclip or isFlying then
		local c = LP.Character
		if c then
			for _, p in ipairs(c:GetDescendants()) do
				if p:IsA("BasePart") then p.CanCollide = false end
			end
		end
	end
end)

-- ═══ GẮN UI ═══
local FP = tab("Nông Trại")
toggle(FP, "Tự động làm nhiệm vụ", false, function(v) S.Quest = v; if not v then stopFly() end end)
toggle(FP, "Tự động đánh quái", false, function(v) S.Attack = v end)
toggle(FP, "Tự động nhặt rương", false, function(v) S.Chest = v; if not v then stopFly() end end)
toggle(FP, "Tự động lấy trái", false, function(v) S.Fruit = v end)
slider(FP, "Tầm quét quái", 50, 800, 350, function(v) S.Range = v end)

local HP = tab("Haki")
toggle(HP, "Tự bật Buso", false, function(v) S.Buso = v end)
toggle(HP, "Tự bật Quan sát", false, function(v) S.Obs = v end)

local BP = tab("Bay Đảo")
local ISL = {
	{"Đảo Khởi Đầu", Vector3.new(-860, 60, -1500)},
	{"Rừng", Vector3.new(-1600, 60, -1200)},
	{"Sa Mạc", Vector3.new(-1900, 60, -1600)},
	{"Đảo Tuyết", Vector3.new(200, 60, -2000)},
	{"Đảo Trời", Vector3.new(-1500, 200, 200)},
}
for _, isl in ipairs(ISL) do
	btn(BP, "Bay tới: " .. isl[1], function() flyTo(isl[2]) end)
end
slider(BP, "Tốc độ bay", 100, 500, 260, function(v) S.FlySpeed = v end)

local MP = tab("Khác")
toggle(MP, "Bất Tử", false, function(v) S.God = v end)
toggle(MP, "Xuyên Tường", false, function(v)
	S.Noclip = v
	if not v then
		local c = LP.Character
		if c then for _, p in ipairs(c:GetDescendants()) do if p:IsA("BasePart") then p.CanCollide = true end end end
	end
end)
btn(MP, "Dừng bay ngay", function() stopFly() end)

for _, pg in pairs(Pages) do
	local total = 0
	for _, c in ipairs(pg:GetChildren()) do
		if c:IsA("GuiObject") then total = total + c.Size.Y.Offset + 5 end
	end
	pg.Size = UDim2.new(1, -16, 0, total)
end
Pages["Nông Trại"].Visible = true
CS.CanvasSize = UDim2.new(0, 0, 0, Pages["Nông Trại"].Size.Y.Offset + 16)

local OB = Instance.new("TextButton")
OB.Size = UDim2.new(0, 50, 0, 50)
OB.Position = UDim2.new(0, 10, 0.5, -25)
OB.BackgroundColor3 = Color3.fromRGB(30, 30, 38)
OB.BorderSizePixel = 0
OB.Text = "VA"
OB.TextColor3 = Color3.fromRGB(80, 180, 255)
OB.Font = Enum.Font.GothamBold
OB.TextSize = 16
OB.Parent = G
Instance.new("UICorner", OB).CornerRadius = UDim.new(0, 25)
OB.MouseButton1Click:Connect(function() M.Visible = not M.Visible end)

print("[VietAnh Hub v13] loaded OK")
