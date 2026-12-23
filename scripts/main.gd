extends Node3D
## Adventure Rojali: open world third-person di kota bergaya Indonesia.

const HudScript := preload("res://scripts/hud.gd")
const CityScript := preload("res://scripts/city.gd")
const HumanScript := preload("res://scripts/human.gd")
const Settings := preload("res://scripts/settings.gd")
const SoundScript := preload("res://scripts/sound.gd")
const WALK := 2.6
const RUN := 6.4

var city: Node3D
var hud: CanvasLayer
var player: CharacterBody3D
var player_model: Node3D
var camera: Camera3D
var arm: SpringArm3D
var rig: Node3D

var yaw := 0.0
var pitch := -0.24
var look_idle := 9.0
var vehicles: Array = []     # CharacterBody3D dengan meta: kind, speed
var riding: CharacterBody3D
var traffic: Array = []
var walkers: Array = []
var busy := 0.0              # sisa waktu animasi pukul
var money := 0
var fullness := 80.0
var eating := 0.0
var meal := []
var plate: Node3D
var people_still: Array = []
var mission := {}            # type, step, target
var marker: Node3D
var message_timer := 0.0
var rng := RandomNumberGenerator.new()
var sound: Node
var step_distance := 0.0
var lean := 0.0
var steer := 0.0


func _ready() -> void:
	rng.seed = 7
	city = CityScript.new()
	add_child(city)
	_build_player()
	_build_vehicles()
	_build_people()
	_build_crowd()
	_build_marker()
	hud = HudScript.new()
	add_child(hud)
	sound = SoundScript.new()
	add_child(sound)
	hud.action.connect(_on_action)
	hud.look.connect(func(relative: Vector2):
		yaw -= relative.x * 0.006
		pitch = clampf(pitch - relative.y * 0.004, -0.9, 0.15)
		look_idle = 0.0)
	money = Settings.money
	hud.minimap.shops = city.shops
	_apply_quality()
	_new_mission("ojek")
	hud.toast("Halo Rojali! Ikuti titik kuning di peta.")
	print("ROJALI: kota siap")


func _apply_quality() -> void:
	var quality: int = Settings.quality
	get_viewport().msaa_3d = Viewport.MSAA_2X if quality == 2 else Viewport.MSAA_DISABLED
	get_viewport().scaling_3d_scale = 0.7 if quality == 0 else 1.0
	for light in city.find_children("*", "DirectionalLight3D", true, false):
		light.shadow_enabled = quality > 0
	if not Settings.music:
		sound.toggle_music()


func _back_to_menu() -> void:
	Settings.money = money
	Settings.store()
	get_tree().change_scene_to_file("res://menu.tscn")


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		_back_to_menu()
	elif what == NOTIFICATION_APPLICATION_PAUSED:
		Settings.money = money
		Settings.store()


# ---------------------------------------------------------------- pembuatan

func _capsule_body(radius: float, height: float) -> CharacterBody3D:
	var body := CharacterBody3D.new()
	var shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = radius
	capsule.height = height
	shape.shape = capsule
	shape.position.y = height / 2
	body.add_child(shape)
	return body


func _person(tint: Color, lod: int, kind := "man") -> Node3D:
	var person: Node3D = HumanScript.new()
	add_child(person)
	person.setup(tint, lod, kind)
	return person


func _build_player() -> void:
	player = _capsule_body(0.35, 1.8)
	player.position = Vector3(3, 0.1, 14)
	add_child(player)
	player_model = _person(Color(1.0, 0.25, 0.22), 0)
	player_model.add_peci()
	player_model.reparent(player, false)
	player_model.rotation.y = PI

	rig = Node3D.new()
	add_child(rig)
	arm = SpringArm3D.new()
	arm.spring_length = 4.2
	arm.margin = 0.3
	arm.add_excluded_object(player.get_rid())
	rig.add_child(arm)
	camera = Camera3D.new()
	camera.fov = 62
	camera.far = 900
	arm.add_child(camera)
	rig.position = player.position + Vector3(0, 1.7, 0)


