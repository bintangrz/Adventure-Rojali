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
	var motor = game.vehicles[0]
	game.player.position = motor.position + Vector3(1.6, 0.2, 0)
	await frames(5)
	game._on_action("naik")
	motor.position = game.mission.target
	await frames(3)
	check("penumpang dijemput", game.mission.step == 1)
	motor.position = game.mission.target
	await frames(3)
	check("ojek dibayar", game.money == 25000 and game.mission.type == "copet")
	game._on_action("naik")
	await frames(20)
	game.player.position = game.mission.target + Vector3(0, 0.1, -1.2)
	game.player_model.rotation.y = 0
	await frames(3)
	game._on_action("pukul")
	check("copet tertangkap", game.money == 75000 and game.mission.type == "ojek")
	print("Gagal: ", failures)
	quit(1 if failures else 0)
