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
-- RIGHT-SIDE HUD STACK: CASH ($) + CARGO STORAGE + LOCATION + DOGS!
-- =====================================================================
local rightPanel = Instance.new("Frame")
rightPanel.Name = "RightStatusPanel"
rightPanel.AnchorPoint = Vector2.new(1, 0)
rightPanel.Size = UDim2.new(0, 246, 0, 245)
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
rightLayout.Padding = UDim.new(0, 8)
rightLayout.Parent = rightPanel

-- Right Card 1: US Cash ($) Counter with American Dollar Bill Icon!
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
cashLabel.TextSize = 24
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
zoneCard.Size = UDim2.new(1, 0, 0, 54)
zoneCard.BackgroundColor3 = Color3.fromRGB(14, 20, 34)
zoneCard.BackgroundTransparency = 0.04
zoneCard.Parent = rightPanel
corner(zoneCard, 12)
stroke(zoneCard, Color3.fromRGB(80, 195, 255), 1.8)

local zoneLabel = Instance.new("TextLabel")
zoneLabel.Name = "ZoneLabel"
zoneLabel.Size = UDim2.new(1, -20, 0, 24)
zoneLabel.Position = UDim2.new(0, 10, 0, 5)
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
compassLabel.Position = UDim2.new(0, 10, 0, 30)
compassLabel.BackgroundTransparency = 1
compassLabel.Text = "W: Keppel • N: Verdugo • E: Nibley"
compassLabel.TextColor3 = Color3.fromRGB(180, 198, 225)
compassLabel.Font = Enum.Font.GothamBold
compassLabel.TextSize = 11
compassLabel.TextXAlignment = Enum.TextXAlignment.Right
compassLabel.Parent = zoneCard

-- Right Card 4: Dog Walking Pack Counter
local dogCard = Instance.new("Frame")
dogCard.Size = UDim2.new(1, 0, 0, 34)
dogCard.BackgroundColor3 = Color3.fromRGB(14, 20, 34)
dogCard.BackgroundTransparency = 0.04
dogCard.Parent = rightPanel
corner(dogCard, 10)
stroke(dogCard, Color3.fromRGB(245, 190, 75), 1.8)

local dogBadge = Instance.new("TextLabel")
dogBadge.Name = "DogBadge"
dogBadge.Size = UDim2.new(1, -20, 1, 0)
dogBadge.Position = UDim2.new(0, 10, 0, 0)
dogBadge.BackgroundTransparency = 1
dogBadge.Text = "🐕 0/1 Dogs Walking"
dogBadge.TextColor3 = Color3.fromRGB(255, 232, 145)
dogBadge.Font = Enum.Font.GothamBold
dogBadge.TextSize = 13
dogBadge.TextXAlignment = Enum.TextXAlignment.Right
dogBadge.Parent = dogCard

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

-- TOAST MESSAGE BANNER
local toastLabel = Instance.new("TextLabel")
toastLabel.Size = UDim2.new(0, 500, 0, 44)
toastLabel.Position = UDim2.new(0.5, -250, 1, -135)
toastLabel.BackgroundColor3 = Color3.fromRGB(14, 20, 34)
toastLabel.BackgroundTransparency = 0.05
toastLabel.Text = ""
toastLabel.TextColor3 = Color3.fromRGB(145, 255, 165)
toastLabel.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
toastLabel.TextStrokeTransparency = 0.2
toastLabel.Font = Enum.Font.GothamBold
toastLabel.TextSize = 15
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

