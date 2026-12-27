-- [[ VIỆT ANH HUB - BLOX FRUITS (TIẾNG VIỆT + ICON TRÒN VA) ]]
if not game:IsLoaded() then
	game.Loaded:Wait()
end

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local VirtualUser = game:GetService("VirtualUser")
local Workspace = game:GetService("Workspace")

local Player = Players.LocalPlayer

-- Tự động chống AFK
Player.Idled:Connect(function()
	pcall(function()
		VirtualUser:CaptureController()
		VirtualUser:ClickButton2(Vector2.new())
	end)
end)

-- Cấu hình chức năng
local CaiDat = {
	AutoQuest = false,
	AutoChest = false,
	BringMob = true,
	FastAttack = true,
	AutoHaki = true,
	AutoEquip = true,
	NoClip = true,
	TocDoBay = 280,
	DoCaoFarm = 10
}

-- Bảng nhiệm vụ Sea 1 (Lv 0 - 700)
local NhiemVu = {
	{MinLv = 0,   MaxLv = 9,   NpcPos = CFrame.new(1059, 16, 1546),    TenQuest = "BanditQuest1",   Id = 1, Mob = "Bandit",              MobPos = CFrame.new(1145, 17, 1630)},
	{MinLv = 10,  MaxLv = 14,  NpcPos = CFrame.new(-1598, 37, 153),    TenQuest = "JungleQuest",    Id = 1, Mob = "Monkey",              MobPos = CFrame.new(-1448, 67, 11)},
	{MinLv = 15,  MaxLv = 29,  NpcPos = CFrame.new(-1598, 37, 153),    TenQuest = "JungleQuest",    Id = 2, Mob = "Gorilla",             MobPos = CFrame.new(-1129, 40, -525)},
	{MinLv = 30,  MaxLv = 39,  NpcPos = CFrame.new(-1141, 4, 3831),    TenQuest = "BuggyQuest1",    Id = 1, Mob = "Pirate",              MobPos = CFrame.new(-1103, 13, 3896)},
	{MinLv = 40,  MaxLv = 59,  NpcPos = CFrame.new(-1141, 4, 3831),    TenQuest = "BuggyQuest1",    Id = 2, Mob = "Brute",               MobPos = CFrame.new(-1140, 14, 4322)},
	{MinLv = 60,  MaxLv = 74,  NpcPos = CFrame.new(894, 6, 4392),      TenQuest = "DesertQuest",    Id = 1, Mob = "Desert Bandit",       MobPos = CFrame.new(924, 6, 4481)},
	{MinLv = 75,  MaxLv = 89,  NpcPos = CFrame.new(894, 6, 4392),      TenQuest = "DesertQuest",    Id = 2, Mob = "Desert Officer",      MobPos = CFrame.new(1608, 8, 4371)},
	{MinLv = 90,  MaxLv = 99,  NpcPos = CFrame.new(1389, 88, -1298),   TenQuest = "SnowQuest",      Id = 1, Mob = "Snow Bandit",         MobPos = CFrame.new(1354, 87, -1393)},
	{MinLv = 100, MaxLv = 119, NpcPos = CFrame.new(1389, 88, -1298),   TenQuest = "SnowQuest",      Id = 2, Mob = "Snowman",             MobPos = CFrame.new(1201, 144, -1550)},
	{MinLv = 120, MaxLv = 149, NpcPos = CFrame.new(-5039, 27, 4324),   TenQuest = "MarineQuest2",   Id = 1, Mob = "Chief Petty Officer", MobPos = CFrame.new(-4881, 22, 4273)},
	{MinLv = 150, MaxLv = 174, NpcPos = CFrame.new(-4839, 717, -2619), TenQuest = "SkyQuest",       Id = 1, Mob = "Sky Bandit",          MobPos = CFrame.new(-4953, 295, -2899)},
	{MinLv = 175, MaxLv = 189, NpcPos = CFrame.new(-4839, 717, -2619), TenQuest = "SkyQuest",       Id = 2, Mob = "Dark Master",         MobPos = CFrame.new(-5259, 391, -2229)},
	{MinLv = 190, MaxLv = 209, NpcPos = CFrame.new(5308, 1, 475),      TenQuest = "PrisonerQuest",  Id = 1, Mob = "Prisoner",            MobPos = CFrame.new(5098, 0, 474)},
	{MinLv = 210, MaxLv = 249, NpcPos = CFrame.new(5308, 1, 475),      TenQuest = "PrisonerQuest",  Id = 2, Mob = "Dangerous Prisoner",  MobPos = CFrame.new(5654, 15, 866)},
	{MinLv = 250, MaxLv = 274, NpcPos = CFrame.new(-1580, 6, -2982),   TenQuest = "ColosseumQuest", Id = 1, Mob = "Toga Warrior",        MobPos = CFrame.new(-1820, 51, -2740)},
	{MinLv = 275, MaxLv = 299, NpcPos = CFrame.new(-1580, 6, -2982),   TenQuest = "ColosseumQuest", Id = 2, Mob = "Gladiator",           MobPos = CFrame.new(-1292, 56, -3339)},
	{MinLv = 300, MaxLv = 324, NpcPos = CFrame.new(-5313, 10, 8515),   TenQuest = "MagmaQuest",     Id = 1, Mob = "Military Soldier",    MobPos = CFrame.new(-5411, 11, 8454)},
	{MinLv = 325, MaxLv = 374, NpcPos = CFrame.new(-5313, 10, 8515),   TenQuest = "MagmaQuest",     Id = 2, Mob = "Military Spy",        MobPos = CFrame.new(-5802, 86, 8828)},
	{MinLv = 375, MaxLv = 399, NpcPos = CFrame.new(61122, 18, 1569),   TenQuest = "FishmanQuest",   Id = 1, Mob = "Fishman Warrior",     MobPos = CFrame.new(60878, 18, 1509)},
	{MinLv = 400, MaxLv = 449, NpcPos = CFrame.new(61122, 18, 1569),   TenQuest = "FishmanQuest",   Id = 2, Mob = "Fishman Commando",    MobPos = CFrame.new(61922, 18, 1493)},
	{MinLv = 450, MaxLv = 474, NpcPos = CFrame.new(-4721, 843, -1949), TenQuest = "SkyExp1Quest",   Id = 1, Mob = "God's Guard",         MobPos = CFrame.new(-4710, 845, -1927)},
	{MinLv = 475, MaxLv = 524, NpcPos = CFrame.new(-7859, 5544, -381), TenQuest = "SkyExp1Quest",   Id = 2, Mob = "Shanda",              MobPos = CFrame.new(-7678, 5566, -497)},
	{MinLv = 525, MaxLv = 549, NpcPos = CFrame.new(-7906, 5634, -1411),TenQuest = "SkyExp2Quest",   Id = 1, Mob = "Royal Squad",         MobPos = CFrame.new(-7624, 5658, -1467)},
	{MinLv = 550, MaxLv = 624, NpcPos = CFrame.new(-7906, 5634, -1411),TenQuest = "SkyExp2Quest",   Id = 2, Mob = "Royal Soldier",       MobPos = CFrame.new(-7836, 5645, -1790)},
	{MinLv = 625, MaxLv = 649, NpcPos = CFrame.new(5259, 37, 4050),    TenQuest = "FountainQuest",  Id = 1, Mob = "Galley Pirate",       MobPos = CFrame.new(5551, 78, 3930)},
	{MinLv = 650, MaxLv = 9999,NpcPos = CFrame.new(5259, 37, 4050),    TenQuest = "FountainQuest",  Id = 2, Mob = "Galley Captain",      MobPos = CFrame.new(5441, 42, 4950)},
}

