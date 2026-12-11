extends RefCounted

# ============================================================================
# PESCARIA — desenhos dos 7 pescadores e dos equipamentos da loja (Fase 6)
# ============================================================================
#   draw_hero(ci, hero_id, level, rect, t, with_rod = true)
#       quadro lógico 200 x 200 centrado em (0, 0), pés em y ~ 84.
#       Muda com o nível: chapéu de pescador (3), colete com bolsos (5),
#       cachecol + medalha de peixe e vara dourada (7), coroa, aura e peixinho
#       dourado orbitando (10).
#   draw_shop_item(ci, item_id, rect, t) -> bool   varas, iscas, barcos,
#       molinete e rede (false = não é item novo da Pescaria)
#   rod_color(gear_id)   cor da vara no lago
# ============================================================================

const SPR = preload("res://scripts/minigames/sprites.gd")
const INK: = Color(0.2, 0.1, 0.07)
const WHITE: = Color(1, 1, 1)
const GOLD: = Color(0.98, 0.76, 0.16)

static var _ci: CanvasItem
static var _t: = 0.0

# ---------------------------------------------------------------- primitivas

static func _ellp(c: Vector2, rx: float, ry: float, n: = 24, rot: = 0.0) -> PackedVector2Array:
	var pts: = PackedVector2Array()
	for i in n:
		var a: = TAU * i / n
		pts.append(c + Vector2(cos(a) * rx, sin(a) * ry).rotated(rot))
	return pts


static func _poly(pts: PackedVector2Array, col: Color, line: = 3.0) -> void:
	_ci.draw_colored_polygon(pts, col)
	if line > 0.0:
		var cl: = pts.duplicate()
		cl.append(pts[0])
		_ci.draw_polyline(cl, INK, line, true)


static func _ell(c: Vector2, rx: float, ry: float, col: Color, line: = 3.0, rot: = 0.0) -> void:
	_poly(_ellp(c, rx, ry, 24, rot), col, line)


static func _disc(c: Vector2, r: float, col: Color, line: = 3.0) -> void:
	_ci.draw_circle(c, r, col)
	if line > 0.0:
		_ci.draw_arc(c, r, 0, TAU, 24, INK, line, true)


static func _line(a: Vector2, b: Vector2, col: Color, w: float, outline: = 3.0) -> void:
	if outline > 0.0:
		_ci.draw_line(a, b, INK, w + outline * 2.0, true)
		_ci.draw_circle(a, (w + outline * 2.0) * 0.5, INK)
		_ci.draw_circle(b, (w + outline * 2.0) * 0.5, INK)
	_ci.draw_line(a, b, col, w, true)
	_ci.draw_circle(a, w * 0.5, col)
	_ci.draw_circle(b, w * 0.5, col)


static func _eye(c: Vector2, r: float, look: = Vector2(0.25, 0.0), sleepy: = false) -> void:
	if sleepy:
		_ci.draw_circle(c, r, WHITE)
		_ci.draw_circle(c + look * r, r * 0.55, INK)
		_ci.draw_arc(c, r, PI, TAU, 12, INK, 2.5, true)
		_ci.draw_line(c - Vector2(r, 0), c + Vector2(r, 0), INK, 2.5, true)
		return
	_ci.draw_circle(c, r, WHITE)
	_ci.draw_arc(c, r, 0, TAU, 14, INK, 2.0, true)
	_ci.draw_circle(c + look * r, r * 0.55, INK)
	_ci.draw_circle(c + look * r + Vector2(-r * 0.2, -r * 0.25), r * 0.2, WHITE)


static func _shadow(w: float) -> void:
	_ci.draw_colored_polygon(_ellp(Vector2(0, 86), w, 9.0, 20), Color(0, 0, 0, 0.18))


static func _sparkle(p: Vector2, r: float, col: = Color(1.0, 0.95, 0.5)) -> void:
	var pts: = PackedVector2Array()
	for i in 8:
		pts.append(p + Vector2(cos(TAU * i / 8.0), sin(TAU * i / 8.0)) * (r if i % 2 == 0 else r * 0.35))
	_poly(pts, col, 1.5)


static func _mini_fish(c: Vector2, s: float, col: Color, dir: = 1.0) -> void:
	_poly(PackedVector2Array([c + Vector2(-dir * s * 0.9, 0), c + Vector2(-dir * s * 1.4, -s * 0.5), c + Vector2(-dir * s * 1.4, s * 0.5)]), col.darkened(0.2), 2.0)
	_ell(c, s, s * 0.6, col, 2.0)
	_ci.draw_circle(c + Vector2(dir * s * 0.5, -s * 0.12), s * 0.14, INK)


# ---------------------------------------------------------------- heróis

# Cada pescador devolve âncoras para os enfeites de nível:
#   head (centro da cabeça), top (y do alto da cabeça), hw (meia largura da
#   cabeça), hand (mão que segura a vara), chest (peito), body (rx, ry do corpo)
static func draw_hero(ci: CanvasItem, hero_id: String, level: int, rect: Rect2, t: float, with_rod: = true) -> void:
	var s: = minf(rect.size.x, rect.size.y) / 200.0
	if s <= 0.0:
		return
	var stage: = 0
	for at: int in [3, 5, 7, 10]:
		if level >= at:
			stage += 1
	var sp: Texture2D = null
	if not with_rod:
		# variante sem vara: a cena desenha a vara grande por código
		sp = SPR.tex("pesca", "h_%s_%d_sv" % [hero_id, stage])
	if sp == null:
		sp = SPR.tex("pesca", "h_%s_%d" % [hero_id, stage])
	if sp != null:
		SPR.hero_box(ci, sp, rect, t, 2.5, 3.0)
		return
	_ci = ci
	_t = t
	ci.draw_set_transform_matrix(Transform2D(0.0, Vector2(s, s), 0.0, rect.get_center()))
	if stage >= 4:
		_aura()
	var bob: = sin(t * 3.0) * 2.5
	var a: Dictionary
	match hero_id:
		"urso": a = _urso(bob)
		"lontra": a = _lontra(bob)
		"garca": a = _garca(bob)
		"pinguim": a = _pinguim(bob)
		"gato": a = _gato(bob)
		"capivara": a = _capivara(bob)
		_: a = _pato(bob)
	if stage >= 2:
		_vest(a)
	if stage >= 3:
		_scarf_medal(a)
	if with_rod:
		_hand_rod(a, stage)
	if stage >= 1:
		_hat(a, hero_id, stage >= 4)
	if stage >= 4:
		_orbit_fish()
	ci.draw_set_transform_matrix(Transform2D.IDENTITY)


