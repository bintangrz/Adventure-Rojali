extends Node3D
## Adventure Rojali: open world third-person di kota bergaya Indonesia.

const HudScript := preload("res://scripts/hud.gd")
const CityScript := preload("res://scripts/city.gd")
const Route := preload("res://scripts/route.gd")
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
var pitch_bus := 0.0
var motor_count := 0
var clock: Node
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
var highway: Array = []
var trip := {}            # perjalanan bus: {to, pay}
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
	_build_highway()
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
	hud.minimap.route = Route.POINTS
	_apply_quality()
	clock = load("res://scripts/daynight.gd").new()
	add_child(clock)
	clock.setup(city)
	hud.clock.clock = clock
	hud.info.text = "v%s" % ProjectSettings.get_setting("application/config/version", "?")
	_new_mission("ojek")
	hud.toast("Halo Rojali! Ikuti titik kuning di peta.")
	print("ROJALI: kota siap")


func _apply_quality() -> void:
	var quality: int = Settings.quality
	get_viewport().msaa_3d = Viewport.MSAA_2X if quality == 2 else Viewport.MSAA_DISABLED
	get_viewport().scaling_3d_scale = 0.7 if quality == 0 else 1.0
	for light in city.find_children("*", "DirectionalLight3D", true, false):
		# Bayangan menambah banyak data shader; sebagian HP jadi gagal menggambar dunia.
		light.shadow_enabled = false
	# Efek cahaya berpendar hanya di kualitas tertinggi.
	for world: WorldEnvironment in city.find_children("*", "WorldEnvironment", true, false):
		world.environment.glow_enabled = false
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


func _person(tint: Color, lod: int) -> Node3D:
	var person: Node3D = HumanScript.new()
	add_child(person)
	person.setup(tint, lod)
	return person


const SOLID := 2  # lapisan benda bergerak: ditabrak, tapi tidak menghalangi kamera


## Badan padat untuk orang atau kendaraan yang digerakkan lewat kode.
func _add_body(node: Node3D, size: Vector3) -> void:
	var body := StaticBody3D.new()
	body.collision_layer = SOLID
	body.collision_mask = 0
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	shape.position.y = size.y / 2
	body.add_child(shape)
	node.add_child(body)


func _person_body(node: Node3D) -> void:
	_add_body(node, Vector3(0.45, 1.6, 0.45))


## Apakah ada sesuatu di lajur depan sebuah kendaraan.
func _ahead(car: Node3D, other: Vector3, reach: float, half: float) -> bool:
	var to := other - car.position
	var ahead := to.dot(car.basis.z)
	return ahead > 0.0 and ahead < reach and absf(to.dot(car.basis.x)) < half


func _build_player() -> void:
	player = _capsule_body(0.35, 1.8)
	player.collision_mask = 1 | SOLID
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
	arm.collision_mask = 1
	arm.add_excluded_object(player.get_rid())
	rig.add_child(arm)
	camera = Camera3D.new()
	camera.fov = 62
	camera.far = 700
	arm.add_child(camera)
	rig.position = player.position + Vector3(0, 1.7, 0)


