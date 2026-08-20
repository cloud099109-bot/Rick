local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local VirtualUser = game:GetService("VirtualUser")

local LocalPlayer = Players.LocalPlayer

local function getGuiParent()
    if type(gethui) == "function" then
        local ok, result = pcall(gethui)
        if ok and result then return result end
    end
    return LocalPlayer:WaitForChild("PlayerGui")
end

local ParentGui = getGuiParent()
local OLD_GUI = ParentGui:FindFirstChild("AXIMON_V0_2_UI") or ParentGui:FindFirstChild("DeltaX_Bundle_Menu")
if OLD_GUI then OLD_GUI:Destroy() end

local CommF = ReplicatedStorage:WaitForChild("Remotes", 5) and ReplicatedStorage.Remotes:FindFirstChild("CommF_")
local RegisterHit = ReplicatedStorage:FindFirstChild("Modules") and ReplicatedStorage.Modules:FindFirstChild("Net") and ReplicatedStorage.Modules.Net:FindFirstChild("RE/RegisterHit")

local State = {
    autoFarm = false,
    autoQuest = false,
    fastAttack = true,
    autoStatsMelee = false,
    autoStatsDefense = false,
    autoStatsSword = false,
    autoStatsFruit = false,
    esp = false,
    fly = false,
    noClip = false,
    autoCollectFruit = false,
    bringMob = false,
    flySpeed = 80,
    farmDistance = 7
}

local Connections = {}

local function connect(signal, callback)
    local c = signal:Connect(callback)
    table.insert(Connections, c)
    return c
end

local Character, Humanoid, RootPart

local function refreshCharacter(char)
    Character = char
    if not char then
        Humanoid, RootPart = nil, nil
        return
    end
    Humanoid = char:FindFirstChildOfClass("Humanoid") or char:WaitForChild("Humanoid", 5)
    RootPart = char:FindFirstChild("HumanoidRootPart") or char:WaitForChild("HumanoidRootPart", 5)
end

refreshCharacter(LocalPlayer.Character)
connect(LocalPlayer.CharacterAdded, refreshCharacter)

local function isAlive()
    return Character and RootPart and Humanoid and Humanoid.Health > 0
end

local function getRoot(model)
    if not model then return nil end
    if model:IsA("BasePart") then return model end
    return model:FindFirstChild("HumanoidRootPart") or model.PrimaryPart or model:FindFirstChildWhichIsA("BasePart")
end

local function isPlayerCharacter(model)
    if not model then return false end
    for _, player in ipairs(Players:GetPlayers()) do
        if player.Character == model then return true end
    end
    return false
end

local function isValidNPC(model)
    if not model:IsA("Model") or model == Character or isPlayerCharacter(model) then return false end
    local humanoid = model:FindFirstChildOfClass("Humanoid")
    local root = getRoot(model)
    return humanoid and root and humanoid.Health > 0
end

local function equipWeapon()
    if not isAlive() then return end
    if not Character:FindFirstChildOfClass("Tool") then
        local backpack = LocalPlayer:FindFirstChild("Backpack")
        if backpack then
            local tool = backpack:FindFirstChildOfClass("Tool")
            if tool then
                Humanoid:EquipTool(tool)
            end
        end
    end
end

local function getNearestEnemy()
    if not RootPart then return nil end
    local nearest, nearestDist = nil, math.huge
    local enemies = Workspace:FindFirstChild("Enemies") or Workspace
    for _, obj in ipairs(enemies:GetChildren()) do
        if isValidNPC(obj) then
            local root = getRoot(obj)
            if root then
                local dist = (RootPart.Position - root.Position).Magnitude
                if dist < nearestDist then
                    nearestDist = dist
                    nearest = obj
                end
            end
        end
    end
    return nearest
end

local function getGuideNPC()
    for _, obj in ipairs(Workspace:GetDescendants()) do
        if obj:IsA("Model") and string.find(obj.Name, "Quest") then
            local root = getRoot(obj)
            if root then return root end
        end
    end
    return nil
end

connect(RunService.RenderStepped, function()
    if State.autoFarm and isAlive() then
        equipWeapon()
        local tool = Character:FindFirstChildOfClass("Tool")
        if tool then
            tool:Activate()
        end
        VirtualUser:CaptureController()
        VirtualUser:Button1Down(Vector2.new(0, 0))

        if State.fastAttack and RegisterHit then
            local enemy = getNearestEnemy()
            if enemy then
                local enemyRoot = getRoot(enemy)
                if enemyRoot then
                    pcall(function()
                        RegisterHit:FireServer(enemyRoot, {}, nil, "153c2d19")
                    end)
                end
            end
        end
    end
end)

