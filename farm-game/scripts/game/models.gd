extends RefCounted



const L = preload("res://scripts/lib.gd")
const Props = preload("res://scripts/props.gd")
const D = preload("res://scripts/game/data.gd")

const WOOD: = Color(0.66, 0.44, 0.26)
const DARKWOOD: = Color(0.42, 0.27, 0.17)
const CREAM: = Color(0.98, 0.93, 0.8)
const RED: = Color(0.86, 0.2, 0.17)
const GOLD: = Color(1.0, 0.78, 0.15)
const LEAF: = Color(0.36, 0.72, 0.25)
const SOIL: = Color(0.5, 0.32, 0.2)
const STRAW: = Color(0.98, 0.82, 0.3)
const STONE: = Color(0.74, 0.72, 0.76)


static func planks(c: = WOOD, s: = 2.0) -> ShaderMaterial:
	return L.mat(c, {"p": L.P_PLANKS, "c2": c.darkened(0.4), "s": s})



static func make(kind: String, level: = 1, mask: = 0, era: = 1) -> Node3D:
	var m: = _make(kind, level, mask)
	if kind in D.UPGRADABLE and level > 1:
		dress(m, kind, level)
	if era >= 2 and D.ITEMS[kind]["cat"] == "build" and not kind in ["canteiro", "palacio", "cabana", "mural", "posto"]:
		restyle(m)
	return m





static func dress(root: Node3D, kind: String, level: int) -> void :
	var size: Array = D.ITEMS[kind]["size"]
	var w: float = size[0]
	var d: float = size[1]
	var top: = 0.0
	for n: Node in root.find_children("*", "MeshInstance3D", true, false):
		var mi: = n as MeshInstance3D
		if mi.mesh != null:
			var xf: = mi.transform
			var p: = mi.get_parent()
			while p != root and p is Node3D:
				xf = (p as Node3D).transform * xf
				p = p.get_parent()
			top = max(top, (xf * mi.mesh.get_aabb()).end.y)
	var gold: = L.mat(GOLD, {"gloss": 1.0, "rim": 0.6})
	var stone: = L.mat(STONE, {"p": L.P_BRICKS, "c2": Color(0.5, 0.48, 0.55), "s": 2.4})
	var flat: bool = kind == "canteiro"
	if not flat:

		L.part(root, L.rbox(Vector3(w - 0.12, 0.1 if level == 2 else 0.16, d - 0.12), 0.05), stone, Vector3(0, 0.03 if level == 2 else 0.05, 0))

	for sx in [-1, 1]:
		for sz in [-1, 1]:
			var cp: = Vector3(sx * (w * 0.5 - 0.12), 0, sz * (d * 0.5 - 0.12))
			if level == 2:
				L.part(root, L.cyl(0.05, 0.06, 0.34, 6), planks(DARKWOOD, 5.0), cp + Vector3(0, 0.17, 0))
			else:
				L.part(root, L.cyl(0.06, 0.08, 0.5, 8), stone, cp + Vector3(0, 0.25, 0))
				L.part(root, L.sph(0.09, 8), gold, cp + Vector3(0, 0.54, 0))

	var fp: = Vector3( - (w * 0.5 - 0.12), 0, - (d * 0.5 - 0.12))
	var fh: float = max(1.3, top * 0.75) if not flat else 1.1
	L.part(root, L.cyl(0.025, 0.03, fh, 6), L.mat(DARKWOOD), fp + Vector3(0, fh * 0.5, 0))
	L.part(root, L.cloth(0.5, 0.3), L.mat(Color(0.3, 0.75, 0.35) if level == 2 else GOLD, {"flag": 0.25, "foff": 0.2}), fp + Vector3(0.27, fh - 0.2, 0))
	if level == 2:

		var lp: = Vector3(w * 0.5 - 0.12, 0, d * 0.5 - 0.12)
		L.part(root, L.cyl(0.025, 0.03, 0.75, 6), L.mat(Color(0.25, 0.25, 0.3)), lp + Vector3(0, 0.38, 0))
		L.part(root, L.sph(0.1, 8), L.mat(Color(1.0, 0.85, 0.4), {"emit": 0.9}), lp + Vector3(0, 0.82, 0))
	elif not flat:

		var vane: = Props.anim(root, Vector3(0, top, 0), "sway", 0.8, 0.5)
		L.part(vane, L.cyl(0.02, 0.02, 0.4, 5), gold, Vector3(0, 0.2, 0))
		L.part(vane, L.sph(0.13, 8), gold, Vector3(0, 0.46, 0), Vector3.ZERO, Vector3(1.4, 1.0, 0.5))
		L.part(vane, L.sph(0.07, 8), gold, Vector3(0.16, 0.56, 0))
		L.part(vane, L.sph(0.05, 6), L.mat(RED), Vector3(0.17, 0.64, 0), Vector3.ZERO, Vector3(1.0, 1.0, 0.5))
		L.part(vane, L.sph(0.1, 6), gold, Vector3(-0.2, 0.52, 0), Vector3(0, 0, 40), Vector3(1.4, 0.5, 0.3))
	else:

		L.part(root, L.lathe([Vector2(0.0, 0.0), Vector2(0.12, 0.0), Vector2(0.13, 0.2), Vector2(0.0, 0.2)], 8), gold, Vector3(w * 0.5 - 0.2, 0.2, d * 0.5 - 0.2))
		L.part(root, L.cyl(0.02, 0.03, 0.22, 5), gold, Vector3(w * 0.5 - 0.36, 0.34, d * 0.5 - 0.2), Vector3(0, 0, 55))


const SLATE: = Color(0.33, 0.45, 0.72)


static func restyle(root: Node3D) -> void :
	for n: Node in root.find_children("*", "MeshInstance3D", true, false):
		var mi: = n as MeshInstance3D
		var m: = mi.material_override as ShaderMaterial
		if m == null or not m.has_meta("spec"):
			continue
		var spec: Array = m.get_meta("spec")
		var c: Color = spec[0]
		var o: Dictionary = spec[1]
		var p: int = o.get("p", L.P_FLAT)
		if o.get("flag", 0.0) > 0.0:
			continue
		if p == L.P_SHINGLES or (p == L.P_STRAW and c.r > 0.85):
			mi.material_override = L.mat(SLATE, {"p": L.P_SHINGLES, "c2": SLATE.darkened(0.35), "s": o.get("s", 2.0) if p == L.P_SHINGLES else 2.0})
		elif p == L.P_PLANKS and c.get_luminance() > 0.55 and c.s < 0.5:
			mi.material_override = L.mat(Color(0.86, 0.84, 0.82), {"p": L.P_BRICKS, "c2": Color(0.62, 0.6, 0.64), "s": 2.4})
		elif p == L.P_PLANKS and c.r > 0.7 and c.g < 0.4:

			mi.material_override = L.mat(SLATE.lightened(0.1), {"p": L.P_PLANKS, "c2": SLATE.darkened(0.3), "s": o.get("s", 2.0)})



static var _pack_models: Array = []
static func _packs() -> Array:
	if _pack_models.is_empty():
		for path: String in D.PACK_MODELS:
			_pack_models.append(load(path))
	return _pack_models


static func _make(kind: String, level: = 1, mask: = 0) -> Node3D:
	for pm: Variant in _packs():
		var m: Node3D = pm.make(kind, level)
		if m != null:
			return m
	match kind:
		"palacio": return palace(level)
		"cabana": return lodge()
		"canteiro": return plot()
		"galinheiro": return coop()
		"curral": return corral()
		"toca": return burrow()
		"redil": return fold()
		"chiqueiro": return sty()
		"terreiro": return yard()
		"serraria": return sawmill()
		"pedreira": return quarry()
		"cabana_auto": return lumber_lodge()
		"posto": return outpost()
		"cozinha": return kitchen()
		"queijaria": return dairy()
		"silo": return _scaled(Props.silo(), 0.92)
		"celeiro": return _scaled(Props.barn(), 0.95)
		"banca": return stall()
		"festival": return festival()
		"moinho": return _scaled(Props.windmill(), 0.78)
		"padaria": return bakery()
		"prensa": return press()
		"mural": return board()
		"cerca": return fence(mask)
		"caminho_terra": return path(false)
		"caminho_pedra": return path(true)
		"flores": return flowers()
		"arbusto": return bush(false)
		"feno": return _scaled(Props.haystack(1.0), 0.55)
		"placa": return _scaled(Props.sign_post("VIVA O\nIMPERADOR"), 0.62)
		"lampiao": return lamp()
		"banco": return bench()
		"barril": return barrel()
		"bandeira": return flag()
		"poco": return _scaled(Props.well(), 1.05)
		"obs_macieira": return _scaled(Props.tree(0, 4), 0.85)
		"obs_pinheiro": return _scaled(Props.tree(1, 9), 0.9)
		"obs_pedra": return _scaled(Props.rock(3), 0.8)
		"obs_pedregulho": return boulder()
		"obs_moita": return bush(true)
		"obs_tronco": return log_pile()
	return Node3D.new()


static func _scaled(n: Node3D, s: float) -> Node3D:
	var root: = Node3D.new()
	n.scale *= s
	n.rotation.y = 0.0
	root.add_child(n)
	return root



static func palace(level: int) -> Node3D:
	if level >= 4:
		return palace_stone(level)
	var root: = Node3D.new()
	var b: = Props.anim(root, Vector3.ZERO, "breathe", 1.3, 0.01)
	var wood: = planks(CREAM.darkened(0.08), 1.6)
	var straw: = L.mat(STRAW, {"p": L.P_STRAW, "c2": Color(0.8, 0.58, 0.15), "s": 1.2})
	if level == 1:

		L.part(b, L.lathe([Vector2(1.9, 0.0), Vector2(1.7, 0.12), Vector2(0.0, 0.16)], 14), L.mat(SOIL, {"p": L.P_MOTTLE, "s": 2.0}))
		for sx in [-1, 1]:
			for sz in [-1, 1]:
				L.part(b, L.rbox(Vector3(0.14, 0.7, 0.14), 0.04), planks(DARKWOOD, 4.0), Vector3(sx * 0.8, 0.4, sz * 0.6), Vector3(sx * 3, 0, sz * 4))
		var house: = L.pivot(b, Vector3(0, 0.75, 0), Vector3(0, 0, -5))
		L.part(house, L.rbox(Vector3(2.0, 1.2, 1.5), 0.06), wood, Vector3(0, 0.6, 0))
		L.part(house, L.prism([Vector2(-1.25, 0), Vector2(0.1, 0.85), Vector2(1.25, 0)], 1.8), straw, Vector3(0, 1.2, 0))
		L.part(house, L.rbox(Vector3(0.5, 0.65, 0.08), 0.2), L.mat(Color(0.18, 0.13, 0.18)), Vector3(-0.3, 0.4, 0.75))
		L.part(house, L.rbox(Vector3(0.4, 0.26, 0.06), 0.03), planks(RED, 5.0), Vector3(0.5, 0.5, 0.77), Vector3(0, 0, 8))
		_ramp(b, Vector3(-0.3, 0.0, 1.35), 0.72)

		L.part(house, L.rbox(Vector3(0.7, 0.26, 0.05), 0.03), planks(WOOD, 5.0), Vector3(0.45, 1.02, 0.78), Vector3(0, 0, -7))
		Props.crown(house, Vector3(0.45, 1.12, 0.8), 0.5)
	elif level == 2:
		L.part(b, L.rbox(Vector3(3.3, 0.3, 3.0), 0.1), L.mat(STONE, {"p": L.P_BRICKS, "c2": Color(0.5, 0.48, 0.55), "s": 1.6}), Vector3(0, 0.15, 0))
		L.part(b, L.rbox(Vector3(2.4, 1.4, 1.9), 0.08), wood, Vector3(0, 1.0, -0.2))
		L.part(b, L.prism([Vector2(-1.55, 0), Vector2(-0.9, 0.75), Vector2(0, 1.05), Vector2(0.9, 0.75), Vector2(1.55, 0)], 2.3), straw, Vector3(0, 1.7, -0.2))
		L.part(b, L.rbox(Vector3(0.6, 0.8, 0.08), 0.25), L.mat(Color(0.18, 0.13, 0.18)), Vector3(0, 0.72, 0.76))
		_ramp(b, Vector3(0, 0.0, 1.45), 0.34)
		for sx in [-1, 1]:
			L.part(b, L.cyl(0.24, 0.24, 0.08, 14), L.mat(Color(0.18, 0.13, 0.18)), Vector3(sx * 0.8, 1.1, 0.76), Vector3(90, 0, 0))
			L.part(b, L.sph(0.12, 10), L.mat(Color(1, 0.97, 0.9), {"gloss": 0.5}), Vector3(sx * 0.8, 1.04, 0.78), Vector3.ZERO, Vector3(0.85, 1.1, 0.7))

		L.part(b, L.cyl(0.05, 0.06, 1.5, 8), planks(DARKWOOD, 4.0), Vector3(1.35, 1.05, 0.95))
		L.part(b, L.rbox(Vector3(0.9, 0.08, 0.1), 0.03), planks(DARKWOOD, 4.0), Vector3(1.35, 1.8, 0.95))
		L.part(b, L.cyl(0.03, 0.03, 1.2, 6), L.mat(DARKWOOD), Vector3(-1.0, 3.0, -0.2))
		L.part(b, L.cloth(0.6, 0.36), L.mat(RED, {"flag": 0.28, "foff": 0.3}), Vector3(-0.7, 3.4, -0.2))
		Props.crown(b, Vector3(0, 2.72, -0.2), 1.0)
	else:

		L.part(b, L.rbox(Vector3(3.5, 0.34, 3.2), 0.1), L.mat(STONE, {"p": L.P_BRICKS, "c2": Color(0.5, 0.48, 0.55), "s": 1.6}), Vector3(0, 0.17, 0))
		L.part(b, L.rbox(Vector3(2.6, 1.3, 2.0), 0.08), wood, Vector3(0, 0.98, -0.25))
		L.part(b, L.rbox(Vector3(2.2, 1.1, 1.7), 0.08), planks(CREAM, 1.6), Vector3(0, 2.15, -0.3))
		L.part(b, L.prism([Vector2(-1.45, 0), Vector2(-0.8, 0.7), Vector2(0, 0.98), Vector2(0.8, 0.7), Vector2(1.45, 0)], 2.1), L.mat(RED, {"p": L.P_SHINGLES, "c2": Color(0.5, 0.1, 0.1), "s": 2.0}), Vector3(0, 2.7, -0.3))
		L.part(b, L.rbox(Vector3(0.65, 0.85, 0.08), 0.28), L.mat(Color(0.18, 0.13, 0.18)), Vector3(0, 0.78, 0.76))
		_ramp(b, Vector3(0, 0.0, 1.5), 0.36)
		L.part(b, L.rbox(Vector3(1.5, 0.1, 0.7), 0.04), planks(WOOD, 2.0), Vector3(0, 1.68, 0.9))
		for i in 6:
			L.part(b, L.cyl(0.03, 0.03, 0.3, 6), L.mat(Color(1, 0.98, 0.94)), Vector3(-0.65 + i * 0.26, 1.88, 1.2))
		L.part(b, L.rbox(Vector3(1.5, 0.06, 0.07), 0.03), L.mat(GOLD, {"gloss": 1.0}), Vector3(0, 2.04, 1.2))
		for sx in [-1, 1]:
			L.part(b, L.cyl(0.04, 0.05, 1.7, 8), planks(DARKWOOD, 4.0), Vector3(sx * 0.7, 0.85, 1.2))
			L.part(b, L.cyl(0.03, 0.03, 1.0, 6), L.mat(DARKWOOD), Vector3(sx * 1.0, 3.6, -0.3))
			L.part(b, L.cloth(0.55, 0.32), L.mat(GOLD if sx > 0 else RED, {"flag": 0.28, "foff": 0.28}), Vector3(sx * 1.0 + 0.28, 3.95, -0.3))
		var egg: = Props.anim(b, Vector3(0, 3.6, -0.3), "breathe", 2.2, 0.03)
		L.part(egg, L.lathe([Vector2(0.0, 0.0), Vector2(0.3, 0.08), Vector2(0.34, 0.3), Vector2(0.22, 0.58), Vector2(0.0, 0.7)], 16), L.mat(GOLD, {"gloss": 1.0, "rim": 0.7}))
		Props.crown(egg, Vector3(0, 0.66, 0), 0.8)
	add_throne(b, level)
	return root


