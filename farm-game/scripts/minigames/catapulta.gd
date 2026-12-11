extends "res://scripts/minigames/base.gd"





const INFO: = {"name": "Catapulta de Ovos", "genre": "estilingue", "level": 4, "island": "", 
	"desc": "Arremesse ovos, abóboras e porcos no forte dos corvos e traga de volta a madeira roubada.", 
	"cost": {"energia": 1}, "hint": "madeira e moedas"}

const DT: = 1.0 / 60.0
const S: = 56.0
const SLING: = Vector2(2.7, -2.2)
const PULL_MAX: = 1.7
const V_MAX: = 17.0
const FX: = 16.4
const SHOTS: = 4
const AUTO_LIMIT: = 44.0

const INK: = Color(0.2, 0.1, 0.07)
const SPR = preload("res://scripts/minigames/sprites.gd")
const BLOCO_IA: = {"w": "bloco_w", "c": "bloco_c", "s": "bloco_s", "g": "bloco_g"}


const MAT: = {
	"w": {"dens": 0.7, "hp": 7.0, "fric": 0.6}, 
	"s": {"dens": 2.0, "hp": 26.0, "fric": 0.7}, 
	"c": {"dens": 0.5, "hp": 4.0, "fric": 0.6}, 
	"g": {"dens": 0.0, "hp": 999.0, "fric": 0.7}, 
}
const CROW_R: = 0.36


const AMMO: = {
	"ovo": {"name": "Ovo", "r": 0.28, "dens": 4.0, "mult": 1.0, "fric": 0.5}, 
	"abobora": {"name": "Abóbora", "r": 0.42, "dens": 5.0, "mult": 1.7, "fric": 0.6}, 
	"porco": {"name": "Porco", "r": 0.38, "dens": 3.2, "mult": 1.2, "fric": 1.0}, 
	"galinha": {"name": "Galinha do Imperador", "r": 0.3, "dens": 3.0, "mult": 1.0, "fric": 0.5, "boom": true}, 
}


static func levels() -> Array:
	return FORTS



const FORTS: = [
	{"name": "Choupana", "ammo": ["ovo", "ovo", "abobora", "porco"], "b": [
		["w", -1.0, 0.0, 0.3, 2.0], ["w", 1.0, 0.0, 0.3, 2.0], ["w", 0.0, 2.0, 2.4, 0.3], ["r", 0.0, 0.0], ["r", 0.0, 2.3], 
		["c", 3.0, 0.0, 0.9, 0.9], ["r", 3.0, 0.9]]}, 
	{"name": "Torre de caixotes", "ammo": ["ovo", "abobora", "ovo", "galinha"], "b": [
		["s", -1.6, 0.0, 1.0, 1.0], ["c", 0.0, 0.0, 0.9, 0.9], ["c", 0.0, 0.9, 0.9, 0.9], ["c", 0.0, 1.8, 0.9, 0.9], ["r", 0.0, 2.7], 
		["c", 2.0, 0.0, 0.9, 0.9], ["c", 2.0, 0.9, 0.9, 0.9], ["r", 2.0, 1.8]]}, 
	{"name": "Sobrado", "ammo": ["abobora", "ovo", "porco", "galinha"], "b": [
		["w", -1.0, 0.0, 0.3, 2.0], ["w", 1.0, 0.0, 0.3, 2.0], ["w", 0.0, 2.0, 2.4, 0.3], 
		["w", -1.0, 2.3, 0.3, 2.0], ["w", 1.0, 2.3, 0.3, 2.0], ["w", 0.0, 4.3, 2.4, 0.3], 
		["r", 0.0, 0.0], ["r", 0.0, 2.3], ["r", 0.0, 4.6]]}, 
	{"name": "Muralha", "ammo": ["ovo", "abobora", "galinha", "porco"], "b": [
		["s", -1.4, 0.0, 1.0, 1.0], ["s", -1.4, 1.0, 1.0, 1.0], ["c", -1.4, 2.0, 0.9, 0.9], 
		["w", 0.2, 0.0, 0.3, 2.0], ["w", 2.2, 0.0, 0.3, 2.0], ["w", 1.2, 2.0, 2.4, 0.3], ["r", 1.2, 0.0], ["r", 1.2, 2.3]]}, 
	{"name": "Pedestal", "ammo": ["ovo", "porco", "abobora", "galinha"], "b": [
		["g", 1.0, 0.0, 4.0, 1.5], ["w", 0.0, 1.5, 0.3, 2.0], ["w", 2.0, 1.5, 0.3, 2.0], ["w", 1.0, 3.5, 2.4, 0.3], 
		["r", 1.0, 1.5], ["r", 1.0, 3.8], ["c", -2.2, 0.0, 0.9, 0.9], ["r", -2.2, 0.9]]}, 
	{"name": "Celeiro roubado", "ammo": ["abobora", "ovo", "galinha", "porco"], "b": [
		["w", -2.0, 0.0, 0.3, 2.0], ["w", 0.0, 0.0, 0.3, 2.0], ["w", 2.0, 0.0, 0.3, 2.0], ["w", 0.0, 2.0, 4.8, 0.3], 
		["c", -1.0, 2.3, 0.9, 0.9], ["c", 1.0, 2.3, 0.9, 0.9], ["w", 0.0, 3.2, 2.8, 0.3], 
		["r", 0.0, 3.5], ["r", -1.0, 0.0], ["r", 1.0, 0.0]]}, 
	{"name": "Torre alta", "ammo": ["abobora", "ovo", "ovo", "galinha"], "b": [
		["w", -0.6, 0.0, 0.3, 2.0], ["w", 0.6, 0.0, 0.3, 2.0], ["w", 0.0, 2.0, 1.6, 0.3], 
		["w", -0.6, 2.3, 0.3, 2.0], ["w", 0.6, 2.3, 0.3, 2.0], ["w", 0.0, 4.3, 1.6, 0.3], 
		["w", -0.6, 4.6, 0.3, 2.0], ["w", 0.6, 4.6, 0.3, 2.0], ["w", 0.0, 6.6, 1.6, 0.3], 
		["r", 0.0, 0.0], ["r", 0.0, 2.3], ["r", 0.0, 6.9]]}, 
	{"name": "Fortaleza de pedra", "ammo": ["abobora", "porco", "galinha", "ovo"], "b": [
		["s", -1.5, 0.0, 1.0, 1.0], ["s", -1.5, 1.0, 1.0, 1.0], ["s", 1.5, 0.0, 1.0, 1.0], ["s", 1.5, 1.0, 1.0, 1.0], 
		["w", 0.0, 2.0, 4.2, 0.3], ["s", -1.4, 2.3, 0.6, 0.6], ["s", 1.4, 2.3, 0.6, 0.6], 
		["r", 0.0, 0.0], ["r", 0.0, 2.3], ["c", 4.0, 0.0, 0.9, 0.9], ["r", 4.0, 0.9]]}, 
	{"name": "Ponte", "ammo": ["ovo", "galinha", "abobora", "porco"], "b": [
		["g", -2.0, 0.0, 1.2, 2.0], ["g", 2.0, 0.0, 1.2, 2.0], ["w", 0.0, 2.0, 5.0, 0.3], 
		["r", 0.0, 2.3], ["r", 0.0, 0.0], ["c", 2.0, 2.3, 0.9, 0.9], ["r", 2.0, 3.2]]}, 
	{"name": "Ninho do Corvo-Rei", "ammo": ["abobora", "porco", "galinha", "ovo"], "b": [
		["w", -2.0, 0.0, 0.3, 2.0], ["w", 0.0, 0.0, 0.3, 2.0], ["w", 2.0, 0.0, 0.3, 2.0], ["w", 0.0, 2.0, 4.8, 0.3], 
		["w", -1.0, 2.3, 0.3, 2.0], ["w", 1.0, 2.3, 0.3, 2.0], ["w", 0.0, 4.3, 2.4, 0.3], 
		["s", -3.4, 0.0, 1.0, 1.0], ["s", 3.4, 0.0, 1.0, 1.0], 
		["r", -1.0, 0.0], ["r", 1.0, 0.0], ["r", 0.0, 2.3], ["r", 0.0, 4.6]]}, 
]