func _add_vehicle(kind: String, pos: Vector3, heading: float, color: Color) -> CharacterBody3D:
	var body := CharacterBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	if kind == "motor":
		box.size = Vector3(0.9, 1.0, 2.1)
	elif kind == "bus":
		box.size = Vector3(2.6, 2.2, 10.5)
	elif kind == "truk":
		box.size = Vector3(2.4, 1.8, 8.8)
	else:
		box.size = Vector3(2.0, 1.1, 4.4)
	shape.shape = box
	shape.position.y = box.size.y / 2 + 0.05
	body.add_child(shape)
	if kind == "motor":
		var model: Node3D = load("res://models/motor.glb").instantiate()
		model.scale = Vector3.ONE * 1.25
		body.add_child(model)
	elif kind == "bus":
		var bus_path := "res://models/coach_tour_bus.glb" if ResourceLoader.exists("res://models/coach_tour_bus.glb") else "res://models/bus.glb"
		var model: Node3D = load(bus_path).instantiate()
		if bus_path.ends_with("coach_tour_bus.glb"):
			model.scale = Vector3.ONE * 5.8
			model.position.y = 1.93
		else:
			model.scale = Vector3.ONE * 1.05
		body.add_child(model)
	elif kind == "truk":
		var model: Node3D = load("res://models/box_truck.glb").instantiate()
		model.scale = Vector3.ONE * 1.1
		body.add_child(model)
	else:
		body.add_child(city.car_model(color, "sedan"))
	body.position = pos
	body.rotation.y = heading
	body.set_meta("kind", kind)
	body.set_meta("speed", 0.0)
	add_child(body)
	vehicles.append(body)
	return body


func _build_vehicles() -> void:
	_add_vehicle("motor", Vector3(5.2, 0.05, 8), PI, Color.BLACK)
	_add_vehicle("mobil", Vector3(-3.6, 0.05, 2), PI, Color("#c4121a"))
	_add_vehicle("motor", Vector3(43, 0.05, -30), 0, Color.BLACK)
	_add_vehicle("motor", Vector3(-83, 0.05, 90), 0, Color.BLACK)
	_add_vehicle("mobil", Vector3(123, 0.05, -70), 0, Color("#f9a825"))
	_add_vehicle("mobil", Vector3(-117, 0.05, -100), PI, Color("#6a1b9a"))
	_add_vehicle("mobil", Vector3(-43, 0.05, 30), 0, Color("#1565c0"))
	# Kendaraan khas BUSSID: bus dan truk bisa dinaiki
	_add_vehicle("bus", Vector3(-120, 0.05, -120), PI / 2, Color("#1e88e5"))
	_add_vehicle("bus", Vector3(80, 0.05, 120), 0, Color("#2e7d32"))
	_add_vehicle("bus", Vector3(-200, 0.05, 200), 0, Color("#c62828"))
	_add_vehicle("truk", Vector3(-80, 0.05, 60), PI, Color("#f57c00"))
	_add_vehicle("truk", Vector3(120, 0.05, -20), -PI / 2, Color("#8d5a36"))
	_add_vehicle("truk", Vector3(200, 0.05, -180), PI / 2, Color("#6d4c41"))
	# Lalu lintas: berjalan lurus, lalu muncul lagi di sekitar pemain.
	var colors := [Color("#eceff1"), Color("#1e88e5"), Color("#2e7d32"), Color("#37474f"), Color("#f9a825"), Color("#c62828")]
	var roads := [-320.0, -280.0, -240.0, -200.0, -160.0, -120.0, -80.0, -40.0, 0.0, 40.0, 80.0, 120.0, 160.0, 200.0, 240.0, 280.0, 320.0]
	for i in 54:
		var along_z := i % 2 == 0
		var road: float = roads[i % roads.size()]
		var direction := 1.0 if i % 4 < 2 else -1.0
		var vkind := "sedan"
		if i % 6 == 1:
			vkind = "angkot"
		elif i % 6 == 4:
			vkind = "bus"
		elif i % 6 == 5:
			vkind = "truk"
		var car: Node3D = city.car_model(colors[i % colors.size()], vkind)
		add_child(car)
		var offset := rng.randf_range(-360, 360)
		var lane := 2.6 * direction
		car.position = Vector3(road - lane, 0, offset) if along_z else Vector3(offset, 0, road + lane)
		car.rotation.y = (0.0 if direction > 0 else PI) if along_z else direction * PI / 2
		var spd := rng.randf_range(6, 10)
		if vkind == "bus" or vkind == "truk":
			spd = rng.randf_range(4.5, 7.5)
		traffic.append({"node": car, "speed": spd, "along_z": along_z, "lane": -lane if along_z else lane})


