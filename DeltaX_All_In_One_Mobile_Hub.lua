-- ====================================================================
-- DELTAX ALL-IN-ONE MOBILE HUB (SINGLE FILE PACK)
-- ====================================================================

local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local CoreGui = game:GetService("CoreGui")

local LocalPlayer = Players.LocalPlayer

local ParentGui = (gethui and gethui())
    or (CoreGui:FindFirstChild("RobloxGui") and CoreGui)
    or LocalPlayer:WaitForChild("PlayerGui")

local oldGui = ParentGui:FindFirstChild("DeltaX_Bundle_Menu")
if oldGui then
    oldGui:Destroy()
end

local State = {
    autoFarm = false,
    autoCollect = false,
    autoRace = false,
    autoBoss = false,
    autoNewWorld = false,
    esp = false,
    fly = false,
    noClip = false,
    godMode = false,
    autoFruitSniper = false,
    autoSeaBeast = false,
    autoRaid = false,
    autoBounty = false,
    flySpeed = 70
}

local function findObject(name, parent)
    parent = parent or Workspace
    for _, child in ipairs(parent:GetChildren()) do
        if child.Name:find(name) then
            return child
        end
    end
    return nil
end

local function teleportTo(position)
    local char = LocalPlayer.Character
    local hrp = char and char:FindFirstChild("HumanoidRootPart")
    if hrp then
        hrp.CFrame = CFrame.new(position)
    end
end

local function attackNPC(npcName)
    local npc = findObject(npcName)
    local char = LocalPlayer.Character
    local hrp = char and char:FindFirstChild("HumanoidRootPart")

    if npc and npc:FindFirstChild("HumanoidRootPart") and hrp then
        hrp.CFrame = CFrame.new(
            npc.HumanoidRootPart.Position + Vector3.new(0, 5, 0)
        )

        task.wait(0.05)

        local attackEvent = ReplicatedStorage:FindFirstChild("AttackEvent")
        if attackEvent then
            attackEvent:FireServer()
        end
    end
end

-- Auto Farm
task.spawn(function()
    while true do
        task.wait(0.25)

        if State.autoFarm then
            local char = LocalPlayer.Character
            local hrp = char and char:FindFirstChild("HumanoidRootPart")

            if hrp then
                local nearestNPC
                local nearestDist = math.huge

                for _, npc in ipairs(Workspace:GetChildren()) do
                    if npc:IsA("Model")
                        and npc:FindFirstChild("Humanoid")
                        and npc:FindFirstChild("HumanoidRootPart")
                        and not npc:FindFirstChild("IsPlayer")
                        and npc.Name ~= LocalPlayer.Name then

                        local dist =
                            (npc.HumanoidRootPart.Position - hrp.Position).Magnitude

                        if dist < nearestDist and dist < 600 then
                            nearestDist = dist
                            nearestNPC = npc
                        end
                    end
                end

                if nearestNPC then
                    attackNPC(nearestNPC.Name)
                end
            end
        end
    end
end)

-- Auto Collect
task.spawn(function()
    while true do
        task.wait(0.3)

        if State.autoCollect then
            local char = LocalPlayer.Character
            local hrp = char and char:FindFirstChild("HumanoidRootPart")

            if hrp then
                for _, item in ipairs(Workspace:GetChildren()) do
                    if item:IsA("Tool")
                        or (item:IsA("Part") and item.Name:find("Fruit")) then

                        local pos

                        if item:IsA("BasePart") then
                            pos = item.Position
                        else
                            local handle = item:FindFirstChild("Handle")
                            if handle and handle:IsA("BasePart") then
                                pos = handle.Position
                            end
                        end

                        if pos and (pos - hrp.Position).Magnitude < 300 then
                            teleportTo(pos)
                            task.wait(0.1)

                            local collectEvent =
                                ReplicatedStorage:FindFirstChild("CollectEvent")

                            if collectEvent then
                                collectEvent:FireServer(item)
                            end
                        end
                    end
                end
            end
        end
    end
end)

