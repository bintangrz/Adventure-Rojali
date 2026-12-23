extends CanvasLayer
## Kontrol sentuh: joystick kiri, tombol bulat kanan, minimap, dan geser untuk memutar kamera.

signal action(id: String)
signal look(relative: Vector2)


class Minimap extends Control:
	const RADIUS := 95.0
	var zoom := 1.6
	var route: Array = []
	var me := Vector3.ZERO
	var yaw := 0.0
	var target := Vector3.ZERO
	var vehicles: Array = []
	var shops: Array = []

	func update_view(p: Vector3, y: float, t: Vector3, v: Array) -> void:
		me = p
		yaw = y
		target = t
		vehicles = v
		queue_redraw()

	## Posisi dunia ke posisi di peta, berputar mengikuti kamera.
	func to_map(world: Vector3) -> Vector2:
		return Vector2(world.x - me.x, world.z - me.z).rotated(yaw) * zoom

	func _draw() -> void:
		var c := Vector2(RADIUS, RADIUS)
		draw_circle(c, RADIUS + 5, Color(0.05, 0.05, 0.06, 0.9))
		draw_circle(c, RADIUS, Color("#8d7f6c"))
		var circle := PackedVector2Array()
		for i in 32:
			circle.append(Vector2.from_angle(i * TAU / 32) * (RADIUS - 2))
		for road in range(-160, 161, 40):
			for line in [[Vector3(road, 0, -165), Vector3(road, 0, 165)], [Vector3(-165, 0, road), Vector3(165, 0, road)]]:
				# Potong jalan persis di tepi lingkaran.
				var ribbon := Geometry2D.offset_polyline(PackedVector2Array([to_map(line[0]), to_map(line[1])]), 7.0)
				for shape in ribbon:
					for piece in Geometry2D.intersect_polygons(shape, circle):
						var moved := PackedVector2Array()
						for p in piece:
							moved.append(c + p)
						draw_colored_polygon(moved, Color("#34363c"))
		for i in route.size() - 1:
			var a := to_map(route[i])
			var b := to_map(route[i + 1])
			if a.length() < RADIUS - 5 and b.length() < RADIUS - 5:
				draw_line(c + a, c + b, Color("#34363c"), 10.0)
		for s in shops:
			var at := to_map(s.pos)
			if at.length() < RADIUS - 8:
				draw_rect(Rect2(c + at - Vector2(4, 4), Vector2(8, 8)), Color("#ff7043"))
		for v in vehicles:
			if v.get_meta("kind") == "bus":
				var spot := to_map(v.position)
				if spot.length() < RADIUS - 8:
					draw_rect(Rect2(c + spot - Vector2(6, 6), Vector2(12, 12)), Color("#2962ff"))
				continue
			var p := to_map(v.position)
			if p.length() < RADIUS - 8:
				draw_circle(c + p, 5, Color("#4fc3f7"))
		draw_circle(c + to_map(target).limit_length(RADIUS - 10), 9, Color("#ffd61a"))
		draw_colored_polygon(PackedVector2Array([c + Vector2(0, -12), c + Vector2(8, 9), c + Vector2(-8, 9)]), Color.WHITE)
		draw_arc(c, RADIUS + 2, PI * 0.6, PI * 1.4, 32, Color("#35d04f"), 7)


class Round extends Control:
	var text := ""
	var radius := 55.0
	var held := false

	func _draw() -> void:
		draw_circle(Vector2.ZERO, radius, Color(0.08, 0.08, 0.1, 0.75 if held else 0.45))
		draw_arc(Vector2.ZERO, radius, 0, TAU, 48, Color(0.95, 0.95, 0.95, 0.85), 4, true)
		var font := ThemeDB.fallback_font
		var size := int(radius * 0.38)
		var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
		draw_string(font, Vector2(-width / 2, size * 0.36), text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color.WHITE)


class Stick extends Control:
	var knob := Vector2.ZERO

	func _draw() -> void:
		draw_circle(Vector2.ZERO, 120, Color(0.08, 0.08, 0.1, 0.4))
		draw_arc(Vector2.ZERO, 120, 0, TAU, 64, Color(0.95, 0.95, 0.95, 0.8), 5, true)
		for i in 4:
			var d := Vector2.UP.rotated(i * PI / 2)
			var side := d.orthogonal()
			draw_colored_polygon(PackedVector2Array([d * 108, d * 88 + side * 14, d * 88 - side * 14]), Color.WHITE)
		draw_circle(knob, 52, Color(0.92, 0.92, 0.94, 0.9))


