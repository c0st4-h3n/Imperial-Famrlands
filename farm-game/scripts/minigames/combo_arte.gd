extends RefCounted

# ============================================================================
# FEIRA DO COMBO — arte em código (Fase 6)
# ============================================================================
#   draw_hero(ci, hid, level, rect, t)     os 7 heróis; o visual muda nos níveis
#       3, 5, 7 e 10 (Prog.look_stage): enfeite, chapéu, traje, coroa + aura.
#       Quadro lógico 200 x 200 centrado no meio do rect, pés em y ~ 84.
#   draw_shop_item(ci, item_id, rect, t)   equipamentos e visuais da loja
#   draw_bencao(ci, id, rect, t)           ícones das bênçãos
#   draw_boss(ci, kind, bob, hurt, t)      chefes novos (coordenadas locais,
#       mesma escala dos antigos em combo.gd: ~150 de largura, pé em y 78)
#   draw_pest(ci, kind, hp, R, t)          lesma, toupeira, formiga (locais)
#   draw_lodo / draw_joaninha              travas novas em cima da peça
#   draw_fx(...)                           efeitos dos poderes
# As funções "locais" não mexem na transformação do CanvasItem; as de quadro
# (herói, item, bênção) usam draw_set_transform e voltam para a identidade.
# ============================================================================

const Ui = preload("res://scripts/game/ui.gd")
const Prog = preload("res://scripts/minigames/prog.gd")
const SPR = preload("res://scripts/minigames/sprites.gd")

const INK: = Color(0.2, 0.1, 0.07)
const WHITE: = Color(1, 1, 1)
const GOLD: = Color(0.98, 0.76, 0.16)
const GOLD2: = Color(1.0, 0.9, 0.45)
const SKIN: = Color(1.0, 0.82, 0.66)


# ---------------------------------------------------------------- ajudantes

static func _ellp(c: Vector2, rx: float, ry: float, rot: = 0.0, n: = 26) -> PackedVector2Array:
	var pts: = PackedVector2Array()
	for k in n:
		var a: = TAU * k / n
		pts.append(c + Vector2(cos(a) * rx, sin(a) * ry).rotated(rot))
	return pts


static func E(ci: CanvasItem, c: Vector2, rx: float, ry: float, col: Color, line: = 3.0, rot: = 0.0) -> void :
	var pts: = _ellp(c, rx, ry, rot)
	ci.draw_colored_polygon(pts, col)
	if line > 0.0:
		pts.append(pts[0])
		ci.draw_polyline(pts, INK, line, true)


static func D(ci: CanvasItem, c: Vector2, r: float, col: Color, line: = 3.0) -> void :
	ci.draw_circle(c, r, col)
	if line > 0.0:
		ci.draw_arc(c, r, 0.0, TAU, 28, INK, line, true)


static func P(ci: CanvasItem, pts: PackedVector2Array, col: Color, line: = 3.0) -> void :
	ci.draw_colored_polygon(pts, col)
	if line > 0.0:
		var o: = pts.duplicate()
		o.append(pts[0])
		ci.draw_polyline(o, INK, line, true)


static func Ln(ci: CanvasItem, a: Vector2, b: Vector2, col: Color, w: float, outline: = 2.5) -> void :
	if outline > 0.0:
		ci.draw_line(a, b, INK, w + outline * 2.0, true)
	ci.draw_line(a, b, col, w, true)


static func eye(ci: CanvasItem, c: Vector2, r: float, t: float, seed_: = 0.0) -> void :
	ci.draw_circle(c, r + 2.0, INK)
	ci.draw_circle(c, r, WHITE)
	var wob: = Vector2(sin(t * 2.6 + seed_), cos(t * 2.1 + seed_ * 1.7)) * r * 0.3
	ci.draw_circle(c + wob, r * 0.5, INK)
	ci.draw_circle(c + wob + Vector2(-r * 0.15, -r * 0.2), r * 0.16, WHITE)


static func smile(ci: CanvasItem, c: Vector2, r: float, w: = 3.0) -> void :
	ci.draw_arc(c, r, 0.25, PI - 0.25, 12, INK, w, true)


static func sparkle(ci: CanvasItem, c: Vector2, r: float, col: = Color(1, 1, 0.85)) -> void :
	ci.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -r), c + Vector2(r * 0.25, -r * 0.25), c + Vector2(r, 0), c + Vector2(r * 0.25, r * 0.25),
		c + Vector2(0, r), c + Vector2(-r * 0.25, r * 0.25), c + Vector2(-r, 0), c + Vector2(-r * 0.25, -r * 0.25)]), col)


static func crown(ci: CanvasItem, c: Vector2, s: float, jewel: = Color(0.9, 0.2, 0.3)) -> void :
	var pts: = PackedVector2Array()
	for p: Vector2 in [Vector2(-30, 14), Vector2(-34, -16), Vector2(-16, -2), Vector2(0, -24), Vector2(16, -2), Vector2(34, -16), Vector2(30, 14)]:
		pts.append(c + p * s)
	P(ci, pts, GOLD, 2.5)
	ci.draw_line(c + Vector2(-30, 6) * s, c + Vector2(30, 6) * s, Color(0.85, 0.55, 0.1), 3.0 * s, true)
	for p: Vector2 in [Vector2(-34, -16), Vector2(0, -24), Vector2(34, -16)]:
		D(ci, c + p * s, 4.5 * s + 1.0, jewel, 1.5)
	D(ci, c + Vector2(0, 2) * s, 5.0 * s, Color(0.3, 0.6, 0.95), 1.5)


static func aura(ci: CanvasItem, t: float, col: = Color(1.0, 0.85, 0.3)) -> void :
	for k in 3:
		var r: = 80.0 + k * 12.0 + 4.0 * sin(t * 3.0 + k)
		ci.draw_arc(Vector2(0, 6), r, 0.0, TAU, 40, Color(col, 0.28 - k * 0.07), 8.0, true)
	for k in 6:
		var a: = t * 0.8 + k * TAU / 6.0
		sparkle(ci, Vector2(cos(a), sin(a)) * 86.0 + Vector2(0, 6), 7.0 + 2.0 * sin(t * 4.0 + k))


static func shadow(ci: CanvasItem, w: = 60.0) -> void :
	ci.draw_colored_polygon(_ellp(Vector2(0, 86), w, 10.0), Color(0, 0, 0, 0.2))


static func _frame(ci: CanvasItem, rect: Rect2, logical: = 200.0) -> bool:
	var s: = minf(rect.size.x, rect.size.y) / logical
	if s <= 0.0:
		return false
	ci.draw_set_transform(rect.get_center(), 0.0, Vector2(s, s))
	return true


static func _end(ci: CanvasItem) -> void :
	ci.draw_set_transform_matrix(Transform2D.IDENTITY)


# ---------------------------------------------------------------- heróis

static func draw_hero(ci: CanvasItem, hid: String, level: int, rect: Rect2, t: float) -> void :
	var sp: = SPR.tex("combo", "h_%s_%d" % [hid, Prog.look_stage(level)])
	if sp != null:
		SPR.hero_box(ci, sp, rect, t)
		return
	if not _frame(ci, rect):
		return
	var s: = Prog.look_stage(level)
	var bob: = sin(t * 2.6) * 3.0
	if s >= 4:
		aura(ci, t, Color(0.6, 0.85, 1.0) if hid == "pato" else Color(1.0, 0.85, 0.3))
	shadow(ci)
	match hid:
		"galinha":
			_galinha(ci, s, bob, t)
		"vaca":
			_vaca(ci, s, bob, t)
		"porco":
			_porco(ci, s, bob, t)
		"abelha":
			_abelha(ci, s, bob, t)
		"coelho":
			_coelho(ci, s, bob, t)
		"pato":
			_pato(ci, s, bob, t)
		"imperador":
			_imperador(ci, s, bob, t)
		_:
			_galinha(ci, s, bob, t)
	_end(ci)


static func _galinha(ci: CanvasItem, s: int, bob: float, t: float) -> void :
	var feather: = Color(0.99, 0.98, 0.94)
	# pernas
	for sx: float in [-16.0, 16.0]:
		Ln(ci, Vector2(sx, 60), Vector2(sx, 84), Color(1.0, 0.62, 0.12), 5.0, 2.0)
		Ln(ci, Vector2(sx, 84), Vector2(sx + 12, 86), Color(1.0, 0.62, 0.12), 4.0, 2.0)
	# rabo
	for k in 3:
		E(ci, Vector2(-54, 4 + bob - k * 10), 18.0, 8.0, feather.darkened(0.06 * k), 2.5, -0.7 - k * 0.3)
	E(ci, Vector2(0, 30 + bob), 56.0, 46.0, feather)
	if s >= 3:
		# cinturão de ovos-bomba
		ci.draw_line(Vector2(-48, 6 + bob), Vector2(40, 60 + bob), INK, 12.0, true)
		ci.draw_line(Vector2(-48, 6 + bob), Vector2(40, 60 + bob), Color(0.55, 0.32, 0.15), 8.0, true)
		for k in 4:
			var p: = Vector2(-36 + k * 22, 14 + k * 13.5 + bob)
			E(ci, p, 7.0, 9.0, Color(0.25, 0.25, 0.3), 2.0)
			ci.draw_line(p + Vector2(0, -9), p + Vector2(3, -14), Color(0.5, 0.35, 0.2), 2.0)
			ci.draw_circle(p + Vector2(3, -15), 2.5 + sin(t * 18.0 + k), Color(1.0, 0.6, 0.1))
	# asa
	E(ci, Vector2(-26, 34 + bob), 22.0, 16.0, feather.darkened(0.08), 3.0, -0.4 + 0.15 * sin(t * 6.0))
	# cabeça
	var hc: = Vector2(16, -30 + bob)
	var comb: = GOLD if s >= 4 else Color(0.92, 0.18, 0.16)
	for k in 3:
		D(ci, hc + Vector2(-12 + k * 12, -30 - (4 if k == 1 else 0)), 9.0 + (2 if k == 1 else 0), comb, 2.5)
	D(ci, hc, 30.0, feather)
	if s >= 1:
		# lenço vermelho de bolinhas
		P(ci, PackedVector2Array([hc + Vector2(-26, 18), hc + Vector2(24, 20), hc + Vector2(-2, 46)]), Color(0.88, 0.16, 0.18), 2.5)
		for q: Vector2 in [Vector2(-10, 24), Vector2(6, 26), Vector2(-2, 36)]:
			ci.draw_circle(hc + q, 2.5, WHITE)
	# bico e barbela
	P(ci, PackedVector2Array([hc + Vector2(20, -4), hc + Vector2(44, 4), hc + Vector2(20, 12)]), Color(1.0, 0.65, 0.1), 2.5)
	E(ci, hc + Vector2(24, 20), 6.0, 9.0, Color(0.92, 0.2, 0.18), 2.0)
	eye(ci, hc + Vector2(-4, -6), 9.0, t, 0.3)
	eye(ci, hc + Vector2(14, -8), 8.0, t, 2.1)
	if s >= 2:
		# capacete de aviador + óculos
		ci.draw_arc(hc + Vector2(0, -2), 31.0, PI + 0.15, TAU - 0.15, 16, INK, 13.0, true)
		ci.draw_arc(hc + Vector2(0, -2), 31.0, PI + 0.15, TAU - 0.15, 16, Color(0.55, 0.32, 0.16), 9.0, true)
		for gx: float in [-12.0, 10.0]:
			D(ci, hc + Vector2(gx, -24), 8.0, Color(0.6, 0.85, 1.0, 0.85), 2.5)
		ci.draw_line(hc + Vector2(-4, -24), hc + Vector2(2, -24), INK, 2.5)
	if s >= 4:
		crown(ci, hc + Vector2(0, -48), 0.55)
		var eg: = Vector2(50, 70)
		E(ci, eg, 12.0, 15.0, GOLD, 2.5)
		sparkle(ci, eg + Vector2(8, -12), 6.0)


