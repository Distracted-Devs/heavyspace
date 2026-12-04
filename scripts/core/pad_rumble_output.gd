class_name PadRumbleOutput
extends RumbleOutput

## Rumbles pads through Godot's Input, which works on desktop platforms.


func vibrate(weak: float, strong: float, duration: float) -> void:
	for device in Input.get_connected_joypads():
		Input.start_joy_vibration(device, weak, strong, duration)


func stop() -> void:
	for device in Input.get_connected_joypads():
		Input.stop_joy_vibration(device)
