-- =====================================================
-- ==================== SERVICES =======================
-- =====================================================
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local HttpService = game:GetService("HttpService")
local TeleportService = game:GetService("TeleportService")
local UserInputService = game:GetService("UserInputService")

-- =====================================================
-- ==================== CONSTANTS ======================
-- =====================================================
local player = Players.LocalPlayer
local TOOL_NAME = "SpeedCoilTool"
local TOOL_INTERVAL = 0.5
local GUI_INTERVAL = 0.7
local SERVER_SCAN_INTERVAL = 0.5

local PLACE_ID = game.PlaceId
local SERVERS_API = "https://games.roblox.com/v1/games/"
	.. PLACE_ID .. "/servers/Public?sortOrder=Asc&limit=100"

-- =====================================================
-- ================= CHARACTER VARS ====================
-- =====================================================
local character, humanoid, hrp, backpack

-- =====================================================
-- ==================== FUNCTIONS ======================
-- =====================================================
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

local function ensureTool()
	local tool = character:FindFirstChild(TOOL_NAME) or backpack:FindFirstChild(TOOL_NAME)
	if not tool then
		local stored = ReplicatedStorage:FindFirstChild(TOOL_NAME)
		if stored and stored:IsA("Tool") then
			tool = stored:Clone()
			tool.Parent = backpack
		end
	end
	return tool
end

local function processTool()
	local tool = ensureTool()
	if tool and tool.Parent == backpack then
		humanoid:EquipTool(tool)
	end
	if tool then
		pcall(function()
			tool:Activate()
		end)
	end
end

local function processSpeedGUI()
	pcall(function()
		local gui = player:WaitForChild("PlayerGui")
		local button = gui.SpeedCoilConfirmationGUI.Frame.TextButton
		for _, eventName in ipairs({ "MouseButton1Click", "Activated" }) do
			for _, conn in ipairs(getconnections(button[eventName])) do
				conn:Fire()
			end
		end
	end)
end

-- =====================================================
-- =================== GODMODE LOCK ====================
-- =====================================================
RunService.Heartbeat:Connect(function()
	if humanoid and humanoid.Health < humanoid.MaxHealth then
		humanoid.Health = humanoid.MaxHealth
	end
end)

-- =====================================================
-- ================== RESPAWN FIX ======================
-- =====================================================
player.CharacterAdded:Connect(function()
	task.wait(0.5)
	updateReferences()
	applyGodMode()
end)

updateReferences()
applyGodMode()

-- =====================================================
-- ================== SPEED COIL LOOP =================
-- =====================================================
task.spawn(function()
	while true do
		processTool()
		task.wait(TOOL_INTERVAL)
	end
end)

task.spawn(function()
	while true do
		processSpeedGUI()
		task.wait(GUI_INTERVAL)
	end
end)

-- =====================================================
-- ================= SERVER TRACKER UI =================
-- =====================================================
local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "InstantServerTracker"
ScreenGui.ResetOnSpawn = false
ScreenGui.Parent = player:WaitForChild("PlayerGui")

local MainFrame = Instance.new("Frame", ScreenGui)
MainFrame.Size = UDim2.new(0, 280, 0, 190)
MainFrame.Position = UDim2.new(0.5, -140, 0.4, -95)
MainFrame.BackgroundColor3 = Color3.fromRGB(15, 15, 20)
MainFrame.BorderSizePixel = 0

Instance.new("UICorner", MainFrame).CornerRadius = UDim.new(0, 10)
local stroke = Instance.new("UIStroke", MainFrame)
stroke.Color = Color3.fromRGB(100, 100, 255)
stroke.Thickness = 2

local Title = Instance.new("TextLabel", MainFrame)
Title.Size = UDim2.new(1, 0, 0, 40)
Title.BackgroundTransparency = 1
Title.Text = "INSTANT TRACKER"
Title.Font = Enum.Font.GothamBold
Title.TextSize = 14
Title.TextColor3 = Color3.new(1,1,1)

local CloseBtn = Instance.new("TextButton", MainFrame)
CloseBtn.Size = UDim2.new(0, 30, 0, 30)
CloseBtn.Position = UDim2.new(1, -35, 0, 5)
CloseBtn.Text = "✕"
CloseBtn.TextColor3 = Color3.fromRGB(255, 100, 100)
CloseBtn.BackgroundTransparency = 1
CloseBtn.MouseButton1Click:Connect(function()
	ScreenGui:Destroy()
end)

local Content = Instance.new("Frame", MainFrame)
Content.Size = UDim2.new(1, -20, 1, -50)
Content.Position = UDim2.new(0, 10, 0, 40)
Content.BackgroundTransparency = 1

local UIList = Instance.new("UIListLayout", Content)
UIList.Padding = UDim.new(0, 8)

local function CreateStatLabel(text, color)
	local lbl = Instance.new("TextLabel", Content)
	lbl.Size = UDim2.new(1, 0, 0, 35)
	lbl.BackgroundColor3 = Color3.fromRGB(25, 25, 35)
	lbl.TextColor3 = color
	lbl.Font = Enum.Font.GothamMedium
	lbl.TextSize = 14
	lbl.Text = text
	Instance.new("UICorner", lbl).CornerRadius = UDim.new(0, 6)
	return lbl
end

local CurrentSizeLbl = CreateStatLabel("Current Server: --", Color3.new(1,1,1))
local AvailableLbl = CreateStatLabel("Available (1-4): --", Color3.fromRGB(120,255,120))
local TargetSizeLbl = CreateStatLabel("Targeting: --", Color3.fromRGB(120,200,255))

-- =====================================================
-- ================== SERVER SCANNER ===================
-- =====================================================
local function getSmallestServer()
	local smallest, count = nil, 0
	local success, response = pcall(function()
		return game:HttpGet(SERVERS_API)
	end)
	if success then
		local data = HttpService:JSONDecode(response)
		for _, s in ipairs(data.data or {}) do
			local p = tonumber(s.playing)
			if p and p >= 1 and p <= 4 and s.id ~= game.JobId then
				count += 1
				if not smallest then smallest = s end
			end
		end
	end
	return count, smallest
end

task.spawn(function()
	while task.wait(SERVER_SCAN_INTERVAL) do
		if not ScreenGui.Parent then break end

		local currentPlayers = #Players:GetPlayers()
		CurrentSizeLbl.Text = "Current Server: " .. currentPlayers .. " Players"

		local available, target = getSmallestServer()
		AvailableLbl.Text = "Available (1-4): " .. available

		if target then
			TargetSizeLbl.Text = "Targeting: " .. target.playing .. " Players"
			if currentPlayers > 4 then
				TargetSizeLbl.Text = "INSTANT TP → " .. target.playing
				TargetSizeLbl.TextColor3 = Color3.fromRGB(255,0,0)
				TeleportService:TeleportToPlaceInstance(PLACE_ID, target.id, player)
				break
			end
		else
			TargetSizeLbl.Text = "Targeting: None Found"
		end
	end
end)
