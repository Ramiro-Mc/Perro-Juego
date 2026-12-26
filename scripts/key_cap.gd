class_name KeyCap
extends Control
## Dibujo de una tecla (como un botón del teclado). Se usa en la tarjeta de controles
## y en los avisos de "¡apretá ahora!" sobre las amenazas.
## key: cualquier letra, "ESPACIO", "LEFT", "RIGHT", "UP", "DOWN" (las flechas se dibujan),
## "CLIC" (botón izquierdo), "CLIC_DER" (botón derecho), "RUEDA" (rueda del mouse)
## o "CARICIA" (la mano que va y viene: mover el mouse encima del perrito).

const HAND := preload("res://art/ui/mano_caricia.png")
## Las cuatro teclas del juego, dibujadas (Salvador). Las demás se arman con madera y letra.
const KEY_ART := {
	"A": preload("res://art/ui/teclas/tecla_a.png"), "W": preload("res://art/ui/teclas/tecla_w.png"),
	"D": preload("res://art/ui/teclas/tecla_d.png"), "E": preload("res://art/ui/teclas/tecla_e.png"),
}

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
	if key_name == "CARICIA":
		# va y viene de verdad: enseña el movimiento, no un clic
		var swing := sin(Time.get_ticks_msec() / 160.0)
		var hand := Vector2.ONE * height * 1.7
		var at := center + Vector2(swing * height * 0.45, -absf(swing) * height * 0.08)
		ci.draw_texture_rect(HAND, Rect2(at - hand / 2.0, hand), false, Color(1, 1, 1, alpha))
		return
	if key_name in ["CLIC", "CLIC_DER", "RUEDA", "MOUSE"]:
		_draw_mouse(ci, center, s, alpha, key_name)
		return
	if key_name in KEY_ART:
		var art: Texture2D = KEY_ART[key_name]
		var art_size := Vector2(art.get_width() / float(art.get_height()), 1.0) * height * 1.12
		var tint := Color(1.3, 1.3, 1.0, alpha) if gold else Color(1, 1, 1, alpha)
		ci.draw_texture_rect(art, Rect2(center + Vector2(0, 1.5 * s) - art_size / 2.0, art_size), false, tint)
		return
	var w := key_width(key_name) * s
	var rect := Rect2(center - Vector2(w, height) / 2.0, Vector2(w, height))
	# base de madera y cara clara, lisas: la letra es lo que se tiene que leer
	var edge := maxf(1.0, 1.7 * s)
	WoodSign.draw_chip(ci, Rect2(rect.position + Vector2(0, 3.5 * s), rect.size), Color("c98f5a"), 5.5 * s, edge, alpha)
	WoodSign.draw_chip(ci, rect, Color("ffcf4d") if gold else Color("fff8ec"), 5.5 * s, edge, alpha)
	var ink := Color(SignButton.INK, alpha)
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
			var font_size := int((11.0 if key_name.length() > 1 else 17.0) * s)
			var text_size := font.get_string_size(key_name, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)
			ci.draw_string(font, c + Vector2(-text_size.x / 2.0, text_size.y * 0.32), key_name, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, ink)


static func _draw_mouse(ci: CanvasItem, center: Vector2, s: float, alpha: float, part := "CLIC") -> void:
	# Mouse visto de arriba, con el botón (o la rueda) que hay que usar pintado
	var w := 8.0 * s
	var h := 12.0 * s
	var body := PackedVector2Array()
	for i in 20:
		var a := TAU * i / 20.0
		body.append(center + Vector2(cos(a) * w, sin(a) * w + signf(sin(a)) * (h - w)))
	ci.draw_colored_polygon(body, Color(Color("fff8ec"), alpha))
	var accent := Color(Color("e07b33"), alpha)
	var split := center.y - 2.0 * s
	if part in ["CLIC", "CLIC_DER"]:
		var side := -1.0 if part == "CLIC" else 1.0
		var button := PackedVector2Array([Vector2(center.x, split)])
		for i in 6:
			var a := PI / 2.0 * i / 5.0
			button.append(center + Vector2(side * sin(a) * w, -cos(a) * w - (h - w)))
		button.append(Vector2(center.x + side * w, split))
		ci.draw_colored_polygon(button, accent)
	var ink := Color(SignButton.INK, alpha)
	var line := maxf(1.0, 1.4 * s)
	ci.draw_line(Vector2(center.x, center.y - h), Vector2(center.x, split), ink, line, true)
	ci.draw_line(Vector2(center.x - w, split), Vector2(center.x + w, split), ink, line, true)
	body.append(body[0])
	ci.draw_polyline(body, ink, line, true)
	if part == "RUEDA":
		ci.draw_line(center + Vector2(0, -9 * s), center + Vector2(0, -5 * s), accent, 3.0 * s, true)
