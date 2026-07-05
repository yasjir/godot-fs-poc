class_name SimResult
extends RefCounted

## Output of one deterministic turn: recorded positions per unit, per tick.
##
## positions[unit_index] is a PackedVector2Array of length Simulation.TURN_TICKS + 1
## (index 0 = start position, index TURN_TICKS = final position). Presentation just
## plays this back — it never re-runs movement logic.

var positions: Array = []  ## Array[PackedVector2Array]

func _init(p_positions: Array = []) -> void:
	positions = p_positions

func unit_count() -> int:
	return positions.size()

## Position of `unit` at `tick`, clamped to the recorded tick range.
func position_at(unit: int, tick: int) -> Vector2:
	var track: PackedVector2Array = positions[unit]
	var t := clampi(tick, 0, track.size() - 1)
	return track[t]