class Body:
	extends RefCounted
	var id: = 0
	var pos: = Vector2.ZERO
	var rot: = 0.0
	var vel: = Vector2.ZERO
	var w: = 0.0
	var half: = Vector2.ZERO
	var rad: = 0.0
	var fric: = 0.6
	var mass: = 0.0
	var inv_m: = 0.0
	var inv_i: = 0.0
	var kind: = ""
	var hp: = 1.0
	var dmg: = 0.0
	var mult: = 1.0
	var proj: = false
	var touched: = false
	var dead: = false
	var bb: = Rect2()
	var seed_f: = 0.0

	func setup(m: float) -> void :
		mass = m
		if m <= 0.0:
			inv_m = 0.0
			inv_i = 0.0
			return
		inv_m = 1.0 / m
		var inertia: = m * rad * rad * 0.5 if rad > 0.0 else m * (4.0 * half.x * half.x + 4.0 * half.y * half.y) / 12.0
		inv_i = 1.0 / inertia

	func update_bb() -> void :
		if rad > 0.0:
			bb = Rect2(pos - Vector2(rad, rad), Vector2(rad, rad) * 2.0)
		else:
			var c: = absf(cos(rot))
			var s: = absf(sin(rot))
			var e: = Vector2(half.x * c + half.y * s, half.x * s + half.y * c)
			bb = Rect2(pos - e, e * 2.0)

	func speed() -> float:
		return vel.length()


class Contact:
	extends RefCounted
	var p: = Vector2.ZERO
	var n: = Vector2.ZERO
	var sep: = 0.0
	var pn: = 0.0
	var pt: = 0.0
	var mn: = 0.0
	var mt: = 0.0
	var bias: = 0.0
	var r1: = Vector2.ZERO
	var r2: = Vector2.ZERO
	var feat: = 0


class Arb:
	extends RefCounted
	var a: Body
	var b: Body
	var cs: Array = []
	var fric: = 0.5

	func update(news: Array) -> void :
		for c: Contact in news:
			for o: Contact in cs:
				if o.feat == c.feat:
					c.pn = o.pn
					c.pt = o.pt
					break
		cs = news

	func pre(inv_dt: float) -> void :
		for c: Contact in cs:
			c.r1 = c.p - a.pos
			c.r2 = c.p - b.pos
			var rn1: = c.r1.dot(c.n)
			var rn2: = c.r2.dot(c.n)
			var kn: = a.inv_m + b.inv_m + a.inv_i * (c.r1.dot(c.r1) - rn1 * rn1) + b.inv_i * (c.r2.dot(c.r2) - rn2 * rn2)
			c.mn = 1.0 / kn
			var tg: = Vector2(c.n.y, - c.n.x)
			var rt1: = c.r1.dot(tg)
			var rt2: = c.r2.dot(tg)
			var kt: = a.inv_m + b.inv_m + a.inv_i * (c.r1.dot(c.r1) - rt1 * rt1) + b.inv_i * (c.r2.dot(c.r2) - rt2 * rt2)
			c.mt = 1.0 / kt
			c.bias = -0.2 * inv_dt * minf(0.0, c.sep + 0.01)
			var p: = c.n * c.pn + tg * c.pt
			a.vel -= p * a.inv_m
			a.w -= a.inv_i * c.r1.cross(p)
			b.vel += p * b.inv_m
			b.w += b.inv_i * c.r2.cross(p)

	func solve() -> void :
		for c: Contact in cs:
			var dv: = b.vel + Vector2( - b.w * c.r2.y, b.w * c.r2.x) - a.vel - Vector2( - a.w * c.r1.y, a.w * c.r1.x)
			var dpn: = c.mn * ( - dv.dot(c.n) + c.bias)
			var pn0: = c.pn
			c.pn = maxf(pn0 + dpn, 0.0)
			var p: = c.n * (c.pn - pn0)
			a.vel -= p * a.inv_m
			a.w -= a.inv_i * c.r1.cross(p)
			b.vel += p * b.inv_m
			b.w += b.inv_i * c.r2.cross(p)
			dv = b.vel + Vector2( - b.w * c.r2.y, b.w * c.r2.x) - a.vel - Vector2( - a.w * c.r1.y, a.w * c.r1.x)
			var tg: = Vector2(c.n.y, - c.n.x)
			var dpt: = c.mt * ( - dv.dot(tg))
			var mx: = fric * c.pn
			var pt0: = c.pt
			c.pt = clampf(pt0 + dpt, - mx, mx)
			p = tg * (c.pt - pt0)
			a.vel -= p * a.inv_m
			a.w -= a.inv_i * c.r1.cross(p)
			b.vel += p * b.inv_m
			b.w += b.inv_i * c.r2.cross(p)