var stick := Vector2.ZERO
var running := false
var minimap: Minimap
var joystick: Stick
var buttons := {}
var stick_finger := -1
var look_finger := -1
var held := {}           # jari -> tombol
var money_label: Label
var popup: PanelContainer
var shops: Array = []
var mission_label: Label
var toast_label: Label
var toast_time := 0.0


## Jam analog; ketuk untuk memajukan waktu 3 jam.
class Clock extends Control:
	var clock: Node

	func _init() -> void:
		custom_minimum_size = Vector2(110, 140)
		size = custom_minimum_size

	func _process(_delta: float) -> void:
		queue_redraw()

	func _gui_input(event: InputEvent) -> void:
		if clock and event is InputEventMouseButton and event.pressed:
			clock.skip()

	func _draw() -> void:
		if clock == null:
			return
		var c := Vector2(55, 55)
		draw_circle(c, 52, Color("#20232a"))
		draw_circle(c, 48, Color("#f5f1e6"))
		for i in 12:
			var d := Vector2.from_angle(i * TAU / 12)
			draw_line(c + d * (39 if i % 3 == 0 else 43), c + d * 47, Color("#20232a"), 4.0 if i % 3 == 0 else 2.0)
		var minutes: float = clock.minutes
		var hour := Vector2.from_angle(fposmod(minutes, 720.0) / 720.0 * TAU - PI / 2)
		var minute := Vector2.from_angle(fposmod(minutes, 60.0) / 60.0 * TAU - PI / 2)
		draw_line(c, c + hour * 26, Color("#20232a"), 6.0)
		draw_line(c, c + minute * 40, Color("#c62828"), 3.0)
		draw_circle(c, 4, Color("#20232a"))
		var h := int(minutes / 60.0)
		var part := "Malam" if h >= 19 or h < 5 else ("Pagi" if h < 11 else ("Siang" if h < 15 else "Sore"))
		var text := "%02d:%02d %s" % [h, int(minutes) % 60, part]
		draw_string_outline(ThemeDB.fallback_font, Vector2(-10, 130), text, HORIZONTAL_ALIGNMENT_CENTER, 130, 20, 6, Color.BLACK)
		draw_string(ThemeDB.fallback_font, Vector2(-10, 130), text, HORIZONTAL_ALIGNMENT_CENTER, 130, 20, Color.WHITE)


var clock: Clock
var info: Label


func _ready() -> void:
	minimap = Minimap.new()
	minimap.position = Vector2(24, 24)
	add_child(minimap)
	joystick = Stick.new()
	add_child(joystick)
	for data in [["pukul", "PUKUL", 80.0], ["lari", "LARI", 62.0], ["lompat", "LOMPAT", 58.0], ["naik", "NAIK", 58.0], ["klakson", "KLAKSON", 48.0], ["musik", "MUSIK", 40.0], ["menu", "MENU", 40.0]]:
		var b := Round.new()
		b.text = data[1]
		b.radius = data[2]
		add_child(b)
		buttons[data[0]] = b
	clock = Clock.new()
	add_child(clock)
	info = _label(14, Color(1, 1, 1, 0.8))
	money_label = _label(34, Color("#ffe066"))
	mission_label = _label(24, Color.WHITE)
	toast_label = _label(28, Color.WHITE)
	toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	get_viewport().size_changed.connect(_layout)
	get_viewport().size_changed.connect(_place_clock)
	_place_clock()
	_layout()


func _label(size: int, color: Color) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 8)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(l)
	return l


func _layout() -> void:
	var view := get_viewport().get_visible_rect().size
	joystick.position = Vector2(170, view.y - 165)
	buttons.pukul.position = view - Vector2(130, 135)
	buttons.lari.position = view - Vector2(300, 90)
	buttons.lompat.position = view - Vector2(285, 240)
	buttons.naik.position = view - Vector2(120, 310)
	buttons.klakson.position = view - Vector2(440, 70)
	buttons.musik.position = Vector2(view.x - 64, 60)
	buttons.menu.position = Vector2(view.x - 160, 60)
	money_label.position = Vector2(245, 24)
	mission_label.position = Vector2(245, 72)
	toast_label.position = Vector2(0, 130)
	toast_label.size = Vector2(view.x, 40)


