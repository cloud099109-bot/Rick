local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")

local LP = Players.LocalPlayer
local PG = LP:WaitForChild("PlayerGui")
local CFG = {
	ESP=false,TRACER=false,AIMBOT=false,LOCK=false,AUTOFIRE=false,
	FLY=false,SPEED=false,JUMP=false,FOV=250,SMOOTH=.2,SPEEDV=28,JUMPV=90
}

local char,hum,root
local target
local esp = {}
local flyVel

local function setup(c)
	char=c
	hum=c:WaitForChild("Humanoid")
	root=c:WaitForChild("HumanoidRootPart")
end
setup(LP.Character or LP.CharacterAdded:Wait())

local gui=Instance.new("ScreenGui")
gui.Name="AxiomDebug"
gui.ResetOnSpawn=false
gui.IgnoreGuiInset=true
gui.DisplayOrder=999999
gui.ZIndexBehavior=Enum.ZIndexBehavior.Global
gui.Parent=PG

local ax=Instance.new("TextButton")
ax.Size=UDim2.fromOffset(58,58)
ax.Position=UDim2.new(0,15,.5,-29)
ax.Text="AX"
ax.TextSize=20
ax.Font=Enum.Font.GothamBold
ax.TextColor3=Color3.new(1,1,1)
ax.BackgroundColor3=Color3.fromRGB(20,20,20)
ax.ZIndex=1000
ax.Parent=gui
Instance.new("UICorner",ax).CornerRadius=UDim.new(1,0)

local panel=Instance.new("Frame")
panel.Size=UDim2.fromOffset(300,450)
panel.Position=UDim2.new(.5,-150,.5,-225)
panel.BackgroundColor3=Color3.fromRGB(18,18,18)
panel.ZIndex=100
panel.Parent=gui
Instance.new("UICorner",panel).CornerRadius=UDim.new(0,12)

local title=Instance.new("TextLabel")
title.Size=UDim2.new(1,-50,0,45)
title.Position=UDim2.fromOffset(15,5)
title.BackgroundTransparency=1
title.Text="AXIOM MOBILE"
title.TextSize=20
title.Font=Enum.Font.GothamBold
title.TextColor3=Color3.new(1,1,1)
title.TextXAlignment=Enum.TextXAlignment.Left
title.ZIndex=101
title.Parent=panel

local close=Instance.new("TextButton")
close.Size=UDim2.fromOffset(35,35)
close.Position=UDim2.new(1,-42,0,10)
close.Text="×"
close.TextSize=24
close.TextColor3=Color3.new(1,1,1)
close.BackgroundColor3=Color3.fromRGB(35,35,35)
close.ZIndex=102
close.Parent=panel

local scroll=Instance.new("ScrollingFrame")
scroll.Size=UDim2.new(1,-20,1,-60)
scroll.Position=UDim2.fromOffset(10,52)
scroll.BackgroundTransparency=1
scroll.BorderSizePixel=0
scroll.ScrollBarThickness=5
scroll.AutomaticCanvasSize=Enum.AutomaticSize.Y
scroll.ZIndex=101
scroll.Parent=panel

local list=Instance.new("UIListLayout")
list.Padding=UDim.new(0,7)
list.HorizontalAlignment=Enum.HorizontalAlignment.Center
list.Parent=scroll

local function button(text,key)
	local b=Instance.new("TextButton")
	b.Size=UDim2.new(1,-10,0,42)
	b.TextSize=15
	b.Font=Enum.Font.GothamMedium
	b.TextColor3=Color3.new(1,1,1)
	b.BorderSizePixel=0
	b.ZIndex=102
	b.Parent=scroll
	local function refresh()
		b.Text=text.." : "..(CFG[key] and "ON" or "OFF")
		b.BackgroundColor3=CFG[key] and Color3.fromRGB(45,100,55) or Color3.fromRGB(32,32,32)
	end
	b.Activated:Connect(function()
		CFG[key]=not CFG[key]
		if key=="LOCK" and not CFG.LOCK then target=nil end
		refresh()
	end)
	refresh()
