local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local LocalPlayer = Players.LocalPlayer
local Camera = Workspace.CurrentCamera

-- ══════════════════════════════════════════════════
--  PEGASUS HUB | by Rexx | Star Exploit v2
-- ══════════════════════════════════════════════════

local Library = loadstring(game:HttpGet("https://raw.githubusercontent.com/rexxmbutt-lang/Library-script/main/library.lua"))()

local ENEMY_NAMES = {
    ["Buku Boku"]  = true, ["Buku Buku"]  = true, ["Buku Poku"]  = true,
    ["Buku Toku"]  = true, ["Buku1"]      = true, ["BukuBuku"]   = true,
    ["GhostPirate"]        = true, ["GhostPirateCaptain"] = true,
    ["GhostPirateGunner"]  = true, ["GhostBombardier"]    = true,
    ["GhostGalleon"]       = true,
    ["CorruptCrewman"]  = true, ["CorruptOfficer"] = true,
    ["GolemBoss"]   = true, ["MagmaGolem"] = true,
    ["YetiBoss"]    = true, ["KrakenCutscene"] = true,
    ["MeleeAlien"]  = true, ["RaygunAlien"] = true, ["SmallAlien"] = true,
    ["Shark"]   = true, ["Crab"]    = true, ["Boar"] = true,
    ["Seagull"] = true,
}

local FRIENDLY_NAMES = {
    ["Fisherman"] = true, ["Merchant"] = true, ["MerchantBoat"] = true,
    ["Greenbeard"] = true, ["Captain"] = true, ["Survivor"] = true,
    ["Penguin"] = true, ["MukuMuku"] = true, ["Muku"] = true,
    ["Cheer"] = true, ["Chill"] = true, ["Dance"] = true,
    ["Dance1"] = true, ["Dance2"] = true, ["Dance3"] = true,
    ["Laugh"] = true, ["Point"] = true, ["Wave"] = true,
    ["WalkAnim"] = true, ["GameEnding"] = true, ["PiratesShowUp"] = true,
    ["YouPart"] = true, ["StarterCharacter"] = true, ["Characters"] = true,
    ["Player2"] = true, ["Player3"] = true, ["Player4"] = true, ["Player5"] = true,
}

local CHEST_NAMES = {
    "Chest", "SmallChest_Survivor", "LargeChest_Survivor",
    "TreasureChest_01", "TreasureChest_02",
    "Fishermans Chest", "Warrior Chest", "Pirate Chest",
    "MagmaChest", "FrostChest", "AlienChest", "GhostChest",
    "LargeLogChest", "SmallLogChest", "QuestChest",
    "ModernChest_Large", "ModernSmallChest", "TreasureIslandChest",
    "Box",
}
local CHEST_SET = {}
for _, n in ipairs(CHEST_NAMES) do CHEST_SET[n] = true end

-- ══════════════════════════════════════════════════
--  NETWORK
-- ══════════════════════════════════════════════════

local Net, NetReady = nil, false

local function GetNet()
    if Net and NetReady then return Net end
    for _, desc in pairs(ReplicatedStorage:GetDescendants()) do
        if desc:IsA("ModuleScript") and desc.Name == "Network" then
            local s, m = pcall(require, desc)
            if s then Net = m; NetReady = true; return Net end
        end
    end
    return nil
end

local function SafeFireServer(name, ...)
    local n = GetNet()
    if n and n.FireServer then n:FireServer(name, ...) end
end

local function SafeInvokeServer(name, ...)
    local n = GetNet()
    if n and n.InvokeServer then return n:InvokeServer(name, ...) end
    return nil
end

-- ══════════════════════════════════════════════════
--  HELPERS
-- ══════════════════════════════════════════════════

local function GetCharacter() return LocalPlayer.Character or LocalPlayer.CharacterAdded:Wait() end
local function GetHumanoid()
    local c = GetCharacter()
    return c and c:FindFirstChildOfClass("Humanoid")
end
local function GetHRP()
    local c = GetCharacter()
    return c and (c:FindFirstChild("HumanoidRootPart") or c.PrimaryPart)
end

local function Notify(title, content, duration)
    Library:Notify(title, content, duration or 4)
end

local function IsEnemy(model)
    if not model or not model.Parent then return false end
    local name = model.Name
    if ENEMY_NAMES[name] then return true end
    for _, part in pairs(model:GetDescendants()) do
        if part:IsA("BasePart") then
            local cg = part.CollisionGroup
            if cg == "Creature" or cg == "Ghost" then return true end
        end
    end
    local parent = model.Parent
    if parent and (parent.Name == "CreatureContainer" or parent.Name == "Creatures") then
        if name == "Seagull_CLIENT" then return false end
        return true
    end
    return false
end

local function IsPlayerCharacter(model)
    for _, plr in pairs(Players:GetPlayers()) do
        if plr.Character == model then return true end
    end
    return false
end

local function GetModelRoot(model)
    return model:FindFirstChild("HumanoidRootPart")
        or model.PrimaryPart
        or model:FindFirstChildWhichIsA("BasePart")
end

