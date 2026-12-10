extends Control

# Moldura dos minigames (Fase 5): sem tela de fases.
#   balcão  = casa do jogo: Jogar, Loja, Coleção, Missões, Recorde, Desafio do Dia
#             e o seletor de Pimenta (depois da 1ª vitória).
#   partida = jogo hospedado com ctx.run (veja o contrato no topo de base.gd).
#   fim     = cartão com tempo, chefes, pontos, recorde, fichas, peças novas,
#             missões cumpridas; "Jogar de novo", "Loja", "Balcão" e "Sair".
# O anfitrião (game.gd na ilha, park.gd no parque) implementa:
#   mg_launch(opts: {daily, level}) -> String   ("" = começou)
#   mg_close()                                  fecha a moldura
#   save_now()                                  (opcional)
# e chama, ao montar a partida, new_run(opts) e game_ctx(run).

const Ui = preload("res://scripts/game/ui.gd")
const D = preload("res://scripts/game/data.gd")
const L = preload("res://scripts/lib.gd")
const MGR = preload("res://scripts/minigames/registry.gd")
const Base = preload("res://scripts/minigames/base.gd")
const Scroll = preload("res://scripts/minigames/drag_scroll.gd")
const SHOP_PATH: = "res://scripts/minigames/shop.gd"

const KIND_NAME: = {"boost": "Reforço", "skin": "Visual", "mecanica": "Mecânica", "perm": "Para sempre", "upgrade": "Melhoria"}
const MSG: = {"sem_fichas": "Fichas insuficientes. Ganhe jogando: vitória, coleção, missões e desafio!",
	"falta_moedas": "Moedas insuficientes na fazenda.", "ja_tem": "Você já tem esse item.",
	"sem_energia": "Sem energia de festival. Ela volta com o tempo.", "bloqueado": "Ainda bloqueado."}
const INK: = Color(0.2, 0.1, 0.07)
const CREAM: = Color(1.0, 0.97, 0.88)
const ORANGE: = Color(0.98, 0.55, 0.16)
const PURPLE: = Color(0.56, 0.36, 0.82)
const CHILI: = Color(0.9, 0.16, 0.12)

var host: Node
var st: RefCounted
var id: = ""
var info: = {}
var tk: = {}
var worlds: Array = []
var n_levels: = 1
var world: = 0
var screen: = ""
var bg: ColorRect
var deco: Control
var page: Control
var game: Control
var toast_lbl: Label
var toast_box: PanelContainer
var toast_t: = 0.0
var shop_back: = "balcao"
var run: = {}
var last_opts: = {}
var end_args: Array = []
var _t: = 0.0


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
	world = 0
	_theme()
	resized.connect(_on_resized)
	set_process(true)


func _process(d: float) -> void :
	_t += d
	if toast_t > 0.0:
		toast_t -= d
		if toast_t <= 0.0:
			toast_box.visible = false


func _on_resized() -> void :
	match screen:
		"balcao":
			show_balcao()
		"colecao":
			show_colecao()
		"missoes":
			show_missoes()
		"shop_old":
			show_shop(shop_back)
		"end":
			if end_args.size() == 3:
				show_end(end_args[0], end_args[1], end_args[2], false)


func toast(t: String) -> void :
	toast_lbl.text = t
	toast_box.visible = true
	toast_box.reset_size()
	move_child(toast_box, -1)
	toast_t = 2.6


# ---------------------------------------------------------------- entrada

# view: "play" | "shop" | "colecao" | "missoes" | "desafio" | "balcao"
# (true = "shop" por compatibilidade). "play"/"desafio" começam a partida na
# hora; se não der (sem energia), o balcão abre com o aviso.
func open(view: Variant = "play") -> void :
	var v: = "shop" if (view is bool and view) else ("play" if view is bool else String(view))
	match v:
		"shop":
			show_shop("balcao")
		"colecao":
			show_colecao()
		"missoes":
			show_missoes()
		"balcao":
			show_balcao()
		"desafio":
			start_run(true)
		_:
			start_run(false)


static func level_open(mg_id: String, lvl: int, prog_d: Dictionary, open_all: bool) -> bool:
	if open_all:
		return true
	var ws: = MGR.worlds(mg_id)
	var w: Dictionary = ws[MGR.world_of(mg_id, lvl)]
	if stars_in(prog_d) < int(w.get("stars_needed", 0)):
		return false
	return lvl <= 1 or int(prog_d.get("stars", {}).get(str(lvl - 1), 0)) > 0


static func world_open(mg_id: String, wi: int, prog_d: Dictionary, open_all: bool) -> bool:
	if open_all:
		return true
	return stars_in(prog_d) >= int(MGR.worlds(mg_id)[wi].get("stars_needed", 0))


static func stars_in(prog_d: Dictionary) -> int:
	var n: = 0
	for k: String in prog_d.get("stars", {}):
		n += int(prog_d["stars"][k])
	return n


func prog() -> Dictionary:
	return st.mg_progress.get(id, {"stars": {}, "best": {}, "tickets": 0, "unlocked": [], "equip": {}, "meta": {}})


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


# ---------------------------------------------------------------- partida

func start_run(daily: = false, level: = 0) -> bool:
	var opts: = {"daily": daily, "level": level}
	var err: String = host.mg_launch(opts)
	if err != "":
		if screen == "" or screen == "play":
			show_balcao()
		toast(MSG.get(err, "Faltam recursos para jogar." if err.begins_with("falta_") else "Não dá para jogar agora."))
		return false
	last_opts = opts
	return true


# Chamado pelo anfitrião depois de cobrar a energia: monta a partida sorteada.
func new_run(opts: Dictionary) -> Dictionary:
	var daily: = bool(opts.get("daily", false))
	run = st.mg_run_new(id, daily)
	var lvl: = int(opts.get("level", 0))
	if lvl <= 0:
		lvl = 1 if MGR.run_mode(id) else MGR.pick_level(id, int(run["seed"]), int(run["pimenta"]))
	run["level"] = clampi(lvl, 1, n_levels)
	world = MGR.world_of(id, int(run["level"]))
	return run


# ctx que o jogo recebe (o anfitrião junta o resto: palácio, ilha, destaque).
func game_ctx(r: Dictionary) -> Dictionary:
	var p: Dictionary = st.mg_progress.get(id, st.mg_blank()).duplicate(true)
	var lvl: = int(r.get("level", 1))
	return {"level": lvl, "run": r, "seed": int(r.get("seed", 7)), "progress": p, "equip": p.get("equip", {}),
		"theme": world_theme(lvl)}


func host_game(node: Control) -> void :
	_clear_page()
	screen = "play"
	game = node
	toast_box.visible = false
	add_child(node)
	move_child(toast_box, -1)


func close() -> void :
	host.mg_close()


func _save() -> void :
	if host != null and host.has_method("save_now"):
		host.save_now()


# ---------------------------------------------------------------- páginas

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


func _paint_deco() -> void :
	var sz: = deco.size
	var base: = bg.color
	var r: = RandomNumberGenerator.new()
	r.seed = 77 + world
	for i in 26:
		var p: = Vector2(r.randf() * sz.x, r.randf() * sz.y)
		deco.draw_circle(p, r.randf_range(30, 120), base.lightened(0.06 + r.randf() * 0.05))
	if screen == "balcao":
		return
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
	var t: = _outlined(title, 36, Color.WHITE, 12)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	t.clip_text = true
	t.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	h.add_child(t)
	h.add_child(_ticket_pill())
	return h


func _outlined(text: String, sz: int, col: Color, outline: = 10) -> Label:
	var t: = Ui.label(text, sz, col, 800)
	t.add_theme_color_override("font_outline_color", INK)
	t.add_theme_constant_override("outline_size", outline)
	return t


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


func _energy_pill() -> Control:
	var pill: = PanelContainer.new()
	pill.name = "mg_energy"
	pill.add_theme_stylebox_override("panel", Base.sbox_cached(Ui.PAPER, INK, 20, 3))
	pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var h: = HBoxContainer.new()
	h.add_theme_constant_override("separation", 6)
	pill.add_child(h)
	h.add_child(_icon_ctl("raio", 34, Ui.GOLD))
	var l: = Ui.label("%d/%d" % [st.mg_energy, st.mg_energy_max()], 26, INK, 800)
	l.name = "mg_energy_n"
	h.add_child(l)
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


