class_name PropFactory
extends RefCounted

## Pabrik prop prosedural bergaya low-poly cerah (tanpa aset eksternal).
## Dipakai bersama oleh World, Main, dan BuildMode supaya tampilannya konsisten.

static func _mat(color: Color, roughness: float = 0.85, emission: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = roughness
	if emission > 0.0:
		m.emission_enabled = true
		m.emission = color
		m.emission_energy_multiplier = emission
	return m


static func _mesh(
	parent: Node3D,
	shape: Mesh,
	pos: Vector3,
	color: Color,
	rot: Vector3 = Vector3.ZERO,
	scale: Vector3 = Vector3.ONE,
	emission: float = 0.0
) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = shape
	mi.position = pos
	mi.rotation = rot
	mi.scale = scale
	mi.material_override = _mat(color, 0.85, emission)
	parent.add_child(mi)
	return mi


static func _box(parent: Node3D, size: Vector3, pos: Vector3, color: Color, rot: Vector3 = Vector3.ZERO, emission: float = 0.0) -> MeshInstance3D:
	var m := BoxMesh.new()
	m.size = size
	return _mesh(parent, m, pos, color, rot, Vector3.ONE, emission)


static func _cyl(parent: Node3D, top_r: float, bottom_r: float, height: float, pos: Vector3, color: Color, segments: int = 8, emission: float = 0.0) -> MeshInstance3D:
	var m := CylinderMesh.new()
	m.top_radius = top_r
	m.bottom_radius = bottom_r
	m.height = height
	m.radial_segments = segments
	m.rings = 1
	return _mesh(parent, m, pos, color, Vector3.ZERO, Vector3.ONE, emission)


static func _sphere(parent: Node3D, radius: float, pos: Vector3, color: Color, scale: Vector3 = Vector3.ONE, emission: float = 0.0) -> MeshInstance3D:
	var m := SphereMesh.new()
	m.radius = radius
	m.height = radius * 2.0
	m.radial_segments = 8
	m.rings = 5
	return _mesh(parent, m, pos, color, Vector3.ZERO, scale, emission)


static func _collider(parent: Node3D, size: Vector3, offset: Vector3 = Vector3.ZERO) -> void:
	var body := StaticBody3D.new()
	body.position = offset
	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	cs.shape = shape
	body.add_child(cs)
	parent.add_child(body)


static func make(type: String) -> Node3D:
	var root := Node3D.new()
	root.name = "Prop_" + type

	match type:
		"house_jawa":
			_box(root, Vector3(7.0, 3.2, 6.0), Vector3(0, 1.6, 0), Color(0.85, 0.72, 0.52))
			_box(root, Vector3(8.2, 0.35, 7.2), Vector3(0, 3.35, 0), Color(0.55, 0.34, 0.22))
			_box(root, Vector3(8.0, 0.25, 4.3), Vector3(0, 4.35, -1.5), Color(0.76, 0.30, 0.20), Vector3(deg_to_rad(32), 0, 0))
			_box(root, Vector3(8.0, 0.25, 4.3), Vector3(0, 4.35, 1.5), Color(0.76, 0.30, 0.20), Vector3(deg_to_rad(-32), 0, 0))
			_box(root, Vector3(1.3, 2.2, 0.18), Vector3(0, 1.1, 3.05), Color(0.45, 0.27, 0.16))
			_box(root, Vector3(1.2, 1.0, 0.15), Vector3(-2.2, 1.8, 3.05), Color(0.45, 0.72, 0.85))
			_box(root, Vector3(1.2, 1.0, 0.15), Vector3(2.2, 1.8, 3.05), Color(0.45, 0.72, 0.85))
			_box(root, Vector3(8.0, 0.3, 1.8), Vector3(0, 0.15, 3.7), Color(0.78, 0.65, 0.46))
			_collider(root, Vector3(8.0, 4.8, 7.4), Vector3(0, 2.4, 0.3))

		"house_modern":
			_box(root, Vector3(8.0, 4.0, 6.5), Vector3(0, 2.0, 0), Color(0.95, 0.95, 0.92))
			_box(root, Vector3(8.6, 0.4, 7.1), Vector3(0, 4.15, 0), Color(0.25, 0.48, 0.72))
			_box(root, Vector3(3.2, 2.4, 0.15), Vector3(0, 2.0, 3.3), Color(0.45, 0.78, 0.92))
			_box(root, Vector3(1.5, 2.6, 0.15), Vector3(-2.8, 2.1, 3.3), Color(0.30, 0.60, 0.84))
			_box(root, Vector3(1.5, 2.6, 0.15), Vector3(2.8, 2.1, 3.3), Color(0.30, 0.60, 0.84))
			_box(root, Vector3(1.4, 2.5, 0.2), Vector3(0, 1.25, 3.35), Color(0.20, 0.35, 0.48))
			_collider(root, Vector3(8.4, 4.4, 7.0), Vector3(0, 2.2, 0))

		"warung":
			_box(root, Vector3(4.2, 1.0, 2.4), Vector3(0, 0.5, 0), Color(0.82, 0.62, 0.38))
			_box(root, Vector3(4.6, 0.25, 2.8), Vector3(0, 1.05, 0.1), Color(0.95, 0.90, 0.76))
			for i in range(5):
				var c := Color(0.90, 0.25, 0.22) if i % 2 == 0 else Color(0.98, 0.95, 0.85)
				_box(root, Vector3(0.9, 0.12, 3.0), Vector3(-1.8 + i * 0.9, 2.6, 0.1), c, Vector3(deg_to_rad(-12), 0, 0))
			_cyl(root, 0.1, 0.1, 2.6, Vector3(-1.9, 1.3, -1.0), Color(0.55, 0.38, 0.22))
			_cyl(root, 0.1, 0.1, 2.6, Vector3(1.9, 1.3, -1.0), Color(0.55, 0.38, 0.22))
			_collider(root, Vector3(4.6, 2.8, 3.0), Vector3(0, 1.4, 0))

		"bed":
			_box(root, Vector3(2.2, 0.4, 3.0), Vector3(0, 0.2, 0), Color(0.55, 0.35, 0.20))
			_box(root, Vector3(2.0, 0.3, 2.8), Vector3(0, 0.55, 0), Color(0.98, 0.96, 0.92))
			_box(root, Vector3(1.9, 0.12, 1.4), Vector3(0, 0.74, 0.6), Color(0.35, 0.68, 0.88))
			_box(root, Vector3(1.5, 0.2, 0.55), Vector3(0, 0.80, -1.05), Color(1.0, 1.0, 1.0))
			_box(root, Vector3(2.2, 1.0, 0.18), Vector3(0, 0.7, -1.5), Color(0.45, 0.28, 0.16))
			_collider(root, Vector3(2.3, 1.2, 3.1), Vector3(0, 0.6, 0))

		"stove":
			_box(root, Vector3(2.4, 1.0, 1.0), Vector3(0, 0.5, 0), Color(0.90, 0.88, 0.84))
			_box(root, Vector3(2.2, 0.1, 0.9), Vector3(0, 1.05, 0), Color(0.30, 0.32, 0.36))
			_cyl(root, 0.35, 0.30, 0.35, Vector3(-0.5, 1.25, 0), Color(0.35, 0.35, 0.38))
			_cyl(root, 0.25, 0.22, 0.25, Vector3(0.55, 1.20, 0), Color(0.85, 0.45, 0.20))
			_collider(root, Vector3(2.5, 1.5, 1.1), Vector3(0, 0.75, 0))

		"well":
			_cyl(root, 1.0, 1.05, 1.0, Vector3(0, 0.5, 0), Color(0.65, 0.63, 0.60), 10)
			_cyl(root, 0.82, 0.82, 0.08, Vector3(0, 0.98, 0), Color(0.20, 0.55, 0.82), 10)
			_cyl(root, 0.09, 0.09, 2.2, Vector3(-0.9, 1.1, 0), Color(0.48, 0.32, 0.18), 6)
			_cyl(root, 0.09, 0.09, 2.2, Vector3(0.9, 1.1, 0), Color(0.48, 0.32, 0.18), 6)
			_box(root, Vector3(2.5, 0.2, 2.3), Vector3(0, 2.35, 0), Color(0.75, 0.32, 0.22), Vector3(deg_to_rad(18), 0, 0))
			_collider(root, Vector3(2.2, 1.1, 2.2), Vector3(0, 0.55, 0))

		"tree":
			_cyl(root, 0.24, 0.34, 2.8, Vector3(0, 1.4, 0), Color(0.48, 0.32, 0.18), 7)
			_sphere(root, 1.5, Vector3(0, 3.4, 0), Color(0.22, 0.62, 0.28))
			_sphere(root, 1.1, Vector3(0.9, 2.8, 0.4), Color(0.26, 0.68, 0.30))
			_sphere(root, 1.0, Vector3(-0.8, 2.9, -0.4), Color(0.20, 0.58, 0.26))
			_collider(root, Vector3(1.0, 3.0, 1.0), Vector3(0, 1.5, 0))

		"palm":
			for i in range(4):
				var t := float(i)
				_cyl(root, 0.20 - t * 0.025, 0.24 - t * 0.025, 1.5, Vector3(t * 0.22, 0.75 + t * 1.4, 0.0), Color(0.62, 0.45, 0.26), 6)
			for i in range(6):
				var a := i * TAU / 6.0
				var p := Vector3(0.85 + cos(a) * 1.4, 6.2, sin(a) * 1.4)
				_box(root, Vector3(2.4, 0.12, 0.55), p, Color(0.20, 0.70, 0.35), Vector3(0, -a, deg_to_rad(-18)))
			_sphere(root, 0.28, Vector3(0.8, 5.9, 0.25), Color(0.55, 0.38, 0.18))
			_collider(root, Vector3(0.9, 6.0, 0.9), Vector3(0.4, 3.0, 0))

		"bench":
			_box(root, Vector3(2.4, 0.16, 0.7), Vector3(0, 0.55, 0), Color(0.72, 0.48, 0.28))
			_box(root, Vector3(0.18, 0.55, 0.6), Vector3(-0.95, 0.28, 0), Color(0.45, 0.32, 0.20))
			_box(root, Vector3(0.18, 0.55, 0.6), Vector3(0.95, 0.28, 0), Color(0.45, 0.32, 0.20))
			_collider(root, Vector3(2.4, 0.7, 0.8), Vector3(0, 0.35, 0))

		"lamp":
			_cyl(root, 0.08, 0.12, 3.0, Vector3(0, 1.5, 0), Color(0.25, 0.28, 0.32), 6)
			_sphere(root, 0.32, Vector3(0, 3.15, 0), Color(1.0, 0.92, 0.55), Vector3.ONE, 1.4)
			_collider(root, Vector3(0.4, 3.2, 0.4), Vector3(0, 1.6, 0))

		"pond":
			_cyl(root, 2.6, 2.6, 0.25, Vector3(0, 0.12, 0), Color(0.70, 0.68, 0.64), 12)
			_cyl(root, 2.25, 2.25, 0.28, Vector3(0, 0.16, 0), Color(0.24, 0.68, 0.88), 12)
			_sphere(root, 0.35, Vector3(-0.8, 0.35, 0.4), Color(0.95, 0.60, 0.72))
			_collider(root, Vector3(4.4, 0.4, 4.4), Vector3(0, 0.2, 0))

		"flowerbed":
			_box(root, Vector3(3.0, 0.3, 1.6), Vector3(0, 0.15, 0), Color(0.45, 0.32, 0.20))
			var colors := [Color(0.95, 0.30, 0.45), Color(0.98, 0.78, 0.22), Color(0.65, 0.42, 0.92), Color(0.98, 0.55, 0.25)]
			for i in range(8):
				var fx := -1.2 + float(i % 4) * 0.8
				var fz := -0.35 if i < 4 else 0.35
				_cyl(root, 0.04, 0.04, 0.35, Vector3(fx, 0.45, fz), Color(0.22, 0.58, 0.24), 5)
				_sphere(root, 0.16, Vector3(fx, 0.68, fz), colors[i % colors.size()])
			_collider(root, Vector3(3.0, 0.7, 1.6), Vector3(0, 0.35, 0))

		"gazebo":
			_cyl(root, 2.8, 2.8, 0.25, Vector3(0, 0.12, 0), Color(0.75, 0.62, 0.42), 8)
			for i in range(4):
				var a := i * TAU / 4.0 + PI * 0.25
				_cyl(root, 0.11, 0.11, 2.8, Vector3(cos(a) * 2.1, 1.5, sin(a) * 2.1), Color(0.55, 0.36, 0.20), 6)
			_cyl(root, 0.2, 3.1, 1.3, Vector3(0, 3.55, 0), Color(0.85, 0.38, 0.24), 8)
			_collider(root, Vector3(4.6, 1.0, 4.6), Vector3(0, 0.5, 0))

		"fence":
			for i in range(4):
				_box(root, Vector3(0.2, 1.1, 0.2), Vector3(-1.5 + float(i), 0.55, 0), Color(0.82, 0.78, 0.70))
			_box(root, Vector3(3.6, 0.12, 0.12), Vector3(0, 0.85, 0), Color(0.88, 0.84, 0.76))
			_box(root, Vector3(3.6, 0.12, 0.12), Vector3(0, 0.40, 0), Color(0.88, 0.84, 0.76))
			_collider(root, Vector3(3.8, 1.1, 0.3), Vector3(0, 0.55, 0))

		"toilet":
			_box(root, Vector3(0.9, 0.45, 1.1), Vector3(0, 0.25, 0.15), Color(0.98, 0.98, 0.98))
			_box(root, Vector3(0.85, 0.9, 0.3), Vector3(0, 0.7, -0.45), Color(0.94, 0.95, 0.96))
			_cyl(root, 0.42, 0.42, 0.10, Vector3(0, 0.52, 0.18), Color(0.82, 0.93, 0.98), 8)
			_collider(root, Vector3(1.0, 1.2, 1.2), Vector3(0, 0.6, 0))

		"campfire":
			for i in range(7):
				var a := i * TAU / 7.0
				_sphere(root, 0.24, Vector3(cos(a) * 0.85, 0.18, sin(a) * 0.85), Color(0.55, 0.53, 0.50))
			_box(root, Vector3(1.1, 0.18, 0.18), Vector3(0, 0.2, 0), Color(0.45, 0.28, 0.16), Vector3(0, 0.4, 0))
			_box(root, Vector3(1.1, 0.18, 0.18), Vector3(0, 0.2, 0), Color(0.45, 0.28, 0.16), Vector3(0, -0.4, 0))
			_cyl(root, 0.05, 0.38, 0.9, Vector3(0, 0.65, 0), Color(1.0, 0.52, 0.12), 7, 2.0)
			_collider(root, Vector3(1.8, 0.8, 1.8), Vector3(0, 0.4, 0))

		"monas":
			_box(root, Vector3(20, 1.2, 20), Vector3(0, 0.6, 0), Color(0.82, 0.80, 0.76))
			_box(root, Vector3(14, 1.4, 14), Vector3(0, 1.9, 0), Color(0.88, 0.86, 0.82))
			_cyl(root, 1.6, 3.4, 36.0, Vector3(0, 20.4, 0), Color(0.90, 0.89, 0.85), 8)
			_cyl(root, 0.35, 1.6, 8.0, Vector3(0, 42.4, 0), Color(0.98, 0.78, 0.24), 8, 0.35)
			_collider(root, Vector3(16, 44, 16), Vector3(0, 22, 0))

		"candi":
			var sizes := [22.0, 18.0, 14.0, 10.5, 7.0]
			var y := 0.7
			for i in range(sizes.size()):
				var s := float(sizes[i])
				_box(root, Vector3(s, 1.4, s), Vector3(0, y, 0), Color(0.66, 0.62, 0.56))
				y += 1.4
				if i < 4:
					for side in range(4):
						var off := s * 0.42
						var pos := Vector3(0, y + 1.0, -off) if side == 0 else (
							Vector3(0, y + 1.0, off) if side == 1 else (
							Vector3(-off, y + 1.0, 0) if side == 2 else Vector3(off, y + 1.0, 0)))
						_cyl(root, 0.35, 0.9, 1.8, pos, Color(0.72, 0.68, 0.61), 8)
			_cyl(root, 0.8, 2.0, 3.4, Vector3(0, y + 1.7, 0), Color(0.74, 0.70, 0.63), 8)
			_collider(root, Vector3(22, 11, 22), Vector3(0, 5.5, 0))

		"city_building":
			_box(root, Vector3(12, 18, 10), Vector3(0, 9, 0), Color(0.82, 0.86, 0.90))
			_box(root, Vector3(12.6, 0.6, 10.6), Vector3(0, 18.2, 0), Color(0.35, 0.52, 0.72))
			for row in range(4):
				for col in range(3):
					_box(root, Vector3(2.0, 2.0, 0.15), Vector3(-3.6 + float(col) * 3.6, 3.0 + float(row) * 3.8, 5.05), Color(0.36, 0.66, 0.85))
			_collider(root, Vector3(12.6, 18.6, 10.6), Vector3(0, 9.3, 0))

		"fountain":
			_cyl(root, 4.0, 4.2, 0.9, Vector3(0, 0.45, 0), Color(0.84, 0.82, 0.78), 12)
			_cyl(root, 3.5, 3.5, 0.15, Vector3(0, 0.95, 0), Color(0.22, 0.68, 0.92), 12)
			_cyl(root, 0.6, 1.0, 2.4, Vector3(0, 1.6, 0), Color(0.88, 0.86, 0.82), 8)
			_cyl(root, 0.18, 0.35, 2.0, Vector3(0, 3.6, 0), Color(0.45, 0.82, 0.98), 8, 0.25)
			_collider(root, Vector3(8.0, 1.2, 8.0), Vector3(0, 0.6, 0))

		"volcano_crater":
			_cyl(root, 12.0, 15.0, 1.8, Vector3(0, 0.9, 0), Color(0.34, 0.30, 0.30), 12)
			_cyl(root, 9.5, 9.5, 1.9, Vector3(0, 1.0, 0), Color(1.0, 0.38, 0.10), 12, 1.6)
			_sphere(root, 2.2, Vector3(-4.0, 3.0, -3.0), Color(0.65, 0.62, 0.62), Vector3(1.3, 0.7, 1.2))
			_sphere(root, 1.8, Vector3(3.5, 4.2, 2.0), Color(0.72, 0.70, 0.70), Vector3(1.2, 0.7, 1.2))
			_collider(root, Vector3(24, 2, 24), Vector3(0, 1, 0))

		"rock":
			_sphere(root, 1.0, Vector3(0, 0.6, 0), Color(0.60, 0.59, 0.57), Vector3(1.2, 0.8, 1.0))
			_collider(root, Vector3(2.0, 1.2, 1.8), Vector3(0, 0.6, 0))

		"bush":
			_sphere(root, 0.8, Vector3(0, 0.65, 0), Color(0.24, 0.62, 0.28))
			_sphere(root, 0.6, Vector3(0.5, 0.5, 0.3), Color(0.28, 0.68, 0.32))
			_collider(root, Vector3(1.5, 1.2, 1.5), Vector3(0, 0.6, 0))

		"sign":
			_cyl(root, 0.08, 0.09, 2.0, Vector3(0, 1.0, 0), Color(0.50, 0.34, 0.20), 6)
			_box(root, Vector3(1.8, 0.7, 0.12), Vector3(0, 1.9, 0), Color(0.90, 0.70, 0.35))
			_collider(root, Vector3(1.8, 2.2, 0.3), Vector3(0, 1.1, 0))

		_:
			_box(root, Vector3(1.5, 1.5, 1.5), Vector3(0, 0.75, 0), Color(0.8, 0.8, 0.8))
			_collider(root, Vector3(1.5, 1.5, 1.5), Vector3(0, 0.75, 0))

	return root


static func apply_preview_material(root: Node3D, color: Color) -> void:
	var mat := _mat(color, 0.5, 0.4)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color.a = 0.55
	for child in root.find_children("*", "MeshInstance3D", true, false):
		(child as MeshInstance3D).material_override = mat
	for body in root.find_children("*", "StaticBody3D", true, false):
		(body as StaticBody3D).collision_layer = 0