static func _ramp(parent: Node, pos: Vector3, h: float) -> void :
	var r: = L.pivot(parent, pos)
	L.part(r, L.prism([Vector2(0, 0), Vector2(1.2, 0), Vector2(0, h)], 0.5), planks(WOOD, 3.0), Vector3(0, 0, -0.6), Vector3(0, -90, 0))
	for i in 4:
		L.part(r, L.rbox(Vector3(0.52, 0.04, 0.05), 0.015), L.mat(DARKWOOD), Vector3(0, h * (0.82 - i * 0.22), -0.4 + i * 0.26))



static func throne(level: int) -> Vector3:
	return [Vector3(1.3, 0.72, 0.95), Vector3(1.35, 2.0, 0.95), Vector3(0, 1.85, 0.95), Vector3(0, 2.13, 1.0), Vector3(0, 2.13, 1.0), Vector3(0, 2.43, 1.05)][level - 1]




static func add_throne(b: Node3D, level: int) -> void :
	var pos: = throne(level)
	var gold: = L.mat(GOLD, {"gloss": 1.0, "rim": 0.6})
	var wood: = planks(Color(0.6, 0.42, 0.26), 4.0)
	var frame: ShaderMaterial = wood if level <= 2 else gold
	if level == 1:

		L.part(b, L.rbox(Vector3(0.8, 0.34, 0.8), 0.04), planks(Color(0.72, 0.54, 0.34), 3.0), Vector3(pos.x, 0.3, pos.z), Vector3(0, 8, 0))
		L.part(b, L.rbox(Vector3(0.66, 0.28, 0.66), 0.04), planks(Color(0.8, 0.62, 0.4), 3.0), Vector3(pos.x, 0.58, pos.z), Vector3(0, -6, 0))
	elif level == 2:

		L.part(b, L.rbox(Vector3(0.95, 0.1, 0.9), 0.03), wood, Vector3(pos.x, pos.y - 0.11, pos.z))
		for sx in [-1, 1]:
			L.part(b, L.cyl(0.05, 0.06, pos.y - 0.2, 8), planks(DARKWOOD, 4.0), Vector3(pos.x + sx * 0.38, (pos.y - 0.2) * 0.5, pos.z + 0.35))

	L.part(b, L.rbox(Vector3(0.62, 0.1, 0.5), 0.04), L.mat(RED, {"rim": 0.4}), pos + Vector3(0, -0.04, -0.02))
	L.part(b, L.rbox(Vector3(0.66, 0.8 + level * 0.05, 0.09), 0.04), frame, pos + Vector3(0, 0.36, -0.27))
	L.part(b, L.rbox(Vector3(0.46, 0.5, 0.05), 0.08), L.mat(RED.darkened(0.15)), pos + Vector3(0, 0.36, -0.22))
	for sx in [-1, 1]:
		L.part(b, L.rbox(Vector3(0.08, 0.26, 0.44), 0.03), frame, pos + Vector3(sx * 0.33, 0.1, -0.03))
		L.part(b, L.sph(0.07, 8), gold, pos + Vector3(sx * 0.33, 0.26, 0.17))
		L.part(b, L.sph(0.06, 8), gold, pos + Vector3(sx * 0.3, 0.8 + level * 0.05, -0.27))
	Props.crown(b, pos + Vector3(0, 0.78 + level * 0.05, -0.27), 0.35 + level * 0.03)



static func palace_stone(level: int) -> Node3D:
	var root: = Node3D.new()
	var b: = Props.anim(root, Vector3.ZERO, "breathe", 1.2, 0.006)
	var stone: = L.mat(Color(0.88, 0.86, 0.84), {"p": L.P_BRICKS, "c2": Color(0.64, 0.62, 0.67), "s": 2.0})
	var dark_stone: = L.mat(STONE, {"p": L.P_BRICKS, "c2": Color(0.5, 0.48, 0.55), "s": 1.6})
	var slate: = L.mat(SLATE, {"p": L.P_SHINGLES, "c2": SLATE.darkened(0.35), "s": 2.2})
	var hole: = L.mat(Color(0.16, 0.12, 0.18))
	var gold: = L.mat(GOLD, {"gloss": 1.0, "rim": 0.6})
	var up: = 0.3 if level == 6 else 0.0
	L.part(b, L.rbox(Vector3(3.7, 0.36 + up, 3.5), 0.1), dark_stone, Vector3(0, 0.18 + up * 0.5, 0))

	L.part(b, L.rbox(Vector3(2.7, 1.5, 2.1), 0.07), stone, Vector3(0, 1.08 + up, -0.3))
	L.part(b, L.rbox(Vector3(2.3, 1.1, 1.8), 0.07), stone, Vector3(0, 2.35 + up, -0.35))
	L.part(b, L.prism([Vector2(-1.5, 0), Vector2(-0.85, 0.75), Vector2(0, 1.05), Vector2(0.85, 0.75), Vector2(1.5, 0)], 2.2), slate, Vector3(0, 2.88 + up, -0.35))

	L.part(b, L.rbox(Vector3(0.75, 1.0, 0.1), 0.34), hole, Vector3(0, 0.86 + up, 0.76))
	L.part(b, L.rbox(Vector3(0.95, 1.15, 0.06), 0.4), L.mat(Color(0.7, 0.68, 0.72)), Vector3(0, 0.88 + up, 0.73))
	for i in 3:
		L.part(b, L.rbox(Vector3(1.2 - i * 0.12, 0.13, 0.3), 0.03), dark_stone, Vector3(0, 0.06 + i * 0.12 + up * 0.5, 1.72 - i * 0.26))

	L.part(b, L.rbox(Vector3(1.6, 0.12, 0.75), 0.04), dark_stone, Vector3(0, 1.95 + up, 0.95))
	for i in 6:
		L.part(b, L.cyl(0.035, 0.035, 0.3, 6), L.mat(Color(1, 0.98, 0.94)), Vector3(-0.7 + i * 0.28, 2.16 + up, 1.28))
	L.part(b, L.rbox(Vector3(1.6, 0.06, 0.07), 0.03), gold, Vector3(0, 2.32 + up, 1.28))
	for sx in [-1, 1]:

		L.part(b, L.cyl(0.22, 0.22, 0.08, 12), hole, Vector3(sx * 0.85, 1.2 + up, 0.76), Vector3(90, 0, 0))
		L.part(b, L.sph(0.11, 8), L.mat(Color(1, 0.97, 0.9), {"gloss": 0.5}), Vector3(sx * 0.85, 1.14 + up, 0.78), Vector3.ZERO, Vector3(0.85, 1.1, 0.7))
		L.part(b, L.rbox(Vector3(0.3, 0.45, 0.06), 0.14), hole, Vector3(sx * 0.6, 2.4 + up, 0.56))

	var towers: = [Vector3(-1.45, 0, -1.2)]
	if level >= 5:
		towers.append(Vector3(1.45, 0, -1.2))
	if level >= 6:
		towers.append(Vector3(-1.5, 0, 1.25))
		towers.append(Vector3(1.5, 0, 1.25))
	for i in towers.size():
		var h: float = (4.1 if i < 2 else 2.6) + up + (0.7 if level >= 5 and i == 0 else 0.0)
		var tp: Vector3 = towers[i]
		L.part(b, L.cyl(0.46, 0.52, h, 12), stone, tp + Vector3(0, h * 0.5, 0))
		L.part(b, L.cyl(0.56, 0.5, 0.16, 12), dark_stone, tp + Vector3(0, h, 0))
		L.part(b, L.lathe([Vector2(0.62, 0.0), Vector2(0.3, 0.6), Vector2(0.0, 1.15)], 12, false), slate, tp + Vector3(0, h + 0.08, 0))
		L.part(b, L.rbox(Vector3(0.16, 0.34, 0.06), 0.07), hole, tp + Vector3(0, h * 0.72, 0.5))
		L.part(b, L.cyl(0.02, 0.02, 0.7, 5), L.mat(DARKWOOD), tp + Vector3(0, h + 1.5, 0))
		L.part(b, L.cloth(0.5, 0.3), L.mat(GOLD if i % 2 == 0 else RED, {"flag": 0.28, "foff": 0.25}), tp + Vector3(0.26, h + 1.68, 0))
	if level >= 5:

		var cp: Vector3 = towers[0] + Vector3(0, 3.6 + up, 0.5)
		L.part(b, L.cyl(0.3, 0.3, 0.06, 14), L.mat(Color(1, 0.98, 0.92)), cp, Vector3(90, 0, 0))
		L.part(b, L.rbox(Vector3(0.04, 0.22, 0.03), 0.01), hole, cp + Vector3(0, 0.08, 0.04))
		L.part(b, L.rbox(Vector3(0.16, 0.04, 0.03), 0.01), hole, cp + Vector3(0.06, 0, 0.04))
	if level >= 6:

		for sx in [-1, 1]:
			L.part(b, L.rbox(Vector3(0.9, 0.9, 0.3), 0.04), stone, Vector3(sx * 1.0, 0.75, 1.3))
			for k in 3:
				L.part(b, L.rbox(Vector3(0.2, 0.18, 0.32), 0.03), stone, Vector3(sx * (0.7 + k * 0.3), 1.28, 1.3))

	var egg: = Props.anim(b, Vector3(0, 3.9 + up, -0.35), "breathe", 2.2, 0.03)
	var es: = 1.0 + (level - 4) * 0.25
	L.part(egg, L.lathe([Vector2(0.0, 0.0), Vector2(0.3, 0.08), Vector2(0.34, 0.3), Vector2(0.22, 0.58), Vector2(0.0, 0.7)], 16), gold, Vector3.ZERO, Vector3.ZERO, Vector3.ONE * es)
	Props.crown(egg, Vector3(0, 0.66 * es, 0), 0.8 * es)
	add_throne(b, level)
	return root



static func lodge() -> Node3D:
	var root: = Node3D.new()
	var b: = Props.anim(root, Vector3.ZERO, "breathe", 1.7, 0.015)
	var sticks: = L.mat(Color(0.5, 0.34, 0.2), {"p": L.P_STRAW, "c2": Color(0.3, 0.19, 0.11), "s": 0.7})
	L.part(b, L.lathe([Vector2(0.88, 0.0), Vector2(0.84, 0.3), Vector2(0.62, 0.7), Vector2(0.3, 0.95), Vector2(0.0, 1.0)], 12, false), sticks)
	L.part(b, L.rbox(Vector3(0.5, 0.55, 0.2), 0.22), L.mat(Color(0.14, 0.1, 0.1)), Vector3(0, 0.27, 0.78))
	for i in 3:
		L.part(b, L.cyl(0.08, 0.08, 0.6, 8), planks(WOOD, 6.0), Vector3(-0.72 + (i % 2) * 0.16, 0.08 + int(i / 2.0) * 0.15, 0.55), Vector3(0, 0, 90))
	L.part(b, L.cyl(0.03, 0.03, 0.5, 6), L.mat(DARKWOOD), Vector3(0.2, 1.15, 0.0))

	L.part(b, L.lathe([Vector2(0.2, 0.0), Vector2(0.14, 0.02), Vector2(0.13, 0.1), Vector2(0.0, 0.15)], 12), L.mat(Color(1.0, 0.8, 0.1), {"gloss": 0.8}), Vector3(0.2, 1.36, 0.0), Vector3(0, 0, 14))
	return root


