extends Control
## Мини-карта-заглушка: сетка дорог + точки игрока и машины (север сверху).

const MAP_SIZE := 170.0
var step := 74.0
var blocks := 3
var player
var car


func setup(p_step: float, p_blocks: int, p_player, p_car) -> void:
    step = p_step
    blocks = p_blocks
    player = p_player
    car = p_car


func _ready() -> void:
    position = Vector2(16, 16)
    size = Vector2(MAP_SIZE, MAP_SIZE)
    mouse_filter = Control.MOUSE_FILTER_IGNORE


func _to_map(p: Vector3) -> Vector2:
    var k := (MAP_SIZE - 20.0) / (step * blocks)
    return Vector2(10.0 + p.x * k, 10.0 + p.z * k)


func _process(_delta: float) -> void:
    queue_redraw()


func _draw() -> void:
    draw_rect(Rect2(Vector2.ZERO, Vector2(MAP_SIZE, MAP_SIZE)), Color(0.05, 0.05, 0.1, 0.7))
    var full := step * blocks
    for i in range(blocks + 1):
        var c := i * step
        draw_line(_to_map(Vector3(c, 0, 0)), _to_map(Vector3(c, 0, full)), Color(0.5, 0.5, 0.6), 3.0)
        draw_line(_to_map(Vector3(0, 0, c)), _to_map(Vector3(full, 0, c)), Color(0.5, 0.5, 0.6), 3.0)
    draw_circle(_to_map(car.global_position), 5.0, Color("ff2d95"))
    if player.visible:
        var pp := _to_map(player.global_position)
        draw_circle(pp, 4.0, Color("00e5ff"))
        var f := Vector2(-sin(player.rotation.y), -cos(player.rotation.y))
        draw_line(pp, pp + f * 9.0, Color.WHITE, 2.0)
