class_name WorldMap
extends RefCounted

## Static level model for the deterministic sim: an arena rectangle plus wall
## segments. Hard-coded for M1 (there is no level file format yet).
##
## Pure data (no Node/input deps). Presentation reads this to draw the arena.

var bounds: Rect2
## Each wall is a segment as a 2-element PackedVector2Array: [Vector2 a, Vector2 b].
var walls: Array = []

func _init(p_bounds: Rect2 = Rect2(), p_walls: Array = []) -> void:
	bounds = p_bounds
	walls = p_walls

## The fixed M1 arena: border walls around the play area plus a few interior
## segments to make pathing and collisions interesting.
static func default_map() -> WorldMap:
	var b := Rect2(40, 40, 1200, 640)
	var walls := [
		# Arena border (clockwise from top-left).
		_seg(b.position, Vector2(b.end.x, b.position.y)),  # top
		_seg(Vector2(b.end.x, b.position.y), b.end),       # right
		_seg(b.end, Vector2(b.position.x, b.end.y)),       # bottom
		_seg(Vector2(b.position.x, b.end.y), b.position),  # left
		# Interior walls.
		_seg(Vector2(440, 180), Vector2(440, 460)),        # left vertical divider
		_seg(Vector2(840, 260), Vector2(840, 540)),        # right vertical divider
		_seg(Vector2(560, 360), Vector2(720, 360)),        # short horizontal
	]
	return WorldMap.new(b, walls)

static func _seg(a: Vector2, b: Vector2) -> PackedVector2Array:
	return PackedVector2Array([a, b])
