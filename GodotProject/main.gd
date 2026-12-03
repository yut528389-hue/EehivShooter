extends Node3D

# SHACAL: Open City — mobile free-roam driving prototype.
const CITY_LIMIT := 370.0
const ROAD_WIDTH := 22.0
const ROAD_COORDS := [-320.0, -240.0, -160.0, -80.0, 0.0, 80.0, 160.0, 240.0, 320.0]
const BLOCK_CENTERS := [-280.0, -200.0, -120.0, -40.0, 40.0, 120.0, 200.0, 280.0]

var world_root: Node3D
var player: Node3D
var camera: Camera3D
var menu_layer: CanvasLayer
var hud_layer: CanvasLayer
var speed_label: Label
var location_label: Label
var music_player: AudioStreamPlayer

var driving := false
var third_person := true
var accelerating := false
var braking := false
var steering := 0.0
var speed := 0.0
var vehicle_yaw := 0.0
var selected_car := 0
var traffic: Array[Dictionary] = []
var rivals: Array[Dictionary] = []
var touch_points: Dictionary = {}
var joystick_knob: Label
var steering_mode := "joystick"
var steering_sensitivity := 1.0
var music_volume_db := -7.0
var material_cache: Dictionary = {}
var rng := RandomNumberGenerator.new()

var car_colors := [
    Color(0.035, 0.38, 0.95),
    Color(0.82, 0.055, 0.075),
    Color(0.06, 0.72, 0.42),
    Color(0.88, 0.52, 0.055)
]
var car_names := ["COBALT GT", "SCARLET RS", "VIPER SPORT", "SUNSET TURBO"]

func _ready() -> void:
    rng.seed = 734219
    _load_settings()
    _start_music()
    _build_menu()

func _input(event: InputEvent) -> void:
    if not driving:
        return
    if event is InputEventScreenTouch:
        var touch := event as InputEventScreenTouch
        if touch.pressed:
            touch_points[touch.index] = touch.position
        else:
            touch_points.erase(touch.index)
        _refresh_touch_controls()
    elif event is InputEventScreenDrag:
        var drag := event as InputEventScreenDrag
        touch_points[drag.index] = drag.position
        _refresh_touch_controls()

func _refresh_touch_controls() -> void:
    var viewport_size := get_viewport().get_visible_rect().size
    var left_steer := 0.0
    var gas_pressed := false
    var brake_pressed := false
    for point_value in touch_points.values():
        var point: Vector2 = point_value
        if point.y >= viewport_size.y * 0.48 and point.x <= viewport_size.x * 0.47:
            if steering_mode == "joystick":
                var center := Vector2(viewport_size.x * 0.18, viewport_size.y * 0.78)
                var radius := viewport_size.x * 0.13
                var offset := point - center
                var axis := clampf(offset.x / radius, -1.0, 1.0)
                if absf(axis) > absf(left_steer):
                    left_steer = axis
                    if joystick_knob:
                        var knob_offset := Vector2(clampf(offset.x, -radius, radius), clampf(offset.y, -radius, radius))
                        joystick_knob.position = Vector2(50, 50) + knob_offset * (44.0 / radius) - Vector2(22, 22)
            elif point.x <= viewport_size.x * 0.23:
                left_steer = minf(left_steer, -1.0)
            elif point.x <= viewport_size.x * 0.47:
                left_steer = maxf(left_steer, 1.0)
        elif point.y >= viewport_size.y * 0.52 and point.x > viewport_size.x * 0.53:
            if point.x >= viewport_size.x * 0.76:
                gas_pressed = true
            else:
                brake_pressed = true
    if steering_mode == "joystick" and absf(left_steer) < 0.001 and joystick_knob:
        joystick_knob.position = Vector2(28, 28)
    steering = left_steer * steering_sensitivity
    accelerating = gas_pressed
    braking = brake_pressed

func _load_settings() -> void:
    var config := ConfigFile.new()
    if config.load("user://driving_settings.cfg") == OK:
        steering_mode = str(config.get_value("controls", "mode", "joystick"))
        steering_sensitivity = float(config.get_value("controls", "sensitivity", 1.0))
        music_volume_db = float(config.get_value("audio", "volume_db", -7.0))

func _save_settings() -> void:
    var config := ConfigFile.new()
    config.set_value("controls", "mode", steering_mode)
    config.set_value("controls", "sensitivity", steering_sensitivity)
    config.set_value("audio", "volume_db", music_volume_db)
    config.save("user://driving_settings.cfg")

func _process(delta: float) -> void:
    if not driving or player == null:
        return
    _update_car(delta)
    _update_traffic(delta)
    _update_camera(delta)
    if speed_label:
        speed_label.text = "%03d KM/H" % int(abs(speed) * 3.6)
    if location_label:
        location_label.text = "OPEN CITY  /  FREE DRIVE"