func _add_vehicle(kind: String, pos: Vector3, heading: float, color: Color) -> CharacterBody3D:
	var body := CharacterBody3D.new()
	body.collision_mask = 1 | SOLID
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(0.9, 1.0, 2.1) if kind == "motor" else Vector3(2.0, 1.1, 4.4)
	if kind == "bus":
		box.size = Vector3(2.6, 2.8, 10.0)
	shape.shape = box
	shape.position.y = box.size.y / 2 + 0.05
	body.add_child(shape)
	if kind == "motor":
		var type: String = ["matic", "bebek", "klasik"][motor_count % 3]
		var paint: Color = [Color("#d32f2f"), Color("#1a1d24"), Color("#7fc8b8"), Color("#1565c0"), Color("#f2b705"), Color("#eceff1")][motor_count % 6]
		motor_count += 1
		body.add_child(city.motor_model(type, paint))
		body.set_meta("nama", {"matic": "Motor matic", "bebek": "Motor bebek", "klasik": "Skuter klasik"}[type])
	elif kind == "bus":
		body.add_child(city.bus_model(color))
	else:
		body.add_child(city.car_model(color))
	body.position = pos
	body.rotation.y = heading
	body.set_meta("kind", kind)
	body.set_meta("speed", 0.0)
	body.set_meta("length", box.size.z)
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
	_add_vehicle("bus", Vector3(-3.4, 0.05, 30), PI, Color("#0d47a1"))
	_add_vehicle("motor", Vector3(5.2, 0.05, 33), PI, Color.BLACK)
	_add_vehicle("motor", Vector3(5.2, 0.05, 36), PI, Color.BLACK)
	var paints := [Color("#b71c1c"), Color("#1b5e20"), Color("#4a148c"), Color("#e65100")]
	for i in city.terminals.size():
		var t: Dictionary = city.terminals[i]
		_add_vehicle("bus", t.stop + Vector3(0, 0.05, 0), t.heading, paints[i])
	# Lalu lintas: berjalan lurus, lalu muncul lagi di sekitar pemain.
	var colors := [Color("#eceff1"), Color("#1e88e5"), Color("#2e7d32"), Color("#37474f")]
	for i in 18:
		var along_z := i % 2 == 0
		var road := float([-40, 0, 40][int(i / 2) % 3])
		var direction := 1.0 if i % 4 < 2 else -1.0
		var car: Node3D = city.car_model(colors[i % 4], "angkot" if i % 4 in [1, 2] else "sedan")
		add_child(car)
		_add_body(car, Vector3(2.0, 1.4, 4.4))
		var offset := rng.randf_range(-100, 100)
		var lane := 2.6 * direction
		car.position = Vector3(road - lane, 0, offset) if along_z else Vector3(offset, 0, road + lane)
		car.rotation.y = (0.0 if direction > 0 else PI) if along_z else direction * PI / 2
		traffic.append({"node": car, "wait": 0.0, "speed": rng.randf_range(6, 10), "along_z": along_z, "lane": -lane if along_z else lane})


## Titik keliling trotoar sebuah petak.
func _loop_around(block_x: float, block_z: float) -> Array:
	var half := 13.6
	return [Vector3(block_x - half, 0.16, block_z - half), Vector3(block_x + half, 0.16, block_z - half),
		Vector3(block_x + half, 0.16, block_z + half), Vector3(block_x - half, 0.16, block_z + half)]


func _place_walker(walker: Dictionary, around: Vector3) -> void:
	var block_x := clampf(floorf(around.x / 40) * 40 + 20 + rng.randi_range(-1, 1) * 40, -140, 140)
	var block_z := clampf(floorf(around.z / 40) * 40 + 20 + rng.randi_range(-1, 1) * 40, -140, 140)
	walker.points = _loop_around(block_x, block_z)
	var start := rng.randi_range(0, 3)
	walker.next = (start + 1) % 4
	walker.node.position = walker.points[start]
	walker.node.reset_physics_interpolation()


const ROLE_MIX := ["pria", "wanita", "anak_sd", "ibu", "pns", "siswi_sd", "siswi_sma", "bu_pns", "siswa_smp"]


func _resident(i: int, shirt: Color, sitting := false) -> Node3D:
	var role: String = ROLE_MIX[i % ROLE_MIX.size()]
	var model := _person(shirt, 3)
	model.dress(role, 3, sitting)
	_no_shadow(model)
	_person_body(model)
	return model


func _build_people() -> void:
	var shirts := [Color.WHITE, Color(0.35, 0.6, 1), Color(0.4, 0.9, 0.45), Color(1, 0.65, 0.25), Color(0.8, 0.45, 1)]
	for i in (18 if Settings.quality == 0 else 32):
		var model := _resident(i, shirts[i % 5])
		var walker := {"node": model, "points": [], "next": 0, "down": 0.0}
		_place_walker(walker, player.position)
		model.play("walk")
		walkers.append(walker)


func _no_shadow(person: Node3D) -> void:
	for mesh in person.find_children("*", "MeshInstance3D", true, false):
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Penjual, pembeli, dan pengunjung yang diam di tempat.
func _build_crowd() -> void:
	var shirts := [Color.WHITE, Color(0.35, 0.6, 1), Color(0.4, 0.9, 0.45), Color(1, 0.65, 0.25), Color(0.8, 0.45, 1), Color(1, 0.4, 0.5)]
	for i in city.crowd.size():
		var spot: Dictionary = city.crowd[i]
		var model := _resident(i + 1, shirts[i % 6], spot.pose == "sit")
		model.position = spot.pos
		model.rotation.y = spot.face
		model.play(spot.pose)
		people_still.append(model)