static func plot() -> Node3D:
	var root: = Node3D.new()
	var wood: = planks(Color(0.75, 0.55, 0.34), 3.0)
	L.part(root, L.rbox(Vector3(1.8, 0.16, 1.8), 0.06), L.mat(SOIL, {"p": L.P_MOTTLE, "c2": SOIL.darkened(0.35), "s": 3.0, "grad": 0.1}), Vector3(0, 0.06, 0))
	for i in 4:
		L.part(root, L.cap(0.09, 1.7), L.mat(SOIL.lightened(0.08), {"grad": 0.5}), Vector3(-0.66 + i * 0.44, 0.13, 0), Vector3(90, 0, 0))
	for s in [-1, 1]:
		L.part(root, L.rbox(Vector3(1.96, 0.2, 0.1), 0.03), wood, Vector3(0, 0.1, s * 0.93))
		L.part(root, L.rbox(Vector3(0.1, 0.2, 1.96), 0.03), wood, Vector3(s * 0.93, 0.1, 0))
	return root


static func coop() -> Node3D:
	var root: = Node3D.new()
	var b: = Props.anim(root, Vector3.ZERO, "breathe", 1.5, 0.012)
	var wood: = planks(Color(0.95, 0.85, 0.65), 2.0)
	for sx in [-1, 1]:
		for sz in [-1, 1]:
			L.part(b, L.rbox(Vector3(0.12, 0.5, 0.12), 0.03), planks(DARKWOOD, 4.0), Vector3(sx * 0.7 - 0.3, 0.25, sz * 0.45 - 0.6))
	L.part(b, L.rbox(Vector3(1.8, 1.0, 1.3), 0.07), wood, Vector3(-0.3, 0.95, -0.6))
	L.part(b, L.prism([Vector2(-1.1, 0), Vector2(0, 0.7), Vector2(1.1, 0)], 1.55), L.mat(RED, {"p": L.P_SHINGLES, "c2": Color(0.5, 0.1, 0.1), "s": 2.2}), Vector3(-0.3, 1.43, -0.6))
	L.part(b, L.rbox(Vector3(0.42, 0.5, 0.08), 0.18), L.mat(Color(0.18, 0.13, 0.18)), Vector3(-0.3, 0.78, 0.06))
	var r: = L.pivot(b, Vector3(-0.3, 0, 0.72))
	L.part(r, L.prism([Vector2(0, 0), Vector2(0.9, 0), Vector2(0, 0.5)], 0.4), planks(WOOD, 3.0), Vector3(0, 0, -0.62), Vector3(0, -90, 0))
	L.part(b, L.cyl(0.2, 0.2, 0.08, 14), L.mat(Color(0.18, 0.13, 0.18)), Vector3(0.3, 1.05, 0.06), Vector3(90, 0, 0))
	L.part(b, L.sph(0.1, 10), L.mat(Color(1, 0.97, 0.9), {"gloss": 0.5}), Vector3(0.3, 1.0, 0.08), Vector3.ZERO, Vector3(0.85, 1.1, 0.7))

	L.part(b, L.rbox(Vector3(0.7, 0.14, 0.3), 0.05), planks(WOOD, 4.0), Vector3(0.85, 0.08, 0.6))
	L.part(b, L.rbox(Vector3(0.58, 0.06, 0.2), 0.03), L.mat(Color(1.0, 0.82, 0.2), {"p": L.P_DOTS, "c2": Color(0.9, 0.6, 0.1), "s": 12.0}), Vector3(0.85, 0.15, 0.6))
	var pen: = Node3D.new()
	b.add_child(pen)
	Props.fence(pen, Vector3(-1.38, 0, 1.38), Vector3(1.38, 0, 1.38))
	Props.fence(pen, Vector3(1.38, 0, 1.38), Vector3(1.38, 0, -0.2))
	pen.scale = Vector3(1, 0.6, 1)
	return root



static func burrow() -> Node3D:
	var root: = Node3D.new()
	var b: = Props.anim(root, Vector3.ZERO, "breathe", 1.7, 0.015)
	var grass: = L.mat(Color(0.42, 0.74, 0.3), {"p": L.P_MOTTLE, "c2": Color(0.3, 0.6, 0.22), "s": 3.0, "rim": 0.4})
	L.part(b, L.sph(0.85, 16), grass, Vector3(0, 0.0, -0.15), Vector3.ZERO, Vector3(1.0, 0.85, 0.9))
	L.part(b, L.sph(0.4, 10), grass, Vector3(-0.5, 0.0, 0.3), Vector3.ZERO, Vector3(1.0, 0.6, 1.0))

	L.part(b, L.torus(0.26, 0.36), planks(Color(0.7, 0.48, 0.28), 5.0), Vector3(0.1, 0.33, 0.6), Vector3(90, 0, 0), Vector3(1, 0.6, 1))
	L.part(b, L.cyl(0.28, 0.28, 0.06, 14), L.mat(Color(0.16, 0.11, 0.14)), Vector3(0.1, 0.33, 0.58), Vector3(90, 0, 0))

	L.part(b, L.cyl(0.07, 0.09, 0.45, 8), L.mat(STONE, {"p": L.P_BRICKS, "c2": Color(0.55, 0.53, 0.58), "s": 6.0}), Vector3(-0.3, 0.8, -0.3), Vector3(0, 0, 12))
	L.part(b, L.cyl(0.1, 0.1, 0.05, 10), L.mat(Color(1.0, 0.9, 0.5), {"emit": 0.5}), Vector3(-0.42, 0.42, 0.42), Vector3(90, -30, 0))

	for i in 3:
		var cp: = Vector3(0.62 + (i % 2) * 0.16, 0.0, 0.5 + i * 0.14)
		L.part(b, L.cyl(0.06, 0.0, 0.16, 6), L.mat(Color(1.0, 0.5, 0.1)), cp + Vector3(0, 0.05, 0))
		L.part(b, Props.carrot_top_mesh(), L.mat(LEAF, {"wind": 0.08}), cp + Vector3(0, 0.1, 0), Vector3.ZERO, Vector3.ONE * 0.5)
	return root



static func fold() -> Node3D:
	var root: = Node3D.new()
	var b: = Props.anim(root, Vector3.ZERO, "breathe", 1.5, 0.01)
	var wood: = planks(Color(0.86, 0.74, 0.55), 2.0)
	L.part(b, L.rbox(Vector3(1.9, 0.85, 1.1), 0.06), wood, Vector3(-0.25, 0.43, -0.75))
	L.part(b, L.prism([Vector2(-1.15, 0), Vector2(0, 0.75), Vector2(1.15, 0)], 1.35), L.mat(STRAW, {"p": L.P_STRAW, "c2": Color(0.8, 0.6, 0.2), "s": 3.0}), Vector3(-0.25, 0.83, -0.75))
	L.part(b, L.rbox(Vector3(0.6, 0.6, 0.08), 0.2), L.mat(Color(0.18, 0.13, 0.18)), Vector3(-0.25, 0.32, -0.19))

	var woolm: = L.mat(Color(0.99, 0.97, 0.93), {"p": L.P_MOTTLE, "c2": Color(0.86, 0.84, 0.84), "s": 5.0, "rim": 0.5})
	for i in 3:
		L.part(b, L.sph(0.2, 10), woolm, Vector3(0.95 + (i % 2) * 0.22, 0.17 + (i / 2) * 0.26, -0.55 + (i % 2) * 0.1))
	var iron: = L.mat(Color(0.6, 0.62, 0.7), {"gloss": 1.0})
	L.part(b, L.rbox(Vector3(0.05, 0.5, 0.02), 0.01), iron, Vector3(0.45, 0.6, -0.18), Vector3(0, 0, 14))
	L.part(b, L.rbox(Vector3(0.05, 0.5, 0.02), 0.01), iron, Vector3(0.45, 0.6, -0.17), Vector3(0, 0, -14))
	var pen: = Node3D.new()
	b.add_child(pen)
	Props.fence(pen, Vector3(-1.38, 0, 1.38), Vector3(1.38, 0, 1.38))
	Props.fence(pen, Vector3(1.38, 0, 1.38), Vector3(1.38, 0, 0.0))
	Props.fence(pen, Vector3(-1.38, 0, 1.38), Vector3(-1.38, 0, 0.0))
	pen.scale = Vector3(1, 0.6, 1)
	return root



static func sty() -> Node3D:
	var root: = Node3D.new()
	var b: = Props.anim(root, Vector3.ZERO, "breathe", 1.4, 0.01)
	for sx in [-1, 1]:
		for sz in [-1, 1]:
			L.part(b, L.rbox(Vector3(0.14, 1.0 if sz < 0 else 0.8, 0.14), 0.04), planks(DARKWOOD, 3.0), Vector3(sx * 0.95 - 0.2, 0.5 if sz < 0 else 0.4, -0.75 + sz * 0.5))
	L.part(b, L.rbox(Vector3(2.3, 0.08, 1.4), 0.03), L.mat(Color(0.55, 0.6, 0.68), {"p": L.P_PLANKS, "c2": Color(0.42, 0.46, 0.55), "s": 3.0, "gloss": 0.5}), Vector3(-0.2, 1.0, -0.75), Vector3(11, 0, 3))
	L.part(b, L.rbox(Vector3(2.0, 0.7, 0.08), 0.03), planks(Color(0.7, 0.5, 0.32), 1.5), Vector3(-0.2, 0.36, -1.28))

	var mud: = L.mat(Color(0.42, 0.28, 0.18), {"gloss": 0.9, "rim": 0.2})
	L.part(b, L.sph(0.7, 14), mud, Vector3(0.35, 0.0, 0.55), Vector3.ZERO, Vector3(1.25, 0.07, 0.9))
	L.part(b, L.sph(0.3, 10), mud, Vector3(-0.55, 0.0, 0.85), Vector3.ZERO, Vector3(1.2, 0.08, 0.9))
	L.part(b, L.sph(0.09, 8), mud, Vector3(0.6, 0.06, 0.35))
	L.part(b, L.sph(0.06, 8), mud, Vector3(0.05, 0.05, 0.75))

	L.part(b, L.rbox(Vector3(0.9, 0.2, 0.34), 0.06), planks(WOOD, 4.0), Vector3(-0.75, 0.1, 0.1))
	L.part(b, L.rbox(Vector3(0.76, 0.06, 0.22), 0.03), L.mat(Color(0.8, 0.62, 0.36), {"p": L.P_DOTS, "c2": Color(0.6, 0.42, 0.2), "s": 10.0}), Vector3(-0.75, 0.2, 0.1))
	var pen: = Node3D.new()
	b.add_child(pen)
	Props.fence(pen, Vector3(-1.38, 0, 1.38), Vector3(1.38, 0, 1.38))
	Props.fence(pen, Vector3(1.38, 0, 1.38), Vector3(1.38, 0, -0.2))
	pen.scale = Vector3(1, 0.6, 1)
	return root



static func sawmill() -> Node3D:
	var root: = Node3D.new()
	var b: = Props.anim(root, Vector3.ZERO, "breathe", 1.5, 0.008)
	var wood: = planks(Color(0.8, 0.6, 0.38), 2.0)
	for sx in [-1, 1]:
		for sz in [-1, 1]:
			L.part(b, L.rbox(Vector3(0.14, 1.3, 0.14), 0.04), planks(DARKWOOD, 3.0), Vector3(sx * 1.0 - 0.15, 0.65, -0.55 + sz * 0.6))
	L.part(b, L.prism([Vector2(-1.4, 0), Vector2(0, 0.6), Vector2(1.4, 0)], 1.7), L.mat(RED, {"p": L.P_SHINGLES, "c2": Color(0.5, 0.1, 0.1), "s": 2.2}), Vector3(-0.15, 1.3, -0.55))

	L.part(b, L.rbox(Vector3(1.5, 0.5, 0.7), 0.05), wood, Vector3(-0.15, 0.25, -0.5))
	var blade: = Props.anim(b, Vector3(-0.15, 0.55, -0.5), "spin", 6.0, 1.0)
	L.part(blade, L.cyl(0.36, 0.36, 0.03, 12), L.mat(Color(0.78, 0.8, 0.86), {"gloss": 1.0}), Vector3.ZERO, Vector3(0, 0, 90))
	L.part(b, L.cyl(0.11, 0.11, 0.9, 8), planks(Color(0.6, 0.4, 0.24), 5.0), Vector3(-0.15, 0.6, -0.1), Vector3(0, 0, 90))

	for i in 5:
		L.part(b, L.cyl(0.14, 0.14, 1.0, 8), planks(Color(0.55, 0.36, 0.22), 5.0), Vector3(0.95, 0.14 + int(i / 3.0) * 0.26, 0.5 + (i % 3) * 0.29 - (int(i / 3.0) * 0.14)), Vector3(0, 0, 90))
	for i in 4:
		L.part(b, L.rbox(Vector3(0.9, 0.05, 0.3), 0.01), planks(Color(0.9, 0.74, 0.5), 3.0), Vector3(-0.85, 0.04 + i * 0.06, 0.85), Vector3(0, i * 6, 0))
	return root



