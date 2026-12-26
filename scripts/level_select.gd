extends Control
## Pantalla para elegir nivel: los 4 niveles con sus huesitos, candado en los que faltan desbloquear
## y las mejores marcas. El progreso se guarda solo (también en la versión web).
## Un nivel se desbloquea al terminar el anterior.
## El cartel de arriba a la derecha cambia la dificultad: cada clic pasa a la siguiente que esté abierta.
## Si la elegida ya se terminó, lleva un huesito dorado.

const TOTALS_RECT := Rect2(1350, 50, 530, 130)
const TOTALS_LETTER := 34

## Los carteles de los niveles, juntos, para rehacerlos al cambiar la dificultad.
var _cards: Control
var _golden: TextureRect  # el huesito dorado del cartel de la dificultad


func _ready() -> void:
	GameManager.play_music("menu")
	GameManager.play_ambience("menu")
	WoodSign.add_backdrop(self)
	var board := WoodSign.make_board(self)
	WoodSign.add_title(board, "Choose a level", Rect2(620, 44, 680, 136), 64, -1.0)
	_add_totals(board)
	var back := WoodSign.new("Back to menu", Rect2(60, 60, 360, 104), 38, -1.0)
	back.pressed.connect(GameManager.go_to_menu)
	board.add_child(back)
	_cards = Control.new()
	_cards.mouse_filter = Control.MOUSE_FILTER_IGNORE
	board.add_child(_cards)
	var first_card := _fill_cards()
	if first_card:
		first_card.grab_focus.call_deferred()


## Dificultad y huesitos. Es un botón si hay otra dificultad abierta; si no, un cartel común.
func _add_totals(board: Control) -> void:
	if _next_difficulty() == GameManager.difficulty:
		WoodSign.add_title(board, _totals_text(), TOTALS_RECT, TOTALS_LETTER, 1.0)
		return
	var button := WoodSign.new("", TOTALS_RECT, TOTALS_LETTER, 1.0)
	_golden = BoneRow.golden(Vector2(0, 45), 52)
	button.add_child(_golden)
	_write_totals(button)
	button.pressed.connect(func():
		GameManager.set_difficulty(_next_difficulty())
		_write_totals(button)
		_fill_cards())
	board.add_child(button)


func _totals_text() -> String:
	return "Difficulty: %s\nTotal bones: %d of %d" % [GameManager.DIFFICULTIES[GameManager.difficulty]["name"], GameManager.total_bones(), GameManager.LEVELS.size() * GameManager.BONES_PER_LEVEL]


func _write_totals(button: WoodSign) -> void:
	button.text = _totals_text()
	button.add_theme_font_size_override("font_size", WoodSign.fit_size(button.text, TOTALS_LETTER, TOTALS_RECT.size.x - 80.0))
	_golden.visible = GameManager.difficulty_finished(GameManager.difficulty)
	# al lado del nombre: el texto está centrado en el cartel
	var line := button.text.get_slice("\n", 0)
	var line_width := ThemeDB.fallback_font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, button.get_theme_font_size("font_size")).x
	_golden.position.x = (TOTALS_RECT.size.x + line_width) / 2.0 + 10.0


## La que sigue a la elegida, salteando las bloqueadas y dando la vuelta (la misma si no hay otra abierta).
func _next_difficulty() -> int:
	var count := GameManager.DIFFICULTIES.size()
	for step in range(1, count):
		var next := (GameManager.difficulty + step) % count
		if GameManager.difficulty_unlocked(next):
			return next
	return GameManager.difficulty


## Pone los carteles de los niveles de la dificultad elegida. Devuelve el primero que se puede jugar.
func _fill_cards() -> WoodSign:
	for old in _cards.get_children():
		old.free()
	var first_card: WoodSign = null
	for i in GameManager.LEVELS.size():
		var card := _card(_cards, i)
		if first_card == null and GameManager.is_unlocked(i):
			first_card = card
	return first_card


## Cartel de un nivel: la vista del lugar, el nombre, los huesitos y las mejores marcas. Se aprieta entero.
func _card(board: Control, i: int) -> WoodSign:
	var unlocked := GameManager.is_unlocked(i)
	var spot := Vector2(60 + i * 462, [262, 292, 254, 286][i])
	WoodSign.add_post(board, spot.x + 207, spot.y + 540, 1080)
	var card := WoodSign.new("", Rect2(spot, Vector2(414, 560)), 40, [-1.2, 0.9, -0.8, 1.2][i])
	card.disabled = not unlocked
	card.pressed.connect(GameManager.play_from_select.bind(i))
	board.add_child(card)
	if not unlocked:
		card.focus_mode = Control.FOCUS_NONE
	var frame := Panel.new()
	frame.add_theme_stylebox_override("panel", SignButton.paper_style(SignButton.INK, 0, 0))
	frame.position = Vector2(25, 25)
	frame.size = Vector2(364, 229)
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(frame)
	var view := TextureRect.new()
	view.texture = load("res://art/ui/niveles/nivel_%d.png" % (i + 1))
	view.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	view.position = Vector2(30, 30)
	view.size = Vector2(354, 219)
	view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(view)
	card.add_ink("Level %d" % (i + 1), Rect2(30, 260, 354, 40), 30)
	card.add_ink(GameManager.LEVEL_NAMES[i], Rect2(30, 298, 354, 60), 46, true)
	var bones := BoneRow.new(GameManager.bones_of(i), 3.2)
	bones.position = Vector2((414 - 78 * 3.2) / 2.0, 364)
	bones.size = Vector2(78, 20) * 3.2
	card.add_child(bones)
	var record: Dictionary = GameManager.best.get(i, {})
	var info := "Not played yet"
	if not unlocked:
		info = "Locked\nFinish level %d" % i
		view.modulate = Color(1, 1, 1, 0.3)
	elif record.has("time"):
		info = "Best time: %s\nFewest returns: %d" % [format_time(record["time"]), record["returns"]]
	card.add_ink(info, Rect2(30, 436, 354, 96), 32)
	return card


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("back_to_menu"):
		GameManager.go_to_menu()


static func format_time(seconds: float) -> String:
	return "%d:%02d" % [int(seconds) / 60, int(seconds) % 60]
