-- [[ VIETANH HUB - BLOX FRUITS (TIẾNG VIỆT) ]]
-- Lưu ý: Cập nhật lại danh sách Quest/Tọa độ nếu game đổi map/NPC.

if not game:IsLoaded() then
    game.Loaded:Wait()
end

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local VirtualUser = game:GetService("VirtualUser")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Player = Players.LocalPlayer

-- Chống AFK
Player.Idled:Connect(function()
    VirtualUser:CaptureController()
    VirtualUser:ClickButton2(Vector2.new())
end)

-- Cấu hình trạng thái
local Config = {
    AutoQuestFarm = false,
    AutoChest = false,
    BringMob = false,
    AutoHaki = false,
    AutoEquip = true,
    AttackDelay = 0.14,
    FarmDistance = 7
}

-- Bảng dữ liệu nhiệm vụ mẫu (bạn có thể bổ sung thêm theo Sea/Level)
local QuestData = {
    {MinLv = 0,   MaxLv = 9,   NpcPos = CFrame.new(1059, 16, 1546),   QuestName = "BanditQuest1", QuestId = 1, MobName = "Bandit",       MobPos = CFrame.new(1145, 17, 1630)},
    {MinLv = 10,  MaxLv = 14,  NpcPos = CFrame.new(-2706, 24, 2104),  QuestName = "JungleQuest",  QuestId = 1, MobName = "Monkey",       MobPos = CFrame.new(-1496, 39, 34)},
    {MinLv = 15,  MaxLv = 29,  NpcPos = CFrame.new(-2706, 24, 2104),  QuestName = "JungleQuest",  QuestId = 2, MobName = "Gorilla",      MobPos = CFrame.new(-1223, 6, -472)},
    {MinLv = 30,  MaxLv = 39,  NpcPos = CFrame.new(-1580, 7, -2986),   QuestName = "BuggyQuest1",  QuestId = 1, MobName = "Pirate",       MobPos = CFrame.new(-1140, 5, -3829)},
    {MinLv = 40,  MaxLv = 59,  NpcPos = CFrame.new(-1580, 7, -2986),   QuestName = "BuggyQuest1",  QuestId = 2, MobName = "Brute",        MobPos = CFrame.new(-1145, 15, -4295)},
}

local function GetLevel()
    local data = Player:FindFirstChild("Data")
    if data and data:FindFirstChild("Level") then
        return data.Level.Value
    end
    return 0
end

local function GetQuestByLevel()
    local lv = GetLevel()
    for _, q in ipairs(QuestData) do
        if lv >= q.MinLv and lv <= q.MaxLv then
            return q
        end
    end
    return QuestData[1]
end

local function TweenTo(targetCFrame)
    local char = Player.Character
    local root = char and char:FindFirstChild("HumanoidRootPart")
    if not root then return end

    local dist = (root.Position - targetCFrame.Position).Magnitude
    if dist < 5 then
        root.CFrame = targetCFrame
        return
    end

    local speed = 260
    local info = TweenInfo.new(dist / speed, Enum.EasingStyle.Linear)
    local tween = TweenService:Create(root, info, {CFrame = targetCFrame})
    tween:Play()
    tween.Completed:Wait()
end

local function EquipWeapon()
    if not Config.AutoEquip then return end
    local char = Player.Character
    local backpack = Player:FindFirstChild("Backpack")
    if not char or not backpack then return end

    local hasTool = char:FindFirstChildOfClass("Tool")
    if hasTool then return end

    for _, tool in ipairs(backpack:GetChildren()) do
        if tool:IsA("Tool") and (tool.ToolTip == "Melee" or tool.Name:lower():find("combat") or tool.Name:lower():find("fighting")) then
            char.Humanoid:EquipTool(tool)
            return
        end
    end
end

local function EnableHaki()
    if not Config.AutoHaki then return end
    local char = Player.Character
    if char and not char:FindFirstChild("HasBuso") then
        local remote = ReplicatedStorage:FindFirstChild("Remotes") and ReplicatedStorage.Remotes:FindFirstChild("CommF_")
        if remote then
            pcall(function()
                remote:InvokeServer("Buso")
            end)
        end
    end
