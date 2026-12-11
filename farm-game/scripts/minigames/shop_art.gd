extends RefCounted

# Desenhos dos itens das lojas dos minigames (vitrine e miniaturas).
# Tudo é desenhado num quadro lógico de 200 x 200 centrado em (0, 0) e
# escalado para o retângulo pedido. Os traços copiam os desenhos que cada
# jogo já faz do mesmo item/herói (sobrevivente, combo, pesca, expedição),
# para a loja mostrar exatamente o que o jogador vai ver na partida.
#
#   draw_item(ci, game_id, item_id, rect, t, kind)
#     t = tempo em segundos (0 = pose parada, usada nas miniaturas)
#     kind = tipo do item na loja; só serve para escolher o ícone genérico
#            quando o item não tem desenho próprio.

const Ui = preload("res://scripts/game/ui.gd")
const L = preload("res://scripts/lib.gd")
const MGR = preload("res://scripts/minigames/registry.gd")
const SPR = preload("res://scripts/minigames/sprites.gd")

const INK: = Color(0.2, 0.1, 0.07)
const WHITE: = Color(1, 1, 1)
const LOGICAL: = 200.0

# item -> desenho (chave "jogo/item"; "*/item" vale para qualquer jogo)
const ART: = {
	"sobrevivente/heroi_vaca": "_vaca",
	"sobrevivente/heroi_pato": "_pato",
	"sobrevivente/perm_vida": "_chapeu_couro",
	"sobrevivente/perm_ima": "_bolso_ima",
	"sobrevivente/perm_botas": "_botinas",
	"sobrevivente/perm_arma": "_bodoque",
	"combo/galinha_bomba": "_galinha_bomba",
	"combo/mais5": "_mais5",
	"combo/skin_noite": "_feira_noite",
	"combo/chuva": "_chuva",
	"combo/bilhete": "_bilhete",
	"pesca/vara_reforcada": "_vara",
	"pesca/boia_sino": "_boia_sino",
	"pesca/minhocao": "_minhocao",
	"pesca/linha_aco": "_linha_aco",
	"pesca/boia_patinho": "_boia_patinho",
	"expedicao/cantil": "_cantil",
	"expedicao/lanterna": "_lanterna",
	"expedicao/mochila": "_mochila",
	"expedicao/cinto": "_cinto",
	"expedicao/racao": "_racao",
	"expedicao/dado": "_dado_osso",
	"*/up_bolso": "_bolso_fundo",
	"*/up_cesto": "_cesto_maior",
	"*/up_kit": "_kit_partida",
	"*/gear_trevo": "_trevo",
	"*/gear_lupa": "_lupa",
	"sobrevivente/gear_chapeu": "_chapeu_couro",
	"sobrevivente/gear_botas": "_botinas",
	"sobrevivente/gear_ima": "_bolso_ima",
}

# genérico por tipo de item
const GENERIC: = {"boost": "_frasco", "mecanica": "_caixa", "perm": "_coroa", "upgrade": "_coroa", "skin": "_paleta", "heroi": "_misterio", "gear": "_caixa"}

static var _ci: CanvasItem
static var _b: = Transform2D.IDENTITY
static var _t: = 0.0
static var _game: = ""


# ---------------------------------------------------------------- entrada

static func has_art(game_id: String, item_id: String) -> bool:
	# Fase 6: jogo com draw_shop_item desenha os próprios itens (equipamentos)
	return ART.has(game_id + "/" + item_id) or ART.has("*/" + item_id) or game_draws_items(game_id)


static func art_name(game_id: String, item_id: String, kind: = "") -> String:
	var k: = game_id + "/" + item_id
	if ART.has(k):
		return ART[k]
	if ART.has("*/" + item_id):
		return ART["*/" + item_id]
	return GENERIC.get(kind, "_caixa")


# Fase 6: o jogo pode desenhar os próprios itens com
#   static func draw_shop_item(ci, item_id, rect, t) -> bool   (true = desenhou)
static var _own: = {}


static func game_draws_items(game_id: String) -> bool:
	if not MGR.LIST.has(game_id):
		return false
	if not _own.has(game_id):
		_own[game_id] = false
		for m: Dictionary in MGR.script_of(game_id).get_script_method_list():
			if String(m.get("name", "")) == "draw_shop_item":
				_own[game_id] = true
	return _own[game_id]


static func draw_item(ci: CanvasItem, game_id: String, item_id: String, rect: Rect2, t: float, kind: = "") -> void :
	if game_draws_items(game_id) and bool(MGR.script_of(game_id).call("draw_shop_item", ci, item_id, rect, t)):
		return
	var s: = minf(rect.size.x, rect.size.y) / LOGICAL
	if s <= 0.0:
		return
	_ci = ci
	_t = t
	_game = game_id
	_b = Transform2D(0.0, Vector2(s, s), 0.0, rect.get_center())
	_tf()
	match art_name(game_id, item_id, kind):
		"_vaca": _vaca()
		"_pato": _pato()
		"_chapeu_couro": _chapeu_couro()
		"_bolso_ima": _bolso_ima()
		"_botinas": _botinas()
		"_bodoque": _bodoque()
		"_galinha_bomba": _galinha_bomba()
		"_mais5": _mais5()
		"_feira_noite": _feira_noite()
		"_chuva": _chuva()
		"_bilhete": _bilhete()
		"_vara": _vara()
		"_boia_sino": _boia_sino()
		"_minhocao": _minhocao()
		"_linha_aco": _linha_aco()
		"_boia_patinho": _boia_patinho()
		"_cantil": _cantil()
		"_lanterna": _lanterna()
		"_mochila": _mochila()
		"_cinto": _cinto()
		"_racao": _racao()
		"_dado_osso": _dado_osso()
		"_bolso_fundo": _bolso_fundo()
		"_cesto_maior": _cesto_maior()
		"_kit_partida": _kit_partida()
		"_trevo": _trevo()
		"_lupa": _lupa()
		"_frasco": _frasco()
		"_caixa": _caixa()
		"_coroa": _coroa()
		"_paleta": _paleta()
		"_misterio": _misterio()
		_: _caixa()
	ci.draw_set_transform_matrix(Transform2D.IDENTITY)


# Ficha do jogo (círculo com estrela), no mesmo traço do shell.
static func ticket(ci: CanvasItem, c: Vector2, r: float, col: Color) -> void :
	ci.draw_circle(c + Vector2(0, r * 0.08), r * 1.04, INK)
	ci.draw_circle(c, r, col)
	ci.draw_circle(c, r * 0.68, col.lightened(0.35))
	star(ci, c, r * 0.5, col.darkened(0.25))


static func star(ci: CanvasItem, c: Vector2, r: float, col: Color, outline: = Color(0, 0, 0, 0), ow: = 0.0) -> void :
	var pts: = PackedVector2Array()
	for i in 10:
		var a: = - PI / 2.0 + i * PI / 5.0
		pts.append(c + Vector2(cos(a), sin(a)) * (r if i % 2 == 0 else r * 0.45))
	ci.draw_colored_polygon(pts, col)
	if ow > 0.0:
		pts.append(pts[0])
		ci.draw_polyline(pts, outline, ow, true)


# Moeda da fazenda.
static func coin(ci: CanvasItem, c: Vector2, r: float) -> void :
	ci.draw_circle(c + Vector2(0, r * 0.1), r * 1.05, INK)
	ci.draw_circle(c, r, Color(1.0, 0.8, 0.2))
	ci.draw_arc(c, r * 0.7, 0, TAU, 18, Color(0.85, 0.6, 0.1), maxf(1.5, r * 0.14), true)


# Cadeado (item bloqueado).
static func lock(ci: CanvasItem, c: Vector2, r: float) -> void :
	ci.draw_arc(c + Vector2(0, - r * 0.35), r * 0.55, PI, TAU, 14, INK, r * 0.32, true)
	ci.draw_rect(Rect2(c + Vector2( - r, - r * 0.35), Vector2(r * 2.0, r * 1.5)), INK)
	ci.draw_rect(Rect2(c + Vector2( - r * 0.78, - r * 0.15), Vector2(r * 1.56, r * 1.1)), Color(0.92, 0.78, 0.36))
	ci.draw_circle(c + Vector2(0, r * 0.3), r * 0.2, INK)


# ---------------------------------------------------------------- ajudantes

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
	_ci.draw_colored_polygon(pts, col)
	if line > 0.0:
		pts.append(pts[0])
		_ci.draw_polyline(pts, INK, line, true)


static func _disc(c: Vector2, r: float, col: Color, line: = 2.5) -> void :
	_ci.draw_circle(c, r, col)
	if line > 0.0:
		_ci.draw_arc(c, r, 0.0, TAU, 24, INK, line, true)


static func _poly(pts: PackedVector2Array, col: Color, line: = 3.0) -> void :
	_ci.draw_colored_polygon(pts, col)
	if line > 0.0:
		var o: = pts.duplicate()
		o.append(pts[0])
		_ci.draw_polyline(o, INK, line, true)


static func _box(r: Rect2, col: Color, bw: = 3.0) -> void :
	_ci.draw_rect(r.grow(bw), INK)
	_ci.draw_rect(r, col)


static func _shadow(y: float, w: float) -> void :
	_ell(Vector2(0, y), w, w * 0.22, Color(0, 0, 0, 0.22))


