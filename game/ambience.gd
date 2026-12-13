extends Node3D

var game
var env=Environment.new()
var moon=DirectionalLight3D.new()
var lamps=[]
var channels=[]
var songs={}
var samples={}
var cursor=0
var tick=0.0
var weather=0.0
var breath=0.0
var dust=CPUParticles3D.new()
var frame_time=0.0
var frames=0

func setup(g):
	game=g
	var world=WorldEnvironment.new()
	add_child(world)
	world.environment=env
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color("212631")
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("b8c8df")
	env.fog_enabled=true
	env.fog_light_color=Color("656977")
	env.fog_light_energy=.46
	add_child(moon)
	moon.rotation_degrees=Vector3(-46,28,0)
	moon.light_color=Color("acc6ff")
	moon.light_energy=.24
	moon.directional_shadow_max_distance=26
	for i in 5:
		var lamp=OmniLight3D.new()
		lamp.light_color=Color("ffbd80")
		lamp.omni_range=7
		lamp.omni_attenuation=1.25
		add_child(lamp)
		lamps.append(lamp)
	dust.amount=72
	dust.lifetime=5
	dust.mesh=SphereMesh.new()
	dust.mesh.radius=.004
	dust.mesh.height=.008
	dust.mesh.radial_segments=5
	dust.mesh.rings=2
	dust.emission_shape=CPUParticles3D.EMISSION_SHAPE_BOX
	dust.emission_box_extents=Vector3(2.5,1.4,2.5)
	dust.gravity=Vector3(.008,-.039,0)
	dust.initial_velocity_max=.09
	add_child(dust)
	for i in 18:
		var channel=AudioStreamPlayer3D.new()
		channel.unit_size=2.1
		add_child(channel)
		channels.append(channel)
	for id in ["menu","chase"]:
		var music=AudioStreamPlayer.new()
		music.stream=load("res://Assets/Audio/"+id+".wav")
		music.finished.connect(music.play)
		add_child(music)
		music.volume_db=-80
		if DisplayServer.get_name()!="headless":music.play()
		songs[id]=music
	apply()

func apply():
	var options=game.settings
	Engine.max_fps=int(options.fps)
	get_viewport().scaling_3d_scale=options.scale
	get_viewport().use_occlusion_culling=true
	moon.shadow_enabled=options.shadows>=2
	moon.directional_shadow_max_distance=12+7*options.shadows
	lamps[0].shadow_enabled=options.shadows>=3
	dust.visible=options.quality>0
	var night=game.progress.level>=4
	env.ambient_light_energy=.14 if night else .27
	env.fog_density=.059 if night else .024
	for m in game.house.materials.values():
		m.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC if options.textures>=2 else BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS if options.textures==1 else BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS

func _exit_tree():
	for player in channels+ songs.values():
		player.stop()
		player.stream=null

func play(id,at,volume):
	if not samples.has(id):samples[id]=load("res://Assets/Audio/"+id+".wav")
	var ch=channels[cursor]
	cursor=(cursor+1)%channels.size()
	ch.position=at
	ch.stream=samples[id]
	ch.max_distance=30
	ch.pitch_scale=randf_range(.92,1.08)*(.78 if game.progress.level==5 else 1.0)
	ch.volume_db=linear_to_db(max(.0001,volume*game.settings.effects*game.transmission(at,game.player.position)))
	if DisplayServer.get_name()!="headless":ch.play()

func _process(dt):
	if not game:return
	var camera=game.player.eye
	frame_time+=dt
	frames+=1
	if frame_time>2:
		var change=-.04 if frames/frame_time<Engine.max_fps*.84 else .02
		get_viewport().scaling_3d_scale=clampf(get_viewport().scaling_3d_scale+change,.55,game.settings.scale)
		frames=0
		frame_time=0
	tick-=dt
	if tick>0:return
	tick=.24
	var eye=camera.global_position
	dust.position=eye-camera.global_basis.z*2
	var lights=game.house.lamps.duplicate()
	lights.sort_custom(func(a,b):return eye.distance_squared_to(a)<eye.distance_squared_to(b))
	for i in lamps.size():
		var light=lamps[i]
		light.visible=i<=game.settings.quality+1 and eye.distance_to(lights[i])<10
		light.position=lights[i]
		light.light_energy=.12 if randf()<.036 else 1.18
		if i==0 and game.ui.page in ["home","splash"]:
			light.position=game.keeper.position+Vector3(-.68,1.98,-.97)
			light.light_energy=1.35
			light.visible=true
	var chase=game.active and game.keeper.state=="Chase"
	for id in songs:
		var weight=.55 if (id=="chase")==chase else 0
		if game.active and id=="menu":weight*=.32
		var gain=max(.0001,weight*game.settings.music)
		songs[id].volume_db=linear_to_db(lerpf(db_to_linear(songs[id].volume_db),gain,.54))
	if not game.active:return
	weather-=tick
	breath-=tick
	if weather<0:
		weather=randf_range(7,15)
		play(["thunder","wind"].pick_random(),eye+Vector3(0,1,-5),.6)
	if breath<0:
		breath=3.8 if chase else 9
		play("breath",eye,.48 if chase else .13)
