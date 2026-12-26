-- Blox Fruits Hub v5 | UI tạo trước, sửa lỗi .name -> .Name
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunS = game:GetService("RunService")
local WS = game:GetService("Workspace")
local UIS = game:GetService("UserInputService")
local VIM = game:GetService("VirtualInputManager")
local SG = game:GetService("StarterGui")

local LP = Players.LocalPlayer
local Remotes = RS:FindFirstChild("Remotes")
local CommF = Remotes and Remotes:FindFirstChild("CommF_")

local State = {
    AutoQuest = false, AutoFarm = false, AutoChest = false, AutoFruit = false,
    FastAttack = false, GodMode = false, NoClip = false,
    AutoBuso = false, AutoObs = false, AutoBuyAbility = false, AutoRaceReroll = false,
    ESP = { Enemies = false, Chests = false, Fruits = false, Players = false },
    FarmRange = 120,
}

-- ═══════════════════════════════════════
-- 1) TẠO UI TRƯỚC (để chắc chắn menu hiện)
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
TitleLabel.Text = "VietAnh Hub v5"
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

-- ═══════════════════════════════════════
-- 2) HELPERS
-- ═══════════════════════════════════════
local function getRoot() local c = LP.Character; return c and c:FindFirstChild("HumanoidRootPart") end
local function getHum() local c = LP.Character; return c and c:FindFirstChildOfClass("Humanoid") end
local function getLevel()
    local ok, lvl = pcall(function() return LP.Data.Level.Value end)
    if ok and lvl then return lvl end
    local ls = LP:FindFirstChild("leaderstats")
    return ls and ls:FindFirstChild("Level") and ls.Level.Value or 1
end
local function moveTo(pos)
    local r = getRoot(); if not r then return end
    if (r.Position - pos).Magnitude > 16 then r.CFrame = CFrame.new(pos) end
end

local Quests = {
    {1,9,"Bandit",Vector3.new(-1146,13,-1602)},
    {10,29,"Monkey",Vector3.new(-1140,13,-1560)},
    {30,59,"Gorilla",Vector3.new(-1130,13,-1500)},
    {60,99,"Pirate",Vector3.new(-1310,15,-1130)},
    {100,149,"Brute",Vector3.new(-2070,15,-1430)},
    {150,199,"Desert Bandit",Vector3.new(-1900,15,-1620)},
    {200,299,"Desert Officer",Vector3.new(-1900,15,-1620)},
    {300,399,"Snow Bandit",Vector3.new(200,15,-2000)},
    {400,499,"Snowman",Vector3.new(200,15,-2000)},
    {500,699,"Sky Bandit",Vector3.new(-1500,200,200)},
    {700,899,"Marine",Vector3.new(-4000,60,4000)},
    {900,1199,"Jungle Pirate",Vector3.new(-1600,60,-1200)},
    {1200,1499,"Raider",Vector3.new(-1900,60,-1600)},
    {1500,1799,"Mercenary",Vector3.new(2500,60,-2000)},
    {1800,2099,"Snow Trooper",Vector3.new(200,60,-2000)},
    {2100,2399,"Pirate",Vector3.new(2500,60,3000)},
    {2400,2799,"Marine Captain",Vector3.new(5000,60,3000)},
    {2800,3200,"Viking",Vector3.new(2000,60,2000)},
}
local function questFor(lvl)
    for _, q in ipairs(Quests) do
        if lvl >= q[1] and lvl <= q[2] then return q end
    end
    return Quests[#Quests]
end

local function isEnemy(v)
    if not v:IsA("Model") or v == LP.Character then return false end
    if Players:GetPlayerFromCharacter(v) then return false end
    local h = v:FindFirstChildOfClass("Humanoid")
    local r = v:FindFirstChild("HumanoidRootPart")
    if not h or not r or h.Health <= 0 then return false end
    return r.Position.Y > -300 and r.Position.Y < 800
end

local function scanEnemies()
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

local function attackOnce()
    local c = LP.Character
    local tool = c and c:FindFirstChildOfClass("Tool")
    if tool then
        pcall(function() tool:Activate() end)
        local lcr = tool:FindFirstChild("LeftClickRemote")
        if lcr and lcr:IsA("RemoteEvent") then pcall(function() lcr:FireServer() end) end
        return
    end
    if Remotes then
        local cb = Remotes:FindFirstChild("Combat")
        if cb and cb:IsA("RemoteEvent") then pcall(function() cb:FireServer("M1") end) end
    end
end

local function nearestEnemy(range)
    local r = getRoot(); if not r then return nil end
    local best, d0 = nil, range or 120
    for _, e in ipairs(scanEnemies()) do
        local er = e:FindFirstChild("HumanoidRootPart")
        if er then
            local d = (er.Position - r.Position).Magnitude
            if d < d0 then best, d0 = e, d end
        end
    end
    return best
end

local function attackEnemy(e)
    local r = getRoot(); if not r or not e then return end
    local er = e:FindFirstChild("HumanoidRootPart"); if not er then return end
    moveTo(er.Position + Vector3.new(0, 0, 4))
    attackOnce()
end

local function goQuest(q)
    moveTo(q[4] + Vector3.new(0, 5, 0))
    task.wait(0.6)
    if CommF then pcall(function() CommF:InvokeServer("StartQuest", q[3], q[1]) end) end
end

-- ═══════════════════════════════════════
-- 3) ESP (sửa .Name hoa đúng)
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

