extends Node
## Runs every suite and quits. Exit code 1 means something failed.

const SUITES: Array[Script] = [
	preload("res://tests/suites/test_star_link_puzzle.gd"),
	preload("res://tests/suites/test_shape_puzzle.gd"),
	preload("res://tests/suites/test_forge_steps.gd"),
	preload("res://tests/suites/test_spark_trail.gd"),
	preload("res://tests/suites/test_weapon_assembly.gd"),
	preload("res://tests/suites/test_weapon_judge.gd"),
	preload("res://tests/suites/test_progress.gd"),
	preload("res://tests/suites/test_content.gd"),
	preload("res://tests/suites/test_full_loop.gd"),
	preload("res://tests/suites/test_audio.gd"),
	preload("res://tests/suites/test_vault.gd"),
]
const TEST_SAVE_PATH: String = "user://test_save.json"
const TEST_SETTINGS_PATH: String = "user://test_settings.cfg"


func _ready() -> void:
	# Never touch the real save file.
	SaveManager.save_path = TEST_SAVE_PATH
	AudioManager.settings_path = TEST_SETTINGS_PATH
	var test_count := 0
	var failed_count := 0
	for script in SUITES:
		for method in script.get_script_method_list():
			if not method.name.begins_with("test_"):
				continue
			SaveManager.progress = Progress.new()
			var suite: TestSuite = script.new()
			add_child(suite)
			await suite.call(method.name)
			test_count += 1
			if suite.check_count == 0:
				suite.failures.append("Ran no checks. It probably crashed, see the errors above.")
			if not suite.failures.is_empty():
				failed_count += 1
				printerr("FAIL %s %s" % [script.resource_path.get_file(), method.name])
				for failure in suite.failures:
					printerr("     %s" % failure)
			suite.queue_free()
	for path: String in [TEST_SAVE_PATH, TEST_SETTINGS_PATH]:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)
	print("%d tests, %d failed" % [test_count, failed_count])
	await AudioManager.shutdown(1 if failed_count > 0 else 0)
