extends Control
signal select_point(p:Vector3)
var player_pos:=Vector3.ZERO
var objective:=Vector3.ZERO
var objective_visible:=false
var vehicle_markers:Array[Vector3]=[]
var buildings:Array[Rect2]=[]
var trees:Array=[]
var pins:Array=[]
var yaw:=0.0
var expanded:=false
var zone:=""
var radius:=2.25
const COLORS={"underground":"ff6199","delivery":"ffb134","moving":"f58450","wash":"46e1ff","furniture":"ca98ff","lawn":"c6ff66","harvest":"c6ff66","recycle":"c6ff66","service":"7de5fc"}
func setup(t,garages) -> void:
	clip_contents=true
	mouse_filter=Control.MOUSE_FILTER_STOP
	trees=t.get_meta("tree_points",[])
	for node in t.find_children("*","CollisionShape3D",true,false):
		if not node.shape is BoxShape3D: continue
		var dims:Vector3=node.shape.size
		if dims.y<1.6 or dims.length()>70: continue
		var bounds:AABB=node.global_transform*AABB(-dims*.5,dims)
		buildings.append(Rect2(bounds.position.x,bounds.position.z,bounds.size.x,bounds.size.z))
	for j in t.jobs: pins.append([j.pos,j.kind])
	for p in garages: pins.append([p,"service"])
	for p in [t.estate_position,t.home_position]: pins.append([p,"service"])

func project_pos(p:Vector3)->Vector2:
	return project(Vector2(p.x,p.z))
func project(p:Vector2)->Vector2:
	return size*.5+(p-(Vector2.ZERO if expanded else Vector2(player_pos.x,player_pos.z)))*zoom()
func zoom()->float:
	return size.x/(310.0 if expanded else 91.0)
func area(r:Rect2,c:Color)->void:
	var rect:=Rect2(project(r.position),r.size*zoom())
	if rect.intersects(Rect2(Vector2.ZERO,size)): draw_rect(rect,c)
func _gui_input(event:InputEvent)->void:
	if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and event.pressed:
		accept_event()
		if expanded:
			var nearest:=17.0
			var idx:=-1
			for i in range(pins.size()):
				var d:=project_pos(pins[i][0]).distance_to(event.position)
				if d<nearest:
					nearest=d
					idx=i
			if idx>=0: select_point.emit(pins[idx][0])
		expanded=not expanded
		size=Vector2(490,490) if expanded else Vector2(220,220)
		position=Vector2(395,102) if expanded else Vector2(22,195)
		queue_redraw()

func _draw()->void:
	draw_rect(Rect2(Vector2.ZERO,size),Color("18363c"))
	area(Rect2(-148,-148,296,296),Color("749652"))
	for p in [Vector2(73,73),Vector2(-72,-25)]:
		area(Rect2(p-Vector2(16,15),Vector2(32,30)),Color("499557"))
	area(Rect2(67,69,12,8),Color("329ed2"))
	for road in [-96,-42,0,42,96]:
		for width in [12,8]:
			var color:=Color("d4cbb5") if width==12 else Color("506071")
			area(Rect2(-146,road-width*.5,292,width),color)
			area(Rect2(road-width*.5,-146,width,292),color)
	for r in buildings:
		area(Rect2(r.position+Vector2(.7,.9),r.size),Color("53635a"))
		area(r,Color("eed2ac") if r.size.x<10 else Color("d19377"))
	for p in trees:
		var loc:=project_pos(p)
		if Rect2(Vector2.ZERO,size).has_point(loc):
			draw_circle(loc,zoom()*1.75,Color("306841"))
			draw_circle(loc-Vector2(.55,.55),zoom()*1.26,Color("529451"))
	for pin in pins:
		var pt:=project_pos(pin[0])
		if pin[1]=="residence":
			draw_circle(pt,3.8 if expanded else 2.8,Color("ff6199"))
			continue
		draw_circle(pt,7,Color("172831"))
		draw_circle(pt,5,Color(COLORS[pin[1]]))
		if pin[1]=="service": draw_rect(Rect2(pt-Vector2(2,2),Vector2(4,4)),Color("133656"))
	for v in vehicle_markers: draw_circle(project_pos(v),4,Color.WHITE)
	var origin:=project_pos(player_pos)
	if objective_visible:
		var dest:=project_pos(objective)
		var vec:=dest-size*.5
		var limit:=size.x*.5-13
		var spot:=size*.5+vec*minf(1,limit/maxf(1,maxf(absf(vec.x),absf(vec.y))))
		var hue:=Color("40ffbc") if zone=="DÉPÔT" else Color("ffed64")
		draw_line(origin,spot,Color("1a393f"),4,true)
		draw_line(origin,spot,hue,2,true)
		var rad:=maxf(8,radius*zoom())
		draw_circle(spot,rad,Color(hue,.45))
		draw_arc(spot,rad+2,0,TAU,32,Color("143336"),4,true)
		draw_arc(spot,rad+2,0,TAU,32,hue,2,true)
		if zone!="":
			var anchor:=Vector2(clampf(spot.x-32,3,size.x-81),clampf(spot.y-16,24,size.y-5))
			draw_rect(Rect2(anchor-Vector2(0,16),Vector2(78,20)),Color("13303a"))
			draw_string(ThemeDB.fallback_font,anchor,zone,HORIZONTAL_ALIGNMENT_CENTER,78,13,hue)
	draw_circle(origin,8,Color("112736"))
	draw_colored_polygon(PackedVector2Array([origin+Vector2(0,-10).rotated(-yaw),origin+Vector2(6,5).rotated(-yaw),origin+Vector2(-6,5).rotated(-yaw)]),Color.WHITE)
	draw_rect(Rect2(Vector2.ONE,size-Vector2(2,2)),Color("d2eadf"),false,2)
	draw_string(ThemeDB.fallback_font,Vector2(7,18),"N",HORIZONTAL_ALIGNMENT_LEFT,20,15,Color.WHITE)
	if expanded:
		draw_rect(Rect2(2,459,486,29),Color("102c35"))
		draw_string(ThemeDB.fallback_font,Vector2(6,479),"Touche un point pour le GPS ou le fond pour réduire",HORIZONTAL_ALIGNMENT_CENTER,478,16,Color.WHITE)
