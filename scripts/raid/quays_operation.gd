class_name QuaysOperation
extends RefCounted
## The Quays' operation, now one of every district's (DistrictOperation, DistrictData "operation").
## Hold is the operation's progress. Only an extracted victory advances it.


static func at_hold(hold: int, liberated := false) -> Dictionary:
	return DistrictOperation.at_hold(&"quays", hold, liberated)
