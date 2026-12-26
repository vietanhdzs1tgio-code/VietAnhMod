-- Blox Fruits Hub v2 | Delta | Self-contained, no external links
-- Added: Auto Haki, Auto Abilities, Race Reroll, Haki/Race NPC Teleports

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local UserInputService = game:GetService("UserInputService")
local VirtualInputManager = game:GetService("VirtualInputManager")

local LP = Players.LocalPlayer
local Remotes = ReplicatedStorage:FindFirstChild("Remotes")
local CommF = Remotes and Remotes:FindFirstChild("CommF_")

-- ═══════════════════════════════════════
-- STATE
-- ═══════════════════════════════════════
local State = {
    AutoFarm = false,
    AutoChest = false,
    AutoFruit = false,
    FastAttack = false,
    GodMode = false,
    NoClip = false,
    AutoHakiBuso = false,
    AutoHakiObs = false,
    AutoBuyAbilities = false,
    AutoRaceReroll = false,
    ESP = { Enemies = false, Chests = false, Fruits = false, Players = false },
    FarmRange = 100,
}

-- ═══════════════════════════════════════
-- HELPERS
-- ═══════════════════════════════════════
local function getChar() return LP.Character or LP.CharacterAdded:Wait() end
local function getRoot() local c = LP.Character; return c and c:FindFirstChild("HumanoidRootPart") end
local function getHumanoid() local c = LP.Character; return c and c:FindFirstChildOfClass("Humanoid") end
local function getPivot(pos)
    local r = getRoot()
    if r then r.CFrame = CFrame.new(pos) * r.CFrame.Rotation end
end

-- ═══════════════════════════════════════
-- HAKI (Buso + Observation)
-- ═══════════════════════════════════════
-- Buso = key J, Observation = key E (PC default)
local function pressKey(keyCode)
    pcall(function()
        VirtualInputManager:SendKeyEvent(true, keyCode, false, game)
        task.wait(0.05)
        VirtualInputManager:SendKeyEvent(false, keyCode, false, game)
    end)
end

local lastHakiPress = 0
local function toggleHaki(keyCode)
    if os.clock() - lastHakiPress < 0.5 then return end
    lastHakiPress = os.clock()
    pressKey(keyCode)
end

-- Auto Haki loop: toggle Buso/Obs periodically so they stay active
task.spawn(function()
    while task.wait(1.5) do
        if State.AutoHakiBuso then
            toggleHaki(Enum.KeyCode.J)
        end
        if State.AutoHakiObs then
            toggleHaki(Enum.KeyCode.E)
        end
    end
end)

-- ═══════════════════════════════════════
-- AUTO BUY ABILITIES (Air Jump, Flash Step, etc.)
-- ═══════════════════════════════════════
-- Ability Teacher sells: Air Jump, Flash Step, Aura (Buso)
-- CommF_ invoke "BuyHaki" / "BuyAbility" patterns vary; we try common ones
local abilityBought = {}

local function tryBuyAbility(name)
    if abilityBought[name] then return end
    pcall(function()
        if CommF then
            CommF:InvokeServer("Buy" .. name)
        end
    end)
    pcall(function()
        if CommF then
            CommF:InvokeServer(name)
        end
    end)
    abilityBought[name] = true
end

task.spawn(function()
    while task.wait(2) do
        if State.AutoBuyAbilities then
            tryBuyAbility("AirJump")
            tryBuyAbility("FlashStep")
            tryBuyAbility("Geppo")
            tryBuyAbility("Soru")
            tryBuyAbility("Buso")
        end
    end
end)

-- ═══════════════════════════════════════
-- RACE REROLL (Tort NPC, 3000 Fragments)
-- ═══════════════════════════════════════
-- Tort is at Cafe (Sea 2) or Mansion (Sea 3)
-- Remote: CommF_ with "Race" / "ChangeRace" patterns
local function rerollRace()
    pcall(function()
        if CommF then
            CommF:InvokeServer("Race", "Change")
        end
    end)
    pcall(function()
        if CommF then
            CommF:InvokeServer("ChangeRace")
        end
    end)
