extends RefCounted



const Ui = preload("res://scripts/game/ui.gd")
const DADOS = preload("res://scripts/minigames/expedicao_dados.gd")
const BICHOS = preload("res://scripts/minigames/expedicao_bichos.gd")
const SPR = preload("res://scripts/minigames/sprites.gd")
const INK: = Color(0.2, 0.1, 0.07)
const GAME: = "expedicao"
const CENARIO: = ["brejo", "mina", "torre", "castelo"]

var cv: CanvasItem
var t: = 0.0
var font: Font
var world: = 0


# ---------------------------------------------------------------- sprites IA (fase 7)
# Cada peça pede o seu PNG em art/ia/expedicao; sem ele cai no desenho por código.

func sp(name: String) -> Texture2D:
	return SPR.tex(GAME, name)


# sprite com a base (pé) em `foot`, cabendo em w x h, espelhado se flip < 0;
# sq achata/estica a partir do pé (respiração, desmaio)
func sp_foot(tx: Texture2D, foot: Vector2, w: float, h: float, flip: = 1.0, mod: = Color.WHITE, sq: = Vector2.ONE) -> void:
	var sz: = tx.get_size()
	var s: = sz * minf(w / sz.x, h / sz.y)
	cv.draw_set_transform(foot, 0.0, Vector2((-1.0 if flip < 0.0 else 1.0) * sq.x, sq.y))
	cv.draw_texture_rect(tx, Rect2(-s.x * 0.5, -s.y, s.x, s.y), false, mod)
	cv.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


# ícone centrado em c cabendo num quadrado de lado `side`
func sp_icon(tx: Texture2D, c: Vector2, side: float, mod: = Color.WHITE) -> void:
	SPR.draw_fit(cv, tx, Rect2(c - Vector2(side, side) * 0.5, Vector2(side, side)), mod)


func ell(c: Vector2, rx: float, ry: float, col: Color) -> void :
	cv.draw_set_transform(c, 0.0, Vector2(rx / ry, 1.0))
	cv.draw_circle(Vector2.ZERO, ry, col)
	cv.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func ball(c: Vector2, r: float, col: Color) -> void :
	cv.draw_circle(c, r + 3.5, INK)
	cv.draw_circle(c, r, col)


func text(c: Vector2, s: String, size: int, col: Color, outline: = 0, ocol: = INK) -> void :
	var w: = font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var p: = Vector2(c.x - w * 0.5, c.y)
	if outline > 0:
		cv.draw_string_outline(font, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, outline, ocol)
	cv.draw_string(font, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, col)


func wrap(p: Vector2, s: String, width: float, size: int, col: Color, lines: = 3) -> void :
	cv.draw_multiline_string(font, p, s, HORIZONTAL_ALIGNMENT_CENTER, width, size, lines, col)


func bar(r: Rect2, v: int, mx: int, col: Color) -> void :
	cv.draw_rect(Rect2(r.position - Vector2(3, 3), r.size + Vector2(6, 6)), INK)
	cv.draw_rect(r, Color(0.25, 0.15, 0.12))
	var f: = clampf(v / float(maxi(1, mx)), 0.0, 1.0)
	if f > 0.0:
		cv.draw_rect(Rect2(r.position, Vector2(r.size.x * f, r.size.y)), col)
		cv.draw_rect(Rect2(r.position + Vector2(2, 2), Vector2(maxf(0, r.size.x * f - 4), r.size.y * 0.3)), Color(1, 1, 1, 0.4))
	if r.size.y >= 18:
		text(Vector2(r.get_center().x, r.end.y - 4), "%d / %d" % [v, mx], 15, Color(1, 1, 1), 4)


func eye(c: Vector2, r: float, look: Vector2) -> void :
	cv.draw_circle(c, r + 2.5, INK)
	cv.draw_circle(c, r, Color(1, 1, 1))
	cv.draw_circle(c + look * r * 0.4, r * 0.5, INK)
	cv.draw_circle(c + look * r * 0.4 + Vector2( - r * 0.15, - r * 0.18), r * 0.16, Color(1, 1, 1))


func x_eye(c: Vector2, r: float) -> void :
	cv.draw_line(c - Vector2(r, r) * 0.7, c + Vector2(r, r) * 0.7, INK, 3.0)
	cv.draw_line(c + Vector2( - r, r) * 0.7, c + Vector2(r, - r) * 0.7, INK, 3.0)


func crown(c: Vector2, s: float) -> void :
	var pts: = PackedVector2Array([c + Vector2( - s, s * 0.5), c + Vector2( - s, - s * 0.4), c + Vector2( - s * 0.5, s * 0.05), 
		c + Vector2(0, - s * 0.6), c + Vector2(s * 0.5, s * 0.05), c + Vector2(s, - s * 0.4), c + Vector2(s, s * 0.5)])
	cv.draw_colored_polygon(pts, Ui.GOLD)
	pts.append(pts[0])
	cv.draw_polyline(pts, INK, 3.0)
	cv.draw_circle(c + Vector2(0, s * 0.15), s * 0.16, Color(0.9, 0.2, 0.25))


func tri(a: Vector2, b: Vector2, c: Vector2, col: Color) -> void :
	cv.draw_colored_polygon(PackedVector2Array([a, b, c]), col)
	cv.draw_polyline(PackedVector2Array([a, b, c, a]), INK, 2.5)


func box(r: Rect2, col: Color, bw: = 3.0) -> void :
	cv.draw_rect(Rect2(r.position - Vector2(bw, bw), r.size + Vector2(bw, bw) * 2.0), INK)
	cv.draw_rect(r, col)


func poly(pts: PackedVector2Array, col: Color, bw: = 3.0) -> void :
	cv.draw_colored_polygon(pts, col)
	var o: = pts.duplicate()
	o.append(pts[0])
	cv.draw_polyline(o, INK, bw)



func role_badge(c: Vector2, role: String, r: = 13.0) -> void :
	var tx: = sp("role_" + role)
	if tx != null:
		sp_icon(tx, c, r * 2.4)
		return
	var col: Color = DADOS.ROLE_COLOR.get(role, Color(0.6, 0.6, 0.6))
	match role:
		"tanque":
			poly(PackedVector2Array([c + Vector2( - r, - r), c + Vector2(r, - r), c + Vector2(r, r * 0.2), c + Vector2(0, r * 1.15), c + Vector2( - r, r * 0.2)]), col, 2.5)
		"cura":
			ball(c, r, col)
			cv.draw_rect(Rect2(c - Vector2(r * 0.18, r * 0.6), Vector2(r * 0.36, r * 1.2)), Color(1, 1, 1))
			cv.draw_rect(Rect2(c - Vector2(r * 0.6, r * 0.18), Vector2(r * 1.2, r * 0.36)), Color(1, 1, 1))
		"dano":
			poly(PackedVector2Array([c + Vector2(0, - r * 1.15), c + Vector2(r * 0.4, - r * 0.3), c + Vector2(r * 1.1, - r * 0.2), 
				c + Vector2(r * 0.5, r * 0.3), c + Vector2(r * 0.7, r * 1.1), c + Vector2(0, r * 0.6), c + Vector2( - r * 0.7, r * 1.1), 
				c + Vector2( - r * 0.5, r * 0.3), c + Vector2( - r * 1.1, - r * 0.2), c + Vector2( - r * 0.4, - r * 0.3)]), col, 2.5)
		_:
			ball(c, r, col)




