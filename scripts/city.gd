extends Node3D
## Kota Indonesia: kampung, ruko, pasar, masjid, SPBU, sawah, sungai, Monas, dan taman.
## Semua benda diam digabung per material dan per petak supaya ringan di HP.

## Peta 20x20 petak (super luas, nuansa rute lintas kota ala BUSSID), baris paling atas = utara.
## g gedung, r ruko, m masjid, s sawah, M monas, t taman, k kampung, p pasar, b SPBU, c candi, h hutan, l lapangan
## T terminal bus, o gerbang tol, R rest area, P pos polisi
const LAYOUT := [
	"hhsshhTsshhssTshhssh",
	"hskkssrrsskkssrrskkh",
	"ssRRsskkssRRsskkssRs",
	"kkooTTsppssTTsppookT",
	"sshhsskksshhsskksshs",
	"TskkrrssTTssrrkkssTk",
	"shhhhhhhsskmkhhhhhhs",
	"sTssssTsTkkrkcsssTsT",
	"skksssssrmstslsskkss",
	"hrPkkkkkrMtssgrkPkrh",
	"sskkkkkkkeLggkkkksssh",
	"TprrprprkkbkggrpprTo",
	"sksookokrlrpkkooskks",
	"hhsosssshkTmshsohhTs",
	"ksRRsskkssRRsskkssRs",
	"koopTspbssbspTppookT",
	"sshhssrrsshhssrrsshs",
	"TskksskksTTskksskkTk",
	"hskkrrsshhoossrrkksh",
	"hhsshhTTsshhssTThhss",
]
const KINDS := {"g": "gedung", "r": "ruko", "m": "masjid", "s": "sawah", "M": "monas", "t": "taman",
	"k": "kampung", "p": "pasar", "e": "pecel", "L": "mall", "b": "spbu", "c": "candi", "h": "hutan", "l": "lapangan",
	"T": "terminal", "o": "tol", "R": "rest", "P": "polisi"}
const HALF := 400
const CURB := 0.16
const SKY_SHADER := """
shader_type sky;
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}
void sky() {
	float up = max(EYEDIR.y, 0.0);
	vec3 color = mix(vec3(0.72, 0.83, 0.93), vec3(0.16, 0.38, 0.75), pow(up, 0.55));
	vec2 p = EYEDIR.xz / (up + 0.12) * 1.6;
	float cloud = noise(p) * 0.55 + noise(p * 2.3) * 0.3 + noise(p * 5.1) * 0.15;
	cloud = smoothstep(0.48, 0.8, cloud) * smoothstep(0.02, 0.2, up);
	COLOR = mix(color, vec3(0.98, 0.97, 0.95), cloud);
}
"""

var rng := RandomNumberGenerator.new()
var cache := {}
var batches := {}     # [material, petak] -> SurfaceTool
var shops: Array = []   # {pos, name, seat, face, table, menu: [[nama, harga, kenyang]]}
var crowd: Array = []   # {pos, face, pose}: orang diam di suatu tempat


func _ready() -> void:
	rng.seed = 2026
	_sky()
	_ground()
	for center in centers():
		_block(center, kind_at(center))
	_street_life()
	_edges()
	_bake()


static func centers() -> Array:
	var result: Array = []
	for row in 20:
		for column in 20:
			result.append(Vector3(column * 40 - HALF + 20, 0, row * 40 - HALF + 20))
	return result


static func kind_at(center: Vector3) -> String:
	var row := clampi(int((center.z + HALF) / 40), 0, 19)
	var col := clampi(int((center.x + HALF) / 40), 0, 19)
	return KINDS[LAYOUT[row][col]]


# ---------------------------------------------------------------- material dan bentuk

func mat(color: Color, roughness := 0.85, metallic := 0.0) -> StandardMaterial3D:
	var key := "%s %.2f %.2f" % [color.to_html(), roughness, metallic]
	if not cache.has(key):
		var m := StandardMaterial3D.new()
		m.albedo_color = color
		m.roughness = roughness
		m.metallic = metallic
		cache[key] = m
	return cache[key]


## Material bertekstur foto, dipetakan mengikuti koordinat dunia.
func tex(id: String, tint := Color.WHITE, scale := 0.4, roughness := 0.85) -> StandardMaterial3D:
	var key := "%s %s %.2f" % [id, tint.to_html(), scale]
	if not cache.has(key):
		var m := StandardMaterial3D.new()
		var ext := "jpg"
		m.albedo_texture = load("res://textures/%s_albedo.%s" % [id, ext])
		m.normal_enabled = true
		m.normal_texture = load("res://textures/%s_normal.%s" % [id, ext])
		m.albedo_color = tint
		m.roughness = roughness
		m.uv1_triplanar = true
		m.uv1_world_triplanar = true
		m.uv1_scale = Vector3.ONE * scale
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		cache[key] = m
	return cache[key]


func _add(mesh: Mesh, material: Material, xform: Transform3D) -> void:
	var key := [material, Vector2i(floori(xform.origin.x / 80.0), floori(xform.origin.z / 80.0))]
	if not batches.has(key):
		batches[key] = SurfaceTool.new()
	(batches[key] as SurfaceTool).append_from(mesh, 0, xform)


func _bake() -> void:
	for key in batches:
		var st: SurfaceTool = batches[key]
		var node := MeshInstance3D.new()
		node.mesh = st.commit()
		node.material_override = key[0]
		if key[1].x >= -2 and key[1].x < 2 and key[1].y >= -2 and key[1].y < 2:
			node.visibility_range_end = 260.0
		add_child(node)
	batches.clear()


func box(size: Vector3, material: Material, pos: Vector3, rot := Vector3.ZERO) -> void:
	var key := "b %v" % size
	if not cache.has(key):
		var m := BoxMesh.new()
		m.size = size
		cache[key] = m
	_add(cache[key], material, Transform3D(Basis.from_euler(rot), pos))


func cyl(top: float, bottom: float, height: float, material: Material, pos: Vector3, rot := Vector3.ZERO, sides := 10) -> void:
	var m := CylinderMesh.new()
	m.top_radius = top
	m.bottom_radius = bottom
	m.height = height
	m.radial_segments = sides
	m.rings = 1
	_add(m, material, Transform3D(Basis.from_euler(rot), pos))


func ball(radius: float, material: Material, pos: Vector3, squash := 1.0) -> void:
	var m := SphereMesh.new()
	m.radius = radius
	m.height = radius * 2 * squash
	m.radial_segments = 10
	m.rings = 5
	_add(m, material, Transform3D(Basis.IDENTITY, pos))


## Atap pelana (genteng).
func roof(size: Vector3, material: Material, pos: Vector3, turn := 0.0) -> void:
	var m := PrismMesh.new()
	m.size = size
	_add(m, material, Transform3D(Basis(Vector3.UP, turn), pos))


func collider(size: Vector3, pos: Vector3) -> void:
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = size
	shape.shape = b
	body.add_child(shape)
	body.position = pos
	add_child(body)


func solid(size: Vector3, material: Material, pos: Vector3) -> void:
	collider(size, pos)
	box(size, material, pos)


## Papan nama menempel di dinding (turn = arah hadap).
func sign_board(content: String, pos: Vector3, turn: float, width: float, color: Color, text_color := Color.WHITE) -> void:
	var facing := Basis(Vector3.UP, turn)
	box(Vector3(width, 0.75, 0.12), mat(color, 0.5), pos, Vector3(0, turn, 0))
	var label := Label3D.new()
	label.text = content
	label.font_size = 64
	label.outline_size = 14
	label.alpha_cut = Label3D.ALPHA_CUT_OPAQUE_PREPASS
	label.modulate = text_color
	label.pixel_size = minf(0.0075, width / (content.length() * 40.0))
	label.position = pos + facing.z * 0.08
	label.rotation.y = turn
	label.visibility_range_end = 70
	add_child(label)


# ---------------------------------------------------------------- dasar

func _sky() -> void:
	var shader := Shader.new()
	shader.code = SKY_SHADER
	var sky_material := ShaderMaterial.new()
	sky_material.shader = shader
	var sky := Sky.new()
	sky.sky_material = sky_material
	sky.radiance_size = Sky.RADIANCE_SIZE_64
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.ambient_light_energy = 0.48
	env.tonemap_exposure = 0.88
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.12
	env.fog_enabled = true
	env.fog_light_color = Color("#c4d6e6")
	env.fog_density = 0.0014
	env.fog_sky_affect = 0.0
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-40, -38, 0)
	sun.light_color = Color("#ffe8c4")
	sun.light_energy = 1.0
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 60
	add_child(sun)


