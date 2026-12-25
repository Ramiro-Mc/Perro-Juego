extends Control
## Menú de dificultades: Normal, Muy difícil (se abre al terminar el juego) y Límite (con los 12 huesitos).
## Elegir una vuelve al menú con esa dificultad puesta. Los datos están en GameManager.DIFFICULTIES.


func _ready() -> void:
	GameManager.play_music("menu")
	GameManager.play_ambience("parque")
	var background := ColorRect.new()
	background.color = Color(0.25, 0.35, 0.55)
	background.set_anchors_preset(Control.PRESET_FULL_RECT)
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(background)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 12)
	center.add_child(column)
	column.add_child(_label("Choose a difficulty", 28))
	column.add_child(_label("Each one keeps its own progress", 12))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	column.add_child(row)
	for i in GameManager.DIFFICULTIES.size():
		row.add_child(_card(i))
	var back := Button.new()
	back.text = "Back to menu"
	back.add_theme_font_size_override("font_size", 13)
	back.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	back.pressed.connect(GameManager.go_to_menu)
	column.add_child(back)


func _card(i: int) -> PanelContainer:
	var info: Dictionary = GameManager.DIFFICULTIES[i]
	var unlocked := GameManager.difficulty_unlocked(i)
	var chosen := GameManager.difficulty == i
	var card := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.1, 0.12, 0.18, 0.85) if unlocked else Color(0.1, 0.1, 0.12, 0.6)
	style.set_corner_radius_all(6)
	style.set_content_margin_all(10)
	style.border_color = Color(1, 0.85, 0.35) if chosen else Color(1, 1, 1, 0.15)
	style.set_border_width_all(2)
	card.add_theme_stylebox_override("panel", style)
	card.custom_minimum_size = Vector2(170, 130)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	card.add_child(box)
	box.add_child(_label(info["name"], 18))
	var text := _label(info["text"] if unlocked else info["unlock"], 11)
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(text)
	var button := Button.new()
	button.text = "Locked" if not unlocked else ("Selected" if chosen else "Select")
	button.disabled = not unlocked
	button.add_theme_font_size_override("font_size", 14)
	button.pressed.connect(func():
		GameManager.set_difficulty(i)
		GameManager.go_to_menu())
	box.add_child(button)
	if chosen:
		button.grab_focus.call_deferred()
	if not unlocked:
		card.modulate = Color(1, 1, 1, 0.6)
	return card


func _label(text: String, font_size: int) -> Label:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_outline_color", Color.BLACK)
	label.add_theme_constant_override("outline_size", 4)
	return label


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("back_to_menu"):
		GameManager.go_to_menu()