func beast(c: Vector2, r: float, kind: String, col: Color, dir: float, flash: float, down: bool) -> void :
	var tx: = sp("b_" + kind)
	if tx != null:
		_beast_sprite(tx, c, r, dir, flash, down)
		return
	if down:
		col = col.lerp(Color(0.55, 0.55, 0.58), 0.6)
		c.y += r * 0.25
	ell(c + Vector2(0, r * 0.98), r * 0.95, r * 0.22, Color(0, 0, 0, 0.28))
	var dark: = col.darkened(0.25)
	match kind:
		"coelho":
			for s in [-1.0, 1.0]:
				ell(c + Vector2(s * r * 0.32, - r * 1.05), r * 0.2 + 3, r * 0.55 + 3, INK)
				ell(c + Vector2(s * r * 0.32, - r * 1.05), r * 0.2, r * 0.55, col)
				ell(c + Vector2(s * r * 0.32, - r * 1.0), r * 0.09, r * 0.38, Color(1.0, 0.7, 0.75))
		"peru":
			for k in 5:
				var a: = PI + 0.35 + k * 0.6
				var fc: Color = [Color(0.85, 0.4, 0.15), Color(0.95, 0.7, 0.25), Color(0.6, 0.3, 0.15)][k % 3]
				ball(c + Vector2( - dir * r * 0.35, 0) + Vector2.from_angle(a) * r * 0.95, r * 0.42, fc)
		"ovelha":
			for k in 9:
				ball(c + Vector2.from_angle(k * TAU / 9.0) * r * 0.82, r * 0.34, col)
		"vaca":
			for s2 in [-1.0, 1.0]:
				tri(c + Vector2(s2 * r * 0.45, - r * 0.75), c + Vector2(s2 * r * 0.7, - r * 1.25), c + Vector2(s2 * r * 0.2, - r * 0.85), Color(0.95, 0.9, 0.75))
		"porco":
			for s3 in [-1.0, 1.0]:
				tri(c + Vector2(s3 * r * 0.25, - r * 0.8), c + Vector2(s3 * r * 0.7, - r * 1.15), c + Vector2(s3 * r * 0.75, - r * 0.55), dark)
		"galinha":
			for k2 in 3:
				ball(c + Vector2( - dir * r * 0.85, - r * 0.35 - k2 * r * 0.22), r * 0.22, col)
	var foot: = Color(1.0, 0.6, 0.15) if kind in ["galinha", "peru"] else dark
	for s4 in [-1.0, 1.0]:
		ell(c + Vector2(s4 * r * 0.4, r * 0.92), r * 0.24 + 3, r * 0.13 + 3, INK)
		ell(c + Vector2(s4 * r * 0.4, r * 0.92), r * 0.24, r * 0.13, foot)
	ball(c, r, col)
	ell(c + Vector2(dir * r * 0.1, r * 0.4), r * 0.55, r * 0.38, col.lightened(0.25))
	if kind == "vaca":
		cv.draw_circle(c + Vector2( - dir * r * 0.45, r * 0.15), r * 0.26, INK)
		cv.draw_circle(c + Vector2( - dir * r * 0.1, - r * 0.6), r * 0.18, INK)
	ell(c + Vector2( - r * 0.38, - r * 0.48), r * 0.26, r * 0.15, Color(1, 1, 1, 0.55))
	var look: = Vector2(dir * 0.8, sin(t * 2.3 + c.x) * 0.4).normalized()
	var e1: = c + Vector2(dir * r * 0.12, - r * 0.18)
	var e2: = c + Vector2(dir * r * 0.55, - r * 0.22)
	if kind == "sapo":
		e1 = c + Vector2(dir * r * 0.0, - r * 0.8)
		e2 = c + Vector2(dir * r * 0.55, - r * 0.75)
	if down:
		x_eye(e1, r * 0.22)
		x_eye(e2, r * 0.2)
	else:
		eye(e1, r * 0.27, look)
		eye(e2, r * 0.23, look)
	var m: = c + Vector2(dir * r * 0.78, r * 0.12)
	match kind:
		"galinha", "peru":
			tri(m + Vector2( - dir * 6, -9), m + Vector2(dir * r * 0.4, 0), m + Vector2( - dir * 6, 9), Color(1.0, 0.65, 0.12))
			ell(m + Vector2( - dir * 4, 16), 6, 10, Color(0.9, 0.15, 0.15))
			if kind == "galinha":
				for k3 in 3:
					ball(c + Vector2(dir * (r * 0.05 + k3 * r * 0.2), - r * 0.95 - (k3 % 2) * 4), r * 0.14, Color(0.92, 0.15, 0.15))
		"vaca", "porco":
			var sn: = Color(1.0, 0.68, 0.72) if kind == "vaca" else Color(0.95, 0.5, 0.6)
			ell(m + Vector2(0, 6), r * 0.3 + 3, r * 0.22 + 3, INK)
			ell(m + Vector2(0, 6), r * 0.3, r * 0.22, sn)
			cv.draw_circle(m + Vector2( - r * 0.1, 6), 3.5, INK)
			cv.draw_circle(m + Vector2(r * 0.1, 6), 3.5, INK)
		"coelho":
			ell(m + Vector2( - dir * 4, 0), 6, 5, Color(1.0, 0.55, 0.65))
			cv.draw_rect(Rect2(m + Vector2( - dir * 4 - 4, 6), Vector2(8, 8)), Color(1, 1, 1))
			cv.draw_rect(Rect2(m + Vector2( - dir * 4 - 4, 6), Vector2(8, 8)), INK, false, 2.0)
		"ovelha":
			ell(m + Vector2( - dir * 6, 8), 10, 7, Color(0.25, 0.2, 0.22))
		"sapo":
			cv.draw_arc(c + Vector2(dir * r * 0.2, r * 0.1), r * 0.55, 0.3, PI - 0.3, 16, INK, 4.0)
		_:
			ell(m, 8, 6, INK)
	if flash > 0.0:
		cv.draw_circle(c, r + 3, Color(1, 1, 1, flash * 0.7))



# Bicho da equipe em sprite (olha para a esquerda na arte; dir > 0 espelha).
# A cor de cada bicho é a da espécie (não muda a jogabilidade), então o sprite
# já vem colorido. Desmaiado: cinza, deitado e com X por cima.
func _beast_sprite(tx: Texture2D, c: Vector2, r: float, dir: float, flash: float, down: bool) -> void:
	if down:
		c.y += r * 0.25
	ell(c + Vector2(0, r * 0.98), r * 0.95, r * 0.22, Color(0, 0, 0, 0.28))
	var foot: = c + Vector2(0, r * 1.02)
	var mod: = SPR.flash(flash)
	if down:
		mod = Color(0.55, 0.55, 0.6, 0.9)
		sp_foot(tx, foot, r * 2.6, r * 2.3, -dir, mod, Vector2(1.08, 0.78))
		for s in [-1.0, 1.0]:
			x_eye(c + Vector2(s * r * 0.28, -r * 1.05), r * 0.2)
		return
	sp_foot(tx, foot, r * 2.6, r * 2.3, -dir, mod)


func cart(c: Vector2, r: float, flash: float, down: bool) -> void :
	var wood: = Color(0.72, 0.48, 0.25) if not down else Color(0.5, 0.45, 0.42)
	ell(c + Vector2(0, r * 0.95), r * 1.3, r * 0.22, Color(0, 0, 0, 0.28))
	var bx: = Rect2(c + Vector2( - r * 1.1, - r * 0.3), Vector2(r * 2.2, r * 0.9))
	if not down:
		var chest: = Rect2(c + Vector2( - r * 0.55, - r * 0.9), Vector2(r * 1.1, r * 0.65))
		box(chest, Color(0.6, 0.3, 0.15))
		cv.draw_rect(Rect2(chest.position + Vector2(0, chest.size.y * 0.35), Vector2(chest.size.x, 6)), Ui.GOLD)
		for k in 3:
			var a: = t * 2.0 + k * 2.1
			cv.draw_circle(c + Vector2(cos(a) * r * 0.6, - r * 1.05 + sin(a * 1.3) * 6), 4, Color(1, 0.95, 0.5, 0.9))
	box(bx, wood)
	for k2 in 3:
		cv.draw_line(bx.position + Vector2(0, bx.size.y * (k2 + 1) / 4.0), bx.position + Vector2(bx.size.x, bx.size.y * (k2 + 1) / 4.0), wood.darkened(0.3), 2.0)
	for s in [-1.0, 1.0]:
		var wc: = c + Vector2(s * r * 0.7, r * 0.65)
		cv.draw_circle(wc, r * 0.36 + 3, INK)
		cv.draw_circle(wc, r * 0.36, Color(0.45, 0.3, 0.18))
		var a2: float = t * 3.0 * s
		cv.draw_line(wc + Vector2.from_angle(a2) * r * 0.3, wc - Vector2.from_angle(a2) * r * 0.3, INK, 3.0)
		cv.draw_line(wc + Vector2.from_angle(a2 + PI / 2) * r * 0.3, wc - Vector2.from_angle(a2 + PI / 2) * r * 0.3, INK, 3.0)
	if flash > 0.0:
		cv.draw_circle(c, r * 1.1, Color(1, 1, 1, flash * 0.6))



