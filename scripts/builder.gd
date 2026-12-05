extends Node3D

const Compatibility = preload("res://scripts/compatibility.gd")
const RetailerPriceClient = preload("res://scripts/retailer_prices.gd")

const CATALOG := {
	"CPU": [
		{"name":"AMD Ryzen 7 7800X3D", "price":349.99, "brand":"AMD"},
		{"name":"AMD Ryzen 9 9950X", "price":599.99, "brand":"AMD"},
		{"name":"Intel Core i7-14700K", "price":379.99, "brand":"Intel"}
	],
	"GPU": [
		{"name":"NVIDIA GeForce RTX 4070 SUPER", "price":599.99, "brand":"NVIDIA"},
		{"name":"NVIDIA GeForce RTX 4080 SUPER", "price":999.99, "brand":"NVIDIA"},
		{"name":"AMD Radeon RX 7900 XTX", "price":899.99, "brand":"AMD"}
	],
	"RAM": [
		{"name":"Corsair Vengeance 32GB DDR5", "price":109.99, "brand":"Corsair"},
		{"name":"G.Skill Trident Z5 RGB 64GB", "price":189.99, "brand":"G.Skill"}
	],
	"Motherboard": [
		{"name":"ASUS ROG STRIX B650E-F", "price":279.99, "brand":"ASUS"},
		{"name":"MSI MAG Z790 TOMAHAWK", "price":259.99, "brand":"MSI"}
	],
	"Storage": [
		{"name":"Samsung 990 PRO 2TB NVMe", "price":169.99, "brand":"Samsung"},
		{"name":"WD_BLACK SN850X 1TB NVMe", "price":99.99, "brand":"Western Digital"}
	],
	"Cooling": [
		{"name":"NZXT Kraken 360 RGB", "price":199.99, "brand":"NZXT"},
		{"name":"Noctua NH-D15 chromax.black", "price":119.99, "brand":"Noctua"}
	],
	"Fans": [
		{"name":"Lian Li UNI FAN SL-INF 120 (3-pack)", "price":89.99, "brand":"Lian Li"},
		{"name":"Corsair iCUE AF120 RGB ELITE (3-pack)", "price":79.99, "brand":"Corsair"}
	],
	"Case": [
		{"name":"Lian Li O11 Dynamic EVO", "price":159.99, "brand":"Lian Li"},
		{"name":"NZXT H9 Flow", "price":159.99, "brand":"NZXT"},
		{"name":"Corsair 5000D Airflow", "price":149.99, "brand":"Corsair"}
	],
	"PSU": [
		{"name":"Corsair RM850x 850W Gold", "price":139.99, "brand":"Corsair"},
		{"name":"be quiet! Pure Power 12 M 1000W", "price":159.99, "brand":"be quiet!"}
	]
}

var selected := {}
var category := "GPU"
var powered_on := false
var installed_nodes := {}
var case_root: Node3D
var parts_root: Node3D
var case_fan_node: Node3D
var rgb_lights: Array[OmniLight3D] = []
var status_label: Label
var total_label: Label
var parts_list: VBoxContainer
var compatibility_label: Label
var compatibility_checker = Compatibility.new()
var retailer_client
var live_prices := {}
var price_fetch_button: Button
var price_status_label: Label
var option_button: OptionButton
var category_button: OptionButton
var install_button: Button
var power_button: Button
var turntable := 0.0
var dragging := false
var last_touch := Vector2.ZERO
var active_touches := {}
var pinch_distance := 0.0
var currency_code := "GBP"
var fx_rates := {"USD": 1.0}
var currency_button: OptionButton
var fx_status: Label
var fx_request: HTTPRequest
var fx_refresh_timer: Timer
const CURRENCIES := {"USD":"$", "GBP":"£", "EUR":"€", "CAD":"C$", "AUD":"A$", "NZD":"NZ$", "JPY":"¥", "CHF":"CHF ", "INR":"₹", "PLN":"zł "}

func _ready() -> void:
	for key in CATALOG:
		selected[key] = 0
	_build_world()
	_build_ui()
	_setup_exchange_rates()
	_setup_retailer_prices()
	_refresh_ui()
	_install_all_visuals()

