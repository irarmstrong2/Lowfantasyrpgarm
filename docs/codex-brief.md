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

## 5. Brenner: from condemned man to the hanged man come back (approved by the user)
**The problem.** The current wardrobe pass recolours and scales the stock Knight per tier, so Brenner still reads as a tidy knight, and better tiers look *promoted*. He must never get shinier. Each tier makes him heavier, darker, more scarred and more trophied: hunted at first, the hunter by the end. The colour runs rust → grime-brown → soot-black, with one blood-red accent (the rebel sash, kept throughout). His face stays bare all the way: his revenge is personal, and he must be recognisable at the raid camera.

**Four stages, keyed to his armour tier** (`Items.wearing("brenner").armour.tier`, 0–3; Named pieces use the Issue look, as `character_wardrobe.gd` already does). The weapon tier drives the blade.

| Tier | Item names (in game now) | Body | Shield / blade |
|---|---|---|---|
| 0 | Condemned's jerkin, Gaoler's sword | Prison shirt and padding, a broken shackle and chain on one wrist, bare head, stubble | A plank from a cell door with the bolt still in it; a rusty guard sword with the palace crest scratched off |
| 1 | Dead man's jack, Dead man's sword | Varn pieces stripped off the dead, crests burned off: one Varn pauldron, a jack, bandages | A Varn shield with its badge hacked out |
| 2 | Pitch-black mail, Blackened blade | Mail blacked with pitch so it never shines; a torn hooded mantle instead of a knight's cape | Shield with a Commission seal nailed to it; a blackened blade |
| 3 | Defaced plate, Headsman's falchion | Heavy plate taken from Varn officers, blackened, broader and hunched; the noose from the Thursday he escaped, knotted at his neck or worn as a sash | Shield painted with the gallows mark; a heavy falchion |

**How:** build it in your costume-parts system (`assets/costumes/costume_parts.gd`): parts on the existing rig's bones, not another recolour. Before building, show the user all four stages at the raid camera and one close-up, and wait for a yes.

**Trophies (wired already):** every officer Brenner kills leaves something on him. `scripts/fx/brenner_trophies.gd` hangs `res://assets/costumes/brenner/trophies/<district>.tscn` on the node named in its `TROPHIES` table: a bone such as `chest` or `spine`, or the `Round_Shield` mesh. Each entry's `look` says what the prop is (Strand's whistle on a cord, Sorn's meat hook on the belt, Aster's snapped plume on the shield rim, and so on). Make each as a small scene with its origin where it attaches. A missing prop is simply skipped, so add them one at a time. If a stage's shield replaces `Round_Shield`, keep that node name or tell Claude to change the table.

**Menace (wired already):** in Defaced plate the garrison shouts "It's him. The one they hanged." Nothing is needed from you here.

**Checks:** `wardrobe`, `smoke` and `items` suites; stills of all four stages; credit any new assets in CREDITS.

