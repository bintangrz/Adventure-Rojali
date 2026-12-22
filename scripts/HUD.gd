class_name HUD
extends CanvasLayer

## Antarmuka life-sim: kebutuhan, uang, jam, minimap, katalog bangun, joystick, dan dialog.

signal catalog_selected(type: String)
signal erase_toggled
signal rotate_pressed
signal teleport_requested(pos: Vector3)
signal reset_requested
signal interact_pressed
signal build_toggled

const NEED_LABELS := {
	"lapar": "Lapar",
	"energi": "Energi",
	"senang": "Senang",
	"sosial": "Sosial",
	"kebersihan": "Bersih",
}
const NEED_COLORS := {
	"lapar": Color(0.98, 0.62, 0.22),
	"energi": Color(0.36, 0.78, 0.38),
	"senang": Color(0.98, 0.80, 0.24),
	"sosial": Color(0.42, 0.66, 0.96),
	"kebersihan": Color(0.28, 0.80, 0.86),
}

var root: Control
var player: Node3D
var world: World
var build_mode: BuildMode

var _need_bars: Dictionary = {}
var _mood_label: Label
var _fruit_label: Label
var _money_label: Label
var _time_label: Label
var _toast_label: Label
var _speech_panel: PanelContainer
var _speech_label: Label
var _toast_timer: float = 0.0
var _speech_timer: float = 0.0
var _catalog_panel: PanelContainer
var _build_button: Button
var _erase_button: Button
var _rotate_button: Button
var _interact_button: Button
var _menu_overlay: PanelContainer
var _map_menu: PanelContainer
var _joystick: Control
var _last_fruit_count: int = -1
var _minimap: Minimap
var _joy_vector: Vector2 = Vector2.ZERO


class Minimap extends Control:
	var world: World
	var player: Node3D
	var placed_root: Node3D
	var _timer: float = 0.0

	func _process(delta: float) -> void:
		_timer += delta
		if _timer >= 0.1:
			_timer = 0.0
			queue_redraw()

	func _to_map(v: Vector3) -> Vector2:
		return Vector2((v.x + 256.0) / 512.0 * size.x, (v.z + 256.0) / 512.0 * size.y)

	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.44, 0.72, 0.86))
		draw_circle(_to_map(Vector3(0, 0, 0)), 24.0, Color(0.40, 0.74, 0.40))
		if world != null:
			for d in world.districts:
				var p: Vector3 = d["pos"]
				draw_circle(_to_map(p), 5.0, d["color"])
				draw_circle(_to_map(p), 2.2, Color.WHITE)
		if placed_root != null:
			for c in placed_root.get_children():
				var n := c as Node3D
				if n != null:
					draw_rect(Rect2(_to_map(n.global_position) - Vector2.ONE * 1.5, Vector2.ONE * 3.0), Color(0.98, 0.94, 0.70))
		if player != null:
			var pp := _to_map(player.global_position)
			draw_circle(pp, 4.0, Color(1.0, 1.0, 1.0))
			draw_circle(pp, 2.5, Color(0.95, 0.25, 0.25))
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.95, 0.90, 0.78), false, 2.0)


func _ready() -> void:
	root = Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	_build_top_left()
	_build_top_right()
	_build_bottom_bar()
	_build_catalog()
	_build_contextual()
	_build_joystick()
	_build_toast_and_speech()
	_build_menu()

	GameState.needs_changed.connect(_update_needs)
	GameState.money_changed.connect(_update_money)
	GameState.time_changed.connect(_update_time)
	GameState.toast.connect(show_toast)
	GameState.speech.connect(show_speech)
	GameState.build_mode_changed.connect(_on_build_mode_changed)

	_update_needs(GameState.needs)
	_update_money(GameState.money)
	_update_time(GameState.hour, GameState.time_label())


func setup(p_player: Node3D, p_world: World, p_build: BuildMode) -> void:
	player = p_player
	world = p_world
	build_mode = p_build
	_minimap.world = world
	_minimap.player = player
	_minimap.placed_root = p_build.placed_root


