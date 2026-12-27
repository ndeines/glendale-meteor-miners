-- ClientHUDAndShop.client.lua (StarterPlayer/StarterPlayerScripts/ClientHUDAndShop)
-- High-contrast, super-readable HUD, Glendale Zone Tracker, Dread Titan Boss Bar,
-- 4-Tab Shop (20 Vehicles, 20 Drills, 20 Blasters, 6 Leashes), and 60fps VisualFX!

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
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
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Parent = parent
	return s
end

local function formatNum(n)
	local s = tostring(math.floor(n or 0))
	while true do
		local k
		s, k = string.gsub(s, "^(-?%d+)(%d%d%d)", "%1,%2")
		if k == 0 then break end
	end
	return s
end

-- ScreenGui
local gui = Instance.new("ScreenGui")
gui.Name = "GlendaleMeteorHUD"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = false
gui.Parent = playerGui

-- TOP BAR: High-contrast Credits + Dog Pack + Glendale Zone
local topBar = Instance.new("Frame")
topBar.Name = "TopBar"
topBar.Size = UDim2.new(0, 560, 0, 56)
topBar.Position = UDim2.new(0.5, -280, 0, 10)
topBar.BackgroundColor3 = Color3.fromRGB(14, 18, 30)
topBar.BackgroundTransparency = 0.06
topBar.BorderSizePixel = 0
topBar.Parent = gui
corner(topBar, 14)
stroke(topBar, Color3.fromRGB(70, 175, 255), 2)

local creditsLabel = Instance.new("TextLabel")
creditsLabel.Name = "CreditsLabel"
creditsLabel.Size = UDim2.new(0.38, 0, 1, 0)
creditsLabel.Position = UDim2.new(0.03, 0, 0, 0)
creditsLabel.BackgroundTransparency = 1
creditsLabel.Text = "⭐ 0 Credits"
creditsLabel.TextColor3 = Color3.fromRGB(255, 224, 72)
creditsLabel.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
creditsLabel.TextStrokeTransparency = 0.25
creditsLabel.Font = Enum.Font.FredokaOne
creditsLabel.TextSize = 23
creditsLabel.TextXAlignment = Enum.TextXAlignment.Left
creditsLabel.Parent = topBar

local dogBadge = Instance.new("TextLabel")
dogBadge.Name = "DogBadge"
dogBadge.Size = UDim2.new(0.22, 0, 0, 30)
dogBadge.Position = UDim2.new(0.41, 0, 0.5, -15)
dogBadge.BackgroundColor3 = Color3.fromRGB(28, 42, 62)
dogBadge.Text = "🐕 0/1 Dogs"
dogBadge.TextColor3 = Color3.fromRGB(255, 232, 145)
dogBadge.Font = Enum.Font.GothamBold
dogBadge.TextSize = 13
dogBadge.Parent = topBar
corner(dogBadge, 8)
stroke(dogBadge, Color3.fromRGB(245, 190, 75), 1.5)

local zoneLabel = Instance.new("TextLabel")
zoneLabel.Name = "ZoneLabel"
zoneLabel.Size = UDim2.new(0.33, 0, 1, 0)
zoneLabel.Position = UDim2.new(0.65, 0, 0, 0)
zoneLabel.BackgroundTransparency = 1
zoneLabel.Text = "📍 Brand Blvd HQ"
zoneLabel.TextColor3 = Color3.fromRGB(200, 238, 255)
zoneLabel.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
zoneLabel.TextStrokeTransparency = 0.25
zoneLabel.Font = Enum.Font.GothamBold
zoneLabel.TextSize = 14
zoneLabel.TextXAlignment = Enum.TextXAlignment.Right
zoneLabel.Parent = topBar

