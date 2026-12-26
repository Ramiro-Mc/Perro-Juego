class_name LevelEnd
extends CanvasLayer
## Pantalla final de cada nivel: huesitos, vueltas a banderitas, tiempo y salvadas al límite,
## con botones para seguir, repetir o volver al menú. La agrega level.gd cuando el perrito se durmió.
## Los resultados aparecen de a uno: se llenan los huesitos y después cada número cuenta hasta su valor.
## Un clic o una tecla completa todo; los botones recién andan al final, para no apretarlos sin querer.
## Ocupa la mitad derecha: en la izquierda queda el perrito durmiendo, de cerca (el zoom lo hace level.gd).

## Cuánto se corre el menú al entrar.
const SLIDE := 60.0
## Ritmo de los resultados, en segundos.
const START_DELAY := 0.4   # desde que entra el menú hasta el primer huesito
const BONE_TIME := 0.25    # entre un huesito y el siguiente
const COUNT_TIME := 0.5    # lo máximo que tarda un número en contar
const COUNT_STEP := 0.06   # los números chicos tardan esto por unidad
const STAT_PAUSE := 0.15   # entre una estadística y la siguiente
const RECORD_TIME := 0.2   # el salto del aviso de récord
const BUTTONS_TIME := 0.2  # lo que tardan los botones en aparecer y andar

var _first_button: Button
var _buttons: HBoxContainer
var _bone_row: BoneRow
var _bone_count: Label
var _bones_shown: Array
var _new_bones: Label           # el "(new!)", si hay huesitos nuevos
var _stats: Array[Dictionary] = []
var _news: Array[Label] = []    # dificultades que se abrieron
var _sequence: Tween
var _started := false           # ya entró el menú: desde acá se puede completar todo
var _done := false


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
	panel.add_theme_stylebox_override("panel", SignButton.paper_style(Tipo.PAPER, 16, 2))
	panel.custom_minimum_size = Vector2(300, 0)
	center.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	panel.add_child(box)
	box.add_child(_label("%s: done!" % level_name, Tipo.H2))
	box.add_child(_label(end_text, Tipo.LABEL))
	# huesitos: los de antes, y los recién ganados titilando
	var shown := []
	var fresh := []
	for i in 3:
		shown.append(bones_now[i] or bones_before[i])
		fresh.append(bones_now[i] and not bones_before[i])
	_bones_shown = shown
	_bone_row = BoneRow.new([false, false, false], 1.6)
	_bone_row.fresh = fresh
	_bone_row.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(_bone_row)
	var count_row := HBoxContainer.new()
	count_row.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_child(count_row)
	_bone_count = _short_label("", Tipo.LABEL)
	count_row.add_child(_bone_count)
	_update_bone_count()
	if fresh.has(true):
		_new_bones = _short_label("(new!)", Tipo.LABEL)
		_new_bones.modulate.a = 0.0
		count_row.add_child(_new_bones)
	# todo ocupa su lugar desde el principio (transparente), así el cuadro no cambia de tamaño
	var has_record: bool = improved.get("time", false) or improved.get("returns", false)
	var grid := GridContainer.new()
	grid.columns = 3 if has_record else 2
	grid.add_theme_constant_override("h_separation", 18)
	grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(grid)
	_stat(grid, "Time", int(seconds), _format_time, improved.get("time", false))
	_stat(grid, "Returns to flags", returns, str, improved.get("returns", false))
	_stat(grid, "Close calls", saves, str, false)
	for i in improved.get("difficulties", []):
		var news := _label("%s difficulty unlocked!" % GameManager.DIFFICULTIES[i]["name"], Tipo.BODY)
		news.add_theme_color_override("font_color", Tipo.ACCENT)
		news.modulate.a = 0.0
		box.add_child(news)
		_news.append(news)
	_buttons = HBoxContainer.new()
	_buttons.add_theme_constant_override("separation", 8)
	_buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	_buttons.modulate.a = 0.0
	box.add_child(_buttons)
	_first_button = _button(_buttons, "Finish" if is_last else "Next", GameManager.level_completed)
	_button(_buttons, "Replay", GameManager.replay_level)
	_button(_buttons, "Menu", GameManager.go_to_menu)
	_play_sequence()


## Muestra los resultados de a uno: huesitos, estadísticas y, al final, novedades y botones.
func _play_sequence() -> void:
	_sequence = create_tween()
	_sequence.tween_interval(START_DELAY)
	_sequence.tween_callback(func(): _started = true)
	for i in 3:
		if _bones_shown[i]:
			_sequence.tween_callback(_fill_bone.bind(i))
			_sequence.tween_interval(BONE_TIME)
	if _new_bones:
		_sequence.tween_callback(_pop_in.bind(_new_bones))
	for stat in _stats:
		_sequence.tween_interval(STAT_PAUSE)
		_sequence.tween_callback(_show_stat.bind(stat))
		var count_time := minf(COUNT_TIME, stat["target"] * COUNT_STEP)
		if count_time > 0.0:
			_sequence.tween_method(_set_stat.bind(stat), 0, stat["target"], count_time)
		if stat["record"]:
			_sequence.tween_callback(_pop_in.bind(stat["record"]))
			_sequence.tween_callback(GameManager.play_sound.bind("checkpoint"))
			_sequence.tween_interval(RECORD_TIME)
	_sequence.tween_interval(STAT_PAUSE)
	_sequence.tween_callback(_complete)


