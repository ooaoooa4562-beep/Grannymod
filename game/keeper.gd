extends CharacterBody3D

var game
var agent=NavigationAgent3D.new()
var model=preload("res://Assets/Models/Keeper.glb").instantiate()
var tree=AnimationTree.new()
var clips
var skeleton
var state="Idle"
var clip=""
var seen=Vector3.ZERO
var witness=null
var target=Vector3.ZERO
var timer=0.0
var brain=0.0
var held=0.0
var mute=0.0
var score=0.0
var trap_in=20.0
var traps=0
var previous=Vector3.ZERO
var stalled=0.0
var stride=0.0
var last_door=null
var rank=2
var absent=0.0
var action_left=0.0

func _ready():
	collision_layer=16
	collision_mask=7
	floor_snap_length=.38
	var c=CollisionShape3D.new()
	c.shape=CapsuleShape3D.new()
	c.shape.radius=.29
	c.shape.height=1.85
	c.position.y=.93
	add_child(c)
	add_child(agent)
	agent.radius=.34
	agent.height=1.84
	agent.path_desired_distance=.38
	agent.target_desired_distance=.65
	agent.path_max_distance=1.8
	add_child(model)
	model.rotation.y=PI
	skeleton=model.find_child("Skeleton3D")
	clips=model.find_child("AnimationPlayer")
	var graph=AnimationNodeBlendTree.new()
	var blend=AnimationNodeTransition.new()
	blend.xfade_time=.17
	blend.input_count=clips.get_animation_list().size()
	graph.add_node("motion",blend)
	var idx=0
	for a in clips.get_animation_list():
		var track=AnimationNodeAnimation.new()
		track.animation=a
		if a in ["Idle","Walk","Run","Up","Down","Stun"]:
			clips.get_animation(a).loop_mode=Animation.LOOP_LINEAR
		graph.add_node(a,track)
		blend.set_input_name(idx,a)
		blend.set_input_reset(idx,true)
		graph.connect_node("motion",idx,a)
		idx+=1
	graph.add_node("clock",AnimationNodeTimeScale.new())
	graph.connect_node("clock",0,"motion")
	graph.connect_node("output",0,"clock")
	model.add_child(tree)
	tree.anim_player=tree.get_path_to(clips)
	tree.tree_root=graph
	tree.active=true
	animate("Idle")

func animate(a,duration=0.0):
	if a not in ["Walk","Run"]:tree.set("parameters/clock/scale",1.0)
	if a!=clip:
		tree.set("parameters/motion/transition_request",a)
		clip=a
	action_left=duration

func begin():
	rank=game.progress.level
	absent=0.0
	visible=rank!=0
	collision_layer=16 if visible else 0
	witness=null
	mute=8 if game.progress.day>1 else 0
	timer=1
	held=0
	state="Idle"
	if mute>0: go("Patrol",Vector3(0,0,9),30)
	animate("Stand",1.4)

func face():
	return skeleton.global_transform*skeleton.get_bone_global_pose(skeleton.find_bone("Head")).origin+Vector3.UP*.13

func clear_sight(point):
	var eye=global_position+Vector3.UP*1.63
	var offset=point-eye
	return visible and mute<=0 and offset.length()<10+2.3*rank and (offset.length()<1.3 or (-global_basis.z).angle_to(offset)<deg_to_rad(46+4*rank)) and game.ray(eye,point,7).is_empty()

func go(mode,point,seconds):
	state=mode
	target=point
	timer=seconds
	agent.target_position=point

func patrol():
	score=0
	witness=null
	go("Patrol",game.house.patrol.pick_random(),35)

func noticed(f):
	if state in ["Stunned","Recover"] or not clear_sight(game.player.eye.global_position): return
	witness=f
	seen=game.player.position
	go("Search",seen,16)

func hear(at,radius,priority):
	if not visible or mute>0 or witness!=null or state in ["Stunned","Recover","Attack","Chase"]: return
	var reach=radius*(.68+.16*rank)*game.transmission(at,position)
	var dist=at.distance_to(position)
	if dist>reach or reach<=0:return
	var weight=priority*(1.1-dist/reach)
	if weight<score and timer>0: return
	score=weight
	go("Suspicious" if score<.75 else "Investigate",at,10)

func stun():
	if not visible or state in ["Stunned","Recover","Attack"]:return
	state="Stunned"
	witness=null
	timer=12-1.65*rank
	animate("Fall",.64)
	game.sound("voice",position)

func banish():
	if not visible or absent>0:return
	absent=120.0
	state="Absent"
	witness=null
	last_door=null
	velocity=Vector3.ZERO
	hide()
	collision_layer=0

