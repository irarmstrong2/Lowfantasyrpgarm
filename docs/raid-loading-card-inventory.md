# Raid loading card inventory

Inventory for the raid loading art handoff. **51 unique cards:** 36 operation stages, 12 held-district raids and 3 quest jobs. Six illustrations exist and 45 are pending. Filenames are relative to `res://assets/ui/districts/`; pending names are proposals, not existing files. “Existing” means the image file exists and is identified in the [six-image handoff](raid-loading-art-handoff.md), not that its selection has been wired or tested in production. At this snapshot the stage, held and quest job entries have no individual `card` overrides; district fallback art remains in use.

The title and objective order are copied from the current data. The artwork subject combines its place and target/thing where authored; Quays subjects and quest subjects are taken from their briefs. It is an art-direction description, not an extra runtime data field. All art should follow the [approved direction and loading-screen constraints](raid-loading-art-handoff.md): backgrounds only, with no baked-in interface text.

## Integration for Claude

- For an operation row, place its `card` path on the exact zero-based `DistrictData.DISTRICTS[district].operation[index]` entry in [district_data.gd](../scripts/raid/district_data.gd). Stage 1/2/3 corresponds to index 0/1/2.
- For a quest row, place `card` in the specified `StoryData.QUESTS[quest].steps[index].job` dictionary in [story_data.gd](../scripts/story/story_data.gd). The quest key and job `objective` are distinct; `lad_on_stair` uses `cold_cellar`, and `conscripts` is both the quest and objective key. Quest titles here are the exact quest titles; orders are from [pens_job.gd](../scripts/raid/pens_job.gd), not additional job-dictionary fields. `Story.job_in()` passes a job card through and `Campaign.raid_data()` selects it; see [story.gd](../scripts/autoload/story.gd) and [campaign.gd](../scripts/autoload/campaign.gd).
- The Quays has an authored `held` entry. The other 11 districts have **no authored `held` entry**: [district_operation.gd](../scripts/raid/district_operation.gd) generates their fallback. To attach a unique card to one of those, first add an appropriate per-district `held` entry preserving its generated gameplay and presentation values, or extend the fallback selection so it can supply the card. Do not put the held card on an operation stage or silently change the objective. The fallback titles, order and place in this inventory reflect the current code, including its capitalisation.
- The existing [handoff](raid-loading-art-handoff.md) records that quest title/objective presentation and the Saltmarket quest officer line still need separate source-side attention. Preserve the loading card's pause, minimum time, nav-ready wait and fade.

## Operation stages

