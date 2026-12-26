class_name Threat
extends Area2D
## Base de todas las amenazas. Cada amenaza hace "extends Threat".
##
## - Está dormida (invisible) hasta que el perrito está a trigger_lead píxeles de su lugar. Ahí se activa.
## - Su lugar es la posición en el editor: moverla cambia dónde y cuándo aparece (ver place_from_editor).
## - side dice de dónde viene: "left", "right" o "back" (del fondo). Cada lado tiene su tecla:
##   A / D / W (o las flechas). Empujar es SOLO con teclado.
##   Las amenazas que se resuelven con el mouse (lo que cae, pozos) usan side "mouse".
## - El dios solo la puede empujar cuando está al alcance del perrito (in_reach).
## - El perrito se lastima si la toca mientras is_dangerous() es true.
##
## ARTE: si le agregás a la escena un hijo Sprite2D o AnimatedSprite2D, deja de dibujarse la forma provisoria.

## Cuántos píxeles antes de llegar a este lugar el perrito la hace aparecer (más = aparece antes).
@export var trigger_lead := 0.0
## x del nivel donde se activa (cuando el perrito llega ahí). Sale de la posición en el editor y trigger_lead.
var trigger_x := 0.0
## false = no se puede empujar (por ejemplo, el perro bravo): hay que congelarla o esquivarla.
@export var pushable := true
## true = pesada (carritos, perros bravos, guardias, autos): Empuje no la mueve, hace falta Muro.
@export var heavy := false
## Lo pesado que suena a metal contra el Muro (el perro bravo y el guardia no).
const METAL_KINDS := ["carrito", "auto", "carro"]

## Dónde esperan, fuera del nivel, las que recién se ubican al aparecer (de costado, las que caen, la camioneta).
const HIDDEN_PLACE := Vector2(-500, 300)

var side := "left"
var active := false
## Velocidad del tiempo para esta amenaza (lo pone el dios: < 1 con el poder Lento de su lado).
var slow := 1.0
var pushed := false
## Si hay varias del mismo lado, la Mano empuja primero la de mayor prioridad (la camioneta tiene -1).
var push_priority := 0
## true cuando ya salió de escena (se esconde en vez de borrarse, para poder rebobinar).
var retired := false
## Variables que se guardan para rebobinar el nivel (cada amenaza suma las suyas).
var rewind_props: Array[String] = ["active", "pushed", "retired"]


func _ready() -> void:
	add_to_group("threats")
	add_to_group("hazards")
	add_to_group("rewindable")
	visible = false


## La llama el nivel al empezar, solo para lo que está puesto en el editor (lo que crea el código no pasa por acá).
## La altura no importa: todo va al piso.
func place_from_editor(floor_y: float) -> void:
	trigger_x = position.x - trigger_lead
	position.y = floor_y


## La llama el nivel, antes de place_from_editor, para que se acerque más despacio (pace: 0.8 = tarda 1 / 0.8 veces más).
## La que se mueve también agranda trigger_lead: aparece antes y se cruza con el perrito en el mismo lugar.
func slow_down(_pace: float, _dog_speed: float) -> void:
	pass


func _physics_process(delta: float) -> void:
	if retired:
		return
	var dog_now := get_dog()
	if dog_now and dog_now.state in [dog_now.State.GOING_TO_SLEEP, dog_now.State.ASLEEP_AT_GOAL]:
		# el perrito llegó: todo lo que quedaba se va (y no aparece nada nuevo detrás de la meta)
		if active and visible:
			var tween := create_tween()
			tween.tween_property(self, "modulate:a", 0.0, 0.4)
			tween.tween_callback(retire)
		return
	if not active:
		var dog := get_dog()
		if dog and dog.global_position.x >= trigger_x and dog.is_alive() and dog.goal_x - dog.global_position.x > 180.0:
			active = true
			visible = true
			_on_activate(dog)
		return
	_update(delta * slow)
	modulate = Color(0.7, 0.85, 1.3) if slow < 1.0 else Color.WHITE
	queue_redraw()


# --- Lo que cada amenaza cambia -------------------------------------------------

func _on_activate(_dog: Node2D) -> void:
	pass


func _update(_delta: float) -> void:
	pass


## true en el momento en que lastima al perrito si lo toca.
func _dangerous_now() -> bool:
	return true


func _on_pushed() -> void:
	pass


