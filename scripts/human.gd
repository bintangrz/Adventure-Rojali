extends Node3D
## Manusia realistis: model MakeHuman + animasi Universal Animation Library (keduanya CC0).

const CLIPS := {"idle": "unarmed_idle", "walk": "unarmed_walk", "run": "unarmed_run", "jump": "fall", "down": "death"}
static var library: AnimationLibrary

var anim: AnimationPlayer
var skeleton: Skeleton3D


## tint mewarnai baju; lod 0 paling detail. kind: "man", "woman", "kid"
func setup(tint: Color, lod: int, kind := "man") -> void:
	var model: Node3D = load("res://models/hero.glb").instantiate()
	add_child(model)
	skeleton = model.find_children("*", "Skeleton3D", true, false)[0]
	for mesh in model.find_children("player_LOD*", "MeshInstance3D", true, false):
		if not String(mesh.name).ends_with(str(lod)):
			mesh.free()
			continue
		for i in mesh.mesh.get_surface_count():
			var source: Material = mesh.mesh.surface_get_material(i)
			if source.resource_name == "outfit":
				var copy: StandardMaterial3D = source.duplicate()
				copy.albedo_color = tint
				mesh.set_surface_override_material(i, copy)
	if kind == "kid":
		model.scale = Vector3.ONE * 0.72
	elif kind == "woman":
		model.scale = Vector3(0.92, 0.96, 0.92)
		_add_hair(Color("#2b1a12"))
	anim = AnimationPlayer.new()
	model.add_child(anim)
	anim.root_node = anim.get_path_to(model)
	if library == null:
		library = _make_library(String(model.get_path_to(skeleton)))
	anim.add_animation_library("", library)
	play("idle")


func play(clip: String, pace := 1.0) -> void:
	anim.speed_scale = pace
	if anim.current_animation != clip:
		anim.play(clip, 0.25)


## Arahkan animasi (yang menggerakkan node) ke tulang pada kerangka model.
func _make_library(skeleton_path: String) -> AnimationLibrary:
	var source: Node = load("res://models/hero_anims.glb").instantiate()
	var player: AnimationPlayer = source.find_children("*", "AnimationPlayer", true, false)[0]
	var result := AnimationLibrary.new()
	for clip in CLIPS:
		var a: Animation = player.get_animation(CLIPS[clip]).duplicate()
		for t in range(a.get_track_count() - 1, -1, -1):
			var names := a.track_get_path(t).get_concatenated_names().split("/")
			var bone := String(names[names.size() - 1])
			if skeleton.find_bone(bone) < 0:
				a.remove_track(t)
			else:
				a.track_set_path(t, NodePath(skeleton_path + ":" + bone))
		a.loop_mode = Animation.LOOP_NONE if clip == "down" else Animation.LOOP_LINEAR
		result.add_animation(clip, a)
	source.free()
	# Pose tambahan, disusun dari arah tulang (x = kanan/kiri, y = atas, z = depan).
	result.add_animation("sit", _pose(result.get_animation("idle"), skeleton_path, [
		["LeftUpLeg", Vector3(0.18, -0.35, 1)], ["RightUpLeg", Vector3(-0.18, -0.35, 1)],
		["LeftLeg", Vector3(0, -1, 0.1)], ["RightLeg", Vector3(0, -1, 0.1)],
		["LeftArm", Vector3(0.25, -0.6, 0.75)], ["RightArm", Vector3(-0.25, -0.6, 0.75)],
		["LeftForeArm", Vector3(-0.05, -0.2, 1)], ["RightForeArm", Vector3(0.05, -0.2, 1)]]))
	result.add_animation("punch", _pose(result.get_animation("idle"), skeleton_path, [
		["RightArm", Vector3(-0.1, 0, 1)], ["RightForeArm", Vector3(0.05, 0.05, 1)],
		["LeftArm", Vector3(0.45, -0.8, 0.35)], ["LeftForeArm", Vector3(-0.3, 0.6, 0.7)]]))
	return result


