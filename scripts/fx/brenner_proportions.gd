extends SkeletonModifier3D
## Change the animated silhouette on the existing bones. Gear attachments follow the pose.

func _process_modification() -> void:
	var skeleton := get_skeleton()
	if skeleton == null:
		return
	var hips := skeleton.find_bone("hips")
	if hips >= 0:
		var position := skeleton.get_bone_pose_position(hips)
		position.y += 0.14
		skeleton.set_bone_pose_position(hips, position)
	for bone_name in ["upperleg.l", "upperleg.r", "lowerleg.l", "lowerleg.r"]:
		var bone := skeleton.find_bone(bone_name)
		if bone >= 0:
			skeleton.set_bone_pose_scale(bone, skeleton.get_bone_pose_scale(bone) * Vector3(1.0, 1.38, 1.0))
	var spine := skeleton.find_bone("spine")
	if spine >= 0:
		skeleton.set_bone_pose_scale(spine, skeleton.get_bone_pose_scale(spine) * Vector3(1.10, 1.20, 1.0))
