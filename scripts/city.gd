extends Node3D
## Kota: jalan, trotoar, gedung berjendela, taman, Monas, warung, lampu, dan palem.

const BUILDING_SHADER := """
shader_type spatial;
uniform vec3 wall : source_color;
varying vec3 p;
varying vec3 n;
void vertex() {
	p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	n = (MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz;
}
void fragment() {
	float u = abs(n.x) > 0.5 ? p.z : p.x;
	vec2 cell = fract(vec2(u / 2.2, p.y / 3.0));
	bool side = abs(n.y) < 0.5;
	bool glass = side && cell.x > 0.14 && cell.x < 0.86 && cell.y > 0.28 && cell.y < 0.82;
	bool frame = glass && (abs(cell.x - 0.5) < 0.025);
	ALBEDO = glass && !frame ? vec3(0.07, 0.13, 0.22) : wall * (p.y < 0.6 ? 0.55 : 1.0);
	ROUGHNESS = glass ? 0.08 : 0.85;
	METALLIC = glass && !frame ? 0.65 : 0.0;
}
"""

var rng := RandomNumberGenerator.new()
var cache := {}
var building_shader := Shader.new()


func _ready() -> void:
	rng.seed = 2026
	building_shader.code = BUILDING_SHADER
	_sky()
	_ground()
	for bx in range(-2, 2):
		for bz in range(-2, 2):
			_block(Vector3(bx * 40 + 20, 0, bz * 40 + 20), bx, bz)
	_edges()


func _sky() -> void:
	var sky_material := ProceduralSkyMaterial.new()
	sky_material.sky_top_color = Color("#2f6fd0")
	sky_material.sky_horizon_color = Color("#bcdcf5")
	sky_material.ground_horizon_color = Color("#bcdcf5")
	var sky := Sky.new()
	sky.sky_material = sky_material
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.ambient_light_energy = 0.45
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.fog_enabled = true
	env.fog_light_color = Color("#bcdcf5")
	env.fog_density = 0.003
	env.fog_sky_affect = 0.0
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42, -38, 0)
	sun.light_color = Color("#fff0d6")
	sun.light_energy = 0.85
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 70
	add_child(sun)


func mat(color: Color, roughness := 0.85, metallic := 0.0) -> StandardMaterial3D:
	var key := "%s %.2f %.2f" % [color.to_html(), roughness, metallic]
	if not cache.has(key):
		var m := StandardMaterial3D.new()
		m.albedo_color = color
		m.roughness = roughness
		m.metallic = metallic
		cache[key] = m
	return cache[key]


## Tekstur ubin atau aspal yang dibuat lewat kode.
func _paving(base: Color, tile: int, grout: float, noise: float, scale: float, roughness: float) -> StandardMaterial3D:
	var image := Image.create(128, 128, true, Image.FORMAT_RGB8)
	for x in 128:
		for y in 128:
			var shade := rng.randf_range(-noise, noise)
			if tile > 0:
				var row := int(y / float(tile))
				var shifted := (x + (tile if row % 2 else 0)) % 128
				shade += float((int(shifted / float(tile * 2)) * 7 + row * 3) % 5) * 0.025 - 0.05
				if y % tile < 2 or shifted % (tile * 2) < 2:
					shade -= grout
			image.set_pixel(x, y, Color(base.r + shade, base.g + shade, base.b + shade))
	image.generate_mipmaps()
	var m := StandardMaterial3D.new()
	m.albedo_texture = ImageTexture.create_from_image(image)
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_scale = Vector3.ONE * scale
	m.roughness = roughness
	return m


func mesh_at(mesh: Mesh, material: Material, pos: Vector3, parent: Node = null) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = material
	node.position = pos
	(parent if parent else self).add_child(node)
	return node


func box(size: Vector3, material: Material, pos: Vector3, parent: Node = null) -> MeshInstance3D:
	var m := BoxMesh.new()
	m.size = size
	return mesh_at(m, material, pos, parent)


func cyl(top: float, bottom: float, height: float, material: Material, pos: Vector3, parent: Node = null) -> MeshInstance3D:
	var m := CylinderMesh.new()
	m.top_radius = top
	m.bottom_radius = bottom
	m.height = height
	m.radial_segments = 12
	m.rings = 1
	return mesh_at(m, material, pos, parent)


func collider(size: Vector3, pos: Vector3) -> void:
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = size
	shape.shape = b
	body.add_child(shape)
	body.position = pos
	add_child(body)


func solid(size: Vector3, material: Material, pos: Vector3) -> MeshInstance3D:
	collider(size, pos)
	return box(size, material, pos)


func text(content: String, pos: Vector3, size := 96) -> void:
	var label := Label3D.new()
	label.text = content
	label.font_size = size
	label.outline_size = 24
	label.pixel_size = 0.008
	label.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	label.position = pos
	add_child(label)


