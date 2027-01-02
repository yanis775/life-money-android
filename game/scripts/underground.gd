extends RefCounted

const STOPS=[Vector3(106,0,31),Vector3(-106,0,-24),Vector3(-23,0,-68),Vector3(74,0,-8),Vector3(5,0,29),Vector3(-5,0,-32)]
const NAMES=["Maison des Pins","Villa Ouest","Appartement Atlas","Appartement Rivage","Receleur","Contact • Nox"]
const BUYERS=[Vector3(37,0,20),Vector3(-47,0,73),Vector3(91,0,-64)]
const ITEMS=["Ordinateur","Appareil photo","Montre"]
const VALUE=[230,175,125]
const BASE=Vector3(420,0,0)
const EXIT=Vector3(0,0,4.35)
const SPOTS=[Vector3(-4,0,-3),Vector3(4,0,-2),Vector3(3.9,0,2.4)]
const PINK=Color("ff6199")
var g
var site:=-1
var timer:=0.0
var room:Node3D
var props:Array[Node3D]=[]
var haul:=0
var buyer:=-1
var previous_yaw:=0.0
var previous_pitch:=0.0

func setup(game)->void:
	g=game
	for i in range(STOPS.size()):
		g.town.marker(NAMES[i],STOPS[i],PINK)
		g.minimap.pins.append([STOPS[i],"underground"])
		if i>=4:g.town.resident(STOPS[i]+Vector3(.7,0,0))
	for p in BUYERS:g.town.resident(p+Vector3(.7,0,0))

func inside()->bool:
	return site>=0 and site<4

func nearby()->int:
	for i in range(STOPS.size()):
		if g._near(STOPS[i],2.35):return i
	return -1

func item()->int:
	for i in range(3):
		if props[i].visible and g._near(BASE+SPOTS[i],1.85):return i
	return -1

func action()->String:
	if inside():
		if g._near(BASE+EXIT,1.8):return "Sortir"
		var i:=item()
		return "Voler • %d €" % VALUE[i] if i>=0 else "Approche-toi"
	if site==5:return "Vendre • 320 €"
	match nearby():
		-1:return ""
		4:return "Receleur"
		5:return "Marché noir"
	return "Entrer"

func hud()->String:
	if inside():return "%d s  •  Butin %d €  •  Sortie verte" % [ceili(timer),haul]
	if site==5:return "%d s  •  Nox  •  Rejoins le client" % ceili(timer)
	return ""

func tick(dt:float)->void:
	if site<0:return
	timer-=dt
	if timer<=0 or (inside() and g.player.position.y< -1.0):finish(false)

func price()->int:
	var total:=0
	for i in range(3):total+=VALUE[i]*g.econ.loot[i]
	return total

func menu()->void:
	var list=g.modal_list
	g._title("MARCHÉ NOIR","Repères roses • Butin à revendre  %d €" % price())
	if site>=0:
		g._text(list,hud())
		g._button(list,"Reprendre",g._close_modal,true)
		g._button(list,"Abandonner et perdre le gain en cours",finish.bind(false))
		return
	if g.job_index>=0:
		g._text(list,"Termine ou annule ta mission pour accéder aux contrats.")
		return
	var here:=nearby()
	if here==4:
		for i in range(3):g._text(list,"%s × %d   •   %d €" % [ITEMS[i],g.econ.loot[i],VALUE[i]*g.econ.loot[i]])
		if price()>0:g._button(list,"Tout revendre • +%d €" % price(),sell,true)
	elif here==5 and g.econ.deal_day!=g.econ.day:
		g._text(list,"Nox, drogue fictive • 50 s pour rejoindre le client et vendre à pied. Si le temps expire, la vente est perdue.")
		g._button(list,"Accepter la vente • +320 €",start.bind(5),true)
	elif here>=0 and here<4 and g.econ.visits[here]!=g.econ.day:
		g._text(list,"Tu as 35 s pour prendre les objets et ressortir par la porte verte. Trop tard et tu perds le butin de cette visite.")
		g._button(list,"Cambrioler • "+NAMES[here],start.bind(here),true)
	g._text(list,"Une tentative par adresse et par jour. Quitter la partie annule la tentative en cours.")
	for i in [4,5,0,1,2,3]:
		var used:bool=g.econ.visits[i]==g.econ.day if i<4 else i==5 and g.econ.deal_day==g.econ.day
		var hint:String=" • demain" if used else " • jusqu’à 530 €" if i<4 else " • 320 €" if i==5 else ""
		g._button(list,"%s   •   %d m%s" % [NAMES[i],roundi(g.player.position.distance_to(STOPS[i])),hint],g._navigate.bind(STOPS[i])).disabled=used

