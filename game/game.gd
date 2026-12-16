extends Node3D

var progress=preload("res://game/progress.gd").new()
var loot_upgrade=preload("res://game/loot_upgrade.gd").new()
var house=preload("res://game/estate.gd").new()
var player=preload("res://game/explorer.gd").new()
var keeper=preload("res://game/keeper.gd").new()
var audio=preload("res://game/ambience.gd").new()
var ui=preload("res://game/interface.gd").new()
var ru=JSON.parse_string(FileAccess.get_file_as_string("res://data/ru.json"))
var active=false
var settings={"ru":OS.get_locale_language()=="ru","sensitivity":1.0,"size":1.0,"quality":1,"shadows":1,"textures":1,"fps":60,"scale":.85,"music":.64,"background_music":.35,"chase_music":.64,"effects":.82,"vibrate":true,"gentle":false,"difficulty":2}
var loot=[]
var autosave=0.0
var save_path="user://ashwick3.json"
var starting=false
var test_mode=false
var front_exit=null
var gate_exit=null
var gate_dynamo=null
var gate_shed=null
var gate_stage=0
var gate_signal: OmniLight3D
var tunnel_exit=null
var tunnel_hatch=null
var tunnel_stage=0
var car_exit=null
var car_cabin=null
var car_shutter=null
var car_stage=0 # 0: outside, 1: seated, 2: engine running
var car_return=Transform3D.IDENTITY
var car_eye_return=Transform3D.IDENTITY
var car_lights=[]
var car_motor: AudioStreamPlayer3D

func _ready():
	get_tree().quit_on_go_back=false
	if FileAccess.file_exists("user://controls.json"):
		var options=JSON.parse_string(FileAccess.get_file_as_string("user://controls.json"))
		if options is Dictionary:settings.merge(options,true)
	progress.level=int(settings.difficulty)
	add_child(house)
	house.assemble(progress.world)
	for fixture in house.fixtures:
		if fixture.d.site=="Front":front_exit=fixture
		if fixture.d.site=="Gate":gate_exit=fixture
		if fixture.d.site=="Dynamo":gate_dynamo=fixture
		if fixture.d.site=="Shed":gate_shed=fixture
		if fixture.d.site=="Tunnel":tunnel_exit=fixture
		if fixture.d.site=="Hatch" and fixture.d.kind=="Door":tunnel_hatch=fixture
		if fixture.d.site=="Car":car_exit=fixture
		if fixture.d.n=="Cabin":car_cabin=fixture
		if fixture.d.site=="Shutter":car_shutter=fixture
	setup_car()
	setup_gate()
	for node in [player,keeper]:
		node.game=self
		add_child(node)
	keeper.position=Vector3(0,.04,-8)
	for prop in house.crates:monitor(prop)
	add_child(audio)
	audio.setup(self)
	add_child(ui)
	ui.setup(self)
	add_child(loot_upgrade)
	loot_upgrade.setup(self)

func setup_car():
	if car_exit==null:return
	car_motor=AudioStreamPlayer3D.new()
	car_motor.stream=load("res://Assets/Audio/engine.wav")
	car_motor.unit_size=4
	car_motor.max_distance=25
	car_exit.body.add_child(car_motor)
	car_motor.finished.connect(func():
		if car_stage==2 and active:car_motor.play())
	for side in [-1,1]:
		var lamp=SpotLight3D.new()
		lamp.position=Vector3(2.29,.75,.62*side)
		lamp.rotation.y=-PI*.5
		lamp.spot_range=14
		lamp.spot_angle=28
		lamp.light_energy=2.1
		lamp.light_color=Color("ffddaf")
		lamp.hide()
		car_exit.body.add_child(lamp)
		car_lights.append(lamp)

func car_ready() -> bool:
	return progress.ready("Car") and progress.blocking("Car")==""

func shutter_clear() -> bool:
	return car_shutter!=null and car_shutter.open and car_shutter.part!=null and car_shutter.part.position.y>=car_shutter.rest.origin.y+2.4

