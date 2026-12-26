extends CheckBox

func _on_toggled(toggled_on: bool) -> void:
	$Icon/CrossIcon.visible = toggled_on
