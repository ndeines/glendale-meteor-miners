-- GameConfig.lua (ReplicatedStorage/GameConfig)
-- Central configuration for Glendale Meteor Miners!
-- 20 Vehicles (with Cargo Capacity), 20 Backpacks, 20 Drills, 20 Blasters, 6 Leashes.

local GameConfig = {}

GameConfig.StartingCash = 0
GameConfig.BossIntervalSeconds = 95
GameConfig.MaxActiveMeteors = 46
GameConfig.MaxActiveMonsters = 16
GameConfig.MaxDogsPerPlayerHardCap = 8 -- Performance guardrail for multiplayer servers

-- Glendale neighborhood zones (X: West=-600 to East=+600, Z: North=-450 to South=+450)
GameConfig.Zones = {
	{
		Id = "Keppel",
		Name = "Mark Keppel Campus",
		MinX = -590, MaxX = -385,
		MinZ = -180, MaxZ = 180,
		Tier = 1,
		Color = Color3.fromRGB(70, 205, 255),
	},
	{
		Id = "HQ",
		Name = "Brand Blvd HQ Plaza",
		MinX = -150, MaxX = 150,
		MinZ = -70, MaxZ = 165,
		Tier = 0,
		Color = Color3.fromRGB(255, 215, 70),
	},
	{
		Id = "Nibley",
		Name = "Nibley Park",
		MinX = 370, MaxX = 585,
		MinZ = -230, MaxZ = 110,
		Tier = 3,
		Color = Color3.fromRGB(255, 200, 50),
	},
	{
		Id = "Verdugo",
		Name = "Verdugo Foothills",
		MinX = -570, MaxX = 570,
		MinZ = -435, MaxZ = -275,
		Tier = 4,
		Color = Color3.fromRGB(220, 95, 255),
	},
	{
		Id = "Neighborhood",
		Name = "Mountain St & Rossmoyne",
		MinX = -580, MaxX = 580,
		MinZ = -270, MaxZ = 420,
		Tier = 2,
		Color = Color3.fromRGB(175, 120, 255),
	},
}

-- 4 Tiers of Meteors across Glendale:
-- Each hit chips off Meteor Pieces, and cracking the core drops a big bonus burst of pieces!
-- Pieces must be brought back to Brand Blvd HQ Sell Pad to turn into Dollars ($)!
GameConfig.MeteorTiers = {
	[1] = {
		Name = "Stardust Meteor",
		MaxHealth = 60,
		PieceValue = 8,     -- $8 per Stardust piece
		HitPieces = 1,      -- Pieces collected per hit
		BreakPieces = 5,    -- Bonus pieces when meteor shatters
		Size = 6.5,
		RockColor = Color3.fromRGB(68, 74, 92),
		GlowColor = Color3.fromRGB(60, 215, 255),
	},
	[2] = {
		Name = "Nebula Crystal Meteor",
		MaxHealth = 180,
		PieceValue = 20,    -- $20 per Nebula piece
		HitPieces = 2,
		BreakPieces = 8,
		Size = 8.5,
		RockColor = Color3.fromRGB(62, 54, 82),
		GlowColor = Color3.fromRGB(190, 95, 255),
	},
	[3] = {
		Name = "Solar Gold Meteor",
		MaxHealth = 480,
		PieceValue = 50,    -- $50 per Solar piece
		HitPieces = 3,
		BreakPieces = 12,
		Size = 11.0,
		RockColor = Color3.fromRGB(85, 65, 50),
		GlowColor = Color3.fromRGB(255, 205, 55),
	},
	[4] = {
		Name = "Verdugo Cosmic Mega-Meteor",
		MaxHealth = 1200,
		PieceValue = 135,   -- $135 per Cosmic piece!
		HitPieces = 5,
		BreakPieces = 18,
		Size = 14.0,
		RockColor = Color3.fromRGB(48, 36, 68),
		GlowColor = Color3.fromRGB(255, 85, 215),
	},
}

