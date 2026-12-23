extends Node
## Hanya untuk build uji emulator: matikan fitur grafis satu per satu dan catat tiap langkah.

var game: Node3D


func _ready() -> void:
	var env: Environment = game.city.find_children("*", "WorldEnvironment", true, false)[0].environment
	print("ROJALI: gpu ", RenderingServer.get_video_adapter_name(), " | ", RenderingServer.get_video_adapter_api_version())
	await _wait(5)
	print("ROJALI: kamera ", game.camera.global_position, " pemain ", game.player.position)
	await _step("A", func(): env.fog_enabled = false)
	await _step("B", func():
		env.adjustment_enabled = false
		env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
		env.tonemap_exposure = 1.0)
	await _step("C", func():
		env.background_mode = Environment.BG_COLOR
		env.background_color = Color("#3050c0")
		env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		env.ambient_light_color = Color.WHITE
		env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED)
	await _step("D", func():
		var box := MeshInstance3D.new()
		var mesh := BoxMesh.new()
		mesh.size = Vector3.ONE * 0.6
		box.mesh = mesh
		var red := StandardMaterial3D.new()
		red.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		red.albedo_color = Color.RED
		box.material_override = red
		game.camera.add_child(box)
		box.position = Vector3(0, 0, -3))
	await _step("E", func():
		for light in game.city.find_children("*", "DirectionalLight3D", true, false):
			light.visible = false)


func _step(letter: String, change: Callable) -> void:
	change.call()
	await _wait(3)
	print("ROJALI: diag ", letter)
	await _wait(14)


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout
