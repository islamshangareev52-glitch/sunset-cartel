extends Control
## Тач-управление: левый джойстик (движение), свайп справа (камера), кнопки.
## Все касания обрабатываются вручную — без Button-узлов, чтобы не было конфликтов.

signal interact_pressed

const STICK_RADIUS := 90.0

var move := Vector2.ZERO  # x вправо, y вперёд
var run := false
var in_car := false
var can_interact := false
var look_delta := Vector2.ZERO
var _stick_id := -1
var _stick_origin := Vector2.ZERO
var _stick_pos := Vector2.ZERO
var _look_id := -1


func _ready() -> void:
    set_anchors_preset(Control.PRESET_FULL_RECT)
    mouse_filter = Control.MOUSE_FILTER_IGNORE


func take_look() -> Vector2:
    var d := look_delta
    look_delta = Vector2.ZERO
    return d


func _btn_center(which: String) -> Vector2:
    var s := get_viewport_rect().size
    if which == "interact":
        return Vector2(s.x - 110.0, s.y - 110.0)
    return Vector2(s.x - 270.0, s.y - 90.0)


func _hit(which: String, p: Vector2) -> bool:
    var r := 70.0 if which == "interact" else 55.0
    return _btn_center(which).distance_to(p) <= r


func _input(event: InputEvent) -> void:
    var half := get_viewport_rect().size.x * 0.5
    if event is InputEventScreenTouch:
        var p: Vector2 = event.position
        if event.pressed:
            if _hit("interact", p):
                if can_interact or in_car:
                    interact_pressed.emit()
                return
            if (not in_car) and _hit("run", p):
                run = not run
                return
            if p.x < half and _stick_id == -1:
                _stick_id = event.index
                _stick_origin = p
                _stick_pos = p
            elif p.x >= half and _look_id == -1:
                _look_id = event.index
        else:
            if event.index == _stick_id:
                _stick_id = -1
                move = Vector2.ZERO
            if event.index == _look_id:
                _look_id = -1
    elif event is InputEventScreenDrag:
        if event.index == _stick_id:
            _stick_pos = event.position
            var d: Vector2 = _stick_pos - _stick_origin
            move = Vector2(d.x, -d.y) / STICK_RADIUS
            if move.length() > 1.0:
                move = move.normalized()
        elif event.index == _look_id:
            look_delta += event.relative


func _process(_delta: float) -> void:
    queue_redraw()


func _draw() -> void:
    var font := ThemeDB.fallback_font
    if _stick_id != -1:
        draw_circle(_stick_origin, STICK_RADIUS, Color(1, 1, 1, 0.12))
        draw_arc(_stick_origin, STICK_RADIUS, 0.0, TAU, 48, Color(1, 1, 1, 0.5), 3.0)
        var knob := _stick_origin + (_stick_pos - _stick_origin).limit_length(STICK_RADIUS)
        draw_circle(knob, 38.0, Color(1, 1, 1, 0.45))
    var ic := _btn_center("interact")
    var on := can_interact or in_car
    draw_circle(ic, 70.0, Color("ff2d95") if on else Color(1, 1, 1, 0.15))
    var label := "Выйти" if in_car else "Сесть"
    draw_string(font, ic + Vector2(-70, 10), label, HORIZONTAL_ALIGNMENT_CENTER, 140, 28, Color.WHITE)
    if not in_car:
        var rc := _btn_center("run")
        draw_circle(rc, 55.0, Color("00e5ff") if run else Color(1, 1, 1, 0.15))
        draw_string(font, rc + Vector2(-55, 10), "Бег", HORIZONTAL_ALIGNMENT_CENTER, 110, 26, Color.WHITE)
