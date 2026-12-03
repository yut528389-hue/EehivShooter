extends "res://main.gd"

# Mobile driving controls and visual polish layered over the stable city prototype.
var control_scale := 1.0

func _load_settings() -> void:
    super._load_settings()
    var config := ConfigFile.new()
    if config.load("user://driving_settings.cfg") == OK:
        control_scale = clampf(float(config.get_value("controls", "size", 1.0)), 0.8, 1.25)

func _save_settings() -> void:
    super._save_settings()
    var config := ConfigFile.new()
    config.load("user://driving_settings.cfg")
    config.set_value("controls", "size", control_scale)
    config.save("user://driving_settings.cfg")

func _build_menu() -> void:
    super._build_menu()
    var backdrop := menu_layer.get_child(0) as Control
    if backdrop == null or backdrop.get_child_count() < 2:
        return
    var content := backdrop.get_child(1) as VBoxContainer
    if content == null:
        return
    content.position = Vector2(-310, -345)
    content.size = Vector2(620, 690)

    var size_button := _make_button(_control_size_caption(), 0, 44)
    size_button.name = "ControlSizeSettingsButton"
    size_button.pressed.connect(_cycle_control_size)
    content.add_child(size_button)

    var multi_touch_hint := _label("MULTI-TOUCH: РУЛЬ + ГАЗ + ТОРМОЗ ОДНОВРЕМЕННО", 12, Color(0.35, 0.78, 0.86))
    multi_touch_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    content.add_child(multi_touch_hint)

func _control_size_caption() -> String:
    return "РАЗМЕР КНОПОК: %d%%" % int(round(control_scale * 100.0))

func _cycle_control_size() -> void:
    if control_scale < 0.9:
        control_scale = 1.0
    elif control_scale < 1.1:
        control_scale = 1.2
    else:
        control_scale = 0.85
    _save_settings()
    var button := menu_layer.find_child("ControlSizeSettingsButton", true, false) as Button
    if button:
        button.text = _control_size_caption()

func _build_hud() -> void:
    super._build_hud()
    _apply_control_scale()

func _apply_control_scale() -> void:
    if hud_layer == null or hud_layer.get_child_count() == 0:
        return
    var root := hud_layer.get_child(0) as Control
    if root == null:
        return
    var ring := root.find_child("VirtualJoystickVisual", true, false) as Control
    if ring:
        ring.scale = Vector2.ONE * control_scale
        ring.position = Vector2(159.0, -229.0) + Vector2(142.0, 142.0) * (1.0 - control_scale) * 0.5
    for child in root.get_children():
        if child is Panel and child != ring:
            var panel := child as Panel
            panel.scale = Vector2.ONE * control_scale
            panel.position -= panel.size * (control_scale - 1.0)
        elif child is Button and (child.text == "◀" or child.text == "▶"):
            var button := child as Button
            button.scale = Vector2.ONE * control_scale
            button.position -= button.size * (control_scale - 1.0) * 0.5

func _refresh_touch_controls() -> void:
    var viewport_size := get_viewport().get_visible_rect().size
    if viewport_size.x <= 0.0 or viewport_size.y <= 0.0:
        return

    var left_steer := 0.0
    var gas_pressed := false
    var brake_pressed := false
    var joystick_center := Vector2(viewport_size.x * 0.18, viewport_size.y * 0.78)
    var joystick_radius := viewport_size.x * 0.13 * control_scale

    # Each active finger is evaluated independently. One finger can steer while
    # another holds the accelerator or brake; no single-touch global state is used.
    for point_value in touch_points.values():
        var point: Vector2 = point_value
        if point.y >= viewport_size.y * 0.48 and point.x <= viewport_size.x * 0.49:
            if steering_mode == "joystick":
                var offset := point - joystick_center
                var axis := clampf(offset.x / maxf(joystick_radius, 1.0), -1.0, 1.0)
                if absf(axis) > absf(left_steer):
                    left_steer = axis
                    if joystick_knob:
                        joystick_knob.position = Vector2(49, 49) + Vector2(
                            clampf(offset.x, -joystick_radius, joystick_radius),
                            clampf(offset.y, -joystick_radius, joystick_radius)
                        ) * (44.0 / maxf(joystick_radius, 1.0))
            else:
                if point.x <= viewport_size.x * 0.23:
                    left_steer = minf(left_steer, -1.0)
                elif point.x <= viewport_size.x * 0.49:
                    left_steer = maxf(left_steer, 1.0)
        elif point.y >= viewport_size.y * 0.52 and point.x > viewport_size.x * 0.53:
            if point.x >= viewport_size.x * 0.76:
                gas_pressed = true
            else:
                brake_pressed = true

    if steering_mode == "joystick" and absf(left_steer) < 0.001 and joystick_knob:
        joystick_knob.position = Vector2(49, 49)
    steering = left_steer * steering_sensitivity
    accelerating = gas_pressed
    braking = brake_pressed

func _make_car(car_name: String, paint_color: Color, at: Vector3, parent: Node3D, scale_factor: float = 1.0) -> Node3D:
    var car := super._make_car(car_name, paint_color, at, parent, scale_factor)
    # Additional body accents help player and rival cars read clearly at speed.
    var accent := _material(paint_color.lightened(0.22), 0.28, 0.62)
    _box("HoodCenterAccent", Vector3(0, 1.09, -1.12), Vector3(0.09, 0.035, 1.18), accent, car)
    _box("RoofAntenna", Vector3(0.48, 1.83, 0.72), Vector3(0.035, 0.32, 0.035), Color(0.12, 0.14, 0.17), car)
    _box("RearPlate", Vector3(0, 0.7, 2.205), Vector3(0.55, 0.19, 0.025), Color(0.82, 0.86, 0.83), car)
    return car