func toast(text: String) -> void:
	toast_label.text = text
	toast_time = 3.5


## Daftar pilihan makanan. choose dipanggil dengan [nama, harga, kenyang].
func open_menu(title: String, items: Array, choose: Callable) -> void:
	close_menu()
	stick = Vector2.ZERO
	stick_finger = -1
	joystick.knob = Vector2.ZERO
	joystick.queue_redraw()
	popup = PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.07, 0.09, 0.12, 0.95)
	style.set_corner_radius_all(18)
	style.set_content_margin_all(18)
	popup.add_theme_stylebox_override("panel", style)
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 10)
	popup.add_child(list)
	var head := Label.new()
	head.text = title
	head.add_theme_font_size_override("font_size", 30)
	head.add_theme_color_override("font_color", Color("#ffd54f"))
	list.add_child(head)
	var options: Array = []
	for item in items:
		options.append(["%s  -  Rp%d" % [item[0], item[1]], func(): choose.call(item)])
	options.append(["Tutup", func(): pass])
	for option in options:
		var button := Button.new()
		button.text = option[0]
		button.custom_minimum_size = Vector2(460, 62)
		button.add_theme_font_size_override("font_size", 26)
		button.focus_mode = Control.FOCUS_NONE
		var act: Callable = option[1]
		button.pressed.connect(func():
			close_menu()
			act.call())
		list.add_child(button)
	add_child(popup)
	popup.reset_size()
	popup.position = (get_viewport().get_visible_rect().size - popup.size) / 2


func close_menu() -> void:
	if popup:
		popup.queue_free()
		popup = null


func refresh(ride_label: String, riding: bool, money: int, fullness: int, mission: String, speed: int) -> void:
	buttons.klakson.visible = riding
	buttons.pukul.visible = not riding
	buttons.lompat.visible = not riding
	var go := "GAS" if riding else "LARI"
	if buttons.lari.text != go:
		buttons.lari.text = go
		buttons.lari.queue_redraw()
	buttons.naik.visible = ride_label != ""
	if buttons.naik.text != ride_label:
		buttons.naik.text = ride_label
		buttons.naik.queue_redraw()
	money_label.text = "Rp%d   Kenyang %d%%" % [money, fullness] + ("    %d km/jam" % speed if speed > 0 else "")
	mission_label.text = mission


func _process(delta: float) -> void:
	toast_time -= delta
	toast_label.visible = toast_time > 0


func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed:
			_press(event.index, event.position)
		else:
			_release(event.index)
	elif event is InputEventScreenDrag:
		if event.index == stick_finger:
			_move_stick(event.position)
		elif event.index == look_finger:
			look.emit(event.relative)


func _press(finger: int, at: Vector2) -> void:
	if popup:
		return
	for id in buttons:
		var b: Round = buttons[id]
		if b.visible and at.distance_to(b.position) <= b.radius + 8:
			held[finger] = id
			b.held = true
			b.queue_redraw()
			if id == "lari":
				running = true
			else:
				action.emit(id)
			return
	var view := get_viewport().get_visible_rect().size
	if at.x < view.x * 0.4 and at.y > view.y * 0.4:
		stick_finger = finger
		_move_stick(at)
	else:
		look_finger = finger


func _move_stick(at: Vector2) -> void:
	joystick.knob = (at - joystick.position).limit_length(100)
	stick = joystick.knob / 100.0
	joystick.queue_redraw()


func _release(finger: int) -> void:
	if finger == stick_finger:
		stick_finger = -1
		stick = Vector2.ZERO
		joystick.knob = Vector2.ZERO
		joystick.queue_redraw()
	if finger == look_finger:
		look_finger = -1
	if held.has(finger):
		var id: String = held[finger]
		buttons[id].held = false
		buttons[id].queue_redraw()
		if id == "lari":
			running = false
		held.erase(finger)


func _place_clock() -> void:
	var view := get_viewport().get_visible_rect().size
	clock.position = Vector2(view.x - 140, 120)
	info.position = Vector2(24, view.y - 24)
