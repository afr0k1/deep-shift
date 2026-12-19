extends RefCounted
## Infer a stable downstream heading from the long axis of each *visible*
## pool or channel. Keep one world-space heading across all tile seams.
const LIQUIDS := ["water","lava"]
const EDGES := [Vector2i.UP,Vector2i.RIGHT,Vector2i.DOWN,Vector2i.LEFT]
const BEARINGS := 16
const DEFAULT_HEADING := 2

static func direction(heading: int) -> Vector2:
	return Vector2.from_angle(heading*TAU/BEARINGS)

static func solve(visible_kinds: Dictionary, previous: Dictionary = {}) -> Dictionary:
	var done := {}
	var result := {}
	for cell in visible_kinds:
		var kind: String = visible_kinds[cell]
		if kind not in LIQUIDS or done.has(cell):
			continue
		var basin: Array[Vector2i] = [cell]
		done[cell] = true
		var i := 0
		while i < basin.size():
			var p := basin[i]
			i += 1
			for edge in EDGES:
				var next: Vector2i = p+edge
				if not done.has(next) and visible_kinds.get(next,"") == kind:
					done[next] = true
					basin.append(next)
		var heading := _bearing(basin)
		var keep := {}
		for p in basin:
			var old: Dictionary = previous.get(p,{})
			if old.get("kind","") == kind and old.get("stable",false):
				var old_heading: int = old.heading
				keep[old_heading] = int(keep.get(old_heading,0))+1
		var votes := 0
		for candidate in keep:
			if keep[candidate] > votes or (keep[candidate] == votes and candidate < heading):
				votes = keep[candidate]
				heading = candidate
		for p in basin:
			result[p] = {"heading":heading,"kind":kind,"stable":basin.size() >= 3}
	return result

static func _bearing(basin: Array[Vector2i]) -> int:
	if basin.size() < 2:
		return DEFAULT_HEADING
	var center := Vector2.ZERO
	for p in basin:
		center += Vector2(p)
	center /= float(basin.size())
	var xx := 0.0
	var zz := 0.0
	var xz := 0.0
	for p in basin:
		var delta := Vector2(p)-center
		xx += delta.x*delta.x
		zz += delta.y*delta.y
		xz += delta.x*delta.y
	if absf(xx-zz)+absf(xz)*2.0 < (xx+zz)*0.08:
		return DEFAULT_HEADING
	# A level map has no elevation gradient; use a fixed sign, so mirrors and
	# repeated loads cannot reverse a channel half-way through the animation.
	var angle := atan2(2.0*xz,xx-zz)*0.5
	return posmod(roundi(angle*BEARINGS/TAU),BEARINGS)
