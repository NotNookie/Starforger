extends TestSuite

const Kind = PartData.Kind

var _grid: AssemblyGrid = AssemblyGrid.new(Vector2i(5, 5))


func _part(kind: Kind, cells: Array[Vector2i]) -> PartData:
	var part := PartData.new()
	part.kind = kind
	part.cells = cells
	return part


func _bar(kind: Kind) -> PartData:
	return _part(kind, [Vector2i(0, 0), Vector2i(0, 1)])


func test_rejects_overlap_and_outside() -> void:
	check(_grid.place(_bar(Kind.HEAD), Vector2i(0, 0)), "first part should fit")
	check(not _grid.place(_bar(Kind.HANDLE), Vector2i(0, 1)), "overlap allowed")
	check(not _grid.place(_bar(Kind.HANDLE), Vector2i(3, 4)), "outside allowed")


func test_rotation_turns_bar_sideways_and_back() -> void:
	var sideways := AssemblyGrid.rotated_cells(_bar(Kind.HANDLE), 1)
	check(Vector2i(0, 0) in sideways and Vector2i(1, 0) in sideways, "bar is not sideways")
	var part := _part(Kind.HEAD, [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1)])
	check_equal(AssemblyGrid.rotated_cells(part, 4), part.cells, "four turns")


func test_remove_frees_the_cells() -> void:
	_grid.place(_bar(Kind.HEAD), Vector2i(2, 2))
	check(_grid.remove_at(Vector2i(2, 3)), "nothing removed")
	check(_grid.can_place(_bar(Kind.HANDLE), Vector2i(2, 2)), "cells still blocked")


func test_finished_needs_a_head_a_handle_and_contact() -> void:
	check(not _grid.is_finished(), "empty grid is finished")
	_grid.place(_bar(Kind.HEAD), Vector2i(0, 0))
	check(not _grid.is_finished(), "finished without a handle")
	_grid.place(_bar(Kind.HANDLE), Vector2i(2, 0))
	check(not _grid.is_finished(), "finished with a gap")
	_grid.remove_at(Vector2i(2, 0))
	_grid.place(_bar(Kind.HANDLE), Vector2i(0, 2))
	check_equal(_grid.problem(), "", "finished weapon")


func test_limits_heads_and_fittings() -> void:
	_grid.place(_bar(Kind.HEAD), Vector2i(0, 0))
	check(not _grid.can_place(_bar(Kind.HEAD), Vector2i(1, 0)), "second head allowed")
	var fitting := _bar(Kind.FITTING)
	_grid.place(fitting, Vector2i(1, 0))
	check(not _grid.can_place(fitting, Vector2i(2, 0)), "same fitting twice")
	_grid.place(_bar(Kind.FITTING), Vector2i(2, 0))
	check(not _grid.can_place(_bar(Kind.FITTING), Vector2i(3, 0)), "too many fittings")
	check_equal(_grid.fittings().size(), 2, "fittings on the grid")
