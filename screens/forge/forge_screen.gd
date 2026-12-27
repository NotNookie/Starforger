extends Control
## Waits for a weapon and a material from the sidebar, then the player heats, pours and hammers it.
## The material decides which powers can be made next. Each step adds to the quality.

## One score for each finished step.
var _step_scores: Array[float] = []

@onready var _title: Label = %Title
@onready var _work: VBoxContainer = %Work
@onready var _instruction_label: Label = %InstructionLabel
@onready var _heat_board: HeatBoard = %HeatBoard
@onready var _pour_board: PourBoard = %PourBoard
@onready var _spark_board: SparkBoard = %SparkBoard
@onready var _result_label: Label = %ResultLabel


func _ready() -> void:
	_heat_board.finished.connect(_finish_step)
	_heat_board.feedback.connect(_result_label.set_text)
	_pour_board.star_filled.connect(_on_star_filled)
	_pour_board.finished.connect(_finish_step)
	_spark_board.changed.connect(_on_sparks_changed)
	_spark_board.spark_linked.connect(EventBus.forge_struck.emit.bind(1.0))
	_spark_board.fake_spark_touched.connect(EventBus.fake_spark_touched.emit)
	_spark_board.finished.connect(_finish_step)
	GameSession.pick_made.connect(_on_pick_made)
	if GameSession.extra_head != null:
		# The weapon and the material are picked already.
		_on_pick_made()


func _on_pick_made() -> void:
	if GameSession.material == null:
		_title.text = "Pick a material on the right"
		return
	_work.show()
	_begin_step()


func _begin_step() -> void:
	var step := _current_step()
	_title.text = step.display_name
	_instruction_label.text = step.instruction
	_heat_board.visible = step.kind == ForgeStepData.Kind.HEAT
	_pour_board.visible = step.kind == ForgeStepData.Kind.POUR
	_spark_board.visible = step.kind == ForgeStepData.Kind.SPARKS
	match step.kind:
		ForgeStepData.Kind.HEAT:
			_result_label.text = "Click or press Space to start."
			_heat_board.start(step, GameSession.material.color, GameSession.difficulty())
		ForgeStepData.Kind.POUR:
			_result_label.text = "The first tilt starts cooling."
			_pour_board.start(
				step, GameSession.forging_blueprint(), GameSession.material.color, GameSession.difficulty()
			)
		ForgeStepData.Kind.SPARKS:
			_result_label.text = "Take your time. It starts when you touch the first spark."
			_spark_board.start(
				step, GameSession.forging_blueprint().mold_shape, GameSession.material.color,
				GameSession.difficulty()
			)


func _finish_step(score: float) -> void:
	_step_scores.append(score)
	var steps := GameSession.library.forge_steps
	if _step_scores.size() >= steps.size():
		var quality := ForgeScoring.quality(steps, _step_scores)
		GameSession.finish_forging(quality, _spark_board.kept_sparks())
	else:
		_begin_step()


func _on_star_filled(score: float) -> void:
	_result_label.text = _describe(score)
	EventBus.forge_struck.emit(score)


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
	return "Rough"