class World:
	extends RefCounted
	const GRAV: = 10.0
	const ITER: = 10
	const HURT_MIN: = 1.2
	var bodies: Array = []
	var arbs: = {}
	var next_id: = 0
	var time: = 0.0
	var grace: = 0.0
	var broken: Array = []
	var crows_down: = 0
	var wood_down: = 0
	var proj_hit: = false

	func add(b: Body) -> Body:
		b.id = next_id
		next_id += 1
		bodies.append(b)
		return b

	func box(kind: String, center: Vector2, size: Vector2, dens: float, hp: float, fric: float) -> Body:
		var b: = Body.new()
		b.kind = kind
		b.pos = center
		b.half = size * 0.5
		b.fric = fric
		b.hp = hp
		b.seed_f = float(next_id) * 0.37
		b.setup(dens * size.x * size.y)
		return add(b)

	func circle(kind: String, center: Vector2, r: float, dens: float, hp: float, fric: float) -> Body:
		var b: = Body.new()
		b.kind = kind
		b.pos = center
		b.rad = r
		b.fric = fric
		b.hp = hp
		b.seed_f = float(next_id) * 0.37
		b.setup(dens * PI * r * r)
		return add(b)

	func crows_alive() -> Array:
		var out: = []
		for b: Body in bodies:
			if b.kind == "crow" and not b.dead:
				out.append(b)
		return out

	func dynamic_still() -> bool:
		for b: Body in bodies:
			if b.proj:

				if b.vel.length() > 1.5 and b.pos.y < - b.rad - 0.05:
					return false
				continue
			if b.inv_m > 0.0 and (b.vel.length() > 0.25 or absf(b.w) > 0.5):
				return false
		return true

	func remove(b: Body) -> void :
		b.dead = true
		bodies.erase(b)

	func step(dt: float) -> void :
		var inv_dt: = 1.0 / dt
		for b: Body in bodies:
			b.update_bb()
		var seen: = {}
		var n: = bodies.size()
		for i in n:
			var bi: Body = bodies[i]
			var gi: = bi.bb.grow(0.02)
			for j in range(i + 1, n):
				var bj: Body = bodies[j]
				if bi.inv_m == 0.0 and bj.inv_m == 0.0:
					continue
				if not gi.intersects(bj.bb):
					continue
				var cs: = collide(bi, bj)
				if cs.is_empty():
					continue
				var key: = bi.id * 65536 + bj.id
				seen[key] = true
				if arbs.has(key):
					(arbs[key] as Arb).update(cs)
				else:
					var ar: = Arb.new()
					ar.a = bi
					ar.b = bj
					ar.cs = cs
					ar.fric = sqrt(bi.fric * bj.fric)
					arbs[key] = ar
				if bi.proj or bj.proj:
					proj_hit = true
					bi.touched = true
					bj.touched = true
		for k: int in arbs.keys():
			if not seen.has(k):
				arbs.erase(k)
		for b: Body in bodies:
			if b.inv_m > 0.0:
				b.vel.y += GRAV * dt
		var list: = arbs.values()
		for ar: Arb in list:
			ar.pre(inv_dt)
		for it in ITER:
			for ar: Arb in list:
				ar.solve()
		for b: Body in bodies:
			if b.inv_m > 0.0:
				if b.kind == "crow":

					b.w *= 0.85
					if b.vel.length() < 0.4:
						b.vel.x *= 0.85
				elif b.rad > 0.0:
					b.w *= 0.992
				b.pos += b.vel * dt
				b.rot += b.w * dt
		time += dt
		_damage(list)

	func _damage(list: Array) -> void :
		if time >= grace:
			for ar: Arb in list:
				var j: = 0.0
				for c: Contact in ar.cs:
					j += c.pn
				if j > HURT_MIN:
					_hurt(ar.a, ar.b, j)
					_hurt(ar.b, ar.a, j)
		for b: Body in bodies.duplicate():
			if b.inv_m == 0.0 or b.proj:
				continue
			var lost: = b.dmg >= b.hp
			if b.pos.x < -4.0 or b.pos.x > 24.5 or b.pos.y > 3.0:
				lost = true
			if lost:
				remove(b)
				broken.append(b)
				if b.kind == "crow":
					crows_down += 1
				elif b.kind == "w" or b.kind == "c":
					wood_down += 1

	func _hurt(b: Body, other: Body, j: float) -> void :
		if b.inv_m == 0.0 or b.proj:
			return
		b.dmg += (j - HURT_MIN) * other.mult

	func explode(c: Vector2, radius: float, power: float) -> void :
		for b: Body in bodies:
			if b.inv_m == 0.0 or b.proj:
				continue
			var d: = b.pos - c
			var dist: = d.length()
			if dist > radius:
				continue
			var f: = 1.0 - dist / radius
			var dir: = d / dist if dist > 0.01 else Vector2(0, -1)
			var dv: = dir * minf(power * f * b.inv_m, 16.0)
			b.vel += dv + Vector2(0, -2.0 * f)
			b.w += (f * 6.0) * (1.0 if dir.x > 0.0 else -1.0)
			b.dmg += (4.0 if b.kind == "crow" else 3.0) * f


	static func collide(a: Body, b: Body) -> Array:
		if a.rad > 0.0 and b.rad > 0.0:
			return _circles(a, b)
		if a.rad > 0.0:
			var cs: = _box_circle(b, a)
			for c: Contact in cs:
				c.n = - c.n
			return cs
		if b.rad > 0.0:
			return _box_circle(a, b)
		return _boxes(a, b)

	static func _circles(a: Body, b: Body) -> Array:
		var d: = b.pos - a.pos
		var dist: = d.length()
		var sep: = dist - a.rad - b.rad
		if sep > 0.0:
			return []
		var c: = Contact.new()
		c.n = d / dist if dist > 1e-06 else Vector2(0, 1)
		c.sep = sep
		c.p = a.pos + c.n * (a.rad + sep * 0.5)
		c.feat = 1
		return [c]

	static func _box_circle(a: Body, b: Body) -> Array:
		var a1: = Vector2(cos(a.rot), sin(a.rot))
		var a2: = Vector2( - a1.y, a1.x)
		var d: = b.pos - a.pos
		var l: = Vector2(a1.dot(d), a2.dot(d))
		var h: = a.half
		var q: = Vector2(clampf(l.x, - h.x, h.x), clampf(l.y, - h.y, h.y))
		var nl: Vector2
		var sep: float
		if absf(l.x) > h.x or absf(l.y) > h.y:
			var diff: = l - q
			var dist: = diff.length()
			if dist > b.rad:
				return []
			nl = diff / dist if dist > 1e-06 else Vector2(0, -1)
			sep = dist - b.rad
		else:
			var dx: = h.x - absf(l.x)
			var dy: = h.y - absf(l.y)
			if dx < dy:
				nl = Vector2(1.0 if l.x >= 0.0 else -1.0, 0)
				q = Vector2(nl.x * h.x, l.y)
				sep = - dx - b.rad
			else:
				nl = Vector2(0, 1.0 if l.y >= 0.0 else -1.0)
				q = Vector2(l.x, nl.y * h.y)
				sep = - dy - b.rad
		var c: = Contact.new()
		c.n = a1 * nl.x + a2 * nl.y
		c.sep = sep
		c.p = a.pos + a1 * q.x + a2 * q.y + c.n * (sep * 0.5)
		c.feat = 1
		return [c]

	static func _clip(vin: Array, n: Vector2, off: float, edge: int) -> Array:
		var out: = []
		var v0: Vector2 = vin[0][0]
		var v1: Vector2 = vin[1][0]
		var d0: = n.dot(v0) - off
		var d1: = n.dot(v1) - off
		if d0 <= 0.0:
			out.append(vin[0])
		if d1 <= 0.0:
			out.append(vin[1])
		if d0 * d1 < 0.0:
			var cv: Array
			if d0 > 0.0:
				cv = (vin[0] as Array).duplicate()
				cv[1] = edge
				cv[3] = 0
			else:
				cv = (vin[1] as Array).duplicate()
				cv[2] = edge
				cv[4] = 0
			cv[0] = v0 + (v1 - v0) * (d0 / (d0 - d1))
			out.append(cv)
		return out

	static func _incident(h: Vector2, pos: Vector2, rot: float, n: Vector2) -> Array:
		var c1: = Vector2(cos(rot), sin(rot))
		var c2: = Vector2( - c1.y, c1.x)
		var nl: = - Vector2(c1.dot(n), c2.dot(n))
		var e0: Array
		var e1: Array
		if absf(nl.x) > absf(nl.y):
			if nl.x >= 0.0:
				e0 = [Vector2(h.x, - h.y), 0, 0, 3, 4]
				e1 = [Vector2(h.x, h.y), 0, 0, 4, 1]
			else:
				e0 = [Vector2( - h.x, h.y), 0, 0, 1, 2]
				e1 = [Vector2( - h.x, - h.y), 0, 0, 2, 3]
		else:
			if nl.y >= 0.0:
				e0 = [Vector2(h.x, h.y), 0, 0, 4, 1]
				e1 = [Vector2( - h.x, h.y), 0, 0, 1, 2]
			else:
				e0 = [Vector2( - h.x, - h.y), 0, 0, 2, 3]
				e1 = [Vector2(h.x, - h.y), 0, 0, 3, 4]
		var p0: Vector2 = e0[0]
		var p1: Vector2 = e1[0]
		e0[0] = pos + c1 * p0.x + c2 * p0.y
		e1[0] = pos + c1 * p1.x + c2 * p1.y
		return [e0, e1]

	static func _boxes(a: Body, b: Body) -> Array:
		var ha: = a.half
		var hb: = b.half
		var a1: = Vector2(cos(a.rot), sin(a.rot))
		var a2: = Vector2( - a1.y, a1.x)
		var b1: = Vector2(cos(b.rot), sin(b.rot))
		var b2: = Vector2( - b1.y, b1.x)
		var dp: = b.pos - a.pos
		var da: = Vector2(a1.dot(dp), a2.dot(dp))
		var db: = Vector2(b1.dot(dp), b2.dot(dp))
		var c11: = absf(a1.dot(b1))
		var c21: = absf(a2.dot(b1))
		var c12: = absf(a1.dot(b2))
		var c22: = absf(a2.dot(b2))
		var face_a: = Vector2(absf(da.x) - ha.x - (c11 * hb.x + c12 * hb.y), absf(da.y) - ha.y - (c21 * hb.x + c22 * hb.y))
		if face_a.x > 0.0 or face_a.y > 0.0:
			return []
		var face_b: = Vector2(absf(db.x) - (c11 * ha.x + c21 * ha.y) - hb.x, absf(db.y) - (c12 * ha.x + c22 * ha.y) - hb.y)
		if face_b.x > 0.0 or face_b.y > 0.0:
			return []
		var axis: = 0
		var sep: = face_a.x
		var n: = a1 if da.x > 0.0 else - a1
		if face_a.y > 0.95 * sep + 0.01 * ha.y:
			axis = 1
			sep = face_a.y
			n = a2 if da.y > 0.0 else - a2
		if face_b.x > 0.95 * sep + 0.01 * hb.x:
			axis = 2
			sep = face_b.x
			n = b1 if db.x > 0.0 else - b1
		if face_b.y > 0.95 * sep + 0.01 * hb.y:
			axis = 3
			sep = face_b.y
			n = b2 if db.y > 0.0 else - b2
		var fn: Vector2
		var front: float
		var sn: Vector2
		var neg_s: float
		var pos_s: float
		var neg_e: int
		var pos_e: int
		var inc: Array
		match axis:
			0:
				fn = n
				front = a.pos.dot(fn) + ha.x
				sn = a2
				var side: = a.pos.dot(sn)
				neg_s = - side + ha.y
				pos_s = side + ha.y
				neg_e = 3
				pos_e = 1
				inc = _incident(hb, b.pos, b.rot, fn)
			1:
				fn = n
				front = a.pos.dot(fn) + ha.y
				sn = a1
				var side: = a.pos.dot(sn)
				neg_s = - side + ha.x
				pos_s = side + ha.x
				neg_e = 2
				pos_e = 4
				inc = _incident(hb, b.pos, b.rot, fn)
			2:
				fn = - n
				front = b.pos.dot(fn) + hb.x
				sn = b2
				var side: = b.pos.dot(sn)
				neg_s = - side + hb.y
				pos_s = side + hb.y
				neg_e = 3
				pos_e = 1
				inc = _incident(ha, a.pos, a.rot, fn)
			_:
				fn = - n
				front = b.pos.dot(fn) + hb.y
				sn = b1
				var side: = b.pos.dot(sn)
				neg_s = - side + hb.x
				pos_s = side + hb.x
				neg_e = 2
				pos_e = 4
				inc = _incident(ha, a.pos, a.rot, fn)
		var cp1: = _clip(inc, - sn, neg_s, neg_e)
		if cp1.size() < 2:
			return []
		var cp2: = _clip(cp1, sn, pos_s, pos_e)
		if cp2.size() < 2:
			return []
		var out: = []
		for cv: Array in cp2:
			var v: Vector2 = cv[0]
			var s: = fn.dot(v) - front
			if s <= 0.0:
				var c: = Contact.new()
				c.sep = s
				c.n = n
				c.p = v - fn * s
				var f: Array = [cv[1], cv[2], cv[3], cv[4]]
				if axis >= 2:
					f = [cv[3], cv[4], cv[1], cv[2]]
				c.feat = int(f[0]) | (int(f[1]) << 4) | (int(f[2]) << 8) | (int(f[3]) << 12)
				out.append(c)
		return out



