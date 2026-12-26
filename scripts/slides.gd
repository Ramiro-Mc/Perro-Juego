extends Control
## Muestra un grupo de slides de historia (ver story.gd). El texto se escribe de a poco, como en una visual novel.
## Clic o cualquier tecla: si se está escribiendo, lo muestra completo; si ya terminó, pasa a la siguiente. Esc o P: saltear.

const LETTERS_PER_SECOND := 40.0  # más alto = se escribe más rápido
const PAUSE_SENTENCE := 0.3  # segundos de pausa después de . ! ?
const PAUSE_COMMA := 0.12
const START_DELAY := 0.35  # lo que tarda en aparecer el dibujo
const NEXT_COLOR := Color(1.0, 0.85, 0.45)
const BUBBLE_COLOR := Color(1.0, 0.973, 0.925, 0.8)  # el último número es la transparencia (1 = tapa todo)
const BUBBLE_WIDTH := 600.0  # si la slide no dice otro en story.gd
const BUBBLE_MARGIN := 10.0  # del globo al borde de la pantalla
const BUBBLE_LINE_SPACING := -3  # renglones un poco más juntos, para que el globo tape menos
const HINT_SPACE := 22.0  # lo que baja el globo de arriba a la derecha, para no tapar "Esc or P to skip"

@onready var picture: TextureRect = $Picture
@onready var placeholder: Label = $Placeholder
@onready var text_panel: PanelContainer = $TextPanel
@onready var text_label: Label = $TextPanel/Text
@onready var hint: Label = $Hint

var _slides: Array = []
var _index := 0
var _group := ""
var _busy := false
var _zoom := 1.0  # agranda el dibujo para que no se vea su borde de papel
var _zoom_from := 0.5  # desde qué altura se agranda: 0.5 = el centro; 1.0 = solo se recorta arriba
var _writing := false
var _wait := 0.0  # segundos que faltan para la próxima letra
var _time := 0.0
var _next: Control  # indicador de "seguir": aparece cuando el texto terminó
var _next_label: Label
var _arrow: Polygon2D


func _ready() -> void:
	GameManager.play_music("historia")
	GameManager.play_ambience("historia")
	text_label.add_theme_color_override("font_color", SignButton.INK)
	picture.resized.connect(_fit_picture)
	hint.offset_left = hint.offset_right
	hint.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	WoodSign.back_label(hint, Vector4(8, 3, 8, 3))
	_group = GameManager.current_slides
	_slides = Story.SLIDES.get(_group, [])
	if _slides.is_empty():
		GameManager.next_step.call_deferred()
		return
	# las letras se ocultan sin cambiar los renglones: el texto no se mueve mientras se escribe
	text_label.visible_characters_behavior = TextServer.VC_CHARS_AFTER_SHAPING
	_build_next()
	_show(0)


## Globo semitransparente sobre el dibujo. Cada slide elige en story.gd dónde va ("bubble") y su ancho ("width").
func _place_bubble(place: String, width: float) -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = BUBBLE_COLOR
	style.border_color = SignButton.INK
	style.set_border_width_all(1)
	style.set_corner_radius_all(12)
	style.content_margin_left = 16.0
	style.content_margin_right = 16.0
	style.content_margin_top = 7.0
	style.content_margin_bottom = 19.0  # abajo queda lugar para "Click or press any key"
	text_panel.add_theme_stylebox_override("panel", style)
	text_label.add_theme_constant_override("line_spacing", BUBBLE_LINE_SPACING)
	# el amarillo es para el fondo negro: sobre el globo claro no se lee
	_next_label.add_theme_color_override("font_color", Tipo.ACCENT)
	_arrow.color = Tipo.ACCENT
	var side := 0.5
	if place.ends_with("left"):
		side = 0.0
	elif place.ends_with("right"):
		side = 1.0
	var top := place.begins_with("top")
	text_panel.anchor_left = side
	text_panel.anchor_right = side
	text_panel.anchor_top = 0.0 if top else 1.0
	text_panel.anchor_bottom = text_panel.anchor_top
	text_panel.offset_left = lerpf(BUBBLE_MARGIN, -width - BUBBLE_MARGIN, side)
	text_panel.offset_right = text_panel.offset_left + width
	# sin alto propio: crece con los renglones, desde el borde hacia adentro
	text_panel.offset_top = BUBBLE_MARGIN if top else -BUBBLE_MARGIN
	if place == "top_right":
		text_panel.offset_top += HINT_SPACE
	text_panel.offset_bottom = text_panel.offset_top
	text_panel.grow_vertical = Control.GROW_DIRECTION_END if top else Control.GROW_DIRECTION_BEGIN


func _fit_picture() -> void:
	picture.pivot_offset = picture.size * Vector2(0.5, _zoom_from)
	picture.scale = Vector2.ONE * _zoom


