extends CharacterBody3D

var game
var eye=Camera3D.new()
var aim=RayCast3D.new()
var light=SpotLight3D.new()
var capsule=CollisionShape3D.new()
var held=null
var hidden=null
var crouch=false
var slow=0.0
var stride=0.0
var prompt=""
var hide_offset=Vector3.ZERO
var entering=0.0
var leaving=false

func _ready():
	collision_layer=8
	collision_mask=1|2|16
	floor_snap_length=.33
	capsule.shape=CapsuleShape3D.new()
	capsule.shape.radius=.29
	add_child(capsule)
	add_child(eye)
	eye.current=true
	eye.fov=76
	eye.near=.035
	eye.far=76
	eye.add_child(aim)
	aim.enabled=true
	aim.target_position=Vector3.FORWARD*2.65
	aim.collision_mask=7
	eye.add_child(light)
	light.spot_range=14
	light.spot_angle=28
	light.light_energy=2.4
	light.visible=false
	respawn()

func respawn():
	position=Vector3(-7.4,3.67,-9.65)
	rotation.y=-PI/2
	eye.transform=Transform3D(Basis.IDENTITY,Vector3.UP*1.59)
	hidden=null
	entering=0
	leaving=false
	velocity=Vector3.ZERO
	slow=0.0
	stride=0.0
	duck(false)

func duck(value):
	crouch=value
	capsule.shape.height=1.03 if crouch else 1.76
	capsule.position.y=capsule.shape.height*.5

func hide_in(f):
	game.keeper.noticed(f)
	hidden=f
	entering=0
	leaving=false
	hide_offset=f.base*game.house.vec(f.d.eye)-position
	game.sound("rustle",position,3)

func acquire(obj):
	if held!=null:return
	if obj.has_meta("sealed"):
		if not game.test_mode:return
		obj.remove_meta("sealed")
		obj.show()
	var id=obj.get_meta("id")
	game.sound("click",position,1)
	if id in ["Cells","Torch"]:
		game.progress.installed[id]=true
		obj.queue_free()
		light.visible=game.progress.installed.has("Cells") and game.progress.installed.has("Torch")
		game.save()
		game.hint(game.word(id))
		return
	held=obj
	held.freeze=true
	held.collision_layer=0
	held.collision_mask=0
	held.reparent(eye)
	held.transform=Transform3D(Basis.from_euler(Vector3(.34,-.58,.12)),Vector3(.24,-.19,-.54))
	if id in ["Note","SafeCode"]:game.hint(game.progress.code("Front" if id=="Note" else "Safe"))

func release(toss,place=false):
	if held==null or hidden!=null:return
	var forward=-eye.global_basis.z
	var origin=eye.global_position
	var point=origin+forward*.54
	if place:
		if not aim.is_colliding() or aim.get_collision_normal().y<.65:return
		point=aim.get_collision_point()+Vector3.UP*.2
	elif game.ray(origin,origin+forward*.8,3):
		point=origin
	held.reparent(game.house)
	held.global_transform=Transform3D(Basis.IDENTITY,point)
	held.collision_layer=4
	held.collision_mask=23
	held.freeze=false
	held.sleeping=false
	held.angular_velocity=Vector3.ZERO
	held.linear_velocity=forward*7.9 if toss else Vector3.ZERO
	held=null

func action(verb):
	if not game.active:return
	if game.car_stage!=0:
		game.car_action(verb)
		return
	if hidden!=null:
		if verb=="Use":
			leaving=true
			game.sound("rustle",position,3)
		return
	match verb:
		"Fire":game.loot_upgrade.fire()
		"Crouch":
			if not crouch or not game.ray(position+Vector3.UP,position+Vector3.UP*1.78,7):duck(not crouch)
		"Throw":release(true)
		"Place":release(false,true)
		"Use":
			aim.force_raycast_update()
			var obj=aim.get_collider()
			if not obj:return
			if game.house.bodies.has(obj):game.use(game.house.bodies[obj])
			elif obj.has_meta("id"):acquire(obj)
			elif obj is RigidBody3D:obj.apply_central_impulse(-eye.global_basis.z*15)

func _physics_process(dt):
	if not game.active:return
	if game.car_stage!=0:
		velocity=Vector3.ZERO
		prompt=game.word("Start engine" if game.car_stage==1 else "Drive out" if game.shutter_clear() else "Open garage shutter")
		return
	var ui=game.ui
	var look=ui.look*game.settings.sensitivity*.003
	ui.look=Vector2.ZERO
	rotate_y(-look.x)
	eye.rotation.x=clampf(eye.rotation.x-look.y,-1.45,1.45)
	if hidden!=null:
		prompt=game.word("Leave")
		entering=move_toward(entering,0 if leaving else 1,dt*2.4)
		eye.global_position=position+(Vector3.UP*(.87 if crouch else 1.59)).lerp(hide_offset,smoothstep(0,1,entering))
		if leaving and entering==0:hidden=null
		return
	var obj=aim.get_collider()
	prompt=""
	if obj and game.house.bodies.has(obj):prompt=game.label(game.house.bodies[obj])
	elif obj and obj.has_meta("id"):prompt=game.word(obj.get_meta("id"))
	elif obj is RigidBody3D:prompt=game.word("Push")
	var stick=ui.axis+Vector2(int(Input.is_key_pressed(KEY_D))-int(Input.is_key_pressed(KEY_A)),int(Input.is_key_pressed(KEY_S))-int(Input.is_key_pressed(KEY_W)))
	var running=ui.running or Input.is_key_pressed(KEY_SHIFT)
	slow-=dt
	var speed=.46 if slow>0 else 1.25 if crouch else 4.45 if running else 2.4
	var v=basis*Vector3(stick.x,0,stick.y).limit_length()*speed
	velocity=Vector3(v.x,-.6 if is_on_floor() else velocity.y-21*dt,v.z)
	move_and_slide()
	if position.y < -5.8:respawn()
	if is_on_floor():stride+=get_real_velocity().length()*dt
	if stride>1.65:
		stride=0
		game.step(position,false,1 if crouch else 14 if running else 4)
	eye.position=eye.position.lerp(Vector3.UP*((.87 if crouch else 1.59)+.022*sin(stride*3.8)),min(1,12*dt))
