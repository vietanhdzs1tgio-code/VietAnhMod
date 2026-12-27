-- VA Hub v13 - Farm Nhanh + Dame To
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local VirtualUser = game:GetService("VirtualUser")
local VirtualInputManager = game:GetService("VirtualInputManager")

local LocalPlayer = Players.LocalPlayer
local PlayerGui = LocalPlayer:WaitForChild("PlayerGui")

if PlayerGui:FindFirstChild("VA_Hub_Gui") then
    PlayerGui.VA_Hub_Gui:Destroy()
end

local State = {
    AutoFarm = false,
    PullMobs = true,
    SpeedHack = false,
    Noclip = false,
    AutoFruit = false,
    ESP = false,
}

local QuestTable = {
    { MinLv = 0,   MaxLv = 9,   Name = "BanditQuest1", Id = 1, Keys = { "bandit" } },
    { MinLv = 10,  MaxLv = 29,  Name = "JungleQuest",  Id = 1, Keys = { "monkey", "gorilla" } },
    { MinLv = 30,  MaxLv = 59,  Name = "BuggyQuest1",  Id = 1, Keys = { "pirate", "brute" } },
    { MinLv = 60,  MaxLv = 89,  Name = "DesertQuest",  Id = 1, Keys = { "desert", "bandit" } },
    { MinLv = 90,  MaxLv = 119, Name = "SnowQuest",    Id = 1, Keys = { "snow", "snowman" } },
}

local LastQuestTime = 0
local LockedPos = nil
local LockedTarget = nil
local LastSkillTime = 0

local ScreenGui = Instance.new("ScreenGui", PlayerGui)
ScreenGui.Name = "VA_Hub_Gui"
ScreenGui.ResetOnSpawn = false

local Circle = Instance.new("TextButton", ScreenGui)
Circle.Size = UDim2.new(0, 58, 0, 58)
Circle.Position = UDim2.new(0, 12, 0.72, 0)
Circle.BackgroundColor3 = Color3.fromRGB(16, 20, 32)
Circle.TextColor3 = Color3.fromRGB(0, 235, 255)
Circle.Text = "VA"
Circle.Font = Enum.Font.GothamBlack
Circle.TextSize = 20
Circle.Active = true
Circle.Draggable = true
Instance.new("UICorner", Circle).CornerRadius = UDim.new(1, 0)
local st = Instance.new("UIStroke", Circle)
st.Color = Color3.fromRGB(0, 235, 255)
st.Thickness = 2

local Menu = Instance.new("Frame", ScreenGui)
Menu.Size = UDim2.new(0, 310, 0, 340)
Menu.Position = UDim2.new(0, 82, 0.22, 0)
Menu.BackgroundColor3 = Color3.fromRGB(15, 17, 25)
Menu.Visible = false
Menu.Active = true
Menu.Draggable = true
Instance.new("UICorner", Menu).CornerRadius = UDim.new(0, 12)

local Title = Instance.new("TextLabel", Menu)
Title.Size = UDim2.new(1, -16, 0, 30)
Title.Position = UDim2.new(0, 8, 0, 6)
Title.BackgroundTransparency = 1
Title.Text = "VA HUB v13 - FARM NHANH"
Title.TextColor3 = Color3.fromRGB(0, 235, 255)
Title.Font = Enum.Font.GothamBold
Title.TextSize = 14

Circle.MouseButton1Click:Connect(function() Menu.Visible = not Menu.Visible end)

local function MakeBtn(idx, text, key)
    local b = Instance.new("TextButton", Menu)
    b.Size = UDim2.new(1, -24, 0, 40)
    b.Position = UDim2.new(0, 12, 0, 42 + (idx - 1) * 46)
    b.TextColor3 = Color3.fromRGB(255, 255, 255)
    b.Font = Enum.Font.GothamBold
    b.TextSize = 12
    Instance.new("UICorner", b).CornerRadius = UDim.new(0, 8)

    local function Refresh()
        local on = State[key]
        b.Text = string.format("%s: %s", text, on and "ON" or "OFF")
        b.BackgroundColor3 = on and Color3.fromRGB(30, 185, 95) or Color3.fromRGB(190, 45, 55)
    end
    Refresh()

    b.MouseButton1Click:Connect(function()
        State[key] = not State[key]
        Refresh()
    end)
