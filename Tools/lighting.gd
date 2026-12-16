extends SceneTree
# Portable per-instance diffuse lighting, including blocker tests in world space.
# The Compatibility renderer does not require a runtime lightmap baker.
func _initialize():call_deferred("build")
func build():
	var h=load("res://game/estate.gd").new()
	root.add_child(h)
	h.assemble(load("res://game/progress.gd").new().world,true)
	await physics_frame
	await physics_frame
	var space=h.get_world_3d().direct_space_state
	var result={}
	for p in h.light_points:
		var level=0.0
		for lamp in h.lamps:
			var dist=p.distance_to(lamp)
			if dist>6.8:continue
			var hit=space.intersect_ray(PhysicsRayQueryParameters3D.create(lamp,p,1))
			if hit and hit.position.distance_to(p)>.26:continue
			level+=pow(1-dist/6.8,2)
		result[h.light_key(p)]=snappedf(minf(1,level),.01)
	var file=FileAccess.open("res://data/light.json",FileAccess.WRITE)
	file.store_string(JSON.stringify(result))
	file.close()
	print("Baked ",result.size()," samples")
	quit()
