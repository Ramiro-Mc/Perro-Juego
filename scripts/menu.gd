extends Control
## Menú principal: un diorama de 1920 x 1080 (las mismas coordenadas que los dibujos de Procreate)
## que se escala para entrar en la pantalla. Las piezas que todavía no están dibujadas
## son formas provisorias con el nombre de la pieza: se reemplazan por los PNG a medida que llegan.

const DIORAMA_SIZE := Vector2(1920, 1080)

@onready var diorama: Control = $Diorama
@onready var credits: CreditsPanel = $Diorama/CreditosPanel
@onready var dog: MenuDog = $Diorama/Perro
@onready var bone: MenuBone = $Diorama/Huesito


func _ready() -> void:
	GameManager.play_music("menu")
	GameManager.play_ambience("menu")
	$Diorama/CartelJugar.pressed.connect(_on_play)
	$Diorama/CartelNiveles.pressed.connect(GameManager.go_to_level_select)
	$Diorama/NotaDificultad.pressed.connect(GameManager.go_to_difficulty_select)
	$Diorama/NotaCreditos.pressed.connect(credits.open)
	credits.closed.connect($Diorama/NotaCreditos.grab_focus)
	$Diorama/CartelControles.pressed.connect(GameManager.go_to_tutorial)
	dog.petted_enough.connect(func(): _show_video(dog.video))
	bone.pressed.connect(func(): _show_video(bone.video))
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


## Los videos escondidos: acariciar un rato al perrito dormido o tocar el huesito.
## Cada video se elige en el Inspector, en los nodos Perro y Huesito.
func _show_video(video: VideoStream) -> void:
	if video:
		diorama.add_child(VideoPanel.new(video, DIORAMA_SIZE))


## La primera vez que tocan "Jugar" se ofrece practicar los controles.
func _on_play() -> void:
	if GameManager.tutorial_offered:
		GameManager.start_game()
	else:
		_show_offer()


var _offer: ColorRect


func _show_offer() -> void:
	if _offer:
		return
	_offer = ColorRect.new()
	_offer.color = Color(0.08, 0.06, 0.1, 0.45)
	_offer.size = DIORAMA_SIZE
	diorama.add_child(_offer)
	WoodSign.add_plank(_offer, Rect2(400, 330, 1120, 250), -0.6)
	var text := WoodSign.ink_label("Practice the controls before you start?\nIt's short: about a minute.", 46)
	text.position = Vector2(400, 330)
	text.size = Vector2(1120, 250)
	_offer.add_child(text)
	var practice := WoodSign.new("Practice", Rect2(480, 625, 460, 140), 58, -1.2)
	practice.pressed.connect(GameManager.go_to_tutorial.bind(true))
	_offer.add_child(practice)
	var skip := WoodSign.new("Just play", Rect2(980, 625, 460, 140), 58, 1.0)
	skip.pressed.connect(func():
		GameManager.mark_tutorial_offered()
		GameManager.start_game())
	_offer.add_child(skip)
	# el foco del teclado no se va a los carteles de atrás
	for pair in [[practice, skip], [skip, practice]]:
		var other: NodePath = pair[0].get_path_to(pair[1])
		pair[0].focus_neighbor_left = other
		pair[0].focus_neighbor_right = other
		pair[0].focus_neighbor_top = other
		pair[0].focus_neighbor_bottom = other
		pair[0].focus_next = other
		pair[0].focus_previous = other
	practice.grab_focus.call_deferred()


func _unhandled_input(event: InputEvent) -> void:
	if _offer and event.is_action_pressed("ui_cancel"):
		_offer.queue_free()
		_offer = null
		$Diorama/CartelJugar.grab_focus()
		get_viewport().set_input_as_handled()


func _fit() -> void:
	var fit := size / DIORAMA_SIZE
	var s := minf(fit.x, fit.y)
	# Si la pantalla es casi 16:9, recorta apenas los bordes en vez de dejar franjas vacías.
	if maxf(fit.x, fit.y) < s * 1.06:
		s = maxf(fit.x, fit.y)
	diorama.scale = Vector2(s, s)
	diorama.position = (size - DIORAMA_SIZE * s) / 2.0
