extends Node3D

## Titik masuk game: merakit dunia, Sim, kamera, mode bangun, NPC, dan HUD.

const SIM_SCENE := preload("res://scenes/Sim.tscn")

var world: World
var env_cycle: EnvironmentCycle
var player: Sim
var camera_rig: CameraRig
var build: BuildMode
var hud: HUD
var npcs: Array[Sim] = []
var _fruits: Array[Dictionary] = []
var _fruit_root: Node3D
var _fruit_time: float = 0.0
var _near_interactable: Dictionary = {}


func _ready() -> void:
	world = World.new()
	world.name = "World"
	add_child(world)

	env_cycle = EnvironmentCycle.new()
	env_cycle.name = "EnvironmentCycle"
	add_child(env_cycle)

	player = SIM_SCENE.instantiate() as Sim
	player.name = "Player"
	player.is_player = true
	player.sim_name = "Rojali"
	player.shirt_color = Color(0.18, 0.62, 0.90)
	player.pants_color = Color(0.26, 0.34, 0.52)
	add_child(player)
	player.global_position = _ground_snap(GameState.player_pos)

	camera_rig = CameraRig.new()
	camera_rig.name = "CameraRig"
	add_child(camera_rig)
	camera_rig.target_node = player
	camera_rig.tapped.connect(_on_tapped)

	build = BuildMode.new()
	build.name = "BuildMode"
	add_child(build)
	build.setup(camera_rig.camera)

	hud = HUD.new()
	hud.name = "HUD"
	add_child(hud)
	hud.setup(player, world, build)
	hud.catalog_selected.connect(build.select_item)
	hud.erase_toggled.connect(build.toggle_erase)
	hud.rotate_pressed.connect(build.rotate_ghost)
	hud.teleport_requested.connect(_on_teleport)
	hud.reset_requested.connect(_on_reset)
	hud.interact_pressed.connect(_try_interact)

	_spawn_world_interactables()
	_spawn_npcs()
	_spawn_fruits()

	GameState.toast.emit("Selamat datang di Adventure Rojali! Kumpulkan Buah Rojali dan bangun rumahmu.")


func _spawn_world_interactables() -> void:
	var root := Node3D.new()
	root.name = "WorldInteractables"
	add_child(root)
	var crates := [
		{"id": "crate_v1", "name": "Peti Harta Desa", "type": "crate", "pos": Vector3(10, World.height(10, 16), 16), "rot": 0.3, "action": "crate", "message": "Peti kayu terbuka! Dapat Rp 50.000~", "effect": {"money": 50000, "senang": 8.0}},
		{"id": "crate_v2", "name": "Peti Taman", "type": "crate", "pos": Vector3(-10, World.height(-10, 14), 14), "rot": -0.4, "action": "crate", "message": "Ada koin di dalam peti! +Rp 50.000", "effect": {"money": 50000, "senang": 8.0}},
		{"id": "crate_j", "name": "Peti Monas", "type": "crate", "pos": Vector3(-96, World.height(-96, -100), -100), "rot": 0.2, "action": "crate", "message": "Peti di kota! +Rp 75.000", "effect": {"money": 75000, "senang": 10.0}},
		{"id": "crate_b", "name": "Peti Borobudur", "type": "crate", "pos": Vector3(95, World.height(95, -98), -98), "rot": 0.6, "action": "crate", "message": "Harta di candi! +Rp 75.000", "effect": {"money": 75000, "senang": 10.0}},
		{"id": "crate_bali", "name": "Peti Pantai", "type": "crate", "pos": Vector3(-128, World.height(-128, 114), 114), "rot": -0.2, "action": "crate", "message": "Peti pantai! +Rp 75.000", "effect": {"money": 75000, "senang": 10.0}},
	]
	for data in world.world_interactables + crates:
		var prop := PropFactory.make(str(data["type"]))
		prop.position = data["pos"]
		prop.rotation.y = float(data.get("rot", 0.0))
		root.add_child(prop)
		for body in prop.find_children("*", "StaticBody3D", true, false):
			body.set_meta("interactable", data)


