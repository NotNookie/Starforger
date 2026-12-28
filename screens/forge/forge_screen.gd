extends Control
## Waits for a weapon and a material from the sidebar, then the player heats, pours and hammers it.
## The material decides which powers can be made next. Each step adds to the quality.

signal step_started(index: int)
signal step_scored(score: float)

const RECAP_SECONDS: float = 1.5

## One score for each finished step.
var _step_scores: Array[float] = []

@onready var _title: Label = %Title
@onready var _work: VBoxContainer = %Work
@onready var _instruction_label: Label = %InstructionLabel
@onready var _heat_board: HeatBoard = %HeatBoard
@onready var _pour_board: PourBoard = %PourBoard
@onready var _spark_board: SparkBoard = %SparkBoard
@onready var _result_label: Label = %ResultLabel


func preview(item: BlueprintData) -> void:
	if GameSession.blueprint != null:
		return
	%Preview.visible = item != null
	_title.text = item.display_name if item != null else "Choose a weapon from the shelf"
	if item != null:
		%PreviewArt.texture = item.preview_texture()
		%PreviewText.text = item.description


func _ready() -> void:
	_heat_board.finished.connect(_finish_step)
	_heat_board.tapped.connect(EventBus.heat_tapped.emit)
	_pour_board.star_filled.connect(_on_star_filled)
	_pour_board.finished.connect(_finish_step)
	_spark_board.changed.connect(_on_sparks_changed)
	_spark_board.spark_linked.connect(EventBus.forge_struck.emit.bind(1.0))
	_spark_board.spark_missed.connect(EventBus.spark_missed.emit)
	_spark_board.fake_spark_touched.connect(EventBus.fake_spark_touched.emit)
	_spark_board.finished.connect(_finish_step)
	GameSession.pick_made.connect(_on_pick_made)
	if GameSession.extra_head != null:
		# The weapon and the material are picked already.
		_on_pick_made()


func _on_pick_made() -> void:
	%Preview.hide()
	if GameSession.material == null:
		_title.text = "Choose a material from the shelf"
		return
	_work.show()
	_begin_step()


func _begin_step() -> void:
	var step := _current_step()
	_title.text = step.display_name
	_instruction_label.tooltip_text = step.instruction
	_result_label.remove_theme_color_override("font_color")
	match step.kind:
		ForgeStepData.Kind.HEAT:
			_instruction_label.text = "Tap when the lights meet."
		ForgeStepData.Kind.POUR:
			_instruction_label.text = "Hold and drag the mold to tilt. Release to level it. A / D tilt, Space brakes."
		ForgeStepData.Kind.SPARKS:
			_instruction_label.text = "Hold and follow the gold stars. Avoid blue circles."
	step_started.emit(_step_scores.size())
	_heat_board.visible = step.kind == ForgeStepData.Kind.HEAT
	_pour_board.visible = step.kind == ForgeStepData.Kind.POUR
	_spark_board.visible = step.kind == ForgeStepData.Kind.SPARKS
	match step.kind:
		ForgeStepData.Kind.HEAT:
			_result_label.text = ""
			_heat_board.start(step, GameSession.material.color, GameSession.difficulty(), GameSession.material.icon)
		ForgeStepData.Kind.POUR:
			_result_label.text = "No time limit. Fill every star between the gold marks."
			_pour_board.start(
				step, GameSession.forging_blueprint(), GameSession.material.color, GameSession.difficulty()
			)
		ForgeStepData.Kind.SPARKS:
			_result_label.text = "Take your time. It starts when you touch the first spark."
			_spark_board.start(
				step, GameSession.forging_blueprint().mold_shape, GameSession.material.color,
				GameSession.difficulty()
			)
	EventBus.forge_step_started.emit(step.kind)


func _finish_step(score: float) -> void:
	var step := _current_step()
	_step_scores.append(score)
	step_scored.emit(score)
	EventBus.forge_step_finished.emit(step.kind)
	_title.text = "%s   %d%%" % [step.display_name, roundi(score * 100.0)]
	match step.kind:
		ForgeStepData.Kind.HEAT:
			_instruction_label.text = _grade_summary(_heat_board.heat.scores, "missed")
		ForgeStepData.Kind.POUR:
			_instruction_label.text = _grade_summary(_pour_board.pour.scores, "empty")
		ForgeStepData.Kind.SPARKS:
			var trail := _spark_board.trail
			_instruction_label.text = "%d linked   /   %d missed   /   %d decoys hit" % [
				trail.linked_count(), trail.missed_count, trail.fake_count
			]
	_instruction_label.tooltip_text = ""
	var comment := "Excellent" if score >= 0.9 else ("Good work" if score >= 0.65 else "Room to improve")
	_result_label.add_theme_color_override("font_color", Color("ffda82"))
	var steps := GameSession.library.forge_steps
	if _step_scores.size() < steps.size():
		_result_label.text = comment + "   ·   Next up: " + steps[_step_scores.size()].display_name
	else:
		_result_label.text = comment + "   ·   Overall forge quality: %d%%" % [
			roundi(ForgeScoring.quality(steps, _step_scores) * 100.0)
		]
	create_tween().tween_callback(_advance_step).set_delay(RECAP_SECONDS)


func _grade_summary(scores: Array[float], missing: String) -> String:
	var perfect := scores.count(1.0)
	var empty := scores.count(0.0)
	var weak := scores.count(0.4)
	var good := scores.size() - perfect - weak - empty
	return "%d perfect   /   %d good   /   %d weak   /   %d %s" % [
		perfect, good, weak, empty, missing
	]


func _advance_step() -> void:
	var steps := GameSession.library.forge_steps
	if _step_scores.size() >= steps.size():
		var quality := ForgeScoring.quality(steps, _step_scores)
		GameSession.finish_forging(quality, _spark_board.kept_sparks())
	else:
		_begin_step()


func _on_star_filled(score: float) -> void:
	_result_label.text = "Last star - " + _describe(score)
	EventBus.mold_star_filled.emit(score)


func _on_sparks_changed() -> void:
	var trail := _spark_board.trail
	_result_label.text = "%d of %d linked, %d missed, %d faked out" % [
		trail.linked_count(), _current_step().hits, trail.missed_count, trail.fake_count
	]


func _current_step() -> ForgeStepData:
	return GameSession.library.forge_steps[_step_scores.size()]


func _describe(score: float) -> String:
	if score >= 1.0:
		return "Perfect"
	if score >= 0.5:
		return "Good"
	return "Weak - Too fast"
