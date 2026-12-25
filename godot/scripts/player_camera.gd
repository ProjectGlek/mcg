extends Camera2D

## Чем больше значение, тем быстрее камера догоняет игрока. Лучше никогда не менять с 8
@export_range(0.1, 30.0, 0.1) var manual_speed := 8.0

@onready var _player: Node2D = get_parent()


func _ready() -> void:
	global_position = _player.global_position
	RenderingServer.frame_pre_draw.connect(_snap_canvas)


func _process(delta: float) -> void: 
	var weight := 1.0 - exp(-manual_speed * delta)
	global_position = global_position.lerp(_player.global_position, weight)


func _snap_canvas() -> void:
	if not is_current():
		return

	var viewport := get_viewport()
	var canvas := viewport.canvas_transform
	var stretch := viewport.get_stretch_transform()
	if stretch.determinant() == 0.0:#че это охуенный вопрос, надо разобраться потом
		return
	canvas.origin = stretch.affine_inverse() * (stretch * canvas.origin).round()
	viewport.canvas_transform = canvas
