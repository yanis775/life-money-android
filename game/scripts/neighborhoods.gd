extends RefCounted

# Client, district, street coordinates and destination.
const SITES=[
["furniture","Menuiserie Nord",-125,-92],["moving","Pins",-88,-118,-56,-119],
["delivery","Gare Nord",-40,-126,21,-103],["harvest","Verger Nord",26,-128],
["furniture","Hauts du port",89,-121],["delivery","Messagerie Est",125,-89,103,-14],
["recycle","Quai Est",128,-42],["moving","Terrasses",122,8,121,37],
["harvest","Vergers Est",128,73],["furniture","Atelier Sud-Est",124,117],
["delivery","Port Sud",80,121,15,104],["moving","Villas Sud",41,127,7,122],
["recycle","Jardin Sud",-25,124],["harvest","Verger Ouest",-77,122],
["delivery","Entrepôt Ouest",-123,118,-103,26],["furniture","Ébénisterie",-128,67],
["moving","Coteaux",-124,24,-124,-6],["recycle","Promenade",-127,-54],
["delivery","Café des Jardins",-68,18,-23,7],["delivery","Marché du Rivage",68,20,89,61],
["furniture","Atelier Rivage",24,71],["recycle","Parc du Lac",57,75],
["moving","Résidences Ouest",-67,67,-36,77],["delivery","Tour des Pins",74,-58,17,-68],
["harvest","Jardins du centre",-24,-54],["recycle","Parc Ouest",-86,-23],
["furniture","Belvédère",-69,-58],["moving","Falaise",64,-34,27,-37]]
const TITLES={"delivery":"Colis","moving":"Déménagement","furniture":"Étagère","recycle":"Collecte de déchets","harvest":"Récolte de pommes"}
const PAY={"delivery":155,"moving":235,"furniture":165,"recycle":105,"harvest":115}
func build(t) -> void:
	t.jobs[3]["drop"]=t.delivery_target
	t.jobs[4]["drop"]=Vector3(29,0,49)
	for row in SITES:
		var kind:String=row[0]
		var p:=Vector3(row[2],0,row[3])
		var job:Dictionary={"name":TITLES[kind]+" • "+row[1],"kind":kind,"reward":PAY[kind],"pos":p}
		if row.size()>4:
			job["drop"]=Vector3(row[4],0,row[5])
		t.jobs.append(job)
		if absf(p.x)>110 or absf(p.z)>110:
			var dir:=1 if p.z<0 else -1
			t.commercial(p+Vector3(0,0,-dir*6),0.0 if dir==1 else PI,row[1].to_upper(),t.mats.brick if kind=="moving" else t.mats.cream)
			t.lamp(p+Vector3(-3.8,0,0))
		if kind=="harvest" or kind=="recycle":
			for x in [-4,0,4]:
				t.tree(p+Vector3(x,0,4.7))
			t.box(t,p+Vector3(-2,.46,0),Vector3(1,.92,.79),t.mats.teal if kind=="recycle" else t.mats.wood)
			t.box(t,p+Vector3(-2,.96,0),Vector3(1.09,.1,.86),t.mats.metal)
		elif kind=="furniture":
			t.box(t,p+Vector3(-2,.43,0),Vector3(1.6,.86,.85),t.mats.wood)
			for k in range(4):
				t.box(t,p+Vector3(-2,.92+.09*k,0),Vector3(1.42,.07,.45),t.mats.cream)
		else:
			for k in range(3):
				t.box(t,p+Vector3(-1.6-.61*k,.35,0),Vector3(.58,.65,.56),t.mats.cardboard)
	for x in [-1,1]:
		for z in [-1,1]:
			for i in range(5):
				t.tree(Vector3(x*(132+i*2.7),0,z*(134+sin(i)*3)))
			for i in range(6):
				t.shrub(t,Vector3(x*(112+i*2.1),0,z*137),1.6)
