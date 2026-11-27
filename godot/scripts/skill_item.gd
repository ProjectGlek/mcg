extends VBoxContainer

signal skill_applied(name : String, value : float)

@export var skill_data : Skill

func _ready() -> void:
	if skill_data != null:
		init(skill_data)

func init(skill_data : Skill) -> void:
	self.skill_data = skill_data
	$SkillName.text = skill_data.name
	$SkillButton.text = skill_data.description

# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	pass


func _on_skill_button_pressed() -> void:
	skill_applied.emit(skill_data.property, skill_data.value)
