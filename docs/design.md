# Corvasse: game design

The story bible is [story.md](story.md). This document covers the systems and their starting numbers. Every number here is meant to be tuned by playing.

## The core loop
**Hub (the Old Baths) → pick a district and a crew member on the city map → raid (a roguelite run) → result → week passes (news, hanging, reprisals) → hub**

One raid takes a few minutes (the bot gets through one in about two to two and a half). A full campaign is roughly 40 to 60 raids, plus 12 flashbacks.

## The city map
- **12 districts in 4 tiers** (see story.md).
- **Hold:** each district starts at **Hold 3**. A successful raid takes off 1. At **Hold 0** the district **flips**: it becomes free and unlocks its hub service.
- **Tier unlock:** a tier opens once **2 of the 3** districts below it are free.
- **Reprisals** (built in cycle 4; the numbers and words are in `scripts/story/faction_data.gd`):
  - **The roll:** at the end of each week (after a raid or a quiet week), every free district has a chance of a reprisal: **10% + 3% × Varn notice − 4% × Morale** (Morale is "The people" on screen), minimum 0. Nothing rolls below **Notice 3**, and a district freed or won back in the last **2 weeks** is safe. The roll comes from a seed saved with the campaign, mixed with the week, so a save rolls the same way twice.
  - **A reprisal:** the district goes back to **Hold 1**, **contested** (striped ochre over teal on the City page). Its service is **suspended** until the Varn are driven out: no smith, the fence turns back into Pell's man, and the apothecary's third dressing goes. The people lose **1**. The week's Gazette boxes it under the proclamation, the report says what was lost, and the bread line talks about it while it lasts.
  - **Driving them out:** an ordinary raid on the contested district ("Drive them out" on the City page opens the usual briefing). Winning restores **Hold 0** and the service, and the people gain **1**; there's no second unlock. A contested district still counts toward opening the tier above.

## Services unlocked by flipping districts
| District | Service | What it does |
|---|---|---|
| The Quays | **Smith** | Upgrade gear a tier (costs Coin); repair |
| Saltmarket | **Fence** | Sell loot for Coin; buy one random piece of gear per week |
| Tanners' Row | **Apothecary** | Wounded crew recover 1 raid sooner; a third field dressing; sells flasks, smoke bombs and bitter draughts (25 each; fire pots only from Wick) |
| Tier 2 | Informants, Printer, Recruiter | Side rooms on the raid map; Varn notice −1 a week; a fifth more experience |
| Tier 3 | Moneylender, Agitators, Physician | +20 coin a week; the people +1 every second week (to 7); the wounded mend twice as fast |
| Tier 4 | Armoury, Treasury, the Keep | A fire pot a week; +30 coin a week; the Keep's is the trial |

## A raid
### The Quays: a three-raid operation

The first liberation of the Quays follows Hold, advancing only on a successful extraction:

| Hold | Operation | Objective and final encounter |
|---|---|---|
| 3 | Empty the larders | Burn three supply stacks; clear a three-soldier cellar rearguard. Strand stays away. |
| 2 | Take his measure | Clear the counting house, take the dispatch chest, then survive 15 seconds **and** kill its finite three-soldier counterattack. Clear the cellar rearguard to escape. |
| 1 | Break the count | Clear the customs checkpoint; defeat Strand, a footman and a crossbowman in a customs yard with cover and open lanes. |

Strand has **270 health** and fights with his own blade and moves (DistrictData `officer_signature` "weapon", "moves", "combo"), not the shared greatsword: a one-handed sabre (the Knight's blade until Codex's sabre model) and **three counted cuts** he calls aloud ("One!" 0.55 s tell, "Two!" 0.4 s, "Three!" 0.55 s; 9, 9 and 14 damage) with **1.5 s** wide open after the third; a stagger between cuts breaks the count. His lunge winds up for **0.9 s** with **1.1 s** recovery. Other officers keep the greatsword profiles. Every 8 seconds, when ready to act with an idle guard available, he can call an order instead: a **1.8-second tell** (scaled by difficulty), then an ordered thrust from nearby idle footmen and a shot from idle crossbowmen, with their normal attack telegraphs. His **1.6-second recovery** leaves an opening. A ring at his feet and a persistent "Shove to break" instruction distinguish an order from his forward attack marker; the ring changes when the strike is sent. A shield shove during the order deals quadruple poise damage, breaking his 80 poise and cancelling the command. Interrupted guards resume their own behavior; dead guards are never replaced. Without guards, Strand fights alone. The entire squad must die before the exit opens.

**Veteran keeps Strand's two bodyguards.** Its increased incoming damage still applies, and its extra soldiers still populate the approach and the earlier rearguards. The final squad is capped to avoid a disproportionate first-boss difficulty spike. When an order is broken before the strike, the guards waiting for that count hesitate for **0.8 s**, then resume normally. Guards already fighting are unaffected: interrupting the commander buys an opening without disabling the entire squad.

Only Strand drops his duty roster and Named piece. Failed raids repeat the current operation. A successful final extraction records his death; subsequent Quays raids and reprisals use replacement troops and a checkpoint, rather than resurrecting him. Briefings, loading cards, raid goals and map labels follow the current operation. Burned warehouse sections replace intact stores in stages two and three. In every district, a quest job's raid (a prison break, a rebellion job) also ends at the cellar rearguard: an officer is met only in his operation's third raid.

**The Quays is hand-built and open** (cycles 7 and 8):
- **The map:** fifteen squares of 24 m, twelve places shaped by their use (`scripts/raid/district_maps.gd`, the `quays_*` templates), and each raid takes its own route through them.
- **Open edges:** outdoor places (`"open"`) meet with no wall or gate. The customs house, the warehouse, Strand's yard and the checkpoint keep their walls, doors and gates.
- **The whole Quays:** every place is built on every raid (`"whole"`); those off the route are quiet streets.
- **Past the edge:** rooftops and the harbour (`"backdrop"`).
- **The camera** eases back 4 m in open places.
- **Guards** stand at posts and walk patrols before you arrive, and reinforcements come through doors.

**Saltmarket is hand-built and open too** (cycle 10):
- **The places:** thirteen, from Carters' Lane down to the salt quay, among them the Permit Market, Gallows Square, the Weighing House, the salt pans, the salt sheds, the Salt Gate and Ferren's yard.
- **The routes:** raid 1 fires the salt in the Weighing House, raid 2 cuts the debtors down at the gallows, and raid 3 breaks the Salt Gate to reach Ferren.
- **Quest jobs:** a quest job can have its own route on a hand-built map (`DistrictMaps` "jobs"). The prison break goes through the pans to the salt sheds.
- **The hatch on an open map:** a yard whose rearguard falls before the job is done opens its hatch the moment the job is done.

**Stairs:** the Weavers' Steps stone stairs are climbable. An invisible ramp at about 41°, with side rails, sits under the steps, and the navmesh joins top and bottom.

### Every district's operation, and the rebellion's jobs
Every district falls over three raids the same way (`DistrictData` "operation"): two stages that hit the occupation, each ending at a cellar rearguard, then the officer in his own yard. Besides burning stores, taking papers, breaking a post and killing a named lieutenant, every district but the Quays has at least one of the rebellion's jobs, with people at stake (`scripts/raid/rebel_job.gd` and its four; the outcome in `scripts/raid/rebellion.gd`):