-- Mini Compass Strip (with dark pill backing so it's legible against bright sky/grass!)
local compassPill = Instance.new("Frame")
compassPill.Size = UDim2.new(0, 520, 0, 24)
compassPill.Position = UDim2.new(0.5, -260, 0, 70)
compassPill.BackgroundColor3 = Color3.fromRGB(14, 18, 30)
compassPill.BackgroundTransparency = 0.25
compassPill.Parent = gui
corner(compassPill, 8)

local compassLabel = Instance.new("TextLabel")
compassLabel.Size = UDim2.new(1, -12, 1, 0)
compassLabel.Position = UDim2.new(0, 6, 0, 0)
compassLabel.BackgroundTransparency = 1
compassLabel.Text = "⬅ West: Mark Keppel  •  ⬆ North: Verdugo Hills  •  ➡ East: Nibley Park"
compassLabel.TextColor3 = Color3.fromRGB(235, 242, 255)
compassLabel.Font = Enum.Font.GothamBold
compassLabel.TextSize = 12
compassLabel.Parent = compassPill

-- NIBLEY PARK DREAD TITAN BOSS BAR
local bossFrame = Instance.new("Frame")
bossFrame.Name = "BossFrame"
bossFrame.Size = UDim2.new(0, 460, 0, 64)
bossFrame.Position = UDim2.new(0.5, -230, 0, 100)
bossFrame.BackgroundColor3 = Color3.fromRGB(32, 12, 18)
bossFrame.BackgroundTransparency = 0.05
bossFrame.Visible = false
bossFrame.Parent = gui
corner(bossFrame, 14)
stroke(bossFrame, Color3.fromRGB(255, 65, 50), 2.5)

local bossTitle = Instance.new("TextLabel")
bossTitle.Size = UDim2.new(1, -16, 0, 26)
bossTitle.Position = UDim2.new(0, 8, 0, 5)
bossTitle.BackgroundTransparency = 1
bossTitle.Text = "💀 OBSIDIAN DREAD TITAN AT NIBLEY PARK!"
bossTitle.TextColor3 = Color3.fromRGB(255, 115, 90)
bossTitle.TextStrokeTransparency = 0.15
bossTitle.Font = Enum.Font.FredokaOne
bossTitle.TextSize = 18
bossTitle.Parent = bossFrame

local bossBarBg = Instance.new("Frame")
bossBarBg.Size = UDim2.new(0.92, 0, 0, 19)
bossBarBg.Position = UDim2.new(0.04, 0, 0, 36)
bossBarBg.BackgroundColor3 = Color3.fromRGB(16, 8, 12)
bossBarBg.Parent = bossFrame
corner(bossBarBg, 8)

local bossBarFill = Instance.new("Frame")
bossBarFill.Size = UDim2.new(1, 0, 1, 0)
bossBarFill.BackgroundColor3 = Color3.fromRGB(235, 42, 42)
bossBarFill.Parent = bossBarBg
corner(bossBarFill, 8)

local bossHpText = Instance.new("TextLabel")
bossHpText.Size = UDim2.new(1, 0, 1, 0)
bossHpText.BackgroundTransparency = 1
bossHpText.Text = "2,200 / 2,200 HP"
bossHpText.TextColor3 = Color3.fromRGB(255, 255, 255)
bossHpText.TextStrokeTransparency = 0.25
bossHpText.Font = Enum.Font.GothamBold
bossHpText.TextSize = 12
bossHpText.Parent = bossBarBg

-- HIGH-CONTRAST LEFT-SIDE ACTION DOCK (Crystal-clear dark cards + bright accent stripes!)
local actionDock = Instance.new("Frame")
actionDock.Name = "ActionDock"
actionDock.Size = UDim2.new(0, 198, 0, 240)
actionDock.Position = UDim2.new(0, 14, 0.5, -120)
actionDock.BackgroundTransparency = 1
actionDock.Parent = gui

local dockLayout = Instance.new("UIListLayout")
dockLayout.Padding = UDim.new(0, 10)
dockLayout.Parent = actionDock

local function makeCrispButton(titleText, subText, accentColor, callback)
	local btn = Instance.new("TextButton")
	btn.Size = UDim2.new(1, 0, 0, 56)
	btn.BackgroundColor3 = Color3.fromRGB(14, 20, 34)
	btn.BackgroundTransparency = 0.04
	btn.Text = ""
	btn.AutoButtonColor = true
	btn.Parent = actionDock
	corner(btn, 12)
	stroke(btn, accentColor, 2.2)

	-- Colored left accent bar for instant visual recognition
	local stripe = Instance.new("Frame")
	stripe.Size = UDim2.new(0, 8, 1, -12)
	stripe.Position = UDim2.new(0, 6, 0, 6)
	stripe.BackgroundColor3 = accentColor
	stripe.BorderSizePixel = 0
	stripe.Parent = btn
	corner(stripe, 4)

	local tLbl = Instance.new("TextLabel")
	tLbl.Size = UDim2.new(1, -24, 0, 24)
	tLbl.Position = UDim2.new(0, 20, 0, 7)
	tLbl.BackgroundTransparency = 1
	tLbl.Text = titleText
	tLbl.TextColor3 = Color3.fromRGB(255, 255, 255)
	tLbl.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
	tLbl.TextStrokeTransparency = 0.2
	tLbl.Font = Enum.Font.GothamBlack
	tLbl.TextSize = 15
	tLbl.TextXAlignment = Enum.TextXAlignment.Left
	tLbl.Parent = btn

	local sLbl = Instance.new("TextLabel")
	sLbl.Size = UDim2.new(1, -24, 0, 18)
	sLbl.Position = UDim2.new(0, 20, 0, 31)
	sLbl.BackgroundTransparency = 1
	sLbl.Text = subText
	sLbl.TextColor3 = accentColor
	sLbl.Font = Enum.Font.GothamBold
	sLbl.TextSize = 12
	sLbl.TextXAlignment = Enum.TextXAlignment.Left
	sLbl.Parent = btn

	btn.MouseButton1Click:Connect(callback)
	return btn
end

-- TOAST MESSAGE BANNER
local toastLabel = Instance.new("TextLabel")
toastLabel.Size = UDim2.new(0, 480, 0, 44)
toastLabel.Position = UDim2.new(0.5, -240, 1, -135)
toastLabel.BackgroundColor3 = Color3.fromRGB(14, 20, 34)
toastLabel.BackgroundTransparency = 0.05
toastLabel.Text = ""
toastLabel.TextColor3 = Color3.fromRGB(255, 236, 115)
toastLabel.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
toastLabel.TextStrokeTransparency = 0.2
toastLabel.Font = Enum.Font.GothamBold
toastLabel.TextSize = 16
toastLabel.Visible = false
toastLabel.Parent = gui
corner(toastLabel, 12)
stroke(toastLabel, Color3.fromRGB(80, 205, 255), 2)

local toastToken = 0
local function showToast(msg)
	toastToken += 1
	local myToken = toastToken
	toastLabel.Text = msg
	toastLabel.Visible = true
	task.delay(3.4, function()
		if toastToken == myToken then
			toastLabel.Visible = false
		end
	end)
end

-- 4-TAB SHOP & GARAGE MODAL (20 Vehicles | 20 Drills | 20 Blasters | 6 Leashes)
local shopModal = Instance.new("Frame")
shopModal.Name = "ShopModal"
shopModal.Size = UDim2.new(0, 640, 0, 460)
shopModal.Position = UDim2.new(0.5, -320, 0.5, -230)
shopModal.BackgroundColor3 = Color3.fromRGB(14, 19, 32)
shopModal.Visible = false
shopModal.Parent = gui
corner(shopModal, 18)
stroke(shopModal, Color3.fromRGB(80, 195, 255), 2.5)

local shopHeader = Instance.new("TextLabel")
shopHeader.Size = UDim2.new(1, -70, 0, 46)
shopHeader.Position = UDim2.new(0, 18, 0, 6)
shopHeader.BackgroundTransparency = 1
shopHeader.Text = "GLENDALE HQ SHOP & GARAGE"
shopHeader.TextColor3 = Color3.fromRGB(255, 224, 75)
shopHeader.Font = Enum.Font.FredokaOne
shopHeader.TextSize = 23
shopHeader.TextXAlignment = Enum.TextXAlignment.Left
shopHeader.Parent = shopModal

local closeBtn = Instance.new("TextButton")
closeBtn.Size = UDim2.new(0, 38, 0, 38)
closeBtn.Position = UDim2.new(1, -48, 0, 10)
closeBtn.BackgroundColor3 = Color3.fromRGB(210, 55, 65)
closeBtn.Text = "X"
closeBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
closeBtn.Font = Enum.Font.GothamBlack
closeBtn.TextSize = 18
closeBtn.Parent = shopModal
corner(closeBtn, 10)
closeBtn.MouseButton1Click:Connect(function()
	shopModal.Visible = false
end)

local tabRow = Instance.new("Frame")
tabRow.Size = UDim2.new(1, -32, 0, 42)
tabRow.Position = UDim2.new(0, 16, 0, 56)
tabRow.BackgroundTransparency = 1
tabRow.Parent = shopModal

local tabLayout = Instance.new("UIListLayout")
tabLayout.FillDirection = Enum.FillDirection.Horizontal
tabLayout.Padding = UDim.new(0, 8)
tabLayout.Parent = tabRow

local listScroll = Instance.new("ScrollingFrame")
listScroll.Size = UDim2.new(1, -32, 1, -116)
listScroll.Position = UDim2.new(0, 16, 0, 106)
listScroll.BackgroundTransparency = 1
listScroll.ScrollBarThickness = 8
listScroll.ScrollBarImageColor3 = Color3.fromRGB(95, 195, 255)
listScroll.CanvasSize = UDim2.new(0, 0, 0, 400)
listScroll.Parent = shopModal

local listLayout = Instance.new("UIListLayout")
listLayout.Padding = UDim.new(0, 9)
listLayout.Parent = listScroll

local currentTab = "Vehicles"
local tabButtons = {}
local currentCredits = 0

local function hasOwnedVehicle(vId)
	local s = player:GetAttribute("OwnedVehicles") or ""
	return string.find(s, "," .. tostring(vId) .. ",", 1, true) ~= nil
end

local function rebuildShopList()
	for _, ch in ipairs(listScroll:GetChildren()) do
		if ch:IsA("Frame") then ch:Destroy() end
	end

	for tName, btn in pairs(tabButtons) do
		if tName == currentTab then
			btn.BackgroundColor3 = Color3.fromRGB(38, 138, 240)
			btn.TextColor3 = Color3.fromRGB(255, 255, 255)
		else
			btn.BackgroundColor3 = Color3.fromRGB(28, 36, 56)
			btn.TextColor3 = Color3.fromRGB(185, 205, 230)
		end
	end

	local drillLv = player:GetAttribute("DrillLevel") or 1
	local blasterLv = player:GetAttribute("BlasterLevel") or 1
	local leashLv = player:GetAttribute("LeashLevel") or 1
	local eqVeh = player:GetAttribute("EquippedVehicle") or 0

	local items = GameConfig[currentTab]
	if not items then return end

	for _, item in ipairs(items) do
		local card = Instance.new("Frame")
		card.Size = UDim2.new(1, -14, 0, 82)
		card.BackgroundColor3 = Color3.fromRGB(22, 30, 48)
		card.Parent = listScroll
		corner(card, 12)
		local accent = item.Color or item.BodyColor or Color3.fromRGB(80, 185, 255)
		stroke(card, accent, 1.8)

		-- Tier badge (#1 .. #20)
		local badge = Instance.new("TextLabel")
		badge.Size = UDim2.new(0, 42, 0, 26)
		badge.Position = UDim2.new(0, 10, 0, 10)
		badge.BackgroundColor3 = accent
		badge.Text = "#" .. tostring(item.Id)
		badge.TextColor3 = Color3.fromRGB(16, 20, 30)
		badge.Font = Enum.Font.GothamBlack
		badge.TextSize = 13
		badge.Parent = card
		corner(badge, 7)

		local titleSuffix = item.Class and ("  [" .. string.upper(item.Class) .. "]") or ""
		local nameLbl = Instance.new("TextLabel")
		nameLbl.Size = UDim2.new(0.60, 0, 0, 26)
		nameLbl.Position = UDim2.new(0, 60, 0, 10)
		nameLbl.BackgroundTransparency = 1
		nameLbl.Text = item.Name .. titleSuffix
		nameLbl.TextColor3 = Color3.fromRGB(255, 255, 255)
		nameLbl.Font = Enum.Font.GothamBlack
		nameLbl.TextSize = 15
		nameLbl.TextXAlignment = Enum.TextXAlignment.Left
		nameLbl.Parent = card

		local statsText = item.Desc
		if currentTab == "Vehicles" then
			statsText = string.format("Speed %d • Plow %d DMG • %d Seat(s) — %s", item.MaxSpeed, item.MineDamage, item.Seats, item.Desc)
		elseif currentTab == "Drills" then
			statsText = string.format("%d Mining Power • Range %d — %s", item.Damage, item.Range, item.Desc)
		elseif currentTab == "Blasters" then
			statsText = string.format("%d Power x%d Orbs — %s", item.Damage, item.Projectiles or 1, item.Desc)
		elseif currentTab == "Leashes" then
			statsText = string.format("Walk up to %d Dogs • %.1fx Pay — %s", item.MaxDogs, item.PayMultiplier, item.Desc)
		end

		local descLbl = Instance.new("TextLabel")
		descLbl.Size = UDim2.new(0.66, 0, 0, 38)
		descLbl.Position = UDim2.new(0, 12, 0, 40)
		descLbl.BackgroundTransparency = 1
		descLbl.Text = statsText
		descLbl.TextColor3 = Color3.fromRGB(195, 212, 235)
		descLbl.Font = Enum.Font.Gotham
		descLbl.TextSize = 12
		descLbl.TextWrapped = true
		descLbl.TextXAlignment = Enum.TextXAlignment.Left
		descLbl.Parent = card

		local buyBtn = Instance.new("TextButton")
		buyBtn.Size = UDim2.new(0, 148, 0, 46)
		buyBtn.Position = UDim2.new(1, -158, 0.5, -23)
		buyBtn.Font = Enum.Font.GothamBlack
		buyBtn.TextSize = 14
		buyBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
		buyBtn.TextStrokeTransparency = 0.35
		buyBtn.Parent = card
		corner(buyBtn, 10)

		local canAfford = currentCredits >= (item.Cost or 0)

		if currentTab == "Vehicles" then
			local owned = hasOwnedVehicle(item.Id)
			if owned and eqVeh == item.Id then
				buyBtn.Text = "SPAWN RIDE"
				buyBtn.BackgroundColor3 = Color3.fromRGB(34, 168, 95)
			elseif owned then
				buyBtn.Text = "EQUIP & SPAWN"
				buyBtn.BackgroundColor3 = Color3.fromRGB(40, 130, 225)
			else
				buyBtn.Text = "BUY  ⭐ " .. formatNum(item.Cost)
				buyBtn.BackgroundColor3 = canAfford and Color3.fromRGB(34, 168, 95) or Color3.fromRGB(72, 80, 98)
			end
			buyBtn.MouseButton1Click:Connect(function()
				ShopAction:FireServer("BuyOrEquipVehicle", item.Id)
			end)
		elseif currentTab == "Drills" then
			if drillLv >= item.Id then
				buyBtn.Text = drillLv == item.Id and "EQUIPPED" or "OWNED"
				buyBtn.BackgroundColor3 = Color3.fromRGB(54, 68, 92)
			else
				buyBtn.Text = "BUY  ⭐ " .. formatNum(item.Cost)
				buyBtn.BackgroundColor3 = canAfford and Color3.fromRGB(34, 168, 95) or Color3.fromRGB(72, 80, 98)
				buyBtn.MouseButton1Click:Connect(function()
					ShopAction:FireServer("BuyDrill", item.Id)
				end)
			end
		elseif currentTab == "Blasters" then
			if blasterLv >= item.Id then
				buyBtn.Text = blasterLv == item.Id and "EQUIPPED" or "OWNED"
				buyBtn.BackgroundColor3 = Color3.fromRGB(54, 68, 92)
			else
				buyBtn.Text = "BUY  ⭐ " .. formatNum(item.Cost)
				buyBtn.BackgroundColor3 = canAfford and Color3.fromRGB(34, 168, 95) or Color3.fromRGB(72, 80, 98)
				buyBtn.MouseButton1Click:Connect(function()
					ShopAction:FireServer("BuyBlaster", item.Id)
				end)
			end
		elseif currentTab == "Leashes" then
			if leashLv >= item.Id then
				buyBtn.Text = leashLv == item.Id and "EQUIPPED" or "OWNED"
				buyBtn.BackgroundColor3 = Color3.fromRGB(54, 68, 92)
			else
				buyBtn.Text = "BUY  ⭐ " .. formatNum(item.Cost)
				buyBtn.BackgroundColor3 = canAfford and Color3.fromRGB(34, 168, 95) or Color3.fromRGB(72, 80, 98)
				buyBtn.MouseButton1Click:Connect(function()
					ShopAction:FireServer("BuyLeash", item.Id)
				end)
			end
		end
	end

	listScroll.CanvasSize = UDim2.new(0, 0, 0, #items * 91 + 12)
end

for _, tabInfo in ipairs({
	{ Key = "Vehicles", Label = "🚗 Vehicles (20)" },
	{ Key = "Drills",   Label = "⛏ Drills (20)" },
	{ Key = "Blasters", Label = "🫧 Blasters (20)" },
	{ Key = "Leashes",  Label = "🐕 Leashes (6)" },
}) do
	local tb = Instance.new("TextButton")
	tb.Size = UDim2.new(0.24, 0, 1, 0)
	tb.Text = tabInfo.Label
	tb.TextColor3 = Color3.fromRGB(255, 255, 255)
	tb.Font = Enum.Font.GothamBlack
	tb.TextSize = 13
	tb.Parent = tabRow
	corner(tb, 10)
	tabButtons[tabInfo.Key] = tb
	tb.MouseButton1Click:Connect(function()
		currentTab = tabInfo.Key
		listScroll.CanvasPosition = Vector2.new(0, 0)
		rebuildShopList()
	end)
end

-- Left Dock High-Contrast Buttons!
makeCrispButton("SHOP & GARAGE", "20 Vehicles • Tools • Leashes", Color3.fromRGB(65, 185, 255), function()
	shopModal.Visible = not shopModal.Visible
	if shopModal.Visible then
		rebuildShopList()
	end
end)

makeCrispButton("SPAWN VEHICLE", "Call Your Equipped Ride", Color3.fromRGB(70, 235, 145), function()
	SpawnVehicle:FireServer()
end)

makeCrispButton("GO TO HQ", "Teleport to Brand Blvd", Color3.fromRGB(185, 125, 255), function()
	ShopAction:FireServer("TeleportHQ")
end)

local returnDogsBtn = makeCrispButton("RETURN DOGS", "Send Pack Back Home", Color3.fromRGB(255, 195, 65), function()
	ShopAction:FireServer("ReturnDogs")
end)
returnDogsBtn.Visible = false

-- Sync Dog Badge & Return Dogs Button
local function updateDogHUD()
	local walking = player:GetAttribute("WalkingDogs") or 0
	local leashLv = player:GetAttribute("LeashLevel") or 1
	local lCfg = GameConfig.Leashes[leashLv] or GameConfig.Leashes[1]
	dogBadge.Text = "🐕 " .. tostring(walking) .. "/" .. tostring(lCfg.MaxDogs) .. " Dogs"
	returnDogsBtn.Visible = walking > 0
end

player:GetAttributeChangedSignal("WalkingDogs"):Connect(updateDogHUD)
player:GetAttributeChangedSignal("LeashLevel"):Connect(updateDogHUD)
updateDogHUD()

-- Live Credits & Shop Sync
local function watchCredits()
	local ls = player:WaitForChild("leaderstats", 15)
	if not ls then return end
	local c = ls:WaitForChild("Credits", 15)
	if not c then return end
	local function update()
		currentCredits = c.Value
		creditsLabel.Text = "⭐ " .. formatNum(c.Value) .. " Credits"
		if shopModal.Visible then
			rebuildShopList()
		end
	end
	c.Changed:Connect(update)
	update()
end
task.spawn(watchCredits)

for _, attr in ipairs({ "DrillLevel", "BlasterLevel", "LeashLevel", "EquippedVehicle", "OwnedVehicles" }) do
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

BossAlert.OnClientEvent:Connect(function(kind, data)
	if kind == "Spawned" then
		bossFrame.Visible = true
		bossTitle.Text = "💀 " .. (data.Name or "OBSIDIAN DREAD TITAN") .. " AT NIBLEY PARK!"
		bossBarFill.Size = UDim2.new(1, 0, 1, 0)
		bossHpText.Text = formatNum(data.HP) .. " / " .. formatNum(data.MaxHP) .. " HP"
		showToast("💀 BOSS ALERT! The Obsidian Dread Titan invaded Nibley Park!")
	elseif kind == "Update" then
		bossFrame.Visible = true
		local ratio = math.clamp((data.HP or 0) / math.max(1, data.MaxHP or 1), 0, 1)
		bossBarFill.Size = UDim2.new(ratio, 0, 1, 0)
		bossHpText.Text = formatNum(data.HP) .. " / " .. formatNum(data.MaxHP) .. " HP"
	elseif kind == "Defeated" then
		bossFrame.Visible = false
		showToast("🏆 Dread Titan Banished! Huge Credits awarded to the team!")
	end
end)

-- Zone Tracker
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

-- Open Shop on glowing HQ ShopPad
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
			showToast("⭐ +" .. formatNum(data.Amount) .. " Credits — " .. data.Reason)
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
			bb.Size = UDim2.new(0, 120, 0, 34)
			bb.AlwaysOnTop = true
			bb.Parent = anchor

			local txt = Instance.new("TextLabel")
			txt.Size = UDim2.new(1, 0, 1, 0)
			txt.BackgroundTransparency = 1
			txt.Text = "+⭐" .. formatNum(data.Amount)
			txt.TextColor3 = Color3.fromRGB(255, 235, 70)
			txt.TextStrokeTransparency = 0.15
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

task.delay(1.5, function()
	showToast("☄ Mine meteors, battle Crater Monsters, or walk neighborhood dogs!")
end)
