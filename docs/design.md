# Corvasse: game design

The story bible is [story.md](story.md). This document covers the systems and their starting numbers. Every number here is meant to be tuned by playing.

## The core loop
**Hub (the Old Baths) → pick a district and a crew member on the city map → raid (a roguelite run) → result → week passes (news, hanging, reprisals) → hub**

One raid takes 15 to 25 minutes. A full campaign is roughly 40 to 60 raids, plus 12 flashbacks.

## The city map
- **12 districts in 4 tiers** (see story.md).
- **Hold:** each district starts at **Hold 3**. A successful raid takes off 1. At **Hold 0** the district **flips**: it becomes free and unlocks its hub service.
- **Tier unlock:** a tier opens once **2 of the 3** districts below it are free.
- **Reprisals** (built next cycle): at the end of each week, every free district has a chance of a reprisal. The chance is **10% + 3% × Varn Notice − 4% × Morale**, minimum 0. A reprisal sets that district to **Hold 1**: contested, with its service suspended until a "defend" raid pushes it back to 0.

## Services unlocked by flipping districts
| District | Service | What it does |
|---|---|---|
| The Quays | **Smith** | Upgrade gear a tier (costs Coin); repair |
| Saltmarket | **Fence** | Sell loot for Coin; buy one random piece of gear per week |
| Tanners' Row | **Apothecary** | Wounded crew recover 1 raid sooner; sells flasks you start a raid with |
| Tier 2+ | Recruiter, Informants, Chapel, Printer, … | More crew slots; see the next raid's objective and officer in advance; Morale; propaganda (less Notice), … |

## A raid
- **Layout:** a generated chain of **6 to 9 sections** (streets, yards, interiors) in the district's style. It branches by one or two side sections, which hold caches or **quiet rooms**.
- **Objective section:** about 60% of the way through. One of: *free prisoners* (break the pens, then protect them for 20 s), *burn the depot* (light 3 points), *seize dispatches* (kill the courier before he escapes), or *silence the bell-ringer* (stop the alarm).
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
- **Loot:** Coin from caches. **Gear drops** come from the officer and from elite fights.
- **Win:** Hold −1, crew experience, and you keep the loot.
- **Lose:** the crew member is **Wounded** for 2 raids (1 with the apothecary), and the run's loot is lost. Nobody dies permanently.

## Crew progression (kept for good)
- **Experience:** win a raid: **100**. Lose: **40**. Each elite killed: **+10**. Each flashback: **+150**.
- **Levels:** from level L to L+1 takes **80 + 40 × L** experience. The cap is **20**.
- **Skill trees** (next cycle): each crew member has **3 branches of 5 nodes**. They get 1 point per level and 1 per flashback. Example for Brenner:
  - **Shieldwall:** block, then shield bash.
  - **Veteran:** stamina, then second wind.
  - **Looter:** Coin, then gear finds. The tree itself admits what he is.

## Gear (kept for good)
- **Slots:** weapon, armour, trinket.
- **Tiers:** Rusted → Issue → Forged → Masterwork → Named. Named pieces are unique, with a story line each.
- **Stats:** damage, max health, poise, stamina, dodge cost. Each tier up adds roughly **+12%** to its main stat. Named pieces trade numbers for one special trait.

## Factions (kept for good)
- **Varn Notice**, 0 to 10:
  - +1 for each raid.
  - +2 if a raid burns a depot or kills a famous officer.
  - −1 from the printer service or quiet weeks.
  - Higher Notice means more and better garrison troops, and more reprisals.
- **Morale**, 0 to 10: goes up when districts flip, prisoners are freed and bread lines are protected. Goes down with hangings you didn't stop and contested districts.
- **Influence** with the Council and the Tallow Men, −3 to +3, set by choices in hub conversations and some objectives. It unlocks their offers (Coin, black-market goods) and decides whom they back at the trial.

## Tier 1 enemies (The Waterside)
| Enemy | Role | Key numbers (start) |
|---|---|---|
| **Varn footman** | Basic melee (sword and shield); telegraphed thrust | Health 70, poise 30, damage 20, wind-up 0.7 s |
| **Crossbowman** | Keeps 7 to 10 m away; a red **aim line** shows where the bolt will go; long reload after each shot | Health 45, poise 15, bolt damage 25, aiming 1.0 s, reload 2.5 s |
| **Shock trooper** | Heavy armour; his charge lane shows on the ground, then he **shoulder-charges**; hitting a wall stuns him for 2 s | Health 140, poise 60, charge damage 30, telegraph 1.0 s |
| **Gang tough** | Fast, weak brawler; below 30% health he runs, sometimes drops Coin | Health 35, poise 10, damage 10 |
| **Garrison officer** | Elite; a sweep (wide, short) and a lunge (narrow, long); calls out each attack | Health 300, poise 80, two telegraphs |

## Art direction
- **Palette:** soot-black, wet stone, bruised blue night, with fire as the only warm colour. Blood is dark, not bright.
- **Lighting:** cold moonlight, hot fires, heavy fog. Interiors are lit only by fires and candles.
- **Models:** low-poly CC0 kits, darkened and desaturated with material overrides. The Varn wear **ochre and grey**, Corvasse wears **faded teal**, and the gangs wear mismatched leather.
- **UI:** muted parchment and iron. A serif display font (OFL).

## This cycle builds (first tier playable)
- Housekeeping and these docs.
- The CC0 asset pipeline and animation.
- Hit feedback.
- Tier 1 enemies: footman, crossbowman, shock trooper, gang tough and officer.
- Procedural raids for the Waterside, with the Quays and Saltmarket styles.
- The hub city map with Hold and flipping, the smith unlocked by the first flip, and wounds, experience, Coin and saving.

**Next cycle:** the prologue, flashbacks, skill trees, Nell, Oddo and Ravel, reprisals and factions, and tier 2.