func _ground() -> void:
	var size := float(HALF * 2 + 16)
	var road_mat := StandardMaterial3D.new()
	road_mat.albedo_texture = load("res://textures/asphalt_albedo.jpg")
	road_mat.albedo_color = Color(0.75, 0.75, 0.77)
	road_mat.roughness = 0.85
	road_mat.uv1_triplanar = true
	road_mat.uv1_world_triplanar = true
	road_mat.uv1_scale = Vector3.ONE * 0.22
	road_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	box(Vector3(size, 1, size), road_mat, Vector3(0, -0.5, 0))
	box(Vector3(1600, 1, 1600), tex("grass", Color(0.8, 0.9, 0.7), 0.12, 1.0), Vector3(0, -0.6, 0))
	collider(Vector3(1200, 1, 1200), Vector3(0, -0.5, 0))
	var white := mat(Color(0.82, 0.82, 0.78))
	var yellow := mat(Color(0.9, 0.7, 0.1))
	for road in range(-HALF, HALF + 1, 40):
		for i in range(-36, 37):
			var at := i * 4.4
			if absf(fposmod(at + 20, 40) - 20) < 7:
				continue
			box(Vector3(0.16, 0.02, 2.4), yellow, Vector3(road, 0.005, at))
			box(Vector3(2.4, 0.02, 0.16), yellow, Vector3(at, 0.005, road))
	# Zebra cross di tiap persimpangan.
	for x in range(-HALF + 40, HALF, 40):
		for z in range(-HALF + 40, HALF, 40):
			for side in [-6.4, 6.4]:
				for i in range(-4, 5):
					box(Vector3(0.55, 0.02, 1.8), white, Vector3(x + i * 1.1, 0.008, z + side))
					box(Vector3(1.8, 0.02, 0.55), white, Vector3(x + side, 0.008, z + i * 1.1))


func _block(center: Vector3, kind: String) -> void:
	var floor_material: Material = tex("paving", Color(0.85, 0.72, 0.64), 0.5)
	if kind in ["taman", "sawah", "hutan", "lapangan", "candi"]:
		floor_material = tex("grass", Color(0.85, 1.0, 0.7), 0.25, 1.0)
	elif kind in ["kampung", "terminal"]:
		floor_material = tex("concrete", Color(0.85, 0.82, 0.76), 0.35)
	elif kind in ["tol", "rest", "polisi"]:
		floor_material = tex("asphalt", Color(0.75, 0.75, 0.77), 0.22, 0.7)
	box(Vector3(30, CURB, 30), floor_material, center + Vector3(0, CURB / 2, 0))
	# Kanstin hitam putih.
	for i in range(-14, 15, 2):
		var color := mat(Color("#e8e8e4") if posmod(i, 4) == 0 else Color("#22252a"))
		for side in [-15.05, 15.05]:
			box(Vector3(2, CURB + 0.02, 0.18), color, center + Vector3(i, CURB / 2, side))
			box(Vector3(0.18, CURB + 0.02, 2), color, center + Vector3(side, CURB / 2, i))
	match kind:
		"kampung": _kampung(center)
		"ruko": _ruko(center)
		"gedung": _towers(center)
		"pasar": _market(center)
		"masjid": _mosque(center)
		"spbu": _spbu(center)
		"sawah": _paddy(center)
		"monas": _monas(center)
		"taman": _park(center)
		"candi": _temple(center)
		"pecel": _pecel_lele(center)
		"mall": _mall(center)
		"hutan": _forest(center)
		"lapangan": _field(center)
		"terminal": _terminal(center)
		"tol": _toll(center)
		"rest": _rest_area(center)
		"polisi": _police_post(center)


# ---------------------------------------------------------------- kawasan

func _window(pos: Vector3, turn: float, w: float, h: float, frame: Material) -> void:
	var glass := mat(Color("#16283a"), 0.08, 0.7)
	var b := Basis(Vector3.UP, turn)
	box(Vector3(w + 0.14, h + 0.14, 0.06), frame, pos, Vector3(0, turn, 0))
	box(Vector3(w, h, 0.06), glass, pos + b.z * 0.02, Vector3(0, turn, 0))
	box(Vector3(0.05, h, 0.04), frame, pos + b.z * 0.06, Vector3(0, turn, 0))
	box(Vector3(w + 0.25, 0.08, 0.2), frame, pos + Vector3(0, -h / 2 - 0.08, 0) + b.z * 0.08, Vector3(0, turn, 0))


func _house(pos: Vector3, turn: float) -> void:
	var walls := [Color("#f2e6c9"), Color("#a8d5ba"), Color("#f4b9a0"), Color("#a9cce8"), Color("#f7d67a"), Color("#e9e9e4")]
	var roofs := [Color(1.0, 0.55, 0.38), Color(0.75, 0.32, 0.25), Color(0.45, 0.5, 0.55), Color(0.35, 0.6, 0.45)]
	var b := Basis(Vector3.UP, turn)
	var wall := tex("plaster", walls[rng.randi() % walls.size()], 0.45)
	var size := Vector3(6.2, 3.0, 5.0)
	var swapped := absf(b.z.x) > 0.5
	solid(Vector3(size.z, size.y, size.x) if swapped else size, wall, pos + Vector3(0, size.y / 2, 0))
	roof(Vector3(7.4, 1.8, 6.4), tex("brick", roofs[rng.randi() % roofs.size()], 1.3, 0.6), pos + Vector3(0, 3.9, 0), turn)
	var front := pos + b.z * 2.53
	box(Vector3(1.0, 2.0, 0.08), tex("wood", Color(0.7, 0.45, 0.3), 0.8), front + Vector3(0, 1.0, 0), Vector3(0, turn, 0))
	var frame := tex("wood", Color(0.85, 0.6, 0.4), 0.8)
	for dx in [-2.0, 2.0]:
		_window(front + b.x * dx + Vector3(0, 1.6, 0), turn, 1.3, 1.0, frame)
	# Teras beratap dan pot tanaman.
	box(Vector3(6.4, 0.1, 1.4), tex("brick", Color(0.8, 0.4, 0.3), 1.3), front + b.z * 0.65 + Vector3(0, 2.55, 0), (b * Basis(Vector3.RIGHT, 0.18)).get_euler())
	for dx in [-3.0, 3.0]:
		box(Vector3(0.12, 2.5, 0.12), mat(Color("#f0f0ea")), front + b.x * dx + b.z * 1.2 + Vector3(0, 1.25, 0))
		cyl(0.22, 0.16, 0.35, mat(Color("#a5482f")), front + b.x * dx * 0.55 + b.z * 0.4 + Vector3(0, 0.35, 0))
		ball(0.32, mat(Color("#2f7d32")), front + b.x * dx * 0.55 + b.z * 0.4 + Vector3(0, 0.75, 0))


func _kampung(c: Vector3) -> void:
	for dx in [-7.8, 7.8]:
		for dz in [-8.0, 8.0]:
			_house(c + Vector3(dx, CURB, dz), 0.0 if dz > 0 else PI)
	# Gang di tengah: jemuran, pohon pisang, pos ronda.
	for i in 6:
		box(Vector3(0.7, 0.9, 0.05), mat(Color.from_hsv(rng.randf(), 0.6, 0.9)), c + Vector3(-9 + i * 0.9, 1.5, 0))
	box(Vector3(6, 0.04, 0.04), mat(Color("#333333")), c + Vector3(-6.8, 1.98, 0))
	_banana(c + Vector3(3, 0, -1))
	_banana(c + Vector3(-1, 0, 1.5))
	for dx in [-1.0, 1.0]:
		for dz in [-0.8, 0.8]:
			box(Vector3(0.14, 2.4, 0.14), tex("wood"), c + Vector3(9 + dx, 1.3, dz))
	solid(Vector3(2.4, 0.3, 2.0), tex("wood"), c + Vector3(9, 0.6, 0))
	roof(Vector3(3.0, 0.9, 2.6), tex("brick", Color(0.8, 0.35, 0.25), 1.3), c + Vector3(9, 2.95, 0))
	sign_board("POS RONDA", c + Vector3(9, 2.3, 1.15), 0, 1.8, Color("#1b5e20"))


