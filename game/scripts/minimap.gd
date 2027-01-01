extends Control
var player_pos := Vector3.ZERO
var objective := Vector3.ZERO
var objective_visible := false
var locations: Array[Vector3] = []
var vehicle_markers: Array[Vector3] = []
const WORLD_HALF := 148.0

func _ready() -> void:
	mouse_filter=Control.MOUSE_FILTER_IGNORE

func project_pos(p: Vector3) -> Vector2:
	return Vector2((p.x+WORLD_HALF)/(WORLD_HALF*2.0),(p.z+WORLD_HALF)/(WORLD_HALF*2.0))*size

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO,size),Color(0.055,0.12,0.135,0.91))
	for band in [-96.0,-42.0,0.0,42.0,96.0]:
		var a:=project_pos(Vector3(-WORLD_HALF,0,band))
		var b:=project_pos(Vector3(WORLD_HALF,0,band))
		draw_line(a,b,Color(0.31,0.43,0.47),5)
		a=project_pos(Vector3(band,0,-WORLD_HALF))
		b=project_pos(Vector3(band,0,WORLD_HALF))
		draw_line(a,b,Color(0.31,0.43,0.47),5)
	for loc in locations:
		draw_circle(project_pos(loc),4,Color(0.96,0.77,0.39))
	for loc in vehicle_markers:
		draw_circle(project_pos(loc),3,Color(0.38,0.76,1.0))
	if objective_visible:
		draw_line(project_pos(player_pos),project_pos(objective),Color(1.0,0.85,0.42,0.8),2.0,true)
		draw_arc(project_pos(objective),8,0,TAU,24,Color(1,0.85,0.4),2,true)
	draw_circle(project_pos(player_pos),5,Color(0.48,1,0.83))
	draw_rect(Rect2(Vector2.ZERO,size),Color(0.43,0.7,0.68),false,1)
