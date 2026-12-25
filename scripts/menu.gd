extends Control
## Menú principal: un diorama de 1920 x 1080 (las mismas coordenadas que los dibujos de Procreate)
## que se escala para entrar en la pantalla. Las piezas que todavía no están dibujadas
## son formas provisorias con el nombre de la pieza: se reemplazan por los PNG a medida que llegan.

const DIORAMA_SIZE := Vector2(1920, 1080)

@onready var diorama: Control = $Diorama
@onready var credits: Control = $Diorama/CreditosPanel


func _ready() -> void:
	GameManager.play_ambience("parque")
	credits.visible = false
	$Diorama/CartelJugar.pressed.connect(GameManager.start_game)
	$Diorama/CartelNiveles.pressed.connect(GameManager.go_to_level_select)
	$Diorama/NotaDificultad.pressed.connect(GameManager.go_to_difficulty_select)
	$Diorama/NotaDificultad/Contenido/Palabra.text = "Dificultad: " + GameManager.DIFFICULTIES[GameManager.difficulty]["name"]
	$Diorama/NotaCreditos.pressed.connect(func(): credits.visible = not credits.visible)
	# CartelControles todavía no lleva a ningún lado: el juego no tiene pantalla de controles.
	credits.gui_input.connect(func(event: InputEvent):
		if event is InputEventMouseButton and event.pressed:
			credits.visible = false)
	# Volumen de música y efectos (provisorio, hasta que esté el parlantito dibujado)
	var volume := VolumeControls.new(11)
	for child in volume.get_children():
		if child is Label:
			child.add_theme_color_override("font_color", SignButton.INK)
	var paper := PanelContainer.new()
	var style := StyleBoxEmpty.new()
	style.set_content_margin_all(10)
	paper.add_theme_stylebox_override("panel", style)
	paper.add_child(volume)
	diorama.add_child(paper)
	diorama.move_child(paper, credits.get_index())  # debajo del cartel de créditos
	paper.scale = Vector2(2.2, 2.2)
	paper.position = Vector2(64, DIORAMA_SIZE.y - 64 - paper.get_combined_minimum_size().y * paper.scale.y)
	# la madera de atrás, aparte: así el trazo no se agranda con la escala
	var wood := NinePatchRect.new()
	wood.texture = preload("res://art/ui/menu/madera_controles.png")
	wood.patch_margin_left = 24
	wood.patch_margin_right = 24
	wood.patch_margin_top = 24
	wood.patch_margin_bottom = 24
	wood.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wood.position = paper.position
	wood.size = paper.get_combined_minimum_size() * paper.scale
	diorama.add_child(wood)
	diorama.move_child(wood, paper.get_index())
	resized.connect(_fit)
	_fit()
	$Diorama/CartelJugar.grab_focus.call_deferred()


func _unhandled_input(event: InputEvent) -> void:
	if credits.visible and event.is_action_pressed("ui_cancel"):
		credits.visible = false
		get_viewport().set_input_as_handled()


func _fit() -> void:
	var fit := size / DIORAMA_SIZE
	var s := minf(fit.x, fit.y)
	# Si la pantalla es casi 16:9, recorta apenas los bordes en vez de dejar franjas vacías.
	if maxf(fit.x, fit.y) < s * 1.06:
		s = maxf(fit.x, fit.y)
	diorama.scale = Vector2(s, s)
	diorama.position = (size - DIORAMA_SIZE * s) / 2.0
