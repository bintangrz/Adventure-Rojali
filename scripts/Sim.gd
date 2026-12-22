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
	_build_model()
	_npc_timer = randf() * 3.0


func _build_model() -> void:
	_model = Node3D.new()
	_model.name = "Model"
	add_child(_model)

	var skin := _material(skin_color)
	var shirt := _material(shirt_color)
	var pants := _material(pants_color)
	var hair := _material(hair_color)
	var eye := _material(Color(0.10, 0.10, 0.14))
	var shoe := _material(Color(0.30, 0.24, 0.18))

	_box(_model, Vector3(0.62, 0.72, 0.38), Vector3(0, 1.05, 0), shirt)
	_box(_model, Vector3(0.66, 0.16, 0.42), Vector3(0, 0.72, 0), pants)
	_sphere(_model, 0.36, Vector3(0, 1.70, 0), skin, Vector3(1.0, 1.05, 0.95))
	_sphere(_model, 0.37, Vector3(0, 1.92, -0.03), hair, Vector3(1.03, 0.52, 1.02))
	_sphere(_model, 0.055, Vector3(-0.13, 1.74, 0.32), eye)
	_sphere(_model, 0.055, Vector3(0.13, 1.74, 0.32), eye)
	_sphere(_model, 0.07, Vector3(0, 1.58, 0.34), _material(Color(0.90, 0.48, 0.45)), Vector3(1.2, 0.5, 0.5))

	_arm_l = _pivot(_model, Vector3(-0.40, 1.33, 0))
	_arm_r = _pivot(_model, Vector3(0.40, 1.33, 0))
	_box(_arm_l, Vector3(0.18, 0.62, 0.20), Vector3(0, -0.30, 0), shirt)
	_box(_arm_r, Vector3(0.18, 0.62, 0.20), Vector3(0, -0.30, 0), shirt)
	_sphere(_arm_l, 0.10, Vector3(0, -0.63, 0), skin)
	_sphere(_arm_r, 0.10, Vector3(0, -0.63, 0), skin)

	_leg_l = _pivot(_model, Vector3(-0.17, 0.68, 0))
	_leg_r = _pivot(_model, Vector3(0.17, 0.68, 0))
	_box(_leg_l, Vector3(0.22, 0.62, 0.24), Vector3(0, -0.30, 0), pants)
	_box(_leg_r, Vector3(0.22, 0.62, 0.24), Vector3(0, -0.30, 0), pants)
	_box(_leg_l, Vector3(0.24, 0.14, 0.34), Vector3(0, -0.62, 0.05), shoe)
	_box(_leg_r, Vector3(0.24, 0.14, 0.34), Vector3(0, -0.62, 0.05), shoe)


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


func _box(parent: Node3D, size: Vector3, pos: Vector3, m: Material) -> void:
	var mesh := BoxMesh.new()
	mesh.size = size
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