static func _vaca(ci: CanvasItem, s: int, bob: float, t: float) -> void :
	var wh: = Color(0.98, 0.97, 0.95)
	var spot: = Color(0.18, 0.16, 0.2)
	for sx: float in [-34.0, -12.0, 12.0, 34.0]:
		Ln(ci, Vector2(sx, 56), Vector2(sx, 82), wh, 11.0, 2.5)
		ci.draw_rect(Rect2(sx - 7, 78, 14, 8), spot)
	ci.draw_line(Vector2(56, 24 + bob), Vector2(74, 50 + bob), INK, 4.0, true)
	D(ci, Vector2(75, 52 + bob), 6.0, spot, 2.0)
	E(ci, Vector2(0, 32 + bob), 66.0, 40.0, wh)
	E(ci, Vector2(-30, 22 + bob), 16.0, 12.0, spot, 0.0, 0.4)
	E(ci, Vector2(22, 44 + bob), 13.0, 10.0, spot, 0.0, -0.3)
	E(ci, Vector2(40, 16 + bob), 8.0, 7.0, spot, 0.0)
	E(ci, Vector2(0, 66 + bob), 14.0, 8.0, Color(1.0, 0.7, 0.75), 2.0)
	if s >= 3:
		# baldinho de leite pendurado
		var bk: = Vector2(-62, 40 + bob)
		ci.draw_arc(bk + Vector2(0, -12), 14.0, PI, TAU, 10, INK, 3.0, true)
		P(ci, PackedVector2Array([bk + Vector2(-14, -10), bk + Vector2(14, -10), bk + Vector2(10, 16), bk + Vector2(-10, 16)]), Color(0.75, 0.78, 0.82), 2.5)
		E(ci, bk + Vector2(0, -10), 14.0, 4.0, WHITE, 2.0)
	var hc: = Vector2(0, -32 + bob)
	var horn: = GOLD if s >= 4 else Color(0.95, 0.9, 0.75)
	for sx: float in [-1.0, 1.0]:
		P(ci, PackedVector2Array([hc + Vector2(22 * sx, -22), hc + Vector2(42 * sx, -44), hc + Vector2(30 * sx, -18)]), horn, 2.5)
		E(ci, hc + Vector2(40 * sx, -8), 14.0, 7.0, wh, 2.5, 0.3 * sx)
	E(ci, hc, 36.0, 32.0, wh)
	E(ci, hc + Vector2(-16, -14), 10.0, 8.0, spot, 0.0)
	E(ci, hc + Vector2(0, 16), 26.0, 16.0, Color(1.0, 0.72, 0.76), 2.5)
	ci.draw_circle(hc + Vector2(-9, 16), 3.5, INK)
	ci.draw_circle(hc + Vector2(9, 16), 3.5, INK)
	eye(ci, hc + Vector2(-13, -6), 8.0, t, 0.6)
	eye(ci, hc + Vector2(13, -6), 8.0, t, 2.4)
	if s >= 1:
		# coleira com sino
		ci.draw_arc(hc + Vector2(0, 10), 30.0, 0.5, PI - 0.5, 14, Color(0.85, 0.2, 0.18), 6.0, true)
		var bc: = hc + Vector2(0, 40)
		P(ci, PackedVector2Array([bc + Vector2(-9, -6), bc + Vector2(9, -6), bc + Vector2(12, 8), bc + Vector2(-12, 8)]), GOLD, 2.5)
		ci.draw_circle(bc + Vector2(0, 10), 3.0, INK)
	if s >= 2 and s < 4:
		# chapéu de palha com flor
		E(ci, hc + Vector2(0, -30), 46.0, 9.0, Color(0.97, 0.82, 0.4), 2.5)
		P(ci, PackedVector2Array([hc + Vector2(-22, -30), hc + Vector2(22, -30), hc + Vector2(16, -52), hc + Vector2(-16, -52)]), Color(0.97, 0.82, 0.4), 2.5)
		ci.draw_rect(Rect2(hc + Vector2(-21, -38), Vector2(42, 6)), Color(0.3, 0.55, 0.9))
		for k in 5:
			var a: = k * TAU / 5.0 + t
			D(ci, hc + Vector2(18, -40) + Vector2(cos(a), sin(a)) * 6.0, 4.0, Color(1.0, 0.55, 0.7), 1.5)
		D(ci, hc + Vector2(18, -40), 3.5, GOLD, 1.5)
	if s >= 4:
		crown(ci, hc + Vector2(0, -44), 0.6)


static func _porco(ci: CanvasItem, s: int, bob: float, t: float) -> void :
	var pink: = Color(0.98, 0.68, 0.74)
	if s >= 4:
		ci.draw_circle(Vector2(0, 30 + bob), 64.0, Color(1.0, 0.85, 0.3, 0.3 + 0.1 * sin(t * 4.0)))
	for sx: float in [-26.0, 26.0]:
		Ln(ci, Vector2(sx, 60), Vector2(sx, 82), pink.darkened(0.08), 13.0, 2.5)
		ci.draw_rect(Rect2(sx - 7, 78, 14, 8), Color(0.45, 0.3, 0.25))
	ci.draw_arc(Vector2(62, 22 + bob), 9.0, -PI * 0.5, PI * 1.3, 12, INK, 6.0, true)
	ci.draw_arc(Vector2(62, 22 + bob), 9.0, -PI * 0.5, PI * 1.3, 12, pink, 3.0, true)
	E(ci, Vector2(0, 32 + bob), 62.0, 48.0, pink)
	if s >= 1:
		# babador
		P(ci, PackedVector2Array([Vector2(-30, 4 + bob), Vector2(30, 4 + bob), Vector2(22, 46 + bob), Vector2(-22, 46 + bob)]), WHITE, 2.5)
		ci.draw_line(Vector2(-24, 40 + bob), Vector2(24, 40 + bob), Color(0.9, 0.25, 0.25), 3.0)
		ci.draw_circle(Vector2(-8, 24 + bob), 3.0, Color(0.9, 0.3, 0.2, 0.7))
	if s >= 3:
		# garfo e faca
		Ln(ci, Vector2(-70, 60 + bob), Vector2(-62, 0 + bob), Color(0.75, 0.78, 0.82), 4.0, 2.0)
		for k in 3:
			Ln(ci, Vector2(-66 + k * 4, 0 + bob), Vector2(-68 + k * 4, -14 + bob), Color(0.75, 0.78, 0.82), 2.0, 1.5)
		Ln(ci, Vector2(68, 60 + bob), Vector2(66, 20 + bob), Color(0.55, 0.35, 0.2), 5.0, 2.0)
		P(ci, PackedVector2Array([Vector2(62, 22 + bob), Vector2(70, 22 + bob), Vector2(74, -12 + bob), Vector2(64, -8 + bob)]), Color(0.8, 0.82, 0.86), 2.0)
	var hc: = Vector2(0, -26 + bob)
	for sx: float in [-1.0, 1.0]:
		P(ci, PackedVector2Array([hc + Vector2(18 * sx, -30), hc + Vector2(40 * sx, -46), hc + Vector2(36 * sx, -18)]), pink.darkened(0.08), 2.5)
	D(ci, hc, 38.0, pink)
	E(ci, hc + Vector2(0, 10), 18.0, 13.0, pink.darkened(0.15), 2.5)
	ci.draw_circle(hc + Vector2(-6, 10), 3.5, INK)
	ci.draw_circle(hc + Vector2(6, 10), 3.5, INK)
	eye(ci, hc + Vector2(-15, -12), 8.0, t, 0.2)
	eye(ci, hc + Vector2(15, -12), 8.0, t, 1.9)
	smile(ci, hc + Vector2(0, 18), 12.0)
	if s >= 2 and s < 4:
		# chapéu de cozinheiro
		ci.draw_rect(Rect2(hc + Vector2(-20, -48), Vector2(40, 14)), WHITE)
		ci.draw_rect(Rect2(hc + Vector2(-20, -48), Vector2(40, 14)), INK, false, 2.5)
		for k in 3:
			D(ci, hc + Vector2(-16 + k * 16, -58 - (6 if k == 1 else 0)), 14.0, WHITE, 2.5)
	if s >= 4:
		crown(ci, hc + Vector2(0, -46), 0.6)