static func _pato(bob: float) -> Dictionary:
	_shadow(46)
	for sx in [-1, 1]:
		_poly(PackedVector2Array([Vector2(sx * 16 - 12, 84), Vector2(sx * 16 + 14, 84), Vector2(sx * 16, 70)]), Color(1.0, 0.55, 0.15), 2.5)
	var bc: = Vector2(0, 40 + bob)
	_ell(bc, 46, 40, Color(0.98, 0.98, 0.95))
	_poly(PackedVector2Array([bc + Vector2(-44, -6), bc + Vector2(-64, -20), bc + Vector2(-46, 10)]), Color(0.95, 0.95, 0.92), 3.0)
	_ell(bc + Vector2(-20, 4), 18, 24, Color(0.9, 0.9, 0.86), 2.5, 0.4)
	var hc: = Vector2(8, -18 + bob)
	_disc(hc, 34, Color(0.98, 0.98, 0.95))
	_poly(PackedVector2Array([hc + Vector2(24, 2), hc + Vector2(54, 8), hc + Vector2(50, 18), hc + Vector2(22, 16)]), Color(1.0, 0.6, 0.15), 3.0)
	_ci.draw_line(hc + Vector2(26, 11), hc + Vector2(50, 13), INK, 2.0, true)
	_eye(hc + Vector2(10, -8), 7.5)
	_ci.draw_circle(hc + Vector2(-6, 10), 6, Color(1.0, 0.6, 0.6, 0.5))
	_poly(PackedVector2Array([hc + Vector2(-6, -32), hc + Vector2(2, -44), hc + Vector2(6, -32)]), Color(0.98, 0.98, 0.95), 2.5)
	return {"head": hc, "top": hc.y - 32.0, "hw": 34.0, "hand": Vector2(40, 34 + bob), "chest": bc + Vector2(6, -10), "body": Vector2(46, 40)}


static func _urso(bob: float) -> Dictionary:
	_shadow(56)
	var fur: = Color(0.55, 0.36, 0.22)
	for sx in [-1, 1]:
		_ell(Vector2(sx * 24, 78), 18, 10, fur.darkened(0.15))
	var bc: = Vector2(0, 36 + bob)
	_ell(bc, 56, 48, fur)
	_ell(bc + Vector2(0, 8), 34, 32, Color(0.82, 0.66, 0.46), 0.0)
	var hc: = Vector2(0, -26 + bob)
	for sx in [-1, 1]:
		_disc(hc + Vector2(sx * 28, -26), 14, fur)
		_disc(hc + Vector2(sx * 28, -26), 7, Color(0.82, 0.6, 0.5), 0.0)
	_disc(hc, 38, fur)
	_ell(hc + Vector2(4, 14), 20, 15, Color(0.85, 0.7, 0.5), 2.5)
	_ell(hc + Vector2(4, 6), 8, 6, INK, 0.0)
	_ci.draw_arc(hc + Vector2(4, 16), 7, 0.3, PI - 0.3, 8, INK, 2.5, true)
	_eye(hc + Vector2(-12, -8), 6.0)
	_eye(hc + Vector2(18, -8), 6.0)
	_ell(Vector2(-50, 30 + bob), 14, 22, fur, 3.0, 0.3)
	return {"head": hc, "top": hc.y - 36.0, "hw": 38.0, "hand": Vector2(46, 30 + bob), "chest": bc + Vector2(0, -14), "body": Vector2(56, 48)}


static func _lontra(bob: float) -> Dictionary:
	_shadow(42)
	var fur: = Color(0.48, 0.32, 0.2)
	var tail: = PackedVector2Array([Vector2(-26, 64 + bob), Vector2(-70, 70), Vector2(-86, 58), Vector2(-28, 50 + bob)])
	_poly(tail, fur.darkened(0.1), 3.0)
	for sx in [-1, 1]:
		_ell(Vector2(sx * 16, 80), 12, 7, fur.darkened(0.2))
	var bc: = Vector2(0, 36 + bob)
	_ell(bc, 32, 46, fur)
	_ell(bc + Vector2(2, 6), 20, 34, Color(0.85, 0.72, 0.55), 0.0)
	var hc: = Vector2(2, -24 + bob)
	_disc(hc + Vector2(-22, -18), 8, fur)
	_disc(hc + Vector2(24, -18), 8, fur)
	_ell(hc, 30, 27, fur)
	_ell(hc + Vector2(4, 10), 20, 13, Color(0.9, 0.8, 0.65), 2.5)
	_ell(hc + Vector2(4, 3), 6, 4.5, INK, 0.0)
	for k in 3:
		_ci.draw_line(hc + Vector2(14, 8 + k * 4), hc + Vector2(34, 4 + k * 6), INK, 1.5, true)
		_ci.draw_line(hc + Vector2(-6, 8 + k * 4), hc + Vector2(-26, 4 + k * 6), INK, 1.5, true)
	_eye(hc + Vector2(-10, -8), 6.0)
	_eye(hc + Vector2(16, -8), 6.0)
	# conchinha na pata
	_ell(Vector2(-30, 26 + bob), 9, 7, Color(1.0, 0.82, 0.75), 2.0)
	return {"head": hc, "top": hc.y - 27.0, "hw": 30.0, "hand": Vector2(32, 30 + bob), "chest": bc + Vector2(0, -18), "body": Vector2(32, 46)}