static func _text(c: Vector2, s: String, size: int, col: Color, outline: = 0) -> void :
	var f: = L.font(800)
	var w: = f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var p: = Vector2(c.x - w * 0.5, c.y)
	if outline > 0:
		_ci.draw_string_outline(f, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, outline, INK)
	_ci.draw_string(f, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, col)


static func _sparkle(c: Vector2, r: float, ph: float) -> void :
	var k: = 0.5 + 0.5 * sin(_t * 4.0 + ph)
	if k < 0.15:
		return
	var rr: = r * k
	_ci.draw_line(c - Vector2(rr, 0), c + Vector2(rr, 0), Color(1, 1, 0.85, k), 3.0, true)
	_ci.draw_line(c - Vector2(0, rr), c + Vector2(0, rr), Color(1, 1, 0.85, k), 3.0, true)


static func _eye(c: Vector2, r: float, look: Vector2) -> void :
	_ci.draw_circle(c, r + 2.0, INK)
	_ci.draw_circle(c, r, WHITE)
	_ci.draw_circle(c + look * r * 0.35, r * 0.5, INK)
	_ci.draw_circle(c + look * r * 0.35 + Vector2( - r * 0.15, - r * 0.18), r * 0.15, WHITE)


# Tufos de grama correndo para trás: dá a sensação de que o herói anda.
static func _ground_run(y: float, speed: float) -> void :
	_tf()
	for k in 7:
		var x: = fposmod(k * 52.0 - _t * speed, 360.0) - 180.0
		var a: = 1.0 - absf(x) / 180.0
		var c: = Color(0.3, 0.55, 0.2, 0.55 * a)
		_ci.draw_line(Vector2(x, y), Vector2(x - 4, y - 10), c, 3.0, true)
		_ci.draw_line(Vector2(x + 5, y), Vector2(x + 7, y - 12), c, 3.0, true)
		_ci.draw_line(Vector2(x + 10, y), Vector2(x + 15, y - 8), c, 3.0, true)


# ---------------------------------------------------------------- sobrevivente

# Vaca-Tanque (mesmo desenho de sobrevivente.gd _cow), andando.
static func _vaca() -> void :
	var bob: = absf(sin(_t * 11.0)) * 3.0
	var step: = sin(_t * 14.0) * 4.0
	_ground_run(80.0, 70.0)
	_shadow(78.0, 70.0)
	var tilt: = sin(_t * 11.0) * 0.05
	_tf(Vector2(-6, 18 - bob * 2.4), tilt, Vector2(2.4, 2.4))
	for lx: float in [-14.0, -6.0, 8.0, 16.0]:
		var o: = step if int(lx) % 2 == 0 else - step
		_ci.draw_rect(Rect2(lx - 3.5 + o * 0.3, 6, 7, 16).grow(2.0), INK)
		_ci.draw_rect(Rect2(lx - 3.5 + o * 0.3, 6, 7, 16), Color(0.95, 0.93, 0.9))
		_ci.draw_rect(Rect2(lx - 3.5 + o * 0.3, 18, 7, 4), Color(0.3, 0.22, 0.2))
	var white: = Color(0.98, 0.97, 0.94)
	_ci.draw_line(Vector2(-22, -2), Vector2(-30, 8 + step * 0.5), INK, 3.0)
	_disc(Vector2(-30, 9 + step * 0.5), 3.5, INK, 0.0)
	_ell(Vector2(0, 0), 25.0, 15.0, white, 3.0)
	_ell(Vector2(-10, -3), 7.0, 5.0, INK)
	_ell(Vector2(6, 5), 6.0, 4.0, INK)
	_ell(Vector2(12, -6), 4.0, 3.0, INK)
	_ci.draw_arc(Vector2(0, 0), 15.0, PI + 0.4, TAU - 0.4, 12, Color(0.62, 0.66, 0.72), 6.0, true)
	var head: = Vector2(22, -14)
	_ci.draw_colored_polygon(PackedVector2Array([head + Vector2(-6, -8), head + Vector2(-12, -20), head + Vector2(-2, -11)]), Color(0.98, 0.9, 0.6))
	_ci.draw_colored_polygon(PackedVector2Array([head + Vector2(6, -8), head + Vector2(12, -20), head + Vector2(2, -11)]), Color(0.98, 0.9, 0.6))
	_ell(head + Vector2(-13, -6), 6.0, 3.5, white, 2.0)
	_disc(head, 13.0, white, 2.5)
	_ell(head + Vector2(5, 7), 10.0, 7.0, Color(0.98, 0.7, 0.72), 2.5)
	_ci.draw_circle(head + Vector2(2, 7), 1.8, INK)
	_ci.draw_circle(head + Vector2(8, 7), 1.8, INK)
	var blink: = fmod(_t, 3.2) < 0.12
	if blink:
		_ci.draw_line(head + Vector2(-6, -3), head + Vector2(0, -3), INK, 1.8)
		_ci.draw_line(head + Vector2(3, -4), head + Vector2(9, -4), INK, 1.8)
	else:
		_ci.draw_circle(head + Vector2(-3, -3), 2.6, INK)
		_ci.draw_circle(head + Vector2(6, -4), 2.6, INK)
		_ci.draw_circle(head + Vector2(-3.6, -3.8), 0.9, WHITE)
		_ci.draw_circle(head + Vector2(5.4, -4.8), 0.9, WHITE)
	_ci.draw_rect(Rect2(head + Vector2(-11, -16), Vector2(22, 7)).grow(2.0), INK)
	_ci.draw_rect(Rect2(head + Vector2(-11, -16), Vector2(22, 7)), Color(0.62, 0.66, 0.72))
	_ci.draw_line(head + Vector2(11, -13), head + Vector2(20, -15), INK, 3.0)
	_disc(Vector2(14, 6), 4.5, Color(1.0, 0.8, 0.2), 2.0)
	# a Abóbora Rolante (arma inicial) rolando atrás dela
	_tf(Vector2(-72, 62), _t * 5.0, Vector2(1, 1))
	var o2: = Color(0.96, 0.5, 0.1)
	_ell(Vector2.ZERO, 17, 15, o2, 2.5)
	_ci.draw_line(Vector2(0, -14), Vector2(0, 14), o2.darkened(0.25), 2.5)
	_ci.draw_line(Vector2(-14, 0), Vector2(14, 0), o2.darkened(0.25), 2.5)
	_ci.draw_rect(Rect2(-2, -21, 4, 7), Color(0.35, 0.55, 0.2))
	_tf()


# Pato-Ninja (sobrevivente.gd _duck), correndo com a faixa ao vento.
static func _pato() -> void :
	var bob: = absf(sin(_t * 13.0)) * 3.0
	var step: = sin(_t * 18.0) * 4.0
	_ground_run(80.0, 130.0)
	_shadow(78.0, 52.0)
	_tf(Vector2(-4, 22 - bob * 2.4), sin(_t * 11.0) * 0.09, Vector2(2.6, 2.6))
	var orange: = Color(1.0, 0.6, 0.12)
	_ci.draw_line(Vector2(-5, 10), Vector2(-6 + step, 20), INK, 4.0)
	_ci.draw_line(Vector2(5, 10), Vector2(6 - step, 20), INK, 4.0)
	_ell(Vector2(-6 + step, 21), 5.0, 2.5, orange, 1.5)
	_ell(Vector2(6 - step, 21), 5.0, 2.5, orange, 1.5)
	var yel: = Color(1.0, 0.88, 0.3)
	_ci.draw_line(Vector2(-18, -16), Vector2(8, 10), INK, 6.0)
	_ci.draw_line(Vector2(-17, -15), Vector2(7, 9), Color(0.85, 0.88, 0.92), 3.0)
	_ci.draw_line(Vector2(-13, -6), Vector2(-7, -12), Color(0.6, 0.2, 0.2), 4.0)
	_ell(Vector2(0, 2), 17.0, 13.0, yel, 2.5)
	var flap: = sin(_t * 16.0) * 4.0
	_ci.draw_colored_polygon(PackedVector2Array([Vector2(-14, 0), Vector2(-24, -6 + flap), Vector2(-16, 6)]), yel.darkened(0.08))
	_ci.draw_arc(Vector2(-2, 4), 8.0, 0.4, 2.6, 8, yel.darkened(0.2), 2.5)
	var head: = Vector2(6, -16)
	_disc(head, 12.0, yel, 2.5)
	_ell(head + Vector2(13, 3), 8.0, 4.0, orange, 2.0)
	_ci.draw_rect(Rect2(head + Vector2(-12, -6), Vector2(24, 8)), Color(0.15, 0.13, 0.2))
	_ci.draw_circle(head + Vector2(-2, -2), 2.6, WHITE)
	_ci.draw_circle(head + Vector2(6, -2), 2.6, WHITE)
	_ci.draw_circle(head + Vector2(-1.4, -2), 1.3, INK)
	_ci.draw_circle(head + Vector2(6.6, -2), 1.3, INK)
	_ci.draw_rect(Rect2(head + Vector2(-12, -11), Vector2(24, 4)), Color(0.88, 0.2, 0.2))
	var fly: = sin(_t * 12.0) * 4.0
	_ci.draw_polyline(PackedVector2Array([head + Vector2(-12, -9), head + Vector2(-22, -12 + fly), head + Vector2(-30, -8 - fly)]), Color(0.88, 0.2, 0.2), 3.0)
	_ci.draw_polyline(PackedVector2Array([head + Vector2(-12, -9), head + Vector2(-20, -4 - fly), head + Vector2(-28, -2 + fly)]), Color(0.88, 0.2, 0.2), 3.0)
	# linhas de velocidade
	_tf()
	for k in 3:
		var x: = -70.0 - fposmod(_t * 160.0 + k * 30.0, 60.0)
		_ci.draw_line(Vector2(x, -10 + k * 18), Vector2(x - 26, -10 + k * 18), Color(1, 1, 1, 0.6), 4.0, true)


