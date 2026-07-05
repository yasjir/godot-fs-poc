extends GdUnitTestSuite

# Step-3 movement tests for Simulation.run (no walls involved).
# Uses an empty-walls map so these stay valid after step 4 adds wall logic.


func _empty_map() -> WorldMap:
	return WorldMap.new(Rect2(0, 0, 2000, 2000), [])

# The linchpin: identical inputs must produce identical output, every time.
func test_determinism_same_input_same_output() -> void:
	var map := _empty_map()
	var starts := [
		UnitStart.new(Vector2(100, 100), 120.0, 12.0),
		UnitStart.new(Vector2(900, 500), 90.0, 12.0),
	]
	var orders := [
		PackedVector2Array([Vector2(400, 100), Vector2(400, 400)]),
		PackedVector2Array([Vector2(300, 500), Vector2(300, 200)]),
	]
	var a := Simulation.run(map, starts, orders)
	var b := Simulation.run(map, starts, orders)
	assert_that(a.unit_count()).is_equal(b.unit_count())
	for u in a.unit_count():
		assert_that(a.positions[u]).is_equal(b.positions[u])

# Constant speed, straight clear line: 300px at 120px/s = 2.5s = 150 ticks (2px/tick).
func test_straight_line_reaches_waypoint_at_expected_tick() -> void:
	var map := _empty_map()
	var starts := [UnitStart.new(Vector2(100, 100), 120.0, 12.0)]
	var orders := [PackedVector2Array([Vector2(400, 100)])]
	var result := Simulation.run(map, starts, orders)

	# Not there yet one tick early, exactly there at tick 150.
	assert_that(result.position_at(0, 149).x).is_less(400.0)
	assert_that(result.position_at(0, 150)).is_equal(Vector2(400, 100))

# After the final waypoint the unit stops and holds position for the rest of the turn.
func test_stops_and_holds_at_path_end() -> void:
	var map := _empty_map()
	var starts := [UnitStart.new(Vector2(100, 100), 120.0, 12.0)]
	var orders := [PackedVector2Array([Vector2(400, 100)])]
	var result := Simulation.run(map, starts, orders)

	var final_pos := result.position_at(0, Simulation.TURN_TICKS)
	assert_that(final_pos).is_equal(Vector2(400, 100))
	# Position at the last tick equals a mid-late tick after arrival — no drift.
	assert_that(result.position_at(0, 220)).is_equal(final_pos)

# A unit with no waypoints never moves from its start.
func test_no_orders_means_no_movement() -> void:
	var map := _empty_map()
	var starts := [UnitStart.new(Vector2(250, 250), 120.0, 12.0)]
	var orders := [PackedVector2Array()]
	var result := Simulation.run(map, starts, orders)
	assert_that(result.position_at(0, 0)).is_equal(Vector2(250, 250))
	assert_that(result.position_at(0, Simulation.TURN_TICKS)).is_equal(Vector2(250, 250))
