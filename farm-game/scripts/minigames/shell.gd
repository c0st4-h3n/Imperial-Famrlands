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
const Prog = preload("res://scripts/minigames/prog.gd")
const HeroArt = preload("res://scripts/minigames/hero_art.gd")
const ShopArt = preload("res://scripts/minigames/shop_art.gd")
const METAL_C: = Color(0.78, 0.8, 0.86)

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
# Fase 6
var _page_t0: = 0.0
var _no_anim: = false
var _live: Array = []
var hero_view: = ""
var look_preview: = 0
var up_fx_t0: = 0.0
var end_chest_open: = false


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
	# desenhos vivos (herói, cenário, brilhos): só os que estão na tela
	var keep: Array = []
	var vr: = get_viewport_rect()
	for c: Variant in _live:
		if is_instance_valid(c) and not (c as Control).is_queued_for_deletion():
			keep.append(c)
			var cc: = c as Control
			if cc.is_visible_in_tree() and cc.get_global_rect().intersects(vr):
				cc.queue_redraw()
	_live = keep
	if toast_t > 0.0:
		toast_t -= d
		if toast_t <= 0.0:
			toast_box.visible = false


func _on_resized() -> void :
	_no_anim = true
	match screen:
		"balcao":
			show_balcao()
		"herois":
			show_herois(hero_view)
		"trilha":
			show_trilha()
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

# view: "play" | "shop" | "colecao" | "missoes" | "desafio" | "balcao" |
# "herois" | "trilha" (true = "shop" por compatibilidade). "play"/"desafio"
# começam a partida na hora; se não der (sem energia), o balcão abre com o
# aviso. Fase 6: no Parque, "play" abre o MENU (balcão) — a partida só começa
# no JOGAR de dentro dele; na ilha (game.gd, testes) "play" continua direto.
func open(view: Variant = "play") -> void :
	var v: = "shop" if (view is bool and view) else ("play" if view is bool else String(view))
	if v == "play" and menu_first():
		v = "balcao"
	match v:
		"herois":
			show_herois()
		"trilha":
			show_trilha()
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


# O anfitrião abre o menu antes da partida? (Parque: sim; pode declarar
# `var mg_menu_first := true/false` para mandar.)
func menu_first() -> bool:
	if host == null:
		return false
	var v: Variant = host.get("mg_menu_first")
	if v is bool:
		return v
	var sc: Script = host.get_script()
	return sc != null and sc.resource_path.begins_with("res://scripts/park/")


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
	toast_box.visible = false
	toast_t = 0.0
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
		"heroi":
			# escudo com estrela e capacete por cima
			_poly(ci, PackedVector2Array([Vector2(-36, -30), Vector2(36, -30), Vector2(32, 14), Vector2(0, 46), Vector2(-32, 14)]), c, k, col, ow)
			_star_shape(ci, c + Vector2(0, 4) * k, 20 * k, Ui.GOLD, INK, ow * 0.6)
			ci.draw_arc(c + Vector2(0, -30) * k, 26 * k, PI, TAU, 14, INK, 9 * k)
			ci.draw_arc(c + Vector2(0, -30) * k, 26 * k, PI, TAU, 14, CREAM, 4 * k)
		"trilha":
			var path: = PackedVector2Array()
			for i in 9:
				var tt: = i / 8.0
				path.append(c + Vector2(lerpf(-40, 30, tt), 36 - tt * 60 + sin(tt * PI * 2.0) * 14) * k)
			ci.draw_polyline(path, INK, 14 * k, true)
			ci.draw_polyline(path, CREAM, 8 * k, true)
			ci.draw_line(c + Vector2(30, -24) * k, c + Vector2(30, -50) * k, INK, ow)
			_poly(ci, PackedVector2Array([Vector2(30, -50), Vector2(52, -42), Vector2(30, -34)]), c, k, Ui.RED, ow * 0.6)
			ci.draw_circle(c + Vector2(-40, 36) * k, 8 * k, Ui.GOLD)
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
	_page_t0 = _t
	var anim: = not _no_anim
	_no_anim = false
	var new_h: Array = st.mg_heroes_refresh(id)
	var p: = _new_page("mg_balcao")
	var W: = size.x if size.x > 10.0 else 1280.0
	var H: = size.y if size.y > 10.0 else 720.0
	var acc: = _accent()
	# cenário do jogo ao fundo (vivo) + véu embaixo para ler os botões
	var scene: = _live_ctl("balcao_cena", func(c: Control) -> void :
		HeroArt.draw_scene(c, id, Rect2(Vector2.ZERO, c.size), _t, acc)
		c.draw_polygon(PackedVector2Array([Vector2(0, c.size.y * 0.55), Vector2(c.size.x, c.size.y * 0.55), c.size, Vector2(0, c.size.y)]),
			PackedColorArray([Color(0, 0, 0, 0), Color(0, 0, 0, 0), Color(0.08, 0.04, 0.03, 0.55), Color(0.08, 0.04, 0.03, 0.55)])))
	scene.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	p.add_child(scene)
	var top_h: = 64.0
	var dock_h: = clampf(H * 0.15, 92.0, 112.0)
	var body_y: = 14.0 + top_h + 12.0
	var body_b: = H - dock_h - 22.0
	var lw: = clampf(W * 0.45, 470.0, 760.0)
	# ------------------------------------------------ topo
	var ex: = Ui.button("Sair", Ui.RED, 22)
	ex.name = "btn_balcao_exit"
	ex.position = Vector2(16, 16)
	ex.custom_minimum_size = Vector2(104, 60)
	ex.pressed.connect(close)
	p.add_child(ex)
	var plate_w: = clampf(W * 0.27, 300.0, 460.0)
	var plate: = _plate(Rect2(132, 12, plate_w, 68))
	p.add_child(plate)
	var lvb: = _level_badge(Rect2(132 + plate_w + 14, 12, clampf(W * 0.22, 250.0, 330.0), 68))
	p.add_child(lvb)
	var right: = HBoxContainer.new()
	right.name = "balcao_topo_dir"
	right.add_theme_constant_override("separation", 10)
	right.add_child(_energy_pill())
	right.add_child(_ticket_pill())
	p.add_child(right)
	right.reset_size()
	right.position = Vector2(W - right.get_combined_minimum_size().x - 16, 18)
	# ------------------------------------------------ herói em destaque (esquerda)
	var hid: String = st.mg_hero_sel(id)
	var stage_r: = Rect2(16, body_y, lw, body_b - body_y)
	var stage: = _hero_stage(stage_r, hid)
	p.add_child(stage)
	# ------------------------------------------------ coluna direita
	var rx: = 16.0 + lw + 16.0
	var rw: = W - rx - 16.0
	var col: = VBoxContainer.new()
	col.name = "balcao_dir"
	col.add_theme_constant_override("separation", 10)
	col.position = Vector2(rx, body_y)
	col.size = Vector2(rw, body_b - body_y)
	p.add_child(col)
	var avail: = body_b - body_y
	col.add_child(_play_button(clampf(avail * 0.34, 120.0, 176.0)))
	col.add_child(_pimenta_row())
	var dl: = _daily_card()
	col.add_child(dl)
	var nx: = _next_card()
	nx.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(nx)
	# ------------------------------------------------ doca de botões
	var dock: = HBoxContainer.new()
	dock.name = "balcao_doca"
	dock.add_theme_constant_override("separation", 10)
	dock.position = Vector2(16, H - dock_h - 12.0)
	dock.size = Vector2(W - 32.0, dock_h)
	p.add_child(dock)
	var n_tiles: = 6
	var tw: = (W - 32.0 - 10.0 * (n_tiles - 1)) / n_tiles
	var tsz: = Vector2(tw, dock_h)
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
	var n_up: = 0
	var n_unl: = 0
	for h: Dictionary in Prog.roster(id):
		var hi: Dictionary = st.mg_hero_info(id, String(h["id"]))
		if hi["unlocked"]:
			n_unl += 1
		if hi["can_up"]:
			n_up += 1
	var pend: Array = st.mg_trail_pending(id)
	dock.add_child(_dock_tile("btn_balcao_herois", "Heróis", "%d de %d" % [n_unl, Prog.roster(id).size()], "heroi", Color(0.86, 0.36, 0.3), tsz, func() -> void : show_herois(), n_up))
	dock.add_child(_dock_tile("btn_balcao_shop", "Loja", "Equipamentos", "sacola", Ui.GOLD.darkened(0.08), tsz, func() -> void : show_shop("balcao")))
	dock.add_child(_dock_tile("btn_balcao_col", "Coleção", ("%d de %d" % [n_own, col_all.size()]) if not col_all.is_empty() else "Em breve", "album", Ui.BLUE, tsz, show_colecao))
	dock.add_child(_dock_tile("btn_balcao_missoes", "Missões", "%d de %d" % [n_done, ms.size()], "lista", PURPLE, tsz, show_missoes))
	dock.add_child(_dock_tile("btn_balcao_trilha", "Trilha", "Nível %d" % st.mg_plv(id), "trilha", Color(0.3, 0.66, 0.36), tsz, func() -> void : show_trilha(), pend.size()))
	var rec_sub: = "Sem recorde"
	if not br.is_empty():
		rec_sub = "%d pts" % int(br.get("score", 0))
	dock.add_child(_dock_tile("btn_balcao_recorde", "Recorde", rec_sub, "trofeu", ORANGE, tsz, func() -> void :
		if br.is_empty():
			toast("Jogue uma partida para marcar seu recorde!")
		else:
			toast("Recorde: %d pontos em %s, %d chefe%s, Pimenta %d" % [int(br.get("score", 0)), fmt_secs(float(br.get("time", 0.0))),
				int(br.get("bosses", 0)), "" if int(br.get("bosses", 0)) == 1 else "s", int(br.get("pimenta", 0))])))
	# ------------------------------------------------ entrada animada
	if anim:
		_enter(ex, 0.0, Vector2(0, -60))
		_enter(plate, 0.05, Vector2(0, -80))
		_enter(lvb, 0.1, Vector2(0, -80))
		_enter(right, 0.1, Vector2(0, -80))
		_enter(stage, 0.12, Vector2(-120, 0))
		_enter(col, 0.18, Vector2(140, 0))
		_enter(dock, 0.24, Vector2(0, 140))
	if not new_h.is_empty():
		var nm: = String(Prog.hero_def(id, String(new_h[0])).get("name", ""))
		toast("Herói novo liberado: %s!" % nm)
		_save()


