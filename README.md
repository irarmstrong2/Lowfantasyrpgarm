# Corvasse

A grimdark isometric action roguelite in Godot 4.7.

A year ago the harbour city of Corvasse fell to the Varn in a single night, and someone opened the gate. You play Sergeant Hask Brenner, broken out of the hangman's cells. You take the city back one district at a time, uphill, with raids from a burned-out bathhouse. The story and the rules are in [docs/story.md](docs/story.md) and [docs/design.md](docs/design.md).

**Run it:** double-click `play.bat` to start at the title screen. Or, to work on it in the editor, open Godot (`Downloads\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64.exe`), choose **Import**, pick this folder's `project.godot`, and press **F5**. Saves go to `%APPDATA%\Godot\app_userdata\Corvasse\save.json` and settings to `settings.cfg` beside it. `scenes/sandbox.tscn` is a combat test arena with every enemy type (F6 with it open).

**New campaign** offers **Begin on Thursday** (the opening cards, then the playable breakout) or **Skip to the Old Baths** for when you've played the breakout before.

Brenner keeps the stock KayKit Knight head shape, haircut, mouth and body proportions, with the approved darker brown-grey hair and a pale healed scar across one eyebrow and cheek. Equipment follows his earned armour and weapon stages; upgrades never reshape his head. His starting tunic uses dull cast-off cloth with a patched, worn surface and a damaged hem; the later mail and plate retain their existing shapes. District officers have clearer coats and history props; Sorn carries a cleaver, and Kask carries her wall shield through the existing attack animations. The crew's alternate weapons grow broader and darker across their four tiers; Oddo carries his maul head-up.

The Outlaw's leather line is a complete four-stage hooded outfit on the same rig. It replaces plate clothing and the heavy cape, with its own plain round shield; swapping back restores the heavy set.

The Rusted heavy set shows only its door-plank shield; switching armour restores the later heavy or leather shield correctly.

Inventory and pickup previews now use the approved equipped axe, hooks, maul, cane and Brenner sword tiers. Oddo's bill also displays as a bill. These previews reuse the existing weapon geometry and finish.

Heavy and leather armour previews now show the actual four-stage garments, using static torso, belt, shoulder and cowl pieces from the worn outfits.
The first two heavy-armour previews have plain cloth over the medal area and a fitted rope belt; the worn model and the other six previews are unchanged.

Each district now has a trade or civic landmark within an existing fixture's footprint, distinct supply stores and dressed dispatch chests. Notice boards, courier satchels, breakable crates, alarm ropes and chained prisoners have fitted art; named lieutenants wear a ridged helmet and short ochre mantle. These additions keep the existing paths and interactions.
The twelve district landmarks now have taller silhouettes, with smaller trade fixtures replacing eligible props in each section; the Keep has a higher carved throne and wider banners.
The six dispatch chests can be distinguished while sealed by district-specific tally boards, hide bindings, cloth, ironwork, paybooks or register bands.
The courier satchel now sits in a larger, darker, irregular blood pool that remains visible at the raid camera.
Halm wears fitted signets on both fists, giving each hand a gold accent at raid distance.
Earned shield trophies now meet the plank surface at Rusted instead of sitting behind its boards.

