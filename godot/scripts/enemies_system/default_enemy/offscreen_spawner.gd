extends Timer
class_name MobSpawner

signal drop_picked

## Фабрика
@export var Factory : EnemyFactory
## Сцена дропа
@export var Drop : PackedScene #под выпил
## Цель к которой летят враги
@export var Target : Node2D
## Максимальное количество мобов за тик
@export var MaxMobs : int
## Минимальная продолжительность одного тика в секундах
@export var MinTick : float
## Максимальная продолжительность одного тика в секундах
@export var MaxTick : float

func _ready() -> void:
	pass

func _process(delta: float) -> void:
	pass

func _on_timeout() -> void:
	for i in range(MaxMobs):
		spawn_mob() 

func spawn_mob() -> void :
	var radius := get_viewport().get_visible_rect().size.length() / 2# счетаим радиус от центра как пол идагонали устроства
	var randAngle := Vector2.from_angle(randf() * TAU)# рандомны угол тау это 2п радиан
	var position = Target.global_position + randAngle * radius #и умнажаем единичный вектар по углу на радеус
	var rand = randi_range(1, 3)
	if rand == 1 :
		Factory.spawn(position, Target, "default")
	elif rand == 2 : 
		Factory.spawn(position, Target, "undead")
	else :
		Factory.spawn(position, Target, "magma")

func instance_died(instance) -> void:
	if randi_range(1, 3) == 1:
		var drop := Drop.instantiate()
		drop.global_position = instance.global_position
		drop.drop_picked.connect(drop_picked.emit)
		add_child(drop)