func start(i:int)->void:
	if site>=0 or g.drive_mode or g.job_index>=0 or nearby()!=i or i<0 or i==4:return
	if i==5:
		if g.econ.deal_day==g.econ.day:return
		g.econ.deal_day=g.econ.day
		buyer=(g.econ.day-1)%BUYERS.size()
		timer=50.0
	else:
		if g.econ.visits[i]==g.econ.day:return
		g.econ.visits[i]=g.econ.day
		timer=35.0
	site=i
	g.econ.save_game()
	g._close_modal()
	if inside():
		haul=0
		previous_yaw=g.camera_yaw
		previous_pitch=g.camera_pitch
		build_room()
		g.town.rain.emitting=false
		g.has_target=false
		g.minimap.hide()
		g.car_button.hide()
		place(BASE+Vector3(0,.1,3.8),0,.22)
		g._note("Approche des objets roses. Ressors avant l’alarme.",4)
	else:
		g._zone(BUYERS[buyer],"CLIENT")
		g._note("Nox • Vente à pied dans la zone jaune.",4)
	g._refresh_hud()

func place(p:Vector3,yaw:float,pitch:float)->void:
	g.player.velocity=Vector3.ZERO
	g.player.position=p
	g.camera_yaw=yaw
	g.camera_pitch=pitch
	g.person.rotation.y=yaw
	var focus:=p+Vector3.UP*1.3
	g.camera.position=focus+Vector3(0,.35,.72).rotated(Vector3.UP,yaw)
	g.camera.look_at(focus)
	g._reset_orbit()

func interact()->void:
	if site<0:
		g._open_modal("underground")
	elif inside():
		if g._near(BASE+EXIT,1.8):
			finish(true)
			return
		var i:=item()
		if i<0:
			g._note("Approche d’un objet rose ou de la sortie verte.")
			return
		haul+=VALUE[i]
		props[i].hide()
		g._note(ITEMS[i]+" dans le sac • "+str(haul)+" € à revendre",2)
		g._refresh_hud()
	elif g._near(BUYERS[buyer],2.25):finish(true)
	else:g._note("Rejoins le client dans le cercle jaune.")

func finish(success:bool)->void:
	if site<0:return
	g._close_modal()
	var message:="Temps écoulé • Gain perdu." if timer<=0 else "Contrat abandonné."
	if inside():
		if success:
			for i in range(3):
				if not props[i].visible:g.econ.loot[i]+=1
			message="Butin de %d € • Rejoins le receleur." % haul if haul>0 else "Tu es ressorti les mains vides."
		var outside:Vector3=STOPS[site]
		room.queue_free()
		props.clear()
		g.minimap.show()
		g.car_button.show()
		site=-1
		place(outside+Vector3.UP*.25,previous_yaw,previous_pitch)
		if success and haul>0:g._target(STOPS[4])
	else:
		site=-1
		g._clear_job()
		if success:
			g.econ.cash+=320
			message="Vente de Nox • +320 €"
	timer=0
	g.econ.save_game()
	g._note(message,5)
	g._refresh_hud()

func sell()->void:
	if site>=0 or g.drive_mode or g.job_index>=0 or nearby()!=4 or price()==0:return
	var amount:=price()
	g.econ.cash+=amount
	g.econ.loot.fill(0)
	g.econ.save_game()
	g._close_modal()
	g.has_target=false
	g._note("Butin revendu • +%d €" % amount,5)
	g._refresh_hud()

