-- VietAnh Hub v11 | UI đầu, đánh đúng tầm, quest đúng NPC, bay mượt, speed/jump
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
    God = false, Noclip = false, Buso = false, Obs = false,
    Ability = false, Race = false,
    ESP = {Mob = false, Player = false},
    Range = 300, FlySpeed = 260,
}

-- ═══════ UI TRƯỚC ═══════
local G = Instance.new("ScreenGui")
G.Name = "VietAnh_Hub"
G.ResetOnSpawn = false
G.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
pcall(function() G.Parent = game.CoreGui end)
if not G.Parent then pcall(function() G.Parent = LP:WaitForChild("PlayerGui") end) end

local M = Instance.new("Frame")
M.Size = UDim2.new(0, 560, 0, 440)
M.Position = UDim2.new(0.5, -280, 0.5, -220)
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
TTL.Text = "VietAnh Hub v11"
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
CB.MouseButton1Click:Connect(function() G.Enabled = false end)

local TabBar = Instance.new("Frame")
TabBar.Size = UDim2.new(1, 0, 0, 30)
TabBar.Position = UDim2.new(0, 0, 0, 36)
TabBar.BackgroundTransparency = 1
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
local CL = Instance.new("UIListLayout")
CL.Padding = UDim.new(0, 5)
CL.SortOrder = Enum.SortOrder.LayoutOrder
CL.Parent = CS
local CP = Instance.new("UIPadding")
CP.PaddingTop = UDim.new(0, 8)
CP.PaddingLeft = UDim.new(0, 8)
CP.PaddingRight = UDim.new(0, 8)
CP.PaddingBottom = UDim.new(0, 8)
CP.Parent = CS

local Pages = {}
local function tab(name)
    local b = Instance.new("TextButton")
    b.Size = UDim2.new(0, 74, 0, 26)
    b.BackgroundColor3 = Color3.fromRGB(40, 40, 52)
    b.BorderSizePixel = 0
    b.Text = name
    b.TextColor3 = Color3.fromRGB(220, 220, 230)
    b.Font = Enum.Font.Gotham
    b.TextSize = 11
    b.Parent = TabBar
    Instance.new("UICorner", b).CornerRadius = UDim.new(0, 5)
    local p = Instance.new("Frame")
    p.Size = UDim2.new(1, 0, 0, 0)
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
    b.Size = UDim2.new(0, 44, 0, 22)
    b.Position = UDim2.new(1, -44, 0, 3)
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

-- ═══════ HELPERS ═══════
local function root() local c = LP.Character; return c and c:FindFirstChild("HumanoidRootPart") end
local function hum() local c = LP.Character; return c and c:FindFirstChildOfClass("Humanoid") end
local function lvl()
    local ok, v = pcall(function() return LP.Data.Level.Value end)
    if ok and v then return v end
    local ls = LP:FindFirstChild("leaderstats")
    return (ls and ls:FindFirstChild("Level") and ls.Level.Value) or 1
end

