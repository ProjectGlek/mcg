extends Node
class_name EnemyFactory

signal enemy_died(instance : Enemy)

@export var EnemyTypes : Dictionary[String, EnemyTypeData]
#@export var BaseScene : PackedScene

func _ready() -> void:
	pass

func _process(delta: float) -> void:
	pass

func spawn(pos : Vector2, target : Node2D, type_id : String) -> void: 
	var data := EnemyTypes[type_id]
	var instace := data.baseScene.instantiate()
	instace.global_position = pos
	add_child(instace)
	instace.read_data(EnemyTypes[type_id])
	instace.behavior.setup_behavior(instace, target)
	instace.enemy_died.connect(enemy_died.emit.bind(instace))
