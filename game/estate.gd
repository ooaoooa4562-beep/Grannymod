extends Node3D

# Layer 1: architecture. 2: hinges and mechanisms. 4: physics props.
# 8: explorer. 16: Keeper. Original local axes and metres are retained.
const COLORS = {"Oak":"a57950","Rust":"855d43","Plaster":"bbb9aa","Paper":"aaa37a","Cloth":"884e49","Glass":"67869b","Soot":"292728","Brass":"efb94e","Moss":"506745","Amber":"ffb957"}
var materials={}
var primitives={}
var batches={}
var rooms=[]
var lighting={}
var light_points=[]
var baking=false

var vermin=[]
var fixtures=[]
var bodies={}
var sockets=[]
var lamps=[]
var hazards=[]
var stairs=[]
var patrol=[]
var data
var solid=StaticBody3D.new()
var region=NavigationRegion3D.new()
var crates=[]
var curtains=[]
var game
var transforms=[]
var nav_path="res://data/paths.res"

func light_key(p):
	return "%d,%d,%d"%[roundi(p.x*20),roundi(p.y*20),roundi(p.z*20)]

static func vec(a):
	return Vector3(a[0],a[1],a[2])

static func local(d):
	return Transform3D(Basis.from_euler(vec(d.r)*PI/180.0),vec(d.p))

func material(key):
	if materials.has(key): return materials[key]
	var mat=StandardMaterial3D.new()
	mat.albedo_color=Color(COLORS[key])
	mat.roughness=0.88
	mat.vertex_color_use_as_albedo=true
	if key in ["Oak","Rust","Plaster","Cloth","Glass","Paper"]:
		mat.albedo_texture=load("res://Assets/Textures/"+key+".png")
		mat.uv1_triplanar=true
		mat.uv1_world_triplanar=true
		mat.uv1_scale=Vector3.ONE*(0.35 if key=="Paper" else 0.5)
	if key in ["Brass","Rust"]: mat.metallic=0.32
	if key in ["Glass","Amber"]:
		mat.emission_enabled=true
		mat.emission=mat.albedo_color
		mat.emission_energy_multiplier=1.7 if key=="Amber" else 0.28
	materials[key]=mat
	return mat

func primitive(d):
	var key=d.m+d.shape
	if not primitives.has(key):
		var m
		match d.shape:
			"Cylinder":
				m=CylinderMesh.new()
				m.height=1
				m.radial_segments=12
				m.rings=1
			"Sphere":
				m=SphereMesh.new()
				m.radial_segments=14
				m.rings=7
			_: m=BoxMesh.new()
		m.material=material(d.m)
		primitives[key]=m
	return primitives[key]

func collision(body, t, size):
	var c=CollisionShape3D.new()
	c.shape=BoxShape3D.new()
	c.shape.size=size
	c.transform=t
	body.add_child(c)
	return c

func visual(body,d,t):
	var m=MeshInstance3D.new()
	m.mesh=primitive(d)
	m.transform=t.scaled_local(vec(d.s))
	m.name=d.n
	body.add_child(m)
	return m

func structure(d,t):
	var size=vec(d.s)
	if d.l!=2: collision(solid,t,size)
	if d.n=="Guard": return
	if d.n=="Continuous slope": stairs.append(t)
	if d.l==0 and size.y>2.8 and max(size.x,size.z)>2:
		var oc=OccluderInstance3D.new()
		oc.occluder=BoxOccluder3D.new()
		oc.occluder.size=size*0.96
		oc.transform=t
		add_child(oc)
	var zone=(t.origin/Vector3(9,3.6,9)).round()
	var detail=1 if size.length()<0.75 else 0
	var key=str(zone,d.m,d.shape,detail)
	if not batches.has(key): batches[key]=[primitive(d),detail,[]]
	batches[key][2].append(t.scaled_local(size))

