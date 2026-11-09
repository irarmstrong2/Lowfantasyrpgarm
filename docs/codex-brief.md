# Brief for Codex: Brenner's look, a balance check, new enemies

Follow AGENTS.md in the repo root. Another agent may be editing at the same time, so make small edits, stage only your own files, and don't push. Do the three parts in order and commit each one separately.

## 1. Make Brenner look like a disgraced sergeant
**The problem.** Hask Brenner is a disgraced sergeant of the palace guard who escaped his cell the night before his hanging. In game he looks like a clean, cute toy knight:
- He's the stock KayKit Knight with the helmet hidden (`scripts/story/crew_data.gd` "brenner", and the `Body/Model` node in `scenes/player.tscn`).
- The Varn footman and officer use the same Knight model (`scenes/enemies/footman.tscn`, `officer.tscn`), so he reads as one of the enemy.
- The KayKit models are chibi: big round heads, dot eyes. Everyone looks cute.
- **Already tried and rejected as too small to notice:** a dirt and rust shader on his armour, a torn cape, a scraped shield, and heads shrunk by 20%. Don't repeat these.

**What's wanted.** At the raid camera, he must read at a glance as a grim, worn, dishonoured man and clearly not a Varn soldier. That likely means new character models: a free (CC0) set with realistic proportions and a humanoid rig.
- **Before building:** show the user two stills, Brenner and a Varn footman in the new set, one at the raid camera and one close up. Include the licence and how big the swap is. Wait for a yes.
- **After the yes:** swap the models in behind `scripts/character_model.gd`, which every player, enemy and NPC script goes through. Map the animation names it uses (e.g. `1H_Melee_Attack_Chop`, `Dodge_Forward`, `Blocking`, `Death_A`) to the new set's clips. Keep `gear`, `hidden_parts` and `tint` working. Gameplay (hitboxes, timings, damage) doesn't change.
- **Credit** the new assets in CREDITS.

## 2. Balance check
Run one bot batch, then change numbers only.
- **The batch:** `tests/bot_playthrough.gd` with `--seeds`, `--districts` and `--difficulty`, covering 10 seeds × the 6 districts × Recruit, Sergeant and Veteran. Run it once, in the background, logged to a file.
- **Targets (raids won):** Recruit 90% or more, Sergeant 70–80%, Veteran 50–60%.
- **If off target, tune only these:**
  - `Campaign.DIFFICULTIES` in `scripts/autoload/campaign.gd`;
  - enemy `.tscn` stats;
  - district `pool` weights in `scripts/raid/district_data.gd`.
  Run one confirming batch after tuning.
- **Also:** teach the bot the Quays operation (the dispatch chest and hold, and the checkpoint) in `_next_goal()`, so Strand's fight gets tested.
- **Report:** a before-and-after table of win rate, raid time and health left for each difficulty.

## 3. Three new enemies from the existing KayKit models
Each new enemy needs:
- a `.tscn` and a short script on `EnemyBase` (`scripts/enemies/enemy_base.gd`), following the gang tough and shock trooper pattern;
- an entry in `ENEMIES` in `scripts/raid/raid_section.gd`;
- names in `ENEMY_NAMES` and `ENEMY_ONE` in `scripts/ui/raid_briefing.gd`;
- a place in the district pools;
- a spawn-and-fight check in `tests/smoke_test.gd`.

If part 1 replaced the models, build these on the new ones.

The three enemies:
1. **Varn shieldman** (Knight with `Rectangle_Shield`, no cape).
   - Blocks blows from the front, then hits back with a shield bash for 12.
   - Hits from behind, Brenner's shove and Nell's kick all break his guard.
   - Pools: Saltmarket, Weavers' Steps.
2. **Shambles butcher** (Barbarian with `1H_Axe` and `1H_Axe_Offhand`, no hat).
   - A quick three-cut flurry, 8 damage each, with low poise.
   - Pools: the Shambles, Tanners' Row.
3. **Commission clerk** (Mage with the hat and staff hidden and the spellbook shown; no magic).
   - Keeps his distance and blows a whistle. If he's still alive after 6 seconds, two footmen arrive.
   - At most one per ambush.
   - Pools: Quays, Candle Lane.

## Checks
- **Suites:** run once each: `scripts`, `smoke`, `raid`, `roster`, `prologue`, `flashback`, `quays`.
- **Renders:** one of each new enemy in a raid.
- **Docs:** update the enemy and balance sections of `docs/design.md` and the README.