static func build_world(fi: int) -> World:
	var w: = World.new()
	var g: = w.box("ground", Vector2(20, 5), Vector2(120, 10), 0.0, 999.0, 0.8)
	g.setup(0.0)
	var f: Dictionary = FORTS[fi]
	for e: Array in f["b"]:
		var k: String = e[0]
		var x: float = FX + float(e[1])
		var y0: float = e[2]
		if k == "r":
			w.circle("crow", Vector2(x, - (y0 + CROW_R)), CROW_R, 1.1, 1.2, 0.6)
			continue
		var sz: = Vector2(float(e[3]), float(e[4]))
		var m: Dictionary = MAT[k]
		var b: = w.box(k, Vector2(x, - (y0 + sz.y * 0.5)), sz, float(m["dens"]), float(m["hp"]), float(m["fric"]))
		if k == "g":
			b.setup(0.0)
	w.grace = 1.0
	return w


static func settle(w: World, sec: float) -> void :
	for i in int(sec / DT):
		w.step(DT)


static func launch_vel(pull: Vector2) -> Vector2:
	return - pull / PULL_MAX * V_MAX


static func launch(w: World, ammo: String, pull: Vector2) -> Body:
	var a: Dictionary = AMMO[ammo]
	var b: = w.circle(ammo, SLING + pull, float(a["r"]), float(a["dens"]), 999.0, float(a["fric"]))
	b.proj = true
	b.mult = float(a["mult"])
	b.vel = launch_vel(pull)
	w.proj_hit = false
	return b



static func trajectory(start: Vector2, v0: Vector2, steps: int) -> PackedVector2Array:
	var out: = PackedVector2Array()
	var p: = start
	var v: = v0
	for i in steps:
		v.y += World.GRAV * DT
		p += v * DT
		out.append(p)
	return out


static func _touches(b: Body, p: Vector2, r: float) -> bool:
	if not b.bb.grow(r).has_point(p):
		return false
	if b.rad > 0.0:
		return p.distance_to(b.pos) <= b.rad + r
	var a1: = Vector2(cos(b.rot), sin(b.rot))
	var a2: = Vector2( - a1.y, a1.x)
	var d: = p - b.pos
	var l: = Vector2(a1.dot(d), a2.dot(d))
	var q: = Vector2(clampf(l.x, - b.half.x, b.half.x), clampf(l.y, - b.half.y, b.half.y))
	return l.distance_to(q) <= r



static func first_hit(w: World, start: Vector2, v0: Vector2, r: float) -> Array:
	var all: = Rect2()
	var first: = true
	var list: = []
	for b: Body in w.bodies:
		if b.kind == "ground" or b.proj or b.dead:
			continue
		b.update_bb()
		list.append(b)
		all = b.bb if first else all.merge(b.bb)
		first = false
	all = all.grow(r)
	var p: = start
	var v: = v0
	for i in 400:
		v.y += World.GRAV * DT
		p += v * DT
		if p.y > - r:
			return [null, p]
		if p.x > 25.0:
			return [null, p]
		if not first and all.has_point(p):
			for b: Body in list:
				if _touches(b, p, r):
					return [b, p]
	return [null, p]


static func speed_for(start: Vector2, target: Vector2, ang: float) -> float:
	var dx: = target.x - start.x
	var up: = start.y - target.y
	var den: = 2.0 * cos(ang) * cos(ang) * (dx * tan(ang) - up)
	if dx <= 0.0 or den <= 0.0:
		return -1.0
	return sqrt(World.GRAV * dx * dx / den)




static func plan_shot(w: World, ammo: String, jit: Vector2) -> Vector2:
	var crows: = w.crows_alive()
	var r: float = AMMO[ammo]["r"]
	var heavy: bool = ammo == "abobora" or ammo == "porco"
	var best: = Vector2(-1.2, 1.0)
	var best_v: = INF
	for c: Body in crows:
		for k in 30:
			var ang: = deg_to_rad(-4.0 + k * 2.6)
			var dir: = Vector2(cos(ang), - sin(ang))
			var spd: = speed_for(SLING, c.pos, ang)
			if spd <= 0.0:
				continue

			var pull: = - dir * spd / V_MAX * PULL_MAX
			spd = speed_for(SLING + pull, c.pos, ang)
			if spd <= 0.0 or spd > V_MAX:
				continue
			pull = - dir * spd / V_MAX * PULL_MAX
			var hit: = first_hit(w, SLING + pull, dir * spd, r)
			var hp: Vector2 = hit[1]
			var d: = INF
			for c2: Body in crows:
				d = minf(d, hp.distance_to(c2.pos))
			var v: = d
			if hit[0] == null:
				v += 30.0
			elif (hit[0] as Body).kind == "crow":
				v -= 1.0
			elif (hit[0] as Body).kind == "g":
				v += 4.0
			if heavy:
				v += ang * 0.8
			else:
				v += ang * 0.2
			if v < best_v:
				best_v = v
				best = pull
	return best.rotated(jit.x) * (1.0 + jit.y)


static func stars_for(left: int) -> int:
	return clampi(left + 1, 1, 3)


static func rewards_for(won: bool, stars: int, crows_down: int, wood_down: int) -> Dictionary:
	var madeira: = mini(20, wood_down * 2)
	var moedas: = crows_down * 8
	if won:
		madeira += 15 + stars * 8
		moedas += 30 + stars * 20
	return {"madeira": madeira, "moedas": moedas}


static func score_for(won: bool, stars: int, crows_down: int, wood_down: int) -> int:
	return crows_down * 500 + wood_down * 50 + (stars * 1000 if won else 0)



static func play_headless(fi: int, seed_v: int) -> Dictionary:
	var r: = RandomNumberGenerator.new()
	r.seed = seed_v
	var w: = build_world(fi)
	settle(w, 1.0)
	var ammo: Array = FORTS[fi]["ammo"]
	var used: = 0
	for shot in SHOTS:
		if w.crows_alive().is_empty():
			break
		var kind: String = ammo[shot]
		var pull: = plan_shot(w, kind, Vector2(r.randf_range(-0.012, 0.012), r.randf_range(-0.012, 0.012)))
		var b: = launch(w, kind, pull)
		used += 1
		var boomed: = false
		var tt: = 0.0
		var hit_t: = -1.0
		while tt < 7.0:
			w.step(DT)
			tt += DT
			if AMMO[kind].has("boom") and not boomed:
				if w.proj_hit and hit_t < 0.0:
					hit_t = tt
				var near: = false
				for c: Body in w.crows_alive():
					if c.pos.distance_to(b.pos) < 1.0:
						near = true
				if near or (hit_t >= 0.0 and tt - hit_t > 0.05):
					boomed = true
					w.explode(b.pos, 2.8, 9.0)
					w.remove(b)
			if tt > 1.2 and w.dynamic_still():
				break
		if not b.dead:
			w.remove(b)
	var won: = w.crows_alive().is_empty()
	return {"win": won, "used": used, "crows": w.crows_down, "wood": w.wood_down}