func flush():
	for b in batches.values():
		var m=MultiMeshInstance3D.new()
		m.multimesh=MultiMesh.new()
		m.multimesh.transform_format=MultiMesh.TRANSFORM_3D
		m.multimesh.mesh=b[0]
		m.multimesh.use_colors=true
		m.multimesh.instance_count=b[2].size()
		for i in b[2].size():
			var t=b[2][i]
			m.multimesh.set_instance_transform(i,t)
			if baking: light_points.append(t.origin)
			var energy=lighting.get(light_key(t.origin),0.0)
			var ambient=.95 if t.origin.z>14 else .7
			m.multimesh.set_instance_color(i,Color(ambient+energy*.48,ambient+energy*.32,ambient+energy*.19))
		if b[1]:
			m.visibility_range_end=14
			m.visibility_range_end_margin=1
			m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(m)
	batches.clear()

func make_device(d,t):
	var body=AnimatableBody3D.new()
	body.name=d.n
	body.sync_to_physics=false
	body.collision_layer=2
	body.collision_mask=0
	add_child(body)
	body.transform=t
	var f={"d":d,"body":body,"base":t,"part":null,"open":d.kind=="Clock","timer":0.0}
	fixtures.append(f)
	bodies[body]=f
	if d.n=="Curtain": curtains.append(f)
	return f

func assemble(layout,bake=false):
	data=layout
	baking=bake
	if not bake and FileAccess.file_exists("res://data/light.json"):
		lighting=JSON.parse_string(FileAccess.get_file_as_string("res://data/light.json"))
	add_child(solid)
	add_child(region)
	for a in data.stops: patrol.append(vec(a))
	var owners=[]
	var moving={}
	for i in int(data.count):
		var d=data.nodes[i]
		var p=int(d.parent)
		var t=local(d)
		var host=null
		if p>=0:
			t=transforms[p]*t
			host=owners[p]
		transforms.append(t)
		if d.n.begins_with("Socket "): sockets.append(t)
		if d.n=="Duct" and d.has("m"):
			d.p[1]*=1.22
			t=transforms[p]*local(d)
			if d.s[1]>.5:d.s[1]*=1.22
		if d.n=="Pendant": lamps.append(t.origin-Vector3.UP*0.25)
		if p<0 and abs(t.origin.x)==8 and d.n!="Stairs":rooms.append([d.n,t])
		if d.n=="Vermin":
			host=Node3D.new()
			add_child(host)
			host.transform=t
			vermin.append([host,t.origin])
		if d.has("danger"): hazards.append({"kind":d.danger,"pos":t.origin,"cool":0.0})
		if d.has("kind"):
			var f=make_device(d,t)
			host=f.body
			if d.moving>=0: moving[int(d.moving)]=f
		if moving.has(i):
			var f=moving[i]
			host=AnimatableBody3D.new()
			host.sync_to_physics=false
			host.collision_layer=2
			host.collision_mask=0
			add_child(host)
			host.transform=t
			f.part=host
			f.rest=t
			bodies[host]=f
			if d.n=="Static": host.visible=false
		# The original wheel meshes are siblings of the Car fixture.
		# Attach them to its moving body instead of the static house batches.
		if p>=0 and d.has("m") and d.n=="Turned" and data.nodes[p].n=="Hearth estate":
			for fixture in fixtures:
				if fixture.d.site=="Car":
					host=fixture.body
					break
		owners.append(host)
		if not d.has("m"): continue
		# Split the original orchard floor so the new tunnel ramp has a real opening.
		if p>=0 and data.nodes[p].n=="Orchard" and d.n=="Joinery" and t.origin.is_equal_approx(Vector3(8,-.16,30)) and vec(d.s).is_equal_approx(Vector3(4,.32,8)):
			tunnel_block(Vector3(6.45,-.16,30),Vector3(.9,.32,8),"Moss")
			tunnel_block(Vector3(9.55,-.16,30),Vector3(.9,.32,8),"Moss")
			tunnel_block(Vector3(8,-.16,26.25),Vector3(2.2,.32,.5),"Moss")
			continue
		if d.l==9:
			var crate=RigidBody3D.new()
			crate.mass=5
			crate.collision_layer=4
			crate.collision_mask=31
			crate.transform=t
			crate.freeze=d.n=="Loose"
			add_child(crate)
			visual(crate,d,Transform3D.IDENTITY)
			collision(crate,Transform3D.IDENTITY,vec(d.s))
			crates.append(crate)
			if crate.freeze: hazards.back().loose=crate
		elif host!=null:
			var relative=host.transform.affine_inverse()*t
			var mesh=visual(host,d,relative)
			if bodies.has(host) and bodies[host].d.site=="Car":
				if d.n=="Turned": 
					if not bodies[host].has("wheels"):bodies[host].wheels=[]
					bodies[host].wheels.append(mesh)
				if d.n=="Lamp" and d.m=="Amber":
					if not bodies[host].has("headlights"):bodies[host].headlights=[]
					bodies[host].headlights.append(mesh)
			if d.n=="Barricade": bodies[host].board=mesh
			if d.n=="Lock" and bodies.has(host) and bodies[host].d.site=="Front": bodies[host].front_lock=mesh
			if d.n=="Lock" and bodies.has(host) and bodies[host].d.site=="Gate": bodies[host].gate_lock=mesh
			if d.l!=2 and d.n not in ["Static","Barricade"]:
				collision(host,relative,vec(d.s))
			if bodies.has(host) and (bodies[host].d.kind in ["Hide","Television"] or bodies[host].d.site=="Car"):
				host.collision_layer=1
		else: structure(d,t)
	trim()
	build_tunnel()
	build_gate_road()
	flush()
	if not bake: region.navigation_mesh=load(nav_path)

