extends GdUnitTestSuite

# Step-1 sanity check: proves the GdUnit4 headless runner is wired up correctly
# before any real sim tests depend on it. Delete once other suites exist if desired.
func test_runner_works() -> void:
	assert_that(1 + 1).is_equal(2)
