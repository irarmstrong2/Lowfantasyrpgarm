# Instructions for Codex: fix first, then finish

The user reviewed the art and it's off. Work through this list in order. **Do one item at a time. Finish it, show it, commit it, then start the next.** Don't start new art (leathers, the Old Baths rooms, landmarks) until items 1–5 are done and the user has approved them.

## Rules for every item
1. **Before you start:** run `git status`. Commit or stash your unfinished work first: right now that's `brenner_leathers.gd`, `hub_improvements_art.gd`, `environment_art_parts.gd`, `work_residue.gdshader`, and your edits to `character_model.gd`, `brenner_equipment.gd`, `character_wardrobe.gd` and `old_baths.gd`. Don't mix it into a fix commit.
2. **Keep to your own files.** Art lives in `scripts/fx/*`, `shaders/*`, `assets/*` and `scripts/character_model.gd`, plus their tests and `tools/render_wardrobe.gd`. Don't edit gameplay scripts: `scripts/raid/*`, `scripts/autoload/*`, `scripts/enemies/*` (except reading `hunter`, `signature`, `elite`), `scripts/ui/*`, `scripts/player.gd`. If you need a hook there, write it in `docs/codex-brief.md` and Claude will add it.
3. **Show it before you commit.** Render a before and an after with `godot --path . --resolution 1600x900 -s res://tools/render_wardrobe.gd -- --out=<dir>`. Add to that tool if the item isn't in it (officers, Morrow, crew weapons). Look at the two side by side yourself. If the after isn't clearly better at both the close and the raid-camera distance, it's not done.
4. **Run the suites before each commit:** your art test, plus `wardrobe_test`, `smoke_test` and `scripts_test`. All must pass. Headless: `godot --headless --path . -s res://tests/<name>.gd`.
5. **One item, one commit,** with a message that says what changed and what it fixes. Don't amend old commits, and don't push.
6. **Stay inside the kit's style:** low-poly, flat-shaded, chunky shapes, the KayKit proportions. No see-through layers, no painted-on detail that floats over a mesh, no new shading models.

## The items

### 1. Brenner's face and head (most urgent)
- **Wrong now:** his head is a squared block with a grey face overlay that looks see-through, like a mask. In `scenes/player.tscn` (`set_crew("brenner")`) his skin renders chalk-white.
- **Cause:** your commits `a23fa23`, `3ef37ad`, `77740c1`, `d225d97`, `bb25dec`, `eb0fcdd` (`brenner_proportions.gd` and the face overlay in `character_model.gd`).
- **Done when:**
  - his head has the kit's round shape;
  - his skin tone is in the same family as Nell's and the footmen's, under the same light;
  - the old scar and the hard set of the mouth are part of the face texture or mesh, not a floating layer;
  - he's still recognisably the Knight model.
- **If you can't get it clean in one pass,** revert to the look before `a23fa23` (`git show a23fa23^:<file>`) and add only the scar. That's acceptable.

### 2. Brenner's starting armour reads clean
- **Wrong now:** the Rusted-stage tunic is bright cream with a tidy belt. It reads as a fresh recruit.
- **Done when:**
  - Rusted (stage 0) looks like a gaoler's cast-offs: dull brown-grey cloth, stains, a torn hem, a patched shoulder, a rope or cracked belt;
  - Issue (stage 1) is one step better but still shabby;
  - Forged and Masterwork keep their current darkening and spikes;
  - in the progression render, the four stages read as a climb from wretched to menacing.

### 3. The officers are footmen with new heads
- **Wrong now:** all twelve wear the same grey Varn armour and carry the same greatsword. Mostly only the head changes (`scripts/fx/officer_art.gd`, `officer_faces.gd`).
- **Done when:** each officer has its one prop and a silhouette you can tell apart from the raid camera:

| Officer | District id | Must show |
|---|---|---|
| Strand | `quays` | Spotless coat, tally board on his belt |
| Ferren | `saltmarket` | Salt-crusted greatcoat, crossbow slung on her back |
| Varga | `tanners_row` | Helmet too big, armour that doesn't fit (already good) |
| Sorn | `shambles` | Bloody apron (good), **a cleaver in his hand instead of the sword** |
| Vane | `weavers_steps` | Red cord and tailor's tape (good) |
| Dask | `candle_lane` | Wax-stained coat, **lantern on her belt** |
| Halm | `goldsmiths_walk` | Rings on his fingers, ledger on a chain |
| Corbel | `bourse` | Purse belt, coin pouches |
| Aster | `lindenhall` | Dress uniform (plume is good) |
| Kask | `outer_ward` | Scarred face, **heavy wall shield** |
| Vant | `treasury` | Prison grey, big keyring, lantern |
| Haldt | `keep` | Black cloak, greatsword, old scars |