static func _garca(bob: float) -> Dictionary:
	_shadow(36)
	for sx in [-1, 1]:
		_line(Vector2(sx * 10, 40), Vector2(sx * 12, 82), Color(0.95, 0.75, 0.2), 4.0, 2.0)
		_line(Vector2(sx * 12, 82), Vector2(sx * 12 + 12, 84), Color(0.95, 0.75, 0.2), 3.0, 2.0)
	var bc: = Vector2(-6, 22 + bob)
	_ell(bc, 36, 28, Color(0.97, 0.97, 0.98), 3.0, -0.25)
	_poly(PackedVector2Array([bc + Vector2(-30, 0), bc + Vector2(-62, 20), bc + Vector2(-26, 18)]), Color(0.9, 0.92, 0.95), 3.0)
	# pescoço em S
	var n0: = bc + Vector2(16, -16)
	var hc: = Vector2(18, -52 + bob)
	_line(n0, n0 + Vector2(-8, -18), Color(0.97, 0.97, 0.98), 13.0, 3.0)
	_line(n0 + Vector2(-8, -18), hc + Vector2(-4, 10), Color(0.97, 0.97, 0.98), 13.0, 3.0)
	_disc(hc, 20, Color(0.97, 0.97, 0.98))
	_poly(PackedVector2Array([hc + Vector2(14, -2), hc + Vector2(60, 4), hc + Vector2(14, 8)]), Color(0.98, 0.78, 0.2), 2.5)
	_poly(PackedVector2Array([hc + Vector2(-10, -14), hc + Vector2(-40, -30), hc + Vector2(-34, -20), hc + Vector2(-12, -8)]), INK, 0.0)
	_eye(hc + Vector2(4, -4), 5.5)
	return {"head": hc, "top": hc.y - 20.0, "hw": 22.0, "hand": Vector2(28, 26 + bob), "chest": bc + Vector2(6, -6), "body": Vector2(36, 28)}


static func _pinguim(bob: float) -> Dictionary:
	_shadow(42)
	for sx in [-1, 1]:
		_ell(Vector2(sx * 18, 82), 15, 6, Color(1.0, 0.6, 0.15), 2.5)
	var bc: = Vector2(0, 22 + bob)
	_ell(bc, 44, 62, Color(0.16, 0.18, 0.25))
	_ell(bc + Vector2(4, 10), 30, 48, Color(0.98, 0.98, 0.96), 0.0)
	_ell(Vector2(-44, 26 + bob), 12, 30, Color(0.16, 0.18, 0.25), 3.0, 0.35)
	var hc: = Vector2(2, -22 + bob)
	_ell(hc + Vector2(-8, -6), 10, 9, WHITE, 0.0)
	_ell(hc + Vector2(16, -6), 10, 9, WHITE, 0.0)
	_eye(hc + Vector2(-8, -6), 5.5)
	_eye(hc + Vector2(16, -6), 5.5)
	_poly(PackedVector2Array([hc + Vector2(-2, 6), hc + Vector2(18, 4), hc + Vector2(6, 16)]), Color(1.0, 0.6, 0.15), 2.5)
	_ci.draw_circle(hc + Vector2(-20, 8), 5, Color(1.0, 0.55, 0.6, 0.6))
	_ci.draw_circle(hc + Vector2(28, 8), 5, Color(1.0, 0.55, 0.6, 0.6))
	return {"head": hc, "top": hc.y - 22.0, "hw": 34.0, "hand": Vector2(40, 30 + bob), "chest": bc + Vector2(4, 0), "body": Vector2(44, 62)}


static func _gato(bob: float) -> Dictionary:
	_shadow(40)
	var fur: = Color(0.98, 0.6, 0.22)
	var tail: = PackedVector2Array()
	for k in 10:
		var u: = k / 9.0
		tail.append(Vector2(-30 - u * 34, 62 - u * 52 + sin(_t * 3.0 + u * 3.0) * 6.0))
	_ci.draw_polyline(tail, INK, 16.0, true)
	_ci.draw_polyline(tail, fur, 10.0, true)
	for sx in [-1, 1]:
		_ell(Vector2(sx * 16, 80), 12, 7, WHITE)
	var bc: = Vector2(0, 42 + bob)
	_ell(bc, 34, 38, fur)
	_ell(bc + Vector2(4, 8), 18, 26, Color(1.0, 0.92, 0.8), 0.0)
	var hc: = Vector2(2, -14 + bob)
	for sx in [-1, 1]:
		_poly(PackedVector2Array([hc + Vector2(sx * 12, -24), hc + Vector2(sx * 32, -46), hc + Vector2(sx * 34, -12)]), fur, 3.0)
		_poly(PackedVector2Array([hc + Vector2(sx * 18, -24), hc + Vector2(sx * 30, -38), hc + Vector2(sx * 30, -20)]), Color(1.0, 0.7, 0.75), 0.0)
	_ell(hc, 36, 30, fur)
	for k in 3:
		_ci.draw_line(hc + Vector2(-8 + k * 8, -30), hc + Vector2(-6 + k * 8, -20), fur.darkened(0.35), 3.0, true)
	_ell(hc + Vector2(4, 10), 14, 9, Color(1.0, 0.92, 0.8), 0.0)
	_poly(PackedVector2Array([hc + Vector2(0, 4), hc + Vector2(8, 4), hc + Vector2(4, 9)]), Color(1.0, 0.5, 0.55), 1.5)
	for k in 2:
		_ci.draw_line(hc + Vector2(18, 8 + k * 5), hc + Vector2(42, 4 + k * 8), INK, 1.5, true)
		_ci.draw_line(hc + Vector2(-10, 8 + k * 5), hc + Vector2(-34, 4 + k * 8), INK, 1.5, true)
	# olhos de gato (pupila fina)
	for ex in [-12.0, 18.0]:
		var e: = hc + Vector2(ex, -6)
		_ci.draw_circle(e, 7.5, Color(0.7, 0.95, 0.35))
		_ci.draw_arc(e, 7.5, 0, TAU, 14, INK, 2.0, true)
		_ci.draw_colored_polygon(_ellp(e + Vector2(1, 0), 2.2, 6.0, 10), INK)
	for k in 3:
		_ci.draw_line(bc + Vector2(-30, -14 + k * 12), bc + Vector2(-16, -12 + k * 12), fur.darkened(0.35), 3.5, true)
	return {"head": hc, "top": hc.y - 30.0, "hw": 36.0, "hand": Vector2(34, 36 + bob), "chest": bc + Vector2(0, -14), "body": Vector2(34, 38)}