func _start_music() -> void:
    var path := "res://audio/menu_theme.mp3"
    if not ResourceLoader.exists(path):
        push_warning("Music file not found. Add menu_theme.mp3 to GodotProject/audio/.")
        return
    var stream := load(path) as AudioStreamMP3
    if stream == null:
        push_warning("The soundtrack could not be loaded.")
        return
    stream.loop = true
    music_player = AudioStreamPlayer.new()
    music_player.name = "LoopingSoundtrack"
    music_player.stream = stream
    music_player.volume_db = music_volume_db
    add_child(music_player)
    music_player.play()

func _build_menu() -> void:
    menu_layer = CanvasLayer.new()
    menu_layer.layer = 10
    add_child(menu_layer)

    var backdrop := ColorRect.new()
    backdrop.color = Color(0.012, 0.025, 0.045, 0.98)
    backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    menu_layer.add_child(backdrop)

    var top_line := ColorRect.new()
    top_line.color = Color(0.04, 0.78, 0.91)
    top_line.position = Vector2(0, 0)
    top_line.size = Vector2(1280, 5)
    backdrop.add_child(top_line)

    var content := VBoxContainer.new()
    content.set_anchors_preset(Control.PRESET_CENTER)
    content.position = Vector2(-310, -310)
    content.size = Vector2(620, 620)
    content.add_theme_constant_override("separation", 12)
    backdrop.add_child(content)

    var eyebrow := _label("EEHIV STUDIOS  /  OPEN WORLD DRIVING", 15, Color(0.48, 0.72, 0.82))
    eyebrow.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    content.add_child(eyebrow)

    var title := _label("SHACAL", 82, Color(0.1, 0.84, 1.0))
    title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    content.add_child(title)

    var subtitle := _label("OPEN CITY", 25, Color(0.92, 0.96, 1.0))
    subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    content.add_child(subtitle)

    var description := _label("СВОБОДНАЯ ЕЗДА • БОЛЬШОЙ ГОРОД • ТЮНИНГ", 15, Color(0.56, 0.68, 0.76))
    description.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    content.add_child(description)

    var car_row := HBoxContainer.new()
    car_row.alignment = BoxContainer.ALIGNMENT_CENTER
    car_row.add_theme_constant_override("separation", 18)
    content.add_child(car_row)

    var previous := _make_button("‹", 58, 52)
    previous.pressed.connect(_change_car.bind(-1))
    car_row.add_child(previous)

    var car_title := _label(car_names[selected_car], 20, Color(0.3, 0.92, 1.0))
    car_title.name = "SelectedCarLabel"
    car_title.custom_minimum_size = Vector2(260, 52)
    car_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    car_title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    car_row.add_child(car_title)

    var next := _make_button("›", 58, 52)
    next.pressed.connect(_change_car.bind(1))
    car_row.add_child(next)

    var start := _make_button("СВОБОДНАЯ ЕЗДА", 0, 68)
    start.add_theme_font_size_override("font_size", 24)
    start.add_theme_stylebox_override("normal", _button_style(Color(0.08, 0.76, 0.76)))
    start.add_theme_stylebox_override("hover", _button_style(Color(0.22, 0.95, 0.9)))
    start.pressed.connect(_start_free_drive)
    content.add_child(start)

    var controls_button := _make_button(_controls_caption(), 0, 48)
    controls_button.name = "ControlsSettingsButton"
    controls_button.pressed.connect(_toggle_control_mode)
    content.add_child(controls_button)

    var sensitivity_button := _make_button(_sensitivity_caption(), 0, 44)
    sensitivity_button.name = "SensitivitySettingsButton"
    sensitivity_button.pressed.connect(_cycle_sensitivity)
    content.add_child(sensitivity_button)

    var volume_button := _make_button(_volume_caption(), 0, 44)
    volume_button.name = "MusicSettingsButton"
    volume_button.pressed.connect(_cycle_music_volume)
    content.add_child(volume_button)

    var hint := _label("РУЛЬ — слева  •  ГАЗ/ТОРМОЗ — справа  •  CAM — камера", 14, Color(0.43, 0.57, 0.66))
    hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    content.add_child(hint)

    var footer := _label("LANDSCAPE MODE  /  MOBILE BUILD", 12, Color(0.28, 0.42, 0.51))
    footer.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    content.add_child(footer)

func _controls_caption() -> String:
    return "УПРАВЛЕНИЕ: " + ("ДЖОЙСТИК" if steering_mode == "joystick" else "КНОПКИ")

func _sensitivity_caption() -> String:
    return "ЧУВСТВИТЕЛЬНОСТЬ РУЛЯ: %.2f" % steering_sensitivity

func _volume_caption() -> String:
    return "ГРОМКОСТЬ МУЗЫКИ: %d%%" % int(round((music_volume_db + 24.0) / 24.0 * 100.0))

