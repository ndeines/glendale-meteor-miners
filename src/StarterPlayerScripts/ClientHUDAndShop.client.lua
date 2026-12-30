-- ClientHUDAndShop.client.lua (StarterPlayer/StarterPlayerScripts/ClientHUDAndShop)
-- Right-side HUD (US Cash Bill $ Counter, Meteor Piece Storage Bar, Location & Dog Pack),
-- Top-Center Boss & World Event Banners, Visual Icon Left Buttons, 5-Tab Shop (Vehicles,
-- Backpacks, Drills, Blasters, Leashes), and 60fps VisualFX + Event Sky FX!

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Lighting = game:GetService("Lighting")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local Debris = game:GetService("Debris")
local UserInputService = game:GetService("UserInputService")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local camera = workspace.CurrentCamera
local GameConfig = require(ReplicatedStorage:WaitForChild("GameConfig"))
local HangarPreviewBuilder = require(ReplicatedStorage:WaitForChild("HangarPreviewBuilder"))
local Remotes = ReplicatedStorage:WaitForChild("Remotes")

local ShopAction = Remotes:WaitForChild("ShopAction")
local SpawnVehicle = Remotes:WaitForChild("SpawnVehicle")
local BossAlert = Remotes:WaitForChild("BossAlert")
local WorldEvent = Remotes:WaitForChild("WorldEvent")
local VisualFX = Remotes:WaitForChild("VisualFX")
local NPCDialogue = Remotes:WaitForChild("NPCDialogue")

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

-- ScreenGui (Sibling ZIndex cleanly layers Shop=10 < Comms=20 < Toast=30!)
local gui = Instance.new("ScreenGui")
gui.Name = "GlendaleMeteorHUD"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = false
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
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
topCenterStack.ZIndex = 2
topCenterStack.Parent = gui

local topScale = Instance.new("UIScale")
topScale.Parent = topCenterStack

local centerLayout = Instance.new("UIListLayout")
centerLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
centerLayout.Padding = UDim.new(0, 8)
centerLayout.Parent = topCenterStack

-- 1. NIBLEY PARK SEISMIC CORE-GOLEM BOSS BANNER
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
bossTitle.Text = "💀 SEISMIC CORE-GOLEM AT NIBLEY PARK!"
bossTitle.TextColor3 = Color3.fromRGB(255, 115, 90)
bossTitle.TextStrokeTransparency = 0.15
bossTitle.Font = Enum.Font.FredokaOne
bossTitle.TextScaled = true
bossTitle.Parent = bossFrame
local bossTitleCap = Instance.new("UITextSizeConstraint")
bossTitleCap.MaxTextSize = 18
bossTitleCap.Parent = bossTitle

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

-- 2. WORLD EVENT BANNER (Verdugo Star-Ore Shower / Alien Signal Jammer!)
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
eventTitle.Text = "☄ VERDUGO STAR-ORE SHOWER!"
eventTitle.TextColor3 = Color3.fromRGB(255, 228, 95)
eventTitle.TextStrokeTransparency = 0.15
eventTitle.Font = Enum.Font.FredokaOne
eventTitle.TextScaled = true
eventTitle.Parent = eventFrame
local eventTitleCap = Instance.new("UITextSizeConstraint")
eventTitleCap.MaxTextSize = 18
eventTitleCap.Parent = eventTitle

local eventSub = Instance.new("TextLabel")
eventSub.Size = UDim2.new(1, -16, 0, 16)
eventSub.Position = UDim2.new(0, 8, 0, 29)
eventSub.BackgroundTransparency = 1
eventSub.Text = "2x STAR-ORE VALUE ($)"
eventSub.TextColor3 = Color3.fromRGB(215, 238, 255)
eventSub.Font = Enum.Font.GothamBold
eventSub.TextScaled = true
eventSub.Parent = eventFrame
local eventSubCap = Instance.new("UITextSizeConstraint")
eventSubCap.MaxTextSize = 12
eventSubCap.Parent = eventSub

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
-- RIGHT-SIDE HUD STACK: CASH ($) + CARGO + LOCATION + PUPS + BAY + BUFFS!
-- =====================================================================
local rightPanel = Instance.new("Frame")
rightPanel.Name = "RightStatusPanel"
rightPanel.AnchorPoint = Vector2.new(1, 0)
rightPanel.Size = UDim2.new(0, 256, 0, 406)
rightPanel.Position = UDim2.new(1, -14, 0, 152)
rightPanel.BackgroundTransparency = 1
rightPanel.ZIndex = 2
rightPanel.Parent = gui

local rightScale = Instance.new("UIScale")
rightScale.Parent = rightPanel

local rightLayout = Instance.new("UIListLayout")
rightLayout.HorizontalAlignment = Enum.HorizontalAlignment.Right
rightLayout.Padding = UDim.new(0, 7)
rightLayout.Parent = rightPanel

-- Right Card 1: US Cash ($) Counter with American Dollar Bill Icon + Flight Rank Badge!
local cashCard = Instance.new("Frame")
cashCard.Size = UDim2.new(1, 0, 0, 48)
cashCard.BackgroundColor3 = Color3.fromRGB(16, 24, 38)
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
rebirthPill.BackgroundColor3 = Color3.fromRGB(248, 195, 65)
rebirthPill.Text = "F1"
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

-- Right Card 2: Star-Ore Storage / Cargo Bar!
local cargoCard = Instance.new("Frame")
cargoCard.Size = UDim2.new(1, 0, 0, 58)
cargoCard.BackgroundColor3 = Color3.fromRGB(16, 24, 38)
cargoCard.BackgroundTransparency = 0.04
cargoCard.Parent = rightPanel
corner(cargoCard, 12)
local cargoStroke = stroke(cargoCard, Color3.fromRGB(36, 195, 188), 2)

local cargoText = Instance.new("TextLabel")
cargoText.Size = UDim2.new(0.60, -10, 0, 22)
cargoText.Position = UDim2.new(0, 9, 0, 5)
cargoText.BackgroundTransparency = 1
cargoText.Text = "🎒 0 / 10 Pieces"
cargoText.TextColor3 = Color3.fromRGB(255, 255, 255)
cargoText.Font = Enum.Font.GothamBlack
cargoText.TextSize = 13
cargoText.TextTruncate = Enum.TextTruncate.AtEnd
cargoText.TextXAlignment = Enum.TextXAlignment.Left
cargoText.Parent = cargoCard

local cargoValText = Instance.new("TextLabel")
cargoValText.Size = UDim2.new(0.40, -10, 0, 22)
cargoValText.Position = UDim2.new(0.60, 0, 0, 5)
cargoValText.BackgroundTransparency = 1
cargoValText.Text = "Worth $0"
cargoValText.TextColor3 = Color3.fromRGB(125, 250, 145)
cargoValText.Font = Enum.Font.GothamBold
cargoValText.TextSize = 12
cargoValText.TextTruncate = Enum.TextTruncate.AtEnd
cargoValText.TextXAlignment = Enum.TextXAlignment.Right
cargoValText.Parent = cargoCard

local cargoBarBg = Instance.new("Frame")
cargoBarBg.Size = UDim2.new(1, -18, 0, 14)
cargoBarBg.Position = UDim2.new(0, 9, 0, 31)
cargoBarBg.BackgroundColor3 = Color3.fromRGB(24, 34, 52)
cargoBarBg.Parent = cargoCard
corner(cargoBarBg, 7)

local cargoBarFill = Instance.new("Frame")
cargoBarFill.Size = UDim2.new(0, 0, 1, 0)
cargoBarFill.BackgroundColor3 = Color3.fromRGB(36, 195, 188)
cargoBarFill.Parent = cargoBarBg
corner(cargoBarFill, 7)

local cargoHint = Instance.new("TextLabel")
cargoHint.Size = UDim2.new(1, 0, 1, 0)
cargoHint.BackgroundTransparency = 1
cargoHint.Text = "Return to V.S.A. Launch Bay"
cargoHint.TextColor3 = Color3.fromRGB(235, 245, 255)
cargoHint.TextStrokeTransparency = 0.35
cargoHint.Font = Enum.Font.GothamBold
cargoHint.TextSize = 10
cargoHint.Parent = cargoBarBg

-- Right Card 3: Glendale Zone + Compact Compass
local zoneCard = Instance.new("Frame")
zoneCard.Size = UDim2.new(1, 0, 0, 52)
zoneCard.BackgroundColor3 = Color3.fromRGB(16, 24, 38)
zoneCard.BackgroundTransparency = 0.04
zoneCard.Parent = rightPanel
corner(zoneCard, 12)
stroke(zoneCard, Color3.fromRGB(36, 195, 188), 1.8)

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

-- Right Card 4: V.S.A. Astro-Pups Pack Counter (+20% Sponsorship Buff badge!)
local dogCard = Instance.new("Frame")
dogCard.Size = UDim2.new(1, 0, 0, 34)
dogCard.BackgroundColor3 = Color3.fromRGB(16, 24, 38)
dogCard.BackgroundTransparency = 0.04
dogCard.Parent = rightPanel
corner(dogCard, 10)
local dogStroke = stroke(dogCard, Color3.fromRGB(248, 195, 65), 1.8)

local dogBadge = Instance.new("TextLabel")
dogBadge.Name = "DogBadge"
dogBadge.Size = UDim2.new(1, -20, 1, 0)
dogBadge.Position = UDim2.new(0, 10, 0, 0)
dogBadge.BackgroundTransparency = 1
dogBadge.Text = "🐕 0/1 Astro-Pups"
dogBadge.TextColor3 = Color3.fromRGB(255, 232, 145)
dogBadge.Font = Enum.Font.GothamBold
dogBadge.TextSize = 12
dogBadge.TextXAlignment = Enum.TextXAlignment.Right
dogBadge.Parent = dogCard

-- Right Card 5: V.S.A. Mission Control Vault Counter (visible once Plot Dropper is unlocked!)
local vaultCard = Instance.new("Frame")
vaultCard.Size = UDim2.new(1, 0, 0, 34)
vaultCard.BackgroundColor3 = Color3.fromRGB(16, 26, 38)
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
vaultBadge.Text = "🛰️ Bay: $0 ($0/s)"
vaultBadge.TextColor3 = Color3.fromRGB(125, 255, 165)
vaultBadge.Font = Enum.Font.GothamBold
vaultBadge.TextSize = 12
vaultBadge.TextXAlignment = Enum.TextXAlignment.Right
vaultBadge.Parent = vaultCard

-- Right Card 6: V.S.A. Active Town-Wide Buff / Alert Pill (stacks all active buffs cleanly!)
local buffCard = Instance.new("Frame")
buffCard.Name = "VSABuffCard"
buffCard.Size = UDim2.new(1, 0, 0, 34)
buffCard.BackgroundColor3 = Color3.fromRGB(22, 30, 48)
buffCard.BackgroundTransparency = 0.04
buffCard.Visible = false
buffCard.Parent = rightPanel
corner(buffCard, 10)
local buffStroke = stroke(buffCard, Color3.fromRGB(248, 195, 65), 2)

local buffBadge = Instance.new("TextLabel")
buffBadge.Name = "BuffBadge"
buffBadge.Size = UDim2.new(1, -16, 1, -4)
buffBadge.Position = UDim2.new(0, 8, 0, 2)
buffBadge.BackgroundTransparency = 1
buffBadge.Text = "🛰️ ORBITAL BEACON ACTIVE"
buffBadge.TextColor3 = Color3.fromRGB(255, 228, 110)
buffBadge.Font = Enum.Font.GothamBlack
buffBadge.TextScaled = true
buffBadge.TextXAlignment = Enum.TextXAlignment.Right
buffBadge.Parent = buffCard
local buffBadgeCap = Instance.new("UITextSizeConstraint")
buffBadgeCap.MaxTextSize = 11
buffBadgeCap.Parent = buffBadge

-- Right Card 7: Compact 1-Tap Audio Controls Pill (Music: ON/LOW/OFF | SFX: ON/MUTE)
local function fireAudioCue(kind, arg)
	local ps = player:FindFirstChild("PlayerScripts")
	local cue = ps and ps:FindFirstChild("VSAAudioCue")
	if cue then
		cue:Fire(kind, arg)
	end
end

local audioCard = Instance.new("Frame")
audioCard.Name = "VSAAudioCard"
audioCard.Size = UDim2.new(1, 0, 0, 40)
audioCard.BackgroundColor3 = Color3.fromRGB(16, 24, 38)
audioCard.BackgroundTransparency = 0.04
audioCard.Parent = rightPanel
corner(audioCard, 10)
stroke(audioCard, Color3.fromRGB(70, 145, 195), 1.6)

local musicModes = { "ON", "LOW", "OFF" }
local musicModeIdx = 1
local sfxIsOn = true

local musicToggleBtn = Instance.new("TextButton")
musicToggleBtn.Name = "MusicToggleBtn"
musicToggleBtn.Size = UDim2.new(0.54, -6, 1, -6)
musicToggleBtn.Position = UDim2.new(0, 4, 0, 3)
musicToggleBtn.BackgroundColor3 = Color3.fromRGB(26, 48, 72)
musicToggleBtn.Text = "🎵 Music: ON"
musicToggleBtn.TextColor3 = Color3.fromRGB(130, 238, 255)
musicToggleBtn.Font = Enum.Font.GothamBold
musicToggleBtn.TextScaled = true
musicToggleBtn.Parent = audioCard
corner(musicToggleBtn, 7)
local musicBtnCap = Instance.new("UITextSizeConstraint")
musicBtnCap.MaxTextSize = 12
musicBtnCap.Parent = musicToggleBtn

local sfxToggleBtn = Instance.new("TextButton")
sfxToggleBtn.Name = "SfxToggleBtn"
sfxToggleBtn.Size = UDim2.new(0.46, -6, 1, -6)
sfxToggleBtn.Position = UDim2.new(0.54, 2, 0, 3)
sfxToggleBtn.BackgroundColor3 = Color3.fromRGB(26, 56, 48)
sfxToggleBtn.Text = "🔊 SFX: ON"
sfxToggleBtn.TextColor3 = Color3.fromRGB(130, 255, 170)
sfxToggleBtn.Font = Enum.Font.GothamBold
sfxToggleBtn.TextScaled = true
sfxToggleBtn.Parent = audioCard
corner(sfxToggleBtn, 7)
local sfxBtnCap = Instance.new("UITextSizeConstraint")
sfxBtnCap.MaxTextSize = 12
sfxBtnCap.Parent = sfxToggleBtn

