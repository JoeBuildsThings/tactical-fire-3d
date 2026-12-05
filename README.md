# EmberZone: Tactical 3D

**EmberZone: Tactical 3D** (`com.emberzone.tactical3d`) is a **100% offline native Android 3D tactical shooter** written in Kotlin (`1.9.24`) with an **OpenGL ES 3.0** procedural 3D renderer, procedural 16-bit PCM audio synthesis, multi-state AI bots, and **local WiFi / Mobile Hotspot LAN multiplayer rooms**—featuring zero internet servers, zero remote assets, and zero analytics or ad SDKs.

---

## Key Features

### 1. Two Full Game Modes
- **Battle Royale — Solara Island (`1200m × 1200m`)**
  - Drop from an island flight path across **8 named POIs** (`Solar Spire`, `Sunstone Town`, `Harbor Docks`, `Refinery Sector`, `Signal Ridge`, `Palm Outpost`, `Sunken Causeway`, `Airstrip Bravo`).
  - **Solo** or **4-Player Squads** with AI bot backfill (`8–24` combatants, default `16`).
  - **5-Stage Safe Zone** (`520m → 340m → 200m → 100m → 35m`) with escalating out-of-zone damage (`1.5 → 12.0 HP/s`).
  - **Dual Vital System**: `200 HP` + `200 EP` (`3 EP/s → +3 HP/s` passive conversion), `Medkit` (`3.0s`, `+75 HP`), `EP Booster` (`+60 EP`), **Armor Vest Lv1–3**, and **Helmet Lv1–3**.
  - **Aegis Barrier**: Instant deployable `3.2m × 2.1m` hard-light tactical wall (`250 HP`, `25s` TTL) that blocks gunfire and line-of-sight.
  - **Supply Pods**: Timed sky-drops (`45s, 95s, 150s`) with beacon pillars carrying Tier-3 armor and endgame rifles.
  - **Knockdown & Revive**: Squadmates enter `KNOCKED` crawl state (`100` bleedout HP, `25s` timer) with `3.5s` teammate revive; squad-wipe triggers immediate elimination.

- **Clash Squad — Foundry Courtyard (`140m × 100m`)**
  - **4v4 Best-of-7** symmetrical 3-lane tactical arena (North Elevated Catwalk, Center Blast Furnace Courtyard, South Cooling Pipe Corridor).
  - **Buy Phase (`15s`)**: Spawn barriers lock teams while spending cash (`$500` R1 budget; `+$1,950` win, `+$1,200/$1,400` loss streak, `+$300` kill bounty) on weapons, armor, helmets, barriers, and medkits.
  - **Combat Phase**: Barriers drop; after `35s`, an anti-camp safe zone shrinks (`80m → 6m`) at `8.0 HP/s`.
  - **Round Persistence**: Surviving players carry equipped gear into subsequent rounds.

### 2. Original Operators & Arsenal
- **4 Tactical Operators**:
  - **Vael** (`PULSE_AURA`): `+8 HP/s` & `+15%` move speed in an `8m` aura.
  - **Kora** (`VOLT_DASH`): `1.25x` sprint speed & `+30%` reload speed.
  - **Bram** (`IRON_PLATING`): `+40` temporary shield HP & `20%` damage reduction.
  - **Nyx** (`ECHO_PULSE`): Reveals enemy pings within `45m` on HUD & minimap.
- **9 Original Weapons**: `Kestrel-9`, `Viper-45`, `Riptide-9`, `Vector-X`, `Breacher-12` (8-pellet shotgun), `Vanguard-556`, `Cobalt-762`, `Sovereign-AR`, `Longbow-DMR`.

