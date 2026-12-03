extends Node3D

const ROAD_LENGTH := 720.0
const BUILDING_COUNT := 36

var player: Node3D
var rivals: Array[Node3D] = []
var speed := 0.0
var steer := 0.0
var accelerating := false
var braking := false
var race_started := false
var selected_track := 0
var third_person := true
var camera: Camera3D
var speed_label: Label
var menu_layer: CanvasLayer
var hud_layer: CanvasLayer
var menu_music: AudioStreamPlayer

var track_names := ["NEON CITY", "COAST HIGHWAY", "DESERT RUN"]
var track_colors := [
    Color(0.055, 0.075, 0.15),
    Color(0.12, 0.31, 0.34),
    Color(0.48, 0.28, 0.13)
]
var accent_colors := [
    Color(0.05, 0.85, 1.0),
    Color(0.25, 0.95, 0.72),
    Color(1.0, 0.63, 0.18)
]

func _ready() -> void:
    _build_menu()
    _start_menu_music_if_available()

func _process(delta: float) -> void:
    if not race_started or player == null:
        return

    var target_speed := 38.0 if accelerating else 0.0
    if braking:
        target_speed = -9.0
    speed = move_toward(speed, target_speed, (20.0 if accelerating else 30.0) * delta)
    player.position.z -= speed * delta
    player.position.x += steer * (4.8 + abs(speed) * 0.12) * delta
    player.position.x = clampf(player.position.x, -7.2, 7.2)
    player.rotation.z = lerpf(player.rotation.z, -steer * 0.13, delta * 5.0)

    for i in rivals.size():
        var rival := rivals[i]
        rival.position.z -= (22.0 + sin(Time.get_ticks_msec() * 0.001 + float(i)) * 2.5) * delta
        if rival.position.z < player.position.z - 55.0:
            rival.position.z = player.position.z + 185.0 + float(i) * 34.0

    if camera:
        var desired := player.global_position + (Vector3(0, 4.8, 10.5) if third_person else Vector3(0, 1.55, -0.15))
        camera.global_position = camera.global_position.lerp(desired, delta * 4.5)
        camera.look_at(player.global_position + (Vector3(0, 1.0, -6.5) if third_person else Vector3(0, 1.5, -24.0)), Vector3.UP)

    if speed_label:
        speed_label.text = "%03d KM/H" % int(abs(speed) * 3.6)

func _start_menu_music_if_available() -> void:
    # The supplied soundtrack is stored at GodotProject/audio/menu_theme.mp3.
    # It stays active after leaving the menu and loops for the whole session.
    var music_path := "res://audio/menu_theme.mp3"
    if not ResourceLoader.exists(music_path):
        push_warning("SHACAL soundtrack is missing: " + music_path)
        return

    var music_stream := load(music_path) as AudioStreamMP3
    if music_stream == null:
        push_warning("SHACAL soundtrack could not be loaded as MP3.")
        return

    music_stream.loop = true
    menu_music = AudioStreamPlayer.new()
    menu_music.name = "BackgroundMusic"
    menu_music.stream = music_stream
    menu_music.volume_db = -7.0
    menu_music.autoplay = false
    add_child(menu_music)
    menu_music.play()