musicToggleBtn.MouseButton1Click:Connect(function()
	musicModeIdx = (musicModeIdx % #musicModes) + 1
	local mode = musicModes[musicModeIdx]
	musicToggleBtn.Text = "🎵 Music: " .. mode
	if mode == "ON" then
		musicToggleBtn.BackgroundColor3 = Color3.fromRGB(26, 48, 72)
		musicToggleBtn.TextColor3 = Color3.fromRGB(130, 238, 255)
	elseif mode == "LOW" then
		musicToggleBtn.BackgroundColor3 = Color3.fromRGB(54, 48, 28)
		musicToggleBtn.TextColor3 = Color3.fromRGB(255, 224, 110)
	else
		musicToggleBtn.BackgroundColor3 = Color3.fromRGB(46, 30, 36)
		musicToggleBtn.TextColor3 = Color3.fromRGB(220, 155, 165)
	end
	fireAudioCue("SetMusicMode", mode)
	fireAudioCue("UIClick")
end)

sfxToggleBtn.MouseButton1Click:Connect(function()
	sfxIsOn = not sfxIsOn
	sfxToggleBtn.Text = sfxIsOn and "🔊 SFX: ON" or "🔇 SFX: OFF"
	sfxToggleBtn.BackgroundColor3 = sfxIsOn and Color3.fromRGB(26, 56, 48) or Color3.fromRGB(46, 30, 36)
	sfxToggleBtn.TextColor3 = sfxIsOn and Color3.fromRGB(130, 255, 170) or Color3.fromRGB(220, 155, 165)
	fireAudioCue("SetSfxEnabled", sfxIsOn)
	if sfxIsOn then
		fireAudioCue("UIClick")
	end
end)

-- =====================================================================
-- LEFT-SIDE ACTION DOCK WITH CRISP VISUAL ICON BADGES!
-- =====================================================================
local actionDock = Instance.new("Frame")
actionDock.Name = "ActionDock"
actionDock.AnchorPoint = Vector2.new(0, 0.5)
actionDock.Size = UDim2.new(0, 230, 0, 265)
actionDock.Position = UDim2.new(0, 14, 0.5, 0)
actionDock.BackgroundTransparency = 1
actionDock.ZIndex = 2
actionDock.Parent = gui

local dockScale = Instance.new("UIScale")
dockScale.Parent = actionDock

local dockLayout = Instance.new("UIListLayout")
dockLayout.Padding = UDim.new(0, 10)
dockLayout.Parent = actionDock

local function makeVisualButton(iconKind, titleText, subText, accentColor, callback)
	local btn = Instance.new("TextButton")
	btn.Size = UDim2.new(1, 0, 0, 58)
	btn.BackgroundColor3 = Color3.fromRGB(16, 24, 38)
	btn.BackgroundTransparency = 0.04
	btn.Text = ""
	btn.AutoButtonColor = true
	btn.Parent = actionDock
	corner(btn, 13)
	local btnStroke = stroke(btn, accentColor, 2.2)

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
	tLbl.Size = UDim2.new(1, -64, 0, 22)
	tLbl.Position = UDim2.new(0, 58, 0, 7)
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
	sLbl.Size = UDim2.new(1, -64, 0, 17)
	sLbl.Position = UDim2.new(0, 58, 0, 29)
	sLbl.BackgroundTransparency = 1
	sLbl.Text = subText
	sLbl.TextColor3 = accentColor
	sLbl.Font = Enum.Font.GothamBold
	sLbl.TextSize = 11
	sLbl.TextTruncate = Enum.TextTruncate.AtEnd
	sLbl.TextXAlignment = Enum.TextXAlignment.Left
	sLbl.Parent = btn

	btn.MouseButton1Click:Connect(function()
		fireAudioCue(string.lower(tostring(iconKind)) == "hq" and "TeleportHQ" or "UIClick")
		callback()
	end)
	return btn, sLbl, btnStroke
end

-- TOAST MESSAGE BANNER (ZIndex=30 so Shop & Flight toasts ALWAYS render ON TOP of ShopModal & Comms!)
local toastLabel = Instance.new("TextLabel")
toastLabel.AnchorPoint = Vector2.new(0.5, 1)
toastLabel.Size = UDim2.new(0, 520, 0, 44)
toastLabel.Position = UDim2.new(0.5, 0, 1, -154)
toastLabel.BackgroundColor3 = Color3.fromRGB(16, 24, 38)
toastLabel.BackgroundTransparency = 0.05
toastLabel.Text = ""
toastLabel.TextColor3 = Color3.fromRGB(145, 255, 185)
toastLabel.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
toastLabel.TextStrokeTransparency = 0.2
toastLabel.Font = Enum.Font.GothamBold
toastLabel.TextSize = 14
toastLabel.TextWrapped = true
toastLabel.Visible = false
toastLabel.ZIndex = 30
toastLabel.Parent = gui
corner(toastLabel, 12)
stroke(toastLabel, Color3.fromRGB(36, 195, 188), 2)

local toastScale = Instance.new("UIScale")
toastScale.Parent = toastLabel

local toastToken = 0
local function showToast(msg)
	toastToken += 1
	local myToken = toastToken
	toastLabel.Text = msg
	toastLabel.Visible = true
	task.delay(3.8, function()
		if toastToken == myToken then
			toastLabel.Visible = false
		end
	end)
end

-- V.S.A. COMMS DIALOGUE CARD (ZIndex=20, triggered when talking to Vance, Dr. Maya, or Scoutmaster Gus!)
local commsCard = Instance.new("Frame")
commsCard.Name = "VSACommsCard"
commsCard.AnchorPoint = Vector2.new(0.5, 1)
commsCard.Size = UDim2.new(0, 550, 0, 108)
commsCard.Position = UDim2.new(0.5, 0, 1, -158)
commsCard.BackgroundColor3 = Color3.fromRGB(16, 25, 42)
commsCard.BackgroundTransparency = 0.04
commsCard.Visible = false
commsCard.ZIndex = 20
commsCard.Parent = gui
corner(commsCard, 16)
local commsStroke = stroke(commsCard, Color3.fromRGB(36, 195, 188), 2.5)

local commsScale = Instance.new("UIScale")
commsScale.Parent = commsCard

local commsBadge = Instance.new("TextLabel")
commsBadge.Size = UDim2.new(0, 54, 0, 54)
commsBadge.Position = UDim2.new(0, 14, 0.5, -27)
commsBadge.BackgroundColor3 = Color3.fromRGB(26, 40, 64)
commsBadge.Text = "🛰️"
commsBadge.TextSize = 30
commsBadge.Font = Enum.Font.FredokaOne
commsBadge.TextColor3 = Color3.fromRGB(255, 255, 255)
commsBadge.Parent = commsCard
corner(commsBadge, 12)
local commsBadgeStroke = stroke(commsBadge, Color3.fromRGB(36, 195, 188), 2)

local commsName = Instance.new("TextLabel")
commsName.Size = UDim2.new(1, -185, 0, 24)
commsName.Position = UDim2.new(0, 80, 0, 10)
commsName.BackgroundTransparency = 1
commsName.Text = "Director Vance Sterling"
commsName.TextColor3 = Color3.fromRGB(255, 242, 200)
commsName.Font = Enum.Font.FredokaOne
commsName.TextSize = 18
commsName.TextXAlignment = Enum.TextXAlignment.Left
commsName.Parent = commsCard

local commsRole = Instance.new("TextLabel")
commsRole.Size = UDim2.new(1, -185, 0, 16)
commsRole.Position = UDim2.new(0, 80, 0, 32)
commsRole.BackgroundTransparency = 1
commsRole.Text = "V.S.A. Flight Director • COMMS CHANNEL 1962"
commsRole.TextColor3 = Color3.fromRGB(36, 195, 188)
commsRole.Font = Enum.Font.GothamBold
commsRole.TextSize = 11
commsRole.TextXAlignment = Enum.TextXAlignment.Left
commsRole.Parent = commsCard

local commsBody = Instance.new("TextLabel")
commsBody.Size = UDim2.new(1, -96, 0, 48)
commsBody.Position = UDim2.new(0, 80, 0, 50)
commsBody.BackgroundTransparency = 1
commsBody.Text = ""
commsBody.TextColor3 = Color3.fromRGB(232, 244, 255)
commsBody.Font = Enum.Font.GothamBold
commsBody.TextSize = 13
commsBody.TextWrapped = true
commsBody.TextXAlignment = Enum.TextXAlignment.Left
commsBody.TextYAlignment = Enum.TextYAlignment.Top
commsBody.Parent = commsCard

local commsCloseBtn = Instance.new("TextButton")
commsCloseBtn.Size = UDim2.new(0, 88, 0, 28)
commsCloseBtn.Position = UDim2.new(1, -100, 0, 10)
commsCloseBtn.BackgroundColor3 = Color3.fromRGB(36, 195, 188)
commsCloseBtn.Text = "ROGER ✓"
commsCloseBtn.TextColor3 = Color3.fromRGB(14, 22, 34)
commsCloseBtn.Font = Enum.Font.GothamBlack
commsCloseBtn.TextSize = 12
commsCloseBtn.Parent = commsCard
corner(commsCloseBtn, 8)

local commsToken = 0
local function updateToastPosition()
	local h = gui.AbsoluteSize.Y
	if h > 0 and h < 480 then
		-- Compact mobile phone height: keep toast cleanly positioned near top-bottom edge without hitting Boss banner!
		toastLabel.Position = commsCard.Visible and UDim2.new(0.5, 0, 1, -210) or UDim2.new(0.5, 0, 1, -118)
	else
		toastLabel.Position = commsCard.Visible and UDim2.new(0.5, 0, 1, -274) or UDim2.new(0.5, 0, 1, -154)
	end
end
commsCard:GetPropertyChangedSignal("Visible"):Connect(updateToastPosition)
commsCloseBtn.MouseButton1Click:Connect(function()
	commsToken += 1
	commsCard.Visible = false
end)

-- 7-TAB V.S.A. HANGAR, MISSION CONTROL BAY & APOLLO-GLENDALE FLIGHT DECK MODAL (ZIndex=10)
local shopModal = Instance.new("Frame")
shopModal.Name = "ShopModal"
shopModal.AnchorPoint = Vector2.new(0.5, 0.5)
shopModal.Size = UDim2.new(0, 740, 0, 480)
shopModal.Position = UDim2.new(0.5, 0, 0.5, 0)
shopModal.BackgroundColor3 = Color3.fromRGB(16, 22, 36)
shopModal.Visible = false
shopModal.ZIndex = 10
shopModal.Parent = gui
corner(shopModal, 18)
stroke(shopModal, Color3.fromRGB(36, 195, 188), 2.5)

local shopScale = Instance.new("UIScale")
shopScale.Parent = shopModal

-- BP-05: APOLLO-GLENDALE FLIGHT DEBRIEF CARD (ZIndex=25, Ethical Peak-End Stopping Cue!)
local debriefModal = Instance.new("Frame")
debriefModal.Name = "FlightDebriefModal"
debriefModal.AnchorPoint = Vector2.new(0.5, 0.5)
debriefModal.Size = UDim2.new(0, 476, 0, 306)
debriefModal.Position = UDim2.new(0.5, 0, 0.5, 0)
debriefModal.BackgroundColor3 = Color3.fromRGB(14, 22, 38)
debriefModal.Visible = false
debriefModal.ZIndex = 25
debriefModal.Parent = gui
corner(debriefModal, 18)
stroke(debriefModal, Color3.fromRGB(248, 198, 68), 3)

local debriefScale = Instance.new("UIScale")
debriefScale.Parent = debriefModal

local debriefBanner = Instance.new("Frame")
debriefBanner.Size = UDim2.new(1, -24, 0, 48)
debriefBanner.Position = UDim2.new(0, 12, 0, 12)
debriefBanner.BackgroundColor3 = Color3.fromRGB(22, 38, 62)
debriefBanner.Parent = debriefModal
corner(debriefBanner, 12)
stroke(debriefBanner, Color3.fromRGB(36, 195, 188), 1.8)

local debriefTitle = Instance.new("TextLabel")
debriefTitle.Size = UDim2.new(1, -16, 1, 0)
debriefTitle.Position = UDim2.new(0, 8, 0, 0)
debriefTitle.BackgroundTransparency = 1
debriefTitle.Text = "🏆 APOLLO-GLENDALE FLIGHT #1 COMPLETE!"
debriefTitle.TextColor3 = Color3.fromRGB(255, 224, 92)
debriefTitle.Font = Enum.Font.FredokaOne
debriefTitle.TextScaled = true
debriefTitle.Parent = debriefBanner
local debriefTitleCap = Instance.new("UITextSizeConstraint")
debriefTitleCap.MaxTextSize = 20
debriefTitleCap.Parent = debriefTitle

local debriefStats = Instance.new("TextLabel")
debriefStats.Size = UDim2.new(1, -32, 0, 120)
debriefStats.Position = UDim2.new(0, 16, 0, 72)
debriefStats.BackgroundColor3 = Color3.fromRGB(20, 30, 50)
debriefStats.Text = ""
debriefStats.TextColor3 = Color3.fromRGB(226, 240, 255)
debriefStats.Font = Enum.Font.GothamBold
debriefStats.TextSize = 13
debriefStats.TextWrapped = true
debriefStats.Parent = debriefModal
corner(debriefStats, 12)
stroke(debriefStats, Color3.fromRGB(55, 90, 130), 1.5)
local debriefStatsPad = Instance.new("UIPadding")
debriefStatsPad.PaddingLeft = UDim.new(0, 12)
debriefStatsPad.PaddingRight = UDim.new(0, 12)
debriefStatsPad.Parent = debriefStats

local debriefNote = Instance.new("TextLabel")
debriefNote.Size = UDim2.new(1, -32, 0, 34)
debriefNote.Position = UDim2.new(0, 16, 0, 198)
debriefNote.BackgroundTransparency = 1
debriefNote.Text = "All Flight Wings, multipliers & Boss Trophies are saved forever — launch again or take a proud victory break!"
debriefNote.TextColor3 = Color3.fromRGB(168, 228, 222)
debriefNote.Font = Enum.Font.GothamBold
debriefNote.TextSize = 12
debriefNote.TextWrapped = true
debriefNote.Parent = debriefModal

local debriefNextBtn = Instance.new("TextButton")
debriefNextBtn.Size = UDim2.new(0.5, -22, 0, 46)
debriefNextBtn.Position = UDim2.new(0, 16, 1, -60)
debriefNextBtn.BackgroundColor3 = Color3.fromRGB(36, 172, 118)
debriefNextBtn.Text = "🚀 Start Flight #2"
debriefNextBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
debriefNextBtn.Font = Enum.Font.GothamBlack
debriefNextBtn.TextScaled = true
debriefNextBtn.Parent = debriefModal
corner(debriefNextBtn, 11)
local debriefNextPad = Instance.new("UIPadding")
debriefNextPad.PaddingLeft = UDim.new(0, 6)
debriefNextPad.PaddingRight = UDim.new(0, 6)
debriefNextPad.Parent = debriefNextBtn
local debriefNextCap = Instance.new("UITextSizeConstraint")
debriefNextCap.MaxTextSize = 14
debriefNextCap.Parent = debriefNextBtn

local debriefSaveBtn = Instance.new("TextButton")
debriefSaveBtn.Size = UDim2.new(0.5, -22, 0, 46)
debriefSaveBtn.Position = UDim2.new(0.5, 6, 1, -60)
debriefSaveBtn.BackgroundColor3 = Color3.fromRGB(46, 122, 192)
debriefSaveBtn.Text = "⭐ Progress Saved — Great Session!"
debriefSaveBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
debriefSaveBtn.Font = Enum.Font.GothamBlack
debriefSaveBtn.TextScaled = true
debriefSaveBtn.Parent = debriefModal
corner(debriefSaveBtn, 11)
local debriefSavePad = Instance.new("UIPadding")
debriefSavePad.PaddingLeft = UDim.new(0, 6)
debriefSavePad.PaddingRight = UDim.new(0, 6)
debriefSavePad.Parent = debriefSaveBtn
local debriefSaveCap = Instance.new("UITextSizeConstraint")
debriefSaveCap.MaxTextSize = 13
debriefSaveCap.Parent = debriefSaveBtn

local lastDebriefRank = 1
local function showFlightDebrief(rank)
	lastDebriefRank = math.max(1, tonumber(rank) or 1)
	shopModal.Visible = false
	local ls = player:FindFirstChild("leaderstats")
	local starOreVal = ls and ls:FindFirstChild("StarOre")
	local minedCount = starOreVal and starOreVal.Value or 0
	local trophies = player:GetAttribute("BossTrophies") or 0
	local cashMult = GameConfig.GetRebirthCashMult(lastDebriefRank)
	local pieceMult = GameConfig.GetRebirthPieceMult(lastDebriefRank)
	local wingPerk = lastDebriefRank >= 3 and "Unlocked: +25% Permanent Launch Bay Sell Bonus!"
		or (lastDebriefRank == 2 and "Unlocked: Keep Upgraded Astro-Pup Leashes Forever!"
		or "Unlocked: +15% Permanent Walk & Rover Speed!")

	debriefTitle.Text = "🏆 APOLLO-GLENDALE FLIGHT #" .. tostring(lastDebriefRank) .. " COMPLETE!"
	debriefStats.Text = string.format(
		"☄ Career Star-Ore Mined: %s   •   🏆 Trophies: %s\n💵 Permanent Cash Multiplier: %.2fx\n💎 Permanent Star-Ore Yield: %.2fx\n🎖️ %s",
		formatNum(minedCount), formatNum(trophies), cashMult, pieceMult, wingPerk
	)
	debriefNextBtn.Text = "🚀 Start Flight #" .. tostring(lastDebriefRank + 1)
	debriefModal.Visible = true
end

debriefNextBtn.MouseButton1Click:Connect(function()
	fireAudioCue("UIClick")
	debriefModal.Visible = false
	showToast("🚀 Flight #" .. tostring(lastDebriefRank + 1) .. " underway — your permanent V.S.A. Wing perks are active!")
end)

debriefSaveBtn.MouseButton1Click:Connect(function()
	fireAudioCue("UIClick")
	debriefModal.Visible = false
	showToast("⭐ Flight #" .. tostring(lastDebriefRank) .. " Wings & progress safely saved — awesome mission today!")
end)

-- Unified Responsive HUD Layout (uses gui.AbsoluteSize so TopBarInset is respected on Phones, Tablets & Desktops!)
local function updateResponsiveLayout()
	local abs = gui.AbsoluteSize
	local w = abs.X > 100 and abs.X or (camera and camera.ViewportSize.X or 1280)
	local h = abs.Y > 100 and abs.Y or (camera and (camera.ViewportSize.Y - 58) or 662)

	shopScale.Scale = math.clamp(math.min(1, (w - 20) / 740, (h - 20) / 480), 0.48, 1)
	debriefScale.Scale = math.clamp(math.min(1, (w - 24) / 486, (h - 24) / 316), 0.56, 1)
	toastScale.Scale = math.clamp(math.min(1, (w - 24) / 530), 0.62, 1)
	commsScale.Scale = math.clamp(math.min(1, (w - 24) / 560, (h - 110) / 260), 0.58, 1)

	-- Scale side docks and top banners cleanly on tablets (<1050px) and phones (<850px) so ZERO panels collide!
	local hudScale = math.clamp(math.min(1, w / 1060, h / 560), 0.56, 1)
	rightScale.Scale = hudScale
	dockScale.Scale = hudScale

	if w < 850 or h < 600 then
		-- Compact phone/widescreen Android tablet layout: keep rightPanel cleanly above Jump button & top banners clear of rightPanel!
		topScale.Scale = math.clamp(math.min(1, (w - 536 * hudScale) / 470, h / 540), 0.44, 1)
		rightPanel.Position = UDim2.new(1, -8, 0, 6)
		actionDock.Position = UDim2.new(0, 8, 0.34, 0)
		commsCard.Position = UDim2.new(0.5, 0, 1, -108)
	else
		topScale.Scale = math.clamp(math.min(1, (w - 340 * hudScale) / 470, h / 540), 0.52, 1)
		rightPanel.Position = UDim2.new(1, -14, 0, 158)
		actionDock.Position = UDim2.new(0, 14, 0.5, 0)
		commsCard.Position = UDim2.new(0.5, 0, 1, -158)
	end
	updateToastPosition()
end

updateResponsiveLayout()
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(updateResponsiveLayout)
if camera then
	camera:GetPropertyChangedSignal("ViewportSize"):Connect(updateResponsiveLayout)
end

local shopHeader = Instance.new("TextLabel")
shopHeader.Size = UDim2.new(0.58, 0, 0, 46)
shopHeader.Position = UDim2.new(0, 18, 0, 6)
shopHeader.BackgroundTransparency = 1
shopHeader.Text = "🛰️ V.S.A. HANGAR & FLIGHT DECK"
shopHeader.TextColor3 = Color3.fromRGB(248, 212, 92)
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
tabRow.Size = UDim2.new(1, -28, 0, 38)
tabRow.Position = UDim2.new(0, 14, 0, 56)
tabRow.BackgroundTransparency = 1
tabRow.Parent = shopModal

local tabLayout = Instance.new("UIListLayout")
tabLayout.FillDirection = Enum.FillDirection.Horizontal
tabLayout.Padding = UDim.new(0, 5)
tabLayout.Parent = tabRow

-- =====================================================================
-- SPRINT B (v6.6): SIDE-BY-SIDE NASA/JPL HANGAR CONSOLE!
-- Left Pane (52%): Illustrated Item Catalog | Right Pane (43%): 1 Shared 3D Turntable + Visual Stat Bars
-- =====================================================================
local listScroll = Instance.new("ScrollingFrame")
listScroll.Name = "HangarListScroll"
listScroll.Size = UDim2.new(0, 386, 1, -116)
listScroll.Position = UDim2.new(0, 14, 0, 102)
listScroll.BackgroundTransparency = 1
listScroll.ScrollBarThickness = 7
listScroll.ScrollBarImageColor3 = Color3.fromRGB(75, 205, 215)
listScroll.CanvasSize = UDim2.new(0, 0, 0, 400)
listScroll.Parent = shopModal

local listLayout = Instance.new("UIListLayout")
listLayout.Padding = UDim.new(0, 6)
listLayout.Parent = listScroll

local inspectorPane = Instance.new("Frame")
inspectorPane.Name = "HangarInspectorPane"
inspectorPane.Size = UDim2.new(0, 316, 1, -116)
inspectorPane.Position = UDim2.new(0, 410, 0, 102)
inspectorPane.BackgroundColor3 = Color3.fromRGB(11, 18, 32)
inspectorPane.Parent = shopModal
corner(inspectorPane, 14)
local inspectorStroke = stroke(inspectorPane, Color3.fromRGB(36, 195, 188), 2)

-- 1 SINGLE SHARED 3D VIEWPORTFRAME TURNTABLE (paused when Hangar closed, drag-to-spin enabled!)
local previewViewport = Instance.new("ViewportFrame")
previewViewport.Name = "Hangar3DTurntable"
previewViewport.Size = UDim2.new(1, -16, 0, 146)
previewViewport.Position = UDim2.new(0, 8, 0, 8)
previewViewport.BackgroundColor3 = Color3.fromRGB(16, 26, 44)
previewViewport.Ambient = Color3.fromRGB(165, 178, 198)
previewViewport.LightColor = Color3.fromRGB(255, 242, 215)
previewViewport.LightDirection = Vector3.new(-1, -1, -1)
previewViewport.Active = true
previewViewport.Parent = inspectorPane
corner(previewViewport, 11)
stroke(previewViewport, Color3.fromRGB(48, 84, 118), 1.5)

local previewCamera = Instance.new("Camera")
previewCamera.FieldOfView = 36
previewCamera.CFrame = CFrame.lookAt(Vector3.new(0, 3.6, 13.2), Vector3.new(0, 0.35, 0))
previewCamera.Parent = previewViewport
previewViewport.CurrentCamera = previewCamera

local vpTag = Instance.new("TextLabel")
vpTag.Size = UDim2.new(0, 96, 0, 18)
vpTag.Position = UDim2.new(0, 7, 0, 6)
vpTag.BackgroundColor3 = Color3.fromRGB(12, 20, 36)
vpTag.BackgroundTransparency = 0.25
vpTag.Text = "🛰️ 3D SPEC"
vpTag.TextColor3 = Color3.fromRGB(110, 238, 228)
vpTag.Font = Enum.Font.GothamBlack
vpTag.TextSize = 10
vpTag.Parent = previewViewport
corner(vpTag, 5)

local vpSpinHint = Instance.new("TextLabel")
vpSpinHint.Size = UDim2.new(0, 94, 0, 18)
vpSpinHint.Position = UDim2.new(1, -100, 1, -24)
vpSpinHint.BackgroundColor3 = Color3.fromRGB(12, 20, 36)
vpSpinHint.BackgroundTransparency = 0.25
vpSpinHint.Text = "↻ Drag to spin"
vpSpinHint.TextColor3 = Color3.fromRGB(200, 220, 240)
vpSpinHint.Font = Enum.Font.GothamBold
vpSpinHint.TextSize = 10
vpSpinHint.Parent = previewViewport
corner(vpSpinHint, 5)

local inspectorTitle = Instance.new("TextLabel")
inspectorTitle.Size = UDim2.new(1, -18, 0, 22)
inspectorTitle.Position = UDim2.new(0, 9, 0, 159)
inspectorTitle.BackgroundTransparency = 1
inspectorTitle.Text = "Astro Quad Rover"
inspectorTitle.TextColor3 = Color3.fromRGB(255, 245, 215)
inspectorTitle.Font = Enum.Font.FredokaOne
inspectorTitle.TextSize = 17
inspectorTitle.TextTruncate = Enum.TextTruncate.AtEnd
inspectorTitle.TextXAlignment = Enum.TextXAlignment.Left
inspectorTitle.Parent = inspectorPane

local inspectorSub = Instance.new("TextLabel")
inspectorSub.Size = UDim2.new(1, -18, 0, 16)
inspectorSub.Position = UDim2.new(0, 9, 0, 181)
inspectorSub.BackgroundTransparency = 1
inspectorSub.Text = ""
inspectorSub.TextColor3 = Color3.fromRGB(165, 198, 228)
inspectorSub.Font = Enum.Font.GothamBold
inspectorSub.TextSize = 11
inspectorSub.TextTruncate = Enum.TextTruncate.AtEnd
inspectorSub.TextXAlignment = Enum.TextXAlignment.Left
inspectorSub.Parent = inspectorPane

local chipRow = Instance.new("Frame")
chipRow.Size = UDim2.new(1, -18, 0, 20)
chipRow.Position = UDim2.new(0, 9, 0, 199)
chipRow.BackgroundTransparency = 1
chipRow.Parent = inspectorPane

local chipLayout = Instance.new("UIListLayout")
chipLayout.FillDirection = Enum.FillDirection.Horizontal
chipLayout.Padding = UDim.new(0, 6)
chipLayout.Parent = chipRow

local statsHolder = Instance.new("Frame")
statsHolder.Size = UDim2.new(1, -18, 0, 84)
statsHolder.Position = UDim2.new(0, 9, 0, 223)
statsHolder.BackgroundTransparency = 1
statsHolder.Parent = inspectorPane

local statsLayout = Instance.new("UIListLayout")
statsLayout.Padding = UDim.new(0, 4)
statsLayout.Parent = statsHolder

local inspectorActionBtn = Instance.new("TextButton")
inspectorActionBtn.Name = "InspectorActionBtn"
inspectorActionBtn.Size = UDim2.new(1, -18, 0, 44)
inspectorActionBtn.Position = UDim2.new(0, 9, 1, -52)
inspectorActionBtn.BackgroundColor3 = Color3.fromRGB(34, 168, 95)
inspectorActionBtn.Text = "BUY"
inspectorActionBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
inspectorActionBtn.TextStrokeTransparency = 0.3
inspectorActionBtn.Font = Enum.Font.GothamBlack
inspectorActionBtn.TextSize = 14
inspectorActionBtn.TextWrapped = true
inspectorActionBtn.Parent = inspectorPane
corner(inspectorActionBtn, 11)

local currentTab = "Vehicles"
local tabButtons = {}
local currentCash = 0
local rebirthConfirmUntil = 0
local livePlotStatsLbl = nil
local livePlotCollectBtn = nil
local selectedKeyByTab = {}
local currentInspectorAction = nil

-- Single 3D Preview state + smooth drag-to-spin & zero-churn Heartbeat!
local activePreviewModel = nil
local lastPreviewKey = nil
local previewYaw = math.rad(28)
local isDraggingPreview = false
local activeDragInput = nil
local dragLastX = 0

previewViewport.InputBegan:Connect(function(input)
	if not isDraggingPreview and (input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch) then
		isDraggingPreview = true
		activeDragInput = input
		dragLastX = input.Position.X
	end
end)

UserInputService.InputChanged:Connect(function(input)
	if not isDraggingPreview or not activeDragInput then return end
	local isSameTouch = (activeDragInput.UserInputType == Enum.UserInputType.Touch and input == activeDragInput)
	local isMouseMove = (activeDragInput.UserInputType == Enum.UserInputType.MouseButton1 and input.UserInputType == Enum.UserInputType.MouseMovement)
	if isSameTouch or isMouseMove then
		local dx = input.Position.X - dragLastX
		dragLastX = input.Position.X
		previewYaw += dx * 0.015
	end
end)

UserInputService.InputEnded:Connect(function(input)
	if activeDragInput and input == activeDragInput then
		isDraggingPreview = false
		activeDragInput = nil
	end
end)

shopModal:GetPropertyChangedSignal("Visible"):Connect(function()
	if not shopModal.Visible then
		isDraggingPreview = false
		activeDragInput = nil
	end
end)

RunService.Heartbeat:Connect(function(dt)
	if not shopModal.Visible or not activePreviewModel or not activePreviewModel.Parent then
		return
	end
	if not isDraggingPreview then
		previewYaw += dt * 0.58
	end
	activePreviewModel:PivotTo(CFrame.Angles(0, previewYaw, 0))
end)

local function set3DPreview(previewKey, tabKey, item)
	if lastPreviewKey == previewKey and activePreviewModel and activePreviewModel.Parent then
		return
	end
	lastPreviewKey = previewKey
	if activePreviewModel then
		activePreviewModel:Destroy()
		activePreviewModel = nil
	end
	local model = HangarPreviewBuilder.Build3DPreview(tabKey, item)
	model.Parent = previewViewport
	activePreviewModel = model
	previewYaw = math.rad(28)
	activePreviewModel:PivotTo(CFrame.Angles(0, previewYaw, 0))
end

inspectorActionBtn.MouseButton1Click:Connect(function()
	if currentInspectorAction then
		fireAudioCue("UIClick")
		currentInspectorAction()
	end
end)

closeBtn.MouseButton1Click:Connect(function()
	shopModal.Visible = false
	isDraggingPreview = false
	rebirthConfirmUntil = 0
end)

local function hasOwnedVehicle(vId)
	local s = player:GetAttribute("OwnedVehicles") or ""
	return string.find(s, "," .. tostring(vId) .. ",", 1, true) ~= nil
end

local function clearChildrenOfClass(parent, className)
	for _, ch in ipairs(parent:GetChildren()) do
		if ch:IsA(className) then ch:Destroy() end
	end
end

local function addMilestoneChip(text, bgColor, textColor)
	local chip = Instance.new("TextLabel")
	chip.AutomaticSize = Enum.AutomaticSize.X
	chip.Size = UDim2.new(0, 0, 1, 0)
	chip.BackgroundColor3 = bgColor
	chip.Text = "  " .. text .. "  "
	chip.TextColor3 = textColor or Color3.fromRGB(16, 20, 30)
	chip.Font = Enum.Font.GothamBlack
	chip.TextSize = 10
	chip.Parent = chipRow
	corner(chip, 6)
end

-- Visual Stat Comparison Bar with emerald green +delta segment!
local function addStatBar(label, valueText, deltaText, baseRatio, targetRatio, barColor)
	local row = Instance.new("Frame")
	row.Size = UDim2.new(1, 0, 0, 25)
	row.BackgroundTransparency = 1
	row.Parent = statsHolder

	local lbl = Instance.new("TextLabel")
	lbl.Size = UDim2.new(0.45, 0, 0, 13)
	lbl.BackgroundTransparency = 1
	lbl.Text = label
	lbl.TextColor3 = Color3.fromRGB(190, 212, 236)
	lbl.Font = Enum.Font.GothamBold
	lbl.TextSize = 11
	lbl.TextXAlignment = Enum.TextXAlignment.Left
	lbl.Parent = row

	local valLbl = Instance.new("TextLabel")
	valLbl.Size = UDim2.new(0.55, 0, 0, 13)
	valLbl.Position = UDim2.new(0.45, 0, 0, 0)
	valLbl.BackgroundTransparency = 1
	valLbl.Text = deltaText and (valueText .. "  " .. deltaText) or valueText
	valLbl.TextColor3 = deltaText and Color3.fromRGB(110, 252, 155) or Color3.fromRGB(240, 246, 255)
	valLbl.Font = Enum.Font.GothamBlack
	valLbl.TextSize = 11
	valLbl.TextXAlignment = Enum.TextXAlignment.Right
	valLbl.Parent = row

	local track = Instance.new("Frame")
	track.Size = UDim2.new(1, 0, 0, 8)
	track.Position = UDim2.new(0, 0, 0, 15)
	track.BackgroundColor3 = Color3.fromRGB(24, 34, 54)
	track.Parent = row
	corner(track, 4)

	local bR = math.clamp(baseRatio or 0, 0, 1)
	local tR = math.clamp(targetRatio or bR, 0, 1)

	if tR > bR then
		local gainFill = Instance.new("Frame")
		gainFill.Size = UDim2.new(tR, 0, 1, 0)
		gainFill.BackgroundColor3 = Color3.fromRGB(72, 245, 145)
		gainFill.Parent = track
		corner(gainFill, 4)
	end

	local baseFill = Instance.new("Frame")
	baseFill.Size = UDim2.new(math.min(bR, tR), 0, 1, 0)
	baseFill.BackgroundColor3 = barColor or Color3.fromRGB(36, 195, 188)
	baseFill.Parent = track
	corner(baseFill, 4)
end

local function makeCustomCard(height, accentColor)
	local card = Instance.new("Frame")
	card.Size = UDim2.new(1, -10, 0, height)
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
		"Rate: $%s/s • Sell: %.2fx\nVault Ready: $%s",
		formatNum(plotRate), sellMult, formatNum(vaultCash)
	)
	livePlotCollectBtn.BackgroundColor3 = vaultCash > 0 and Color3.fromRGB(36, 185, 95) or Color3.fromRGB(64, 74, 92)
	livePlotCollectBtn.Text = vaultCash > 0 and ("COLLECT\n$" .. formatNum(vaultCash)) or "VAULT\nEMPTY"