func think():
	var player=game.player
	if player.hidden==null and clear_sight(player.eye.global_position):
		if state!="Chase":game.sound("voice",position)
		witness=null
		seen=player.position
		go("Chase",seen,7)
		if position.distance_to(seen)<1.38:
			state="Attack"
			animate("Attack",.56)
			game.finish("")
			return
	elif state=="Chase":
		go("Search",seen,10)
	if state=="Check":
		if timer<=0:
			if player.hidden!=null and player.hidden==witness:
				state="Attack"
				game.finish("")
			else: patrol()
		return
	if timer<=0:
		patrol()
		return
	if state in ["Idle","PlaceTrap"]:return
	if last_door!=null and position.distance_to(last_door.base.origin)>2.7 and player.position.distance_to(last_door.base.origin)>1.9 and state!="Chase":
		game.house.toggle(last_door,false)
		game.sound("door",last_door.base.origin)
		animate("Close",.88)
		last_door=null
	if not agent.is_navigation_finished():return
	if position.distance_to(target)>2.1:
		patrol()
		return
	if witness!=null and player.hidden==witness and position.distance_to(seen)<1.8:
		if game.ray(position+Vector3.UP,seen+Vector3.UP,3).is_empty():
			state="Check"
			timer=1.12
			animate(witness.d.clip,timer)
		return
	witness=null
	if state in ["Investigate","Search","Suspicious"]:
		animate("Turn" if state=="Suspicious" else "Search",1.85)
		held=1.12
		go("Search",target+Vector3(randf_range(-2,2),0,randf_range(-2,2)),timer)
	elif state=="Patrol":
		if trap_in<=0 and traps<rank*2:
			traps+=1
			trap_in=24
			state="PlaceTrap"
			timer=1.6
			animate("Place",timer)
			game.house.place_trap(position+Vector3.UP*.04)
		else:
			state="Idle"
			timer=randf_range(.8,2.5)
			animate("Look",timer)

func _physics_process(dt):
	if not game.active:return
	if absent>0:
		absent=maxf(0,absent-dt)
		if absent==0:
			# Respawn away from the player, on an existing patrol point.
			var best=Vector3(0,.05,-8)
			for point in game.house.patrol:
				if point.distance_squared_to(game.player.position)>best.distance_squared_to(game.player.position):best=point
			position=best
			begin()
			if visible:go("Patrol",best,12)
		return
	if not visible:return
	timer-=dt
	action_left-=dt
	mute-=dt
	held-=dt
	trap_in-=dt
	brain-=dt
	if state=="Stunned":
		if timer<=0:
			state="Recover"
			timer=1.1
			animate("Rise",timer)
		elif action_left<=0:animate("Stun")
		return
	if state=="Recover":
		if timer>0:return
		go("Search",position,4)
	if brain<=0:
		brain=.125
		think()
	if not game.active:return
	var dir=Vector3.ZERO
	if state not in ["Idle","Check","PlaceTrap","Attack"] and held<=0 and not agent.is_navigation_finished():
		dir=agent.get_next_path_position()-position
		dir.y=0
		dir=dir.normalized()
		if dir.length()>.1:
			rotation.y=lerp_angle(rotation.y,atan2(-dir.x,-dir.z),min(1,dt*8))
			var origin=position+Vector3.UP
			var hit=game.ray(origin,origin+dir*1.18,2)
			if hit and game.house.bodies.has(hit.collider):
				var door=game.house.bodies[hit.collider]
				if door.d.kind=="Door" and not door.open:
					if not game.progress.ready(door.d.site) or door.d.site in game.progress.EXITS:
						patrol()
					else:
						game.house.toggle(door,true)
						last_door=door
						game.sound("door",door.base.origin)
						held=.65
						animate("Open",.92)
					dir=Vector3.ZERO
	var speed=2.24+rank*.57 if state=="Chase" else 1.17+.21*rank
	velocity=dir*speed+Vector3.UP*(-.7 if is_on_floor() else velocity.y-18*dt)
	move_and_slide()
	var actual=get_real_velocity()
	if dir.length()>.1 and actual.length()<.18: stalled+=dt
	else: stalled=0
	if stalled>1.6:
		stalled=0
		patrol()
	if action_left<=0:
		var motion="Idle"
		if actual.length()>.28:
			motion="Run" if speed>2.6 else "Walk"
			if abs(actual.y)>.25:motion="Up" if actual.y>0 else "Down"
		if motion=="Walk":tree.set("parameters/clock/scale",clampf(actual.length()/1.65,.72,1.4))
		elif motion=="Run":tree.set("parameters/clock/scale",clampf(actual.length()/3.8,.72,1.4))
		animate(motion)
	stride+=actual.length()*dt
	if stride>.87:
		stride=0
		game.step(position,true,0)
