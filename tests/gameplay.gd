extends SceneTree

var errors=0
var checks=0
var game
func check(ok,msg):
	checks+=1
	if not ok:
		printerr("FAIL ",msg)
		errors+=1

func _initialize():call_deferred("run")

func touch(index,pos,pressed):
	var e=InputEventScreenTouch.new()
	e.index=index
	e.position=pos
	e.pressed=pressed
	game.ui._input(e)

func rules():
	var p=load("res://game/progress.gd").new()
	check(p.world.items.size()==42 and p.world.locks.size()==49,"migration")
	for n in 10000:
		if not p.deal(n) or not p.reachable(p.deck) or p.deck[7]=="" or p.deck[41]=="" or p.deck[42]=="" or p.deck[43]=="":
			check(false,"unreachable seed "+str(n))
			break
	var bad=p.deck.duplicate()
	var safe=bad.find("SafeKey")
	bad[safe]=bad[7]
	bad[7]="SafeKey"
	check(not p.reachable(bad),"self-lock")
	var duplicate=p.deck.duplicate()
	var first=duplicate.find("MainKey")
	duplicate[first]="SafeKey"
	check(not p.reachable(duplicate),"duplicate item layout rejected")
	check(not p.reachable([]),"empty layout rejected")
	check(not p.restore({"seed":1,"level":2,"day":1,"installed":[],"codes":{}}),"invalid save rejected")
	for rank in 6:
		p.level=rank
		p.installed.clear()
		p.unlocked.clear()
		for route in p.EXITS: check(not p.ready(route),route+" initially open")
		for site in p.world.needs:
			for item in p.world.needs[site]:
				check(not p.ready(site),site+" missing "+item)
				p.installed[item]=true
			if site in ["Front","Safe"]:
				check(not p.solve(site,"invalid") and p.solve(site,p.code(site)),"code "+site)
			check(p.ready(site),"complete "+site)
		for route in p.EXITS:
			check(p.blocking(route)=="",route)
			for dependency in p.EXITS[route]:
				var id=p.world.needs[dependency][0]
				p.installed.erase(id)
				check(p.blocking(route)==dependency,route+" dependency")
				p.installed[id]=true
	p.day=5
	check(p.advance() and p.day==6 and not p.advance(),"bonus")
	p.day=5
	p.installed.clear()
	check(not p.advance(),"five days")
	print("10000 placements, cycle rejection, six difficulties, four endings")

func rig():
	var k=game.keeper
	check(k.skeleton.get_bone_count()==12,"skeleton")
	var mesh=k.model.find_children("*","MeshInstance3D")[0]
	check(mesh.mesh.get_surface_count()==17,"materials")
	check(k.clips.get_animation_list().size()==21,"animations")
	for clip in k.clips.get_animation_list():
		var anim=k.clips.get_animation(clip)
		var motion=false
		for tr in anim.get_track_count():
			if anim.track_get_key_count(tr)<2:continue
			var val=anim.track_get_key_value(tr,0)
			for idx in anim.track_get_key_count(tr):
				if val!=anim.track_get_key_value(tr,idx):
					motion=true
					break
			if motion:break
		check(motion,clip+" static")
		k.animate(clip)
		k.tree.advance(.21)
		check(k.tree.get("parameters/motion/current_state")==clip,"blend "+clip)

