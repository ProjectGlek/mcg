class_name DefaultBehavior

var target : Node2D
var origin : Enemy

func setup_behavior(origin : Enemy, target : Node2D) -> void:
	self.origin = origin
	self.target = target

func update_behavior(delta : float) -> Vector2:
	var direction : Vector2 = (target.global_position - origin.global_position).normalized()
	origin.velocity = direction * origin.speed
	origin.move_and_slide()
	return direction