### 3. AI Bots & Offline WiFi/Hotspot LAN Multiplayer
- **10-State AI Bot FSM** (`BotAiController`): `DROP`, `LOOT`, `ROTATE_ZONE`, `BUY_PHASE`, `ADVANCE`, `TAKE_COVER`, `ENGAGE`, `DEPLOY_COVER`, `HEAL_OR_REVIVE`, `RETREAT`.
- **Zero-Internet LAN Rooms**:
  - Strict `LanAddressValidator` permits only loopback (`127.0.0.0/8`), RFC1918 site-local (`10/8`, `172.16/12`, `192.168/16`), link-local (`169.254/16`), and LAN broadcast addresses—never issuing external DNS lookups.
  - UDP `41234` multi-interface broadcast discovery + manual `IP:Port + 4-char Room Code` fallback for strict mobile hotspots.
  - Authoritative `25 Hz` TCP server (`LanServer`) + loopback host `LanClient` so host and guests share the exact same snapshot & audio event pipeline.

---

## Documentation
- [**Research & Systems Architecture (`docs/RESEARCH_AND_SYSTEMS.md`)**](docs/RESEARCH_AND_SYSTEMS.md) — Genre research, BR & CS pacing/economy formulas, weapon/operator balance tables, 2/3-finger touch HUD ergonomics, Bot FSM, and offline LAN architecture.
- [**Spatial & UI Layout Maps (`docs/LAYOUT_MAPS.md`)**](docs/LAYOUT_MAPS.md) — Solara Island & Foundry Courtyard ASCII coordinate grids, POI/elevation/loot tables, screen transition diagram, and normalized `(x%, y%, w%, h%)` HUD layout coordinates.

---

## Project Structure

```text
.
├── .github/workflows/android-ci.yml         # GitHub Actions CI (JDK 17, SDK 34, Gradle 8.7)
├── docs/
│   ├── RESEARCH_AND_SYSTEMS.md              # Deep gameplay systems & offline LAN spec
│   └── LAYOUT_MAPS.md                       # BR/CS spatial maps & normalized HUD coordinates
├── app/
│   ├── build.gradle.kts                     # Android SDK 34, minSdk 26, Kotlin 1.9.24
│   ├── proguard-rules.pro
│   └── src/
│       ├── main/
│       │   ├── AndroidManifest.xml          # Local LAN permissions + GLES 3.0 + landscape
│       │   ├── res/                         # XML vector launcher icon, strings, themes
│       │   └── java/com/emberzone/tactical3d/
│       │       ├── MainActivity.kt          # Immersive landscape entry point
│       │       ├── sim/                     # Pure JVM simulation (BR, CS, Physics, Bots)
│       │       ├── net/                     # Pure JVM LAN discovery, codec, server, client
│       │       ├── audio/                   # Procedural PCM SoundSynthesizer & AudioEngine
│       │       ├── gfx/                     # OpenGL ES 3.0 procedural 3D meshes & renderer
│       │       └── ui/                      # Multi-touch HUD, Lobby, Mode, LAN & CS Shop UI
│       └── test/java/com/emberzone/tactical3d/
│           ├── BattleRoyaleEngineTest.kt
│           ├── ClashSquadEngineTest.kt
│           ├── BotAiControllerTest.kt
│           ├── PhysicsAndWeaponsTest.kt
│           ├── LanMultiplayerTest.kt
│           ├── SoundSynthesizerTest.kt
│           └── OfflineComplianceTest.kt
├── build.gradle.kts
├── gradle.properties
└── settings.gradle.kts
```

---

## Build & Verification

### Requirements
- **JDK 17** (`temurin`)
- **Gradle 8.7**
- **Android SDK 34** (`platforms;android-34`, `build-tools;34.0.0`)

### Run Unit Tests & Build Debug APK
```bash
gradle testDebugUnitTest assembleDebug --stacktrace
```
- **Debug APK Output**: `app/build/outputs/apk/debug/app-debug.apk`
- **Cloud CI**: Every push/PR to `main` or `master` (or manual `workflow_dispatch`) runs `.github/workflows/android-ci.yml` on `ubuntu-latest`, executes the full JUnit 4 verification suite, and uploads both `unit-test-reports` and `emberzone-debug-apk`.
