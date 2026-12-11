extends Control

# ============================================================================
# CONTRATO DA MOLDURA (Fase 5) — leia antes de converter um jogo
# ============================================================================
# A moldura (shell.gd) não tem mais tela de fases. "Jogar" começa uma PARTIDA
# SORTEADA. Todo jogo recebe em ctx:
#   ctx.run = {seed: int, pimenta: 0..5, daily: bool, ups: {item_id: nível},
#              minutes_target: int, day: int}
#   ctx.seed  = ctx.run.seed (compatibilidade)
#   ctx.level = fase usada pelo adaptador (jogos não convertidos)
#
# Jogo NÃO convertido (todos, na Onda A): a moldura sorteia pela semente uma
# fase entre as declaradas (LEVELS/levels()), numa faixa que sobe com a
# Pimenta (registry.pick_level), e roda essa fase como a partida.
#
# Jogo CONVERTIDO: declare no script do jogo
#     const RUN_MODE := true
# A moldura então não sorteia fase (ctx.level = 1) e o jogo monta a partida
# inteira a partir de ctx.run (semente, Pimenta, melhorias, duração alvo).
#
# O que o jogo pode mandar em finish(win, rewards, score, extra):
#   extra.col    = [peca_id, ...]   peças da coleção achadas na partida
#   extra.stats  = {stat: n, ...}   somados às missões do dia
#   extra.bosses = n                chefes derrotados (cartão de fim/recorde)
#   extra.time   = segundos         (se não mandar, a base mede sozinha)
#   (continuam valendo: stars, tickets, progress_meta, quit)
#
# Declarações opcionais (static) no jogo:
#   static func missions() -> Array    modelos {id, text, stat, goal, reward, mode?}
#   static func collection() -> Array  catálogo [{id, name, color?, rare?}]
#   SHOP com itens kind "upgrade": {id, name, desc, kind: "upgrade",
#        prices: [p1, p2, ...], effects: ["nível 1", ...], tab?}
#
# Helpers para o jogo: run_ctx(), mg_elapsed(), pimenta(), up_level(item_id), is_daily().
# Nível da melhoria = meta.up[item_id] (0 se não tem), já copiado em ctx.run.ups.
# ============================================================================
# CONTRATO DA PROGRESSÃO (Fase 6) — regras em prog.gd, telas em shell.gd
# ============================================================================
# O menu do jogo (balcão) tem herói escolhido, nível do jogador (1–30) com
# Trilha, até 3 espaços de equipamento, baús e a tela de Heróis. O jogo declara
# (tudo opcional; sem ROSTER a moldura usa o herói-padrão genérico de prog.gd):
#
#   const ROSTER := [               # personagens jogáveis; o 1º é grátis (nível 1)
#       {id, name, rarity: "comum"|"raro"|"epico",
#        lock: {lvl?: int, boss?: String, pimenta?: int, col?: int},
#        base: {stat: valor}, growth: {stat: valor por nível},
#        powers: {5: {id, name, desc}, 10: {id, name, desc}}, desc}, ...]
#   const GEAR := [                 # equipamentos (nível 1–5, até 3 equipados)
#       {id, name, rarity, slot?, lock, max_level: 5, prices: [5 preços],
#        effects: [5 textos], desc, stats?: {stat: [bônus por nível]}}, ...]
#       (stats somam sozinhos em ctx.run.hero.stats; o resto o jogo lê com
#        gear_level(id). slot igual = só um equipado por vez.)
#   const TRAIL := {nivel: recompensa}   # troca prêmios da Trilha padrão:
#       {kind: "fichas", n} | {kind: "bau", tier} | {kind: "cartas", hero, n}
#       {kind: "equip", gear} | {kind: "visual", id, name}
#   const BOSS_NAMES := {boss_id: "Nome"}   # para o texto das travas
#   static func draw_hero(ci: CanvasItem, hero_id: String, level: int, rect: Rect2, t: float)
#       desenho do herói no nível (muda em 3, 5, 7 e 10). Sem ela, hero_art.gd
#       desenha um genérico com sino (3), capacete (5), armadura (7), coroa (10).
#
# Na partida: ctx.run.hero = {id, level, stats, powers: [ids], rarity}
#             ctx.run.gear = [{id, level}]
# Helpers: hero_stat(name, def), has_power(id), gear_level(id), hero_id().
# Fim: finish(..., {xp?: int, bosses?: [boss_id, ...] ou n, stats}). Sem xp a
# moldura calcula pelo tempo, vitória, Pimenta e chefes; o baú (comum/raro/
# épico) sai da vitória + chefes + Pimenta e abre no cartão de fim.
# ============================================================================

