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
