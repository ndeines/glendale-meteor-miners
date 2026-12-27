-- CombatBridge.lua (ServerScriptService/CombatBridge)
-- Clean server-side callback & active-event registry so Vehicles, Tools, Meteors,
-- Monsters, and World Events coordinate cleanly without circular requires.

local CombatBridge = {}

CombatBridge.DamageMeteor = nil       -- function(meteorModel, player, damage, hitPos)
CombatBridge.DamageSlime = nil        -- function(monsterModel, player, damage, hitPos)
CombatBridge.FireProjectile = nil     -- function(player, origin, direction, cfg)

-- World Event hooks (registered by MeteorManager & SlimeBattleManager, called by WorldEventManager)
CombatBridge.SpawnShowerWave = nil    -- function(count)
CombatBridge.SpawnInvasionWave = nil  -- function(count)
CombatBridge.SpawnDreadBoss = nil     -- function() -> bossModel
CombatBridge.IsBossActive = nil       -- function() -> boolean

-- Active event reward multipliers (controlled by WorldEventManager)
CombatBridge.MeteorCreditMult = 1.0
CombatBridge.MonsterCreditMult = 1.0

return CombatBridge
