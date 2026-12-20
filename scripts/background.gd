extends Node2D
## Fondo provisorio de ciudad dibujado por código (cielo, casas, vereda y calle).
## Cuando estén los dibujos: borrá este nodo y poné Sprite2D dentro de nodos Parallax2D.

@export var length := 3000.0
@export var ground_y := 300.0
@export var sky_color := Color("9fd3f0")
@export var far_color := Color("b8c7d9")
@export var near_colors: Array[Color] = [Color("e8b98a"), Color("d98f7a"), Color("c9d6a3"), Color("f0d58c")]
@export var sidewalk_color := Color("d8cdb0")
@export var street_color := Color("4a4a55")


func _draw() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	draw_rect(Rect2(-400, -200, length + 800, ground_y + 200), sky_color)
	# edificios lejanos
	var x := -400.0
	while x < length + 400:
		var w := rng.randf_range(50, 90)
		var h := rng.randf_range(80, 170)
		draw_rect(Rect2(x, ground_y - 40 - h, w, h), far_color)
		x += w + rng.randf_range(0, 20)
	# casas cercanas
	x = -400.0
	while x < length + 400:
		var w := rng.randf_range(90, 140)
		var h := rng.randf_range(70, 120)
		var c: Color = near_colors[rng.randi() % near_colors.size()]
		var base := ground_y - 22
		draw_rect(Rect2(x, base - h, w, h), c)
		draw_colored_polygon(PackedVector2Array([Vector2(x - 6, base - h), Vector2(x + w / 2, base - h - 30), Vector2(x + w + 6, base - h)]), c.darkened(0.35))
		draw_rect(Rect2(x + w / 2 - 10, base - 34, 20, 34), c.darkened(0.45))  # puerta
		draw_rect(Rect2(x + 12, base - h + 18, 22, 18), Color("cfe8f5"))  # ventana
		draw_rect(Rect2(x + w - 34, base - h + 18, 22, 18), Color("cfe8f5"))
		x += w + rng.randf_range(30, 80)
	# vereda y calle
	draw_rect(Rect2(-400, ground_y - 22, length + 800, 22), sidewalk_color)
	draw_rect(Rect2(-400, ground_y, length + 800, 80), street_color)
	var dash := -400.0
	while dash < length + 400:
		draw_rect(Rect2(dash, ground_y + 30, 30, 4), Color("f2e69a"))
		dash += 60.0