static func _chapeu_couro() -> void :
	var bob: = sin(_t * 2.4) * 5.0
	_shadow(70.0, 60.0 - bob)
	_tf(Vector2(0, 10 + bob), sin(_t * 1.7) * 0.06)
	var leather: = Color(0.62, 0.38, 0.2)
	_ell(Vector2(0, 22), 88, 22, leather.darkened(0.1), 4.0)
	_ell(Vector2(0, 18), 80, 16, leather, 0.0)
	_poly(PackedVector2Array([Vector2(-46, 20), Vector2(-40, -30), Vector2(-14, -44), Vector2(0, -36), Vector2(14, -44), Vector2(40, -30), Vector2(46, 20)]), leather, 4.0)
	_ci.draw_line(Vector2(0, -36), Vector2(0, -6), leather.darkened(0.25), 4.0, true)
	_ci.draw_rect(Rect2(-45, 2, 90, 14), Color(0.86, 0.3, 0.26))
	_ci.draw_rect(Rect2(-45, 2, 90, 14), INK, false, 2.5)
	for k in 6:
		_ci.draw_line(Vector2(-36 + k * 14, -24), Vector2(-34 + k * 14, -18), leather.darkened(0.35), 2.0)
	_tf()
	# coração +25 subindo
	var ph: = fposmod(_t * 0.6, 1.0)
	var hc: = Vector2(62, -30 - ph * 40.0)
	var a: = 1.0 - ph
	_heart(hc, 16.0, Color(0.95, 0.25, 0.3, a))
	_text(hc + Vector2(0, 40), "+25", 24, Color(1, 1, 1, a), 6)


static func _heart(c: Vector2, r: float, col: Color) -> void :
	var pts: = PackedVector2Array()
	for k in 24:
		var a: = TAU * k / 24.0
		var x: = 16.0 * pow(sin(a), 3)
		var y: = - (13.0 * cos(a) - 5.0 * cos(2 * a) - 2.0 * cos(3 * a) - cos(4 * a))
		pts.append(c + Vector2(x, y) * r / 16.0)
	_ci.draw_colored_polygon(pts, col)
	pts.append(pts[0])
	_ci.draw_polyline(pts, Color(INK, col.a), 3.0, true)


static func _bolso_ima() -> void :
	_shadow(78.0, 62.0)
	# grãos de milho voando para o bolso
	for k in 8:
		var ph: = fposmod(_t * 0.55 + k / 8.0, 1.0)
		var ang: = k * TAU / 8.0 + 0.4
		var d: = 95.0 * (1.0 - ph) + 18.0
		var p: = Vector2(cos(ang), sin(ang) * 0.75) * d + Vector2(0, 6)
		if p.y > 62.0:
			continue
		_ell(p, 7, 9, Color(0.98, 0.84, 0.3, 0.3 + 0.7 * ph), 2.0)
	var denim: = Color(0.3, 0.45, 0.72)
	_poly(PackedVector2Array([Vector2(-50, -20), Vector2(50, -20), Vector2(44, 52), Vector2(0, 66), Vector2(-44, 52)]), denim, 4.0)
	_ci.draw_polyline(PackedVector2Array([Vector2(-42, -12), Vector2(42, -12), Vector2(37, 46), Vector2(0, 58), Vector2(-37, 46), Vector2(-42, -12)]), Color(1.0, 0.85, 0.5), 2.0, true)
	# ímã em ferradura saindo do bolso
	var pulse: = 1.0 + sin(_t * 8.0) * 0.04
	_tf(Vector2(0, -26), sin(_t * 3.0) * 0.08, Vector2(pulse, pulse))
	_ci.draw_arc(Vector2(0, -10), 26, PI, TAU, 18, INK, 22, true)
	_ci.draw_arc(Vector2(0, -10), 26, PI, TAU, 18, Color(0.88, 0.22, 0.2), 15, true)
	_box(Rect2(-33, -10, 14, 26), Color(0.88, 0.22, 0.2), 3.0)
	_box(Rect2(19, -10, 14, 26), Color(0.88, 0.22, 0.2), 3.0)
	_ci.draw_rect(Rect2(-33, 8, 14, 8), Color(0.85, 0.87, 0.92))
	_ci.draw_rect(Rect2(19, 8, 14, 8), Color(0.85, 0.87, 0.92))
	_tf()
	for k in 3:
		var r: = 40.0 + fposmod(_t * 50.0 + k * 22.0, 66.0)
		_ci.draw_arc(Vector2(0, -36), r, PI * 1.15, PI * 1.85, 16, Color(0.6, 0.85, 1.0, 0.7 * (1.0 - (r - 40.0) / 66.0)), 3.0, true)


static func _botinas() -> void :
	_shadow(74.0, 74.0)
	for k in 2:
		var ph: = _t * 9.0 + k * PI
		var lift: = maxf(0.0, sin(ph)) * 18.0
		var x: = -34.0 + k * 62.0 + cos(ph) * 6.0
		_tf(Vector2(x, 30 - lift), -maxf(0.0, sin(ph)) * 0.18)
		var brown: = Color(0.55, 0.32, 0.17)
		_poly(PackedVector2Array([Vector2(-16, -52), Vector2(12, -52), Vector2(14, 10), Vector2(42, 18), Vector2(44, 38), Vector2(-18, 38)]), brown, 4.0)
		_ci.draw_rect(Rect2(-18, 30, 62, 8), INK)
		_ci.draw_line(Vector2(-16, -40), Vector2(12, -40), brown.lightened(0.25), 4.0)
		for j in 3:
			_ci.draw_line(Vector2(-2, -30 + j * 12), Vector2(10, -26 + j * 12), Color(0.95, 0.9, 0.8), 2.5)
		_ell(Vector2(26, 20), 8, 4, Color(1, 1, 1, 0.35))
	_tf()
	for k in 3:
		var x: = -80.0 - fposmod(_t * 140.0 + k * 24.0, 50.0)
		_ci.draw_line(Vector2(x, 20 + k * 16), Vector2(x - 24, 20 + k * 16), Color(1, 1, 1, 0.6), 4.0, true)


# Bodoque de Milho (arma inicial do Espantalho), afiado: nível 2.
static func _bodoque() -> void :
	_shadow(80.0, 50.0)
	var pull: = 0.5 + 0.5 * sin(_t * 2.6)
	var wood: = Color(0.6, 0.4, 0.22)
	_tf(Vector2(-10, 0), -0.18)
	_ci.draw_line(Vector2(0, 76), Vector2(0, 10), INK, 18.0, true)
	_ci.draw_line(Vector2(0, 76), Vector2(0, 10), wood, 12.0, true)
	_ci.draw_polyline(PackedVector2Array([Vector2(-36, -54), Vector2(-30, -10), Vector2(0, 14), Vector2(30, -10), Vector2(36, -54)]), INK, 18.0, true)
	_ci.draw_polyline(PackedVector2Array([Vector2(-36, -54), Vector2(-30, -10), Vector2(0, 14), Vector2(30, -10), Vector2(36, -54)]), wood, 12.0, true)
	_ci.draw_rect(Rect2(-8, 40, 16, 18), Color(0.86, 0.3, 0.26))
	var pocket: = Vector2(0, -20 + pull * 46.0)
	_ci.draw_line(Vector2(-36, -50), pocket, Color(0.9, 0.35, 0.3), 4.0, true)
	_ci.draw_line(Vector2(36, -50), pocket, Color(0.9, 0.35, 0.3), 4.0, true)
	_ell(pocket, 11, 15, Color(0.98, 0.84, 0.3), 2.5)
	_tf()
	_tf(Vector2(56, -50), _t * 0.8)
	star(_ci, Vector2.ZERO, 26.0, Ui.GOLD, INK, 3.0)
	_tf()
	_text(Vector2(56, -42), "2", 22, WHITE, 6)
	_sparkle(Vector2(-58, -30), 10, 0.0)
	_sparkle(Vector2(40, 30), 8, 2.0)


# ---------------------------------------------------------------- combo

