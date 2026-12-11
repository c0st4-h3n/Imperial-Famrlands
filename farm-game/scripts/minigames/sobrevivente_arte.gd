extends RefCounted

# ============================================================================
# ARTE ESTÁTICA do Espantalho Sobrevivente (tudo em código)
# ============================================================================
#   hero(ci, id, level, center, k, t, flip, moving, hurt, sil)
#       os 7 heróis num quadro lógico 200x200 centrado em `center` (pés em
#       y = 84), escala k. O visual muda nos níveis 3, 5, 7 e 10 (estágios
#       1..4 de prog.look_stage). Usado no menu/tela de Heróis (draw_hero do
#       jogo) e dentro da partida (k ~ 0.42).
#   item(ci, item_id, rect, t) -> bool   equipamentos da loja (armas e amuletos)
#   weapon_icon(ci, id, c, k, t)          ícones das armas novas na partida
# ============================================================================

const P = preload("res://scripts/minigames/prog.gd")
const SP = preload("res://scripts/minigames/sprites.gd")

const INK: = Color(0.2, 0.1, 0.07)
const WHITE: = Color(1, 1, 1)
const SIL: = Color(0.13, 0.1, 0.16)
const GOLD: = Color(0.98, 0.76, 0.16)
const METAL: = Color(0.72, 0.76, 0.82)
const STRAW: = Color(0.98, 0.84, 0.36)
const WOOD: = Color(0.6, 0.4, 0.22)

static var _ci: CanvasItem
static var _b: = Transform2D.IDENTITY
static var _t: = 0.0
static var _sil: = false
static var _hurt: = false


# ---------------------------------------------------------------- ajudantes

static func _c(col: Color) -> Color:
	if _sil:
		return Color(SIL, col.a)
	if _hurt:
		return col.lerp(Color(1, 0.55, 0.5), 0.6)
	return col


static func _tf(pos: = Vector2.ZERO, rot: = 0.0, sc: = Vector2.ONE) -> void :
	_ci.draw_set_transform_matrix(_b * Transform2D(rot, sc, 0.0, pos))


static func _ellp(c: Vector2, rx: float, ry: float, n: = 24) -> PackedVector2Array:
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


static func _disc(c: Vector2, r: float, col: Color, line: = 4.0) -> void :
	_ci.draw_circle(c, r, _c(col))
	if line > 0.0:
		_ci.draw_arc(c, r, 0.0, TAU, 28, INK, line, true)


static func _poly(pts: PackedVector2Array, col: Color, line: = 4.0) -> void :
	_ci.draw_colored_polygon(pts, _c(col))
	if line > 0.0:
		var o: = pts.duplicate()
		o.append(pts[0])
		_ci.draw_polyline(o, INK, line, true)


static func _line(a: Vector2, b: Vector2, col: Color, w: float, outline: = 0.0) -> void :
	if outline > 0.0:
		_ci.draw_line(a, b, INK, w + outline * 2.0, true)
	_ci.draw_line(a, b, _c(col), w, true)


static func _pl(pts: PackedVector2Array, col: Color, w: float, outline: = 0.0) -> void :
	if outline > 0.0:
		_ci.draw_polyline(pts, INK, w + outline * 2.0, true)
	_ci.draw_polyline(pts, _c(col), w, true)


static func _eyes(c: Vector2, gap: float, r: float, look: = Vector2.ZERO) -> void :
	if _sil:
		return
	var blink: = fmod(_t + gap * 0.13, 3.7) < 0.12
	for sx: float in [-1.0, 1.0]:
		var e: = c + Vector2(sx * gap, 0)
		if blink:
			_ci.draw_line(e - Vector2(r, 0), e + Vector2(r, 0), INK, 3.0, true)
		else:
			_ci.draw_circle(e, r, WHITE)
			_ci.draw_arc(e, r, 0.0, TAU, 16, INK, maxf(2.0, r * 0.3), true)
			_ci.draw_circle(e + look * r * 0.35 + Vector2(1, 1), r * 0.52, INK)
			_ci.draw_circle(e + look * r * 0.35 + Vector2(-r * 0.12, -r * 0.18), r * 0.18, WHITE)


static func _blush(c: Vector2, gap: float) -> void :
	if _sil:
		return
	_ci.draw_circle(c + Vector2(-gap, 0), 5.5, Color(1, 0.5, 0.5, 0.55))
	_ci.draw_circle(c + Vector2(gap, 0), 5.5, Color(1, 0.5, 0.5, 0.55))


static func _star(c: Vector2, r: float, col: Color, line: = 2.5) -> void :
	var pts: = PackedVector2Array()
	for k in 10:
		var a: = - PI * 0.5 + k * PI / 5.0
		pts.append(c + Vector2(cos(a), sin(a)) * (r if k % 2 == 0 else r * 0.45))
	_poly(pts, col, line)


static func _crown(c: Vector2, w: float) -> void :
	var h: = w * 0.55
	var pts: = PackedVector2Array([c + Vector2(-w, 0), c + Vector2(-w, -h), c + Vector2(-w * 0.5, -h * 0.45),
		c + Vector2(0, -h * 1.2), c + Vector2(w * 0.5, -h * 0.45), c + Vector2(w, -h), c + Vector2(w, 0)])
	_poly(pts, GOLD, 3.5)
	if not _sil:
		_ci.draw_circle(c + Vector2(0, -h * 0.35), w * 0.16, Color(0.9, 0.2, 0.3))
		_ci.draw_circle(c + Vector2(-w * 0.6, -h * 0.2), w * 0.1, Color(0.3, 0.6, 1.0))
		_ci.draw_circle(c + Vector2(w * 0.6, -h * 0.2), w * 0.1, Color(0.3, 0.9, 0.4))


static func _aura(col: Color) -> void :
	if _sil:
		return
	_tf()
	for k in 3:
		var r: = 70.0 + k * 14.0 + sin(_t * 3.0 + k) * 5.0
		_ci.draw_circle(Vector2(0, 10), r, Color(col, 0.07))
	for k in 8:
		var a: = _t * 1.4 + k * TAU / 8.0
		var p: = Vector2(cos(a) * 86.0, 6.0 + sin(a) * 58.0)
		var s: = 3.0 + 2.0 * sin(_t * 5.0 + k)
		_ci.draw_circle(p, s + 2.0, Color(col, 0.35))
		_ci.draw_circle(p, s, Color(1, 1, 0.85, 0.9))


static func _shadow(y: float, w: float) -> void :
	_ci.draw_colored_polygon(_ellp(Vector2(0, y), w, w * 0.2), Color(0, 0, 0, 0.22))


static func _bell(c: Vector2, r: float) -> void :
	_poly(PackedVector2Array([c + Vector2(-r, r * 0.9), c + Vector2(-r * 0.7, -r * 0.4), c + Vector2(0, -r),
		c + Vector2(r * 0.7, -r * 0.4), c + Vector2(r, r * 0.9)]), GOLD, 3.0)
	_disc(c + Vector2(0, r * 1.05), r * 0.3, GOLD.darkened(0.3), 2.0)


# ---------------------------------------------------------------- heróis

