extends Control







const Ui = preload("res://scripts/game/ui.gd")
const D = preload("res://scripts/game/data.gd")
const L = preload("res://scripts/lib.gd")
const MGR = preload("res://scripts/minigames/registry.gd")
const Base = preload("res://scripts/minigames/base.gd")
const Scroll = preload("res://scripts/minigames/drag_scroll.gd")

const KIND_NAME: = {"boost": "Reforço", "skin": "Visual", "mecanica": "Mecânica", "perm": "Para sempre"}
const MSG: = {"sem_fichas": "Fichas insuficientes. Ganhe jogando: estrela nova, vitória e recorde!", 
	"falta_moedas": "Moedas insuficientes na fazenda.", "ja_tem": "Você já tem esse item.", 
	"sem_energia": "Sem energia de festival. Ela volta com o tempo.", "bloqueado": "Ainda bloqueado."}
const INK: = Color(0.2, 0.1, 0.07)

var host: Node
var st: RefCounted
var id: = ""
var info: = {}
var tk: = {}
var worlds: Array = []
var n_levels: = 1
var world: = 0
var screen: = ""
var last_level: = 1
var bg: ColorRect
var deco: Control
var page: Control
var game: Control
var toast_lbl: Label
var toast_box: PanelContainer
var toast_t: = 0.0
var shop_back: = "levels"
var end_stars: = 0
var end_k: Array = [0.0, 0.0, 0.0]


func setup(h: Node, state: RefCounted, mg_id: String) -> void :
	host = h
	st = state
	id = mg_id
	info = MGR.info(id)
	tk = MGR.ticket(id)
	worlds = MGR.worlds(id)
	n_levels = MGR.level_count(id)


func _ready() -> void :
	name = "mg_shell"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	bg = ColorRect.new()
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	deco = Control.new()
	deco.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	deco.mouse_filter = Control.MOUSE_FILTER_IGNORE
	deco.draw.connect(_paint_deco)
	deco.resized.connect(deco.queue_redraw)
	add_child(deco)
	toast_box = PanelContainer.new()
	toast_box.name = "mg_toast_box"
	toast_box.add_theme_stylebox_override("panel", Base.sbox_cached(Color(0.22, 0.14, 0.1, 0.92), Ui.GOLD, 20, 3))
	toast_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	toast_box.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	toast_box.grow_horizontal = Control.GROW_DIRECTION_BOTH
	toast_box.grow_vertical = Control.GROW_DIRECTION_BEGIN
	toast_box.offset_bottom = -120
	toast_box.visible = false
	add_child(toast_box)
	toast_lbl = Ui.label("", 22, Color.WHITE, 800)
	toast_lbl.name = "mg_toast"
	toast_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	toast_box.add_child(toast_lbl)
	world = MGR.world_of(id, next_level())
	_theme()
	resized.connect(_on_resized)
	set_process(true)


func _process(d: float) -> void :
	if toast_t > 0.0:
		toast_t -= d
		if toast_t <= 0.0:
			toast_box.visible = false
	if screen == "end" and end_stars > 0 and page:
		var star_box: = page.find_child("end_stars", true, false) as Control
		if star_box:
			star_box.queue_redraw()


func _on_resized() -> void :

	if screen == "levels":
		show_levels()
	elif screen == "shop":
		show_shop(shop_back)


func toast(t: String) -> void :
	toast_lbl.text = t
	toast_box.visible = true
	toast_box.reset_size()
	move_child(toast_box, -1)
	toast_t = 2.6





static func level_open(mg_id: String, lvl: int, prog: Dictionary, open_all: bool) -> bool:
	if open_all:
		return true
	var ws: = MGR.worlds(mg_id)
	var w: Dictionary = ws[MGR.world_of(mg_id, lvl)]
	if stars_in(prog) < int(w.get("stars_needed", 0)):
		return false
	return lvl <= 1 or int(prog.get("stars", {}).get(str(lvl - 1), 0)) > 0


