class_name PauseMenu
extends CanvasLayer
## Pausa (Esc): seguir, reiniciar, elegir nivel, controles y volumen. Esc de nuevo, o un clic afuera del cuadro, sigue jugando.
## La agrega level.gd. Mientras está abierta, el árbol queda en pausa y la mano suelta lo que tenía.

const CONTROL_NAMES := {"normal": "Teclado + mouse", "mouse": "Solo mouse (gestos)", "combo": "Teclado con combinaciones"}

var _controls_button: Button
var _controls_note: Label
var _mode_at_open := ""
var _resume_button: Button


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
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var panel := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.1, 0.12, 0.18, 1.0)
	style.border_color = Color(0.55, 0.85, 1.0)
	style.set_border_width_all(2)
	style.set_corner_radius_all(8)
	style.set_content_margin_all(16)
	panel.add_theme_stylebox_override("panel", style)
	panel.custom_minimum_size = Vector2(260, 0)
	center.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	panel.add_child(box)
	var title := Label.new()
	title.text = "Pausa"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 24)
	box.add_child(title)
	_resume_button = _button(box, "Seguir", close)
	_button(box, "Reiniciar nivel", func(): _leave(); GameManager.restart_level())
	_button(box, "Elegir nivel", func(): _leave(); GameManager.go_to_level_select())
	_button(box, "Menú principal", func(): _leave(); GameManager.go_to_menu())
	_controls_button = _button(box, "", _next_controls)
	_controls_note = Label.new()
	_controls_note.text = "Se aplica al reiniciar el nivel"
	_controls_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_controls_note.add_theme_font_size_override("font_size", 10)
	_controls_note.add_theme_color_override("font_color", Color(1, 0.9, 0.5))
	_controls_note.visible = false
	box.add_child(_controls_note)
	var volume := VolumeControls.new()
	volume.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(volume)
	visible = false


func open() -> void:
	if visible:
		return
	visible = true
	_mode_at_open = GameManager.control_mode
	_update_controls()
	get_tree().paused = true
	# la mano suelta todo y vuelve la flecha normal para usar el menú
	var god := get_tree().get_first_node_in_group("god")
	if god:
		god.release_all()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	Input.set_custom_mouse_cursor(null)
	_resume_button.grab_focus.call_deferred()


func close() -> void:
	visible = false
	get_tree().paused = false
	var god := get_tree().get_first_node_in_group("god")
	if god:
		god.refresh_cursor()


func _leave() -> void:
	visible = false
	get_tree().paused = false


func _next_controls() -> void:
	var modes: Array = GameManager.CONTROL_MODES
	GameManager.control_mode = modes[(modes.find(GameManager.control_mode) + 1) % modes.size()]
	GameManager.save_progress()
	_update_controls()


func _update_controls() -> void:
	_controls_button.text = "Controles: %s" % CONTROL_NAMES[GameManager.control_mode]
	_controls_note.visible = GameManager.control_mode != _mode_at_open


func _button(parent: Control, text: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.add_theme_font_size_override("font_size", 14)
	button.pressed.connect(action)
	parent.add_child(button)
	return button


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("back_to_menu"):
		get_viewport().set_input_as_handled()
		close()