# Entrada: desliza de `from` e aparece (só nós posicionados à mão).
func _enter(n: Control, delay: float, from: Vector2) -> void :
	var p0: = n.position
	n.position = p0 + from
	n.modulate.a = 0.0
	var tw: = n.create_tween().set_parallel(true)
	tw.tween_property(n, "position", p0, 0.5).set_delay(delay).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(n, "modulate:a", 1.0, 0.25).set_delay(delay)


# Controle redesenhado todo quadro (enquanto visível).
func _live_ctl(nm: String, paint: Callable) -> Control:
	var c: = Control.new()
	c.name = nm
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.draw.connect(paint.bind(c))
	_live.append(c)
	return c


func _since() -> float:
	return _t - _page_t0


static func _ease_out(x: float) -> float:
	var k: = clampf(x, 0.0, 1.0)
	return 1.0 - pow(1.0 - k, 3.0)


func _plate(r: Rect2) -> Control:
	var c: = Control.new()
	c.name = "balcao_placa"
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.position = r.position
	c.size = r.size
	var font: = L.font(800)
	var nm: = String(info["name"])
	var gen: = String(info.get("genre", ""))
	c.draw.connect( func() -> void :
		var s: = c.size
		c.draw_style_box(Base.sbox_cached(Ui.WOOD.lightened(0.1), INK, 18, 5), Rect2(Vector2.ZERO, s))
		for x: float in [12.0, s.x - 12.0]:
			c.draw_circle(Vector2(x, 12), 4.0, INK)
		var fs: = 32
		while fs > 18 and font.get_string_size(nm, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > s.x - 30:
			fs -= 1
		var w: = font.get_string_size(nm, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		c.draw_string_outline(font, Vector2((s.x - w) * 0.5, 38), nm, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 10, INK)
		c.draw_string(font, Vector2((s.x - w) * 0.5, 38), nm, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, CREAM)
		var gw: = font.get_string_size(gen, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x
		c.draw_string(font, Vector2((s.x - gw) * 0.5, 60), gen, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, INK))
	return c


# Selo do nível do jogador + barra de XP (enche contando ao abrir). Abre a Trilha.
func _level_badge(r: Rect2) -> Control:
	var b: = Button.new()
	b.name = "btn_balcao_nivel"
	b.focus_mode = Control.FOCUS_NONE
	b.position = r.position
	b.size = r.size
	b.custom_minimum_size = r.size
	for k: String in ["normal", "hover", "pressed"]:
		b.add_theme_stylebox_override(k, Base.sbox_cached(Color(0.16, 0.1, 0.18, 0.82) if k != "pressed" else Color(0.1, 0.06, 0.12, 0.9), INK, 20, 4))
	b.pressed.connect( func() -> void : show_trilha())
	var xp0: int = st.mg_xp(id)
	var art: = _live_ctl("nivel_arte", func(c: Control) -> void : _paint_level(c, xp0, 1.0 if _since() > 1.6 else _ease_out((_since() - 0.25) / 1.1)))
	art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	b.add_child(art)
	return b


func _paint_level(c: Control, xp: int, k: float, light: = false) -> void :
	var s: = c.size
	var font: = L.font(800)
	var plv: int = Prog.level_of(xp)
	var bar: Array = Prog.level_bar(xp)
	var frac: = float(bar[0]) / maxf(1.0, float(bar[1])) if plv < Prog.MAX_PLV else 1.0
	var cy: = s.y * 0.5
	var r: = minf(s.y * 0.4, 30.0)
	var bc: = Vector2(10.0 + r, cy)
	var glow: = 0.5 + 0.5 * sin(_t * 3.0)
	c.draw_circle(bc, r + 6.0 + glow * 2.0, Color(1.0, 0.85, 0.3, 0.25))
	_star_shape(c, bc, r * 1.25, Ui.GOLD, INK, 4.0)
	var shown: = int(round(lerpf(1.0, float(plv), k))) if plv > 1 else 1
	var t: = str(shown)
	var tw: = font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x
	c.draw_string_outline(font, bc + Vector2(-tw * 0.5, 9), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, 7, INK)
	c.draw_string(font, bc + Vector2(-tw * 0.5, 9), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color.WHITE)
	var bx: = bc.x + r + 14.0
	var lbl: = "Nível do jogador" if plv < Prog.MAX_PLV else "Nível máximo!"
	c.draw_string(font, Vector2(bx, cy - 8), lbl, HORIZONTAL_ALIGNMENT_LEFT, s.x - bx - 8, 16, INK if light else CREAM)
	var br: = Rect2(bx, cy + 2, s.x - bx - 12.0, 20)
	c.draw_style_box(Base.flat_cached(Color(0, 0, 0, 0.45), 10), br)
	var fw: = (br.size.x - 4.0) * frac * k
	if fw > 2.0:
		c.draw_style_box(Base.flat_cached(Color(0.4, 0.85, 1.0), 8), Rect2(br.position + Vector2(2, 2), Vector2(fw, br.size.y - 4)))
		var shine: = fposmod(_t * 0.6, 1.4) - 0.2
		if shine > 0.0 and shine < 1.0:
			var sx: = br.position.x + 2.0 + fw * shine
			c.draw_line(Vector2(sx, br.position.y + 4), Vector2(sx + 8, br.position.y + 4), Color(1, 1, 1, 0.7), 4.0)
	var xt: = ("%d / %d XP" % [int(bar[0] * k), int(bar[1])]) if plv < Prog.MAX_PLV else "%d XP" % xp
	var xw: = font.get_string_size(xt, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x
	c.draw_string_outline(font, Vector2(br.get_center().x - xw * 0.5, br.end.y - 5), xt, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, 5, INK)
	c.draw_string(font, Vector2(br.get_center().x - xw * 0.5, br.end.y - 5), xt, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color.WHITE)


# Palco do herói escolhido: luz, pedestal, herói grande animado, placa e equipamentos.
func _hero_stage(r: Rect2, hid: String) -> Control:
	var box: = Control.new()
	box.name = "balcao_heroi"
	box.position = r.position
	box.size = r.size
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var hi: Dictionary = st.mg_hero_info(id, hid)
	var lv: = maxi(1, int(hi["lv"]))
	var rar: = String(hi["rarity"])
	var rc: Color = Prog.RARITY_COLOR.get(rar, Ui.GREEN)
	var vis: Array = st.mg_p6(id)["visuals"]
	var ped: = Ui.WOOD
	if "pedestal_ouro" in vis:
		ped = Ui.GOLD
	elif "pedestal_prata" in vis:
		ped = METAL_C
	var gear_h: = 92.0
	var plate_h: = 62.0
	var hero_r: = Rect2(0, 0, r.size.x, r.size.y - gear_h - plate_h - 8.0)
	var font: = L.font(800)
	var nm: = String(hi["def"].get("name", hid))
	var art: = _live_ctl("balcao_heroi_arte", func(c: Control) -> void :
		var s: = hero_r.size
		var ctr: = Vector2(s.x * 0.5, s.y * 0.55)
		var pulse: = 0.5 + 0.5 * sin(_t * 2.2)
		c.draw_circle(ctr, s.y * 0.48, Color(rc, 0.12 + 0.06 * pulse))
		c.draw_circle(ctr, s.y * 0.36, Color(1, 1, 0.85, 0.14 + 0.06 * pulse))
		# pedestal
		var py: = s.y - 26.0
		var pw: = minf(s.x * 0.36, 190.0)
		c.draw_colored_polygon(Prog_ellipse(Vector2(ctr.x, py + 12), pw, 22), ped.darkened(0.4))
		c.draw_colored_polygon(Prog_ellipse(Vector2(ctr.x, py), pw, 22), ped)
		c.draw_polyline(Prog_ellipse(Vector2(ctr.x, py), pw, 22, true), INK, 4.0, true)
		# herói (pula pra dentro ao abrir)
		var k: = _ease_out((_since() - 0.1) / 0.5)
		var over: = 1.0 + sin(clampf((_since() - 0.1) / 0.5, 0.0, 1.0) * PI) * 0.12
		var hs: = minf(s.y * 0.92, s.x * 0.78) * k * over
		var hr: = Rect2(Vector2(ctr.x - hs * 0.5, py + 12.0 - hs * 0.92), Vector2(hs, hs))
		HeroArt.draw_hero(c, id, hid, lv, hr, _t)
		# brilhos
		for i in 4:
			var a: = _t * 0.7 + i * 1.6
			var sp: = ctr + Vector2(cos(a) * s.x * 0.34, sin(a * 1.3) * s.y * 0.3)
			var tw: = 0.5 + 0.5 * sin(_t * 4.0 + i * 2.0)
			c.draw_line(sp - Vector2(7 * tw, 0), sp + Vector2(7 * tw, 0), Color(1, 1, 0.85, tw), 3.0)
			c.draw_line(sp - Vector2(0, 7 * tw), sp + Vector2(0, 7 * tw), Color(1, 1, 0.85, tw), 3.0))
	art.position = hero_r.position
	art.size = hero_r.size
	box.add_child(art)
	var hb: = Button.new()
	hb.name = "btn_balcao_heroi"
	hb.flat = true
	hb.focus_mode = Control.FOCUS_NONE
	hb.position = hero_r.position + Vector2(hero_r.size.x * 0.2, 0)
	hb.size = Vector2(hero_r.size.x * 0.6, hero_r.size.y)
	hb.pressed.connect( func() -> void : show_herois(hid))
	for k: String in ["normal", "hover", "pressed", "focus"]:
		hb.add_theme_stylebox_override(k, StyleBoxEmpty.new())
	box.add_child(hb)
	# placa do herói
	var pl: = Control.new()
	pl.name = "balcao_heroi_placa"
	pl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pl.position = Vector2(0, hero_r.end.y)
	pl.size = Vector2(r.size.x, plate_h)
	var cards: = int(hi["cards"])
	var cost: Dictionary = hi["cost"]
	pl.draw.connect( func() -> void :
		var s: = pl.size
		var w: = minf(s.x, 460.0)
		var rr: = Rect2((s.x - w) * 0.5, 0, w, s.y)
		pl.draw_style_box(Base.sbox_cached(CREAM, INK, 18, 4), rr)
		pl.draw_style_box(Base.flat_cached(rc, 10), Rect2(rr.position + Vector2(8, 8), Vector2(10, s.y - 18)))
		var fs: = 26
		while fs > 16 and font.get_string_size(nm, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > w * 0.5:
			fs -= 1
		pl.draw_string(font, rr.position + Vector2(28, 30), nm, HORIZONTAL_ALIGNMENT_LEFT, w * 0.55, fs, INK)
		pl.draw_string(font, rr.position + Vector2(28, 52), "%s · Nível %d" % [Prog.RARITY_NAME.get(rar, rar), lv], HORIZONTAL_ALIGNMENT_LEFT, -1, 16, rc.darkened(0.35))
		var bw: = w * 0.36
		var bx: = rr.end.x - bw - 14.0
		var bar: = Rect2(bx, 14, bw, 22)
		pl.draw_style_box(Base.sbox_cached(Color(0.85, 0.8, 0.72), INK, 10, 2), bar)
		var need: = int(cost.get("cards", 0))
		var fr: = 1.0 if need <= 0 else clampf(float(cards) / need, 0.0, 1.0)
		var full: = need > 0 and cards >= need
		if fr > 0.0:
			pl.draw_style_box(Base.flat_cached(Ui.GREEN if full else Ui.BLUE, 8), Rect2(bar.position + Vector2(3, 3), Vector2((bar.size.x - 6) * fr, bar.size.y - 7)))
		var ct: = ("%d / %d" % [cards, need]) if need > 0 else "Máximo"
		var cw: = font.get_string_size(ct, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x
		pl.draw_string_outline(font, Vector2(bar.get_center().x - cw * 0.5, bar.end.y - 5), ct, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, 5, INK)
		pl.draw_string(font, Vector2(bar.get_center().x - cw * 0.5, bar.end.y - 5), ct, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color.WHITE)
		var sub: = "Pronto para subir!" if hi["can_up"] else "cartas do herói"
		var sw2: = font.get_string_size(sub, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x
		pl.draw_string(font, Vector2(bar.get_center().x - sw2 * 0.5, bar.end.y + 18), sub, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Ui.GREEN.darkened(0.3) if hi["can_up"] else INK.lightened(0.3)))
	box.add_child(pl)
	# espaços de equipamento
	var gr: = HBoxContainer.new()
	gr.name = "balcao_equip"
	gr.add_theme_constant_override("separation", 10)
	gr.alignment = BoxContainer.ALIGNMENT_CENTER
	gr.position = Vector2(0, r.size.y - gear_h)
	gr.size = Vector2(r.size.x, gear_h)
	box.add_child(gr)
	var lbl: = _outlined("Equipamentos", 18, CREAM, 8)
	lbl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	gr.add_child(lbl)
	var eq: Array = st.mg_gear_eq(id)
	var nslots: int = st.mg_gear_slots(id)
	for i in Prog.MAX_SLOTS:
		var gid: = String(eq[i]) if i < eq.size() else ""
		gr.add_child(_gear_slot(i, gid, i >= nslots, gear_h - 6.0))
	return box


static func Prog_ellipse(c: Vector2, rx: float, ry: float, closed: = false) -> PackedVector2Array:
	var pts: = PackedVector2Array()
	for k in 32:
		var a: = TAU * k / 32.0
		pts.append(c + Vector2(cos(a) * rx, sin(a) * ry))
	if closed:
		pts.append(pts[0])
	return pts


func _gear_slot(i: int, gid: String, locked: bool, s: float) -> Button:
	var b: = Button.new()
	b.name = "gear_slot_%d" % i
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(s, s)
	var bgc: = Color(0.3, 0.26, 0.3, 0.85) if locked else (CREAM if gid != "" else Color(1, 0.97, 0.88, 0.7))
	for k: String in ["normal", "hover", "pressed", "disabled"]:
		b.add_theme_stylebox_override(k, Base.sbox_cached(bgc.darkened(0.08) if k == "pressed" else bgc, INK, 18, 4))
	var lvl: int = st.mg_gear_lv(id, gid) if gid != "" else 0
	var gd: Dictionary = Prog.gear_def(id, gid) if gid != "" else {}
	var at: int = Prog.SLOT_AT[i]
	var art: = _live_ctl("gear_slot_arte_%d" % i, func(c: Control) -> void :
		var sz: = c.size
		if locked:
			ShopArt.lock(c, sz * 0.5 - Vector2(0, 6), sz.x * 0.16)
			_center_text(c, "Nv %d" % at, sz.y - 10, 15, CREAM)
		elif gid == "":
			var pul: = 0.5 + 0.5 * sin(_t * 3.0 + i)
			c.draw_circle(sz * 0.5, sz.x * 0.22 + pul * 2.0, Color(Ui.GREEN, 0.85))
			c.draw_line(sz * 0.5 - Vector2(10, 0), sz * 0.5 + Vector2(10, 0), Color.WHITE, 5.0)
			c.draw_line(sz * 0.5 - Vector2(0, 10), sz * 0.5 + Vector2(0, 10), Color.WHITE, 5.0)
		else:
			ShopArt.draw_item(c, id, gid, Rect2(Vector2(6, 4), sz - Vector2(12, 22)), _t, "gear")
			var rcol: Color = Prog.RARITY_COLOR.get(String(gd.get("rarity", "comum")), Ui.GREEN)
			c.draw_style_box(Base.flat_cached(rcol, 8), Rect2(sz.x * 0.5 - 26, sz.y - 22, 52, 18))
			_center_text(c, "Nv %d" % lvl, sz.y - 8, 14, Color.WHITE))
	art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	b.add_child(art)
	b.pressed.connect( func() -> void :
		if locked:
			toast("Este espaço abre no nível %d do jogador." % at)
		else:
			show_gear_picker())
	return b


func _center_text(c: CanvasItem, t: String, y: float, fs: int, col: Color) -> void :
	var font: = L.font(800)
	var w: = font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var x: = ((c as Control).size.x - w) * 0.5
	c.draw_string_outline(font, Vector2(x, y), t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 5, INK)
	c.draw_string(font, Vector2(x, y), t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)


# Botão da doca: ícone à esquerda, título e subtítulo; bolinha vermelha com número.
func _dock_tile(nm: String, title: String, sub: String, icon: String, col: Color, sz: Vector2, cb: Callable, badge: = 0) -> Button:
	var b: = Button.new()
	b.name = nm
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = sz
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.add_theme_stylebox_override("normal", Base.sbox_cached(col, INK, 22, 5))
	b.add_theme_stylebox_override("hover", Base.sbox_cached(col.lightened(0.08), INK, 22, 5))
	b.add_theme_stylebox_override("pressed", Base.sbox_cached(col.darkened(0.12), INK, 22, 5))
	b.pressed.connect(cb)
	var art: = Control.new()
	art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(art)
	var font: = L.font(800)
	art.draw.connect( func() -> void :
		var s: = art.size
		var ic: = clampf(s.y * 0.62, 44.0, 70.0)
		var narrow: = s.x < 170.0
		var c: = Vector2(10.0 + ic * 0.5, s.y * 0.5 - 2.0) if not narrow else Vector2(s.x * 0.5, 8.0 + ic * 0.42)
		art.draw_circle(c + Vector2(0, 3), ic * 0.5, Color(0, 0, 0, 0.15))
		art.draw_circle(c, ic * 0.5, col.lightened(0.35))
		draw_icon(art, icon, c, ic * 0.82, col.lightened(0.1) if icon != "album" else Ui.RED)
		var fs: = int(clampf(s.y * 0.26, 18.0, 28.0))
		if narrow:
			var tw: = font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, fs - 4).x
			art.draw_string_outline(font, Vector2((s.x - tw) * 0.5, s.y - 12), title, HORIZONTAL_ALIGNMENT_LEFT, -1, fs - 4, 8, INK)
			art.draw_string(font, Vector2((s.x - tw) * 0.5, s.y - 12), title, HORIZONTAL_ALIGNMENT_LEFT, -1, fs - 4, Color.WHITE)
		else:
			var tx: = c.x + ic * 0.5 + 10.0
			art.draw_string_outline(font, Vector2(tx, s.y * 0.5 + 2), title, HORIZONTAL_ALIGNMENT_LEFT, s.x - tx - 6, fs, 9, INK)
			art.draw_string(font, Vector2(tx, s.y * 0.5 + 2), title, HORIZONTAL_ALIGNMENT_LEFT, s.x - tx - 6, fs, Color.WHITE)
			art.draw_string(font, Vector2(tx + 1, s.y * 0.5 + 24), sub, HORIZONTAL_ALIGNMENT_LEFT, s.x - tx - 6, 15, INK)
		if badge > 0:
			var bc: = Vector2(s.x - 16, 14)
			art.draw_circle(bc, 15, INK)
			art.draw_circle(bc, 12, Ui.RED)
			var bt: = str(badge)
			var bw: = font.get_string_size(bt, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
			art.draw_string(font, bc + Vector2(-bw * 0.5, 6), bt, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color.WHITE))
	if badge > 0:
		b.pivot_offset = sz * 0.5
		var tw2: = b.create_tween().set_loops()
		tw2.tween_property(b, "rotation", 0.03, 0.12).set_delay(1.6)
		tw2.tween_property(b, "rotation", -0.03, 0.12)
		tw2.tween_property(b, "rotation", 0.0, 0.1)
	return b


# Cartão de baixo da coluna direita: baús guardados (abrir) ou a próxima da Trilha.
func _next_card() -> Control:
	var chests: Array = st.mg_p6(id)["chests"]
	var pc: = PanelContainer.new()
	pc.name = "balcao_proximo"
	pc.add_theme_stylebox_override("panel", Base.sbox_cached(CREAM, INK, 22, 4))
	pc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var h: = HBoxContainer.new()
	h.add_theme_constant_override("separation", 12)
	pc.add_child(h)
	var pic: = _live_ctl("proximo_arte", func(c: Control) -> void : pass)
	pic.custom_minimum_size = Vector2(96, 72)
	pic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(pic)
	var v: = VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 0)
	h.add_child(v)
	if not chests.is_empty():
		var tier: = String(chests[0]["tier"])
		pic.draw.connect( func() -> void :
			var sh: = sin(_t * 9.0) * 0.06 if fmod(_t, 2.0) < 0.5 else 0.0
			pic.draw_set_transform(pic.size * 0.5 + Vector2(0, 6), sh, Vector2.ONE)
			HeroArt.draw_chest(pic, Vector2.ZERO, 92, tier, 0.0, _t)
			pic.draw_set_transform_matrix(Transform2D.IDENTITY))
		v.add_child(Ui.label("Baús guardados: %d" % chests.size(), 24, INK, 800))
		var l: = Ui.label("Próximo: %s" % String(Prog.CHEST_NAME.get(tier, "Baú")), 16, INK.lightened(0.25), 800)
		v.add_child(l)
		var b: = Ui.button("Abrir", ORANGE, 24)
		b.name = "btn_balcao_bau"
		b.custom_minimum_size = Vector2(124, 64)
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		b.pressed.connect( func() -> void : open_stored_chest())
		h.add_child(b)
		return pc
	var plv: int = st.mg_plv(id)
	var nl: = mini(plv + 1, Prog.MAX_PLV)
	var trail: Array = Prog.trail(id)
	var rw: Dictionary = trail[nl - 1]
	pic.draw.connect( func() -> void : _paint_reward(pic, rw, Rect2(Vector2.ZERO, pic.size), _t))
	v.add_child(Ui.label("Trilha · nível %d" % nl if plv < Prog.MAX_PLV else "Trilha completa!", 22, INK, 800))
	var l2: = Ui.label(Prog.reward_text(id, rw, String(tk["plural"])), 17, INK.lightened(0.25), 800)
	l2.clip_text = true
	l2.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	v.add_child(l2)
	var b2: = Ui.button("Ver", Color(0.3, 0.66, 0.36), 22)
	b2.name = "btn_balcao_trilha2"
	b2.custom_minimum_size = Vector2(100, 60)
	b2.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b2.pressed.connect( func() -> void : show_trilha())
	h.add_child(b2)
	return pc


# Ícone de uma recompensa da Trilha dentro de r.
func _paint_reward(c: CanvasItem, rw: Dictionary, r: Rect2, t: float, dim: = false) -> void :
	var ctr: = r.get_center()
	var s: = minf(r.size.x, r.size.y)
	match String(rw.get("kind", "")):
		"fichas":
			ticket_icon_draw(c, ctr, s * 0.32, tk["color"])
			if s >= 80.0:
				_center_at(c, "+%d" % int(rw.get("n", 0)), ctr + Vector2(0, s * 0.46), int(clampf(s * 0.22, 13.0, 22.0)))
		"bau":
			HeroArt.draw_chest(c, ctr + Vector2(0, s * 0.06), s * 0.9, String(rw.get("tier", "comum")), 0.0, t)
		"cartas":
			var hr: = Rect2(ctr - Vector2(s * 0.34, s * 0.46), Vector2(s * 0.68, s * 0.86))
			HeroArt.draw_card(c, hr, id, String(rw.get("hero", "")), int(rw.get("n", 0)), t,
				String(Prog.hero_def(id, String(rw.get("hero", ""))).get("rarity", "comum")))
		"equip":
			ShopArt.draw_item(c, id, String(rw.get("gear", "")), Rect2(ctr - Vector2(s, s) * 0.45, Vector2(s, s) * 0.9), t, "gear")
		"visual":
			var ped: = Ui.GOLD if String(rw.get("id", "")) == "pedestal_ouro" else METAL_C
			c.draw_colored_polygon(Prog_ellipse(ctr + Vector2(0, s * 0.18), s * 0.42, s * 0.12), ped.darkened(0.4))
			c.draw_colored_polygon(Prog_ellipse(ctr + Vector2(0, s * 0.1), s * 0.42, s * 0.12), ped)
			_star_shape(c, ctr - Vector2(0, s * 0.14), s * 0.24, ped.lightened(0.2), INK, 3.0)
		_:
			_star_shape(c, ctr, s * 0.3, Ui.GOLD, INK, 3.0)
	if dim:
		c.draw_rect(r, Color(0.15, 0.12, 0.18, 0.45))


static func ticket_icon_draw(ci: CanvasItem, m: Vector2, r: float, col: Color) -> void :
	ci.draw_circle(m + Vector2(0, r * 0.08), r * 1.05, INK)
	ci.draw_circle(m, r, col)
	ci.draw_circle(m, r * 0.68, col.lightened(0.35))
	_star_shape(ci, m, r * 0.5, col.darkened(0.25))


func _center_at(c: CanvasItem, t: String, p: Vector2, fs: int) -> void :
	var font: = L.font(800)
	var w: = font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	c.draw_string_outline(font, p - Vector2(w * 0.5, 0), t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 6, INK)
	c.draw_string(font, p - Vector2(w * 0.5, 0), t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color.WHITE)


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
	var acc_e: = _accent()
	var scene_e: = _live_ctl("end_cena", func(c: Control) -> void : HeroArt.draw_scene(c, id, Rect2(Vector2.ZERO, c.size), _t, acc_e))
	scene_e.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	p.add_child(scene_e)
	var dim: = ColorRect.new()
	dim.color = Color(0, 0, 0, 0.4)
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
	# Fase 6: XP do nível do jogador + baú da partida
	if last.has("xp"):
		v.add_child(_end_progress(last, cw - 44.0, anim))
	# novidades
	var news: = VBoxContainer.new()
	news.name = "end_novidades"
	news.add_theme_constant_override("separation", 4)
	v.add_child(news)
	var hnew: Array = last.get("heroes_new", [])
	if not hnew.is_empty():
		news.add_child(_news_row("heroi", Color(0.86, 0.36, 0.3), "Herói novo liberado: %s! Veja em Heróis." % String(Prog.hero_def(id, String(hnew[0])).get("name", "")), "end_heroi_novo"))
	var tnew: Array = last.get("trail_new", [])
	if not tnew.is_empty():
		news.add_child(_news_row("trilha", Color(0.3, 0.66, 0.36), "Nível %d! %d recompensa%s esperando na Trilha." % [int(last.get("plv_to", 1)), tnew.size(), "s" if tnew.size() > 1 else ""], "end_nivel"))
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
	var bb: = Ui.button("Menu", Ui.WOOD, 24)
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


# Linha do cartão de fim: barra de XP enchendo (sobe de nível) e o baú da partida.
func _end_progress(last: Dictionary, w: float, anim: bool) -> Control:
	var h: = HBoxContainer.new()
	h.name = "end_progresso"
	h.add_theme_constant_override("separation", 12)
	var x0: = int(last.get("xp_from", 0))
	var x1: = int(last.get("xp_to", 0))
	var gain: = int(last.get("xp", 0))
	var t0: = _t if anim else _t - 10.0
	var l0: = int(last.get("plv_from", 1))
	var l1: = int(last.get("plv_to", 1))
	var xpp: = PanelContainer.new()
	xpp.name = "end_xp"
	xpp.add_theme_stylebox_override("panel", Base.sbox_cached(Color(0.16, 0.1, 0.18, 0.9), INK, 18, 3))
	xpp.custom_minimum_size = Vector2(w * 0.58, 78)
	xpp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(xpp)
	var font: = L.font(800)
	var bar: = _live_ctl("end_xp_arte", func(c: Control) -> void :
		var k: = _ease_out((_t - t0 - 0.5) / 1.4)
		var xs: = int(lerpf(float(x0), float(x1), k))
		_paint_level(c, xs, 1.0)
		var gt: = "+%d XP" % int(round(gain * k))
		var gw: = font.get_string_size(gt, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x
		c.draw_string_outline(font, Vector2(c.size.x - gw - 8, 22), gt, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, 8, INK)
		c.draw_string(font, Vector2(c.size.x - gw - 8, 22), gt, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color(0.5, 0.9, 1.0))
		if l1 > l0 and Prog.level_of(xs) > l0:
			var pu: = 1.0 + 0.1 * sin(_t * 6.0)
			var tt: = "SUBIU!"
			c.draw_set_transform(Vector2(c.size.x - 70, c.size.y - 14), -0.1, Vector2(pu, pu))
			c.draw_string_outline(font, Vector2(-40, 0), tt, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, 8, INK)
			c.draw_string(font, Vector2(-40, 0), tt, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Ui.GOLD)
			c.draw_set_transform_matrix(Transform2D.IDENTITY))
	bar.custom_minimum_size = Vector2(0, 62)
	xpp.add_child(bar)
	var tier: = String(last.get("chest_tier", ""))
	var bp: = PanelContainer.new()
	bp.name = "end_bau"
	bp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bp.add_theme_stylebox_override("panel", Base.sbox_cached(CREAM.lerp(Prog.CHEST_COLOR.get(tier, Ui.WOOD), 0.25), INK, 18, 3))
	bp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(bp)
	var bh: = HBoxContainer.new()
	bh.add_theme_constant_override("separation", 8)
	bp.add_child(bh)
	if tier == "":
		bh.add_child(Ui.label("Fila de baús cheia: virou %s" % String(tk["plural"]).to_lower(), 17, INK, 800))
		return h
	var opened: = bool(last.get("chest_opened", false))
	var pic: = _live_ctl("end_bau_arte", func(c: Control) -> void :
		var e: = _t - t0
		var sh: = sin(e * 30.0) * 0.08 if not opened and fmod(e, 1.6) < 0.4 else 0.0
		c.draw_set_transform(c.size * 0.5 + Vector2(0, 4), sh, Vector2.ONE)
		HeroArt.draw_chest(c, Vector2(0, 4), 64, tier, 1.0 if opened else 0.0, _t)
		c.draw_set_transform_matrix(Transform2D.IDENTITY))
	pic.custom_minimum_size = Vector2(86, 62)
	bh.add_child(pic)
	var vv: = VBoxContainer.new()
	vv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vv.alignment = BoxContainer.ALIGNMENT_CENTER
	vv.add_theme_constant_override("separation", -4)
	bh.add_child(vv)
	vv.add_child(Ui.label(String(Prog.CHEST_NAME.get(tier, "Baú")), 21, INK, 800))
	var why: = "Lupa de Baú subiu a raridade!" if bool(last.get("chest_lupa", false)) else ("Aberto!" if opened else "Cartas de heróis + %s" % String(tk["plural"]).to_lower())
	vv.add_child(Ui.label(why, 14, INK.lightened(0.25), 800))
	if not opened:
		var b: = Ui.button("Abrir", ORANGE, 22)
		b.name = "btn_end_bau"
		b.custom_minimum_size = Vector2(108, 56)
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		b.pressed.connect( func() -> void : open_end_chest(last))
		bh.add_child(b)
		b.pivot_offset = Vector2(54, 28)
		var tw: = b.create_tween().set_loops()
		tw.tween_property(b, "scale", Vector2(1.08, 1.08), 0.4).set_trans(Tween.TRANS_SINE)
		tw.tween_property(b, "scale", Vector2.ONE, 0.4).set_trans(Tween.TRANS_SINE)
	return h


func open_end_chest(last: Dictionary) -> void :
	var ch: Array = st.mg_p6(id)["chests"]
	var idx: = int(last.get("chest_idx", -1))
	if idx < 0 or idx >= ch.size() or String(ch[idx].get("src", "")) != "fim":
		idx = -1
		for i in range(ch.size() - 1, -1, -1):
			if String(ch[i].get("src", "")) == "fim":
				idx = i
				break
	if idx < 0:
		last["chest_opened"] = true
		return
	var got: Dictionary = st.mg_chest_open(id, idx)
	last["chest_opened"] = true
	last["chest_got"] = got
	_save()
	show_chest(got, func() -> void :
		if end_args.size() == 3:
			show_end(end_args[0], end_args[1], end_args[2], false))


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


# ---------------------------------------------------------------- Fase 6: Heróis

func show_herois(sel_hid: = "") -> void :
	screen = "herois"
	_theme()
	_page_t0 = _t
	st.mg_heroes_refresh(id)
	if sel_hid == "":
		sel_hid = hero_view if hero_view != "" else st.mg_hero_sel(id)
	if Prog.hero_def(id, sel_hid).is_empty():
		sel_hid = st.mg_hero_sel(id)
	hero_view = sel_hid
	look_preview = 0
	var p: = _new_page("mg_herois")
	var W: = size.x if size.x > 10.0 else 1280.0
	var H: = size.y if size.y > 10.0 else 720.0
	_top_bar(p, "btn_heroes_back", "Voltar", show_balcao, "Heróis · " + String(info["name"]))
	var top: = 116.0
	var gw: = clampf(W * 0.32, 340.0, 560.0)
	# grade
	var sc: ScrollContainer = Scroll.new()
	sc.name = "heroes_scroll"
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.position = Vector2(18, top)
	sc.size = Vector2(gw, H - top - 14)
	p.add_child(sc)
	var grid: = GridContainer.new()
	grid.name = "heroes_grid"
	var cols: = clampi(int((gw + 12) / 182.0), 2, 4)
	grid.columns = cols
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 12)
	grid.mouse_filter = Control.MOUSE_FILTER_PASS
	sc.add_child(grid)
	var cw: = floorf((gw - 12.0 * (cols - 1) - 4.0) / cols)
	for h: Dictionary in Prog.roster(id):
		grid.add_child(_hero_card(String(h["id"]), Vector2(cw, cw * 1.22), sc as Scroll))
	# painel do herói escolhido na grade
	var pr: = Rect2(18 + gw + 16, top, W - gw - 52, H - top - 14)
	p.add_child(_hero_panel(pr, hero_view))


func _hero_card(hid: String, sz: Vector2, sc: Scroll) -> Button:
	var hi: Dictionary = st.mg_hero_info(id, hid)
	var b: = Button.new()
	b.name = "hero_card_" + hid
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = sz
	var rc: Color = Prog.RARITY_COLOR.get(String(hi["rarity"]), Ui.GREEN)
	var on: = hid == hero_view
	var bgc: = CREAM.lerp(rc, 0.3) if on else (CREAM if hi["unlocked"] else Color(0.55, 0.5, 0.56))
	for k: String in ["normal", "hover", "pressed"]:
		b.add_theme_stylebox_override(k, Base.sbox_cached(bgc.darkened(0.06) if k == "pressed" else bgc, rc.darkened(0.3) if on else INK, 20, 6 if on else 4))
	sc.tap(b, func() -> void :
		hero_view = hid
		show_herois(hid))
	var font: = L.font(800)
	var nm: = String(hi["def"].get("name", hid))
	var art: = _live_ctl("hero_card_arte_" + hid, func(c: Control) -> void :
		var s: = c.size
		c.draw_style_box(Base.flat_cached(rc, 12), Rect2(8, 8, s.x - 16, 24))
		var rt: = String(Prog.RARITY_NAME.get(String(hi["rarity"]), "")).to_upper()
		var rw: = font.get_string_size(rt, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x
		c.draw_string(font, Vector2((s.x - rw) * 0.5, 26), rt, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color.WHITE)
		var ar: = Rect2(10, 34, s.x - 20, s.y - 96)
		HeroArt.draw_hero(c, id, hid, maxi(1, int(hi["lv"])), ar, _t if on else 0.0, not hi["unlocked"])
		if not hi["unlocked"]:
			ShopArt.lock(c, ar.get_center() + Vector2(0, 10), 16.0)
		var fs: = 18
		while fs > 12 and font.get_string_size(nm, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > s.x - 14:
			fs -= 1
		var w: = font.get_string_size(nm, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		c.draw_string(font, Vector2((s.x - w) * 0.5, s.y - 42), nm, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, INK if hi["unlocked"] else CREAM)
		var bar: = Rect2(12, s.y - 32, s.x - 24, 20)
		c.draw_style_box(Base.flat_cached(Color(0, 0, 0, 0.35), 9), bar)
		var need: = int((hi["cost"] as Dictionary).get("cards", 0))
		var cards: = int(hi["cards"])
		if hi["unlocked"]:
			var fr: = 1.0 if need <= 0 else clampf(float(cards) / need, 0.0, 1.0)
			c.draw_style_box(Base.flat_cached(Ui.GREEN if hi["can_up"] or need <= 0 else Ui.BLUE, 8), Rect2(bar.position + Vector2(2, 2), Vector2((bar.size.x - 4) * fr, bar.size.y - 4)))
			var t: = ("Nv %d · %d/%d" % [int(hi["lv"]), cards, need]) if need > 0 else "Nv %d · MÁX" % int(hi["lv"])
			_center_at(c, t, Vector2(s.x * 0.5, bar.end.y - 4), 14)
			if hi["can_up"]:
				var pu: = 0.5 + 0.5 * sin(_t * 5.0)
				_star_shape(c, Vector2(s.x - 20, 48), 12 + pu * 3.0, Ui.GOLD, INK, 2.5)
		else:
			var m: Array = hi["missing"]
			_center_at(c, String(m[0]) if not m.is_empty() else "Trancado", Vector2(s.x * 0.5, bar.end.y - 4), 13))
	art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	b.add_child(art)
	if hi["selected"]:
		var tag: = _chip("Escolhido", Ui.GREEN.darkened(0.1))
		tag.name = "hero_sel_tag_" + hid
		tag.position = Vector2(8, 36)
		b.add_child(tag)
	return b


func _hero_panel(r: Rect2, hid: String) -> Control:
	var hi: Dictionary = st.mg_hero_info(id, hid)
	var h: Dictionary = hi["def"]
	var lv: = maxi(1, int(hi["lv"]))
	var rc: Color = Prog.RARITY_COLOR.get(String(hi["rarity"]), Ui.GREEN)
	var pc: = Control.new()
	pc.name = "hero_panel"
	pc.position = r.position
	pc.size = r.size
	pc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bgp: = Control.new()
	bgp.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bgp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bgp.draw.connect( func() -> void : bgp.draw_style_box(Base.sbox_cached(CREAM, INK, 28, 5), Rect2(Vector2.ZERO, bgp.size)))
	pc.add_child(bgp)
	var big_w: = clampf(r.size.x * 0.38, 220.0, 340.0)
	# herói grande (vivo); look_preview mostra outro nível do visual
	var big: = _live_ctl("hero_big", func(c: Control) -> void :
		var s: = c.size
		var show_lv: = look_preview if look_preview > 0 else lv
		var ctr: = Vector2(s.x * 0.5, s.y * 0.52)
		c.draw_circle(ctr, s.x * 0.46, Color(rc, 0.16))
		var fx: = clampf((_t - up_fx_t0) / 1.2, 0.0, 1.0) if up_fx_t0 > 0.0 else 1.0
		if fx < 1.0:
			for i in 16:
				var a: = TAU * i / 16.0 + _t
				c.draw_line(ctr, ctr + Vector2(cos(a), sin(a)) * s.x * (0.3 + fx * 0.6), Color(1, 0.9, 0.4, 1.0 - fx), 10.0)
			c.draw_circle(ctr, s.x * 0.5 * fx, Color(1, 1, 0.8, 0.6 * (1.0 - fx)))
		var bump: = 1.0 + (sin(fx * PI) * 0.18 if fx < 1.0 else 0.0)
		var hs: = minf(s.x, s.y) * 0.98 * bump
		HeroArt.draw_hero(c, id, hid, show_lv, Rect2(ctr - Vector2(hs, hs) * 0.5, Vector2(hs, hs)), _t, not hi["unlocked"] and look_preview == 0)
		if not hi["unlocked"] and look_preview == 0:
			ShopArt.lock(c, ctr + Vector2(0, 20), 24.0)
		if fx < 1.0:
			var font2: = L.font(800)
			var tt: = "NÍVEL %d!" % lv
			var fs2: = int(44 + 10 * sin(fx * PI))
			var w2: = font2.get_string_size(tt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs2).x
			c.draw_string_outline(font2, Vector2((s.x - w2) * 0.5, s.y * 0.2 - fx * 20.0), tt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs2, 14, INK)
			c.draw_string(font2, Vector2((s.x - w2) * 0.5, s.y * 0.2 - fx * 20.0), tt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs2, Ui.GOLD))
	big.position = Vector2(14, 14)
	big.size = Vector2(big_w, r.size.y - 100)
	pc.add_child(big)
	# pré-visualização dos visuais (3, 5, 7, 10)
	var looks: = HBoxContainer.new()
	looks.name = "hero_looks"
	looks.add_theme_constant_override("separation", 4)
	looks.alignment = BoxContainer.ALIGNMENT_CENTER
	looks.position = Vector2(14, r.size.y - 82)
	looks.size = Vector2(big_w, 64)
	pc.add_child(looks)
	for at: int in [1] + Prog.LOOK_AT:
		var lb: = Ui.button(("Nv %d" % at) if at > 1 else "Base", rc.darkened(0.15) if at <= lv and hi["unlocked"] else Color(0.55, 0.52, 0.56), 14)
		lb.name = "hero_look_%d" % at
		lb.custom_minimum_size = Vector2(0, 52)
		lb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var aa: = at
		lb.pressed.connect( func() -> void :
			look_preview = 0 if look_preview == aa else aa
			if look_preview > 0:
				toast("Visual do nível %d" % aa + ("" if aa <= lv else " (ainda não alcançado)")))
		looks.add_child(lb)
	# informações
	var v: = VBoxContainer.new()
	v.name = "hero_info"
	v.add_theme_constant_override("separation", 6)
	v.position = Vector2(big_w + 30, 16)
	v.size = Vector2(r.size.x - big_w - 46, r.size.y - 30)
	pc.add_child(v)
	var nh: = HBoxContainer.new()
	nh.add_theme_constant_override("separation", 10)
	v.add_child(nh)
	var nl: = Ui.label(String(h.get("name", hid)), 32, INK, 800)
	nl.name = "hero_name"
	nl.clip_text = true
	nl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	nl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nh.add_child(nl)
	var rch: = _chip(String(Prog.RARITY_NAME.get(String(hi["rarity"]), "")), rc)
	rch.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	nh.add_child(rch)
	var d: = Ui.label(String(h.get("desc", "")), 17, INK.lightened(0.2), 700)
	d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(d)
	if not hi["unlocked"]:
		var lk: = Ui.label("Trancado. O que falta:", 22, CHILI.darkened(0.2), 800)
		lk.name = "hero_lock_title"
		v.add_child(lk)
		for m: String in hi["missing"]:
			var row: = HBoxContainer.new()
			row.add_theme_constant_override("separation", 8)
			var ic: = Control.new()
			ic.custom_minimum_size = Vector2(30, 30)
			ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
			ic.draw.connect( func() -> void : ShopArt.lock(ic, Vector2(15, 17), 10.0))
			row.add_child(ic)
			row.add_child(Ui.label(m, 20, INK, 800))
			row.name = "hero_falta"
			v.add_child(row)
		var cards_l: = Ui.label("Cartas guardadas: %d (valem quando liberar)" % int(hi["cards"]), 17, INK.lightened(0.3), 800)
		v.add_child(cards_l)
	else:
		var lvl_l: = Ui.label("Nível %d de %d" % [lv, Prog.HERO_MAX], 22, rc.darkened(0.35), 800)
		lvl_l.name = "hero_level"
		v.add_child(lvl_l)
		v.add_child(_cards_bar(hi))
	# atributos (atual -> próximo)
	var stats: Dictionary = hi["stats"]
	var nxt: Dictionary = hi["next_stats"]
	var sg: = GridContainer.new()
	sg.name = "hero_stats"
	sg.columns = 2
	sg.add_theme_constant_override("h_separation", 16)
	sg.add_theme_constant_override("v_separation", 2)
	v.add_child(sg)
	for k: String in stats:
		var row2: = HBoxContainer.new()
		row2.add_theme_constant_override("separation", 6)
		row2.add_child(Ui.label(String(Prog.STAT_NAME.get(k, k.capitalize())), 17, INK, 700))
		var cur_t: = Prog.fmt_stat(k, float(stats[k]))
		var val: = Ui.label(cur_t, 19, INK, 800)
		val.name = "stat_" + k
		row2.add_child(val)
		if hi["unlocked"] and not hi["max"] and not is_equal_approx(float(nxt.get(k, 0.0)), float(stats[k])):
			row2.add_child(Ui.label("→ " + Prog.fmt_stat(k, float(nxt[k])), 17, Ui.GREEN.darkened(0.3), 800))
		sg.add_child(row2)
	# poderes
	for pw: Dictionary in hi["powers"]:
		var on: bool = bool(pw["on"])
		var row3: = PanelContainer.new()
		row3.name = "hero_power_%d" % int(pw["at"])
		row3.add_theme_stylebox_override("panel", Base.sbox_cached(Color(1.0, 0.9, 0.55) if on else Color(0.86, 0.83, 0.8), INK.lightened(0.2), 14, 2))
		var rh: = HBoxContainer.new()
		rh.add_theme_constant_override("separation", 8)
		row3.add_child(rh)
		var ic2: = Control.new()
		ic2.custom_minimum_size = Vector2(32, 32)
		ic2.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ic2.draw.connect( func() -> void :
			if on:
				_star_shape(ic2, Vector2(16, 16), 15, Ui.GOLD, INK, 2.5)
			else:
				ShopArt.lock(ic2, Vector2(16, 18), 10.0))
		rh.add_child(ic2)
		var pl: = Ui.label("%s (nível %d): %s" % [String(pw.get("name", "")), int(pw["at"]), String(pw.get("desc", ""))], 16, INK if on else INK.lightened(0.35), 800)
		pl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		pl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		rh.add_child(pl)
		v.add_child(row3)
	var sp: = Control.new()
	sp.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(sp)
	# botões
	var bh: = HBoxContainer.new()
	bh.add_theme_constant_override("separation", 12)
	v.add_child(bh)
	if hi["unlocked"]:
		var cost: Dictionary = hi["cost"]
		var upt: = "Nível máximo" if cost.is_empty() else "Subir: %d cartas + %d" % [int(cost["cards"]), int(cost["fichas"])]
		var ub: = Ui.button(upt, Ui.GREEN if hi["can_up"] else Color(0.55, 0.52, 0.5), 18)
		ub.name = "btn_hero_up"
		ub.custom_minimum_size = Vector2(0, 66)
		ub.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		ub.disabled = cost.is_empty()
		ub.pressed.connect( func() -> void : hero_up(hid))
		bh.add_child(ub)
		if hi["can_up"]:
			ub.pivot_offset = Vector2(160, 33)
			ub.resized.connect( func() -> void : ub.pivot_offset = ub.size * 0.5)
			var tw: = ub.create_tween().set_loops()
			tw.tween_property(ub, "scale", Vector2(1.04, 1.04), 0.5).set_trans(Tween.TRANS_SINE)
			tw.tween_property(ub, "scale", Vector2.ONE, 0.5).set_trans(Tween.TRANS_SINE)
		var sel: bool = hi["selected"]
		var pb: = Ui.button("Escolhido" if sel else "Escolher", Color(0.5, 0.6, 0.5) if sel else Ui.BLUE, 22)
		pb.name = "btn_hero_pick"
		pb.custom_minimum_size = Vector2(140, 66)
		pb.disabled = sel
		pb.pressed.connect( func() -> void :
			st.mg_hero_select(id, hid)
			_save()
			toast("%s vai jogar a próxima partida!" % String(h.get("name", hid)))
			show_herois(hid))
		bh.add_child(pb)
	return pc


func _cards_bar(hi: Dictionary) -> Control:
	var c: = Control.new()
	c.name = "hero_cards"
	c.custom_minimum_size = Vector2(0, 40)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var need: = int((hi["cost"] as Dictionary).get("cards", 0))
	var cards: = int(hi["cards"])
	var font: = L.font(800)
	c.draw.connect( func() -> void :
		var s: = c.size
		var r: = Rect2(40, 4, s.x - 44, s.y - 8)
		c.draw_style_box(Base.sbox_cached(Color(0.85, 0.8, 0.72), INK, 14, 3), r)
		var fr: = 1.0 if need <= 0 else clampf(float(cards) / need, 0.0, 1.0)
		if fr > 0.0:
			c.draw_style_box(Base.flat_cached(Ui.GREEN if cards >= need else Ui.BLUE, 11), Rect2(r.position + Vector2(4, 4), Vector2((r.size.x - 8) * fr, r.size.y - 10)))
		var t: = ("%d / %d cartas" % [cards, need]) if need > 0 else "%d cartas · nível máximo" % cards
		var w: = font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x
		c.draw_string_outline(font, Vector2(r.get_center().x - w * 0.5, r.end.y - 9), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, 6, INK)
		c.draw_string(font, Vector2(r.get_center().x - w * 0.5, r.end.y - 9), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color.WHITE)
		# cartinha
		var cr: = Rect2(2, 2, 30, 38)
		c.draw_style_box(Base.sbox_cached(Prog.RARITY_COLOR.get(String(hi["rarity"]), Ui.GREEN), INK, 6, 3), cr))
	return c


const UP_MSG: = {"sem_cartas": "Faltam cartas deste herói. Abra baús!", "sem_fichas": "Faltam %s para subir.",
	"maximo": "Já está no nível máximo!", "bloqueado": "Herói ainda trancado."}


func hero_up(hid: String) -> void :
	var err: String = st.mg_hero_up(id, hid)
	if err != "":
		toast(String(UP_MSG.get(err, err)) % String(tk["plural"]).to_lower() if err == "sem_fichas" else String(UP_MSG.get(err, err)))
		return
	_save()
	show_herois(hid)
	up_fx_t0 = _t
	var hi: Dictionary = st.mg_hero_info(id, hid)
	var pws: Array = hi["powers"]
	for pw: Dictionary in pws:
		if int(pw["at"]) == int(hi["lv"]):
			toast("Poder novo: %s!" % String(pw.get("name", "")))
			return
	if int(hi["lv"]) in Prog.LOOK_AT:
		toast("Visual novo no nível %d!" % int(hi["lv"]))
	else:
		toast("Subiu para o nível %d!" % int(hi["lv"]))


# ---------------------------------------------------------------- Fase 6: equipamentos (escolher)

func show_gear_picker() -> void :
	var layer: = Control.new()
	layer.name = "gear_picker"
	layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.mouse_filter = Control.MOUSE_FILTER_STOP
	page.add_child(layer)
	var dim: = ColorRect.new()
	dim.color = Color(0, 0, 0, 0.5)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(dim)
	var W: = size.x if size.x > 10.0 else 1280.0
	var H: = size.y if size.y > 10.0 else 720.0
	var cw: = minf(W - 60.0, 860.0)
	var card: = PanelContainer.new()
	card.add_theme_stylebox_override("panel", Base.sbox_cached(CREAM, INK, 28, 5))
	card.position = Vector2((W - cw) * 0.5, 40)
	card.custom_minimum_size = Vector2(cw, H - 80)
	card.size = Vector2(cw, H - 80)
	layer.add_child(card)
	var v: = VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	card.add_child(v)
	var hh: = HBoxContainer.new()
	v.add_child(hh)
	var t: = Ui.label("Equipamentos · %d de %d espaços" % [st.mg_gear_eq(id).size(), st.mg_gear_slots(id)], 26, INK, 800)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hh.add_child(t)
	var shop_b: = Ui.button("Loja", Ui.GOLD.darkened(0.1), 20)
	shop_b.name = "gear_pick_shop"
	shop_b.custom_minimum_size = Vector2(110, 54)
	shop_b.pressed.connect( func() -> void : show_shop("balcao"))
	hh.add_child(shop_b)
	var x: = Ui.button("Fechar", Ui.RED, 20)
	x.name = "gear_pick_close"
	x.custom_minimum_size = Vector2(120, 54)
	x.pressed.connect( func() -> void :
		_no_anim = true
		show_balcao())
	hh.add_child(x)
	var sc: ScrollContainer = Scroll.new()
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(sc)
	var list: = VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 8)
	list.mouse_filter = Control.MOUSE_FILTER_PASS
	sc.add_child(list)
	for g: Dictionary in Prog.gear_list(id):
		list.add_child(_gear_row(String(g["id"]), sc as Scroll))


func _gear_row(gid: String, sc: Scroll) -> Control:
	var gi: Dictionary = st.mg_gear_info(id, gid)
	var g: Dictionary = gi["def"]
	var lv: = int(gi["lv"])
	var pc: = PanelContainer.new()
	pc.name = "gear_row_" + gid
	var rc: Color = Prog.RARITY_COLOR.get(String(gi["rarity"]), Ui.GREEN)
	pc.add_theme_stylebox_override("panel", Base.sbox_cached(Color.WHITE if lv > 0 else Color(0.9, 0.87, 0.84), rc.darkened(0.2), 18, 4))
	pc.mouse_filter = Control.MOUSE_FILTER_PASS
	var h: = HBoxContainer.new()
	h.add_theme_constant_override("separation", 12)
	h.mouse_filter = Control.MOUSE_FILTER_PASS
	pc.add_child(h)
	var pic: = _live_ctl("gear_row_arte_" + gid, func(c: Control) -> void :
		ShopArt.draw_item(c, id, gid, Rect2(Vector2.ZERO, c.size), _t if gi["equipped"] else 0.0, "gear")
		if gi["locked"]:
			c.draw_rect(Rect2(Vector2.ZERO, c.size), Color(0.3, 0.28, 0.3, 0.45))
			ShopArt.lock(c, c.size * 0.5, 14.0))
	pic.custom_minimum_size = Vector2(84, 84)
	h.add_child(pic)
	var v: = VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 0)
	v.mouse_filter = Control.MOUSE_FILTER_PASS
	h.add_child(v)
	v.add_child(Ui.label("%s  ·  %s" % [String(g.get("name", gid)), ("Nv %d/%d" % [lv, int(gi["max"])]) if lv > 0 else String(Prog.RARITY_NAME.get(String(gi["rarity"]), ""))], 22, INK, 800))
	var eff: Array = g.get("effects", [])
	var txt: = String(eff[lv - 1]) if lv > 0 and lv <= eff.size() else String(g.get("desc", ""))
	if gi["locked"]:
		txt = "Trancado: " + ", ".join(gi["missing"])
	var dl: = Ui.label(txt, 16, INK.lightened(0.25), 700)
	dl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(dl)
	if lv > 0:
		var on: bool = gi["equipped"]
		var b: = Ui.button("Tirar" if on else "Equipar", Color(0.55, 0.5, 0.45) if on else Ui.GREEN, 20)
		b.name = "gear_pick_" + gid
		b.custom_minimum_size = Vector2(130, 60)
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		sc.tap(b, func() -> void :
			var err: String = st.mg_gear_equip(id, gid, not on)
			if err == "sem_espaco":
				toast("Os %d espaços estão cheios. Tire um primeiro." % st.mg_gear_slots(id))
				return
			_save()
			_no_anim = true
			show_balcao()
			show_gear_picker())
		h.add_child(b)
	elif not gi["locked"]:
		var bb: = Ui.button("Na loja: %d" % int(gi["price"]), tk["color"].darkened(0.2), 18)
		bb.name = "gear_pick_buy_" + gid
		bb.custom_minimum_size = Vector2(150, 60)
		bb.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		sc.tap(bb, func() -> void : show_shop("balcao"))
		h.add_child(bb)
	return pc


# ---------------------------------------------------------------- Fase 6: Trilha

func show_trilha() -> void :
	screen = "trilha"
	_theme()
	_page_t0 = _t
	var p: = _new_page("mg_trilha")
	var W: = size.x if size.x > 10.0 else 1280.0
	var H: = size.y if size.y > 10.0 else 720.0
	_top_bar(p, "btn_trail_back", "Voltar", show_balcao, "Trilha · " + String(info["name"]))
	var xp: int = st.mg_xp(id)
	var plv: int = st.mg_plv(id)
	var head: = PanelContainer.new()
	head.name = "trail_head"
	head.add_theme_stylebox_override("panel", Base.sbox_cached(Color(0.16, 0.1, 0.18, 0.85), INK, 20, 4))
	head.position = Vector2(18, 114)
	head.size = Vector2(W - 36, 76)
	head.custom_minimum_size = Vector2(W - 36, 76)
	p.add_child(head)
	var hh: = HBoxContainer.new()
	hh.add_theme_constant_override("separation", 12)
	head.add_child(hh)
	var lvl: = _live_ctl("trail_nivel", func(c: Control) -> void : _paint_level(c, xp, _ease_out(_since() / 1.0)))
	lvl.custom_minimum_size = Vector2(minf(W * 0.4, 460.0), 60)
	hh.add_child(lvl)
	var pend: Array = st.mg_trail_pending(id)
	var hint: = _outlined("Suba de nível jogando: cada partida dá XP. Toque em Pegar nas recompensas!" if pend.is_empty() else "%d recompensa%s esperando!" % [pend.size(), "s" if pend.size() > 1 else ""], 19, CREAM, 8)
	hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hh.add_child(hint)
	if pend.size() > 1:
		var all: = Ui.button("Pegar tudo", Ui.GREEN, 22)
		all.name = "trail_claim_all"
		all.custom_minimum_size = Vector2(170, 58)
		all.pressed.connect( func() -> void : trail_claim_all())
		hh.add_child(all)
	var sc: ScrollContainer = Scroll.new()
	sc.name = "trail_scroll"
	sc.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.position = Vector2(0, 204)
	sc.size = Vector2(W, H - 214)
	p.add_child(sc)
	var row: = HBoxContainer.new()
	row.name = "trail_row"
	row.add_theme_constant_override("separation", 0)
	row.mouse_filter = Control.MOUSE_FILTER_PASS
	sc.add_child(row)
	var trail: Array = Prog.trail(id)
	var nw: = 164.0
	var nh: = H - 220.0
	var claimed: Array = st.mg_p6(id)["trail_claimed"]
	for l in range(1, Prog.MAX_PLV + 1):
		row.add_child(_trail_node(l, trail[l - 1], plv, l in claimed, l in pend, Vector2(nw, nh), sc as Scroll))
	# rola até o primeiro pendente (ou o nível atual)
	var focus: = int(pend[0]) if not pend.is_empty() else plv
	var target: = int(maxf(0.0, (focus - 1) * nw - W * 0.4))
	sc.set_deferred("scroll_horizontal", target)


func _trail_node(l: int, rw: Dictionary, plv: int, claimed: bool, pending: bool, sz: Vector2, sc: Scroll) -> Control:
	var c: = Control.new()
	c.name = "trail_node_%d" % l
	c.custom_minimum_size = sz
	c.mouse_filter = Control.MOUSE_FILTER_PASS
	var reached: = l <= plv
	var font: = L.font(800)
	var art: = _live_ctl("trail_arte_%d" % l, func(cc: Control) -> void :
		var s: = cc.size
		var py: = s.y * 0.66
		# caminho
		var col: = Color(0.98, 0.8, 0.3) if reached else Color(0.45, 0.4, 0.46)
		cc.draw_line(Vector2(0, py), Vector2(s.x, py), INK, 18.0)
		cc.draw_line(Vector2(0, py), Vector2(s.x, py), col, 12.0)
		if l == plv:
			var bob: = sin(_t * 4.0) * 4.0
			_star_shape(cc, Vector2(s.x * 0.5, py - 46 + bob), 14, Ui.GOLD, INK, 3.0)
		# cartão da recompensa
		var cr: = Rect2(12, 10, s.x - 24, py - 54)
		var bgc: = CREAM if reached else Color(0.7, 0.66, 0.7)
		if pending:
			var gl: = 0.5 + 0.5 * sin(_t * 4.0 + l)
			cc.draw_style_box(Base.flat_cached(Color(1, 0.9, 0.4, 0.35 + 0.3 * gl), 22), cr.grow(6 + gl * 3.0))
		cc.draw_style_box(Base.sbox_cached(bgc, INK, 18, 4), cr)
		_paint_reward(cc, rw, cr.grow(-14), _t if pending else 0.0, not reached)
		var rt: = Prog.reward_text(id, rw, String(tk["plural"]))
		var lines: = _wrap2(font, rt, 14, cr.size.x - 8)
		for i in lines.size():
			var w: = font.get_string_size(lines[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x
			cc.draw_string(font, Vector2(cr.get_center().x - w * 0.5, cr.end.y - 26 + i * 16), lines[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 14, INK)
		if claimed:
			var cc2: = Vector2(cr.end.x - 16, cr.position.y + 16)
			cc.draw_circle(cc2, 17, INK)
			cc.draw_circle(cc2, 14, Ui.GREEN)
			cc.draw_polyline(PackedVector2Array([cc2 + Vector2(-7, 0), cc2 + Vector2(-2, 6), cc2 + Vector2(8, -6)]), Color.WHITE, 4.0)
		elif not reached:
			ShopArt.lock(cc, Vector2(cr.end.x - 18, cr.position.y + 20), 10.0)
		# bolinha do nível
		var bc: = Vector2(s.x * 0.5, py)
		cc.draw_circle(bc, 28, INK)
		cc.draw_circle(bc, 24, Ui.GOLD if reached else Color(0.6, 0.56, 0.6))
		var t: = str(l)
		var tw: = font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x
		cc.draw_string_outline(font, bc + Vector2(-tw * 0.5, 9), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, 7, INK)
		cc.draw_string(font, bc + Vector2(-tw * 0.5, 9), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color.WHITE))
	art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	c.add_child(art)
	if pending:
		var b: = Ui.button("Pegar", Ui.GREEN, 22)
		b.name = "trail_claim_%d" % l
		b.position = Vector2(14, sz.y * 0.66 + 40)
		b.size = Vector2(sz.x - 28, 56)
		sc.tap(b, func() -> void : trail_claim(l))
		c.add_child(b)
	return c


func trail_claim(l: int) -> void :
	var r: Dictionary = st.mg_trail_claim(id, l)
	if r.is_empty():
		return
	_save()
	if String(r.get("kind", "")) == "bau":
		var ch: Array = st.mg_p6(id)["chests"]
		var got: Dictionary = st.mg_chest_open(id, ch.size() - 1)
		_save()
		show_trilha()
		show_chest(got, func() -> void : show_trilha())
		return
	show_trilha()
	toast("Nível %d: %s!" % [l, Prog.reward_text(id, r, String(tk["plural"]))])


func trail_claim_all() -> void :
	var n: = 0
	for l: int in st.mg_trail_pending(id):
		var r: Dictionary = st.mg_trail_claim(id, l)
		if not r.is_empty():
			n += 1
	_save()
	show_trilha()
	var chests: int = (st.mg_p6(id)["chests"] as Array).size()
	toast("%d recompensas recebidas!%s" % [n, (" Baús guardados: %d (abra no menu)." % chests) if chests > 0 else ""])


# ---------------------------------------------------------------- Fase 6: abrir baú

func open_stored_chest() -> void :
	var ch: Array = st.mg_p6(id)["chests"]
	if ch.is_empty():
		return
	var got: Dictionary = st.mg_chest_open(id, 0)
	_save()
	show_chest(got, func() -> void :
		_no_anim = true
		show_balcao())


# Animação: baú treme, tampa abre com luz, cartas voam e viram; "Pegar" fecha.
func show_chest(got: Dictionary, on_done: Callable) -> void :
	var old: = find_child("chest_fx", true, false)
	if old:
		old.queue_free()
	var layer: = Control.new()
	layer.name = "chest_fx"
	layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(layer)
	move_child(toast_box, -1)
	var t0: = _t
	var tier: = String(got.get("tier", "comum"))
	var items: Array = []
	var cards: Dictionary = got.get("cards", {})
	for hid: Variant in cards:
		items.append([str(hid), int(cards[hid])])
	items.append(["", int(got.get("fichas", 0))])
	var font: = L.font(800)
	var new_h: Array = got.get("heroes_new", [])
	var art: = _live_ctl("chest_fx_arte", func(c: Control) -> void :
		var s: = c.size
		var e: = _t - t0
		c.draw_rect(Rect2(Vector2.ZERO, s), Color(0.05, 0.03, 0.08, minf(0.84, e * 3.0)))
		var cc: = Vector2(s.x * 0.5, s.y * 0.42)
		var shake: = 0.0
		if e < 0.8:
			shake = sin(e * 60.0) * 6.0 * clampf(e / 0.8, 0.0, 1.0)
		var open_k: = clampf((e - 0.8) / 0.3, 0.0, 1.0)
		var drop: = _ease_out(e / 0.35)
		var cs: = minf(s.y * 0.42, 300.0) * (1.0 + 0.08 * sin(clampf((e - 0.8) / 0.3, 0.0, 1.0) * PI))
		HeroArt.draw_chest(c, cc + Vector2(shake, -200.0 * (1.0 - drop)), cs, tier, open_k, _t)
		var tn: = String(Prog.CHEST_NAME.get(tier, "Baú"))
		var tw: = font.get_string_size(tn, HORIZONTAL_ALIGNMENT_LEFT, -1, 40).x
		c.draw_string_outline(font, Vector2((s.x - tw) * 0.5, 66), tn, HORIZONTAL_ALIGNMENT_LEFT, -1, 40, 12, INK)
		c.draw_string(font, Vector2((s.x - tw) * 0.5, 66), tn, HORIZONTAL_ALIGNMENT_LEFT, -1, 40, (Prog.CHEST_COLOR[tier] as Color).lightened(0.3))
		# cartas voando para a fila
		var n: = items.size()
		var cw: = minf(150.0, (s.x - 80.0) / n - 16.0)
		var chh: = cw * 1.3
		var row_w: = n * cw + (n - 1) * 16.0
		for i in n:
			var st0: = 1.05 + i * 0.22
			var k: = _ease_out((e - st0) / 0.45)
			if k <= 0.0:
				continue
			var dst: = Vector2((s.x - row_w) * 0.5 + i * (cw + 16.0), s.y - chh - 40.0)
			var src: = cc - Vector2(cw, chh) * 0.5
			var pos: = src.lerp(dst, k) + Vector2(0, -sin(k * PI) * 120.0)
			var flip: = absf(cos(clampf(k, 0.0, 1.0) * PI * 2.0))
			var w: = cw * maxf(0.08, flip if k < 1.0 else 1.0)
			var r: = Rect2(pos + Vector2((cw - w) * 0.5, 0), Vector2(w, chh))
			var it: Array = items[i]
			var hid: String = it[0]
			HeroArt.draw_card(c, r, id, hid, int(it[1]), _t, String(Prog.hero_def(id, hid).get("rarity", "comum")) if hid != "" else "comum", tk["color"])
			if k >= 1.0 and hid != "" and hid in new_h:
				_center_at(c, "NOVO!", r.position + Vector2(cw * 0.5, -8), 22))
	art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(art)
	var ok_b: = Ui.button("Pegar!", Ui.GREEN, 28)
	ok_b.name = "chest_ok"
	ok_b.custom_minimum_size = Vector2(220, 70)
	ok_b.size = Vector2(220, 70)
	var W: = size.x if size.x > 10.0 else 1280.0
	ok_b.position = Vector2(W - 250, 24)
	ok_b.pressed.connect( func() -> void :
		layer.queue_free()
		if on_done.is_valid():
			on_done.call())
	layer.add_child(ok_b)
	ok_b.modulate.a = 0.0
	var tw: = ok_b.create_tween()
	tw.tween_property(ok_b, "modulate:a", 1.0, 0.3).set_delay(1.2 + items.size() * 0.22)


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