## Orang yang jauh disembunyikan dan animasinya dihentikan supaya HP tidak berat.
func _save_power(person: Node3D, from: Vector3) -> void:
	var distance := person.position.distance_to(from)
	person.visible = distance < 80
	person.anim.active = distance < 45


## Kendaraan di jalur antarkota, lewat lajur kiri.
func _build_highway() -> void:
	var colors := [Color("#eceff1"), Color("#c62828"), Color("#1565c0"), Color("#f9a825")]
	for i in 14:
		var vehicle: Node3D = city.bus_model(colors[i % 4]) if i % 4 == 0 else city.car_model(colors[i % 4], "angkot" if i % 5 == 0 else "sedan")
		add_child(vehicle)
		_add_body(vehicle, Vector3(2.6, 2.8, 10.0) if i % 4 == 0 else Vector3(2.0, 1.4, 4.4))
		highway.append({"node": vehicle, "s": i * Route.length() / 14.0, "way": 1.0 if i % 2 == 0 else -1.0, "speed": rng.randf_range(11, 17)})


func _move_highway(delta: float) -> void:
	var me: Vector3 = riding.position if riding else player.position
	var outside := maxf(absf(me.x), absf(me.z)) > 175
	var here := Route.nearest(me)
	var total := Route.length()
	for t in highway:
		var car: Node3D = t.node
		var spot := Route.at(t.s)
		var forward: Vector3 = spot[1] * t.way
		var to := me - car.position
		var ahead := to.dot(forward)
		if not (ahead > 0 and ahead < 14 and absf(to.dot(forward.cross(Vector3.UP))) < 2.4):
			var pace: float = t.speed
			# Jaga jarak dengan kendaraan di depan pada lajur yang sama.
			for other in highway:
				var gap: float = (other.s - t.s) * t.way
				if other.way == t.way and gap > 0.0 and gap < 18.0:
					pace = 0.0 if gap < 13.0 else minf(pace, other.speed)
			t.s += pace * t.way * delta
		var jump: bool = t.s < 5 or t.s > total - 5
		if jump:
			t.s = fposmod(t.s, total - 12) + 6
		# Jaga agar ada kendaraan di sekitar pemain.
		if outside and car.position.distance_to(me) > 350:
			t.s = clampf(here - t.way * rng.randf_range(120, 320), 6, total - 6)
			jump = true
		spot = Route.at(t.s)
		forward = spot[1] * t.way
		car.position = spot[0] - forward.cross(Vector3.UP) * 3.2
		car.rotation.y = atan2(forward.x, forward.z)
		car.visible = car.position.distance_to(me) < 300
		if jump:
			car.reset_physics_interpolation()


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
		var road := clampf(snappedf(here.x, 40) + rng.randi_range(-2, 2) * 40, -160, 160)
		var x := clampf(road + side, -154, 154)
		return Vector3(x, 0.16, clampf(here.z + rng.randf_range(-90, 90), -150, 150))
	var road_z := clampf(snappedf(here.z, 40) + rng.randi_range(-2, 2) * 40, -160, 160)
	return Vector3(clampf(here.x + rng.randf_range(-90, 90), -150, 150), 0.16, clampf(road_z + side, -154, 154))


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
	if _on_bus():
		if trip.is_empty():
			return "Bus: berhenti di Terminal (titik kotak biru) untuk angkut penumpang"
		var to: Dictionary = city.terminals[trip.to]
		return "Bus ke %s: %.1f km (Rp%d)" % [to.name, fposmod(to.s - Route.nearest(riding.position), Route.length()) / 1000.0, trip.pay]
	if mission.type == "copet":
		return "Misi: tangkap copet berbaju hitam (PUKUL)"
	return "Misi ojek: " + ("jemput penumpang" if mission.step == 0 else "antar ke tujuan (naik motor)")


func _reward(amount: int, text: String) -> void:
	money += amount
	sound.play("coin", -4)
	hud.toast(text + "  +Rp" + str(amount))


func _on_bus() -> bool:
	return riding != null and riding.get_meta("kind") == "bus"