end

local function valueButton(text,key,step,min,max)
	local b=Instance.new("TextButton")
	b.Size=UDim2.new(1,-10,0,42)
	b.TextSize=15
	b.Font=Enum.Font.GothamMedium
	b.TextColor3=Color3.new(1,1,1)
	b.BackgroundColor3=Color3.fromRGB(32,32,32)
	b.BorderSizePixel=0
	b.ZIndex=102
	b.Parent=scroll
	local function refresh()
		b.Text=text.." : "..tostring(CFG[key])
	end
	b.Activated:Connect(function()
		CFG[key]=CFG[key]+step
		if CFG[key]>max then CFG[key]=min end
		refresh()
	end)
	refresh()
end

button("ESP","ESP")
button("RED TRACER","TRACER")
button("AIMBOT","AIMBOT")
button("LOCK ON","LOCK")
button("AUTO FIRE","AUTOFIRE")
button("FLY","FLY")
button("SPEED","SPEED")
button("HIGH JUMP","JUMP")
valueButton("AIM FOV","FOV",50,50,600)
valueButton("AIM SMOOTH","SMOOTH",.05,.05,1)
valueButton("SPEED VALUE","SPEEDV",4,16,80)
valueButton("JUMP VALUE","JUMPV",10,50,150)

local function valid(p)
	if p==LP or not p.Character then return false end
	local h=p.Character:FindFirstChildOfClass("Humanoid")
	local r=p.Character:FindFirstChild("HumanoidRootPart")
	return h and r and h.Health>0
end

local function part(p)
	return p.Character and (p.Character:FindFirstChild("Head") or p.Character:FindFirstChild("HumanoidRootPart"))
end

local function closest()
	local cam=workspace.CurrentCamera
	if not cam then return nil end
	local center=cam.ViewportSize/2
	local best,dist=nil,CFG.FOV
	for _,p in ipairs(Players:GetPlayers()) do
		if valid(p) then
			local q=part(p)
			local pos,on=cam:WorldToViewportPoint(q.Position)
			if on and pos.Z>0 then
				local d=(Vector2.new(pos.X,pos.Y)-center).Magnitude
				if d<dist then best,dist=p,d end
			end
		end
	end
	return best
end

local function makeESP(p)
	if esp[p] then return end
	local box=Instance.new("Frame")
	box.BackgroundTransparency=1
	box.BorderSizePixel=2
	box.Visible=false
	box.ZIndex=50
	box.Parent=gui
	local line=Instance.new("Frame")
	line.BorderSizePixel=0
	line.BackgroundColor3=Color3.fromRGB(255,0,0)
	line.AnchorPoint=Vector2.new(0,.5)
	line.Visible=false
	line.ZIndex=49
	line.Parent=gui
	esp[p]={box=box,line=line}
end

local function removeESP(p)
	if esp[p] then
		esp[p].box:Destroy()
		esp[p].line:Destroy()
		esp[p]=nil
	end
end

for _,p in ipairs(Players:GetPlayers()) do if p~=LP then makeESP(p) end end
Players.PlayerAdded:Connect(function(p) if p~=LP then makeESP(p) end end)
Players.PlayerRemoving:Connect(removeESP)

