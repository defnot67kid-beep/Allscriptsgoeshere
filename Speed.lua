-- ===== SERVICES =====
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

-- ===== CONSTANTS =====
local TOOL_NAME = "SpeedCoilTool"
local TOOL_INTERVAL = 0.5
local GUI_INTERVAL = 0.7

-- ===== PLAYER =====
local player = Players.LocalPlayer

-- ===== CHARACTER REFERENCES =====
local character, humanoid, hrp, backpack

-- ===== FUNCTIONS =====

local function updateReferences()
	character = player.Character or player.CharacterAdded:Wait()
	humanoid = character:WaitForChild("Humanoid")
	hrp = character:WaitForChild("HumanoidRootPart")
	backpack = player:WaitForChild("Backpack")
end

local function applyGodMode()
	if humanoid then
		humanoid.MaxHealth = math.huge
		humanoid.Health = math.huge
	end
end

-- Ensure tool exists in character or backpack
local function ensureTool()
	local tool = character:FindFirstChild(TOOL_NAME) or backpack:FindFirstChild(TOOL_NAME)

	if not tool then
		local stored = ReplicatedStorage:FindFirstChild(TOOL_NAME)
		if stored and stored:IsA("Tool") then
			tool = stored:Clone()
			tool.Parent = backpack
		else
			warn(TOOL_NAME .. " missing from ReplicatedStorage")
			return nil
		end
	end

	return tool
end

-- Equip & activate tool
local function processTool()
	local tool = ensureTool()
	if tool then
		if tool.Parent == backpack then
			humanoid:EquipTool(tool)
		end

		pcall(function()
			tool:Activate()
		end)
	end
end

-- Auto-click confirmation GUI
local function processSpeedGUI()
	pcall(function()
		local gui = player:WaitForChild("PlayerGui")
		local button = gui.SpeedCoilConfirmationGUI.Frame.TextButton

		for _, eventName in ipairs({ "MouseButton1Click", "Activated" }) do
			for _, connection in ipairs(getconnections(button[eventName])) do
				connection:Fire()
			end
		end
	end)
end

-- ===== HEARTBEAT GODMODE ENFORCER =====
RunService.Heartbeat:Connect(function()
	if humanoid and humanoid.Health < humanoid.MaxHealth then
		humanoid.Health = humanoid.MaxHealth
	end
end)

-- ===== RESPAWN HANDLER =====
player.CharacterAdded:Connect(function()
	task.wait(0.5)
	updateReferences()
	applyGodMode()
end)

-- ===== INITIAL SETUP =====
updateReferences()
applyGodMode()

-- ===== TOOL LOOP =====
task.spawn(function()
	while true do
		processTool()
		task.wait(TOOL_INTERVAL)
	end
end)

-- ===== GUI LOOP =====
task.spawn(function()
	while true do
		processSpeedGUI()
		task.wait(GUI_INTERVAL)
	end
end)
