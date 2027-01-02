extends RefCounted

var STOPS:Array=[Vector3(106,0,31),Vector3(-106,0,-24),Vector3(-23,0,-68),Vector3(74,0,-8),Vector3(5,0,29),Vector3(-5,0,-32)]
var NAMES:Array=["Maison des Pins","Villa Ouest","Appartement Atlas","Appartement Rivage","Receleur","Contact • Nox"]
const BUYERS=[Vector3(37,0,20),Vector3(-47,0,73),Vector3(91,0,-64)]
const ITEMS=["Ordinateur","Appareil photo","Montre","Tableau de maître","Diamant bleu","Montre en or"]
const VALUE=[230,175,125,1250,950,700]
const COST=[350,750,1400,2400,4000]
const LOAN_MODEL=2
var loan:Node3D
var duration:=35.0
var rare:=false

func housing(i:int)->bool:
	return i>=0 and i<STOPS.size() and i!=4 and i!=5

func loot_id(i:int)->int:
	return i+3 if rare else i

func long_trip(index:int)->bool:
	return STOPS[5].distance_to(BUYERS[index])>=90.0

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
	# Keep the four original save slots and the two contacts at indices 4 and 5.
	for door in g.town.residences:
		if door.distance_to(STOPS[0])<1.0 or door.distance_to(STOPS[1])<1.0:continue
		STOPS.append(door)
		NAMES.append("Maison %03d" % (STOPS.size()-5))
		g.minimap.pins.append([door,"residence"])
	g.econ.visits.resize(STOPS.size())
	if not housing(g.econ.tip_id):g.econ.tip_id=-1
	for p in BUYERS:g.town.resident(p+Vector3(.7,0,0))

func inside()->bool:
	return housing(site)

func nearby()->int:
	var best:=-1
	var radius:=2.35
	for i in range(STOPS.size()):
		var d:float=g.player.position.distance_to(STOPS[i])
		if d<radius:
			best=i
			radius=d
	return best

func item()->int:
	for i in range(3):
		if props[i].visible and g._near(BASE+SPOTS[i],1.85):return i
	return -1

func action()->String:
	if inside():
		if g._near(BASE+EXIT,1.8):return "Sortir"
		var i:=item()
		return "Voler • %d €" % VALUE[loot_id(i)] if i>=0 else "Approche-toi"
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
	for i in range(VALUE.size()):total+=VALUE[i]*g.econ.loot[i]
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
	if here==4 and not g.drive_mode:
		for i in range(VALUE.size()):
			if g.econ.loot[i]>0:g._text(list,"%s × %d   •   %d €" % [ITEMS[i],g.econ.loot[i],VALUE[i]*g.econ.loot[i]])
		if price()>0:g._button(list,"Tout revendre • +%d €" % price(),sell,true)
		var level:int=g.econ.alarm_level
		g._text(list,"Alarme • Palier %d/5 • %d secondes dans chaque logement" % [level,35+5*level])
		if level<COST.size():
			g._button(list,"Gagner 5 s à vie • %d €" % COST[level],upgrade).disabled=g.econ.cash<COST[level]
		if g.econ.tip_id<0:
			if g.econ.day>=g.econ.tip_day+2:g._button(list,"Demander une adresse rare • jusqu’à 2 900 €",request_tip,true)
			else:g._text(list,"Prochain indice le jour %d." % (g.econ.tip_day+2))
	elif here==5 and g.econ.deal_day!=g.econ.day and not g.drive_mode:
		var next:int=(g.econ.day-1)%BUYERS.size()
		var terms:="100 s • voiture de prêt incluse" if long_trip(next) else "75 s • à pied"
		g._text(list,"Nox • %d m • %s. Termine à pied dans le cercle jaune." % [roundi(STOPS[5].distance_to(BUYERS[next])),terms])
		g._button(list,"Accepter la vente • +320 €",start.bind(5),true)
	elif housing(here) and g.econ.visits[here]!=g.econ.day and not g.drive_mode:
		g._text(list,"Tu as %d s pour prendre les objets et ressortir. Après l’alarme, le butin de cette visite est perdu." % (35+5*g.econ.alarm_level))
		g._button(list,"Cambrioler • "+NAMES[here]+(" • RARE" if here==g.econ.tip_id else ""),start.bind(here),true)
	if housing(g.econ.tip_id):
		var tip:int=g.econ.tip_id
		g._button(list,"★ "+NAMES[tip]+" • jusqu’à 2 900 € • GPS",g._navigate.bind(STOPS[tip]),true)
	g._text(list,"Une visite par logement et une vente par jour. Toutes les maisons sauf la tienne sont accessibles à pied. Quitter annule la tentative.")
	var homes:Array=[]
	for i in range(STOPS.size()):
		if housing(i):homes.append(i)
	homes.sort_custom(func(a,b):return g.player.position.distance_squared_to(STOPS[a])<g.player.position.distance_squared_to(STOPS[b]))
	var options:=[4,5,2,3]
	for id in homes.slice(0,7):
		if not options.has(id):options.append(id)
	for i in options:
		var used:bool=g.econ.visits[i]==g.econ.day if housing(i) else i==5 and g.econ.deal_day==g.econ.day
		var hint:String=" • demain" if used else " • 320 €" if i==5 else " • 2 900 €" if g.econ.tip_id==i else " • 530 €" if housing(i) else ""
		g._button(list,"%s   •   %d m%s" % [NAMES[i],roundi(g.player.position.distance_to(STOPS[i])),hint],g._navigate.bind(STOPS[i])).disabled=used

func at_fence()->bool:
	return site<0 and g.job_index<0 and not g.drive_mode and nearby()==4

