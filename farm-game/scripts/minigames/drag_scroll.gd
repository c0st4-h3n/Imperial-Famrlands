extends ScrollContainer





const DEADZONE: = 12.0

var moved: = false
var _down: = false
var _from: = Vector2.ZERO
var _start: = Vector2.ZERO
var _vel: = Vector2.ZERO
var _last_t: = 0


func _ready() -> void :
	horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER if horizontal_scroll_mode != ScrollContainer.SCROLL_MODE_DISABLED else ScrollContainer.SCROLL_MODE_DISABLED
	vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER if vertical_scroll_mode != ScrollContainer.SCROLL_MODE_DISABLED else ScrollContainer.SCROLL_MODE_DISABLED
	mouse_filter = Control.MOUSE_FILTER_PASS
	set_process(false)



func tap(b: BaseButton, action: Callable) -> void :
	b.mouse_filter = Control.MOUSE_FILTER_PASS
	b.pressed.connect( func() -> void :
		if not moved:
			action.call())



static func pass_all(n: Node) -> void :
	if n is Control and (n as Control).mouse_filter == Control.MOUSE_FILTER_STOP:
		(n as Control).mouse_filter = Control.MOUSE_FILTER_PASS
	for c: Node in n.get_children():
		pass_all(c)


func _gui_input(ev: InputEvent) -> void :
	if ev is InputEventMouseButton and (ev as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		var mb: = ev as InputEventMouseButton
		if mb.pressed:
			_down = true
			moved = false
			_from = mb.global_position
			_start = Vector2(scroll_horizontal, scroll_vertical)
			_vel = Vector2.ZERO
			_last_t = Time.get_ticks_msec()
			set_process(false)
		else:
			_down = false
			if moved and _vel.length() > 60.0:
				set_process(true)
		accept_event()
	elif ev is InputEventMouseMotion and _down:
		var mm: = ev as InputEventMouseMotion
		var dv: = mm.global_position - _from
		if not moved and dv.length() > DEADZONE:
			moved = true
		if moved:
			var before: = Vector2(scroll_horizontal, scroll_vertical)
			if horizontal_scroll_mode != ScrollContainer.SCROLL_MODE_DISABLED:
				scroll_horizontal = int(_start.x - dv.x)
			if vertical_scroll_mode != ScrollContainer.SCROLL_MODE_DISABLED:
				scroll_vertical = int(_start.y - dv.y)
			var now: = Time.get_ticks_msec()
			var dt: = maxf(0.001, (now - _last_t) / 1000.0)
			_last_t = now
			_vel = _vel.lerp((Vector2(scroll_horizontal, scroll_vertical) - before) / dt, 0.5)
		accept_event()



func _process(d: float) -> void :
	_vel *= pow(0.04, d)
	if _vel.length() < 20.0:
		set_process(false)
		return
	scroll_horizontal += int(_vel.x * d)
	scroll_vertical += int(_vel.y * d)