func _pose(base: Animation, skeleton_path: String, targets: Array) -> Animation:
	skeleton.reset_bone_poses()
	for t in base.get_track_count():
		var bone := skeleton.find_bone(base.track_get_path(t).get_subname(0))
		if base.track_get_type(t) == Animation.TYPE_ROTATION_3D:
			skeleton.set_bone_pose_rotation(bone, base.rotation_track_interpolate(t, 0))
		elif base.track_get_type(t) == Animation.TYPE_POSITION_3D:
			skeleton.set_bone_pose_position(bone, base.position_track_interpolate(t, 0))
	# Ruang kerangka bisa berbeda dari ruang karakter.
	var to_model := Basis.IDENTITY
	var node: Node = skeleton
	while node != self:
		to_model = (node as Node3D).basis * to_model
		node = node.get_parent()
	var changed := {}
	for target in targets:
		var bone := skeleton.find_bone("mixamorig_" + target[0])
		var child := skeleton.get_bone_children(bone)[0]
		var pose := skeleton.get_bone_global_pose(bone)
		var now := (skeleton.get_bone_global_pose(child).origin - pose.origin).normalized()
		var wanted: Vector3 = (to_model.orthonormalized().inverse() * target[1]).normalized()
		var rotated := Basis(Quaternion(now, wanted)) * pose.basis.orthonormalized()
		var parent := skeleton.get_bone_global_pose(skeleton.get_bone_parent(bone)).basis.orthonormalized()
		var local := (parent.inverse() * rotated).get_rotation_quaternion()
		skeleton.set_bone_pose_rotation(bone, local)
		changed[skeleton.get_bone_name(bone)] = local
	var result: Animation = base.duplicate()
	for t in result.get_track_count():
		var bone_name := String(result.track_get_path(t).get_subname(0))
		if result.track_get_type(t) == Animation.TYPE_ROTATION_3D and changed.has(bone_name):
			for k in result.track_get_key_count(t):
				result.track_set_key_value(t, k, changed[bone_name])
			changed.erase(bone_name)
	for bone_name in changed:
		var t := result.add_track(Animation.TYPE_ROTATION_3D)
		result.track_set_path(t, NodePath(skeleton_path + ":" + bone_name))
		result.rotation_track_insert_key(t, 0, changed[bone_name])
	skeleton.reset_bone_poses()
	return result


## Peci hitam menempel di kepala.
func add_peci() -> void:
	var head := BoneAttachment3D.new()
	head.bone_name = "mixamorig_Head"
	skeleton.add_child(head)
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.095
	mesh.bottom_radius = 0.108
	mesh.height = 0.09
	var material := StandardMaterial3D.new()
	material.albedo_color = Color("#101010")
	var peci := MeshInstance3D.new()
	peci.mesh = mesh
	peci.material_override = material
	peci.position = Vector3(0, 0.185, 0.005)
	head.add_child(peci)


func _add_hair(color: Color) -> void:
	var head := BoneAttachment3D.new()
	head.bone_name = "mixamorig_Head"
	skeleton.add_child(head)
	var mat_h := StandardMaterial3D.new()
	mat_h.albedo_color = color
	mat_h.roughness = 0.9
	# rambut atas
	var top := SphereMesh.new()
	top.radius = 0.12
	top.height = 0.16
	top.radial_segments = 10
	top.rings = 6
	var hair := MeshInstance3D.new()
	hair.mesh = top
	hair.material_override = mat_h
	hair.position = Vector3(0, 0.16, -0.01)
	head.add_child(hair)
	# rambut belakang
	var back := BoxMesh.new()
	back.size = Vector3(0.2, 0.28, 0.1)
	var hair2 := MeshInstance3D.new()
	hair2.mesh = back
	hair2.material_override = mat_h
	hair2.position = Vector3(0, 0.03, -0.08)
	head.add_child(hair2)
