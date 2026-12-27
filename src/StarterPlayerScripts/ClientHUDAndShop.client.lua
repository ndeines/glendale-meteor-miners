-- ClientHUDAndShop.client.lua (StarterPlayer/StarterPlayerScripts/ClientHUDAndShop)
-- Right-side HUD (US Cash Bill $ Counter, Meteor Piece Storage Bar, Location & Dog Pack),
-- Top-Center Boss & World Event Banners, Visual Icon Left Buttons, 5-Tab Shop (Vehicles,
-- Backpacks, Drills, Blasters, Leashes), and 60fps VisualFX + Event Sky FX!

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Lighting = game:GetService("Lighting")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local camera = workspace.CurrentCamera
local GameConfig = require(ReplicatedStorage:WaitForChild("GameConfig"))
local Remotes = ReplicatedStorage:WaitForChild("Remotes")

local ShopAction = Remotes:WaitForChild("ShopAction")
local SpawnVehicle = Remotes:WaitForChild("SpawnVehicle")
local BossAlert = Remotes:WaitForChild("BossAlert")
local WorldEvent = Remotes:WaitForChild("WorldEvent")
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

local function makeBox(parent, size, pos, color, radius)
	local f = Instance.new("Frame")
	f.Size = size
	f.Position = pos
	f.BackgroundColor3 = color
	f.BorderSizePixel = 0
	f.Parent = parent
	if radius then corner(f, radius) end
	return f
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

-- Crisp custom-drawn American Cash Dollar Bill Icon ($)!
local function drawAmericanCashIcon(container)
	-- Green US Dollar Bill rectangle with light sage inner border & bold $ medallion
	local bill = makeBox(container, UDim2.new(0, 36, 0, 22), UDim2.new(0.5, -18, 0.5, -11), Color3.fromRGB(48, 165, 76), 4)
	stroke(bill, Color3.fromRGB(210, 245, 200), 1.8)
	-- Inner light green oval/medallion
	local oval = makeBox(bill, UDim2.new(0, 14, 0, 14), UDim2.new(0.5, -7, 0.5, -7), Color3.fromRGB(215, 246, 205), 7)
	-- Crisp dark green "$" sign
	local dollar = Instance.new("TextLabel")
	dollar.Size = UDim2.new(1, 0, 1, 0)
	dollar.BackgroundTransparency = 1
	dollar.Text = "$"
	dollar.TextColor3 = Color3.fromRGB(22, 92, 42)
	dollar.Font = Enum.Font.GothamBlack
	dollar.TextSize = 13
	dollar.Parent = oval
end

-- Crisp custom-drawn Roblox UI icons for Left Action Buttons!
local function drawButtonIcon(container, iconKind)
	local dark = Color3.fromRGB(16, 22, 36)
	local white = Color3.fromRGB(255, 255, 255)
	local green = Color3.fromRGB(52, 185, 86)

	if iconKind == "shop" then
		makeBox(container, UDim2.new(0, 26, 0, 19), UDim2.new(0.5, -13, 0, 17), white, 4)
		local handle = makeBox(container, UDim2.new(0, 14, 0, 11), UDim2.new(0.5, -7, 0, 8), dark, 6)
		handle.BackgroundTransparency = 1
		stroke(handle, white, 2.5)
		local tag = Instance.new("TextLabel")
		tag.Size = UDim2.new(0, 16, 0, 16)
		tag.Position = UDim2.new(0.5, -8, 0, 18)
		tag.BackgroundTransparency = 1
		tag.Text = "$"
		tag.TextColor3 = green
		tag.Font = Enum.Font.GothamBlack
		tag.TextSize = 15
		tag.Parent = container

	elseif iconKind == "vehicle" then
		makeBox(container, UDim2.new(0, 16, 0, 9), UDim2.new(0.5, -10, 0, 10), white, 3)
		makeBox(container, UDim2.new(0, 28, 0, 10), UDim2.new(0.5, -14, 0, 17), white, 3)
		makeBox(container, UDim2.new(0, 8, 0, 5), UDim2.new(0.5, -3, 0, 12), Color3.fromRGB(30, 120, 180), 2)
		for _, wx in ipairs({ -12, 3 }) do
			local w = makeBox(container, UDim2.new(0, 10, 0, 10), UDim2.new(0.5, wx, 0, 24), dark, 5)
			makeBox(w, UDim2.new(0, 4, 0, 4), UDim2.new(0.5, -2, 0.5, -2), white, 2)
		end

	elseif iconKind == "hq" then
		makeBox(container, UDim2.new(0, 12, 0, 4), UDim2.new(0.5, -6, 0, 9), white, 2)
		makeBox(container, UDim2.new(0, 22, 0, 4), UDim2.new(0.5, -11, 0, 12), white, 2)
		makeBox(container, UDim2.new(0, 30, 0, 4), UDim2.new(0.5, -15, 0, 15), white, 2)
		makeBox(container, UDim2.new(0, 22, 0, 16), UDim2.new(0.5, -11, 0, 18), white, 2)
		makeBox(container, UDim2.new(0, 8, 0, 10), UDim2.new(0.5, -4, 0, 24), dark, 2)

	elseif iconKind == "dogs" then
		makeBox(container, UDim2.new(0, 14, 0, 11), UDim2.new(0.5, -7, 0, 21), dark, 5)
		for _, t in ipairs({ { -12, 14 }, { -5, 10 }, { 2, 10 }, { 8, 14 } }) do
			makeBox(container, UDim2.new(0, 6, 0, 7), UDim2.new(0.5, t[1], 0, t[2]), dark, 3)
		end
	end
end

-- ScreenGui
local gui = Instance.new("ScreenGui")
gui.Name = "GlendaleMeteorHUD"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = false
gui.Parent = playerGui

-- =====================================================================
-- TOP-CENTER: RESERVED EXCLUSIVELY FOR BOSS & WORLD EVENT BANNERS!
-- =====================================================================
local topCenterStack = Instance.new("Frame")
topCenterStack.Name = "TopCenterBanners"
topCenterStack.AnchorPoint = Vector2.new(0.5, 0)
topCenterStack.Size = UDim2.new(0, 470, 0, 145)
topCenterStack.Position = UDim2.new(0.5, 0, 0, 10)
topCenterStack.BackgroundTransparency = 1
topCenterStack.Parent = gui

local centerLayout = Instance.new("UIListLayout")
centerLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
centerLayout.Padding = UDim.new(0, 8)
centerLayout.Parent = topCenterStack

-- 1. NIBLEY PARK DREAD TITAN BOSS BANNER
local bossFrame = Instance.new("Frame")
bossFrame.Name = "BossFrame"
bossFrame.Size = UDim2.new(1, 0, 0, 64)
bossFrame.BackgroundColor3 = Color3.fromRGB(32, 12, 18)
bossFrame.BackgroundTransparency = 0.04
bossFrame.Visible = false
bossFrame.Parent = topCenterStack
corner(bossFrame, 14)
stroke(bossFrame, Color3.fromRGB(255, 65, 50), 2.5)

local bossTitle = Instance.new("TextLabel")
bossTitle.Size = UDim2.new(1, -16, 0, 26)
bossTitle.Position = UDim2.new(0, 8, 0, 5)
bossTitle.BackgroundTransparency = 1
bossTitle.Text = "OBSIDIAN DREAD TITAN AT NIBLEY PARK!"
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
bossHpText.TextStrokeTransparency = 0.2
bossHpText.Font = Enum.Font.GothamBold
bossHpText.TextSize = 12
bossHpText.Parent = bossBarBg

-- 2. WORLD EVENT BANNER (Meteor Shower / Alien UFO Invasion!)
local eventFrame = Instance.new("Frame")
eventFrame.Name = "WorldEventBanner"
eventFrame.Size = UDim2.new(1, 0, 0, 68)
eventFrame.BackgroundColor3 = Color3.fromRGB(20, 24, 48)
eventFrame.BackgroundTransparency = 0.04
eventFrame.Visible = false
eventFrame.Parent = topCenterStack
corner(eventFrame, 14)
local eventStroke = stroke(eventFrame, Color3.fromRGB(120, 185, 255), 2.5)

