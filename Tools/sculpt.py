"""Original character and generic FK animation library. Blender 4.3, metres, front -Y."""
import bpy as b, math as m, random
from mathutils import Vector, Euler
b.ops.wm.read_factory_settings(use_empty=True)
random.seed(31)
V,F,M,W=[],[],[],{}
col={'Linen':'635c4e','Trim':'322c29','Wool':'384440','Boot':'291f20','Skin':'ac9380','Crease':'623d38','Lip':'472728','Gum':'241518','Bone':'c4ad83','Hair':'b2b2a7','Ash':'726f67','Eye':'eae3b8','Iris':'ac953b','Ink':'110e11','Elm':'75452b','Brass':'ad8947','Stain':'514339'}
bones={'Pelvis':((0,0,.82),(0,0,1.01),None),'Spine':((0,0,1.01),(0,0,1.32),'Pelvis'),
       'Ribs':((0,0,1.32),(0,-.09,1.57),'Spine'),'Head':((0,-.09,1.57),(0,-.21,1.88),'Ribs')}
def tube(bone,mat,rings,n=12,rough=0):
    start=len(V)
    for x,y,z,rx,ry in rings:
        for j in range(n):
            a=2*m.pi*j/n
            r=1+random.uniform(-rough,rough)
            W.setdefault(bone,[]).append(len(V))
            V.append((x+r*rx*m.cos(a),y+r*ry*m.sin(a),z))
    for k in range(len(rings)-1):
        for j in range(n):
            i=start+n*k+j
            q=start+n*k+(j+1)%n
            F.append((i,q,q+n,i+n));M.append(mat)
    F.extend([tuple(reversed(range(start,start+n))),tuple(range(len(V)-n,len(V)))])
    M.extend([mat,mat])
def oval(bone,mat,p,r,n=10):
    x,y,z=p
    tube(bone,mat,[(x,y,z+r[2]*m.sin(a*.51),r[0]*m.cos(a*.51),r[1]*m.cos(a*.51)) for a in range(-3,4)],n)
def line(bone,mat,points,r,n=6):
    base=len(V)
    for i,p in enumerate(points):
        v=(Vector(points[min(i+1,len(points)-1)])-Vector(points[max(i-1,0)])).normalized()
        u=v.orthogonal().normalized()
        for j in range(n):
            a=j*m.tau/n
            W.setdefault(bone,[]).append(len(V))
            V.append(tuple(Vector(p)+r*(u*m.cos(a)+v.cross(u)*m.sin(a))))
        if i:
            for j in range(n):
                l=base+(i-1)*n+j; h=base+(i-1)*n+(j+1)%n
                F.append((l,h,h+n,l+n));M.append(mat)
def body(bone,mat,rings):
    tube(bone,mat,[(0,y,z,x,d) for z,y,x,d in rings],20,.024)
body('Pelvis','Wool',[(.76,0,.18,.13),(.91,0,.2,.165),(1.11,0,.18,.14)])
body('Spine','Linen',[(.87,0,.235,.19),(.94,0,.22,.19),(1.01,-.01,.2,.18),(1.04,0,.215,.176),(1.16,.01,.187,.148),(1.38,.02,.24,.17)])
body('Ribs','Linen',[(1.25,.02,.218,.161),(1.4,.015,.257,.18),(1.51,-.01,.272,.172),(1.57,-.056,.19,.145),(1.615,-.09,.097,.096)])
body('Head','Skin',[(1.50,-.08,.073,.07),(1.69,-.2,.09,.094)])
body('Head','Skin',[(1.558,-.272,.043,.052),(1.585,-.264,.078,.074),(1.64,-.235,.105,.096),(1.705,-.224,.128,.118),(1.735,-.211,.132,.114),(1.778,-.2,.136,.135),(1.844,-.192,.12,.12),(1.892,-.18,.08,.086),(1.913,-.176,.031,.035)])
body('Head','Skin',[(1.637,-.35,.023,.019),(1.66,-.36,.03,.038),(1.687,-.34,.022,.038),(1.757,-.319,.014,.02)])
oval('Head','Lip',(0,-.335,1.614),(.068,.016,.027))
oval('Head','Gum',(0,-.348,1.614),(.059,.008,.021))
for i in [-4,-3,-1,0,1,2,4]:
    oval('Head','Bone',(i*.011,-.356+.0004*i*i,1.626-random.random()*.005),(.005,.005,.009),7)
for i in range(5):
    line('Head','Crease',[(x*.018,-.336+.0018*x*x+.002*i,1.777+.011*i+.003*m.cos(x*1.3+i)) for x in range(-4,5)],.0014)
for i in range(6):
    part='Spine' if i<4 else 'Ribs'
    oval(part,'Brass',(0,-.186+.023*m.sin(i*.8),.99+i*.1),(.013,.009,.013))
