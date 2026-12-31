extends Timer

@export var base_spawn_time: int = 8
@export var spawn_time_range: int = 2
@export var target: CharacterBody2D
@export var destination_radius: int = 350
@export var max_meteors: int = 7
@export var meteor_slider: HSlider
@export var meteor_value: Label

const METEOR_SCENE = preload("res://scenes/meteor.tscn")

func start_timer():
	start(randi_range(base_spawn_time - spawn_time_range, base_spawn_time + spawn_time_range))

func spawn_meteor():
	var meteor := METEOR_SCENE.instantiate() as Meteor
	meteor.destination = get_meteor_destination()
	meteor.position = get_meteor_spawn_position() 
	add_child(meteor)
	
func get_meteor_destination() -> Vector2:
	var angle := randf() * TAU
	var radius := sqrt(randf()) * destination_radius
	var offset := Vector2.from_angle(angle) * radius
	var prediction := target.velocity * 0.2

	return target.global_position + prediction + offset

func _ready() -> void:
	start_timer()

func _on_timeout() -> void:
	for i in range(randi_range(1 , max_meteors)):
		spawn_meteor()
		await get_tree().create_timer(0.3, false).timeout
	start_timer()

func get_meteor_spawn_position() -> Vector2:
	var screen := get_viewport().get_visible_rect()
	var x := randf_range(screen.position.x, screen.end.x)
	var spawn_pos := Vector2(x, screen.position.y - 64.0)
	return target.get_canvas_transform().affine_inverse() * spawn_pos

func _on_meteor_plus_button_pressed() -> void:
	meteor_slider.value += meteor_slider.step
	meteor_value.text = "X%d" % int(meteor_slider.value)

func _on_meteor_minus_button_pressed() -> void:
	meteor_slider.value -= meteor_slider.step
	meteor_value.text = "X%d" % int(meteor_slider.value)

func _on_meteor_slider_value_changed(value: float) -> void:
	if value == 0:
		stop()
	else:
		max_meteors = 7 + 3 * (value - 1)
		destination_radius = 350 + 25 * (value - 1)
		base_spawn_time = 8 - (value - 1)
		start_timer()
	meteor_value.text = "X%d" % int(meteor_slider.value)
