extends TestSuite

const Result = StarLinkPuzzle.LinkResult

## Two patterns that share star 1.
var _patterns: Array[Array] = [[Vector2i(0, 1), Vector2i(2, 1)], [Vector2i(1, 3), Vector2i(3, 4)]]
var _puzzle: StarLinkPuzzle = StarLinkPuzzle.new(_patterns)


func test_link_works_in_both_directions() -> void:
	check_equal(_puzzle.try_link(1, 0), Result.CORRECT, "backwards link")
	check_equal(_puzzle.try_link(0, 1), Result.REPEATED, "same link again")


func test_wrong_link_does_not_stay() -> void:
	check_equal(_puzzle.try_link(0, 2), Result.WRONG, "wrong link")
	check(not _puzzle.is_linked(0), "wrong link was kept")
	check_equal(_puzzle.try_link(0, 1), Result.CORRECT, "right link afterwards")


func test_first_finished_pattern_wins() -> void:
	_puzzle.try_link(0, 1)
	_puzzle.try_link(3, 4)
	check(not _puzzle.is_solved(), "half of each pattern counted as solved")
	_puzzle.try_link(1, 3)
	check_equal(_puzzle.finished_pattern(), 1, "finished pattern")
