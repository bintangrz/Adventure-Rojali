class_name World
extends Node3D

## Dunia terbuka 3D Nusantara: terrain, laut, 5 distrik, dekorasi, dan objek interaktif.

const WORLD_SIZE := 512.0
const GRID := 128
const WATER_LEVEL := 0.0

var districts: Array[Dictionary] = []
var world_interactables: Array[Dictionary] = []


static func height(x: float, z: float) -> float:
	var d := Vector2(x, z).length()
	var island := clampf(1.0 - d / 235.0, 0.0, 1.0)
	var base := island * 14.0 - 2.0
	var hills := (
		sin(x * 0.022) * cos(z * 0.019) * 4.0
		+ sin(x * 0.055 + 1.1) * sin(z * 0.048 - 0.6) * 1.4
	) * island
	var bromo := pow(maxf(0.0, 1.0 - Vector2(x - 125.0, z - 115.0).length() / 78.0), 2.0) * 30.0
	var h := base + hills + bromo

	var vb := clampf(1.0 - Vector2(x, z).length() / 46.0, 0.0, 1.0)
	h = lerpf(h, 6.0, vb * vb)

	var jb := clampf(1.0 - Vector2(x + 110.0, z + 105.0).length() / 40.0, 0.0, 1.0)
	h = lerpf(h, 8.0, jb * jb)

	var bb := clampf(1.0 - Vector2(x - 105.0, z + 105.0).length() / 36.0, 0.0, 1.0)
	h = lerpf(h, 10.0, bb * bb)

	var bab := clampf(1.0 - Vector2(x + 125.0, z - 120.0).length() / 44.0, 0.0, 1.0)
	h = lerpf(h, 1.6, bab * bab)

	var brb := clampf(1.0 - Vector2(x - 125.0, z - 115.0).length() / 20.0, 0.0, 1.0)
	h = lerpf(h, 34.0, brb * brb)
	return h


static func biome_color(x: float, y: float, z: float, slope_y: float = 1.0) -> Color:
	var n := sin(x * 0.13) * cos(z * 0.11)
	var c: Color
	if y < 0.9:
		c = Color(0.96, 0.82, 0.48)
	elif y < 2.2:
		c = Color(0.28, 0.70, 0.24).lerp(Color(0.96, 0.82, 0.48), clampf((y - 0.9) / 1.3, 0.0, 1.0))
	elif y > 30.0:
		c = Color(0.82, 0.78, 0.74)
	elif y > 22.0:
		c = Color(0.56, 0.50, 0.44)
	elif y > 15.0:
		c = Color(0.20, 0.58, 0.20) + Color(n * 0.04, n * 0.05, 0.0)
	else:
		c = Color(0.28, 0.72, 0.24) + Color(n * 0.04, n * 0.05, 0.0)
	# Tebing curam berbatu (kesan Crash Bandicoot)
	if slope_y < 0.84:
		var rock := Color(0.66, 0.56, 0.42)
		c = c.lerp(rock, clampf((0.84 - slope_y) / 0.30, 0.0, 1.0))
	return c


func _ready() -> void:
	_setup_districts()
	_build_terrain()
	_build_water()
	_build_clouds()
	_build_scenery()
	_setup_interactables()


func _setup_districts() -> void:
	districts = [
		{"name": "Desa Rojali", "pos": Vector3(0, 6, 0), "color": Color(0.95, 0.58, 0.20)},
		{"name": "Monas Jakarta", "pos": Vector3(-110, 8, -105), "color": Color(0.22, 0.58, 0.95)},
		{"name": "Candi Borobudur", "pos": Vector3(105, 10, -105), "color": Color(0.75, 0.65, 0.45)},
		{"name": "Gunung Bromo", "pos": Vector3(125, 34, 115), "color": Color(0.92, 0.35, 0.20)},
		{"name": "Pantai Bali", "pos": Vector3(-125, 1.6, 120), "color": Color(0.18, 0.80, 0.85)},
	]


