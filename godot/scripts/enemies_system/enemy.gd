extends CharacterBody2D
class_name Enemy

signal enemy_died

@export var type_data : EnemyTypeData
@onready var sprite : AnimatedSprite2D = get_node("AnimatedSprite2D")

var enemy_name : String
var health : int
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
	health = data.health
	$BodyHitbox.position = data.hitbox_position
	$EnterArea/EnterHitbox.position = data.hitbox_position
	behavior.setup_behavior(self, target)


func _process(delta: float) -> void:
	pass
	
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

func get_damage(damageSource: Vector2 = Vector2.ZERO) -> void:
	health -= 1
	if health == 0 :
		die()
	else : 
		if damageSource == Vector2.ZERO:
			damageSource = target.global_position
		var direction := damageSource.direction_to(global_position)
		apply_force(direction * 800.0, 0.3)
		hit_flash()

func apply_force(force: Vector2, duration: float) -> void:
	var tween := create_tween()
	tween.set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	tween.tween_method(func(v: Vector2):move_and_collide(v * get_physics_process_delta_time()),
		force, Vector2.ZERO, duration
	)	

func hit_flash() -> void:
	sprite.self_modulate = Color(3, 3, 3)
	var tween = create_tween().tween_property(sprite, "self_modulate", Color.WHITE, 0.3)
	tween.set_trans(Tween.TRANS_EXPO)
	tween.set_ease(Tween.EASE_IN)


func die() -> void:
	enemy_died.emit()
	queue_free()

func _on_area_2d_body_entered(body: Node2D) -> void:
	if body.has_method("get_damage"):
		body.get_damage(self)
		get_damage()
