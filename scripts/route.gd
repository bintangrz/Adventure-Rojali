extends RefCounted
## Jalur antarkota: Jakarta - Bandung - Yogyakarta - Surabaya, mengelilingi luar kota awal.

## Titik sudut jalur; jalan aslinya dibulatkan dan dibuat berkelok di _make_points().
const CORNERS := [Vector3(167, 0, 0), Vector3(900, 0, 0), Vector3(900, 0, 900), Vector3(-900, 0, 900), Vector3(-900, 0, 0), Vector3(-167, 0, 0)]
const SPOTS := [["JAKARTA", Vector3(240, 0, 0)], ["BANDUNG", Vector3(900, 0, 450)], ["YOGYAKARTA", Vector3(0, 0, 900)], ["SURABAYA", Vector3(-900, 0, 450)]]
const STEP := 40.0

static var POINTS: Array = _make_points()
## [nama, jarak dari gerbang timur]
static var TOWNS: Array = _make_towns()


static func _make_towns() -> Array:
	return SPOTS.map(func(spot): return [spot[0], nearest(spot[1])])


static func _make_points() -> Array:
	# Jalur dasar: garis lurus dengan tikungan bulat.
	var base: Array = [CORNERS[0]]
	var from: Vector3 = CORNERS[0]
	for i in range(1, CORNERS.size()):
		var corner: Vector3 = CORNERS[i]
		var last := i == CORNERS.size() - 1
		var to_end: Vector3 = corner if last else corner + (from.direction_to(corner)) * -140.0
		var steps := ceili(from.distance_to(to_end) / 20.0)
		for k in range(1, steps + 1):
			base.append(from.lerp(to_end, float(k) / steps))
		if not last:
			var out: Vector3 = corner + corner.direction_to(CORNERS[i + 1]) * 140.0
			for k in range(1, 13):
				var t := k / 12.0
				base.append(to_end.lerp(corner, t).lerp(corner.lerp(out, t), t))
			from = out
	# Kelokan, diluruskan di dekat kota dan ujung jalur.
	var walked: Array = [0.0]
	for i in range(1, base.size()):
		walked.append(walked[i - 1] + base[i - 1].distance_to(base[i]))
	var total: float = walked[-1]
	var anchors: Array = [0.0, total]
	for spot in SPOTS:
		var best := 0
		for i in base.size():
			if base[i].distance_squared_to(spot[1]) < base[best].distance_squared_to(spot[1]):
				best = i
		anchors.append(walked[best])
	var result: Array = []
	for i in base.size():
		var u: float = walked[i]
		var damp := 1.0
		for a in anchors:
			damp = minf(damp, smoothstep(140.0, 300.0, absf(u - a)))
		var forward: Vector3 = base[maxi(i - 1, 0)].direction_to(base[mini(i + 1, base.size() - 1)])
		result.append(base[i] + forward.cross(Vector3.UP) * sin(TAU * u / 430.0) * 32.0 * damp)
	return result


var city: Node3D
var rice_mesh: CylinderMesh


static func length() -> float:
	var total := 0.0
	for i in POINTS.size() - 1:
		total += POINTS[i].distance_to(POINTS[i + 1])
	return total


## Posisi dan arah jalan pada jarak s.
static func at(s: float) -> Array:
	s = clampf(s, 0.0, length())
	for i in POINTS.size() - 1:
		var piece: float = POINTS[i].distance_to(POINTS[i + 1])
		var forward: Vector3 = (POINTS[i + 1] - POINTS[i]) / piece
		if s <= piece or i == POINTS.size() - 2:
			return [POINTS[i] + forward * s, forward]
		s -= piece
	return [POINTS[0], Vector3.RIGHT]


## Jarak di sepanjang jalur yang paling dekat dengan suatu titik.
static func nearest(p: Vector3) -> float:
	var best := INF
	var result := 0.0
	var passed := 0.0
	for i in POINTS.size() - 1:
		var on := Geometry3D.get_closest_point_to_segment(p, POINTS[i], POINTS[i + 1])
		var d := on.distance_squared_to(p)
		if d < best:
			best = d
			result = passed + POINTS[i].distance_to(on)
		passed += POINTS[i].distance_to(POINTS[i + 1])
	return result