# ---------------------------------------------------------------- desenhos (tudo em código)

func _icon_ctl(kind: String, s: float, col: Color) -> Control:
	var c: = Control.new()
	c.custom_minimum_size = Vector2(s, s)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.draw.connect( func() -> void : draw_icon(c, kind, Vector2(s, s) * 0.5, s, col))
	return c


# Ícones goofy com contorno grosso: raio, sacola, album, lista, trofeu, calendario, pimenta, play.
static func draw_icon(ci: CanvasItem, kind: String, c: Vector2, s: float, col: Color, extra: = "") -> void :
	var k: = s / 100.0
	var ow: = maxf(2.0, 5.0 * k)
	match kind:
		"raio":
			var pts: = PackedVector2Array([Vector2(8, -46), Vector2(-30, 6), Vector2(-4, 6), Vector2(-14, 46), Vector2(30, -10), Vector2(4, -10), Vector2(16, -46)])
			_poly(ci, pts, c, k, col, ow)
		"sacola":
			ci.draw_arc(c + Vector2(0, -22) * k, 22 * k, PI, TAU, 18, INK, 9 * k)
			ci.draw_arc(c + Vector2(0, -22) * k, 22 * k, PI, TAU, 18, col.lightened(0.3), 4 * k)
			_poly(ci, PackedVector2Array([Vector2(-40, -22), Vector2(40, -22), Vector2(46, 44), Vector2(-46, 44)]), c, k, col, ow)
			ci.draw_circle(c + Vector2(0, 12) * k, 17 * k, INK)
			ci.draw_circle(c + Vector2(0, 12) * k, 13 * k, Ui.GOLD.lightened(0.2))
			_star_shape(ci, c + Vector2(0, 12) * k, 8 * k, Ui.GOLD.darkened(0.3))
		"album":
			_poly(ci, PackedVector2Array([Vector2(-44, -40), Vector2(0, -32), Vector2(44, -40), Vector2(44, 40), Vector2(0, 46), Vector2(-44, 40)]), c, k, col, ow)
			ci.draw_line(c + Vector2(0, -32) * k, c + Vector2(0, 46) * k, INK, ow)
			_star_shape(ci, c + Vector2(-22, 2) * k, 15 * k, Ui.GOLD, INK, ow * 0.6)
			ci.draw_circle(c + Vector2(22, 2) * k, 13 * k, INK)
			ci.draw_circle(c + Vector2(22, 2) * k, 10 * k, Ui.BLUE.lightened(0.3))
		"lista":
			_poly(ci, PackedVector2Array([Vector2(-36, -44), Vector2(36, -44), Vector2(36, 46), Vector2(-36, 46)]), c, k, CREAM, ow)
			ci.draw_rect(Rect2(c + Vector2(-16, -52) * k, Vector2(32, 14) * k), col)
			ci.draw_rect(Rect2(c + Vector2(-16, -52) * k, Vector2(32, 14) * k), INK, false, ow * 0.7)
			for i in 3:
				var y: = -18.0 + i * 24.0
				var done: = i < 2
				ci.draw_rect(Rect2(c + Vector2(-26, y - 8) * k, Vector2(16, 16) * k), INK, false, ow * 0.6)
				if done:
					ci.draw_polyline(PackedVector2Array([c + Vector2(-24, y) * k, c + Vector2(-18, y + 6) * k, c + Vector2(-8, y - 10) * k]), Ui.GREEN.darkened(0.2), ow)
				ci.draw_line(c + Vector2(-2, y) * k, c + Vector2(26, y) * k, INK.lightened(0.3), ow * 0.6)
		"trofeu":
			ci.draw_arc(c + Vector2(-34, -18) * k, 14 * k, PI * 0.5, PI * 1.5, 12, INK, 8 * k)
			ci.draw_arc(c + Vector2(34, -18) * k, 14 * k, -PI * 0.5, PI * 0.5, 12, INK, 8 * k)
			_poly(ci, PackedVector2Array([Vector2(-34, -42), Vector2(34, -42), Vector2(26, 0), Vector2(8, 14), Vector2(8, 26), Vector2(-8, 26), Vector2(-8, 14), Vector2(-26, 0)]), c, k, col, ow)
			_poly(ci, PackedVector2Array([Vector2(-28, 26), Vector2(28, 26), Vector2(32, 46), Vector2(-32, 46)]), c, k, Ui.WOOD, ow)
			_star_shape(ci, c + Vector2(0, -20) * k, 12 * k, CREAM)
		"calendario":
			_poly(ci, PackedVector2Array([Vector2(-42, -34), Vector2(42, -34), Vector2(42, 44), Vector2(-42, 44)]), c, k, CREAM, ow)
			ci.draw_rect(Rect2(c + Vector2(-42, -34) * k, Vector2(84, 24) * k), col)
			ci.draw_rect(Rect2(c + Vector2(-42, -34) * k, Vector2(84, 24) * k), INK, false, ow)
			for sx: float in [-22.0, 22.0]:
				ci.draw_line(c + Vector2(sx, -46) * k, c + Vector2(sx, -26) * k, INK, ow * 1.4)
			if extra != "":
				var f: = L.font(800)
				var fs: = int(40 * k)
				var w: = f.get_string_size(extra, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
				ci.draw_string(f, c + Vector2(-w * 0.5, 34 * k), extra, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, INK)
		"pimenta":
			draw_chili(ci, c, s, col)
		"play":
			_poly(ci, PackedVector2Array([Vector2(-28, -40), Vector2(40, 0), Vector2(-28, 40)]), c, k, col, ow)
		_:
			_star_shape(ci, c, 40 * k, col, INK, ow)


static func _poly(ci: CanvasItem, pts: PackedVector2Array, c: Vector2, k: float, col: Color, ow: float) -> void :
	var p: = PackedVector2Array()
	for v: Vector2 in pts:
		p.append(c + v * k)
	ci.draw_colored_polygon(p, col)
	p.append(p[0])
	ci.draw_polyline(p, INK, ow, true)


# Pimenta goofy: corpo curvo afinando, cabo verde e um brilho.
static func draw_chili(ci: CanvasItem, c: Vector2, s: float, col: Color, wob: = 0.0) -> void :
	var k: = s / 100.0
	var pts: Array = []
	for i in 13:
		var t: = i / 12.0
		var a: = lerpf(-0.9, 1.5, t) + wob
		pts.append([c + Vector2(cos(a) * 34.0 - 4.0, sin(a) * 34.0 - 6.0) * k + Vector2(-10, 0) * k * t, lerpf(17.0, 4.0, t * t) * k])
	for e: Array in pts:
		ci.draw_circle(e[0], float(e[1]) + 4.0 * k, INK)
	for e: Array in pts:
		ci.draw_circle(e[0], float(e[1]), col)
	var p0: Vector2 = pts[0][0]
	ci.draw_line(p0 + Vector2(4, -12) * k, p0 + Vector2(16, -30) * k, INK, 12 * k)
	ci.draw_line(p0 + Vector2(4, -12) * k, p0 + Vector2(16, -30) * k, Ui.GREEN, 6 * k)
	ci.draw_circle(p0 + Vector2(2, -8) * k, 10 * k, INK)
	ci.draw_circle(p0 + Vector2(2, -8) * k, 7 * k, Ui.GREEN.lightened(0.1))
	ci.draw_circle(pts[3][0] + Vector2(-4, -6) * k, 4.5 * k, Color(1, 1, 1, 0.75))


# Peça da coleção: formato pelo tipo; trancada vira silhueta escura.
static func draw_piece(ci: CanvasItem, it: Dictionary, c: Vector2, s: float, owned: bool) -> void :
	var k: = s / 100.0
	var col: Color = it.get("color", Ui.GOLD) if owned else Color(0.18, 0.14, 0.2)
	var col2: Color = it.get("color2", col.darkened(0.3)) if owned else col
	var ow: = maxf(2.0, 4.5 * k)
	match String(it.get("shape", "")):
		"peixe":
			_poly(ci, PackedVector2Array([Vector2(26, 0), Vector2(48, -22), Vector2(48, 22)]), c, k, col2, ow)
			var body: = PackedVector2Array()
			for i in 24:
				var a: = i * TAU / 24.0
				body.append(Vector2(cos(a) * 36.0 - 6.0, sin(a) * 22.0))
			_poly(ci, body, c, k, col, ow)
			if owned:
				ci.draw_circle(c + Vector2(-24, -5) * k, 6 * k, Color.WHITE)
				ci.draw_circle(c + Vector2(-23, -5) * k, 3 * k, INK)
		"bicho":
			for sx: float in [-18.0, 18.0]:
				ci.draw_line(c + Vector2(sx, 18) * k, c + Vector2(sx * 1.2, 40) * k, INK, ow * 1.2)
			ci.draw_circle(c, 38 * k, INK)
			ci.draw_circle(c, 33 * k, col)
			if owned:
				for sx: float in [-12.0, 12.0]:
					ci.draw_circle(c + Vector2(sx, -6) * k, 9 * k, Color.WHITE)
					ci.draw_circle(c + Vector2(sx + 2, -5) * k, 4.5 * k, INK)
				ci.draw_arc(c + Vector2(0, 10) * k, 10 * k, 0.3, PI - 0.3, 8, INK, ow * 0.7)
		"reliquia":
			_poly(ci, PackedVector2Array([Vector2(0, -44), Vector2(36, -10), Vector2(0, 44), Vector2(-36, -10)]), c, k, col, ow)
			if owned:
				ci.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -34) * k, c + Vector2(14, -10) * k, c + Vector2(0, -4) * k]), Color(1, 1, 1, 0.55))
		"bau":
			_poly(ci, PackedVector2Array([Vector2(-42, -6), Vector2(42, -6), Vector2(42, 36), Vector2(-42, 36)]), c, k, col, ow)
			_poly(ci, PackedVector2Array([Vector2(-42, -6), Vector2(-36, -30), Vector2(36, -30), Vector2(42, -6)]), c, k, col.darkened(0.15), ow)
			ci.draw_rect(Rect2(c + Vector2(-8, -12) * k, Vector2(16, 20) * k), Ui.GOLD if owned else col)
			ci.draw_rect(Rect2(c + Vector2(-8, -12) * k, Vector2(16, 20) * k), INK, false, ow * 0.7)
		_:
			_star_shape(ci, c, 42 * k, col, INK, ow)
	if not owned:
		var f: = L.font(800)
		var fs: = int(44 * k)
		var w: = f.get_string_size("?", HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		ci.draw_string_outline(f, c + Vector2(-w * 0.5, 16 * k), "?", HORIZONTAL_ALIGNMENT_LEFT, -1, fs, int(8 * k), INK)
		ci.draw_string(f, c + Vector2(-w * 0.5, 16 * k), "?", HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(1, 1, 1, 0.85))


# Toldo listrado de barraca de festa, com babado e sombra.
func _paint_awning(ci: Control, h: float) -> void :
	var w: = ci.size.x
	var sw: = 86.0
	var n: = int(ceil(w / sw)) + 1
	ci.draw_rect(Rect2(0, h - 4, w, 22), Color(0, 0, 0, 0.18))
	for i in n:
		var x: = i * sw - fmod(w * 0.5, sw)
		var col: = Ui.RED if i % 2 == 0 else CREAM
		ci.draw_rect(Rect2(x, 0, sw, h - 20), col)
		ci.draw_circle(Vector2(x + sw * 0.5, h - 20), sw * 0.5, col)
		ci.draw_arc(Vector2(x + sw * 0.5, h - 20), sw * 0.5, 0.0, PI, 16, INK, 4.0, true)
		ci.draw_line(Vector2(x, 0), Vector2(x, h - 20), INK.lightened(0.2), 2.0)
	ci.draw_rect(Rect2(0, 0, w, 14), Ui.WOOD.darkened(0.35))
	ci.draw_line(Vector2(0, 14), Vector2(w, 14), INK, 4.0)


# Bancada de madeira no pé da tela.
func _paint_counter(ci: Control, top: float) -> void :
	var w: = ci.size.x
	var hh: = ci.size.y
	ci.draw_rect(Rect2(0, top, w, hh - top), Ui.WOOD.darkened(0.1))
	ci.draw_rect(Rect2(0, top - 10, w, 14), Ui.WOOD.lightened(0.15))
	ci.draw_line(Vector2(0, top - 10), Vector2(w, top - 10), INK, 4.0)
	ci.draw_line(Vector2(0, top + 4), Vector2(w, top + 4), INK, 3.0)
	var x: = 0.0
	var i: = 0
	while x < w:
		ci.draw_line(Vector2(x, top + 4), Vector2(x, hh), INK.lightened(0.15), 2.5)
		x += 120.0 + (i % 3) * 30.0
		i += 1


# ---------------------------------------------------------------- balcão

func show_balcao() -> void :
	screen = "balcao"
	world = 0
	_theme()
	var p: = _new_page("mg_balcao")
	var W: = size.x if size.x > 10.0 else 1280.0
	var H: = size.y if size.y > 10.0 else 720.0
	var compact: = H < 690.0
	var awn: = 92.0 if not compact else 80.0
	var art: = Control.new()
	art.name = "balcao_art"
	art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	art.draw.connect( func() -> void :
		_paint_counter(art, H - 34.0)
		_paint_awning(art, awn))
	p.add_child(art)
	# placa com o nome, pendurada no toldo
	var sign_w: = clampf(W * 0.4, 380.0, 620.0)
	var sign_pc: = PanelContainer.new()
	sign_pc.name = "balcao_placa"
	var ss: = Base.sbox_cached(Ui.WOOD.lightened(0.1), INK, 18, 5)
	sign_pc.add_theme_stylebox_override("panel", ss)
	sign_pc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sign_pc.position = Vector2((W - sign_w) * 0.5, awn - 26.0)
	sign_pc.size = Vector2(sign_w, 0)
	sign_pc.custom_minimum_size = Vector2(sign_w, 0)
	p.add_child(sign_pc)
	var sv: = VBoxContainer.new()
	sv.add_theme_constant_override("separation", -8)
	sign_pc.add_child(sv)
	var tl: = _outlined(String(info["name"]), 40 if not compact else 34, CREAM, 12)
	tl.name = "balcao_titulo"
	tl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tl.clip_text = true
	tl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	sv.add_child(tl)
	var gl: = Ui.label(String(info.get("genre", "")), 17, INK, 800)
	gl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sv.add_child(gl)
	# barra de cima: sair | fichas + energia
	var ex: = Ui.button("Sair", Ui.RED, 22)
	ex.name = "btn_balcao_exit"
	ex.position = Vector2(16, 18)
	ex.custom_minimum_size = Vector2(112, 58)
	ex.pressed.connect(close)
	p.add_child(ex)
	var right: = HBoxContainer.new()
	right.add_theme_constant_override("separation", 10)
	right.add_child(_energy_pill())
	right.add_child(_ticket_pill())
	p.add_child(right)
	right.reset_size()
	right.position = Vector2(W - right.get_combined_minimum_size().x - 16, 18)
	# colunas
	var top: = awn + (70.0 if not compact else 58.0)
	var bottom: = H - 46.0
	var gap: = 16.0
	var colw: = (W - 48.0 - gap) * 0.5
	var left: = VBoxContainer.new()
	left.name = "balcao_esq"
	left.add_theme_constant_override("separation", 12)
	left.position = Vector2(24, top)
	left.size = Vector2(colw, bottom - top)
	p.add_child(left)
	var avail: = bottom - top
	left.add_child(_play_button(clampf(avail * 0.38, 130.0, 190.0)))
	left.add_child(_pimenta_row())
	var dl: = _daily_card()
	dl.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left.add_child(dl)
	var grid: = GridContainer.new()
	grid.name = "balcao_grade"
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 14)
	grid.position = Vector2(24 + colw + gap, top)
	grid.size = Vector2(colw, avail)
	p.add_child(grid)
	var tile: = Vector2((colw - 14.0) * 0.5, (avail - 14.0) * 0.5)
	var col_all: Array = MGR.collection(id)
	var owned: Dictionary = st.mg_col_owned(id)
	var n_own: = 0
	for c: Dictionary in col_all:
		if owned.has(String(c["id"])):
			n_own += 1
	var ms: Array = st.mg_missions(id)
	var n_done: = 0
	for m: Dictionary in ms:
		if m.get("done", false):
			n_done += 1
	var br: Dictionary = st.mg_best_run(id)
	var ups: Array = MGR.upgrades(id)
	var up_n: = 0
	for u: Dictionary in ups:
		up_n += st.mg_up_level(id, String(u["id"]))
	grid.add_child(_tile("btn_balcao_shop", "Loja", "Melhorias: %d" % up_n, "sacola", Ui.GOLD.darkened(0.08), tile, func() -> void : show_shop("balcao")))
	grid.add_child(_tile("btn_balcao_col", "Coleção", ("%d de %d" % [n_own, col_all.size()]) if not col_all.is_empty() else "Em breve", "album", Ui.BLUE, tile, show_colecao))
	grid.add_child(_tile("btn_balcao_missoes", "Missões", "%d de %d feitas" % [n_done, ms.size()], "lista", PURPLE, tile, show_missoes))
	var rec_sub: = "Ainda sem recorde"
	if not br.is_empty():
		rec_sub = "%d pts · %s" % [int(br.get("score", 0)), fmt_secs(float(br.get("time", 0.0)))]
	grid.add_child(_tile("btn_balcao_recorde", "Recorde", rec_sub, "trofeu", ORANGE, tile, func() -> void :
		if br.is_empty():
			toast("Jogue uma partida para marcar seu recorde!")
		else:
			toast("Recorde: %d pontos em %s, %d chefe%s, Pimenta %d" % [int(br.get("score", 0)), fmt_secs(float(br.get("time", 0.0))),
				int(br.get("bosses", 0)), "" if int(br.get("bosses", 0)) == 1 else "s", int(br.get("pimenta", 0))])))


