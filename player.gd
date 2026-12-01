extends CharacterBody3D
## Игрок: ходьба и бег. Параметры — из data/player.json.

var config := {}
var input_dir := Vector2.ZERO  # x вправо, y вперёд
var cam_yaw := 0.0
var run := false
var active := true


func _ready() -> void:
    var cs := CollisionShape3D.new()
    var cap := CapsuleShape3D.new()
    cap.radius = 0.4
    cap.height = 1.8
    cs.shape = cap
    cs.position.y = 0.9
    add_child(cs)
    var mi := MeshInstance3D.new()
    var cm := CapsuleMesh.new()
    cm.radius = 0.4
    cm.height = 1.8
    mi.mesh = cm
    mi.position.y = 0.9
    var mat := StandardMaterial3D.new()
    mat.albedo_color = Color(0.2, 0.8, 0.9)
    mi.material_override = mat
    add_child(mi)
    # «нос» — чтобы видеть, куда смотрит персонаж
    var nose := MeshInstance3D.new()
    var nb := BoxMesh.new()
    nb.size = Vector3(0.2, 0.2, 0.4)
    nose.mesh = nb
    nose.position = Vector3(0, 1.4, -0.4)
    add_child(nose)


func set_active(on: bool) -> void:
    active = on
    visible = on
    collision_layer = 1 if on else 0
    collision_mask = 1 if on else 0


func _physics_process(delta: float) -> void:
    if not active:
        return
    var walk := float(config.get("walk_speed", 4.0))
    var runs := float(config.get("run_speed", 8.0))
    var speed := runs if run else walk
    var fwd := Vector3(-sin(cam_yaw), 0, -cos(cam_yaw))
    var right := Vector3(cos(cam_yaw), 0, -sin(cam_yaw))
    var dir := fwd * input_dir.y + right * input_dir.x
    if dir.length() > 1.0:
        dir = dir.normalized()
    velocity.x = dir.x * speed
    velocity.z = dir.z * speed
    if not is_on_floor():
        velocity.y -= 20.0 * delta
    else:
        velocity.y = 0.0
    if dir.length() > 0.1:
        rotation.y = lerp_angle(rotation.y, atan2(-dir.x, -dir.z), clampf(delta * 10.0, 0.0, 1.0))
    move_and_slide()