end

MakeBtn(1, "Auto Farm (Nhanh)", "AutoFarm")
MakeBtn(2, "Keo quai", "PullMobs")
MakeBtn(3, "Chay sieu nhanh (Speed)", "SpeedHack")
MakeBtn(4, "Di xuyen tuong (Noclip)", "Noclip")
MakeBtn(5, "Tu dong nhat trai", "AutoFruit")
MakeBtn(6, "ESP Nguoi + Quai + Trai", "ESP")

local function GetLevel()
    local data = LocalPlayer:FindFirstChild("Data")
    local lv = data and data:FindFirstChild("Level")
    return lv and lv.Value or 1
end

local function GetQuestByLevel(lv)
    for _, q in ipairs(QuestTable) do
        if lv >= q.MinLv and lv <= q.MaxLv then return q end
    end
    return QuestTable[#QuestTable]
end

local function MatchMob(name, keys)
    local low = string.lower(name or "")
    for _, k in ipairs(keys) do
        if string.find(low, k, 1, true) then return true end
    end
    return false
end

local function EquipCombat()
    local c = LocalPlayer.Character
    local bp = LocalPlayer:FindFirstChild("Backpack")
    if not c or not bp then return nil end

    local active = c:FindFirstChildOfClass("Tool")
    if active then return active end

    for _, t in ipairs(bp:GetChildren()) do
        if t:IsA("Tool") then
            local name = string.lower(t.Name)
            if t.ToolTip == "Melee" or string.find(name, "combat") or string.find(name, "võ") or string.find(name, "sword") then
                t.Parent = c
                task.wait(0.02)
                return t
            end
        end
    end
    return nil
end

local function FireM1(tool)
    if tool then
        pcall(function() tool:Activate() end)
    end

    pcall(function()
        local cam = Workspace.CurrentCamera
        local size = cam.ViewportSize
        local pos = Vector2.new(size.X / 2, size.Y / 2)
        VirtualUser:CaptureController()
        VirtualUser:ClickButton1(pos, cam.CFrame)
    end)

    pcall(function()
        VirtualInputManager:SendMouseButtonEvent(0, 0, 0, true, game, 1)
        task.wait()
        VirtualInputManager:SendMouseButtonEvent(0, 0, 0, false, game, 1)
    end)
end

local function UseSkills()
    if os.clock() - LastSkillTime < 1.2 then return end
    LastSkillTime = os.clock()

    local keys = {Enum.KeyCode.Z, Enum.KeyCode.X, Enum.KeyCode.C, Enum.KeyCode.V, Enum.KeyCode.F}
    for _, key in ipairs(keys) do
        pcall(function()
            VirtualInputManager:SendKeyEvent(true, key, false, game)
            task.wait(0.03)
            VirtualInputManager:SendKeyEvent(false, key, false, game)
        end)
        task.wait(0.05)
    end
end

RunService.Stepped:Connect(function()
    local c = LocalPlayer.Character
    if not c then return end
    local h = c:FindFirstChildOfClass("Humanoid")
    if h and State.SpeedHack then
        h.WalkSpeed = 150
    end
    if State.Noclip or State.AutoFarm then
        for _, p in ipairs(c:GetDescendants()) do
            if p:IsA("BasePart") then
                p.CanCollide = false
            end
        end
    end
end)

-- ==================== FARM NHANH + DAME TO ====================
task.spawn(function()
    while task.wait(0.045) do
        if not State.AutoFarm then
            LockedPos = nil
            LockedTarget = nil
            continue
        end

        local c = LocalPlayer.Character
        local root = c and c:FindFirstChild("HumanoidRootPart")
        if not root then continue end

        local q = GetQuestByLevel(GetLevel())
        local tool = EquipCombat()
        local enemies = Workspace:FindFirstChild("Enemies")
        if not enemies then continue end

        -- Kiểm tra quái đang khóa
        local needNewTarget = true
        if LockedTarget and LockedTarget.Parent then
            local hum = LockedTarget:FindFirstChildOfClass("Humanoid")
            if hum and hum.Health > 0 then
                needNewTarget = false
            end
        end

        if needNewTarget then
            local targets = {}

            for _, m in ipairs(enemies:GetChildren()) do
                local h = m:FindFirstChildOfClass("Humanoid")
                local mr = m:FindFirstChild("HumanoidRootPart")
                if h and h.Health > 0 and mr then
                    local isMatch = MatchMob(m.Name, q.Keys)
                    local dist = (mr.Position - root.Position).Magnitude
                    table.insert(targets, {
                        model = m,
                        r = mr,
                        d = dist,
                        match = isMatch
                    })
                end
            end

            if #targets == 0 then
                LockedPos = nil
                LockedTarget = nil
                continue
            end

            table.sort(targets, function(a, b)
                if a.match ~= b.match then return a.match end
                return a.d < b.d
            end)

            local nearest = targets[1]
            LockedTarget = nearest.model
            LockedPos = nearest.r.CFrame * CFrame.new(0, 9.8, 0) -- cao hơn chút
        end

        -- Đứng im
        if LockedPos then
            root.AssemblyLinearVelocity = Vector3.zero
            root.CFrame = LockedPos
        end

        -- Kéo quái mạnh
        if State.PullMobs and LockedTarget then
            local targetRoot = LockedTarget:FindFirstChild("HumanoidRootPart")
            if targetRoot then
                local count = 0
                for _, m in ipairs(enemies:GetChildren()) do
                    if count >= 10 then break end
                    local h = m:FindFirstChildOfClass("Humanoid")
                    local mr = m:FindFirstChild("HumanoidRootPart")
                    if h and h.Health > 0 and mr and MatchMob(m.Name, q.Keys) then
                        local ang = (count / 10) * math.pi * 2
                        local slot = targetRoot.Position + Vector3.new(math.cos(ang) * 2.8, 0, math.sin(ang) * 2.8)
                        pcall(function()
                            mr.CanCollide = false
                            mr.AssemblyLinearVelocity = Vector3.zero
                            mr.CFrame = CFrame.new(slot)
                        end)
                        count = count + 1
                    end
                end
            end
        end

        -- Đánh siêu nhanh
        for i = 1, 7 do
            FireM1(tool)
            task.wait(0.008)
        end

        -- Dùng skill
        UseSkills()

        -- Nhận quest
        if os.clock() - LastQuestTime > 3 then
            LastQuestTime = os.clock()
            local remotes = ReplicatedStorage:FindFirstChild("Remotes")
            if remotes then
                local commF = remotes:FindFirstChild("CommF_")
                if commF then
                    pcall(function()
                        commF:InvokeServer("StartQuest", q.Name, q.Id)
                    end)
                end
            end
        end
    end
end)

-- Auto Fruit
task.spawn(function()
    while task.wait(1) do
        if State.AutoFruit then
            local root = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
            if root then
                for _, item in ipairs(Workspace:GetChildren()) do
                    if item:IsA("Tool") and item:FindFirstChild("Handle") then
                        root.CFrame = item.Handle.CFrame + Vector3.new(0, 2, 0)
                        task.wait(0.2)
                    end
                end
            end
        end
    end
end)

-- ESP
task.spawn(function()
    while task.wait(2.5) do
        for _, o in ipairs(Workspace:GetDescendants()) do
            if o.Name == "VA_HL" then o:Destroy() end
        end
        if not State.ESP then continue end

        for _, plr in ipairs(Players:GetPlayers()) do
            if plr ~= LocalPlayer and plr.Character then
                local hl = Instance.new("Highlight", plr.Character)
                hl.Name = "VA_HL"
                hl.FillColor = Color3.fromRGB(255, 65, 65)
            end
        end

        local enemies = Workspace:FindFirstChild("Enemies")
        if enemies then
            for _, m in ipairs(enemies:GetChildren()) do
                local h = m:FindFirstChildOfClass("Humanoid")
                if h and h.Health > 0 then
                    local hl = Instance.new("Highlight", m)
                    hl.Name = "VA_HL"
                    hl.FillColor = Color3.fromRGB(255, 175, 0)
                    hl.FillTransparency = 0.7
                end
            end
        end

        for _, item in ipairs(Workspace:GetChildren()) do
            if item:IsA("Tool") and string.find(string.lower(item.Name), "fruit") then
                local hl = Instance.new("Highlight", item)
                hl.Name = "VA_HL"
                hl.FillColor = Color3.fromRGB(80, 255, 150)
            end
        end
    end
end)
