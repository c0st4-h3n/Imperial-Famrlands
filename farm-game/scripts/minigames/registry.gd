extends RefCounted


const LIST: = {
	"cercadinho": "res://scripts/minigames/cercadinho.gd", 
	"combo": "res://scripts/minigames/combo.gd", 
	"carrocas": "res://scripts/minigames/carrocas.gd", 
	"dado": "res://scripts/minigames/dado.gd", 
	"bando": "res://scripts/minigames/bando.gd", 
	"catapulta": "res://scripts/minigames/catapulta.gd", 
	"sobrevivente": "res://scripts/minigames/sobrevivente.gd", 
	"cozinha": "res://scripts/minigames/cozinha.gd", 
	"resgate": "res://scripts/minigames/resgate.gd", 
	"pesca": "res://scripts/minigames/pesca.gd", 
	"expedicao": "res://scripts/minigames/expedicao.gd", 
}




const OPEN_ALL: = true



const TICKETS: = {
	"cercadinho": {"name": "Estaca", "plural": "Estacas", "color": Color(0.72, 0.5, 0.28)}, 
	"combo": {"name": "Fita da Feira", "plural": "Fitas da Feira", "color": Color(0.92, 0.3, 0.45)}, 
	"carrocas": {"name": "Ferradura", "plural": "Ferraduras", "color": Color(0.62, 0.64, 0.7)}, 
	"dado": {"name": "Coroa", "plural": "Coroas", "color": Color(0.98, 0.74, 0.12)}, 
	"bando": {"name": "Pena", "plural": "Penas", "color": Color(0.35, 0.62, 0.95)}, 
	"catapulta": {"name": "Ovo Dourado", "plural": "Ovos Dourados", "color": Color(1.0, 0.82, 0.25)}, 
	"sobrevivente": {"name": "Milho", "plural": "Milhos", "color": Color(0.98, 0.84, 0.3)}, 
	"cozinha": {"name": "Colher de Pau", "plural": "Colheres de Pau", "color": Color(0.8, 0.55, 0.3)}, 
	"resgate": {"name": "Pino de Ouro", "plural": "Pinos de Ouro", "color": Color(0.95, 0.7, 0.15)}, 
	"pesca": {"name": "Escama", "plural": "Escamas", "color": Color(0.3, 0.78, 0.8)}, 
	"expedicao": {"name": "Mapa do Tesouro", "plural": "Mapas do Tesouro", "color": Color(0.85, 0.7, 0.45)}, 
}


static func ids() -> Array:
	return LIST.keys()


static func script_of(id: String) -> GDScript:
	return load(LIST[id])


static func info(id: String) -> Dictionary:
	return script_of(id).INFO



static func featured(now: float) -> String:
	var all: = ids()
	if all.is_empty():
		return ""
	all.sort()
	return all[int(now / 604800.0) % all.size()]



static func _decl(id: String, cname: String, fn: String, arg: Variant = null) -> Variant:
	var sc: = script_of(id)
	var cm: = sc.get_script_constant_map()
	if cm.has(cname):
		return cm[cname]
	return sc.call(fn) if arg == null else sc.call(fn, arg)


static func levels(id: String) -> Array:
	var l: Array = _decl(id, "LEVELS", "levels")
	return l if not l.is_empty() else [{}]


static func level_count(id: String) -> int:
	return levels(id).size()



static func worlds(id: String) -> Array:
	var w: Array = _decl(id, "WORLDS", "worlds")
	if w.is_empty():
		return [{"name": "Festival", "from": 1, "to": level_count(id), "stars_needed": 0}]
	return w


static func shop(id: String) -> Array:
	var own: Array = _decl(id, "SHOP", "shop")
	var out: = own.duplicate()
	var seen: = {}
	for it: Dictionary in own:
		seen[String(it.get("id", ""))] = true
	for it: Dictionary in generic_ups(id):
		if not seen.has(String(it["id"])):
			out.append(it)
	# Fase 6: equipamentos (nível 1–5) na aba Equipamentos da vitrine
	var P: GDScript = load("res://scripts/minigames/prog.gd")
	for g: Dictionary in P.gear_list(id):
		if not seen.has(String(g["id"])):
			out.append(P.gear_shop_item(g))
	return out


# ---------------------------------------------------------------- Fase 5: partida sorteada
# Veja o contrato completo no topo de base.gd.

