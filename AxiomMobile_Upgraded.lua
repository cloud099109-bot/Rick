local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local RunService = game:GetService("RunService")

local Player = Players.LocalPlayer

local C = {
	Bg = Color3.fromRGB(12,14,20),
	Side = Color3.fromRGB(17,20,28),
	Head = Color3.fromRGB(20,23,32),
	Card = Color3.fromRGB(24,28,38),
	On = Color3.fromRGB(29,52,73),
	Text = Color3.fromRGB(235,238,245),
	Sub = Color3.fromRGB(130,138,153),
	Accent = Color3.fromRGB(70,160,255),
	AccentDark = Color3.fromRGB(35,70,100),
	Border = Color3.fromRGB(42,47,60)
}

local State = {
	Category = "Movement",
	Speed = false,
	HighJump = false,
	Fly = false,
	Noclip = false,
	PlayerESP = false,
	NPCESP = false,
	FixLag = false,
AutoPin = false,
PinnedUserId = nil,
AlwaysOnTop = true
}

local Settings = {
	Speed = 32,
	JumpPower = 85,
	FlySpeed = 50,
AutoPinDistance = 9999,
	PlayerName = true,
	PlayerDistance = true,
	PlayerHealth = false,
	NPCName = true,
	NPCDistance = true
}

local Character
local Humanoid
local Root
local FlyVelocity
local FlyConnection

local function Corner(obj,r)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0,r)
	c.Parent = obj
end

local function SetupCharacter(char)
	Character = char
	Humanoid = char:WaitForChild("Humanoid")
	Root = char:WaitForChild("HumanoidRootPart")

	Humanoid.UseJumpPower = true
	Humanoid.WalkSpeed = State.Speed and Settings.Speed or 16
	Humanoid.JumpPower = State.HighJump and Settings.JumpPower or 50

	if State.Fly then
		task.defer(function()
			if Root then
				if FlyVelocity then
					FlyVelocity:Destroy()
				end
				FlyVelocity = Instance.new("BodyVelocity")
				FlyVelocity.MaxForce = Vector3.new(math.huge,math.huge,math.huge)
				FlyVelocity.Velocity = Vector3.zero
				FlyVelocity.Parent = Root
			end
		end)
	end
end

if Player.Character then
	SetupCharacter(Player.Character)
end

Player.CharacterAdded:Connect(function(char)
	task.wait(.2)
	SetupCharacter(char)
end)

local function SetSpeed(enabled)
	State.Speed = enabled
	if Humanoid then
		Humanoid.WalkSpeed = enabled and Settings.Speed or 16
	end
end

local function SetJump(enabled)
	State.HighJump = enabled
	if Humanoid then
		Humanoid.UseJumpPower = true
		Humanoid.JumpPower = enabled and Settings.JumpPower or 50
	end
end

local function SetSpeedValue(value)
	Settings.Speed = math.clamp(value,16,100)
	if State.Speed and Humanoid then
		Humanoid.WalkSpeed = Settings.Speed
	end
end

local function SetJumpValue(value)
	Settings.JumpPower = math.clamp(value,50,200)
	if State.HighJump and Humanoid then
		Humanoid.JumpPower = Settings.JumpPower
	end
end

local function StopFly()
	if FlyConnection then
		FlyConnection:Disconnect()
		FlyConnection = nil
	end
	if FlyVelocity then
		FlyVelocity:Destroy()
		FlyVelocity = nil
	end
	if Root then
		Root.AssemblyLinearVelocity = Vector3.zero
	end
end

local function StartFly()
	StopFly()
	if not Root or not Humanoid then
		return
	end

	FlyVelocity = Instance.new("BodyVelocity")
	FlyVelocity.MaxForce = Vector3.new(math.huge,math.huge,math.huge)
	FlyVelocity.Velocity = Vector3.zero
	FlyVelocity.Parent = Root

	FlyConnection = RunService.RenderStepped:Connect(function()
		if not State.Fly or not Root or not Humanoid or not FlyVelocity then
			return
		end

		local direction = Humanoid.MoveDirection

		if direction.Magnitude > 0 then
			FlyVelocity.Velocity = direction.Unit * Settings.FlySpeed
		else
			FlyVelocity.Velocity = Vector3.zero
		end
	end)