func _build_world() -> void:
	var world_env := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.018, 0.025, 0.045)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.55, 0.62, 0.8)
	env.ambient_light_energy = 0.7
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	world_env.environment = env
	add_child(world_env)

	var camera := Camera3D.new()
	camera.position = Vector3(4.2, 3.0, 6.8)
	camera.look_at(Vector3(0, 1.35, 0), Vector3.UP)
	camera.fov = 42
	add_child(camera)
	camera.current = true

	var key_light := DirectionalLight3D.new()
	key_light.rotation_degrees = Vector3(-38, -28, 0)
	key_light.light_energy = 1.4
	key_light.shadow_enabled = true
	add_child(key_light)

	var fill := OmniLight3D.new()
	fill.position = Vector3(-3, 3, 2)
	fill.light_color = Color(0.18, 0.42, 1.0)
	fill.light_energy = 2.0
	fill.omni_range = 8
	add_child(fill)

	var floor := MeshInstance3D.new()
	var floor_mesh := PlaneMesh.new()
	floor_mesh.size = Vector2(30, 30)
	floor.mesh = floor_mesh
	floor.position.y = -0.03
	var floor_mat := StandardMaterial3D.new()
	floor_mat.albedo_color = Color(0.035, 0.045, 0.07)
	floor_mat.metallic = 0.35
	floor_mat.roughness = 0.28
	floor.material_override = floor_mat
	add_child(floor)

	case_root = Node3D.new()
	case_root.position = Vector3(0, 0.05, 0)
	add_child(case_root)
	parts_root = Node3D.new()
	case_root.add_child(parts_root)
	_make_case()

func _make_case() -> void:
	for light in rgb_lights.duplicate():
		if is_instance_valid(light) and light.get_parent() == case_root:
			rgb_lights.erase(light)
	for child in case_root.get_children():
		if child != parts_root:
			child.queue_free()
	var selected_case_name := str(CATALOG["Case"][int(selected["Case"])].name)
	if _load_product_model(case_root, "Case", selected_case_name, Vector3.ZERO, Vector3.ONE) != null:
		installed_nodes["Case"] = case_root
		return
	var frame_mat := _mat(Color(0.055, 0.065, 0.085), 0.72, 0.25)
	var glass_mat := _mat(Color(0.12, 0.2, 0.3, 0.12), 0.25, 0.08, true)
	_box(case_root, Vector3(2.25, 0.08, 1.25), Vector3(0, 0.08, 0), frame_mat)
	_box(case_root, Vector3(2.25, 0.08, 1.25), Vector3(0, 2.85, 0), frame_mat)
	_box(case_root, Vector3(0.08, 2.85, 1.25), Vector3(-1.08, 1.48, 0), frame_mat)
	_box(case_root, Vector3(0.08, 2.85, 1.25), Vector3(1.08, 1.48, 0), frame_mat)
	_box(case_root, Vector3(2.25, 2.85, 0.07), Vector3(0, 1.48, -0.59), frame_mat)
	_box(case_root, Vector3(2.16, 2.68, 0.018), Vector3(0, 1.48, 0.635), glass_mat)
	_box(case_root, Vector3(2.25, 0.05, 1.25), Vector3(0, 0.02, 0), _mat(Color(0.12, 0.14, 0.19), 0.8, 0.2))
	case_fan_node = _make_fan(case_root, Vector3(-0.72, 1.65, 0.54), 0.42)
	_make_fan(case_root, Vector3(-0.72, 0.85, 0.54), 0.42)
	_make_fan(case_root, Vector3(0.72, 1.65, 0.54), 0.42)
	_make_fan(case_root, Vector3(0.72, 0.85, 0.54), 0.42)
	installed_nodes["Case"] = case_root

func _load_product_model(parent: Node3D, category_name: String, product_name: String, pos: Vector3, model_scale: Vector3) -> Node3D:
	var slug := product_name.to_lower().replace(" ", "_").replace("-", "_").replace("/", "_").replace("(", "").replace(")", "").replace(".", "").replace("!", "").replace(",", "").replace(":", "")
	var model_path := "res://assets/models/%s/%s.glb" % [category_name.to_lower(), slug]
	if not ResourceLoader.exists(model_path):
		return null
	var packed := load(model_path) as PackedScene
	if packed == null:
		return null
	var instance := packed.instantiate() as Node3D
	if instance == null:
		return null
	instance.position = pos
	instance.scale = model_scale
	parent.add_child(instance)
	return instance

