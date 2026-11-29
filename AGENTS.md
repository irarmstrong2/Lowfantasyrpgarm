# Working in Corvasse alongside Claude

## Codex: current orders (read first)
**First: the main screen** (brief "The main screen is yours"). The user gave it to you: no game footage, the
story's premise, finished craft. Show the user stills or a mockup first.
**Cinematics: Claude wrote you a full handover, `docs/cinematics-handover.md`.** It covers every file you may
edit, every shot key, the opening shot by shot (intent, now, make), the officer scenes' cameras and data, and the
new hooks: a shot's `"look"` calls your `scripts/fx/scene_looks.gd`, `"dof"` sets depth of field, and props come
from your `scripts/fx/scene_props.gd`. It also covers how to render stills and which tests to run.
**Raid loading screens are yours too** (brief "Raid loading screens: unique, and yours"): each raid gets its own
picture; a `"card"` key on a stage or job already overrides the district's image.
**Then the opening's look** (brief "Then: stage the opening"): the sets and stand-ins, plus the camera framing,
lenses, depth of field, colour grade, the subtitle and title-card styling, and the cinematics' polish. The user
calls them "cheap, half finished, underdone" and wants them serious and professional, in the stylised look.
Claude keeps the scene player, the shot timings and the sound cues.
(The rubble boulder is done: `b5a1fdb`.)

**Then open `docs/codex-brief.md` and do section 14c in order** (from the user's latest play, 28 November):
1. re-fit the Quays dressing to the opened-up map;
2. door sizing;
3. an in-game fit and scale pass on the art;
4. random objects that don't fit a real place;
5. background sound for each district (the user approved the 8 recordings in `docs/ambience-source-proposal.md`: download them and cut the loops);
6. visual flavor per district.

Then **section 14d** (the art review's points 2–4, in the user's order: district trade dressing, lights and floor
debris; the Keep's and Tanners' Row's nights; real-world crosses replaced with in-world sigils). Its point 1 (the
people's proportions) is declined: keep the stylised look and make it look finished. **Tanners' Row is now
hand-built too and yours to dress** (brief "Tanners' Row: yours to dress"), on the same terms. **Saltmarket is yours to dress** (brief "Saltmarket: yours to
dress"): art only. Claude owns its template rows, `district_maps.gd`, the raid code, routes, collision and navigation.
Then whatever remains of 14b and part 15. One item at a time: before-and-after stills to the user, one commit per item.

Two agents (Codex and Claude Code) may edit this folder at the same time, on `main`. These
rules keep them from overwriting each other.

## Who does what (set by the user, until they say otherwise)
- **Codex is the artist:** asset development and art direction, meaning character models, materials, lighting looks, and choosing and fitting assets.
- **Claude is the coder:** gameplay code, content wiring, balance, enemy behaviour, the campaign path, combat feel and tests.
- When one side needs the other, write a short brief in `docs/` and leave it for them.

## Before and while editing
- Run `git status` and `git log --oneline -5` before you start, and again before each commit.
  Files you didn't change may be changing under you: that's the other agent.
- Re-read a file right before editing it. Never write a whole file from an old copy; make small,
  targeted replacements.
- Don't revert, reformat or "clean up" changes you didn't make. If something of the other
  agent's is broken, fix the smallest thing or leave a note in your summary.
- New files are safest. Shared hot spots, where small edits matter most: `scripts/raid/raid.gd`,
  `scripts/autoload/campaign.gd`, `scripts/autoload/story.gd`, `scripts/story/story_data.gd`,
  `project.godot`, `README.md`, `docs/design.md`.

## Committing
- Commit early and often, staging only your own files (`git add <paths>`, never `git add -A`).
- Don't push, rebase, amend, reset or stash: the user decides when to push.
- Before committing, make sure `project.godot`'s `locale/translations_pot_files` lists only
  `res://dialogue/*.dialogue` files (the editor sometimes adds stray entries).

## Tests (Godot 4.7.2, headless)
```
GODOT="C:/Users/irarm/Downloads/Godot_v4.7.2-stable_win64.exe/Godot_v4.7.2-stable_win64_console.exe"
"$GODOT" --headless --path . --import                       # after adding a class_name or .dialogue file
"$GODOT" --headless --path . -s res://tests/<name>_test.gd  # scripts music items smoke roster raid story
                                                            # campaign prologue flashback flashback_honest slots quays
```
- Run the suites your change touches once, writing output to a log file. Never pipe Godot
  through `head`, because it kills the run.
- `Parameter "material" is null` and `material_get_instance_shader_parameters` lines are
  harmless headless noise.
- Tests that save must set `campaign.save_path` (or use the slots test's `saves_dir`).
- Something updated in `_process` needs `await process_frame` in tests, not `physics_frame`.
  After a navmesh bake, several physics frames can run for each idle frame.

## Project rules
- Tone: First Law-inspired grimdark low fantasy, with fresh names and lore. Nothing Lovecraftian.
- Art is coded onto what exists (shaders, particles, lighting), not new models or rebuilt scenes.
- New screens are mocked up and approved by the user before they're built.
- Plain words in the UI ("The people", not "Morale").
- Keep docs in step: `README.md` and `docs/design.md` describe what's built.