func _panel_style(bg: Color, radius: int = 14) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.corner_radius_top_left = radius
	s.corner_radius_top_right = radius
	s.corner_radius_bottom_left = radius
	s.corner_radius_bottom_right = radius
	s.border_width_left = 2
	s.border_width_right = 2
	s.border_width_top = 2
	s.border_width_bottom = 2
	s.border_color = Color(1, 1, 1, 0.55)
	s.content_margin_left = 12
	s.content_margin_right = 12
	s.content_margin_top = 8
	s.content_margin_bottom = 8
	return s


func _button(text: String, min_w: float = 0.0) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(min_w, 38)
	b.add_theme_stylebox_override("normal", _panel_style(Color(0.98, 0.95, 0.86), 10))
	b.add_theme_stylebox_override("hover", _panel_style(Color(1.0, 0.88, 0.62), 10))
	b.add_theme_stylebox_override("pressed", _panel_style(Color(0.95, 0.72, 0.40), 10))
	b.add_theme_color_override("font_color", Color(0.24, 0.18, 0.12))
	return b


func _build_top_left() -> void:
	var panel := PanelContainer.new()
	panel.position = Vector2(18, 18)
	panel.add_theme_stylebox_override("panel", _panel_style(Color(0.98, 0.95, 0.86, 0.92)))
	var vbox := VBoxContainer.new()
	vbox.custom_minimum_size = Vector2(230, 0)
	panel.add_child(vbox)

	var title := Label.new()
	title.text = "ROJALI  •  Sim Nusantara"
	title.add_theme_font_size_override("font_size", 16)
	title.add_theme_color_override("font_color", Color(0.32, 0.22, 0.12))
	vbox.add_child(title)

	_mood_label = Label.new()
	_mood_label.text = "Senang :)"
	_mood_label.add_theme_font_size_override("font_size", 13)
	vbox.add_child(_mood_label)

	_fruit_label = Label.new()
	_fruit_label.text = "Buah Rojali: 0"
	_fruit_label.add_theme_font_size_override("font_size", 13)
	_fruit_label.add_theme_color_override("font_color", Color(0.88, 0.38, 0.06))
	vbox.add_child(_fruit_label)

	for key in GameState.NEED_KEYS:
		var row := HBoxContainer.new()
		var lbl := Label.new()
		lbl.text = NEED_LABELS[key]
		lbl.custom_minimum_size = Vector2(72, 0)
		lbl.add_theme_font_size_override("font_size", 13)
		row.add_child(lbl)
		var bar := ProgressBar.new()
		bar.max_value = 100.0
		bar.value = 100.0
		bar.show_percentage = false
		bar.custom_minimum_size = Vector2(135, 14)
		bar.add_theme_stylebox_override("background", _panel_style(Color(0.82, 0.78, 0.70), 6))
		bar.add_theme_stylebox_override("fill", _panel_style(NEED_COLORS[key], 6))
		row.add_child(bar)
		_need_bars[key] = bar
		vbox.add_child(row)
	root.add_child(panel)


func _build_top_right() -> void:
	var panel := PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	panel.offset_left = -240
	panel.offset_top = 18
	panel.offset_right = -18
	panel.add_theme_stylebox_override("panel", _panel_style(Color(0.98, 0.95, 0.86, 0.92)))
	var vbox := VBoxContainer.new()
	panel.add_child(vbox)

	_time_label = Label.new()
	_time_label.text = "Hari 1 • Pagi 08:00"
	_time_label.add_theme_color_override("font_color", Color(0.28, 0.22, 0.14))
	vbox.add_child(_time_label)

	_money_label = Label.new()
	_money_label.text = "Rp 50.000.000"
	_money_label.add_theme_font_size_override("font_size", 18)
	_money_label.add_theme_color_override("font_color", Color(0.12, 0.52, 0.28))
	vbox.add_child(_money_label)

	_minimap = Minimap.new()
	_minimap.custom_minimum_size = Vector2(180, 180)
	_minimap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_child(_minimap)
	root.add_child(panel)


