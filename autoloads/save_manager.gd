extends Node
## Keeps the player's progress on disk as JSON.
##
## JSON, not .tres: loading a .tres can run code, so it is unsafe for files
## players can edit or share.

var save_path: String = "user://save.json"
var progress: Progress = Progress.new()


func _ready() -> void:
	load_progress()


func save_progress() -> void:
	var file := FileAccess.open(save_path, FileAccess.WRITE)
	if file == null:
		push_error("Could not save: %s" % error_string(FileAccess.get_open_error()))
		return
	file.store_string(JSON.stringify(progress.to_dict(), "\t"))


func load_progress() -> void:
	progress = Progress.new()
	if not FileAccess.file_exists(save_path):
		return
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(save_path))
	if data is Dictionary:
		progress = Progress.from_dict(data)
	else:
		push_warning("The save file is damaged. Starting fresh.")