func _play_button(h: float) -> Control:
	var b: = Button.new()
	b.name = "btn_balcao_play"
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(0, h)
	var g: = Ui.GREEN
	b.add_theme_stylebox_override("normal", Base.sbox_cached(g, INK, 30, 6))
	b.add_theme_stylebox_override("hover", Base.sbox_cached(g.lightened(0.08), INK, 30, 6))
	b.add_theme_stylebox_override("pressed", Base.sbox_cached(g.darkened(0.12), INK, 30, 6))
	b.add_theme_stylebox_override("disabled", Base.sbox_cached(Color(0.55, 0.55, 0.58), INK, 30, 6))
	var can: String = st.mg_can(info, true)
	b.pressed.connect( func() -> void : start_run(false))
	var art: = Control.new()
	art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(art)
	var font: = L.font(800)
	var pim: int = st.mg_pimenta_sel(id)
	art.draw.connect( func() -> void :
		var sz: = art.size
		var cy: = sz.y * 0.5
		var r: = minf(sz.y * 0.32, 56.0)
		var cx: = 30.0 + r
		art.draw_circle(Vector2(cx, cy + 4), r, Color(0, 0, 0, 0.18))
		art.draw_circle(Vector2(cx, cy), r, CREAM)
		art.draw_arc(Vector2(cx, cy), r, 0, TAU, 32, INK, 5.0, true)
		draw_icon(art, "play", Vector2(cx + r * 0.1, cy), r * 1.15, Ui.GREEN.darkened(0.1))
		var fs: = int(clampf(sz.y * 0.36, 44.0, 70.0))
		var tx: = cx + r + 22.0
		var ty: = cy + fs * 0.18
		art.draw_string_outline(font, Vector2(tx, ty), "JOGAR", HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 14, INK)
		art.draw_string(font, Vector2(tx, ty), "JOGAR", HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color.WHITE)
		var sub: = "Partida sorteada  ·  1 de energia" if can == "" else ("Sem energia agora" if can == "sem_energia" else "Faltam recursos")
		art.draw_string(font, Vector2(tx + 2, ty + 32), sub, HORIZONTAL_ALIGNMENT_LEFT, sz.x - tx - 10, 20, INK.lightened(0.05))
		if pim > 0:
			for i in pim:
				draw_chili(art, Vector2(sz.x - 34 - i * 30, 34), 46, CHILI, sin(_t * 4.0 + i) * 0.08))
	if pim > 0:
		var tm: = Timer.new()
		tm.wait_time = 0.05
		tm.autostart = true
		tm.timeout.connect(art.queue_redraw)
		art.add_child(tm)
	if can == "":
		b.pivot_offset = Vector2(200, h * 0.5)
		b.resized.connect( func() -> void : b.pivot_offset = b.size * 0.5)
		var tw: = b.create_tween().set_loops()
		tw.tween_property(b, "scale", Vector2(1.025, 1.025), 0.55).set_trans(Tween.TRANS_SINE)
		tw.tween_property(b, "scale", Vector2.ONE, 0.55).set_trans(Tween.TRANS_SINE)
	return b


