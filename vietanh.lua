-- VietAnh Hub v6 | Bay tween + Auto Quest đúng quái + Auto Attack
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunS = game:GetService("RunService")
local WS = game:GetService("Workspace")
local UIS = game:GetService("UserInputService")
local VIM = game:GetService("VirtualInputManager")
local VU = game:GetService("VirtualUser")
local TweenService = game:GetService("TweenService")
local SG = game:GetService("StarterGui")

local LP = Players.LocalPlayer
local Remotes = RS:FindFirstChild("Remotes")
local CommF = Remotes and Remotes:FindFirstChild("CommF_")

local State = {
    AutoQuest = false,
    AutoAttack = false,
    AutoChest = false,
    AutoFruit = false,
    GodMode = false,
    NoClip = false,
    AutoBuso = false,
    AutoObs = false,
    AutoBuyAbility = false,
    AutoRaceReroll = false,
    ESP = { Enemies = false, Chests = false, Fruits = false, Players = false },
    FarmRange = 400,
    Flying = false,
    CurrentTarget = nil,
}

local function getRoot() local c = LP.Character; return c and c:FindFirstChild("HumanoidRootPart") end
local function getHum() local c = LP.Character; return c and c:FindFirstChildOfClass("Humanoid") end

local function getLevel()
    local ok, lvl = pcall(function() return LP.Data.Level.Value end)
    if ok and lvl then return lvl end
    local ls = LP:FindFirstChild("leaderstats")
    return ls and ls:FindFirstChild("Level") and ls.Level.Value or 1
end

-- ═══════════════════════════════════════
-- DANH SÁCH QUEST: { min, max, tên quái (để target), tên quest (để nhận), vị trí NPC giao quest }
-- ═══════════════════════════════════════
local Quests = {
    {1,9,"Bandit","Bandit",Vector3.new(-1146,13,-1602)},
    {10,29,"Monkey","Monkey",Vector3.new(-1140,13,-1560)},
    {30,59,"Gorilla","Gorilla",Vector3.new(-1130,13,-1500)},
    {60,99,"Pirate","Pirate",Vector3.new(-1310,15,-1130)},
    {100,149,"Brute","Brute",Vector3.new(-2070,15,-1430)},
    {150,199,"Desert Bandit","Desert Bandit",Vector3.new(-1900,15,-1620)},
    {200,299,"Desert Officer","Desert Officer",Vector3.new(-1900,15,-1620)},
    {300,399,"Snow Bandit","Snow Bandit",Vector3.new(200,15,-2000)},
    {400,499,"Snowman","Snowman",Vector3.new(200,15,-2000)},
    {500,699,"Sky Bandit","Sky Bandit",Vector3.new(-1500,200,200)},
    {700,899,"Marine","Marine",Vector3.new(-4000,60,4000)},
    {900,1199,"Jungle Pirate","Jungle Pirate",Vector3.new(-1600,60,-1200)},
    {1200,1499,"Raider","Raider",Vector3.new(-1900,60,-1600)},
    {1500,1799,"Mercenary","Mercenary",Vector3.new(2500,60,-2000)},
    {1800,2099,"Snow Trooper","Snow Trooper",Vector3.new(200,60,-2000)},
    {2100,2399,"Pirate","Pirate",Vector3.new(2500,60,3000)},
    {2400,2799,"Marine Captain","Marine Captain",Vector3.new(5000,60,3000)},
    {2800,3200,"Viking","Viking",Vector3.new(2000,60,2000)},
}

