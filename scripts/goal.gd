extends Area2D
## La meta del nivel: un lugar seguro donde el perrito se duerme (o su familia, en el último nivel).
## style: "banco" (parque), "caja" (ciudad), "agujero" (perrera), "familia" (casa).

signal reached

const BENCH := preload("res://art/objetos/banco.png")
const BOX_BACK := preload("res://art/objetos/caja_fondo.png")
const BOX_FRONT := preload("res://art/objetos/caja_frente.png")
const HOLE := preload("res://art/objetos/agujero.png")
const ART_SCALE := 0.2375
## Cuánto sube el perrito al meterse en la caja.
const BOX_FLOOR := 15.0

@export var style := "banco"
@export var member_name := ""
@export var color := Color("c98a4b")
## Dónde se duerme el perrito, respecto de la meta (negativo = antes de llegar).
@export var sleep_offset := 0.0
## Texto al llegar.
@export var end_text := "Made it!"

var _done := false
var _time := 0.0


func _ready() -> void:
	area_entered.connect(_on_area_entered)
	if style == "caja":
		# el frente de la caja va por delante del perrito, así queda adentro
		var front := Node2D.new()
		front.z_index = 4
		front.draw.connect(func() -> void: _draw_art(BOX_FRONT, 0.0, front))
		add_child(front)


func _on_area_entered(area: Area2D) -> void:
	if _done or not area.is_in_group("dog") or not area.is_alive():
		return
	_done = true
	if style == "caja":
		# se sube al fondo de la caja, para que se lo vea dormir por encima del frente
		create_tween().tween_property(area, "position:y", area.position.y - BOX_FLOOR, 0.35).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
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
			draw_texture_rect(BENCH, Rect2(-50, -55.5, 100, 56.5), false)
		"caja":
			_draw_art(BOX_BACK, 0.0)
		"agujero":
			_draw_art(HOLE, 0.0)
		_:
			_draw_family()
	if member_name != "":
		draw_string(ThemeDB.fallback_font, Vector2(-60, -58), member_name, HORIZONTAL_ALIGNMENT_CENTER, 120, 9, Color.WHITE)


## Dibuja la imagen centrada en x y apoyada en el piso.
func _draw_art(art: Texture2D, x: float, canvas: CanvasItem = self) -> void:
	var size := art.get_size() * ART_SCALE
	canvas.draw_texture_rect(art, Rect2(x - size.x / 2.0, -size.y + 1.0, size.x, size.y), false)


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