for s in (-1,1):
    tag='L' if s>0 else 'R'
    u,f,a,c='Arm'+tag,'Wrist'+tag,'Thigh'+tag,'Shin'+tag
    bones.update({u:((.225*s,0,1.483),(.315*s,-.029,1.148),'Ribs'),f:((.315*s,-.029,1.148),(.32*s,-.192,.895),u),
                  a:((.112*s,0,.89),(.116*s,-.045,.49),'Pelvis'),c:((.116*s,-.045,.49),(.121*s,0,.092),a)})
    def limb(bone,mat,rings):
        tube(bone,mat,[(x*s,y,z,r,r*1.06) for z,x,y,r in rings],12,.045)
    limb(a,'Wool',[(.425,.115,-.043,.071),(.506,.115,-.044,.091),(.542,.114,-.035,.083),(.71,.11,0,.106),(.91,.108,0,.103)])
    limb(c,'Wool',[(.093,.12,0,.08),(.142,.12,0,.088),(.18,.12,-.01,.073),(.33,.12,0,.084),(.46,.116,-.044,.09),(.53,.116,-.04,.085)])
    for z,mat,h in [(.033,'Ink',.032),(.072,'Boot',.059)]:
        oval(c,mat,(.12*s,-.062,z),(.094,.172,h),12)
    limb(u,'Linen',[(1.09,.313,-.035,.075),(1.16,.315,-.03,.085),(1.2,.315,-.02,.076),(1.42,.252,-.012,.105),(1.5,.235,-.012,.104),(1.552,.22,-.012,.065)])
    limb(f,'Linen',[(.914,.32,-.15,.064),(.983,.32,-.132,.072),(1.01,.32,-.116,.065),(1.135,.316,-.039,.084),(1.197,.314,-.025,.071)])
    limb(f,'Trim',[(.9,.32,-.164,.067),(.951,.32,-.149,.069)])
    oval(f,'Skin',(.32*s,-.197,.88),(.048,.08,.071))
    for j in range(4):
        y=-.247+j*.029
        line(f,'Skin',[(s*.35,y,.88),(s*.36,y-.013,.826),(s*.328,y-.023,.803),(s*.313,y-.008,.814)],.013)
    oval(f,'Skin',(.281*s,-.246,.863),(.021,.048,.026))
    line('Ribs','Trim',[(s*.13,-.175,1.555),(s*.095,-.183,1.45),(0,-.165,1.33)],.019)
    line('Spine','Stain',[(.153*s,-.122,1.098),(.096*s,-.158,1.057),(.054*s,-.174,1.055)],.012)
    oval('Head','Skin',(.131*s,-.193,1.696),(.028,.025,.053))
    oval('Head','Crease',(.145*s,-.21,1.692),(.013,.012,.029))
    oval('Head','Crease',(.059*s,-.311,1.725),(.052,.027,.039))
    oval('Head','Eye',(.055*s,-.329,1.724),(.031,.023,.023),14)
    oval('Head','Iris',(.052*s,-.35,1.724),(.014,.005,.014))
    oval('Head','Ink',(.052*s,-.354,1.724),(.006,.003,.009))
    oval('Head','Eye',(.049*s,-.357,1.731),(.003,.002,.003))
    line('Head','Ash',[(.013*s,-.34,1.746),(.06*s,-.344,1.761),(.108*s,-.297,1.753)],.012,9)
    oval('Head','Ink',(.017*s,-.383,1.65),(.008,.008,.004))
    for j in range(3):
        line('Head','Crease',[(.031*s,-.339,1.705-j*.005),(.065*s,-.331,1.69-j*.006),(.11*s,-.288,1.708-j*.006)],.002)
        line('Head','Crease',[(.031*s,-.34,1.66+j*.004),(.069*s,-.319,1.631+j*.004),(.078*s,-.301,1.59+j*.006)],.002)
    for i in range(44):
        ang=random.uniform(-.62,1.55)
        x,y=.14*m.cos(ang)*s,-.2+.14*m.sin(ang)
        tube('Head',random.choice(['Hair','Ash']),[(x*1.11,y+.04,1.56+random.random()*.18,.001,.001),(x,y,1.762,.013,.015),(x*.85,y,1.832+random.random()*.052,.009,.009),(x*.46,y-.025,1.895+random.random()*.034,.001,.001)],5)
    for i in range(28):
        x=random.uniform(.006,.074)*s
        line('Head','Ash',[(x,-.324+x*x*4,1.59),(x*1.21,-.316+x*x*4,1.538+random.random()*.043)],.002,4)
line('WristR','Elm',[(-.33,-.22,.014),(-.319,-.208,.49),(-.323,-.208,.81),(-.32,-.239,.86),(-.32,-.315,.868),(-.32,-.35,.829)],.019,10)
oval('WristR','Brass',(-.33,-.22,.025),(.023,.023,.025))
mesh=b.data.meshes.new('Warden')
mesh.from_pydata(V,[],F)
obj=b.data.objects.new('The bell keeper',mesh); b.context.collection.objects.link(obj)
for k,v in col.items():
    mat=b.data.materials.new(k)
    mat.diffuse_color=tuple((i/255)**2.2 for i in bytes.fromhex(v))+(1,)
    mesh.materials.append(mat)
