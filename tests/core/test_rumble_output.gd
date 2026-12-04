extends GutTest


func test_the_platform_output_matches_where_the_game_runs() -> void:
	var output := RumbleOutput.for_platform()
	if OS.has_feature("web"):
		assert_is(output, WebRumbleOutput)
	else:
		assert_is(output, PadRumbleOutput)


func test_the_base_output_drives_nothing_and_reports_nothing() -> void:
	var output := RumbleOutput.new()
	output.vibrate(0.5, 0.5, 0.1)
	output.stop()
	assert_engine_error_count(0)
