import bpy as b,os
b.ops.wm.read_factory_settings(use_empty=True)
b.ops.import_scene.fbx(filepath=os.path.abspath('Assets/Models/Keeper.fbx'))
rig=next(o for o in b.data.objects if o.type=='ARMATURE')
body=next(o for o in b.data.objects if o.type=='MESH')
assert len(rig.data.bones)==12 and len(b.data.actions)==21
assert all(v.groups for v in body.data.vertices)
assert 1.8<body.dimensions.z<2.05
print('Body',body.dimensions, 'materials',len(body.data.materials))
for action in b.data.actions:
    assert any(max(k.co.y for k in f.keyframe_points)-min(k.co.y for k in f.keyframe_points)>.01 for f in action.fcurves),action.name
    print(action.name,action.frame_range)
print('FBX verified')
