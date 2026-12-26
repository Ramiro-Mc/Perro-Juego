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
	column.add_child(_label("Choose a difficulty", Tipo.H1))
	column.add_child(_label("Each one keeps its own progress", Tipo.LABEL))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	column.add_child(row)
	for i in GameManager.DIFFICULTIES.size():
		row.add_child(_card(i))
	var back := Button.new()
	back.text = "Back to menu"
	back.add_theme_font_size_override("font_size", Tipo.BODY)
	back.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	back.pressed.connect(GameManager.go_to_menu)
	column.add_child(back)


func _card(i: int) -> PanelContainer:
	var info: Dictionary = GameManager.DIFFICULTIES[i]
	var unlocked := GameManager.difficulty_unlocked(i)
	var chosen := GameManager.difficulty == i
	var card := PanelContainer.new()
	var style := SignButton.paper_style(Tipo.PAPER if unlocked else Tipo.PAPER_OFF, 10, 2)
	style.border_color = Color("b5561c") if chosen else (Tipo.INK if unlocked else Tipo.INK_OFF)
	card.add_theme_stylebox_override("panel", style)
	card.custom_minimum_size = Vector2(170, 130)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	card.add_child(box)
	box.add_child(_ink(info["name"], Tipo.H3, unlocked))
	var text := _ink(info["text"] if unlocked else info["unlock"], Tipo.LABEL, unlocked)
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(text)
	var button := Button.new()
	button.text = "Locked" if not unlocked else ("Selected" if chosen else "Select")
	button.disabled = not unlocked
	button.add_theme_font_size_override("font_size", Tipo.BODY)
	button.pressed.connect(func():
		GameManager.set_difficulty(i)
		GameManager.go_to_menu())
	box.add_child(button)
	if chosen:
		button.grab_focus.call_deferred()
	return card


func _label(text: String, font_size: int) -> Label:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_outline_color", Tipo.OUTLINE)
	label.add_theme_constant_override("outline_size", 4)
	return label


## Texto de adentro de una tarjeta: tinta sobre papel.
func _ink(text: String, font_size: int, unlocked: bool) -> Label:
	var label := _label(text, font_size)
	Tipo.ink(label, Tipo.INK if unlocked else Tipo.INK_OFF)
	return label


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("back_to_menu"):
		GameManager.go_to_menu()
