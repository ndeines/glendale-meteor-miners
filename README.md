# Glendale Meteor Miners (Roblox)

A kid-friendly, multiplayer Roblox meteor-mining, vehicle-upgrading, and playful slime-blasting game modeled on a simplified slice of **Glendale, California** — from **Mark Keppel Elementary** on the west to **Nibley Park** on the east, with **Brand Blvd HQ** in the center and the **Verdugo Foothills** to the north.

## Tablet-Only Auto-Publish (No PC/Studio Required!)

Every push that updates **`GlendaleMeteorMiners.rbxl`** automatically publishes straight to your Roblox Experience via [`.github/workflows/publish-roblox.yml`](.github/workflows/publish-roblox.yml) using the **Roblox Open Cloud API** — so you can test directly in the Roblox Android app or Chrome Web Play!

### One-Time Setup (From Your Tablet Browser)
1. Open **[create.roblox.com](https://create.roblox.com)** → **Creations → Experiences**, select your private Experience (ensure **Team Create** is **Off**), and note:
   - **Universe ID** (`•••` on the Experience card → **Copy Universe ID**)
   - **Place ID** (**Places** tab → `•••` on the Start Place → **Copy ID**)
2. Go to **Open Cloud → API Keys → Create API Key**:
   - Under **Access Permissions**, add **Experience (`universe-places`)** → select your Experience → enable **`universe-places:write`** *(optional: also add **`universe:write`** to auto-restart running servers on publish)*.
   - Under **Security → Accepted IP Addresses**, add **`0.0.0.0/0`** and save the generated key.
3. In this GitHub repository, open **Settings → Secrets and variables → Actions → New repository secret** and add:
   - `ROBLOX_API_KEY` — the Open Cloud API key you just generated
   - `ROBLOX_UNIVERSE_ID` — your Experience's Universe ID
   - `ROBLOX_PLACE_ID` — your Start Place ID
4. Go to the **Actions** tab → **Publish to Roblox** → **Run workflow** to publish immediately! From then on, every new build pushed to `main` publishes automatically in ~10 seconds.

## Quick Start in Roblox Studio (Desktop)

1. Download **`GlendaleMeteorMiners.rbxl`** (recommended) or **`GlendaleMeteorMiners.rbxlx`** from this repository.
   - *Tip:* On GitHub, open the file and click the **Download raw file** icon (down-arrow) — or use `git clone`. Don't use browser right-click "Save Link As" on a GitHub file link, which saves an HTML page instead of the Roblox file.
2. Open it in **Roblox Studio** (**File → Open from File...** or double-click).
3. Press **Play** (`F5`) to jump right in!
   - To test multiplayer locally: go to the **Test** tab → select **2 Players** → click **Start**.
4. To play with family/friends on Roblox:
   - **File → Publish to Roblox...**
   - In **Game Settings → Permissions**, choose **Friends** (or **Private**).
   - Enable **Game Settings → Security → Enable Studio Access to API Services** to persist Cash and Rovers across sessions.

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
