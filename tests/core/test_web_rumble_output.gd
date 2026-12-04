extends GutTest


func test_is_a_rumble_output() -> void:
	assert_is(WebRumbleOutput.new(), RumbleOutput)


func test_does_nothing_off_the_web() -> void:
	if OS.has_feature("web"):
		pass_test("only meaningful off the web")
		return
	var output := WebRumbleOutput.new()
	output.vibrate(0.5, 0.5, 0.1)
	output.stop()
	assert_engine_error_count(0)
