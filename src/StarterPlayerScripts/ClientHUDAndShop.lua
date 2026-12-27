-- ClientHUDAndShop.lua (StarterPlayer/StarterPlayerScripts/ClientHUDAndShop)
-- Kid-friendly HUD, Glendale Zone Tracker, Nibley Park Boss Alert,
-- Upgrade Shop & Vehicle Garage UI, and snappy 60fps VisualFX renderer!

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local GameConfig = require(ReplicatedStorage:WaitForChild("GameConfig"))
local Remotes = ReplicatedStorage:WaitForChild("Remotes")

local ShopAction = Remotes:WaitForChild("ShopAction")
local SpawnVehicle = Remotes:WaitForChild("SpawnVehicle")
local BossAlert = Remotes:WaitForChild("BossAlert")
local VisualFX = Remotes:WaitForChild("VisualFX")

-- Helper UI constructors
local function corner(parent, r)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, r or 12)
	c.Parent = parent
	return c
end

local function stroke(parent, color, thickness)
	local s = Instance.new("UIStroke")
	s.Color = color or Color3.fromRGB(255, 255, 255)
	s.Thickness = thickness or 2
	s.Parent = parent
	return s
end

-- Build ScreenGui
local gui = Instance.new("ScreenGui")
gui.Name = "GlendaleMeteorHUD"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = false
gui.Parent = playerGui

-- TOP BAR: Credits + Current Glendale Zone
local topBar = Instance.new("Frame")
topBar.Name = "TopBar"
topBar.Size = UDim2.new(0, 480, 0, 56)
topBar.Position = UDim2.new(0.5, -240, 0, 10)
topBar.BackgroundColor3 = Color3.fromRGB(22, 28, 46)
topBar.BackgroundTransparency = 0.12
topBar.BorderSizePixel = 0
topBar.Parent = gui
corner(topBar, 16)
stroke(topBar, Color3.fromRGB(80, 195, 255), 2)

local creditsLabel = Instance.new("TextLabel")
creditsLabel.Name = "CreditsLabel"
creditsLabel.Size = UDim2.new(0.46, 0, 1, 0)
creditsLabel.Position = UDim2.new(0.03, 0, 0, 0)
creditsLabel.BackgroundTransparency = 1
creditsLabel.Text = "⭐ 0 Credits"
creditsLabel.TextColor3 = Color3.fromRGB(255, 225, 75)
creditsLabel.Font = Enum.Font.FredokaOne
creditsLabel.TextSize = 24
creditsLabel.TextXAlignment = Enum.TextXAlignment.Left
creditsLabel.Parent = topBar

local zoneLabel = Instance.new("TextLabel")
zoneLabel.Name = "ZoneLabel"
zoneLabel.Size = UDim2.new(0.48, 0, 1, 0)
zoneLabel.Position = UDim2.new(0.50, 0, 0, 0)
zoneLabel.BackgroundTransparency = 1
zoneLabel.Text = "📍 Brand Blvd HQ Plaza"
zoneLabel.TextColor3 = Color3.fromRGB(165, 235, 255)
zoneLabel.Font = Enum.Font.GothamBold
zoneLabel.TextSize = 16
zoneLabel.TextXAlignment = Enum.TextXAlignment.Right
zoneLabel.Parent = topBar

-- Mini Glendale Compass Hint under top bar
local compassLabel = Instance.new("TextLabel")
compassLabel.Size = UDim2.new(0, 480, 0, 22)
compassLabel.Position = UDim2.new(0.5, -240, 0, 70)
compassLabel.BackgroundTransparency = 1
compassLabel.Text = "⬅️ West: Mark Keppel   •   ⬆️ North: Verdugo Hills   •   ➡️ East: Nibley Park"
compassLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
compassLabel.TextStrokeTransparency = 0.35
compassLabel.Font = Enum.Font.GothamBold
compassLabel.TextSize = 12
compassLabel.Parent = gui

-- NIBLEY PARK BOSS BAR (hidden until Boss spawns!)
local bossFrame = Instance.new("Frame")
bossFrame.Name = "BossFrame"
bossFrame.Size = UDim2.new(0, 430, 0, 62)
bossFrame.Position = UDim2.new(0.5, -215, 0, 98)
bossFrame.BackgroundColor3 = Color3.fromRGB(48, 18, 62)
bossFrame.BackgroundTransparency = 0.08
bossFrame.Visible = false
bossFrame.Parent = gui
corner(bossFrame, 14)
stroke(bossFrame, Color3.fromRGB(255, 210, 60), 2.5)

