class_name SketchFrames
extends TextureRect
## Dibujo "vivo": cicla unos pocos frames dibujados a mano (línea que tiembla).
## Sirve para el título, las palabras de los botones y cualquier pieza animada en Procreate.
## Cada pieza arranca en un frame al azar para que no tiemblen todas sincronizadas.

@export var frames: Array[Texture2D] = []
@export var fps := 6.0

var _index := 0
var _time := 0.0


func _ready() -> void:
	if frames.is_empty():
		return
	_index = randi() % frames.size()
	_time = randf() / fps
	texture = frames[_index]


func _process(delta: float) -> void:
	if frames.size() < 2:
		return
	_time += delta
	var step := 1.0 / fps
	while _time >= step:
		_time -= step
		_index = (_index + 1) % frames.size()
		texture = frames[_index]