func _ruko(c: Vector3) -> void:
	var names := ["WARTEG BAHARI", "TOKO MAJU JAYA", "PULSA & KUOTA", "MARTABAK BANGKA", "APOTEK SEHAT", "BENGKEL BERKAH",
		"FOTOKOPI 24 JAM", "RM PADANG SALERO", "LAUNDRY KILOAN", "KOPI NUSANTARA", "TOKO EMAS SINAR", "PANGKAS RAMBUT"]
	var colors := [Color("#c62828"), Color("#1565c0"), Color("#2e7d32"), Color("#ef6c00"), Color("#6a1b9a"), Color("#00695c")]
	var tints := [Color("#f3efe3"), Color("#e8c9a0"), Color("#c9d8c5"), Color("#d9c3cf"), Color("#bfd3e2")]
	for side in [1.0, -1.0]:
		var turn := 0.0 if side > 0 else PI
		for i in 4:
			var pos := c + Vector3(-9.9 + i * 6.6, CURB, side * 7.0)
			var floors := rng.randi_range(2, 3)
			var height := floors * 3.2
			solid(Vector3(6.4, height, 7.0), tex("plaster", tints[rng.randi() % tints.size()], 0.4), pos + Vector3(0, height / 2, 0))
			box(Vector3(6.6, 0.35, 7.2), tex("concrete", Color(0.7, 0.7, 0.72), 0.5), pos + Vector3(0, height + 0.15, 0))
			var front := pos + Vector3(0, 0, side * 3.53)
			var accent: Color = colors[rng.randi() % colors.size()]
			# Rolling door atau etalase.
			box(Vector3(5.4, 2.5, 0.08), mat(Color("#8d949c") if i % 2 else Color("#1d2b3a"), 0.3, 0.6), front + Vector3(0, 1.25, 0))
			for k in 6:
				box(Vector3(5.4, 0.03, 0.04), mat(Color("#5f666e")), front + Vector3(0, 0.3 + k * 0.4, side * 0.06))
			box(Vector3(6.2, 0.1, 1.5), mat(accent, 0.6), front + Vector3(0, 2.75, side * 0.65), Vector3(side * 0.22, 0, 0))
			sign_board(names[rng.randi() % names.size()], front + Vector3(0, 3.35, side * 0.1), turn, 5.6, accent)
			# Jendela di dinding samping ujung deretan.
			if i == 0 or i == 3:
				var end := -1.0 if i == 0 else 1.0
				for f in floors:
					for dz in [-1.8, 1.8]:
						_window(pos + Vector3(end * 3.23, f * 3.2 + 1.7, dz), end * PI / 2, 1.4, 1.3, mat(Color("#f5f5f0")))
			for f in range(1, floors):
				for dx in [-1.6, 1.6]:
					_window(front + Vector3(dx, f * 3.2 + 1.7, 0), turn, 1.8, 1.4, mat(Color("#f5f5f0")))
				box(Vector3(0.8, 0.55, 0.35), mat(Color("#d7dbe0"), 0.5), front + Vector3(0, f * 3.2 + 0.9, side * 0.18))


func _towers(c: Vector3) -> void:
	var tints := [Color(1, 0.96, 0.9), Color(0.8, 0.85, 0.92), Color(0.95, 0.8, 0.7)]
	for dx in [-7.0, 7.0]:
		for dz in [-7.0, 7.0]:
			var floors := rng.randi_range(5, 10)
			var h := floors * 3.0
			var pos := c + Vector3(dx, CURB, dz)
			var stone := tex("stone", tints[rng.randi() % tints.size()], 0.35)
			solid(Vector3(10, h, 10), mat(Color("#1b3550"), 0.06, 0.75), pos + Vector3(0, h / 2, 0))
			for f in floors + 1:
				box(Vector3(10.3, 0.7, 10.3), stone, pos + Vector3(0, f * 3.0, 0))
			for k in range(-2, 3):
				for s in [-5.05, 5.05]:
					box(Vector3(0.22, h, 0.22), stone, pos + Vector3(k * 2.5, h / 2, s))
					box(Vector3(0.22, h, 0.22), stone, pos + Vector3(s, h / 2, k * 2.5))
			box(Vector3(3, 1.6, 3), stone, pos + Vector3(0, h + 1, 0))


func _stall(pos: Vector3, title: String, color: Color) -> void:
	solid(Vector3(3.6, 1.0, 1.8), tex("wood", Color(0.9, 0.65, 0.45), 0.8), pos + Vector3(0, 0.5, 0))
	for dx in [-1.75, 1.75]:
		box(Vector3(0.1, 2.6, 0.1), tex("wood"), pos + Vector3(dx, 1.3, -0.8))
		box(Vector3(0.1, 2.3, 0.1), tex("wood"), pos + Vector3(dx, 1.15, 0.8))
	for i in 8:
		box(Vector3(0.52, 0.06, 2.6), mat(color if i % 2 == 0 else Color("#f4f1e8")), pos + Vector3(-1.82 + i * 0.52, 2.55, 0), Vector3(0.14, 0, 0))
	var fruit := [Color("#d32f2f"), Color("#f9a825"), Color("#558b2f"), Color("#8d6e63"), Color("#ef6c00")]
	for i in 14:
		ball(0.16, mat(fruit[(i / 3) % 5], 0.5), pos + Vector3(-1.5 + (i % 7) * 0.5, 1.14, -0.3 + (i / 7) * 0.5))
	sign_board(title, pos + Vector3(0, 2.05, 1.0), 0, 3.2, color)


func _market(c: Vector3) -> void:
	var names := ["SAYUR SEGAR", "BUAH MANIS", "BAKSO MANG UJANG", "ES CENDOL", "SATE MADURA", "GORENGAN", "SOTO AYAM", "BUMBU DAPUR", "IKAN ASIN"]
	var colors := [Color("#c62828"), Color("#1565c0"), Color("#2e7d32"), Color("#ef6c00")]
	for i in 9:
		var at := c + Vector3(-9 + (i % 3) * 9, CURB, -9 + (i / 3) * 9)
		_stall(at, names[i], colors[i % 4])
		crowd.append({"pos": at + Vector3(0, 0, -1.5), "face": 0.0, "pose": "idle"})
		if i % 2 == 0:
			crowd.append({"pos": at + Vector3(0.6, 0, 1.8), "face": PI, "pose": "idle"})


func _mosque(c: Vector3) -> void:
	var white := tex("plaster", Color("#f6f4ec"), 0.4)
	var green := mat(Color("#1e8a5a"), 0.25, 0.5)
	var gold := mat(Color("#e6b422"), 0.2, 0.9)
	var dark := mat(Color("#14324a"), 0.1, 0.6)
	solid(Vector3(16, 5, 12), white, c + Vector3(0, 2.6, -3))
	box(Vector3(16.6, 0.5, 12.6), green, c + Vector3(0, 5.3, -3))
	cyl(4.2, 4.2, 1.4, white, c + Vector3(0, 6.2, -3), Vector3.ZERO, 16)
	ball(4.4, green, c + Vector3(0, 7.6, -3), 0.95)
	cyl(0.0, 0.25, 1.6, gold, c + Vector3(0, 12.4, -3))
	for i in range(-3, 4):
		box(Vector3(1.0, 2.6, 0.1), dark, c + Vector3(i * 2.1, 1.7, 3.05))
		cyl(0.5, 0.5, 0.12, dark, c + Vector3(i * 2.1, 3.0, 3.02), Vector3(PI / 2, 0, 0))
	for dx in [-10.5, 10.5]:
		collider(Vector3(1.8, 10, 1.8), c + Vector3(dx, 5, 3))
		cyl(0.7, 0.9, 13, white, c + Vector3(dx, 6.6, 3))
		cyl(1.1, 1.1, 0.4, green, c + Vector3(dx, 10.5, 3))
		ball(0.9, green, c + Vector3(dx, 13.5, 3))
		cyl(0.0, 0.12, 0.8, gold, c + Vector3(dx, 14.7, 3))
	sign_board("MASJID AL-IKHLAS", c + Vector3(0, 4.3, 3.1), 0, 7.0, Color("#1b5e20"))
	for dx in [-11.0, 11.0]:
		_palm(c + Vector3(dx, 0, 11))


func _spbu(c: Vector3) -> void:
	var white := mat(Color("#f2f2f0"), 0.4)
	var red := mat(Color("#d32f2f"), 0.4)
	for dx in [-6.0, 6.0]:
		collider(Vector3(0.6, 5, 0.6), c + Vector3(dx, 2.5, 1))
		cyl(0.28, 0.28, 5, white, c + Vector3(dx, 2.6, 1))
		solid(Vector3(1.0, 1.6, 0.6), red, c + Vector3(dx * 0.6, 0.95, 1))
		box(Vector3(0.7, 0.4, 0.05), mat(Color("#101820")), c + Vector3(dx * 0.6, 1.4, 1.33))
	box(Vector3(18, 0.8, 9), white, c + Vector3(0, 5.5, 1))
	box(Vector3(18.1, 0.25, 9.1), red, c + Vector3(0, 5.4, 1))
	sign_board("SPBU NUSANTARA", c + Vector3(0, 5.6, 5.6), 0, 9.0, Color("#b71c1c"))
	solid(Vector3(12, 3.6, 6), tex("plaster", Color("#e3eef5")), c + Vector3(0, 1.96, -9))
	for dx in [-3.5, 0.0, 3.5]:
		_window(c + Vector3(dx, 1.7, -5.95), 0, 2.4, 1.8, white)
	sign_board("MINIMARKET", c + Vector3(0, 3.2, -5.9), 0, 8.0, Color("#1565c0"))


func _paddy(c: Vector3) -> void:
	var water := mat(Color("#52685a"), 0.04, 0.6)
	var rice := mat(Color("#b7cf3a"), 0.9)
	var rice_dark := mat(Color("#7fae32"), 0.9)
	for px in [-7.2, 7.2]:
		for pz in [-7.2, 7.2]:
			box(Vector3(12.6, 0.04, 12.6), water, c + Vector3(px, CURB + 0.02, pz))
			for i in 8:
				for j in 8:
					var at := c + Vector3(px - 5.25 + i * 1.5, CURB + 0.25, pz - 5.25 + j * 1.5)
					cyl(0.22, 0.04, 0.45, rice if (i + j) % 3 else rice_dark, at + Vector3(rng.randf_range(-0.15, 0.15), 0, rng.randf_range(-0.15, 0.15)), Vector3.ZERO, 5)
	# Saung di tengah sawah.
	for dx in [-1.2, 1.2]:
		for dz in [-1.2, 1.2]:
			box(Vector3(0.14, 2.4, 0.14), tex("wood"), c + Vector3(dx, 1.3, dz))
	solid(Vector3(3, 0.25, 3), tex("wood"), c + Vector3(0, 0.6, 0))
	roof(Vector3(4, 1.4, 4), mat(Color("#9c7b45"), 1.0), c + Vector3(0, 3.2, 0))
	_banana(c + Vector3(13, 0, 13))
	_banana(c + Vector3(-13, 0, -12))


