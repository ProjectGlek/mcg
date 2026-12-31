class_name Meteor
extends Node2D

@export var flight_time: float = 0.400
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

	var tween := create_tween().set_parallel()
	tween.tween_method(_update_shadow, 0.0, 1.0, warning_time + flight_time)
	tween.tween_callback(_start_flight).set_delay(warning_time)
	tween.tween_property(self, "global_position", destination, flight_time).set_delay(warning_time)
	tween.finished.connect(_explode)

func _start_flight() -> void:
	sprite.show()
	state = "flight"

func _update_shadow(progress: float) -> void:
	shadow.scale = Vector2.ONE * lerpf(0.2, 2.0, progress)
	shadow.modulate.a = lerpf(0.6, 1.0, progress)

func _explode() -> void:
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
	var tween := create_tween()
	tween.tween_property(impact, "modulate:a", 0.0, visible_impact)
	tween.tween_callback(queue_free)

func _on_body_entered(body: Node2D = null) -> void:
	if body.has_method("get_damage"):
		body.get_damage()