-- Auto Boss
task.spawn(function()
    while true do
        task.wait(0.4)

        if State.autoBoss then
            local char = LocalPlayer.Character
            local hrp = char and char:FindFirstChild("HumanoidRootPart")

            if hrp then
                for _, name in ipairs({
                    "Boss",
                    "SeaBeast",
                    "Dragon",
                    "Kraken"
                }) do
                    local boss = findObject(name)

                    if boss and boss:FindFirstChild("HumanoidRootPart") then
                        teleportTo(
                            boss.HumanoidRootPart.Position
                            + Vector3.new(0, 8, 0)
                        )

                        attackNPC(name)
                        break
                    end
                end
            end
        end
    end
end)

-- Fruit Sniper
task.spawn(function()
    while true do
        task.wait(0.3)

        if State.autoFruitSniper then
            local char = LocalPlayer.Character
            local hrp = char and char:FindFirstChild("HumanoidRootPart")

            if hrp then
                for _, item in ipairs(Workspace:GetChildren()) do
                    if item:IsA("Part") and item.Name:find("Fruit") then
                        teleportTo(item.Position)

                        local collectEvent =
                            ReplicatedStorage:FindFirstChild("CollectEvent")

                        if collectEvent then
                            collectEvent:FireServer(item)
                        end
                    end
                end
            end
        end
    end
end)

-- Auto Bounty
task.spawn(function()
    while true do
        task.wait(0.5)

        if State.autoBounty then
            local char = LocalPlayer.Character
            local hrp = char and char:FindFirstChild("HumanoidRootPart")

            if hrp then
                local target
                local maxBounty = -1

                for _, p in ipairs(Players:GetPlayers()) do
                    if p ~= LocalPlayer
                        and p:FindFirstChild("Bounty")
                        and p.Bounty.Value > maxBounty then

                        maxBounty = p.Bounty.Value
                        target = p
                    end
                end

                if target
                    and target.Character
                    and target.Character:FindFirstChild("HumanoidRootPart") then

                    teleportTo(
                        target.Character.HumanoidRootPart.Position
                        + Vector3.new(0, 4, 0)
                    )

                    local attackEvent =
                        ReplicatedStorage:FindFirstChild("AttackEvent")

                    if attackEvent then
                        attackEvent:FireServer(target)
                    end
                end
            end
        end
    end
end)

-- No Clip
RunService.Stepped:Connect(function()
    if State.noClip and LocalPlayer.Character then
        for _, part in ipairs(LocalPlayer.Character:GetDescendants()) do
            if part:IsA("BasePart") then
                part.CanCollide = false
            end
        end
    end
end)

-- God Mode
local function applyGodMode(value)
    State.godMode = value

    local char = LocalPlayer.Character
    local humanoid = char and char:FindFirstChildOfClass("Humanoid")

    if humanoid then
        humanoid.MaxHealth = value and math.huge or 100
        humanoid.Health = value and math.huge or 100
    end
end

-- Flight
local flyConn

local function stopFly()
    local char = LocalPlayer.Character
    local hrp = char and char:FindFirstChild("HumanoidRootPart")

    if hrp then
        local bv = hrp:FindFirstChild("DeltaFlyVelocity")
        local bg = hrp:FindFirstChild("DeltaFlyGyro")

        if bv then bv:Destroy() end
        if bg then bg:Destroy() end
    end

    if flyConn then
        flyConn:Disconnect()
        flyConn = nil
    end
end