func upgrade()->void:
	if not at_fence():return
	var level:int=g.econ.alarm_level
	if level>=COST.size() or not g.econ.pay(COST[level]):return
	g.econ.alarm_level+=1
	g.econ.save_game()
	g._note("Alarme • +5 secondes permanentes")
	g._open_modal("underground")

func request_tip()->void:
	if not at_fence() or g.econ.tip_id>=0 or g.econ.day<g.econ.tip_day+2:return
	var candidates:Array[int]=[]
	for i in range(STOPS.size()):
		if housing(i) and i not in [2,3] and g.econ.visits[i]!=g.econ.day:candidates.append(i)
	if candidates.is_empty():
		g._note("Plus de maison disponible aujourd’hui.")
		g._open_modal("underground")
		return
	g.econ.tip_id=candidates.pick_random()
	g.econ.tip_day=g.econ.day
	g.econ.save_game()
	g._navigate(STOPS[g.econ.tip_id])
	g._note("Adresse rare • "+NAMES[g.econ.tip_id]+" • jusqu’à 2 900 €",6)

func start(i:int)->void:
	if site>=0 or g.drive_mode or g.job_index>=0 or nearby()!=i or i<0 or i==4:return
	rare=false
	if i==5:
		if g.econ.deal_day==g.econ.day:return
		g.econ.deal_day=g.econ.day
		buyer=(g.econ.day-1)%BUYERS.size()
		duration=100.0 if long_trip(buyer) else 75.0
	else:
		if g.econ.visits[i]==g.econ.day:return
		g.econ.visits[i]=g.econ.day
		duration=35.0+5*g.econ.alarm_level
		rare=g.econ.tip_id==i
		if rare:g.econ.tip_id=-1
	timer=duration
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
		g._note("Contrat rare • Cherche les objets dorés." if rare else "Approche des objets roses. Ressors avant l’alarme.",4)
	else:
		g._zone(BUYERS[buyer],"CLIENT")
		if long_trip(buyer):
			loan=g.town.car_model(Color("ffb348"),LOAN_MODEL)
			g.add_child(loan)
			loan.position=Vector3(-2,.1,-32)
			g._note("Voiture orange à côté du contact • Descends pour vendre.",6)
		else:g._note("Nox • Vente à pied dans la zone jaune.",4)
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
		haul+=VALUE[loot_id(i)]
		props[i].hide()
		g._note(ITEMS[loot_id(i)]+" dans le sac • "+str(haul)+" € à revendre",2)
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
				if not props[i].visible:g.econ.loot[loot_id(i)]+=1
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
		if is_instance_valid(loan):
			if g.drive_mode:leave_loan(true)
			loan.queue_free()
			loan=null
		site=-1
		g._clear_job()
		if success:
			g.econ.cash+=320
			message="Vente de Nox • +320 €"
	timer=0
	g.econ.save_game()
	g._note(message,5)
	g._refresh_hud()

func toggle_loan()->void:
	if site!=5 or not is_instance_valid(loan):
		g._note("Contrat à pied • Téléphone pour abandonner.")
		return
	if g.drive_mode:
		if g.vehicle_speed>2.0:
			g._note("Arrête la voiture avant de descendre.")
			return
		leave_loan(false)
	elif g._near(loan.position,5.6):
		g.player.position=loan.position+Vector3.UP*.15
		g.player.velocity=Vector3.ZERO
		loan.reparent(g.player,false)
		loan.position=Vector3.ZERO
		g.car_visual=loan
		g.person.hide()
		g.drive_mode=true
		g._add_headlights()
		g.driving_collision.shape.size=Vector3(1.7,1.05,3.47)
		g.driving_collision.rotation.y=loan.rotation.y
		g.walking_collision.set_deferred("disabled",true)
		g.driving_collision.set_deferred("disabled",false)
	else:g._note("Rejoins la voiture orange indiquée en blanc.")
	g._refresh_hud()

func leave_loan(recalled:bool)->void:
	var angle:=loan.rotation.y
	loan.reparent(g,true)
	for lamp in g.driving_lights:lamp.queue_free()
	g.driving_lights.clear()
	g.car_visual=null
	g.drive_mode=false
	g.vehicle_speed=0.0
	g.walking_collision.set_deferred("disabled",false)
	g.driving_collision.set_deferred("disabled",true)
	g.person.rotation.y=angle
	g.person.show()
	g.player.velocity=Vector3.ZERO
	if not recalled:
		var offset:=Vector3(1.65,0,0).rotated(Vector3.UP,angle)
		for side in [1,-1]:
			if not g.player.test_move(g.player.global_transform,offset*side):
				g.player.position+=offset*side
				break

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
		label(obj,Vector3.UP*.87,ITEMS[loot_id(i)]+" • %d €" % VALUE[loot_id(i)],Color("ffce45") if rare else PINK)
		if rare:
			var gold=t.material(Color("ffbb39"),.19,.76)
			match i:
				0:
					t.box(obj,Vector3.UP*.39,Vector3(1,.78,.08),gold)
					t.box(obj,Vector3(0,.39,.05),Vector3(.88,.66,.03),m.teal)
					t.sphere(obj,Vector3(.16,.51,.08),Vector3(.25,.25,.04),m.lamp)
				1:
					t.cylinder(obj,Vector3.UP*.06,.3,.12,gold)
					var gem:=MeshInstance3D.new()
					gem.mesh=PrismMesh.new()
					gem.scale=Vector3(.48,.45,.42)
					gem.position.y=.35
					gem.material_override=t.material(Color("43daff"),.12,.46)
					obj.add_child(gem)
				2:
					t.box(obj,Vector3.UP*.04,Vector3(.17,.08,.54),gold)
					t.cylinder(obj,Vector3.UP*.11,.15,.07,gold)
					t.cylinder(obj,Vector3.UP*.15,.12,.02,m.rubber)
			continue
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