for p,k in zip(mesh.polygons,M):
    p.material_index=list(col).index(k);p.use_smooth=True
for k,vs in W.items(): obj.vertex_groups.new(name=k).add(vs,1,'REPLACE')
arm=b.data.armatures.new('Rig')
rig=b.data.objects.new('Keeper',arm);b.context.collection.objects.link(rig)
b.context.view_layer.objects.active=rig
b.ops.object.mode_set(mode='EDIT')
for name,(start,end,parent) in bones.items():
    j=arm.edit_bones.new(name);j.head=start;j.tail=end
    if parent: j.parent=arm.edit_bones[parent]
b.ops.object.mode_set(mode='OBJECT')
obj.parent=rig;obj.modifiers.new('Skin','ARMATURE').object=rig
rig.animation_data_create()
sequences={'Idle':2.6,'Walk':1.16,'Run':.72,'Turn':.8,'Attack':.68,'Open':1,'Close':1,'Up':1.1,'Down':1.2,'Search':2.3,'Look':2.6,'Place':1.6,'Stun':1.2,'Fall':.7,'Rise':1.1,'Wardrobe':1.35,'Bed':1.6,'Catch':.7,'Scare':1,'Sit':1.5,'Stand':1.5}
b.context.scene.render.fps=30
for key,duration in sequences.items():
    rig.animation_data.action=b.data.actions.new(key)
    frames=round(30*duration)
    for i in range(frames+1):
        t=i/frames; w=m.sin(t*m.tau); a=m.sin(t*m.pi)**2
        rot={'Ribs':(3+w*2,0,w*2),'Head':(-3+w*3,0,6*w)}
        dz=.006*w;dy=0
        if key in ['Walk','Run','Up','Down','Turn']:
            strength={'Walk':24,'Run':39,'Turn':8,'Up':31,'Down':22}[key]
            dz=.037*abs(w);rot['Ribs']=(9 if key=='Run' else 3,0,6*w)
            for tag,s in [('L',1),('R',-1)]:
                lift=max(0,m.cos(t*m.tau)*s)
                rot['Thigh'+tag]=(-strength*w*s-(24 if key=='Up' else 12)*lift,0,0)
                rot['Shin'+tag]=((55 if key in ['Up','Run'] else 29)*lift,0,0)
                rot['Arm'+tag]=(w*s*(strength if tag=='L' else 9),0,0)
                rot['Wrist'+tag]=(-15 if key=='Run' else -5,0,0)
        if key in ['Turn','Look','Search']: rot['Head']=(a*18,4*w,49*w);rot['Spine']=(a*9,0,w*16)
        if key in ['Attack','Open','Close','Wardrobe','Catch','Scare']:
            rot['ArmL']=(-a*85,0,(-34 if key=='Open' else 36)*a)
            rot['WristL']=(-a*22,0,0)
            rot['Spine']=(a*17,0,12*w)
            if key in ['Catch','Scare']: rot['ArmR']=(-79*a,0,-19*a)
            if key=='Scare': rot['Head']=(-24*a,11*w,9*m.sin(6*t*m.tau))
        if key in ['Bed','Place','Sit','Stand']:
            q=a if key in ['Bed','Place'] else (1-m.cos(m.pi*(t if key=='Sit' else 1-t)))/2
            dz=-.38*q;dy=.26*q
            for tag in 'LR':
                rot['Thigh'+tag]=(-78*q,0,0);rot['Shin'+tag]=(88*q,0,0)
                rot['Arm'+tag]=(-39*q,0,0)
            rot['Spine']=((56 if key=='Bed' else 33 if key=='Place' else 5)*q,0,0)
        if key in ['Fall','Rise','Stun']:
            q=1 if key=='Stun' else (1-m.cos(m.pi*(t if key=='Fall' else 1-t)))/2
            rot['Pelvis']=(0,78*q,0);dz=-.61*q;rot['Head']=(6*w,0,16*w)
        for j in rig.pose.bones:
            basis=j.bone.matrix_local.to_quaternion()
            j.rotation_mode='QUATERNION'
            j.rotation_quaternion=basis.inverted() @ Euler(tuple(m.radians(r) for r in rot.get(j.name,(0,0,0)))).to_quaternion() @ basis
            if j.name=='Pelvis':
                j.location=basis.inverted() @ Vector((0,dy,dz))
                j.keyframe_insert('location',frame=i+1)
            j.keyframe_insert('rotation_quaternion',frame=i+1)
b.ops.export_scene.fbx(filepath=b.path.abspath('//Assets/Models/Keeper.fbx') if b.data.filepath else __import__('os').path.abspath('Assets/Models/Keeper.fbx'),add_leaf_bones=False,bake_anim_use_nla_strips=False,bake_anim_use_all_actions=True,bake_anim_simplify_factor=.25,axis_forward='-Z',axis_up='Y',use_mesh_modifiers=False)
print(len(V),'verts',len(bones),'bones',len(b.data.actions),'actions')