static func _abelha(ci: CanvasItem, s: int, bob: float, t: float) -> void :
	var yel: = Color(1.0, 0.82, 0.18)
	var fly: = sin(t * 4.0) * 6.0
	var b2: = bob + fly
	# asas (tremem)
	var wa: = 0.3 * sin(t * 30.0)
	var wcol: = Color(0.85, 0.95, 1.0, 0.7) if s < 4 else Color(1.0, 0.95, 0.6, 0.8)
	for sx: float in [-1.0, 1.0]:
		E(ci, Vector2(22 * sx, -20 + b2), 30.0, 16.0, wcol, 2.0, (-0.7 + wa) * sx)
		E(ci, Vector2(18 * sx, -2 + b2), 20.0, 11.0, wcol, 2.0, (-0.2 + wa) * sx)
	# ferrão
	P(ci, PackedVector2Array([Vector2(-6, 62 + b2), Vector2(6, 62 + b2), Vector2(0, 80 + b2)]), INK, 0.0)
	E(ci, Vector2(0, 30 + b2), 40.0, 36.0, yel)
	for k in 3:
		var y: = 14.0 + k * 14.0 + b2
		var w: = sqrt(maxf(0.0, 1.0 - pow((y - 30 - b2) / 36.0, 2))) * 38.0
		ci.draw_line(Vector2(-w, y), Vector2(w, y), INK if s < 3 else Color(0.75, 0.5, 0.05), 7.0, true)
	if s >= 3:
		# armadura de mel: placas douradas brilhando
		for k in 2:
			sparkle(ci, Vector2(-14 + k * 28, 24 + k * 10 + b2), 5.0)
		# varinha de mel
		Ln(ci, Vector2(46, 50 + b2), Vector2(58, 0 + b2), Color(0.7, 0.45, 0.2), 4.0, 2.0)
		E(ci, Vector2(58, -6 + b2), 9.0, 12.0, Color(1.0, 0.7, 0.1), 2.5)
	if s >= 1:
		# cestinhas de pólen nas perninhas
		for sx: float in [-1.0, 1.0]:
			Ln(ci, Vector2(20 * sx, 56 + b2), Vector2(28 * sx, 72 + b2), INK, 3.0, 0.0)
			D(ci, Vector2(30 * sx, 74 + b2), 7.0, Color(1.0, 0.6, 0.1), 2.0)
	var hc: = Vector2(0, -36 + b2)
	for sx: float in [-1.0, 1.0]:
		ci.draw_line(hc + Vector2(8 * sx, -24), hc + Vector2(20 * sx, -46), INK, 3.0, true)
		D(ci, hc + Vector2(20 * sx, -46), 5.0, INK if s < 4 else GOLD, 1.5)
	D(ci, hc, 28.0, yel)
	eye(ci, hc + Vector2(-10, -4), 9.0, t, 0.8)
	eye(ci, hc + Vector2(10, -4), 9.0, t, 2.8)
	smile(ci, hc + Vector2(0, 8), 9.0)
	ci.draw_circle(hc + Vector2(-18, 8), 4.0, Color(1.0, 0.55, 0.5, 0.6))
	ci.draw_circle(hc + Vector2(18, 8), 4.0, Color(1.0, 0.55, 0.5, 0.6))
	if s >= 2 and s < 4:
		# chapéu de flor (margarida)
		for k in 8:
			var a: = k * TAU / 8.0
			E(ci, hc + Vector2(0, -30) + Vector2(cos(a), sin(a) * 0.6) * 14.0, 8.0, 5.0, WHITE, 1.5, a)
		D(ci, hc + Vector2(0, -30), 7.0, Color(1.0, 0.6, 0.1), 2.0)
	if s >= 4:
		crown(ci, hc + Vector2(0, -36), 0.5, Color(0.95, 0.4, 0.7))


static func _coelho(ci: CanvasItem, s: int, bob: float, t: float) -> void :
	var fur: = Color(0.9, 0.9, 0.93)
	var hop: = absf(sin(t * 3.0)) * 6.0
	var b2: = bob - hop
	if s >= 3:
		# capa vermelha
		P(ci, PackedVector2Array([Vector2(-30, -2 + b2), Vector2(30, -2 + b2), Vector2(56, 78), Vector2(-56, 78)]), Color(0.82, 0.16, 0.22), 3.0)
		ci.draw_line(Vector2(-50, 74), Vector2(50, 74), GOLD, 4.0)
	for sx: float in [-1.0, 1.0]:
		E(ci, Vector2(22 * sx, 78), 20.0, 9.0, fur, 2.5)
	E(ci, Vector2(0, 40 + b2), 40.0, 42.0, fur)
	E(ci, Vector2(0, 48 + b2), 22.0, 26.0, WHITE, 0.0)
	D(ci, Vector2(-40, 52 + b2), 10.0, WHITE, 2.5)
	var hc: = Vector2(0, -18 + b2)
	# orelhas (uma caída)
	E(ci, hc + Vector2(-14, -50), 10.0, 30.0, fur, 2.5, -0.15)
	E(ci, hc + Vector2(-14, -50), 5.0, 22.0, Color(1.0, 0.7, 0.75), 0.0, -0.15)
	E(ci, hc + Vector2(26, -36), 10.0, 30.0, fur, 2.5, 0.9 + 0.1 * sin(t * 3.0))
	E(ci, hc + Vector2(26, -36), 5.0, 22.0, Color(1.0, 0.7, 0.75), 0.0, 0.9 + 0.1 * sin(t * 3.0))
	D(ci, hc, 32.0, fur)
	eye(ci, hc + Vector2(-12, -6), 9.0, t, 1.0)
	eye(ci, hc + Vector2(12, -6), 9.0, t, 3.0)
	P(ci, PackedVector2Array([hc + Vector2(-5, 6), hc + Vector2(5, 6), hc + Vector2(0, 11)]), Color(1.0, 0.5, 0.6), 1.5)
	ci.draw_rect(Rect2(hc + Vector2(-6, 14), Vector2(12, 10)), WHITE)
	ci.draw_rect(Rect2(hc + Vector2(-6, 14), Vector2(12, 10)), INK, false, 2.0)
	ci.draw_line(hc + Vector2(0, 14), hc + Vector2(0, 24), INK, 1.5)
	for sx: float in [-1.0, 1.0]:
		for k in 2:
			ci.draw_line(hc + Vector2(10 * sx, 10 + k * 4), hc + Vector2(30 * sx, 6 + k * 8), INK, 1.5, true)
	if s >= 1:
		# cachecol azul
		ci.draw_arc(hc + Vector2(0, 14), 26.0, 0.4, PI - 0.4, 14, INK, 12.0, true)
		ci.draw_arc(hc + Vector2(0, 14), 26.0, 0.4, PI - 0.4, 14, Color(0.3, 0.55, 0.95), 8.0, true)
		P(ci, PackedVector2Array([hc + Vector2(14, 34), hc + Vector2(24, 34), hc + Vector2(30, 58), hc + Vector2(18, 58)]), Color(0.3, 0.55, 0.95), 2.5)
	if s >= 2 and s < 4:
		# cartola de mágico
		E(ci, hc + Vector2(-2, -28), 30.0, 7.0, Color(0.15, 0.13, 0.18), 2.5)
		P(ci, PackedVector2Array([hc + Vector2(-20, -28), hc + Vector2(16, -28), hc + Vector2(14, -66), hc + Vector2(-18, -66)]), Color(0.15, 0.13, 0.18), 2.5)
		ci.draw_rect(Rect2(hc + Vector2(-19, -38), Vector2(35, 7)), Color(0.85, 0.2, 0.25))
		sparkle(ci, hc + Vector2(24, -60), 6.0 + 2.0 * sin(t * 5.0))
	if s >= 4:
		crown(ci, hc + Vector2(0, -38), 0.5)
		# cetro de cenoura dourada
		Ln(ci, Vector2(52, 74), Vector2(60, 10 + b2), GOLD, 5.0, 2.0)
		P(ci, PackedVector2Array([Vector2(52, 12 + b2), Vector2(68, 12 + b2), Vector2(60, -16 + b2)]), Color(1.0, 0.55, 0.12), 2.5)
		sparkle(ci, Vector2(66, -18 + b2), 6.0)


static func _pato(ci: CanvasItem, s: int, bob: float, t: float) -> void :
	var body: = Color(0.98, 0.98, 0.95)
	var coat: = Color(1.0, 0.85, 0.15)
	if s >= 4:
		# nuvem de trovão
		for k in 4:
			D(ci, Vector2(-30 + k * 20, -92 + (6 if k % 2 == 0 else 0)), 16.0, Color(0.55, 0.58, 0.68), 2.0)
		if fmod(t, 1.6) < 0.25:
			Ln(ci, Vector2(-4, -80), Vector2(-14, -60), GOLD2, 4.0, 1.5)
			Ln(ci, Vector2(-14, -60), Vector2(2, -64), GOLD2, 4.0, 1.5)
			Ln(ci, Vector2(2, -64), Vector2(-8, -44), GOLD2, 4.0, 1.5)
	if s >= 3:
		# guarda-chuva
		Ln(ci, Vector2(58, 76), Vector2(58, -36), Color(0.4, 0.3, 0.25), 4.0, 2.0)
		ci.draw_arc(Vector2(52, 76), 6.0, 0.0, PI, 8, INK, 3.0, true)
		var pts: = PackedVector2Array()
		for k in 13:
			var a: = PI + PI * k / 12.0
			pts.append(Vector2(58, -36) + Vector2(cos(a) * 44.0, sin(a) * 30.0))
		P(ci, pts, Color(0.25, 0.55, 0.95), 3.0)
		for k in 3:
			ci.draw_line(Vector2(58, -36), Vector2(58 - 30 + k * 30, -36 - 30 * sin(PI * (0.25 + k * 0.25))), INK, 1.5, true)
	for sx: float in [-14.0, 14.0]:
		Ln(ci, Vector2(sx, 60), Vector2(sx, 80), Color(1.0, 0.6, 0.1), 5.0, 2.0)
		P(ci, PackedVector2Array([Vector2(sx - 8, 86), Vector2(sx + 14, 86), Vector2(sx + 2, 78)]), Color(1.0, 0.6, 0.1), 2.0)
	E(ci, Vector2(-4, 32 + bob), 52.0, 38.0, coat if s >= 1 else body)
	P(ci, PackedVector2Array([Vector2(-54, 20 + bob), Vector2(-74, 8 + bob), Vector2(-56, 34 + bob)]), coat if s >= 1 else body, 2.5)
	if s >= 1:
		for k in 3:
			D(ci, Vector2(10, 12 + k * 16 + bob), 3.5, Color(0.2, 0.4, 0.85), 1.5)
		ci.draw_line(Vector2(4, 0 + bob), Vector2(4, 68 + bob), Color(0.85, 0.65, 0.05), 2.5)
	E(ci, Vector2(-20, 34 + bob), 22.0, 14.0, (coat if s >= 1 else body).darkened(0.07), 2.5, -0.3 + 0.2 * sin(t * 5.0))
	var hc: = Vector2(10, -26 + bob)
	D(ci, hc, 30.0, body)
	E(ci, hc + Vector2(28, 8), 22.0, 9.0, Color(1.0, 0.62, 0.12), 2.5)
	ci.draw_line(hc + Vector2(10, 8), hc + Vector2(48, 8), Color(0.85, 0.45, 0.05), 2.0, true)
	eye(ci, hc + Vector2(-6, -8), 9.0, t, 0.4)
	eye(ci, hc + Vector2(12, -10), 8.0, t, 2.2)
	if s >= 2 and s < 4:
		# chapéu de chuva (sueste)
		var pts: = PackedVector2Array()
		for k in 13:
			var a: = PI + PI * k / 12.0
			pts.append(hc + Vector2(0, -18) + Vector2(cos(a) * 30.0, sin(a) * 22.0))
		P(ci, pts, coat, 2.5)
		E(ci, hc + Vector2(-4, -16), 42.0, 8.0, coat, 2.5, 0.12)
	if s >= 4:
		crown(ci, hc + Vector2(0, -40), 0.55)