func _ground() -> void:
	var asphalt := _paving(Color(0.2, 0.21, 0.23), 0, 0.0, 0.035, 0.25, 0.45)
	box(Vector3(220, 1, 220), asphalt, Vector3(0, -0.5, 0))
	collider(Vector3(220, 1, 220), Vector3(0, -0.5, 0))
	var white := mat(Color(0.85, 0.85, 0.82))
	for road in [-80, -40, 0, 40, 80]:
		for i in range(-19, 20):
			var at := i * 4.4
			if absf(fposmod(at + 20, 40) - 20) < 6:
				continue
			box(Vector3(0.18, 0.02, 2.2), white, Vector3(road, 0.01, at))
			box(Vector3(2.2, 0.02, 0.18), white, Vector3(at, 0.01, road))


func _block(center: Vector3, bx: int, bz: int) -> void:
	var sidewalk := _cached_paving("sidewalk", Color(0.4, 0.33, 0.29), 16, 0.5)
	# Trotoar rendah, tanpa collider terpisah agar motor bisa melewatinya.
	box(Vector3(30, 0.16, 30), sidewalk, center + Vector3(0, 0.08, 0))
	for i in range(-1, 2):
		_palm(center + Vector3(i * 9.0, 0, 14.2))
		_palm(center + Vector3(i * 9.0, 0, -14.2))
		_lamp(center + Vector3(14.4, 0, i * 9.0 + 4.0))
		_lamp(center + Vector3(-14.4, 0, i * 9.0 - 4.0))
	if bx == -1 and bz == -1:
		_monas(center)
	elif (bx == 0 and bz == -1) or (bx == 1 and bz == 1):
		_park(center)
	elif bx == -1 and bz == 0:
		_market(center)
	else:
		var walls := [Color("#e9e4d8"), Color("#c96f4a"), Color("#7f98ad"), Color("#d8b36a"), Color("#8aa58f"), Color("#b9bec6")]
		for dx in [-6.0, 6.0]:
			for dz in [-6.0, 6.0]:
				var size := Vector3(rng.randf_range(9, 11), float(rng.randi_range(2, 6)) * 3.0, rng.randf_range(9, 11))
				var material := ShaderMaterial.new()
				material.shader = building_shader
				material.set_shader_parameter("wall", walls[rng.randi() % walls.size()])
				var pos := center + Vector3(dx, size.y / 2, dz)
				solid(size, material, pos)
				box(Vector3(size.x + 0.4, 0.35, size.z + 0.4), mat(Color("#5b5f66")), pos + Vector3(0, size.y / 2, 0))


func _cached_paving(key: String, base: Color, tile: int, scale: float) -> StandardMaterial3D:
	if not cache.has(key):
		cache[key] = _paving(base, tile, 0.14, 0.04, scale, 0.35)
	return cache[key]


func _palm(pos: Vector3) -> void:
	var trunk := mat(Color("#7a5c3e"))
	var leaf := mat(Color("#2f8a34"), 0.6)
	var height := rng.randf_range(5.0, 6.5)
	cyl(0.14, 0.24, height, trunk, pos + Vector3(0, height / 2, 0))
	collider(Vector3(0.4, 3, 0.4), pos + Vector3(0, 1.5, 0))
	for i in 7:
		var pivot := Node3D.new()
		pivot.position = pos + Vector3(0, height, 0)
		pivot.rotation = Vector3(0, i * TAU / 7, 0)
		add_child(pivot)
		var inner := box(Vector3(0.55, 0.05, 1.5), leaf, Vector3(0, 0.25, 0.7), pivot)
		inner.rotation.x = -0.35
		var outer := box(Vector3(0.35, 0.05, 1.4), leaf, Vector3(0, 0.05, 2.0), pivot)
		outer.rotation.x = 0.45


func _lamp(pos: Vector3) -> void:
	var metal := mat(Color("#22262b"), 0.4, 0.6)
	cyl(0.07, 0.1, 4.0, metal, pos + Vector3(0, 2, 0))
	var glow := mat(Color("#fff2b0"))
	glow.emission_enabled = true
	glow.emission = Color("#ffd867")
	box(Vector3(0.35, 0.45, 0.35), glow, pos + Vector3(0, 4.2, 0))
	box(Vector3(0.55, 0.1, 0.55), metal, pos + Vector3(0, 4.5, 0))
	collider(Vector3(0.25, 3, 0.25), pos + Vector3(0, 1.5, 0))


func _monas(center: Vector3) -> void:
	var white := mat(Color("#ece8dd"), 0.5)
	solid(Vector3(14, 1.2, 14), white, center + Vector3(0, 0.6, 0))
	solid(Vector3(6, 4, 6), white, center + Vector3(0, 3.2, 0))
	cyl(0.9, 1.7, 26, white, center + Vector3(0, 18, 0))
	box(Vector3(4, 0.8, 4), white, center + Vector3(0, 31.4, 0))
	var gold := mat(Color("#ffc21a"), 0.2, 0.9)
	cyl(0.0, 1.5, 4.5, gold, center + Vector3(0, 34, 0))
	text("MONAS", center + Vector3(0, 6.5, 7.2), 160)


