extends Node

## State global: kebutuhan Sim, uang, waktu, posisi, dan bangunan yang dipasang.

signal needs_changed(needs: Dictionary)
signal money_changed(money: int)
signal time_changed(hour: float, label: String)
signal toast(message: String)
signal speech(speaker: String, text: String)
signal build_mode_changed(active: bool)
signal save_loaded

const SAVE_PATH := "user://adventure_rojali_sim.save"
const NEED_KEYS := ["lapar", "energi", "senang", "sosial", "kebersihan"]

var needs: Dictionary = {
	"lapar": 100.0,
	"energi": 100.0,
	"senang": 100.0,
	"sosial": 100.0,
	"kebersihan": 100.0,
}
var money: int = 50000000
var hour: float = 8.0
var day: int = 1
var player_pos: Vector3 = Vector3(0.0, 6.0, 0.0)
var placed_items: Array = []
var fruits_collected: int = 0
var build_mode: bool = false
var time_scale: float = 1.0
var _save_timer: float = 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	load_game()


func _process(delta: float) -> void:
	hour += delta * 0.06 * time_scale
	if hour >= 24.0:
		hour -= 24.0
		day += 1
	time_changed.emit(hour, time_label())

	var decay := delta * 0.28 * time_scale
	for key in NEED_KEYS:
		needs[key] = clampf(float(needs[key]) - decay, 0.0, 100.0)
	needs_changed.emit(needs)

	_save_timer += delta
	if _save_timer >= 30.0:
		_save_timer = 0.0
		save_game()


func apply_effect(effect: Dictionary) -> void:
	for key in NEED_KEYS:
		if effect.has(key):
			needs[key] = clampf(float(needs[key]) + float(effect[key]), 0.0, 100.0)
	if effect.has("money"):
		money = max(0, money + int(effect["money"]))
	needs_changed.emit(needs)
	money_changed.emit(money)
	save_game()


func adjust_money(amount: int) -> void:
	money = max(0, money + amount)
	money_changed.emit(money)


func set_build_mode(active: bool) -> void:
	build_mode = active
	build_mode_changed.emit(active)


func add_placed_item(type: String, pos: Vector3, rot: float) -> void:
	placed_items.append({
		"type": type,
		"pos": [pos.x, pos.y, pos.z],
		"rot": rot,
	})
	save_game()


func remove_placed_item(index: int) -> void:
	if index >= 0 and index < placed_items.size():
		placed_items.remove_at(index)
		save_game()


func mood_text() -> String:
	var avg := 0.0
	for key in NEED_KEYS:
		avg += float(needs[key])
	avg /= NEED_KEYS.size()
	if avg >= 80.0:
		return "Sangat Senang ^_^"
	if avg >= 60.0:
		return "Senang :)"
	if avg >= 40.0:
		return "Biasa-biasa :|"
	if avg >= 20.0:
		return "Kapek / Lapar :("
	return "Butuh Istirahat! T_T"


func time_label() -> String:
	if hour < 5.0:
		return "Malam"
	if hour < 11.0:
		return "Pagi"
	if hour < 15.0:
		return "Siang"
	if hour < 18.5:
		return "Sore"
	return "Malam"


func save_game() -> void:
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f == null:
		return
	f.store_var({
		"needs": needs,
		"money": money,
		"hour": hour,
		"day": day,
		"player_pos": [player_pos.x, player_pos.y, player_pos.z],
		"placed_items": placed_items,
		"fruits_collected": fruits_collected,
	})


func load_game() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if f == null:
		return
	var data = f.get_var()
	if typeof(data) != TYPE_DICTIONARY:
		return
	needs = data.get("needs", needs)
	money = int(data.get("money", money))
	hour = float(data.get("hour", hour))
	day = int(data.get("day", day))
	var p = data.get("player_pos", [0.0, 6.0, 0.0])
	if p is Array and p.size() == 3:
		player_pos = Vector3(float(p[0]), float(p[1]), float(p[2]))
	placed_items = data.get("placed_items", [])
	fruits_collected = int(data.get("fruits_collected", 0))
	save_loaded.emit()


func reset_game() -> void:
	needs = {
		"lapar": 100.0,
		"energi": 100.0,
		"senang": 100.0,
		"sosial": 100.0,
		"kebersihan": 100.0,
	}
	money = 50000000
	hour = 8.0
	day = 1
	player_pos = Vector3(0.0, 6.0, 0.0)
	placed_items = []
	fruits_collected = 0
	var dir := DirAccess.open("user://")
	if dir != null and dir.file_exists("adventure_rojali_sim.save"):
		dir.remove("adventure_rojali_sim.save")
	needs_changed.emit(needs)
	money_changed.emit(money)
	toast.emit("Petualangan baru dimulai!")
