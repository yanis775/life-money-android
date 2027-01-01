extends RefCounted

var anim:AnimationPlayer
var clips:Dictionary={}
var current:=""
func actor(parent:Node3D) -> bool:
	if not ResourceLoader.exists("res://people/player.glb"): return false
	var asset:PackedScene=load("res://people/player.glb")
	var model:Node3D=asset.instantiate()
	parent.add_child(model)
	model.rotation.y=PI
	anim=model.find_child("*AnimationPlayer*",true,false) as AnimationPlayer
	if anim==null:
		for node in model.find_children("*","AnimationPlayer",true,false):anim=node
	if anim!=null:
		for key in anim.get_animation_list():
			var lower:=key.to_lower()
			var action:=""
			for category in ["idle","carry","brisk","relax","jog","run","walk"]:
				if lower.contains(category):
					action=category
					break
			if action!="":
				clips[action]=key
				anim.get_animation(key).loop_mode=Animation.LOOP_LINEAR
	if not clips.has("idle") or not clips.has("run"):
		print("CLIP_NAMES ",anim.get_animation_list() if anim else [])
		model.queue_free()
		anim=null
		return false
	print("ACTOR_OK ",clips)
	update(0,false)
	return true

func update(speed:float,carrying:bool)->void:
	var action:="idle"
	if speed>.15:
		if carrying and clips.has("carry"):action="carry"
		elif speed<1.6 and clips.has("relax"):action="relax"
		elif speed<2.6 and clips.has("brisk"):action="brisk"
		elif speed<4 and clips.has("jog"):action="jog"
		else:action="run"
	if current!=action:
		anim.play(clips[action],.16)
		current=action
	var rate:float={"carry":1.55,"jog":3.1,"relax":1.2,"brisk":2.0,"run":4.65,"idle":1.0}[action]
	anim.speed_scale=1.0 if action=="idle" else clampf(speed/rate,.65,1.42)