func _toggle_control_mode() -> void:
    steering_mode = "buttons" if steering_mode == "joystick" else "joystick"
    _save_settings()
    var button := menu_layer.find_child("ControlsSettingsButton", true, false) as Button
    if button:
        button.text = _controls_caption()

func _cycle_sensitivity() -> void:
    if is_equal_approx(steering_sensitivity, 0.75):
        steering_sensitivity = 1.0
    elif is_equal_approx(steering_sensitivity, 1.0):
        steering_sensitivity = 1.25
    else:
        steering_sensitivity = 0.75
    _save_settings()
    var button := menu_layer.find_child("SensitivitySettingsButton", true, false) as Button
    if button:
        button.text = _sensitivity_caption()

func _cycle_music_volume() -> void:
    if music_volume_db <= -20.0:
        music_volume_db = -12.0
    elif music_volume_db <= -10.0:
        music_volume_db = 0.0
    else:
        music_volume_db = -24.0
    if music_player:
        music_player.volume_db = music_volume_db
    _save_settings()
    var button := menu_layer.find_child("MusicSettingsButton", true, false) as Button
    if button:
        button.text = _volume_caption()

func _change_car(step: int) -> void:
    selected_car = posmod(selected_car + step, car_colors.size())
    var title := menu_layer.find_child("SelectedCarLabel", true, false) as Label
    if title:
        title.text = car_names[selected_car]

func _start_free_drive() -> void:
    if menu_layer:
        menu_layer.queue_free()
    world_root = Node3D.new()
    world_root.name = "OpenCityWorld"
    add_child(world_root)
    _build_environment()
    _build_city()
    player = _make_car("PlayerCar", car_colors[selected_car], Vector3(0, 0.15, 13.0), world_root)
    camera = Camera3D.new()
    camera.name = "DrivingCamera"
    camera.current = true
    camera.fov = 74.0
    world_root.add_child(camera)
    vehicle_yaw = 0.0
    speed = 0.0
    _build_hud()
    driving = true

func _build_environment() -> void:
    var env_node := WorldEnvironment.new()
    var env := Environment.new()
    env.background_mode = Environment.BG_COLOR
    env.background_color = Color(0.43, 0.62, 0.78)
    env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    env.ambient_light_color = Color(0.72, 0.78, 0.86)
    env.ambient_light_energy = 0.82
    env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
    env.fog_enabled = true
    env.fog_light_color = Color(0.58, 0.68, 0.76)
    env.fog_density = 0.0018
    env_node.environment = env
    world_root.add_child(env_node)

    var sun := DirectionalLight3D.new()
    sun.rotation_degrees = Vector3(-48, -32, 0)
    sun.light_energy = 1.35
    sun.shadow_enabled = true
    sun.directional_shadow_max_distance = 115.0
    world_root.add_child(sun)

    _box("CityGround", Vector3(0, -0.55, 0), Vector3(770, 0.7, 770), Color(0.12, 0.22, 0.15), world_root)

func _build_city() -> void:
    for road_x in ROAD_COORDS:
        _box("NorthSouthRoad", Vector3(road_x, -0.12, 0), Vector3(ROAD_WIDTH, 0.28, 530), Color(0.055, 0.063, 0.073), world_root)
        _box("WestSidewalk", Vector3(road_x - 10.1, -0.02, 0), Vector3(2.2, 0.35, 530), Color(0.34, 0.36, 0.36), world_root)
        _box("EastSidewalk", Vector3(road_x + 10.1, -0.02, 0), Vector3(2.2, 0.35, 370), Color(0.34, 0.36, 0.36), world_root)
        for z in range(-335, 336, 12):
            _box("RoadDash", Vector3(road_x, 0.035, float(z)), Vector3(0.16, 0.035, 5.2), Color(0.9, 0.83, 0.61), world_root)

    for road_z in ROAD_COORDS:
        _box("EastWestRoad", Vector3(0, -0.12, road_z), Vector3(530, 0.28, ROAD_WIDTH), Color(0.055, 0.063, 0.073), world_root)
        _box("NorthSidewalk", Vector3(0, -0.02, road_z - 10.1), Vector3(530, 0.35, 2.2), Color(0.34, 0.36, 0.36), world_root)
        _box("SouthSidewalk", Vector3(0, -0.02, road_z + 10.1), Vector3(370, 0.35, 2.2), Color(0.34, 0.36, 0.36), world_root)
        for x in range(-335, 336, 12):
            _box("RoadDash", Vector3(float(x), 0.035, road_z), Vector3(5.2, 0.035, 0.16), Color(0.9, 0.83, 0.61), world_root)

    _build_blocks()
    _build_street_props()
    _build_traffic()
    _build_rivals()