static func _imperador(ci: CanvasItem, s: int, bob: float, t: float) -> void :
	var robe: = Color(0.55, 0.2, 0.62)
	if s >= 3:
		# capa de arminho
		P(ci, PackedVector2Array([Vector2(-40, -10 + bob), Vector2(40, -10 + bob), Vector2(70, 82), Vector2(-70, 82)]), Color(0.82, 0.12, 0.2), 3.0)
		ci.draw_rect(Rect2(-70, 70, 140, 12), WHITE)
		for k in 6:
			ci.draw_circle(Vector2(-58 + k * 23, 76), 2.5, INK)
	for sx: float in [-16.0, 16.0]:
		E(ci, Vector2(sx, 80), 14.0, 7.0, Color(0.35, 0.2, 0.15), 2.5)
	E(ci, Vector2(0, 36 + bob), 54.0, 48.0, robe)
	ci.draw_line(Vector2(0, -4 + bob), Vector2(0, 82), GOLD, 4.0)
	ci.draw_rect(Rect2(-48, 44 + bob, 96, 10), GOLD)
	ci.draw_rect(Rect2(-48, 44 + bob, 96, 10), INK, false, 2.0)
	if s >= 1:
		# medalha
		P(ci, PackedVector2Array([Vector2(-26, 4 + bob), Vector2(-18, 4 + bob), Vector2(-16, 20 + bob), Vector2(-28, 20 + bob)]), Color(0.2, 0.45, 0.9), 2.0)
		D(ci, Vector2(-22, 26 + bob), 8.0, GOLD, 2.5)
		sparkle(ci, Vector2(-22, 26 + bob), 4.0, WHITE)
	# mãos
	D(ci, Vector2(-50, 40 + bob), 10.0, SKIN, 2.5)
	D(ci, Vector2(50, 40 + bob), 10.0, SKIN, 2.5)
	if s >= 4:
		# cetro
		Ln(ci, Vector2(56, 80), Vector2(52, -20 + bob), GOLD, 6.0, 2.0)
		D(ci, Vector2(52, -26 + bob), 10.0, Color(0.9, 0.2, 0.35), 2.5)
		sparkle(ci, Vector2(58, -34 + bob), 7.0)
	var hc: = Vector2(0, -30 + bob)
	D(ci, hc, 32.0, SKIN)
	E(ci, hc + Vector2(-30, 0), 6.0, 9.0, SKIN, 2.5)
	E(ci, hc + Vector2(30, 0), 6.0, 9.0, SKIN, 2.5)
	ci.draw_circle(hc + Vector2(-18, 10), 6.0, Color(1.0, 0.55, 0.5, 0.5))
	ci.draw_circle(hc + Vector2(18, 10), 6.0, Color(1.0, 0.55, 0.5, 0.5))
	eye(ci, hc + Vector2(-11, -6), 6.5, t, 0.5)
	eye(ci, hc + Vector2(11, -6), 6.5, t, 2.6)
	ci.draw_line(hc + Vector2(-18, -16), hc + Vector2(-5, -14), INK, 4.0, true)
	ci.draw_line(hc + Vector2(18, -16), hc + Vector2(5, -14), INK, 4.0, true)
	D(ci, hc + Vector2(0, 4), 6.0, SKIN.darkened(0.1), 2.0)
	# bigodão
	var tw: = sin(t * 3.0) * 0.12
	for sx: float in [-1.0, 1.0]:
		E(ci, hc + Vector2(14 * sx, 13), 16.0, 6.5, Color(0.4, 0.25, 0.15), 2.5, (0.25 + tw) * sx)
		ci.draw_circle(hc + Vector2(30 * sx, 8), 4.0, Color(0.4, 0.25, 0.15))
	if s >= 2:
		crown(ci, hc + Vector2(0, -34), 0.75 if s >= 4 else 0.62)
	else:
		# tiara simples
		ci.draw_arc(hc, 30.0, PI + 0.6, TAU - 0.6, 12, INK, 9.0, true)
		ci.draw_arc(hc, 30.0, PI + 0.6, TAU - 0.6, 12, GOLD, 5.0, true)
		D(ci, hc + Vector2(0, -30), 4.0, Color(0.9, 0.2, 0.3), 1.5)


# Herói gigante pulando no meio do tabuleiro quando solta o poder.
static func draw_hero_pop(ci: CanvasItem, hid: String, level: int, p: Vector2, u: float, t: float) -> void :
	var k: = sin(clampf(u, 0.0, 1.0) * PI)
	if k <= 0.02:
		return
	for j in 12:
		var a: = j * TAU / 12.0 + t
		ci.draw_line(p + Vector2(cos(a), sin(a)) * 60.0 * k, p + Vector2(cos(a), sin(a)) * 190.0 * k, Color(1, 0.9, 0.4, 0.4 * k), 10.0, true)
	ci.draw_circle(p, 110.0 * k, Color(1, 0.95, 0.7, 0.45 * k))
	draw_hero(ci, hid, level, Rect2(p - Vector2(120, 130) * k, Vector2(240, 240) * k), t)


# ---------------------------------------------------------------- chefes novos

static func draw_boss(ci: CanvasItem, kind: String, bob: float, hurt: bool, t: float) -> void :
	match kind:
		"rato_rei":
			var fur: = Color(0.6, 0.58, 0.62) if not hurt else Color(0.85, 0.45, 0.45)
			ci.draw_arc(Vector2(60, 50), 30.0, -PI * 0.6, PI * 0.5, 14, INK, 7.0, true)
			ci.draw_arc(Vector2(60, 50), 30.0, -PI * 0.6, PI * 0.5, 14, Color(1.0, 0.7, 0.75), 4.0, true)
			# capa de queijo
			P(ci, PackedVector2Array([Vector2(-52, 0 + bob), Vector2(52, 0 + bob), Vector2(70, 74), Vector2(-70, 74)]), Color(1.0, 0.82, 0.25), 3.0)
			for q: Vector2 in [Vector2(-40, 50), Vector2(30, 40), Vector2(-6, 64), Vector2(48, 66)]:
				E(ci, q, 7.0, 5.0, Color(0.9, 0.65, 0.1), 0.0)
			E(ci, Vector2(0, 32 + bob), 44.0, 40.0, fur)
			for sx: float in [-1.0, 1.0]:
				D(ci, Vector2(40 * sx, -56 + bob), 22.0, fur)
				D(ci, Vector2(40 * sx, -56 + bob), 13.0, Color(1.0, 0.7, 0.78), 0.0)
			E(ci, Vector2(0, -24 + bob), 44.0, 36.0, fur)
			E(ci, Vector2(0, -4 + bob), 22.0, 16.0, fur.lightened(0.2), 2.5)
			D(ci, Vector2(0, -14 + bob), 7.0, Color(1.0, 0.5, 0.6), 2.0)
			ci.draw_rect(Rect2(-8, 8 + bob, 16, 14), WHITE)
			ci.draw_rect(Rect2(-8, 8 + bob, 16, 14), INK, false, 2.0)
			ci.draw_line(Vector2(0, 8 + bob), Vector2(0, 22 + bob), INK, 2.0)
			for sx: float in [-1.0, 1.0]:
				for k in 3:
					ci.draw_line(Vector2(14 * sx, -8 + k * 5 + bob), Vector2(52 * sx, -16 + k * 10 + bob), INK, 2.0, true)
			eye(ci, Vector2(-16, -34 + bob), 11.0, t, 0.0)
			eye(ci, Vector2(16, -34 + bob), 11.0, t, 2.0)
			ci.draw_line(Vector2(-30, -50 + bob), Vector2(-6, -44 + bob), INK, 5.0, true)
			ci.draw_line(Vector2(30, -50 + bob), Vector2(6, -44 + bob), INK, 5.0, true)
			crown(ci, Vector2(10, -66 + bob), 0.8)
			# cetro de queijo
			Ln(ci, Vector2(-62, 70), Vector2(-56, -10 + bob), Color(0.55, 0.35, 0.2), 5.0, 2.0)
			P(ci, PackedVector2Array([Vector2(-72, -10 + bob), Vector2(-40, -10 + bob), Vector2(-56, -36 + bob)]), Color(1.0, 0.82, 0.25), 2.5)
		"formiga_rainha":
			var red: = Color(0.78, 0.22, 0.16) if not hurt else Color(0.95, 0.45, 0.4)
			for k in 3:
				for sx: float in [-1.0, 1.0]:
					var y0: = 20.0 + k * 14.0 + bob
					ci.draw_polyline(PackedVector2Array([Vector2(14 * sx, y0), Vector2(46 * sx, y0 - 10), Vector2(60 * sx, y0 + 30 + sin(t * 8.0 + k) * 4.0)]), INK, 4.0, true)
			for sx: float in [-1.0, 1.0]:
				E(ci, Vector2(30 * sx, -6 + bob), 30.0, 12.0, Color(0.85, 0.95, 1.0, 0.6), 2.0, (-0.5 + 0.15 * sin(t * 20.0)) * sx)
			E(ci, Vector2(0, 52 + bob), 40.0, 30.0, red)
			for k in 3:
				ci.draw_arc(Vector2(0, 40 + k * 10 + bob), 30.0 - k * 4.0, 0.3, PI - 0.3, 10, red.darkened(0.3), 2.5, true)
			E(ci, Vector2(0, 14 + bob), 20.0, 16.0, red)
			var hc: = Vector2(0, -28 + bob)
			for sx: float in [-1.0, 1.0]:
				ci.draw_polyline(PackedVector2Array([hc + Vector2(10 * sx, -22), hc + Vector2(26 * sx, -52), hc + Vector2(40 * sx, -56)]), INK, 3.5, true)
				D(ci, hc + Vector2(40 * sx, -56), 5.0, red, 1.5)
			D(ci, hc, 30.0, red)
			eye(ci, hc + Vector2(-11, -4), 10.0, t, 0.3)
			eye(ci, hc + Vector2(11, -4), 10.0, t, 2.3)
			for sx: float in [-1.0, 1.0]:
				P(ci, PackedVector2Array([hc + Vector2(6 * sx, 18), hc + Vector2(18 * sx, 30), hc + Vector2(4 * sx, 28)]), INK, 0.0)
			# tiara de rainha
			var tp: = PackedVector2Array()
			for q: Vector2 in [Vector2(-22, -20), Vector2(-14, -36), Vector2(-6, -24), Vector2(0, -42), Vector2(6, -24), Vector2(14, -36), Vector2(22, -20)]:
				tp.append(hc + q)
			P(ci, tp, GOLD, 2.5)
			D(ci, hc + Vector2(0, -40), 4.0, Color(0.3, 0.8, 0.95), 1.5)
		"bode":
			var wool: = Color(0.92, 0.9, 0.84) if not hurt else Color(0.95, 0.6, 0.55)
			for sx: float in [-28.0, -10.0, 10.0, 28.0]:
				Ln(ci, Vector2(sx, 50), Vector2(sx, 76), wool.darkened(0.15), 9.0, 2.5)
				ci.draw_rect(Rect2(sx - 6, 72, 12, 8), Color(0.3, 0.25, 0.22))
			for k in 7:
				D(ci, Vector2(-44 + k * 15, 28 + bob + (k % 2) * 6), 18.0, wool, 2.5)
			E(ci, Vector2(0, 34 + bob), 50.0, 26.0, wool, 0.0)
			# sino
			ci.draw_arc(Vector2(0, 4 + bob), 22.0, 0.6, PI - 0.6, 10, Color(0.5, 0.3, 0.2), 5.0, true)
			P(ci, PackedVector2Array([Vector2(-8, 20 + bob), Vector2(8, 20 + bob), Vector2(11, 34 + bob), Vector2(-11, 34 + bob)]), GOLD, 2.5)
			var hc: = Vector2(0, -24 + bob)
			for sx: float in [-1.0, 1.0]:
				# chifres enrolados
				var pts: = PackedVector2Array()
				for k in 16:
					var a: = -PI * 0.6 + k * 0.32
					var rr: = 26.0 - k * 1.1
					pts.append(hc + Vector2(26 * sx, -24) + Vector2(cos(a) * rr * sx, sin(a) * rr))
				ci.draw_polyline(pts, INK, 13.0, true)
				ci.draw_polyline(pts, Color(0.62, 0.5, 0.38), 8.0, true)
				E(ci, hc + Vector2(38 * sx, -2), 16.0, 7.0, wool, 2.5, 0.4 * sx)
			E(ci, hc, 28.0, 34.0, wool)
			E(ci, hc + Vector2(0, 20), 18.0, 12.0, Color(0.85, 0.7, 0.65), 2.5)
			ci.draw_circle(hc + Vector2(-6, 20), 3.0, INK)
			ci.draw_circle(hc + Vector2(6, 20), 3.0, INK)
			# barbicha
			P(ci, PackedVector2Array([hc + Vector2(-10, 32), hc + Vector2(10, 32), hc + Vector2(2, 58 + sin(t * 4.0) * 3.0)]), wool.darkened(0.08), 2.5)
			eye(ci, hc + Vector2(-12, -6), 9.0, t, 0.1)
			eye(ci, hc + Vector2(12, -6), 9.0, t, 1.7)
			# sobrancelhas bravas
			ci.draw_line(hc + Vector2(-24, -20), hc + Vector2(-4, -14), INK, 5.0, true)
			ci.draw_line(hc + Vector2(24, -20), hc + Vector2(4, -14), INK, 5.0, true)


