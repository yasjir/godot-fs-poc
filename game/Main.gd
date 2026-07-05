extends Node2D

## M1 presentation + game flow.
##
## Responsibilities: draw the arena/units/paths, handle planning input, and play back
## the deterministic SimResult. ALL movement math lives in sim/ (Simulation.run) — this
## layer never simulates; it only renders and feeds in orders. Hotseat flow:
##   P1 plans -> P2 plans -> resolve (both move simultaneously) -> done -> R to replan.
##
## Deferred to later milestones (per PLAN.md): preview/re-edit before commit (M2),
## hiding the other player's plan / clean handoff UI (M5).

enum Phase { P1_PLAN, P2_PLAN, RESOLVE, DONE }

const UNIT_COLORS := [Color("4aa8ff"), Color("ff6b6b")]  # P1 blue, P2 red
const WALL_COLOR := Color("cfd8dc")
const ARENA_COLOR := Color(0.12, 0.13, 0.15)
const WAYPOINT_DOT := 4.0

var _map: WorldMap
var _unit_starts: Array = []       # Array[UnitStart], index-aligned with players
var _orders: Array = []            # Array[PackedVector2Array], waypoints per unit
var _phase: int = Phase.P1_PLAN

var _result: SimResult = null
var _playback_t := 0.0             # elapsed seconds within the resolve window
var _live_pos := PackedVector2Array()  # unit positions to draw this frame

@onready var _info: Label = $HUD/InfoLabel

func _ready() -> void:
	_reset_turn()

func _reset_turn() -> void:
	_map = WorldMap.default_map()
	# Two fixed spawns on opposite sides of the arena.
	_unit_starts = [
		UnitStart.new(Vector2(140, 360), Simulation.DEFAULT_SPEED, Simulation.DEFAULT_RADIUS),
		UnitStart.new(Vector2(1140, 360), Simulation.DEFAULT_SPEED, Simulation.DEFAULT_RADIUS),
	]
	_orders = [PackedVector2Array(), PackedVector2Array()]
	_result = null
	_playback_t = 0.0
	_live_pos = PackedVector2Array([_unit_starts[0].start, _unit_starts[1].start])
	_phase = Phase.P1_PLAN
	_update_hud()
	queue_redraw()

## Which unit is being planned in the current phase (-1 during resolve/done).
func _active_unit() -> int:
	match _phase:
		Phase.P1_PLAN: return 0
		Phase.P2_PLAN: return 1
		_: return -1

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		var unit := _active_unit()
		if unit == -1:
			return
		if event.button_index == MOUSE_BUTTON_LEFT:
			_add_waypoint(unit, event.position)
		elif event.button_index == MOUSE_BUTTON_RIGHT:
			_undo_waypoint(unit)
	elif event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_SPACE, KEY_ENTER:
				_advance_phase()
			KEY_BACKSPACE:
				var unit := _active_unit()
				if unit != -1:
					_undo_waypoint(unit)
			KEY_R:
				if _phase == Phase.DONE:
					_reset_turn()

func _add_waypoint(unit: int, point: Vector2) -> void:
	var wps: PackedVector2Array = _orders[unit]
	wps.append(point)
	_orders[unit] = wps  # reassign: Packed arrays are copy-on-write
	queue_redraw()

func _undo_waypoint(unit: int) -> void:
	var wps: PackedVector2Array = _orders[unit]
	if wps.size() > 0:
		wps.remove_at(wps.size() - 1)
		_orders[unit] = wps
		queue_redraw()

func _advance_phase() -> void:
	match _phase:
		Phase.P1_PLAN:
			_phase = Phase.P2_PLAN
		Phase.P2_PLAN:
			_start_resolve()
		# RESOLVE ignores Space; DONE restarts via R.
	_update_hud()
	queue_redraw()

func _start_resolve() -> void:
	# Compute the whole turn once, up front — the sim is pure. Playback just reads it.
	_result = Simulation.run(_map, _unit_starts, _orders)
	_playback_t = 0.0
	_phase = Phase.RESOLVE

func _process(delta: float) -> void:
	if _phase != Phase.RESOLVE:
		return
	_playback_t += delta
	var t := clampf(_playback_t, 0.0, Simulation.TURN_SECONDS)
	# Map real time to a fractional tick, then interpolate between recorded ticks so
	# rendering stays smooth even though the sim advanced in fixed steps.
	var ftick := t * Simulation.TICK_RATE
	var tick := int(floor(ftick))
	var frac := ftick - float(tick)
	for i in _live_pos.size():
		var a := _result.position_at(i, tick)
		var b := _result.position_at(i, tick + 1)
		_live_pos[i] = a.lerp(b, frac)
	if _playback_t >= Simulation.TURN_SECONDS:
		_phase = Phase.DONE
		_update_hud()
	queue_redraw()

func _update_hud() -> void:
	match _phase:
		Phase.P1_PLAN:
			_info.text = "Player 1 (blue) — left-click: add waypoint | right-click/Backspace: undo | Space: confirm"
		Phase.P2_PLAN:
			_info.text = "Player 2 (red) — left-click: add waypoint | right-click/Backspace: undo | Space: resolve"
		Phase.RESOLVE:
			_info.text = "Resolving…"
		Phase.DONE:
			_info.text = "Turn complete — press R to plan a new turn"

func _draw() -> void:
	_draw_arena()
	_draw_paths()
	_draw_units()

func _draw_arena() -> void:
	draw_rect(_map.bounds, ARENA_COLOR, true)
	for wall in _map.walls:
		draw_line(wall[0], wall[1], WALL_COLOR, 3.0)

func _draw_paths() -> void:
	# Only meaningful while planning; hide once resolving to keep the view clean.
	if _phase == Phase.RESOLVE or _phase == Phase.DONE:
		return
	for unit in _orders.size():
		var wps: PackedVector2Array = _orders[unit]
		if wps.is_empty():
			continue
		var color: Color = UNIT_COLORS[unit]
		# Path runs from the unit's spawn through each waypoint.
		var pts := PackedVector2Array([_unit_starts[unit].start])
		pts.append_array(wps)
		draw_polyline(pts, color, 2.0)
		for wp in wps:
			draw_circle(wp, WAYPOINT_DOT, color)

func _draw_units() -> void:
	for i in _unit_starts.size():
		draw_circle(_live_pos[i], _unit_starts[i].radius, UNIT_COLORS[i])