# Galinha-bomba (combo.gd _galinha) com o pavio aceso.
static func _galinha_bomba() -> void :
	var R: = 68.0
	var bob: = sin(_t * 5.0) * 4.0
	_tf(Vector2(0, -6))
	_ell(Vector2(0, R * 0.95), R * 0.8, R * 0.18, Color(0, 0, 0, 0.2))
	for sx: float in [-0.3, 0.3]:
		_ci.draw_line(Vector2(R * sx, R * 0.7), Vector2(R * sx, R * 0.98), Color(1.0, 0.6, 0.1), 6.0, true)
		_ci.draw_line(Vector2(R * sx, R * 0.98), Vector2(R * (sx + 0.15), R * 1.0), Color(1.0, 0.6, 0.1), 6.0, true)
	_ci.draw_circle(Vector2(0, R * 0.1 + bob), R * 0.82 + 5.0, INK)
	_ci.draw_circle(Vector2(0, R * 0.1 + bob), R * 0.82, Color(0.98, 0.97, 0.92))
	_ci.draw_arc(Vector2(0, R * 0.1 + bob), R * 0.6, 0.3, PI - 0.3, 14, Color(0.25, 0.25, 0.3), 12.0, true)
	_ell(Vector2( - R * 0.45, R * 0.25 + bob), R * 0.32, R * 0.22, Color(0.92, 0.9, 0.84))
	_ci.draw_arc(Vector2( - R * 0.45, R * 0.25 + bob), R * 0.28, 0.2, 2.6, 10, INK, 3.5, true)
	for k in 3:
		_ci.draw_circle(Vector2( - R * 0.18 + k * R * 0.18, - R * 0.68 + bob), R * 0.15 + 3.0, INK)
	for k in 3:
		_ci.draw_circle(Vector2( - R * 0.18 + k * R * 0.18, - R * 0.68 + bob), R * 0.15, Color(0.92, 0.2, 0.18))
	_poly(PackedVector2Array([Vector2(R * 0.5, - R * 0.1 + bob), Vector2(R * 0.95, R * 0.02 + bob), Vector2(R * 0.5, R * 0.16 + bob)]), Color(1.0, 0.65, 0.1), 3.5)
	_ell(Vector2(R * 0.55, R * 0.28 + bob), R * 0.09, R * 0.15, Color(0.92, 0.2, 0.18))
	_eye(Vector2(R * 0.12, - R * 0.25 + bob), R * 0.22, Vector2(sin(_t * 2.6), cos(_t * 2.1)) * 0.8)
	_eye(Vector2(R * 0.42, - R * 0.3 + bob), R * 0.18, Vector2(sin(_t * 2.6 + 4.1), cos(_t * 2.1 + 1.0)) * 0.8)
	var top: = Vector2(R * 0.18, - R * 0.82 + bob)
	_ci.draw_polyline(PackedVector2Array([top, top + Vector2(R * 0.15, - R * 0.2), top + Vector2(R * 0.05, - R * 0.38)]), Color(0.4, 0.3, 0.2), 5.0, true)
	var sp: = top + Vector2(R * 0.05, - R * 0.42)
	var fl: = 1.0 + 0.3 * sin(_t * 20.0)
	_ci.draw_circle(sp, 11.0 * fl, Color(1.0, 0.55, 0.1, 0.8))
	_ci.draw_circle(sp, 6.0 * fl, Color(1.0, 0.95, 0.5))
	for k in 5:
		var ph: = fposmod(_t * 1.8 + k * 0.2, 1.0)
		var a: = -PI * 0.5 + (k - 2) * 0.55
		var q: = sp + Vector2(cos(a), sin(a)) * (8.0 + ph * 30.0)
		_ci.draw_circle(q, 3.0 * (1.0 - ph), Color(1.0, 0.85, 0.3, 1.0 - ph))
	_tf()


static func _mais5() -> void :
	_shadow(76.0, 64.0)
	var sq: = 1.0 + sin(_t * 4.0) * 0.05
	_tf(Vector2(0, 0), sin(_t * 1.6) * 0.06, Vector2(sq, 2.0 - sq))
	_poly(PackedVector2Array([Vector2(-70, -56), Vector2(70, -56), Vector2(76, 50), Vector2(-76, 50)]), Color(0.72, 0.5, 0.28), 5.0)
	for k in 3:
		_ci.draw_line(Vector2(-70, -24 + k * 28), Vector2(72, -24 + k * 28), Color(0.6, 0.4, 0.22), 3.0)
	_tf(Vector2(0, 0), sin(_t * 1.6) * 0.06, Vector2(sq, 2.0 - sq))
	_text(Vector2(0, 30), "+5", 84, WHITE, 14)
	_tf()
	# setinhas de "jogada" girando em volta
	for k in 4:
		var a: = _t * 1.5 + k * TAU / 4.0
		var p: = Vector2(cos(a) * 92.0, sin(a) * 66.0)
		var d: = Vector2( - sin(a), cos(a)).normalized()
		_poly(PackedVector2Array([p + d * 12.0, p - d * 6.0 + d.orthogonal() * 8.0, p - d * 6.0 - d.orthogonal() * 8.0]), Color(0.92, 0.3, 0.45), 2.5)


static func _feira_noite() -> void :
	_tf()
	var sky: = Rect2(-90, -90, 180, 180)
	_box(sky, Color(0.1, 0.12, 0.3), 5.0)
	for k in 9:
		var p: = Vector2(-74 + fmod(k * 47.0, 150.0), -80 + fmod(k * 29.0, 50.0))
		var tw: = 0.5 + 0.5 * sin(_t * 3.0 + k)
		_ci.draw_circle(p, 1.5 + tw * 2.0, Color(1, 1, 0.8, 0.5 + tw * 0.5))
	_disc(Vector2(56, -58), 16, Color(1.0, 0.95, 0.75), 0.0)
	_disc(Vector2(62, -63), 14, Color(0.1, 0.12, 0.3), 0.0)
	# tabuleiro de grama azulada 3 x 3
	var cols: = [Color(0.93, 0.22, 0.17), Color(1.0, 0.6, 0.12), Color(0.5, 0.8, 0.27), Color(1.0, 0.84, 0.2), Color(0.58, 0.3, 0.78)]
	for i in 3:
		for j in 3:
			var r: = Rect2(-66 + i * 44, -14 + j * 34, 42, 32)
			_ci.draw_rect(r, Color(0.2, 0.36, 0.42) if (i + j) % 2 == 0 else Color(0.24, 0.42, 0.48))
			_disc(r.get_center(), 11, cols[(i * 3 + j) % cols.size()], 2.5)
	_ci.draw_rect(Rect2(-66, -14, 132, 102), INK, false, 3.0)
	# varal de lanternas balançando
	var pts: = PackedVector2Array()
	for k in 9:
		var x: = -90.0 + k * 22.5
		pts.append(Vector2(x, -40 + sin(k / 8.0 * PI) * 14.0))
	_ci.draw_polyline(pts, INK, 2.5, true)
	var lc: = [Color(0.98, 0.35, 0.3), Color(0.98, 0.74, 0.12), Color(0.35, 0.62, 0.95)]
	for k in range(1, 8, 2):
		var hp: = pts[k]
		var sw: = sin(_t * 2.2 + k) * 0.25
		var lp: = hp + Vector2(sin(sw) * 14.0, cos(sw) * 14.0)
		_ci.draw_line(hp, lp, INK, 2.0)
		_ci.draw_circle(lp + Vector2(0, 6), 16.0, Color(lc[k % 3], 0.25))
		_ell(lp + Vector2(0, 6), 8, 10, lc[k % 3], 2.0)


static func _chuva() -> void :
	_shadow(80.0, 60.0)
	# plantinha embaixo crescendo com a água
	var grow: = 0.8 + 0.2 * sin(_t * 1.5)
	_ci.draw_line(Vector2(0, 78), Vector2(0, 78 - 40 * grow), Color(0.25, 0.45, 0.12), 6.0, true)
	_ell(Vector2(-14, 78 - 32 * grow), 14, 7, Color(0.35, 0.68, 0.22), 2.5)
	_ell(Vector2(14, 78 - 40 * grow), 14, 7, Color(0.35, 0.68, 0.22), 2.5)
	_disc(Vector2(0, 78 - 46 * grow), 12, Color(0.93, 0.22, 0.17), 2.5)
	_ell(Vector2(0, 80), 46, 8, Color(0.45, 0.3, 0.18), 2.5)
	for k in 14:
		var x: = -60.0 + fmod(k * 37.0, 120.0)
		var y: = -30.0 + fposmod(_t * 140.0 + k * 23.0, 90.0)
		_ci.draw_line(Vector2(x, y), Vector2(x - 3, y + 12), Color(0.45, 0.7, 1.0, 0.9), 4.0, true)
	var cloud: = Color(0.85, 0.88, 0.95)
	var dx: = sin(_t * 1.2) * 6.0
	for c: Vector3 in [Vector3(-40, -50, 28), Vector3(0, -62, 36), Vector3(40, -50, 28), Vector3(-15, -38, 26), Vector3(20, -38, 26)]:
		_ci.draw_circle(Vector2(c.x + dx, c.y), c.z + 4.0, INK)
	for c: Vector3 in [Vector3(-40, -50, 28), Vector3(0, -62, 36), Vector3(40, -50, 28), Vector3(-15, -38, 26), Vector3(20, -38, 26)]:
		_ci.draw_circle(Vector2(c.x + dx, c.y), c.z, cloud)
	_ci.draw_circle(Vector2(-10 + dx, -52), 3.0, INK)
	_ci.draw_circle(Vector2(12 + dx, -52), 3.0, INK)
	_ci.draw_arc(Vector2(1 + dx, -44), 6, 0.3, PI - 0.3, 8, INK, 2.5, true)