-- 20 UPGRADABLE BACKPACKS (steady storage progression from 10 pieces -> 1,500 pieces!)
GameConfig.Backpacks = {
	{ Id = 1,  Name = "Starter Daypack",        Cost = 0,      Capacity = 10,   Scale = 0.85, Color = Color3.fromRGB(70, 155, 235),  Accent = Color3.fromRGB(240, 245, 255), Desc = "Holds 10 meteor pieces. Sell at HQ!" },
	{ Id = 2,  Name = "Schoolbook Satchel",     Cost = 60,     Capacity = 18,   Scale = 0.92, Color = Color3.fromRGB(235, 95, 70),   Accent = Color3.fromRGB(255, 220, 80),  Desc = "Roomy Keppel canvas pack." },
	{ Id = 3,  Name = "Scout Trail Pack",       Cost = 140,    Capacity = 28,   Scale = 0.98, Color = Color3.fromRGB(65, 190, 110),  Accent = Color3.fromRGB(230, 205, 125), Desc = "Reinforced stitching for rocky hauls." },
	{ Id = 4,  Name = "Miner's Canvas Duffel",  Cost = 260,    Capacity = 42,   Scale = 1.04, Color = Color3.fromRGB(235, 165, 45),  Accent = Color3.fromRGB(55, 62, 74),    Desc = "Heavy straps built for Nebula shards." },
	{ Id = 5,  Name = "Steel-Frame Rucksack",   Cost = 450,    Capacity = 60,   Scale = 1.10, Color = Color3.fromRGB(115, 130, 152), Accent = Color3.fromRGB(70, 220, 255),  Desc = "Internal metal frame carries more rock!" },
	{ Id = 6,  Name = "Quarry Cargo Pack",      Cost = 750,    Capacity = 85,   Scale = 1.15, Color = Color3.fromRGB(240, 195, 40),  Accent = Color3.fromRGB(48, 52, 60),    Desc = "Industrial double-pocket rock sack." },
	{ Id = 7,  Name = "Cobalt Ore-Canister",    Cost = 1200,   Capacity = 115,  Scale = 1.20, Color = Color3.fromRGB(55, 125, 245),  Accent = Color3.fromRGB(125, 235, 255), Desc = "Pressurized crystal storage cylinder." },
	{ Id = 8,  Name = "Emerald Vault-Pack",     Cost = 1850,   Capacity = 155,  Scale = 1.24, Color = Color3.fromRGB(42, 195, 130),  Accent = Color3.fromRGB(160, 255, 185), Desc = "Auto-stacks crystal shards neatly." },
	{ Id = 9,  Name = "Crimson Crater-Tank",    Cost = 2750,   Capacity = 205,  Scale = 1.28, Color = Color3.fromRGB(220, 58, 72),   Accent = Color3.fromRGB(255, 185, 70),  Desc = "Heat-shielded twin-tank backpack." },
	{ Id = 10, Name = "Rossmoyne Mega-Crate",   Cost = 4000,   Capacity = 265,  Scale = 1.32, Color = Color3.fromRGB(160, 82, 235),  Accent = Color3.fromRGB(230, 185, 255), Desc = "Big glowing collector pod for long runs." },
	{ Id = 11, Name = "Titanium Hopper-Pack",   Cost = 5800,   Capacity = 340,  Scale = 1.36, Color = Color3.fromRGB(195, 210, 230), Accent = Color3.fromRGB(65, 215, 255),  Desc = "Lightweight aerospace alloy storage." },
	{ Id = 12, Name = "Solaris Twin-Silo",      Cost = 8200,   Capacity = 430,  Scale = 1.40, Color = Color3.fromRGB(250, 185, 40),  Accent = Color3.fromRGB(255, 245, 175), Desc = "Dual golden silos for Nibley Park hauls!" },
	{ Id = 13, Name = "Plasma Compressor-Bag",  Cost = 11500,  Capacity = 540,  Scale = 1.44, Color = Color3.fromRGB(50, 230, 200),  Accent = Color3.fromRGB(20, 40, 56),    Desc = "Shrinks meteor chunks using plasma fields." },
	{ Id = 14, Name = "Obsidian Deep-Vault",    Cost = 16000,  Capacity = 670,  Scale = 1.48, Color = Color3.fromRGB(36, 32, 48),    Accent = Color3.fromRGB(255, 80, 120),  Desc = "Armored dark-crystal containment unit." },
	{ Id = 15, Name = "Nebula Rift-Pack",       Cost = 22500,  Capacity = 820,  Scale = 1.52, Color = Color3.fromRGB(195, 70, 255),  Accent = Color3.fromRGB(95, 235, 255),  Desc = "Pocket-dimension crystal storage!" },
	{ Id = 16, Name = "Quantum Cube-Carrier",   Cost = 31500,  Capacity = 1000, Scale = 1.56, Color = Color3.fromRGB(70, 225, 255),  Accent = Color3.fromRGB(255, 255, 255), Desc = "Holds a full 1,000 meteor pieces!" },
	{ Id = 17, Name = "Starforge Reactor-Pack", Cost = 44000,  Capacity = 1250, Scale = 1.60, Color = Color3.fromRGB(255, 110, 50),  Accent = Color3.fromRGB(255, 230, 80),  Desc = "Superheated gravity-storage core." },
	{ Id = 18, Name = "Hyper-Void Singularity", Cost = 62000,  Capacity = 1600, Scale = 1.64, Color = Color3.fromRGB(115, 45, 235),  Accent = Color3.fromRGB(255, 90, 230),  Desc = "Compresses whole boulders effortlessly." },
	{ Id = 19, Name = "Supernova Star-Vault",   Cost = 88000,  Capacity = 2100, Scale = 1.68, Color = Color3.fromRGB(255, 210, 55),  Accent = Color3.fromRGB(95, 240, 255),  Desc = "Radiant cosmic mega-vault." },
	{ Id = 20, Name = "Infinity Galaxy Pack",   Cost = 125000, Capacity = 3000, Scale = 1.72, Color = Color3.fromRGB(28, 30, 48),    Accent = Color3.fromRGB(80, 255, 230),  Desc = "Ultimate Tier-20 3,000-piece backpack!" },
}

