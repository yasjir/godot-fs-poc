extends Node2D

# M0: prove Godot's custom-drawing path works.
# _draw() is called by the engine when the node needs to repaint (initially, and
# whenever we call queue_redraw()). All later milestones draw units/paths/walls here.
func _draw() -> void:
	var top_left := Vector2(100, 100)
	var size := Vector2(200, 120)
	var fill := Color("4aa8ff")   # change this / top_left to control color & position
	draw_rect(Rect2(top_left, size), fill)
