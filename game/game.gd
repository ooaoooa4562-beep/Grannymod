extends Node3D

func _ready():
	var model = preload("res://Assets/Models/Keeper.glb").instantiate()
	add_child(model)
	var player = model.find_child("AnimationPlayer")
	print(player.get_animation_list())
	for a in player.get_animation_list():
		player.play(a)
		player.advance(0.01)
		var bone = model.find_child("Skeleton3D")
		print(a, " ",player.current_animation_length," ", bone.get_bone_pose_rotation(bone.find_bone("Head")))