func enemy(c: Vector2, r: float, kind: String, flash: float) -> void :
	ell(c + Vector2(0, r * 0.98), r * 1.05, r * 0.22, Color(0, 0, 0, 0.3))
	var est: = sp("e_" + kind)
	if est != null:
		_enemy_sprite(est, c, r, kind, flash)
		return
	var look: = Vector2(-1, sin(t * 2.0) * 0.3).normalized()
	if BICHOS.draw(self, c, r, kind, look):
		if flash > 0.0:
			cv.draw_circle(c, r * 1.1, Color(1, 1, 1, flash * 0.6))
		return
	match kind:
		"lodo", "rei", "cristal":
			var col: = Color(0.48, 0.62, 0.2)
			if kind == "rei":
				col = Color(0.55, 0.35, 0.62)
			elif kind == "cristal":
				col = Color(0.45, 0.8, 0.95)
			var pts: = PackedVector2Array()
			var outline: = PackedVector2Array()
			for k in 28:
				var a: = k * TAU / 28.0
				var rr: = r * (1.0 + 0.06 * sin(a * 5.0 + t * 4.0))
				var p: = c + Vector2(cos(a) * rr * 1.1, sin(a) * rr * 0.9)
				if sin(a) > 0.6:
					p.y += (8.0 if k % 2 == 0 else -2.0)
				pts.append(p)
				outline.append(p + (p - c).normalized() * 4.0)
			cv.draw_colored_polygon(outline, INK)
			cv.draw_colored_polygon(pts, col)
			if kind == "cristal":
				for k4 in 4:
					var bp: = c + Vector2( - r * 0.6 + k4 * r * 0.4, - r * 0.75 + abs(k4 - 1.5) * r * 0.15)
					poly(PackedVector2Array([bp + Vector2( - r * 0.13, 0), bp + Vector2(0, - r * 0.45), bp + Vector2(r * 0.13, 0)]), Color(0.75, 0.95, 1.0), 2.5)
			ell(c + Vector2(r * 0.25, - r * 0.45), r * 0.35, r * 0.15, Color(1, 1, 1, 0.45))
			for k2 in 3:
				cv.draw_circle(c + Vector2( - r * 0.6 + k2 * r * 0.55, r * 0.95 + 6 + sin(t * 3 + k2) * 3), 6, col.darkened(0.15))
			eye(c + Vector2( - r * 0.45, - r * 0.2), r * 0.24, look)
			eye(c + Vector2(r * 0.05, - r * 0.3), r * 0.17, look)
			ell(c + Vector2( - r * 0.25, r * 0.3), r * 0.28, r * 0.16, INK)
			ell(c + Vector2( - r * 0.25, r * 0.38), r * 0.14, r * 0.07, Color(0.9, 0.4, 0.45))
			if kind == "rei":
				crown(c + Vector2(0, - r * 0.95), r * 0.42)
		"corvo", "conde":
			var col2: = Color(0.2, 0.2, 0.3)
			var flap: = sin(t * 10.0) * 0.3
			if kind == "conde":

				poly(PackedVector2Array([c + Vector2( - r * 0.5, - r * 0.5), c + Vector2(r * 0.6, - r * 0.5), c + Vector2(r * 1.4, r * 1.0 + sin(t * 3.0) * 6), c + Vector2( - r * 0.2, r * 1.0)]), Color(0.7, 0.1, 0.15))
			for s in [-1.0, 1.0]:
				var base: = c + Vector2(s * r * 0.6, - r * 0.1)
				tri(base, base + Vector2(s * r * 0.9, - r * (0.6 + flap)), base + Vector2(s * r * 0.4, r * 0.5), col2.lightened(0.1))
			ball(c, r, col2)
			ell(c + Vector2( - r * 0.38, - r * 0.48), r * 0.26, r * 0.15, Color(1, 1, 1, 0.35))
			tri(c + Vector2( - r * 0.7, - r * 0.15), c + Vector2( - r * 1.35, r * 0.05), c + Vector2( - r * 0.7, r * 0.25), Color(1.0, 0.8, 0.15))
			eye(c + Vector2( - r * 0.45, - r * 0.35), r * 0.22, look)
			eye(c + Vector2( - r * 0.0, - r * 0.4), r * 0.2, look)
			cv.draw_line(c + Vector2( - r * 0.7, - r * 0.7), c + Vector2( - r * 0.25, - r * 0.55), INK, 5.0)
			cv.draw_line(c + Vector2( - r * 0.2, - r * 0.65), c + Vector2(r * 0.2, - r * 0.75), INK, 5.0)
			for s2 in [-1.0, 1.0]:
				cv.draw_line(c + Vector2(s2 * r * 0.3, r * 0.9), c + Vector2(s2 * r * 0.3, r * 1.1), Color(1.0, 0.7, 0.15), 5.0)
			if kind == "conde":
				crown(c + Vector2(r * 0.1, - r * 1.05), r * 0.38)
				ell(c + Vector2( - r * 0.1, r * 0.45), r * 0.3, r * 0.12, Color(1, 1, 1))
		"lagarta":
			var col3: = Color(0.5, 0.8, 0.25)
			for k3 in range(4, 0, -1):
				var sc: = c + Vector2(k3 * r * 0.55, r * 0.35 + sin(t * 5.0 + k3) * 6.0)
				ball(sc, r * (0.55 - k3 * 0.05), col3)
				cv.draw_circle(sc + Vector2(0, - r * 0.2), r * 0.1, Color(1.0, 0.85, 0.2))
			ball(c, r * 0.8, col3)
			ell(c + Vector2( - r * 0.25, - r * 0.4), r * 0.2, r * 0.12, Color(1, 1, 1, 0.5))
			for s3 in [-1.0, 1.0]:
				var tip: = c + Vector2(s3 * r * 0.35 - r * 0.1, - r * 1.3)
				cv.draw_line(c + Vector2(s3 * r * 0.2, - r * 0.7), tip, INK, 4.0)
				ball(tip, 6, Color(1.0, 0.4, 0.5))
			eye(c + Vector2( - r * 0.4, - r * 0.15), r * 0.2, look)
			eye(c + Vector2(r * 0.05, - r * 0.2), r * 0.2, look)
			cv.draw_arc(c + Vector2( - r * 0.2, r * 0.2), r * 0.22, 0.2, PI - 0.2, 10, INK, 4.0)
		"sapo_boi":
			var col4: = Color(0.45, 0.55, 0.22)
			ell(c, r * 1.25 + 4, r * 0.9 + 4, INK)
			ell(c, r * 1.25, r * 0.9, col4)
			var sac: = 1.0 + 0.12 * sin(t * 6.0)
			ell(c + Vector2( - r * 0.3, r * 0.4), r * 0.55 * sac + 3, r * 0.4 * sac + 3, INK)
			ell(c + Vector2( - r * 0.3, r * 0.4), r * 0.55 * sac, r * 0.4 * sac, Color(0.95, 0.9, 0.55))
			ell(c + Vector2( - r * 0.45, - r * 0.5), r * 0.3, r * 0.15, Color(1, 1, 1, 0.4))
			for k4 in 4:
				cv.draw_circle(c + Vector2(r * 0.3 + k4 * 18.0, - r * 0.1 + (k4 % 2) * 20.0), 7, col4.darkened(0.3))
			eye(c + Vector2( - r * 0.7, - r * 0.75), r * 0.26, look)
			eye(c + Vector2( - r * 0.1, - r * 0.82), r * 0.26, look)
			cv.draw_arc(c + Vector2( - r * 0.55, - r * 0.55), r * 0.62, 0.35, PI - 0.35, 18, INK, 5.0)
		"jacare":
			_jacare(c, r, look)
		"morcego":
			var col6: = Color(0.4, 0.3, 0.45)
			var fl: = sin(t * 14.0) * 0.4
			for s5 in [-1.0, 1.0]:
				var b: = c + Vector2(s5 * r * 0.5, - r * 0.1)
				poly(PackedVector2Array([b, b + Vector2(s5 * r * 0.8, - r * (0.7 + fl)), b + Vector2(s5 * r * 1.4, - r * (0.2 + fl)), 
					b + Vector2(s5 * r * 1.1, r * 0.2), b + Vector2(s5 * r * 0.7, r * 0.05), b + Vector2(s5 * r * 0.4, r * 0.35)]), col6.darkened(0.15))
			ball(c, r * 0.75, col6)
			for s6 in [-1.0, 1.0]:
				tri(c + Vector2(s6 * r * 0.2, - r * 0.6), c + Vector2(s6 * r * 0.45, - r * 1.1), c + Vector2(s6 * r * 0.55, - r * 0.45), col6)
			eye(c + Vector2( - r * 0.3, - r * 0.15), r * 0.2, look)
			eye(c + Vector2(r * 0.1, - r * 0.18), r * 0.18, look)
			tri(c + Vector2( - r * 0.3, r * 0.25), c + Vector2( - r * 0.22, r * 0.45), c + Vector2( - r * 0.14, r * 0.25), Color(1, 1, 1))
			tri(c + Vector2( - r * 0.05, r * 0.25), c + Vector2(r * 0.03, r * 0.45), c + Vector2(r * 0.11, r * 0.25), Color(1, 1, 1))
		"rato_mina":
			var col7: = Color(0.6, 0.58, 0.62)
			cv.draw_line(c + Vector2(r * 0.7, r * 0.5), c + Vector2(r * 1.4, r * 0.1 + sin(t * 5.0) * 8), INK, 6.0)
			cv.draw_line(c + Vector2(r * 0.7, r * 0.5), c + Vector2(r * 1.4, r * 0.1 + sin(t * 5.0) * 8), Color(1.0, 0.65, 0.7), 3.0)
			for s7 in [-1.0, 1.0]:
				ball(c + Vector2(s7 * r * 0.55 + r * 0.1, - r * 0.65), r * 0.3, Color(1.0, 0.7, 0.75))
			ball(c, r * 0.85, col7)
			ell(c + Vector2( - r * 0.55, r * 0.05), r * 0.4, r * 0.28, col7.lightened(0.2))
			cv.draw_circle(c + Vector2( - r * 0.95, 0), r * 0.1, INK)
			eye(c + Vector2( - r * 0.35, - r * 0.3), r * 0.2, look)
			eye(c + Vector2(r * 0.05, - r * 0.32), r * 0.18, look)

			cv.draw_arc(c + Vector2(0, - r * 0.45), r * 0.6, PI, TAU, 16, INK, 10.0)
			cv.draw_arc(c + Vector2(0, - r * 0.45), r * 0.6, PI, TAU, 16, Color(1.0, 0.75, 0.15), 6.0)
			ball(c + Vector2( - r * 0.1, - r * 1.05), r * 0.13, Color(1, 1, 0.7))
		"aranha":
			var col8: = Color(0.3, 0.22, 0.28)
			for s8 in [-1.0, 1.0]:
				for k8 in 4:
					var lp: = c + Vector2(s8 * r * 0.4, r * 0.1)
					var kn: = lp + Vector2(s8 * r * (0.6 + k8 * 0.12), - r * (0.6 - k8 * 0.25) + sin(t * 8.0 + k8) * 4)
					cv.draw_polyline(PackedVector2Array([lp, kn, kn + Vector2(s8 * r * 0.25, r * 0.9)]), INK, 5.0)
			ball(c + Vector2(r * 0.35, - r * 0.05), r * 0.7, col8)
			ball(c + Vector2( - r * 0.35, r * 0.1), r * 0.5, col8.lightened(0.1))
			for k9 in 3:
				eye(c + Vector2( - r * 0.6 + k9 * r * 0.22, - r * 0.05 + (k9 % 2) * 6), r * 0.12, look)
			cv.draw_line(c + Vector2(r * 0.1, - r * 0.8), c + Vector2(r * 0.1, - r * 2.2), Color(1, 1, 1, 0.6), 2.0)
		"golem":
			var col9: = Color(0.28, 0.26, 0.28)
			for s9 in [-1.0, 1.0]:
				ball(c + Vector2(s9 * r * 0.95, r * 0.2 + sin(t * 2.0 + s9) * 4), r * 0.38, col9.lightened(0.08))
			poly(PackedVector2Array([c + Vector2( - r * 0.8, - r * 0.6), c + Vector2( - r * 0.2, - r * 0.95), c + Vector2(r * 0.7, - r * 0.7), 
				c + Vector2(r * 0.85, r * 0.6), c + Vector2(r * 0.1, r * 0.9), c + Vector2( - r * 0.85, r * 0.6)]), col9, 4.0)
			for k10 in 5:
				var cp: = c + Vector2( - r * 0.5 + (k10 % 3) * r * 0.45, - r * 0.3 + (k10 / 3) * r * 0.6)
				cv.draw_circle(cp, r * 0.08, Color(1.0, 0.45 + 0.2 * sin(t * 3.0 + k10), 0.1))
			eye(c + Vector2( - r * 0.4, - r * 0.35), r * 0.2, look)
			eye(c + Vector2(r * 0.05, - r * 0.38), r * 0.18, look)
			cv.draw_line(c + Vector2( - r * 0.5, r * 0.15), c + Vector2(r * 0.0, r * 0.15), INK, 5.0)
		"britadeira":
			var colb: = Color(0.45, 0.32, 0.28)
			ball(c + Vector2(r * 0.2, 0), r * 0.95, colb)
			ell(c + Vector2(r * 0.1, r * 0.35), r * 0.55, r * 0.4, colb.lightened(0.25))

			var sp: = sin(t * 30.0) * 3.0
			var tip: = c + Vector2( - r * 1.55, r * 0.05 + sp)
			poly(PackedVector2Array([c + Vector2( - r * 0.6, - r * 0.3), tip, c + Vector2( - r * 0.6, r * 0.35)]), Color(0.75, 0.78, 0.82))
			for k11 in 3:
				var x: = - r * (0.75 + k11 * 0.25)
				cv.draw_line(c + Vector2(x, - r * (0.25 - k11 * 0.08) + sp), c + Vector2(x - r * 0.15, r * (0.3 - k11 * 0.08) + sp), INK, 2.5)
			for s10 in [-1.0, 1.0]:
				ball(c + Vector2( - r * 0.1 + s10 * r * 0.5, r * 0.9), r * 0.22, Color(1.0, 0.75, 0.75))

			box(Rect2(c + Vector2( - r * 0.55, - r * 0.55), Vector2(r * 0.9, r * 0.28)), Color(0.15, 0.15, 0.2), 3.0)
			cv.draw_line(c + Vector2( - r * 0.45, - r * 0.5), c + Vector2( - r * 0.25, - r * 0.5), Color(1, 1, 1, 0.6), 3.0)
			crown(c + Vector2(r * 0.25, - r * 1.0), r * 0.35)
		"fantasma":
			var colf: = Color(0.95, 0.96, 1.0, 0.92)
			var fy: = sin(t * 2.5) * 8.0
			var ptsf: = PackedVector2Array()
			for k12 in 13:
				var a3: = PI + k12 * PI / 12.0
				ptsf.append(c + Vector2(cos(a3) * r * 0.9, sin(a3) * r * 1.0 - r * 0.1 + fy))
			for k13 in 7:
				var x2: = r * 0.9 - k13 * r * 1.8 / 6.0
				ptsf.append(c + Vector2(x2, r * 0.85 + (8.0 if k13 % 2 == 0 else -6.0) + sin(t * 6.0 + k13) * 4 + fy))
			poly(ptsf, colf, 4.0)
			ell(c + Vector2( - r * 0.3, - r * 0.3 + fy), r * 0.14, r * 0.2, INK)
			ell(c + Vector2(r * 0.15, - r * 0.3 + fy), r * 0.14, r * 0.2, INK)
			ell(c + Vector2( - r * 0.1, r * 0.15 + fy), r * 0.18, r * 0.22, INK)
		"armadura":
			var cola: = Color(0.68, 0.7, 0.76)
			box(Rect2(c + Vector2( - r * 0.6, - r * 0.2), Vector2(r * 1.2, r * 1.1)), cola)
			cv.draw_line(c + Vector2(0, - r * 0.2), c + Vector2(0, r * 0.9), INK, 3.0)
			ball(c + Vector2(0, - r * 0.65 + sin(t * 3.0) * 3), r * 0.55, cola.lightened(0.1))
			box(Rect2(c + Vector2( - r * 0.4, - r * 0.75 + sin(t * 3.0) * 3), Vector2(r * 0.8, r * 0.12)), Color(0.1, 0.08, 0.1), 2.0)
			cv.draw_circle(c + Vector2( - r * 0.15, - r * 0.69 + sin(t * 3.0) * 3), 4, Color(1.0, 0.3, 0.2))
			tri(c + Vector2( - r * 0.1, - r * 1.15), c + Vector2(r * 0.3, - r * 1.6), c + Vector2(r * 0.15, - r * 1.1), Color(0.85, 0.2, 0.25))

			cv.draw_line(c + Vector2( - r * 0.7, r * 0.3), c + Vector2( - r * 1.4, - r * 0.6), INK, 9.0)
			cv.draw_line(c + Vector2( - r * 0.7, r * 0.3), c + Vector2( - r * 1.4, - r * 0.6), Color(0.85, 0.86, 0.9), 5.0)
			cv.draw_line(c + Vector2( - r * 0.85, r * 0.0), c + Vector2( - r * 0.55, r * 0.25), Ui.GOLD, 6.0)
		"livro":
			var open: = 0.25 + 0.2 * sin(t * 6.0)
			var colc: = Color(0.6, 0.15, 0.2)
			poly(PackedVector2Array([c + Vector2( - r, - r * 0.1), c + Vector2(r * 0.8, - r * 0.1), c + Vector2(r * 0.8, - r * (0.1 + open * 2.2)), c + Vector2( - r, - r * (0.1 + open * 3.0))]), colc)
			box(Rect2(c + Vector2( - r, 0), Vector2(r * 1.8, r * 0.8)), colc)
			cv.draw_rect(Rect2(c + Vector2( - r * 0.9, r * 0.05), Vector2(r * 1.6, r * 0.12)), Color(1.0, 0.97, 0.88))
			for k14 in 5:
				var tx: = c.x - r * 0.9 + k14 * r * 0.34
				tri(Vector2(tx, c.y - r * 0.08), Vector2(tx + r * 0.15, c.y - r * 0.35), Vector2(tx + r * 0.3, c.y - r * 0.08), Color(1, 1, 1))
			eye(c + Vector2( - r * 0.4, - r * (0.55 + open * 1.5)), r * 0.2, look)
			eye(c + Vector2(r * 0.1, - r * (0.55 + open * 1.3)), r * 0.2, look)
			cv.draw_rect(Rect2(c + Vector2(r * 0.2, r * 0.3), Vector2(r * 0.3, r * 0.3)), Ui.GOLD)
		"gargula":
			var colg: = Color(0.5, 0.52, 0.55)
			for s11 in [-1.0, 1.0]:
				var b2: = c + Vector2(s11 * r * 0.5, - r * 0.3)
				poly(PackedVector2Array([b2, b2 + Vector2(s11 * r * 1.0, - r * (0.8 + sin(t * 4.0) * 0.15)), b2 + Vector2(s11 * r * 0.9, r * 0.1), b2 + Vector2(s11 * r * 0.3, r * 0.4)]), colg.darkened(0.15))
			ball(c, r * 0.85, colg)
			for s12 in [-1.0, 1.0]:
				tri(c + Vector2(s12 * r * 0.3, - r * 0.7), c + Vector2(s12 * r * 0.5, - r * 1.25), c + Vector2(s12 * r * 0.6, - r * 0.55), colg.lightened(0.15))
			eye(c + Vector2( - r * 0.35, - r * 0.2), r * 0.22, look)
			eye(c + Vector2(r * 0.1, - r * 0.22), r * 0.2, look)
			cv.draw_arc(c + Vector2( - r * 0.15, r * 0.2), r * 0.3, 0.2, PI - 0.2, 12, INK, 4.0)

			var bb: = c + Vector2( - r * 1.0, - r * 1.2)
			ball(bb, r * 0.26, Color(1, 1, 1))
			text(bb + Vector2(0, 7), "!?", 18, INK)
		_:
			ball(c, r, Color(0.6, 0.5, 0.5))
			eye(c + Vector2( - r * 0.3, - r * 0.2), r * 0.24, look)
	if flash > 0.0:
		cv.draw_circle(c, r * 1.1, Color(1, 1, 1, flash * 0.6))


