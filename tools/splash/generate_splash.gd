extends SceneTree

## Rasterises tools/splash/splash.svg into the boot splash image.
## Run from the project root:
##   godot --headless --path . --script res://tools/splash/generate_splash.gd

const SOURCE := "res://tools/splash/splash.svg"
const TARGET := "res://assets/splash/splash.png"


func _init() -> void:
	var svg := FileAccess.get_file_as_string(SOURCE)
	if svg.is_empty():
		push_error("Could not read %s." % SOURCE)
		quit(1)
		return
	var image := Image.new()
	var error := image.load_svg_from_string(svg)
	if error != OK:
		push_error("Could not rasterise %s: %s." % [SOURCE, error_string(error)])
		quit(1)
		return
	DirAccess.make_dir_recursive_absolute(TARGET.get_base_dir())
	error = image.save_png(TARGET)
	if error != OK:
		push_error("Could not save %s: %s." % [TARGET, error_string(error)])
		quit(1)
		return
	print("Saved %s (%d x %d)." % [TARGET, image.get_width(), image.get_height()])
	quit()