static func world_open(mg_id: String, wi: int, prog: Dictionary, open_all: bool) -> bool:
	if open_all:
		return true
	return stars_in(prog) >= int(MGR.worlds(mg_id)[wi].get("stars_needed", 0))


static func stars_in(prog: Dictionary) -> int:
	var n: = 0
	for k: String in prog.get("stars", {}):
		n += int(prog["stars"][k])
	return n


func prog() -> Dictionary:
	return st.mg_progress.get(id, {"stars": {}, "best": {}, "tickets": 0, "unlocked": [], "equip": {}, "meta": {}})



func next_level() -> int:
	var p: = prog()
	for i in range(1, n_levels + 1):
		if int(p.get("stars", {}).get(str(i), 0)) == 0 and level_open(id, i, p, MGR.OPEN_ALL):
			return i
	return n_levels


func _theme() -> void :
	var w: Dictionary = worlds[clampi(world, 0, worlds.size() - 1)] if not worlds.is_empty() else {}
	bg.color = w.get("bg", Base.BG_DEFAULT)
	deco.queue_redraw()


func world_theme(lvl: int) -> Dictionary:
	var w: Dictionary = worlds[MGR.world_of(id, lvl)] if not worlds.is_empty() else {}
	return {"bg": w.get("bg", Base.BG_DEFAULT), "accent": w.get("accent", Ui.GOLD)}


func _accent() -> Color:
	var w: Dictionary = worlds[clampi(world, 0, worlds.size() - 1)] if not worlds.is_empty() else {}
	return w.get("accent", Ui.GOLD)



func _paint_deco() -> void :
	var sz: = deco.size
	var base: = bg.color
	var r: = RandomNumberGenerator.new()
	r.seed = 77 + world
	for i in 26:
		var p: = Vector2(r.randf() * sz.x, r.randf() * sz.y)
		deco.draw_circle(p, r.randf_range(30, 120), base.lightened(0.06 + r.randf() * 0.05))
	var cols: = [Ui.RED, Ui.GOLD, Ui.BLUE, Ui.GREEN, _accent()]
	var y0: = 4.0
	var n: = int(sz.x / 46.0) + 1
	deco.draw_polyline(PackedVector2Array([Vector2(0, y0), Vector2(sz.x * 0.5, y0 + 14), Vector2(sz.x, y0)]), INK.lightened(0.1), 3.0)
	for i in n:
		var x: = i * 46.0 + 8.0
		var yy: = y0 + 14.0 * (1.0 - absf(x / maxf(1.0, sz.x) * 2.0 - 1.0))
		var c: Color = cols[i % cols.size()]
		deco.draw_colored_polygon(PackedVector2Array([Vector2(x, yy), Vector2(x + 34, yy), Vector2(x + 17, yy + 30)]), c)
		deco.draw_polyline(PackedVector2Array([Vector2(x, yy), Vector2(x + 34, yy), Vector2(x + 17, yy + 30), Vector2(x, yy)]), INK, 2.0)


func _clear_page() -> void :
	if page:
		page.queue_free()
		page = null


func _new_page(nm: String) -> Control:
	_clear_page()
	page = Control.new()
	page.name = nm
	page.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	page.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(page)
	move_child(toast_box, -1)
	return page


func _top_bar(p: Control, back_name: String, back_text: String, back: Callable, title: String) -> HBoxContainer:
	var h: = HBoxContainer.new()
	h.name = "mg_top"
	h.add_theme_constant_override("separation", 12)
	h.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	h.offset_left = 18;h.offset_right = -18;h.offset_top = 40;h.offset_bottom = 104
	p.add_child(h)
	var b: = Ui.button(back_text, Ui.RED, 22)
	b.name = back_name
	b.custom_minimum_size = Vector2(128, 62)
	b.pressed.connect(back)
	h.add_child(b)
	var t: = Ui.label(title, 36, Color.WHITE, 800)
	t.add_theme_color_override("font_outline_color", INK)
	t.add_theme_constant_override("outline_size", 12)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	t.clip_text = true
	t.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	h.add_child(t)
	h.add_child(_ticket_pill())
	return h