func car_status() -> Array:
	var checks=[]
	for item in ["GarageKey","Battery","Petrol","Plug","Engine","CarKey","Gear"]:
		checks.append([word(item),progress.installed.has(item)])
	if progress.level>=3:checks.append([word("Workshop"),progress.ready("Workshop")])
	if progress.level>=4:checks.append([word("Safe"),progress.ready("Safe")])
	checks.append([word("Shutter"),shutter_clear()])
	return checks

func enter_car():
	if car_exit==null or not car_ready():
		hint(word("Car not ready"))
		return
	if player.held!=null:
		hint(word("Drop item first"))
		return
	if car_stage!=0:return
	car_return=player.global_transform
	car_eye_return=player.eye.transform
	car_stage=1
	player.velocity=Vector3.ZERO
	player.global_position=car_exit.body.global_position
	player.eye.global_position=car_exit.body.to_global(Vector3(.35,1.26,.18))
	player.eye.global_rotation=Vector3.ZERO
	ui.reset_input()
	sound("door",car_exit.body.global_position,5)
	hint(word("Start engine"))

func leave_car():
	if car_stage==0:return
	car_stage=0
	if car_motor!=null:car_motor.stop()
	for lamp in car_lights:lamp.hide()
	player.global_transform=car_return
	player.eye.transform=car_eye_return
	player.velocity=Vector3.ZERO
	ui.reset_input()

func car_action(action):
	if car_stage==0:return
	if action=="Leave car":
		leave_car()
		return
	if action!="Use":return
	if car_stage==1:
		if not car_ready():
			hint(word("Car not ready"))
			return
		car_stage=2
		for lamp in car_lights:lamp.show()
		if DisplayServer.get_name()!="headless":
			car_motor.volume_db=linear_to_db(maxf(.0001,settings.effects*.75))
			car_motor.play()
		keeper.hear(car_exit.body.global_position,32,8)
		hint(word("Drive out") if shutter_clear() else word("Open garage shutter"))
		return
	if car_stage==2:
		if not car_ready() or not shutter_clear():
			hint(word("Open garage shutter"))
			return
		finish("Car")

func setup_gate():
	if gate_exit==null:return
	gate_signal=OmniLight3D.new()
	gate_signal.position=Vector3(.72,2.35,-.22)
	gate_signal.omni_range=3.5
	gate_signal.light_energy=.65
	gate_exit.body.add_child(gate_signal)
	var indicator=MeshInstance3D.new()
	indicator.mesh=SphereMesh.new()
	indicator.mesh.radius=.065
	indicator.mesh.height=.13
	indicator.position=gate_signal.position
	var mat=StandardMaterial3D.new()
	mat.emission_enabled=true
	indicator.material_override=mat
	gate_exit.body.add_child(indicator)
	gate_exit.indicator=indicator
	refresh_gate()

func gate_powered() -> bool:
	return progress.ready("Dynamo") and progress.unlocked.has("DynamoStarted")

func gate_is_open() -> bool:
	return progress.unlocked.has("GateOpened") and progress.ready("Gate") and progress.blocking("Gate")=="" and gate_powered()

func refresh_gate():
	if gate_exit==null:return
	if gate_exit.has("gate_lock"):gate_exit.gate_lock.visible=not progress.installed.has("GateKey")
	if gate_signal!=null:
		var color=Color("88d89b") if gate_powered() else Color("b63d30")
		gate_signal.light_color=color
		var mat=gate_exit.indicator.material_override
		mat.albedo_color=color
		mat.emission=color
		mat.emission_energy_multiplier=1.5

func gate_status() -> Array:
	var checks=[]
	for item in ["ShedKey","Scrap","Plank","GateKey"]:checks.append([word(item),progress.installed.has(item)])
	checks.append([word("Generator running"),gate_powered()])
	if progress.level>=3:checks.append([word("Well"),progress.ready("Well")])
	if progress.level>=4:checks.append([word("Safe"),progress.ready("Safe")])
	checks.append([word("Gate opened"),gate_is_open()])
	return checks

func gate_update():
	if gate_exit==null or not gate_is_open() or not gate_exit.open:
		gate_stage=0
		return
	var pos=gate_exit.base.affine_inverse()*player.position
	if absf(pos.y)>.6 or absf(pos.x)>3.4 or pos.z< -3.0:
		gate_stage=0
		return
	if gate_stage==0 and absf(pos.x)<.84 and pos.z>=-.65 and pos.z<=1.2:
		gate_stage=1
	if gate_stage==1 and pos.z>1.2 and absf(pos.x)<1.05:
		gate_stage=2
		hint(word("Run along the road"))
	if gate_stage==2 and pos.z>5.0:finish("Gate")

