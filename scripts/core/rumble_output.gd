class_name RumbleOutput
extends RefCounted

## Drives the motors of every connected pad. The base class drives nothing;
## for_platform() picks the output that works where the game runs.


static func for_platform() -> RumbleOutput:
	if OS.has_feature("web"):
		return WebRumbleOutput.new()
	return PadRumbleOutput.new()


## Runs both motors for duration seconds, unless a later call replaces it.
func vibrate(_weak: float, _strong: float, _duration: float) -> void:
	pass


func stop() -> void:
	pass
