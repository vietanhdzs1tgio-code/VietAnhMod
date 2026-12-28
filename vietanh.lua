-- vietanh.lua (VA Hub v18.0 - Full Sea 1 + PVP + Random + Clean Lifecycle)
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Lighting = game:GetService("Lighting")
local UserInputService = game:GetService("UserInputService")
local VirtualInputManager = game:GetService("VirtualInputManager")

local LocalPlayer = Players.LocalPlayer
local PlayerGui = LocalPlayer:WaitForChild("PlayerGui")

local Env = (typeof(getgenv) == "function" and getgenv()) or shared
Env.VA_Hub_Session = (Env.VA_Hub_Session or 0) + 1
Env.VA_Hub_Connections = Env.VA_Hub_Connections or {}
Env.VA_Hub_Tasks = Env.VA_Hub_Tasks or {}

for i = #Env.VA_Hub_Connections, 1, -1 do
    local conn = Env.VA_Hub_Connections[i]
    pcall(function() conn:Disconnect() end)
    Env.VA_Hub_Connections[i] = nil
end

for i = #Env.VA_Hub_Tasks, 1, -1 do
    local th = Env.VA_Hub_Tasks[i]
    pcall(function() task.cancel(th) end)
    Env.VA_Hub_Tasks[i] = nil
end

local ScriptSession = Env.VA_Hub_Session
local Connections = {}

local function TrackConn(conn)
    table.insert(Connections, conn)
    table.insert(Env.VA_Hub_Connections, conn)
    return conn
end

local function IsAliveSession()
    return Env.VA_Hub_Session == ScriptSession
end

local function SpawnGuarded(fn)
    local th = task.spawn(function()
        if not IsAliveSession() then return end
        fn()
    end)
    table.insert(Env.VA_Hub_Tasks, th)
    return th
end

local function WaitGuarded(sec)
    local deadline = os.clock() + (sec or 0.05)
    while IsAliveSession() and os.clock() < deadline do
        task.wait(math.min(0.05, deadline - os.clock()))
    end
    return IsAliveSession()
end

if PlayerGui:FindFirstChild("VA_Hub_Gui") then
    PlayerGui.VA_Hub_Gui:Destroy()
end

local State = {
    AutoFarm = false,
    AutoBoss = false,
    PullAllMobs = true,
    MeleeOnly = true,
    AutoHaki = true,
    UseSkills = false,
    AutoQuest = true,
    LockIsland = false,
    AutoPVP = false,
    PVP_MeleeCombo = true,
    PVP_FruitCombo = true,
    PVP_AutoKen = true,
    AutoKen = false,
    AutoRandom = false,
    SpeedHack = false,
    HighJump = false,
    Noclip = false,
    AutoFruit = false,
    ESP_Mob = false,
    ESP_Player = false,
    ESP_Fruit = false,
    FixLagSmooth = false,
    AntiCrashLowRam = false,
    MinecraftBlur = false,
}

local FarmHeight = 4.2
local JumpPowerVal = 110
local PullRadius = 220
local FallbackRandomPos = Vector3.new(-1601, 36, 154)

local Sea1Data = {
    { MinLv = 0,   MaxLv = 9,    Island = "Starter Island",      NpcPos = Vector3.new(1059, 16, 1549),    MobPos = Vector3.new(1145, 17, 1630),     Quest = "BanditQuest1",  Id = 1, Keys = { "bandit", "cướp" } },
    { MinLv = 10,  MaxLv = 14,   Island = "Jungle (Monkey)",     NpcPos = Vector3.new(-1598, 35, 153),   MobPos = Vector3.new(-1490, 23, 120),     Quest = "JungleQuest",   Id = 1, Keys = { "monkey", "khỉ" } },
    { MinLv = 15,  MaxLv = 29,   Island = "Jungle (Gorilla)",    NpcPos = Vector3.new(-1598, 35, 153),   MobPos = Vector3.new(-1140, 40, -500),    Quest = "JungleQuest",   Id = 2, Keys = { "gorilla" } },
    { MinLv = 30,  MaxLv = 39,   Island = "Pirate (Pirate)",     NpcPos = Vector3.new(-1141, 5, 3827),    MobPos = Vector3.new(-1210, 10, 3910),    Quest = "BuggyQuest1",   Id = 1, Keys = { "pirate", "hải tặc" } },
    { MinLv = 40,  MaxLv = 59,   Island = "Pirate (Brute)",      NpcPos = Vector3.new(-1141, 5, 3827),    MobPos = Vector3.new(-1145, 15, 4290),    Quest = "BuggyQuest1",   Id = 2, Keys = { "brute" } },
    { MinLv = 60,  MaxLv = 74,   Island = "Desert (Bandit)",     NpcPos = Vector3.new(894, 5, 4390),     MobPos = Vector3.new(930, 7, 4480),       Quest = "DesertQuest",   Id = 1, Keys = { "desert bandit", "cướp sa mạc" } },
    { MinLv = 75,  MaxLv = 89,   Island = "Desert (Officer)",    NpcPos = Vector3.new(894, 5, 4390),     MobPos = Vector3.new(1570, 10, 4370),     Quest = "DesertQuest",   Id = 2, Keys = { "desert officer" } },
    { MinLv = 90,  MaxLv = 99,   Island = "Frozen (Bandit)",     NpcPos = Vector3.new(1389, 87, -1298),  MobPos = Vector3.new(1350, 120, -1440),  Quest = "SnowQuest",     Id = 1, Keys = { "snow bandit", "băng cướp tuyết" } },
    { MinLv = 100, MaxLv = 119,  Island = "Frozen (Snowman)",    NpcPos = Vector3.new(1389, 87, -1298),  MobPos = Vector3.new(1200, 105, -1440),  Quest = "SnowQuest",     Id = 2, Keys = { "snowman", "người tuyết" } },
    { MinLv = 120, MaxLv = 139,  Island = "Marine (Soldier)",    NpcPos = Vector3.new(-5039, 28, 4324),   MobPos = Vector3.new(-4880, 22, 4290),    Quest = "MarineQuest2",  Id = 1, Keys = { "marine", "hải quân", "thượng sĩ" } },
    { MinLv = 140, MaxLv = 149,  Island = "Marine (ViceAdm)",    NpcPos = Vector3.new(-5039, 28, 4324),   MobPos = Vector3.new(-4800, 22, 4320),    Quest = "MarineQuest2",  Id = 2, Keys = { "vice admiral", "chief" } },
    { MinLv = 150, MaxLv = 174,  Island = "Sky Island 1",        NpcPos = Vector3.new(-4819, 927, -895),   MobPos = Vector3.new(-5001, 927, -788),   Quest = "SkyQuest",      Id = 1, Keys = { "sky bandit", "bầu trời", "thiên không" } },
    { MinLv = 175, MaxLv = 189,  Island = "Sky (DarkMaster)",    NpcPos = Vector3.new(-4819, 927, -895),   MobPos = Vector3.new(-5001, 927, -788),   Quest = "SkyQuest",      Id = 2, Keys = { "dark master" } },
    { MinLv = 190, MaxLv = 249,  Island = "Prison",              NpcPos = Vector3.new(4854, 5, 740),      MobPos = Vector3.new(5300, 15, 450),      Quest = "PrisonerQuest", Id = 1, Keys = { "prisoner", "warden", "tù" } },
    { MinLv = 250, MaxLv = 274,  Island = "Colosseum (Gladi)",   NpcPos = Vector3.new(-1577, 7, -2984),   MobPos = Vector3.new(-1420, 10, -3100),   Quest = "ColosseumQuest",Id = 1, Keys = { "gladiator" } },
    { MinLv = 275, MaxLv = 299,  Island = "Colosseum (Toga)",    NpcPos = Vector3.new(-1577, 7, -2984),   MobPos = Vector3.new(-1420, 10, -3100),   Quest = "ColosseumQuest",Id = 2, Keys = { "toga" } },
    { MinLv = 300, MaxLv = 349,  Island = "Magma (Military)",    NpcPos = Vector3.new(-5313, 12, 8515),    MobPos = Vector3.new(-5420, 20, 8600),    Quest = "MagmaQuest",    Id = 1, Keys = { "military" } },
    { MinLv = 350, MaxLv = 374,  Island = "Magma (Admiral)",     NpcPos = Vector3.new(-5313, 12, 8515),    MobPos = Vector3.new(-5530, 75, 8480),    Quest = "MagmaQuest",    Id = 2, Keys = { "magma admiral", "dung nham" } },
    { MinLv = 375, MaxLv = 399,  Island = "Underwater (Fish)",   NpcPos = Vector3.new(61122, 18, 1569),   MobPos = Vector3.new(61120, 55, 1820),   Quest = "FishmanQuest",  Id = 1, Keys = { "fishman", "người cá" } },
    { MinLv = 400, MaxLv = 449,  Island = "Underwater (Lord)",   NpcPos = Vector3.new(61122, 18, 1569),   MobPos = Vector3.new(61350, 30, 1245),   Quest = "FishmanQuest",  Id = 2, Keys = { "fishman lord" } },
    { MinLv = 450, MaxLv = 574,  Island = "Upper Sky (God)",     NpcPos = Vector3.new(-7863, 5545, -378),  MobPos = Vector3.new(-7900, 5630, -2000), Quest = "SkyExp1Quest",  Id = 1, Keys = { "god" } },
    { MinLv = 575, MaxLv = 624,  Island = "Upper Sky (Royal)",   NpcPos = Vector3.new(-7863, 5545, -378),  MobPos = Vector3.new(-7900, 5630, -2000), Quest = "SkyExp1Quest",  Id = 2, Keys = { "royal" } },
    { MinLv = 625, MaxLv = 699,  Island = "Fountain (Galley1)",  NpcPos = Vector3.new(5258, 38, 4050),     MobPos = Vector3.new(5500, 50, 4100),     Quest = "FountainQuest", Id = 1, Keys = { "galley pirate" } },
    { MinLv = 700, MaxLv = 9999, Island = "Fountain (Galley2)",  NpcPos = Vector3.new(5258, 38, 4050),     MobPos = Vector3.new(5500, 50, 4100),     Quest = "FountainQuest", Id = 2, Keys = { "galley captain", "galley" } },
}

