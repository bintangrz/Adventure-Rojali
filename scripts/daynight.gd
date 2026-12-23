extends Node
## Jam permainan serta pergantian siang dan malam. 1 detik nyata = 1 menit di game.

static var minutes := 15.5 * 60.0   # mulai sore

var env: Environment
var sun: DirectionalLight3D
var sky: ShaderMaterial
var lamp: StandardMaterial3D
var wait := 0.0


func setup(city: Node3D) -> void:
	env = city.find_children("*", "WorldEnvironment", true, false)[0].environment
	sun = city.find_children("*", "DirectionalLight3D", true, false)[0]
	sky = env.sky.sky_material
	lamp = city.mat(Color("#fff2b0"))
	# Cahaya sekitar berupa warna tetap: lebih ringan untuk HP daripada dari langit.
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	apply()


func hour() -> float:
	return minutes / 60.0


## Lompat ke waktu berikutnya supaya bisa dicoba tanpa menunggu.
func skip() -> void:
	minutes = fposmod(minutes + 180.0, 1440.0)
	apply()


func _process(delta: float) -> void:
	minutes = fposmod(minutes + delta, 1440.0)
	wait -= delta
	if wait <= 0.0:
		apply()


func apply() -> void:
	wait = 1.0
	var h := hour()
	# 1 = siang penuh, 0 = malam; peralihan pukul 05-07 dan 17-19.
	var day := smoothstep(5.0, 7.0, h) * (1.0 - smoothstep(17.0, 19.0, h))
	var dusk := maxf(0.0, 1.0 - absf(h - 6.0) / 1.5) + maxf(0.0, 1.0 - absf(h - 17.7) / 1.8)
	sun.rotation_degrees = Vector3(-18.0 - 50.0 * maxf(0.0, sin((h - 6.0) / 12.0 * PI)), -38, 0)
	sun.light_color = Color("#8fa8ff").lerp(Color("#fff0d6").lerp(Color("#ff9a50"), minf(dusk, 1.0)), day)
	sun.light_energy = lerpf(0.45, 1.2, day)
	env.ambient_light_color = Color("#6675b0").lerp(Color("#b8c0d6"), day)
	env.ambient_light_energy = lerpf(1.0, 0.7, day)
	env.fog_light_color = Color("#141a30").lerp(Color("#cfdcea").lerp(Color("#efb98a"), minf(dusk, 1.0)), day)
	sky.set_shader_parameter("day", day)
	sky.set_shader_parameter("dusk", minf(dusk, 1.0))
	lamp.emission_energy_multiplier = lerpf(2.5, 0.15, day)
