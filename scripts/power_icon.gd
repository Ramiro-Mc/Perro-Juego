class_name PowerIcon
extends Control
## Ficha de un poder del teclado para el HUD: el dibujo del poder y, en la esquina, cómo se aprieta
## (Empuje: x2, dos toques; Muro: tecla con barra, mantener; Lento: E). La sombra que se va achicando es la recarga.
##
## ARTE: si existe res://art/ui/poderes/<nombre>.png (empuje, muro, lento; cuadrado, 256 x 256) se usa ese
## dibujo. Si no, se dibuja uno provisorio por código.

const ART := {"push": "empuje", "wall": "muro", "slow": "lento"}
const COLORS := {"push": Color("e8894a"), "wall": Color("d9a932"), "slow": Color("4f8fd6")}

var power := "push"
## Borde dorado (en el cartel de poder nuevo).
var selected := false
## 0 = listo, 1 = recién usado.
var cooldown := 0.0
var _pop := 0.0  # animación de cuando se desbloquea


func _init(power_name := "push", side := 38.0) -> void:
	power = power_name
	custom_minimum_size = Vector2(side, side + 6.0)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## Saltito para que se note que es nuevo.
func pop() -> void:
	_pop = 1.0


func _process(delta: float) -> void:
	if _pop > 0.0:
		_pop = maxf(0.0, _pop - delta * 1.2)
		queue_redraw()


func set_cooldown(cooldown_left: float) -> void:
	if is_equal_approx(cooldown_left, cooldown):
		return
	cooldown = cooldown_left
	queue_redraw()


func _draw() -> void:
	var side := size.x
	var card := Rect2(Vector2.ZERO, Vector2(side, side)).grow(-1.0 + 3.0 * sin(_pop * PI * 3.0) * _pop)
	draw_icon(self, card, power)
	if cooldown > 0.0:
		# recarga: una sombra que baja
		draw_rect(Rect2(card.position, Vector2(card.size.x, card.size.y * cooldown)), Color(SignButton.INK, 0.6))
	if selected:
		return  # en el cartel las teclas van aparte, más grandes
	# etiqueta en la esquina: cómo se usa
	var font := ThemeDB.fallback_font
	var how: String = {"push": "x2", "wall": "hold", "slow": "E"}[power]
	var text_width := font.get_string_size(how, HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x
	var tag := Rect2(side + 3.0 - (text_width + 8.0), side - 9.0, text_width + 8.0, 13.0)
	WoodSign.draw_chip(self, tag, Color("fff8ec"), 4.0, 1.2)
	draw_string(font, Vector2(tag.position.x + 4.0, tag.position.y + 10.0), how, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, SignButton.INK)


## Dibuja el ícono de un poder dentro de rect, sobre cualquier CanvasItem.
static func draw_icon(ci: CanvasItem, rect: Rect2, power_name: String, alpha := 1.0) -> void:
	var path := "res://art/ui/poderes/%s.png" % ART[power_name]
	if ResourceLoader.exists(path):
		ci.draw_texture_rect(load(path), rect, false, Color(1, 1, 1, alpha))
		return
	WoodSign.draw_chip(ci, rect, Color(COLORS[power_name]), rect.size.x * 0.14, maxf(1.3, rect.size.x * 0.045), alpha)
	var c := rect.get_center()
	var s := rect.size.x / 32.0  # los dibujos están pensados en una grilla de 32 x 32
	var white := Color(1, 1, 1, alpha)
	var dark := Color(0.15, 0.12, 0.15, alpha)
	match power_name:
		"push":  # una flecha gorda con rayitas de velocidad
			ci.draw_rect(Rect2(c + Vector2(-5, -3.5) * s, Vector2(8, 7) * s), white)
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(2, -9) * s, c + Vector2(12, 0) * s, c + Vector2(2, 9) * s]), white)
			for i in 3:
				ci.draw_line(c + Vector2(-13 + (i % 2) * 2, -5 + i * 5) * s, c + Vector2(-7, -5 + i * 5) * s, dark, 1.8 * s)
		"wall":  # ladrillos
			for row in 4:
				var y := -11.0 + row * 5.6
				var offset := 0.0 if row % 2 == 0 else -5.0
				for col in 3:
					var x0 := maxf(-11.0, -11.0 + offset + col * 10.0)
					var x1 := minf(11.0, -11.0 + offset + col * 10.0 + 9.0)
					if x1 > x0:
						ci.draw_rect(Rect2(c + Vector2(x0, y) * s, Vector2(x1 - x0, 4.6) * s), white)
		"slow":  # un reloj
			ci.draw_circle(c, 11.0 * s, white)
			ci.draw_arc(c, 11.0 * s, 0.0, TAU, 32, dark, 2.0 * s)
			ci.draw_line(c, c + Vector2(0, -7) * s, dark, 2.0 * s)
			ci.draw_line(c, c + Vector2(5, 3) * s, dark, 2.0 * s)
			ci.draw_circle(c, 1.6 * s, dark)