func word(value):
	if settings.ru:return ru.get(value,value)
	return value.capitalize()

func ray(a,b,mask):
	return get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(a,b,mask))

func transmission(a,b):
	var gain=pow(.64,floor(abs(a.y-b.y)/3.6))
	if ray(a+Vector3.UP*.45,b+Vector3.UP*.45,3):gain*=.54
	return gain

func sound(id,at,radius=0,priority=3,gain=.8):
	audio.play(id,at,gain)
	if active and radius>0:keeper.hear(at,radius,priority)

func step(at,enemy,radius):
	var surface="grass" if at.z>14 else "stone" if at.y<-.4 else "wood"
	var id=surface+str(randi()%3)
	if abs(at.x)<3 and abs(at.z)<4.6 and randf()<.38:id="creak"
	sound(id,at,radius,2,.94 if enemy else .55)

func hint(s):
	ui.notice=s
	ui.until=Time.get_ticks_msec()+3000

func monitor(obj):
	obj.contact_monitor=true
	obj.max_contacts_reported=3
	obj.body_entered.connect(impact.bind(obj))

func impact(other,obj):
	if not active or obj.freeze:return
	var speed=obj.get_meta("speed",obj.linear_velocity.length())
	if speed<1.4:return
	var stone=obj.get_meta("id","")=="Stone"
	if other==keeper and stone and speed>2.5:keeper.stun()
	if house.bodies.has(other) and house.bodies[other].d.kind=="Window" and speed>3:break_window(house.bodies[other])
	sound("impact",obj.position,28 if stone else clampf(speed*2.6,4,19),5)
	obj.set_meta("speed",0)

func spawn(saved):
	for i in progress.deck.size():
		var id=progress.deck[i]
		if id=="" or progress.installed.has(id):continue
		var prop=RigidBody3D.new()
		prop.name=id
		prop.set_meta("id",id)
		prop.set_meta("slot",i)
		prop.set_meta("home",house.sockets[i])
		prop.transform=house.sockets[i]
		if saved.has(id) and saved[id] is Array and saved[id].size()==3:
			var point=house.vec(saved[id])
			if point.is_finite() and point.length()<60 and point.y> -5:prop.position=point
		prop.mass=2.5 if id in ["Battery","Engine","Petrol"] else .35
		prop.collision_layer=4
		prop.collision_mask=23
		prop.continuous_cd=true
		house.add_child(prop)
		house.model(progress.world.items.find(id),prop)
		house.collision(prop,Transform3D.IDENTITY,Vector3(.345,.157,.22))
		monitor(prop)
		loot.append(prop)
		if not loot_upgrade.cache_allowed(prop):
			prop.set_meta("sealed",true)
			prop.hide()
			prop.freeze=true
			prop.collision_layer=0
			prop.collision_mask=0

func save():
	if progress.deck.is_empty():return
	var record=progress.snapshot()
	record.loot={}
	for obj in loot:
		if is_instance_valid(obj) and not obj.is_queued_for_deletion() and not obj.has_meta("sealed"):
			var point=obj.global_position
			if obj==player.held:point=obj.get_meta("home").origin
			record.loot[obj.get_meta("id")]=[point.x,point.y,point.z]
	record["keeper_absent"]=keeper.absent
	var file=FileAccess.open(save_path+".new",FileAccess.WRITE)
	if not file:
		hint(word("Save failed"))
		return
	file.store_string(JSON.stringify(record))
	file.close()
	if DirAccess.rename_absolute(save_path+".new",save_path)!=OK:hint(word("Save failed"))

