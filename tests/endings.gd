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
				for digit in g.progress.code(site):g.ui.click(digit)
				g.ui.click("OK")
		check(g.ui.page=="film","cinematic "+ending)
		await create_timer(3.6).timeout
		check(g.ui.page=="result" and not FileAccess.file_exists(FILE),"result "+ending)
		print(ending," ",g.ui.caption)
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
