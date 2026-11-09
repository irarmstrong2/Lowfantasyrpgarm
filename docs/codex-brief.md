# Brief for Codex (the artist): Brenner's look, then dressing the new enemies

Follow AGENTS.md in the repo root. You're the artist and Claude is the coder. Make small edits, stage only your own files, and don't push. Commit each part separately.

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

## 2. Dress the new enemies (after part 1)
Claude is building three new enemies' behaviour on placeholder KayKit parts:
- a Varn shieldman who blocks from the front;
- a Shambles butcher with two axes;
- a Commission clerk who whistles for reinforcements.

Once part 1 settles the character set, give each a look that reads at the raid camera, set apart from the footman and from each other. Edit only their `Body/Model` settings and assets: `scenes/enemies/shieldman.tscn`, `butcher.tscn` and `clerk.tscn`.

## Checks
- **Suites:** run once each: `smoke`, `raid`, `prologue`, `flashback`, `roster` (commands in AGENTS.md).
- **Renders:** a before-and-after pair at the raid camera for Brenner beside a footman, one at the Old Baths, and one of each new enemy.
- **Credits:** add the new assets to CREDITS.

## 3. District cards for the Terraces and the Citadel
Six new districts borrow lower districts' card pictures for now (`card` in `scripts/raid/district_data.gd`): Goldsmiths' Walk, the Bourse, Lindenhall Gardens, the Outer Ward, the Treasury and the Keep. Paint each one its own card in the same style as `assets/ui/districts/*.jpg`, then point `card` at it.

## 4. Dress the new enemies
New enemies built on placeholder KayKit parts; give each a look that reads at the raid camera:
- `scenes/enemies/shieldman.tscn`: a Varn shieldman with a tower shield (placeholder: Knight, Spike_Shield, grey tint).
- `scenes/enemies/butcher.tscn`: a Shambles butcher with two cleavers (placeholder: Barbarian, two 1H axes, no hat).
- `scenes/enemies/clerk.tscn`: a Commission clerk with a ledger and a whistle, not a fighter (placeholder: Mage, spellbook, no hat or cape).
- `scenes/enemies/skirmisher.tscn`: a hooded Varn skirmisher with a long knife who circles behind you (placeholder: Rogue_Hooded, knife, blue-grey tint).
- Oddo Lenk (`scripts/story/crew_data.gd` "oddo", and his Old Baths figure in `scripts/old_baths.gd`): a conscript of the wall with a polearm (placeholder: Barbarian with the two-handed axe, no hat). He needs a bill (axe head, hook, spike on a long haft) and a portrait in `assets/ui/portraits/oddo.jpg`.
- Master Ravel (`scripts/story/crew_data.gd` "ravel", and his Old Baths figure in `scripts/old_baths.gd`): the palace physician with a bone saw and a belt of bottles (placeholder: Mage with the wand, no hat). He needs a saw and a portrait in `assets/ui/portraits/ravel.jpg`.