-- 20 UPGRADABLE MINING DRILLS
GameConfig.Drills = {
	{ Id = 1,  Name = "Astro Pickaxe",          Cost = 0,      Damage = 25,   Cooldown = 0.36, Range = 18, Style = 1, Color = Color3.fromRGB(70, 210, 255),  Desc = "Starter crystal mining pickaxe." },
	{ Id = 2,  Name = "Copper Rock-Chipper",    Cost = 85,     Damage = 38,   Cooldown = 0.34, Range = 18, Style = 1, Color = Color3.fromRGB(235, 145, 75),  Desc = "Faster swings on Keppel Stardust." },
	{ Id = 3,  Name = "Emerald Shard-Pick",     Cost = 190,    Damage = 55,   Cooldown = 0.32, Range = 19, Style = 1, Color = Color3.fromRGB(75, 235, 130),  Desc = "Sharp crystal edge for steady mining." },
	{ Id = 4,  Name = "Cobalt Spike-Hammer",    Cost = 350,    Damage = 78,   Cooldown = 0.31, Range = 19, Style = 1, Color = Color3.fromRGB(65, 135, 255),  Desc = "Heavy impact head cracks tough shells." },
	{ Id = 5,  Name = "Plasma Rotary Drill",    Cost = 600,    Damage = 110,  Cooldown = 0.29, Range = 20, Style = 2, Color = Color3.fromRGB(115, 255, 120), Desc = "Motorized spinning plasma bit!" },
	{ Id = 6,  Name = "Amber Auger Drill",      Cost = 950,    Damage = 150,  Cooldown = 0.28, Range = 20, Style = 2, Color = Color3.fromRGB(255, 185, 45),  Desc = "Tears right through Nebula meteors." },
	{ Id = 7,  Name = "Crimson Core-Borer",     Cost = 1450,   Damage = 205,  Cooldown = 0.27, Range = 21, Style = 2, Color = Color3.fromRGB(255, 80, 95),   Desc = "Superheated ruby drill tip." },
	{ Id = 8,  Name = "Cryo Frost-Auger",       Cost = 2100,   Damage = 275,  Cooldown = 0.26, Range = 21, Style = 2, Color = Color3.fromRGB(130, 240, 255), Desc = "Freezes and shatters meteor rock." },
	{ Id = 9,  Name = "Volt Jackhammer",        Cost = 3000,   Damage = 365,  Cooldown = 0.25, Range = 22, Style = 3, Color = Color3.fromRGB(255, 245, 75),  Desc = "Electric twin-piston rock breaker!" },
	{ Id = 10, Name = "Hyper Laser Hammer",     Cost = 4300,   Damage = 480,  Cooldown = 0.24, Range = 22, Style = 3, Color = Color3.fromRGB(255, 130, 45),  Desc = "Slices cleanly into Nibley Solar cores." },
	{ Id = 11, Name = "Obsidian Quarry-Ripper", Cost = 6100,   Damage = 620,  Cooldown = 0.23, Range = 23, Style = 3, Color = Color3.fromRGB(165, 95, 255),  Desc = "Forged from dark crater shards." },
	{ Id = 12, Name = "Titanium Pulse-Drill",   Cost = 8500,   Damage = 800,  Cooldown = 0.22, Range = 23, Style = 3, Color = Color3.fromRGB(210, 225, 245), Desc = "Industrial Glendale quarry tech." },
	{ Id = 13, Name = "Magma Thermal-Lance",    Cost = 12000,  Damage = 1040, Cooldown = 0.21, Range = 24, Style = 4, Color = Color3.fromRGB(255, 95, 35),   Desc = "Melts Verdugo boulders on contact!" },
	{ Id = 14, Name = "Nebula Saw-Blade",       Cost = 16800,  Damage = 1340, Cooldown = 0.20, Range = 24, Style = 4, Color = Color3.fromRGB(220, 75, 255),  Desc = "Twin glowing cosmic saw rings." },
	{ Id = 15, Name = "Quantum Phase-Breaker",  Cost = 23500,  Damage = 1720, Cooldown = 0.19, Range = 25, Style = 4, Color = Color3.fromRGB(60, 255, 210),  Desc = "Vibrates meteors apart instantly." },
	{ Id = 16, Name = "Solaris Beam-Excavator", Cost = 33000,  Damage = 2200, Cooldown = 0.18, Range = 25, Style = 4, Color = Color3.fromRGB(255, 215, 50),  Desc = "Harnessed sun-beam mining wand." },
	{ Id = 17, Name = "Void Rift-Cleaver",      Cost = 46000,  Damage = 2850, Cooldown = 0.18, Range = 26, Style = 5, Color = Color3.fromRGB(145, 55, 255),  Desc = "Opens mini-rifts inside space rock." },
	{ Id = 18, Name = "Starforge Mega-Drill",   Cost = 64000,  Damage = 3650, Cooldown = 0.17, Range = 27, Style = 5, Color = Color3.fromRGB(255, 90, 185),  Desc = "Triple-core legendary star miner." },
	{ Id = 19, Name = "Supernova Core-Crusher", Cost = 90000,  Damage = 4700, Cooldown = 0.16, Range = 28, Style = 5, Color = Color3.fromRGB(85, 235, 255),  Desc = "Shatters giant meteors in a flash!" },
	{ Id = 20, Name = "Galaxy World-Cracker",   Cost = 130000, Damage = 6200, Cooldown = 0.15, Range = 30, Style = 5, Color = Color3.fromRGB(255, 230, 90),  Desc = "Ultimate Tier-20 cosmic mining legend!" },
}