func _build_terrain() -> void:
	var step := WORLD_SIZE / float(GRID)
	var half := WORLD_SIZE * 0.5
	var stride := GRID + 1
	var positions := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var uvs := PackedVector2Array()
	var indices := PackedInt32Array()
	var faces := PackedVector3Array()

	for gz in range(stride):
		for gx in range(stride):
			var x := -half + float(gx) * step
			var z := -half + float(gz) * step
			var y := height(x, z)
			var n := Vector3(
				height(x - step, z) - height(x + step, z),
				2.0 * step,
				height(x, z - step) - height(x, z + step)
			).normalized()
			positions.append(Vector3(x, y, z))
			normals.append(n)
			colors.append(biome_color(x, y, z, n.y))
			uvs.append(Vector2(float(gx) / float(GRID), float(gz) / float(GRID)))

	for gz in range(GRID):
		for gx in range(GRID):
			var a := gz * stride + gx
			var b := a + 1
			var c := a + stride
			var d := c + 1
			indices.append_array([a, b, c, b, d, c])
			faces.append(positions[a])
			faces.append(positions[b])
			faces.append(positions[c])
			faces.append(positions[b])
			faces.append(positions[d])
			faces.append(positions[c])

	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = positions
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = indices

	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var mat := TextureFactory.material(Color.WHITE, "detail", 56.0, 0.92)
	mat.vertex_color_use_as_albedo = true
	mesh.surface_set_material(0, mat)

	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	add_child(mi)

	var body := StaticBody3D.new()
	body.name = "TerrainBody"
	body.set_meta("terrain", true)
	var cs := CollisionShape3D.new()
	var shape := ConcavePolygonShape3D.new()
	shape.set_faces(faces)
	cs.shape = shape
	body.add_child(cs)
	add_child(body)


func _build_water() -> void:
	var plane := PlaneMesh.new()
	plane.size = Vector2(WORLD_SIZE + 160.0, WORLD_SIZE + 160.0)
	plane.subdivide_width = 48
	plane.subdivide_depth = 48
	var mi := MeshInstance3D.new()
	mi.mesh = plane
	mi.position = Vector3(0, WATER_LEVEL - 0.05, 0)

	var shader := Shader.new()
	shader.code = """
	shader_type spatial;
	render_mode blend_mix, depth_draw_opaque, cull_back;
	uniform vec3 shallow : source_color = vec3(0.16, 0.80, 0.88);
	uniform vec3 deep : source_color = vec3(0.03, 0.42, 0.78);
	varying vec3 wpos;

	void vertex() {
		vec4 wp = MODEL_MATRIX * vec4(VERTEX, 1.0);
		wpos = wp.xyz;
		VERTEX.y += sin(wp.x * 0.20 + TIME * 1.7) * 0.12
			+ cos(wp.z * 0.17 - TIME * 1.3) * 0.12;
	}

	void fragment() {
		float w1 = sin(wpos.x * 0.35 + TIME * 2.1);
		float w2 = cos(wpos.z * 0.31 - TIME * 1.7);
		float wave = w1 * w2;
		vec3 col = mix(deep, shallow, clamp(0.55 + wave * 0.35, 0.0, 1.0));
		float foam = smoothstep(0.72, 0.98, wave);
		float d = length(wpos.xz);
		float coast = smoothstep(205.0, 226.0, d) * (1.0 - smoothstep(232.0, 248.0, d));
		col = mix(col, vec3(0.96, 0.99, 1.0), clamp(foam * 0.28 + coast * 0.55, 0.0, 0.7));
		ALBEDO = col;
		ROUGHNESS = 0.16;
		METALLIC = 0.06;
		ALPHA = 0.90;
	}
	"""
	var mat := ShaderMaterial.new()
	mat.shader = shader
	mi.material_override = mat
	add_child(mi)