func begin(resume=false):
	if starting or active:return
	starting=true
	var record={}
	if resume:
		record=JSON.parse_string(FileAccess.get_file_as_string(save_path))
		if not record is Dictionary or not progress.restore(record):
			hint(word("No save"))
			starting=false
			return
	else:
		progress.level=int(settings.difficulty)
		if not progress.deal(randi()):
			starting=false
			return
	spawn(record.get("loot",{}))
	for f in house.fixtures:
		if f.d.site=="Front":
			refresh_front()
			if front_is_open():house.toggle(f,true,true)
		elif f.has("board"):f.board.visible=not progress.installed.has("Hammer")
		if f.d.site=="Tunnel" and tunnel_is_open():house.toggle(f,true,true)
		if f.d.site=="Gate" and gate_is_open():house.toggle(f,true,true)
		if f.d.site=="Cupboard":house.toggle(f,progress.unlocked.has("CupboardOpened"),true)
		elif f.d.site=="Well":house.toggle(f,progress.unlocked.has("WellRaised") and progress.ready("Well"),true)
		elif f.d.site=="Dynamo":house.toggle(f,gate_powered(),true)
		elif f.d.site!="Free" and not progress.EXITS.has(f.d.site) and progress.ready(f.d.site):house.toggle(f,true,true)
	refresh_gate()
	loot_upgrade.refresh()
	loot_upgrade.restore_positions(record.get("loot",{}))
	player.light.visible=progress.installed.has("Cells") and progress.installed.has("Torch")
	audio.apply()
	wake(float(record.get("keeper_absent",0.0)))

func wake(saved_absence:float=0.0):
	active=false
	tunnel_stage=0
	gate_stage=0
	if car_stage!=0:leave_car()
	keeper.begin()
	if saved_absence>0 and keeper.visible:
		keeper.banish()
		keeper.absent=clampf(saved_absence,0,120)
	loot_upgrade.notice_left=0
	player.respawn()
	ui.page="film"
	ui.fade=1
	ui.caption=word("Day")+" "+str(progress.day)
	await get_tree().create_timer(.05 if test_mode else 1.55).timeout
	ui.caption=""
	await create_tween().tween_property(ui,"fade",0.0,.05 if test_mode else .9).finished
	ui.resume()
	starting=false
	save()
	if OS.has_feature("android"):print("Ashwick session started")

func front_is_open() -> bool:
	return progress.unlocked.has("FrontOpened") and progress.ready("Front") and progress.blocking("Front")==""

func refresh_front():
	if front_exit==null:return
	if front_exit.has("board"):front_exit.board.visible=not progress.installed.has("Hammer")
	if front_exit.has("front_lock"):front_exit.front_lock.visible=not progress.installed.has("MainKey")

func front_status() -> Array:
	var checks=[]
	for item in ["MainKey","Hammer","Note","Cutters"]:
		checks.append([word(item),progress.installed.has(item)])
	checks.append([word("Code"),not progress.requires_code("Front")])
	if progress.level>=3:checks.append([word("Fusebox"),progress.ready("Fusebox")])
	if progress.level>=4:checks.append([word("Safe"),progress.ready("Safe")])
	return checks

func tunnel_is_open() -> bool:
	return progress.unlocked.has("TunnelOpened") and progress.ready("Tunnel") and progress.blocking("Tunnel")==""

func tunnel_status() -> Array:
	var checks=[]
	for item in ["Wrench","Lever","Rotor"]:checks.append([word(item),progress.installed.has(item)])
	if progress.level>=3:checks.append([word("Library"),progress.ready("Library")])
	if progress.level>=4:checks.append([word("Safe"),progress.ready("Safe")])
	checks.append([word("Tunnel opened"),tunnel_is_open()])
	return checks

func tunnel_update():
	if tunnel_exit==null or not tunnel_is_open() or not tunnel_exit.open:
		tunnel_stage=0
		return
	var pos=player.position
	if absf(pos.x-8.0)>1.0 or pos.z<26.0 or pos.z>43.5:
		tunnel_stage=0
		return
	if tunnel_stage==0 and pos.z>26.35 and pos.z<28.0 and pos.y>-.9 and pos.y<.4:
		tunnel_stage=1
		hint(word("Follow the tunnel"))
	if tunnel_stage==1 and pos.z>35.0 and pos.z<35.65 and pos.y< -2.3 and not player.crouch:
		if ui.until<Time.get_ticks_msec():hint(word("Crouch under the beam"))
	if tunnel_stage==1 and pos.z>36.55 and pos.z<38.0 and pos.y< -2.3 and player.crouch:
		tunnel_stage=2
		hint(word("Keep going"))
	if tunnel_stage==2 and pos.z>42.0 and pos.y< -2.3:
		finish("Tunnel")