Rescued prisoners now walk away using the existing character and animation. Their short route stays within the current section and checks the existing obstacles; the original rescue reward is unchanged.
The route also works from the newer event positions, using ordinary walkable floor instead of the restricted spots reserved for large props.
The prisoner visual now detaches during the dedicated release event, before its old placeholder is deleted; unused clothing-material references are also cleared for clean rendering cleanup.
Raids have street life: a few townsfolk who cower or flee when a fight starts, a gibbet, Varn edict boards and a barricade or burned cart in occupied districts, and in freed ones people who stay, the uprising's chalk mark, its green banner and its broadsheet on the notice board. In a contested district one of them throws a stone for you when you're hurt. The Gazette reports what each raid did, in the Commission's voice and the bread line's.
Street edicts reuse the approved timber, paper and sealed-order finish, with their existing headings retained on the top rail. Burned carts give off small grey wisps using the existing smoke effect.
Street gibbets reuse the gallows' timber and fitted noose finish; their existing figures still sway, and the original TRAITOR placard now hangs clear of the torso.
Uprising banners reuse the kit's cloth inside their original bounds, with the current symbol painted directly on the folds and a plain green back. Wall marks keep their original strokes and words with a matte chalk finish.
The gallows has a braced timber scaffold, hinged trap boards and three hooded civilians whose poses follow hanging, rescue and escape.
Informers wear plain coats and flat caps, hold a sealed letter, and have signs and details for their own trades. Their stock heads remain intact through kneeling, hanging, running and walking away.
Rebellion stores have sealed sacks on fitted timber pallets, revealing torn bags and shallow floor spills when opened. The Shambles keeps its wrapped salt rations; Lindenhall also has its officers' wine.
Armoury racks show upright pikes, with the approved bill polearms in the Outer Ward, behind linked chains and padlocks. Opening leaves empty timber frames through the existing interaction.
Townsfolk wear dock-work vests, Low Town work aprons, terrace servants' clothing or plain Citadel tunics. Their stock faces, bodies and reactions remain; the fitted cloth follows the existing rig when they sit or run.

The duellist, harbour warden, Tallow lad and pavisier now have their approved role-specific clothing and equipment on the existing rigs: fencing coat and blade, oilskins and boathook, smock and clay pots, and a tall painted pavise.
Tallow's fitted flat cap, dull auburn hair and subtle surface stubble distinguish him from Brenner while retaining his existing face shape and Rogue rig.
Repeated costume and prop finishes now share materials by exact colour and culling mode, preserving the existing appearance while reducing duplicate material instances.

The Quays' existing dock surfaces have dark brine-soaked patches around loading areas, dull broken salt residue and damp staining near the ground. The finish follows wet weather without adding props or changing the current models and paths.

Candle Lane's chandlery floors carry dirty wax spills and trodden grease around the existing tubs and worktables, fitted to each generated workshop. Plank joints remain visible under the old tallow.

Weavers' Steps has old blue dye stains and dragged runoff around the dye works' existing vat rows. The finish follows the workshop layout and wet weather, leaving the other sections untreated.

The gaoler, Arlan, Coss, Wick and Pell's man now have 400-square KayKit portraits in their existing dialogue and stores slots. Jessen's portrait asset is ready; the journal's existing identity gate still conceals it while she is known only by reputation.

## Controls
| Input | Action |
|---|---|
| WASD | Move. Brenner has weight: he takes a moment to get up to speed, skids when he stops or turns back, and leans into turns. |
| Shift | Sprint: 45% faster, drains 12 stamina a second with no regeneration, and won't start below 10 stamina. Run dry and you must let go before sprinting again. |
| Left click | Attack toward the cursor. Click again during a swing to chain up to 3 hits; the third is heavy. Out of a sprint it's a running thrust (18 damage, 18 stamina). |
| Space | Dodge roll. You can't be hurt for the first 75% of it, and it can cut short the end of an attack. Locked on, you roll any way while still facing the target, and with no direction held you step back. |
| Right mouse | Hold to raise the shield and walk at about half speed. A blow from within 70° of straight ahead costs stamina (80% of its damage) instead of health; at 0 stamina the guard breaks and you reel for 0.8 s. Raise it in the instant before a blow lands to parry: no cost, and the attacker loses 40 poise (a footman staggers). Unlocked, the shield turns to the cursor. Crossbow bolts can be blocked too. |
| F | Shield shove: 5 damage, 25 poise damage, drives the enemy back about 2 m. Costs 20 stamina. |
| Q / middle mouse | Lock on to the enemy nearest the cursor, and press again to release. While locked you face the target (strafing and backpedalling, a little slower going back), attacks aim at it, and the camera frames you both. |
| R | Bind wounds with a field dressing: rooted for 1 s, heals 40, and a hit cuts it short. 2 per raid (one more with the apothecary, one more with the infirmary). Clearing an ambush also gives back 15. |
| E | Interact: fire the stores, break the pens' locks, open strongboxes, sit in quiet rooms, use the hub's stations, talk to people |
| G | Hold to aim a fire pot (a ring shows where it lands and how wide it burns), let go to throw. The burst staggers, and the ground burns for 4 s. |
| V | Drink a flask: 10 health, and stamina comes back 60% faster for 20 s. |
| X | Throw a smoke bomb: every man within 4 m loses you and reels for 2 s. |
| B | Drink a bitter draught: all your stamina back at once. |
| C | Call in the crew (raids): whoever's at the Old Baths does one thing for you, once (twice with Vant's keyring). The briefing says who. |
| I | The stores in the Old Baths; your pack during a raid. |
| J | Journal, anywhere: quests, the case board, people, and the city. Pauses the game. |
| Tab | Raid map (in raids): what you've seen of the district, with the stores, the officer's yard and side rooms once glimpsed |
| Esc | Pause: resume, journal, settings, abandon the raid (counts as a failed raid) or leave a memory (costs nothing), quit to title |
| Space, 1 to 9 | In conversation: finish the line or move on; pick a numbered choice. Choices marked "will remember this" come up again. |