var world: World
var fort_i: = 0
var ammo_list: Array = []
var shot_i: = 0
var state: = "aim"
var proj: Body
var pull: = Vector2.ZERO
var dragging: = false
var fly_t: = 0.0
var hit_t: = -1.0
var boomed: = false
var acc: = 0.0
var t: = 0.0
var auto: = false
var auto_t: = 0.0
var won: = false
var end_t: = 0.0
var parts: Array = []
var canvas: Control
var font: Font
var ground_y: = 580.0
var origin: = Vector2.ZERO
var trail: PackedVector2Array = PackedVector2Array()
var sb_panel: StyleBoxFlat
var msg: = ""
var msg_t: = 0.0


func build() -> void :
	font = L.font(800)
	sb_panel = Ui.sbox(Color(1, 0.96, 0.84, 0.94), INK, 16, 3)

	fort_i = clampi(cur_level(), 1, FORTS.size()) - 1 if ctx.has("progress") else absi(int(ctx.get("seed", 7))) % FORTS.size()
	ammo_list = FORTS[fort_i]["ammo"]
	world = build_world(fort_i)
	settle(world, 1.0)
	world.broken.clear()
	canvas = Control.new()
	canvas.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	canvas.mouse_filter = Control.MOUSE_FILTER_STOP
	canvas.clip_contents = true
	canvas.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	canvas.draw.connect(_paint)
	canvas.gui_input.connect(_input)
	body.add_child(canvas)
	set_title("Catapulta de Ovos · Forte %d: %s" % [fort_i + 1, FORTS[fort_i]["name"]])
	_say("Puxe para trás e solte!")
	set_process(true)


func _w2s(p: Vector2) -> Vector2:
	return origin + p * S


func _s2w(p: Vector2) -> Vector2:
	return (p - origin) / S


func _input(ev: InputEvent) -> void :
	if done or auto:
		return
	if ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT:
		if ev.pressed:
			if state == "aim" and _w2s(SLING + pull).distance_to(ev.position) < 80.0:
				dragging = true
				_drag_to(ev.position)
			elif state == "fly" and AMMO[ammo_list[shot_i - 1]].has("boom"):
				_boom()
		elif dragging:
			dragging = false
			if pull.length() > 0.35:
				fire()
			else:
				pull = Vector2.ZERO
	elif ev is InputEventMouseMotion and dragging:
		_drag_to(ev.position)


func _drag_to(sp: Vector2) -> void :
	pull = (_s2w(sp) - SLING).limit_length(PULL_MAX)


func fire() -> void :
	if state != "aim" or shot_i >= SHOTS:
		return
	var kind: String = ammo_list[shot_i]
	proj = launch(world, kind, pull)
	shot_i += 1
	pull = Vector2.ZERO
	state = "fly"
	fly_t = 0.0
	hit_t = -1.0
	boomed = false
	trail = PackedVector2Array()
	if AMMO[kind].has("boom"):
		_say("Toque para explodir!")


func _boom() -> void :
	if boomed or proj == null or proj.dead:
		return
	boomed = true
	var c: = proj.pos
	world.explode(c, 2.8, 9.0)
	world.remove(proj)
	for i in 26:
		var a: = randf() * TAU
		parts.append({"k": "feather", "p": _w2s(c), "v": Vector2(cos(a), sin(a)) * randf_range(120, 420), "life": 1.2, "max": 1.2, "r": randf() * TAU})
	parts.append({"k": "ring", "p": _w2s(c), "v": Vector2.ZERO, "life": 0.4, "max": 0.4, "r": 0.0})


func _say(s: String) -> void :
	msg = s
	msg_t = 2.2


func _process(dt: float) -> void :
	if done or canvas == null:
		return
	dt = minf(dt, 0.05)
	t += dt
	msg_t -= dt
	if auto:
		auto_t += dt
	acc += dt
	var n: = 0
	while acc >= DT and n < 4:
		world.step(DT)
		acc -= DT
		n += 1
	if n == 4:
		acc = 0.0
	_after_physics(dt)
	_tick_parts(dt)
	canvas.queue_redraw()


func _after_physics(dt: float) -> void :
	for b: Body in world.broken:
		var p: = _w2s(b.pos)
		if b.kind == "crow":
			for i in 12:
				var a: = randf() * TAU
				parts.append({"k": "black", "p": p, "v": Vector2(cos(a), sin(a)) * randf_range(80, 260), "life": 1.0, "max": 1.0, "r": randf() * TAU})
			parts.append({"k": "puff", "p": p, "v": Vector2(0, -20), "life": 0.5, "max": 0.5, "r": 0.0})
			parts.append({"k": "text", "p": p + Vector2(0, -30), "v": Vector2(0, -60), "life": 1.1, "max": 1.1, "r": 0.0, "txt": "500"})
		else:
			var col: = Color(0.85, 0.6, 0.32) if b.kind == "w" else (Color(0.62, 0.64, 0.68) if b.kind == "s" else Color(0.78, 0.52, 0.25))
			for i in 8:
				var a: = randf() * TAU
				parts.append({"k": "chip", "p": p + Vector2(randf_range(-1, 1), randf_range(-1, 1)) * b.half * S, "v": Vector2(cos(a), sin(a) - 0.8) * randf_range(80, 240), "life": 0.9, "max": 0.9, "r": randf() * TAU, "c": col})
			parts.append({"k": "puff", "p": p, "v": Vector2(0, -20), "life": 0.5, "max": 0.5, "r": 0.0})
	world.broken.clear()
	match state:
		"fly":
			fly_t += dt
			if proj != null and not proj.dead:
				if trail.is_empty() or trail[trail.size() - 1].distance_to(proj.pos) > 0.5:
					if not world.proj_hit:
						trail.append(proj.pos)
				if proj.pos.x > 24.5 or proj.pos.x < -4.0:
					world.remove(proj)
			var kind: String = ammo_list[shot_i - 1]
			if AMMO[kind].has("boom") and not boomed and proj != null and not proj.dead:
				if world.proj_hit and hit_t < 0.0:
					hit_t = fly_t
				if hit_t >= 0.0 and fly_t - hit_t > 0.05:
					_boom()
				elif auto:
					for c: Body in world.crows_alive():
						if c.pos.distance_to(proj.pos) < 1.0:
							_boom()
							break
			if world.crows_alive().is_empty() and fly_t > 0.6:
				_end(true)
			elif (fly_t > 1.2 and world.dynamic_still()) or fly_t > 7.0:
				if proj != null and not proj.dead:
					var pp: = proj.pos
					world.remove(proj)
					parts.append({"k": "puff", "p": _w2s(pp), "v": Vector2(0, -20), "life": 0.5, "max": 0.5, "r": 0.0})
				proj = null
				if world.crows_alive().is_empty():
					_end(true)
				elif shot_i >= SHOTS:
					_end(false)
				else:
					state = "aim"
					if AMMO[ammo_list[shot_i]].has("boom"):
						_say("A galinha do Imperador explode em penas!")
					elif ammo_list[shot_i] == "porco":
						_say("O porco rola e empurra tudo!")
					elif ammo_list[shot_i] == "abobora":
						_say("Abóbora: pesada, derruba paredes!")
		"end":
			end_t -= dt
			if end_t <= 0.0:
				var left: = SHOTS - shot_i
				var stars: = stars_for(left) if won else 0
				finish(won, rewards_for(won, stars, world.crows_down, world.wood_down), score_for(won, stars, world.crows_down, world.wood_down), {"stars": stars})


func _end(w: bool) -> void :
	if state == "end":
		return
	won = w
	state = "end"
	end_t = 2.0
	if won:
		for i in 50:
			var c: Color = [Ui.GOLD, Ui.RED, Ui.BLUE, Ui.GREEN, Color.WHITE][i % 5]
			parts.append({"k": "confetti", "p": Vector2(canvas.size.x * 0.5 + randf_range(-300, 300), 200), "v": Vector2(randf_range(-300, 300), randf_range(-500, -150)), "life": 2.0, "max": 2.0, "r": randf() * TAU, "c": c})


func autoplay() -> void :
	auto = true
	await wait(0.6)
	while not done and is_inside_tree():
		if state == "aim" and auto_t < AUTO_LIMIT:
			var kind: String = ammo_list[shot_i]
			var target: = plan_shot(world, kind, Vector2(rng.randf_range(-0.012, 0.012), rng.randf_range(-0.012, 0.012)))

			for k in 20:
				pull = target * ((k + 1) / 20.0)
				await get_tree().process_frame
				if done:
					return
			await wait(0.25)
			if done:
				return
			fire()
		elif state == "aim":
			_end(false)
		await get_tree().process_frame



