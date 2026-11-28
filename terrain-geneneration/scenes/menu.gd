extends Node3D

@onready var fbm_texture: SubViewport = %FBMTexture
@onready var simple_texture: SubViewport = %SimpleTexture

func _on_save_button_pressed() -> void:
	var img = fbm_texture.get_texture().get_image()
	
	var file_name = "height_map"
	var file_path = OS.get_system_dir(OS.SYSTEM_DIR_PICTURES)
	var full_path = file_path + "/" + file_name + ".png"
	
	var i = 1
	while FileAccess.file_exists(full_path):
		full_path = file_path + "/" + file_name + "(" + str(i) + ").png"
		i += 1
	
	img.save_png(full_path)
	print("Saved image to ", full_path)