func _monas(c: Vector3) -> void:
	var white := tex("stone", Color(1.1, 1.08, 1.02), 0.3, 0.5)
	solid(Vector3(16, 1.0, 16), white, c + Vector3(0, 0.6, 0))
	solid(Vector3(8, 3.6, 8), white, c + Vector3(0, 2.9, 0))
	box(Vector3(9.5, 0.6, 9.5), white, c + Vector3(0, 5.0, 0))
	cyl(0.9, 1.7, 26, white, c + Vector3(0, 18, 0), Vector3(0, PI / 4, 0), 4)
	box(Vector3(4, 0.9, 4), white, c + Vector3(0, 31.4, 0))
	var gold := mat(Color("#ffc21a"), 0.18, 0.9)
	cyl(0.0, 1.5, 4.5, gold, c + Vector3(0, 34.1, 0))
	ball(0.9, gold, c + Vector3(0, 33, 0))
	sign_board("MONAS", c + Vector3(0, 3.4, 4.1), 0, 4.0, Color("#5d4037"), Color("#ffd54f"))
	for dx in [-12.0, 12.0]:
		for dz in [-12.0, 12.0]:
			_tree(c + Vector3(dx, 0, dz))


func _park(c: Vector3) -> void:
	var path := tex("paving", Color(0.9, 0.8, 0.7), 0.5)
	box(Vector3(30, 0.03, 3), path, c + Vector3(0, CURB + 0.02, 0))
	box(Vector3(3, 0.04, 30), path, c + Vector3(0, CURB + 0.02, 0))
	cyl(4, 4, 0.6, tex("stone"), c + Vector3(0, 0.45, 0), Vector3.ZERO, 20)
	cyl(3.6, 3.6, 0.1, mat(Color("#2b83c6"), 0.03, 0.6), c + Vector3(0, 0.76, 0), Vector3.ZERO, 20)
	cyl(0.3, 0.6, 1.6, tex("stone"), c + Vector3(0, 1.4, 0))
	collider(Vector3(6.5, 1, 6.5), c + Vector3(0, 0.5, 0))
	for p in [Vector3(-9, 0, -9), Vector3(9, 0, -9), Vector3(-9, 0, 9), Vector3(9, 0, 9), Vector3(-11, 0, 4), Vector3(11, 0, -4)]:
		_tree(c + p)
	cyl(0.08, 0.08, 9, mat(Color("#cfd3d8"), 0.3, 0.8), c + Vector3(5, 4.5, -5))
	box(Vector3(2.4, 0.8, 0.05), mat(Color("#d50f1f")), c + Vector3(6.25, 8.5, -5))
	box(Vector3(2.4, 0.8, 0.05), mat(Color("#f7f7f7")), c + Vector3(6.25, 7.7, -5))


func _temple(c: Vector3) -> void:
	var stone := tex("stone", Color(0.45, 0.43, 0.4), 0.45, 1.0)
	for tier in 5:
		var half := 11.0 - tier * 1.9
		var y := CURB + tier * 1.4
		solid(Vector3(half * 2, 1.4, half * 2), stone, c + Vector3(0, y + 0.7, 0))
		var x := -half + 1.0
		while x <= half - 0.9:
			for side in [-half + 0.8, half - 0.8]:
				ball(0.6, stone, c + Vector3(x, y + 1.75, side), 1.1)
				cyl(0.02, 0.12, 0.6, stone, c + Vector3(x, y + 2.6, side))
			x += 2.6
	ball(2.0, stone, c + Vector3(0, CURB + 8.2, 0), 1.1)
	cyl(0.05, 0.45, 2.4, stone, c + Vector3(0, CURB + 11.0, 0))
	sign_board("CANDI", c + Vector3(0, 1.0, 11.1), 0, 3.0, Color("#5d4037"))


func _forest(c: Vector3) -> void:
	for i in 4:
		for j in 4:
			var at := c + Vector3(-10.5 + i * 7 + rng.randf_range(-2, 2), 0, -10.5 + j * 7 + rng.randf_range(-2, 2))
			if (i + j) % 3 == 0:
				_palm(at)
			elif (i + j) % 3 == 1:
				_banana(at)
			else:
				_tree(at)


func _field(c: Vector3) -> void:
	var white := mat(Color("#f4f4f0"))
	for z in [-9.0, 0.0, 9.0]:
		box(Vector3(24, 0.03, 0.15), white, c + Vector3(0, CURB + 0.02, z))
	for x in [-12.0, 12.0]:
		box(Vector3(0.15, 0.03, 18), white, c + Vector3(x, CURB + 0.02, 0))
		for z in [-2.5, 2.5]:
			box(Vector3(0.14, 2.4, 0.14), white, c + Vector3(x, CURB + 1.2, z))
			collider(Vector3(0.2, 2.4, 0.2), c + Vector3(x, CURB + 1.2, z))
		box(Vector3(0.14, 0.14, 5.1), white, c + Vector3(x, CURB + 2.4, 0))
	sign_board("LAPANGAN MERDEKA", c + Vector3(0, 3.2, -13.0), 0, 8.0, Color("#b71c1c"))


func _bus_stop(pos: Vector3, turn: float) -> void:
	var b := Basis(Vector3.UP, turn)
	var metal := mat(Color("#4a5560"), 0.35, 0.6)
	var roof_mat := mat(Color("#1565c0"), 0.5)
	for dx in [-1.6, 1.6]:
		for dz in [-0.9, 0.9]:
			box(Vector3(0.1, 2.4, 0.1), metal, pos + b * Vector3(dx, 1.2, dz))
	box(Vector3(3.8, 0.1, 2.2), roof_mat, pos + Vector3(0, 2.5, 0), Vector3(0, turn, 0))
	box(Vector3(3.8, 0.12, 0.2), mat(Color("#ffd54f")), pos + b * Vector3(0, 2.55, 1.0), Vector3(0, turn, 0))
	# panel belakang dan bangku
	box(Vector3(3.2, 1.2, 0.06), mat(Color("#d7e8f5"), 0.2, 0.2), pos + b * Vector3(0, 1.2, -0.85), Vector3(0, turn, 0))
	solid(Vector3(2.6, 0.08, 0.5), tex("wood"), pos + b * Vector3(0, 0.55, -0.35))
	sign_board("HALTE BUS", pos + b * Vector3(0, 2.1, 1.12), turn, 2.2, Color("#0d47a1"), Color("#ffd54f"))


func _terminal(c: Vector3) -> void:
	var floor_material := tex("concrete", Color(0.72, 0.72, 0.74), 0.35)
	box(Vector3(30, CURB, 30), floor_material, c + Vector3(0, CURB / 2, 0))
	# Kanopi terminal
	var steel := mat(Color("#6b7480"), 0.3, 0.7)
	for dx in [-10.0, 0.0, 10.0]:
		for dz in [-8.0, 8.0]:
			cyl(0.18, 0.2, 5.5, steel, c + Vector3(dx, 2.9, dz))
	box(Vector3(28, 0.5, 20), mat(Color("#1e5aa8"), 0.4), c + Vector3(0, 5.8, 0))
	box(Vector3(28.2, 0.12, 20.2), mat(Color("#f4c300"), 0.5), c + Vector3(0, 6.08, 0))
	sign_board("TERMINAL ROJALI", c + Vector3(0, 4.6, 10.2), 0, 10.0, Color("#0d47a1"), Color("#ffd54f"))
	sign_board("TERMINAL ROJALI", c + Vector3(0, 4.6, -10.2), PI, 10.0, Color("#0d47a1"), Color("#ffd54f"))
	# Jalur bus dan marka parkir
	var white := mat(Color(0.9, 0.9, 0.86))
	for i in range(-3, 4):
		box(Vector3(0.18, 0.02, 18), white, c + Vector3(i * 4.0, 0.17, 0))
	# Loket / ruang tunggu
	solid(Vector3(10, 3.2, 4), tex("plaster", Color("#f0eadf")), c + Vector3(-9, 1.76, -10))
	for dx in [-12.0, -9.0, -6.0]:
		_window(c + Vector3(dx, 1.8, -7.95), 0, 1.8, 1.2, mat(Color("#d8dce0")))
	sign_board("LOKET TIKET", c + Vector3(-9, 2.7, -7.9), 0, 4.5, Color("#1565c0"))
	# Bus parkir statis (hiasan)
	var bus_colors := [Color("#1e88e5"), Color("#2e7d32"), Color("#f57c00")]
	for i in 3:
		var bpos := c + Vector3(-8 + i * 8.0, CURB, 2.5)
		var bus := car_model(bus_colors[i], "bus")
		bus.position = bpos
		bus.rotation.y = PI
		add_child(bus)
	# Bangku tunggu & penumpang
	for dx in [-4.0, 0.0, 4.0]:
		solid(Vector3(2.2, 0.1, 0.6), tex("wood"), c + Vector3(dx, 0.65, -5.5))
		for sx in [-1.0, 1.0]:
			box(Vector3(0.1, 0.65, 0.1), mat(Color("#555b62")), c + Vector3(dx + sx, 0.33, -5.7))
		crowd.append({"pos": c + Vector3(dx, 0.16, -4.2), "face": PI, "pose": "sit"})
	# Halte di sisi jalan
	_bus_stop(c + Vector3(13.5, CURB, 8.0), -PI / 2)
	_tree(c + Vector3(12, 0, -12))
	_tree(c + Vector3(-13, 0, 12))


