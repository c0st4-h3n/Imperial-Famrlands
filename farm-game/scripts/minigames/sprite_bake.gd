extends Node

# ============================================================================
# Atlas de desenhos pré-renderizados (Fase 7 — otimização dos minigames 2D)
# ============================================================================
# Os minigames desenham tudo por código no _draw (círculos, polígonos, linhas).
# Um bicho com 20–30 primitivas desenhado 90 vezes por quadro custa milhares de
# chamadas de GDScript por quadro. Aqui o desenho de algo que NÃO muda (corpo de
# uma galinha num tamanho, uma fruta do tabuleiro, um enfeite) é feito UMA vez
# numa página de atlas (SubViewport que só renderiza quando ganha desenho novo)
# e depois cada uso é uma única draw_texture_rect_region — que ainda agrupa em
# poucos draw calls, porque todos os desenhos de uma página são a mesma textura.
#
# Uso:
#   var bk: = bake()            # (base.gd) um atlas por minigame
#   bk.blit(ci, "chave", rect, paint, destino)
#     rect   = retângulo (coordenadas do desenho) que contém tudo o que paint desenha
#     paint  = func(c: CanvasItem) -> void que desenha nessas coordenadas
#     destino= Rect2 na tela (coordenadas locais de ci) onde o rect vai parar
# A chave tem que identificar tudo o que muda o desenho (tipo, tamanho, cor...).
# A qualidade acompanha a escala real da tela (celular 1080p+): o desenho é
# renderizado já no tamanho em pixels em que vai aparecer, então não borra.
# Quando a arte passar a vir de PNG, as chamadas viram draw_texture direto.
# ============================================================================

const PAGE: = 1024
const PAD: = 3
const MAX_PAGES: = 6
# desenho maior que isso (em pixels) não entra no atlas: é desenhado direto
const MAX_SPRITE: = 256
# acima disso nem vale a pena (desenha direto)
const MAX_BIG: = 2048

var pages: Array = []
var bigs: Array = []
var map: = {}
var snaps: = {}
var q: = 1.0


class Page:
	var vp: SubViewport
	var tex: Texture2D
	var x: = 0
	var y: = 0
	var row_h: = 0


func _ready() -> void :
	name = "sprite_bake"


# escala da tela (pixels por unidade do desenho), em degraus de 0,25
static func screen_q(ci: CanvasItem) -> float:
	var s: = ci.get_screen_transform().get_scale()
	return clampf(ceilf(maxf(absf(s.x), absf(s.y)) * 4.0 - 0.05) / 4.0, 1.0, 3.0)


func clear() -> void :
	# os comandos deste quadro ainda podem usar as páginas velhas: solta depois
	for p: Page in pages + bigs:
		if is_instance_valid(p.vp) and is_inside_tree():
			get_tree().create_timer(0.5, true, false, true).timeout.connect(p.vp.queue_free)
		elif is_instance_valid(p.vp):
			p.vp.queue_free()
	pages.clear()
	bigs.clear()
	map.clear()
	snaps.clear()


# Desenha em ci o desenho "key" (rect -> dst). Faz o desenho na primeira vez.
func blit(ci: CanvasItem, key: String, rect: Rect2, paint: Callable, dst: Rect2, mod: = Color.WHITE) -> void :
	var e: Array = entry(ci, key, rect, paint)
	if e.is_empty():
		# grande demais para o atlas: desenha direto (supõe transform identidade)
		var k: = dst.size / rect.size if rect.size.x > 0.0 and rect.size.y > 0.0 else Vector2.ONE
		ci.draw_set_transform(dst.position - rect.position * k, 0.0, k)
		paint.call(ci)
		ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		return
	ci.draw_texture_rect_region(e[0], dst, e[1], mod)


# Igual a blit, com o desenho na posição/escala originais (dst = rect * k + at).
func put(ci: CanvasItem, key: String, rect: Rect2, paint: Callable, at: = Vector2.ZERO, k: = 1.0, mod: = Color.WHITE) -> void :
	blit(ci, key, rect, paint, Rect2(at + rect.position * k, rect.size * k), mod)


func _check_q(ci: CanvasItem) -> void :
	var nq: = screen_q(ci)
	if nq > q + 0.01 or nq < q - 0.3:
		# a tela mudou de tamanho: refaz tudo na nova resolução
		clear()
		q = nq


