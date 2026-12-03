extends Node3D

const ROAD_LENGTH := 260.0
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
var track_names := ["NEON CITY", "COAST HIGHWAY", "DESERT RUN"]
var track_colors := [Color(0.035, 0.055, 0.09), Color(0.12, 0.28, 0.34), Color(0.42, 0.25, 0.12)]

func _ready() -> void:
    _build_menu()

func _process(delta: float) -> void:
    if not race_started or player == null:
        return
    var target_speed := 34.0 if accelerating else 0.0
    if braking:
        target_speed = -8.0
    speed = move_toward(speed, target_speed, (18.0 if accelerating else 28.0) * delta)
    player.position.z -= speed * delta
    player.position.x += steer * (4.0 + abs(speed) * 0.12) * delta
    player.position.x = clampf(player.position.x, -7.0, 7.0)
    player.rotation.z = lerpf(player.rotation.z, -steer * 0.10, delta * 5.0)
    for i in rivals.size():
        var rival := rivals[i]
        rival.position.z -= (20.0 + sin(Time.get_ticks_msec() * 0.001 + float(i)) * 2.0) * delta
        if rival.position.z < player.position.z - 45.0:
            rival.position.z = player.position.z + 170.0 + float(i) * 32.0
    if camera:
        var desired := player.global_position + (Vector3(0, 4.2, 8.5) if third_person else Vector3(0, 1.5, 0.2))
        camera.global_position = camera.global_position.lerp(desired, delta * 5.0)
        camera.look_at(player.global_position + Vector3(0, 1.0, -5.0), Vector3.UP)
    if speed_label:
        speed_label.text = "%03d KM/H" % int(abs(speed) * 3.6)

func _build_menu() -> void:
    menu_layer = CanvasLayer.new()
    add_child(menu_layer)
    var panel := ColorRect.new()
    panel.color = Color(0.015, 0.025, 0.045, 0.96)
    panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    menu_layer.add_child(panel)
    var column := VBoxContainer.new()
    column.set_anchors_preset(Control.PRESET_CENTER)
    column.position = Vector2(-230, -220)
    column.size = Vector2(460, 440)
    column.add_theme_constant_override("separation", 18)
    panel.add_child(column)
    var title := Label.new()
    title.text = "SHACAL"
    title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    title.add_theme_font_size_override("font_size", 64)
    title.add_theme_color_override("font_color", Color(0.2, 0.85, 1.0))
    column.add_child(title)
    var subtitle := Label.new()
    subtitle.text = "STREET RACING"
    subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    subtitle.add_theme_font_size_override("font_size", 22)
    column.add_child(subtitle)
    var map_label := Label.new()
    map_label.text = "ВЫБЕРИ ТРАССУ"
    map_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    column.add_child(map_label)
    for i in track_names.size():
        var b := Button.new()
        b.text = track_names[i]
        b.custom_minimum_size = Vector2(0, 58)
        b.pressed.connect(_select_track.bind(i))
        column.add_child(b)
    var start := Button.new()
    start.text = "НАЧАТЬ ГОНКУ"
    start.custom_minimum_size = Vector2(0, 68)
    start.add_theme_color_override("font_color", Color(0.2, 0.95, 0.7))
    start.pressed.connect(_start_race)
    column.add_child(start)

func _select_track(index: int) -> void:
    selected_track = index

func _start_race() -> void:
    menu_layer.queue_free()
    _build_track()
    _build_hud()
    race_started = true

func _build_track() -> void:
    var env := WorldEnvironment.new()
    var environment := Environment.new()
    environment.background_mode = Environment.BG_SKY
    environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    environment.ambient_light_color = Color(0.55, 0.62, 0.75)
    environment.ambient_light_energy = 0.7
    environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
    env.environment = environment
    add_child(env)
    var sun := DirectionalLight3D.new()
    sun.rotation_degrees = Vector3(-48, -28, 0)
    sun.light_energy = 1.4
    sun.shadow_enabled = true
    add_child(sun)
    _box("Road", Vector3(0, -0.15, -90), Vector3(18, 0.3, ROAD_LENGTH), Color(0.075, 0.08, 0.095))
    _box("Left shoulder", Vector3(-9.5, -0.1, -90), Vector3(1, 0.2, ROAD_LENGTH), Color(0.25, 0.25, 0.27))
    _box("Right shoulder", Vector3(9.5, -0.1, -90), Vector3(1, 0.2, ROAD_LENGTH), Color(0.25, 0.25, 0.27))
    for z in range(-220, 30, 12):
        _box("Center line", Vector3(0, 0.025, z), Vector3(0.22, 0.035, 5), Color(0.95, 0.88, 0.55))
    var scenery_color: Color = track_colors[selected_track]
    for side in [-1, 1]:
        _box("Barrier", Vector3(side * 10.3, 0.65, -90), Vector3(0.5, 1.3, ROAD_LENGTH), Color(0.22, 0.28, 0.34))
        for n in range(22):
            var z := -float(n) * 11.0
            var height := 4.0 + float((n * 7) % 8)
            _box("Building", Vector3(side * (15.0 + float(n % 3) * 2.0), height * 0.5 - 0.2, z), Vector3(5, height, 7), scenery_color.lightened(float(n % 4) * 0.06))
    player = _make_car("PLAYER", Color(0.04, 0.55, 1.0), Vector3(0, 0.55, 0))
    var names := ["rightcod", "eehiv", "numpadov"]
    var colors := [Color(0.9, 0.18, 0.12), Color(0.15, 0.85, 0.35), Color(0.95, 0.65, 0.08)]
    for i in names.size():
        var rival := _make_car(names[i], colors[i], Vector3(-4.0 + float(i) * 4.0, 0.55, -32.0 - float(i) * 24.0))
        rivals.append(rival)
    camera = Camera3D.new()
    camera.current = true
    camera.position = Vector3(0, 4.2, 8.5)
    add_child(camera)
    camera.look_at(player.position + Vector3(0, 1, -5), Vector3.UP)