func _build_bottom_bar() -> void:
	var bar := HBoxContainer.new()
	bar.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	bar.offset_left = -360
	bar.offset_right = 360
	bar.offset_bottom = -16
	bar.offset_top = -62
	bar.alignment = BoxContainer.ALIGNMENT_CENTER
	bar.add_theme_constant_override("separation", 8)

	_build_button = _button("Bangun [B]", 130)
	_build_button.pressed.connect(func(): GameState.set_build_mode(not GameState.build_mode))
	bar.add_child(_build_button)

	_erase_button = _button("Hapus", 90)
	_erase_button.visible = false
	_erase_button.pressed.connect(func(): erase_toggled.emit())
	bar.add_child(_erase_button)

	_rotate_button = _button("Putar [R]", 110)
	_rotate_button.visible = false
	_rotate_button.pressed.connect(func(): rotate_pressed.emit())
	bar.add_child(_rotate_button)

	var map_btn := _button("Peta", 80)
	map_btn.pressed.connect(_toggle_map_menu)
	bar.add_child(map_btn)

	var joy_btn := _button("Joystick", 100)
	joy_btn.pressed.connect(func(): _joystick.visible = not _joystick.visible)
	bar.add_child(joy_btn)

	var save_btn := _button("Simpan", 90)
	save_btn.pressed.connect(func():
		GameState.save_game()
		show_toast("Permainan disimpan!"))
	bar.add_child(save_btn)

	var menu_btn := _button("Menu", 80)
	menu_btn.pressed.connect(func(): _menu_overlay.visible = not _menu_overlay.visible)
	bar.add_child(menu_btn)

	root.add_child(bar)


func _build_catalog() -> void:
	_catalog_panel = PanelContainer.new()
	_catalog_panel.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_catalog_panel.offset_left = -460
	_catalog_panel.offset_right = 460
	_catalog_panel.offset_top = -205
	_catalog_panel.offset_bottom = -70
	_catalog_panel.add_theme_stylebox_override("panel", _panel_style(Color(0.98, 0.95, 0.86, 0.96)))
	_catalog_panel.visible = false

	var vbox := VBoxContainer.new()
	_catalog_panel.add_child(vbox)
	var head := HBoxContainer.new()
	var title := Label.new()
	title.text = "KATALOG BANGUN  •  klik item lalu klik tanah untuk pasang"
	title.add_theme_color_override("font_color", Color(0.30, 0.20, 0.12))
	head.add_child(title)
	head.add_spacer(false)
	var close_btn := _button("Selesai [B]", 120)
	close_btn.pressed.connect(func(): GameState.set_build_mode(false))
	head.add_child(close_btn)
	vbox.add_child(head)

	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(0, 96)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vbox.add_child(scroll)
	var items := HBoxContainer.new()
	items.add_theme_constant_override("separation", 6)
	scroll.add_child(items)

	for entry in BuildMode.CATALOG:
		var b := Button.new()
		b.text = "%s\nRp %s" % [entry["name"], _format_money(int(entry["price"]))]
		b.custom_minimum_size = Vector2(120, 74)
		b.add_theme_stylebox_override("normal", _panel_style(Color(1.0, 0.98, 0.90), 8))
		b.add_theme_stylebox_override("hover", _panel_style(Color(1.0, 0.87, 0.58), 8))
		b.add_theme_stylebox_override("pressed", _panel_style(Color(0.96, 0.70, 0.36), 8))
		b.add_theme_color_override("font_color", Color(0.24, 0.18, 0.12))
		b.add_theme_font_size_override("font_size", 12)
		var t: String = entry["type"]
		b.pressed.connect(func(): catalog_selected.emit(t))
		items.add_child(b)

	root.add_child(_catalog_panel)


func _build_contextual() -> void:
	_interact_button = _button("Interaksi [F]", 150)
	_interact_button.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_interact_button.offset_left = -180
	_interact_button.offset_top = -125
	_interact_button.offset_right = -20
	_interact_button.offset_bottom = -80
	_interact_button.visible = false
	_interact_button.pressed.connect(func(): interact_pressed.emit())
	root.add_child(_interact_button)