func _pimenta_row() -> Control:
	var pc: = PanelContainer.new()
	pc.name = "balcao_pimenta"
	pc.add_theme_stylebox_override("panel", Base.sbox_cached(CREAM, INK, 20, 4))
	pc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var h: = HBoxContainer.new()
	h.add_theme_constant_override("separation", 8)
	pc.add_child(h)
	var mx: int = st.mg_pimenta_max(id)
	if mx <= 0:
		h.add_child(_icon_ctl("pimenta", 52, Color(0.3, 0.25, 0.3)))
		var l: = Ui.label("Vença uma partida para abrir a Pimenta:\nmais difícil, paga mais %s." % String(tk["plural"]).to_lower(), 18, INK, 800)
		l.name = "pim_trancada"
		h.add_child(l)
		return pc
	var sel: int = st.mg_pimenta_sel(id)
	var t: = Ui.label("Pimenta", 22, INK, 800)
	t.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(t)
	for i in range(0, _pim_cap() + 1):
		var open: = i <= mx
		var on: = i == sel
		var b: = Button.new()
		b.name = "pim_%d" % i
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(54, 56)
		var bc: = Ui.GOLD if on else (Color.WHITE if open else Color(0.7, 0.68, 0.66))
		b.add_theme_stylebox_override("normal", Base.sbox_cached(bc, INK, 14, 4 if on else 3))
		b.add_theme_stylebox_override("hover", Base.sbox_cached(bc.lightened(0.1), INK, 14, 4 if on else 3))
		b.add_theme_stylebox_override("pressed", Base.sbox_cached(bc.darkened(0.1), INK, 14, 4))
		b.add_theme_stylebox_override("disabled", Base.sbox_cached(bc, INK.lightened(0.4), 14, 3))
		b.disabled = not open
		var ic: = Control.new()
		ic.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var ii: = i
		var font: = L.font(800)
		ic.draw.connect( func() -> void :
			if ii == 0:
				var w0: = font.get_string_size("0", HORIZONTAL_ALIGNMENT_LEFT, -1, 30).x
				ic.draw_string(font, Vector2((ic.size.x - w0) * 0.5, ic.size.y * 0.5 + 11), "0", HORIZONTAL_ALIGNMENT_LEFT, -1, 30, INK)
			else:
				draw_chili(ic, ic.size * 0.5 + Vector2(-2, 2), 44, CHILI if open else Color(0.35, 0.3, 0.32))
				ic.draw_string_outline(font, Vector2(ic.size.x - 18, ic.size.y - 6), str(ii), HORIZONTAL_ALIGNMENT_LEFT, -1, 20, 6, INK)
				ic.draw_string(font, Vector2(ic.size.x - 18, ic.size.y - 6), str(ii), HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color.WHITE))
		b.add_child(ic)
		b.pressed.connect( func() -> void :
			st.mg_set_pimenta(id, ii)
			_save()
			show_balcao())
		h.add_child(b)
	var m: = Ui.label("x%s" % _mult_txt(st.mg_pimenta_mult(sel)), 22, CHILI.darkened(0.2), 800)
	m.name = "pim_mult"
	m.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(m)
	return pc


