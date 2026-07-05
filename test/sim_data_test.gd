extends GdUnitTestSuite

# Step-2 construction tests for the sim data classes (pure, no nodes/input).

func test_default_map_builds() -> void:
	var map := WorldMap.default_map()
	assert_that(map.bounds.size).is_equal(Vector2(1200, 640))
	# 4 border walls + 3 interior walls.
	assert_that(map.walls.size()).is_equal(7)
	for wall in map.walls:
		assert_that(wall.size()).is_equal(2)

func test_unit_start_fields() -> void:
	var u := UnitStart.new(Vector2(10, 20), 100.0, 8.0)
	assert_that(u.start).is_equal(Vector2(10, 20))
	assert_that(u.speed).is_equal(100.0)
	assert_that(u.radius).is_equal(8.0)

func test_unit_start_defaults() -> void:
	var u := UnitStart.new()
	assert_that(u.start).is_equal(Vector2.ZERO)
	assert_that(u.speed).is_equal(120.0)
	assert_that(u.radius).is_equal(12.0)

func test_sim_result_position_at_clamps() -> void:
	var track := PackedVector2Array([Vector2(0, 0), Vector2(1, 1), Vector2(2, 2)])
	var result := SimResult.new([track])
	assert_that(result.unit_count()).is_equal(1)
	assert_that(result.position_at(0, 1)).is_equal(Vector2(1, 1))
	assert_that(result.position_at(0, 99)).is_equal(Vector2(2, 2))  # clamped high
	assert_that(result.position_at(0, -5)).is_equal(Vector2(0, 0))  # clamped low