# ---------------------------------------------------------------- pragas novas (locais, raio R)

static func draw_pest(ci: CanvasItem, kind: String, hp: int, R: float, t: float) -> void :
	match kind:
		"lesma":
			var g: = Color(0.6, 0.82, 0.35)
			var sl: = sin(t * 2.5) * 2.0
			E(ci, Vector2(0, R * 0.7), R * 1.0, R * 0.2, Color(0.55, 0.85, 0.35, 0.45), 0.0)
			var body: = PackedVector2Array([Vector2(-R * 0.95, R * 0.7), Vector2(-R * 0.7, R * 0.25), Vector2(R * 0.55, R * 0.15 + sl), Vector2(R * 0.9, R * 0.45), Vector2(R * 0.85, R * 0.75)])
			P(ci, body, g, 2.5)
			for sx: float in [0.45, 0.75]:
				ci.draw_line(Vector2(R * sx, R * 0.2), Vector2(R * (sx + 0.08), -R * 0.35 + sl), INK, 2.5, true)
				eye(ci, Vector2(R * (sx + 0.08), -R * 0.42 + sl), R * 0.15, t, sx * 3.0)
			D(ci, Vector2(-R * 0.2, -R * 0.05), R * 0.55, Color(0.72, 0.45, 0.25), 2.5)
			var sp: = PackedVector2Array()
			for k in 18:
				var a: = k * 0.55
				sp.append(Vector2(-R * 0.2, -R * 0.05) + Vector2(cos(a), sin(a)) * R * (0.45 - k * 0.022))
			ci.draw_polyline(sp, INK, 2.0, true)
		"toupeira":
			var brown: = Color(0.48, 0.34, 0.24)
			E(ci, Vector2(0, R * 0.72), R * 1.05, R * 0.35, Color(0.42, 0.27, 0.14), 2.5)
			for k in 4:
				D(ci, Vector2(-R * 0.75 + k * R * 0.5, R * 0.6 - (k % 2) * 3.0), R * 0.18, Color(0.5, 0.33, 0.18), 0.0)
			var up: = sin(t * 3.0) * 2.0
			E(ci, Vector2(0, R * 0.05 + up), R * 0.72, R * 0.75, brown)
			E(ci, Vector2(0, R * 0.22 + up), R * 0.42, R * 0.36, brown.lightened(0.25), 0.0)
			D(ci, Vector2(0, -R * 0.05 + up), R * 0.16, Color(1.0, 0.5, 0.6), 2.0)
			# olhinhos apertados
			ci.draw_arc(Vector2(-R * 0.3, -R * 0.32 + up), R * 0.12, PI + 0.3, TAU - 0.3, 6, INK, 2.5, true)
			ci.draw_arc(Vector2(R * 0.3, -R * 0.32 + up), R * 0.12, PI + 0.3, TAU - 0.3, 6, INK, 2.5, true)
			for sx: float in [-1.0, 1.0]:
				var hc: = Vector2(R * 0.7 * sx, R * 0.42)
				E(ci, hc, R * 0.24, R * 0.18, Color(1.0, 0.75, 0.75), 2.0)
				for k in 3:
					ci.draw_line(hc + Vector2((k - 1) * 4.0, -2), hc + Vector2((k - 1) * 5.0, -R * 0.38), INK, 2.0, true)
			if hp < 2:
				ci.draw_rect(Rect2(-R * 0.55, -R * 0.62 + up, R * 0.5, R * 0.18), WHITE)
				ci.draw_rect(Rect2(-R * 0.55, -R * 0.62 + up, R * 0.5, R * 0.18), INK, false, 1.5)
			# capacete de mineiro com lanterna
			ci.draw_arc(Vector2(0, -R * 0.38 + up), R * 0.62, PI + 0.2, TAU - 0.2, 12, INK, R * 0.32, true)
			ci.draw_arc(Vector2(0, -R * 0.38 + up), R * 0.62, PI + 0.2, TAU - 0.2, 12, Color(1.0, 0.8, 0.15), R * 0.22, true)
			D(ci, Vector2(0, -R * 0.98 + up), R * 0.14, Color(1.0, 1.0, 0.7), 1.5)
		"formiga":
			var dark: = Color(0.32, 0.17, 0.13)
			var walk: = sin(t * 10.0) * 3.0
			for k in 3:
				for sx: float in [-1.0, 1.0]:
					ci.draw_line(Vector2(-R * 0.3 + k * R * 0.3, R * 0.25), Vector2(-R * 0.4 + k * R * 0.32 + walk * sx, R * 0.85), INK, 2.5, true)
			D(ci, Vector2(-R * 0.55, R * 0.2), R * 0.36, dark, 2.5)
			D(ci, Vector2(-R * 0.05, R * 0.2), R * 0.22, dark, 2.5)
			D(ci, Vector2(R * 0.42, R * 0.02), R * 0.3, dark, 2.5)
			ci.draw_line(Vector2(R * 0.5, -R * 0.2), Vector2(R * 0.75, -R * 0.62), INK, 2.0, true)
			ci.draw_line(Vector2(R * 0.32, -R * 0.24), Vector2(R * 0.25, -R * 0.66), INK, 2.0, true)
			eye(ci, Vector2(R * 0.5, -R * 0.04), R * 0.13, t, 1.0)
			# carregando uma folha roubada
			var lf: = Vector2(-R * 0.15, -R * 0.55)
			E(ci, lf, R * 0.5, R * 0.24, Color(0.4, 0.78, 0.25), 2.0, -0.3 + 0.1 * sin(t * 4.0))
			ci.draw_line(lf + Vector2(-R * 0.4, R * 0.12), lf + Vector2(R * 0.4, -R * 0.12), Color(0.25, 0.5, 0.15), 1.5, true)
			# saquinho de ladrão
			D(ci, Vector2(-R * 0.75, -R * 0.15), R * 0.2, Color(0.85, 0.75, 0.55), 1.5)


# Lodo de lesma por cima da peça (meio transparente, com gotas).
static func draw_lodo(ci: CanvasItem, p: Vector2, R: float, t: float) -> void :
	var sp: = SPR.tex("combo", "t_lodo")
	if sp != null:
		# lodo IA meio transparente, tremendo devagar
		var w: = 1.0 + 0.05 * sin(t * 1.5)
		SPR.draw_fit(ci, sp, Rect2(p - Vector2(R * 1.1 * w, R * 1.05 / w), Vector2(R * 2.2 * w, R * 2.1 / w)), Color(1, 1, 1, 0.72))
		return
	var col: = Color(0.45, 0.72, 0.25, 0.7)
	var pts: = PackedVector2Array()
	for k in 18:
		var a: = k * TAU / 18.0
		var rr: = R * (0.95 + 0.12 * sin(a * 3.0 + t * 1.5))
		pts.append(p + Vector2(cos(a) * rr, sin(a) * rr * 0.9))
	ci.draw_colored_polygon(pts, col)
	pts.append(pts[0])
	ci.draw_polyline(pts, Color(0.25, 0.45, 0.12, 0.9), 2.5, true)
	for k in 3:
		var x: = -R * 0.5 + k * R * 0.5
		var d: = fmod(t * 0.6 + k * 0.37, 1.0)
		ci.draw_circle(p + Vector2(x, R * 0.8 + d * 8.0), 3.5 * (1.0 - d * 0.5), col)
	ci.draw_circle(p + Vector2(-R * 0.35, -R * 0.35), R * 0.16, Color(1, 1, 1, 0.5))
	ci.draw_circle(p + Vector2(R * 0.3, -R * 0.1), R * 0.1, Color(0.8, 1.0, 0.6, 0.7))


# Joaninha (trava): casco vermelho de bolinhas, olhos de botão.
static func draw_joaninha(ci: CanvasItem, p: Vector2, r: float, t: float) -> void :
	var flap: = 0.08 * sin(t * 6.0)
	var sp: = SPR.tex("combo", "t_joaninha")
	if sp != null:
		SPR.draw_fit(ci, sp, Rect2(p - Vector2(r * 1.25 * (1.0 + flap), r * 1.2), Vector2(r * 2.5 * (1.0 + flap), r * 2.4)))
		return
	D(ci, p + Vector2(0, -r * 0.62), r * 0.42, INK, 0.0)
	for sx: float in [-1.0, 1.0]:
		var half: = PackedVector2Array([p + Vector2(0, -r * 0.5)])
		for k in 9:
			var a: = -PI * 0.5 + sx * (k / 8.0) * PI
			half.append(p + Vector2(cos(a) * r * (1.0 + flap), sin(a) * r * 0.95 + r * 0.05))
		half.append(p + Vector2(0, r))
		P(ci, half, Color(0.92, 0.18, 0.16), 2.0)
	ci.draw_line(p + Vector2(0, -r * 0.5), p + Vector2(0, r), INK, 2.0, true)
	for q: Vector2 in [Vector2(-0.5, -0.05), Vector2(0.5, -0.05), Vector2(-0.4, 0.5), Vector2(0.4, 0.5)]:
		ci.draw_circle(p + q * r, r * 0.16, INK)
	ci.draw_circle(p + Vector2(-r * 0.17, -r * 0.72), r * 0.13, WHITE)
	ci.draw_circle(p + Vector2(r * 0.17, -r * 0.72), r * 0.13, WHITE)
	ci.draw_circle(p + Vector2(-r * 0.15, -r * 0.7), r * 0.06, INK)
	ci.draw_circle(p + Vector2(r * 0.19, -r * 0.7), r * 0.06, INK)