func _ticket_pill() -> Control:
	var pill: = PanelContainer.new()
	pill.name = "mg_tickets"
	pill.add_theme_stylebox_override("panel", Base.sbox_cached(Ui.PAPER, INK, 20, 3))
	pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var h: = HBoxContainer.new()
	h.add_theme_constant_override("separation", 8)
	pill.add_child(h)
	h.add_child(ticket_icon(tk["color"], 34))
	var l: = Ui.label("%d" % st.mg_tickets(id), 26, INK, 800)
	l.name = "mg_tickets_n"
	h.add_child(l)
	var nm: = Ui.label(String(tk["plural"]), 15, INK.lightened(0.25), 800)
	nm.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(nm)
	return pill



static func ticket_icon(col: Color, s: float) -> Control:
	var c: = Control.new()
	c.custom_minimum_size = Vector2(s, s)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.draw.connect( func() -> void :
		var m: = Vector2(s, s) * 0.5
		c.draw_circle(m + Vector2(0, 2), s * 0.46, INK)
		c.draw_circle(m, s * 0.44, col)
		c.draw_circle(m, s * 0.3, col.lightened(0.35))
		_star_shape(c, m, s * 0.22, col.darkened(0.25)))
	return c


static func _star_shape(ci: CanvasItem, c: Vector2, r: float, col: Color, outline: = Color(0, 0, 0, 0), ow: = 0.0) -> void :
	var pts: = PackedVector2Array()
	for i in 10:
		var a: = - PI / 2.0 + i * PI / 5.0
		pts.append(c + Vector2(cos(a), sin(a)) * (r if i % 2 == 0 else r * 0.45))
	ci.draw_colored_polygon(pts, col)
	if ow > 0.0:
		pts.append(pts[0])
		ci.draw_polyline(pts, outline, ow)