end

local function getMilestoneChipsFor(tabKey, item)
	local chips = {}
	if tabKey == "Vehicles" then
		if (item.Seats or 1) >= 2 then table.insert(chips, { "2 SEATS CO-OP!", Color3.fromRGB(70, 235, 165) }) end
		if item.Id == 2 then table.insert(chips, { "UNLOCKS T3 GOLD!", Color3.fromRGB(255, 212, 72) })
		elseif item.Id == 5 then table.insert(chips, { "UNLOCKS T4 VERDUGO!", Color3.fromRGB(235, 115, 255) })
		elseif item.Id == 9 then table.insert(chips, { "UNLOCKS T5 MAGMA!", Color3.fromRGB(255, 135, 55) })
		elseif item.Id == 13 then table.insert(chips, { "TWIN CANNONS • T6!", Color3.fromRGB(75, 245, 230) })
		elseif item.Id >= 14 then table.insert(chips, { "TWIN CANNONS!", Color3.fromRGB(255, 212, 72) }) end
	elseif tabKey == "Drills" then
		if item.Id == 3 then table.insert(chips, { "UNLOCKS T3 GOLD!", Color3.fromRGB(255, 212, 72) })
		elseif item.Id == 6 then table.insert(chips, { "UNLOCKS T4 VERDUGO!", Color3.fromRGB(235, 115, 255) })
		elseif item.Id == 10 then table.insert(chips, { "UNLOCKS T5 MAGMA!", Color3.fromRGB(255, 135, 55) })
		elseif item.Id == 14 then table.insert(chips, { "UNLOCKS T6 RIFT!", Color3.fromRGB(75, 245, 230) })
		elseif item.Id == 20 then table.insert(chips, { "ULTIMATE TIER 20!", Color3.fromRGB(255, 224, 92) }) end
		if (item.YieldMult or 1) >= 2 then
			table.insert(chips, { string.format("%.1fx ORE YIELD", item.YieldMult), Color3.fromRGB(115, 242, 255) })
		end
	elseif tabKey == "Blasters" then
		if (item.Projectiles or 1) >= 2 then
			table.insert(chips, { tostring(item.Projectiles) .. "x MULTI-ORB!", Color3.fromRGB(115, 242, 255) })
		end
		if (item.SplashRadius or 0) >= 6 then
			table.insert(chips, { "WIDE SPLASH POP!", Color3.fromRGB(255, 195, 72) })
		end
	elseif tabKey == "Backpacks" then
		if item.Capacity >= 160 then
			table.insert(chips, { "DEEP HAUL PACK!", Color3.fromRGB(115, 242, 255) })
		end
		if item.Id == 20 then
			table.insert(chips, { "2,000 MAX PIECES!", Color3.fromRGB(255, 224, 92) })
		end
	elseif tabKey == "Leashes" then
		table.insert(chips, { "+20% V.S.A. SELL BUFF!", Color3.fromRGB(95, 245, 165) })
		table.insert(chips, { tostring(item.MaxDogs) .. " ASTRO-PUPS", Color3.fromRGB(255, 212, 72) })
	end
	return chips
