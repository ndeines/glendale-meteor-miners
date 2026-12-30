-- AudioDirector.client.lua (StarterPlayerScripts/AudioDirector)
-- Option B: Curated Verdugo Space Agency (V.S.A.) Hybrid Audio Engine!
-- Features:
--   • 4-bus SoundGroup mixer with hardware-safe CompressorSoundEffect soft limiter
--   • Android-tablet-tuned EQ (warm midrange, zero harsh 4-8 kHz piercing)
--   • Zero-churn pooled 3D Terrain Attachment emitters (InverseTapered rolloff) + 2D UI pool
--   • Strict per-category cooldowns & 10-voice polyphony cap (no plow/blaster clipping!)
--   • Musical JPL pentatonic/Lydian telemetry arpeggios & Apollo "quindar" NPC radio chirps
--   • Optional Creator Store Music & Ambience players (MainGlendale / ActionEvent / SoCalAmbience)
--     with automatic crossfading, event ducking, and silent graceful fallback when blank!

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local ContentProvider = game:GetService("ContentProvider")

local SoundConfig = require(ReplicatedStorage:WaitForChild("SoundConfig"))
local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local VisualFX = Remotes:WaitForChild("VisualFX")
local BossAlert = Remotes:WaitForChild("BossAlert")
local WorldEvent = Remotes:WaitForChild("WorldEvent")
local NPCDialogue = Remotes:WaitForChild("NPCDialogue")

local player = Players.LocalPlayer
local playerScripts = player:WaitForChild("PlayerScripts")
local camera = workspace.CurrentCamera

-- Local BindableEvent so HUD & VehicleController can fire UI/Vehicle cues cleanly
local audioCue = playerScripts:FindFirstChild("VSAAudioCue")
if not audioCue then
	audioCue = Instance.new("BindableEvent")
	audioCue.Name = "VSAAudioCue"
	audioCue.Parent = playerScripts
end

-- =====================================================================
-- 1. 4-BUS SOUNDGROUP MIXER + SOFT LIMITER & TABLET-FRIENDLY EQ
-- =====================================================================
local function getOrCreateGroup(name, parent, volume)
	local sg = parent:FindFirstChild(name)
	if not sg then
		sg = Instance.new("SoundGroup")
		sg.Name = name
		sg.Parent = parent
	end
	sg.Volume = volume
	return sg
end

local masterBus   = getOrCreateGroup("VSAMasterBus",   SoundService, SoundConfig.BusVolumes.Master)
local musicBus    = getOrCreateGroup("VSAMusicBus",    masterBus,    SoundConfig.BusVolumes.Music)
local ambienceBus = getOrCreateGroup("VSAAmbienceBus", masterBus,    SoundConfig.BusVolumes.Ambience)
local sfxBus      = getOrCreateGroup("VSASFXBus",      masterBus,    SoundConfig.BusVolumes.SFX)
local uiBus       = getOrCreateGroup("VSAUIBus",       masterBus,    SoundConfig.BusVolumes.UI)

-- Soft limiter prevents co-op boss fights or multi-meteor plows from clipping Android tablet speakers
local limiter = masterBus:FindFirstChild("SoftLimiter") or Instance.new("CompressorSoundEffect")
limiter.Name = "SoftLimiter"
limiter.Threshold = -10
limiter.Ratio = 4
limiter.Attack = 0.01
limiter.Release = 0.15
limiter.GainMakeup = 0
limiter.Parent = masterBus

-- Warm midrange EQ keeps rapid drills/blasters gentle on small tablet speakers
local sfxEQ = sfxBus:FindFirstChild("TabletWarmEQ") or Instance.new("EqualizerSoundEffect")
sfxEQ.Name = "TabletWarmEQ"
sfxEQ.HighGain = -6
sfxEQ.MidGain = 1
sfxEQ.LowGain = -3
sfxEQ.Parent = sfxBus

local uiEQ = uiBus:FindFirstChild("UIWarmEQ") or Instance.new("EqualizerSoundEffect")
uiEQ.Name = "UIWarmEQ"
uiEQ.HighGain = -4
uiEQ.MidGain = 1
uiEQ.LowGain = -2
uiEQ.Parent = uiBus