func show_levels() -> void :
	screen = "levels"
	_theme()
	var p: = _new_page("mg_levels")
	var top: = _top_bar(p, "btn_lv_exit", "Sair", close, String(info["name"]))
	var shop_b: = Ui.button("Loja", Ui.GOLD.darkened(0.12), 24)
	shop_b.name = "btn_lv_shop"
	shop_b.custom_minimum_size = Vector2(120, 62)
	shop_b.pressed.connect( func() -> void : show_shop("levels"))
	top.add_child(shop_b)
	var pr: = prog()

	var tabs: = HBoxContainer.new()
	tabs.name = "lv_tabs"
	tabs.alignment = BoxContainer.ALIGNMENT_CENTER
	tabs.add_theme_constant_override("separation", 12)
	tabs.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	tabs.offset_top = 116;tabs.offset_bottom = 182
	p.add_child(tabs)
	for wi in worlds.size():
		var w: Dictionary = worlds[wi]
		var open: = world_open(id, wi, pr, MGR.OPEN_ALL)
		var got: = 0
		for i in range(int(w["from"]), int(w["to"]) + 1):
			got += int(pr.get("stars", {}).get(str(i), 0))
		var max_s: = (int(w["to"]) - int(w["from"]) + 1) * 3
		var txt: = "%s\n%d/%d estrelas" % [w["name"], got, max_s] if open else "%s\nprecisa %d estrelas" % [w["name"], int(w.get("stars_needed", 0))]
		var col: Color = w.get("accent", Ui.GOLD) if wi == world else Color(0.55, 0.5, 0.5)
		var tb: = Ui.button(txt, col.darkened(0.1) if open else Color(0.45, 0.45, 0.48), 18)
		tb.name = "lv_world_%d" % (wi + 1)
		tb.custom_minimum_size = Vector2(minf(300, (size.x - 60) / maxf(1, worlds.size()) - 12), 66)
		var wsel: = wi
		tb.pressed.connect( func() -> void :
			world = wsel
			show_levels())
		tabs.add_child(tb)
	if worlds.size() <= 1:
		tabs.visible = false

	var w0: Dictionary = worlds[world]
	var sc: ScrollContainer = Scroll.new()
	sc.name = "lv_scroll"
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	sc.offset_left = 30;sc.offset_right = -30
	sc.offset_top = 196 if worlds.size() > 1 else 124
	sc.offset_bottom = -112
	p.add_child(sc)
	var center: = CenterContainer.new()
	center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center.mouse_filter = Control.MOUSE_FILTER_PASS
	sc.add_child(center)
	var grid: = GridContainer.new()
	grid.name = "lv_grid"
	var cell: = Vector2(124, 118)
	grid.columns = clampi(int((size.x - 60) / (cell.x + 14)), 3, 10)
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 14)
	grid.mouse_filter = Control.MOUSE_FILTER_PASS
	center.add_child(grid)
	var w_open: = world_open(id, world, pr, MGR.OPEN_ALL)
	var nxt: = next_level()
	var defs: = MGR.levels(id)
	for i in range(int(w0["from"]), int(w0["to"]) + 1):
		var stars: = int(pr.get("stars", {}).get(str(i), 0))
		var open: = w_open and level_open(id, i, pr, MGR.OPEN_ALL)
		var b: = _level_button(i, stars, open, i == nxt, w0.get("accent", Ui.GOLD), String((defs[i - 1] as Dictionary).get("name", "")))
		b.custom_minimum_size = cell
		grid.add_child(b)
		var lv: = i
		(sc as Scroll).tap(b, func() -> void :
			if open:
				play(lv)
			else:
				toast("Fase bloqueada: ganhe estrelas nas fases anteriores."))

	var foot: = HBoxContainer.new()
	foot.name = "lv_foot"
	foot.alignment = BoxContainer.ALIGNMENT_CENTER
	foot.add_theme_constant_override("separation", 22)
	foot.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	foot.offset_top = -100;foot.offset_bottom = -18
	p.add_child(foot)
	var tot: = PanelContainer.new()
	tot.add_theme_stylebox_override("panel", Base.sbox_cached(Ui.PAPER, INK, 20, 3))
	tot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var th: = HBoxContainer.new()
	tot.add_child(th)
	var star_ic: = Control.new()
	star_ic.custom_minimum_size = Vector2(36, 36)
	star_ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	star_ic.draw.connect( func() -> void : _star_shape(star_ic, Vector2(18, 19), 16, Ui.GOLD, INK, 2.5))
	th.add_child(star_ic)
	var tl: = Ui.label("%d / %d" % [stars_in(pr), n_levels * 3], 24, INK, 800)
	tl.name = "lv_total"
	th.add_child(tl)
	foot.add_child(tot)
	var en: = Ui.label("Energia %d/%d" % [st.mg_energy, st.mg_energy_max()], 22, Color.WHITE, 800)
	en.add_theme_color_override("font_outline_color", INK)
	en.add_theme_constant_override("outline_size", 8)
	foot.add_child(en)
	var go: = Ui.button("Jogar fase %d" % nxt, Ui.GREEN, 30)
	go.name = "btn_lv_next"
	go.custom_minimum_size = Vector2(330, 78)
	go.pressed.connect( func() -> void : play(next_level()))
	foot.add_child(go)

	if MGR.world_of(id, nxt) == world:
		var target: = grid.find_child("lv_%d" % nxt, false, false) as Control
		if target:
			sc.ensure_control_visible.call_deferred(target)


