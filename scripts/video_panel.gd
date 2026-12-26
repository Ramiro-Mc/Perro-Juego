class_name VideoPanel
extends ColorRect
## Un video encima de la pantalla, con lo de atrás oscurecido y la música del juego en pausa.
## Se cierra solo al terminar, o con un clic o Esc. Después se borra.

signal closed

const MARGIN := 40.0
const FADE := 0.25
const CLICK_DELAY := 0.6  # los clics del principio no cuentan: pueden ser de la caricia

var _player: VideoStreamPlayer
var _age := 0.0
var _closing := false


func _init(video: VideoStream, panel_size: Vector2) -> void:
	color = Color(0.08, 0.06, 0.1, 0.8)
	size = panel_size
	_player = VideoStreamPlayer.new()
	_player.stream = video
	_player.expand = true
	_player.bus = "Musica"
	_player.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_player.finished.connect(close)
	add_child(_player)


func _ready() -> void:
	GameManager.pause_music(true)
	_player.play()
	# entero y centrado, con la forma del video
	var shape := Vector2(_player.get_video_texture().get_size())
	var room := size - Vector2(MARGIN, MARGIN) * 2.0
	_player.size = shape * minf(room.x / shape.x, room.y / shape.y)
	_player.position = (size - _player.size) / 2.0
	modulate.a = 0.0
	create_tween().tween_property(self, "modulate:a", 1.0, FADE)


func _process(delta: float) -> void:
	_age += delta


func close() -> void:
	if _closing:
		return
	_closing = true
	_player.stop()
	closed.emit()
	queue_free()


func _exit_tree() -> void:
	GameManager.pause_music(false)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		if _age >= CLICK_DELAY:
			close()


## Las teclas no llegan a los carteles de atrás (Enter empezaría el juego).
func _input(event: InputEvent) -> void:
	if event is InputEventKey or event is InputEventJoypadButton or event is InputEventJoypadMotion:
		get_viewport().set_input_as_handled()
		if event.is_action_pressed("ui_cancel"):
			close()
