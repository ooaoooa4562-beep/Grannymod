"""Run from repo root with Blender 4.3.2 --background --python Tools/convert.py."""
import bpy, os, subprocess, tempfile
bpy.ops.wm.read_factory_settings(use_empty=True)
with tempfile.TemporaryDirectory() as tmp:
    f=os.path.join(tmp,"Keeper.fbx")
    with open(f,"wb") as out:
        subprocess.run(["git","show","d4f1b28:Assets/Models/Keeper.fbx"],stdout=out,check=True)
    bpy.ops.import_scene.fbx(filepath=f)
rig=next(o for o in bpy.data.objects if o.type=='ARMATURE')
assert len(rig.data.bones)==12 and len(bpy.data.actions)==21
for a in bpy.data.actions:
    a.name=a.name.split('|')[-1]
rig.animation_data.action=None
for action in list(bpy.data.actions):
    track=rig.animation_data.nla_tracks.new()
    track.name=action.name
    track.strips.new(action.name,0,action)
    track.mute=True
bpy.context.scene.render.fps=30
bpy.context.scene.frame_set(1)
for mat in bpy.data.materials:
    if mat.use_nodes:
        mat.node_tree.nodes.get('Principled BSDF').inputs['Roughness'].default_value=.81
bpy.ops.export_scene.gltf(filepath=os.path.abspath('Assets/Models/Keeper.glb'),export_format='GLB',
    export_animation_mode="NLA_TRACKS",export_force_sampling=True,export_anim_slide_to_zero=True,
    export_rest_position_armature=True,export_yup=True,export_leaf_bone=False)
