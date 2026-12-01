extends Node3D
## Главная сцена этапа 1 («серый ящик»).
## Строит район из примитивов, спавнит игрока и машину, ведёт камеру.

const PlayerScript = preload("res://src/entities/player.gd")
const VehicleScript = preload("res://src/entities/vehicle.gd")
const TouchScript = preload("res://src/ui/touch_controls.gd")
const MinimapScript = preload("res://src/ui/minimap.gd")

var world := {}
var player
var car
var cam: Camera3D
var controls
var minimap
var fps_label: Label
var in_car := false
var cam_yaw := 0.0
var cam_pitch := 0.35
var step := 74.0   # шаг сетки: квартал + дорога
var span := 222.0  # размер района целиком


func _load_json(path: String) -> Dictionary:
    var f := FileAccess.open(path, FileAccess.READ)
    if f == null:
        push_error("Нет файла: " + path)
        return {}
    var data = JSON.parse_string(f.get_as_text())
    if typeof(data) == TYPE_DICTIONARY:
        return data
    return {}


func _ready() -> void:
    world = _load_json("res://data/world.json")
    var vehicles := _load_json("res://data/vehicles.json")
    var player_cfg := _load_json("res://data/player.json")
    step = float(world.get("block_size", 60)) + float(world.get("road_width", 14))
    span = step * int(world.get("blocks", 3))
    _build_environment()
    _build_city()

    player = PlayerScript.new()
    player.config = player_cfg
    add_child(player)
    var ps: Array = world.get("player_spawn", [74, 90])
    player.position = Vector3(ps[0], 0.1, ps[1])

    car = VehicleScript.new()
    car.config = vehicles.get("test_car", {})
    add_child(car)
    var cs: Array = world.get("car_spawn", [80, 80])
    car.position = Vector3(cs[0], 0.1, cs[1])

    cam = Camera3D.new()
    cam.far = 500.0
    add_child(cam)
    cam.make_current()
    _build_ui()


func _build_ui() -> void:
    var layer := CanvasLayer.new()
    add_child(layer)
    controls = TouchScript.new()
    layer.add_child(controls)
    controls.interact_pressed.connect(_on_interact)
    minimap = MinimapScript.new()
    layer.add_child(minimap)
    minimap.setup(step, int(world.get("blocks", 3)), player, car)
    fps_label = Label.new()
    fps_label.position = Vector2(200, 12)
    fps_label.add_theme_font_size_override("font_size", 22)
    layer.add_child(fps_label)


func _build_environment() -> void:
    var env := Environment.new()
    env.background_mode = Environment.BG_COLOR
    env.background_color = Color(0.95, 0.55, 0.45)
    env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    env.ambient_light_color = Color(1.0, 0.8, 0.75)
    env.ambient_light_energy = 0.8
    env.fog_enabled = true
    env.fog_light_color = Color(0.95, 0.55, 0.45)
    env.fog_density = 0.004
    var we := WorldEnvironment.new()
    we.environment = env
    add_child(we)
    var sun := DirectionalLight3D.new()
    sun.rotation_degrees = Vector3(-30, -60, 0)
    sun.light_color = Color(1.0, 0.72, 0.52)
    add_child(sun)


func _box(pos: Vector3, size: Vector3, color: Color, collide: bool, glow := false) -> void:
    var mi := MeshInstance3D.new()
    var bm := BoxMesh.new()
    bm.size = size
    mi.mesh = bm
    var mat := StandardMaterial3D.new()
    mat.albedo_color = color
    if glow:
        mat.emission_enabled = true
        mat.emission = color
        mat.emission_energy_multiplier = 1.5
    mi.material_override = mat
    if collide:
        var sb := StaticBody3D.new()
        var cs := CollisionShape3D.new()
        var sh := BoxShape3D.new()
        sh.size = size
        cs.shape = sh
        sb.add_child(cs)
        sb.add_child(mi)
        sb.position = pos
        add_child(sb)
    else:
        mi.position = pos
        add_child(mi)


func _build_city() -> void:
    var n := int(world.get("blocks", 3))
    var rw := float(world.get("road_width", 14))
    var bs := float(world.get("block_size", 60))
    var rng := RandomNumberGenerator.new()
    rng.seed = int(world.get("seed", 1985))
    var palette := [Color("ff6fae"), Color("3ddad7"), Color("f9e2c2"), Color("a78bfa"), Color("ffb36b")]
    var neon := [Color("ff2d95"), Color("00e5ff")]
    # земля
    _box(Vector3(span / 2, -0.5, span / 2), Vector3(span + 400, 1, span + 400), Color("4a5a48"), true)
    # дороги
    for i in range(n + 1):
        var c: float = i * step
        _box(Vector3(c, 0.02, span / 2), Vector3(rw, 0.04, span + rw), Color("2b2d38"), false)
        _box(Vector3(span / 2, 0.03, c), Vector3(span + rw, 0.04, rw), Color("2b2d38"), false)
    # кварталы: по 4 здания
    for i in range(n):
        for j in range(n):
            var cx: float = i * step + step / 2
            var cz: float = j * step + step / 2
            _box(Vector3(cx, 0.015, cz), Vector3(bs, 0.03, bs), Color("8d8a96"), false)
            for p in range(4):
                var ox := -14.0 if p % 2 == 0 else 14.0
                var oz := -14.0 if p < 2 else 14.0
                var h := rng.randf_range(10.0, 40.0)
                var col: Color = palette[rng.randi() % palette.size()]
                _box(Vector3(cx + ox, h / 2, cz + oz), Vector3(24, h, 24), col, true)
                var nc: Color = neon[rng.randi() % neon.size()]
                _box(Vector3(cx + ox, h + 0.3, cz + oz), Vector3(24.4, 0.6, 24.4), nc, false, true)


func _physics_process(_delta: float) -> void:
    controls.can_interact = (not in_car) and player.global_position.distance_to(car.global_position) < 4.5
    controls.in_car = in_car
    var look: Vector2 = controls.take_look()
    cam_yaw -= look.x * 0.005
    cam_pitch = clampf(cam_pitch + look.y * 0.004, 0.05, 1.1)
    if in_car:
        car.throttle = controls.move.y
        car.steer = controls.move.x
    else:
        player.input_dir = controls.move
        player.cam_yaw = cam_yaw
        player.run = controls.run


func _process(delta: float) -> void:
    var target: Node3D = car if in_car else player
    var dist := 9.0 if in_car else 6.0
    if in_car:
        cam_yaw = lerp_angle(cam_yaw, car.rotation.y, clampf(delta * 1.5, 0.0, 1.0))
    var focus: Vector3 = target.global_position + Vector3(0, 1.5, 0)
    var offset := Vector3(sin(cam_yaw) * cos(cam_pitch), sin(cam_pitch), cos(cam_yaw) * cos(cam_pitch)) * dist
    cam.global_position = cam.global_position.lerp(focus + offset, clampf(delta * 12.0, 0.0, 1.0))
    cam.look_at(focus, Vector3.UP)
    fps_label.text = "FPS %d" % Engine.get_frames_per_second()


func _on_interact() -> void:
    if in_car:
        in_car = false
        car.driven = false
        car.throttle = 0.0
        car.steer = 0.0
        var side: Vector3 = -car.global_transform.basis.x * 2.6
        player.global_position = car.global_position + side + Vector3(0, 0.1, 0)
        player.velocity = Vector3.ZERO
        player.rotation.y = car.rotation.y
        player.set_active(true)
    elif player.global_position.distance_to(car.global_position) < 4.5:
        in_car = true
        car.driven = true
        player.set_active(false)