-- 20 UPGRADABLE PLAYFUL NON-VIOLENT BLASTERS
GameConfig.Blasters = {
	{ Id = 1,  Name = "Bubble Star-Popper",     Cost = 0,      Damage = 30,   Cooldown = 0.35, Speed = 150, Projectiles = 1, SplashRadius = 0,  Style = 1, Color = Color3.fromRGB(65, 225, 255),  Desc = "Playful glowing energy bubbles!" },
	{ Id = 2,  Name = "Citrus Fizz-Launcher",   Cost = 100,    Damage = 44,   Cooldown = 0.33, Speed = 155, Projectiles = 1, SplashRadius = 0,  Style = 1, Color = Color3.fromRGB(255, 195, 55),  Desc = "Snappy orange star-bolts." },
	{ Id = 3,  Name = "Twin Spark-Blaster",     Cost = 220,    Damage = 34,   Cooldown = 0.34, Speed = 160, Projectiles = 2, SplashRadius = 0,  Style = 1, Color = Color3.fromRGB(95, 255, 140),  Desc = "Fires 2 bouncy plasma orbs at once!" },
	{ Id = 4,  Name = "Frost Pop-Blaster",      Cost = 400,    Damage = 75,   Cooldown = 0.31, Speed = 165, Projectiles = 1, SplashRadius = 4,  Style = 1, Color = Color3.fromRGB(130, 235, 255), Desc = "Chilly star-orb with mini pop splash." },
	{ Id = 5,  Name = "Triple Slime-Zapper",    Cost = 680,    Damage = 42,   Cooldown = 0.33, Speed = 168, Projectiles = 3, SplashRadius = 0,  Style = 2, Color = Color3.fromRGB(120, 255, 95),  Desc = "Wide 3-orb scatter for groups!" },
	{ Id = 6,  Name = "Crimson Comet-Slinger",  Cost = 1050,   Damage = 130,  Cooldown = 0.29, Speed = 175, Projectiles = 1, SplashRadius = 6,  Style = 2, Color = Color3.fromRGB(255, 85, 105),  Desc = "Fast fiery comet ball." },
	{ Id = 7,  Name = "Prism Tri-Beam",         Cost = 1600,   Damage = 64,   Cooldown = 0.30, Speed = 178, Projectiles = 3, SplashRadius = 4,  Style = 2, Color = Color3.fromRGB(215, 105, 255), Desc = "3 sparkling crystal bolts!" },
	{ Id = 8,  Name = "Thunder Pulse-Launcher", Cost = 2350,   Damage = 220,  Cooldown = 0.27, Speed = 185, Projectiles = 1, SplashRadius = 8,  Style = 2, Color = Color3.fromRGB(255, 245, 70),  Desc = "High-voltage shockwave sphere." },
	{ Id = 9,  Name = "Solar Burst-Cannon",     Cost = 3400,   Damage = 155,  Cooldown = 0.28, Speed = 188, Projectiles = 2, SplashRadius = 8,  Style = 3, Color = Color3.fromRGB(255, 165, 40),  Desc = "Twin solar orbs that pop wide!" },
	{ Id = 10, Name = "Quad Nebula-Scatter",    Cost = 4800,   Damage = 105,  Cooldown = 0.30, Speed = 185, Projectiles = 4, SplashRadius = 5,  Style = 3, Color = Color3.fromRGB(185, 85, 255),  Desc = "4-way neon wave launcher." },
	{ Id = 11, Name = "Plasma Nova-Mortar",     Cost = 6800,   Damage = 440,  Cooldown = 0.28, Speed = 180, Projectiles = 1, SplashRadius = 13, Style = 3, Color = Color3.fromRGB(60, 255, 220),  Desc = "Big splashing energy ring!" },
	{ Id = 12, Name = "Twin Comet-Blaster",     Cost = 9500,   Damage = 290,  Cooldown = 0.25, Speed = 195, Projectiles = 2, SplashRadius = 9,  Style = 3, Color = Color3.fromRGB(255, 105, 60),  Desc = "Rapid-fire double comet cannon." },
	{ Id = 13, Name = "Hyper Star-Shredder",    Cost = 13500,  Damage = 240,  Cooldown = 0.23, Speed = 200, Projectiles = 3, SplashRadius = 8,  Style = 4, Color = Color3.fromRGB(90, 215, 255),  Desc = "Fast triple-bolt monster stopper!" },
	{ Id = 14, Name = "Void Vortex-Launcher",   Cost = 18800,  Damage = 880,  Cooldown = 0.26, Speed = 190, Projectiles = 1, SplashRadius = 16, Style = 4, Color = Color3.fromRGB(150, 60, 255),  Desc = "Huge dark-violet gravity pop!" },
	{ Id = 15, Name = "Meteor Storm-Slinger",   Cost = 26000,  Damage = 320,  Cooldown = 0.24, Speed = 200, Projectiles = 4, SplashRadius = 9,  Style = 4, Color = Color3.fromRGB(255, 185, 50),  Desc = "Fires 4 mini-meteors every shot." },
	{ Id = 16, Name = "Supernova Twin-Cannon",  Cost = 36500,  Damage = 780,  Cooldown = 0.23, Speed = 205, Projectiles = 2, SplashRadius = 14, Style = 4, Color = Color3.fromRGB(255, 80, 220),  Desc = "Built to melt the Dread Titan!" },
	{ Id = 17, Name = "Penta-Prism Blaster",    Cost = 51000,  Damage = 440,  Cooldown = 0.24, Speed = 210, Projectiles = 5, SplashRadius = 9,  Style = 5, Color = Color3.fromRGB(80, 255, 190),  Desc = "5-orb rainbow fan blast!" },
	{ Id = 18, Name = "Astral Flare-Bazooka",   Cost = 72000,  Damage = 2250, Cooldown = 0.25, Speed = 215, Projectiles = 1, SplashRadius = 20, Style = 5, Color = Color3.fromRGB(255, 215, 65),  Desc = "Massive sun-flare shockwave orb!" },
	{ Id = 19, Name = "Cosmic Overdrive-Tri",   Cost = 100000, Damage = 1150, Cooldown = 0.21, Speed = 220, Projectiles = 3, SplashRadius = 15, Style = 5, Color = Color3.fromRGB(95, 235, 255),  Desc = "Triple overdrive star-orbs." },
	{ Id = 20, Name = "Singularity Star-Cannon",Cost = 145000, Damage = 1850, Cooldown = 0.20, Speed = 230, Projectiles = 3, SplashRadius = 20, Style = 5, Color = Color3.fromRGB(255, 95, 240),  Desc = "Ultimate Tier-20 Boss obliterator!" },
}

