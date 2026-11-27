extends CharacterBody2D

signal enemy_died

var speed = 200
var target : Node2D
var sprite : AnimatedSprite2D

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	sprite = get_node("AnimatedSprite2D")


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	var direction : Vector2 = (target.position - position).normalized()
	velocity = direction * speed
	move_and_slide()
	if abs(direction.x) > abs(direction.y) :
		if direction.x > 0 :
			sprite.animation = "walk_right"
		else : 
			sprite.animation = "walk_left"
	else :
		if direction.y > 0 :
			sprite.animation = "walk_down"
		else : 
			sprite.animation = "walk_up"
	
	
func get_damage() -> void:
	die()

func die() -> void:
	enemy_died.emit()
	queue_free()

func _on_area_2d_body_entered(body: Node2D) -> void:
	if body.has_method("get_damage"):
		body.get_damage(self)
