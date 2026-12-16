extends Node3D
# Game-only props and randomized caches. No real-world weapon simulation.
var game
var weapons={}
var cooldown=0.0
var notice_left=0.0
var bucket:Node3D
var well_busy=false
var special_hits=0
var headshot_audio=AudioStreamPlayer.new()

func setup(g):
	game=g
	add_child(headshot_audio)
	if ResourceLoader.exists("res://Assets/Audio/headshot.ogg"):
		headshot_audio.stream=load("res://Assets/Audio/headshot.ogg")
	else:headshot_audio.stream=preload("res://game/headshot_audio.gd").stream()

func fixture(site):
	for f in game.house.fixtures:
		if f.d.site==site:return f
	return null

func cache_allowed(obj):
	var slot=int(obj.get_meta("slot",-1))
	match slot:
		7:return game.progress.ready("Safe")
		41:return not well_busy and game.progress.unlocked.has("WellRaised") and game.progress.ready("Well")
		42:return game.progress.unlocked.has("CupboardOpened")
		43:return game.progress.ready("CutCache")
	if slot>=0 and slot<game.progress.world.locks.size():
		for site in game.progress.world.locks[slot]:
			if not game.progress.ready(site):return false
	return true

func raise_bucket(f):
	if well_busy:return
	well_busy=true
	if not is_instance_valid(bucket):
		bucket=Node3D.new()
		game.house.add_child(bucket)
		bucket.position=f.base.origin+Vector3(0,.25,0)
		piece(bucket,Vector3.ZERO,Vector3(.39,.32,.39),"Rust","Cylinder")
		piece(bucket,Vector3.UP*.27,Vector3(.035,.35,.035),"Oak")
	var tween=create_tween().set_parallel(true)
	tween.tween_property(bucket,"position:y",f.base.origin.y+.85,.85)
	for obj in game.loot:
		if not is_instance_valid(obj) or obj.get_meta("slot",-1)!=41 or not obj.has_meta("sealed"):continue
		var target=obj.get_meta("home").origin
		obj.global_position=target-Vector3.UP*.65
		obj.show()
		tween.tween_property(obj,"global_position",target,.85)
	await tween.finished
	well_busy=false
	refresh()
	game.save()

func refresh():
	for obj in game.loot:
		if not is_instance_valid(obj) or obj.is_queued_for_deletion() or not obj.has_meta("sealed"):continue
		if cache_allowed(obj):
			obj.remove_meta("sealed")
			obj.show()
			obj.freeze=false
			obj.collision_layer=4
			obj.collision_mask=23
			obj.sleeping=false
	for entry in [["GunBench","Shotgun"],["WeaponBox","Crossbow"]]:
		if game.progress.ready(entry[0]):
			spawn_weapon(entry[1],fixture(entry[0]))

func piece(root,pos,size,mat,shape="Cube"):
	game.house.visual(root,{"n":"Game prop","m":mat,"shape":shape,"s":[size.x,size.y,size.z]},Transform3D(Basis.IDENTITY,pos))

func spawn_weapon(id,f):
	if f==null or weapons.has(id):return
	var prop=RigidBody3D.new()
	prop.name=id
	prop.set_meta("id",id)
	prop.set_meta("weapon",true)
	var at=f.base.origin+Vector3(0,1.12,0)
	prop.set_meta("home",Transform3D(Basis.IDENTITY,at))
	game.house.add_child(prop)
	prop.position=at
	prop.mass=.8
	prop.freeze=true
	prop.collision_layer=4
	prop.collision_mask=23
	piece(prop,Vector3(0,0,0),Vector3(.6,.1,.12),"Rust")
	piece(prop,Vector3(-.3,-.06,0),Vector3(.24,.16,.14),"Oak")
	if id=="Crossbow":
		piece(prop,Vector3(.2,0,0),Vector3(.08,.07,.55),"Oak")
	else:piece(prop,Vector3(.22,.06,0),Vector3(.45,.08,.13),"Soot")
	game.house.collision(prop,Transform3D.IDENTITY,Vector3(.87,.23,.55 if id=="Crossbow" else .16))
	weapons[id]=prop
	game.loot.append(prop)
	if not game.progress.unlocked.has(id+"Ammo"):game.progress.unlocked[id+"Ammo"]=3

func restore_positions(saved):
	if not saved is Dictionary:return
	for id in weapons:
		var prop=weapons[id]
		if not saved.has(id) or not saved[id] is Array or saved[id].size()!=3:continue
		var point=game.house.vec(saved[id])
		if not point.is_finite() or point.length()>60 or point.y< -5:continue
		prop.global_position=point
		prop.freeze=false
		prop.sleeping=false

func held_weapon():
	return game.player.held!=null and game.player.held.has_meta("weapon")

func ammo():
	if not held_weapon():return 0
	return int(game.progress.unlocked.get(game.player.held.get_meta("id")+"Ammo",0))

func fire():
	if not held_weapon() or cooldown>0 or not game.active or game.player.hidden!=null or game.car_stage!=0:return
	var id=game.player.held.get_meta("id")
	if ammo()<=0:
		game.hint(game.word("No ammo"))
		return
	cooldown=.85
	game.progress.unlocked[id+"Ammo"]=ammo()-1
	var camera=game.player.eye
	var start=camera.global_position
	var hit=game.ray(start,start-camera.global_basis.z*18.0,1|2|16)
	game.sound("impact" if id=="Shotgun" else "snap",start,26 if id=="Shotgun" else 7,6,.55)
	if hit and hit.collider==game.keeper and game.keeper.visible:
		var special=id=="Shotgun" and hit.position.distance_to(game.keeper.face())<.35
		if special:
			special_hits+=1
			if headshot_audio.stream!=null and DisplayServer.get_name()!="headless":
				headshot_audio.volume_db=linear_to_db(maxf(.0001,game.settings.effects))
				headshot_audio.play()
		game.keeper.banish()
		notice_left=5.0
	game.save()

func tick(dt):
	cooldown=maxf(0,cooldown-dt)
	notice_left=maxf(0,notice_left-dt)
