extends Area2D
## La meta del nivel: un lugar seguro donde el perrito se duerme (o su familia, en el último nivel).
## style: "banco" (parque), "caja" (ciudad), "agujero" (perrera), "familia" (casa).

signal reached

@export var style := "banco"
@export var member_name := ""
@export var color := Color("c98a4b")
## Dónde se duerme el perrito, respecto de la meta (negativo = antes de llegar).
@export var sleep_offset := 0.0
## Texto al llegar.
@export var end_text := "¡Llegó!"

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
	match style:
		"banco":
			draw_rect(Rect2(-40, -30, 80, 6), Color("8a5a35"))
			draw_rect(Rect2(-40, -48, 80, 5), Color("8a5a35"))
			draw_rect(Rect2(-36, -30, 5, 30), Color("5a3a22"))
			draw_rect(Rect2(31, -30, 5, 30), Color("5a3a22"))
		"caja":
			draw_colored_polygon(PackedVector2Array([Vector2(-32, 0), Vector2(-32, -40), Vector2(32, -40), Vector2(32, 0)]), Color("c79a5f"))
			draw_rect(Rect2(-28, -36, 56, 36), Color("7a5a35"))
			draw_line(Vector2(-32, -40), Vector2(-44, -52), Color("c79a5f"), 4.0)
		"agujero":
			draw_rect(Rect2(-60, -120, 120, 120), Color("50505a"))
			draw_colored_polygon(PackedVector2Array([Vector2(-22, 0), Vector2(-22, -28), Vector2(-10, -38), Vector2(10, -38), Vector2(22, -28), Vector2(22, 0)]), Color("181820"))
			draw_circle(Vector2(0, -60), 2.0 + sin(_time * 3.0), Color(1, 1, 0.8, 0.6))
		_:
			_draw_family()
	if member_name != "":
		draw_string(ThemeDB.fallback_font, Vector2(-60, -58), member_name, HORIZONTAL_ALIGNMENT_CENTER, 120, 9, Color.WHITE)


func _draw_family() -> void:
	# Casa con la familia esperando (provisorio)
	draw_rect(Rect2(10, -110, 120, 110), Color("e8b98a"))
	draw_colored_polygon(PackedVector2Array([Vector2(0, -110), Vector2(70, -150), Vector2(140, -110)]), Color("a0522d"))
	draw_rect(Rect2(55, -50, 30, 50), Color("6b3e1f"))
	# personas: mamá, papá, nene
	var people := [[Vector2(-40, 0), 48.0, Color("3b6ea5")], [Vector2(-18, 0), 54.0, Color("5a8f4a")], [Vector2(2, 0), 32.0, Color("d9534f")]]
	for i in people.size():
		var p: Array = people[i]
		var base: Vector2 = p[0]
		var h: float = p[1]
		var wave := sin(_time * 6.0 + i) * 0.5
		draw_rect(Rect2(base.x - 6, -h, 12, h * 0.6), p[2])
		draw_line(Vector2(base.x - 2, -h * 0.4), Vector2(base.x - 2, 0), Color("333"), 3.0)
		draw_line(Vector2(base.x + 2, -h * 0.4), Vector2(base.x + 2, 0), Color("333"), 3.0)
		draw_circle(Vector2(base.x, -h - 6), 6.0, Color("f1c9a5"))
		draw_line(Vector2(base.x + 6, -h + 4), Vector2(base.x + 6, -h + 4) + Vector2(10, -6).rotated(wave), p[2], 3.0)

