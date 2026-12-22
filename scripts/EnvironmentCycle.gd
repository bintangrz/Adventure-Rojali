class_name EnvironmentCycle
extends Node3D

## Siklus siang-malam dengan cahaya matahari hangat ala The Sims.

var sun: DirectionalLight3D
var env: WorldEnvironment
var _environment: Environment


func _ready() -> void:
	sun = DirectionalLight3D.new()
	sun.name = "Sun"
	add_child(sun)

	env = WorldEnvironment.new()
	env.name = "WorldEnvironment"
	_environment = Environment.new()
	env.environment = _environment
	add_child(env)

	_environment.background_mode = Environment.BG_COLOR
	_environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	_environment.tonemap_exposure = 0.92
	_environment.glow_enabled = true
	_environment.glow_intensity = 0.18
	_environment.glow_bloom = 0.10
	_environment.fog_enabled = true
	_environment.fog_light_color = Color(0.72, 0.90, 1.0)
	_environment.fog_density = 0.0009
	sun.shadow_enabled = true
	sun.light_specular = 0.30


func _process(_delta: float) -> void:
	var hour: float = GameState.hour
	var t: float = clampf((hour - 5.5) / 13.0, 0.0, 1.0)
	var elevation: float = sin(t * PI)
	var angle: float = (hour - 6.0) / 12.0 * PI
	sun.rotation = Vector3(-angle + PI * 0.5, deg_to_rad(35.0), 0.0)

	var day_sky := Color(0.32, 0.72, 1.0)
	var sunset_sky := Color(1.0, 0.58, 0.34)
	var night_sky := Color(0.07, 0.11, 0.26)
	var sky := night_sky.lerp(day_sky, clampf(elevation * 1.4, 0.0, 1.0))
	if elevation > 0.0 and elevation < 0.35:
		sky = sky.lerp(sunset_sky, (1.0 - elevation / 0.35) * 0.55)

	_environment.background_color = sky
	_environment.ambient_light_color = sky.lerp(Color.WHITE, 0.45)
	_environment.ambient_light_energy = lerpf(0.22, 0.60, elevation)
	_environment.fog_light_color = sky
	sun.light_energy = lerpf(0.10, 1.15, elevation)
	sun.light_color = Color(1.0, 0.96, 0.86).lerp(Color(1.0, 0.72, 0.48), clampf(1.0 - elevation * 2.0, 0.0, 1.0))
