class_name WoodSign
extends Button
## Botón de madera para los menús: misma madera, tinta y movimiento que los carteles del menú principal.
## Con el mouse encima o con foco de teclado se inclina, crece un poco y la palabra pasa a naranja.
## Se ubica a mano (no adentro de un contenedor, que le sacaría la inclinación) sobre una "hoja" de
## 1920 x 1080 que arma make_board(): así el trazo de la madera se ve al tamaño en que se dibujó.

const WOOD := preload("res://art/ui/menu/madera_controles.png")
const POST := preload("res://art/ui/menu/poste.png")
## Lo que no se estira del borde dibujado.
const EDGE := 24
const BOARD := Vector2(1920, 1080)
## La hoja es 3 veces más grande que la pantalla base (640 x 360).
const BOARD_SCALE := 3.0

var _tilt := 0.0
## Textos que cambian de color junto con el botón (en los carteles grandes, como los de los niveles).
var _inks: Array[Label] = []
var _tween: Tween


## rect: lugar en la hoja. tilt: inclinación en grados.
func _init(label: String, rect: Rect2, letter_size: int, tilt := 0.0) -> void:
	text = label
	position = rect.position
	size = rect.size
	pivot_offset = rect.size / 2.0
	_tilt = deg_to_rad(tilt)
	rotation = _tilt
	add_theme_font_size_override("font_size", letter_size)
	for state in ["normal", "hover", "disabled"]:
		add_theme_stylebox_override(state, wood_style())
	add_theme_color_override("font_disabled_color", Color(SignButton.INK, 0.6))
	for state in ["pressed", "hover_pressed"]:
		add_theme_stylebox_override(state, wood_style(Color(0.88, 0.86, 0.84)))
	add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	add_theme_color_override("font_color", SignButton.INK)
	for state in ["hover", "focus", "pressed", "hover_pressed"]:
		add_theme_color_override("font_%s_color" % state, SignButton.INK_HOT)
	mouse_entered.connect(grab_focus)
	focus_entered.connect(_set_hot.bind(true))
	focus_exited.connect(_set_hot.bind(false))
	button_down.connect(func(): position.y += 6.0)
	button_up.connect(func(): position.y -= 6.0)


func _set_hot(hot: bool) -> void:
	if not is_inside_tree():
		return
	if _tween:
		_tween.kill()
	_tween = create_tween().set_parallel().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tween.tween_property(self, "scale", Vector2.ONE * (SignButton.HOT_SCALE if hot else 1.0), 0.18)
	for ink in _inks:
		_tween.tween_property(ink, "theme_override_colors/font_color", SignButton.INK_HOT if hot else SignButton.INK, 0.12)
	_tween.tween_property(self, "rotation", _tilt + (deg_to_rad(SignButton.HOT_TILT) if hot else 0.0), 0.18)


## Texto adentro del cartel. hot: se pone naranja cuando el cartel está elegido.
func add_ink(label_text: String, rect: Rect2, letter_size: int, hot := false) -> void:
	var label := ink_label(label_text, fit_size(label_text, letter_size, rect.size.x))
	label.position = rect.position
	label.size = rect.size
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(label)
	if hot:
		_inks.append(label)


static func wood_style(tint := Color.WHITE) -> StyleBoxTexture:
	var style := StyleBoxTexture.new()
	style.texture = WOOD
	style.set_texture_margin_all(EDGE)
	style.modulate_color = tint
	return style


## Hoja de 1920 x 1080 centrada en la pantalla, para apoyar los carteles.
## side: 0.5 = centrada; 1.0 = pegada a la derecha (si la pantalla es más ancha).
static func make_board(parent: Node, side := 0.5) -> Control:
	var board := Control.new()
	board.mouse_filter = Control.MOUSE_FILTER_IGNORE
	board.scale = Vector2.ONE / BOARD_SCALE
	board.size = BOARD
	board.anchor_left = side
	board.anchor_right = side
	board.anchor_top = 0.5
	board.anchor_bottom = 0.5
	var visible_size := BOARD / BOARD_SCALE
	board.offset_left = -visible_size.x * side
	board.offset_top = -visible_size.y / 2.0
	board.offset_right = board.offset_left + BOARD.x
	board.offset_bottom = board.offset_top + BOARD.y
	parent.add_child(board)
	return board


static func add_post(board: Control, x: float, top: float, bottom: float) -> void:
	var post := TextureRect.new()
	post.texture = POST
	post.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	post.mouse_filter = Control.MOUSE_FILTER_IGNORE
	post.position = Vector2(x - 35.0, top)
	post.size = Vector2(70.0, bottom - top)
	board.add_child(post)


## Cartel que no se aprieta: títulos y datos.
static func add_plank(board: Control, rect: Rect2, tilt := 0.0) -> Panel:
	var plank := Panel.new()
	plank.add_theme_stylebox_override("panel", wood_style())
	plank.position = rect.position
	plank.size = rect.size
	plank.pivot_offset = rect.size / 2.0
	plank.rotation = deg_to_rad(tilt)
	board.add_child(plank)
	return plank


static func ink_label(label_text: String, letter_size: int, color := SignButton.INK) -> Label:
	var label := Label.new()
	label.text = label_text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", letter_size)
	label.add_theme_color_override("font_color", color)
	return label


## Tamaño de letra más grande (hasta letter_size) con el que el renglón entra en width.
static func fit_size(label_text: String, letter_size: int, width: float) -> int:
	var widest := 1.0
	for line in label_text.split("\n"):
		widest = maxf(widest, ThemeDB.fallback_font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, letter_size).x)
	return mini(letter_size, int(letter_size * width / widest))


