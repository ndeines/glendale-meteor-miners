-- SoundConfig.lua (ReplicatedStorage/SoundConfig)
-- Option B: Curated Verdugo Space Agency (V.S.A.) Hybrid Audio Configuration!
--
-- HOW TO ADD YOUR FAVORITE 1960s SPACE-AGE MUSIC (2 minutes on tablet or PC):
--   1. Open Roblox Creator Hub / Studio Toolbox -> Creator Store -> Audio.
--   2. Filter Creator = "Roblox" or "APM Music" (free & pre-cleared for all games!).
--   3. Search keywords:
--        - MainGlendale:  "Space Age Lounge", "Retro Futurism", "Mid Century", "Bossa Lounge"
--        - ActionEvent:   "Retro Sci Fi Action", "Spy Groove", "Space Adventure"
--        - SoCalAmbience: "California Wind", "Park Birds", "Mountain Breeze"
--   4. Paste the asset ID below (e.g. "rbxassetid://1234567890") and push!
--   Any blank slot gracefully stays silent / uses built-in V.S.A. musical chimes with zero errors.

local SoundConfig = {}

-- Optional Roblox Official / APM Music Creator Store tracks (leave "" for clean silent/stinger mode)
SoundConfig.MusicTracks = {
	MainGlendale  = "", -- Warm 1960s Space-Age Lounge / Googie Groove
	ActionEvent   = "", -- Playful retro-spy action pulse during Boss or Alien Signal Jammer
	SoCalAmbience = "", -- Gentle golden-hour breeze & hillside birds
}

-- Optional Custom SFX overrides (leave "" to use built-in DSP-sculpted V.S.A. sounds)
SoundConfig.CustomSFX = {
	DogBark      = "",
	CashRegister = "",
	BlasterZap   = "",
	RocketLaunch = "",
}

-- 4-Bus Mix Levels (Anti-Overwhelm Tablet Balance — Music stays behind co-op conversation!)
SoundConfig.BusVolumes = {
	Master   = 1.00,
	Music    = 0.22,
	Ambience = 0.16,
	SFX      = 0.55,
	UI       = 0.42,
}

-- Music toggle modes cycled by the 1-tap HUD pill (ON -> LOW -> OFF)
SoundConfig.MusicModeMultipliers = {
	ON  = 1.0,
	LOW = 0.45,
	OFF = 0.0,
}

-- Hard polyphony cap so rapid vehicle plows / co-op boss fights never clip tablet speakers
SoundConfig.MaxConcurrentSFX = 10

-- Pentatonic / Lydian JPL Space-Age pitch ratios (C, D, E, F#, G, A, High C)
SoundConfig.Notes = {
	C4  = 0.891,
	C5  = 1.000,
	D5  = 1.122,
	E5  = 1.260,
	Fs5 = 1.414, -- Lydian #4: classic 1960s sci-fi wonder!
	G5  = 1.498,
	A5  = 1.682,
	C6  = 2.000,
}

-- Built-in client-bundled sound candidate chains (first valid TimeLength > 0 wins!)
-- Guaranteed zero Audio Privacy permission failures on PC, iOS, and Android tablets!
SoundConfig.BuiltInChains = {
	TelemetryPing = {
		"rbxasset://sounds/electronicpingshort.wav",
		"rbxasset://sounds/action_get_up.mp3",
		"rbxasset://sounds/action_jump.mp3",
	},
	Click = {
		"rbxasset://sounds/button.mp3",
		"rbxasset://sounds/action_get_up.mp3",
		"rbxasset://sounds/action_jump.mp3",
	},
	Pop = {
		"rbxasset://sounds/action_jump.mp3",
		"rbxasset://sounds/action_get_up.mp3",
	},
	SplashPop = {
		"rbxasset://sounds/impact_water.mp3",
		"rbxasset://sounds/action_jump.mp3",
	},
	ImpactThud = {
		"rbxasset://sounds/action_jump_land.mp3",
		"rbxasset://sounds/collide.mp3",
		"rbxasset://sounds/action_get_up.mp3",
	},
	HeavyBoom = {
		"rbxasset://sounds/impact_explosion_03.mp3",
		"rbxasset://sounds/action_jump_land.mp3",
	},
	Whoosh = {
		"rbxasset://sounds/action_falling.ogg",
		"rbxasset://sounds/action_falling.mp3",
		"rbxasset://sounds/action_jump.mp3",
	},
	EngineHum = {
		"rbxasset://sounds/action_falling.ogg",
		"rbxasset://sounds/action_falling.mp3",
	},
}

-- Per-category cooldowns (seconds) to prevent audio spam & tablet speaker clipping
SoundConfig.Cooldowns = {
	DrillHit      = 0.10,
	PlowHit       = 0.14,
	MeteorShatter = 0.15,
	MeteorLand    = 0.45,
	BlasterLocal  = 0.11,
	BlasterRemote = 0.16,
	MonsterHit    = 0.09,
	MonsterPop    = 0.12,
	ProbeBeam     = 0.35,
	SellPad       = 0.40,
	VaultCollect  = 0.40,
	UIClick       = 0.06,
	UIWarn        = 0.75,
	TurboBoost    = 1.20,
	SkyJump       = 2.80,
	DogBark       = 0.50,
	NPCChirp      = 0.55,
	PvpBounce     = 0.25,
	TeleportHQ    = 0.90,
}

return SoundConfig