local Sea1Bosses = {
    { MinLv = 105, Name = "Yeti",          Keys = { "yeti" },          BossPos = Vector3.new(1185, 106, -1445) },
    { MinLv = 130, Name = "Vice Admiral",  Keys = { "vice admiral" },  BossPos = Vector3.new(-4800, 22, 4320) },
    { MinLv = 220, Name = "Warden",        Keys = { "warden" },        BossPos = Vector3.new(5275, 15, 860) },
    { MinLv = 350, Name = "Magma Admiral", Keys = { "magma admiral" }, BossPos = Vector3.new(-5530, 75, 8480) },
    { MinLv = 400, Name = "Fishman Lord",  Keys = { "fishman lord" },  BossPos = Vector3.new(61350, 30, 1245) },
}

local FightingStyles = {
    { Label = "Lay Dark Step (150k)",      Style = "Blackleg",      Pos = Vector3.new(-4980, 32, -2940) },
    { Label = "Lay Electro (150k)",        Style = "Electro",       Pos = Vector3.new(-5370, 8, -2740) },
    { Label = "Lay Fishman Karate (750k)", Style = "FishmanKarate", Pos = Vector3.new(61165, 18, 1565) },
}

local OwnerMode = "NONE"
local LockedStage = nil
local FlySessionId = 0
local ActiveFlyGoal = nil
local IsFlying = false
local LastQuest = 0
local LastRandomCall = 0
local LastHaki = 0
local LastKen = 0
local LastSkill = 0
local LastComboStep = 0
local QuestBusy = false
local RandomBusy = false
local RandomLockId = 0
local PvpTarget = nil
local HighlightsByTarget = {}
local SavedCollide = {}
local SavedLighting = nil
local SavedEffects = {}
local SavedMovement = nil
local SavedFpsCap = nil
local CachedChar = nil
local IsShuttingDown = false

local ScreenGui = Instance.new("ScreenGui", PlayerGui)
ScreenGui.Name = "VA_Hub_Gui"
ScreenGui.ResetOnSpawn = false
ScreenGui.IgnoreGuiInset = true

local function AttachSmoothDrag(handle, targetFrame)
    local dragging = false
    local dragInput = nil
    local startInputPos = Vector2.zero
    local startFramePos = Vector2.zero

    local function ClampToViewport(x, y)
        local cam = Workspace.CurrentCamera
        local vp = cam and cam.ViewportSize or Vector2.new(1280, 720)
        return math.clamp(x, 0, math.max(0, vp.X - targetFrame.AbsoluteSize.X)),
               math.clamp(y, 0, math.max(0, vp.Y - targetFrame.AbsoluteSize.Y))
    end

    TrackConn(handle.InputBegan:Connect(function(input)
        if dragging or IsShuttingDown then return end
        if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
            dragging = true
            dragInput = input
            startInputPos = input.Position
            startFramePos = Vector2.new(targetFrame.AbsolutePosition.X, targetFrame.AbsolutePosition.Y)
        end
    end))

    TrackConn(UserInputService.InputChanged:Connect(function(input)
        if not dragging or not dragInput or IsShuttingDown then return end
        local valid = (input == dragInput)
            or (dragInput.UserInputType == Enum.UserInputType.MouseButton1 and input.UserInputType == Enum.UserInputType.MouseMovement)
        if not valid then return end
        local delta = input.Position - startInputPos
        if delta.Magnitude < 2 then return end
        local nx, ny = ClampToViewport(startFramePos.X + delta.X, startFramePos.Y + delta.Y)
        targetFrame.Position = UDim2.fromOffset(nx, ny)
    end))

    TrackConn(UserInputService.InputEnded:Connect(function(input)
        if dragging and dragInput and input == dragInput then
            dragging = false
            dragInput = nil
        end
    end))
end

local Circle = Instance.new("TextButton", ScreenGui)
Circle.Size = UDim2.fromOffset(56, 56)
Circle.Position = UDim2.fromOffset(12, 460)
Circle.BackgroundColor3 = Color3.fromRGB(16, 20, 32)
Circle.TextColor3 = Color3.fromRGB(0, 235, 255)
Circle.Text = "VA"
Circle.Font = Enum.Font.GothamBlack
Circle.TextSize = 20
Circle.Active = true
Instance.new("UICorner", Circle).CornerRadius = UDim.new(1, 0)

local Menu = Instance.new("Frame", ScreenGui)
Menu.Size = UDim2.fromOffset(356, 460)
Menu.Position = UDim2.fromOffset(82, 56)
Menu.BackgroundColor3 = Color3.fromRGB(15, 17, 25)
Menu.Visible = false
Menu.Active = true
Instance.new("UICorner", Menu).CornerRadius = UDim.new(0, 12)

local Title = Instance.new("TextLabel", Menu)
Title.Size = UDim2.new(1, -16, 0, 34)
Title.Position = UDim2.fromOffset(8, 4)
Title.BackgroundColor3 = Color3.fromRGB(24, 29, 44)
Title.Text = "VA HUB v18.0 (Clean Lifecycle)"
Title.TextColor3 = Color3.fromRGB(0, 235, 255)
Title.Font = Enum.Font.GothamBold
Title.TextSize = 11
Title.Active = true
Instance.new("UICorner", Title).CornerRadius = UDim.new(0, 8)

