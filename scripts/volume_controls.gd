class_name VolumeControls
extends GridContainer
## Dos barras de volumen (música y efectos). Se usan en la pausa y en el menú.


func _init(font_size := 12) -> void:
	columns = 2
	add_theme_constant_override("h_separation", 10)
	add_theme_constant_override("v_separation", 6)
	for pair in [["Música", "musica", GameManager.music_volume], ["Efectos", "efectos", GameManager.sfx_volume]]:
		var label := Label.new()
		label.text = pair[0]
		label.add_theme_font_size_override("font_size", font_size)
		add_child(label)
		var slider := HSlider.new()
		slider.min_value = 0.0
		slider.max_value = 1.0
		slider.step = 0.05
		slider.value = pair[2]
		slider.custom_minimum_size = Vector2(140, 16)
		slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var kind: String = pair[1]
		slider.value_changed.connect(func(v):
			GameManager.set_volume(kind, v)
			if kind == "efectos":
				GameManager.play_sound("hand_push"))
		add_child(slider)
