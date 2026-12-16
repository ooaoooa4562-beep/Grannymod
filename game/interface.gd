extends Control

const IVORY=Color("f0e5c9")
const GOLD=Color("d29765")
const SHADOW=Color("101310df")
const RED=Color("812f23")
const LEVELS=["Low","Medium","High","Ultra"]
var game
var page="splash"
var previous="home"
var audio_previous="settings"
var volume_drag=""
var volume_finger=-2
var volume_tracks={}
const VOLUME_FIELDS={"Background music":"background_music","Chase music":"chase_music","Menu music":"music","Effects":"effects"}
var notice=""
var until=0
var caption=""
var fade=0.0
var look=Vector2.ZERO
var axis=Vector2.ZERO
var running=false
var fingers={}
var buttons={}
var clock=0.0
var target
var digits=""
var font=ThemeDB.fallback_font
var center=Vector2(160,560)
var menu_act=0.0
const INTRO_DURATION=10.0
var intro_clock=0.0
var intro_cues=0
var intro_sound: AudioStreamPlayer
var intro_video: VideoStreamPlayer

func setup(g):
	game=g
	process_mode=Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	# Play only on application launch, not on returning to the menu.
	if get_tree().root.has_meta("nexus_intro_seen"):
		page="home"
		if OS.has_feature("android"):print("Ashwick menu ready")
	else:
		get_tree().root.set_meta("nexus_intro_seen",true)
		intro_sound=AudioStreamPlayer.new()
		add_child(intro_sound)
		# Prefer the approved cinematic; keep the procedural intro as fallback.
		var video_path="res://Assets/Video/grandpa_intro.ogv"
		if DisplayServer.get_name()!="headless" and ResourceLoader.exists(video_path):
			var stream=load(video_path) as VideoStream
			if stream!=null:
				intro_video=VideoStreamPlayer.new()
				intro_video.stream=stream
				intro_video.expand=true
				intro_video.mouse_filter=Control.MOUSE_FILTER_IGNORE
				intro_video.volume_db=linear_to_db(maxf(.0001,game.settings.music))
				add_child(intro_video)
				intro_video.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
				intro_video.finished.connect(finish_intro)
				page="intro_video"
				intro_video.play()

func intro_hit(asset:String):
	if intro_sound==null or DisplayServer.get_name()=="headless":return
	intro_sound.stream=load("res://Assets/Audio/"+asset+".wav")
	intro_sound.volume_db=linear_to_db(maxf(.0001,game.settings.effects*.5))
	intro_sound.play()

func finish_intro():
	if page not in ["splash","intro_video"]:return
	if intro_video!=null:
		intro_video.stop()
		intro_video.hide()
		intro_video.queue_free()
		intro_video=null
	if intro_sound!=null:intro_sound.stop()
	page="home"
	reset_input()
	if OS.has_feature("android"):print("Ashwick menu ready")

func _process(dt):
	if not game:return
	clock+=dt
	if get_tree().paused:game.audio.update_music()
	if page=="intro_video":
		intro_clock+=dt
		# Fail-safe for broken video streams; normal transition uses finished.
		if intro_clock>13.0:finish_intro()
	if page=="splash":
		intro_clock=minf(INTRO_DURATION,intro_clock+dt)
		if intro_clock>=3.15 and intro_cues==0:
			intro_cues=1
			intro_hit("thunder")
		if intro_clock>=5.4 and intro_cues==1:
			intro_cues=2
			intro_hit("impact")
		if intro_clock>=INTRO_DURATION:finish_intro()
	if page in ["home","splash","difficulty","help","extras","credits"] or page=="settings" and previous=="home":
		var eye=game.player.eye
		var at=game.keeper.position
		eye.global_position=at+Vector3(.55,1.52+.022*sin(clock),-1.35)
		eye.look_at(at+Vector3(.54,1.31,0))
		if page=="splash":
			var pan=smoothstep(3.0,8.8,intro_clock)
			eye.global_position=at+Vector3(lerpf(1.75,.55,pan),lerpf(1.1,1.52,pan),lerpf(-3.2,-1.35,pan))
			eye.look_at(at+Vector3(lerpf(.05,.54,pan),1.31,0))
		if clock>menu_act:
			var next="Idle" if menu_act==0 else "Idle" if game.keeper.clip!="Idle" else "Search"
			game.keeper.animate(next)
			menu_act=clock+(5 if next=="Idle" else 2.35)
	queue_redraw()