func _toll(c: Vector3) -> void:
	var asphalt := tex("asphalt", Color(0.75, 0.75, 0.77), 0.22, 0.7)
	box(Vector3(30, CURB, 30), asphalt, c + Vector3(0, CURB / 2, 0))
	var concrete := tex("concrete", Color(0.8, 0.8, 0.82), 0.4)
	var blue := mat(Color("#1565c0"), 0.4)
	var yellow := mat(Color("#f9c400"), 0.5)
	# Gerbang tol melintang
	solid(Vector3(26, 1.0, 3.0), concrete, c + Vector3(0, 0.66, -8))
	solid(Vector3(26, 1.0, 3.0), concrete, c + Vector3(0, 0.66, 8))
	for x in [-9.0, -3.0, 3.0, 9.0]:
		collider(Vector3(0.7, 5.5, 0.7), c + Vector3(x, 2.9, -8))
		box(Vector3(0.7, 5.5, 0.7), mat(Color("#d8dde2")), c + Vector3(x, 2.9, -8))
		# palang
		box(Vector3(0.2, 0.2, 5.6), mat(Color("#e53935")), c + Vector3(x, 1.2, -5.2))
		box(Vector3(0.2, 0.2, 5.6), mat(Color("#f5f5f5")), c + Vector3(x, 1.2, -2.4))
	box(Vector3(28, 0.8, 2.2), blue, c + Vector3(0, 5.8, -8))
	sign_board("GERBANG TOL ROJALI", c + Vector3(0, 5.9, -6.8), 0, 12.0, Color("#0d47a1"), Color.WHITE)
	# rambu
	sign_board("TOL", c + Vector3(-10, 3.2, 9.2), 0, 2.4, Color("#1565c0"), Color.WHITE)
	# marka jalur
	for i in range(-5, 6):
		box(Vector3(0.3, 0.02, 2.0), yellow, c + Vector3(i * 2.4, 0.18, 0))
	# gardu
	for x in [-9.0, -3.0, 3.0, 9.0]:
		solid(Vector3(2.2, 2.2, 2.0), mat(Color("#dfe7ee"), 0.4), c + Vector3(x, 1.26, -10.5))
		_window(c + Vector3(x, 1.5, -9.45), 0, 1.2, 1.0, mat(Color("#cfd8dc")))
	_tree(c + Vector3(13, 0, 12))
	_tree(c + Vector3(-13, 0, 12))


func _rest_area(c: Vector3) -> void:
	# Area parkir luas ala rest area jalan tol
	var asphalt := tex("asphalt", Color(0.72, 0.72, 0.74), 0.22, 0.7)
	box(Vector3(30, CURB, 30), asphalt, c + Vector3(0, CURB / 2, 0))
	# Kanopi tempat duduk
	var metal := mat(Color("#6b7480"), 0.3, 0.7)
	for dx in [-6.0, 6.0]:
		for dz in [-4.0, 4.0]:
			cyl(0.14, 0.16, 3.8, metal, c + Vector3(dx, 2.0, dz))
	box(Vector3(14, 0.25, 10), mat(Color("#2e7d32"), 0.4), c + Vector3(0, 4.0, 0))
	sign_board("REST AREA KM 88", c + Vector3(0, 3.2, 5.2), 0, 8.0, Color("#1b5e20"), Color("#ffd54f"))
	# Warung kecil
	solid(Vector3(8, 3.0, 4.5), tex("plaster", Color("#f3efe0")), c + Vector3(-8, 1.66, -8))
	for dx in [-10.5, -8.0, -5.5]:
		_window(c + Vector3(dx, 1.7, -5.7), 0, 1.5, 1.1, mat(Color("#dbe8f0")))
	sign_board("MUSHOLA & WARUNG", c + Vector3(-8, 2.8, -5.65), 0, 5.5, Color("#1565c0"))
	# Meja parkir
	for dx in [2.0, 8.0]:
		_table(c + Vector3(dx, 0, -7), tex("wood"))
	# Parkir bus/truk hiasan
	var bus := car_model(Color("#1565c0"), "bus")
	bus.position = c + Vector3(8, CURB, 6)
	bus.rotation.y = -PI / 2
	add_child(bus)
	var truk := car_model(Color("#8d5a36"), "truk")
	truk.position = c + Vector3(-8, CURB, 7)
	truk.rotation.y = -PI / 2
	add_child(truk)
	_tree(c + Vector3(-13, 0, 12))
	_tree(c + Vector3(13, 0, -12))
	_bus_stop(c + Vector3(14.5, CURB, 0), -PI / 2)
	crowd.append({"pos": c + Vector3(2, 0.16, -5.8), "face": 0.0, "pose": "sit"})


func _police_post(c: Vector3) -> void:
	var asphalt := tex("asphalt", Color(0.72, 0.72, 0.74), 0.22, 0.7)
	box(Vector3(30, CURB, 30), asphalt, c + Vector3(0, CURB / 2, 0))
	var white := tex("plaster", Color("#f4f4f0"))
	var blue := mat(Color("#1565c0"), 0.4)
	solid(Vector3(7, 3.2, 5), white, c + Vector3(-8, 1.76, -6))
	box(Vector3(7.2, 0.3, 5.2), blue, c + Vector3(-8, 3.4, -6))
	for dx in [-10.0, -8.0, -6.0]:
		_window(c + Vector3(dx, 1.8, -3.45), 0, 1.2, 1.0, mat(Color("#cfd8dc")))
	sign_board("POS POLISI", c + Vector3(-8, 2.9, -3.35), 0, 4.5, Color("#0d47a1"), Color.WHITE)
	# Pembatas jalan
	for i in 5:
		var x := -6.0 + i * 3.0
		box(Vector3(0.18, 1.0, 0.18), mat(Color("#f5f5f0")), c + Vector3(x, 0.66, 2))
		box(Vector3(2.4, 0.2, 0.12), mat(Color("#e53935") if i % 2 == 0 else Color.WHITE), c + Vector3(x + 1.2, 0.9, 2))
	# Mobil polisi (hiasan)
	var car := car_model(Color("#1a237e"), "sedan")
	car.position = c + Vector3(8, CURB, -4)
	car.rotation.y = PI / 2
	add_child(car)
	box(Vector3(0.9, 0.12, 0.25), mat(Color("#1565c0")), c + Vector3(8, 1.15, -4))
	box(Vector3(0.4, 0.12, 0.25), mat(Color("#e53935")), c + Vector3(8.25, 1.15, -4))
	_tree(c + Vector3(12, 0, 10))
	_pole(c + Vector3(5, 0, -10))


# ---------------------------------------------------------------- tempat makan

## Meja dengan dua bangku.
func _table(pos: Vector3, top: Material) -> void:
	solid(Vector3(1.3, 0.08, 0.8), top, pos + Vector3(0, 0.92, 0))
	box(Vector3(0.12, 0.9, 0.12), mat(Color("#3b3f45"), 0.4, 0.6), pos + Vector3(0, 0.45, 0))
	for dz in [-0.75, 0.75]:
		box(Vector3(0.45, 0.1, 0.45), mat(Color("#c62828"), 0.4), pos + Vector3(0, 0.66, dz))
		cyl(0.06, 0.16, 0.62, mat(Color("#c62828"), 0.4), pos + Vector3(0, 0.33, dz))


## Tempat jualan: meja kasir, penjual, papan nama, dan satu kursi untuk pemain.
func _shop(title: String, front: Vector3, toward: Vector3, table: Vector3, menu: Array) -> void:
	shops.append({"name": title, "pos": front + toward * 1.2, "seat": table + Vector3(0, 0, 0.75),
		"face": PI, "table": table, "menu": menu})
	crowd.append({"pos": front - toward * 0.9, "face": atan2(toward.x, toward.z), "pose": "idle"})


