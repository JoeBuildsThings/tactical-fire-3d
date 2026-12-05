# Assets

Every asset in this project is CC0 1.0 (public domain). No attribution is legally required; authors are credited here anyway.

## Textures

Source: Poly Haven. Licence: CC0 1.0, https://polyhaven.com/license

All maps are 1K JPG (diffuse, OpenGL normal, packed AO roughness metal), plus one 1K HDR sky. Total size: 10.6 MB.

| Folder | Poly Haven asset | Used for | Authors | Source |
|---|---|---|---|---|
| textures/concrete_floor_worn_001 | Concrete Floor Worn 001 | Courtyard ground | Dimitrios Savva, Rico Cilliers | https://polyhaven.com/a/concrete_floor_worn_001 |
| textures/concrete_wall_008 | Concrete Wall 008 | Left wall, cover walls | Dario Barresi, Charlotte Baglioni | https://polyhaven.com/a/concrete_wall_008 |
| textures/blue_metal_plate | Blue Metal Plate | Crates | Rob Tuytel | https://polyhaven.com/a/blue_metal_plate |
| textures/rusty_metal_02 | Rusty Metal 02 | Pipes, rails, posts, barrels | Rob Tuytel | https://polyhaven.com/a/rusty_metal_02 |
| textures/metal_grate_rusty | Metal Grate Rusty | Catwalk deck and ramp | Rob Tuytel, Dimitrios Savva | https://polyhaven.com/a/metal_grate_rusty |
| textures/corrugated_iron_02 | Corrugated Iron 02 | Back wall, container | Jenelle van Heerden, Sergej Majboroda | https://polyhaven.com/a/corrugated_iron_02 |
| textures/sky | Abandoned Tank Farm 01 (HDRI) | Sky and ambient light | Sergej Majboroda | https://polyhaven.com/a/abandoned_tank_farm_01 |

Files were downloaded from the Poly Haven API (dl.polyhaven.org) at 1K resolution and committed unchanged.

## Characters and animation

| File | Asset | Used for | Author | Licence | Source |
|---|---|---|---|---|---|
| models/characters/ual_mannequin.glb | Universal Animation Library, Standard, Godot GLB | Rigged mannequin (13,744 triangles, 53 joints, no textures) and 21 animations for the player and bots | Quaternius | CC0 1.0, https://creativecommons.org/publicdomain/zero/1.0/ | https://opengameart.org/content/universal-animation-library |

Taken from `Animation Library[Standard]/Godot/AnimationLibrary_Godot_Standard.glb` inside
`universal_animation_librarystandard.zip` on OpenGameArt. The zip's License.txt states CC0 1.0 Universal.
The mesh and skeleton are unchanged. Clips the game does not use (dance, sitting, swimming, swords,
spells and similar) were removed to keep the APK small, leaving: Idle_Loop, Walk_Loop, Jog_Fwd_Loop,
Sprint_Loop, Crouch_Idle_Loop, Crouch_Fwd_Loop, Jump_Start, Jump_Loop, Jump_Land, Hit_Chest, Hit_Head,
Death01, Roll, Pistol_Idle_Loop, Pistol_Aim_Neutral, Pistol_Aim_Up, Pistol_Aim_Down, Pistol_Shoot,
Pistol_Reload, Interact, PickUp_Table.
SHA256 of the original GLB: 1b7bf67866360665426bb99e4c71bd619f19b408453c24e30f0c3071601eee5c
SHA256 of the committed GLB: 6a75adf919069f40552e5bf85515ee84613c668ba211602778b9125b36902435
