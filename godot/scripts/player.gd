extends CharacterBody2D

signal player_died


@export var skins: Dictionary[String, SpriteFrames]
@export var speed = 400
@export var bullet : PackedScene
@export var slider: HSlider
@export var value: Label
@export var radiusSlider: HSlider
@export var radiusValue: Label

var screen_size
var sprite
var idle : float = 0
var bullet_kd : bool = false
var hp_bar : ProgressBar
var regen_kd : float = 5
var alive : bool = true
var shot_kd : float = 0.9
@export var shooting_radius : int = 300
@export var shots_count : int = 1
var bullet_scale : float = 1
var shooting_active = true
#Exp module
signal new_level(level : int)
const MAX_LEVEL := 10
var exp : float = 0
#var exp_levels : Array[float] = [100, 150, 200, 250, 300]
var exp_per_lvl = 150
var level : int = 1

func gain_exp(exp_gained : int) -> void:
	if level >= MAX_LEVEL:
		return
	exp += exp_gained
	#if level < exp_levels.size() and exp > exp_per_lvl:
	if exp > exp_per_lvl:
		level += 1
		exp = 0
		new_level.emit(level)
		
func get_level_progress() -> float:
	if level >= MAX_LEVEL:
		return 1.0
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

func _process(delta: float) -> void:
	if shooting_active:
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

func get_damage(source: Node2D = null) -> void:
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
	if bullet_kd or not alive or shots_count <= 0:
		return
	var targets := get_nearest_enemies()
	if targets.is_empty():
		return

	bullet_kd = true
	for target in targets:
		var instance := bullet.instantiate()
		instance.scale = Vector2(bullet_scale, bullet_scale)
		instance.global_position = global_position
		instance.start = global_position
		instance.target = target
		instance.last_seen = target.position
		instance.last_been = global_position
		get_tree().current_scene.add_child(instance)

	await get_tree().create_timer(shot_kd).timeout
	bullet_kd = false

func get_nearest_enemies() -> Array[Node2D]:
	var targets : Array[Node2D] = []
	var origin := global_position
	for enemy : Node2D in get_tree().get_nodes_in_group("Enemies"):
		if enemy.is_queued_for_deletion():
			continue
		if origin.distance_to(enemy.global_position) <= shooting_radius:
			targets.append(enemy)

	targets.sort_custom(func(a, b):
		return origin.distance_squared_to(a.global_position) < origin.distance_squared_to(b.global_position)
	)
	return targets.slice(0, shots_count)
	
func set_skin(skin_name: String) -> void:
	sprite.sprite_frames = skins[skin_name]
	
func _on_slider_value_changed(value: float) -> void:
	shots_count = 1 + int(value)
	self.value.text = "+ " + str(int(value))

func _on_plus_button_pressed() -> void:
	slider.value += slider.step
	shots_count = 1 + int(slider.value)
	value.text = "+ " + str(int(slider.value))
	
func _on_minus_button_pressed() -> void:
	slider.value -= slider.step
	shots_count = 1 + int(slider.value)
	value.text = "+ " + str(int(slider.value))

func _on_radius_slider_value_changed(value: float) -> void:
	shooting_radius = int(value)
	radiusValue.text = str(shooting_radius)

func _on_plus_radius_button_pressed() -> void:
	radiusSlider.value += radiusSlider.step
	shooting_radius = int(radiusSlider.value)
	radiusValue.text = str(shooting_radius)

func _on_minus_radius_button_pressed() -> void:
	radiusSlider.value -= radiusSlider.step
	shooting_radius = int(radiusSlider.value)
	radiusValue.text = str(shooting_radius)

func _on_shooting_checkbox_toggled(toggled_on: bool) -> void:
	shooting_active = ! toggled_on
