class_name GamepadBinder
extends RefCounted
## Runtime macOS keyboard & DualSense / Xbox / Switch Pro gamepad input binder.
## Idempotent: safe to call repeatedly without duplicating InputMap events.

const STICK_DEADZONE: float = 0.22
const BUTTON_DEADZONE: float = 0.2
const ALL_DEVICES: int = -1

const DIRECTIONAL_BINDINGS: Dictionary = {
	"move_up": {
		"keys": [KEY_W, KEY_UP],
		"button": JOY_BUTTON_DPAD_UP,
		"axis": JOY_AXIS_LEFT_Y,
		"axis_value": -1.0,
	},
	"move_down": {
		"keys": [KEY_S, KEY_DOWN],
		"button": JOY_BUTTON_DPAD_DOWN,
		"axis": JOY_AXIS_LEFT_Y,
		"axis_value": 1.0,
	},
	"move_left": {
		"keys": [KEY_A, KEY_LEFT],
		"button": JOY_BUTTON_DPAD_LEFT,
		"axis": JOY_AXIS_LEFT_X,
		"axis_value": -1.0,
	},
	"move_right": {
		"keys": [KEY_D, KEY_RIGHT],
		"button": JOY_BUTTON_DPAD_RIGHT,
		"axis": JOY_AXIS_LEFT_X,
		"axis_value": 1.0,
	},
	"ui_up": {
		"keys": [KEY_W, KEY_UP],
		"button": JOY_BUTTON_DPAD_UP,
		"axis": JOY_AXIS_LEFT_Y,
		"axis_value": -1.0,
	},
	"ui_down": {
		"keys": [KEY_S, KEY_DOWN],
		"button": JOY_BUTTON_DPAD_DOWN,
		"axis": JOY_AXIS_LEFT_Y,
		"axis_value": 1.0,
	},
	"ui_left": {
		"keys": [KEY_A, KEY_LEFT],
		"button": JOY_BUTTON_DPAD_LEFT,
		"axis": JOY_AXIS_LEFT_X,
		"axis_value": -1.0,
	},
	"ui_right": {
		"keys": [KEY_D, KEY_RIGHT],
		"button": JOY_BUTTON_DPAD_RIGHT,
		"axis": JOY_AXIS_LEFT_X,
		"axis_value": 1.0,
	},
}

const KEY_BINDINGS: Dictionary = {
	"interact": [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER, KEY_Z],
	"ui_accept": [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER],
	"cancel": [KEY_ESCAPE, KEY_BACKSPACE, KEY_X],
	"ui_cancel": [KEY_ESCAPE, KEY_BACKSPACE, KEY_X],
	"sprint": [KEY_SHIFT],
	"menu": [KEY_ESCAPE],
	"map_toggle": [KEY_M],
	"quick_speed": [KEY_TAB],
}

const BUTTON_BINDINGS: Dictionary = {
	"interact": [JOY_BUTTON_A],
	"ui_accept": [JOY_BUTTON_A],
	"cancel": [JOY_BUTTON_B],
	"ui_cancel": [JOY_BUTTON_B],
	"sprint": [JOY_BUTTON_B],
	"menu": [JOY_BUTTON_START, JOY_BUTTON_Y],
	"map_toggle": [JOY_BUTTON_X, JOY_BUTTON_BACK],
	"quick_speed": [JOY_BUTTON_RIGHT_SHOULDER],
	"ui_page_up": [JOY_BUTTON_LEFT_SHOULDER],
	"ui_page_down": [JOY_BUTTON_RIGHT_SHOULDER],
}

const MOUSE_COMFORT_BINDINGS: Dictionary = {
	"cancel": [MOUSE_BUTTON_RIGHT],
}