const DIRS: = ["frente", "lado", "costas"]


static func stage_of(level: int) -> int:
	return P.look_stage(level)


static func hero(ci: CanvasItem, id: String, level: int, center: Vector2, k: float, t: float, flip: = 1.0,
		moving: = false, hurt: = false, sil: = false, dir: = 0, pop: = false) -> void :
	_ci = ci
	_t = t
	_sil = sil
	_hurt = hurt and not sil
	var st: = 0 if sil else stage_of(level)
	var bob: = absf(sin(t * 11.0)) * 5.0 if moving else sin(t * 2.6) * 2.5
	var tilt: = sin(t * 11.0) * 0.06 if moving else 0.0
	_b = Transform2D(0.0, Vector2(k * flip, k), 0.0, center)
	# dir: 0 = frente, 1 = lado (arte olha p/ direita; flip espelha), 2 = costas.
	# Só o estágio 0 tem lado/costas e caminhada; os outros usam a frente.
	var est: = clampi(stage_of(level), 0, 4)
	var spr: Texture2D = null
	if est == 0 and dir != 0 and not sil:
		spr = SP.tex("sobrevivente", "h_%s_%s" % [id, DIRS[dir]])
	if spr == null:
		spr = SP.tex("sobrevivente", "h_%s_%d" % [id, est])
	elif dir == 2:
		flip = 1.0
	if spr != null and moving and not sil and est == 0:
		var fr: = SP.frames("sobrevivente", "a_%s_0_andar_%s" % [id, DIRS[dir]])
		if not fr.is_empty():
			spr = fr[int(t * 14.0) % fr.size()]
			bob = 0.0
			tilt = 0.0
			if dir != 1:
				flip = 1.0
	elif spr != null and est == 0 and dir == 0:
		flip = 1.0
	if spr != null:
		_tf()
		_shadow(86.0, 44.0)
		var sq: = 1.0 + (absf(sin(t * 11.0)) * 0.05 if moving else sin(t * 2.6) * 0.02)
		_b = Transform2D(0.0, Vector2(k * flip, k), 0.0, center) * Transform2D(tilt, Vector2(1.0 / sqrt(sq), sq), 0.0, Vector2(0, 88.0 - bob))
		_tf()
		var mod: = Color.WHITE
		if sil:
			mod = Color(SIL, 0.92)
		elif _hurt:
			mod = Color(2.2, 0.7, 0.7)
		if pop and not sil:
			# contorno claro (adesivo) pra destacar o herói do chão e das pragas
			var ow: = 3.2 / maxf(k, 0.1)
			var oc: = Color(40, 40, 36, 0.95)
			for q in 8:
				SP.draw(ci, spr, Vector2.RIGHT.rotated(q * TAU / 8.0) * ow, 196.0, 1.0, oc)
		SP.draw(ci, spr, Vector2.ZERO, 196.0, 1.0, mod)
		ci.draw_set_transform_matrix(Transform2D.IDENTITY)
		_sil = false
		_hurt = false
		return
	if st >= 4:
		_aura(_aura_col(id))
	_tf()
	_shadow(86.0, 44.0)
	_b = Transform2D(0.0, Vector2(k * flip, k), 0.0, center) * Transform2D(tilt, Vector2.ONE, 0.0, Vector2(0, - bob))
	_tf()
	var step: = sin(t * 14.0) * 6.0 if moving else 0.0
	match id:
		"heroi_vaca":
			_vaca(st, step)
		"heroi_pato":
			_pato(st, step)
		"galinha":
			_galinha(st, step)
		"porco":
			_porco(st, step)
		"bode":
			_bode(st, step)
		"coruja":
			_coruja(st, step)
		_:
			_espantalho(st, step)
	ci.draw_set_transform_matrix(Transform2D.IDENTITY)
	_sil = false
	_hurt = false


static func _aura_col(id: String) -> Color:
	match id:
		"heroi_pato":
			return Color(0.6, 0.35, 0.95)
		"coruja":
			return Color(0.45, 0.6, 1.0)
		"bode":
			return Color(1.0, 0.45, 0.2)
		"porco":
			return Color(1.0, 0.55, 0.7)
	return GOLD


static func _espantalho(st: int, step: float) -> void :
	var sway: = sin(_t * 2.0) * 3.0
	_line(Vector2(0, 20), Vector2(0, 84), WOOD, 9.0, 3.0)
	if st >= 3:
		# bodoque de estimação nas costas
		_line(Vector2(-30, -40), Vector2(26, 40), WOOD.lightened(0.1), 6.0, 2.5)
		_pl(PackedVector2Array([Vector2(-30, -40), Vector2(-40, -58), Vector2(-18, -52)]), WOOD.lightened(0.1), 6.0, 2.5)
	_line(Vector2(-64, -8 + sway), Vector2(64, -8 - sway), WOOD, 9.0, 3.0)
	for sx: float in [-1.0, 1.0]:
		var o: = Vector2(sx * 64.0, -8 - sway * sx)
		for q in 4:
			var a: = (q - 1.5) * 0.4
			_line(o, o + Vector2(sx * cos(a), sin(a)) * 18.0, STRAW, 4.0, 2.0)
	if st >= 4:
		# lanterna de abóbora na mão
		var lp: = Vector2(70, 10 - sway)
		_line(Vector2(64, -6 - sway), lp + Vector2(0, -12), INK, 3.0)
		_disc(lp, 15.0, Color(0.98, 0.55, 0.15), 3.0)
		if not _sil:
			_ci.draw_colored_polygon(PackedVector2Array([lp + Vector2(-8, -3), lp + Vector2(-3, -8), lp + Vector2(-1, -2)]), Color(1, 0.95, 0.4))
			_ci.draw_colored_polygon(PackedVector2Array([lp + Vector2(8, -3), lp + Vector2(3, -8), lp + Vector2(1, -2)]), Color(1, 0.95, 0.4))
			_ci.draw_arc(lp + Vector2(0, 3), 6.0, 0.3, PI - 0.3, 8, Color(1, 0.95, 0.4), 3.0)
	var shirt: = Color(0.86, 0.3, 0.26) if st < 3 else Color(0.32, 0.5, 0.85)
	_poly(PackedVector2Array([Vector2(-36, -20), Vector2(36, -20), Vector2(30, 34), Vector2(-30, 34)]), shirt, 4.0)
	if not _sil:
		_ci.draw_line(Vector2(-32, 6), Vector2(32, 6), shirt.darkened(0.25), 4.0)
		_ci.draw_line(Vector2(-10, -20), Vector2(-9, 34), shirt.darkened(0.25), 4.0)
		_ci.draw_line(Vector2(12, -20), Vector2(11, 34), shirt.darkened(0.25), 4.0)
		_ci.draw_rect(Rect2(10, 10, 14, 14), Color(0.95, 0.75, 0.3) if st >= 3 else Color(0.35, 0.55, 0.85))
		_ci.draw_rect(Rect2(10, 10, 14, 14), INK, false, 2.5)
	if st >= 3:
		# colete de couro com botões dourados
		_poly(PackedVector2Array([Vector2(-36, -20), Vector2(-10, -20), Vector2(-14, 34), Vector2(-30, 34)]), Color(0.55, 0.35, 0.2), 3.0)
		_poly(PackedVector2Array([Vector2(36, -20), Vector2(10, -20), Vector2(14, 34), Vector2(30, 34)]), Color(0.55, 0.35, 0.2), 3.0)
		for q in 3:
			_disc(Vector2(-14, -8 + q * 14), 3.5, GOLD, 1.5)
	for q in 5:
		_line(Vector2(-22 + q * 11, 34), Vector2(-24 + q * 12 + step * 0.3, 46), STRAW, 4.0, 1.5)
	if st >= 1:
		# lenço no pescoço
		_poly(PackedVector2Array([Vector2(-22, -22), Vector2(22, -22), Vector2(0, -4)]), Color(0.95, 0.85, 0.2) if st >= 2 else Color(0.25, 0.65, 0.3), 3.0)
	var head: = Vector2(0, -48)
	_disc(head, 30.0, Color(0.93, 0.82, 0.6), 4.0)
	_eyes(head + Vector2(0, -2), 11.0, 6.5)
	if not _sil:
		_ci.draw_arc(head + Vector2(0, 8), 12.0, 0.35, PI - 0.35, 12, INK, 3.0, true)
		for q in 4:
			var x: = -9.0 + q * 6.0
			_ci.draw_line(head + Vector2(x, 15), head + Vector2(x, 21), INK, 2.0)
	_blush(head + Vector2(0, 8), 20.0)
	# chapéu de palha (ganha pena no 5 e vira coroa de milho no 10)
	_ell(head + Vector2(0, -20), 50, 12, Color(0.95, 0.78, 0.35), 3.5)
	var hat: = PackedVector2Array([head + Vector2(-25, -22), head + Vector2(25, -22), head + Vector2(19, -56), head + Vector2(-19, -56)])
	_poly(hat, Color(0.98, 0.84, 0.42), 3.5)
	if not _sil:
		_ci.draw_rect(Rect2(head + Vector2(-24, -33), Vector2(48, 10)), Color(0.85, 0.25, 0.25) if st < 2 else Color(0.5, 0.25, 0.7))
	if st >= 2:
		_pl(PackedVector2Array([head + Vector2(18, -30), head + Vector2(34, -60), head + Vector2(44, -76)]), Color(0.3, 0.75, 0.95), 7.0, 2.5)
		_pl(PackedVector2Array([head + Vector2(20, -32), head + Vector2(40, -58)]), Color(0.9, 0.95, 1.0), 2.5)
	if st >= 4:
		_crown(head + Vector2(0, -54), 20.0)