local function LayLevel()
	local data = Player:FindFirstChild("Data")
	local lv = data and data:FindFirstChild("Level")
	return lv and lv.Value or 1
end

local function LayQuestTheoCap()
	local lv = LayLevel()
	for _, q in ipairs(NhiemVu) do
		if lv >= q.MinLv and lv <= q.MaxLv then
			return q
		end
	end
	return NhiemVu[#NhiemVu]
end

local function KhopTenMob(tenThucTe, tenCanTim)
	return tenThucTe == tenCanTim or tenThucTe:sub(1, #tenCanTim + 1) == (tenCanTim .. " ")
end

-- Quản lý Tween bay mượt & dừng ngay khi tắt
local CurrentTween = nil
local function DungBay()
	if CurrentTween then
		pcall(function() CurrentTween:Cancel() end)
		CurrentTween = nil
	end
end

local function BayDen(cf, kiemTraChay)
	local char = Player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if not root then return end

	local kc = (root.Position - cf.Position).Magnitude
	if kc < 10 then
		root.CFrame = cf
		return
	end

	DungBay()
	local thoiGian = math.clamp(kc / CaiDat.TocDoBay, 0.05, 18)
	local tween = TweenService:Create(root, TweenInfo.new(thoiGian, Enum.EasingStyle.Linear), {CFrame = cf})
	CurrentTween = tween
	tween:Play()

	local daXong = false
	local conn
	conn = tween.Completed:Connect(function()
		daXong = true
		if conn then conn:Disconnect() end
	end)

	while not daXong do
		if kiemTraChay and not kiemTraChay() then
			DungBay()
			return
		end
		task.wait(0.05)
	end
end

-- Giữ lơ lửng + NoClip khi đang farm hoặc nhặt rương
RunService.Stepped:Connect(function()
	local dangChay = CaiDat.AutoQuest or CaiDat.AutoChest
	local char = Player.Character
	if not char then return end

	if dangChay and CaiDat.NoClip then
		for _, part in ipairs(char:GetDescendants()) do
			if part:IsA("BasePart") then
				part.CanCollide = false
			end
		end
	end

	local root = char:FindFirstChild("HumanoidRootPart")
	if root then
		local bv = root:FindFirstChild("VietAnhBodyVel")
		if dangChay then
			if not bv then
				bv = Instance.new("BodyVelocity")
				bv.Name = "VietAnhBodyVel"
				bv.MaxForce = Vector3.new(1e5, 1e5, 1e5)
				bv.Velocity = Vector3.zero
				bv.Parent = root
			end
		elseif bv then
			bv:Destroy()
		end
	end
end)

local function CoQuestChua()
	local gui = Player:FindFirstChild("PlayerGui")
	local main = gui and gui:FindFirstChild("Main")
	local q = main and main:FindFirstChild("Quest")
	return q and q.Visible
end

local function NhanQuest(q)
	local remote = ReplicatedStorage:FindFirstChild("Remotes") and ReplicatedStorage.Remotes:FindFirstChild("CommF_")
	if not remote then return end
	BayDen(q.NpcPos * CFrame.new(0, 0, 3), function() return CaiDat.AutoQuest end)
	if not CaiDat.AutoQuest then return end
	pcall(function()
		remote:InvokeServer("StartQuest", q.TenQuest, q.Id)
	end)
end

local function CamVuKhi()
	if not CaiDat.AutoEquip then return end
	local char = Player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local bp = Player:FindFirstChild("Backpack")
	if not hum or not bp or char:FindFirstChildOfClass("Tool") then return end

	for _, t in ipairs(bp:GetChildren()) do
		if t:IsA("Tool") and (t.ToolTip == "Melee" or t.Name:lower():find("combat")) then
			hum:EquipTool(t)
			return
		end
	end
	local firstTool = bp:FindFirstChildOfClass("Tool")
	if firstTool then
		hum:EquipTool(firstTool)
	end
end

local function BatHaki()
	if not CaiDat.AutoHaki then return end
	local char = Player.Character
	if char and not char:FindFirstChild("HasBuso") then
		local remote = ReplicatedStorage:FindFirstChild("Remotes") and ReplicatedStorage.Remotes:FindFirstChild("CommF_")
		if remote then
			pcall(function() remote:InvokeServer("Buso") end)
		end
	end
end

local function GomQuai(tenMob, tam)
	if not CaiDat.BringMob then return end
	local enemies = Workspace:FindFirstChild("Enemies")
	if not enemies then return end

	for _, m in ipairs(enemies:GetChildren()) do
		local hrp = m:FindFirstChild("HumanoidRootPart")
		local hum = m:FindFirstChildOfClass("Humanoid")
		if KhopTenMob(m.Name, tenMob) and hrp and hum and hum.Health > 0 then
			if (hrp.Position - tam).Magnitude <= 260 then
				pcall(function()
					hrp.CFrame = CFrame.new(tam)
					hrp.CanCollide = false
					hum.WalkSpeed = 0
					hum.JumpPower = 0
				end)
			end
		end
	end
end

local function DanhQuai(mucTieu)
	CamVuKhi()
	BatHaki()

	local char = Player.Character
	local tool = char and char:FindFirstChildOfClass("Tool")
	if tool then
		pcall(function() tool:Activate() end)
	end

	pcall(function()
		VirtualUser:CaptureController()
		VirtualUser:Button1Down(Vector2.new(0, 0))
		VirtualUser:Button1Up(Vector2.new(0, 0))
	end)

	if CaiDat.FastAttack then
		local net = ReplicatedStorage:FindFirstChild("Modules") and ReplicatedStorage.Modules:FindFirstChild("Net")
		if net then
			local regAttack = net:FindFirstChild("RE/RegisterAttack")
			local regHit = net:FindFirstChild("RE/RegisterHit")
			if regAttack then
				pcall(function() regAttack:FireServer(0.1) end)
			end
			if regHit and mucTieu and mucTieu:FindFirstChild("HumanoidRootPart") then
				pcall(function()
					regHit:FireServer(mucTieu.HumanoidRootPart, {{mucTieu, mucTieu.HumanoidRootPart}})
				end)
			end
		end
	end
end

-- Vòng lặp: Tự động nhận & farm nhiệm vụ
task.spawn(function()
	while task.wait(0.15) do
		if CaiDat.AutoQuest then
			pcall(function()
				local q = LayQuestTheoCap()
				if not CoQuestChua() then
					NhanQuest(q)
					task.wait(0.5)
					return
				end

				local enemies = Workspace:FindFirstChild("Enemies")
				local mucTieu = nil
				if enemies then
					for _, m in ipairs(enemies:GetChildren()) do
						local hrp = m:FindFirstChild("HumanoidRootPart")
						local hum = m:FindFirstChildOfClass("Humanoid")
						if KhopTenMob(m.Name, q.Mob) and hrp and hum and hum.Health > 0 then
							mucTieu = m
							break
						end
					end
				end

				if mucTieu and mucTieu:FindFirstChild("HumanoidRootPart") then
					local pos = mucTieu.HumanoidRootPart.Position
					GomQuai(q.Mob, pos)
					BayDen(CFrame.new(pos + Vector3.new(0, CaiDat.DoCaoFarm, 0)), function()
						return CaiDat.AutoQuest
					end)
					DanhQuai(mucTieu)
				else
					BayDen(q.MobPos + Vector3.new(0, 15, 0), function()
						return CaiDat.AutoQuest
					end)
				end
			end)
		end
	end
end)

-- Vòng lặp: Tự động nhặt rương
task.spawn(function()
	while task.wait(0.3) do
		if CaiDat.AutoChest and not CaiDat.AutoQuest then
			pcall(function()
				local root = Player.Character and Player.Character:FindFirstChild("HumanoidRootPart")
				if not root then return end

				local ganNhat, kcGan = nil, math.huge
				for _, obj in ipairs(Workspace:GetDescendants()) do
					if obj:IsA("BasePart") and obj.Name:lower():find("chest") and obj.Transparency < 1 then
						local d = (root.Position - obj.Position).Magnitude
						if d < kcGan then
							kcGan = d
							ganNhat = obj
						end
					end
				end

				if ganNhat then
					BayDen(ganNhat.CFrame + Vector3.new(0, 2, 0), function()
						return CaiDat.AutoChest and not CaiDat.AutoQuest
					end)
				end
			end)
		end
	end
end)

-- ==========================================
-- [[ GIAO DIỆN TIẾNG VIỆT + ICON TRÒN VA ]]
-- ==========================================
local function LayNoiChuaUI()
	if typeof(gethui) == "function" then
		local ok, hui = pcall(gethui)
		if ok and hui then return hui end
	end
	local okCore, core = pcall(function() return game:GetService("CoreGui") end)
	if okCore and core then return core end
	return Player:WaitForChild("PlayerGui")
end

local GuiParent = LayNoiChuaUI()

-- Xóa bản UI cũ nếu chạy lại script
for _, noi in ipairs({GuiParent, Player:FindFirstChild("PlayerGui")}) do
	if noi then
		local cu = noi:FindFirstChild("VietAnhHubUI")
		if cu then cu:Destroy() end
	end
end

local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "VietAnhHubUI"
ScreenGui.ResetOnSpawn = false
ScreenGui.IgnoreGuiInset = true
ScreenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
ScreenGui.Parent = GuiParent

-- Hàm hỗ trợ kéo thả mượt trên cả điện thoại & máy tính (phân biệt bấm vs kéo)
local function ChoPhepKeo(obj, khiBam)
	local dangKeo = false
	local daDiChuyen = false
	local diemBatDau, viTriBatDau

	obj.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dangKeo = true
			daDiChuyen = false
			diemBatDau = input.Position
			viTriBatDau = obj.Position
		end
	end)

	UserInputService.InputChanged:Connect(function(input)
		if dangKeo and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
			local delta = input.Position - diemBatDau
			if delta.Magnitude > 8 then
				daDiChuyen = true
			end
			obj.Position = UDim2.new(
				viTriBatDau.X.Scale, viTriBatDau.X.Offset + delta.X,
				viTriBatDau.Y.Scale, viTriBatDau.Y.Offset + delta.Y
			)
		end
	end)

	UserInputService.InputEnded:Connect(function(input)
		if dangKeo and (input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch) then
			dangKeo = false
			if not daDiChuyen and khiBam then
				khiBam()
			end
		end
	end)
end

-- 1. ICON HÌNH TRÒN "VA" ĐỂ BẬT / TẮT MENU
local IconVA = Instance.new("TextButton")
IconVA.Name = "IconVA"
IconVA.Size = UDim2.new(0, 54, 0, 54)
IconVA.Position = UDim2.new(0, 18, 0.35, 0)
IconVA.BackgroundColor3 = Color3.fromRGB(20, 24, 34)
IconVA.Text = "VA"
IconVA.TextColor3 = Color3.fromRGB(0, 215, 255)
IconVA.Font = Enum.Font.GothamBlack
IconVA.TextSize = 20
IconVA.AutoButtonColor = true
IconVA.ZIndex = 20
IconVA.Parent = ScreenGui

local IconCorner = Instance.new("UICorner")
IconCorner.CornerRadius = UDim.new(1, 0) -- Bo tròn tuyệt đối
IconCorner.Parent = IconVA

local IconStroke = Instance.new("UIStroke")
IconStroke.Color = Color3.fromRGB(0, 215, 255)
IconStroke.Thickness = 2.5
IconStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
IconStroke.Parent = IconVA

-- 2. KHUNG MENU CHÍNH
local MainFrame = Instance.new("Frame")
MainFrame.Name = "MainMenu"
MainFrame.Size = UDim2.new(0, 310, 0, 290)
MainFrame.Position = UDim2.new(0.5, -155, 0.5, -145)
MainFrame.BackgroundColor3 = Color3.fromRGB(18, 20, 28)
MainFrame.BorderSizePixel = 0
MainFrame.Visible = true
MainFrame.ZIndex = 10
MainFrame.Parent = ScreenGui

local MainCorner = Instance.new("UICorner")
MainCorner.CornerRadius = UDim.new(0, 12)
MainCorner.Parent = MainFrame

local MainStroke = Instance.new("UIStroke")
MainStroke.Color = Color3.fromRGB(0, 180, 230)
MainStroke.Thickness = 1.5
MainStroke.Parent = MainFrame

-- Thanh tiêu đề (kéo được)
local TopBar = Instance.new("Frame")
TopBar.Size = UDim2.new(1, 0, 0, 42)
TopBar.BackgroundColor3 = Color3.fromRGB(26, 30, 42)
TopBar.BorderSizePixel = 0
TopBar.ZIndex = 11
TopBar.Parent = MainFrame

local TopCorner = Instance.new("UICorner")
TopCorner.CornerRadius = UDim.new(0, 12)
TopCorner.Parent = TopBar

local Title = Instance.new("TextLabel")
Title.Size = UDim2.new(1, -46, 1, 0)
Title.Position = UDim2.new(0, 14, 0, 0)
Title.BackgroundTransparency = 1
Title.Text = "VIỆT ANH HUB - BLOX FRUITS"
Title.TextColor3 = Color3.fromRGB(255, 255, 255)
Title.TextXAlignment = Enum.TextXAlignment.Left
Title.Font = Enum.Font.GothamBold
Title.TextSize = 14
Title.ZIndex = 12
Title.Parent = TopBar

local CloseBtn = Instance.new("TextButton")
CloseBtn.Size = UDim2.new(0, 28, 0, 28)
CloseBtn.Position = UDim2.new(1, -36, 0.5, -14)
CloseBtn.BackgroundColor3 = Color3.fromRGB(200, 55, 65)
CloseBtn.Text = "X"
CloseBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
CloseBtn.Font = Enum.Font.GothamBold
CloseBtn.TextSize = 14
CloseBtn.ZIndex = 12
CloseBtn.Parent = TopBar
Instance.new("UICorner", CloseBtn).CornerRadius = UDim.new(0, 6)

-- Thanh thông tin cấp độ hiện tại
local InfoLabel = Instance.new("TextLabel")
InfoLabel.Size = UDim2.new(1, -24, 0, 22)
InfoLabel.Position = UDim2.new(0, 12, 0, 46)
InfoLabel.BackgroundTransparency = 1
InfoLabel.Text = "Cấp hiện tại: đang tải..."
InfoLabel.TextColor3 = Color3.fromRGB(160, 220, 255)
InfoLabel.TextXAlignment = Enum.TextXAlignment.Left
InfoLabel.Font = Enum.Font.GothamMedium
InfoLabel.TextSize = 12
InfoLabel.ZIndex = 12
InfoLabel.Parent = MainFrame

task.spawn(function()
	while ScreenGui.Parent do
		local q = LayQuestTheoCap()
		InfoLabel.Text = "Cấp: " .. tostring(LayLevel()) .. " | Quái: " .. q.Mob
		task.wait(2)
	end
end)

-- Vùng cuộn chứa các nút chức năng
local Scroll = Instance.new("ScrollingFrame")
Scroll.Size = UDim2.new(1, -20, 1, -78)
Scroll.Position = UDim2.new(0, 10, 0, 70)
Scroll.BackgroundTransparency = 1
Scroll.BorderSizePixel = 0
Scroll.ScrollBarThickness = 4
Scroll.CanvasSize = UDim2.new(0, 0, 0, 0)
Scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
Scroll.ZIndex = 11
Scroll.Parent = MainFrame

local Layout = Instance.new("UIListLayout")
Layout.Padding = UDim.new(0, 8)
Layout.SortOrder = Enum.SortOrder.LayoutOrder
Layout.Parent = Scroll

local Pad = Instance.new("UIPadding")
Pad.PaddingBottom = UDim.new(0, 8)
Pad.Parent = Scroll

local function TaoNutBatTat(ten, key, thuTu)
	local btn = Instance.new("TextButton")
	btn.LayoutOrder = thuTu
	btn.Size = UDim2.new(1, -6, 0, 36)
	btn.BackgroundColor3 = CaiDat[key] and Color3.fromRGB(28, 145, 88) or Color3.fromRGB(36, 40, 54)
	btn.TextColor3 = Color3.fromRGB(255, 255, 255)
	btn.Font = Enum.Font.GothamSemibold
	btn.TextSize = 13
	btn.Text = ten .. ": " .. (CaiDat[key] and "BẬT" or "TẮT")
	btn.ZIndex = 12
	btn.Parent = Scroll

	Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 8)

	btn.MouseButton1Click:Connect(function()
		CaiDat[key] = not CaiDat[key]
		if not CaiDat.AutoQuest and not CaiDat.AutoChest then
			DungBay()
		end
		btn.Text = ten .. ": " .. (CaiDat[key] and "BẬT" or "TẮT")
		btn.BackgroundColor3 = CaiDat[key] and Color3.fromRGB(28, 145, 88) or Color3.fromRGB(36, 40, 54)
	end)
