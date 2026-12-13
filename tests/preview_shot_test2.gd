extends Node
## Visual verification: character-select previews use GLB fighters.
## Run windowed: godot --path . res://tests/preview_shot_test2.tscn

func _ready() -> void:
	DisplayServer.window_set_size(Vector2i(1280, 720))
	Game.pending_mode = "cpu"
	var m = load("res://scenes/ui/character_select.tscn").instantiate()
	add_child(m)
	await get_tree().create_timer(2.0).timeout
	var p1_glb := false
	var p2_glb := false
	for c in m.preview1.get_children():
		p1_glb = c.name.begins_with("GlbVisual")
	for c in m.preview2.get_children():
		p2_glb = c.name.begins_with("GlbVisual")
	print("[PREVIEW] p1_glb=", p1_glb, " p2_glb=", p2_glb, " p1=", m.sel_p1, " p2=", m.sel_p2)
	var img := get_viewport().get_texture().get_image()
	img.save_png("C:/Users/aish1/AppData/Local/Temp/kilo/select_glb.png")
	print("[SHOT] select_glb.png ", img.get_size())
	await get_tree().create_timer(0.3).timeout
	get_tree().quit()
