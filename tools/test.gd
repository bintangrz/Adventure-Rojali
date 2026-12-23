extends SceneTree
## Uji otomatis alur utama.
var failures := 0

func check(label: String, ok: bool) -> void:
	print(("OK    " if ok else "GAGAL ") + label)
	if not ok:
		failures += 1

func frames(n: int) -> void:
	for i in n:
		await physics_frame

func _initialize() -> void:
	run()

func run() -> void:
	var game = load("res://main.tscn").instantiate()
	root.add_child(game)
	await frames(30)
	check("pemain berdiri di tanah", game.player.is_on_floor() and absf(game.player.position.y) < 0.5)
	var start: Vector3 = game.player.position
	game.hud.stick = Vector2(0, -1)
	await frames(60)
	check("jalan maju", game.player.position.z < start.z - 2)
	game.hud.stick = Vector2.ZERO
	for i in 2:
		var v = game.vehicles[i]
		game.player.position = v.position + Vector3(1.6, 0.2, 0)
		await frames(5)
		game._on_action("naik")
		check("naik " + v.get_meta("kind"), game.riding == v)
		var from: Vector3 = v.position
		game.hud.stick = Vector2(0, -1)
		await frames(60)
		game.hud.stick = Vector2.ZERO
		check("jalan dengan " + v.get_meta("kind"), v.position.distance_to(from) > 4)
		game._on_action("naik")
		await frames(20)
		check("turun " + v.get_meta("kind"), game.riding == null and game.player.position.y < 1.5)
	# Misi ojek lalu copet.
	var start_money: int = game.money
	var motor = game.vehicles[0]
	game.player.position = motor.position + Vector3(1.6, 0.2, 0)
	await frames(5)
	game._on_action("naik")
	motor.position = game.mission.target
	await frames(3)
	check("penumpang dijemput", game.mission.step == 1)
	motor.position = game.mission.target
	await frames(3)
	check("ojek dibayar", game.money == start_money + 25000 and game.mission.type == "copet")
	game._on_action("naik")
	await frames(20)
	game.player.position = game.mission.target + Vector3(0, 0.1, -1.2)
	game.player_model.rotation.y = 0
	await frames(3)
	game._on_action("pukul")
	check("copet tertangkap", game.money == start_money + 75000 and game.mission.type == "ojek")
	# Tidak tembus: berjalan ke arah mobil parkir harus terhalang.
	var parked = game.vehicles[1]
	game.player.position = parked.position + Vector3(3.5, 0.2, 0)
	for i in 90:
		game.yaw = 0.0
		game.look_idle = 0.0
		game.hud.stick = Vector2(-1, 0)
		await physics_frame
	game.hud.stick = Vector2.ZERO
	check("orang tidak tembus mobil", game.player.position.x > parked.position.x + 1.2)
	var car = game.traffic[0].node
	game.player.position = car.position + car.basis.x * 3.0 + Vector3(0, 0.2, 0)
	check("mobil lalu lintas padat", car.find_children("*", "StaticBody3D", true, false).size() == 1)
	check("warga punya badan padat", game.walkers[0].node.find_children("*", "StaticBody3D", true, false).size() == 1)
	# Tombol menyesuaikan situasi.
	await frames(3)
	check("klakson tersembunyi saat jalan kaki", not game.hud.buttons.klakson.visible)
	# Masuk mall lewat pintu barat.
	game.player.position = Vector3(2, 0.2, 20)
	game.yaw = 0.0
	game.look_idle = 0.0
	for i in 200:
		game.look_idle = 0.0
		game.hud.stick = Vector2(1, 0)
		await physics_frame
	game.hud.stick = Vector2.ZERO
	check("bisa masuk mall", game.player.position.x > 9)
	check("ada 5 tempat makan", game.city.shops.size() == 5)
	for shop in game.city.shops:
		game.money = 100000
		game.fullness = 10
		game.player.position = shop.pos + Vector3(0, 0.1, 0)
		await frames(5)
		check("tombol BELI di " + shop.name, game.hud.buttons.naik.text == "BELI")
		game._buy(shop.menu[0], shop)
		await frames(260)
		check("makan di " + shop.name, game.money == 100000 - shop.menu[0][1] and game.fullness > 20 and game.eating <= 0)
	# Keluar kota dengan bus lewat gerbang timur.
	var bus = game.vehicles.filter(func(v): return v.get_meta("kind") == "bus")[0]
	bus.position = Vector3(130, 0.05, -3.2)  # lajur kiri
	bus.rotation.y = PI / 2
	game.player.position = bus.position + Vector3(0, 0.2, 2.2)
	game.player.reset_physics_interpolation()
	# Lalu lintas acak bisa melintas di jalur uji; yang diuji di sini gerbangnya.
	for t in game.traffic:
		for body in t.node.find_children("*", "StaticBody3D", true, false):
			body.collision_layer = 0
	await frames(5)
	game._on_action("naik")
	check("naik bus", game.riding == bus)
	game.hud.stick = Vector2(0, -1)
	await frames(620)
	game.hud.stick = Vector2.ZERO
	check("bus bisa keluar kota (x=%d)" % bus.position.x, bus.position.x > 250)
	check("ada 4 terminal", game.city.terminals.size() == 4)
	game.trip = {}
	var wallet: int = game.money
	for i in 4:
		bus.set_meta("speed", 0.0)
		bus.position = game.city.terminals[i].stop + Vector3(0, 0.05, 0)
		await frames(5)
		check("penumpang naik di " + game.city.terminals[i].name, game.trip.get("to", -1) == (i + 1) % 4)
	check("ongkos bus dibayar", game.money > wallet + 200000)
	print("Gagal: ", failures)
	quit(1 if failures else 0)