static func _bilhete() -> void :
	_shadow(70.0, 66.0)
	_tf(Vector2(0, sin(_t * 2.0) * 6.0), -0.12 + sin(_t * 1.4) * 0.1)
	var g: = Color(1.0, 0.82, 0.25)
	var pts: = PackedVector2Array([Vector2(-86, -46), Vector2(86, -46), Vector2(86, -14), Vector2(74, 0), Vector2(86, 14), Vector2(86, 46), Vector2(-86, 46), Vector2(-86, 14), Vector2(-74, 0), Vector2(-86, -14)])
	_poly(pts, g, 5.0)
	_ci.draw_rect(Rect2(-64, -34, 128, 68), g.lightened(0.25))
	_ci.draw_rect(Rect2(-64, -34, 128, 68), Color(0.85, 0.55, 0.1), false, 3.0)
	star(_ci, Vector2(-38, 0), 22, Color(0.92, 0.3, 0.45), INK, 3.0)
	_text(Vector2(18, 8), "SORTE", 26, Color(0.92, 0.3, 0.45), 0)
	# brilho passando
	var sx: = fposmod(_t * 90.0, 260.0) - 130.0
	_ci.draw_colored_polygon(PackedVector2Array([Vector2(sx, -46), Vector2(sx + 18, -46), Vector2(sx - 6, 46), Vector2(sx - 24, 46)]), Color(1, 1, 1, 0.35))
	_tf()
	# fita da feira
	var w: = sin(_t * 3.0) * 6.0
	_ci.draw_polyline(PackedVector2Array([Vector2(70, 30), Vector2(84, 62 + w), Vector2(76, 86 - w)]), Color(0.92, 0.3, 0.45), 8.0, true)
	_ci.draw_polyline(PackedVector2Array([Vector2(70, 30), Vector2(58, 64 - w), Vector2(64, 88 + w)]), Color(0.92, 0.3, 0.45), 8.0, true)


# ---------------------------------------------------------------- pesca

static func _water(y: float) -> void :
	# lago oval com a superfície ondulando
	var pond: = _ellp(Vector2(0, y + 26), 96, 34, 32)
	var wave: = PackedVector2Array()
	for k in 21:
		var x: = -110.0 + k * 11.0
		wave.append(Vector2(x, y + sin(x * 0.06 + _t * 2.4) * 3.0))
	wave.append(Vector2(110, 120))
	wave.append(Vector2(-110, 120))
	for part: PackedVector2Array in Geometry2D.intersect_polygons(pond, wave):
		if part.size() >= 3:
			_ci.draw_colored_polygon(part, Color(0.3, 0.62, 0.88, 0.85))
	pond.append(pond[0])
	_ci.draw_polyline(pond, Color(0.2, 0.45, 0.7), 3.0, true)
	for k in 3:
		var r: = 18.0 + fposmod(_t * 26.0 + k * 22.0, 60.0)
		var a: = 0.7 * (1.0 - r / 78.0)
		_ci.draw_arc(Vector2(0, y + 6), r, PI * 0.12, PI * 0.88, 16, Color(1, 1, 1, a), 2.5, true)


# Vara Reforçada (pesca.gd _fishing com rod = true).
static func _vara() -> void :
	var bend: = sin(_t * 2.2) * 10.0
	var base: = Vector2(-80, 80)
	var tip: = Vector2(62, -78 + bend)
	var rc: = Color(0.55, 0.75, 0.3)
	var mid: = base.lerp(tip, 0.5) + Vector2(bend * 0.6, -bend * 0.4)
	var pts: = PackedVector2Array()
	for i in 11:
		var s: = i / 10.0
		pts.append(base.lerp(mid, s).lerp(mid.lerp(tip, s), s))
	_ci.draw_polyline(pts, INK, 12.0, true)
	_ci.draw_polyline(pts, rc, 7.0, true)
	for k in 3:
		var q: = pts[3 + k * 2]
		_ci.draw_line(q - Vector2(7, 2), q + Vector2(7, 2), INK, 6.0)
	var reel: = pts[2]
	_disc(reel, 15, Color(0.6, 0.62, 0.68), 3.0)
	_ci.draw_line(reel, reel + Vector2(18, 5).rotated(_t * 4.0), INK, 3.5, true)
	var hang: = tip + Vector2(sin(_t * 2.0) * 6.0, 92)
	_ci.draw_line(tip, hang, Color(1, 1, 1, 0.95), 2.0, true)
	_bobber(hang, 1.2, Ui.RED, false)
	_text(Vector2(-30, -60), "+25%", 26, Color(0.55, 0.85, 0.35), 6)


static func _bobber(c: Vector2, s: float, col: Color, bell: bool) -> void :
	var r: = 12.0 * s
	var lw: = maxf(1.0, s)
	_ci.draw_line(c + Vector2(0, - r * 0.8), c + Vector2(0, - r * 1.9), INK, 4.0 * lw, true)
	_ci.draw_line(c + Vector2(0, - r * 0.8), c + Vector2(0, - r * 1.9), WHITE, 2.0 * lw, true)
	_disc(c + Vector2(0, - r * 1.95), r * 0.28, Color(1.0, 0.85, 0.2) if not bell else Ui.GOLD.lightened(0.3), 1.5 * lw)
	_ci.draw_circle(c, r, WHITE)
	var half: = PackedVector2Array()
	for i in 13:
		var a: = PI * i / 12.0
		half.append(c + Vector2(cos(a), sin(a)) * r)
	_ci.draw_colored_polygon(half, col)
	_ci.draw_arc(c, r, 0, TAU, 32, INK, 2.5 * lw, true)
	_ci.draw_circle(c + Vector2( - r * 0.35, - r * 0.4), r * 0.22, Color(1, 1, 1, 0.9))


static func _boia_sino() -> void :
	var bob: = sin(_t * 2.0) * 4.0
	var c: = Vector2(0, 14 + bob)
	_bobber(c, 3.6, Ui.RED, true)
	_water(44.0)
	# sininho balançando em cima da antena
	var bc: = c + Vector2(0, -98)
	var sw: = sin(_t * 9.0) * 0.4 * maxf(0.0, sin(_t * 1.3))
	_tf(bc, sw)
	_poly(PackedVector2Array([Vector2(-14, -12), Vector2(14, -12), Vector2(22, 14), Vector2(-22, 14)]), Ui.GOLD, 3.0)
	_disc(Vector2(0, 18), 5, Ui.GOLD.darkened(0.3), 2.0)
	_tf()
	var ph: = fposmod(_t * 0.65, 1.0)
	if ph > 0.55:
		var k: = (ph - 0.55) / 0.45
		_ci.draw_arc(bc, 26 + k * 26, 0, TAU, 24, Color(1.0, 0.85, 0.2, 1.0 - k), 4.0, true)
		_text(bc + Vector2(58, -10), "plim!", 26, Color(1.0, 0.85, 0.3, 1.0 - k * 0.6), 6)


static func _minhocao() -> void :
	_shadow(70.0, 76.0)
	var pts: = PackedVector2Array()
	for i in 17:
		var s: = i / 16.0
		var x: = -80.0 + s * 160.0
		pts.append(Vector2(x, 20 + sin(s * 7.0 - _t * 5.0) * 16.0 * (0.4 + s * 0.6)))
	_ci.draw_polyline(pts, INK, 34.0, true)
	_ci.draw_polyline(pts, Color(0.95, 0.55, 0.62), 26.0, true)
	for i in range(2, 15, 2):
		var p: = pts[i]
		_ci.draw_line(p + Vector2(0, -11), p + Vector2(0, 11), Color(0.85, 0.42, 0.5), 3.0, true)
	var head: = pts[16]
	_disc(head, 18, Color(0.95, 0.55, 0.62), 3.5)
	_eye(head + Vector2(-2, -6), 5.0, Vector2(1, 0))
	_eye(head + Vector2(9, -5), 4.5, Vector2(1, 0))
	_ci.draw_arc(head + Vector2(4, 4), 6, 0.2, PI - 0.2, 8, INK, 2.5, true)
	# coroinha de "premium"
	var cr: = head + Vector2(2, -26)
	_poly(PackedVector2Array([cr + Vector2(-14, 8), cr + Vector2(-14, -6), cr + Vector2(-7, 2), cr + Vector2(0, -10), cr + Vector2(7, 2), cr + Vector2(14, -6), cr + Vector2(14, 8)]), Ui.GOLD, 2.5)
	_sparkle(cr + Vector2(24, -10), 9, 0.0)
	_sparkle(Vector2(-70, -20), 8, 1.7)


static func _linha_aco() -> void :
	_shadow(78.0, 62.0)
	_tf(Vector2(-14, 0))
	var wood: = Color(0.72, 0.5, 0.28)
	_ell(Vector2(0, -50), 56, 16, wood, 4.0)
	_box(Rect2(-40, -50, 80, 100), Color(0.62, 0.65, 0.72), 0.0)
	for k in 11:
		var y: = -46.0 + k * 9.0
		_ci.draw_line(Vector2(-40, y), Vector2(40, y + 4), Color(0.78, 0.8, 0.86), 3.0)
	_ci.draw_line(Vector2(-40, -50), Vector2(-40, 50), INK, 3.0)
	_ci.draw_line(Vector2(40, -50), Vector2(40, 50), INK, 3.0)
	var shine: = fposmod(_t * 60.0, 140.0) - 50.0
	if shine < 50.0:
		_ci.draw_rect(Rect2(-40, shine - 6, 80, 10), Color(1, 1, 1, 0.45))
	_ell(Vector2(0, 50), 56, 16, wood, 4.0)
	_ell(Vector2(0, 50), 14, 5, wood.darkened(0.35), 0.0)
	_tf()
	var pts: = PackedVector2Array()
	for i in 12:
		var s: = i / 11.0
		pts.append(Vector2(26 + s * 70.0, 10 - s * 70.0 + sin(s * 6.0 + _t * 3.0) * 6.0 * s))
	_ci.draw_polyline(pts, INK, 5.0, true)
	_ci.draw_polyline(pts, Color(0.85, 0.88, 0.95), 2.5, true)
	_sparkle(pts[11], 10, 0.0)


