# Glendale Meteor Miners (Roblox)

A kid-friendly, multiplayer Roblox meteor-mining, vehicle-upgrading, and playful slime-blasting game modeled on a simplified slice of **Glendale, California** — from **Mark Keppel Elementary** on the west to **Nibley Park** on the east, with **Brand Blvd HQ** in the center and the **Verdugo Foothills** to the north.

## Quick Start in Roblox Studio

1. Download **`GlendaleMeteorMiners.rbxl`** (recommended, 57 KB) or **`GlendaleMeteorMiners.rbxlx`** from this repository.
   - *Tip:* On GitHub, open the file and click the **Download raw file** icon (down-arrow) — or use `git clone`. Don't use browser right-click "Save Link As" on a GitHub file link, which saves an HTML page instead of the Roblox file.
2. Open it in **Roblox Studio** (**File → Open from File...** or double-click).
3. Press **Play** (`F5`) to jump right in!
   - To test multiplayer locally: go to the **Test** tab → select **2 Players** → click **Start**.
4. To play with family/friends on Roblox:
   - **File → Publish to Roblox...**
   - In **Game Settings → Permissions**, choose **Friends** (or **Private**).
   - Enable **Game Settings → Security → Enable Studio Access to API Services** to persist Credits and Vehicles across sessions.

## Controls

| Action | Controls |
| --- | --- |
| Move / Jump | `W A S D` / `Space` |
| Mine Meteors (on foot) | Equip **Astro Pickaxe / Drill** (`1`) and click near a meteor |
| Pop Space Slimes (on foot) | Equip **Bubble Blaster** (`2`) and click to aim |
| Drive Vehicle | `W A S D` or Arrow Keys (driving into meteors mines them automatically!) |
| Vehicle Turbo Boost | Hold `Shift` (or on-screen **BOOST** button) |
| Vehicle Mounted Cannon | `F` or Left-Click (or on-screen **FIRE** button) |
| Shop / Spawn Vehicle / HQ | Use the left-side HUD buttons or step on the glowing green **Shop Pad** at Brand Blvd HQ |

## Project Structure

- `GlendaleMeteorMiners.rbxlx` — Ready-to-open Roblox Studio place file containing the full 3D Glendale map and all scripts.
- `build_rbxlx.py` — Python generator that builds the 3D Glendale neighborhood and packages all scripts from `src/` into `GlendaleMeteorMiners.rbxlx`.
- `src/ReplicatedStorage/GameConfig.lua` — Central tuning file for meteor tiers, drills, blasters, vehicle stats/colors, and Glendale zone bounds.
- `src/ServerScriptService/` — Server-side multiplayer systems:
  - `PlayerState.lua` & `PlayerDataManager.lua` — Credits, `leaderstats`, DataStore persistence, shop purchases, and HQ teleport.
  - `ToolManager.lua` — Builds and upgrades each player's Drill and Star-Pop Bubble Blaster.
  - `MeteorManager.lua` — Spawns falling 4-tier meteors across Glendale zones and handles mining/rewards.
  - `SlimeBattleManager.lua` — Spawns hopping Space Slimes, playful plasma bubble shots, and the co-op **Nibley Park Mega Slime King** Boss Event.
  - `VehicleManager.lua` — Spawns 4 upgradable drivable mining vehicles (with passenger seats on Tiers 2–4), auto-plow mining, and mounted cannons.
- `src/StarterPlayerScripts/` — Client scripts:
  - `ClientHUDAndShop.lua` — HUD, Glendale zone tracker, Boss Alert bar, Shop/Garage modal, and 60fps VisualFX.
  - `VehicleController.lua` — Smooth local arcade driving controls, boost, and mounted cannon UI.
  - `ToolClient.lua` — Tool activation for mining and aiming blasters.

## Rebuilding the `.rbxlx` File

After editing any Luau file under `src/` or map geometry in `build_rbxlx.py`, regenerate the Roblox Studio file with:

```bash
python3 build_rbxlx.py
```
