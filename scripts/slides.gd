extends Control
## Muestra un grupo de slides de historia (ver story.gd). Clic o cualquier tecla: siguiente. Esc: saltear.

@onready var picture: TextureRect = $Picture
@onready var placeholder: Label = $Placeholder
@onready var text_label: Label = $TextPanel/Text
@onready var hint: Label = $Hint

var _slides: Array = []
var _index := 0
var _group := ""
var _busy := false


func _ready() -> void:
	GameManager.play_music("historia")
	# el texto va sobre madera, como el resto del juego
	var panel: PanelContainer = $TextPanel
	var margins := StyleBoxEmpty.new()
	margins.content_margin_left = 18.0
	margins.content_margin_right = 18.0
	margins.content_margin_top = 9.0
	margins.content_margin_bottom = 9.0
	panel.add_theme_stylebox_override("panel", margins)
	panel.draw.connect(func(): WoodSign.draw_wood(panel, Rect2(Vector2.ZERO, panel.size)))
	text_label.add_theme_color_override("font_color", SignButton.INK)
	hint.offset_left = hint.offset_right
	hint.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	WoodSign.back_label(hint, Vector4(8, 3, 8, 3))
	_group = GameManager.current_slides
	_slides = Story.SLIDES.get(_group, [])
	if _slides.is_empty():
		GameManager.next_step.call_deferred()
		return
	_show(0)


func _show(index: int) -> void:
	_index = index
	var slide: Dictionary = _slides[index]
	# la ilustración puede ser .png o .jpg (las de las slides van en 1920x1080)
	var path := "res://art/slides/%s_%d.png" % [_group, index + 1]
	if not ResourceLoader.exists(path):
		path = path.get_basename() + ".jpg"
	if ResourceLoader.exists(path):
		picture.texture = load(path)
		placeholder.visible = false
	else:
		picture.texture = null
		placeholder.visible = true
		placeholder.text = "[ Illustration %s_%d.png ]\n%s" % [_group, index + 1, slide["art"]]
	text_label.text = slide["text"]
	hint.text = "Click or press any key to continue  ·  Esc to skip  (%d/%d)" % [index + 1, _slides.size()]
	modulate.a = 0.0
	var tween := create_tween()
	tween.tween_property(self, "modulate:a", 1.0, 0.35)


func _unhandled_input(event: InputEvent) -> void:
	if _busy:
		return
	var pressed: bool = (event is InputEventKey and event.pressed and not event.echo) or (event is InputEventMouseButton and event.pressed)
	if not pressed:
		return
	if event.is_action_pressed("back_to_menu"):
		_finish()
	elif _index + 1 < _slides.size():
		_show(_index + 1)
	else:
		_finish()


func _finish() -> void:
	_busy = true
	var tween := create_tween()
	tween.tween_property(self, "modulate:a", 0.0, 0.3)
	tween.tween_callback(GameManager.next_step)