local function FindMyRaft()
    local bonfire = Workspace:FindFirstChild("Bonfire", true)
    if bonfire then return bonfire end
    local crafted = Workspace:FindFirstChild("Crafted")
    if crafted then
        local first = crafted:FindFirstChildWhichIsA("Model")
        if first then return first end
    end
    local platforms = Workspace:FindFirstChild("Platforms")
    if platforms then
        local first = platforms:FindFirstChildWhichIsA("BasePart")
        if first then return first.Parent end
    end
    return nil
end

local function GetRaftPosition()
    local raft = FindMyRaft()
    if not raft then return nil end
    if raft:IsA("Model") then
        local root = raft.PrimaryPart or raft:FindFirstChildWhichIsA("BasePart")
        if root then return root.CFrame + Vector3.new(0, 5, 0) end
    elseif raft:IsA("BasePart") then
        return raft.CFrame + Vector3.new(0, 5, 0)
    end
    return nil
end

-- ══════════════════════════════════════════════════
--  STATE
-- ══════════════════════════════════════════════════

local State = {
    SpeedEnabled = false, SpeedValue = 16,
    FlyEnabled = false, FlySpeed = 80,
    NoclipEnabled = false, InfJumpEnabled = false,
    GodModeEnabled = false, InfAmmoEnabled = false,

    AutoFarmEnabled = false, AutoFarmRunning = false,
    AutoChestEnabled = false, AutoChestRunning = false,
    AutoEatEnabled = false, AutoEatRunning = false,
    AntiAFKEnabled = false,

    PlayerESPEnabled = false, ItemESPEnabled = false,
    FullbrightEnabled = false,

    SelectedClass = "Sailor", SelectedCrate = "Fishermans Chest",
    MassOpenCount = 10,
}

-- ══════════════════════════════════════════════════
--  MOVEMENT
-- ══════════════════════════════════════════════════

local FlyBody, FlyGyro

local function SetSpeed(speed)
    local hum = GetHumanoid()
    if hum then hum.WalkSpeed = speed end
end

local function StartFly()
    local hrp = GetHRP()
    if not hrp then return end
    FlyBody = Instance.new("BodyVelocity")
    FlyBody.MaxForce = Vector3.new(math.huge, math.huge, math.huge)
    FlyBody.Velocity = Vector3.zero
    FlyBody.Parent = hrp
    FlyGyro = Instance.new("BodyGyro")
    FlyGyro.MaxTorque = Vector3.new(math.huge, math.huge, math.huge)
    FlyGyro.P = 9e4
    FlyGyro.Parent = hrp
    local hum = GetHumanoid()
    if hum then hum.PlatformStand = true end
end

local function StopFly()
    if FlyBody then FlyBody:Destroy(); FlyBody = nil end
    if FlyGyro then FlyGyro:Destroy(); FlyGyro = nil end
    local hum = GetHumanoid()
    if hum then hum.PlatformStand = false end
end

local function UpdateFly()
    if not State.FlyEnabled then return end
    local hrp = GetHRP()
    if not hrp or not FlyBody or not FlyGyro then return end
    local dir = Vector3.zero
    if UserInputService:IsKeyDown(Enum.KeyCode.W) then dir = dir + Camera.CFrame.LookVector end
    if UserInputService:IsKeyDown(Enum.KeyCode.S) then dir = dir - Camera.CFrame.LookVector end
    if UserInputService:IsKeyDown(Enum.KeyCode.A) then dir = dir - Camera.CFrame.RightVector end
    if UserInputService:IsKeyDown(Enum.KeyCode.D) then dir = dir + Camera.CFrame.RightVector end
    if UserInputService:IsKeyDown(Enum.KeyCode.Space) then dir = dir + Vector3.yAxis end
    if UserInputService:IsKeyDown(Enum.KeyCode.LeftControl) then dir = dir - Vector3.yAxis end
    if dir.Magnitude > 0 then dir = dir.Unit end
    FlyBody.Velocity = dir * State.FlySpeed
    FlyGyro.CFrame = Camera.CFrame
end

local function UpdateNoclip()
    if not State.NoclipEnabled then return end
    local c = GetCharacter()
    if not c then return end
    for _, p in pairs(c:GetDescendants()) do
        if p:IsA("BasePart") then p.CanCollide = false end
    end
end

UserInputService.JumpRequest:Connect(function()
    if State.InfJumpEnabled then
        local hum = GetHumanoid()
        if hum then hum:ChangeState(Enum.HumanoidStateType.Jumping) end
    end
end)

local function UpdateGodMode()
    if not State.GodModeEnabled then return end
    local c = GetCharacter()
    if not c then return end
    local hum = c:FindFirstChildOfClass("Humanoid")
    if hum then hum.Health = hum.MaxHealth end
    if c:GetAttribute("Dead") then c:SetAttribute("Dead", false) end
end

local antiIdleConn
local function StartAntiAFK()
    local vu = game:GetService("VirtualUser")
    antiIdleConn = LocalPlayer.Idled:Connect(function()
        vu:Button2Down(Vector2.zero, Camera.CFrame)
        task.wait(1)
        vu:Button2Up(Vector2.zero, Camera.CFrame)
    end)
end
local function StopAntiAFK()
    if antiIdleConn then antiIdleConn:Disconnect(); antiIdleConn = nil end
end