AttachSmoothDrag(Title, Menu)
AttachSmoothDrag(Circle, Circle)

local TabNames = { "FARM", "PVP", "MOVE", "TELE", "VÕ/HAKI", "ESP" }
local TabBtns, Pages = {}, {}

for i, label in ipairs(TabNames) do
    local b = Instance.new("TextButton", Menu)
    b.Size = UDim2.new(1 / #TabNames, -5, 0, 28)
    b.Position = UDim2.new((i - 1) / #TabNames, 3, 0, 42)
    b.Text = label
    b.TextColor3 = Color3.fromRGB(255, 255, 255)
    b.Font = Enum.Font.GothamBold
    b.TextSize = 8
    Instance.new("UICorner", b).CornerRadius = UDim.new(0, 6)
    TabBtns[i] = b

    local p = Instance.new("ScrollingFrame", Menu)
    p.Size = UDim2.new(1, -20, 1, -84)
    p.Position = UDim2.fromOffset(10, 76)
    p.BackgroundTransparency = 1
    p.ScrollBarThickness = 5
    p.AutomaticCanvasSize = Enum.AutomaticSize.Y
    p.CanvasSize = UDim2.fromOffset(0, 0)
    p.Visible = (i == 1)
    Pages[i] = p
end

local PageFarm, PagePVP, PageMove, PageTele, PageStyle, PageESP = Pages[1], Pages[2], Pages[3], Pages[4], Pages[5], Pages[6]
local function SelectTab(idx)
    for i, p in ipairs(Pages) do
        p.Visible = (i == idx)
        TabBtns[i].BackgroundColor3 = (i == idx) and Color3.fromRGB(0, 145, 195) or Color3.fromRGB(35, 40, 58)
    end
end
SelectTab(1)
for i, b in ipairs(TabBtns) do TrackConn(b.MouseButton1Click:Connect(function() SelectTab(i) end)) end
TrackConn(Circle.MouseButton1Click:Connect(function() Menu.Visible = not Menu.Visible end))

local function GetCommF()
    local rem = ReplicatedStorage:FindFirstChild("Remotes")
    return rem and rem:FindFirstChild("CommF_")
end

local function CaptureMovementOnce(char, hum)
    if not char or not hum then return end
    if SavedMovement and SavedMovement.Char == char then return end
    SavedMovement = {
        Char = char,
        WalkSpeed = hum.WalkSpeed,
        JumpPower = hum.JumpPower,
        JumpHeight = hum.JumpHeight,
        UseJumpPower = hum.UseJumpPower,
    }
end

local function CaptureAndDisableCollide(char)
    if char ~= CachedChar then
        CachedChar = char
        SavedCollide = {}
    end
    if not char then return end
    for _, p in ipairs(char:GetDescendants()) do
        if p:IsA("BasePart") then
            if SavedCollide[p] == nil then SavedCollide[p] = p.CanCollide end
            p.CanCollide = false
        end
    end
end

local function ShouldKeepCollideDisabled()
    if IsShuttingDown then return false end
    return State.Noclip or IsFlying or OwnerMode ~= "NONE"
end

local function RestoreCollide(force)
    if not force and ShouldKeepCollideDisabled() then return end
    for part, orig in pairs(SavedCollide) do
        if part and part.Parent then part.CanCollide = orig end
    end
    SavedCollide = {}
end

local function ClearPhysicsHold()
    local root = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
    if not root then return end
    for _, name in ipairs({ "VA_HoldBV", "VA_HoldBG" }) do
        local obj = root:FindFirstChild(name)
        if obj then obj:Destroy() end
    end
end

local function RestoreMovementDefaults(force)
    local c = LocalPlayer.Character
    local h = c and c:FindFirstChildOfClass("Humanoid")
    if h and SavedMovement and SavedMovement.Char == c then
        if force or not State.SpeedHack then h.WalkSpeed = SavedMovement.WalkSpeed end
        if force or not State.HighJump then
            h.UseJumpPower = SavedMovement.UseJumpPower
            if SavedMovement.UseJumpPower then
                h.JumpPower = SavedMovement.JumpPower
            else
                h.JumpHeight = SavedMovement.JumpHeight
            end
        end
    end
    RestoreCollide(force)
end

local function ClearAllHighlights()
    for target, hl in pairs(HighlightsByTarget) do
        if hl and hl.Parent then hl:Destroy() end
        HighlightsByTarget[target] = nil
    end
    for _, rootFolder in ipairs({ Workspace:FindFirstChild("Enemies"), Workspace }) do
        if rootFolder then
            for _, d in ipairs(rootFolder:GetDescendants()) do
                if d:IsA("Highlight") and d.Name == "VA_HL" then
                    pcall(function() d:Destroy() end)
                end
            end
        end
    end
end

local function SyncHighlights(wanted)
    for target, hl in pairs(HighlightsByTarget) do
        if not wanted[target] or not target.Parent then
            if hl and hl.Parent then hl:Destroy() end
            HighlightsByTarget[target] = nil
        end
    end
    for target, color in pairs(wanted) do
        if target.Parent then
            local hl = HighlightsByTarget[target]
            if not hl then
                hl = Instance.new("Highlight", target)
                hl.Name = "VA_HL"
                hl.FillTransparency = 0.7
                HighlightsByTarget[target] = hl
            end
            hl.FillColor = color
        end
    end
end

local function FinishFlyCleanup(myId)
    if FlySessionId ~= myId then return end
    IsFlying = false
    ActiveFlyGoal = nil
    if OwnerMode == "FLY" then OwnerMode = "NONE" end
    if OwnerMode == "NONE" then
        ClearPhysicsHold()
        RestoreMovementDefaults(false)
    end
end

local function StopFly(keepHold)
    FlySessionId += 1; ActiveFlyGoal = nil; IsFlying = false
    if not keepHold and OwnerMode == "NONE" then
        ClearPhysicsHold()
        RestoreMovementDefaults(false)
    end
end

local function SyncOwnerMode()
    if IsShuttingDown then OwnerMode = "NONE"; return end
    if State.AutoPVP then OwnerMode = "PVP"
    elseif State.AutoBoss then OwnerMode = "BOSS"
    elseif State.AutoFarm then OwnerMode = "FARM"
    elseif State.AutoRandom then OwnerMode = "RANDOM"
    elseif State.AutoFruit then OwnerMode = "FRUIT"
    elseif not IsFlying then OwnerMode = "NONE" end
    if OwnerMode == "NONE" and not IsFlying then
        ClearPhysicsHold()
        RestoreMovementDefaults(false)
    end
end

local function RestoreAllState(force)
    SyncOwnerMode()
    RestoreMovementDefaults(force)
    if force then ClearAllHighlights() end
end

local function StartFlyTo(targetPos, label, onDone)
    if IsShuttingDown then return end
    if IsFlying and ActiveFlyGoal and (ActiveFlyGoal - targetPos).Magnitude < 18 then return end
    FlySessionId += 1; local myId = FlySessionId; ActiveFlyGoal = targetPos; IsFlying = true; OwnerMode = "FLY"
    SpawnGuarded(function()
        local completed = false
        local okLoop = pcall(function()
            local tStart = os.clock()
            while IsAliveSession() and not IsShuttingDown and FlySessionId == myId and os.clock() - tStart < 10 do
                local root = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
                if not root then break end
                local bv = root:FindFirstChild("VA_HoldBV") or Instance.new("BodyVelocity")
                bv.Name = "VA_HoldBV"; bv.MaxForce = Vector3.new(1e5, 1e5, 1e5); bv.Velocity = Vector3.zero; bv.Parent = root
                local bg = root:FindFirstChild("VA_HoldBG") or Instance.new("BodyGyro")
                bg.Name = "VA_HoldBG"; bg.MaxTorque = Vector3.new(1e5, 1e5, 1e5); bg.P = 1e4; bg.CFrame = CFrame.new(); bg.Parent = root
                local delta = targetPos - root.Position
                if delta.Magnitude <= 12 then
                    root.AssemblyLinearVelocity = Vector3.zero; root.CFrame = CFrame.new(targetPos); completed = true; break
                end
                root.AssemblyLinearVelocity = Vector3.zero
                root.CFrame = CFrame.new(root.Position + delta.Unit * math.min(38, delta.Magnitude))
                if label then Title.Text = string.format("%s (%dm)", label, math.floor(delta.Magnitude)) end
                if not WaitGuarded(0.05) then break end
            end
        end)
        FinishFlyCleanup(myId)
        RestoreAllState(false)
        if okLoop and completed and IsAliveSession() and not IsShuttingDown and FlySessionId == myId and onDone then
            pcall(onDone)
        end
    end)
end

local function TriggerNearbyInteract(root, maxDist)
    local npcs = Workspace:FindFirstChild("NPCs")
    if not npcs then return end
    for _, obj in ipairs(npcs:GetDescendants()) do
        if obj:IsA("ProximityPrompt") and obj.Enabled then
            local p = obj.Parent
            local pos = p and (p:IsA("BasePart") and p.Position or (p:IsA("Model") and p:GetPivot().Position))
            if pos and (pos - root.Position).Magnitude <= (maxDist or 26) then pcall(function() fireproximityprompt(obj) end) end
        elseif obj:IsA("ClickDetector") then
            local p = obj.Parent
            local pos = p and p:IsA("BasePart") and p.Position
            if pos and (pos - root.Position).Magnitude <= (maxDist or 26) then pcall(function() fireclickdetector(obj) end) end
        end
    end
end

local function InvokeAnyCommF(calls)
    local c = GetCommF()
    if not c then return false, nil end
    for _, args in ipairs(calls) do
        local ok, res = pcall(function() return c:InvokeServer(unpack(args)) end)
        if ok and res ~= nil then return true, res end
    end
    return false, nil
end

local function DoBusoHaki()
    local c = LocalPlayer.Character
    if c and c:FindFirstChild("HasBuso") then return end
    InvokeAnyCommF({ { "Buso" }, { "Buso", true }, { "Aura", "Enable" } })
end

local function DoKenHaki()
    InvokeAnyCommF({ { "KenTalk", "Buy" }, { "KenTalk", "Start" }, { "KenTalk", "Progress" }, { "Ken", "Buy" } })
    local root = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
    if root then TriggerNearbyInteract(root, 24) end
end

local function IsLowGraphicsActive()
    return State.FixLagSmooth or State.AntiCrashLowRam
end

local function SnapshotEffects()
    if IsLowGraphicsActive() then return end
    for _, fx in ipairs(Lighting:GetChildren()) do
        if fx:IsA("PostEffect") and fx.Name ~= "VA_MC_Blur" and SavedEffects[fx] == nil then
            SavedEffects[fx] = fx.Enabled
        end
    end
end

local function SaveLightingOnce()
    if not SavedLighting and not IsLowGraphicsActive() then
        SavedLighting = {
            GlobalShadows = Lighting.GlobalShadows,
            FogEnd = Lighting.FogEnd,
            Brightness = Lighting.Brightness,
            QualityLevel = settings().Rendering.QualityLevel,
        }
    end
    SnapshotEffects()
end

local function SyncGraphicsState()
    local needLow = IsLowGraphicsActive()
    if needLow then
        SaveLightingOnce()
        pcall(function()
            Lighting.GlobalShadows = false; Lighting.FogEnd = 1e9; Lighting.Brightness = 1
            settings().Rendering.QualityLevel = Enum.QualityLevel.Level01
        end)
        for fx in pairs(SavedEffects) do
            if fx and fx.Parent then fx.Enabled = false end
        end
    else
        if SavedLighting then
            pcall(function()
                Lighting.GlobalShadows = SavedLighting.GlobalShadows; Lighting.FogEnd = SavedLighting.FogEnd
                Lighting.Brightness = SavedLighting.Brightness; settings().Rendering.QualityLevel = SavedLighting.QualityLevel
            end)
        end
        for fx, wasEnabled in pairs(SavedEffects) do
            if fx and fx.Parent then fx.Enabled = wasEnabled end
        end
        SnapshotEffects()
    end
end

local function ApplyMinecraftBlur(enable)
    local blur = Lighting:FindFirstChild("VA_MC_Blur")
    if enable then
        if not blur then blur = Instance.new("BlurEffect"); blur.Name = "VA_MC_Blur"; blur.Parent = Lighting end
        blur.Size = 8
    elseif blur then
        blur:Destroy()
    end
end

local function ApplyAntiCrashLowRam(enable)
    if enable then
        State.ESP_Mob, State.ESP_Player, State.ESP_Fruit = false, false, false
        ClearAllHighlights()
        if SavedFpsCap == nil and typeof(getfpscap) == "function" then
            pcall(function() SavedFpsCap = getfpscap() end)
        end
        pcall(function() if typeof(setfpscap) == "function" then setfpscap(30) end; collectgarbage("collect") end)
    else
        if SavedFpsCap ~= nil and typeof(setfpscap) == "function" then
            local cap = SavedFpsCap
            SavedFpsCap = nil
            pcall(function() setfpscap(cap) end)
        end
    end
    SyncGraphicsState()
end

local function WithRandomLock(forceAutoOffOnCooldown, fn)
    if RandomBusy or IsShuttingDown then return end
    RandomBusy = true
    RandomLockId += 1
    local myLock = RandomLockId
    SpawnGuarded(function()
        local ok, res = pcall(fn)
        if RandomLockId == myLock then
            RandomBusy = false
            if ok and forceAutoOffOnCooldown and type(res) == "string" then
                local low = string.lower(res)
                if string.find(low, "wait") or string.find(low, "cooldown") or string.find(low, "time") then
                    State.AutoRandom = false
                    RestoreAllState(false)
                    Title.Text = "RANDOM | Dang hoi"
                end
            end
        end
    end)
end

local function RunRandomCycle(forceAutoOffOnCooldown)
    WithRandomLock(forceAutoOffOnCooldown, function()
        local root = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
        if not root or not IsAliveSession() or IsShuttingDown then return nil end
        TriggerNearbyInteract(root, 26)
        local okR, res = InvokeAnyCommF({ { "Cousin", "Buy" }, { "Cousin", "Roll" } })
        if okR then
            local txt = tostring(res)
            Title.Text = "RANDOM | " .. txt:sub(1, 20)
            return txt
        end
        Title.Text = "RANDOM | Khong xac nhan"
        return nil
    end)
end

local function CleanupScript()
    if IsShuttingDown then return end
    IsShuttingDown = true
    for k in pairs(State) do
        if type(State[k]) == "boolean" then State[k] = false end
    end
    RandomBusy = false; RandomLockId += 1; QuestBusy = false
    StopFly(false)
    ClearPhysicsHold()
    RestoreMovementDefaults(true)
    ClearAllHighlights()
    ApplyMinecraftBlur(false)
    ApplyAntiCrashLowRam(false)
    for i = #Connections, 1, -1 do
        local conn = Connections[i]
        pcall(function() conn:Disconnect() end)
        Connections[i] = nil
    end
    if ScreenGui and ScreenGui.Parent then ScreenGui:Destroy() end
    if Env.VA_Hub_Session == ScriptSession then Env.VA_Hub_Session += 1 end
end

local function MakeToggle(parent, y, text, key, onChange)
    local b = Instance.new("TextButton", parent)
    b.Size = UDim2.new(1, -8, 0, 34); b.Position = UDim2.fromOffset(0, y)
    b.TextColor3 = Color3.fromRGB(255, 255, 255); b.Font = Enum.Font.GothamBold; b.TextSize = 11
    Instance.new("UICorner", b).CornerRadius = UDim.new(0, 8)
    local function Refresh()
        local on = State[key]
        b.Text = string.format("%s: %s", text, on and "ON" or "OFF")
        b.BackgroundColor3 = on and Color3.fromRGB(30, 185, 95) or Color3.fromRGB(190, 45, 55)
    end
    Refresh()
    TrackConn(b.MouseButton1Click:Connect(function()
        State[key] = not State[key]; Refresh()
        if key == "LockIsland" and not State.LockIsland then LockedStage = nil end
        if key == "AutoRandom" and State[key] then
            State.AutoFarm, State.AutoBoss, State.AutoPVP = false, false, false
            StopFly(true)
            StartFlyTo(FallbackRandomPos + Vector3.new(0, 4, 0), "Bay NPC Random", function()
                RunRandomCycle(true)
            end)
        elseif key == "AutoFarm" and not State[key] then StopFly(false)
        elseif key == "AutoPVP" and not State[key] then PvpTarget = nil; StopFly(false)
        elseif (key == "ESP_Mob" or key == "ESP_Player" or key == "ESP_Fruit") and not State[key] then
            if not (State.ESP_Mob or State.ESP_Player or State.ESP_Fruit) then ClearAllHighlights() end
        end
        RestoreAllState(false)
        if onChange then onChange(State[key]) end
    end))
end

local function MakeActionBtn(parent, y, text, bgColor, fn)
    local b = Instance.new("TextButton", parent)
    b.Size = UDim2.new(1, -8, 0, 34); b.Position = UDim2.fromOffset(0, y)
    b.BackgroundColor3 = bgColor; b.TextColor3 = Color3.fromRGB(255, 255, 255); b.Font = Enum.Font.GothamBold; b.TextSize = 11; b.Text = text
    Instance.new("UICorner", b).CornerRadius = UDim.new(0, 8)
    TrackConn(b.MouseButton1Click:Connect(function() fn(b) end))
    return b
end

-- Tab 1: FARM
MakeToggle(PageFarm, 0,   "Auto Farm (Bay + Gom + Danh)", "AutoFarm")
MakeToggle(PageFarm, 40,  "Khoa dao thu cong (OFF = theo LV)", "LockIsland")
MakeToggle(PageFarm, 80,  "Tu nhan NV (Bay NPC + Kiem tra)", "AutoQuest")
MakeToggle(PageFarm, 120, "Gom het quai quanh bai", "PullAllMobs")
MakeToggle(PageFarm, 160, "Auto Boss (Khong co -> Farm)", "AutoBoss")
MakeToggle(PageFarm, 200, "Chi dung Can chien (Khoa kiem)", "MeleeOnly")
MakeToggle(PageFarm, 240, "Tu dung Skill Z/X/C", "UseSkills")
MakeToggle(PageFarm, 280, "Tu bat Buso Haki", "AutoHaki")

local HeightLabel = Instance.new("TextLabel", PageFarm)
HeightLabel.Size = UDim2.new(1, -144, 0, 34); HeightLabel.Position = UDim2.fromOffset(0, 322)
HeightLabel.BackgroundColor3 = Color3.fromRGB(25, 30, 45); HeightLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
HeightLabel.Font = Enum.Font.GothamBold; HeightLabel.TextSize = 11; HeightLabel.Text = "Farm Do cao: " .. tostring(FarmHeight)
Instance.new("UICorner", HeightLabel).CornerRadius = UDim.new(0, 7)

local BtnDown = Instance.new("TextButton", PageFarm)
BtnDown.Size = UDim2.fromOffset(62, 34); BtnDown.Position = UDim2.new(1, -136, 0, 322)
BtnDown.BackgroundColor3 = Color3.fromRGB(65, 75, 110); BtnDown.TextColor3 = Color3.fromRGB(255, 255, 255)
BtnDown.Font = Enum.Font.GothamBold; BtnDown.TextSize = 14; BtnDown.Text = "-1"
Instance.new("UICorner", BtnDown).CornerRadius = UDim.new(0, 7)

local BtnUp = Instance.new("TextButton", PageFarm)
BtnUp.Size = UDim2.fromOffset(62, 34); BtnUp.Position = UDim2.new(1, -70, 0, 322)
BtnUp.BackgroundColor3 = Color3.fromRGB(65, 75, 110); BtnUp.TextColor3 = Color3.fromRGB(255, 255, 255)
BtnUp.Font = Enum.Font.GothamBold; BtnUp.TextSize = 14; BtnUp.Text = "+1"
Instance.new("UICorner", BtnUp).CornerRadius = UDim.new(0, 7)

TrackConn(BtnDown.MouseButton1Click:Connect(function() FarmHeight = math.clamp(FarmHeight - 0.5, 2.0, 12.0); HeightLabel.Text = "Farm Do cao: " .. tostring(FarmHeight) end))
TrackConn(BtnUp.MouseButton1Click:Connect(function() FarmHeight = math.clamp(FarmHeight + 0.5, 2.0, 12.0); HeightLabel.Text = "Farm Do cao: " .. tostring(FarmHeight) end))

-- Tab 2: PVP
MakeToggle(PagePVP, 0,   "Auto PVP", "AutoPVP")
MakeToggle(PagePVP, 40,  "Combo Vo (Melee Z/X/C)", "PVP_MeleeCombo")
MakeToggle(PagePVP, 80,  "Combo Trai ac quy (Z/X/C/V)", "PVP_FruitCombo")
MakeToggle(PagePVP, 120, "Tu bat Ken khi PVP", "PVP_AutoKen")

-- Tab 3: MOVE
MakeToggle(PageMove, 0,   "Di xuyen tuong (Noclip)", "Noclip")
MakeToggle(PageMove, 40,  "Nhay cao (High Jump)", "HighJump")
MakeToggle(PageMove, 80,  "Speed (120)", "SpeedHack")

local JumpLabel = Instance.new("TextLabel", PageMove)
JumpLabel.Size = UDim2.new(1, -144, 0, 34); JumpLabel.Position = UDim2.fromOffset(0, 122)
JumpLabel.BackgroundColor3 = Color3.fromRGB(25, 30, 45); JumpLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
JumpLabel.Font = Enum.Font.GothamBold; JumpLabel.TextSize = 11; JumpLabel.Text = "Luc nhay: " .. tostring(JumpPowerVal)
Instance.new("UICorner", JumpLabel).CornerRadius = UDim.new(0, 7)

local JumpDown = Instance.new("TextButton", PageMove)
JumpDown.Size = UDim2.fromOffset(62, 34); JumpDown.Position = UDim2.new(1, -136, 0, 122)
JumpDown.BackgroundColor3 = Color3.fromRGB(65, 75, 110); JumpDown.TextColor3 = Color3.fromRGB(255, 255, 255)
JumpDown.Font = Enum.Font.GothamBold; JumpDown.TextSize = 12; JumpDown.Text = "-10"
Instance.new("UICorner", JumpDown).CornerRadius = UDim.new(0, 7)

local JumpUp = Instance.new("TextButton", PageMove)
JumpUp.Size = UDim2.fromOffset(62, 34); JumpUp.Position = UDim2.new(1, -70, 0, 122)
JumpUp.BackgroundColor3 = Color3.fromRGB(65, 75, 110); JumpUp.TextColor3 = Color3.fromRGB(255, 255, 255)
JumpUp.Font = Enum.Font.GothamBold; JumpUp.TextSize = 12; JumpUp.Text = "+10"
Instance.new("UICorner", JumpUp).CornerRadius = UDim.new(0, 7)

TrackConn(JumpDown.MouseButton1Click:Connect(function() JumpPowerVal = math.clamp(JumpPowerVal - 10, 50, 260); JumpLabel.Text = "Luc nhay: " .. tostring(JumpPowerVal) end))
TrackConn(JumpUp.MouseButton1Click:Connect(function() JumpPowerVal = math.clamp(JumpPowerVal + 10, 50, 260); JumpLabel.Text = "Luc nhay: " .. tostring(JumpPowerVal) end))

MakeActionBtn(PageMove, 164, "Bay nhanh toi tam nhin (Fly TP)", Color3.fromRGB(0, 130, 185), function()
    local root = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
    local cam = Workspace.CurrentCamera
    if root and cam then
        local ray = Workspace:Raycast(cam.CFrame.Position, cam.CFrame.LookVector * 180)
        StartFlyTo(ray and (ray.Position + Vector3.new(0, 4, 0)) or (root.Position + cam.CFrame.LookVector * 45), "Bay TP")
    end
end)

-- Tab 4: TELE DAO
MakeActionBtn(PageTele, 0, "Dung bay / Huy Tele", Color3.fromRGB(165, 55, 65), function()
    StopFly(false); RestoreAllState(false); Title.Text = "VA HUB v18.0 | Da dung bay"
end)
for i, s in ipairs(Sea1Data) do
    local b = Instance.new("TextButton", PageTele)
    b.Size = UDim2.new(1, -8, 0, 32); b.Position = UDim2.fromOffset(0, 40 + (i - 1) * 36)
    b.BackgroundColor3 = Color3.fromRGB(35, 42, 66); b.TextColor3 = Color3.fromRGB(220, 245, 255)
    b.Font = Enum.Font.GothamSemibold; b.TextSize = 11; b.Text = string.format("Bay & Khoa: %s (Lv %d+)", s.Island, s.MinLv)
    Instance.new("UICorner", b).CornerRadius = UDim.new(0, 6)
    TrackConn(b.MouseButton1Click:Connect(function()
        LockedStage = s; State.LockIsland = true
        State.AutoFarm, State.AutoBoss, State.AutoPVP, State.AutoRandom = false, false, false, false
        StopFly(false); RestoreAllState(false)
        StartFlyTo(s.MobPos + Vector3.new(0, 4, 0), "Bay " .. s.Island)
    end))
end

-- Tab 5: VO & HAKI
MakeToggle(PageStyle, 0,   "Tu bat Haki Quan Sat (Ken)", "AutoKen")
MakeActionBtn(PageStyle, 40, "Bat / Mua Haki Vu Trang (Buso)", Color3.fromRGB(45, 115, 195), DoBusoHaki)
MakeActionBtn(PageStyle, 80, "Bat / Mua Haki Quan Sat (Ken)", Color3.fromRGB(45, 115, 195), DoKenHaki)
for idx, st in ipairs(FightingStyles) do
    MakeActionBtn(PageStyle, 116 + idx * 40, st.Label, Color3.fromRGB(60, 68, 96), function()
        State.AutoFarm, State.AutoBoss, State.AutoPVP, State.AutoRandom = false, false, false, false
        StopFly(false); RestoreAllState(false)
        StartFlyTo(st.Pos + Vector3.new(0, 4, 0), st.Label, function()
            local root = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
            if root then TriggerNearbyInteract(root, 26) end
            InvokeAnyCommF({ { "Buy" .. st.Style }, { st.Style, "Buy" }, { "BuyFightingStyle", st.Style } })
        end)
    end)
end

-- Tab 6: ESP, FIX LAG & FIX VANG
MakeToggle(PageESP, 0,   "Auto Random (Do NPC + Quay)", "AutoRandom")
MakeActionBtn(PageESP, 38, "Quay Random Ngay (Bay NPC)", Color3.fromRGB(0, 145, 195), function()
    State.AutoFarm, State.AutoBoss, State.AutoPVP = false, false, false
    StopFly(true); RestoreAllState(false)
    StartFlyTo(FallbackRandomPos + Vector3.new(0, 4, 0), "Bay NPC Random", function()
        RunRandomCycle(false)
    end)
end)
MakeToggle(PageESP, 76,  "Fix Vang May Yeu (Don RAM + Cap 30 FPS)", "AntiCrashLowRam", function(on) ApplyAntiCrashLowRam(on) end)
MakeToggle(PageESP, 114, "Fix Lag Muot (Giam do hoa + Khoi phuc)", "FixLagSmooth", function() SyncGraphicsState() end)
MakeToggle(PageESP, 152, "Do hoa mo Minecraft", "MinecraftBlur", function(on) ApplyMinecraftBlur(on) end)
MakeToggle(PageESP, 190, "Di xuyen tuong (Noclip)", "Noclip")
MakeToggle(PageESP, 228, "ESP Quai", "ESP_Mob")
MakeToggle(PageESP, 266, "ESP Nguoi choi", "ESP_Player")
MakeToggle(PageESP, 304, "ESP Trai ac quy", "ESP_Fruit")
MakeToggle(PageESP, 342, "Tu dong nhat trai", "AutoFruit")
MakeToggle(PageESP, 380, "Speed (120)", "SpeedHack")
MakeActionBtn(PageESP, 420, "Tat & Don Script (Cleanup)", Color3.fromRGB(130, 35, 45), function()
    CleanupScript()
end)

TrackConn(LocalPlayer.CharacterAdded:Connect(function(char)
    if not IsAliveSession() or IsShuttingDown then return end
    FlySessionId += 1; ActiveFlyGoal = nil; IsFlying = false
    ClearAllHighlights()
    ClearPhysicsHold()
    CachedChar = nil
    SavedCollide = {}
    SavedMovement = nil
    QuestBusy = false
    RandomBusy = false
    RandomLockId += 1
    SyncOwnerMode()
    local hum = char:WaitForChild("Humanoid", 5)
    if hum then CaptureMovementOnce(char, hum) end
end))

local function GetLevel()
    local d = LocalPlayer:FindFirstChild("Data")
    local lv = d and d:FindFirstChild("Level")
    return lv and lv.Value or 1
end

local function GetStageByLevel(lv)
    for _, s in ipairs(Sea1Data) do
        if lv >= s.MinLv and lv <= s.MaxLv then return s end
    end
    return Sea1Data[#Sea1Data]
end

local function GetCurrentStage(lv)
    local byLv = GetStageByLevel(lv)
    if State.LockIsland and LockedStage then
        if math.abs(lv - LockedStage.MinLv) > 220 then
            LockedStage = nil; State.LockIsland = false
            return byLv
        end
        return LockedStage
    end
    return byLv
end

local function MatchMob(name, keys)
    local low = string.lower(name or "")
    for _, k in ipairs(keys) do
        if string.find(low, k, 1, true) then return true end
    end
    return false
end

local function FindEligibleBoss(lv, root)
    local enemies = Workspace:FindFirstChild("Enemies")
    if not enemies then return nil, nil end
    for _, b in ipairs(Sea1Bosses) do
        if lv >= b.MinLv then
            for _, m in ipairs(enemies:GetChildren()) do
                local h = m:FindFirstChildOfClass("Humanoid")
                local mr = m:FindFirstChild("HumanoidRootPart")
                if h and h.Health > 0 and mr and MatchMob(m.Name, b.Keys) then
                    if not State.LockIsland or (mr.Position - root.Position).Magnitude <= 350 then
                        return b, mr
                    end
                end
            end
        end
    end
    return nil, nil
end

local function GetQuestStatus()
    local main = PlayerGui:FindFirstChild("Main")
    local q = main and main:FindFirstChild("Quest")
    if not q or not q.Visible then return "NONE" end
    for _, d in ipairs(q:GetDescendants()) do
        if d:IsA("TextLabel") then
            local cur, tot = string.match(d.Text, "(%d+)%s*/%s*(%d+)")
            if cur and tot and tonumber(tot) > 0 then
                return tonumber(cur) >= tonumber(tot) and "DONE" or "ACTIVE"
            end
        end
    end
    return "NONE"
end

local function TryStartQuestVerified(stage)
    if QuestBusy or IsShuttingDown then return end
    QuestBusy = true
    SpawnGuarded(function()
        local okAll = pcall(function()
            local commF = GetCommF()
            local root = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
            if not commF or not root or not IsAliveSession() or IsShuttingDown then return end
            if (root.Position - stage.NpcPos).Magnitude > 140 then
                StartFlyTo(stage.NpcPos + Vector3.new(0, 4, 0), "Bay NPC NV")
                local t0 = os.clock()
                while IsAliveSession() and not IsShuttingDown and IsFlying and os.clock() - t0 < 8 do
                    if not WaitGuarded(0.1) then return end
                end
            end
            root = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
            if not root or not IsAliveSession() or IsShuttingDown then return end
            TriggerNearbyInteract(root, 28)
            local ok, res = pcall(function() return commF:InvokeServer("StartQuest", stage.Quest, stage.Id) end)
            if not WaitGuarded(0.45) then return end
            local st = GetQuestStatus()
            if ok and res ~= -1 and st == "ACTIVE" then
                LastQuest = os.clock()
            elseif ok and res == -1 then
                LastQuest = os.clock() + 20
            else
                LastQuest = os.clock() + 8
            end
        end)
        if not okAll then LastQuest = os.clock() + 5 end
        QuestBusy = false
    end)
end

local function EquipWeaponSmart(preferType)
    local c = LocalPlayer.Character
    local bp = LocalPlayer:FindFirstChild("Backpack")
    if not c or not bp then return nil end
    local active = c:FindFirstChildOfClass("Tool")
    local function IsMelee(t)
        local low = string.lower(t.Name)
        return t.ToolTip == "Melee" or string.find(low, "cước", 1, true) or string.find(low, "combat", 1, true)
    end
    if preferType == "Fruit" then
        if active and active.ToolTip == "Blox Fruit" then return active end
        for _, t in ipairs(bp:GetChildren()) do
            if t:IsA("Tool") and t.ToolTip == "Blox Fruit" then
                if active then active.Parent = bp end; t.Parent = c; return t
            end
        end
        return active
    end
    if active and IsMelee(active) then return active end
    for _, t in ipairs(bp:GetChildren()) do
        if t:IsA("Tool") and IsMelee(t) then
            if active then active.Parent = bp end; t.Parent = c; return t
        end
    end
    if State.MeleeOnly then
        if active and active.ToolTip == "Sword" then active.Parent = bp end
        return nil
    end
    for _, t in ipairs(bp:GetChildren()) do
        if t:IsA("Tool") and t.ToolTip == "Sword" then
            if active then active.Parent = bp end; t.Parent = c; return t
        end
    end
    return active
end

TrackConn(RunService.Stepped:Connect(function()
    if not IsAliveSession() or IsShuttingDown then return end
    local c = LocalPlayer.Character
    if not c then return end
    local h = c:FindFirstChildOfClass("Humanoid")
    if h then
        CaptureMovementOnce(c, h)
        if State.SpeedHack then h.WalkSpeed = 120 end
        if State.HighJump then
            h.UseJumpPower = true
            h.JumpPower = JumpPowerVal
        end
    end
    if ShouldKeepCollideDisabled() then
        CaptureAndDisableCollide(c)
    else
        RestoreCollide(false)
    end
end))

local function PressKeyAsync(key)
    SpawnGuarded(function()
        pcall(function()
            VirtualInputManager:SendKeyEvent(true, key, false, game)
            if not WaitGuarded(0.025) then return end
            VirtualInputManager:SendKeyEvent(false, key, false, game)
        end)
    end)
end

SpawnGuarded(function()
    while IsAliveSession() and not IsShuttingDown and WaitGuarded(State.AntiCrashLowRam and 0.13 or 0.10) do
        if not IsAliveSession() or IsShuttingDown then break end
        if OwnerMode ~= "FARM" and OwnerMode ~= "BOSS" and OwnerMode ~= "PVP" then continue end
        pcall(function()
            local tool = EquipWeaponSmart("Melee")
            if tool then tool:Activate() end
            if State.UseSkills and os.clock() - LastSkill > 2.8 then
                LastSkill = os.clock()
                for _, k in ipairs({ Enum.KeyCode.Z, Enum.KeyCode.X, Enum.KeyCode.C }) do PressKeyAsync(k) end
            end
        end)
    end
end)

local function FindNearestPlayer(root)
    local best, bestDist = nil, 450
    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= LocalPlayer and plr.Character then
            local h = plr.Character:FindFirstChildOfClass("Humanoid")
            local tr = plr.Character:FindFirstChild("HumanoidRootPart")
            if h and h.Health > 0 and tr then
                local d = (tr.Position - root.Position).Magnitude
                if d < bestDist then bestDist, best = d, plr end
            end
        end
    end
    return best
end

local function HasFruitTool(nameHint)
    local lowHint = string.lower(nameHint or "")
    for _, container in ipairs({ LocalPlayer.Character, LocalPlayer:FindFirstChild("Backpack") }) do
        if container then
            for _, t in ipairs(container:GetChildren()) do
                if t:IsA("Tool") and (t.ToolTip == "Blox Fruit" or (lowHint ~= "" and string.find(string.lower(t.Name), lowHint, 1, true))) then
                    return true
                end
            end
        end
    end
    return false
end

SpawnGuarded(function()
    while IsAliveSession() and not IsShuttingDown and WaitGuarded(State.AntiCrashLowRam and 0.18 or 0.14) do
        if not IsAliveSession() or IsShuttingDown then break end
        local ok, err = pcall(function()
            SyncOwnerMode()
            local commF = GetCommF()
            if State.AutoKen and os.clock() - LastKen > 12 then LastKen = os.clock(); DoKenHaki() end

            local c = LocalPlayer.Character
            local root = c and c:FindFirstChild("HumanoidRootPart")
            if not root or OwnerMode == "FLY" then return end

            if OwnerMode == "RANDOM" then
                local npcPos = FallbackRandomPos + Vector3.new(0, 4, 0)
                if (root.Position - npcPos).Magnitude > 16 then
                    StartFlyTo(npcPos, "Bay NPC Random")
                elseif not RandomBusy and os.clock() - LastRandomCall > 4.0 then
                    LastRandomCall = os.clock()
                    RunRandomCycle(true)
                end
                return
            end

            if OwnerMode == "PVP" then
                local bv = root:FindFirstChild("VA_HoldBV") or Instance.new("BodyVelocity")
                bv.Name = "VA_HoldBV"; bv.MaxForce = Vector3.new(1e5, 1e5, 1e5); bv.Velocity = Vector3.zero; bv.Parent = root
                if State.AutoHaki and commF and not c:FindFirstChild("HasBuso") and os.clock() - LastHaki > 8 then LastHaki = os.clock(); DoBusoHaki() end
                if State.PVP_AutoKen and os.clock() - LastKen > 10 then LastKen = os.clock(); PressKeyAsync(Enum.KeyCode.E) end
                if not PvpTarget or not PvpTarget.Character or (PvpTarget.Character:FindFirstChildOfClass("Humanoid") and PvpTarget.Character.Humanoid.Health <= 0) then
                    PvpTarget = FindNearestPlayer(root)
                end
                if PvpTarget and PvpTarget.Character then
                    local tr = PvpTarget.Character:FindFirstChild("HumanoidRootPart")
                    if tr then
                        Title.Text = "PVP | " .. PvpTarget.Name
                        local goal = tr.Position + Vector3.new(0, 4.5, 0)
                        if (root.Position - goal).Magnitude > 140 then StartFlyTo(goal, "Bay PVP"); return end
                        root.AssemblyLinearVelocity = Vector3.zero; root.CFrame = CFrame.lookAt(goal, tr.Position)
                        if os.clock() - LastComboStep > 1.3 then
                            LastComboStep = os.clock()
                            local useFruit = State.PVP_FruitCombo and (not State.PVP_MeleeCombo or math.random() > 0.5)
                            EquipWeaponSmart(useFruit and "Fruit" or "Melee")
                            for _, k in ipairs(useFruit and { Enum.KeyCode.Z, Enum.KeyCode.X, Enum.KeyCode.C, Enum.KeyCode.V } or { Enum.KeyCode.Z, Enum.KeyCode.X, Enum.KeyCode.C }) do PressKeyAsync(k) end
                        end
                    end
                end
                return
            end

            if OwnerMode == "BOSS" or OwnerMode == "FARM" then
                local bv = root:FindFirstChild("VA_HoldBV") or Instance.new("BodyVelocity")
                bv.Name = "VA_HoldBV"; bv.MaxForce = Vector3.new(1e5, 1e5, 1e5); bv.Velocity = Vector3.zero; bv.Parent = root
                if State.AutoHaki and commF and not c:FindFirstChild("HasBuso") and os.clock() - LastHaki > 8 then LastHaki = os.clock(); DoBusoHaki() end

                local lv = GetLevel()
                if OwnerMode == "BOSS" then
                    local bossInfo, bossRoot = FindEligibleBoss(lv, root)
                    if bossInfo and bossRoot then
                        Title.Text = string.format("LV %d | BOSS: %s", lv, bossInfo.Name)
                        local bAnchor = bossRoot.Position + Vector3.new(0, FarmHeight + 1.5, 0)
                        if (root.Position - bAnchor).Magnitude > 120 then StartFlyTo(bAnchor, "Bay Boss"); return end
                        root.AssemblyLinearVelocity = Vector3.zero; root.CFrame = CFrame.lookAt(bAnchor, bossRoot.Position)
                        return
                    end
                end

                local stage = GetCurrentStage(lv)
                local qStatus = GetQuestStatus()
                if State.AutoQuest and (qStatus == "NONE" or qStatus == "DONE") and not QuestBusy and os.clock() - LastQuest > 7.0 then
                    if qStatus == "DONE" and commF then pcall(function() commF:InvokeServer("AbandonQuest") end) end
                    TryStartQuestVerified(stage)
                    return
                end

                local enemies = Workspace:FindFirstChild("Enemies")
                local alive = {}
                if enemies then
                    for _, m in ipairs(enemies:GetChildren()) do
                        local h = m:FindFirstChildOfClass("Humanoid")
                        local mr = m:FindFirstChild("HumanoidRootPart")
                        if h and h.Health > 0 and mr and (mr.Position - stage.MobPos).Magnitude <= 450 and MatchMob(m.Name, stage.Keys) then
                            table.insert(alive, { r = mr, d = (mr.Position - root.Position).Magnitude })
                        end
                    end
                    table.sort(alive, function(a, b) return a.d < b.d end)
                end

                if #alive > 0 then
                    local first = alive[1]
                    if first.d > 110 then StartFlyTo(first.r.Position + Vector3.new(0, FarmHeight, 0), "Bay quai " .. stage.Island); return end
                    local cluster, sumPos = {}, Vector3.zero
                    for _, item in ipairs(alive) do
                        if (item.r.Position - first.r.Position).Magnitude <= PullRadius then
                            table.insert(cluster, item); sumPos += item.r.Position
                        end
                    end
                    local center = (#cluster > 0) and (sumPos / #cluster) or first.r.Position
                    Title.Text = string.format("%s | Gom %d quai", stage.Island, #cluster)
                    root.AssemblyLinearVelocity = Vector3.zero; root.AssemblyAngularVelocity = Vector3.zero
                    root.CFrame = CFrame.lookAt(center + Vector3.new(0, FarmHeight, 0), center)
                    if State.PullAllMobs then
                        local n = #cluster
                        for i = 1, n do
                            local ang = (i / math.max(1, n)) * math.pi * 2
                            local rad = (n == 1) and 0 or 2.4
                            local r = cluster[i].r
                            pcall(function()
                                if typeof(sethiddenproperty) == "function" then sethiddenproperty(r, "NetworkIsSleeping", false) end
                                r.CanCollide = false; r.AssemblyLinearVelocity = Vector3.zero; r.AssemblyAngularVelocity = Vector3.zero
                                r.CFrame = CFrame.new(center + Vector3.new(math.cos(ang) * rad, 0, math.sin(ang) * rad))
                            end)
                        end
                    end
                else
                    local mobPos = stage.MobPos + Vector3.new(0, FarmHeight, 0)
                    if (root.Position - mobPos).Magnitude > 120 then StartFlyTo(mobPos, "Bay " .. stage.Island)
                    else root.AssemblyLinearVelocity = Vector3.zero; Title.Text = stage.Island .. " | Cho quai spawn" end
                end
            elseif OwnerMode == "FRUIT" then
                for _, item in ipairs(Workspace:GetChildren()) do
                    if item:IsA("Tool") and item:FindFirstChild("Handle") then
                        local d = (item.Handle.Position - root.Position).Magnitude
                        if d > 10 then
                            StartFlyTo(item.Handle.Position + Vector3.new(0, 2, 0), "Bay nhat trai")
                        else
                            root.CFrame = item.Handle.CFrame
                            if not WaitGuarded(0.3) then return end
                            if HasFruitTool(item.Name) then
                                Title.Text = "FRUIT | Da nhat " .. item.Name:sub(1, 16)
                            end
                        end
                        break
                    end
                end
            end
        end)
        if not ok then Title.Text = "ERR | " .. tostring(err):sub(1, 24) end
    end
end)

SpawnGuarded(function()
    while IsAliveSession() and not IsShuttingDown and WaitGuarded(State.AntiCrashLowRam and 6 or 3) do
        if not IsAliveSession() or IsShuttingDown then break end
        if State.AntiCrashLowRam then pcall(function() collectgarbage("collect") end) end
        local wanted = {}
        if State.ESP_Player then
            for _, plr in ipairs(Players:GetPlayers()) do
                if plr ~= LocalPlayer and plr.Character then wanted[plr.Character] = Color3.fromRGB(255, 65, 65) end
            end
        end
        if State.ESP_Mob then
            local enemies = Workspace:FindFirstChild("Enemies")
            if enemies then
                for _, m in ipairs(enemies:GetChildren()) do
                    if m:FindFirstChildOfClass("Humanoid") then wanted[m] = Color3.fromRGB(255, 175, 0) end
                end
            end
        end
        if State.ESP_Fruit then
            for _, item in ipairs(Workspace:GetChildren()) do
                if item:IsA("Tool") and string.find(string.lower(item.Name), "fruit") then wanted[item] = Color3.fromRGB(80, 255, 150) end
            end
        end
        SyncHighlights(wanted)
    end
end)