func _make_car(label: String, color: Color, at: Vector3) -> Node3D:
    var car := Node3D.new()
    car.name = label
    car.position = at
    add_child(car)
    _box_child(car, "Body", Vector3(0, 0.45, 0), Vector3(1.9, 0.65, 4.0), color)
    _box_child(car, "Cabin", Vector3(0, 1.0, 0.15), Vector3(1.45, 0.65, 1.9), color.darkened(0.25))
    _box_child(car, "Windshield", Vector3(0, 1.08, -0.55), Vector3(1.3, 0.42, 0.06), Color(0.12, 0.24, 0.32))
    for x in [-1.0, 1.0]:
        for z in [-1.25, 1.25]:
            var wheel := MeshInstance3D.new()
            var mesh := CylinderMesh.new()
            mesh.top_radius = 0.38
            mesh.bottom_radius = 0.38
            mesh.height = 0.22
            wheel.mesh = mesh
            wheel.position = Vector3(x, 0.32, z)
            wheel.rotation_degrees.z = 90
            wheel.material_override = _material(Color(0.025, 0.025, 0.03))
            car.add_child(wheel)
    for x in [-0.62, 0.62]:
        _box_child(car, "Headlight", Vector3(x, 0.55, -2.02), Vector3(0.38, 0.18, 0.04), Color(0.8, 0.92, 1.0))
    return car

func _box(name: String, at: Vector3, size: Vector3, color: Color) -> void:
    var mesh := MeshInstance3D.new()
    mesh.name = name
    var shape := BoxMesh.new()
    shape.size = size
    mesh.mesh = shape
    mesh.position = at
    mesh.material_override = _material(color)
    add_child(mesh)

func _box_child(parent: Node3D, name: String, at: Vector3, size: Vector3, color: Color) -> void:
    var mesh := MeshInstance3D.new()
    mesh.name = name
    var shape := BoxMesh.new()
    shape.size = size
    mesh.mesh = shape
    mesh.position = at
    mesh.material_override = _material(color)
    parent.add_child(mesh)

func _material(color: Color) -> StandardMaterial3D:
    var m := StandardMaterial3D.new()
    m.albedo_color = color
    m.roughness = 0.55
    return m

func _build_hud() -> void:
    hud_layer = CanvasLayer.new()
    add_child(hud_layer)
    var root := Control.new()
    root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    hud_layer.add_child(root)
    speed_label = Label.new()
    speed_label.text = "000 KM/H"
    speed_label.position = Vector2(30, 24)
    speed_label.add_theme_font_size_override("font_size", 34)
    root.add_child(speed_label)
    var hint := Label.new()
    hint.text = "SHACAL  •  " + track_names[selected_track]
    hint.position = Vector2(30, 68)
    hint.add_theme_font_size_override("font_size", 18)
    root.add_child(hint)
    _control_button(root, "◀", Vector2(35, -115), Vector2(95, 80), func(): steer = -1.0, func(): steer = 0.0)
    _control_button(root, "▶", Vector2(140, -115), Vector2(95, 80), func(): steer = 1.0, func(): steer = 0.0)
    _control_button(root, "GAS", Vector2(-230, -115), Vector2(105, 85), func(): accelerating = true, func(): accelerating = false)
    _control_button(root, "BRAKE", Vector2(-115, -115), Vector2(105, 85), func(): braking = true, func(): braking = false)
    var view := Button.new()
    view.text = "CAM"
    view.position = Vector2(-105, 24)
    view.size = Vector2(85, 52)
    view.set_anchors_preset(Control.PRESET_TOP_RIGHT)
    view.pressed.connect(func(): third_person = not third_person)
    root.add_child(view)

func _control_button(parent: Control, caption: String, offset: Vector2, dimensions: Vector2, down: Callable, up: Callable) -> void:
    var b := Button.new()
    b.text = caption
    b.size = dimensions
    b.position = offset
    b.set_anchors_preset(Control.PRESET_BOTTOM_LEFT if offset.x >= 0 else Control.PRESET_BOTTOM_RIGHT)
    b.add_theme_font_size_override("font_size", 24)
    b.button_down.connect(down)
    b.button_up.connect(up)
    parent.add_child(b)