func _mat(color: Color, metallic: float = 0.0, roughness: float = 0.5, transparent: bool = false) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.metallic = metallic
	m.roughness = roughness
	if transparent:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return m

func _box(parent: Node3D, size: Vector3, pos: Vector3, material: Material) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	node.mesh = mesh
	node.position = pos
	node.material_override = material
	parent.add_child(node)
	return node

func _make_fan(parent: Node3D, pos: Vector3, radius: float) -> MeshInstance3D:
	var ring := MeshInstance3D.new()
	var cylinder := CylinderMesh.new()
	cylinder.top_radius = radius
	cylinder.bottom_radius = radius
	cylinder.height = 0.07
	ring.mesh = cylinder
	ring.position = pos
	ring.rotation_degrees.x = 90
	ring.material_override = _mat(Color(0.025, 0.03, 0.045), 0.55, 0.25)
	parent.add_child(ring)
	var hub := MeshInstance3D.new()
	var hub_mesh := CylinderMesh.new()
	hub_mesh.top_radius = radius * 0.23
	hub_mesh.bottom_radius = radius * 0.23
	hub_mesh.height = 0.09
	hub.mesh = hub_mesh
	hub.position = pos + Vector3(0, 0, 0.045)
	hub.rotation_degrees.x = 90
	hub.material_override = _mat(Color(0.12, 0.14, 0.2), 0.6, 0.2)
	parent.add_child(hub)
	var glow := OmniLight3D.new()
	glow.position = pos + Vector3(0, 0, 0.22)
	glow.light_color = Color(0.05, 0.45, 1.0)
	glow.light_energy = 0.0
	glow.omni_range = 1.2
	parent.add_child(glow)
	rgb_lights.append(glow)
	return ring

func _install_all_visuals() -> void:
	for n in parts_root.get_children():
		n.queue_free()
	installed_nodes.clear()
	_make_motherboard()
	_make_cpu()
	_make_gpu()
	_make_ram()
	_make_cooling()
	_make_storage()
	_make_psu()
	_make_case_fans()

func _make_motherboard() -> void:
	var board_name := str(CATALOG["Motherboard"][int(selected["Motherboard"])].name)
	var imported := _load_product_model(parts_root, "Motherboard", board_name, Vector3(-0.15, 1.48, -0.43), Vector3.ONE)
	if imported != null:
		installed_nodes["Motherboard"] = imported
		return
	var board := _box(parts_root, Vector3(1.45, 1.85, 0.08), Vector3(-0.15, 1.48, -0.43), _mat(Color(0.025, 0.12, 0.09), 0.35, 0.5))
	installed_nodes["Motherboard"] = board
	_box(parts_root, Vector3(0.42, 0.42, 0.11), Vector3(-0.35, 2.12, -0.32), _mat(Color(0.2, 0.22, 0.28), 0.8, 0.25))
func _make_cpu() -> void:
	var cpu_name := str(CATALOG["CPU"][int(selected["CPU"])].name)
	var imported := _load_product_model(parts_root, "CPU", cpu_name, Vector3(-0.35, 2.12, -0.24), Vector3.ONE)
	if imported != null:
		installed_nodes["CPU"] = imported
		return
	var cpu := _box(parts_root, Vector3(0.48, 0.42, 0.1), Vector3(-0.35, 2.12, -0.24), _mat(Color(0.07, 0.09, 0.13), 0.4, 0.3))
	installed_nodes["CPU"] = cpu