static func _capivara(bob: float) -> Dictionary:
	_shadow(58)
	var fur: = Color(0.62, 0.44, 0.28)
	for sx in [-1, 1]:
		_ell(Vector2(sx * 30, 80), 14, 8, fur.darkened(0.25))
	var bc: = Vector2(-6, 40 + bob)
	_ell(bc, 62, 42, fur)
	_ell(bc + Vector2(-20, -10), 26, 12, fur.lightened(0.12), 0.0, -0.2)
	# cabeça quadradona e calma
	var hc: = Vector2(24, -10 + bob)
	var head: = PackedVector2Array([hc + Vector2(-30, -24), hc + Vector2(24, -26), hc + Vector2(40, -8), hc + Vector2(42, 18), hc + Vector2(22, 26), hc + Vector2(-26, 22), hc + Vector2(-34, 0)])
	_poly(head, fur)
	_disc(hc + Vector2(-20, -26), 8, fur)
	_ell(hc + Vector2(30, 6), 7, 5, INK, 0.0)
	_ci.draw_line(hc + Vector2(26, 16), hc + Vector2(36, 16), INK, 2.0, true)
	_eye(hc + Vector2(0, -8), 6.0, Vector2(0.2, 0.15), true)
	# a laranjinha zen na cabeça
	var o: = hc + Vector2(-2, -34 + sin(_t * 1.5) * 1.5)
	_disc(o, 9, Color(1.0, 0.6, 0.12), 2.5)
	_poly(PackedVector2Array([o + Vector2(0, -8), o + Vector2(10, -14), o + Vector2(4, -6)]), Color(0.35, 0.7, 0.25), 1.5)
	return {"head": hc, "top": hc.y - 26.0, "hw": 34.0, "hand": Vector2(44, 40 + bob), "chest": bc + Vector2(16, -12), "body": Vector2(62, 42)}


# ---------------------------------------------------------------- enfeites de nível

static func _hat(a: Dictionary, hid: String, crowned: bool) -> void:
	var hc: Vector2 = a["head"]
	var top: float = a["top"]
	var hw: float = minf(float(a["hw"]), 34.0)
	var col: = {"pato": Color(0.35, 0.6, 0.3), "urso": Color(0.85, 0.3, 0.25), "lontra": Color(0.3, 0.5, 0.75),
		"garca": Color(0.95, 0.85, 0.4), "pinguim": Color(0.9, 0.25, 0.3), "gato": Color(0.55, 0.35, 0.75),
		"capivara": Color(0.95, 0.75, 0.3)}.get(hid, Color(0.35, 0.6, 0.3)) as Color
	var b: = Vector2(hc.x, top + 8)
	if hid == "capivara":
		b.x -= 18
	# chapéu de pescador (bucket hat) com anzol enfeitado
	_poly(PackedVector2Array([b + Vector2(-hw * 1.15, 4), b + Vector2(hw * 1.15, 4), b + Vector2(hw * 0.9, -6), b + Vector2(-hw * 0.9, -6)]), col.darkened(0.15), 2.5)
	_poly(PackedVector2Array([b + Vector2(-hw * 0.8, -4), b + Vector2(-hw * 0.6, -26), b + Vector2(hw * 0.6, -26), b + Vector2(hw * 0.8, -4)]), col, 2.5)
	_ci.draw_line(b + Vector2(-hw * 0.78, -8), b + Vector2(hw * 0.78, -8), col.lightened(0.35), 4.0)
	_ci.draw_arc(b + Vector2(hw * 0.4, -14), 4, 0, PI * 1.4, 8, Color(0.7, 0.72, 0.78), 2.0, true)
	_ci.draw_circle(b + Vector2(hw * 0.4 + 4, -18), 3, Color(1.0, 0.35, 0.35))
	if crowned:
		var cb: = b + Vector2(0, -26)
		_poly(PackedVector2Array([cb + Vector2(-18, 0), cb + Vector2(-18, -16), cb + Vector2(-9, -7), cb + Vector2(0, -20), cb + Vector2(9, -7), cb + Vector2(18, -16), cb + Vector2(18, 0)]), GOLD, 2.5)
		_ci.draw_circle(cb + Vector2(0, -6), 3.5, Color(0.9, 0.2, 0.3))
		_sparkle(cb + Vector2(22 + sin(_t * 4.0) * 2.0, -18), 5.0)


static func _vest(a: Dictionary) -> void:
	var c: Vector2 = a["chest"]
	var bd: Vector2 = a["body"]
	var w: = minf(bd.x * 0.7, 30.0)
	var h: = minf(bd.y * 0.7, 30.0)
	var vc: = Color(0.36, 0.5, 0.32)
	_poly(PackedVector2Array([c + Vector2(-w, -h * 0.6), c + Vector2(-w * 0.2, -h * 0.6), c + Vector2(-w * 0.1, h), c + Vector2(-w * 1.05, h * 0.9)]), vc, 2.5)
	_poly(PackedVector2Array([c + Vector2(w * 0.2, -h * 0.6), c + Vector2(w, -h * 0.6), c + Vector2(w * 1.05, h * 0.9), c + Vector2(w * 0.1, h)]), vc, 2.5)
	for sx in [-1, 1]:
		var pk: = Rect2(c + Vector2(sx * w * 0.6 - 7, h * 0.15), Vector2(14, 11))
		_ci.draw_rect(pk, vc.darkened(0.2))
		_ci.draw_rect(pk, INK, false, 2.0)
	# boia pendurada no bolso
	_ci.draw_circle(c + Vector2(-w * 0.6, h * 0.1), 4, Color(0.9, 0.25, 0.2))


static func _scarf_medal(a: Dictionary) -> void:
	var hc: Vector2 = a["head"]
	var c: Vector2 = a["chest"]
	var hw: float = minf(float(a["hw"]), 32.0)
	var y: = hc.y + hw * 0.85
	var sc: = Color(0.9, 0.25, 0.22)
	_poly(PackedVector2Array([Vector2(hc.x - hw * 0.8, y - 5), Vector2(hc.x + hw * 0.8, y - 5), Vector2(hc.x + hw * 0.7, y + 6), Vector2(hc.x - hw * 0.7, y + 6)]), sc, 2.5)
	_poly(PackedVector2Array([Vector2(hc.x - hw * 0.5, y), Vector2(hc.x - hw * 0.3, y + 26 + sin(_t * 4.0) * 3.0), Vector2(hc.x - hw * 0.05, y + 22)]), sc.darkened(0.1), 2.5)
	var m: = c + Vector2(4, 6)
	_ci.draw_line(Vector2(hc.x - 6, y + 4), m, Color(0.3, 0.45, 0.85), 3.0)
	_ci.draw_line(Vector2(hc.x + 8, y + 4), m, Color(0.3, 0.45, 0.85), 3.0)
	_disc(m, 9, GOLD, 2.5)
	_mini_fish(m + Vector2(1, 0), 4.5, Color(1.0, 0.92, 0.55))


