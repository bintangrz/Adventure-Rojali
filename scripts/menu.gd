extends Control
## Menu utama. Kota baru dibuat setelah tombol MAIN ditekan.

const Settings := preload("res://scripts/settings.gd")
const QUALITY := ["Hemat", "Bagus", "Tinggi"]

var list: VBoxContainer
var info: Label


func _ready() -> void:
	print("ROJALI: menu tampil")
	Settings.restore()
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var picture := TextureRect.new()
	picture.texture = load("res://menu_bg.jpg")
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	picture.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(picture)
	var shade := ColorRect.new()
	shade.color = Color(0.02, 0.05, 0.1, 0.55)
	shade.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(shade)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(center)
	list = VBoxContainer.new()
	list.add_theme_constant_override("separation", 16)
	center.add_child(list)
	_show_main()


func _clear() -> void:
	for child in list.get_children():
		child.queue_free()


func _text(content: String, size: int, color := Color.WHITE) -> Label:
	var label := Label.new()
	label.text = content
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_outline_color", Color.BLACK)
	label.add_theme_constant_override("outline_size", 10)
	list.add_child(label)
	return label


func _button(content: String, callback: Callable) -> Button:
	var button := Button.new()
	button.text = content
	button.custom_minimum_size = Vector2(420, 72)
	button.add_theme_font_size_override("font_size", 32)
	var style := StyleBoxFlat.new()
	style.bg_color = Color("#c4121a")
	style.set_corner_radius_all(18)
	for state in ["normal", "hover", "pressed"]:
		button.add_theme_stylebox_override(state, style)
	button.focus_mode = FOCUS_NONE
	button.pressed.connect(callback)
	list.add_child(button)
	return button


func _show_main() -> void:
	_clear()
	_text("ADVENTURE ROJALI", 64, Color("#ffd54f"))
	_text("Uang: Rp%d" % Settings.money, 24)
	_button("MAIN", _play)
	_button("PENGATURAN", _show_settings)
	_button("CARA MAIN", _show_help)
	_button("KELUAR", func(): get_tree().quit())


func _show_settings() -> void:
	_clear()
	_text("PENGATURAN", 48, Color("#ffd54f"))
	_button("Grafis: " + QUALITY[Settings.quality], func():
		Settings.quality = (Settings.quality + 1) % 3
		Settings.store()
		_show_settings())
	_button("Musik: " + ("Nyala" if Settings.music else "Mati"), func():
		Settings.music = not Settings.music
		Settings.store()
		_show_settings())
	_button("KEMBALI", _show_main)


func _show_help() -> void:
	_clear()
	_text("CARA MAIN", 48, Color("#ffd54f"))
	_text("Joystick kiri: bergerak. Geser layar: putar kamera.\nTahan GAS / LARI untuk ngebut.\nDekati motor atau mobil lalu tekan NAIK.\nIkuti titik kuning di peta untuk misi.", 26)
	_button("KEMBALI", _show_main)


func _play() -> void:
	_clear()
	_text("Memuat kota...", 48, Color("#ffd54f"))
	# Beri waktu layar loading tampil dulu.
	for i in 3:
		await get_tree().process_frame
	var started := Time.get_ticks_msec()
	get_tree().change_scene_to_file("res://main.tscn")
	print("ROJALI: memuat kota, mulai ", started)


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		get_tree().quit()
