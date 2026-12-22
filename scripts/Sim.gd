class_name Sim
extends CharacterBody3D

## Karakter bergaya The Sims: lucu, berdiri tegak, jalan ke titik klik atau pakai WASD/joystick.

@export var is_player: bool = false
@export var sim_name: String = "Rojali"
@export var skin_color: Color = Color(0.95, 0.74, 0.55)
@export var shirt_color: Color = Color(0.20, 0.62, 0.88)
@export var pants_color: Color = Color(0.28, 0.36, 0.55)
@export var hair_color: Color = Color(0.22, 0.15, 0.10)
@export var walk_speed: float = 6.2
@export var dialogue_lines: PackedStringArray = [
	"Halo, selamat datang di Nusantara!",
	"Cuacanya enak banget hari ini~",
	"Ayo bangun rumah sendiri di mode Bangun!",
]

const GRAVITY := 22.0
const JUMP_SPEED := 7.2

var has_target: bool = false
var move_target: Vector3 = Vector3.ZERO
var joystick: Vector2 = Vector2.ZERO
var home_pos: Vector3 = Vector3.ZERO
var anim_time: float = 0.0
var _model: Node3D
var _arm_l: Node3D
var _arm_r: Node3D
var _leg_l: Node3D
var _leg_r: Node3D
var _npc_timer: float = 0.0
var _npc_wait: float = 0.0


func _ready() -> void:
	home_pos = global_position
	add_to_group("player" if is_player else "npc")
	floor_max_angle = deg_to_rad(52.0)
	floor_stop_on_slope = true
	safe_margin = 0.02
	_build_model()
	_npc_timer = randf() * 3.0