func _spawn_fruits() -> void:
	_fruit_root = Node3D.new()
	_fruit_root.name = "BuahRojali"
	add_child(_fruit_root)
	var trail := [
		Vector2(4, 16), Vector2(8, 12), Vector2(12, 8), Vector2(16, 2),
		Vector2(-18, -20), Vector2(-32, -34), Vector2(-48, -48), Vector2(-66, -64),
		Vector2(-82, -80), Vector2(-96, -92),
		Vector2(20, -18), Vector2(36, -34), Vector2(52, -50), Vector2(68, -68),
		Vector2(84, -86),
		Vector2(26, 24), Vector2(42, 38), Vector2(58, 52), Vector2(74, 66),
		Vector2(90, 80),
		Vector2(-22, 28), Vector2(-40, 44), Vector2(-58, 60), Vector2(-76, 76),
		Vector2(-94, 92), Vector2(-110, 108),
	]
	var fruit_mat := TextureFactory.material(Color(1.0, 0.52, 0.10), "plaster", 1.0, 0.35, 0.22)
	var leaf_mat := TextureFactory.material(Color(0.18, 0.78, 0.28), "grass", 1.0, 0.65)
	var stem_mat := TextureFactory.material(Color(0.45, 0.30, 0.12), "wood", 1.0)
	var sphere := SphereMesh.new()
	sphere.radius = 0.42
	sphere.height = 0.84
	sphere.radial_segments = 12
	sphere.rings = 8
	var leaf := SphereMesh.new()
	leaf.radius = 0.20
	leaf.height = 0.10
	leaf.radial_segments = 8
	leaf.rings = 4
	var stem := CylinderMesh.new()
	stem.top_radius = 0.04
	stem.bottom_radius = 0.05
	stem.height = 0.22

	for i in range(trail.size()):
		var p: Vector2 = trail[i]
		var node := Node3D.new()
		var body := MeshInstance3D.new()
		body.mesh = sphere
		body.material_override = fruit_mat
		node.add_child(body)
		var lf := MeshInstance3D.new()
		lf.mesh = leaf
		lf.position = Vector3(0.16, 0.46, 0)
		lf.scale = Vector3(1.3, 0.6, 0.8)
		lf.material_override = leaf_mat
		node.add_child(lf)
		var st := MeshInstance3D.new()
		st.mesh = stem
		st.position = Vector3(0, 0.48, 0)
		st.material_override = stem_mat
		node.add_child(st)
		var base_y := World.height(p.x, p.y) + 1.15
		node.position = Vector3(p.x, base_y, p.y)
		_fruit_root.add_child(node)
		_fruits.append({"node": node, "pos": Vector3(p.x, base_y, p.y), "phase": float(i) * 0.6, "active": true})


func _update_fruits(delta: float) -> void:
	_fruit_time += delta
	for f in _fruits:
		if not f["active"]:
			continue
		var node: Node3D = f["node"]
		node.rotation.y += delta * 2.4
		node.position.y = f["pos"].y + sin(_fruit_time * 3.0 + f["phase"]) * 0.22
		if player != null and player.global_position.distance_to(node.position) < 1.9:
			f["active"] = false
			node.visible = false
			GameState.fruits_collected += 1
			GameState.apply_effect({"money": 25000, "senang": 3.0})
			GameState.save_game()
			GameState.toast.emit("Buah Rojali %d! +Rp 25.000" % GameState.fruits_collected)


func _spawn_npcs() -> void:
	var defs := [
		{
			"name": "Kakek Rojali", "pos": Vector3(4, 0, -4),
			"shirt": Color(0.86, 0.52, 0.24), "pants": Color(0.36, 0.30, 0.24),
			"lines": ["Selamat datang di Desa Rojali, Nak!", "Coba bangun rumah di mode Bangun [B].", "Jangan lupa makan dan istirahat, ya!"],
		},
		{
			"name": "Bu Sari", "pos": Vector3(-16, 0, -14),
			"shirt": Color(0.92, 0.40, 0.52), "pants": Color(0.35, 0.32, 0.45),
			"lines": ["Warungku selalu buka~", "Bantu aku berjualan biar dapat uang tambahan!", "Nasi gorengnya paling enak di desa ini."],
		},
		{
			"name": "Pak Tani", "pos": Vector3(20, 0, 8),
			"shirt": Color(0.42, 0.68, 0.32), "pants": Color(0.40, 0.34, 0.26),
			"lines": ["Hari ini panas sekali!", "Taman bunga di desa makin cantik.", "Ayo rawat tanaman bersama!"],
		},
		{
			"name": "Rani", "pos": Vector3(-112, 0, -94),
			"shirt": Color(0.28, 0.56, 0.92), "pants": Color(0.24, 0.28, 0.42),
			"lines": ["Monas menjulang tinggi, kan?", "Jakarta ramai tapi taman Monas adem."],
		},
		{
			"name": "Made", "pos": Vector3(-120, 0, 116),
			"shirt": Color(0.96, 0.74, 0.24), "pants": Color(0.30, 0.42, 0.34),
			"lines": ["Selamat datang di Pantai Bali!", "Air kelapanya segar banget~", "Santai di gazebo sambil lihat laut."],
		},
		{
			"name": "Bima", "pos": Vector3(98, 0, 102),
			"shirt": Color(0.88, 0.32, 0.22), "pants": Color(0.30, 0.28, 0.30),
			"lines": ["Bromo pagi ini sangat indah!", "Hati-hati di dekat kawah, ya.", "Dari sini kelihatan seluruh pulau."],
		},
	]
	for d in defs:
		var sim := SIM_SCENE.instantiate() as Sim
		var p: Vector3 = d["pos"]
		sim.sim_name = str(d["name"])
		sim.shirt_color = d["shirt"]
		sim.pants_color = d["pants"]
		sim.dialogue_lines = d["lines"]
		add_child(sim)
		sim.global_position = Vector3(p.x, World.height(p.x, p.z) + 0.1, p.z)
		npcs.append(sim)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		var key := (event as InputEventKey).keycode
		if key == KEY_B:
			if GameState.build_mode:
				build.cancel()
			GameState.set_build_mode(not GameState.build_mode)
		elif key == KEY_R and GameState.build_mode:
			build.rotate_ghost()
		elif key == KEY_F:
			_try_interact()