static func _vaca(st: int, step: float) -> void :
	var white: = Color(0.98, 0.97, 0.94)
	if st >= 4:
		# capa vermelha esvoaçante
		var fl: = sin(_t * 4.0) * 6.0
		_poly(PackedVector2Array([Vector2(-20, -24), Vector2(10, -24), Vector2(-30 + fl, 50), Vector2(-72 + fl, 40)]), Color(0.85, 0.15, 0.2), 3.5)
	for q in 4:
		var lx: float = [-34.0, -16.0, 18.0, 36.0][q]
		var o: = step if q % 2 == 0 else - step
		var r: = Rect2(lx - 8 + o * 0.3, 18, 16, 44)
		_ci.draw_rect(r.grow(3.0), _c(INK))
		_ci.draw_rect(r, _c(Color(0.95, 0.93, 0.9)))
		_ci.draw_rect(Rect2(r.position.x, 54, 16, 8), _c(Color(0.3, 0.22, 0.2)))
	_line(Vector2(-54, 0), Vector2(-70, 26 + step * 0.4), INK, 6.0)
	_disc(Vector2(-70, 28 + step * 0.4), 7.0, INK, 0.0)
	_ell(Vector2(0, 4), 58.0, 34.0, white, 4.5)
	if not _sil:
		_ell(Vector2(-24, -6), 16.0, 11.0, INK)
		_ell(Vector2(14, 14), 13.0, 9.0, INK)
		_ell(Vector2(28, -12), 9.0, 7.0, INK)
	if st >= 3:
		# placas de armadura nas costas
		for q in 3:
			_poly(PackedVector2Array([Vector2(-40 + q * 24, -26), Vector2(-20 + q * 24, -30), Vector2(-18 + q * 24, -12), Vector2(-40 + q * 24, -8)]), METAL, 3.0)
			if not _sil:
				_ci.draw_circle(Vector2(-30 + q * 24, -18), 2.5, METAL.darkened(0.4))
	var head: = Vector2(52, -30)
	var horn: = GOLD if st >= 4 else Color(0.98, 0.9, 0.6)
	_poly(PackedVector2Array([head + Vector2(-14, -18), head + Vector2(-30, -46), head + Vector2(-4, -24)]), horn, 3.0)
	_poly(PackedVector2Array([head + Vector2(14, -18), head + Vector2(30, -46), head + Vector2(4, -24)]), horn, 3.0)
	_ell(head + Vector2(-30, -12), 13.0, 7.0, white, 3.0)
	_disc(head, 28.0, white, 4.5)
	_ell(head + Vector2(10, 16), 22.0, 14.0, Color(0.98, 0.7, 0.72), 4.0)
	if not _sil:
		_ci.draw_circle(head + Vector2(4, 16), 3.5, INK)
		_ci.draw_circle(head + Vector2(16, 16), 3.5, INK)
	_eyes(head + Vector2(2, -6), 10.0, 6.0, Vector2(1, 0))
	if st >= 1:
		# sino no pescoço
		_line(Vector2(22, -6), Vector2(40, 0), Color(0.55, 0.3, 0.2), 5.0, 1.5)
		_bell(Vector2(32, 10), 9.0)
	if st >= 2:
		# capacete de lata entre os chifres
		_poly(PackedVector2Array([head + Vector2(-22, -16), head + Vector2(-18, -34), head + Vector2(18, -34), head + Vector2(22, -16)]), METAL, 3.5)
		if not _sil:
			_ci.draw_line(head + Vector2(-20, -20), head + Vector2(20, -20), METAL.darkened(0.3), 3.0)
			_ci.draw_circle(head + Vector2(0, -27), 3.0, Color(0.9, 0.25, 0.25))
	if st >= 4:
		_crown(head + Vector2(0, -36), 16.0)


