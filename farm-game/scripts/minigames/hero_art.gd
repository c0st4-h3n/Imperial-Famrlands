extends RefCounted

# Desenhos da progressão (Fase 6), tudo em código:
#   draw_hero(ci, game_id, hero_id, level, rect, t, locked)
#       herói no nível: se o jogo tem `static func draw_hero(ci, hero_id, level,
#       rect, t)`, usa a dele; senão desenha aqui (Espantalho/Vaca/Pato do
#       Espantalho Sobrevivente, ou o mascote genérico) com os enfeites que
#       mostram o nível: sino (3), capacete (5), armadura (7), aura + coroa (10).
#       locked = silhueta escura (herói trancado).
#   draw_scene(ci, game_id, rect, t, accent)   cenário do jogo atrás do menu
#   draw_chest(ci, c, s, tier, open_k, t)      baú (0 = fechado, 1 = aberto)
#   draw_card(ci, rect, game_id, hero_id, n, t, rarity)   carta de herói
# Quadro lógico dos heróis: 200 x 200 centrado em (0, 0), pés em y ~ 84.

const Ui = preload("res://scripts/game/ui.gd")
const L = preload("res://scripts/lib.gd")
const MGR = preload("res://scripts/minigames/registry.gd")
const P = preload("res://scripts/minigames/prog.gd")
const SPR = preload("res://scripts/minigames/sprites.gd")

const INK: = Color(0.2, 0.1, 0.07)
const WHITE: = Color(1, 1, 1)
const SIL: = Color(0.13, 0.1, 0.16)
const GOLD: = Color(0.98, 0.76, 0.16)
const METAL: = Color(0.7, 0.74, 0.8)

static var _ci: CanvasItem
static var _b: = Transform2D.IDENTITY
static var _t: = 0.0
static var _sil: = false


# ---------------------------------------------------------------- entrada

static var _draws: = {}
static var _draws_locked: = {}
static var _colors: = {}


static func game_draws(game_id: String) -> bool:
	if not MGR.LIST.has(game_id):
		return false
	if not _draws.has(game_id):
		_draws[game_id] = false
		for m: Dictionary in MGR.script_of(game_id).get_script_method_list():
			if String(m.get("name", "")) == "draw_hero":
				_draws[game_id] = true
				# 6º argumento opcional (locked): o jogo desenha a própria silhueta
				_draws_locked[game_id] = (m.get("args", []) as Array).size() >= 6
	return _draws[game_id]


static func draw_hero(ci: CanvasItem, game_id: String, hero_id: String, level: int, rect: Rect2, t: float, locked: = false) -> void :
	if game_draws(game_id) and (not locked or bool(_draws_locked.get(game_id, false))):
		if locked:
			MGR.script_of(game_id).call("draw_hero", ci, hero_id, level, rect, t, true)
		else:
			MGR.script_of(game_id).call("draw_hero", ci, hero_id, level, rect, t)
		return
	var s: = minf(rect.size.x, rect.size.y) / 200.0
	if s <= 0.0:
		return
	if not hero_id in ["espantalho", "heroi_vaca", "heroi_pato"] and _mascote_ia(ci, game_id, level, rect, t, locked):
		return
	_ci = ci
	_t = t
	_sil = locked
	_b = Transform2D(0.0, Vector2(s, s), 0.0, rect.get_center())
	var stage: = 0 if locked else P.look_stage(level)
	if stage >= 4:
		_aura()
	var bob: = sin(t * 2.6) * 3.0
	var a: Dictionary
	match hero_id:
		"espantalho":
			a = _espantalho(bob, stage)
		"heroi_vaca":
			a = _vaca(bob, stage)
		"heroi_pato":
			a = _pato(bob, stage)
		_:
			a = _mascote(bob, stage, _game_color(game_id))
	if stage >= 3:
		_armor(a)
	if stage >= 1:
		_bell(a)
	if stage >= 2:
		_helmet(a, stage >= 4)
	elif stage >= 4:
		_crown(a["head"] + Vector2(0, - float(a["head_r"]) - 4.0))
	ci.draw_set_transform_matrix(Transform2D.IDENTITY)
	_sil = false


static func _game_color(game_id: String) -> Color:
	if not _colors.has(game_id):
		_colors[game_id] = MGR.ticket(game_id).get("color", GOLD) if MGR.LIST.has(game_id) else GOLD
	return _colors[game_id]


# Mascote em sprite IA: um por jogo (art/ia/geral/mascote_<jogo>_<estágio>),
# ou o branco tingido com a cor da ficha. Trancado = silhueta escura.
static func _mascote_ia(ci: CanvasItem, game_id: String, level: int, rect: Rect2, t: float, locked: bool) -> bool:
	var stage: = 0 if locked else P.look_stage(level)
	var mod: = Color.WHITE
	var sp: = SPR.tex("geral", "mascote_%s_%d" % [game_id, stage])
	if sp == null:
		sp = SPR.tex("geral", "mascote_%d" % stage)
		mod = _game_color(game_id).lightened(0.1)
	if sp == null:
		return false
	_mip(ci)
	if locked:
		mod = Color(SIL.r * 1.4, SIL.g * 1.4, SIL.b * 1.4)
	if stage >= 4:
		_ci = ci
		_t = t
		_sil = false
		var k: = minf(rect.size.x, rect.size.y) / 200.0
		_b = Transform2D(0.0, Vector2(k, k), 0.0, rect.get_center())
		_aura()
		ci.draw_set_transform_matrix(Transform2D.IDENTITY)
	# como SPR.hero_box, com modulate e o "squash" do mascote
	var h: = minf(rect.size.x, rect.size.y)
	var kk: = h / 200.0
	var foot: = rect.get_center() + Vector2(0, 88.0 * kk)
	ci.draw_colored_polygon(_ellp(foot, 54.0 * kk, 11.0 * kk, 20), Color(0, 0, 0, 0.18))
	var sq: = 1.0 + sin(t * 2.6) * 0.03
	var bob: = - absf(sin(t * 2.6)) * 3.0 * kk
	var sz: = sp.get_size()
	var hh: = 176.0 * kk / sq
	var w: = hh * sz.x / sz.y * sq * sq
	ci.draw_texture_rect(sp, Rect2(foot.x - w * 0.5, foot.y - hh + 2.0 * kk + bob, w, hh), false, mod)
	return true


