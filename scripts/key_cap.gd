class_name KeyCap
extends Control
## Dibujo de una tecla (como un botón del teclado). Se usa en la tarjeta de controles
## y en los avisos de "¡apretá ahora!" sobre las amenazas.
## key: cualquier letra, "ESPACIO", "LEFT", "RIGHT", "UP", "DOWN" (las flechas se dibujan),
## "CLIC" (botón izquierdo), "CLIC_DER" (botón derecho) o "RUEDA" (rueda del mouse).

@export var key := "A"


func _init(key_name := "A") -> void:
	key = key_name
	custom_minimum_size = Vector2(key_width(key_name), 26)


func _draw() -> void:
	draw_key(self, size / 2.0, key, size.y)


static func key_width(key_name: String) -> float:
	if key_name == "ESPACIO":
		return 78.0
	if key_name in ["CLIC", "CLIC_DER", "RUEDA", "MOUSE"]:
		return 22.0
	return 26.0


## Dibuja una tecla centrada en center, de alto height, sobre cualquier CanvasItem.
## gold = true pinta la tecla dorada (momento "al límite").
static func draw_key(ci: CanvasItem, center: Vector2, key_name: String, height: float, alpha := 1.0, gold := false) -> void:
	var s := height / 26.0
	if key_name in ["CLIC", "CLIC_DER", "RUEDA", "MOUSE"]:
		_draw_mouse(ci, center, s, alpha, key_name)
		return
	var w := key_width(key_name) * s
	var rect := Rect2(center - Vector2(w, height) / 2.0, Vector2(w, height))
	var base := Color(0.18, 0.18, 0.22, alpha)
	var top := Color(1.0, 0.8, 0.25, alpha) if gold else Color(0.97, 0.95, 0.9, alpha)
	ci.draw_rect(Rect2(rect.position + Vector2(0, 3 * s), rect.size), base)  # sombra de la tecla
	ci.draw_rect(rect, top)
	ci.draw_rect(rect, base, false, maxf(1.0, 1.5 * s))
	var ink := Color(0.15, 0.15, 0.2, alpha)
	var c := rect.get_center()
	var a := 6.0 * s
	match key_name:
		"LEFT":
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-a, 0), c + Vector2(a * 0.6, -a), c + Vector2(a * 0.6, a)]), ink)
		"RIGHT":
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(a, 0), c + Vector2(-a * 0.6, -a), c + Vector2(-a * 0.6, a)]), ink)
		"UP":
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -a), c + Vector2(-a, a * 0.6), c + Vector2(a, a * 0.6)]), ink)
		"DOWN":
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(0, a), c + Vector2(-a, -a * 0.6), c + Vector2(a, -a * 0.6)]), ink)
		_:
			var font := ThemeDB.fallback_font
			var font_size := int((10.0 if key_name.length() > 1 else 15.0) * s)
			var text_size := font.get_string_size(key_name, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)
			ci.draw_string(font, c + Vector2(-text_size.x / 2.0, text_size.y * 0.32), key_name, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, ink)


static func _draw_mouse(ci: CanvasItem, center: Vector2, s: float, alpha: float, part := "CLIC") -> void:
	# Mouse visto de arriba, con el botón (o la rueda) que hay que usar pintado
	var body := Color(0.97, 0.95, 0.9, alpha)
	var ink := Color(0.15, 0.15, 0.2, alpha)
	var w := 7.0 * s
	ci.draw_circle(center + Vector2(0, -4 * s), w, body)
	ci.draw_rect(Rect2(center + Vector2(-w, -4 * s), Vector2(w * 2, 9 * s)), body)
	ci.draw_circle(center + Vector2(0, 5 * s), w, body)
	var gold := Color(1, 0.75, 0.2, alpha)
	if part == "CLIC":
		ci.draw_colored_polygon(PackedVector2Array([center + Vector2(-w, -4 * s), center + Vector2(0, -4 * s), center + Vector2(0, -11 * s), center + Vector2(-w * 0.7, -9 * s)]), gold)
	elif part == "CLIC_DER":
		ci.draw_colored_polygon(PackedVector2Array([center + Vector2(w, -4 * s), center + Vector2(0, -4 * s), center + Vector2(0, -11 * s), center + Vector2(w * 0.7, -9 * s)]), gold)
	ci.draw_line(center + Vector2(0, -11 * s), center + Vector2(0, -2 * s), ink, maxf(1.0, s))
	ci.draw_line(center + Vector2(-w, -2 * s), center + Vector2(w, -2 * s), ink, maxf(1.0, s))
	if part == "RUEDA":
		ci.draw_rect(Rect2(center + Vector2(-1.5 * s, -9 * s), Vector2(3 * s, 5 * s)), gold)