## Titik keliling trotoar sebuah petak.
func _loop_around(block_x: float, block_z: float) -> Array:
	var half := 13.6
	return [Vector3(block_x - half, 0.16, block_z - half), Vector3(block_x + half, 0.16, block_z - half),
		Vector3(block_x + half, 0.16, block_z + half), Vector3(block_x - half, 0.16, block_z + half)]


func _place_walker(walker: Dictionary, around: Vector3) -> void:
	var block_x := clampf(floorf(around.x / 40) * 40 + 20 + rng.randi_range(-3, 3) * 40, -380, 380)
	var block_z := clampf(floorf(around.z / 40) * 40 + 20 + rng.randi_range(-3, 3) * 40, -380, 380)
	walker.points = _loop_around(block_x, block_z)
	var start := rng.randi_range(0, 3)
	walker.next = (start + 1) % 4
	walker.node.position = walker.points[start]
	walker.node.reset_physics_interpolation()


func _build_people() -> void:
	var shirts := [Color.WHITE, Color(0.35, 0.6, 1), Color(0.4, 0.9, 0.45), Color(1, 0.65, 0.25), Color(0.8, 0.45, 1), Color(1.0, 0.5, 0.7), Color(0.2, 0.7, 0.8)]
	var kinds := ["man", "woman", "kid", "man", "woman", "man"]
	for i in (18 if Settings.quality == 0 else 36):
		var kind: String = kinds[i % kinds.size()]
		var model := _person(shirts[i % shirts.size()], 3, kind)
		_no_shadow(model)
		var walker := {"node": model, "points": [], "next": 0, "down": 0.0}
		_place_walker(walker, player.position)
		model.play("walk")
		walkers.append(walker)


func _no_shadow(person: Node3D) -> void:
	for mesh in person.find_children("*", "MeshInstance3D", true, false):
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Penjual, pembeli, dan pengunjung yang diam di tempat.
func _build_crowd() -> void:
	var shirts := [Color.WHITE, Color(0.35, 0.6, 1), Color(0.4, 0.9, 0.45), Color(1, 0.65, 0.25), Color(0.8, 0.45, 1), Color(1, 0.4, 0.5), Color(0.6, 0.9, 0.9)]
	var kinds := ["man", "woman", "man", "kid", "woman", "man"]
	for i in city.crowd.size():
		var spot: Dictionary = city.crowd[i]
		var kind: String = kinds[i % kinds.size()]
		var model := _person(shirts[i % shirts.size()], 3, kind)
		_no_shadow(model)
		model.position = spot.pos
		model.rotation.y = spot.face
		model.play(spot.pose)
		people_still.append(model)


## Orang yang jauh disembunyikan dan animasinya dihentikan supaya HP tidak berat.
func _save_power(person: Node3D, from: Vector3) -> void:
	var distance := person.position.distance_to(from)
	person.visible = distance < 80
	person.anim.active = distance < 45


func _build_marker() -> void:
	marker = Node3D.new()
	add_child(marker)
	var beam := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = 1.4
	mesh.bottom_radius = 1.4
	mesh.height = 14
	mesh.cap_top = false
	mesh.cap_bottom = false
	beam.mesh = mesh
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(1.0, 0.85, 0.1, 0.3)
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	beam.material_override = material
	beam.position.y = 7
	marker.add_child(beam)