class Joystick extends Control:
	signal moved(vec: Vector2)
	var _knob: ColorRect
	var _active := false
	var _center := Vector2.ZERO

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_STOP
		custom_minimum_size = Vector2(140, 140)
		_knob = ColorRect.new()
		_knob.color = Color(0.98, 0.88, 0.60, 0.9)
		_knob.size = Vector2(52, 52)
		_knob.position = Vector2(44, 44)
		_center = size * 0.5
		add_child(_knob)

	func _draw() -> void:
		_center = size * 0.5
		draw_circle(size * 0.5, 62.0, Color(0.25, 0.20, 0.14, 0.30))
		draw_circle(size * 0.5, 58.0, Color(0.98, 0.95, 0.86, 0.35))
		if not _active:
			_knob.position = _center - _knob.size * 0.5

	func _gui_input(event: InputEvent) -> void:
		if event is InputEventScreenTouch or event is InputEventMouseButton:
			var pressed := false
			var pos := Vector2.ZERO
			if event is InputEventScreenTouch:
				pressed = event.pressed
				pos = event.position
			else:
				var mb := event as InputEventMouseButton
				pressed = mb.pressed
				pos = mb.position
			_active = pressed
			_center = size * 0.5
			if pressed:
				_update(pos)
			else:
				_knob.position = _center - _knob.size * 0.5
				moved.emit(Vector2.ZERO)
			accept_event()
		elif _active and (event is InputEventScreenDrag or event is InputEventMouseMotion):
			var pos2 := Vector2.ZERO
			if event is InputEventScreenDrag:
				pos2 = (event as InputEventScreenDrag).position
			else:
				pos2 = (event as InputEventMouseMotion).position
			_update(pos2)
			accept_event()

	func _update(pos: Vector2) -> void:
		var v := (pos - _center).limit_length(48.0) / 48.0
		_knob.position = _center + v * 42.0 - _knob.size * 0.5
		moved.emit(v)


func _build_joystick() -> void:
	_joystick = Joystick.new()
	_joystick.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	_joystick.offset_left = 24
	_joystick.offset_top = -180
	_joystick.offset_right = 164
	_joystick.offset_bottom = -40
	_joystick.visible = DisplayServer.is_touchscreen_available() or OS.has_feature("mobile")
	_joystick.moved.connect(func(v: Vector2): _joy_vector = v)
	root.add_child(_joystick)


func get_joystick_vector() -> Vector2:
	return _joy_vector


func _build_toast_and_speech() -> void:
	_toast_label = Label.new()
	_toast_label.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_toast_label.offset_left = -300
	_toast_label.offset_right = 300
	_toast_label.offset_top = 96
	_toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast_label.add_theme_font_size_override("font_size", 18)
	_toast_label.add_theme_color_override("font_color", Color(1.0, 0.98, 0.85))
	_toast_label.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.8))
	_toast_label.add_theme_constant_override("shadow_offset_x", 2)
	_toast_label.add_theme_constant_override("shadow_offset_y", 2)
	root.add_child(_toast_label)

	_speech_panel = PanelContainer.new()
	_speech_panel.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_speech_panel.offset_left = -320
	_speech_panel.offset_right = 320
	_speech_panel.offset_top = -300
	_speech_panel.offset_bottom = -235
	_speech_panel.add_theme_stylebox_override("panel", _panel_style(Color(1.0, 0.98, 0.90, 0.96)))
	_speech_label = Label.new()
	_speech_label.autowrap_mode = TextServer.AUTOWRAP_WORD
	_speech_label.add_theme_color_override("font_color", Color(0.25, 0.18, 0.12))
	_speech_panel.add_child(_speech_label)
	_speech_panel.visible = false
	root.add_child(_speech_panel)