func _make_gpu() -> void:
	var model_name := str(CATALOG["GPU"][int(selected["GPU"])].name)
	var imported := _load_product_model(parts_root, "GPU", model_name, Vector3(0.05, 1.35, 0.05), Vector3.ONE)
	if imported != null:
		installed_nodes["GPU"] = imported
		return
	var brand := str(CATALOG["GPU"][int(selected["GPU"])].brand)
	var fan_count := 2 if model_name.contains("4070") else 3
	var gpu_length := 1.34 if fan_count == 2 else 1.62
	var gpu := _box(parts_root, Vector3(gpu_length, 0.32, 0.48), Vector3(0.05, 1.35, 0.05), _mat(Color(0.075, 0.085, 0.11), 0.72, 0.24))
	installed_nodes["GPU"] = gpu
	for i in range(fan_count):
		var spacing := gpu_length / float(fan_count)
		_make_fan(parts_root, Vector3(0.05 - gpu_length * 0.5 + spacing * (float(i) + 0.5), 1.36, 0.31), 0.13)
	_box(parts_root, Vector3(gpu_length * 0.9, 0.035, 0.025), Vector3(0.05, 1.55, 0.3), _mat(Color(0.1, 0.55, 1.0), 0.4, 0.2))
	_add_3d_label(parts_root, brand.to_upper(), Vector3(0.05, 1.12, 0.31), 0.006, Color(0.78, 0.86, 1.0))

func _make_ram() -> void:
	var ram_name := str(CATALOG["RAM"][int(selected["RAM"])].name)
	var imported := _load_product_model(parts_root, "RAM", ram_name, Vector3(0.32, 1.95, -0.25), Vector3.ONE)
	if imported != null:
		installed_nodes["RAM"] = imported
		return
	for i in range(2):
		var ram := _box(parts_root, Vector3(0.13, 0.78, 0.12), Vector3(0.32 + i * 0.22, 1.95, -0.25), _mat(Color(0.08, 0.1, 0.16), 0.55, 0.25))
		if i == 0:
			installed_nodes["RAM"] = ram
		_box(parts_root, Vector3(0.12, 0.06, 0.13), ram.position + Vector3(0, 0.38, 0), _mat(Color(0.05, 0.55, 1.0), 0.2, 0.2))

func _make_cooling() -> void:
	var model_name := str(CATALOG["Cooling"][int(selected["Cooling"])].name)
	var imported := _load_product_model(parts_root, "Cooling", model_name, Vector3(-0.35, 2.12, -0.08), Vector3.ONE)
	if imported != null:
		installed_nodes["Cooling"] = imported
		return
	if model_name.contains("Kraken"):
		var radiator := _box(parts_root, Vector3(1.48, 0.18, 0.28), Vector3(-0.1, 2.58, -0.4), _mat(Color(0.055, 0.065, 0.08), 0.72, 0.28))
		installed_nodes["Cooling"] = radiator
		for i in range(3):
			_make_fan(parts_root, Vector3(-0.58 + i * 0.48, 2.58, -0.18), 0.18)
		_box(parts_root, Vector3(0.42, 0.42, 0.2), Vector3(-0.35, 2.12, -0.02), _mat(Color(0.09, 0.1, 0.13), 0.75, 0.22))
		_add_3d_label(parts_root, "NZXT", Vector3(-0.53, 2.06, 0.095), 0.006, Color(0.85, 0.9, 1.0))
	else:
		var tower := _box(parts_root, Vector3(0.48, 0.72, 0.42), Vector3(-0.35, 2.12, -0.1), _mat(Color(0.72, 0.74, 0.76), 0.45, 0.35))
		installed_nodes["Cooling"] = tower
		for i in range(7):
			_box(parts_root, Vector3(0.56, 0.035, 0.46), Vector3(-0.35, 1.84 + i * 0.09, -0.1), _mat(Color(0.62, 0.65, 0.68), 0.7, 0.3))
		_make_fan(parts_root, Vector3(-0.35, 2.12, 0.17), 0.2)
		_add_3d_label(parts_root, "NOCTUA", Vector3(-0.55, 2.04, 0.3), 0.005, Color(0.32, 0.2, 0.1))

func _add_3d_label(parent: Node3D, text_value: String, pos: Vector3, pixel_size: float, tint: Color) -> void:
	var label := Label3D.new()
	label.text = text_value
	label.position = pos
	label.pixel_size = pixel_size
	label.modulate = tint
	label.shaded = true
	parent.add_child(label)