end

task.spawn(function()
    while task.wait(3) do
        if State.AutoRaceReroll then
            rerollRace()
        end
    end
end)

-- ═══════════════════════════════════════
-- ESP (same as v1)
-- ═══════════════════════════════════════
local ESPFolder = Instance.new("Folder")
ESPFolder.Name = "BF_ESP"
ESPFolder.Parent = game.CoreGui
local ESPObjects = {}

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
    return bb, l
end

local function applyESP(inst, tag, color, text, size)
    if ESPObjects[inst] or not inst then return end
    local target = inst
    if inst:IsA("Model") then
        target = inst:FindFirstChild("HumanoidRootPart") or inst:FindFirstChild("Handle")
    elseif not inst:IsA("BasePart") then return end
    if not target then return end
    local bb, l = makeESP(text, color, size)
    bb.Adornee = target
    bb.Parent = ESPFolder
    ESPObjects[inst] = { billboard = bb, tag = tag }
end

local function clearESP(tag)
    for obj, d in pairs(ESPObjects) do
        if not tag or d.tag == tag then
            if d.billboard then d.billboard:Destroy() end
            ESPObjects[obj] = nil
        end
    end
end

local function scanEnemies()
    local list, seen = {}, {}
    local folders = { Workspace:FindFirstChild("Enemies"), Workspace:FindFirstChild("NPCs"), Workspace }
    for _, folder in pairs(folders) do
        if folder then
            for _, v in pairs(folder:GetChildren()) do
                if not seen[v] and v:IsA("Model") then
                    local h = v:FindFirstChildOfClass("Humanoid")
                    local r = v:FindFirstChild("HumanoidRootPart")
                    if h and r and h.Health > 0 and v ~= LP.Character then
                        seen[v] = true
                        table.insert(list, v)
                    end
                end
            end
        end
    end
    return list
end

local function scanChests()
    local list = {}
    for _, v in pairs(Workspace:GetChildren()) do
        if v:IsA("BasePart") and v.Name:lower():find("chest") then
            table.insert(list, v)
        end
    end
    return list
end

local function scanFruits()
    local list = {}
    for _, v in pairs(Workspace:GetChildren()) do
        if (v:IsA("Tool") or v:IsA("Model")) and v.Name:lower():find("fruit") then
            local h = v:FindFirstChild("Handle")
            if h then table.insert(list, { tool = v, handle = h }) end
        end
    end
    return list
end

local function nearestEnemy(range)
    local root = getRoot()
    if not root then return nil end
    local best, dist = nil, range or 100
    for _, e in pairs(scanEnemies()) do
        local er = e:FindFirstChild("HumanoidRootPart")
        if er then
            local d = (er.Position - root.Position).Magnitude
            if d < dist then best, dist = e, d end
        end
    end
    return best
end

local function attackOnce()
    local c = LP.Character
    local tool = c and c:FindFirstChildOfClass("Tool")
    if tool then
        pcall(function() tool:Activate() end)
        local lcr = tool:FindFirstChild("LeftClickRemote")
        if lcr and lcr:IsA("RemoteEvent") then
            pcall(function() lcr:FireServer() end)
        end
        return
    end
    if Remotes then
        local combat = Remotes:FindFirstChild("Combat")
        if combat and combat:IsA("RemoteEvent") then
            pcall(function() combat:FireServer("M1") end)
        end
    end
end

local function attackEnemy(enemy)
    local root = getRoot()
    if not root or not enemy then return end
    local er = enemy:FindFirstChild("HumanoidRootPart")
    if not er then return end
    root.CFrame = er.CFrame * CFrame.new(0, 0, 3)
    attackOnce()
end

