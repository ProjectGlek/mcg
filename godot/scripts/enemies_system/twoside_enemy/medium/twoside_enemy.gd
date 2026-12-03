extends Enemy

func _ready() -> void:
	scale = Vector2(1.5,1.5)
	super()

func animation(move_direction : Vector2) -> void: 
	if move_direction.x > 0 :
		sprite.flip_h = false
	else : 
		sprite.flip_h = true
	sprite.play()
