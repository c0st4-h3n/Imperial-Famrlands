extends RefCounted

# Desenho dos 7 heróis da Expedição (Fase 6). Cada um muda nos níveis
# 3, 5, 7 e 10 (estágios 1..4 de prog.look_stage):
#   3 = peça de roupa da classe, 5 = elmo/chapéu e arma que brilha,
#   7 = armadura com detalhes dourados, 10 = coroa, aura e brilhos.
# Coordenadas numa caixa de 200x200 com centro no meio do retângulo.

const P = preload("res://scripts/minigames/prog.gd")
const SPR = preload("res://scripts/minigames/sprites.gd")
const INK: = Color(0.2, 0.1, 0.07)
const GOLD: = Color(0.98, 0.74, 0.12)
const WHITE: = Color(1, 1, 1)

static var _ci: CanvasItem
static var _o: = Vector2.ZERO
static var _s: = 1.0
static var _t: = 0.0


static func _p(v: Vector2) -> Vector2:
	return _o + v * _s


static func _disc(c: Vector2, r: float, col: Color, line: = 3.0) -> void:
	if line > 0.0:
		_ci.draw_circle(_p(c), r * _s + line, INK)
	_ci.draw_circle(_p(c), r * _s, col)


static func _ellp(c: Vector2, rx: float, ry: float, rot: = 0.0) -> PackedVector2Array:
	var pts: = PackedVector2Array()
	for k in 24:
		var a: = TAU * k / 24.0
		pts.append(_p(c + Vector2(cos(a) * rx, sin(a) * ry).rotated(rot)))
	return pts


static func _ell(c: Vector2, rx: float, ry: float, col: Color, line: = 3.0, rot: = 0.0) -> void:
	if line > 0.0:
		_ci.draw_colored_polygon(_ellp(c, rx + line / _s, ry + line / _s, rot), INK)
	_ci.draw_colored_polygon(_ellp(c, rx, ry, rot), col)


static func _poly(pts: Array, col: Color, line: = 3.0) -> void:
	var pp: = PackedVector2Array()
	for v: Vector2 in pts:
		pp.append(_p(v))
	_ci.draw_colored_polygon(pp, col)
	if line > 0.0:
		pp.append(pp[0])
		_ci.draw_polyline(pp, INK, line, true)


static func _line(a: Vector2, b: Vector2, col: Color, w: float, outline: = 2.5) -> void:
	if outline > 0.0:
		_ci.draw_line(_p(a), _p(b), INK, w * _s + outline * 2.0, true)
	_ci.draw_line(_p(a), _p(b), col, w * _s, true)


static func _eyes(c: Vector2, gap: float, r: float) -> void:
	var blink: = fmod(_t + gap * 0.1, 3.7) < 0.12
	for sx: float in [-1.0, 1.0]:
		var e: = c + Vector2(sx * gap, 0)
		if blink:
			_ci.draw_line(_p(e - Vector2(r, 0)), _p(e + Vector2(r, 0)), INK, 2.5, true)
		else:
			_ci.draw_circle(_p(e), r * _s + 2.0, INK)
			_ci.draw_circle(_p(e), r * _s, WHITE)
			_ci.draw_circle(_p(e + Vector2(r * 0.15, r * 0.1)), r * 0.55 * _s, INK)
			_ci.draw_circle(_p(e + Vector2(-r * 0.1, -r * 0.25)), r * 0.2 * _s, WHITE)


static func _crown(c: Vector2, s: float) -> void:
	_poly([c + Vector2(-s, s * 0.5), c + Vector2(-s, -s * 0.4), c + Vector2(-s * 0.5, s * 0.05), c + Vector2(0, -s * 0.6),
		c + Vector2(s * 0.5, s * 0.05), c + Vector2(s, -s * 0.4), c + Vector2(s, s * 0.5)], GOLD)
	_ci.draw_circle(_p(c + Vector2(0, s * 0.15)), s * 0.18 * _s, Color(0.9, 0.2, 0.25))