static func quarry() -> Node3D:
	var root: = Node3D.new()
	var b: = Props.anim(root, Vector3.ZERO, "breathe", 1.5, 0.006)
	var rock: = L.mat(STONE, {"p": L.P_MOTTLE, "c2": Color(0.52, 0.5, 0.56), "s": 3.0})
	L.part(b, L.sph(1.0, 10), rock, Vector3(-0.3, 0.2, -0.7), Vector3.ZERO, Vector3(1.25, 1.1, 0.75))
	L.part(b, L.sph(0.7, 9), rock, Vector3(0.75, 0.15, -0.8), Vector3.ZERO, Vector3(1.0, 0.95, 0.8))
	L.part(b, L.rbox(Vector3(0.55, 0.7, 0.2), 0.2), L.mat(Color(0.16, 0.12, 0.16)), Vector3(-0.25, 0.4, -0.2))
	for sx in [-1, 1]:
		L.part(b, L.rbox(Vector3(0.1, 0.85, 0.1), 0.03), planks(DARKWOOD, 4.0), Vector3(-0.25 + sx * 0.36, 0.42, -0.1))
	L.part(b, L.rbox(Vector3(0.9, 0.1, 0.12), 0.03), planks(DARKWOOD, 4.0), Vector3(-0.25, 0.88, -0.1))

	for sx in [-1, 1]:
		L.part(b, L.rbox(Vector3(0.05, 0.04, 1.3), 0.01), L.mat(Color(0.4, 0.4, 0.46), {"gloss": 0.8}), Vector3(-0.25 + sx * 0.2, 0.03, 0.55))
	var cart: = Props.anim(b, Vector3(-0.25, 0.0, 0.7), "sway", 1.0, 0.03)
	L.part(cart, L.rbox(Vector3(0.6, 0.34, 0.5), 0.05), planks(Color(0.6, 0.42, 0.26), 4.0), Vector3(0, 0.3, 0))
	for k in 3:
		L.part(cart, L.sph(0.15, 7), rock, Vector3(-0.15 + k * 0.15, 0.52, (k % 2) * 0.1 - 0.05))
	for sx in [-1, 1]:
		L.part(cart, L.cyl(0.09, 0.09, 0.05, 8), L.mat(Color(0.3, 0.3, 0.35)), Vector3(sx * 0.22, 0.1, 0.2), Vector3(0, 0, 90))

	L.part(b, L.cyl(0.025, 0.025, 0.8, 5), planks(WOOD, 6.0), Vector3(0.9, 0.38, 0.4), Vector3(0, 0, 18))
	L.part(b, L.rbox(Vector3(0.5, 0.06, 0.06), 0.02), L.mat(Color(0.55, 0.57, 0.65), {"gloss": 1.0}), Vector3(0.78, 0.76, 0.4), Vector3(0, 0, 18))
	return root



static func lumber_lodge() -> Node3D:
	var root: = lodge()
	var b: Node3D = root.get_child(0)
	L.part(b, L.cyl(0.3, 0.34, 0.3, 10), planks(Color(0.5, 0.34, 0.2), 4.0), Vector3(-0.6, 0.15, 0.62))
	L.part(b, L.cyl(0.03, 0.03, 0.75, 5), planks(WOOD, 6.0), Vector3(-0.52, 0.62, 0.62), Vector3(0, 0, -24))
	L.part(b, L.rbox(Vector3(0.34, 0.26, 0.05), 0.03), L.mat(Color(0.7, 0.72, 0.8), {"gloss": 1.0}), Vector3(-0.72, 0.36, 0.62), Vector3(0, 0, -24))
	L.part(b, L.cloth(0.45, 0.28), L.mat(Color(0.3, 0.7, 0.35), {"flag": 0.25, "foff": 0.2}), Vector3(0.44, 1.3, 0.0))
	return root



static func festival() -> Node3D:
	var root: = Node3D.new()
	var b: = Props.anim(root, Vector3.ZERO, "breathe", 1.6, 0.012)
	var stripes: = L.mat(RED, {"p": L.P_STRIPES, "c2": CREAM, "s": 4.0})
	L.part(b, L.cyl(1.25, 1.3, 1.1, 16), stripes, Vector3(0, 0.55, -0.1))
	L.part(b, L.lathe([Vector2(1.45, 0.0), Vector2(0.9, 0.45), Vector2(0.25, 1.0), Vector2(0.0, 1.15)], 16, false), L.mat(GOLD, {"p": L.P_STRIPES, "c2": RED, "s": 4.0}), Vector3(0, 1.08, -0.1))
	L.part(b, L.rbox(Vector3(0.7, 0.85, 0.1), 0.3), L.mat(Color(0.18, 0.13, 0.18)), Vector3(0, 0.42, 1.18))
	L.part(b, L.cyl(0.03, 0.03, 0.8, 6), L.mat(DARKWOOD), Vector3(0, 2.5, -0.1))
	L.part(b, L.cloth(0.6, 0.36), L.mat(GOLD, {"flag": 0.3, "foff": 0.3}), Vector3(0.31, 2.72, -0.1))

	for k in 9:
		var a: = TAU * k / 9.0
		L.part(b, L.prism([Vector2(-0.12, 0), Vector2(0.12, 0), Vector2(0, -0.22)], 0.02), L.mat([RED, GOLD, Color(0.3, 0.6, 0.95)][k % 3]), Vector3(cos(a) * 1.35, 1.12, sin(a) * 1.35 - 0.1), Vector3(0, - rad_to_deg(a) + 90, 0))

	L.part(b, L.rbox(Vector3(0.8, 0.6, 0.06), 0.04), planks(WOOD, 4.0), Vector3(1.05, 0.75, 0.95), Vector3(0, -30, 0))
	for k in 4:
		L.part(b, L.rbox(Vector3(0.14, 0.14, 0.02), 0.02), L.mat([Color(0.47, 0.74, 0.33), GOLD, Color(0.66, 0.44, 0.25), RED][k]), Vector3(1.05, 0.75, 0.95) + Vector3(-0.1 + (k % 2) * 0.2, -0.1 + int(k / 2.0) * 0.2, 0).rotated(Vector3.UP, deg_to_rad(-30)) + Vector3(0.02, 0, 0.03), Vector3(0, -30, 0))
	L.part(b, L.cyl(0.04, 0.05, 0.75, 6), planks(DARKWOOD, 4.0), Vector3(1.05, 0.38, 0.95))
	return root



static func outpost() -> Node3D:
	var root: = Node3D.new()
	var b: = Props.anim(root, Vector3.ZERO, "breathe", 1.4, 0.008)
	var stone: = L.mat(STONE, {"p": L.P_BRICKS, "c2": Color(0.5, 0.48, 0.55), "s": 1.8})
	L.part(b, L.rbox(Vector3(2.6, 0.3, 2.6), 0.1), stone, Vector3(0, 0.15, 0))
	L.part(b, L.cyl(0.75, 0.85, 1.5, 12), L.mat(CREAM.darkened(0.05), {"p": L.P_PLANKS, "c2": Color(0.6, 0.5, 0.38), "s": 1.6}), Vector3(0, 1.05, 0))
	L.part(b, L.lathe([Vector2(1.05, 0.0), Vector2(0.55, 0.55), Vector2(0.0, 1.0)], 12, false), L.mat(RED, {"p": L.P_SHINGLES, "c2": Color(0.5, 0.1, 0.1), "s": 2.4}), Vector3(0, 1.78, 0))
	L.part(b, L.rbox(Vector3(0.5, 0.75, 0.1), 0.22), L.mat(Color(0.18, 0.13, 0.18)), Vector3(0, 0.7, 0.78))
	L.part(b, L.cyl(0.035, 0.035, 1.6, 6), L.mat(DARKWOOD), Vector3(0, 3.5, 0))
	L.part(b, L.cloth(0.9, 0.55), L.mat(RED, {"flag": 0.3, "foff": 0.3}), Vector3(0.47, 3.95, 0))
	Props.crown(b, Vector3(0, 2.8, 0), 0.7)

	L.part(b, L.cyl(0.03, 0.03, 0.7, 6), L.mat(DARKWOOD), Vector3(1.0, 0.6, 1.0))
	L.part(b, L.rbox(Vector3(0.3, 0.2, 0.42), 0.06), L.mat(GOLD, {"gloss": 0.8}), Vector3(1.0, 1.0, 1.0))
	return root



const BRIDGE_LOD: = 55.0


static func bridge(length: = 9.0) -> Node3D:
	var root: = Node3D.new()
	# Fase 7: o bake corta a ponte em trechos de 12 m (cada um com a sua malha).
	# Uma ponte tem ~20 mil triângulos e vai até a ilha vizinha: inteira, ela
	# nunca saía da tela e era desenhada (com sombra) toda, sempre — as 8 pontes
	# eram 2/3 dos triângulos do quadro. Em trechos, só o que aparece é desenhado.
	root.set_meta("bake_z", 12.0)
	var wood: = planks(Color(0.72, 0.52, 0.32), 3.0)
	var n: = int(length / 0.5)
	var np: int = max(3, int(round(length / 4.0)))
	# As tábuas (90% dos triângulos) têm duas versões: arredondada (108
	# triângulos) perto da câmera e caixa simples (12) a partir de BRIDGE_LOD m,
	# onde o chanfro de 3 cm tem menos de 1 pixel.
	var hi: = Node3D.new()
	hi.name = "tabuas"
	var lo: = Node3D.new()
	lo.name = "tabuas_longe"
	for g: Node3D in [hi, lo]:
		g.set_meta("bake_group", true)
		g.set_meta("bake_z", 12.0)
		root.add_child(g)
	hi.set_meta("lod_end", BRIDGE_LOD)
	lo.set_meta("lod_begin", BRIDGE_LOD)
	for i in n:
		var z: = 0.25 + i * 0.5

		var sag: = - sin(float(i) / n * PI) * 0.45
		L.part(hi, L.rbox(Vector3(1.9, 0.1, 0.42), 0.03), wood, Vector3(0, 0.14 - sag, z), Vector3(0, (i % 3 - 1) * 2.5, 0))
		L.part(lo, L.box(Vector3(1.9, 0.1, 0.42)), wood, Vector3(0, 0.14 - sag, z), Vector3(0, (i % 3 - 1) * 2.5, 0))
	var rope: = L.mat(Color(0.86, 0.74, 0.5), {"p": L.P_STRAW, "c2": Color(0.6, 0.48, 0.28), "s": 6.0})
	for sx in [-1, 1]:
		for k in np + 1:
			var z2: = k * length / np
			var sag2: = - sin(float(k) / np * PI) * 0.45
			L.part(root, L.cyl(0.07, 0.09, 1.1, 8), planks(DARKWOOD, 4.0), Vector3(sx * 0.98, 0.5 - sag2, z2))
			L.part(root, L.sph(0.11, 8), L.mat(GOLD, {"gloss": 0.9}), Vector3(sx * 0.98, 1.08 - sag2, z2))
		for k in np:
			var z3: = (k + 0.5) * length / np
			var sag3: = - sin((k + 0.5) / np * PI) * 0.45
			L.part(root, L.cyl(0.03, 0.03, length / np, 5), rope, Vector3(sx * 0.98, 0.78 - sag3, z3), Vector3(90, 0, 0))

	L.part(root, L.rbox(Vector3(2.5, 0.16, 0.16), 0.04), planks(DARKWOOD, 4.0), Vector3(0, 2.1, 0))
	for sx in [-1, 1]:
		L.part(root, L.cyl(0.09, 0.11, 2.1, 8), planks(DARKWOOD, 4.0), Vector3(sx * 1.15, 1.05, 0))
	L.part(root, L.cloth(0.7, 0.45), L.mat(RED, {"flag": 0.2, "foff": 0.1}), Vector3(0.0, 1.78, 0.05), Vector3(0, 0, -90))
	if length > 12.0:
		L.part(root, L.rbox(Vector3(2.5, 0.16, 0.16), 0.04), planks(DARKWOOD, 4.0), Vector3(0, 2.1, length))
		for sx in [-1, 1]:
			L.part(root, L.cyl(0.09, 0.11, 2.1, 8), planks(DARKWOOD, 4.0), Vector3(sx * 1.15, 1.05, length))
	return root



