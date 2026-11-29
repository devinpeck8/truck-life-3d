extends Node3D

# Truck Life 3D - first playable prototype. All geometry is generated at runtime.
const ROAD_COLOR := Color(0.20, 0.23, 0.25)
const DIRT_COLOR := Color(0.43, 0.31, 0.19)
var truck: Node3D
var body: Node3D
var wheels: Array[MeshInstance3D] = []
var camera: Camera3D
var speed := 0.0
var steering := 0.0
var lift_level := 1
var wheel_style := 0
var in_garage := true
var course_time := 0.0
var hud: Label
var speed_label: Label
var status_label: Label
var gas_pressed := false
var brake_pressed := false
var left_pressed := false
var right_pressed := false
var camera_angle := 0.0

func _ready() -> void:
	_make_world()
	_make_truck()
	_make_camera()
	_make_ui()
	_set_status("WELCOME TO TRUCK LIFE 3D")

func _process(delta: float) -> void:
	if in_garage:
		truck.rotation.y = lerp_angle(truck.rotation.y, 0.35, delta * 0.8)
	else:
		_drive(delta)
		_follow_camera(delta)
	_update_hud()

func _make_world() -> void:
	var env := WorldEnvironment.new()
	var world_env := Environment.new()
	world_env.background_mode = Environment.BG_SKY
	world_env.sky = Sky.new()
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.18, 0.39, 0.63)
	sky_mat.sky_horizon_color = Color(0.69, 0.79, 0.83)
	sky_mat.ground_bottom_color = Color(0.16, 0.18, 0.16)
	sky_mat.ground_horizon_color = Color(0.48, 0.55, 0.48)
	world_env.sky.sky_material = sky_mat
	world_env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	world_env.ambient_light_color = Color(0.72, 0.76, 0.82)
	world_env.ambient_light_energy = 0.8
	env.environment = world_env
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, -32, 0)
	sun.light_energy = 1.25
	sun.shadow_enabled = true
	add_child(sun)
	_box(self, Vector3(0, -0.55, 0), Vector3(100, 1, 100), Color(0.25, 0.34, 0.22))
	# Dirt trail and a winding line of obstacles.
	_box(self, Vector3(0, -0.02, -15), Vector3(8, 0.12, 75), DIRT_COLOR)
	for i in range(8):
		var z := -8.0 - float(i) * 8.0
		var x := 5.0 if i % 2 == 0 else -5.0
		_box(self, Vector3(x, 0.25, z), Vector3(1.8, 0.55, 1.8), Color(0.31, 0.30, 0.27))
	# Garage pad.
	_box(self, Vector3(0, 0.02, 8), Vector3(20, 0.15, 16), Color(0.29, 0.31, 0.33))
	for x in [-9.0, 9.0]:
		_box(self, Vector3(x, 3.0, 8), Vector3(0.25, 6, 16), Color(0.16, 0.18, 0.21))

