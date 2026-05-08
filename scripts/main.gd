extends Node3D


func _ready() -> void:
	get_viewport().physics_object_picking = true
	$RouletteTable.wedge_count_changed.connect(_on_wedge_count_changed)
	$UI/AddWedgeButton.pressed.connect(_on_add_wedge_pressed)
	_update_count_label($RouletteTable.wedges.size())


func _on_wedge_count_changed(count: int) -> void:
	_update_count_label(count)
	if count == 0:
		$UI/InfoLabel.text = "All wedges removed!\n[A] Add   [R] Reset   [ESC] Quit"


func _on_add_wedge_pressed() -> void:
	$RouletteTable.add_wedge()
	$UI/InfoLabel.text = "Click a wedge to remove it\n[A] Add   [R] Reset   [ESC] Quit"


func _update_count_label(count: int) -> void:
	$UI/CountLabel.text = "Wedges: %d" % count


func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey and event.pressed):
		return
	match event.keycode:
		KEY_ESCAPE:
			get_tree().quit()
		KEY_R:
			$RouletteTable.reset()
			$UI/InfoLabel.text = "Click a wedge to remove it\n[A] Add   [R] Reset   [ESC] Quit"
		KEY_A:
			_on_add_wedge_pressed()