-- ═══════════════════════════════════════
-- 4) LOOPS
-- ═══════════════════════════════════════
task.spawn(function()
    while task.wait(1.5) do
        if State.AutoQuest then
            local q = questFor(getLevel())
            local r = getRoot()
            if r and q and (r.Position - q[4]).Magnitude > 50 then goQuest(q) end
            local e = nearestEnemy(State.FarmRange)
            if e then attackEnemy(e) end
        end
    end
end)

task.spawn(function()
    while task.wait(0.15) do
        if State.AutoFarm then local e = nearestEnemy(State.FarmRange); if e then attackEnemy(e) end end
        if State.FastAttack then attackOnce() end
    end
end)

task.spawn(function()
    while task.wait(0.4) do
        if State.AutoChest then
            local r = getRoot()
            if r then
                local best, d0 = nil, 500
                for _, c in ipairs(scanChests()) do
                    local d = (c.Position - r.Position).Magnitude
                    if d < d0 then best, d0 = c, d end
                end
                if best then moveTo(best.Position + Vector3.new(0, 3, 0)) end
            end
        end
    end
end)

task.spawn(function()
    while task.wait(0.5) do
        if State.AutoFruit then
            local r = getRoot()
            if r then
                for _, f in ipairs(scanFruits()) do
                    if f.handle and (f.handle.Position - r.Position).Magnitude < 300 then
                        moveTo(f.handle.Position + Vector3.new(0, 3, 0))
                        task.wait(0.15)
                        pcall(function() f.tool:Activate() end)
                    end
                end
            end
        end
    end
end)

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
        if State.AutoRaceReroll then pcall(function() if CommF then CommF:InvokeServer("Race", "Change") end end) end
    end
end)

task.spawn(function()
    while task.wait(0.2) do
        if State.ESP.Enemies then for _, e in ipairs(scanEnemies()) do applyESP(e, "enemy", Color3.fromRGB(255,60,60), "Quái", 12) end else clearESP("enemy") end
        if State.ESP.Chests then for _, c in ipairs(scanChests()) do applyESP(c, "chest", Color3.fromRGB(255,220,80), "Rương", 11) end else clearESP("chest") end
        if State.ESP.Fruits then for _, f in ipairs(scanFruits()) do applyESP(f.handle, "fruit", Color3.fromRGB(120,255,120), f.tool.Name, 12) end else clearESP("fruit") end
        if State.ESP.Players then
            for _, p in ipairs(Players:GetPlayers()) do
                if p ~= LP and p.Character then applyESP(p.Character, "player", Color3.fromRGB(100,180,255), p.Name, 12) end
            end
        else clearESP("player") end
    end
end)

RunS.Heartbeat:Connect(function()
    if State.GodMode then local h = getHum(); if h then h.Health = h.MaxHealth end end
    if State.NoClip then
        local c = LP.Character
        if c then for _, p in ipairs(c:GetDescendants()) do if p:IsA("BasePart") then p.CanCollide = false end end end
    end
end)

-- ═══════════════════════════════════════
-- 5) GẮN CHỨC NĂNG VÀO UI
-- ═══════════════════════════════════════
local FarmPage = makeTab("Nông Trại")
makeToggle(FarmPage, "Tự động làm nhiệm vụ", false, function(v) State.AutoQuest = v end)
makeToggle(FarmPage, "Tự động đánh quái", false, function(v) State.AutoFarm = v end)
makeToggle(FarmPage, "Tự động nhặt rương", false, function(v) State.AutoChest = v end)
makeToggle(FarmPage, "Tự động lấy trái", false, function(v) State.AutoFruit = v end)
makeToggle(FarmPage, "Đánh nhanh (M1)", false, function(v) State.FastAttack = v end)
makeSlider(FarmPage, "Bán kính farm", 20, 500, 120, function(v) State.FarmRange = v end)

local HakiPage = makeTab("Haki")
makeToggle(HakiPage, "Tự bật Buso", false, function(v) State.AutoBuso = v end)
makeToggle(HakiPage, "Tự bật Quan sát", false, function(v) State.AutoObs = v end)
makeToggle(HakiPage, "Tự mua kỹ năng", false, function(v) State.AutoBuyAbility = v end)
makeButton(HakiPage, "TP: Thầy kỹ năng", function() moveTo(Vector3.new(-9000, 60, -9000)) end)
makeButton(HakiPage, "TP: Thầy Quan sát", function() moveTo(Vector3.new(-1500, 200, 200)) end)

