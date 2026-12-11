extends RefCounted

# Desenho dos equipamentos da Expedição na vitrine da loja (gancho
# draw_shop_item da Fase 6): 7 armas de classe, 3 pergaminhos e 3 mascotes.
# Itens antigos (relíquias, mochila, ração...) continuam em shop_art.gd.

const H = preload("res://scripts/minigames/expedicao_herois.gd")
const SPR = preload("res://scripts/minigames/sprites.gd")
const INK: = Color(0.2, 0.1, 0.07)
const GOLD: = Color(0.98, 0.74, 0.12)
const WHITE: = Color(1, 1, 1)

const ITEMS: = ["arma_espada", "arma_sino", "arma_machado", "arma_cajado", "arma_adaga", "arma_varinha", "arma_arco",
	"perg_fogo", "perg_cura", "perg_escudo", "masc_pintinho", "masc_cachorro", "masc_vagalume"]


static func draw(ci: CanvasItem, item_id: String, rect: Rect2, t: float) -> bool:
	if not item_id in ITEMS:
		return false
	H._ci = ci
	H._t = t
	H._s = minf(rect.size.x, rect.size.y) / 200.0
	if H._s <= 0.0:
		return true
	H._o = rect.get_center() + Vector2(0, sin(t * 2.2) * 3.0 * H._s)
	# brilho de vitrine atrás do item
	for k in 8:
		var a: = t * 0.4 + k * TAU / 8.0
		ci.draw_line(H._p(Vector2.from_angle(a) * 60.0), H._p(Vector2.from_angle(a) * 86.0), Color(1, 1, 0.85, 0.35), 5.0 * H._s)
	# arte IA (fase 7): o item pronto em sprite; sem ele, o desenho por código
	var tx: = SPR.tex("expedicao", "loja_" + item_id)
	if tx != null:
		var side: = 150.0 * H._s
		SPR.draw_fit(ci, tx, Rect2(H._o - Vector2(side, side) * 0.5, Vector2(side, side)))
		return true
	match item_id:
		"arma_espada": _espada()
		"arma_sino": _sino()
		"arma_machado": _machado()
		"arma_cajado": _cajado()
		"arma_adaga": _adaga()
		"arma_varinha": _varinha()
		"arma_arco": _arco()
		"perg_fogo": _pergaminho(Color(1.0, 0.45, 0.12), "fogo")
		"perg_cura": _pergaminho(Color(0.35, 0.8, 0.35), "cura")
		"perg_escudo": _pergaminho(Color(0.4, 0.7, 1.0), "escudo")
		"masc_pintinho": _pintinho()
		"masc_cachorro": _cachorro()
		"masc_vagalume": _vagalume()
	return true


# Itens antigos da expedição desenhados por shop_art.gd (cantil, lanterna,
# mochila, cinto, ração, dado): com o sprite pronto, desenha no quadro lógico
# 200 x 200 de shop_art (transformação já aplicada) e devolve true.
const OLD_SPRITE: = {"cantil": "r_cantil", "lanterna": "r_lanterna", "mochila": "loja_mochila", "cinto": "loja_cinto",
	"racao": "loja_racao", "dado": "loja_dado"}


static func shop_sprite(ci: CanvasItem, item: String, t: float) -> bool:
	var tx: = SPR.tex("expedicao", OLD_SPRITE.get(item, ""))
	if tx == null:
		return false
	SPR.draw_fit(ci, tx, Rect2(-75, -84 + sin(t * 2.2) * 4.0, 150, 150))
	return true


static func _espada() -> void:
	H._poly([Vector2(-8, 40), Vector2(8, 40), Vector2(10, -66), Vector2(0, -84), Vector2(-10, -66)], Color(0.88, 0.9, 0.96))
	H._line(Vector2(0, 30), Vector2(0, -70), Color(0.7, 0.72, 0.8), 3.0, 0.0)
	H._poly([Vector2(-34, 40), Vector2(34, 40), Vector2(30, 50), Vector2(-30, 50)], GOLD)
	H._line(Vector2(0, 52), Vector2(0, 78), Color(0.55, 0.3, 0.2), 10.0)
	H._disc(Vector2(0, 84), 8, GOLD)
	# penas no cabo
	H._ell(Vector2(-20, 64), 8, 16, WHITE, 2.5, 0.6)
	H._ell(Vector2(20, 64), 8, 16, WHITE, 2.5, -0.6)
	H._sparkle(Vector2(14, -70), 10.0)


