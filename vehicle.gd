extends CharacterBody3D
## Тестовая машина с аркадной физикой. Параметры — из data/vehicles.json.

var config := {}
var throttle := 0.0  # -1..1 (назад..вперёд)
var steer := 0.0     # -1..1 (влево..вправо)
var driven := false
var speed := 0.0


func _part(size: Vector3, pos: Vector3, color: Color, glow := false) -> void:
    var mi := MeshInstance3D.new()
    var bm := BoxMesh.new()
    bm.size = size
    mi.mesh = bm
    var mat := StandardMaterial3D.new()
    mat.albedo_color = color
    if glow:
        mat.emission_enabled = true
        mat.emission = color
    mi.material_override = mat
    mi.position = pos
    add_child(mi)


func _ready() -> void:
    var cs := CollisionShape3D.new()
    var sh := BoxShape3D.new()
    sh.size = Vector3(2.0, 1.0, 4.2)
    cs.shape = sh
    cs.position.y = 0.8
    add_child(cs)
    var col := Color(str(config.get("color", "#e5483b")))
    _part(Vector3(2.0, 0.8, 4.2), Vector3(0, 0.7, 0), col)
    _part(Vector3(1.7, 0.7, 2.2), Vector3(0, 1.4, 0.2), Color("20252e"))
    _part(Vector3(1.6, 0.2, 0.1), Vector3(0, 0.8, -2.1), Color("fff6c8"), true)


func _physics_process(delta: float) -> void:
    var max_speed := float(config.get("max_speed", 28.0))
    var max_rev := float(config.get("max_reverse", 8.0))
    var accel := float(config.get("accel", 12.0))
    var brake := float(config.get("brake", 30.0))
    var drag := float(config.get("drag", 5.0))
    var turn := float(config.get("turn_rate", 1.8))
    var t := throttle if driven else 0.0
    var target := t * (max_speed if t > 0.0 else max_rev)
    var rate := drag
    if t != 0.0:
        rate = brake if t * speed < 0.0 else accel
    speed = move_toward(speed, target, rate * delta)
    if driven:
        rotation.y -= steer * turn * delta * clampf(speed / 6.0, -1.0, 1.0)
    var fwd := -global_transform.basis.z
    velocity.x = fwd.x * speed
    velocity.z = fwd.z * speed
    if not is_on_floor():
        velocity.y -= 20.0 * delta
    else:
        velocity.y = 0.0
    move_and_slide()
    if is_on_wall():
        speed *= 0.6
