class_name PowerIcon
extends Control
## Ficha de un poder del teclado para el HUD: el dibujo del poder y, en la esquina, cómo se aprieta
## (Empuje: x2, dos toques; Muro: tecla con barra, mantener; Lento: E). La sombra que se va achicando es la recarga.
##
## ARTE: res://art/ui/poderes/<nombre>.png (empuje, muro, lento; cuadrado, 256 x 256).

const ART := {
	"push": preload("res://art/ui/poderes/empuje.png"),
	"wall": preload("res://art/ui/poderes/muro.png"),
	"slow": preload("res://art/ui/poderes/lento.png"),
}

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
	if cooldown_left <= 0.0:
		pop()  # terminó de recargar
	cooldown = cooldown_left
	queue_redraw()


func _draw() -> void:
	var side := size.x
	var card := Rect2(Vector2.ZERO, Vector2(side, side)).grow(-1.0 + 3.0 * sin(_pop * PI * 3.0) * _pop)
	if _pop > 0.0 and not selected:  # listo de nuevo: un destello atrás
		WoodSign.draw_chip(self, card.grow(4.0), Color("ffcf4d", _pop), 7.0, 0.0)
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
	ci.draw_texture_rect(ART[power_name], rect, false, Color(1, 1, 1, alpha))
