-- Blox Fruit utility script
-- Lưu ý: đây là bản đã sửa lỗi cú pháp/cấu trúc cơ bản từ đoạn code được cung cấp.
-- Script không thể đảm bảo tương thích với mọi game/executor hoặc RemoteEvent riêng của game.

-- Kiểm tra executor
local executor = syn and "Synapse X" or krnl and "Krnl" or scriptware and "Script-Ware" or fluxus and "Fluxus" or "Unknown"
if executor == "Unknown" then
    game:GetService("StarterGui"):SetCore("SendNotification", {
        Title = "LỖI",
        Text = "Không tìm thấy executor hỗ trợ!",
        Duration = 5
    })
    return
end

-- =====================================================
-- 1. KHỞI TẠO BIẾN
-- =====================================================
local Players = game:GetService("Players")
local LocalPlayer = Players.LocalPlayer
local Workspace = game:GetService("Workspace")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local VirtualUser = game:GetService("VirtualUser")
local TeleportService = game:GetService("TeleportService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local GuiService = game:GetService("GuiService")

local state = {
    autoFarm = false,
    autoCollect = false,
    autoRace = false,
    autoBoss = false,
    autoNewWorld = false,
    esp = false,
    espPlayers = false,
    espItems = false,
    teleport = false,
    fly = false,
    speed = 16,
    jumpPower = 50,
    infiniteYield = false,
    noClip = false,
    godMode = false,
    infiniteEnergy = false,
    autoHaki = false,
    autoFruit = false,
    autoFruitSniper = false,
    autoSeaBeast = false,
    autoShip = false,
    autoDungeon = false,
    autoRaid = false,
    autoPirate = false,
    autoMarine = false,
    autoBounty = false,
}

-- =====================================================
-- 2. HÀM TIỆN ÍCH
-- =====================================================
local function getRoot()
    local character = LocalPlayer.Character
    return character and character:FindFirstChild("HumanoidRootPart")
end

local function findObject(name, parent)
    parent = parent or Workspace
    for _, child in ipairs(parent:GetChildren()) do
        if child.Name:find(name) then
            return child
        end
    end
    return nil
end

local function findAllObjects(name, parent)
    parent = parent or Workspace
    local objects = {}

    for _, child in ipairs(parent:GetChildren()) do
        if child.Name:find(name) then
            table.insert(objects, child)
        end
    end

    return objects
end

local function getObjectPosition(object)
    if not object then
        return nil
    end

    if object:IsA("BasePart") then
        return object.Position
    end

    local part = object:FindFirstChild("HumanoidRootPart")
        or object:FindFirstChild("Handle")
        or object:FindFirstChild("Part")

    if part and part:IsA("BasePart") then
        return part.Position
    end

    if object:IsA("Model") and object.PrimaryPart then
        return object.PrimaryPart.Position
    end

    return nil
end

local function teleportTo(position)
    local root = getRoot()
    if root and typeof(position) == "Vector3" then
        root.CFrame = CFrame.new(position)
    end
end

local function getNPCPosition(npcName)
    local npc = findObject(npcName)
    return getObjectPosition(npc)
end

local function attackNPC(npcName)
    local npc = findObject(npcName)
    local npcRoot = npc and npc:FindFirstChild("HumanoidRootPart")
    local root = getRoot()

    if not (npcRoot and root) then
        return
    end

    root.CFrame = CFrame.new(npcRoot.Position + Vector3.new(0, 5, 0))
    task.wait(0.1)

    local attackEvent = ReplicatedStorage:FindFirstChild("AttackEvent")
    if attackEvent and attackEvent:IsA("RemoteEvent") then
        attackEvent:FireServer()
    end
end

local function getPlayers()
    local playerList = {}

    for _, player in ipairs(Players:GetPlayers()) do
        if player ~= LocalPlayer then
            table.insert(playerList, player)
        end
    end

    return playerList
end

-- =====================================================
-- 3. CÁC CHỨC NĂNG CHÍNH
-- =====================================================

local function startAutoFarm()
    if state.autoFarm then return end
    state.autoFarm = true

    task.spawn(function()
        while state.autoFarm do
            task.wait(0.5)

            local root = getRoot()
            if not root then
                continue
            end

            local nearestNPC
            local nearestDist = math.huge

            for _, npc in ipairs(Workspace:GetChildren()) do
                if npc:IsA("Model")
                    and npc ~= LocalPlayer.Character
                    and npc:FindFirstChild("Humanoid")
                    and npc:FindFirstChild("HumanoidRootPart")
                    and not npc:FindFirstChild("IsPlayer") then

                    local distance = (npc.HumanoidRootPart.Position - root.Position).Magnitude

                    if distance < nearestDist and distance < 500 then
                        nearestDist = distance
                        nearestNPC = npc
                    end
                end
            end

            if nearestNPC then
                attackNPC(nearestNPC.Name)
            end
        end
    end)
end

local function startAutoCollect()
    if state.autoCollect then return end
    state.autoCollect = true

    task.spawn(function()
        while state.autoCollect do
            task.wait(0.3)

            local root = getRoot()
            if not root then
                continue
            end

            for _, item in ipairs(Workspace:GetChildren()) do
                local position = getObjectPosition(item)

                if position
                    and (item:IsA("Tool") or (item:IsA("BasePart") and item.Name:find("Fruit")))
                    and (position - root.Position).Magnitude < 100 then

                    teleportTo(position)
                    task.wait(0.2)

                    local collectEvent = ReplicatedStorage:FindFirstChild("CollectEvent")
                    if collectEvent and collectEvent:IsA("RemoteEvent") then
                        collectEvent:FireServer(item)
                    end
                end
            end
        end
    end)
end

local function startAutoRace()
    if state.autoRace then return end
    state.autoRace = true

    task.spawn(function()
        while state.autoRace do
            task.wait(1)

            local root = getRoot()
            if not root then
                continue
            end

            local checkpoints = findAllObjects("Checkpoint")

            for _, checkpoint in ipairs(checkpoints) do
                local position = getObjectPosition(checkpoint)

                if position and (position - root.Position).Magnitude < 200 then
                    teleportTo(position)
                    task.wait(0.5)
                end
            end
        end
    end)
end

local function startAutoBoss()
    if state.autoBoss then return end
    state.autoBoss = true

    task.spawn(function()
        while state.autoBoss do
            task.wait(1)

            local root = getRoot()
            if not root then
                continue
            end

            local bosses = {"Boss", "SeaBeast", "Dragon", "Kraken"}

            for _, bossName in ipairs(bosses) do
                local boss = findObject(bossName)
                local bossRoot = boss and boss:FindFirstChild("HumanoidRootPart")

                if bossRoot then
                    local distance = (bossRoot.Position - root.Position).Magnitude

                    if distance < 300 then
                        attackNPC(bossName)
                        task.wait(0.5)
                    else
                        teleportTo(bossRoot.Position + Vector3.new(0, 10, 0))
                    end
                end
            end
        end
    end)
end

local function startAutoNewWorld()
    if state.autoNewWorld then return end
    state.autoNewWorld = true

    task.spawn(function()
        while state.autoNewWorld do
            task.wait(2)

            local portal = findObject("Portal")
            local position = getObjectPosition(portal)

            if position then
                teleportTo(position + Vector3.new(0, 5, 0))
                task.wait(1)
            end
        end
    end)
end

-- =====================================================
-- 3.6 ESP
-- =====================================================
local function clearESP()
    for _, player in ipairs(Players:GetPlayers()) do
        if player.Character then
            for _, object in ipairs(player.Character:GetChildren()) do
                if object.Name:sub(1, 3) == "ESP" then
                    object:Destroy()
                end
            end
        end
    end
end

local function toggleESP()
    state.esp = not state.esp

    if not state.esp then
        clearESP()
        return
    end

    for _, player in ipairs(Players:GetPlayers()) do
        if player ~= LocalPlayer and player.Character then
            local head = player.Character:FindFirstChild("Head")

            if head then
                local billboard = Instance.new("BillboardGui")
                billboard.Name = "ESP_" .. player.Name
                billboard.Size = UDim2.new(0, 200, 0, 50)
                billboard.AlwaysOnTop = true
                billboard.Adornee = head
                billboard.Parent = head

                local label = Instance.new("TextLabel")
                label.Size = UDim2.fromScale(1, 1)
                label.BackgroundTransparency = 1
                label.Text = player.Name
                label.TextScaled = true
                label.Parent = billboard
            end
        end
    end
end

-- =====================================================
-- 3.7 FLY
-- =====================================================
local function toggleFly()
    state.fly = not state.fly

    local root = getRoot()
    if not root then
        state.fly = false
        return
    end

    local existing = root:FindFirstChild("FlyVelocity")

    if state.fly then
        if not existing then
            local bodyVelocity = Instance.new("BodyVelocity")
            bodyVelocity.Velocity = Vector3.new(0, 50, 0)
            bodyVelocity.MaxForce = Vector3.new(0, 4000, 0)
            bodyVelocity.Name = "FlyVelocity"
            bodyVelocity.Parent = root
        end
    elseif existing then
        existing:Destroy()
    end
end

-- =====================================================
-- 3.8 NO CLIP
-- =====================================================
local function toggleNoClip()
    state.noClip = not state.noClip

    local character = LocalPlayer.Character
    if not character then
        state.noClip = false
        return
    end

    for _, part in ipairs(character:GetDescendants()) do
        if part:IsA("BasePart") then
            part.CanCollide = not state.noClip
        end
    end
end

RunService.Stepped:Connect(function()
    if not state.noClip then
        return
    end

    local character = LocalPlayer.Character
    if not character then
        return
    end

    for _, part in ipairs(character:GetDescendants()) do
        if part:IsA("BasePart") then
            part.CanCollide = false
        end
    end
end)

-- =====================================================
-- 3.9 GOD MODE
-- =====================================================
local function toggleGodMode()
    state.godMode = not state.godMode

    local character = LocalPlayer.Character
    local humanoid = character and character:FindFirstChildOfClass("Humanoid")

    if not humanoid then
        state.godMode = false
        return
    end

    if state.godMode then
        humanoid.MaxHealth = math.huge
        humanoid.Health = math.huge
    else
        humanoid.MaxHealth = 100
        humanoid.Health = math.min(humanoid.Health, humanoid.MaxHealth)
    end
end

-- =====================================================
-- 3.10 AUTO FRUIT SNIPER
-- =====================================================
local function startAutoFruitSniper()
    if state.autoFruitSniper then return end
    state.autoFruitSniper = true

    task.spawn(function()
        while state.autoFruitSniper do
            task.wait(0.5)

            local root = getRoot()
            if not root then
                continue
            end

            for _, item in ipairs(Workspace:GetChildren()) do
                if item.Name:find("Fruit") then
                    local position = getObjectPosition(item)

                    if position and (position - root.Position).Magnitude < 500 then
                        teleportTo(position)
                        task.wait(0.3)

                        local collectEvent = ReplicatedStorage:FindFirstChild("CollectEvent")
                        if collectEvent and collectEvent:IsA("RemoteEvent") then
                            collectEvent:FireServer(item)
                        end
                    end
                end
            end
        end
    end)
end

-- =====================================================
-- 3.11 AUTO SEA BEAST
-- =====================================================
local function startAutoSeaBeast()
    if state.autoSeaBeast then return end
    state.autoSeaBeast = true

    task.spawn(function()
        while state.autoSeaBeast do
            task.wait(1)

            local root = getRoot()
            local seaBeast = findObject("SeaBeast")
            local seaRoot = seaBeast and seaBeast:FindFirstChild("HumanoidRootPart")

            if root and seaRoot then
                local distance = (seaRoot.Position - root.Position).Magnitude

                if distance < 400 then
                    attackNPC("SeaBeast")
                    task.wait(0.5)
                else
                    teleportTo(seaRoot.Position + Vector3.new(0, 20, 0))
                end
            end
        end
    end)
end

-- =====================================================
-- 3.12 AUTO RAID
-- =====================================================
local function startAutoRaid()
    if state.autoRaid then return end
    state.autoRaid = true

    task.spawn(function()
        while state.autoRaid do
            task.wait(2)

            local raidPortal = findObject("RaidPortal")
            local position = getObjectPosition(raidPortal)

            if position then
                teleportTo(position + Vector3.new(0, 5, 0))
                task.wait(1)

                local raidEvent = ReplicatedStorage:FindFirstChild("RaidEvent")
                if raidEvent and raidEvent:IsA("RemoteEvent") then
                    raidEvent:FireServer()
                end
            end
        end
    end)
end

-- =====================================================
-- 3.13 AUTO BOUNTY
-- =====================================================
local function startAutoBounty()
    if state.autoBounty then return end
    state.autoBounty = true

    task.spawn(function()
        while state.autoBounty do
            task.wait(0.5)

            local target
            local maxBounty = 0

            for _, player in ipairs(Players:GetPlayers()) do
                if player ~= LocalPlayer then
                    local bounty = player:FindFirstChild("Bounty")

                    if bounty and tonumber(bounty.Value) and bounty.Value > maxBounty then
                        maxBounty = bounty.Value
                        target = player
                    end
                end
            end

            local targetRoot = target
                and target.Character
                and target.Character:FindFirstChild("HumanoidRootPart")

            if targetRoot then
                teleportTo(targetRoot.Position + Vector3.new(0, 5, 0))
                task.wait(0.2)

                local attackEvent = ReplicatedStorage:FindFirstChild("AttackEvent")
                if attackEvent and attackEvent:IsA("RemoteEvent") then
                    attackEvent:FireServer(target)
                end
            end
        end
    end)
end

-- =====================================================
-- 4. MENU
-- =====================================================
local function createMenu()
    local playerGui = LocalPlayer:FindFirstChildOfClass("PlayerGui")
    if not playerGui then
        return
    end

    local oldMenu = playerGui:FindFirstChild("BloxFruitHackMenu")
    if oldMenu then
        oldMenu:Destroy()
    end

    local screenGui = Instance.new("ScreenGui")
    screenGui.Name = "BloxFruitHackMenu"
    screenGui.ResetOnSpawn = false
    screenGui.Parent = playerGui

    local frame = Instance.new("Frame")
    frame.Size = UDim2.new(0, 260, 0, 420)
    frame.Position = UDim2.new(0, 20, 0.5, -210)
    frame.Parent = screenGui

    local title = Instance.new("TextLabel")
    title.Size = UDim2.new(1, 0, 0, 40)
    title.BackgroundTransparency = 1
    title.Text = "Blox Fruit Utility"
    title.TextScaled = true
    title.Parent = frame

    local buttons = {
        {"Auto Farm", startAutoFarm},
        {"Auto Collect", startAutoCollect},
        {"Auto Race", startAutoRace},
        {"Auto Boss", startAutoBoss},
        {"Auto New World", startAutoNewWorld},
        {"ESP", toggleESP},
        {"Fly", toggleFly},
        {"No Clip", toggleNoClip},
        {"God Mode", toggleGodMode},
        {"Fruit Sniper", startAutoFruitSniper},
        {"Auto Sea Beast", startAutoSeaBeast},
        {"Auto Raid", startAutoRaid},
        {"Auto Bounty", startAutoBounty},
    }

    local y = 45

    for _, info in ipairs(buttons) do
        local button = Instance.new("TextButton")
        button.Size = UDim2.new(1, -20, 0, 27)
        button.Position = UDim2.new(0, 10, 0, y)
        button.Text = info[1]
        button.Parent = frame

        button.MouseButton1Click:Connect(info[2])
        y += 30
    end
end

-- =====================================================
-- 5. KHỞI TẠO
-- =====================================================
createMenu()

UserInputService.InputBegan:Connect(function(input, gameProcessed)
    if gameProcessed then
        return
    end

    if input.KeyCode == Enum.KeyCode.F5 then
        local playerGui = LocalPlayer:FindFirstChildOfClass("PlayerGui")
        if not playerGui then
            return
        end

        local existingMenu = playerGui:FindFirstChild("BloxFruitHackMenu")

        if existingMenu then
            existingMenu:Destroy()
        else
            createMenu()
        end
    end
end)

print("Blox Fruit utility script loaded successfully!")
print("Press F5 to toggle menu.")