local function applyFly(value)
    State.fly = value

    if not value then
        stopFly()
        return
    end

    stopFly()

    local char = LocalPlayer.Character
    local hrp = char and char:FindFirstChild("HumanoidRootPart")

    if not hrp then
        return
    end

    local bv = Instance.new("BodyVelocity")
    bv.Name = "DeltaFlyVelocity"
    bv.MaxForce = Vector3.new(1e6, 1e6, 1e6)
    bv.Velocity = Vector3.zero
    bv.Parent = hrp

    local bg = Instance.new("BodyGyro")
    bg.Name = "DeltaFlyGyro"
    bg.MaxTorque = Vector3.new(1e6, 1e6, 1e6)
    bg.CFrame = hrp.CFrame
    bg.Parent = hrp

    flyConn = RunService.RenderStepped:Connect(function()
        if not State.fly
            or not LocalPlayer.Character
            or not LocalPlayer.Character:FindFirstChild("HumanoidRootPart") then

            stopFly()
            return
        end

        local cam = Workspace.CurrentCamera

        if cam then
            bg.CFrame = cam.CFrame
            bv.Velocity = cam.CFrame.LookVector * State.flySpeed
        end
    end)
end

-- ESP
local function clearESP()
    for _, obj in ipairs(Workspace:GetDescendants()) do
        if obj.Name:sub(1, 9) == "DeltaESP_" then
            obj:Destroy()
        end
    end
end

local function applyESP(value)
    State.esp = value

    clearESP()

    if not value then
        return
    end

    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= LocalPlayer
            and p.Character
            and p.Character:FindFirstChild("Head") then

            local billboard = Instance.new("BillboardGui")
            billboard.Name = "DeltaESP_" .. p.Name
            billboard.Size = UDim2.new(0, 150, 0, 30)
            billboard.AlwaysOnTop = true
            billboard.Adornee = p.Character.Head

            local txt = Instance.new("TextLabel")
            txt.Size = UDim2.new(1, 0, 1, 0)
            txt.BackgroundTransparency = 1
            txt.Text = p.Name
            txt.TextColor3 = Color3.fromRGB(0, 255, 170)
            txt.TextScaled = true
            txt.Font = Enum.Font.GothamBold
            txt.Parent = billboard

            billboard.Parent = p.Character
        end
    end
end

-- GUI
local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "DeltaX_Bundle_Menu"
ScreenGui.ResetOnSpawn = false
ScreenGui.Parent = ParentGui

-- Toggle Button
local ToggleBtn = Instance.new("TextButton")
ToggleBtn.Name = "MobileToggleBtn"
ToggleBtn.Size = UDim2.new(0, 48, 0, 48)
ToggleBtn.Position = UDim2.new(0.04, 0, 0.12, 0)
ToggleBtn.BackgroundColor3 = Color3.fromRGB(12, 12, 18)
ToggleBtn.Text = "⚡"
ToggleBtn.TextColor3 = Color3.fromRGB(0, 255, 170)
ToggleBtn.TextSize = 22
ToggleBtn.Parent = ScreenGui

local tCorner = Instance.new("UICorner")
tCorner.CornerRadius = UDim.new(1, 0)
tCorner.Parent = ToggleBtn

local tStroke = Instance.new("UIStroke")
tStroke.Color = Color3.fromRGB(0, 255, 170)
tStroke.Thickness = 2
tStroke.Parent = ToggleBtn

-- Main Frame
local MainFrame = Instance.new("Frame")
MainFrame.Name = "MainFrame"
MainFrame.Size = UDim2.new(0, 560, 0, 270)
MainFrame.Position = UDim2.new(0.5, -280, 0.5, -135)
MainFrame.BackgroundColor3 = Color3.fromRGB(16, 16, 22)
MainFrame.BorderSizePixel = 0
MainFrame.ClipsDescendants = true
MainFrame.Parent = ScreenGui

local mCorner = Instance.new("UICorner")
mCorner.CornerRadius = UDim.new(0, 10)
mCorner.Parent = MainFrame

local mStroke = Instance.new("UIStroke")
mStroke.Color = Color3.fromRGB(40, 40, 55)
mStroke.Thickness = 1.5
mStroke.Parent = MainFrame

-- Header
local Header = Instance.new("Frame")
Header.Size = UDim2.new(1, 0, 0, 34)
Header.BackgroundColor3 = Color3.fromRGB(22, 22, 30)
Header.Parent = MainFrame