## Binds standard macOS keyboard, DualSense / Xbox / Switch Pro gamepad, and mouse
## comfort controls onto Godot's InputMap idempotently without duplicate events.
static func bind_defaults() -> void:
	for action_name_v: Variant in DIRECTIONAL_BINDINGS.keys():
		var action_name: String = str(action_name_v)
		var cfg: Dictionary = DIRECTIONAL_BINDINGS[action_name]
		_ensure_action(action_name, STICK_DEADZONE)
		InputMap.action_set_deadzone(action_name, STICK_DEADZONE)
		var keys_arr: Array = cfg.get("keys", [])
		for key_v: Variant in keys_arr:
			_add_key_if_missing(action_name, int(key_v) as Key)
		_add_joy_button_if_missing(action_name, int(cfg["button"]) as JoyButton)
		_add_joy_axis_if_missing(action_name, int(cfg["axis"]) as JoyAxis, float(cfg["axis_value"]))

	for action_name_v: Variant in KEY_BINDINGS.keys():
		var action_name: String = str(action_name_v)
		_ensure_action(action_name, BUTTON_DEADZONE)
		var keys: Array = KEY_BINDINGS[action_name]
		for key_v: Variant in keys:
			_add_key_if_missing(action_name, int(key_v) as Key)

	for action_name_v: Variant in BUTTON_BINDINGS.keys():
		var action_name: String = str(action_name_v)
		_ensure_action(action_name, BUTTON_DEADZONE)
		var buttons: Array = BUTTON_BINDINGS[action_name]
		for btn_v: Variant in buttons:
			_add_joy_button_if_missing(action_name, int(btn_v) as JoyButton)

	for action_name_v: Variant in MOUSE_COMFORT_BINDINGS.keys():
		var action_name: String = str(action_name_v)
		_ensure_action(action_name, BUTTON_DEADZONE)
		var mouse_buttons: Array = MOUSE_COMFORT_BINDINGS[action_name]
		for mbtn_v: Variant in mouse_buttons:
			_add_mouse_button_if_missing(action_name, int(mbtn_v) as MouseButton)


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


static func _add_key_if_missing(action_name: String, key: Key) -> void:
	for existing: InputEvent in InputMap.action_get_events(action_name):
		if existing is InputEventKey:
			var ke: InputEventKey = existing as InputEventKey
			if (ke.keycode == key or ke.physical_keycode == key) and not ke.shift_pressed and not ke.ctrl_pressed and not ke.alt_pressed and not ke.meta_pressed:
				if ke.keycode == KEY_NONE:
					ke.keycode = key
				return
	var ev: InputEventKey = InputEventKey.new()
	ev.device = ALL_DEVICES
	ev.keycode = key
	ev.physical_keycode = key
	InputMap.action_add_event(action_name, ev)


static func _add_joy_button_if_missing(action_name: String, button_index: JoyButton) -> void:
	for existing: InputEvent in InputMap.action_get_events(action_name):
		if existing is InputEventJoypadButton:
			var jb: InputEventJoypadButton = existing as InputEventJoypadButton
			if jb.button_index == button_index and jb.device == ALL_DEVICES:
				return
	var ev: InputEventJoypadButton = InputEventJoypadButton.new()
	ev.device = ALL_DEVICES
	ev.button_index = button_index
	InputMap.action_add_event(action_name, ev)


static func _add_joy_axis_if_missing(action_name: String, axis: JoyAxis, axis_value: float) -> void:
	var target_sign: float = signf(axis_value)
	for existing: InputEvent in InputMap.action_get_events(action_name):
		if existing is InputEventJoypadMotion:
			var jm: InputEventJoypadMotion = existing as InputEventJoypadMotion
			if jm.axis == axis and signf(jm.axis_value) == target_sign and jm.device == ALL_DEVICES:
				return
	var ev: InputEventJoypadMotion = InputEventJoypadMotion.new()
	ev.device = ALL_DEVICES
	ev.axis = axis
	ev.axis_value = axis_value
	InputMap.action_add_event(action_name, ev)


static func _add_mouse_button_if_missing(action_name: String, button_index: MouseButton) -> void:
	for existing: InputEvent in InputMap.action_get_events(action_name):
		if existing is InputEventMouseButton:
			var mb: InputEventMouseButton = existing as InputEventMouseButton
			if mb.button_index == button_index and mb.device == ALL_DEVICES:
				return
	var ev: InputEventMouseButton = InputEventMouseButton.new()
	ev.device = ALL_DEVICES
	ev.button_index = button_index
	InputMap.action_add_event(action_name, ev)
