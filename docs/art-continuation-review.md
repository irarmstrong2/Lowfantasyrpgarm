# Quays and district art continuation — 28 November 2026

This continues the approved Quays trade pass and the outstanding art in brief 14b and part 15. The user authorised completing the remaining work without another approval pause and suspended the restriction on parallel agents. Nothing has been pushed.

## Completed Quays and hub work

- `41c52c5`: every reinforcement `d` marker finds a neighbouring wall and receives a framed plank door, iron straps and ring handle. The visual leaf opens when enemies approach its existing arrival tile. Reinforcement logic, collision and navigation are retained.
- `5d3c514`: Strand's existing `1H_Sword` mesh becomes a slimmer curved steel blade with a brass knuckle guard. The hand slot, skeleton and attack clips remain in use; `strand-cut.png` records the moving attack pose.
- `e0b2cea`, `a8a5d26`: the footman's enlarged shield, crossbowman's bolt case, tough's flat cap, clerk's ledger/whistle and warden's existing oilskin/boathook distinguish the Quays five. Local cloth colours separate blue soldiers, the ink-dark clerk and civilian dock clothing. Other districts retain their own looks and faces retain their original skin/hair settings.
- `5440ce8`: Pell and the smith have fitted aprons with flour/scorch marks. Pell's man carries a trade pouch, Coss carries his ledger bareheaded, and Wick uses his portrait's runner head and cap beside a fitted, stocked town cart. Station transforms, prompts, collisions and envoy visibility remain owned by the hub.

## Trade item completion

`aa4f98e` supplies embedded standalone scenes for Strand's tally, dressings, seals, Sorn's apron and Vane's thimble. Their store orientation and framing were checked through the real widgets, including front/reverse inspection and 64/128-pixel icon captures. Their original identity, prices, effects and other gameplay metadata are retained; the dedicated test sets an isolated save before the existing items suite runs.

## District skies and surfaces

`3cedcda`, `340f63e`, `45715e8` and `5deeafa` supply twelve night profiles: sea and salt haze, yellow tannery murk, slaughter-yard reds, blue dye steam, tallow warmth, gold lamplight, clear blue air, garden greens, smoky battlements, slate vaults and the Keep's high cold moon. The review caught an older deferred lighting pass resetting ambient and moon values; that pass now respects fields owned by the district profile while retaining its exposure and character fills. Rain still thickens fog and dims the district's moon through the existing weather logic.

`3b401de` finishes the six upper-city districts. Dressed stone and surviving plaster retain their underlying source colours, with local shop dust, soot beside braziers, garden damp and military mud/straw/iron wear. No new prop or collision geometry is added. The original six district finishes remain in use. The all-twelve surface suite and six-district graphics capture passed, including unchanged layout, collision, navigation, props, vertex data and kit-instance transforms.

`f75f989` preserves the new profiles through deferred lighting. All twelve real raid-start profiles were checked again after deferred art had finished, then compared with the shared night and exercised with rain. `614cc0f` updates the three earlier surface regression suites to recognise Goldsmiths' own finish and the authored Quays layouts; all three pass with material/actor isolation checks retained.

## Matched game captures

The local review is under `C:/Users/irarm/Documents/Corvasse-review/`:

- `quays-cells/index.html`: the earlier 16-template building/waterfront pass.
- `quays-completion/`: doors, Strand before/after and cutting, five-enemy lineup and individual detail views.
- `hub-people/`: all five hub people and Wick's cart before/after.
- `district-skies/`: district nights before/after.
- `trade-items/`: the former drawn shapes before/after through the normal item model builder.
- `upper-surfaces/`: the remaining upper-city surface treatments before/after.

`tools/build_art_review.ps1` checks that every expected comparison exists and builds `index.html` at the review root, with category filters and before/after controls. Images remain local review evidence rather than inflating the game assets.

## Verification

- `tools/render_quays_completion.gd`: passed with the graphics renderer. Doors add no collision, navigation retains its original resource, Strand uses the visible one-handed slot with the two-handed sword hidden, and all five enemies receive their own dressing.
- `tests/quays_cells_art_test.gd`: passed across all three authored routes, retaining collider resources/transforms, navigation sources and polygons, gates, depot identity, repeat attachment and cleanup.
- `tools/render_hub_people.gd`: passed. Original station transforms and collision shapes/transforms remain unchanged; aprons and fitted cart exist in the real hub scene.
- `tests/smoke_test.gd`: passed with moving animation bones, combat, movement and navigation. Its headless dummy-renderer material warnings and shutdown resource warnings remain in the log.
- `tests/trade_items_art_test.gd`: passed standalone scene, material, unit-fit and unchanged-metadata checks followed by the complete items suite. The diagnostic's literal percent sign was escaped so its old formatting error no longer appears; existing headless material and shutdown warnings remain. Actual stores/inspect/icon rendering also passed.
- `tests/district_surfaces_test.gd`: passed all twelve districts, authored work markers, private source materials and dry/wet/dry transitions. `tools/render_upper_surfaces.gd` passed all six upper-city views with preserved layout, props, geometry, collision and navigation.
- `tools/render_district_skies.gd`: passed all four tiers, including persistent startup values after deferred lighting, copied shared resources, repeated application, unprofiled fallback and rain. Twelve matched raid-camera pairs were captured.
- Earlier Quays, Candle and Weavers surface regression suites: all three passed after removing their obsolete expectation that Goldsmiths was untreated.
- `tests/scripts_test.gd`: passed, loading 238 scripts/scenes after the new art and lighting integration. Asset import completed without parse or dependency errors.

The earlier hanging-figure, rubble diagnosis and crew-portrait evidence remains in `docs/play-art-fixes-review.md`. The six portraits in 15.1 were already supplied; Jessen's reputation-only journal entry still follows the existing concealed-identity rule. Separate Old Baths rooms, wider Quays streets and the future exterior rooftop ring are layout follow-ups rather than assets in this pass.
