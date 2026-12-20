extends Area2D
## La meta: un miembro de la familia del perrito. Cuando el perrito llega, se gana el nivel.

signal reached

@export var member_name := "su hermanito"
@export var color := Color("c98a4b")

var _done := false
var _time := 0.0


func _ready() -> void:
	area_entered.connect(_on_area_entered)


func _on_area_entered(area: Area2D) -> void:
	if _done or not area.is_in_group("dog") or not area.is_alive():
		return
	_done = true
	reached.emit()


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


func _draw() -> void:
	for child in get_children():
		if child is Sprite2D or child is AnimatedSprite2D:
			return
	# Perro provisorio (un circulito con orejas) que mueve la cola
	var wag := sin(_time * 10.0) * 0.6
	draw_line(Vector2(-10, -8), Vector2(-10, -8) + Vector2(-8, -4).rotated(wag), color.darkened(0.3), 3.0)
	draw_set_transform(Vector2(0, -8), 0.0, Vector2(1.0, 0.7))
	draw_circle(Vector2.ZERO, 11.0, color)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	draw_circle(Vector2(9, -16), 7.0, color)
	draw_circle(Vector2(5, -22), 3.0, color.darkened(0.3))
	draw_circle(Vector2(15, -15), 2.0, Color.BLACK)
	draw_string(ThemeDB.fallback_font, Vector2(-50, -30), member_name, HORIZONTAL_ALIGNMENT_CENTER, 100, 9, Color.WHITE)