func _tick_parts(dt: float) -> void :
	var keep: = []
	for p: Dictionary in parts:
		p["life"] = float(p["life"]) - dt
		if float(p["life"]) <= 0.0:
			continue
		var v: Vector2 = p["v"]
		if p["k"] in ["feather", "black", "confetti"]:
			v.y += 220.0 * dt
			v *= 0.97
		elif p["k"] == "chip":
			v.y += 700.0 * dt
		p["v"] = v
		p["p"] = (p["p"] as Vector2) + v * dt
		p["r"] = float(p["r"]) + dt * 5.0
		keep.append(p)
	parts = keep



func _txt(center: Vector2, s: String, size: int, col: Color, outline: = 8) -> void :
	var w: = font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var p: = center + Vector2( - w * 0.5, size * 0.35)
	if outline > 0:
		canvas.draw_string_outline(font, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, outline, INK)
	canvas.draw_string(font, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, col)


func _paint() -> void :
	var sz: = canvas.size
	if sz.x < 50.0:
		return
	ground_y = sz.y - 60.0
	origin = Vector2(8.0, ground_y)
	_backdrop(sz)
	_sling_back()
	_ammo_queue()
	for b: Body in world.bodies:
		if b.kind == "ground" or b.proj:
			continue
		if b.rad > 0.0:
			_crow(b)
		else:
			_block(b)
	if trail.size() > 1:
		for i in trail.size():
			canvas.draw_circle(_w2s(trail[i]), 3.5, Color(1, 1, 1, 0.75))
	if proj != null and not proj.dead:
		_ammo(proj.kind, _w2s(proj.pos), proj.rot, 1.0)
	_sling_front()
	_parts_draw()
	_hud(sz)


func _backdrop(sz: Vector2) -> void :
	var bg: = SPR.tex("catapulta", "fundo")
	if bg != null:
		# céu + morros em textura (cobre a área acima do chão, ancorada embaixo)
		var ts: = bg.get_size()
		var area: = Vector2(sz.x, ground_y + 4.0)
		var k: = maxf(area.x / ts.x, area.y / ts.y)
		var src: = Rect2(Vector2.ZERO, area / k)
		src.position = Vector2((ts.x - src.size.x) * 0.5, ts.y - src.size.y)
		canvas.draw_texture_rect_region(bg, Rect2(Vector2.ZERO, area), src)
	else:
		_sky_hills(sz)
	var sun0: = Vector2(sz.x - 120, 70)
	canvas.draw_circle(sun0, 60, Color(1, 0.95, 0.6, 0.3))
	canvas.draw_circle(sun0, 40, INK)
	canvas.draw_circle(sun0, 37, Color(1.0, 0.86, 0.3))
	canvas.draw_circle(sun0 + Vector2(-10, -10), 12, Color(1, 1, 0.85))
	for c in 4:
		var x: = fmod(c * 340.0 + t * 10.0 + 260.0, sz.x + 300.0) - 150.0
		var y: = 60.0 + (c % 2) * 50.0
		for pass_i in 2:
			for b: Vector3 in [Vector3(0, 0, 22), Vector3(26, -9, 26), Vector3(54, 0, 21), Vector3(27, 7, 20)]:
				canvas.draw_circle(Vector2(x + b.x, y + b.y), b.z + (2.5 if pass_i == 0 else 0.0), Color(0.48, 0.62, 0.82) if pass_i == 0 else Color.WHITE)
	_ground_strip(sz)


func _sky_hills(sz: Vector2) -> void :
	canvas.draw_polygon(PackedVector2Array([Vector2(0, 0), Vector2(sz.x, 0), Vector2(sz.x, ground_y), Vector2(0, ground_y)]), 
		PackedColorArray([Color(0.42, 0.72, 1.0), Color(0.42, 0.72, 1.0), Color(0.85, 0.95, 1.0), Color(0.85, 0.95, 1.0)]))

	for layer in 2:
		var pts: = PackedVector2Array()
		var col: = Color(0.5, 0.75, 0.45) if layer == 0 else Color(0.4, 0.68, 0.35)
		pts.append(Vector2(0, ground_y))
		for i in 41:
			var x: = i * sz.x / 40.0
			pts.append(Vector2(x, minf(ground_y - 6.0, ground_y - 90.0 + layer * 30.0 - sin(i * 0.5 + layer * 1.7) * 24.0 - sin(i * 0.17 + layer) * 26.0)))
		pts.append(Vector2(sz.x, ground_y))
		canvas.draw_colored_polygon(pts, col)
		canvas.draw_polyline(pts.slice(1, pts.size() - 1), col.darkened(0.35), 2.5)


func _ground_strip(sz: Vector2) -> void :
	canvas.draw_rect(Rect2(0, ground_y, sz.x, sz.y - ground_y), Color(0.55, 0.38, 0.22))
	canvas.draw_rect(Rect2(0, ground_y, sz.x, 16), Color(0.38, 0.7, 0.28))
	canvas.draw_line(Vector2(0, ground_y), Vector2(sz.x, ground_y), INK, 3.0)
	canvas.draw_line(Vector2(0, ground_y + 16), Vector2(sz.x, ground_y + 16), Color(0.25, 0.45, 0.18), 2.0)
	for i in 64:
		var x: = i * 21.0 + 6.0
		canvas.draw_line(Vector2(x, ground_y + 1), Vector2(x + 4, ground_y - 7 - (i % 3) * 2), Color(0.3, 0.6, 0.22), 3.0)
	for i in 30:
		var p: = Vector2(fmod(i * 97.0, sz.x), ground_y + 28 + (i % 3) * 10)
		canvas.draw_circle(p, 4 + (i % 2) * 2, Color(0.47, 0.32, 0.18))


func _fork_pts() -> Array:
	var base: = _w2s(Vector2(SLING.x, 0))
	var top: = _w2s(SLING)
	return [base, top + Vector2(0, 26), top + Vector2(-20, -6), top + Vector2(18, -4)]


func _sling_back() -> void :
	var f: = _fork_pts()
	var sl: = SPR.tex("catapulta", "estilingue")
	if sl != null:
		# forquilha inteira em sprite (as pontas ficam perto de f[2] e f[3])
		var h: = (f[0] as Vector2).y - (f[2] as Vector2).y + 14.0
		SPR.draw(canvas, sl, (f[0] as Vector2) + Vector2(0, 4), h)
	else:
		canvas.draw_line(f[1], f[3], INK, 15)
		canvas.draw_line(f[1], f[3], Color(0.6, 0.38, 0.2), 10)
	if state == "aim":
		var p: = _w2s(SLING + pull)
		canvas.draw_line(f[3], p, Color(0.45, 0.1, 0.1), 7)


func _sling_front() -> void :
	var f: = _fork_pts()
	if SPR.tex("catapulta", "estilingue") == null:
		canvas.draw_line(f[0], f[1], INK, 20)
		canvas.draw_line(f[0], f[1], Color(0.66, 0.42, 0.22), 14)
		canvas.draw_line(f[1], f[2], INK, 15)
		canvas.draw_line(f[1], f[2], Color(0.7, 0.46, 0.25), 10)
		canvas.draw_line(f[0] + Vector2(-3, 0), f[1] + Vector2(-3, 0), Color(0.85, 0.62, 0.38), 3)
	if state == "aim" and shot_i < SHOTS:
		var p: = _w2s(SLING + pull)
		var kind: String = ammo_list[shot_i]
		_ammo(kind, p, 0.0, 1.0)
		canvas.draw_line(f[2], p, Color(0.55, 0.12, 0.12), 7)
		canvas.draw_rect(Rect2(p - Vector2(8, -6), Vector2(16, 10)), Color(0.4, 0.22, 0.12))
		if pull.length() > 0.2:
			var pts: = trajectory(SLING + pull, launch_vel(pull), 90)
			for i in range(2, pts.size(), 4):
				var q: = _w2s(pts[i])
				if pts[i].y > 0.0:
					break
				var r: = 5.5 - i * 0.03
				canvas.draw_circle(q, r + 1.5, Color(0.2, 0.1, 0.07, 0.6))
				canvas.draw_circle(q, r, Color.WHITE)


func _ammo_queue() -> void :
	var x: = SLING.x - 1.2
	for i in range(shot_i + 1, SHOTS):
		var kind: String = ammo_list[i]
		var r: float = AMMO[kind]["r"]
		_ammo(kind, _w2s(Vector2(x, - r)), 0.0, 1.0)
		x -= 0.95