func _build_menu() -> void:
    menu_layer = CanvasLayer.new()
    add_child(menu_layer)

    var backdrop := ColorRect.new()
    backdrop.color = Color(0.008, 0.018, 0.035, 0.97)
    backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    menu_layer.add_child(backdrop)

    var stripe := ColorRect.new()
    stripe.color = Color(0.02, 0.65, 0.88, 0.9)
    stripe.position = Vector2(0, 0)
    stripe.size = Vector2(1280, 5)
    backdrop.add_child(stripe)

    var column := VBoxContainer.new()
    column.set_anchors_preset(Control.PRESET_CENTER)
    column.position = Vector2(-285, -285)
    column.size = Vector2(570, 570)
    column.add_theme_constant_override("separation", 13)
    backdrop.add_child(column)

    var eyebrow := Label.new()
    eyebrow.text = "EEHIV STUDIOS  /  MOBILE RACING"
    eyebrow.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    eyebrow.add_theme_font_size_override("font_size", 15)
    eyebrow.add_theme_color_override("font_color", Color(0.45, 0.72, 0.82))
    column.add_child(eyebrow)

    var title := Label.new()
    title.text = "SHACAL"
    title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    title.add_theme_font_size_override("font_size", 78)
    title.add_theme_color_override("font_color", Color(0.15, 0.86, 1.0))
    column.add_child(title)

    var subtitle := Label.new()
    subtitle.text = "STREET RACING"
    subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    subtitle.add_theme_font_size_override("font_size", 22)
    subtitle.add_theme_color_override("font_color", Color(0.82, 0.91, 0.96))
    column.add_child(subtitle)

    var gap := Control.new()
    gap.custom_minimum_size = Vector2(0, 8)
    column.add_child(gap)

    var map_label := Label.new()
    map_label.text = "ВЫБЕРИ ЛОКАЦИЮ"
    map_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    map_label.add_theme_font_size_override("font_size", 17)
    map_label.add_theme_color_override("font_color", Color(0.62, 0.76, 0.82))
    column.add_child(map_label)

    for i in track_names.size():
        var b := Button.new()
        b.text = "  %02d    %s" % [i + 1, track_names[i]]
        b.custom_minimum_size = Vector2(0, 58)
        b.add_theme_font_size_override("font_size", 19)
        b.add_theme_color_override("font_color", Color(0.9, 0.96, 1.0))
        b.add_theme_color_override("font_hover_color", accent_colors[i])
        b.pressed.connect(_select_track.bind(i))
        column.add_child(b)

    var start := Button.new()
    start.text = "НАЧАТЬ ЗАЕЗД"
    start.custom_minimum_size = Vector2(0, 68)
    start.add_theme_font_size_override("font_size", 24)
    start.add_theme_color_override("font_color", Color(0.08, 0.12, 0.16))
    start.add_theme_color_override("font_hover_color", Color(0.0, 0.0, 0.0))
    start.add_theme_stylebox_override("normal", _button_style(Color(0.12, 0.86, 0.78)))
    start.add_theme_stylebox_override("hover", _button_style(Color(0.35, 1.0, 0.9)))
    start.pressed.connect(_start_race)
    column.add_child(start)

    var footer := Label.new()
    footer.text = "TOUCH CONTROLS  •  LANDSCAPE MODE"
    footer.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    footer.add_theme_font_size_override("font_size", 13)
    footer.add_theme_color_override("font_color", Color(0.38, 0.52, 0.6))
    column.add_child(footer)

func _button_style(color: Color) -> StyleBoxFlat:
    var style := StyleBoxFlat.new()
    style.bg_color = color
    style.corner_radius_top_left = 12
    style.corner_radius_top_right = 12
    style.corner_radius_bottom_left = 12
    style.corner_radius_bottom_right = 12
    style.content_margin_left = 14
    style.content_margin_right = 14
    return style

func _select_track(index: int) -> void:
    selected_track = index

func _start_race() -> void:
    menu_layer.queue_free()
    _build_track()
    _build_hud()
    race_started = true

func _build_track() -> void:
    rivals.clear()

    var env := WorldEnvironment.new()
    var environment := Environment.new()
    environment.background_mode = Environment.BG_SKY
    environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    environment.ambient_light_color = Color(0.62, 0.7, 0.82)
    environment.ambient_light_energy = 0.8
    environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
    environment.fog_enabled = true
    environment.fog_light_color = track_colors[selected_track].lightened(0.55)
    environment.fog_density = 0.006
    env.environment = environment
    add_child(env)

    var sun := DirectionalLight3D.new()
    sun.rotation_degrees = Vector3(-48, -28, 0)
    sun.light_energy = 1.35
    sun.shadow_enabled = true
    sun.directional_shadow_max_distance = 100.0
    add_child(sun)

    _box("Asphalt", Vector3(0, -0.18, -ROAD_LENGTH * 0.5), Vector3(19, 0.35, ROAD_LENGTH), Color(0.045, 0.052, 0.065))
    _box("Left sidewalk", Vector3(-10.4, -0.02, -ROAD_LENGTH * 0.5), Vector3(2.0, 0.45, ROAD_LENGTH), Color(0.23, 0.25, 0.27))
    _box("Right sidewalk", Vector3(10.4, -0.02, -ROAD_LENGTH * 0.5), Vector3(2.0, 0.45, ROAD_LENGTH), Color(0.23, 0.25, 0.27))
    _box("Left curb", Vector3(-9.45, 0.16, -ROAD_LENGTH * 0.5), Vector3(0.22, 0.28, ROAD_LENGTH), Color(0.72, 0.73, 0.7))
    _box("Right curb", Vector3(9.45, 0.16, -ROAD_LENGTH * 0.5), Vector3(0.22, 0.28, ROAD_LENGTH), Color(0.72, 0.73, 0.7))

    for z in range(-int(ROAD_LENGTH), 10, 12):
        _box("Lane dash", Vector3(0, 0.012, z), Vector3(0.18, 0.035, 5.2), Color(0.95, 0.86, 0.58))
        _box("Lane edge", Vector3(-6.0, 0.012, z), Vector3(0.10, 0.025, 5.2), Color(0.75, 0.8, 0.82))
        _box("Lane edge", Vector3(6.0, 0.012, z), Vector3(0.10, 0.025, 5.2), Color(0.75, 0.8, 0.82))

    _build_city_scenery()

    player = _make_car("PLAYER", Color(0.025, 0.48, 0.95), Vector3(0, 0.25, 0))
    player.scale = Vector3.ONE * 1.0

    var names := ["rightcod", "eehiv", "numpadov"]
    var colors := [Color(0.9, 0.12, 0.1), Color(0.1, 0.78, 0.36), Color(0.98, 0.58, 0.06)]
    for i in names.size():
        var rival := _make_car(names[i], colors[i], Vector3(-4.2 + float(i) * 4.2, 0.25, -35.0 - float(i) * 25.0))
        rivals.append(rival)

    camera = Camera3D.new()
    camera.current = true
    camera.fov = 74.0
    camera.position = Vector3(0, 4.8, 10.5)
    add_child(camera)
    camera.look_at(player.position + Vector3(0, 1, -6), Vector3.UP)

