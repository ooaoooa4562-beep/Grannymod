extends SceneTree

# A staged capture of the actual Ashwick scene, not a substitute renderer.
const FPS=24
const SECONDS=52
var g
var p
var k
var cam: Camera3D
var avatar: Node3D
var actor_anim: AnimationPlayer
var stair: Transform3D
var stair_start: Vector3
var stair_direction: Vector3
var stair_length=9.0
var shot=-1
var chase_frames=0

func _initialize():call_deferred("run")

func place_player(at:Vector3, forward:Vector3):
	p.position=at
	p.velocity=Vector3.ZERO
	p.rotation.y=atan2(-forward.x,-forward.z)
	p.eye.rotation=Vector3.ZERO
	g.ui.axis=Vector2.ZERO
	g.ui.running=false

func point_camera(at:Vector3, target:Vector3):
	cam.global_position=at
	if at.distance_to(target)>.01:cam.look_at(target,Vector3.UP)

func player_camera():
	cam.global_transform=p.eye.global_transform

func follow_camera():
	var aim=p.position+Vector3.UP*1.3
	var desired=aim+p.global_basis.z*2.7+p.global_basis.x*.72+Vector3.UP*.45
	var hit=g.ray(aim,desired,3)
	if not hit.is_empty():desired=aim.lerp(hit.position,.8)
	point_camera(desired,aim-p.global_basis.z*1.5)

func prepare_avatar():
	# The first-person game has no player mesh. Reuse the game's rig as a
	# temporary clothed silhouette for behind-the-player shots only.
	avatar=load("res://Assets/Models/Keeper.glb").instantiate()
	p.add_child(avatar)
	avatar.rotation.y=PI
	avatar.scale=Vector3(.88,.94,.88)
	actor_anim=avatar.find_child("AnimationPlayer")
	for mesh in avatar.find_children("*","MeshInstance3D"):
		for i in mesh.mesh.get_surface_count():
			var source=mesh.mesh.surface_get_material(i)
			if source is StandardMaterial3D:
				var mat=source.duplicate()
				if i>1:mat.albedo_color=mat.albedo_color.lerp(Color("33465a"),.62)
				mesh.set_surface_override_material(i,mat)
	avatar.hide()

func set_actor_motion(running:bool):
	if actor_anim==null:return
	var wanted="Run" if running else "Walk"
	if actor_anim.has_animation(wanted) and actor_anim.current_animation!=wanted:
		actor_anim.get_animation(wanted).loop_mode=Animation.LOOP_LINEAR
		actor_anim.play(wanted,.15)

func start_shot(n:int):
	shot=n
	g.active=false
	g.ui.axis=Vector2.ZERO
	g.ui.running=false
	avatar.hide()
	k.mute=INF
	k.velocity=Vector3.ZERO
	match n:
		0:
			place_player(Vector3(-7.4,3.67,-9.65),Vector3.RIGHT)
			k.animate("Idle")
			print("CAPTURE bedroom")
		1:
			stair=g.house.stairs[0]
			for candidate in g.house.stairs:
				if candidate.origin.y>0:
					stair=candidate
					break
			stair_direction=Vector3(stair.basis.z.x,0,stair.basis.z.z).normalized()
			stair_length=7.0 if stair.origin.x>7 and stair.origin.y>0 else 9.0
			stair_start=stair.origin-stair_direction*(stair_length*.5+.56)+Vector3.UP*(.18-1.8)
			place_player(stair_start,stair_direction)
			g.active=true
			g.ui.axis=Vector2(0,-1)
			print("CAPTURE real staircase ",stair_start)
		2:
			place_player(Vector3(0,.05,20),Vector3.FORWARD)
			print("CAPTURE courtyard")
		3:
			k.position=Vector3(0,.05,-8)
			k.rotation.y=PI
			k.animate("Search")
			place_player(Vector3(0,.05,-5.6),Vector3.FORWARD)
			print("CAPTURE Keeper model")
		4:
			place_player(Vector3(0,.05,-7.8),Vector3.BACK)
			k.position=Vector3(0,.05,-11)
			k.rotation.y=PI
			k.state="Idle"
			k.timer=20
			k.brain=0
			k.held=0
			k.mute=0
			g.active=true
			g.ui.axis=Vector2(0,-1)
			g.ui.running=true
			avatar.show()
			set_actor_motion(true)
			print("CAPTURE actual chase")
		5:
			place_player(Vector3(-7.4,3.67,-9.65),Vector3.RIGHT)
			g.active=true
			k.mute=INF
			k.position=Vector3(0,.05,-8)
			k.go("Idle",k.position,20)
			for obj in g.loot:
				if is_instance_valid(obj) and obj.get_meta("id") not in ["Torch","Cells"]:
					p.acquire(obj)
					break
			print("CAPTURE actual held object")
		6:
			if p.held!=null:p.release(true)
			place_player(Vector3(0,.05,-5),Vector3.FORWARD)
			k.position=Vector3(0,.05,-8)
			k.rotation.y=PI
			k.animate("Run")
			print("CAPTURE final Keeper")

