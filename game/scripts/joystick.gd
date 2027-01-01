extends Control

signal released

var axis := Vector2.ZERO
var pad_color := Color(0.37,0.84,0.72,0.85)
var pad_label := "DÉPLACEMENT"
var finger := -1
var mouse_held := false
const RADIUS := 66.0

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	queue_redraw()

func reset_pad() -> void:
	finger=-1
	mouse_held=false
	axis=Vector2.ZERO
	released.emit()
	queue_redraw()

func _input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	# Keep Android mouse emulation for UI buttons, never process a touch twice here.
	if event is InputEventMouse and event.device==InputEvent.DEVICE_ID_EMULATION:
		return
	if event is InputEventScreenTouch:
		var p: Vector2=get_global_transform_with_canvas().affine_inverse()*event.position
		if event.pressed and not event.canceled and finger<0 and not mouse_held and Rect2(Vector2.ZERO,size).has_point(p):
			finger=event.index
			_set_axis(p)
		elif event.index==finger and (not event.pressed or event.canceled):
			reset_pad()
		else:
			return
	elif event is InputEventScreenDrag and event.index==finger:
		_set_axis(get_global_transform_with_canvas().affine_inverse()*event.position)
	elif event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and finger<0:
		var p: Vector2=get_global_transform_with_canvas().affine_inverse()*event.position
		if event.pressed and Rect2(Vector2.ZERO,size).has_point(p):
			mouse_held=true
			_set_axis(p)
		elif not event.pressed and mouse_held:
			reset_pad()
		else:
			return
	elif event is InputEventMouseMotion and mouse_held:
		_set_axis(get_global_transform_with_canvas().affine_inverse()*event.position)
	else:
		return
	get_viewport().set_input_as_handled()

func _set_axis(p: Vector2) -> void:
	var raw: Vector2=(p-size*.5)/RADIUS
	axis=raw.normalized()*clampf((raw.length()-.13)/.87,0.0,1.0)
	queue_redraw()

func _draw() -> void:
	var center := size * 0.5
	draw_circle(center, RADIUS + 15.0, Color(0.02, 0.07, 0.10, 0.65))
	draw_arc(center, RADIUS + 12.0, 0, TAU, 64, pad_color, 2.0, true)
	draw_circle(center + axis * RADIUS, 28.0, pad_color)
	draw_string(ThemeDB.fallback_font,Vector2(0,size.y-5),pad_label,HORIZONTAL_ALIGNMENT_CENTER,size.x,16,pad_color)