-- 20 BIGGER & BETTER DRIVABLE VEHICLES (each adds massive extra StorageCapacity while driving!)
GameConfig.Vehicles = {
	-- Class 1: Light Quads & Buggies (1 seat)
	{ Id = 1,  Class = "Quad",      Name = "Astro Quad Rover",       Cost = 120,    StorageCapacity = 30,   MaxSpeed = 54,  BoostSpeed = 72,  TurnSpeed = 2.7, MineDamage = 40,   MineRadius = 11, BlasterDamage = 35,   Scale = 0.95, Seats = 1, BodyColor = Color3.fromRGB(230, 62, 55),  AccentColor = Color3.fromRGB(255, 215, 65),  BlasterColor = Color3.fromRGB(70, 225, 255),  Desc = "Zippy 4-wheeler with a 30-piece cargo rack!" },
	{ Id = 2,  Class = "Quad",      Name = "Canyon Trail-Trike",     Cost = 260,    StorageCapacity = 50,   MaxSpeed = 58,  BoostSpeed = 78,  TurnSpeed = 2.7, MineDamage = 60,   MineRadius = 12, BlasterDamage = 50,   Scale = 1.02, Seats = 1, BodyColor = Color3.fromRGB(245, 130, 35), AccentColor = Color3.fromRGB(50, 56, 68),    BlasterColor = Color3.fromRGB(255, 200, 50),  Desc = "Tuned suspension + 50-piece rear crate." },
	{ Id = 3,  Class = "Quad",      Name = "Verdugo Dune-Buggy",     Cost = 460,    StorageCapacity = 75,   MaxSpeed = 62,  BoostSpeed = 84,  TurnSpeed = 2.6, MineDamage = 88,   MineRadius = 13, BlasterDamage = 70,   Scale = 1.10, Seats = 1, BodyColor = Color3.fromRGB(55, 195, 110), AccentColor = Color3.fromRGB(240, 245, 250), BlasterColor = Color3.fromRGB(95, 255, 145),  Desc = "Foothill speedster with 75-piece bin." },
	{ Id = 4,  Class = "Quad",      Name = "Turbo Comet-Kart",       Cost = 760,    StorageCapacity = 110,  MaxSpeed = 68,  BoostSpeed = 92,  TurnSpeed = 2.8, MineDamage = 125,  MineRadius = 13, BlasterDamage = 95,   Scale = 1.16, Seats = 1, BodyColor = Color3.fromRGB(60, 155, 250), AccentColor = Color3.fromRGB(255, 220, 60),  BlasterColor = Color3.fromRGB(90, 230, 255),  Desc = "Fast street racer with plasma bumper!" },

	-- Class 2: Scoop Trucks & 4x4 Haulers (2 seats)
	{ Id = 5,  Class = "Truck",     Name = "Glendale Scoop Truck",   Cost = 1200,   StorageCapacity = 160,  MaxSpeed = 66,  BoostSpeed = 88,  TurnSpeed = 2.3, MineDamage = 175,  MineRadius = 15, BlasterDamage = 130,  Scale = 1.30, Seats = 2, BodyColor = Color3.fromRGB(40, 140, 235), AccentColor = Color3.fromRGB(255, 155, 40),  BlasterColor = Color3.fromRGB(90, 255, 135),  Desc = "2-seater pickup with big crystal truck bed!" },
	{ Id = 6,  Class = "Truck",     Name = "Rossmoyne 4x4 Hauler",   Cost = 1850,   StorageCapacity = 230,  MaxSpeed = 69,  BoostSpeed = 92,  TurnSpeed = 2.3, MineDamage = 240,  MineRadius = 16, BlasterDamage = 175,  Scale = 1.38, Seats = 2, BodyColor = Color3.fromRGB(215, 55, 65),  AccentColor = Color3.fromRGB(235, 235, 240), BlasterColor = Color3.fromRGB(255, 110, 90),  Desc = "Heavy-duty off-road hauler for hill runs." },
	{ Id = 7,  Class = "Truck",     Name = "Armored Utility Rig",    Cost = 2750,   StorageCapacity = 320,  MaxSpeed = 72,  BoostSpeed = 96,  TurnSpeed = 2.2, MineDamage = 325,  MineRadius = 16, BlasterDamage = 230,  Scale = 1.46, Seats = 2, BodyColor = Color3.fromRGB(68, 86, 110),  AccentColor = Color3.fromRGB(255, 200, 50),  BlasterColor = Color3.fromRGB(255, 215, 70),  Desc = "Reinforced steel scoop & deep hopper." },
	{ Id = 8,  Class = "Truck",     Name = "Twin-Turbine Crusher",   Cost = 4000,   StorageCapacity = 440,  MaxSpeed = 76,  BoostSpeed = 102, TurnSpeed = 2.2, MineDamage = 435,  MineRadius = 17, BlasterDamage = 300,  Scale = 1.54, Seats = 2, BodyColor = Color3.fromRGB(145, 70, 230), AccentColor = Color3.fromRGB(70, 235, 255),  BlasterColor = Color3.fromRGB(185, 100, 255), Desc = "Turbo-charged crystal collector truck!" },

	-- Class 3: Heavy Excavators & Bulldozers (2 seats)
	{ Id = 9,  Class = "Excavator", Name = "Heavy Mining Excavator", Cost = 5800,   StorageCapacity = 600,  MaxSpeed = 74,  BoostSpeed = 98,  TurnSpeed = 2.0, MineDamage = 580,  MineRadius = 19, BlasterDamage = 390,  Scale = 1.66, Seats = 2, BodyColor = Color3.fromRGB(245, 188, 32), AccentColor = Color3.fromRGB(48, 54, 66),    BlasterColor = Color3.fromRGB(255, 205, 45),  Desc = "Industrial miner with 600-piece dump hopper!" },
	{ Id = 10, Class = "Excavator", Name = "Verdugo Bulldozer",      Cost = 8200,   StorageCapacity = 800,  MaxSpeed = 76,  BoostSpeed = 102, TurnSpeed = 2.0, MineDamage = 760,  MineRadius = 20, BlasterDamage = 500,  Scale = 1.74, Seats = 2, BodyColor = Color3.fromRGB(235, 110, 35), AccentColor = Color3.fromRGB(55, 58, 66),    BlasterColor = Color3.fromRGB(255, 120, 45),  Desc = "Massive blade clears entire meteor clusters." },
	{ Id = 11, Class = "Excavator", Name = "Quarry Drill-Dozer",     Cost = 11500,  StorageCapacity = 1050, MaxSpeed = 79,  BoostSpeed = 106, TurnSpeed = 2.0, MineDamage = 990,  MineRadius = 21, BlasterDamage = 640,  Scale = 1.82, Seats = 2, BodyColor = Color3.fromRGB(45, 165, 145), AccentColor = Color3.fromRGB(245, 210, 55),  BlasterColor = Color3.fromRGB(70, 255, 215),  Desc = "Triple neon bore-drills + huge quarry bed." },
	{ Id = 12, Class = "Excavator", Name = "Mega Bore Crawler",      Cost = 16000,  StorageCapacity = 1350, MaxSpeed = 82,  BoostSpeed = 110, TurnSpeed = 1.9, MineDamage = 1300, MineRadius = 22, BlasterDamage = 820,  Scale = 1.90, Seats = 2, BodyColor = Color3.fromRGB(190, 45, 65),  AccentColor = Color3.fromRGB(250, 205, 55),  BlasterColor = Color3.fromRGB(255, 85, 115),  Desc = "Armored quarry fortress on wheels." },

	-- Class 4: Giant Monster Trucks & Siege Rigs (2 seats)
	{ Id = 13, Class = "Monster",   Name = "Cosmic Monster-Truck",   Cost = 22500,  StorageCapacity = 1750, MaxSpeed = 86,  BoostSpeed = 116, TurnSpeed = 2.0, MineDamage = 1700, MineRadius = 23, BlasterDamage = 1050, Scale = 2.02, Seats = 2, BodyColor = Color3.fromRGB(125, 55, 235), AccentColor = Color3.fromRGB(65, 240, 255),  BlasterColor = Color3.fromRGB(255, 80, 235),  Desc = "Giant glowing tires + 1,750-piece bed!" },
	{ Id = 14, Class = "Monster",   Name = "Titan Crusher 6x6",      Cost = 31500,  StorageCapacity = 2250, MaxSpeed = 89,  BoostSpeed = 120, TurnSpeed = 1.9, MineDamage = 2200, MineRadius = 24, BlasterDamage = 1350, Scale = 2.12, Seats = 2, BodyColor = Color3.fromRGB(38, 125, 215), AccentColor = Color3.fromRGB(255, 215, 55),  BlasterColor = Color3.fromRGB(85, 215, 255),  Desc = "Six-wheel monster beast built for stunt ramps!" },
	{ Id = 15, Class = "Monster",   Name = "Volcanic Mega-Crawler",  Cost = 44000,  StorageCapacity = 2900, MaxSpeed = 92,  BoostSpeed = 124, TurnSpeed = 1.9, MineDamage = 2850, MineRadius = 25, BlasterDamage = 1750, Scale = 2.20, Seats = 2, BodyColor = Color3.fromRGB(50, 42, 46),   AccentColor = Color3.fromRGB(255, 95, 30),   BlasterColor = Color3.fromRGB(255, 115, 35),  Desc = "Magma-trimmed monster rig with twin turrets." },
	{ Id = 16, Class = "Monster",   Name = "Hyper-Tread Juggernaut", Cost = 61000,  StorageCapacity = 3700, MaxSpeed = 95,  BoostSpeed = 128, TurnSpeed = 1.9, MineDamage = 3700, MineRadius = 26, BlasterDamage = 2250, Scale = 2.28, Seats = 2, BodyColor = Color3.fromRGB(35, 165, 95),  AccentColor = Color3.fromRGB(30, 35, 45),    BlasterColor = Color3.fromRGB(90, 255, 140),  Desc = "Unstoppable armored monster hauler." },

	-- Class 5: Sci-Fi Hover-Tanks & Mega-Rigs (2 seats)
	{ Id = 17, Class = "HoverRig",  Name = "Starlight Hover-Tank",   Cost = 85000,  StorageCapacity = 4800, MaxSpeed = 100, BoostSpeed = 135, TurnSpeed = 2.1, MineDamage = 4800, MineRadius = 27, BlasterDamage = 2900, Scale = 2.34, Seats = 2, BodyColor = Color3.fromRGB(230, 238, 250),AccentColor = Color3.fromRGB(55, 185, 255),  BlasterColor = Color3.fromRGB(80, 230, 255),  Desc = "Sci-fi thruster rig with 4,800 cargo bay!" },
	{ Id = 18, Class = "HoverRig",  Name = "Nebula Dreadnought",     Cost = 118000, StorageCapacity = 6200, MaxSpeed = 105, BoostSpeed = 142, TurnSpeed = 2.1, MineDamage = 6200, MineRadius = 28, BlasterDamage = 3750, Scale = 2.40, Seats = 2, BodyColor = Color3.fromRGB(68, 35, 120),  AccentColor = Color3.fromRGB(255, 80, 215),  BlasterColor = Color3.fromRGB(240, 95, 255),  Desc = "Massive dual-cannon plasma mothership." },
	{ Id = 19, Class = "HoverRig",  Name = "Solaris Leviathan Rig",  Cost = 165000, StorageCapacity = 8000, MaxSpeed = 110, BoostSpeed = 148, TurnSpeed = 2.1, MineDamage = 8100, MineRadius = 30, BlasterDamage = 4850, Scale = 2.46, Seats = 2, BodyColor = Color3.fromRGB(245, 185, 40), AccentColor = Color3.fromRGB(255, 250, 220), BlasterColor = Color3.fromRGB(255, 225, 70),  Desc = "Golden solar titan built for giant hauls!" },
	{ Id = 20, Class = "HoverRig",  Name = "Omega Galaxy Mega-Rig",  Cost = 230000, StorageCapacity = 12000,MaxSpeed = 118, BoostSpeed = 160, TurnSpeed = 2.2, MineDamage = 11000,MineRadius = 32, BlasterDamage = 6500, Scale = 2.55, Seats = 2, BodyColor = Color3.fromRGB(28, 30, 48),   AccentColor = Color3.fromRGB(70, 255, 235),  BlasterColor = Color3.fromRGB(255, 90, 240),  Desc = "Ultimate Tier-20 12,000-piece Fortress!" },
}