# Boia de Patinho (pesca.gd _bobber com duck = true).
static func _boia_patinho() -> void :
	var bob: = sin(_t * 2.2) * 5.0
	var tilt: = sin(_t * 1.6) * 0.12
	_tf(Vector2(-6, 4 + bob), tilt)
	var r: = 50.0
	var c: = Vector2.ZERO
	var yel: = Color(1.0, 0.86, 0.2)
	_poly(_ellp(c + Vector2(0, r * 0.2), r * 1.25, r * 0.85, 32), yel, 4.0)
	_poly(_ellp(c + Vector2(r * 0.55, - r * 0.75), r * 0.62, r * 0.6, 28), yel, 4.0)
	_poly(PackedVector2Array([c + Vector2(r * 1.05, - r * 0.8), c + Vector2(r * 1.6, - r * 0.62), c + Vector2(r * 1.05, - r * 0.5)]), Color(1.0, 0.5, 0.15), 3.5)
	_ci.draw_circle(c + Vector2(r * 0.7, - r * 0.9), r * 0.14, INK)
	_ci.draw_circle(c + Vector2(r * 0.66, - r * 0.95), r * 0.05, WHITE)
	_ci.draw_arc(c + Vector2( - r * 0.3, r * 0.1), r * 0.5, PI * 0.1, PI * 0.8, 12, Color(0.85, 0.6, 0.1), 4.0, true)
	_tf()
	_water(36.0)


# ---------------------------------------------------------------- expedição

# arte IA (fase 7): estes itens viram sprite quando o PNG existe
const EXP_LOJA = preload("res://scripts/minigames/expedicao_loja.gd")


static func _cantil() -> void :
	_shadow(80.0, 56.0)
	if EXP_LOJA.shop_sprite(_ci, "cantil", _t):
		return
	var r: = 70.0
	var c: = Vector2(0, 4 + sin(_t * 2.0) * 4.0)
	_disc(c + Vector2(0, r * 0.15), r * 0.75, Color(0.85, 0.92, 1.0), 4.0)
	# leite balançando dentro
	var sl: = sin(_t * 3.0) * 8.0
	var lv: = c + Vector2(0, r * 0.2)
	_liquid(_ellp(c + Vector2(0, r * 0.15), r * 0.66, r * 0.66, 28), lv.y, sl, Color(1, 1, 0.97))
	_ci.draw_arc(c + Vector2(0, r * 0.15), r * 0.5, 0.3, PI - 0.3, 12, Color(0.3, 0.55, 0.9), 6.0, true)
	_box(Rect2(c + Vector2( - r * 0.2, - r * 0.95), Vector2(r * 0.4, r * 0.35)), Color(0.55, 0.35, 0.2), 3.0)
	_ci.draw_arc(c + Vector2(0, - r * 0.4), r * 0.95, PI * 1.15, PI * 1.85, 16, Color(0.55, 0.35, 0.2), 6.0, true)
	_ell(c + Vector2( - r * 0.3, - r * 0.2), r * 0.16, r * 0.08, Color(1, 1, 1, 0.6))
	_heart(c + Vector2(r * 0.9, - r * 0.6 - fposmod(_t * 20.0, 30.0)), 12.0, Color(0.95, 0.3, 0.35, 1.0 - fposmod(_t * 20.0, 30.0) / 30.0))


static func _lanterna() -> void :
	_shadow(82.0, 50.0)
	if EXP_LOJA.shop_sprite(_ci, "lanterna", _t):
		return
	var r: = 72.0
	var sw: = sin(_t * 1.8) * 0.12
	_tf(Vector2(0, -40), sw)
	_ci.draw_line(Vector2(0, -54), Vector2(0, -34), INK, 4.0)
	var c: = Vector2(0, 40)
	var fl: = 2.0 * sin(_t * 6.0)
	_ci.draw_circle(c, r * 0.9 + fl * 2.0, Color(1.0, 0.85, 0.3, 0.18))
	_box(Rect2(c + Vector2( - r * 0.45, - r * 0.55), Vector2(r * 0.9, r * 1.1)), Color(1.0, 0.95, 0.6), 4.0)
	_ci.draw_circle(c, r * 0.3 + fl, Color(1.0, 0.75, 0.1))
	_ci.draw_circle(c, r * 0.15, Color(1.0, 0.97, 0.7))
	_ci.draw_arc(c + Vector2(0, - r * 0.6), r * 0.3, PI, TAU, 12, INK, 4.0, true)
	_box(Rect2(c + Vector2( - r * 0.52, - r * 0.62), Vector2(r * 1.04, r * 0.1)), Color(0.4, 0.3, 0.2), 2.0)
	_box(Rect2(c + Vector2( - r * 0.52, r * 0.52), Vector2(r * 1.04, r * 0.1)), Color(0.4, 0.3, 0.2), 2.0)
	_tf()
	for k in 5:
		var a: = _t * (1.2 + k * 0.2) + k * 1.3
		var p: = Vector2(cos(a) * (60 + k * 6), sin(a * 1.3) * 50 - 4)
		var b: = 0.5 + 0.5 * sin(_t * 8.0 + k)
		_ci.draw_circle(p, 6.0, Color(0.85, 1.0, 0.4, 0.25 * b))
		_ci.draw_circle(p, 2.5, Color(0.9, 1.0, 0.5, 0.5 + 0.5 * b))


static func _mochila() -> void :
	_shadow(80.0, 62.0)
	if EXP_LOJA.shop_sprite(_ci, "mochila", _t):
		return
	var sq: = 1.0 + sin(_t * 3.0) * 0.03
	_tf(Vector2(0, 6), 0.0, Vector2(sq, 2.0 - sq))
	var br: = Color(0.6, 0.42, 0.24)
	_ci.draw_arc(Vector2(0, -50), 26, PI, TAU, 14, INK, 10, true)
	_ci.draw_arc(Vector2(0, -50), 26, PI, TAU, 14, br.darkened(0.2), 6, true)
	_poly(PackedVector2Array([Vector2(-56, -40), Vector2(56, -40), Vector2(62, 66), Vector2(-62, 66)]), br, 4.0)
	_poly(PackedVector2Array([Vector2(-58, -44), Vector2(58, -44), Vector2(52, 4), Vector2(-52, 4)]), br.darkened(0.15), 4.0)
	_box(Rect2(-8, -6, 16, 14), Ui.GOLD, 2.5)
	_poly(PackedVector2Array([Vector2(-36, 22), Vector2(36, 22), Vector2(32, 58), Vector2(-32, 58)]), br.lightened(0.12), 3.0)
	_ci.draw_line(Vector2(-60, 30), Vector2(-74, 50), INK, 5.0)
	_tf()
	# espaço extra de relíquia brilhando
	var b: = 0.5 + 0.5 * sin(_t * 3.0)
	_ci.draw_circle(Vector2(66, -58), 24 + b * 4.0, Color(1.0, 0.9, 0.4, 0.3))
	_disc(Vector2(66, -58), 20, Color(1.0, 0.95, 0.7), 3.0)
	_text(Vector2(66, -48), "+1", 26, Color(0.85, 0.55, 0.1), 0)


static func _cinto() -> void :
	_shadow(80.0, 80.0)
	if EXP_LOJA.shop_sprite(_ci, "cinto", _t):
		return
	var leather: = Color(0.48, 0.3, 0.16)
	var pts: = PackedVector2Array()
	for k in 17:
		var x: = -96.0 + k * 12.0
		pts.append(Vector2(x, 6 + sin(x * 0.03) * 10.0))
	_ci.draw_polyline(pts, INK, 28.0, true)
	_ci.draw_polyline(pts, leather, 20.0, true)
	for k in 5:
		_ci.draw_circle(pts[1 + k * 3] + Vector2(0, 0), 2.5, leather.lightened(0.4))
	var cols: = [Color(0.85, 0.92, 1.0), Color(1.0, 0.92, 0.4), Color(0.55, 0.85, 0.4)]
	for k in 3:
		var pc: = pts[3 + k * 5] + Vector2(0, 26)
		var lit: = k == int(fposmod(_t * 1.2, 3.0))
		if lit:
			_ci.draw_circle(pc, 30, Color(1.0, 0.9, 0.4, 0.3))
		_poly(PackedVector2Array([pc + Vector2(-20, -20), pc + Vector2(20, -20), pc + Vector2(18, 20), pc + Vector2(-18, 20)]), leather.lightened(0.15), 3.0)
		_disc(pc + Vector2(0, -2), 10, cols[k], 2.5)
	_box(Rect2(-18, -10, 36, 32), Ui.GOLD, 3.0)
	_ci.draw_rect(Rect2(-8, -2, 16, 16), leather)


