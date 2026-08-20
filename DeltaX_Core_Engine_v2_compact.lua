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
ScreenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
ScreenGui.Parent = ParentGui

--// Compact UI theme
local ACCENT = Color3.fromRGB(0, 255, 170)
local BG = Color3.fromRGB(12, 14, 19)
local PANEL = Color3.fromRGB(18, 21, 28)
local BUTTON = Color3.fromRGB(24, 28, 36)
local TEXT = Color3.fromRGB(224, 230, 238)
local MUTED = Color3.fromRGB(145, 154, 168)

local ToggleBtn = Instance.new("TextButton")
ToggleBtn.Name = "MobileToggleBtn"
ToggleBtn.Size = UDim2.fromOffset(42, 42)
ToggleBtn.Position = UDim2.new(0.025, 0, 0.14, 0)
ToggleBtn.BackgroundColor3 = BG
ToggleBtn.Text = "DX"
ToggleBtn.TextColor3 = ACCENT
ToggleBtn.TextSize = 13
ToggleBtn.Font = Enum.Font.GothamBold
ToggleBtn.AutoButtonColor = false
ToggleBtn.Parent = ScreenGui
Instance.new("UICorner", ToggleBtn).CornerRadius = UDim.new(1, 0)

local toggleStroke = Instance.new("UIStroke")
toggleStroke.Color = ACCENT
toggleStroke.Thickness = 1.5
toggleStroke.Transparency = 0.15
toggleStroke.Parent = ToggleBtn

local toggleGradient = Instance.new("UIGradient")
toggleGradient.Rotation = 90
toggleGradient.Color = ColorSequence.new({
    ColorSequenceKeypoint.new(0, Color3.fromRGB(25, 31, 40)),
    ColorSequenceKeypoint.new(1, Color3.fromRGB(9, 12, 17))
})
toggleGradient.Parent = ToggleBtn

local MainFrame = Instance.new("Frame")
MainFrame.Name = "MainFrame"
-- Smaller than the previous 92%-wide layout, while remaining usable on phones.
MainFrame.Size = UDim2.new(0.78, 0, 0, 244)
MainFrame.Position = UDim2.new(0.5, 0, 0.5, 0)
MainFrame.AnchorPoint = Vector2.new(0.5, 0.5)
MainFrame.BackgroundColor3 = BG
MainFrame.BorderSizePixel = 0
MainFrame.ClipsDescendants = true
MainFrame.Parent = ScreenGui
Instance.new("UICorner", MainFrame).CornerRadius = UDim.new(0, 12)

local MainStroke = Instance.new("UIStroke")
MainStroke.Color = Color3.fromRGB(45, 55, 65)
MainStroke.Thickness = 1.2
MainStroke.Transparency = 0.15
MainStroke.Parent = MainFrame

local MainGradient = Instance.new("UIGradient")
MainGradient.Rotation = 90
MainGradient.Color = ColorSequence.new({
    ColorSequenceKeypoint.new(0, Color3.fromRGB(19, 23, 30)),
    ColorSequenceKeypoint.new(1, Color3.fromRGB(10, 13, 18))
})
MainGradient.Parent = MainFrame

local Header = Instance.new("Frame")
Header.Size = UDim2.new(1, 0, 0, 34)
Header.BackgroundColor3 = PANEL
Header.BorderSizePixel = 0
Header.Parent = MainFrame

local HeaderAccent = Instance.new("Frame")
HeaderAccent.Size = UDim2.new(0, 3, 1, -10)
HeaderAccent.Position = UDim2.fromOffset(7, 5)
HeaderAccent.BackgroundColor3 = ACCENT
HeaderAccent.BorderSizePixel = 0
HeaderAccent.Parent = Header
Instance.new("UICorner", HeaderAccent).CornerRadius = UDim.new(1, 0)

local Title = Instance.new("TextLabel")
Title.Size = UDim2.new(1, -70, 1, 0)
Title.Position = UDim2.fromOffset(16, 0)
Title.BackgroundTransparency = 1
Title.Text = "DELTAX  //  CORE v2"
Title.TextColor3 = TEXT
Title.TextXAlignment = Enum.TextXAlignment.Left
Title.Font = Enum.Font.GothamBold
Title.TextSize = 11
Title.Parent = Header

local Status = Instance.new("TextLabel")
Status.Size = UDim2.fromOffset(45, 20)
Status.Position = UDim2.new(1, -78, 0, 7)
Status.BackgroundTransparency = 1
Status.Text = "● LIVE"
Status.TextColor3 = ACCENT
Status.TextXAlignment = Enum.TextXAlignment.Right
Status.Font = Enum.Font.GothamBold
Status.TextSize = 8
Status.Parent = Header

local CloseBtn = Instance.new("TextButton")
CloseBtn.Size = UDim2.fromOffset(28, 28)
CloseBtn.Position = UDim2.new(1, -32, 0, 3)
CloseBtn.BackgroundColor3 = Color3.fromRGB(30, 24, 28)
CloseBtn.Text = "×"
CloseBtn.TextColor3 = Color3.fromRGB(255, 105, 105)
CloseBtn.TextSize = 16
CloseBtn.Font = Enum.Font.GothamBold
CloseBtn.AutoButtonColor = false
CloseBtn.Parent = Header
Instance.new("UICorner", CloseBtn).CornerRadius = UDim.new(0, 7)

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
Content.Name = "Content"
Content.Size = UDim2.new(1, -12, 1, -40)
Content.Position = UDim2.fromOffset(6, 38)
Content.BackgroundTransparency = 1
Content.BorderSizePixel = 0
Content.ScrollBarThickness = 3
Content.ScrollBarImageColor3 = ACCENT
Content.ScrollBarImageTransparency = 0.45
Content.ScrollingDirection = Enum.ScrollingDirection.X
Content.AutomaticCanvasSize = Enum.AutomaticSize.X
Content.CanvasSize = UDim2.new(0, 0, 0, 0)
Content.Parent = MainFrame