func label(f):
	if f.d.site=="Well" and progress.ready("Well") and not progress.unlocked.has("WellRaised"):return word("Raise bucket")
	if f.d.site=="Gate" and gate_is_open():return word("Run along the road")
	if f.d.site=="Gate" and progress.ready("Dynamo") and not gate_powered():return word("Start generator")
	if f.d.site=="Dynamo" and progress.ready("Dynamo"):return word("Generator running" if gate_powered() else "Start generator")
	if f.d.site=="Tunnel" and tunnel_is_open():return word("Follow the tunnel")
	if f.d.site=="Front" and front_is_open():return word("Walk outside")
	if f.d.site=="Car" and car_ready():return word("Enter car")
	if f.d.n=="Cabin" and car_ready():return word("Enter car")
	var title=word(f.d.n)
	var todo=progress.needs(f.d.site)
	if not todo.is_empty():return title+"  ·  "+word(todo[0])
	if progress.requires_code(f.d.site):return title+"  ·  "+word("Code")
	var need=progress.blocking(f.d.site)
	return title if need=="" else title+"  ·  "+word(need)

func break_window(f):
	f.body.visible=false
	f.body.set_deferred("collision_layer",0)
	sound("glass",f.body.position,27,7)

func use(f):
	var site=f.d.site
	var at=f.body.position
	if f.d.n=="Cabin" and car_ready():
		enter_car()
		return
	match f.d.kind:
		"Hide":
			player.hide_in(f)
			return
		"Trap":
			f.body.visible=false
			f.body.collision_layer=0
			sound("click",at,4)
			return
		"Bell":
			sound("impact",at,24,6)
			if keeper.position.distance_to(at)<5:keeper.stun()
			return
		"Window":
			if player.held:break_window(f)
			else:hint(word("Throw"))
			return
	if player.held:
		var id=player.held.get_meta("id")
		if id in progress.needs(site):
			progress.installed[id]=true
			player.held.queue_free()
			player.held=null
			if id=="Hammer" and f.has("board"):f.board.hide()
			if site=="Front":
				refresh_front()
				match id:
					"Hammer":
						sound("impact",at,20,6)
						hint(word("Barricade removed"))
					"MainKey":
						sound("click",at,4)
						hint(word("Lock removed"))
					"Note":
						hint(word("Code saved")+" "+progress.code("Front"))
			elif site=="Gate":
				refresh_gate()
				sound("click",at,5)
			elif site=="CutCache":
				sound("snap",at,4)
			elif site=="Dynamo":
				sound("click",at,6)
				hint(word("Part installed")+" "+word(id))
			elif site=="Tunnel" or site=="Hatch":
				sound("click",at,7)
				hint(word("Part installed")+" "+word(id))
			elif site=="Car":
				sound("click",at,5)
				hint(word("Part installed")+" "+word(id))
			elif site=="Alarm" and id=="Cutters":
				sound("snap",at,3)
				hint(word("Alarm disabled"))
			else:sound("click",at,4)
			save()
			if site=="Memorial" and progress.ready(site):hint(word("Bonus"))
			# Installing a final car part must not trigger the escape by itself.
			if site in ["Car","Dynamo"]:return
			if site=="Well" and progress.ready("Well"):
				hint(word("Raise bucket"))
				return
	if not progress.needs(site).is_empty():
		hint(label(f))
		return
	if progress.requires_code(site):
		ui.keypad(f)
		return
	if site=="Well":
		if not progress.unlocked.has("WellRaised"):
			progress.unlocked["WellRaised"]=true
			house.toggle(f,true)
			sound("creak",at,8)
			loot_upgrade.raise_bucket(f)
			save()
			hint(word("Bucket raised"))
		else:hint(word("Done"))
		return
	if site=="Cupboard":
		house.toggle(f,true)
		progress.unlocked["CupboardOpened"]=true
		loot_upgrade.refresh()
		save()
		return
	if site in ["CutCache","GunBench","WeaponBox"]:
		house.toggle(f,true)
		loot_upgrade.refresh()
		hint(word("Done"))
		save()
		return
	if site=="Dynamo":
		if not gate_powered():
			progress.unlocked["DynamoStarted"]=true
			house.toggle(f,true)
			refresh_gate()
			sound("engine",at,28,7)
			save()
			hint(word("Generator running"))
		else:hint(word("Generator running"))
		return
	if progress.EXITS.has(site):
		if progress.blocking(site)!="":
			hint(label(f))
			if site=="Front" and not progress.ready("Alarm"):sound("alarm",at,35,8)
			return
		if site=="Front":
			if not front_is_open():
				progress.unlocked["FrontOpened"]=true
				house.toggle(f,true)
				sound("door",at,10)
				save()
			hint(word("Walk outside"))
			return
		if site=="Car":
			enter_car()
			return
		if site=="Tunnel":
			if not tunnel_is_open():
				progress.unlocked["TunnelOpened"]=true
				house.toggle(f,true)
				sound("door",at,13,5)
				save()
			hint(word("Follow the tunnel"))
			return
		if site=="Gate":
			if not gate_powered():
				hint(word("Start generator"))
				return
			if not gate_is_open():
				progress.unlocked["GateOpened"]=true
				house.toggle(f,true)
				sound("door",at,18,6)
				save()
			hint(word("Run along the road"))
			return
		house.toggle(f,true)
		finish(site)
		return
	if f.open and f.d.kind=="Mechanism":
		hint(word("Done"))
		return
	if f.open and f.d.kind=="Door" and min(at.distance_to(player.position),at.distance_to(keeper.position))<.89:return
	house.toggle(f,not f.open)
	loot_upgrade.refresh()
	if site=="Hatch" and progress.ready("Hatch") and f.open and tunnel_hatch!=null and not tunnel_hatch.open:house.toggle(tunnel_hatch,true)
	sound("door" if f.d.kind=="Door" else "click",at,10 if f.d.kind=="Door" else 4)