local bossTitle = Instance.new("TextLabel")
bossTitle.Size = UDim2.new(1, -16, 0, 26)
bossTitle.Position = UDim2.new(0, 8, 0, 4)
bossTitle.BackgroundTransparency = 1
bossTitle.Text = "👑 NIBLEY PARK MEGA SLIME KING!"
bossTitle.TextColor3 = Color3.fromRGB(255, 230, 85)
bossTitle.Font = Enum.Font.FredokaOne
bossTitle.TextSize = 18
bossTitle.Parent = bossFrame

local bossBarBg = Instance.new("Frame")
bossBarBg.Size = UDim2.new(0.92, 0, 0, 18)
bossBarBg.Position = UDim2.new(0.04, 0, 0, 35)
bossBarBg.BackgroundColor3 = Color3.fromRGB(20, 12, 30)
bossBarBg.Parent = bossFrame
corner(bossBarBg, 8)

local bossBarFill = Instance.new("Frame")
bossBarFill.Size = UDim2.new(1, 0, 1, 0)
bossBarFill.BackgroundColor3 = Color3.fromRGB(255, 75, 215)
bossBarFill.Parent = bossBarBg
corner(bossBarFill, 8)

local bossHpText = Instance.new("TextLabel")
bossHpText.Size = UDim2.new(1, 0, 1, 0)
bossHpText.BackgroundTransparency = 1
bossHpText.Text = "1200 / 1200 HP"
bossHpText.TextColor3 = Color3.fromRGB(255, 255, 255)
bossHpText.Font = Enum.Font.GothamBold
bossHpText.TextSize = 12
bossHpText.Parent = bossBarBg

-- LEFT-SIDE QUICK ACTION BUTTONS (Big, colorful, impossible to miss!)
local actionCol = Instance.new("Frame")
actionCol.Size = UDim2.new(0, 172, 0, 180)
actionCol.Position = UDim2.new(0, 14, 0.5, -90)
actionCol.BackgroundTransparency = 1
actionCol.Parent = gui

local colLayout = Instance.new("UIListLayout")
colLayout.Padding = UDim.new(0, 10)
colLayout.Parent = actionCol

local function makeActionBtn(text, bgColor, callback)
	local btn = Instance.new("TextButton")
	btn.Size = UDim2.new(1, 0, 0, 48)
	btn.BackgroundColor3 = bgColor
	btn.Text = text
	btn.TextColor3 = Color3.fromRGB(255, 255, 255)
	btn.Font = Enum.Font.FredokaOne
	btn.TextSize = 18
	btn.AutoButtonColor = true
	btn.Parent = actionCol
	corner(btn, 14)
	stroke(btn, Color3.fromRGB(255, 255, 255), 2)
	btn.MouseButton1Click:Connect(callback)
	return btn
end

-- TOAST MESSAGE BANNER
local toastLabel = Instance.new("TextLabel")
toastLabel.Size = UDim2.new(0, 420, 0, 42)
toastLabel.Position = UDim2.new(0.5, -210, 1, -130)
toastLabel.BackgroundColor3 = Color3.fromRGB(20, 32, 56)
toastLabel.BackgroundTransparency = 0.1
toastLabel.Text = ""
toastLabel.TextColor3 = Color3.fromRGB(255, 240, 120)
toastLabel.Font = Enum.Font.FredokaOne
toastLabel.TextSize = 19
toastLabel.Visible = false
toastLabel.Parent = gui
corner(toastLabel, 12)
stroke(toastLabel, Color3.fromRGB(90, 215, 255), 2)

local toastToken = 0
local function showToast(msg)
	toastToken += 1
	local myToken = toastToken
	toastLabel.Text = msg
	toastLabel.Visible = true
	task.delay(3.2, function()
		if toastToken == myToken then
			toastLabel.Visible = false
		end
	end)
end

-- SHOP & GARAGE MODAL
local shopModal = Instance.new("Frame")
shopModal.Name = "ShopModal"
shopModal.Size = UDim2.new(0, 580, 0, 430)
shopModal.Position = UDim2.new(0.5, -290, 0.5, -215)
shopModal.BackgroundColor3 = Color3.fromRGB(18, 24, 42)
shopModal.Visible = false
shopModal.Parent = gui
corner(shopModal, 18)
stroke(shopModal, Color3.fromRGB(95, 205, 255), 3)