end

-- Forward declaration so row click handlers can re-render cleanly!
local rebuildShopList

local function populateStandardInspector(tabKey, item, eqVeh, bpLv, drillLv, blasterLv, leashLv)
	local accent = item.Color or item.BodyColor or Color3.fromRGB(36, 195, 188)
	inspectorStroke.Color = accent
	inspectorTitle.Text = "#" .. tostring(item.Id) .. "  " .. item.Name
	inspectorSub.Text = item.Class and (string.upper(item.Class) .. " CLASS  •  " .. (item.Desc or "")) or (item.Desc or "")
	set3DPreview(tabKey .. "_" .. tostring(item.Id), tabKey, item)

	clearChildrenOfClass(chipRow, "GuiObject")
	clearChildrenOfClass(statsHolder, "GuiObject")
	local chips = getMilestoneChipsFor(tabKey, item)
	for i = 1, math.min(2, #chips) do
		addMilestoneChip(chips[i][1], chips[i][2])
	end

	local canAfford = currentCash >= (item.Cost or 0)
	currentInspectorAction = nil

	if tabKey == "Vehicles" then
		local cur = eqVeh > 0 and GameConfig.Vehicles[eqVeh] or nil
		local curCargo = cur and (cur.StorageCapacity or 0) or 0
		local curPlow = cur and (cur.MineDamage or 0) or 0
		local curSpeed = cur and (cur.MaxSpeed or 0) or 0
		local dCargo = (item.StorageCapacity or 0) - curCargo
		local dPlow = (item.MineDamage or 0) - curPlow
		local dSpeed = (item.MaxSpeed or 0) - curSpeed
		addStatBar("Cargo Hold", "+" .. formatNum(item.StorageCapacity), dCargo > 0 and ("(+" .. formatNum(dCargo) .. ")") or nil, math.sqrt(curCargo / 4400), math.sqrt((item.StorageCapacity or 0) / 4400), Color3.fromRGB(36, 195, 188))
		addStatBar("Plow Power", formatNum(item.MineDamage) .. " DMG", dPlow > 0 and ("(+" .. formatNum(dPlow) .. ")") or nil, math.sqrt(curPlow / 50000), math.sqrt((item.MineDamage or 0) / 50000), Color3.fromRGB(248, 195, 65))
		addStatBar("Top Speed", tostring(item.MaxSpeed) .. " mph", dSpeed > 0 and ("(+" .. tostring(dSpeed) .. ")") or nil, curSpeed / 120, (item.MaxSpeed or 0) / 120, Color3.fromRGB(95, 190, 255))

		local owned = hasOwnedVehicle(item.Id)
		if owned and eqVeh == item.Id then
			inspectorActionBtn.Text = "🚀 SPAWN ROVER"
			inspectorActionBtn.BackgroundColor3 = Color3.fromRGB(34, 168, 95)
		elseif owned then
			inspectorActionBtn.Text = "EQUIP & SPAWN"
			inspectorActionBtn.BackgroundColor3 = Color3.fromRGB(40, 130, 225)
		else
			inspectorActionBtn.Text = canAfford and ("BUY ROVER  $" .. formatNum(item.Cost)) or ("NEED $" .. formatNum(item.Cost - currentCash) .. " MORE")
			inspectorActionBtn.BackgroundColor3 = canAfford and Color3.fromRGB(34, 168, 95) or Color3.fromRGB(68, 76, 96)
		end
		currentInspectorAction = function()
			ShopAction:FireServer("BuyOrEquipVehicle", item.Id)
			if owned or canAfford then
				shopModal.Visible = false
				isDraggingPreview = false
				rebirthConfirmUntil = 0
			end
		end

	elseif tabKey == "Backpacks" then
		local cur = GameConfig.Backpacks[bpLv] or GameConfig.Backpacks[1]
		local dCap = item.Capacity - cur.Capacity
		addStatBar("Star-Ore Hold", formatNum(item.Capacity) .. " Pieces", dCap > 0 and ("(+" .. formatNum(dCap) .. ")") or nil, math.sqrt(cur.Capacity / 2000), math.sqrt(item.Capacity / 2000), Color3.fromRGB(36, 195, 188))
		addStatBar("Pack Tier", "Tier " .. tostring(item.Id) .. " / 20", item.Id > bpLv and ("(+" .. tostring(item.Id - bpLv) .. ")") or nil, bpLv / 20, item.Id / 20, Color3.fromRGB(248, 195, 65))
		addStatBar("Haul Efficiency", string.format("%.1fx Bigger", item.Capacity / 10), nil, 0, math.min(1, item.Id / 20), Color3.fromRGB(115, 225, 255))

		if bpLv >= item.Id then
			inspectorActionBtn.Text = bpLv == item.Id and "✓ EQUIPPED" or "✓ OWNED"
			inspectorActionBtn.BackgroundColor3 = Color3.fromRGB(54, 68, 92)
		else
			inspectorActionBtn.Text = canAfford and ("BUY PACK  $" .. formatNum(item.Cost)) or ("NEED $" .. formatNum(item.Cost - currentCash) .. " MORE")
			inspectorActionBtn.BackgroundColor3 = canAfford and Color3.fromRGB(34, 168, 95) or Color3.fromRGB(68, 76, 96)
			currentInspectorAction = function()
				ShopAction:FireServer("BuyBackpack", item.Id)
			end
		end

	elseif tabKey == "Drills" then
		local cur = GameConfig.Drills[drillLv] or GameConfig.Drills[1]
		local dDmg = item.Damage - cur.Damage
		local dYld = (item.YieldMult or 1) - (cur.YieldMult or 1)
		local dRng = item.Range - cur.Range
		addStatBar("Drill Power", formatNum(item.Damage) .. " DMG", dDmg > 0 and ("(+" .. formatNum(dDmg) .. ")") or nil, math.sqrt(cur.Damage / 34000), math.sqrt(item.Damage / 34000), Color3.fromRGB(248, 195, 65))
		addStatBar("Ore Yield", string.format("%.2fx", item.YieldMult or 1), dYld > 0.01 and string.format("(+%.2fx)", dYld) or nil, (cur.YieldMult or 1) / 13, (item.YieldMult or 1) / 13, Color3.fromRGB(36, 195, 188))
		addStatBar("Reach Range", tostring(item.Range) .. " studs", dRng > 0 and ("(+" .. tostring(dRng) .. ")") or nil, cur.Range / 30, item.Range / 30, Color3.fromRGB(115, 205, 255))

		if drillLv >= item.Id then
			inspectorActionBtn.Text = drillLv == item.Id and "✓ EQUIPPED" or "✓ OWNED"
			inspectorActionBtn.BackgroundColor3 = Color3.fromRGB(54, 68, 92)
		else
			inspectorActionBtn.Text = canAfford and ("BUY DRILL  $" .. formatNum(item.Cost)) or ("NEED $" .. formatNum(item.Cost - currentCash) .. " MORE")
			inspectorActionBtn.BackgroundColor3 = canAfford and Color3.fromRGB(34, 168, 95) or Color3.fromRGB(68, 76, 96)
			currentInspectorAction = function()
				ShopAction:FireServer("BuyDrill", item.Id)
			end
		end

	elseif tabKey == "Blasters" then
		local cur = GameConfig.Blasters[blasterLv] or GameConfig.Blasters[1]
		local curVolley = cur.Damage * (cur.Projectiles or 1)
		local itemVolley = item.Damage * (item.Projectiles or 1)
		local dVol = itemVolley - curVolley
		local dProj = (item.Projectiles or 1) - (cur.Projectiles or 1)
		local dSpl = (item.SplashRadius or 0) - (cur.SplashRadius or 0)
		addStatBar("Volley Power", formatNum(itemVolley) .. " DMG", dVol > 0 and ("(+" .. formatNum(dVol) .. ")") or nil, math.sqrt(curVolley / 5600), math.sqrt(itemVolley / 5600), Color3.fromRGB(255, 125, 195))
		addStatBar("Star-Orbs", tostring(item.Projectiles or 1) .. "x Orbs", dProj > 0 and ("(+" .. tostring(dProj) .. ")") or nil, (cur.Projectiles or 1) / 5, (item.Projectiles or 1) / 5, Color3.fromRGB(85, 225, 255))
		addStatBar("Splash Pop", tostring(item.SplashRadius or 0) .. " studs", dSpl > 0 and ("(+" .. tostring(dSpl) .. ")") or nil, (cur.SplashRadius or 0) / 20, (item.SplashRadius or 0) / 20, Color3.fromRGB(248, 195, 65))

		if blasterLv >= item.Id then
			inspectorActionBtn.Text = blasterLv == item.Id and "✓ EQUIPPED" or "✓ OWNED"
			inspectorActionBtn.BackgroundColor3 = Color3.fromRGB(54, 68, 92)
		else
			inspectorActionBtn.Text = canAfford and ("BUY BLASTER  $" .. formatNum(item.Cost)) or ("NEED $" .. formatNum(item.Cost - currentCash) .. " MORE")
			inspectorActionBtn.BackgroundColor3 = canAfford and Color3.fromRGB(34, 168, 95) or Color3.fromRGB(68, 76, 96)
			currentInspectorAction = function()
				ShopAction:FireServer("BuyBlaster", item.Id)
			end
		end

	elseif tabKey == "Leashes" then
		local cur = GameConfig.Leashes[leashLv] or GameConfig.Leashes[1]
		local dDogs = item.MaxDogs - cur.MaxDogs
		local dPay = item.PayMultiplier - cur.PayMultiplier
		addStatBar("Astro-Pup Pack", tostring(item.MaxDogs) .. " Pups", dDogs > 0 and ("(+" .. tostring(dDogs) .. ")") or nil, cur.MaxDogs / 8, item.MaxDogs / 8, Color3.fromRGB(248, 195, 65))
		addStatBar("Stroll Pay", string.format("%.2fx", item.PayMultiplier), dPay > 0.01 and string.format("(+%.2fx)", dPay) or nil, cur.PayMultiplier / 4.5, item.PayMultiplier / 4.5, Color3.fromRGB(72, 235, 160))
		addStatBar("V.S.A. Sell Buff", "+20% Sell Bonus", nil, 0, 1, Color3.fromRGB(36, 195, 188))

		if leashLv >= item.Id then
			inspectorActionBtn.Text = leashLv == item.Id and "✓ EQUIPPED" or "✓ OWNED"
			inspectorActionBtn.BackgroundColor3 = Color3.fromRGB(54, 68, 92)
		else
			inspectorActionBtn.Text = canAfford and ("BUY LEASH  $" .. formatNum(item.Cost)) or ("NEED $" .. formatNum(item.Cost - currentCash) .. " MORE")
			inspectorActionBtn.BackgroundColor3 = canAfford and Color3.fromRGB(34, 168, 95) or Color3.fromRGB(68, 76, 96)
			currentInspectorAction = function()
				ShopAction:FireServer("BuyLeash", item.Id)
			end
		end
	end
end

rebuildShopList = function(autoScrollToNext)
	livePlotStatsLbl = nil
	livePlotCollectBtn = nil
	for _, ch in ipairs(listScroll:GetChildren()) do
		if ch:IsA("GuiObject") then ch:Destroy() end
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
	-- SPECIAL TAB 6: PERSONAL HQ MISSION CONTROL BAY (LIVE VAULT + 3D TRACK INSPECTOR!)
	-- =================================================================
	if currentTab == "Plot" then
		local sellMult = sellLv > 0 and GameConfig.PlotSellMults[sellLv] and GameConfig.PlotSellMults[sellLv].Mult or 1.0

		local summaryCard = makeCustomCard(78, Color3.fromRGB(36, 195, 188))
		local sTitle = Instance.new("TextLabel")
		sTitle.Size = UDim2.new(0.64, 0, 0, 22)
		sTitle.Position = UDim2.new(0, 10, 0, 7)
		sTitle.BackgroundTransparency = 1
		sTitle.Text = "🛰️ MISSION CONTROL BAY"
		sTitle.TextColor3 = Color3.fromRGB(125, 255, 195)
		sTitle.Font = Enum.Font.FredokaOne
		sTitle.TextSize = 15
		sTitle.TextXAlignment = Enum.TextXAlignment.Left
		sTitle.Parent = summaryCard

		local sStats = Instance.new("TextLabel")
		sStats.Size = UDim2.new(0.64, 0, 0, 42)
		sStats.Position = UDim2.new(0, 10, 0, 30)
		sStats.BackgroundTransparency = 1
		sStats.Text = string.format(
			"Rate: $%s/s • Sell: %.2fx\nVault Ready: $%s",
			formatNum(plotRate), sellMult, formatNum(vaultCash)
		)
		sStats.TextColor3 = Color3.fromRGB(215, 235, 245)
		sStats.Font = Enum.Font.GothamBold
		sStats.TextSize = 11
		sStats.TextWrapped = true
		sStats.TextXAlignment = Enum.TextXAlignment.Left
		sStats.Parent = summaryCard
		livePlotStatsLbl = sStats

		local collectBtn = Instance.new("TextButton")
		collectBtn.Size = UDim2.new(0, 118, 0, 52)
		collectBtn.Position = UDim2.new(1, -126, 0.5, -26)
		collectBtn.BackgroundColor3 = vaultCash > 0 and Color3.fromRGB(36, 185, 95) or Color3.fromRGB(64, 74, 92)
		collectBtn.Text = vaultCash > 0 and ("COLLECT\n$" .. formatNum(vaultCash)) or "VAULT\nEMPTY"
		collectBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
		collectBtn.Font = Enum.Font.GothamBlack
		collectBtn.TextSize = 12
		collectBtn.TextWrapped = true
		collectBtn.Parent = summaryCard
		corner(collectBtn, 9)
		collectBtn.MouseButton1Click:Connect(function()
			fireAudioCue("UIClick")
			ShopAction:FireServer("CollectPlotVault")
		end)
		livePlotCollectBtn = collectBtn

		local tracks = {
			{ Key = "Dropper", Kind = "Dropper", Title = "Auto-Dropper", curLv = dropLv, cfg = GameConfig.PlotDroppers, action = "BuyPlotDropper", accent = Color3.fromRGB(36, 195, 188), lock = nil },
			{ Key = "Sell",    Kind = "Sell",    Title = "Sell Multiplier", curLv = sellLv, cfg = GameConfig.PlotSellMults, action = "BuyPlotSell", accent = Color3.fromRGB(248, 195, 65), lock = nil },
			{ Key = "Drone",   Kind = "Drone",   Title = "Sputnik Drones", curLv = droneLv, cfg = GameConfig.PlotDrones, action = "BuyPlotDrone", accent = Color3.fromRGB(165, 215, 255), lock = dropLv <= 0 and "NEED DROPPER LV 1 FIRST" or nil },
		}
		local selKey = selectedKeyByTab["Plot"] or "Dropper"
		local selTrack = tracks[1]
		for _, tr in ipairs(tracks) do
			if tr.Key == selKey then selTrack = tr; break end
		end
		selectedKeyByTab["Plot"] = selTrack.Key

		for _, tr in ipairs(tracks) do
			local nextCfg = tr.cfg[tr.curLv + 1]
			local isSel = (tr.Key == selTrack.Key)
			local rowBtn = Instance.new("TextButton")
			rowBtn.Size = UDim2.new(1, -10, 0, 74)
			rowBtn.BackgroundColor3 = isSel and Color3.fromRGB(28, 42, 68) or Color3.fromRGB(20, 28, 45)
			rowBtn.Text = ""
			rowBtn.AutoButtonColor = false
			rowBtn.Parent = listScroll
			corner(rowBtn, 11)
			stroke(rowBtn, isSel and Color3.fromRGB(255, 224, 92) or tr.accent, isSel and 2.5 or 1.4)

			local iconTile = makeBox(rowBtn, UDim2.new(0, 50, 0, 50), UDim2.new(0, 10, 0.5, -25), Color3.fromRGB(12, 20, 34), 9)
			HangarPreviewBuilder.DrawItemIcon(iconTile, "Plot", { TrackKind = tr.Kind, Color = tr.accent })

			local nameLbl = Instance.new("TextLabel")
			nameLbl.Size = UDim2.new(1, -148, 0, 22)
			nameLbl.Position = UDim2.new(0, 68, 0, 12)
			nameLbl.BackgroundTransparency = 1
			nameLbl.Text = tr.Title
			nameLbl.TextColor3 = Color3.fromRGB(255, 255, 255)
			nameLbl.Font = Enum.Font.GothamBlack
			nameLbl.TextSize = 14
			nameLbl.TextXAlignment = Enum.TextXAlignment.Left
			nameLbl.Parent = rowBtn

			local subLbl = Instance.new("TextLabel")
			subLbl.Size = UDim2.new(1, -148, 0, 20)
			subLbl.Position = UDim2.new(0, 68, 0, 36)
			subLbl.BackgroundTransparency = 1
			subLbl.Text = nextCfg and ("Next: " .. nextCfg.Name) or "MAX LEVEL REACHED!"
			subLbl.TextColor3 = Color3.fromRGB(185, 208, 232)
			subLbl.Font = Enum.Font.GothamBold
			subLbl.TextSize = 11
			subLbl.TextTruncate = Enum.TextTruncate.AtEnd
			subLbl.TextXAlignment = Enum.TextXAlignment.Left
			subLbl.Parent = rowBtn

			local pill = Instance.new("TextLabel")
			pill.Size = UDim2.new(0, 74, 0, 26)
			pill.Position = UDim2.new(1, -84, 0.5, -13)
			pill.BackgroundColor3 = tr.accent
			pill.Text = "LV " .. tostring(tr.curLv) .. "/" .. tostring(#tr.cfg)
			pill.TextColor3 = Color3.fromRGB(16, 20, 30)
			pill.Font = Enum.Font.GothamBlack
			pill.TextSize = 12
			pill.Parent = rowBtn
			corner(pill, 7)

			rowBtn.MouseButton1Click:Connect(function()
				fireAudioCue("UIClick")
				selectedKeyByTab["Plot"] = tr.Key
				rebuildShopList(false)
			end)
		end

		-- Populate Right 3D Inspector for Selected Mission Control Bay Track
		local nextCfg = selTrack.cfg[selTrack.curLv + 1]
		inspectorStroke.Color = selTrack.accent
		inspectorTitle.Text = selTrack.Title .. " (LV " .. tostring(selTrack.curLv) .. "/" .. tostring(#selTrack.cfg) .. ")"
		inspectorSub.Text = nextCfg and nextCfg.Desc or "Maxed out! Apollo-Glendale Flight multiplies this further!"
		set3DPreview("Plot_" .. selTrack.Key, "Plot", { TrackKind = selTrack.Kind, Color = selTrack.accent })

		clearChildrenOfClass(chipRow, "GuiObject")
		clearChildrenOfClass(statsHolder, "GuiObject")
		addMilestoneChip("PASSIVE HQ CASH!", Color3.fromRGB(70, 235, 165))
		addMilestoneChip("STACKS WITH FLIGHT!", Color3.fromRGB(248, 195, 65))

		local maxLv = #selTrack.cfg
		addStatBar("Upgrade Level", "LV " .. tostring(selTrack.curLv), nextCfg and ("→ LV " .. tostring(selTrack.curLv + 1)) or "(MAX)", selTrack.curLv / maxLv, math.min(1, (selTrack.curLv + 1) / maxLv), selTrack.accent)
		if selTrack.Key == "Dropper" then
			local curR = selTrack.curLv > 0 and selTrack.cfg[selTrack.curLv].CashPerSec or 0
			local nxtR = nextCfg and nextCfg.CashPerSec or curR
			addStatBar("Base Cash/sec", "$" .. formatNum(curR) .. "/s", nextCfg and ("→ $" .. formatNum(nxtR) .. "/s") or nil, math.sqrt(curR / 11500), math.sqrt(nxtR / 11500), Color3.fromRGB(36, 195, 188))
		elseif selTrack.Key == "Sell" then
			local curM = selTrack.curLv > 0 and selTrack.cfg[selTrack.curLv].Mult or 1.0
			local nxtM = nextCfg and nextCfg.Mult or curM
			addStatBar("Launch Bay Mult", string.format("%.2fx", curM), nextCfg and string.format("→ %.2fx", nxtM) or nil, curM / 4.6, nxtM / 4.6, Color3.fromRGB(248, 195, 65))
		else
			local curM = selTrack.curLv > 0 and selTrack.cfg[selTrack.curLv].DropperBoost or 1.0
			local nxtM = nextCfg and nextCfg.DropperBoost or curM
			addStatBar("Drone Multiplier", string.format("%.2fx", curM), nextCfg and string.format("→ %.2fx", nxtM) or nil, curM / 3.1, nxtM / 3.1, Color3.fromRGB(145, 215, 255))
		end
		addStatBar("Active Bay Rate", "$" .. formatNum(plotRate) .. "/sec", nil, 0, plotRate > 0 and 1 or 0.05, Color3.fromRGB(72, 235, 145))

		currentInspectorAction = nil
		if not nextCfg then
			inspectorActionBtn.Text = "✓ MAX LEVEL!"
			inspectorActionBtn.BackgroundColor3 = Color3.fromRGB(54, 68, 92)
		elseif selTrack.lock then
			inspectorActionBtn.Text = selTrack.lock
			inspectorActionBtn.BackgroundColor3 = Color3.fromRGB(64, 70, 86)
		else
			local canAfford = currentCash >= nextCfg.Cost
			inspectorActionBtn.Text = canAfford and ("UPGRADE  $" .. formatNum(nextCfg.Cost)) or ("NEED $" .. formatNum(nextCfg.Cost - currentCash) .. " MORE")
			inspectorActionBtn.BackgroundColor3 = canAfford and Color3.fromRGB(34, 168, 95) or Color3.fromRGB(68, 76, 96)
			currentInspectorAction = function()
				ShopAction:FireServer(selTrack.action, nextCfg.Id)
			end
		end

		listScroll.CanvasSize = UDim2.new(0, 0, 0, 330)
		if autoScrollToNext then
			listScroll.CanvasPosition = Vector2.zero
		end
		return
	end

	-- =================================================================
	-- SPECIAL TAB 7: APOLLO-GLENDALE FLIGHT DECK (WITH 3D SPINNING ROCKET!)
	-- =================================================================
	if currentTab == "Rebirth" then
		local nextCost = GameConfig.GetRebirthCost(rebirths)
		local curCashM = GameConfig.GetRebirthCashMult(rebirths)
		local nxtCashM = GameConfig.GetRebirthCashMult(rebirths + 1)
		local curPieceM = GameConfig.GetRebirthPieceMult(rebirths)
		local nxtPieceM = GameConfig.GetRebirthPieceMult(rebirths + 1)

		local rankCard = makeCustomCard(96, Color3.fromRGB(248, 195, 65))
		local rTitle = Instance.new("TextLabel")
		rTitle.Size = UDim2.new(1, -20, 0, 26)
		rTitle.Position = UDim2.new(0, 10, 0, 8)
		rTitle.BackgroundTransparency = 1
		rTitle.Text = "🚀 APOLLO-GLENDALE FLIGHT: F" .. tostring(rebirths)
		rTitle.TextColor3 = Color3.fromRGB(255, 225, 95)
		rTitle.Font = Enum.Font.FredokaOne
		rTitle.TextSize = 18
		rTitle.TextXAlignment = Enum.TextXAlignment.Left
		rTitle.Parent = rankCard

		local rStats = Instance.new("TextLabel")
		rStats.Size = UDim2.new(1, -20, 0, 52)
		rStats.Position = UDim2.new(0, 10, 0, 36)
		rStats.BackgroundTransparency = 1
		rStats.Text = string.format(
			"Cash Mult:  %.2fx → %.2fx (+75%% forever!)\nStar-Ore Pieces:  %.2fx → %.2fx (+35%% forever!)",
			curCashM, nxtCashM, curPieceM, nxtPieceM
		)
		rStats.TextColor3 = Color3.fromRGB(230, 242, 255)
		rStats.Font = Enum.Font.GothamBold
		rStats.TextSize = 12
		rStats.TextWrapped = true
		rStats.TextXAlignment = Enum.TextXAlignment.Left
		rStats.Parent = rankCard

		local perksCard = makeCustomCard(112, Color3.fromRGB(36, 195, 188))
		local pTitle = Instance.new("TextLabel")
		pTitle.Size = UDim2.new(1, -20, 0, 22)
		pTitle.Position = UDim2.new(0, 10, 0, 8)
		pTitle.BackgroundTransparency = 1
		pTitle.Text = "🏆 PERMANENT V.S.A. WING PERKS"
		pTitle.TextColor3 = Color3.fromRGB(115, 240, 230)
		pTitle.Font = Enum.Font.GothamBlack
		pTitle.TextSize = 12
		pTitle.TextXAlignment = Enum.TextXAlignment.Left
		pTitle.Parent = perksCard

		local pList = Instance.new("TextLabel")
		pList.Size = UDim2.new(1, -20, 0, 76)
		pList.Position = UDim2.new(0, 10, 0, 30)
		pList.BackgroundTransparency = 1
		pList.Text = string.format(
			"%s F1: +15%% Permanent Walk & Rover Speed!\n%s F2: Keep Upgraded Astro-Pup Leashes!\n%s F3: +25%% Permanent Launch Bay Sell!",
			rebirths >= 1 and "✅" or "🔒",
			rebirths >= 2 and "✅" or "🔒",
			rebirths >= 3 and "✅" or "🔒"
		)
		pList.TextColor3 = Color3.fromRGB(220, 232, 250)
		pList.Font = Enum.Font.GothamBold
		pList.TextSize = 12
		pList.TextWrapped = true
		pList.TextXAlignment = Enum.TextXAlignment.Left
		pList.Parent = perksCard

		local infoCard = makeCustomCard(104, Color3.fromRGB(255, 145, 55))
		local aInfo = Instance.new("TextLabel")
		aInfo.Size = UDim2.new(1, -20, 1, -16)
		aInfo.Position = UDim2.new(0, 10, 0, 8)
		aInfo.BackgroundTransparency = 1
		aInfo.Text = "Blasts off the live Apollo-Glendale Rocket at HQ! Resets Cash, Gear & Bay so Flight #" .. tostring(rebirths + 1) .. " zooms past with permanent multipliers, Boss Trophies & [F" .. tostring(rebirths + 1) .. "] Wings!\nLaunch Cost: $" .. formatNum(nextCost)
		aInfo.TextColor3 = Color3.fromRGB(235, 224, 205)
		aInfo.Font = Enum.Font.GothamBold
		aInfo.TextSize = 11
		aInfo.TextWrapped = true
		aInfo.TextXAlignment = Enum.TextXAlignment.Left
		aInfo.Parent = infoCard

		-- Populate Right 3D Inspector with Spinning Apollo-Glendale Rocket!
		inspectorStroke.Color = Color3.fromRGB(248, 195, 65)
		inspectorTitle.Text = "Apollo-Glendale Flight #" .. tostring(rebirths + 1)
		inspectorSub.Text = "Live Brand Blvd HQ Rocket Blast-Off + Permanent Wings!"
		set3DPreview("Rebirth_Rocket", "Rebirth", nil)

		clearChildrenOfClass(chipRow, "GuiObject")
		clearChildrenOfClass(statsHolder, "GuiObject")
		addMilestoneChip("PERMANENT WINGS!", Color3.fromRGB(255, 220, 82))
		addMilestoneChip("+75% CASH FOREVER!", Color3.fromRGB(72, 240, 165))

		addStatBar("Cash Multiplier", string.format("%.2fx", curCashM), string.format("→ %.2fx", nxtCashM), math.min(1, curCashM / 6), math.min(1, nxtCashM / 6), Color3.fromRGB(248, 195, 65))
		addStatBar("Star-Ore Yield", string.format("%.2fx", curPieceM), string.format("→ %.2fx", nxtPieceM), math.min(1, curPieceM / 4), math.min(1, nxtPieceM / 4), Color3.fromRGB(36, 195, 188))
		local launchProg = math.clamp(currentCash / math.max(1, nextCost), 0, 1)
		addStatBar("Launch Fuel ($)", string.format("%d%% Ready", math.floor(launchProg * 100)), nil, 0, launchProg, launchProg >= 1 and Color3.fromRGB(72, 245, 145) or Color3.fromRGB(95, 185, 255))

		local canRebirth = currentCash >= nextCost
		local confirming = os.clock() < rebirthConfirmUntil
		if not canRebirth then
			inspectorActionBtn.Text = "NEED $" .. formatNum(nextCost - currentCash) .. " MORE"
			inspectorActionBtn.BackgroundColor3 = Color3.fromRGB(68, 74, 92)
		elseif confirming then
			inspectorActionBtn.Text = "🔥 TAP AGAIN TO LAUNCH APOLLO!"
			inspectorActionBtn.BackgroundColor3 = Color3.fromRGB(235, 85, 45)
		else
			inspectorActionBtn.Text = "🚀 LAUNCH F" .. tostring(rebirths + 1) .. "  ($" .. formatNum(nextCost) .. ")"
			inspectorActionBtn.BackgroundColor3 = Color3.fromRGB(36, 180, 95)
		end

		currentInspectorAction = function()
			if currentCash < nextCost then
				showToast("Need $" .. formatNum(nextCost - currentCash) .. " more Cash to launch Apollo-Glendale!")
				return
			end
			if os.clock() < rebirthConfirmUntil then
				rebirthConfirmUntil = 0
				shopModal.Visible = false
				isDraggingPreview = false
				ShopAction:FireServer("PerformRebirth")
			else
				rebirthConfirmUntil = os.clock() + 5.0
				rebuildShopList(false)
				task.delay(5.1, function()
					if shopModal.Visible and currentTab == "Rebirth" and os.clock() >= rebirthConfirmUntil then
						rebuildShopList(false)
					end
				end)
			end
		end

		listScroll.CanvasSize = UDim2.new(0, 0, 0, 336)
		if autoScrollToNext then
			listScroll.CanvasPosition = Vector2.zero
		end
		return
	end

	-- =================================================================
	-- STANDARD ITEM TABS: Vehicles | Backpacks | Drills | Blasters | Leashes
	-- =================================================================
	local items = GameConfig[currentTab]
	if not items then return end

	local function isItemOwned(item)
		if currentTab == "Vehicles" then return hasOwnedVehicle(item.Id)
		elseif currentTab == "Backpacks" then return bpLv >= item.Id
		elseif currentTab == "Drills" then return drillLv >= item.Id
		elseif currentTab == "Blasters" then return blasterLv >= item.Id
		elseif currentTab == "Leashes" then return leashLv >= item.Id
		end
		return false
	end

	local function isItemEquipped(item)
		if currentTab == "Vehicles" then return eqVeh == item.Id
		elseif currentTab == "Backpacks" then return bpLv == item.Id
		elseif currentTab == "Drills" then return drillLv == item.Id
		elseif currentTab == "Blasters" then return blasterLv == item.Id
		elseif currentTab == "Leashes" then return leashLv == item.Id
		end
		return false
	end

	local firstUnownedIdx = nil
	for idx, item in ipairs(items) do
		if not isItemOwned(item) then
			firstUnownedIdx = idx
			break
		end
	end

	local defaultIdx = firstUnownedIdx or #items
	if autoScrollToNext or not selectedKeyByTab[currentTab] then
		selectedKeyByTab[currentTab] = items[defaultIdx].Id
	end
	local selectedId = selectedKeyByTab[currentTab]
	local selectedItem = items[defaultIdx]
	for _, it in ipairs(items) do
		if it.Id == selectedId then selectedItem = it; break end
	end

	for idx, item in ipairs(items) do
		local owned = isItemOwned(item)
		local equipped = isItemEquipped(item)
		local isNextUp = (idx == firstUnownedIdx)
		local isSelected = (item.Id == selectedItem.Id)
		local canAfford = currentCash >= (item.Cost or 0)
		local accent = item.Color or item.BodyColor or Color3.fromRGB(80, 185, 255)

		local rowBtn = Instance.new("TextButton")
		rowBtn.Size = UDim2.new(1, -10, 0, 64)
		rowBtn.BackgroundColor3 = isSelected and Color3.fromRGB(28, 42, 68) or Color3.fromRGB(20, 28, 45)
		rowBtn.Text = ""
		rowBtn.AutoButtonColor = false
		rowBtn.Parent = listScroll
		corner(rowBtn, 11)
		stroke(rowBtn, isSelected and Color3.fromRGB(255, 224, 92) or (isNextUp and Color3.fromRGB(72, 235, 165) or Color3.fromRGB(44, 62, 92)), isSelected and 2.5 or 1.4)

		-- Procedural Vector Art Tile (GMM-20: crisp vector icon for every item!)
		local iconTile = makeBox(rowBtn, UDim2.new(0, 48, 0, 48), UDim2.new(0, 8, 0.5, -24), Color3.fromRGB(12, 20, 34), 9)
		stroke(iconTile, accent, 1.4)
		HangarPreviewBuilder.DrawItemIcon(iconTile, currentTab, item)

		local nameLbl = Instance.new("TextLabel")
		nameLbl.Size = UDim2.new(1, -158, 0, 22)
		nameLbl.Position = UDim2.new(0, 64, 0, 9)
		nameLbl.BackgroundTransparency = 1
		nameLbl.Text = "#" .. tostring(item.Id) .. " " .. item.Name
		nameLbl.TextColor3 = Color3.fromRGB(255, 255, 255)
		nameLbl.Font = Enum.Font.GothamBlack
		nameLbl.TextSize = 13
		nameLbl.TextTruncate = Enum.TextTruncate.AtEnd
		nameLbl.TextXAlignment = Enum.TextXAlignment.Left
		nameLbl.Parent = rowBtn

		local subLbl = Instance.new("TextLabel")
		subLbl.Size = UDim2.new(1, -158, 0, 18)
		subLbl.Position = UDim2.new(0, 64, 0, 34)
		subLbl.BackgroundTransparency = 1
		if equipped then
			subLbl.Text = "Equipped & Active"
			subLbl.TextColor3 = Color3.fromRGB(95, 240, 225)
		elseif owned then
			subLbl.Text = currentTab == "Vehicles" and "Owned — Select to Spawn" or "Owned"
			subLbl.TextColor3 = Color3.fromRGB(155, 182, 212)
		else
			subLbl.Text = "$" .. formatNum(item.Cost) .. (canAfford and "  •  Ready!" or "")
			subLbl.TextColor3 = canAfford and Color3.fromRGB(110, 252, 150) or Color3.fromRGB(178, 195, 218)
		end
		subLbl.Font = Enum.Font.GothamBold
		subLbl.TextSize = 11
		subLbl.TextTruncate = Enum.TextTruncate.AtEnd
		subLbl.TextXAlignment = Enum.TextXAlignment.Left
		subLbl.Parent = rowBtn

		-- Right Status / Milestone Pill
		local pill = Instance.new("TextLabel")
		pill.Size = UDim2.new(0, 82, 0, 24)
		pill.Position = UDim2.new(1, -90, 0.5, -12)
		pill.Font = Enum.Font.GothamBlack
		pill.TextSize = 10
		pill.Parent = rowBtn
		corner(pill, 7)

		if isNextUp then
			pill.Text = canAfford and "✨ BUY NOW" or "NEXT UP"
			pill.BackgroundColor3 = canAfford and Color3.fromRGB(72, 235, 135) or Color3.fromRGB(248, 198, 68)
			pill.TextColor3 = Color3.fromRGB(16, 20, 30)
		elseif equipped then
			pill.Text = "ACTIVE"
			pill.BackgroundColor3 = Color3.fromRGB(36, 195, 188)
			pill.TextColor3 = Color3.fromRGB(14, 22, 32)
		elseif owned then
			pill.Text = "✓ OWNED"
			pill.BackgroundColor3 = Color3.fromRGB(48, 60, 82)
			pill.TextColor3 = Color3.fromRGB(205, 220, 240)
		else
			pill.Text = "$" .. formatNum(item.Cost)
			pill.BackgroundColor3 = canAfford and Color3.fromRGB(34, 155, 88) or Color3.fromRGB(36, 44, 64)
			pill.TextColor3 = canAfford and Color3.fromRGB(255, 255, 255) or Color3.fromRGB(165, 182, 205)
		end

		rowBtn.MouseButton1Click:Connect(function()
			fireAudioCue("UIClick")
			selectedKeyByTab[currentTab] = item.Id
			rebuildShopList(false)
		end)
	end

	listScroll.CanvasSize = UDim2.new(0, 0, 0, #items * 70 + 10)
	if autoScrollToNext then
		listScroll.CanvasPosition = Vector2.new(0, math.max(0, (defaultIdx - 2) * 70))
	end

	populateStandardInspector(currentTab, selectedItem, eqVeh, bpLv, drillLv, blasterLv, leashLv)
end

for _, tabInfo in ipairs({
	{ Key = "Vehicles",  Label = "🚗 Rovers" },
	{ Key = "Backpacks", Label = "🎒 Packs" },
	{ Key = "Drills",    Label = "⛏ Drills" },
	{ Key = "Blasters",  Label = "🫧 Blasters" },
	{ Key = "Leashes",   Label = "🐕 Leashes" },
	{ Key = "Plot",      Label = "🛰️ Bay" },
	{ Key = "Rebirth",   Label = "🚀 Flight" },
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
	local tbPad = Instance.new("UIPadding")
	tbPad.PaddingLeft = UDim.new(0, 4)
	tbPad.PaddingRight = UDim.new(0, 4)
	tbPad.Parent = tb
	local tbCap = Instance.new("UITextSizeConstraint")
	tbCap.MaxTextSize = 13
	tbCap.Parent = tb
	tabButtons[tabInfo.Key] = tb
	tb.MouseButton1Click:Connect(function()
		fireAudioCue("UIClick")
		currentTab = tabInfo.Key
		rebirthConfirmUntil = 0
		rebuildShopList(true)
	end)
end

-- Left Dock Visual Icon Buttons + BP-01 3px Goal-Gradient Progress Strip inside V.S.A. HANGAR!
local readyGoalTab = nil
local shopDockBtn, shopSubLbl, shopBtnStroke = makeVisualButton("shop", "V.S.A. HANGAR", "Rovers • Bay • Flight", Color3.fromRGB(36, 195, 188), function()
	shopModal.Visible = not shopModal.Visible
	isDraggingPreview = false
	rebirthConfirmUntil = 0
	if shopModal.Visible then
		if readyGoalTab then
			currentTab = readyGoalTab
		end
		rebuildShopList(true)
	end
end)

local shopGoalTrack = Instance.new("Frame")
shopGoalTrack.Name = "GoalGradientTrack"
shopGoalTrack.Size = UDim2.new(1, -16, 0, 4)
shopGoalTrack.Position = UDim2.new(0, 8, 1, -6)
shopGoalTrack.BackgroundColor3 = Color3.fromRGB(26, 38, 58)
shopGoalTrack.BorderSizePixel = 0
shopGoalTrack.Parent = shopDockBtn
corner(shopGoalTrack, 2)

local shopGoalFill = Instance.new("Frame")
shopGoalFill.Name = "GoalGradientFill"
shopGoalFill.Size = UDim2.new(0, 0, 1, 0)
shopGoalFill.BackgroundColor3 = Color3.fromRGB(36, 195, 188)
shopGoalFill.BorderSizePixel = 0
shopGoalFill.Parent = shopGoalTrack
corner(shopGoalFill, 2)

local function updateHangarGoalStrip()
	local best = nil
	local function consider(tabKey, name, cost)
		if cost and cost > 0 then
			if not best or cost < best.Cost then
				best = { Tab = tabKey, Name = name, Cost = cost }
			end
		end
	end

	local bpLv = player:GetAttribute("BackpackLevel") or 1
	local drillLv = player:GetAttribute("DrillLevel") or 1
	local blasterLv = player:GetAttribute("BlasterLevel") or 1
	local rebirths = player:GetAttribute("Rebirths") or 0

	for _, v in ipairs(GameConfig.Vehicles) do
		if not hasOwnedVehicle(v.Id) then consider("Vehicles", v.Name, v.Cost); break end
	end
	if GameConfig.Drills[drillLv + 1] then
		consider("Drills", GameConfig.Drills[drillLv + 1].Name, GameConfig.Drills[drillLv + 1].Cost)
	end
	if GameConfig.Backpacks[bpLv + 1] then
		consider("Backpacks", GameConfig.Backpacks[bpLv + 1].Name, GameConfig.Backpacks[bpLv + 1].Cost)
	end
	if GameConfig.Blasters[blasterLv + 1] then
		consider("Blasters", GameConfig.Blasters[blasterLv + 1].Name, GameConfig.Blasters[blasterLv + 1].Cost)
	end
	local rbCost = GameConfig.GetRebirthCost(rebirths)
	consider("Rebirth", "Flight #" .. tostring(rebirths + 1), rbCost)

	if not best then
		readyGoalTab = nil
		shopGoalFill.Size = UDim2.new(1, 0, 1, 0)
		shopGoalFill.BackgroundColor3 = Color3.fromRGB(248, 198, 68)
		shopSubLbl.Text = "Rovers • Bay • Flight"
		shopSubLbl.TextColor3 = Color3.fromRGB(36, 195, 188)
		shopBtnStroke.Color = Color3.fromRGB(36, 195, 188)
		return
	end

	local ratio = math.clamp(currentCash / math.max(1, best.Cost), 0, 1)
	shopGoalFill.Size = UDim2.new(ratio, 0, 1, 0)
	if ratio >= 1 then
		readyGoalTab = best.Tab
		shopGoalFill.BackgroundColor3 = Color3.fromRGB(255, 212, 72)
		shopBtnStroke.Color = Color3.fromRGB(255, 212, 72)
		shopSubLbl.TextColor3 = Color3.fromRGB(255, 224, 92)
		shopSubLbl.Text = "✨ READY: " .. best.Name .. "!"
	else
		readyGoalTab = nil
		shopGoalFill.BackgroundColor3 = Color3.fromRGB(36, 195, 188)
		shopBtnStroke.Color = Color3.fromRGB(36, 195, 188)
		shopSubLbl.TextColor3 = Color3.fromRGB(115, 228, 224)
		shopSubLbl.Text = string.format("%d%% → %s", math.floor(ratio * 100), best.Name)
	end
end

makeVisualButton("vehicle", "SPAWN ROVER", "+25% Launch Bay Sell!", Color3.fromRGB(70, 235, 145), function()
	SpawnVehicle:FireServer()
end)

makeVisualButton("hq", "GO TO V.S.A. HQ", "Launch Bay & Spire", Color3.fromRGB(248, 195, 65), function()
	ShopAction:FireServer("TeleportHQ")
end)

local returnDogsBtn = makeVisualButton("dogs", "RETURN PUPS", "Send Pack Back Home", Color3.fromRGB(255, 165, 75), function()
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
		cargoText.Text = "🚚 " .. formatNum(pieces) .. " Pieces (In Rover!)"
	else
		cargoText.Text = (inVeh and "🚚 " or "🎒 ") .. formatNum(pieces) .. " / " .. formatNum(maxCap) .. " Pieces"
	end
	cargoValText.Text = "Base $" .. formatNum(val)

	if pieces >= maxCap then
		cargoBarFill.BackgroundColor3 = Color3.fromRGB(255, 85, 65)
		cargoStroke.Color = Color3.fromRGB(255, 95, 65)
		if pieces > maxCap and not inVeh then
			cargoHint.Text = "Drive rover onto Launch Bay (+25%!)"
		else
			cargoHint.Text = inVeh and "FULL! DRIVE TO LAUNCH BAY (+25%!)" or "FULL! RETURN TO LAUNCH BAY!"
		end
	elseif pieces > 0 then
		cargoBarFill.BackgroundColor3 = Color3.fromRGB(36, 195, 188)
		cargoStroke.Color = Color3.fromRGB(36, 195, 188)
		cargoHint.Text = inVeh and "Drive onto Launch Bay (+25% bonus!)" or "Return to V.S.A. Launch Bay to sell!"
	else
		cargoBarFill.BackgroundColor3 = Color3.fromRGB(36, 195, 188)
		cargoStroke.Color = Color3.fromRGB(36, 195, 188)
		cargoHint.Text = "Drill or plow Star-Ore to fill!"
	end
end

for _, attr in ipairs({ "MeteorPieces", "MaxStorage", "CargoValue", "InVehicleId" }) do
	player:GetAttributeChangedSignal(attr):Connect(updateCargoHUD)
end
updateCargoHUD()

-- Sync V.S.A. Astro-Pups Badge, Sponsorship Buff & Return Button
local function updateDogHUD()
	local walking = player:GetAttribute("WalkingDogs") or 0
	local leashLv = player:GetAttribute("LeashLevel") or 1
	local pupBuff = player:GetAttribute("HappyPupActive") == true
	local lCfg = GameConfig.Leashes[leashLv] or GameConfig.Leashes[1]
	if pupBuff then
		dogBadge.Text = "🐕 " .. tostring(walking) .. "/" .. tostring(lCfg.MaxDogs) .. "  •  +20% V.S.A. SELL!"
		dogBadge.TextColor3 = Color3.fromRGB(130, 255, 165)
		dogStroke.Color = Color3.fromRGB(85, 240, 130)
	else
		dogBadge.Text = "🐕 " .. tostring(walking) .. "/" .. tostring(lCfg.MaxDogs) .. " Astro-Pups"
		dogBadge.TextColor3 = Color3.fromRGB(255, 232, 145)
		dogStroke.Color = Color3.fromRGB(248, 195, 65)
	end
	returnDogsBtn.Visible = walking > 0
end

player:GetAttributeChangedSignal("WalkingDogs"):Connect(updateDogHUD)
player:GetAttributeChangedSignal("LeashLevel"):Connect(updateDogHUD)
player:GetAttributeChangedSignal("HappyPupActive"):Connect(updateDogHUD)
updateDogHUD()

-- Sync V.S.A. Mission Control Vault & Apollo-Glendale Flight Rank Pill!
local function updateVaultAndRebirthHUD()
	local rebirths = player:GetAttribute("Rebirths") or 0
	if rebirths > 0 then
		rebirthPill.Visible = true
		rebirthPill.Text = "F" .. tostring(rebirths)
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
		vaultBadge.Text = "🛰️ Bay: $" .. formatNum(vaultCash) .. " ($" .. formatNum(rate) .. "/s)"
	else
		vaultCard.Visible = false
	end
end

for _, attr in ipairs({ "Rebirths", "PlotDropperLevel", "PlotVaultCash", "PlotCashPerSec" }) do
	player:GetAttributeChangedSignal(attr):Connect(updateVaultAndRebirthHUD)
end
updateVaultAndRebirthHUD()

-- Sync V.S.A. Live Town-Wide Buff / Alert Pill (combines ALL simultaneous active buffs!)
local function updateVSABuffsHUD()
	local zeroG = workspace:GetAttribute("ZeroGQuakeActive") == true
	local jammed = workspace:GetAttribute("AlienJammerActive") == true
	local orbital = workspace:GetAttribute("OrbitalBeaconActive") == true
	local telemetry = workspace:GetAttribute("ClearSkyTelemetryActive") == true

	local tags = {}
	if zeroG then table.insert(tags, "🌍 ZERO-G") end
	if jammed then table.insert(tags, "🛸 JAMMED") end
	if orbital then table.insert(tags, "🛰️ BEACON (+30%/1.5x)") end
	if telemetry then table.insert(tags, "📡 2x TELEMETRY") end

	if #tags == 0 then
		buffCard.Visible = false
		return
	end

	buffCard.Visible = true
	if #tags == 1 then
		if zeroG then
			buffBadge.Text = "🌍 ZERO-G MOON-JUMPS ACTIVE!"
			buffBadge.TextColor3 = Color3.fromRGB(130, 245, 255)
			buffStroke.Color = Color3.fromRGB(90, 230, 255)
		elseif jammed then
			buffBadge.Text = "🛸 DRONES JAMMED — POP PROBES!"
			buffBadge.TextColor3 = Color3.fromRGB(255, 190, 85)
			buffStroke.Color = Color3.fromRGB(255, 145, 55)
		elseif orbital then
			buffBadge.Text = "🛰️ ORBITAL BEACON (+30% SPD • 1.5x)"
			buffBadge.TextColor3 = Color3.fromRGB(255, 228, 105)
			buffStroke.Color = Color3.fromRGB(248, 195, 65)
		else
			buffBadge.Text = "📡 2x CLEAR-SKY TELEMETRY!"
			buffBadge.TextColor3 = Color3.fromRGB(125, 255, 175)
			buffStroke.Color = Color3.fromRGB(65, 235, 145)
		end
	else
		buffBadge.Text = table.concat(tags, " • ")
		buffBadge.TextColor3 = Color3.fromRGB(255, 235, 130)
		buffStroke.Color = Color3.fromRGB(248, 195, 65)
	end
end

for _, wAttr in ipairs({ "ZeroGQuakeActive", "AlienJammerActive", "OrbitalBeaconActive", "ClearSkyTelemetryActive" }) do
	workspace:GetAttributeChangedSignal(wAttr):Connect(updateVSABuffsHUD)
end
updateVSABuffsHUD()

-- V.S.A. NPC Comms Dialogue Handler!
NPCDialogue.OnClientEvent:Connect(function(data)
	if type(data) ~= "table" then return end
	commsToken += 1
	local myToken = commsToken
	local accent = data.Accent or Color3.fromRGB(36, 195, 188)

	commsBadge.Text = data.Badge or "🛰️"
	commsName.Text = data.Name or "V.S.A. Crew"
	commsRole.Text = (data.Role or "Verdugo Space Agency") .. "  •  V.S.A. COMMS"
	commsRole.TextColor3 = accent
	commsBody.Text = data.Message or ""
	commsStroke.Color = accent
	commsBadgeStroke.Color = accent
	commsCloseBtn.BackgroundColor3 = accent
	commsCard.Visible = true

	task.delay(7.5, function()
		if commsToken == myToken then
			commsCard.Visible = false
		end
	end)
end)

-- Live Cash ($) & Shop Sync (never destroys buttons mid-Flight confirmation!)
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
		updateHangarGoalStrip()
		if shopModal.Visible then
			if currentTab == "Rebirth" and os.clock() < rebirthConfirmUntil then
				return
			end
			rebuildShopList(false)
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
		updateHangarGoalStrip()
		if shopModal.Visible then
			rebuildShopList(false)
		end
	end)
end
updateHangarGoalStrip()

-- Update Plot Vault & Rate text IN PLACE so we NEVER destroy buttons mid-click!
for _, pAttr in ipairs({ "PlotVaultCash", "PlotCashPerSec" }) do
	player:GetAttributeChangedSignal(pAttr):Connect(function()
		if shopModal.Visible and currentTab == "Plot" then
			refreshPlotVaultInPlace()
		end
	end)
end

ShopAction.OnClientEvent:Connect(function(kind, msg)
	if kind == "Toast" and type(msg) == "string" then
		showToast(msg)
		local lower = string.lower(msg)
		if string.find(lower, "need ") or string.find(lower, "too tough") or string.find(lower, "full") or string.find(lower, "cannot") or string.find(lower, "already max") then
			fireAudioCue("WarnBop")
		elseif string.find(lower, "bought") or string.find(lower, "unlocked") or string.find(lower, "upgraded") or string.find(lower, "equipped") or string.find(lower, "launched") then
			fireAudioCue("BuySuccess")
		end
	end
end)

-- BOSS ALERT HANDLER (Top-Center with Zero-G Quake Countdown!)
local activeBossName = "SEISMIC CORE-GOLEM"
local function formatTimer(sec)
	sec = math.max(0, math.floor(sec or 0))
	local m = math.floor(sec / 60)
	local s = sec % 60
	return string.format("%d:%02d", m, s)
end

BossAlert.OnClientEvent:Connect(function(kind, data)
	if kind == "Spawned" and type(data) == "table" then
		activeBossName = data.Name or "SEISMIC CORE-GOLEM"
		bossFrame.Visible = true
		bossTitle.Text = "💀 " .. activeBossName .. " AT NIBLEY PARK! (" .. formatTimer(data.Remaining or 180) .. ")"
		local ratio = math.clamp((data.HP or 1) / math.max(1, data.MaxHP or 1), 0, 1)
		bossBarFill.Size = UDim2.new(ratio, 0, 1, 0)
		bossHpText.Text = formatNum(data.HP) .. " / " .. formatNum(data.MaxHP) .. " HP"
		showToast("💀 SEISMIC ALERT! Blast the Core-Golem at Nibley Park (East) for the Orbital Beacon & Trophy!")
	elseif kind == "Update" and type(data) == "table" then
		bossFrame.Visible = true
		local ratio = math.clamp((data.HP or 0) / math.max(1, data.MaxHP or 1), 0, 1)
		bossBarFill.Size = UDim2.new(ratio, 0, 1, 0)
		bossHpText.Text = formatNum(data.HP) .. " / " .. formatNum(data.MaxHP) .. " HP"
	elseif kind == "Timer" and type(data) == "table" then
		if bossFrame.Visible then
			bossTitle.Text = "💀 " .. activeBossName .. " AT NIBLEY PARK! (" .. formatTimer(data.Remaining) .. ")"
		end
	elseif kind == "Defeated" then
		bossFrame.Visible = false
		if type(data) == "table" and data.Contributed == false then
			showToast("🏆 V.S.A. Crew stabilized the Core-Golem! 3-min Orbital Beacon (+30% Spd, 1.5x Ore) active!")
		else
			showToast("🏆 Core-Golem Stabilized! Huge Cash ($), Nibley Trophy & 3-min Orbital Beacon unlocked!")
		end
	elseif kind == "Retreated" then
		bossFrame.Visible = false
		showToast("🌍 The Core-Golem released a playful Zero-G Gravity Pulse before retreating!")
	end
end)

-- WORLD EVENT HANDLER: Verdugo Star-Ore Shower & Alien Signal Jammer Intercept (JPL Golden-Hour Base!)
local GOLDEN_HOUR_AMBIENT = Color3.fromRGB(158, 143, 138)
local GOLDEN_ATMO_COLOR = Color3.fromRGB(245, 209, 173)
local GOLDEN_ATMO_DECAY = Color3.fromRGB(163, 138, 179)

local function setEventSky(eventType)
	local ti = TweenInfo.new(2.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	local atmo = Lighting:FindFirstChild("GoldenHourAtmosphere")
	local rays = Lighting:FindFirstChild("VerdugoSunRays")

	if eventType == "MeteorShower" then
		TweenService:Create(Lighting, ti, {
			ClockTime = 19.2,
			OutdoorAmbient = Color3.fromRGB(92, 92, 148),
			Brightness = 2.0,
		}):Play()
		if atmo and atmo:IsA("Atmosphere") then
			TweenService:Create(atmo, ti, { Color = Color3.fromRGB(120, 130, 195), Decay = Color3.fromRGB(70, 75, 130), Glare = 0.12 }):Play()
		end
		if rays and rays:IsA("SunRaysEffect") then
			TweenService:Create(rays, ti, { Intensity = 0.04 }):Play()
		end
	elseif eventType == "AlienInvasion" then
		TweenService:Create(Lighting, ti, {
			ClockTime = 18.4,
			OutdoorAmbient = Color3.fromRGB(80, 148, 128),
			Brightness = 2.1,
		}):Play()
		if atmo and atmo:IsA("Atmosphere") then
			TweenService:Create(atmo, ti, { Color = Color3.fromRGB(115, 205, 190), Decay = Color3.fromRGB(58, 118, 112), Glare = 0.15 }):Play()
		end
		if rays and rays:IsA("SunRaysEffect") then
			TweenService:Create(rays, ti, { Intensity = 0.05 }):Play()
		end
	else
		TweenService:Create(Lighting, ti, {
			ClockTime = 16.75,
			OutdoorAmbient = GOLDEN_HOUR_AMBIENT,
			Brightness = 2.6,
		}):Play()
		if atmo and atmo:IsA("Atmosphere") then
			TweenService:Create(atmo, ti, { Color = GOLDEN_ATMO_COLOR, Decay = GOLDEN_ATMO_DECAY, Glare = 0.45 }):Play()
		end
		if rays and rays:IsA("SunRaysEffect") then
			TweenService:Create(rays, ti, { Intensity = 0.14 }):Play()
		end
	end
end

local function styleEventBanner(eventType)
	if eventType == "AlienInvasion" then
		eventFrame.BackgroundColor3 = Color3.fromRGB(14, 34, 32)
		eventStroke.Color = Color3.fromRGB(65, 235, 215)
		eventTitle.TextColor3 = Color3.fromRGB(115, 255, 230)
		eventBarFill.BackgroundColor3 = Color3.fromRGB(65, 235, 215)
	else
		eventFrame.BackgroundColor3 = Color3.fromRGB(22, 24, 52)
		eventStroke.Color = Color3.fromRGB(248, 195, 65)
		eventTitle.TextColor3 = Color3.fromRGB(255, 228, 95)
		eventBarFill.BackgroundColor3 = Color3.fromRGB(36, 195, 188)
	end
end

WorldEvent.OnClientEvent:Connect(function(kind, data)
	if kind == "Start" and type(data) == "table" then
		eventFrame.Visible = true
		eventTitle.Text = data.Title or "V.S.A. WORLD EVENT!"
		eventSub.Text = data.Subtitle or ""
		local ratio = math.clamp((data.Remaining or 1) / math.max(1, data.Duration or 1), 0, 1)
		eventBarFill.Size = UDim2.new(ratio, 0, 1, 0)
		styleEventBanner(data.Type)
		if data.Type == "AlienInvasion" then
			showToast("🛸 SIGNAL JAMMER! Pop 6 hovering Alien Probe-Bots under the UFO for $350 + 2x Telemetry!")
		else
			showToast("☄ Verdugo Star-Ore Shower! Fresh meteors + 2x Star-Ore Value ($)")
		end
		setEventSky(data.Type)

	elseif kind == "Tick" and type(data) == "table" then
		if not eventFrame.Visible and data.Type then
			-- Late-join recovery if client missed Start while loading!
			eventFrame.Visible = true
			eventTitle.Text = data.Title or "V.S.A. WORLD EVENT!"
			styleEventBanner(data.Type)
			setEventSky(data.Type)
		end
		local ratio = math.clamp((data.Remaining or 0) / math.max(1, data.Duration or 1), 0, 1)
		eventBarFill.Size = UDim2.new(ratio, 0, 1, 0)
		if data.Subtitle then
			eventSub.Text = data.Subtitle
		end

	elseif kind == "BuffAlert" and type(data) == "table" then
		if data.Message then
			showToast(data.Message)
		end

	elseif kind == "End" then
		eventFrame.Visible = false
		setEventSky(nil)
		if data and data.Type == "AlienInvasion" then
			if data.Cleared then
				showToast("📡 Signal Jammer shattered! Sputnik Drones boosted to 2x Clear-Sky Telemetry!")
			else
				showToast("🛸 The Survey Saucer warped away — Sputnik Drones are back online!")
			end
		else
			showToast("☄ The Star-Ore Shower ended — haul your pieces to the V.S.A. Launch Bay!")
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
				isDraggingPreview = false
				rebirthConfirmUntil = 0
				rebuildShopList(true)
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
				isDraggingPreview = false
				rebirthConfirmUntil = 0
				rebuildShopList(true)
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

local activeFxCount = 0
local lastSparkTime = 0

local function spawnBubbleOrb(data)
	if activeFxCount >= 28 then return end
	activeFxCount += 1
	local orb = Instance.new("Part")
	orb.Shape = Enum.PartType.Ball
	orb.Size = Vector3.new(data.Radius * 2, data.Radius * 2, data.Radius * 2)
	orb.Color = data.Color
	orb.Material = Enum.Material.Neon
	orb.Transparency = 0.1
	orb.Anchored = true
	orb.CanCollide = false
	orb.CastShadow = false
	orb.CFrame = CFrame.new(data.From)
	orb.Parent = workspace

	orb.Destroying:Connect(function()
		activeFxCount = math.max(0, activeFxCount - 1)
	end)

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

-- SNAPPY 60FPS CLIENT VISUAL EFFECTS (with batched BubbleVolley & tablet FX budget cap!)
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
		beam.CastShadow = false
		beam.CFrame = CFrame.lookAt(data.From, data.To) * CFrame.new(0, 0, -dist / 2)
		beam.Parent = workspace
		TweenService:Create(beam, TweenInfo.new(0.24), { Transparency = 1 }):Play()
		Debris:AddItem(beam, 0.26)

	elseif kind == "MineSparks" then
		local now = os.clock()
		if (now - lastSparkTime) < 0.05 then return end
		lastSparkTime = now
		local p = Instance.new("Part")
		p.Size = Vector3.new(0.5, 0.5, 0.5)
		p.Transparency = 1
		p.Anchored = true
		p.CanCollide = false
		p.CastShadow = false
		p.Position = data.Position
		p.Parent = workspace

		local em = Instance.new("ParticleEmitter")
		em.Color = ColorSequence.new(data.Color, Color3.fromRGB(255, 255, 255))
		em.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.9), NumberSequenceKeypoint.new(1, 0) })
		em.Speed = NumberRange.new(12, 24)
		em.Lifetime = NumberRange.new(0.25, 0.5)
		em.SpreadAngle = Vector2.new(180, 180)
		em.Parent = p
		em:Emit(12)
		Debris:AddItem(p, 0.7)

	elseif kind == "MeteorBurst" then
		local p = Instance.new("Part")
		p.Size = Vector3.new(1, 1, 1)
		p.Transparency = 1
		p.Anchored = true
		p.CanCollide = false
		p.CastShadow = false
		p.Position = data.Position
		p.Parent = workspace

		local em = Instance.new("ParticleEmitter")
		em.Color = ColorSequence.new(data.Color, Color3.fromRGB(255, 240, 120))
		em.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1.8), NumberSequenceKeypoint.new(1, 0) })
		em.Speed = NumberRange.new(20, 46)
		em.Lifetime = NumberRange.new(0.45, 0.9)
		em.SpreadAngle = Vector2.new(180, 180)
		em.Parent = p
		em:Emit(32)
		Debris:AddItem(p, 1.1)

	elseif kind == "ImpactRing" then
		if activeFxCount >= 28 then return end
		activeFxCount += 1
		local ring = Instance.new("Part")
		ring.Shape = Enum.PartType.Cylinder
		ring.Size = Vector3.new(0.4, 2, 2)
		ring.Color = data.Color
		ring.Material = Enum.Material.Neon
		ring.Transparency = 0.25
		ring.Anchored = true
		ring.CanCollide = false
		ring.CastShadow = false
		ring.CFrame = CFrame.new(data.Position) * CFrame.Angles(0, 0, math.rad(90))
		ring.Parent = workspace
		ring.Destroying:Connect(function()
			activeFxCount = math.max(0, activeFxCount - 1)
		end)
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

	elseif kind == "RocketLaunch" and type(data) == "table" then
		-- GMM-03: Live Apollo-Glendale Rocket Blast-Off Spectacle (all players watch from Brand Blvd HQ!)
		local padPos = typeof(data.Position) == "Vector3" and data.Position or Vector3.new(0, 0.5, 40)
		local launcher = tostring(data.LauncherName or "V.S.A. Crew")
		local rank = tonumber(data.FlightRank) or 1
		showToast("🚀 3... 2... 1... " .. launcher .. " LAUNCHED APOLLO-GLENDALE FLIGHT #" .. tostring(rank) .. "!")
		if launcher == player.Name then
			task.delay(4.6, function()
				showFlightDebrief(rank)
			end)
		end

		-- Cap simultaneous client rockets cleanly (offset slightly if 2 players launch at the exact same second!)
		local existingRockets = 0
		for _, ch in ipairs(workspace:GetChildren()) do
			if ch.Name == "ApolloGlendaleRocketFX" then
				existingRockets += 1
			end
		end
		if existingRockets >= 2 then return end
		local padOffset = existingRockets == 1 and Vector3.new(14, 0, 0) or Vector3.zero
		local baseOrigin = padPos + padOffset

		local rocket = Instance.new("Model")
		rocket.Name = "ApolloGlendaleRocketFX"

		local function makeRocketPart(name, size, color, mat, shape, cf)
			local p = Instance.new("Part")
			p.Name = name
			p.Size = size
			p.Color = color
			p.Material = mat or Enum.Material.SmoothPlastic
			if shape then p.Shape = shape end
			p.Anchored = true
			p.CanCollide = false
			p.CastShadow = false
			p.TopSurface = Enum.SurfaceType.Smooth
			p.BottomSurface = Enum.SurfaceType.Smooth
			p.CFrame = cf
			p.Parent = rocket
			return p
		end

		local rootCF = CFrame.new(baseOrigin)
		-- Unrotated world-aligned PivotRoot so jitter is horizontal and liftoff shoots straight +Y with clean axial spin!
		local pivotRoot = makeRocketPart("PivotRoot", Vector3.new(1, 1, 1), Color3.fromRGB(255, 255, 255), Enum.Material.SmoothPlastic, nil, rootCF)
		pivotRoot.Transparency = 1
		makeRocketPart("Fuselage", Vector3.new(24, 7.2, 7.2), Color3.fromRGB(240, 244, 248), Enum.Material.Metal, Enum.PartType.Cylinder, rootCF * CFrame.new(0, 15, 0) * CFrame.Angles(0, 0, math.rad(90)))
		makeRocketPart("TealStripe", Vector3.new(4.0, 7.6, 7.6), Color3.fromRGB(36, 188, 178), Enum.Material.SmoothPlastic, Enum.PartType.Cylinder, rootCF * CFrame.new(0, 18.5, 0) * CFrame.Angles(0, 0, math.rad(90)))
		makeRocketPart("GoldStripe", Vector3.new(2.0, 7.5, 7.5), Color3.fromRGB(248, 195, 65), Enum.Material.Metal, Enum.PartType.Cylinder, rootCF * CFrame.new(0, 9.5, 0) * CFrame.Angles(0, 0, math.rad(90)))
		makeRocketPart("NoseCone", Vector3.new(7.0, 7.6, 7.0), Color3.fromRGB(235, 76, 56), Enum.Material.SmoothPlastic, Enum.PartType.Ball, rootCF * CFrame.new(0, 27.5, 0))
		makeRocketPart("NoseSpire", Vector3.new(6.0, 1.4, 1.4), Color3.fromRGB(248, 200, 70), Enum.Material.Metal, Enum.PartType.Cylinder, rootCF * CFrame.new(0, 32.5, 0) * CFrame.Angles(0, 0, math.rad(90)))
		for finIdx = 0, 2 do
			local ang = math.rad(finIdx * 120)
			makeRocketPart(
				"Fin_" .. tostring(finIdx + 1),
				Vector3.new(1.0, 8.5, 4.8),
				Color3.fromRGB(36, 152, 156),
				Enum.Material.SmoothPlastic,
				nil,
				rootCF * CFrame.Angles(0, ang, 0) * CFrame.new(0, 6.2, 4.4)
			)
		end
		local nozzle = makeRocketPart("EngineNozzle", Vector3.new(3.2, 5.4, 5.4), Color3.fromRGB(255, 165, 40), Enum.Material.Neon, Enum.PartType.Cylinder, rootCF * CFrame.new(0, 2.2, 0) * CFrame.Angles(0, 0, math.rad(90)))

		local flame = Instance.new("ParticleEmitter")
		flame.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 245, 160)),
			ColorSequenceKeypoint.new(0.45, Color3.fromRGB(255, 135, 35)),
			ColorSequenceKeypoint.new(1, Color3.fromRGB(220, 225, 235)),
		})
		flame.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 4.2), NumberSequenceKeypoint.new(0.6, 6.5), NumberSequenceKeypoint.new(1, 1.0) })
		flame.Speed = NumberRange.new(28, 52)
		flame.Lifetime = NumberRange.new(0.45, 0.9)
		flame.EmissionDirection = Enum.NormalId.Left -- Cylinder local -X points straight down when rotated +90 on Z!
		flame.SpreadAngle = Vector2.new(20, 20)
		flame.Rate = 75
		flame.Parent = nozzle

		rocket.PrimaryPart = pivotRoot
		rocket.Parent = workspace

		-- Smooth vertical liftoff & axial spin!
		local startPivot = rootCF
		local t0 = os.clock()
		local conn
		conn = RunService.Heartbeat:Connect(function()
			if not rocket.Parent then
				if conn then conn:Disconnect() end
				return
			end
			local elapsed = os.clock() - t0
			if elapsed >= 5.0 then
				if conn then conn:Disconnect() end
				rocket:Destroy()
				return
			end
			if elapsed < 1.1 then
				-- Gentle horizontal engine ignition vibration on pad before liftoff!
				local jitter = math.sin(elapsed * 55) * 0.22
				rocket:PivotTo(startPivot * CFrame.new(jitter, 0, 0))
			else
				local u = math.clamp((elapsed - 1.1) / 3.9, 0, 1)
				local riseY = 440 * (u ^ 2.5)
				local spin = u * math.rad(140)
				rocket:PivotTo(startPivot * CFrame.new(0, riseY, 0) * CFrame.Angles(0, spin, 0))
			end
		end)
		Debris:AddItem(rocket, 5.5)
	end
