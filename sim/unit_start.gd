class_name UnitStart
extends RefCounted

## Plain start data the deterministic sim needs for one unit.
##
## This is a pure data holder (no Node/input deps). Team and color are
## presentation concerns and live in game/, keyed by unit index.

var start: Vector2
var speed: float  ## pixels per second
var radius: float

func _init(p_start: Vector2 = Vector2.ZERO, p_speed: float = 120.0, p_radius: float = 12.0) -> void:
	start = p_start
	speed = p_speed
	radius = p_radius