func tunnel_block(pos:Vector3,size:Vector3,mat:String,angle:float=0.0,decor:bool=false):
	structure({"n":"Tunnel masonry","shape":"Cube","m":mat,"s":[size.x,size.y,size.z],"l":2 if decor else 0},Transform3D(Basis(Vector3.RIGHT,angle),pos))

func build_tunnel():
	# The doorway at (8,0,26.2) leads into a six-metre ramp and a covered passage.
	# Floor top drops from zero to -2.7, leaving standing clearance under the yard.
	var angle=atan2(2.7,6.0)
	tunnel_block(Vector3(8,-1.46,29.5),Vector3(2.2,.24,sqrt(36.0+7.29)), "Plaster",angle)
	tunnel_block(Vector3(8,-2.82,38.15),Vector3(2.2,.24,11.3),"Plaster")
	for side in [-1,1]:
		tunnel_block(Vector3(8+side*1.16,-.9,29.5),Vector3(.28,3.7,6.0),"Plaster")
		tunnel_block(Vector3(8+side*1.16,-1.49,38.15),Vector3(.28,2.6,11.3),"Plaster")
	tunnel_block(Vector3(8,-.13,38.15),Vector3(2.55,.26,11.3),"Plaster")
	# Low crossbeam: clearance 1.2 m; standing player must crouch.
	tunnel_block(Vector3(8,-1.27,36.0),Vector3(2.2,.46,.72),"Rust")
	tunnel_block(Vector3(8,-1.49,43.65),Vector3(2.5,2.6,.25),"Plaster")
	for z in [33.5,37.6,41.0]:
		tunnel_block(Vector3(8.85,-.49,z),Vector3(.24,.18,.3),"Amber",0,true)
		if not baking:
			var lamp=OmniLight3D.new()
			lamp.position=Vector3(8.68,-.65,z)
			lamp.light_color=Color("ffc788")
			lamp.light_energy=.7
			lamp.omni_range=5
			add_child(lamp)
	for z in [34.0,38.0,42.0]:
		for side in [-1,1]:
			tunnel_block(Vector3(8+side*.98,-1.5,z),Vector3(.16,2.35,.2),"Rust",0,true)