# [textura, região] do desenho (faz se ainda não tem); [] se não coube
func entry(ci: CanvasItem, key: String, rect: Rect2, paint: Callable) -> Array:
	_check_q(ci)
	var e: Variant = map.get(key)
	if e != null:
		return e
	var w: = int(ceilf(rect.size.x * q))
	var h: = int(ceilf(rect.size.y * q))
	if w <= 0 or h <= 0 or w > MAX_BIG or h > MAX_BIG:
		return []
	if w > MAX_SPRITE or h > MAX_SPRITE:
		# desenho grande e fixo (cenário, ilha...): página só dele, do tamanho certo
		var big: = _new_page(Vector2i(w + PAD * 2, h + PAD * 2), false)
		var rb: = [big.tex, Rect2(Vector2(PAD, PAD), rect.size * q)]
		_add_node(big, Vector2(PAD, PAD), rect, paint)
		map[key] = rb
		return rb
	var pg: Page = pages.back() if not pages.is_empty() else null
	if pg != null and pg.x + w + PAD * 2 > PAGE:
		pg.x = 0
		pg.y += pg.row_h
		pg.row_h = 0
	if pg == null or pg.y + h + PAD * 2 > PAGE:
		if pages.size() >= MAX_PAGES:
			clear()
		pg = _new_page()
	var at: = Vector2i(pg.x + PAD, pg.y + PAD)
	pg.x += w + PAD * 2
	pg.row_h = maxi(pg.row_h, h + PAD * 2)
	_add_node(pg, Vector2(at), rect, paint)
	var res: = [pg.tex, Rect2(Vector2(at), rect.size * q)]
	map[key] = res
	return res


# "Foto" de um pedaço da tela que muda pouco (painel com números, placar...):
# fica numa página própria e só é redesenhada quando sig muda. paint deve ler
# o estado atual do jogo (é chamado de novo a cada mudança de sig).
func snap(ci: CanvasItem, id: String, sig: String, rect: Rect2, paint: Callable) -> void :
	_check_q(ci)
	var e: Dictionary = snaps.get(id, {})
	if e.is_empty() or e["rect"] != rect:
		var w: = int(ceilf(rect.size.x * q))
		var h: = int(ceilf(rect.size.y * q))
		if w <= 0 or h <= 0 or w > MAX_BIG or h > MAX_BIG:
			paint.call(ci)
			return
		var pg: = _new_page(Vector2i(w + PAD * 2, h + PAD * 2), false)
		e = {"rect": rect, "page": pg, "sig": "", "paint": paint}
		var n: = Control.new()
		n.mouse_filter = Control.MOUSE_FILTER_IGNORE
		n.position = Vector2(PAD, PAD) - rect.position * q
		n.size = rect.end
		n.scale = Vector2(q, q)
		n.draw.connect(func() -> void : (e["paint"] as Callable).call(n))
		pg.vp.add_child(n)
		e["node"] = n
		snaps[id] = e
	e["paint"] = paint
	if e["sig"] != sig:
		e["sig"] = sig
		(e["node"] as Control).queue_redraw()
		(e["page"] as Page).vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	ci.draw_texture_rect_region((e["page"] as Page).tex, rect, Rect2(Vector2(PAD, PAD), rect.size * q))


# o desenho vai num Control (dá para trocar o "canvas" de um jogo por ele)
func _add_node(pg: Page, at: Vector2, rect: Rect2, paint: Callable) -> void :
	var n: = Control.new()
	n.mouse_filter = Control.MOUSE_FILTER_IGNORE
	n.position = at - rect.position * q
	n.size = rect.size
	n.scale = Vector2(q, q)
	n.draw.connect(paint.bind(n))
	pg.vp.add_child(n)
	pg.vp.render_target_update_mode = SubViewport.UPDATE_ONCE


func _new_page(sz: = Vector2i(PAGE, PAGE), shelf: = true) -> Page:
	var pg: = Page.new()
	pg.vp = SubViewport.new()
	pg.vp.size = sz
	pg.vp.disable_3d = true
	pg.vp.transparent_bg = true
	pg.vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	pg.vp.render_target_clear_mode = SubViewport.CLEAR_MODE_ALWAYS
	add_child(pg.vp)
	pg.tex = pg.vp.get_texture()
	if shelf:
		pages.append(pg)
	else:
		bigs.append(pg)
	return pg
