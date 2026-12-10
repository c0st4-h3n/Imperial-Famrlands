extends Control


































signal finished(result: Dictionary)

const L = preload("res://scripts/lib.gd")
const D = preload("res://scripts/game/data.gd")
const Ui = preload("res://scripts/game/ui.gd")
const MGR = preload("res://scripts/minigames/registry.gd")

const LOGICAL: = Vector2(1280, 720)
const TOP: = 76.0
const BG_DEFAULT: = Color(0.2, 0.13, 0.24)

var st: RefCounted
var ctx: = {}
var rng: = RandomNumberGenerator.new()
var done: = false
var body: Control
var title_lbl: Label
var bg: ColorRect
var bar: Control
var paused: = false
var pause_box: Control
var used: = {}
var _frame_k: = 1.0


func _ready() -> void :
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	rng.seed = int(ctx.get("seed", 7))
	bg = ColorRect.new()
	bg.name = "mg_bg"
	bg.color = theme_color("bg", BG_DEFAULT)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	body = Control.new()
	body.name = "mg_body"
	body.mouse_filter = Control.MOUSE_FILTER_PASS
	body.size = Vector2(LOGICAL.x, LOGICAL.y - TOP)
	add_child(body)
	_header()
	resized.connect(_frame_layout)
	_frame_layout()
	build()



func play_rect() -> Rect2:
	var sz: = size if size.x > 1.0 else (get_viewport_rect().size if is_inside_tree() else LOGICAL)
	var k: = minf(sz.x / LOGICAL.x, sz.y / LOGICAL.y)
	if k <= 0.0:
		k = 1.0
	return Rect2((sz - LOGICAL * k) * 0.5, LOGICAL * k)


func _frame_layout() -> void :
	var r: = play_rect()
	_frame_k = r.size.x / LOGICAL.x
	body.scale = Vector2(_frame_k, _frame_k)
	body.position = r.position + Vector2(0, TOP * _frame_k)
	body.size = Vector2(LOGICAL.x, LOGICAL.y - TOP)
	if bar:
		bar.position = Vector2(0, maxf(0.0, r.position.y))
		bar.size = Vector2(size.x, TOP)


func _header() -> void :
	bar = Control.new()
	bar.name = "mg_bar"
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bar)
	var left: = PanelContainer.new()
	left.add_theme_stylebox_override("panel", sbox_cached(Ui.PAPER, Ui.INK, 16, 3))
	left.position = Vector2(14, 10)
	left.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.add_child(left)
	var h: = HBoxContainer.new()
	h.add_theme_constant_override("separation", 12)
	left.add_child(h)
	title_lbl = Ui.label(get("INFO")["name"] if get("INFO") else "Minigame", 22, Ui.INK, 800)
	h.add_child(title_lbl)
	if ctx.get("featured", false):
		h.add_child(Ui.label("Prêmio em dobro!", 16, Ui.WOOD.darkened(0.3), 800))
	if ctx.get("preview", false):
		return
	var right: = HBoxContainer.new()
	right.add_theme_constant_override("separation", 10)
	right.anchor_left = 1.0
	right.anchor_right = 1.0
	right.offset_left = -14
	right.offset_right = -14
	right.offset_top = 8
	right.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	bar.add_child(right)
	var pb: = Ui.button("II", Ui.BLUE, 22)
	pb.name = "btn_mg_pause"
	pb.custom_minimum_size = Vector2(64, 58)
	pb.pressed.connect( func() -> void : set_paused( not paused))
	right.add_child(pb)
	var quit_btn: = Ui.button("Sair", Ui.RED, 20)
	quit_btn.name = "btn_mg_quit"
	quit_btn.custom_minimum_size = Vector2(96, 58)
	quit_btn.pressed.connect(quit)
	right.add_child(quit_btn)



func set_paused(on: bool) -> void :
	if done or on == paused:
		return
	paused = on
	if on:
		process_mode = Node.PROCESS_MODE_DISABLED
		pause_box = ColorRect.new()
		pause_box.name = "mg_pause"
		(pause_box as ColorRect).color = Color(0, 0, 0, 0.55)
		pause_box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		pause_box.mouse_filter = Control.MOUSE_FILTER_STOP
		pause_box.process_mode = Node.PROCESS_MODE_ALWAYS
		add_child(pause_box)
		var card: = PanelContainer.new()
		card.add_theme_stylebox_override("panel", sbox_cached(Ui.PAPER, Ui.INK, 26, 4))
		card.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
		card.grow_horizontal = Control.GROW_DIRECTION_BOTH
		card.grow_vertical = Control.GROW_DIRECTION_BOTH
		pause_box.add_child(card)
		var v: = VBoxContainer.new()
		v.add_theme_constant_override("separation", 14)
		card.add_child(v)
		var t: = Ui.label("Pausa", 44, Ui.INK, 800)
		t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(t)
		var go: = Ui.button("Continuar", Ui.GREEN, 28)
		go.name = "btn_mg_resume"
		go.custom_minimum_size = Vector2(300, 74)
		go.pressed.connect( func() -> void : set_paused(false))
		v.add_child(go)
		var out: = Ui.button("Sair da partida", Ui.RED, 24)
		out.name = "btn_mg_pause_quit"
		out.custom_minimum_size = Vector2(300, 64)
		out.pressed.connect( func() -> void : set_paused(false);quit())
		v.add_child(out)
	else:
		process_mode = Node.PROCESS_MODE_INHERIT
		if pause_box:
			pause_box.queue_free()
			pause_box = null