static func _sino() -> void:
	H._line(Vector2(0, -76), Vector2(0, -56), Color(0.55, 0.35, 0.2), 6.0)
	H._poly([Vector2(-22, -58), Vector2(22, -58), Vector2(46, 34), Vector2(-46, 34)], GOLD, 3.5)
	H._ell(Vector2(0, 36), 50, 10, GOLD.darkened(0.15))
	H._line(Vector2(-30, -10), Vector2(30, -10), Color(0.85, 0.55, 0.1), 4.0, 0.0)
	H._disc(Vector2(sin(H._t * 5.0) * 10.0, 52), 11, Color(0.5, 0.45, 0.42))
	for k in 3:
		H._ci.draw_arc(H._p(Vector2(50, -10)), (12.0 + k * 10.0) * H._s, -0.7, 0.7, 8, Color(0.98, 0.74, 0.12, 0.8), 3.0 * H._s)
	H._sparkle(Vector2(-30, -40), 8.0)


static func _machado() -> void:
	H._line(Vector2(-30, 80), Vector2(16, -60), Color(0.62, 0.42, 0.22), 10.0)
	H._poly([Vector2(8, -62), Vector2(56, -86), Vector2(70, -30), Vector2(24, -20)], Color(1.0, 0.86, 0.3), 3.5)
	for k in 6:
		H._ci.draw_circle(H._p(Vector2(34 + (k % 2) * 12, -62 + (k / 2) * 14)), 4.0 * H._s, Color(0.85, 0.62, 0.1))
	H._ell(Vector2(4, -66), 10, 18, Color(0.45, 0.7, 0.3), 2.5, -0.5)
	H._sparkle(Vector2(68, -86), 9.0)


static func _cajado() -> void:
	H._line(Vector2(-10, 84), Vector2(6, -40), Color(0.62, 0.42, 0.22), 8.0)
	H._disc(Vector2(8, -56), 26, Color(0.98, 0.6, 0.72))
	for k in 3:
		H._ci.draw_arc(H._p(Vector2(8, -56)), (8.0 + k * 6.0) * H._s, k * 1.2, k * 1.2 + PI * 1.2, 10, Color(0.8, 0.35, 0.5), 2.5)
	H._ci.draw_circle(H._p(Vector2(8, -56)), (34.0 + 4.0 * sin(H._t * 3.0)) * H._s, Color(0.5, 1.0, 0.6, 0.2))
	H._line(Vector2(30, -20), Vector2(30, -4), Color(0.3, 0.8, 0.3), 4.0, 0.0)
	H._line(Vector2(22, -12), Vector2(38, -12), Color(0.3, 0.8, 0.3), 4.0, 0.0)


static func _adaga() -> void:
	H._poly([Vector2(-6, 30), Vector2(6, 30), Vector2(4, -60), Vector2(0, -78), Vector2(-4, -60)], Color(0.85, 0.88, 0.95))
	H._poly([Vector2(-26, 30), Vector2(26, 30), Vector2(20, 40), Vector2(-20, 40)], Color(0.35, 0.6, 0.3))
	H._line(Vector2(0, 42), Vector2(0, 74), Color(0.3, 0.2, 0.15), 9.0)
	# espinhos de roseira
	for k in 3:
		H._poly([Vector2(-6, -20 + k * 20), Vector2(-16, -26 + k * 20), Vector2(-6, -12 + k * 20)], Color(0.35, 0.6, 0.3), 1.5)
	H._disc(Vector2(16, 20), 9, Color(0.9, 0.2, 0.35), 2.0)
	H._sparkle(Vector2(10, -74), 9.0)