local function updateESP(p,e)
	if not CFG.ESP and not CFG.TRACER then
		e.box.Visible=false
		e.line.Visible=false
		return
	end
	if not valid(p) then
		e.box.Visible=false
		e.line.Visible=false
		return
	end
	local c=p.Character
	local h=c:FindFirstChild("Head")
	local r=c:FindFirstChild("HumanoidRootPart")
	if not h or not r then return end
	local cam=workspace.CurrentCamera
	local rp=cam:WorldToViewportPoint(r.Position)
	local hp=cam:WorldToViewportPoint(h.Position+Vector3.new(0,.5,0))
	local lp=cam:WorldToViewportPoint(r.Position-Vector3.new(0,3,0))
	local height=math.abs(hp.Y-lp.Y)
	local width=math.max(height*.55,20)
	if CFG.ESP then
		e.box.Position=UDim2.fromOffset(rp.X-width/2,math.min(hp.Y,lp.Y))
		e.box.Size=UDim2.fromOffset(width,height)
		e.box.BorderColor3=(p==target and Color3.fromRGB(255,70,70) or Color3.new(1,1,1))
		e.box.Visible=true
	else e.box.Visible=false end
	if CFG.TRACER then
		local a=Vector2.new(cam.ViewportSize.X/2,cam.ViewportSize.Y)
		local b=Vector2.new(rp.X,rp.Y)
		local d=b-a
		e.line.Position=UDim2.fromOffset(a.X,a.Y)
		e.line.Size=UDim2.fromOffset(d.Magnitude,2)
		e.line.Rotation=math.deg(math.atan2(d.Y,d.X))
		e.line.Visible=true
	else e.line.Visible=false end
end

local function startFly()
	if flyVel or not root then return end
	flyVel=Instance.new("BodyVelocity")
	flyVel.MaxForce=Vector3.new(1e9,1e9,1e9)
	flyVel.Velocity=Vector3.zero
	flyVel.Parent=root
end

local function stopFly()
	if flyVel then flyVel:Destroy(); flyVel=nil end
end

ax.Activated:Connect(function() panel.Visible=not panel.Visible end)
close.Activated:Connect(function() panel.Visible=false end)

local drag,ds,sp
title.InputBegan:Connect(function(i)
	if i.UserInputType==Enum.UserInputType.Touch or i.UserInputType==Enum.UserInputType.MouseButton1 then
		drag=true; ds=i.Position; sp=panel.Position
	end
end)
UIS.InputChanged:Connect(function(i)
	if drag and (i.UserInputType==Enum.UserInputType.Touch or i.UserInputType==Enum.UserInputType.MouseMovement) then
		local d=i.Position-ds
		panel.Position=UDim2.new(sp.X.Scale,sp.X.Offset+d.X,sp.Y.Scale,sp.Y.Offset+d.Y)
	end
end)
UIS.InputEnded:Connect(function(i)
	if i.UserInputType==Enum.UserInputType.Touch or i.UserInputType==Enum.UserInputType.MouseButton1 then drag=false end
end)

local fireTimer=0
RunService.RenderStepped:Connect(function(dt)
	local cam=workspace.CurrentCamera
	if not cam then return end

	if not (CFG.LOCK and valid(target)) then target=closest() end

	for p,e in pairs(esp) do updateESP(p,e) end

	if CFG.AIMBOT and valid(target) then
		local q=part(target)
		if q then
			cam.CFrame=cam.CFrame:Lerp(CFrame.lookAt(cam.CFrame.Position,q.Position),math.clamp(CFG.SMOOTH,.01,1)) 
		end
	end

	if CFG.FLY and root then
		if not flyVel then startFly() end
		local m=hum.MoveDirection
		flyVel.Velocity=Vector3.new(m.X*CFG.SPEEDV,0,m.Z*CFG.SPEEDV)
	elseif not CFG.FLY then stopFly() end

	if hum then
		hum.WalkSpeed=CFG.SPEED and CFG.SPEEDV or 16
		hum.UseJumpPower=true
		hum.JumpPower=CFG.JUMP and CFG.JUMPV or 50
	end

	fireTimer=fireTimer-dt
	if CFG.AUTOFIRE and CFG.AIMBOT and valid(target) and fireTimer<=0 then
		fireTimer=.12
	end
end)

LP.CharacterAdded:Connect(function(c)
	task.wait(.2)
	setup(c)
	target=nil
	stopFly()
end)
