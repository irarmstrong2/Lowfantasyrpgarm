# Officer scene art prototype

Status: **not ready for integration**. The opt-in prototype covers Strand and Kask only. The
renderer exercises their actual generated third-raid entrance and fall, with matching seed 4242,
at 1600x900. It manually installs the helper on the real SceneStage and ScenePlayer. The game
does not load this helper automatically. It has not changed scene words, duration, triggers,
raid layout or gameplay.

The Strand entrance camera uses the existing `StrandTallyBoard` attachment; the close-up now
shows the board. Kask's existing yard can freeze other figures in front of the camera, including
T-poses, so her proposed framing is not acceptable yet. Raising the inserts made the board and
list visible in one seed; Kask's list is partly obstructed and the fixed height may float or be
buried in other yards. These shots are not a completed
professional pass. No grade, depth-of-field treatment, shot-specific acting or sound was added.

The before/after stills are in
`C:/Users/irarm/Documents/Corvasse-review/officer-scene-art-20261128-g/`. In particular compare
`quays-before-shot-02.png` and `quays-after-shot-02.png`, and inspect
`outer_ward-after-shot-02.png` and `outer_ward-after-fall-02.png`. Captures are midpoint
samples in one seed, not proof of unobstructed camera movement or every generated layout;
actors and effects can differ between the two live runs despite the shared seed.

## Proposed API and risks

`officer_scene_art.gd` exposes `install(stage, scene_player, focus, raid_player, district)`;
call it at the scene boundary after `Stage.setup` and preferably before `ScenePlayer.play`.
It owns its stage child, saves/restores the affected camera marks, and does not change the scene
dictionary. It currently creates its own preview insert from `officer_scene_props.gd`; that
factory's meshes have no collision or navigation. It returns null for other districts. The
manual harness calls after play because it observes the actual triggered scene.

Do not wire this prototype into live scenes yet. For integration, coordinate a small call in
`RaidScenes.play` after the stage and player exist and before playback; retain stage-owned
cleanup on normal finish and skip. The handover's `scene_looks.gd` and `scene_props.gd` are
untouched. The helper reads `_camera_mark`, `_cam_marks`, and `advance` only when installed
after playback or removed mid-shot; a public player refresh hook would remove that dependency.
The insertion needs a reliable rendered-floor mark and obstruction-safe camera placement.
Figure posing/animation needs a separate, reversible scene-only hook: the live enemy subtree is
frozen by the scene machinery, and spawning a generic actor does not control the real officer.
Any animation changes must restore the exact prior pose/process state on skip and finish.

Not implemented: the other ten district officers and Morrow; their props, entrances, falls and
street views; proper grade and light looks; all storyboard gestures and reactions; collision-free
camera selection across random raids; player/guard occlusion; accessible subtitle polish; and
motion/skip visual validation. Vant's Brenner-line replacement currently discards a shot's
optional fourth element, so any future shot-data approach must preserve it without altering the
approved words. No change to the shared shot list is included here.

The renderer checks unchanged shot data, collision-object/shape snapshots and navigation map
identity around manual installation, plus idempotent installation, mark restoration, and stage
cleanup on a manually driven skip. These
checks do not prove navmesh geometry or paths are unchanged, nor do passing scene tests prove
visual quality. No removed rubble test is used.
