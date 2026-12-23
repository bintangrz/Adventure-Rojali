extends RefCounted
## Jalur antarkota: Jakarta - Bandung - Yogyakarta - Surabaya, mengelilingi luar kota awal.

const POINTS := [Vector3(167, 0, 0), Vector3(900, 0, 0), Vector3(900, 0, 900), Vector3(-900, 0, 900), Vector3(-900, 0, 0), Vector3(-167, 0, 0)]
## [nama, jarak dari gerbang timur]
const TOWNS := [["JAKARTA", 73.0], ["BANDUNG", 1183.0], ["YOGYAKARTA", 2533.0], ["SURABAYA", 3883.0]]
const STEP := 40.0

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
		var total: float = from.distance_to(POINTS[i + 1])
		var forward: Vector3 = (POINTS[i + 1] - from) / total
		var side := forward.cross(Vector3.UP)
		var turn := atan2(forward.x, forward.z)
		var done := 0.0
		# Dipotong per 40 m supaya bagian yang jauh tidak ikut digambar.
		while done < total - 0.1:
			var piece := minf(STEP, total - done)
			var mid := from + forward * (done + piece / 2)
			city.box(Vector3(14, 0.2, piece), asphalt, mid + Vector3(0, -0.1, 0), Vector3(0, turn, 0))
			for edge in [-6.5, 6.5]:
				city.box(Vector3(0.18, 0.02, piece), white, mid + side * edge + Vector3(0, 0.008, 0), Vector3(0, turn, 0))
			for k in int(piece / 8):
				city.box(Vector3(0.16, 0.02, 3.0), yellow, from + forward * (done + k * 8 + 3) + Vector3(0, 0.008, 0), Vector3(0, turn, 0))
			done += piece
	for i in range(1, POINTS.size() - 1):
		city.box(Vector3(14, 0.19, 14), asphalt, POINTS[i] + Vector3(0, -0.1, 0))


func _scenery(s: float, index: int) -> void:
	for town in TOWNS:
		if absf(s - town[1]) < 120:
			return
	var here := at(s)
	var p: Vector3 = here[0]
	var forward: Vector3 = here[1]
	var side := forward.cross(Vector3.UP)
	# Hindari tikungan.
	for i in range(1, POINTS.size() - 1):
		if p.distance_to(POINTS[i]) < 30:
			return
	if s < 45 or s > length() - 45:
		return
	city._pole(p + side * 9.0)
	for way in [-1.0, 1.0]:
		var kind: int = (index / 4 + (1 if way > 0 else 0) + int(s / 900)) % 4
		var near: Vector3 = p + side * way * 15.0
		var far: Vector3 = p + side * way * 34.0
		match kind:
			0:
				_rice(p + side * way * 26.0, forward)
				city._palm(p + side * way * 10.0)
			1:
				city._house(near + forward * 8, atan2(-side.x * way, -side.z * way))
				city._banana(near - forward * 9)
				city._tree(far)
			2:
				for k in [-13.0, 0.0, 13.0]:
					city._tree(near + forward * k + side * way * city.rng.randf_range(0, 6))
				city._palm(far)
			3:
				_hill(p + side * way * 52.0, 20.0 + float(index % 5) * 3.0)
				city._tree(near)
	# Penunjuk jalan sebelum tiap kota.
	for town in TOWNS:
		var ahead: float = town[1] - s
		if ahead > 140 and ahead < 180:
			var post: Vector3 = p - side * 9.0
			city.cyl(0.12, 0.12, 3.5, city.mat(Color("#8a9099"), 0.4, 0.6), post + Vector3(0, 1.75, 0))
			city.sign_board("%s  %d m" % [town[0], int(ahead)], post + Vector3(0, 3.6, 0), atan2(-forward.x, -forward.z), 6.0, Color("#1b5e20"))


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