static func _aura(col: Color) -> void:
	for k in 3:
		var rr: = 92.0 + k * 6.0 + sin(_t * 2.0 + k) * 3.0
		_ci.draw_arc(_p(Vector2(0, 10)), rr * _s, 0.0, TAU, 40, Color(col, 0.22 - k * 0.06), 6.0 * _s, true)
	for k2 in 6:
		var a: = _t * 0.8 + k2 * TAU / 6.0
		var sp: = Vector2(0, 10) + Vector2.from_angle(a) * (84.0 + 6.0 * sin(_t * 3.0 + k2))
		var sz: = 4.0 + 2.0 * sin(_t * 5.0 + k2)
		_ci.draw_line(_p(sp - Vector2(sz, 0)), _p(sp + Vector2(sz, 0)), Color(1, 1, 0.8, 0.9), 2.0)
		_ci.draw_line(_p(sp - Vector2(0, sz)), _p(sp + Vector2(0, sz)), Color(1, 1, 0.8, 0.9), 2.0)


static func _shadow() -> void:
	_ci.draw_colored_polygon(_ellp(Vector2(0, 90), 56, 11), Color(0, 0, 0, 0.22))


static func _sparkle(c: Vector2, sz: float) -> void:
	var k: = 0.6 + 0.4 * sin(_t * 6.0 + c.x)
	_ci.draw_line(_p(c - Vector2(sz * k, 0)), _p(c + Vector2(sz * k, 0)), Color(1, 1, 0.85), 2.5)
	_ci.draw_line(_p(c - Vector2(0, sz * k)), _p(c + Vector2(0, sz * k)), Color(1, 1, 0.85), 2.5)


# ---------------------------------------------------------------- entrada

static func draw(ci: CanvasItem, hid: String, level: int, rect: Rect2, t: float) -> void:
	var sp: = SPR.tex("expedicao", "h_%s_%d" % [hid, P.look_stage(level)])
	if sp != null:
		SPR.hero_box(ci, sp, rect, t)
		return
	_ci = ci
	_t = t
	_s = minf(rect.size.x, rect.size.y) / 200.0
	if _s <= 0.0:
		return
	var bob: = sin(t * 2.6) * 3.0
	_o = rect.get_center() + Vector2(0, bob * _s)
	var st: = P.look_stage(level)
	if st >= 4:
		_aura({"galinha_paladina": GOLD, "vaca_guardia": Color(0.6, 0.8, 1.0), "porco_barbaro": Color(1.0, 0.4, 0.3),
			"ovelha_curandeira": Color(0.6, 1.0, 0.6), "raposa_ladina": Color(1.0, 0.6, 0.2), "coruja_maga": Color(0.75, 0.5, 1.0),
			"bode_cacador": Color(0.5, 0.9, 0.4)}.get(hid, GOLD))
	_o = rect.get_center()
	_shadow()
	_o = rect.get_center() + Vector2(0, bob * _s)
	match hid:
		"vaca_guardia": _vaca(st)
		"porco_barbaro": _porco(st)
		"ovelha_curandeira": _ovelha(st)
		"raposa_ladina": _raposa(st)
		"coruja_maga": _coruja(st)
		"bode_cacador": _bode(st)
		_: _galinha(st)


# ---------------------------------------------------------------- Galinha Paladina