static func yard() -> Node3D:
	var root: = Node3D.new()
	var b: = Props.anim(root, Vector3.ZERO, "breathe", 1.5, 0.01)
	var wood: = planks(Color(0.78, 0.58, 0.36), 3.0)

	L.part(b, L.rbox(Vector3(1.3, 0.8, 0.9), 0.06), planks(CREAM.darkened(0.05), 2.0), Vector3(-0.6, 0.4, -0.85))
	L.part(b, L.prism([Vector2(-0.85, 0), Vector2(0, 0.55), Vector2(0.85, 0)], 1.1), L.mat(RED, {"p": L.P_SHINGLES, "c2": Color(0.5, 0.1, 0.1), "s": 2.4}), Vector3(-0.6, 0.78, -0.85))
	L.part(b, L.rbox(Vector3(0.42, 0.5, 0.08), 0.18), L.mat(Color(0.18, 0.13, 0.18)), Vector3(-0.6, 0.28, -0.39))

	for sx in [-1, 1]:
		L.part(b, L.cyl(0.04, 0.05, 0.9, 6), planks(DARKWOOD, 4.0), Vector3(0.75 + sx * 0.4, 0.45, -0.7))
	L.part(b, L.cyl(0.035, 0.035, 1.0, 6), wood, Vector3(0.75, 0.85, -0.7), Vector3(0, 0, 90))
	L.part(b, L.cyl(0.035, 0.035, 1.0, 6), wood, Vector3(0.75, 0.5, -0.7), Vector3(0, 0, 90))

	L.part(b, L.rbox(Vector3(0.7, 0.14, 0.3), 0.05), wood, Vector3(0.7, 0.08, 0.5))
	L.part(b, L.rbox(Vector3(0.58, 0.06, 0.2), 0.03), L.mat(Color(0.5, 0.22, 0.45), {"p": L.P_DOTS, "c2": Color(0.3, 0.12, 0.3), "s": 12.0}), Vector3(0.7, 0.15, 0.5))
	var pen: = Node3D.new()
	b.add_child(pen)
	Props.fence(pen, Vector3(-1.38, 0, 1.38), Vector3(1.38, 0, 1.38))
	Props.fence(pen, Vector3(1.38, 0, 1.38), Vector3(1.38, 0, -1.38))
	Props.fence(pen, Vector3(-1.38, 0, 1.38), Vector3(-1.38, 0, 0.2))
	pen.scale = Vector3(1, 0.6, 1)
	return root



static func kitchen() -> Node3D:
	var root: = Node3D.new()
	var b: = Props.anim(root, Vector3.ZERO, "breathe", 1.5, 0.01)
	var stone: = L.mat(Color(0.88, 0.86, 0.84), {"p": L.P_BRICKS, "c2": Color(0.64, 0.62, 0.67), "s": 2.4})
	L.part(b, L.rbox(Vector3(2.3, 1.3, 1.7), 0.07), stone, Vector3(-0.1, 0.65, -0.45))
	L.part(b, L.prism([Vector2(-1.35, 0), Vector2(0, 0.9), Vector2(1.35, 0)], 1.95), L.mat(Color(0.85, 0.45, 0.2), {"p": L.P_SHINGLES, "c2": Color(0.55, 0.25, 0.1), "s": 2.2}), Vector3(-0.1, 1.28, -0.45))
	L.part(b, L.rbox(Vector3(0.55, 0.8, 0.08), 0.22), L.mat(Color(0.18, 0.13, 0.18)), Vector3(-0.5, 0.42, 0.41))
	L.part(b, L.rbox(Vector3(0.5, 0.4, 0.06), 0.05), L.mat(Color(1.0, 0.85, 0.45), {"emit": 0.5}), Vector3(0.45, 0.8, 0.41))

	L.part(b, L.rbox(Vector3(0.4, 1.3, 0.4), 0.05), L.mat(STONE, {"p": L.P_BRICKS, "c2": Color(0.5, 0.48, 0.55), "s": 5.0}), Vector3(0.65, 1.9, -0.8))
	for i in 3:
		var puff: = Props.anim(b, Vector3(0.65 + i * 0.1, 2.75 + i * 0.3, -0.8), "bob", 1.2 + i * 0.3, 0.12, i * 1.3)
		L.part(puff, L.sph(0.16 + i * 0.05, 8), L.mat(Color(0.95, 0.95, 0.97), {"rim": 0.8}))

	L.part(b, L.lathe([Vector2(0.0, 0.0), Vector2(0.3, 0.02), Vector2(0.38, 0.25), Vector2(0.33, 0.45), Vector2(0.0, 0.42)], 12), L.mat(Color(0.25, 0.25, 0.3), {"gloss": 0.7}), Vector3(0.7, 0.12, 0.85))
	var stew: = Props.anim(b, Vector3(0.7, 0.55, 0.85), "breathe", 3.0, 0.06)
	L.part(stew, L.cyl(0.31, 0.31, 0.04, 12), L.mat(Color(0.9, 0.3, 0.15), {"gloss": 0.8}))
	L.part(b, L.cyl(0.025, 0.025, 0.9, 5), planks(WOOD, 6.0), Vector3(0.85, 0.8, 0.8), Vector3(0, 0, -22))
	for i in 3:
		L.part(b, L.cyl(0.06, 0.06, 0.5, 6), planks(DARKWOOD, 6.0), Vector3(0.7 + cos(i * 2.1) * 0.25, 0.06, 0.85 + sin(i * 2.1) * 0.25), Vector3(90, i * 60, 0))
	return root



static func dairy() -> Node3D:
	var root: = Node3D.new()
	var b: = Props.anim(root, Vector3.ZERO, "breathe", 1.5, 0.01)
	L.part(b, L.rbox(Vector3(2.2, 1.25, 1.6), 0.07), planks(Color(0.97, 0.95, 0.9), 1.4), Vector3(-0.15, 0.63, -0.5))
	L.part(b, L.prism([Vector2(-1.3, 0), Vector2(-0.6, 0.6), Vector2(0.6, 0.6), Vector2(1.3, 0)], 1.85), L.mat(Color(0.3, 0.55, 0.85), {"p": L.P_SHINGLES, "c2": Color(0.18, 0.35, 0.6), "s": 2.2}), Vector3(-0.15, 1.24, -0.5))
	L.part(b, L.rbox(Vector3(0.55, 0.8, 0.08), 0.22), L.mat(Color(0.18, 0.13, 0.18)), Vector3(-0.15, 0.42, 0.31))

	var cheese: = Props.anim(b, Vector3(-0.15, 2.0, -0.5), "sway", 1.1, 0.04)
	var cm: = L.mat(Color(1.0, 0.82, 0.25), {"p": L.P_DOTS, "c2": Color(0.9, 0.62, 0.1), "s": 3.0, "gloss": 0.4})
	L.part(cheese, L.cyl(0.55, 0.55, 0.42, 16), cm, Vector3(0, 0.25, 0), Vector3(90, 0, 0))

	for i in 3:
		var lp: = Vector3(0.85 + (i % 2) * 0.32, 0.0, 0.45 + i * 0.22)
		L.part(b, L.lathe([Vector2(0.0, 0.0), Vector2(0.13, 0.0), Vector2(0.14, 0.34), Vector2(0.08, 0.44), Vector2(0.09, 0.5), Vector2(0.0, 0.5)], 10), L.mat(Color(0.8, 0.83, 0.9), {"gloss": 1.0}), lp)
	L.part(b, L.rbox(Vector3(0.8, 0.5, 0.5), 0.05), planks(WOOD, 3.0), Vector3(-1.0, 0.25, 0.6))
	L.part(b, L.cyl(0.18, 0.18, 0.14, 12), cm, Vector3(-1.0, 0.57, 0.6))
	return root


static func corral() -> Node3D:
	var root: = Node3D.new()
	var b: = Props.anim(root, Vector3.ZERO, "breathe", 1.4, 0.008)
	for sx in [-1, 1]:
		for sz in [-1, 1]:
			L.part(b, L.rbox(Vector3(0.18, 1.7, 0.18), 0.05), planks(DARKWOOD, 3.0), Vector3(sx * 1.4, 0.85, -0.9 + sz * 0.75))
	L.part(b, L.prism([Vector2(-1.8, 0), Vector2(-1.8, 0.1), Vector2(1.8, 0.75), Vector2(1.8, 0.65)], 2.1), L.mat(RED, {"p": L.P_SHINGLES, "c2": Color(0.5, 0.1, 0.1), "s": 1.6}), Vector3(0, 1.7, -0.9), Vector3(0, 90, 0))
	L.part(b, L.rbox(Vector3(2.9, 1.2, 0.1), 0.04), planks(Color(0.8, 0.25, 0.2), 1.5), Vector3(0, 0.75, -1.72))

	L.part(b, L.rbox(Vector3(1.4, 0.3, 0.45), 0.08), planks(WOOD, 3.0), Vector3(0.5, 0.2, -1.2))
	L.part(b, L.rbox(Vector3(1.25, 0.14, 0.32), 0.06), L.mat(STRAW, {"p": L.P_STRAW, "c2": Color(0.8, 0.58, 0.15)}), Vector3(0.5, 0.36, -1.2))
	var hay: = Props.haystack(0.5)
	hay.position = Vector3(-1.1, 0, -1.0)
	b.add_child(hay)
	var pen: = Node3D.new()
	b.add_child(pen)
	Props.fence(pen, Vector3(-1.85, 0, -1.85), Vector3(-1.85, 0, 1.85))
	Props.fence(pen, Vector3(1.85, 0, -1.85), Vector3(1.85, 0, 1.85))
	Props.fence(pen, Vector3(-1.85, 0, 1.85), Vector3(-0.55, 0, 1.85))
	Props.fence(pen, Vector3(0.55, 0, 1.85), Vector3(1.85, 0, 1.85))
	return root


static func bakery() -> Node3D:
	var root: = Node3D.new()
	var b: = Props.anim(root, Vector3.ZERO, "breathe", 1.5, 0.012)
	var brick: = L.mat(Color(0.82, 0.5, 0.36), {"p": L.P_BRICKS, "c2": Color(0.6, 0.32, 0.24), "s": 1.6})
	L.part(b, L.rbox(Vector3(2.5, 0.2, 2.3), 0.06), L.mat(STONE, {"p": L.P_BRICKS, "c2": Color(0.5, 0.48, 0.55), "s": 1.6}), Vector3(0, 0.1, 0))
	L.part(b, L.rbox(Vector3(2.3, 1.4, 2.0), 0.08), brick, Vector3(0, 0.9, -0.1))
	L.part(b, L.prism([Vector2(-1.35, 0), Vector2(0, 0.85), Vector2(1.35, 0)], 2.3), L.mat(Color(0.5, 0.36, 0.3), {"p": L.P_SHINGLES, "c2": Color(0.3, 0.2, 0.17), "s": 1.8}), Vector3(0, 1.6, -0.1))

	L.part(b, L.rbox(Vector3(0.8, 0.6, 0.1), 0.28), L.mat(Color(0.2, 0.12, 0.1)), Vector3(-0.45, 0.6, 0.92))
	L.part(b, L.rbox(Vector3(0.55, 0.38, 0.1), 0.18), L.mat(Color(1.0, 0.55, 0.15), {"emit": 1.4, "rim": 0.0}), Vector3(-0.45, 0.55, 0.95))

	L.part(b, L.rbox(Vector3(0.4, 1.1, 0.4), 0.05), brick, Vector3(0.7, 2.2, -0.5))
	L.part(b, L.rbox(Vector3(0.5, 0.1, 0.5), 0.03), L.mat(STONE), Vector3(0.7, 2.78, -0.5))

	var loaf: = L.mat(Color(0.86, 0.6, 0.3), {"p": L.P_STRIPES, "c2": Color(0.7, 0.44, 0.2), "s": 9.0})
	L.part(b, L.rbox(Vector3(0.7, 0.4, 0.06), 0.03), planks(Color(0.95, 0.85, 0.6), 3.0), Vector3(0.55, 1.25, 0.93))
	L.part(b, L.cap(0.1, 0.44), loaf, Vector3(0.55, 1.25, 0.98), Vector3(0, 0, 90))
	L.part(b, L.rbox(Vector3(0.8, 0.06, 0.3), 0.02), planks(WOOD, 3.0), Vector3(0.55, 0.62, 1.02))
	for i in 3:
		L.part(b, L.cap(0.08, 0.3), loaf, Vector3(0.3 + i * 0.25, 0.72, 1.02), Vector3(0, 30, 90))
	return root


static func press() -> Node3D:
	var root: = Node3D.new()
	var b: = Props.anim(root, Vector3.ZERO, "breathe", 1.8, 0.015)
	L.part(b, L.rbox(Vector3(1.7, 0.16, 1.7), 0.05), planks(Color(0.6, 0.42, 0.26), 2.5), Vector3(0, 0.08, 0))
	for sx in [-1, 1]:
		L.part(b, L.rbox(Vector3(0.14, 1.7, 0.14), 0.04), planks(DARKWOOD, 4.0), Vector3(sx * 0.6, 0.95, 0))
	L.part(b, L.rbox(Vector3(1.5, 0.16, 0.2), 0.04), planks(DARKWOOD, 4.0), Vector3(0, 1.75, 0))

	L.part(b, L.lathe([Vector2(0.42, 0.0), Vector2(0.48, 0.3), Vector2(0.46, 0.6), Vector2(0.38, 0.6), Vector2(0.38, 0.2)], 12), planks(Color(0.72, 0.5, 0.28), 5.0), Vector3(0, 0.16, 0))
	L.part(b, L.cyl(0.37, 0.37, 0.08, 12), L.mat(Color(1.0, 0.82, 0.1), {"p": L.P_DOTS, "c2": Color(0.45, 0.27, 0.12), "s": 8.0}), Vector3(0, 0.6, 0))
	var plate: = Props.anim(b, Vector3(0, 1.05, 0), "bob", 2.4, 0.18)
	L.part(plate, L.cyl(0.36, 0.36, 0.1, 12), planks(DARKWOOD, 5.0))
	L.part(plate, L.cyl(0.05, 0.05, 0.9, 8), L.mat(Color(0.5, 0.52, 0.58), {"gloss": 0.8}), Vector3(0, 0.45, 0))

	L.part(b, L.lathe([Vector2(0.0, 0.0), Vector2(0.12, 0.0), Vector2(0.13, 0.22), Vector2(0.05, 0.32), Vector2(0.05, 0.4), Vector2(0.0, 0.4)], 10), L.mat(Color(1.0, 0.8, 0.2), {"gloss": 1.0, "emit": 0.25}), Vector3(0.62, 0.16, 0.6))
	return root