func _ammo(kind: String, p: Vector2, rot: float, sc: float) -> void :
	var r: float = float(AMMO[kind]["r"]) * S * sc
	canvas.draw_set_transform(p, rot, Vector2.ONE)
	var sp: = SPR.tex("catapulta", kind)
	if sp != null:
		var top: = 1.55 if kind == "galinha" else 1.2
		SPR.draw_fit(canvas, sp, Rect2(- r * 1.25, - r * top, r * 2.5, r * (top + 1.15)))
		canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		return
	match kind:
		"ovo":
			canvas.draw_set_transform(p, rot, Vector2(0.86, 1.08))
			canvas.draw_circle(Vector2.ZERO, r + 2.5, INK)
			canvas.draw_circle(Vector2.ZERO, r, Color(1, 0.98, 0.92))
			canvas.draw_circle(Vector2(r * 0.15, r * 0.25), r * 0.7, Color(0.94, 0.9, 0.82))
			canvas.draw_circle(Vector2( - r * 0.35, - r * 0.4), r * 0.25, Color.WHITE)

			canvas.draw_circle(Vector2(r * 0.15, - r * 0.1), r * 0.12, INK)
			canvas.draw_circle(Vector2(r * 0.5, - r * 0.1), r * 0.12, INK)
		"abobora":
			canvas.draw_circle(Vector2.ZERO, r + 2.5, INK)
			canvas.draw_circle(Vector2.ZERO, r, Color(0.98, 0.55, 0.12))
			for k in [-0.5, 0.0, 0.5]:
				canvas.draw_arc(Vector2(r * k, 0), r * (1.0 - absf(k) * 0.6), PI * 0.5 - 1.2, PI * 0.5 + 1.2, 10, Color(0.8, 0.38, 0.06), 2.5)
			canvas.draw_circle(Vector2( - r * 0.35, - r * 0.4), r * 0.22, Color(1, 0.8, 0.5))
			canvas.draw_rect(Rect2( - r * 0.12 - 2, - r * 1.25 - 2, r * 0.24 + 4, r * 0.4 + 4), INK)
			canvas.draw_rect(Rect2( - r * 0.12, - r * 1.25, r * 0.24, r * 0.4), Color(0.35, 0.55, 0.2))
		"porco":
			for e in [-1, 1]:
				var ear: = PackedVector2Array([Vector2(e * r * 0.2, - r * 0.8), Vector2(e * r * 0.75, - r * 0.65), Vector2(e * r * 0.6, - r * 1.2)])
				canvas.draw_colored_polygon(ear, Color(0.95, 0.55, 0.62))
				ear.append(ear[0])
				canvas.draw_polyline(ear, INK, 2.0)
			canvas.draw_circle(Vector2.ZERO, r + 2.5, INK)
			canvas.draw_circle(Vector2.ZERO, r, Color(1.0, 0.7, 0.75))
			canvas.draw_circle(Vector2( - r * 0.35, - r * 0.4), r * 0.22, Color(1, 0.88, 0.9))
			canvas.draw_set_transform(p + Vector2(r * 0.35, r * 0.12).rotated(rot), rot, Vector2(1.0, 0.75))
			canvas.draw_circle(Vector2.ZERO, r * 0.36 + 2, INK)
			canvas.draw_circle(Vector2.ZERO, r * 0.36, Color(0.95, 0.5, 0.58))
			canvas.draw_circle(Vector2( - r * 0.12, 0), r * 0.07, INK)
			canvas.draw_circle(Vector2(r * 0.12, 0), r * 0.07, INK)
			canvas.draw_set_transform(p, rot, Vector2.ONE)
			canvas.draw_circle(Vector2( - r * 0.05, - r * 0.3), r * 0.1, INK)
			canvas.draw_circle(Vector2(r * 0.4, - r * 0.35), r * 0.1, INK)
		"galinha":
			for k in 3:
				canvas.draw_circle(Vector2((k - 1) * r * 0.3, - r * 0.95), r * 0.22 + 2, INK)
			canvas.draw_circle(Vector2( - r * 0.95, - r * 0.2), r * 0.4 + 2, INK)
			canvas.draw_circle(Vector2.ZERO, r + 2.5, INK)
			for k in 3:
				canvas.draw_circle(Vector2((k - 1) * r * 0.3, - r * 0.95), r * 0.22, Color(0.92, 0.15, 0.15))
			canvas.draw_circle(Vector2( - r * 0.95, - r * 0.2), r * 0.4, Color(0.92, 0.92, 0.96))
			canvas.draw_circle(Vector2.ZERO, r, Color.WHITE)
			canvas.draw_circle(Vector2( - r * 0.1, r * 0.3), r * 0.55, Color(0.9, 0.9, 0.95))
			var bk: = PackedVector2Array([Vector2(r * 0.8, - r * 0.2), Vector2(r * 1.35, 0), Vector2(r * 0.8, r * 0.2)])
			canvas.draw_colored_polygon(bk, Color(1, 0.65, 0.1))
			canvas.draw_circle(Vector2(r * 0.4, - r * 0.3), r * 0.13, INK)

			var cr: = PackedVector2Array([Vector2( - r * 0.45, - r * 1.05), Vector2( - r * 0.5, - r * 1.55), Vector2( - r * 0.2, - r * 1.3), Vector2(0, - r * 1.65), 
				Vector2(r * 0.2, - r * 1.3), Vector2(r * 0.5, - r * 1.55), Vector2(r * 0.45, - r * 1.05)])
			canvas.draw_colored_polygon(cr, Ui.GOLD)
			cr.append(cr[0])
			canvas.draw_polyline(cr, INK, 2.0)
	canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _block(b: Body) -> void :
	var p: = _w2s(b.pos)
	var h: = b.half * S
	canvas.draw_set_transform(p, b.rot, Vector2.ONE)
	var r: = Rect2( - h, h * 2.0)
	canvas.draw_rect(r.grow(2.5), INK)
	var hurt: = clampf(b.dmg / b.hp, 0.0, 1.0)
	var bt: = SPR.tex("catapulta", BLOCO_IA.get(b.kind, ""))
	if bt != null:
		# textura repetida (tile) numa escala que acompanha o lado menor do bloco
		var k: = clampf(minf(h.x, h.y) * 2.0 / bt.get_height(), 0.35, 1.0)
		canvas.draw_set_transform(p, b.rot, Vector2(k, k))
		canvas.draw_texture_rect(bt, Rect2(r.position / k, r.size / k), true)
		canvas.draw_set_transform(p, b.rot, Vector2.ONE)
	match "" if bt != null else b.kind:
		"w":
			canvas.draw_rect(r, Color(0.86, 0.6, 0.32))
			var horiz: = h.x > h.y
			var n: = 3
			for k in n:
				var f: = (k + 1.0) / (n + 1.0)
				if horiz:
					var y: = - h.y + 2.0 * h.y * f
					canvas.draw_line(Vector2( - h.x + 4, y), Vector2(h.x - 4, y), Color(0.7, 0.45, 0.22), 1.5)
				else:
					var x: = - h.x + 2.0 * h.x * f
					canvas.draw_line(Vector2(x, - h.y + 4), Vector2(x, h.y - 4), Color(0.7, 0.45, 0.22), 1.5)
			canvas.draw_rect(Rect2( - h + Vector2(2, 2), Vector2(h.x * 2 - 4, minf(5.0, h.y))), Color(1, 0.8, 0.52))
			canvas.draw_circle(Vector2(h.x * 0.4, 0), minf(h.x, h.y) * 0.3, Color(0.65, 0.4, 0.2))
		"c":
			canvas.draw_rect(r, Color(0.76, 0.5, 0.24))
			var inr: = r.grow(-6)
			canvas.draw_rect(inr, Color(0.86, 0.6, 0.32))
			canvas.draw_line(inr.position, inr.end, Color(0.62, 0.38, 0.17), 6)
			canvas.draw_rect(inr, Color(0.55, 0.33, 0.15), false, 2.0)
			canvas.draw_rect(Rect2( - h + Vector2(2, 2), Vector2(h.x * 2 - 4, 4)), Color(1, 0.8, 0.52))
		"s":
			canvas.draw_rect(r, Color(0.64, 0.66, 0.7))
			canvas.draw_rect(Rect2( - h + Vector2(2, 2), Vector2(h.x * 2 - 4, h.y * 0.35)), Color(0.76, 0.78, 0.82))
			canvas.draw_circle(Vector2(h.x * 0.35, h.y * 0.3), h.x * 0.18, Color(0.55, 0.57, 0.62))
			canvas.draw_circle(Vector2( - h.x * 0.4, h.y * 0.45), h.x * 0.1, Color(0.55, 0.57, 0.62))
		"g":
			canvas.draw_rect(r, Color(0.48, 0.44, 0.47))
			var rows: = maxi(1, int(h.y * 2.0 / 22.0))
			for k in rows:
				var y: = - h.y + (k + 1) * h.y * 2.0 / (rows + 1)
				canvas.draw_line(Vector2( - h.x, y), Vector2(h.x, y), Color(0.36, 0.33, 0.36), 2.0)
				var off: = 0.0 if k % 2 == 0 else 22.0
				var x: = - h.x + off + 22.0
				while x < h.x:
					canvas.draw_line(Vector2(x, y - h.y * 2.0 / (rows + 1)), Vector2(x, y), Color(0.36, 0.33, 0.36), 2.0)
					x += 44.0
			canvas.draw_rect(Rect2( - h + Vector2(2, 2), Vector2(h.x * 2 - 4, 6)), Color(0.6, 0.56, 0.6))
	if hurt > 0.3:
		var c: = Color(0.2, 0.1, 0.07, 0.8)
		canvas.draw_polyline(PackedVector2Array([Vector2( - h.x * 0.2, - h.y), Vector2(0, - h.y * 0.3), Vector2( - h.x * 0.3, h.y * 0.1), Vector2(h.x * 0.1, h.y * 0.6)]), c, 2.0)
		if hurt > 0.6:
			canvas.draw_polyline(PackedVector2Array([Vector2(h.x, - h.y * 0.2), Vector2(h.x * 0.4, 0), Vector2(h.x * 0.5, h.y * 0.5)]), c, 2.0)
	canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _crow(b: Body) -> void :
	var p: = _w2s(b.pos)
	var r: = b.rad * S
	canvas.draw_set_transform(p, b.rot * 0.3, Vector2.ONE)
	var cw: = SPR.tex("catapulta", "corvo")
	if cw != null:
		SPR.draw_fit(canvas, cw, Rect2(- r * 1.45, - r * 1.5, r * 2.9, r * 2.7))
		if b.dmg > b.hp * 0.4:
			canvas.draw_line(Vector2(r * 0.1, - r * 1.1), Vector2(r * 0.35, - r * 0.75), INK, 2.5)
		canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		return

	var tail: = PackedVector2Array([Vector2(r * 0.6, 0), Vector2(r * 1.45, - r * 0.25), Vector2(r * 1.35, r * 0.25)])
	canvas.draw_colored_polygon(tail, Color(0.2, 0.18, 0.3))
	tail.append(tail[0])
	canvas.draw_polyline(tail, INK, 2.0)
	canvas.draw_circle(Vector2.ZERO, r + 2.5, INK)
	canvas.draw_circle(Vector2.ZERO, r, Color(0.26, 0.23, 0.38))
	canvas.draw_circle(Vector2(r * 0.1, r * 0.4), r * 0.5, Color(0.4, 0.38, 0.53))
	canvas.draw_circle(Vector2( - r * 0.2, - r * 0.55), r * 0.2, Color(1, 1, 1, 0.25))

	var e: = Vector2( - r * 0.3, - r * 0.2)
	canvas.draw_circle(e, r * 0.3, Color.WHITE)
	canvas.draw_circle(e + Vector2( - r * 0.1, 0.03 * r), r * 0.15, INK)
	canvas.draw_line(e + Vector2( - r * 0.4, - r * 0.42), e + Vector2(r * 0.3, - r * 0.22), INK, 3.0)
	var bk: = PackedVector2Array([Vector2( - r * 0.6, 0), Vector2( - r * 1.3, r * 0.15), Vector2( - r * 0.55, r * 0.35)])
	canvas.draw_colored_polygon(bk, Color(1, 0.65, 0.12))
	bk.append(bk[0])
	canvas.draw_polyline(bk, INK, 2.0)

	var hel: = PackedVector2Array()
	for k in 9:
		var a: = PI + k * PI / 8.0
		hel.append(Vector2(cos(a) * r * 0.75, - r * 0.55 + sin(a) * r * 0.55))
	canvas.draw_colored_polygon(hel, Color(0.7, 0.72, 0.78))
	hel.append(hel[0])
	canvas.draw_polyline(hel, INK, 2.0)
	if b.dmg > b.hp * 0.4:
		canvas.draw_line(Vector2(r * 0.1, - r * 0.9), Vector2(r * 0.35, - r * 0.6), INK, 2.0)
	canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _parts_draw() -> void :
	for p: Dictionary in parts:
		var a: float = float(p["life"]) / float(p["max"])
		var pos: Vector2 = p["p"]
		match p["k"]:
			"puff":
				canvas.draw_circle(pos, 14.0 + (1.0 - a) * 30.0, Color(1, 1, 1, a * 0.8))
				canvas.draw_arc(pos, 14.0 + (1.0 - a) * 30.0, 0, TAU, 18, Color(0.2, 0.1, 0.07, a * 0.4), 2.0)
			"ring":
				canvas.draw_arc(pos, 20.0 + (1.0 - a) * 110.0, 0, TAU, 32, Color(1, 0.9, 0.5, a), 8.0)
			"feather", "black":
				var col: = Color(1, 1, 1, a) if p["k"] == "feather" else Color(0.22, 0.2, 0.3, a)
				canvas.draw_set_transform(pos, float(p["r"]), Vector2(1.0, 0.4))
				canvas.draw_circle(Vector2.ZERO, 9.0, Color(0.2, 0.1, 0.07, a))
				canvas.draw_circle(Vector2.ZERO, 7.5, col)
				canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			"chip":
				var c: Color = p["c"]
				canvas.draw_set_transform(pos, float(p["r"]), Vector2.ONE)
				canvas.draw_rect(Rect2(-7, -3, 14, 6), INK)
				canvas.draw_rect(Rect2(-5.5, -1.5, 11, 3), c)
				canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			"confetti":
				var cc: Color = p["c"]
				canvas.draw_set_transform(pos, float(p["r"]), Vector2(1.0, 0.5))
				canvas.draw_rect(Rect2(-6, -4, 12, 8), cc)
				canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			"text":
				_txt(pos, p["txt"], 30, Ui.GOLD, 7)


