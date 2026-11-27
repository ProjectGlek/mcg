class_name DefaultBehavior

var target : Node2D
var origin : Enemy

func setup_behavior(origin : Enemy, target : Node2D) -> void:
	self.origin = origin
	self.target = target

func update_behavior(delta : float) -> void:
	var direction : Vector2 = (target.global_position - origin.position).normalized()
	origin.velocity = direction * origin.speed
	origin.move_and_slide()
	if abs(direction.x) > abs(direction.y) :
		if direction.x > 0 :
			origin.sprite.animation = "walk_right"
		else : 
			origin.sprite.animation = "walk_left"
	else :
		if direction.y > 0 :
			origin.sprite.animation = "walk_down"
		else : 
			origin.sprite.animation = "walk_up"