A gamepad works out of the box (Xbox names; PlayStation pads map the same): left stick move (analog), right stick aim, RT attack, LT block, A roll, B pack / stores, X interact, Y bind wounds, RB shove, LB sprint, R3 lock on, L3 call in the crew, d-pad up flask / down draught / left smoke / right fire pot, Back raid map (the journal outside raids), Start pause. In screens A accepts, B backs out and the d-pad moves between buttons. Prompts name pad buttons while you're using the pad.

Esc → Settings rebinds every action above except Esc and the conversation keys (keys and mouse only; pad buttons stay), and has volume, fullscreen, screen shake, damage numbers, and amber attack telegraphs for colour-blind players. The title screen has the same settings.

## The loop

Each raid district has its own night lighting and character fill to keep figures readable while preserving the city's grim atmosphere.
Saltmarket, Tanners' Row and the Shambles also carry local surface wear from their trades.
The breakout's loose sword and door boards match Brenner's stage-zero equipment.
The twelve district officers have individual faces, hair and history-related costume pieces on the existing rig. Their primary swords keep the existing grips and reach; Ferren's crossbow, Sorn's cleaver and Dask's tallow appear in hand for their existing secondary attacks. Kask carries her wall shield on her back.

**The Quays operation:** its three victories now have different jobs. At Hold 3, burn the three supply stacks and clear the cellar rearguard. At Hold 2, seize Strand's dispatch chest in the counting house, hold for fifteen seconds and defeat the three-soldier counterattack, then clear the rearguard. At Hold 1, break the customs checkpoint and fight Strand with his footman and crossbowman in the customs yard. His telegraphed orders coordinate his idle guards; a shield shove interrupts an order, and he is exposed while calling it and recovering. Kill his guards and he loses that command. The whole squad must fall before extraction. Strand's duty roster and Named gear come from this final fight; successful extraction frees the Quays and later reprisals use replacement troops. Losses repeat the same stage. Later raids pass the burned-out stores.

**The rebellion's jobs:** every other district's operation has at least one job with people at stake (see docs/design.md, "Every district's operation"). At a **gallows**, three named condemned drop one by one while the garrison stands unless you cut their ropes; each one hanged costs the people and is named in next week's Gazette, and a lost raid hangs them all. An **informer** with a trade waits behind his guards: hang him from his own sign, let him run to the Commission, or keep him as your own (his word shows the side rooms on later raids). **Bread** breaks open a granary's stores for the bread line, each bringing the quartermaster's men; the **armoury** breaks open weapon racks while the garrison counterattacks, and makes the district's next reprisal less likely. What happened goes on the raid report and into the week.