func _build_city_scenery() -> void:
    var facade := track_colors[selected_track]
    for side in [-1, 1]:
        for n in BUILDING_COUNT:
            var z := -float(n) * 13.0 - 8.0
            var height := 9.0 + float((n * 7 + selected_track * 5) % 17)
            var width := 6.5 + float(n % 3) * 1.4
            var depth := 8.0 + float(n % 2) * 2.0
            var x := float(side) * (16.5 + float(n % 3) * 2.0)
            var building_color := facade.lightened(float(n % 5) * 0.035)
            _box("Building", Vector3(x, height * 0.5, z), Vector3(width, height, depth), building_color)
            _box("Roof trim", Vector3(x, height + 0.12, z), Vector3(width + 0.25, 0.24, depth + 0.25), building_color.darkened(0.45))

            var columns := 2
            var floors := int(height / 3.2)
            for floor in floors:
                for col in columns:
                    var wx := x + (float(col) - 1.0) * (width * 0.27)
                    var wy := 1.7 + float(floor) * 2.25
                    var window_color := Color(0.13, 0.26, 0.38)
                    if (n + floor + col) % 4 == 0:
                        window_color = Color(0.95, 0.68, 0.28)
                    var window_mat := _material(window_color, 0.25, 0.25)
                    if window_color.r > 0.8:
                        window_mat.emission_enabled = true
                        window_mat.emission = window_color
                        window_mat.emission_energy_multiplier = 0.35
                    _box_with_material(null, "Window", Vector3(wx, wy, z + depth * 0.5 + 0.035), Vector3(width * 0.18, 0.95, 0.07), window_mat)

            if n % 7 == 0:
                var sign_color := accent_colors[selected_track]
                var sign_mat := _material(sign_color, 0.3)
                sign_mat.emission_enabled = true
                sign_mat.emission = sign_color
                sign_mat.emission_energy_multiplier = 1.2
                _box_with_material(null, "Neon sign", Vector3(x, 2.4, z + depth * 0.5 + 0.12), Vector3(width * 0.72, 0.48, 0.12), sign_mat)

        for n in range(0, BUILDING_COUNT, 3):
            var z := -float(n) * 13.0 - 8.0
            _street_light(float(side) * 11.6, z)
        for n in range(1, BUILDING_COUNT, 5):
            var z := -float(n) * 13.0 - 8.0
            _tree(float(side) * 12.8, z)

func _street_light(x: float, z: float) -> void:
    _cylinder("Lamp post", Vector3(x, 3.1, z), 0.09, 6.2, Color(0.16, 0.19, 0.22))
    _box("Lamp arm", Vector3(x - signf(x) * 0.65, 6.05, z), Vector3(1.35, 0.1, 0.12), Color(0.16, 0.19, 0.22))
    var lamp := _material(Color(0.75, 0.9, 1.0), 0.2)
    lamp.emission_enabled = true
    lamp.emission = Color(0.45, 0.78, 1.0)
    lamp.emission_energy_multiplier = 1.8
    _box_with_material(null, "LED lamp", Vector3(x - signf(x) * 1.15, 5.92, z), Vector3(0.5, 0.12, 0.35), lamp)