# Faixa de fases sorteadas pelo adaptador (fração do total de fases): Pimenta 0
# fica no começo; cada Pimenta empurra a janela para o fim.
const BAND_BASE: = 0.25
const BAND_STEP: = 0.15


# O jogo se declara convertido com `const RUN_MODE := true`: aí a moldura não
# sorteia fase, só entrega ctx.run e o jogo monta a partida sozinho.
static func run_mode(id: String) -> bool:
	return bool(script_of(id).get_script_constant_map().get("RUN_MODE", false))


# Fase que o adaptador roda como "partida" (jogos ainda não convertidos).
static func pick_level(id: String, seed: int, pimenta: int) -> int:
	var n: = level_count(id)
	if n <= 1:
		return 1
	var p: = clampi(pimenta, 0, 5)
	var lo: = clampi(int(floor(n * p * BAND_STEP)) + 1, 1, n)
	var hi: = clampi(int(ceil(n * (BAND_BASE + p * BAND_STEP))), lo, n)
	var r: = RandomNumberGenerator.new()
	r.seed = seed
	return r.randi_range(lo, hi)


# Melhorias genéricas (tipo "upgrade") que todo jogo ganha nesta onda e que já
# funcionam pelo adaptador (a moldura aplica o efeito em state.mg_run_finish /
# mg_run_new). As melhorias específicas de cada jogo chegam nas próximas ondas.
const UP_BOLSO: = "up_bolso"
const UP_CESTO: = "up_cesto"
const UP_KIT: = "up_kit"


static func generic_ups(id: String) -> Array:
	var tk: Dictionary = TICKETS.get(id, {"name": "Ficha", "plural": "Fichas"})
	var pl: String = String(tk["plural"]).to_lower()
	var out: = [
		{"id": UP_BOLSO, "name": "Bolso Fundo", "kind": "upgrade", "tab": "sempre", "price": 6, "prices": [6, 14, 28],
			"desc": "Cada vitória rende %s a mais." % pl,
			"effects": ["+1 %s por vitória" % tk["name"].to_lower(), "+2 %s por vitória" % pl, "+3 %s por vitória" % pl]},
		{"id": UP_CESTO, "name": "Cesto Maior", "kind": "upgrade", "tab": "sempre", "price": 8, "prices": [8, 18, 36],
			"desc": "Todo prêmio que vai para o estoque da fazenda vem maior.",
			"effects": ["Prêmios +10%", "Prêmios +20%", "Prêmios +30%"]},
	]
	var boost: = first_boost(id)
	if boost != "":
		out.append({"id": UP_KIT, "name": "Kit de Partida", "kind": "upgrade", "tab": "sempre", "price": 10, "prices": [10, 24],
			"desc": "Começa toda partida com consumível grátis (se não usar, ele não fica).",
			"effects": ["1 consumível grátis por partida", "2 consumíveis grátis por partida"], "item": boost})
	return out


# Primeiro consumível (boost) da loja do próprio jogo, usado pelo Kit de Partida.
static func first_boost(id: String) -> String:
	for it: Dictionary in _decl(id, "SHOP", "shop"):
		if String(it.get("kind", "perm")) == "boost":
			return String(it["id"])
	return ""


static func upgrades(id: String) -> Array:
	var out: = []
	for it: Dictionary in shop(id):
		if String(it.get("kind", "")) == "upgrade":
			out.append(it)
	return out


static func item(id: String, item_id: String) -> Dictionary:
	for it: Dictionary in shop(id):
		if String(it.get("id", "")) == item_id:
			return it
	return {}


# Modelos de missão: o jogo declara `static func missions() -> Array` com
# {id, text, stat, goal, reward, mode?: "sum"|"max"}; quem não declara usa estes.
# Stats que a moldura sempre manda: vitorias, partidas, pontos (max), chefes,
# pimenta_vitorias, pecas, desafios. O jogo pode somar os seus em finish(..., {stats: {...}}).
const MISSIONS_GENERIC: = [
	{"id": "vencer1", "text": "Vença 1 partida", "stat": "vitorias", "goal": 1, "reward": 3},
	{"id": "jogar3", "text": "Jogue 3 partidas", "stat": "partidas", "goal": 3, "reward": 3},
	{"id": "vencer2", "text": "Vença 2 partidas", "stat": "vitorias", "goal": 2, "reward": 5},
	{"id": "pontos", "text": "Faça %d pontos numa partida", "stat": "pontos", "goal": 0, "mode": "max", "reward": 4},
	{"id": "jogar2", "text": "Jogue 2 partidas", "stat": "partidas", "goal": 2, "reward": 2},
	{"id": "desafio", "text": "Jogue o Desafio do Dia", "stat": "desafios", "goal": 1, "reward": 3},
]


