extends SceneTree
func _initialize():call_deferred("run")
func snap(name):
	for i in 4:await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("/tmp/"+name+".png")
func run():
	var g=load("res://game/Ashwick.tscn").instantiate()
	root.add_child(g)
	g.test_mode=true
	g.ui.page="home"
	await snap("title")
	g.settings.difficulty=0
	g.save_path="user://frames.json"
	g.begin()
	await create_timer(.5).timeout
	await snap("bedroom")
	g.player.position=Vector3(0,.05,-7)
	g.player.rotation.y=PI
	await snap("hall")
	g.queue_free()
	await create_timer(.4).timeout
	quit()