task.spawn(function()
    while true do
        task.wait(0.2)
        if CommF then
            if State.autoStatsMelee then pcall(function() CommF:InvokeServer("AddPoint", "Melee", 3) end) end
            if State.autoStatsDefense then pcall(function() CommF:InvokeServer("AddPoint", "Defense", 3) end) end
            if State.autoStatsSword then pcall(function() CommF:InvokeServer("AddPoint", "Sword", 3) end) end
            if State.autoStatsFruit then pcall(function() CommF:InvokeServer("AddPoint", "Demon Fruit", 3) end) end
        end
    end
end)

task.spawn(function()
    while true do
        task.wait(0.01)
        if State.autoFarm and isAlive() then
            if Humanoid.Sit then Humanoid.Sit = false end
            
            local mainGui = LocalPlayer:FindFirstChild("PlayerGui") and LocalPlayer.PlayerGui:FindFirstChild("Main")
            local questFrame = mainGui and mainGui:FindFirstChild("Quest")
            local hasQuest = questFrame and questFrame.Visible

            if State.autoQuest and not hasQuest and CommF then
                local questNpcRoot = getGuideNPC()
                if questNpcRoot then
                    RootPart.Velocity = Vector3.zero
                    RootPart.CFrame = questNpcRoot.CFrame * CFrame.new(0, 2, 3)
                    task.wait(0.3)
                    pcall(function()
                        CommF:InvokeServer("StartQuest", "BanditQuest1", 1)
                    end)
                end
            else
                local target = getNearestEnemy()
                if target and getRoot(target) then
                    local targetRoot = getRoot(target)
                    RootPart.Velocity = Vector3.zero
                    RootPart.CFrame = targetRoot.CFrame * CFrame.new(0, State.farmDistance, 0) * CFrame.Angles(math.rad(-90), 0, 0)

                    if State.bringMob then
                        for _, mob in ipairs(Workspace:FindFirstChild("Enemies"):GetChildren()) do
                            if isValidNPC(mob) and mob ~= target then
                                local mobRoot = getRoot(mob)
                                if mobRoot and (mobRoot.Position - targetRoot.Position).Magnitude < 40 then
                                    mobRoot.CFrame = targetRoot.CFrame
                                    mobRoot.CanCollide = false
                                end
                            end
                        end
                    end
                end
            end
        end
    end
end)

task.spawn(function()
    while true do
        task.wait(1)
        if State.autoCollectFruit and isAlive() then
            for _, obj in ipairs(Workspace:GetChildren()) do
                if obj:IsA("Tool") or string.find(string.lower(obj.Name), "fruit") then
                    local handle = obj:FindFirstChild("Handle") or getRoot(obj)
                    if handle then
                        RootPart.CFrame = handle.CFrame
                        task.wait(0.2)
                    end
                end
            end
        end
    end
end)

connect(RunService.Stepped, function()
    if State.noClip and Character then
        for _, part in ipairs(Character:GetDescendants()) do
            if part:IsA("BasePart") then
                part.CanCollide = false
            end
        end
    end
end)

local Fly = { velocity = nil, gyro = nil, connection = nil }

local function destroyFly()
    if Fly.connection then Fly.connection:Disconnect() Fly.connection = nil end
    if Fly.velocity then Fly.velocity:Destroy() Fly.velocity = nil end
    if Fly.gyro then Fly.gyro:Destroy() Fly.gyro = nil end
end

local function setFly(enabled)
    State.fly = enabled
    destroyFly()
    if not enabled or not isAlive() then return end

    local v = Instance.new("BodyVelocity")
    v.MaxForce = Vector3.new(math.huge, math.huge, math.huge)
    v.Velocity = Vector3.zero
    v.Parent = RootPart
    Fly.velocity = v

    local g = Instance.new("BodyGyro")
    g.MaxTorque = Vector3.new(math.huge, math.huge, math.huge)
    g.P = 9000
    g.CFrame = RootPart.CFrame
    g.Parent = RootPart
    Fly.gyro = g

    Fly.connection = connect(RunService.RenderStepped, function()
        if not State.fly or not isAlive() then destroyFly() return end
        local cam = Workspace.CurrentCamera
        if not cam then return end

        local moveDir = Vector3.zero
        local dir = Humanoid.MoveDirection
        if dir.Magnitude > 0 then
            moveDir = (cam.CFrame.RightVector * dir.X + cam.CFrame.LookVector * dir.Z).Unit
        end

        v.Velocity = moveDir * State.flySpeed
        g.CFrame = CFrame.lookAt(RootPart.Position, RootPart.Position + cam.CFrame.LookVector)
    end)
end

local ESP_FOLDER_NAME = "AXIMON_ESP"