func build(owner_city: Node3D) -> void:
	city = owner_city
	rice_mesh = CylinderMesh.new()
	rice_mesh.top_radius = 0.3
	rice_mesh.bottom_radius = 0.05
	rice_mesh.height = 0.6
	rice_mesh.radial_segments = 5
	rice_mesh.rings = 1
	_road()
	var s := 20.0
	var index := 0
	while s < length() - 20:
		_scenery(s, index)
		s += STEP
		index += 1
	for i in TOWNS.size():
		_town(TOWNS[i][0], TOWNS[i][1], i)


func _road() -> void:
	var asphalt: Material = city.tex("asphalt", Color(0.8, 0.8, 0.82), 0.22, 0.7)
	var white: Material = city.mat(Color(0.85, 0.85, 0.8))
	var yellow: Material = city.mat(Color(0.9, 0.7, 0.1))
	for i in POINTS.size() - 1:
		var from: Vector3 = POINTS[i]
		var piece: float = from.distance_to(POINTS[i + 1])
		var forward: Vector3 = from.direction_to(POINTS[i + 1])
		var side := forward.cross(Vector3.UP)
		var turn := atan2(forward.x, forward.z)
		var mid := from + forward * (piece / 2)
		# Dilebihkan sedikit supaya sambungan di tikungan tidak bercelah.
		city.box(Vector3(14, 0.2, snappedf(piece + 2.0, 0.5)), asphalt, mid + Vector3(0, -0.1 - (i % 2) * 0.004, 0), Vector3(0, turn, 0))
		for edge in [-6.5, 6.5]:
			city.box(Vector3(0.18, 0.02, snappedf(piece + 0.6, 0.5)), white, mid + side * edge + Vector3(0, 0.008, 0), Vector3(0, turn, 0))
		if i % 2 == 0 or piece > 12.0:
			city.box(Vector3(0.16, 0.02, 3.5), yellow, mid + Vector3(0, 0.009, 0), Vector3(0, turn, 0))


## Pemandangan berbeda di tiap ruas antarkota.
func _scenery(s: float, index: int) -> void:
	var region := 0
	for town in TOWNS:
		if absf(s - town[1]) < 120:
			return
		if s > town[1]:
			region += 1
	if s < 45 or s > length() - 45:
		return
	var here := at(s)
	var p: Vector3 = here[0]
	var forward: Vector3 = here[1]
	var side := forward.cross(Vector3.UP)
	var turn := atan2(forward.x, forward.z)
	if index % 2 == 0:
		city._pole(p + side * 9.5)
	# Terowongan di pegunungan dan jembatan rangka menjelang Surabaya.
	if region == 2 and s > TOWNS[1][1] + 480 and s < TOWNS[1][1] + 640:
		_tunnel(p, side, turn)
		return
	if region == 3 and s > TOWNS[2][1] + 480 and s < TOWNS[2][1] + 640:
		_bridge(p, side, turn)
		return
	if index % 14 == 3:
		_gantry(p, side, forward, region)
	if index % 3 == 0:
		_flag(p - side * 8.6)
	if index % 23 == 11:
		_spbu(p - side * 24.0, atan2(side.x, side.z))
		return
	if index % 31 == 17:
		_mosque(p + side * 34.0, turn)
	if index % 40 == 20:
		_volcano(p + side * 230.0)
	for way in [-1.0, 1.0]:
		var out: Vector3 = side * way
		var face := atan2(-out.x, -out.z)
		var block := index / 5 + (1 if way > 0 else 0)
		match region:
			0, 1:  # Pinggiran Jakarta, lalu tol lewat sawah dan kampung.
				if s < 520:
					_tower(p + out * 26.0, turn, index * 3 + int(way))
					city._tree(p + out * 11.0)
				elif block % 3 == 0:
					city._house(p + out * 16.0, face)
					city._banana(p + out * 12.0 + forward * 9)
					city._tree(p + out * 30.0)
				else:
					_rice(p + out * 28.0, forward)
					city._palm(p + out * 10.5)
			2:  # Pegunungan Priangan: kebun teh dan hutan pinus.
				if block % 3 == 0:
					for k in 4:
						_pine(p + out * (12.0 + city.rng.randf_range(0, 14)) + forward * (k * 9.0 - 14))
				else:
					_tea(p, forward, out)
				if index % 3 == 0:
					_hill(p + out * 75.0, 34.0 + float(index % 4) * 6.0)
			3:  # Jawa Timur: pasar pinggir jalan dan ladang tebu.
				if block % 3 == 0:
					_stall(p + out * 12.0, face, index)
					_stall(p + out * 12.0 + forward * 9, face, index + 1)
					city._tree(p + out * 24.0)
				else:
					_cane(p, forward, out)
					city._palm(p + out * 10.0)
				if index % 6 == 0:
					_hill(p + out * 90.0, 40.0)
			_:  # Jalur pantai menuju Jakarta: laut di satu sisi.
				if way > 0:
					city.box(Vector3(34, 0.06, 44), city.mat(Color("#a38a58"), 1.0), p + out * 27.0 + Vector3(0, -0.02, 0), Vector3(0, turn, 0))
					city.box(Vector3(160, 0.05, 44), city.mat(Color("#146c94"), 0.25, 0.3), p + out * 124.0 + Vector3(0, 0.02, 0), Vector3(0, turn, 0))
					city._palm(p + out * city.rng.randf_range(11, 18))
				else:
					city._tree(p + out * 13.0)
					city._house(p + out * 26.0 + forward * 8, face)
	# Penunjuk jalan sebelum tiap kota.
	for town in TOWNS:
		var ahead: float = town[1] - s
		if ahead > 140 and ahead < 180:
			var post: Vector3 = p - side * 9.0
			city.cyl(0.12, 0.12, 3.5, city.mat(Color("#8a9099"), 0.4, 0.6), post + Vector3(0, 1.75, 0))
			city.sign_board("%s  %d m" % [town[0], int(ahead)], post + Vector3(0, 3.6, 0), atan2(-forward.x, -forward.z), 6.0, Color("#1b5e20"))