local shopHeader = Instance.new("TextLabel")
shopHeader.Size = UDim2.new(1, -60, 0, 48)
shopHeader.Position = UDim2.new(0, 18, 0, 6)
shopHeader.BackgroundTransparency = 1
shopHeader.Text = "🚀 GLENDALE HQ GARAGE & UPGRADES"
shopHeader.TextColor3 = Color3.fromRGB(255, 225, 80)
shopHeader.Font = Enum.Font.FredokaOne
shopHeader.TextSize = 22
shopHeader.TextXAlignment = Enum.TextXAlignment.Left
shopHeader.Parent = shopModal

local closeBtn = Instance.new("TextButton")
closeBtn.Size = UDim2.new(0, 38, 0, 38)
closeBtn.Position = UDim2.new(1, -48, 0, 10)
closeBtn.BackgroundColor3 = Color3.fromRGB(220, 65, 75)
closeBtn.Text = "✕"
closeBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
closeBtn.Font = Enum.Font.FredokaOne
closeBtn.TextSize = 20
closeBtn.Parent = shopModal
corner(closeBtn, 10)
closeBtn.MouseButton1Click:Connect(function()
	shopModal.Visible = false
end)

-- Shop Tabs: Vehicles | Drills | Blasters
local tabRow = Instance.new("Frame")
tabRow.Size = UDim2.new(1, -32, 0, 42)
tabRow.Position = UDim2.new(0, 16, 0, 58)
tabRow.BackgroundTransparency = 1
tabRow.Parent = shopModal

local tabLayout = Instance.new("UIListLayout")
tabLayout.FillDirection = Enum.FillDirection.Horizontal
tabLayout.Padding = UDim.new(0, 10)
tabLayout.Parent = tabRow

local listScroll = Instance.new("ScrollingFrame")
listScroll.Size = UDim2.new(1, -32, 1, -118)
listScroll.Position = UDim2.new(0, 16, 0, 108)
listScroll.BackgroundTransparency = 1
listScroll.ScrollBarThickness = 6
listScroll.CanvasSize = UDim2.new(0, 0, 0, 440)
listScroll.Parent = shopModal

local listLayout = Instance.new("UIListLayout")
listLayout.Padding = UDim.new(0, 10)
listLayout.Parent = listScroll

local currentTab = "Vehicles"
local tabButtons = {}

local function hasOwnedVehicle(vId)
	local s = player:GetAttribute("OwnedVehicles") or ""
	return string.find(s, tostring(vId) .. ",", 1, true) ~= nil
end