func label(parent:Node3D,p:Vector3,title:String,color:Color)->void:
	var l:=Label3D.new()
	l.text=title
	l.position=p
	l.modulate=color
	l.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	l.font_size=38
	l.pixel_size=.008
	l.outline_size=9
	parent.add_child(l)

func build_room()->void:
	room=Node3D.new()
	g.add_child(room)
	room.position=BASE
	var t=g.town
	var m=t.mats
	var accent=m.teal if site%2==0 else m.brick
	t.box(room,Vector3(0,-.1,0),Vector3(10.4,.2,10.4),m.wood,true)
	t.box(room,Vector3(0,3.7,0),Vector3(10.4,.2,10.4),m.cream,true)
	for side in [-1,1]:
		t.box(room,Vector3(side*5.1,1.8,0),Vector3(.2,3.6,10.4),m.cream,true)
		t.box(room,Vector3(0,1.8,side*5.1),Vector3(10.4,3.6,.2),accent,true)
		t.box(room,Vector3(side*2.7,1.95,-4.95),Vector3(2.5,1.65,.08),m.glass)
		t.box(room,Vector3(side*2.7,1.95,-4.89),Vector3(.06,1.65,.08),m.frame)
		var light:=OmniLight3D.new()
		light.position=Vector3(side*2.5,3,0)
		light.omni_range=9
		light.light_energy=2.1
		light.light_color=Color("ffe1bb")
		room.add_child(light)
	t.box(room,Vector3(0,1.2,4.95),Vector3(1.7,2.4,.08),m.wood)
	t.box(room,EXIT,Vector3(2.4,.05,1.2),t.material(Color("27df98"),.5))
	label(room,Vector3(0,2.65,4.78),"SORTIE",Color("45ffb3"))
	t.box(room,Vector3(0,.015,0),Vector3(4,.03,3.5),accent)
	t.box(room,Vector3(-4,.32,1.8),Vector3(1.5,.64,3.4),m.fabric,true)
	t.box(room,Vector3(-4.65,.8,1.8),Vector3(.32,.68,3.4),accent)
	for z in [.6,3.0]:t.box(room,Vector3(-4,.77,z),Vector3(.7,.3,.5),m.cream)
	if site>=2:
		t.box(room,Vector3(0,.6,-3.9),Vector3(3.1,1.2,.9),m.wood,true)
		t.box(room,Vector3(0,2.03,-4.8),Vector3(2.7,1.45,.12),m.rubber)
	else:
		t.box(room,Vector3(0,.32,-3.45),Vector3(2.75,.64,2.6),m.wood,true)
		t.box(room,Vector3(0,.73,-3.45),Vector3(2.7,.22,2.55),m.frame)
		for x in [-.65,.65]:t.box(room,Vector3(x,.91,-4.2),Vector3(1,.15,.55),accent)
	for i in range(3):
		var p:Vector3=SPOTS[i]
		t.box(room,p+Vector3.UP*.43,Vector3(1.3,.86,1.18),m.wood,true)
		var obj:=Node3D.new()
		obj.position=p+Vector3.UP*.87
		room.add_child(obj)
		props.append(obj)
		label(obj,Vector3.UP*.87,ITEMS[i]+" • %d €" % VALUE[i],PINK)
		match i:
			0:
				t.box(obj,Vector3.ZERO,Vector3(.74,.055,.47),m.metal)
				t.box(obj,Vector3(0,.24,-.2),Vector3(.74,.47,.04),m.rubber)
				t.box(obj,Vector3(0,.24,-.17),Vector3(.67,.4,.02),m.glass)
			1:
				t.box(obj,Vector3.UP*.16,Vector3(.43,.32,.2),m.rubber)
				t.cylinder(obj,Vector3(0,.16,.17),.12,.19,m.metal).rotation.x=PI/2
			2:
				t.box(obj,Vector3.UP*.04,Vector3(.14,.08,.51),m.rubber)
				t.cylinder(obj,Vector3.UP*.11,.125,.07,m.lamp)