local function questFor(lvl)
    for _, q in ipairs(Quests) do
        if lvl >= q[1] and lvl <= q[2] then return q end
    end
    return Quests[#Quests]
end

-- ═══════════════════════════════════════
-- BAY TWEEN (không teleport)
-- ═══════════════════════════════════════
local flyTween = nil

local function flyTo(pos, speed)
    local root = getRoot()
    local hum = getHum()
    if not root or not hum then return end
    if State.Flying then return end
    State.Flying = true

    speed = speed or 120
    local start = root.Position
    local dist = (pos - start).Magnitude
    if dist < 5 then State.Flying = false; return end

    local duration = math.clamp(dist / speed, 0.4, 12)
    hum.PlatformStand = true
    root.Anchored = true
    root.Velocity = Vector3.zero

    local info = TweenInfo.new(duration, Enum.EasingStyle.Linear)
    local goal = { CFrame = CFrame.new(pos) }
    if flyTween then flyTween:Cancel() end
    flyTween = TweenService:Create(root, info, goal)

    local done = false
    flyTween.Completed:Connect(function() done = true end)
    flyTween:Play()

    -- giữ nhân vật bay trong suốt tween (không rơi)
    task.spawn(function()
        while not done and State.Flying do
            task.wait(0.05)
            if root then
                root.Velocity = Vector3.zero
            end
        end
        if root then root.Anchored = false end
        hum.PlatformStand = false
        State.Flying = false
    end)
end

-- ═══════════════════════════════════════
-- QUÉT QUÁI ĐÚNG TÊN QUEST
-- ═══════════════════════════════════════
local function isEnemy(v)
    if not v:IsA("Model") or v == LP.Character then return false end
    if Players:GetPlayerFromCharacter(v) then return false end
    local h = v:FindFirstChildOfClass("Humanoid")
    local r = v:FindFirstChild("HumanoidRootPart")
    if not h or not r or h.Health <= 0 then return false end
    return r.Position.Y > -300 and r.Position.Y < 800
end

local function scanEnemies(nameFilter)
    local t = {}
    for _, v in ipairs(WS:GetChildren()) do
        if isEnemy(v) then
            if not nameFilter or v.Name:lower():find(nameFilter:lower(), 1, true) then
                table.insert(t, v)
            end
        end
    end
    return t
end

local function scanAllEnemies()
    local t = {}
    for _, fn in ipairs({"Enemies","NPCs","Mobs"}) do
        local f = WS:FindFirstChild(fn)
        if f then for _, v in ipairs(f:GetChildren()) do if isEnemy(v) then table.insert(t, v) end end end
    end
    if #t == 0 then
        for _, v in ipairs(WS:GetChildren()) do if isEnemy(v) then table.insert(t, v) end end
    end
    return t
end

local function scanChests()
    local t = {}
    for _, v in ipairs(WS:GetDescendants()) do
        if v:IsA("BasePart") and (v.Name == "Chest" or v.Name == "Treasure Chest") then table.insert(t, v) end
    end
    return t
end

local function scanFruits()
    local t = {}
    for _, v in ipairs(WS:GetChildren()) do
        if (v:IsA("Tool") or v:IsA("Model")) and v.Name:lower():find("fruit") then
            local h = v:FindFirstChild("Handle")
            if h then table.insert(t, {tool = v, handle = h}) end
        end
    end
    return t
end

local function nearestByName(nameFilter, range)
    local r = getRoot(); if not r then return nil end
    local best, d0 = nil, range or 400
    for _, e in ipairs(scanEnemies(nameFilter)) do
        local er = e:FindFirstChild("HumanoidRootPart")
        if er then
            local d = (er.Position - r.Position).Magnitude
            if d < d0 then best, d0 = e, d end
        end
    end
    return best
end

-- ═══════════════════════════════════════
-- ĐÁNH QUÁI (VirtualUser M1 + tool)
-- ═══════════════════════════════════════
local function attackOnce()
    local c = LP.Character
    local tool = c and c:FindFirstChildOfClass("Tool")
    if tool then
        pcall(function() tool:Activate() end)
        local lcr = tool:FindFirstChild("LeftClickRemote")
        if lcr and lcr:IsA("RemoteEvent") then pcall(function() lcr:FireServer() end) end
    else
        if Remotes then
            local cb = Remotes:FindFirstChild("Combat")
            if cb and cb:IsA("RemoteEvent") then pcall(function() cb:FireServer("M1") end) end
        end
    end
    pcall(function()
        VU:CaptureController()
        VU:ClickButton1(Vector2.new(0, 0))
    end)
end

local function attackEnemy(e)
    local r = getRoot(); if not r or not e then return end
    local er = e:FindFirstChild("HumanoidRootPart"); if not er then return end
    local above = er.Position + Vector3.new(0, 15, 0)
    if (r.Position - above).Magnitude > 10 then
        flyTo(above, 180)
    end
    -- đánh liên tục khi đã tới gần
    task.spawn(function()
        for _ = 1, 4 do
            if not e.Parent or not e:FindFirstChildOfClass("Humanoid") or e:FindFirstChildOfClass("Humanoid").Health <= 0 then break end
            attackOnce()
            task.wait(0.1)
        end
    end)
end

-- ═══════════════════════════════════════
-- NHẬN QUEST TỰ ĐỘNG
-- ═══════════════════════════════════════
local function startQuest(q)
    if not CommF then return end
    pcall(function()
        CommF:InvokeServer("StartQuest", q[4], q[1])
    end)
end

local function goQuestNPC(q)
    flyTo(q[5] + Vector3.new(0, 5, 0), 150)
    task.wait(0.4)
    startQuest(q)
end

-- ═══════════════════════════════════════
-- LOOP AUTO QUEST
-- ═══════════════════════════════════════
task.spawn(function()
    while task.wait(2) do
        if State.AutoQuest and not State.Flying then
            local lvl = getLevel()
            local q = questFor(lvl)
            if q then
                -- tìm quái đúng tên quest
                local e = nearestByName(q[3], State.FarmRange)
                if e then
                    State.CurrentTarget = e
                    attackEnemy(e)
                else
                    -- chưa thấy quái → bay tới NPC nhận quest nếu chưa có quest
                    local r = getRoot()
                    if r and (r.Position - q[5]).Magnitude > 60 then
                        goQuestNPC(q)
                    end
                end
            end
        end
    end
end)

-- ═══════════════════════════════════════
-- LOOP AUTO ATTACK (đánh quái gần nhất)
-- ═══════════════════════════════════════
task.spawn(function()
    while task.wait(0.2) do
        if State.AutoAttack and not State.Flying then
            local list = scanAllEnemies()
            local r = getRoot()
            if r and #list > 0 then
                local best, d0 = nil, State.FarmRange
                for _, e in ipairs(list) do
                    local er = e:FindFirstChild("HumanoidRootPart")
                    if er then
                        local d = (er.Position - r.Position).Magnitude
                        if d < d0 then best, d0 = e, d end
                    end
                end
                if best then attackEnemy(best) end
            end
        end
    end
end)

-- ═══════════════════════════════════════
-- AUTO CHEST / FRUIT
-- ═══════════════════════════════════════
task.spawn(function()
    while task.wait(0.6) do
        if State.AutoChest and not State.Flying then
            local r = getRoot()
            if r then
                local best, d0 = nil, 500
                for _, c in ipairs(scanChests()) do
                    local d = (c.Position - r.Position).Magnitude
                    if d < d0 then best, d0 = c, d end
                end
                if best then flyTo(best.Position + Vector3.new(0, 5, 0), 150) end
            end
        end
        if State.AutoFruit and not State.Flying then
            local r = getRoot()
            if r then
                for _, f in ipairs(scanFruits()) do
                    if f.handle and (f.handle.Position - r.Position).Magnitude < 300 then
                        flyTo(f.handle.Position + Vector3.new(0, 5, 0), 150)
                        task.wait(0.2)
                        pcall(function() f.tool:Activate() end)
                    end
                end
            end
        end
    end
end)

-- ═══════════════════════════════════════
-- HAKI / ABILITY / RACE
-- ═══════════════════════════════════════
local function pressKey(k)
    pcall(function()
        VIM:SendKeyEvent(true, k, false, game)
        task.wait(0.05)
        VIM:SendKeyEvent(false, k, false, game)
    end)
end
task.spawn(function()
    while task.wait(1.5) do
        if State.AutoBuso then pressKey(Enum.KeyCode.J) end
        if State.AutoObs then pressKey(Enum.KeyCode.E) end
    end
end)

local bought = {}
local function tryBuy(n)
    if bought[n] then return end
    pcall(function() if CommF then CommF:InvokeServer("Buy" .. n) end end)
    bought[n] = true
end
task.spawn(function()
    while task.wait(2) do
        if State.AutoBuyAbility then
            tryBuy("AirJump"); tryBuy("FlashStep"); tryBuy("Geppo"); tryBuy("Soru"); tryBuy("Buso")
        end
    end
end)

task.spawn(function()
    while task.wait(3) do
        if State.AutoRaceReroll then
            pcall(function() if CommF then CommF:InvokeServer("Race", "Change") end end)
        end
    end
end)

-- ═══════════════════════════════════════
-- GOD MODE + NOCLIP
-- ═══════════════════════════════════════
RunS.Heartbeat:Connect(function()
    if State.GodMode then local h = getHum(); if h then h.Health = h.MaxHealth end end
    if State.NoClip then
        local c = LP.Character
        if c then for _, p in ipairs(c:GetDescendants()) do if p:IsA("BasePart") then p.CanCollide = false end end end
    end
end)

-- ═══════════════════════════════════════
-- ESP
-- ═══════════════════════════════════════
local ESPF = Instance.new("Folder")
ESPF.Name = "VietAnh_ESP"
pcall(function() ESPF.Parent = game.CoreGui end)
if not ESPF.Parent then pcall(function() ESPF.Parent = LP:WaitForChild("PlayerGui") end) end

local ESPO = {}

local function makeESP(text, color, size)
    local bb = Instance.new("BillboardGui")
    bb.Size = UDim2.new(0, 100, 0, 40)
    bb.AlwaysOnTop = true
    local f = Instance.new("Frame")
    f.Size = UDim2.new(1, 0, 1, 0)
    f.BackgroundColor3 = color
    f.BackgroundTransparency = 0.55
    f.BorderSizePixel = 2
    f.BorderColor3 = color
    f.Parent = bb
    local l = Instance.new("TextLabel")
    l.Size = UDim2.new(1, 0, 1, 0)
    l.BackgroundTransparency = 1
    l.TextColor3 = Color3.new(1, 1, 1)
    l.TextStrokeTransparency = 0.3
    l.Font = Enum.Font.GothamBold
    l.TextSize = size or 12
    l.Text = text
    l.Parent = f
    return bb
end

local function applyESP(inst, tag, color, text, size)
    if ESPO[inst] or not inst then return end
    local tgt = inst
    if inst:IsA("Model") then
        tgt = inst:FindFirstChild("HumanoidRootPart") or inst:FindFirstChild("Handle")
    elseif not inst:IsA("BasePart") then return end
    if not tgt then return end
    local bb = makeESP(text, color, size)
    bb.Adornee = tgt
    bb.Parent = ESPF
    ESPO[inst] = {billboard = bb, tag = tag}
end

local function clearESP(tag)
    for obj, d in pairs(ESPO) do
        if not tag or d.tag == tag then
            if d.billboard then d.billboard:Destroy() end
            ESPO[obj] = nil
        end
    end
end

task.spawn(function()
    while task.wait(0.3) do
        if State.ESP.Enemies then
            for _, e in ipairs(scanAllEnemies()) do
                applyESP(e, "enemy", Color3.fromRGB(255,60,60), e.Name, 12)
            end
        else clearESP("enemy") end
        if State.ESP.Chests then
            for _, c in ipairs(scanChests()) do
                applyESP(c, "chest", Color3.fromRGB(255,220,80), "Rương", 11)
            end
        else clearESP("chest") end
        if State.ESP.Fruits then
            for _, f in ipairs(scanFruits()) do
                applyESP(f.handle, "fruit", Color3.fromRGB(120,255,120), f.tool.Name, 12)
            end
        else clearESP("fruit") end
        if State.ESP.Players then
            for _, p in ipairs(Players:GetPlayers()) do
                if p ~= LP and p.Character then
                    applyESP(p.Character, "player", Color3.fromRGB(100,180,255), p.Name, 12)
                end
            end
        else clearESP("player") end
    end
end)

-- ═══════════════════════════════════════
-- UI
-- ═══════════════════════════════════════
local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "VietAnh_Hub"
ScreenGui.ResetOnSpawn = false
ScreenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
local okParent = pcall(function() ScreenGui.Parent = game.CoreGui end)
if not okParent or not ScreenGui.Parent then
    pcall(function() ScreenGui.Parent = LP:WaitForChild("PlayerGui") end)
end

local Main = Instance.new("Frame")
Main.Size = UDim2.new(0, 560, 0, 430)
Main.Position = UDim2.new(0.5, -280, 0.5, -215)
Main.BackgroundColor3 = Color3.fromRGB(18, 18, 22)
Main.BorderSizePixel = 0
Main.Active = true
Main.Draggable = true
Main.Parent = ScreenGui
Instance.new("UICorner", Main).CornerRadius = UDim.new(0, 8)

local TitleBar = Instance.new("Frame")
TitleBar.Size = UDim2.new(1, 0, 0, 34)
TitleBar.BackgroundColor3 = Color3.fromRGB(30, 30, 38)
TitleBar.BorderSizePixel = 0
TitleBar.Parent = Main
Instance.new("UICorner", TitleBar).CornerRadius = UDim.new(0, 8)

local TitleLabel = Instance.new("TextLabel")
TitleLabel.Size = UDim2.new(1, -80, 1, 0)
TitleLabel.Position = UDim2.new(0, 12, 0, 0)
TitleLabel.BackgroundTransparency = 1
TitleLabel.Text = "VietAnh Hub v6"
TitleLabel.TextColor3 = Color3.fromRGB(230, 230, 240)
TitleLabel.Font = Enum.Font.GothamBold
TitleLabel.TextSize = 14
TitleLabel.TextXAlignment = Enum.TextXAlignment.Left
TitleLabel.Parent = TitleBar

local CloseBtn = Instance.new("TextButton")
CloseBtn.Size = UDim2.new(0, 28, 0, 28)
CloseBtn.Position = UDim2.new(1, -32, 0, 3)
CloseBtn.BackgroundColor3 = Color3.fromRGB(200, 60, 60)
CloseBtn.BorderSizePixel = 0
CloseBtn.Text = "X"
CloseBtn.TextColor3 = Color3.new(1, 1, 1)
CloseBtn.Font = Enum.Font.GothamBold
CloseBtn.TextSize = 14
CloseBtn.Parent = TitleBar
Instance.new("UICorner", CloseBtn).CornerRadius = UDim.new(0, 6)
CloseBtn.MouseButton1Click:Connect(function() ScreenGui.Enabled = false end)

local TabBar = Instance.new("Frame")
TabBar.Size = UDim2.new(1, 0, 0, 30)
TabBar.Position = UDim2.new(0, 0, 0, 36)
TabBar.BackgroundTransparency = 1
TabBar.Parent = Main
local TL = Instance.new("UIListLayout")
TL.FillDirection = Enum.FillDirection.Horizontal
TL.Padding = UDim.new(0, 4)
TL.Parent = TabBar

local Content = Instance.new("Frame")
Content.Size = UDim2.new(1, -12, 1, -78)
Content.Position = UDim2.new(0, 6, 0, 72)
Content.BackgroundColor3 = Color3.fromRGB(24, 24, 30)
Content.BorderSizePixel = 0
Content.Parent = Main
Instance.new("UICorner", Content).CornerRadius = UDim.new(0, 6)

local CS = Instance.new("ScrollingFrame")
CS.Size = UDim2.new(1, 0, 1, 0)
CS.BackgroundTransparency = 1
CS.ScrollBarThickness = 4
CS.CanvasSize = UDim2.new(0, 0, 0, 0)
CS.Parent = Content
local CL = Instance.new("UIListLayout")
CL.Padding = UDim.new(0, 6)
CL.SortOrder = Enum.SortOrder.LayoutOrder
CL.Parent = CS
local CP = Instance.new("UIPadding")
CP.PaddingTop = UDim.new(0, 8)
CP.PaddingLeft = UDim.new(0, 8)
CP.PaddingRight = UDim.new(0, 8)
CP.PaddingBottom = UDim.new(0, 8)
CP.Parent = CS

local Pages = {}
local function makeTab(name)
    local btn = Instance.new("TextButton")
    btn.Size = UDim2.new(0, 72, 0, 26)
    btn.BackgroundColor3 = Color3.fromRGB(40, 40, 52)
    btn.BorderSizePixel = 0
    btn.Text = name
    btn.TextColor3 = Color3.fromRGB(220, 220, 230)
    btn.Font = Enum.Font.Gotham
    btn.TextSize = 11
    btn.Parent = TabBar
    Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 5)
    local page = Instance.new("Frame")
    page.Size = UDim2.new(1, 0, 0, 0)
    page.BackgroundTransparency = 1
    page.Visible = false
    page.Parent = CS
    local pl = Instance.new("UIListLayout")
    pl.Padding = UDim.new(0, 5)
    pl.SortOrder = Enum.SortOrder.LayoutOrder
    pl.Parent = page
    Pages[name] = page
    btn.MouseButton1Click:Connect(function()
        for n, p in pairs(Pages) do p.Visible = (n == name) end
    end)
    return page