# Inimigo em sprite (já olha para a esquerda). Efeitos que contam algo da luta
# continuam por código: aura do Lich e o relâmpago da Nuvem.
func _enemy_sprite(tx: Texture2D, c: Vector2, r: float, kind: String, flash: float) -> void:
	if kind == "lich_corvo":
		cv.draw_circle(c, r * 1.15, Color(0.35, 1.0, 0.75, 0.12 + 0.05 * sin(t * 3.0)))
	sp_foot(tx, c + Vector2(0, r * 1.02), r * 2.9, r * 2.15, 1.0, SPR.flash(flash))
	if kind == "nuvem" and fmod(t, 1.6) < 0.25:
		poly(PackedVector2Array([c + Vector2(0, r * 0.3), c + Vector2(r * 0.25, r * 0.3), c + Vector2(r * 0.05, r * 0.7), c + Vector2(r * 0.25, r * 0.7),
			c + Vector2(-r * 0.15, r * 1.25), c + Vector2(-r * 0.02, r * 0.8), c + Vector2(-r * 0.2, r * 0.8)]), Color(1.0, 0.95, 0.3), 2.5)


func _jacare(c: Vector2, r: float, look: Vector2) -> void :
	var col5: = Color(0.3, 0.6, 0.3)
	ell(c + Vector2(r * 0.3, r * 0.1), r * 1.0 + 4, r * 0.75 + 4, INK)
	ell(c + Vector2(r * 0.3, r * 0.1), r * 1.0, r * 0.75, col5)
	for k5 in 4:
		tri(c + Vector2(r * 0.0 + k5 * r * 0.35, - r * 0.55), c + Vector2(r * 0.17 + k5 * r * 0.35, - r * 0.85), c + Vector2(r * 0.34 + k5 * r * 0.35, - r * 0.55), col5.darkened(0.2))
	var sn: = Rect2(c + Vector2( - r * 1.45, - r * 0.15), Vector2(r * 1.2, r * 0.5))
	cv.draw_rect(Rect2(sn.position - Vector2(4, 4), sn.size + Vector2(8, 8)), INK)
	cv.draw_rect(sn, col5)
	for k6 in 5:
		var tx: = sn.position.x + 10 + k6 * sn.size.x / 5.5
		tri(Vector2(tx, sn.end.y - 2), Vector2(tx + 8, sn.end.y + 12), Vector2(tx + 16, sn.end.y - 2), Color(1, 1, 1))
	cv.draw_line(Vector2(sn.position.x, sn.end.y - 4), Vector2(sn.end.x, sn.end.y - 4), INK, 3.0)
	ell(c + Vector2(r * 0.4, r * 0.35), r * 0.6, r * 0.3, Color(0.85, 0.9, 0.6))
	eye(c + Vector2( - r * 0.35, - r * 0.4), r * 0.24, look)
	eye(c + Vector2(r * 0.1, - r * 0.45), r * 0.24, look)
	cv.draw_arc(c + Vector2(r * 0.1, - r * 0.45), r * 0.3, 0, TAU, 20, Ui.GOLD, 4.0)
	cv.draw_line(c + Vector2(r * 0.38, - r * 0.35), c + Vector2(r * 0.5, r * 0.2), Ui.GOLD, 2.0)
	var hat: = Rect2(c + Vector2( - r * 0.4, - r * 1.55), Vector2(r * 0.7, r * 0.7))
	cv.draw_rect(Rect2(hat.position - Vector2(3, 3), hat.size + Vector2(6, 6)), INK)
	cv.draw_rect(hat, Color(0.15, 0.12, 0.15))
	cv.draw_rect(Rect2(hat.position + Vector2(0, hat.size.y * 0.6), Vector2(hat.size.x, 10)), Color(0.85, 0.2, 0.25))
	cv.draw_rect(Rect2(c + Vector2( - r * 0.62, - r * 0.88), Vector2(r * 1.14, 10)), INK)