static func _racao() -> void :
	_shadow(80.0, 64.0)
	if EXP_LOJA.shop_sprite(_ci, "racao", _t):
		return
	var burlap: = Color(0.82, 0.68, 0.45)
	var sq: = 1.0 + sin(_t * 2.6) * 0.03
	_tf(Vector2(0, 8), 0.0, Vector2(sq, 2.0 - sq))
	_poly(PackedVector2Array([Vector2(-44, -54), Vector2(44, -54), Vector2(60, 30), Vector2(50, 70), Vector2(-50, 70), Vector2(-60, 30)]), burlap, 4.0)
	_ci.draw_line(Vector2(-46, -40), Vector2(46, -40), Color(0.7, 0.3, 0.2), 6.0)
	_poly(PackedVector2Array([Vector2(-30, -54), Vector2(-40, -74), Vector2(-14, -62), Vector2(0, -78), Vector2(14, -62), Vector2(40, -74), Vector2(30, -54)]), burlap.darkened(0.1), 3.0)
	_heart(Vector2(0, 12), 26.0, Color(0.92, 0.3, 0.35))
	_tf()
	_text(Vector2(0, 104), "+25%", 26, WHITE, 6)
	for k in 6:
		var ph: = fposmod(_t * 0.8 + k / 6.0, 1.0)
		var p: = Vector2(54 + k * 4.0, 40) + Vector2(ph * 30.0, ph * ph * 40.0)
		_ell(p, 5, 4, Color(0.98, 0.84, 0.3, 1.0 - ph), 1.5)


static func _dado_osso() -> void :
	_shadow(80.0, 56.0)
	if EXP_LOJA.shop_sprite(_ci, "dado", _t):
		return
	var hop: = absf(sin(_t * 2.4)) * 30.0
	var face: = int(_t * 2.4 / PI) % 6 + 1
	_tf(Vector2(0, 14 - hop), sin(_t * 2.4) * 0.35)
	var bone: = Color(0.96, 0.93, 0.84)
	_poly(PackedVector2Array([Vector2(-50, -50), Vector2(50, -50), Vector2(50, 50), Vector2(-50, 50)]), bone, 5.0)
	for p: Vector2 in [Vector2(-50, -50), Vector2(50, -50), Vector2(50, 50), Vector2(-50, 50)]:
		_disc(p, 12, bone, 3.0)
	_ci.draw_rect(Rect2(-46, -46, 92, 92), bone)
	var pips: Array = {1: [Vector2.ZERO], 2: [Vector2(-22, -22), Vector2(22, 22)], 3: [Vector2(-22, -22), Vector2.ZERO, Vector2(22, 22)],
		4: [Vector2(-22, -22), Vector2(22, -22), Vector2(-22, 22), Vector2(22, 22)],
		5: [Vector2(-22, -22), Vector2(22, -22), Vector2.ZERO, Vector2(-22, 22), Vector2(22, 22)],
		6: [Vector2(-22, -24), Vector2(22, -24), Vector2(-22, 0), Vector2(22, 0), Vector2(-22, 24), Vector2(22, 24)]}[face]
	for p: Vector2 in pips:
		_ci.draw_circle(p, 9.0, Color(0.35, 0.22, 0.15))
	_tf()


# ---------------------------------------------------------------- genéricos

# Sprite pixel art (art/ia/geral/loja_*.png) no lugar do desenho em código.
# Cabe num quadro de ~170 x 170 com um leve balanço; false = sem sprite.
static func _ia(nome: String, hop: = 0.0) -> bool:
	var t: Texture2D = SPR.tex("geral", "loja_" + nome)
	if t == null:
		return false
	if _ci.texture_filter != CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS:
		_ci.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_shadow(80.0, 62.0)
	_tf(Vector2(0, - hop), sin(_t * 1.8) * 0.04)
	SPR.draw_fit(_ci, t, Rect2(-85, -88, 170, 170))
	_tf()
	return true


static func _frasco() -> void :
	if _ia("frasco", absf(sin(_t * 2.0)) * 4.0):
		return
	_shadow(80.0, 50.0)
	var liq: = _game_color()
	_tf(Vector2(0, 6), sin(_t * 1.8) * 0.06)
	var body: = _ellp(Vector2(0, 30), 52, 48, 28)
	_ci.draw_colored_polygon(body, Color(0.85, 0.95, 1.0, 0.6))
	_liquid(_ellp(Vector2(0, 30), 46, 42, 28), 20.0 + sin(_t * 2.5) * 4.0, sin(_t * 3.0) * 5.0, liq)
	body.append(body[0])
	_ci.draw_polyline(body, INK, 4.0, true)
	_box(Rect2(-16, -50, 32, 36), Color(0.85, 0.95, 1.0, 0.7), 3.0)
	_box(Rect2(-20, -66, 40, 18), Color(0.6, 0.42, 0.24), 3.0)
	_ell(Vector2(-22, 12), 8, 14, Color(1, 1, 1, 0.5))
	_tf()
	for k in 4:
		var ph: = fposmod(_t * 0.7 + k * 0.25, 1.0)
		_disc(Vector2(-20 + k * 13, 60 - ph * 50.0), 3.0 + k, Color(1, 1, 1, 0.7 * (1.0 - ph)), 0.0)


static func _caixa() -> void :
	if _ia("caixa", absf(sin(_t * 2.0)) * 4.0):
		return
	_shadow(80.0, 70.0)
	var wood: = Color(0.72, 0.5, 0.28)
	var hop: = maxf(0.0, sin(_t * 3.0)) * 6.0
	_box(Rect2(-64, -40, 128, 112), wood, 4.0)
	for k in 3:
		_ci.draw_line(Vector2(-64, -6 + k * 30), Vector2(64, -6 + k * 30), wood.darkened(0.25), 3.0)
	_ci.draw_line(Vector2(-64, -40), Vector2(64, 72), wood.darkened(0.3), 6.0)
	_tf(Vector2(0, - hop), sin(_t * 3.0) * 0.04)
	_box(Rect2(-70, -62, 140, 24), wood.lightened(0.1), 4.0)
	_tf()
	_tf(Vector2(0, -30 - hop * 2.0), _t * 0.8)
	_gear(Vector2.ZERO, 22, Color(0.7, 0.74, 0.8))
	_tf()


static func _gear(c: Vector2, r: float, col: Color) -> void :
	var pts: = PackedVector2Array()
	for k in 32:
		var a: = TAU * k / 32.0
		pts.append(c + Vector2(cos(a), sin(a)) * (r if int(k / 2.0) % 2 == 0 else r * 0.75))
	_poly(pts, col, 3.0)
	_disc(c, r * 0.3, col.darkened(0.3), 2.5)


static func _coroa() -> void :
	if _ia("coroa", absf(sin(_t * 2.0)) * 4.0):
		return
	_shadow(78.0, 60.0)
	_tf(Vector2(0, 4 + sin(_t * 2.0) * 5.0), sin(_t * 1.3) * 0.05)
	var s: = 64.0
	var pts: = PackedVector2Array([Vector2( - s, s * 0.5), Vector2( - s, - s * 0.4), Vector2( - s * 0.5, s * 0.05),
		Vector2(0, - s * 0.6), Vector2(s * 0.5, s * 0.05), Vector2(s, - s * 0.4), Vector2(s, s * 0.5)])
	_poly(pts, Ui.GOLD, 4.0)
	_ci.draw_rect(Rect2( - s, s * 0.32, s * 2, s * 0.18), Ui.GOLD.darkened(0.2))
	for p: Vector2 in [Vector2( - s, - s * 0.4), Vector2(0, - s * 0.6), Vector2(s, - s * 0.4)]:
		_disc(p, 8, Color(1, 0.95, 0.7), 2.5)
	_disc(Vector2(0, s * 0.12), s * 0.16, Color(0.9, 0.2, 0.25), 2.5)
	_disc(Vector2( - s * 0.55, s * 0.25), s * 0.1, Color(0.35, 0.62, 0.95), 2.0)
	_disc(Vector2(s * 0.55, s * 0.25), s * 0.1, Color(0.3, 0.72, 0.25), 2.0)
	_tf()
	_sparkle(Vector2(-60, -54), 12, 0.0)
	_sparkle(Vector2(58, -40), 10, 2.1)


static func _paleta() -> void :
	if _ia("paleta", absf(sin(_t * 2.0)) * 4.0):
		return
	_shadow(78.0, 66.0)
	_tf(Vector2(0, 6), sin(_t * 1.5) * 0.08)
	var pts: = _ellp(Vector2.ZERO, 82, 62, 30)
	_poly(pts, Color(0.92, 0.78, 0.55), 4.0)
	_disc(Vector2(30, 24), 12, Color(0.4, 0.3, 0.2, 0.0), 3.0)
	var cols: = [Ui.RED, Ui.GOLD, Ui.BLUE, Ui.GREEN, Color(0.6, 0.3, 0.8)]
	for k in cols.size():
		var a: = PI + k * 0.55 - 0.2
		var b: = 1.0 + 0.12 * sin(_t * 4.0 + k)
		_disc(Vector2(cos(a) * 50, sin(a) * 34 + 4), 12 * b, cols[k], 2.5)
	_tf()
	_tf(Vector2(40, -20), -0.8 + sin(_t * 3.0) * 0.2)
	_box(Rect2(-6, -60, 12, 70), Color(0.72, 0.5, 0.28), 2.5)
	_poly(PackedVector2Array([Vector2(-8, 10), Vector2(8, 10), Vector2(0, 30)]), Ui.RED, 2.5)
	_tf()