func reset_input():
	axis=Vector2.ZERO
	look=Vector2.ZERO
	fingers.clear()
	running=false
	buttons.clear()
	volume_drag=""
	volume_finger=-2

func pause():
	game.active=false
	get_tree().paused=true
	page="pause"
	reset_input()
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE

func resume():
	page="play"
	reset_input()
	get_tree().paused=false
	game.active=true
	if not OS.has_feature("mobile") and not game.test_mode:Input.mouse_mode=Input.MOUSE_MODE_CAPTURED

func keypad(f):
	pause()
	target=f
	digits=""
	page="code"

func _input(e):
	if not game:return
	if page=="audio_settings" and volume_input(e):return
	if game.starting and page=="film":return
	if page in ["splash","intro_video"]:
		if intro_clock>=2.0:
			if e is InputEventKey and e.pressed and not e.echo:finish_intro()
			elif e is InputEventScreenTouch and e.pressed:finish_intro()
			elif e is InputEventMouseButton and e.pressed and e.button_index==MOUSE_BUTTON_LEFT:finish_intro()
		return
	if e is InputEventKey and e.pressed and not e.echo:
		if e.keycode==KEY_ESCAPE:
			if game.active:pause()
			elif page=="audio_settings":
				persist_volume()
				page=audio_previous
			elif get_tree().paused:resume()
			elif page!="film" and page!="intro_video" and page!="splash":page="home"
		elif game.active:
			var keys={KEY_E:"Use",KEY_Q:"Throw",KEY_F:"Place",KEY_C:"Crouch",KEY_R:"Fire"}
			if keys.has(e.keycode):game.player.action(keys[e.keycode])
	if e is InputEventMouseMotion and game.active:look+=e.relative*.65
	if e is InputEventMouseButton and e.pressed and e.button_index==MOUSE_BUTTON_LEFT:
		if game.active:game.player.action("Fire" if game.loot_upgrade.held_weapon() else "Use")
		else:press(e.position,-1)
	if e is InputEventScreenTouch:
		if e.pressed:press(e.position,e.index)
		else:
			match fingers.get(e.index,""):
				"Run":running=false
				"stick":axis=Vector2.ZERO
			fingers.erase(e.index)
	if e is InputEventScreenDrag:
		match fingers.get(e.index,""):
			"stick":axis=((e.position-center)/92).limit_length()
			"look":look+=e.relative

func persist_volume():
	if game.test_mode:return
	var file=FileAccess.open("user://controls.json",FileAccess.WRITE)
	if file:file.store_string(JSON.stringify(game.settings))

func set_volume(field:String,amount:float):
	if not VOLUME_FIELDS.has(field):return
	game.settings[VOLUME_FIELDS[field]]=clampf(amount,0.0,1.0)
	game.audio.update_music()

func volume_at(field:String,point:Vector2):
	var track:Rect2=volume_tracks[field]
	set_volume(field,(point.x-track.position.x)/track.size.x)

func volume_input(e):
	if e is InputEventScreenTouch:
		if e.pressed:
			for field in volume_tracks:
				if volume_tracks[field].grow(18).has_point(e.position):
					volume_drag=field
					volume_finger=e.index
					volume_at(field,e.position)
					return true
		elif volume_drag!="" and volume_finger==e.index:
			persist_volume()
			volume_drag=""
			volume_finger=-2
			return true
	if e is InputEventScreenDrag and volume_drag!="" and volume_finger==e.index:
		volume_at(volume_drag,e.position)
		return true
	if e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT:
		if e.pressed:
			for field in volume_tracks:
				if volume_tracks[field].grow(18).has_point(e.position):
					volume_drag=field
					volume_finger=-1
					volume_at(field,e.position)
					return true
		elif volume_drag!="" and volume_finger==-1:
			persist_volume()
			volume_drag=""
			volume_finger=-2
			return true
	if e is InputEventMouseMotion and volume_drag!="" and volume_finger==-1:
		volume_at(volume_drag,e.position)
		return true
	return false

func press(point,index):
	for key in buttons:
		if buttons[key].has_point(point):
			fingers[index]=key
			if game.active:
				match key:
					"Pause":pause()
					"Run":running=true
					_:game.player.action(key)
			else:click(key)
			return
	if not game.active:return
	if point.x<size.x*.4:
		fingers[index]="stick"
		axis=((point-center)/92).limit_length()
	else:fingers[index]="look"

