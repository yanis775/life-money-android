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

func long_trip(index:int,origin:int=5)->bool:
	return STOPS[origin].distance_to(BUYERS[index])>=90.0

const BASE=Vector3(420,0,0)
const EXIT=Vector3(0,0,6.85)
const LIMIT=6
const STOREY=3.6
const SEARCH_TIME=2.2
var SPOTS:Array[Vector3]=[]
var contents:Array[int]=[]
var searching:=-1
var elapsed:=0.0
var found:=0
var stair_x:=6.4
var supplier:=5

func used_today()->int:
	return g.econ.deals_used if g.econ.deal_day==g.econ.day else 0

func next_buyer()->int:
	return (g.econ.day-1+used_today())%BUYERS.size()

func at_exit()->bool:
	return absf(g.player.position.y)<.65 and g._near(BASE+EXIT,1.55)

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
	if (g.player.position.x-BASE.x)*signf(stair_x)>4.95:return -1
	for i in range(SPOTS.size()):
		if not props[i].visible or absf(g.player.position.y-SPOTS[i].y)>.6:continue
		if g._near(BASE+SPOTS[i],1.7):return i
	return -1

func action()->String:
	if inside():
		if at_exit():return "Sortir"
		var i:=item()
		if searching>=0:return "Fouille • %d %%" % int(100*elapsed/SEARCH_TIME)
		return "Fouiller" if i>=0 else "Approche-toi"
	if site==5:return "Vendre • 320 €"
	match nearby():
		-1:return ""
		4:return "Receleur"
		5:return "Marché noir"
	return "Entrer"

func hud()->String:
	if inside():
		var level:="Étage" if g.player.position.y>1.8 else "RDC"
		return "%d s • %s • %d/3 • %d €" % [ceili(timer),level,found,haul]
	if site==5:return "%d s  •  Nox  •  Rejoins le client" % ceili(timer)
	return ""

func tick(dt:float)->void:
	if site<0:return
	timer-=dt
	if timer<=0 or (inside() and g.player.position.y< -1.0):
		finish(false)
		return
	if searching<0:return
	var obj:=props[searching]
	var id:=contents[searching]
	if item()!=searching:
		if id>=0:obj.get_child(1).hide()
		searching=-1
		g._note("Fouille interrompue • Reste près du meuble.",1.5)
		return
	elapsed+=dt
	if elapsed>1.1 and id>=0:obj.get_child(1).show()
	if elapsed<SEARCH_TIME:return
	searching=-1
	obj.hide()
	if id<0:
		g._note("Meuble vide",1.3)
	else:
		found+=1
		haul+=VALUE[loot_id(id)]
		g._note(ITEMS[loot_id(id)]+" • +%d € à revendre" % VALUE[loot_id(id)],1.8)
	if found==3:g._note("Sac complet • Ressors par la porte verte au RDC.",3)
	g._refresh_hud()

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
	if here in [4,5] and not g.drive_mode and used_today()<LIMIT:
		var next:=next_buyer()
		var terms:="100 s • voiture de prêt" if long_trip(next,here) else "75 s • à pied"
		g._text(list,"Nox • %d m • %s. Termine à pied dans le cercle jaune." % [roundi(STOPS[here].distance_to(BUYERS[next])),terms])
		g._button(list,"Vente %d/6 • +320 €" % (used_today()+1),start.bind(5),true)
	elif housing(here) and g.econ.visits[here]!=g.econ.day and not g.drive_mode:
		g._text(list,"Tu as %d s pour fouiller 6 meubles et ressortir. Un objet au RDC, deux à l’étage. Reste près du meuble pendant la fouille." % (35+5*g.econ.alarm_level))
		g._button(list,"Cambrioler • "+NAMES[here]+(" • RARE" if here==g.econ.tip_id else ""),start.bind(here),true)
	if housing(g.econ.tip_id):
		var tip:int=g.econ.tip_id
		g._button(list,"★ "+NAMES[tip]+" • jusqu’à 2 900 € • GPS",g._navigate.bind(STOPS[tip]),true)
	g._text(list,"Ventes restantes • %d/6 chez le receleur ou Nox. Une visite par logement et par jour. Quitter annule la tentative." % (LIMIT-used_today()))
	var homes:Array=[]
	for i in range(STOPS.size()):
		if housing(i):homes.append(i)
	homes.sort_custom(func(a,b):return g.player.position.distance_squared_to(STOPS[a])<g.player.position.distance_squared_to(STOPS[b]))
	var options:=[4,5,2,3]
	for id in homes.slice(0,7):
		if not options.has(id):options.append(id)
	for i in options:
		var used:bool=g.econ.visits[i]==g.econ.day if housing(i) else i==5 and used_today()>=LIMIT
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
	if site>=0 or g.drive_mode or g.job_index>=0 or i<0 or i==4:return
	if i!=5 and nearby()!=i:return
	rare=false
	if i==5:
		supplier=nearby()
		if supplier not in [4,5] or used_today()>=LIMIT:return
		buyer=next_buyer()
		g.econ.deals_used=used_today()+1
		g.econ.deal_day=g.econ.day
		duration=100.0 if long_trip(buyer,supplier) else 75.0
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
		found=0
		searching=-1
		previous_yaw=g.camera_yaw
		previous_pitch=g.camera_pitch
		build_room()
		g.town.rain.emitting=false
		g.town.optics.mist.hide()
		g.has_target=false
		g.minimap.hide()
		g.car_button.hide()
		place(BASE+Vector3(0,.1,5.75),0,.22)
		g._note("Fouille les meubles • 1 objet en bas et 2 en haut. Sortie verte au RDC.",4)
	else:
		g._zone(BUYERS[buyer],"CLIENT")
		if long_trip(buyer,supplier):
			loan=g.town.car_model(Color("ffb348"),LOAN_MODEL)
			g.add_child(loan)
			loan.position=Vector3(-2,.1,-32) if supplier==5 else Vector3(2,.1,29)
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
		if at_exit():
			finish(true)
			return
		if searching>=0:return
		searching=item()
		elapsed=0.0
		if searching<0:g._note("Cherche un meuble marqué ou la sortie verte.",2)
		g._refresh_hud()
	elif g._near(BUYERS[buyer],2.25):finish(true)
	else:g._note("Rejoins le client dans le cercle jaune.")