func bless_icon(c: Vector2, r: float, id: String) -> void :
	var tx: = sp("bl_" + id)
	if tx != null:
		sp_icon(tx, c, r * 2.3)
		return
	var col: Color = DADOS.BLESS[id]["color"] if DADOS.BLESS.has(id) else Color(0.8, 0.8, 0.8)
	match id:
		"ovo":
			ell(c, r * 0.75 + 3, r + 3, INK)
			ell(c, r * 0.75, r, col)
			if r > 20:
				for k in 6:
					cv.draw_line(c + Vector2.from_angle(k * 1.05) * r * 1.05, c + Vector2.from_angle(k * 1.05) * r * 1.35, Color(1.0, 0.5, 0.1), 5.0)
		"leite":
			box(Rect2(c + Vector2( - r * 0.5, - r * 0.4), Vector2(r, r * 1.3)), col)
			var neck: = Rect2(c + Vector2( - r * 0.25, - r * 0.9), Vector2(r * 0.5, r * 0.5))
			box(neck, col)
			cv.draw_rect(Rect2(neck.position, Vector2(neck.size.x, neck.size.y * 0.35)), Color(0.3, 0.55, 0.9))
		"lama":
			ell(c + Vector2(0, r * 0.2), r * 1.1 + 3, r * 0.7 + 3, INK)
			ell(c + Vector2(0, r * 0.2), r * 1.1, r * 0.7, col)
			ball(c + Vector2( - r * 0.2, - r * 0.3), r * 0.4, col.lightened(0.1))
		"suina":
			ell(c, r + 3, r * 0.75 + 3, INK)
			ell(c, r, r * 0.75, col)
			ell(c + Vector2( - r * 0.32, 0), r * 0.16, r * 0.26, INK)
			ell(c + Vector2(r * 0.32, 0), r * 0.16, r * 0.26, INK)
		"pena":
			poly(PackedVector2Array([c + Vector2(0, - r * 1.1), c + Vector2(r * 0.5, - r * 0.2), c + Vector2(r * 0.15, r * 0.8), c + Vector2( - r * 0.15, r * 0.8), c + Vector2( - r * 0.5, - r * 0.2)]), col)
			cv.draw_line(c + Vector2(0, - r * 0.8), c + Vector2(0, r * 1.1), INK, 3.0)
		"casca":
			ball(c, r, col)
			cv.draw_arc(c, r * 0.6, 0, TAU, 6, INK, 3.0)
			for k2 in 6:
				cv.draw_line(c + Vector2.from_angle(k2 * TAU / 6.0) * r * 0.6, c + Vector2.from_angle(k2 * TAU / 6.0) * r, INK, 3.0)
		"milho":
			ell(c, r * 0.5 + 3, r + 3, INK)
			ell(c, r * 0.5, r, col)
			for k3 in 4:
				cv.draw_line(c + Vector2( - r * 0.4, - r * 0.6 + k3 * r * 0.4), c + Vector2(r * 0.4, - r * 0.6 + k3 * r * 0.4), col.darkened(0.3), 2.0)
			tri(c + Vector2( - r * 0.2, r * 0.7), c + Vector2( - r * 0.9, r * 1.0), c + Vector2( - r * 0.3, r * 0.2), Color(0.4, 0.75, 0.3))
		"alface":
			for k4 in 5:
				ball(c + Vector2.from_angle(k4 * TAU / 5.0 - PI / 2) * r * 0.45, r * 0.55, col.darkened(0.08 * (k4 % 2)))
			ball(c, r * 0.4, col.lightened(0.2))
		"trufa":
			ball(c, r * 0.85, col)
			for k5 in 4:
				cv.draw_circle(c + Vector2.from_angle(k5 * 1.6) * r * 0.4, r * 0.12, col.darkened(0.4))
			tri(c + Vector2( - r * 0.3, r * 0.6), c + Vector2( - r * 0.15, r * 1.0), c + Vector2(0, r * 0.6), Color(1, 1, 1))
			tri(c + Vector2(r * 0.05, r * 0.6), c + Vector2(r * 0.2, r * 1.0), c + Vector2(r * 0.35, r * 0.6), Color(1, 1, 1))
		"la":
			for k6 in 7:
				ball(c + Vector2.from_angle(k6 * TAU / 7.0) * r * 0.5, r * 0.45, col)
			ball(c, r * 0.5, col)
		"sino":
			poly(PackedVector2Array([c + Vector2( - r * 0.4, - r * 0.7), c + Vector2(r * 0.4, - r * 0.7), c + Vector2(r * 0.9, r * 0.6), c + Vector2( - r * 0.9, r * 0.6)]), col)
			ball(c + Vector2(0, r * 0.75), r * 0.22, col.darkened(0.3))
		"pimenta":
			ell(c + Vector2(0, r * 0.1), r * 0.45 + 3, r * 0.95 + 3, INK)
			ell(c + Vector2(0, r * 0.1), r * 0.45, r * 0.95, col)
			cv.draw_rect(Rect2(c + Vector2( - r * 0.12, - r * 1.15), Vector2(r * 0.24, r * 0.35)), Color(0.3, 0.65, 0.25))
		"abobora":
			for s in [-0.5, 0.5, 0.0]:
				ell(c + Vector2(s * r, 0), r * 0.6 + 3, r * 0.8 + 3, INK)
				ell(c + Vector2(s * r, 0), r * 0.6, r * 0.8, col.darkened(0.08 if s == 0.0 else 0.0))
			cv.draw_rect(Rect2(c + Vector2( - r * 0.1, - r * 1.1), Vector2(r * 0.2, r * 0.35)), Color(0.35, 0.55, 0.2))
		"chifre":
			poly(PackedVector2Array([c + Vector2( - r * 0.7, r * 0.8), c + Vector2( - r * 0.2, r * 0.8), c + Vector2(r * 0.3, - r * 0.2), c + Vector2(r * 0.8, - r * 1.0), c + Vector2(r * 0.1, - r * 0.5)]), col)
			role_badge(c + Vector2( - r * 0.4, r * 0.2), "tanque", r * 0.35)
		"ninho":
			ell(c + Vector2(0, r * 0.3), r * 1.0 + 3, r * 0.5 + 3, INK)
			ell(c + Vector2(0, r * 0.3), r * 1.0, r * 0.5, col)
			for k7 in 3:
				ell(c + Vector2( - r * 0.4 + k7 * r * 0.4, - r * 0.05), r * 0.22 + 2, r * 0.3 + 2, INK)
				ell(c + Vector2( - r * 0.4 + k7 * r * 0.4, - r * 0.05), r * 0.22, r * 0.3, Color(1, 0.97, 0.9))
		_:
			ball(c, r * 0.8, col)
	if r > 12:
		ell(c + Vector2( - r * 0.3, - r * 0.4), r * 0.2, r * 0.1, Color(1, 1, 1, 0.55))