end

local function SetFly(enabled)
	State.Fly = enabled
	if enabled then
		StartFly()
	else
		StopFly()
	end
end

local function SetFlySpeed(value)
	Settings.FlySpeed = math.clamp(value,20,150)
end

local function SetNoclip(enabled)
	State.Noclip = enabled
end

RunService.Stepped:Connect(function()
	if not State.Noclip or not Character then
		return
	end

	for _,obj in ipairs(Character:GetDescendants()) do
		if obj:IsA("BasePart") then
			obj.CanCollide = false
		end
	end
end)

local function RemovePlayerESP()
	for _,p in ipairs(Players:GetPlayers()) do
		if p.Character then
			local h = p.Character:FindFirstChild("AxiomHighlight")
			if h then
				h:Destroy()
			end

			local head = p.Character:FindFirstChild("Head")
			if head then
				local tag = head:FindFirstChild("AxiomTag")
				if tag then
					tag:Destroy()
				end
			end
		end
	end
end

local function UpdatePlayerESP()
	if not State.PlayerESP then
		RemovePlayerESP()
		return
	end

	for _,p in ipairs(Players:GetPlayers()) do
		if p ~= Player and p.Character then
			local char = p.Character
			local head = char:FindFirstChild("Head")

			local highlight = char:FindFirstChild("AxiomHighlight")

			if not highlight then
				highlight = Instance.new("Highlight")
				highlight.Name = "AxiomHighlight"
				highlight.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
				highlight.FillTransparency = .7
				highlight.Parent = char
			end

			if head then
				local tag = head:FindFirstChild("AxiomTag")

				if not tag then
					tag = Instance.new("BillboardGui")
					tag.Name = "AxiomTag"
					tag.Size = UDim2.fromOffset(190,50)
					tag.StudsOffset = Vector3.new(0,3,0)
					tag.AlwaysOnTop = true
					tag.Parent = head

					local text = Instance.new("TextLabel")
					text.Name = "Text"
					text.Size = UDim2.fromScale(1,1)
					text.BackgroundTransparency = 1
					text.TextColor3 = Color3.new(1,1,1)
					text.TextStrokeTransparency = .25
					text.TextSize = 11
					text.Font = Enum.Font.GothamBold
					text.Parent = tag
				end

				local text = tag.Text
				local data = {}

				if Settings.PlayerName then
					table.insert(data,p.DisplayName)
				end

				if Settings.PlayerDistance and Root then
					local otherRoot = char:FindFirstChild("HumanoidRootPart")
					if otherRoot then
						local distance = math.floor((otherRoot.Position - Root.Position).Magnitude)
						table.insert(data,distance.."m")
					end
				end

				if Settings.PlayerHealth then
					local hp = char:FindFirstChildOfClass("Humanoid")
					if hp then
						table.insert(data,math.floor(hp.Health).."/"..math.floor(hp.MaxHealth))
					end
				end

				text.Text = table.concat(data,"  •  ")
			end
		end
	end
end

local function RemoveNPCESP()
	for _,obj in ipairs(workspace:GetDescendants()) do
		if obj:IsA("Model") then
			local h = obj:FindFirstChild("AxiomNPCHighlight")
			if h then
				h:Destroy()
			end

			local head = obj:FindFirstChild("Head")
			if head then
				local tag = head:FindFirstChild("AxiomNPCTag")
				if tag then
					tag:Destroy()
				end
			end
		end
	end
end