- **The gallows: stop the hanging.** Three condemned on a scaffold, each with a name over them. Walking in starts the hangman: every **12 s**, while any of the garrison there still stands, the next one drops and stays hanging, unless you cut their rope (E) first. Done once nobody's left on the boards and the garrison's down. Each one hanged costs the people **1** and is named in next week's Gazette; saving two or more lifts the people **1**. A lost or abandoned raid hangs all three.
- **The informer.** A Varn-paid townsman with a trade, by his own sign, out of reach until his guards are down. E on him opens a three-way choice: hang him from his sign (the people **+1**, Varn notice **+1**), let him run to the Commission with a message (Varn notice **−1**, the people **−1**), or keep him (nothing now; while you keep one, every raid's side rooms show on the map, and the Gazette carries his word). Done once chosen.
- **Bread: feed the bread line.** Three stores to break open (E); each brings **2** of the quartermaster's men. Done once all are open and the section is clear. Won: the people **+1**, Varn notice **+1**. Lost after opening one: the Varn hang people for the flour (the people **−1**, the Gazette's lead).
- **The armoury: arm the people.** Four weapon racks to break open (E). The first open brings **2** men, then **2** more every **12 s** while a rack is shut (three waves at most). Won: the people **+1**, and the district's next reprisal is **half** as likely. Lost after opening one: the Varn hang whoever they find arms on (the people **−1**).

| District | 1 | 2 | 3 (the officer) |
|---|---|---|---|
| Saltmarket | Burn the salt | **Gallows**: the salt debtors | The salt gate, Ferren |
| Tanners' Row | The levy rolls | **Armoury**: the levy's pikes | Sergeant Mauer, Varga |
| The Shambles | **Bread**: the meat ration | The slaughter gate | Foreman Grell, Sorn |
| Weavers' Steps | **Gallows**: short by one loom | Vane's tallies | The landing, Vane |
| Candle Lane | Corporal Bollen | **Informer**: Hobb Tarrant, chandler | The chapel barricade, Dask |
| Goldsmiths' Walk | **Informer**: Aldous Fitch, goldsmith | Halm's ledger | The melting house, Halm |
| The Bourse | Burn the scrip | **Bread**: the Council's grain | Corbel's paybooks, Corbel |
| Lindenhall Gardens | Captain Dallow | **Bread**: the officers' larder | The garden gate, Aster |
| The Outer Ward | The wall-stair | **Armoury**: the Ward armoury | Wall-Sergeant Wendel, Kask |
| The Treasury | The key register | **Informer**: Abner Slade, turnkey | The counting room, Vant |
| The Keep | **Gallows**: the duke's household | Knight-Captain Oake | The keep gate, Haldt's squad |

### General raid structure

