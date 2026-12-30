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

	btn.MouseButton1Click:Connect(function()
		fireAudioCue(string.lower(tostring(iconKind)) == "hq" and "TeleportHQ" or "UIClick")
		callback()
	end)
	return btn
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

-- Unified Responsive HUD Layout (uses gui.AbsoluteSize so TopBarInset is respected on Phones, Tablets & Desktops!)
local function updateResponsiveLayout()
	local abs = gui.AbsoluteSize
	local w = abs.X > 100 and abs.X or (camera and camera.ViewportSize.X or 1280)
	local h = abs.Y > 100 and abs.Y or (camera and (camera.ViewportSize.Y - 58) or 662)

	shopScale.Scale = math.clamp(math.min(1, (w - 20) / 740, (h - 20) / 480), 0.48, 1)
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
		"Passive Rate: $%s/sec   •   Launch Bay Sell Mult: %.2fx\nVault Ready: $%s  (Or step on your HQ Vault Pad!)",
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

		local summaryCard = makeCustomCard(88, Color3.fromRGB(36, 195, 188))
		local sTitle = Instance.new("TextLabel")
		sTitle.Size = UDim2.new(0.68, 0, 0, 28)
		sTitle.Position = UDim2.new(0, 14, 0, 10)
		sTitle.BackgroundTransparency = 1
		sTitle.Text = "🛰️ YOUR V.S.A. MISSION CONTROL BAY"
		sTitle.TextColor3 = Color3.fromRGB(125, 255, 195)
		sTitle.Font = Enum.Font.FredokaOne
		sTitle.TextSize = 19
		sTitle.TextXAlignment = Enum.TextXAlignment.Left
		sTitle.Parent = summaryCard

		local sStats = Instance.new("TextLabel")
		sStats.Size = UDim2.new(0.68, 0, 0, 40)
		sStats.Position = UDim2.new(0, 14, 0, 40)
		sStats.BackgroundTransparency = 1
		sStats.Text = string.format(
			"Passive Rate: $%s/sec   •   Launch Bay Sell Mult: %.2fx\nVault Ready: $%s  (Or step on your HQ Vault Pad!)",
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
			descLbl.Text = nextCfg and nextCfg.Desc or "Maximum level reached! Apollo-Glendale Flight Launch multiplies this even further!"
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

		addPlotTrack("⚡", "Auto-Dropper", dropLv, #GameConfig.PlotDroppers, GameConfig.PlotDroppers, "BuyPlotDropper", Color3.fromRGB(36, 195, 188), nil)
		addPlotTrack("💎", "Sell Multiplier", sellLv, #GameConfig.PlotSellMults, GameConfig.PlotSellMults, "BuyPlotSell", Color3.fromRGB(248, 195, 65), nil)
		local droneLock = dropLv <= 0 and "NEED DROPPER\nLV 1 FIRST" or nil
		addPlotTrack("🛰️", "Sputnik Drones", droneLv, #GameConfig.PlotDrones, GameConfig.PlotDrones, "BuyPlotDrone", Color3.fromRGB(165, 215, 255), droneLock)

		listScroll.CanvasSize = UDim2.new(0, 0, 0, 390)
		return
	end

	-- =================================================================
	-- SPECIAL TAB 7: APOLLO-GLENDALE FLIGHT LAUNCH (SOFT RESET + PERMANENT PERKS!)
	-- =================================================================
	if currentTab == "Rebirth" then
		local nextCost = GameConfig.GetRebirthCost(rebirths)
		local curCashM = GameConfig.GetRebirthCashMult(rebirths)
		local nxtCashM = GameConfig.GetRebirthCashMult(rebirths + 1)
		local curPieceM = GameConfig.GetRebirthPieceMult(rebirths)
		local nxtPieceM = GameConfig.GetRebirthPieceMult(rebirths + 1)

		local rankCard = makeCustomCard(104, Color3.fromRGB(248, 195, 65))
		local rTitle = Instance.new("TextLabel")
		rTitle.Size = UDim2.new(1, -24, 0, 30)
		rTitle.Position = UDim2.new(0, 14, 0, 8)
		rTitle.BackgroundTransparency = 1
		rTitle.Text = "🚀 APOLLO-GLENDALE FLIGHT RANK: F" .. tostring(rebirths)
		rTitle.TextColor3 = Color3.fromRGB(255, 225, 95)
		rTitle.Font = Enum.Font.FredokaOne
		rTitle.TextSize = 21
		rTitle.TextXAlignment = Enum.TextXAlignment.Left
		rTitle.Parent = rankCard

		local rStats = Instance.new("TextLabel")
		rStats.Size = UDim2.new(1, -24, 0, 56)
		rStats.Position = UDim2.new(0, 14, 0, 40)
		rStats.BackgroundTransparency = 1
		rStats.Text = string.format(
			"Permanent Cash Multiplier:  %.2fx  →  %.2fx  (+75%% every Flight!)\nPermanent Star-Ore Pieces:  %.2fx  →  %.2fx  (+35%% every Flight!)",
			curCashM, nxtCashM, curPieceM, nxtPieceM
		)
		rStats.TextColor3 = Color3.fromRGB(230, 242, 255)
		rStats.Font = Enum.Font.GothamBold
		rStats.TextSize = 13
		rStats.TextWrapped = true
		rStats.TextXAlignment = Enum.TextXAlignment.Left
		rStats.Parent = rankCard

		local perksCard = makeCustomCard(104, Color3.fromRGB(36, 195, 188))
		local pTitle = Instance.new("TextLabel")
		pTitle.Size = UDim2.new(1, -24, 0, 24)
		pTitle.Position = UDim2.new(0, 14, 0, 8)
		pTitle.BackgroundTransparency = 1
		pTitle.Text = "🏆 PERMANENT V.S.A. WING PERKS (NEVER RESET!)"
		pTitle.TextColor3 = Color3.fromRGB(115, 240, 230)
		pTitle.Font = Enum.Font.GothamBlack
		pTitle.TextSize = 13
		pTitle.TextXAlignment = Enum.TextXAlignment.Left
		pTitle.Parent = perksCard

		local pList = Instance.new("TextLabel")
		pList.Size = UDim2.new(1, -24, 0, 66)
		pList.Position = UDim2.new(0, 14, 0, 32)
		pList.BackgroundTransparency = 1
		pList.Text = string.format(
			"%s Flight F1:  +15%% Permanent Walk & Vehicle Speed!\n%s Flight F2:  Keep Upgraded Astro-Pup Leashes Forever!\n%s Flight F3:  +25%% Permanent Launch Bay Sell Bonus on every load!",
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
		aInfo.Text = "Launches Apollo-Glendale! Resets Cash, Pieces, Gear, Rides & Bay — so you blast back way faster with permanent multipliers, Boss Trophies & [F" .. tostring(rebirths + 1) .. "] wings!\n\nNext Launch Cost: $" .. formatNum(nextCost)
		aInfo.TextColor3 = Color3.fromRGB(235, 224, 205)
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
			rbBtn.Text = "CLICK AGAIN TO\nLAUNCH APOLLO!"
			rbBtn.BackgroundColor3 = Color3.fromRGB(235, 85, 45)
		else
			rbBtn.Text = "🚀 LAUNCH F" .. tostring(rebirths + 1) .. "\n($" .. formatNum(nextCost) .. ")"
			rbBtn.BackgroundColor3 = Color3.fromRGB(36, 180, 95)
		end

		rbBtn.MouseButton1Click:Connect(function()
			if currentCash < nextCost then
				showToast("Need $" .. formatNum(nextCost - currentCash) .. " more Cash to launch Apollo-Glendale!")
				return
			end
			if os.clock() < rebirthConfirmUntil then
				rebirthConfirmUntil = 0
				shopModal.Visible = false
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
			statsText = string.format("Holds %s Star-Ore Pieces — %s", formatNum(item.Capacity), item.Desc)
		elseif currentTab == "Drills" then
			statsText = string.format("%d Power • %.1fx Piece Yield • Range %d — %s", item.Damage, item.YieldMult or 1.0, item.Range, item.Desc)
		elseif currentTab == "Blasters" then
			statsText = string.format("%d Power x%d Orbs (Probe-Bots, Monsters & Bosses) — %s", item.Damage, item.Projectiles or 1, item.Desc)
		elseif currentTab == "Leashes" then
			statsText = string.format("Walk up to %d Astro-Pups • %.2fx Pay (+20%% V.S.A. Sell) — %s", item.MaxDogs, item.PayMultiplier, item.Desc)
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
				buyBtn.Text = "SPAWN ROVER"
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
	tabButtons[tabInfo.Key] = tb
	tb.MouseButton1Click:Connect(function()
		currentTab = tabInfo.Key
		rebirthConfirmUntil = 0
		listScroll.CanvasPosition = Vector2.new(0, 0)
		rebuildShopList()
	end)
end

-- Left Dock Visual Icon Buttons!
makeVisualButton("shop", "V.S.A. HANGAR", "Rovers • Bay • Flight", Color3.fromRGB(36, 195, 188), function()
	shopModal.Visible = not shopModal.Visible
	rebirthConfirmUntil = 0
	if shopModal.Visible then
		rebuildShopList()
	end
end)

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
