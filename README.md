# Corvasse

A grimdark isometric action roguelite in Godot 4.7.

A year ago the harbour city of Corvasse fell to the Varn in a single night, and someone opened the gate. You play Sergeant Hask Brenner, broken out of the hangman's cells. You take the city back one district at a time, uphill, with raids from a burned-out bathhouse. The story and the rules are in [docs/story.md](docs/story.md) and [docs/design.md](docs/design.md).

**Run it:** double-click `play.bat` to start at the title screen. Or, to work on it in the editor, open Godot (`Downloads\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64.exe`), choose **Import**, pick this folder's `project.godot`, and press **F5**. Saves go to `%APPDATA%\Godot\app_userdata\Corvasse\save.json`. `scenes/sandbox.tscn` is a combat test arena with every enemy type (F6 with it open).

## Controls
| Input | Action |
|---|---|
| WASD | Move |
| Left click | Attack toward the cursor. Click again during a swing to chain up to 3 hits; the third is heavy. |
| Space | Dodge roll. You can't be hurt for the first 75% of it, and it can cut short the end of an attack. |
| Q / middle mouse | Lock on to the enemy nearest the cursor, and press again to release. While locked you face the target, attacks aim at it, and the camera frames you both. |
| R | Bind wounds with a field dressing: rooted for 1 s, heals 40, and a hit cuts it short. 2 per raid (3 with the apothecary). Clearing an ambush also gives back 15. |
| E | Interact: fire the stores, open strongboxes, sit in quiet rooms, use the hub's stations, talk to Pell |

## The loop
1. **The Old Baths (hub):** the city-map table, the crew board, Pell, and services unlocked by freeing districts. The smith comes first.
2. **City map:** pick a Varn-held district and send a crew member who isn't wounded. If nobody is fit to go, lie low for a week.
3. **The raid:** a seeded, procedurally built district.
   - Ambushes lock the gates until they're cleared.
   - Quiet rooms offer 1 of 3 Advantages for this raid only.
   - Strongboxes hold coin.
   - Fire the three supply stacks, and the officer's yard unbars.
   - Kill the officer, then slip out through the cellar grate.
4. **Results:**
   - **Win:** −1 Hold on the district, plus coin and experience. A district at 0 Hold is free and unlocks its service.
   - **Lose:** the crew member is wounded for 2 raids, and the run's loot is lost.
   - **Either way:** a week passes, Varn Notice rises, and the Commission hangs someone.
5. **Saves:** the game saves to `user://save.json` after every raid. The title screen offers Continue or New campaign.

## Layout
| Path | What |
|---|---|
| `scripts/player.gd`, `scenes/player.tscn` | Player: combo, dodge, stamina, hit-stun, lock-on, interaction, raid modifiers |
| `scripts/character_model.gd` | KayKit character wrapper: gear, faction tint, AnimationTree, hit flash and wind-up glow |
| `scripts/enemies/` + `scenes/enemies/` | `EnemyBase` plus the footman, crossbowman, shock trooper, gang tough and officer |
| `ai/trees/*.tres`, `ai/tasks/*.gd` | LimboAI behavior trees (editable in the LimboAI editor tab) and the custom tasks they use |
| `scripts/raid/` | `RaidGenerator` (seed → layout → build), `SectionTemplates` (8×8 text layouts), `DistrictData`, `RaidKit` (batched kit geometry), sections, gates, depots and the exit |
| `scripts/autoload/` | `Campaign` (long-term state and saving), `Raid` (the current run and Advantages), `Fx` (shake, particles, numbers, barks), `Sfx` (pooled sounds) |
| `scripts/old_baths.gd`, `scripts/ui/` | The hub, its menus, the Advantage choice and the title screen |
| `dialogue/pell.dialogue` | Pell's lines (Dialogue Manager) |
| `scenes/player_rig.tscn` | Player, cameras and HUD, shared by the sandbox, raids and the hub |
| `tools/grim_textures.py` | Darkens and desaturates kit textures on import (see [CREDITS.md](CREDITS.md)) |

Collision layers: 1 world, 2 player, 3 enemies.

## Tests
Run each from this folder with Godot's console executable:
```
godot --headless --path . -s res://tests/smoke_test.gd      # player combat, effects, lock-on, first enemy
godot --headless --path . -s res://tests/roster_test.gd     # crossbow aim and lock, trooper wall stun, tough flees, officer
godot --headless --path . -s res://tests/raid_test.gd       # seeded layouts over 600 seeds, navmesh reachability, raid flow
godot --headless --path . -s res://tests/campaign_test.gd   # Hold and flips, crew experience and wounds, smith, saves, hub, dialogue
```
"Parameter material is null" lines at exit come from Godot's headless dummy renderer and are harmless.

**Bot playthrough** (`tests/bot_playthrough.gd`): plays whole raids through the real input actions to find stuck spots and soft-locks. It aims by locking on, since there's no mouse in headless runs. Each seed is played at normal damage; if the bot dies, the seed is replayed invulnerable to check the raid can be finished at all.
```
godot --headless --fixed-fps 60 --path . -s res://tests/bot_playthrough.gd -- --seeds=10
```
Options: `--first=S`, `--districts=quays,saltmarket,tanners_row`, `--scale=X` (damage taken; 0 = invulnerable only). Set `BOT_DEBUG=1` for a trace every 2 s.

## Next cycle
The prologue breakout, flashback runs, skill trees and gear tiers, the other crew members (Nell, Oddo, Ravel), reprisals and factions, tier 2 (Low Town), and menus and settings.