signal finished(result: Dictionary)

const L = preload("res://scripts/lib.gd")
const D = preload("res://scripts/game/data.gd")
const Ui = preload("res://scripts/game/ui.gd")
const MGR = preload("res://scripts/minigames/registry.gd")
const Bake = preload("res://scripts/minigames/sprite_bake.gd")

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
var _t0_ms: = 0
var _paused_ms: = 0
var _pause_at: = 0
var _bake: Node


func _ready() -> void :
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	rng.seed = int(ctx.get("seed", 7))
	_t0_ms = Time.get_ticks_msec()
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



# Atlas de desenhos prontos do jogo (ver sprite_bake.gd): desenho que não muda
# é renderizado uma vez e depois vira uma só chamada por uso.
func bake() -> Node:
	if _bake == null:
		_bake = Bake.new()
		add_child(_bake)
	return _bake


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
	if is_daily():
		h.add_child(Ui.label("Desafio do Dia", 16, Color(0.85, 0.4, 0.08), 800))
	if pimenta() > 0:
		h.add_child(Ui.label("Pimenta %d" % pimenta(), 16, Color(0.85, 0.16, 0.12), 800))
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
		_pause_at = Time.get_ticks_msec()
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
		_paused_ms += Time.get_ticks_msec() - _pause_at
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


static func missions() -> Array:
	return []


static func collection() -> Array:
	return []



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
	for k: String in ["tickets", "progress_meta", "quit", "col", "stats", "bosses", "xp"]:
		if extra.has(k):
			r[k] = extra[k]
	r["time"] = float(extra["time"]) if extra.has("time") else mg_elapsed()
	if not used.is_empty():
		r["used"] = used.duplicate()
	finished.emit(r)


func quit() -> void :
	finish(false, {}, 0, {"quit": true})



func mg_elapsed() -> float:
	if _t0_ms <= 0:
		return 0.0
	var p: = _paused_ms + (Time.get_ticks_msec() - _pause_at if paused else 0)
	return maxf(0.0, (Time.get_ticks_msec() - _t0_ms - p) / 1000.0)


func run_ctx() -> Dictionary:
	return ctx.get("run", {})


func pimenta() -> int:
	return int(run_ctx().get("pimenta", 0))


func is_daily() -> bool:
	return bool(run_ctx().get("daily", false))


func up_level(item_id: String) -> int:
	return int(run_ctx().get("ups", progress().get("meta", {}).get("up", {})).get(item_id, 0))


# ---------------------------------------------------------------- Fase 6: herói e equipamentos

func run_hero() -> Dictionary:
	var h: Variant = run_ctx().get("hero", {})
	return h if h is Dictionary else {}


func hero_id() -> String:
	return String(run_hero().get("id", ""))


func hero_level() -> int:
	return int(run_hero().get("level", 1))


func hero_stat(stat: String, def: = 0.0) -> float:
	var s: Variant = run_hero().get("stats", {})
	return float((s as Dictionary).get(stat, def)) if s is Dictionary else def


func has_power(power_id: String) -> bool:
	var p: Variant = run_hero().get("powers", [])
	return p is Array and power_id in (p as Array)