- **Weapon swaps** (Sorn's cleaver, Kask's shield) replace the sword mesh on the hand slot. Don't add a second weapon floating beside it.

### 4. Weapon tiers look the same
- **Wrong now:** tier 0 and tier 3 of the axe, hooks, maul and cane render identically (`scripts/fx/crew_weapon_art.gd`).
- **Done when:**
  - each tier is visibly heavier and darker than the one below (tier 0 rusted and notched; tier 3 blackened, bigger head, wrapped grip);
  - Brenner's axe reads at raid-camera distance;
  - Oddo's maul is held like his bill, head up, not hanging as a box at his side.
- **Check:** render all four tiers of each in one row.

### 5. Morrow doesn't change with his marks
- **Wrong now:** marks 0–3 (`Campaign.hunter_marks()`, `scripts/fx/morrow_art.gd`) look identical.
- **Done when:** each mark adds one sign of wear you can see from the raid camera, and they build up:
  - mark 1: a bandaged hand;
  - mark 2: a leg brace;
  - mark 3: a scar across the cheek and a torn coat.

## Follow-ups from the user's review of items 1–5 (do these next, same rules)
- **1a. Brenner's scar.** The face revert (`4947e6f`) brought back the stock Knight's face but dropped the scar. Add the old scar back, as part of the face texture or mesh, not a floating layer: a pale line through one eyebrow and down the cheek, readable at the close distance.
- **1b. Brenner's hair.** His hair is almost the same beige as his skin, so his head reads as one blob. Make it a darker, greyer brown (an older soldier: dark with grey at the temples), so hair and face separate at raid-camera distance. Keep the stock haircut.
- **3a. Check the officers at the raid camera.** In the review stills, Ferren's slung crossbow read as a grey plate, not a crossbow, and Strand's tally board was very small. If `ceadeaf` didn't already fix them: show the stock and both bow arms of Ferren's crossbow across her back, and make Strand's board bigger, hanging below his cloak. Show all twelve officers at the raid camera's distance.
- **5a. Morrow's torn coat.** Mark 3's torn coat doesn't show. Add a ragged hem or a missing flap you can see.

## After items 1–5 are approved
In this order, each with stills first:
1. The Outlaw's leathers (brief part 8): finish your uncommitted work.
2. The Old Baths rooms (part 9).
3. The district landmarks, supply stacks and chests (part 13).
4. The notice board, satchel, crates, bell-rope and prisoner (part 13).
5. The lieutenant's look (part 13).
6. **The Commission duellist** (new: `scenes/enemies/duellist.tscn`, the Terraces). Right now he's the Knight with only a sword, no helmet, tinted slate. He should read as a fencer, not a soldier: a long dark coat, a thin straight blade (not the broad 1H_Sword), a small buckler or none, and a bare head or a flat cap. Swap the blade on the hand slot as for Sorn's cleaver.
7. **The harbour warden** (new: `scenes/enemies/warden.tscn`, the Waterside). Right now he's the Barbarian with the two-handed axe. He should read as a dock official: an oilskin coat, a sou'wester hat, and a boathook (a long pole with a hook and spike, longer than the axe) on the hand slot.
8. **The Tallow lad** (new: `scenes/enemies/tallow_lad.tscn`, Low Town). Right now he's the Rogue in a greasy tint. He should read as a gang runner, not a soldier: a grease-stained apron or smock, a sack of pots on his belt, and the pot in his hand an earthenware jug sealed with a rag, not the fire pot.
9. **The pavisier** (new: `scenes/enemies/pavisier.tscn`, the Citadel). Right now he's the Knight with the rectangle shield. He needs a real pavise: a tall, flat-bottomed shield nearly his own height, painted with a Varn mark, so you can see from the raid camera why blows from the front don't land.