func _process(delta: float) -> void:
	if GameState.build_mode:
		build.update_preview(camera_rig.last_pointer_pos)
	_update_fruits(delta)
	_hud_context()

	if player != null:
		var ground := World.height(player.global_position.x, player.global_position.z)
		if player.global_position.y < ground - 0.4 or player.global_position.y < -6.0:
			player.global_position = Vector3(player.global_position.x, ground + 0.25, player.global_position.z)
			player.velocity.y = 0.0


func _hud_context() -> void:
	_near_interactable = {}
	if player == null or GameState.build_mode:
		hud.set_context_action(false)
		return
	var best_dist := 3.6
	for data in world.world_interactables:
		var d: float = player.global_position.distance_to(data["pos"])
		if d < best_dist:
			best_dist = d
			_near_interactable = data
	for prop in build.placed_root.get_children():
		var bodies := prop.find_children("*", "StaticBody3D", true, false)
		if bodies.is_empty():
			continue
		var item_dist: float = player.global_position.distance_to((prop as Node3D).global_position)
		if item_dist < best_dist:
			best_dist = item_dist
			_near_interactable = (bodies[0] as StaticBody3D).get_meta("interactable", {})
	for npc in npcs:
		var nd: float = player.global_position.distance_to(npc.global_position)
		if nd < 2.8 and nd < best_dist:
			best_dist = nd
			_near_interactable = {"name": npc.sim_name, "npc": npc, "action": "social"}

	if not _near_interactable.is_empty():
		hud.set_context_action(true, "Interaksi: " + str(_near_interactable.get("name", "Objek")) + " [F]")
	else:
		hud.set_context_action(false)


func _on_tapped(screen_pos: Vector2, world_pos: Vector3, interactable: Dictionary) -> void:
	if GameState.build_mode:
		if build.erase_mode:
			build.try_erase(screen_pos)
		else:
			build.try_place(screen_pos)
		return
	if not interactable.is_empty():
		_perform_action(interactable)
		return
	player.set_destination(world_pos)


func _try_interact() -> void:
	if _near_interactable.is_empty():
		return
	_perform_action(_near_interactable)


func _perform_action(data: Dictionary) -> void:
	if data.has("npc"):
		(data["npc"] as Sim).interact()
		return
	var action := str(data.get("action", "fun"))
	var effect: Dictionary = data.get("effect", {})
	if action == "sleep":
		GameState.hour = fposmod(GameState.hour + 3.0, 24.0)
	GameState.apply_effect(effect)
	var msg := str(data.get("message", "Berinteraksi..."))
	GameState.speech.emit("Rojali", msg)
	GameState.toast.emit(str(data.get("name", "Objek")) + " • " + msg)


func _ground_snap(pos: Vector3) -> Vector3:
	return Vector3(pos.x, World.height(pos.x, pos.z) + 0.25, pos.z)


func _on_teleport(pos: Vector3) -> void:
	if player == null:
		return
	var target := _ground_snap(pos)
	player.clear_destination()
	player.global_position = target
	player.velocity = Vector3.ZERO
	GameState.player_pos = target
	GameState.save_game()
	GameState.toast.emit("Tiba di tujuan!")


func _on_reset() -> void:
	GameState.reset_game()
	build._load_placed_items()
	_on_teleport(GameState.player_pos)
