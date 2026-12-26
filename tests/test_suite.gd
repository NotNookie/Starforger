class_name TestSuite
extends Node
## Base for test files. Every method starting with "test_" runs by itself.

var failures: PackedStringArray = []
var check_count: int = 0


func check(condition: bool, message: String) -> void:
	check_count += 1
	if not condition:
		failures.append(message)


func check_equal(actual: Variant, expected: Variant, message: String) -> void:
	check(actual == expected, "%s (expected %s, got %s)" % [message, expected, actual])