func hazards(dt):
	for h in house.hazards:
		h.cool-=dt
		if h.cool>0 or player.position.distance_to(h.pos)>.84: continue
		h.cool=3
		match h.kind:
			"Boards":sound("creak",h.pos,3 if player.crouch else 14)
			"Alarm":
				if not progress.ready("Alarm") and not player.crouch:sound("alarm",h.pos,31,7)
			"Rot","Rubble":
				if player.crouch:continue
				h.loose.freeze=false
				h.cool=INF
				if h.kind=="Rot":player.slow=1.8
				sound("impact",h.pos,17)
			"Snare":
				if not h.trap.body.visible:continue
				player.slow=3
				use(h.trap)
				sound("snap",h.pos,17,6)
			_:
				if player.light.visible and h.kind in ["Rat","Spider"]:continue
				player.slow=1.2
				sound("rustle",h.pos,17,6)

func _physics_process(dt):
	if not active:return
	loot_upgrade.tick(dt)
	tunnel_update()
	if not active:return
	gate_update()
	if not active:return
	if front_exit!=null and front_is_open() and front_exit.open:
		var local_pos=front_exit.base.affine_inverse()*player.position
		if absf(local_pos.x)<1.05 and absf(local_pos.y)<.6 and local_pos.z<-.85 and local_pos.z> -3.0:
			finish("Front")
			return
	hazards(dt)
	for obj in loot+house.crates:
		if not is_instance_valid(obj) or obj.is_queued_for_deletion() or obj==player.held or obj.has_meta("sealed"):continue
		if obj.has_meta("home") and (obj.global_position.y< -5.5 or obj.global_position.length()>65):
			obj.global_transform=obj.get_meta("home")
			obj.linear_velocity=Vector3.ZERO
			obj.angular_velocity=Vector3.ZERO
			obj.sleeping=false
		if not obj.freeze and not obj.sleeping:obj.set_meta("speed",obj.linear_velocity.length())
	for f in house.fixtures:
		if not f.open or f.d.kind not in ["Clock","Television"]:continue
		f.timer-=dt
		if f.timer<=0:
			var tv=f.d.kind=="Television"
			sound("voice" if tv else "tick",f.base.origin,20 if tv else 6,5 if tv else 1)
			f.timer=1.6 if tv else 1
	autosave+=dt
	if autosave>30:
		save()
		autosave=0