local function rebuildShopList()
	for _, ch in ipairs(listScroll:GetChildren()) do
		if ch:IsA("Frame") then ch:Destroy() end
	end

	for tName, btn in pairs(tabButtons) do
		btn.BackgroundColor3 = (tName == currentTab) and Color3.fromRGB(50, 150, 245) or Color3.fromRGB(36, 46, 74)
	end

	local drillLv = player:GetAttribute("DrillLevel") or 1
	local blasterLv = player:GetAttribute("BlasterLevel") or 1
	local eqVeh = player:GetAttribute("EquippedVehicle") or 0

	local items = GameConfig[currentTab]
	if not items then return end

	for _, item in ipairs(items) do
		local card = Instance.new("Frame")
		card.Size = UDim2.new(1, -10, 0, 86)
		card.BackgroundColor3 = Color3.fromRGB(30, 38, 64)
		card.Parent = listScroll
		corner(card, 12)
		stroke(card, item.Color or item.BodyColor or Color3.fromRGB(100, 180, 255), 2)

		local nameLbl = Instance.new("TextLabel")
		nameLbl.Size = UDim2.new(0.65, 0, 0, 28)
		nameLbl.Position = UDim2.new(0, 14, 0, 8)
		nameLbl.BackgroundTransparency = 1
		nameLbl.Text = item.Name
		nameLbl.TextColor3 = Color3.fromRGB(255, 255, 255)
		nameLbl.Font = Enum.Font.FredokaOne
		nameLbl.TextSize = 20
		nameLbl.TextXAlignment = Enum.TextXAlignment.Left
		nameLbl.Parent = card

		local statsText = item.Desc
		if currentTab == "Vehicles" then
			statsText = string.format("Speed %d • Plow %d DMG • %d Seat(s) — %s", item.MaxSpeed, item.MineDamage, item.Seats, item.Desc)
		elseif currentTab == "Drills" then
			statsText = string.format("%d Mining Power — %s", item.Damage, item.Desc)
		elseif currentTab == "Blasters" then
			statsText = string.format("%d Bubble Power (x%d) — %s", item.Damage, item.Projectiles or 1, item.Desc)
		end

		local descLbl = Instance.new("TextLabel")
		descLbl.Size = UDim2.new(0.66, 0, 0, 42)
		descLbl.Position = UDim2.new(0, 14, 0, 36)
		descLbl.BackgroundTransparency = 1
		descLbl.Text = statsText
		descLbl.TextColor3 = Color3.fromRGB(190, 210, 235)
		descLbl.Font = Enum.Font.Gotham
		descLbl.TextSize = 13
		descLbl.TextWrapped = true
		descLbl.TextXAlignment = Enum.TextXAlignment.Left
		descLbl.Parent = card

		local buyBtn = Instance.new("TextButton")
		buyBtn.Size = UDim2.new(0, 145, 0, 46)
		buyBtn.Position = UDim2.new(1, -158, 0.5, -23)
		buyBtn.Font = Enum.Font.FredokaOne
		buyBtn.TextSize = 17
		buyBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
		buyBtn.Parent = card
		corner(buyBtn, 12)

		if currentTab == "Vehicles" then
			local owned = hasOwnedVehicle(item.Id)
			if owned and eqVeh == item.Id then
				buyBtn.Text = "🚗 SPAWN"
				buyBtn.BackgroundColor3 = Color3.fromRGB(50, 195, 110)
			elseif owned then
				buyBtn.Text = "EQUIP & SPAWN"
				buyBtn.BackgroundColor3 = Color3.fromRGB(55, 155, 240)
			else
				buyBtn.Text = "⭐ " .. tostring(item.Cost)
				buyBtn.BackgroundColor3 = Color3.fromRGB(235, 145, 35)
			end
			buyBtn.MouseButton1Click:Connect(function()
				ShopAction:FireServer("BuyOrEquipVehicle", item.Id)
			end)
		elseif currentTab == "Drills" then
			if drillLv >= item.Id then
				buyBtn.Text = "✅ OWNED"
				buyBtn.BackgroundColor3 = Color3.fromRGB(70, 90, 115)
			else
				buyBtn.Text = "⭐ " .. tostring(item.Cost)
				buyBtn.BackgroundColor3 = Color3.fromRGB(235, 145, 35)
				buyBtn.MouseButton1Click:Connect(function()
					ShopAction:FireServer("BuyDrill", item.Id)
				end)
			end
		elseif currentTab == "Blasters" then
			if blasterLv >= item.Id then
				buyBtn.Text = "✅ OWNED"
				buyBtn.BackgroundColor3 = Color3.fromRGB(70, 90, 115)
			else
				buyBtn.Text = "⭐ " .. tostring(item.Cost)
				buyBtn.BackgroundColor3 = Color3.fromRGB(235, 145, 35)
				buyBtn.MouseButton1Click:Connect(function()
					ShopAction:FireServer("BuyBlaster", item.Id)
				end)
			end
		end
	end

	listScroll.CanvasSize = UDim2.new(0, 0, 0, #items * 98)
end

for _, tabInfo in ipairs({
	{ Key = "Vehicles", Label = "🚗 Vehicles" },
	{ Key = "Drills",   Label = "⛏️ Drills" },
	{ Key = "Blasters", Label = "🫧 Blasters" },
}) do
	local tb = Instance.new("TextButton")
	tb.Size = UDim2.new(0.32, 0, 1, 0)
	tb.Text = tabInfo.Label
	tb.TextColor3 = Color3.fromRGB(255, 255, 255)
	tb.Font = Enum.Font.FredokaOne
	tb.TextSize = 18
	tb.Parent = tabRow
	corner(tb, 10)
	tabButtons[tabInfo.Key] = tb
	tb.MouseButton1Click:Connect(function()
		currentTab = tabInfo.Key
		rebuildShopList()
	end)
end

-- Hook left quick action buttons
makeActionBtn("🛒 Garage & Shop", Color3.fromRGB(45, 150, 245), function()
	shopModal.Visible = not shopModal.Visible
	if shopModal.Visible then
		rebuildShopList()
	end
end)

makeActionBtn("🚗 Spawn Vehicle", Color3.fromRGB(50, 190, 115), function()
	SpawnVehicle:FireServer()
end)

makeActionBtn("🏠 Go to HQ", Color3.fromRGB(145, 85, 235), function()
	ShopAction:FireServer("TeleportHQ")
end)

-- Keep credits & shop live-synced
local function watchCredits()
	local ls = player:WaitForChild("leaderstats", 15)
	if not ls then return end
	local c = ls:WaitForChild("Credits", 15)
	if not c then return end
	local function update()
		creditsLabel.Text = "⭐ " .. tostring(c.Value) .. " Credits"
	end
	c.Changed:Connect(update)
	update()
end
task.spawn(watchCredits)

for _, attr in ipairs({ "DrillLevel", "BlasterLevel", "EquippedVehicle", "OwnedVehicles" }) do
	player:GetAttributeChangedSignal(attr):Connect(function()
		if shopModal.Visible then
			rebuildShopList()
		end
	end)
end

ShopAction.OnClientEvent:Connect(function(kind, msg)
	if kind == "Toast" and type(msg) == "string" then
		showToast(msg)
	end
end)

-- Nibley Park Boss Alert Handler
BossAlert.OnClientEvent:Connect(function(kind, data)
	if kind == "Spawned" then
		bossFrame.Visible = true
		bossTitle.Text = "👑 " .. (data.Name or "MEGA SLIME KING") .. " AT NIBLEY PARK!"
		bossBarFill.Size = UDim2.new(1, 0, 1, 0)
		bossHpText.Text = tostring(data.HP) .. " / " .. tostring(data.MaxHP) .. " HP"
		showToast("🌠 BOSS ALERT! Drive East to Nibley Park to team up!")
	elseif kind == "Update" then
		bossFrame.Visible = true
		local ratio = math.clamp((data.HP or 0) / math.max(1, data.MaxHP or 1), 0, 1)
		bossBarFill.Size = UDim2.new(ratio, 0, 1, 0)
		bossHpText.Text = tostring(data.HP) .. " / " .. tostring(data.MaxHP) .. " HP"
	elseif kind == "Defeated" then
		bossFrame.Visible = false
		showToast("🎉 Nibley Park Boss POPPED! Great teamwork!")
	end
end)

-- Update Current Glendale Zone every 0.35s
task.spawn(function()
	while true do
		task.wait(0.35)
		local char = player.Character
		local hrp = char and char:FindFirstChild("HumanoidRootPart")
		if hrp then
			local z = GameConfig.GetZoneAt(hrp.Position)
			zoneLabel.Text = "📍 " .. z.Name
			zoneLabel.TextColor3 = z.Color
		end
	end
end)

-- Also open Shop when player walks onto the glowing HQ Upgrade Pad!
task.spawn(function()
	local mapFolder = workspace:WaitForChild("GlendaleMap", 15)
	local hqFolder = mapFolder and mapFolder:FindFirstChild("BrandBlvdHQ")
	local pad = hqFolder and hqFolder:FindFirstChild("ShopPad")
	if pad and pad:IsA("BasePart") then
		local cooldown = 0
		pad.Touched:Connect(function(hit)
			if player.Character and hit:IsDescendantOf(player.Character) then
				if os.clock() - cooldown > 2.5 then
					cooldown = os.clock()
					shopModal.Visible = true
					rebuildShopList()
				end
			end
		end)
	end
end)

-- SNAPPY 60FPS CLIENT VISUAL EFFECTS
VisualFX.OnClientEvent:Connect(function(kind, data)
	if kind == "BubbleShot" then
		local orb = Instance.new("Part")
		orb.Shape = Enum.PartType.Ball
		orb.Size = Vector3.new(data.Radius * 2, data.Radius * 2, data.Radius * 2)
		orb.Color = data.Color
		orb.Material = Enum.Material.Neon
		orb.Transparency = 0.1
		orb.Anchored = true
		orb.CanCollide = false
		orb.CFrame = CFrame.new(data.From)
		orb.Parent = workspace

		local tw = TweenService:Create(orb, TweenInfo.new(data.Duration, Enum.EasingStyle.Linear), {
			Position = data.To,
		})
		tw:Play()
		tw.Completed:Connect(function()
			local pop = TweenService:Create(orb, TweenInfo.new(0.14), {
				Size = orb.Size * 2.1,
				Transparency = 1,
			})
			pop:Play()
			Debris:AddItem(orb, 0.16)
		end)

	elseif kind == "LaserBeam" then
		local dist = (data.To - data.From).Magnitude
		local beam = Instance.new("Part")
		beam.Size = Vector3.new(0.35, 0.35, dist)
		beam.Color = data.Color
		beam.Material = Enum.Material.Neon
		beam.Anchored = true
		beam.CanCollide = false
		beam.CFrame = CFrame.lookAt(data.From, data.To) * CFrame.new(0, 0, -dist / 2)
		beam.Parent = workspace
		TweenService:Create(beam, TweenInfo.new(0.18), { Transparency = 1 }):Play()
		Debris:AddItem(beam, 0.2)

	elseif kind == "MineSparks" then
		local p = Instance.new("Part")
		p.Size = Vector3.new(0.5, 0.5, 0.5)
		p.Transparency = 1
		p.Anchored = true
		p.CanCollide = false
		p.Position = data.Position
		p.Parent = workspace

		local em = Instance.new("ParticleEmitter")
		em.Color = ColorSequence.new(data.Color, Color3.fromRGB(255, 255, 255))
		em.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.9), NumberSequenceKeypoint.new(1, 0) })
		em.Speed = NumberRange.new(12, 24)
		em.Lifetime = NumberRange.new(0.25, 0.5)
		em.SpreadAngle = Vector2.new(180, 180)
		em.Parent = p
		em:Emit(14)
		Debris:AddItem(p, 0.7)

	elseif kind == "MeteorBurst" then
		local p = Instance.new("Part")
		p.Size = Vector3.new(1, 1, 1)
		p.Transparency = 1
		p.Anchored = true
		p.CanCollide = false
		p.Position = data.Position
		p.Parent = workspace

		local em = Instance.new("ParticleEmitter")
		em.Color = ColorSequence.new(data.Color, Color3.fromRGB(255, 240, 120))
		em.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1.8), NumberSequenceKeypoint.new(1, 0) })
		em.Speed = NumberRange.new(20, 46)
		em.Lifetime = NumberRange.new(0.45, 0.9)
		em.SpreadAngle = Vector2.new(180, 180)
		em.Parent = p
		em:Emit(38)
		Debris:AddItem(p, 1.1)

	elseif kind == "ImpactRing" then
		local ring = Instance.new("Part")
		ring.Shape = Enum.PartType.Cylinder
		ring.Size = Vector3.new(0.4, 2, 2)
		ring.Color = data.Color
		ring.Material = Enum.Material.Neon
		ring.Transparency = 0.25
		ring.Anchored = true
		ring.CanCollide = false
		ring.CFrame = CFrame.new(data.Position) * CFrame.Angles(0, 0, math.rad(90))
		ring.Parent = workspace
		local sz = data.Size or 14
		TweenService:Create(ring, TweenInfo.new(0.38, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			Size = Vector3.new(0.2, sz, sz),
			Transparency = 1,
		}):Play()
		Debris:AddItem(ring, 0.42)

	elseif kind == "CreditPopup" then
		if data.Reason and data.Reason ~= "" then
			showToast("⭐ +" .. tostring(data.Amount) .. " Credits — " .. data.Reason)
		end
		if data.Position then
			local anchor = Instance.new("Part")
			anchor.Size = Vector3.new(0.5, 0.5, 0.5)
			anchor.Transparency = 1
			anchor.Anchored = true
			anchor.CanCollide = false
			anchor.Position = data.Position + Vector3.new(0, 3, 0)
			anchor.Parent = workspace

			local bb = Instance.new("BillboardGui")
			bb.Size = UDim2.new(0, 110, 0, 34)
			bb.AlwaysOnTop = true
			bb.Parent = anchor

			local txt = Instance.new("TextLabel")
			txt.Size = UDim2.new(1, 0, 1, 0)
			txt.BackgroundTransparency = 1
			txt.Text = "+⭐" .. tostring(data.Amount)
			txt.TextColor3 = Color3.fromRGB(255, 235, 70)
			txt.TextStrokeTransparency = 0.2
			txt.Font = Enum.Font.FredokaOne
			txt.TextScaled = true
			txt.Parent = bb

			TweenService:Create(anchor, TweenInfo.new(0.9, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
				Position = anchor.Position + Vector3.new(0, 8, 0),
			}):Play()
			Debris:AddItem(anchor, 0.95)
		end
	end
end)

-- Friendly welcome toast when joining!
task.delay(1.5, function()
	showToast("☄️ Welcome to Glendale! Mine meteors & unlock bigger vehicles!")
end)
