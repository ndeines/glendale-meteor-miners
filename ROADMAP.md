# Glendale Meteor Miners — Product Backlog & Roadmap

**Target Audience:** Parent & 9-Year-Old Son (Co-Op on Android Tablet)  
**World Identity:** *Verdugo Space Agency (V.S.A.)* — 1960s Pasadena JPL × Googie Golden-Hour Glendale  
**Live Baseline:** `v6.4` • **Static Map Footprint:** `1,334` / `3,500` BaseParts (`38%` of tablet ceiling) • **Session Target:** `~25 min` to Flight Launch 1 (`$500k`)

---

## Shipped Releases (`v6.0 – v6.4`)
- **v6.0:** Verdugo Space Agency JPL Retro Space-Age overhaul, Golden-Hour lighting, 3 Glendale NPCs, 6 Meteor Tiers, 20 Drills/Blasters/Backpacks/Vehicles, Sputnik Drones, Boss Trophies, 25-min Apollo-Glendale Flight Launch.
- **v6.1:** Full playtest QA fixes (Vault protection during Alien Jammer, Co-Op passenger raycast, hovering Alien Probe-Bots, unified Seismic Core-Golem naming, 6 3D geometry fixes, responsive tablet HUD scaling).
- **v6.2:** Automated GitHub Actions Open Cloud Roblox publishing (~10s push-to-live) + 2- & 3-story Glendale mid-century apartments between HQ and Mark Keppel.
- **v6.3:** Verdugo Mountains Expansion (+450 studs north across 4 elevation tiers to `Y = 72`, 78 multi-material ground texture patches, Verdugo Motorway dirt roads, 5 hillside Boost Pads, Observatory Peak + Summit Sky-Jump, Starfall Crater Explorer-9 Probe, Tongva Radio Peak & Fire Lookout, Mid-Ridge Ranger Camp).
- **v6.4:** Option B Curated V.S.A. Hybrid Audio (4-bus SoundGroup mixer + tablet soft limiter, built-in DSP SFX & musical JPL telemetry chimes, 3 optional Roblox/APM Music slots in `src/ReplicatedStorage/SoundConfig.lua`, 1-tap `Music / SFX` HUD toggle).

---

## Prioritized Backlog

| ID | Feature / Item | Sprint | Priority | Effort | Perf Impact | Status |
| :--- | :--- | :---: | :---: | :---: | :--- | :--- |
| **`GMM-01`** | Curate 2–3 free Roblox/APM Music tracks in `SoundConfig.lua` | Now / B | **P0** | XS | `0` parts | **Ready** |
| **`GMM-02`** | Co-Op Passenger 50% Plow Share + Event Guiding Arrow | A (v6.5) | **P0** | S | `0` parts | **Ready** |
| **`GMM-03`** | Live Apollo-Glendale Rocket Blast-Off Spectacle (`$500k` Flight) | A (v6.5) | **P1** | S | `+25` temp parts | **Ready** |
| **`GMM-04`** | V.S.A. Astro-Pup Bubble Space Helmets (22 pups) | A (v6.5) | **P1** | XS | `+22` no-shadow spheres | **Ready** |
| **`GMM-05`** | Summit Landmark Interactive Rewards (Observatory, Probe, Radio, Camp) | A (v6.5) | **P1** | M | `+15` parts | **Ready** |
| **`GMM-06`** | Option C Audio: 2.5s Zone & Elevation Crossfading (9 zones) | B (v6.6) | **P1** | S | `0` parts | **Backlog** |
| **`GMM-07`** | Option C Audio: 3D Summit Beacons (Observatory, Explorer-9, Tongva) | B (v6.6) | **P1** | S | `0` parts | **Backlog** |
| **`GMM-08`** | Option C Audio: Zero-G Moon-Jump Filter + Saucer Warble & Sleepy Sputnik | B (v6.6) | **P2** | S | `0` parts | **Backlog** |
| **`GMM-09`** | Glendale Streetscape Props (streetlamps, crosswalks, signals, signs) | C (v6.7) | **P2** | M | `+150` parts | **Backlog** |
| **`GMM-10`** | Apartment Starburst Signs, Keppel Courts & Nibley Park Details | C (v6.7) | **P2** | M | `+90` parts | **Backlog** |
| **`GMM-11`** | Playtest P2 Polish (copy sweep, sky tween, multi-buff HUD, shadow audit) | C (v6.7) | **P2** | S | Net FPS Gain | **Backlog** |
| **`GMM-12`** | Co-Op Mini-Missions (2-player synchronized challenges) | D (v6.8) | **P2** | M | `0` parts | **Deferred** |
| **`GMM-13`** | Team Boss Rewards & Co-Op Teamwork Combo Meter | D (v6.8) | **P2** | S | `0` parts | **Deferred** |
| **`GMM-14`** | Daily V.S.A. Field Logs (3-step kid mission checklist) | D (v6.8) | **P2** | M | `0` parts | **Deferred** |
| **`GMM-15`** | Collectible Meteor Museum & Summit Discovery Badges | D (v6.8) | **P2** | M | `+60` parts | **Deferred** |
| **`GMM-16`** | Map Expansion: Downtown Brand Blvd & Alex Theatre Strip (South) | E (v7.0+) | **P3** | L | `+350–450` parts | **Backlog** |
| **`GMM-17`** | Map Expansion: Kenneth Village West | E (v7.0+) | **P3** | L | `+300–400` parts | **Backlog** |
| **`GMM-18`** | Map Expansion: Verdugo Woodlands East Canyon | E (v7.0+) | **P3** | L | `+300–400` parts | **Backlog** |
| **`GMM-19`** | Refresh `README.md` to reflect v6.x V.S.A. systems & audio | Any | **P3** | XS | `0` | **Backlog** |

---

## Guardrails
- **Static Map Budget:** `1,334` / `3,500` BaseParts (`ShadowMap`, `CastShadow = false` on flat trims/neon/small limbs).
- **Audio Hygiene:** `≤ 10` one-shot voices (`≤ 12` in Option C), Master soft limiter, `InverseTapered` rolloff, zero unverified `rbxassetid://` IDs.
- **Experience:** Kid-friendly non-violent action, ~25 min to Flight 1, automated tablet-first Open Cloud publishing.
