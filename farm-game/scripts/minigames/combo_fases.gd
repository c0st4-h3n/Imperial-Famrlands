extends RefCounted

# ============================================================================
# FEIRA DO COMBO — gerador da partida sorteada (Fase 6)
# ============================================================================
# Sem fases: make_run(seed, pimenta, minutos, opts) monta a partida inteira
# pela semente (mesma semente = mesma partida; o Desafio do Dia depende disso):
#   tabuleiros comuns sorteados -> chefe do meio -> tabuleiros -> chefe final.
# Entre uma etapa e outra o jogador escolhe 1 de 3 bênçãos (roguelike); a
# oferta depende só da semente, da etapa e do que já foi pego.
# Cada tabuleiro tem um tema (colher, gelo, corvos, lesmas, toupeiras...),
# metas e jogadas; a dificuldade sobe ao longo da partida e com a Pimenta.
# Tudo aqui é dado puro (sem nó): combo.gd monta o tabuleiro a partir do
# dicionário de cada etapa.
# ============================================================================

const CROPS: = ["tomate", "cenoura", "repolho", "milho", "uva", "abobora"]

# Temas dos tabuleiros comuns. min = primeira etapa em que pode aparecer.
const THEMES: = {
	"colheita": {"name": "Colheita Farta", "min": 0},
	"gelo": {"name": "Geada na Feira", "min": 0},
	"corvos": {"name": "Revoada de Corvos", "min": 0},
	"caixotes": {"name": "Caixotes no Caminho", "min": 1},
	"cadeados": {"name": "Barraca Trancada", "min": 1},
	"lagartas": {"name": "Lagartas Famintas", "min": 1},
	"ouro": {"name": "Chuva de Ouro", "min": 1},
	"lesmas": {"name": "Lesmas de Lodo", "min": 1},
	"toupeiras": {"name": "Toupeiras Ladras", "min": 1},
	"joaninhas": {"name": "Joaninhas Grudentas", "min": 2},
	"formigas": {"name": "Formigas Ladras", "min": 2},
}
const THEME_ORDER: = ["colheita", "gelo", "corvos", "caixotes", "cadeados", "lagartas", "ouro", "lesmas", "toupeiras", "joaninhas", "formigas"]

# Chefes: quem pode ser o do meio e quem pode ser o final.
const MID_BOSSES: = ["corvo_rei", "porco", "raposa", "rato_rei"]
const FINAL_BOSSES: = ["corvo_rei", "porco", "raposa", "rato_rei", "formiga_rainha", "bode"]
const NEW_BOSSES: = ["rato_rei", "formiga_rainha", "bode"]

# Bênçãos da barraca entre etapas. stack = pode pegar mais de uma vez.
const BENCAOS: = {
	"jogadas": {"name": "Saco de Sementes", "desc": "+3 jogadas em todo tabuleiro.", "stack": true},
	"regador": {"name": "Regador Encantado", "desc": "Cada tabuleiro começa com 1 regador.", "stack": true},
	"carga": {"name": "Torcida da Feira", "desc": "A barra do herói enche 30% mais rápido."},
	"coracao": {"name": "Torta da Vovó", "desc": "+1 coração agora.", "stack": true},
	"galinha": {"name": "Ninho Explosivo", "desc": "Cada tabuleiro começa com uma galinha-bomba."},
	"bomba4": {"name": "Pólvora no Chapéu", "desc": "Combos de 4 viram Espantalho (explode 3x3)."},
	"ouro": {"name": "Colheita Dourada", "desc": "Colheitas de ouro caem: mais pontos e moedas."},
	"menos_cor": {"name": "Feira Organizada", "desc": "Uma cor a menos nos próximos tabuleiros."},
	"praga_jogada": {"name": "Gato da Feira", "desc": "Cada praga espantada dá +1 jogada (até 4)."},
	"chefe_dano": {"name": "Garfo Afiado", "desc": "+30% de dano nos chefes."},
	"carga_cheia": {"name": "Café com Leite", "desc": "O herói começa cada tabuleiro com meia barra."},
}
const BENCAO_ORDER: = ["jogadas", "regador", "carga", "coracao", "galinha", "bomba4", "ouro", "menos_cor", "praga_jogada", "chefe_dano", "carga_cheia"]