end)

-- =====================================================================
-- GMM-02: SMART OBJECTIVE GUIDING ARROW (Zero-Churn Local 3D Pointer!)
-- Automatically points to: Full Cargo -> Boss -> Alien UFO -> Rookie First Star-Ore!
-- Auto-hides within 35 studs or when no priority objective is active!
-- =====================================================================
local arrowModel = Instance.new("Model")
arrowModel.Name = "VSAGuidingArrow"

local function makeArrowBar(name, size)
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.Material = Enum.Material.Neon
	p.Color = Color3.fromRGB(75, 250, 145)
	p.Anchored = true
	p.CanCollide = false
	p.CastShadow = false
	p.Transparency = 1
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = arrowModel
	return p
end

local arrowShaft = makeArrowBar("Shaft", Vector3.new(0.55, 0.28, 3.0))
local arrowWingL = makeArrowBar("WingL", Vector3.new(0.50, 0.28, 1.85))
local arrowWingR = makeArrowBar("WingR", Vector3.new(0.50, 0.28, 1.85))

local arrowBB = Instance.new("BillboardGui")
arrowBB.Name = "ArrowLabel"
arrowBB.Size = UDim2.new(0, 224, 0, 32)
arrowBB.StudsOffset = Vector3.new(0, 1.6, 0)
arrowBB.AlwaysOnTop = true
arrowBB.Enabled = false
arrowBB.Parent = arrowShaft

