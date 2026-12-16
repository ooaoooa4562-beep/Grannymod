extends SceneTree

func _initialize(): call_deferred("build")
func build():
	var house=load("res://game/estate.gd").new()
	root.add_child(house)
	house.assemble(load("res://game/progress.gd").new().world,true)
	await physics_frame
	var nav=NavigationMesh.new()
	nav.geometry_parsed_geometry_type=NavigationMesh.PARSED_GEOMETRY_STATIC_COLLIDERS
	nav.geometry_collision_mask=1
	nav.cell_size=.1
	nav.cell_height=.05
	nav.agent_radius=.4
	nav.agent_height=1.8
	nav.agent_max_climb=.25
	nav.agent_max_slope=38
	nav.region_min_size=2
	nav.edge_max_error=1.1
	var source=NavigationMeshSourceGeometryData3D.new()
	NavigationServer3D.parse_source_geometry_data(nav,source,house)
	NavigationServer3D.bake_from_source_geometry_data(nav,source)
	print("NavMesh polygons ",nav.get_polygon_count())
	quit(ResourceSaver.save(nav,house.nav_path) if nav.get_polygon_count()>0 else 1)
