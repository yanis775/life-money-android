extends Control

var axis := Vector2.ZERO
var pad_color := Color(0.37,0.84,0.72,0.85)
var pad_label := "DÉPLACEMENT"
var finger := -1
var mouse_held := false
const RADIUS := 66.0

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	queue_redraw()

func _input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		axis = Vector2.ZERO
		finger = -1
		mouse_held = false
		return
	if event is InputEventScreenTouch:
		var p: Vector2 = get_global_transform_with_canvas().affine_inverse() * event.position
		if event.pressed and finger == -1 and Rect2(Vector2.ZERO, size).has_point(p):
			finger = event.index
			_set_axis(p)
			get_viewport().set_input_as_handled()
		elif not event.pressed and event.index == finger:
			finger = -1
			axis = Vector2.ZERO
			queue_redraw()
			get_viewport().set_input_as_handled()
	elif event is InputEventScreenDrag and event.index == finger:
		_set_axis(get_global_transform_with_canvas().affine_inverse() * event.position)
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and finger == -1:
		var p: Vector2 = get_global_transform_with_canvas().affine_inverse() * event.position
		if event.pressed and Rect2(Vector2.ZERO, size).has_point(p):
			mouse_held = true
			_set_axis(p)
			get_viewport().set_input_as_handled()
		elif not event.pressed and mouse_held:
			mouse_held = false
			axis = Vector2.ZERO
			queue_redraw()
	elif event is InputEventMouseMotion and mouse_held and finger == -1:
		_set_axis(get_global_transform_with_canvas().affine_inverse() * event.position)

func _set_axis(p: Vector2) -> void:
	axis = ((p - size * 0.5) / RADIUS).limit_length()
	queue_redraw()

func _draw() -> void:
	var center := size * 0.5
	draw_circle(center, RADIUS + 15.0, Color(0.02, 0.07, 0.10, 0.65))
	draw_arc(center, RADIUS + 12.0, 0, TAU, 64, Color(0.75, 0.93, 1.0, 0.65), 2.0, true)
	draw_circle(center + axis * RADIUS, 28.0, pad_color)
	draw_string(ThemeDB.fallback_font,Vector2(0,size.y-5),pad_label,HORIZONTAL_ALIGNMENT_CENTER,size.x,15,Color(0.95,0.97,1.0,0.92))
