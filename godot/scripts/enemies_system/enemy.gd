extends CharacterBody2D
class_name Enemy

signal enemy_died

@export var type_data : EnemyTypeData
@onready var sprite : AnimatedSprite2D = get_node("AnimatedSprite2D")

var enemy_name : String
var speed : int
var behavior : DefaultBehavior
var target : Node2D

func _ready() -> void:
	read_data(type_data)

func read_data(data : EnemyTypeData) -> void:
	enemy_name = data.name
	sprite.sprite_frames = data.frames
	$BodyHitbox.shape = data.hitbox
	$EnterArea/EnterHitbox.shape = data.hitbox
	behavior = data.behavior_script.new()
	speed = data.speed
	behavior.setup_behavior(self, target)


func _process(delta: float) -> void:
	pass
	#animation(behavior.update_behavior(delta))
	
func _physics_process(delta: float) -> void:
	animation(behavior.update_behavior(delta))

func animation(move_direction : Vector2) -> void: 
	if abs(move_direction.x) > abs(move_direction.y) :
		if move_direction.x > 0 :
			sprite.animation = "walk_right"
			sprite.play()
		else : 
			sprite.animation = "walk_left"
			sprite.play()
	else :
		if move_direction.y > 0 :
			sprite.animation = "walk_down"
			sprite.play()
		else : 
			sprite.animation = "walk_up"
			sprite.play()

func get_damage() -> void:
	die()

func die() -> void:
	enemy_died.emit()
	queue_free()

func _on_area_2d_body_entered(body: Node2D) -> void:
	if body.has_method("get_damage"):
		body.get_damage(self)
		die()
