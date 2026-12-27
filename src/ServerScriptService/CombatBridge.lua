-- CombatBridge.lua (ServerScriptService/CombatBridge)
-- Clean server-side callback registry so Vehicles, Tools, Meteors, and Slimes
-- talk to each other without circular requires.

local CombatBridge = {}

CombatBridge.DamageMeteor = nil -- function(meteorModel, player, damage, hitPos)
CombatBridge.DamageSlime = nil  -- function(slimeModel, player, damage, hitPos)
CombatBridge.FireProjectile = nil -- function(player, origin, direction, cfg)

return CombatBridge