# ---------------------------------------------------------------- misi

## Titik acak di trotoar tepi jalan, tidak terlalu jauh dari pemain.
func _random_spot() -> Vector3:
	var here := player.position if player else Vector3.ZERO
	var side := 6.0 if rng.randf() < 0.5 else -6.0
	if rng.randf() < 0.5:
		var road := clampf(snappedf(here.x, 40) + rng.randi_range(-5, 5) * 40, -400, 400)
		var x := clampf(road + side, -394, 394)
		return Vector3(x, 0.16, clampf(here.z + rng.randf_range(-220, 220), -390, 390))
	var road_z := clampf(snappedf(here.z, 40) + rng.randi_range(-5, 5) * 40, -400, 400)
	return Vector3(clampf(here.x + rng.randf_range(-220, 220), -390, 390), 0.16, clampf(road_z + side, -394, 394))


func _new_mission(type: String) -> void:
	var target := _random_spot()
	while target.distance_to(player.position) < 30:
		target = _random_spot()
	mission = {"type": type, "step": 0, "target": target}
	if type == "copet":
		var thief := _person(Color(0.08, 0.08, 0.08), 1)
		thief.position = target
		mission["thief"] = thief
	marker.position = target


func _mission_text() -> String:
	if mission.type == "copet":
		return "Misi: tangkap copet berbaju hitam (PUKUL)"
	return "Misi ojek: " + ("jemput penumpang" if mission.step == 0 else "antar ke tujuan (naik motor)")


func _reward(amount: int, text: String) -> void:
	money += amount
	sound.play("coin", -4)
	hud.toast(text + "  +Rp" + str(amount))


func _update_mission() -> void:
	if mission.type != "ojek":
		return
	var body: Node3D = riding if riding else player
	if Vector2(body.position.x - mission.target.x, body.position.z - mission.target.z).length() > 4.0:
		return
	if riding == null or riding.get_meta("kind") != "motor":
		if message_timer <= 0:
			hud.toast("Naik motor dulu untuk narik ojek.")
			message_timer = 4
		return
	if mission.step == 0:
		mission.step = 1
		var next := _random_spot()
		while next.distance_to(body.position) < 50:
			next = _random_spot()
		mission.target = next
		marker.position = next
		hud.toast("Penumpang naik. Antar ke tujuan!")
	else:
		_reward(25000, "Sampai tujuan!")
		_new_mission("copet")


# ---------------------------------------------------------------- aksi

func _nearest_vehicle() -> CharacterBody3D:
	var found: CharacterBody3D
	var best := 3.4
	for v in vehicles:
		var d: float = v.position.distance_to(player.position)
		if d < best:
			best = d
			found = v
	return found


func _nearest_shop() -> Dictionary:
	var best := 2.6
	var found := {}
	for shop in city.shops:
		var d := Vector2(shop.pos.x - player.position.x, shop.pos.z - player.position.z).length()
		if d < best:
			best = d
			found = shop
	return found


func _buy(item: Array, shop: Dictionary) -> void:
	if money < item[1]:
		hud.toast("Uang kurang. Selesaikan misi dulu.")
		return
	money -= item[1]
	meal = item
	eating = 4.0
	sound.play("coin", -6)
	player.velocity = Vector3.ZERO
	player.get_child(0).disabled = true
	player.position = shop.seat
	player.reset_physics_interpolation()
	player_model.rotation.y = shop.face
	player_model.play("sit")
	yaw = 0.9
	plate = Node3D.new()
	add_child(plate)
	plate.position = shop.table + Vector3(0, 0.99, 0.15)
	for data in [[0.24, 0.03, Color.WHITE, Vector3.ZERO], [0.1, 0.09, Color("#fdf6e3"), Vector3(-0.07, 0.04, 0)], [0.08, 0.07, Color("#a0621f"), Vector3(0.09, 0.04, 0.03)]]:
		var part := MeshInstance3D.new()
		var mesh := CylinderMesh.new()
		mesh.top_radius = data[0] * 0.7 if data[1] > 0.05 else data[0]
		mesh.bottom_radius = data[0]
		mesh.height = data[1]
		part.mesh = mesh
		part.material_override = city.mat(data[2])
		part.position = data[3]
		plate.add_child(part)
	hud.toast("Selamat makan...")


