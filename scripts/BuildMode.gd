class_name BuildMode
extends Node3D

## Mode bangun ala The Sims: pilih furnitur/rumah dari katalog, pratinjau, pasang, hapus.

signal catalog_changed

const CATALOG: Array[Dictionary] = [
	{"type": "house_jawa", "name": "Rumah Jawa", "price": 5000000, "action": "sleep", "message": "Istirahat di rumah Jawa.", "effect": {"energi": 50.0, "senang": 10.0}},
	{"type": "house_modern", "name": "Rumah Modern", "price": 8000000, "action": "sleep", "message": "Tidur nyenyak di rumah modern.", "effect": {"energi": 55.0, "senang": 12.0}},
	{"type": "warung", "name": "Warung", "price": 2500000, "action": "work", "message": "Jualan di warung sendiri: Rp 300.000!", "effect": {"money": 300000, "energi": -8.0}},
	{"type": "bed", "name": "Kasur", "price": 750000, "action": "sleep", "message": "Tidur sebentar...", "effect": {"energi": 40.0}},
	{"type": "stove", "name": "Kompor", "price": 1000000, "action": "eat", "message": "Masak dan makan enak.", "effect": {"lapar": 45.0, "senang": 6.0}},
	{"type": "well", "name": "Sumur", "price": 1200000, "action": "bathe", "message": "Mandi dengan air sumur.", "effect": {"kebersihan": 45.0}},
	{"type": "toilet", "name": "Toilet", "price": 800000, "action": "bathe", "message": "Segar kembali!", "effect": {"kebersihan": 40.0}},
	{"type": "pond", "name": "Kolam Ikan", "price": 1500000, "action": "fun", "message": "Main di kolam ikan.", "effect": {"senang": 25.0}},
	{"type": "flowerbed", "name": "Taman Bunga", "price": 200000, "action": "fun", "message": "Merawat taman bunga.", "effect": {"senang": 18.0}},
	{"type": "bench", "name": "Bangku", "price": 300000, "action": "fun", "message": "Duduk santai sebentar.", "effect": {"senang": 12.0, "energi": 10.0}},
	{"type": "lamp", "name": "Lampu Taman", "price": 400000, "action": "fun", "message": "Lampu taman menyala hangat.", "effect": {"senang": 5.0}},
	{"type": "gazebo", "name": "Gazebo", "price": 3000000, "action": "fun", "message": "Santai di gazebo.", "effect": {"senang": 25.0, "energi": 10.0}},
	{"type": "campfire", "name": "Api Unggun", "price": 500000, "action": "fun", "message": "Hangat di sekitar api unggun.", "effect": {"senang": 18.0}},
	{"type": "tree", "name": "Pohon", "price": 250000, "action": "fun", "message": "Teduh di bawah pohon.", "effect": {"senang": 8.0}},
	{"type": "palm", "name": "Pohon Kelapa", "price": 350000, "action": "eat", "message": "Air kelapa yang manis!", "effect": {"lapar": 25.0, "senang": 8.0}},
	{"type": "fence", "name": "Pagar", "price": 150000, "action": "fun", "message": "Pagar halaman terpasang rapi.", "effect": {"senang": 3.0}},
]

var selected_type: String = ""
var erase_mode: bool = false
var rotation_step: float = 0.0
var ghost: Node3D = null
var placed_root: Node3D
var _camera: Camera3D
var _valid_placement: bool = false
var _preview_pos: Vector3 = Vector3.ZERO


func _ready() -> void:
	placed_root = Node3D.new()
	placed_root.name = "PlacedItems"
	add_child(placed_root)
	_load_placed_items()


func setup(camera: Camera3D) -> void:
	_camera = camera


func select_item(type: String) -> void:
	erase_mode = false
	selected_type = type
	_rebuild_ghost()
	catalog_changed.emit()


func toggle_erase() -> void:
	erase_mode = not erase_mode
	if erase_mode:
		if ghost != null:
			ghost.queue_free()
			ghost = null
	catalog_changed.emit()


func rotate_ghost() -> void:
	rotation_step += deg_to_rad(45.0)
	if ghost != null:
		ghost.rotation.y = rotation_step


func cancel() -> void:
	selected_type = ""
	erase_mode = false
	if ghost != null:
		ghost.queue_free()
		ghost = null
	catalog_changed.emit()


func _catalog_entry(type: String) -> Dictionary:
	for item in CATALOG:
		if item["type"] == type:
			return item
	return {}