func relic_icon(c: Vector2, r: float, id: String, owned: = true) -> void :
	var tx: = sp("r_" + id if owned else "r_desconhecida")
	if tx != null:
		sp_icon(tx, c, r * (2.2 if owned else 1.8))
		return
	if not owned:
		ball(c, r * 0.8, Color(0.4, 0.36, 0.34))
		text(c + Vector2(0, r * 0.35), "?", int(r), Color(0.75, 0.7, 0.65))
		return
	var col: Color = DADOS.RELICS[id]["color"] if DADOS.RELICS.has(id) else Color(0.8, 0.8, 0.8)
	match id:
		"cantil":
			ball(c + Vector2(0, r * 0.15), r * 0.75, col)
			box(Rect2(c + Vector2( - r * 0.2, - r * 0.95), Vector2(r * 0.4, r * 0.35)), Color(0.55, 0.35, 0.2), 2.5)
			cv.draw_arc(c + Vector2(0, r * 0.15), r * 0.5, 0.3, PI - 0.3, 10, Color(0.3, 0.55, 0.9), 4.0)
		"lanterna":
			box(Rect2(c + Vector2( - r * 0.45, - r * 0.55), Vector2(r * 0.9, r * 1.1)), Color(1.0, 0.95, 0.6, 1.0), 3.0)
			cv.draw_circle(c, r * 0.3 + 2.0 * sin(t * 6.0), Color(1.0, 0.75, 0.1))
			cv.draw_arc(c + Vector2(0, - r * 0.6), r * 0.3, PI, TAU, 10, INK, 3.0)
		"gosma":
			ball(c + Vector2(0, r * 0.1), r * 0.75, col)
			crown(c + Vector2(0, - r * 0.6), r * 0.35)
		"monoculo":
			cv.draw_arc(c, r * 0.6, 0, TAU, 24, INK, 7.0)
			cv.draw_arc(c, r * 0.6, 0, TAU, 24, col, 4.0)
			cv.draw_circle(c, r * 0.45, Color(0.8, 0.95, 1.0, 0.6))
			cv.draw_line(c + Vector2(r * 0.45, r * 0.4), c + Vector2(r * 0.8, r * 1.0), col, 3.0)
		"picareta":
			cv.draw_line(c + Vector2( - r * 0.6, r * 0.8), c + Vector2(r * 0.3, - r * 0.4), INK, 8.0)
			cv.draw_line(c + Vector2( - r * 0.6, r * 0.8), c + Vector2(r * 0.3, - r * 0.4), Color(0.6, 0.4, 0.22), 5.0)
			poly(PackedVector2Array([c + Vector2( - r * 0.5, - r * 0.7), c + Vector2(r * 0.2, - r * 0.6), c + Vector2(r * 0.9, - r * 0.1), c + Vector2(r * 0.35, - r * 0.35)]), col)
		"capacete":
			cv.draw_circle(c + Vector2(0, r * 0.2), r * 0.75 + 3, INK)
			cv.draw_circle(c + Vector2(0, r * 0.2), r * 0.75, col)
			cv.draw_rect(Rect2(c + Vector2( - r * 0.95, r * 0.2), Vector2(r * 1.9, r * 0.8)), Color(0, 0, 0, 0))
			box(Rect2(c + Vector2( - r * 0.95, r * 0.15), Vector2(r * 1.9, r * 0.22)), col.darkened(0.15), 2.5)
			ball(c + Vector2(0, - r * 0.25), r * 0.22, Color(1, 1, 0.75))
		"asa":
			poly(PackedVector2Array([c + Vector2( - r * 0.7, r * 0.6), c + Vector2( - r * 0.3, - r * 0.8), c + Vector2(r * 0.9, - r * 0.6), c + Vector2(r * 0.5, - r * 0.1), c + Vector2(r * 0.7, r * 0.3), c + Vector2(r * 0.1, r * 0.3)]), col)
		"pena_conde":
			poly(PackedVector2Array([c + Vector2(r * 0.2, - r * 1.0), c + Vector2(r * 0.6, - r * 0.2), c + Vector2( - r * 0.3, r * 0.9), c + Vector2( - r * 0.35, r * 0.1)]), col)
			cv.draw_line(c + Vector2(r * 0.3, - r * 0.7), c + Vector2( - r * 0.5, r * 1.0), Color(0.8, 0.15, 0.2), 3.0)
		_:
			BICHOS.relic(self, c, r, id, col)


func curse_icon(c: Vector2, r: float, id: String, on: bool) -> void :
	var col: = Color(0.55, 0.25, 0.62) if on else Color(0.5, 0.46, 0.5)
	ball(c, r * 0.8, col)
	match id:
		"furia":
			cv.draw_line(c + Vector2( - r * 0.5, - r * 0.35), c + Vector2( - r * 0.1, - r * 0.15), INK, 4.0)
			cv.draw_line(c + Vector2(r * 0.5, - r * 0.35), c + Vector2(r * 0.1, - r * 0.15), INK, 4.0)
			cv.draw_arc(c + Vector2(0, r * 0.45), r * 0.3, PI + 0.4, TAU - 0.4, 10, INK, 4.0)
		"couro":
			cv.draw_arc(c, r * 0.45, 0, TAU, 6, INK, 4.0)
		"fome":
			cv.draw_arc(c, r * 0.45, 0, TAU, 16, Color(1, 1, 1, 0.8), 3.0)
			cv.draw_line(c + Vector2( - r * 0.35, - r * 0.35), c + Vector2(r * 0.35, r * 0.35), INK, 4.0)
		"pobreza":
			text(c + Vector2(0, r * 0.3), "2", int(r), Color(1, 1, 1), 3)
	for k in 2:
		cv.draw_circle(c + Vector2( - r * 0.25 + k * r * 0.5, - r * 0.1), r * 0.08, Color(1, 0.9, 0.3) if on else Color(0.8, 0.8, 0.8))


func event_icon(c: Vector2, r: float, kind: String) -> void :
	var tx: = sp({"forca": "role_dano", "tanque": "role_tanque"}.get(kind, "ev_" + kind))
	if tx != null:
		sp_icon(tx, c, r * 2.1)
		return
	match kind:
		"mercador":
			ell(c + Vector2(0, r * 0.25), r * 0.85 + 3, r * 0.7 + 3, INK)
			ell(c + Vector2(0, r * 0.25), r * 0.85, r * 0.7, Color(0.75, 0.55, 0.3))
			box(Rect2(c + Vector2( - r * 0.25, - r * 0.65), Vector2(r * 0.5, r * 0.3)), Color(0.75, 0.55, 0.3), 2.5)
			text(c + Vector2(0, r * 0.5), "$", int(r * 0.9), Ui.GOLD, 3)
		"santuario":
			box(Rect2(c + Vector2( - r * 0.7, r * 0.3), Vector2(r * 1.4, r * 0.5)), Color(0.75, 0.75, 0.8))
			box(Rect2(c + Vector2( - r * 0.15, - r * 0.5), Vector2(r * 0.3, r * 0.8)), Color(1, 0.97, 0.9), 2.5)
			ell(c + Vector2(0, - r * 0.75 + sin(t * 9.0) * 2), r * 0.15, r * 0.28, Color(1.0, 0.6, 0.1))
			cv.draw_arc(c + Vector2(0, - r * 0.7), r * 0.6, 0, TAU, 20, Color(1, 0.9, 0.4, 0.5), 3.0)
		"armadilha":
			cv.draw_arc(c + Vector2(0, r * 0.2), r * 0.85, PI, TAU, 16, INK, 7.0)
			for k in 7:
				var x: = - r * 0.75 + k * r * 0.25
				tri(c + Vector2(x, r * 0.2), c + Vector2(x + r * 0.12, - r * 0.3), c + Vector2(x + r * 0.24, r * 0.2), Color(0.8, 0.82, 0.86))
			box(Rect2(c + Vector2( - r * 0.9, r * 0.2), Vector2(r * 1.8, r * 0.25)), Color(0.5, 0.5, 0.55), 2.5)
		"embora":
			poly(PackedVector2Array([c + Vector2( - r * 0.7, - r * 0.2), c + Vector2(r * 0.1, - r * 0.2), c + Vector2(r * 0.1, - r * 0.6), c + Vector2(r * 0.8, 0), c + Vector2(r * 0.1, r * 0.6), c + Vector2(r * 0.1, r * 0.2), c + Vector2( - r * 0.7, r * 0.2)]), Color(0.6, 0.8, 0.95))
		"ouro":
			for k2 in 3:
				ell(c + Vector2( - r * 0.3 + k2 * r * 0.3, r * 0.3 - k2 * r * 0.25), r * 0.45 + 3, r * 0.22 + 3, INK)
				ell(c + Vector2( - r * 0.3 + k2 * r * 0.3, r * 0.3 - k2 * r * 0.25), r * 0.45, r * 0.22, Ui.GOLD)
		"cura":
			ball(c, r * 0.8, Color(0.5, 0.9, 0.45))
			cv.draw_rect(Rect2(c - Vector2(r * 0.15, r * 0.5), Vector2(r * 0.3, r)), Color(1, 1, 1))
			cv.draw_rect(Rect2(c - Vector2(r * 0.5, r * 0.15), Vector2(r, r * 0.3)), Color(1, 1, 1))
		"oleo":
			poly(PackedVector2Array([c + Vector2(0, - r), c + Vector2(r * 0.6, r * 0.2), c + Vector2(0, r * 0.8), c + Vector2( - r * 0.6, r * 0.2)]), Color(0.3, 0.25, 0.2))
			ell(c + Vector2( - r * 0.15, 0), r * 0.12, r * 0.2, Color(1, 1, 1, 0.5))
		"pacto":
			ball(c, r * 0.8, Color(0.55, 0.25, 0.62))
			for k3 in 5:
				var a: = - PI / 2 + k3 * TAU * 2.0 / 5.0
				var b: = - PI / 2 + (k3 + 1) * TAU * 2.0 / 5.0
				cv.draw_line(c + Vector2.from_angle(a) * r * 0.55, c + Vector2.from_angle(b) * r * 0.55, Ui.GOLD, 3.0)
		"forca":
			role_badge(c, "dano", r * 0.8)
		"tanque":
			role_badge(c, "tanque", r * 0.8)
		_:
			ball(c, r * 0.8, Color(0.7, 0.7, 0.7))




