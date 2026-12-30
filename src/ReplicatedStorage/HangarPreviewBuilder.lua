-- HangarPreviewBuilder.lua (ReplicatedStorage/HangarPreviewBuilder)
-- Sprint B (v6.6 — GMM-20 & GMM-21):
--   1. Lightweight procedural vector icon builder for all 111 V.S.A. Hangar items (0 image latency!)
--   2. Color-accurate 3D miniature model builder for the single shared ViewportFrame turntable!

local HangarPreviewBuilder = {}

local function corner(parent, r)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, r)
	c.Parent = parent
end

local function box(parent, x, y, w, h, color, r, rot)
	local f = Instance.new("Frame")
	f.Size = UDim2.new(w, 0, h, 0)
	f.Position = UDim2.new(x, 0, y, 0)
	f.BackgroundColor3 = color
	f.BorderSizePixel = 0
	if rot then f.Rotation = rot end
	f.Parent = parent
	if r and r > 0 then corner(f, r) end
	return f
end

-- =====================================================================
-- 1. PROCEDURAL VECTOR ICON ART (ALL 111 HANGAR ITEMS — ZERO DECAL LAG!)
-- =====================================================================
function HangarPreviewBuilder.DrawItemIcon(container, tabKey, item)
	for _, ch in ipairs(container:GetChildren()) do
		if ch:IsA("GuiObject") then ch:Destroy() end
	end

	local primary = (item and (item.BodyColor or item.Color)) or Color3.fromRGB(55, 200, 235)
	local accent = (item and item.AccentColor) or Color3.fromRGB(248, 198, 68)
	local glow = (item and item.BlasterColor) or primary

	if tabKey == "Vehicles" then
		local cls = (item and item.Class) or "Quad"
		if cls == "HoverRig" then
			-- Sci-fi hover hull + twin plasma emitters + underglow
			box(container, 0.14, 0.72, 0.72, 0.12, Color3.fromRGB(70, 238, 255), 4)
			box(container, 0.10, 0.42, 0.80, 0.28, primary, 8)
			box(container, 0.26, 0.24, 0.48, 0.22, accent, 6)
			box(container, 0.66, 0.20, 0.24, 0.11, glow, 3)
			box(container, 0.34, 0.29, 0.30, 0.12, Color3.fromRGB(165, 235, 255), 3)
		elseif cls == "Monster" then
			-- Lifted 6x6 / Monster silhouette with giant tires
			box(container, 0.14, 0.34, 0.66, 0.26, primary, 4)
			box(container, 0.26, 0.16, 0.38, 0.22, accent, 4)
			box(container, 0.76, 0.44, 0.16, 0.18, accent, 3)
			box(container, 0.10, 0.54, 0.28, 0.34, Color3.fromRGB(32, 36, 44), 10)
			box(container, 0.54, 0.54, 0.28, 0.34, Color3.fromRGB(32, 36, 44), 10)
			box(container, 0.18, 0.63, 0.12, 0.16, Color3.fromRGB(220, 228, 238), 6)
			box(container, 0.62, 0.63, 0.12, 0.16, Color3.fromRGB(220, 228, 238), 6)
		elseif cls == "Excavator" then
			-- Heavy treads + angled armored cab + front scoop blade
			box(container, 0.10, 0.64, 0.68, 0.22, Color3.fromRGB(38, 42, 50), 6)
			box(container, 0.14, 0.38, 0.56, 0.28, primary, 4)
			box(container, 0.22, 0.18, 0.32, 0.24, Color3.fromRGB(150, 225, 250), 4)
			box(container, 0.68, 0.44, 0.24, 0.36, accent, 4)
		elseif cls == "Truck" then
			-- 1960s mid-century scoop truck with cab + bed + grille
			box(container, 0.10, 0.44, 0.76, 0.22, primary, 4)
			box(container, 0.36, 0.22, 0.34, 0.24, primary, 4)
			box(container, 0.48, 0.26, 0.18, 0.15, Color3.fromRGB(165, 235, 255), 3)
			box(container, 0.80, 0.46, 0.12, 0.22, accent, 3)
			box(container, 0.16, 0.60, 0.22, 0.26, Color3.fromRGB(30, 34, 42), 8)
			box(container, 0.60, 0.60, 0.22, 0.26, Color3.fromRGB(30, 34, 42), 8)
		else
			-- Nimble Astro Quad / Dune Buggy
			box(container, 0.18, 0.46, 0.62, 0.18, primary, 5)
			box(container, 0.52, 0.28, 0.14, 0.20, accent, 3)
			box(container, 0.74, 0.50, 0.14, 0.16, accent, 3)
			box(container, 0.14, 0.58, 0.24, 0.26, Color3.fromRGB(30, 34, 42), 8)
			box(container, 0.58, 0.58, 0.24, 0.26, Color3.fromRGB(30, 34, 42), 8)
		end

	elseif tabKey == "Backpacks" then
		-- Twin V.S.A. Star-Ore canister pack + glowing charge gauge
		box(container, 0.18, 0.18, 0.28, 0.66, primary, 7)
		box(container, 0.54, 0.18, 0.28, 0.66, primary, 7)
		box(container, 0.28, 0.30, 0.44, 0.16, Color3.fromRGB(235, 240, 246), 4)
		box(container, 0.32, 0.52, 0.36, 0.16, Color3.fromRGB(255, 225, 85), 4)
		box(container, 0.38, 0.10, 0.24, 0.10, Color3.fromRGB(165, 238, 255), 4)

	elseif tabKey == "Drills" then
		-- Retro space drill / auger silhouette
		box(container, 0.12, 0.44, 0.26, 0.26, Color3.fromRGB(48, 56, 72), 5)
		box(container, 0.34, 0.36, 0.26, 0.34, primary, 5)
		box(container, 0.58, 0.41, 0.18, 0.24, Color3.fromRGB(238, 244, 250), 3)
		box(container, 0.74, 0.46, 0.16, 0.14, Color3.fromRGB(255, 220, 75), 3)
		box(container, 0.18, 0.64, 0.12, 0.24, Color3.fromRGB(190, 198, 210), 3)

	elseif tabKey == "Blasters" then
		-- 1960s playful retro bubble raygun silhouette
		box(container, 0.14, 0.34, 0.50, 0.26, primary, 6)
		box(container, 0.22, 0.56, 0.16, 0.28, Color3.fromRGB(44, 52, 68), 4, 14)
		box(container, 0.58, 0.40, 0.18, 0.14, Color3.fromRGB(238, 244, 250), 3)
		box(container, 0.72, 0.34, 0.18, 0.26, Color3.fromRGB(130, 242, 255), 9)
		box(container, 0.28, 0.39, 0.22, 0.10, Color3.fromRGB(255, 232, 95), 3)

	elseif tabKey == "Leashes" then
		-- Bubble-helmeted Husky Astro-Pup + glowing space leash!
		box(container, 0.16, 0.14, 0.54, 0.54, Color3.fromRGB(175, 232, 255), 20)
		box(container, 0.26, 0.24, 0.34, 0.34, Color3.fromRGB(145, 156, 174), 10)
		box(container, 0.24, 0.62, 0.38, 0.12, Color3.fromRGB(248, 198, 70), 4)
		box(container, 0.60, 0.46, 0.28, 0.36, primary, 10)
		box(container, 0.67, 0.54, 0.14, 0.20, Color3.fromRGB(18, 26, 42), 6)

	elseif tabKey == "Plot" then
		local kind = (item and item.TrackKind) or "Dropper"
		if kind == "Drone" then
			-- Orbiting Sputnik sphere + antenna legs
			box(container, 0.30, 0.26, 0.40, 0.40, Color3.fromRGB(224, 232, 242), 18)
			box(container, 0.40, 0.36, 0.20, 0.20, primary, 10)
			box(container, 0.14, 0.66, 0.30, 0.08, Color3.fromRGB(248, 198, 70), 2, -28)
			box(container, 0.56, 0.66, 0.30, 0.08, Color3.fromRGB(248, 198, 70), 2, 28)
		elseif kind == "Sell" then
			-- Crystal Laser Refinery prism
			box(container, 0.16, 0.66, 0.68, 0.20, Color3.fromRGB(52, 62, 80), 4)
			box(container, 0.30, 0.22, 0.40, 0.46, primary, 8)
			box(container, 0.42, 0.30, 0.16, 0.30, Color3.fromRGB(255, 245, 160), 4)
		else
			-- Atomic Dropper Spire
			box(container, 0.22, 0.70, 0.56, 0.18, Color3.fromRGB(52, 62, 80), 4)
			box(container, 0.38, 0.22, 0.24, 0.52, primary, 6)
			box(container, 0.26, 0.36, 0.48, 0.10, Color3.fromRGB(248, 198, 70), 4)
			box(container, 0.38, 0.10, 0.24, 0.18, Color3.fromRGB(130, 248, 255), 8)
		end

	else
		-- Apollo-Glendale Rocket icon
		box(container, 0.36, 0.18, 0.28, 0.56, Color3.fromRGB(238, 244, 250), 8)
		box(container, 0.36, 0.12, 0.28, 0.18, Color3.fromRGB(235, 78, 58), 10)
		box(container, 0.36, 0.42, 0.28, 0.12, Color3.fromRGB(36, 188, 178), 2)
		box(container, 0.20, 0.56, 0.18, 0.22, Color3.fromRGB(36, 152, 156), 4)
		box(container, 0.62, 0.56, 0.18, 0.22, Color3.fromRGB(36, 152, 156), 4)
		box(container, 0.40, 0.74, 0.20, 0.16, Color3.fromRGB(255, 175, 45), 6)
	end