-- =====================================================================
-- 2. USER AUDIO STATE (MUSIC: ON/LOW/OFF, SFX: ON/MUTE) & AUTO-DUCKING
-- =====================================================================
local musicMode = "ON"
local sfxEnabled = true
local duckFactor = 1.0
local duckToken = 0
local bossIsActive = false
local eventIsAction = false

local function getTargetMusicBusVolume()
	local modeMult = SoundConfig.MusicModeMultipliers[musicMode] or 1.0
	return SoundConfig.BusVolumes.Music * modeMult * duckFactor
end

local function getTargetAmbienceBusVolume()
	local modeMult = SoundConfig.MusicModeMultipliers[musicMode] or 1.0
	return SoundConfig.BusVolumes.Ambience * modeMult * (0.5 + 0.5 * duckFactor)
end

local function applyBusVolumes(tweenDur)
	local dur = tweenDur or 0.25
	local targetMusic = getTargetMusicBusVolume()
	local targetAmb = getTargetAmbienceBusVolume()
	local targetSfx = sfxEnabled and SoundConfig.BusVolumes.SFX or 0
	local targetUi  = sfxEnabled and SoundConfig.BusVolumes.UI  or 0
	if dur <= 0.01 then
		musicBus.Volume = targetMusic
		ambienceBus.Volume = targetAmb
		sfxBus.Volume = targetSfx
		uiBus.Volume = targetUi
	else
		local info = TweenInfo.new(dur, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
		TweenService:Create(musicBus, info, { Volume = targetMusic }):Play()
		TweenService:Create(ambienceBus, info, { Volume = targetAmb }):Play()
		TweenService:Create(sfxBus, info, { Volume = targetSfx }):Play()
		TweenService:Create(uiBus, info, { Volume = targetUi }):Play()
	end
end

local function duckMusic(factor, holdSeconds)
	duckToken += 1
	local myToken = duckToken
	duckFactor = math.clamp(factor, 0.2, 1.0)
	applyBusVolumes(0.22)
	task.delay(holdSeconds or 1.8, function()
		if duckToken == myToken then
			duckFactor = 1.0
			applyBusVolumes(0.65)
		end
	end)
end

-- =====================================================================
-- 3. VERIFIED ASSET RESOLUTION (ZERO SILENT FAILURES ON ANDROID/IOS)
-- =====================================================================
local resolvedIds = {
	TelemetryPing = "rbxasset://sounds/action_get_up.mp3",
	Click         = "rbxasset://sounds/action_get_up.mp3",
	Pop           = "rbxasset://sounds/action_jump.mp3",
	SplashPop     = "rbxasset://sounds/impact_water.mp3",
	ImpactThud    = "rbxasset://sounds/action_jump_land.mp3",
	HeavyBoom     = "rbxasset://sounds/action_jump_land.mp3",
	Whoosh        = "rbxasset://sounds/action_falling.ogg",
	EngineHum     = "rbxasset://sounds/action_falling.ogg",
}

local function probeSoundId(soundId)
	if type(soundId) ~= "string" or soundId == "" then
		return false
	end
	local s = Instance.new("Sound")
	s.SoundId = soundId
	s.Volume = 0
	s.Parent = SoundService
	local ok = pcall(function()
		ContentProvider:PreloadAsync({ s })
	end)
	local valid = ok and s.IsLoaded and s.TimeLength > 0.01
	s:Destroy()
	return valid
end

-- Pre-resolve built-in chains & optional CustomSFX asynchronously on startup
task.spawn(function()
	for key, candidates in pairs(SoundConfig.BuiltInChains) do
		for _, sid in ipairs(candidates) do
			if probeSoundId(sid) then
				resolvedIds[key] = sid
				break
			end
		end
	end
	for customKey, customId in pairs(SoundConfig.CustomSFX) do
		if type(customId) == "string" and customId ~= "" then
			if probeSoundId(customId) then
				resolvedIds["Custom_" .. customKey] = customId
			end
		end
	end
end)

local function getSoundId(chainKey, customKey)
	if customKey and resolvedIds["Custom_" .. customKey] then
		return resolvedIds["Custom_" .. customKey]
	end
	return resolvedIds[chainKey] or "rbxasset://sounds/action_get_up.mp3"
end

-- =====================================================================
-- 4. ZERO-CHURN POOLED 2D & 3D EMITTERS + COOLDOWN / POLYPHONY GUARD
-- =====================================================================
local POOL_3D_SIZE = SoundConfig.MaxConcurrentSFX or 10
local POOL_2D_SIZE = 8
local pool3D = {}
local pool2D = {}
local next3D = 1
local next2D = 1
local lastCategoryPlay = {}
local comboPopCount = 0
local lastPopTime = 0

local terrain = workspace:FindFirstChildOfClass("Terrain") or workspace

for i = 1, POOL_3D_SIZE do
	local att = Instance.new("Attachment")
	att.Name = "VSASfxEmitter_" .. i
	att.Parent = terrain

	local snd = Instance.new("Sound")
	snd.Name = "Voice"
	snd.SoundGroup = sfxBus
	snd.RollOffMode = Enum.RollOffMode.InverseTapered
	snd.RollOffMinDistance = 12
	snd.RollOffMaxDistance = 110
	snd.Parent = att

	pool3D[i] = { Attachment = att, Sound = snd, BusyUntil = 0 }
end

for i = 1, POOL_2D_SIZE do
	local snd = Instance.new("Sound")
	snd.Name = "VSAUiVoice_" .. i
	snd.SoundGroup = uiBus
	snd.Parent = SoundService
	pool2D[i] = { Sound = snd }
end

local function canPlayCategory(category, customCooldown)
	if not sfxEnabled then return false end
	local cd = customCooldown or SoundConfig.Cooldowns[category] or 0.08
	local now = os.clock()
	local prev = lastCategoryPlay[category] or 0
	if (now - prev) < cd then
		return false
	end
	lastCategoryPlay[category] = now
	return true
end

local function getListenerPosition()
	local char = player.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	if hrp then return hrp.Position end
	if camera then return camera.CFrame.Position end
	return Vector3.zero
end

local function play2D(soundId, volume, pitch, bus, startTime, stopAfter)
	if not sfxEnabled then return end
	local slot = pool2D[next2D]
	next2D = (next2D % POOL_2D_SIZE) + 1
	local snd = slot.Sound
	snd:Stop()
	snd.SoundGroup = bus or uiBus
	snd.SoundId = soundId
	snd.Volume = volume or 0.40
	snd.PlaybackSpeed = pitch or 1.0
	snd.TimePosition = startTime or 0
	snd:Play()
	if stopAfter and stopAfter > 0 then
		local capturedId = snd.SoundId
		task.delay(stopAfter, function()
			if snd.IsPlaying and snd.SoundId == capturedId then
				snd:Stop()
			end
		end)
	end
end

local function play3D(pos, soundId, volume, pitch, minDist, maxDist, stopAfter)
	if not sfxEnabled or not pos then return end
	local maxD = maxDist or 110
	local dist = (pos - getListenerPosition()).Magnitude
	if dist > maxD then
		return
	end

	-- Pick first idle emitter or round-robin cleanly
	local now = os.clock()
	local chosen = nil
	for i = 1, POOL_3D_SIZE do
		local idx = ((next3D + i - 2) % POOL_3D_SIZE) + 1
		if pool3D[idx].BusyUntil <= now then
			chosen = pool3D[idx]
			next3D = (idx % POOL_3D_SIZE) + 1
			break
		end
	end
	if not chosen then
		chosen = pool3D[next3D]
		next3D = (next3D % POOL_3D_SIZE) + 1
	end

	chosen.Attachment.WorldPosition = pos
	local snd = chosen.Sound
	snd:Stop()
	snd.SoundId = soundId
	snd.Volume = volume or 0.38
	snd.PlaybackSpeed = pitch or 1.0
	snd.RollOffMinDistance = minDist or 12
	snd.RollOffMaxDistance = maxD
	snd.TimePosition = 0
	snd:Play()
	chosen.BusyUntil = now + (stopAfter or 0.35)
	if stopAfter and stopAfter > 0 then
		local capturedId = snd.SoundId
		task.delay(stopAfter, function()
			if snd.IsPlaying and snd.SoundId == capturedId then
				snd:Stop()
			end
		end)
	end
end

-- Play a crisp multi-note musical telemetry sequence (pentatonic/Lydian V.S.A. scale!)
local function playArpeggio2D(notes, stepDelay, baseVol, chainKey, customKey, bus)
	if not sfxEnabled then return end
	local sid = getSoundId(chainKey or "TelemetryPing", customKey)
	task.spawn(function()
		for i, pitch in ipairs(notes) do
			if not sfxEnabled then break end
			local v = (baseVol or 0.42) * (0.92 + 0.08 * (i / #notes))
			play2D(sid, v, pitch, bus or uiBus, 0, 0.45)
			if i < #notes then
				task.wait(stepDelay or 0.075)
			end
		end
	end)
end

-- =====================================================================
-- 5. OPTIONAL CREATOR STORE MUSIC & AMBIENCE PLAYERS (OPTION B HYBRID)
-- =====================================================================
local musicMainPlayer = nil
local musicActionPlayer = nil
local ambiencePlayer = nil

local function createLoopPlayer(name, soundId, bus)
	if type(soundId) ~= "string" or soundId == "" then
		return nil
	end
	local s = Instance.new("Sound")
	s.Name = name
	s.SoundId = soundId
	s.Looped = true
	s.Volume = 0
	s.SoundGroup = bus
	s.Parent = SoundService
	local ok = pcall(function()
		ContentProvider:PreloadAsync({ s })
	end)
	if ok and s.IsLoaded and s.TimeLength > 0.5 then
		s:Play()
		return s
	end
	s:Destroy()
	return nil
end

local function updateMusicCrossfade()
	local useAction = (bossIsActive or eventIsAction) and (musicActionPlayer ~= nil)
	local info = TweenInfo.new(1.8, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
	if musicMainPlayer then
		TweenService:Create(musicMainPlayer, info, { Volume = useAction and 0 or 1.0 }):Play()
	end
	if musicActionPlayer then
		TweenService:Create(musicActionPlayer, info, { Volume = useAction and 1.0 or 0 }):Play()
	end
end

task.spawn(function()
	musicMainPlayer = createLoopPlayer("VSAMainMusic", SoundConfig.MusicTracks.MainGlendale, musicBus)
	musicActionPlayer = createLoopPlayer("VSAActionMusic", SoundConfig.MusicTracks.ActionEvent, musicBus)
	ambiencePlayer = createLoopPlayer("VSASoCalAmbience", SoundConfig.MusicTracks.SoCalAmbience, ambienceBus)
	if ambiencePlayer then
		TweenService:Create(ambiencePlayer, TweenInfo.new(2.0), { Volume = 1.0 }):Play()
	end
	updateMusicCrossfade()
end)

-- =====================================================================
-- 6. GAMEPLAY SOUND TRIGGERS (WIRED INTO EXISTING REMOTES & ATTRIBUTES)
-- =====================================================================
local N = SoundConfig.Notes

local function randJitter(spread)
	return (math.random() * 2 - 1) * (spread or 0.06)
end

-- A. VisualFX Handler (Mining, Shatters, Blasters, Monsters, Cash-Ins, Rebirth!)
VisualFX.OnClientEvent:Connect(function(kind, payload)
	if not sfxEnabled or type(payload) ~= "table" then return end
	local tag = payload.Sfx

	-- Explicitly ignore passive Bay Tower 4-second idle sparkles!
	if tag == "BaySparkle" then
		return
	end

	if kind == "MineSparks" then
		if tag == "MonsterHit" then
			if canPlayCategory("MonsterHit") then
				play3D(payload.Position, getSoundId("Pop"), 0.34, 0.92 + randJitter(0.08), 12, 105, 0.22)
			end
		elseif tag == "PlowHit" then
			if canPlayCategory("PlowHit") then
				local tier = payload.Tier or 1
				local p = math.clamp(0.95 - tier * 0.04 + randJitter(0.05), 0.62, 1.12)
				play3D(payload.Position, getSoundId("ImpactThud"), 0.36, p, 12, 95, 0.25)
			end
		else
			-- Drill mining hit
			if canPlayCategory("DrillHit") then
				local tier = payload.Tier or 1
				local p = math.clamp(1.12 - tier * 0.05 + randJitter(0.06), 0.72, 1.25)
				play3D(payload.Position, getSoundId("Click"), 0.34, p, 10, 95, 0.20)
			end
		end

	elseif kind == "MeteorBurst" then
		if tag == "SellPad" then
			if canPlayCategory("SellPad") then
				local notes = payload.HasBonus and { N.C5, N.E5, N.G5, N.C6 } or { N.C5, N.E5, N.G5 }
				playArpeggio2D(notes, 0.07, 0.46, "TelemetryPing", "CashRegister", uiBus)
			end
		elseif tag == "VaultCollect" then
			if canPlayCategory("VaultCollect") then
				playArpeggio2D({ N.D5, N.Fs5, N.A5 }, 0.07, 0.42, "TelemetryPing", "CashRegister", uiBus)
			end
		elseif tag == "Rebirth" then
			-- Handled cleanly once for everyone (including launcher) by kind == "RocketLaunch"!
			return
		elseif tag == "BossDefeat" then
			duckMusic(0.45, 3.0)
			play3D(payload.Position, getSoundId("HeavyBoom"), 0.48, 0.78, 25, 380, 1.2)
			playArpeggio2D({ N.C5, N.E5, N.G5, N.A5, N.C6 }, 0.10, 0.50, "TelemetryPing", nil, uiBus)
		elseif tag == "ProbePop" then
			if canPlayCategory("MonsterPop") then
				play3D(payload.Position, getSoundId("TelemetryPing"), 0.40, 0.68 + randJitter(0.05), 14, 130, 0.32)
			end
		elseif tag == "MonsterPop" then
			if canPlayCategory("MonsterPop") then
				local now = os.clock()
				if (now - lastPopTime) < 2.2 then
					comboPopCount = math.min(comboPopCount + 1, 6)
				else
					comboPopCount = 0
				end
				lastPopTime = now
				play3D(payload.Position, getSoundId("SplashPop"), 0.42, 1.04 + comboPopCount * 0.04, 12, 120, 0.35)
			end
		elseif tag == "PvpBounce" then
			if canPlayCategory("PvpBounce") then
				play3D(payload.Position, getSoundId("Pop"), 0.36, 1.24 + randJitter(0.08), 10, 75, 0.25)
			end
		elseif tag == "HydrantTreat" then
			play3D(payload.Position, getSoundId("Pop", "DogBark"), 0.40, 1.24 + randJitter(0.06), 14, 95, 0.30)
		else
			-- Meteor shatter!
			if canPlayCategory("MeteorShatter") then
				local tier = payload.Tier or 1
				local thudPitch = math.clamp(1.06 - tier * 0.05, 0.72, 1.10)
				play3D(payload.Position, getSoundId("ImpactThud"), 0.46, thudPitch, 14, 135, 0.35)
				task.delay(0.05, function()
					play3D(payload.Position, getSoundId("TelemetryPing"), 0.30, N.G5 + randJitter(0.05), 14, 135, 0.28)
				end)
			end
		end

	elseif kind == "BubbleVolley" then
		-- Trigger ONCE per volley (even on 5-orb Penta-Prism or Twin Rover Cannons!)
		local first = payload[1]
		local origin = first and first.Origin
		if origin then
			local dist = (origin - getListenerPosition()).Magnitude
			local isLocal = dist < 18
			local cat = isLocal and "BlasterLocal" or "BlasterRemote"
			if canPlayCategory(cat) then
				local vol = isLocal and 0.34 or 0.19
				local pitch = (isLocal and 1.16 or 1.06) + randJitter(0.08)
				play3D(origin, getSoundId("Pop", "BlasterZap"), vol, pitch, 12, 115, 0.22)
			end
		end

	elseif kind == "LaserBeam" then
		if tag == "ProbeBeam" and canPlayCategory("ProbeBeam") then
			play3D(payload.To or payload.EndPos or payload.From, getSoundId("TelemetryPing"), 0.34, 0.78, 22, 220, 0.40)
		end

	elseif kind == "ImpactRing" then
		if tag == "MeteorLand" and canPlayCategory("MeteorLand") then
			play3D(payload.Position, getSoundId("ImpactThud"), 0.28, 0.86 + randJitter(0.06), 16, 150, 0.32)
		end

	elseif kind == "RocketLaunch" then
		duckMusic(0.35, 4.2)
		play2D(getSoundId("Whoosh", "RocketLaunch"), 0.50, 0.62, sfxBus, 0, 2.6)
		task.delay(0.45, function()
			playArpeggio2D({ N.C5, N.E5, N.G5, N.A5, N.C6 }, 0.11, 0.52, "TelemetryPing", nil, uiBus)
		end)
	end
end)

-- B. Boss Alerts (Warm Retro-Synth Horn & Victory Fanfare — Never Scary!)
BossAlert.OnClientEvent:Connect(function(action, data)
	if action == "Spawned" then
		bossIsActive = true
		updateMusicCrossfade()
		duckMusic(0.50, 2.2)
		play2D(getSoundId("ImpactThud"), 0.44, 0.62, sfxBus, 0, 0.8)
		task.delay(0.14, function()
			playArpeggio2D({ N.G5, N.Fs5, N.D5 }, 0.11, 0.38, "TelemetryPing", nil, uiBus)
		end)
	elseif action == "Defeated" or action == "Retreated" then
		bossIsActive = false
		updateMusicCrossfade()
	end
end)

-- C. World Events (Star-Ore Shower Celesta Cascade & Alien Signal Jammer Retro Warble)
WorldEvent.OnClientEvent:Connect(function(kind, data)
	if kind == "Start" and type(data) == "table" then
		if data.Type == "AlienInvasion" then
			eventIsAction = true
			updateMusicCrossfade()
			duckMusic(0.45, 2.2)
			playArpeggio2D({ N.Fs5, N.D5, N.Fs5, N.C5 }, 0.11, 0.38, "TelemetryPing", nil, uiBus)
		else
			eventIsAction = false
			updateMusicCrossfade()
			duckMusic(0.55, 2.0)
			playArpeggio2D({ N.C5, N.D5, N.Fs5, N.G5, N.C6 }, 0.085, 0.42, "TelemetryPing", nil, uiBus)
		end
	elseif kind == "End" then
		eventIsAction = false
		updateMusicCrossfade()
		playArpeggio2D({ N.C5, N.E5, N.G5 }, 0.09, 0.34, "TelemetryPing", nil, uiBus)
	elseif kind == "BuffAlert" then
		if type(data) ~= "table" or data.Kind ~= "ZeroGQuake" then
			playArpeggio2D({ N.D5, N.G5, N.C6 }, 0.08, 0.34, "TelemetryPing", nil, uiBus)
		end
	end
end)

-- D. V.S.A. NPC Comms Apollo "Quindar" 2-Tone Radio Chirp!
NPCDialogue.OnClientEvent:Connect(function(data)
	if not canPlayCategory("NPCChirp") then return end
	local name = type(data) == "table" and tostring(data.Name or "") or ""
	local basePitch = 1.00
	if string.find(name, "Maya") then
		basePitch = 1.18
	elseif string.find(name, "Gus") then
		basePitch = 0.86
	end
	duckMusic(0.60, 1.6)
	playArpeggio2D({ basePitch * 1.12, basePitch * 1.42 }, 0.08, 0.36, "TelemetryPing", nil, uiBus)
end)

-- E. Astro-Pup Attach / Return (Zero-Bandwidth Attribute Listener!)
local prevDogs = player:GetAttribute("WalkingDogs") or 0
player:GetAttributeChangedSignal("WalkingDogs"):Connect(function()
	local cur = player:GetAttribute("WalkingDogs") or 0
	if cur > prevDogs and canPlayCategory("DogBark") then
		-- Playful happy double-chirp "arf-arf!" (or custom DogBark ID if configured!)
		playArpeggio2D({ 1.28 + randJitter(0.08), 1.46 + randJitter(0.08) }, 0.11, 0.38, "Pop", "DogBark", sfxBus)
	elseif cur < prevDogs and canPlayCategory("DogBark") then
		playArpeggio2D({ N.G5, N.E5 }, 0.09, 0.28, "TelemetryPing", nil, uiBus)
	end
	prevDogs = cur
end)

-- F. Zero-G Moon-Jump Quake Springy Cue!
workspace:GetAttributeChangedSignal("ZeroGQuakeActive"):Connect(function()
	if workspace:GetAttribute("ZeroGQuakeActive") == true then
		playArpeggio2D({ 0.85, 1.18, 1.52 }, 0.09, 0.40, "Pop", nil, sfxBus)
	end
end)

-- =====================================================================
-- 7. LOCAL UI & VEHICLE CUES + SMOOTH SPEED-MAPPED VEHICLE ENGINE HUM
-- =====================================================================
audioCue.Event:Connect(function(kind, arg)
	if kind == "SetMusicMode" then
		if SoundConfig.MusicModeMultipliers[arg] ~= nil then
			musicMode = arg
			applyBusVolumes(0.20)
		end
	elseif kind == "SetSfxEnabled" then
		sfxEnabled = (arg == true)
		applyBusVolumes(0.15)
	elseif kind == "UIClick" then
		if canPlayCategory("UIClick") then
			play2D(getSoundId("Click"), 0.30, 1.18 + randJitter(0.04), uiBus, 0, 0.14)
		end
	elseif kind == "BuySuccess" then
		playArpeggio2D({ N.D5, N.G5 }, 0.075, 0.42, "TelemetryPing", nil, uiBus)
	elseif kind == "WarnBop" then
		if canPlayCategory("UIWarn") then
			playArpeggio2D({ 0.84, 0.70 }, 0.09, 0.32, "Click", nil, uiBus)
		end
	elseif kind == "TurboBoost" then
		if canPlayCategory("TurboBoost") then
			play2D(getSoundId("Whoosh"), 0.38, 1.28, sfxBus, 0, 0.85)
			play2D(getSoundId("TelemetryPing"), 0.24, N.A5, uiBus, 0, 0.28)
		end
	elseif kind == "SkyJump" then
		if canPlayCategory("SkyJump") then
			play2D(getSoundId("Whoosh", "RocketLaunch"), 0.44, 1.05, sfxBus, 0, 1.35)
			playArpeggio2D({ N.C5, N.Fs5, N.C6 }, 0.09, 0.34, "TelemetryPing", nil, uiBus)
		end
	elseif kind == "TeleportHQ" then
		if canPlayCategory("TeleportHQ") then
			play2D(getSoundId("Whoosh"), 0.30, 1.45, sfxBus, 0, 0.55)
			playArpeggio2D({ N.C5, N.G5 }, 0.07, 0.32, "TelemetryPing", nil, uiBus)
		end
	end
end)

-- Gentle speed-mapped vehicle engine hum (local driver/passenger only; silent on foot!)
local engineSound = Instance.new("Sound")
engineSound.Name = "VSAVehicleEngineHum"
engineSound.SoundGroup = sfxBus
engineSound.Looped = true
engineSound.Volume = 0
engineSound.PlaybackSpeed = 0.65
engineSound.Parent = SoundService

local engineEQ = Instance.new("EqualizerSoundEffect")
engineEQ.HighGain = -14
engineEQ.MidGain = -4
engineEQ.LowGain = 2
engineEQ.Parent = engineSound

local currentChassis = nil
local currentSeatClass = "Quad"
local engineActive = false

local function bindCharacter(char)
	local hum = char:WaitForChild("Humanoid", 10)
	if not hum then return end
	hum.Seated:Connect(function(active, seatPart)
		if active and seatPart and seatPart.Parent and seatPart.Parent:FindFirstChild("Chassis") then
			currentChassis = seatPart.Parent:FindFirstChild("Chassis")
			currentSeatClass = seatPart.Parent:GetAttribute("VehicleClass") or "Quad"
			engineActive = true
			if engineSound.SoundId == "" then
				engineSound.SoundId = getSoundId("EngineHum")
			end
			if not engineSound.IsPlaying then
				engineSound:Play()
			end
		else
			engineActive = false
			currentChassis = nil
		end
	end)
end

if player.Character then
	task.spawn(bindCharacter, player.Character)
end
player.CharacterAdded:Connect(bindCharacter)

local classBasePitch = {
	Quad = 0.78,
	Truck = 0.62,
	Excavator = 0.52,
	Monster = 0.56,
	HoverRig = 0.92,
}

RunService.Heartbeat:Connect(function(dt)
	if engineActive and currentChassis and currentChassis.Parent and sfxEnabled then
		local speed = currentChassis.AssemblyLinearVelocity.Magnitude
		local ratio = math.clamp(speed / 120, 0, 1)
		local baseP = classBasePitch[currentSeatClass] or 0.70
		local targetPitch = baseP + ratio * 0.45
		local targetVol = 0.09 + ratio * 0.14
		engineSound.PlaybackSpeed += (targetPitch - engineSound.PlaybackSpeed) * math.min(1, dt * 8)
		engineSound.Volume += (targetVol - engineSound.Volume) * math.min(1, dt * 8)
	else
		if engineSound.Volume > 0.005 then
			engineSound.Volume += (0 - engineSound.Volume) * math.min(1, dt * 10)
		elseif engineSound.IsPlaying then
			engineSound.Volume = 0
			engineSound:Stop()
		end
	end
end)

applyBusVolumes(0)