# ---------------------------------------------------------------- ajudantes

static func _c(col: Color) -> Color:
	return Color(SIL, col.a) if _sil else col


static func _tf(pos: = Vector2.ZERO, rot: = 0.0, sc: = Vector2.ONE) -> void :
	_ci.draw_set_transform_matrix(_b * Transform2D(rot, sc, 0.0, pos))


static func _ellp(c: Vector2, rx: float, ry: float, n: = 26) -> PackedVector2Array:
	var pts: = PackedVector2Array()
	for k in n:
		var a: = TAU * k / n
		pts.append(c + Vector2(cos(a) * rx, sin(a) * ry))
	return pts


static func _ell(c: Vector2, rx: float, ry: float, col: Color, line: = 0.0) -> void :
	var pts: = _ellp(c, rx, ry)
	_ci.draw_colored_polygon(pts, _c(col))
	if line > 0.0:
		pts.append(pts[0])
		_ci.draw_polyline(pts, INK, line, true)


static func _disc(c: Vector2, r: float, col: Color, line: = 3.0) -> void :
	_ci.draw_circle(c, r, _c(col))
	if line > 0.0:
		_ci.draw_arc(c, r, 0.0, TAU, 28, INK, line, true)


static func _poly(pts: PackedVector2Array, col: Color, line: = 3.0) -> void :
	_ci.draw_colored_polygon(pts, _c(col))
	if line > 0.0:
		var o: = pts.duplicate()
		o.append(pts[0])
		_ci.draw_polyline(o, INK, line, true)


static func _line(a: Vector2, b: Vector2, col: Color, w: float, outline: = 0.0) -> void :
	if outline > 0.0:
		_ci.draw_line(a, b, INK, w + outline * 2.0, true)
	_ci.draw_line(a, b, _c(col), w, true)


static func _eyes(c: Vector2, gap: float, r: float) -> void :
	if _sil:
		return
	var blink: = fmod(_t + gap, 3.7) < 0.12
	for sx: float in [-1.0, 1.0]:
		var e: = c + Vector2(sx * gap, 0)
		if blink:
			_ci.draw_line(e - Vector2(r, 0), e + Vector2(r, 0), INK, 2.5, true)
		else:
			_ci.draw_circle(e, r, INK)
			_ci.draw_circle(e + Vector2(-r * 0.3, -r * 0.35), r * 0.35, WHITE)


static func _shadow(y: float, w: float) -> void :
	_ci.draw_colored_polygon(_ellp(Vector2(0, y), w, w * 0.2), Color(0, 0, 0, 0.22))


# ---------------------------------------------------------------- heróis do Espantalho Sobrevivente

static func _espantalho(bob: float, stage: int) -> Dictionary:
	_tf()
	_shadow(86.0, 46.0)
	_tf(Vector2(0, bob))
	var wood: = Color(0.6, 0.4, 0.22)
	_line(Vector2(0, 20), Vector2(0, 84), wood, 9.0, 3.0)
	var sway: = sin(_t * 2.0) * 3.0
	_line(Vector2(-64, -8 + sway), Vector2(64, -8 - sway), wood, 9.0, 3.0)
	var straw: = Color(0.98, 0.84, 0.36)
	for sx: float in [-1.0, 1.0]:
		var o: = Vector2(sx * 64.0, -8 - sway * sx)
		for k in 4:
			var a: = (k - 1.5) * 0.4
			_line(o, o + Vector2(sx * cos(a), sin(a)) * 18.0, straw, 4.0, 2.0)
	var shirt: = Color(0.86, 0.3, 0.26)
	_poly(PackedVector2Array([Vector2(-36, -20), Vector2(36, -20), Vector2(30, 34), Vector2(-30, 34)]), shirt, 4.0)
	if not _sil:
		_ci.draw_line(Vector2(-32, 6), Vector2(32, 6), shirt.darkened(0.25), 4.0)
		_ci.draw_line(Vector2(-10, -20), Vector2(-9, 34), shirt.darkened(0.25), 4.0)
		_ci.draw_line(Vector2(12, -20), Vector2(11, 34), shirt.darkened(0.25), 4.0)
		_ci.draw_rect(Rect2(10, 10, 14, 14), Color(0.35, 0.55, 0.85))
		_ci.draw_rect(Rect2(10, 10, 14, 14), INK, false, 2.5)
	for k in 5:
		_line(Vector2(-22 + k * 11, 34), Vector2(-24 + k * 12, 46), straw, 4.0, 1.5)
	var head: = Vector2(0, -48)
	_disc(head, 30.0, Color(0.93, 0.82, 0.6), 4.0)
	_eyes(head + Vector2(0, -2), 11.0, 5.5)
	if not _sil:
		_ci.draw_arc(head + Vector2(0, 8), 12.0, 0.35, PI - 0.35, 12, INK, 3.0, true)
		for k in 4:
			var x: = -9.0 + k * 6.0
			_ci.draw_line(head + Vector2(x, 15), head + Vector2(x, 21), INK, 2.0)
		_ci.draw_circle(head + Vector2(-20, 6), 5.0, Color(1, 0.55, 0.5, 0.6))
		_ci.draw_circle(head + Vector2(20, 6), 5.0, Color(1, 0.55, 0.5, 0.6))
	if stage < 2:
		_ell(head + Vector2(0, -20), 50, 12, Color(0.95, 0.78, 0.35), 3.5)
		var crown: = PackedVector2Array([head + Vector2(-25, -22), head + Vector2(25, -22), head + Vector2(19, -56), head + Vector2(-19, -56)])
		_poly(crown, Color(0.98, 0.84, 0.42), 3.5)
		if not _sil:
			_ci.draw_rect(Rect2(head + Vector2(-24, -33), Vector2(48, 10)), Color(0.85, 0.25, 0.25))
	return {"head": head, "head_r": 30.0, "neck": Vector2(0, -18), "chest": Rect2(-34, -18, 68, 50), "col": shirt}


