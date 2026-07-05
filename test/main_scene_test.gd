extends GdUnitTestSuite

# Step-5 smoke test for the presentation layer. Interaction can't run headless
# (InputEvents aren't transported), so we only assert the scene instantiates cleanly,
# runs _ready without error, and exposes the HUD nodes the code expects.

func test_main_scene_instantiates_with_hud() -> void:
	var scene := load("res://game/Main.tscn")
	assert_that(scene).is_not_null()
	var main = auto_free(scene.instantiate())
	# Adding to the tree runs _ready() (builds map/units/orders) — catches setup errors.
	add_child(main)
	assert_that(main.get_node("HUD")).is_not_null()
	assert_that(main.get_node("HUD/InfoLabel")).is_not_null()
	# _ready() should have populated two unit start positions to draw.
	assert_that(main._live_pos.size()).is_equal(2)