func _make_storage() -> void:
	var storage_name := str(CATALOG["Storage"][int(selected["Storage"])].name)
	var imported := _load_product_model(parts_root, "Storage", storage_name, Vector3(0.58, 0.82, -0.26), Vector3.ONE)
	if imported != null:
		installed_nodes["Storage"] = imported
		return
	var drive := _box(parts_root, Vector3(0.48, 0.12, 0.18), Vector3(0.58, 0.82, -0.26), _mat(Color(0.13, 0.15, 0.19), 0.8, 0.25))
	installed_nodes["Storage"] = drive

func _make_psu() -> void:
	var psu_name := str(CATALOG["PSU"][int(selected["PSU"])].name)
	var imported := _load_product_model(parts_root, "PSU", psu_name, Vector3(0.48, 0.34, -0.08), Vector3.ONE)
	if imported != null:
		installed_nodes["PSU"] = imported
		return
	var psu := _box(parts_root, Vector3(0.82, 0.42, 0.72), Vector3(0.48, 0.34, -0.08), _mat(Color(0.045, 0.05, 0.07), 0.65, 0.3))
	installed_nodes["PSU"] = psu

func _make_case_fans() -> void:
	var fan_name := str(CATALOG["Fans"][int(selected["Fans"])].name)
	var imported := _load_product_model(parts_root, "Fans", fan_name, Vector3.ZERO, Vector3.ONE)
	installed_nodes["Fans"] = imported if imported != null else case_fan_node
	installed_nodes["Case"] = case_root

