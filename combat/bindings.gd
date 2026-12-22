extends RefCounted

static func install() -> void:
	# Leave existing mappings intact across scene reloads and user overrides.
	var layout := {
		"strike":[MOUSE_BUTTON_LEFT,JOY_BUTTON_RIGHT_STICK,JOY_AXIS_TRIGGER_RIGHT],
		"special":[MOUSE_BUTTON_RIGHT,JOY_BUTTON_Y],
		"guard":[KEY_CTRL,JOY_BUTTON_B,JOY_AXIS_TRIGGER_LEFT],
		"blade":[KEY_1,JOY_BUTTON_DPAD_LEFT],
		"ranged":[KEY_2,JOY_BUTTON_DPAD_RIGHT],
		"swap_ranged":[KEY_X,JOY_BUTTON_DPAD_UP],
		"auto_aim":[KEY_T,JOY_BUTTON_DPAD_DOWN],
		"reduce_fx":[KEY_F8],
		"quick_0":[KEY_3],
		"quick_1":[KEY_4],
		"quick_2":[KEY_5],
		"quick_3":[KEY_6],
		"inventory":[KEY_TAB,JOY_BUTTON_BACK],
		"chat":[KEY_ENTER],
		"heavy":[KEY_V],
		"growth":[KEY_P],
		"skills":[KEY_K],
		"settlement":[KEY_M],
		"contracts":[KEY_J],
		"spell_0":[KEY_Q],
		"spell_1":[KEY_R],
		"spell_2":[KEY_F],
		"spell_3":[KEY_C],
	}
	for action in layout:
		if InputMap.has_action(action):
			continue
		InputMap.add_action(action)
		var entries: Array = layout[action]
		if action in ["strike","special"]:
			var mouse := InputEventMouseButton.new()
			mouse.button_index = entries[0]
			InputMap.action_add_event(action,mouse)
		else:
			var key := InputEventKey.new()
			key.physical_keycode = entries[0]
			InputMap.action_add_event(action,key)
		if entries.size()>1:
			var button := InputEventJoypadButton.new()
			button.button_index = entries[1]
			InputMap.action_add_event(action,button)
		if entries.size()>2:
			var axis := InputEventJoypadMotion.new()
			axis.axis = entries[2]
			axis.axis_value = 1.0
			InputMap.action_add_event(action,axis)