func _eat(delta: float) -> void:
	eating -= delta
	if eating > 0:
		return
	fullness = minf(fullness + meal[2], 100)
	hud.toast("Kenyang! %s enak sekali." % meal[0])
	plate.queue_free()
	player.get_child(0).disabled = false
	player.position += Vector3(0.9, 0, 0)
	player.reset_physics_interpolation()
	player_model.play("idle")


func _on_action(id: String) -> void:
	if eating > 0 and id != "menu" and id != "musik":
		return
	if id == "menu":
		_back_to_menu()
	elif id == "klakson":
		var pitch := 1.0
		if riding:
			if riding.get_meta("kind") == "motor":
				pitch = 1.25
			elif riding.get_meta("kind") in ["bus", "truk"]:
				pitch = 0.72
		sound.play("horn", -5, pitch)
	elif id == "musik":
		hud.toast("Musik " + ("nyala" if sound.toggle_music() else "mati"))
	elif id == "naik":
		if riding:
			_dismount()
		elif eating <= 0:
			var shop := _nearest_shop()
			var v := _nearest_vehicle()
			if not shop.is_empty():
				hud.open_menu(shop.name, shop.menu, _buy.bind(shop))
			elif v:
				_mount(v)
	elif id == "lompat" and riding == null and player.is_on_floor():
		player.velocity.y = 6.0
		sound.play("jump", -6)
		busy = 0
	elif id == "pukul" and riding == null and busy <= 0:
		busy = 0.45
		player_model.anim.play("punch", 0.08)
		_hit()


func _hit() -> void:
	sound.play("punch", -4)
	var forward := player_model.global_basis.z.normalized()
	if mission.type == "copet":
		var thief: Node3D = mission.thief
		var to := thief.position - player.position
		if to.length() < 2.4 and forward.dot(to.normalized()) > 0.3:
			thief.play("down")
			get_tree().create_timer(2.5).timeout.connect(thief.queue_free)
			_reward(50000, "Copet tertangkap!")
			_new_mission("ojek")
			return
	for w in walkers:
		var to: Vector3 = w.node.position - player.position
		if w.down <= 0 and to.length() < 1.8 and forward.dot(to.normalized()) > 0.3:
			w.down = 3.0
			w.node.play("down")
			money = maxi(money - 5000, 0)
			hud.toast("Jangan pukul warga!  -Rp5000")
			return


func _mount(v: CharacterBody3D) -> void:
	riding = v
	player.get_child(0).disabled = true
	player.velocity = Vector3.ZERO
	arm.add_excluded_object(v.get_rid())
	var kind: String = v.get_meta("kind")
	arm.spring_length = 8.5 if kind in ["bus", "truk"] else 6.5
	player_model.visible = kind == "motor"
	player_model.play("sit")
	yaw = v.rotation.y + PI
	steer = 0.0
	lean = 0.0


func _dismount() -> void:
	var side := riding.global_basis.x.normalized()
	var space := get_world_3d().direct_space_state
	var offset := 2.8 if riding.get_meta("kind") in ["bus", "truk"] else 1.8
	var spot := riding.position + side * offset
	var query := PhysicsRayQueryParameters3D.create(riding.position + Vector3.UP, spot + Vector3.UP)
	query.exclude = [riding.get_rid()]
	if space.intersect_ray(query):
		spot = riding.position - side * offset
	var riding_heading := riding.rotation.y
	riding.set_meta("speed", 0.0)
	riding.get_child(1).rotation.z = 0.0
	sound.drive("", 0, false)
	arm.remove_excluded_object(riding.get_rid())
	arm.spring_length = 4.2
	riding = null
	player.position = spot + Vector3(0, 0.2, 0)
	player.get_child(0).disabled = false
	player_model.visible = true
	player_model.rotation = Vector3(0, riding_heading, 0)
	player.reset_physics_interpolation()
	player_model.play("idle")