func _build_menu() -> void:
	_map_menu = PanelContainer.new()
	_map_menu.set_anchors_preset(Control.PRESET_CENTER)
	_map_menu.offset_left = -220
	_map_menu.offset_right = 220
	_map_menu.offset_top = -200
	_map_menu.offset_bottom = 190
	_map_menu.add_theme_stylebox_override("panel", _panel_style(Color(0.98, 0.95, 0.86, 0.98)))
	var mv := VBoxContainer.new()
	_map_menu.add_child(mv)
	var mt := Label.new()
	mt.text = "JELAJAHI NUSANTARA"
	mt.add_theme_color_override("font_color", Color(0.30, 0.20, 0.12))
	mv.add_child(mt)
	var spots := [
		{"name": "Desa Rojali", "pos": Vector3(0, 6.0, 18)},
		{"name": "Monas Jakarta", "pos": Vector3(-110, 8.0, -90)},
		{"name": "Candi Borobudur", "pos": Vector3(90, 10.0, -90)},
		{"name": "Gunung Bromo", "pos": Vector3(100, 34.0, 95)},
		{"name": "Pantai Bali", "pos": Vector3(-118, 1.6, 112)},
	]
	for s in spots:
		var b := _button(str(s["name"]))
		var p: Vector3 = s["pos"]
		b.pressed.connect(func():
			teleport_requested.emit(p + Vector3(0, 1.0, 0))
			_map_menu.visible = false)
		mv.add_child(b)
	var close := _button("Tutup")
	close.pressed.connect(func(): _map_menu.visible = false)
	mv.add_child(close)
	_map_menu.visible = false
	root.add_child(_map_menu)

	_menu_overlay = PanelContainer.new()
	_menu_overlay.set_anchors_preset(Control.PRESET_CENTER)
	_menu_overlay.offset_left = -200
	_menu_overlay.offset_right = 200
	_menu_overlay.offset_top = -130
	_menu_overlay.offset_bottom = 130
	_menu_overlay.add_theme_stylebox_override("panel", _panel_style(Color(0.98, 0.95, 0.86, 0.98)))
	var ov := VBoxContainer.new()
	_menu_overlay.add_child(ov)
	var label := Label.new()
	label.text = "ADVENTURE ROJALI"
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 20)
	ov.add_child(label)
	var resume := _button("Lanjut Bermain")
	resume.pressed.connect(func(): _menu_overlay.visible = false)
	ov.add_child(resume)
	var reset := _button("Ulangi Petualangan")
	reset.pressed.connect(func():
		reset_requested.emit()
		_menu_overlay.visible = false)
	ov.add_child(reset)
	var close2 := _button("Tutup Menu")
	close2.pressed.connect(func(): _menu_overlay.visible = false)
	ov.add_child(close2)
	_menu_overlay.visible = false
	root.add_child(_menu_overlay)


func _toggle_map_menu() -> void:
	_map_menu.visible = not _map_menu.visible


func _update_needs(needs: Dictionary) -> void:
	for key in _need_bars:
		(_need_bars[key] as ProgressBar).value = float(needs.get(key, 100.0))
	_mood_label.text = GameState.mood_text()


func _update_money(money: int) -> void:
	_money_label.text = "Rp " + _format_money(money)


func _update_time(hour: float, label: String) -> void:
	var h := int(floor(hour))
	var m := int(floor((hour - float(h)) * 60.0))
	_time_label.text = "Hari %d • %s %02d:%02d" % [GameState.day, label, h, m]


func _format_money(amount: int) -> String:
	var s := str(absi(amount))
	var out := ""
	for i in range(s.length()):
		if i > 0 and (s.length() - i) % 3 == 0:
			out += "."
		out += s[i]
	return ("-" if amount < 0 else "") + out


func show_toast(message: String) -> void:
	_toast_label.text = message
	_toast_label.visible = true
	_toast_timer = 3.2


func show_speech(speaker: String, text: String) -> void:
	_speech_label.text = "%s: %s" % [speaker, text]
	_speech_panel.visible = true
	_speech_timer = 4.0


func _on_build_mode_changed(active: bool) -> void:
	_catalog_panel.visible = active
	_erase_button.visible = active
	_rotate_button.visible = active
	_build_button.text = "Selesai [B]" if active else "Bangun [B]"
	if not active:
		_interact_button.visible = false


func set_context_action(visible: bool, label: String = "Interaksi [F]") -> void:
	if GameState.build_mode:
		_interact_button.visible = false
		return
	_interact_button.visible = visible
	_interact_button.text = label


func _process(delta: float) -> void:
	if _toast_timer > 0.0:
		_toast_timer -= delta
		if _toast_timer <= 0.0:
			_toast_label.visible = false
	if _speech_timer > 0.0:
		_speech_timer -= delta
		if _speech_timer <= 0.0:
			_speech_panel.visible = false
	if GameState.fruits_collected != _last_fruit_count:
		_last_fruit_count = GameState.fruits_collected
		_fruit_label.text = "Buah Rojali: %d" % _last_fruit_count
	if player != null:
		player.joystick = get_joystick_vector()
