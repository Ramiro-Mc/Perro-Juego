extends CanvasLayer
## Interfaz: poderes con su recarga, nombre del nivel, mensajes y botón de congelar (para celular).

signal freeze_pressed
signal card_closed

## Cada poder: [id, teclas, nombre corto, explicación para la tarjeta de controles]
const POWERS := [
	["left", ["A", "LEFT"], "Mano", "Empujá lo que viene de atrás (izquierda) cuando entra en el círculo."],
	["right", ["D", "RIGHT"], "Mano", "Empujá lo que viene de adelante (derecha) cuando entra en el círculo."],
	["back", ["W", "UP"], "Al fondo", "Mandá de vuelta al fondo lo que sale de atrás."],
	["sit", ["S", "DOWN"], "Sentarse", "Mantené apretado: el perrito se queda sentado. Soltá cuando haya un hueco entre las hamacas."],
	["freeze", ["ESPACIO"], "Congelar", "Congela las amenazas unos segundos. El perrito sigue caminando."],
	["catch", ["CLIC"], "", "Mouse: agarrá en el aire lo que cae (clic sostenido) y soltalo lejos del perrito."],
	["bridge", ["CLIC"], "", "Mouse: arrastrá de un borde del pozo al otro para tender un puente."],
	["light", ["CLIC"], "", "Mouse: noche de tormenta. El cursor es una linterna chiquita; cuando cae un rayo se ve todo un instante."],
	["pet", ["CLIC"], "", "Mouse: si el perrito se asusta, tiembla y corre. Calmalo moviendo el mouse encima de él."],
	["cover", ["CLIC"], "", "Mouse: poné el cursor encima de un reflector para taparlo. Si la luz toca al perrito, suena la alarma."],
	["cloud", ["CLIC"], "", "Mouse: con granizo, el cursor es una nube. Mantenela arriba del perrito."],
]
## Poderes de teclado que se muestran arriba con su recarga.
const KEYBOARD_POWERS := ["left", "right", "back", "sit", "freeze"]

@onready var powers_box: HBoxContainer = $Powers
@onready var level_label: Label = $LevelLabel
@onready var message: Label = $Message
@onready var freeze_overlay: ColorRect = $FreezeOverlay
@onready var freeze_button: Button = $FreezeButton
@onready var card: PanelContainer = $Card
@onready var card_rows: VBoxContainer = $Card/VBox/Rows
@onready var rewind_overlay: Control = $RewindOverlay
@onready var darkness: ColorRect = $Darkness
var _flash_rect: ColorRect
var _bone_goals: VBoxContainer
@onready var bones_box: Control = $Bones

var _message_timer := 0.0
var _power_labels := {}


func _ready() -> void:
	message.text = ""
	freeze_overlay.visible = false
	freeze_button.pressed.connect(func(): freeze_pressed.emit())
	card.visible = false
	rewind_overlay.visible = false
	darkness.visible = false


## Muestra en la barra de arriba solo los poderes de este nivel.
func setup_powers(unlocked: Array) -> void:
	for child in powers_box.get_children():
		child.queue_free()
	_power_labels.clear()
	for power in POWERS:
		if not power[0] in unlocked or not power[0] in KEYBOARD_POWERS:
			continue
		var box := HBoxContainer.new()
		box.add_theme_constant_override("separation", 2)
		box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var key_name: String = power[1][0]
		if GameManager.control_mode == "mouse":
			key_name = {"left": "CLIC", "right": "CLIC", "back": "CLIC", "sit": "CLIC_DER", "freeze": "RUEDA"}[power[0]]
		var cap := KeyCap.new(key_name)
		cap.custom_minimum_size *= 0.7
		box.add_child(cap)
		var label := Label.new()
		label.text = power[2]
		label.add_theme_font_size_override("font_size", 10)
		label.add_theme_color_override("font_outline_color", Color.BLACK)
		label.add_theme_constant_override("outline_size", 3)
		box.add_child(label)
		powers_box.add_child(box)
		_power_labels[power[0]] = box
	freeze_button.visible = false  # solo PC: congelar es con Espacio


## Tarjeta de controles: muestra los poderes nuevos con sus teclas. El juego queda en pausa
## hasta que el jugador aprieta algo. Si existe res://art/ui/controles_<nivel>.png, se muestra esa imagen.
func show_controls_card(new_powers: Array, image_path := "") -> void:
	for child in card_rows.get_children():
		child.queue_free()
	if image_path != "" and ResourceLoader.exists(image_path):
		var picture := TextureRect.new()
		picture.texture = load(image_path)
		picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		picture.custom_minimum_size = Vector2(380, 200)
		card_rows.add_child(picture)
	else:
		for power in POWERS:
			if not power[0] in new_powers:
				continue
			var row := HBoxContainer.new()
			row.add_theme_constant_override("separation", 6)
			var keys := HBoxContainer.new()
			keys.custom_minimum_size = Vector2(124, 0)
			keys.add_theme_constant_override("separation", 3)
			for i in power[1].size():
				if i > 0:
					var o := Label.new()
					o.text = "o"
					o.add_theme_font_size_override("font_size", 10)
					o.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
					keys.add_child(o)
				var cap := KeyCap.new(power[1][i])
				cap.size_flags_vertical = Control.SIZE_SHRINK_CENTER
				keys.add_child(cap)
			row.add_child(keys)
			var text := Label.new()
			text.text = power[3]
			text.custom_minimum_size = Vector2(260, 0)
			text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			text.add_theme_font_size_override("font_size", 11)
			text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			row.add_child(text)
			card_rows.add_child(row)
	card.visible = true
	get_tree().paused = true


