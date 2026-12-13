extends SceneTree
func _initialize():call_deferred("run")
func run():
	var house=load("res://game/estate.gd").new()
	root.add_child(house)
	house.assemble(load("res://game/progress.gd").new().world)
	var map=house.get_world_3d().navigation_map
	for i in 4: await physics_frame
	await create_timer(0.4).timeout
	print("map ",NavigationServer3D.map_get_iteration_id(map),NavigationServer3D.map_get_regions(map))
	var bad=0
	for point in house.patrol+[Vector3(8,0,27)]:
		var route=NavigationServer3D.map_get_path(map,Vector3(0,0,-8),point,true)
		if route.is_empty() or route[-1].distance_to(point)>.8:
			print("Failed patrol ",point," end ",route[-1] if route else "none")
			bad+=1
	for ramp in house.stairs:
		var start=ramp.origin-ramp.basis.z*5
		var end=ramp.origin+ramp.basis.z*5
		var route=NavigationServer3D.map_get_path(map,start,end,true)
		print("Ramp ",ramp.origin," path ",route)
	print("patrol: ",house.patrol.size()," errors: ",bad)
	quit(1 if bad else 0)