func scenery(area: Rect2, world: int) -> void :
	var tx: = sp("cen_" + CENARIO[clampi(world, 0, 3)])
	if tx != null:
		_scenery_sprite(tx, area)
		return
	match world:
		1:
			_mina(area)
		2:
			_torre(area)
		3:
			BICHOS.castelo(self, area)
		_:
			_brejo(area)


# Fundo pintado: a foto cobre o quadro lógico (1280 x 720, a partir de y = -76).
# Em tela mais larga/alta ele cresce a partir do horizonte (640, 320), para o
# chão continuar onde os bichos pisam.
func _scenery_sprite(tx: Texture2D, area: Rect2) -> void:
	var frame: = Rect2(0, -76, 1280, 720)
	var p: = Vector2(640, 320)
	var k: = maxf(1.0, maxf(maxf((p.x - area.position.x) / (p.x - frame.position.x), (area.end.x - p.x) / (frame.end.x - p.x)),
		maxf((p.y - area.position.y) / (p.y - frame.position.y), (area.end.y - p.y) / (frame.end.y - p.y))))
	cv.draw_texture_rect(tx, Rect2(p - (p - frame.position) * k, frame.size * k), false)


func _grad(r: Rect2, top: Color, bot: Color) -> void :
	cv.draw_polygon(PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]), 
		PackedColorArray([top, top, bot, bot]))


func _brejo(a: Rect2) -> void :
	_grad(Rect2(a.position.x, a.position.y, a.size.x, 300 - a.position.y), Color(0.36, 0.62, 0.62), Color(0.78, 0.9, 0.72))
	var x: = floorf(a.position.x / 220.0) * 220.0 - 40.0
	while x < a.end.x + 220.0:
		ell(Vector2(x, 300), 170, 70 + (int(absf(x)) / 220 % 3) * 18, Color(0.42, 0.62, 0.38))
		x += 220.0
	_grad(Rect2(a.position.x, 290, a.size.x, a.end.y - 290), Color(0.4, 0.58, 0.26), Color(0.3, 0.45, 0.2))
	for p: Vector3 in [Vector3(640, 360, 150), Vector3(80, 470, 90), Vector3(1180, 430, 110), Vector3(760, 600, 120), Vector3(-160, 380, 100), Vector3(1440, 560, 110)]:
		ell(Vector2(p.x, p.y), p.z + 4, p.z * 0.28 + 4, Color(0.22, 0.34, 0.16))
		ell(Vector2(p.x, p.y), p.z, p.z * 0.28, Color(0.36, 0.6, 0.62))
		ell(Vector2(p.x - p.z * 0.3, p.y - p.z * 0.08), p.z * 0.3, p.z * 0.06, Color(1, 1, 1, 0.35))
	for p2: Vector2 in [Vector2(600, 362), Vector2(690, 352), Vector2(1150, 432)]:
		ell(p2, 22, 8, Color(0.2, 0.5, 0.2))
		ell(p2 + Vector2(0, -2), 20, 7, Color(0.38, 0.75, 0.32))
	for x2 in [30.0, 52.0, 560.0, 742.0, 1240.0, 1262.0, 470.0, -90.0, -60.0, 1350.0, 1380.0]:
		var base: = Vector2(x2, 300 + fmod(absf(x2), 37.0))
		cv.draw_line(base, base + Vector2(3, -90), Color(0.25, 0.42, 0.15), 4.0)
		ell(base + Vector2(3, -88), 6, 16, INK)
		ell(base + Vector2(3, -88), 4.5, 14, Color(0.5, 0.3, 0.16))


func _mina(a: Rect2) -> void :
	_grad(Rect2(a.position.x, a.position.y, a.size.x, 320 - a.position.y), Color(0.12, 0.09, 0.08), Color(0.3, 0.22, 0.17))

	var k: = 0
	var y: = 40.0
	while y < 300.0:
		var x: = a.position.x - 40.0 + fmod(y * 3.7, 90.0)
		while x < a.end.x:
			ell(Vector2(x, y), 34 + (k % 3) * 8, 16 + (k % 2) * 6, Color(0.24, 0.18, 0.15) if k % 2 == 0 else Color(0.34, 0.25, 0.19))
			x += 110.0 + (k % 4) * 15.0
			k += 1
		y += 46.0

	for cp: Vector2 in [Vector2(150, 140), Vector2(520, 90), Vector2(880, 170), Vector2(1210, 110), Vector2(-120, 200), Vector2(1420, 180)]:
		for j in 3:
			var b: = cp + Vector2(j * 16 - 16, 0)
			poly(PackedVector2Array([b + Vector2(-8, 0), b + Vector2(0, -30 - j * 8 + (j % 2) * 14), b + Vector2(8, 0)]), Color(0.45, 0.85, 0.95), 2.0)

	_grad(Rect2(a.position.x, 310, a.size.x, a.end.y - 310), Color(0.42, 0.3, 0.2), Color(0.25, 0.17, 0.12))

	cv.draw_line(Vector2(a.position.x, 372), Vector2(a.end.x, 372), Color(0.55, 0.55, 0.6), 6.0)
	cv.draw_line(Vector2(a.position.x, 404), Vector2(a.end.x, 404), Color(0.55, 0.55, 0.6), 6.0)
	var sx: = floorf(a.position.x / 60.0) * 60.0
	while sx < a.end.x:
		cv.draw_rect(Rect2(sx, 366, 18, 46), Color(0.4, 0.26, 0.15))
		sx += 60.0
	cv.draw_line(Vector2(a.position.x, 372), Vector2(a.end.x, 372), Color(0.62, 0.62, 0.68), 5.0)
	cv.draw_line(Vector2(a.position.x, 404), Vector2(a.end.x, 404), Color(0.62, 0.62, 0.68), 5.0)

	var bx: = floorf((a.position.x - 60.0) / 330.0) * 330.0 + 60.0
	while bx < a.end.x + 40.0:
		box(Rect2(bx - 14, 0 + a.position.y * 0.0, 28, 330), Color(0.5, 0.33, 0.18), 3.0)
		box(Rect2(bx - 60, 8, 120, 26), Color(0.55, 0.36, 0.2), 3.0)
		cv.draw_line(Vector2(bx + 40, 34), Vector2(bx + 40, 70), INK, 2.0)
		cv.draw_circle(Vector2(bx + 40, 84), 30, Color(1.0, 0.8, 0.3, 0.15))
		box(Rect2(bx + 31, 70, 18, 24), Color(1.0, 0.85, 0.4), 2.0)
		bx += 330.0

	for i in 14:
		ell(Vector2(a.position.x + fmod(i * 197.0, maxf(1.0, a.size.x)), 440 + (i * 53) % 190), 10 + i % 3 * 5, 6 + i % 2 * 3, Color(0.32, 0.22, 0.15))


