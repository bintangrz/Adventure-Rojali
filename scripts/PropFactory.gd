class_name PropFactory
extends RefCounted

## Pabrik prop prosedural bergaya Crash Bandicoot 2: warna cerah, tekstur detail,
## bentuk berlapis dan berornamen (tanpa aset eksternal).

static func _mat(color: Color, kind: String = "plaster", uv_scale: float = 1.0, emission: float = 0.0, roughness: float = 0.80) -> StandardMaterial3D:
	return TextureFactory.material(color, kind, uv_scale, roughness, emission)


static func _mesh(
	parent: Node3D,
	shape: Mesh,
	pos: Vector3,
	color: Color,
	rot: Vector3 = Vector3.ZERO,
	scale: Vector3 = Vector3.ONE,
	kind: String = "plaster",
	uv_scale: float = 1.0,
	emission: float = 0.0
) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = shape
	mi.position = pos
	mi.rotation = rot
	mi.scale = scale
	mi.material_override = _mat(color, kind, uv_scale, emission)
	parent.add_child(mi)
	return mi


static func _box(parent: Node3D, size: Vector3, pos: Vector3, color: Color, rot: Vector3 = Vector3.ZERO, kind: String = "plaster", uv_scale: float = 1.0, emission: float = 0.0) -> MeshInstance3D:
	var m := BoxMesh.new()
	m.size = size
	return _mesh(parent, m, pos, color, rot, Vector3.ONE, kind, uv_scale, emission)


static func _cyl(parent: Node3D, top_r: float, bottom_r: float, height: float, pos: Vector3, color: Color, segments: int = 10, kind: String = "wood", emission: float = 0.0) -> MeshInstance3D:
	var m := CylinderMesh.new()
	m.top_radius = top_r
	m.bottom_radius = bottom_r
	m.height = height
	m.radial_segments = segments
	m.rings = 1
	return _mesh(parent, m, pos, color, Vector3.ZERO, Vector3.ONE, kind, 1.0, emission)


