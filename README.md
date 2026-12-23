<div align="center">
  <img src="assets/brand/mortmure_icon_1024.png" alt="Mortmure icon" width="120" />
  <h1>Mortmure: Zombie Wall Defense</h1>
  <p><b>Hold the wall against the undead horde with auto-firing weapons, upgradable defenses,<br/>
  and endless boss sieges. Fully offline.</b></p>

  <a href="https://github.com/nekonaru/mortmure/releases"><img src="https://img.shields.io/github/v/release/nekonaru/mortmure?style=flat-square&color=blue" alt="Release" /></a>
  <a href="https://github.com/nekonaru/mortmure/actions/workflows/build-apk.yml"><img src="https://github.com/nekonaru/mortmure/actions/workflows/build-apk.yml/badge.svg" alt="CI" /></a>
  <img src="https://img.shields.io/badge/Flutter-3.47-02569B?style=flat-square&logo=flutter&logoColor=white" alt="Flutter" />
  <img src="https://img.shields.io/badge/Platform-Android%20%7C%20iOS-3DDC84?style=flat-square&logo=android&logoColor=white" alt="Platform" />
  <img src="https://img.shields.io/badge/Status-Active-brightgreen?style=flat-square" alt="Status" />
</div>

<br />

**English** | [Bahasa Indonesia](README.id.md)

> [!NOTE]
> Mortmure is a single player game that never needs the internet. All art, sound and music are generated in code, and your progress is saved on your own device.

---

## Table of Contents