static func _galinha(st: int) -> void:
	var body: = Color(1.0, 0.98, 0.93)
	# rabo de penas
	for k in 3:
		_ell(Vector2(48 + k * 6, -2 - k * 14), 12, 20, body, 3.0, 0.5 + k * 0.25)
	_ell(Vector2(0, 30), 50, 52, body)
	# pés
	for sx: float in [-1.0, 1.0]:
		_line(Vector2(sx * 18, 76), Vector2(sx * 22, 92), Color(1.0, 0.62, 0.15), 6.0)
	# tabardo azul com cruz (nível 3)
	if st >= 1:
		_poly([Vector2(-26, -4), Vector2(30, -4), Vector2(40, 72), Vector2(-36, 72)], Color(0.25, 0.4, 0.85))
		_line(Vector2(-34, 64), Vector2(38, 64), GOLD, 4.0, 0.0)
		_line(Vector2(6, 14), Vector2(6, 44), GOLD, 5.0, 0.0)
		_line(Vector2(-6, 24), Vector2(18, 24), GOLD, 5.0, 0.0)
	# ombreiras douradas (nível 7)
	if st >= 3:
		for sx2: float in [-1.0, 1.0]:
			_ell(Vector2(sx2 * 40, 6), 16, 11, GOLD)
	# cabeça
	_disc(Vector2(-4, -36), 32, body)
	for k2 in 3:
		_disc(Vector2(-18 + k2 * 12, -70 - (k2 % 2) * 5), 8, Color(0.92, 0.15, 0.15), 2.5)
	_eyes(Vector2(-12, -40), 10, 7)
	_poly([Vector2(-30, -32), Vector2(-54, -26), Vector2(-30, -20)], Color(1.0, 0.65, 0.12))
	_ell(Vector2(-30, -12), 5, 9, Color(0.9, 0.15, 0.15), 2.0)
	# elmo prateado com pluma (nível 5)
	if st >= 2:
		_poly([Vector2(-36, -48), Vector2(-30, -72), Vector2(20, -72), Vector2(28, -48), Vector2(20, -44), Vector2(-28, -44)], Color(0.78, 0.8, 0.86))
		_line(Vector2(-30, -52), Vector2(24, -52), Color(0.5, 0.52, 0.6), 3.0, 0.0)
		_ell(Vector2(8, -86), 8, 16, Color(0.9, 0.2, 0.25), 2.5, 0.4)
	if st >= 4:
		_crown(Vector2(-4, -84 if st >= 2 else -78), 16)
	# escudo (frente) e espada
	var sh: = Color(0.95, 0.95, 0.98)
	_poly([Vector2(-62, 6), Vector2(-26, 6), Vector2(-26, 40), Vector2(-44, 62), Vector2(-62, 40)], sh, 3.5)
	if st >= 3:
		_line(Vector2(-60, 8), Vector2(-28, 8), GOLD, 4.0, 0.0)
	_line(Vector2(-44, 14), Vector2(-44, 50), Color(0.9, 0.2, 0.25), 6.0, 0.0)
	_line(Vector2(-56, 28), Vector2(-32, 28), Color(0.9, 0.2, 0.25), 6.0, 0.0)
	var blade: = Color(0.85, 0.88, 0.95) if st < 2 else Color(1.0, 0.95, 0.6)
	_line(Vector2(52, 40), Vector2(70, -26), blade, 7.0)
	_line(Vector2(44, 34), Vector2(62, 42), GOLD, 5.0)
	if st >= 2:
		_sparkle(Vector2(70, -30), 9.0)


# ---------------------------------------------------------------- Vaca Guardiã