static func stall() -> Node3D:
	var root: = Node3D.new()
	var b: = Props.anim(root, Vector3.ZERO, "breathe", 1.6, 0.012)
	var wood: = planks(Color(0.75, 0.52, 0.3), 2.5)
	for sx in [-1, 1]:
		for sz in [-1, 1]:
			L.part(b, L.rbox(Vector3(0.1, 1.7 if sz < 0 else 1.45, 0.1), 0.03), planks(DARKWOOD, 4.0), Vector3(sx * 0.78, 0.85 if sz < 0 else 0.72, sz * 0.6))

	L.part(b, L.rbox(Vector3(1.7, 0.7, 0.75), 0.06), wood, Vector3(0, 0.35, 0.25))
	L.part(b, L.rbox(Vector3(1.8, 0.08, 0.9), 0.03), planks(Color(0.85, 0.66, 0.4), 2.5), Vector3(0, 0.74, 0.25))

	L.part(b, L.rbox(Vector3(1.95, 0.07, 1.55), 0.03), L.mat(RED, {"p": L.P_PLANKS, "c2": Color(1, 0.97, 0.9), "s": 1.1}), Vector3(0, 1.62, 0.0), Vector3(10, 0, 0))
	for i in 5:
		L.part(b, L.sph(0.12, 8), L.mat(RED if i % 2 == 0 else Color(1, 0.97, 0.9)), Vector3(-0.78 + i * 0.39, 1.44, 0.76), Vector3.ZERO, Vector3(1.2, 1, 0.5))

	L.part(b, L.sph(0.13, 10), L.mat(Color(1.0, 0.52, 0.1), {"p": L.P_RIBS, "c2": Color(0.82, 0.33, 0.05)}), Vector3(-0.55, 0.88, 0.3), Vector3.ZERO, Vector3(1.1, 0.8, 1.1))
	L.part(b, L.sph(0.1, 10), L.mat(Color(0.62, 0.85, 0.4)), Vector3(-0.25, 0.86, 0.42))
	for i in 3:
		L.part(b, L.sph(0.06, 8), L.mat(Color(1, 0.97, 0.9), {"gloss": 0.5}), Vector3(0.05 + i * 0.13, 0.83, 0.3 + (i % 2) * 0.1), Vector3.ZERO, Vector3(0.85, 1.1, 0.85))
	L.part(b, L.cyl(0.11, 0.09, 0.16, 10), L.mat(Color(0.97, 0.98, 1.0), {"gloss": 0.8}), Vector3(0.6, 0.86, 0.3))

	for i in 3:
		L.part(b, L.cyl(0.09, 0.09, 0.03, 10), L.mat(GOLD, {"gloss": 1.0}), Vector3(0.62, 0.8 + i * 0.03, 0.6))
	L.part(b, L.rbox(Vector3(0.5, 0.3, 0.04), 0.02), L.mat(Color(1, 0.98, 0.9)), Vector3(0, 1.2, 0.72), Vector3(0, 0, -4))
	L.part(b, L.cyl(0.07, 0.07, 0.02, 10), L.mat(GOLD, {"gloss": 1.0}), Vector3(0, 1.2, 0.745), Vector3(90, 0, 0))
	return root


static func board() -> Node3D:
	var root: = Node3D.new()
	var b: = Props.anim(root, Vector3.ZERO, "sway", 1.8, 0.02)
	for sx in [-1, 1]:
		L.part(b, L.rbox(Vector3(0.1, 1.3, 0.1), 0.03), planks(DARKWOOD, 4.0), Vector3(sx * 0.75, 0.65, 0))
	L.part(b, L.rbox(Vector3(1.6, 0.85, 0.08), 0.04), planks(Color(0.78, 0.58, 0.36), 1.6), Vector3(0, 0.95, 0))
	L.part(b, L.prism([Vector2(-0.95, 0), Vector2(0, 0.28), Vector2(0.95, 0)], 0.3), L.mat(RED, {"p": L.P_SHINGLES, "c2": Color(0.5, 0.1, 0.1), "s": 3.0}), Vector3(0, 1.38, 0))
	var paper: = L.mat(Color(1, 0.98, 0.9))
	L.part(b, L.rbox(Vector3(0.36, 0.48, 0.02), 0.01), paper, Vector3(-0.45, 0.95, 0.05), Vector3(0, 0, 5))
	L.part(b, L.rbox(Vector3(0.36, 0.48, 0.02), 0.01), paper, Vector3(0.0, 0.93, 0.05), Vector3(0, 0, -4))
	L.part(b, L.rbox(Vector3(0.36, 0.48, 0.02), 0.01), paper, Vector3(0.45, 0.96, 0.05), Vector3(0, 0, 3))
	for i in 3:
		L.part(b, L.sph(0.035, 6), L.mat(RED, {"gloss": 1.0}), Vector3(-0.45 + i * 0.45, 1.15, 0.07))
		for k in 3:
			L.part(b, L.rbox(Vector3(0.24, 0.025, 0.01), 0.005), L.mat(Color(0.3, 0.25, 0.3)), Vector3(-0.45 + i * 0.45, 1.02 - k * 0.09, 0.065))
	return root




static func fence(mask: int) -> Node3D:
	var root: = Node3D.new()
	var wood: = planks(Color(0.82, 0.62, 0.4), 4.0)
	L.part(root, L.rbox(Vector3(0.16, 0.72, 0.16), 0.04), wood, Vector3(0, 0.36, 0))
	L.part(root, L.rbox(Vector3(0.2, 0.06, 0.2), 0.02), wood, Vector3(0, 0.73, 0))
	if mask == 0:
		mask = 3
	var dirs: = [Vector3(1, 0, 0), Vector3(-1, 0, 0), Vector3(0, 0, 1), Vector3(0, 0, -1)]
	for i in 4:
		if mask & (1 << i) == 0:
			continue
		for h in [0.26, 0.52]:
			var rail: = L.part(root, L.rbox(Vector3(0.5, 0.1, 0.06), 0.02), wood, dirs[i] * 0.25 + Vector3(0, h, 0))
			if i >= 2:
				rail.rotation.y = PI / 2.0
	return root


static func path(stone: bool) -> Node3D:
	var root: = Node3D.new()
	if stone:
		L.part(root, L.rbox(Vector3(0.98, 0.08, 0.98), 0.03), L.mat(STONE, {"p": L.P_BRICKS, "c2": Color(0.5, 0.48, 0.55), "s": 2.4, "grad": 0.05}), Vector3(0, 0.03, 0))
	else:
		L.part(root, L.rbox(Vector3(0.98, 0.06, 0.98), 0.03), L.mat(Color(0.86, 0.72, 0.5), {"p": L.P_MOTTLE, "c2": Color(0.72, 0.56, 0.36), "s": 3.0, "grad": 0.05}), Vector3(0, 0.02, 0))
	return root


static func flowers() -> Node3D:
	var root: = Node3D.new()
	L.part(root, L.lathe([Vector2(0.42, 0.0), Vector2(0.38, 0.08), Vector2(0.0, 0.1)], 10), L.mat(SOIL, {"p": L.P_MOTTLE, "s": 4.0}))
	var cols: = [Color(1.0, 0.4, 0.6), Color(1.0, 0.85, 0.2), Color(0.95, 0.95, 1.0), Color(0.7, 0.45, 1.0), Color(1.0, 0.55, 0.2)]
	for i in 5:
		var a: = TAU * i / 5.0
		var p: = Vector3(cos(a) * 0.22, 0, sin(a) * 0.22) if i < 4 else Vector3.ZERO
		var f: = Props.anim(root, p, "dance", 3.0, 0.14, i * 1.3)
		var h: = 0.32 + (i % 3) * 0.07
		L.part(f, L.cyl(0.018, 0.022, h, 5), L.mat(LEAF), Vector3(0, h * 0.5, 0))
		for k in 5:
			var pa: = TAU * k / 5.0
			L.part(f, L.sph(0.06, 6), L.mat(cols[i], {"rim": 0.5}), Vector3(cos(pa) * 0.07, h, sin(pa) * 0.07), Vector3.ZERO, Vector3(1, 0.5, 1))
		L.part(f, L.sph(0.045, 6), L.mat(Color(1.0, 0.8, 0.1)), Vector3(0, h + 0.02, 0))
	return root


static func bush(wild: bool) -> Node3D:
	var root: = Node3D.new()
	var b: = Props.anim(root, Vector3.ZERO, "breathe", 1.8, 0.03, randf() * 6.0)
	var g: = Color(0.3, 0.62, 0.22) if wild else Color(0.25, 0.6, 0.3)
	var leaf: = L.mat(g, {"p": L.P_MOTTLE, "c2": g.darkened(0.25), "s": 4.0, "rim": 0.45, "wind": 0.01})
	L.part(b, L.sph(0.34, 12), leaf, Vector3(0, 0.26, 0))
	L.part(b, L.sph(0.24, 10), leaf, Vector3(0.24, 0.2, 0.1))
	L.part(b, L.sph(0.22, 10), leaf, Vector3(-0.22, 0.18, -0.08))
	if wild:
		L.part(b, L.sph(0.2, 10), leaf, Vector3(0.0, 0.45, -0.05))
	else:
		for i in 4:
			L.part(b, L.sph(0.05, 6), L.mat(Color(1.0, 0.35, 0.5), {"rim": 0.6}), Vector3(cos(i * 1.7) * 0.28, 0.32 + (i % 2) * 0.16, sin(i * 1.7) * 0.28))
	return root


static func lamp() -> Node3D:
	var root: = Node3D.new()
	var iron: = L.mat(Color(0.2, 0.2, 0.25), {"gloss": 0.5})
	L.part(root, L.cyl(0.1, 0.13, 0.12, 8), iron, Vector3(0, 0.06, 0))
	L.part(root, L.cyl(0.035, 0.045, 1.5, 8), iron, Vector3(0, 0.8, 0))
	var head: = Props.anim(root, Vector3(0, 1.55, 0), "sway", 2.2, 0.05)
	L.part(head, L.rbox(Vector3(0.26, 0.3, 0.26), 0.05), L.mat(Color(1.0, 0.9, 0.5), {"emit": 1.6, "rim": 0.0}), Vector3(0, 0.15, 0))
	L.part(head, L.cyl(0.0, 0.24, 0.16, 4), iron, Vector3(0, 0.38, 0), Vector3(0, 45, 0))
	L.part(head, L.rbox(Vector3(0.3, 0.04, 0.3), 0.015), iron, Vector3(0, 0.0, 0))
	return root


static func bench() -> Node3D:
	var root: = Node3D.new()
	var wood: = planks(Color(0.75, 0.52, 0.3), 3.0)
	for sx in [-1, 1]:
		L.part(root, L.rbox(Vector3(0.1, 0.36, 0.42), 0.03), L.mat(Color(0.2, 0.2, 0.25)), Vector3(sx * 0.7, 0.18, 0))
	L.part(root, L.rbox(Vector3(1.7, 0.08, 0.46), 0.03), wood, Vector3(0, 0.38, 0))
	L.part(root, L.rbox(Vector3(1.7, 0.36, 0.07), 0.03), wood, Vector3(0, 0.66, -0.22), Vector3(-10, 0, 0))
	return root


static func barrel() -> Node3D:
	var root: = Node3D.new()
	L.part(root, L.lathe([Vector2(0.24, 0.0), Vector2(0.31, 0.2), Vector2(0.32, 0.4), Vector2(0.26, 0.62), Vector2(0.0, 0.62)], 12), planks(Color(0.62, 0.4, 0.22), 5.0))
	var iron: = L.mat(Color(0.3, 0.3, 0.36), {"gloss": 0.6})
	L.part(root, L.torus(0.27, 0.32), iron, Vector3(0, 0.14, 0), Vector3.ZERO, Vector3(1, 0.6, 1))
	L.part(root, L.torus(0.27, 0.32), iron, Vector3(0, 0.48, 0), Vector3.ZERO, Vector3(1, 0.6, 1))
	return root


static func flag() -> Node3D:
	var root: = Node3D.new()
	L.part(root, L.cyl(0.12, 0.16, 0.1, 8), L.mat(STONE), Vector3(0, 0.05, 0))
	L.part(root, L.cyl(0.03, 0.04, 2.2, 8), planks(DARKWOOD, 5.0), Vector3(0, 1.15, 0))
	L.part(root, L.sph(0.07, 8), L.mat(GOLD, {"gloss": 1.0}), Vector3(0, 2.3, 0))
	L.part(root, L.cloth(0.8, 0.5), L.mat(RED, {"flag": 0.25, "foff": 0.4, "p": L.P_STRIPES, "c2": GOLD, "s": 1.6}), Vector3(0.42, 1.92, 0))
	return root



static func boulder() -> Node3D:
	var root: = Node3D.new()
	var m: = L.mat(Color(0.6, 0.6, 0.67), {"p": L.P_MOTTLE, "c2": Color(0.45, 0.44, 0.53), "s": 2.0, "grad": 0.45})
	L.part(root, L.sph(0.7, 7), m, Vector3(-0.1, 0.4, 0), Vector3(20, 30, 0), Vector3(1.15, 0.95, 1.0))
	L.part(root, L.sph(0.45, 7), m, Vector3(0.55, 0.22, 0.35), Vector3(50, 10, 20), Vector3(1.1, 0.8, 1.0))
	L.part(root, L.sph(0.35, 7), m, Vector3(-0.55, 0.15, 0.5), Vector3(10, 70, 0), Vector3(1.0, 0.7, 1.1))
	L.part(root, L.sph(0.2, 8), L.mat(Color(0.4, 0.7, 0.3), {"rim": 0.5}), Vector3(0.1, 0.95, 0.1), Vector3.ZERO, Vector3(1.6, 0.35, 1.3))
	return root