local function TeleportTo(cf)
    local hrp = GetHRP()
    if hrp then hrp.CFrame = cf end
end

local function TeleportToPlayer(targetName)
    for _, plr in pairs(Players:GetPlayers()) do
        if plr.Name == targetName or plr.DisplayName == targetName then
            if plr.Character and plr.Character:FindFirstChild("HumanoidRootPart") then
                TeleportTo(plr.Character.HumanoidRootPart.CFrame + Vector3.new(0, 3, 0))
                Notify("Teleport", "Teleported to " .. plr.DisplayName)
                return
            end
        end
    end
    Notify("Teleport", "Player not found")
end

-- ══════════════════════════════════════════════════
--  ESP
-- ══════════════════════════════════════════════════

local espFolder = Instance.new("Folder", game.CoreGui)
espFolder.Name = "PegasusHub_ESP"

local function ClearESP() espFolder:ClearAllChildren() end

local function CreateHighlight(parent, color, label)
    local hl = Instance.new("Highlight")
    hl.FillColor = color
    hl.OutlineColor = Color3.new(1,1,1)
    hl.FillTransparency = 0.65
    hl.OutlineTransparency = 0.3
    hl.Adornee = parent
    hl.Parent = espFolder
    if label then
        local bb = Instance.new("BillboardGui")
        bb.Size = UDim2.new(0, 200, 0, 50)
        bb.StudsOffset = Vector3.new(0, 3, 0)
        bb.AlwaysOnTop = true
        bb.Adornee = parent:IsA("Model") and (parent.PrimaryPart or parent:FindFirstChildWhichIsA("BasePart")) or parent
        bb.Parent = espFolder
        local tl = Instance.new("TextLabel")
        tl.Size = UDim2.new(1, 0, 1, 0)
        tl.BackgroundTransparency = 1
        tl.TextColor3 = color
        tl.TextStrokeTransparency = 0.4
        tl.Text = label
        tl.Font = Enum.Font.GothamBold
        tl.TextSize = 14
        tl.Parent = bb
    end
    return hl
end

local function UpdateESP()
    ClearESP()
    if not State.PlayerESPEnabled and not State.ItemESPEnabled then return end
    if State.PlayerESPEnabled then
        for _, plr in pairs(Players:GetPlayers()) do
            if plr ~= LocalPlayer and plr.Character then
                CreateHighlight(plr.Character, Color3.fromRGB(255, 50, 50), plr.DisplayName)
            end
        end
    end
    if State.ItemESPEnabled then
        local chestsFolder = Workspace:FindFirstChild("Chests")
        if chestsFolder then
            for _, obj in pairs(chestsFolder:GetChildren()) do
                if obj:IsA("Model") then
                    CreateHighlight(obj, Color3.fromRGB(255, 215, 0), obj.Name)
                end
            end
        end
        for _, obj in pairs(Workspace:GetDescendants()) do
            if obj:IsA("Model") and IsEnemy(obj) then
                local hum = obj:FindFirstChildOfClass("Humanoid")
                if hum and hum.Health > 0 then
                    CreateHighlight(obj, Color3.fromRGB(255, 0, 0), obj.Name)
                end
            end
        end
        for _, obj in pairs(Workspace:GetDescendants()) do
            if obj:IsA("Model") and obj.Name == "Survivor" then
                CreateHighlight(obj, Color3.fromRGB(0, 255, 100), "Survivor")
            end
        end
    end
end

-- ══════════════════════════════════════════════════
--  FULLBRIGHT
-- ══════════════════════════════════════════════════

local origLighting = {}
local function EnableFullbright()
    origLighting.Ambient = Lighting.Ambient
    origLighting.Brightness = Lighting.Brightness
    origLighting.ClockTime = Lighting.ClockTime
    origLighting.FogEnd = Lighting.FogEnd
    origLighting.GlobalShadows = Lighting.GlobalShadows
    Lighting.Ambient = Color3.new(1, 1, 1)
    Lighting.Brightness = 2
    Lighting.ClockTime = 14
    Lighting.FogEnd = 1e6
    Lighting.GlobalShadows = false
    for _, v in pairs(Lighting:GetChildren()) do
        if v:IsA("Atmosphere") then v.Density = 0 end
    end
end
local function DisableFullbright()
    for k, v in pairs(origLighting) do Lighting[k] = v end
end

-- ══════════════════════════════════════════════════
--  AUTO LOOPS
-- ══════════════════════════════════════════════════

local function AutoFarmLoop()
    State.AutoFarmRunning = true
    while State.AutoFarmEnabled do
        local hrp = GetHRP()
        if not hrp then task.wait(1); continue end
        local closest, closestDist = nil, math.huge
        for _, obj in pairs(Workspace:GetDescendants()) do
            if not State.AutoFarmEnabled then break end
            if obj:IsA("Humanoid") and obj.Health > 0 then
                local model = obj.Parent
                if model and not IsPlayerCharacter(model) and IsEnemy(model) then
                    local root = GetModelRoot(model)
                    if root then
                        local d = (root.Position - hrp.Position).Magnitude
                        if d < closestDist then closestDist = d; closest = root end
                    end
                end
            end
        end
        if closest and State.AutoFarmEnabled then
            if closestDist > 8 then
                TeleportTo(closest.CFrame + Vector3.new(0, 2, 0))
                task.wait(0.15)
            end
            local char = GetCharacter()
            if char then
                for _, tool in pairs(char:GetChildren()) do
                    if tool:IsA("Tool") then tool:Activate() end
                end
            end
        end
        task.wait(0.35)
    end
    State.AutoFarmRunning = false