static func _sphere(parent: Node3D, radius: float, pos: Vector3, color: Color, scale: Vector3 = Vector3.ONE, kind: String = "grass", emission: float = 0.0) -> MeshInstance3D:
	var m := SphereMesh.new()
	m.radius = radius
	m.height = radius * 2.0
	m.radial_segments = 12
	m.rings = 7
	return _mesh(parent, m, pos, color, Vector3.ZERO, scale, kind, 1.0, emission)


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
			_box(root, Vector3(8.2, 0.45, 7.2), Vector3(0, 0.22, 0), Color(0.62, 0.58, 0.52), Vector3.ZERO, "stone", 2.0)
			_box(root, Vector3(7.2, 3.3, 6.2), Vector3(0, 2.1, 0), Color(0.92, 0.76, 0.52), Vector3.ZERO, "wood", 2.0)
			for sx in [-3.5, 3.5]:
				for sz in [-3.0, 3.0]:
					_box(root, Vector3(0.30, 3.5, 0.30), Vector3(sx, 2.05, sz), Color(0.45, 0.28, 0.16), Vector3.ZERO, "wood", 2.0)
			_box(root, Vector3(8.8, 0.30, 7.8), Vector3(0, 3.85, 0), Color(0.52, 0.32, 0.20), Vector3.ZERO, "wood", 2.0)
			_box(root, Vector3(8.4, 0.28, 4.6), Vector3(0, 4.95, -1.65), Color(0.86, 0.32, 0.20), Vector3(deg_to_rad(34), 0, 0), "roof", 3.0)
			_box(root, Vector3(8.4, 0.28, 4.6), Vector3(0, 4.95, 1.65), Color(0.86, 0.32, 0.20), Vector3(deg_to_rad(-34), 0, 0), "roof", 3.0)
			_box(root, Vector3(8.6, 0.35, 0.45), Vector3(0, 6.35, 0), Color(0.55, 0.22, 0.15), Vector3.ZERO, "roof", 3.0)
			_box(root, Vector3(1.4, 2.35, 0.22), Vector3(0, 1.55, 3.15), Color(0.48, 0.28, 0.15), Vector3.ZERO, "wood", 1.5)
			_sphere(root, 0.10, Vector3(0.45, 1.45, 3.30), Color(0.98, 0.80, 0.25), Vector3.ONE, "plaster", 0.4)
			for wx in [-2.2, 2.2]:
				_box(root, Vector3(1.3, 1.1, 0.18), Vector3(wx, 2.15, 3.15), Color(0.38, 0.74, 0.92), Vector3.ZERO, "plaster", 1.0, 0.15)
				_box(root, Vector3(1.5, 0.12, 0.24), Vector3(wx, 2.75, 3.18), Color(0.45, 0.28, 0.16), Vector3.ZERO, "wood")
				_box(root, Vector3(1.5, 0.12, 0.24), Vector3(wx, 1.55, 3.18), Color(0.45, 0.28, 0.16), Vector3.ZERO, "wood")
			_box(root, Vector3(8.6, 0.32, 2.0), Vector3(0, 0.16, 4.0), Color(0.80, 0.66, 0.44), Vector3.ZERO, "stone", 2.0)
			_collider(root, Vector3(8.6, 6.4, 8.0), Vector3(0, 3.2, 0.4))

		"house_modern":
			_box(root, Vector3(8.6, 0.4, 7.1), Vector3(0, 0.2, 0), Color(0.55, 0.62, 0.68), Vector3.ZERO, "stone", 2.0)
			_box(root, Vector3(8.0, 4.2, 6.5), Vector3(0, 2.5, 0), Color(0.96, 0.95, 0.90), Vector3.ZERO, "plaster", 2.0)
			_box(root, Vector3(8.8, 0.45, 7.3), Vector3(0, 4.8, 0), Color(0.20, 0.46, 0.76), Vector3.ZERO, "plaster", 1.0)
			_box(root, Vector3(3.4, 2.6, 0.18), Vector3(0, 2.4, 3.3), Color(0.35, 0.76, 0.94), Vector3.ZERO, "plaster", 1.0, 0.12)
			for wx in [-2.9, 2.9]:
				_box(root, Vector3(1.5, 2.6, 0.18), Vector3(wx, 2.4, 3.3), Color(0.25, 0.58, 0.86), Vector3.ZERO, "plaster", 1.0, 0.12)
			_box(root, Vector3(1.4, 2.8, 0.22), Vector3(0, 1.7, 3.36), Color(0.18, 0.34, 0.48), Vector3.ZERO, "wood")
			_box(root, Vector3(1.2, 0.3, 1.6), Vector3(2.6, 5.2, -1.5), Color(0.72, 0.74, 0.78), Vector3.ZERO, "stone")
			_collider(root, Vector3(8.8, 5.2, 7.3), Vector3(0, 2.6, 0))

		"warung":
			_box(root, Vector3(4.6, 0.3, 2.8), Vector3(0, 0.15, 0), Color(0.62, 0.56, 0.48), Vector3.ZERO, "stone", 2.0)
			_box(root, Vector3(4.2, 1.1, 2.4), Vector3(0, 0.85, 0), Color(0.86, 0.62, 0.34), Vector3.ZERO, "wood", 2.0)
			_box(root, Vector3(4.6, 0.18, 2.8), Vector3(0, 1.45, 0.1), Color(0.96, 0.90, 0.74), Vector3.ZERO, "wood", 2.0)
			for i in range(6):
				var c := Color(0.94, 0.24, 0.20) if i % 2 == 0 else Color(1.0, 0.96, 0.84)
				_box(root, Vector3(0.78, 0.14, 3.2), Vector3(-1.95 + float(i) * 0.78, 2.85, 0.15), c, Vector3(deg_to_rad(-14), 0, 0), "plaster")
			for px in [-2.0, 2.0]:
				_cyl(root, 0.09, 0.11, 2.8, Vector3(px, 1.4, -1.1), Color(0.48, 0.30, 0.16), 8, "wood")
			_box(root, Vector3(1.0, 0.6, 0.6), Vector3(-0.8, 1.8, 0.1), Color(0.98, 0.72, 0.24), Vector3.ZERO, "crate", 1.0)
			_box(root, Vector3(0.8, 0.5, 0.5), Vector3(0.9, 1.75, 0.1), Color(0.42, 0.74, 0.32), Vector3.ZERO, "crate", 1.0)
			_collider(root, Vector3(4.8, 3.0, 3.2), Vector3(0, 1.5, 0))

		"crate":
			_box(root, Vector3(1.6, 1.6, 1.6), Vector3(0, 0.8, 0), Color(0.96, 0.68, 0.28), Vector3.ZERO, "crate", 1.0)
			for cx in [-0.78, 0.78]:
				for cz in [-0.78, 0.78]:
					_box(root, Vector3(0.12, 1.65, 0.12), Vector3(cx, 0.8, cz), Color(0.46, 0.28, 0.14), Vector3.ZERO, "wood")
			_collider(root, Vector3(1.7, 1.7, 1.7), Vector3(0, 0.85, 0))

		"bed":
			_box(root, Vector3(2.4, 0.45, 3.2), Vector3(0, 0.22, 0), Color(0.55, 0.33, 0.18), Vector3.ZERO, "wood", 1.5)
			_box(root, Vector3(2.2, 0.32, 3.0), Vector3(0, 0.60, 0), Color(1.0, 0.98, 0.94), Vector3.ZERO, "plaster")
			_box(root, Vector3(2.1, 0.14, 1.5), Vector3(0, 0.80, 0.65), Color(0.30, 0.68, 0.92), Vector3.ZERO, "plaster")
			_box(root, Vector3(1.6, 0.22, 0.6), Vector3(0, 0.86, -1.1), Color(1.0, 1.0, 1.0), Vector3.ZERO, "plaster")
			_box(root, Vector3(2.4, 1.15, 0.22), Vector3(0, 0.75, -1.6), Color(0.44, 0.26, 0.14), Vector3.ZERO, "wood", 1.5)
			for px in [-1.0, 1.0]:
				_cyl(root, 0.09, 0.09, 1.4, Vector3(px, 0.7, -1.6), Color(0.44, 0.26, 0.14), 7, "wood")
			_collider(root, Vector3(2.5, 1.4, 3.3), Vector3(0, 0.7, 0))

		"stove":
			_box(root, Vector3(2.6, 1.0, 1.1), Vector3(0, 0.5, 0), Color(0.96, 0.92, 0.84), Vector3.ZERO, "plaster")
			_box(root, Vector3(2.4, 0.12, 1.0), Vector3(0, 1.06, 0), Color(0.24, 0.26, 0.30), Vector3.ZERO, "stone")
			_cyl(root, 0.38, 0.32, 0.38, Vector3(-0.55, 1.30, 0), Color(0.30, 0.32, 0.36), 10, "stone")
			_cyl(root, 0.28, 0.24, 0.30, Vector3(0.6, 1.26, 0), Color(0.92, 0.44, 0.16), 10, "plaster")
			_cyl(root, 0.20, 0.24, 0.18, Vector3(0.6, 1.48, 0), Color(0.70, 0.36, 0.14), 10, "plaster")
			_collider(root, Vector3(2.7, 1.6, 1.2), Vector3(0, 0.8, 0))

		"well":
			_cyl(root, 1.1, 1.18, 1.1, Vector3(0, 0.55, 0), Color(0.72, 0.70, 0.66), 12, "stone")
			_cyl(root, 0.9, 0.9, 0.10, Vector3(0, 1.08, 0), Color(0.16, 0.64, 0.90), 12, "plaster", 0.2)
			for px in [-0.95, 0.95]:
				_cyl(root, 0.09, 0.11, 2.4, Vector3(px, 1.2, 0), Color(0.48, 0.30, 0.16), 8, "wood")
			_box(root, Vector3(2.8, 0.22, 2.6), Vector3(0, 2.55, 0), Color(0.88, 0.34, 0.20), Vector3(deg_to_rad(18), 0, 0), "roof", 2.0)
			_cyl(root, 0.06, 0.06, 1.4, Vector3(0, 1.9, 0), Color(0.48, 0.30, 0.16), 6, "wood")
			_collider(root, Vector3(2.4, 1.2, 2.4), Vector3(0, 0.6, 0))

		"tree":
			_cyl(root, 0.22, 0.42, 3.2, Vector3(0, 1.6, 0), Color(0.52, 0.34, 0.18), 9, "wood")
			_cyl(root, 0.14, 0.24, 1.2, Vector3(0.5, 3.2, 0.2), Color(0.52, 0.34, 0.18), 7, "wood").rotation.z = deg_to_rad(-28)
			_sphere(root, 1.65, Vector3(0, 4.0, 0), Color(0.24, 0.68, 0.26), Vector3(1.15, 0.9, 1.15), "grass")
			_sphere(root, 1.30, Vector3(1.1, 3.3, 0.45), Color(0.32, 0.76, 0.28), Vector3.ONE, "grass")
			_sphere(root, 1.20, Vector3(-1.0, 3.4, -0.4), Color(0.20, 0.60, 0.24), Vector3.ONE, "grass")
			_sphere(root, 1.05, Vector3(0.1, 5.1, -0.3), Color(0.38, 0.82, 0.32), Vector3.ONE, "grass")
			for i in range(5):
				var a := float(i) * TAU / 5.0
				_sphere(root, 0.13, Vector3(cos(a) * 1.15, 3.5 + sin(float(i)) * 0.4, sin(a) * 1.15), Color(0.98, 0.55, 0.16), Vector3.ONE, "plaster")
			_collider(root, Vector3(1.2, 3.4, 1.2), Vector3(0, 1.7, 0))

		"palm":
			var px := 0.0
			var py := 0.0
			for i in range(5):
				var t := float(i)
				_cyl(root, 0.22 - t * 0.025, 0.27 - t * 0.025, 1.45, Vector3(px + 0.16, py + 0.72, 0.0), Color(0.72, 0.48, 0.22), 8, "wood").rotation.z = deg_to_rad(-10)
				px += 0.30
				py += 1.35
			for i in range(8):
				var a := float(i) * TAU / 8.0
				var fx := px + cos(a) * 1.3
				var fz := sin(a) * 1.3
				_box(root, Vector3(2.6, 0.12, 0.65), Vector3(fx, py + 0.15, fz), Color(0.20, 0.74, 0.32), Vector3(0, -a, deg_to_rad(-14)), "grass")
				_box(root, Vector3(1.3, 0.10, 0.42), Vector3(fx + cos(a) * 1.25, py - 0.35, fz + sin(a) * 1.25), Color(0.28, 0.82, 0.36), Vector3(0, -a, deg_to_rad(-32)), "grass")
			for i in range(3):
				_sphere(root, 0.28, Vector3(px - 0.25 + float(i) * 0.25, py - 0.35, 0.25 - float(i) * 0.2), Color(0.52, 0.34, 0.16), Vector3.ONE, "wood")
			_collider(root, Vector3(1.0, 6.5, 1.0), Vector3(px * 0.5, 3.2, 0))

		"bench":
			_box(root, Vector3(2.6, 0.18, 0.8), Vector3(0, 0.58, 0), Color(0.82, 0.52, 0.26), Vector3.ZERO, "wood", 1.5)
			_box(root, Vector3(2.6, 0.55, 0.14), Vector3(0, 0.95, -0.34), Color(0.82, 0.52, 0.26), Vector3(deg_to_rad(-10), 0, 0), "wood", 1.5)
			for px in [-1.0, 1.0]:
				_box(root, Vector3(0.20, 0.58, 0.7), Vector3(px, 0.29, 0), Color(0.30, 0.30, 0.34), Vector3.ZERO, "stone")
			_collider(root, Vector3(2.6, 1.2, 0.9), Vector3(0, 0.6, 0))

		"lamp":
			_cyl(root, 0.12, 0.18, 0.4, Vector3(0, 0.2, 0), Color(0.28, 0.30, 0.36), 8, "stone")
			_cyl(root, 0.08, 0.11, 3.0, Vector3(0, 1.8, 0), Color(0.20, 0.24, 0.30), 8, "stone")
			_sphere(root, 0.34, Vector3(0, 3.45, 0), Color(1.0, 0.92, 0.52), Vector3.ONE, "plaster", 1.5)
			_cyl(root, 0.08, 0.42, 0.30, Vector3(0, 3.85, 0), Color(0.20, 0.24, 0.30), 8, "stone")
			_collider(root, Vector3(0.5, 4.0, 0.5), Vector3(0, 2.0, 0))

		"pond":
			_cyl(root, 2.8, 2.9, 0.30, Vector3(0, 0.15, 0), Color(0.74, 0.72, 0.68), 14, "stone")
			_cyl(root, 2.45, 2.45, 0.16, Vector3(0, 0.26, 0), Color(0.18, 0.72, 0.92), 14, "plaster", 0.2)
			_sphere(root, 0.38, Vector3(-0.8, 0.42, 0.4), Color(0.98, 0.56, 0.70), Vector3.ONE, "plaster")
			_sphere(root, 0.28, Vector3(0.9, 0.40, -0.5), Color(0.98, 0.62, 0.72), Vector3.ONE, "plaster")
			_collider(root, Vector3(4.6, 0.5, 4.6), Vector3(0, 0.25, 0))

		"flowerbed":
			_box(root, Vector3(3.2, 0.32, 1.8), Vector3(0, 0.16, 0), Color(0.48, 0.32, 0.18), Vector3.ZERO, "wood", 2.0)
			var colors := [Color(0.98, 0.28, 0.44), Color(1.0, 0.80, 0.18), Color(0.70, 0.40, 0.96), Color(1.0, 0.52, 0.22)]
			for i in range(10):
				var fx := -1.3 + float(i % 5) * 0.65
				var fz := -0.4 if i < 5 else 0.4
				_cyl(root, 0.04, 0.05, 0.4, Vector3(fx, 0.48, fz), Color(0.20, 0.62, 0.22), 5, "grass")
				_sphere(root, 0.17, Vector3(fx, 0.72, fz), colors[i % colors.size()], Vector3.ONE, "plaster")
			_collider(root, Vector3(3.2, 0.8, 1.8), Vector3(0, 0.4, 0))

		"gazebo":
			_cyl(root, 3.0, 3.1, 0.3, Vector3(0, 0.15, 0), Color(0.80, 0.64, 0.40), 8, "wood")
			for i in range(4):
				var a := i * TAU / 4.0 + PI * 0.25
				_cyl(root, 0.12, 0.14, 3.0, Vector3(cos(a) * 2.2, 1.65, sin(a) * 2.2), Color(0.56, 0.34, 0.18), 8, "wood")
			_cyl(root, 0.18, 3.3, 1.4, Vector3(0, 3.8, 0), Color(0.90, 0.36, 0.20), 8, "roof")
			_sphere(root, 0.22, Vector3(0, 4.6, 0), Color(0.98, 0.82, 0.24), Vector3.ONE, "plaster", 0.3)
			_collider(root, Vector3(4.8, 1.0, 4.8), Vector3(0, 0.5, 0))

		"fence":
			for i in range(4):
				_box(root, Vector3(0.22, 1.2, 0.22), Vector3(-1.5 + float(i), 0.6, 0), Color(0.92, 0.90, 0.84), Vector3.ZERO, "plaster")
				_sphere(root, 0.16, Vector3(-1.5 + float(i), 1.25, 0), Color(0.92, 0.90, 0.84), Vector3.ONE, "plaster")
			_box(root, Vector3(3.8, 0.14, 0.14), Vector3(0, 0.9, 0), Color(0.96, 0.94, 0.88), Vector3.ZERO, "plaster")
			_box(root, Vector3(3.8, 0.14, 0.14), Vector3(0, 0.45, 0), Color(0.96, 0.94, 0.88), Vector3.ZERO, "plaster")
			_collider(root, Vector3(3.8, 1.3, 0.35), Vector3(0, 0.65, 0))

		"toilet":
			_box(root, Vector3(0.95, 0.48, 1.15), Vector3(0, 0.24, 0.15), Color(1.0, 1.0, 1.0), Vector3.ZERO, "plaster")
			_box(root, Vector3(0.90, 0.95, 0.32), Vector3(0, 0.72, -0.45), Color(0.96, 0.97, 0.98), Vector3.ZERO, "plaster")
			_cyl(root, 0.44, 0.44, 0.12, Vector3(0, 0.54, 0.18), Color(0.82, 0.94, 0.99), 10, "plaster")
			_collider(root, Vector3(1.1, 1.3, 1.3), Vector3(0, 0.65, 0))

		"campfire":
			for i in range(8):
				var a := i * TAU / 8.0
				_sphere(root, 0.26, Vector3(cos(a) * 0.9, 0.2, sin(a) * 0.9), Color(0.58, 0.56, 0.52), Vector3(1.1, 0.8, 1.0), "stone")
			_box(root, Vector3(1.2, 0.20, 0.20), Vector3(0, 0.22, 0), Color(0.48, 0.28, 0.14), Vector3(0, 0.45, 0), "wood")
			_box(root, Vector3(1.2, 0.20, 0.20), Vector3(0, 0.22, 0), Color(0.48, 0.28, 0.14), Vector3(0, -0.45, 0), "wood")
			_cyl(root, 0.05, 0.40, 1.0, Vector3(0, 0.70, 0), Color(1.0, 0.50, 0.10), 8, "plaster", 2.2)
			_cyl(root, 0.03, 0.22, 0.65, Vector3(0.1, 0.95, 0.05), Color(1.0, 0.88, 0.24), 8, "plaster", 2.4)
			_collider(root, Vector3(2.0, 0.9, 2.0), Vector3(0, 0.45, 0))

		"monas":
			_box(root, Vector3(24, 0.6, 24), Vector3(0, 0.3, 0), Color(0.84, 0.82, 0.76), Vector3.ZERO, "stone", 3.0)
			_box(root, Vector3(18, 0.8, 18), Vector3(0, 1.0, 0), Color(0.90, 0.88, 0.82), Vector3.ZERO, "stone", 3.0)
			_box(root, Vector3(13, 1.2, 13), Vector3(0, 2.0, 0), Color(0.94, 0.92, 0.86), Vector3.ZERO, "stone", 2.0)
			_cyl(root, 1.8, 3.6, 36.0, Vector3(0, 20.6, 0), Color(0.94, 0.92, 0.86), 10, "stone", 2.0)
			_cyl(root, 3.2, 3.2, 0.8, Vector3(0, 31.0, 0), Color(0.80, 0.78, 0.74), 10, "stone")
			_cyl(root, 0.25, 1.8, 8.0, Vector3(0, 42.6, 0), Color(1.0, 0.78, 0.20), 10, "plaster", 0.5)
			_collider(root, Vector3(18, 46, 18), Vector3(0, 23, 0))

		"candi":
			var sizes := [24.0, 20.0, 16.0, 12.0, 8.0]
			var y := 0.7
			for i in range(sizes.size()):
				var s := float(sizes[i])
				_box(root, Vector3(s, 1.5, s), Vector3(0, y, 0), Color(0.70, 0.67, 0.60), Vector3.ZERO, "stone", 3.0)
				y += 1.5
				if i < 4:
					for side in range(4):
						var off := s * 0.40
						var pos := Vector3(0, y + 1.0, -off) if side == 0 else (
							Vector3(0, y + 1.0, off) if side == 1 else (
							Vector3(-off, y + 1.0, 0) if side == 2 else Vector3(off, y + 1.0, 0)))
						_cyl(root, 0.35, 0.95, 1.6, pos, Color(0.76, 0.72, 0.64), 10, "stone")
						_sphere(root, 0.35, pos + Vector3(0, 1.0, 0), Color(0.78, 0.74, 0.66), Vector3.ONE, "stone")
			_cyl(root, 0.8, 2.2, 3.6, Vector3(0, y + 1.8, 0), Color(0.78, 0.74, 0.66), 10, "stone")
			_collider(root, Vector3(24, 12, 24), Vector3(0, 6, 0))

		"city_building":
			_box(root, Vector3(12.5, 0.5, 10.5), Vector3(0, 0.25, 0), Color(0.58, 0.62, 0.68), Vector3.ZERO, "stone", 2.0)
			_box(root, Vector3(12, 18, 10), Vector3(0, 9.5, 0), Color(0.88, 0.90, 0.92), Vector3.ZERO, "plaster", 2.0)
			_box(root, Vector3(12.8, 0.7, 10.8), Vector3(0, 18.9, 0), Color(0.26, 0.50, 0.78), Vector3.ZERO, "plaster")
			for row in range(4):
				for col in range(3):
					_box(root, Vector3(2.1, 2.2, 0.16), Vector3(-3.6 + float(col) * 3.6, 3.4 + float(row) * 3.8, 5.05), Color(0.34, 0.72, 0.92), Vector3.ZERO, "plaster", 1.0, 0.18)
			_collider(root, Vector3(12.8, 19.2, 10.8), Vector3(0, 9.6, 0))

		"fountain":
			_cyl(root, 4.2, 4.4, 1.0, Vector3(0, 0.5, 0), Color(0.88, 0.86, 0.80), 14, "stone")
			_cyl(root, 3.7, 3.7, 0.16, Vector3(0, 1.05, 0), Color(0.18, 0.74, 0.96), 14, "plaster", 0.2)
			_cyl(root, 0.65, 1.1, 2.6, Vector3(0, 1.8, 0), Color(0.90, 0.88, 0.82), 10, "stone")
			_cyl(root, 1.4, 0.9, 0.35, Vector3(0, 3.1, 0), Color(0.90, 0.88, 0.82), 10, "stone")
			_cyl(root, 0.20, 0.38, 2.0, Vector3(0, 4.1, 0), Color(0.52, 0.88, 1.0), 8, "plaster", 0.35)
			_collider(root, Vector3(8.4, 1.3, 8.4), Vector3(0, 0.65, 0))

		"volcano_crater":
			_cyl(root, 12.5, 15.5, 2.0, Vector3(0, 1.0, 0), Color(0.38, 0.33, 0.32), 14, "stone", 2.0)
			_cyl(root, 9.8, 9.8, 2.1, Vector3(0, 1.1, 0), Color(1.0, 0.36, 0.08), 14, "plaster", 1.6)
			_sphere(root, 2.4, Vector3(-4.0, 3.2, -3.0), Color(0.68, 0.65, 0.64), Vector3(1.3, 0.7, 1.2), "stone")
			_sphere(root, 2.0, Vector3(3.5, 4.4, 2.0), Color(0.74, 0.71, 0.70), Vector3(1.2, 0.7, 1.2), "stone")
			_collider(root, Vector3(24, 2.2, 24), Vector3(0, 1.1, 0))

		"rock":
			_sphere(root, 1.1, Vector3(0, 0.65, 0), Color(0.64, 0.63, 0.60), Vector3(1.25, 0.85, 1.05), "stone")
			_sphere(root, 0.55, Vector3(0.7, 0.35, 0.3), Color(0.56, 0.55, 0.53), Vector3.ONE, "stone")
			_collider(root, Vector3(2.2, 1.3, 2.0), Vector3(0, 0.65, 0))

		"bush":
			_sphere(root, 0.85, Vector3(0, 0.7, 0), Color(0.24, 0.68, 0.26), Vector3.ONE, "grass")
			_sphere(root, 0.65, Vector3(0.55, 0.55, 0.3), Color(0.32, 0.76, 0.30), Vector3.ONE, "grass")
			_sphere(root, 0.5, Vector3(-0.45, 0.5, -0.25), Color(0.20, 0.60, 0.22), Vector3.ONE, "grass")
			_collider(root, Vector3(1.6, 1.3, 1.6), Vector3(0, 0.65, 0))

		"sign":
			_cyl(root, 0.09, 0.11, 2.2, Vector3(0, 1.1, 0), Color(0.50, 0.32, 0.18), 8, "wood")
			_box(root, Vector3(2.0, 0.8, 0.14), Vector3(0, 2.1, 0), Color(0.94, 0.72, 0.32), Vector3.ZERO, "wood", 1.5)
			_box(root, Vector3(1.7, 0.12, 0.16), Vector3(0, 2.3, 0.02), Color(0.45, 0.28, 0.16), Vector3.ZERO, "wood")
			_box(root, Vector3(1.2, 0.12, 0.16), Vector3(-0.2, 2.05, 0.02), Color(0.45, 0.28, 0.16), Vector3.ZERO, "wood")
			_collider(root, Vector3(2.0, 2.5, 0.35), Vector3(0, 1.25, 0))

		_:
			_box(root, Vector3(1.5, 1.5, 1.5), Vector3(0, 0.75, 0), Color(0.92, 0.70, 0.34), Vector3.ZERO, "crate")
			_collider(root, Vector3(1.5, 1.5, 1.5), Vector3(0, 0.75, 0))

	return root


static func apply_preview_material(root: Node3D, color: Color) -> void:
	var mat := _mat(color, "plaster", 1.0, 0.15, 0.50)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color.a = 0.55
	for child in root.find_children("*", "MeshInstance3D", true, false):
		(child as MeshInstance3D).material_override = mat
	for body in root.find_children("*", "StaticBody3D", true, false):
		(body as StaticBody3D).collision_layer = 0