func _pecel_lele(c: Vector3) -> void:
	var cloth := mat(Color("#1b7a3d"), 0.8)
	var steel := mat(Color("#b8bec6"), 0.25, 0.8)
	for side in [-1.0, 1.0]:
		var base := c + Vector3(side * 7.0, CURB, 0)
		for dx in [-5.0, 5.0]:
			for dz in [-4.0, 4.0]:
				box(Vector3(0.12, 3.4, 0.12), steel, base + Vector3(dx, 1.7, dz))
		roof(Vector3(10.8, 1.2, 9.0), cloth, base + Vector3(0, 4.0, 0))
		# Spanduk khas warung tenda.
		box(Vector3(10.2, 1.1, 0.06), mat(Color("#f5f1dc")), base + Vector3(0, 2.85, -4.0))
		sign_board("PECEL LELE LAMONGAN", base + Vector3(0, 2.85, 4.05), 0, 9.6, Color("#1b5e20"), Color("#ffeb3b"))
		sign_board("AYAM - BEBEK - LELE", base + Vector3(0, 2.85, -3.94), 0, 8.0, Color("#b71c1c"))
		solid(Vector3(4.0, 1.05, 1.0), tex("wood", Color(0.8, 0.55, 0.35), 0.8), base + Vector3(0, 0.52, -2.6))
		box(Vector3(4.0, 0.5, 0.05), mat(Color("#9fd4e8"), 0.05, 0.4), base + Vector3(0, 1.32, -2.12))
		cyl(0.4, 0.3, 0.16, mat(Color("#22262b"), 0.3, 0.7), base + Vector3(-1.2, 1.14, -2.7))
		for i in 5:
			ball(0.13, mat(Color("#a0621f"), 0.5), base + Vector3(0.2 + i * 0.28, 1.14, -2.4), 0.45)
		for dx in [-2.8, 2.8]:
			for dz in [0.0, 2.6]:
				_table(base + Vector3(dx, 0, dz), tex("wood"))
				if dz > 0:
					crowd.append({"pos": base + Vector3(dx, 0, dz - 0.75), "face": 0.0, "pose": "sit"})
		_shop("Pecel Lele Lamongan", base + Vector3(0, 0, -2.0), Vector3(0, 0, 1), base + Vector3(-2.8, 0, 0),
			[["Pecel lele + nasi", 18000, 55], ["Ayam goreng + nasi", 22000, 65], ["Bebek goreng", 30000, 80], ["Es teh manis", 5000, 12]])
	_banana(c + Vector3(0, 0, -12))


## Mall: lantai dasar bisa dimasuki lewat pintu barat dan selatan.
func _mall(c: Vector3) -> void:
	var wall := tex("plaster", Color("#efe6d8"), 0.35)
	var trim := mat(Color("#b08d57"), 0.3, 0.7)
	var floor_material := tex("stone", Color(1.05, 1.0, 0.95), 0.6, 0.15)
	var half := 13.0
	box(Vector3(half * 2, 0.04, half * 2), floor_material, c + Vector3(0, CURB + 0.02, 0))
	# Dinding timur dan utara utuh; barat dan selatan berpintu.
	solid(Vector3(0.4, 7, half * 2), wall, c + Vector3(half, 3.5, 0))
	solid(Vector3(half * 2, 7, 0.4), wall, c + Vector3(0, 3.5, -half))
	for s in [-8.25, 8.25]:
		solid(Vector3(0.4, 7, 9.5), wall, c + Vector3(-half, 3.5, s))
		solid(Vector3(9.5, 7, 0.4), wall, c + Vector3(s, 3.5, half))
	box(Vector3(0.4, 3.2, 7), wall, c + Vector3(-half, 5.4, 0))
	box(Vector3(7, 3.2, 0.4), wall, c + Vector3(0, 5.4, half))
	for s in [-3.6, 3.6]:
		box(Vector3(0.55, 3.8, 0.3), trim, c + Vector3(-half, 1.9, s))
		box(Vector3(0.3, 3.8, 0.55), trim, c + Vector3(s, 1.9, half))
	sign_board("ROJALI MALL", c + Vector3(-half - 0.3, 4.6, 0), -PI / 2, 9.0, Color("#4a148c"), Color("#ffd54f"))
	sign_board("ROJALI MALL", c + Vector3(0, 4.6, half + 0.3), 0, 9.0, Color("#4a148c"), Color("#ffd54f"))
	# Plafon dengan lampu, lalu lantai atas berkaca.
	collider(Vector3(half * 2, 0.4, half * 2), c + Vector3(0, 7.2, 0))
	box(Vector3(half * 2 + 0.4, 0.4, half * 2 + 0.4), wall, c + Vector3(0, 7.2, 0))
	var lamp := mat(Color("#fffaf0"))
	lamp.emission_enabled = true
	lamp.emission = Color("#fff2d0")
	for x in [-8, 0, 8]:
		for z in [-8, 0, 8]:
			box(Vector3(2.2, 0.05, 2.2), lamp, c + Vector3(x, 6.97, z))
	box(Vector3(half * 2 - 1, 7, half * 2 - 1), mat(Color("#1d3f5c"), 0.06, 0.75), c + Vector3(0, 10.9, 0))
	for y in [7.6, 10.9, 14.4]:
		box(Vector3(half * 2, 0.5, half * 2), trim, c + Vector3(0, y, 0))
	for x in [-6.5, 6.5]:
		for z in [-6.5, 6.5]:
			solid(Vector3(0.7, 7, 0.7), trim, c + Vector3(x, 3.5, z))
	# Gerai makanan di sisi utara dan timur.
	var stalls := [
		["AYAM GEPREK", -8.0, Color("#c62828"), [["Ayam geprek", 20000, 60], ["Geprek keju", 27000, 70]]],
		["BAKSO & MIE", 0.0, Color("#e65100"), [["Bakso urat", 17000, 50], ["Mie ayam", 15000, 45]]],
		["KOPI SUSU", 8.0, Color("#4e342e"), [["Es kopi susu", 16000, 15], ["Roti bakar", 14000, 30]]],
	]
	for data in stalls:
		var at := c + Vector3(data[1], CURB, -10.4)
		solid(Vector3(5.6, 1.1, 0.9), mat(data[2], 0.3), at + Vector3(0, 0.55, 0))
		box(Vector3(5.8, 0.1, 1.1), floor_material, at + Vector3(0, 1.15, 0))
		sign_board(data[0], c + Vector3(data[1], 3.3, -12.7), 0, 5.6, data[2])
		var table := c + Vector3(data[1] * 0.55, CURB, -5.0)
		_table(table, floor_material)
		_shop(data[0].capitalize(), at, Vector3(0, 0, 1), table, data[3])
		crowd.append({"pos": table + Vector3(0, 0, -0.75), "face": 0.0, "pose": "sit"})
	# Toko pakaian dan elektronik di sisi timur.
	for data in [["TOKO BAJU", -3.0, Color("#ad1457")], ["ELEKTRONIK", 6.0, Color("#1565c0")]]:
		sign_board(data[0], c + Vector3(half - 0.3, 3.3, data[1]), -PI / 2, 6.0, data[2])
		for i in 5:
			box(Vector3(0.6, 1.2, 1.0), mat(Color.from_hsv(rng.randf(), 0.55, 0.85)), c + Vector3(half - 0.9, 1.0, data[1] - 2.4 + i * 1.2))
	for p in [Vector3(-9, 0, 2), Vector3(-4, 0, 6), Vector3(3, 0, 3), Vector3(7, 0, 8), Vector3(1, 0, -1), Vector3(-7, 0, 10)]:
		crowd.append({"pos": c + p + Vector3(0, CURB, 0), "face": rng.randf() * TAU, "pose": "idle"})


# ---------------------------------------------------------------- tanaman dan suasana jalan

func _palm(pos: Vector3) -> void:
	var trunk := tex("wood", Color(0.75, 0.62, 0.5), 1.0, 1.0)
	var leaf := mat(Color("#2c7a2f"), 0.6)
	var height := rng.randf_range(5.5, 7.0)
	cyl(0.14, 0.25, height, trunk, pos + Vector3(0, height / 2, 0))
	collider(Vector3(0.4, 3, 0.4), pos + Vector3(0, 1.5, 0))
	var lift := [0.22, 0.34, 0.18, -0.22]
	for i in 8:
		var turn := Basis(Vector3.UP, i * TAU / 8 + rng.randf() * 0.3)
		var top := pos + Vector3(0, height, 0)
		# Daun melengkung dari beberapa bilah yang makin turun.
		for k in 4:
			var at: Vector3 = top + turn * Vector3(0, lift[k], 0.45 + k * 0.72)
			box(Vector3(0.75 - k * 0.15, 0.03, 0.82), leaf, at, (turn * Basis(Vector3.RIGHT, -0.45 + k * 0.33)).get_euler())
	for i in 3:
		ball(0.17, mat(Color("#6d8b2a")), pos + Vector3(cos(i * 2.1) * 0.25, height - 0.25, sin(i * 2.1) * 0.25))


func _tree(pos: Vector3) -> void:
	cyl(0.18, 0.3, 2.6, tex("wood", Color(0.6, 0.45, 0.35), 1.0), pos + Vector3(0, 1.3, 0))
	collider(Vector3(0.5, 3, 0.5), pos + Vector3(0, 1.5, 0))
	var leaves := [mat(Color("#2e6b2a")), mat(Color("#3f8633")), mat(Color("#54983a"))]
	for i in 9:
		var offset := Vector3(rng.randf_range(-1.3, 1.3), rng.randf_range(2.6, 4.2), rng.randf_range(-1.3, 1.3))
		ball(rng.randf_range(0.75, 1.15), leaves[i % 3], pos + offset)