local function createESP(player)
    if player == LocalPlayer or not player.Character then return end
    local head = player.Character:FindFirstChild("Head")
    if not head then return end

    local folder = player.Character:FindFirstChild(ESP_FOLDER_NAME) or Instance.new("Folder")
    folder.Name = ESP_FOLDER_NAME
    folder.Parent = player.Character

    if folder:FindFirstChild("NameTag") then return end

    local billboard = Instance.new("BillboardGui")
    billboard.Name = "NameTag"
    billboard.Adornee = head
    billboard.Size = UDim2.fromOffset(160, 32)
    billboard.StudsOffset = Vector3.new(0, 2.8, 0)
    billboard.AlwaysOnTop = true
    billboard.Parent = folder

    local label = Instance.new("TextLabel")
    label.Size = UDim2.fromScale(1, 1)
    label.BackgroundTransparency = 1
    label.TextColor3 = Color3.fromRGB(0, 255, 170)
    label.Font = Enum.Font.GothamBold
    label.TextScaled = true
    label.Parent = billboard

    task.spawn(function()
        while folder.Parent and player.Character and RootPart do
            local pRoot = getRoot(player.Character)
            if pRoot then
                local dist = math.floor((RootPart.Position - pRoot.Position).Magnitude)
                label.Text = player.DisplayName .. " [" .. tostring(dist) .. "m]"
            end
            task.wait(0.2)
        end
    end)
end

local function refreshESP()
    for _, player in ipairs(Players:GetPlayers()) do
        if player ~= LocalPlayer then
            if State.esp then
                createESP(player)
            elseif player.Character and player.Character:FindFirstChild(ESP_FOLDER_NAME) then
                player.Character[ESP_FOLDER_NAME]:Destroy()
            end
        end
    end
end

local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "AXIMON_V0_2_UI"
ScreenGui.ResetOnSpawn = false
ScreenGui.Parent = ParentGui

local ToggleBtn = Instance.new("TextButton")
ToggleBtn.Size = UDim2.fromOffset(45, 45)
ToggleBtn.Position = UDim2.new(0.02, 0, 0.15, 0)
ToggleBtn.BackgroundColor3 = Color3.fromRGB(10, 12, 16)
ToggleBtn.Text = "AX"
ToggleBtn.TextColor3 = Color3.fromRGB(0, 255, 170)
ToggleBtn.Font = Enum.Font.GothamBold
ToggleBtn.TextSize = 15
ToggleBtn.Parent = ScreenGui
Instance.new("UICorner", ToggleBtn).CornerRadius = UDim.new(1, 0)

local ToggleStroke = Instance.new("UIStroke")
ToggleStroke.Color = Color3.fromRGB(0, 255, 170)
ToggleStroke.Thickness = 1.5
ToggleStroke.Parent = ToggleBtn

local MainFrame = Instance.new("Frame")
MainFrame.Size = UDim2.new(0.8, 0, 0, 260)
MainFrame.Position = UDim2.new(0.5, 0, 0.5, 0)
MainFrame.AnchorPoint = Vector2.new(0.5, 0.5)
MainFrame.BackgroundColor3 = Color3.fromRGB(10, 12, 16)
MainFrame.Visible = false
MainFrame.Parent = ScreenGui
Instance.new("UICorner", MainFrame).CornerRadius = UDim.new(0, 10)

local MainStroke = Instance.new("UIStroke")
MainStroke.Color = Color3.fromRGB(30, 35, 45)
MainStroke.Thickness = 1.2
MainStroke.Parent = MainFrame

local Header = Instance.new("Frame")
Header.Size = UDim2.new(1, 0, 0, 35)
Header.BackgroundColor3 = Color3.fromRGB(16, 18, 24)
Header.Parent = MainFrame

local Title = Instance.new("TextLabel")
Title.Size = UDim2.new(1, -40, 1, 0)
Title.Position = UDim2.fromOffset(12, 0)
Title.Text = "AXIMON_V0.2 // BLOX FRUITS"
Title.TextColor3 = Color3.fromRGB(0, 255, 170)
Title.Font = Enum.Font.GothamBold
Title.TextSize = 11
Title.TextXAlignment = Enum.TextXAlignment.Left
Title.BackgroundTransparency = 1
Title.Parent = Header

local CloseBtn = Instance.new("TextButton")
CloseBtn.Size = UDim2.fromOffset(28, 28)
CloseBtn.Position = UDim2.new(1, -32, 0, 3)
CloseBtn.Text = "×"
CloseBtn.TextColor3 = Color3.fromRGB(255, 100, 100)
CloseBtn.Font = Enum.Font.GothamBold
CloseBtn.TextSize = 16
CloseBtn.BackgroundColor3 = Color3.fromRGB(28, 20, 24)
CloseBtn.Parent = Header
Instance.new("UICorner", CloseBtn).CornerRadius = UDim.new(0, 6)

