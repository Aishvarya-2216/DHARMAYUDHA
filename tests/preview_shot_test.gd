extends Node
## Visual verification: main menu backdrop uses GLB Rama/Ravana.
## Run windowed: godot --path . res://tests/preview_shot_test.tscn

func _ready() -> void:
	DisplayServer.window_set_size(Vector2i(1280, 720))
	var m = load("res://scenes/main_menu/main_menu.tscn").instantiate()
	add_child(m)
	await get_tree().create_timer(2.0).timeout
	print("[PREVIEW] rama is_glb=", m.rama_model != null and m.rama_model.name.begins_with("GlbVisual"),
		" ravana is_glb=", m.ravana_model != null and m.ravana_model.name.begins_with("GlbVisual"))
	var img := get_viewport().get_texture().get_image()
	img.save_png("C:/Users/aish1/AppData/Local/Temp/kilo/menu_glb.png")
	print("[SHOT] menu_glb.png ", img.get_size())
	await get_tree().create_timer(0.3).timeout
	get_tree().quit()
