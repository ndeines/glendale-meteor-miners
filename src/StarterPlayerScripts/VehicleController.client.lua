-- VehicleController.lua (StarterPlayer/StarterPlayerScripts/VehicleController)
-- Smooth, kid-friendly local driving controls (WASD/Arrows, Shift Boost, Click/F Blaster)
-- plus on-screen buttons for touch/tablet players!

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local player = Players.LocalPlayer
local mouse = player:GetMouse()
local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local VehicleFire = Remotes:WaitForChild("VehicleFire")

local currentSeat = nil
local currentModel = nil
local boosting = false
local roadTurboUntil = 0
local boostPadList = {}

-- Cache Road Turbo Boost Pads once map loads
task.spawn(function()
	local gmap = workspace:WaitForChild("GlendaleMap", 15)
	local roads = gmap and gmap:WaitForChild("Roads", 15)
	local bpFolder = roads and roads:WaitForChild("BoostPads", 15)
	if bpFolder then
		for _, child in ipairs(bpFolder:GetChildren()) do
			if child:IsA("BasePart") then
				table.insert(boostPadList, child)
			end
		end
	end
end)

-- Sleek bottom Driving Controls Bar (only visible while driving!)
local gui = Instance.new("ScreenGui")
gui.Name = "VehicleControlsHUD"
gui.ResetOnSpawn = false
gui.Parent = player:WaitForChild("PlayerGui")

local driveBar = Instance.new("Frame")
driveBar.Size = UDim2.new(0, 460, 0, 62)
driveBar.Position = UDim2.new(0.5, -230, 1, -76)
driveBar.BackgroundColor3 = Color3.fromRGB(20, 26, 44)
driveBar.BackgroundTransparency = 0.12
driveBar.Visible = false
driveBar.Parent = gui

local c = Instance.new("UICorner")
c.CornerRadius = UDim.new(0, 16)
c.Parent = driveBar
local st = Instance.new("UIStroke")
st.Color = Color3.fromRGB(70, 220, 255)
st.Thickness = 2
st.Parent = driveBar

local hintLbl = Instance.new("TextLabel")
hintLbl.Size = UDim2.new(0.54, 0, 1, 0)
hintLbl.Position = UDim2.new(0.03, 0, 0, 0)
hintLbl.BackgroundTransparency = 1
hintLbl.Text = "Ram Meteors to Scoop! (+25% Drive-In Sell)\nWASD Drive • Shift Boost • Road Turbo Pads!"
hintLbl.TextColor3 = Color3.fromRGB(220, 240, 255)
hintLbl.Font = Enum.Font.GothamBold
hintLbl.TextSize = 12
hintLbl.TextXAlignment = Enum.TextXAlignment.Left
hintLbl.Parent = driveBar

local fireBtn = Instance.new("TextButton")
fireBtn.Size = UDim2.new(0, 96, 0, 42)
fireBtn.Position = UDim2.new(0.58, 0, 0.5, -21)
fireBtn.BackgroundColor3 = Color3.fromRGB(235, 75, 195)
fireBtn.Text = "🫧 BLAST (F)"
fireBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
fireBtn.Font = Enum.Font.FredokaOne
fireBtn.TextSize = 14
fireBtn.Parent = driveBar
local fc = Instance.new("UICorner")
fc.CornerRadius = UDim.new(0, 10)
fc.Parent = fireBtn

local boostBtn = Instance.new("TextButton")
boostBtn.Size = UDim2.new(0, 90, 0, 42)
boostBtn.Position = UDim2.new(0.80, 0, 0.5, -21)
boostBtn.BackgroundColor3 = Color3.fromRGB(255, 165, 35)
boostBtn.Text = "⚡ BOOST"
boostBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
boostBtn.Font = Enum.Font.FredokaOne
boostBtn.TextSize = 15
boostBtn.Parent = driveBar
local bc = Instance.new("UICorner")
bc.CornerRadius = UDim.new(0, 10)
bc.Parent = boostBtn

local function fireMountedCannon()
	if not currentModel or not currentModel.PrimaryPart then return end
	local aimPos = mouse.Hit and mouse.Hit.Position or (currentModel.PrimaryPart.Position + currentModel.PrimaryPart.CFrame.LookVector * 80)
	VehicleFire:FireServer(aimPos)
end

