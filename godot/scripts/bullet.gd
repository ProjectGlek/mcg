extends Area2D

var target : Node2D
var start : Vector2
var progress : float = 0
@export var speed : float = 500
@export var arc_height : int = 50
var last_seen : Vector2
var last_been : Vector2
var hit : bool = false
var time_left : float = 5

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	pass # Replace with function body.

# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	time_left -= delta
	if time_left <= 0 :
		queue_free()
	if target == null: 
		if not hit :
			position += (last_seen - last_been).normalized() * speed * delta
		return
	var target_pos = target.position
	var distance = start.distance_to(target_pos)#Считаем раастояние от старта до таргета
	progress += (speed * delta) / distance#увиличаем прогресс на пройденое расстояние относительно нужного
	var t = min(progress, 1.0)
	var straight = start.lerp(target_pos, t)
	var perpendicular = (target_pos - start).normalized().orthogonal()
	position = straight + perpendicular * sin(t * PI) * arc_height
	last_seen = target.position
	last_been = position
	

func _on_area_entered(area: Area2D) -> void:
	var enemy := area.get_parent() as Enemy
	if enemy != null:
		hit = true
		enemy.get_damage()
		$AnimatedSprite2D.play()
		await $AnimatedSprite2D.animation_finished
		queue_free()
