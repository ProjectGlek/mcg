extends CharacterBody2D

signal player_died


@export var skins: Dictionary[String, SpriteFrames]
@export var speed = 400
@export var bullet : PackedScene

var screen_size
var sprite
var idle : float = 0
var bullet_kd : bool = false
var hp_bar : ProgressBar
var regen_kd : float = 5
var alive : bool = true
var shot_kd : float = 0.9
@export var shooting_radius : int = 300
var bullet_scale : float = 1
#Exp module
signal new_level(level : int)
var exp : float = 0
#var exp_levels : Array[float] = [100, 150, 200, 250, 300]
var exp_per_lvl = 150
var level : int = 0

func gain_exp(exp_gained : int) -> void:
	exp += exp_gained
	#if level < exp_levels.size() and exp > exp_per_lvl:
	if exp > exp_per_lvl:
		level += 1
		new_level.emit(level)
		exp = 0
		
func get_level_progress() -> float:
	return exp / exp_per_lvl 
##
## Skill module 
@export var aviable_skills: Array[Skill]
var skills: Array[Skill]

func apply_skill(name : String, value : float) -> void:
	if name == "speed":
		speed += value
	elif name == "shot_kd":
		shot_kd += value
		shot_kd = clamp(shot_kd, 0.3, 10)
	elif name == "size":
		$AnimatedSprite2D.scale += Vector2(value, value)
		$CollisionShape2D.scale += Vector2(value, value)
		$AnimatedSprite2D.scale = clamp($AnimatedSprite2D.scale, Vector2(1,1), Vector2(14,14))
		$CollisionShape2D.scale = clamp($CollisionShape2D.scale, Vector2(1,1), Vector2(14,14))
	elif name == "hp":
		hp_bar.max_value += value
	elif name == "boom":
		bullet_scale += value
		bullet_scale = clamp(bullet_scale, 0.1, 5)
##

func _ready() -> void:
	screen_size = get_viewport_rect().size
	sprite = get_node("AnimatedSprite2D")
	hp_bar = $HPBar

func _draw() -> void:
	var step := TAU / 16.0
	for i in range(16):
		var start := i * step
		var color := Color.WHITE
		color.a = 0.13
		draw_arc(Vector2.ZERO, shooting_radius, start, start + step * 0.6, 2, color, 15, true)

func _process(delta: float) -> void:
	shoot()
	if hp_bar.value < hp_bar.max_value:
		regen_kd -= delta
	if regen_kd < 0:
		regen_kd = 5
		regen()
	#velocity = Vector2.ZERO
	#if Input.is_action_pressed("move_right"):
		#velocity.x += 1
	#if Input.is_action_pressed("move_left"):
		#velocity.x -= 1
	#if Input.is_action_pressed("move_down"):
		#velocity.y += 1
	#if Input.is_action_pressed("move_up"):
		#velocity.y -= 1
	velocity = $"../GUI/PipaloLiteSafeArea/Control/PipaloLiteJoystick".output
	if Input.is_action_pressed("shoot"):
		if !bullet_kd:
			shoot()
	if velocity.length() > 0:
		velocity = velocity.normalized() * speed
		sprite.play()
		sprite.animation = "walk"
		sprite.flip_h = velocity.x < 0
		idle = 0
		#velocity += velocity * delta
		move_and_slide()
		
	if velocity.x == 0 && velocity.y == 0:
		idle += delta
		
	if idle >= 5: 
		sprite.play()
		sprite.animation = "idle"
	elif velocity.length() == 0:
		sprite.stop();


func _on_body_entered(body: Node2D) -> void:
	get_node("CollisionShape2D").set_deferred("disabled", true)

func get_damage(source: Node2D) -> void:
	hp_bar.value -= 1
	hp_bar.show()
	regen_kd = 5
	if hp_bar.value == hp_bar.min_value:
		player_died.emit()
	
	
func regen() -> void:
	if hp_bar.value < hp_bar.max_value:
		hp_bar.value += 1
		if hp_bar.value == hp_bar.max_value:
			hp_bar.hide()
		regen_kd = 1

func shoot() -> void: 
	var target = get_nearest_enemy()
	if target == null or bullet_kd or not alive:
		return
	var instace := bullet.instantiate()
	instace.scale = Vector2(bullet_scale, bullet_scale)
	instace.global_position = global_position
	instace.start = global_position
	instace.target = target
	instace.last_seen = target.position
	instace.last_been = global_position
	get_tree().current_scene.add_child(instace)
	bullet_kd = true
	await get_tree().create_timer(shot_kd).timeout
	bullet_kd = false
	
func get_nearest_enemy() -> Node2D:
	var enemies = get_tree().get_nodes_in_group("Enemies")

	var nearest_enemy = null
	var nearest_distance = INF

	for enemy in enemies:
		var distance = global_position.distance_to(enemy.global_position)

		if distance < nearest_distance:
			nearest_distance = distance
			nearest_enemy = enemy
	if nearest_enemy != null :
		var distance = global_position.distance_to(nearest_enemy.global_position)
		if distance > shooting_radius :
			return null
	return nearest_enemy
	
func set_skin(skin_name: String) -> void:
	sprite.sprite_frames = skins[skin_name]