-- 5-TAB SHOP & GARAGE MODAL (Vehicles | Backpacks | Drills | Blasters | Leashes)
local shopModal = Instance.new("Frame")
shopModal.Name = "ShopModal"
shopModal.Size = UDim2.new(0, 680, 0, 468)
shopModal.Position = UDim2.new(0.5, -340, 0.5, -234)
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
shopHeader.TextColor3 = Color3.fromRGB(115, 250, 140)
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
tabLayout.Padding = UDim.new(0, 6)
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
local currentCash = 0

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

	local bpLv = player:GetAttribute("BackpackLevel") or 1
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
				"+%s Cargo • Speed %d • Plow %d DMG • %d Seat(s)",
				formatNum(item.StorageCapacity or 0), item.MaxSpeed, item.MineDamage, item.Seats
			)
		elseif currentTab == "Backpacks" then
			statsText = string.format("Holds %s Meteor Pieces — %s", formatNum(item.Capacity), item.Desc)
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
	{ Key = "Vehicles",  Label = "🚗 Vehicles" },
	{ Key = "Backpacks", Label = "🎒 Backpacks" },
	{ Key = "Drills",    Label = "⛏ Drills" },
	{ Key = "Blasters",  Label = "🫧 Blasters" },
	{ Key = "Leashes",   Label = "🐕 Leashes" },
}) do
	local tb = Instance.new("TextButton")
	tb.Size = UDim2.new(0.192, 0, 1, 0)
	tb.Text = tabInfo.Label
	tb.TextColor3 = Color3.fromRGB(255, 255, 255)
	tb.Font = Enum.Font.GothamBlack
	tb.TextSize = 12
	tb.Parent = tabRow
	corner(tb, 10)
	tabButtons[tabInfo.Key] = tb
	tb.MouseButton1Click:Connect(function()
		currentTab = tabInfo.Key
		listScroll.CanvasPosition = Vector2.new(0, 0)
		rebuildShopList()
	end)
end

-- Left Dock Visual Icon Buttons!
makeVisualButton("shop", "SHOP & GARAGE", "Rides • Packs • Tools", Color3.fromRGB(65, 185, 255), function()
	shopModal.Visible = not shopModal.Visible
	if shopModal.Visible then
		rebuildShopList()
	end
end)

makeVisualButton("vehicle", "SPAWN VEHICLE", "Extra Cargo + Plow!", Color3.fromRGB(70, 235, 145), function()
	SpawnVehicle:FireServer()
end)

makeVisualButton("hq", "GO TO HQ", "Sell Meteor Pieces ($)", Color3.fromRGB(185, 125, 255), function()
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
	cargoText.Text = (inVeh and "🚚 " or "🎒 ") .. formatNum(pieces) .. " / " .. formatNum(maxCap) .. " Pieces"
	cargoValText.Text = "Worth $" .. formatNum(val)

	if pieces >= maxCap then
		cargoBarFill.BackgroundColor3 = Color3.fromRGB(255, 85, 65)
		cargoStroke.Color = Color3.fromRGB(255, 95, 65)
		cargoHint.Text = "FULL! GO TO HQ SELL PAD!"
	elseif pieces > 0 then
		cargoBarFill.BackgroundColor3 = Color3.fromRGB(70, 215, 255)
		cargoStroke.Color = Color3.fromRGB(85, 205, 255)
		cargoHint.Text = "Return to HQ green pad to sell!"
	else
		cargoBarFill.BackgroundColor3 = Color3.fromRGB(70, 215, 255)
		cargoStroke.Color = Color3.fromRGB(85, 205, 255)
		cargoHint.Text = "Mine meteors to fill storage!"
	end
end

for _, attr in ipairs({ "MeteorPieces", "MaxStorage", "CargoValue", "InVehicleId" }) do
	player:GetAttributeChangedSignal(attr):Connect(updateCargoHUD)
end
updateCargoHUD()

-- Sync Dog Badge & Return Dogs Button
local function updateDogHUD()
	local walking = player:GetAttribute("WalkingDogs") or 0
	local leashLv = player:GetAttribute("LeashLevel") or 1
	local lCfg = GameConfig.Leashes[leashLv] or GameConfig.Leashes[1]
	dogBadge.Text = "🐕 " .. tostring(walking) .. "/" .. tostring(lCfg.MaxDogs) .. " Dogs Walking"
	returnDogsBtn.Visible = walking > 0
end

player:GetAttributeChangedSignal("WalkingDogs"):Connect(updateDogHUD)
player:GetAttributeChangedSignal("LeashLevel"):Connect(updateDogHUD)
updateDogHUD()

-- Live Cash ($) & Shop Sync
local function watchCash()
	local ls = player:WaitForChild("leaderstats", 15)
	if not ls then return end
	local c = ls:WaitForChild("Cash", 15)
	if not c then return end
	local function update()
		currentCash = c.Value
		cashLabel.Text = "$" .. formatNum(c.Value)
		if shopModal.Visible then
			rebuildShopList()
		end
	end
	c.Changed:Connect(update)
	update()
end
task.spawn(watchCash)

for _, attr in ipairs({ "BackpackLevel", "DrillLevel", "BlasterLevel", "LeashLevel", "EquippedVehicle", "OwnedVehicles" }) do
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

-- Open Shop on glowing cyan HQ ShopPad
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