# ---------------------------------------------------------------- loop

func _physics_process(delta: float) -> void:
	var stick: Vector2 = hud.stick
	stick += Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	stick = stick.limit_length(1.0)
	busy -= delta
	message_timer -= delta
	look_idle += delta

	fullness = maxf(fullness - delta * 0.25, 0)
	if eating > 0:
		_eat(delta)
	elif riding:
		_drive(stick, delta)
	else:
		_walk(stick, delta)
	_move_world(delta)
	_update_mission()
	_update_camera(delta)

	var near := _nearest_vehicle() if riding == null else null
	var label := "TURUN" if riding else ("NAIK" if near else "")
	if riding == null and eating <= 0 and not _nearest_shop().is_empty():
		label = "BELI"
	elif eating > 0:
		label = ""
	var speed: float = absf(riding.get_meta("speed")) * 3.6 if riding else 0.0
	hud.refresh(label, riding != null, money, int(fullness), _mission_text(), int(speed))
	hud.minimap.update_view(riding.position if riding else player.position, yaw, mission.target, vehicles)


func _walk(stick: Vector2, delta: float) -> void:
	var direction := Vector3(stick.x, 0, stick.y).rotated(Vector3.UP, yaw)
	var fast: bool = (hud.running or Input.is_key_pressed(KEY_SHIFT)) and fullness > 0
	var speed := RUN if fast else WALK
	if busy > 0:
		speed = 0.0
	var flat := Vector2(player.velocity.x, player.velocity.z)
	var wanted := Vector2(direction.x, direction.z) * speed
	flat = flat.move_toward(wanted, (16.0 if wanted.length() > flat.length() else 22.0) * delta)
	player.velocity.x = flat.x
	player.velocity.z = flat.y
	player.velocity.y -= 18.0 * delta
	player.move_and_slide()
	if direction.length() > 0.1 and speed > 0:
		player_model.rotation.y = lerp_angle(player_model.rotation.y, atan2(direction.x, direction.z), 9 * delta)
		# Kamera pelan-pelan mengikuti arah jalan.
		if look_idle > 1.2 and stick.y < 0.3:
			yaw = lerp_angle(yaw, player_model.rotation.y + PI, 1.1 * delta)
	if busy > 0:
		return
	if not player.is_on_floor() and absf(player.velocity.y) > 1.0:
		player_model.play("jump")
	else:
		# Kecepatan animasi mengikuti kecepatan kaki supaya tidak meluncur.
		var pace := Vector2(player.velocity.x, player.velocity.z).length()
		if pace > 3.6:
			player_model.play("run", clampf(pace / 5.5, 0.7, 1.25))
		elif pace > 0.25:
			player_model.play("walk", clampf(pace / 1.8, 0.6, 1.7))
		else:
			player_model.play("idle")
		if player.is_on_floor() and pace > 0.5:
			step_distance += pace * delta
			if step_distance > (1.5 if pace > 3.6 else 0.85):
				step_distance = 0.0
				sound.play("step", -8, randf_range(0.85, 1.15))