func _tree(x: float, z: float) -> void:
    _cylinder("Tree trunk", Vector3(x, 1.0, z), 0.22, 2.0, Color(0.25, 0.16, 0.1))
    var crown := SphereMesh.new()
    crown.radius = 1.25
    crown.height = 2.5
    _mesh_instance(null, "Tree crown", crown, Vector3(x, 2.65, z), _material(Color(0.06, 0.28, 0.17), 0.9))

func _make_car(label: String, color: Color, at: Vector3) -> Node3D:
    var car := Node3D.new()
    car.name = label
    car.position = at
    add_child(car)

    var paint := _material(color, 0.24, 0.72)
    var dark_paint := _material(color.darkened(0.32), 0.3, 0.55)
    var glass := _material(Color(0.035, 0.11, 0.17), 0.12, 0.35)
    var rubber := _material(Color(0.012, 0.014, 0.019), 0.92)
    var chrome := _material(Color(0.48, 0.55, 0.61), 0.2, 0.85)

    _box_with_material(car, "Lower chassis", Vector3(0, 0.47, 0), Vector3(2.0, 0.48, 4.35), dark_paint)
    _box_with_material(car, "Sculpted body", Vector3(0, 0.72, 0), Vector3(1.92, 0.62, 4.05), paint)
    _box_with_material(car, "Hood", Vector3(0, 0.94, -1.25), Vector3(1.78, 0.22, 1.25), paint)
    _box_with_material(car, "Rear deck", Vector3(0, 0.94, 1.48), Vector3(1.78, 0.22, 0.8), paint)
    _box_with_material(car, "Cabin", Vector3(0, 1.23, 0.18), Vector3(1.48, 0.82, 1.92), dark_paint)
    _box_with_material(car, "Roof", Vector3(0, 1.67, 0.22), Vector3(1.42, 0.12, 1.45), paint)
    _box_with_material(car, "Front windshield", Vector3(0, 1.39, -0.77), Vector3(1.34, 0.48, 0.055), glass)
    _box_with_material(car, "Rear windshield", Vector3(0, 1.39, 1.08), Vector3(1.3, 0.42, 0.055), glass)
    for side in [-1, 1]:
        _box_with_material(car, "Side window", Vector3(float(side) * 0.755, 1.38, 0.15), Vector3(0.045, 0.48, 1.32), glass)
        _box_with_material(car, "Side skirt", Vector3(float(side) * 0.94, 0.43, 0.0), Vector3(0.12, 0.18, 2.5), dark_paint)
        _box_with_material(car, "Mirror", Vector3(float(side) * 0.88, 1.13, -0.72), Vector3(0.22, 0.14, 0.25), paint)

    _box_with_material(car, "Front bumper", Vector3(0, 0.48, -2.13), Vector3(1.95, 0.3, 0.2), chrome)
    _box_with_material(car, "Front grille", Vector3(0, 0.63, -2.245), Vector3(0.78, 0.22, 0.035), rubber)
    _box_with_material(car, "Rear bumper", Vector3(0, 0.48, 2.13), Vector3(1.95, 0.3, 0.2), chrome)
    for side in [-1, 1]:
        var head := _material(Color(0.8, 0.93, 1.0), 0.18)
        head.emission_enabled = true
        head.emission = Color(0.55, 0.82, 1.0)
        head.emission_energy_multiplier = 1.2
        _box_with_material(car, "LED headlight", Vector3(float(side) * 0.66, 0.82, -2.16), Vector3(0.48, 0.2, 0.08), head)
        var tail := _material(Color(0.95, 0.035, 0.025), 0.2)
        tail.emission_enabled = true
        tail.emission = Color(1.0, 0.015, 0.005)
        tail.emission_energy_multiplier = 0.8
        _box_with_material(car, "Tail light", Vector3(float(side) * 0.68, 0.82, 2.12), Vector3(0.42, 0.18, 0.08), tail)

    _box_with_material(car, "Rear spoiler", Vector3(0, 1.45, 1.85), Vector3(2.05, 0.09, 0.32), dark_paint)
    for side in [-1, 1]:
        _box_with_material(car, "Spoiler support", Vector3(float(side) * 0.62, 1.3, 1.82), Vector3(0.09, 0.32, 0.1), chrome)

    for x in [-1.0, 1.0]:
        for z in [-1.35, 1.35]:
            var wheel := MeshInstance3D.new()
            wheel.name = "Performance tire"
            var tire := CylinderMesh.new()
            tire.top_radius = 0.39
            tire.bottom_radius = 0.39
            tire.height = 0.24
            wheel.mesh = tire
            wheel.position = Vector3(x, 0.4, z)
            wheel.rotation_degrees.z = 90
            wheel.material_override = rubber
            car.add_child(wheel)
            var hub := MeshInstance3D.new()
            var hub_mesh := CylinderMesh.new()
            hub_mesh.top_radius = 0.2
            hub_mesh.bottom_radius = 0.2
            hub_mesh.height = 0.255
            hub.mesh = hub_mesh
            hub.position = Vector3(x * 1.015, 0.4, z)
            hub.rotation_degrees.z = 90
            hub.material_override = chrome
            car.add_child(hub)
    return car