local HorizontalLayout = Instance.new("UIListLayout")
HorizontalLayout.FillDirection = Enum.FillDirection.Horizontal
HorizontalLayout.SortOrder = Enum.SortOrder.LayoutOrder
HorizontalLayout.Padding = UDim.new(0, 6)
HorizontalLayout.Parent = Content

local function createColumn(title)
    local column = Instance.new("Frame")
    column.Size = UDim2.new(0, 154, 1, -4)
    column.BackgroundColor3 = PANEL
    column.BorderSizePixel = 0
    column.Parent = Content
    Instance.new("UICorner", column).CornerRadius = UDim.new(0, 9)

    local stroke = Instance.new("UIStroke")
    stroke.Color = Color3.fromRGB(42, 49, 59)
    stroke.Thickness = 1
    stroke.Transparency = 0.35
    stroke.Parent = column

    local label = Instance.new("TextLabel")
    label.Size = UDim2.new(1, -12, 0, 24)
    label.Position = UDim2.fromOffset(6, 2)
    label.BackgroundTransparency = 1
    label.Text = title
    label.TextColor3 = ACCENT
    label.TextXAlignment = Enum.TextXAlignment.Left
    label.Font = Enum.Font.GothamBold
    label.TextSize = 8
    label.Parent = column

    local line = Instance.new("Frame")
    line.Size = UDim2.new(1, -12, 0, 1)
    line.Position = UDim2.fromOffset(6, 25)
    line.BackgroundColor3 = Color3.fromRGB(44, 55, 62)
    line.BorderSizePixel = 0
    line.Parent = column

    local scroll = Instance.new("ScrollingFrame")
    scroll.Size = UDim2.new(1, -8, 1, -31)
    scroll.Position = UDim2.fromOffset(4, 28)
    scroll.BackgroundTransparency = 1
    scroll.BorderSizePixel = 0
    scroll.ScrollBarThickness = 2
    scroll.ScrollBarImageColor3 = ACCENT
    scroll.ScrollBarImageTransparency = 0.55
    scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
    scroll.CanvasSize = UDim2.new(0, 0, 0, 0)
    scroll.Parent = column

    local layout = Instance.new("UIListLayout")
    layout.SortOrder = Enum.SortOrder.LayoutOrder
    layout.Padding = UDim.new(0, 4)
    layout.Parent = scroll

    return scroll
end

local Col1 = createColumn("FARM  /  AUTO")
local Col2 = createColumn("COMBAT  /  WORLD")
local Col3 = createColumn("MOVEMENT  /  VISUAL")

local function styleButton(button)
    Instance.new("UICorner", button).CornerRadius = UDim.new(0, 6)

    local stroke = Instance.new("UIStroke")
    stroke.Color = Color3.fromRGB(48, 57, 68)
    stroke.Thickness = 1
    stroke.Transparency = 0.45
    stroke.Parent = button
end

local function addToggle(column, text, key, callback)
    local button = Instance.new("TextButton")
    button.Size = UDim2.new(1, 0, 0, 26)
    button.BackgroundColor3 = BUTTON
    button.TextColor3 = MUTED
    button.Font = Enum.Font.GothamSemibold
    button.TextSize = 8
    button.AutoButtonColor = false
    button.TextTruncate = Enum.TextTruncate.AtEnd
    button.Parent = column

    styleButton(button)

    local function render()
        if State[key] then
            button.Text = "●  " .. text .. "   ON"
            button.TextColor3 = ACCENT
            button.BackgroundColor3 = Color3.fromRGB(17, 43, 35)
        else
            button.Text = "○  " .. text .. "   OFF"
            button.TextColor3 = MUTED
            button.BackgroundColor3 = BUTTON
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
    button.Size = UDim2.new(1, 0, 0, 26)
    button.BackgroundColor3 = Color3.fromRGB(27, 32, 41)
    button.Text = "›  " .. text
    button.TextColor3 = TEXT
    button.Font = Enum.Font.GothamSemibold
    button.TextSize = 8
    button.TextTruncate = Enum.TextTruncate.AtEnd
    button.AutoButtonColor = false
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

addToggle(Col1, "Auto Farm", "autoFarm")
addToggle(Col1, "Auto Collect", "autoCollect")
addToggle(Col1, "Auto Race", "autoRace")
addToggle(Col1, "Fruit Sniper", "autoFruitSniper")

addToggle(Col2, "Auto Boss", "autoBoss")
addToggle(Col2, "Sea Beast", "autoSeaBeast")
addToggle(Col2, "Auto Raid", "autoRaid")
addToggle(Col2, "Auto Bounty", "autoBounty")
addToggle(Col2, "New World", "autoNewWorld")

addToggle(Col3, "Player ESP", "esp", function()
    refreshESP()
end)

addToggle(Col3, "Delta Fly", "fly", setFly)
addToggle(Col3, "No Clip", "noClip")
addToggle(Col3, "God Mode", "godMode", setGodMode)

addButton(Col3, "TP Nearest NPC", function()
    if not isAlive() then return end
    local target = getNearestNPC(2000)
    if target then
        teleportAbove(target, 5)
    end
end)

addButton(Col3, "TP Boss", function()
    if not isAlive() then return end
    local boss = findBoss()
    if boss then
        teleportAbove(boss, 8)
    end
end)

addButton(Col3, "Scan Replicated API", function()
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

MainFrame.Visible = false