func _rebuild_ghost() -> void:
	if ghost != null:
		ghost.queue_free()
		ghost = null
	if selected_type == "":
		return
	ghost = PropFactory.make(selected_type)
	ghost.rotation.y = rotation_step
	add_child(ghost)
	PropFactory.apply_preview_material(ghost, Color(0.25, 0.95, 0.45))
	ghost.visible = false


func update_preview(screen_pos: Vector2) -> void:
	if _camera == null:
		return
	if erase_mode:
		var hit_item := _raycast_placed(screen_pos)
		if ghost != null:
			ghost.visible = false
		if hit_item != null:
			GameState.toast.emit("Klik untuk hapus: " + str(hit_item.get_meta("item_name", "Objek")))
		return
	if ghost == null or selected_type == "":
		return
	var hit := _raycast(screen_pos)
	if hit.is_empty():
		ghost.visible = false
		_valid_placement = false
		return
	var p: Vector3 = hit["position"]
	var x := roundf(p.x)
	var z := roundf(p.z)
	if absf(x) > 220.0 or absf(z) > 220.0 or World.height(x, z) < 0.7:
		ghost.visible = false
		_valid_placement = false
		return
	_preview_pos = Vector3(x, World.height(x, z), z)
	ghost.position = _preview_pos
	ghost.visible = true
	_valid_placement = GameState.money >= int(_catalog_entry(selected_type).get("price", 0))
	PropFactory.apply_preview_material(ghost, Color(0.25, 0.95, 0.45) if _valid_placement else Color(1.0, 0.30, 0.25))


func try_place(screen_pos: Vector2) -> bool:
	if selected_type == "" or erase_mode:
		return false
	update_preview(screen_pos)
	var entry := _catalog_entry(selected_type)
	if not _valid_placement:
		GameState.toast.emit("Uang tidak cukup atau lokasi tidak valid!")
		return false
	GameState.adjust_money(-int(entry["price"]))
	var index := GameState.placed_items.size()
	GameState.add_placed_item(selected_type, _preview_pos, rotation_step)
	_spawn_placed(selected_type, _preview_pos, rotation_step, index, entry)
	GameState.toast.emit("Terpasang: " + str(entry["name"]))
	return true


func try_erase(screen_pos: Vector2) -> bool:
	if not erase_mode:
		return false
	var body := _raycast_placed(screen_pos)
	if body == null:
		return false
	var index := int(body.get_meta("build_index", -1))
	if index < 0:
		return false
	var name_str := str(body.get_meta("item_name", "Objek"))
	GameState.remove_placed_item(index)
	_load_placed_items()
	GameState.toast.emit("Dihapus: " + name_str)
	return true


func _raycast(screen_pos: Vector2) -> Dictionary:
	if _camera == null:
		return {}
	var space := get_world_3d().direct_space_state
	var from := _camera.project_ray_origin(screen_pos)
	var to := from + _camera.project_ray_normal(screen_pos) * 350.0
	var query := PhysicsRayQueryParameters3D.create(from, to)
	return space.intersect_ray(query)


func _raycast_placed(screen_pos: Vector2) -> StaticBody3D:
	var hit := _raycast(screen_pos)
	if hit.is_empty():
		return null
	var collider: Object = hit["collider"]
	if collider is StaticBody3D and collider.has_meta("build_index"):
		return collider as StaticBody3D
	return null


func _load_placed_items() -> void:
	for c in placed_root.get_children():
		c.queue_free()
	for i in range(GameState.placed_items.size()):
		var item: Dictionary = GameState.placed_items[i]
		var p := Vector3.ZERO
		var arr = item.get("pos", [0.0, 0.0, 0.0])
		if arr is Array and arr.size() == 3:
			p = Vector3(float(arr[0]), float(arr[1]), float(arr[2]))
		_spawn_placed(str(item.get("type", "bench")), p, float(item.get("rot", 0.0)), i, _catalog_entry(str(item.get("type", "bench"))))


func _spawn_placed(type: String, pos: Vector3, rot: float, index: int, entry: Dictionary) -> void:
	var prop := PropFactory.make(type)
	prop.position = pos
	prop.rotation.y = rot
	placed_root.add_child(prop)
	var data := {
		"id": "placed_%d" % index,
		"name": str(entry.get("name", type)),
		"action": str(entry.get("action", "fun")),
		"message": str(entry.get("message", "Berinteraksi...")),
		"effect": entry.get("effect", {"senang": 5.0}),
		"placed": true,
	}
	for body in prop.find_children("*", "StaticBody3D", true, false):
		body.set_meta("interactable", data)
		body.set_meta("build_index", index)
		body.set_meta("item_name", data["name"])