end

local function HasActiveQuest()
    local gui = Player:FindFirstChild("PlayerGui")
    local main = gui and gui:FindFirstChild("Main")
    local questFrame = main and main:FindFirstChild("Quest")
    return questFrame and questFrame.Visible
end

local function TakeQuest(quest)
    local remote = ReplicatedStorage:FindFirstChild("Remotes") and ReplicatedStorage.Remotes:FindFirstChild("CommF_")
    if not remote then return end

    TweenTo(quest.NpcPos * CFrame.new(0, 0, 3))
    pcall(function()
        remote:InvokeServer("StartQuest", quest.QuestName, quest.QuestId)
    end)
end

local function AttackMob(mob)
    EquipWeapon()
    EnableHaki()

    local char = Player.Character
    local tool = char and char:FindFirstChildOfClass("Tool")
    if tool then
        pcall(function()
            tool:Activate()
        end)
    end

    -- Gửi sự kiện đánh cơ bản nếu có
    local net = ReplicatedStorage:FindFirstChild("Modules") and ReplicatedStorage.Modules:FindFirstChild("Net")
    if net then
        local regAttack = net:FindFirstChild("RE/RegisterAttack")
        if regAttack then
            pcall(function()
                regAttack:FireServer(Config.AttackDelay)
            end)
        end
    end
end

local function BringMobs(mobName, centerPos)
    if not Config.BringMob then return end
    local enemies = Workspace:FindFirstChild("Enemies")
    if not enemies then return end

    for _, mob in ipairs(enemies:GetChildren()) do
        if mob.Name == mobName and mob:FindFirstChild("HumanoidRootPart") and mob:FindFirstChild("Humanoid") and mob.Humanoid.Health > 0 then
            local hrp = mob.HumanoidRootPart
            if (hrp.Position - centerPos).Magnitude < 250 then
                hrp.CFrame = CFrame.new(centerPos)
                hrp.CanCollide = false
                mob.Humanoid.WalkSpeed = 0
                mob.Humanoid.JumpPower = 0
            end
        end
    end
end

-- Vòng lặp Tự động nhận nhiệm vụ & farm
task.spawn(function()
    while task.wait(0.25) do
        if Config.AutoQuestFarm then
            pcall(function()
                local quest = GetQuestByLevel()
                if not HasActiveQuest() then
                    TakeQuest(quest)
                    task.wait(0.6)
                end

                local enemies = Workspace:FindFirstChild("Enemies")
                local targetMob = nil

                if enemies then
                    for _, mob in ipairs(enemies:GetChildren()) do
                        if mob.Name == quest.MobName and mob:FindFirstChild("HumanoidRootPart") and mob:FindFirstChild("Humanoid") and mob.Humanoid.Health > 0 then
                            targetMob = mob
                            break
                        end
                    end
                end

                if targetMob then
                    local mobPos = targetMob.HumanoidRootPart.Position
                    BringMobs(quest.MobName, mobPos)
                    TweenTo(CFrame.new(mobPos + Vector3.new(0, Config.FarmDistance, 0)))
                    AttackMob(targetMob)
                else
                    TweenTo(quest.MobPos)
                end
            end)
        end
    end
end)

-- Vòng lặp Tự động nhặt rương
task.spawn(function()
    while task.wait(0.35) do
        if Config.AutoChest and not Config.AutoQuestFarm then
            pcall(function()
                local nearestChest, nearestDist = nil, math.huge
                local char = Player.Character
                local root = char and char:FindFirstChild("HumanoidRootPart")
                if not root then return end

                for _, obj in ipairs(Workspace:GetDescendants()) do
                    if obj:IsA("BasePart") and obj.Name:lower():find("chest") and obj.Transparency < 1 then
                        local d = (root.Position - obj.Position).Magnitude
                        if d < nearestDist then
                            nearestDist = d
                            nearestChest = obj
                        end
                    end
                end

                if nearestChest then
                    TweenTo(nearestChest.CFrame + Vector3.new(0, 2, 0))
                end
            end)
        end
    end
end)