func _build_clouds() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7788
	var cloud_root := Node3D.new()
	cloud_root.name = "Clouds"
	add_child(cloud_root)
	for i in range(26):
		var cluster := Node3D.new()
		var cx := rng.randf_range(-320.0, 320.0)
		var cz := rng.randf_range(-320.0, 320.0)
		var cy := rng.randf_range(85.0, 125.0)
		cluster.position = Vector3(cx, cy, cz)
		var mat := TextureFactory.material(Color(1.0, 0.99, 0.96), "plaster", 1.0, 1.0)
		for j in range(4):
			var m := SphereMesh.new()
			m.radius = rng.randf_range(7.0, 13.0)
			m.height = m.radius * 2.0
			m.radial_segments = 10
			m.rings = 6
			var puff := MeshInstance3D.new()
			puff.mesh = m
			puff.position = Vector3(rng.randf_range(-14.0, 14.0), rng.randf_range(-2.0, 3.0), rng.randf_range(-8.0, 8.0))
			puff.scale = Vector3(1.3, 0.62, 1.0)
			puff.material_override = mat
			cluster.add_child(puff)
		cloud_root.add_child(cluster)


func _place(type: String, x: float, z: float, rot: float = 0.0, y_offset: float = 0.0) -> Node3D:
	var p := PropFactory.make(type)
	p.position = Vector3(x, height(x, z) + y_offset, z)
	p.rotation.y = rot
	add_child(p)
	return p


func _build_scenery() -> void:
	# Bangunan & landmark utama
	_place("house_jawa", -6, 2, deg_to_rad(180))
	_place("house_jawa", -28, 14, deg_to_rad(15))
	_place("house_jawa", 28, -6, deg_to_rad(-20))
	_place("house_jawa", -10, -32, deg_to_rad(165))
	_place("warung", -18, -10, deg_to_rad(25))
	_place("campfire", 0, -16)
	_place("sign", 8, 22, deg_to_rad(-15))

	_place("monas", -110, -105)
	_place("house_modern", -128, -122, deg_to_rad(20))
	_place("house_modern", -92, -124, deg_to_rad(-15))
	_place("city_building", -134, -88, deg_to_rad(10))
	_place("city_building", -86, -86, deg_to_rad(-12))
	_place("city_building", -136, -118, deg_to_rad(5))

	_place("candi", 105, -105)

	# Pohon, batu, semak, dan bunga tersebar (deterministik)
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261222
	for i in range(280):
		var x := rng.randf_range(-215.0, 215.0)
		var z := rng.randf_range(-215.0, 215.0)
		var y := height(x, z)
		if y < 1.5 or y > 26.0:
			continue
		if _near_district(Vector2(x, z), 42.0):
			continue
		var r := rng.randf()
		if r < 0.50:
			_place("tree", x, z, rng.randf_range(0.0, TAU), -0.2)
		elif r < 0.70:
			_place("rock", x, z, rng.randf_range(0.0, TAU), -0.2)
		elif r < 0.88:
			_place("bush", x, z, rng.randf_range(0.0, TAU), -0.1)
		else:
			_place("flowerbed", x, z, rng.randf_range(0.0, TAU), -0.1)

	# Pohon kelapa & gazebo di Pantai Bali
	for i in range(16):
		var a := float(i) * TAU / 16.0
		var px := -125.0 + cos(a) * rng.randf_range(24.0, 40.0)
		var pz := 120.0 + sin(a) * rng.randf_range(24.0, 40.0)
		if height(px, pz) > 0.6:
			_place("palm", px, pz, rng.randf_range(0.0, TAU), -0.2)


func _near_district(p: Vector2, radius: float) -> bool:
	for d in districts:
		var dp: Vector3 = d["pos"]
		if p.distance_to(Vector2(dp.x, dp.z)) < radius:
			return true
	return false


