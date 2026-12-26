extends Area2D
## La meta del nivel: un lugar seguro donde el perrito se duerme.
## style: "banco" (parque), "caja" (ciudad), "agujero" (perrera), "familia" (su casa, en el último nivel).

signal reached

const BENCH := preload("res://art/objetos/banco.png")
const BOX_BACK := preload("res://art/objetos/caja_fondo.png")
const BOX_FRONT := preload("res://art/objetos/caja_frente.png")
const HOLE := preload("res://art/objetos/agujero.png")
const HOUSE := preload("res://art/objetos/casa.png")
const ART_SCALE := 0.2375
## La casa va más grande que lo demás, para que la puerta quede proporcional al perrito.
const HOUSE_SCALE := 0.475
## El escalón gris de la puerta (en píxeles del juego): medio ancho y alto. Cambia junto con HOUSE_SCALE.
const STEP_HALF_WIDTH := 48.0
const STEP_HEIGHT := 11.0
## Cuánto sube el perrito al meterse en la caja.
const BOX_FLOOR := 15.0
## Desde qué distancia del borde de la caja el perrito pasa a dibujarse detrás del frente.
const BOX_ENTER := 40.0

@export var style := "banco"
@export var color := Color("c98a4b")
## Dónde gana el perrito, respecto de la meta (negativo = antes de llegar). Se duerme ahí mismo; en la casa, sigue hasta la puerta.
@export var sleep_offset := 0.0
## Texto al llegar.
@export var end_text := "Made it!"

var _done := false
var _time := 0.0
var _front: Node2D = null


func _ready() -> void:
	area_entered.connect(_on_area_entered)
	_go_behind.call_deferred()


## Le dice al perrito hasta dónde camina y dónde se acuesta. En la casa sube el escalón y se duerme en la puerta.
func guide(dog: Node2D) -> void:
	dog.goal_x = position.x + sleep_offset
	if style == "familia":
		dog.bed_x = position.x
		dog.step_x = position.x - STEP_HALF_WIDTH
		dog.step_height = STEP_HEIGHT


## La meta se dibuja detrás de todo lo demás del nivel, esté donde esté en la escena: si no, taparía las amenazas
## que vienen de ese lado.
func _go_behind() -> void:
	var world := get_parent()
	world.move_child(self, 0)
	if style == "caja":
		# el frente de la caja tapa al perrito cuando se mete, pero no a las amenazas
		_front = Node2D.new()
		_front.position = position
		_front.draw.connect(func() -> void: _draw_art(BOX_FRONT, 0.0, _front))
		world.add_child(_front)
		world.move_child(_front, 1)


## Al llegar a la caja, el perrito pasa a dibujarse entre el fondo y el frente (si se rebobina, vuelve adelante).
func _sort_dog() -> void:
	var dog := get_tree().get_first_node_in_group("dog") as Node2D
	if dog == null or dog.get_parent() != get_parent():
		return
	var entering := dog.position.x > position.x - BOX_FRONT.get_width() * ART_SCALE / 2.0 - BOX_ENTER
	if entering and dog.get_index() > _front.get_index():
		get_parent().move_child(dog, _front.get_index())
	elif not entering and dog.get_index() < _front.get_index():
		get_parent().move_child(dog, -1)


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
	if _front != null:
		_sort_dog()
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
		"familia":
			_draw_art(HOUSE, 0.0, self, HOUSE_SCALE)


## Dibuja la imagen centrada en x y apoyada en el piso.
func _draw_art(art: Texture2D, x: float, canvas: CanvasItem = self, art_scale := ART_SCALE) -> void:
	var size := art.get_size() * art_scale
	canvas.draw_texture_rect(art, Rect2(x - size.x / 2.0, -size.y + 1.0, size.x, size.y), false)

