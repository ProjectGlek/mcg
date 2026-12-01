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
	var instace : Enemy = data.baseScene.instantiate()
	instace.global_position = pos
	instace.type_data = data
	instace.target = target
	instace.enemy_died.connect(enemy_died.emit.bind(instace))
	add_child(instace)