static func _hand_rod(a: Dictionary, stage: int) -> void:
	var h: Vector2 = a["hand"]
	var tip: = h + Vector2(44, -96)
	var col: = Color(0.72, 0.45, 0.22) if stage < 3 else GOLD
	_line(h + Vector2(-8, 14), tip, col, 4.5, 2.0)
	_disc(h + Vector2(-2, 4), 6, Color(0.7, 0.72, 0.78), 2.0)
	var bob: = tip + Vector2(10 + sin(_t * 2.0) * 3.0, 62)
	_ci.draw_line(tip, bob, Color(1, 1, 1, 0.9), 1.5, true)
	_ci.draw_circle(bob, 6, WHITE)
	_ci.draw_colored_polygon(_half(bob, 6), Color(0.9, 0.22, 0.2))
	_ci.draw_arc(bob, 6, 0, TAU, 12, INK, 1.5, true)
	_disc(h, 8, Color(0, 0, 0, 0), 0.0)


static func _half(c: Vector2, r: float) -> PackedVector2Array:
	var pts: = PackedVector2Array()
	for i in 9:
		var a: = PI * i / 8.0
		pts.append(c + Vector2(cos(a), sin(a)) * r)
	return pts


static func _aura() -> void:
	var pulse: = 0.5 + 0.5 * sin(_t * 2.5)
	_ci.draw_circle(Vector2(0, 0), 96.0, Color(1.0, 0.9, 0.4, 0.1 + 0.08 * pulse))
	_ci.draw_circle(Vector2(0, 0), 78.0, Color(1.0, 0.95, 0.6, 0.08))
	for k in 6:
		var a: = _t * 0.8 + TAU * k / 6.0
		_ci.draw_circle(Vector2(cos(a) * 88.0, sin(a) * 40.0), 3.0 + 2.0 * pulse, Color(1, 1, 0.8, 0.8))


static func _orbit_fish() -> void:
	var a: = _t * 1.4
	var p: = Vector2(cos(a) * 78.0, -30.0 + sin(a) * 26.0)
	_mini_fish(p, 9.0, GOLD, -1.0 if sin(a) > 0.0 else 1.0)


# ---------------------------------------------------------------- loja

const ROD_COLORS: = {"vara_bambu": Color(0.82, 0.72, 0.38), "vara_fibra": Color(0.3, 0.55, 0.9), "vara_carbono": Color(0.22, 0.22, 0.26),
	"vara_telescopica": Color(0.75, 0.78, 0.84), "vara_mestre": Color(0.98, 0.76, 0.16), "vara_arpao": Color(0.55, 0.3, 0.6)}


static func rod_color(gid: String) -> Color:
	return ROD_COLORS.get(gid, Color(0.72, 0.45, 0.22))


static func draw_shop_item(ci: CanvasItem, item_id: String, rect: Rect2, t: float) -> bool:
	# sprite de IA (cobre também os itens da pesca listados em shop_art.gd)
	var sp: = SPR.tex("pesca", "loja_" + item_id)
	if sp != null:
		var r: = rect.grow(-minf(rect.size.x, rect.size.y) * 0.06)
		SPR.draw_fit(ci, sp, Rect2(r.position + Vector2(0, sin(t * 2.4) * r.size.y * 0.02), r.size))
		return true
	var known: = item_id.begins_with("vara_") and ROD_COLORS.has(item_id) or item_id.begins_with("isca_") or item_id.begins_with("barco_") \
		or item_id in ["molinete", "rede"]
	if not known:
		return false
	var s: = minf(rect.size.x, rect.size.y) / 200.0
	if s <= 0.0:
		return true
	_ci = ci
	_t = t
	_base = Transform2D(0.0, Vector2(s, s), 0.0, rect.get_center())
	ci.draw_set_transform_matrix(_base)
	if item_id.begins_with("vara_"):
		_rod_item(item_id)
	elif item_id.begins_with("barco_"):
		_boat_item(item_id)
	else:
		match item_id:
			"isca_minhoca": _worm_item()
			"isca_milho": _corn_item()
			"isca_camarao": _shrimp_item()
			"isca_grilo": _cricket_item()
			"isca_queijo": _cheese_item()
			"isca_brilho": _glow_item()
			"isca_lula": _squid_item()
			"isca_dourada": _spoon_item()
			"molinete": _reel_item()
			"rede": _net_item()
	ci.draw_set_transform_matrix(Transform2D.IDENTITY)
	return true


static func _rod_item(gid: String) -> void:
	var col: = rod_color(gid)
	var a: = Vector2(-70, 70)
	var b: = Vector2(66, -74)
	_ci.draw_circle(Vector2(0, 0), 84, Color(col, 0.15))
	_line(a, b, col, 9.0, 3.0)
	match gid:
		"vara_bambu":
			for k in 5:
				var q: = a.lerp(b, 0.15 + k * 0.17)
				_ci.draw_line(q + Vector2(-6, -6), q + Vector2(6, 6), col.darkened(0.35), 3.0, true)
			_poly(PackedVector2Array([a.lerp(b, 0.5) + Vector2(0, -4), a.lerp(b, 0.5) + Vector2(18, -18), a.lerp(b, 0.5) + Vector2(10, 0)]), Color(0.45, 0.75, 0.3), 2.0)
		"vara_fibra":
			_ci.draw_line(a.lerp(b, 0.1), a.lerp(b, 0.9), Color(1, 1, 1, 0.5), 2.5, true)
		"vara_carbono":
			for k in 4:
				var q: = a.lerp(b, 0.2 + k * 0.2)
				_ci.draw_line(q + Vector2(-5, -5), q + Vector2(5, 5), Color(0.9, 0.2, 0.2), 4.0, true)
		"vara_telescopica":
			for k in 3:
				var q: = a.lerp(b, 0.3 + k * 0.22)
				_disc(q, 7, col.lightened(0.2), 2.0)
			var e: = b + Vector2(10, -10) + Vector2(1, -1) * sin(_t * 3.0) * 6.0
			_line(b, e, col.lightened(0.3), 4.0, 2.0)
		"vara_mestre":
			_disc(a.lerp(b, 0.12), 10, Color(0.85, 0.2, 0.35), 2.5)
			for k in 3:
				_sparkle(Vector2(cos(_t * 1.5 + k * 2.1) * 60.0, sin(_t * 1.5 + k * 2.1) * 50.0), 8.0)
		"vara_arpao":
			_poly(PackedVector2Array([b + Vector2(-4, 10), b + Vector2(22, -22), b + Vector2(10, 4)]), Color(0.8, 0.82, 0.88), 2.5)
			_poly(PackedVector2Array([b + Vector2(6, -6), b + Vector2(-6, -10), b + Vector2(2, 0)]), Color(0.8, 0.82, 0.88), 2.0)
	# molinete e linha com boia
	var rc: = a.lerp(b, 0.2)
	_disc(rc + Vector2(8, 6), 14, Color(0.7, 0.72, 0.78), 3.0)
	_ci.draw_line(rc + Vector2(8, 6), rc + Vector2(8, 6) + Vector2(12, 0).rotated(_t * 2.0), INK, 3.0, true)
	var bob: = b + Vector2(-4, 110 + sin(_t * 2.0) * 4.0)
	_ci.draw_line(b, bob, Color(1, 1, 1, 0.9), 2.0, true)
	_ci.draw_circle(bob, 10, WHITE)
	_ci.draw_colored_polygon(_half(bob, 10), Color(0.9, 0.22, 0.2))
	_ci.draw_arc(bob, 10, 0, TAU, 16, INK, 2.5, true)