static func _vaca(bob: float, stage: int) -> Dictionary:
	_tf()
	_shadow(86.0, 62.0)
	_tf(Vector2(0, bob))
	var white: = Color(0.98, 0.97, 0.94)
	for lx: float in [-34.0, -14.0, 14.0, 34.0]:
		_poly(PackedVector2Array([Vector2(lx - 8, 30), Vector2(lx + 8, 30), Vector2(lx + 8, 80), Vector2(lx - 8, 80)]), white, 3.0)
		_poly(PackedVector2Array([Vector2(lx - 8, 70), Vector2(lx + 8, 70), Vector2(lx + 8, 82), Vector2(lx - 8, 82)]), Color(0.3, 0.22, 0.2), 3.0)
	var tail: = sin(_t * 3.0) * 8.0
	_line(Vector2(-54, 6), Vector2(-70, 34 + tail), INK, 4.0)
	_disc(Vector2(-70, 36 + tail), 6.0, INK, 0.0)
	_ell(Vector2(0, 18), 58.0, 36.0, white, 4.0)
	if not _sil:
		_ell(Vector2(-26, 10), 15.0, 11.0, INK)
		_ell(Vector2(24, 28), 13.0, 9.0, INK)
		_ell(Vector2(30, 0), 8.0, 6.0, INK)
		_ci.draw_arc(Vector2(0, 18), 34.0, PI + 0.4, TAU - 0.4, 16, METAL, 10.0, true)
	var head: = Vector2(0, -30)
	_poly(PackedVector2Array([head + Vector2(-16, -18), head + Vector2(-30, -48), head + Vector2(-6, -26)]), Color(0.98, 0.9, 0.6), 3.0)
	_poly(PackedVector2Array([head + Vector2(16, -18), head + Vector2(30, -48), head + Vector2(6, -26)]), Color(0.98, 0.9, 0.6), 3.0)
	_ell(head + Vector2(-36, -8), 14.0, 8.0, white, 3.0)
	_ell(head + Vector2(36, -8), 14.0, 8.0, white, 3.0)
	_disc(head, 30.0, white, 4.0)
	_ell(head + Vector2(0, 16), 22.0, 14.0, Color(0.98, 0.7, 0.72), 3.5)
	if not _sil:
		_ci.draw_circle(head + Vector2(-8, 16), 3.5, INK)
		_ci.draw_circle(head + Vector2(8, 16), 3.5, INK)
	_eyes(head + Vector2(0, -6), 11.0, 5.5)
	if stage < 2:
		_poly(PackedVector2Array([head + Vector2(-26, -26), head + Vector2(26, -26), head + Vector2(26, -12), head + Vector2(-26, -12)]), METAL, 3.0)
	return {"head": head + Vector2(0, -8), "head_r": 30.0, "neck": Vector2(0, 8), "chest": Rect2(-40, 8, 80, 36), "col": white}


static func _pato(bob: float, stage: int) -> Dictionary:
	_tf()
	_shadow(86.0, 44.0)
	_tf(Vector2(0, bob * 1.3))
	var orange: = Color(1.0, 0.6, 0.12)
	var yel: = Color(1.0, 0.88, 0.3)
	for sx: float in [-1.0, 1.0]:
		_line(Vector2(sx * 12, 40), Vector2(sx * 14, 76), INK, 6.0)
		_ell(Vector2(sx * 18, 80), 13.0, 6.0, orange, 3.0)
	# espada nas costas
	_line(Vector2(-44, -40), Vector2(20, 30), Color(0.85, 0.88, 0.92), 6.0, 3.0)
	_line(Vector2(-34, -18), Vector2(-20, -32), Color(0.6, 0.2, 0.2), 8.0, 2.0)
	_ell(Vector2(0, 14), 40.0, 34.0, yel, 4.0)
	var flap: = sin(_t * 5.0) * 6.0
	_poly(PackedVector2Array([Vector2(-34, 2), Vector2(-58, -10 + flap), Vector2(-40, 24)]), yel.darkened(0.08), 3.0)
	_poly(PackedVector2Array([Vector2(34, 2), Vector2(58, -10 - flap), Vector2(40, 24)]), yel.darkened(0.08), 3.0)
	var head: = Vector2(0, -36)
	_disc(head, 28.0, yel, 4.0)
	_ell(head + Vector2(0, 12), 18.0, 8.0, orange, 3.0)
	if not _sil:
		_ci.draw_rect(Rect2(head + Vector2(-28, -12), Vector2(56, 14)), Color(0.15, 0.13, 0.2))
		for sx: float in [-1.0, 1.0]:
			_ci.draw_circle(head + Vector2(sx * 10, -5), 5.0, WHITE)
			_ci.draw_circle(head + Vector2(sx * 10 + 1, -5), 2.5, INK)
	if stage < 2:
		_poly(PackedVector2Array([head + Vector2(-28, -24), head + Vector2(28, -24), head + Vector2(28, -16), head + Vector2(-28, -16)]), Color(0.88, 0.2, 0.2), 0.0)
		var fly: = sin(_t * 6.0) * 6.0
		_ci.draw_polyline(PackedVector2Array([head + Vector2(-28, -20), head + Vector2(-48, -26 + fly), head + Vector2(-64, -18 - fly)]), _c(Color(0.88, 0.2, 0.2)), 6.0, true)
	return {"head": head, "head_r": 28.0, "neck": Vector2(0, -10), "chest": Rect2(-32, -6, 64, 44), "col": yel}