func _level_button(i: int, stars: int, open: bool, is_next: bool, accent: Color, nm: String) -> Button:
	var b: = Button.new()
	b.name = "lv_%d" % i
	b.focus_mode = Control.FOCUS_NONE
	var col: = Ui.PAPER if open else Color(0.62, 0.6, 0.6)
	if is_next:
		col = accent.lightened(0.45)
	b.add_theme_stylebox_override("normal", Base.sbox_cached(col, INK, 22, 4))
	b.add_theme_stylebox_override("hover", Base.sbox_cached(col.lightened(0.06), INK, 22, 4))
	b.add_theme_stylebox_override("pressed", Base.sbox_cached(col.darkened(0.1), INK, 22, 4))
	b.add_theme_stylebox_override("disabled", Base.sbox_cached(col, INK, 22, 4))
	if nm != "":
		b.tooltip_text = nm
	var pic: = Control.new()
	pic.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(pic)
	var font: = L.font(800)
	pic.draw.connect( func() -> void :
		var sz: = pic.size
		var txt: = str(i)
		var fs: = 44 if i < 100 else 36
		var w: = font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		var p: = Vector2((sz.x - w) * 0.5, sz.y * 0.5 + 2)
		if open:
			pic.draw_string_outline(font, p, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 8, INK)
			pic.draw_string(font, p, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color.WHITE)
			for k in 3:
				var c: = Vector2(sz.x * 0.5 + (k - 1) * 30, sz.y - 24 - (5 if k == 1 else 0))
				_star_shape(pic, c, 14.0, Ui.GOLD if k < stars else Color(0, 0, 0, 0.18), INK if k < stars else Color(0, 0, 0, 0), 2.0)
		else:

			var m: = Vector2(sz.x * 0.5, sz.y * 0.5)
			pic.draw_arc(m + Vector2(0, -8), 14, PI, TAU, 14, INK, 6)
			pic.draw_rect(Rect2(m + Vector2(-20, -8), Vector2(40, 32)), INK)
			pic.draw_rect(Rect2(m + Vector2(-16, -4), Vector2(32, 24)), Color(0.85, 0.75, 0.4))
		if is_next and open:
			pic.draw_string(font, Vector2(8, 24), "!", HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Ui.RED))
	return b



func play(lvl: int) -> void :
	lvl = clampi(lvl, 1, n_levels)
	var err: String = host.mg_launch(lvl)
	if err != "":
		toast(MSG.get(err, "Faltam recursos para jogar." if err.begins_with("falta_") else "Não dá para jogar agora."))
		return
	last_level = lvl



func host_game(node: Control) -> void :
	_clear_page()
	screen = "play"
	game = node
	toast_box.visible = false
	add_child(node)
	move_child(toast_box, -1)