task.spawn(function()
    while task.wait(0.1) do
        if State.AutoFarm then
            local e = nearestEnemy(State.FarmRange)
            if e then attackEnemy(e) end
        end
        if State.FastAttack then attackOnce() end
    end
end)

task.spawn(function()
    while task.wait(0.3) do
        if State.AutoChest then
            local root = getRoot()
            if root then
                local best, dist = nil, 500
                for _, c in pairs(scanChests()) do
                    local d = (c.Position - root.Position).Magnitude
                    if d < dist then best, dist = c, d end
                end
                if best then getPivot(best.Position + Vector3.new(0, 3, 0)) end
            end
        end
    end
end)

task.spawn(function()
    while task.wait(0.4) do
        if State.AutoFruit then
            local root = getRoot()
            if root then
                for _, f in pairs(scanFruits()) do
                    if f.handle then
                        local d = (f.handle.Position - root.Position).Magnitude
                        if d < 300 then
                            getPivot(f.handle.Position + Vector3.new(0, 3, 0))
                            task.wait(0.15)
                            pcall(function() f.tool:Activate() end)
                        end
                    end
                end
            end
        end
    end
end)

task.spawn(function()
    while task.wait(0.15) do
        if State.ESP.Enemies then
            for _, e in pairs(scanEnemies()) do
                applyESP(e, "enemy", Color3.fromRGB(255, 60, 60), "Enemy", 12)
            end
        else clearESP("enemy") end
        if State.ESP.Chests then
            for _, c in pairs(scanChests()) do
                applyESP(c, "chest", Color3.fromRGB(255, 220, 80), "Chest", 11)
            end
        else clearESP("chest") end
        if State.ESP.Fruits then
            for _, f in pairs(scanFruits()) do
                applyESP(f.handle, "fruit", Color3.fromRGB(120, 255, 120), f.tool.Name, 12)
            end
        else clearESP("fruit") end
        if State.ESP.Players then
            for _, p in pairs(Players:GetPlayers()) do
                if p ~= LP and p.Character then
                    applyESP(p.Character, "player", Color3.fromRGB(100, 180, 255), p.Name, 12)
                end
            end
        else clearESP("player") end
    end
end)

RunService.Heartbeat:Connect(function()
    if State.GodMode then
        local hum = getHumanoid()
        if hum then hum.Health = hum.MaxHealth end
    end
    if State.NoClip then
        local c = LP.Character
        if c then
            for _, part in pairs(c:GetDescendants()) do
                if part:IsA("BasePart") then part.CanCollide = false end
            end
        end
    end
end)

-- ═══════════════════════════════════════
-- UI (same custom ScreenGui, new tabs)
-- ═══════════════════════════════════════
local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "BF_Hub"
ScreenGui.ResetOnSpawn = false
ScreenGui.Parent = game.CoreGui

local Main = Instance.new("Frame")
Main.Size = UDim2.new(0, 560, 0, 420)
Main.Position = UDim2.new(0.5, -280, 0.5, -210)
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
TitleLabel.Text = "Blox Fruits Hub v2"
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
local TabLayout = Instance.new("UIListLayout")
TabLayout.FillDirection = Enum.FillDirection.Horizontal
TabLayout.Padding = UDim.new(0, 4)
TabLayout.Parent = TabBar

local Content = Instance.new("Frame")
Content.Size = UDim2.new(1, -12, 1, -78)
Content.Position = UDim2.new(0, 6, 0, 72)
Content.BackgroundColor3 = Color3.fromRGB(24, 24, 30)
Content.BorderSizePixel = 0
Content.Parent = Main
Instance.new("UICorner", Content).CornerRadius = UDim.new(0, 6)