func finish(success:bool)->void:
	if site<0:return
	g._close_modal()
	var message:="Temps écoulé • Gain perdu." if timer<=0 else "Contrat abandonné."
	if inside():
		if success:
			for i in range(contents.size()):
				if contents[i]>=0 and not props[i].visible:g.econ.loot[loot_id(contents[i])]+=1
			message="Butin de %d € • Rejoins le receleur." % haul if haul>0 else "Tu es ressorti les mains vides."
		var outside:Vector3=STOPS[site]
		room.queue_free()
		props.clear()
		searching=-1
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

# The steps are visual. A continuous collider follows their slope for the capsule.
func staircase(side:float)->void:
	var t=g.town
	stair_x=side*6.4
	var slope:=StaticBody3D.new()
	room.add_child(slope)
	slope.rotation.x=atan(.5)
	slope.position=Vector3(stair_x,1.8,0)-slope.transform.basis.y*.10
	var collider:=CollisionShape3D.new()
	var shape:=BoxShape3D.new()
	shape.size=Vector3(2.8,.2,Vector2(7.2,STOREY).length())
	collider.shape=shape
	slope.add_child(collider)
	for step in range(20):
		var h:float=(step+.5)*.18
		t.box(room,Vector3(stair_x,h-.09,3.42-step*.36),Vector3(2.8,.18,.36),t.mats.wood)
		t.box(room,Vector3(stair_x,h,3.58-step*.36),Vector3(2.8,.015,.035),t.mats.lamp)
	t.box(room,Vector3(5.0*side,3.6,0),Vector3(.17,7.2,7.25),t.mats.cream,true)
	t.box(room,Vector3(stair_x,4.12,3.66),Vector3(2.8,1.04,.14),t.mats.wood,true)
	t.box(room,Vector3(stair_x,1.75,-3.65),Vector3(2.8,3.5,.14),t.mats.wood,true)
	label(room,Vector3(stair_x,2.38,3.8),"ÉTAGE ↑",Color("ffdb65"))
	label(room,Vector3(stair_x,5.94,-3.8),"↓ RDC",Color("ffdb65"))

