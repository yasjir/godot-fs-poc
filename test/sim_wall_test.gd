extends GdUnitTestSuite

# Step-4 wall-collision tests (stop-at-wall).

# Single vertical wall at x=300 spanning y in [0,400].
func _wall_map() -> WorldMap:
	var wall := PackedVector2Array([Vector2(300, 0), Vector2(300, 400)])
	return WorldMap.new(Rect2(0, 0, 2000, 2000), [wall])

# A unit ordered straight through the wall must stop just before it (within one
# radius), never crossing to the far side.
func test_unit_stops_before_wall() -> void:
	var map := _wall_map()
	var radius := 12.0
	var starts := [UnitStart.new(Vector2(100, 200), 120.0, radius)]
	var orders := [PackedVector2Array([Vector2(500, 200)])]  # straight through x=300
	var result := Simulation.run(map, starts, orders)

	# It advanced toward the wall but halted a bit more than a radius short of it,
	# and it never reached the far-side waypoint.
	var final_x := result.position_at(0, Simulation.TURN_TICKS).x
	assert_that(final_x).is_between(280.0, 300.0 - radius)

	# Stronger: no recorded position ever crosses the wall (x stays clear by radius).
	for tick in Simulation.TURN_TICKS + 1:
		assert_that(result.position_at(0, tick).x).is_less_equal(300.0 - radius + 0.001)

# A path that stays clear of the wall is not blocked and completes normally.
func test_unit_clear_of_wall_completes() -> void:
	var map := _wall_map()
	# Wall only spans y in [0,400]; travel along y=600, well clear of it.
	var starts := [UnitStart.new(Vector2(100, 600), 120.0, 12.0)]
	var orders := [PackedVector2Array([Vector2(500, 600)])]
	var result := Simulation.run(map, starts, orders)
	assert_that(result.position_at(0, Simulation.TURN_TICKS)).is_equal(Vector2(500, 600))