func _gantry(p: Vector3, side: Vector3, forward: Vector3, region: int) -> void:
	var metal: Material = city.mat(Color("#8a9099"), 0.4, 0.6)
	for way in [-1.0, 1.0]:
		city.cyl(0.16, 0.16, 6.6, metal, p + side * way * 8.2 + Vector3(0, 3.3, 0))
	city.box(Vector3(16.6, 0.2, 0.2), metal, p + Vector3(0, 6.6, 0), Vector3(0, atan2(forward.x, forward.z), 0))
	var next: String = TOWNS[region % TOWNS.size()][0]
	city.sign_board("%s  lurus" % next, p - side * 3.4 + Vector3(0, 6.0, 0), atan2(-forward.x, -forward.z), 6.2, Color("#1b5e20"))
	city.sign_board("%s  lurus" % TOWNS[(region + 3) % TOWNS.size()][0], p + side * 3.4 + Vector3(0, 6.0, 0), atan2(forward.x, forward.z), 6.2, Color("#1b5e20"))


func _flag(pos: Vector3) -> void:
	city.cyl(0.05, 0.07, 4.6, city.mat(Color("#d9dde2"), 0.3, 0.7), pos + Vector3(0, 2.3, 0), Vector3.ZERO, 6)
	city.box(Vector3(1.2, 0.42, 0.04), city.mat(Color("#d81f26"), 0.8), pos + Vector3(0.62, 4.35, 0))
	city.box(Vector3(1.2, 0.42, 0.04), city.mat(Color("#f7f7f7"), 0.8), pos + Vector3(0.62, 3.93, 0))


func _spbu(pos: Vector3, face: float) -> void:
	var front := Vector3(sin(face), 0, cos(face))
	var right := Vector3(front.z, 0, -front.x)
	var white: Material = city.mat(Color("#eceff1"), 0.6)
	var red: Material = city.mat(Color("#c62828"), 0.5)
	city.box(Vector3(24, 0.08, 18), city.tex("concrete", Color(0.7, 0.7, 0.72), 0.4), pos + Vector3(0, -0.01, 0), Vector3(0, face, 0))
	city.box(Vector3(20, 0.9, 11), red, pos + Vector3(0, 5.2, 0), Vector3(0, face, 0))
	city.box(Vector3(20.2, 0.25, 11.2), white, pos + Vector3(0, 4.9, 0), Vector3(0, face, 0))
	for k in [-6.0, 0.0, 6.0]:
		city.cyl(0.25, 0.25, 4.8, white, pos + right * k + Vector3(0, 2.4, 0), Vector3.ZERO, 8)
		city.box(Vector3(0.8, 1.8, 0.7), red, pos + right * k + front * 2.2 + Vector3(0, 0.9, 0), Vector3(0, face, 0))
		city.collider(Vector3(1.2, 3, 1.2), pos + right * k + Vector3(0, 1.5, 0))
	city.sign_board("SPBU ROJALI", pos + front * 5.7 + Vector3(0, 5.2, 0), face, 8.0, Color("#b71c1c"))