static func _pato(st: int, step: float) -> void :
	var orange: = Color(1.0, 0.6, 0.12)
	var yel: = Color(1.0, 0.88, 0.3)
	if st >= 4:
		# sombras ninja atrás
		if not _sil:
			for q in 2:
				var o: = Vector2(-26 - q * 18, 4)
				_ci.draw_colored_polygon(_ellp(o, 34, 30), Color(0.4, 0.2, 0.7, 0.22 - q * 0.08))
	_line(Vector2(-12, 36), Vector2(-14 + step, 74), INK, 6.0)
	_line(Vector2(12, 36), Vector2(14 - step, 74), INK, 6.0)
	_ell(Vector2(-14 + step, 78), 13.0, 6.0, orange, 2.5)
	_ell(Vector2(14 - step, 78), 13.0, 6.0, orange, 2.5)
	if st >= 3:
		# katana brilhante nas costas
		_line(Vector2(-44, -50), Vector2(24, 30), Color(0.9, 0.95, 1.0), 6.0, 2.5)
		_line(Vector2(14, 18), Vector2(26, 32), Color(0.25, 0.2, 0.3), 7.0, 2.0)
		if not _sil:
			_ci.draw_line(Vector2(-40, -44), Vector2(-20, -20), Color(1, 1, 1, 0.8), 2.0)
	else:
		_line(Vector2(-40, -36), Vector2(18, 24), Color(0.85, 0.88, 0.92), 6.0, 2.5)
	_ell(Vector2(0, 10), 40.0, 32.0, yel, 4.5)
	_poly(PackedVector2Array([Vector2(-34, 2), Vector2(-56, -12), Vector2(-38, 18)]), yel.darkened(0.08), 3.5)
	if not _sil:
		_ci.draw_arc(Vector2(-4, 12), 18.0, 0.4, 2.6, 10, yel.darkened(0.2), 4.0)
	# faixa/cinto
	_line(Vector2(-36, 26), Vector2(36, 26), Color(0.25, 0.2, 0.32), 8.0, 2.0)
	if st >= 1:
		# estrelinha ninja no cinto
		_star(Vector2(22, 26), 9.0, METAL, 2.0)
	var head: = Vector2(10, -40)
	_disc(head, 28.0, yel, 4.5)
	_ell(head + Vector2(30, 6), 19.0, 9.0, orange, 3.5)
	var band: = Color(0.88, 0.2, 0.2) if st < 4 else GOLD
	if st >= 2:
		# máscara ninja
		_ci.draw_rect(Rect2(head + Vector2(-28, -12), Vector2(56, 18)), _c(Color(0.15, 0.13, 0.2)))
	_eyes(head + Vector2(4, -3), 9.0, 5.5, Vector2(1, 0))
	_ci.draw_rect(Rect2(head + Vector2(-28, -24), Vector2(56, 9)), _c(band))
	var fly: = sin(_t * 12.0) * 6.0
	_pl(PackedVector2Array([head + Vector2(-26, -20), head + Vector2(-48, -26 + fly), head + Vector2(-66, -16 - fly)]), band, 6.0, 1.5)
	_pl(PackedVector2Array([head + Vector2(-26, -20), head + Vector2(-46, -8 - fly), head + Vector2(-62, -4 + fly)]), band, 6.0, 1.5)
	if st >= 4:
		_crown(head + Vector2(0, -26), 15.0)


static func _galinha(st: int, step: float) -> void :
	var white: = Color(0.99, 0.98, 0.95)
	var orange: = Color(1.0, 0.62, 0.15)
	var red: = Color(0.92, 0.22, 0.2) if st < 4 else Color(1.0, 0.55, 0.1)
	_line(Vector2(-12, 40), Vector2(-14 + step, 76), orange, 5.0, 2.0)
	_line(Vector2(12, 40), Vector2(14 - step, 76), orange, 5.0, 2.0)
	for sx: float in [-1.0, 1.0]:
		var f: = Vector2(sx * 14.0 + (step if sx < 0 else - step), 76)
		for q in 3:
			_line(f, f + Vector2((q - 1) * 7.0, 6), orange, 3.0, 1.0)
	if st >= 3:
		# cesto de ovos nas costas
		_poly(PackedVector2Array([Vector2(-62, -10), Vector2(-28, -10), Vector2(-32, 30), Vector2(-58, 30)]), Color(0.78, 0.55, 0.28), 3.5)
		for q in 3:
			_ell(Vector2(-54 + q * 11, -12), 7.0, 9.0, Color(1, 0.97, 0.88), 2.0)
		if not _sil:
			for q in 3:
				_ci.draw_line(Vector2(-60, -2 + q * 10), Vector2(-30, -2 + q * 10), Color(0.6, 0.4, 0.2), 2.0)
	# cauda
	for q in 3:
		_ell(Vector2(-38 - q * 4, -10 + q * 10), 16.0, 8.0, white.darkened(0.05 * q), 3.0)
	_ell(Vector2(0, 8), 42.0, 36.0, white, 4.5)
	if not _sil:
		_ci.draw_arc(Vector2(-6, 12), 20.0, 0.3, 2.7, 10, Color(0.85, 0.84, 0.8), 4.0)
	if st >= 2:
		# bandoleira de ovos
		_line(Vector2(-30, -18), Vector2(30, 34), Color(0.5, 0.32, 0.2), 9.0, 2.0)
		for q in 4:
			_ell(Vector2(-22 + q * 15, -10 + q * 13), 5.5, 7.0, Color(1, 0.97, 0.88), 2.0)
	var head: = Vector2(14, -38)
	# crista
	for q in 3:
		_disc(head + Vector2(-12 + q * 11, -28 + absf(q - 1) * 5.0), 9.0, red, 3.0)
	if st >= 4 and not _sil:
		for q in 3:
			var fl: = sin(_t * 10.0 + q) * 3.0
			_ci.draw_colored_polygon(PackedVector2Array([head + Vector2(-16 + q * 11, -30), head + Vector2(-12 + q * 11 + fl, -48), head + Vector2(-8 + q * 11, -30)]), Color(1, 0.85, 0.2, 0.9))
	_disc(head, 26.0, white, 4.5)
	_poly(PackedVector2Array([head + Vector2(22, -6), head + Vector2(42, 2), head + Vector2(22, 10)]), orange, 3.0)
	_ell(head + Vector2(18, 18), 6.0, 9.0, red, 2.5)
	_eyes(head + Vector2(4, -6), 9.0, 6.0, Vector2(1, 0))
	if st >= 1:
		# óculos de aviadora
		var gl: = GOLD if st >= 4 else Color(0.55, 0.35, 0.2)
		_line(head + Vector2(-24, -14), head + Vector2(24, -14), gl, 5.0, 1.5)
		for sx: float in [-1.0, 1.0]:
			var e: = head + Vector2(4 + sx * 9.0, -14)
			_ci.draw_arc(e, 7.5, 0.0, TAU, 16, _c(gl), 3.5, true)
			if not _sil:
				_ci.draw_circle(e, 6.0, Color(0.6, 0.85, 1.0, 0.35))
	_blush(head + Vector2(4, 8), 16.0)