func _build_blocks() -> void:
    var palettes := [
        Color(0.36, 0.43, 0.49), Color(0.48, 0.43, 0.37),
        Color(0.29, 0.38, 0.45), Color(0.52, 0.51, 0.46),
        Color(0.34, 0.42, 0.38), Color(0.43, 0.36, 0.34)
    ]
    for bx in BLOCK_CENTERS:
        for bz in BLOCK_CENTERS:
            var is_park := (int(bx) == 40 and int(bz) == -40) or (int(bx) == -120 and int(bz) == 120)
            if is_park:
                _build_park(Vector3(bx, 0, bz))
                continue
            var count := rng.randi_range(2, 4)
            for i in range(count):
                var offset_x := rng.randf_range(-12.0, 12.0)
                var offset_z := rng.randf_range(-12.0, 12.0)
                var width := rng.randf_range(10.0, 18.0)
                var depth := rng.randf_range(10.0, 18.0)
                var height := rng.randf_range(10.0, 36.0)
                var color: Color = palettes[rng.randi_range(0, palettes.size() - 1)]
                _building(Vector3(bx + offset_x, 0, bz + offset_z), Vector3(width, height, depth), color, i == 0)

func _building(at: Vector3, dimensions: Vector3, color: Color, has_shop: bool) -> void:
    var w := dimensions.x
    var h := dimensions.y
    var d := dimensions.z
    _box("BuildingFacade", at + Vector3(0, h * 0.5, 0), dimensions, color, world_root)
    _box("RoofRim", at + Vector3(0, h + 0.16, 0), Vector3(w + 0.45, 0.32, d + 0.45), color.darkened(0.35), world_root)
    _box("RoofUnit", at + Vector3(0, h + 0.55, 0), Vector3(w * 0.32, 0.55, d * 0.3), color.darkened(0.48), world_root)

    var floors := maxi(1, int(h / 3.1))
    for floor_index in range(floors):
        var y := 1.7 + float(floor_index) * 2.8
        for column in range(3):
            var x := at.x + (float(column) - 1.0) * w * 0.29
            var glass_color := Color(0.045, 0.13, 0.2)
            if (floor_index + column + int(at.x)) % 5 == 0:
                glass_color = Color(0.82, 0.63, 0.31)
            var window_mat := _material(glass_color, 0.2, 0.28)
            if glass_color.r > 0.7:
                window_mat.emission_enabled = true
                window_mat.emission = glass_color
                window_mat.emission_energy_multiplier = 0.22
            _box_with_material("FrontWindow", Vector3(x, y, at.z + d * 0.5 + 0.04), Vector3(w * 0.19, 1.2, 0.07), window_mat, world_root)
            _box_with_material("BackWindow", Vector3(x, y, at.z - d * 0.5 - 0.04), Vector3(w * 0.19, 1.2, 0.07), window_mat, world_root)
    for side in [-1.0, 1.0]:
        for floor_index in range(floors):
            var y := 1.7 + float(floor_index) * 2.8
            _box("SideWindow", Vector3(at.x + side * (w * 0.5 + 0.04), y, at.z), Vector3(0.07, 1.2, d * 0.2), Color(0.055, 0.15, 0.21), world_root)

    if has_shop:
        var sign_color := Color(0.05, 0.78, 0.92)
        var sign_mat := _material(sign_color, 0.28, 0.15)
        sign_mat.emission_enabled = true
        sign_mat.emission = sign_color
        sign_mat.emission_energy_multiplier = 0.65
        _box_with_material("ShopSign", Vector3(at.x, 3.25, at.z + d * 0.5 + 0.11), Vector3(w * 0.72, 0.65, 0.16), sign_mat, world_root)
        _box("Shopfront", Vector3(at.x, 1.25, at.z + d * 0.5 + 0.05), Vector3(w * 0.72, 2.2, 0.1), Color(0.025, 0.09, 0.12), world_root)

func _build_park(center: Vector3) -> void:
    _box("ParkGrass", center + Vector3(0, -0.05, 0), Vector3(42, 0.25, 42), Color(0.12, 0.31, 0.17), world_root)
    _box("ParkPathX", center + Vector3(0, 0.1, 0), Vector3(3.2, 0.12, 42), Color(0.55, 0.5, 0.39), world_root)
    _box("ParkPathZ", center + Vector3(0, 0.11, 0), Vector3(42, 0.12, 3.2), Color(0.55, 0.5, 0.39), world_root)
    for i in range(12):
        var x := center.x + rng.randf_range(-17.0, 17.0)
        var z := center.z + rng.randf_range(-17.0, 17.0)
        _tree(Vector3(x, 0, z))