## Narik bus: berhenti di terminal untuk angkut, antar ke terminal kota berikutnya.
func _update_trip() -> void:
	marker.position = city.terminals[trip.to].stop if _on_bus() and not trip.is_empty() else mission.target
	if not _on_bus() or absf(riding.get_meta("speed")) > 1.5:
		return
	for i in city.terminals.size():
		var terminal: Dictionary = city.terminals[i]
		if riding.position.distance_to(terminal.stop) > 20:
			continue
		if not trip.is_empty() and trip.to != i:
			return
		if not trip.is_empty():
			_reward(trip.pay, "Sampai di Terminal %s!" % terminal.name)
		var next: int = (i + 1) % city.terminals.size()
		var far: float = fposmod(city.terminals[next].s - terminal.s, Route.length())
		trip = {"to": next, "pay": int(far / 10) * 1000}
		hud.toast("Penumpang naik. Tujuan: " + city.terminals[next].name)
		sound.play("telolet", -6)


func _update_mission() -> void:
	if mission.type != "ojek" or _on_bus():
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
		# Diukur ke badan kendaraan supaya bus panjang bisa dinaiki dari samping.
		var local: Vector3 = v.transform.affine_inverse() * player.position
		var half: float = maxf(v.get_meta("length") / 2 - 1.5, 0.0)
		var d: float = local.distance_to(Vector3(0, 0, clampf(local.z, -half, half)))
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
		if riding and riding.get_meta("kind") == "bus":
			sound.play("telolet", -4)
		else:
			sound.play("horn", -5, 1.25 if riding and riding.get_meta("kind") == "motor" else 1.0)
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
	if v.has_meta("nama"):
		hud.toast(v.get_meta("nama"))
	arm.spring_length = 12.5 if v.get_meta("kind") == "bus" else 6.5
	player_model.visible = v.get_meta("kind") == "motor"
	player_model.play("sit")
	yaw = v.rotation.y + PI
	steer = 0.0
	lean = 0.0