local Title = Instance.new("TextLabel")
Title.Size = UDim2.new(0, 300, 1, 0)
Title.Position = UDim2.new(0, 10, 0, 0)
Title.BackgroundTransparency = 1
Title.Text = "DELTAX HUB // HORIZONTAL SINGLE ENGINE"
Title.TextColor3 = Color3.fromRGB(230, 230, 245)
Title.TextXAlignment = Enum.TextXAlignment.Left
Title.Font = Enum.Font.GothamBold
Title.TextSize = 12
Title.Parent = Header

local CloseBtn = Instance.new("TextButton")
CloseBtn.Size = UDim2.new(0, 30, 0, 30)
CloseBtn.Position = UDim2.new(1, -32, 0, 2)
CloseBtn.BackgroundTransparency = 1
CloseBtn.Text = "✕"
CloseBtn.TextColor3 = Color3.fromRGB(255, 75, 75)
CloseBtn.TextSize = 15
CloseBtn.Font = Enum.Font.GothamBold
CloseBtn.Parent = Header

-- Drag Engine
local dragging = false
local dragInput
local dragStart
local startPos

Header.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1
        or input.UserInputType == Enum.UserInputType.Touch then

        dragging = true
        dragStart = input.Position
        startPos = MainFrame.Position

        input.Changed:Connect(function()
            if input.UserInputState == Enum.UserInputState.End then
                dragging = false
            end
        end)
    end
end)

Header.InputChanged:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseMovement
        or input.UserInputType == Enum.UserInputType.Touch then

        dragInput = input
    end
end)

UserInputService.InputChanged:Connect(function(input)
    if input == dragInput and dragging then
        local delta = input.Position - dragStart

        MainFrame.Position = UDim2.new(
            startPos.X.Scale,
            startPos.X.Offset + delta.X,
            startPos.Y.Scale,
            startPos.Y.Offset + delta.Y
        )
    end
end)

-- Horizontal Content
local ContentContainer = Instance.new("ScrollingFrame")
ContentContainer.Size = UDim2.new(1, -12, 1, -40)
ContentContainer.Position = UDim2.new(0, 6, 0, 36)
ContentContainer.BackgroundTransparency = 1
ContentContainer.CanvasSize = UDim2.new(0, 720, 0, 0)
ContentContainer.ScrollBarThickness = 3
ContentContainer.ScrollBarImageColor3 = Color3.fromRGB(0, 255, 170)
ContentContainer.Parent = MainFrame

local Layout = Instance.new("UIListLayout")
Layout.FillDirection = Enum.FillDirection.Horizontal
Layout.SortOrder = Enum.SortOrder.LayoutOrder
Layout.Padding = UDim.new(0, 8)
Layout.Parent = ContentContainer

local function createColumn(colTitleText)
    local col = Instance.new("Frame")
    col.Size = UDim2.new(0, 230, 1, -4)
    col.BackgroundColor3 = Color3.fromRGB(10, 10, 14)
    col.Parent = ContentContainer

    local cCorner = Instance.new("UICorner")
    cCorner.CornerRadius = UDim.new(0, 6)
    cCorner.Parent = col

    local cTitle = Instance.new("TextLabel")
    cTitle.Size = UDim2.new(1, 0, 0, 24)
    cTitle.BackgroundTransparency = 1
    cTitle.Text = colTitleText
    cTitle.TextColor3 = Color3.fromRGB(0, 255, 170)
    cTitle.Font = Enum.Font.GothamBold
    cTitle.TextSize = 11
    cTitle.Parent = col

    local cScroll = Instance.new("ScrollingFrame")
    cScroll.Size = UDim2.new(1, -6, 1, -26)
    cScroll.Position = UDim2.new(0, 3, 0, 25)
    cScroll.BackgroundTransparency = 1
    cScroll.CanvasSize = UDim2.new(0, 0, 0, 0)
    cScroll.ScrollBarThickness = 2
    cScroll.Parent = col

    local cLayout = Instance.new("UIListLayout")
    cLayout.SortOrder = Enum.SortOrder.LayoutOrder
    cLayout.Padding = UDim.new(0, 4)
    cLayout.Parent = cScroll

    cLayout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
        cScroll.CanvasSize = UDim2.new(
            0,
            0,
            0,
            cLayout.AbsoluteContentSize.Y + 8
        )
    end)

    return cScroll
