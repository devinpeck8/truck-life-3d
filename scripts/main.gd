extends Node3D

var truck: Node3D
var camera: Camera3D
var speed := 0.0
var lift := 1
var chrome := true
var driving := false
var gas := false
var brake := false
var left := false
var right := false
var status_label: Label
var speed_label: Label
var body_mesh: MeshInstance3D
var tires: Array[MeshInstance3D] = []

func _ready():
	make_world()
	make_truck()
	make_camera()
	make_ui()

func _process(delta):
	if driving:
		var throttle = gas or Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP)
		var stopping = brake or Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN)
		var steer = float(right or Input.is_key_pressed(KEY_D)) - float(left or Input.is_key_pressed(KEY_A))
		speed = move_toward(speed, 17.0 if throttle else 0.0, delta * (7.0 if throttle else 13.0 if stopping else 2.0))
		truck.rotation.y -= steer * delta * clamp(speed / 8.0, 0.0, 1.0)
		truck.translate(Vector3(0, 0, -speed * delta))
		for tire in tires:
			tire.rotate_x(speed * delta * 1.7)
		if truck.position.z < -45:
			truck.position = Vector3(0, 0, 7)
			speed = 0
			status_label.text = "TRAIL COMPLETE!"
		var target = truck.global_position + Vector3(0, 5, 9).rotated(Vector3.UP, truck.rotation.y)
		camera.global_position = camera.global_position.lerp(target, delta * 3)
		camera.look_at(truck.global_position + Vector3(0, 1, 0))
	else:
		truck.rotation.y = lerp_angle(truck.rotation.y, 0.35, delta)
	speed_label.text = "SPEED  %03d MPH     LIFT %d" % [int(speed * 3.2), lift]

func box(parent: Node3D, pos: Vector3, size: Vector3, color: Color) -> MeshInstance3D:
	var m = MeshInstance3D.new()
	var mesh = BoxMesh.new()
	mesh.size = size
	m.mesh = mesh
	m.position = pos
	var mat = StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.48
	mat.metallic = 0.25
	m.material_override = mat
	parent.add_child(m)
	return m

func make_world():
	var ground = box(self, Vector3(0,-0.55,0), Vector3(100,1,100), Color(0.24,0.33,0.21))
	box(self, Vector3(0,-0.02,-15), Vector3(8,0.12,75), Color(0.43,0.31,0.19))
	for i in range(8):
		box(self, Vector3(5 if i % 2 == 0 else -5,0.3,-8-i*8), Vector3(1.8,0.6,1.8), Color(0.3,0.29,0.26))
	var light = DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-48,-32,0)
	light.shadow_enabled = true
	add_child(light)
	var world = WorldEnvironment.new()
	var env = Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky = Sky.new()
	var sky_mat = ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.18,0.39,0.63)
	sky_mat.sky_horizon_color = Color(0.7,0.8,0.85)
	sky.sky_material = sky_mat
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.7,0.75,0.82)
	world.environment = env
	add_child(world)

func make_truck():
	truck = Node3D.new()
	truck.position = Vector3(0,0,7)
	add_child(truck)
	body_mesh = box(truck, Vector3(0,1.45,0), Vector3(2.15,0.68,4.5), Color(0.06,0.22,0.48))
	box(truck, Vector3(0,2.15,-0.65), Vector3(2,1.15,2), Color(0.08,0.3,0.58))
	box(truck, Vector3(0,1.95,1.42), Vector3(2.05,0.8,1.5), Color(0.06,0.22,0.48))
	box(truck, Vector3(0,2.02,-1.68), Vector3(1.85,0.72,0.07), Color(0.12,0.16,0.2))
	for x in [-0.72,0.72]:
		box(truck, Vector3(x,2.18,-1.68), Vector3(0.48,0.46,0.06), Color(0.4,0.7,0.85))
		box(truck, Vector3(x,1.55,-2.32), Vector3(0.42,0.22,0.08), Color(0.95,0.94,0.75))
	for x in [-1.12,1.12]:
		for z in [-1.48,1.48]:
			var tire = MeshInstance3D.new()
			var mesh = CylinderMesh.new()
			mesh.top_radius = 0.62
			mesh.bottom_radius = 0.62
			mesh.height = 0.42
			tire.mesh = mesh
			tire.rotation.z = PI/2
			tire.position = Vector3(x,0.85,z)
			var tm = StandardMaterial3D.new()
			tm.albedo_color = Color(0.025,0.03,0.035)
			tire.material_override = tm
			truck.add_child(tire)
			tires.append(tire)
			var rim = MeshInstance3D.new()
			var rm = CylinderMesh.new()
			rm.top_radius = 0.34
			rm.bottom_radius = 0.34
			rm.height = 0.44
			rim.mesh = rm
			rim.rotation.z = PI/2
			rim.position = Vector3(x*1.01,0.85,z)
			rim.material_override = rim_material()
			truck.add_child(rim)