local arrowTxt = Instance.new("TextLabel")
arrowTxt.Size = UDim2.new(1, 0, 1, 0)
arrowTxt.BackgroundColor3 = Color3.fromRGB(16, 24, 38)
arrowTxt.BackgroundTransparency = 0.22
arrowTxt.Text = ""
arrowTxt.TextColor3 = Color3.fromRGB(120, 255, 165)
arrowTxt.Font = Enum.Font.GothamBlack
arrowTxt.TextScaled = true
arrowTxt.Parent = arrowBB
corner(arrowTxt, 6)
local arrowTxtCap = Instance.new("UITextSizeConstraint")
arrowTxtCap.MaxTextSize = 14
arrowTxtCap.Parent = arrowTxt

arrowModel.PrimaryPart = arrowShaft
arrowModel.Parent = camera or workspace

local cachedTargetPos = nil
local cachedTargetLabel = ""
local cachedTargetColor = Color3.fromRGB(75, 250, 145)
local lastArrowSearch = 0
local LAUNCH_BAY_SELL_POS = Vector3.new(64, 4, 22)

local function resolvePriorityObjective(hrpPos)
	local pieces = player:GetAttribute("MeteorPieces") or 0
	local maxStorage = player:GetAttribute("MaxStorage") or 10
	if maxStorage > 0 and pieces >= maxStorage then
		return LAUNCH_BAY_SELL_POS, "💰 SELL AT LAUNCH BAY", Color3.fromRGB(75, 250, 145)
	end

	-- Priority 2: Active Seismic Core-Golem Boss at Nibley Park
	local monsters = workspace:FindFirstChild("SpaceMonsters")
	if monsters then
		for _, m in ipairs(monsters:GetChildren()) do
			if m:GetAttribute("IsBoss") == true and m.PrimaryPart then
				return m.PrimaryPart.Position, "💀 SEISMIC CORE-GOLEM", Color3.fromRGB(255, 175, 50)
			end
		end
	end

	-- Priority 3: Active Alien Signal Jammer UFO
	local ufo = workspace:FindFirstChild("AlienMothershipUFO")
	if ufo then
		local ufoPos = ufo:IsA("Model") and ufo:GetPivot().Position or (ufo:IsA("BasePart") and ufo.Position)
		if ufoPos then
			return Vector3.new(ufoPos.X, hrpPos.Y, ufoPos.Z), "🛸 ALIEN SIGNAL JAMMER", Color3.fromRGB(65, 245, 225)
		end
	end

	-- Priority 4: Rookie Onboarding (reads live leaderstats so veterans never see stuck rookie arrow!)
	local ls = player:FindFirstChild("leaderstats")
	local starOreVal = ls and ls:FindFirstChild("StarOre")
	local cashVal = ls and ls:FindFirstChild("Cash")
	local totalMeteors = starOreVal and starOreVal.Value or 0
	local cash = cashVal and cashVal.Value or 0
	local rebirths = player:GetAttribute("Rebirths") or 0
	if rebirths == 0 and totalMeteors < 3 and cash < 250 then
		local meteors = workspace:FindFirstChild("Meteors")
		if meteors then
			local bestPos, bestDist = nil, 9999
			for _, m in ipairs(meteors:GetChildren()) do
				if (m:GetAttribute("Tier") or 1) <= 2 and m.PrimaryPart then
					local d = (m.PrimaryPart.Position - hrpPos).Magnitude
					if d < bestDist then
						bestDist = d
						bestPos = m.PrimaryPart.Position
					end
				end
			end
			if bestPos then
				return bestPos, "☄ MINE STAR-ORE", Color3.fromRGB(85, 225, 255)
			end
		end
	end

	return nil, "", cachedTargetColor