static func _porco(st: int, step: float) -> void :
	var pink: = Color(1.0, 0.7, 0.74)
	var dark: = Color(0.92, 0.5, 0.58)
	for q in 4:
		var lx: float = [-32.0, -14.0, 16.0, 34.0][q]
		var o: = step if q % 2 == 0 else - step
		var r: = Rect2(lx - 8 + o * 0.3, 30, 16, 32)
		_ci.draw_rect(r.grow(3.0), _c(INK))
		_ci.draw_rect(r, _c(pink.darkened(0.05)))
		_ci.draw_rect(Rect2(r.position.x, 56, 16, 6), _c(Color(0.45, 0.3, 0.3)))
	# rabinho enrolado
	_pl(PackedVector2Array([Vector2(-58, 0), Vector2(-70, -8), Vector2(-66, -18), Vector2(-58, -12), Vector2(-64, -4)]), pink, 4.0, 1.5)
	_ell(Vector2(0, 10), 60.0, 44.0, pink, 4.5)
	if st >= 3:
		# avental de cozinheiro
		_poly(PackedVector2Array([Vector2(-26, -18), Vector2(26, -18), Vector2(32, 46), Vector2(-32, 46)]), WHITE, 3.5)
		if not _sil:
			_ci.draw_rect(Rect2(-12, 14, 24, 14), Color(0.9, 0.3, 0.3))
			_ci.draw_rect(Rect2(-12, 14, 24, 14), INK, false, 2.0)
	var head: = Vector2(24, -30)
	_poly(PackedVector2Array([head + Vector2(-26, -16), head + Vector2(-34, -44), head + Vector2(-8, -26)]), dark, 3.0)
	_poly(PackedVector2Array([head + Vector2(26, -16), head + Vector2(34, -44), head + Vector2(8, -26)]), dark, 3.0)
	_disc(head, 32.0, pink, 4.5)
	_ell(head + Vector2(6, 10), 16.0, 11.0, dark, 3.5)
	if not _sil:
		_ci.draw_circle(head + Vector2(0, 10), 3.5, INK)
		_ci.draw_circle(head + Vector2(12, 10), 3.5, INK)
		_ci.draw_arc(head + Vector2(6, 24), 9.0, 0.2, PI - 0.2, 10, INK, 3.0, true)
	_eyes(head + Vector2(4, -10), 11.0, 6.0, Vector2(0.6, 0))
	_blush(head + Vector2(4, 6), 24.0)
	if st >= 1:
		# babador com garfo
		_poly(PackedVector2Array([head + Vector2(-20, 26), head + Vector2(28, 26), head + Vector2(4, 50)]), Color(0.95, 0.95, 1.0), 3.0)
		if not _sil:
			for q in 3:
				_ci.draw_circle(head + Vector2(-6 + q * 10, 32), 2.5, Color(0.9, 0.3, 0.3))
		_line(Vector2(-60, 26), Vector2(-60, -24), METAL, 5.0, 2.0)
		for q in 3:
			_line(Vector2(-66 + q * 6, -24), Vector2(-66 + q * 6, -40), METAL, 3.5, 1.5)
	if st >= 2:
		# chapéu de cozinheiro
		var c: = head + Vector2(0, -30)
		_ci.draw_rect(Rect2(c + Vector2(-20, -6), Vector2(40, 12)), _c(WHITE))
		_ci.draw_rect(Rect2(c + Vector2(-20, -6), Vector2(40, 12)), _c(INK), false, 3.0)
		for q in 3:
			_disc(c + Vector2(-14 + q * 14, -16), 13.0, WHITE, 3.0)
		_ci.draw_rect(Rect2(c + Vector2(-18, -10), Vector2(36, 12)), _c(WHITE))
	if st >= 4:
		# rosquinha dourada de coroa
		var c2: = head + Vector2(0, -64)
		_disc(c2, 14.0, GOLD, 3.0)
		_disc(c2, 5.0, Color(1.0, 0.6, 0.75), 2.0)
		if not _sil:
			for q in 6:
				var a: = q * TAU / 6.0
				_ci.draw_line(c2 + Vector2(cos(a), sin(a)) * 8.0, c2 + Vector2(cos(a), sin(a)) * 12.0, Color(0.9, 0.3, 0.5), 2.5)


static func _bode(st: int, step: float) -> void :
	var grey: = Color(0.78, 0.76, 0.72)
	var dark: = Color(0.5, 0.46, 0.42)
	for q in 4:
		var lx: float = [-30.0, -14.0, 16.0, 32.0][q]
		var o: = step if q % 2 == 0 else - step
		_line(Vector2(lx, 26), Vector2(lx + o * 0.4, 66), grey.darkened(0.05), 9.0, 2.5)
		_ell(Vector2(lx + o * 0.4, 70), 7.0, 5.0, INK)
	_poly(PackedVector2Array([Vector2(-50, -6), Vector2(-64, -20), Vector2(-58, 2)]), grey, 3.0)
	_ell(Vector2(0, 8), 50.0, 30.0, grey, 4.5)
	if not _sil:
		for q in 4:
			_ci.draw_arc(Vector2(-26 + q * 16, 6), 9.0, 0.5, 2.6, 8, grey.darkened(0.15), 3.0)
	if st >= 3:
		# ombreiras de ferro
		_poly(PackedVector2Array([Vector2(8, -22), Vector2(40, -26), Vector2(46, -4), Vector2(14, 0)]), METAL, 3.5)
		if not _sil:
			for q in 3:
				_ci.draw_circle(Vector2(18 + q * 10, -14), 2.5, METAL.darkened(0.4))
	var head: = Vector2(40, -34)
	# chifres: crescem com o nível, dourados com fogo no 10
	var hcol: = Color(0.85, 0.78, 0.6) if st < 4 else GOLD
	var hl: = 1.0 + 0.25 * mini(st, 2)
	for sx: float in [-1.0, 1.0]:
		var b: = head + Vector2(sx * 10.0, -20)
		_pl(PackedVector2Array([b, b + Vector2(sx * 10, -20) * hl, b + Vector2(sx * 28, -20) * hl, b + Vector2(sx * 34, -6) * hl]), hcol, 8.0, 2.5)
		if st >= 4 and not _sil:
			var tip: = b + Vector2(sx * 34, -6) * hl
			_ci.draw_circle(tip + Vector2(0, -6 + sin(_t * 12.0) * 2.0), 6.0, Color(1, 0.5, 0.1, 0.8))
			_ci.draw_circle(tip + Vector2(0, -8), 3.0, Color(1, 0.9, 0.3))
	_ell(head + Vector2(-26, -4), 12.0, 6.0, grey, 3.0)
	_ell(head + Vector2(4, 0), 24.0, 28.0, grey, 4.5)
	_ell(head + Vector2(12, 18), 14.0, 10.0, Color(0.88, 0.8, 0.75), 3.0)
	# barbicha
	_poly(PackedVector2Array([head + Vector2(4, 26), head + Vector2(16, 26), head + Vector2(8, 48)]), Color(0.95, 0.93, 0.88), 3.0)
	_eyes(head + Vector2(4, -6), 9.0, 6.0, Vector2(1, 0))
	if not _sil:
		_ci.draw_line(head + Vector2(-8, -16), head + Vector2(6, -12), INK, 3.5)
		_ci.draw_line(head + Vector2(22, -16), head + Vector2(10, -12), INK, 3.5)
	if st >= 1:
		# sininho de couro
		_line(head + Vector2(-14, 24), head + Vector2(-4, 30), Color(0.5, 0.3, 0.2), 5.0, 1.5)
		_bell(head + Vector2(-8, 38), 7.0)
	if st >= 2:
		# elmo de ferro
		_poly(PackedVector2Array([head + Vector2(-20, -10), head + Vector2(-16, -30), head + Vector2(22, -30), head + Vector2(26, -10)]), METAL, 3.5)
		if not _sil:
			_ci.draw_line(head + Vector2(3, -30), head + Vector2(3, -10), METAL.darkened(0.35), 3.0)
	if st >= 4:
		_crown(head + Vector2(3, -30), 14.0)


