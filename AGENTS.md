# Working in Corvasse alongside Claude

## Codex: current orders (read first)
**URGENT, first:** the brief's "First, urgent: the rubble boulder": replace `dungeon/rubble_half` (raid tile `r`,
barricades, floor scatter) with debris that fits, keeping the `r` collision box. The user flagged it from play.

**Then open `docs/codex-brief.md` and do section 14c in order** (from the user's latest play, 28 November):
1. re-fit the Quays dressing to the opened-up map;
2. door sizing;
3. an in-game fit and scale pass on the art;
4. random objects that don't fit a real place;
5. background sound for each district (the user approved the 8 recordings in `docs/ambience-source-proposal.md`: download them and cut the loops);
6. visual flavor per district.

Then **section 14d** (the art review's points 2–4, in the user's order: district trade dressing, lights and floor
debris; the Keep's and Tanners' Row's nights; real-world crosses replaced with in-world sigils). Its point 1, the
people's proportions, waits for the user's decision. **Saltmarket is yours to dress** (brief "Saltmarket: yours to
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