end

local function makeToggle(parent, text, initial, cb)
    local row = Instance.new("Frame")
    row.Size = UDim2.new(1, 0, 0, 28)
    row.BackgroundTransparency = 1
    row.Parent = parent
    local lbl = Instance.new("TextLabel")
    lbl.Size = UDim2.new(0.72, 0, 1, 0)
    lbl.BackgroundTransparency = 1
    lbl.Text = text
    lbl.TextColor3 = Color3.fromRGB(220, 220, 230)
    lbl.Font = Enum.Font.Gotham
    lbl.TextSize = 12
    lbl.TextXAlignment = Enum.TextXAlignment.Left
    lbl.Parent = row
    local btn = Instance.new("TextButton")
    btn.Size = UDim2.new(0, 44, 0, 22)
    btn.Position = UDim2.new(1, -44, 0, 3)
    btn.BackgroundColor3 = initial and Color3.fromRGB(80, 200, 120) or Color3.fromRGB(60, 60, 72)
    btn.BorderSizePixel = 0
    btn.Text = initial and "BẬT" or "TẮT"
    btn.TextColor3 = Color3.new(1, 1, 1)
    btn.Font = Enum.Font.GothamBold
    btn.TextSize = 11
    btn.Parent = row
    Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 5)
    local st = initial
    btn.MouseButton1Click:Connect(function()
        st = not st
        btn.BackgroundColor3 = st and Color3.fromRGB(80, 200, 120) or Color3.fromRGB(60, 60, 72)
        btn.Text = st and "BẬT" or "TẮT"
        cb(st)
    end)
