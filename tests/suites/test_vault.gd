extends TestSuite
## Ideas in the vault must keep working, so they can come back.


func test_fog_power_screen_still_works() -> void:
	var material := GameSession.library.materials[0]
	GameSession.material = material
	var screen: Control = preload("res://vault/fog_power/fog_power_screen.tscn").instantiate()
	add_child(screen)
	await get_tree().process_frame
	var puzzle: FogPuzzle = screen.get_node("%FogPuzzle")
	var picture := material.sky.pictures[1]
	for link in picture.links:
		puzzle.try_link(link.x, link.y)
	var button: Button = screen.get_node("%ContinueButton")
	check(not button.disabled, "the puzzle did not finish")
	button.pressed.emit()
	check_equal(GameSession.power, picture.power, "power")
	GameSession.go_to_title()