func run():
	g=load("res://game/Ashwick.tscn").instantiate()
	g.test_mode=true
	g.save_path="user://trailer-only.json"
	root.add_child(g)
	p=g.player
	k=g.keeper
	if not is_instance_valid(p) or not is_instance_valid(k):
		printerr("CAPTURE FAILED: missing player or Keeper")
		quit(2)
		return
	if g.ui.page in ["splash","intro_video"]:g.ui.finish_intro()
	g.settings.difficulty=2
	g.settings.quality=3
	g.settings.shadows=3
	g.settings.textures=2
	g.settings.scale=1.0
	g.settings.fps=FPS
	g.settings.music=.65
	g.begin()
	# The project uses a first-person camera. A separate camera records
	# third-person and cutaway views without changing collision physics.
	cam=Camera3D.new()
	g.add_child(cam)
	cam.fov=72
	cam.near=.06
	cam.far=76
	cam.current=true
	prepare_avatar()
	# Use the project's original soundtrack for public promotional footage.
	g.audio.songs["chase"].stream=load("res://Assets/Audio/chase.wav")
	for i in FPS:
		await process_frame
	g.ui.hide()
	for f in g.house.fixtures:
		if f.d.kind=="Door" and f.d.site=="Free":g.house.toggle(f,true,true)
	for frame in SECONDS*FPS:
		var t=float(frame)/FPS
		var n=0 if t<7 else 1 if t<15 else 2 if t<22 else 3 if t<29 else 4 if t<42 else 5 if t<47 else 6
		if shot!=n:start_shot(n)
		match n:
			0:
				p.rotation.y=-PI/2+lerpf(-.55,.65,t/7.0)
				player_camera()
			1:
				if (p.position-stair_start).dot(stair_direction)>stair_length+.7:g.ui.axis=Vector2.ZERO
				player_camera()
			2:
				p.rotation.y=lerpf(-.65,.65,(t-15)/7.0)
				player_camera()
			3:
				var offset=Vector3(lerpf(.6,.18,(t-22)/7.0),1.55,lerpf(2.2,1.35,(t-22)/7.0))
				point_camera(k.position+offset,k.position+Vector3.UP*1.35)
			4:
				if g.active and k.state=="Chase":chase_frames+=1
				if t<35:follow_camera()
				else:
					avatar.hide()
					player_camera()
			5:
				if t>45.5 and p.held!=null:p.release(true)
				player_camera()
			6:
				var offset=Vector3(.12,1.5,lerpf(2.8,1.25,(t-47)/5.0))
				point_camera(k.position+offset,k.position+Vector3.UP*1.55)
		if frame%FPS==0:print("CAPTURE progress ",frame/FPS," / ",SECONDS," seconds")
		await process_frame
	print("TRAILER_CAPTURE_COMPLETE frames=",SECONDS*FPS," chase_frames=",chase_frames)
	quit(0 if chase_frames>=FPS else 2)
