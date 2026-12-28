-- CombatBridge.lua (ServerScriptService/CombatBridge)
-- Clean server-side callback & active-event registry so Vehicles, Tools, Meteors,
-- Monsters, Plots, NPCs, and World Events coordinate cleanly without circular requires.

local CombatBridge = {}

CombatBridge.DamageMeteor = nil       -- function(meteorModel, player, damage, hitPos, yieldMult)
CombatBridge.DamageSlime = nil        -- function(monsterModel, player, damage, hitPos)
CombatBridge.FireProjectile = nil     -- function(player, origin, direction, cfg)
CombatBridge.FireVolley = nil         -- function(player, shots, cfg)

-- World Event hooks
CombatBridge.SpawnShowerWave = nil    -- function(count)
CombatBridge.SpawnInvasionWave = nil  -- function(count, getUfoPos)
CombatBridge.SpawnDreadBoss = nil     -- function() -> bossModel
CombatBridge.DespawnDreadBoss = nil   -- function()
CombatBridge.SendBossStatusTo = nil   -- function(player)
CombatBridge.IsBossActive = nil       -- function() -> boolean

-- Active event reward multipliers
CombatBridge.MeteorCreditMult = 1.0
CombatBridge.MonsterCreditMult = 1.0

-- v6 V.S.A. High-Stakes Event State!
CombatBridge.AlienJammerActive = false
CombatBridge.InvasionGoal = 6
CombatBridge.InvasionKills = 0
CombatBridge.OnInvasionKill = nil          -- function(player)
CombatBridge.ClearSkyTelemetryUntil = 0    -- 2x Bay Vault & Sputnik Drone output!
CombatBridge.OrbitalBeaconUntil = 0        -- 1.5x Star-Ore Value + 30% Speed town-wide!
CombatBridge.ActivateOrbitalBeacon = nil   -- function(durationSec)
CombatBridge.BossRemaining = 180           -- Live Core-Golem countdown for late-joiners!

return CombatBridge
