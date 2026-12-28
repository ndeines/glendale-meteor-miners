-- VehicleController.client.lua (StarterPlayer/StarterPlayerScripts/VehicleController)
-- Smooth, kid-friendly local driving controls (WASD/Arrows, Shift Boost, Click/F Blaster)
-- v5.1: Fixes on-screen BLAST button ground-aim bug (auto-aims forward/nearest monster!),
-- moves driveBar above Roblox's hotbar (zero overlap!), responsive mobile UIScale,
-- and adds Road Turbo FOV kick + momentum burst!

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local player = Players.LocalPlayer
local mouse = player:GetMouse()
local camera = workspace.CurrentCamera
local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local VehicleFire = Remotes:WaitForChild("VehicleFire")

local currentSeat = nil
local currentModel = nil
local boosting = false
local roadTurboUntil = 0
local boostPadList = {}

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

-- Sleek Driving Controls Bar positioned cleanly ABOVE Roblox's bottom-center hotbar!
local gui = Instance.new("ScreenGui")
gui.Name = "VehicleControlsHUD"
gui.ResetOnSpawn = false
gui.Parent = player:WaitForChild("PlayerGui")

local driveBar = Instance.new("Frame")
driveBar.AnchorPoint = Vector2.new(0.5, 1)
driveBar.Size = UDim2.new(0, 460, 0, 58)
driveBar.Position = UDim2.new(0.5, 0, 1, -86)
driveBar.BackgroundColor3 = Color3.fromRGB(20, 26, 44)
driveBar.BackgroundTransparency = 0.12
driveBar.Visible = false
driveBar.Parent = gui

local barScale = Instance.new("UIScale")
barScale.Parent = driveBar
local function updateBarScale()
	local vp = camera and camera.ViewportSize or Vector2.new(1280, 720)
	barScale.Scale = math.min(1, (vp.X - 24) / 480)
end
updateBarScale()
if camera then
	camera:GetPropertyChangedSignal("ViewportSize"):Connect(updateBarScale)
end

local c = Instance.new("UICorner")
c.CornerRadius = UDim.new(0, 16)
c.Parent = driveBar
local st = Instance.new("UIStroke")
st.Color = Color3.fromRGB(36, 195, 188)
st.Thickness = 2
st.Parent = driveBar

local isTouchOnly = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
local hintLbl = Instance.new("TextLabel")
hintLbl.Size = UDim2.new(0, 232, 1, -8)
hintLbl.Position = UDim2.new(0, 12, 0, 4)
hintLbl.BackgroundTransparency = 1
hintLbl.Text = isTouchOnly
	and "Ram Star-Ore (+25% Launch Bay)\nThumbstick Drive • Tap BLAST / BOOST!"
	or "Ram Star-Ore (+25% Launch Bay)\nWASD Drive • Shift Boost • Turbo Pads!"
hintLbl.TextColor3 = Color3.fromRGB(220, 244, 250)
hintLbl.Font = Enum.Font.GothamBold
hintLbl.TextSize = 11
hintLbl.TextWrapped = true
hintLbl.TextXAlignment = Enum.TextXAlignment.Left
hintLbl.Parent = driveBar

local fireBtn = Instance.new("TextButton")
fireBtn.Size = UDim2.new(0, 96, 0, 40)
fireBtn.Position = UDim2.new(0, 252, 0.5, -20)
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
boostBtn.Size = UDim2.new(0, 94, 0, 40)
boostBtn.Position = UDim2.new(0, 356, 0.5, -20)
boostBtn.BackgroundColor3 = Color3.fromRGB(255, 165, 35)
boostBtn.Text = "⚡ BOOST"
boostBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
boostBtn.Font = Enum.Font.FredokaOne
boostBtn.TextSize = 14
boostBtn.Parent = driveBar
local bc = Instance.new("UICorner")
bc.CornerRadius = UDim.new(0, 10)
bc.Parent = boostBtn

-- Smart forward target finder for mobile/UI button clicks (never shoots into the ground under the button!)
local function findForwardAimPos(chassis)
	local origin = chassis.Position + Vector3.new(0, 3, 0)
	local fwd = Vector3.new(chassis.CFrame.LookVector.X, 0, chassis.CFrame.LookVector.Z)
	if fwd.Magnitude < 0.01 then fwd = Vector3.new(0, 0, -1) else fwd = fwd.Unit end

	local monsters = workspace:FindFirstChild("SpaceMonsters")
	local bestPos = nil
	local bestDist = 165
	if monsters then
		for _, mob in ipairs(monsters:GetChildren()) do
			local body = mob.PrimaryPart
			if body and not mob:GetAttribute("Defeated") then
				local toMob = body.Position - origin
				local dist = toMob.Magnitude
				if dist < bestDist and dist > 4 then
					local flatDir = Vector3.new(toMob.X, 0, toMob.Z)
					if flatDir.Magnitude > 0.1 and flatDir.Unit:Dot(fwd) > 0.35 then
						bestDist = dist
						bestPos = body.Position
					end
				end
			end
		end
	end
	return bestPos or (origin + fwd * 110)