func _build_model() -> void:
	_model = Node3D.new()
	_model.name = "Model"
	add_child(_model)

	var skin := TextureFactory.material(skin_color, "plaster", 1.0, 0.65)
	var shirt := TextureFactory.material(shirt_color, "plaster", 1.5, 0.70)
	var pants := TextureFactory.material(pants_color, "wood", 1.5, 0.80)
	var hair := TextureFactory.material(hair_color, "wood", 1.0, 0.75)
	var white := TextureFactory.material(Color(1.0, 1.0, 1.0), "plaster", 1.0, 0.55)
	var eye := TextureFactory.material(Color(0.08, 0.08, 0.12), "plaster", 1.0, 0.25)
	var shoe := TextureFactory.material(Color(0.86, 0.28, 0.18), "wood", 1.0, 0.60)
	var bandana := TextureFactory.material(Color(0.96, 0.28, 0.20), "plaster", 1.0, 0.65)
	var buckle := TextureFactory.material(Color(1.0, 0.82, 0.22), "plaster", 1.0, 0.35)

	# Bayangan contact shadow biar karakter nggak kelihatan melayang
	var shadow_shape := CylinderMesh.new()
	shadow_shape.top_radius = 0.56
	shadow_shape.bottom_radius = 0.56
	shadow_shape.height = 0.02
	shadow_shape.radial_segments = 14
	var shadow := MeshInstance3D.new()
	shadow.mesh = shadow_shape
	shadow.position = Vector3(0, 0.04, 0)
	var shadow_mat := StandardMaterial3D.new()
	shadow_mat.albedo_color = Color(0.05, 0.08, 0.10, 0.35)
	shadow_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	shadow_mat.roughness = 1.0
	shadow.material_override = shadow_mat
	add_child(shadow)

	# Badan bulbous + sabuk ala Crash Bandicoot
	_sphere(_model, 0.44, Vector3(0, 1.12, 0), shirt, Vector3(0.95, 1.05, 0.78))
	_cyl_shape(_model, 0.43, 0.43, 0.16, Vector3(0, 0.76, 0), pants)
	_box(_model, Vector3(0.18, 0.14, 0.10), Vector3(0, 0.76, 0.38), buckle)

	# Kepala besar ekspresif
	_sphere(_model, 0.40, Vector3(0, 1.78, 0.04), skin, Vector3(1.06, 1.0, 0.96))
	_sphere(_model, 0.41, Vector3(0, 2.02, -0.04), hair, Vector3(1.04, 0.46, 1.0))
	_box(_model, Vector3(0.88, 0.18, 0.12), Vector3(0, 1.98, 0.34), bandana)
	_box(_model, Vector3(0.16, 0.55, 0.10), Vector3(-0.38, 1.72, -0.30), bandana, Vector3(0, 0, deg_to_rad(18)))
	_sphere(_model, 0.14, Vector3(-0.16, 1.82, 0.34), white, Vector3(1.0, 1.15, 0.6))
	_sphere(_model, 0.14, Vector3(0.16, 1.82, 0.34), white, Vector3(1.0, 1.15, 0.6))
	_sphere(_model, 0.065, Vector3(-0.14, 1.82, 0.41), eye, Vector3(1.0, 1.1, 0.6))
	_sphere(_model, 0.065, Vector3(0.18, 1.82, 0.41), eye, Vector3(1.0, 1.1, 0.6))
	_box(_model, Vector3(0.16, 0.05, 0.06), Vector3(-0.16, 1.97, 0.38), hair, Vector3(0, 0, deg_to_rad(-12)))
	_box(_model, Vector3(0.16, 0.05, 0.06), Vector3(0.16, 1.97, 0.38), hair, Vector3(0, 0, deg_to_rad(12)))
	_sphere(_model, 0.11, Vector3(0.01, 1.65, 0.42), skin, Vector3(1.0, 0.85, 1.15))
	_box(_model, Vector3(0.22, 0.045, 0.05), Vector3(0.01, 1.54, 0.38), hair)

	# Lengan + sarung tangan besar
	_arm_l = _pivot(_model, Vector3(-0.46, 1.40, 0))
	_arm_r = _pivot(_model, Vector3(0.46, 1.40, 0))
	_cyl_shape(_arm_l, 0.11, 0.10, 0.55, Vector3(0, -0.27, 0), shirt)
	_cyl_shape(_arm_r, 0.11, 0.10, 0.55, Vector3(0, -0.27, 0), shirt)
	_sphere(_arm_l, 0.17, Vector3(0, -0.60, 0.02), white, Vector3(1.0, 0.9, 1.0))
	_sphere(_arm_r, 0.17, Vector3(0, -0.60, 0.02), white, Vector3(1.0, 0.9, 1.0))

	# Kaki + sepatu besar
	_leg_l = _pivot(_model, Vector3(-0.19, 0.70, 0))
	_leg_r = _pivot(_model, Vector3(0.19, 0.70, 0))
	_cyl_shape(_leg_l, 0.13, 0.12, 0.55, Vector3(0, -0.26, 0), pants)
	_cyl_shape(_leg_r, 0.13, 0.12, 0.55, Vector3(0, -0.26, 0), pants)
	_sphere(_leg_l, 0.19, Vector3(0, -0.56, 0.09), shoe, Vector3(0.85, 0.58, 1.45))
	_sphere(_leg_r, 0.19, Vector3(0, -0.56, 0.09), shoe, Vector3(0.85, 0.58, 1.45))


