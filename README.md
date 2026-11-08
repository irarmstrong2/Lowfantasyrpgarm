# Grimdark ARPG (working title)

A 3D isometric action RPG in Godot 4.7. This is a clean start with no lore yet.

**Open:** run `C:\Users\irarm\Downloads\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64.exe`, choose **Import**, and select this folder's `project.godot`. Press F5 to play.

## Controls
| Input | Action |
|---|---|
| WASD | Move (camera-relative) |
| Left click | Attack toward cursor; click again during the swing to combo (3 hits, last one heavy) |
| Space | Dodge roll (i-frames for the first 75%; can cancel attack recovery) |
| Q / middle mouse | Lock on to the enemy nearest the cursor (press again to release). While locked you face the target, attacks aim at it, and the camera frames you both. The lock jumps to the next enemy when the target dies and breaks beyond 20 m. |

## Layout
- `scenes/main.tscn`: test arena (fog, moonlight, braziers, pillars, 3 training dummies, HUD)
- `scenes/player.tscn` + `scripts/player.gd`: movement, combo, dodge, stamina, hit-stop
- `scripts/training_dummy.gd`: anything with `take_damage(amount, from_position)` can be hit
- `scenes/melee_enemy.tscn` + `scripts/melee_enemy.gd`: first enemy. The body handles movement, the telegraphed attack (blade rises, eyes flare, red ground marker, then a lunge), poise/stagger, death and respawn.
- `ai/trees/melee_enemy.tres`: its LimboAI behavior tree (attack when close with cooldown → chase in aggro range → idle). Open it in the LimboAI editor tab to edit. Custom tasks live in `ai/tasks/`.
- `scripts/nav_region.gd`: bakes the navmesh at startup from nodes in the `nav_source` group
- The player now has hit-stun; on death the arena reloads.
- `scripts/camera_rig.gd`: swaps `PlayerCam` (explore) and `LockCam` (Phantom Camera group mode) by priority
- `scripts/overhead_bars.gd`: enemy health (red) and poise (bone) bars, shown when hurt or targeted
- `tests/smoke_test.gd`: `godot --headless --path . -s res://tests/smoke_test.gd`

Collision layers: 1 world, 2 player, 3 enemies.

## Addons (in `addons/`)
| Addon | Version | Use it for |
|---|---|---|
| Phantom Camera | 0.11.0.4 | Isometric follow camera (already wired up); lock-on, boss framing, shake |
| LimboAI | 1.8.1 (GDExtension) | Enemy behavior trees and state machines |
| Godot State Charts | 0.22.5 | Complex player and boss state logic as it grows |
| Dialogue Manager | 4.2.0 | NPC dialogue and branching conversations |
| GUT | 9.7.1 | Unit tests |

## Next steps
1. Enemy variety: a ranged or charging enemy, attack variations, circling while on cooldown
2. Hit feedback: camera shake, damage numbers, sound
3. Replace placeholder capsules with models (Blender or CC0 packs)
4. Loot and inventory
5. World and lore: write it fresh