func _pim_cap() -> int:
	return int(st.MG_PIMENTA_MAX)


static func _mult_txt(m: float) -> String:
	return ("%.2f" % m).trim_suffix("0").trim_suffix("0").trim_suffix(".").replace(".", ",")


func _daily_card() -> Control:
	var pc: = PanelContainer.new()
	pc.name = "balcao_desafio"
	pc.add_theme_stylebox_override("panel", Base.sbox_cached(Color(1.0, 0.86, 0.45), INK, 22, 4))
	pc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var h: = HBoxContainer.new()
	h.add_theme_constant_override("separation", 12)
	pc.add_child(h)
	var dt: = Time.get_datetime_dict_from_unix_time(int(st.mg_day()) * 86400)
	var dayn: = str(int(dt.get("day", 1)))
	var ic: = Control.new()
	ic.custom_minimum_size = Vector2(78, 78)
	ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ic.draw.connect( func() -> void : draw_icon(ic, "calendario", Vector2(39, 41), 76, Ui.RED, dayn))
	h.add_child(ic)
	var v: = VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 0)
	h.add_child(v)
	v.add_child(Ui.label("Desafio do Dia", 26, INK, 800))
	var won: bool = st.mg_daily_won(id)
	var d: = Ui.label("Vencido hoje! Volte amanhã." if won else "A mesma partida para todo mundo hoje.\n1ª vitória: +%d %s e +%d moedas" % [st.MG_DAILY_TICKETS, String(tk["plural"]).to_lower(), st.MG_DAILY_COINS], 17, INK.lightened(0.15) if not won else Ui.GREEN.darkened(0.35), 800)
	d.name = "desafio_txt"
	d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(d)
	var b: = Ui.button("Jogar" if not won else "De novo", ORANGE.darkened(0.05) if not won else Ui.WOOD, 24)
	b.name = "btn_balcao_daily"
	b.custom_minimum_size = Vector2(124, 64)
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.pressed.connect( func() -> void : start_run(true))
	h.add_child(b)
	return pc


func _tile(nm: String, title: String, sub: String, icon: String, col: Color, sz: Vector2, cb: Callable) -> Button:
	var b: = Button.new()
	b.name = nm
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = sz
	b.add_theme_stylebox_override("normal", Base.sbox_cached(col, INK, 26, 5))
	b.add_theme_stylebox_override("hover", Base.sbox_cached(col.lightened(0.08), INK, 26, 5))
	b.add_theme_stylebox_override("pressed", Base.sbox_cached(col.darkened(0.12), INK, 26, 5))
	b.pressed.connect(cb)
	var art: = Control.new()
	art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(art)
	var font: = L.font(800)
	art.draw.connect( func() -> void :
		var s: = art.size
		var ic: = clampf(minf(s.x * 0.42, s.y * 0.46), 56.0, 120.0)
		var c: = Vector2(s.x * 0.5, 14.0 + ic * 0.55)
		art.draw_circle(c + Vector2(0, 4), ic * 0.62, Color(0, 0, 0, 0.15))
		art.draw_circle(c, ic * 0.62, col.lightened(0.35))
		draw_icon(art, icon, c, ic, col.lightened(0.1) if icon != "album" else Ui.RED)
		var fs: = int(clampf(s.y * 0.13, 24.0, 34.0))
		var tw: = font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		var ty: = c.y + ic * 0.62 + fs + 4.0
		art.draw_string_outline(font, Vector2((s.x - tw) * 0.5, ty), title, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 10, INK)
		art.draw_string(font, Vector2((s.x - tw) * 0.5, ty), title, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color.WHITE)
		var ss: = 18
		var sw: = minf(font.get_string_size(sub, HORIZONTAL_ALIGNMENT_LEFT, -1, ss).x, s.x - 16)
		art.draw_string(font, Vector2((s.x - sw) * 0.5, ty + 26), sub, HORIZONTAL_ALIGNMENT_LEFT, s.x - 16, ss, INK))
	return b


static func fmt_secs(t: float) -> String:
	var s: = int(round(t))
	return "%d:%02d" % [s / 60, s % 60]


# ---------------------------------------------------------------- coleção

func show_colecao() -> void :
	screen = "colecao"
	_theme()
	var p: = _new_page("mg_colecao")
	_top_bar(p, "btn_col_back", "Voltar", show_balcao, "Coleção · " + String(info["name"]))
	var cat: Array = MGR.collection(id)
	var owned: Dictionary = st.mg_col_owned(id)
	if cat.is_empty():
		var card: = PanelContainer.new()
		card.name = "col_vazia"
		card.add_theme_stylebox_override("panel", Base.sbox_cached(CREAM, INK, 30, 5))
		card.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
		card.grow_horizontal = Control.GROW_DIRECTION_BOTH
		card.grow_vertical = Control.GROW_DIRECTION_BOTH
		card.offset_top = 40
		p.add_child(card)
		var v: = VBoxContainer.new()
		v.add_theme_constant_override("separation", 6)
		card.add_child(v)
		var ic: = _icon_ctl("album", 140, Ui.BLUE)
		ic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		v.add_child(ic)
		var t: = Ui.label("A coleção deste jogo\nchega na próxima atualização!", 32, INK, 800)
		t.name = "col_em_breve"
		t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(t)
		var s: = Ui.label("Cada peça nova vai render +%d %s." % [st.MG_TICKETS_COL, String(tk["plural"]).to_lower()], 20, INK.lightened(0.3), 800)
		s.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(s)
		return
	var n_own: = 0
	for c: Dictionary in cat:
		if owned.has(String(c["id"])):
			n_own += 1
	var bar: = Control.new()
	bar.name = "col_barra"
	bar.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	bar.offset_left = 30;bar.offset_right = -30;bar.offset_top = 114;bar.offset_bottom = 162
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var font: = L.font(800)
	var frac: = float(n_own) / maxf(1.0, cat.size())
	var txt: = "%d de %d peças  ·  +%d %s por peça nova" % [n_own, cat.size(), st.MG_TICKETS_COL, String(tk["plural"]).to_lower()]
	bar.draw.connect( func() -> void :
		var r: = Rect2(Vector2.ZERO, bar.size)
		bar.draw_style_box(Base.sbox_cached(CREAM, INK, 18, 4), r)
		if frac > 0.0:
			bar.draw_style_box(Base.flat_cached(Ui.GREEN, 14), Rect2(Vector2(5, 5), Vector2((r.size.x - 10) * frac, r.size.y - 12)))
		bar.draw_string_outline(font, Vector2(20, 32), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, 8, INK)
		bar.draw_string(font, Vector2(20, 32), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color.WHITE))
	p.add_child(bar)
	var sc: ScrollContainer = Scroll.new()
	sc.name = "col_scroll"
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	sc.offset_left = 24;sc.offset_right = -24;sc.offset_top = 176;sc.offset_bottom = -14
	p.add_child(sc)
	var center: = CenterContainer.new()
	center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center.mouse_filter = Control.MOUSE_FILTER_PASS
	sc.add_child(center)
	var grid: = GridContainer.new()
	grid.name = "col_grid"
	var cell: = Vector2(150, 164)
	grid.columns = clampi(int((size.x - 48) / (cell.x + 12)), 3, 12)
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 12)
	grid.mouse_filter = Control.MOUSE_FILTER_PASS
	center.add_child(grid)
	for c: Dictionary in cat:
		grid.add_child(_piece_card(c, owned.has(String(c["id"])), cell))