local function UpdateNPCESP()
	if not State.NPCESP then
		RemoveNPCESP()
		return
	end

	for _,obj in ipairs(workspace:GetDescendants()) do
		if obj:IsA("Model")
		and obj ~= Character
		and obj:FindFirstChildOfClass("Humanoid")
		and not Players:GetPlayerFromCharacter(obj) then

			local h = obj:FindFirstChild("AxiomNPCHighlight")

			if not h then
				h = Instance.new("Highlight")
				h.Name = "AxiomNPCHighlight"
				h.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
				h.FillTransparency = .7
				h.Parent = obj
			end

			local head = obj:FindFirstChild("Head")

			if head then
				local tag = head:FindFirstChild("AxiomNPCTag")

				if not tag then
					tag = Instance.new("BillboardGui")
					tag.Name = "AxiomNPCTag"
					tag.Size = UDim2.fromOffset(180,40)
					tag.StudsOffset = Vector3.new(0,3,0)
					tag.AlwaysOnTop = true
					tag.Parent = head

					local text = Instance.new("TextLabel")
					text.Name = "Text"
					text.Size = UDim2.fromScale(1,1)
					text.BackgroundTransparency = 1
					text.TextColor3 = Color3.new(1,1,1)
					text.TextStrokeTransparency = .25
					text.TextSize = 11
					text.Font = Enum.Font.GothamBold
					text.Parent = tag
				end

				local data = {}

				if Settings.NPCName then
					table.insert(data,obj.Name)
				end

				if Settings.NPCDistance and Root then
					local npcRoot = obj:FindFirstChild("HumanoidRootPart")
					if npcRoot then
						local distance = math.floor((npcRoot.Position - Root.Position).Magnitude)
						table.insert(data,distance.."m")
					end
				end

				tag.Text.Text = table.concat(data,"  •  ")
			end
		end
	end
end


local function GetNearestPlayer()
	if not Root then return nil end
	local nearest, best = nil, Settings.AutoPinDistance
	for _,p in ipairs(Players:GetPlayers()) do
		if p ~= Player and p.Character then
			local r = p.Character:FindFirstChild("HumanoidRootPart")
			if r then
				local d = (r.Position - Root.Position).Magnitude
				if d < best then nearest, best = p, d end
			end
		end
	end
	return nearest
end

local function ClearPinnedVisual()
	for _,p in ipairs(Players:GetPlayers()) do
		if p.Character then
			local h = p.Character:FindFirstChild("AxiomPinned")
			if h then h:Destroy() end
		end
	end
end

local function PinPlayer(p)
	ClearPinnedVisual()
	if not p or not p.Character then return end
	local h = Instance.new("Highlight")
	h.Name = "AxiomPinned"
	h.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
	h.FillTransparency = .82
	h.OutlineTransparency = 0
	h.Parent = p.Character
	State.PinnedUserId = p.UserId
end

local function UpdateAutoPin()
	if not State.AutoPin then return end
	local p = GetNearestPlayer()
	if p then PinPlayer(p) end
end

local Gui = Instance.new("ScreenGui")
Gui.Name = "AxiomMobile"
Gui.ResetOnSpawn = false
Gui.IgnoreGuiInset = true
Gui.ZIndexBehavior = Enum.ZIndexBehavior.Global
Gui.DisplayOrder = 2147483647
Gui.Parent = Player:WaitForChild("PlayerGui")

local Open = Instance.new("TextButton")
Open.Size = UDim2.fromOffset(58,58)
Open.Position = UDim2.new(0,18,.5,-29)
Open.BackgroundColor3 = C.Bg
Open.Text = "AX"
Open.TextColor3 = Color3.new(1,1,1)
Open.TextSize = 17
Open.Font = Enum.Font.GothamBold
Open.AutoButtonColor = false
Open.Parent = Gui
Corner(Open,58)

local OpenStroke = Instance.new("UIStroke")
OpenStroke.Color = C.Accent
OpenStroke.Thickness = 2
OpenStroke.Parent = Open

local Main = Instance.new("Frame")
Main.Size = UDim2.new(0.88,0,0,430)
Main.Position = UDim2.new(.5,-185,.5,-250)
Main.BackgroundColor3 = C.Bg
Main.ClipsDescendants = true
Main.AnchorPoint = Vector2.new(.5,.5)
Main.Position = UDim2.new(.5,0,.5,0)
Main.Parent = Gui
Corner(Main,15)

local MainStroke = Instance.new("UIStroke")
MainStroke.Color = C.Border
MainStroke.Parent = Main

local Header = Instance.new("Frame")
Header.Size = UDim2.new(1,0,0,62)
Header.BackgroundColor3 = C.Head
Header.Parent = Main
Corner(Header,15)