func _park(center: Vector3) -> void:
	var grass := mat(Color("#4f9a3c"), 1.0)
	box(Vector3(24, 0.06, 24), grass, center + Vector3(0, 0.18, 0))
	cyl(4, 4, 0.6, mat(Color("#b9b5ab")), center + Vector3(0, 0.45, 0))
	cyl(3.6, 3.6, 0.1, mat(Color("#2b83c6"), 0.05, 0.5), center + Vector3(0, 0.76, 0))
	collider(Vector3(6.5, 1, 6.5), center + Vector3(0, 0.5, 0))
	for p in [Vector3(-8, 0, -8), Vector3(8, 0, -8), Vector3(-8, 0, 8), Vector3(8, 0, 8), Vector3(0, 0, 9)]:
		_palm(center + p)
	# Bendera Merah Putih
	cyl(0.08, 0.08, 9, mat(Color("#cfd3d8"), 0.3, 0.8), center + Vector3(0, 4.5, -9))
	box(Vector3(2.4, 0.8, 0.05), mat(Color("#d50f1f")), center + Vector3(1.25, 8.5, -9))
	box(Vector3(2.4, 0.8, 0.05), mat(Color("#f7f7f7")), center + Vector3(1.25, 7.7, -9))


func _market(center: Vector3) -> void:
	var names := ["Warung Bu Tini", "Bakso Mang Ujang", "Es Teh Jumbo", "Pangkalan Ojek"]
	var colors := [Color("#d35400"), Color("#c0392b"), Color("#1f8a70"), Color("#1e7d32")]
	for i in 4:
		var pos := center + Vector3(-7.0 if i % 2 == 0 else 7.0, 0, -7.0 if i < 2 else 7.0)
		solid(Vector3(5, 1.1, 2.4), mat(Color("#a1662f")), pos + Vector3(0, 0.55, 0))
		for dx in [-2.4, 2.4]:
			box(Vector3(0.14, 3, 0.14), mat(Color("#5d4037")), pos + Vector3(dx, 1.5, -1.1))
		var roof := box(Vector3(5.8, 0.14, 3.4), mat(colors[i]), pos + Vector3(0, 3.05, 0))
		roof.rotation.x = 0.12
		text(names[i], pos + Vector3(0, 3.8, 0))


## Gedung latar di luar area main dan pagar tak terlihat.
func _edges() -> void:
	for i in range(-5, 6):
		for side in [-1, 1]:
			for horizontal in [true, false]:
				var height := float(rng.randi_range(3, 9)) * 3.0
				var material := ShaderMaterial.new()
				material.shader = building_shader
				material.set_shader_parameter("wall", Color.from_hsv(rng.randf(), 0.15, 0.8))
				var pos := Vector3(i * 19.0, height / 2, side * 100.0) if horizontal else Vector3(side * 100.0, height / 2, i * 19.0)
				box(Vector3(15, height, 15), material, pos)
	for side in [-1, 1]:
		collider(Vector3(200, 8, 1), Vector3(0, 4, side * 88))
		collider(Vector3(1, 8, 200), Vector3(side * 88, 4, 0))


## Mobil sport dari profil samping yang ditebalkan.
func car_model(color: Color) -> Node3D:
	var car := Node3D.new()
	var paint := mat(color, 0.18, 0.55)
	var glass := mat(Color("#101c28"), 0.05, 0.8)
	_extrude([Vector2(-2.2, 0.35), Vector2(2.2, 0.35), Vector2(2.25, 0.62), Vector2(1.9, 0.82), Vector2(0.8, 0.98),
		Vector2(-1.5, 1.02), Vector2(-2.2, 0.92)], 2.0, paint, car)
	_extrude([Vector2(-1.45, 1.0), Vector2(0.8, 0.96), Vector2(0.05, 1.46), Vector2(-0.8, 1.48)], 1.7, glass, car)
	box(Vector3(1.6, 0.08, 0.9), paint, Vector3(0, 1.49, -0.4), car)
	var tyre := mat(Color("#0d0d0f"), 0.9)
	var rim := mat(Color("#cfd4da"), 0.25, 0.9)
	for x in [-0.95, 0.95]:
		for z in [-1.4, 1.45]:
			var wheel := cyl(0.42, 0.42, 0.3, tyre, Vector3(x, 0.42, z), car)
			wheel.rotation.z = PI / 2
			var cap := cyl(0.24, 0.24, 0.33, rim, Vector3(x, 0.42, z), car)
			cap.rotation.z = PI / 2
	var head := mat(Color("#fffbe0"))
	head.emission_enabled = true
	head.emission = Color("#fff3b0")
	var tail := mat(Color("#ff2020"))
	tail.emission_enabled = true
	tail.emission = Color("#aa0000")
	for x in [-0.65, 0.65]:
		box(Vector3(0.45, 0.12, 0.06), head, Vector3(x, 0.66, 2.24), car)
		box(Vector3(0.45, 0.12, 0.06), tail, Vector3(x, 0.78, -2.22), car)
	return car


func _extrude(profile: Array, width: float, material: Material, parent: Node) -> void:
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
	mesh_at(st.commit(), material, Vector3.ZERO, parent)
