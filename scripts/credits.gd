class_name CreditsPanel
extends ColorRect
## Créditos del menú: una fila por persona (credit_row.gd, ahí dice cómo poner las redes).
## Se cierran con el botón "Back", con Esc o con un clic afuera de los papeles.

signal closed

var _back: Button


func _ready() -> void:
	visible = false
	_back = SignButton.paper_button(self, "Back", close, 40)
	_back.size = _back.get_combined_minimum_size()
	_back.position = Vector2((size.x - _back.size.x) / 2.0, 900.0)
	_arrange_rows()
	_link_focus()


func open() -> void:
	visible = true
	_back.grab_focus()


func close() -> void:
	visible = false
	closed.emit()


func _rows() -> Array[CreditRow]:
	var rows: Array[CreditRow] = []
	for child in get_children():
		if child is CreditRow:
			rows.append(child)
	return rows


func _arrange_rows() -> void:
	var column := 0.0
	var links := 0.0
	for row in _rows():
		column = maxf(column, row.text_width())
		links = maxf(links, row.links_width())
	for row in _rows():
		row.arrange(CreditRow.PADDING * 2.0 + column + links, column)


## Con el teclado se recorren las redes y "Back", sin irse a los carteles de atrás.
func _link_focus() -> void:
	var stops: Array[Button] = []
	for row in _rows():
		stops.append_array(row.buttons)
	stops.append(_back)
	for i in stops.size():
		var button := stops[i]
		var previous := button.get_path_to(stops[i - 1])
		var next := button.get_path_to(stops[(i + 1) % stops.size()])
		button.focus_neighbor_left = previous
		button.focus_neighbor_top = previous
		button.focus_previous = previous
		button.focus_neighbor_right = next
		button.focus_neighbor_bottom = next
		button.focus_next = next


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		close()


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		close()