func _setup_interactables() -> void:
	world_interactables = [
		{
			"id": "village_bed", "name": "Kasur Desa", "type": "bed",
			"pos": Vector3(-6, height(-6, 12), 12), "rot": 0.0,
			"action": "sleep", "message": "Tidur nyenyak... energi pulih!",
			"effect": {"energi": 45.0, "senang": 5.0},
		},
		{
			"id": "village_stove", "name": "Kompor Ibu", "type": "stove",
			"pos": Vector3(7, height(7, 10), 10), "rot": 0.0,
			"action": "eat", "message": "Makan nasi goreng hangat. Nikmat!",
			"effect": {"lapar": 45.0, "senang": 8.0},
		},
		{
			"id": "village_well", "name": "Sumur Desa", "type": "well",
			"pos": Vector3(0, height(0, -8), -8), "rot": 0.0,
			"action": "bathe", "message": "Mandi air sumur yang seger!",
			"effect": {"kebersihan": 50.0, "energi": 5.0},
		},
		{
			"id": "village_garden", "name": "Taman Bunga", "type": "flowerbed",
			"pos": Vector3(13, height(13, 2), 2), "rot": 0.0,
			"action": "fun", "message": "Merawat bunga bikin hati senang.",
			"effect": {"senang": 25.0},
		},
		{
			"id": "village_warung", "name": "Warung Bu Sari", "type": "warung",
			"pos": Vector3(-18, height(-18, -10), -10), "rot": deg_to_rad(25),
			"action": "work", "message": "Bantu Bu Sari jualan: dapat Rp 250.000!",
			"effect": {"money": 250000, "energi": -8.0, "senang": 5.0},
		},
		{
			"id": "village_pond", "name": "Kolam Ikan", "type": "pond",
			"pos": Vector3(20, height(20, -14), -14), "rot": 0.0,
			"action": "fun", "message": "Memberi makan ikan di kolam.",
			"effect": {"senang": 20.0, "kebersihan": -4.0},
		},
		{
			"id": "jakarta_fountain", "name": "Air Mancur Monas", "type": "fountain",
			"pos": Vector3(-98, height(-98, -94), -94), "rot": 0.0,
			"action": "bathe", "message": "Sejuk sekali di sekitar Monas!",
			"effect": {"kebersihan": 35.0, "senang": 15.0},
		},
		{
			"id": "jakarta_cafe", "name": "Kafe Kota", "type": "warung",
			"pos": Vector3(-124, height(-124, -100), -100), "rot": deg_to_rad(-90),
			"action": "eat", "message": "Makan siang di kafe Jakarta.",
			"effect": {"lapar": 40.0, "senang": 12.0, "money": -25000},
		},
		{
			"id": "borobudur_rest", "name": "Punden Borobudur", "type": "gazebo",
			"pos": Vector3(90, height(90, -92), -92), "rot": 0.0,
			"action": "fun", "message": "Semeditation di candi kuno, pikiran tenang.",
			"effect": {"senang": 30.0, "energi": 20.0},
		},
		{
			"id": "bromo_crater", "name": "Kawah Bromo", "type": "volcano_crater",
			"pos": Vector3(125, height(125, 115), 115), "rot": 0.0,
			"action": "fun", "message": "Pemandangan kawah yang menakjubkan!",
			"effect": {"senang": 35.0, "energi": -10.0},
		},
		{
			"id": "bromo_post", "name": "Pos Pendakian", "type": "gazebo",
			"pos": Vector3(104, height(104, 100), 100), "rot": deg_to_rad(35),
			"action": "sleep", "message": "Istirahat di pos pendakian Bromo.",
			"effect": {"energi": 35.0},
		},
		{
			"id": "bali_gazebo", "name": "Gazebo Pantai", "type": "gazebo",
			"pos": Vector3(-118, height(-118, 110), 110), "rot": 0.0,
			"action": "fun", "message": "Angin laut Bali bikin rileks.",
			"effect": {"senang": 30.0, "energi": 10.0},
		},
		{
			"id": "bali_coconut", "name": "Kelapa Segar", "type": "palm",
			"pos": Vector3(-136, height(-136, 126), 126), "rot": 0.0,
			"action": "eat", "message": "Minum air kelapa segar!",
			"effect": {"lapar": 25.0, "kebersihan": 10.0, "senang": 10.0},
		},
	]
