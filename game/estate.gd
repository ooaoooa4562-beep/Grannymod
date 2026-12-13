extends Node3D

# Layer 1: architecture. 2: hinges and mechanisms. 4: physics props.
# 8: explorer. 16: Keeper. Original local axes and metres are retained.
const COLORS = {"Oak":"a57950","Rust":"855d43","Plaster":"bbb9aa","Paper":"aaa37a","Cloth":"884e49","Glass":"67869b","Soot":"292728","Brass":"efb94e","Moss":"506745","Amber":"ffb957"}
var materials={}
var primitives={}
var batches={}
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

static func vec(a):
	return Vector3(a[0],a[1],a[2])

static func local(d):
	return Transform3D(Basis.from_euler(vec(d.r)*PI/180.0),vec(d.p))

func material(key):
	if materials.has(key): return materials[key]
	var mat=StandardMaterial3D.new()
	mat.albedo_color=Color(COLORS[key])
	mat.roughness=0.88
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
		m.multimesh.instance_count=b[2].size()
		for i in b[2].size(): m.multimesh.set_instance_transform(i,b[2][i])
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
		if d.n=="Pendant": lamps.append(t.origin-Vector3.UP*0.25)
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
		owners.append(host)
		if not d.has("m"): continue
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
			if d.n=="Barricade": bodies[host].board=mesh
			if d.l!=2 and d.n not in ["Static","Barricade"]:
				collision(host,relative,vec(d.s))
			if bodies[host].d.kind in ["Hide","Television"] or bodies[host].d.site=="Car":
				host.collision_layer=1
		else: structure(d,t)
	flush()
	if not bake: region.navigation_mesh=load(nav_path)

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

func _process(delta):
	for f in curtains:
		f.body.rotation.z=.025*sin(Time.get_ticks_msec()*.001+f.base.origin.x)