-- 6 DOG-WALKING LEASH UPGRADES (capped at 8 dogs/player for silky multiplayer FPS!)
GameConfig.Leashes = {
	{ Id = 1, Name = "Starter Rope Leash",      Cost = 0,     MaxDogs = 1, PayMultiplier = 1.0, Color = Color3.fromRGB(235, 195, 110), Desc = "Walk 1 neighborhood dog at a time." },
	{ Id = 2, Name = "Twin Nylon Lead",         Cost = 140,   MaxDogs = 2, PayMultiplier = 1.3, Color = Color3.fromRGB(70, 200, 255),  Desc = "Walk 2 dogs at once (+30% tip bonus)!" },
	{ Id = 3, Name = "Pro Triple Harness",      Cost = 480,   MaxDogs = 3, PayMultiplier = 1.7, Color = Color3.fromRGB(90, 240, 140),  Desc = "Walk 3 dogs together (+70% tip bonus)!" },
	{ Id = 4, Name = "Glendale Pack Rig",       Cost = 1350,  MaxDogs = 4, PayMultiplier = 2.3, Color = Color3.fromRGB(255, 175, 50),  Desc = "Walk 4 dogs across town (2.3x pay)!" },
	{ Id = 5, Name = "Nibley Master Lead",      Cost = 3600,  MaxDogs = 6, PayMultiplier = 3.2, Color = Color3.fromRGB(205, 100, 255), Desc = "Lead a pack of 6 happy pups (3.2x pay)!" },
	{ Id = 6, Name = "Golden Mega-Pack Leash",  Cost = 9500,  MaxDogs = 8, PayMultiplier = 4.8, Color = Color3.fromRGB(255, 225, 65),  Desc = "Max pack of 8 dogs! Huge 4.8x payouts!" },
}

function GameConfig.GetZoneAt(pos)
	for _, z in ipairs(GameConfig.Zones) do
		if z.Id ~= "Neighborhood" then
			if pos.X >= z.MinX and pos.X <= z.MaxX and pos.Z >= z.MinZ and pos.Z <= z.MaxZ then
				return z
			end
		end
	end
	return GameConfig.Zones[#GameConfig.Zones]
end

function GameConfig.GetGroundY(x, z)
	if z >= -270 then
		return 0
	end
	local t = math.clamp((-270 - z) / 160, 0, 1)
	return t * 34
end

return GameConfig