func _build_street_props() -> void:
    for road in ROAD_COORDS:
        for offset in range(-320, 321, 30):
            _street_light(Vector3(road - 11.8, 0, float(offset)))
            _street_light(Vector3(road + 11.8, 0, float(offset)))
            if offset % 60 == 0:
                _tree(Vector3(road - 14.0, 0, float(offset) + 8.0))
                _tree(Vector3(road + 14.0, 0, float(offset) - 8.0))
    for road in ROAD_COORDS:
        for offset in range(-300, 301, 30):
            _street_light(Vector3(float(offset), 0, road - 11.8))
            _street_light(Vector3(float(offset), 0, road + 11.8))

func _street_light(at: Vector3) -> void:
    _cylinder("LampPole", at + Vector3(0, 2.9, 0), 0.085, 5.8, Color(0.13, 0.16, 0.19), world_root)
    _box("LampArm", at + Vector3(0.45, 5.65, 0), Vector3(1.0, 0.09, 0.12), Color(0.13, 0.16, 0.19), world_root)
    var lamp := _material(Color(0.8, 0.91, 1.0), 0.2)
    lamp.emission_enabled = true
    lamp.emission = Color(0.55, 0.78, 1.0)
    lamp.emission_energy_multiplier = 1.25
    _box_with_material("Lamp", at + Vector3(0.88, 5.55, 0), Vector3(0.38, 0.12, 0.3), lamp, world_root)

func _tree(at: Vector3) -> void:
    _cylinder("TreeTrunk", at + Vector3(0, 1.0, 0), 0.2, 2.0, Color(0.25, 0.15, 0.09), world_root)
    var crown := SphereMesh.new()
    crown.radius = 1.45
    crown.height = 2.9
    var mesh := MeshInstance3D.new()
    mesh.mesh = crown
    mesh.position = at + Vector3(0, 2.65, 0)
    mesh.material_override = _material(Color(0.055, 0.25, 0.12), 0.92)
    world_root.add_child(mesh)

func _build_traffic() -> void:
    traffic.clear()
    var colors := [Color(0.78, 0.79, 0.81), Color(0.12, 0.16, 0.2), Color(0.65, 0.12, 0.08), Color(0.75, 0.61, 0.25)]
    for i in range(10):
        var road_index := i % ROAD_COORDS.size()
        var lane_x: float = ROAD_COORDS[road_index] + (3.0 if i % 2 == 0 else -3.0)
        var car := _make_car("Traffic_%02d" % i, colors[i % colors.size()], Vector3(lane_x, 0.15, -320.0 + float(i) * 64.0), world_root, 0.78)
        var direction := 1.0 if i % 2 == 0 else -1.0
        if direction < 0:
            car.rotation.y = PI
        traffic.append({"node": car, "direction": direction, "lane": lane_x, "speed": rng.randf_range(8.0, 15.0)})

func _update_traffic(delta: float) -> void:
    for entry in traffic:
        var car: Node3D = entry["node"]
        var direction: float = entry["direction"]
        car.position.z += direction * float(entry["speed"]) * delta
        if car.position.z > 335.0:
            car.position.z = -335.0
        elif car.position.z < -335.0:
            car.position.z = 335.0

func _build_rivals() -> void:
    rivals.clear()
    var names := ["EEHIV", "NUMPADOV", "RIGHTCODE"]
    var colors := [Color(0.04, 0.62, 1.0), Color(0.72, 0.12, 0.9), Color(1.0, 0.32, 0.045)]
    var lanes := [-243.0, 83.0, 323.0]
    for i in range(names.size()):
        var rival_car := _make_car("Rival_" + names[i], colors[i], Vector3(lanes[i], 0.15, -280.0 + float(i) * 180.0), world_root, 0.9)
        var name_tag := Label3D.new()
        name_tag.text = names[i]
        name_tag.position = Vector3(0, 3.2, 0)
        name_tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
        name_tag.font_size = 48
        name_tag.outline_size = 8
        name_tag.modulate = colors[i].lightened(0.35)
        rival_car.add_child(name_tag)
        rivals.append({"node": rival_car, "direction": 1.0 if i != 1 else -1.0, "speed": 13.0 + float(i) * 2.0})