func _build_ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(root)

	var header := _panel(root, Vector2(24, 24), Vector2(1032, 170))
	var title := Label.new()
	title.text = "PC BUILDER  /  STUDIO"
	title.add_theme_font_size_override("font_size", 28)
	title.add_theme_color_override("font_color", Color(0.45, 0.78, 1.0))
	title.position = Vector2(20, 14)
	title.size = Vector2(700, 42)
	header.add_child(title)
	var currency_caption := Label.new()
	currency_caption.text = "CURRENCY"
	currency_caption.position = Vector2(690, 24)
	currency_caption.size = Vector2(270, 26)
	currency_caption.add_theme_font_size_override("font_size", 13)
	currency_caption.add_theme_color_override("font_color", Color(0.6, 0.66, 0.78))
	header.add_child(currency_caption)
	currency_button = OptionButton.new()
	currency_button.position = Vector2(690, 52)
	currency_button.size = Vector2(300, 44)
	for code in CURRENCIES.keys():
		currency_button.add_item(code)
	currency_button.select(1)
	currency_button.item_selected.connect(_on_currency_changed)
	header.add_child(currency_button)
	fx_status = Label.new()
	fx_status.text = "FX: loading reference rates…"
	fx_status.position = Vector2(690, 102)
	fx_status.size = Vector2(300, 28)
	fx_status.add_theme_font_size_override("font_size", 12)
	fx_status.add_theme_color_override("font_color", Color(0.55, 0.68, 0.82))
	header.add_child(fx_status)

	var subtitle := Label.new()
	subtitle.text = "DESIGN YOUR DREAM RIG"
	subtitle.add_theme_font_size_override("font_size", 15)
	subtitle.add_theme_color_override("font_color", Color(0.6, 0.66, 0.78))
	subtitle.position = Vector2(22, 55)
	header.add_child(subtitle)
	total_label = Label.new()
	total_label.position = Vector2(22, 88)
	total_label.size = Vector2(500, 48)
	total_label.add_theme_font_size_override("font_size", 25)
	total_label.add_theme_color_override("font_color", Color(0.35, 0.95, 0.72))
	header.add_child(total_label)

	var bottom := _panel(root, Vector2(24, -580), Vector2(-24, -24))
	bottom.anchor_top = 1.0
	bottom.anchor_bottom = 1.0
	bottom.offset_top = -580
	bottom.offset_bottom = -24
	bottom.size_flags_vertical = Control.SIZE_SHRINK_END

	var cat_label := _label(bottom, "COMPONENT CATEGORY", Vector2(18, 14), 14)
	category_button = OptionButton.new()
	category_button.position = Vector2(18, 40)
	category_button.size = Vector2(470, 54)
	for key in CATALOG:
		category_button.add_item(key)
	category_button.item_selected.connect(_on_category_changed)
	bottom.add_child(category_button)

	var part_label := _label(bottom, "SELECT YOUR PART", Vector2(18, 105), 14)
	option_button = OptionButton.new()
	option_button.position = Vector2(18, 131)
	option_button.size = Vector2(470, 54)
	option_button.item_selected.connect(_on_part_changed)
	bottom.add_child(option_button)

	install_button = Button.new()
	install_button.text = "＋  INSTALL COMPONENT"
	install_button.position = Vector2(18, 198)
	install_button.size = Vector2(470, 58)
	install_button.add_theme_font_size_override("font_size", 18)
	install_button.pressed.connect(_on_install)
	bottom.add_child(install_button)

	power_button = Button.new()
	power_button.text = "⏻  POWER ON"
	power_button.position = Vector2(18, 266)
	power_button.size = Vector2(225, 58)
	power_button.add_theme_font_size_override("font_size", 17)
	power_button.pressed.connect(_toggle_power)
	bottom.add_child(power_button)

	var reset_button := Button.new()
	reset_button.text = "↻  RESET BUILD"
	reset_button.position = Vector2(260, 266)
	reset_button.size = Vector2(228, 58)
	reset_button.pressed.connect(_reset_build)
	bottom.add_child(reset_button)

	status_label = _label(bottom, "DRAG TO ROTATE  •  PINCH/SCROLL TO ZOOM", Vector2(18, 338), 13)
	status_label.add_theme_color_override("font_color", Color(0.55, 0.68, 0.82))
	price_fetch_button = Button.new()
	price_fetch_button.text = "FETCH LIVE UK RETAILER PRICES"
	price_fetch_button.position = Vector2(18, 378)
	price_fetch_button.size = Vector2(470, 54)
	price_fetch_button.pressed.connect(_on_fetch_live_prices)
	bottom.add_child(price_fetch_button)
	price_status_label = _label(bottom, "UK retailer prices by VantaSpec • not fetched yet.", Vector2(18, 442), 12)
	price_status_label.size = Vector2(470, 42)
	price_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

	var list_panel := _panel(root, Vector2(24, 210), Vector2(310, 510))
	var list_title := _label(list_panel, "YOUR COMPONENTS", Vector2(14, 12), 15)
	parts_list = VBoxContainer.new()
	parts_list.position = Vector2(14, 44)
	parts_list.size = Vector2(282, 235)
	parts_list.add_theme_constant_override("separation", 7)
	list_panel.add_child(parts_list)
	compatibility_label = _label(list_panel, "COMPATIBILITY CHECK\nChecking selected components…", Vector2(14, 292), 12)
	compatibility_label.size = Vector2(280, 195)
	compatibility_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	compatibility_label.add_theme_color_override("font_color", Color(0.96, 0.72, 0.38))

func _panel(parent: Control, pos: Vector2, size: Vector2) -> PanelContainer:
	var p := PanelContainer.new()
	p.position = pos
	p.size = size
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.035, 0.05, 0.08, 0.94)
	style.border_color = Color(0.13, 0.22, 0.34, 0.9)
	style.set_border_width_all(1)
	style.set_corner_radius_all(16)
	p.add_theme_stylebox_override("panel", style)
	parent.add_child(p)
	return p

func _label(parent: Control, text_value: String, pos: Vector2, font_size: int) -> Label:
	var l := Label.new()
	l.text = text_value
	l.position = pos
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", Color(0.78, 0.84, 0.94))
	parent.add_child(l)
	return l


func _setup_retailer_prices() -> void:
	retailer_client = RetailerPriceClient.new()
	add_child(retailer_client)
	retailer_client.price_found.connect(_on_live_price_found)
	retailer_client.lookup_finished.connect(_on_live_price_finished)

func _on_fetch_live_prices() -> void:
	var build := {}
	for key in CATALOG:
		build[key] = CATALOG[key][int(selected[key])]
	price_status_label.text = "Searching current UK retailer offers via VantaSpec…"
	price_fetch_button.disabled = true
	retailer_client.fetch_build(build)

func _on_live_price_found(part_name: String, offer: Dictionary) -> void:
	live_prices[part_name] = offer
	_refresh_ui()