static func missions(id: String) -> Array:
	var m: Array = script_of(id).call("missions")
	return m if not m.is_empty() else MISSIONS_GENERIC


# Coleção: o jogo declara `static func collection() -> Array` com
# [{id, name, color?, rare?}] e reporta peças com finish(..., {col: [ids]}).
# Para os jogos que já tinham algo parecido no meta antigo, a moldura monta o
# catálogo daqui e lê as peças do meta antigo (adaptador).
static func collection(id: String) -> Array:
	var c: Array = script_of(id).call("collection")
	if not c.is_empty():
		return c
	match id:
		"pesca":
			var out: = []
			for w: Array in script_of(id).FISH:
				for f: Dictionary in w:
					out.append({"id": "peixe_" + String(f["id"]), "name": String(f["name"]), "color": f["color"],
						"color2": f.get("color2", f["color"]), "rare": String(f.get("rarity", "comum")), "shape": "peixe"})
			return out
		"sobrevivente":
			var out: = []
			var names: Array = script_of(id).K_NAME
			var bosses: Array = script_of(id).BOSSES
			var cols: = [Color(0.32, 0.34, 0.5), Color(0.45, 0.75, 0.3), Color(0.55, 0.8, 0.25), Color(0.5, 0.36, 0.25),
				Color(0.25, 0.2, 0.4), Color(0.6, 0.58, 0.62), Color(0.85, 0.9, 1.0), Color(0.45, 0.3, 0.2), Color(0.95, 0.55, 0.15)]
			for k in names.size():
				out.append({"id": "praga_%d" % k, "name": String(names[k]), "color": cols[k % cols.size()],
					"rare": "chefe" if k in bosses else "comum", "shape": "bicho"})
			return out
		"expedicao":
			var out: = []
			var dd: GDScript = load("res://scripts/minigames/expedicao_dados.gd")
			for rid: String in dd.RELIC_ORDER:
				var r: Dictionary = dd.RELICS[rid]
				out.append({"id": "reliquia_" + rid, "name": String(r["name"]), "color": r.get("color", Color.GOLD), "rare": "rara", "shape": "reliquia"})
			return out
		"combo":
			var out: = []
			var n: int = script_of(id).chest_count()
			var cols: = [Color(0.72, 0.5, 0.28), Color(0.62, 0.64, 0.7), Color(0.98, 0.74, 0.12), Color(0.35, 0.62, 0.95), Color(0.92, 0.3, 0.45), Color(0.5, 0.3, 0.7)]
			for i in n:
				out.append({"id": "bau_%d" % (i + 1), "name": "Baú %d da Feira" % (i + 1), "color": cols[i % cols.size()], "rare": "rara" if i >= n - 1 else "comum", "shape": "bau"})
			return out
	return []


# Peças que o meta antigo do jogo já prova que o jogador tem (adaptador).
static func legacy_col(id: String, meta: Dictionary) -> Array:
	var out: = []
	match id:
		"pesca":
			var dex: Variant = meta.get("dex", {})
			if dex is Dictionary:
				for k: Variant in dex:
					out.append("peixe_" + str(k))
		"sobrevivente":
			var alm: Variant = meta.get("alm", {})
			if alm is Dictionary:
				for k: Variant in alm:
					if int(alm[k]) > 0:
						out.append("praga_" + str(k))
		"expedicao":
			var rl: Variant = meta.get("relics", [])
			if rl is Array:
				for r: Variant in rl:
					out.append("reliquia_" + str(r))
		"combo":
			for i in int(meta.get("baus", 0)):
				out.append("bau_%d" % (i + 1))
	return out


static func ticket(id: String) -> Dictionary:
	var t: Dictionary = _decl(id, "TICKET", "ticket", id)
	var def: Dictionary = TICKETS.get(id, {"name": "Ficha", "plural": "Fichas", "color": Color(0.98, 0.74, 0.12)})
	var out: = def.duplicate()
	out.merge(t, true)
	return out



static func world_of(id: String, lvl: int) -> int:
	var ws: = worlds(id)
	for i in ws.size():
		if lvl >= int(ws[i]["from"]) and lvl <= int(ws[i]["to"]):
			return i
	return 0