static func _boat_item(gid: String) -> void:
	var wy: = 46.0
	# água
	var wave: = PackedVector2Array()
	for k in 21:
		var x: = -96.0 + k * 9.6
		wave.append(Vector2(x, wy + sin(x * 0.08 + _t * 2.0) * 4.0))
	wave.append(Vector2(96, 96))
	wave.append(Vector2(-96, 96))
	var wc: = Color(0.45, 0.72, 0.95)
	if gid == "barco_gelo":
		wc = Color(0.7, 0.88, 1.0)
	elif gid == "barco_balao":
		wc = Color(1, 1, 1, 0)
	var rock: = sin(_t * 2.0) * 0.06
	match gid:
		"barco_canoa":
			_ci.draw_colored_polygon(wave, wc)
			_ci.draw_set_transform_matrix(_cur() * Transform2D(rock, Vector2(0, 30)))
			_poly(PackedVector2Array([Vector2(-80, -6), Vector2(80, -6), Vector2(60, 16), Vector2(-60, 16)]), Color(0.65, 0.42, 0.24))
			_ci.draw_line(Vector2(-70, 0), Vector2(70, 0), Color(0.8, 0.58, 0.34), 3.0)
			_line(Vector2(20, -50), Vector2(-10, 30), Color(0.75, 0.55, 0.3), 5.0, 2.0)
			_ell(Vector2(-12, 36), 8, 14, Color(0.75, 0.55, 0.3), 2.5, 0.35)
		"barco_traineira":
			_ci.draw_colored_polygon(wave, wc)
			_ci.draw_set_transform_matrix(_cur() * Transform2D(rock, Vector2(0, 26)))
			_poly(PackedVector2Array([Vector2(-84, -10), Vector2(84, -18), Vector2(64, 18), Vector2(-70, 18)]), Color(0.25, 0.45, 0.75))
			_ci.draw_line(Vector2(-78, 2), Vector2(76, -4), WHITE, 4.0)
			_poly(PackedVector2Array([Vector2(-10, -12), Vector2(-10, -50), Vector2(34, -50), Vector2(34, -14)]), Color(0.95, 0.92, 0.85))
			_ci.draw_rect(Rect2(Vector2(0, -42), Vector2(12, 12)), Color(0.5, 0.75, 0.95))
			_ci.draw_rect(Rect2(Vector2(18, -42), Vector2(10, 12)), Color(0.5, 0.75, 0.95))
			_line(Vector2(-50, -12), Vector2(-50, -90), Color(0.6, 0.45, 0.3), 4.0, 2.0)
			_ci.draw_line(Vector2(-50, -86), Vector2(30, -50), INK, 1.5, true)
			_ci.draw_line(Vector2(-50, -86), Vector2(-84, -12), INK, 1.5, true)
			_mini_fish(Vector2(60, -30), 8, Color(0.7, 0.85, 0.95))
		"barco_gelo":
			_ci.draw_colored_polygon(wave, wc)
			for k in 4:
				var ip: = Vector2(-80 + k * 50, 60 + (k % 2) * 10)
				_poly(PackedVector2Array([ip + Vector2(-14, 0), ip + Vector2(-6, -10), ip + Vector2(12, -8), ip + Vector2(14, 4), ip + Vector2(0, 8)]), Color(0.95, 0.98, 1.0), 2.0)
			_ci.draw_set_transform_matrix(_cur() * Transform2D(rock, Vector2(0, 24)))
			_poly(PackedVector2Array([Vector2(-74, -12), Vector2(60, -12), Vector2(92, 4), Vector2(60, 18), Vector2(-66, 18)]), Color(0.86, 0.22, 0.2))
			_poly(PackedVector2Array([Vector2(60, -12), Vector2(92, 4), Vector2(60, 18)]), Color(0.75, 0.78, 0.84), 3.0)
			_poly(PackedVector2Array([Vector2(-40, -12), Vector2(-40, -48), Vector2(10, -48), Vector2(10, -12)]), Color(0.95, 0.95, 0.92))
			_line(Vector2(-20, -48), Vector2(-20, -70), Color(0.3, 0.3, 0.34), 10.0, 3.0)
			for k in 3:
				_ci.draw_circle(Vector2(-16 + k * 8, -82 - k * 10 - fmod(_t * 10.0, 10.0)), 6 + k * 2, Color(0.9, 0.9, 0.95, 0.8))
			# floco de neve
			for k in 3:
				var a: = TAU * k / 6.0
				_ci.draw_line(Vector2(56, -60) + Vector2(cos(a), sin(a)) * 12, Vector2(56, -60) - Vector2(cos(a), sin(a)) * 12, Color(0.55, 0.8, 1.0), 3.0, true)
		"barco_balao":
			var fy: = sin(_t * 1.5) * 6.0
			for k in 3:
				_ci.draw_circle(Vector2(-70 + k * 70, 70), 16, Color(1, 1, 1, 0.9))
			_ci.draw_set_transform_matrix(_cur() * Transform2D(0.0, Vector2(0, fy)))
			var bc: = Vector2(0, -44)
			_ell(bc, 52, 46, Color(0.95, 0.45, 0.55))
			for k in 3:
				_ci.draw_arc(bc, 46 - k * 16, PI * 0.5 - 0.6, PI * 0.5 + 0.6, 8, Color(1, 1, 1, 0.35), 3.0, true)
			_ci.draw_line(bc + Vector2(-30, 38), Vector2(-40, 30), INK, 2.0, true)
			_ci.draw_line(bc + Vector2(30, 38), Vector2(40, 30), INK, 2.0, true)
			_poly(PackedVector2Array([Vector2(-60, 30), Vector2(60, 30), Vector2(44, 52), Vector2(-44, 52)]), Color(0.65, 0.42, 0.24))
			_ci.draw_line(Vector2(-52, 38), Vector2(52, 38), Color(0.8, 0.58, 0.34), 3.0)
	_ci.draw_set_transform_matrix(_base)


