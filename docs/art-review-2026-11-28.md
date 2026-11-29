# Art review against the theme (Claude, 28 November)

The user asked for the art to be checked for where it could improve and where it doesn't fit the theme, with
suggestions. Source: Codex's raid-camera audit sheets (`Documents/Corvasse-review/audit-sheet-*.jpg`, Tanners' Row,
the Shambles and the Keep), the hub people renders and the Quays completion renders. The theme: First Law-inspired
grimdark, a grim occupied harbour city at night, with people who look worn, hard and real.

Ranked by how much each one fights the theme.

## 1. The figures read as cute toys (the biggest clash)
Every person is a KayKit chibi:
- a head nearly a third of their height;
- stubby limbs and round faces;
- big clean eyes, smooth bright skin, and a strong rim light.

Pell at the hub (`hub-people/pell-after.png`) looks like a children's game character, not a black-market fixer.
The cream/white-skinned soldiers (the Barbarian rig's default skin) glow under the rim light at raid distance. No
amount of grime on the props fixes this while the people look like toys.
- **Proportions (code on the rig, no new models).** Shrink the head bone to about 0.78 and lengthen the spine,
  neck and leg bones so a figure is about 6 heads tall instead of 3. Codex's earlier Brenner proportion pass
  (`brenner-proportion-pass-2026-11-10`) proved this works on these rigs. Apply one shared profile to every
  human: crew, enemies, officers, townsfolk and hub people. Keep collision and attack reach unchanged.
- **Skin and faces.** Darker, varied, desaturated skin tones; no pure cream. Stubble and dirt overlays, sunken eye
  shading, and smaller pupils or heavier brows so the faces read hard, not cute.
- **Rim light.** `character_model.gd` sets `rim = 0.5` on every material, which makes plastic-looking toys.
  Drop it to about 0.15 on skin and cloth, and keep a little on metal only.
- **Alternative, the user's call:** replace the KayKit people with a realistic low-poly set, for example
  Quaternius's CC0 modular men or a paid dark-fantasy pack. That's a far bigger job (rigs, animations, every
  costume script), so try the proportion pass first and judge.

## 2. Rooms are big, empty floors of the same kit
Across districts the rooms are wide squares of the same three floors (hex tile, cobble, planks) with a few props
at the edges:
- the same cone brazier;
- the same plain grey boxes;
- the same scatter of pebble dots everywhere.

The district's trade barely shows:
- **the Shambles:** no hooks, carcasses, blood troughs or offal carts;
- **Tanners' Row:** a couple of barrels, no vats, hide racks or lime pits;
- **the Keep:** a lavender plaza with grey boxes, not a fortress.
- **Dress each district's trade into its rooms** with existing kit pieces and coded props, the way the Quays trade
  pass did: hooks and hanging carcasses, vats and racks, banners, weapon racks and armour stands. The hand-built
  maps (one district at a time) will give the places their shapes; dressing can start on the random rooms now.
- **Vary the light sources.** Wall torches, lanterns on brackets, fire pits and window glow, instead of one cone
  brazier in every room.
- **Thin the floor scatter.** Uniform pebble dots across every floor read as noise. Gather debris where it would
  collect: against walls, in corners, round a ruin.
- **Break up the floors.** Mixed paving, mud, drains, straw, worn paths through the middle of a room.

## 3. A few nights lose the grim
- **The Keep** is lavender and pink, pastel rather than cold stone. Use a colder, darker blue-grey with harder
  contrast, as briefed ("a high cold moon").
- **Tanners' Row's** yellow-green murk is right in spirit but flattens everything. Keep the colour, add contrast
  and darker shadows.
- **The Shambles'** red lamplight works.

## 4. Things that break the setting
- **Real-world symbols.** Boards in the Keep and elsewhere carry what reads as a Christian cross. The setting is
  invented, with fresh names and lore, so replace them with an in-world sigil: the Varn's mark, the Confederacy's,
  the old ducal arms.
- **Barks and name tags** sometimes overlap figures at raid distance. That's a code issue, so note any you see
  for Claude.

## 5. Smaller fit notes
- Codex's door fit and the Quays trade pass are good. The open Quays roofs read well.
- **Enemy silhouettes:** the Quays five are told apart now. Carry that to every district's garrison: the salt
  guards, gangs, duellists and the Citadel's pavisiers and shock troopers.

## Suggested order for Codex
1. Proportions, skin and rim light on all humans. One shared pass with stills before and after, from the raid
   camera and the hub. It touches every scene with people, so it changes the feel most.
2. The Keep's night and the cross symbols. Both are quick.
3. Trade dressing per district: the Shambles, Tanners' Row and the Keep first.
4. Light-source variety and floor scatter.
