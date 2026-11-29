# Cinematics handover: from Claude to Codex (28 November)

The user's verdict on the cinematics: they look "cheap, half finished, and underdone". Their direction is to keep the
stylised KayKit look but make it "serious and professional": finished craft, not new proportions. They've given the
look to you. This document is everything you need to produce the cinematics without waiting on Claude.

**Who owns what**
- **You (the look):**
  - every frame's composition: camera placement, lens, depth of field, movement inside a shot's time;
  - lighting, the grade, fog, post-processing;
  - the sets, stand-ins and props;
  - the people's dressing in scenes;
  - the subtitle and title-card styling.
- **Claude (the machinery):**
  - the scene player's logic;
  - which scenes exist and when they trigger;
  - each shot's length and its words (both approved by the user);
  - the sound cues.

  If you need something the hooks below don't give you, write it under "Requests for Claude" at the end of this
  file. Claude will add it.

---

## 1. The files

| File | What it is | Yours to edit? |
|---|---|---|
| `scripts/cutscene/scene_player.gd` (`ScenePlayer`) | Plays a scene: shots in order, the camera, words, fades, actors, letterbox, hold-to-skip | **The "The screen" section only** (`_build_ui`: letterbox bars, words, speaker, name card, skip hint, all styling). Leave the logic above it. |
| `scripts/cutscene/scene_data.gd` (`SceneData`) | The opening's 12 shots (`OPENING`) and the scene registry | **Add look keys to shots** (`look`, `dof`, extra `actors`, `cues`). Don't change `t` or `words`. |
| `scripts/cutscene/opening_stage.gd` (`OpeningStage`) | Builds the opening's world: the Quays at night, the keep stair, the cell, the square; `MARKS` (camera and actor positions); `light()` presets; `spawn()` stand-ins | **Yes:** `MARKS` (move any camera or mark freely), `light()`, the set building, the stand-ins. |
| `scripts/cutscene/opening.gd`, `scenes/opening.tscn` | Runs the opening from the title, then hands over to the prologue | No need |
| `scripts/cutscene/officer_scenes.gd` (`OfficerScenes`) | The 12 officers' and Morrow's shot plans (compact data) | **Yes:** add a fourth element to any shot (below). Don't change the seconds or words. |
| `scripts/cutscene/raid_scenes.gd` (`RaidScenes`, inner `Stage`) | Plays officer scenes in the live raid; `Stage.setup()` computes the camera marks round the officer | **Yes:** the camera-mark formulas in `Stage.setup()` (lines ~200–227). Leave the pause and trigger logic. |
| `scripts/fx/scene_looks.gd` | **New, yours:** named looks a shot calls with `"look": "<name>"` | Entirely yours |
| `scripts/fx/scene_props.gd` | **New, yours:** finished props by kind; overrides the stand-ins | Entirely yours |
| `tests/opening_test.gd`, `tests/officer_scenes_test.gd` | Their checks: shot count, timings, words, skip, triggers | Run them; don't loosen them |
| Your tools: `tools/render_opening_film_polish.gd`, `render_opening_art_standalone.gd`, `survey_opening_postern_film.gd` | Your renders | Yours |

---

## 2. How a scene plays

`ScenePlayer.play(scene, stage)` builds a `CanvasLayer` (layer 90) with:
- letterbox bars, 84 px top and bottom;
- a black fade rect;
- the words box: the speaker in ochre small caps at 22 px over the words in italic parchment at 31 px;
- a big centred word (96 px, for "Thursday");
- a middle line (40 px small caps, for black cards);
- a name card: name at 44 px, a 90 px ochre rule, a line at 24 px italic;
- the "Hold to skip" hint, bottom right.

It hides every other `CanvasLayer` of the current scene (or `hud_root`), makes its own `Camera3D` (fov 50, far
900), and then runs the shots one after another. A shot's camera moves from its first mark to its last over the
shot's `t` with the chosen ease. Words fade in and out over 0.5 s at the shot's ends. When the scene finishes it
restores the old camera and the HUD, emits `finished(skipped)`, and records the scene id in
`Campaign.flags["scenes_seen"]`.

### Every shot key