local Q = {
    {1,9,"Bandit","Bandit",1,Vector3.new(-1146,13,-1602)},
    {10,29,"Monkey","Monkey",10,Vector3.new(-1140,13,-1560)},
    {30,59,"Gorilla","Gorilla",30,Vector3.new(-1130,13,-1500)},
    {60,99,"Pirate","Pirate",60,Vector3.new(-1310,15,-1130)},
    {100,149,"Brute","Brute",100,Vector3.new(-2070,15,-1430)},
    {150,199,"Desert Bandit","Desert Bandit",150,Vector3.new(-1900,15,-1620)},
    {200,299,"Desert Officer","Desert Officer",200,Vector3.new(-1900,15,-1620)},
    {300,399,"Snow Bandit","Snow Bandit",300,Vector3.new(200,15,-2000)},
    {400,499,"Snowman","Snowman",400,Vector3.new(200,15,-2000)},
    {500,699,"Sky Bandit","Sky Bandit",500,Vector3.new(-1500,200,200)},
    {700,899,"Marine","Marine",700,Vector3.new(-4000,60,4000)},
    {900,1199,"Jungle Pirate","Jungle Pirate",900,Vector3.new(-1600,60,-1200)},
    {1200,1499,"Raider","Raider",1200,Vector3.new(-1900,60,-1600)},
    {1500,1799,"Mercenary","Mercenary",1500,Vector3.new(2500,60,-2000)},
    {1800,2099,"Snow Trooper","Snow Trooper",1800,Vector3.new(200,60,-2000)},
    {2100,2399,"Pirate","Pirate",2100,Vector3.new(2500,60,3000)},
    {2400,2799,"Marine Captain","Marine Captain",2400,Vector3.new(5000,60,3000)},
    {2800,3200,"Viking","Viking",2800,Vector3.new(2000,60,2000)},
}
local function qFor(l)
    for _, q in ipairs(Q) do
        if l >= q[1] and l <= q[2] then return q end
    end
    return Q[#Q]
end

-- Bay mượt
local flyConn = nil
local function stopFly()
    if flyConn then flyConn:Disconnect(); flyConn = nil end
    local h = hum(); if h then h.PlatformStand = false end
end
local function flyTo(pos)
    local r, h = root(), hum()
    if not r or not h then return end
    h.PlatformStand = true
    if flyConn then flyConn:Disconnect() end
    flyConn = HS.Heartbeat:Connect(function()
        local rt = root(); local hm = hum()
        if not rt or not hm then stopFly(); return end
        local cur = rt.Position
        local dist = (pos - cur).Magnitude
        if dist < 6 then stopFly(); return end
        local dir = (pos - cur).Unit
        local step = math.min(dist, S.FlySpeed * (1/60))
        rt.Velocity = Vector3.zero
        rt.CFrame = CFrame.new(cur + dir * step, pos)
    end)
end

-- Quái (loại NPC bằng check "[Lv.")
local function isEnemy(v)
    if not v:IsA("Model") or v == LP.Character then return false end
    if P:GetPlayerFromCharacter(v) then return false end
    local h = v:FindFirstChildOfClass("Humanoid")
    local r = v:FindFirstChild("HumanoidRootPart")
    return h and r and h.Health > 0
end
local function isMob(v)
    if not isEnemy(v) then return false end
    return v.Name:find("%[Lv%.") ~= nil or v.Name:lower():find("lvl") ~= nil
end
local function scanMobs(name)
    local t = {}
    for _, v in ipairs(WS:GetChildren()) do
        if isMob(v) and (not name or v.Name:lower():find(name:lower(), 1, true)) then table.insert(t, v) end
    end
    for _, f in ipairs(WS:GetChildren()) do
        if f:IsA("Folder") or f:IsA("Model") then
            for _, v in ipairs(f:GetChildren()) do
                if isMob(v) and (not name or v.Name:lower():find(name:lower(), 1, true)) then table.insert(t, v) end
            end
        end
    end
    return t
end
local function nearest(list, rng)
    local r = root(); if not r then return nil end
    local b, d0 = nil, rng or 300
    for _, e in ipairs(list) do
        local er = e:FindFirstChild("HumanoidRootPart")
        if er then
            local d = (er.Position - r.Position).Magnitude
            if d < d0 then b, d0 = e, d end
        end
    end
    return b
end

local function equipWeapon()
    local c = LP.Character; if not c then return end
    if c:FindFirstChildOfClass("Tool") then return end
    local bp = LP:FindFirstChild("Backpack"); if not bp then return end
    for _, t in ipairs(bp:GetChildren()) do
        if t:IsA("Tool") then
            pcall(function() hum():EquipTool(t) end)
            return
        end
    end
end

local function atk()
    equipWeapon()
    local c = LP.Character
    local tool = c and c:FindFirstChildOfClass("Tool")
    if tool then
        pcall(function() tool:Activate() end)
        local lcr = tool:FindFirstChild("LeftClickRemote")
        if lcr and lcr:IsA("RemoteEvent") then pcall(function() lcr:FireServer() end) end
    end
    pcall(function()
        VU:CaptureController()
        VU:ClickButton1(Vector2.new(0.5, 0.5))
    end)
end

local function attackMob(e)
    local r = root(); if not r or not e then return end
    local er = e:FindFirstChild("HumanoidRootPart"); if not er then return end
    -- đứng sau lưng, cùng độ cao
    local behind = er.CFrame * CFrame.new(0, 0, 3.5)
    if (r.Position - behind.Position).Magnitude > 8 then
        flyTo(behind.Position)
        task.wait(0.3)
    end
    for _ = 1, 15 do
        if not e.Parent then break end
        local h = e:FindFirstChildOfClass("Humanoid")
        if not h or h.Health <= 0 then break end
        local rt = root()
        if rt and er and er.Parent then
            rt.CFrame = er.CFrame * CFrame.new(0, 0, 3.5)
        end
        atk()
        task.wait(0.11)
    end
end

local function currentQuestName()
    local ok, v = pcall(function() return LP.PlayerGui.Quest.QuestName.Value end)
    if ok and v then return v end
    return ""
end
local function hasQuest(q)
    local cur = currentQuestName()
    return cur ~= "" and cur:lower():find(q[4]:lower(), 1, true) ~= nil
end
local function startQ(q)
    if CF then pcall(function() CF:InvokeServer("StartQuest", q[4], q[5]) end) end
end

-- ═══════ LOOP AUTO QUEST ═══════
task.spawn(function()
    while task.wait(1.5) do
        if S.Quest then
            local q = qFor(lvl())
            if q then
                if not hasQuest(q) then
                    local r = root()
                    if r then
                        if (r.Position - q[6]).Magnitude > 40 then
                            flyTo(q[6] + Vector3.new(0, 5, 0))
                        else
                            startQ(q); task.wait(0.4)
                        end
                    end
                else
                    local mob = nearest(scanMobs(q[3]), S.Range)
                    if mob then attackMob(mob)
                    else
                        local r = root()
                        if r and (r.Position - q[6]).Magnitude > 200 then
                            flyTo(q[6] + Vector3.new(0, 5, 0))
                        end
                    end
                end
            end
        end
    end
end)

task.spawn(function()
    while task.wait(0.2) do
        if S.Attack then
            local m = nearest(scanMobs(), S.Range)
            if m then attackMob(m) end
        end
    end
end)

-- ═══════ CHEST ═══════
local function scanChests()
    local t = {}
    for _, v in ipairs(WS:GetDescendants()) do
        if (v:IsA("BasePart") or v:IsA("Model")) and (v.Name == "Chest" or v.Name == "Treasure Chest") then
            table.insert(t, v)
        end
    end
    return t
end
local function openChest(c)
    local part = c:IsA("BasePart") and c or (c:FindFirstChild("Handle") or c:FindFirstChildWhichIsA("BasePart"))
    if not part then return end
    flyTo(part.Position + Vector3.new(0, 2, 0))
    task.wait(0.3)
    local r = root()
    if r then r.CFrame = CFrame.new(part.Position + Vector3.new(0, 2, 0)) end
    for _, d in ipairs(c:GetDescendants()) do
        if d:IsA("ProximityPrompt") then
            pcall(function() d:InputHoldBegin(); task.wait(0.1); d:InputHoldEnd() end)
        elseif d:IsA("ClickDetector") then
            pcall(function() fireclickdetector(d) end)
        end
    end
    task.wait(0.5)
end

task.spawn(function()
    while task.wait(1.2) do
        if S.Chest and not flyConn then
            local c = nearest(scanChests(), 600)
            if c then openChest(c) end
        end
        if S.Fruit then
            local r = root()
            if r then
                for _, v in ipairs(WS:GetChildren()) do
                    if (v:IsA("Tool") or v:IsA("Model")) and v.Name:lower():find("fruit") then
                        local h = v:FindFirstChild("Handle")
                        if h and (h.Position - r.Position).Magnitude < 300 then
                            flyTo(h.Position + Vector3.new(0, 3, 0))
                            task.wait(0.4)
                            pcall(function() v:Activate() end)
                        end
                    end
                end
            end
        end
    end
end)

-- ═══════ HAKI / SKILL / RACE ═══════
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
local bought = {}
local function buy(n)
    if bought[n] then return end
    pcall(function() if CF then CF:InvokeServer("Buy" .. n) end end)
    bought[n] = true
end
task.spawn(function()
    while task.wait(2) do
        if S.Ability then buy("AirJump"); buy("FlashStep"); buy("Geppo"); buy("Soru"); buy("Buso") end
    end
end)
task.spawn(function()
    while task.wait(3) do
        if S.Race then pcall(function() if CF then CF:InvokeServer("Race", "Change") end end) end
    end
end)

-- ═══════ GOD / NOCLIP ═══════
HS.Heartbeat:Connect(function()
    if S.God then local h = hum(); if h then h.Health = h.MaxHealth end end
    if S.Noclip then
        local c = LP.Character
        if c then
            for _, p in ipairs(c:GetDescendants()) do
                if p:IsA("BasePart") then p.CanCollide = false end
            end
        end
    end
end)

-- ═══════ ESP ═══════
local ESPF = Instance.new("Folder")
ESPF.Name = "VietAnh_ESP"
pcall(function() ESPF.Parent = game.CoreGui end)
if not ESPF.Parent then pcall(function() ESPF.Parent = LP:WaitForChild("PlayerGui") end) end
local ESPO = {}
local function doESP(inst, tag, col, txt)
    if ESPO[inst] or not inst then return end
    local tgt = inst:IsA("Model") and (inst:FindFirstChild("HumanoidRootPart") or inst:FindFirstChild("Handle")) or inst
    if not tgt or not tgt:IsA("BasePart") then return end
    local bb = Instance.new("BillboardGui")
    bb.Size = UDim2.new(0, 90, 0, 30)
    bb.AlwaysOnTop = true
    bb.Adornee = tgt
    bb.Parent = ESPF
    local f = Instance.new("Frame")
    f.Size = UDim2.new(1, 0, 1, 0)
    f.BackgroundColor3 = col
    f.BackgroundTransparency = 0.5
    f.BorderSizePixel = 2
    f.BorderColor3 = col
    f.Parent = bb
    local l = Instance.new("TextLabel")
    l.Size = UDim2.new(1, 0, 1, 0)
    l.BackgroundTransparency = 1
    l.TextColor3 = Color3.new(1, 1, 1)
    l.Font = Enum.Font.GothamBold
    l.TextSize = 11
    l.Text = txt
    l.Parent = f
    ESPO[inst] = {billboard = bb, tag = tag}
end
local function clearESP(tag)
    for o, d in pairs(ESPO) do
        if not tag or d.tag == tag then
            if d.billboard then d.billboard:Destroy() end
            ESPO[o] = nil
        end
    end
end
task.spawn(function()
    while task.wait(0.3) do
        if S.ESP.Mob then
            for _, v in ipairs(scanMobs()) do doESP(v, "mob", Color3.fromRGB(255, 60, 60), v.Name) end
        else clearESP("mob") end
        if S.ESP.Player then
            for _, p in ipairs(P:GetPlayers()) do
                if p ~= LP and p.Character then doESP(p.Character, "player", Color3.fromRGB(100, 180, 255), p.Name) end
            end
        else clearESP("player") end
    end
end)

-- ═══════ GẮN CHỨC NĂNG ═══════
local FP = tab("Nông Trại")
toggle(FP, "Tự động làm nhiệm vụ", false, function(v) S.Quest = v; if not v then stopFly() end end)
toggle(FP, "Tự động đánh quái", false, function(v) S.Attack = v end)
toggle(FP, "Tự động nhặt rương", false, function(v) S.Chest = v end)
toggle(FP, "Tự động lấy trái", false, function(v) S.Fruit = v end)
slider(FP, "Tầm quét quái", 50, 800, 300, function(v) S.Range = v end)

local HP = tab("Haki")
toggle(HP, "Tự bật Buso", false, function(v) S.Buso = v end)
toggle(HP, "Tự bật Quan sát", false, function(v) S.Obs = v end)
toggle(HP, "Tự mua kỹ năng", false, function(v) S.Ability = v end)

local RP = tab("Tộc")
toggle(RP, "Tự đổi tộc", false, function(v) S.Race = v end)

local BP = tab("Bay Đảo")
local ISL = {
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
for _, isl in ipairs(ISL) do
    btn(BP, "Bay tới: " .. isl[1], function() flyTo(isl[2]) end)
end
slider(BP, "Tốc độ bay", 100, 500, 260, function(v) S.FlySpeed = v end)

local EP = tab("ESP")
toggle(EP, "ESP Quái", false, function(v) S.ESP.Mob = v; if not v then clearESP("mob") end end)
toggle(EP, "ESP Người Chơi", false, function(v) S.ESP.Player = v; if not v then clearESP("player") end end)

local MP = tab("Khác")
toggle(MP, "Bất Tử", false, function(v) S.God = v end)
toggle(MP, "Xuyên Tường", false, function(v)
    S.Noclip = v
    if not v then
        local c = LP.Character
        if c then
            for _, p in ipairs(c:GetDescendants()) do
                if p:IsA("BasePart") then p.CanCollide = true end
            end
        end
    end
end)
slider(MP, "Tốc Độ Chạy", 16, 300, 16, function(v)
    local h = hum(); if h then h.WalkSpeed = v end
end)
slider(MP, "Lực Nhảy", 50, 500, 50, function(v)
    local h = hum(); if h then h.JumpPower = v end
end)

for _, pg in pairs(Pages) do
    local total = 0
    for _, c in ipairs(pg:GetChildren()) do
        if c:IsA("GuiObject") then total = total + c.Size.Y.Offset + 5 end
    end
    pg.Size = UDim2.new(1, 0, 0, total)
end
local mh = 0
for _, pg in pairs(Pages) do if pg.Size.Y.Offset > mh then mh = pg.Size.Y.Offset end end
CS.CanvasSize = UDim2.new(0, 0, 0, mh + 16)
Pages["Nông Trại"].Visible = true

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

print("[VietAnh Hub v11] loaded OK")
