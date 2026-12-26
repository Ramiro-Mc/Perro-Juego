class_name Family
extends Node2D
## La familia de Corki saludando (2 dibujos por persona). Los pies van en y = 0. La usa la pantalla final (ending.gd).

## Cada uno: sus dos dibujos y dónde se para.
const PEOPLE := [
	[preload("res://art/objetos/papa_1.png"), preload("res://art/objetos/papa_2.png"), 58.0],
	[preload("res://art/objetos/mama_1.png"), preload("res://art/objetos/mama_2.png"), 20.0],
	[preload("res://art/objetos/nene_1.png"), preload("res://art/objetos/nene_2.png"), -17.0],
]
const ART_SCALE := 0.2375
## Segundos que dura cada dibujo del saludo.
const WAVE_TIME := 0.34

var _time := 0.0


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


func _draw() -> void:
	for i in PEOPLE.size():  # cada uno saluda a su ritmo
		_draw_standing(PEOPLE[i][int(_time / (WAVE_TIME + i * 0.05) + i * 0.6) % 2], PEOPLE[i][2])


func _draw_standing(art: Texture2D, x: float) -> void:
	var size := art.get_size() * ART_SCALE
	draw_texture_rect(art, Rect2(x - size.x / 2.0, -size.y + 1.0, size.x, size.y), false)