end

local function makeButton(parent, text, cb)
    local btn = Instance.new("TextButton")
    btn.Size = UDim2.new(1, 0, 0, 28)
    btn.BackgroundColor3 = Color3.fromRGB(45, 45, 58)
    btn.BorderSizePixel = 0
    btn.Text = text
    btn.TextColor3 = Color3.fromRGB(220, 220, 230)
    btn.Font = Enum.Font.Gotham
    btn.TextSize = 12
    btn.Parent = parent
    Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 5)
    btn.MouseButton1Click:Connect(cb)
end

local function makeSlider(parent, text, min, max, initial, cb)
    local row = Instance.new("Frame")
    row.Size = UDim2.new(1, 0, 0, 40)
    row.BackgroundTransparency = 1
    row.Parent = parent
    local lbl = Instance.new("TextLabel")
    lbl.Size = UDim2.new(1, 0, 0, 16)
    lbl.BackgroundTransparency = 1
    lbl.Text = text .. ": " .. tostring(initial)
    lbl.TextColor3 = Color3.fromRGB(220, 220, 230)
    lbl.Font = Enum.Font.Gotham
    lbl.TextSize = 12
    lbl.TextXAlignment = Enum.TextXAlignment.Left
    lbl.Parent = row
    local bar = Instance.new("Frame")
    bar.Size = UDim2.new(1, 0, 0, 8)
    bar.Position = UDim2.new(0, 0, 0, 22)
    bar.BackgroundColor3 = Color3.fromRGB(60, 60, 72)
    bar.BorderSizePixel = 0
    bar.Parent = row
    Instance.new("UICorner", bar).CornerRadius = UDim.new(0, 4)
    local fill = Instance.new("Frame")
    fill.Size = UDim2.new((initial - min) / (max - min), 0, 1, 0)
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
            local v = math.floor(min + (max - min) * rel)
            fill.Size = UDim2.new(rel, 0, 1, 0)
            lbl.Text = text .. ": " .. tostring(v)
            cb(v)
        end
    end)
end

local FarmPage = makeTab("Nông Trại")
makeToggle(FarmPage, "Tự động làm nhiệm vụ (bay)", false, function(v) State.AutoQuest = v end)
makeToggle(FarmPage, "Tự động đánh quái (bay)", false, function(v) State.AutoAttack = v end)
makeToggle(FarmPage, "Tự động nhặt rương", false, function(v) State.AutoChest = v end)
makeToggle(FarmPage, "Tự động lấy trái", false, function(v) State.AutoFruit = v end)
makeSlider(FarmPage, "Bán kính farm", 50, 800, 400, function(v) State.FarmRange = v end)

local FlyPage = makeTab("Bay")
local Islands = {
    {"Đảo Khởi Đầu", Vector3.new(-860, 60, -1500)},
    {"Bến Tàu", Vector3.new(-1290, 60, -1080)},
    {"Pháo Đài Hải Quân", Vector3.new(-2100, 60, -1400)},
    {"Rừng", Vector3.new(-1600, 60, -1200)},
    {"Làng Hải Tặc", Vector3.new(-3200, 60, -1400)},
    {"Sa Mạc", Vector3.new(-1900, 60, -1600)},
    {"Đảo Tuyết", Vector3.new(