0. **The opening:** five narrated cards, then "Thursday", the breakout from the customs house cells. Each room teaches one thing: moving (the cell), striking and reading a blow (the guardroom), locking on and the crossbow's line (the archive, where Brenner takes his own case file), then a free fight with dressings, sprint and the shield (the yard). Blows land softer here, and dying restarts the room you were in.
1. **The Old Baths (hub):** the map table, the crew board (the crew dossier), Pell, and services unlocked by freeing districts. Bought improvements dress the existing work areas with cots and boiled-water supplies, a lit forge and bellows, and charts with runners' notes. The smith comes first. A gold diamond over someone means they have work for you; a teal tick means a quest to hand in. The tracker in the top right follows the tracked quest and one errand.
2. **The map table:** opens the journal's City page. Pick a Varn-held district to read its briefing: the officer, the objective, the enemies to expect, a rumour, and the quests the raid would advance. Send a crew member who isn't wounded; while the Tallow deal stands, Q sends the raid quiet (fewer men, strikes from behind count, no Varn notice, lighter strongboxes). If nobody is fit to go, the briefing offers to lie low for a week.
3. **The raid:** a seeded district, behind a card with the district, its officer and a tip while it builds.
   - **The hand-built districts:** the Quays and Saltmarket are built by hand and open (`scripts/raid/district_maps.gd`).
     - Every place is there on every raid, with outdoor places meeting without walls and the city running on past the edge.
     - Each of the three raids takes its own route, and a quest job can have its own route too.
     - Guards stand at posts and walk patrols before you arrive, and reinforcements come through doors.
   - **The other districts** build seeded rooms until their own maps come, one at a time.
   - **Sound and look:** each city tier has its own raid and ambush music, each district its own background sound, and Codex is giving each district its own night.
   - **Garrisons:** each district has its own (customs men on the Quays, salt guards in Saltmarket, gangs in Tanners' Row, duellists on the Terraces, shieldmen and pavisiers in the Citadel).
   - Ambushes lock the gates until they're cleared.
   - The Commission's hunter, Inquirer Morrow, wears a dark travelling coat, broad hat and paper satchel. Each survived raid adds visible wear: sword-hand wraps, then a shin brace, then a cheek scar and torn coat tail; his warrant is a sealed packet.
   - Quiet rooms offer 1 of 3 Advantages for this raid only.
   - Strongboxes hold coin.
   - Do the raid's job and the officer's yard unbars: fire the three supply stacks, or, while A Name in the Pens asks for it in Saltmarket, break the three locks on the salt-shed pens and hold the sheds for twenty seconds while the prisoners get out.
   - Clear the yard, then slip out through the cellar hatch. Its chained wooden doors open and its lantern brightens when the exit is ready; a teal marker points to it.
   - Low Town's raids (the Shambles, Weavers' Steps, Candle Lane) open once two Waterside districts are free; their garrisons bring the Varn grenadier, whose fire pot shows a ring where it will land.
4. **Results:** back at the Old Baths, the raid report shows the Hold, the coin and where it came from, experience, quest updates and Varn notice. Then the week's Gazette: the hanging, a proclamation that grows harsher with Varn notice, fixed prices, and rumours from the bread line.
   - **Win:** −1 Hold on the district, plus coin and experience. A district at 0 Hold is free and unlocks its service.
   - **Lose:** the crew member is wounded for 2 raids (less with the apothecary and the infirmary), may keep a scar, and the run's loot is lost.
   - **Either way:** a week passes, Varn notice rises (not for a quiet raid), and the Commission hangs someone.