local Title = Instance.new("TextLabel")
Title.Position = UDim2.fromOffset(17,7)
Title.Size = UDim2.new(1,-75,0,25)
Title.BackgroundTransparency = 1
Title.Text = "AXIOM"
Title.TextColor3 = C.Text
Title.TextSize = 20
Title.Font = Enum.Font.GothamBold
Title.TextXAlignment = Enum.TextXAlignment.Left
Title.Parent = Header

local SubTitle = Instance.new("TextLabel")
SubTitle.Position = UDim2.fromOffset(18,34)
SubTitle.Size = UDim2.new(1,-80,0,16)
SubTitle.BackgroundTransparency = 1
SubTitle.Text = "MOBILE CONTROL"
SubTitle.TextColor3 = C.Sub
SubTitle.TextSize = 9
SubTitle.Font = Enum.Font.GothamMedium
SubTitle.TextXAlignment = Enum.TextXAlignment.Left
SubTitle.Parent = Header

local Close = Instance.new("TextButton")
Close.Size = UDim2.fromOffset(38,38)
Close.Position = UDim2.new(1,-50,0,12)
Close.BackgroundColor3 = Color3.fromRGB(30,34,44)
Close.Text = "×"
Close.TextColor3 = C.Text
Close.TextSize = 24
Close.Font = Enum.Font.GothamBold
Close.AutoButtonColor = false
Close.Parent = Header
Corner(Close,10)

local Sidebar = Instance.new("Frame")
Sidebar.Position = UDim2.fromOffset(0,62)
Sidebar.Size = UDim2.new(1,0,0,54)
Sidebar.BackgroundColor3 = C.Side
Sidebar.BorderSizePixel = 0
Sidebar.Parent = Main

local SideLayout = Instance.new("UIListLayout")
SideLayout.FillDirection = Enum.FillDirection.Horizontal
SideLayout.Padding = UDim.new(0,6)
SideLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
SideLayout.VerticalAlignment = Enum.VerticalAlignment.Center
SideLayout.Parent = Sidebar

local SidePad = Instance.new("UIPadding")
SidePad.PaddingTop = UDim.new(0,3)
SidePad.PaddingLeft = UDim.new(0,8)
SidePad.PaddingRight = UDim.new(0,8)
SidePad.Parent = Sidebar

local Content = Instance.new("Frame")
Content.Position = UDim2.fromOffset(0,116)
Content.Size = UDim2.new(1,0,1,-116)
Content.BackgroundColor3 = C.Bg
Content.Parent = Main

local ContentTitle = Instance.new("TextLabel")
ContentTitle.Position = UDim2.fromOffset(15,12)
ContentTitle.Size = UDim2.new(1,-30,0,30)
ContentTitle.BackgroundTransparency = 1
ContentTitle.TextColor3 = C.Text
ContentTitle.TextSize = 17
ContentTitle.Font = Enum.Font.GothamBold
ContentTitle.TextXAlignment = Enum.TextXAlignment.Left
ContentTitle.Parent = Content

local ContentSub = Instance.new("TextLabel")
ContentSub.Position = UDim2.fromOffset(15,38)
ContentSub.Size = UDim2.new(1,-30,0,20)
ContentSub.BackgroundTransparency = 1
ContentSub.TextColor3 = C.Sub
ContentSub.TextSize = 10
ContentSub.Font = Enum.Font.GothamMedium
ContentSub.TextXAlignment = Enum.TextXAlignment.Left
ContentSub.Parent = Content

local List = Instance.new("ScrollingFrame")
List.Position = UDim2.fromOffset(10,68)
List.Size = UDim2.new(1,-20,1,-78)
List.BackgroundTransparency = 1
List.BorderSizePixel = 0
List.ScrollBarThickness = 3
List.ScrollBarImageColor3 = C.Accent
List.AutomaticCanvasSize = Enum.AutomaticSize.Y
List.Parent = Content

local ListLayout = Instance.new("UIListLayout")
ListLayout.Padding = UDim.new(0,7)
ListLayout.Parent = List

local CategoryButtons = {}
local Render

local function Clear()
	for _,v in ipairs(List:GetChildren()) do
		if not v:IsA("UIListLayout") then
			v:Destroy()
		end
	end
end

