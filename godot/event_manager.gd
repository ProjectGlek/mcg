extends Timer

@export var base_spawn_time: int = 15
@export var spawn_time_range: int = 3
@export var target: Node2D

const METEOR_SCENE = preload("res://scenes/meteor.tscn")

func start_timer():
	start(randi_range(base_spawn_time - spawn_time_range, base_spawn_time + spawn_time_range))

func spawn_meteor():
	var meteor := METEOR_SCENE.instantiate() as Meteor
	meteor.destination = target.global_position
	meteor.position = get_meteor_spawn_position() 
	add_child(meteor)
	
func _ready() -> void:
	start_timer()

func _on_timeout() -> void:
	spawn_meteor()
	start_timer()

func get_meteor_spawn_position() -> Vector2:
	var screen := get_viewport().get_visible_rect()
	var x := randf_range(screen.position.x, screen.end.x)
	var spawn_pos := Vector2(x, screen.position.y - 64.0)
	return target.get_canvas_transform().affine_inverse() * spawn_pos