func _mosque(pos: Vector3, turn: float) -> void:
	var wall: Material = city.mat(Color("#f4f1e6"), 0.8)
	var green: Material = city.mat(Color("#1f7a4d"), 0.35, 0.4)
	city.box(Vector3(10, 6, 12), wall, pos + Vector3(0, 3, 0), Vector3(0, turn, 0))
	city.ball(3.6, green, pos + Vector3(0, 6.4, 0))
	for k in [-6.5, 6.5]:
		var tower: Vector3 = pos + Vector3(sin(turn), 0, cos(turn)) * k
		city.cyl(0.6, 0.75, 12, wall, tower + Vector3(0, 6, 0), Vector3.ZERO, 10)
		city.cyl(0.0, 0.9, 1.8, green, tower + Vector3(0, 12.9, 0), Vector3.ZERO, 10)
	city.collider(Vector3(10, 6, 10), pos + Vector3(0, 3, 0))


func _volcano(pos: Vector3) -> void:
	city.cyl(14.0, 130.0, 85.0, city.mat(Color("#54708a"), 1.0), pos + Vector3(0, 42.0, 0), Vector3.ZERO, 20)
	city.cyl(75.0, 135.0, 28.0, city.mat(Color("#3f6b45"), 1.0), pos + Vector3(0, 13.9, 0), Vector3.ZERO, 20)


func _tower(pos: Vector3, turn: float, seed_value: int) -> void:
	var height := 14.0 + float(posmod(seed_value * 7, 6)) * 4.0
	var colors := [Color("#8f9aa3"), Color("#9c8874"), Color("#6d8299"), Color("#a1968f")]
	city.box(Vector3(12, height, 12), city.mat(colors[posmod(seed_value, 4)], 0.7), pos + Vector3(0, height / 2, 0), Vector3(0, turn, 0))
	var glass: Material = city.mat(Color("#35506b"), 0.08, 0.8)
	for floor_index in int(height / 3.0):
		city.box(Vector3(12.2, 1.6, 12.2), glass, pos + Vector3(0, 2.0 + floor_index * 3.0, 0), Vector3(0, turn, 0))
	city.collider(Vector3(10, 6, 10), pos + Vector3(0, 3, 0))


func _pine(pos: Vector3) -> void:
	city.cyl(0.15, 0.25, 1.6, city.mat(Color("#5d4330"), 1.0), pos + Vector3(0, 0.8, 0), Vector3.ZERO, 6)
	for k in 3:
		city.cyl(0.0, 2.0 - k * 0.45, 2.4, city.mat(Color("#24502e"), 1.0), pos + Vector3(0, 2.4 + k * 1.3, 0), Vector3.ZERO, 8)


func _tea(p: Vector3, forward: Vector3, out: Vector3) -> void:
	for row in 4:
		for k in 10:
			var spot: Vector3 = p + out * (11.0 + row * 3.4) + forward * (k * 3.9 - 17.5) + Vector3(0, 0.45, 0)
			var basis := Basis(Vector3.UP, city.rng.randf() * TAU).scaled(Vector3(0.7, 0.42, 0.7))
			city._add(city._canopy(), city._foliage("res://textures/leaves.png"), Transform3D(basis, spot))


func _cane(p: Vector3, forward: Vector3, out: Vector3) -> void:
	for row in 4:
		for k in 7:
			var spot: Vector3 = p + out * (15.0 + row * 3.6 + city.rng.randf()) + forward * (k * 5.6 - 17.0) + Vector3(0, 1.1, 0)
			var basis := Basis(Vector3.UP, city.rng.randf() * TAU).scaled(Vector3(0.75, 1.15, 0.75))
			city._add(city._canopy(), city._foliage("res://textures/leaves.png"), Transform3D(basis, spot))


func _stall(pos: Vector3, face: float, index: int) -> void:
	var front := Vector3(sin(face), 0, cos(face))
	var right := Vector3(front.z, 0, -front.x)
	var wood: Material = city.tex("wood", Color(0.8, 0.65, 0.5), 1.0)
	var cloth: Material = city.mat([Color("#d32f2f"), Color("#1976d2"), Color("#f9a825"), Color("#388e3c")][posmod(index, 4)], 0.9)
	for x in [-2.0, 2.0]:
		city.cyl(0.07, 0.07, 2.6, wood, pos + right * x + front + Vector3(0, 1.3, 0), Vector3.ZERO, 6)
	city.box(Vector3(4.6, 0.12, 3.2), cloth, pos + Vector3(0, 2.7, 0), Vector3(0.12, face, 0))
	city.box(Vector3(3.8, 0.9, 1.0), wood, pos + Vector3(0, 0.45, 0), Vector3(0, face, 0))
	for k in 6:
		city.ball(0.22, city.mat([Color("#ff8f00"), Color("#7cb342"), Color("#e53935")][k % 3], 0.6), pos + right * (k * 0.55 - 1.4) + Vector3(0, 1.1, 0))
	city.collider(Vector3(3, 2, 3), pos + Vector3(0, 1, 0))