static func draw_heart(ci: CanvasItem, c: Vector2, r: float, full: bool) -> void :
	var sp: = SPR.tex("combo", "m_coracao")
	if sp != null:
		SPR.draw_fit(ci, sp, Rect2(c - Vector2(r, r) * 1.2, Vector2(r, r) * 2.4), Color.WHITE if full else Color(0.42, 0.38, 0.36, 0.55))
		return
	var pts: = PackedVector2Array()
	for k in 30:
		var a: = k * TAU / 30.0
		var x: = 16.0 * pow(sin(a), 3)
		var y: = -(13.0 * cos(a) - 5.0 * cos(2 * a) - 2.0 * cos(3 * a) - cos(4 * a))
		pts.append(c + Vector2(x, y) * r / 16.0)
	ci.draw_colored_polygon(pts, Color(0.92, 0.2, 0.25) if full else Color(0.6, 0.55, 0.5, 0.5))
	pts.append(pts[0])
	ci.draw_polyline(pts, INK, 2.5, true)
	if full:
		ci.draw_circle(c + Vector2(-r * 0.4, -r * 0.35), r * 0.2, Color(1, 1, 1, 0.6))


# ---------------------------------------------------------------- especiais novos e visuais

static func draw_girassol_back(ci: CanvasItem, R: float, t: float) -> void :
	for k in 12:
		var a: = k * TAU / 12.0 + t * 0.8
		E(ci, Vector2(cos(a), sin(a)) * R * 0.95, R * 0.38, R * 0.17, Color(1.0, 0.82, 0.12), 2.0, a)
	D(ci, Vector2.ZERO, R * 0.85, Color(0.55, 0.35, 0.15), 2.5)


static func draw_melancia_badge(ci: CanvasItem, c: Vector2, r: float, t: float) -> void :
	var pts: = PackedVector2Array([c])
	for k in 13:
		var a: = PI * k / 12.0
		pts.append(c + Vector2(cos(a), sin(a)) * r)
	P(ci, pts, Color(0.95, 0.3, 0.35), 2.0)
	ci.draw_arc(c, r, 0.0, PI, 12, Color(0.3, 0.65, 0.25), 3.5, true)
	for k in 3:
		ci.draw_circle(c + Vector2(-r * 0.4 + k * r * 0.4, r * 0.35), 1.8, INK)
	ci.draw_line(c, c + Vector2(r * 0.3, -r * 0.8), Color(0.5, 0.35, 0.2), 2.0)
	ci.draw_circle(c + Vector2(r * 0.3, -r * 0.85), 2.5 + sin(t * 18.0), Color(1.0, 0.6, 0.1))


static func crop_hat(ci: CanvasItem, R: float, k: int) -> void :
	var straw: = Color(0.97, 0.82, 0.4)
	var y: = -R * (0.95 if k in [1, 3, 4] else 0.8)
	E(ci, Vector2(0, y), R * 0.62, R * 0.14, straw, 2.0)
	P(ci, PackedVector2Array([Vector2(-R * 0.3, y), Vector2(R * 0.3, y), Vector2(R * 0.22, y - R * 0.34), Vector2(-R * 0.22, y - R * 0.34)]), straw, 2.0)
	ci.draw_rect(Rect2(-R * 0.29, y - R * 0.12, R * 0.58, R * 0.09), Color(0.85, 0.2, 0.18))
	for sx: float in [-1.0, 1.0]:
		E(ci, Vector2(R * 0.2 * sx, R * 0.22), R * 0.22, R * 0.08, Color(0.3, 0.2, 0.12), 0.0, 0.3 * sx)


static func crop_doce(ci: CanvasItem, R: float, k: int, t: float) -> void :
	var glaze: Color = [Color(1, 0.75, 0.85), Color(1, 1, 1), Color(0.75, 0.55, 0.35)][k % 3]
	var pts: = PackedVector2Array()
	for j in 13:
		var a: = PI + PI * j / 12.0
		pts.append(Vector2(cos(a) * R * 0.78, sin(a) * R * 0.6 - R * 0.05))
	for j in 5:
		var x: = R * 0.78 - j * R * 0.39
		pts.append(Vector2(x, R * (0.05 + 0.18 * float(j % 2))))
	ci.draw_colored_polygon(pts, Color(glaze, 0.92))
	var cols: = [Color(0.95, 0.3, 0.4), Color(0.3, 0.6, 0.95), Color(0.4, 0.8, 0.3), Color(1.0, 0.8, 0.2)]
	for j in 7:
		var a: = j * 2.4
		var q: = Vector2(cos(a) * R * 0.45, -R * 0.25 + sin(a) * R * 0.2)
		ci.draw_line(q, q + Vector2(4, 2).rotated(a), cols[j % 4], 2.5, true)
	sparkle(ci, Vector2(-R * 0.4, -R * 0.45), 4.0 + 1.5 * sin(t * 5.0))


# ---------------------------------------------------------------- efeitos

static func draw_fx(ci: CanvasItem, kind: String, p: Vector2, u: float, t: float, W: float, a0: float) -> void :
	match kind:
		"leite":
			var w: = 60.0 * (1.0 - u) + 8.0
			ci.draw_rect(Rect2(0, p.y - w * 0.5, W, w), Color(1, 1, 1, 0.85 * (1.0 - u)))
			for k in 10:
				var x: = fmod(k * 61.0 + u * 400.0, W)
				ci.draw_circle(Vector2(x, p.y + sin(k + u * 10.0) * w * 0.4), 8.0 * (1.0 - u) + 2.0, Color(1, 1, 1, 0.9 - u * 0.6))
		"sementes":
			for k in 10:
				var a: = a0 + k * TAU / 10.0
				var q: = p + Vector2(cos(a), sin(a)) * (12.0 + 120.0 * u) + Vector2(0, 50.0 * u * u)
				E(ci, q, 3.0, 5.0, INK, 0.0, a)
		"girassol":
			for k in 4:
				var a: = PI * 0.25 + k * PI * 0.5
				var len: = 600.0 * minf(1.0, u * 2.0)
				ci.draw_line(p, p + Vector2(cos(a), sin(a)) * len, Color(1.0, 0.85, 0.2, 0.8 * (1.0 - u)), 22.0 * (1.0 - u) + 4.0, true)
			draw_girassol_back(ci, 25.0 * (1.0 + u), t)
		"porco":
			var x: = -80.0 + (W + 160.0) * u
			var c: = Vector2(x, p.y)
			E(ci, c, 34.0, 26.0, Color(0.98, 0.68, 0.74), 2.5)
			D(ci, c + Vector2(30, -8), 20.0, Color(0.98, 0.68, 0.74), 2.5)
			E(ci, c + Vector2(44, -4), 8.0, 6.0, Color(0.9, 0.55, 0.6), 2.0)
			eye(ci, c + Vector2(32, -16), 5.0, t)
			ci.draw_arc(c + Vector2(36, 0), 8.0, 0.3, PI - 0.3, 8, INK, 2.5, true)
			for k in 4:
				ci.draw_line(c + Vector2(-20 + k * 13, 20), c + Vector2(-20 + k * 13 + sin(u * 40.0 + k) * 5.0, 34), INK, 4.0, true)
		"raio":
			var top: = Vector2(p.x + 20.0, -10.0)
			var pts: = PackedVector2Array([top])
			var n: = 6
			for k in range(1, n + 1):
				var f: = float(k) / n
				pts.append(top.lerp(p, f) + Vector2((12.0 if k % 2 == 0 else -12.0) if k < n else 0.0, 0))
			ci.draw_polyline(pts, Color(1, 1, 0.6, 1.0 - u), 10.0 * (1.0 - u) + 2.0, true)
			ci.draw_polyline(pts, WHITE, 3.0, true)
			ci.draw_circle(p, 30.0 * (1.0 - u), Color(1, 1, 0.6, 0.5))
		"abelha":
			for k in 6:
				var a: = t * 6.0 + k * TAU / 6.0
				var q: = p + Vector2(cos(a) * (40.0 + 80.0 * u), sin(a) * (30.0 + 60.0 * u))
				E(ci, q, 7.0, 5.0, Color(1.0, 0.82, 0.18), 1.5)
				ci.draw_line(q + Vector2(-2, -5), q + Vector2(2, 5), INK, 2.0)
				E(ci, q + Vector2(0, -6), 5.0, 3.0, Color(0.85, 0.95, 1.0, 0.8), 0.0)
		"coelho":
			var x: = -60.0 + (W + 120.0) * u
			var c: = Vector2(x, W * 0.5 - absf(sin(u * PI * 4.0)) * 120.0)
			E(ci, c, 20.0, 22.0, Color(0.9, 0.9, 0.93), 2.5)
			D(ci, c + Vector2(16, -18), 15.0, Color(0.9, 0.9, 0.93), 2.5)
			E(ci, c + Vector2(12, -42), 5.0, 14.0, Color(0.9, 0.9, 0.93), 2.0, -0.2)
			E(ci, c + Vector2(22, -40), 5.0, 14.0, Color(0.9, 0.9, 0.93), 2.0, 0.3)
			eye(ci, c + Vector2(20, -20), 4.5, t)
		"coroa":
			crown(ci, p + Vector2(0, -60.0 * u), 1.5 + u)
			for k in 10:
				var a: = k * TAU / 10.0 + u * 3.0
				sparkle(ci, p + Vector2(cos(a), sin(a)) * (40.0 + 140.0 * u), 9.0 * (1.0 - u) + 3.0)
		"ant":
			var q: = p + Vector2(10.0 * u, -60.0 * u)
			E(ci, q, 8.0, 6.0, Color(0.95, 0.45, 0.2, 1.0 - u), 1.5)
			ci.draw_line(q + Vector2(8, 0), q + Vector2(22, -4), Color(0.4, 0.78, 0.25, 1.0 - u), 3.0)
		"vassoura":
			var a: = -0.9 + 1.8 * u
			var h: = p + Vector2(0, -50).rotated(a)
			Ln(ci, h, p + Vector2(0, -10).rotated(a), Color(0.6, 0.4, 0.2), 5.0, 2.0)
			P(ci, PackedVector2Array([p + Vector2(-12, -12).rotated(a), p + Vector2(12, -12).rotated(a), p + Vector2(16, 14).rotated(a), p + Vector2(-16, 14).rotated(a)]), Color(0.95, 0.8, 0.35), 2.0)
		"splash":
			for k in 7:
				var a: = k * TAU / 7.0
				ci.draw_circle(p + Vector2(cos(a), sin(a)) * (10.0 + 40.0 * u) + Vector2(0, 30.0 * u * u), 5.0 * (1.0 - u) + 1.0, Color(0.45, 0.72, 0.25, 1.0 - u))