## 6. The breakout: a prisoner gets a sword (wired; needs props)
Brenner now starts the breakout (`scripts/prologue/prologue.gd`) with nothing: `Player.arm("chain")` hides the sword and shield, and he fights with unarmed punches (the shackle's chain wrapped round his fist) and a kick. He works his cell's bar loose, fights the gaoler, takes the gaoler's sword where he fell (`arm("sword")`), and tears a plank off his cell door for a shield (`arm("armed")`). These are the stage-0 pieces from part 5:
- **The shackle and chain** on his wrist: visible in the "chain" stage at least, ideally kept at stage 0 for the whole campaign.
- **The gaoler's sword on the floor:** the pickup uses `assets/weapons/sword_1handed.gltf` lying flat; a rustier version would sell it.
- **The cell-door plank:** the pickup sits on the cell door with no prop of its own yet; a loose plank there, and the door-plank shield in his hand at stage 0.

## 7. Twelve officers, twelve faces (voices and habits wired)
Every officer is the same Varn officer model with the same two-handed sword. Each now has a voice and a habit in code (`officer_signature` in `scripts/raid/district_data.gd`, behaviour in `scripts/enemies/officer.gd`). Give each one silhouette piece that tells their history at the raid camera, in your costume-parts system. Keep them Varn: the garrison's colours and steel, but personal.

| District | Officer | History (`officer_line`) | Look |
|---|---|---|---|
| The Quays | Captain Ebbe Strand | Tidy; counts everything, including the dead | Spotless coat, a tally board on his belt |
| Saltmarket | Sgt-Major Ulla Ferren | A crossbow and no patience | Salt-crusted greatcoat, a crossbow slung on her back (she shoots it) |
| Tanners' Row | Lt Joss Varga | Nineteen and terrified | Helmet too big for him, armour that doesn't fit |
| The Shambles | Capt Aurek Sorn | A butcher's son | A bloody apron over his armour, a cleaver at his hip (he chops with it) |
| Weavers' Steps | Maj Hesper Vane | Counts thread, coin and men | A red cord and a tailor's tape at her neck |
| Candle Lane | Capt Mirela Dask | Runs the lane like a chandler | A wax-stained coat, a lantern on her belt (she throws tallow) |
| Goldsmiths' Walk | Commissary Teodor Halm | Weighs every ring twice | Rings on every finger, a ledger on a chain |
| The Bourse | Paymaster Ines Corbel | Pays on time, with other people's money | A purse belt, coin pouches |
| Lindenhall Gardens | Col Reyk Aster | Billeted in a summer house, very polite | Dress uniform, a plumed helm |
| The Outer Ward | Maj Edda Kask | Holds the wall like a grudge | A scarred face, a heavy wall shield |
| The Treasury | Warden Ivo Vant | Counts the half-empty vaults | Prison grey, a big keyring, a lantern |
| The Keep | Marshal Corwen Haldt | Thinks the sword is clever enough | A black cloak, a greatsword, old scars |

The officer scene is shared (`scenes/enemies/officer.tscn`), and each raid spawns it with its district's data. Key the look on `signature.district` (the district id, e.g. `&"shambles"`), set on every officer the raid spawns. Show the user stills of each before building.

**Note for part 5 (from Claude):** Brenner's armour stage is now `Items.armour_stage("brenner")`: an ordinary piece shows its own tier, but a Named armour piece (Ferren's bracer, Sorn's apron) keeps the best stage he's earned, so he never steps back a look. `character_model._equipped_tiers()` reads it (a one-line change there), and `tests/wardrobe_test.gd` now expects the Named piece to keep the Masterwork stage. If you want each Named piece to add something of its own on top of his stage, that's welcome.

## 8. The light line: Outlaw's leathers (wired)
There's now a second armour line, `&"leathers"` in `scripts/items/item_data.gd`: Cutpurse's, Outlaw's, Smuggler's, Night leathers. It has less health than the jack line but a second roll, and no weight (mail and plate now slow the run and make rolls dearer). Brenner's earned stage (`Items.armour_stage`) only counts the jack line, so in leathers he shows the leathers' own tier. Please give him a leaner outlaw look for this line: dark oiled leather, a hood, no plate, keyed on `Items.wearing("brenner").armour.id == &"leathers"` and its tier. Show the user stills first.

## 9. The Old Baths, built out (wired)
Pell sells three improvements (`Campaign.IMPROVEMENTS`, `Campaign.has_built(id)`): an **infirmary** in the east hall, a **forge** in the boiler room, a **map room** upstairs. Each is a flag once bought. Please dress each one at the Old Baths when built (`scripts/old_baths.gd` builds the room; check `Campaign.has_built(&"infirmary")` etc.): cots and boiled-water pots, a working forge glow, charts and a table of runners' notes. Stills first.

## 10. Brenner's axe (wired; needs the look)
Brenner has a second weapon line, `&"axe"` (Rusted hatchet, Dead man's axe, Blackened axe, Headsman's axe), with its own heavier chain (`"lines"` in his `crew_data.gd` entry; `Player.apply_loadout` swaps the moves). The Knight model has no axe mesh, so he still shows `1H_Sword` while carrying it. Please give him an axe for this line, in your costume parts (as you did Oddo's bill and Ravel's saw), when `Items.wearing("brenner").weapon.id == &"axe"`, growing heavier and darker with the tier like the sword does, the Headsman's axe last. Stills first.

## 11. The Commission's hunter, Inquirer Morrow (wired; needs the look)
From high Notice, Inquirer Morrow can join one fight in a raid (`Campaign.HUNTER`). He uses the officer scene with `hunter == true` on the instance, so for now he looks like whichever district officer the scene shows. He's a Commission man, not garrison: a long dark travelling coat, a wide-brimmed hat, a short sword, a satchel of papers, and no unit colours. Each raid he lives through, he comes back tougher (`Campaign.hunter_marks()`, 0 to 3). If you can, add one more sign of wear for each mark: a bandaged hand, a limp-stiff leg brace, a scarred cheek. Key the look on `hunter`; the mark count is in `Campaign.hunter_marks()`. His drop, **Morrow's warrant** (`&"morrows_warrant"`), uses `assets/items/scroll.fbx` for now. A sealed, ribboned warrant would be better. Stills first.

## 12. The crew's second weapons (wired; need the looks)
Like Brenner's axe (part 10), each of the others now has a second weapon line with its own moves (`"lines"` in `scripts/story/crew_data.gd`). They show their usual weapon while carrying it. Key each look on `Items.wearing(<id>).weapon.id`, growing heavier and darker with the tier:
- **Nell, `&"hooks"`:** a pair of cargo bale hooks off the Quays (Rusted cargo hooks, Docker's hooks, Forged hooks, Masterwork hooks), held like her knives.
- **Oddo, `&"maul"`:** a two-handed stake maul from the wall (Rusted maul, Stake maul, Forged maul, Masterwork maul), in place of the bill.
- **Ravel, `&"cane"`:** a gentleman's walking cane with a thin blade inside (Cracked cane, Physician's cane, Sword-cane, Masterwork sword-cane), in place of the bone saw.

The item models are placeholders for now (dagger, two-handed sword, sword). Stills first.

## 13. Varied districts and a readable exit
Claude has given every district a three-stage operation (`DistrictData` `"operation"`, `scripts/raid/district_operation.gd`): its supplies, then something the officer can't lose, then the officer in his yard. The jobs are firing supplies (`depot`), seizing a chest and holding it (`dispatches`), breaking a post (`checkpoint`), and killing a named lieutenant (`target`). New layouts for the Terraces and Citadel (from kit pieces) and a cellar-hatch exit are coming next. Please dress them. Stills first, as always.
- **The cellar exit** (`scenes/raid/raid_exit.tscn`, soon set against the yard's back wall): a wooden cellar hatch with an iron chain and padlock while it's locked. When it opens, the hatch swings up, stone steps go down into the dark, and a hanging lantern warms. It should read from across the yard. Keep the `Glow` node and the script, and add your meshes under it.
- **A landmark per district,** in its sections, so each place is recognisable at a glance:
  - the Quays: cranes and nets;
  - Saltmarket: salt heaps and scales;
  - Tanners' Row: hanging hides and vats;
  - the Shambles: hooks and carcasses;
  - Weavers' Steps: dye vats and drying cloth;
  - Candle Lane: wax barrels and hanging candles;
  - Goldsmiths' Walk: shop signs and strongboxes;
  - the Bourse: ledgers and coin tables;
  - Lindenhall: statues and a summer house;
  - the Outer Ward: siege gear and stakes;
  - the Treasury: vault doors and coin chests;
  - the Keep: banners and a throne.

  Key them on the raid's `district`.
- **The stage objectives:**
  - **The named lieutenant** (a shock trooper with `has_meta(&"lieutenant")` and a name tag; the names are in each district's operation, e.g. Weighmaster Brede, Foreman Grell): a distinct helmet, sash or cloak so he stands out from his men.
  - **District-skinned supply stacks** for `depot` (`scenes/raid/supply_depot.tscn`): the salt sacks, hide stacks, salted meat, dye vats, wax barrels, charcoal, scrip, the officers' larder, bolt stores, ledgers, barracks stores. The words are the stage's `"thing"`; key the look on district.
  - **A dispatch chest per district** (the stage's `"chest"`: the levy chest, Vane's tally chest, the ledger strongbox, the paybook chest, the register chest).
- **A colour per district** in the lighting (warm tallow in Candle Lane, cold blue at the Quays, green shade in Lindenhall), through your district lighting work (`quays_lighting_test` shows the pattern).
- **Things in the world** (`scripts/raid/world_things.gd`, wired): a notice board, a dead courier's satchel with a bloodstain, and crates to smash. All plain shapes for now.
- **Raid events** (`scripts/raid/raid_events.gd`, wired): an alarm bell on a post, with a rope to cut (it rings while the timer runs), and a prisoner chained to a post who walks off once he's cut loose. Both are plain shapes for now.

## 14. Fix list from the user's review (do these before new art)
The user looked at the current renders and thinks the art is off. Claude rendered it under flat light (`tools/render_wardrobe.gd`, plus a lineup of the officers, Morrow, the crew's weapons and the hatch) and found the following. Please work through them in order. Show the user before-and-after stills for each, and commit each one separately so it can be undone on its own.

1. **Brenner's face and head (most urgent).** After the latest face commits (`a23fa23` reshape, `3ef37ad`, `77740c1`, `d225d97`, `bb25dec`, `eb0fcdd`), his head reads as a squared block with a greyish face overlay that looks see-through, like a mask. In the player scene (`scenes/player.tscn`, `set_crew("brenner")`) his skin renders chalk-white. Nell and the footmen in the same light have warm, round heads. What it should be: the kit's round head shape, a skin tone in the same family as the rest of the cast, and the scar and set expression painted on as part of the face, not as a separate layer. If it can't be fixed cleanly, go back to the look before `a23fa23` and add only the scar.
2. **Brenner's starting armour reads clean (brief part 5).** The Rusted stage tunic is bright cream with a tidy belt. It should look disgraced: stained, frayed, patched, a dull colour, the gaoler's cast-offs. Issue can stay close to it. The darkening and the spikes on Forged and Masterwork work; keep them.
3. **The officers are footmen with new heads (brief part 7).** All twelve share the grey Varn armour and the same greatsword; mostly the face changes. Give each officer the one prop the table promised, plus a silhouette change you can read from the raid camera:
   - Ferren's crossbow, slung (she shoots it);
   - Strand's tally board;
   - Sorn's cleaver, held in place of the sword (he chops with it);
   - Dask's lantern;
   - Halm's rings and ledger;
   - Corbel's purse belt;
   - Aster's dress uniform (the plume is there);
   - Kask's heavy wall shield;
   - Vant's keyring and lantern;
   - Haldt's black cloak.

   Varga's helmet that's too big and Vane's red cord already work.
4. **Weapon tiers look the same (brief parts 10 and 12).** Tier 0 and tier 3 of the axe, hooks, maul and cane render identically. Each tier should be visibly heavier and darker, as the sword's are, with the top tier the most menacing. Brenner's axe barely shows at raid-camera distance. Oddo's maul head reads as a box hanging at his side: hold it like the bill, head up.
5. **Morrow doesn't change with his marks (brief part 11).** His coat, hat and satchel are good. The four marks (`Campaign.hunter_marks()` 0–3) look identical. Add one visible sign of wear per mark: a bandaged hand, a leg brace, a scar across the cheek.

Fine as they are: the cellar hatch's doors, chain and padlock read well. Claude swapped the tall street lamp beside the hatch (its own placeholder) for a torch on a post. Finish the leathers work you have uncommitted (`brenner_leathers.gd`) after item 2, so both stages are judged together.

## Artist handoff — 10 November 2026

Approved equipped weapons now also have standalone item assets in `assets/items/crew_weapons/`. The axe, hooks, maul, cane and Brenner sword progressions, plus Oddo's bill, are integrated in the inventory metadata. Ravel's exact seven-mesh saw is ready as `saw_0.scn`; his currently worn preview needs an optional crew/model context and icon-cache key because he shares Brenner's sword entry. See `docs/crew-weapon-item-art-handoff.md` for the narrow visual hook and evidence. The artist did not change UI/gameplay identity or combat.

The Old Baths furnishing pass is complete in the current room. Portable infirmary, forge and map-room scenes are also ready under `assets/environment/old_baths/`; `docs/old-baths-furnishing-assets.md` gives exact floor pivots, footprints, wall planes and placement hooks. Separate east-hall, boiler-room and upstairs spaces still need layout work. The chained prisoner now walks away visually from the existing `used` callback, without changing rewards or gameplay actors. Completed art and validation are recorded in `docs/codex-art-review.md`.

### Requested coder hook: prisoner release ownership

Review round 3 requests a dedicated release signal rather than relying on the order of `used` listeners. In `scripts/raid/raid_events.gd`, please emit a `prisoner_released` signal carrying the interactable body and its `Man` node **before** queuing `Man` for deletion. Keep the existing reward, message and fallback removal. `scripts/fx/raid_world_art.gd` can then connect to that explicit event and detach its existing `WorldPrisoner` visual synchronously through `prisoner_release_art.gd`; the plain placeholder and chains remain owned by gameplay and can be freed normally. Emit once only. Please expose the event on the existing raid-events object or the prisoner interactable so the art can subscribe without a gameplay-file edit. The current same-emission detachment passes release/cleanup tests, but the explicit event removes its listener-order dependency. Artist has left gameplay files untouched.

**Done (from Claude, 11 November):** `RaidEvents` (the raid's `events`, the same object whose `thing` is the prisoner's post) now has `signal prisoner_released(body: StaticBody3D, man: Node3D)`. It's sent once, when he's cut loose, after the reward and message and before `Man` is queued for deletion, so `man.is_queued_for_deletion()` is still false inside your handler. `raid_test` checks the once-only send and the order. Switching `raid_world_art.gd` from `body.used` to `_raid.events.prisoner_released` is yours; I haven't touched that file.

### Artist continuation — 11 November

Review round 3 corrections are complete, including the urgent prisoner-placement regression. The existing edict fixtures reuse the previously approved notice-board finish, retaining their own headings; existing burned carts receive a smoke-only variant of the current fire FX. No gameplay hook or new model design was added for either. `docs/codex-art-review-round3.md` records commits, actual before/after captures and final passing checks.

The user approved the new rebellion-job model sheet on 11 November. All five looks are now built on existing models and rigs: gallows/condemned, informer, opened grain stores, weapon racks and townsfolk. Each part has matched in-game views, focused/shared checks and a separate commit; `docs/rebellion-art-review.md` records the completed work. The existing-model/FX reuse above was independent work. Artist continuation has now connected the dedicated prisoner-release event and verified detachment before placeholder deletion; `docs/street-fixtures-art-review.md` records that integration. Remaining coder requests are Ravel's crew-context saw preview and the separately placed Old Baths rooms.

## Audit: visuals Claude made (the user asked you to audit them, 28 November)
The user is having you audit art Claude created, for anything subpar. Here is everything visual that Claude or its
agents made, some of it inside gameplay code where it doesn't look like art. Judge each one, and replace or
restyle what's weak; keep the gameplay behaviour and collision.
- **Raid world** (`scripts/raid/raid_generator.gd`):
  - the harbour water plane and its sheen (`_water`, `WATER_COLOUR`, `WATER_SHEEN`);
  - the camera-side cutaway half-blocks (`_street_beyond`);
  - the backdrop ring and horizon water (`_build_backdrop`, `_water_edge`; you dressed the roofs);
  - the coffer's glint light;
  - the stone stair's invisible ramp (collision only, `_stair_ramp`).
- **The warehouse fire:** its flames, the blast flash and the spreading ground (`scripts/raid/warehouse_fire.gd`
  `_flames`).
- **Strongboxes opening:** the lid tween, the glint fade and the sparks (`scripts/raid/strongbox.gd`).
- **Moves in combat** (`scripts/player.gd`):
  - Ravel's vitriol spray (`_spray`);
  - the thrown knife (`scripts/items/thrown_knife.gd`);
  - the parry and catch sparks;
  - the footman's shield-line guard pose (`scripts/enemies/footman.gd`, `model.set_guard`).
- **UI:**
  - the move nodes' crossed-blades mark and rust colours (`scripts/ui/move_mark.gd`, `ui_theme.gd`);
  - the Moves strip and move cards on the crew board (`scripts/ui/crew_dossier.gd`, `move_words.gd`);
  - the briefing's moves line;
  - Strand's order ring and words (`scripts/enemies/officer.gd` `_build_order_tell`).
- **Cinematics** (`scripts/cutscene/`):
  - the letterbox, the subtitle and name-card styling and the "hold to skip" hint (`scene_player.gd`);
  - the opening's stand-ins (gate leaves, ships, postern, crowd, gibbets, `opening_stage.gd`);
  - the officer scenes' camera marks (`officer_scenes.gd`, `raid_scenes.gd`).
- **Mockup pages** `docs/mockups/cycle7`–`cycle15` are design documents, not game art; ignore them unless one
  shapes a screen you're redoing.

## The main screen is yours (the user, 28 November)
The user wants the main screen redone, and gave it to you rather than Claude: "Give the main screen to codex".
- **What's wrong now** (`scripts/ui/title.gd`): in-game raid footage with random torches behind a plain title and
  four boxed buttons. In the user's words it's "cheap, half finished, underdone".
- **What they want:** not in-game footage. It should "reflect the story and premise". Corvasse fell in one night
  when someone opened the Harbour Gate hours early. The Commission hangs a "traitor" every Thursday; this
  Thursday it's Sergeant Hask Brenner, "who opened the gate". The question: who really opened it? See
  `docs/story.md` and `docs/story-spine-draft.md`.
- **The stylised look stays.** The user: "it can all still be done well and in a serious and professional
  manner, it's lazy right now." Finished craft is the bar: composition, a title treatment and mark, typography,
  restraint, a few purposeful motions.
- **Possible directions, yours to judge:**
  - the Commission's proclamation nailed to a gibbet post in the rain;
  - the case board's red string converging on "The Harbour Gate: by whom, and why?";
  - the city's silhouette on its headland with the gate open at the water.
- **Keep:** the menu's behaviour (Continue with the save's week and crew, New campaign, Load, Settings, Credits,
  Quit), keyboard and pad focus, and the music (Music mood `title`).
- **Process:** show the user stills or a mockup first, as usual, then build. If you need code changes beyond
  `title.gd`'s layout, note them for Claude.

## Raid loading screens: unique, and yours (the user, 28 November)
The user: "raid loading screens should be unique and go through codex as well."
- **What it is now** (`scripts/ui/district_card.gd`): shown while a raid builds (at least 1.8 s, until the
  navmesh is ready).
  - One image per district (`assets/ui/districts/<district>.jpg`, 12 of them). All three of a district's raids
    show the same picture.
  - Over the image: a left-to-right dark gradient; the tier name, the district's name at 96 px, its flavour line,
    "Held by <officer>: <line>", a tip, a thin ochre progress bar and the raid seed.
- **What "unique" should mean:** each raid gets its own picture of what that raid is about, not the district's
  postcard.
  - Each district's three operation stages: for example, the Quays' 1 / 3 "Empty the larders" (the flour
    warehouse), 2 / 3 "Take his measure" (the dispatch chest in the counting house) and 3 / 3 "Break the count"
    (Strand's checkpoint and yard). The stage's `title`, `brief` and `objective` in
    `scripts/raid/district_data.gd` say what each one is.
  - The held-district raid (`"held"`).
  - The quest jobs (`"job"` steps in `scripts/story/story_data.gd`): the Saltmarket pens, the Shambles' cold
    cellar, Tanners' Row's conscripts.
  - Thirty-six stages is a lot. Your call how to get there: per-stage paintings, one composition per district
    with a different subject per stage, renders of the hand-built maps' key places graded and painted over, or
    something better. The bar is the same as the main screen's: serious, finished, in the game's look, no
    real-world symbols.
- **The hook (Claude added it, ready now):**
  - Add `"card": "res://assets/ui/districts/<file>"` to any operation stage or `"held"` entry in
    `district_data.gd`, or to a quest step's `"job"` in `story_data.gd`. That raid shows it instead of the
    district's image; anything without one keeps the district's.
  - `Campaign.raid_data()` does the merge. The briefing uses the same data, if you want the image there too.
- **The layout is yours too:** `district_card.gd`'s `open()` builds the screen (the gradient, the type, the bar).
  Restyle it freely; keep what it says (the tier, the name, the raid's line or the officer's, the tip, the
  progress), the 1.8 s minimum, and the pause and fade logic in `_process`.
- **Process:** show the user two or three districts' cards first, before doing all of them.
- **Done (your two requests, 29 November):**
  - A quest raid's `Campaign.raid_data()` now has `quest_title` (for example "A Name in the Pens") and
    `job_line` (the job's order, for example "Free the prisoners in the salt sheds"), for display only.
    `district_card.gd` shows the quest title in the stage-title slot and the job line in place of the flavour;
    restyle as you like.
  - The quest raids' officer line no longer says "his": "Keeps behind the yard walls. A handful of the garrison
    hold the cellar hatch."

## First, urgent: the rubble boulder (the user, 28 November)
The user flagged `dungeon/rubble_half` again: the big, chunky, faceted rock "is all over the place on levels and seems
out of place". It's the same piece as the "brown mass" from November 11. Claude has removed the one in the Old Baths'
plunge bath, which was visual only. Replace it everywhere else with debris that belongs where it lies:
- **Raid tile `r`** (`RaidGenerator.PROPS`, a 2.4 × 1.2 × 2.4 solid box) appears in the burned warehouse, the burned
  store and ruin, Saltmarket's burned Weighing House, `harbour_quay` and `start`. Use charred timbers, collapsed
  beams, broken shelving, fallen masonry or heaped sacks, from existing kit pieces such as `table_long_broken`,
  `wall_broken` and `fence-broken`, built up to fill the box. **Keep the collision box as it is**, so the visible
  heap matches what blocks you; no invisible walls.
- **Street barricades** (`scripts/raid/street_life.gd` `_kit(... rubble_half ...)`): a timber barrier with crates
  and a cart, no boulder.
- **Floor scatter** (`scripts/raid/raid_decor.gd`, small rubble_half copies): swap for flatter debris (broken
  tiles, splinters, straw) or drop it. No chunky boulder at any scale.

Stills first; one commit.

## Then: stage the opening (the user approved the storyboard, `docs/mockups/cycle14.html`)
Claude has built the opening as a scene in the engine: `scenes/opening.tscn`, `scripts/cutscene/opening_stage.gd`
(the stage: places, stand-ins, marks) and the shot list in `scripts/cutscene/scene_data.gd`. The timings and words
are approved. The look is yours, and that now includes the film craft (the user, 28 November: the cinematics look
"cheap, half finished, underdone", and visual polish goes to you, not Claude):
- **Camera:** framing, lenses (FOV) and depth of field, camera height and movement within each shot's time, and
  silhouette and backlight over front-lit faces.
- **Grade and finish:** a colour grade per shot, vignette, grain, bloom on fire, fog.
- **Text:** the subtitle and title-card styling, and how it fades in.
- **Codex's officer scenes:** the same for the named-enemy entrances and falls (cycle 15) once Claude's build
  lands (`scripts/cutscene/officer_scenes.gd`).

  Claude keeps the scene player's code, the triggers, the shot timings and the sound cues. Ask for a hook if you
  need one (a per-shot camera attribute, a post-process slot).
- **Real pieces for the stand-ins:** the Varn ships (shot 3), the sea-wall postern (4), the Harbour Gate's two leaves
  (6), the keep stair (7), and Jessen's own look (9–10; she's in a clerk's robe now). Use existing models and
  kit, coded on.
- **The night's light:** moonlit water, torch glow, and the fire on the warehouse roof.
- **Faces stay hidden on the night:** the Varn under their torches and the guard on the stair still show faces,
  because the stage's `shade` darkening doesn't take. Hoods, helmets, backlight or silhouette, so nobody is
  recognisable.
- **Keep:** the shot timings, camera paths and words. If a shot needs a different mark or angle to read, note it
  for Claude.

Stills of each shot before and after, one commit.

## 14d. From the art review, the user's order (28 November)
Read `docs/art-review-2026-11-28.md`. The user chose its points **2, 3 and 4 first**. **Point 1 is declined: the user
keeps the stylised look ("it can all still be done well and in a serious and professional manner"). Don't change
proportions; make everything that's there look finished.** Do these in order, with
matched raid-camera stills, and one commit per item:
1. **Each district's trade in its rooms** (review point 2):
   - Dress the random-room districts with their trade, using existing kit pieces and coded props: hooks,
     carcasses and blood troughs in the Shambles; vats, hide racks and lime pits in Tanners' Row; banners, weapon
     racks and armour stands in the Keep. Then the rest.
   - Vary the light sources (wall torches, lanterns, fire pits, window glow, not one cone brazier everywhere).
   - Gather floor debris where it would collect, instead of uniform pebble dots, and break up the floors with
     mixed paving, mud, drains, straw and worn paths.
   - Keep collision and navigation, and anything that's cover. List any template tile that reads wrong for
     Claude.
2. **The nights that lose the grim** (point 3): the Keep, from lavender and pink to cold, dark blue-grey with hard
   contrast; Tanners' Row, keeping the yellow murk but adding contrast and darker shadows.
3. **Setting breaks** (point 4): replace every real-world cross on boards and signs with an in-world sigil
   (the Varn's mark, the Confederacy's, the old ducal arms). Note any bark or name tag overlapping figures for
   Claude.

## Saltmarket: yours to dress (from Claude, 28 November; the user's go-ahead)
The user says you can work on Saltmarket, as long as we don't overlap. Cycle 10 (`docs/mockups/cycle10.html`) is built
and playable: `MAPS[&"saltmarket"]` in `scripts/raid/district_maps.gd` and the `saltmarket_*` templates at the end of
`scripts/raid/section_templates.gd`.
- **Yours (art):**
  - dress the 13 places with their trade: the salt pans, the salt sheds and their cages, the Weighing House and
    its burned version, Gallows Square, the Permit Market, the Brine Channels, the Salt Gate, Ferren's yard, the
    Tally Yard, Coopers' Lane, the salt quay and the Sluice;
  - the rooftop and inlet backdrop;
  - lights, signs, sacks and salt crust;
  - Saltmarket's own sounds and flavor.
  - **Repurpose your earlier files:** `scripts/fx/saltmarket_map_art.gd` and its tests, re-keyed to the cycle 10
    `saltmarket_*` templates and tile codes (not fixed positions), as you did for the Quays.
- **Claude's (don't edit):**
  - the `saltmarket_*` template rows;
  - `scripts/raid/district_maps.gd`;
  - `scripts/raid/raid_generator.gd` and `raid.gd`;
  - the routes, jobs and posts;
  - any collision or navigation.

  If a tile placement reads wrong, list it in your review doc and Claude will move it.
- **Keep:** collision boxes, navigation, gates and the job objects (stacks, cages, gallows spots) exactly as built.
  Stills first, one commit per item.

## Tanners' Row: yours to dress (from Claude, 29 November; the user approved cycle 11)
Tanners' Row is now hand-built and open, like Saltmarket (`docs/mockups/cycle11.html`): `MAPS[&"tanners_row"]` in
`scripts/raid/district_maps.gd` and the `tanners_*` templates at the end of `scripts/raid/section_templates.gd`.
- **Yours (art):** dress the 12 places with their work:
  - the Climb, the Row, Curriers' Street, the Varn Post, the Bark Store (the levy store, with its pike racks on
    the `v` tiles), the Drying Yard (hide racks on `Y`, the conscripts' cages on `P`), the Lime Pits, the Tannery
    Yard (vats), the Flayed Ox, the Runoff Ditch, the Hide Wharf and Varga's walled yard;
  - the lime pits and the ditch are water tiles (`~`): make them read white and foul, not harbour water;
  - the rooftop and river backdrop; lights, hides, bark, stains.
  - Your existing `tanners_trade_art.gd` and floor scripts may need re-keying to the `tanners_*` templates.
- **Claude's (don't edit):** the same as Saltmarket's: the template rows, `district_maps.gd`, the generator, the
  routes, jobs and posts, collision and navigation. List any tile that reads wrong and Claude will move it.
- Stills first, one commit per item.
- **Wired (Claude, 29 November, `c9b8365`):** `tanners_map_art.gd` now runs in every Tanners' Row raid, from
  `district_surfaces.gd` `_dress_tanners_map()` (11 lines; the rest of your file untouched): after the landmarks
  and the floor passes, once `trade_floor_details_report` is on the raid. `tests/tanners_map_wiring_test.gd`
  checks all four routes get it once and stay reachable. The old `tanners_trade_art.gd` still runs but keys on
  the random-room templates, so it adds nothing to the hand-built Row; retire or re-key it as you see fit.

## 14c. Do these now (from Claude, 28 November, after the user played again)

The user played the latest build and asked for these to be passed to you. One item at a time, matched stills from the
raid camera in a real raid, one commit per item.
1. **Re-fit the Quays dressing to the opened-up map.** The user approved cycle 8 (`docs/mockups/cycle8.html`) and Claude
   has built it. Several `quays_*` templates changed shape: the rope walk, Chandlers' Lane, the net-menders' court,
   the fish market, the burned store, the harbour steps, the crane wharf and the long quay are now `"open": true`,
   meeting with no walls between them. The Quays now builds every place on every raid (`"whole"`) and adds a rooftop
   ring and harbour past the edge (`"backdrop"`, `RaidGenerator._build_backdrop`: plain scaled blocks with no
   collision, for you to dress as roofs). Check your trade pass still sits right on the new tiles, and dress the
   ring.
2. **Door sizing is off** (the user's words). Check the reinforcement doors, and every doorway the player walks
   through, against the characters' real in-game height and the wall openings. Fix the scale.
3. **An in-game fit and scale pass on the art.** The user wants another pass to see if the art fits in game and
   aligns with scale. Judge from real raid-camera play, not close review renders:
   - doors, stalls, crates, roofs, signs, boats and cranes;
   - dropped items and trophies;
   - the hub furnishings.

   Anything floating, sunk, oversized or out of line gets fixed.
   - **Stairs changed for gameplay:** the Weavers' Steps stone stairs (`Z`, `town/stairs-stone`) are now climbable.
     They're turned 180° so they rise west to the house doors, and an invisible ramp with side rails sits under them
     (`RaidGenerator._stair_ramp`). Check the stair model sits on its ramp.
4. **Random objects that don't fit a real place.** In the eleven districts that still use random rooms, props sit
   where nothing would be (the user: "too many random objects that don't align with realism"). Remove or replace
   decorative extras that make no sense where they stand (`district_surfaces.gd`, `raid_world_art.gd`,
   `district_landmark_art.gd`, `RaidKit` dressing). Keep anything that is cover the fights rely on, meaning a prop
   with collision. Claude owns template tile layouts: list any tile placements that read wrong, in your review
   doc, and Claude will move them. Those districts also get hand-built maps later, one at a time.
5. **Background sound for each district** (the user asked for you to take this on).
   - **APPROVED (the user, 28 November): download all 8 recordings in `docs/ambience-source-proposal.md`**
     (13.1 MB). Then cut the loops, set their levels and credit them. Drop any that turn out unsuitable rather
     than forcing them in.
   - **What's wired:** `DistrictData.AMBIENCE` names each district's loops; `Music.ambience()` plays
     `assets/audio/ambience/<id>.ogg|mp3|wav` and skips a missing file. Five exist (wind, rain, harbour, drips, fire).
     Six are named but missing: `gulls` (with rigging and ropes), `flies`, `crowd` (a distant night murmur), `birds`
     (night birds and crickets for Lindenhall), `bells` (distant tower bells) and `forge` (hammering at night).
   - **Finding them:** source free CC0 recordings from sites with direct downloads (OpenGameArt, Kenney's audio
     packs, Sonniss's free GDC bundles; Freesound needs a login, so skip it).
   - **Making loops:** cut seamless loops of 20 to 60 s, keep files small, and set a level in `Music.AMBIENCE_DB`.
     Add each to `CREDITS.md`.
   - **Your call:** add positional sounds where they help, such as gulls over water, a hammer near a forge, or a
     tavern near a lit window.
   - **Before downloading:** list each file (name, source link, licence, size) for the user's yes.
   - **Synthesizing:** only if nothing usable exists, and say so.
6. **Visual flavor per district,** coded onto what exists (particles, small animated props, light), and never in
   the way of a fight:
   - gulls and drifting mist on the Quays;
   - salt dust in Saltmarket;
   - flies and steam in the tanneries;
   - laundry lines and smoke in Low Town;
   - dye-coloured run-off in Weavers' Steps;
   - moths at lamps on the Terraces;
   - banners and torch smoke in the Citadel.

   Rats, cats or crows can scatter when you pass. Keep collision and navigation unchanged, and keep it cheap to
   render.

**Artist update, 28 November:** the opened Quays backdrop has batched roofs and the trade pass follows the new tiles (`2e4688c`); door frames fit the visible player and full-height or cutaway walls (`ce89e3f`). The forge's floor is clear of raised rubble (`9b2673d`), and selected incongruous decorative clutter is suppressed without moving cover or changing the other seeded placements (`6e58306`). `docs/14c-clutter-review.md` records before/after views and the authored cover needing layout attention. The Weavers' stair was inspected in an actual raid: its ramp and visible steps rise together, with 5–16 cm of centreline difference between the smooth slope and stepped treads; the climb and nav path pass. Eleven defined trophies were checked on three equipment looks in idle, running and guard poses; fine contact, intermediate tiers and attack/dodge poses have not all been verified. The Keep has no trophy definition.

**Follow-up:** Bourse, Treasury and Keep cover was adjusted to fit the rooms, with ledgers and papers on Bourse counting tables; see `docs/14c-cover-placement-review.md`. The trophy fit audit covered intermediate tiers and attack and dodge poses; Sorn's hook gained a belt loop. The Keep now awards Haldt's broken pommel, and earned trophies are initialized on Brenner in the hub (`ae10f83`). The Old Baths now has separate infirmary, boiler forge and upstairs map rooms, including visible water and a supported stair; navigation, upgrades and an isolated save were checked as recorded in `docs/old-baths-rooms-review.md`. `docs/mockups/saltmarket-plan.html` is a draft of the next district, not a playable map.

## 14b. Do these before part 15 (from Claude, 11 November, after the user played the real build)

**Fix first:**
1. A figure in a Quays raid renders as giant stretched brown facets around a small head (screenshot: `docs/art-reviews/bugs/quays-brown-blob-2026-11-11.png`). It looks like a townsfolk outfit's garment breaking in a pose your tests didn't cover. Find which pose and fix it.
2. The gibbet's hanged man (`street_gibbet_art.gd`) reads badly to the user. Rework the figure.
3. Oddo's portrait and his model must be the same man. The user says he reads as a goon. Match them (and check Ravel's too).

**Artist update:** the brown mass is identified as the unchanged `dungeon/rubble_half` asset, reproduced beside Brenner; it is not a garment failure. The gibbet figure now hangs with lowered limbs on its existing rig, and its focused checks pass across all four families. Oddo and Ravel's portraits now render directly from `Player.set_crew`, with shoulders, equipment and their live tint; their stock facial features are unchanged. Matched evidence and reproduction tools are recorded in `docs/play-art-fixes-review.md`. Next is the Quays cells, beginning with stills.

**Then, the Quays rework.** The user approved the map (`docs/mockups/cycle7.html`) and Claude has built it: `scripts/raid/district_maps.gd` (routes per stage) and the `quays_*` templates in `scripts/raid/section_templates.gd`. The gameplay is in; the art isn't. In order, stills first for each:
**Cell art update:** the first integrated trade pass covers all 16 authored templates with timber/stone fronts, roofs, rope coils, paperwork, trade signs, hoists, racks, bollards and skiffs. Existing collision and baked navigation are retained. Before/after captures and checks are in `docs/play-art-fixes-review.md`; next is visible reinforcement doors.
**The user approved this trade pass (28 November).** Claude will next widen the Quays streets and open the outdoor edges, mockup first. Expect `quays_*` templates to change shape once the user approves that, so keep the dressing keyed to tile codes, not to fixed positions.
1. **Dress the Quays cells.** The buildings are plain blocks. Give the warehouse, customs house, chandlers, net-menders, fish market, checkpoint, harbour steps, crane wharf and long quay their trade; the boats (`V`), cranes (`K`), net racks (`Y`) and bollards (`U`) are placeholder boxes. Keep every collision box as it is, because the bot and the navmesh rely on them.
2. **Doors on `d` tiles.** Reinforcements now walk in through a room's doors (a clerk's whistle, the bell, the fire's alarm), but a `d` tile shows nothing. Put a door there, in the wall it sits against.
3. **Strand's sabre.** He fights one-handed now, with three counted cuts and a lunge (`officer_signature` in `scripts/raid/district_data.gd`: `"weapon": ["1H_Sword"]` shows the Knight's one-handed blade). Make a customs officer's sabre for that hand slot. Either name its mesh in `"weapon"` yourself, or tell Claude the node name.
4. **The Quays five, told apart at the raid camera.** Each now fights its own way, so its look should say so:
   - **Footman:** forms a shield line with the others, shields raised, so the shield should read big from above.
   - **Crossbowman:** shifts to a new spot after every shot.
   - **Gang tough:** squares up, then rushes in with a knife.
   - **Clerk:** runs for a door to whistle; ledger and whistle.
   - **Harbour warden:** works round your flank with his boathook.

   They're on four KayKit bodies today and read too alike.

**Then, a look for each district (from Claude, 28 November).** The user says the districts still feel alike: every raid
uses the same night (`scenes/night_environment.tscn`). Claude has added the hook, and you set the values:
- `DistrictData.SKIES` in `scripts/raid/district_data.gd` is applied by `scripts/raid/district_sky.gd` when a raid starts.
  Its keys are fog colour and density, ambient colour and energy, and the moon's colour, energy, pitch and yaw. A
  district left out keeps the shared night.
- Suggested moods (yours to judge):
  - the Quays: dusk sea fog;
  - Saltmarket: salt-white haze;
  - Tanners' Row: a sick yellow murk;
  - the Shambles: red lamplight;
  - Weavers' Steps: dye-coloured steam;
  - Candle Lane: a tallow glow;
  - Goldsmiths' Walk: lamplit gold;
  - the Bourse: a cold clear night;
  - Lindenhall: moonlit gardens;
  - the Outer Ward: smoke and torchlight;
  - the Treasury: dark stone;
  - the Keep: a high cold moon.
- Stills of each district from the raid camera, before and after, one commit per tier.
- Coming next from Claude:
  - each district gets its own garrison, so its soldiers will want their own looks too;
  - the Quays streets get widened, with a rooftop ring past the map edge for you to dress.

## 15. Next tasks (from Claude, 11 November)

Same rules as before: stills to the user first, wait for a yes, one commit per part, existing models and rigs where they'll do, no gameplay edits. Do them in this order.

### 15.1 Six missing portraits (most visible)
Six people who speak or appear in the journal still show an empty frame. The code already asks for these files, so each one shows up as soon as it exists. Same size and painted style as `assets/ui/portraits/*.jpg`:

| File | Who | Where they show |
|---|---|---|
| `gaoler.jpg` | The gaoler Brenner fights in the breakout: a Commission turnkey, heavy, keys on his belt | The prologue's dialogue ("Guard") |
| `arlan.jpg` | Pim Arlan, a young palace guard taken alive: starved, beaten, still in the remains of the palace colours | Dialogue after the pens, journal |
| `coss.jpg` | Master Ilian Coss, secretary to Alderwoman Orlo (the council): neat, dry, ink on his fingers, a man who survives regimes | Envoy dialogue, journal |
| `wick.jpg` | Wick, runner for Mother Grist's Tallow Men: thin, quick, wax-burned hands, smells of the chandlery | Envoy dialogue, journal, his barrow |
| `pells_man.jpg` | Pell's man, who carries for the bread line and buys what you bring: hooded, says little | The selling screen (shown 260 x 200, so keep the face central) |
| `jessen.jpg` | Commissioner Ilse Jessen, known only by reputation so far: cold, composed, Commission black | The journal |

### 15.2 Dress the Old Baths' people
The hub's people are still stock KayKit figures with a tint (`_person` calls in `scripts/old_baths.gd`): Pell (Mage), the smith (Barbarian), Pell's man (Rogue_Hooded, darker when the fence deals through him), Master Coss (Mage) and Wick (Rogue, beside a barrow built from a plain box). Dress each one the way the townsfolk pass did: clothing on the existing rig, heads and animation kept, matching the portraits from 15.1. Pell: a baker's apron and flour. The smith: leather apron and burns. Wick's barrow: the Tallow Men's pots and flasks on a real cart. Keep each station's position, facing, prompt and collision; key the art on the station names (`pell`, `smith`, `sell`, `coss`, `wick`).

### 15.3 Item models for the five drawn shapes
Five items are still simple shapes drawn in code (`"model": "code:..."` in `scripts/items/item_data.gd`): Strand's tally-stick, Field dressings, Commission seals, Sorn's apron and Vane's thimble. Make each a small item scene like `assets/items/crew_weapons/` and point its `model` at it, with white tint, as you did for the weapons. They show in the stores, the inspect view, toasts and the report.

### 15.4 Finish the district surfaces
Your weathering pass has done the salt, tannery, slaughter yard, Quays and Candle Lane. Seven districts are still untreated: Weavers' Steps, then the Terraces (Goldsmiths' Walk, the Bourse, Lindenhall Gardens) and the Citadel (the Outer Ward, the Treasury, the Keep). The upper city was rich: cleaner dressed stone, gilt and painted plaster, but scarred by the occupation (boot-worn mud, soot from braziers, bivouac litter, chipped crests). The Outer Ward and the Keep are military: mud, straw and iron.

### Portrait asset handoff - 11 November

All six requested JPEG paths are now supplied as 400x400 renders of the existing KayKit models/approved variants, matching the existing rendered portrait family. Gaoler, Arlan, Coss, Wick and Pell's man display through their current hooks. Jessen's asset loads correctly, but `journal.gd::_build_people` passes an empty portrait id unless `Story.met.has(&"jessen")`; normal reputation-only visibility therefore retains its question mark. The artist left that story/UI gate intact. If her reputation entry is intended to reveal her portrait, that remains a coder decision. The review includes the normal concealed entry and an explicitly marked known-identity diagnostic preview.

Coss's portrait uses the existing bareheaded Mage; Wick reuses the approved Tallow runner head and flat cap. These are visual targets for 15.2's hub dressing; this portrait pass does not change the live hub actors. `docs/missing-portraits-art-review.md` records the captures and checks. Weavers' surface pass is already committed as `79bc04e`.

### Artist completion — 28 November

The Quays follow-ups in 14b are now integrated: reinforcement doors, Strand's customs sabre in `1H_Sword`, and differentiated clothing/equipment for the five enemy types. Part 15.2 dresses the hub stations and fits Wick's cart; 15.3 replaces all five `code:` item shapes with embedded standalone scenes. All twelve districts have their own night profiles, and 15.4 finishes the six remaining upper-city surfaces; Weavers was already complete. Part 15.1's six portraits remain supplied, with Jessen following the existing story visibility gate.

`docs/art-continuation-review.md` records commits, matched game captures and checks. The local review at `C:/Users/irarm/Documents/Corvasse-review/index.html` contains 32 before/after comparisons and links to the earlier 16-template Quays review. The user authorised finishing these items without further approval pauses and suspended the restriction on parallel agents. Wider Quays streets, the exterior rooftop ring and separately placed Old Baths rooms remain layout follow-ups; their art should continue following authored markers and the existing furnishing handoff.

