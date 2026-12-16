extends SceneTree

const FILE="user://nexus-end-test.json"
var failures=0
var g
func _initialize():call_deferred("run")

func check(value,msg):
	if not value:
		printerr("FAIL ",msg)
		failures+=1

func new_run(level):
	g=load("res://game/Ashwick.tscn").instantiate()
	root.add_child(g)
	g.test_mode=true
	g.save_path=FILE
	g.settings.difficulty=level
	g.begin()
	await create_timer(.3).timeout

func run():
	for ending in ["Front","Car","Tunnel","Gate"]:
		await new_run(0)
		var route=g.house.fixtures.filter(func(f):return f.d.site==ending)[0]
		var chain=g.progress.EXITS[ending].duplicate()
		chain.append(ending)
		for site in chain:
			var f=g.house.fixtures.filter(func(obj):return obj.d.site==site)[0]
			for id in g.progress.world.needs[site]:
				var prop=g.loot.filter(func(obj):return is_instance_valid(obj) and obj.get_meta("id")==id)[0]
				g.player.acquire(prop)
				g.use(f)
				check(g.progress.installed.has(id),id)
			if site=="Front":
				check(g.ui.page=="code","front keypad")
				for digit in "0000":g.ui.click(digit)
				g.ui.click("OK")
				check(g.ui.page=="code" and not g.progress.unlocked.has("Front"),"wrong code rejected")
				for digit in g.progress.code(site):g.ui.click(digit)
				g.ui.click("OK")
		if ending=="Front":
			check(g.active and g.front_is_open() and route.open,"front open without instant victory")
			check(not route.board.visible and not route.front_lock.visible,"physical obstacles removed")
			var saved=JSON.parse_string(FileAccess.get_file_as_string(FILE))
			var restored=load("res://game/progress.gd").new()
			check(restored.restore(saved) and restored.unlocked.has("FrontOpened"),"front opening saved")
			for rank in [3,4,5]:
				g.progress.level=rank
				check(not g.front_is_open(),"higher difficulty requires fusebox")
				g.progress.installed["Fuse"]=true
				g.progress.installed["Pliers"]=true
				if rank>=4:
					check(not g.front_is_open(),"higher difficulty requires safe")
					g.progress.installed["SafeKey"]=true
					g.progress.installed["SafeCode"]=true
					check(g.progress.solve("Safe",g.progress.code("Safe")),"safe code")
				check(g.front_is_open(),"higher difficulty front cleared")
				for item in ["Fuse","Pliers","SafeKey","SafeCode"]:g.progress.installed.erase(item)
				g.progress.unlocked.erase("Safe")
			g.progress.level=0
			await create_timer(.7).timeout
			# Enter the porch by actual CharacterBody3D movement, not by calling finish.
			g.player.position=route.base.origin+Vector3(0,.05,1.6)
			g.player.rotation=Vector3.ZERO
			g.player.eye.rotation=Vector3.ZERO
			g.player.velocity=Vector3.ZERO
			g.ui.axis=Vector2(0,-1)
			for frame in 180:
				await physics_frame
				if not g.active:break
			g.ui.axis=Vector2.ZERO
			check(not g.active and g.player.position.z<route.base.origin.z-.85,"crossed front threshold")
		if ending=="Car":
			check(g.active and g.car_stage==0 and g.car_ready(),"repair does not trigger victory")
			check(route.wheels.size()==4,"all wheels attached to car")
			var car_start=route.body.global_position
			g.player.position=car_start+Vector3(1.4,.05,0)
			g.use(route)
			check(g.car_stage==1 and g.active,"enter driver seat")
			g.player.action("Use")
			check(g.car_stage==2 and g.car_lights[0].visible,"ignition and headlights")
			g.house.toggle(g.car_shutter,false,true)
			g.player.action("Use")
			check(g.active and g.car_stage==2,"closed shutter prevents escape")
			g.player.action("Leave car")
			check(g.car_stage==0 and not g.car_lights[0].visible,"exit car stops engine")
			g.progress.level=3
			check(not g.car_ready(),"hard requires workshop")
			g.progress.installed["WorkshopKey"]=true
			check(g.car_ready(),"workshop unlocked")
			g.progress.level=4
			check(not g.car_ready(),"extreme requires safe")
			g.progress.level=0
			g.house.toggle(g.car_shutter,true,true)
			g.use(route)
			g.player.action("Use")
			g.player.action("Use")
			check(not g.active and g.ui.page=="film","drive sequence starts")
			await create_timer(4.8).timeout
			check(route.body.global_position.z<car_start.z-11.5,"vehicle moved through shutter")
			check(g.ui.page=="result" and not FileAccess.file_exists(FILE),"result Car")
			g.queue_free()
			await process_frame
			continue
		if ending=="Tunnel":
			check(g.active and g.tunnel_is_open() and route.open,"tunnel repair not instant victory")
			var saved=JSON.parse_string(FileAccess.get_file_as_string(FILE))
			var restored=load("res://game/progress.gd").new()
			check(restored.restore(saved) and restored.unlocked.has("TunnelOpened"),"tunnel opening saved")
			g.progress.level=3
			check(not g.tunnel_is_open(),"hard requires library")
			g.progress.installed["Book"]=true
			check(g.tunnel_is_open(),"library unlocked")
			g.progress.level=4
			check(not g.tunnel_is_open(),"extreme requires safe")
			g.progress.level=0
			g.finish("Tunnel")
			check(g.active,"cannot win without walking tunnel")
			await create_timer(.7).timeout
			g.player.position=Vector3(8,.05,26.1)
			g.player.rotation=Vector3(0,PI,0)
			g.player.eye.rotation=Vector3.ZERO
			g.player.velocity=Vector3.ZERO
			g.ui.axis=Vector2(0,-1)
			for frame in 330:
				await physics_frame
				if g.player.position.z>35.3:break
			check(g.tunnel_stage==1 and g.player.position.y< -2.3,"walk down ramp")
			for frame in 90:await physics_frame
			check(g.player.position.z<36.0 and g.active,"standing blocked by beam")
			g.player.action("Crouch")
			for frame in 500:
				await physics_frame
				if not g.active:break
			g.ui.axis=Vector2.ZERO
			check(not g.active and g.tunnel_stage==2 and g.player.position.z>42.0,"crouch and walk entire tunnel")
		if ending=="Gate":
			check(g.active and not g.gate_powered() and not route.open,"repair alone does not power or open gate")
			check(not route.gate_lock.visible,"gate key removes lock")
			g.use(route)
			check(not route.open and g.active,"unpowered gate blocked")
			g.use(g.gate_dynamo)
			check(g.gate_powered() and g.gate_signal.light_color==Color("88d89b"),"generator started and green indicator")
			g.progress.level=3
			g.use(route)
			check(not route.open,"hard requires well")
			g.progress.installed["Crank"]=true
			g.progress.installed["Rope"]=true
			g.progress.level=4
			g.use(route)
			check(not route.open,"extreme requires safe")
			g.progress.level=0
			g.use(route)
			check(g.gate_is_open() and g.active,"gate opens without victory")
			var gate_saved=JSON.parse_string(FileAccess.get_file_as_string(FILE))
			var gate_restored=load("res://game/progress.gd").new()
			check(gate_restored.restore(gate_saved) and gate_restored.unlocked.has("DynamoStarted") and gate_restored.unlocked.has("GateOpened"),"generator and gate saved")
			g.finish("Gate")
			check(g.active,"cannot win from inside yard")
			await create_timer(.7).timeout
			g.player.position=route.base.origin+Vector3(0,.05,-1.5)
			g.player.rotation=Vector3(0,PI,0)
			g.player.eye.rotation=Vector3.ZERO
			g.player.velocity=Vector3.ZERO
			g.ui.axis=Vector2(0,-1)
			g.ui.running=true
			for frame in 240:
				await physics_frame
				if not g.active:break
			g.ui.axis=Vector2.ZERO
			g.ui.running=false
			check(not g.active and g.gate_stage==2 and g.player.position.z>39.0,"physical escape along road")
		check(g.ui.page=="film","cinematic "+ending)
		await create_timer(3.6).timeout
		check(g.ui.page=="result" and not FileAccess.file_exists(FILE),"result "+ending)
		print(ending," ",g.ui.caption)
		g.queue_free()
		await process_frame
	await new_run(2)
	# Verify the new optional puzzles without completing an escape route.
	g.keeper.mute=30.0
	var upgrade=g.loot_upgrade
	var well=g.loot.filter(func(o):return o.get_meta("slot",-1)==41)[0]
	check(well.has_meta("sealed") and not well.visible,"well item hidden")
	var well_f=upgrade.fixture("Well")
	g.progress.installed["Crank"]=true
	g.progress.installed["Rope"]=true
	g.use(well_f)
	check(well.has_meta("sealed"),"bucket must finish rising before pickup")
	await create_timer(1.0).timeout
	check(g.progress.unlocked.has("WellRaised") and not well.has_meta("sealed"),"well item recovered")
	var safe=g.loot.filter(func(o):return o.get_meta("slot",-1)==7)[0]
	check(safe.has_meta("sealed"),"safe item inaccessible")
	g.progress.installed["SafeKey"]=true
	g.progress.installed["SafeCode"]=true
	check(not g.progress.solve("Safe","0000"),"wrong safe code")
	upgrade.refresh()
	check(safe.has_meta("sealed"),"wrong code cannot reveal item")
	check(g.progress.solve("Safe",g.progress.code("Safe")),"correct safe code")
	g.use(upgrade.fixture("Safe"))
	check(not safe.has_meta("sealed"),"safe item revealed")
	var cupboard=g.loot.filter(func(o):return o.get_meta("slot",-1)==42)[0]
	check(cupboard.has_meta("sealed"),"cupboard initially closed")
	g.use(upgrade.fixture("Cupboard"))
	check(not cupboard.has_meta("sealed"),"cupboard opens")
	var cut=g.loot.filter(func(o):return o.get_meta("slot",-1)==43)[0]
	check(cut.has_meta("sealed"),"cut cache initially locked")
	g.progress.installed["Knife"]=true
	g.use(upgrade.fixture("CutCache"))
	check(not cut.has_meta("sealed"),"cut cache opened")
	for id in ["ShotgunPartA","ShotgunPartB","ShotgunPartC"]:g.progress.installed[id]=true
	g.use(upgrade.fixture("GunBench"))
	check(upgrade.weapons.has("Shotgun"),"shotgun assembled")
	g.progress.installed["WeaponKey"]=true
	g.use(upgrade.fixture("WeaponBox"))
	check(upgrade.weapons.has("Crossbow"),"crossbow unlocked")
	check(upgrade.headshot_audio.stream!=null,"headshot audio")
	# Actual game ray hits against the Keeper's collision body.
	g.player.acquire(upgrade.weapons["Shotgun"])
	g.player.position=Vector3(0,.05,-11)
	g.player.rotation=Vector3.ZERO
	g.keeper.position=Vector3(0,.05,-8)
	g.keeper.rotation=Vector3.ZERO
	g.keeper.state="Idle"
	g.keeper.timer=30.0
	await physics_frame
	await physics_frame
	g.player.eye.look_at(g.keeper.position+Vector3.UP*.9)
	upgrade.fire()
	check(g.keeper.absent==120.0 and upgrade.special_hits==0 and upgrade.notice_left==5.0,"body hit without special effect")
	# Return the NPC and reset cooldown, then check the separate headshot path.
	g.keeper._physics_process(120.0)
	g.keeper.position=Vector3(0,.05,-8)
	g.keeper.state="Idle"
	g.keeper.timer=30.0
	g.keeper.mute=30.0
	upgrade.cooldown=0.0
	await physics_frame
	await physics_frame
	g.player.eye.look_at(g.keeper.face())
	upgrade.fire()
	check(upgrade.special_hits==1 and g.keeper.absent==120.0,"headshot uses special effect")
	g.keeper.banish()
	check(not g.keeper.visible and g.keeper.collision_layer==0 and g.keeper.absent==120.0,"120 second absence")
	g.keeper._physics_process(119.0)
	check(not g.keeper.visible,"no early return")
	g.keeper._physics_process(1.0)
	check(g.keeper.visible and g.keeper.absent==0,"keeper returns")
	g.queue_free()
	await process_frame
	await new_run(2)
	g.progress.day=5
	g.progress.installed={"Medal":true,"Bear":true}
	g.finish("")
	await create_timer(2.4).timeout
	check(g.active and g.progress.day==6,"bonus wake")
	g.finish("")
	await create_timer(4).timeout
	check(g.ui.caption=="GAME OVER","limit")
	g.queue_free()
	await process_frame
	print("Endings failures ",failures)
	quit(1 if failures else 0)