# ---------------------------------------------------------------- bênçãos

const BENCAO_COL: = {"jogadas": Color(0.45, 0.72, 0.3), "regador": Color(0.3, 0.6, 0.95), "carga": Color(0.98, 0.6, 0.2),
	"coracao": Color(0.92, 0.25, 0.3), "galinha": Color(0.95, 0.92, 0.85), "bomba4": Color(0.97, 0.8, 0.38), "ouro": GOLD,
	"menos_cor": Color(0.6, 0.45, 0.85), "praga_jogada": Color(0.95, 0.6, 0.25), "chefe_dano": Color(0.7, 0.72, 0.78),
	"carga_cheia": Color(0.6, 0.4, 0.25)}


static func draw_bencao(ci: CanvasItem, bid: String, rect: Rect2, t: float) -> void :
	if not _frame(ci, rect, 100.0):
		return
	var col: Color = BENCAO_COL.get(bid, GOLD)
	D(ci, Vector2.ZERO, 46.0, col.darkened(0.25), 3.5)
	D(ci, Vector2(0, -2), 40.0, col.lightened(0.15), 0.0)
	var sp: = SPR.tex("combo", "bn_" + bid)
	if sp != null:
		# ícone IA dentro do disco colorido da bênção
		SPR.draw_fit(ci, sp, Rect2(-33, -35 + sin(t * 2.4) * 1.5, 66, 66))
		if bid == "jogadas":
			draw_txt_plus(ci, Vector2(8, 22), "+3")
		_end(ci)
		return
	match bid:
		"jogadas":
			E(ci, Vector2(0, 8), 22.0, 22.0, Color(0.85, 0.7, 0.45), 2.5)
			P(ci, PackedVector2Array([Vector2(-10, -12), Vector2(10, -12), Vector2(6, -22), Vector2(-6, -22)]), Color(0.85, 0.7, 0.45), 2.5)
			for k in 4:
				E(ci, Vector2(-8 + k * 5, -22 - (k % 2) * 4), 3.0, 5.0, Color(0.95, 0.85, 0.3), 1.5)
			draw_txt_plus(ci, Vector2(0, 14), "+3")
		"regador":
			P(ci, PackedVector2Array([Vector2(-18, -10), Vector2(14, -10), Vector2(12, 22), Vector2(-16, 22)]), Color(0.5, 0.75, 1.0), 2.5)
			Ln(ci, Vector2(12, 0), Vector2(30, -14), Color(0.5, 0.75, 1.0), 6.0, 2.0)
			for k in 3:
				ci.draw_line(Vector2(32 + k * 2, -8 + k * 8), Vector2(30 + k * 2, -2 + k * 8), Color(0.3, 0.5, 1.0), 2.5)
		"carga":
			P(ci, PackedVector2Array([Vector2(-22, -8), Vector2(10, -22), Vector2(10, 22), Vector2(-22, 8)]), Color(1.0, 0.85, 0.3), 2.5)
			for k in 3:
				ci.draw_arc(Vector2(10, 0), 14.0 + k * 8.0, -0.6, 0.6, 6, INK, 2.5, true)
		"coracao":
			draw_heart(ci, Vector2(0, 2), 24.0, true)
		"galinha":
			E(ci, Vector2(0, 6), 18.0, 22.0, WHITE, 2.5)
			ci.draw_line(Vector2(0, -16), Vector2(6, -26), Color(0.5, 0.35, 0.2), 2.5)
			ci.draw_circle(Vector2(7, -28), 4.0 + sin(t * 18.0), Color(1.0, 0.6, 0.1))
		"bomba4":
			E(ci, Vector2(0, 4), 28.0, 7.0, Color(0.97, 0.82, 0.4), 2.5)
			P(ci, PackedVector2Array([Vector2(-14, 4), Vector2(14, 4), Vector2(10, -20), Vector2(-10, -20)]), Color(0.97, 0.82, 0.4), 2.5)
			ci.draw_rect(Rect2(-13, -6, 26, 5), Color(0.85, 0.2, 0.18))
			sparkle(ci, Vector2(14, -22), 7.0, Color(1.0, 0.7, 0.2))
		"ouro":
			D(ci, Vector2(0, 0), 24.0, GOLD, 2.5)
			D(ci, Vector2(0, 0), 17.0, GOLD2, 0.0)
			sparkle(ci, Vector2(14, -16), 7.0)
		"menos_cor":
			for k in 4:
				D(ci, Vector2(cos(k * TAU / 4.0), sin(k * TAU / 4.0)) * 14.0, 8.0, [Color(0.93, 0.22, 0.17), Color(1.0, 0.6, 0.12), Color(0.5, 0.8, 0.27), Color(0.58, 0.3, 0.78)][k], 2.0)
			Ln(ci, Vector2(-20, 20), Vector2(20, -20), Color(0.9, 0.2, 0.2), 4.0, 1.5)
		"praga_jogada":
			D(ci, Vector2(0, 4), 20.0, Color(0.95, 0.65, 0.3), 2.5)
			for sx: float in [-1.0, 1.0]:
				P(ci, PackedVector2Array([Vector2(8 * sx, -12), Vector2(20 * sx, -26), Vector2(18 * sx, -6)]), Color(0.95, 0.65, 0.3), 2.0)
				eye(ci, Vector2(8 * sx, 0), 4.5, t, sx)
				for k in 2:
					ci.draw_line(Vector2(10 * sx, 10 + k * 4), Vector2(28 * sx, 8 + k * 6), INK, 1.5)
		"chefe_dano":
			Ln(ci, Vector2(0, 26), Vector2(0, -4), Color(0.55, 0.35, 0.2), 6.0, 2.0)
			for k in 3:
				Ln(ci, Vector2(-8 + k * 8, -2), Vector2(-8 + k * 8, -26), Color(0.8, 0.82, 0.86), 3.0, 1.5)
			ci.draw_line(Vector2(-10, -2), Vector2(10, -2), Color(0.8, 0.82, 0.86), 4.0)
		"carga_cheia":
			P(ci, PackedVector2Array([Vector2(-16, -10), Vector2(16, -10), Vector2(12, 20), Vector2(-12, 20)]), WHITE, 2.5)
			ci.draw_arc(Vector2(18, 4), 8.0, -PI * 0.5, PI * 0.5, 8, INK, 3.0, true)
			E(ci, Vector2(0, -10), 16.0, 4.0, Color(0.55, 0.35, 0.2), 1.5)
			for k in 2:
				ci.draw_arc(Vector2(-4 + k * 8, -22 - fmod(t * 10.0, 6.0)), 4.0, PI, TAU, 6, Color(1, 1, 1, 0.8), 2.0)
	_end(ci)


static func draw_txt_plus(ci: CanvasItem, c: Vector2, s: String) -> void :
	var f: Font = ThemeDB.fallback_font
	ci.draw_string_outline(f, c + Vector2(-12, 8), s, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, 5, INK)
	ci.draw_string(f, c + Vector2(-12, 8), s, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, WHITE)


# ---------------------------------------------------------------- loja

