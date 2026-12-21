extends Control
## Menú principal: un diorama de 1920 x 1080 (las mismas coordenadas que los dibujos de Procreate)
## que se escala para entrar en la pantalla. Las piezas que todavía no están dibujadas
## son formas provisorias con el nombre de la pieza: se reemplazan por los PNG a medida que llegan.

const DIORAMA_SIZE := Vector2(1920, 1080)

@onready var diorama: Control = $Diorama
@onready var credits: Control = $Diorama/CreditosPanel


func _ready() -> void:
	credits.visible = false
	$Diorama/CartelJugar.pressed.connect(GameManager.start_game)
	$Diorama/CartelNiveles.pressed.connect(GameManager.go_to_level_select)
	$Diorama/NotaCreditos.pressed.connect(func(): credits.visible = not credits.visible)
	# CartelControles todavía no lleva a ningún lado: el juego no tiene pantalla de controles.
	credits.gui_input.connect(func(event: InputEvent):
		if event is InputEventMouseButton and event.pressed:
			credits.visible = false)
	# Volumen de música y efectos (provisorio, hasta que esté el parlantito dibujado)
	var volume := VolumeControls.new(11)
	volume.position = Vector2(12, 10)
	add_child(volume)
	resized.connect(_fit)
	_fit()
	$Diorama/CartelJugar.grab_focus.call_deferred()


func _unhandled_input(event: InputEvent) -> void:
	if credits.visible and event.is_action_pressed("ui_cancel"):
		credits.visible = false
		get_viewport().set_input_as_handled()


func _fit() -> void:
	var s := minf(size.x / DIORAMA_SIZE.x, size.y / DIORAMA_SIZE.y)
	diorama.scale = Vector2(s, s)
	diorama.position = (size - DIORAMA_SIZE * s) / 2.0
