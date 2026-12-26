class_name SignButton
extends Button
## Cartel del menú (madera o notita con su palabra dibujada a mano).
## El botón es invisible: lo que se ve son los hijos de "Contenido" (la madera y la "Palabra").
## Con el mouse encima o con foco de teclado se hamaca desde el clavo, crece un poco
## y la palabra pasa de chocolate a naranja. Al apretarlo baja unos píxeles.
## pivot_offset marca desde dónde se hamaca (arriba, donde iría el clavo).

const INK := Color("5a3522")
const INK_HOT := Color("b5561c")
const HOT_SCALE := 1.06
const HOT_TILT := -2.5  # grados

var _base_rotation := 0.0
var _tween: Tween

@onready var _content: Control = $Contenido
@onready var _word: CanvasItem = $Contenido/Palabra


func _ready() -> void:
	flat = true
	for style in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
		add_theme_stylebox_override(style, StyleBoxEmpty.new())
	_base_rotation = rotation
	_word.modulate = INK
	mouse_entered.connect(grab_focus)
	focus_entered.connect(_set_hot.bind(true))
	focus_exited.connect(_set_hot.bind(false))
	button_down.connect(func(): _content.position.y = 6.0)
	button_up.connect(func(): _content.position.y = 0.0)


func _set_hot(hot: bool) -> void:
	if _tween:
		_tween.kill()
	_tween = create_tween().set_parallel().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	var target_scale := Vector2.ONE * (HOT_SCALE if hot else 1.0)
	var target_rotation := _base_rotation + (deg_to_rad(HOT_TILT) if hot else 0.0)
	_tween.tween_property(self, "scale", target_scale, 0.18)
	_tween.tween_property(self, "rotation", target_rotation, 0.18)
	_tween.tween_property(_word, "modulate", INK_HOT if hot else INK, 0.12)


## Papel claro con borde de tinta, para cuadros y botones que combinan con los carteles.
static func paper_style(color: Color, margin: int, border := 4) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.border_color = INK
	style.set_border_width_all(border)
	style.set_corner_radius_all(border * 2)
	style.set_content_margin_all(margin)
	return style


static func paper_button(parent: Control, text: String, action: Callable, font_size: int) -> Button:
	var button := Button.new()
	button.text = text
	button.add_theme_font_size_override("font_size", font_size)
	var margin := int(font_size * 0.4)
	var border := maxi(1, font_size / 10)
	for state in ["normal", "hover", "focus", "pressed", "hover_pressed"]:
		var style := paper_style(Color("fff8ec") if state == "normal" else Color("ffe3bd"), margin, border)
		style.set_corner_radius_all(int(font_size * 0.35))
		style.content_margin_top = margin * 0.5
		style.content_margin_bottom = margin * 0.5
		button.add_theme_stylebox_override(state, style)
	button.add_theme_color_override("font_color", INK)
	for color in ["font_hover_color", "font_focus_color", "font_pressed_color", "font_hover_pressed_color"]:
		button.add_theme_color_override(color, INK_HOT)
	button.mouse_entered.connect(button.grab_focus)
	button.pressed.connect(action)
	parent.add_child(button)
	return button