# Mascote genérico (jogos sem desenho próprio): bolinha fofa na cor da ficha.
static func _mascote(bob: float, stage: int, col: Color) -> Dictionary:
	_tf()
	_shadow(86.0, 50.0)
	var sq: = 1.0 + sin(_t * 2.6) * 0.03
	_tf(Vector2(0, bob), 0.0, Vector2(sq, 1.0 / sq))
	for sx: float in [-1.0, 1.0]:
		_ell(Vector2(sx * 24, 78), 18.0, 9.0, col.darkened(0.35), 3.0)
	_ell(Vector2(0, 20), 58.0, 60.0, col, 4.5)
	_ell(Vector2(0, 36), 36.0, 32.0, col.lightened(0.4), 0.0)
	var wave: = sin(_t * 3.0) * 0.3
	for sx: float in [-1.0, 1.0]:
		var hand: = Vector2(sx * 62, 22) + Vector2(0, -12 if sx > 0 else 0).rotated(wave)
		_disc(hand, 13.0, col.darkened(0.1), 3.5)
	var head: = Vector2(0, -16)
	_eyes(head, 18.0, 8.0)
	if not _sil:
		_ci.draw_arc(head + Vector2(0, 14), 12.0, 0.3, PI - 0.3, 12, INK, 3.5, true)
		_ci.draw_circle(head + Vector2(-32, 10), 7.0, Color(1, 0.5, 0.5, 0.5))
		_ci.draw_circle(head + Vector2(32, 10), 7.0, Color(1, 0.5, 0.5, 0.5))
	# topete
	_poly(PackedVector2Array([Vector2(-8, -38), Vector2(0, -60), Vector2(6, -40), Vector2(16, -54), Vector2(14, -36)]), col.darkened(0.15), 3.0)
	return {"head": Vector2(0, -16), "head_r": 44.0, "neck": Vector2(0, 14), "chest": Rect2(-40, 14, 80, 44), "col": col}


# ---------------------------------------------------------------- enfeites de nível

static func _bell(a: Dictionary) -> void :
	var n: Vector2 = a["neck"]
	var sw: = sin(_t * 4.0) * 0.25
	_tf(Vector2(0, sin(_t * 2.6) * 3.0))
	_ci.draw_line(n + Vector2(-26, -4), n + Vector2(26, -4), INK, 9.0, true)
	_ci.draw_line(n + Vector2(-26, -4), n + Vector2(26, -4), _c(Color(0.25, 0.45, 0.9)), 5.0, true)
	_tf(Vector2(0, sin(_t * 2.6) * 3.0) + n, sw)
	_poly(PackedVector2Array([Vector2(-11, 0), Vector2(11, 0), Vector2(14, 18), Vector2(-14, 18)]), GOLD, 3.0)
	_disc(Vector2(0, 0), 10.0, GOLD, 3.0)
	_disc(Vector2(0, 20), 4.0, GOLD.darkened(0.3), 2.0)
	_tf()


static func _helmet(a: Dictionary, crowned: bool) -> void :
	var h: Vector2 = a["head"]
	var r: float = a["head_r"]
	_tf(Vector2(0, sin(_t * 2.6) * 3.0))
	# capacete em cima da cabeça (a aba fica acima dos olhos)
	var brim: = - r * 0.55
	var dome: = PackedVector2Array()
	for k in 15:
		var ang: = PI + PI * k / 14.0
		dome.append(h + Vector2(cos(ang) * (r * 0.92), sin(ang) * (r * 0.85) + brim))
	_poly(dome, METAL, 4.0)
	_poly(PackedVector2Array([h + Vector2(-r - 6, brim - 2), h + Vector2(r + 6, brim - 2), h + Vector2(r + 2, brim + 8), h + Vector2(-r - 2, brim + 8)]), METAL.darkened(0.12), 3.0)
	if not _sil:
		_ci.draw_line(h + Vector2(-r * 0.4, brim - r * 0.55), h + Vector2(-r * 0.15, brim - r * 0.75), Color(1, 1, 1, 0.7), 4.0, true)
	var top: = brim - r * 0.85
	if crowned:
		_crown(h + Vector2(0, top - 8.0))
	else:
		var sway: = sin(_t * 3.0) * 6.0
		_poly(PackedVector2Array([h + Vector2(-4, top + 2), h + Vector2(4, top + 2), h + Vector2(14 + sway, top - 30), h + Vector2(-2 + sway, top - 24)]), Ui.RED, 3.0)
	_tf()