local ContentScroll = Instance.new("ScrollingFrame")
ContentScroll.Size = UDim2.new(1, 0, 1, 0)
ContentScroll.BackgroundTransparency = 1
ContentScroll.ScrollBarThickness = 4
ContentScroll.CanvasSize = UDim2.new(0, 0, 0, 0)
ContentScroll.Parent = Content
local ContentLayout = Instance.new("UIListLayout")
ContentLayout.Padding = UDim.new(0, 6)
ContentLayout.SortOrder = Enum.SortOrder.LayoutOrder
ContentLayout.Parent = ContentScroll
local ContentPad = Instance.new("UIPadding")
ContentPad.PaddingTop = UDim.new(0, 8)
ContentPad.PaddingLeft = UDim.new(0, 8)
ContentPad.PaddingRight = UDim.new(0, 8)
ContentPad.PaddingBottom = UDim.new(0, 8)
ContentPad.Parent = ContentScroll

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
    page.Parent = ContentScroll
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
    lbl.Size = UDim2.new(0.7, 0, 1, 0)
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
    btn.Text = initial and "ON" or "OFF"
    btn.TextColor3 = Color3.new(1, 1, 1)
    btn.Font = Enum.Font.GothamBold
    btn.TextSize = 11
    btn.Parent = row
    Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 5)
    local st = initial
    btn.MouseButton1Click:Connect(function()
        st = not st
        btn.BackgroundColor3 = st and Color3.fromRGB(80, 200, 120) or Color3.fromRGB(60, 60, 72)
        btn.Text = st and "ON" or "OFF"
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
    return btn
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
        if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
            drag = true
        end
    end)
    UserInputService.InputEnded:Connect(function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
            drag = false
        end
    end)
    UserInputService.InputChanged:Connect(function(i)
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
-- BUILD TABS
-- ═══════════════════════════════════════
local FarmPage = makeTab("Farm")
makeToggle(FarmPage, "Auto Farm", false, function(v) State.AutoFarm = v end)
makeToggle(FarmPage, "Auto Chest", false, function(v) State.AutoChest = v end)
makeToggle(FarmPage, "Auto Fruit", false, function(v) State.AutoFruit = v end)
makeToggle(FarmPage, "Fast Attack", false, function(v) State.FastAttack = v end)
makeSlider(FarmPage, "Farm Range", 20, 500, 100, function(v) State.FarmRange = v end)

local HakiPage = makeTab("Haki")
makeToggle(HakiPage, "Auto Buso (Armament)", false, function(v) State.AutoHakiBuso = v end)
makeToggle(HakiPage, "Auto Observation", false, function(v) State.AutoHakiObs = v end)
makeToggle(HakiPage, "Auto Buy Abilities", false, function(v) State.AutoBuyAbilities = v end)
makeButton(HakiPage, "TP: Ability Teacher (Frozen Village)", function()
    getPivot(Vector3.new(-9000, 60, -9000)) -- Frozen Village cave approx
end)
makeButton(HakiPage, "TP: Instinct Teacher (Skylands)", function()
    getPivot(Vector3.new(-1500, 200, 200)) -- Upper Skylands approx
end)

local RacePage = makeTab("Race")
makeToggle(RacePage, "Auto Race Reroll (3000 Frag)", false, function(v) State.AutoRaceReroll = v end)
makeButton(RacePage, "TP: Tort (Cafe Sea 2)", function()
    getPivot(Vector3.new(-1200, 60, -4000)) -- Cafe Sea 2 approx
end)
makeButton(RacePage, "TP: Tort (Mansion Sea 3)", function()
    getPivot(Vector3.new(2500, 60, -2000)) -- Mansion approx
end)
makeButton(RacePage, "TP: Experimic (Ghoul NPC)", function()
    getPivot(Vector3.new(-2836, 14, -3036)) -- Cursed Ship approx
end)

local TelePage = makeTab("Teleport")
local Islands = {
    { "Starter", Vector3.new(-860, 60, -1500) },
    { "Dock", Vector3.new(-1290, 60, -1080) },
    { "Marine Fort", Vector3.new(-2100, 60, -1400) },
    { "Jungle", Vector3.new(-1600, 60, -1200) },
    { "Pirate Village", Vector3.new(-3200, 60, -1400) },
    { "Desert", Vector3.new(-1900, 60, -1600) },
    { "Snow", Vector3.new(200, 60, -2000) },
    { "Marine Ford", Vector3.new(-4000, 60, 4000) },
    { "Sky", Vector3.new(-1500, 200, 200) },
    { "Colosseum", Vector3.new(-1800, 60, -4000) },
    { "Underwater", Vector3.new(2000, 60, 4000) },
    { "Fountain", Vector3.new(2500, 60, -2000) },
    { "Zou", Vector3.new(2500, 60, 3000) },
    { "Hydra", Vector3.new(5000, 60, 3000) },
    { "Great Tree", Vector3.new(2000, 60, 2000) },
}
for _, isl in pairs(Islands) do
    makeButton(TelePage, "TP: " .. isl[1], function() getPivot(isl[2]) end)
end

local ESPPage = makeTab("ESP")
makeToggle(ESPPage, "ESP Enemies", false, function(v) State.ESP.Enemies = v; if not v then clearESP("enemy") end end)
makeToggle(ESPPage, "ESP Chests", false, function(v) State.ESP.Chests = v; if not v then clearESP("chest") end end)
makeToggle(ESPPage, "ESP Fruits", false, function(v) State.ESP.Fruits = v; if not v then clearESP("fruit") end end)
makeToggle(ESPPage, "ESP Players", false, function(v) State.ESP.Players = v; if not v then clearESP("player") end end)
makeButton(ESPPage, "Clear All ESP", function()
    clearESP(nil)
    State.ESP = { Enemies = false, Chests = false, Fruits = false, Players = false }
end)

local MiscPage = makeTab("Misc")
makeToggle(MiscPage, "God Mode", false, function(v) State.GodMode = v end)
makeToggle(MiscPage, "No Clip", false, function(v)
    State.NoClip = v
    if not v then
        local c = LP.Character
        if c then
            for _, p in pairs(c:GetDescendants()) do
                if p:IsA("BasePart") then p.CanCollide = true end
            end
        end
    end
end)
makeSlider(MiscPage, "Walk Speed", 16, 300, 16, function(v)
    local h = getHumanoid()
    if h then h.WalkSpeed = v end
end)
makeSlider(MiscPage, "Jump Power", 50, 500, 50, function(v)
    local h = getHumanoid()
    if h then h.JumpPower = v end
end)

for _, page in pairs(Pages) do
    local total = 0
    for _, c in pairs(page:GetChildren()) do
        if c:IsA("GuiObject") then total = total + c.Size.Y.Offset + 5 end
    end
    page.Size = UDim2.new(1, 0, 0, total)
end
local maxH = 0
for _, p in pairs(Pages) do
    if p.Size.Y.Offset > maxH then maxH = p.Size.Y.Offset end
end
ContentScroll.CanvasSize = UDim2.new(0, 0, 0, maxH + 16)
Pages["Farm"].Visible = true

local OpenBtn = Instance.new("TextButton")
OpenBtn.Size = UDim2.new(0, 50, 0, 50)
OpenBtn.Position = UDim2.new(0, 10, 0.5, -25)
OpenBtn.BackgroundColor3 = Color3.fromRGB(30, 30, 38)
OpenBtn.BorderSizePixel = 0
OpenBtn.Text = "BF"
OpenBtn.TextColor3 = Color3.fromRGB(80, 180, 255)
OpenBtn.Font = Enum.Font.GothamBold
OpenBtn.TextSize = 16
OpenBtn.Parent = ScreenGui
Instance.new("UICorner", OpenBtn).CornerRadius = UDim.new(0, 25)
OpenBtn.MouseButton1Click:Connect(function() Main.Visible = not Main.Visible end)

print("[BF Hub v2] loaded")