func click(key):
	var opts=game.settings
	buttons.clear()
	game.sound("click",game.player.eye.global_position,0,0,.24)
	match key:
		"Play","Continue":
			reset_input()
			game.begin(key=="Continue")
		"Resume":resume()
		"Save & menu","Again":
			if key=="Save & menu":game.save()
			get_tree().paused=false
			get_tree().reload_current_scene()
		"Exit":get_tree().quit()
		"Settings":
			previous=page
			page="settings"
		"Audio settings":
			audio_previous=page
			page="audio_settings"
		"Back":
			if page=="code":resume()
			elif page=="audio_settings":
				persist_volume()
				page=audio_previous
			else:page=previous if page=="settings" else "home"
		"How to play":page="help"
		"Credits","Extras","Difficulty":page=key.to_lower()
		_:
			if page=="code":
				if key=="OK":
					if game.progress.solve(target.d.site,digits):
						resume()
						game.save()
						game.use(target)
					else:
						digits=""
						game.hint(game.word("Wrong code"))
				elif key=="DEL":digits=digits.left(maxi(0,digits.length()-1))
				elif digits.length()<4:digits+=key
				return
			if page=="difficulty":
				opts.difficulty=game.progress.MODES.find(key)
				game.progress.level=opts.difficulty
			match key:
				"Quality":
					opts.quality=(int(opts.quality)+1)%4
					opts.shadows=opts.quality
					opts.textures=mini(2,opts.quality)
				"Shadows":opts.shadows=(int(opts.shadows)+1)%4
				"Textures":opts.textures=(int(opts.textures)+1)%3
				"FPS":opts.fps=60 if opts.fps==30 else 90 if opts.fps==60 else 120 if opts.fps==90 else 30
				"Language":opts.ru=not opts.ru
				"Vibration":opts.vibrate=not opts.vibrate
				"Gentle scares":opts.gentle=not opts.gentle
				"Music":opts.music=step_option(opts.music,.1,0,1)
				"Effects":opts.effects=step_option(opts.effects,.1,0,1)
				"Render":opts.scale=step_option(opts.scale,.05,.6,1)
				"Buttons":opts.size=step_option(opts.size,.1,.8,1.35)
				"Sensitivity":opts.sensitivity=step_option(opts.sensitivity,.2,.4,2)
			game.audio.apply()
			if not game.test_mode:
				var file=FileAccess.open("user://controls.json",FileAccess.WRITE)
				if file:file.store_string(JSON.stringify(opts))

func step_option(x,inc,low,high):
	return low if x+inc>high+.001 else x+inc

func text(value,x,y,px=24,color=IVORY,centered=false):
	var length=font.get_string_size(str(value),HORIZONTAL_ALIGNMENT_LEFT,-1,px).x
	var pt=Vector2(x-length*.5 if centered else x,y)
	draw_string(font,pt+Vector2(2,2),str(value),HORIZONTAL_ALIGNMENT_LEFT,-1,px,Color(0,0,0,.75))
	draw_string(font,pt,str(value),HORIZONTAL_ALIGNMENT_LEFT,-1,px,color)

func button(id,x,y,w=320,h=52,custom="",marked=false):
	var box=Rect2(x,y,w,h)
	buttons[id]=box
	draw_rect(box,RED if marked else SHADOW)
	draw_rect(Rect2(x,y,3,h),GOLD if marked else RED)
	text(custom if custom!="" else game.word(id),x+18,y+h*.66,23)

func round_button(id,point,r,label):
	buttons[id]=Rect2(point-Vector2.ONE*r,Vector2.ONE*r*2)
	draw_circle(point,r,Color(.38,.13,.08,.76) if id=="Use" else Color(.07,.08,.07,.65))
	draw_arc(point,r-2,0,TAU,36,Color(IVORY,.55),1.6,true)
	text(label,point.x,point.y+6,clampi(int(r*.39),15,22),IVORY,true)

func clues():
	var msg=""
	for key in ["Front","Safe"]:
		if game.progress.installed.has("Note" if key=="Front" else "SafeCode"):
			msg+=game.word(key)+"   "+game.progress.code(key)+"       "
	return msg