static func _armor(a: Dictionary) -> void :
	var ch: Rect2 = a["chest"]
	_tf(Vector2(0, sin(_t * 2.6) * 3.0))
	var p: = PackedVector2Array([ch.position + Vector2(4, 0), Vector2(ch.end.x - 4, ch.position.y), Vector2(ch.end.x - 8, ch.end.y - 10),
		Vector2(ch.get_center().x, ch.end.y), Vector2(ch.position.x + 8, ch.end.y - 10)])
	_poly(p, METAL, 4.0)
	if not _sil:
		var c: = ch.get_center()
		_ci.draw_line(Vector2(c.x, ch.position.y + 4), Vector2(c.x, ch.end.y - 4), METAL.darkened(0.25), 4.0)
		_ci.draw_circle(c + Vector2(0, -2), 9.0, INK)
		_ci.draw_circle(c + Vector2(0, -2), 6.5, Ui.RED)
		for sx: float in [-1.0, 1.0]:
			_ci.draw_circle(Vector2(c.x + sx * ch.size.x * 0.32, ch.position.y + 8), 3.0, INK)
	_tf()


static func _crown(c: Vector2) -> void :
	var pts: = PackedVector2Array([c + Vector2(-24, 12), c + Vector2(-24, -8), c + Vector2(-12, 2), c + Vector2(0, -16), c + Vector2(12, 2), c + Vector2(24, -8), c + Vector2(24, 12)])
	_poly(pts, GOLD, 3.5)
	if not _sil:
		_ci.draw_circle(c + Vector2(0, 4), 4.5, Ui.RED)
		_ci.draw_circle(c + Vector2(-14, 6), 3.0, Ui.BLUE)
		_ci.draw_circle(c + Vector2(14, 6), 3.0, Ui.GREEN)


static func _aura() -> void :
	_tf(Vector2(0, -6), _t * 0.4)
	for k in 12:
		var a0: = TAU * k / 12.0
		var a1: = a0 + 0.13
		_ci.draw_colored_polygon(PackedVector2Array([Vector2.ZERO, Vector2(cos(a0), sin(a0)) * 118.0, Vector2(cos(a1), sin(a1)) * 118.0]), Color(1.0, 0.85, 0.3, 0.22))
	_tf()
	var pulse: = 0.5 + 0.5 * sin(_t * 3.0)
	_ci.draw_circle(Vector2(0, -6), 92.0, Color(1.0, 0.9, 0.4, 0.12 + 0.08 * pulse))
	for k in 6:
		var a: = _t * 0.9 + TAU * k / 6.0
		var p: = Vector2(cos(a) * 86.0, sin(a) * 40.0 - 10.0)
		_ci.draw_circle(p, 4.0 + 2.0 * pulse, Color(1, 1, 0.8, 0.8))


# ---------------------------------------------------------------- cenário atrás do menu

static func draw_scene(ci: CanvasItem, game_id: String, r: Rect2, t: float, accent: Color) -> void :
	ci.draw_set_transform_matrix(Transform2D.IDENTITY)
	match game_id:
		"sobrevivente":
			_scene_horta(ci, r, t)
		"pesca":
			_scene_lago(ci, r, t, accent)
		_:
			_scene_feira(ci, r, t, accent, _game_color(game_id))


static func _grad(ci: CanvasItem, r: Rect2, top: Color, bot: Color) -> void :
	ci.draw_polygon(PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]),
		PackedColorArray([top, top, bot, bot]))


static func _hills(ci: CanvasItem, r: Rect2, y: float, amp: float, freq: float, ph: float, col: Color) -> void :
	var pts: = PackedVector2Array()
	var n: = 40
	for k in n + 1:
		var x: = r.position.x + r.size.x * k / n
		pts.append(Vector2(x, y + sin(x * freq + ph) * amp + sin(x * freq * 2.3 + ph * 1.7) * amp * 0.35))
	pts.append(r.end)
	pts.append(Vector2(r.position.x, r.end.y))
	ci.draw_colored_polygon(pts, col)