local eventTitle = Instance.new("TextLabel")
eventTitle.Size = UDim2.new(1, -16, 0, 24)
eventTitle.Position = UDim2.new(0, 8, 0, 5)
eventTitle.BackgroundTransparency = 1
eventTitle.Text = "METEOR SHOWER OVER GLENDALE!"
eventTitle.TextColor3 = Color3.fromRGB(255, 228, 95)
eventTitle.TextStrokeTransparency = 0.15
eventTitle.Font = Enum.Font.FredokaOne
eventTitle.TextSize = 18
eventTitle.Parent = eventFrame

local eventSub = Instance.new("TextLabel")
eventSub.Size = UDim2.new(1, -16, 0, 16)
eventSub.Position = UDim2.new(0, 8, 0, 29)
eventSub.BackgroundTransparency = 1
eventSub.Text = "2x METEOR VALUE ($)"
eventSub.TextColor3 = Color3.fromRGB(215, 238, 255)
eventSub.Font = Enum.Font.GothamBold
eventSub.TextSize = 12
eventSub.Parent = eventFrame

local eventBarBg = Instance.new("Frame")
eventBarBg.Size = UDim2.new(0.92, 0, 0, 12)
eventBarBg.Position = UDim2.new(0.04, 0, 0, 49)
eventBarBg.BackgroundColor3 = Color3.fromRGB(12, 16, 28)
eventBarBg.Parent = eventFrame
corner(eventBarBg, 6)

local eventBarFill = Instance.new("Frame")
eventBarFill.Size = UDim2.new(1, 0, 1, 0)
eventBarFill.BackgroundColor3 = Color3.fromRGB(95, 200, 255)
eventBarFill.Parent = eventBarBg
corner(eventBarFill, 6)

-- =====================================================================
-- RIGHT-SIDE HUD STACK: CASH ($) + CARGO STORAGE + LOCATION + DOGS + VAULT!
-- =====================================================================
local rightPanel = Instance.new("Frame")
rightPanel.Name = "RightStatusPanel"
rightPanel.AnchorPoint = Vector2.new(1, 0)
rightPanel.Size = UDim2.new(0, 252, 0, 305)
rightPanel.Position = UDim2.new(1, -14, 0, 148)
rightPanel.BackgroundTransparency = 1
rightPanel.Parent = gui

local function updateRightPanelPosition()
	local vp = camera and camera.ViewportSize or Vector2.new(1280, 720)
	if vp.X < 850 then
		rightPanel.Position = UDim2.new(1, -12, 0, 12)
	else
		rightPanel.Position = UDim2.new(1, -14, 0, 152)
	end
end
updateRightPanelPosition()
if camera then
	camera:GetPropertyChangedSignal("ViewportSize"):Connect(updateRightPanelPosition)
end

local rightLayout = Instance.new("UIListLayout")
rightLayout.HorizontalAlignment = Enum.HorizontalAlignment.Right
rightLayout.Padding = UDim.new(0, 7)
rightLayout.Parent = rightPanel

-- Right Card 1: US Cash ($) Counter with American Dollar Bill Icon + Rebirth Badge!
local cashCard = Instance.new("Frame")
cashCard.Size = UDim2.new(1, 0, 0, 48)
cashCard.BackgroundColor3 = Color3.fromRGB(14, 22, 32)
cashCard.BackgroundTransparency = 0.04
cashCard.Parent = rightPanel
corner(cashCard, 12)
stroke(cashCard, Color3.fromRGB(72, 220, 110), 2.2)

local cashIconHolder = Instance.new("Frame")
cashIconHolder.Size = UDim2.new(0, 42, 0, 32)
cashIconHolder.Position = UDim2.new(0, 8, 0.5, -16)
cashIconHolder.BackgroundTransparency = 1
cashIconHolder.Parent = cashCard
drawAmericanCashIcon(cashIconHolder)

local rebirthPill = Instance.new("TextLabel")
rebirthPill.Name = "RebirthPill"
rebirthPill.Size = UDim2.new(0, 36, 0, 22)
rebirthPill.Position = UDim2.new(0, 52, 0.5, -11)
rebirthPill.BackgroundColor3 = Color3.fromRGB(255, 195, 45)
rebirthPill.Text = "R1"
rebirthPill.TextColor3 = Color3.fromRGB(22, 18, 10)
rebirthPill.Font = Enum.Font.GothamBlack
rebirthPill.TextSize = 12
rebirthPill.Visible = false
rebirthPill.Parent = cashCard
corner(rebirthPill, 6)

local cashLabel = Instance.new("TextLabel")
cashLabel.Name = "CashLabel"
cashLabel.Size = UDim2.new(1, -60, 1, 0)
cashLabel.Position = UDim2.new(0, 52, 0, 0)
cashLabel.BackgroundTransparency = 1
cashLabel.Text = "$0"
cashLabel.TextColor3 = Color3.fromRGB(115, 250, 140)
cashLabel.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
cashLabel.TextStrokeTransparency = 0.2
cashLabel.Font = Enum.Font.FredokaOne
cashLabel.TextSize = 23
cashLabel.TextXAlignment = Enum.TextXAlignment.Right
cashLabel.Parent = cashCard

-- Right Card 2: Meteor Piece Storage / Cargo Bar!
local cargoCard = Instance.new("Frame")
cargoCard.Size = UDim2.new(1, 0, 0, 58)
cargoCard.BackgroundColor3 = Color3.fromRGB(14, 20, 34)
cargoCard.BackgroundTransparency = 0.04
cargoCard.Parent = rightPanel
corner(cargoCard, 12)
local cargoStroke = stroke(cargoCard, Color3.fromRGB(85, 205, 255), 2)

local cargoText = Instance.new("TextLabel")
cargoText.Size = UDim2.new(1, -18, 0, 22)
cargoText.Position = UDim2.new(0, 9, 0, 5)
cargoText.BackgroundTransparency = 1
cargoText.Text = "🎒 0 / 10 Pieces"
cargoText.TextColor3 = Color3.fromRGB(255, 255, 255)
cargoText.Font = Enum.Font.GothamBlack
cargoText.TextSize = 14
cargoText.TextXAlignment = Enum.TextXAlignment.Left
cargoText.Parent = cargoCard

local cargoValText = Instance.new("TextLabel")
cargoValText.Size = UDim2.new(1, -18, 0, 22)
cargoValText.Position = UDim2.new(0, 9, 0, 5)
cargoValText.BackgroundTransparency = 1
cargoValText.Text = "Worth $0"
cargoValText.TextColor3 = Color3.fromRGB(125, 250, 145)
cargoValText.Font = Enum.Font.GothamBold
cargoValText.TextSize = 13
cargoValText.TextXAlignment = Enum.TextXAlignment.Right
cargoValText.Parent = cargoCard

local cargoBarBg = Instance.new("Frame")
cargoBarBg.Size = UDim2.new(1, -18, 0, 14)
cargoBarBg.Position = UDim2.new(0, 9, 0, 31)
cargoBarBg.BackgroundColor3 = Color3.fromRGB(24, 32, 50)
cargoBarBg.Parent = cargoCard
corner(cargoBarBg, 7)

local cargoBarFill = Instance.new("Frame")
cargoBarFill.Size = UDim2.new(0, 0, 1, 0)
cargoBarFill.BackgroundColor3 = Color3.fromRGB(70, 210, 255)
cargoBarFill.Parent = cargoBarBg
corner(cargoBarFill, 7)

local cargoHint = Instance.new("TextLabel")
cargoHint.Size = UDim2.new(1, 0, 1, 0)
cargoHint.BackgroundTransparency = 1
cargoHint.Text = "Return to HQ Sell Pad"
cargoHint.TextColor3 = Color3.fromRGB(235, 245, 255)
cargoHint.TextStrokeTransparency = 0.35
cargoHint.Font = Enum.Font.GothamBold
cargoHint.TextSize = 10
cargoHint.Parent = cargoBarBg

-- Right Card 3: Glendale Zone + Compact Compass
local zoneCard = Instance.new("Frame")
zoneCard.Size = UDim2.new(1, 0, 0, 52)
zoneCard.BackgroundColor3 = Color3.fromRGB(14, 20, 34)
zoneCard.BackgroundTransparency = 0.04
zoneCard.Parent = rightPanel
corner(zoneCard, 12)
stroke(zoneCard, Color3.fromRGB(80, 195, 255), 1.8)