static func log_pile() -> Node3D:
	var root: = Node3D.new()
	var bark: = planks(Color(0.48, 0.32, 0.2), 5.0)
	L.part(root, L.cyl(0.24, 0.27, 1.6, 10), bark, Vector3(0, 0.25, 0), Vector3(0, 0, 90))
	var ring: = L.mat(Color(0.88, 0.72, 0.48), {"p": L.P_STRIPES, "c2": Color(0.7, 0.52, 0.32), "s": 0.0})
	L.part(root, L.cyl(0.21, 0.21, 0.02, 10), ring, Vector3(0.81, 0.25, 0), Vector3(0, 0, 90))
	L.part(root, L.cyl(0.24, 0.24, 0.02, 10), ring, Vector3(-0.81, 0.25, 0), Vector3(0, 0, 90))
	L.part(root, L.cyl(0.07, 0.09, 0.3, 6), bark, Vector3(0.2, 0.52, 0.05), Vector3(0, 0, 25))
	for i in 3:
		var p: = Vector3(-0.45 + i * 0.22, 0.48, 0.12 - i * 0.06)
		L.part(root, L.cyl(0.025, 0.03, 0.12, 6), L.mat(Color(1, 0.96, 0.88)), p)
		L.part(root, L.sph(0.08, 8), L.mat(RED, {"p": L.P_DOTS, "c2": Color(1, 1, 1), "s": 9.0}), p + Vector3(0, 0.07, 0), Vector3.ZERO, Vector3(1, 0.6, 1))
	return root



static func site(size: Vector2i) -> Node3D:
	var root: = Node3D.new()
	var w: = size.x - 0.3
	var d: = size.y - 0.3
	var wood: = planks(Color(0.85, 0.66, 0.4), 4.0)
	L.part(root, L.rbox(Vector3(w, 0.1, d), 0.04), L.mat(SOIL, {"p": L.P_MOTTLE, "s": 3.0}), Vector3(0, 0.04, 0))
	var h: float = 0.9 + min(size.x, size.y) * 0.25
	for sx in [-1, 1]:
		for sz in [-1, 1]:
			L.part(root, L.rbox(Vector3(0.1, h, 0.1), 0.03), wood, Vector3(sx * w * 0.5, h * 0.5, sz * d * 0.5))
	for s in [-1, 1]:
		L.part(root, L.rbox(Vector3(w, 0.08, 0.08), 0.02), wood, Vector3(0, h * 0.95, s * d * 0.5))
		L.part(root, L.rbox(Vector3(0.08, 0.08, d), 0.02), wood, Vector3(s * w * 0.5, h * 0.95, 0))
		L.part(root, L.rbox(Vector3(sqrt(w * w + h * h) * 0.9, 0.06, 0.06), 0.02), wood, Vector3(0, h * 0.5, s * d * 0.5), Vector3(0, 0, s * rad_to_deg(atan2(h, w))))

	for i in 3:
		L.part(root, L.rbox(Vector3(min(w, 1.0), 0.07, 0.2), 0.02), planks(WOOD, 4.0), Vector3(0, 0.13 + i * 0.075, 0), Vector3(0, i * 9.0 - 9.0, 0))
	return root






static func crop(kind: String, stage: int) -> Node3D:
	var look: Dictionary = D.CROPS[kind]["look"]
	var root: = Node3D.new()
	var spots: = [Vector3(-0.45, 0.14, -0.45), Vector3(0.45, 0.14, -0.45), Vector3(-0.45, 0.14, 0.45), Vector3(0.45, 0.14, 0.45)]
	match look["form"]:
		"raiz", "cereal":

			spots = [Vector3(-0.5, 0.14, -0.5), Vector3(0.5, 0.14, -0.5), Vector3(0, 0.14, 0), Vector3(-0.5, 0.14, 0.5), Vector3(0.5, 0.14, 0.5)]
		"arvore":
			spots = [Vector3(0, 0.14, 0)]
		"rasteira":
			if look.get("head", "") == "abobora" and stage == 2:
				spots = [Vector3(0, 0.14, 0), Vector3(-0.55, 0.14, 0.55), Vector3(0.6, 0.14, -0.5)]
	for i in spots.size():
		var p: = plant(kind, stage, i)
		p.position = spots[i]
		p.rotation.y = i * 1.9
		root.add_child(p)
	return root


static func _sprout(tint: Color) -> Node3D:
	var n: = Node3D.new()
	var m: = L.mat(tint, {"rim": 0.5, "wind": 0.15})
	L.part(n, L.cyl(0.012, 0.018, 0.14, 5), m, Vector3(0, 0.07, 0))
	L.part(n, L.sph(0.07, 6), m, Vector3(0.06, 0.15, 0), Vector3(0, 0, -30), Vector3(1.2, 0.3, 0.7))
	L.part(n, L.sph(0.07, 6), m, Vector3(-0.06, 0.15, 0), Vector3(0, 0, 30), Vector3(1.2, 0.3, 0.7))
	return n



static func plant(kind: String, stage: int, i: int) -> Node3D:
	var look: Dictionary = D.CROPS[kind]["look"]
	if stage == 0:
		return _sprout(Color(0.45, 0.8, 0.3))
	var n: = Node3D.new()
	var ripe: = stage == 2
	var form: String = look["form"]
	var sways: bool = ripe and form != "arvore" and look.get("top", "") != "flor" and look.get("head", "") != "abobora"
	var body: Node3D = Props.anim(n, Vector3.ZERO, "dance", 4.5, 0.16, i * 0.8) if sways else n
	var leaf: Color = look["leaf"]
	var fruit: Color = look["fruit"]
	match form:
		"raiz": _f_raiz(body, leaf, fruit, ripe)
		"cereal": _f_cereal(body, leaf, fruit, ripe)
		"pe": _f_pe(n, body, look, ripe, i)
		"rasteira": _f_rasteira(n, body, look, ripe, i)
		"arbusto": _f_arbusto(body, look, ripe)
		"arvore": _f_arvore(n, leaf, fruit, ripe)
	return n



static func _f_raiz(body: Node3D, leaf: Color, fruit: Color, ripe: bool) -> void :
	L.part(body, Props.carrot_top_mesh(), L.mat(leaf, {"wind": 0.1, "rim": 0.5}), Vector3.ZERO, Vector3.ZERO, Vector3.ONE * (1.0 if ripe else 0.6))
	if ripe:
		L.part(body, L.sph(0.08, 8), L.mat(fruit, {"gloss": 0.3}), Vector3(0, 0.02, 0))



static func _f_cereal(body: Node3D, leaf: Color, fruit: Color, ripe: bool) -> void :
	for k in 3:
		L.part(body, Props.wheat_mesh(), L.mat(fruit if ripe else leaf, {"wind": 0.09, "rim": 0.5, "grad": 0.0}), Vector3(cos(k * 2.1) * 0.12, 0, sin(k * 2.1) * 0.12), Vector3.ZERO, Vector3(1.2, 0.95 if ripe else 0.55, 1.2))



static func _f_pe(n: Node3D, body: Node3D, look: Dictionary, ripe: bool, i: int) -> void :
	var g: = L.mat(look["leaf"], {"rim": 0.4})
	if look["top"] == "flor":
		if ripe:
			var sf: = Props.sunflower(i * 0.7)
			sf.scale = Vector3.ONE * 0.85
			n.add_child(sf)
		else:
			L.part(body, L.cyl(0.03, 0.04, 0.6, 6), g, Vector3(0, 0.3, 0))
			L.part(body, L.sph(0.13, 8), g, Vector3(0.12, 0.3, 0), Vector3(0, 0, -30), Vector3(1.3, 0.2, 0.7))
			L.part(body, L.sph(0.1, 8), L.mat(Color(0.5, 0.75, 0.25)), Vector3(0, 0.64, 0))
		return
	var h: float = look["h"] if ripe else look["h"] * 0.56
	L.part(body, L.cyl(0.03, 0.045, h, 6), g, Vector3(0, h * 0.5, 0))
	for k in 4:
		L.part(body, L.sph(0.2, 6), g, Vector3(cos(k * 1.6) * 0.14, h * (0.35 + k * 0.14), sin(k * 1.6) * 0.14), Vector3(0, - rad_to_deg(k * 1.6), -35), Vector3(1.3, 0.14, 0.4))
	if ripe:
		var fc: Color = look["fruit"]
		for k in 2:
			L.part(body, L.cap(0.07, 0.3), L.mat(fc, {"p": L.P_DOTS, "c2": fc.darkened(0.25), "s": 9.0, "gloss": 0.3}), Vector3(0.09 * (k * 2 - 1), h * (0.5 + k * 0.18), 0.03), Vector3(0, 0, -18 * (k * 2 - 1)))
		L.part(body, L.cyl(0.0, 0.05, 0.2, 5), L.mat(STRAW), Vector3(0, h + 0.08, 0))



static func _f_rasteira(n: Node3D, body: Node3D, look: Dictionary, ripe: bool, i: int) -> void :
	var leaf: Color = look["leaf"]
	var fruit: Color = look["fruit"]
	match look["head"]:
		"repolho":
			body.add_child(Props.cabbage(1.25 if ripe else 0.65))
		"folhas":

			var s: = 1.15 if ripe else 0.6
			var fm: = L.mat(fruit, {"rim": 0.5})
			var lm: = L.mat(leaf, {"rim": 0.4})
			L.part(body, L.sph(0.16, 10), fm, Vector3(0, 0.12 * s, 0), Vector3.ZERO, Vector3(s, 0.8 * s, s))
			for k in 7:
				var a: = TAU * k / 7.0
				L.part(body, L.sph(0.2, 8), lm if k % 2 == 0 else fm, Vector3(cos(a) * 0.17 * s, 0.1 * s, sin(a) * 0.17 * s), Vector3(0, - rad_to_deg(a), 55), Vector3(0.22 * s, 0.85 * s, 0.8 * s))
		"melancia":

			var big: = 1.0 if ripe else 0.45
			L.part(body, L.sph(0.2, 8), L.mat(leaf), Vector3(-0.18, 0.04, -0.12), Vector3(0, 40, 0), Vector3(1.3, 0.15, 1.0))
			L.part(body, L.sph(0.2, 8), L.mat(leaf), Vector3(0.2, 0.04, 0.1), Vector3(0, -30, 0), Vector3(1.2, 0.15, 0.9))
			L.part(body, L.sph(0.26 * big, 12), L.mat(fruit, {"p": L.P_STRIPES, "c2": fruit.darkened(0.45), "s": 7.0, "gloss": 0.5, "rim": 0.4}), Vector3(0, 0.2 * big, 0), Vector3(0, 30, 90), Vector3(1.0, 1.35, 1.0))
		"abobora":
			if ripe:
				n.add_child(Props.pumpkin([1.5, 0.75, 0.6][i % 3], i * 2.0))
			else:
				L.part(body, L.sph(0.2, 8), L.mat(leaf), Vector3(0.1, 0.05, 0.05), Vector3(0, 30, 0), Vector3(1.3, 0.15, 1.0))
				L.part(body, L.sph(0.2, 8), L.mat(leaf), Vector3(-0.12, 0.04, -0.08), Vector3(0, -50, 0), Vector3(1.2, 0.15, 0.9))
				L.part(body, L.sph(0.13, 10), L.mat(Color(0.55, 0.75, 0.25), {"p": L.P_RIBS, "c2": Color(0.4, 0.6, 0.2)}), Vector3(0, 0.1, 0.12), Vector3.ZERO, Vector3(1.1, 0.8, 1.1))



static func _f_arbusto(body: Node3D, look: Dictionary, ripe: bool) -> void :
	var leaf: Color = look["leaf"]
	var s: = 1.0 if ripe else 0.62
	var lm: = L.mat(leaf, {"p": L.P_MOTTLE, "c2": leaf.darkened(0.25), "s": 5.0, "rim": 0.45, "wind": 0.02})
	L.part(body, L.cyl(0.018, 0.022, 0.75 * s, 5), L.mat(Color(0.55, 0.38, 0.22)), Vector3(0, 0.37 * s, 0))
	L.part(body, L.sph(0.2, 10), lm, Vector3(0, 0.26 * s, 0), Vector3.ZERO, Vector3(s, s * 1.1, s))
	L.part(body, L.sph(0.15, 8), lm, Vector3(0.1 * s, 0.48 * s, 0.03), Vector3.ZERO, Vector3(s, s, s))
	L.part(body, L.sph(0.13, 8), lm, Vector3(-0.09 * s, 0.4 * s, -0.06), Vector3.ZERO, Vector3(s, s, s))
	if ripe:
		var fm: = L.mat(look["fruit"], {"gloss": 0.5, "rim": 0.5})
		for k in 5:
			var a: = TAU * k / 5.0 + 0.4
			var pos: = Vector3(cos(a) * 0.19, 0.2 + (k % 3) * 0.13, sin(a) * 0.19)
			if look.get("pod", "") == "vagem":
				L.part(body, L.cap(0.028, 0.2), fm, pos, Vector3(12, 0, 18 * (k % 2 * 2 - 1)))
			else:
				L.part(body, L.sph(0.06, 8), fm, pos)



