extends Node2D
## Cartel de madera del tutorial: título, cómo se aprieta y una frase de uno o dos renglones ("\n"). Lo crea tutorial.gd.
## El origen está en el piso, al pie del poste. Usa la madera y el poste del menú.

const GOD := preload("res://scripts/god.gd")
const BOARD := preload("res://art/ui/menu/madera_jugar.png")
const POST := preload("res://art/ui/menu/poste.png")
const BOARD_SIZE := Vector2(224, 112)
const BOARD_Y := -166.0  # centro de la madera

var id := ""
var title := ""
var text := ""
var done := false


func setup(station: Dictionary) -> void:
	id = station["id"]
	title = station["title"]
	text = station["text"]
	position = Vector2(station["sign_x"], 300)


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	draw_texture_rect(POST, Rect2(-6, BOARD_Y - 60, 12, 60 - BOARD_Y), false)
	draw_texture_rect(BOARD, Rect2(Vector2(0, BOARD_Y) - BOARD_SIZE / 2.0, BOARD_SIZE), false)
	_draw_line_centered(title, BOARD_Y - 28.0, 15)
	_draw_keys(Vector2(0, BOARD_Y - 8.0))
	var lines := text.split("\n")
	for i in lines.size():
		_draw_line_centered(lines[i], BOARD_Y + 27.0 + 13.0 * (i - (lines.size() - 1) / 2.0), 11)
	if done:
		var c := Vector2(BOARD_SIZE.x / 2.0 - 12.0, BOARD_Y - BOARD_SIZE.y / 2.0 + 8.0)
		draw_circle(c, 11.0, Color("4e9a3a"))
		draw_polyline(PackedVector2Array([c + Vector2(-5, 0), c + Vector2(-1, 4), c + Vector2(6, -5)]), Color.WHITE, 3.0)


func _draw_line_centered(line: String, y: float, font_size: int) -> void:
	var font := ThemeDB.fallback_font
	var width := font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	draw_string(font, Vector2(-width / 2.0, y), line, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, SignButton.INK)


## El gesto, animado con las mismas teclas que aparecen en los niveles.
func _draw_keys(c: Vector2) -> void:
	var t := Time.get_ticks_msec() / 1000.0
	match id:
		"push":
			for i in 3:
				GOD.draw_power_keys(self, c + Vector2((i - 1) * 56.0, 0), "push", ["A", "W", "D"][i], 18.0)
		"wall":
			for i in 3:
				GOD.draw_power_keys(self, c + Vector2((i - 1) * 56.0, 4), "wall", ["A", "W", "D"][i], 18.0)
		"slow":
			KeyCap.draw_key(self, c + Vector2(-22.0 + 9.0 * sin(t * 4.0), 0), "MOUSE", 20.0)
			GOD.draw_power_keys(self, c + Vector2(22, 0), "slow", "", 20.0)
		"pet":
			KeyCap.draw_key(self, c, "CARICIA", 17.0)
		"hold":
			KeyCap.draw_key(self, c, "CLIC", 20.0)
		_:  # agarrar y llevar
			KeyCap.draw_key(self, c + Vector2(-22.0 + 44.0 * smoothstep(0.2, 0.8, fmod(t / 1.4, 1.0)), 0), "CLIC", 20.0)
