extends RefCounted
## Pengaturan dan uang yang disimpan di HP.

const PATH := "user://rojali.cfg"
static var quality := 1      # 0 hemat, 1 bagus, 2 tinggi
static var music := true
static var money := 50000   # modal awal


static func restore() -> void:
	var file := ConfigFile.new()
	if file.load(PATH) == OK:
		quality = file.get_value("game", "quality", 1)
		music = file.get_value("game", "music", true)
		money = file.get_value("game", "wallet", file.get_value("game", "money", 0) + 50000)


static func store() -> void:
	var file := ConfigFile.new()
	file.set_value("game", "quality", quality)
	file.set_value("game", "music", music)
	file.set_value("game", "wallet", money)
	file.save(PATH)