# Formatos de buraco (Tabuleiro Esburacado): coordenadas (x, y) que somem.
const HOLES: = {
	"cantos": [[0, 0], [1, 0], [0, 1], [7, 0], [6, 0], [7, 1], [0, 7], [1, 7], [0, 6], [7, 7], [6, 7], [7, 6]],
	"miolo": [[3, 3], [4, 3], [3, 4], [4, 4]],
	"janelas": [[2, 2], [5, 2], [2, 5], [5, 5]],
	"diamante": [[0, 0], [1, 0], [0, 1], [7, 0], [6, 0], [7, 1], [0, 7], [1, 7], [0, 6], [7, 7], [6, 7], [7, 6], [3, 3], [4, 4]],
}
const HOLE_ORDER: = ["cantos", "miolo", "janelas", "diamante"]


static func _rng(seed: int, salt: int) -> RandomNumberGenerator:
	var r: = RandomNumberGenerator.new()
	r.seed = absi(seed * 2654435761 + salt * 40503 + 17) % 2147483647
	return r


# Quantos tabuleiros comuns antes e depois do chefe do meio (5–10 minutos).
static func layout(minutes: int) -> Array:
	var m: = clampi(minutes, 5, 10)
	return [2 + (1 if m >= 7 else 0), 2 + (1 if m >= 9 else 0)]


static func hearts_for(p: int) -> int:
	return 3 if p < 4 else 2


# opts: {hex: bool, holes: bool, less_goal: float (0..1)}
static func make_run(seed: int, pimenta: int, minutes: int, opts: = {}) -> Dictionary:
	var p: = clampi(pimenta, 0, 5)
	var r: = _rng(seed, 1)
	var lay: = layout(minutes)
	var total: = int(lay[0]) + int(lay[1]) + 2
	var stages: Array = []
	var mid: String = MID_BOSSES[r.randi() % MID_BOSSES.size()]
	var finals: Array = FINAL_BOSSES.duplicate()
	# na Pimenta alta o final tende a ser um dos chefes novos (mais bravos)
	if p >= 3 and r.randf() < 0.6:
		finals = NEW_BOSSES.duplicate()
	finals.erase(mid)
	var final: String = finals[r.randi() % finals.size()]
	var shape: String = HOLE_ORDER[r.randi() % HOLE_ORDER.size()]
	var pool: Array = []
	var idx: = 0
	for part in 2:
		for k in int(lay[part]):
			var d: = float(idx) / float(maxi(1, total - 1))
			if pool.is_empty():
				pool = THEME_ORDER.duplicate()
			var cand: Array = []
			for th: String in pool:
				if int(THEMES[th]["min"]) <= idx:
					cand.append(th)
			if cand.is_empty():
				cand = ["colheita"]
			var th: String = cand[r.randi() % cand.size()]
			pool.erase(th)
			stages.append(board_stage(th, d, p, r, idx))
			idx += 1
		stages.append(boss_stage(mid if part == 0 else final, part == 1, p))
		idx += 1
	var lg: = clampf(float(opts.get("less_goal", 0.0)), 0.0, 0.5)
	for i in stages.size():
		var st: Dictionary = stages[i]
		st["seed"] = r.randi() % 1000000 + 1
		st["i"] = i
		if bool(opts.get("hex", false)):
			st["hex"] = true
		elif bool(opts.get("holes", false)):
			st["holes"] = HOLE_ORDER[(HOLE_ORDER.find(shape) + i) % HOLE_ORDER.size()]
		if lg > 0.0:
			for k: String in st["meta"]:
				if k != "chefe":
					st["meta"][k] = maxi(1, int(round(int(st["meta"][k]) * (1.0 - lg))))
	return {"seed": seed, "pimenta": p, "stages": stages, "hearts": hearts_for(p), "mid": mid, "final": final}