end

TaoNutBatTat("Tự động nhận & farm nhiệm vụ", "AutoQuest", 1)
TaoNutBatTat("Tự động nhặt rương", "AutoChest", 2)
TaoNutBatTat("Gom quái (Bring Mob)", "BringMob", 3)
TaoNutBatTat("Đánh nhanh (Fast Attack)", "FastAttack", 4)
TaoNutBatTat("Tự động bật Haki vũ trang", "AutoHaki", 5)
TaoNutBatTat("Tự động cầm vũ khí", "AutoEquip", 6)
TaoNutBatTat("Xuyên tường khi bay (NoClip)", "NoClip", 7)

-- Gắn sự kiện kéo & bấm cho Icon VA và Menu
ChoPhepKeo(IconVA, function()
	MainFrame.Visible = not MainFrame.Visible
end)

CloseBtn.MouseButton1Click:Connect(function()
	MainFrame.Visible = false
end)

-- Kéo khung menu bằng thanh tiêu đề
local dangKeoMenu = false
local batDauMenu, viTriMenu
TopBar.InputBegan:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
		dangKeoMenu = true
		batDauMenu = input.Position
		viTriMenu = MainFrame.Position
	end
end)
UserInputService.InputChanged:Connect(function(input)
	if dangKeoMenu and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
		local d = input.Position - batDauMenu
		MainFrame.Position = UDim2.new(
			viTriMenu.X.Scale, viTriMenu.X.Offset + d.X,
			viTriMenu.Y.Scale, viTriMenu.Y.Offset + d.Y
		)
	end
end)
UserInputService.InputEnded:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
		dangKeoMenu = false
	end
end)
