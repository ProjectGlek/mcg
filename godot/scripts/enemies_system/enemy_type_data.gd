extends Resource
class_name EnemyTypeData

@export_group("Visuals")
@export var name : String
@export var baseScene : PackedScene
@export var frames : SpriteFrames
@export var hitbox : Shape2D
@export_group("Behavior")
@export var behavior_script : Script
@export var speed = 200
