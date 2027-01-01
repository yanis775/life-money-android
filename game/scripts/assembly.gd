extends Control
signal placed(index:int)
signal exit_board
var fixed:Array[int]=[]
var chosen:=-1
var cursor:=Vector2.ZERO
var held:=false
var hint:="Glisse chaque pièce sur son contour ou touche la pièce puis sa place."
const HOME=[Vector2(103,238),Vector2(213,238),Vector2(173,393),Vector2(173,465)]
const GOAL=[Vector2(459,304),Vector2(723,304),Vector2(591,205),Vector2(591,378)]
const DIMS=[Vector2(32,242),Vector2(32,242),Vector2(232,30),Vector2(232,30)]
func _ready()->void:
	mouse_filter=Control.MOUSE_FILTER_STOP
	position=Vector2(220,82)
	size=Vector2(840,550)
	var close:=Button.new()
	close.position=Vector2(694,14)
	close.size=Vector2(128,49)
	close.text="Pause"
	close.pressed.connect(func():exit_board.emit())
	add_child(close)
func _gui_input(event:InputEvent)->void:
	if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT:
		accept_event()
		if event.pressed:
			for i in range(4):
				if not fixed.has(i) and Rect2(HOME[i]-DIMS[i]*.5,DIMS[i]).grow(15).has_point(event.position):
					chosen=i
					held=true
					cursor=event.position
					queue_redraw()
					return
			if chosen>=0: fit(event.position)
		elif held:
			held=false
			if event.position.x>325: fit(event.position)
			queue_redraw()
	elif event is InputEventMouseMotion and held:
		cursor=event.position
		queue_redraw()
func fit(at:Vector2)->void:
	if chosen<0:return
	var i:=chosen
	if Rect2(GOAL[i]-DIMS[i]*.5,DIMS[i]).grow(28).has_point(at):
		fixed.append(i)
		chosen=-1
		hint="Bien placé !  %d / 4 pièces" % fixed.size()
		placed.emit(i)
	else:
		hint="Aligne la pièce %d sur le numéro correspondant." % (i+1)
	queue_redraw()
func plank(i:int,p:Vector2,ghost:bool)->void:
	var r:=Rect2(p-DIMS[i]*.5,DIMS[i])
	draw_rect(r,Color("28434e") if ghost else Color("c99159"))
	if not ghost:
		for k in [-9,-3,6,11]:
			var offset:=Vector2(k,0) if i<2 else Vector2(0,k)
			var line:=Vector2(0,115) if i<2 else Vector2(112,0)
			draw_line(p+offset-line,p+offset+line,Color("af7947"),1)
	draw_rect(r,Color("5af4be") if chosen==i or fixed.has(i) else Color("ffe6be"),false,2)
	draw_circle(p,13,Color("142b36"))
	draw_string(ThemeDB.fallback_font,p+Vector2(-13,6),str(i+1),HORIZONTAL_ALIGNMENT_CENTER,26,17,Color.WHITE)
func _draw()->void:
	draw_rect(Rect2(Vector2.ZERO,size),Color("0c2430"))
	draw_string(ThemeDB.fallback_font,Vector2(28,47),"ATELIER   /   Étagère",HORIZONTAL_ALIGNMENT_LEFT,600,26,Color("79e5c4"))
	draw_string(ThemeDB.fallback_font,Vector2(28,90),hint,HORIZONTAL_ALIGNMENT_LEFT,794,20,Color.WHITE)
	draw_line(Vector2(331,120),Vector2(331,510),Color("386070"),2)
	for i in range(4):
		plank(i,GOAL[i],not fixed.has(i))
		if not fixed.has(i) and not (held and chosen==i): plank(i,HOME[i],false)
	if held and chosen>=0: plank(chosen,cursor,false)