5. **Items:**
   - **Gear:** weapon, armour and trinket, in tiers from Rusted to Masterwork; the smith reforges worn pieces a tier for coin. Brenner's sword and heavy armor develop heavier silhouettes independently, and he wears trophies from officers he has defeated. Officers always drop a piece, and their **Named** piece the first time each one falls (Strand's tally-stick, Ferren's bracer, Varga's lucky penny). Shock troopers sometimes drop one.
   - **Kit:** the briefing fills three belt slots with fire pots, flasks, smoke bombs and bitter draughts from the stores; field dressings come every raid as before.
   - **Valuables** come from strongboxes and officers. They ride in the pack, which is lost if the raid fails, and sell to Pell's man at half their worth (spare gear too) or, once Saltmarket is free, to the fence at full worth.
   - **Pell's man sells as well** (the quartermaster): six pieces of gear a week, from the crew's weapon lines (second weapons among them), both armour lines and charms, at two and a half times their worth. Rusted and Issue from the start, Forged once a Low Town district is free, Masterwork once a Terraces one is. The fence's piece of the week joins the stock once Saltmarket is free, and the apothecary's shelf (flasks, smoke bombs, bitter draughts) once Tanners' Row is. The stock turns over after every raid.
   - **Keepsakes** are story items with a close-up you can turn; evidence pins to the case board.
6. **Skills:** the crew dossier holds each crew member's three branches of six (Brenner's are Shieldwall, Veteran and The sword). Each node needs the one before, and the sixth also needs level 10 and costs 2 points; a point comes with each level and each flashback, and resetting is free in the Old Baths.
   - **Moves:** four nodes per crew member unlock a move rather than a number. They use the same gestures for everyone:
     - hold attack for a charged blow;
     - F after a parry or catch for a follow-up;
     - attack late in a roll;
     - F while locked on for a reach move;
     - hold block for a stance.
   - **Examples:** Brenner's shield bash and overhand chop, Nell's slip and thrown knife, Oddo's shield hook and set haft, Ravel's powder cut and bleeder.
   - **On screen:** move nodes look different on the board, a Moves strip lists what's learned, the briefing names them, and each shows a tip the first time it's used.
   - **Prices:** the smith reforges for 60 / 150 / 300 a step, Pell's man asks three times worth, and officers drop gear a tier below their district's.
7. **Difficulty:** Recruit, Sergeant or Veteran, chosen at New campaign and changeable in Settings.
   **The crew:** Nell Quarry joins after A Name in the Pens: paired knives, two rolls in a row, a catch (a parry with no shield) instead of a block, extra damage from behind, and her own skill tree. Oddo Lenk (a bill, out of Tanners' Row's conscript pens) and Master Ravel (a bone saw and a belt of bottles, found through his Commission file) join by side quests. The briefing's crew cards pick who goes (click, or the number keys).
   **Reprisals and factions:** once Varn notice reaches 3, a free district can be retaken at a week's end (more likely with high notice and low spirits among the people); its service stops until you drive them out. The Old Council's man and the Tallow Men's runner come to the Old Baths with offers; standing with each shows on the People page.
