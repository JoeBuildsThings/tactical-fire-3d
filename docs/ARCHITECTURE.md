# Architecture and decisions

## Audit of the starting point

The `main` branch holds 11 files: Gradle config, an Android manifest, three XML resources and a
README. It contains no Kotlin code. The README describes an OpenGL renderer, simulation and LAN
packages, seven JUnit test files, a CI workflow and two research documents, but none of them were
ever committed. Nothing from `main` is reusable as code. The useful parts are ideas: the package
name, the ember palette in the launcher icon, the POI names and the operator concepts.

## Engine: Godot 4.7.2 with GDScript

| Option | Decision |
|---|---|
| Existing Kotlin and OpenGL | Does not exist. Writing an engine from scratch is the slowest path. |
| Godot 4 with C# | Android export is still experimental and adds a .NET runtime, which costs APK size and RAM on a 3 GB Android Go phone. |
| Unity with URP | A full rewrite with a licence, a heavier runtime and awkward headless CI builds. |
| Godot 4 with GDScript | Chosen. Already exports a signed APK for 32 bit and 64 bit ARM in CI, with the game rules under test. |

Target device: Infinix Smart 9 (X6532), MediaTek Helio G81, Mali G52 MC2 GPU (OpenGL ES 3.2),
3 GB RAM, Android Go with a 32 bit userspace. The Compatibility renderer (OpenGL ES 3) is the
default, set in one place in `project.godot`.

## Layout

```
scenes/          one scene per actor and the arena
scripts/         one script per scene
scripts/combat/  game rules as plain scripts: data plus pure functions, so tests need no scenes
data/            weapon numbers as Resources
tools/           generators that rebuild the scenes, materials and the offline navmesh
tests/           headless tests, run in CI before every export
```

Rules live in plain scripts and scenes stay thin. Player and bot share the same hitscan, damage
model and magazine code, so a rule fixed once is fixed for both.

## Regenerating scenes

Scenes are generated, not hand edited:

```
godot --headless --import
godot --headless --script res://tools/build_actors.gd
godot --headless --import
godot --headless --script res://tools/build_arena.gd
```

The arena generator bakes the bot navmesh offline so the phone never bakes at startup.

## Performance strategy

- 30 fps target first, 60 optional. Render scale setting, default 0.8 at 720p.
- One shadow casting light with a short shadow distance. No baked lightmaps yet.
- VRAM compressed textures (ETC2 and ASTC), 1K maps.
- Effects pooled rather than allocated per shot. Bots think at a lower rate than they move.
- Profile on the phone before optimising. CI has no GPU, so frame rate claims need a device.

## Roadmap

| Milestone | Scope |
|---|---|
| M1 | Generators in the repo, player split into components, rigged CC0 character, sprint, aim mode, reload button, sensitivity |
| M2 | Second weapon and switching, pickups, interact button, armour, healing |
| M3 | Compact island with five POIs, loot spawning, 8 bots, safe zone, match manager, win and lose, restart |
| M4 | Operators, abilities, more weapons, sound |
| M5 | Two device LAN with an authoritative host |
| M6 | Graphics presets, loading screens, match stats |

## Known risks

- No device in the loop: frame rate and heat come only from tests on the phone.
- Skinned animation cost for several characters on Cortex A55 cores.
- Fill rate on a two core Mali GPU at 720p.
- Effective memory on a 32 bit userspace.