fireBtn.MouseButton1Click:Connect(fireMountedCannon)
boostBtn.MouseButton1Down:Connect(function() boosting = true end)
boostBtn.MouseButton1Up:Connect(function() boosting = false end)
boostBtn.MouseLeave:Connect(function() boosting = false end)

UserInputService.InputBegan:Connect(function(input, gameProcessed)
	if gameProcessed then return end
	if not currentSeat then return end

	if input.KeyCode == Enum.KeyCode.LeftShift or input.KeyCode == Enum.KeyCode.RightShift then
		boosting = true
	elseif input.KeyCode == Enum.KeyCode.F or input.UserInputType == Enum.UserInputType.MouseButton1 then
		fireMountedCannon()
	end
end)

UserInputService.InputEnded:Connect(function(input)
	if input.KeyCode == Enum.KeyCode.LeftShift or input.KeyCode == Enum.KeyCode.RightShift then
		boosting = false
	end
end)

local function hookCharacter(char)
	local hum = char:WaitForChild("Humanoid", 10)
	if not hum then return end
	hum.Seated:Connect(function(active, seatPart)
		if active and seatPart and seatPart:IsA("VehicleSeat") and seatPart.Name == "DriveSeat" then
			currentSeat = seatPart
			currentModel = seatPart:FindFirstAncestorOfClass("Model")
			driveBar.Visible = true
		else
			if currentModel and currentModel.PrimaryPart then
				local lv = currentModel.PrimaryPart:FindFirstChild("DriveVelocity")
				local av = currentModel.PrimaryPart:FindFirstChild("TurnVelocity")
				if lv then lv.VectorVelocity = Vector3.zero end
				if av then av.AngularVelocity = Vector3.zero end
			end
			currentSeat = nil
			currentModel = nil
			boosting = false
			roadTurboUntil = 0
			driveBar.Visible = false
		end
	end)
end

if player.Character then hookCharacter(player.Character) end
player.CharacterAdded:Connect(hookCharacter)

-- Smooth 60fps arcade vehicle drive loop with Road Turbo Boost Pads!
RunService.Heartbeat:Connect(function()
	if not currentSeat or not currentModel or not currentModel.PrimaryPart then return end
	local chassis = currentModel.PrimaryPart
	local lv = chassis:FindFirstChild("DriveVelocity")
	local av = chassis:FindFirstChild("TurnVelocity")
	if not lv or not av then return end

	local now = os.clock()
	local cPos = chassis.Position
	for _, pad in ipairs(boostPadList) do
		if pad and pad.Parent then
			local dx = cPos.X - pad.Position.X
			local dz = cPos.Z - pad.Position.Z
			if (dx * dx + dz * dz) <= 144 then -- within 12 studs
				roadTurboUntil = now + 2.5
				break
			end
		end
	end

	local maxSpeed = currentModel:GetAttribute("MaxSpeed") or 56
	local boostSpeed = currentModel:GetAttribute("BoostSpeed") or 76
	local turnSpeed = currentModel:GetAttribute("TurnSpeed") or 2.4

	local throttle = currentSeat.ThrottleFloat
	local steer = currentSeat.SteerFloat

	local turboActive = now < roadTurboUntil
	local speed = boosting and boostSpeed or maxSpeed
	if turboActive then
		speed = speed * 1.35
	end

	local forward = chassis.CFrame.LookVector
	local flatForward = Vector3.new(forward.X, 0, forward.Z)
	if flatForward.Magnitude > 0.01 then
		flatForward = flatForward.Unit
	else
		flatForward = Vector3.new(0, 0, -1)
	end

	local targetVel = flatForward * (throttle * speed)
	lv.VectorVelocity = lv.VectorVelocity:Lerp(targetVel, 0.22)

	-- Reverse steering feels natural when backing up
	local turnSign = throttle < -0.1 and 1 or -1
	av.AngularVelocity = Vector3.new(0, steer * turnSpeed * turnSign, 0)

	if turboActive then
		boostBtn.BackgroundColor3 = Color3.fromRGB(45, 225, 255)
		boostBtn.Text = "⚡ TURBO!"
		st.Color = Color3.fromRGB(255, 235, 70)
	else
		boostBtn.BackgroundColor3 = boosting and Color3.fromRGB(255, 95, 50) or Color3.fromRGB(255, 165, 35)
		boostBtn.Text = "⚡ BOOST"
		st.Color = Color3.fromRGB(70, 220, 255)
	end
end)
