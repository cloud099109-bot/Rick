--[[
    AXION_V0.1
    Modular Roblox Lua framework
    Intended for experiences you own/control.
]]

local AXION = {
    VERSION = "0.1.0",
    NAME = "AXION",
    State = {
        MenuVisible = false,
        ESP = false,
        Fly = false,
        NoClip = false,
        Debug = false,
    },
    Connections = {},
    Components = {},
}

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local LocalPlayer = Players.LocalPlayer

function AXION:Connect(signal, callback)
    local connection = signal:Connect(callback)
    table.insert(self.Connections, connection)
    return connection
end

function AXION:DisconnectAll()
    for _, connection in ipairs(self.Connections) do
        if connection and connection.Connected then
            connection:Disconnect()
        end
    end
    table.clear(self.Connections)
end

function AXION:SetState(key, value)
    if self.State[key] == value then return end
    self.State[key] = value
    local callback = self.StateCallbacks and self.StateCallbacks[key]
    if callback then task.spawn(callback, value) end
end

function AXION:Shutdown()
    self.State.MenuVisible = false
    self.State.ESP = false
    self.State.Fly = false
    self.State.NoClip = false
    self:DisconnectAll()
    if self.Components.ScreenGui then
        self.Components.ScreenGui:Destroy()
    end
    table.clear(self.Components)
end

AXION.StateCallbacks = {}

local function create(className, properties, parent)
    local object = Instance.new(className)
    for property, value in pairs(properties or {}) do
        object[property] = value
    end
    object.Parent = parent
    return object
end

local function corner(parent, radius)
    local c = Instance.new("UICorner")
    c.CornerRadius = UDim.new(0, radius or 6)
    c.Parent = parent
    return c
end

local function stroke(parent, transparency)
    local s = Instance.new("UIStroke")
    s.Transparency = transparency or 0.5
    s.Parent = parent
    return s
end

local playerGui = LocalPlayer:WaitForChild("PlayerGui")
local existing = playerGui:FindFirstChild("AXION_V0_1")
if existing then existing:Destroy() end

local ScreenGui = create("ScreenGui", {
    Name = "AXION_V0_1",
    ResetOnSpawn = false,
    IgnoreGuiInset = true,
}, playerGui)

AXION.Components.ScreenGui = ScreenGui

local Toggle = create("TextButton", {
    Name = "Toggle",
    Size = UDim2.fromOffset(52, 52),
    Position = UDim2.new(0, 18, 0.5, -26),
    BackgroundColor3 = Color3.fromRGB(15, 18, 24),
    Text = "AX",
    TextColor3 = Color3.fromRGB(0, 255, 170),
    Font = Enum.Font.GothamBold,
    TextSize = 16,
    AutoButtonColor = false,
}, ScreenGui)
corner(Toggle, 26)
stroke(Toggle, 0.35)

local Window = create("Frame", {
    Name = "Window",
    Size = UDim2.fromOffset(620, 380),
    Position = UDim2.new(0.5, -310, 0.5, -190),
    BackgroundColor3 = Color3.fromRGB(11, 14, 20),
    Visible = false,
}, ScreenGui)
corner(Window, 10)
stroke(Window, 0.25)
AXION.Components.Window = Window

local Header = create("Frame", {
    Size = UDim2.new(1, 0, 0, 48),
    BackgroundColor3 = Color3.fromRGB(18, 22, 30),
    BorderSizePixel = 0,
}, Window)
corner(Header, 10)

create("TextLabel", {
    Size = UDim2.new(1, -120, 1, 0),
    Position = UDim2.fromOffset(16, 0),
    BackgroundTransparency = 1,
    Text = "AXION_V0.1",
    TextColor3 = Color3.fromRGB(0, 255, 170),
    Font = Enum.Font.GothamBold,
    TextSize = 15,
    TextXAlignment = Enum.TextXAlignment.Left,
}, Header)

create("TextLabel", {
    Size = UDim2.fromOffset(100, 20),
    Position = UDim2.new(1, -110, 0, 14),
    BackgroundTransparency = 1,
    Text = "CORE 0.1.0",
    TextColor3 = Color3.fromRGB(110, 120, 135),
    Font = Enum.Font.GothamMedium,
    TextSize = 9,
    TextXAlignment = Enum.TextXAlignment.Right,
}, Header)

local Content = create("ScrollingFrame", {
    Name = "Content",
    Size = UDim2.new(1, -20, 1, -68),
    Position = UDim2.fromOffset(10, 58),
    BackgroundTransparency = 1,
    BorderSizePixel = 0,
    CanvasSize = UDim2.new(),
    AutomaticCanvasSize = Enum.AutomaticSize.Y,
    ScrollBarThickness = 4,
}, Window)

create("UIGridLayout", {
    CellSize = UDim2.fromOffset(190, 145),
    CellPadding = UDim2.fromOffset(8, 8),
    SortOrder = Enum.SortOrder.LayoutOrder,
}, Content)