func _material(color: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 0.75
	return m


func _pivot(parent: Node3D, pos: Vector3) -> Node3D:
	var n := Node3D.new()
	n.position = pos
	parent.add_child(n)
	return n


func _box(parent: Node3D, size: Vector3, pos: Vector3, m: Material, rot: Vector3 = Vector3.ZERO) -> void:
	var mesh := BoxMesh.new()
	mesh.size = size
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.position = pos
	mi.rotation = rot
	mi.material_override = m
	parent.add_child(mi)


func _cyl_shape(parent: Node3D, top_r: float, bottom_r: float, height: float, pos: Vector3, m: Material) -> void:
	var mesh := CylinderMesh.new()
	mesh.top_radius = top_r
	mesh.bottom_radius = bottom_r
	mesh.height = height
	mesh.radial_segments = 10
	mesh.rings = 1
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.position = pos
	mi.material_override = m
	parent.add_child(mi)


func _sphere(parent: Node3D, radius: float, pos: Vector3, m: Material, scale: Vector3 = Vector3.ONE) -> void:
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	mesh.radial_segments = 10
	mesh.rings = 6
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.position = pos
	mi.scale = scale
	mi.material_override = m
	parent.add_child(mi)


func set_destination(target: Vector3) -> void:
	has_target = true
	move_target = Vector3(target.x, global_position.y, target.z)


func clear_destination() -> void:
	has_target = false


func jump() -> void:
	if is_on_floor():
		velocity.y = JUMP_SPEED


func interact() -> void:
	if dialogue_lines.is_empty():
		return
	var line: String = dialogue_lines[randi() % dialogue_lines.size()]
	GameState.speech.emit(sim_name, line)
	if is_player:
		GameState.apply_effect({"sosial": 8.0, "senang": 5.0})


func _physics_process(delta: float) -> void:
	var ground := World.height(global_position.x, global_position.z)
	if global_position.y < ground - 0.35:
		global_position.y = ground + 0.25
		velocity.y = 0.0
	if not is_on_floor():
		velocity.y -= GRAVITY * delta
	elif velocity.y < 0.0:
		velocity.y = 0.0

	var wish := Vector2.ZERO
	var current_speed := walk_speed

	if is_player:
		if is_on_floor() and Input.is_key_pressed(KEY_SPACE):
			jump()
		var keys := Vector2(
			float(int(Input.is_key_pressed(KEY_D)) + int(Input.is_key_pressed(KEY_RIGHT)))
				- float(int(Input.is_key_pressed(KEY_A)) + int(Input.is_key_pressed(KEY_LEFT))),
			float(int(Input.is_key_pressed(KEY_W)) + int(Input.is_key_pressed(KEY_UP)))
				- float(int(Input.is_key_pressed(KEY_S)) + int(Input.is_key_pressed(KEY_DOWN)))
		)
		var combined := keys + joystick
		if combined.length() > 0.05:
			has_target = false
			wish = combined.limit_length(1.0)
		elif has_target:
			var delta_to := Vector2(move_target.x - global_position.x, move_target.z - global_position.z)
			if delta_to.length() < 0.7:
				has_target = false
			else:
				wish = delta_to.normalized()
		if float(GameState.needs.get("energi", 100.0)) < 15.0:
			current_speed *= 0.75
	else:
		wish = _npc_wander(delta)

	var target_vel := Vector3(wish.x, 0.0, wish.y) * current_speed
	velocity.x = lerpf(velocity.x, target_vel.x, clampf(delta * 10.0, 0.0, 1.0))
	velocity.z = lerpf(velocity.z, target_vel.z, clampf(delta * 10.0, 0.0, 1.0))
	move_and_slide()

	var horiz := Vector2(velocity.x, velocity.z)
	if horiz.length() > 0.35:
		_model.rotation.y = lerpf(_model.rotation.y, atan2(velocity.x, velocity.z), clampf(delta * 12.0, 0.0, 1.0))
		anim_time += delta * (8.0 + horiz.length())
		var swing := sin(anim_time) * 0.55
		_leg_l.rotation.x = swing
		_leg_r.rotation.x = -swing
		_arm_l.rotation.x = -swing * 0.7
		_arm_r.rotation.x = swing * 0.7
		_model.position.y = abs(sin(anim_time)) * 0.06
	else:
		anim_time += delta * 2.0
		_leg_l.rotation.x = lerpf(_leg_l.rotation.x, 0.0, delta * 8.0)
		_leg_r.rotation.x = lerpf(_leg_r.rotation.x, 0.0, delta * 8.0)
		_arm_l.rotation.x = lerpf(_arm_l.rotation.x, 0.0, delta * 8.0)
		_arm_r.rotation.x = lerpf(_arm_r.rotation.x, 0.0, delta * 8.0)
		_model.position.y = sin(anim_time) * 0.025

	if is_player:
		GameState.player_pos = global_position


func _npc_wander(delta: float) -> Vector2:
	if _npc_wait > 0.0:
		_npc_wait -= delta
		return Vector2.ZERO
	_npc_timer -= delta
	if _npc_timer <= 0.0:
		_npc_timer = randf_range(2.0, 5.0)
		if randf() < 0.35:
			_npc_wait = randf_range(1.0, 2.5)
			return Vector2.ZERO
		var a := randf() * TAU
		var r := randf_range(3.0, 14.0)
		var tx := home_pos.x + cos(a) * r
		var tz := home_pos.z + sin(a) * r
		move_target = Vector3(tx, 0.0, tz)
		has_target = true
	if has_target:
		var d := Vector2(move_target.x - global_position.x, move_target.z - global_position.z)
		if d.length() < 0.8:
			has_target = false
			return Vector2.ZERO
		return d.normalized()
	return Vector2.ZERO
