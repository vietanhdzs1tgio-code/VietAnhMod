-- [[ VIETANH HUB - BLOX FRUITS (BẢN LÀM LẠI) ]]
if not game:IsLoaded() then game.Loaded:Wait() end

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local VirtualUser = game:GetService("VirtualUser")
local Workspace = game:GetService("Workspace")

local Player = Players.LocalPlayer
Player.Idled:Connect(function()
	VirtualUser:CaptureController()
	VirtualUser:ClickButton2(Vector2.new())
end)

local CaiDat = {
	AutoQuest = false,
	AutoChest = false,
	BringMob = false,
	AutoHaki = false,
	AutoEquip = true,
	TocDoBay = 260,
	DoCaoFarm = 7
}

-- Bảng nhiệm vụ mẫu (cập nhật thêm NPC/Quái/CFrame theo Sea/Level hiện tại)
local NhiemVu = {
	{MinLv = 0,  MaxLv = 9,  NpcPos = CFrame.new(1059, 16, 1546),  TenQuest = "BanditQuest1", Id = 1, Mob = "Bandit",  MobPos = CFrame.new(1145, 17, 1630)},
	{MinLv = 10, MaxLv = 14, NpcPos = CFrame.new(-2706, 24, 2104), TenQuest = "JungleQuest",  Id = 1, Mob = "Monkey",  MobPos = CFrame.new(-1496, 39, 34)},
	{MinLv = 15, MaxLv = 29, NpcPos = CFrame.new(-2706, 24, 2104), TenQuest = "JungleQuest",  Id = 2, Mob = "Gorilla", MobPos = CFrame.new(-1223, 6, -472)},
	{MinLv = 30, MaxLv = 39, NpcPos = CFrame.new(-1580, 7, -2986),  TenQuest = "BuggyQuest1",  Id = 1, Mob = "Pirate",  MobPos = CFrame.new(-1140, 5, -3829)},
	{MinLv = 40, MaxLv = 59, NpcPos = CFrame.new(-1580, 7, -2986),  TenQuest = "BuggyQuest1",  Id = 2, Mob = "Brute",   MobPos = CFrame.new(-1145, 15, -4295)},
}

local function LayLevel()
	local data = Player:FindFirstChild("Data")
	return (data and data:FindFirstChild("Level")) and data.Level.Value or 0
end

local function LayQuest()
	local lv = LayLevel()
	for _, q in ipairs(NhiemVu) do
		if lv >= q.MinLv and lv <= q.MaxLv then return q end
	end
	return NhiemVu[1]
end

local DangBay = false
local function BayDen(cf)
	local char = Player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if not root or DangBay then return end

	local kc = (root.Position - cf.Position).Magnitude
	if kc < 5 then root.CFrame = cf return end

	DangBay = true
	local tween = TweenService:Create(root, TweenInfo.new(kc / CaiDat.TocDoBay, Enum.EasingStyle.Linear), {CFrame = cf})
	tween:Play()
	tween.Completed:Wait()
	DangBay = false
end

local function CoQuestChua()
	local gui = Player:FindFirstChild("PlayerGui")
	local q = gui and gui:FindFirstChild("Main") and gui.Main:FindFirstChild("Quest")
	return q and q.Visible
end

local function NhanQuest(q)
	local remote = ReplicatedStorage:FindFirstChild("Remotes") and ReplicatedStorage.Remotes:FindFirstChild("CommF_")
	if not remote then return end
	BayDen(q.NpcPos * CFrame.new(0, 0, 3))
	pcall(function() remote:InvokeServer("StartQuest", q.TenQuest, q.Id) end)
end

local function CamVuKhi()
	if not CaiDat.AutoEquip then return end
	local char = Player.Character
	local bp = Player:FindFirstChild("Backpack")
	if not char or not bp or char:FindFirstChildOfClass("Tool") then return end
	for _, t in ipairs(bp:GetChildren()) do
		if t:IsA("Tool") and (t.ToolTip == "Melee" or t.Name:lower():find("combat")) then
			char.Humanoid:EquipTool(t)
			return
		end
	end
end

local function BatHaki()
	if not CaiDat.AutoHaki then return end
	local char = Player.Character
	if char and not char:FindFirstChild("HasBuso") then
		local remote = ReplicatedStorage:FindFirstChild("Remotes") and ReplicatedStorage.Remotes:FindFirstChild("CommF_")
		if remote then pcall(function() remote:InvokeServer("Buso") end) end
	end
end

local function GomQuai(tenMob, tam)
	if not CaiDat.BringMob then return end
	local enemies = Workspace:FindFirstChild("Enemies")
	if not enemies then return end
	for _, m in ipairs(enemies:GetChildren()) do
		local hrp = m:FindFirstChild("HumanoidRootPart")
		local hum = m:FindFirstChild("Humanoid")
		if m.Name == tenMob and hrp and hum and hum.Health > 0 and (hrp.Position - tam).Magnitude < 250 then
			hrp.CFrame = CFrame.new(tam)
			hrp.CanCollide = false
			hum.WalkSpeed = 0
		end
	end