func _banana(pos: Vector3) -> void:
	cyl(0.1, 0.16, 2.0, mat(Color("#7d9a45")), pos + Vector3(0, 1.0, 0))
	for i in 6:
		var turn := Basis(Vector3.UP, i * TAU / 6)
		box(Vector3(0.6, 0.02, 1.6), mat(Color("#4c9a2a"), 0.5), pos + Vector3(0, 2.3, 0) + turn * Vector3(0, 0, 0.7), (turn * Basis(Vector3.RIGHT, -0.3)).get_euler())


func _pole(pos: Vector3) -> void:
	cyl(0.1, 0.14, 7.5, tex("concrete", Color(0.75, 0.75, 0.75), 0.8), pos + Vector3(0, 3.75, 0))
	collider(Vector3(0.3, 3, 0.3), pos + Vector3(0, 1.5, 0))
	for y in [7.2, 6.8]:
		box(Vector3(1.2, 0.08, 0.08), mat(Color("#33363b")), pos + Vector3(0, y, 0))


func _lamp(pos: Vector3, toward: Vector3) -> void:
	var metal := mat(Color("#2b3138"), 0.4, 0.6)
	cyl(0.07, 0.1, 5.0, metal, pos + Vector3(0, 2.5, 0))
	box(Vector3(absf(toward.x) * 1.4 + 0.1, 0.1, absf(toward.z) * 1.4 + 0.1), metal, pos + toward * 0.7 + Vector3(0, 5.0, 0))
	var glow := mat(Color("#fff2b0"))
	glow.emission_enabled = true
	glow.emission = Color("#ffd867")
	box(Vector3(0.45, 0.14, 0.45), glow, pos + toward * 1.4 + Vector3(0, 4.93, 0))
	collider(Vector3(0.25, 3, 0.25), pos + Vector3(0, 1.5, 0))


func _gapura(pos: Vector3, turn: float, title: String) -> void:
	var b := Basis(Vector3.UP, turn)
	var red := tex("brick", Color(1.0, 0.6, 0.5), 0.9)
	for s in [-5.6, 5.6]:
		var at: Vector3 = pos + b.x * s
		collider(Vector3(1.0, 6, 1.0), at + Vector3(0, 3, 0))
		for k in 4:
			box(Vector3(1.3 - k * 0.18, 1.45, 1.3 - k * 0.18), red, at + Vector3(0, 0.72 + k * 1.4, 0))
		ball(0.35, mat(Color("#e6b422"), 0.2, 0.9), at + Vector3(0, 6.1, 0))
	for y in [4.7, 5.7]:
		box(Vector3(11.2, 0.18, 0.18), mat(Color("#c62828")), pos + Vector3(0, y, 0), Vector3(0, turn, 0))
	for side in [0.0, PI]:
		sign_board(title, pos + Vector3(0, 5.2, 0), turn + side, 8.0, Color("#d32f2f"))


func _billboard(pos: Vector3, turn: float, title: String, color: Color) -> void:
	var b := Basis(Vector3.UP, turn)
	for s in [-1.8, 1.8]:
		cyl(0.12, 0.12, 6, mat(Color("#4a4f56"), 0.4, 0.6), pos + b.x * s + Vector3(0, 3, 0))
	box(Vector3(6.4, 3, 0.2), mat(color, 0.4), pos + Vector3(0, 7, 0), Vector3(0, turn, 0))
	sign_board(title, pos + b.z * 0.15 + Vector3(0, 7, 0), turn, 6.0, color)


func _street_life() -> void:
	for c in centers():
		var kind := kind_at(c)
		for i in [-9.0, 9.0]:
			if kind not in ["masjid", "monas"]:
				_palm(c + Vector3(i, 0, 14.0))
			_lamp(c + Vector3(14.3, 0, i), Vector3(1, 0, 0))
		for i in ([-12.0, 12.0] if kind == "mall" else [-12.0, 0.0, 12.0]):
			_pole(c + Vector3(-14.4, 0, i))
		# Kabel listrik semrawut khas kampung.
		for k in 4:
			box(Vector3(0.025, 0.025, 30), mat(Color("#141414")), c + Vector3(-14.9 + k * 0.33, 7.2 - (k % 2) * 0.4, 0), Vector3(0.0, rng.randf_range(-0.012, 0.012), 0))
	_gapura(Vector3(0, 0, -20), 0.0, "SELAMAT DATANG")
	_gapura(Vector3(-20, 0, 40), PI / 2, "KAMPUNG ROJALI")
	_gapura(Vector3(0, 0, 60), 0.0, "DIRGAHAYU INDONESIA")
	_billboard(Vector3(12, CURB, -13.5), 0.0, "KOPI NUSANTARA", Color("#6d4c41"))
	_billboard(Vector3(-52, CURB, 13), PI / 2, "ES TEH SEGAR", Color("#00897b"))
	_billboard(Vector3(52, CURB, -13), -PI / 2, "AYO NAIK OJEK", Color("#ef6c00"))
	_billboard(Vector3(-92, CURB, -53), PI / 2, "BUS NUSANTARA", Color("#1565c0"))
	_billboard(Vector3(92, CURB, 53), -PI / 2, "JURUSAN ANTAR KOTA", Color("#2e7d32"))
	# Halte bus di tepi jalan utama (nuansa BUSSID)
	for p in [Vector3(14.5, CURB, -60), Vector3(-54.5, CURB, 20), Vector3(54.5, CURB, -100), Vector3(-14.5, CURB, 100),
			Vector3(134.5, CURB, -20), Vector3(-134.5, CURB, 140), Vector3(94.5, CURB, 180), Vector3(-174.5, CURB, -140)]:
		_bus_stop(p, PI / 2 if p.x > 0 else -PI / 2)
	_gapura(Vector3(0, 0, -140), 0.0, "RUTE ANTAR KOTA")
	_gapura(Vector3(120, 0, 100), PI / 2, "TERMINAL JAYA")


## Latar di luar area main: rumah, pepohonan, sungai, gunung, dan pagar tak terlihat.
func _edges() -> void:
	for i in range(-30, 31):
		for side in [-1.0, 1.0]:
			_house(Vector3(i * 14.0, 0, side * (HALF + 13.0)), 0.0 if side < 0 else PI)
			_house(Vector3(side * (HALF + 13.0), 0, i * 14.0), PI / 2 if side < 0 else -PI / 2)
			if i % 2 == 0:
				_tree(Vector3(i * 14.0 + 7, 0, side * (HALF + 21.0)))
				_tree(Vector3(side * (HALF + 21.0), 0, i * 14.0 + 7))
	box(Vector3(1400, 0.05, 18), mat(Color("#4f7f86"), 0.03, 0.6), Vector3(0, -0.07, -HALF - 42))
	var rock := mat(Color("#5d8578"), 1.0)
	rock.disable_fog = true
	for m in [[-260, -300, 110, 90], [-80, -320, 130, 110], [120, -340, 150, 125], [300, -260, 100, 75], [340, 160, 110, 70], [-320, 140, 120, 80]]:
		cyl(m[2] * 0.08, m[2], m[3], rock, Vector3(m[0] * 1.6, m[3] / 2.0 - 1, m[1] * 1.6), Vector3.ZERO, 24)
	for side in [-1, 1]:
		collider(Vector3(HALF * 2 + 20, 8, 1), Vector3(0, 4, side * (HALF + 7)))
		collider(Vector3(1, 8, HALF * 2 + 20), Vector3(side * (HALF + 7), 4, 0))


# ---------------------------------------------------------------- kendaraan (dibuat per unit)

func _part(parent: Node3D, mesh: Mesh, material: Material, pos: Vector3, rot := Vector3.ZERO) -> void:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = material
	node.position = pos
	node.rotation = rot
	parent.add_child(node)


func _box_mesh(size: Vector3) -> BoxMesh:
	var m := BoxMesh.new()
	m.size = size
	return m


func _wheel(parent: Node3D, pos: Vector3, radius: float) -> void:
	for data in [[radius, 0.28, mat(Color("#101012"), 0.9)], [radius * 0.55, 0.31, mat(Color("#c9ced4"), 0.25, 0.9)]]:
		var m := CylinderMesh.new()
		m.top_radius = data[0]
		m.bottom_radius = data[0]
		m.height = data[1]
		m.radial_segments = 16
		m.rings = 1
		_part(parent, m, data[2], pos, Vector3(0, 0, PI / 2))


