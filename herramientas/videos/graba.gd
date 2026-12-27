extends SceneTree
## Arranca una toma: godot --path . -s herramientas/videos/graba.gd --write-movie x.avi -- res://herramientas/videos/video_1.gd
func _initialize() -> void:
	await process_frame
	root.add_child(load(OS.get_cmdline_user_args()[0]).new())