func _make_truck() -> void:
	truck = Node3D.new()
	truck.position = Vector3(0, 0.0, 7)
	add_child(truck)
	body = Node3D.new()
	truck.add_child(body)
	var blue := Color(0.07, 0.25, 0.52)
	_box(body, Vector3(0, 1.45, 0), Vector3(2.15, 0.68, 4.5), blue)
	_box(body, Vector3(0, 2.15, -0.65), Vector3(2.0, 1.15, 2.0), Color(0.08, 0.29, 0.56))
	_box(body, Vector3(0, 1.95, 1.42), Vector3(2.05, 0.8, 1.5), blue)
	_box(body, Vector3(0, 2.02, -1.68), Vector3(1.88, 0.72, 0.08), Color(0.12, 0.15, 0.18))
	_box(body, Vector3(0, 1.22, -2.28), Vector3(2.18, 0.22, 0.12), Color(0.65, 0.68, 0.7))
	_box(body, Vector3(0, 1.16, 2.28), Vector3(2.2, 0.25, 0.16), Color(0.65, 0.68, 0.7))
	for x in [-0.72, 0.72]:
		_box(body, Vector3(x, 2.18, -1.68), Vector3(0.48, 0.46, 0.06), Color(0.45, 0.72, 0.85))
		_box(body, Vector3(x, 1.55, -2.32), Vector3(0.42, 0.22, 0.08), Color(0.95, 0.94, 0.75))
		_box(body, Vector3(x, 1.45, 2.37), Vector3(0.4, 0.22, 0.08), Color(0.8, 0.08, 0.04))
	for x in [-1.12, 1.12]:
		for z in [-1.48, 1.48]:
			var wheel := MeshInstance3D.new()
			var mesh := CylinderMesh.new()
			mesh.top_radius = 0.62
			mesh.bottom_radius = 0.62
			mesh.height = 0.42
			wheel.mesh = mesh
			wheel.rotation.z = PI / 2
			wheel.position = Vector3(x, 0.85, z)
			var tire_mat := StandardMaterial3D.new()
			tire_mat.albedo_color = Color(0.035, 0.04, 0.045)
			tire_mat.roughness = 0.92
			wheel.material_override = tire_mat
			truck.add_child(wheel)
			wheels.append(wheel)
			var rim := MeshInstance3D.new()
			var rim_mesh := CylinderMesh.new()
			rim_mesh.top_radius = 0.34
			rim_mesh.bottom_radius = 0.34
			rim_mesh.height = 0.44
			rim.mesh = rim_mesh
			rim.rotation.z = PI / 2
			rim.position = Vector3(x * 1.012, 0.85, z)
			var chrome := StandardMaterial3D.new()
			chrome.albedo_color = Color(0.76, 0.79, 0.84) if wheel_style == 0 else Color(0.12, 0.13, 0.15)
			chrome.metallic = 0.9
			chrome.roughness = 0.18
			rim.material_override = chrome
			truck.add_child(rim)

func _make_camera() -> void:
	camera = Camera3D.new()
	camera.position = Vector3(0, 5, 15)
	camera.rotation_degrees = Vector3(-14, 0, 0)
	camera.current = true
	add_child(camera)

func _make_ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var panel := ColorRect.new()
	panel.color = Color(0.025, 0.035, 0.05, 0.78)
	panel.position = Vector2(18, 18)
	panel.size = Vector2(500, 112)
	layer.add_child(panel)
	hud = Label.new()
	hud.position = Vector2(34, 26)
	hud.add_theme_font_size_override("font_size", 30)
	hud.text = "TRUCK LIFE 3D"
	panel.add_child(hud)
	speed_label = Label.new()
	speed_label.position = Vector2(34, 65)
	speed_label.add_theme_font_size_override("font_size", 23)
	panel.add_child(speed_label)
	status_label = Label.new()
	status_label.position = Vector2(20, 145)
	status_label.add_theme_font_size_override("font_size", 20)
	layer.add_child(status_label)
	_button(layer, "DRIVE", Vector2(-190, -90), Vector2(160, 66), _start_drive)
	_button(layer, "GARAGE", Vector2(-365, -90), Vector2(150, 66), _enter_garage)
	_button(layer, "LIFT +", Vector2(20, -90), Vector2(135, 60), _raise_lift)
	_button(layer, "RIMS", Vector2(165, -90), Vector2(120, 60), _change_rims)
	_button(layer, "GAS", Vector2(-185, -180), Vector2(140, 75), func(): gas_pressed = true, func(): gas_pressed = false)
	_button(layer, "BRAKE", Vector2(-340, -180), Vector2(140, 75), func(): brake_pressed = true, func(): brake_pressed = false)
	_button(layer, "◀", Vector2(25, -180), Vector2(90, 75), func(): left_pressed = true, func(): left_pressed = false)
	_button(layer, "▶", Vector2(125, -180), Vector2(90, 75), func(): right_pressed = true, func(): right_pressed = false)

func _button(parent: Control, caption: String, offset: Vector2, size: Vector2, action: Callable, release_action: Callable = Callable()) -> void:
	var b := Button.new()
	b.text = caption
	b.size = size
	b.anchor_left = 1.0
	b.anchor_right = 1.0
	b.anchor_top = 1.0
	b.anchor_bottom = 1.0
	b.position = offset
	b.add_theme_font_size_override("font_size", 20)
	b.add_theme_color_override("font_color", Color.WHITE)
	b.add_theme_stylebox_override("normal", _button_style(Color(0.06, 0.19, 0.34, 0.94)))
	b.add_theme_stylebox_override("pressed", _button_style(Color(0.12, 0.42, 0.68, 1)))
	b.pressed.connect(action)
	if release_action.is_valid():
		b.button_down.connect(action)
		b.button_up.connect(release_action)
	parent.add_child(b)