end

local function setArrowVisible(vis)
	local t = vis and 0.12 or 1
	if arrowShaft.Transparency ~= t then
		arrowShaft.Transparency = t
		arrowWingL.Transparency = t
		arrowWingR.Transparency = t
		arrowBB.Enabled = vis
	end
end

RunService.Heartbeat:Connect(function()
	local char = player.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	if not hrp then
		setArrowVisible(false)
		return
	end

	local now = os.clock()
	if (now - lastArrowSearch) >= 0.25 then
		lastArrowSearch = now
		cachedTargetPos, cachedTargetLabel, cachedTargetColor = resolvePriorityObjective(hrp.Position)
	end

	if not cachedTargetPos then
		setArrowVisible(false)
		return
	end

	local flatDelta = Vector3.new(cachedTargetPos.X - hrp.Position.X, 0, cachedTargetPos.Z - hrp.Position.Z)
	local flatDist = flatDelta.Magnitude
	if flatDist <= 35 then
		setArrowVisible(false)
		return
	end

	local dir = flatDelta / flatDist
	local bob = math.sin(now * 5.2) * 0.35
	local origin = hrp.Position + Vector3.new(0, 6.2 + bob, 0) + dir * 4.5
	local cf = CFrame.lookAt(origin, origin + dir)

	arrowShaft.Color = cachedTargetColor
	arrowWingL.Color = cachedTargetColor
	arrowWingR.Color = cachedTargetColor
	arrowTxt.TextColor3 = cachedTargetColor
	arrowTxt.Text = cachedTargetLabel .. " (" .. tostring(math.floor(flatDist)) .. "m)"

	arrowShaft.CFrame = cf
	arrowWingL.CFrame = cf * CFrame.new(-0.62, 0, -1.15) * CFrame.Angles(0, math.rad(-42), 0)
	arrowWingR.CFrame = cf * CFrame.new( 0.62, 0, -1.15) * CFrame.Angles(0, math.rad( 42), 0)
	setArrowVisible(true)
end)

-- Request active World Event & Boss state now that all client listeners are connected!
WorldEvent:FireServer("RequestSync")

task.delay(1.5, function()
	showToast("🛰️ Welcome to Verdugo Space Agency! Head West for Star-Ore or talk to Director Vance!")
end)