func _drive(stick: Vector2, delta: float) -> void:
	var kind: String = riding.get_meta("kind")
	var top := 20.0
	var accel := 20.0
	if kind == "mobil":
		top = 24.0
	elif kind == "bus":
		top = 18.0
		accel = 10.0
	elif kind == "truk":
		top = 16.0
		accel = 9.0
	if not hud.running:
		top *= 0.65
	var speed: float = riding.get_meta("speed")
	speed = move_toward(speed, -stick.y * top, (accel if absf(stick.y) > 0.1 else 8.0) * delta)
	var turn := clampf(speed / 6.0, -1.0, 1.0)
	steer = move_toward(steer, stick.x, 4.5 * delta)
	riding.rotation.y -= steer * turn * 1.9 * delta
	var forward := riding.global_basis.z.normalized()
	riding.velocity = forward * speed + Vector3(0, -6, 0)
	riding.move_and_slide()
	var after := Vector3(riding.velocity.x, 0, riding.velocity.z).dot(forward)
	if absf(speed) > 8 and absf(after) < absf(speed) * 0.5:
		sound.play("impact", -4)
	riding.set_meta("speed", after)
	var motor: bool = riding.get_meta("kind") == "motor"
	lean = lerpf(lean, steer * clampf(after / 14.0, -1.0, 1.0) * (0.42 if motor else -0.04), 8 * delta)
	riding.get_child(1).rotation.z = lean
	sound.drive(riding.get_meta("kind"), clampf(absf(after) / top, 0.0, 1.0), absf(steer) > 0.75 and absf(after) > 11)
	player.position = riding.position
	player_model.rotation = Vector3(0, riding.rotation.y, lean if motor else 0.0)
	player_model.position = Vector3(0, 0.1, -0.2) if motor else Vector3.ZERO
	if look_idle > 1.5 and absf(speed) > 2:
		yaw = lerp_angle(yaw, riding.rotation.y + PI, 3 * delta)


func _move_world(delta: float) -> void:
	if riding == null:
		player_model.position = Vector3.ZERO
	var me: Node3D = riding if riding else player
	for t in traffic:
		var car: Node3D = t.node
		var forward := car.basis.z
		# Berhenti kalau pemain ada di depan.
		var to := me.position - car.position
		var ahead := to.dot(forward)
		if ahead > 0 and ahead < 7 and absf(to.dot(car.basis.x)) < 2.2:
			continue
		car.position += forward * t.speed * delta
		var gap := car.position - me.position
		var run: float = gap.z if t.along_z else gap.x
		var side: float = gap.x if t.along_z else gap.z
		var out: bool = absf(car.position.x) > 405 or absf(car.position.z) > 405
		if out or absf(run) > 260 or absf(side) > 220:
			# Pindah ke jalan dekat pemain, di depan atau belakang yang jauh.
			var way: float = forward.z if t.along_z else forward.x
			var road := clampf(snappedf(me.position.x if t.along_z else me.position.z, 40) + rng.randi_range(-4, 4) * 40, -400, 400)
			var start: float = (me.position.z if t.along_z else me.position.x) - way * rng.randf_range(150, 300)
			if absf(start) > 404:
				start = -way * 404
			car.position = Vector3(road + t.lane, 0, start) if t.along_z else Vector3(start, 0, road + t.lane)
			car.reset_physics_interpolation()
	for person in people_still:
		_save_power(person, me.position)
	for w in walkers:
		_save_power(w.node, me.position)
		if w.down > 0:
			w.down -= delta
			if w.down <= 0:
				w.node.play("walk")
			continue
		var node: Node3D = w.node
		if node.position.distance_to(me.position) > 220:
			_place_walker(w, me.position)
		var target: Vector3 = w.points[w.next]
		node.position = node.position.move_toward(target, 1.4 * delta)
		var d := target - node.position
		if d.length() < 0.05:
			w.next = (w.next + 1) % 4
		else:
			node.rotation.y = atan2(d.x, d.z)


func _update_camera(delta: float) -> void:
	var body: Node3D = riding if riding else player
	rig.position = rig.position.lerp(body.position + Vector3(0, 1.75, 0), 1.0 - exp(-11 * delta))
	rig.rotation = Vector3(pitch, lerp_angle(rig.rotation.y, yaw, 1.0 - exp(-18 * delta)), 0)
	var pace: float = absf(riding.get_meta("speed")) if riding else 0.0
	camera.fov = lerpf(camera.fov, 62.0 + pace * 0.6, 4 * delta)