func _tunnel(p: Vector3, side: Vector3, turn: float) -> void:
	var stone: Material = city.tex("concrete", Color(0.55, 0.55, 0.57), 0.4)
	var lamp: StandardMaterial3D = city.mat(Color("#ffdf9a"))
	lamp.emission_enabled = true
	lamp.emission = Color("#ffc55c")
	for way in [-1.0, 1.0]:
		city.box(Vector3(1.0, 6.5, 41), stone, p + side * way * 8.0 + Vector3(0, 3.25, 0), Vector3(0, turn, 0))
		city.box(Vector3(0.1, 0.25, 6), lamp, p + side * way * 7.45 + Vector3(0, 5.0, 0), Vector3(0, turn, 0))
		city.box(Vector3(12, 8, 41), city.mat(Color("#4f7d45"), 1.0), p + side * way * 14.5 + Vector3(0, 4.0, 0), Vector3(0, turn, 0))
	city.box(Vector3(17, 1.0, 41), stone, p + Vector3(0, 7.0, 0), Vector3(0, turn, 0))


func _bridge(p: Vector3, side: Vector3, turn: float) -> void:
	var steel: Material = city.mat(Color("#c62828"), 0.4, 0.5)
	var forward := Vector3(sin(turn), 0, cos(turn))
	city.box(Vector3(120, 0.05, 41), city.mat(Color("#2d6f7d"), 0.1, 0.4), p + Vector3(0, -0.04, 0), Vector3(0, turn, 0))
	for way in [-1.0, 1.0]:
		var rail: Vector3 = p + side * way * 7.8
		city.box(Vector3(0.4, 0.5, 41), steel, rail + Vector3(0, 0.9, 0), Vector3(0, turn, 0))
		city.box(Vector3(0.4, 0.4, 41), steel, rail + Vector3(0, 6.0, 0), Vector3(0, turn, 0))
		for k in [-15.0, -5.0, 5.0, 15.0]:
			city.box(Vector3(0.3, 7.6, 0.3), steel, rail + forward * k + Vector3(0, 3.2, 0), Vector3(0.7 if int(k + 15) % 20 == 0 else -0.7, turn, 0))


func _rice(center: Vector3, forward: Vector3) -> void:
	var turn := atan2(forward.x, forward.z)
	city.box(Vector3(30, 0.04, 36), city.mat(Color("#52685a"), 0.05, 0.5), center + Vector3(0, -0.06, 0), Vector3(0, turn, 0))
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = rice_mesh
	many.instance_count = 140
	var facing := Basis(Vector3.UP, turn)
	for i in 140:
		var offset := Vector3(-13.5 + (i % 10) * 3.0, 0.24, -16.0 + (i / 10) * 2.45)
		many.set_instance_transform(i, Transform3D(Basis.IDENTITY, facing * offset))
	var node := MultiMeshInstance3D.new()
	node.multimesh = many
	node.material_override = city.mat(Color("#a9c738"), 0.9)
	node.position = center
	node.visibility_range_end = 220
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	city.add_child(node)


func _hill(pos: Vector3, radius: float) -> void:
	city.cyl(radius * 0.15, radius, radius * 0.8, city.mat(Color("#4f7d45"), 1.0), pos + Vector3(0, radius * 0.4 - 0.5, 0), Vector3.ZERO, 14)
	city.collider(Vector3(radius * 1.2, 6, radius * 1.2), pos + Vector3(0, 3, 0))