static func _scene_horta(ci: CanvasItem, r: Rect2, t: float) -> void :
	var H: = r.size.y
	_grad(ci, Rect2(r.position, Vector2(r.size.x, H * 0.7)), Color(0.22, 0.16, 0.42), Color(0.98, 0.55, 0.3))
	var rr: = RandomNumberGenerator.new()
	rr.seed = 9
	for k in 40:
		var p: = r.position + Vector2(rr.randf() * r.size.x, rr.randf() * H * 0.35)
		var tw: = 0.5 + 0.5 * sin(t * 2.0 + k)
		ci.draw_circle(p, 1.5 + rr.randf() * 1.5, Color(1, 1, 0.9, 0.35 + 0.5 * tw))
	var moon: = r.position + Vector2(r.size.x * 0.82, H * 0.2)
	ci.draw_circle(moon, 70.0, Color(1, 0.95, 0.75, 0.12))
	ci.draw_circle(moon, 46.0, Color(1, 0.96, 0.8))
	ci.draw_circle(moon + Vector2(-14, -8), 8.0, Color(0.92, 0.86, 0.66))
	ci.draw_circle(moon + Vector2(12, 12), 6.0, Color(0.92, 0.86, 0.66))
	_hills(ci, r, r.position.y + H * 0.52, 20.0, 0.006, 0.0, Color(0.28, 0.24, 0.4))
	_hills(ci, r, r.position.y + H * 0.6, 16.0, 0.009, 2.0, Color(0.22, 0.36, 0.2))
	# fileiras de milho balançando
	var y0: = r.position.y + H * 0.62
	var x: = r.position.x - 10.0
	var i: = 0
	while x < r.end.x + 20.0:
		var sw: = sin(t * 1.6 + i * 0.7) * 4.0
		var hgt: = 70.0 + (i % 3) * 12.0
		ci.draw_line(Vector2(x, y0 + 40), Vector2(x + sw, y0 + 40 - hgt), Color(0.18, 0.3, 0.12), 6.0, true)
		ci.draw_colored_polygon(PackedVector2Array([Vector2(x + sw * 0.5, y0 + 10), Vector2(x + 22 + sw, y0 - 10), Vector2(x + sw * 0.5, y0)]), Color(0.2, 0.36, 0.14))
		ci.draw_colored_polygon(PackedVector2Array([Vector2(x + sw * 0.7, y0 - 14), Vector2(x - 20 + sw, y0 - 30), Vector2(x + sw * 0.7, y0 - 24)]), Color(0.2, 0.36, 0.14))
		ci.draw_circle(Vector2(x + sw, y0 + 40 - hgt), 5.0, Color(0.95, 0.8, 0.3))
		x += 34.0
		i += 1
	ci.draw_rect(Rect2(r.position.x, y0 + 36, r.size.x, r.end.y - y0 - 36), Color(0.3, 0.2, 0.12))
	ci.draw_rect(Rect2(r.position.x, y0 + 36, r.size.x, 10), Color(0.38, 0.27, 0.15))
	# cerca
	var fy: = y0 + 52.0
	ci.draw_line(Vector2(r.position.x, fy), Vector2(r.end.x, fy), INK, 9.0)
	ci.draw_line(Vector2(r.position.x, fy), Vector2(r.end.x, fy), Color(0.62, 0.44, 0.26), 5.0)
	var fx: = r.position.x + 20.0
	while fx < r.end.x:
		ci.draw_rect(Rect2(fx - 7, fy - 28, 14, 46), INK)
		ci.draw_rect(Rect2(fx - 4, fy - 25, 8, 40), Color(0.7, 0.5, 0.3))
		fx += 96.0
	# abóboras com brilho
	for k in 5:
		var pc: = Vector2(r.position.x + r.size.x * (0.08 + k * 0.21), r.end.y - 34.0 - (k % 2) * 12.0)
		var gl: = 0.5 + 0.5 * sin(t * 3.0 + k)
		ci.draw_circle(pc, 40.0, Color(1.0, 0.6, 0.15, 0.1 + 0.08 * gl))
		ci.draw_colored_polygon(_ellp(pc, 26, 20), INK)
		ci.draw_colored_polygon(_ellp(pc, 23, 17), Color(0.96, 0.5, 0.1))
		ci.draw_line(pc + Vector2(-8, -16), pc + Vector2(-8, 16), Color(0.8, 0.38, 0.06), 3.0)
		ci.draw_line(pc + Vector2(8, -16), pc + Vector2(8, 16), Color(0.8, 0.38, 0.06), 3.0)
		ci.draw_rect(Rect2(pc + Vector2(-3, -26), Vector2(6, 9)), Color(0.35, 0.55, 0.2))


# fundo IA cobrindo o retângulo (corta as sobras, sem distorcer)
# sprites IA reduzidos precisam de mipmaps no nó que desenha
static func _mip(ci: CanvasItem) -> void:
	if ci.texture_filter != CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS:
		ci.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS


static func _cover(ci: CanvasItem, tex: Texture2D, r: Rect2) -> void :
	_mip(ci)
	var ts: = tex.get_size()
	var k: = maxf(r.size.x / ts.x, r.size.y / ts.y)
	var src: = Rect2(Vector2.ZERO, r.size / k)
	src.position = (ts - src.size) * Vector2(0.5, 1.0)
	ci.draw_texture_rect_region(tex, r, src)


static func _scene_lago(ci: CanvasItem, r: Rect2, t: float, accent: Color) -> void :
	var H: = r.size.y
	var bg: = SPR.tex("geral", "cena_lago")
	if bg != null:
		_cover(ci, bg, r)
		for k in 10:
			var y: = r.position.y + H * (0.62 + (k % 5) * 0.07)
			var x: = fposmod(k * 173.0 + t * 20.0, r.size.x + 200.0) + r.position.x - 100.0
			ci.draw_line(Vector2(x, y), Vector2(x + 40, y), Color(1, 1, 1, 0.25), 3.0, true)
		return
	_grad(ci, Rect2(r.position, Vector2(r.size.x, H * 0.6)), Color(0.45, 0.75, 0.98), Color(0.85, 0.95, 1.0))
	_clouds(ci, r, t)
	_hills(ci, r, r.position.y + H * 0.48, 18.0, 0.007, 1.0, Color(0.42, 0.68, 0.36))
	var wy: = r.position.y + H * 0.58
	_grad(ci, Rect2(Vector2(r.position.x, wy), Vector2(r.size.x, r.end.y - wy)), Color(0.25, 0.6, 0.8), Color(0.12, 0.35, 0.6))
	for k in 18:
		var y: = wy + 20.0 + (k % 6) * 40.0
		var x: = fposmod(k * 173.0 + t * 20.0, r.size.x + 200.0) + r.position.x - 100.0
		ci.draw_line(Vector2(x, y), Vector2(x + 50, y), Color(1, 1, 1, 0.3), 3.0, true)
	for k in 9:
		var x2: = r.position.x + 30.0 + k * 22.0
		var sw: = sin(t * 1.5 + k) * 4.0
		ci.draw_line(Vector2(x2, r.end.y), Vector2(x2 + sw, r.end.y - 80.0 - (k % 3) * 20.0), Color(0.3, 0.5, 0.2), 5.0, true)


