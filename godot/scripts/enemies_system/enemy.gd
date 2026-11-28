extends CharacterBody2D
class_name Enemy

signal enemy_died

@export var type_data : EnemyTypeData
@onready var sprite : AnimatedSprite2D = get_node("AnimatedSprite2D")

var enemy_name : String
var speed : int
var behavior : DefaultBehavior

func _ready() -> void:
	if type_data != null: 
		read_data(type_data)

func read_data(data : EnemyTypeData) -> void:
	enemy_name = data.name
	sprite.sprite_frames = data.frames
	$BodyHitbox.shape = data.hitbox
	$EnterArea/EnterHitbox.shape = data.hitbox
	behavior = data.behavior_script.new()
	speed = data.speed


func _process(delta: float) -> void:
	var direction := behavior.update_behavior(delta)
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
		die()