static func _vaca(st: int) -> void:
	var body: = Color(0.98, 0.97, 0.95)
	_ell(Vector2(4, 30), 56, 54, body)
	_ell(Vector2(26, 16), 14, 18, INK, 0.0)
	_ell(Vector2(-20, 52), 12, 9, INK, 0.0)
	for sx: float in [-1.0, 1.0]:
		_ell(Vector2(sx * 24, 84), 12, 8, Color(0.3, 0.25, 0.22))
	if st >= 3:
		_poly([Vector2(-40, 0), Vector2(46, 0), Vector2(40, 56), Vector2(-34, 56)], Color(0.72, 0.75, 0.82))
		_line(Vector2(-38, 4), Vector2(44, 4), GOLD, 4.0, 0.0)
		_disc(Vector2(4, 28), 8, GOLD, 2.0)
	# cabeça
	_ell(Vector2(-6, -38), 36, 32, body)
	_ell(Vector2(14, -50), 10, 9, INK, 0.0)
	for sx2: float in [-1.0, 1.0]:
		_ell(Vector2(-6 + sx2 * 40, -48), 12, 6, body, 2.5, sx2 * 0.4)
	var horn: = Color(0.95, 0.9, 0.75) if st < 4 else GOLD
	_poly([Vector2(-28, -62), Vector2(-40, -88), Vector2(-20, -66)], horn, 2.5)
	_poly([Vector2(16, -62), Vector2(28, -88), Vector2(8, -66)], horn, 2.5)
	_eyes(Vector2(-6, -44), 12, 7)
	_ell(Vector2(-6, -18), 22, 13, Color(1.0, 0.7, 0.74))
	_ci.draw_circle(_p(Vector2(-13, -18)), 3.0 * _s, INK)
	_ci.draw_circle(_p(Vector2(1, -18)), 3.0 * _s, INK)
	# sino no pescoço (nível 3)
	if st >= 1:
		_line(Vector2(-30, -6), Vector2(22, -6), Color(0.6, 0.3, 0.2), 6.0)
		_poly([Vector2(-10, -4), Vector2(0, -4), Vector2(6, 14), Vector2(-16, 14)], GOLD, 2.5)
	# elmo com chifres (nível 5)
	if st >= 2:
		_poly([Vector2(-36, -58), Vector2(-28, -76), Vector2(16, -76), Vector2(24, -58)], Color(0.62, 0.64, 0.72))
		_line(Vector2(-6, -76), Vector2(-6, -58), Color(0.45, 0.47, 0.55), 4.0, 0.0)
	if st >= 4:
		_crown(Vector2(-6, -88), 15)
	# escudo-torre na frente
	var sc: = Color(0.35, 0.5, 0.85)
	_poly([Vector2(-74, -6), Vector2(-30, -10), Vector2(-28, 70), Vector2(-52, 82), Vector2(-76, 66)], sc, 3.5)
	_disc(Vector2(-52, 30), 10, GOLD if st >= 2 else Color(0.85, 0.85, 0.9), 2.5)
	if st >= 3:
		_line(Vector2(-72, -4), Vector2(-32, -8), GOLD, 4.0, 0.0)


# ---------------------------------------------------------------- Porco Bárbaro

static func _porco(st: int) -> void:
	var pink: = Color(1.0, 0.7, 0.74)
	_ell(Vector2(0, 30), 54, 52, pink)
	for sx: float in [-1.0, 1.0]:
		_ell(Vector2(sx * 24, 84), 12, 8, Color(0.85, 0.5, 0.55))
	# tanga de pele e cinto
	_poly([Vector2(-44, 44), Vector2(44, 44), Vector2(38, 70), Vector2(18, 62), Vector2(0, 74), Vector2(-20, 62), Vector2(-38, 70)], Color(0.62, 0.45, 0.28))
	_line(Vector2(-46, 44), Vector2(46, 44), Color(0.4, 0.26, 0.15), 7.0)
	_disc(Vector2(0, 44), 7, GOLD if st >= 3 else Color(0.7, 0.7, 0.72), 2.0)
	# ombreira de pele com osso (nível 7)
	if st >= 3:
		_ell(Vector2(38, 2), 22, 14, Color(0.55, 0.4, 0.28))
		_line(Vector2(24, -6), Vector2(54, 6), Color(0.98, 0.96, 0.88), 5.0)
	# cabeça
	_disc(Vector2(-4, -34), 34, pink)
	for sx2: float in [-1.0, 1.0]:
		_poly([Vector2(-4 + sx2 * 14, -60), Vector2(-4 + sx2 * 36, -74), Vector2(-4 + sx2 * 32, -48)], pink.darkened(0.12), 2.5)
	_eyes(Vector2(-6, -42), 12, 6.5)
	# sobrancelha brava
	_line(Vector2(-24, -54), Vector2(-10, -50), INK, 3.5, 0.0)
	_line(Vector2(12, -54), Vector2(-2, -50), INK, 3.5, 0.0)
	_ell(Vector2(-6, -20), 16, 11, Color(0.98, 0.55, 0.62))
	_ci.draw_circle(_p(Vector2(-11, -20)), 3.0 * _s, INK)
	_ci.draw_circle(_p(Vector2(-1, -20)), 3.0 * _s, INK)
	# pintura de guerra (nível 3)
	if st >= 1:
		for k in 2:
			_line(Vector2(-34, -36 + k * 7), Vector2(-24, -34 + k * 7), Color(0.2, 0.45, 0.85), 3.0, 0.0)
			_line(Vector2(14, -36 + k * 7), Vector2(24, -34 + k * 7), Color(0.2, 0.45, 0.85), 3.0, 0.0)
	# elmo viking (nível 5)
	if st >= 2:
		_poly([Vector2(-36, -54), Vector2(-26, -76), Vector2(18, -76), Vector2(28, -54)], Color(0.62, 0.6, 0.6))
		_poly([Vector2(-34, -62), Vector2(-54, -82), Vector2(-46, -58)], Color(0.98, 0.95, 0.85), 2.5)
		_poly([Vector2(26, -62), Vector2(46, -82), Vector2(38, -58)], Color(0.98, 0.95, 0.85), 2.5)
	if st >= 4:
		_crown(Vector2(-4, -88), 15)
	# machado de sabugo
	_line(Vector2(56, 60), Vector2(66, -40), Color(0.62, 0.42, 0.22), 8.0)
	var head: = Color(1.0, 0.86, 0.3) if st < 4 else GOLD.lightened(0.2)
	_poly([Vector2(62, -40), Vector2(90, -56), Vector2(96, -24), Vector2(64, -14)], head, 3.0)
	for k2 in 3:
		_ci.draw_circle(_p(Vector2(78 + (k2 % 2) * 6, -44 + k2 * 10)), 3.0 * _s, Color(0.85, 0.65, 0.1))
	if st >= 2:
		_sparkle(Vector2(96, -58), 8.0)