func _hud(sz: Vector2) -> void :
	var pr: = Rect2(18, 14, 330, 86)
	canvas.draw_style_box(sb_panel, pr)
	_txt(Vector2(pr.position.x + 165, pr.position.y + 22), "Forte %d · %s" % [fort_i + 1, FORTS[fort_i]["name"]], 20, INK, 0)
	_txt(Vector2(pr.position.x + 60, pr.position.y + 58), "Tiros: %d" % (SHOTS - shot_i), 20, INK, 0)
	var crows: = world.crows_alive().size()
	_txt(Vector2(pr.position.x + 210, pr.position.y + 58), "Corvos: %d" % crows, 20, INK, 0)
	if msg_t > 0.0 and state != "end":
		var c: = Color(1, 1, 1, clampf(msg_t, 0.0, 1.0))
		_txt(Vector2(sz.x * 0.5, 60), msg, 34, c, 9)
	if state == "end":
		var title: = "Forte derrubado!" if won else "Os corvos resistiram..."
		_txt(Vector2(sz.x * 0.5, sz.y * 0.33), title, 56, Ui.GOLD if won else Color.WHITE, 12)
		if won:
			var stars: = stars_for(SHOTS - shot_i)
			for i in 3:
				_star(Vector2(sz.x * 0.5 + (i - 1) * 90, sz.y * 0.33 + 80), 36.0, i < stars)


func _star(c: Vector2, r: float, on: bool) -> void :
	var pts: = PackedVector2Array()
	for i in 10:
		var a: = - PI * 0.5 + i * PI / 5.0
		var rr: = r if i % 2 == 0 else r * 0.45
		pts.append(c + Vector2(cos(a), sin(a)) * rr)
	canvas.draw_colored_polygon(pts, Ui.GOLD if on else Color(0.5, 0.45, 0.4))
	pts.append(pts[0])
	canvas.draw_polyline(pts, INK, 4.0)
	if on:
		canvas.draw_circle(c + Vector2( - r * 0.15, - r * 0.2), r * 0.15, Color(1, 1, 0.85))
