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

##Waves settings
@onready var WaveInfo := $WaveUI/WaveUIContainer/WaveInfo
@onready var WaveBar := $WaveUI/WaveUIContainer/WaveBar

var wave_value = 0
var spawned = 0
var wave_number = 1

func _on_game_over() -> void:
	wave_value = 0
	spawned = 0
	wave_number = 1


func _on_game_started() -> void:
	update_wave_info(0)
	wait_time = 1

func update_wave_info(killed : int) -> void : 
	wave_value += killed
	if wave_value >= 100 :
		WaveInfo.text = "Волна: " + str(wave_number)
		next_wave()
	WaveBar.value = wave_value
	
func next_wave() -> void :
	wave_number += 1
	wave_value = 0
	spawned = 0
	if wait_time >= 0.1 :
		wait_time -= 0.1 
	if wait_time >= 0.8 :
		WaveInfo.add_theme_color_override("font_color", Color.WHITE)	
	elif wait_time >= 0.5 :
		WaveInfo.add_theme_color_override("font_color", Color.YELLOW)	
	else :
		WaveInfo.add_theme_color_override("font_color", Color.RED)	
##

func _ready() -> void:
	pass

func _process(delta: float) -> void:
	pass

func _on_timeout() -> void:
	for i in range(MaxMobs):
		if spawned >= 100: return
		spawn_mob() 
		spawned += 1
	var roll := randi_range(1, 10)
	if roll == 1:
		if spawned >= 100: return
		spawn_big_mob()
		spawned += 1
	elif roll <= 5:
		if spawned >= 100: return
		spawn_small_mob()
		spawned += 1

func spawn_mob() -> void :
	var enemy_data = Factory.EnemyTypes["twoside_dummy"]
	enemy_data.frames = load("res://scripts/enemies_system/twoside_enemy/medium/twoside_dummy_skin" + str(randi_range(1, 8)) + ".tres")
	Factory.spawn(create_spawn_pos(), Target, enemy_data)

func spawn_small_mob() -> void: 
	var enemy_data = Factory.EnemyTypes["twoside_dummy_small"]
	enemy_data.frames = load("res://scripts/enemies_system/twoside_enemy/small/twoside_dummy_small_skin" + str(randi_range(1, 4)) + ".tres")
	Factory.spawn(create_spawn_pos(), Target, enemy_data)
	
func spawn_big_mob() -> void: 
	var enemy_data = Factory.EnemyTypes["twoside_dummy_big"]
	enemy_data.frames = load("res://scripts/enemies_system/twoside_enemy/big/twoside_dummy_big_skin" + str(randi_range(1, 3)) + ".tres")
	Factory.spawn(create_spawn_pos(), Target, enemy_data)

func create_spawn_pos() -> Vector2:
	var radius := get_viewport().get_visible_rect().size.length() / 2# счетаим радиус от центра как пол идагонали устроства
	var randAngle := Vector2.from_angle(randf() * TAU)# рандомны угол тау это 2п радиан
	var position = Target.global_position + randAngle * radius #и умнажаем единичный вектар по углу на радеус
	return position

func instance_died(instance) -> void:
	update_wave_info(1)
	if randi_range(1, 3) == 1:
		var drop := Drop.instantiate()
		drop.global_position = instance.global_position
		drop.drop_picked.connect(drop_picked.emit)
		add_child(drop)
