--[[
====================================================================
    DELTAX CORE ENGINE v2
    Stable Local Controller / UI / Movement Framework
====================================================================
]]

local Players            = game:GetService("Players")
local Workspace          = game:GetService("Workspace")
local RunService         = game:GetService("RunService")
local UserInputService   = game:GetService("UserInputService")
local CoreGui            = game:GetService("CoreGui")

local LocalPlayer = Players.LocalPlayer

local function getGuiParent()
    if type(gethui) == "function" then
        local ok, result = pcall(gethui)
        if ok and result then return result end
    end
    return LocalPlayer:WaitForChild("PlayerGui")
end

local ParentGui = getGuiParent()

local OLD_GUI = ParentGui:FindFirstChild("DeltaX_Bundle_Menu")
if OLD_GUI then OLD_GUI:Destroy() end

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
    flySpeed = 70,
    running = true
}

local Connections = {}

local function connect(signal, callback)
    local c = signal:Connect(callback)
    table.insert(Connections, c)
    return c
end

local function disconnect(c)
    if c then pcall(function() c:Disconnect() end) end
end

local function disconnectAll()
    for _, c in ipairs(Connections) do disconnect(c) end
    table.clear(Connections)
end

local Character, Humanoid, RootPart

local function refreshCharacter(char)
    Character = char
    if not char then
        Humanoid, RootPart = nil, nil
        return
    end

    Humanoid = char:FindFirstChildOfClass("Humanoid")
        or char:WaitForChild("Humanoid", 5)

    RootPart = char:FindFirstChild("HumanoidRootPart")
        or char:WaitForChild("HumanoidRootPart", 5)
end

refreshCharacter(LocalPlayer.Character)

connect(LocalPlayer.CharacterAdded, function(char)
    refreshCharacter(char)
end)

connect(LocalPlayer.CharacterRemoving, function()
    Character, Humanoid, RootPart = nil, nil, nil
end)

local function isAlive()
    return Character
        and RootPart
        and Humanoid
        and Humanoid.Health > 0
end

local function findFirstByName(name, parent)
    parent = parent or Workspace
    for _, obj in ipairs(parent:GetDescendants()) do
        if obj.Name == name then return obj end
    end
end

local function findByPartialName(name, parent)
    parent = parent or Workspace
    name = string.lower(name)

    for _, obj in ipairs(parent:GetDescendants()) do
        if string.find(string.lower(obj.Name), name, 1, true) then
            return obj
        end
    end
end

local function getRoot(model)
    if not model then return nil end
    if model:IsA("BasePart") then return model end

    return model:FindFirstChild("HumanoidRootPart")
        or model.PrimaryPart
        or model:FindFirstChildWhichIsA("BasePart")
end

local function teleportToCFrame(cf)
    if not RootPart or typeof(cf) ~= "CFrame" then return false end

    return pcall(function()
        RootPart.CFrame = cf
    end)
end

local function teleportToPosition(position)
    if typeof(position) ~= "Vector3" then return false end
    return teleportToCFrame(CFrame.new(position))
end

local function teleportAbove(target, height)
    local root = getRoot(target)
    if not root then return false end

    return teleportToPosition(
        root.Position + Vector3.new(0, height or 5, 0)
    )
end

local function distanceTo(position)
    if not RootPart then return math.huge end
    return (RootPart.Position - position).Magnitude
end

local function isPlayerCharacter(model)
    if not model then return false end

    for _, player in ipairs(Players:GetPlayers()) do
        if player.Character == model then
            return true
        end
    end

    return false
end

local function isValidNPC(model)
    if not model:IsA("Model") then return false end
    if model == Character then return false end
    if isPlayerCharacter(model) then return false end

    local humanoid = model:FindFirstChildOfClass("Humanoid")
    local root = getRoot(model)

    return humanoid
        and root
        and humanoid.Health > 0
end

local function getNearestNPC(maxDistance)
    if not RootPart then return nil end

    local nearest
    local nearestDistance = maxDistance or math.huge

    for _, obj in ipairs(Workspace:GetDescendants()) do
        if isValidNPC(obj) then
            local root = getRoot(obj)

            if root then
                local distance = distanceTo(root.Position)

                if distance < nearestDistance then
                    nearestDistance = distance
                    nearest = obj
                end
            end
        end
    end

    return nearest, nearestDistance
end

local function getRemote(name)
    local replicated = game:GetService("ReplicatedStorage")
    local obj = replicated:FindFirstChild(name, true)

    if obj and (
        obj:IsA("RemoteEvent")
        or obj:IsA("RemoteFunction")
    ) then
        return obj
    end