local function Feature(name,desc,key,callback)
	local Frame = Instance.new("Frame")
	Frame.Size = UDim2.new(1,-2,0,57)
	Frame.BackgroundColor3 = State[key] and C.On or C.Card
	Frame.Parent = List
	Corner(Frame,10)

	local Name = Instance.new("TextLabel")
	Name.Position = UDim2.fromOffset(13,7)
	Name.Size = UDim2.new(1,-80,0,21)
	Name.BackgroundTransparency = 1
	Name.Text = name
	Name.TextColor3 = C.Text
	Name.TextSize = 12
	Name.Font = Enum.Font.GothamMedium
	Name.TextXAlignment = Enum.TextXAlignment.Left
	Name.Parent = Frame

	local Desc = Instance.new("TextLabel")
	Desc.Position = UDim2.fromOffset(13,29)
	Desc.Size = UDim2.new(1,-80,0,17)
	Desc.BackgroundTransparency = 1
	Desc.Text = desc
	Desc.TextColor3 = C.Sub
	Desc.TextSize = 8
	Desc.Font = Enum.Font.Gotham
	Desc.TextXAlignment = Enum.TextXAlignment.Left
	Desc.Parent = Frame

	local Toggle = Instance.new("TextButton")
	Toggle.Size = UDim2.fromOffset(55,30)
	Toggle.Position = UDim2.new(1,-65,0,13)
	Toggle.BackgroundColor3 = State[key] and C.AccentDark or Color3.fromRGB(35,38,47)
	Toggle.Text = State[key] and "ON" or "OFF"
	Toggle.TextColor3 = State[key] and C.Accent or C.Sub
	Toggle.TextSize = 9
	Toggle.Font = Enum.Font.GothamBold
	Toggle.AutoButtonColor = false
	Toggle.Parent = Frame
	Corner(Toggle,8)

	Toggle.Activated:Connect(function()
		State[key] = not State[key]

		if callback then
			callback(State[key])
		end

		Render(State.Category)
	end)
end

local function Slider(name,min,max,value,callback)
	local Frame = Instance.new("Frame")
	Frame.Size = UDim2.new(1,-2,0,63)
	Frame.BackgroundColor3 = Color3.fromRGB(20,23,31)
	Frame.Parent = List
	Corner(Frame,10)

	local Label = Instance.new("TextLabel")
	Label.Position = UDim2.fromOffset(13,6)
	Label.Size = UDim2.new(1,-25,0,20)
	Label.BackgroundTransparency = 1
	Label.Text = name.."  "..value
	Label.TextColor3 = C.Text
	Label.TextSize = 10
	Label.Font = Enum.Font.GothamMedium
	Label.TextXAlignment = Enum.TextXAlignment.Left
	Label.Parent = Frame

	local Bar = Instance.new("Frame")
	Bar.Position = UDim2.new(0,13,0,38)
	Bar.Size = UDim2.new(1,-26,0,6)
	Bar.BackgroundColor3 = Color3.fromRGB(48,52,63)
	Bar.Parent = Frame
	Corner(Bar,5)

	local Fill = Instance.new("Frame")
	Fill.Size = UDim2.new((value-min)/(max-min),0,1,0)
	Fill.BackgroundColor3 = C.Accent
	Fill.Parent = Bar
	Corner(Fill,5)

	local Dragging = false

	local function Update(x)
		local p = math.clamp((x-Bar.AbsolutePosition.X)/Bar.AbsoluteSize.X,0,1)
		value = math.floor(min+(max-min)*p)
		Fill.Size = UDim2.new(p,0,1,0)
		Label.Text = name.."  "..value
		callback(value)
	end

	Bar.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.Touch
		or input.UserInputType == Enum.UserInputType.MouseButton1 then
			Dragging = true
			Update(input.Position.X)
		end
	end)

	UIS.InputChanged:Connect(function(input)
		if Dragging and (
			input.UserInputType == Enum.UserInputType.Touch
			or input.UserInputType == Enum.UserInputType.MouseMovement
		) then
			Update(input.Position.X)
		end
	end)

	UIS.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.Touch
		or input.UserInputType == Enum.UserInputType.MouseButton1 then
			Dragging = false
		end
	end)
end

