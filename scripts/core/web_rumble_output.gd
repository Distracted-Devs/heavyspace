class_name WebRumbleOutput
extends RumbleOutput

## Rumbles pads through the browser's Gamepad API, because Godot's web
## runtime doesn't implement joypad vibration. Browsers or pads without a
## vibration actuator are skipped.

const FUNCTION_NAME := "heavySpaceRumble"
const SCRIPT := """
window.heavySpaceRumble = function (weak, strong, ms) {
	const pads = navigator.getGamepads ? navigator.getGamepads() : [];
	for (const pad of pads) {
		const actuator = pad && pad.vibrationActuator;
		if (!actuator) {
			continue;
		}
		if (ms <= 0) {
			if (typeof actuator.reset === "function") {
				actuator.reset().catch(() => {});
			}
			continue;
		}
		if (typeof actuator.playEffect !== "function") {
			continue;
		}
		actuator.playEffect("dual-rumble", {
			duration: ms,
			weakMagnitude: weak,
			strongMagnitude: strong,
		}).catch(() => {});
	}
};
"""

var _window: JavaScriptObject


func _init() -> void:
	if not OS.has_feature("web"):
		return
	JavaScriptBridge.eval(SCRIPT, true)
	_window = JavaScriptBridge.get_interface("window")


func vibrate(weak: float, strong: float, duration: float) -> void:
	_rumble(weak, strong, duration * 1000.0)


func stop() -> void:
	_rumble(0.0, 0.0, 0.0)


func _rumble(weak: float, strong: float, milliseconds: float) -> void:
	if _window == null:
		return
	_window.call(FUNCTION_NAME, weak, strong, milliseconds)