func rim_material():
	var mat = StandardMaterial3D.new()
	mat.albedo_color = Color(0.78,0.8,0.85) if chrome else Color(0.1,0.11,0.13)
	mat.metallic = 0.95
	mat.roughness = 0.16
	return mat

func make_camera():
	camera = Camera3D.new()
	camera.position = Vector3(0,5,15)
	camera.rotation_degrees = Vector3(-14,0,0)
	camera.current = true
	add_child(camera)

func make_ui():
	var ui = CanvasLayer.new()
	add_child(ui)
	var panel = ColorRect.new()
	panel.color = Color(0.02,0.03,0.05,0.8)
	panel.position = Vector2(16,16)
	panel.size = Vector2(480,105)
	ui.add_child(panel)
	var title = Label.new()
	title.text = "TRUCK LIFE 3D"
	title.position = Vector2(14,6)
	title.add_theme_font_size_override("font_size",30)
	panel.add_child(title)
	speed_label = Label.new()
	speed_label.position = Vector2(14,52)
	speed_label.add_theme_font_size_override("font_size",22)
	panel.add_child(speed_label)
	status_label = Label.new()
	status_label.position = Vector2(20,130)
	status_label.add_theme_font_size_override("font_size",19)
	ui.add_child(status_label)
	button(ui,"DRIVE",Vector2(-190,-85),Vector2(160,64),_on_drive)
	button(ui,"GARAGE",Vector2(-365,-85),Vector2(150,64),_on_garage)
	button(ui,"LIFT +",Vector2(20,-85),Vector2(130,60),_on_lift)
	button(ui,"RIMS",Vector2(160,-85),Vector2(120,60),_on_rims)
	button(ui,"GAS",Vector2(-180,-170),Vector2(135,70),_gas_down,_gas_up)
	button(ui,"BRAKE",Vector2(-330,-170),Vector2(135,70),_brake_down,_brake_up)
	button(ui,"◀",Vector2(20,-170),Vector2(85,70),_left_down,_left_up)
	button(ui,"▶",Vector2(115,-170),Vector2(85,70),_right_down,_right_up)
	status_label.text = "WELCOME • BUILD YOUR TRUCK"

func _on_drive():
	driving = true
	status_label.text = "OFF-ROAD CHALLENGE"

func _on_garage():
	driving = false
	speed = 0
	truck.position = Vector3(0,0,7)
	status_label.text = "GARAGE"

func _on_lift():
	lift = lift % 4 + 1
	body_mesh.position.y = 1.45 + float(lift - 1) * 0.13
	for tire in tires:
		tire.position.y = 0.85 + float(lift - 1) * 0.13
	status_label.text = "SUSPENSION LIFT LEVEL %d" % lift

func _on_rims():
	chrome = not chrome
	for child in truck.get_children():
		if child is MeshInstance3D and child.mesh is CylinderMesh and child.mesh.top_radius < 0.5:
			child.material_override = rim_material()
	status_label.text = "CHROME RIMS" if chrome else "BLACKOUT RIMS"

func _gas_down(): gas = true
func _gas_up(): gas = false
func _brake_down(): brake = true
func _brake_up(): brake = false
func _left_down(): left = true
func _left_up(): left = false
func _right_down(): right = true
func _right_up(): right = false

func button(parent, label, offset, size, down: Callable, up: Callable = Callable()):
	var b = Button.new()
	b.text = label
	b.size = size
	b.position = offset
	b.anchor_left = 1
	b.anchor_right = 1
	b.anchor_top = 1
	b.anchor_bottom = 1
	b.add_theme_font_size_override("font_size",20)
	var style = StyleBoxFlat.new()
	style.bg_color = Color(0.05,0.2,0.36,0.95)
	style.set_corner_radius_all(12)
	b.add_theme_stylebox_override("normal",style)
	if up.is_valid():
		b.button_down.connect(down)
		b.button_up.connect(up)
	else:
		b.pressed.connect(down)
	parent.add_child(b)