func _make_car(car_name: String, paint_color: Color, at: Vector3, parent: Node3D, scale_factor: float = 1.0) -> Node3D:
    var car := Node3D.new()
    car.name = car_name
    car.position = at
    car.scale = Vector3.ONE * scale_factor
    parent.add_child(car)

    var paint := _material(paint_color, 0.23, 0.72)
    var dark := _material(paint_color.darkened(0.38), 0.3, 0.48)
    var glass := _material(Color(0.025, 0.085, 0.13), 0.12, 0.3)
    var rubber := _material(Color(0.012, 0.014, 0.018), 0.95)
    var metal := _material(Color(0.48, 0.54, 0.6), 0.22, 0.86)

    _box("Chassis", Vector3(0, 0.48, 0), Vector3(2.0, 0.42, 4.3), dark, car)
    _box("Body", Vector3(0, 0.73, 0), Vector3(1.94, 0.62, 4.05), paint, car)
    _box("Hood", Vector3(0, 0.98, -1.22), Vector3(1.78, 0.18, 1.38), paint, car)
    _box("RearDeck", Vector3(0, 0.96, 1.48), Vector3(1.78, 0.18, 0.78), paint, car)
    _box("Cabin", Vector3(0, 1.25, 0.16), Vector3(1.48, 0.82, 1.92), dark, car)
    _box("Roof", Vector3(0, 1.69, 0.2), Vector3(1.42, 0.13, 1.48), paint, car)
    _box("FrontGlass", Vector3(0, 1.4, -0.78), Vector3(1.34, 0.48, 0.06), glass, car)
    _box("RearGlass", Vector3(0, 1.4, 1.08), Vector3(1.3, 0.43, 0.06), glass, car)
    for side in [-1.0, 1.0]:
        _box("SideGlass", Vector3(side * 0.755, 1.4, 0.15), Vector3(0.05, 0.48, 1.3), glass, car)
        _box("SideSkirt", Vector3(side * 0.96, 0.43, 0), Vector3(0.1, 0.18, 2.5), dark, car)
        _box("Mirror", Vector3(side * 0.9, 1.13, -0.72), Vector3(0.23, 0.15, 0.26), paint, car)
        _box("Headlight", Vector3(side * 0.66, 0.84, -2.13), Vector3(0.48, 0.18, 0.08), _emissive(Color(0.66, 0.86, 1.0)), car)
        _box("TailLight", Vector3(side * 0.68, 0.83, 2.1), Vector3(0.43, 0.18, 0.08), _emissive(Color(1.0, 0.025, 0.012)), car)
    _box("FrontBumper", Vector3(0, 0.48, -2.16), Vector3(1.96, 0.28, 0.2), metal, car)
    _box("RearBumper", Vector3(0, 0.48, 2.16), Vector3(1.96, 0.28, 0.2), metal, car)
    _box("FrontGrille", Vector3(0, 0.68, -2.19), Vector3(0.82, 0.2, 0.075), rubber, car)
    _box("FrontSplitter", Vector3(0, 0.32, -2.22), Vector3(1.82, 0.09, 0.22), dark, car)
    _box("RearDiffuser", Vector3(0, 0.31, 2.18), Vector3(1.55, 0.12, 0.2), dark, car)
    _box("HoodVentLeft", Vector3(-0.48, 1.085, -1.2), Vector3(0.34, 0.035, 0.42), dark, car)
    _box("HoodVentRight", Vector3(0.48, 1.085, -1.2), Vector3(0.34, 0.035, 0.42), dark, car)
    _box("Spoiler", Vector3(0, 1.47, 1.82), Vector3(2.05, 0.1, 0.32), dark, car)
    for side in [-1.0, 1.0]:
        _box("DoorHandle", Vector3(side * 0.985, 1.08, 0.18), Vector3(0.035, 0.07, 0.28), metal, car)
        _box("SideVent", Vector3(side * 0.985, 0.78, -0.55), Vector3(0.035, 0.18, 0.5), dark, car)
        _box("ExhaustTip", Vector3(side * 0.52, 0.43, 2.22), Vector3(0.18, 0.12, 0.28), metal, car)

    for wheel_x in [-1.0, 1.0]:
        for wheel_z in [-1.36, 1.36]:
            var wheel := MeshInstance3D.new()
            var tire := CylinderMesh.new()
            tire.top_radius = 0.39
            tire.bottom_radius = 0.39
            tire.height = 0.25
            wheel.mesh = tire
            wheel.position = Vector3(wheel_x, 0.4, wheel_z)
            wheel.rotation_degrees.z = 90
            wheel.material_override = rubber
            car.add_child(wheel)
            var hub := MeshInstance3D.new()
            var hub_mesh := CylinderMesh.new()
            hub_mesh.top_radius = 0.2
            hub_mesh.bottom_radius = 0.2
            hub_mesh.height = 0.27
            hub.mesh = hub_mesh
            hub.position = Vector3(wheel_x * 1.015, 0.4, wheel_z)
            hub.rotation_degrees.z = 90
            hub.material_override = metal
            car.add_child(hub)
    return car