func show_end(result: Dictionary, got: Dictionary, last: Dictionary) -> void :
	game = null
	if result.get("quit", false):
		if n_levels > 1:
			show_levels()
		else:
			close()
		return
	screen = "end"
	var lvl: = int(result.get("level", last_level))
	world = MGR.world_of(id, lvl)
	_theme()
	var win: bool = result.get("win", false)
	var p: = _new_page("mg_end")
	var dim: = ColorRect.new()
	dim.color = Color(0, 0, 0, 0.25)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(dim)
	var card: = PanelContainer.new()
	card.name = "end_card"
	card.add_theme_stylebox_override("panel", Base.sbox_cached(Ui.PAPER, INK, 30, 5))
	card.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	card.grow_horizontal = Control.GROW_DIRECTION_BOTH
	card.grow_vertical = Control.GROW_DIRECTION_BOTH
	card.custom_minimum_size = Vector2(640, 0)
	p.add_child(card)
	var v: = VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	card.add_child(v)
	var head: = "Fase %d concluída!" % lvl if (win and n_levels > 1) else ("Vitória!" if win else "Não foi dessa vez!")
	var t: = Ui.label(head, 42, Ui.GREEN.darkened(0.3) if win else Ui.RED, 800)
	t.name = "end_title"
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t)

	end_stars = int(last.get("stars", 0))
	end_k = [0.0, 0.0, 0.0]
	var sb: = Control.new()
	sb.name = "end_stars"
	sb.custom_minimum_size = Vector2(600, 110)
	sb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sb.draw.connect( func() -> void :
		for k in 3:
			var c: = Vector2(sb.size.x * 0.5 + (k - 1) * 110, 58 - (12 if k == 1 else 0))
			var r: = 44.0 if k == 1 else 36.0
			_star_shape(sb, c + Vector2(0, 4), r, Color(0, 0, 0, 0.2))
			_star_shape(sb, c, r, Color(0.85, 0.8, 0.7), INK, 3.0)
			var kk: float = end_k[k]
			if kk > 0.0:
				_star_shape(sb, c, r * kk, Ui.GOLD, INK, 3.0))
	v.add_child(sb)
	var tw: = create_tween()
	for k in mini(3, end_stars):
		var kk: = k
		tw.tween_method( func(x: float) -> void : end_k[kk] = x, 0.0, 1.0, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).set_delay(0.12)
	if int(last.get("new_stars", 0)) > 0:
		v.add_child(_center_lbl("Estrela nova! +%d" % int(last["new_stars"]), 20, Ui.GOLD.darkened(0.35)))
	if last.get("record", false):
		v.add_child(_center_lbl("Recorde: %d pontos!" % int(result.get("score", 0)), 20, Ui.BLUE.darkened(0.2)))
	else:
		v.add_child(_center_lbl("%d pontos" % int(result.get("score", 0)), 20, INK.lightened(0.2)))

	var rw: = HBoxContainer.new()
	rw.name = "end_rewards"
	rw.alignment = BoxContainer.ALIGNMENT_CENTER
	rw.add_theme_constant_override("separation", 14)
	v.add_child(rw)
	if got.is_empty():
		rw.add_child(Ui.label("Sem prêmio no estoque", 18, INK.lightened(0.3), 700))
	for k: String in got:
		var pill: = PanelContainer.new()
		pill.add_theme_stylebox_override("panel", Base.sbox_cached(Color(1, 1, 1), Ui.WOOD.darkened(0.2), 14, 2))
		pill.add_child(Ui.label("+%d %s" % [got[k], String(D.RES_NAME.get(k, k)).to_lower()], 19, INK, 800))
		rw.add_child(pill)
	var tg: = HBoxContainer.new()
	tg.name = "end_tickets"
	tg.alignment = BoxContainer.ALIGNMENT_CENTER
	tg.add_theme_constant_override("separation", 8)
	v.add_child(tg)
	tg.add_child(ticket_icon(tk["color"], 38))
	var gained: = int(last.get("tickets", 0))
	var tl: = Ui.label(("+%d %s" % [gained, String(tk["plural"] if gained != 1 else tk["name"])]) + "   (total %d)" % st.mg_tickets(id), 22, INK, 800)
	tl.name = "end_tickets_n"
	tg.add_child(tl)

	var h: = HBoxContainer.new()
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_theme_constant_override("separation", 14)
	v.add_child(h)
	if n_levels > 1:
		var lv_b: = Ui.button("Fases", Ui.BLUE, 24)
		lv_b.name = "btn_end_levels"
		lv_b.custom_minimum_size = Vector2(150, 70)
		lv_b.pressed.connect(show_levels)
		h.add_child(lv_b)
	else:
		var ex: = Ui.button("Sair", Ui.RED, 24)
		ex.name = "btn_end_exit"
		ex.custom_minimum_size = Vector2(150, 70)
		ex.pressed.connect(close)
		h.add_child(ex)
	if not MGR.shop(id).is_empty():
		var sh: = Ui.button("Loja", Ui.GOLD.darkened(0.12), 22)
		sh.name = "btn_end_shop"
		sh.custom_minimum_size = Vector2(120, 70)
		sh.pressed.connect( func() -> void : show_shop("end"))
		h.add_child(sh)
	var again: = Ui.button("Repetir", Ui.WOOD, 24)
	again.name = "btn_end_retry"
	again.custom_minimum_size = Vector2(170, 70)
	again.pressed.connect( func() -> void : play(lvl))
	h.add_child(again)
	if win and n_levels > 1 and lvl < n_levels:
		var nx: = Ui.button("Próxima", Ui.GREEN, 26)
		nx.name = "btn_end_next"
		nx.custom_minimum_size = Vector2(190, 70)
		nx.pressed.connect( func() -> void : play(lvl + 1))
		h.add_child(nx)
	if n_levels > 1:
		var ex2: = Ui.button("Sair", Ui.RED, 20)
		ex2.name = "btn_end_exit"
		ex2.custom_minimum_size = Vector2(110, 70)
		ex2.pressed.connect(close)
		h.add_child(ex2)
	card.pivot_offset = card.size * 0.5
	card.scale = Vector2(0.6, 0.6)
	create_tween().tween_property(card, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	card.resized.connect( func() -> void : card.pivot_offset = card.size * 0.5)


func _center_lbl(t: String, s: int, c: Color) -> Label:
	var l: = Ui.label(t, s, c, 800)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l


func close() -> void :
	host.mg_close()



func show_shop(back: = "levels") -> void :
	screen = "shop"
	shop_back = back
	var p: = _new_page("mg_shop")
	_top_bar(p, "btn_shop_back", "Voltar", _shop_back, "Loja · " + String(info["name"]))
	var cols: = HBoxContainer.new()
	cols.add_theme_constant_override("separation", 18)
	cols.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	cols.offset_left = 24;cols.offset_right = -24;cols.offset_top = 120;cols.offset_bottom = -18
	p.add_child(cols)

	var items: Array = MGR.shop(id)
	var sc: ScrollContainer = Scroll.new()
	sc.name = "shop_scroll"
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.size_flags_stretch_ratio = 1.6
	cols.add_child(sc)
	var list: = VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 12)
	list.mouse_filter = Control.MOUSE_FILTER_PASS
	sc.add_child(list)
	if items.is_empty():
		var e: = Ui.label("Este jogo ainda não tem itens na loja.\nGuarde suas %s: novidades em breve!" % String(tk["plural"]).to_lower(), 22, Color.WHITE, 800)
		e.add_theme_color_override("font_outline_color", INK)
		e.add_theme_constant_override("outline_size", 8)
		e.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		list.add_child(e)
	var pr: = prog()
	for it: Dictionary in items:
		list.add_child(_shop_card(it, pr, sc as Scroll))

	var side: = VBoxContainer.new()
	side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	side.add_theme_constant_override("separation", 10)
	cols.add_child(side)
	var box: = PanelContainer.new()
	box.add_theme_stylebox_override("panel", Base.sbox_cached(Ui.PAPER, INK, 22, 4))
	side.add_child(box)
	var bv: = VBoxContainer.new()
	bv.add_theme_constant_override("separation", 8)
	box.add_child(bv)
	bv.add_child(Ui.label("Trocar moedas por %s" % String(tk["plural"]).to_lower(), 20, INK, 800))
	var coins: = Ui.label("Você tem %d moedas" % int(st.res.get("moedas", 0)), 16, INK.lightened(0.25), 700)
	coins.name = "shop_coins"
	bv.add_child(coins)
	for pk: Dictionary in st.MG_COIN_PACKS:
		var b: = Ui.button("%d %s  ·  %d moedas" % [pk["n"], String(tk["name"] if int(pk["n"]) == 1 else tk["plural"]).to_lower(), pk["price"]], Ui.GOLD.darkened(0.15), 18)
		b.name = "shop_coin_" + String(pk["id"])
		b.custom_minimum_size = Vector2(0, 56)
		b.disabled = int(st.res.get("moedas", 0)) < int(pk["price"])
		var pid: String = pk["id"]
		b.pressed.connect( func() -> void : _coin_buy(pid))
		bv.add_child(b)
	var box2: = PanelContainer.new()
	box2.add_theme_stylebox_override("panel", Base.sbox_cached(Ui.PAPER, INK, 22, 4))
	side.add_child(box2)
	var bv2: = VBoxContainer.new()
	bv2.add_theme_constant_override("separation", 8)
	box2.add_child(bv2)
	bv2.add_child(Ui.label("Pacotes de %s" % String(tk["plural"]).to_lower(), 20, INK, 800))
	for pk: Dictionary in st.MG_IAP_PACKS:
		var b: = Ui.button("%s: %d  ·  %s" % [pk["name"], pk["n"], pk["price"]], Ui.BLUE, 17)
		b.name = "shop_iap_" + String(pk["id"])
		b.custom_minimum_size = Vector2(0, 52)
		var pid: String = pk["id"]
		b.pressed.connect( func() -> void : iap_buy(pid))
		bv2.add_child(b)


