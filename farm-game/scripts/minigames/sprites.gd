extends RefCounted
# Sprites gerados por IA (fase 7). Cada jogo guarda os seus PNGs em
# res://art/ia/<jogo>/<nome>.png. Quem desenha pede a textura por nome; se o
# arquivo não existir (ou a arte IA estiver desligada) recebe null e cai no
# desenho por código, que continua sendo o fallback.
#
#   tex(jogo, nome) -> Texture2D|null
#   draw(ci, tex, pé, altura, flip, mod)   sprite com a base (pé) no ponto
#   draw_fit(ci, tex, rect, mod)           sprite centrado cabendo no retângulo

static var enabled: = true
static var _cache: = {}


static func tex(game: String, name: String) -> Texture2D:
	if not enabled:
		return null
	var key: = game + "/" + name
	if _cache.has(key):
		return _cache[key]
	var path: = "res://art/ia/%s/%s.png" % [game, name]
	var t: Texture2D = null
	if ResourceLoader.exists(path):
		t = load(path) as Texture2D
	_cache[key] = t
	return t


# quadros de animação <nome>_0.._N (para no primeiro que faltar)
static func frames(game: String, name: String) -> Array:
	var key: = "#" + game + "/" + name
	if _cache.has(key):
		return _cache[key]
	var out: = []
	if enabled:
		for f in 16:
			var t: = tex(game, "%s_%d" % [name, f])
			if t == null:
				break
			out.append(t)
	_cache[key] = out
	return out


static func draw(ci: CanvasItem, t: Texture2D, foot: Vector2, h: float, flip: = 1.0, mod: = Color.WHITE) -> void:
	var sz: = t.get_size()
	var w: = h * sz.x / sz.y
	if flip < 0.0:
		ci.draw_texture_rect(t, Rect2(foot.x + w * 0.5, foot.y - h, - w, h), false, mod)
	else:
		ci.draw_texture_rect(t, Rect2(foot.x - w * 0.5, foot.y - h, w, h), false, mod)


static func draw_fit(ci: CanvasItem, t: Texture2D, rect: Rect2, mod: = Color.WHITE) -> void:
	var sz: = t.get_size()
	var k: = minf(rect.size.x / sz.x, rect.size.y / sz.y)
	var s: = sz * k
	ci.draw_texture_rect(t, Rect2(rect.get_center() - s * 0.5, s), false, mod)


# brilho de dano: modulate acima de 1 clareia o sprite
static func flash(fl: float, a: = 1.0) -> Color:
	var b: = 1.0 + clampf(fl, 0.0, 1.0) * 2.5
	return Color(b, b, b, a)


# herói num retângulo (cartão / painel): sombra + leve respiração; o pé fica
# perto da base do retângulo e a figura ocupa ~90% da altura
static func hero_box(ci: CanvasItem, t: Texture2D, rect: Rect2, time: float, amp: = 3.0, speed: = 2.6) -> void:
	var h: = minf(rect.size.x, rect.size.y)
	var k: = h / 200.0
	var foot: = rect.get_center() + Vector2(0, 88.0 * k)
	var pts: = PackedVector2Array()
	for i in 20:
		var a: = TAU * i / 20.0
		pts.append(foot + Vector2(cos(a) * 58.0 * k, sin(a) * 12.0 * k))
	ci.draw_colored_polygon(pts, Color(0, 0, 0, 0.18))
	var b: = sin(time * speed)
	var sq: = 1.0 + b * 0.018
	var sz: = t.get_size()
	var hh: = 178.0 * k * sq
	var w: = hh * sz.x / sz.y / sq / sq
	ci.draw_texture_rect(t, Rect2(foot.x - w * 0.5, foot.y - hh + 2.0 * k, w, hh), false)