# ---------------------------------------------------------------- Ovelha Curandeira

static func _ovelha(st: int) -> void:
	var wool: = Color(0.99, 0.98, 0.95)
	for k in 10:
		var a: = k * TAU / 10.0
		_disc(Vector2(0, 30) + Vector2.from_angle(a) * 40, 20, wool, 2.5)
	_ell(Vector2(0, 30), 44, 42, wool, 0.0)
	for sx: float in [-1.0, 1.0]:
		_ell(Vector2(sx * 22, 84), 9, 8, Color(0.25, 0.2, 0.22))
	# guirlanda de flores (nível 7)
	if st >= 3:
		for k2 in 7:
			var fp: = Vector2(-36 + k2 * 12, 2 + absf(k2 - 3) * 2.0)
			_disc(fp, 5, [Color(1.0, 0.5, 0.6), Color(1.0, 0.85, 0.3), Color(0.6, 0.7, 1.0)][k2 % 3], 1.5)
	# cabeça escura com topete de lã
	_ell(Vector2(-4, -34), 26, 30, Color(0.3, 0.25, 0.28))
	for sx2: float in [-1.0, 1.0]:
		_ell(Vector2(-4 + sx2 * 30, -38), 12, 6, Color(0.3, 0.25, 0.28), 2.5, sx2 * 0.5)
	_eyes(Vector2(-4, -36), 10, 6.5)
	_ci.draw_arc(_p(Vector2(-4, -18)), 8.0 * _s, 0.3, PI - 0.3, 8, Color(1, 0.8, 0.85), 3.0)
	# capuz branco com cruz (nível 3)
	if st >= 1:
		_poly([Vector2(-32, -48), Vector2(-24, -72), Vector2(16, -72), Vector2(24, -48), Vector2(12, -58), Vector2(-20, -58)], WHITE)
		_line(Vector2(-4, -70), Vector2(-4, -60), Color(0.9, 0.2, 0.2), 4.0, 0.0)
		_line(Vector2(-9, -65), Vector2(1, -65), Color(0.9, 0.2, 0.2), 4.0, 0.0)
	else:
		for k3 in 4:
			_disc(Vector2(-16 + k3 * 8, -62 - (k3 % 2) * 4), 8, wool, 2.0)
	if st >= 4:
		_ci.draw_arc(_p(Vector2(-4, -86)), 20.0 * _s, 0, TAU, 24, Color(1.0, 0.95, 0.5), 4.0)
		_crown(Vector2(-4, -80), 13)
	# cajado com novelo
	_line(Vector2(58, 80), Vector2(58, -30), Color(0.62, 0.42, 0.22), 6.0)
	var ball_c: = Color(0.98, 0.55, 0.7) if st < 2 else Color(0.5, 1.0, 0.6)
	_disc(Vector2(58, -40), 15, ball_c)
	_ci.draw_arc(_p(Vector2(58, -40)), 9.0 * _s, 0.4, 2.6, 8, ball_c.darkened(0.3), 2.5)
	_ci.draw_arc(_p(Vector2(58, -40)), 9.0 * _s, 3.5, 5.6, 8, ball_c.darkened(0.3), 2.5)
	if st >= 2:
		_ci.draw_circle(_p(Vector2(58, -40)), (22.0 + 3.0 * sin(_t * 4.0)) * _s, Color(ball_c, 0.25))
		_sparkle(Vector2(74, -56), 7.0)
	# cruzinha de cura voando
	var hy: = -70.0 - fmod(_t * 18.0, 20.0)
	_line(Vector2(34, hy - 5), Vector2(34, hy + 5), Color(0.3, 0.8, 0.3), 3.0, 0.0)
	_line(Vector2(29, hy), Vector2(39, hy), Color(0.3, 0.8, 0.3), 3.0, 0.0)