func build_room()->void:
	room=Node3D.new()
	g.add_child(room)
	room.position=BASE
	var t=g.town
	var m=t.mats
	var accent=m.teal if site%2==0 else m.brick
	var side:=1.0 if site%2==0 else -1.0
	var rng:=RandomNumberGenerator.new()
	rng.seed=(site+1)*457+g.econ.day*103
	t.box(room,Vector3(0,-.1,0),Vector3(15.6,.2,15.6),m.wood,true)
	t.box(room,Vector3(0,7.3,0),Vector3(15.6,.2,15.6),m.cream,true)
	t.box(room,Vector3(-1.4*side,3.5,0),Vector3(12.8,.2,15.6),m.wood,true)
	for sign_side in [-1,1]:
		t.box(room,Vector3(sign_side*7.9,3.6,0),Vector3(.2,7.2,15.8),m.cream,true)
		t.box(room,Vector3(0,3.6,sign_side*7.9),Vector3(15.8,7.2,.2),accent,true)
		t.box(room,Vector3(6.4*side,3.5,sign_side*5.7),Vector3(2.8,.2,4.2),m.wood,true)
	staircase(side)
	t.box(room,Vector3(0,1.23,7.73),Vector3(1.7,2.46,.1),m.wood)
	t.box(room,EXIT,Vector3(2.4,.05,1.65),t.material(Color("27df98"),.5))
	label(room,Vector3(0,2.67,7.5),"SORTIE",Color("45ffb3"))
	SPOTS.clear()
	contents.clear()
	var downstairs:=rng.randi_range(0,2)
	var empty:=rng.randi_range(0,2)
	var ids:Array[int]=[0,1,2]
	ids.shuffle()
	for floor_id in range(2):
		var y:float=STOREY*floor_id
		# Two side rooms have independent doors. The hall joins both stair landings.
		var gap:=rng.randf_range(2.3,4.9)
		for zside in [-1,1]:
			var edge:=gap-1.12
			var far_edge:=gap+1.12
			t.box(room,Vector3(-2*side,y+1.7,zside*(7.8+far_edge)*.5),Vector3(.16,3.4,7.8-far_edge),m.cream,true)
			t.box(room,Vector3(-2*side,y+1.7,zside*edge*.5),Vector3(.16,3.4,edge),m.cream,true)
			t.box(room,Vector3(-2*side,y+3.0,zside*gap),Vector3(.19,.8,2.24),m.wood,true)
			t.box(room,Vector3(-5*side,y+1.86,zside*7.72),Vector3(3,1.6,.08),m.glass)
			t.box(room,Vector3(-5*side,y+1.86,zside*7.65),Vector3(.07,1.62,.06),m.frame)
			# Window trim, pelmet, folded curtains and foot moulding.
			t.box(room,Vector3(-5*side,y+.99,zside*7.58),Vector3(3.38,.085,.38),m.wood)
			t.box(room,Vector3(-5*side,y+2.86,zside*7.56),Vector3(3.96,.07,.07),m.metal)
			for curtain_side in [-1,1]:
				for fold in range(4):
					t.box(room,Vector3((-5+curtain_side*(1.46+.12*fold))*side,y+1.72,zside*(7.51+.055*(fold%2))),Vector3(.137,2.21,.085),m.fabric)
			t.box(room,Vector3(-4.9*side,y+.08,zside*7.74),Vector3(5.75,.16,.07),m.frame)
			t.box(room,Vector3(-4.9*side,y+.016,zside*3.7),Vector3(3,.03,3.3),accent)
			var light:=OmniLight3D.new()
			light.position=Vector3(-3.1*side,y+2.9,zside*3.8)
			light.omni_range=9
			light.light_energy=1.65
			light.light_color=Color("ffe1bb")
			room.add_child(light)
			var z:float=zside*rng.randf_range(1.55,6.45)
			SPOTS.append(Vector3(-7*side,y,z))
			var bed:bool=(site+floor_id+(1 if zside>0 else 0))%2==0
			var bz:float=zside*(6.35 if bed else 1.05)
			t.box(room,Vector3(-4.33*side,y+.31,bz),Vector3(2.45,.62,2.25 if bed else 1.05),m.wood,true)
			t.box(room,Vector3(-4.33*side,y+.72,bz),Vector3(2.4,.21,2.18 if bed else 1.0),m.fabric)
			t.box(room,Vector3(-4.33*side,y+.94,bz+zside*(.8 if bed else -.42)),Vector3(1.8,.21 if bed else .67,.38),m.frame if bed else accent)
		t.box(room,Vector3(-4.9*side,y+1.7,0),Vector3(5.8,3.4,.17),accent,true)
		t.box(room,Vector3(1.5*side,y+.02,0),Vector3(4.5,.04,5.8),accent)
		var hall:=OmniLight3D.new()
		t.cylinder(room,Vector3(2*side,y+3.26,0),.06,.32,m.metal)
		t.cylinder(room,Vector3(2*side,y+3.09,0),.41,.15,m.lamp)
		t.box(room,Vector3(0,y+.09,-7.72),Vector3(9.8,.18,.12),m.wood)
		hall.position=Vector3(3*side,y+3,0)
		hall.omni_range=10
		hall.light_energy=2
		room.add_child(hall)
		SPOTS.append(Vector3(4.25*side,y,rng.randf_range(-2.2,2.2)))
		for slot in range(3):
			var occupied:bool=slot==downstairs if floor_id==0 else slot!=empty
			contents.append(ids.pop_back() if occupied else -1)
	for index in range(SPOTS.size()):
		var p:Vector3=SPOTS[index]
		t.box(room,p+Vector3.UP*.43,Vector3(1.08,.86,1.32),m.wood,true)
		for drawer in range(3):
			t.box(room,p+Vector3(0,.16+.26*drawer,0),Vector3(1.13,.052,.44),m.metal)
		var marker:=Node3D.new()
		marker.position=p+Vector3.UP*.87
		room.add_child(marker)
		props.append(marker)
		label(marker,Vector3.UP*.96,"FOUILLER",Color("ffce45") if rare else PINK)
		var i:=contents[index]
		if i<0:continue
		var obj:=Node3D.new()
		marker.add_child(obj)
		obj.hide()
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