func _box(name: String, at: Vector3, size: Vector3, color: Color) -> void:
    _box_with_material(null, name, at, size, _material(color))

func _box_with_material(parent: Node3D, name: String, at: Vector3, size: Vector3, mat: Material) -> void:
    var mesh := MeshInstance3D.new()
    mesh.name = name
    var shape := BoxMesh.new()
    shape.size = size
    mesh.mesh = shape
    mesh.position = at
    mesh.material_override = mat
    if parent == null:
        add_child(mesh)
    else:
        parent.add_child(mesh)

func _cylinder(name: String, at: Vector3, radius: float, height: float, color: Color) -> void:
    var shape := CylinderMesh.new()
    shape.top_radius = radius
    shape.bottom_radius = radius
    shape.height = height
    _mesh_instance(null, name, shape, at, _material(color))

func _mesh_instance(parent: Node3D, name: String, shape: Mesh, at: Vector3, mat: Material) -> void:
    var mesh := MeshInstance3D.new()
    mesh.name = name
    mesh.mesh = shape
    mesh.position = at
    mesh.material_override = mat
    if parent == null:
        add_child(mesh)
    else:
        parent.add_child(mesh)

func _material(color: Color, roughness: float = 0.55, metallic: float = 0.0) -> StandardMaterial3D:
    var mat := StandardMaterial3D.new()
    mat.albedo_color = color
    mat.roughness = roughness
    mat.metallic = metallic
    return mat

func _build_hud() -> void:
    hud_layer = CanvasLayer.new()
    add_child(hud_layer)
    var root := Control.new()
    root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    hud_layer.add_child(root)

    speed_label = Label.new()
    speed_label.text = "000 KM/H"
    speed_label.position = Vector2(30, 22)
    speed_label.add_theme_font_size_override("font_size", 38)
    speed_label.add_theme_color_override("font_color", Color(0.25, 0.92, 1.0))
    root.add_child(speed_label)

    var hint := Label.new()
    hint.text = "SHACAL  /  " + track_names[selected_track]
    hint.position = Vector2(32, 70)
    hint.add_theme_font_size_override("font_size", 17)
    hint.add_theme_color_override("font_color", Color(0.86, 0.93, 0.98))
    root.add_child(hint)

    _control_button(root, "◀", Vector2(32, -112), Vector2(100, 82), func(): steer = -1.0, func(): steer = 0.0)
    _control_button(root, "▶", Vector2(144, -112), Vector2(100, 82), func(): steer = 1.0, func(): steer = 0.0)
    _control_button(root, "GAS", Vector2(-235, -112), Vector2(108, 86), func(): accelerating = true, func(): accelerating = false)
    _control_button(root, "BRAKE", Vector2(-117, -112), Vector2(108, 86), func(): braking = true, func(): braking = false)

    var view := Button.new()
    view.text = "CAM"
    view.position = Vector2(-105, 24)
    view.size = Vector2(85, 52)
    view.set_anchors_preset(Control.PRESET_TOP_RIGHT)
    view.add_theme_font_size_override("font_size", 18)
    view.pressed.connect(func(): third_person = not third_person)
    root.add_child(view)

func _control_button(parent: Control, caption: String, offset: Vector2, dimensions: Vector2, down: Callable, up: Callable) -> void:
    var button := Button.new()
    button.text = caption
    button.size = dimensions
    button.position = offset
    button.set_anchors_preset(Control.PRESET_BOTTOM_LEFT if offset.x >= 0 else Control.PRESET_BOTTOM_RIGHT)
    button.add_theme_font_size_override("font_size", 24)
    button.button_down.connect(down)
    button.button_up.connect(up)
    parent.add_child(button)