func _draw():
	if not game:return
	buttons.clear()
	var x=size.x*.5
	var y=size.y*.5
	var full=Rect2(Vector2.ZERO,size)
	var opt=game.settings
	if page=="play":
		var p=game.player
		if game.car_stage!=0:
			text(game.word("Start engine" if game.car_stage==1 else "Drive out"),x,y-80,32,IVORY,true)
			if game.car_stage==2 and not game.shutter_clear():text(game.word("Open garage shutter"),x,y-38,23,GOLD,true)
			round_button("Use",Vector2(size.x-105,size.y-110),65,game.word("Start engine" if game.car_stage==1 else "Drive out"))
			button("Leave car",32,size.y-86,285,56)
			round_button("Pause",Vector2(size.x-72,60),34,"II")
			return
		if game.keeper.state=="Chase":
			for n in 6:draw_rect(full.grow(-n*9),Color(.42,.025,.02,(.16+.06*sin(clock*6))*(1-n/6.0)),false,18)
		draw_circle(size*.5,3,IVORY)
		text(p.prompt,x,y+54,23,IVORY,true)
		text(game.word("Day")+"  "+str(game.progress.day),42,53)
		if p.held:text(game.word(p.held.get_meta("id"))+("  /  "+str(game.loot_upgrade.ammo()) if game.loot_upgrade.held_weapon() else ""),42,87,24,GOLD)
		if game.front_exit!=null and p.position.distance_to(game.front_exit.base.origin)<3.5:
			var rows=game.front_status()
			var panel_x=size.x*.5-146
			draw_rect(Rect2(panel_x,22,292,33+rows.size()*24),SHADOW)
			text(game.word("Front escape"),panel_x+12,44,19,GOLD)
			for i in rows.size():
				var row=rows[i]
				text(("✓  " if row[1] else "–  ")+row[0],panel_x+12,68+i*24,17,Color("a4d39a") if row[1] else IVORY)
		if game.car_exit!=null and p.position.distance_to(game.car_exit.body.position)<4.0:
			var car_rows=game.car_status()
			var car_panel_x=size.x*.5-146
			draw_rect(Rect2(car_panel_x,22,292,33+car_rows.size()*24),SHADOW)
			text(game.word("Car escape"),car_panel_x+12,44,19,GOLD)
			for i in car_rows.size():
				var car_row=car_rows[i]
				text(("✓  " if car_row[1] else "–  ")+car_row[0],car_panel_x+12,68+i*24,17,Color("a4d39a") if car_row[1] else IVORY)
		if (game.tunnel_exit!=null and p.position.distance_to(game.tunnel_exit.base.origin)<3.5) or (game.tunnel_hatch!=null and p.position.distance_to(game.tunnel_hatch.base.origin)<3.5):
			var tunnel_rows=game.tunnel_status()
			var tunnel_x=size.x*.5-146
			draw_rect(Rect2(tunnel_x,22,292,33+tunnel_rows.size()*24),SHADOW)
			text(game.word("Tunnel escape"),tunnel_x+12,44,19,GOLD)
			for i in tunnel_rows.size():
				var row=tunnel_rows[i]
				text(("✓  " if row[1] else "–  ")+row[0],tunnel_x+12,68+i*24,17,Color("a4d39a") if row[1] else IVORY)
		if (game.gate_exit!=null and p.position.distance_to(game.gate_exit.base.origin)<3.5) or (game.gate_dynamo!=null and p.position.distance_to(game.gate_dynamo.base.origin)<3.5):
			var gate_rows=game.gate_status()
			var gate_x=size.x*.5-146
			draw_rect(Rect2(gate_x,22,292,33+gate_rows.size()*24),SHADOW)
			text(game.word("Gate escape"),gate_x+12,44,19,GOLD)
			for i in gate_rows.size():
				var row=gate_rows[i]
				text(("✓  " if row[1] else "–  ")+row[0],gate_x+12,68+i*24,17,Color("a4d39a") if row[1] else IVORY)
		center=Vector2(162,size.y-158)
		if OS.has_feature("mobile") or DisplayServer.is_touchscreen_available() or game.test_mode:
			round_button("Pause",Vector2(size.x-72,60),34,"II")
			var r=48*opt.size
			if p.hidden==null:
				draw_circle(center,107,Color(IVORY,.12))
				draw_arc(center,107,0,TAU,64,Color(IVORY,.44),2,true)
				draw_circle(center+axis*83,39,Color(IVORY,.57))
				round_button("Run",Vector2(size.x-98,size.y-98-2.55*r),r,game.word("Run"))
				round_button("Crouch",Vector2(size.x-98-2.55*r,size.y-98),r,game.word("Crouch"))
				if game.loot_upgrade.held_weapon():round_button("Fire",Vector2(size.x-98-5*r,size.y-98-2.55*r),r,game.word("Fire"))
				if p.held:
					round_button("Throw",Vector2(size.x-98-2.55*r,size.y-98-2.55*r),r,game.word("Throw"))
					round_button("Place",Vector2(size.x-98-5*r,size.y-98),r,game.word("Place"))
			round_button("Use",Vector2(size.x-98,size.y-98),r*1.17,game.word("Leave" if p.hidden!=null else "Use"))
	elif page=="intro_video":
		draw_rect(full,Color.BLACK)
	elif page=="splash":
		draw_intro(full)
	elif page in ["film","result"]:
		draw_rect(full,Color(.01,.009,.007,fade if page=="film" else 1))
		text(caption,x,y,48,IVORY,true)
		if page=="result":button("Again",x-132,y+128,264,63,game.word("Back"))
	elif page=="home":
		draw_rect(full,Color(0,0,0,.16))
		draw_polygon(PackedVector2Array([Vector2.ZERO,Vector2(size.x*.62,0),Vector2(size.x*.62,size.y),Vector2(0,size.y)]),PackedColorArray([Color(0,0,0,.78),Color.TRANSPARENT,Color.TRANSPARENT,Color(0,0,0,.78)]))
		var left=size.x*.073
		text("GRANDPA",left,112,77)
		text("N O    E S C A P E",left+7,161,29,GOLD)
		var row=0
		for key in ["Play","Continue","Difficulty","Settings","How to play","Extras","Credits","Exit"]:
			if key=="Continue" and not FileAccess.file_exists(game.save_path):continue
			button(key,left+6,198+row*59,340,51,"",key=="Play")
			row+=1
		text("NEXUS PRODUCTION   /   0.3.0",size.x-334,size.y-33,17)
	else:
		draw_rect(full,Color(.011,.014,.015,.84))
		if page!="pause":button("Back",39,40,195)
		match page:
			"pause":
				for i in 4:button(["Resume","Settings","Audio settings","Save & menu"][i],x-170,y-175+i*78,340,64)
				text(clues(),x,y+175,24,GOLD,true)
			"difficulty":
				for i in 6:button(game.progress.MODES[i],x-180,y-252+i*84,360,65,"",i==opt.difficulty)
			"settings":
				var fields={"Quality":game.word(LEVELS[int(opt.quality)]),"FPS":opt.fps,"Shadows":game.word(LEVELS[int(opt.shadows)]),"Textures":game.word(LEVELS[int(opt.textures)]),"Render":opt.scale,"Sensitivity":opt.sensitivity,"Buttons":opt.size,"Audio settings":"","Effects":opt.effects,"Language":"Русский" if opt.ru else "English","Vibration":game.word("On" if opt.vibrate else "Off"),"Gentle scares":game.word("On" if opt.gentle else "Off")}
				var i=0
				for key in fields:
					button(key,x-493+500*(i%2),y-209+floori(i*.5)*84,478,67,game.word(key)+"    /    "+str(fields[key]))
					i+=1
			"audio_settings":
				text(game.word("Audio settings"),x,102,40,IVORY,true)
				volume_tracks.clear()
				var i=0
				for field in VOLUME_FIELDS:
					var gain=float(opt.get(VOLUME_FIELDS[field],.35))
					var yy=174+i*105
					var left=x-minf(280,size.x*.32)
					var width=minf(560,size.x*.64)
					text(game.word(field),left,yy,24,IVORY)
					text(str(roundi(gain*100))+"%",left+width-70,yy,24,GOLD)
					var track=Rect2(left,yy+19,width,13)
					volume_tracks[field]=track
					draw_rect(track,SHADOW)
					draw_rect(Rect2(track.position,Vector2(width*gain,13)),GOLD)
					draw_circle(Vector2(left+width*gain,yy+25.5),12,IVORY)
					i+=1
			"code":
				text(digits.rpad(4,"_"),x,94,48,IVORY,true)
				for i in 12:
					var key=["1","2","3","4","5","6","7","8","9","DEL","0","OK"][i]
					button(key,x-182+i%3*124,136+floori(i/3.0)*103,111,88,key)
				text(clues(),x,605,26,GOLD,true)
			"help":
				var lines=["Левый палец — ходьба, правый — обзор. В руках один предмет.","Наведитесь на замок и примените деталь. Коды хранятся в паузе.","Присядьте, чтобы идти тише. Прячьтесь вне поля зрения смотрителя.","Медальон и медвежонок в детской подарят шестой день."] if opt.ru else ["Move on the left, look on the right. Carry one object.","Aim at a lock to use an item. Check pause for codes.","Crouch for quiet steps. Hide out of the keeper’s sight.","Bring the medal and bear to the nursery for a sixth day."]
				for i in lines.size():text(lines[i],x,y-123+i*60,26,IVORY,true)
				text("WASD   /   Shift   /   C   /   E   /   Q   /   F   /   Esc",x,y+173,25,GOLD,true)
			"credits":
				text("NEXUS PRODUCTION",x,y-30,50,IVORY,true)
				text("ASHWICK   /   GODOT 4.7.2   /   0.3.0",x,y+43,24,GOLD,true)
			"extras":
				var i=0
				for route in game.progress.EXITS:
					text(game.word(route),x,160+i*125,30,GOLD,true)
					var names=[]
					for item in game.progress.world.needs[route]+game.progress.EXITS[route]:names.append(game.word(item))
					text("   /   ".join(names),x,208+i*125,23,IVORY,true)
					i+=1
	if page=="play" and game.loot_upgrade.notice_left>0:
		draw_rect(Rect2(0,y-65,size.x,130),Color(0,0,0,.78))
		text(game.word("Keeper absent 2 minutes"),x,y,29,IVORY,true)
	elif until>Time.get_ticks_msec():text(notice,x,size.y-55,24,GOLD,true)