end

local function fireRemote(remote, ...)
    if not remote or not remote:IsA("RemoteEvent") then
        return false, "Invalid RemoteEvent"
    end

    local args = table.pack(...)

    return pcall(function()
        remote:FireServer(table.unpack(args, 1, args.n))
    end)
end

local Fly = {
    velocity = nil,
    gyro = nil,
    connection = nil
}

local function destroyFly()
    if Fly.connection then
        disconnect(Fly.connection)
        Fly.connection = nil
    end

    if Fly.velocity then
        Fly.velocity:Destroy()
        Fly.velocity = nil
    end

    if Fly.gyro then
        Fly.gyro:Destroy()
        Fly.gyro = nil
    end
end

local function enableFly()
    destroyFly()

    if not isAlive() then return false end

    local velocity = Instance.new("BodyVelocity")
    velocity.Name = "DeltaX_FlyVelocity"
    velocity.MaxForce = Vector3.new(math.huge, math.huge, math.huge)
    velocity.Velocity = Vector3.zero
    velocity.Parent = RootPart

    local gyro = Instance.new("BodyGyro")
    gyro.Name = "DeltaX_FlyGyro"
    gyro.MaxTorque = Vector3.new(math.huge, math.huge, math.huge)
    gyro.P = 9000
    gyro.CFrame = RootPart.CFrame
    gyro.Parent = RootPart

    Fly.velocity = velocity
    Fly.gyro = gyro

    Fly.connection = RunService.RenderStepped:Connect(function()
        if not State.fly or not isAlive() then
            destroyFly()
            return
        end

        local camera = Workspace.CurrentCamera
        if not camera then return end

        local moveDirection = Vector3.zero
        local humanoidDirection = Humanoid.MoveDirection

        if humanoidDirection.Magnitude > 0 then
            moveDirection =
                camera.CFrame.RightVector * humanoidDirection.X
                + camera.CFrame.LookVector * humanoidDirection.Z

            if moveDirection.Magnitude > 0 then
                moveDirection = moveDirection.Unit
            end
        end

        velocity.Velocity = moveDirection * State.flySpeed

        gyro.CFrame = CFrame.lookAt(
            RootPart.Position,
            RootPart.Position + camera.CFrame.LookVector
        )
    end)

    return true
end

local function setFly(enabled)
    State.fly = enabled

    if enabled then
        enableFly()
    else
        destroyFly()
    end
end

connect(RunService.Stepped, function()
    if not State.noClip or not Character then return end

    for _, obj in ipairs(Character:GetDescendants()) do
        if obj:IsA("BasePart") then
            obj.CanCollide = false
        end
    end
end)

local ESP_FOLDER_NAME = "DeltaX_ESP"

local function removeESP(player)
    if not player.Character then return end

    local folder = player.Character:FindFirstChild(ESP_FOLDER_NAME)
    if folder then folder:Destroy() end
end

local function createESP(player)
    if player == LocalPlayer then return end

    local character = player.Character
    if not character then return end

    local head = character:FindFirstChild("Head")
    if not head then return end

    local folder = character:FindFirstChild(ESP_FOLDER_NAME)

    if not folder then
        folder = Instance.new("Folder")
        folder.Name = ESP_FOLDER_NAME
        folder.Parent = character
    end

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
    label.Text = player.DisplayName
    label.TextColor3 = Color3.fromRGB(0, 255, 170)
    label.TextStrokeTransparency = 0.4
    label.Font = Enum.Font.GothamBold
    label.TextScaled = true
    label.Parent = billboard
end

local function refreshESP()
    for _, player in ipairs(Players:GetPlayers()) do
        if player ~= LocalPlayer then
            if State.esp then
                createESP(player)
            else
                removeESP(player)
            end
        end
    end
end

for _, player in ipairs(Players:GetPlayers()) do
    if player ~= LocalPlayer then
        connect(player.CharacterAdded, function()
            if State.esp then
                task.wait(0.5)
                createESP(player)
            end
        end)
    end
end

connect(Players.PlayerAdded, function(player)
    connect(player.CharacterAdded, function()
        if State.esp then
            task.wait(0.5)
            createESP(player)
        end
    end)
end)

local function setGodMode(enabled)
    State.godMode = enabled

    if enabled and Humanoid then
        Humanoid.MaxHealth = math.max(Humanoid.MaxHealth, 100)
        Humanoid.Health = Humanoid.MaxHealth
    end