| Key | Meaning | Example |
|---|---|---|
| `t` | **Seconds (approved; don't change)** | `8.0` |
| `words` | **The line (approved; don't change)** | `"On a warehouse roof, a fire."` |
| `speaker` | Name over the words | `"Jessen"` |
| `card` | Name card: `{"name", "desc"}` | officers' entrances |
| `black` / `big` | Black card / one big word | shots 1, 8, 12 |
| `camera` | `{"from": mark, "to": mark}` or `{"path": [marks]}`, `"ease"`: `linear` \| `in` \| `out` \| `in_out`, `"shake"`: sway in metres. A camera mark is `[eye, look]` or `[eye, look, fov]`; a shot without `camera` holds the last one; a shot with one cuts. | `{"from": "cam_gate_a", "to": "cam_gate_b", "ease": "in_out"}` |
| `fade_in` / `fade_out` | Seconds from or to black | `0.6` |
| `light` | `stage.light(name)`: the opening has `"night"` and `"day"` | `"day"` |
| **`look`** | **New:** `scene_looks.gd`'s `apply(name, camera, stage)`: your grade, fog, light and post presets | `"harbour_night"` |
| **`dof`** | **New:** the scene camera's depth of field and exposure: `{"far", "far_transition", "near", "near_transition", "amount", "exposure"}` or `{"off": true}`. It lasts until a shot changes it. | `{"far": 18.0, "far_transition": 10.0, "amount": 0.12}` |
| `music` / `ambience` / `sound` / `cues` | Claude's (sound); tell Claude if a shot needs a cue | — |
| `actors` | People and props; see below | — |

**Actors:** `{"id", "kind", "at", "face" (a mark) or "yaw", "idle", "anim", "anim_seconds", "walk_to",
"seconds"/"speed", "time" (seconds into the shot), "swing" (radians, for doors), "torch", "shade", "hide"}`.
- **People:** the kinds in `ScenePlayer.ACTORS` (`guard`, `varn`, `brenner`, `hooded`, `jessen`, `clerk`,
  `docker`, `townsman`, `townswoman`) are built from the game's KayKit models with gear, hidden parts and a tint.
  `shade` darkens the tint; `torch` holds a light behind them.
- **Anything else** is a prop: the stage's `spawn(kind)` asks **your `scene_props.gd` `make(kind)` first**, and
  uses the stand-in only if you return null.
- **Reuse:** an id that already exists is the same actor again, so you can move it, animate it or hide it in a
  later shot.

**Known gap:** `shade` doesn't hide faces. The Varn under torches and the stair guard still show theirs. Faces must
stay hidden on the night, so the mystery holds. Solve it with dressing (hoods, helmets, backlight, a silhouette
look), which is yours. `ACTORS` is in `scene_player.gd`'s data block, which you may extend with dressed kinds.

---

## 3. The opening, shot by shot

The intent is from the approved storyboard (`docs/mockups/cycle14.html`). The marks are in
`opening_stage.gd` `MARKS`. For each shot below: what it must say, what's there now, and what to make.

| # | t | Words | Intent | Now | Make |
|---|---|---|---|---|---|
| 1 | 4 | "Corvasse. One year ago." | Black; one far bell | Black card | The middle-line style (yours), perhaps a slow fade-up of the type |
| 2 | 8 | "A city that sold everything, and trusted no one." | Wide, slow push: the headland from the water at night, the Waterside's roofs, Low Town's stairs, the Terraces, the keep on top, lamps in windows | `cam_harbour_a → b` over the open Quays and its backdrop; reads as grey boxes | The **establishing shot of the game**. The headland must climb: tiers rising to the keep against the sky; lit windows; moonlit water in the foreground; fog in the streets. Long lens (fov 35–40), slow push, distance blur. Use the backdrop ring and extend it into tiers. |
| 3 | 6 | "The Varn didn't come to the walls. They came to the water." | Low over black water: Varn ships, no lights, oars muffled | `cam_water_a → b`; three box "ships" | Real hulls (masts, furled sails, oars), dark against faint moonlit water; camera just above the water; ships as silhouettes |
| 4 | 6 | "At midnight, a small door in the sea wall stood open." | Close, from inside the wall: a postern swings out; a figure slips away, face never seen | A plank door (`postern`) swings; `hooded` walks off | A real postern in a real sea wall (stone, iron straps); the figure a backlit silhouette; moonlight through the door |
| 5 | 5 | "On a warehouse roof, a fire." | A brazier flares on a roof: a signal | `brazier` at `roof_fire` | A signal fire that reads at distance: flare, smoke, embers, warm light on the roof against the cold night |
| 6 | 8 | "Before dawn, the Harbour Gate opened. Hours early." | Wide, ground level: the great gate grinds open; Varn soldiers flood the quays | Two slab leaves swing; six chibi Varn walk in, faces lit | The **Harbour Gate** as a set piece: tall, iron-banded, a gatehouse. Its opening is the beat (Claude can add a groan cue). The Varn come as a dark mass with torches behind them, faces hidden. A low camera and a long lens. |
| 7 | 8 | "On the keep stair, the duke ran. Someone was meant to hold it." | Up the stair, handheld: one young guard alone at the top, shield up; ends before we see who else | The keep-stair memory room; a `guard` at `stair_top` | Firelit stone, banners, the guard **small and alone** at the top in silhouette; slight handheld (`shake` 0.05) |
| 8 | 3 | "One year later." | Black; the bell; a crowd murmur | Black card | — |
| 9 | 12 | Jessen: "Hask Brenner… will hang on Thursday." | The square by day, grey: Jessen on the customs house steps reads; the crowd is silent; a notice goes up on the gibbet behind her | Flat white walls; chibi crowd; Jessen in a clerk's robe; three gibbets with hanged figures | A grey overcast morning with real atmosphere: wet stone, a raised step, Jessen's own look (precise, a handkerchief, never raising her voice), a crowd of backs and bowed heads in the foreground (no comic faces). Frame her over the crowd. The notice goes up at 8 s. |
| 10 | 5 | "Nobody has admitted it since. The Commission hangs someone every Thursday…" | Slow pan along the gibbet line: ropes, a board of names, a clerk with a ledger | `cam_gibbets_a → b` along three gibbets | The ropes and the board of names as the subject; hanged figures out of focus or framed by their feet and shadows, not comic bodies; the clerk's ledger |
| 11 | 10 | "Thursday, then." | The cell, close: Brenner, back to the wall; the riot rises outside; the door shudders, then gives | The prologue's cell; Brenner sitting | A low, close, dark cell lit by one slit of light; Brenner tired and older than his years; dust; the door's shake (Claude has cues) |
| 12 | 3 | "Thursday" | The word fills the screen | Big word | The big-word style (yours) |

**Lights:** `light("night")` restores what was built (the Quays raid's night). `light("day")` is a flat
placeholder grey. Replace both with your looks, or call your `look` from the shots and leave `light` alone.

---

## 4. The named-enemy scenes (cycle 15)

**When they play:**
- **His entrance:** the first time his yard springs in his district's third raid (about 13 s, before the fight;
  the fight is frozen).
- **His fall:** when he dies.
- **The street:** as you escape, ending on "<District> · free".
- **Morrow:** a warning the first time he joins a fight, and a fall.

They play **in the live raid world**. There's no stage of their own: `RaidScenes.Stage.setup(focus, section,
player)` computes camera marks round the officer.

**The cameras** (`raid_scenes.gd` `Stage.setup`; each has `_a` and `_b` and moves between them):

| Camera | Where | Use |
|---|---|---|
| `over` | high, in front, dropping toward him | the first look at him in his yard |
| `close` | 2 m in front at face height | his face for a line |
| `hands` | 1.5 m, low and to the side, on his hands | his trade (Strand's tally, Ferren's string, Sorn's hooks) |
| `card` | 3 m in front, eye level | under his name card |
| `wide` | behind you, on him | his line to you, the fight about to start |
| `low` | at ground level beside him | his death |
| `insert` | above his feet, looking down | what he leaves behind (letter, penny, tally) |
| `stair` | low, handheld, moving in | Haldt's hall |
| `street` | wide, over the way you came in | the street coming back out |

The formulas use `at` (him), `front` and `side` (unit vectors toward you), `up`, and `you`. Change the
distances, heights and fovs freely; that's composition.

**The data** (`officer_scenes.gd` `OFFICERS`): each officer has `"desc"` (the card line), `"entrance"`, `"fall"`
and `"street"`, each a list of shots `[seconds, camera, words]`.
- **The fourth element:** a shot can take **an optional fourth element, a Dictionary of extra shot keys**.
  Example:
  `[3, "hands", "\"...forty-one. Forty-two.\"", {"look": "quays_yard", "dof": {"far": 2.5, "amount": 0.2}, "actors": [{"id": "tally", "kind": "tally_board", "at": Vector3(...)}]}]`.
- **Props:** for props, add the kind to your `scene_props.gd`. `Stage.spawn` calls it.

**Each officer's entrance needs, per the storyboard:**

| Officer | Entrance | His leaving |
|---|---|---|
| Strand (the Quays) | counting on his tally board | the tally board |
| Ferren (Saltmarket) | checking her crossbow string | a letter home |
| Varga (Tanners' Row) | nineteen, terrified, shaking | his lucky penny |
| Sorn (the Shambles) | at his hooks, cleaver | an unsent letter |
| Vane (Weavers' Steps) | tape and thread | — |
| Dask (Candle Lane) | among tallow pots | — |
| Halm (Goldsmiths' Walk) | ledger and rings | — |
| Corbel (the Bourse) | coin pouches | — |
| Aster (Lindenhall) | in the garden | — |
| Kask (the Outer Ward) | behind a wall shield | — |
| Vant (the Treasury) | keys and lantern | — |
| Haldt (the Keep) | in his hall | an unopened dispatch |

Make each officer's yard read well for these scenes: light on him, his trade's props in reach of the `hands`
camera.

---

## 5. Looks, grade and post

- **`scene_looks.gd` `apply(look, camera, stage)`:** the whole look per shot.
  - Find the `WorldEnvironment` (the opening's is under the stage's `NightEnvironment`; a raid's is under the
    raid's `NightEnvironment`). Duplicate its Environment before changing it, and restore it on `"default"`.
  - Things to set: tonemap and exposure, adjustments (brightness, contrast, saturation), fog colour and density,
    volumetric fog, glow on fire, the moon's colour and angle.
- **Vignette and grain:** add your own post layer, for example a full-screen `ColorRect` with a shader. Either
  put it in `scene_looks.gd` on a `CanvasLayer` under the stage (below layer 90 so the words sit on top), or ask
  Claude for a slot in the scene player.
- **`dof`:** on each shot, as above. Distance blur hides the kit's blockiness behind the subject.
- **FOV:** the third value of a camera mark. A long lens (30–40) flattens and dignifies; a wide lens (55+)
  exaggerates the chibi heads.
- **Text styling:** `scene_player.gd` `_build_ui()`: fonts, sizes, colours, shadows, the letterbox height
  (`BAR_HEIGHT`), the card's rule, and the skip hint. You may also restyle how the words fade (`WORDS_FADE`).

---

## 6. Previewing and rendering

- **Play it:** the opening runs when you start a New campaign from the title (or `scenes/opening.tscn` on its
  own). Officer scenes play in a campaign's third raid in a district.
- **Render stills (windowed, not headless):** build the stage, make a `ScenePlayer`, set
  `ScenePlayer.manual_time = true`, `play()`, then call `player.advance(seconds)` to land on any moment and save
  the viewport. Your `tools/render_opening_film_polish.gd` already does this kind of thing.
- **Officer scenes:** `tests/officer_scenes_test.gd` shows how to build a raid with `story_scenes = true`, put the
  officer in his yard and trigger `RaidScenes.on_sprung`. Copy that into a render tool with a window.
- **Tests to run after your changes:** `opening`, `officer_scenes`, `raid`, `scripts`
  (`"$GODOT" --headless --path . -s res://tests/<name>_test.gd > log 2>&1`, and `--import` first if you add a
  class_name).
  - The opening test checks 12 shots, 78 s in total, the words, letterbox, skip and the hand-over.
  - The officer test checks once-only, the frozen fight, death, street and skip.

## 7. Rules that stay
- Shot lengths and words are approved.
- Faces stay hidden on the night.
- No real-world symbols.
- No collision or navigation changes in raids.
- Scenes must not stall the bot (it skips them).
- Show the user stills first (before and after per shot), one commit per scene or per batch.

## Requests for Claude
(Write here: hooks, cues, a shot that needs a different length, a mark the formulas can't give you.)