local function createCard(title)
    local card = create("Frame", {
        BackgroundColor3 = Color3.fromRGB(18, 22, 30),
        BorderSizePixel = 0,
    }, Content)
    corner(card, 8)

    create("TextLabel", {
        Size = UDim2.new(1, -16, 0, 28),
        Position = UDim2.fromOffset(8, 4),
        BackgroundTransparency = 1,
        Text = title,
        TextColor3 = Color3.fromRGB(0, 255, 170),
        Font = Enum.Font.GothamBold,
        TextSize = 10,
        TextXAlignment = Enum.TextXAlignment.Left,
    }, card)

    local list = create("Frame", {
        Size = UDim2.new(1, -12, 1, -38),
        Position = UDim2.fromOffset(6, 34),
        BackgroundTransparency = 1,
    }, card)

    create("UIListLayout", {
        Padding = UDim.new(0, 5),
        SortOrder = Enum.SortOrder.LayoutOrder,
    }, list)

    return list
end

local function createToggle(parent, text, stateKey, callback)
    local button = create("TextButton", {
        Size = UDim2.new(1, 0, 0, 27),
        BackgroundColor3 = Color3.fromRGB(25, 29, 38),
        Text = "",
        AutoButtonColor = false,
        Font = Enum.Font.GothamSemibold,
        TextSize = 9,
    }, parent)
    corner(button, 5)

    local function render()
        local enabled = AXION.State[stateKey]
        button.Text = (enabled and "●  " or "○  ") .. text .. (enabled and "  [ON]" or "  [OFF]")
        button.TextColor3 = enabled
            and Color3.fromRGB(0, 255, 170)
            or Color3.fromRGB(145, 150, 160)
        button.BackgroundColor3 = enabled
            and Color3.fromRGB(20, 45, 38)
            or Color3.fromRGB(25, 29, 38)
    end

    render()

    AXION:Connect(button.Activated, function()
        local newValue = not AXION.State[stateKey]
        AXION:SetState(stateKey, newValue)
        render()
        if callback then task.spawn(callback, newValue) end
    end)

    return button
end

local PlayerTools = createCard("PLAYER")
createToggle(PlayerTools, "Player ESP", "ESP")
createToggle(PlayerTools, "Flight", "Fly")
createToggle(PlayerTools, "No Collision", "NoClip")

local Interface = createCard("INTERFACE")
createToggle(Interface, "Debug Mode", "Debug", function(enabled)
    print("[AXION] Debug:", enabled)
end)

local System = createCard("SYSTEM")
local Status = create("TextLabel", {
    Size = UDim2.new(1, 0, 0, 27),
    BackgroundColor3 = Color3.fromRGB(25, 29, 38),
    Text = "●  AXION CORE ONLINE",
    TextColor3 = Color3.fromRGB(0, 255, 170),
    Font = Enum.Font.GothamSemibold,
    TextSize = 9,
}, System)
corner(Status, 5)

local dragging, dragStart, startPosition = false, nil, nil

AXION:Connect(Header.InputBegan, function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1
        or input.UserInputType == Enum.UserInputType.Touch then
        dragging = true
        dragStart = input.Position
        startPosition = Window.Position
    end
end)

AXION:Connect(Header.InputEnded, function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1
        or input.UserInputType == Enum.UserInputType.Touch then
        dragging = false
    end
end)

AXION:Connect(UserInputService.InputChanged, function(input)
    if not dragging then return end
    if input.UserInputType ~= Enum.UserInputType.MouseMovement
        and input.UserInputType ~= Enum.UserInputType.Touch then return end

    local delta = input.Position - dragStart
    Window.Position = UDim2.new(
        startPosition.X.Scale,
        startPosition.X.Offset + delta.X,
        startPosition.Y.Scale,
        startPosition.Y.Offset + delta.Y
    )
end)

AXION:Connect(Toggle.Activated, function()
    AXION:SetState("MenuVisible", not AXION.State.MenuVisible)
    Window.Visible = AXION.State.MenuVisible
end)

local NoClipConnection

AXION.StateCallbacks.NoClip = function(enabled)
    if NoClipConnection then
        NoClipConnection:Disconnect()
        NoClipConnection = nil
    end

    if not enabled then return end

    NoClipConnection = RunService.Stepped:Connect(function()
        local character = LocalPlayer.Character
        if not character then return end

        for _, object in ipairs(character:GetDescendants()) do
            if object:IsA("BasePart") then
                object.CanCollide = false
            end
        end
    end)
end

AXION:Connect(LocalPlayer.CharacterAdded, function(character)
    local humanoid = character:WaitForChild("Humanoid", 10)
    local root = character:WaitForChild("HumanoidRootPart", 10)

    if humanoid and root and AXION.State.Debug then
        print("[AXION] Character initialized")
    end
end)

print(string.format("[%s] %s initialized successfully.", AXION.NAME, AXION.VERSION))

return AXION