func _notification(what):
	if what==NOTIFICATION_WM_GO_BACK_REQUEST:
		if active:ui.pause()
		elif get_tree().paused:ui.resume()
		elif ui.page=="home":get_tree().quit()
	if what==NOTIFICATION_APPLICATION_PAUSED and active:
		save()
		ui.pause()

func finish(route):
	if not active:return
	if route=="Car" and (car_stage!=2 or not car_ready() or not shutter_clear()):return
	if route=="Tunnel" and (tunnel_stage!=2 or not tunnel_is_open() or player.position.z<=42.0):return
	if route=="Gate" and (gate_stage!=2 or not gate_is_open() or player.position.z<=39.0):return
	if route=="" and car_stage!=0:leave_car()
	active=false
	ui.page="film"
	ui.caption=""
	var eye=player.eye
	var start=eye.global_position
	var lost=route==""
	if lost:
		player.hidden=null
		player.release(false)
		if not settings.gentle and settings.vibrate and OS.has_feature("android"):Input.vibrate_handheld(280)
		sound("scare",start,0,0,.15 if settings.gentle else 1)
		keeper.animate("Catch")
	else:
		if route=="Car":
			if car_motor!=null:car_motor.stop()
			sound("engine",car_exit.body.global_position)
		else:sound("door",start)
	var vehicle_start=Vector3.ZERO
	var cabin_start=Vector3.ZERO
	if route=="Car":
		vehicle_start=car_exit.body.global_position
		if car_cabin!=null:cabin_start=car_cabin.body.global_position
	var elapsed=0.0
	var scared=false
	while elapsed<1:
		await get_tree().process_frame
		elapsed+=get_process_delta_time()/(1.8 if lost else 4.5 if route=="Car" else 3.2)
		var t=minf(1,elapsed)
		match route:
			"":
				if not settings.gentle:
					var head=keeper.face()
					eye.global_position=start.lerp(head-keeper.basis.z*.43,smoothstep(0,.58,t))
					eye.look_at(head)
					if t>.42 and not scared:
						keeper.animate("Scare")
						scared=true
			"Front":
				eye.global_position=start+Vector3(0,.04*sin(t*22),-3.6*t)
				eye.global_rotation=Vector3.ZERO
			"Gate":
				eye.global_position=start+Vector3(0,.035*sin(t*28),3.0*t)
				eye.global_rotation=Vector3(.12*sin(t*PI),PI*(1.0-smoothstep(.2,.8,t)),0)
			"Car":
				# Move the complete car through the actual raised garage shutter.
				var travel=Vector3.FORWARD*12.0*t*t
				car_exit.body.global_position=vehicle_start+travel
				if car_cabin!=null:car_cabin.body.global_position=cabin_start+travel
				if car_exit.has("wheels"):
					for wheel in car_exit.wheels:wheel.rotate_object_local(Vector3.UP,get_process_delta_time()*(3.0+14.0*t))
				eye.global_position=start+travel+Vector3.UP*.012*sin(t*65)
				eye.global_rotation=Vector3.ZERO
			"Tunnel":
				eye.global_position=start+Vector3(0,.025*sin(t*24),.85*t)
				eye.global_rotation=Vector3(0,PI,0)
		ui.fade=smoothstep(.62,1,t)
	if lost and progress.advance():
		save()
		wake()
		return
	if lost:
		keeper.animate("Look")
		eye.global_position=keeper.position-keeper.basis.z*2+Vector3.UP*.18
		eye.look_at(keeper.face())
		sound("thunder",eye.global_position)
		var tween=create_tween()
		tween.tween_property(ui,"fade",.15,.42)
		tween.tween_property(eye,"rotation:z",1.1,.85)
		tween.tween_property(ui,"fade",1.0,.5)
		await tween.finished
	if route=="Car":
		car_stage=0
		for lamp in car_lights:lamp.hide()
	DirAccess.remove_absolute(save_path)
	ui.caption="GAME OVER" if lost else word("Escaped")+"  /  "+word(route)
	ui.page="result"
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
