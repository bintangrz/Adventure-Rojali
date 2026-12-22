class_name CameraRig
extends Node3D

## Kamera orbit miring ala The Sims: drag untuk putar, scroll/pinch untuk zoom, tap untuk jalan/interaksi.

signal tapped(screen_pos: Vector2, world_pos: Vector3, interactable: Dictionary)

@export var target_node: Node3D

var yaw: float = deg_to_rad(35.0)
var pitch: float = deg_to_rad(-36.0)
var distance: float = 16.0
var min_distance: float = 6.0
var max_distance: float = 34.0
var camera: Camera3D
var last_pointer_pos: Vector2 = Vector2.ZERO

var _pointer_down: bool = false
var _drag_start: Vector2 = Vector2.ZERO
var _drag_dist: float = 0.0
var _active_touch_id: int = -1
var _pinch_prev: float = 0.0


func _ready() -> void:
	camera = Camera3D.new()
	camera.fov = 58.0
	camera.near = 0.1
	camera.far = 900.0
	camera.current = true
	add_child(camera)


func _process(delta: float) -> void:
	if Input.is_key_pressed(KEY_Q):
		yaw -= delta * 1.6
	if Input.is_key_pressed(KEY_E):
		yaw += delta * 1.6

	if target_node == null:
		return
	var target: Vector3 = target_node.global_position + Vector3(0.0, 1.4, 0.0)
	var dir := Vector3(
		sin(yaw) * cos(pitch),
		-sin(pitch),
		cos(yaw) * cos(pitch)
	)
	var desired: Vector3 = target + dir * distance

	var space := get_world_3d().direct_space_state
	var query := PhysicsRayQueryParameters3D.create(target, desired)
	query.exclude = [target_node.get_rid()]
	var hit := space.intersect_ray(query)
	if not hit.is_empty():
		var hit_dist: float = target.distance_to(hit["position"])
		if hit_dist > 1.2:
			var safe_dist: float = maxf(2.2, hit_dist - 0.45)
			desired = target + dir * safe_dist

	global_position = global_position.lerp(desired, clampf(delta * 10.0, 0.0, 1.0))
	camera.look_at(target)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		last_pointer_pos = mb.position
		if mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				_pointer_down = true
				_drag_start = mb.position
				_drag_dist = 0.0
			else:
				if _pointer_down and _drag_dist < 12.0:
					_handle_tap(mb.position)
				_pointer_down = false
		elif mb.pressed and mb.button_index == MOUSE_BUTTON_WHEEL_UP:
			distance = maxf(min_distance, distance - 2.0)
		elif mb.pressed and mb.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			distance = minf(max_distance, distance + 2.0)
	elif event is InputEventMouseMotion and _pointer_down:
		var mm := event as InputEventMouseMotion
		_drag_dist += mm.relative.length()
		if _drag_dist >= 12.0:
			yaw -= mm.relative.x * 0.006
			pitch = clampf(pitch - mm.relative.y * 0.004, deg_to_rad(-72.0), deg_to_rad(-12.0))
	elif event is InputEventScreenTouch:
		var st := event as InputEventScreenTouch
		last_pointer_pos = st.position
		if st.pressed and _active_touch_id == -1:
			_active_touch_id = st.index
			_drag_start = st.position
			_drag_dist = 0.0
			_pinch_prev = 0.0
		elif not st.pressed and st.index == _active_touch_id:
			if _drag_dist < 14.0:
				_handle_tap(st.position)
			_active_touch_id = -1
	elif event is InputEventScreenDrag:
		var sd := event as InputEventScreenDrag
		last_pointer_pos = sd.position
		if sd.index == _active_touch_id:
			_drag_dist += sd.relative.length()
			if _drag_dist >= 14.0:
				yaw -= sd.relative.x * 0.007
				pitch = clampf(pitch - sd.relative.y * 0.005, deg_to_rad(-72.0), deg_to_rad(-12.0))


func _handle_tap(screen_pos: Vector2) -> void:
	if camera == null:
		return
	var space := get_world_3d().direct_space_state
	var from := camera.project_ray_origin(screen_pos)
	var to := from + camera.project_ray_normal(screen_pos) * 350.0
	var query := PhysicsRayQueryParameters3D.create(from, to)
	var hit := space.intersect_ray(query)
	if hit.is_empty():
		return
	var collider: Object = hit["collider"]
	var data: Dictionary = {}
	if collider != null and collider.has_meta("interactable"):
		data = collider.get_meta("interactable")
	tapped.emit(screen_pos, hit["position"], data)
