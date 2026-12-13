extends SceneTree

func _initialize():call_deferred("run")

func run():
	var g=load("res://game/Ashwick.tscn").instantiate()
	root.add_child(g)
	g.test_mode=true
	g.save_path="user://npc-test.json"
	g.settings.difficulty=2
	g.begin()
	await create_timer(1).timeout
	var k=g.keeper
	k.mute=INF
	k.trap_in=INF
	g.player.position=Vector3(-7.4,3.7,-10)
	var errors=0
	for f in g.house.fixtures:
		if f.d.site=="Tunnel":g.house.toggle(f,true,true)
	for route in [[Vector3(0,.05,10),Vector3(0,.05,20)], [Vector3(-2,.05,-8.5),Vector3(-6,.05,-8.5)]]:
		k.position=route[0]
		k.velocity=Vector3.ZERO
		k.go("Investigate",route[1],20)
		for i in 520:
			await physics_frame
			if k.position.distance_to(route[1])<1.0:break
		print("Door route ",route[1]," -> ",k.position)
		if k.position.distance_to(route[1])>1.1:errors+=1
	for ramp in g.house.stairs:
		var along=Vector3(ramp.basis.z.x,0,ramp.basis.z.z).normalized()
		var length=7 if ramp.origin.x>7 and ramp.origin.y>0 else 9
		for direction in [1,-1]:
			var start=ramp.origin-along*direction*(length*.5+.56)+Vector3.UP*(.18-direction*1.8)
			var end=ramp.origin+along*direction*(length*.5+.56)+Vector3.UP*(.14+direction*1.8)
			k.position=start
			k.velocity=Vector3.ZERO
			k.held=0
			k.last_door=null
			k.go("Investigate",end,20)
			for i in 520:
				await physics_frame
				if k.position.distance_to(end)<.95:break
			print("AI ",start," -> ",k.position, " goal ",end)
			if k.position.distance_to(end)>1:errors+=1
	g.active=false
	g.queue_free()
	await process_frame
	DirAccess.remove_absolute("user://npc-test.json")
	print("AI path failures ",errors)
	quit(1 if errors else 0)
