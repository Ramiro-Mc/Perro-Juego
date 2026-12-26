extends Control
## Pantalla para elegir nivel: los 4 niveles con sus huesitos, candado en los que faltan desbloquear
## y las mejores marcas. El progreso se guarda solo (también en la versión web).
## Un nivel se desbloquea al terminar el anterior.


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
	var title := _label("Choose a level", Tipo.H1)
	title.add_theme_constant_override("outline_size", 8)
	column.add_child(title)
	column.add_child(_label("Difficulty: " + GameManager.DIFFICULTIES[GameManager.difficulty]["name"], Tipo.BODY))
	column.add_child(_label("Total bones: %d of %d" % [GameManager.total_bones(), GameManager.LEVELS.size() * GameManager.BONES_PER_LEVEL], Tipo.LABEL))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	column.add_child(row)
	var first_button: Button = null
	for i in GameManager.LEVELS.size():
		var card := _card(i)
		row.add_child(card)
		if first_button == null and GameManager.is_unlocked(i):
			first_button = card.get_meta("button")
	var back := Button.new()
	back.text = "Back to menu"
	back.add_theme_font_size_override("font_size", Tipo.BODY)
	back.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	back.pressed.connect(GameManager.go_to_menu)
	column.add_child(back)
	if first_button:
		first_button.grab_focus.call_deferred()


func _card(i: int) -> PanelContainer:
	var unlocked := GameManager.is_unlocked(i)
	var card := PanelContainer.new()
	var style := SignButton.paper_style(Tipo.PAPER if unlocked else Tipo.PAPER_OFF, 10, 2)
	style.border_color = Color("4e9a3a") if GameManager.completed.has(i) else (Tipo.INK if unlocked else Tipo.INK_OFF)
	card.add_theme_stylebox_override("panel", style)
	card.custom_minimum_size = Vector2(130, 150)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	card.add_child(box)
	box.add_child(_ink("Level %d" % (i + 1), Tipo.MICRO, unlocked))
	box.add_child(_ink(GameManager.LEVEL_NAMES[i], Tipo.H3, unlocked))
	var bones := BoneRow.new(GameManager.bones_of(i))
	bones.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(bones)
	var record: Dictionary = GameManager.best.get(i, {})
	var info := "Not played yet"
	if not unlocked:
		info = "Locked\nFinish level %d" % i
	elif record.has("time"):
		info = "Best time: %s\nFewest returns: %d" % [format_time(record["time"]), record["returns"]]
	box.add_child(_ink(info, Tipo.MICRO, unlocked))
	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(spacer)
	var button := Button.new()
	button.text = "Play" if unlocked else "Locked"
	button.disabled = not unlocked
	button.add_theme_font_size_override("font_size", Tipo.BODY)
	button.pressed.connect(GameManager.play_from_select.bind(i))
	box.add_child(button)
	card.set_meta("button", button)
	return card


func _label(text: String, size: int) -> Label:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_outline_color", Tipo.OUTLINE)
	label.add_theme_constant_override("outline_size", 4)
	return label


## Texto de adentro de una tarjeta: tinta sobre papel.
func _ink(text: String, size: int, unlocked: bool) -> Label:
	var label := _label(text, size)
	Tipo.ink(label, Tipo.INK if unlocked else Tipo.INK_OFF)
	return label


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("back_to_menu"):
		GameManager.go_to_menu()


static func format_time(seconds: float) -> String:
	return "%d:%02d" % [int(seconds) / 60, int(seconds) % 60]
