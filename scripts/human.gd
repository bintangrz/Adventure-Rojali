extends Node3D
## Manusia realistis: model MakeHuman + animasi Universal Animation Library (keduanya CC0).

const CLIPS := {"idle": "unarmed_idle", "walk": "unarmed_walk", "run": "unarmed_run", "jump": "fall", "down": "death"}
static var library: AnimationLibrary
static var uniforms := {}   # [lod, warna atas, warna bawah] -> Mesh

## Jenis warga: sex, seragam [atas, bawah], penutup kepala, dan tinggi badan.
const ROLES := {
	"pria": {},
	"wanita": {"female": true, "hair": true},
	"ibu": {"female": true, "hijab": "#c2587a"},
	"anak_sd": {"size": 0.68, "uniform": ["#f4f4f0", "#b71c1c"]},
	"siswi_sd": {"size": 0.68, "female": true, "hair": true, "uniform": ["#f4f4f0", "#b71c1c"]},
	"siswa_smp": {"size": 0.85, "uniform": ["#f4f4f0", "#1a2f6b"]},
	"siswi_sma": {"size": 0.92, "female": true, "hijab": "#f4f4f0", "uniform": ["#f4f4f0", "#7d8288"]},
	"pns": {"uniform": ["#8f7a45", "#7a683a"], "peci": true},
	"bu_pns": {"female": true, "hijab": "#8f7a45", "uniform": ["#8f7a45", "#7a683a"]},
}

var anim: AnimationPlayer
var skeleton: Skeleton3D


## tint mewarnai baju; lod 0 paling detail.
func setup(tint: Color, lod: int) -> void:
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


## Dandani model dasar menjadi salah satu jenis warga. Panggil setelah setup().
func dress(role: String, lod: int, sitting := false) -> void:
	var info: Dictionary = ROLES[role]
	var female: bool = info.get("female", false)
	var size: float = info.get("size", 1.0)
	scale = Vector3(size * (0.93 if female else 1.0), size * (0.96 if female else 1.0), size * (0.93 if female else 1.0))
	if info.has("uniform"):
		_wear(Color(info.uniform[0]), Color(info.uniform[1]), lod)
	if size < 0.8:
		# Anak-anak: kepala relatif lebih besar.
		skeleton.set_bone_pose_scale(skeleton.find_bone("mixamorig_Head"), Vector3.ONE * 1.22)
	if info.has("hijab"):
		var cloth := Color(info.hijab)
		var head := _attach("mixamorig_Head")
		_ball(head, 0.138, Vector3(0, 0.135, -0.03), Vector3(1.0, 1.08, 1.0), cloth)
		_tube(head, 0.085, 0.19, 0.22, Vector3(0, -0.07, -0.025), cloth)
	elif info.get("hair", false):
		var hair := Color("#241610")
		var head := _attach("mixamorig_Head")
		_ball(head, 0.122, Vector3(0, 0.14, -0.035), Vector3(1.05, 1.0, 1.0), hair)
		_tube(head, 0.075, 0.12, 0.26, Vector3(0, -0.01, -0.085), hair)
	if female and not sitting:
		# Rok.
		var color := Color(info.uniform[1]) if info.has("uniform") else Color("#4a3560")
		_tube(_attach("mixamorig_Hips"), 0.175, 0.31, 0.62, Vector3(0, -0.25, 0.01), color)
	if info.get("peci", false):
		add_peci()


## Seragam: warna atasan dan bawahan dicat lewat warna titik model.
func _wear(top: Color, bottom: Color, lod: int) -> void:
	for mesh: MeshInstance3D in find_children("player_LOD*", "MeshInstance3D", true, false):
		var key := [lod, top, bottom]
		if not uniforms.has(key):
			var source: ArrayMesh = mesh.mesh
			var copy := ArrayMesh.new()
			var waist := source.get_aabb().position.y + source.get_aabb().size.y * 0.56
			for i in source.get_surface_count():
				var arrays := source.surface_get_arrays(i)
				var material: StandardMaterial3D = source.surface_get_material(i)
				if material.resource_name == "outfit":
					var colors := PackedColorArray()
					for v: Vector3 in arrays[Mesh.ARRAY_VERTEX]:
						colors.append(top if v.y > waist else bottom)
					arrays[Mesh.ARRAY_COLOR] = colors
					material = material.duplicate()
					material.albedo_texture = null
					material.albedo_color = Color.WHITE
					material.vertex_color_use_as_albedo = true
					material.vertex_color_is_srgb = true
				copy.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {},
					source.surface_get_format(i) & Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS)
				copy.surface_set_material(i, material)
			uniforms[key] = copy
		for i in mesh.get_surface_override_material_count():
			mesh.set_surface_override_material(i, null)
		mesh.mesh = uniforms[key]


func _attach(bone: String) -> BoneAttachment3D:
	var node := BoneAttachment3D.new()
	node.bone_name = bone
	skeleton.add_child(node)
	return node


func _ball(parent: Node3D, radius: float, pos: Vector3, stretch: Vector3, color: Color) -> void:
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2
	mesh.radial_segments = 12
	mesh.rings = 6
	_piece(parent, mesh, pos, color).scale = stretch


func _tube(parent: Node3D, top: float, bottom: float, height: float, pos: Vector3, color: Color) -> void:
	var mesh := CylinderMesh.new()
	mesh.top_radius = top
	mesh.bottom_radius = bottom
	mesh.height = height
	mesh.radial_segments = 12
	mesh.rings = 1
	mesh.cap_top = false
	mesh.cap_bottom = false
	_piece(parent, mesh, pos, color)


func _piece(parent: Node3D, mesh: Mesh, pos: Vector3, color: Color) -> MeshInstance3D:
	var key := [color]
	if not uniforms.has(key):
		var material := StandardMaterial3D.new()
		material.albedo_color = color
		material.roughness = 0.9
		material.cull_mode = BaseMaterial3D.CULL_DISABLED
		uniforms[key] = material
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = uniforms[key]
	node.position = pos
	parent.add_child(node)
	return node