# ---------------------------------------------------------------- Raposa Ladina

static func _raposa(st: int) -> void:
	var fur: = Color(0.95, 0.52, 0.18)
	# rabo fofo
	_ell(Vector2(48, 30), 22, 42, fur, 3.0, 0.7)
	_ell(Vector2(64, 4), 12, 14, WHITE, 2.5, 0.7)
	_ell(Vector2(0, 32), 42, 50, fur)
	_ell(Vector2(-6, 40), 22, 32, WHITE, 0.0)
	for sx: float in [-1.0, 1.0]:
		_ell(Vector2(sx * 20, 84), 10, 7, Color(0.3, 0.2, 0.15))
	# capa verde-escura (nível 3)
	if st >= 1:
		_poly([Vector2(-36, -8), Vector2(34, -8), Vector2(50, 70), Vector2(30, 62), Vector2(-46, 72)], Color(0.2, 0.38, 0.28))
		_ell(Vector2(-6, 40), 18, 26, WHITE, 0.0)
	# cinto de bolsinhas com moedas (nível 7)
	if st >= 3:
		_line(Vector2(-40, 50), Vector2(40, 50), Color(0.45, 0.28, 0.15), 6.0)
		for k in 3:
			_poly([Vector2(-30 + k * 22, 50), Vector2(-18 + k * 22, 50), Vector2(-20 + k * 22, 64), Vector2(-28 + k * 22, 64)], Color(0.6, 0.4, 0.22), 2.0)
			_ci.draw_circle(_p(Vector2(-24 + k * 22, 47)), 4.0 * _s, GOLD)
	# cabeça
	_poly([Vector2(-34, -40), Vector2(26, -40), Vector2(-4, -6)], fur, 3.0)
	_ell(Vector2(-4, -44), 30, 24, fur)
	for sx2: float in [-1.0, 1.0]:
		_poly([Vector2(-4 + sx2 * 10, -62), Vector2(-4 + sx2 * 26, -92), Vector2(-4 + sx2 * 30, -56)], fur, 2.5)
		_poly([Vector2(-4 + sx2 * 14, -64), Vector2(-4 + sx2 * 24, -84), Vector2(-4 + sx2 * 26, -62)], Color(0.35, 0.2, 0.15), 0.0)
	_poly([Vector2(-20, -30), Vector2(12, -30), Vector2(-4, -8)], WHITE, 0.0)
	_ci.draw_circle(_p(Vector2(-4, -10)), 4.5 * _s, INK)
	# máscara de ladrão
	_poly([Vector2(-34, -52), Vector2(26, -52), Vector2(24, -38), Vector2(-32, -38)], Color(0.15, 0.12, 0.18), 0.0)
	_eyes(Vector2(-4, -45), 11, 6)
	# capuz (nível 5)
	if st >= 2:
		_poly([Vector2(-38, -46), Vector2(-30, -74), Vector2(-4, -86), Vector2(22, -74), Vector2(30, -46), Vector2(18, -60), Vector2(-26, -60)], Color(0.2, 0.38, 0.28))
	if st >= 4:
		_crown(Vector2(6, -84), 13)
	# adagas (a segunda chega no nível 5)
	_line(Vector2(-54, 40), Vector2(-70, -4), Color(0.85, 0.88, 0.95), 5.0)
	_line(Vector2(-60, 44), Vector2(-46, 36), GOLD, 4.0)
	if st >= 2:
		_line(Vector2(44, 46), Vector2(70, 14), Color(1.0, 0.95, 0.65), 5.0)
		_line(Vector2(40, 40), Vector2(50, 52), GOLD, 4.0)
		_sparkle(Vector2(72, 10), 7.0)