8. **Quests:** the main chain runs Thursday → A Roof Over Us → Bread and Stores → Free the Quays → A Name in the Pens (free the prisoners in Saltmarket's salt sheds; Nell Quarry comes to the Old Baths) → The Lad on the Stair → The Terraces → The Citadel → The Trial, with A Word from the Terraces when the Council's man comes. The errands are Pell's Flour, The Smith's Price, The Conscripts (Oddo), The Physician (Ravel) and Mother Grist's Regards. Steps move on from prologue beats, talking to people, stores fired and kills on raids (counted live), raid jobs, raid wins, and freed districts.
9. **Flashbacks:** once the evidence for a memory is pinned to the case board, **Remember** it there or **Sit and remember** by the Old Baths fire. The first is the keep stair, unlocked by Captain Strand's duty roster (he drops it the first time he falls). It plays the Night of the Gate as Brenner tells it: three waves up the stair with his narration, then a closing card ("That's how he tells it."). The first telling gives 150 experience and a skill point. Falling tells that wave again; Esc → Leave the memory goes back with nothing lost; no week passes. The second is **the keep stair as it was**, once Brenner has told it his way and the treasury clerk's statement is pinned (Lieutenant Varga drops it the first time he falls). It's told cold and grey: he leaves Pim Arlan to hold the stair, walks the gallery to the open treasury and fills his coat from three strongboxes, gets past the Varn scouts who come in behind him, and goes out by the side passage past the stair, where the lad has thrown down his sword and the duke lies on the steps ("That's how it was."). Blows land at full strength, and a fall tells it again from the scouts.
10. **Saves:** three save slots (`user://saves/slot_1.json` to `slot_3.json`), saved after every raid and conversation, with play time. The title screen offers Continue (the latest), Load and New campaign (which asks for a slot, and warns before replacing one). An old `save.json` moves into slot 1 on first run, kept as `save.json.bak`. Saves from before the story still load; they pick up at Bread and Stores, as if the breakout had been played. A save with the Quays already free gets Strand's roster on the next visit to the Old Baths, and one with Tanners' Row free gets the clerk's statement.

## Layout
| Path | What |
|---|---|
| `scripts/player.gd`, `scenes/player.tscn` | Player: momentum and lean, combo, directional rolls, sprint, shield (block, parry, shove), stamina, hit-stun, lock-on, interaction, raid modifiers |
| `scripts/character_model.gd` | KayKit character wrapper: gear, faction tint, AnimationTree (2D locomotion blend with strafes and backpedal, upper-body shield layer, one-shot actions), hit flash and wind-up glow |
| `scripts/camera_rig.gd` | Hands the view between the explore and lock-on cameras; the explore camera leads your movement and eases back while sprinting |
| `scripts/enemies/` + `scenes/enemies/` | `EnemyBase` (elites included) plus the footman, crossbowman, shock trooper, gang tough, grenadier, shieldman, butcher, clerk, skirmisher, harbour warden, Tallow lad, duellist, pavisier, officer and Morrow |
| `ai/trees/*.tres`, `ai/tasks/*.gd` | LimboAI behavior trees (editable in the LimboAI editor tab) and the custom tasks they use |
| `scripts/raid/` | `RaidGenerator` (seed → layout → build), `SectionTemplates` (8×8 text layouts), `DistrictData`, `RaidKit` (batched kit geometry), sections, gates, depots, the pens (`pen.gd` cages, `pens_job.gd` locks and the hold) and the exit |
| `scripts/autoload/` | `Campaign` (long-term state, reports and saving), `Story` (quest progress, case-board evidence, who you've met and what they remember, first-time tips), `Raid` (the current run and Advantages), `Settings` (saved settings, Music and SFX buses), `Pause` (Esc and J anywhere), `Fx` (shake, particles, numbers, barks), `Sfx` (pooled sounds), `Music` (music by mood, ambush drums, stings, ambience loops) |
| `assets/audio/music`, `assets/audio/ambience` | Tracks and loops, named for what they're used for (e.g. `raid.mp3`, `combat.mp3`, `wind.wav`); see [CREDITS.md](CREDITS.md) |
| `scripts/autoload/items.gd`, `scripts/items/` | `Items` (worn gear, the stores, kit, valuables, keepsakes, the raid pack), `ItemData` (every item), `ItemModel` (models, tinted by tier), the fire pot |
| `scripts/story/skill_data.gd` | The skill tree |
| `scripts/story/story_data.gd` | The written story content: quests and their steps, evidence, people, tips, proclamations and rumours |
| `scripts/old_baths.gd` | The hub: the room, its stations and markers, the report on return, Pell's welcome |
| `scripts/ui/` | `UiTheme` and `UiScreen` (the shared look, and pausing behind a blur), the journal, dialogue window, raid briefing and report, Gazette, crew dossier, smith, pause and settings, HUD frame, quest tracker, tips, world markers, raid map, district card, opening cards and the title screen |
| `scripts/cutscene/` | Story scenes: `ScenePlayer` (shots, letterbox, words, name cards, hold to skip), `SceneData` (the opening, and the journal's list), `OfficerScenes` (each named enemy's entrance and fall, from compact data) and `RaidScenes` (plays them in a raid's own world with the fight frozen) |
| `scripts/prologue/`, `scenes/prologue/`, `scenes/intro.tscn` | The opening cards and "Thursday": a fixed layout built by `RaidGenerator` from its own room templates |
| `scripts/flashback/`, `scenes/flashback/` | Flashbacks: the keep stair (its rooms, waves and narration), the keep stair as it was (`keep_stair_honest.gd`: the gallery, the treasury, the scouts and the way out; `posed_model.gd` holds a character in one frame of a clip) and the memory look, warm or cold (`memory_overlay.gd`, `shaders/memory.gdshader`); the closing card is `scripts/ui/memory_card.gd` |
| `dialogue/` | Pell, the smith, Nell, the fire ("Sit and remember") and the prologue (Dialogue Manager); conditions and `do` lines call `Story` |
| `scenes/player_rig.tscn` | Player, cameras and HUD, shared by the sandbox, the prologue, raids and the hub |
| `docs/mockups/` | The approved screen mockups the UI is built from: `index.html` (cycle 2, 16 frames) and `cycle3.html` (11 frames) |
| `tools/grim_textures.py` | Darkens and desaturates kit textures on import (see [CREDITS.md](CREDITS.md)) |

Collision layers: 1 world, 2 player, 3 enemies.

## Tests
Run each from this folder with Godot's console executable:
```
godot --headless --path . -s res://tests/scripts_test.gd    # every script and new scene compiles (quick first check)
godot --headless --path . -s res://tests/music_test.gd      # each mood has a track, ambush drums come and go, ambience fades
godot --headless --path . -s res://tests/items_test.gd      # gear, the belt, the raid pack, selling, the fence, saves, skills, the quartermaster
godot --headless --path . -s res://tests/wardrobe_test.gd   # Brenner's equipped looks, Varn uniforms and flashback appearance
godot --headless --path . -s res://tests/moves_test.gd      # each learned move fires from its gesture, unlearned ones don't, taps still start the combo
godot --headless --path . -s res://tests/stairs_test.gd     # the Weavers' Steps stairs can be climbed, and their rails keep you off the roofs
godot --headless --path . -s res://tests/smoke_test.gd      # momentum, combat, effects, lock-on strafe and rolls, shield, sprint, first enemy
godot --headless --path . -s res://tests/roster_test.gd     # crossbow aim and lock, trooper wall stun, tough flees, officer
godot --headless --path . -s res://tests/raid_test.gd       # seeded layouts over 600 seeds, navmesh reachability, raid flow, the pens job
godot --headless --path . -s res://tests/quays_test.gd      # three Quays stages, retries, counterattack, Strand's orders and rewards, liberation and reprisals
godot --headless --path . -s res://tests/story_test.gd      # the quest chain, live raid counts, raid jobs, rewards, markers, flashbacks, saving
godot --headless --path . -s res://tests/campaign_test.gd   # Hold and flips, wounds, smith, reports and Gazette, saves old and new, hub, briefing, district card
godot --headless --path . -s res://tests/prologue_test.gd   # the breakout room by room, its checkpoint, into the Old Baths and Pell's welcome
godot --headless --path . -s res://tests/flashback_test.gd  # the keep stair memory wave by wave, retelling, its card and reward, leaving it, Nell's first talk
godot --headless --path . -s res://tests/flashback_honest_test.gd  # Varga's statement, the case board, the keep stair as it was: strongboxes, scouts, retelling, card, leaving
godot --headless --path . -s res://tests/slots_test.gd     # save slots: paths, the old save's move, summaries, Continue's pick, play time, overwrite
```
"Parameter material is null" lines at exit come from Godot's headless dummy renderer and are harmless.

**Screens** (`tests/render_screens.gd`): renders every story and menu screen to PNGs, to compare with `docs/mockups` after UI work. It needs a window, so run it without `--headless`:
```
godot --path . --resolution 1600x900 -s res://tests/render_screens.gd -- --out=C:/temp/screens
```
Add `--only=story` for just the pens, the keep stair and Nell (shots 26 on), or `--only=crew` for Nell in the crew: the briefing's crew choice, her dossier and her HUD (shots 34-36).

**Bot playthrough** (`tests/bot_playthrough.gd`): plays whole raids through the real input actions to find stuck spots and soft-locks. It aims by locking on, since there's no mouse in headless runs, and takes crossbow bolts on its shield when it has the stamina. Each seed is played at normal damage; if the bot dies, the seed is replayed invulnerable to check the raid can be finished at all.
```
godot --headless --fixed-fps 60 --path . -s res://tests/bot_playthrough.gd -- --seeds=10
```
Options: `--first=S`, `--districts=quays,saltmarket,tanners_row`, `--difficulty=recruit,sergeant,veteran`, `--objective=pens` (the pens job instead of the stores), `--scale=X` (damage taken; 0 = invulnerable only), `--crew=nell` (who goes; without a shield the bot rolls and catches instead). Set `BOT_DEBUG=1` for a trace every 2 s.

**Quays balance playthrough** (`tests/quays_playthrough.gd`): exercises the actual three campaign operations with normal damage, rather than the generic depot raid. It records the approach, dispatch counterattack, resources on reaching the yard, damage, duration and Strand's orders. `--loadout=campaign` uses starter Brenner for raids one and two, then level 2, an Issue sword and Braced for raid three. `--loadout=starter` keeps all three at level 1. No normal run skips fights or grants invulnerability.
```
godot --headless --fixed-fps 60 --path . -s res://tests/quays_playthrough.gd -- --stages=1,2,3 --seeds=8 --difficulty=recruit,sergeant,veteran --out=C:/temp/quays-results.json
```
`--arena=1 --stages=3` separately tests Strand's yard from full health, bypassing the approach; these results are labeled as arena runs. `--interrupt=1` adds normal shield-shove attempts against his orders. Without `--headless`, `--screens=DIR` captures live fights. Strand now has 270 health, longer melee tells and recovery openings, a distinct command ring, and a two-guard squad even on Veteran.

## Next cycle
The street gibbet now poses its existing figure with dangling limbs beneath the rope; matched views and checks are in `docs/play-art-fixes-review.md`.
Oddo and Ravel's portraits are rendered from their playable models, including their actual tint, clothing and equipment.
The authored Quays now has timber and stone fronts, roof pieces, cranes, net racks, mooring skiffs and bollards on its existing footprints. See `docs/play-art-fixes-review.md` for matched renders and the renderer-based `quays_cells_art_test.gd` check.
Reinforcement doors, Strand's one-handed customs sabre and the five Quays enemy looks now accompany that trade pass. The Old Baths' people have work clothes and Wick's stocked cart; the five former drawn item shapes have standalone assets. District nights and the remaining upper-city surface finishes are recorded with matched game captures in `docs/art-continuation-review.md`.
The opened Quays has a roofed backdrop and resized doors fitted to full-height and cutaway walls. Floor rubble no longer crowds the Old Baths forge, and selected procedural rooms omit misplaced decorative debris; matched captures and the remaining cover-placement handoff are in `docs/14c-clutter-review.md`.
Done since: the tracker leads with each raid's next step and a marker points to it; envoys call while a deal stands, and you can keep it at a price or end it; Nell's first memory, the postern, as she tells it (a harbour strongbox has the watch log once she's given her account); and the bot plays all three Quays operations, with a balance pass on Strand. Since then the whole city is playable: tiers 3 and 4, Marshal Haldt in the Keep, the trial and its endings, losing when the people break, escalation, hangings of people you know, four new enemies (shieldman, butcher, Commission clerk, skirmisher) and their shouts, officers' words and letters (see docs/design.md, Fifth cycle). Since then: Oddo Lenk and Master Ravel joined, Nell's honest postern memory, the Council selling you out, and the systems in docs/design.md's Sixth and Seventh cycles. Next: not yet chosen.