| District (`id`) | Key / destination | Exact title | Objective key — exact order | Artwork subject / setting | Filename | Status |
|---|---|---|---|---|---|---|
| The Quays (`quays`) | `operation[0]` | 1 / 3 · Empty the larders | `depot` — Fire the warehouse and get out before it goes up | the warehouse; flour warehouse stores | `quays_01_warehouse.png` | Existing |
| The Quays (`quays`) | `operation[1]` | 2 / 3 · Take his measure | `dispatches` — Seize the dispatch chest and defeat the counterattack | the counting house; dispatch chest | `quays_02_dispatch.png` | Existing |
| The Quays (`quays`) | `operation[2]` | 3 / 3 · Break the count | `checkpoint` — Break the checkpoint, then defeat Captain Strand | the customs checkpoint; Strand’s customs checkpoint and yard | `quays_03_checkpoint.png` | Existing |
| Saltmarket (`saltmarket`) | `operation[0]` | 1 / 3 · Spoil the salt | `depot` — Fire the salt sacks and get out before the weighing house goes up | the weighing house; the salt sacks | `saltmarket_01_weighing_house.png` | Existing |
| Saltmarket (`saltmarket`) | `operation[1]` | 2 / 3 · The salt debt | `gallows` — Cut the debtors down before they drop | the salt gallows; the debtors | `saltmarket_02_salt_debt.png` | Pending |
| Saltmarket (`saltmarket`) | `operation[2]` | 3 / 3 · Ferren's yard | `checkpoint` — Break the salt gate, then defeat Ferren | the salt gate; the checkpoint | `saltmarket_03_salt_gate.png` | Pending |
| Tanners' Row (`tanners_row`) | `operation[0]` | 1 / 3 · The levy rolls | `dispatches` — Seize the levy rolls and hold them | the clerks' room; the levy rolls | `tanners_row_01_levy_rolls.png` | Pending |
| Tanners' Row (`tanners_row`) | `operation[1]` | 2 / 3 · The levy's pikes | `armoury` — Break open the pike racks | the levy store; the pike racks | `tanners_row_02_pike_racks.png` | Pending |
| Tanners' Row (`tanners_row`) | `operation[2]` | 3 / 3 · Varga's sergeant | `target` — Kill Sergeant Mauer, then defeat Varga | the tannery yard; Sergeant Mauer | `tanners_row_03_mauer.png` | Pending |
| The Shambles (`shambles`) | `operation[0]` | 1 / 3 · The meat ration | `bread` — Break open the ration stores | the salting house; the ration stores | `shambles_01_meat_ration.png` | Pending |
| The Shambles (`shambles`) | `operation[1]` | 2 / 3 · The slaughter gate | `checkpoint` — Break the slaughter gate | the slaughter gate; the checkpoint | `shambles_02_slaughter_gate.png` | Pending |
| The Shambles (`shambles`) | `operation[2]` | 3 / 3 · The knacker | `target` — Kill Foreman Grell, then defeat Sorn | the knacker's yard; Foreman Grell | `shambles_03_knacker.png` | Pending |
| Weavers' Steps (`weavers_steps`) | `operation[0]` | 1 / 3 · Short by one loom | `gallows` — Cut the weavers down before they drop | the dye-works gallows; the weavers | `weavers_steps_01_gallows.png` | Pending |
| Weavers' Steps (`weavers_steps`) | `operation[1]` | 2 / 3 · Vane's tallies | `dispatches` — Seize Vane's thread tallies and hold them | the counting loft; the thread tallies | `weavers_steps_02_tallies.png` | Pending |
| Weavers' Steps (`weavers_steps`) | `operation[2]` | 3 / 3 · The landing | `checkpoint` — Break the landing, then defeat Vane | the landing barricade; the checkpoint | `weavers_steps_03_landing.png` | Pending |
| Candle Lane (`candle_lane`) | `operation[0]` | 1 / 3 · Dask's corporal | `target` — Kill Corporal Bollen | the chandlery; Corporal Bollen | `candle_lane_01_bollen.png` | Pending |
| Candle Lane (`candle_lane`) | `operation[1]` | 2 / 3 · The chandler's tongue | `collaborator` — Find Hobb Tarrant, the informer | the chandler's shop; the informer | `candle_lane_02_tarrant.png` | Pending |
| Candle Lane (`candle_lane`) | `operation[2]` | 3 / 3 · The chapel barricade | `checkpoint` — Break the barricade, then defeat Dask | the chapel barricade; the checkpoint | `candle_lane_03_chapel_barricade.png` | Pending |
| Goldsmiths' Walk (`goldsmiths_walk`) | `operation[0]` | 1 / 3 · The goldsmith's tongue | `collaborator` — Find Aldous Fitch, the informer | the goldsmith's shop; the informer | `goldsmiths_walk_01_fitch.png` | Pending |
| Goldsmiths' Walk (`goldsmiths_walk`) | `operation[1]` | 2 / 3 · Halm's ledger | `dispatches` — Seize the assay ledger and hold it | the assay office; the assay ledger | `goldsmiths_walk_02_ledger.png` | Pending |
| Goldsmiths' Walk (`goldsmiths_walk`) | `operation[2]` | 3 / 3 · The melting house | `depot` — Fire the charcoal stores, get clear, then defeat Halm | the melting house; the charcoal stores | `goldsmiths_walk_03_melting_house.png` | Pending |
| The Bourse (`bourse`) | `operation[0]` | 1 / 3 · Paper money | `depot` — Fire the scrip stacks and get out before it goes up | the trading floor; the scrip stacks | `bourse_01_scrip.png` | Pending |
| The Bourse (`bourse`) | `operation[1]` | 2 / 3 · The Council's grain | `bread` — Break open the grain stores | the grain exchange; the grain stores | `bourse_02_grain.png` | Pending |
| The Bourse (`bourse`) | `operation[2]` | 3 / 3 · Corbel's paybooks | `dispatches` — Seize the paybooks, then defeat Corbel | the strongroom; the paybooks | `bourse_03_paybooks.png` | Pending |
| Lindenhall Gardens (`lindenhall`) | `operation[0]` | 1 / 3 · The adjutant | `target` — Kill Captain Dallow | the gardens; Captain Dallow | `lindenhall_01_dallow.png` | Pending |
| Lindenhall Gardens (`lindenhall`) | `operation[1]` | 2 / 3 · The officers' larder | `bread` — Break open the officers' larder | the summer kitchens; the officers' larder | `lindenhall_02_larder.png` | Pending |
| Lindenhall Gardens (`lindenhall`) | `operation[2]` | 3 / 3 · The garden gate | `checkpoint` — Break the garden gate, then defeat Aster | the garden gate; the checkpoint | `lindenhall_03_garden_gate.png` | Pending |
| The Outer Ward (`outer_ward`) | `operation[0]` | 1 / 3 · The wall-stair | `checkpoint` — Break the wall-stair | the wall-stair; the checkpoint | `outer_ward_01_wall_stair.png` | Pending |
| The Outer Ward (`outer_ward`) | `operation[1]` | 2 / 3 · Arm the Ward | `armoury` — Break open the weapon racks | the Ward armoury; the weapon racks | `outer_ward_02_armoury.png` | Pending |
| The Outer Ward (`outer_ward`) | `operation[2]` | 3 / 3 · The wall-sergeant | `target` — Kill Wall-Sergeant Wendel, then defeat Kask | the gatehouse; Wall-Sergeant Wendel | `outer_ward_03_wendel.png` | Pending |
| The Treasury (`treasury`) | `operation[0]` | 1 / 3 · The key register | `dispatches` — Seize the key register and hold it | the warden's office; the key register | `treasury_01_key_register.png` | Pending |
| The Treasury (`treasury`) | `operation[1]` | 2 / 3 · The turnkey | `collaborator` — Find Abner Slade, the turnkey | the turnkey's lodge; the turnkey | `treasury_02_turnkey.png` | Pending |
| The Treasury (`treasury`) | `operation[2]` | 3 / 3 · The counting room | `depot` — Fire the ledgers, get clear, then defeat Vant | the counting room; the counting-room ledgers | `treasury_03_counting_room.png` | Pending |
| The Keep (`keep`) | `operation[0]` | 1 / 3 · The duke's household | `gallows` — Cut the duke's servants down before they drop | the keep gallows; the duke's servants | `keep_01_household.png` | Pending |
| The Keep (`keep`) | `operation[1]` | 2 / 3 · The knight-captain | `target` — Kill Knight-Captain Oake | the guard hall; Knight-Captain Oake | `keep_02_oake.png` | Pending |
| The Keep (`keep`) | `operation[2]` | 3 / 3 · The keep gate | `checkpoint` — Break the keep gate, then defeat Haldt and his guard | the keep gate; the checkpoint | `keep_03_gate.png` | Pending |