func _on_live_price_finished(part_name: String, message: String) -> void:
	price_status_label.text = part_name + ": " + message
	if retailer_client.queue.is_empty():
		price_fetch_button.disabled = false
		price_status_label.text = "UK retailer lookup complete (VantaSpec). " + message

func _money_from(amount: float, source_currency: String) -> String:
	if source_currency == currency_code:
		return str(CURRENCIES.get(currency_code, currency_code + " ")) + String.num(amount, 2)
	if source_currency == "USD":
		return _money(amount)
	if not fx_rates.has(source_currency):
		return source_currency + " " + String.num(amount, 2)
	var usd_amount := amount / float(fx_rates[source_currency])
	return _money(usd_amount)

func _display_item_price(item: Dictionary) -> String:
	var part_name := str(item.get("name", ""))
	if live_prices.has(part_name):
		var offer: Dictionary = live_prices[part_name]
		var amount := float(offer.get("price", 0.0))
		var source_currency := str(offer.get("currency", "GBP"))
		return _money_from(amount, source_currency) + " • " + str(offer.get("retailer", "UK retailer"))
	return "EST. " + _money(float(item.price))

func _setup_exchange_rates() -> void:
	fx_request = HTTPRequest.new()
	fx_request.timeout = 12.0
	add_child(fx_request)
	fx_request.request_completed.connect(_on_fx_response)
	fx_refresh_timer = Timer.new()
	fx_refresh_timer.wait_time = 1800.0
	fx_refresh_timer.one_shot = false
	fx_refresh_timer.timeout.connect(_fetch_exchange_rates)
	add_child(fx_refresh_timer)
	fx_refresh_timer.start()
	_fetch_exchange_rates()

func _fetch_exchange_rates() -> void:
	if not is_instance_valid(fx_request):
		return
	fx_status.text = "FX: updating market reference rates…"
	var error := fx_request.request("https://api.frankfurter.dev/v2/rates?base=USD")
	if error != OK:
		fx_status.text = "FX: unavailable — showing USD"
		fx_rates = {"USD": 1.0}