end

local ActionLoops = {}

local function stopLoop(name)
    local token = ActionLoops[name]

    if token then
        token.running = false
        ActionLoops[name] = nil
    end
end

local function startLoop(name, interval, condition, callback)
    stopLoop(name)

    local token = { running = true }
    ActionLoops[name] = token

    task.spawn(function()
        while State.running and token.running do
            task.wait(interval)

            if token.running and condition() then
                local ok, err = pcall(callback)

                if not ok then
                    warn("[DeltaX]", name, "error:", err)
                end
            end
        end
    end)
end

local CurrentFarmTarget

startLoop(
    "AutoFarm",
    0.15,
    function()
        return State.autoFarm and isAlive()
    end,
    function()
        if not CurrentFarmTarget
            or not isValidNPC(CurrentFarmTarget)
        then
            CurrentFarmTarget = getNearestNPC(600)
        end

        if not CurrentFarmTarget then return end

        if not getRoot(CurrentFarmTarget) then
            CurrentFarmTarget = nil
            return
        end

        teleportAbove(CurrentFarmTarget, 5)
    end
)

local BossNames = {
    "Boss",
    "SeaBeast",
    "Dragon",
    "Kraken"
}

local function findBoss()
    for _, name in ipairs(BossNames) do
        local obj = findByPartialName(name)

        if obj
            and getRoot(obj)
            and isValidNPC(obj)
        then
            return obj
        end
    end
end

startLoop(
    "AutoBoss",
    0.25,
    function()
        return State.autoBoss and isAlive()
    end,
    function()
        local boss = findBoss()
        if boss then
            teleportAbove(boss, 8)
        end
    end
)

local function getNearestPlayer(maxDistance)
    if not RootPart then return nil end

    local target
    local best = maxDistance or math.huge

    for _, player in ipairs(Players:GetPlayers()) do
        if player ~= LocalPlayer and player.Character then
            local root = player.Character:FindFirstChild("HumanoidRootPart")
            local humanoid = player.Character:FindFirstChildOfClass("Humanoid")

            if root and humanoid and humanoid.Health > 0 then
                local distance = distanceTo(root.Position)

                if distance < best then
                    best = distance
                    target = player
                end
            end
        end
    end

    return target
end

startLoop(
    "AutoBounty",
    0.3,
    function()
        return State.autoBounty and isAlive()
    end,
    function()
        local target = getNearestPlayer(1000)

        if not target or not target.Character then return end

        local root = target.Character:FindFirstChild("HumanoidRootPart")

        if root then
            teleportToPosition(
                root.Position + Vector3.new(0, 4, 0)
            )
        end
    end
)

local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "DeltaX_Bundle_Menu"
ScreenGui.ResetOnSpawn = false
ScreenGui.IgnoreGuiInset = true
ScreenGui.Parent = ParentGui

local ToggleBtn = Instance.new("TextButton")
ToggleBtn.Name = "MobileToggleBtn"
ToggleBtn.Size = UDim2.fromOffset(52, 52)
ToggleBtn.Position = UDim2.new(0.04, 0, 0.12, 0)
ToggleBtn.BackgroundColor3 = Color3.fromRGB(12, 12, 18)
ToggleBtn.Text = "⚡"
ToggleBtn.TextColor3 = Color3.fromRGB(0, 255, 170)
ToggleBtn.TextSize = 22
ToggleBtn.Parent = ScreenGui

Instance.new("UICorner", ToggleBtn).CornerRadius = UDim.new(1, 0)

local toggleStroke = Instance.new("UIStroke")
toggleStroke.Color = Color3.fromRGB(0, 255, 170)
toggleStroke.Thickness = 2
toggleStroke.Parent = ToggleBtn

local MainFrame = Instance.new("Frame")
MainFrame.Name = "MainFrame"
MainFrame.Size = UDim2.new(0.92, 0, 0, 290)
MainFrame.Position = UDim2.new(0.5, 0, 0.5, -145)
MainFrame.AnchorPoint = Vector2.new(0.5, 0.5)
MainFrame.BackgroundColor3 = Color3.fromRGB(16, 16, 22)
MainFrame.BorderSizePixel = 0
MainFrame.Parent = ScreenGui

Instance.new("UICorner", MainFrame).CornerRadius = UDim.new(0, 10)

local MainStroke = Instance.new("UIStroke")
MainStroke.Color = Color3.fromRGB(40, 40, 55)
MainStroke.Thickness = 1.5
MainStroke.Parent = MainFrame