static func _misterio() -> void :
	if _ia("misterio", sin(_t * 2.0) * 4.0):
		_text(Vector2(0, -30 + sin(_t * 2.0) * 4.0), "?", 44, WHITE, 8)
		return
	_shadow(80.0, 50.0)
	var bob: = sin(_t * 2.0) * 4.0
	_disc(Vector2(0, -36 + bob), 30, Color(0.4, 0.36, 0.42), 4.0)
	_poly(PackedVector2Array([Vector2(-44, 70), Vector2(-34, 4 + bob), Vector2(34, 4 + bob), Vector2(44, 70)]), Color(0.4, 0.36, 0.42), 4.0)
	_text(Vector2(0, -22 + bob), "?", 44, WHITE, 8)


# Líquido dentro de um recipiente: a forma cortada abaixo da linha da superfície
# (inclinada por "tilt"). Usa recorte de polígonos para nunca gerar polígono
# degenerado.
static func _liquid(shape: PackedVector2Array, y: float, tilt: float, col: Color) -> void :
	var cut: = PackedVector2Array([Vector2(-300, y + tilt), Vector2(300, y - tilt), Vector2(300, 300), Vector2(-300, 300)])
	for part: PackedVector2Array in Geometry2D.intersect_polygons(shape, cut):
		if part.size() >= 3:
			_ci.draw_colored_polygon(part, col)


static func _game_color() -> Color:
	var reg: = load("res://scripts/minigames/registry.gd")
	var tk: Dictionary = reg.TICKETS.get(_game, {})
	return Color(tk.get("color", Color(0.45, 0.8, 0.4)))


# Melhorias genéricas da moldura (valem em todos os jogos).
# Bolso Fundo: saco de pano engolindo fichas que caem.
static func _bolso_fundo() -> void :
	if _ia("bolso", absf(sin(_t * 2.0)) * 4.0):
		_text(Vector2(0, 46), "+3", 30, WHITE, 6)
		return
	_shadow(74.0, 66.0)
	for k in 4:
		var ph: = fposmod(_t * 0.7 + k * 0.25, 1.0)
		var p: = Vector2(-30 + k * 20, -96 + ph * 90.0)
		if ph < 0.85:
			ticket(_ci, p, 13.0, Color(0.98, 0.78, 0.2, 1.0 - ph * 0.6))
	var cloth: = Color(0.78, 0.6, 0.38)
	var sw: = sin(_t * 2.0) * 3.0
	_poly(PackedVector2Array([Vector2(-34, -14), Vector2(34, -14), Vector2(58 + sw, 30), Vector2(48, 66), Vector2(-48, 66), Vector2(-58 - sw, 30)]), cloth, 4.0)
	_ell(Vector2(0, -14), 36, 10, cloth.darkened(0.35), 3.0)
	_ci.draw_line(Vector2(-30, 2), Vector2(30, 2), Color(0.86, 0.3, 0.26), 6.0, true)
	for k in 3:
		_ci.draw_line(Vector2(-30 + k * 24, 20), Vector2(-24 + k * 24, 54), cloth.darkened(0.2), 2.0, true)
	_text(Vector2(0, 46), "+3", 30, WHITE, 6)


# Cesto Maior: cesto de vime transbordando de moedas e frutas.
static func _cesto_maior() -> void :
	if _ia("cesto", absf(sin(_t * 3.0)) * 5.0):
		_text(Vector2(70, -60), "+30%", 26, WHITE, 6)
		return
	_shadow(70.0, 74.0)
	var bounce: = absf(sin(_t * 3.0)) * 6.0
	for k in 5:
		var c: = Vector2(-40 + k * 20, -18 - bounce * (0.5 + 0.5 * (k % 2)) - (k % 2) * 10.0)
		if k % 2 == 0:
			coin(_ci, c, 14.0)
		else:
			_disc(c, 13.0, [Color(0.9, 0.25, 0.22), Color(0.98, 0.6, 0.15)][k / 2 % 2], 3.0)
	var wick: = Color(0.82, 0.6, 0.3)
	_poly(PackedVector2Array([Vector2(-66, -6), Vector2(66, -6), Vector2(50, 62), Vector2(-50, 62)]), wick, 4.0)
	for k in 4:
		var y: = 6.0 + k * 14.0
		_ci.draw_line(Vector2(-62 + k * 4, y), Vector2(62 - k * 4, y), wick.darkened(0.3), 2.5, true)
	_ci.draw_arc(Vector2(0, -6), 58, PI * 1.05, PI * 1.95, 20, INK, 9.0, true)
	_ci.draw_arc(Vector2(0, -6), 58, PI * 1.05, PI * 1.95, 20, wick.darkened(0.15), 5.0, true)
	_text(Vector2(70, -60), "+30%", 26, WHITE, 6)


# Kit de Partida: caixa de presente que pula e abre a tampa.
static func _kit_partida() -> void :
	if _ia("kit", maxf(0.0, sin(_t * 2.6)) * 12.0):
		_sparkle(Vector2(62, -70), 12.0, _t * 3.0)
		return
	var hop: = maxf(0.0, sin(_t * 2.6)) * 14.0
	_shadow(70.0, 64.0 - hop)
	var box: = Color(0.36, 0.62, 0.9)
	var rib: = Color(0.95, 0.3, 0.36)
	_box(Rect2(-50, -12 - hop, 100, 78), box, 4.0)
	_ci.draw_rect(Rect2(-9, -12 - hop, 18, 78), rib)
	_ci.draw_rect(Rect2(-9, -12 - hop, 18, 78), INK, false, 2.5)
	_tf(Vector2(0, -16 - hop * 1.6), -maxf(0.0, sin(_t * 2.6)) * 0.25)
	_box(Rect2(-58, -18, 116, 22), box.lightened(0.15), 4.0)
	_ci.draw_rect(Rect2(-9, -18, 18, 22), rib)
	_ell(Vector2(-16, -28), 16, 10, rib, 3.0)
	_ell(Vector2(16, -28), 16, 10, rib, 3.0)
	_tf()
	_sparkle(Vector2(54, -64 - hop), 12.0, _t * 3.0)
	_sparkle(Vector2(-58, -50 - hop), 9.0, _t * 3.0 + 1.7)


# ---------------------------------------------------------------- Fase 6: equipamentos genéricos

# Trevo de 4 folhas balançando, com brilhinhos de XP.
static func _trevo() -> void :
	if _ia("trevo", absf(sin(_t * 2.0)) * 4.0):
		_text(Vector2(52, 66), "XP", 26, Ui.GOLD, 8)
		return
	_shadow(74.0, 46.0)
	_tf(Vector2(0, 6), sin(_t * 2.2) * 0.12)
	_ci.draw_line(Vector2(0, 10), Vector2(10, 70), INK, 9.0, true)
	_ci.draw_line(Vector2(0, 10), Vector2(10, 70), Color(0.3, 0.6, 0.22), 5.0, true)
	var g: = Color(0.36, 0.78, 0.3)
	for k in 4:
		var a: = - PI * 0.5 + k * PI * 0.5 + PI * 0.25
		var c: = Vector2(cos(a), sin(a)) * 30.0 + Vector2(0, -16)
		for sx: float in [-1.0, 1.0]:
			var off: = Vector2(cos(a + PI * 0.5), sin(a + PI * 0.5)) * 11.0 * sx
			_disc(c + off, 17.0, g if k % 2 == 0 else g.darkened(0.08), 3.0)
	_disc(Vector2(0, -16), 9.0, g.lightened(0.25), 2.5)
	_tf()
	_sparkle(Vector2(-58, -50), 12.0, 0.0)
	_sparkle(Vector2(60, -30), 10.0, 2.0)
	_text(Vector2(52, 66), "XP", 26, Ui.GOLD, 8)


# Lupa em cima de um baú, com o reflexo correndo pela lente.
static func _lupa() -> void :
	if _ia("lupa", absf(sin(_t * 2.0)) * 4.0):
		return
	_shadow(74.0, 66.0)
	_tf(Vector2(0, 20))
	_box(Rect2(-50, 0, 100, 50), Color(0.72, 0.5, 0.28))
	_poly(PackedVector2Array([Vector2(-52, 2), Vector2(-46, -26), Vector2(46, -26), Vector2(52, 2)]), Color(0.62, 0.42, 0.22))
	_box(Rect2(-9, -6, 18, 22), Ui.GOLD)
	_tf(Vector2(18 + sin(_t * 1.6) * 10.0, -36), -0.5 + sin(_t * 1.6) * 0.1)
	_ci.draw_line(Vector2(0, 34), Vector2(0, 86), INK, 16.0, true)
	_ci.draw_line(Vector2(0, 36), Vector2(0, 84), Color(0.55, 0.3, 0.15), 10.0, true)
	_disc(Vector2.ZERO, 38.0, Color(0.7, 0.88, 1.0, 0.75), 6.0)
	var sh: = fposmod(_t * 0.8, 2.0) - 1.0
	_ci.draw_line(Vector2(-20 + sh * 20.0, -20), Vector2(-4 + sh * 20.0, 22), Color(1, 1, 1, 0.8), 6.0, true)
	_tf()
