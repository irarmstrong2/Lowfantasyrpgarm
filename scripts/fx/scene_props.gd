extends RefCounted
## CODEX'S FILE: the cinematics' props and set pieces (docs/cinematics-handover.md). A shot's actor
## with a "kind" the scene player doesn't know as a person asks the stage to spawn it, and the stage
## asks make() first: return a finished Node3D for that kind (its origin where the stage places it,
## facing +z unless the shot turns it), or null to keep the stage's stand-in.
## The opening's stand-ins today: "ship", "postern" (hinged at the origin, opens along +z),
## "gate_leaf" (hinged at the origin), "brazier", "gibbet", "notice". The officer scenes can use any
## new kind you add here (a tally board, a penny, a letter) through a shot's "actors".

static func make(kind: String) -> Node3D:
	return null