local Header = Instance.new("Frame")
Header.Size = UDim2.new(1, 0, 0, 38)
Header.BackgroundColor3 = Color3.fromRGB(22, 22, 30)
Header.BorderSizePixel = 0
Header.Parent = MainFrame

local Title = Instance.new("TextLabel")
Title.Size = UDim2.new(1, -55, 1, 0)
Title.Position = UDim2.fromOffset(12, 0)
Title.BackgroundTransparency = 1
Title.Text = "DELTAX // CORE ENGINE v2"
Title.TextColor3 = Color3.fromRGB(230, 230, 245)
Title.TextXAlignment = Enum.TextXAlignment.Left
Title.Font = Enum.Font.GothamBold
Title.TextSize = 12
Title.Parent = Header

local CloseBtn = Instance.new("TextButton")
CloseBtn.Size = UDim2.fromOffset(36, 36)
CloseBtn.Position = UDim2.new(1, -38, 0, 1)
CloseBtn.BackgroundTransparency = 1
CloseBtn.Text = "✕"
CloseBtn.TextColor3 = Color3.fromRGB(255, 75, 75)
CloseBtn.TextSize = 15
CloseBtn.Font = Enum.Font.GothamBold
CloseBtn.Parent = Header

local dragging = false
local dragStart
local startPosition

local function updateDrag(input)
    if not dragging then return end

    local delta = input.Position - dragStart

    MainFrame.Position = UDim2.new(
        startPosition.X.Scale,
        startPosition.X.Offset + delta.X,
        startPosition.Y.Scale,
        startPosition.Y.Offset + delta.Y
    )
end

connect(Header.InputBegan, function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1
        or input.UserInputType == Enum.UserInputType.Touch
    then
        dragging = true
        dragStart = input.Position
        startPosition = MainFrame.Position
    end
end)

connect(Header.InputEnded, function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1
        or input.UserInputType == Enum.UserInputType.Touch
    then
        dragging = false
    end
end)

connect(UserInputService.InputChanged, function(input)
    if input.UserInputType == Enum.UserInputType.MouseMovement
        or input.UserInputType == Enum.UserInputType.Touch
    then
        updateDrag(input)
    end
end)

local Content = Instance.new("ScrollingFrame")
Content.Size = UDim2.new(1, -12, 1, -44)
Content.Position = UDim2.fromOffset(6, 41)
Content.BackgroundTransparency = 1
Content.BorderSizePixel = 0
Content.ScrollBarThickness = 4
Content.AutomaticCanvasSize = Enum.AutomaticSize.X
Content.CanvasSize = UDim2.new(0, 0, 0, 0)
Content.Parent = MainFrame

local HorizontalLayout = Instance.new("UIListLayout")
HorizontalLayout.FillDirection = Enum.FillDirection.Horizontal
HorizontalLayout.SortOrder = Enum.SortOrder.LayoutOrder
HorizontalLayout.Padding = UDim.new(0, 8)
HorizontalLayout.Parent = Content

local function createColumn(title)
    local column = Instance.new("Frame")
    column.Size = UDim2.new(0, 220, 1, -4)
    column.BackgroundColor3 = Color3.fromRGB(10, 10, 14)
    column.BorderSizePixel = 0
    column.Parent = Content

    Instance.new("UICorner", column).CornerRadius = UDim.new(0, 7)

    local label = Instance.new("TextLabel")
    label.Size = UDim2.new(1, 0, 0, 28)
    label.BackgroundTransparency = 1
    label.Text = title
    label.TextColor3 = Color3.fromRGB(0, 255, 170)
    label.Font = Enum.Font.GothamBold
    label.TextSize = 11
    label.Parent = column

    local scroll = Instance.new("ScrollingFrame")
    scroll.Size = UDim2.new(1, -8, 1, -31)
    scroll.Position = UDim2.fromOffset(4, 28)
    scroll.BackgroundTransparency = 1
    scroll.BorderSizePixel = 0
    scroll.ScrollBarThickness = 3
    scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
    scroll.CanvasSize = UDim2.new(0, 0, 0, 0)
    scroll.Parent = column

    local layout = Instance.new("UIListLayout")
    layout.SortOrder = Enum.SortOrder.LayoutOrder
    layout.Padding = UDim.new(0, 5)
    layout.Parent = scroll

    return scroll
end

local Col1 = createColumn("FARM & AUTOMATION")
local Col2 = createColumn("COMBAT & WORLD")
local Col3 = createColumn("MOVEMENT & VISUALS")

