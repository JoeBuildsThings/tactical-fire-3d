# EmberZone: Tactical 3D

**Status: test slice**

A small offline third person shooter for budget Android phones, built in Godot 4.7.2.
This branch is a vertical slice: one arena corner, one rifle, one bot. It exists to answer
one question on real hardware: does it run and feel right on an Infinix Smart 9?

## What is in the slice

| Area | What works |
|------|------------|
| Arena | Foundry Courtyard corner, 40 by 30 m: concrete, metal crates, a raised catwalk with a ramp, pipes, two cover walls, CC0 PBR textures |
| Lighting | One directional light with a short range shadow, sky ambient light, ACES tonemapping, mild fog. No baked lightmaps |
| Player | Capsule body with head, torso and leg hit shapes, 200 HP, over the shoulder camera that stays out of walls |
| Controls | Floating left joystick, right side swipe to look, fire button you can drag to aim, jump, crouch, wall |
| Weapon | Vanguard 556: 30 damage, 10 rounds per second, 30 round magazine, 2.2 s reload, 2 degree spread, 80 m range. Head 2x, body 1x, limbs 0.75x |
| Aim assist | Turns toward the enemy torso inside a 6 degree cone at up to 90 degrees per second. Never pulls toward the head and never fights an upward drag |
| Bot | Patrols, spots you by line of sight, reacts after 0.4 s, puts 70 percent of shots on target in 3 round bursts, crouches behind cover, peeks, respawns after 3 s |
| Aegis Wall | 3.2 by 2.1 m, 250 HP, lands 2.5 m ahead, blocks bullets and sight, shatters at 0 HP, up to 3 at once |
| HUD | HP bar, ammo, crosshair, kills, FPS counter, red headshot marker |

## What is not in the slice

No menus, no Battle Royale, no networking, no other weapons, no character models, no sound.
The player and bot are placeholder capsules. Phase 2 replaces them.

## Project layout

```
scenes/      arena, player, bot, aegis_wall, hud
scripts/     one script per scene
scripts/combat/   game rules as plain scripts: damage, magazine, hitscan, aim assist, bot brain, wall rules
data/        weapon_vanguard.tres, the weapon numbers
materials/   PBR materials for the arena
textures/    CC0 texture sets and sky, listed in ASSETS.md
tests/       run_tests.gd, headless tests that fail CI on any failure
```

## Build

There is no local build machine. GitHub Actions builds every push to `godot_slice`.
See [BUILD.md](BUILD.md) to download the APK and install it.

## Tests

```
godot --headless --import
godot --headless --script res://tests/run_tests.gd
```

The runner prints `PASS` or `FAIL` per check and exits with code 1 if anything fails.

## Licence notes

Every texture and the sky are CC0 from Poly Haven. Sources are in [ASSETS.md](ASSETS.md).
All names in the game are original.