func _shop_back() -> void :
	if n_levels > 1:
		show_levels()
	else:
		close()


func _shop_card(it: Dictionary, pr: Dictionary, sc: Scroll) -> Control:
	var card: = PanelContainer.new()
	card.name = "shop_item_" + String(it["id"])
	card.add_theme_stylebox_override("panel", Base.sbox_cached(Ui.PAPER, INK, 20, 3))
	card.mouse_filter = Control.MOUSE_FILTER_PASS
	var h: = HBoxContainer.new()
	h.add_theme_constant_override("separation", 14)
	h.mouse_filter = Control.MOUSE_FILTER_PASS
	card.add_child(h)
	var v: = VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 2)
	v.mouse_filter = Control.MOUSE_FILTER_PASS
	h.add_child(v)
	var kind: String = it.get("kind", "perm")
	var tl: = HBoxContainer.new()
	tl.add_theme_constant_override("separation", 10)
	v.add_child(tl)
	tl.add_child(Ui.label(String(it["name"]), 24, INK, 800))
	var kb: = Ui.label(String(KIND_NAME.get(kind, kind)), 15, _accent().darkened(0.35), 800)
	kb.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	tl.add_child(kb)
	var d: = Ui.label(String(it.get("desc", "")), 17, INK.lightened(0.2), 600)
	d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	d.custom_minimum_size = Vector2(300, 0)
	v.add_child(d)
	var item_id: String = it["id"]
	var owned: bool = item_id in pr.get("unlocked", [])
	var have: = int(pr.get("meta", {}).get("inv", {}).get(item_id, 0))
	if kind == "boost" and have > 0:
		v.add_child(Ui.label("Você tem %d" % have, 16, Ui.GREEN.darkened(0.3), 800))
	var right: = VBoxContainer.new()
	right.alignment = BoxContainer.ALIGNMENT_CENTER
	right.add_theme_constant_override("separation", 4)
	h.add_child(right)
	if owned and kind != "boost":
		var slot: String = it.get("slot", "skin" if kind == "skin" else "")
		if slot != "":
			var on: bool = pr.get("equip", {}).get(slot, "") == item_id
			var eb: = Ui.button("Usando" if on else "Usar", Ui.GREEN if not on else Color(0.5, 0.6, 0.5), 20)
			eb.name = "shop_equip_" + item_id
			eb.custom_minimum_size = Vector2(150, 60)
			sc.tap(eb, func() -> void :
				st.mg_equip(id, slot, "" if on else item_id)
				show_shop(shop_back))
			right.add_child(eb)
		else:
			right.add_child(Ui.label("Já é seu!", 20, Ui.GREEN.darkened(0.3), 800))
	else:
		var price: = int(it.get("price", 0))
		var bb: = Ui.button("%d" % price, tk["color"].darkened(0.15) if st.mg_tickets(id) >= price else Color(0.55, 0.55, 0.58), 24)
		bb.name = "shop_buy_" + item_id
		bb.custom_minimum_size = Vector2(150, 60)
		bb.icon = null
		bb.text = "Comprar %d" % price
		sc.tap(bb, func() -> void : _shop_buy(item_id))
		right.add_child(bb)
	return card


func _shop_buy(item_id: String) -> void :
	var err: String = st.mg_shop_buy(id, item_id)
	if err != "":
		toast(MSG.get(err, err))
		return
	toast("Comprado!")
	if host.has_method("save_now"):
		host.save_now()
	show_shop(shop_back)


func _coin_buy(pid: String) -> void :
	var err: String = st.mg_buy_tickets_with_coins(id, pid)
	if err != "":
		toast(MSG.get(err, err))
		return
	toast("Trocado! Agora você tem %d %s." % [st.mg_tickets(id), String(tk["plural"]).to_lower()])
	if host.has_method("save_now"):
		host.save_now()
	show_shop(shop_back)




func iap_buy(pack_id: String) -> void :
	toast("Em breve! Os pacotes de %s ainda não estão à venda." % String(tk["plural"]).to_lower())
	print_verbose("iap_buy (ainda sem cobranca): ", pack_id)