-- [[ GIAO DIỆN TIẾNG VIỆT ]]
local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "VietAnhBloxFruitUI"
ScreenGui.ResetOnSpawn = false
ScreenGui.Parent = Player:WaitForChild("PlayerGui")

local MainFrame = Instance.new("Frame")
MainFrame.Size = UDim2.new(0, 340, 0, 270)
MainFrame.Position = UDim2.new(0.5, -170, 0.5, -135)
MainFrame.BackgroundColor3 = Color3.fromRGB(24, 26, 33)
MainFrame.BorderSizePixel = 0
MainFrame.Active = true
MainFrame.Draggable = true
MainFrame.Parent = ScreenGui

local UICorner = Instance.new("UICorner")
UICorner.CornerRadius = UDim.new(0, 10)
UICorner.Parent = MainFrame

local Title = Instance.new("TextLabel")
Title.Size = UDim2.new(1, -45, 0, 40)
Title.Position = UDim2.new(0, 14, 0, 0)
Title.BackgroundTransparency = 1
Title.Text = "VIỆT ANH HUB - BLOX FRUIT"
Title.TextColor3 = Color3.fromRGB(255, 255, 255)
Title.TextXAlignment = Enum.TextXAlignment.Left
Title.Font = Enum.Enum.Font.GothamBold
Title.TextSize = 15
Title.Parent = MainFrame

local ToggleBtn = Instance.new("TextButton")
ToggleBtn.Size = UDim2.new(0, 32, 0, 28)
ToggleBtn.Position = UDim2.new(1, -40, 0, 6)
ToggleBtn.BackgroundColor3 = Color3.fromRGB(45, 50, 64)
ToggleBtn.Text = "-"
ToggleBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
ToggleBtn.Font = Enum.Enum.Font.GothamBold
ToggleBtn.TextSize = 18
ToggleBtn.Parent = MainFrame

local Container = Instance.new("Frame")
Container.Size = UDim2.new(1, -24, 1, -54)
Container.Position = UDim2.new(0, 12, 0, 46)
Container.BackgroundTransparency = 1
Container.Parent = MainFrame

local ListLayout = Instance.new("UIListLayout")
ListLayout.Padding = UDim.new(0, 8)
ListLayout.Parent = Container

local minimized = false
ToggleBtn.MouseButton1Click:Connect(function()
    minimized = not minimized
    Container.Visible = not minimized
    MainFrame.Size = minimized and UDim2.new(0, 340, 0, 40) or UDim2.new(0, 340, 0, 270)
    ToggleBtn.Text = minimized and "+" or "-"
end)

local function CreateToggle(text, key)
    local btn = Instance.new("TextButton")
    btn.Size = UDim2.new(1, 0, 0, 36)
    btn.BackgroundColor3 = Color3.fromRGB(36, 40, 52)
    btn.TextColor3 = Color3.fromRGB(235, 235, 235)
    btn.Font = Enum.Enum.Font.GothamSemibold
    btn.TextSize = 13
    btn.Text = text .. ": TẮT"
    btn.Parent = Container

    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0, 7)
    corner.Parent = btn

    btn.MouseButton1Click:Connect(function()
        Config[key] = not Config[key]
        if Config[key] then
            btn.Text = text .. ": BẬT"
            btn.BackgroundColor3 = Color3.fromRGB(32, 130, 82)
        else
            btn.Text = text .. ": TẮT"
            btn.BackgroundColor3 = Color3.fromRGB(36, 40, 52)
        end
    end)
end

CreateToggle("Tự động nhận & farm nhiệm vụ", "AutoQuestFarm")
CreateToggle("Tự động nhặt rương", "AutoChest")
CreateToggle("Gom quái (Bring Mob)", "BringMob")
CreateToggle("Tự động bật Haki vũ trang", "AutoHaki")
CreateToggle("Tự động cầm vũ khí cận chiến", "AutoEquip")
