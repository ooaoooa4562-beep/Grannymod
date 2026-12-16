extends SceneTree
func _initialize():call_deferred("run")

func reachable(g,map,pt,prop):
	var space=g.get_world_3d().direct_space_state
	for i in 24:
		var dir=Vector3(cos(i*PI/12),0,sin(i*PI/12))
		for r in [1.15,1.7,2.24]:
			var v=pt+dir*r
			var foot=NavigationServer3D.map_get_closest_point(map,v-Vector3.UP*.76)
			if abs(v.y-foot.y)>1.7 or foot.y>pt.y+.12:continue
			for height in [.87,1.59]:
				var eye=foot+Vector3.UP*height
				if eye.distance_to(pt)>2.63:continue
				var hit=space.intersect_ray(PhysicsRayQueryParameters3D.create(eye,pt,7))
				if hit and hit.collider==prop:
					var path=NavigationServer3D.map_get_path(map,Vector3(0,0,-7),foot,true)
					if path.size()>0 and path[-1].distance_to(foot)<.36:return true
	return false

func run():
	var g=load("res://game/Ashwick.tscn").instantiate()
	root.add_child(g)
	g.test_mode=true
	var map=g.get_world_3d().navigation_map
	var props=[]
	for f in g.house.fixtures:
		if f.d.kind in ["Door","Drawer","Cupboard"]: g.house.toggle(f,true,true)
	for socket in g.house.sockets:
		var item=RigidBody3D.new()
		item.collision_layer=4
		item.collision_mask=3
		item.transform=socket
		g.house.add_child(item)
		g.house.collision(item,Transform3D.IDENTITY,Vector3(.345,.157,.22))
		props.append(item)
	for n in 80:
		await physics_frame
		if n<20:OS.delay_msec(3)
	var bad=0
	for i in props.size():
		if not reachable(g,map,props[i].position,props[i]):
			print("Unreachable socket ",i," at ",props[i].position)
			bad+=1
	print("Reachable sockets ",props.size()-bad)
	g.queue_free()
	await process_frame
	quit(1 if bad else 0)
