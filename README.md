# Orbital Bastion

> **A native iOS real-time tactical ring defense & roguelike built entirely with Swift and SpriteKit**—featuring zero external UI dependencies, polar one-thumb angular inertia physics, mid-combat 2-to-1 weapon fusion state machines, 15-wave sector escalation, and 100% procedural vector iconography.

![Platform](https://img.shields.io/badge/Platform-iOS%2016.0%2B-0A84FF?style=flat-square&logo=apple)
![Swift](https://img.shields.io/badge/Swift-5.9%2B-FA7343?style=flat-square&logo=swift)
![Framework](https://img.shields.io/badge/Engine-SpriteKit-00D2FF?style=flat-square)
![Dependencies](https://img.shields.io/badge/Dependencies-Zero%20(100%25%20Native)-28CD41?style=flat-square)

---

## Table of Contents
1. [Overview](#overview)
2. [Core Gameplay Mechanics](#core-gameplay-mechanics)
3. [Orbital Modules & Tier Evolutions](#orbital-modules--tier-evolutions)
4. [2-to-1 Weapon Fusion & Combat Synergies](#2-to-1-weapon-fusion--combat-synergies)
5. [Sector Progression, Bosses & Armory Workshop](#sector-progression-bosses--armory-workshop)
6. [How to Play & Tactical Controls](#how-to-play--tactical-controls)
7. [Technical Architecture](#technical-architecture)
8. [Engineering Highlights](#engineering-highlights)
9. [Getting Started](#getting-started)
10. [Future Roadmap](#future-roadmap)
11. [License](#license)

---

## Overview

**Orbital Bastion** transforms radial tower defense into an active, tactile one-thumb combat experience. Players rotate a 6-socket armed ring around a central **Prisma Core** to align auto-firing turrets, deflect incoming projectiles with kinetic shields, tap-intercept danger orbs, and merge Tier-3 weapons into apex fusion cannons mid-run—all rendered at 60fps with custom procedural `CGPath` vector graphics.

---

## Core Gameplay Mechanics

* **Polar One-Thumb Input & Angular Inertia:**
  * Touch drag gestures around the arena center are converted into polar angles (`atan2`), computing real-time angular velocity and smooth exponential momentum decay (`pow(0.08, dt)`) so players can flick the ring 180° to block incoming salvos.
* **Multi-Layered Active Defense:**
  * **Shield Parrying:** Rotating a deflector shield into an incoming projectile reflects it back toward hostiles, triggers a shield flash, awards **+7% Overdrive Charge**, and grants **+30 Score**.
  * **Point-Defense Tap Intercept:** Tapping directly on incoming enemy projectiles within tap tolerance fires a high-precision Keeper laser intercept, vaporizing the orb mid-air.
  * **Overdrive Pulse (100% Charge):** Unleashes an arena-wide shockwave from the Prisma Core that clears nearby enemy projectiles, knocks back hostiles, inflicts **Chill**, and deals **38 AoE DMG**.
* **Dynamic Overdrive Orbs & Supply Drones:**
  * Defeated hostiles drop magnetic **Overdrive Orbs** (+5% to +25% charge) that gravitate toward the ring or can be tapped early.
  * Periodic **Supply Drones** cross the perimeter—destroying them restores **+25 Core HP**, **+55 EXP**, and **+15% Overdrive**.

---

## Orbital Modules & Tier Evolutions

During combat, leveling up via combat XP presents a 3-card **Roguelike Tactical Draft** (with Recalibrate Rerolls). Ring modules mount onto 6 radial sockets and evolve from **Tier 1** to **Tier 3**:

| Module | Role | Tier 1 (Base) | Tier 2 (Evolution) | Tier 3 (Apex) |
| :--- | :--- | :--- | :--- | :--- |
| **Rapid Gatling** | Kinetic Auto-Turret | High-rate kinetic rounds (**20 DMG**). | Fires **2 parallel** Armor-Piercing rounds (**+45% DMG**). | Fires a **3-Way Ricochet Volley** (bounces 1x + **38 DMG**). |
| **Solar Laser** | Piercing Beam Turret | Piercing beam (**58 DMG**) that vaporizes enemy orbs. | **Refraction Ricochet:** Beam bounces 1x (**84 DMG**). | **Dual-Bounce Prism:** Bounces 2x + Solar Burn (**110 DMG**). |
| **Cryo Frost** | Crowd-Control Cone | Sub-zero cone (**21 DMG**) that Chills & slows foes. | **+30% Cone Range** & launches 3 piercing ice shards. | **Absolute Zero Shatter:** Triggers AoE frost explosions. |
| **Deflector Shield** | Directional Barrier | Curved arc barrier that parries projectiles (**+7% Overdrive**). | **+35% Wider Arc** & heavy knockback on contact. | **Golden Aegis:** **+70% Arc Width** & fusion-ready. |
| **Orbit Sawblades** | Perimeter Equip | Deploys **2 autonomous spinning blades** around the ring perimeter that slice enemies and shred incoming orbs. | — | — |

---

## 2-to-1 Weapon Fusion & Combat Synergies

### 1. Mid-Run `2-to-1` Weapon Fusion State Machine
When two compatible modules reach **Tier 3** on the orbital ring, `OrbitalRingNode` automatically merges them into a single **Fused Apex Weapon**—freeing **1 socket slot** for additional builds:

* **`PRISMATIC ANNIHILATOR`** *(Solar Laser [T3] + Cryo Frost [T3])*:
  * Fires a **3-Bounce Crystal Beam** (`82+ DMG`) that inflicts **3.0s Chill** on every target hit and triggers **Prismatic Shatter** AoE detonations.
* **`BASTION AEGIS CANNON`** *(Deflector Shield [T3] + Rapid Gatling [T3])*:
  * Combines an expanded **Golden Aegis Shield** with a **3-Way Ricochet Gatling**. Every successful shield parry automatically fires a **5-Shell Counter-Volley**.

### 2. Elemental & Ring Synergies
* **Frost + Shatter Crit:** Chilled enemies struck by lasers, rail projectiles, or Overdrive pulses suffer bonus **Shatter Crit** damage.
* **Frost Nova Spin:** Completing a full `360°+` high-speed ring spin unleashes a cryogenic shockwave that clears enemy orbs and chills all nearby hostiles.

---

## Sector Progression, Bosses & Armory Workshop

### 3-Sector 15-Wave Campaign
1. **Sector 01 // Aether Rim (`STANDARD`):** 15 Waves introducing Swarmer, Sniper, and Golem archetypes.
2. **Sector 02 // Nebula Rift (`VETERAN`):** **+25% Hostile Armor** and faster projectile cadence.
3. **Sector 03 // Eclipse Core (`NIGHTMARE`):** **+55% Apex Onslaught** scaling for endgame builds.

* **Boss Encounters (Waves 5, 10, 15):** *Vanguard Warden* (W5), *Astral Dreadnought* (W10), and *Eclipse Harbinger* (W15) drop **Boss Relic Chests** upon defeat—restoring **+30 Core HP**, granting **+1 Reroll**, and triggering a guaranteed high-tier Relic Draft.
* **1–3 Star Rating System:** Clearing all 15 waves awards **1 Star**, finishing with **≥ 45% Core Integrity** awards **2 Stars**, and finishing with **≥ 80% Core Integrity** awards **3 Stars**.

### Armory Workshop (Persistent Meta-Progression)
Aether Shards earned from runs and stage clears permanently upgrade base Bastion telemetry via `SaveManager`:
* **Reinforced Core:** Increases starting & max Prisma Core HP.
* **Keeper Overcharge:** Permanently boosts central Core Keeper bolt damage.
* **Tactical Telemetry:** Increases combat EXP gain multiplier and starting Draft Rerolls.

---

## How to Play & Tactical Controls

1. **Select Sector:** Choose an unlocked Sector on the Home Screen (or spend shards in **Armory Upgrades** / inspect recipes in **Fusion Recipes**).
2. **Rotate Ring:** Touch and drag anywhere in the arena to rotate the Orbital Ring; flick quickly to use angular inertia.
3. **Align & Parry:** Position turrets toward enemy waves and swing Deflector Shields into red enemy projectiles to parry them back.
4. **Tap-Intercept & Collect:** Tap incoming enemy orbs for instant Keeper point-defense intercepts, or tap dropped Overdrive Orbs and Boss Relic Chests.
5. **Trigger Overdrive:** Once the bottom gauge hits **100%**, tap **OVERDRIVE PULSE [100%]** to clear the perimeter.
6. **Draft & Fuse:** Select 1 of 3 tactical cards on every level-up (or tap **RECALIBRATE DRAFT** to reroll) to evolve modules to Tier 3 and trigger 2-to-1 Weapon Fusions.

---

## Technical Architecture

The codebase separates scene orchestration, polar ring physics, procedural vector iconography, and persistent progression:

```text
OrbitalBastion/
├── Audio/
│   └── SoundEngine.swift         # Low-latency SFX controller & mute state integration
├── Models/
│   ├── GamePalette.swift         # Centralized tactical dark-mode & elemental color tokens
│   ├── UpgradeCatalog.swift      # Weighted roguelike card pool, tier tracking & synergy logic
│   └── SaveManager.swift         # UserDefaults persistence for shards, stars, kills & armory levels
├── Nodes/
│   ├── TacticalIconFactory.swift # 100% CGPath procedural vector glyph generator (zero emoji)
│   ├── OrbitalRingNode.swift     # 6-socket polar ring, angular inertia, shield arc & 2-to-1 fusion
│   ├── KeeperNode.swift          # Central Prisma Core turret, auto-aiming & pulse shockwave VFX
│   ├── EnemyNode.swift           # Swarmer, Sniper, Golem & multi-tier Boss AI + chill/shatter states
│   ├── ProjectileNode.swift      # Pierce, ricochet & shield-deflection vector math
│   ├── LevelUpOverlayNode.swift  # Roguelike 3-card draft modal with tier pips & reroll counter
│   ├── PauseOverlayNode.swift    # Mid-run telemetry dashboard & active build chip inspector
│   └── WorkshopOverlayNode.swift # Persistent Armory meta-upgrade storefront
├── Scenes/
│   ├── MainMenuScene.swift       # Tactical grid backdrop, orbital preview, stage selector & codex
│   └── GameScene.swift           # Core 60fps combat loop, wave director, laser refraction & summary
└── GameViewController.swift      # Portrait-locked SpriteKit SKView host

Engineering Highlights
Zero-Emoji Procedural Vector Iconography (TacticalIconFactory): Every UI glyph (hexagonal core shields, octahedron shards, 6-tooth mechanical gears, prism bolts, and 5-point star badges) is constructed mathematically via CGMutablePath and SKShapeNode, guaranteeing razor-sharp scaling across all iPhone display densities.

Coordinate Space Isolation: Separates the zoom-scaled worldLayer (0.76x arena combat and camera shake transforms) from screen-space HUD and modal overlays using SpriteKit's convert(_:to:) and convert(_:from:).

Context-Aware Roguelike Draft Filtering: UpgradeCatalog dynamically evaluates the player's mounted sockets before every draft—preventing dead draws (e.g., turret-only modifiers stay locked until a turret is mounted) and highlighting active Tier-3 fusion paths.

Tactile Game Feel ("Juice"): Combines telegraphing laser sights (spawnAimTelegraph), micro-screen shakes, muzzle flashes, turret recoil animations, and UIImpactFeedbackGenerator haptics.

Getting Started
Prerequisites
macOS with Xcode 15.0+

iOS 16.0+ Simulator or physical iPhone/iPad

Swift 5.9+

Installation
Clone the repository:

Bash
git clone [https://github.com/Dearry12/OrbitalBastion.git](https://github.com/Dearry12/OrbitalBastion.git)
cd OrbitalBastion
Open OrbitalBastion.xcodeproj in Xcode.

Select a target device (e.g., iPhone 16 Pro).

Press Cmd + R to build and launch.

Future Roadmap
[ ] Additional Fusion Recipes (Cryo-Gatling Blizzard Cannon & Solar-Aegis Reflector)

[ ] Endless Survival Mode with global Game Center high-score leaderboards

[ ] Boss telegraph pattern variations & elite enemy modifiers on Sector 03

[ ] Interactive ring socket reordering during tactical pause

License
This project is licensed under the MIT License — feel free to explore, fork, and build upon it.