local zoneLabel = Instance.new("TextLabel")
zoneLabel.Name = "ZoneLabel"
zoneLabel.Size = UDim2.new(1, -20, 0, 23)
zoneLabel.Position = UDim2.new(0, 10, 0, 4)
zoneLabel.BackgroundTransparency = 1
zoneLabel.Text = "📍 Brand Blvd HQ Plaza"
zoneLabel.TextColor3 = Color3.fromRGB(185, 235, 255)
zoneLabel.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
zoneLabel.TextStrokeTransparency = 0.2
zoneLabel.Font = Enum.Font.GothamBlack
zoneLabel.TextSize = 14
zoneLabel.TextXAlignment = Enum.TextXAlignment.Right
zoneLabel.Parent = zoneCard

local compassLabel = Instance.new("TextLabel")
compassLabel.Size = UDim2.new(1, -20, 0, 18)
compassLabel.Position = UDim2.new(0, 10, 0, 29)
compassLabel.BackgroundTransparency = 1
compassLabel.Text = "W: Keppel • N: Verdugo • E: Nibley"
compassLabel.TextColor3 = Color3.fromRGB(180, 198, 225)
compassLabel.Font = Enum.Font.GothamBold
compassLabel.TextSize = 11
compassLabel.TextXAlignment = Enum.TextXAlignment.Right
compassLabel.Parent = zoneCard

-- Right Card 4: Dog Walking Pack Counter (+ Happy Pup Buff badge!)
local dogCard = Instance.new("Frame")
dogCard.Size = UDim2.new(1, 0, 0, 34)
dogCard.BackgroundColor3 = Color3.fromRGB(14, 20, 34)
dogCard.BackgroundTransparency = 0.04
dogCard.Parent = rightPanel
corner(dogCard, 10)
local dogStroke = stroke(dogCard, Color3.fromRGB(245, 190, 75), 1.8)

local dogBadge = Instance.new("TextLabel")
dogBadge.Name = "DogBadge"
dogBadge.Size = UDim2.new(1, -20, 1, 0)
dogBadge.Position = UDim2.new(0, 10, 0, 0)
dogBadge.BackgroundTransparency = 1
dogBadge.Text = "🐕 0/1 Dogs Walking"
dogBadge.TextColor3 = Color3.fromRGB(255, 232, 145)
dogBadge.Font = Enum.Font.GothamBold
dogBadge.TextSize = 12
dogBadge.TextXAlignment = Enum.TextXAlignment.Right
dogBadge.Parent = dogCard

-- Right Card 5: HQ Refinery Vault Counter (visible once Plot Dropper is unlocked!)
local vaultCard = Instance.new("Frame")
vaultCard.Size = UDim2.new(1, 0, 0, 34)
vaultCard.BackgroundColor3 = Color3.fromRGB(14, 24, 34)
vaultCard.BackgroundTransparency = 0.04
vaultCard.Visible = false
vaultCard.Parent = rightPanel
corner(vaultCard, 10)
stroke(vaultCard, Color3.fromRGB(70, 235, 145), 1.8)

local vaultBadge = Instance.new("TextLabel")
vaultBadge.Name = "VaultBadge"
vaultBadge.Size = UDim2.new(1, -20, 1, 0)
vaultBadge.Position = UDim2.new(0, 10, 0, 0)
vaultBadge.BackgroundTransparency = 1
vaultBadge.Text = "🏭 HQ Vault: $0 ($0/s)"
vaultBadge.TextColor3 = Color3.fromRGB(125, 255, 165)
vaultBadge.Font = Enum.Font.GothamBold
vaultBadge.TextSize = 12
vaultBadge.TextXAlignment = Enum.TextXAlignment.Right
vaultBadge.Parent = vaultCard

-- =====================================================================
-- LEFT-SIDE ACTION DOCK WITH CRISP VISUAL ICON BADGES!
-- =====================================================================
local actionDock = Instance.new("Frame")
actionDock.Name = "ActionDock"
actionDock.Size = UDim2.new(0, 230, 0, 265)
actionDock.Position = UDim2.new(0, 14, 0.5, -132)
actionDock.BackgroundTransparency = 1
actionDock.Parent = gui

local dockLayout = Instance.new("UIListLayout")
dockLayout.Padding = UDim.new(0, 10)
dockLayout.Parent = actionDock

local function makeVisualButton(iconKind, titleText, subText, accentColor, callback)
	local btn = Instance.new("TextButton")
	btn.Size = UDim2.new(1, 0, 0, 58)
	btn.BackgroundColor3 = Color3.fromRGB(14, 20, 34)
	btn.BackgroundTransparency = 0.04
	btn.Text = ""
	btn.AutoButtonColor = true
	btn.Parent = actionDock
	corner(btn, 13)
	stroke(btn, accentColor, 2.2)

	local iconTile = Instance.new("Frame")
	iconTile.Name = "IconTile"
	iconTile.Size = UDim2.new(0, 42, 0, 42)
	iconTile.Position = UDim2.new(0, 8, 0.5, -21)
	iconTile.BackgroundColor3 = accentColor
	iconTile.BorderSizePixel = 0
	iconTile.Parent = btn
	corner(iconTile, 10)
	drawButtonIcon(iconTile, iconKind)

	local tLbl = Instance.new("TextLabel")
	tLbl.Size = UDim2.new(1, -64, 0, 24)
	tLbl.Position = UDim2.new(0, 58, 0, 8)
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
	sLbl.Size = UDim2.new(1, -64, 0, 18)
	sLbl.Position = UDim2.new(0, 58, 0, 32)
	sLbl.BackgroundTransparency = 1
	sLbl.Text = subText
	sLbl.TextColor3 = accentColor
	sLbl.Font = Enum.Font.GothamBold
	sLbl.TextSize = 11
	sLbl.TextXAlignment = Enum.TextXAlignment.Left
	sLbl.Parent = btn

	btn.MouseButton1Click:Connect(callback)
	return btn
end

-- TOAST MESSAGE BANNER (positioned cleanly above driveBar & hotbar!)
local toastLabel = Instance.new("TextLabel")
toastLabel.AnchorPoint = Vector2.new(0.5, 1)
toastLabel.Size = UDim2.new(0, 520, 0, 44)
toastLabel.Position = UDim2.new(0.5, 0, 1, -154)
toastLabel.BackgroundColor3 = Color3.fromRGB(14, 20, 34)
toastLabel.BackgroundTransparency = 0.05
toastLabel.Text = ""
toastLabel.TextColor3 = Color3.fromRGB(145, 255, 165)
toastLabel.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
toastLabel.TextStrokeTransparency = 0.2
toastLabel.Font = Enum.Font.GothamBold
toastLabel.TextSize = 14
toastLabel.TextWrapped = true
toastLabel.Visible = false
toastLabel.Parent = gui
corner(toastLabel, 12)
stroke(toastLabel, Color3.fromRGB(72, 220, 110), 2)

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

-- 7-TAB SHOP, HQ PLOT & COSMIC REBIRTH MODAL (Responsive UIScale for Phones, Tablets & Desktops!)
local shopModal = Instance.new("Frame")
shopModal.Name = "ShopModal"
shopModal.AnchorPoint = Vector2.new(0.5, 0.5)
shopModal.Size = UDim2.new(0, 740, 0, 480)
shopModal.Position = UDim2.new(0.5, 0, 0.5, 0)
shopModal.BackgroundColor3 = Color3.fromRGB(14, 19, 32)
shopModal.Visible = false
shopModal.Parent = gui
corner(shopModal, 18)
stroke(shopModal, Color3.fromRGB(80, 195, 255), 2.5)

local shopScale = Instance.new("UIScale")
shopScale.Parent = shopModal
local function updateShopScale()
	local vp = camera and camera.ViewportSize or Vector2.new(1280, 720)
	shopScale.Scale = math.min(1, (vp.X - 24) / 740, (vp.Y - 24) / 480)
end
updateShopScale()
if camera then
	camera:GetPropertyChangedSignal("ViewportSize"):Connect(updateShopScale)
end