## kind: "sedan", "angkot", "bus", atau "truk".
func car_model(color: Color, kind := "sedan") -> Node3D:
	var car := Node3D.new()
	var paint := mat(color, 0.16, 0.5)
	var glass := mat(Color("#101c28"), 0.05, 0.8)
	if kind == "bus":
		var bus_path := "res://models/coach_tour_bus.glb" if ResourceLoader.exists("res://models/coach_tour_bus.glb") else ("res://models/bus.glb" if ResourceLoader.exists("res://models/bus.glb") else "")
		if bus_path != "":
			var model: Node3D = load(bus_path).instantiate()
			if bus_path.ends_with("coach_tour_bus.glb"):
				model.scale = Vector3.ONE * 5.8
				model.position.y = 1.93
			else:
				model.scale = Vector3.ONE * 1.05
			car.add_child(model)
			return car
		# fallback prosedural
		_extrude([Vector2(-5.2, 0.45), Vector2(5.2, 0.45), Vector2(5.3, 1.0), Vector2(4.8, 1.2), Vector2(-5.2, 1.2)], 2.5, paint, car)
		_extrude([Vector2(-5.1, 1.2), Vector2(4.8, 1.2), Vector2(4.2, 2.7), Vector2(-5.1, 2.7)], 2.4, glass, car)
		_part(car, _box_mesh(Vector3(2.55, 0.18, 9.8)), paint, Vector3(0, 2.78, -0.1))
		for z in [-4.2, -2.8, -1.4, 0.0, 1.4, 2.8]:
			_part(car, _box_mesh(Vector3(2.45, 1.2, 0.12)), paint, Vector3(0, 1.95, z))
		_part(car, _box_mesh(Vector3(0.08, 1.6, 1.1)), mat(Color("#cfd8dc"), 0.2, 0.6), Vector3(1.28, 1.25, 3.2))
		_part(car, _box_mesh(Vector3(2.6, 0.35, 10.4)), mat(Color("#ffd54f"), 0.4), Vector3(0, 1.05, 0))
		_part(car, _box_mesh(Vector3(2.62, 0.12, 10.5)), mat(Color("#ffffff"), 0.5), Vector3(0, 0.78, 0))
		var head := mat(Color("#fffbe0"))
		head.emission_enabled = true
		head.emission = Color("#fff3b0")
		var tail := mat(Color("#ff2020"))
		tail.emission_enabled = true
		tail.emission = Color("#aa0000")
		for x in [-0.85, 0.85]:
			_part(car, _box_mesh(Vector3(0.55, 0.28, 0.08)), head, Vector3(x, 0.82, 5.25))
			_part(car, _box_mesh(Vector3(0.55, 0.22, 0.08)), tail, Vector3(x, 1.0, -5.22))
			_part(car, _box_mesh(Vector3(0.25, 0.18, 0.08)), mat(Color("#ff9800")), Vector3(x, 1.35, 5.2))
		for x in [-1.45, 1.45]:
			_part(car, _box_mesh(Vector3(0.35, 0.08, 0.25)), paint, Vector3(x, 1.9, 4.0))
		for x in [-1.05, 1.05]:
			for z in [-3.2, 3.2]:
				_wheel(car, Vector3(x, 0.42, z), 0.46)
		return car
	if kind == "truk":
		if ResourceLoader.exists("res://models/box_truck.glb"):
			var model: Node3D = load("res://models/box_truck.glb").instantiate()
			model.scale = Vector3.ONE * 1.1
			car.add_child(model)
			return car
		# fallback prosedural
		_extrude([Vector2(2.0, 0.45), Vector2(4.4, 0.45), Vector2(4.5, 1.0), Vector2(4.1, 1.2), Vector2(2.0, 1.2)], 2.2, paint, car)
		_extrude([Vector2(2.1, 1.2), Vector2(4.1, 1.2), Vector2(3.5, 2.2), Vector2(2.1, 2.2)], 2.1, glass, car)
		_part(car, _box_mesh(Vector3(2.5, 0.2, 6.2)), mat(Color("#7a4a2a"), 0.6), Vector3(0, 0.75, -1.2))
		for x in [-1.2, 1.2]:
			_part(car, _box_mesh(Vector3(0.1, 1.2, 6.2)), mat(Color("#8d5a36"), 0.7), Vector3(x, 1.45, -1.2))
		_part(car, _box_mesh(Vector3(2.5, 1.2, 0.1)), mat(Color("#8d5a36"), 0.7), Vector3(0, 1.45, -4.25))
		_part(car, _box_mesh(Vector3(2.5, 0.9, 0.1)), mat(Color("#8d5a36"), 0.7), Vector3(0, 1.3, 1.85))
		var head := mat(Color("#fffbe0"))
		head.emission_enabled = true
		head.emission = Color("#fff3b0")
		var tail := mat(Color("#ff2020"))
		tail.emission_enabled = true
		tail.emission = Color("#aa0000")
		for x in [-0.75, 0.75]:
			_part(car, _box_mesh(Vector3(0.45, 0.2, 0.08)), head, Vector3(x, 0.85, 4.52))
			_part(car, _box_mesh(Vector3(0.45, 0.14, 0.08)), tail, Vector3(x, 0.9, -4.28))
		for x in [-1.0, 1.0]:
			for z in [-2.6, 3.1]:
				_wheel(car, Vector3(x, 0.42, z), 0.46)
		return car
	var sedan := kind == "sedan"
	if sedan:
		_extrude([Vector2(-2.2, 0.4), Vector2(-1.9, 0.3), Vector2(2.0, 0.3), Vector2(2.26, 0.55), Vector2(2.15, 0.72), Vector2(1.6, 0.86),
			Vector2(0.8, 0.98), Vector2(-1.5, 1.02), Vector2(-2.22, 0.92)], 2.0, paint, car)
		_extrude([Vector2(-1.55, 1.0), Vector2(0.85, 0.96), Vector2(0.25, 1.4), Vector2(-0.1, 1.48), Vector2(-0.85, 1.46)], 1.72, glass, car)
		_part(car, _box_mesh(Vector3(1.64, 0.08, 0.85)), paint, Vector3(0, 1.49, -0.45))
		_part(car, _box_mesh(Vector3(1.75, 0.07, 0.3)), paint, Vector3(0, 1.1, -2.08))
	else:
		_extrude([Vector2(-2.0, 0.4), Vector2(2.0, 0.4), Vector2(2.1, 0.95), Vector2(1.7, 1.2), Vector2(-2.0, 1.2)], 1.9, paint, car)
		_extrude([Vector2(-1.95, 1.2), Vector2(1.68, 1.2), Vector2(1.15, 1.85), Vector2(-1.95, 1.85)], 1.82, glass, car)
		_part(car, _box_mesh(Vector3(1.95, 0.14, 3.25)), paint, Vector3(0, 1.92, -0.4))
		for z in [-1.9, -0.7, 0.5]:
			_part(car, _box_mesh(Vector3(1.9, 0.66, 0.12)), paint, Vector3(0, 1.52, z))
		_part(car, _box_mesh(Vector3(0.7, 0.18, 0.35)), mat(Color("#ffeb3b")), Vector3(0, 2.08, 0.7))
	for x in [-0.95, 0.95]:
		for z in [-1.4, 1.42]:
			_wheel(car, Vector3(x, 0.42, z), 0.42)
	var head := mat(Color("#fffbe0"))
	head.emission_enabled = true
	head.emission = Color("#fff3b0")
	var tail := mat(Color("#ff2020"))
	tail.emission_enabled = true
	tail.emission = Color("#aa0000")
	for x in [-0.65, 0.65]:
		_part(car, _box_mesh(Vector3(0.45, 0.14, 0.08)), head, Vector3(x, 0.66, 2.2 if sedan else 2.07))
		_part(car, _box_mesh(Vector3(0.45, 0.14, 0.08)), tail, Vector3(x, 0.78, -2.21 if sedan else -2.01))
	_part(car, _box_mesh(Vector3(0.6, 0.18, 0.05)), mat(Color("#111111")), Vector3(0, 0.45, -2.23 if sedan else -2.03))
	return car


func _extrude(profile: Array, width: float, material: Material, parent: Node3D) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var points := PackedVector2Array(profile)
	var indices := Geometry2D.triangulate_polygon(points)
	var at := func(p: Vector2, x: float) -> Vector3: return Vector3(x, p.y, p.x)
	var tri := func(a: Vector3, b: Vector3, c: Vector3, outward: Vector3) -> void:
		# Godot: sisi depan searah jarum jam, jadi normal = (c-a) x (b-a).
		if (c - a).cross(b - a).dot(outward) < 0:
			var swap := b
			b = c
			c = swap
		for v in [a, b, c]:
			st.set_normal(outward)
			st.add_vertex(v)
	var half := width / 2
	for side in [-1.0, 1.0]:
		for i in range(0, indices.size(), 3):
			tri.call(at.call(points[indices[i]], side * half), at.call(points[indices[i + 1]], side * half),
				at.call(points[indices[i + 2]], side * half), Vector3(side, 0, 0))
	var clockwise := Geometry2D.is_polygon_clockwise(points)
	for i in points.size():
		var p := points[i]
		var q := points[(i + 1) % points.size()]
		var edge := (q - p).normalized()
		var out := Vector2(-edge.y, edge.x) if clockwise else Vector2(edge.y, -edge.x)
		var normal := Vector3(0, out.y, out.x)
		tri.call(at.call(p, -half), at.call(q, -half), at.call(q, half), normal)
		tri.call(at.call(p, -half), at.call(q, half), at.call(p, half), normal)
	_part(parent, st.commit(), material, Vector3.ZERO)
