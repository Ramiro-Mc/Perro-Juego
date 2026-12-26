class_name PauseMenu
extends CanvasLayer
## Pausa (Esc o P): seguir, reiniciar, elegir nivel, menú y volumen. La misma tecla de nuevo, o un clic afuera del cuadro, sigue jugando.
## La agrega level.gd. Mientras está abierta, el árbol queda en pausa y la mano suelta lo que tenía.

## Cuánto caen los carteles al abrir (en píxeles de pantalla base).
const DROP := 40.0
## Recién abierta no se cierra con Esc: al salir de la pantalla completa, algunos navegadores mandan también la tecla.
const KEY_DELAY_MSEC := 250

var _resume_button: Button
var _board: Control
var _opened_msec := 0


func _ready() -> void:
	layer = 30
	process_mode = Node.PROCESS_MODE_ALWAYS
	var shade := ColorRect.new()
	shade.color = Color(0, 0, 0, 0.55)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	# un clic afuera del cuadro cierra la pausa
	shade.gui_input.connect(func(event):
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			close())
	add_child(shade)
	# carteles de madera colgados del poste, como en el menú principal
	_board = WoodSign.make_board(self)
	WoodSign.add_post(_board, 960, 110, 1080)
	WoodSign.add_title(_board, "Paused", Rect2(690, 70, 540, 130), 68, -1.5)
	_resume_button = _button("Resume", close, Rect2(660, 235, 600, 128), 58, 1.5)
	_button("Restart level", func(): _leave(); GameManager.restart_level(), Rect2(700, 392, 520, 104), 44, -0.8)
	_button("Choose level", func(): _leave(); GameManager.go_to_level_select(), Rect2(690, 520, 540, 104), 44, 0.7)
	_button("Main menu", func(): _leave(); GameManager.go_to_menu(), Rect2(710, 648, 500, 104), 44, -0.6)
	var plank := WoodSign.add_plank(_board, Rect2(630, 790, 660, 180))
	var volume := VolumeControls.new(12)
	for child in volume.get_children():
		if child is Label:
			child.add_theme_color_override("font_color", SignButton.INK)
	volume.scale = Vector2.ONE * WoodSign.BOARD_SCALE * 0.95
	plank.add_child(volume)
	volume.position = (plank.size - volume.get_combined_minimum_size() * volume.scale) / 2.0
	visible = false


func open() -> void:
	if visible:
		return
	visible = true
	_opened_msec = Time.get_ticks_msec()
	get_tree().paused = true
	# la mano suelta todo y vuelve la mano abierta para usar el menú
	var god := get_tree().get_first_node_in_group("god")
	if god:
		god.release_all()
	GameManager.show_open_hand()
	_resume_button.grab_focus.call_deferred()
	# los carteles caen y rebotan apenas; se pueden usar desde el primer momento
	var rest := -WoodSign.BOARD.y / WoodSign.BOARD_SCALE / 2.0 + get_viewport().get_visible_rect().size.y / 2.0
	_board.position.y = rest - DROP
	var tween := create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(_board, "position:y", rest, 0.22)


func close() -> void:
	visible = false
	get_tree().paused = false
	var god := get_tree().get_first_node_in_group("god")
	if god:
		god.refresh_cursor()


func _leave() -> void:
	visible = false
	get_tree().paused = false


func _button(text: String, action: Callable, rect: Rect2, letter_size: int, tilt: float) -> Button:
	var button := WoodSign.new(text, rect, letter_size, tilt)
	button.pressed.connect(action)
	_board.add_child(button)
	return button


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("back_to_menu"):
		get_viewport().set_input_as_handled()
		if Time.get_ticks_msec() - _opened_msec >= KEY_DELAY_MSEC:
			close()