end

local Col1 = createColumn("FARM & AUTOMATION")
local Col2 = createColumn("COMBAT & WORLD")
local Col3 = createColumn("MOVEMENT & VISUALS")

local function addToggle(column, text, stateKey, callback)
    local btn = Instance.new("TextButton")
    btn.Size = UDim2.new(1, 0, 0, 30)
    btn.BackgroundColor3 = Color3.fromRGB(22, 22, 30)
    btn.Text = text .. " : OFF"
    btn.TextColor3 = Color3.fromRGB(170, 170, 190)
    btn.Font = Enum.Font.Gotham
    btn.TextSize = 10
    btn.Parent = column

    local bCorner = Instance.new("UICorner")
    bCorner.CornerRadius = UDim.new(0, 5)
    bCorner.Parent = btn

    btn.MouseButton1Click:Connect(function()
        State[stateKey] = not State[stateKey]

        if State[stateKey] then
            btn.Text = text .. " : ON"
            btn.TextColor3 = Color3.fromRGB(0, 255, 170)
            btn.BackgroundColor3 = Color3.fromRGB(18, 42, 34)
        else
            btn.Text = text .. " : OFF"
            btn.TextColor3 = Color3.fromRGB(170, 170, 190)
            btn.BackgroundColor3 = Color3.fromRGB(22, 22, 30)
        end

        if callback then
            callback(State[stateKey])
        end
    end)
end

local function addButton(column, text, callback)
    local btn = Instance.new("TextButton")
    btn.Size = UDim2.new(1, 0, 0, 30)
    btn.BackgroundColor3 = Color3.fromRGB(28, 28, 40)
    btn.Text = text
    btn.TextColor3 = Color3.fromRGB(230, 230, 250)
    btn.Font = Enum.Font.GothamSemibold
    btn.TextSize = 10
    btn.Parent = column

    local bCorner = Instance.new("UICorner")
    bCorner.CornerRadius = UDim.new(0, 5)
    bCorner.Parent = btn

    btn.MouseButton1Click:Connect(callback)
end

-- Controls
addToggle(Col1, "🤖 Auto Farm", "autoFarm")
addToggle(Col1, "📦 Auto Collect", "autoCollect")
addToggle(Col1, "🏁 Auto Race", "autoRace")
addToggle(Col1, "🍎 Fruit Sniper", "autoFruitSniper")

addToggle(Col2, "👹 Auto Boss", "autoBoss")
addToggle(Col2, "🐉 Auto Sea Beast", "autoSeaBeast")
addToggle(Col2, "⚔️ Auto Raid", "autoRaid")
addToggle(Col2, "💰 Auto Bounty", "autoBounty")
addToggle(Col2, "🌍 Auto New World", "autoNewWorld")

addToggle(Col3, "👁️ Player ESP", "esp", applyESP)
addToggle(Col3, "✈️ Delta Fly", "fly", applyFly)
addToggle(Col3, "🧱 No Clip", "noClip")
addToggle(Col3, "🛡️ God Mode", "godMode", applyGodMode)

addButton(Col3, "📍 Quick TP NPC", function()
    local target = findObject("Boss") or findObject("NPC")

    if target and target:FindFirstChild("HumanoidRootPart") then
        teleportTo(target.HumanoidRootPart.Position)
    end
end)

-- Display
CloseBtn.MouseButton1Click:Connect(function()
    MainFrame.Visible = false
end)

ToggleBtn.MouseButton1Click:Connect(function()
    MainFrame.Visible = not MainFrame.Visible
end)

print("[DeltaX] Mobile Hub loaded successfully.")