end

local function fireMountedCannon(fromButton)
	if not currentModel or not currentModel.PrimaryPart then return end
	local aimPos
	if fromButton then
		aimPos = findForwardAimPos(currentModel.PrimaryPart)
	else
		aimPos = mouse.Hit and mouse.Hit.Position or findForwardAimPos(currentModel.PrimaryPart)
	end
	VehicleFire:FireServer(aimPos)
end

fireBtn.MouseButton1Click:Connect(function()
	fireMountedCannon(true)
end)
boostBtn.MouseButton1Down:Connect(function() boosting = true end)
boostBtn.MouseButton1Up:Connect(function() boosting = false end)
boostBtn.MouseLeave:Connect(function() boosting = false end)

UserInputService.InputBegan:Connect(function(input, gameProcessed)
	if gameProcessed then return end
	if not currentSeat then return end

	if input.KeyCode == Enum.KeyCode.LeftShift or input.KeyCode == Enum.KeyCode.RightShift then
		boosting = true
	elseif input.KeyCode == Enum.KeyCode.F then
		fireMountedCannon(true)
	elseif input.UserInputType == Enum.UserInputType.MouseButton1 then
		fireMountedCannon(false)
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
			if camera then camera.FieldOfView = 70 end
			driveBar.Visible = false
		end
	end)
end

if player.Character then hookCharacter(player.Character) end
player.CharacterAdded:Connect(hookCharacter)

-- Smooth 60fps arcade vehicle drive loop with Road Turbo Boost Pads & FOV kick!
RunService.Heartbeat:Connect(function()
	if not currentSeat or not currentModel or not currentModel.PrimaryPart then return end
	local chassis = currentModel.PrimaryPart
	local lv = chassis:FindFirstChild("DriveVelocity")
	local av = chassis:FindFirstChild("TurnVelocity")
	if not lv or not av then return end

	local now = os.clock()
	local wasTurbo = now < roadTurboUntil
	local cPos = chassis.Position
	for _, pad in ipairs(boostPadList) do
		if pad and pad.Parent then
			local dx = cPos.X - pad.Position.X
			local dz = cPos.Z - pad.Position.Z
			if math.abs(cPos.Y - pad.Position.Y) <= 12 and (dx * dx + dz * dz) <= 144 then
				roadTurboUntil = now + 2.5
				if not wasTurbo then
					local ps = player:FindFirstChild("PlayerScripts")
					local cue = ps and ps:FindFirstChild("VSAAudioCue")
					if cue then
						cue:Fire(pad.Name == "BoostPad_SummitSkyJump" and "SkyJump" or "TurboBoost")
					end
				end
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
	local orbitalActive = workspace:GetAttribute("OrbitalBeaconActive") == true
	local speed = boosting and boostSpeed or maxSpeed
	if orbitalActive then
		speed = speed * 1.30
	end
	if turboActive then
		speed = speed * 1.35
		-- Keep gentle forward turbo momentum even if player briefly eases off W!
		if math.abs(throttle) < 0.05 then
			throttle = 0.75
		end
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

	local turnSign = throttle < -0.1 and 1 or -1
	av.AngularVelocity = Vector3.new(0, steer * turnSpeed * turnSign, 0)

	if camera then
		local targetFov = turboActive and 80 or ((boosting or orbitalActive) and math.abs(throttle) > 0.1 and 75 or 70)
		camera.FieldOfView = camera.FieldOfView + (targetFov - camera.FieldOfView) * 0.12
	end

	if turboActive then
		boostBtn.BackgroundColor3 = Color3.fromRGB(45, 225, 255)
		boostBtn.Text = "⚡ TURBO!"
		st.Color = Color3.fromRGB(255, 235, 70)
	elseif orbitalActive then
		boostBtn.BackgroundColor3 = boosting and Color3.fromRGB(255, 95, 50) or Color3.fromRGB(248, 195, 65)
		boostBtn.Text = "⚡ BOOST+"
		st.Color = Color3.fromRGB(248, 195, 65)
	else
		boostBtn.BackgroundColor3 = boosting and Color3.fromRGB(255, 95, 50) or Color3.fromRGB(255, 165, 35)
		boostBtn.Text = "⚡ BOOST"
		st.Color = Color3.fromRGB(36, 195, 188)
	end
end)
