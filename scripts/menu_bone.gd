class_name MenuBone
extends TextureButton
## Huesito escondido en el menú: al tocarlo, el menú muestra su video.
## Con el mouse encima crece y se inclina un poco, como los carteles.

## Tiene que ser .ogv (Ogg Theora), el único formato que Godot reproduce. Vacío no muestra nada.
@export var video: VideoStream

const HOT_SCALE := 1.2
const HOT_TILT := -8.0  # grados

var _base_rotation := 0.0
var _tween: Tween


func _ready() -> void:
	_base_rotation = rotation
	mouse_entered.connect(_set_hot.bind(true))
	mouse_exited.connect(_set_hot.bind(false))


func _set_hot(hot: bool) -> void:
	if _tween:
		_tween.kill()
	_tween = create_tween().set_parallel().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tween.tween_property(self, "scale", Vector2.ONE * (HOT_SCALE if hot else 1.0), 0.18)
	_tween.tween_property(self, "rotation", _base_rotation + (deg_to_rad(HOT_TILT) if hot else 0.0), 0.18)