func run():
	rules()
	game=load("res://game/Ashwick.tscn").instantiate()
	root.add_child(game)
	game.test_mode=true
	game.save_path="user://ci-test.json"
	await process_frame
	rig()
	game.settings.difficulty=0
	game.begin()
	await create_timer(.55).timeout
	var p=game.player
	var k=game.keeper
	var h=game.house
	check(game.active and not k.visible,"practice")
	var old_gain=game.settings.background_music
	game.ui.pause()
	game.ui.click("Audio settings")
	check(game.ui.page=="audio_settings" and paused,"audio controls available during game")
	game.ui.set_volume("Background music",0.0)
	check(game.audio.music_gain("background")==0.0,"background mute")
	game.ui.set_volume("Background music",.7)
	check(is_equal_approx(game.audio.music_gain("background"),.385),"live background volume")
	game.ui.set_volume("Background music",old_gain)
	var bg=game.audio.songs["background"]
	if ResourceLoader.exists("res://Assets/Audio/background_custom.ogg"):
		check(bg.stream!=null and bg.stream.loop,"background loops")
	game.ui.click("Back")
	check(game.ui.page=="pause","return to pause from sound settings")
	game.ui.resume()
	check(game.active and not paused,"resume after sound adjustment")
	check(abs(p.position.y-3.6)<.07,"bedroom floor")
	check(h.sockets.size()==49 and game.loot.size()==42,"spawn")
	for item in game.loot:
		check(item.position.y> -3.65 and item.position.distance_to(item.get_meta("home").origin)<.55,item.name+" fell")
		p.acquire(item)
		if p.held:
			check(p.held.freeze and p.held==item,"pickup")
			p.release(true)
			check(not item.freeze and item.linear_velocity.length()>7,"throw")
			item.transform=item.get_meta("home")
			item.linear_velocity=Vector3.ZERO
	game.save()
	var journal=JSON.parse_string(FileAccess.get_file_as_string(game.save_path))
	var copy=load("res://game/progress.gd").new()
	check(copy.restore(journal) and copy.deck==game.progress.deck and copy.installed==game.progress.installed,"save")
	check(p.aim.enabled,"interaction ray enabled")
	var held_item=game.loot.filter(func(o):return is_instance_valid(o) and not o.is_queued_for_deletion() and not o.has_meta("sealed") and o.get_meta("id") not in ["Cells","Torch"])[0]
	p.acquire(held_item)
	var held_id=held_item.get_meta("id")
	game.save()
	var held_record=JSON.parse_string(FileAccess.get_file_as_string(game.save_path))
	check(held_record.loot.has(held_id),"held item retained in save")
	var home=held_item.get_meta("home").origin
	check(h.vec(held_record.loot[held_id]).is_equal_approx(home),"held item saved at recoverable home")
	p.release(false)
	held_item.global_transform=held_item.get_meta("home")
	held_item.linear_velocity=Vector3.ZERO
	held_item.sleeping=false
	game.begin()
	check(game.loot.size()<=42,"duplicate start ignored")
	touch(0,game.ui.center+Vector2(0,-90),true)
	touch(1,Vector2(812,288),true)
	var drag=InputEventScreenDrag.new()
	drag.index=1
	drag.relative=Vector2(36,4)
	game.ui._input(drag)
	check(game.ui.axis.y<-.9 and game.ui.look.x==36,"simultaneous input")
	touch(0,Vector2.ZERO,false)
	touch(1,Vector2.ZERO,false)
	p.action("Crouch")
	check(p.crouch,"crouch")
	p.action("Crouch")
	for f in h.fixtures:
		if f.d.kind=="Hide":
			p.hide_in(f)
			check(p.hidden==f,"hide "+f.d.n)
			p.action("Use")
			p._physics_process(.2)
			check(p.hidden==null,"leave "+f.d.n)
		if f.d.kind in ["Door","Drawer","Cupboard"]:
			h.toggle(f,true,true)
			check(f.part.transform!=f.rest,f.d.n+" open")
			h.toggle(f,false,true)
			check(f.part.transform==f.rest,f.d.n+" close")
	await physics_frame
	game.progress.level=2
	k.begin()
	k.position=Vector3(0,.05,-8)
	k.rotation.y=0
	k.state="Idle"
	k.timer=5
	p.position=Vector3(0,.05,-11)
	await physics_frame
	check(k.clear_sight(p.position+Vector3.UP*1.6),"view")
	check(not k.clear_sight(Vector3(0,1,-17)),"wall")
	k.state="Idle"
	k.score=7
	k.hear(Vector3(0,0,-10),12,2)
	check(k.state=="Idle","ignore weaker noise")
	k.score=0
	k.hear(Vector3(0,0,-10),12,4)
	check(k.state=="Investigate","hearing")
	k.brain=0
	await create_timer(.22).timeout
	check(k.state=="Chase","chase")
	k.stun()
	check(k.state=="Stunned","stun")
	k.timer=.01
	await create_timer(.15).timeout
	check(k.state=="Recover","recovery")
	game.active=false
	for f in h.fixtures:
		if f.d.site=="Tunnel":h.toggle(f,true,true)
	await physics_frame
	await walk_stairs()
	DirAccess.remove_absolute(game.save_path)
	game.queue_free()
	await create_timer(.18).timeout
	print("Checks ",checks," failures ",errors)
	quit(1 if errors else 0)

func walk_stairs():
	var p=game.player
	for ramp in game.house.stairs:
		var along=Vector3(ramp.basis.z.x,0,ramp.basis.z.z).normalized()
		var length=7 if ramp.origin.x>7 and ramp.origin.y>0 else 9
		for direction in [1,-1]:
			var start=ramp.origin-along*direction*(length*.5+.56)+Vector3.UP*(.18-direction*1.8)
			p.position=start
			p.velocity=Vector3.ZERO
			for i in 190:
				await physics_frame
				p.velocity=along*direction*4+Vector3.DOWN*.8
				p.move_and_slide()
				if (p.position-start).dot(along*direction)>length+.92:break
			check(abs(p.position.y-start.y-direction*3.6)<.24,"stairs "+str(ramp.origin,direction,p.position))
			print("walk ",start," -> ",p.position)