static var _base: = Transform2D.IDENTITY


static func _cur() -> Transform2D:
	return _base


static func _worm_item() -> void:
	var pts: = PackedVector2Array()
	for k in 24:
		var u: = k / 23.0
		pts.append(Vector2(-60 + u * 120, sin(u * 9.0 + _t * 3.0) * 22.0 * (0.4 + u * 0.6)))
	_ci.draw_polyline(pts, INK, 30.0, true)
	_ci.draw_polyline(pts, Color(0.95, 0.5, 0.55), 23.0, true)
	for k in range(3, 22, 4):
		_ci.draw_circle(pts[k], 4.0, Color(0.85, 0.38, 0.45))
	var hd: = pts[23]
	_eye(hd + Vector2(-4, -6), 6.0)
	_eye(hd + Vector2(8, -6), 6.0)
	_ci.draw_arc(hd + Vector2(2, 4), 5, 0.3, PI - 0.3, 8, INK, 2.5, true)
	_line(Vector2(-70, -40), Vector2(-62, 0), Color(0.7, 0.72, 0.78), 3.0, 1.5)
	_ci.draw_arc(Vector2(-58, 2), 8, 0, PI, 10, Color(0.7, 0.72, 0.78), 3.0, true)


static func _corn_item() -> void:
	for sx in [-1, 1]:
		_poly(PackedVector2Array([Vector2(0, 70), Vector2(sx * 46, 10), Vector2(sx * 40, -40), Vector2(sx * 8, 40)]), Color(0.45, 0.75, 0.3))
	_ell(Vector2(0, -6), 30, 66, Color(1.0, 0.82, 0.25))
	for row in 7:
		for col in 3:
			_ci.draw_circle(Vector2(-14 + col * 14, -54 + row * 16), 5.5, Color(1.0, 0.9, 0.45))
	for k in 3:
		_ci.draw_arc(Vector2(40 + k * 10, -50), 8, -PI * 0.5, PI * 0.5, 8, Color(0.85, 0.7, 0.5, 0.7), 2.5, true)


static func _shrimp_item() -> void:
	var pts: = PackedVector2Array()
	for k in 12:
		var a: = PI * 0.2 + k * 0.22
		pts.append(Vector2(cos(a) * 50.0, sin(a) * 50.0 - 10.0))
	for k in range(pts.size() - 1, -1, -1):
		var a: = PI * 0.2 + k * 0.22
		pts.append(Vector2(cos(a) * 22.0, sin(a) * 22.0 - 10.0))
	_poly(pts, Color(1.0, 0.55, 0.45))
	for k in 5:
		var a: = PI * 0.3 + k * 0.45
		_ci.draw_line(Vector2(cos(a), sin(a)) * 24.0 + Vector2(0, -10), Vector2(cos(a), sin(a)) * 48.0 + Vector2(0, -10), Color(0.9, 0.4, 0.35), 3.0, true)
	var hd: = Vector2(cos(PI * 0.2), sin(PI * 0.2)) * 36.0 + Vector2(0, -10)
	_eye(hd + Vector2(6, -10), 6.0)
	for k in 2:
		_ci.draw_polyline(PackedVector2Array([hd, hd + Vector2(30, -30 - k * 12), hd + Vector2(60, -26 - k * 20)]), INK, 2.0, true)
	_poly(PackedVector2Array([Vector2(-34, 30), Vector2(-60, 40), Vector2(-46, 18)]), Color(1.0, 0.45, 0.4), 2.5)


static func _cricket_item() -> void:
	var hop: = absf(sin(_t * 3.0)) * -14.0
	var c: = Vector2(0, 10 + hop)
	for sx in [-1, 1]:
		_ci.draw_polyline(PackedVector2Array([c + Vector2(sx * 10, 10), c + Vector2(sx * 40, -20), c + Vector2(sx * 54, 40)]), INK, 5.0, true)
		_ci.draw_polyline(PackedVector2Array([c + Vector2(sx * 10, 10), c + Vector2(sx * 40, -20), c + Vector2(sx * 54, 40)]), Color(0.35, 0.65, 0.25), 3.0, true)
	_ell(c, 50, 22, Color(0.45, 0.78, 0.3))
	_ell(c + Vector2(-6, -8), 36, 12, Color(0.6, 0.85, 0.4), 2.0)
	_disc(c + Vector2(48, -6), 18, Color(0.45, 0.78, 0.3))
	_eye(c + Vector2(54, -10), 6.0)
	for k in 2:
		_ci.draw_polyline(PackedVector2Array([c + Vector2(56, -20), c + Vector2(70 + k * 10, -60), c + Vector2(90 + k * 6, -70)]), INK, 2.0, true)


static func _cheese_item() -> void:
	_poly(PackedVector2Array([Vector2(-70, 40), Vector2(70, 40), Vector2(70, -10), Vector2(-40, -46)]), Color(1.0, 0.82, 0.3))
	_poly(PackedVector2Array([Vector2(-70, 40), Vector2(70, 40), Vector2(70, 56), Vector2(-70, 56)]), Color(0.95, 0.7, 0.2))
	for h: Vector3 in [Vector3(-20, 10, 10), Vector3(30, 20, 8), Vector3(10, -10, 6), Vector3(48, 2, 5)]:
		_ci.draw_circle(Vector2(h.x, h.y), h.z, Color(0.92, 0.66, 0.18))
	for k in 3:
		var x: = -40 + k * 34
		var pts: = PackedVector2Array()
		for j in 8:
			pts.append(Vector2(x + sin(j * 1.2 + _t * 3.0 + k) * 6.0, -50 - j * 6))
		_ci.draw_polyline(pts, Color(0.45, 0.7, 0.3, 0.8), 3.5, true)