## Mientras se cuentan los resultados, un clic o una tecla los completa y no llega a ningún botón.
func _input(event: InputEvent) -> void:
	if _done or not _is_press(event):
		return
	get_viewport().set_input_as_handled()
	if _started:
		_complete()


## Cualquier tecla o clic (sin contar la repetición de una tecla que quedó apretada, ni la ruedita).
func _is_press(event: InputEvent) -> bool:
	if event is InputEventKey:
		return event.pressed and not event.echo
	if event is InputEventMouseButton:
		return event.pressed and event.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]
	return false


## Deja todo en su valor final y habilita los botones.
func _complete() -> void:
	if _done:
		return
	_done = true
	_sequence.kill()
	for i in 3:
		if _bones_shown[i] and not _bone_row.earned[i]:
			_bone_row.fill(i)
	_update_bone_count()
	if _new_bones:
		_new_bones.modulate.a = 1.0
	for stat in _stats:
		_show_stat(stat)
		_set_stat(stat["target"], stat)
		if stat["record"]:
			stat["record"].modulate.a = 1.0
	for label in _news:
		_pop_in(label)
	# Los botones andan recién cuando se ven: un doble clic apurado no aprieta ninguno.
	var tween := create_tween()
	tween.tween_property(_buttons, "modulate:a", 1.0, BUTTONS_TIME)
	tween.tween_callback(_enable_buttons)


func _enable_buttons() -> void:
	for button: Button in _buttons.get_children():
		button.disabled = false
	_first_button.grab_focus()


func _fill_bone(i: int) -> void:
	_bone_row.fill(i)
	_update_bone_count()
	GameManager.play_sound("bone_get")


func _update_bone_count() -> void:
	_bone_count.text = "Bones in this level: %d of 3" % _bone_row.earned.count(true)


func _show_stat(stat: Dictionary) -> void:
	stat["name"].modulate.a = 1.0
	stat["value"].modulate.a = 1.0


func _set_stat(value: int, stat: Dictionary) -> void:
	stat["value"].text = stat["format"].call(value)


## Aparece con un saltito.
func _pop_in(label: Label) -> void:
	label.modulate.a = 1.0
	label.pivot_offset = label.size / 2.0
	label.scale = Vector2.ONE * 1.4
	create_tween().tween_property(label, "scale", Vector2.ONE, RECORD_TIME).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## Una fila de la tabla, transparente y en cero hasta que le toca.
func _stat(grid: GridContainer, title: String, target: int, format: Callable, record: bool) -> void:
	var name_label := _short_label(title, Tipo.LABEL)
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	name_label.modulate.a = 0.0
	grid.add_child(name_label)
	var value_label := _short_label(format.call(target), Tipo.LABEL)
	value_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	value_label.add_theme_color_override("font_color", Tipo.ACCENT)
	value_label.modulate.a = 0.0
	grid.add_child(value_label)
	value_label.custom_minimum_size.x = _widest(value_label)
	value_label.text = format.call(0)
	var record_label: Label = null
	if grid.columns == 3:
		record_label = _short_label("record!" if record else "", Tipo.LABEL)
		record_label.add_theme_color_override("font_color", Tipo.ACCENT)
		record_label.modulate.a = 0.0
		grid.add_child(record_label)
	_stats.append({"name": name_label, "value": value_label, "record": record_label if record else null, "target": target, "format": format})


## Lo más ancho que puede ser ese número mientras cuenta (los dígitos no miden todos igual).
func _widest(label: Label) -> float:
	var font := label.get_theme_font("font")
	var font_size := label.get_theme_font_size("font_size")
	var widest := 0.0
	for digit in 10:
		var text := ""
		for character in label.text:
			text += str(digit) if character.is_valid_int() else character
		widest = maxf(widest, font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x)
	return ceilf(widest)


func _button(parent: Control, text: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.add_theme_font_size_override("font_size", Tipo.BODY)
	button.custom_minimum_size = Vector2(80, 0)
	button.disabled = true  # hasta que terminan de aparecer los resultados
	button.pressed.connect(func(): get_tree().paused = false; action.call())
	parent.add_child(button)
	return button


func _label(text: String, size: int) -> Label:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", size)
	Tipo.ink(label)
	return label


## Etiqueta de una sola línea.
func _short_label(text: String, size: int) -> Label:
	var label := _label(text, size)
	label.autowrap_mode = TextServer.AUTOWRAP_OFF
	return label


## Para el bot de prueba: aprieta "Siguiente".
func press_next() -> void:
	_first_button.pressed.emit()


static func _format_time(seconds: int) -> String:
	return "%d:%02d" % [seconds / 60, seconds % 60]