## "Click or press any key" con un triángulo que sube y baja: abajo en el globo, o de la pantalla si es negra.
func _build_next() -> void:
	_next = Control.new()
	_next.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_next.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_next)
	var label := Label.new()
	label.text = "Click or press any key"
	label.add_theme_font_size_override("font_size", Tipo.LABEL)
	label.add_theme_color_override("font_color", NEXT_COLOR)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_next.add_child(label)
	_next_label = label
	label.size = label.get_minimum_size()
	label.position = Vector2(-label.size.x / 2.0 - 8.0, -12.0 - label.size.y / 2.0)
	_arrow = Polygon2D.new()
	_arrow.polygon = PackedVector2Array([Vector2(-5, -3), Vector2(5, -3), Vector2(0, 4)])
	_arrow.color = NEXT_COLOR
	_arrow.position = Vector2(label.position.x + label.size.x + 11.0, -12.0)
	_next.add_child(_arrow)


func _process(delta: float) -> void:
	_time += delta
	if _arrow:
		if text_panel.get_theme_stylebox("panel") is StyleBoxFlat:
			_next.position = text_panel.position + Vector2(text_panel.size.x / 2.0, text_panel.size.y)
		_arrow.position.y = -12.0 + sin(_time * 6.0) * 2.0
	if not _writing:
		return
	_wait -= delta
	while _wait <= 0.0 and _writing:
		var shown := text_label.visible_characters
		if shown >= text_label.text.length():
			_finish_writing()
			return
		text_label.visible_characters = shown + 1
		_wait += 1.0 / LETTERS_PER_SECOND + _pause_after(shown)


## Pausa después de una letra: solo si ahí termina la frase o la coma (no en el medio de "...").
func _pause_after(i: int) -> float:
	var text := text_label.text
	if i + 1 >= text.length() or text[i + 1] != " ":
		return 0.0
	if text[i] in [".", "!", "?"]:
		return PAUSE_SENTENCE
	return PAUSE_COMMA if text[i] == "," else 0.0


func _finish_writing() -> void:
	_writing = false
	text_label.visible_characters = -1
	_next.visible = true


func _show(index: int) -> void:
	_index = index
	var slide: Dictionary = _slides[index]
	text_label.text = slide["text"]
	text_label.visible_characters = 0
	_writing = true
	_wait = START_DELAY
	_next.visible = false
	if slide.get("black", false):
		_show_black()
		return
	# la ilustración puede ser .png o .jpg (las de las slides van en 1920x1080)
	var path := "res://art/slides/%s_%d.png" % [_group, index + 1]
	if not ResourceLoader.exists(path):
		path = path.get_basename() + ".jpg"
	if ResourceLoader.exists(path):
		picture.texture = load(path)
		placeholder.visible = false
	else:
		picture.texture = null
		placeholder.visible = true
		placeholder.text = "[ Illustration %s_%d.png ]\n%s" % [_group, index + 1, slide["art"]]
	_zoom = slide.get("zoom", 1.0)
	_zoom_from = slide.get("zoom_from", 0.5)
	_fit_picture()
	_place_bubble(slide.get("bubble", "bottom"), slide.get("width", BUBBLE_WIDTH))
	hint.text = "Esc or P to skip  (%d/%d)" % [index + 1, _slides.size()]
	modulate.a = 0.0
	var tween := create_tween()
	tween.tween_property(self, "modulate:a", 1.0, 0.35)


## Mensaje sobre negro: sin dibujo, globo ni contador, con el texto más grande en el medio de la pantalla.
func _show_black() -> void:
	text_panel.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	text_label.add_theme_color_override("font_color", Color.WHITE)
	$Background.color = Color.BLACK
	picture.visible = false
	placeholder.visible = false
	hint.visible = false
	text_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 60)
	text_label.add_theme_font_size_override("font_size", Tipo.H2)


func _unhandled_input(event: InputEvent) -> void:
	if _busy:
		return
	var pressed: bool = (event is InputEventKey and event.pressed and not event.echo) or (event is InputEventMouseButton and event.pressed)
	if not pressed:
		return
	if event.is_action_pressed("back_to_menu"):
		_finish()
	elif _writing:
		_finish_writing()
	elif _index + 1 < _slides.size():
		_show(_index + 1)
	else:
		_finish()


func _finish() -> void:
	_busy = true
	var tween := create_tween()
	# en los mensajes sobre negro se va solo el texto: el fondo queda negro hasta que carga el nivel
	if _slides[_index].get("black", false):
		_next.visible = false
		tween.tween_property(text_panel, "modulate:a", 0.0, 0.3)
	else:
		tween.tween_property(self, "modulate:a", 0.0, 0.3)
	tween.tween_callback(GameManager.next_step)
