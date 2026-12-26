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
	# hoja de carteles: entra desde la derecha
	var board := WoodSign.make_board(self, 1.0)
	board.modulate.a = 0.0
	var rest := board.position.x
	board.position.x = rest + SLIDE
	var tween := create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.tween_property(board, "modulate:a", 1.0, 0.3)
	tween.tween_property(board, "position:x", rest, 0.4)
	WoodSign.add_post(board, 1410, 60, 1080)
	WoodSign.add_title(board, "%s: done!" % level_name, Rect2(1010, 36, 800, 136), 66, -1.0)
	# huesitos: los de antes, y los recién ganados titilando
	var shown := []
	var fresh := []
	for i in 3:
		shown.append(bones_now[i] or bones_before[i])
		fresh.append(bones_now[i] and not bones_before[i])
	var box := _plank_box(board, Rect2(1040, 192, 740, 250), 0.6)
	var story := WoodSign.ink_label(end_text, 34)
	story.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(story)
	var row := BoneRow.new(shown, 5.0)
	row.fresh = fresh
	row.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(row)
	box.add_child(WoodSign.ink_label("Bones in this level: %d of 3%s" % [shown.count(true), "  (new!)" if fresh.has(true) else ""], 32))
	# datos; si se desbloquea una dificultad, el cartel crece
	var unlocked: Array = improved.get("difficulties", [])
	var stats_height := 210.0 + 54.0 * unlocked.size()
	var stats := _plank_box(board, Rect2(1070, 460, 680, stats_height), -0.5)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 60)
	grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	stats.add_child(grid)
	_stat(grid, "Time", _format_time(seconds) + ("  record!" if improved.get("time", false) else ""))
	_stat(grid, "Returns to flags", str(returns) + ("  record!" if improved.get("returns", false) else ""))
	_stat(grid, "Close calls", str(saves))
	for i in unlocked:
		stats.add_child(WoodSign.ink_label("%s difficulty unlocked!" % GameManager.DIFFICULTIES[i]["name"], 38, SignButton.INK_HOT))
	var y := 460.0 + stats_height + 24.0
	_first_button = _button(board, "Finish" if is_last else "Next", GameManager.level_completed, Rect2(1090, y, 640, 124), 58, 1.0)
	_button(board, "Replay", GameManager.replay_level, Rect2(1090, y + 146, 305, 92), 40, -1.0)
	_button(board, "Menu", GameManager.go_to_menu, Rect2(1425, y + 146, 305, 92), 40, 1.0)
	_first_button.grab_focus.call_deferred()


func _plank_box(board: Control, rect: Rect2, tilt: float) -> VBoxContainer:
	var plank := WoodSign.add_plank(board, rect, tilt)
	var box := VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 24)
	plank.add_child(box)
	return box


func _stat(grid: GridContainer, name: String, value: String) -> void:
	var a := WoodSign.ink_label(name, 38)
	a.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	grid.add_child(a)
	var b := WoodSign.ink_label(value, 38, SignButton.INK_HOT)
	b.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	grid.add_child(b)


func _button(board: Control, text: String, action: Callable, rect: Rect2, letter_size: int, tilt: float) -> Button:
	var button := WoodSign.new(text, rect, letter_size, tilt)
	button.pressed.connect(func(): get_tree().paused = false; action.call())
	board.add_child(button)
	return button


## Para el bot de prueba: aprieta "Siguiente".
func press_next() -> void:
	_first_button.pressed.emit()


static func _format_time(seconds: float) -> String:
	return "%d:%02d" % [int(seconds) / 60, int(seconds) % 60]