## Dónde se ve la amenaza (para el clic y los efectos).
func visual_position() -> Vector2:
	return global_position + Vector2(0, -15)


## Cuánto más largo que lo común es de cada lado (píxeles). Las distancias al perrito se miden desde ahí.
func extra_reach() -> float:
	return 0.0


## Radio para hacerle clic.
func click_radius() -> float:
	return 30.0


func in_reach(dog_position: Vector2, reach: float) -> bool:
	return absf(global_position.x - dog_position.x) < reach + extra_reach()


## true si está a punto de lastimar al perrito (para la cámara lenta de "casi").
func about_to_hit(dog_position: Vector2) -> bool:
	return absf(global_position.x - dog_position.x) < 45.0


## true si está "al límite": casi tocando al perrito (para el huesito Al límite).
func in_close_zone(dog_position: Vector2) -> bool:
	return absf(global_position.x - dog_position.x) < 70.0 + extra_reach()


# --- Común a todas ---------------------------------------------------------------

## Sale de escena: se esconde y deja de actuar (no se borra, así el rebobinado la puede mostrar).
func retire() -> void:
	retired = true
	visible = false
	set_deferred("monitoring", false)


## true si está tan cerca que, al volver a una banderita, no daría tiempo a reaccionar.
func too_close(dog: Node2D) -> bool:
	return active and visible and not retired and not pushed and absf(global_position.x - dog.global_position.x) < 260.0 + extra_reach()


## La llama el nivel al volver a una banderita: lo que estaba encima del perrito se va.
func clear_for_retry(dog: Node2D) -> void:
	if too_close(dog):
		retire()
		active = false  # no lastima ni se puede empujar; retired evita que vuelva a aparecer


## Después de rebobinar (lo llama el nivel).
func after_rewind() -> void:
	monitoring = not retired


func is_dangerous() -> bool:
	return active and not pushed and _dangerous_now()


func can_be_pushed() -> bool:
	return active and not pushed and pushable


func push() -> void:
	pushed = true
	_on_pushed()


## Qué poder del teclado le sirve: Empuje si es liviana, Muro si es pesada.
func needed_power() -> String:
	return "wall" if heavy else "push"


## true si llegó al muro que está a wall_distance del perrito (de su lado).
func hits_wall(dog_position: Vector2, wall_distance: float) -> bool:
	return absf(global_position.x - dog_position.x) < wall_distance + 6.0 + extra_reach()


## Chocó contra el Muro: rebota (también lo pesado).
func wall_hit() -> void:
	if get("kind") in METAL_KINDS:
		GameManager.play_sound("heavy_hit")
	push()


func has_art() -> bool:
	for child in get_children():
		if child is Sprite2D or child is AnimatedSprite2D:
			return true
	return false


func get_dog() -> Node2D:
	return get_tree().get_first_node_in_group("dog")


## Dibuja un "!" (en coordenadas locales).
const WARNING := preload("res://art/ui/avisos/exclamacion.png")
const SIDE_ARROW := preload("res://art/ui/avisos/flecha_amarilla.png")

func draw_warning(local_pos: Vector2) -> void:
	var pulse := 1.0 + 0.2 * sin(Time.get_ticks_msec() / 80.0)
	var art_size := Vector2(WARNING.get_width() / float(WARNING.get_height()), 1.0) * 22.0 * pulse
	draw_texture_rect(WARNING, Rect2(local_pos - art_size / 2.0, art_size), false)


## Si la amenaza está fuera de la pantalla, dibuja una flecha en el borde avisando de qué lado viene.
func draw_offscreen_arrow() -> void:
	var canvas := get_viewport().get_canvas_transform()
	var screen_pos := canvas * global_position
	var width := get_viewport_rect().size.x
	var tip := extra_reach() * canvas.get_scale().x
	if screen_pos.x >= -tip and screen_pos.x <= width + tip:
		return
	var edge_x := 14.0 if screen_pos.x < 0.0 else width - 14.0
	var local := to_local(canvas.affine_inverse() * Vector2(edge_x, screen_pos.y - 20))
	var dir := -1.0 if screen_pos.x < 0.0 else 1.0
	draw_set_transform(local, 0.0, Vector2(-dir, 1.0))  # el dibujo apunta a la izquierda
	draw_texture_rect(SIDE_ARROW, Rect2(-10.0, -11.0, 21.0, 22.0), false)
	draw_set_transform(Vector2.ZERO)
	draw_warning(local + Vector2(-22 * dir, 0))
