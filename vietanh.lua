-- VietAnh Hub v8 | Quest đúng level + bay từng chặng + auto đánh chuẩn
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
    ESP = {Mob = false, Chest = false, Fruit = false, Player = false},
    Range = 350, Flying = false, StepDelay = 0.04, StepDist = 18,
}

local function root() local c = LP.Character; return c and c:FindFirstChild("HumanoidRootPart") end
local function hum() local c = LP.Character; return c and c:FindFirstChildOfClass("Humanoid") end
local function lvl()
    local ok, v = pcall(function() return LP.Data.Level.Value end)
    if ok and v then return v end
    local ls = LP:FindFirstChild("leaderstats")
    return (ls and ls:FindFirstChild("Level") and ls.Level.Value) or 1
end

-- Danh sách quest chính xác (tên quest gốc Blox Fruits + level)
local Q = {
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
local function qFor(l)
    for _, q in ipairs(Q) do if l >= q[1] and l <= q[2] then return q end end
    return Q[#Q]
end

-- Bay từng chặng nhỏ để không văng
local function flyTo(pos, spd)
    local r, h = root(), hum()
    if not r or not h or S.Flying then return end
    S.Flying = true
    h.PlatformStand = true
    r.Anchored = true
    local ok = pcall(function()
        local last = tick()
        while S.Flying do
            local cur = r.Position
            local dist = (pos - cur).Magnitude
            if dist < 3 then break end
            local step = math.min(dist, S.StepDist)
            local dir = (pos - cur).Unit
            r.CFrame = CFrame.new(cur + dir * step, cur)
            task.wait(S.StepDelay)
        end
    end)
    r.Anchored = false
    h.PlatformStand = false
    S.Flying = false
end

local function isEnemy(v)
    if not v:IsA("Model") or v == LP.Character then return false end
    if P:GetPlayerFromCharacter(v) then return false end
    local h = v:FindFirstChildOfClass("Humanoid")
    local r = v:FindFirstChild("HumanoidRootPart")
    return h and r and h.Health > 0 and r.Position.Y > -300 and r.Position.Y < 800
end

local function scanEnemies(name)
    local t = {}
    for _, fn in ipairs({"Enemies","NPCs","Mobs"}) do
        local f = WS:FindFirstChild(fn)
        if f then for _, v in ipairs(f:GetChildren()) do if isEnemy(v) then table.insert(t, v) end end end
    end
    if #t == 0 then for _, v in ipairs(WS:GetChildren()) do if isEnemy(v) then table.insert(t, v) end end end
    if name then
        local f = {}
        for _, v in ipairs(t) do if v.Name:lower():find(name:lower(), 1, true) then table.insert(f, v) end end
        return f
    end
    return t
end

local function nearest(list, rng)
    local r = root(); if not r then return nil end
    local b, d0 = nil, rng or 350
    for _, e in ipairs(list) do
        local er = e:FindFirstChild("HumanoidRootPart")
        if er then
            local d = (er.Position - r.Position).Magnitude
            if d < d0 then b, d0 = e, d end
        end
    end
    return b
end

-- Đánh: trang bị melee nếu có, spam 3 nguồn
local function equipWeapon()
    local c = LP.Character; if not c then return end
    if c:FindFirstChildOfClass("Tool") then return end
    local bp = LP:FindFirstChild("Backpack"); if not bp then return end
    for _, t in ipairs(bp:GetChildren()) do
        if t:IsA("Tool") and (t.ToolTip:lower():find("sword") or t.ToolTip:lower():find("melee") or t.Name:lower():find("sword") or t.Name:lower():find("fist")) then
            pcall(function() hum():EquipTool(t) end)
            return
        end
    end
    -- không có thì lấy bất kỳ tool nào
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
        local lcr = tool:FindFirstChild("LeftClickRemote")
        if lcr and lcr:IsA("RemoteEvent") then pcall(function() lcr:FireServer() end) end
    end
    if Rem then
        local cb = Rem:FindFirstChild("Combat")
        if cb and cb:IsA("RemoteEvent") then pcall(function() cb:FireServer("M1") end) end
    end
    pcall(function()
        VU:CaptureController()
        VU:ClickButton1(Vector2.new(0, 0))
    end)
end

local function attackMob(e)
    local r = root(); if not r or not e then return end
    local er = e:FindFirstChild("HumanoidRootPart"); if not er then return end
    local above = er.Position + Vector3.new(0, 12, 0)
    if (r.Position - above).Magnitude > 10 then flyTo(above, 180) end
    for _ = 1, 5 do
        if not e.Parent then break end
        local h = e:FindFirstChildOfClass("Humanoid")
        if not h or h.Health <= 0 then break end
        atk(); task.wait(0.1)
    end
end

-- Kiểm tra đã có quest đúng chưa (tránh gọi lặp)
local function hasQuest(q)
    local ok, cur = pcall(function() return LP.PlayerGui.Quest.QuestName.Value end)
    if ok and cur and cur:find(q[3], 1, true) then return true end
    return false
end

local function startQ(q)
    if CF then
        pcall(function() CF:InvokeServer("StartQuest", q[3], q[1]) end)
        pcall(function() CF:InvokeServer("StartQuest", q[3], q[2]) end)
    end
end

task.spawn(function()
    while task.wait(1.2) do
        if S.Quest and not S.Flying then
            local q = qFor(lvl())
            if q then
                if not hasQuest(q) then
                    local r = root()
                    if r and (r.Position - q[4]).Magnitude > 60 then
                        flyTo(q[4] + Vector3.new(0, 5, 0), 180)
                    end
                    if (root() and (root().Position - q[4]).Magnitude <= 80) then
                        startQ(q)
                        task.wait(0.3)
                    end
                else
                    local e = nearest(scanEnemies(q[3]), S.Range)
                    if e then attackMob(e) else
                        -- chưa có quái quanh → đứng chờ tại NPC
                        local r = root()
                        if r and (r.Position - q[4]).Magnitude > 100 then
                            flyTo(q[4] + Vector3.new(0, 5, 0), 180)
                        end
                    end
                end
            end
        end
    end
end)

task.spawn(function()
    while task.wait(0.2) do
        if S.Attack and not S.Flying then
            local e = nearest(scanEnemies(), S.Range)
            if e then attackMob(e) end
        end
    end
end)

local function scanParts(name)
    local t = {}
    for _, v in ipairs(WS:GetDescendants()) do
        if v:IsA("BasePart") and v.Name == name then table.insert(t, v) end
    end
    return t
end

task.spawn(function()
    while task.wait(0.7) do
        if S.Chest and not S.Flying then
            local c = nearest(scanParts("Chest"), 500)
            if c then flyTo(c.Position + Vector3.new(0, 5, 0), 180) end
        end
        if S.Fruit and not S.Flying then
            local r = root()
            if r then
                for _, v in ipairs(WS:GetChildren()) do
                    if (v:IsA("Tool") or v:IsA("Model")) and v.Name:lower():find("fruit") then
                        local h = v:FindFirstChild("Handle")
                        if h and (h.Position - r.Position).Magnitude < 300 then
                            flyTo(h.Position + Vector3.new(0, 5, 0), 180)
                            task.wait(0.2); pcall(function() v:Activate() end)
                        end
                    end
                end
            end
        end
    end
end)

local function key(k)
    pcall(function()
        VIM:SendKeyEvent(true, k, false, game); task.wait(0.05); VIM:SendKeyEvent(false, k, false, game)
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
    pcall(function() if CF then CF:InvokeServer("Buy" .. n) end end); bought[n] = true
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

HS.Heartbeat:Connect(function()
    if S.God then local h = hum(); if h then h.Health = h.MaxHealth end end
    if S.Noclip then
        local c = LP.Character
        if c then for _, p in ipairs(c:GetDescendants()) do if p:IsA("BasePart") then p.CanCollide = false end end end
    end
end)

-- ESP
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
    bb.Size = UDim2.new(0, 90, 0, 30); bb.AlwaysOnTop = true; bb.Adornee = tgt; bb.Parent = ESPF
    local f = Instance.new("Frame")
    f.Size = UDim2.new(1, 0, 1, 0); f.BackgroundColor3 = col; f.BackgroundTransparency = 0.5
    f.BorderSizePixel = 2; f.BorderColor3 = col; f.Parent = bb
    local l = Instance.new("TextLabel")
    l.Size = UDim2.new(1, 0, 1, 0); l.BackgroundTransparency = 1
    l.TextColor3 = Color3.new(1, 1, 1); l.Font = Enum.Font.GothamBold; l.TextSize = 11
    l.Text = txt; l.Parent = f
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
        if S.ESP.Mob then for _, e in ipairs(scanEnemies()) do doESP(e, "mob", Color3.fromRGB(255, 60, 60), e.Name) end else clearESP("mob") end
        if S.ESP.Chest then for _, c in ipairs(scanParts("Chest")) do doESP(c, "chest", Color3.fromRGB(255, 220, 80), "Rương") end else clearESP("chest") end
        if S.ESP.Fruit then
            for _, v in ipairs(WS:GetChildren()) do
                if (v:IsA("Tool") or v:IsA("Model")) and v.Name:lower():find("fruit") then doESP(v, "fruit", Color3.fromRGB(120, 255, 120), v.Name) end
            end
        else clearESP("fruit") end
        if S.ESP.Player then
            for _, p in ipairs(P:GetPlayers()) do if p ~= LP and p.Character then doESP(p.Character, "player", Color3.fromRGB(100, 180, 255), p.Name) end end
        else clearESP("player") end
    end
end)

-- ═══ UI ═══
local G = Instance.new("ScreenGui")
G.Name = "VietAnh_Hub"; G.ResetOnSpawn = false
pcall(function() G.Parent = game.CoreGui end)
if not G.Parent then pcall(function() G.Parent = LP:WaitForChild("PlayerGui") end) end

local M = Instance.new("Frame")
M.Size = UDim2.new(0, 540, 0, 420); M.Position = UDim2.new(0.5, -270, 0.5, -210)
M.BackgroundColor3 = Color3.fromRGB(18, 18, 22); M.BorderSizePixel = 0
M.Active = true; M.Draggable = true; M.Parent = G
Instance.new("UICorner", M).CornerRadius = UDim.new(0, 8)

local TB = Instance.new("Frame")
TB.Size = UDim2.new(1, 0, 0, 34); TB.BackgroundColor3 = Color3.fromRGB(30, 30, 38)
TB.BorderSizePixel = 0; TB.Parent = M
Instance.new("UICorner", TB).CornerRadius = UDim.new(0, 8)

local TTL = Instance.new("TextLabel")
TTL.Size = UDim2.new(1, -80, 1, 0); TTL.Position = UDim2.new(0, 12, 0, 0)
TTL.BackgroundTransparency = 1; TTL.Text = "VietAnh Hub v8"
TTL.TextColor3 = Color3.fromRGB(230, 230, 240); TTL.Font = Enum.Font.GothamBold
TTL.TextSize = 14; TTL.TextXAlignment = Enum.TextXAlignment.Left; TTL.Parent = TB

local CB = Instance.new("TextButton")
CB.Size = UDim2.new(0, 28, 0, 28); CB.Position = UDim2.new(1, -32, 0, 3)
CB.BackgroundColor3 = Color3.fromRGB(200, 60, 60); CB.BorderSizePixel = 0
CB.Text = "X"; CB.TextColor3 = Color3.new(1, 1, 1); CB.Font = Enum.Font.GothamBold
CB.TextSize = 14; CB.Parent = TB
Instance.new("UICorner", CB).CornerRadius = UDim.new(0, 6)
CB.MouseButton1Click:Connect(function() G.Enabled = false end)

local TabBar = Instance.new("Frame")
TabBar.Size = UDim2.new(1, 0, 0, 30); TabBar.Position = UDim2.new(0, 0, 0, 36)
TabBar.BackgroundTransparency = 1; TabBar.Parent = M
local TabL = Instance.new("UIListLayout")
TabL.FillDirection = Enum.FillDirection.Horizontal; TabL.Padding = UDim.new(0, 4); TabL.Parent = TabBar

local Cont = Instance.new("Frame")
Cont.Size = UDim2.new(1, -12, 1, -78); Cont.Position = UDim2.new(0, 6, 0, 72)
Cont.BackgroundColor3 = Color3.fromRGB(24, 24, 30); Cont.BorderSizePixel = 0; Cont.Parent = M
Instance.new("UICorner", Cont).CornerRadius = UDim.new(0, 6)

local CS = Instance.new("ScrollingFrame")
CS.Size = UDim2.new(1, 0, 1, 0); CS.BackgroundTransparency = 1
CS.ScrollBarThickness = 4; CS.CanvasSize = UDim2.new(0, 0, 0, 0); CS.Parent = Cont
local CL = Instance.new("UIListLayout")
CL.Padding = UDim.new(0, 5); CL.SortOrder = Enum.SortOrder.LayoutOrder; CL.Parent = CS
local CP = Instance.new("UIPadding")
CP.PaddingTop = UDim.new(0, 8); CP.PaddingLeft = UDim.new(0, 8)
CP.PaddingRight = UDim.new(0, 8); CP.PaddingBottom = UDim.new(0, 8); CP.Parent = CS

local Pages = {}
local function tab(name)
    local b = Instance.new("TextButton")
    b.Size = UDim2.new(0, 70, 0, 26); b.BackgroundColor3 = Color3.fromRGB(40, 40, 52)
    b.BorderSizePixel = 0; b.Text = name; b.TextColor3 = Color3.fromRGB(220, 220, 230)
    b.Font = Enum.Font.Gotham; b.TextSize = 11; b.Parent = TabBar
    Instance.new("UICorner", b).CornerRadius = UDim.new(0, 5)
    local p = Instance.new("Frame")
    p.Size = UDim2.new(1, 0, 0, 0); p.BackgroundTransparency = 1; p.Visible = false; p.Parent = CS
    local l = Instance.new("UIListLayout")
    l.Padding = UDim.new(0, 5); l.SortOrder = Enum.SortOrder.LayoutOrder; l.Parent = p
    Pages[name] = p
    b.MouseButton1Click:Connect(function()
        for n, pg in pairs(Pages) do pg.Visible = (n == name) end
    end)
    return p
end

local function toggle(p, txt, init, cb)
    local row = Instance.new("Frame")
    row.Size = UDim2.new(1, 0, 0, 28); row.BackgroundTransparency = 1; row.Parent = p
    local l = Instance.new("TextLabel")
    l.Size = UDim2.new(0.72, 0, 1, 0); l.BackgroundTransparency = 1; l.Text = txt
    l.TextColor3 = Color3.fromRGB(220, 220, 230); l.Font = Enum.Font.Gotham
    l.TextSize = 12; l.TextXAlignment = Enum.TextXAlignment.Left; l.Parent = row
    local b = Instance.new("TextButton")
    b.Size = UDim2.new(0, 44, 0, 22); b.Position = UDim2.new(1, -44, 0, 3)
    b.BackgroundColor3 = init and Color3.fromRGB(80, 200, 120) or Color3.fromRGB(60, 60, 72)
    b.BorderSizePixel = 0; b.Text = init and "BẬT" or "TẮT"
    b.TextColor3 = Color3.new(1, 1, 1); b.Font = Enum.Font.GothamBold
    b.TextSize = 11; b.Parent = row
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
    b.Size = UDim2.new(1, 0, 0, 28); b.BackgroundColor3 = Color3.fromRGB(45, 45, 58)
    b.BorderSizePixel = 0; b.Text = txt; b.TextColor3 = Color3.fromRGB(220, 220, 230)
    b.Font = Enum.Font.Gotham; b.TextSize = 12; b.Parent = p
    Instance.new("UICorner", b).CornerRadius = UDim.new(0, 5)
    b.MouseButton1Click:Connect(cb)
end

local FP = tab("Nông Trại")
toggle(FP, "Tự động làm nhiệm vụ", false, function(v) S.Quest = v end)
toggle(FP, "Tự động đánh quái", false, function(v) S.Attack = v end)
toggle(FP, "Tự động nhặt rương", false, function(v) S.Chest = v end)
toggle(FP, "Tự động lấy trái", false, function(v) S.Fruit = v end)

local HP = tab("Haki")
toggle(HP, "Tự bật Buso", false, function(v) S.Buso = v end)
toggle(HP, "Tự bật Quan sát", false, function(v) S.Obs = v end)
toggle(HP, "Tự mua kỹ năng", false, function(v) S.Ability = v end)
btn(HP, "Bay tới: Thầy kỹ năng", function() flyTo(Vector3.new(-9000, 60, -9000), 180) end)
btn(HP, "Bay tới: Thầy Quan sát", function() flyTo(Vector3.new(-1500, 200, 200), 180) end)

local RP = tab("Tộc")
toggle(RP, "Tự đổi tộc", false, function(v) S.Race = v end)
btn(RP, "Bay tới: Tort (Cafe)", function() flyTo(Vector3.new(-1200, 60, -4000), 180) end)
btn(RP, "Bay tới: Tort (Mansion)", function() flyTo(Vector3.new(2500, 60, -2000), 180) end)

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
    btn(BP, "Bay tới: " .. isl[1], function() flyTo(isl[2], 180) end)
end

local EP = tab("ESP")
toggle(EP, "ESP Quái", false, function(v) S.ESP.Mob = v; if not v then clearESP("mob") end end)
toggle(EP, "ESP Rương", false, function(v) S.ESP.Chest = v; if not v then clearESP("chest") end end)
toggle(EP, "ESP Trái", false, function(v) S.ESP.Fruit = v; if not v then clearESP("fruit") end end)
toggle(EP, "ESP Người Chơi", false, function(v) S.ESP.Player = v; if not v then clearESP("player") end end)

local MP = tab("Khác")
toggle(MP, "Bất Tử", false, function(v) S.God = v end)
toggle(MP, "Xuyên Tường", false, function(v)
    S.Noclip = v
    if not v then
        local c = LP.Character
        if c then for _, p in ipairs(c:GetDescendants()) do if p:IsA("BasePart") then p.CanCollide = true end end end
    end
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
OB.Size = UDim2.new(0, 50, 0, 50); OB.Position = UDim2.new(0, 10, 0.5, -25)
OB.BackgroundColor3 = Color3.fromRGB(30, 30, 38); OB.BorderSizePixel = 0
OB.Text = "VA"; OB.TextColor3 = Color3.fromRGB(80, 180, 255)
OB.Font = Enum.Font.GothamBold; OB.TextSize = 16; OB.Parent = G
Instance.new("UICorner", OB).CornerRadius = UDim.new(0, 25)
OB.MouseButton1Click:Connect(function() M.Visible = not M.Visible end)

print("[VietAnh Hub v8] loaded OK")