## Held-district raids

“Generated fallback” identifies a runtime fallback, not an existing dictionary ready to edit. Its target is the new garrison's checkpoint and rearguard; it is distinct from the original officer stage.

| District (`id`) | Key / destination | Exact title | Objective key — exact order | Artwork subject / setting | Filename | Status |
|---|---|---|---|---|---|---|
| The Quays (`quays`) | `held` (authored `held`) | Hold the harbour | `checkpoint` — Clear the checkpoint and the occupation rearguard | the customs checkpoint; the occupation rearguard | `quays_held_checkpoint.png` | Pending |
| Saltmarket (`saltmarket`) | `held` (generated fallback) | Hold Saltmarket | `checkpoint` — Clear the new checkpoint and the rearguard | the new garrison's checkpoint; the occupation rearguard | `saltmarket_held_checkpoint.png` | Pending |
| Tanners' Row (`tanners_row`) | `held` (generated fallback) | Hold Tanners' Row | `checkpoint` — Clear the new checkpoint and the rearguard | the new garrison's checkpoint; the occupation rearguard | `tanners_row_held_checkpoint.png` | Pending |
| The Shambles (`shambles`) | `held` (generated fallback) | Hold The Shambles | `checkpoint` — Clear the new checkpoint and the rearguard | the new garrison's checkpoint; the occupation rearguard | `shambles_held_checkpoint.png` | Pending |
| Weavers' Steps (`weavers_steps`) | `held` (generated fallback) | Hold Weavers' Steps | `checkpoint` — Clear the new checkpoint and the rearguard | the new garrison's checkpoint; the occupation rearguard | `weavers_steps_held_checkpoint.png` | Pending |
| Candle Lane (`candle_lane`) | `held` (generated fallback) | Hold Candle Lane | `checkpoint` — Clear the new checkpoint and the rearguard | the new garrison's checkpoint; the occupation rearguard | `candle_lane_held_checkpoint.png` | Pending |
| Goldsmiths' Walk (`goldsmiths_walk`) | `held` (generated fallback) | Hold Goldsmiths' Walk | `checkpoint` — Clear the new checkpoint and the rearguard | the new garrison's checkpoint; the occupation rearguard | `goldsmiths_walk_held_checkpoint.png` | Pending |
| The Bourse (`bourse`) | `held` (generated fallback) | Hold The Bourse | `checkpoint` — Clear the new checkpoint and the rearguard | the new garrison's checkpoint; the occupation rearguard | `bourse_held_checkpoint.png` | Pending |
| Lindenhall Gardens (`lindenhall`) | `held` (generated fallback) | Hold Lindenhall Gardens | `checkpoint` — Clear the new checkpoint and the rearguard | the new garrison's checkpoint; the occupation rearguard | `lindenhall_held_checkpoint.png` | Pending |
| The Outer Ward (`outer_ward`) | `held` (generated fallback) | Hold The Outer Ward | `checkpoint` — Clear the new checkpoint and the rearguard | the new garrison's checkpoint; the occupation rearguard | `outer_ward_held_checkpoint.png` | Pending |
| The Treasury (`treasury`) | `held` (generated fallback) | Hold The Treasury | `checkpoint` — Clear the new checkpoint and the rearguard | the new garrison's checkpoint; the occupation rearguard | `treasury_held_checkpoint.png` | Pending |
| The Keep (`keep`) | `held` (generated fallback) | Hold The Keep | `checkpoint` — Clear the new checkpoint and the rearguard | the new garrison's checkpoint; the occupation rearguard | `keep_held_checkpoint.png` | Pending |

## Story quest jobs

The key identifies both the quest and the exact zero-based job step. The six pre-existing images include `pens` and `lad_on_stair`; only the `conscripts` quest image remains pending.

| District (`id`) | Key / destination | Exact title | Objective key — exact order | Artwork subject / setting | Filename | Status |
|---|---|---|---|---|---|---|
| Saltmarket (`saltmarket`) | `pens` / `steps[0].job` | A Name in the Pens | `pens` — Free the prisoners in the salt sheds | Saltmarket's salt sheds; prisoners including Nell Quarry | `saltmarket_quest_pens.png` | Existing |
| The Shambles (`shambles`) | `lad_on_stair` / `steps[1].job` | The Lad on the Stair | `cold_cellar` — Free the guardsman in the cold cellars | Shambles cold cellars; palace guardsman Pim Arlan | `shambles_quest_cold_cellar.png` | Existing |
| Tanners' Row (`tanners_row`) | `conscripts` / `steps[0].job` | The Conscripts | `conscripts` — Free the conscripts in Tanners' Row | tannery drying racks; conscripts including Oddo Lenk | `tanners_row_quest_conscripts.png` | Pending |
