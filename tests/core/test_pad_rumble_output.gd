extends GutTest


func test_is_a_rumble_output() -> void:
	assert_is(PadRumbleOutput.new(), RumbleOutput)


func test_silent_commands_report_nothing() -> void:
	# Silent levels, so a pad left connected during the run doesn't buzz.
	var output := PadRumbleOutput.new()
	output.vibrate(0.0, 0.0, 0.01)
	output.stop()
	assert_engine_error_count(0)
