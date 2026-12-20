extends CanvasLayer
## Interfaz: poderes con su recarga, nombre del nivel, mensajes y botón de congelar (para celular).

signal freeze_pressed

const POWERS := [
	["left", "A / Izq: Mano"],
	["right", "D / Der: Mano"],
	["back", "W / Arriba: Fondo"],
	["sit", "S / Abajo: Sentarse"],
	["freeze", "Espacio: Congelar"],
]

@onready var powers_box: HBoxContainer = $Powers
@onready var level_label: Label = $LevelLabel
@onready var message: Label = $Message
@onready var freeze_overlay: ColorRect = $FreezeOverlay
@onready var freeze_button: Button = $FreezeButton

var _message_timer := 0.0
var _power_labels := {}


func _ready() -> void:
	message.text = ""
	freeze_overlay.visible = false
	freeze_button.pressed.connect(func(): freeze_pressed.emit())
	for power in POWERS:
		var label := Label.new()
		label.text = power[1]
		label.add_theme_font_size_override("font_size", 10)
		label.add_theme_color_override("font_outline_color", Color.BLACK)
		label.add_theme_constant_override("outline_size", 3)
		var panel := PanelContainer.new()
		panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var style := StyleBoxFlat.new()
		style.bg_color = Color(0, 0, 0, 0.45)
		style.set_corner_radius_all(3)
		style.content_margin_left = 5
		style.content_margin_right = 5
		style.content_margin_top = 1
		style.content_margin_bottom = 1
		panel.add_theme_stylebox_override("panel", style)
		panel.add_child(label)
		powers_box.add_child(panel)
		_power_labels[power[0]] = label


func _process(delta: float) -> void:
	if _message_timer > 0.0:
		_message_timer -= delta
		if _message_timer <= 0.0:
			message.text = ""


## Pinta cada poder: blanco si está listo, gris mientras se recarga.
func set_cooldowns(cooldowns: Dictionary, maxima: Dictionary) -> void:
	for key in _power_labels:
		var ready: bool = cooldowns[key] <= 0.0
		_power_labels[key].modulate = Color.WHITE if ready else Color(1, 1, 1, 0.35)


func set_level_name(text: String) -> void:
	level_label.text = text


func show_message(text: String, seconds: float) -> void:
	message.text = text
	_message_timer = seconds


func set_frozen(active: bool) -> void:
	freeze_overlay.visible = active