end

-- =====================================================================
-- 2. COLOR-ACCURATE 3D MINIATURE BUILDER (FOR SHARED VIEWPORTFRAME!)
-- =====================================================================
local function addP(model, name, size, color, mat, shape, cf, transp)
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.Color = color
	p.Material = mat or Enum.Material.SmoothPlastic
	if shape then p.Shape = shape end
	p.Anchored = true
	p.CanCollide = false
	p.CastShadow = false
	p.Transparency = transp or 0
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.CFrame = cf or CFrame.new()
	p.Parent = model
	return p
end

function HangarPreviewBuilder.Build3DPreview(tabKey, item)
	local model = Instance.new("Model")
	model.Name = "PreviewSubject"

	-- Unrotated PivotRoot at (0,0,0) so turntable rotation is always perfectly centered!
	local root = addP(model, "PivotRoot", Vector3.new(0.4, 0.4, 0.4), Color3.fromRGB(255, 255, 255), Enum.Material.SmoothPlastic, nil, CFrame.new(), 1)
	model.PrimaryPart = root

	-- Sleek Googie V.S.A. Turntable Pedestal Disc
	addP(model, "Pedestal", Vector3.new(0.4, 9.6, 9.6), Color3.fromRGB(26, 38, 58), Enum.Material.SmoothPlastic, Enum.PartType.Cylinder, CFrame.new(0, -2.5, 0) * CFrame.Angles(0, 0, math.rad(90)))
	addP(model, "PedestalRing", Vector3.new(0.2, 10.1, 10.1), Color3.fromRGB(36, 195, 188), Enum.Material.Neon, Enum.PartType.Cylinder, CFrame.new(0, -2.55, 0) * CFrame.Angles(0, 0, math.rad(90)))

	local primary = (item and (item.BodyColor or item.Color)) or Color3.fromRGB(55, 200, 235)
	local accent = (item and item.AccentColor) or Color3.fromRGB(248, 198, 68)
	local blasterCol = (item and item.BlasterColor) or Color3.fromRGB(85, 235, 255)

	if tabKey == "Vehicles" then
		local cls = (item and item.Class) or "Quad"
		local seats = (item and item.Seats) or 1
		local w = cls == "HoverRig" and 4.4 or (cls == "Quad" and 3.4 or 3.9)
		local l = cls == "Quad" and 5.6 or 6.8
		local yOff = cls == "Monster" and -0.35 or (cls == "HoverRig" and 0.55 or -0.45)

		-- Main Chassis
		addP(model, "Chassis", Vector3.new(w, 1.25, l), primary, Enum.Material.SmoothPlastic, nil, CFrame.new(0, yOff, 0))
		-- Retro Chrome Bumper & Front Plow Scoop
		addP(model, "Plow", Vector3.new(w + 0.9, 0.95, 0.9), accent, Enum.Material.Metal, nil, CFrame.new(0, yOff - 0.15, -l * 0.5 - 0.55))
		addP(model, "Grille", Vector3.new(w * 0.72, 0.55, 0.25), Color3.fromRGB(235, 240, 246), Enum.Material.Metal, nil, CFrame.new(0, yOff + 0.15, -l * 0.5 - 0.05))
		-- Headlights
		for _, sx in ipairs({ -w * 0.34, w * 0.34 }) do
			addP(model, "Headlight", Vector3.new(0.55, 0.45, 0.25), Color3.fromRGB(255, 245, 175), Enum.Material.Neon, nil, CFrame.new(sx, yOff + 0.15, -l * 0.5 - 0.06))
		end
		-- Cab / Windshield + 1960s Tailfins
		if cls ~= "Quad" then
			addP(model, "Cab", Vector3.new(w * 0.84, 1.35, l * 0.42), accent, Enum.Material.SmoothPlastic, nil, CFrame.new(0, yOff + 1.2, -0.35))
			addP(model, "Glass", Vector3.new(w * 0.76, 0.82, 0.3), Color3.fromRGB(145, 225, 255), Enum.Material.SmoothPlastic, nil, CFrame.new(0, yOff + 1.28, -0.35 - l * 0.21), 0.35)
		else
			addP(model, "Handlebar", Vector3.new(w * 0.75, 0.3, 0.3), Color3.fromRGB(220, 226, 234), Enum.Material.Metal, nil, CFrame.new(0, yOff + 1.15, -1.1))
			addP(model, "Seat", Vector3.new(1.5, 0.45, 2.2), Color3.fromRGB(36, 42, 54), Enum.Material.SmoothPlastic, nil, CFrame.new(0, yOff + 0.75, 0.5))
		end
		-- Mid-Century Chrome Tailfins
		for _, sx in ipairs({ -w * 0.46, w * 0.46 }) do
			addP(model, "Tailfin", Vector3.new(0.28, 1.15, 2.1), accent, Enum.Material.Metal, nil, CFrame.new(sx, yOff + 0.9, l * 0.32))
		end
		-- Mounted Plasma Cannon(s)
		if seats >= 2 or (item and item.Id >= 9) then
			for _, sx in ipairs({ -w * 0.34, w * 0.34 }) do
				addP(model, "Cannon", Vector3.new(0.55, 0.55, 2.2), blasterCol, Enum.Material.Neon, nil, CFrame.new(sx, yOff + 1.85, -1.1))
			end
		else
			addP(model, "Cannon", Vector3.new(0.6, 0.6, 2.0), blasterCol, Enum.Material.Neon, nil, CFrame.new(0, yOff + 1.45, -1.4))
		end
		-- Wheels or Hover Thrusters
		if cls == "HoverRig" then
			for _, sx in ipairs({ -w * 0.45, w * 0.45 }) do
				for _, sz in ipairs({ -l * 0.32, l * 0.32 }) do
					addP(model, "HoverPad", Vector3.new(0.45, 1.75, 1.75), Color3.fromRGB(65, 240, 255), Enum.Material.Neon, Enum.PartType.Cylinder, CFrame.new(sx, yOff - 0.85, sz) * CFrame.Angles(0, 0, math.rad(90)))
				end
			end
		else
			local wheelR = cls == "Monster" and 2.35 or (cls == "Excavator" and 1.85 or 1.65)
			local wheelZ = cls == "Monster" and { -2.4, 0, 2.4 } or { -l * 0.34, l * 0.34 }
			for _, sx in ipairs({ -w * 0.54, w * 0.54 }) do
				for _, sz in ipairs(wheelZ) do
					addP(model, "Wheel", Vector3.new(0.85, wheelR, wheelR), Color3.fromRGB(28, 32, 40), Enum.Material.SmoothPlastic, Enum.PartType.Cylinder, CFrame.new(sx, yOff - 0.72, sz))
					addP(model, "Hub", Vector3.new(0.92, wheelR * 0.48, wheelR * 0.48), Color3.fromRGB(224, 232, 242), Enum.Material.Metal, Enum.PartType.Cylinder, CFrame.new(sx, yOff - 0.72, sz))
				end
			end
		end

	elseif tabKey == "Backpacks" then
		-- 3D Dual-Canister V.S.A. Star-Ore Pack!
		local tierScale = 1.0 + math.min(0.45, ((item and item.Id) or 1) * 0.022)
		addP(model, "Backplate", Vector3.new(3.4 * tierScale, 3.8 * tierScale, 0.7), Color3.fromRGB(40, 48, 66), Enum.Material.Metal, nil, CFrame.new(0, 0.3, 0.7))
		for _, sx in ipairs({ -1.05 * tierScale, 1.05 * tierScale }) do
			addP(model, "Tank", Vector3.new(3.6 * tierScale, 1.75 * tierScale, 1.75 * tierScale), primary, Enum.Material.SmoothPlastic, Enum.PartType.Cylinder, CFrame.new(sx, 0.3, -0.3) * CFrame.Angles(0, 0, math.rad(90)))
			addP(model, "CapTop", Vector3.new(1.7 * tierScale, 1.2 * tierScale, 1.7 * tierScale), Color3.fromRGB(235, 240, 248), Enum.Material.Metal, Enum.PartType.Ball, CFrame.new(sx, 0.3 + 1.8 * tierScale, -0.3))
			addP(model, "Gauge", Vector3.new(0.45, 2.2 * tierScale, 0.35), Color3.fromRGB(255, 230, 85), Enum.Material.Neon, nil, CFrame.new(sx, 0.3, -0.3 - 0.85 * tierScale))
		end
		addP(model, "CenterCore", Vector3.new(1.2, 1.2, 1.2), Color3.fromRGB(70, 240, 255), Enum.Material.Neon, Enum.PartType.Ball, CFrame.new(0, 0.4, -0.85))

	elseif tabKey == "Drills" then
		-- 3D Angled V.S.A. Star-Ore Drill (scales & stylizes by Style 1..5!)
		local style = (item and item.Style) or 1
		local tilt = CFrame.Angles(0, math.rad(-20), math.rad(14))
		addP(model, "Handle", Vector3.new(0.9, 2.1, 1.0), Color3.fromRGB(44, 52, 68), Enum.Material.SmoothPlastic, nil, tilt * CFrame.new(-1.8, -1.0, 0))
		addP(model, "Motor", Vector3.new(3.0, 2.0, 2.0), primary, Enum.Material.Metal, nil, tilt * CFrame.new(-0.8, 0.3, 0))
		addP(model, "CoreRing", Vector3.new(0.7, 2.35, 2.35), Color3.fromRGB(248, 200, 70), Enum.Material.Neon, Enum.PartType.Cylinder, tilt * CFrame.new(0.4, 0.3, 0))
		-- Tapered spinning auger / plasma tip
		addP(model, "Bit1", Vector3.new(1.6, 1.75, 1.75), Color3.fromRGB(224, 232, 242), Enum.Material.Metal, Enum.PartType.Cylinder, tilt * CFrame.new(1.5, 0.3, 0))
		addP(model, "Bit2", Vector3.new(1.4, 1.15, 1.15), primary, Enum.Material.Neon, Enum.PartType.Cylinder, tilt * CFrame.new(2.7, 0.3, 0))
		addP(model, "BitTip", Vector3.new(1.0, 0.55, 0.55), Color3.fromRGB(255, 245, 170), Enum.Material.Neon, Enum.PartType.Cylinder, tilt * CFrame.new(3.6, 0.3, 0))
		if style >= 3 then
			addP(model, "GuardRing", Vector3.new(0.35, 2.8, 2.8), primary, Enum.Material.Neon, Enum.PartType.Cylinder, tilt * CFrame.new(1.1, 0.3, 0), 0.35)
		end

	elseif tabKey == "Blasters" then
		-- 3D Retro 1960s Playful Bubble-Raygun!
		local proj = (item and item.Projectiles) or 1
		local tilt = CFrame.Angles(0, math.rad(-20), math.rad(10))
		addP(model, "Grip", Vector3.new(0.85, 2.1, 1.0), Color3.fromRGB(40, 48, 66), Enum.Material.SmoothPlastic, nil, tilt * CFrame.new(-1.8, -1.0, 0) * CFrame.Angles(0, 0, math.rad(18)))
		addP(model, "Receiver", Vector3.new(3.4, 1.75, 1.55), primary, Enum.Material.SmoothPlastic, nil, tilt * CFrame.new(-0.5, 0.35, 0))
		addP(model, "CoreCell", Vector3.new(1.4, 0.9, 1.75), Color3.fromRGB(255, 232, 95), Enum.Material.Neon, nil, tilt * CFrame.new(-0.6, 0.45, 0))
		addP(model, "Barrel", Vector3.new(2.8, 0.95, 0.95), Color3.fromRGB(232, 238, 246), Enum.Material.Metal, Enum.PartType.Cylinder, tilt * CFrame.new(2.1, 0.45, 0))
		for _, rx in ipairs({ 1.4, 2.2, 3.0 }) do
			addP(model, "FinRing", Vector3.new(0.26, 1.55, 1.55), primary, Enum.Material.Neon, Enum.PartType.Cylinder, tilt * CFrame.new(rx, 0.45, 0))
		end
		addP(model, "BubbleMuzzle", Vector3.new(1.35, 1.35, 1.35), Color3.fromRGB(115, 242, 255), Enum.Material.Neon, Enum.PartType.Ball, tilt * CFrame.new(3.8, 0.45, 0), 0.15)
		if proj >= 3 then
			addP(model, "TwinPod", Vector3.new(1.8, 0.65, 2.2), primary, Enum.Material.Metal, nil, tilt * CFrame.new(1.8, 0.45, 0))
		end

	elseif tabKey == "Leashes" then
		-- 3D Bubble-Helmeted Husky Astro-Pup Squad Leader with Glowing Space Leash!
		local fur = Color3.fromRGB(142, 152, 168)
		local ear = Color3.fromRGB(48, 54, 66)
		local baseY = -0.35
		addP(model, "DogBody", Vector3.new(2.2, 1.9, 3.8), fur, Enum.Material.SmoothPlastic, nil, CFrame.new(0, baseY, 0.2))
		addP(model, "DogBelly", Vector3.new(1.8, 0.7, 3.2), Color3.fromRGB(244, 246, 250), Enum.Material.SmoothPlastic, nil, CFrame.new(0, baseY - 0.65, 0.2))
		addP(model, "DogHead", Vector3.new(1.9, 1.8, 1.9), fur, Enum.Material.SmoothPlastic, nil, CFrame.new(0, baseY + 1.2, -1.85))
		addP(model, "DogSnout", Vector3.new(1.05, 0.75, 0.95), Color3.fromRGB(248, 248, 252), Enum.Material.SmoothPlastic, nil, CFrame.new(0, baseY + 0.95, -2.95))
		addP(model, "DogNose", Vector3.new(0.42, 0.30, 0.32), Color3.fromRGB(28, 30, 36), Enum.Material.SmoothPlastic, nil, CFrame.new(0, baseY + 1.15, -3.45))
		addP(model, "DogEarL", Vector3.new(0.42, 1.1, 0.65), ear, Enum.Material.SmoothPlastic, nil, CFrame.new(-0.78, baseY + 2.05, -1.75) * CFrame.Angles(0, 0, math.rad(14)))
		addP(model, "DogEarR", Vector3.new(0.42, 1.1, 0.65), ear, Enum.Material.SmoothPlastic, nil, CFrame.new( 0.78, baseY + 2.05, -1.75) * CFrame.Angles(0, 0, math.rad(-14)))
		addP(model, "DogCollar", Vector3.new(2.2, 0.50, 0.60), primary, Enum.Material.Neon, nil, CFrame.new(0, baseY + 0.45, -1.35))
		addP(model, "DogHelmet", Vector3.new(3.85, 3.85, 3.85), Color3.fromRGB(210, 242, 255), Enum.Material.SmoothPlastic, Enum.PartType.Ball, CFrame.new(0, baseY + 1.25, -2.15), 0.70)
		addP(model, "DogRing", Vector3.new(0.36, 3.15, 3.15), Color3.fromRGB(248, 200, 72), Enum.Material.Metal, Enum.PartType.Cylinder, CFrame.new(0, baseY + 0.35, -2.10) * CFrame.Angles(0, 0, math.rad(90)))
		addP(model, "DogTail", Vector3.new(0.55, 0.55, 1.85), ear, Enum.Material.SmoothPlastic, nil, CFrame.new(0, baseY + 0.95, 2.3) * CFrame.Angles(math.rad(48), 0, 0))
		for _, lx in ipairs({ -0.68, 0.68 }) do
			for _, lz in ipairs({ -1.1, 1.3 }) do
				addP(model, "DogLeg", Vector3.new(0.60, 1.5, 0.60), Color3.fromRGB(240, 244, 248), Enum.Material.SmoothPlastic, nil, CFrame.new(lx, baseY - 1.3, lz))
			end
		end

	elseif tabKey == "Plot" then
		local kind = (item and item.TrackKind) or "Dropper"
		if kind == "Drone" then
			-- Orbiting Sputnik Drone Trio!
			addP(model, "Core", Vector3.new(2.6, 2.6, 2.6), Color3.fromRGB(232, 238, 246), Enum.Material.Metal, Enum.PartType.Ball, CFrame.new(0, 0.8, 0))
			addP(model, "Ring", Vector3.new(0.35, 3.4, 3.4), primary, Enum.Material.Neon, Enum.PartType.Cylinder, CFrame.new(0, 0.8, 0) * CFrame.Angles(0, 0, math.rad(90)))
			for a = 0, 2 do
				local rad = math.rad(a * 120)
				addP(model, "Ant", Vector3.new(0.18, 0.18, 3.4), Color3.fromRGB(248, 200, 72), Enum.Material.Metal, nil, CFrame.Angles(0, rad, 0) * CFrame.new(0, 0.1, 1.9) * CFrame.Angles(math.rad(-32), 0, 0))
			end
		elseif kind == "Sell" then
			-- Crystal Laser Refinery
			addP(model, "Base", Vector3.new(4.4, 1.1, 4.4), Color3.fromRGB(48, 58, 76), Enum.Material.Metal, nil, CFrame.new(0, -1.5, 0))
			addP(model, "Prism", Vector3.new(2.6, 3.6, 2.6), primary, Enum.Material.Neon, nil, CFrame.new(0, 0.7, 0) * CFrame.Angles(0, math.rad(45), 0), 0.15)
			addP(model, "BeamRing", Vector3.new(0.35, 4.4, 4.4), Color3.fromRGB(255, 225, 85), Enum.Material.Neon, Enum.PartType.Cylinder, CFrame.new(0, 0.8, 0) * CFrame.Angles(0, 0, math.rad(90)))
		else
			-- Atomic V.S.A. Dropper Spire
			addP(model, "Base", Vector3.new(4.6, 1.2, 4.6), Color3.fromRGB(44, 54, 72), Enum.Material.Metal, nil, CFrame.new(0, -1.6, 0))
			addP(model, "Spire", Vector3.new(4.8, 1.8, 1.8), Color3.fromRGB(234, 238, 246), Enum.Material.Metal, Enum.PartType.Cylinder, CFrame.new(0, 0.6, 0) * CFrame.Angles(0, 0, math.rad(90)))
			addP(model, "Coil1", Vector3.new(0.38, 3.2, 3.2), primary, Enum.Material.Neon, Enum.PartType.Cylinder, CFrame.new(0, 0.2, 0) * CFrame.Angles(0, 0, math.rad(90)))
			addP(model, "Coil2", Vector3.new(0.38, 2.6, 2.6), Color3.fromRGB(248, 200, 72), Enum.Material.Neon, Enum.PartType.Cylinder, CFrame.new(0, 1.5, 0) * CFrame.Angles(0, 0, math.rad(90)))
			addP(model, "Orb", Vector3.new(1.5, 1.5, 1.5), Color3.fromRGB(95, 248, 255), Enum.Material.Neon, Enum.PartType.Ball, CFrame.new(0, 3.3, 0))
		end

	else
		-- Apollo-Glendale Chrome-and-Teal Rocket Miniature!
		addP(model, "Fuselage", Vector3.new(5.4, 1.85, 1.85), Color3.fromRGB(240, 244, 248), Enum.Material.Metal, Enum.PartType.Cylinder, CFrame.new(0, 0.6, 0) * CFrame.Angles(0, 0, math.rad(90)))
		addP(model, "TealBand", Vector3.new(1.0, 1.98, 1.98), Color3.fromRGB(36, 188, 178), Enum.Material.SmoothPlastic, Enum.PartType.Cylinder, CFrame.new(0, 1.4, 0) * CFrame.Angles(0, 0, math.rad(90)))
		addP(model, "GoldBand", Vector3.new(0.55, 1.95, 1.95), Color3.fromRGB(248, 195, 65), Enum.Material.Metal, Enum.PartType.Cylinder, CFrame.new(0, -0.5, 0) * CFrame.Angles(0, 0, math.rad(90)))
		addP(model, "Nose", Vector3.new(1.85, 2.0, 1.85), Color3.fromRGB(235, 76, 56), Enum.Material.SmoothPlastic, Enum.PartType.Ball, CFrame.new(0, 3.35, 0))
		addP(model, "Nozzle", Vector3.new(0.85, 1.35, 1.35), Color3.fromRGB(255, 165, 40), Enum.Material.Neon, Enum.PartType.Cylinder, CFrame.new(0, -2.0, 0) * CFrame.Angles(0, 0, math.rad(90)))
		for f = 0, 2 do
			local ang = math.rad(f * 120)
			addP(model, "Fin", Vector3.new(0.28, 2.0, 1.25), Color3.fromRGB(36, 152, 156), Enum.Material.SmoothPlastic, nil, CFrame.Angles(0, ang, 0) * CFrame.new(0, -1.2, 1.1))
		end
	end

	return model
end

return HangarPreviewBuilder
