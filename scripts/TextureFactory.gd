class_name TextureFactory
extends RefCounted

## Tekstur detail prosedural (grayscale) yang dikalikan dengan warna material,
## supaya objek tidak terlihat seperti balok polos tanpa aset eksternal.

static var _cache: Dictionary = {}


static func texture(kind: String) -> ImageTexture:
	if _cache.has(kind):
		return _cache[kind]
	var size := 64
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 4242 + kind.length() * 97

	for y in range(size):
		for x in range(size):
			var v := 0.92 + rng.randf_range(-0.08, 0.08)
			match kind:
				"detail":
					v = 0.84 + sin(float(x) * 0.9) * 0.06 + cos(float(y) * 1.1) * 0.05 + rng.randf_range(-0.09, 0.09)
					if (x * 7 + y * 13) % 19 == 0:
						v += 0.10
				"grass":
					v = 0.80 + sin(float(x) * 1.4 + sin(float(y) * 0.3)) * 0.10 + rng.randf_range(-0.10, 0.10)
					if y % 5 == 0 and (x + y) % 3 == 0:
						v -= 0.12
				"stone":
					var row := y / 16
					var offset := 0 if row % 2 == 0 else 16
					var seam := (x + offset) % 32 == 0 or y % 16 == 0
					v = 0.86 + rng.randf_range(-0.10, 0.10)
					if seam:
						v = 0.58
					elif (x * 3 + y * 5) % 23 == 0:
						v -= 0.09
				"wood":
					v = 0.85 + sin(float(x) * 0.55 + sin(float(y) * 0.08) * 2.0) * 0.12 + rng.randf_range(-0.04, 0.04)
					if x % 16 == 0:
						v = 0.62
				"roof":
					var tile_row := y / 8
					var offset2 := 0 if tile_row % 2 == 0 else 8
					v = 0.88 + rng.randf_range(-0.06, 0.06)
					if y % 8 == 0 or (x + offset2) % 16 == 0:
						v = 0.60
					elif y % 8 == 1:
						v = 1.0
				"crate":
					var border := x < 4 or x >= size - 4 or y < 4 or y >= size - 4
					var diag1 := absi((x - 4) - (y - 4)) < 4
					var diag2 := absi((x - 4) + (y - 4) - (size - 8)) < 4
					var plank := y % 16 == 0
					v = 0.90 + sin(float(x) * 0.5) * 0.05 + rng.randf_range(-0.04, 0.04)
					if border or diag1 or diag2 or plank:
						v = 0.55
				"plaster":
					v = 0.94 + rng.randf_range(-0.05, 0.05)
					if (x * 11 + y * 3) % 37 == 0:
						v -= 0.07
				_:
					v = 0.92 + rng.randf_range(-0.06, 0.06)
			v = clampf(v, 0.35, 1.0)
			img.set_pixel(x, y, Color(v, v, v, 1.0))

	var tex := ImageTexture.create_from_image(img)
	_cache[kind] = tex
	return tex


static func material(base: Color, kind: String, uv_scale: float = 1.0, roughness: float = 0.82, emission: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = base
	m.albedo_texture = texture(kind)
	m.uv1_scale = Vector3(uv_scale, uv_scale, uv_scale)
	m.roughness = roughness
	if emission > 0.0:
		m.emission_enabled = true
		m.emission = base
		m.emission_energy_multiplier = emission
	return m