# ---------------------------------------------------------------- Coruja Maga

static func _coruja(st: int) -> void:
	var feather: = Color(0.6, 0.45, 0.32)
	# orbes flutuando (nível 7)
	if st >= 3:
		for k in 3:
			var a: = _t * 1.5 + k * TAU / 3.0
			var op: = Vector2(0, 10) + Vector2(cos(a) * 78, sin(a) * 26)
			_disc(op, 7, [Color(0.6, 0.85, 1.0), Color(1.0, 0.6, 0.9), Color(0.7, 1.0, 0.6)][k], 2.0)
	# manto roxo (nível 3)
	if st >= 1:
		_poly([Vector2(-44, -6), Vector2(44, -6), Vector2(58, 84), Vector2(-58, 84)], Color(0.42, 0.25, 0.62))
		for k2 in 3:
			_sparkle(Vector2(-30 + k2 * 30, 40 + (k2 % 2) * 20), 5.0)
	_ell(Vector2(0, 28), 46, 54, feather)
	_ell(Vector2(0, 38), 30, 38, Color(0.92, 0.82, 0.62), 0.0)
	for k3 in 3:
		for k4 in 2:
			_ci.draw_arc(_p(Vector2(-12 + k4 * 24, 22 + k3 * 14)), 6.0 * _s, 0.3, PI - 0.3, 6, feather.darkened(0.2), 2.0)
	for sx: float in [-1.0, 1.0]:
		_ell(Vector2(sx * 18, 84), 10, 6, Color(1.0, 0.7, 0.2))
	# cabeça redonda com olhões
	_ell(Vector2(0, -40), 40, 34, feather)
	for sx2: float in [-1.0, 1.0]:
		_disc(Vector2(sx2 * 16, -42), 15, Color(0.98, 0.9, 0.7), 2.5)
		_disc(Vector2(sx2 * 16, -42), 9, Color(1.0, 0.75, 0.15), 0.0)
		_ci.draw_circle(_p(Vector2(sx2 * 16, -42)), 5.0 * _s, INK)
		_ci.draw_circle(_p(Vector2(sx2 * 16 - 2, -45)), 2.0 * _s, WHITE)
	_poly([Vector2(-6, -30), Vector2(6, -30), Vector2(0, -18)], Color(1.0, 0.68, 0.15), 2.0)
	# chapéu de mago (mais alto e com lua no nível 5)
	var hh: = 70.0 if st < 2 else 92.0
	var hat: = Color(0.35, 0.22, 0.6)
	_poly([Vector2(-50, -62), Vector2(50, -62), Vector2(28, -70), Vector2(10, -62 - hh), Vector2(-28, -70)], hat, 3.0)
	_line(Vector2(-30, -68), Vector2(28, -68), GOLD, 4.0, 0.0)
	_sparkle(Vector2(-6, -94), 5.0)
	if st >= 2:
		_ci.draw_circle(_p(Vector2(14, -110)), 8.0 * _s, Color(1.0, 0.95, 0.6))
		_ci.draw_circle(_p(Vector2(18, -112)), 7.0 * _s, hat)
	if st >= 4:
		_crown(Vector2(10, -62 - hh - 8), 12)
	# varinha
	_line(Vector2(50, 40), Vector2(74, -18), Color(0.55, 0.35, 0.2), 5.0)
	_ci.draw_circle(_p(Vector2(75, -22)), (6.0 + 2.0 * sin(_t * 7.0)) * _s, Color(1.0, 0.85, 0.3))
	if st >= 2:
		_sparkle(Vector2(82, -30), 9.0)