static func _coruja(st: int, step: float) -> void :
	var purple: = Color(0.52, 0.36, 0.7)
	var belly: = Color(0.86, 0.78, 0.92)
	var orange: = Color(1.0, 0.62, 0.15)
	if st >= 3:
		# capa estrelada
		var fl: = sin(_t * 3.0) * 5.0
		_poly(PackedVector2Array([Vector2(-30, -30), Vector2(30, -30), Vector2(54 + fl, 66), Vector2(-54 - fl, 66)]), Color(0.18, 0.2, 0.45), 3.5)
		if not _sil:
			for q in 6:
				_ci.draw_circle(Vector2(-36 + q * 15, 30 + (q % 2) * 18), 2.5, Color(1, 0.95, 0.6))
	_line(Vector2(-10, 50), Vector2(-12 + step * 0.5, 74), orange, 5.0, 2.0)
	_line(Vector2(10, 50), Vector2(12 - step * 0.5, 74), orange, 5.0, 2.0)
	# asas
	var flap: = sin(_t * 5.0) * 6.0
	_ell(Vector2(-40, 10 + flap * 0.5), 16.0, 34.0, purple.darkened(0.12), 4.0)
	_ell(Vector2(40, 10 - flap * 0.5), 16.0, 34.0, purple.darkened(0.12), 4.0)
	_ell(Vector2(0, 14), 40.0, 44.0, purple, 4.5)
	_ell(Vector2(0, 22), 26.0, 30.0, belly, 0.0)
	if not _sil:
		for q in 3:
			_ci.draw_arc(Vector2(-10 + q * 10, 16 + (q % 2) * 10), 6.0, 0.3, PI - 0.3, 6, belly.darkened(0.2), 2.5)
	var head: = Vector2(0, -34)
	_ell(head, 36.0, 30.0, purple, 4.5)
	# olhos grandões
	for sx: float in [-1.0, 1.0]:
		_disc(head + Vector2(sx * 15.0, 0), 14.0, Color(1, 0.92, 0.6), 3.0)
	_eyes(head + Vector2(0, 0), 15.0, 9.0)
	_poly(PackedVector2Array([head + Vector2(-6, 12), head + Vector2(6, 12), head + Vector2(0, 24)]), orange, 2.5)
	if st >= 2:
		# óculos redondos
		for sx: float in [-1.0, 1.0]:
			_ci.draw_arc(head + Vector2(sx * 15.0, 0), 15.0, 0.0, TAU, 20, _c(GOLD if st >= 4 else Color(0.35, 0.3, 0.35)), 3.0, true)
		_line(head + Vector2(-2, -2), head + Vector2(2, -2), INK, 2.5)
	# chapéu de feiticeira
	var hc: = head + Vector2(0, -24)
	_ell(hc, 44.0, 9.0, Color(0.25, 0.2, 0.5), 3.5)
	var tip: = hc + Vector2(16 + sin(_t * 2.0) * 4.0, -62)
	_poly(PackedVector2Array([hc + Vector2(-24, -4), hc + Vector2(24, -4), tip]), Color(0.25, 0.2, 0.5), 3.5)
	if not _sil:
		_ci.draw_line(hc + Vector2(-22, -10), hc + Vector2(22, -10), GOLD if st >= 4 else Color(0.95, 0.75, 0.25), 5.0)
	if st >= 4:
		# lua dourada na ponta do chapéu
		_disc(tip, 9.0, GOLD, 2.5)
		if not _sil:
			_ci.draw_circle(tip + Vector2(4, -2), 7.0, Color(0.25, 0.2, 0.5))
	if st >= 1:
		# varinha com estrela
		var wp: = Vector2(46, -6 + flap)
		_line(wp + Vector2(0, 30), wp + Vector2(10, -20), WOOD, 5.0, 2.0)
		_star(wp + Vector2(11, -26), 10.0, Color(1, 0.9, 0.3), 2.5)
	if st >= 4 and not _sil:
		# faíscas elétricas em volta
		for q in 4:
			var a: = _t * 2.0 + q * TAU / 4.0
			var c: = Vector2(cos(a) * 64.0, -10 + sin(a) * 50.0)
			_ci.draw_polyline(PackedVector2Array([c, c + Vector2(6, 8), c + Vector2(-2, 12), c + Vector2(6, 22)]), Color(0.6, 0.85, 1.0), 3.0, true)


# ---------------------------------------------------------------- loja

const ITEM_IDS: = ["arma_garfo", "arma_bodoque", "arma_abobora", "arma_espiga", "arma_foice", "arma_regador", "arma_sino",
	"arma_pimenta", "gear_chapeu", "gear_botas", "gear_ima", "gear_pena", "gear_ferradura"]


static func item(ci: CanvasItem, item_id: String, rect: Rect2, t: float) -> bool:
	if not item_id in ITEM_IDS and SP.tex("sobrevivente", "i_" + item_id) == null:
		return false
	var k: = minf(rect.size.x, rect.size.y) / 200.0
	if k <= 0.0:
		return true
	_ci = ci
	_t = t
	_sil = false
	_hurt = false
	_b = Transform2D(0.0, Vector2(k, k), 0.0, rect.get_center())
	_tf()
	# brilho de fundo
	var glow: = _item_col(item_id)
	ci.draw_circle(Vector2.ZERO, 82.0, Color(glow, 0.16))
	ci.draw_circle(Vector2.ZERO, 64.0, Color(glow, 0.14))
	_shadow(78.0, 52.0)
	var bob: = sin(t * 2.2) * 4.0
	_b = _b * Transform2D(0.0, Vector2.ONE, 0.0, Vector2(0, bob))
	_tf()
	var spr: = SP.tex("sobrevivente", "i_" + item_id)
	if spr != null:
		SP.draw_fit(ci, spr, Rect2(-78, -78, 156, 156))
		ci.draw_set_transform_matrix(Transform2D.IDENTITY)
		return true
	_art(item_id, t)
	ci.draw_set_transform_matrix(Transform2D.IDENTITY)
	return true


static func _item_col(id: String) -> Color:
	match id:
		"arma_pimenta", "arma_regador":
			return Color(1.0, 0.35, 0.1)
		"arma_sino", "gear_ferradura":
			return GOLD
		"arma_foice":
			return Color(0.6, 0.75, 1.0)
		"gear_pena":
			return Color(1.0, 0.5, 0.3)
	return Color(1.0, 0.9, 0.5)


