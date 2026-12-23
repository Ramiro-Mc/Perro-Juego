class_name LevelEnd
extends CanvasLayer
## Pantalla final de cada nivel: huesitos, vueltas a banderitas, tiempo y salvadas al límite,
## con botones para seguir, repetir o volver al menú. La agrega level.gd cuando el perrito se durmió.
## Ocupa la mitad derecha: en la izquierda queda el perrito durmiendo, de cerca (el zoom lo hace level.gd).

## Cuánto se corre el menú al entrar.
const SLIDE := 60.0

var _first_button: Button


func setup(level_name: String, end_text: String, bones_now: Array, bones_before: Array, seconds: float, returns: int, saves: int, improved: Dictionary, is_last: bool) -> void:
	layer = 20
	process_mode = Node.PROCESS_MODE_ALWAYS
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.anchor_left = 0.5
	add_child(center)
	# entra desde la derecha
	center.modulate.a = 0.0
	center.offset_left = SLIDE
	center.offset_right = SLIDE
	var tween := create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.tween_property(center, "modulate:a", 1.0, 0.3)
	tween.tween_property(center, "offset_left", 0.0, 0.4)
	tween.tween_property(center, "offset_right", 0.0, 0.4)
	var panel := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.1, 0.12, 0.18, 1.0)
	style.border_color = Color(0.55, 0.85, 1.0)
	style.set_border_width_all(2)
	style.set_corner_radius_all(8)
	style.set_content_margin_all(16)
	panel.add_theme_stylebox_override("panel", style)
	panel.custom_minimum_size = Vector2(300, 0)
	center.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	panel.add_child(box)
	box.add_child(_label("¡%s, listo!" % level_name, 22))
	box.add_child(_label(end_text, 12))
	# huesitos: los de antes, y los recién ganados titilando
	var shown := []
	var fresh := []
	for i in 3:
		shown.append(bones_now[i] or bones_before[i])
		fresh.append(bones_now[i] and not bones_before[i])
	var row := BoneRow.new(shown, 1.6)
	row.fresh = fresh
	row.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(row)
	box.add_child(_label("Huesitos del nivel: %d de 3%s" % [shown.count(true), "  (¡nuevos!)" if fresh.has(true) else ""], 11))
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 18)
	grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(grid)
	_stat(grid, "Tiempo", _format_time(seconds) + ("  ¡récord!" if improved.get("time", false) else ""))
	_stat(grid, "Vueltas a banderitas", str(returns) + ("  ¡récord!" if improved.get("returns", false) else ""))
	_stat(grid, "Salvadas al límite", str(saves))
	for i in improved.get("difficulties", []):
		var news := _label("¡Se abrió la dificultad %s!" % GameManager.DIFFICULTIES[i]["name"], 14)
		news.add_theme_color_override("font_color", Color(1, 0.85, 0.35))
		box.add_child(news)
	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 8)
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_child(buttons)
	_first_button = _button(buttons, "Terminar" if is_last else "Siguiente", GameManager.level_completed)
	_button(buttons, "Repetir", GameManager.replay_level)
	_button(buttons, "Menú", GameManager.go_to_menu)
	_first_button.grab_focus.call_deferred()


func _stat(grid: GridContainer, name: String, value: String) -> void:
	var a := _label(name, 12)
	a.autowrap_mode = TextServer.AUTOWRAP_OFF
	a.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	grid.add_child(a)
	var b := _label(value, 12)
	b.autowrap_mode = TextServer.AUTOWRAP_OFF
	b.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	b.add_theme_color_override("font_color", Color(1, 0.9, 0.5))
	grid.add_child(b)


func _button(parent: Control, text: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.add_theme_font_size_override("font_size", 14)
	button.custom_minimum_size = Vector2(80, 0)
	button.pressed.connect(func(): get_tree().paused = false; action.call())
	parent.add_child(button)
	return button


func _label(text: String, size: int) -> Label:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_outline_color", Color.BLACK)
	label.add_theme_constant_override("outline_size", 4)
	return label


## Para el bot de prueba: aprieta "Siguiente".
func press_next() -> void:
	_first_button.pressed.emit()


static func _format_time(seconds: float) -> String:
	return "%d:%02d" % [int(seconds) / 60, int(seconds) % 60]
