extends Node
class_name EnemyFactory

signal enemy_died(instance : Enemy)

@export var EnemyTypes : Dictionary[String, EnemyTypeData]
#@export var BaseScene : PackedScene

func _ready() -> void:
	pass

func _process(delta: float) -> void:
	pass

func spawn_by_id(pos : Vector2, target : Node2D, type_id : String) -> void: 
	var data := EnemyTypes[type_id]
	spawn(pos, target, data)
	
func spawn(pos : Vector2, target : Node2D, data : EnemyTypeData) -> void:
	var instance : Enemy = data.baseScene.instantiate()
	if data.enemy_script != null:
		instance.set_script(data.enemy_script)
	instance.global_position = pos
	instance.type_data = data
	instance.target = target
	instance.enemy_died.connect(enemy_died.emit.bind(instance))
	add_child(instance)
