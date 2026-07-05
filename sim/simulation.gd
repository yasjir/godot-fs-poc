class_name Simulation
extends RefCounted

## Deterministic simultaneous-turn simulation core. M1: movement + walls, no combat.
##
## A turn is a PURE function: run(map, unit_starts, orders) -> SimResult. Same inputs
## always produce the same output — the invariant the whole plan depends on. Nothing
## here reads Godot input, nodes, frame timing, or randomness.

# --- Fixed timestep (single source of truth for the sim clock) ---
const TICK_RATE := 60        ## logic ticks per second
const TURN_SECONDS := 5.0    ## length of one resolved turn
const TURN_TICKS := 300      ## = TICK_RATE * TURN_SECONDS
const DT := 1.0 / TICK_RATE  ## seconds advanced per tick

# Default unit tuning (a UnitStart may override per unit).
const DEFAULT_SPEED := 120.0   ## pixels per second
const DEFAULT_RADIUS := 12.0    ## pixels

## Run one deterministic turn.
##   map          : WorldMap — walls are respected (stop-at-wall).
##   unit_starts  : Array[UnitStart], one per unit.
##   orders       : Array[PackedVector2Array], waypoints per unit (index-aligned).
## Returns a SimResult whose positions[i] has length TURN_TICKS + 1 (tick 0 = start).
static func run(map: WorldMap, unit_starts: Array, orders: Array) -> SimResult:
	var count := unit_starts.size()

	# Live state per unit, kept in index-aligned arrays. Iterating units in a fixed
	# order every tick is part of what keeps the sim deterministic.
	# NOTE: positions are Vector2 floats. That is deterministic enough for a single
	# machine/build (hotseat). If we ever need cross-machine bit-exact replays or
	# networking, switch this movement math to integer fixed-point.
	var pos := PackedVector2Array()
	var wp_index := PackedInt32Array()
	var blocked := []  # Array[bool] — once a unit hits a wall it stops for the turn
	var tracks: Array = []  # Array[PackedVector2Array] — the recorded output
	for i in count:
		var start: UnitStart = unit_starts[i]
		pos.append(start.start)
		wp_index.append(0)
		blocked.append(false)
		var track := PackedVector2Array()
		track.resize(TURN_TICKS + 1)
		track[0] = start.start
		tracks.append(track)

	for tick in range(1, TURN_TICKS + 1):
		for i in count:
			var track: PackedVector2Array = tracks[i]  # copy-on-write; reassign below
			if not blocked[i]:
				var start: UnitStart = unit_starts[i]
				var waypoints: PackedVector2Array = orders[i]
				var budget := start.speed * DT
				var next := _advance(pos[i], wp_index[i], waypoints, budget, map, start.radius)
				pos[i] = next[0]
				wp_index[i] = next[1]
				blocked[i] = next[2]
			track[tick] = pos[i]
			tracks[i] = track
	return SimResult.new(tracks)

## Advance one unit along its remaining polyline by `budget` pixels for one tick.
## Returns [Vector2 new_pos, int new_wp_index, bool blocked]. Consumes multiple
## waypoints when the budget is large; once the last waypoint is reached it stops.
##
## Stop-at-wall: if a sub-step would bring the unit's circle (of `radius`) into a
## wall, the unit halts at its current position and is flagged blocked for the turn.
static func _advance(pos: Vector2, wp_index: int, waypoints: PackedVector2Array, budget: float, map: WorldMap, radius: float) -> Array:
	var remaining := budget
	while remaining > 0.0 and wp_index < waypoints.size():
		var target := waypoints[wp_index]
		var to_target := target - pos
		var dist := to_target.length()
		var reaches_waypoint := dist <= remaining
		var candidate := target if reaches_waypoint else pos + to_target / dist * remaining
		if _hits_wall(pos, candidate, radius, map):
			return [pos, wp_index, true]
		pos = candidate
		if reaches_waypoint:
			remaining -= dist
			wp_index += 1
		else:
			remaining = 0.0
	return [pos, wp_index, false]

# --- Geometry helpers (private; extract to sim/geometry.gd only if they grow) ---

## True if the swept move segment a->b comes within `radius` of any wall segment.
static func _hits_wall(a: Vector2, b: Vector2, radius: float, map: WorldMap) -> bool:
	for wall in map.walls:
		if _segment_segment_distance(a, b, wall[0], wall[1]) <= radius:
			return true
	return false

## Minimum distance between segments [p1,p2] and [q1,q2] (0 if they cross).
static func _segment_segment_distance(p1: Vector2, p2: Vector2, q1: Vector2, q2: Vector2) -> float:
	if _segments_intersect(p1, p2, q1, q2):
		return 0.0
	return min(
		min(_point_segment_distance(p1, q1, q2), _point_segment_distance(p2, q1, q2)),
		min(_point_segment_distance(q1, p1, p2), _point_segment_distance(q2, p1, p2)))

## Distance from point p to segment [a,b].
static func _point_segment_distance(p: Vector2, a: Vector2, b: Vector2) -> float:
	var ab := b - a
	var len_sq := ab.length_squared()
	if len_sq == 0.0:
		return p.distance_to(a)
	var t := clampf((p - a).dot(ab) / len_sq, 0.0, 1.0)
	return p.distance_to(a + ab * t)

## True if segments [p1,p2] and [p3,p4] properly cross.
static func _segments_intersect(p1: Vector2, p2: Vector2, p3: Vector2, p4: Vector2) -> bool:
	var d1 := _cross(p3, p4, p1)
	var d2 := _cross(p3, p4, p2)
	var d3 := _cross(p1, p2, p3)
	var d4 := _cross(p1, p2, p4)
	return ((d1 > 0.0 and d2 < 0.0) or (d1 < 0.0 and d2 > 0.0)) \
		and ((d3 > 0.0 and d4 < 0.0) or (d3 < 0.0 and d4 > 0.0))

## Cross product (b-a) x (c-a); sign tells which side of line ab point c is on.
static func _cross(a: Vector2, b: Vector2, c: Vector2) -> float:
	return (b.x - a.x) * (c.y - a.y) - (b.y - a.y) * (c.x - a.x)