local shopHeader = Instance.new("TextLabel")
shopHeader.Size = UDim2.new(0.58, 0, 0, 46)
shopHeader.Position = UDim2.new(0, 18, 0, 6)
shopHeader.BackgroundTransparency = 1
shopHeader.Text = "GLENDALE HQ SHOP, PLOT & REBIRTH"
shopHeader.TextColor3 = Color3.fromRGB(115, 250, 140)
shopHeader.Font = Enum.Font.FredokaOne
shopHeader.TextSize = 21
shopHeader.TextXAlignment = Enum.TextXAlignment.Left
shopHeader.Parent = shopModal

-- Live Cash display right inside Shop header (always visible even on narrow screens!)
local shopCashPill = Instance.new("TextLabel")
shopCashPill.Name = "ShopCashPill"
shopCashPill.Size = UDim2.new(0, 185, 0, 34)
shopCashPill.Position = UDim2.new(1, -242, 0, 12)
shopCashPill.BackgroundColor3 = Color3.fromRGB(20, 44, 34)
shopCashPill.Text = "💵 $0"
shopCashPill.TextColor3 = Color3.fromRGB(125, 255, 145)
shopCashPill.Font = Enum.Font.FredokaOne
shopCashPill.TextSize = 18
shopCashPill.Parent = shopModal
corner(shopCashPill, 10)
stroke(shopCashPill, Color3.fromRGB(72, 220, 110), 1.8)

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

local tabRow = Instance.new("Frame")
tabRow.Size = UDim2.new(1, -32, 0, 40)
tabRow.Position = UDim2.new(0, 16, 0, 56)
tabRow.BackgroundTransparency = 1
tabRow.Parent = shopModal

local tabLayout = Instance.new("UIListLayout")
tabLayout.FillDirection = Enum.FillDirection.Horizontal
tabLayout.Padding = UDim.new(0, 5)
tabLayout.Parent = tabRow

local listScroll = Instance.new("ScrollingFrame")
listScroll.Size = UDim2.new(1, -32, 1, -114)
listScroll.Position = UDim2.new(0, 16, 0, 104)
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
local currentCash = 0
local rebirthConfirmUntil = 0
local livePlotStatsLbl = nil
local livePlotCollectBtn = nil

closeBtn.MouseButton1Click:Connect(function()
	shopModal.Visible = false
	rebirthConfirmUntil = 0
end)

local function hasOwnedVehicle(vId)
	local s = player:GetAttribute("OwnedVehicles") or ""
	return string.find(s, "," .. tostring(vId) .. ",", 1, true) ~= nil
end

local function makeCustomCard(height, accentColor)
	local card = Instance.new("Frame")
	card.Size = UDim2.new(1, -14, 0, height)
	card.BackgroundColor3 = Color3.fromRGB(22, 30, 48)
	card.Parent = listScroll
	corner(card, 12)
	stroke(card, accentColor or Color3.fromRGB(80, 195, 255), 1.8)
	return card
end

local function refreshPlotVaultInPlace()
	if not livePlotStatsLbl or not livePlotStatsLbl.Parent or not livePlotCollectBtn or not livePlotCollectBtn.Parent then
		return
	end
	local sellLv = player:GetAttribute("PlotSellLevel") or 0
	local sellMult = sellLv > 0 and GameConfig.PlotSellMults[sellLv] and GameConfig.PlotSellMults[sellLv].Mult or 1.0
	local vaultCash = player:GetAttribute("PlotVaultCash") or 0
	local plotRate = player:GetAttribute("PlotCashPerSec") or 0
	livePlotStatsLbl.Text = string.format(
		"Passive Rate: $%s/sec   •   HQ Sell Mult: %.2fx\nVault Ready: $%s  (Or step on your green HQ Vault Pad!)",
		formatNum(plotRate), sellMult, formatNum(vaultCash)
	)
	livePlotCollectBtn.BackgroundColor3 = vaultCash > 0 and Color3.fromRGB(36, 185, 95) or Color3.fromRGB(64, 74, 92)
	livePlotCollectBtn.Text = vaultCash > 0 and ("COLLECT $" .. formatNum(vaultCash)) or "VAULT EMPTY"
end