static func draw_shop_item(ci: CanvasItem, item_id: String, rect: Rect2, t: float) -> bool:
	var sp: = SPR.tex("combo", "l_" + item_id)
	match item_id:
		"gear_regador", "gear_cesto", "gear_chapeu", "gear_girassol", "gear_melancia", "gear_espantalho", "gear_buracos", "gear_hex", "visual_chapeu", "visual_doce":
			pass
		"galinha_bomba", "mais5", "skin_noite", "chuva", "bilhete":
			# itens da loja do combo que o shop_art desenha; com sprite IA, desenha aqui
			if sp == null:
				return false
		_:
			return false
	if not _frame(ci, rect):
		return true
	var bob: = sin(t * 2.4) * 4.0
	shadow(ci, 66.0)
	if sp != null:
		SPR.draw_fit(ci, sp, Rect2(-82, -90 + bob, 164, 164))
		if item_id == "mais5":
			var f: Font = ThemeDB.fallback_font
			var pos: = Vector2(-34, -2 + bob)
			ci.draw_string_outline(f, pos, "+5", HORIZONTAL_ALIGNMENT_LEFT, -1, 50, 12, INK)
			ci.draw_string(f, pos, "+5", HORIZONTAL_ALIGNMENT_LEFT, -1, 50, WHITE)
		_end(ci)
		return true
	match item_id:
		"gear_regador":
			var tin: = Color(0.72, 0.76, 0.8)
			Ln(ci, Vector2(30, -10 + bob), Vector2(84, -50 + bob), tin, 12.0, 3.0)
			E(ci, Vector2(86, -52 + bob), 14.0, 8.0, tin.darkened(0.1), 3.0, -0.6)
			ci.draw_arc(Vector2(-10, -40 + bob), 34.0, PI, TAU, 16, INK, 12.0, true)
			ci.draw_arc(Vector2(-10, -40 + bob), 34.0, PI, TAU, 16, tin, 7.0, true)
			P(ci, PackedVector2Array([Vector2(-56, -30 + bob), Vector2(40, -30 + bob), Vector2(34, 70 + bob), Vector2(-50, 70 + bob)]), tin, 4.0)
			for k in 3:
				ci.draw_line(Vector2(-50 + k * 3, -6 + k * 26 + bob), Vector2(36 - k * 2, -6 + k * 26 + bob), tin.darkened(0.2), 3.0)
			D(ci, Vector2(-30, 40 + bob), 7.0, Color(0.6, 0.4, 0.25), 2.0)
			eye(ci, Vector2(-22, 8 + bob), 10.0, t, 0.4)
			eye(ci, Vector2(6, 8 + bob), 10.0, t, 1.9)
			smile(ci, Vector2(-8, 26 + bob), 10.0)
			for k in 4:
				var d: = fmod(t * 1.2 + k * 0.25, 1.0)
				E(ci, Vector2(96 + k * 6, -40 + d * 110), 4.0, 7.0, Color(0.35, 0.65, 1.0, 1.0 - d), 0.0)
		"gear_cesto":
			for k in 3:
				D(ci, Vector2(-30 + k * 30, -34 + bob - (10 if k == 1 else 0)), 22.0, [Color(0.93, 0.22, 0.17), Color(1.0, 0.84, 0.2), Color(0.58, 0.3, 0.78)][k], 3.0)
			ci.draw_arc(Vector2(0, -20 + bob), 62.0, PI + 0.2, TAU - 0.2, 20, INK, 12.0, true)
			ci.draw_arc(Vector2(0, -20 + bob), 62.0, PI + 0.2, TAU - 0.2, 20, Color(0.75, 0.52, 0.28), 7.0, true)
			P(ci, PackedVector2Array([Vector2(-74, -16 + bob), Vector2(74, -16 + bob), Vector2(56, 68 + bob), Vector2(-56, 68 + bob)]), Color(0.82, 0.58, 0.3), 4.0)
			for k in 4:
				ci.draw_line(Vector2(-70 + k * 4, 4 + k * 18 + bob), Vector2(70 - k * 4, 4 + k * 18 + bob), Color(0.6, 0.4, 0.2), 3.0)
			for k in 6:
				ci.draw_line(Vector2(-60 + k * 24, -14 + bob), Vector2(-48 + k * 19, 66 + bob), Color(0.6, 0.4, 0.2), 3.0)
			ci.draw_rect(Rect2(-74, -26 + bob, 148, 14), Color(0.85, 0.2, 0.2))
			for k in 6:
				ci.draw_rect(Rect2(-74 + k * 25, -26 + bob, 12, 7), WHITE)
		"gear_chapeu":
			var straw: = Color(0.97, 0.82, 0.4)
			E(ci, Vector2(0, 20 + bob), 90.0, 26.0, straw, 4.0)
			P(ci, PackedVector2Array([Vector2(-46, 18 + bob), Vector2(46, 18 + bob), Vector2(34, -46 + bob), Vector2(-34, -46 + bob)]), straw, 4.0)
			E(ci, Vector2(0, -46 + bob), 34.0, 9.0, straw.darkened(0.08), 3.0)
			ci.draw_rect(Rect2(-45, -4 + bob, 90, 14), Color(0.85, 0.2, 0.18))
			for k in 8:
				ci.draw_line(Vector2(-80 + k * 22, 26 + bob), Vector2(-74 + k * 22, 40 + bob), straw.darkened(0.25), 2.0)
			for k in 5:
				var a: = k * TAU / 5.0 + t
				D(ci, Vector2(38, -2 + bob) + Vector2(cos(a), sin(a)) * 9.0, 6.0, Color(1.0, 0.55, 0.7), 2.0)
			D(ci, Vector2(38, -2 + bob), 5.0, GOLD, 2.0)
		"gear_girassol":
			Ln(ci, Vector2(0, 84), Vector2(0, -10 + bob), Color(0.35, 0.65, 0.22), 8.0, 3.0)
			E(ci, Vector2(-22, 40), 20.0, 9.0, Color(0.4, 0.75, 0.25), 3.0, 0.5)
			E(ci, Vector2(22, 56), 20.0, 9.0, Color(0.4, 0.75, 0.25), 3.0, -0.5)
			for k in 14:
				var a: = k * TAU / 14.0 + t * 0.4
				E(ci, Vector2(0, -38 + bob) + Vector2(cos(a), sin(a)) * 44.0, 18.0, 8.0, Color(1.0, 0.82, 0.12), 2.5, a)
			D(ci, Vector2(0, -38 + bob), 30.0, Color(0.55, 0.35, 0.15), 3.0)
			for k in 12:
				var a: = k * 2.4
				ci.draw_circle(Vector2(0, -38 + bob) + Vector2(cos(a), sin(a)) * (6.0 + k * 1.6), 2.5, Color(0.35, 0.2, 0.08))
			eye(ci, Vector2(-10, -42 + bob), 7.0, t, 0.2)
			eye(ci, Vector2(10, -42 + bob), 7.0, t, 1.8)
			smile(ci, Vector2(0, -32 + bob), 9.0)
			for d: Vector2 in [Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]:
				ci.draw_line(Vector2(0, -38 + bob) + d * 60.0, Vector2(0, -38 + bob) + d * 82.0, Color(1.0, 0.85, 0.2, 0.7), 6.0, true)
		"gear_melancia":
			var c: = Vector2(0, 10 + bob)
			E(ci, c, 80.0, 62.0, Color(0.25, 0.6, 0.22), 4.0)
			for k in 5:
				ci.draw_arc(c, 62.0 - k * 4.0, -PI * 0.5 + (k - 2) * 0.35 - 0.6, -PI * 0.5 + (k - 2) * 0.35 + 0.6, 10, Color(0.15, 0.42, 0.12), 6.0, true)
			for k in 6:
				ci.draw_line(c + Vector2(-70 + k * 28, -40), c + Vector2(-64 + k * 26, 44), Color(0.15, 0.42, 0.12), 6.0, true)
			ci.draw_line(c + Vector2(20, -60), c + Vector2(34, -86), Color(0.5, 0.35, 0.2), 4.0)
			ci.draw_circle(c + Vector2(36, -90), 7.0 + 2.0 * sin(t * 18.0), Color(1.0, 0.6, 0.1))
			ci.draw_circle(c + Vector2(36, -90), 3.5, Color(1.0, 0.95, 0.5))
			eye(ci, c + Vector2(-22, -4), 12.0, t, 0.5)
			eye(ci, c + Vector2(18, -6), 12.0, t, 2.5)
			ci.draw_arc(c + Vector2(-2, 18), 16.0, 0.2, PI - 0.2, 12, INK, 4.0, true)
		"gear_espantalho":
			Ln(ci, Vector2(0, 84), Vector2(0, -30 + bob), Color(0.55, 0.38, 0.2), 9.0, 3.0)
			Ln(ci, Vector2(-70, -6 + bob), Vector2(70, -6 + bob), Color(0.55, 0.38, 0.2), 8.0, 3.0)
			P(ci, PackedVector2Array([Vector2(-40, -18 + bob), Vector2(40, -18 + bob), Vector2(34, 46 + bob), Vector2(-34, 46 + bob)]), Color(0.35, 0.55, 0.85), 3.5)
			ci.draw_rect(Rect2(-12, 2 + bob, 22, 18), Color(0.85, 0.3, 0.25))
			for sx: float in [-1.0, 1.0]:
				for k in 3:
					ci.draw_line(Vector2(70 * sx, -6 + bob), Vector2(84 * sx, -14 + k * 8 + bob), Color(0.97, 0.82, 0.4), 3.0)
			D(ci, Vector2(0, -50 + bob), 26.0, Color(0.95, 0.85, 0.6))
			eye(ci, Vector2(-9, -54 + bob), 6.0, t, 0.5)
			eye(ci, Vector2(9, -54 + bob), 6.0, t, 2.0)
			ci.draw_polyline(PackedVector2Array([Vector2(-10, -40 + bob), Vector2(-4, -36 + bob), Vector2(2, -40 + bob), Vector2(8, -36 + bob)]), INK, 2.5, true)
			E(ci, Vector2(0, -74 + bob), 40.0, 8.0, Color(0.97, 0.82, 0.4), 3.0)
			P(ci, PackedVector2Array([Vector2(-20, -74 + bob), Vector2(20, -74 + bob), Vector2(14, -96 + bob), Vector2(-14, -96 + bob)]), Color(0.97, 0.82, 0.4), 3.0)
			# vassoura
			var a: = 0.3 * sin(t * 3.0)
			var hb: = Vector2(70, -6 + bob)
			Ln(ci, hb, hb + Vector2(0, 80).rotated(a), Color(0.6, 0.4, 0.2), 5.0, 2.0)
			P(ci, PackedVector2Array([hb + Vector2(-12, 70).rotated(a), hb + Vector2(12, 70).rotated(a), hb + Vector2(16, 96).rotated(a), hb + Vector2(-16, 96).rotated(a)]), Color(0.95, 0.8, 0.35), 2.5)
		"gear_buracos", "gear_hex":
			var hexa: = item_id == "gear_hex"
			var frame: = Rect2(-84, -74 + bob, 168, 150)
			P(ci, PackedVector2Array([frame.position, Vector2(frame.end.x, frame.position.y), frame.end, Vector2(frame.position.x, frame.end.y)]), Color(0.64, 0.41, 0.22) if not hexa else Color(0.9, 0.68, 0.2), 4.0)
			var cols: = [Color(0.93, 0.22, 0.17), Color(1.0, 0.6, 0.12), Color(0.5, 0.8, 0.27), Color(1.0, 0.84, 0.2), Color(0.58, 0.3, 0.78)]
			if hexa:
				for x in 5:
					for y in 4:
						var c: = Vector2(-62 + x * 31, -50 + y * 34 + (17 if x % 2 == 1 else 0) + bob)
						if c.y > 64 + bob:
							continue
						var pts: = PackedVector2Array()
						for k in 6:
							var a: = k * PI / 3.0
							pts.append(c + Vector2(cos(a), sin(a)) * 19.0)
						P(ci, pts, Color(1.0, 0.88, 0.5), 2.0)
						D(ci, c, 9.0, cols[(x * 3 + y) % 5], 2.0)
			else:
				for x in 4:
					for y in 4:
						var c: = Vector2(-60 + x * 40, -52 + y * 34 + bob)
						if (x + y * 4) in [0, 3, 5, 10, 15]:
							E(ci, c, 17.0, 13.0, Color(0.25, 0.16, 0.1), 2.0)
							continue
						ci.draw_rect(Rect2(c - Vector2(17, 14), Vector2(34, 28)), Color(0.78, 0.9, 0.55))
						D(ci, c, 10.0, cols[(x + y * 2) % 5], 2.0)
				# toupeirinha espiando de um buraco
				E(ci, Vector2(60, -50 + bob), 9.0, 8.0, Color(0.48, 0.34, 0.24), 2.0)
				ci.draw_circle(Vector2(60, -48 + bob), 3.0, Color(1.0, 0.5, 0.6))
		"visual_chapeu", "visual_doce":
			ci.draw_set_transform(rect.get_center() + Vector2(0, 6 + bob) * (rect.size.x / 200.0), 0.0, Vector2(2.8, 2.8) * (minf(rect.size.x, rect.size.y) / 200.0))
			var R: = 25.0
			var tom: = SPR.tex("combo", "c_tomate")
			if tom != null:
				SPR.draw_fit(ci, tom, Rect2(-R * 1.12, -R * 1.12, R * 2.24, R * 2.24))
			else:
				ci.draw_circle(Vector2(0, 3), R + 2.5, INK)
				ci.draw_circle(Vector2(0, 3), R, Color(0.72, 0.17, 0.13))
				ci.draw_circle(Vector2(-2, 1), R * 0.84, Color(0.93, 0.22, 0.17))
				for a in 5:
					var ang: = -PI / 2 + a * TAU / 5.0
					E(ci, Vector2(0, -R * 0.68) + Vector2(cos(ang), sin(ang) * 0.5) * R * 0.28, R * 0.22, R * 0.09, Color(0.2, 0.55, 0.15), 0.0, ang)
			if item_id == "visual_chapeu":
				crop_hat(ci, R, 0)
			else:
				crop_doce(ci, R, 0, t)
	_end(ci)
	return true