static func _varinha() -> void:
	H._line(Vector2(-40, 70), Vector2(24, -40), Color(0.45, 0.28, 0.6), 7.0)
	H._ell(Vector2(30, -54), 14, 30, Color(0.55, 0.4, 0.3), 3.0, 0.6)
	H._ci.draw_circle(H._p(Vector2(40, -74)), (10.0 + 3.0 * sin(H._t * 7.0)) * H._s, Color(1.0, 0.85, 0.3))
	for k in 5:
		var a: = H._t * 2.0 + k * TAU / 5.0
		H._sparkle(Vector2(40, -74) + Vector2.from_angle(a) * 30.0, 6.0)


static func _arco() -> void:
	H._ci.draw_arc(H._p(Vector2(30, 0)), 80.0 * H._s, PI * 0.6, PI * 1.4, 24, INK, 13.0 * H._s)
	H._ci.draw_arc(H._p(Vector2(30, 0)), 80.0 * H._s, PI * 0.6, PI * 1.4, 24, Color(0.62, 0.42, 0.22), 8.0 * H._s)
	H._line(Vector2(5, -76), Vector2(5, 76), Color(0.95, 0.95, 0.9), 2.0, 0.5)
	H._line(Vector2(-60, 0), Vector2(60, 0), Color(0.6, 0.45, 0.3), 4.0)
	H._poly([Vector2(60, -8), Vector2(80, 0), Vector2(60, 8)], Color(0.75, 0.78, 0.85))
	H._poly([Vector2(-60, 0), Vector2(-70, -12), Vector2(-52, 0), Vector2(-70, 12)], Color(0.9, 0.3, 0.25), 2.0)
	for k in 2:
		H._ell(Vector2(-58 + k * 12, -60 + k * 4), 6, 10, Color(0.4, 0.65, 0.3), 2.0, 0.3)


static func _pergaminho(col: Color, kind: String) -> void:
	H._poly([Vector2(-56, -54), Vector2(56, -54), Vector2(56, 54), Vector2(-56, 54)], Color(0.98, 0.92, 0.75))
	for s: float in [-1.0, 1.0]:
		H._ell(Vector2(0, s * 58), 64, 12, Color(0.85, 0.7, 0.45))
		H._disc(Vector2(-64, s * 58), 8, Color(0.6, 0.4, 0.22), 2.0)
		H._disc(Vector2(64, s * 58), 8, Color(0.6, 0.4, 0.22), 2.0)
	match kind:
		"fogo":
			var fl: = 1.0 + 0.12 * sin(H._t * 10.0)
			H._poly([Vector2(-26, 24), Vector2(-14, -16 * fl), Vector2(-4, 4), Vector2(6, -34 * fl), Vector2(18, -2), Vector2(26, 24)], col, 3.0)
			H._poly([Vector2(-10, 24), Vector2(0, -6 * fl), Vector2(10, 24)], Color(1.0, 0.9, 0.35), 0.0)
		"cura":
			H._disc(Vector2(0, 0), 28, col)
			H._line(Vector2(0, -16), Vector2(0, 16), WHITE, 8.0, 0.0)
			H._line(Vector2(-16, 0), Vector2(16, 0), WHITE, 8.0, 0.0)
		"escudo":
			H._ci.draw_circle(H._p(Vector2(0, 0)), (34.0 + 2.0 * sin(H._t * 3.0)) * H._s, Color(col, 0.35))
			H._poly([Vector2(-22, -24), Vector2(22, -24), Vector2(22, 4), Vector2(0, 28), Vector2(-22, 4)], col, 3.0)
			H._ell(Vector2(-8, -12), 5, 8, Color(1, 1, 1, 0.7), 0.0)
	H._sparkle(Vector2(44, -40), 8.0)


