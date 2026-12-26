class_name Rain
extends Node2D
## Lluvia del nivel de la ciudad. La crea level.gd en los niveles con tormenta (storm); no hay que ponerla en las escenas.
## Es solo visual y está hecha con líneas, en dos partes:
## - La principal va detrás del perrito y las amenazas, así no los tapa. La oscuridad la cubre:
##   se ve en la linterna, en los faroles y cuando cae un rayo.
## - Otra, muy tenue, va encima de la oscuridad, para que se note que llueve también en lo negro.

## Cuántas gotas hay a lo ancho de una pantalla. Más = llueve más fuerte.
const DROPS := 170
## De esas, cuántas se ven también encima de la oscuridad.
const FRONT_DROPS := 85
const COLOR := Color(0.78, 0.86, 1.0, 0.6)
const FRONT_COLOR := Color(0.7, 0.8, 1.0, 0.24)
## Velocidad de caída (unidades por segundo) e inclinación (cuánto se corre a la izquierda por cada unidad que baja).
const SPEED := 460.0
const SLANT := 0.16
const LENGTH := 19.0
const WIDTH := 1.0
## Franja del piso donde caen las gotas, respecto de ground_y.
const LAND_FROM := -14.0
const LAND_TO := 45.0
## Tramo del recorrido en el que se ve la salpicadura.
const SPLASH := 45.0

var ground_y := 300.0
## Cuando el nivel rebobina, la lluvia sube.
var backwards := false

var _time := 0.0
var _seeds: Array[Vector4] = []  # x, comienzo, velocidad y dónde cae (0 a 1)
var _area := Vector2(900, 420)  # pedazo del nivel que cubre la lluvia; se repite siguiendo a la cámara
var _front := Node2D.new()


func _ready() -> void:
	var rng := RandomNumberGenerator.new()  # propio: no cambia el azar del resto del nivel
	rng.seed = 5
	for i in DROPS:
		_seeds.append(Vector4(rng.randf(), rng.randf(), rng.randf(), rng.randf()))
	_front.z_index = 91  # la oscuridad está en 90, y los avisos y las teclas en 100
	_front.draw.connect(_draw_drops.bind(_front, FRONT_DROPS, FRONT_COLOR, false))
	add_child(_front)


func _process(delta: float) -> void:
	_time += -delta if backwards else delta
	queue_redraw()
	_front.queue_redraw()


func _draw() -> void:
	_draw_drops(self, DROPS, COLOR, true)


func _draw_drops(target: Node2D, count: int, color: Color, splashes: bool) -> void:
	var view := get_canvas_transform().affine_inverse() * get_viewport_rect()
	# Alcanza para cualquier forma de pantalla. Nunca se achica, así no saltan las gotas con el zoom del final.
	_area.x = maxf(_area.x, view.size.x + 60.0)
	_area.y = maxf(_area.y, ground_y + LAND_TO - view.position.y + LENGTH)
	var left := view.get_center().x - _area.x / 2.0
	var lines := PackedVector2Array()
	var rings := PackedVector2Array()
	for i in count:
		var s := _seeds[i]
		var land := ground_y + lerpf(LAND_FROM, LAND_TO, s.w)
		var fallen := fposmod(s.y * _area.y + _time * SPEED * lerpf(0.85, 1.15, s.z), _area.y + SPLASH)
		var x := left + fposmod(s.x * _area.x - fallen * SLANT - left, _area.x)
		if fallen < _area.y:
			var tip := Vector2(x, land - _area.y + fallen)
			lines.append(tip)
			lines.append(tip + Vector2(SLANT, -1.0) * LENGTH * lerpf(0.7, 1.2, s.z))
		elif splashes:
			var t := (fallen - _area.y) / SPLASH
			var p := Vector2(left + fposmod(s.x * _area.x - _area.y * SLANT - left, _area.x), land)
			for side in [-1.0, 1.0]:
				rings.append(p + Vector2(side * (1.0 + 3.0 * t), -1.0 - 2.0 * t))
				rings.append(p + Vector2(side * (2.5 + 4.0 * t), -2.0 - 3.0 * t))
	if not lines.is_empty():
		target.draw_multiline(lines, color, WIDTH)
	if not rings.is_empty():
		target.draw_multiline(rings, color, WIDTH)