func build() -> void :
	pass


func autoplay() -> void :
	await get_tree().process_frame
	quit()


static func levels() -> Array:
	return [{}]


static func worlds() -> Array:
	return []


static func shop() -> Array:
	return []


static func ticket(id: String) -> Dictionary:
	return MGR.TICKETS.get(id, {"name": "Ficha", "plural": "Fichas", "color": Ui.GOLD})



func finish(win: bool, rewards: Dictionary, score: = 0, extra: = {}) -> void :
	if done:
		return
	done = true
	if paused:
		set_paused(false)
	var clean: = {}
	for k: String in rewards:
		if k in D.RES and int(rewards[k]) > 0:
			clean[k] = int(rewards[k])
	var r: = {"win": win, "rewards": clean, "score": score, "level": cur_level(), 
		"stars": clampi(int(extra.get("stars", 1 if win else 0)), 0, 3)}
	if win and r["stars"] < 1:
		r["stars"] = 1
	for k: String in ["tickets", "progress_meta", "quit"]:
		if extra.has(k):
			r[k] = extra[k]
	if not used.is_empty():
		r["used"] = used.duplicate()
	finished.emit(r)


func quit() -> void :
	finish(false, {}, 0, {"quit": true})



func cur_level() -> int:
	return maxi(1, int(ctx.get("level", 1)))


func progress() -> Dictionary:
	return ctx.get("progress", {})


func best_stars(lvl: = -1) -> int:
	return int(progress().get("stars", {}).get(str(cur_level() if lvl < 0 else lvl), 0))


func has_item(item: String) -> bool:
	return item in progress().get("unlocked", [])


func equipped(slot: String) -> String:
	return String(ctx.get("equip", progress().get("equip", {})).get(slot, ""))


func item_count(item: String) -> int:
	return int(progress().get("meta", {}).get("inv", {}).get(item, 0)) - int(used.get(item, 0))



func use_item(item: String) -> bool:
	if item_count(item) <= 0:
		return false
	used[item] = int(used.get(item, 0)) + 1
	return true


func theme_color(key: String, def: Color) -> Color:
	var th: Dictionary = ctx.get("theme", {})
	var c: Variant = th.get(key, def)
	return c if c is Color else def



func set_title(t: String) -> void :
	title_lbl.text = t


func wait(sec: float) -> void :
	await get_tree().create_timer(sec).timeout



static var _sb_cache: = {}



static func sbox_cached(bgc: Color, border: Color, radius: = 16, bw: = 3) -> StyleBoxFlat:
	var key: = "%s|%s|%d|%d" % [bgc.to_html(), border.to_html(), radius, bw]
	var s: StyleBoxFlat = _sb_cache.get(key)
	if s == null:
		s = Ui.sbox(bgc, border, radius, bw)
		if _sb_cache.size() > 2000:
			_sb_cache.clear()
		_sb_cache[key] = s
	return s



static func flat_cached(col: Color, radius: = 9) -> StyleBoxFlat:
	var key: = "f|%s|%d" % [col.to_html(), radius]
	var s: StyleBoxFlat = _sb_cache.get(key)
	if s == null:
		s = StyleBoxFlat.new()
		s.bg_color = col
		s.set_corner_radius_all(radius)
		s.anti_aliasing = true
		_sb_cache[key] = s
	return s




class Layer extends Control:
	var live: = false

	func _init(paint: Callable, is_live: bool) -> void :
		live = is_live
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		draw.connect(paint)
		resized.connect(queue_redraw)
		set_process(is_live)

	func _ready() -> void :
		set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	func dirty() -> void :
		queue_redraw()

	func _process(_d: float) -> void :
		queue_redraw()


func add_layer(paint: Callable, live: = false, parent: Control = null) -> Control:
	var l: = Layer.new(paint, live)
	(parent if parent != null else body).add_child(l)
	return l



class Pool:
	var free_list: Array = []
	var make: Callable

	func _init(maker: Callable) -> void :
		make = maker

	func take() -> Variant:
		return free_list.pop_back() if not free_list.is_empty() else make.call()

	func give(x: Variant) -> void :
		if free_list.size() < 512:
			free_list.append(x)