local RacePage = makeTab("Tộc")
makeToggle(RacePage, "Tự đổi tộc", false, function(v) State.AutoRaceReroll = v end)
makeButton(RacePage, "TP: Tort (Cafe)", function() moveTo(Vector3.new(-1200, 60, -4000)) end)
makeButton(RacePage, "TP: Tort (Mansion)", function() moveTo(Vector3.new(2500, 60, -2000)) end)
makeButton(RacePage, "TP: Experimic", function() moveTo(Vector3.new(-2836, 14, -3036)) end)

local TelePage = makeTab("Dịch Chuyển")
local Islands = {
    {"Đảo Khởi Đầu", Vector3.new(-860, 60, -1500)},
    {"Bến Tàu", Vector3.new(-1290, 60, -1080)},
    {"Pháo Đài Hải Quân", Vector3.new(-2100, 60, -1400)},
    {"Rừng", Vector3.new(-1600, 60, -1200)},
    {"Làng Hải Tặc", Vector3.new(-3200, 60, -1400)},
    {"Sa Mạc", Vector3.new(-1900, 60, -1600)},
    {"Đảo Tuyết", Vector3.new(200, 60, -2000)},
    {"Marine Ford", Vector3.new(-4000, 60, 4000)},
    {"Đảo Trời", Vector3.new(-1500, 200, 200)},
    {"Đấu Trường", Vector3.new(-1800, 60, -4000)},
    {"Thành Phố Dưới Nước", Vector3.new(2000, 60, 4000)},
    {"Thành Phố Suối", Vector3.new(2500, 60, -2000)},
    {"Zou", Vector3.new(2500, 60, 3000)},
    {"Hydra", Vector3.new(5000, 60, 3000)},
    {"Cây Lớn", Vector3.new(2000, 60, 2000)},
}
for _, isl in ipairs(Islands) do
    makeButton(TelePage, "TP: " .. isl[1], function() moveTo(isl[2]) end)
end

local ESPPage = makeTab("ESP")
makeToggle(ESPPage, "ESP Quái", false, function(v) State.ESP.Enemies = v; if not v then clearESP("enemy") end end)
makeToggle(ESPPage, "ESP Rương", false, function(v) State.ESP.Chests = v; if not v then clearESP("chest") end end)
makeToggle(ESPPage, "ESP Trái", false, function(v) State.ESP.Fruits = v; if not v then clearESP("fruit") end end)
makeToggle(ESPPage, "ESP Người Chơi", false, function(v) State.ESP.Players = v; if not v then clearESP("player") end end)
makeButton(ESPPage, "Xóa toàn bộ ESP", function()
    clearESP(nil)
    State.ESP = {Enemies = false, Chests = false, Fruits = false, Players = false}
end)

local MiscPage = makeTab("Khác")
makeToggle(MiscPage, "Bất Tử", false, function(v) State.GodMode = v end)
makeToggle(MiscPage, "Xuyên Tường", false, function(v)
    State.NoClip = v
    if not v then
        local c = LP.Character
        if c then for _, p in ipairs(c:GetDescendants()) do if p:IsA("BasePart") then p.CanCollide = true end end end
    end
end)
makeSlider(MiscPage, "Tốc Độ Chạy", 16, 300, 16, function(v) local h = getHum(); if h then h.WalkSpeed = v end end)
makeSlider(MiscPage, "Lực Nhảy", 50, 500, 50, function(v) local h = getHum(); if h then h.JumpPower = v end end)

for _, page in pairs(Pages) do
    local total = 0
    for _, c in ipairs(page:GetChildren()) do
        if c:IsA("GuiObject") then total = total + c.Size.Y.Offset + 5 end
    end
    page.Size = UDim2.new(1, 0, 0, total)
end
local maxH = 0
for _, p in pairs(Pages) do if p.Size.Y.Offset > maxH then maxH = p.Size.Y.Offset end end
CS.CanvasSize = UDim2.new(0, 0, 0, maxH + 16)
Pages["Nông Trại"].Visible = true

local OpenBtn = Instance.new("TextButton")
OpenBtn.Size = UDim2.new(0, 50, 0, 50)
OpenBtn.Position = UDim2.new(0, 10, 0.5, -25)
OpenBtn.BackgroundColor3 = Color3.fromRGB(30, 30, 38)
OpenBtn.BorderSizePixel = 0
OpenBtn.Text = "VA"
OpenBtn.TextColor3 = Color3.fromRGB(80, 180, 255)
OpenBtn.Font = Enum.Font.GothamBold
OpenBtn.TextSize = 16
OpenBtn.Parent = ScreenGui
Instance.new("UICorner", OpenBtn).CornerRadius = UDim.new(0, 25)
OpenBtn.MouseButton1Click:Connect(function() Main.Visible = not Main.Visible end)

print("[VietAnh Hub v5] loaded OK")