local function Category(name,icon,subtitle)
	local Button = Instance.new("TextButton")
	Button.Size = UDim2.fromOffset(105,42)
	Button.BackgroundColor3 = name == State.Category and C.On or C.Side
	Button.Text = ""
	Button.AutoButtonColor = false
	Button.Parent = Sidebar
	Corner(Button,9)

	local I = Instance.new("TextLabel")
	I.Size = UDim2.fromOffset(30,48)
	I.BackgroundTransparency = 1
	I.Text = icon
	I.TextColor3 = name == State.Category and C.Accent or C.Sub
	I.TextSize = 15
	I.Font = Enum.Font.GothamBold
	I.Parent = Button

	local T = Instance.new("TextLabel")
	T.Position = UDim2.fromOffset(30,0)
	T.Size = UDim2.new(1,-34,1,0)
	T.BackgroundTransparency = 1
	T.Text = name
	T.TextColor3 = name == State.Category and C.Text or C.Sub
	T.TextSize = 9
	T.Font = Enum.Font.GothamMedium
	T.TextXAlignment = Enum.TextXAlignment.Left
	T.Parent = Button

	CategoryButtons[name] = {
		Button = Button,
		Icon = I,
		Text = T
	}

	Button.Activated:Connect(function()
		State.Category = name

		for n,o in pairs(CategoryButtons) do
			local active = n == name
			o.Button.BackgroundColor3 = active and C.On or C.Side
			o.Icon.TextColor3 = active and C.Accent or C.Sub
			o.Text.TextColor3 = active and C.Text or C.Sub
		end

		Render(name,subtitle)
	end)
end

Render = function(category,subtitle)
	Clear()
	ContentTitle.Text = category

	if category == "Movement" then
		ContentSub.Text = subtitle or "Movement controls"

		Feature("Speed","Change movement speed","Speed",SetSpeed)

		if State.Speed then
			Slider("Speed",16,100,Settings.Speed,SetSpeedValue)
		end

		Feature("High Jump","Change jump power","HighJump",SetJump)

		if State.HighJump then
			Slider("Jump Power",50,200,Settings.JumpPower,SetJumpValue)
		end

		Feature("Fly","Mobile flight control","Fly",SetFly)

		if State.Fly then
			Slider("Fly Speed",20,150,Settings.FlySpeed,SetFlySpeed)
		end

		Feature("Noclip","Character collision control","Noclip",SetNoclip)

	elseif category == "ESP" then
		ContentSub.Text = subtitle or "Player and NPC visualization"

		Feature("Player ESP","Display players","PlayerESP",function(v)
			State.PlayerESP = v
			if not v then
				RemovePlayerESP()
			end
		end)

		if State.PlayerESP then
			Feature("Player Names","Show player names","PlayerName",function(v)
				Settings.PlayerName = v
			end)

			Feature("Distance","Show player distance","PlayerDistance",function(v)
				Settings.PlayerDistance = v
			end)

			Feature("Health","Show player health","PlayerHealth",function(v)
				Settings.PlayerHealth = v
			end)
		end

		Feature("NPC ESP","Display NPCs","NPCESP",function(v)
			State.NPCESP = v
			if not v then
				RemoveNPCESP()
			end
		end)

		if State.NPCESP then
			Feature("NPC Names","Show NPC names","NPCName",function(v)
				Settings.NPCName = v
			end)

			Feature("NPC Distance","Show NPC distance","NPCDistance",function(v)
				Settings.NPCDistance = v
			end)
		end

	elseif category == "Player" then
		ContentSub.Text = subtitle or "Players in server"

		Feature("Auto Pin","Automatically pin the nearest player","AutoPin",function(v)
			State.AutoPin = v
			if not v then
				ClearPinnedVisual()
				State.PinnedUserId = nil
			end
		end)

		for _,p in ipairs(Players:GetPlayers()) do
			if p ~= Player then
				local Card = Instance.new("Frame")
				Card.Size = UDim2.new(1,-2,0,55)
				Card.BackgroundColor3 = C.Card
				Card.Parent = List
				Corner(Card,10)

				local Name = Instance.new("TextLabel")
				Name.Position = UDim2.fromOffset(13,7)
				Name.Size = UDim2.new(1,-25,0,20)
				Name.BackgroundTransparency = 1
				Name.Text = p.DisplayName.."  @"..p.Name
				Name.TextColor3 = C.Text
				Name.TextSize = 11
				Name.Font = Enum.Font.GothamMedium
				Name.TextXAlignment = Enum.TextXAlignment.Left
				Name.Parent = Card

				local distanceText = "Distance: --"

				if Player.Character
				and p.Character
				and Player.Character:FindFirstChild("HumanoidRootPart")
				and p.Character:FindFirstChild("HumanoidRootPart") then

					local d = (
						Player.Character.HumanoidRootPart.Position
						- p.Character.HumanoidRootPart.Position
					).Magnitude

					distanceText = "Distance: "..math.floor(d).." studs"
				end

				local Info = Instance.new("TextLabel")
				Info.Position = UDim2.fromOffset(13,29)
				Info.Size = UDim2.new(1,-25,0,17)
				Info.BackgroundTransparency = 1
				Info.Text = distanceText
				Info.TextColor3 = C.Sub
				Info.TextSize = 9
				Info.Font = Enum.Font.Gotham
				Info.TextXAlignment = Enum.TextXAlignment.Left
				Info.Parent = Card

				local Pin = Instance.new("TextButton")
				Pin.Size = UDim2.fromOffset(48,28)
				Pin.Position = UDim2.new(1,-60,0,14)
				Pin.BackgroundColor3 = State.PinnedUserId == p.UserId and C.AccentDark or Color3.fromRGB(35,38,47)
				Pin.Text = "PIN"
				Pin.TextColor3 = State.PinnedUserId == p.UserId and C.Accent or C.Sub
				Pin.TextSize = 8
				Pin.Font = Enum.Font.GothamBold
				Pin.AutoButtonColor = false
				Pin.Parent = Card
				Corner(Pin,8)

				Pin.Activated:Connect(function()
					State.AutoPin = false
					PinPlayer(p)
					Render("Player","Players in server")
				end)
			end
		end

	elseif category == "Visual" then
		ContentSub.Text = subtitle or "Client visual settings"

		Feature("Fix Lag","Reduce visual load","FixLag",function(v)
			State.FixLag = v
		end)

	elseif category == "Settings" then
		ContentSub.Text = subtitle or "Menu settings"

		Feature("Mobile Mode","Phone optimized layout","MobileMode")
		Feature("Auto Close","Close after activation","AutoClose")
	end

	List.CanvasPosition = Vector2.zero