static func _clouds(ci: CanvasItem, r: Rect2, t: float) -> void :
	for i in 5:
		var cx: = fposmod(i * 300.0 + t * (10.0 + i * 3.0), r.size.x + 300.0) + r.position.x - 150.0
		var cy: = r.position.y + 70.0 + (i % 3) * 60.0
		for b in 4:
			ci.draw_circle(Vector2(cx + b * 34.0 - 51.0, cy - (12.0 if b == 1 or b == 2 else 0.0)), 30.0 + (8.0 if b == 1 else 0.0), Color(1, 1, 1, 0.85))


static func _scene_feira(ci: CanvasItem, r: Rect2, t: float, accent: Color, tcol: Color) -> void :
	var H: = r.size.y
	var bg: = SPR.tex("geral", "cena_feira")
	if bg != null:
		_cover(ci, bg, r)
		return
	_grad(ci, Rect2(r.position, Vector2(r.size.x, H * 0.66)), Color(0.42, 0.7, 0.98), Color(0.95, 0.9, 0.78))
	_clouds(ci, r, t)
	_hills(ci, r, r.position.y + H * 0.5, 22.0, 0.006, 0.5, Color(0.5, 0.72, 0.4))
	# barracas ao fundo
	var cols: = [tcol, Ui.RED, accent, Ui.BLUE, Ui.GOLD]
	var by: = r.position.y + H * 0.6
	var x: = r.position.x + 40.0
	var i: = 0
	while x < r.end.x:
		var w: = 120.0
		var c: Color = cols[i % cols.size()]
		ci.draw_rect(Rect2(x, by - 60, w, 70), Color(0.95, 0.9, 0.8))
		ci.draw_rect(Rect2(x, by - 60, w, 70), INK, false, 3.0)
		var roof: = PackedVector2Array([Vector2(x - 12, by - 56), Vector2(x + w * 0.5, by - 110), Vector2(x + w + 12, by - 56)])
		ci.draw_colored_polygon(roof, c)
		roof.append(roof[0])
		ci.draw_polyline(roof, INK, 3.0, true)
		ci.draw_line(Vector2(x + w * 0.5, by - 110), Vector2(x + w * 0.5, by - 132), INK, 3.0)
		var fl: = sin(t * 4.0 + i) * 4.0
		ci.draw_colored_polygon(PackedVector2Array([Vector2(x + w * 0.5, by - 132), Vector2(x + w * 0.5 + 22, by - 126 + fl), Vector2(x + w * 0.5, by - 120)]), c.lightened(0.2))
		x += w + 90.0
		i += 1
	ci.draw_rect(Rect2(r.position.x, by + 10, r.size.x, r.end.y - by - 10), Color(0.42, 0.66, 0.3))
	ci.draw_rect(Rect2(r.position.x, by + 10, r.size.x, 8), Color(0.36, 0.58, 0.26))
	# varal de bandeirinhas
	var n: = int(r.size.x / 46.0) + 1
	for k in n:
		var x0: = r.position.x + k * 46.0
		var sway: = sin(t * 2.0 + k * 0.6) * 3.0
		var y: = r.position.y + H * 0.14 + 18.0 * sin(PI * (x0 - r.position.x) / r.size.x)
		ci.draw_colored_polygon(PackedVector2Array([Vector2(x0, y), Vector2(x0 + 34, y), Vector2(x0 + 17 + sway, y + 26)]), cols[k % cols.size()])


# ---------------------------------------------------------------- baú e carta

const CHEST_COLOR: = {"comum": Color(0.72, 0.5, 0.28), "raro": Color(0.3, 0.58, 0.95), "epico": Color(0.66, 0.3, 0.88)}