func _button_style(color: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.corner_radius_top_left = 12
	style.corner_radius_top_right = 12
	style.corner_radius_bottom_left = 12
	style.corner_radius_bottom_right = 12
	style.border_width_bottom = 2
	style.border_color = Color(0.32, 0.56, 0.76)
	return style

func _box(parent: Node3D, pos: Vector3, size: Vector3, color: Color) -> MeshInstance3D:
	var item := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	item.mesh = mesh
	item.position = pos
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.metallic = 0.35 if color.r > 0.5 else 0.08
	mat.roughness = 0.48
	item.material_override = mat
	parent.add_child(item)
	return item

func _drive(delta: float) -> void:
	var throttle := Input.is_action_pressed("accelerate") or gas_pressed
	var braking := Input.is_action_pressed("brake") or brake_pressed
	var left := Input.is_action_pressed("steer_left") or left_pressed
	var right := Input.is_action_pressed("steer_right") or right_pressed
	if throttle:
		speed = move_toward(speed, 18.0, delta * 7.0)
	elif braking:
		speed = move_toward(speed, 0.0, delta * 15.0)
	else:
		speed = move_toward(speed, 0.0, delta * 2.0)
	steering = lerp(steering, float(right) - float(left), delta * 5.0)
	truck.rotation.y -= steering * delta * clamp(abs(speed) / 9.0, 0.0, 1.0)
	truck.translate(Vector3(0, 0, -speed * delta))
	for wheel in wheels:
		wheel.rotate_x(speed * delta * 1.8)
	course_time += delta if abs(speed) > 0.5 else 0.0
	if truck.position.z < -47:
		truck.position.z = 7
		truck.position.x = 0
		speed = 0
		_set_status("TRAIL COMPLETE! RUN IT AGAIN")

func _follow_camera(delta: float) -> void:
	var target := truck.global_position + Vector3(0, 5.5, 9.5).rotated(Vector3.UP, truck.rotation.y)
	camera.global_position = camera.global_position.lerp(target, delta * 3.5)
	camera.look_at(truck.global_position + Vector3(0, 1.1, 0), Vector3.UP)

func _start_drive() -> void:
	in_garage = false
	_set_status("OFF-ROAD CHALLENGE  •  FOLLOW THE TRAIL")

func _enter_garage() -> void:
	in_garage = true
	speed = 0
	truck.position = Vector3(0, 0, 7)
	truck.rotation = Vector3.ZERO
	_set_status("GARAGE  •  CUSTOMIZE YOUR BUILD")

func _raise_lift() -> void:
	lift_level = (lift_level % 4) + 1
	for wheel in wheels:
		wheel.position.y = 0.85 + float(lift_level - 1) * 0.12
	body.position.y = float(lift_level - 1) * 0.12
	_set_status("LIFT HEIGHT: LEVEL %d" % lift_level)

func _change_rims() -> void:
	wheel_style = 1 - wheel_style
	for child in truck.get_children():
		if child is MeshInstance3D and child.mesh is CylinderMesh and child.mesh.top_radius < 0.5:
			var mat := StandardMaterial3D.new()
			mat.albedo_color = Color(0.12, 0.13, 0.15) if wheel_style == 1 else Color(0.76, 0.79, 0.84)
			mat.metallic = 0.9
			mat.roughness = 0.18
			child.material_override = mat
	_set_status("RIMS: %s" % ("BLACKOUT" if wheel_style == 1 else "DEEP-DISH CHROME"))

func _set_status(message: String) -> void:
	if is_instance_valid(status_label):
		status_label.text = message

func _update_hud() -> void:
	if is_instance_valid(speed_label):
		speed_label.text = "SPEED  %03d MPH     LIFT  %d" % [int(abs(speed) * 3.2), lift_level]
