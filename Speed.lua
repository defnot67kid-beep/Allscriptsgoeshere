-- ===== SERVICES =====
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

-- ===== VARIABLES =====
local player = Players.LocalPlayer
local TOOL_NAME = "SpeedCoilTool"

-- Variables that update on respawn
local character, humanoid, hrp, backpack

-- ===== FUNCTIONS =====

local function updateReferences()
	character = player.Character or player.CharacterAdded:Wait()
	humanoid = character:WaitForChild("Humanoid")
	hrp = character:WaitForChild("HumanoidRootPart")
	backpack = player:WaitForChild("Backpack")
end

-- Give the player the tool if missing from BOTH Backpack and Character
local function ensureTool()
	-- Check if we already have it equipped or in the bag
	local tool = character:FindFirstChild(TOOL_NAME) or backpack:FindFirstChild(TOOL_NAME)
	
	if not tool then
		local toolInStorage = ReplicatedStorage:FindFirstChild(TOOL_NAME)
		
		if toolInStorage and toolInStorage:IsA("Tool") then
			tool = toolInStorage:Clone()
			tool.Parent = backpack
			print("Cloned " .. TOOL_NAME)
		else
			warn(TOOL_NAME .. " missing from ReplicatedStorage!")
			return nil
		end
	end
	return tool
end

-- Force equip and trigger activation
local function processTool()
	local tool = ensureTool()
	if tool then
		-- If it's in the backpack, put it in the hand
		if tool.Parent == backpack then
			humanoid:EquipTool(tool)
		end
		
		-- Trigger the tool's activation logic
		pcall(function() 
			tool:Activate() 
		end)
	end
end

-- ===== ENHANCEMENTS (God Mode & Anti-TP) =====

local function applyGodMode()
	if humanoid then
		humanoid.MaxHealth = math.huge
		humanoid.Health = math.huge
	end
end

-- Keep health full every frame
RunService.Heartbeat:Connect(function()
	if humanoid and humanoid.Health < humanoid.MaxHealth then
		humanoid.Health = humanoid.MaxHealth
	end
end)

-- ===== MAIN CONTROL LOOPS =====

-- 1. Handle Respawning
player.CharacterAdded:Connect(function()
	task.wait(0.5) -- Wait for character to load
	updateReferences()
	applyGodMode()
end)

-- Initial setup
updateReferences()
applyGodMode()

-- 2. THE CONTINUOUS LOOP
-- This checks for the tool and activates it every 0.5 seconds
task.spawn(function()
	while true do
		processTool()
		task.wait(0.5) -- Adjust speed here (lower = more frequent)
	end
end)
