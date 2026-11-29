# Opening ObjectDB leak investigation

The two leaked objects in `opening-art-standalone-final.log` are pre-existing orphans from `opening_stage.gd::spawn("brazier")`, not from `opening_art.gd`. The factory allocates `thing = Node3D.new()` before the match, then the brazier branch returns a different instantiated scene without freeing `thing`. Shot 5 calls that branch once. The standalone render harness runs the opening twice to capture before and after, so it calls the branch twice; its skip case ends in shot 1 and does not reach it.

Evidence from Godot 4.7.2 Forward+ with `--verbose`:

- The original full-render rerun reported two orphaned `Node3D` instances: `C:/Users/irarm/Documents/Corvasse-review/opening-art-leak-verbose.log`.
- `tools/audit_opening_objectdb_leak.gd -- --mode=baseline` and `--mode=helper` each build the real opening stage and run its actual scene player with a minimal roof-fire cue. Both produce exactly one leaked `Node3D` after the stage is freed. Their respective logs are `opening-objectdb-baseline.log` and `opening-objectdb-helper.log` in `C:/Users/irarm/Documents/Corvasse-review/`.
- `--mode=baseline_no_fire` and `--mode=helper_no_fire` run the same controls without the brazier cue. Neither reports an ObjectDB leak.
- `--mode=factory` calls the stage factory once to warm resources and three more times, freeing every returned brazier. ObjectDB's total object count rises by exactly three after the warm-up; shutdown reports four orphaned `Node3D` instances, one per call including warm-up. Log: `opening-objectdb-factory.log`.

The audit intentionally exercises the leak and does not patch the opening. The current full opening could not be rerun during this investigation because Claude's in-progress scene-registry changes referenced `OfficerScenes` before its class was available; the successful original full-render log predates those changes. The controls bypass that registry but use the actual stage, player and factory.

Coder handoff: in `scripts/cutscene/opening_stage.gd::spawn`, handle `"brazier"` before allocating the generic `thing`, or free that unused node before returning the brazier. Then rerun the factory and both actual-opening captures; the factory control should retain zero objects after warm-up, and the original render should exit without the two ObjectDB warnings. Do not suppress or clean up unrelated orphan nodes globally.