func _on_fx_response(result: int, response_code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	if result != HTTPRequest.RESULT_SUCCESS or response_code != 200:
		fx_status.text = "FX: offline — showing USD"
		fx_rates = {"USD": 1.0}
		_refresh_ui()
		return
	var parsed = JSON.parse_string(body.get_string_from_utf8())
	if typeof(parsed) != TYPE_ARRAY:
		fx_status.text = "FX: invalid rate response — showing USD"
		fx_rates = {"USD": 1.0}
		_refresh_ui()
		return
	fx_rates = {"USD": 1.0}
	var rate_date := "latest"
	for row in parsed:
		if typeof(row) == TYPE_DICTIONARY and row.has("quote") and row.has("rate"):
			var quote := str(row.quote).to_upper()
			if CURRENCIES.has(quote):
				fx_rates[quote] = float(row.rate)
				rate_date = str(row.get("date", rate_date))
	fx_status.text = "Market FX reference • Frankfurter • " + rate_date
	_refresh_ui()

func _on_currency_changed(index: int) -> void:
	currency_code = CURRENCIES.keys()[index]
	_refresh_ui()

func _money(usd_amount: float) -> String:
	if currency_code == "USD":
		return "$" + String.num(usd_amount, 2)
	if not fx_rates.has(currency_code):
		return "USD " + String.num(usd_amount, 2) + " (FX unavailable)"
	return str(CURRENCIES[currency_code]) + String.num(usd_amount * float(fx_rates[currency_code]), 2)

func _refresh_ui() -> void:
	if not is_instance_valid(option_button):
		return
	option_button.clear()
	for item in CATALOG[category]:
		option_button.add_item("%s  —  %s" % [item.name, _display_item_price(item)])
	option_button.select(int(selected[category]))
	var total_usd := 0.0
	var all_live := true
	for key in CATALOG:
		var item: Dictionary = CATALOG[key][int(selected[key])]
		var part_name := str(item.name)
		if live_prices.has(part_name):
			var offer: Dictionary = live_prices[part_name]
			var source_currency := str(offer.get("currency", "GBP"))
			var live_amount := float(offer.get("price", 0.0))
			if source_currency == "USD":
				total_usd += live_amount
			elif fx_rates.has(source_currency):
				total_usd += live_amount / float(fx_rates[source_currency])
			else:
				total_usd += float(item.price)
				all_live = false
		else:
			total_usd += float(item.price)
			all_live = false
	total_label.text = ("LIVE BUILD TOTAL   " if all_live else "BUILD TOTAL (LIVE + EST.)   ") + _money(total_usd)
	for child in parts_list.get_children():
		child.queue_free()
	var current_build := {}
	for key in CATALOG:
		var item: Dictionary = CATALOG[key][int(selected[key])]
		current_build[key] = item
		var row := Label.new()
		row.text = "%s   %s   %s" % [key.to_upper(), item.name, _display_item_price(item)]
		row.add_theme_font_size_override("font_size", 12)
		row.add_theme_color_override("font_color", Color(0.67, 0.76, 0.88))
		row.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		parts_list.add_child(row)
	var issues: Array[String] = compatibility_checker.check(current_build)
	compatibility_label.text = "COMPATIBILITY CHECK\n" + "\n".join(issues)
	compatibility_label.add_theme_color_override("font_color", Color(0.96, 0.72, 0.38) if issues.size() > 1 or not issues[0].begins_with("No conflicts") else Color(0.35, 0.95, 0.72))

func _on_category_changed(index: int) -> void:
	category = CATALOG.keys()[index]
	_refresh_ui()

func _on_part_changed(index: int) -> void:
	selected[category] = index
	_refresh_ui()
	if category == "Case":
		_make_case()
	_install_all_visuals()

func _on_install() -> void:
	var item: Dictionary = CATALOG[category][int(selected[category])]
	status_label.text = "INSTALLING  " + item.name
	var node: Node3D = installed_nodes.get(category)
	if is_instance_valid(node):
		var target := node.position
		node.position += Vector3(0, 0.8, 0)
		var tween := create_tween()
		tween.tween_property(node, "position", target, 0.65).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tween.finished.connect(func(): status_label.text = "INSTALLED  •  " + item.name)
	else:
		status_label.text = "CONFIGURED  •  " + item.name

func _toggle_power() -> void:
	powered_on = not powered_on
	power_button.text = "⏻  POWER OFF" if powered_on else "⏻  POWER ON"
	status_label.text = "SYSTEM ONLINE  •  RGB ACTIVE" if powered_on else "SYSTEM OFF"
	for light in rgb_lights:
		light.light_energy = 2.2 if powered_on else 0.0
		light.light_color = Color(0.08, 0.45, 1.0) if powered_on else Color(0.08, 0.45, 1.0)

func _reset_build() -> void:
	powered_on = false
	power_button.text = "⏻  POWER ON"
	for key in CATALOG:
		selected[key] = 0
	for light in rgb_lights:
		light.light_energy = 0.0
	_refresh_ui()
	_make_case()
	_install_all_visuals()
	status_label.text = "BUILD RESET"

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed:
			active_touches[event.index] = event.position
			if active_touches.size() == 2:
				var points: Array = active_touches.values()
				pinch_distance = points[0].distance_to(points[1])
		else:
			active_touches.erase(event.index)
			pinch_distance = 0.0
	elif event is InputEventScreenDrag:
		active_touches[event.index] = event.position
		if active_touches.size() >= 2:
			var points: Array = active_touches.values()
			var new_distance: float = points[0].distance_to(points[1])
			if pinch_distance > 0.0 and new_distance > 0.0:
				var camera := get_node("Camera3D") as Camera3D
				var zoom_factor := pinch_distance / new_distance
				camera.position *= zoom_factor
				camera.position = camera.position.normalized() * clampf(camera.position.length(), 3.5, 12.0)
			pinch_distance = new_distance
		else:
			turntable += event.relative.x * 0.006
			case_root.rotation.y = turntable
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			$Camera3D.position *= 0.92
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			$Camera3D.position *= 1.08
	elif event is InputEventMouseMotion and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		turntable += event.relative.x * 0.006
		case_root.rotation.y = turntable