local function styleButton(button)
    Instance.new("UICorner", button).CornerRadius = UDim.new(0, 5)

    local stroke = Instance.new("UIStroke")
    stroke.Color = Color3.fromRGB(45, 45, 60)
    stroke.Thickness = 1
    stroke.Transparency = 0.4
    stroke.Parent = button
end

local function addToggle(column, text, key, callback)
    local button = Instance.new("TextButton")
    button.Size = UDim2.new(1, 0, 0, 32)
    button.BackgroundColor3 = Color3.fromRGB(22, 22, 30)
    button.TextColor3 = Color3.fromRGB(170, 170, 190)
    button.Font = Enum.Font.Gotham
    button.TextSize = 10
    button.AutoButtonColor = false
    button.Parent = column

    styleButton(button)

    local function render()
        if State[key] then
            button.Text = text .. " : ON"
            button.TextColor3 = Color3.fromRGB(0, 255, 170)
            button.BackgroundColor3 = Color3.fromRGB(18, 42, 34)
        else
            button.Text = text .. " : OFF"
            button.TextColor3 = Color3.fromRGB(170, 170, 190)
            button.BackgroundColor3 = Color3.fromRGB(22, 22, 30)
        end
    end

    render()

    connect(button.Activated, function()
        State[key] = not State[key]
        render()

        if callback then
            local ok, err = pcall(callback, State[key])

            if not ok then
                warn("[DeltaX] Callback error:", err)
            end
        end
    end)

    return button
end

local function addButton(column, text, callback)
    local button = Instance.new("TextButton")
    button.Size = UDim2.new(1, 0, 0, 32)
    button.BackgroundColor3 = Color3.fromRGB(28, 28, 40)
    button.Text = text
    button.TextColor3 = Color3.fromRGB(230, 230, 250)
    button.Font = Enum.Font.GothamSemibold
    button.TextSize = 10
    button.Parent = column

    styleButton(button)

    connect(button.Activated, function()
        if not callback then return end

        local ok, err = pcall(callback)

        if not ok then
            warn("[DeltaX] Button error:", err)
        end
    end)

    return button
end

addToggle(Col1, "🤖 Auto Farm", "autoFarm")
addToggle(Col1, "📦 Auto Collect", "autoCollect")
addToggle(Col1, "🏁 Auto Race", "autoRace")
addToggle(Col1, "🍎 Fruit Sniper", "autoFruitSniper")

addToggle(Col2, "👹 Auto Boss", "autoBoss")
addToggle(Col2, "🐉 Auto Sea Beast", "autoSeaBeast")
addToggle(Col2, "⚔️ Auto Raid", "autoRaid")
addToggle(Col2, "💰 Auto Bounty", "autoBounty")
addToggle(Col2, "🌍 Auto New World", "autoNewWorld")

addToggle(Col3, "👁️ Player ESP", "esp", function()
    refreshESP()
end)

addToggle(Col3, "✈️ Delta Fly", "fly", setFly)
addToggle(Col3, "🧱 No Clip", "noClip")
addToggle(Col3, "🛡️ God Mode", "godMode", setGodMode)

addButton(Col3, "📍 TP Nearest NPC", function()
    if not isAlive() then return end

    local target = getNearestNPC(2000)

    if target then
        teleportAbove(target, 5)
    end
end)

addButton(Col3, "📍 TP Boss", function()
    if not isAlive() then return end

    local boss = findBoss()

    if boss then
        teleportAbove(boss, 8)
    end
end)

addButton(Col3, "🔍 Scan Replicated API", function()
    local replicated = game:GetService("ReplicatedStorage")

    print("========== DELTAX API ==========")

    for _, obj in ipairs(replicated:GetDescendants()) do
        if obj:IsA("RemoteEvent")
            or obj:IsA("RemoteFunction")
        then
            print(obj.ClassName, obj:GetFullName())
        end
    end

    print("========== END API ==========")
end)

connect(CloseBtn.Activated, function()
    MainFrame.Visible = false
end)

connect(ToggleBtn.Activated, function()
    MainFrame.Visible = not MainFrame.Visible
end)

local function shutdown()
    if not State.running then return end

    State.running = false

    for name in pairs(ActionLoops) do
        stopLoop(name)
    end

    State.fly = false
    destroyFly()
    disconnectAll()

    if ScreenGui then
        ScreenGui:Destroy()
    end
end

_G.DeltaXShutdown = shutdown

print("[DeltaX] Core Engine v2 loaded.")