local dragging = false
local dragStart
local startPosition

connect(Header.InputBegan, function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
        dragging = true
        dragStart = input.Position
        startPosition = MainFrame.Position
    end
end)

connect(Header.InputEnded, function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
        dragging = false
    end
end)

connect(UserInputService.InputChanged, function(input)
    if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
        local delta = input.Position - dragStart
        MainFrame.Position = UDim2.new(
            startPosition.X.Scale,
            startPosition.X.Offset + delta.X,
            startPosition.Y.Scale,
            startPosition.Y.Offset + delta.Y
        )
    end
end)

local Content = Instance.new("ScrollingFrame")
Content.Size = UDim2.new(1, -12, 1, -42)
Content.Position = UDim2.fromOffset(6, 38)
Content.BackgroundTransparency = 1
Content.CanvasSize = UDim2.new(0, 0, 0, 0)
Content.AutomaticCanvasSize = Enum.AutomaticSize.X
Content.Parent = MainFrame

local Layout = Instance.new("UIListLayout")
Layout.FillDirection = Enum.FillDirection.Horizontal
Layout.Padding = UDim.new(0, 6)
Layout.Parent = Content

local function createColumn(title)
    local col = Instance.new("Frame")
    col.Size = UDim2.new(0, 150, 1, -4)
    col.BackgroundColor3 = Color3.fromRGB(16, 18, 24)
    col.Parent = Content
    Instance.new("UICorner", col).CornerRadius = UDim.new(0, 8)

    local lbl = Instance.new("TextLabel")
    lbl.Size = UDim2.new(1, -10, 0, 24)
    lbl.Position = UDim2.fromOffset(5, 2)
    lbl.Text = title
    lbl.TextColor3 = Color3.fromRGB(0, 255, 170)
    lbl.Font = Enum.Font.GothamBold
    lbl.TextSize = 9
    lbl.BackgroundTransparency = 1
    lbl.Parent = col

    local scroll = Instance.new("ScrollingFrame")
    scroll.Size = UDim2.new(1, -6, 1, -28)
    scroll.Position = UDim2.fromOffset(3, 26)
    scroll.BackgroundTransparency = 1
    scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
    scroll.CanvasSize = UDim2.new(0, 0, 0, 0)
    scroll.Parent = col

    local list = Instance.new("UIListLayout")
    list.Padding = UDim.new(0, 4)
    list.Parent = scroll

    return scroll
end

local Col1 = createColumn("MAIN / FARM")
local Col2 = createColumn("AUTO STATS")
local Col3 = createColumn("MISC / ESP")

local function addToggle(column, text, key, callback)
    local btn = Instance.new("TextButton")
    btn.Size = UDim2.new(1, 0, 0, 26)
    btn.Font = Enum.Font.GothamSemibold
    btn.TextSize = 8
    btn.Parent = column
    Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 6)

    local function render()
        if State[key] then
            btn.Text = "●  " .. text .. "  [ON]"
            btn.TextColor3 = Color3.fromRGB(0, 255, 170)
            btn.BackgroundColor3 = Color3.fromRGB(20, 45, 38)
        else
            btn.Text = "○  " .. text .. "  [OFF]"
            btn.TextColor3 = Color3.fromRGB(150, 150, 150)
            btn.BackgroundColor3 = Color3.fromRGB(22, 26, 34)
        end
    end

    render()

    connect(btn.Activated, function()
        State[key] = not State[key]
        render()
        if callback then pcall(callback, State[key]) end
    end)
end

addToggle(Col1, "Auto Farm Level", "autoFarm")
addToggle(Col1, "Auto Take Quest", "autoQuest")
addToggle(Col1, "Fast Attack", "fastAttack")
addToggle(Col1, "Bring Mob", "bringMob")

addToggle(Col2, "Auto Stat Melee", "autoStatsMelee")
addToggle(Col2, "Auto Stat Defense", "autoStatsDefense")
addToggle(Col2, "Auto Stat Sword", "autoStatsSword")
addToggle(Col2, "Auto Stat Fruit", "autoStatsFruit")

addToggle(Col3, "Player ESP Distance", "esp", refreshESP)
addToggle(Col3, "AXIMON Fly", "fly", setFly)
addToggle(Col3, "No Clip", "noClip")
addToggle(Col3, "Collect Fruits", "autoCollectFruit")

connect(CloseBtn.Activated, function() MainFrame.Visible = false end)
connect(ToggleBtn.Activated, function() MainFrame.Visible = not MainFrame.Visible end)