func _torre(a: Rect2) -> void :
	_grad(Rect2(a.position.x, a.position.y, a.size.x, 330 - a.position.y), Color(0.2, 0.18, 0.32), Color(0.36, 0.32, 0.45))

	var row: = 0
	var y: = 10.0
	while y < 320.0:
		var off: = 0.0 if row % 2 == 0 else 45.0
		var x: = floorf(a.position.x / 90.0) * 90.0 - off
		cv.draw_line(Vector2(a.position.x, y), Vector2(a.end.x, y), Color(0.16, 0.14, 0.24), 2.0)
		while x < a.end.x:
			cv.draw_line(Vector2(x, y), Vector2(x, y + 34), Color(0.16, 0.14, 0.24), 2.0)
			x += 90.0
		y += 34.0
		row += 1

	var wx: = floorf((a.position.x - 200.0) / 420.0) * 420.0 + 200.0
	var n: = 0
	while wx < a.end.x + 100.0:
		var wr: = Rect2(wx - 55, 60, 110, 150)
		box(wr, Color(0.08, 0.1, 0.25), 6.0)
		cv.draw_circle(Vector2(wx, 60), 55, Color(0.08, 0.1, 0.25))
		cv.draw_arc(Vector2(wx, 60), 58, PI, TAU, 20, INK, 6.0)
		if n % 2 == 0:
			cv.draw_circle(Vector2(wx + 18, 70), 22, Color(1.0, 0.97, 0.8))
			cv.draw_circle(Vector2(wx + 28, 64), 18, Color(0.08, 0.1, 0.25))
		for s in 3:
			cv.draw_circle(Vector2(wx - 30 + s * 25, 120 + (s % 2) * 40), 2.5, Color(1, 1, 0.9))
		cv.draw_line(Vector2(wx, 10), Vector2(wx, 210), INK, 4.0)

		var bxx: = wx + 210.0
		poly(PackedVector2Array([Vector2(bxx - 30, 40), Vector2(bxx + 30, 40), Vector2(bxx + 30, 190), Vector2(bxx, 165), Vector2(bxx - 30, 190)]), Color(0.65, 0.12, 0.18))
		ell(Vector2(bxx, 100), 14, 14, Ui.GOLD)
		wx += 420.0
		n += 1

	_grad(Rect2(a.position.x, 320, a.size.x, a.end.y - 320), Color(0.45, 0.42, 0.5), Color(0.3, 0.28, 0.36))
	var ty: = 320.0
	var r2: = 0
	while ty < a.end.y:
		var tx: = floorf(a.position.x / 80.0) * 80.0 + (40.0 if r2 % 2 == 1 else 0.0)
		while tx < a.end.x:
			cv.draw_rect(Rect2(tx, ty, 40, 30), Color(0.25, 0.23, 0.3, 0.5))
			tx += 80.0
		ty += 30.0
		r2 += 1

	cv.draw_rect(Rect2(a.position.x, 380, a.size.x, 44), Color(0.6, 0.12, 0.16))
	cv.draw_line(Vector2(a.position.x, 384), Vector2(a.end.x, 384), Ui.GOLD, 3.0)
	cv.draw_line(Vector2(a.position.x, 420), Vector2(a.end.x, 420), Ui.GOLD, 3.0)


# ---------------------------------------------------------------- Fase 6: peças novas da tela

# Porta da sala no mapa: arco de pedra com o símbolo do tipo de sala.
func door(c: Vector2, r: float, kind: String, col: Color) -> void:
	var w: = r * 1.25
	var tx: = sp("sala_porta")
	if tx != null:
		sp_foot(tx, c + Vector2(0, r * 0.95), w * 2.0, r * 2.15)
	else:
		_door_arch(c, r, w, col)
	cv.draw_circle(c + Vector2(0, r * 0.15), r * 0.55, Color(col, 0.35 + 0.1 * sin(t * 3.0)))
	match kind:
		"luta":
			role_badge(c + Vector2(0, r * 0.15), "dano", r * 0.42)
		"elite":
			role_badge(c + Vector2(0, r * 0.15), "dano", r * 0.42)
			crown(c + Vector2(0, -r * 0.38), r * 0.22)
		"evento":
			text(c + Vector2(0, r * 0.42), "?", int(r * 0.8), Ui.PAPER, 6)
		"tesouro":
			chest(c + Vector2(0, r * 0.25), r * 0.45)
		"fogueira":
			campfire(c + Vector2(0, r * 0.35), r * 0.5)
		"chefe":
			pass


func _door_arch(c: Vector2, r: float, w: float, col: Color) -> void:
	var arch: = PackedVector2Array()
	arch.append(c + Vector2(-w, r * 0.9))
	for k in 17:
		var a: = PI + k * PI / 16.0
		arch.append(c + Vector2(cos(a) * w, sin(a) * w * 0.9 - r * 0.1))
	arch.append(c + Vector2(w, r * 0.9))
	poly(arch, Color(0.55, 0.5, 0.48), 4.0)
	var inner: = PackedVector2Array()
	inner.append(c + Vector2(-w * 0.72, r * 0.9))
	for k2 in 17:
		var a2: = PI + k2 * PI / 16.0
		inner.append(c + Vector2(cos(a2) * w * 0.72, sin(a2) * w * 0.65 - r * 0.05))
	inner.append(c + Vector2(w * 0.72, r * 0.9))
	poly(inner, col.darkened(0.55), 3.0)


func chest(c: Vector2, r: float) -> void:
	var tx: = sp("sala_bau")
	if tx != null:
		sp_foot(tx, c + Vector2(0, r * 0.75), r * 2.3, r * 1.75)
		_chest_sparkles(c, r)
		return
	box(Rect2(c + Vector2(-r, -r * 0.2), Vector2(r * 2.0, r * 0.9)), Color(0.62, 0.36, 0.18))
	poly(PackedVector2Array([c + Vector2(-r, -r * 0.2), c + Vector2(-r * 0.85, -r * 0.75), c + Vector2(r * 0.85, -r * 0.75), c + Vector2(r, -r * 0.2)]), Color(0.72, 0.44, 0.22))
	cv.draw_rect(Rect2(c + Vector2(-r, -r * 0.05), Vector2(r * 2.0, r * 0.14)), Ui.GOLD)
	box(Rect2(c + Vector2(-r * 0.16, -r * 0.25), Vector2(r * 0.32, r * 0.4)), Ui.GOLD, 2.5)
	_chest_sparkles(c, r)


func _chest_sparkles(c: Vector2, r: float) -> void:
	for k in 3:
		var a: = t * 2.0 + k * 2.1
		cv.draw_circle(c + Vector2(cos(a) * r * 0.9, -r * 1.0 + sin(a * 1.3) * r * 0.15), maxf(2.0, r * 0.07), Color(1, 0.95, 0.5, 0.9))


func campfire(c: Vector2, r: float) -> void:
	var tx: = sp("sala_fogueira")
	if tx != null:
		var fl: = 1.0 + 0.05 * sin(t * 11.0)
		cv.draw_circle(c + Vector2(0, -r * 0.4), r * (1.0 + 0.08 * sin(t * 7.0)), Color(1.0, 0.7, 0.2, 0.16))
		sp_foot(tx, c + Vector2(0, r * 0.45), r * 2.0, r * 1.8, 1.0, Color.WHITE, Vector2(2.0 - fl, fl))
		return
	for s in [-1.0, 1.0]:
		cv.draw_line(c + Vector2(-r * 0.8 * s, r * 0.35), c + Vector2(r * 0.8 * s, -r * 0.05), INK, r * 0.28)
		cv.draw_line(c + Vector2(-r * 0.8 * s, r * 0.35), c + Vector2(r * 0.8 * s, -r * 0.05), Color(0.55, 0.35, 0.2), r * 0.18)
	var fl: = 1.0 + 0.12 * sin(t * 11.0)
	poly(PackedVector2Array([c + Vector2(-r * 0.5, 0), c + Vector2(-r * 0.25, -r * 0.9 * fl), c + Vector2(0, -r * 0.5), c + Vector2(r * 0.2, -r * 1.2 * fl), c + Vector2(r * 0.5, 0)]), Color(1.0, 0.5, 0.1), 2.5)
	cv.draw_colored_polygon(PackedVector2Array([c + Vector2(-r * 0.25, 0), c + Vector2(0, -r * 0.55 * fl), c + Vector2(r * 0.25, 0)]), Color(1.0, 0.9, 0.35))


func soup(c: Vector2, r: float) -> void:
	var tx: = sp("sala_sopa")
	if tx != null:
		sp_foot(tx, c + Vector2(0, r * 0.9), r * 2.1, r * 2.0)
		return
	ell(c + Vector2(0, r * 0.25), r * 0.95 + 3, r * 0.6 + 3, INK)
	ell(c + Vector2(0, r * 0.25), r * 0.95, r * 0.6, Color(0.5, 0.35, 0.28))
	ell(c + Vector2(0, -r * 0.05), r * 0.85, r * 0.22, Color(1.0, 0.6, 0.15))
	for k in 3:
		var y: = -r * 0.35 - fmod(t * 20.0 + k * 9.0, r * 0.6)
		cv.draw_arc(c + Vector2(-r * 0.4 + k * r * 0.4, y), r * 0.1, -PI * 0.5, PI * 0.5, 6, Color(1, 1, 1, 0.6), 2.0)


func tomb(c: Vector2, r: float, label: String) -> void:
	var tx: = sp("sala_lapide")
	if tx != null:
		sp_foot(tx, c + Vector2(0, r * 0.95), r * 1.7, r * 1.95)
		text(c + Vector2(0, -r * 1.05 + sin(t * 2.0) * 3.0), "Z", int(r * 0.5), Color(1, 1, 1), 4)
		return
	var pts: = PackedVector2Array([c + Vector2(-r * 0.7, r * 0.9), c + Vector2(-r * 0.7, -r * 0.3)])
	for k in 9:
		var a: = PI + k * PI / 8.0
		pts.append(c + Vector2(cos(a) * r * 0.7, -r * 0.3 + sin(a) * r * 0.6))
	pts.append(c + Vector2(r * 0.7, r * 0.9))
	poly(pts, Color(0.72, 0.72, 0.76), 3.5)
	text(c + Vector2(0, r * 0.1), "zzz", int(r * 0.45), INK)
	text(c + Vector2(0, -r * 1.05 + sin(t * 2.0) * 3.0), "Z", int(r * 0.5), Color(1, 1, 1), 4)


# Contador do Tatu-Bomba (rodadas até o BUM).
func fuse_badge(c: Vector2, r: float, n: int) -> void:
	var col: = Color(0.95, 0.25, 0.15) if n <= 1 else Color(1.0, 0.6, 0.1)
	ball(c, r * (1.0 + (0.12 * sin(t * 12.0) if n <= 1 else 0.0)), col)
	text(c + Vector2(0, r * 0.38), str(n), int(r * 1.1), Color(1, 1, 1), 3)
