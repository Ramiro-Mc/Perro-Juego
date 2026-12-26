class_name MenuDog
extends TextureRect
## El perrito dormido del menú se puede acariciar: pasándole el mouse por encima le salen corazones
## y, si la caricia dura `pet_seconds` seguidos, avisa para que el menú muestre el video sorpresa.

signal petted_enough

## Cuánto hay que acariciarlo, sin cortes largos.
@export var pet_seconds := 10.0
## Si la mano se queda quieta (o se va) más de esto, la cuenta vuelve a empezar.
@export var max_pause := 0.8
## Video sorpresa. Tiene que ser .ogv (Ogg Theora), el único formato que Godot reproduce.
@export var video: VideoStream

const DOG := preload("res://scripts/dog.gd")
const HAND := preload("res://art/cursor/acariciar.png")
const HAND_HOTSPOT := Vector2(25, 24)  # el mismo que en god.gd
## Una forma de cursor que el juego no usa: así la mano aparece solo encima del perrito.
const HAND_SHAPE := Input.CURSOR_HELP
const BODY := Rect2(0.0, 0.37, 1.0, 0.63)  # dónde está el perrito adentro del dibujo (de 0 a 1)
const HEART_EVERY := 0.3
const SOUND_EVERY := 3.0  # segundos entre un sonidito y otro mientras lo acarician
const HEART_LIFE := 1.2  # como en el nivel
const HEART_RISE := 110.0
const HEART_SCALE := 5.0

var _petted := 0.0
var _still := INF  # segundos desde el último movimiento sobre el perrito
var _next_heart := 0.0
var _next_sound := 0.0
var _hand := Vector2.ZERO
var _hearts: Array[Dictionary] = []  # {"pos", "age"}


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_HELP
	Input.set_custom_mouse_cursor(HAND, HAND_SHAPE, HAND_HOTSPOT)


func _exit_tree() -> void:
	Input.set_custom_mouse_cursor(null, HAND_SHAPE)


## Solo el óvalo donde está dibujado, no el aire de alrededor.
func _has_point(point: Vector2) -> bool:
	var body := Rect2(BODY.position * size, BODY.size * size)
	return ((point - body.get_center()) / (body.size / 2.0)).length() <= 1.0


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and event.relative != Vector2.ZERO and _has_point(event.position):
		_hand = event.position
		_still = 0.0


func _process(delta: float) -> void:
	_still += delta
	if _still <= max_pause:
		_petted += delta
		_next_heart -= delta
		_next_sound -= delta
		if _next_sound <= 0.0:
			_next_sound = SOUND_EVERY
			GameManager.play_sound("dog_calm")
		if _next_heart <= 0.0:
			_next_heart = HEART_EVERY
			_hearts.append({"pos": _hand + Vector2(randf_range(-45, 45), -35), "age": 0.0})
	else:
		_petted = 0.0
		_next_heart = 0.0
		_next_sound = maxf(0.0, _next_sound - delta)
	if not _hearts.is_empty():
		for heart in _hearts:
			heart.age += delta
		_hearts = _hearts.filter(func(heart): return heart.age < HEART_LIFE)
		queue_redraw()
	if _petted >= pet_seconds:
		_petted = 0.0
		_still = INF
		petted_enough.emit()


func _draw() -> void:
	for heart in _hearts:
		var t: float = heart.age / HEART_LIFE
		var grow := minf(1.0, t * 6.0) * minf(1.0, (1.0 - t) * 4.0)  # aparece y se va achicándose
		draw_set_transform(heart.pos + Vector2(sin(t * 5.0) * 8.0, -HEART_RISE * t), 0.0, Vector2.ONE * maxf(grow, 0.01) * HEART_SCALE)
		DOG.draw_heart(self, Vector2.ZERO)
	draw_set_transform(Vector2.ZERO)