# ---------------------------------------------------------------- Bode Caçador

static func _bode(st: int) -> void:
	var fur: = Color(0.86, 0.84, 0.8)
	# aljava nas costas
	_poly([Vector2(28, -20), Vector2(46, -26), Vector2(58, 40), Vector2(40, 46)], Color(0.55, 0.35, 0.2))
	for k in 3:
		_line(Vector2(34 + k * 6, -22 - k * 2), Vector2(30 + k * 6, -40 - k * 2), Color(0.6, 0.45, 0.3), 2.5, 1.0)
		_poly([Vector2(26 + k * 6, -42 - k * 2), Vector2(34 + k * 6, -42 - k * 2), Vector2(30 + k * 6, -50 - k * 2)], Color(0.9, 0.3, 0.25), 1.5)
	# capa (nível 5)
	if st >= 2:
		_poly([Vector2(-38, -6), Vector2(38, -6), Vector2(52, 78), Vector2(-50, 78)], Color(0.25, 0.45, 0.25))
	_ell(Vector2(0, 30), 44, 50, fur)
	for sx: float in [-1.0, 1.0]:
		_ell(Vector2(sx * 20, 84), 9, 7, Color(0.35, 0.3, 0.28))
	# colete de couro (nível 7)
	if st >= 3:
		_poly([Vector2(-34, 4), Vector2(34, 4), Vector2(30, 58), Vector2(-30, 58)], Color(0.55, 0.36, 0.2))
		_line(Vector2(-34, 30), Vector2(34, 30), GOLD, 3.0, 0.0)
	# cabeça
	_ell(Vector2(-8, -36), 26, 32, fur)
	var horn: = Color(0.6, 0.5, 0.38) if st < 4 else GOLD
	for sx2: float in [-1.0, 1.0]:
		_ci.draw_arc(_p(Vector2(-8 + sx2 * 22, -66)), 16.0 * _s, PI if sx2 < 0 else -PI * 0.1, PI * 1.6 if sx2 < 0 else PI * 0.6, 12, INK, 11.0 * _s)
		_ci.draw_arc(_p(Vector2(-8 + sx2 * 22, -66)), 16.0 * _s, PI if sx2 < 0 else -PI * 0.1, PI * 1.6 if sx2 < 0 else PI * 0.6, 12, horn, 7.0 * _s)
		_ell(Vector2(-8 + sx2 * 30, -42), 12, 5, fur, 2.5, sx2 * 0.4)
	_eyes(Vector2(-8, -42), 10, 6.5)
	_ell(Vector2(-8, -16), 12, 9, Color(0.95, 0.8, 0.78))
	_poly([Vector2(-16, -8), Vector2(0, -8), Vector2(-8, 16)], Color(0.92, 0.9, 0.85), 2.5)
	# chapéu de caçador com pena (nível 3)
	if st >= 1:
		_poly([Vector2(-40, -58), Vector2(24, -58), Vector2(14, -66), Vector2(4, -82), Vector2(-22, -82), Vector2(-30, -66)], Color(0.3, 0.52, 0.3))
		_line(Vector2(4, -74), Vector2(30, -98), Color(0.9, 0.3, 0.25), 4.0)
	if st >= 4:
		_crown(Vector2(-10, -92), 13)
	# arco
	var bow: = Color(0.6, 0.4, 0.2) if st < 2 else Color(0.95, 0.8, 0.35)
	_ci.draw_arc(_p(Vector2(-46, 24)), 52.0 * _s, PI * 0.58, PI * 1.42, 20, INK, 10.0 * _s)
	_ci.draw_arc(_p(Vector2(-46, 24)), 52.0 * _s, PI * 0.58, PI * 1.42, 20, bow, 6.0 * _s)
	_line(Vector2(-58, -26), Vector2(-58, 74), Color(0.95, 0.95, 0.9), 1.5, 0.5)
	if st >= 2:
		_sparkle(Vector2(-96, 24), 8.0)