# Baú no centro c, largura ~s. open_k: 0 fechado .. 1 tampa aberta (com luz).
static func draw_chest(ci: CanvasItem, c: Vector2, s: float, tier: String, open_k: float, t: float) -> void :
	var k: = s / 200.0
	var col: Color = CHEST_COLOR.get(tier, CHEST_COLOR["comum"])
	var band: = GOLD if tier != "comum" else METAL
	ci.draw_set_transform(c, 0.0, Vector2(k, k))
	if open_k > 0.05:
		var g: = clampf(open_k, 0.0, 1.0)
		for i in 14:
			var a0: = - PI * 0.5 + (i - 6.5) * 0.16 + sin(t * 1.5 + i) * 0.03
			var a1: = a0 + 0.08
			var len: = 260.0 * g
			ci.draw_colored_polygon(PackedVector2Array([Vector2(0, -20), Vector2(cos(a0), sin(a0)) * len + Vector2(0, -20), Vector2(cos(a1), sin(a1)) * len + Vector2(0, -20)]),
				Color(1.0, 0.92, 0.5, 0.35 * g))
		ci.draw_circle(Vector2(0, -24), 70.0 * g, Color(1, 0.95, 0.6, 0.45 * g))
	ci.draw_colored_polygon(_ellp(Vector2(0, 74), 96, 16), Color(0, 0, 0, 0.25))
	var sp: = SPR.tex("geral", "bau_%s%s" % [tier if CHEST_COLOR.has(tier) else "comum", "_aberto" if open_k >= 0.5 else ""])
	if sp != null:
		_mip(ci)
		# sprite IA: fechado / aberto (a luz e os brilhos continuam por código)
		var sz: = sp.get_size()
		var w: = 196.0
		var h: = w * sz.y / sz.x
		var shake: = sin(t * 30.0) * 2.0 * clampf(open_k * 4.0, 0.0, 1.0) * (1.0 if open_k < 0.5 else 0.0)
		ci.draw_texture_rect(sp, Rect2(-w * 0.5 + shake, 76.0 - h, w, h), false)
		if tier == "epico":
			_chest_sparks(ci, t)
		ci.draw_set_transform_matrix(Transform2D.IDENTITY)
		return
	# corpo
	var body: = PackedVector2Array([Vector2(-86, -14), Vector2(86, -14), Vector2(80, 70), Vector2(-80, 70)])
	ci.draw_colored_polygon(body, col)
	ci.draw_rect(Rect2(-86, 18, 172, 14), col.darkened(0.15))
	body.append(body[0])
	ci.draw_polyline(body, INK, 6.0, true)
	for sx: float in [-1.0, 1.0]:
		ci.draw_rect(Rect2(sx * 58 - 9, -14, 18, 84), band)
		ci.draw_rect(Rect2(sx * 58 - 9, -14, 18, 84), INK, false, 4.0)
	# tampa: fechada = cúpula; abrindo = cúpula achata e vira o lado de dentro em pé
	var ok_: = clampf(open_k, 0.0, 1.0)
	if ok_ < 0.5:
		var sy: = 1.0 - ok_ * 2.0
		var lid: = PackedVector2Array()
		for i in 13:
			var a: = PI + PI * i / 12.0
			lid.append(Vector2(cos(a) * 88.0, -14.0 + sin(a) * 46.0 * sy))
		ci.draw_colored_polygon(lid, col.lightened(0.08))
		lid.append(lid[0])
		ci.draw_polyline(lid, INK, 6.0, true)
		if sy > 0.3:
			ci.draw_rect(Rect2(-9, -14 - 46.0 * sy, 18, 46.0 * sy), band)
	else:
		var hh: = (ok_ - 0.5) * 2.0 * 46.0
		var inside: = PackedVector2Array([Vector2(-88, -14), Vector2(88, -14), Vector2(70, -14 - hh), Vector2(-70, -14 - hh)])
		ci.draw_colored_polygon(inside, col.darkened(0.35))
		inside.append(inside[0])
		ci.draw_polyline(inside, INK, 6.0, true)
		ci.draw_rect(Rect2(-86, -22, 172, 12), Color(1, 0.95, 0.6, 0.8))
	if open_k < 0.3:
		ci.draw_rect(Rect2(-16, -26, 32, 36), INK)
		ci.draw_rect(Rect2(-12, -22, 24, 28), band.lightened(0.2))
		ci.draw_circle(Vector2(0, -10), 5.0, INK)
	if tier == "epico":
		_chest_sparks(ci, t)
	ci.draw_set_transform_matrix(Transform2D.IDENTITY)


static func _chest_sparks(ci: CanvasItem, t: float) -> void :
	for i in 3:
		var ph: = t * 3.0 + i * 2.1
		var sp: = Vector2(cos(ph) * 100.0, -30.0 + sin(ph * 1.3) * 50.0)
		var a2: = 0.5 + 0.5 * sin(ph * 2.0)
		ci.draw_line(sp - Vector2(10 * a2, 0), sp + Vector2(10 * a2, 0), Color(1, 1, 0.9, a2), 3.0)
		ci.draw_line(sp - Vector2(0, 10 * a2), sp + Vector2(0, 10 * a2), Color(1, 1, 0.9, a2), 3.0)


# Carta: moldura na cor da raridade, herói desenhado e "+n" embaixo.
# hero_id "" = carta de fichas (n fichas), desenhada com a cor col.
static func draw_card(ci: CanvasItem, r: Rect2, game_id: String, hero_id: String, n: int, t: float, rarity: = "comum", col: = GOLD) -> void :
	var rc: Color = P.RARITY_COLOR.get(rarity, P.RARITY_COLOR["comum"]) if hero_id != "" else col.darkened(0.1)
	var sb: = StyleBoxFlat.new()
	sb.bg_color = rc
	sb.border_color = INK
	sb.set_border_width_all(5)
	sb.set_corner_radius_all(16)
	sb.anti_aliasing = true
	ci.draw_style_box(sb, r)
	var inner: = Rect2(r.position + Vector2(10, 10), Vector2(r.size.x - 20, r.size.y * 0.68))
	var sb2: = StyleBoxFlat.new()
	sb2.bg_color = Color(1.0, 0.97, 0.88)
	sb2.set_corner_radius_all(10)
	ci.draw_style_box(sb2, inner)
	if hero_id != "":
		draw_hero(ci, game_id, hero_id, 1, inner.grow(-4), t)
	else:
		var cc: = inner.get_center()
		var rad: = minf(inner.size.x, inner.size.y) * 0.32
		ci.draw_circle(cc + Vector2(0, rad * 0.08), rad * 1.04, INK)
		ci.draw_circle(cc, rad, col)
		ci.draw_circle(cc, rad * 0.68, col.lightened(0.35))
		var pts: = PackedVector2Array()
		for i in 10:
			var a: = - PI / 2.0 + i * PI / 5.0
			pts.append(cc + Vector2(cos(a), sin(a)) * (rad * 0.5 if i % 2 == 0 else rad * 0.22))
		ci.draw_colored_polygon(pts, col.darkened(0.25))
	var f: = L.font(800)
	var txt: = "+%d" % n
	var fs: = int(clampf(r.size.y * 0.17, 16.0, 40.0))
	var w: = f.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var p: = Vector2(r.get_center().x - w * 0.5, r.end.y - r.size.y * 0.1)
	ci.draw_string_outline(f, p, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 8, INK)
	ci.draw_string(f, p, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, WHITE)
