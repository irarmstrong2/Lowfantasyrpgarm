# Quays playtest and balance pass — 8 November 2026

The checkout was fetched from GitHub before testing and was current at `2105aca`. The work uses Godot 4.7.2 and the actual campaign's Quays operations. Other work in the shared checkout was preserved.

## What changed

- Strand: 300 → **270 health**. Other officers keep their existing health and attack profiles.
- Strand's sweep: **0.75 s** wind-up and **0.9 s** recovery, from 0.6 / 0.7. His lunge: **0.95 / 1.1 s**, from 0.8 / 0.9. Damage is unchanged.
- Orders: **1.8 s** preparation and **1.6 s** recovery, from 1.6 / 1.2. Recruit still lengthens the preparation. The cooldown remains 8 s.
- Orders have a ring around Strand and a persistent **Shove to break** instruction. His forward attack marker remains reserved for a damaging swing. An order is only called when a guard is ready to take it.
- Breaking an order before the strike makes its waiting guards hesitate for **0.8 s**, then resume. This buys time to finish the shove recovery. Guards already attacking are unaffected.
- Veteran retains its damage multiplier and extra approach soldiers, but Strand has **two bodyguards on every difficulty**. Its previous extra escort created a disproportionate first-boss spike.
- The first two operations' combat numbers and the dispatch job's 15-second hold were retained.

## Method

`tests/quays_playthrough.gd` extends the existing input bot, but enters campaign mode so it receives the real three operations, templates, squads, difficulty options and dispatch counterattack. The older generic bot's depot raid does not exercise this campaign sequence.

The final validation included **72 full raid scenarios**: stages 1–3, seeds 1–8, Recruit / Sergeant / Veteran. Each scenario starts independently with full resources. Stages 1 and 2 use starter level-1 Brenner. Stage 3 uses level 2, an Issue sword and Braced, representing a modest loadout after two victories. Progression, healing and the named rewards are separately covered by the Quays regression suite.

Another **40 isolated yard scenarios** test Strand from full health without approach damage or acquired Advantages: 24 normal arena runs, and 16 runs that try normal shield shoves against his order tell. Arena runs explicitly bypass the approach and are labeled in the results. No full-raid scenario skips combat or grants invulnerability. The pilot attacks, defends, heals and interacts through the normal input actions; it uses direct lock-on selection to aim without a mouse. It does not use fire pots or flasks.

Rendered runs also exercised all three stages with live combat captures. They produced two victories and one death in the counting-house approach; the death was retained rather than replayed invulnerable. A separate rendered regression pass checked all three briefings and Strand's command indicator.

## Final full-raid results

| Difficulty | Supplies | Dispatches | Strand | Blocked / timed out |
|---|---:|---:|---:|---:|
| Recruit | 8 / 8 | 8 / 8 | 8 / 8 | 0 |
| Sergeant | 8 / 8 | 8 / 8 | 7 / 8 | 0 |
| Veteran | 5 / 8 | 3 / 8 | 4 / 8 | 0 |

These are bot victories, not estimated human completion rates. Eight seeds per cell provide an exploratory balance check. Won raids averaged roughly 111–149 simulated seconds depending on stage and difficulty; this excludes dialogue and a human player's exploration or deliberation.

## Strand in isolation

| Difficulty | Before tuning | Final build |
|---|---:|---:|
| Recruit | 8 / 8 | 8 / 8 |
| Sergeant | 7 / 8 | 8 / 8 |
| Veteran | 1 / 8 | 6 / 8 |

The final approach still matters: Veteran's full third-raid result is 4 / 8, while its healthy-start yard result is 6 / 8. The boss is a manageable fight after conserving resources, and the overall third raid remains comparable with the earlier Veteran operations.

The shove-focused arena pilot won 8 / 8 on Sergeant and 5 / 8 on Veteran. Across those 16 runs it attempted 22 shoves and recorded 18 total broken orders, including interruptions from ordinary combat. It took about 47 and 65 raw damage per fight respectively, compared with 48 and 74 in the non-shove final arena runs. The counter creates an opening; choosing when to spend stamina and move toward Strand still matters.

## Pilot issue found during testing

Early batches stalled at checkpoint rails despite a valid navigation route. A timeout snapshot showed a healthy footman 13.4 m away and a complete route around the barricade, while the pilot pushed into its corner. The inherited pilot skipped waypoints within 0.6 m, cutting the turn too early. The Quays pilot now follows those corners to 0.12 m, using the same normal movement inputs. Back-to-back trials also wait for an idle frame during navigation teardown. The final 72 full scenarios and 40 arena scenarios had no blocked or timed-out runs. Production navigation geometry was unchanged.

## Regression checks and reproduction

Passed: `scripts`, `raid`, `roster`, `story`, `campaign`, and `quays`, plus the rendered Quays regression pass. The Quays suite now checks the Veteran squad cap, the distinct order indicator, cancellation and temporary guard hesitation, guard recovery, and avoidance of empty orders, alongside the existing jobs, evidence, loot and liberation checks.

```text
godot --headless --fixed-fps 60 --path . -s res://tests/quays_playthrough.gd -- --stages=1,2,3 --seeds=8 --difficulty=recruit,sergeant,veteran --out=C:/temp/quays-results.json
godot --headless --fixed-fps 60 --path . -s res://tests/quays_playthrough.gd -- --stages=3 --arena=1 --seeds=8 --difficulty=recruit,sergeant,veteran --out=C:/temp/quays-arena.json
godot --headless --fixed-fps 60 --path . -s res://tests/quays_playthrough.gd -- --stages=3 --arena=1 --interrupt=1 --seeds=8 --difficulty=sergeant,veteran --out=C:/temp/quays-counter.json
```

Create the output directory first. JSON results, logs and live captures from this session are in `C:/Users/irarm/Documents/Corvasse-review/playtest/`. The final full-run files are `final-recruit.json`, `final-sergeant.json`, and `final-veteran.json`; the isolated results are `arena-final.json` and `counter-final.json`.
