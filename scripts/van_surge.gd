@tool
extends Node2D
## Tramo donde la camioneta acelera. Se pone a mano en World: arrastrarlo cambia dónde empieza y Ctrl+D agrega otro.
## Mientras el perrito camina por la franja, la camioneta se le acerca a "speed" en vez de a su velocidad de siempre.
## Un golpe con algo tirado la corta: no vuelve a acelerar hasta el próximo tramo.
## La altura no importa. La franja naranja es la marca para el editor: en el juego no aparece.

## Largo del tramo, desde la posición del nodo hacia la derecha (45 píxeles = 1 segundo caminando).
@export_range(20.0, 1000.0, 5.0, "or_greater") var length := 100.0:
	set(value):
		length = value
		_update_band()
## Cuánto más rápido que el perrito avanza en este tramo (píxeles por segundo). Fuera de acá usa chase_gain de la camioneta.
@export_range(0.0, 200.0, 1.0, "or_greater") var speed := 80.0:
	set(value):
		speed = value
		queue_redraw()

const COLOR := Color(1.0, 0.45, 0.1)
const HEIGHT := 200.0


func _ready() -> void:
	add_to_group("van_surges")
	visible = Engine.is_editor_hint()
	_update_band()


func contains(x: float) -> bool:
	return x >= global_position.x and x < global_position.x + length


## La franja es un Polygon2D para que se pueda elegir y arrastrar haciendo clic en cualquier parte.
func _update_band() -> void:
	if is_node_ready():
		$Franja.polygon = PackedVector2Array([Vector2.ZERO, Vector2(length, 0), Vector2(length, -HEIGHT), Vector2(0, -HEIGHT)])
	queue_redraw()


func _draw() -> void:
	if not Engine.is_editor_hint():
		return
	draw_rect(Rect2(0, -HEIGHT, length, HEIGHT), COLOR, false, 2.0)
	# flechas: más juntas cuanto más rápido va
	var step := clampf(2400.0 / maxf(speed, 1.0), 14.0, 80.0)
	var x := 6.0
	while x + 10.0 < length:
		draw_polyline(PackedVector2Array([Vector2(x, -24), Vector2(x + 9, -15), Vector2(x, -6)]), COLOR, 3.0)
		x += step
	draw_string(ThemeDB.fallback_font, Vector2(5, -HEIGHT + 16), "Acelera %d" % speed, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, COLOR)
