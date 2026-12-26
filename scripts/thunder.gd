extends Node2D
## Trueno o relámpago puesto a mano: cae cuando el perrito llega a este lugar del nivel.
## Arrastrarlo en el editor cambia cuándo cae (45 píxeles = 1 segundo caminando) y Ctrl+D agrega otro.
## La altura no importa. Cae una sola vez; si el nivel rebobina a antes, vuelve a caer.
##
## - thunder.tscn (rayo amarillo): ilumina todo y el trueno asusta al perrito.
## - lightning.tscn (rayo celeste): solo ilumina.
##
## Lo que se ve de la escena es la marca para el editor: en el juego no aparece.

signal struck

## true = trueno, asusta al perrito. false = relámpago, solo ilumina.
@export var scares := true
## Cuánto antes del trueno se ve el rayo (segundos): es el aviso.
@export var warning_time := 0.7

var _fallen := false
var _thunder_in := 0.0
var rewind_props: Array[String] = ["_fallen", "_thunder_in"]


func _ready() -> void:
	add_to_group("thunders")
	add_to_group("rewindable")
	visible = false


func _physics_process(delta: float) -> void:
	var dog := get_tree().get_first_node_in_group("dog")
	if dog == null:
		return
	if not _fallen:
		# el rayo sale un poco antes, para que el trueno lo asuste justo acá
		if dog.is_walking() and dog.global_position.x >= global_position.x - dog.walk_speed * warning_time:
			_fallen = true
			_thunder_in = warning_time
			GameManager.play_sound("lightning")
			struck.emit()
	elif _thunder_in > 0.0:
		_thunder_in -= delta
		if _thunder_in <= 0.0 and scares:
			GameManager.play_sound("thunder")
			dog.scare()