func _piece_card(it: Dictionary, owned: bool, cell: Vector2) -> Control:
	var pc: = Control.new()
	pc.name = "col_" + String(it["id"])
	pc.custom_minimum_size = cell
	pc.mouse_filter = Control.MOUSE_FILTER_PASS
	var rare: = String(it.get("rare", "comum"))
	var rc: Color = {"comum": CREAM, "rara": Color(0.75, 0.88, 1.0), "lendaria": Color(1.0, 0.86, 0.45), "chefe": Color(1.0, 0.7, 0.62)}.get(rare, CREAM)
	var font: = L.font(800)
	var nm: = String(it.get("name", "?")) if owned else "???"
	pc.draw.connect( func() -> void :
		var r: = Rect2(Vector2.ZERO, pc.size)
		pc.draw_style_box(Base.sbox_cached(rc if owned else Color(0.55, 0.5, 0.56), INK, 20, 4), r)
		draw_piece(pc, it, Vector2(r.size.x * 0.5, 62), 104, owned)
		var fs: = 17
		var lines: = _wrap2(font, nm, fs, r.size.x - 14)
		for i in lines.size():
			var w: = font.get_string_size(lines[i], HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
			pc.draw_string(font, Vector2((r.size.x - w) * 0.5, 128 + i * 19), lines[i], HORIZONTAL_ALIGNMENT_LEFT, -1, fs, INK if owned else Color(1, 1, 1, 0.8)))
	return pc


static func _wrap2(font: Font, t: String, fs: int, w: float) -> Array:
	if font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x <= w:
		return [t]
	var words: = t.split(" ")
	var a: = ""
	var i: = 0
	while i < words.size():
		var nxt: = (a + " " + words[i]).strip_edges()
		if font.get_string_size(nxt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > w and a != "":
			break
		a = nxt
		i += 1
	var b: = " ".join(words.slice(i))
	return [a, b] if b != "" else [a]


# ---------------------------------------------------------------- missões

func show_missoes() -> void :
	screen = "missoes"
	_theme()
	var p: = _new_page("mg_missoes")
	_top_bar(p, "btn_mis_back", "Voltar", show_balcao, "Missões do dia · " + String(info["name"]))
	var ms: Array = st.mg_missions(id)
	_save()
	var v: = VBoxContainer.new()
	v.name = "mis_lista"
	v.add_theme_constant_override("separation", 14)
	var W: = size.x if size.x > 10.0 else 1280.0
	var w: = minf(W - 60.0, 900.0)
	v.position = Vector2((W - w) * 0.5, 124)
	v.size = Vector2(w, 0)
	p.add_child(v)
	for i in ms.size():
		v.add_child(_mission_card(ms[i], i, w))
	var left: = 86400.0 - fposmod(st.now + int(Time.get_time_zone_from_system().get("bias", 0)) * 60.0, 86400.0)
	var f: = _outlined("Novas missões em %s" % Ui.fmt_time(left), 24, Color.WHITE, 10)
	f.name = "mis_troca"
	f.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(f)


func _mission_card(m: Dictionary, i: int, w: float) -> Control:
	var done: bool = m.get("done", false)
	var pc: = Control.new()
	pc.name = "mis_%d" % i
	pc.custom_minimum_size = Vector2(w, 128)
	pc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var font: = L.font(800)
	var got: = int(m.get("got", 0))
	var goal: = maxi(1, int(m.get("goal", 1)))
	var txt: = String(m.get("text", ""))
	var rw: = "+%d %s" % [int(m.get("reward", 0)), String(tk["plural"] if int(m.get("reward", 0)) != 1 else tk["name"]).to_lower()]
	var tcol: Color = tk["color"]
	pc.draw.connect( func() -> void :
		var r: = Rect2(Vector2.ZERO, pc.size)
		pc.draw_style_box(Base.sbox_cached(Color(0.78, 0.95, 0.7) if done else CREAM, INK, 24, 5), r)
		var c: = Vector2(62, r.size.y * 0.5)
		pc.draw_circle(c, 40, INK)
		pc.draw_circle(c, 35, Ui.GREEN if done else PURPLE.lightened(0.2))
		if done:
			pc.draw_polyline(PackedVector2Array([c + Vector2(-18, 0), c + Vector2(-5, 14), c + Vector2(20, -14)]), Color.WHITE, 9.0)
		else:
			var n: = str(i + 1)
			var nw: = font.get_string_size(n, HORIZONTAL_ALIGNMENT_LEFT, -1, 40).x
			pc.draw_string_outline(font, c + Vector2(-nw * 0.5, 14), n, HORIZONTAL_ALIGNMENT_LEFT, -1, 40, 8, INK)
			pc.draw_string(font, c + Vector2(-nw * 0.5, 14), n, HORIZONTAL_ALIGNMENT_LEFT, -1, 40, Color.WHITE)
		pc.draw_string(font, Vector2(122, 46), txt, HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 360, 28, INK)
		var bar: = Rect2(Vector2(122, 66), Vector2(r.size.x - 360, 34))
		pc.draw_style_box(Base.sbox_cached(Color(0.88, 0.84, 0.76), INK, 14, 3), bar)
		var fr: = clampf(float(got) / goal, 0.0, 1.0)
		if fr > 0.0:
			pc.draw_style_box(Base.flat_cached(Ui.GREEN if done else PURPLE, 11), Rect2(bar.position + Vector2(4, 4), Vector2((bar.size.x - 8) * fr, bar.size.y - 10)))
		var pt: = "%d / %d" % [got, goal] if not done else "Feita!"
		var pw: = font.get_string_size(pt, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x
		pc.draw_string_outline(font, bar.position + Vector2((bar.size.x - pw) * 0.5, 24), pt, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, 6, INK)
		pc.draw_string(font, bar.position + Vector2((bar.size.x - pw) * 0.5, 24), pt, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color.WHITE)
		var rr: = Rect2(Vector2(r.size.x - 218, r.size.y * 0.5 - 32), Vector2(196, 64))
		pc.draw_style_box(Base.sbox_cached(tcol if not done else Color(0.7, 0.72, 0.7), INK, 18, 4), rr)
		var tw: = font.get_string_size(rw, HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x
		pc.draw_string_outline(font, rr.position + Vector2((rr.size.x - tw) * 0.5, 41), rw, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, 8, INK)
		pc.draw_string(font, rr.position + Vector2((rr.size.x - tw) * 0.5, 41), rw, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color.WHITE))
	return pc


# ---------------------------------------------------------------- fim de partida

func show_end(result: Dictionary, got: Dictionary, last: Dictionary, anim: = true) -> void :
	game = null
	end_args = [result, got, last]
	if result.get("quit", false):
		show_balcao()
		return
	screen = "end"
	_theme()
	var win: bool = result.get("win", false)
	var p: = _new_page("mg_end")
	var W: = size.x if size.x > 10.0 else 1280.0
	var H: = size.y if size.y > 10.0 else 720.0
	var dim: = ColorRect.new()
	dim.color = Color(0, 0, 0, 0.3)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(dim)
	var cw: = minf(W - 40.0, 980.0)
	var card: = PanelContainer.new()
	card.name = "end_card"
	var cs: = Base.sbox_cached(CREAM, INK, 34, 6).duplicate() as StyleBoxFlat
	cs.content_margin_top = 46
	cs.content_margin_left = 22
	cs.content_margin_right = 22
	cs.content_margin_bottom = 16
	card.add_theme_stylebox_override("panel", cs)
	card.custom_minimum_size = Vector2(cw, 0)
	p.add_child(card)
	var v: = VBoxContainer.new()
	v.add_theme_constant_override("separation", 10 if H >= 690.0 else 6)
	card.add_child(v)
	# faixas: pimenta / desafio
	var tags: = HBoxContainer.new()
	tags.alignment = BoxContainer.ALIGNMENT_CENTER
	tags.add_theme_constant_override("separation", 10)
	v.add_child(tags)
	var pim: = int(last.get("pimenta", 0))
	if pim > 0:
		tags.add_child(_chip("Pimenta %d  ·  %s x%s" % [pim, String(tk["plural"]).to_lower(), _mult_txt(float(last.get("mult", 1.0)))], CHILI))
	if bool(last.get("daily", false)):
		tags.add_child(_chip("Desafio do Dia", ORANGE))
	if tags.get_child_count() == 0:
		tags.add_child(_chip("Partida sorteada", Ui.BLUE))
	# quadro de números
	var stats: = HBoxContainer.new()
	stats.name = "end_stats"
	stats.alignment = BoxContainer.ALIGNMENT_CENTER
	stats.add_theme_constant_override("separation", 12)
	v.add_child(stats)
	var bosses: = int(last.get("bosses", 0))
	var sw: = (cw - 44.0 - 36.0) / 4.0
	stats.add_child(_stat_tile("end_tempo", "Tempo", fmt_secs(float(last.get("time", result.get("time", 0.0)))), "relogio", Ui.BLUE, sw))
	stats.add_child(_stat_tile("end_chefes", "Chefes", str(bosses) if bosses > 0 or MGR.run_mode(id) else "—", "coroa", PURPLE, sw))
	var rec: bool = last.get("record_run", false)
	stats.add_child(_stat_tile("end_pontos", "Pontos", str(int(result.get("score", 0))), "trofeu", ORANGE, sw, "RECORDE!" if rec else ""))
	var ft: = _stat_tile("end_fichas", String(tk["plural"]), "+%d" % int(last.get("tickets", 0)), "ficha", tk["color"], sw)
	stats.add_child(ft)
	# estoque
	var rw: = HBoxContainer.new()
	rw.name = "end_rewards"
	rw.alignment = BoxContainer.ALIGNMENT_CENTER
	rw.add_theme_constant_override("separation", 10)
	v.add_child(rw)
	if got.is_empty():
		rw.add_child(Ui.label("Nada entrou no estoque desta vez", 18, INK.lightened(0.3), 800))
	else:
		rw.add_child(Ui.label("Estoque:", 19, INK, 800))
	for k: String in got:
		var pill: = PanelContainer.new()
		pill.add_theme_stylebox_override("panel", Base.sbox_cached(Color.WHITE, Ui.WOOD.darkened(0.2), 14, 3))
		pill.add_child(Ui.label("+%d %s" % [got[k], String(D.RES_NAME.get(k, k)).to_lower()], 19, INK, 800))
		rw.add_child(pill)
	# novidades
	var news: = VBoxContainer.new()
	news.name = "end_novidades"
	news.add_theme_constant_override("separation", 4)
	v.add_child(news)
	var pim_open: = int(last.get("pimenta_open", 0))
	if pim_open > 0:
		news.add_child(_news_row("pimenta", CHILI, "Pimenta %d aberta! Escolha no balcão: mais difícil, mais %s." % [pim_open, String(tk["plural"]).to_lower()], "end_pimenta_nova"))
	if int(last.get("daily_bonus", 0)) > 0:
		news.add_child(_news_row("calendario", ORANGE, "Desafio do dia vencido! +%d %s e +%d moedas" % [int(last["daily_bonus"]), String(tk["plural"]).to_lower(), st.MG_DAILY_COINS], "end_desafio"))
	var col_new: Array = last.get("col_new", [])
	if not col_new.is_empty():
		news.add_child(_col_row(col_new))
	var mdone: Array = last.get("missions_done", [])
	if not mdone.is_empty():
		var names: = []
		var rsum: = 0
		for m: Dictionary in mdone:
			names.append(String(m.get("text", "")))
			rsum += int(m.get("reward", 0))
		news.add_child(_news_row("lista", PURPLE, ("Missão cumprida: " if mdone.size() == 1 else "Missões cumpridas: ") + ", ".join(names) + "  (+%d)" % rsum, "end_missao"))
	if news.get_child_count() == 0:
		var hint: = Ui.label("Dica: missões do dia e peças novas da coleção dão %s extras." % String(tk["plural"]).to_lower(), 17, INK.lightened(0.3), 800)
		hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		news.add_child(hint)
	# botões
	var h: = HBoxContainer.new()
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_theme_constant_override("separation", 12)
	v.add_child(h)
	var again: = Ui.button("Jogar de novo", Ui.GREEN, 28)
	again.name = "btn_end_retry"
	again.custom_minimum_size = Vector2(260, 74)
	again.pressed.connect( func() -> void : start_run(bool(last_opts.get("daily", false))))
	h.add_child(again)
	var sh: = Ui.button("Loja", Ui.GOLD.darkened(0.12), 24)
	sh.name = "btn_end_shop"
	sh.custom_minimum_size = Vector2(130, 74)
	sh.pressed.connect( func() -> void : show_shop("end"))
	h.add_child(sh)
	var bb: = Ui.button("Balcão", Ui.WOOD, 24)
	bb.name = "btn_end_balcao"
	bb.custom_minimum_size = Vector2(140, 74)
	bb.pressed.connect(show_balcao)
	h.add_child(bb)
	var ex: = Ui.button("Sair", Ui.RED, 24)
	ex.name = "btn_end_exit"
	ex.custom_minimum_size = Vector2(120, 74)
	ex.pressed.connect(close)
	h.add_child(ex)
	# faixa do título por cima da borda do cartão
	var ribbon: = Control.new()
	ribbon.name = "end_title"
	ribbon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var head: = "VITÓRIA!" if win else "FIM DE PARTIDA"
	var rcol: = Ui.GREEN if win else Ui.RED
	var font: = L.font(800)
	ribbon.draw.connect( func() -> void :
		var s: = ribbon.size
		var fs: = 46
		var tw: = font.get_string_size(head, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		var rw2: = tw + 120.0
		var x0: = (s.x - rw2) * 0.5
		for sx: float in [-1.0, 1.0]:
			var ex0: = x0 - 30.0 if sx < 0 else x0 + rw2 + 30.0
			var ix: = x0 + 10.0 if sx < 0 else x0 + rw2 - 10.0
			var tail: = PackedVector2Array([Vector2(ix, 16), Vector2(ex0, 16), Vector2(ex0 + sx * -18.0, 44), Vector2(ex0, 72), Vector2(ix, 72)])
			ribbon.draw_colored_polygon(tail, rcol.darkened(0.3))
			tail.append(tail[0])
			ribbon.draw_polyline(tail, INK, 4.0, true)
		var main: = PackedVector2Array([Vector2(x0, 0), Vector2(x0 + rw2, 0), Vector2(x0 + rw2, 62), Vector2(x0, 62)])
		ribbon.draw_colored_polygon(main, rcol)
		main.append(main[0])
		ribbon.draw_polyline(main, INK, 5.0, true)
		ribbon.draw_string_outline(font, Vector2((s.x - tw) * 0.5, 48), head, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 14, INK)
		ribbon.draw_string(font, Vector2((s.x - tw) * 0.5, 48), head, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color.WHITE)
		if win:
			for i in 2:
				var sx2: = x0 - 70.0 if i == 0 else x0 + rw2 + 70.0
				_star_shape(ribbon, Vector2(sx2, 30), 22, Ui.GOLD, INK, 3.0))
	p.add_child(ribbon)
	# posiciona (cartão centrado; faixa sobre a borda de cima)
	var place: = func() -> void :
		var csz: = card.get_combined_minimum_size()
		card.size = Vector2(cw, csz.y)
		card.position = ((Vector2(W, H) - card.size) * 0.5 + Vector2(0, 16)).floor()
		ribbon.position = Vector2(card.position.x, card.position.y - 34)
		ribbon.size = Vector2(cw, 76)
		card.pivot_offset = card.size * 0.5
		ribbon.pivot_offset = ribbon.size * 0.5
	place.call()
	card.resized.connect(place)
	if anim:
		card.scale = Vector2(0.6, 0.6)
		ribbon.scale = Vector2(0.2, 0.2)
		var tw: = card.create_tween().set_parallel(true)
		tw.tween_property(card, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(ribbon, "scale", Vector2.ONE, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).set_delay(0.15)
		var fl: = ft.find_child("end_fichas_v", true, false) as Label
		var total: = int(last.get("tickets", 0))
		if fl and total > 0:
			tw.tween_method( func(x: float) -> void : fl.text = "+%d" % int(round(x)), 0.0, float(total), 0.8).set_delay(0.35)


func _chip(t: String, col: Color) -> Control:
	var pc: = PanelContainer.new()
	pc.add_theme_stylebox_override("panel", Base.sbox_cached(col, INK, 16, 3))
	pc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var l: = _outlined(t, 18, Color.WHITE, 6)
	pc.add_child(l)
	return pc


func _stat_tile(nm: String, title: String, value: String, icon: String, col: Color, w: float, badge: = "") -> Control:
	var pc: = PanelContainer.new()
	pc.name = nm
	pc.add_theme_stylebox_override("panel", Base.sbox_cached(col.lightened(0.55), INK, 22, 4))
	pc.custom_minimum_size = Vector2(w, 0)
	pc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var v: = VBoxContainer.new()
	v.add_theme_constant_override("separation", -4)
	pc.add_child(v)
	var top: = HBoxContainer.new()
	top.alignment = BoxContainer.ALIGNMENT_CENTER
	top.add_theme_constant_override("separation", 6)
	v.add_child(top)
	if icon == "ficha":
		top.add_child(ticket_icon(col, 30))
	else:
		var ic: = Control.new()
		ic.custom_minimum_size = Vector2(30, 30)
		ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ic.draw.connect( func() -> void : _mini_icon(ic, icon, Vector2(15, 15), col))
		top.add_child(ic)
	top.add_child(Ui.label(title, 19, INK.lightened(0.1), 800))
	var val: = _outlined(value, 40, Color.WHITE, 12)
	val.name = nm + "_v"
	val.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(val)
	if badge != "":
		var bd: = Control.new()
		bd.name = nm + "_selo"
		bd.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bd.custom_minimum_size = Vector2(0, 0)
		bd.size_flags_horizontal = Control.SIZE_SHRINK_END
		var font: = L.font(800)
		bd.draw.connect( func() -> void :
			bd.draw_set_transform(Vector2(-6, -18), 0.2, Vector2.ONE)
			var tw: = font.get_string_size(badge, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x
			var r: = Rect2(Vector2(-tw - 4, -104), Vector2(tw + 20, 30))
			bd.draw_style_box(Base.sbox_cached(Ui.RED, INK, 10, 3), r)
			bd.draw_string(font, r.position + Vector2(10, 22), badge, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color.WHITE)
			bd.draw_set_transform(Vector2.ZERO))
		v.add_child(bd)
	return pc


static func _mini_icon(ci: CanvasItem, kind: String, c: Vector2, col: Color) -> void :
	match kind:
		"relogio":
			ci.draw_circle(c, 14, INK)
			ci.draw_circle(c, 11, Color.WHITE)
			ci.draw_line(c, c + Vector2(0, -8), INK, 3)
			ci.draw_line(c, c + Vector2(6, 2), INK, 3)
		"coroa":
			var pts: = PackedVector2Array([c + Vector2(-13, 9), c + Vector2(-13, -7), c + Vector2(-6, 0), c + Vector2(0, -11), c + Vector2(6, 0), c + Vector2(13, -7), c + Vector2(13, 9)])
			ci.draw_colored_polygon(pts, Ui.GOLD)
			pts.append(pts[0])
			ci.draw_polyline(pts, INK, 3.0)
		_:
			draw_icon(ci, kind, c, 30, col)


func _news_row(icon: String, col: Color, text: String, nm: String) -> Control:
	var pc: = PanelContainer.new()
	pc.name = nm
	pc.add_theme_stylebox_override("panel", Base.sbox_cached(col.lightened(0.7), INK.lightened(0.2), 14, 2))
	pc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var h: = HBoxContainer.new()
	h.add_theme_constant_override("separation", 10)
	pc.add_child(h)
	h.add_child(_icon_ctl(icon, 34, col))
	var l: = Ui.label(text, 19, INK, 800)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.clip_text = true
	l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	h.add_child(l)
	return pc


func _col_row(ids: Array) -> Control:
	var pc: = PanelContainer.new()
	pc.name = "end_colecao"
	pc.add_theme_stylebox_override("panel", Base.sbox_cached(Ui.BLUE.lightened(0.7), INK.lightened(0.2), 14, 2))
	pc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var h: = HBoxContainer.new()
	h.add_theme_constant_override("separation", 8)
	pc.add_child(h)
	h.add_child(Ui.label("Coleção nova (+%d cada):" % st.MG_TICKETS_COL, 19, INK, 800))
	var cat: = {}
	for c: Dictionary in MGR.collection(id):
		cat[String(c["id"])] = c
	var shown_n: = 0
	for cid: Variant in ids:
		if shown_n >= 5:
			break
		var it: Dictionary = cat.get(str(cid), {"id": str(cid), "name": str(cid)})
		var ic: = Control.new()
		ic.custom_minimum_size = Vector2(40, 34)
		ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ic.draw.connect( func() -> void : draw_piece(ic, it, Vector2(20, 17), 36, true))
		h.add_child(ic)
		h.add_child(Ui.label(String(it.get("name", cid)), 17, INK, 800))
		shown_n += 1
	if ids.size() > shown_n:
		h.add_child(Ui.label("+%d" % (ids.size() - shown_n), 18, INK, 800))
	return pc


# ---------------------------------------------------------------- loja

# Abre a loja nova (shop.gd do agente da loja) se existir; senão a antiga.
func show_shop(back: = "balcao") -> void :
	shop_back = back
	if ResourceLoader.exists(SHOP_PATH):
		var S: GDScript = load(SHOP_PATH)
		if S != null and S.can_instantiate():
			screen = "shop"
			var p: = _new_page("mg_shop_host")
			var node: Control = S.build(st, id, _shop_back)
			if node != null:
				p.add_child(node)
				return
	show_shop_old(back)


func _shop_back() -> void :
	_save()
	if shop_back == "end" and end_args.size() == 3:
		show_end(end_args[0], end_args[1], end_args[2], false)
	else:
		show_balcao()


# Loja antiga (reserva quando shop.gd não existe).
func show_shop_old(back: = "balcao") -> void :
	screen = "shop_old"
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
	if kind == "upgrade":
		var lv: int = st.mg_up_level(id, item_id)
		var prices: Array = it.get("prices", [])
		var effects: Array = it.get("effects", [])
		var lvl_l: = Ui.label("Nível %d de %d%s" % [lv, prices.size(), ("  ·  agora: " + String(effects[lv - 1])) if lv > 0 and lv <= effects.size() else ""], 16, Ui.GREEN.darkened(0.3), 800)
		v.add_child(lvl_l)
		var nxt: int = st.mg_up_price(id, item_id)
		if nxt < 0:
			right.add_child(Ui.label("No máximo!", 20, Ui.GREEN.darkened(0.3), 800))
		else:
			if lv < effects.size():
				v.add_child(Ui.label("Próximo: " + String(effects[lv]), 16, INK.lightened(0.15), 800))
			var ub: = Ui.button("Melhorar %d" % nxt, tk["color"].darkened(0.15) if st.mg_tickets(id) >= nxt else Color(0.55, 0.55, 0.58), 22)
			ub.name = "shop_buy_" + item_id
			ub.custom_minimum_size = Vector2(170, 60)
			sc.tap(ub, func() -> void : _shop_buy(item_id))
			right.add_child(ub)
	elif owned and kind != "boost":
		var slot: String = it.get("slot", "skin" if kind == "skin" else "")
		if slot != "":
			var on: bool = pr.get("equip", {}).get(slot, "") == item_id
			var eb: = Ui.button("Usando" if on else "Usar", Ui.GREEN if not on else Color(0.5, 0.6, 0.5), 20)
			eb.name = "shop_equip_" + item_id
			eb.custom_minimum_size = Vector2(150, 60)
			sc.tap(eb, func() -> void :
				st.mg_equip(id, slot, "" if on else item_id)
				show_shop_old(shop_back))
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
	show_shop_old(shop_back)


func _coin_buy(pid: String) -> void :
	var err: String = st.mg_buy_tickets_with_coins(id, pid)
	if err != "":
		toast(MSG.get(err, err))
		return
	toast("Trocado! Agora você tem %d %s." % [st.mg_tickets(id), String(tk["plural"]).to_lower()])
	if host.has_method("save_now"):
		host.save_now()
	show_shop_old(shop_back)




func iap_buy(pack_id: String) -> void :
	toast("Em breve! Os pacotes de %s ainda não estão à venda." % String(tk["plural"]).to_lower())
	print_verbose("iap_buy (ainda sem cobranca): ", pack_id)