func _dismount() -> void:
	var side := riding.global_basis.x.normalized()
	var space := get_world_3d().direct_space_state
	var spot := riding.position + side * 2.0
	var query := PhysicsRayQueryParameters3D.create(riding.position + Vector3.UP, spot + Vector3.UP)
	query.exclude = [riding.get_rid()]
	if space.intersect_ray(query):
		spot = riding.position - side * 2.0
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
	_update_trip()
	_update_mission()
	_move_highway(delta)
	_update_camera(delta)

	var near := _nearest_vehicle() if riding == null else null
	var label := "TURUN" if riding else ("NAIK" if near else "")
	if riding == null and eating <= 0 and not _nearest_shop().is_empty():
		label = "BELI"
	elif eating > 0:
		label = ""
	var speed: float = absf(riding.get_meta("speed")) * 3.6 if riding else 0.0
	hud.refresh(label, riding != null, money, int(fullness), _mission_text(), int(speed))
	hud.minimap.zoom = 0.6 if _on_bus() else 1.6
	hud.minimap.update_view(riding.position if riding else player.position, yaw, marker.position, vehicles)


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
	var top: float = {"mobil": 32.0, "motor": 26.0, "bus": 26.0}[kind]
	if not hud.running:
		top *= 0.65
	var speed: float = riding.get_meta("speed")
	var bus: bool = kind == "bus"
	var power := 20.0 if absf(stick.y) > 0.1 else 8.0
	if bus:
		# Bus terasa berat: tarikan pelan, rem lebih kuat, meluncur saat gas dilepas.
		power = 5.0 if absf(stick.y) <= 0.1 else (16.0 if stick.y * speed > 0.0 else 9.0)
	var before := speed
	speed = move_toward(speed, -stick.y * top, power * delta)
	var turn := clampf(speed / 6.0, -1.0, 1.0)
	steer = move_toward(steer, stick.x, (2.2 if bus else 4.5) * delta)
	riding.rotation.y -= steer * turn * (lerpf(1.1, 0.55, clampf(absf(speed) / top, 0.0, 1.0)) if bus else 1.9) * delta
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
	if bus:
		# Suspensi: bodi miring keluar saat belok, menukik saat direm.
		var body: Node3D = riding.get_child(1)
		lean = lerpf(lean, -steer * clampf(after / 14.0, -1.0, 1.0) * 0.07, 3 * delta)
		body.rotation.z = lean
		pitch_bus = lerpf(pitch_bus, clampf((before - speed) / maxf(delta, 0.001) * 0.0022, -0.035, 0.035), 4 * delta)
		body.rotation.x = pitch_bus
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
	for n in traffic.size():
		var t: Dictionary = traffic[n]
		var car: Node3D = t.node
		var forward := car.basis.z
		# Berhenti kalau pemain, orang, atau kendaraan lain ada di depan.
		if _ahead(car, me.position, 11.0 if riding and riding.get_meta("kind") == "bus" else 7.0, 2.2):
			continue
		var blocked := false
		for v in vehicles:
			if v != riding and _ahead(car, v.position, 4.0 + v.get_meta("length") / 2, 2.0):
				blocked = true
		for k in traffic.size():
			var other: Node3D = traffic[k].node
			# Kalau saling menghalangi di persimpangan, nomor kecil jalan duluan.
			if k != n and _ahead(car, other.position, 6.5, 2.1) and not (n < k and _ahead(other, car.position, 6.5, 2.1)):
				blocked = true
		for w in walkers:
			if _ahead(car, w.node.position, 4.5, 1.4):
				blocked = true
		if blocked:
			t.wait += delta
			# Macet terlalu lama di tempat jauh: pindahkan supaya tidak menumpuk.
			if t.wait > 5.0 and car.position.distance_to(me.position) > 45:
				t.wait = 0.0
				car.position.x = 999.0
			else:
				continue
		else:
			t.wait = 0.0
		car.position += forward * t.speed * delta
		var gap := car.position - me.position
		var run: float = gap.z if t.along_z else gap.x
		var side: float = gap.x if t.along_z else gap.z
		var out: bool = absf(car.position.x) > 165 or absf(car.position.z) > 165
		if out or absf(run) > 130 or absf(side) > 90:
			# Pindah ke jalan dekat pemain, di depan atau belakang yang jauh.
			var way: float = forward.z if t.along_z else forward.x
			var road := clampf(snappedf(me.position.x if t.along_z else me.position.z, 40) + rng.randi_range(-1, 1) * 40, -160, 160)
			var start: float = (me.position.z if t.along_z else me.position.x) - way * rng.randf_range(70, 125)
			if absf(start) > 164:
				start = -way * 164
			var spot := Vector3(road + t.lane, 0, start) if t.along_z else Vector3(start, 0, road + t.lane)
			# Jangan muncul menimpa kendaraan lain.
			if traffic.any(func(o): return o != t and o.node.position.distance_to(spot) < 9.0):
				continue
			car.position = spot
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
		if node.position.distance_to(me.position) > 100:
			_place_walker(w, me.position)
		var target: Vector3 = w.points[w.next]
		# Tidak menembus pemain: berhenti dulu kalau pemain menghalangi.
		var gap := me.position - node.position
		if gap.length() < 1.2 and gap.dot(target - node.position) > 0.0:
			node.play("idle")
			continue
		node.play("walk")
		node.position = node.position.move_toward(target, 1.4 * delta)
		var d := target - node.position
		if d.length() < 0.05:
			w.next = (w.next + 1) % 4
		else:
			node.rotation.y = atan2(d.x, d.z)


func _update_camera(delta: float) -> void:
	var body: Node3D = riding if riding else player
	var height := 3.6 if riding and riding.get_meta("kind") == "bus" else 1.75
	rig.position = rig.position.lerp(body.position + Vector3(0, height, 0), 1.0 - exp(-11 * delta))
	# Jaring pengaman: kalau posisi kamera rusak atau tertinggal jauh, kembalikan ke pemain.
	if not rig.position.is_finite() or rig.position.distance_to(body.position) > 60.0:
		rig.position = body.position + Vector3(0, height, 0)
		rig.reset_physics_interpolation()
	hud.info.text = "v%s  kamera %d,%d,%d  fps %d" % [ProjectSettings.get_setting("application/config/version", "?"),
		int(camera.global_position.x), int(camera.global_position.y), int(camera.global_position.z), Engine.get_frames_per_second()]
	rig.rotation = Vector3(pitch, lerp_angle(rig.rotation.y, yaw, 1.0 - exp(-18 * delta)), 0)
	var pace: float = absf(riding.get_meta("speed")) if riding else 0.0
	camera.fov = lerpf(camera.fov, 62.0 + pace * 0.6, 4 * delta)