end

local function AutoChestLoop()
    State.AutoChestRunning = true
    while State.AutoChestEnabled do
        local hrp = GetHRP()
        if not hrp then task.wait(1); continue end
        local bestChest, bestDist, bestPrompt = nil, math.huge, nil
        local chestsFolder = Workspace:FindFirstChild("Chests")
        local searchIn = chestsFolder and chestsFolder:GetChildren() or {}
        for _, obj in pairs(Workspace:GetChildren()) do
            if obj:IsA("Model") and CHEST_SET[obj.Name] then
                table.insert(searchIn, obj)
            end
        end
        for _, obj in pairs(searchIn) do
            if not State.AutoChestEnabled then break end
            if obj:IsA("Model") and CHEST_SET[obj.Name] then
                local prompt = nil
                for _, d in pairs(obj:GetDescendants()) do
                    if d:IsA("ProximityPrompt") and d.Enabled then prompt = d; break end
                end
                if prompt then
                    local root = GetModelRoot(obj) or obj:FindFirstChildWhichIsA("BasePart")
                    if root then
                        local d = (root.Position - hrp.Position).Magnitude
                        if d < bestDist then bestDist = d; bestChest = root; bestPrompt = prompt end
                    end
                end
            end
        end
        if bestChest and bestPrompt and State.AutoChestEnabled then
            TeleportTo(bestChest.CFrame + Vector3.new(0, 2, 0))
            task.wait(0.3)
            if State.AutoChestEnabled and bestPrompt and bestPrompt.Parent then
                fireproximityprompt(bestPrompt)
            end
            task.wait(0.6)
        else
            task.wait(1.5)
        end
    end
    State.AutoChestRunning = false
end

local function AutoEatLoop()
    State.AutoEatRunning = true
    local foodKeywords = {
        "chowder","fish","meat","potato","fruit","food",
        "pizza","coconut","banana","apple","steak","egg","berry",
    }
    while State.AutoEatEnabled do
        local hum = GetHumanoid()
        if hum and hum.Health < hum.MaxHealth * 0.7 then
            for _, tool in pairs(LocalPlayer.Backpack:GetChildren()) do
                if not State.AutoEatEnabled then break end
                local tName = tool.Name:lower()
                for _, kw in ipairs(foodKeywords) do
                    if tName:find(kw) then
                        hum:EquipTool(tool)
                        task.wait(0.1)
                        tool:Activate()
                        task.wait(0.3)
                        break
                    end
                end
            end
        end
        task.wait(2)
    end
    State.AutoEatRunning = false
end

-- ══════════════════════════════════════════════════
--  RUN LOOP
-- ══════════════════════════════════════════════════

RunService.Stepped:Connect(function()
    if State.SpeedEnabled then SetSpeed(State.SpeedValue) end
    if State.FlyEnabled then UpdateFly() end
    if State.NoclipEnabled then UpdateNoclip() end
    if State.GodModeEnabled then UpdateGodMode() end
end)

task.spawn(function()
    while true do
        if State.PlayerESPEnabled or State.ItemESPEnabled then UpdateESP() end
        task.wait(3)
    end
end)

-- ══════════════════════════════════════════════════
--  UI — PEGASUS HUB
-- ══════════════════════════════════════════════════

local Window = Library:CreateWindow({
    Title    = "PEGASUS HUB",
    SubTitle = "100 Days At Sea | by Rexx",
    TabWidth = 160,
    Size     = UDim2.fromOffset(580, 460),
})

-- ── Movement ────────────────────────────────────────

local MovementTab = Window:CreateTab("Movement", "zap")

MovementTab:CreateToggle({
    Name     = "Speed Hack",
    Default  = false,
    Flag     = "SpeedEnabled",
    Callback = function(v)
        State.SpeedEnabled = v
        if not v then SetSpeed(16) end
    end,
})

MovementTab:CreateSlider({
    Name     = "Walk Speed",
    Min      = 16, Max = 500, Default = 100,
    Flag     = "SpeedValue",
    Callback = function(v) State.SpeedValue = v end,
})

MovementTab:CreateToggle({
    Name     = "Fly (WASD + Space/Ctrl)",
    Default  = false,
    Flag     = "FlyEnabled",
    Callback = function(v)
        State.FlyEnabled = v
        if v then StartFly() else StopFly() end
    end,
})

MovementTab:CreateSlider({
    Name     = "Fly Speed",
    Min      = 10, Max = 500, Default = 80,
    Flag     = "FlySpeed",
    Callback = function(v) State.FlySpeed = v end,
})

MovementTab:CreateToggle({
    Name     = "Noclip",
    Default  = false,
    Flag     = "NoclipEnabled",
    Callback = function(v) State.NoclipEnabled = v end,
})

