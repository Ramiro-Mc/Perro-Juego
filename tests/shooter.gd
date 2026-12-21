extends Node
## Saca capturas en tiempos (reales) dados. Usa el bot en modo "perfect".
@export var level := 0
@export var times: Array[float] = []
@export var prefix := "s"
@export var mode := "perfect"
@export var control_mode := "normal"
## Enseñanzas que se dan por vistas (para sacar capturas sin la cámara lenta del tutorial).
@export var pre_learned: Array[String] = []
var t := 0.0
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	GameManager.control_mode = control_mode
	var bot = preload("res://tests/bot_niveles.gd").new()
	bot.mode = mode
	get_tree().root.add_child.call_deferred(bot)
	var snap = preload("res://tests/snap.gd").new()
	snap.times = times
	snap.prefix = prefix
	get_tree().root.add_child.call_deferred(snap)
	GameManager.load_level.call_deferred(level)
	for k in pre_learned:
		GameManager.learned[k] = true