static func _pintinho() -> void:
	var y: = Color(1.0, 0.88, 0.25)
	H._ell(Vector2(0, 20), 50, 46, y)
	H._ell(Vector2(40, 10), 16, 24, y, 3.0, 0.7)
	H._disc(Vector2(-10, -34), 34, y)
	H._eyes(Vector2(-14, -38), 12, 8)
	H._poly([Vector2(-40, -30), Vector2(-62, -24), Vector2(-40, -16)], Color(1.0, 0.55, 0.1))
	for sx: float in [-1.0, 1.0]:
		H._line(Vector2(sx * 16, 62), Vector2(sx * 20, 82), Color(1.0, 0.55, 0.1), 6.0)
	# capacetinho de herói
	H._poly([Vector2(-36, -54), Vector2(-26, -76), Vector2(10, -76), Vector2(18, -54)], Color(0.85, 0.25, 0.25))
	H._ell(Vector2(-10, -78), 6, 10, WHITE, 2.0)


static func _cachorro() -> void:
	var c: = Color(0.82, 0.6, 0.38)
	H._ell(Vector2(10, 30), 52, 40, c)
	H._ell(Vector2(60, 6), 10, 22, c, 3.0, 0.4 + 0.3 * sin(H._t * 10.0))
	H._disc(Vector2(-30, -30), 36, c)
	for sx: float in [-1.0, 1.0]:
		H._ell(Vector2(-30 + sx * 34, -26), 12, 26, c.darkened(0.25), 2.5, sx * 0.3)
	H._eyes(Vector2(-34, -38), 12, 7)
	H._ell(Vector2(-42, -12), 16, 11, Color(0.95, 0.85, 0.75))
	H._ci.draw_circle(H._p(Vector2(-48, -18)), 6.0 * H._s, INK)
	H._ell(Vector2(-40, 4), 6, 9, Color(0.95, 0.45, 0.55), 2.0)
	H._line(Vector2(-60, 4), Vector2(0, 4), Color(0.85, 0.15, 0.15), 6.0)
	H._disc(Vector2(-30, 12), 7, GOLD, 2.0)
	for sx2: float in [-1.0, 1.0]:
		H._ell(Vector2(10 + sx2 * 28, 70), 11, 8, c.darkened(0.15))
	# lupa de farejador
	H._ci.draw_arc(H._p(Vector2(62, -44)), 16.0 * H._s, 0, TAU, 20, INK, 6.0 * H._s)
	H._ci.draw_circle(H._p(Vector2(62, -44)), 13.0 * H._s, Color(0.8, 0.95, 1.0, 0.6))
	H._line(Vector2(74, -32), Vector2(88, -18), Color(0.55, 0.35, 0.2), 5.0)


static func _vagalume() -> void:
	var glow: = 0.35 + 0.15 * sin(H._t * 4.0)
	H._ci.draw_circle(H._p(Vector2(10, 30)), 70.0 * H._s, Color(1.0, 1.0, 0.5, glow * 0.5))
	for sx: float in [-1.0, 1.0]:
		H._ell(Vector2(sx * 26, -30 + sin(H._t * 25.0) * 6.0), 18, 34, Color(0.85, 0.95, 1.0, 0.85), 2.5, sx * 0.5)
	H._ell(Vector2(10, 40), 30, 34, Color(1.0, 1.0, 0.55 + glow))
	H._ell(Vector2(0, -6), 30, 26, Color(0.3, 0.3, 0.38))
	H._disc(Vector2(-6, -40), 24, Color(0.3, 0.3, 0.38))
	H._eyes(Vector2(-6, -42), 9, 6.5)
	for sx2: float in [-1.0, 1.0]:
		H._line(Vector2(-6 + sx2 * 8, -60), Vector2(-6 + sx2 * 18, -82), INK, 2.5, 0.0)
		H._disc(Vector2(-6 + sx2 * 18, -84), 4, Color(1.0, 1.0, 0.6), 1.5)
	# maletinha de médico
	H._poly([Vector2(30, -20), Vector2(64, -20), Vector2(64, 4), Vector2(30, 4)], WHITE, 2.5)
	H._line(Vector2(47, -16), Vector2(47, 0), Color(0.9, 0.2, 0.2), 4.0, 0.0)
	H._line(Vector2(39, -8), Vector2(55, -8), Color(0.9, 0.2, 0.2), 4.0, 0.0)