static func _f_arvore(n: Node3D, leaf: Color, fruit: Color, ripe: bool) -> void :
	var trunk: = L.mat(Color(0.5, 0.33, 0.2), {"p": L.P_PLANKS, "c2": Color(0.33, 0.2, 0.12), "s": 3.0})
	L.part(n, L.lathe([Vector2(0.2, 0), Vector2(0.12, 0.4), Vector2(0.1, 1.0), Vector2(0.0, 1.15)], 8), trunk)
	var can: = Props.anim(n, Vector3(0, 0.95, 0), "breathe", 1.5, 0.03, 0.7)
	var lm: = L.mat(leaf, {"p": L.P_MOTTLE, "c2": leaf.darkened(0.25), "s": 3.0, "rim": 0.45, "wind": 0.012})
	L.part(can, L.sph(0.55, 14), lm, Vector3(0, 0.4, 0))
	for k in 4:
		var a: = TAU * k / 4.0 + 0.5
		L.part(can, L.sph(0.38, 12), lm, Vector3(cos(a) * 0.4, 0.25 + (k % 2) * 0.25, sin(a) * 0.4))
	if ripe:
		var fm: = L.mat(fruit, {"gloss": 0.8, "rim": 0.4})
		for k in 7:
			var a: = TAU * k / 7.0
			L.part(can, L.sph(0.085, 8), fm, Vector3(0, 0.4, 0) + Vector3(cos(a) * 0.58, sin(k * 2.3) * 0.3, sin(a) * 0.58))



static func product(name: String) -> Node3D:
	for pm: Variant in _packs():
		var pn: Node3D = pm.product(name)
		if pn != null:
			return pn
	var n: = Node3D.new()
	match name:
		"ovos":
			L.part(n, L.sph(0.2, 14), L.mat(Color(1, 0.97, 0.9), {"gloss": 0.6, "rim": 0.5}), Vector3.ZERO, Vector3.ZERO, Vector3(0.85, 1.12, 0.85))
		"leite":
			L.part(n, L.lathe([Vector2(0.0, -0.2), Vector2(0.14, -0.2), Vector2(0.15, 0.05), Vector2(0.07, 0.16), Vector2(0.07, 0.24), Vector2(0.0, 0.24)], 12), L.mat(Color(0.97, 0.98, 1.0), {"gloss": 0.9, "rim": 0.6}))
			L.part(n, L.cyl(0.08, 0.08, 0.05, 10), L.mat(Color(0.3, 0.55, 0.95), {"gloss": 0.6}), Vector3(0, 0.26, 0))
		"farinha", "racao":
			var sack: = Color(0.95, 0.9, 0.8) if name == "farinha" else Color(0.8, 0.62, 0.36)
			L.part(n, L.lathe([Vector2(0.0, -0.2), Vector2(0.17, -0.18), Vector2(0.2, 0.05), Vector2(0.1, 0.2), Vector2(0.14, 0.27), Vector2(0.0, 0.27)], 10), L.mat(sack, {"p": L.P_STRAW, "c2": sack.darkened(0.2)}))
		"pao":
			L.part(n, L.cap(0.13, 0.5), L.mat(Color(0.86, 0.6, 0.3), {"p": L.P_STRIPES, "c2": Color(0.7, 0.44, 0.2), "s": 9.0}), Vector3.ZERO, Vector3(0, 0, 90))
		"oleo":
			L.part(n, L.lathe([Vector2(0.0, -0.2), Vector2(0.13, -0.2), Vector2(0.14, 0.05), Vector2(0.05, 0.16), Vector2(0.05, 0.26), Vector2(0.0, 0.26)], 10), L.mat(Color(1.0, 0.8, 0.2), {"gloss": 1.0, "emit": 0.25}))
		"torta":
			L.part(n, L.cyl(0.24, 0.2, 0.12, 12), L.mat(Color(0.9, 0.68, 0.38)))
			L.part(n, L.cyl(0.2, 0.2, 0.04, 12), L.mat(Color(1.0, 0.52, 0.1)), Vector3(0, 0.07, 0))
		"milho":
			L.part(n, L.cap(0.1, 0.42), L.mat(Color(1.0, 0.85, 0.2), {"p": L.P_DOTS, "c2": Color(0.9, 0.62, 0.1), "s": 9.0, "gloss": 0.3}))
			L.part(n, L.cyl(0.0, 0.09, 0.3, 6), L.mat(LEAF), Vector3(0.08, -0.14, 0), Vector3(0, 0, -25))
		"repolho":
			n.add_child(Props.cabbage(0.9))
		"alface":
			L.part(n, L.sph(0.17, 10), L.mat(Color(0.72, 0.93, 0.45), {"rim": 0.5}), Vector3.ZERO, Vector3.ZERO, Vector3(1.0, 0.8, 1.0))
			for k in 5:
				var a: = TAU * k / 5.0
				L.part(n, L.sph(0.16, 8), L.mat(Color(0.5, 0.82, 0.32), {"rim": 0.4}), Vector3(cos(a) * 0.13, -0.02, sin(a) * 0.13), Vector3(0, - rad_to_deg(a), 50), Vector3(0.25, 0.9, 0.8))
		"feijao":
			L.part(n, L.cap(0.06, 0.42), L.mat(Color(0.5, 0.22, 0.45), {"gloss": 0.6, "rim": 0.5}), Vector3.ZERO, Vector3(0, 0, 60))
			L.part(n, L.cap(0.05, 0.34), L.mat(Color(0.6, 0.3, 0.52), {"gloss": 0.6}), Vector3(0.03, -0.1, 0.04), Vector3(0, 0, 80))
		"maca":
			L.part(n, L.sph(0.19, 12), L.mat(Color(0.95, 0.15, 0.15), {"gloss": 0.9, "rim": 0.4}), Vector3.ZERO, Vector3.ZERO, Vector3(1.0, 0.92, 1.0))
			L.part(n, L.cyl(0.012, 0.012, 0.1, 5), L.mat(DARKWOOD), Vector3(0, 0.2, 0))
			L.part(n, L.sph(0.06, 6), L.mat(LEAF), Vector3(0.06, 0.22, 0), Vector3(0, 0, -30), Vector3(1.3, 0.3, 0.7))
		"la":
			var wm: = L.mat(Color(0.99, 0.97, 0.93), {"p": L.P_MOTTLE, "c2": Color(0.86, 0.84, 0.84), "s": 5.0, "rim": 0.6})
			L.part(n, L.sph(0.16, 10), wm)
			for k in 5:
				var a2: = TAU * k / 5.0
				L.part(n, L.sph(0.1, 8), wm, Vector3(cos(a2) * 0.13, sin(k * 1.7) * 0.07, sin(a2) * 0.13))
		"trufa":
			L.part(n, L.sph(0.17, 10), L.mat(Color(0.3, 0.2, 0.16), {"p": L.P_DOTS, "c2": Color(0.18, 0.12, 0.1), "s": 8.0}), Vector3.ZERO, Vector3.ZERO, Vector3(1.1, 0.85, 0.95))
			L.part(n, L.sph(0.09, 8), L.mat(Color(0.3, 0.2, 0.16)), Vector3(0.12, 0.08, 0.02))
		"pelo":
			L.part(n, L.sph(0.17, 12), L.mat(Color(0.95, 0.88, 0.84), {"rim": 0.9}))
			L.part(n, L.sph(0.07, 8), L.mat(Color(1.0, 0.7, 0.78), {"gloss": 0.4}), Vector3(0, 0.16, 0), Vector3.ZERO, Vector3(1.6, 0.5, 0.6))
		"peixe":

			var fm: = L.mat(Color(0.5, 0.75, 0.95), {"gloss": 0.7, "rim": 0.5, "p": L.P_DOTS, "c2": Color(0.35, 0.58, 0.88), "s": 7.0})
			var fin: = L.mat(Color(0.3, 0.5, 0.85), {"rim": 0.4})
			L.part(n, L.sph(0.17, 12), fm, Vector3.ZERO, Vector3.ZERO, Vector3(1.45, 0.95, 0.6))
			L.part(n, L.sph(0.13, 8), L.mat(Color(0.9, 0.96, 1.0)), Vector3(0.02, -0.06, 0), Vector3.ZERO, Vector3(1.4, 0.5, 0.55))
			L.part(n, L.cyl(0.0, 0.13, 0.17, 4), fin, Vector3(-0.3, 0, 0), Vector3(0, 0, 90), Vector3(1.0, 1.0, 0.3))
			L.part(n, L.cyl(0.0, 0.08, 0.12, 4), fin, Vector3(0.0, 0.17, 0), Vector3(0, 0, -20), Vector3(1.4, 1.0, 0.25))
			L.part(n, L.sph(0.045, 8), L.mat(Color(1, 1, 1), {"gloss": 0.6}), Vector3(0.16, 0.04, 0.08))
			L.part(n, L.sph(0.025, 6), L.mat(Color(0.06, 0.05, 0.08), {"gloss": 1.0}), Vector3(0.18, 0.04, 0.11))
		"moedas":
			L.part(n, L.cyl(0.2, 0.2, 0.06, 14), L.mat(GOLD, {"gloss": 1.0, "rim": 0.6}), Vector3.ZERO, Vector3(90, 0, 0))
			L.part(n, L.cyl(0.13, 0.13, 0.07, 12), L.mat(Color(1.0, 0.9, 0.4), {"gloss": 1.0}), Vector3.ZERO, Vector3(90, 0, 0))
		"graos":
			L.part(n, L.lathe([Vector2(0.0, -0.2), Vector2(0.17, -0.18), Vector2(0.2, 0.05), Vector2(0.1, 0.2), Vector2(0.14, 0.27), Vector2(0.0, 0.27)], 10), L.mat(Color(0.95, 0.75, 0.3), {"p": L.P_STRAW, "c2": Color(0.75, 0.55, 0.2), "s": 5.0}))
		"madeira":
			for lp: Vector3 in [Vector3(-0.09, -0.08, 0), Vector3(0.09, -0.08, 0), Vector3(0, 0.07, 0)]:
				L.part(n, L.cyl(0.085, 0.085, 0.42, 8), planks(Color(0.62, 0.4, 0.22), 6.0), lp, Vector3(90, 0, 0))
		"pedra":
			L.part(n, L.sph(0.17, 7), L.mat(STONE, {"p": L.P_MOTTLE, "c2": Color(0.5, 0.48, 0.55), "s": 6.0}), Vector3(-0.05, -0.04, 0), Vector3.ZERO, Vector3(1.1, 0.8, 0.9))
			L.part(n, L.sph(0.11, 6), L.mat(STONE.lightened(0.1)), Vector3(0.12, 0.02, 0.06))
		"girassol":
			L.part(n, L.cyl(0.2, 0.2, 0.04, 12), L.mat(Color(1.0, 0.78, 0.1)), Vector3.ZERO, Vector3(90, 0, 0))
			L.part(n, L.cyl(0.11, 0.11, 0.06, 10), L.mat(Color(0.45, 0.28, 0.15), {"p": L.P_DOTS, "c2": Color(0.3, 0.18, 0.1), "s": 12.0}), Vector3.ZERO, Vector3(90, 0, 0))
		"abobora":
			n.add_child(_scaled(Props.pumpkin(1.0, 0.0), 0.45))
		"plumas":
			for k in 3:
				L.part(n, L.sph(0.16, 8), L.mat([Color(0.75, 0.45, 0.2), Color(0.45, 0.3, 0.22), Color(0.95, 0.9, 0.85)][k], {"rim": 0.5}), Vector3((k - 1) * 0.1, 0, 0), Vector3(0, 0, (1 - k) * 25), Vector3(0.35, 1.5, 0.12))
		"queijo":
			L.part(n, L.cyl(0.22, 0.22, 0.16, 12), L.mat(Color(1.0, 0.82, 0.25), {"p": L.P_DOTS, "c2": Color(0.9, 0.62, 0.1), "s": 5.0, "gloss": 0.4}))
		"manteiga":
			L.part(n, L.rbox(Vector3(0.34, 0.18, 0.2), 0.04), L.mat(Color(1.0, 0.92, 0.55), {"gloss": 0.8}))
		"tapioca":
			L.part(n, L.cyl(0.22, 0.22, 0.05, 12), L.mat(Color(0.98, 0.96, 0.9)), Vector3.ZERO, Vector3(0, 0, 12))
			L.part(n, L.cyl(0.2, 0.2, 0.04, 12), L.mat(Color(0.98, 0.96, 0.9)), Vector3(0.02, 0.06, 0), Vector3(0, 0, -8))
		"molho", "pure", "suco", "geleia":

			var jar: Color = {"molho": Color(0.9, 0.2, 0.12), "pure": Color(0.95, 0.85, 0.55), "suco": Color(1.0, 0.62, 0.1), "geleia": Color(0.85, 0.15, 0.4)}[name]
			L.part(n, L.lathe([Vector2(0.0, -0.2), Vector2(0.15, -0.2), Vector2(0.16, 0.08), Vector2(0.11, 0.14), Vector2(0.0, 0.14)], 10), L.mat(jar, {"gloss": 1.0, "rim": 0.5}))
			L.part(n, L.cyl(0.12, 0.12, 0.06, 10), L.mat(Color(0.95, 0.9, 0.8), {"p": L.P_STRIPES, "c2": Color(0.85, 0.3, 0.3), "s": 8.0}), Vector3(0, 0.18, 0))
		_:

			var fc: = GOLD
			for ck: String in D.CROPS:
				if D.CROPS[ck]["out"].has(name):
					fc = D.CROPS[ck]["look"]["fruit"]
			L.part(n, L.sph(0.18, 10), L.mat(fc, {"gloss": 0.8, "rim": 0.4}))
	return n