func gear_level(gear_id: String) -> int:
	var g: Variant = run_ctx().get("gear", [])
	if g is Array:
		for e: Variant in g:
			if e is Dictionary and String(e.get("id", "")) == gear_id:
				return int(e.get("level", 0))
	return 0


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
		# o Godot liga o _process sozinho no _ready quando o script tem _process:
		# sem isto toda camada "fixa" era redesenhada todo quadro
		set_process(live)

	func dirty() -> void :
		queue_redraw()

	func _process(_d: float) -> void :
		queue_redraw()


func add_layer(paint: Callable, live: = false, parent: Control = null) -> Control:
	var l: = Layer.new(paint, live)
	(parent if parent != null else body).add_child(l)
	return l



# Camada FIXA em cache: o paint desenha uma vez numa SubViewport (do tamanho em
# pixels da tela) e a camada mostra só a textura pronta — 1 draw call em vez de
# centenas, e nenhum GDScript por quadro. Chame dirty() quando algo dela mudar.
# paint recebe o Control onde desenhar (coordenadas iguais às da camada).
class Cached extends Control:
	var vp: SubViewport
	var inner: Control
	var q: = 0.0

	func _init(paint: Callable) -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		vp = SubViewport.new()
		vp.disable_3d = true
		vp.transparent_bg = true
		vp.gui_disable_input = true
		vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
		inner = Control.new()
		inner.mouse_filter = Control.MOUSE_FILTER_IGNORE
		inner.draw.connect(paint.bind(inner))
		vp.add_child(inner)
		add_child(vp)
		resized.connect(_fit)

	func _ready() -> void:
		set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_fit()

	func _process(_d: float) -> void:
		if Bake.screen_q(self) != q:
			_fit()

	func _fit() -> void:
		if not is_inside_tree():
			return
		q = Bake.screen_q(self)
		vp.size = Vector2i(maxi(1, ceili(size.x * q)), maxi(1, ceili(size.y * q)))
		inner.size = size
		inner.scale = Vector2(q, q)
		# escala exata da tela: pixel a pixel (nítido); senão filtra
		var real: = get_screen_transform().get_scale().x
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST if absf(real - q) < 0.01 else CanvasItem.TEXTURE_FILTER_LINEAR
		dirty()

	func dirty() -> void:
		inner.queue_redraw()
		vp.render_target_update_mode = SubViewport.UPDATE_ONCE
		queue_redraw()

	func _draw() -> void:
		draw_texture_rect(vp.get_texture(), Rect2(Vector2.ZERO, size), false)


func add_cached(paint: Callable, parent: Control = null, behind: = false) -> Cached:
	var l: = Cached.new(paint)
	l.show_behind_parent = behind
	(parent if parent != null else body).add_child(l)
	return l


# Lote de triângulos coloridos: muitos quadriláteros/polígonos convexos de cor
# lisa viram UMA chamada (em vez de um draw_colored_polygon, que triangula, por
# peça). Use dentro do _draw: add_quad/add_fan..., depois flush(ci).
class Tris:
	var pts: = PackedVector2Array()
	var cols: = PackedColorArray()
	var idx: = PackedInt32Array()

	func add_quad(a: Vector2, b: Vector2, c: Vector2, d: Vector2, col: Color) -> void:
		var n: = pts.size()
		pts.append(a); pts.append(b); pts.append(c); pts.append(d)
		for k in 4:
			cols.append(col)
		idx.append(n); idx.append(n + 1); idx.append(n + 2)
		idx.append(n); idx.append(n + 2); idx.append(n + 3)

	# polígono convexo (leque a partir do 1º ponto)
	func add_fan(poly: PackedVector2Array, col: Color) -> void:
		var n: = pts.size()
		pts.append_array(poly)
		for k in poly.size():
			cols.append(col)
		for k in range(1, poly.size() - 1):
			idx.append(n); idx.append(n + k); idx.append(n + k + 1)

	func flush(ci: CanvasItem) -> void:
		if not idx.is_empty():
			RenderingServer.canvas_item_add_triangle_array(ci.get_canvas_item(), idx, pts, cols)
		pts.clear()
		cols.clear()
		idx.clear()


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