## Review round 2 (Claude rendered your latest pushes; do these next, same rules)
Most of it holds up: Brenner's head and scar, the officers' props, the weapon tiers, Morrow's marks and the duellist, warden and pavisier are all OK. Still off:
1. **Brenner carries two shields at Rusted.** When the door plank shows, hide the `Round_Shield` mesh (`brenner_equipment.gd`, `_dress_shield`).
2. **The Tallow lad reads as a girl, or as Nell's double.** He has the Rogue's face and long hair. Give him short cropped hair or a flat cap, and a harder face.
3. **District landmarks are lost at the raid camera.** Each district has one man-high cluster, outweighed by the generic covered crates. Give each district one tall shape that reads from the raid camera (a crane at the Quays, salt heaps at Saltmarket, a hide frame in Tanners' Row, a carcass rail in the Shambles, dye-cloth lines on Weavers' Steps, a chandler's sign in Candle Lane, and so on), plus a smaller piece in each section. The Keep's throne needs a tall carved back; its banners need wider cloth.
4. **Dispatch chests all look alike before they're opened.** Give each district's sealed chest its own shape or bold markings (the levy chest, Vane's tally chest, the ledger strongbox, the paybook chest, the register chest).
5. **The courier's bloodstain barely shows.** Make it darker and larger (`scripts/raid/world_things.gd`, the satchel).
6. **Halm's rings don't show** at either distance. Make them chunkier, or add a ring-heavy hand.
Only if the user reopens item 2: Brenner's Rusted tunic still has the stock medal, a tidy buckled belt and an intact hem up close. Cover the medal, swap in a rope belt, and make the torn hem and shoulder patch readable.

**Coming next from Claude, art needed when it lands:** rebellion jobs, each needing:
- a gallows with three condemned townsfolk;
- a townsman informer;
- broken-open granary stores;
- weapon racks;
- townsfolk in the streets: cowering in fights, back on the streets of freed districts.

## Review round 3: discipline first (Claude checked your last 15 commits)
Your scope was clean (no gameplay numbers touched) and the stills for the shield, prisoner walk, landmarks, chests and bloodstain hold up. But:
1. **Commit the open work as four separate commits now:** landmarks, chests, bloodstain, Halm's rings, each with its stills and its own README/design line. Your working tree has all four mixed.
2. **Finish review round 2 before anything else.** No more unrequested previews, exports or behaviour. Four unrequested commits went in before the round-2 fixes.
3. **Don't edit gameplay-owned files, even for one-line hooks:** `scripts/prologue/prologue.gd`, `scripts/old_baths.gd`, `scenes/raid/raid.tscn`, `scripts/raid/*`. Ask for a hook in `docs/codex-brief.md` and Claude will add it. Your prisoner walk reparents "Man" after the gameplay code queues it for deletion (`raid_world_art.gd:258-263`), which is fragile: ask Claude for a `released` signal instead.
4. **Run `tests/scripts_test.gd` before every commit**, not just smoke. A half-written `SHAPES.build_small` call broke the parse and hung `district_landmark_art_test` mid-session.
5. **The Tallow lad now has Brenner's stock Knight head with lighter hair**, so he reads as Brenner's double. Give him a flat cap, a different hair colour and stubble.
6. **Halm's rings:** they show up close on one hand only. Make them read on both hands at the raid camera.
7. **Jack previews, tiers 0–1:** cover the medal and use a rope belt.
8. **Performance:** `scripts/fx/art_parts.gd:4-16` makes a new material for every part (about 300 meshes with 260–290 unique materials per district, so nothing batches). Cache one material per colour.

**New to dress, when you're done with the above** (Claude's street life, `scripts/raid/street_life.gd`):
- townsfolk in civilian clothes for each part of the city (tagged `costume = &"townsfolk"`);
- a gibbet: weathered wood, a noose, a limp hanged figure, a TRAITOR placard;
- edict boards with sealed Varn sheets;
- a charred cart with smoke;
- the uprising's chalk mark and its green banner.

## Urgent: your prisoner test fails
`tests/prisoner_release_art_test.gd` fails on main: "District fixture supplies a bounded escape path" for the Shambles, the Bourse and the Keep, plus the walk checks. The raid's event (the prisoner) now picks its spot before Claude's street life places townsfolk and gibbets (commit "Fix: the raid's event picks its spot…"), so the prisoner stands somewhere new in those layouts. Make your escape route work from any open spot `raid_events.gd` gives him: path to the nearest opening on the navmesh, or have him just walk a few metres and fade if no bounded path exists. Then check the test passes for every district.

**Rebellion jobs to dress** (Claude's new `scripts/raid/gallows_job.gd`, `collaborator_job.gd`, `bread_job.gd`, `armoury_job.gd`, all plain shapes now):
- the gallows: scaffold, trapdoors, nooses, lever;
- the three condemned: hooded townsfolk, plus a hanged pose;
- the informer: a townsman of his trade (chandler, goldsmith, turnkey), his shop sign, a hanging pose;
- the granary stores: sealed flour sacks and a flour spill;
- the weapon racks: pikes and halberds, with a chain and padlock.
