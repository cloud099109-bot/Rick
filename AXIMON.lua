local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local ENEMY_FOLDER_NAME = "Enemies"
local MAX_ATTACK_DISTANCE = 14
local ATTACK_COOLDOWN = 0.18
local DAMAGE = 10

local HEIGHT = 6
local TARGET_RANGE = 250
local SCAN_DELAY = 0.25
local ATTACK_DELAY = 0.20

local player = Players.LocalPlayer
local enabled = false
local target = nil
local character
local humanoid
local root
local lastScan = 0
local lastAttack = 0
local lastServerAttack = 0

local remotes = ReplicatedStorage:FindFirstChild("Remotes")
if not remotes then
	remotes = Instance.new("Folder")
	remotes.Name = "Remotes"
	remotes.Parent = ReplicatedStorage
end

local registerHit = remotes:FindFirstChild("RegisterHit")
if not registerHit then
	registerHit = Instance.new("RemoteEvent")
	registerHit.Name = "RegisterHit"
	registerHit.Parent = remotes
end

local function setupCharacter(char)
	character = char
	humanoid = char:WaitForChild("Humanoid")
	root = char:WaitForChild("HumanoidRootPart")
	target = nil
end

if player.Character then
	setupCharacter(player.Character)
end

player.CharacterAdded:Connect(setupCharacter)

local function getEnemyFolder()
	return workspace:FindFirstChild(ENEMY_FOLDER_NAME)
end

local function isValidEnemy(enemy)
	if not enemy or not enemy:IsA("Model") then
		return false
	end

	local folder = getEnemyFolder()
	if not folder or not enemy:IsDescendantOf(folder) then
		return false
	end

	local enemyHumanoid = enemy:FindFirstChildOfClass("Humanoid")
	local enemyRoot = enemy:FindFirstChild("HumanoidRootPart")

	return enemyHumanoid ~= nil
		and enemyRoot ~= nil
		and enemyHumanoid.Health > 0
end

local function canAttack()
	local now = os.clock()

	if now - lastServerAttack < ATTACK_COOLDOWN then
		return false
	end

	lastServerAttack = now
	return true
end

local gui = Instance.new("ScreenGui")
gui.Name = "AxiomMiniFarm"
gui.ResetOnSpawn = false
gui.Parent = player:WaitForChild("PlayerGui")

local frame = Instance.new("Frame")
frame.Size = UDim2.fromOffset(230, 145)
frame.Position = UDim2.new(0, 20, 0.5, -70)
frame.Parent = gui

local title = Instance.new("TextLabel")
title.Size = UDim2.new(1, -40, 0, 30)
title.BackgroundTransparency = 1
title.Text = "AXIOM AUTO FARM"
title.TextSize = 18
title.Parent = frame

local close = Instance.new("TextButton")
close.Size = UDim2.fromOffset(30, 30)
close.Position = UDim2.new(1, -32, 0, 0)
close.Text = "×"
close.TextSize = 22
close.Parent = frame

local status = Instance.new("TextLabel")
status.Size = UDim2.new(1, -20, 0, 25)
status.Position = UDim2.fromOffset(10, 35)
status.BackgroundTransparency = 1
status.Text = "OFF"
status.Parent = frame

local toggle = Instance.new("TextButton")
toggle.Size = UDim2.new(1, -20, 0, 45)
toggle.Position = UDim2.fromOffset(10, 68)
toggle.Text = "AUTO FARM: OFF"
toggle.TextSize = 17
toggle.Parent = frame

local attackLabel = Instance.new("TextLabel")
attackLabel.Size = UDim2.new(1, -20, 0, 20)
attackLabel.Position = UDim2.fromOffset(10, 116)
attackLabel.BackgroundTransparency = 1
attackLabel.Text = "Auto Attack: READY"
attackLabel.TextSize = 13
attackLabel.Parent = frame

local open = Instance.new("TextButton")
open.Size = UDim2.fromOffset(55, 55)
open.Position = UDim2.new(0, 20, 0.5, -27)
open.Text = "☰"
open.TextSize = 24
open.Visible = false
open.Parent = gui

close.MouseButton1Click:Connect(function()
	frame.Visible = false
	open.Visible = true
end)

open.MouseButton1Click:Connect(function()
	frame.Visible = true
	open.Visible = false
end)

toggle.MouseButton1Click:Connect(function()
	enabled = not enabled
	target = nil

	if enabled then
		toggle.Text = "AUTO FARM: ON"
		status.Text = "Searching..."
		attackLabel.Text = "Auto Attack: READY"
	else
		toggle.Text = "AUTO FARM: OFF"
		status.Text = "OFF"
		attackLabel.Text = "Auto Attack: OFF"
	end
end)

local function findTarget()
	local folder = getEnemyFolder()
	if not folder or not root then
		return nil
	end

	local best
	local bestDistance = TARGET_RANGE

	for _, enemy in ipairs(folder:GetChildren()) do
		if isValidEnemy(enemy) then
			local enemyRoot = enemy:FindFirstChild("HumanoidRootPart")
			local distance = (root.Position - enemyRoot.Position).Magnitude

			if distance < bestDistance then
				bestDistance = distance
				best = enemy
			end
		end
	end

	return best
end

local function moveAbove(enemy)
	if not isValidEnemy(enemy) or not root then
		return false
	end

	local enemyRoot = enemy:FindFirstChild("HumanoidRootPart")
	if not enemyRoot then
		return false
	end

	local position = enemyRoot.Position + Vector3.new(0, HEIGHT, 0)

	root.CFrame = CFrame.lookAt(position, enemyRoot.Position)
	root.AssemblyLinearVelocity = Vector3.zero

	return true
end

local function attack(enemy)
	if not isValidEnemy(enemy) or not root then
		return
	end

	local now = os.clock()
	if now - lastAttack < ATTACK_DELAY then
		return
	end

	local enemyRoot = enemy:FindFirstChild("HumanoidRootPart")
	if not enemyRoot then
		return
	end

	local distance = (root.Position - enemyRoot.Position).Magnitude
	if distance > MAX_ATTACK_DISTANCE then
		return
	end

	if not canAttack() then
		return
	end

	lastAttack = now
	attackLabel.Text = "Auto Attack: HIT"

	registerHit:FireServer(enemy, enemyRoot)
end

RunService.Heartbeat:Connect(function()
	if not enabled then
		return
	end

	if not root or not humanoid or humanoid.Health <= 0 then
		return
	end

	local now = os.clock()

	if not target or not isValidEnemy(target) or now - lastScan >= SCAN_DELAY then
		lastScan = now
		target = findTarget()
	end

	if not target then
		status.Text = "NO ENEMY"
		attackLabel.Text = "Auto Attack: WAITING"
		return
	end

	status.Text = "Target: " .. target.Name
	moveAbove(target)
	attack(target)
end)

local serverValidation = {
	MAX_ATTACK_DISTANCE = MAX_ATTACK_DISTANCE,
	ATTACK_COOLDOWN = ATTACK_COOLDOWN,
	DAMAGE = DAMAGE
}

return serverValidation