local function rebuildShopList()
	livePlotStatsLbl = nil
	livePlotCollectBtn = nil
	for _, ch in ipairs(listScroll:GetChildren()) do
		if ch:IsA("Frame") then ch:Destroy() end
	end

	for tName, btn in pairs(tabButtons) do
		if tName == currentTab then
			if tName == "Rebirth" then
				btn.BackgroundColor3 = Color3.fromRGB(235, 165, 35)
				btn.TextColor3 = Color3.fromRGB(20, 16, 10)
			elseif tName == "Plot" then
				btn.BackgroundColor3 = Color3.fromRGB(36, 178, 105)
				btn.TextColor3 = Color3.fromRGB(255, 255, 255)
			else
				btn.BackgroundColor3 = Color3.fromRGB(38, 138, 240)
				btn.TextColor3 = Color3.fromRGB(255, 255, 255)
			end
		else
			btn.BackgroundColor3 = Color3.fromRGB(28, 36, 56)
			btn.TextColor3 = Color3.fromRGB(185, 205, 230)
		end
	end

	local bpLv = player:GetAttribute("BackpackLevel") or 1
	local drillLv = player:GetAttribute("DrillLevel") or 1
	local blasterLv = player:GetAttribute("BlasterLevel") or 1
	local leashLv = player:GetAttribute("LeashLevel") or 1
	local eqVeh = player:GetAttribute("EquippedVehicle") or 0
	local dropLv = player:GetAttribute("PlotDropperLevel") or 0
	local sellLv = player:GetAttribute("PlotSellLevel") or 0
	local droneLv = player:GetAttribute("PlotDroneLevel") or 0
	local vaultCash = player:GetAttribute("PlotVaultCash") or 0
	local plotRate = player:GetAttribute("PlotCashPerSec") or 0
	local rebirths = player:GetAttribute("Rebirths") or 0

	-- =================================================================
	-- SPECIAL TAB 6: PERSONAL HQ REFINERY PLOT UPGRADES
	-- =================================================================
	if currentTab == "Plot" then
		local sellMult = sellLv > 0 and GameConfig.PlotSellMults[sellLv] and GameConfig.PlotSellMults[sellLv].Mult or 1.0

		local summaryCard = makeCustomCard(88, Color3.fromRGB(70, 235, 135))
		local sTitle = Instance.new("TextLabel")
		sTitle.Size = UDim2.new(0.68, 0, 0, 28)
		sTitle.Position = UDim2.new(0, 14, 0, 10)
		sTitle.BackgroundTransparency = 1
		sTitle.Text = "🏭 YOUR HQ REFINERY PLOT"
		sTitle.TextColor3 = Color3.fromRGB(125, 255, 165)
		sTitle.Font = Enum.Font.FredokaOne
		sTitle.TextSize = 20
		sTitle.TextXAlignment = Enum.TextXAlignment.Left
		sTitle.Parent = summaryCard

		local sStats = Instance.new("TextLabel")
		sStats.Size = UDim2.new(0.68, 0, 0, 40)
		sStats.Position = UDim2.new(0, 14, 0, 40)
		sStats.BackgroundTransparency = 1
		sStats.Text = string.format(
			"Passive Rate: $%s/sec   •   HQ Sell Mult: %.2fx\nVault Ready: $%s  (Or step on your green HQ Vault Pad!)",
			formatNum(plotRate), sellMult, formatNum(vaultCash)
		)
		sStats.TextColor3 = Color3.fromRGB(215, 235, 245)
		sStats.Font = Enum.Font.GothamBold
		sStats.TextSize = 12
		sStats.TextWrapped = true
		sStats.TextXAlignment = Enum.TextXAlignment.Left
		sStats.Parent = summaryCard
		livePlotStatsLbl = sStats

		local collectBtn = Instance.new("TextButton")
		collectBtn.Size = UDim2.new(0, 170, 0, 50)
		collectBtn.Position = UDim2.new(1, -184, 0.5, -25)
		collectBtn.BackgroundColor3 = vaultCash > 0 and Color3.fromRGB(36, 185, 95) or Color3.fromRGB(64, 74, 92)
		collectBtn.Text = vaultCash > 0 and ("COLLECT $" .. formatNum(vaultCash)) or "VAULT EMPTY"
		collectBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
		collectBtn.Font = Enum.Font.GothamBlack
		collectBtn.TextSize = 14
		collectBtn.Parent = summaryCard
		corner(collectBtn, 10)
		collectBtn.MouseButton1Click:Connect(function()
			ShopAction:FireServer("CollectPlotVault")
		end)
		livePlotCollectBtn = collectBtn

		local function addPlotTrack(icon, trackName, curLv, maxLv, tableCfg, actionName, accentColor, lockedReason)
			local nextCfg = tableCfg[curLv + 1]
			local card = makeCustomCard(86, accentColor)

			local badge = Instance.new("TextLabel")
			badge.Size = UDim2.new(0, 72, 0, 26)
			badge.Position = UDim2.new(0, 12, 0, 10)
			badge.BackgroundColor3 = accentColor
			badge.Text = "LV " .. tostring(curLv) .. "/" .. tostring(maxLv)
			badge.TextColor3 = Color3.fromRGB(16, 20, 30)
			badge.Font = Enum.Font.GothamBlack
			badge.TextSize = 12
			badge.Parent = card
			corner(badge, 7)

			local nameLbl = Instance.new("TextLabel")
			nameLbl.Size = UDim2.new(1, -280, 0, 26)
			nameLbl.Position = UDim2.new(0, 92, 0, 10)
			nameLbl.BackgroundTransparency = 1
			nameLbl.Text = icon .. " " .. trackName .. (nextCfg and (" → " .. nextCfg.Name) or " (MAXED!)")
			nameLbl.TextColor3 = Color3.fromRGB(255, 255, 255)
			nameLbl.Font = Enum.Font.GothamBlack
			nameLbl.TextSize = 13
			nameLbl.TextTruncate = Enum.TextTruncate.AtEnd
			nameLbl.TextXAlignment = Enum.TextXAlignment.Left
			nameLbl.Parent = card

			local descLbl = Instance.new("TextLabel")
			descLbl.Size = UDim2.new(1, -200, 0, 38)
			descLbl.Position = UDim2.new(0, 12, 0, 42)
			descLbl.BackgroundTransparency = 1
			descLbl.Text = nextCfg and nextCfg.Desc or "Maximum level reached! Cosmic Rebirth multiplies this even further!"
			descLbl.TextColor3 = Color3.fromRGB(195, 215, 238)
			descLbl.Font = Enum.Font.Gotham
			descLbl.TextSize = 12
			descLbl.TextWrapped = true
			descLbl.TextXAlignment = Enum.TextXAlignment.Left
			descLbl.Parent = card

			local buyBtn = Instance.new("TextButton")
			buyBtn.Size = UDim2.new(0, 168, 0, 48)
			buyBtn.Position = UDim2.new(1, -180, 0.5, -24)
			buyBtn.Font = Enum.Font.GothamBlack
			buyBtn.TextSize = 13
			buyBtn.TextWrapped = true
			buyBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
			buyBtn.Parent = card
			corner(buyBtn, 10)

			if not nextCfg then
				buyBtn.Text = "MAXED!"
				buyBtn.BackgroundColor3 = Color3.fromRGB(54, 68, 92)
			elseif lockedReason then
				buyBtn.Text = lockedReason
				buyBtn.BackgroundColor3 = Color3.fromRGB(64, 70, 86)
			else
				local canAfford = currentCash >= nextCfg.Cost
				buyBtn.Text = "UPGRADE $" .. formatNum(nextCfg.Cost)
				buyBtn.BackgroundColor3 = canAfford and Color3.fromRGB(34, 168, 95) or Color3.fromRGB(72, 80, 98)
				buyBtn.MouseButton1Click:Connect(function()
					ShopAction:FireServer(actionName, nextCfg.Id)
				end)
			end
		end

		addPlotTrack("⚡", "Auto-Dropper", dropLv, #GameConfig.PlotDroppers, GameConfig.PlotDroppers, "BuyPlotDropper", Color3.fromRGB(75, 215, 255), nil)
		addPlotTrack("💎", "Sell Multiplier", sellLv, #GameConfig.PlotSellMults, GameConfig.PlotSellMults, "BuyPlotSell", Color3.fromRGB(255, 210, 65), nil)
		local droneLock = dropLv <= 0 and "NEED DROPPER\nLV 1 FIRST" or nil
		addPlotTrack("🛸", "Orbiting Drones", droneLv, #GameConfig.PlotDrones, GameConfig.PlotDrones, "BuyPlotDrone", Color3.fromRGB(215, 110, 255), droneLock)

		listScroll.CanvasSize = UDim2.new(0, 0, 0, 390)
		return
	end

	-- =================================================================
	-- SPECIAL TAB 7: COSMIC REBIRTH (SOFT RESET + PERMANENT PERKS!)
	-- =================================================================
	if currentTab == "Rebirth" then
		local nextCost = GameConfig.GetRebirthCost(rebirths)
		local curCashM = GameConfig.GetRebirthCashMult(rebirths)
		local nxtCashM = GameConfig.GetRebirthCashMult(rebirths + 1)
		local curPieceM = GameConfig.GetRebirthPieceMult(rebirths)
		local nxtPieceM = GameConfig.GetRebirthPieceMult(rebirths + 1)

		local rankCard = makeCustomCard(104, Color3.fromRGB(255, 205, 55))
		local rTitle = Instance.new("TextLabel")
		rTitle.Size = UDim2.new(1, -24, 0, 30)
		rTitle.Position = UDim2.new(0, 14, 0, 8)
		rTitle.BackgroundTransparency = 1
		rTitle.Text = "✨ COSMIC REBIRTH RANK: R" .. tostring(rebirths)
		rTitle.TextColor3 = Color3.fromRGB(255, 225, 85)
		rTitle.Font = Enum.Font.FredokaOne
		rTitle.TextSize = 22
		rTitle.TextXAlignment = Enum.TextXAlignment.Left
		rTitle.Parent = rankCard

		local rStats = Instance.new("TextLabel")
		rStats.Size = UDim2.new(1, -24, 0, 56)
		rStats.Position = UDim2.new(0, 14, 0, 40)
		rStats.BackgroundTransparency = 1
		rStats.Text = string.format(
			"Permanent Cash Multiplier:  %.2fx  →  %.2fx  (+75%% every Rebirth!)\nPermanent Meteor Pieces:    %.2fx  →  %.2fx  (+35%% every Rebirth!)",
			curCashM, nxtCashM, curPieceM, nxtPieceM
		)
		rStats.TextColor3 = Color3.fromRGB(230, 242, 255)
		rStats.Font = Enum.Font.GothamBold
		rStats.TextSize = 13
		rStats.TextWrapped = true
		rStats.TextXAlignment = Enum.TextXAlignment.Left
		rStats.Parent = rankCard

		local perksCard = makeCustomCard(104, Color3.fromRGB(160, 120, 255))
		local pTitle = Instance.new("TextLabel")
		pTitle.Size = UDim2.new(1, -24, 0, 24)
		pTitle.Position = UDim2.new(0, 14, 0, 8)
		pTitle.BackgroundTransparency = 1
		pTitle.Text = "🏆 PERMANENT MILESTONE PERKS (NEVER RESET!)"
		pTitle.TextColor3 = Color3.fromRGB(205, 175, 255)
		pTitle.Font = Enum.Font.GothamBlack
		pTitle.TextSize = 13
		pTitle.TextXAlignment = Enum.TextXAlignment.Left
		pTitle.Parent = perksCard

		local pList = Instance.new("TextLabel")
		pList.Size = UDim2.new(1, -24, 0, 66)
		pList.Position = UDim2.new(0, 14, 0, 32)
		pList.BackgroundTransparency = 1
		pList.Text = string.format(
			"%s Rebirth 1:  +15%% Permanent Walk & Vehicle Speed!\n%s Rebirth 2:  Keep Upgraded Dog Leashes Forever!\n%s Rebirth 3:  +25%% Permanent HQ Sell Bonus on every load!",
			rebirths >= 1 and "✅" or "🔒",
			rebirths >= 2 and "✅" or "🔒",
			rebirths >= 3 and "✅" or "🔒"
		)
		pList.TextColor3 = Color3.fromRGB(220, 232, 250)
		pList.Font = Enum.Font.GothamBold
		pList.TextSize = 12
		pList.TextXAlignment = Enum.TextXAlignment.Left
		pList.Parent = perksCard

		local actionCard = makeCustomCard(112, Color3.fromRGB(255, 145, 55))
		local aInfo = Instance.new("TextLabel")
		aInfo.Size = UDim2.new(0.62, 0, 0, 92)
		aInfo.Position = UDim2.new(0, 14, 0, 10)
		aInfo.BackgroundTransparency = 1
		aInfo.Text = "Resets Cash, Pieces, Drills, Packs, Blasters, Vehicles & HQ Plot — so you can climb back way faster with permanent multipliers & [R" .. tostring(rebirths + 1) .. "] badge!\n\nNext Rebirth Cost: $" .. formatNum(nextCost)
		aInfo.TextColor3 = Color3.fromRGB(235, 220, 200)
		aInfo.Font = Enum.Font.GothamBold
		aInfo.TextSize = 12
		aInfo.TextWrapped = true
		aInfo.TextXAlignment = Enum.TextXAlignment.Left
		aInfo.Parent = actionCard

		local canRebirth = currentCash >= nextCost
		local confirming = os.clock() < rebirthConfirmUntil
		local rbBtn = Instance.new("TextButton")
		rbBtn.Size = UDim2.new(0, 215, 0, 58)
		rbBtn.Position = UDim2.new(1, -229, 0.5, -29)
		rbBtn.Font = Enum.Font.GothamBlack
		rbBtn.TextSize = 14
		rbBtn.TextWrapped = true
		rbBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
		rbBtn.Parent = actionCard
		corner(rbBtn, 12)

		if not canRebirth then
			rbBtn.Text = "NEED $" .. formatNum(nextCost - currentCash) .. " MORE"
			rbBtn.BackgroundColor3 = Color3.fromRGB(68, 74, 92)
		elseif confirming then
			rbBtn.Text = "CLICK AGAIN TO\nCONFIRM REBIRTH!"
			rbBtn.BackgroundColor3 = Color3.fromRGB(235, 85, 45)
		else
			rbBtn.Text = "✨ REBIRTH\n($" .. formatNum(nextCost) .. ")"
			rbBtn.BackgroundColor3 = Color3.fromRGB(36, 180, 95)
		end

		rbBtn.MouseButton1Click:Connect(function()
			if currentCash < nextCost then
				showToast("Need $" .. formatNum(nextCost - currentCash) .. " more Cash to Rebirth!")
				return
			end
			if os.clock() < rebirthConfirmUntil then
				rebirthConfirmUntil = 0
				ShopAction:FireServer("PerformRebirth")
			else
				rebirthConfirmUntil = os.clock() + 5.0
				rebuildShopList()
				task.delay(5.1, function()
					if shopModal.Visible and currentTab == "Rebirth" and os.clock() >= rebirthConfirmUntil then
						rebuildShopList()
					end
				end)
			end
		end)

		listScroll.CanvasSize = UDim2.new(0, 0, 0, 355)
		return
	end

	-- =================================================================
	-- STANDARD ITEM TABS: Vehicles | Backpacks | Drills | Blasters | Leashes
	-- =================================================================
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
		nameLbl.Size = UDim2.new(0.62, 0, 0, 26)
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
			statsText = string.format(
				"+%s Cargo • %.1fx Scoop • Speed %d • Plow %d DMG • %d Seat(s)",
				formatNum(item.StorageCapacity or 0), item.YieldMult or 1.0, item.MaxSpeed, item.MineDamage, item.Seats
			)
		elseif currentTab == "Backpacks" then
			statsText = string.format("Holds %s Meteor Pieces — %s", formatNum(item.Capacity), item.Desc)
		elseif currentTab == "Drills" then
			statsText = string.format("%d Power • %.1fx Piece Yield • Range %d — %s", item.Damage, item.YieldMult or 1.0, item.Range, item.Desc)
		elseif currentTab == "Blasters" then
			statsText = string.format("%d Power x%d Orbs (Monsters & Bosses Only) — %s", item.Damage, item.Projectiles or 1, item.Desc)
		elseif currentTab == "Leashes" then
			statsText = string.format("Walk up to %d Dogs • %.2fx Pay (+20%% HQ Sell Buff) — %s", item.MaxDogs, item.PayMultiplier, item.Desc)
		end

		local descLbl = Instance.new("TextLabel")
		descLbl.Size = UDim2.new(0.68, 0, 0, 38)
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
		buyBtn.Size = UDim2.new(0, 152, 0, 46)
		buyBtn.Position = UDim2.new(1, -162, 0.5, -23)
		buyBtn.Font = Enum.Font.GothamBlack
		buyBtn.TextSize = 14
		buyBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
		buyBtn.TextStrokeTransparency = 0.35
		buyBtn.Parent = card
		corner(buyBtn, 10)

		local canAfford = currentCash >= (item.Cost or 0)

		if currentTab == "Vehicles" then
			local owned = hasOwnedVehicle(item.Id)
			if owned and eqVeh == item.Id then
				buyBtn.Text = "SPAWN RIDE"
				buyBtn.BackgroundColor3 = Color3.fromRGB(34, 168, 95)
			elseif owned then
				buyBtn.Text = "EQUIP & SPAWN"
				buyBtn.BackgroundColor3 = Color3.fromRGB(40, 130, 225)
			else
				buyBtn.Text = "BUY  $" .. formatNum(item.Cost)
				buyBtn.BackgroundColor3 = canAfford and Color3.fromRGB(34, 168, 95) or Color3.fromRGB(72, 80, 98)
			end
			buyBtn.MouseButton1Click:Connect(function()
				ShopAction:FireServer("BuyOrEquipVehicle", item.Id)
				if owned or canAfford then
					shopModal.Visible = false
					rebirthConfirmUntil = 0
				end
			end)
		elseif currentTab == "Backpacks" then
			if bpLv >= item.Id then
				buyBtn.Text = bpLv == item.Id and "EQUIPPED" or "OWNED"
				buyBtn.BackgroundColor3 = Color3.fromRGB(54, 68, 92)
			else
				buyBtn.Text = "BUY  $" .. formatNum(item.Cost)
				buyBtn.BackgroundColor3 = canAfford and Color3.fromRGB(34, 168, 95) or Color3.fromRGB(72, 80, 98)
				buyBtn.MouseButton1Click:Connect(function()
					ShopAction:FireServer("BuyBackpack", item.Id)
				end)
			end
		elseif currentTab == "Drills" then
			if drillLv >= item.Id then
				buyBtn.Text = drillLv == item.Id and "EQUIPPED" or "OWNED"
				buyBtn.BackgroundColor3 = Color3.fromRGB(54, 68, 92)
			else
				buyBtn.Text = "BUY  $" .. formatNum(item.Cost)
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
				buyBtn.Text = "BUY  $" .. formatNum(item.Cost)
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
				buyBtn.Text = "BUY  $" .. formatNum(item.Cost)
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
	{ Key = "Vehicles",  Label = "🚗 Rides" },
	{ Key = "Backpacks", Label = "🎒 Packs" },
	{ Key = "Drills",    Label = "⛏ Drills" },
	{ Key = "Blasters",  Label = "🫧 Blasters" },
	{ Key = "Leashes",   Label = "🐕 Leashes" },
	{ Key = "Plot",      Label = "🏭 Plot" },
	{ Key = "Rebirth",   Label = "✨ Rebirth" },
}) do
	local tb = Instance.new("TextButton")
	tb.Size = UDim2.new(0.136, 0, 1, 0)
	tb.Text = tabInfo.Label
	tb.TextColor3 = Color3.fromRGB(255, 255, 255)
	tb.Font = Enum.Font.GothamBlack
	tb.TextSize = 11
	tb.TextScaled = true
	tb.Parent = tabRow
	corner(tb, 9)
	tabButtons[tabInfo.Key] = tb
	tb.MouseButton1Click:Connect(function()
		currentTab = tabInfo.Key
		rebirthConfirmUntil = 0
		listScroll.CanvasPosition = Vector2.new(0, 0)
		rebuildShopList()
	end)
end

-- Left Dock Visual Icon Buttons!
makeVisualButton("shop", "SHOP & GARAGE", "Rides • Plot • Rebirth", Color3.fromRGB(65, 185, 255), function()
	shopModal.Visible = not shopModal.Visible
	rebirthConfirmUntil = 0
	if shopModal.Visible then
		rebuildShopList()
	end
end)

makeVisualButton("vehicle", "SPAWN VEHICLE", "+25% Drive-In Sell!", Color3.fromRGB(70, 235, 145), function()
	SpawnVehicle:FireServer()
end)

makeVisualButton("hq", "GO TO HQ", "Sell & Refinery Plot", Color3.fromRGB(185, 125, 255), function()
	ShopAction:FireServer("TeleportHQ")
end)

local returnDogsBtn = makeVisualButton("dogs", "RETURN DOGS", "Send Pack Back Home", Color3.fromRGB(255, 195, 65), function()
	ShopAction:FireServer("ReturnDogs")
end)
returnDogsBtn.Visible = false

-- Sync Storage / Cargo Bar!
local function updateCargoHUD()
	local pieces = player:GetAttribute("MeteorPieces") or 0
	local maxCap = player:GetAttribute("MaxStorage") or 10
	local val = player:GetAttribute("CargoValue") or 0
	local inVeh = (player:GetAttribute("InVehicleId") or 0) > 0

	local ratio = math.clamp(pieces / math.max(1, maxCap), 0, 1)
	cargoBarFill.Size = UDim2.new(ratio, 0, 1, 0)
	if pieces > maxCap and not inVeh then
		-- Clean display when player stepped out of a loaded vehicle!
		cargoText.Text = "🚚 " .. formatNum(pieces) .. " Pieces (In Ride!)"
	else
		cargoText.Text = (inVeh and "🚚 " or "🎒 ") .. formatNum(pieces) .. " / " .. formatNum(maxCap) .. " Pieces"
	end
	cargoValText.Text = "Base $" .. formatNum(val)

	if pieces >= maxCap then
		cargoBarFill.BackgroundColor3 = Color3.fromRGB(255, 85, 65)
		cargoStroke.Color = Color3.fromRGB(255, 95, 65)
		if pieces > maxCap and not inVeh then
			cargoHint.Text = "Drive ride onto HQ pad (+25% bonus!)"
		else
			cargoHint.Text = inVeh and "FULL! DRIVE TO HQ (+25% BONUS!)" or "FULL! GO TO HQ SELL PAD!"
		end
	elseif pieces > 0 then
		cargoBarFill.BackgroundColor3 = Color3.fromRGB(70, 215, 255)
		cargoStroke.Color = Color3.fromRGB(85, 205, 255)
		cargoHint.Text = inVeh and "Drive onto HQ pad (+25% bonus!)" or "Return to HQ green pad to sell!"
	else
		cargoBarFill.BackgroundColor3 = Color3.fromRGB(70, 215, 255)
		cargoStroke.Color = Color3.fromRGB(85, 205, 255)
		cargoHint.Text = "Drill or plow meteors to fill!"
	end
end

for _, attr in ipairs({ "MeteorPieces", "MaxStorage", "CargoValue", "InVehicleId" }) do
	player:GetAttributeChangedSignal(attr):Connect(updateCargoHUD)
end
updateCargoHUD()

-- Sync Dog Badge, Happy Pup Buff & Return Dogs Button
local function updateDogHUD()
	local walking = player:GetAttribute("WalkingDogs") or 0
	local leashLv = player:GetAttribute("LeashLevel") or 1
	local pupBuff = player:GetAttribute("HappyPupActive") == true
	local lCfg = GameConfig.Leashes[leashLv] or GameConfig.Leashes[1]
	if pupBuff then
		dogBadge.Text = "🐕 " .. tostring(walking) .. "/" .. tostring(lCfg.MaxDogs) .. "  •  +20% HQ SELL!"
		dogBadge.TextColor3 = Color3.fromRGB(130, 255, 165)
		dogStroke.Color = Color3.fromRGB(85, 240, 130)
	else
		dogBadge.Text = "🐕 " .. tostring(walking) .. "/" .. tostring(lCfg.MaxDogs) .. " Dogs Walking"
		dogBadge.TextColor3 = Color3.fromRGB(255, 232, 145)
		dogStroke.Color = Color3.fromRGB(245, 190, 75)
	end
	returnDogsBtn.Visible = walking > 0
end

player:GetAttributeChangedSignal("WalkingDogs"):Connect(updateDogHUD)
player:GetAttributeChangedSignal("LeashLevel"):Connect(updateDogHUD)
player:GetAttributeChangedSignal("HappyPupActive"):Connect(updateDogHUD)
updateDogHUD()

-- Sync HQ Refinery Vault & Rebirth Rank Pill!
local function updateVaultAndRebirthHUD()
	local rebirths = player:GetAttribute("Rebirths") or 0
	if rebirths > 0 then
		rebirthPill.Visible = true
		rebirthPill.Text = "R" .. tostring(rebirths)
		cashLabel.Position = UDim2.new(0, 92, 0, 0)
		cashLabel.Size = UDim2.new(1, -100, 1, 0)
	else
		rebirthPill.Visible = false
		cashLabel.Position = UDim2.new(0, 52, 0, 0)
		cashLabel.Size = UDim2.new(1, -60, 1, 0)
	end

	local dropLv = player:GetAttribute("PlotDropperLevel") or 0
	local vaultCash = player:GetAttribute("PlotVaultCash") or 0
	local rate = player:GetAttribute("PlotCashPerSec") or 0
	if dropLv > 0 or vaultCash > 0 then
		vaultCard.Visible = true
		vaultBadge.Text = "🏭 Vault: $" .. formatNum(vaultCash) .. " ($" .. formatNum(rate) .. "/s)"
	else
		vaultCard.Visible = false
	end
end

for _, attr in ipairs({ "Rebirths", "PlotDropperLevel", "PlotVaultCash", "PlotCashPerSec" }) do
	player:GetAttributeChangedSignal(attr):Connect(updateVaultAndRebirthHUD)
end
updateVaultAndRebirthHUD()

-- Live Cash ($) & Shop Sync (never destroys buttons mid-Rebirth confirmation!)
local function watchCash()
	local ls = player:WaitForChild("leaderstats", 15)
	if not ls then return end
	local c = ls:WaitForChild("Cash", 15)
	if not c then return end
	local function update()
		currentCash = c.Value
		local txt = "$" .. formatNum(c.Value)
		cashLabel.Text = txt
		shopCashPill.Text = "💵 " .. txt
		if shopModal.Visible then
			if currentTab == "Rebirth" and os.clock() < rebirthConfirmUntil then
				return
			end
			rebuildShopList()
		end
	end
	c.Changed:Connect(update)
	update()
end
task.spawn(watchCash)

for _, attr in ipairs({
	"BackpackLevel", "DrillLevel", "BlasterLevel", "LeashLevel",
	"EquippedVehicle", "OwnedVehicles", "PlotDropperLevel", "PlotSellLevel", "PlotDroneLevel", "Rebirths"
}) do
	player:GetAttributeChangedSignal(attr):Connect(function()
		if shopModal.Visible then
			rebuildShopList()
		end
	end)
end

-- Update Plot Vault text IN PLACE every 1s so we NEVER destroy buttons mid-click!
player:GetAttributeChangedSignal("PlotVaultCash"):Connect(function()
	if shopModal.Visible and currentTab == "Plot" then
		refreshPlotVaultInPlace()
	end
end)

ShopAction.OnClientEvent:Connect(function(kind, msg)
	if kind == "Toast" and type(msg) == "string" then
		showToast(msg)
	end
end)

-- BOSS ALERT HANDLER (Top-Center!)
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
		showToast("🏆 Dread Titan Banished! Huge Cash ($) awarded to the team!")
	elseif kind == "Retreated" then
		bossFrame.Visible = false
		showToast("💀 The Obsidian Dread Titan retreated into the Verdugo shadows!")
	end
end)