end

Category("Movement","◆","Movement controls")
Category("ESP","◇","Player and NPC visualization")
Category("Player","●","Players in server")
Category("Visual","◈","Client visual settings")
Category("Settings","⚙","Menu settings")

Render("Movement","Movement controls")

Open.Activated:Connect(function()
	Main.Visible = not Main.Visible
end)

Close.Activated:Connect(function()
	Main.Visible = false
end)

local Dragging = false
local DragStart
local StartPosition

Header.InputBegan:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.Touch
	or input.UserInputType == Enum.UserInputType.MouseButton1 then
		Dragging = true
		DragStart = input.Position
		StartPosition = Main.Position
	end
end)

UIS.InputChanged:Connect(function(input)
	if not Dragging then
		return
	end

	if input.UserInputType == Enum.UserInputType.Touch
	or input.UserInputType == Enum.UserInputType.MouseMovement then

		local Delta = input.Position - DragStart

		Main.Position = UDim2.new(
			StartPosition.X.Scale,
			StartPosition.X.Offset + Delta.X,
			StartPosition.Y.Scale,
			StartPosition.Y.Offset + Delta.Y
		)
	end
end)

UIS.InputEnded:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.Touch
	or input.UserInputType == Enum.UserInputType.MouseButton1 then
		Dragging = false
	end
end)

Players.PlayerAdded:Connect(function()
	if State.Category == "Player" then
		Render("Player","Players in server")
	end
end)

Players.PlayerRemoving:Connect(function()
	if State.Category == "Player" then
		Render("Player","Players in server")
	end
end)

task.spawn(function()
	while Gui.Parent do
		if State.PlayerESP then
			UpdatePlayerESP()
		end

		if State.NPCESP then
			UpdateNPCESP()
		end

		if State.AutoPin then
			UpdateAutoPin()
		end

		task.wait(.2)
	end
end)