func _town(title: String, s: float, index: int) -> void:
	var here := at(s)
	var p: Vector3 = here[0]
	var forward: Vector3 = here[1]
	var side := forward.cross(Vector3.UP)
	var toward_road := atan2(side.x, side.z)
	var turn := atan2(forward.x, forward.z)
	# Terminal di sisi kiri jalan (lalu lintas kiri).
	var yard := p - side * 24.0
	city.box(Vector3(32, 0.12, 54), city.tex("concrete", Color(0.8, 0.8, 0.8), 0.35), yard + Vector3(0, -0.05, 0), Vector3(0, turn, 0))
	var cover: Vector3 = yard - side * 10.0
	for k in [-18.0, -6.0, 6.0, 18.0]:
		city.cyl(0.18, 0.18, 4.6, city.mat(Color("#cfd3d8"), 0.3, 0.8), cover + forward * k + Vector3(0, 2.3, 0))
		city.crowd.append({"pos": cover + forward * (k + 2.0) + side * 1.5, "face": toward_road, "pose": "idle"})
	city.box(Vector3(6, 0.25, 42), city.mat(Color("#c62828"), 0.5), cover + Vector3(0, 4.7, 0), Vector3(0, turn, 0))
	city.sign_board("TERMINAL " + title, cover + Vector3(0, 5.6, 0) + side * 3.0, toward_road, 14.0, Color("#0d47a1"))
	city.terminals.append({"name": title.capitalize(), "stop": p - side * 17.0, "heading": turn, "s": s})
	# Gapura selamat datang di kedua ujung kota.
	for k in [-105.0, 105.0]:
		var gate := at(s + k)
		if s + k > 40:
			city._gapura(gate[0], atan2(gate[1].x, gate[1].z), "SELAMAT DATANG DI " + title)
	# Deretan toko dan rumah.
	for k in [-84.0, -68.0, -52.0, 52.0, 68.0, 84.0]:
		for way in [-1.0, 1.0]:
			var spot: Vector3 = at(s + k)[0] + side * way * 15.0
			if s + k > 30:
				city._house(spot, atan2(-side.x * way, -side.z * way))
				if int(absf(k)) % 32 == 4:
					city._lamp(at(s + k)[0] + side * way * 9.0, -side * way)
	for k in [-30.0, -15.0, 0.0, 15.0, 30.0]:
		city._shop_row(p + side * 17.0 + forward * k, atan2(-side.x, -side.z), index * 5 + int(k / 15) + 2)
	_landmark(title, p + side * 40.0, -side)


func _landmark(title: String, pos: Vector3, toward: Vector3) -> void:
	var stone: Material = city.tex("stone", Color(1.05, 1.02, 0.95), 0.35, 0.6)
	var gold: Material = city.mat(Color("#e6b422"), 0.2, 0.9)
	match title:
		"JAKARTA":
			return
		"BANDUNG":
			# Gedung Sate.
			city.solid(Vector3(10, 7, 10), stone, pos + Vector3(0, 3.5, 0))
			for k in 3:
				city.roof(Vector3(12 - k * 3, 2.2, 12 - k * 3), city.tex("brick", Color(0.8, 0.35, 0.25), 1.2), pos + Vector3(0, 8 + k * 2.2, 0))
			city.cyl(0.12, 0.12, 5, gold, pos + Vector3(0, 16, 0))
			for k in 6:
				city.ball(0.45 - k * 0.04, gold, pos + Vector3(0, 14.5 + k * 0.8, 0))
		"YOGYAKARTA":
			# Candi bergaya Prambanan.
			var dark: Material = city.tex("stone", Color(0.45, 0.42, 0.38), 0.5, 1.0)
			for tower in [[0.0, 1.5], [-9.0, 1.0], [9.0, 1.0]]:
				var base: Vector3 = pos + toward.cross(Vector3.UP) * tower[0]
				var size: float = tower[1]
				city.collider(Vector3(6, 8, 6) * size, base + Vector3(0, 4 * size, 0))
				for k in 7:
					var w := (6.0 - k * 0.72) * size
					city.box(Vector3(w, 1.9 * size, w), dark, base + Vector3(0, (0.95 + k * 1.8) * size, 0))
				city.cyl(0.05, 0.6 * size, 2.5 * size, dark, base + Vector3(0, 14 * size, 0))
		"SURABAYA":
			# Tugu Pahlawan.
			city.solid(Vector3(8, 1.5, 8), stone, pos + Vector3(0, 0.75, 0))
			city.cyl(0.7, 1.5, 22, stone, pos + Vector3(0, 12.5, 0), Vector3.ZERO, 8)
			city.cyl(0.0, 0.8, 2.0, gold, pos + Vector3(0, 24.5, 0))
	city.sign_board({"BANDUNG": "GEDUNG SATE", "YOGYAKARTA": "CANDI PRAMBANAN", "SURABAYA": "TUGU PAHLAWAN"}[title],
		pos + toward * 8.0 + Vector3(0, 1.6, 0), atan2(toward.x, toward.z), 7.0, Color("#5d4037"), Color("#ffd54f"))