-- WORLD EVENT HANDLER: Meteor Shower & Alien UFO Invasion
local SUNNY_AMBIENT = Color3.fromRGB(138, 143, 158)
local function setEventSky(eventType)
	local ti = TweenInfo.new(2.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	if eventType == "MeteorShower" then
		TweenService:Create(Lighting, ti, {
			ClockTime = 19.3,
			OutdoorAmbient = Color3.fromRGB(78, 86, 138),
			Brightness = 1.9,
		}):Play()
	elseif eventType == "AlienInvasion" then
		TweenService:Create(Lighting, ti, {
			ClockTime = 18.6,
			OutdoorAmbient = Color3.fromRGB(74, 138, 84),
			Brightness = 2.0,
		}):Play()
	else
		TweenService:Create(Lighting, ti, {
			ClockTime = 14.5,
			OutdoorAmbient = SUNNY_AMBIENT,
			Brightness = 2.4,
		}):Play()
	end
end

WorldEvent.OnClientEvent:Connect(function(kind, data)
	if kind == "Start" and type(data) == "table" then
		eventFrame.Visible = true
		eventTitle.Text = data.Title or "WORLD EVENT!"
		eventSub.Text = data.Subtitle or ""
		local ratio = math.clamp((data.Remaining or 1) / math.max(1, data.Duration or 1), 0, 1)
		eventBarFill.Size = UDim2.new(ratio, 0, 1, 0)

		if data.Type == "AlienInvasion" then
			eventFrame.BackgroundColor3 = Color3.fromRGB(14, 34, 22)
			eventStroke.Color = Color3.fromRGB(85, 255, 95)
			eventTitle.TextColor3 = Color3.fromRGB(120, 255, 115)
			eventBarFill.BackgroundColor3 = Color3.fromRGB(85, 255, 95)
			showToast("🛸 Look up! An Alien Mothership is deploying monsters (2x Cash $)!")
		else
			eventFrame.BackgroundColor3 = Color3.fromRGB(20, 22, 50)
			eventStroke.Color = Color3.fromRGB(125, 185, 255)
			eventTitle.TextColor3 = Color3.fromRGB(255, 228, 90)
			eventBarFill.BackgroundColor3 = Color3.fromRGB(95, 205, 255)
			showToast("☄ Meteor Shower over Glendale! Fresh meteors + 2x Piece Value!")
		end
		setEventSky(data.Type)

	elseif kind == "Tick" and type(data) == "table" then
		local ratio = math.clamp((data.Remaining or 0) / math.max(1, data.Duration or 1), 0, 1)
		eventBarFill.Size = UDim2.new(ratio, 0, 1, 0)

	elseif kind == "End" then
		eventFrame.Visible = false
		setEventSky(nil)
		if data and data.Type == "AlienInvasion" then
			showToast("🛸 The Alien Mothership warped away! Sunny skies return to Glendale.")
		else
			showToast("☄ The Meteor Shower ended — bring your pieces back to HQ to sell!")
		end
	end
end)

-- Zone Tracker + Clean Enter-Edge ShopPad & PlotUpgradePad triggers (never hijacks tabs or re-opens!)
task.spawn(function()
	local mapFolder = workspace:WaitForChild("GlendaleMap", 15)
	local hqFolder = mapFolder and mapFolder:FindFirstChild("BrandBlvdHQ")
	local shopPad = hqFolder and hqFolder:FindFirstChild("ShopPad")
	local shopCenter = shopPad and shopPad.Position or Vector3.new(-64, 0.5, 22)

	local wasOnShopPad = false
	local wasOnPlotPad = false

	while true do
		task.wait(0.35)
		local char = player.Character
		local hrp = char and char:FindFirstChild("HumanoidRootPart")
		if hrp then
			local z = GameConfig.GetZoneAt(hrp.Position)
			zoneLabel.Text = "📍 " .. z.Name
			zoneLabel.TextColor3 = z.Color

			-- ShopPad enter-edge trigger (works on foot AND driving!)
			local shopDist = Vector3.new(hrp.Position.X - shopCenter.X, 0, hrp.Position.Z - shopCenter.Z).Magnitude
			local onShop = shopDist <= 13
			if onShop and not wasOnShopPad and not shopModal.Visible then
				shopModal.Visible = true
				rebirthConfirmUntil = 0
				rebuildShopList()
			end
			wasOnShopPad = onShop

			-- PlotUpgradePad enter-edge trigger (only opens once on entry!)
			local onPlot = false
			local activePlots = workspace:FindFirstChild("ActiveRefineryPlots")
			if activePlots then
				for _, pModel in ipairs(activePlots:GetChildren()) do
					local upgPad = pModel:FindFirstChild("PlotUpgradePad")
					if upgPad and upgPad:IsA("BasePart") and upgPad:GetAttribute("OwnerUserId") == player.UserId then
						local d = Vector3.new(hrp.Position.X - upgPad.Position.X, 0, hrp.Position.Z - upgPad.Position.Z).Magnitude
						if d <= 6.5 then
							onPlot = true
							break
						end
					end
				end
			end
			if onPlot and not wasOnPlotPad and not shopModal.Visible then
				currentTab = "Plot"
				shopModal.Visible = true
				rebirthConfirmUntil = 0
				rebuildShopList()
			end
			wasOnPlotPad = onPlot
		end
	end
end)

-- Floating text helper
local function spawnFloatingText(worldPos, text, color)
	if not worldPos then return end
	local anchor = Instance.new("Part")
	anchor.Size = Vector3.new(0.5, 0.5, 0.5)
	anchor.Transparency = 1
	anchor.Anchored = true
	anchor.CanCollide = false
	anchor.Position = worldPos + Vector3.new(0, 3, 0)
	anchor.Parent = workspace

	local bb = Instance.new("BillboardGui")
	bb.Size = UDim2.new(0, 135, 0, 34)
	bb.AlwaysOnTop = true
	bb.Parent = anchor

	local txt = Instance.new("TextLabel")
	txt.Size = UDim2.new(1, 0, 1, 0)
	txt.BackgroundTransparency = 1
	txt.Text = text
	txt.TextColor3 = color
	txt.TextStrokeTransparency = 0.15
	txt.Font = Enum.Font.FredokaOne
	txt.TextScaled = true
	txt.Parent = bb

	TweenService:Create(anchor, TweenInfo.new(0.9, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Position = anchor.Position + Vector3.new(0, 8, 0),
	}):Play()
	Debris:AddItem(anchor, 0.95)
end

local function spawnBubbleOrb(data)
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
end

-- SNAPPY 60FPS CLIENT VISUAL EFFECTS (with batched BubbleVolley support!)
VisualFX.OnClientEvent:Connect(function(kind, data)
	if kind == "BubbleVolley" and type(data) == "table" then
		for _, shotData in ipairs(data) do
			spawnBubbleOrb(shotData)
		end
	elseif kind == "BubbleShot" then
		spawnBubbleOrb(data)

	elseif kind == "LaserBeam" then
		local dist = (data.To - data.From).Magnitude
		local beam = Instance.new("Part")
		beam.Size = Vector3.new(0.45, 0.45, dist)
		beam.Color = data.Color
		beam.Material = Enum.Material.Neon
		beam.Anchored = true
		beam.CanCollide = false
		beam.CFrame = CFrame.lookAt(data.From, data.To) * CFrame.new(0, 0, -dist / 2)
		beam.Parent = workspace
		TweenService:Create(beam, TweenInfo.new(0.24), { Transparency = 1 }):Play()
		Debris:AddItem(beam, 0.26)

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

	elseif kind == "PiecePopup" then
		if data.Reason and data.Reason ~= "" then
			showToast("☄ +" .. formatNum(data.Pieces) .. " Pieces — " .. data.Reason)
		end
		spawnFloatingText(data.Position, "+" .. formatNum(data.Pieces) .. " Pieces", Color3.fromRGB(115, 235, 255))

	elseif kind == "CreditPopup" then
		if data.Reason and data.Reason ~= "" then
			showToast("💵 +$" .. formatNum(data.Amount) .. " — " .. data.Reason)
		end
		spawnFloatingText(data.Position, "+$" .. formatNum(data.Amount), Color3.fromRGB(110, 255, 135))
	end
end)

task.delay(1.5, function()
	showToast("☄ Mine meteor pieces & bring them to the green HQ Sell Pad for $!")
end)