# ícone das armas novas no HUD/cartas da partida (quadro 100x100 em c)
static func weapon_icon(ci: CanvasItem, id: String, c: Vector2, k: float, t: float) -> void :
	_ci = ci
	_t = t
	_sil = false
	_hurt = false
	_b = Transform2D(0.0, Vector2(k, k) * 0.62, 0.0, c)
	_tf()
	var spr: = SP.tex("sobrevivente", "i_arma_" + id)
	if spr != null:
		SP.draw_fit(ci, spr, Rect2(-80, -80, 160, 160))
		ci.draw_set_transform_matrix(Transform2D.IDENTITY)
		return
	match id:
		"foice":
			_art("arma_foice", t)
		"sino":
			_art("arma_sino", t)
		"pimenta":
			_art("arma_pimenta", t)
	ci.draw_set_transform_matrix(Transform2D.IDENTITY)


static func _art(id: String, t: float) -> void :
	match id:
		"arma_garfo":
			_line(Vector2(-40, 70), Vector2(20, -20), WOOD.lightened(0.15), 12.0, 3.5)
			var h: = Vector2(20, -20)
			var d: = Vector2(0.55, -0.83)
			var sd: = Vector2(0.83, 0.55)
			_line(h - sd * 26.0, h + sd * 26.0, METAL, 9.0, 3.0)
			for q in 3:
				var b: = h + sd * (q - 1) * 22.0
				_line(b, b + d * 58.0, METAL, 7.0, 3.0)
				_ci.draw_circle(b + d * 58.0, 3.0, WHITE)
			_ci.draw_line(h + sd * -20 + d * 10, h + sd * -20 + d * 50, Color(1, 1, 1, 0.8), 2.0)
		"arma_bodoque":
			_pl(PackedVector2Array([Vector2(0, 76), Vector2(0, 10), Vector2(-40, -54)]), WOOD.lightened(0.15), 13.0, 3.5)
			_line(Vector2(0, 10), Vector2(40, -54), WOOD.lightened(0.15), 13.0, 3.5)
			var pull: = sin(t * 3.0) * 8.0
			_pl(PackedVector2Array([Vector2(-40, -54), Vector2(0, -6 + pull), Vector2(40, -54)]), Color(0.9, 0.3, 0.3), 5.0, 1.5)
			_disc(Vector2(0, -14 + pull), 14.0, Color(1.0, 0.84, 0.2), 3.5)
			_ci.draw_circle(Vector2(-4, -18 + pull), 4.0, WHITE)
		"arma_abobora":
			var roll: = t * 2.0
			for q in 3:
				_line(Vector2(-90 + q * 8, -10 + q * 22), Vector2(-60, -10 + q * 22), Color(1, 1, 1, 0.8), 5.0)
			_disc(Vector2(0, 10), 56.0, Color(0.98, 0.55, 0.15), 4.5)
			for q in 3:
				var o: = sin(roll + q * 2.1) * 30.0
				_ci.draw_line(Vector2(o, -40), Vector2(o, 60), Color(0.82, 0.4, 0.08), 4.0)
			_line(Vector2(0, -44), Vector2(10, -68), Color(0.36, 0.6, 0.22), 9.0, 3.0)
			_ci.draw_colored_polygon(PackedVector2Array([Vector2(-24, 0), Vector2(-12, -14), Vector2(-6, 4)]), Color(1, 0.92, 0.35))
			_ci.draw_colored_polygon(PackedVector2Array([Vector2(24, 0), Vector2(12, -14), Vector2(6, 4)]), Color(1, 0.92, 0.35))
			_ci.draw_arc(Vector2(0, 18), 20.0, 0.3, PI - 0.3, 10, Color(1, 0.92, 0.35), 6.0)
		"arma_espiga":
			for q in 3:
				var c: = Vector2(-30 + q * 30, 20 - q * 30)
				_tf(c, -0.8, Vector2.ONE * (0.8 + q * 0.1))
				_poly(PackedVector2Array([Vector2(-22, 0), Vector2(-40, -16), Vector2(-32, 0), Vector2(-40, 16)]), Color(0.36, 0.66, 0.24), 3.0)
				_ell(Vector2.ZERO, 28.0, 13.0, Color(1.0, 0.82, 0.22), 3.5)
				for r in 4:
					_ci.draw_circle(Vector2(-12 + r * 8, -4), 2.8, Color(0.9, 0.6, 0.1))
					_ci.draw_circle(Vector2(-8 + r * 8, 4), 2.8, Color(0.9, 0.6, 0.1))
				_tf()
			_pl(PackedVector2Array([Vector2(-80, 60), Vector2(-50, 50), Vector2(-40, 30)]), Color(1, 1, 1, 0.8), 4.0)
		"arma_foice":
			var a: = t * 5.0
			_tf(Vector2.ZERO, a)
			_line(Vector2(0, 0), Vector2(0, 50), WOOD.lightened(0.1), 10.0, 3.0)
			var blade: = PackedVector2Array()
			for q in 13:
				var u: = q / 12.0
				blade.append(Vector2(-60 * sin(u * PI * 0.8) - 6, -u * 66 + 6))
			for q in 13:
				var u: = 1.0 - q / 12.0
				blade.append(Vector2(-36 * sin(u * PI * 0.8) - 2, -u * 56 + 4))
			_poly(blade, Color(0.82, 0.86, 0.94), 4.0)
			_ci.draw_arc(Vector2(-14, -28), 30.0, PI * 0.8, PI * 1.3, 8, Color(1, 1, 1, 0.8), 3.0)
			_tf()
			for q in 3:
				_ci.draw_arc(Vector2.ZERO, 80.0, a + q * 0.4 - 1.4, a + q * 0.4 - 1.0, 6, Color(0.6, 0.75, 1.0, 0.5), 4.0)
		"arma_regador":
			for q in 6:
				var fl: = fmod(t * 2.0 + q * 0.17, 1.0)
				var p: = Vector2(60 + fl * 40, -40 - fl * 10 + sin(q * 2.0) * 14.0)
				_ci.draw_circle(p, 12.0 * (1.0 - fl) + 3.0, Color(1.0, 0.45 + 0.4 * fl, 0.1, 0.9 - fl * 0.6))
			_line(Vector2(20, -6), Vector2(70, -42), Color(0.75, 0.25, 0.15), 14.0, 3.5)
			var can: = Rect2(-56, -30, 80, 76)
			_ci.draw_rect(can.grow(4.0), INK)
			_ci.draw_rect(can, Color(0.85, 0.3, 0.15))
			_ci.draw_rect(Rect2(-56, -30, 80, 12), Color(0.95, 0.55, 0.25))
			_ci.draw_arc(Vector2(-16, -34), 26.0, PI, TAU, 12, INK, 7.0)
			# chama pintada
			_ci.draw_colored_polygon(PackedVector2Array([Vector2(-36, 34), Vector2(-26, 0), Vector2(-16, 18), Vector2(-8, -6), Vector2(4, 34)]), Color(1, 0.85, 0.2))
		"arma_sino":
			var sw: = sin(t * 4.0) * 0.25
			_tf(Vector2(0, -50), sw)
			_line(Vector2(0, -14), Vector2(0, 4), WOOD, 8.0, 2.5)
			_poly(PackedVector2Array([Vector2(-50, 100), Vector2(-40, 30), Vector2(-26, 6), Vector2(0, 0), Vector2(26, 6), Vector2(40, 30), Vector2(50, 100)]), GOLD, 4.5)
			_ci.draw_line(Vector2(-46, 84), Vector2(46, 84), GOLD.darkened(0.3), 5.0)
			_ci.draw_line(Vector2(-24, 20), Vector2(-30, 70), Color(1, 1, 0.8, 0.8), 4.0)
			_disc(Vector2(0, 108), 11.0, GOLD.darkened(0.35), 3.0)
			_tf()
			for q in 2:
				var u: = fmod(t * 0.9 + q * 0.5, 1.0)
				_ci.draw_arc(Vector2(0, 10), 60.0 + u * 30.0, 0.0, TAU, 32, Color(1, 0.85, 0.3, 0.6 * (1.0 - u)), 4.0)
		"arma_pimenta":
			for q in 7:
				var fl: = fmod(t * 2.5 + q * 0.14, 1.0)
				var p: = Vector2(-50 - fl * 50, -40 - fl * 40 + sin(q * 1.7 + t * 6.0) * 10.0)
				_ci.draw_circle(p, 14.0 * (1.0 - fl) + 4.0, Color(1.0, 0.3 + 0.6 * fl, 0.05, 0.95 - fl * 0.6))
			_tf(Vector2(10, 10), 0.75)
			_poly(PackedVector2Array([Vector2(-60, 0), Vector2(-40, -26), Vector2(30, -28), Vector2(62, -6), Vector2(54, 18), Vector2(-30, 22)]), Color(0.9, 0.12, 0.08), 4.5)
			_ci.draw_line(Vector2(-30, -14), Vector2(30, -18), Color(1, 0.6, 0.5), 5.0)
			_poly(PackedVector2Array([Vector2(56, -12), Vector2(78, -20), Vector2(86, -10), Vector2(70, 6)]), Color(0.3, 0.6, 0.2), 3.5)
			_tf()
			_eyes(Vector2(16, 4), 12.0, 7.0, Vector2(-1, -0.3))
			_ci.draw_line(Vector2(0, -10), Vector2(14, -6), INK, 3.0)
			_ci.draw_line(Vector2(32, -10), Vector2(18, -6), INK, 3.0)
		"gear_chapeu":
			_ell(Vector2(0, 30), 84.0, 22.0, Color(0.6, 0.4, 0.22), 4.5)
			_poly(PackedVector2Array([Vector2(-44, 30), Vector2(44, 30), Vector2(36, -40), Vector2(-36, -40)]), Color(0.7, 0.48, 0.26), 4.5)
			_ci.draw_rect(Rect2(-42, 4, 84, 16), Color(0.85, 0.25, 0.25))
			for q in 3:
				var p: = Vector2(-26 + q * 24, -18 + (q % 2) * 10)
				_ci.draw_rect(Rect2(p, Vector2(14, 12)), Color(0.35, 0.55, 0.85) if q != 1 else Color(0.95, 0.8, 0.3))
				_ci.draw_rect(Rect2(p, Vector2(14, 12)), INK, false, 2.0)
		"gear_botas":
			for sx: float in [-1.0, 1.0]:
				var o: = Vector2(sx * 34.0, 0)
				_poly(PackedVector2Array([o + Vector2(-20, -60), o + Vector2(12, -60), o + Vector2(12, 20), o + Vector2(44 * 0.8, 28),
					o + Vector2(36, 50), o + Vector2(-22, 50)]), Color(0.6, 0.38, 0.22), 4.0)
				_ci.draw_rect(Rect2(o + Vector2(-20, -60), Vector2(32, 14)), STRAW)
				_ci.draw_rect(Rect2(o + Vector2(-22, 44), Vector2(58, 8)), INK)
			for q in 3:
				_ci.draw_line(Vector2(-96, -20 + q * 18), Vector2(-70, -20 + q * 18), Color(1, 1, 1, 0.8), 4.0)
		"gear_ima":
			_ci.draw_arc(Vector2(0, 0), 46.0, PI, TAU, 20, INK, 40.0)
			_ci.draw_arc(Vector2(0, 0), 46.0, PI, TAU, 20, Color(0.85, 0.25, 0.3), 30.0)
			for sx: float in [-1.0, 1.0]:
				_ci.draw_rect(Rect2(sx * 46.0 - 16.0, -2, 32, 44).grow(4.0), INK)
				_ci.draw_rect(Rect2(sx * 46.0 - 14.0, -2, 28, 42), Color(0.85, 0.25, 0.3))
				_ci.draw_rect(Rect2(sx * 46.0 - 14.0, 24, 28, 16), METAL)
			for q in 4:
				var u: = fmod(t * 0.8 + q * 0.25, 1.0)
				var p: = Vector2(-60 + q * 40, 110 - u * 50)
				_disc(p, 7.0, Color(1, 0.84, 0.2), 2.0)
		"gear_pena":
			var sw: = sin(t * 2.0) * 0.15
			_tf(Vector2.ZERO, -0.5 + sw)
			var pts: = PackedVector2Array()
			for q in 16:
				var u: = q / 15.0
				pts.append(Vector2(-24 * sin(u * PI), -80 + u * 150))
			for q in 16:
				var u: = 1.0 - q / 15.0
				pts.append(Vector2(26 * sin(u * PI), -80 + u * 150))
			_poly(pts, Color(1.0, 0.45, 0.2), 4.0)
			_ell(Vector2(0, -20), 14.0, 40.0, Color(1.0, 0.8, 0.3), 0.0)
			_ci.draw_line(Vector2(0, -78), Vector2(0, 90), INK, 4.0)
			for q in 5:
				_ci.draw_line(Vector2(0, -50 + q * 22), Vector2(-18, -40 + q * 22), Color(0.8, 0.25, 0.1), 2.5)
				_ci.draw_line(Vector2(0, -50 + q * 22), Vector2(18, -40 + q * 22), Color(0.8, 0.25, 0.1), 2.5)
			_tf()
			for q in 4:
				var a: = t * 1.5 + q * TAU / 4.0
				_ci.draw_circle(Vector2(cos(a) * 70.0, sin(a) * 40.0), 4.0, Color(1, 0.9, 0.4, 0.9))
		"gear_ferradura":
			_ci.draw_arc(Vector2(0, -6), 52.0, -PI * 1.15, PI * 0.15, 24, INK, 34.0)
			_ci.draw_arc(Vector2(0, -6), 52.0, -PI * 1.15, PI * 0.15, 24, GOLD, 24.0)
			_ci.draw_arc(Vector2(0, -6), 52.0, -PI * 0.95, -PI * 0.55, 10, Color(1, 1, 0.8), 5.0)
			for q in 6:
				var a: = - PI * 1.05 + q * PI * 1.1 / 5.0
				_ci.draw_circle(Vector2(cos(a), sin(a)) * 52.0 + Vector2(0, -6), 4.0, GOLD.darkened(0.4))
			var tw: = 0.5 + 0.5 * sin(t * 5.0)
			_star(Vector2(56, -60), 12.0 + tw * 4.0, Color(1, 1, 0.7), 2.0)
			_star(Vector2(-60, 40), 8.0 + (1.0 - tw) * 3.0, Color(1, 1, 0.7), 2.0)