- **Layout:** a generated chain of **6 to 9 sections** (streets, yards, interiors) in the district's style. It branches by one or two side sections, which hold caches or **quiet rooms**.
- **Objective section:** about 60% of the way through. One of: *free prisoners* (break the pens, then protect them for 20 s), *burn the depot* (light 3 points), *seize dispatches* (kill the courier before he escapes), or *silence the bell-ringer* (stop the alarm). Built: burning stores, seizing dispatches, breaking a checkpoint, killing a named lieutenant, freeing prisoners (the pens, the conscripts and the cold cellar, as quest **jobs**), and the rebellion's four jobs (above). The bell-ringer became a raid event (Seventh cycle).
- **Fire the warehouse** (the stores job, reworked 11 November so it isn't three button presses): light any one stack and the fire takes the next every 5 s; the ground round each burning stack spreads and burns whoever stands in it, Varn included. The way back burns shut, the way on opens even mid-fight, and the alarm adds two men to the next ambush. 18 s after the first stack catches the warehouse goes up: 40 damage to anyone still inside, and the Varn caught in it die. `scripts/raid/warehouse_fire.gd`; the stacks stay the raid's depots, so the quest count and the yard gate are unchanged.
- **Officer's yard:** the last section. The district's garrison officer fights here with escorts. Killing him wins the raid, and the exit opens.
- **Ambushes:** entering a combat section triggers it. The exits lock until it's cleared.
- **Healing in raids:** nothing else restores health, so the raid's length is the real enemy.
  - **Field dressings:** **2** per raid (**3** with the apothecary). Press R to bind: you're rooted for **1 s** while **40** health comes back over that second. A hit stops the binding; healing already done is kept, and the dressing is used up.
  - **Breather:** clearing an ambush restores **15** health.
  - Added after the bot playthrough: without them a raid's 15 to 20 enemies wore down 100 health with no way back.
- **Advantages:** quiet rooms offer **1 of 3**. All are ordinary things, and all are lost when the raid ends.
  - Whetstone: +15% damage
  - Good boots: −25% dodge cost
  - Brandy: +20 max health, heals 20
  - Captured buckler: +15 poise
  - Crossbow bolts: +1 throwable
  - Plus more in the same spirit
- **Loot:** Coin from strongboxes and off some of the dead (gang toughs, clerks, butchers, Tallow lads, duellists, pavisiers; elites carry twice). **Gear drops** come from the officer, the cellar rearguard (a weapon) and sometimes a shock trooper.
- **Win:** Hold −1, crew experience, and you keep the loot.
- **Lose:** the crew member is **Wounded** for 2 raids (1 with the apothecary; the infirmary halves it, never below 1), and the run's loot is lost. Nobody dies permanently.
- **The named enemies on screen** (cycle 15; `OfficerScenes`, `RaidScenes`): in a district's third raid, the first time you step into the yard with its officer there, his **entrance** plays (13-14 s: the yard, a close look at his habit, his name card, his yard line, which isn't also barked). At his death the first half of his **fall** plays (his death line and what he leaves behind); as you get out, before the raid's result, the street comes back out and "<District> · free". Inquirer Morrow's **warning** plays the first time he joins a fight, and his **fall** when he dies. Each plays once a campaign (skipped counts), never on later visits, in quest jobs' rearguard raids or held districts. They play on the raid's own world with the HUD hidden; the fight is frozen meanwhile (you, every enemy and their bolts and pots, the raid's jobs; music goes on), and after an entrance or the warning you get a one-second beat to move before they do. Hold Esc (or Start) to skip. The journal's scene list (`SceneData.replayable`) has them under the man's name.
- **Tanners' Row, hand-built** (cycle 11): twelve places on the 4 by 4 grid, the whole Row built every raid; each raid comes in its own way (the Climb, the hide wharf, the runoff ditch) and the conscripts' prison break has its own route to the drying yard's cages.
- **The briefing's route map** (cycle 12; `RouteMap`): in a hand-built district the briefing draws this raid's route from the real map (way in, job, cellar hatch, side rooms) with the places listed beside it; the district picture becomes a strip and Pell's word sits by the job. Other districts keep the old briefing.
- **The HUD in a fight** (cycle 13): a chip by the stamina bar names a learned move while its window is open (`player.ready_move()`); edge markers for an off-screen crossbowman aiming, a grenadier's pot or a shock trooper's charge (three at most); tips wait for the fight to end ("N tips waiting") and then show at the side, except the first survival tips; the arrival line is a slim band at the top for 4 s; the key hints fade to 25% after three raids (back while the map's open, or always with "Always show key hints").

## Crew progression (kept for good)
- **Experience:** win a raid: **100**. Lose: **40**. Each elite killed: **+10**. Each flashback: **+150**.
- **Levels:** from level L to L+1 takes **80 + 40 × L** experience. The cap is **20**.
- **Skill trees:** each crew member has **3 branches of 6 nodes**, each needing the one before. The sixth (the capstone) also needs level 10 and costs 2 points. They get 1 point per level and 1 per flashback, and resetting is free in the Old Baths. Brenner's:
  - **Shieldwall:** cheaper blocks, a longer parry window, a harder shove, *Light fingers* (officers drop a tier better), *Hold the line* (blocking is free for 2 s after a parry), then *Iron wall* (a perfect parry staggers everyone within 3 m).
  - **Veteran:** more stamina, cheaper rolls, a fourth belt slot, shorter hurt time, *Second wind* (once a raid, below 25% health, heal 25), then *Long night* (8 health a kill).
  - **The sword:** see the Sixth cycle; its capstone is *Executioner* (a heavy blow kills a staggered man below a third of his health).
  - Nell's are Knives, Light feet and Thief; Oddo's Polearm, The wall and Soldier; Ravel's The saw, Bottles and Physician.
  - **Moves on the board (cycle 9):** a move node has a second ring, crossed blades and rust red; its card says how to throw it (keys as bound), what it does, its stamina, who it's good against and the skill it took the place of. A Moves line under the tree lists them (unlearned ones dashed); the briefing's "Who goes" names the picked one's moves, and each move's first use in a campaign brings its tip card.

## Gear (kept for good)
- **Slots:** weapon, armour, trinket.
- **Tiers:** Rusted → Issue → Forged → Masterwork. Named pieces are unique sidegrades, with a story line each.
- **Stats:** damage, max health, poise, stamina, dodge cost. Each tier up adds roughly **+12%** to its main stat. Named pieces trade numbers for one special trait.
- **Prices** (balance pass, 28 November):
  - **Reforging:** the smith charges **60 / 150 / 300** a tier step (a quarter less with the forge).
  - **Buying:** Pell's man asks **three times** a piece's worth.
  - **Officer drops:** an officer or rearguard drops gear a tier below his district's (0 / 0–1 / 1–2 / 2–3), so the smith and Pell are the road to the top tier.
  - **Strongboxes** pay by city tier: 15–35, 25–45, 35–60 and 45–75 coin.
  - **The aim:** the next tier for one crew member costs about one raid's coin on the Waterside, two in Low Town and two and a half on the Terraces. The bot's result line reports coin per raid.

## Factions (kept for good)
- **Varn notice**, 0 to 10:
  - +1 for each raid (none for a raid gone quiet).
  - −1 a week from the printer, −1 from the map room, −1 for a week lying low; −2 for killing Inquirer Morrow; the "Bind no wounds" side goal cancels a raid's +1; the rebellion's jobs and Coss's calls move it by 1.
  - Higher notice means more garrison troops (from 6), Morrow, hangings of people you know (from 7) and more reprisals.
- **Morale**, 0 to 10: goes up when districts flip, prisoners are freed and bread lines are protected. Goes down with hangings you didn't stop and contested districts.
- **Influence** with the Council and the Tallow Men, −3 to +3, set by choices in hub conversations and some objectives. It unlocks their offers (Coin, black-market goods); the trial doesn't weigh it yet.
  - **How it's built (cycle 4):** influence starts at 0. Each faction sends an envoy to the Old Baths, and the tracker points to him. Each choice in his conversation shows what it changes under it. The People page shows each faction as a bar out from the middle once you've met its envoy.
  - **The Old Council's man, Master Ilian Coss** (secretary to Alderwoman Orlo), comes the week after the second district falls free:
    - *Take the stipend:* **+40 coin a week** while the deal stands; the Council **+1**, the people **−1**.
    - *"I'll think on it":* nothing changes, and he comes back next week.
    - *"Tell the Alderwoman the Varn eat from her warehouses too":* the Council **−1**, the people **+1**, and he remembers it.
  - **The Tallow Men's runner, Wick**, comes once Tanners' Row or any Low Town district is free:
    - *Accept:* the Tallow Men **+1**. They take **a tenth of each won raid's coin** (rounded up), and Wick keeps a barrow at the Old Baths that sells fire pots and flasks at **20** each.
    - *Refuse:* the Tallow Men **−1**.
    - *Insult him:* the Tallow Men **−2**, and the `tallow_grudge` flag for a consequence later.
  - **Warming up:** a deal that has stood **4 weeks** (the stipend taken, or the tenth paid) warms its faction by **+1**, once. For now that's the only way to reach +2.
  - **Offers at +2:** the Council's stipend rises to **60** a week. The Tallow Men sell kit at **15** and leave a free fire pot in the stores after every raid.
  - While a deal stands, its envoy calls again every 3 weeks. Keeping it costs something each time: Coss's clerks talk (Varn notice +1); Wick's lads lean on the bread line (the people −1).
  - Ending it at a call: the stipend (the Council −1, the people +1), or the Tallow deal (the Tallow Men −2, a grudge, and Wick takes his barrow).
  - The Council stops paying on its own once Varn notice reaches 7.

## Enemies
| Enemy | Role | Key numbers (start) |
|---|---|---|
| **Varn footman** | Basic melee (sword and shield); telegraphed thrust. Two or more within 7 m of you form a **shield line** across your front (1.6 m apart, shields up, at 70% pace); a shield in the line turns 35% of a blow from the front | Health 70, poise 30, damage 18, wind-up 0.7 s |
| **Crossbowman** | Keeps 7 to 10 m away; a red **aim line** shows where the bolt will go; long reload after each shot, then he **shifts** 3.5 m to a side spot that still sees you (no shot while moving) | Health 45, poise 15, bolt damage 25, aiming 1.0 s, reload 2.5 s |
| **Shock trooper** | Heavy armour; his charge lane shows on the ground, then he **shoulder-charges**; hitting a wall stuns him for 2 s | Health 140, poise 60, charge damage 21 (bash 13), telegraph 1.0 s |
| **Gang tough** | Fast, weak brawler; from 3.5 to 8 m he squares up and shouts (0.45 s), then **rushes** you into a jab (every 4.5 s at most); below 30% health he runs, sometimes drops Coin | Health 35, poise 10, damage 10 |
| **Garrison officer** | Elite; a sweep (wide, short) and a lunge (narrow, long); calls out each attack | Health 300 (× the district's officer health, 1.0 to 1.4), poise 80, sweep 20 and lunge 23; one footman guards the yard with him |
| **Shieldman** | Blows from the front land on his shield and wear his guard; he bashes back. From behind, or once his guard breaks, he's open | Health 80, poise 40, bash 12, thrust 16 |
| **Butcher** | A telegraphed cut, two quick ones, then he's open; a stagger breaks the chain | Health 45, poise 12, 8 a cut |
| **Commission clerk** | Keeps away; six seconds after he sees you he whistles once and two footmen come; one to an ambush. In a hand-built room he **runs for the nearest door** and whistles as soon as he's there | Health 30, poise 8 |
| **Skirmisher** | Circles to your back before he stabs, then does it again | Health 40, poise 12, stab 14 |
| **Grenadier** (Low Town up) | Hangs back 6 to 9 m and lobs fire pots; a ring shows where each lands, and the ground burns | Health 50, poise 12, wind-up 0.6 s |
| **Harbour warden** (the Waterside's own) | Casts a boathook 3 to 6 m along a thin line; if it lands he drags you to his feet; jabs up close; between casts he **works round your flank** at his distance | Health 65, poise 30 |
| **Tallow lad** (Low Town's own) | Lobs pots of fat: on the slick you move at half speed and can't roll | Health 45, poise 10, coin 2 to 6 |
| **Commission duellist** (the Terraces' own) | No shield: turns the first 2 blows from the front with a riposte, then his guard is spent for 3 s | Health 60, poise 25, coin 4 to 9 |
| **Pavisier** (the Citadel's own) | Plants a tall pavise between you and the nearest crossbowman; blows from the front barely wear him | Health 90, poise 50, coin 5 to 10 |

## Art direction

- **Missing speaker portraits:** six 400x400 rendered JPEGs fill the existing gaoler, Arlan, Coss, Wick, Pell's man and Jessen resource paths. Warm side lighting matches the current kit portraits; Jessen uses a cool Commission palette. The original character geometry, source textures and rigs remain intact, with the approved Tallow head/cap reused for Wick's render copy. Portrait framing protects faces in the 260x200 selling crop and 250/150/60-pixel UI uses. Jessen's existing reputation-only concealment remains authoritative; her known-identity image is verified separately in a diagnostic review save.

- **Dye-works floor wear:** Weavers' Steps uses a local blue-dye finish on the existing ground around `dye_works` vat markers. Broken stains and stretched runoff retain timber joints; raised kit surfaces and actors keep their materials. No treatment appears in layouts without a dye works, or outside its work areas. Original geometry, batching, collision, navigation and lighting are retained; rain uses the existing material update.

- **Chandlery floor wear:** Candle Lane's existing surface material adds broken dull tallow islands and dark grease around the generated `candle_works` tubs and worktables. The ground-only finish stops outside those work areas; lane, chapel, raised surfaces and actors retain their finish. Materials are local and follow rain. Original kit meshes, batching, lighting, collision and baked navigation remain intact.

- **Quays dock surfaces:** the existing grim-surface material has a Quays-only brine treatment. Broad dark soaking and restrained drying rims cluster around the generated dock/warehouse stock; brackish vertical staining fades below knee height. Existing timber, stone, plank joints, characters, lighting, collision and baked navigation are retained. Rain drives the same local materials as the existing district finishes. No new geometry, texture assets or scene layout is introduced.

- **Uprising marks:** the original pole/crossbar, five-stroke emblem, green and wording remain. An unchanged existing dungeon banner mesh fits exactly inside the old cloth box; its fragment colour projects the original rectangle/angle data onto the real folded surface. The back remains plain green, with normal stock two-sided PBR lighting. Existing chalk stroke nodes receive an opaque matte grain finish without their former emission. Original shared materials are not mutated; fixture transforms, label instances, collision and navigation remain unchanged. Only free/contested fixtures are dressed, including layouts with no suitable chalk wall.

- **Street gibbets:** existing timber geometry receives the approved gallows finish, fitted iron joints and sparse splits. A straight fitted cord and collar loop follow the original hanged figure through its existing sway. The stock model, head, skin, materials, active tree and `Lie_Pose` remain intact. Only the original placard's forward mounting moves to clear the actual posed torso; its exact label and board mesh remain, with fitted suspension cords. Source placement, collider and navigation stay unchanged, and freed streets receive no gibbet.

- **Townsfolk clothing:** the eleven existing family/tier combinations keep their original models, head meshes, skins, poses and active animation trees. Four palettes and fitted vest/apron/patch pieces distinguish dock workers, Low Town tradesfolk, terrace servants and Citadel prisoners. Cloth copies clipped front torso facets with their original interpolated skin weights, including steep surfaces; head/hand/ankle pixels remain protected, with only the hood cloth recoloured on the combined hooded head. Finite cached palettes regenerate their distant levels; tint-dependent materials stay local. The original cowering, fleeing, watching and helper-stone behavior, placement, collision and navigation remain authoritative.

- **Armoury racks:** fitted timber, iron collars, linked chains and padlocks replace the plain rack visuals inside the same envelope. Tanners' Row stores five pikes; the Outer Ward mixes three existing approved bills with two pikes. Weapons inherit original `Arms` visibility and the chain/lock inherits `Bar`, leaving an empty frame on opening. Heads stay upright and clear both rails; original mesh resources, transforms, collider, reinforcement timer, counters and completion rules remain unchanged.

- **Rebellion stores:** reusable approved sack, parcel and crate parts fit the original pallets. Sealed goods inherit the original `Top` visibility; a visual observer reveals a torn sack and low flour residue after the existing opening callback. Powder meets the measured floor height, replacing only the generic floating disc's visibility. Shambles ration bundles have no flour; Lindenhall includes a small wine crate. Original store nodes, resources, prompts, counters, reinforcement waves, colliders and navigation remain unchanged.

- **Informers:** the chandler, goldsmith and turnkey retain stock Knight, Mage and Barbarian heads and rigs, with stock Mage clothing, plain caps, a letter and their own trade sign. The observer follows the original guarded/kneeling/choice states; the existing hanging and escape movements remain authoritative. Fitted ropes meet the real collar, boots stay above the floor when kneeling, and the letter is hidden after the choice. Original interactions, choices, costs, collision and navigation remain unchanged.

- **Gallows and condemned:** approved timber, iron, planked traps, nooses and bound civilians dress the original job. Rogue, Mage and Barbarian heads/rigs stay stock at normal scale, with fitted stock hood cloth. Visible cords meet their actual collars without changing logical neck anchors. Visual rear-edge hinges clear the figures while gameplay rotations, short drop, interactions, navigation and rewards remain unchanged. Freed figures remove hood/bindings and use the existing run clip under the original walk-off movement.

- **Smouldering carts:** a smoke-only variant of the existing fire FX sits on the exposed tilted cart bed. Twelve small particles use the same lit smoke texture, lifetime and turbulence, with a cool-grey ramp and private updraft to clear the existing rubble. Cart/rubble geometry, materials and transforms remain unchanged. The effect adds no flame, glow, light, sound, collision or damage, and retires with its owning cart.

- **Street edicts:** the existing boards reuse the approved notice-board finish and retain the same heading label and wording on the top rail. The art fits their existing 1.6 m footprint, handles generated node names and dresses once even when a raid has no optional event. Other street fixtures, freed districts, collision and navigation are unchanged.

- **Shared prop finishes:** `art_parts.gd` caches exact-colour matte materials, with separate normal and two-sided variants. Local lantern/ember emission and apron textures duplicate the shared base before specialization; existing hit overlays remain per character. Twelve actual raid measurements reduced unique effective materials from 383–769 to 129–153 with identical geometry and visual-property signatures. Separate meshes still have separate draw submissions; no mesh batching or frame-rate claim is included.

- **Early heavy previews:** only `jack_0.scn` and `jack_1.scn` replace the medal/ribbon and buckle with a flush cloth closure and fitted rope belt. The structural waist remains closed and is dyed as cloth. These are private static-preview edits; worn meshes, higher heavy tiers and all leathers are unchanged. The exporter has an explicit early-jacks-only mode.

- **Prisoner route coverage:** visual escape destinations use interior floor tiles, checked against the existing navigation map and swept static-world capsule. They no longer depend on large-prop placement spots, which missed safe destinations after event ordering changed. Original section bounds, route length, blocked-exit stopping, reward and cleanup rules are retained.

- **Prisoner release ownership:** art consumes the existing `RaidEvents.prisoner_released(body, man)` event synchronously, detaching the same visual before gameplay queues `Man`. The old `used` listener ordering is no longer involved in detachment. Original rewards, post interaction, chain removal and escape route remain unchanged. Unused per-surface overrides beneath the prisoner's whole-mesh clothing materials are released without changing the active appearance or head.

- **Plank-shield trophies:** the existing knot, seal and plume are fitted to the actual board/strap surface only when the stock round geometry is hidden. Other heavy shields and leather shields retain their original offsets. Repeated dressing detaches old trophy nodes before replacement so their names remain stable.

- **Halm's hands:** three fitted bands and a thumb signet on each stock fist give two gold accents in his existing two-handed grip. Individual seals are close detail; forearms naturally occlude the hands in the stab wind-up. Original hand meshes, bone motion, sword, collision and combat remain unchanged.

- **Courier blood:** the satchel's two existing floor planes form a broad dark-maroon pool and smaller drop. A blood-only mask removes the dry residue's broken speckle pattern; ordinary district residue keeps its existing shader settings. Floor height is taken from the actual support beneath the satchel. No collision or interaction changes.

- **Sealed dispatch chests:** six district fittings distinguish the closed objectives: Quays tally boards, Tanners' stitched hide, Weavers' cloth and tape, Goldsmiths' iron strongbox, Bourse paybooks and Treasury register bands/keyplate. Lid fittings follow the existing hinge and the seal releases on opening. Contents, rewards, collision and navigation remain unchanged.

- **Landmark visibility:** all twelve main fixtures rise above the generic stores; smaller trade fixtures replace existing eligible props throughout the sections. The Keep has a tall carved throne back and wider cloth. Existing blocked footprints, navigation and collision stay fixed; the Outer Ward's wall-only gatehouse has no eligible small-prop replacement.
- **Palette:** soot-black, wet stone, bruised blue night, with fire as the only warm colour. Blood is dark, not bright.
- **Lighting:** cold moonlight, hot fires, heavy fog. Each raid district has a restrained night palette and warm character fill for visibility: cool walls in the Citadel, smoky warmth in Low Town, and softer tones on the Terraces. Interiors are lit only by fires and candles.
- **District wear:** Saltmarket has crusted salt near stocked stalls and stores, Tanners' Row has lye-worn surfaces, cloth and tubs around its vats, and the Shambles has dark stains, provisions and blades near its butchers' work areas. Existing kit pieces dress the workspaces without changing collision or paths.
- **District landmarks and objectives:** each raid replaces one blocked fixture with its district's hoist/net, salt scales, hide vat, butcher's beam, dye cloth, candles, goldsmith's sign, coin table, garden bust, siege winch, vault facade or throne. Replacement preserves the existing collider, navigation and surrounding placements. Twelve supply skins match the operation's goods; the six dispatch jobs have sealed chests with district contents and a lid that opens on the existing used signal. Named lieutenants retain their shock-trooper body and weapons, with a ridged helmet and short ochre mantle.
- **World objects and events:** the notice board carries a sealed order, the courier satchel sits above a bloodstain, and marked crates leave timber debris when smashed. The alarm rope becomes a cut end and floor coil when severed. On release, the existing unarmed Mage visual is detached before the placeholder is freed, leaving loose chains. It follows a short route checked against the existing navigation and static obstacles, wholly within its section, and stops safely if no route is available. The visual retires after its full bounds leave the current camera view briefly. No new actor, collision, navigation or rescue reward is added.
- **Street life** (`scripts/raid/street_life.gd`, placeholder shapes for Codex): two to four townsfolk of the district's own sort (dockfolk, tradesfolk, servants, prisoners) stand in the fight sections and quiet rooms, without collision or AI. When their section's fight starts they cower on the ground with their backs to it, or run for an opening and are gone; they never take part. Occupied districts have a gibbet with a hanged man under a TRAITOR board, one or two Varn edict boards, and a barricade or a burned cart. In a freed or contested district four to six people stay and watch, one has a word of thanks or warning, and the uprising's mark is chalked on a wall beside its green banner. The notice board there carries the uprising's broadsheet instead of the Varn order (the printer's, while that service works; else the people's own words). In a contested district one townsperson in a fight section helps once a raid: when you're below half health within 10 m, they throw a stone that staggers the nearest soldier (1.5 s) and shout. Solid pieces stand on open tiles and the navmesh routes round them.
- **Models:** low-poly CC0 kits, darkened and desaturated with material overrides. The Varn wear **ochre and grey**, Corvasse wears **faded teal**, and the gangs wear mismatched leather.
- **New enemy silhouettes:** the Commission duellist wears a split dark civilian coat and carries a thin fencing blade; the harbour warden wears olive oilskins and a sou'wester, carrying a boathook upright before bringing it into the existing jab animation. The Tallow lad has a stained smock, pot sack, rag-sealed clay jug, fitted flat cap, dull auburn crop and subtle surface stubble on his private head. Only covered hair is recessed beneath the cap; his skull and face shape remain unchanged. The pavisier has a nearly full-height wooden pavise painted with the Varn mark, held in the existing upper-body guard pose while active. All retain their original rigs, attacks and collision; art observers follow existing states only.
- **Brenner:** already a battle-hardened leader, he starts in dull brown-grey cast-offs with cloth stains, a sewn shoulder patch, cracked belt and damaged hem, plus a makeshift plank shield. His base remains the exact stock KayKit Knight head mesh, haircut, mouth and body proportions. The user approved only a pale healed brow-to-cheek scar and darker brown-grey hair with grey temples; these are surface colours on the original mesh, without floating face geometry or a limb-length modifier. His later heavy armor fits existing armor assets to the original rig, with darker mail or plate, spiked shoulders and shield, a worn mantle and a red strip. His blade changes independently with its own tier; trophies from fallen officers attach individually to his gear. Light leathers replace the torso, arm armour, greaves and heavy cape with skinned leather clothing, a hood fitted around the original head, an asymmetric cowl at Issue and reinforced leather panels at the upper tiers. They keep a plain round shield and earned trophy anchors. Equipping the heavy line again restores its full geometry. Named armor keeps his highest earned armor stage. His keep-stair memories keep the old guard appearance.
- **Crew alternate weapons:** four increasingly broad, dark tiers for Brenner's axe, Nell's paired cargo hooks, Oddo's maul and Ravel's sword-cane. Upper tiers gain grip wraps, bands and heavier heads within the existing reach. Oddo uses the kit's two-handed idle only while carrying the maul; switching back restores the bill's idle. Hand slots, combat clips, timings and collision stay unchanged.
- **UI:** muted parchment and iron. A serif display font (OFL).
- **Weapon item art:** the inventory, inspect view and pickup icons use exported equipped geometry for all four axe, hooks, maul, cane and Brenner sword tiers, plus Oddo's existing bill. White item tint preserves the approved materials. Ravel still shares the sword item id with Brenner; his prepared saw preview needs crew context and a distinct icon-cache key from the coder, as specified in `docs/crew-weapon-item-art-handoff.md`.
- **Armour item art:** four static garment previews per heavy/leather line reuse the actual worn torso, belt, cape/shoulders and cowl layers. Previews omit heads, limbs, weapons and earned trophies. Palette UVs and approved materials remain; white item tint and upright placement replace the stock item tint/rotation. The full outfit and rig in play are unchanged.
- **Morrow:** civilian sleeves and split coat on the existing Knight skeleton, a broad travelling hat, short sword and paper satchel. Hunter marks visibly accumulate: wraps on the exposed sword hand at mark 1, paired shin splints and a knee hinge at mark 2, then an uneven cheek scar in the original face material and an asymmetric torn coat at mark 3. The underlying clothing is cut to match the missing coat tail. Attachments follow the original bones through walking and attacks. The warrant item uses a folded, sealed paper packet. Ordinary district officers retain their own models.
- **District officers:** twelve individual head shapes, haircuts and costume details keyed on `signature.district`, on the same Knight rig. Strand carries a tally board; Ferren a salt-crusted coat and crossbow; Varga an oversized helmet; Sorn an apron and cleaver; Vane tape and a red cord; Dask wax, lantern and tallow pots; Halm a chained ledger and rings; Corbel coin pouches; Aster an open-faced plumed helm; Kask a held wall shield; Vant keys and a lantern; Haldt a black cloak. Sorn carries his cleaver throughout combat, and Kask uses her wall shield in the existing two-hand grip with its roll corrected for upright bashes. Other officers keep their swords. Larger exposed history props and distinct coat lengths remain readable at raid distance. Combat profiles, reach and collision remain unchanged; Kask gains no blocking mechanic. The crossbow and tallow pot still follow their existing action and interruption states. Morrow remains separate.
- **Old Baths improvements:** the infirmary and boiler forge each open from the hall, and a supported stair leads to an upstairs map room. The forge has a visible water basin. Buying the infirmary replaces the old bedroll visuals with cots, linen, bottles and a boiled-water pot; buying the forge adds an ember hearth, anvil and bellows. The map remains usable before purchase, while the map-room improvement adds a chart, ledgers and runners' notes. Existing purchase flags and station interactions are retained.
- **Cellar exit:** plank seams, iron straps and bolts follow the existing hinged doors. A linked chain and padlock disappear together when the hatch opens. Capstones, shallow treads and dark interior liners suggest the stair below; the existing lantern brightens on opening. These decorative meshes add no collision or navigation sources, and the exit remains an interaction rather than a traversable staircase.

## This cycle builds (first tier playable)
- Housekeeping and these docs.
- The CC0 asset pipeline and animation.
- Hit feedback.
- Tier 1 enemies: footman, crossbowman, shock trooper, gang tough and officer.
- Procedural raids for the Waterside, with the Quays and Saltmarket styles.
- The hub city map with Hold and flipping, the smith unlocked by the first flip, and wounds, experience, Coin and saving.

## Second cycle: movement, the opening, and the story on screen
- **Weighty movement:** momentum and lean, directional strafes and rolls while locked on, sprint and the running thrust, the shield (block, parry, shove), and a camera that leads your movement.
- **The opening:** five narrated cards, then "Thursday", a fixed-layout breakout that teaches one thing per room. Blows land at 70% there, and dying restarts the room.
- **Quests** (`scripts/story/story_data.gd`): each step moves on when its condition holds: a flag, talking to someone, stores fired or kills of a kind on raids (counted live), a raid won in a district, or a district freed. Rewards are coin, morale, or a sword tier. The tracker shows the tracked main quest and one errand; in a raid, the raid's next step comes first, with its side goal under it ("Side goal done" once it is).
- **The case board:** evidence cards come from the prologue and conversations; pairs that can't both be true get a red stamp. Next cycle, a contradiction unlocks the flashback that settles it. Some evidence is a lead you carry, not a card (Strand's roster, the scouts' orders, the poppy ledger, the Varn ship's manifest). Under the centre card's question, a "What we know" line: the case file's, then the last memory told's (docs/story-spine-draft.md). After Nell's postern as it was, a won raid from Low Town up turns up the ship's manifest (Tam died aboard); she reads it at the Old Baths (`tam_known`). Once she's told it and Notice is high or the stair as it was is told too, Jessen writes once on the week's report: Nell's name at the trial for a peace. Brenner's own telling of the stair, with Arlan already at the Old Baths, has Arlan speak straight after.
- **People:** what you've learned about each person, dated by week, and the choices they'll remember.
- **Each week:** the raid report, then the Gazette. Its proclamation follows Varn notice: thanks at 0–1, a curfew after a raid at 2–3, a warning against sheltering fugitives at 4–5, a bounty on Brenner at 6–7, and doubled patrols beyond. A wanted notice for Brenner appears from Notice 3. What the raid did makes the paper both ways (`scripts/raid/rebellion.gd`, `scripts/story/city_news.gd`): a Commission **Notice** in the side column (an informer murdered or thanked, flour or arms stolen, an officer "recalled with honours", a prisoner taken from his chains, a company "withdrawn to winter quarters", Morrow dead), which takes the bread line's third rumour's room, and the bread line's own version (the condemned left up for the crows, the officer's last words, the prisoner home).
- **Tips:** shown once each, kept in the journal under Lessons. A key a tip names is the one bound now. The newer systems each have one, the first time they come up: elites, the alarm bell, a patrol, a prisoner, the side goal, a target job's named man, each district's own soldier (warden, Tallow lad, duellist, pavisier), smoke bombs and bitter draughts on the belt, the quartermaster, tempering and a sixth skill.

## Third cycle: sound, items, skills, difficulty, the pens and the first flashback
- **Sound:** music by mood (title, prologue, hub, raid, officer), ambush drums that come and go, stings for a won or lost raid, and ambience loops (wind, harbour, rain on some seeds, cellar drips, braziers' fire). Credits in CREDITS.md and on a credits screen.
- **Difficulty:** Recruit (damage taken ×0.75, wind-ups +15%), Sergeant, Veteran (damage taken ×1.25, one more enemy per ambush). The bot wins about 97%, 40% and 10% of raids.
- **Items:** gear (weapon, armour, trinket; Rusted to Masterwork, plus each tier-1 officer's Named piece), kit on a three-slot belt (fire pots, flasks), valuables sold to Pell's man at half or the fence at full worth, Pell's man's weekly stock of six pieces of gear at two and a half times worth (tiers follow the freed districts; the fence's piece and the apothecary's kit join it), and keepsakes with a turning close-up.
- **Skill trees:** Brenner's three branches, in the crew dossier.
- **A Name in the Pens:** when the Quays fall the smith says the Varn marched their prisoners up to Saltmarket's salt sheds. While the quest asks for it, a Saltmarket raid's job is the pens:
  - three cages; E breaks each lock, and its prisoner stands;
  - the third lock starts a **20 s hold**: a wave of **4** (5 on Veteran) comes in from the yard side, half at once and half at 8 s, while the prisoners walk out by the way you came (1.6 m/s);
  - when the time is up the yard unbars. The quest's next step is talking to **Nell Quarry** at the Old Baths: she asks after Tam, claims she was nowhere near the sea wall (a case-board card tied to the postern), and gives you the pens' key. +1 Morale.
  - A district already free can still be raided for a quest's job; it doesn't lift Morale again.
- **Flashbacks:** a memory opens once its evidence is pinned to the case board; played from the board or the Old Baths fire, with no week passing. The first, **the keep stair** (needs the case file, with the Commission's note on the unguarded stair, Brenner's account and Strand's duty roster, which Strand drops the first time he falls):
  - the hall at the foot of the keep stair, the duke's party climbing; three waves (3 footmen; 2 footmen and a crossbowman; 2 footmen and a shock trooper), then six more pour in and the memory fades;
  - blows land at **65%** in the telling, **35** health back between waves, no dressings; falling tells that wave again;
  - the closing card: "The duke got clear. I held them on that stair until they overwhelmed me at the last." *That's how he tells it.* The first telling gives **150** experience and a skill point.

## Fourth cycle: the crew, the truth, Low Town and the city's politics
- **Nell Quarry, playable:** knives, two rolls in a row, the catch, strikes from behind ×1.5; her own tree (Knives, Light feet, Thief). The bot wins about 91% (Recruit) and 36% (Sergeant) with her.
- **The keep stair as it was:** the second telling, cold and grey, unlocked by the treasury clerk's statement (Varga) once the first is told.
- **Low Town (tier 2):** the Shambles (informants), Weavers' Steps (printer) and Candle Lane (recruiter); seven templates; the Varn grenadier; Named pieces for Sorn, Vane and Dask; The Lad on the Stair (Pim Arlan, out of the cold cellars).
- **Reprisals and factions:** see Factions above; contested districts and Drive them out.
- **Save slots:** three, with play time and an overwrite warning.
- **Art:** wall torches and lanterns, floor clutter, rain on rain seeds, rim-lit characters, hub lamps, a softer key light.
- **Fixes:** a Godot 4.7 race that left some raids with no navmesh (regions now build in step); a marker on the way out once it opens.
- Controller support was dropped by choice.

**Nell's memory, the postern:** once her account is pinned, the next harbour strongbox holds the watch log ("a dock girl seen running from it"). The two cards are stamped "She was there", and Hear Nell tell it plays the memory as Nell: two waves of Varn scouts at the unbarred postern, then through it to find Tam's boat. Closing card: "That's how she tells it." 150 experience the first time.

**Nell's memory, as it was:** once she has told it her way, the next officer from Low Town up carries the scouts' orders ("The girl lifts the postern bar from inside. Promise her the brother. Leave nobody at the door."). It isn't pinned up: talk to Nell at the Old Baths, and she tells it as it was, in the cold look (`postern.gd` with `honest`, `scenes/flashback/postern_honest.tscn`). She lifts the bar herself, the scouts she let in turn on her, the blows land as hard as they did, and she ends on the quay waiting for a boat that never comes. 150 experience the first time.

## Fifth cycle: the whole city
- **Tiers 3 and 4:** Goldsmiths' Walk, the Bourse and Lindenhall Gardens, then the Outer Ward, the Treasury and the Keep, built from the existing section templates, each with a named officer and a service (see above). The Keep opens once the Outer Ward and the Treasury are free. Main quests: The Terraces (free the Bourse), The Citadel (Outer Ward, Treasury, Keep).
- **The Keep's last raid:** Marshal Haldt with a shock trooper, a footman and a crossbowman, giving orders like Strand.
- **The trial:** freeing the Keep opens it at the Old Baths. The Council or Brenner can always be named; Nell once she's told the postern as it was; the Varn once the honest keep stair is told; the heir once Ravel joins. Each verdict ends the campaign on its card and returns to the title.
- **Losing:** the people's spirits at 0 with Notice 8 or more breaks the uprising ("Corvasse stays Varn"); spirits at 2 or less with Notice 7 or more warns first.
- **Escalation:** one more Varn per ambush from Notice 6, and one more in the Citadel; the briefing says why.
- **Hangings with stakes:** from Notice 7 the Commission hangs someone you know instead of a stranger (Hedda, Col, old Barret, Jory, by who you've met), once each: the Gazette, the week's report, the people −1, and a word from Pell.
- **Four new enemies:** the shieldman, butcher, Commission clerk and skirmisher (table above), on placeholder models until Codex dresses them.
- **Flavour:** every enemy type shouts (ambush, hurt, a comrade down), each officer has words as you enter the yard, the crew remarks on each district, fallen officers sometimes carry letters home, and Pell, the smith and Nell talk about each new tier.
- **Balance:** the bot plays each tier at a player's level there (`--level`); officers and shock troopers hit softer, and the upper city has fewer shock troopers.

**The Council sells you out:** while you take its stipend and the people's spirits reach 8, Coss tells the Varn, once, where you freed last: a reprisal there, a Gazette notice and a rumour about "a list on Council paper". The coin keeps coming.

**Continue lands where you left off:** after Continue or Load, the first arrival at the Old Baths opens the journal on the tracked quest.

## Sixth cycle: combat that bites, officers with faces, the rest of the truth
- **Combat:** Brenner's chain is 15/18/34. Each level is worth +5% damage and +6 health; weapon tiers +20% each, armour tiers +15 health. A staggered enemy takes x1.5 (an "opening"); a parry or catch makes the next blow a riposte (x2). "Open ×1.5" and "Riposte ×2" show over the enemy, and tip cards teach both. A killing blow throws the body back.
- **Brenner's sword branch** (replacing Looter): Edge, Riposte (x2.5), Cleave (the heavy blow sweeps everyone within 2.2 m ahead), Butcher's work (openings x2), Momentum (20 stamina a kill).
- **The breakout:** Brenner starts with only his shackle's chain (`Player.arm`): he works the cell bar loose, takes the gaoler's sword and tears a plank off his cell door for a shield. The loose sword uses his stage-zero mesh and material; the visible threshold boards reuse his plank-shield fittings.
- **Officers:** each has a voice (a line at half health and one at death), a briefing warning, and a habit (`officer_signature` in district data, `officer.gd`): Ferren's crossbow, Varga's panic, Sorn's cleaver, Vane's sweep-sweep-lunge, Dask's tallow, Halm's and Corbel's reinforcements, Aster's and Haldt's wrath, Kask's charge, Vant's shock trooper. Every officer but Haldt drops a Named piece; drops rise with the district's tier.
- **Brenner's revenge arc:** gear named for four stages (Condemned's jerkin to Defaced plate, Gaoler's sword to Headsman's falchion); his look follows the best jack-line armour he's earned (`Items.armour_stage`); trophies from fallen officers (`brenner_trophies.gd`); in Defaced plate the garrison knows him (gang toughs run, clerks falter, "It's him").
- **Armour weight:** mail and plate make rolls dearer and the run slower; the Outlaw's leathers trade health for a second roll.
- **Crew call-ins:** on C, once a raid, the highest-level crew member at home helps (Nell staggers everyone near, Oddo's bill sweeps, Ravel's fire pot, Brenner's rally). Vant's keyring makes it twice.
- **Memories:** Nell's postern as it was (the scouts' orders, shown to her); Oddo's sea wall and the signal fire (fills the case board's last gap); Ravel's corpse cart, a sneak past lookouts (the poppy ledger, a Terraces strongbox). The trial's Nell, heir and Council-with-evidence verdicts need them.
- **The week's condition** (from the campaign seed): rain (crossbows misfire), fog (strikes from behind x1.5), curfew (one more per ambush, fuller strongboxes), a feast day (slower enemy wind-ups), or quiet. Named in the briefing; the Gazette warns of next week's.
- **The Old Baths improve** (bought from Pell): an infirmary (150: wounds half as long, never under a raid, and one more dressing), a forge (200: reforging a quarter cheaper), a map room (180: Varn notice falls by one each week).
- **Balance:** officer health rises by tier (x1.2 to x1.6); Low Town adds one man per ambush, the Terraces and Citadel two.

## Seventh cycle: the raid's texture and the long game
- **Stage mixes:** each operation stage leans its district's pool three times toward a sort of soldier: regulars first (footmen, clerks, toughs), then specialists (crossbows, grenadiers, skirmishers, duellists, wardens, Tallow lads), then heavies for the officer (shieldmen, shock troopers, butchers, pavisiers). From the Terraces up the first stage has one more man an ambush; on the Waterside the last stage does.
- **Each tier's own soldier:** the harbour warden (Waterside), the Tallow lad (Low Town), the Commission duellist (Terraces) and the pavisier (Citadel), with a tip the first time each is seen (see Enemies).
- **Each district's own garrison** (28 November): footmen are filler (at most a quarter of a pool), never the core.
  - The Quays: customs men (wardens, clerks).
  - Saltmarket: salt guards (shieldmen, crossbowmen).
  - Tanners' Row: gangs (toughs, butchers).
  - The Shambles: butchers.
  - Weavers' Steps: toughs and grenadiers.
  - Candle Lane: Tallow lads.
  - Goldsmiths' Walk and the Bourse: duellists (and clerks on the Bourse).
  - Lindenhall: skirmishers.
  - The Outer Ward: shieldmen.
  - The Treasury: pavisiers and shieldmen.
  - The Keep: shock troopers and pavisiers.
- **Each tier's own music** (raid and ambush tracks), each district's own ambience, and a sky hook for its own night (Codex sets it).
- **Elites:** 5%, 12%, 18% or 22% of soldiers by tier carry a word over their heads: Armoured (health ×1.5, guard ×2), Swift (faster), Burning (sets you alight) or Hardened (health and blows ×1.25). Each carries twice the coin.
- **Named lieutenants:** a target job's man is an elite shock trooper with a name, among the objective's men; killing him opens the yard.
- **Officers' arenas:** each officer fights in his own yard (`DistrictData` "yard"), and the stages' cellar rearguards fight there too. The way out is a chained **cellar hatch** against the yard's back wall: it opens once the yard is clear, and a marker points to it. A rearguard leaves a weapon from the crew's lines, at an officer's tier.
- **Raid events** (`raid_events.gd`, 60% of raids): an alarm **bell** at the job (cut its rope inside 60 s, or 3 more men wait in the yard), a **patrol** of 2 that finds you 20 s after the job, or a chained **prisoner** to cut loose (the people +1 if you get out).
- **World things** (`world_things.gd`): a notice board with the district's news, a courier's satchel with a letter, and two or three crates to smash, placed from the raid's seed.
- **Side goals** (one a raid, from the seed, shown in the briefing): smash every crate (20 coin), get out inside four minutes (25 coin), bind no wounds (no Varn notice from the raid), or, from Low Town, kill an elite (a valuable).
- **Kit:** fire pots (G), flasks (V), smoke bombs (X) and bitter draughts (B) on a three-slot belt. Wick sells all four at 20 (15 at +2) while the Tallow deal stands; the apothecary sells all but fire pots at 20.
- **Tempering** at the smith: a worn Masterwork weapon that isn't Named, once, for 200 coin and the cheapest valuable in the stores: Keen (+10% damage), Heavy (15 more guard broken a blow) or Light (swings 2 stamina cheaper).
- **Crew talk:** after a crew member falls, Brenner falls while they're home, a district is freed or an improvement is built, one of the crew wants a word: comfort them (the people +1) or tell it hard (the people −1, 60 experience).
- **Scars:** whoever falls on a raid keeps a scar they don't have yet (three at most), each a cost and a gift: a torn ear, a bad knee, cracked ribs, a burned hand.
- **Inquirer Morrow,** the Commission's hunter: from Varn notice 6 he joins one fight in about half the raids, and the briefing warns of him. Each raid he lives through makes him tougher (three times at most). Killing him takes 2 off Varn notice for good and leaves his warrant (strikes from behind ×1.75).
- **The Tallow Men:** while their deal stands, no Tallow lads fight you, and the briefing can send a raid **quiet** (one fewer man in every ambush of two or more, strikes from behind ×1.5, no Varn notice, strongboxes a third lighter). Insult Wick or end the deal and it's a **grudge**: two Tallow lads join one fight in every Waterside and Low Town raid.

- **Street gibbet figure:** the existing rig hangs upright with lowered limbs and bowed head, retaining the original neck anchor and sway (see docs/play-art-fixes-review.md).
- **Crew portraits:** Oddo and Ravel use shoulder portraits exported from Player.set_crew, keeping the in-game face, costume, tint and equipment.
- **Quays cell dressing:** timber sheds, stone customs fronts, roof pieces, hoists, net racks, rope coils, trade signs, mooring skiffs and iron bollards follow the authored tile footprints; collision and baked navigation are retained. Camera-side cutaways stay low and repeated parts are batched.
- **Quays finishing art:** wall-mounted doors observe arrivals at reinforcement markers; Strand carries a curved steel sabre in his existing one-handed slot. Enlarged shields, bolt cases, dock caps, paperwork, oilskins and distinct cloth palettes separate the five Quays enemies.
- **Hub tradespeople:** fitted flour/leather aprons, a seller's pouch, Coss's ledger and Wick's portrait head/cap and stocked cart dress the existing stations. Their positions, prompts, facing and collision are retained.
- **Trade item assets:** Strand's tally-stick, field dressings, Commission seals, Sorn's apron and Vane's thimble use standalone scenes with white item tint. Item identity, prices and effects are retained.
- **District finishes:** district-specific night profiles copy the shared environment before changing fog, ambient light and moonlight; all twelve districts have local surface treatments. Upper-city finishes retain rich stone and plaster beneath occupation dirt, soot, damp and military wear. Matched views and checks are listed in `docs/art-continuation-review.md`.
- **Opened Quays and fit:** backdrop blocks have batched pitched roofs; reinforcement doors are sized to the visible characters and to full or cutaway walls. A clear floor tile replaces rubble under the Old Baths forge. Decorative weed slabs, discarded arms and isolated candles are suppressed in selected rooms without altering cover, seeded placement of other decor or navigation; the remaining authored cover placements are listed in `docs/14c-clutter-review.md`.