# Um tabuleiro comum. d = 0..1 (começo..fim da partida).
static func board_stage(th: String, d: float, p: int, r: RandomNumberGenerator, idx: int) -> Dictionary:
	var hard: = d + p * 0.12
	var k: = 5 if (p < 3 or idx < 2) else 6
	var moves: = 20 - p / 2 - int(d * 2.0)
	var meta: = {}
	var st: = {"kind": "board", "theme": th, "name": String(THEMES[th]["name"]), "k": k, "pragas": {}}
	var i1: = r.randi() % k
	var c1: String = CROPS[i1]
	var c2: String = CROPS[(i1 + 1 + r.randi() % (k - 1)) % k]
	var grow: = 1.0 + hard * 0.45
	match th:
		"colheita":
			meta[c1] = int(round(27 * grow))
			meta[c2] = int(round(21 * grow))
			moves -= 3
		"gelo":
			var n: = int(round(18 + 8 * hard))
			st["gelo"] = n
			if p >= 3 and d > 0.5:
				st["gelo_hp"] = 2
			meta["gelo"] = n
		"corvos":
			var n: = clampi(int(round(10 + 4 * hard)), 8, 16)
			st["pragas"] = {"corvo": n}
			meta["corvo"] = n
			moves -= 3
		"caixotes":
			var n: = 8 + 2 * int(hard > 0.6)
			st["pragas"] = {"caixote": n}
			meta["caixote"] = n
			moves -= 2
		"cadeados":
			var n: = int(round(10 + 5 * hard))
			st["cadeado"] = n
			meta["cadeado"] = n
			moves -= 2
		"lagartas":
			var n: = 4 + int(hard > 0.7)
			st["pragas"] = {"lagarta": n}
			meta["lagarta"] = n
			meta[c1] = int(round(18 * grow))
			moves -= 4
		"ouro":
			st["ouro"] = 0.07
			meta["ouro"] = int(round(6 + 3 * hard))
			meta[c1] = int(round(22 * grow))
		"lesmas":
			var n: = 2 + int(hard > 0.6)
			st["pragas"] = {"lesma": n}
			st["lodo"] = 4 + int(hard * 2.0)
			meta["lesma"] = n
			meta["lodo"] = int(st["lodo"]) + 2
		"toupeiras":
			var n: = 3 + int(hard > 0.6)
			st["pragas"] = {"toupeira": n}
			meta["toupeira"] = n
			meta[c1] = int(round(18 * grow))
		"joaninhas":
			var n: = int(round(9 + 4 * hard))
			st["joaninha"] = n
			meta["joaninha"] = n
			moves -= 2
		"formigas":
			var n: = 4 + int(hard > 0.6)
			st["pragas"] = {"formiga": n}
			meta["formiga"] = n
			meta[c1] = int(round(20 * grow))
			moves -= 2
	# da 4ª etapa em diante, uns corvos extras atrapalham os temas calmos
	if idx >= 3 and th in ["colheita", "gelo", "cadeados", "ouro"] and r.randf() < 0.5 + p * 0.08:
		(st["pragas"] as Dictionary)["corvo"] = 2
	st["meta"] = meta
	st["moves"] = maxi(12, moves)
	return st


# Chefe: tabuleiro com vida e ataque próprio.
static func boss_stage(bid: String, final: bool, p: int) -> Dictionary:
	var hp: = (480 if final else 320) + p * (60 if final else 40)
	var st: = {"kind": "boss", "boss": bid, "final": final, "k": 5 if p < 3 else 6, "pragas": {},
		"moves": (26 if final else 22) - p / 2, "theme": "chefe", "name": ("Chefe final" if final else "Chefe do meio")}
	match bid:
		"corvo_rei":
			st["pragas"] = {"corvo": 4}
		"porco":
			st["pragas"] = {"caixote": 2}
		"raposa":
			st["cadeado"] = 4
		"rato_rei":
			st["lodo"] = 3
		"formiga_rainha":
			st["pragas"] = {"formiga": 2}
		"bode":
			st["gelo"] = 6
	st["meta"] = {"chefe": hp}
	# Pimenta 4+: o chefe ataca uma jogada mais cedo
	st["fast"] = p >= 4
	return st


# Bênçãos já pegas -> quantas vezes (stack conta repetidas).
static func count(taken: Array, id: String) -> int:
	var n: = 0
	for b: Variant in taken:
		if String(b) == id:
			n += 1
	return n


# 3 bênçãos para depois da etapa i: a ordem vem da semente; as que não
# empilham e já foram pegas dão lugar às próximas.
static func offer_for(seed: int, i: int, taken: Array, n: = 3) -> Array:
	var r: = _rng(seed, 1000 + i)
	var pool: Array = BENCAO_ORDER.duplicate()
	var out: Array = []
	while out.size() < n and not pool.is_empty():
		var b: String = pool.pop_at(r.randi() % pool.size())
		if count(taken, b) > 0 and not bool(BENCAOS[b].get("stack", false)):
			continue
		out.append(b)
	return out