func build_gate_road():
	# Original road extends from z=34 to z=44. Add a physical fenced approach
	# beyond the exit, preserving the orchard and existing navigation mesh.
	for side in [-1,1]:
		tunnel_block(Vector3(side*3.7,.72,38.5),Vector3(.16,1.44,9),"Oak")
		for z in [35.2,38.2,41.2]:
			tunnel_block(Vector3(side*3.7,.9,z),Vector3(.25,1.8,.25),"Oak")
		tunnel_block(Vector3(side*2.9,.014,39),Vector3(.25,.025,10),"Plaster",0,true)
	tunnel_block(Vector3(0,.9,44.0),Vector3(8,1.8,.2),"Oak")

func toggle(f,opened,instant=false):
	f.open=opened
	if f.part==null:return
	if f.d.kind=="Television":
		f.part.visible=opened
		return
	var goal=f.rest
	if opened:
		goal=goal.translated_local(vec(f.d.slide))
		goal.basis=goal.basis*Basis.from_euler(vec(f.d.pivot)*PI/180.0)
	if f.has("tween") and f.tween.is_valid(): f.tween.kill()
	if instant: f.part.transform=goal
	else:
		f.tween=create_tween().set_trans(Tween.TRANS_SINE)
		f.tween.tween_property(f.part,"transform",goal,0.56)

func model(index,root):
	var start=int(data.prefabs[index])
	var stop=int(data.prefabs[index+1]) if index+1<data.prefabs.size() else data.nodes.size()
	for i in range(start+1,stop):
		var d=data.nodes[i]
		visual(root,d,local(d))

func place_trap(pos):
	var f=make_device({"n":"Disarm","kind":"Trap","site":"Free"},Transform3D(Basis.IDENTITY,pos))
	for i in range(int(data.count)+1,int(data.prefabs[0])):
		var d=data.nodes[i]
		visual(f.body,d,local(d))
	collision(f.body,Transform3D.IDENTITY,Vector3(.64,.1,.64))
	hazards.append({"kind":"Snare","pos":pos,"cool":0.0,"trap":f})

func ornament(t,pos,size,mat,shape="Cube"):
	structure({"n":"Trim","shape":shape,"m":mat,"s":[size.x,size.y,size.z],"l":2},t.translated_local(pos))

