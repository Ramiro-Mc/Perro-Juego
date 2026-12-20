extends CanvasLayer
## Interfaz: poderes con su recarga, nombre del nivel, mensajes y botón de congelar (para celular).

signal freeze_pressed
signal card_closed

## Cada poder: [id, teclas, nombre corto, explicación para la tarjeta de controles]
const POWERS := [
	["left", ["A", "LEFT", "CLIC"], "Mano", "Empujá lo que viene de atrás (izquierda). También con clic sobre la amenaza."],
	["right", ["D", "RIGHT", "CLIC"], "Mano", "Empujá lo que viene de adelante (derecha). También con clic sobre la amenaza."],
	["back", ["W", "UP", "CLIC"], "Al fondo", "Mandá de vuelta al fondo lo que sale de atrás (autos). También con clic."],
	["sit", ["S", "DOWN", "CLIC"], "Sentarse", "El perrito se sienta un momento. Clic sobre el perrito también sirve."],
	["freeze", ["ESPACIO"], "Congelar", "Congela las amenazas unos segundos. El perrito sigue caminando."],
]

@onready var powers_box: HBoxContainer = $Powers
@onready var level_label: Label = $LevelLabel
@onready var message: Label = $Message
@onready var freeze_overlay: ColorRect = $FreezeOverlay
@onready var freeze_button: Button = $FreezeButton
@onready var card: PanelContainer = $Card
@onready var card_rows: VBoxContainer = $Card/VBox/Rows
@onready var rewind_overlay: Control = $RewindOverlay

var _message_timer := 0.0
var _power_labels := {}


func _ready() -> void:
	message.text = ""
	freeze_overlay.visible = false
	freeze_button.pressed.connect(func(): freeze_pressed.emit())
	card.visible = false
	rewind_overlay.visible = false


## Muestra en la barra de arriba solo los poderes de este nivel.
func setup_powers(unlocked: Array) -> void:
	for child in powers_box.get_children():
		child.queue_free()
	_power_labels.clear()
	for power in POWERS:
		if not power[0] in unlocked:
			continue
		var box := HBoxContainer.new()
		box.add_theme_constant_override("separation", 2)
		box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var cap := KeyCap.new(power[1][0])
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
	freeze_button.visible = "freeze" in unlocked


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