static func _glow_item() -> void:
	var pulse: = 0.5 + 0.5 * sin(_t * 4.0)
	_ci.draw_circle(Vector2.ZERO, 80, Color(0.6, 0.9, 1.0, 0.12 + 0.12 * pulse))
	_ci.draw_circle(Vector2.ZERO, 54, Color(0.7, 1.0, 0.9, 0.15 + 0.1 * pulse))
	_ell(Vector2.ZERO, 46, 22, Color(0.55, 1.0, 0.85))
	_ci.draw_colored_polygon(_ellp(Vector2(-6, -6), 30, 8, 14), Color(1, 1, 1, 0.6))
	_poly(PackedVector2Array([Vector2(-44, 0), Vector2(-74, -20), Vector2(-74, 20)]), Color(0.4, 0.85, 1.0))
	_disc(Vector2(26, -4), 7, WHITE, 2.0)
	_ci.draw_circle(Vector2(28, -4), 3.5, INK)
	_ci.draw_arc(Vector2(48, 18), 14, -PI * 0.5, PI * 0.8, 12, Color(0.7, 0.72, 0.78), 3.5, true)
	for k in 4:
		_sparkle(Vector2(cos(_t + k * 1.6) * 70.0, sin(_t * 1.3 + k * 1.6) * 50.0), 7.0, Color(0.8, 1.0, 1.0))


static func _squid_item() -> void:
	for k in 5:
		var x: = -32 + k * 16
		var pts: = PackedVector2Array()
		for j in 7:
			pts.append(Vector2(x + sin(_t * 3.0 + k + j * 0.6) * 6.0, 20 + j * 9))
		_ci.draw_polyline(pts, INK, 10.0, true)
		_ci.draw_polyline(pts, Color(0.75, 0.6, 0.95), 6.0, true)
	_poly(PackedVector2Array([Vector2(-40, 24), Vector2(-34, -40), Vector2(0, -80), Vector2(34, -40), Vector2(40, 24)]), Color(0.8, 0.65, 1.0))
	_eye(Vector2(-14, 0), 8.0)
	_eye(Vector2(14, 0), 8.0)
	for k in 3:
		var p: = Vector2(cos(_t * 2.0 + k * 2.1) * 70.0, sin(_t * 2.0 + k * 2.1) * 40.0 - 20.0)
		_ci.draw_polyline(PackedVector2Array([p, p + Vector2(8, 10), p + Vector2(0, 14), p + Vector2(10, 26)]), Color(1.0, 0.95, 0.3), 4.0, true)


static func _spoon_item() -> void:
	_ci.draw_circle(Vector2.ZERO, 80, Color(1.0, 0.85, 0.3, 0.15))
	_ell(Vector2(0, 0), 34, 56, GOLD, 3.0, 0.5)
	_ci.draw_colored_polygon(_ellp(Vector2(-8, -14), 12, 26, 14, 0.5), Color(1, 1, 0.8, 0.7))
	_disc(Vector2(28, -50), 8, Color(0.7, 0.72, 0.78), 2.5)
	_ci.draw_arc(Vector2(-30, 54), 12, 0, PI * 1.3, 12, Color(0.7, 0.72, 0.78), 4.0, true)
	for k in 5:
		_sparkle(Vector2(cos(_t * 1.2 + k * 1.25) * 72.0, sin(_t * 1.2 + k * 1.25) * 60.0), 7.0)


static func _reel_item() -> void:
	_line(Vector2(-80, 50), Vector2(80, 50), Color(0.72, 0.45, 0.22), 10.0, 3.0)
	_line(Vector2(0, 50), Vector2(0, 26), Color(0.6, 0.62, 0.68), 10.0, 3.0)
	_disc(Vector2(0, -10), 46, Color(0.62, 0.65, 0.72), 3.0)
	_disc(Vector2(0, -10), 30, Color(0.85, 0.3, 0.25), 3.0)
	for k in 4:
		_ci.draw_arc(Vector2(0, -10), 18 + k * 3, 0, TAU, 20, Color(0.95, 0.5, 0.45), 1.5, true)
	var arm: = Vector2(40, 0).rotated(_t * 4.0)
	_line(Vector2(0, -10), Vector2(0, -10) + arm, Color(0.4, 0.42, 0.48), 6.0, 2.0)
	_disc(Vector2(0, -10) + arm, 9, Color(0.98, 0.9, 0.6), 2.5)
	# setinhas de "sozinho"
	for k in 2:
		var a: = _t * 4.0 + PI * k
		var p: = Vector2(cos(a), sin(a)) * 66.0 + Vector2(0, -10)
		_poly(PackedVector2Array([p, p + Vector2(-8, -4).rotated(a), p + Vector2(-4, 8).rotated(a)]), _green(), 2.0)


static func _green() -> Color:
	return Color(0.3, 0.72, 0.25)


static func _net_item() -> void:
	var c: = Vector2(0, 10)
	_ell(c, 70, 58, Color(0.9, 0.85, 0.7, 0.35), 0.0)
	for k in 9:
		var x: = -64 + k * 16
		_ci.draw_line(Vector2(x, -40), Vector2(x * 0.7, 64), Color(0.55, 0.4, 0.25), 2.5, true)
	for k in 7:
		var y: = -36 + k * 16
		_ci.draw_line(Vector2(-66 + k * 2, y), Vector2(66 - k * 2, y), Color(0.55, 0.4, 0.25), 2.5, true)
	_line(Vector2(-68, -42), Vector2(68, -42), Color(0.72, 0.45, 0.22), 6.0, 2.5)
	var cols: = [Color(0.95, 0.6, 0.3), Color(0.5, 0.75, 0.95), Color(0.98, 0.85, 0.3)]
	for k in 3:
		_mini_fish(Vector2(-30 + k * 30, 10 + (k % 2) * 22 + sin(_t * 3.0 + k) * 4.0), 14.0, cols[k], 1.0 if k % 2 == 0 else -1.0)