end

local function DanhQuai()
	CamVuKhi()
	BatHaki()
	local tool = Player.Character and Player.Character:FindFirstChildOfClass("Tool")
	if tool then pcall(function() tool:Activate() end) end
end

-- Auto nhận & farm nhiệm vụ
task.spawn(function()
	while task.wait(0.25) do
		if CaiDat.AutoQuest then
			pcall(function()
				local q = LayQuest()
				if not CoQuestChua() then
					NhanQuest(q)
					task.wait(0.6)
				end
				local enemies = Workspace:FindFirstChild("Enemies")
				local mucTieu
				if enemies then
					for _, m in ipairs(enemies:GetChildren()) do
						local hrp = m:FindFirstChild("HumanoidRootPart")
						local hum = m:FindFirstChild("Humanoid")
						if m.Name == q.Mob and hrp and hum and hum.Health > 0 then
							mucTieu = m
							break
						end
					end
				end
				if mucTieu then
					local pos = mucTieu.HumanoidRootPart.Position
					GomQuai(q.Mob, pos)
					BayDen(CFrame.new(pos + Vector3.new(0, CaiDat.DoCaoFarm, 0)))
					DanhQuai()
				else
					BayDen(q.MobPos)
				end
			end)
		end
	end
end)

-- Auto nhặt rương
task.spawn(function()
	while task.wait(0.35) do
		if CaiDat.AutoChest and not CaiDat.AutoQuest then
			pcall(function()
				local root = Player.Character and Player.Character:FindFirstChild("HumanoidRootPart")
				if not root then return end
				local ganNhat, kcGan = nil, math.huge
				for _, obj in ipairs(Workspace:GetDescendants()) do
					if obj:IsA("BasePart") and obj.Name:lower():find("chest") and obj.Transparency < 1 then
						local d = (root.Position - obj.Position).Magnitude
						if d < kcGan then kcGan, ganNhat = d, obj end
					end
				end
				if ganNhat then BayDen(ganNhat.CFrame + Vector3.new(0, 2, 0)) end
			end)
		end
	end
end)

-- Giao diện tiếng Việt
local gui = Instance.new("ScreenGui")
gui.Name = "VietAnhHubUI"
gui.ResetOnSpawn = false
gui.Parent = Player:WaitForChild("PlayerGui")

local frame = Instance.new("Frame")
frame.Size = UDim2.new(0, 320, 0, 250)
frame.Position = UDim2.new(0.5, -160, 0.5, -125)
frame.BackgroundColor3 = Color3.fromRGB(22, 24, 30)
frame.Active = true
frame.Draggable = true
frame.Parent = gui
Instance.new("UICorner", frame).CornerRadius = UDim.new(0, 10)

local title = Instance.new("TextLabel")
title.Size = UDim2.new(1, -45, 0, 38)
title.Position = UDim2.new(0, 12, 0, 0)
title.BackgroundTransparency = 1
title.Text = "VIỆT ANH HUB - BLOX FRUIT"
title.TextColor3 = Color3.new(1, 1, 1)
title.TextXAlignment = Enum.TextXAlignment.Left
title.Font = Enum.Enum.Font.GothamBold
title.TextSize = 14
title.Parent = frame

local list = Instance.new("Frame")
list.Size = UDim2.new(1, -24, 1, -50)
list.Position = UDim2.new(0, 12, 0, 42)
list.BackgroundTransparency = 1
list.Parent = frame

local layout = Instance.new("UIListLayout", list)
layout.Padding = UDim.new(0, 7)

local function TaoNut(ten, key)
	local b = Instance.new("TextButton")
	b.Size = UDim2.new(1, 0, 0, 34)
	b.BackgroundColor3 = Color3.fromRGB(36, 40, 50)
	b.TextColor3 = Color3.new(1, 1, 1)
	b.Font = Enum.Enum.Font.GothamSemibold
	b.TextSize = 13
	b.Text = ten .. ": TẮT"
	b.Parent = list
	Instance.new("UICorner", b).CornerRadius = UDim.new(0, 7)

	b.MouseButton1Click:Connect(function()
		CaiDat[key] = not CaiDat[key]
		b.Text = ten .. ": " .. (CaiDat[key] and "BẬT" or "TẮT")
		b.BackgroundColor3 = CaiDat[key] and Color3.fromRGB(30, 130, 80) or Color3.fromRGB(36, 40, 50)
	end)
end

TaoNut("Tự động nhận & farm nhiệm vụ", "AutoQuest")
TaoNut("Tự động nhặt rương", "AutoChest")
TaoNut("Gom quái", "BringMob")
TaoNut("Tự động bật Haki", "AutoHaki")
TaoNut("Tự động cầm vũ khí", "AutoEquip")