func _input(event: InputEvent) -> void:
	if not card.visible:
		return
	var pressed: bool = (event is InputEventKey and event.pressed and not event.echo) or (event is InputEventMouseButton and event.pressed)
	if pressed:
		card.visible = false
		get_tree().paused = false
		get_viewport().set_input_as_handled()
		card_closed.emit()


func set_rewinding(active: bool) -> void:
	rewind_overlay.visible = active


func _process(delta: float) -> void:
	if _message_timer > 0.0:
		_message_timer -= delta
		if _message_timer <= 0.0:
			message.text = ""


## Pinta cada poder: blanco si está listo, gris mientras se recarga.
func set_cooldowns(cooldowns: Dictionary, maxima: Dictionary) -> void:
	for key in _power_labels:
		var ready: bool = cooldowns.get(key, 0.0) <= 0.0
		_power_labels[key].modulate = Color.WHITE if ready else Color(1, 1, 1, 0.35)


func set_level_name(text: String) -> void:
	level_label.text = text


func show_message(text: String, seconds: float) -> void:
	message.text = text
	_message_timer = seconds


func set_frozen(active: bool) -> void:
	freeze_overlay.visible = active


## Oscuridad con linterna (nivel de la perrera). Posiciones en coordenadas de pantalla (640x360).
func set_darkness(active: bool, light_pos := Vector2.ZERO, dog_pos := Vector2.ZERO, amount := 0.93, light_radius := 75.0) -> void:
	darkness.visible = active and amount > 0.01
	if darkness.visible:
		var material := darkness.material as ShaderMaterial
		material.set_shader_parameter("light_pos", light_pos)
		material.set_shader_parameter("dog_pos", dog_pos)
		material.set_shader_parameter("darkness", amount)
		material.set_shader_parameter("light_radius", light_radius)


## Destello blanco del rayo (0 = nada, 1 = pantalla blanca).
func set_flash(amount: float) -> void:
	if _flash_rect == null:
		_flash_rect = ColorRect.new()
		_flash_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
		_flash_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(_flash_rect)
		move_child(_flash_rect, darkness.get_index() + 1)
	_flash_rect.color = Color(1, 1, 1, clampf(amount, 0.0, 1.0) * 0.8)
	_flash_rect.visible = amount > 0.01


## Huesitos de este intento: [en el aire, al límite, sin milagros]. clean_pending = el tercero todavía en juego.
func set_bones(earned: Array, clean_pending: bool) -> void:
	bones_box.earned = earned
	bones_box.clean_pending = clean_pending
	bones_box.queue_redraw()


## Lista de cómo se gana cada huesito, debajo de los íconos (dorado = ganado, gris = perdido en este intento).
func set_bone_goals(earned: Array, clean_pending: bool, close_count: int, close_needed: int, sit_counts: bool) -> void:
	if _bone_goals == null:
		_bone_goals = VBoxContainer.new()
		_bone_goals.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_bone_goals.add_theme_constant_override("separation", -3)
		_bone_goals.position = Vector2(640 - 254, 44)
		_bone_goals.custom_minimum_size = Vector2(246, 40)
		add_child(_bone_goals)
		for i in 3:
			var label := Label.new()
			label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			label.add_theme_font_size_override("font_size", 9)
			label.add_theme_color_override("font_outline_color", Color.BLACK)
			label.add_theme_constant_override("outline_size", 3)
			_bone_goals.add_child(label)
	var texts := [
		"Huesito 1: atrapá el huesito que flota",
		"Huesito 2: empujá %d con la tecla dorada (último instante) %d/%d" % [close_needed, mini(close_count, close_needed), close_needed],
		"Huesito 3: llegá sin %scongelar ni cámara lenta" % ("sentarlo, " if sit_counts else ""),
	]
	for i in 3:
		var label: Label = _bone_goals.get_child(i)
		var lost: bool = i == 2 and not clean_pending and not earned[i]
		label.text = texts[i] + ("  (este intento no)" if lost else "")
		var color := Color(1, 0.85, 0.35) if earned[i] else (Color(0.65, 0.65, 0.65) if lost else Color.WHITE)
		label.add_theme_color_override("font_color", color)
	_bone_goals.reset_size()
	_bone_goals.position = Vector2(640.0 - 8.0 - _bone_goals.get_combined_minimum_size().x, 44.0)