# Cinematic drawn at viewport resolution: no video decoder or extra media.
func draw_intro(full:Rect2):
	var t=intro_clock
	var x=size.x*.5
	var y=size.y*.5
	var reveal=smoothstep(3.0,4.7,t)
	var blackout=smoothstep(8.8,10.0,t)
	draw_rect(full,Color(.007,.006,.008,lerpf(1.0,.48,reveal)))
	var bar=size.y*.10
	draw_rect(Rect2(0,0,size.x,bar),Color(.004,.003,.005))
	draw_rect(Rect2(0,size.y-bar,size.x,bar),Color(.004,.003,.005))
	# Slow deterministic ember movement; no flashing effects.
	for i in 30:
		var px=fposmod(float(i)*163.73+t*(4.0+float(i%5)),size.x)
		var py=bar+fposmod(float(i)*79.31-t*(6.0+float(i%4)),maxf(1.0,size.y-2*bar))
		var alpha=.09+.12*(.5+.5*sin(float(i)*2.1+t*.8))
		draw_circle(Vector2(px,py),1.0+float(i%3)*.45,Color(.68,.26,.12,alpha))
	var studio=smoothstep(.35,1.2,t)*(1.0-smoothstep(2.25,3.35,t))
	if studio>.001:
		var scale_factor=lerpf(.85,1.0,smoothstep(.35,2.0,t))
		var reach=44.0*scale_factor
		var c=Vector2(x,y-56)
		var ink=Color(GOLD,studio)
		var trace=smoothstep(.45,1.4,t)
		draw_line(c+Vector2(-reach,-reach),c+Vector2(lerpf(-reach,reach,trace),lerpf(-reach,reach,trace)),ink,6.0,true)
		draw_line(c+Vector2(reach,-reach),c+Vector2(lerpf(reach,-reach,trace),lerpf(-reach,reach,trace)),ink,6.0,true)
		text("N E X U S",x,y+31,40,Color(IVORY,studio),true)
		text("P R O D U C T I O N",x,y+65,19,Color(GOLD,studio),true)
	var title_alpha=smoothstep(5.0,6.05,t)*(1.0-blackout)
	if title_alpha>.001:
		var drift=lerpf(21.0,0.0,smoothstep(5.0,7.0,t))
		var headline=clampi(int(size.x*.09),52,122)
		text("GRANDPA",x,y+drift,headline,Color(IVORY,title_alpha),true)
		var length=size.x*.26*smoothstep(5.35,7.1,t)
		draw_rect(Rect2(x-length*.5,y+27,length,2.0),Color(RED,title_alpha))
		text("N O   E S C A P E",x,y+69,30,Color(GOLD,title_alpha),true)
		text("FIVE DAYS. ONE WAY OUT.",x,y+118,19,Color(IVORY,title_alpha*.72),true)
	if t>=2.0 and t<9.0:
		text("Коснись, чтобы пропустить" if game.settings.ru else "Tap to skip",x,size.y-24,17,Color(IVORY,.50),true)
	if blackout>0.0:draw_rect(full,Color(0,0,0,blackout))
