class_name Meteor
extends Node2D

@export var flight_speed: int = 400
@export var visible_impact: float = 3
@export var warning_time: float = 2

@onready var sprite: AnimatedSprite2D = $Sprite
@onready var impact: Sprite2D = $Impact
@onready var shadow: Sprite2D = $Shadow
@onready var collision: CollisionShape2D = $Collision

var destination: Vector2
var state: String = "warning"

func _ready() -> void:
	sprite.hide()
	sprite.rotation = Vector2.DOWN.angle_to(destination - global_position)
	shadow.global_position = destination
	impact.global_position = destination
	impact.global_scale = global_scale
	_update_shadow(0.0)
	destination.y -= 20 * scale.x

	var flight_time := global_position.distance_to(destination) / flight_speed
	var shadow_duration := maxf(warning_time, 0.0) + flight_time
	create_tween().tween_method(_update_shadow, 0.0, 1.0, shadow_duration)

	await get_tree().create_timer(warning_time, false).timeout
	sprite.show()
	state = "flight"

func _update_shadow(progress: float) -> void:
	shadow.scale = Vector2.ONE * lerpf(0.2, 2.0, progress)
	shadow.modulate.a = lerpf(0.6, 1.0, progress)

func _process(delta: float) -> void:
	if state == "flight":
		global_position = global_position.move_toward(destination, flight_speed * delta)
		if global_position == destination:
			shadow.hide()
			sprite.offset = Vector2(0, 20)
			sprite.rotation = 0
			state = "explode"
			sprite.play(&"explode")
			impact.show()
			collision.set_deferred("disabled", false)
			await sprite.animation_finished
			collision.set_deferred("disabled", true)
			state = "impact"
			sprite.stop()
			sprite.hide()
			create_tween().tween_property(impact, "modulate:a", 0.0, visible_impact)

func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("Enemies"):
		body.get_damage()