## Cartel de título, con la letra al tamaño más grande que entra.
static func add_title(board: Control, label_text: String, rect: Rect2, letter_size: int, tilt := 0.0) -> void:
	var plank := add_plank(board, rect, tilt)
	var label := ink_label(label_text, fit_size(label_text, letter_size, rect.size.x - 80.0))
	label.set_anchors_preset(Control.PRESET_FULL_RECT)
	plank.add_child(label)


## Paisaje de fondo para las pantallas de menú: el del parque, o al atardecer con sky = "barrio".
## Cubre la pantalla entera en cualquier proporción.
static func add_backdrop(parent: Control, sky := "parque", light := Color.WHITE) -> void:
	var scene := Control.new()
	scene.mouse_filter = Control.MOUSE_FILTER_IGNORE
	scene.size = BOARD
	var layers := [[sky + "/cielo", 0.0, Color.WHITE], ["barrio/nubes", 0.0, Color.WHITE], ["parque/lejos", 300.0, light], ["parque/piso", 420.0, light]]
	if sky == "barrio":
		layers.append(["barrio/casitas", 390.0, light.lerp(Color.WHITE, 0.7)])
	for layer in layers:
		var picture := TextureRect.new()
		picture.texture = load("res://art/escenarios/%s.png" % layer[0])
		picture.position.y = layer[1]
		picture.modulate = layer[2]
		picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
		scene.add_child(picture)
	parent.add_child(scene)
	var cover := func():
		var view := parent.get_viewport_rect().size
		var amount := maxf(view.x / BOARD.x, view.y / BOARD.y)
		scene.scale = Vector2.ONE * amount
		scene.position = (view - BOARD * amount) / 2.0
	parent.resized.connect(cover)
	cover.call()


static var _drawn_wood: StyleBoxTexture


## Dibuja una madera en rect (unidades del juego) sobre cualquier CanvasItem, con el trazo a su tamaño.
static func draw_wood(ci: CanvasItem, rect: Rect2, alpha := 1.0, tint := Color.WHITE) -> void:
	if _drawn_wood == null:
		_drawn_wood = wood_style()
	# en lo muy chico (teclas) la madera se achica un poco más, para que entren las cuatro esquinas
	var k := maxf(BOARD_SCALE, 2.4 * EDGE / minf(rect.size.x, rect.size.y))
	ci.draw_set_transform(rect.position, 0.0, Vector2.ONE / k)
	_drawn_wood.modulate_color = Color(tint, alpha)
	ci.draw_style_box(_drawn_wood, Rect2(Vector2.ZERO, rect.size * k))
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## Pieza chica (tecla, barra, marco): color liso, puntas redondas y borde chocolate parejo.
## El trazo de lápiz queda para los carteles grandes: en chiquito ensucia y no se lee.
static func draw_chip(ci: CanvasItem, rect: Rect2, color: Color, radius: float, border: float, alpha := 1.0) -> void:
	var k := 4.0  # se arma cuatro veces más grande y se achica: así los bordes finos no se redondean a píxeles
	var style := StyleBoxFlat.new()
	style.bg_color = Color(color, color.a * alpha)
	style.border_color = Color(SignButton.INK, alpha)
	style.set_border_width_all(roundi(border * k))
	style.set_corner_radius_all(roundi(radius * k))
	ci.draw_set_transform(rect.position, 0.0, Vector2.ONE / k)
	ci.draw_style_box(style, Rect2(Vector2.ZERO, rect.size * k))
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## Barra que se llena (progreso, mantener apretado).
static func draw_bar(ci: CanvasItem, rect: Rect2, value: float, color: Color, alpha := 1.0) -> void:
	var outer := rect.grow(1.3)
	draw_chip(ci, outer, Color("fff8ec"), outer.size.y / 2.0, 1.3, alpha)
	var filled := rect.size.x * clampf(value, 0.0, 1.0)
	if filled >= rect.size.y * 0.5:
		draw_chip(ci, Rect2(rect.position, Vector2(filled, rect.size.y)), color, rect.size.y / 2.0, 0.0, alpha)


## Un renglón en tinta sobre su maderita, centrado en center (para avisos dibujados en el mundo).
static func draw_tag(ci: CanvasItem, center: Vector2, tag_text: String, letter_size: int, color := SignButton.INK, alpha := 1.0) -> void:
	var font := ThemeDB.fallback_font
	var width := font.get_string_size(tag_text, HORIZONTAL_ALIGNMENT_LEFT, -1, letter_size).x
	var box := Vector2(width + 18.0, letter_size + 11.0)
	draw_wood(ci, Rect2(center - box / 2.0, box), alpha)
	var baseline := center.y + (font.get_ascent(letter_size) - font.get_descent(letter_size)) / 2.0
	ci.draw_string(font, Vector2(center.x - width / 2.0, baseline), tag_text, HORIZONTAL_ALIGNMENT_LEFT, -1, letter_size, Color(color, alpha))


## Le pone tinta y una maderita atrás a un Label de la interfaz. extra: cuánto sobresale (izq., arriba, der., abajo).
static func back_label(label: Label, extra := Vector4(12, 5, 12, 5), color := SignButton.INK) -> void:
	label.add_theme_color_override("font_color", color)
	label.add_theme_constant_override("outline_size", 0)
	var wood := Control.new()
	wood.show_behind_parent = true
	wood.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wood.draw.connect(func():
		if label.text != "":
			draw_wood(wood, Rect2(-extra.x, -extra.y, label.size.x + extra.x + extra.z, label.size.y + extra.y + extra.w)))
	label.add_child(wood)
	label.draw.connect(wood.queue_redraw)