func _update_car(delta: float) -> void:
    for entry in rivals:
        var rival_car: Node3D = entry["node"]
        rival_car.position.z += float(entry["direction"]) * float(entry["speed"]) * delta
        if rival_car.position.z > 335.0:
            rival_car.position.z = -335.0
        elif rival_car.position.z < -335.0:
            rival_car.position.z = 335.0
    var target_speed := 0.0
    if accelerating:
        target_speed = 48.0
    if braking:
        target_speed = -12.0 if speed < 1.0 else 0.0
    var acceleration_rate := 17.0 if accelerating else 26.0
    if braking:
        acceleration_rate = 38.0
    speed = move_toward(speed, target_speed, acceleration_rate * delta)

    var speed_factor := clampf(abs(speed) / 22.0, 0.0, 1.0)
    var turn_rate := 1.5 * (0.25 + speed_factor * 0.75)
    vehicle_yaw -= steering * turn_rate * delta * (1.0 if speed >= 0.0 else -1.0)
    player.rotation.y = vehicle_yaw
    var forward := -player.global_transform.basis.z
    player.global_position += forward * speed * delta

    var outside := maxf(abs(player.position.x), abs(player.position.z))
    if outside > CITY_LIMIT:
        speed = move_toward(speed, 0.0, 30.0 * delta)
        player.position.x = clampf(player.position.x, -CITY_LIMIT, CITY_LIMIT)
        player.position.z = clampf(player.position.z, -CITY_LIMIT, CITY_LIMIT)
    player.rotation.z = lerpf(player.rotation.z, -steering * speed_factor * 0.055, delta * 4.0)

func _update_camera(delta: float) -> void:
    if third_person:
        var desired := player.global_transform * Vector3(0, 5.0, 10.5)
        camera.global_position = camera.global_position.lerp(desired, clampf(delta * 5.0, 0.0, 1.0))
        camera.look_at(player.global_position + (-player.global_transform.basis.z * 7.0) + Vector3(0, 1.0, 0), Vector3.UP)
    else:
        var cockpit := player.global_transform * Vector3(0, 1.48, -0.18)
        camera.global_position = camera.global_position.lerp(cockpit, clampf(delta * 10.0, 0.0, 1.0))
        camera.global_rotation = player.global_rotation
        camera.rotate_x(deg_to_rad(-2.0))

func _build_hud() -> void:
    hud_layer = CanvasLayer.new()
    hud_layer.layer = 5
    add_child(hud_layer)
    var root := Control.new()
    root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    hud_layer.add_child(root)

    speed_label = _label("000 KM/H", 34, Color(0.18, 0.9, 1.0))
    speed_label.position = Vector2(28, 18)
    root.add_child(speed_label)

    location_label = _label("OPEN CITY  /  FREE DRIVE", 14, Color(0.86, 0.93, 0.98))
    location_label.position = Vector2(31, 62)
    root.add_child(location_label)

    var joystick_ring := Panel.new()
    joystick_ring.name = "VirtualJoystickVisual"
    joystick_ring.position = Vector2(159, -229)
    joystick_ring.size = Vector2(142, 142)
    joystick_ring.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
    var ring_style := StyleBoxFlat.new()
    ring_style.bg_color = Color(0.035, 0.1, 0.15, 0.42)
    ring_style.border_color = Color(0.18, 0.78, 0.92, 0.9)
    ring_style.set_border_width_all(3)
    ring_style.set_corner_radius_all(71)
    joystick_ring.add_theme_stylebox_override("panel", ring_style)
    root.add_child(joystick_ring)
    joystick_knob = _label("●", 44, Color(0.28, 0.86, 1.0))
    joystick_knob.position = Vector2(50, 50) - Vector2(22, 22)
    joystick_ring.add_child(joystick_knob)
    joystick_ring.visible = steering_mode == "joystick"

    var left_turn_button := _control_button(root, "◀", Vector2(30, -112), Vector2(105, 82), Callable(self, "_turn_left_down"), Callable(self, "_turn_release"))
    left_turn_button.visible = steering_mode == "buttons"
    var right_turn_button := _control_button(root, "▶", Vector2(320, -112), Vector2(105, 82), Callable(self, "_turn_right_down"), Callable(self, "_turn_release"))
    right_turn_button.visible = steering_mode == "buttons"

    var brake_panel := Panel.new()
    brake_panel.position = Vector2(-390, -112)
    brake_panel.size = Vector2(145, 82)
    brake_panel.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
    var pedal_style := StyleBoxFlat.new()
    pedal_style.bg_color = Color(0.055, 0.12, 0.18, 0.78)
    pedal_style.border_color = Color(0.18, 0.72, 0.84, 0.9)
    pedal_style.set_border_width_all(2)
    pedal_style.set_corner_radius_all(14)
    brake_panel.add_theme_stylebox_override("panel", pedal_style)
    root.add_child(brake_panel)
    var brake_text := _label("BRAKE", 20, Color(0.9, 0.95, 1.0))
    brake_text.position = Vector2(35, 27)
    brake_panel.add_child(brake_text)

    var gas_panel := Panel.new()
    gas_panel.position = Vector2(-220, -112)
    gas_panel.size = Vector2(145, 82)
    gas_panel.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
    gas_panel.add_theme_stylebox_override("panel", pedal_style)
    root.add_child(gas_panel)
    var gas_text := _label("GAS", 22, Color(0.18, 0.9, 1.0))
    gas_text.position = Vector2(48, 26)
    gas_panel.add_child(gas_text)

    var cam := _make_button("CAM", 78, 46)
    cam.position = Vector2(-96, 18)
    cam.set_anchors_preset(Control.PRESET_TOP_RIGHT)
    cam.pressed.connect(func(): third_person = not third_person)
    root.add_child(cam)

    var home := _make_button("MENU", 82, 46)
    home.position = Vector2(-190, 18)
    home.set_anchors_preset(Control.PRESET_TOP_RIGHT)
    home.pressed.connect(_return_to_menu)
    root.add_child(home)