func trim():
	# Variations in each wing are decorative and never shift a physical socket.
	for room in rooms:
		var t=room[1]
		var key=room[0]
		if key in ["Workshop","Garage","Shed"]:
			for j in 6:
				ornament(t,Vector3(-.98-.23*j,1.86,-3.58),Vector3(.044,.58+.05*(j%3),.058),"Rust")
				ornament(t,Vector3(-.98-.23*j,2.14,-3.58),Vector3(.18,.12,.075),"Soot")
		if key=="Switchgear":
			for i in 4:
				ornament(t,Vector3(1.8,.83+i*.34,-3.68),Vector3(1.38,.3,.4),"Soot")
				for j in 4:ornament(t,Vector3(1.29+j*.3,.83+i*.34,-3.45),Vector3(.11,.14,.07),"Rust")
		if key in ["Larder","Kitchen","Conservatory","Greenhouse"]:
			for j in 5:
				ornament(t,Vector3(.99+.24*j,1.97,-3.66),Vector3(.19,.25+.05*(j%3),.19),"Glass","Cylinder")
			ornament(t,Vector3(1.5,1.78,-3.68),Vector3(1.46,.085,.56),"Oak")
		if key=="Nursery":
			for j in 7:
				ornament(t,Vector3(-1.7+sin(j*1.4)*.51,2+.15*(j%5),1.4+cos(j*1.4)*.51),Vector3(.18,.18,.18),["Brass","Glass","Cloth"][j%3],"Sphere")
				ornament(t,Vector3(-1.7+sin(j*1.4)*.51,2.7+.075*(j%5),1.4+cos(j*1.4)*.51),Vector3(.015,1.4-.15*(j%5),.015),"Soot")
		if key=="Ruins" or key=="Boxes":
			for j in 10:
				var board=t.translated_local(Vector3(1.4+j*.11,.06+j*.02,-.05)).rotated_local(Vector3.UP,j*.38)
				ornament(board,Vector3.ZERO,Vector3(.16,.09,1.84),"Oak")
		if key in ["Dungeon","Crypt"]:
			for j in 9:ornament(t,Vector3(1.8,2.88,-3+j*.66),Vector3(.22,.64,.22),"Plaster","Cylinder")
	for room in rooms:
		var t=room[1]
		var key=room[0]
		var accent=["Rust","Soot","Oak","Cloth"][abs(hash(key))%4]
		var ceiling=2.72 if key in ["Larder","Drain","Boxes"] else 3.26
		for s in [-1,1]:
			ornament(t,Vector3(s*.99,1.23,3.89),Vector3(.115,2.52,.19),"Rust")
			ornament(t,Vector3(s*1.7,.14,3.87),Vector3(1.35,.28,.11),accent)
			ornament(t,Vector3(s*1.7,2.62,3.87),Vector3(1.35,.11,.13),accent)
			ornament(t,Vector3(s*1.46,ceiling,0),Vector3(.18,.19,7.88),"Oak")
		ornament(t,Vector3(0,2.59,3.92),Vector3(2.21,.16,.32),"Rust")
		if key in ["Guest","Master","Parlour","Dormitory","Nursery","Dining","Library","Study","Gallery"]:
			ornament(t,Vector3(0,.012,.75),Vector3(3.78,.016,3.2),"Cloth")
			for s in [-1,1]:
				ornament(t,Vector3(1.7*s,.023,.75),Vector3(.035,.005,3.0),"Brass")
				ornament(t,Vector3(0,.023,.75+s*1.44),Vector3(3.45,.005,.04),"Brass")
		if key in ["Dungeon","Workshop","Switchgear","Boiler","Drain","Vault","Garage","Crypt"]:
			for j in 3:
				ornament(t,Vector3(-1.94+j*.29,ceiling-.22,0),Vector3(.15,.15,7.89),"Rust")
		if key in ["Gallery","Study","Parlour","Master","Guest","Archive"]:
			ornament(t,Vector3(1.77,1.66,3.8),Vector3(1.05,1.36,.08),"Brass")
			ornament(t,Vector3(1.77,1.66,3.74),Vector3(.95,1.26,.055),"Cloth")
			ornament(t,Vector3(1.77,1.84,3.69),Vector3(.43,.54,.056),"Soot","Sphere")
			ornament(t,Vector3(1.77,1.32,3.69),Vector3(.8,.51,.056),"Soot","Sphere")
	for level in [-1,0,1,2]:
		for z in [-11.8,-6,6,11.8]:
			var t=Transform3D(Basis.IDENTITY,Vector3(0,level*3.6,z))
			ornament(t,Vector3(0,3.26,0),Vector3(7.98,.22,.24),"Oak")
			for side in [-1,1]:
				ornament(t,Vector3(3.8*side,2.93,0),Vector3(.22,.65,.24),"Rust")
		for side in [-1,1]:
			ornament(Transform3D.IDENTITY,Vector3(3.89*side,level*3.6+2.67,0),Vector3(.15,.18,27.8),"Oak")
	for z in [-10,9]:
		var t=Transform3D(Basis.IDENTITY,Vector3(0,0,z))
		ornament(t,Vector3(0,.011,0),Vector3(2.54,.015,5.82),"Cloth")
		for s in [-1,1]:
			ornament(t,Vector3(s*1.1,.023,0),Vector3(.035,.006,5.65),"Brass")

func _process(delta):
	for pair in vermin:
		pair[0].position=pair[1]+Vector3.RIGHT*sin(Time.get_ticks_msec()*.002)*.38
	for f in curtains:
		f.body.rotation.z=.025*sin(Time.get_ticks_msec()*.001+f.base.origin.x)