MovementTab:CreateToggle({
    Name     = "Infinite Jump",
    Default  = false,
    Flag     = "InfJumpEnabled",
    Callback = function(v) State.InfJumpEnabled = v end,
})

MovementTab:CreateDropdown({
    Name     = "Teleport to Player",
    Options  = (function()
        local t = {}
        for _, p in pairs(Players:GetPlayers()) do
            if p ~= LocalPlayer then table.insert(t, p.Name) end
        end
        return t
    end)(),
    Flag     = "TeleportTarget",
    Callback = function(v) TeleportToPlayer(v) end,
})

MovementTab:CreateButton({
    Name     = "Teleport to My Raft",
    Callback = function()
        local cf = GetRaftPosition()
        if cf then TeleportTo(cf); Notify("Teleport", "Teleported to your raft!")
        else Notify("Teleport", "Raft not found — are you in The Sea?") end
    end,
})

MovementTab:CreateButton({
    Name     = "Teleport to Lobby Spawn",
    Callback = function()
        local sp = Workspace:FindFirstChild("SpawnLocation")
        if sp then TeleportTo(sp.CFrame + Vector3.new(0, 5, 0)) end
        Notify("Teleport", "Teleported to spawn")
    end,
})

-- ── Combat ───────────────────────────────────────────

local CombatTab = Window:CreateTab("Combat", "sword")

CombatTab:CreateToggle({
    Name     = "God Mode",
    Default  = false,
    Flag     = "GodModeEnabled",
    Callback = function(v) State.GodModeEnabled = v end,
})

CombatTab:CreateToggle({
    Name     = "Infinite Ammo",
    Default  = false,
    Flag     = "InfAmmoEnabled",
    Callback = function(v)
        State.InfAmmoEnabled = v
        if v then
            task.spawn(function()
                while State.InfAmmoEnabled do
                    local c = GetCharacter()
                    if c then
                        for _, tool in pairs(c:GetChildren()) do
                            if tool:IsA("Tool") then
                                for _, d in pairs(tool:GetDescendants()) do
                                    if d:IsA("IntValue") and (d.Name == "Ammo" or d.Name == "CurrentAmmo") then
                                        d.Value = 999
                                    end
                                end
                            end
                        end
                    end
                    task.wait(0.5)
                end
            end)
        end
    end,
})

CombatTab:CreateButton({
    Name     = "Kill Aura (5s burst)",
    Callback = function()
        task.spawn(function()
            for _ = 1, 50 do
                local c = GetCharacter()
                if c then
                    for _, t in pairs(c:GetChildren()) do
                        if t:IsA("Tool") then t:Activate() end
                    end
                end
                task.wait(0.1)
            end
        end)
        Notify("Combat", "Kill Aura active for 5s")
    end,
})

-- ── Classes ──────────────────────────────────────────

local ClassTab = Window:CreateTab("Classes", "users")

local AllClasses = {
    "Sailor","Medic","Survivor","Crewmate","Camper","Builderman","Chef",
    "Merchant","Adventurer","Harpooner","Olympian","Swordsman","Battle Buku",
    "Soldier","Cowboy","Zookeeper","Knight","Sharpshooter","Alien Warrior",
    "Millionaire","Treasure Hunter","Pirate","Hero","Battle Bunny",
    "Fire Mage","Raider","Ice Mage","Alien Overlord","Ancient Squid"
}

ClassTab:CreateDropdown({
    Name     = "Select Class",
    Options  = AllClasses,
    Default  = "Sailor",
    Flag     = "SelectedClass",
    Callback = function(v) State.SelectedClass = v end,
})

ClassTab:CreateButton({
    Name     = "Buy Selected Class",
    Callback = function()
        SafeFireServer("BuyClass", State.SelectedClass)
        Notify("Class", "Buy: " .. State.SelectedClass)
    end,
})

ClassTab:CreateButton({
    Name     = "Equip Selected Class",
    Callback = function()
        SafeFireServer("EquipClass", State.SelectedClass)
        Notify("Class", "Equip: " .. State.SelectedClass)
    end,
})

ClassTab:CreateButton({
    Name     = "Skip Class Level",
    Callback = function()
        SafeFireServer("SkipClassLevel", State.SelectedClass)
        Notify("Class", "Level skip: " .. State.SelectedClass)
    end,
})