- [About](#about)
- [Features](#features)
- [Requirements](#requirements)
- [Installation](#installation)
- [Usage](#usage)
- [Project Structure](#project-structure)
- [Development](#development)
- [Testing](#testing)
- [Continuous Integration](#continuous-integration)
- [FAQ](#faq)
- [Author](#author)

---

## About

**Mortmure** is a portrait wave-defense shooter for mobile. You stand behind a wall while the undead climb out of the fog and march toward you. Slide your thumb to aim: the gun fires by itself, and every zombie that reaches the wall tears it down. Between levels you spend coins on three upgrade tracks (weapon, wall, turret), unlock a new weapon in every area, and push deeper into an endless siege with bosses that rotate fresh abilities. It is made for short sessions: one level lasts a few minutes, and everything runs offline on your phone.

> _"Hold the line. Feed the wall."_

---

## Features

### Battle

| Feature | Description |
|---------|-------------|
| **Hold the wall** | Zombies march from the horizon; anything that reaches the wall bites a chunk out of it, and the wall falling ends the run |
| **Slide to aim** | Drag anywhere to move your soldier; the weapon auto-fires with its own spread, so aim is positioning |
| **Turrets** | Two side turrets fire on their own, aiming at the nearest zombie, upgraded with their own track |
| **Glass gates** | Shoot a glass panel to break it and get a wall heal, a coin bag, a nuke, a coin buff or a freeze |
| **Horde director** | An easy first attempt draws a bonus horde of tougher zombies worth double coins |
| **Combos and critical hits** | Chained kills raise a combo multiplier with milestone callouts, and 1 in 8 shots crits for double damage |
| **Revive** | One free revive per battle, and a second one for 15 gems |
| **Boss sieges** | Every 10th level spawns a boss with rotating moves: charge, spit, summon, shell, rage, quake, dash, regen |

### Arsenal

| Feature | Description |
|---------|-------------|
| **41 weapons** | One new weapon unlocks in every area, from a rusty sling to event horizon guns |
| **15 projectile kinds** | Straight shots, returning boomerangs, piercing spears and rails, flames, rockets, grenades, gravity wells, beams and chain lightning |
| **Distinct classes** | Thrown, string, gun, launcher, fire and energy weapons each fire and sound different |

### Enemies

| Feature | Description |
|---------|-------------|
| **40 zombie types** | Runners, brutes, spitters, shielded, armored, bombers, flyers, phasing wraiths and more |
| **Real behaviors** | Spitters lob at the wall, bombers blast it on death, flyers and wraiths shimmer, armored ones soak damage |
| **40 boss designs** | Each boss brings a different move set of 13 abilities, and after the first 40 areas they come back stronger |
| **Boss collection** | All 40 bosses with portraits, locked or defeated state, and a tip for every move |

### Progression

| Feature | Description |
|---------|-------------|
| **Endless areas** | 10 levels per area with no final level; difficulty keeps rising forever |
| **8 scenery themes** | Dead orchard, graveyard, hollow town, ash ridge, frostfen, rot meadow, sunken ruins, obsidian spire |
| **12 wall tiers** | From a picket fence to energy fields, each tier drawn in its own style |
| **Three upgrade tracks** | Weapon, wall and turret, each with a rising price tied to your level income |
| **Level patterns** | Steady, waves, rush, flank, swarm and finale spawn patterns keep levels varied |
| **Saved stars** | Each cleared level keeps its best one to three star rating; tap its node to replay it and improve it |

### Economy and Meta

| Feature | Description |
|---------|-------------|
| **Coins and gems** | Coins from kills and clears, gems from the wheel, the daily reward and achievements |
| **7 day daily reward** | A streak that pays income-scaled coins and gems |
| **Lucky wheel** | A free spin every 4 hours, or 5 gems for an extra one |
| **Offline earnings** | Coins collect while you are away, up to 2 hours |
| **Reminder notifications** | Optional OS reminders for the daily reward, free wheel spin and comeback, off by default |
| **VIP pass** | Seven days for gems: +50% coins from every zombie, and the wheel can drop a VIP day |
| **7 soldier skins** | Cosmetic skins bought with gems or coins, two with a glowing aura |

### Craft

| Feature | Description |
|---------|-------------|
| **Procedural art** | Every zombie, boss, wall, scenery element and the soldier is drawn with vector code, no image assets |
| **Synthesized audio** | Sound effects and two looping music tracks are generated as WAV data at runtime |
| **Haptics** | Impact feedback on the big hits, using the platform haptic engine |
| **Weather** | Every theme has its own weather layer: rain, snow, embers, fog, spores and more |
| **Native build** | Flutter and Dart compiled AOT to native machine code on Android and iOS, no web view |
| **Low-end performance** | The static background is recorded once, paints and text layouts are reused, and effects step down automatically when frame time runs long |

---

## Requirements

| Dependency | Minimum Version | Notes |
|------------|-----------------|-------|
| **Flutter** | 3.47 | Stable channel, required only to build from source |
| **JDK** | 17 | Required only to build from source |
| **Android SDK** | Latest stable platform | Required only to build from source |
| **Android device or emulator** | Android 7.0 (API 24) | Required to run the app |

> [!TIP]
> If you only want to play, you do not need Flutter, JDK, or the Android SDK. Download the APK from the [Releases](https://github.com/nekonaru/mortmure/releases) page instead.

### Never used a terminal? Start here

<details>
<summary><b>How to open a terminal on Windows</b></summary>

1. Press the **Windows** key, type `PowerShell`, then press **Enter**
2. A blue window opens. That is where you type commands
3. Every `flutter ...` or `git ...` command in this guide is typed in that window, followed by **Enter**

</details>

---

## Installation

### Option A: Download the APK (easiest)

1. Open the [Releases](https://github.com/nekonaru/mortmure/releases) page
2. Download `app-release.apk`
3. Open it on your phone, allow installs from unknown sources if asked
4. Launch **Mortmure** from your home screen

> [!IMPORTANT]
> Mortmure needs no permissions beyond the defaults, no internet and no account. On Android 13 and newer you may be asked about notifications, which is optional.

### Option B: Build from source (for development / to read or change the code)

#### 1. Get the project code

<details>
<summary><b>I have Git installed</b></summary>

```bash
git clone https://github.com/nekonaru/mortmure.git
cd mortmure
```

</details>

<details>
<summary><b>I don't have Git</b></summary>

1. Open the repository page on GitHub
2. Click the green **`Code`** button, choose **`Download ZIP`**
3. Extract the ZIP to a folder of your choice
4. In the terminal, go into the extracted folder, for example:

```bash
cd Downloads/mortmure-main
```

</details>

#### 2. Install dependencies and verify

```bash
flutter pub get
flutter analyze
```

> [!IMPORTANT]
> `flutter analyze` must report **No issues found**.

#### 3. Build the APK

```bash
flutter build apk --release
```

The result is at `build/app/outputs/flutter-apk/app-release.apk`.

---

## Usage

### First launch

1. Open the app. A short splash leads straight to the map
2. Tap **PLAY** on the highlighted level
3. Drag anywhere in the battlefield to aim. Your soldier follows your thumb and the gun fires by itself
4. Kill every zombie to clear the level, then spend coins on upgrades before the next one

> [!NOTE]
> If the wall breaks you can revive once for free and once more for gems. Your kill coins are kept even when you lose.

### Everyday use

- **Upgrade** weapon, wall and turret from the three cards under the level path
- **Spend gems** in the store on coin bundles, or on skins and extra wheel spins
- Open the **lucky wheel** every 4 hours for a free spin
- Claim the **daily reward** once a day to keep the streak going
- Break **glass gates** during a battle for heals, coins, nukes and buffs

---

## Project Structure

```
mortmure/
├── lib/
│   ├── main.dart                 # app entry, theme, splash
│   ├── core.dart                 # design space constants, RNG, formatting
│   ├── audio/
│   │   └── sound.dart            # synthesized WAV sound effects and music
│   ├── data/                     # static game content (no UI)
│   │   ├── levels.dart           # level spec formulas and spawn plans
│   │   ├── weapons.dart          # 41 weapons and 15 projectile kinds
│   │   ├── world.dart            # area themes, wall tiers, skins
│   │   └── zombies.dart          # 40 zombie types, 40 boss designs and 13 boss moves
│   ├── game/
│   │   ├── battle.dart           # battle simulation (pure logic)
│   │   ├── battle_view.dart      # game loop, input, HUD, painter
│   │   ├── art.dart              # procedural drawing of everything
│   │   └── fx.dart               # particles, pop texts, gibs, coin flyers
│   ├── meta/
│   │   ├── profile.dart          # save data, upgrades, currency, persistence
│   │   ├── reminders.dart        # reminder scheduling rules (pure logic)
│   │   └── notifications.dart    # OS notification scheduling service
│   └── ui/
│       ├── screens.dart          # map screen
│       ├── sheets.dart           # store, wheel, daily, skins, boss collection, lore, settings
│       └── widgets.dart          # shared UI pieces and palette
├── test/                         # unit, battle and widget tests
├── tools/
│   └── generate_icon.ps1         # regenerates the launcher icons
├── assets/
│   ├── brand/                    # master app icon
│   └── fonts/                    # display font and its notice
├── android/                      # Android runner
├── ios/                          # iOS runner
├── .github/workflows/            # CI
├── pubspec.yaml
├── CHANGELOG.md                  # release history (English)
├── CHANGELOG.id.md               # release history (Bahasa Indonesia)
├── README.md                     # main documentation (English)
└── README.id.md                  # documentation (Bahasa Indonesia)
```

---

## Development

### Adding a weapon

1. Add a `Weapon(...)` entry to `kWeapons` in `lib/data/weapons.dart`
2. Pick a `kind` from `kKinds`, or add a new `WeaponKind` and give it a `ShotBehavior`
3. If you added a new behavior, handle it in `_shots()` in `lib/game/battle.dart`

### Adding a zombie type

1. Add a `ZombieType(...)` entry to `kZombies` in `lib/data/zombies.dart`
2. Set `from` to the first area where it may appear, and any flags (`spit`, `fly`, `phase`, `shield`, `armor`, `blast`)
3. Its look is drawn by `drawZombie()` in `lib/game/art.dart` from the data fields

### Tuning difficulty

The curve lives in `levelSpec()` in `lib/data/levels.dart`: zombie HP, count, speed of the ramp and per-pattern modifiers. Upgrade prices are derived from level income in `lib/meta/profile.dart`, so a win always buys roughly the same number of upgrades.

### Regenerating the app icon

```powershell
powershell -ExecutionPolicy Bypass -File tools/generate_icon.ps1
```

> [!WARNING]
> The launcher icons under `android/app/src/main/res/mipmap-*/` and `ios/Runner/Assets.xcassets/AppIcon.appiconset/` are generated. Do not edit them by hand, change `tools/generate_icon.ps1` and rerun it instead.

---

## Testing

Verification before every push, both must be clean:

```bash
flutter analyze
flutter test
```

| Check | Requirement |
|-------|-------------|
| `flutter analyze` | Must report **No issues found** (zero errors, zero warnings) |
| `flutter test` | Must pass the full suite |

The suite covers level curve invariants, economy math, a headless battle simulation, save persistence and a widget test of the splash to map flow. Lints are enforced through `analysis_options.yaml` (flutter_lints).

---

## Continuous Integration

| Workflow | Purpose |
|----------|---------|
| `build-apk.yml` | Analyze, test and build the release APK on every push to main, pull request and `v*` tag |

---

## FAQ

<details>
<summary><b>Does Mortmure need internet?</b></summary>

No. It is fully offline: no account, no ads, no server. Everything, including art, sound and saves, stays on your device.

</details>

<details>
<summary><b>I cannot win a level. What helps?</b></summary>

Replay an earlier level for coins and upgrade all three tracks. The wall upgrade matters most when zombies reach it, and the turret upgrade is the cheapest extra damage.

</details>

<details>
<summary><b>Why do I lose my progress sometimes?</b></summary>

Progress is saved on the device after every change. Clearing the app data, or reinstalling the app, removes the save.

</details>

<details>
<summary><b>Is there an end?</b></summary>

No. Areas repeat with rotating themes, bosses and weapons while the difficulty keeps rising, so you push as far as you can.

</details>

---

## Author

<div align="center">

| [![Nicolas Dwi Dharma](https://github.com/nekonaru.png?size=100)](https://github.com/nekonaru) |
|:---:|
| **Nicolas Dwi Dharma** |
| [github.com/nekonaru](https://github.com/nekonaru) |

</div>
