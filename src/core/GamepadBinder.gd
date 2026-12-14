class_name GamepadBinder
extends RefCounted
## Runtime macOS DualSense / Xbox / Switch Pro gamepad & comfort input binder.
## Idempotent: safe to call repeatedly without duplicating InputMap events.

const STICK_DEADZONE: float = 0.3
const ALL_DEVICES: int = -1

const DIRECTIONAL_BINDINGS: Dictionary = {
	"move_up": {
		"button": JOY_BUTTON_DPAD_UP,
		"axis": JOY_AXIS_LEFT_Y,
		"axis_value": -1.0,
	},
	"move_down": {
		"button": JOY_BUTTON_DPAD_DOWN,
		"axis": JOY_AXIS_LEFT_Y,
		"axis_value": 1.0,
	},
	"move_left": {
		"button": JOY_BUTTON_DPAD_LEFT,
		"axis": JOY_AXIS_LEFT_X,
		"axis_value": -1.0,
	},
	"move_right": {
		"button": JOY_BUTTON_DPAD_RIGHT,
		"axis": JOY_AXIS_LEFT_X,
		"axis_value": 1.0,
	},
	"ui_up": {
		"button": JOY_BUTTON_DPAD_UP,
		"axis": JOY_AXIS_LEFT_Y,
		"axis_value": -1.0,
	},
	"ui_down": {
		"button": JOY_BUTTON_DPAD_DOWN,
		"axis": JOY_AXIS_LEFT_Y,
		"axis_value": 1.0,
	},
	"ui_left": {
		"button": JOY_BUTTON_DPAD_LEFT,
		"axis": JOY_AXIS_LEFT_X,
		"axis_value": -1.0,
	},
	"ui_right": {
		"button": JOY_BUTTON_DPAD_RIGHT,
		"axis": JOY_AXIS_LEFT_X,
		"axis_value": 1.0,
	},
}

const BUTTON_BINDINGS: Dictionary = {
	"interact": [JOY_BUTTON_A],
	"ui_accept": [JOY_BUTTON_A],
	"cancel": [JOY_BUTTON_B],
	"ui_cancel": [JOY_BUTTON_B],
	"sprint": [JOY_BUTTON_X, JOY_BUTTON_LEFT_SHOULDER],
	"menu": [JOY_BUTTON_START, JOY_BUTTON_Y],
	"ui_page_up": [JOY_BUTTON_LEFT_SHOULDER],
	"ui_page_down": [JOY_BUTTON_RIGHT_SHOULDER],
}

const MOUSE_COMFORT_BINDINGS: Dictionary = {
	"cancel": [MOUSE_BUTTON_RIGHT],
}


## Binds standard DualSense / Xbox / Switch Pro gamepad controls and mouse comfort
## bindings onto Godot's InputMap without altering any existing keyboard bindings.
static func bind_defaults() -> void:
	for action_name: String in DIRECTIONAL_BINDINGS.keys():
		var cfg: Dictionary = DIRECTIONAL_BINDINGS[action_name]
		_ensure_action(action_name, STICK_DEADZONE)
		InputMap.action_set_deadzone(action_name, STICK_DEADZONE)
		_add_joy_button_if_missing(action_name, cfg["button"] as JoyButton)
		_add_joy_axis_if_missing(action_name, cfg["axis"] as JoyAxis, float(cfg["axis_value"]))

	for action_name: String in BUTTON_BINDINGS.keys():
		_ensure_action(action_name, 0.2)
		var buttons: Array = BUTTON_BINDINGS[action_name]
		for btn in buttons:
			_add_joy_button_if_missing(action_name, btn as JoyButton)

	for action_name: String in MOUSE_COMFORT_BINDINGS.keys():
		_ensure_action(action_name, 0.2)
		var mouse_buttons: Array = MOUSE_COMFORT_BINDINGS[action_name]
		for mbtn in mouse_buttons:
			_add_mouse_button_if_missing(action_name, mbtn as MouseButton)


## Returns true if at least one gamepad is currently connected.
static func is_gamepad_connected() -> bool:
	return Input.get_connected_joypads().size() > 0


## Returns the primary connected controller name, or an empty string if none.
static func get_primary_gamepad_name() -> String:
	var pads: Array[int] = Input.get_connected_joypads()
	if pads.is_empty():
		return ""
	return Input.get_joy_name(pads[0])


static func _ensure_action(action_name: String, deadzone: float) -> void:
	if not InputMap.has_action(action_name):
		InputMap.add_action(action_name, deadzone)


static func _add_joy_button_if_missing(action_name: String, button_index: JoyButton) -> void:
	for existing: InputEvent in InputMap.action_get_events(action_name):
		if existing is InputEventJoypadButton:
			var jb := existing as InputEventJoypadButton
			if jb.button_index == button_index and jb.device == ALL_DEVICES:
				return
	var ev := InputEventJoypadButton.new()
	ev.device = ALL_DEVICES
	ev.button_index = button_index
	InputMap.action_add_event(action_name, ev)


static func _add_joy_axis_if_missing(action_name: String, axis: JoyAxis, axis_value: float) -> void:
	var target_sign: float = signf(axis_value)
	for existing: InputEvent in InputMap.action_get_events(action_name):
		if existing is InputEventJoypadMotion:
			var jm := existing as InputEventJoypadMotion
			if jm.axis == axis and signf(jm.axis_value) == target_sign and jm.device == ALL_DEVICES:
				return
	var ev := InputEventJoypadMotion.new()
	ev.device = ALL_DEVICES
	ev.axis = axis
	ev.axis_value = axis_value
	InputMap.action_add_event(action_name, ev)


static func _add_mouse_button_if_missing(action_name: String, button_index: MouseButton) -> void:
	for existing: InputEvent in InputMap.action_get_events(action_name):
		if existing is InputEventMouseButton:
			var mb := existing as InputEventMouseButton
			if mb.button_index == button_index and mb.device == ALL_DEVICES:
				return
	var ev := InputEventMouseButton.new()
	ev.device = ALL_DEVICES
	ev.button_index = button_index
	InputMap.action_add_event(action_name, ev)