ClassTab:CreateButton({
    Name     = "Buy ALL Classes",
    Callback = function()
        task.spawn(function()
            for _, cls in ipairs(AllClasses) do
                SafeFireServer("BuyClass", cls); task.wait(0.15)
            end
            Notify("Class", "Bought all " .. #AllClasses .. " classes")
        end)
    end,
})

ClassTab:CreateButton({
    Name     = "Refresh Class Stock",
    Callback = function() SafeFireServer("RefreshClassStock"); Notify("Class", "Stock refreshed") end,
})

ClassTab:CreateButton({
    Name     = "Restock Classes",
    Callback = function() SafeFireServer("RestockClasses"); Notify("Class", "Restocked") end,
})

-- ── Companions ───────────────────────────────────────

local PetTab = Window:CreateTab("Companions", "heart")

local AllCrates = { "Fishermans Chest","Warrior Chest","Pirate Chest","Magma Chest","Ice Chest" }

PetTab:CreateDropdown({
    Name     = "Select Crate",
    Options  = AllCrates,
    Default  = "Fishermans Chest",
    Flag     = "SelectedCrate",
    Callback = function(v) State.SelectedCrate = v end,
})

PetTab:CreateButton({
    Name     = "Open Crate",
    Callback = function()
        local r = SafeInvokeServer("BuyCrate", State.SelectedCrate)
        Notify("Crate", "Result: " .. tostring(r))
    end,
})

PetTab:CreateButton({
    Name     = "Open via _G.BuyCrate",
    Callback = function()
        if _G.BuyCrate then _G.BuyCrate(State.SelectedCrate); Notify("Crate", "Used _G.BuyCrate")
        else Notify("Crate", "_G.BuyCrate not available") end
    end,
})

PetTab:CreateSlider({
    Name     = "Mass Open Count",
    Min      = 1, Max = 100, Default = 10,
    Flag     = "MassOpenCount",
    Callback = function(v) State.MassOpenCount = v end,
})

PetTab:CreateButton({
    Name     = "Mass Open Crates",
    Callback = function()
        task.spawn(function()
            for _ = 1, (State.MassOpenCount or 10) do
                SafeInvokeServer("BuyCrate", State.SelectedCrate); task.wait(0.2)
            end
            Notify("Crate", "Opened " .. (State.MassOpenCount or 10) .. "x")
        end)
    end,
})

PetTab:CreateInput({
    Name        = "Pet ID",
    Placeholder = "Enter pet ID...",
    Flag        = "PetActionID",
    Callback    = function(v) State.PetActionID = v end,
})

PetTab:CreateButton({
    Name     = "Equip Pet",
    Callback = function()
        if _G.PetAction then _G.PetAction("Equip", State.PetActionID)
        else SafeInvokeServer("PetAction", "Equip", State.PetActionID) end
        Notify("Pet", "Equip sent")
    end,
})

PetTab:CreateButton({
    Name     = "Sell Pet",
    Callback = function()
        if _G.PetAction then _G.PetAction("Sell", State.PetActionID, 1)
        else SafeInvokeServer("PetAction", "Sell", State.PetActionID, 1) end
        Notify("Pet", "Sell sent")
    end,
})

-- ── Economy ──────────────────────────────────────────

local EconomyTab = Window:CreateTab("Economy", "dollar-sign")

local ShopItems = {
    "25 Pearls","100 Pearls","250 Pearls","1000 Pearls",
    "Starter Pack","Hero Bundle","Alien Bundle","Ice Mage Bundle",
    "Fire Mage Bundle","Raider Bundle","Battle Bunny Class",
    "Millionaire Bundle","Zookeeper Bundle",
}

EconomyTab:CreateDropdown({
    Name     = "Shop Item",
    Options  = ShopItems,
    Default  = "25 Pearls",
    Flag     = "SelectedShopItem",
    Callback = function(v) State.SelectedShopItem = v end,
})

EconomyTab:CreateButton({
    Name     = "Buy Item",
    Callback = function()
        local r = SafeInvokeServer("Buy", State.SelectedShopItem or "25 Pearls", false)
        Notify("Shop", "Result: " .. tostring(r))
    end,
})

EconomyTab:CreateInput({
    Name        = "Gift Target",
    Placeholder = "Username...",
    Flag        = "GiftTarget",
    Callback    = function(v) State.GiftTarget = v end,
})

EconomyTab:CreateButton({
    Name     = "Gift Item",
    Callback = function()
        local r = SafeInvokeServer("Buy", State.SelectedShopItem or "25 Pearls", State.GiftTarget or "")
        Notify("Shop", "Gift result: " .. tostring(r))
    end,
})

EconomyTab:CreateInput({
    Name        = "Redeem Code",
    Placeholder = "Promo code...",
    Flag        = "RedeemCode",
    Callback    = function(v) State.RedeemCode = v end,
})

EconomyTab:CreateButton({
    Name     = "Redeem",
    Callback = function()
        local r = SafeInvokeServer("RedeemCode", State.RedeemCode or "")
        Notify("Code", "Result: " .. tostring(r))
    end,
})

-- ── Tasks & Quests ───────────────────────────────────

local TaskTab = Window:CreateTab("Tasks & Quests", "clipboard-list")

TaskTab:CreateButton({
    Name     = "Complete Daily Tasks (Client)",
    Callback = function()
        pcall(function()
            LocalPlayer:SetAttribute("DailyTaskProgress1", 1)
            LocalPlayer:SetAttribute("DailyTaskProgress2", 1)
            LocalPlayer:SetAttribute("DailyTaskProgress3", 1)
        end)
        Notify("Tasks", "Progress set to max")
    end,
})

TaskTab:CreateButton({
    Name     = "Claim All Badges",
    Callback = function()
        task.spawn(function()
            local bMod = ReplicatedStorage:FindFirstChild("Modules")
                and ReplicatedStorage.Modules:FindFirstChild("Data")
                and ReplicatedStorage.Modules.Data:FindFirstChild("Badges")
            if bMod then
                local ok, data = pcall(require, bMod)
                if ok then
                    for _, info in pairs(data) do
                        pcall(function() SafeInvokeServer("ClaimBadge", info.ID) end)
                        task.wait(0.1)
                    end
                    Notify("Badges", "Claimed all badges"); return
                end
            end
            Notify("Badges", "Badge data not found")
        end)
    end,
})

TaskTab:CreateButton({
    Name     = "Show Reward",
    Callback = function() SafeFireServer("ShowMeReward"); Notify("Reward", "Fired") end,
})

-- ── Lobby & Party ────────────────────────────────────

local LobbyTab = Window:CreateTab("Lobby & Party", "map")

LobbyTab:CreateSlider({
    Name     = "Party Size",
    Min      = 1, Max = 20, Default = 1,
    Flag     = "PartySize",
    Callback = function(v) State.PartySize = v end,
})

LobbyTab:CreateInput({
    Name        = "World Seed",
    Placeholder = "Custom seed number...",
    Flag        = "CustomSeed",
    Callback    = function(v) State.CustomSeed = tonumber(v) end,
})

LobbyTab:CreateSlider({
    Name     = "Challenge Tier (0 = vanilla)",
    Min      = 0, Max = 6, Default = 0,
    Flag     = "ChallengeTier",
    Callback = function(v) State.ChallengeTier = v > 0 and v or nil end,
})

LobbyTab:CreateButton({
    Name     = "Create Party",
    Callback = function()
        SafeFireServer("CreateParty", State.PartySize or 1, State.CustomSeed or os.time(), State.ChallengeTier)
        Notify("Party", "Created")
    end,
})

LobbyTab:CreateDropdown({
    Name     = "Enter Pad",
    Options  = {"1","2","3","4"},
    Flag     = "EnterPad",
    Callback = function(v)
        local r = SafeInvokeServer("EnterPad", tonumber(v))
        Notify("Pad", "Pad " .. v .. ": " .. tostring(r))
    end,
})

LobbyTab:CreateButton({
    Name     = "Leave Pad",
    Callback = function()
        if _G.LeavePad then _G.LeavePad() end
        SafeFireServer("LeavePad"); Notify("Pad", "Left")
    end,
})

LobbyTab:CreateButton({
    Name     = "IMAFK Ping",
    Callback = function() SafeFireServer("IMAFK"); Notify("AFK", "Pinged") end,
})

-- ── Login & Rewards ──────────────────────────────────

local RewardsTab = Window:CreateTab("Rewards", "calendar")

RewardsTab:CreateSlider({
    Name     = "Set Login Streak",
    Min      = 1, Max = 365, Default = 7,
    Flag     = "LoginStreak",
    Callback = function(v) pcall(function() LocalPlayer:SetAttribute("LoginStreak", v) end) end,
})

RewardsTab:CreateSlider({
    Name     = "Set DayGiven",
    Min      = 0, Max = 9, Default = 0,
    Flag     = "DayGiven",
    Callback = function(v) pcall(function() LocalPlayer:SetAttribute("DayGiven", v) end) end,
})

RewardsTab:CreateButton({
    Name     = "Retrieve Save Data",
    Callback = function()
        task.spawn(function()
            local data = SafeInvokeServer("RetrieveData")
            if data then
                Notify("Data", "Dumped to console (F9)")
                print("=== SAVE DATA ===")
                for k, v in pairs(data) do print(k, "=", tostring(v)) end
            else
                Notify("Data", "Failed")
            end
        end)
    end,
})

-- ── Visuals / ESP ────────────────────────────────────

local ESPTab = Window:CreateTab("Visuals", "eye")

ESPTab:CreateToggle({
    Name     = "Player ESP",
    Default  = false,
    Flag     = "PlayerESPEnabled",
    Callback = function(v) State.PlayerESPEnabled = v; if not v then ClearESP() end end,
})

ESPTab:CreateToggle({
    Name     = "Item & Enemy ESP",
    Default  = false,
    Flag     = "ItemESPEnabled",
    Callback = function(v) State.ItemESPEnabled = v; if not v then ClearESP() end end,
})

ESPTab:CreateToggle({
    Name     = "Fullbright",
    Default  = false,
    Flag     = "FullbrightEnabled",
    Callback = function(v)
        State.FullbrightEnabled = v
        if v then EnableFullbright() else DisableFullbright() end
    end,
})

-- ── Automation ───────────────────────────────────────

local AutoTab = Window:CreateTab("Automation", "bot")

AutoTab:CreateToggle({
    Name     = "Auto Kill Enemies",
    Default  = false,
    Flag     = "AutoFarmEnabled",
    Callback = function(v)
        State.AutoFarmEnabled = v
        if v and not State.AutoFarmRunning then task.spawn(AutoFarmLoop) end
    end,
})

AutoTab:CreateToggle({
    Name     = "Auto Collect Chests",
    Default  = false,
    Flag     = "AutoChestEnabled",
    Callback = function(v)
        State.AutoChestEnabled = v
        if v and not State.AutoChestRunning then task.spawn(AutoChestLoop) end
    end,
})

AutoTab:CreateToggle({
    Name     = "Auto Eat (< 70% HP)",
    Default  = false,
    Flag     = "AutoEatEnabled",
    Callback = function(v)
        State.AutoEatEnabled = v
        if v and not State.AutoEatRunning then task.spawn(AutoEatLoop) end
    end,
})

AutoTab:CreateToggle({
    Name     = "Anti-AFK",
    Default  = false,
    Flag     = "AntiAFKEnabled",
    Callback = function(v)
        State.AntiAFKEnabled = v
        if v then
            StartAntiAFK()
            task.spawn(function()
                while State.AntiAFKEnabled do SafeFireServer("IMAFK"); task.wait(60) end
            end)
        else StopAntiAFK() end
    end,
})

-- ── Network Tools ────────────────────────────────────

local NetTab = Window:CreateTab("Network", "wifi")

NetTab:CreateButton({
    Name     = "Print Network Key",
    Callback = function()
        local bootstrap = nil
        for _, v in pairs(game:GetDescendants()) do
            if v.Name == "NetworkBootstrap" and v:IsA("LocalScript") then bootstrap = v; break end
        end
        if bootstrap then
            local m = bootstrap:GetAttribute("Mult") or 1
            local d = bootstrap:GetAttribute("Div") or 1
            local o = bootstrap:GetAttribute("Off") or 1
            local sa = Workspace:FindFirstChild("ServerAge")
            local age = sa and sa.Value or 0
            local key = math.floor(((age + o) * m / d) ^ 0.75425 * 1000)
            Notify("Network", ("Key=%d  Mult=%s Div=%s Off=%s"):format(key, tostring(m), tostring(d), tostring(o)))
        else
            Notify("Network", "Bootstrap not found")
        end
    end,
})

NetTab:CreateButton({
    Name     = "Re-fire DialTone",
    Callback = function()
        SafeFireServer("DialTone", os.time(), "PC")
        Notify("Network", "DialTone re-fired")
    end,
})

NetTab:CreateInput({
    Name        = "Custom Remote Name",
    Placeholder = "Remote name...",
    Flag        = "CustomRemoteName",
    Callback    = function(v) State.CustomRemoteName = v end,
})

NetTab:CreateInput({
    Name        = "Argument",
    Placeholder = "Optional arg...",
    Flag        = "CustomRemoteArg",
    Callback    = function(v) State.CustomRemoteArg = v end,
})

NetTab:CreateButton({
    Name     = "Fire Custom Remote",
    Callback = function()
        if State.CustomRemoteName and State.CustomRemoteName ~= "" then
            SafeFireServer(State.CustomRemoteName, State.CustomRemoteArg or nil)
            Notify("Network", "Fired: " .. State.CustomRemoteName)
        end
    end,
})

-- ── Player Info ──────────────────────────────────────

local InfoTab = Window:CreateTab("Player Info", "user")

InfoTab:CreateButton({
    Name     = "Dump Player Attributes",
    Callback = function()
        print("=== PLAYER ATTRIBUTES ===")
        for _, a in ipairs({
            "Pearls","Days","Speed","Challenge","ChallengeTier",
            "LoginStreak","DayGiven","Pad","Fruits","StarterPack",
            "DailyTask1","DailyTask2","DailyTask3",
            "DailyTaskProgress1","DailyTaskProgress2","DailyTaskProgress3",
            "HighestChallengeTierUnlocked","OnboardStep","Ping"
        }) do
            local v = LocalPlayer:GetAttribute(a)
            if v ~= nil then print(("  %s = %s"):format(a, tostring(v))) end
        end
        Notify("Info", "Printed to console (F9)")
    end,
})

InfoTab:CreateSlider({
    Name     = "Set Pearls (client visual)",
    Min      = 0, Max = 99999, Default = 0,
    Flag     = "SetPearls",
    Callback = function(v) pcall(function() LocalPlayer:SetAttribute("Pearls", v) end) end,
})

InfoTab:CreateSlider({
    Name     = "Set Days (client visual)",
    Min      = 0, Max = 100, Default = 0,
    Flag     = "SetDays",
    Callback = function(v) pcall(function() LocalPlayer:SetAttribute("Days", v) end) end,
})

-- ── Settings ─────────────────────────────────────────

local SettingsTab = Window:CreateTab("Settings", "settings")

SettingsTab:CreateKeybind({
    Name     = "Toggle UI Key",
    Default  = "RightShift",
    Flag     = "ToggleKey",
    Callback = function(v) pcall(function() Window:SetKey(Enum.KeyCode[v]) end) end,
})

SettingsTab:CreateButton({
    Name     = "Destroy UI",
    Callback = function()
        State.SpeedEnabled = false; State.FlyEnabled = false
        State.NoclipEnabled = false; State.GodModeEnabled = false
        State.AutoFarmEnabled = false; State.AutoChestEnabled = false
        State.AutoEatEnabled = false; State.AntiAFKEnabled = false
        State.PlayerESPEnabled = false; State.ItemESPEnabled = false
        State.InfAmmoEnabled = false
        StopFly(); StopAntiAFK(); ClearESP(); SetSpeed(16)
        if State.FullbrightEnabled then DisableFullbright() end
        espFolder:Destroy(); Window:Destroy()
    end,
})

-- ══════════════════════════════════════════════════
--  BOOT
-- ══════════════════════════════════════════════════

GetNet()
Notify("PEGASUS HUB", "Loaded — by Rexx | 100 Days At Sea")