func _return_to_menu() -> void:
    driving = false
    accelerating = false
    braking = false
    steering = 0.0
    speed = 0.0
    if hud_layer:
        hud_layer.queue_free()
    if world_root:
        world_root.queue_free()
    player = null
    camera = null
    traffic.clear()
    rivals.clear()
    touch_points.clear()
    joystick_knob = null
    _build_menu()

func _turn_left_down() -> void:
    steering = -1.0

func _turn_right_down() -> void:
    steering = 1.0

func _turn_release() -> void:
    steering = 0.0

func _control_button(parent: Control, caption: String, offset: Vector2, dimensions: Vector2, down: Callable, up: Callable) -> Button:
    var button := _make_button(caption, int(dimensions.x), int(dimensions.y))
    button.position = offset
    button.set_anchors_preset(Control.PRESET_BOTTOM_LEFT if offset.x >= 0 else Control.PRESET_BOTTOM_RIGHT)
    button.add_theme_font_size_override("font_size", 23)
    button.button_down.connect(down)
    button.button_up.connect(up)
    parent.add_child(button)
    return button

func _make_button(caption: String, width: int, height: int) -> Button:
    var button := Button.new()
    button.text = caption
    button.custom_minimum_size = Vector2(width, height)
    button.size = Vector2(width, height)
    button.add_theme_font_size_override("font_size", 18)
    button.add_theme_color_override("font_color", Color(0.93, 0.97, 1.0))
    button.add_theme_stylebox_override("normal", _button_style(Color(0.055, 0.12, 0.18, 0.94)))
    button.add_theme_stylebox_override("hover", _button_style(Color(0.08, 0.3, 0.38, 0.98)))
    button.add_theme_stylebox_override("pressed", _button_style(Color(0.04, 0.58, 0.62, 0.98)))
    return button

func _button_style(color: Color) -> StyleBoxFlat:
    var style := StyleBoxFlat.new()
    style.bg_color = color
    style.border_color = Color(0.12, 0.72, 0.82, 0.8)
    style.set_border_width_all(1)
    style.set_corner_radius_all(10)
    style.content_margin_left = 12
    style.content_margin_right = 12
    return style

func _label(caption: String, font_size: int, color: Color) -> Label:
    var label := Label.new()
    label.text = caption
    label.add_theme_font_size_override("font_size", font_size)
    label.add_theme_color_override("font_color", color)
    return label

func _emissive(color: Color) -> StandardMaterial3D:
    var mat := _material(color, 0.2)
    mat.emission_enabled = true
    mat.emission = color
    mat.emission_energy_multiplier = 0.8
    return mat

func _material(color: Color, roughness: float = 0.55, metallic: float = 0.0) -> StandardMaterial3D:
    var key := color.to_html(true) + "_%.2f_%.2f" % [roughness, metallic]
    if material_cache.has(key):
        return material_cache[key]
    var mat := StandardMaterial3D.new()
    mat.albedo_color = color
    mat.roughness = roughness
    mat.metallic = metallic
    material_cache[key] = mat
    return mat

func _box(name: String, at: Vector3, dimensions: Vector3, material_or_color: Variant, parent: Node3D) -> void:
    var resolved_material: Material
    if material_or_color is Color:
        resolved_material = _material(material_or_color as Color)
    elif material_or_color is Material:
        resolved_material = material_or_color as Material
    else:
        push_error("Unsupported material value for mesh: " + name)
        return
    _box_with_material(name, at, dimensions, resolved_material, parent)

func _box_with_material(name: String, at: Vector3, dimensions: Vector3, mat: Material, parent: Node3D) -> void:
    var mesh := MeshInstance3D.new()
    mesh.name = name
    var box := BoxMesh.new()
    box.size = dimensions
    mesh.mesh = box
    mesh.position = at
    mesh.material_override = mat
    parent.add_child(mesh)

func _cylinder(name: String, at: Vector3, radius: float, height: float, color: Color, parent: Node3D) -> void:
    var cylinder := CylinderMesh.new()
    cylinder.top_radius = radius
    cylinder.bottom_radius = radius
    cylinder.height = height
    var mesh := MeshInstance3D.new()
    mesh.name = name
    mesh.mesh = cylinder
    mesh.position = at
    mesh.material_override = _material(color)
    parent.add_child(mesh)
