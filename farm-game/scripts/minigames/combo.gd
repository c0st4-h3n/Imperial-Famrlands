extends "res://scripts/minigames/base.gd"

# ============================================================================
# FEIRA DO COMBO — quebra-cabeça de combinar 3 (Fase 6: partida sorteada)
# ============================================================================
# Partida (RUN_MODE): combo_fases.gd sorteia pela semente uma sequência de
# tabuleiros (temas, metas, pragas), um chefe no meio e um chefe final. Entre
# as etapas o jogador escolhe 1 de 3 bênçãos. Corações: perder um tabuleiro
# custa 1; perder no chefe custa 1 e tenta de novo (a vida do chefe fica).
# Vitória = vencer o chefe final.
#
# Motor (estático, sem nó; usado pelo jogo, pelo robô e pelos testes):
#   Board (tabuleiro 8x8; quadrado ou hexagonal "odd-q"; com buracos),
#   play()/resolve()/gravity(), pragas (pests_act), chefes (boss_act),
#   poderes dos heróis (hero_power), robô (robot_move/robot_run).
# Arte própria dos heróis, chefes novos, bichos novos e itens da loja em
# combo_arte.gd.
# ============================================================================

const FASES = preload("res://scripts/minigames/combo_fases.gd")
const ART = preload("res://scripts/minigames/combo_arte.gd")
const SPR = preload("res://scripts/minigames/sprites.gd")
const Prog = preload("res://scripts/minigames/prog.gd")

const RUN_MODE: = true

const INFO: = {"name": "Feira do Combo", "genre": "match-3", "level": 1, "island": "",
	"desc": "Troque colheitas vizinhas e junte 3 ou mais. Vença os tabuleiros sorteados e os chefes da feira.",
	"cost": {"energia": 1}, "hint": "moedas e colheitas"}

const SHOP: = [
	{"id": "galinha_bomba", "name": "Galinha-bomba", "kind": "boost", "price": 4, "n": 1,
		"desc": "O primeiro tabuleiro começa com uma galinha-bomba: troque com qualquer vizinha e ela explode tudo em volta (3 x 3)."},
	{"id": "mais5", "name": "+5 jogadas", "kind": "boost", "price": 6, "n": 1,
		"desc": "Cinco jogadas a mais contra o chefe final da partida."},
	{"id": "chuva", "name": "Chuva", "kind": "boost", "price": 7, "n": 1,
		"desc": "Uma chuvarada no primeiro tabuleiro: 3 colheitas viram Regadores."},
	{"id": "skin_noite", "name": "Feira à Noite", "kind": "skin", "price": 20, "slot": "skin",
		"desc": "Tabuleiro de festa noturna, com grama azulada e lanternas."},
	{"id": "visual_chapeu", "name": "Colheita de Chapéu", "kind": "skin", "price": 16, "slot": "colheita",
		"desc": "Toda colheita do tabuleiro ganha um chapeuzinho de palha e bigode."},
	{"id": "visual_doce", "name": "Colheita Confeitada", "kind": "skin", "price": 24, "slot": "colheita",
		"desc": "As colheitas viram docinhos: cobertura brilhante e granulado colorido."},
	{"id": "bilhete", "name": "Bilhete da Sorte", "kind": "perm", "price": 30,
		"desc": "Para sempre: +1 Fita da Feira em toda vitória."},
]

# ---------------------------------------------------------------- heróis (Fase 6)
# carga = colheitas para encher a barra; forca = tamanho da habilidade;
# jogadas = jogadas a mais em todo tabuleiro.
const ROSTER: = [
	{"id": "galinha", "name": "Galinha Pipoca", "rarity": "comum", "lock": {},
		"base": {"carga": 48.0, "forca": 2.0, "jogadas": 0.0}, "growth": {"carga": -1.0, "forca": 0.2},
		"powers": {5: {"id": "ninhada", "name": "Ninhada", "desc": "Bota uma galinha-bomba a mais."},
			10: {"id": "ovo_ouro", "name": "Ovo de Ouro", "desc": "As bombas explodem 5 x 5 e deixam colheitas de ouro."}},
		"desc": "Bomba! Solta galinhas-bomba onde as pragas mais incomodam."},
	{"id": "vaca", "name": "Vaca Mimosa", "rarity": "comum", "lock": {"lvl": 3},
		"base": {"carga": 54.0, "forca": 1.0, "jogadas": 1.0}, "growth": {"carga": -1.2, "forca": 0.12},
		"powers": {5: {"id": "achocolatado", "name": "Leite Achocolatado", "desc": "O jato de leite também limpa uma coluna em cruz."},
			10: {"id": "rio_leite", "name": "Rio de Leite", "desc": "A linha lavada tira o dobro da vida do chefe."}},
		"desc": "Um jato de leite limpa a linha inteira (gelo, cadeado e lodo também)."},
	{"id": "porco", "name": "Porco Comilão", "rarity": "comum", "lock": {"lvl": 5},
		"base": {"carga": 56.0, "forca": 1.0, "jogadas": 0.0}, "growth": {"carga": -1.3, "jogadas": 0.12},
		"powers": {5: {"id": "barriga_cheia", "name": "Barriga Cheia", "desc": "Cada comilança dá +2 jogadas."},
			10: {"id": "glutao_real", "name": "Glutão Real", "desc": "Come duas cores de uma vez."}},
		"desc": "Come todas as colheitas de uma cor (a que a meta mais pede)."},
	{"id": "abelha", "name": "Abelha Zumzum", "rarity": "raro", "lock": {"lvl": 8},
		"base": {"carga": 44.0, "forca": 6.0, "jogadas": 0.0}, "growth": {"carga": -0.8, "forca": 0.45},
		"powers": {5: {"id": "mel", "name": "Pote de Mel", "desc": "Duas das flores polinizadas viram Regadores."},
			10: {"id": "colmeia", "name": "Colmeia", "desc": "Mais duas viram Melancias explosivas."}},
		"desc": "Poliniza: transforma colheitas na cor que a meta pede, ao lado das iguais."},
	{"id": "coelho", "name": "Coelho Saltitão", "rarity": "raro", "lock": {"col": 12},
		"base": {"carga": 40.0, "forca": 2.0, "jogadas": 2.0}, "growth": {"carga": -0.8, "forca": 0.15, "jogadas": 0.1},
		"powers": {5: {"id": "pulo", "name": "Pulo Esperto", "desc": "Cada embaralhada dá +2 jogadas."},
			10: {"id": "toca_magica", "name": "Toca Mágica", "desc": "A embaralhada também acerta 4 pragas."}},
		"desc": "Embaralha o tabuleiro inteiro (cascatas!) e esconde Regadores no meio."},
	{"id": "pato", "name": "Pato Trovão", "rarity": "raro", "lock": {"pimenta": 1},
		"base": {"carga": 50.0, "forca": 4.0, "jogadas": 0.0}, "growth": {"carga": -1.1, "forca": 0.3},
		"powers": {5: {"id": "tempestade", "name": "Tempestade", "desc": "Raios acertam 3 pragas."},
			10: {"id": "diluvio", "name": "Dilúvio", "desc": "A chuva derrete todo o gelo e lava todo o lodo."}},
		"desc": "Chuva: espalha Regadores pelo tabuleiro e já estoura todos."},
	{"id": "imperador", "name": "Imperador Bigodão", "rarity": "epico", "lock": {"boss": "corvo_rei_p2"},
		"base": {"carga": 60.0, "forca": 2.0, "jogadas": 1.0}, "growth": {"carga": -2.0, "forca": 0.2},
		"powers": {5: {"id": "decreto", "name": "Decreto Real", "desc": "Depois de dobrar, estoura todos os especiais."},
			10: {"id": "imperio", "name": "Império", "desc": "Toda praga leva uma batida e o chefe perde 30 de vida."}},
		"desc": "Coroa: dobra os especiais do tabuleiro. Especiais tiram o dobro da vida dos chefes."},
]

const GEAR: = [
	{"id": "gear_regador", "name": "Regador de Lata", "rarity": "comum", "lock": {}, "max_level": 5,
		"prices": [5, 10, 18, 30, 45],
		"effects": ["Começa com 1 regador", "1 regador e +1 jogada", "2 regadores e +1 jogada", "2 regadores e +2 jogadas", "3 regadores, espantalho, +2"],
		"desc": "Lata velha, bico novo: o tabuleiro já começa regado."},
	{"id": "gear_cesto", "name": "Cesto do Herói", "rarity": "comum", "lock": {"lvl": 2}, "max_level": 5,
		"prices": [6, 12, 20, 32, 48],
		"effects": ["Barra começa com 15%", "Começa com 25%", "Começa com 35%", "Começa com 45%", "Começa com 60%"],
		"desc": "Um lanchinho antes de cada tabuleiro deixa o herói animado."},
	{"id": "gear_chapeu", "name": "Chapéu de Palha", "rarity": "comum", "lock": {"lvl": 4}, "max_level": 5,
		"prices": [6, 12, 22, 34, 50],
		"effects": ["+1 jogada por tabuleiro", "+2 jogadas", "+2 jogadas e +1 coração", "+3 jogadas e +1 coração", "+4 jogadas e +1 coração"],
		"desc": "Sombra fresca: dá para pensar com calma."},
	{"id": "gear_girassol", "name": "Semente de Girassol", "rarity": "raro", "lock": {"lvl": 6}, "max_level": 5,
		"prices": [8, 15, 25, 40, 60],
		"effects": ["Combo de 4: 20% de virar Girassol", "30% de Girassol", "40% de Girassol", "55% de Girassol", "70% de Girassol"],
		"desc": "Peça especial nova: o Girassol limpa as duas diagonais (um X gigante)."},
	{"id": "gear_melancia", "name": "Melancia Explosiva", "rarity": "raro", "lock": {"lvl": 9}, "max_level": 5,
		"prices": [8, 16, 26, 42, 62],
		"effects": ["L ou T: 25% de Melancia", "35% de Melancia", "45% de Melancia", "60% de Melancia", "75% de Melancia"],
		"desc": "Peça especial nova: a Melancia explode 5 x 5 e espirra semente para todo lado."},
	{"id": "gear_espantalho", "name": "Espantalho de Guarda", "rarity": "raro", "lock": {"pimenta": 1}, "max_level": 5,
		"prices": [8, 15, 25, 40, 60],
		"effects": ["Espanta praga a cada 7", "A cada 6 jogadas", "A cada 5 jogadas", "A cada 4 jogadas", "A cada 3 jogadas"],
		"desc": "Fica de vigia na beira do tabuleiro e dá uma vassourada nas pragas."},
	{"id": "gear_buracos", "name": "Tabuleiro Esburacado", "rarity": "raro", "slot": "tabuleiro", "lock": {"lvl": 10}, "max_level": 5,
		"prices": [10, 18, 30, 46, 66],
		"effects": ["Buracos; metas 15% menores", "Barra do herói 10% mais rápida", "Barra 20% mais rápida", "Barra 30% mais rápida", "Barra 40% mais rápida"],
		"desc": "Tabuleiro diferente: formatos com buracos (cantos, miolo, janelas, diamante)."},
	{"id": "gear_hex", "name": "Tabuleiro Colmeia", "rarity": "epico", "slot": "tabuleiro", "lock": {"lvl": 15}, "max_level": 5,
		"prices": [14, 24, 38, 56, 80],
		"effects": ["Colmeia: 6 vizinhos", "+15% de pontos", "+30% de pontos e +1 jogada", "+45% de pontos e +1 jogada", "+60% de pontos e +2 jogadas"],
		"desc": "Tabuleiro diferente: casas de colmeia, cada peça troca com 6 vizinhas."},
]

const BOSS_NAMES: = {"corvo_rei": "Corvo-Rei", "porco": "Porco Glutão", "raposa": "Raposa Sorrateira",
	"rato_rei": "Rato Rei", "formiga_rainha": "Formiga Rainha", "bode": "Bode Ranzinza",
	"corvo_rei_p2": "Corvo-Rei na Pimenta 2"}

const N: = 8
const CROPS: = ["tomate", "cenoura", "repolho", "milho", "uva", "abobora"]
const NAMES: = {"tomate": "tomates", "cenoura": "cenouras", "repolho": "repolhos", "milho": "milhos", "uva": "uvas",
	"abobora": "abóboras", "corvo": "corvos", "lagarta": "lagartas", "caixote": "caixotes", "gelo": "gelos",
	"ouro": "colheitas de ouro", "cadeado": "cadeados", "chefe": "vida do chefe", "lesma": "lesmas",
	"toupeira": "toupeiras", "formiga": "formigas", "joaninha": "joaninhas", "lodo": "lodos"}
# colheita -> recurso da fazenda no prêmio
const META_RES: = {"tomate": "tomate", "cenoura": "graos", "repolho": "repolho", "milho": "milho", "uva": "uva", "abobora": "abobora"}

const S_NONE: = 0
const S_ROW: = 1
const S_COL: = 2
const S_BOMB: = 3
const S_TRATOR: = 4
const S_GALINHA: = 5
const S_GIRASSOL: = 6
const S_MELANCIA: = 7
const O_NONE: = 0
const O_CORVO: = 1
const O_LAGARTA: = 2
const O_CAIXOTE: = 3
const O_LESMA: = 4
const O_TOUPEIRA: = 5
const O_FORMIGA: = 6
const PEST: = ["", "corvo", "lagarta", "caixote", "lesma", "toupeira", "formiga"]
const PEST_HP: = [0, 1, 1, 2, 1, 2, 1]
# camada de trava em cima da peça: 1 cadeado, 2 lodo, 3 joaninha
const LOCK_NAME: = ["", "cadeado", "lodo", "joaninha"]

const BOSSES: = {
	"corvo_rei": {"name": "Corvo-Rei", "every": 3, "act": "solta corvos", "col": Color(0.24, 0.22, 0.36)},
	"porco": {"name": "Porco Glutão", "every": 3, "act": "come uma fileira", "col": Color(0.96, 0.6, 0.66)},
	"raposa": {"name": "Raposa Sorrateira", "every": 3, "act": "tranca colheitas", "col": Color(0.95, 0.5, 0.16)},
	"rato_rei": {"name": "Rato Rei", "every": 3, "act": "rói os especiais", "col": Color(0.55, 0.52, 0.56)},
	"formiga_rainha": {"name": "Formiga Rainha", "every": 3, "act": "chama formigas", "col": Color(0.75, 0.22, 0.16)},
	"bode": {"name": "Bode Ranzinza", "every": 3, "act": "dá cabeçada", "col": Color(0.82, 0.78, 0.68)},
}

const BOOSTS: = [
	{"id": "regador", "name": "Regador", "s": S_ROW, "res": "tomate", "n": 8},
	{"id": "espantalho", "name": "Espantalho", "s": S_BOMB, "res": "milho", "n": 8},
	{"id": "trator", "name": "Trator", "s": S_TRATOR, "res": "abobora", "n": 6},
]

# efeitos dos equipamentos por nível (índice = nível)
const GEAR_REGADOR_N: = [0, 1, 1, 2, 2, 3]
const GEAR_REGADOR_J: = [0, 0, 1, 1, 2, 2]
const GEAR_CESTO: = [0.0, 0.15, 0.25, 0.35, 0.45, 0.6]
const GEAR_CHAPEU_J: = [0, 1, 2, 2, 3, 4]
const GEAR_CHAPEU_H: = [0, 0, 0, 1, 1, 1]
const GEAR_GIRASSOL: = [0.0, 0.2, 0.3, 0.4, 0.55, 0.7]
const GEAR_MELANCIA: = [0.0, 0.25, 0.35, 0.45, 0.6, 0.75]
const GEAR_ESPANTALHO: = [0, 7, 6, 5, 4, 3]
const GEAR_BURACOS: = [0.0, 0.0, 0.1, 0.2, 0.3, 0.4]
const GEAR_HEX_PTS: = [0.0, 0.0, 0.15, 0.3, 0.45, 0.6]
const GEAR_HEX_J: = [0, 0, 0, 1, 1, 2]


static func wild(s: int) -> bool:
	return s == S_TRATOR or s == S_GALINHA


# ---------------------------------------------------------------- coleção e missões

static func collection() -> Array:
	var out: = []
	var bichos: = [["corvo", "Corvo", Color(0.22, 0.2, 0.32)], ["lagarta", "Lagarta", Color(0.5, 0.82, 0.25)],
		["lesma", "Lesma de Lodo", Color(0.55, 0.75, 0.35)], ["toupeira", "Toupeira", Color(0.5, 0.36, 0.26)],
		["joaninha", "Joaninha", Color(0.9, 0.2, 0.18)], ["formiga", "Formiga Ladra", Color(0.35, 0.18, 0.14)]]
	for b: Array in bichos:
		out.append({"id": "bicho_" + String(b[0]), "name": b[1], "color": b[2], "rare": "comum", "shape": "bicho"})
	var esp: = [["regador", "Regador", Color(0.3, 0.6, 0.95)], ["espantalho", "Espantalho", Color(0.97, 0.8, 0.38)],
		["trator", "Trator", Color(0.88, 0.2, 0.16)], ["galinha", "Galinha-bomba", Color(0.98, 0.97, 0.92)],
		["girassol", "Girassol", Color(1.0, 0.82, 0.15)], ["melancia", "Melancia", Color(0.35, 0.72, 0.3)]]
	for e: Array in esp:
		out.append({"id": "esp_" + String(e[0]), "name": e[1], "color": e[2], "rare": "rara" if e[0] in ["girassol", "melancia"] else "comum"})
	for bid: String in ["corvo_rei", "porco", "raposa", "rato_rei", "formiga_rainha", "bode"]:
		out.append({"id": "chefe_" + bid, "name": String(BOSS_NAMES[bid]), "color": BOSSES[bid]["col"], "rare": "chefe", "shape": "bicho"})
	return out


static func missions() -> Array:
	return [
		{"id": "vencer1", "text": "Vença 1 partida", "stat": "vitorias", "goal": 1, "reward": 3},
		{"id": "chefes2", "text": "Derrote 2 chefes", "stat": "chefes", "goal": 2, "reward": 4},
		{"id": "pragas15", "text": "Espante 15 pragas", "stat": "pragas", "goal": 15, "reward": 3},
		{"id": "poder4", "text": "Solte o poder do herói 4 vezes", "stat": "poderes", "goal": 4, "reward": 3},
		{"id": "especiais12", "text": "Faça 12 peças especiais", "stat": "especiais", "goal": 12, "reward": 3},
		{"id": "colheitas", "text": "Colha 600 colheitas", "stat": "colheitas", "goal": 600, "reward": 4},
		{"id": "tabuleiros6", "text": "Vença 6 tabuleiros", "stat": "tabuleiros", "goal": 6, "reward": 3},
		{"id": "desafio", "text": "Jogue o Desafio do Dia", "stat": "desafios", "goal": 1, "reward": 3},
	]


# Desenho dos heróis (tela de Heróis, menu) e dos itens da loja: combo_arte.gd.
static func draw_hero(ci: CanvasItem, hero_id: String, level: int, rect: Rect2, t: float) -> void :
	ART.draw_hero(ci, hero_id, level, rect, t)


static func draw_shop_item(ci: CanvasItem, item_id: String, rect: Rect2, t: float) -> bool:
	return ART.draw_shop_item(ci, item_id, rect, t)


# baús da versão antiga (só para o catálogo legado do registro)
static func chest_count() -> int:
	return 6


# ---------------------------------------------------------------- tabuleiro

class Board:
	var c: Array = []
	var s: Array = []
	var o: Array = []
	var hp: Array = []
	var ice: Array = []
	var gold: Array = []
	var lock: Array = []
	var hole: Array = []
	var hex: = false
	var ncol: = 5
	var gold_p: = 0.0
	var boss: = ""
	var boss_t: = 0
	var fast: = false
	var got: = {}
	var goal: = {}
	var lag_hit: = false
	var hit: = {}
	var record: = true
	var steps: Array = []
	var spawned: = 0
	var cleared: = 0
	var turn: = 0
	var p_gir: = 0.0
	var p_mel: = 0.0
	var bomb4: = false
	var crown: = false
	var dmg_mult: = 1.0
	var stolen: = 0
	var pests_gone: = 0
	var seen: = {}
	var made_n: = 0
	var rng: = RandomNumberGenerator.new()

	func _init(k: = 5, sd: = 1, fill: = true) -> void :
		ncol = k
		rng.seed = sd
		if fill:
			for i in 64:
				c.append(-1)
				s.append(0)
				o.append(0)
				hp.append(0)
				ice.append(0)
				gold.append(false)
				lock.append(0)
				hole.append(false)

	func copy() -> RefCounted:
		var b = get_script().new(ncol, 1, false)
		b.c = c.duplicate()
		b.s = s.duplicate()
		b.o = o.duplicate()
		b.hp = hp.duplicate()
		b.ice = ice.duplicate()
		b.gold = gold.duplicate()
		b.lock = lock.duplicate()
		b.hole = hole
		b.hex = hex
		b.gold_p = gold_p
		b.boss = boss
		b.boss_t = boss_t
		b.fast = fast
		b.got = got.duplicate()
		b.goal = goal
		b.turn = turn
		b.p_gir = p_gir
		b.p_mel = p_mel
		b.bomb4 = bomb4
		b.crown = crown
		b.dmg_mult = dmg_mult
		b.rng.state = rng.state
		return b

	func snap() -> Array:
		return [c.duplicate(), s.duplicate(), o.duplicate(), hp.duplicate(), ice.duplicate(), gold.duplicate(), lock.duplicate()]

	func add(k: String, n: = 1) -> void :
		got[k] = got.get(k, 0) + n


# Tabuleiro a partir de texto (testes). Cada casa: dígito = cor (h/v/b/g/m =
# especial), C corvo, L lagarta, X caixote, S lesma, M toupeira, F formiga,
# T trator, G galinha, # buraco.
static func board_from(rows: Array, k: = 5, hexa: = false) -> Board:
	var b: = Board.new(k, 3)
	b.hex = hexa
	for y in N:
		var cells: PackedStringArray = (rows[y] as String).split(" ", false)
		for x in N:
			var t: String = cells[x]
			var i: = y * N + x
			match t[0]:
				"C":
					b.o[i] = O_CORVO;b.hp[i] = 1
				"L":
					b.o[i] = O_LAGARTA;b.hp[i] = 1
				"X":
					b.o[i] = O_CAIXOTE;b.hp[i] = 2
				"S":
					b.o[i] = O_LESMA;b.hp[i] = 1
				"M":
					b.o[i] = O_TOUPEIRA;b.hp[i] = 2
				"F":
					b.o[i] = O_FORMIGA;b.hp[i] = 1
				"T":
					b.s[i] = S_TRATOR
				"G":
					b.s[i] = S_GALINHA
				"#":
					b.hole[i] = true
				_:
					b.c[i] = int(t[0])
					if t.length() > 1:
						b.s[i] = {"h": S_ROW, "v": S_COL, "b": S_BOMB, "g": S_GIRASSOL, "m": S_MELANCIA}[t[1]]
	return b


# ---------------------------------------------------------------- vizinhança (quadrado ou colmeia)

static func cell(x: int, y: int) -> int:
	if x < 0 or y < 0 or x >= N or y >= N:
		return -1
	return y * N + x


# Vizinhas que existem (sem buraco). Colmeia "odd-q": colunas ímpares descidas meia casa.
static func nbrs(b: Board, i: int) -> Array:
	var x: = i % N
	var y: = int(i / N)
	var cand: Array
	if b.hex:
		var od: = x % 2 == 1
		cand = [[0, -1], [0, 1], [-1, 0 if od else -1], [-1, 1 if od else 0], [1, 0 if od else -1], [1, 1 if od else 0]]
	else:
		cand = [[-1, 0], [1, 0], [0, -1], [0, 1]]
	var out: = []
	for d: Array in cand:
		var j: = cell(x + int(d[0]), y + int(d[1]))
		if j >= 0 and not b.hole[j]:
			out.append(j)
	return out


static func adj(b: Board, a: int, d: int) -> bool:
	return a >= 0 and d >= 0 and a < N * N and d < N * N and d in nbrs(b, a)


static func ndirs(b: Board) -> int:
	return 3 if b.hex else 2


# Próxima casa na direção dir (sgn = +1/-1). Quadrado: 0 = linha, 1 = coluna.
# Colmeia: 0 = coluna, 1 = diagonal "\", 2 = diagonal "/".
static func step(b: Board, i: int, dir: int, sgn: int) -> int:
	var x: = i % N
	var y: = int(i / N)
	var j: = -1
	if not b.hex:
		j = cell(x + sgn, y) if dir == 0 else cell(x, y + sgn)
	else:
		var od: = x % 2 == 1
		match dir:
			0:
				j = cell(x, y + sgn)
			1:
				j = cell(x + 1, y + (1 if od else 0)) if sgn > 0 else cell(x - 1, y - (0 if od else 1))
			_:
				j = cell(x + 1, y - (0 if od else 1)) if sgn > 0 else cell(x - 1, y + (1 if od else 0))
	if j >= 0 and b.hole[j]:
		return -1
	return j


static func line_at(b: Board, i: int) -> int:
	var k: int = b.c[i]
	if k < 0:
		return 0
	var best: = 1
	for dir in ndirs(b):
		var n: = 1
		for sgn: int in [-1, 1]:
			var j: = step(b, i, dir, sgn)
			while j >= 0 and b.c[j] == k:
				n += 1
				j = step(b, j, dir, sgn)
		best = maxi(best, n)
	return best


static func _swap(b: Board, a: int, d: int) -> void :
	var t: int = b.c[a];b.c[a] = b.c[d];b.c[d] = t
	t = b.s[a];b.s[a] = b.s[d];b.s[d] = t
	var g: bool = b.gold[a];b.gold[a] = b.gold[d];b.gold[d] = g


static func swap_ok(b: Board, a: int, d: int) -> bool:
	if a < 0 or d < 0 or a >= N * N or d >= N * N or b.hole[a] or b.hole[d] or not adj(b, a, d):
		return false
	if b.o[a] != O_NONE or b.o[d] != O_NONE or b.lock[a] != 0 or b.lock[d] != 0:
		return false
	if wild(b.s[a]) or wild(b.s[d]):
		return true
	if b.s[a] != S_NONE and b.s[d] != S_NONE:
		return true
	if b.c[a] == b.c[d]:
		return false
	_swap(b, a, d)
	var ok: = line_at(b, a) >= 3 or line_at(b, d) >= 3
	_swap(b, a, d)
	return ok


static func moves_list(b: Board) -> Array:
	var r: = []
	for i in N * N:
		if b.hole[i]:
			continue
		for j: int in nbrs(b, i):
			if j > i and swap_ok(b, i, j):
				r.append([i, j])
	return r


static func has_move(b: Board) -> bool:
	for i in N * N:
		if b.hole[i]:
			continue
		for j: int in nbrs(b, i):
			if j > i and swap_ok(b, i, j):
				return true
	return false


# Grupos de 3+ iguais (corridas em cada direção, unidas quando se cruzam).
static func find_groups(b: Board) -> Array:
	var runs: = []
	for dir in ndirs(b):
		for i in N * N:
			var k: int = b.c[i]
			if k < 0:
				continue
			var pv: = step(b, i, dir, -1)
			if pv >= 0 and b.c[pv] == k:
				continue
			var cells: = [i]
			var j: = step(b, i, dir, 1)
			while j >= 0 and b.c[j] == k:
				cells.append(j)
				j = step(b, j, dir, 1)
			if cells.size() >= 3:
				runs.append({"cells": cells, "h": (dir == 0) != b.hex, "d": dir})
	var groups: = []
	for r: Dictionary in runs:
		var hit: = []
		for g: Dictionary in groups:
			for cl: int in r["cells"]:
				if g["cells"].has(cl):
					hit.append(g)
					break
		var g2: Dictionary
		if hit.is_empty():
			g2 = {"cells": {}, "runs": [], "color": b.c[r["cells"][0]]}
			groups.append(g2)
		else:
			g2 = hit[0]
			for j in range(1, hit.size()):
				var other: Dictionary = hit[j]
				g2["cells"].merge(other["cells"])
				g2["runs"].append_array(other["runs"])
				groups.erase(other)
		for cl: int in r["cells"]:
			g2["cells"][cl] = true
		g2["runs"].append(r)
	return groups


# Especial que nasce do grupo: 5 = trator; cruz (2 direções) = espantalho
# (ou melancia); 4 = regador (ou girassol / espantalho com bênção).
static func special_for(g: Dictionary, b: Board = null) -> int:
	var longest: = 0
	var long_h: = false
	var dirs: = {}
	for r: Dictionary in g["runs"]:
		var n: int = r["cells"].size()
		dirs[int(r.get("d", 0 if r["h"] else 1))] = true
		if n > longest:
			longest = n
			long_h = r["h"]
	if longest >= 5:
		return S_TRATOR
	if dirs.size() >= 2:
		if b != null and b.p_mel > 0.0 and b.rng.randf() < b.p_mel:
			return S_MELANCIA
		return S_BOMB
	if longest == 4:
		if b != null and b.bomb4:
			return S_BOMB
		if b != null and b.p_gir > 0.0 and b.rng.randf() < b.p_gir:
			return S_GIRASSOL
		return S_ROW if long_h else S_COL
	return S_NONE


static func spawn_pos(g: Dictionary, moved: Array) -> int:
	for m: int in moved:
		if g["cells"].has(m):
			return m
	var seen_: = {}
	for r: Dictionary in g["runs"]:
		for cl: int in r["cells"]:
			if seen_.has(cl):
				return cl
			seen_[cl] = true
	var best: Array = []
	for r: Dictionary in g["runs"]:
		if (r["cells"] as Array).size() > best.size():
			best = r["cells"]
	return best[int(best.size() / 2)]


static func _most_common(b: Board, skip: Dictionary) -> int:
	var cnt: = [0, 0, 0, 0, 0, 0]
	for i in N * N:
		if b.c[i] >= 0 and not skip.has(i):
			cnt[b.c[i]] += 1
	var best: = 0
	for k in 6:
		if cnt[k] > cnt[best]:
			best = k
	return best


static func _blast(b: Board, queue: Array, clear: Dictionary, hits: Dictionary, fx: Array) -> void :
	var qi: = 0
	while qi < queue.size():
		var i: int = queue[qi]
		qi += 1
		if i < 0 or clear.has(i) or b.hole[i]:
			continue
		if b.o[i] != O_NONE:
			hits[i] = true
			continue
		if b.c[i] < 0 and b.s[i] == S_NONE:
			if b.ice[i] > 0 or b.lock[i] != 0:
				clear[i] = true
			continue
		clear[i] = true
		var x: = i % N
		var y: = int(i / N)
		match b.s[i]:
			S_ROW:
				fx.append(["row", i])
				for j in N:
					queue.append(y * N + j)
			S_COL:
				fx.append(["col", i])
				for j in N:
					queue.append(j * N + x)
			S_BOMB:
				fx.append(["bomb", i, 1])
				_area(queue, x, y, 1)
			S_GALINHA:
				fx.append(["galinha", i, 1])
				_area(queue, x, y, 1)
			S_MELANCIA:
				fx.append(["melancia", i, 2])
				_area(queue, x, y, 2)
			S_GIRASSOL:
				fx.append(["girassol", i])
				_diagonals(b, queue, i)
			S_TRATOR:
				var k: = _most_common(b, clear)
				fx.append(["trator", i, k])
				for j in N * N:
					if b.c[j] == k:
						queue.append(j)


static func _area(queue: Array, x: int, y: int, r: int) -> void :
	for yy in range(y - r, y + r + 1):
		for xx in range(x - r, x + r + 1):
			if xx >= 0 and yy >= 0 and xx < N and yy < N:
				queue.append(yy * N + xx)


# As duas diagonais que passam pela casa (no quadrado, um X; na colmeia, "\" e "/").
static func _diagonals(b: Board, queue: Array, i: int) -> void :
	if b.hex:
		for dir in [1, 2]:
			for sgn: int in [-1, 1]:
				var j: = step(b, i, dir, sgn)
				while j >= 0:
					queue.append(j)
					j = step(b, j, dir, sgn)
		return
	var x: = i % N
	var y: = int(i / N)
	for d: Vector2i in [Vector2i(1, 1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(-1, -1)]:
		var p: = Vector2i(x, y) + d
		while p.x >= 0 and p.y >= 0 and p.x < N and p.y < N:
			queue.append(p.y * N + p.x)
			p += d


static func _combo(b: Board, p: int, q: int, queue: Array, pre: Dictionary, fx: Array) -> void :
	var sp: int = b.s[p]
	var sq: int = b.s[q]
	var x: = p % N
	var y: = int(p / N)
	if sp == S_GALINHA or sq == S_GALINHA:
		var gp: = p if sp == S_GALINHA else q
		var rad: = 2 if sp == sq else 1
		pre[gp] = true
		fx.append(["galinha", gp, rad])
		_area(queue, gp % N, int(gp / N), rad)
		return
	if sp == S_TRATOR and sq == S_TRATOR:
		pre[p] = true;pre[q] = true
		fx.append(["all", p])
		for j in N * N:
			queue.append(j)
	elif sp == S_TRATOR or sq == S_TRATOR:
		var t: = p if sp == S_TRATOR else q
		var other: = q if t == p else p
		var so: int = b.s[other]
		var k: int = b.c[other]
		pre[t] = true
		fx.append(["trator", t, k])
		for j in N * N:
			if b.c[j] == k and b.o[j] == O_NONE:
				if so != S_NONE and b.s[j] == S_NONE:
					b.s[j] = (S_ROW if j % 2 == 0 else S_COL) if so != S_BOMB else S_BOMB
				queue.append(j)
	elif sp in [S_GIRASSOL, S_MELANCIA] or sq in [S_GIRASSOL, S_MELANCIA]:
		# especial novo + especial: os dois estouram e ainda abrem uma roda em volta
		queue.append(p)
		queue.append(q)
		fx.append(["bomb", p, 1])
		_area(queue, x, y, 1)
	else:
		pre[p] = true;pre[q] = true
		var stripes: = int(sp != S_BOMB) + int(sq != S_BOMB)
		if stripes == 2:
			fx.append(["row", p]);fx.append(["col", p])
			for j in N:
				queue.append(y * N + j)
				queue.append(j * N + x)
		elif stripes == 1:
			for d in [-1, 0, 1]:
				if y + d >= 0 and y + d < N:
					fx.append(["row", (y + d) * N + x])
					for j in N:
						queue.append((y + d) * N + j)
				if x + d >= 0 and x + d < N:
					fx.append(["col", y * N + x + d])
					for j in N:
						queue.append(j * N + x + d)
		else:
			fx.append(["bomb", p, 2])
			_area(queue, x, y, 2)


static func _begin(b: Board) -> void :
	b.steps = []
	b.lag_hit = false
	b.spawned = 0
	b.cleared = 0
	b.hit = {}
	b.pests_gone = 0
	b.made_n = 0


# Uma jogada completa: troca, cascata, pragas, chefe e embaralha se travar.
static func play(b: Board, a: int, d: int, max_steps: = 99) -> bool:
	if not swap_ok(b, a, d):
		return false
	_begin(b)
	_swap(b, a, d)
	var queue: = []
	var pre: = {}
	var fx: = []
	var sp: int = b.s[d]
	var sq: int = b.s[a]
	if wild(sp) or wild(sq) or (sp != S_NONE and sq != S_NONE):
		_combo(b, d, a, queue, pre, fx)
	resolve(b, queue, pre, fx, [d, a], max_steps)
	if max_steps > 1:
		pests_act(b)
		boss_act(b)
		if not has_move(b):
			shuffle(b)
	return true


static func _esp_name(fx0: String) -> String:
	match fx0:
		"row", "col":
			return "regador"
		"bomb":
			return "espantalho"
		"melancia", "girassol", "trator", "galinha":
			return fx0
	return ""


static func resolve(b: Board, queue: Array, pre: Dictionary, fx: Array, moved: Array, max_steps: = 99) -> int:
	var step_n: = 0
	while step_n < max_steps:
		var groups: = find_groups(b)
		if groups.is_empty() and queue.is_empty() and pre.is_empty():
			break
		var clear: = pre
		var hits: = {}
		var spawns: = []
		for g: Dictionary in groups:
			for i: int in g["cells"]:
				queue.append(i)
				for nb: int in nbrs(b, i):
					if b.o[nb] != O_NONE:
						hits[nb] = true
			var sp: = special_for(g, b)
			if sp != S_NONE:
				spawns.append([spawn_pos(g, moved), sp, g["color"]])
		_blast(b, queue, clear, hits, fx)
		var cells: = []
		var freed: = []
		var thaw: = []
		for i: int in clear:
			if b.lock[i] != 0:
				var ln: String = LOCK_NAME[clampi(b.lock[i], 0, 3)]
				b.lock[i] = 0
				b.add(ln)
				if ln == "joaninha":
					b.seen["bicho_joaninha"] = true
				freed.append(i)
				continue
			cells.append(i)
		for i: int in cells:
			if b.c[i] >= 0:
				b.add(CROPS[b.c[i]])
				b.add("colheitas")
			if b.gold[i]:
				b.add("ouro")
				b.gold[i] = false
			if b.ice[i] > 0:
				b.ice[i] -= 1
				thaw.append(i)
				if b.ice[i] == 0:
					b.add("gelo")
			b.c[i] = -1
			b.s[i] = S_NONE
		var gone: = []
		for i: int in hits:
			var kind: String = PEST[b.o[i]]
			b.hit[kind] = true
			b.hp[i] -= 1
			if b.hp[i] <= 0:
				b.add(kind)
				if kind != "caixote":
					b.seen["bicho_" + kind] = true
				if b.o[i] == O_LAGARTA:
					b.lag_hit = true
				b.o[i] = O_NONE
				b.hp[i] = 0
				b.c[i] = -1
				gone.append(i)
				b.pests_gone += 1
		for f: Array in fx:
			var en: = _esp_name(String(f[0]))
			if en != "":
				b.seen["esp_" + en] = true
		b.cleared += cells.size()
		if b.boss != "":
			var dmg: = float(cells.size() + 4 * fx.size() * (2 if b.crown else 1) + 3 * gone.size() + 2 * freed.size())
			b.add("chefe", int(round(dmg * b.dmg_mult)))
		var made: = []
		for sp2: Array in spawns:
			var pos: int = sp2[0]
			b.s[pos] = sp2[1]
			b.c[pos] = -1 if wild(sp2[1]) else sp2[2]
			made.append(pos)
			b.spawned += 1
			b.made_n += 1
		if b.record:
			b.steps.append({"t": "clear", "cells": cells, "fx": fx, "hits": hits.keys(), "gone": gone, "made": made, "freed": freed, "thaw": thaw, "snap": b.snap()})
		step_n += 1
		queue = []
		pre = {}
		fx = []
		moved = []
		if step_n >= max_steps:
			break
		gravity(b)
	return step_n


static func gravity(b: Board) -> void :
	var moves: = {}
	for x in N:
		var slots: = []
		for y in range(N - 1, -1, -1):
			var i0: = y * N + x
			if b.o[i0] == O_NONE and b.lock[i0] == 0 and not b.hole[i0]:
				slots.append(y)
		var pieces: = []
		for y: int in slots:
			var i: int = y * N + x
			if b.c[i] >= 0 or b.s[i] != S_NONE:
				pieces.append([y, b.c[i], b.s[i], b.gold[i]])
		var fresh: = slots.size() - pieces.size()
		for j in slots.size():
			var y: int = slots[j]
			var i: int = y * N + x
			if j < pieces.size():
				var p: Array = pieces[j]
				b.c[i] = p[1]
				b.s[i] = p[2]
				b.gold[i] = p[3]
				if p[0] != y:
					moves[i] = y - p[0]
			else:
				b.c[i] = b.rng.randi() % b.ncol
				b.s[i] = S_NONE
				b.gold[i] = b.gold_p > 0.0 and b.rng.randf() < b.gold_p
				var nth: = j - pieces.size()
				moves[i] = y - (nth - fresh)
	if b.record and not moves.is_empty():
		b.steps.append({"t": "fall", "moves": moves, "snap": b.snap()})


static func _plain(b: Board, y0: = 0, y1: = N - 1) -> Array:
	var r: = []
	for i in range(y0 * N, (y1 + 1) * N):
		if b.o[i] == O_NONE and b.c[i] >= 0 and b.s[i] == S_NONE and b.lock[i] == 0 and not b.hole[i]:
			r.append(i)
	return r


static func _is_plain(b: Board, i: int) -> bool:
	return b.o[i] == O_NONE and b.c[i] >= 0 and b.s[i] == S_NONE and b.lock[i] == 0 and not b.hole[i]


# ---------------------------------------------------------------- pragas

# Depois de cada jogada: lagarta come, lesma espalha lodo, toupeira pula e
# some com uma peça, joaninha voa e trava outra, formiga rouba da meta.
static func pests_act(b: Board) -> void :
	b.turn += 1
	lagarta_eats(b)
	_lesmas(b)
	_toupeiras(b)
	_joaninhas(b)
	_formigas(b)


static func lagarta_eats(b: Board) -> int:
	if b.lag_hit:
		return -1
	var cand: = []
	for i in N * N:
		if b.o[i] == O_LAGARTA:
			for nb: int in nbrs(b, i):
				if _is_plain(b, nb):
					cand.append([i, nb])
	if cand.is_empty():
		return -1
	var pick: Array = cand[b.rng.randi() % cand.size()]
	var t: int = pick[1]
	b.o[t] = O_LAGARTA
	b.hp[t] = 1
	b.c[t] = -1
	b.s[t] = S_NONE
	b.gold[t] = false
	if b.record:
		b.steps.append({"t": "eat", "from": pick[0], "to": t, "snap": b.snap()})
	return t


static func _lesmas(b: Board) -> int:
	if b.hit.has("lesma"):
		return -1
	var cand: = []
	for i in N * N:
		if b.o[i] == O_LESMA:
			for nb: int in nbrs(b, i):
				if _is_plain(b, nb):
					cand.append([i, nb])
	if cand.is_empty():
		return -1
	var pick: Array = cand[b.rng.randi() % cand.size()]
	var t: int = pick[1]
	b.lock[t] = 2
	if b.record:
		b.steps.append({"t": "lodo", "from": pick[0], "to": t, "snap": b.snap()})
	return t


static func _toupeiras(b: Board) -> int:
	if b.turn % 2 != 0 or b.hit.has("toupeira"):
		return -1
	var moles: = []
	for i in N * N:
		if b.o[i] == O_TOUPEIRA:
			moles.append(i)
	if moles.is_empty():
		return -1
	var src: int = moles[b.rng.randi() % moles.size()]
	var cand: = _plain(b, 1, N - 1)
	if cand.is_empty():
		return -1
	var dst: int = cand[b.rng.randi() % cand.size()]
	b.o[dst] = O_TOUPEIRA
	b.hp[dst] = b.hp[src]
	b.c[dst] = -1
	b.gold[dst] = false
	b.o[src] = O_NONE
	b.hp[src] = 0
	b.c[src] = -1
	b.add("roubadas")
	if b.record:
		b.steps.append({"t": "mole", "from": src, "to": dst, "snap": b.snap()})
	gravity(b)
	return dst


static func _joaninhas(b: Board) -> int:
	if b.turn % 2 != 1:
		return -1
	var cand: = []
	for i in N * N:
		if b.lock[i] == 3:
			for nb: int in nbrs(b, i):
				if _is_plain(b, nb):
					cand.append([i, nb])
	if cand.is_empty():
		return -1
	var pick: Array = cand[b.rng.randi() % cand.size()]
	b.lock[pick[0]] = 0
	b.lock[pick[1]] = 3
	if b.record:
		b.steps.append({"t": "bug", "from": pick[0], "to": pick[1], "snap": b.snap()})
	return pick[1]


static func _formigas(b: Board) -> int:
	var ants: = []
	for i in N * N:
		if b.o[i] == O_FORMIGA:
			ants.append(i)
	if ants.is_empty():
		return 0
	var took: = 0
	for a in mini(3, ants.size()):
		if b.boss == "formiga_rainha":
			if int(b.got.get("chefe", 0)) > 0:
				b.got["chefe"] = maxi(0, int(b.got["chefe"]) - 4)
				took += 1
			continue
		var keys: = []
		for k: String in b.goal:
			if (k in CROPS or k == "ouro") and int(b.got.get(k, 0)) > 0:
				keys.append(k)
		if keys.is_empty():
			break
		var k: String = keys[b.rng.randi() % keys.size()]
		b.got[k] = int(b.got[k]) - 1
		b.stolen += 1
		took += 1
	if took > 0 and b.record:
		b.steps.append({"t": "ant", "cells": ants, "n": took, "snap": b.snap()})
	return took


# ---------------------------------------------------------------- chefes

static func boss_every(b: Board) -> int:
	return maxi(2, int(BOSSES[b.boss]["every"]) - (1 if b.fast else 0))


static func boss_act(b: Board) -> Array:
	if b.boss == "":
		return []
	b.boss_t += 1
	if b.boss_t < boss_every(b):
		return []
	b.boss_t = 0
	var hit: = []
	var regroup: = false
	match b.boss:
		"corvo_rei":
			var nc: = 0
			for i in N * N:
				if b.o[i] == O_CORVO:
					nc += 1
			var cand: = _plain(b, 0, 5)
			for k in mini(2, 8 - nc):
				if cand.is_empty():
					break
				var i: int = cand.pop_at(b.rng.randi() % cand.size())
				b.o[i] = O_CORVO
				b.hp[i] = 1
				b.c[i] = -1
				b.gold[i] = false
				hit.append(i)
		"porco":
			var best_y: = -1
			var best_n: = 0
			for y in range(4, N):
				var n: = _plain(b, y, y).size()
				if n > best_n:
					best_n = n
					best_y = y
			if best_y >= 0:
				hit = _plain(b, best_y, best_y)
				for i: int in hit:
					b.c[i] = -1
					b.gold[i] = false
				b.got["chefe"] = maxi(0, int(b.got.get("chefe", 0)) - hit.size())
		"raposa":
			var sp: = []
			for i in N * N:
				if b.s[i] != S_NONE and b.o[i] == O_NONE:
					sp.append(i)
			if not sp.is_empty():
				var i: int = sp[b.rng.randi() % sp.size()]
				if b.c[i] < 0:
					b.c[i] = b.rng.randi() % b.ncol
				b.s[i] = S_NONE
				hit.append(i)
			var cand: = _plain(b, 1, 6)
			for k in 2:
				if cand.is_empty():
					break
				var i: int = cand.pop_at(b.rng.randi() % cand.size())
				b.lock[i] = 1
				hit.append(i)
		"rato_rei":
			# rói até 2 especiais (e se cura); sem especiais, enlameia 3 colheitas
			var sp: = []
			for i in N * N:
				if b.s[i] != S_NONE and b.o[i] == O_NONE and b.lock[i] == 0:
					sp.append(i)
			for k in mini(2, sp.size()):
				var i: int = sp.pop_at(b.rng.randi() % sp.size())
				if b.c[i] < 0:
					b.c[i] = b.rng.randi() % b.ncol
				b.s[i] = S_NONE
				b.got["chefe"] = maxi(0, int(b.got.get("chefe", 0)) - 12)
				hit.append(i)
			if hit.is_empty():
				var cand: = _plain(b, 1, 7)
				for k in 3:
					if cand.is_empty():
						break
					var i: int = cand.pop_at(b.rng.randi() % cand.size())
					b.lock[i] = 2
					hit.append(i)
		"formiga_rainha":
			var na: = 0
			for i in N * N:
				if b.o[i] == O_FORMIGA:
					na += 1
			var cand: = _plain(b, 0, 5)
			for k in mini(2, 6 - na):
				if cand.is_empty():
					break
				var i: int = cand.pop_at(b.rng.randi() % cand.size())
				b.o[i] = O_FORMIGA
				b.hp[i] = 1
				b.c[i] = -1
				b.gold[i] = false
				hit.append(i)
		"bode":
			# cabeçada: bagunça um pedaço 3x3 e congela 2 casas dele
			var cx: = 1 + b.rng.randi() % (N - 2)
			var cy: = 2 + b.rng.randi() % (N - 3)
			var area: = []
			for yy in range(cy - 1, cy + 2):
				for xx in range(cx - 1, cx + 2):
					var i: = cell(xx, yy)
					if i >= 0 and _is_plain(b, i):
						area.append(i)
			for j in range(area.size() - 1, 0, -1):
				var r: = b.rng.randi() % (j + 1)
				var t: int = b.c[area[j]];b.c[area[j]] = b.c[area[r]];b.c[area[r]] = t
			var icy: = area.duplicate()
			for k in 2:
				if icy.is_empty():
					break
				var i: int = icy.pop_at(b.rng.randi() % icy.size())
				b.ice[i] = mini(2, b.ice[i] + 1)
			hit = area
			regroup = true
	if b.record and not hit.is_empty():
		b.steps.append({"t": "boss", "kind": b.boss, "cells": hit, "snap": b.snap()})
	if b.boss == "porco" and not hit.is_empty():
		gravity(b)
		regroup = true
	if regroup and not find_groups(b).is_empty():
		var keep: = b.boss
		b.boss = ""
		resolve(b, [], {}, [], [])
		b.boss = keep
	return hit


static func shuffle(b: Board) -> void :
	var cells: = []
	for i in N * N:
		if _is_plain(b, i):
			cells.append(i)
	for tries in 60:
		if tries < 30:
			var cols: = []
			for i: int in cells:
				cols.append(b.c[i])
			for j in range(cols.size() - 1, 0, -1):
				var r: = b.rng.randi() % (j + 1)
				var t: int = cols[j];cols[j] = cols[r];cols[r] = t
			for j in cells.size():
				b.c[cells[j]] = cols[j]
		else:
			_fill(b, b.rng, cells)
		if find_groups(b).is_empty() and has_move(b):
			break
	if b.record:
		b.steps.append({"t": "shuffle", "snap": b.snap()})


# Preenche sem formar trio (vale para quadrado e colmeia).
static func _fill(b: Board, r: RandomNumberGenerator, cells: Array) -> void :
	for i: int in cells:
		b.c[i] = -1
	for i: int in cells:
		var start: = r.randi() % b.ncol
		var put: = -1
		for t in b.ncol:
			var k: = (start + t) % b.ncol
			b.c[i] = k
			if line_at(b, i) < 3:
				put = k
				break
		b.c[i] = put if put >= 0 else start


# ---------------------------------------------------------------- montar a etapa

# st = etapa de combo_fases (meta, pragas, gelo, cadeado, lodo, joaninha, ouro,
# boss, hex, holes...). opts = efeitos de bênçãos/equipamentos/herói:
#   {menos_cor, p_gir, p_mel, bomb4, dmg_mult, crown, gold}
static func make_board(st: Dictionary, sd: int, opts: = {}) -> Board:
	var k: = clampi(int(st.get("k", 5)) - int(opts.get("menos_cor", 0)), 4, 6)
	var b: = Board.new(k, sd)
	b.hex = bool(st.get("hex", false))
	var shape: = String(st.get("holes", ""))
	if FASES.HOLES.has(shape):
		for xy: Array in FASES.HOLES[shape]:
			b.hole[int(xy[1]) * N + int(xy[0])] = true
	var lr: = RandomNumberGenerator.new()
	lr.seed = sd * 7919 + 13
	var pr: Dictionary = st.get("pragas", {})
	for kind: String in ["caixote", "corvo", "lagarta", "lesma", "toupeira", "formiga"]:
		var n: int = pr.get(kind, 0)
		var o: = PEST.find(kind)
		var y0: int = {"caixote": 3, "corvo": 1, "lagarta": 2, "lesma": 2, "toupeira": 2, "formiga": 1}[kind]
		var tries: = 0
		while n > 0 and tries < 400:
			tries += 1
			var x: = lr.randi() % N
			var y: = y0 + lr.randi() % (N - 1 - y0)
			var i: = y * N + x
			var m: = y * N + (N - 1 - x)
			if b.o[i] != O_NONE or b.o[m] != O_NONE or b.hole[i] or b.hole[m]:
				continue
			b.o[i] = o
			b.hp[i] = PEST_HP[o]
			n -= 1
			if n > 0 and m != i:
				b.o[m] = o
				b.hp[m] = PEST_HP[o]
				n -= 1
	var ng: int = st.get("gelo", 0)
	var ice_hp: int = st.get("gelo_hp", 1)
	var order: = []
	for y in range(N - 1, -1, -1):
		for x in [3, 4, 2, 5, 1, 6, 0, 7]:
			order.append(y * N + x)
	for i: int in order:
		if ng <= 0:
			break
		if b.o[i] == O_NONE and not b.hole[i] and (lr.randf() < 0.75 or ng >= 40):
			b.ice[i] = ice_hp
			ng -= 1
	var cells: = []
	for i in N * N:
		if b.o[i] == O_NONE and not b.hole[i]:
			cells.append(i)
	for tries in 50:
		_fill(b, b.rng, cells)
		if find_groups(b).is_empty() and has_move(b):
			break
	for pair: Array in [["cadeado", 1], ["lodo", 2], ["joaninha", 3]]:
		var nl: int = st.get(pair[0], 0)
		var tries2: = 0
		while nl > 0 and tries2 < 400:
			tries2 += 1
			var i: = (1 + lr.randi() % (N - 2)) * N + lr.randi() % N
			if b.o[i] != O_NONE or b.lock[i] != 0 or b.hole[i]:
				continue
			b.lock[i] = int(pair[1])
			if not has_move(b):
				b.lock[i] = 0
				continue
			nl -= 1
	b.gold_p = maxf(float(st.get("ouro", 0.0)), float(opts.get("gold", 0.0)))
	if float(st.get("ouro", 0.0)) > 0.0:
		var spots: = _plain(b)
		for k2 in 4:
			if not spots.is_empty():
				b.gold[spots.pop_at(lr.randi() % spots.size())] = true
	b.boss = String(st.get("boss", ""))
	b.fast = bool(st.get("fast", false))
	b.goal = st.get("meta", {})
	b.p_gir = float(opts.get("p_gir", 0.0))
	b.p_mel = float(opts.get("p_mel", 0.0))
	b.bomb4 = bool(opts.get("bomb4", false))
	b.crown = bool(opts.get("crown", false))
	b.dmg_mult = float(opts.get("dmg_mult", 1.0))
	return b


static func place_boost(b: Board, boost: int) -> int:
	var spots: = []
	for i in N * N:
		if _is_plain(b, i) and int(i / N) >= 2 and int(i / N) <= 5 and i % N >= 2 and i % N <= 5:
			spots.append(i)
	if spots.is_empty():
		spots = _plain(b)
	if spots.is_empty():
		return -1
	var at: int = spots[b.rng.randi() % spots.size()]
	b.s[at] = boost
	if wild(boost):
		b.c[at] = -1
		b.gold[at] = false
	return at


static func place_rain(b: Board, n: = 3) -> Array:
	var spots: = _plain(b, 1, 6)
	var r: = []
	for k in n:
		if spots.is_empty():
			break
		var i: int = spots.pop_at(b.rng.randi() % spots.size())
		b.s[i] = S_ROW if k % 2 == 0 else S_COL
		r.append(i)
	return r


static func goals_met(got: Dictionary, meta: Dictionary) -> bool:
	for k: String in meta:
		if got.get(k, 0) < meta[k]:
			return false
	return true


static func score_for(got: Dictionary) -> int:
	var n: = 0
	for k: String in got:
		var per: = 10
		if k in PEST or k in LOCK_NAME or k == "gelo":
			per = 30
		elif k == "ouro":
			per = 50
		elif k == "chefe":
			per = 5
		elif k == "colheitas" or k == "roubadas":
			per = 0
		n += maxi(0, int(got[k])) * per
	return n


# ---------------------------------------------------------------- poderes dos heróis

# Cor que a meta mais pede (ou a mais comum).
static func want_color(b: Board) -> int:
	var best: = -1
	var best_need: = 0
	for k: String in b.goal:
		var ci: = CROPS.find(k)
		if ci < 0 or ci >= b.ncol:
			continue
		var need: = int(b.goal[k]) - int(b.got.get(k, 0))
		if need > best_need:
			best_need = need
			best = ci
	return best if best >= 0 else _most_common(b, {})


# Casas com coisa para quebrar (pragas, travas, gelo).
static func trouble(b: Board) -> Array:
	var out: = []
	for i in N * N:
		if not b.hole[i] and (b.o[i] != O_NONE or b.lock[i] != 0 or b.ice[i] > 0):
			out.append(i)
	return out


# Melhor centro para uma explosão de raio rad (mais encrenca em volta).
static func _best_spots(b: Board, n: int, rad: int) -> Array:
	var tr: = trouble(b)
	var out: = []
	var taken: = {}
	for k in n:
		var best: = -1
		var best_v: = -1.0
		for i in N * N:
			if b.hole[i] or taken.has(i):
				continue
			var v: = b.rng.randf() * 0.5
			for t: int in tr:
				if absi(t % N - i % N) <= rad and absi(int(t / N) - int(i / N)) <= rad:
					v += 2.0
			for j: int in out:
				if absi(j % N - i % N) <= rad * 2 and absi(int(j / N) - int(i / N)) <= rad * 2:
					v -= 3.0
			if b.boss != "":
				v += float(int(i / N)) * 0.1
			if v > best_v:
				best_v = v
				best = i
		if best < 0:
			break
		taken[best] = true
		out.append(best)
	return out


# Solta a habilidade do herói. pw = poderes liberados (ids). forca = tamanho.
# Grava passos em b.steps (para animar) e devolve {moves: jogadas ganhas}.
static func hero_power(b: Board, hid: String, pw: Array, forca: int) -> Dictionary:
	_begin(b)
	var queue: = []
	var fx: = []
	var marked: = []
	var moves: = 0
	var keep_mult: = b.dmg_mult
	var after_gold: = 0
	var n: = maxi(1, forca)
	match hid:
		"galinha":
			var rad: = 2 if "ovo_ouro" in pw else 1
			var nb: = n + (1 if "ninhada" in pw else 0)
			for i: int in _best_spots(b, nb, rad):
				marked.append(i)
				fx.append(["galinha", i, rad])
				_area(queue, i % N, int(i / N), rad)
			if "ovo_ouro" in pw:
				after_gold = 3
		"vaca":
			var rows: = []
			var tr: = trouble(b)
			var want: = want_color(b)
			for k in mini(n, N):
				var best_y: = -1
				var best_v: = -1.0
				for y in N:
					if y in rows:
						continue
					var v: = b.rng.randf() * 0.3
					for x in N:
						var i: = y * N + x
						if i in tr:
							v += 2.0
						if b.c[i] == want:
							v += 0.5
					if v > best_v:
						best_v = v
						best_y = y
				rows.append(best_y)
			for y: int in rows:
				var mid: = y * N + 3
				fx.append(["leite", mid])
				for x in N:
					var i: = y * N + x
					queue.append(i)
					marked.append(i)
					# o leite derrete o gelo e lava a trava da linha inteira
					if b.ice[i] > 1:
						b.ice[i] = 1
				if "achocolatado" in pw:
					var bx: = 0
					var bv: = -1
					for x in N:
						var v: = 0
						for yy in N:
							if (yy * N + x) in tr:
								v += 1
						if v > bv:
							bv = v
							bx = x
					fx.append(["col", y * N + bx])
					for yy in N:
						queue.append(yy * N + bx)
			if "rio_leite" in pw:
				b.dmg_mult = keep_mult * 2.0
		"porco":
			var cols: = [want_color(b)]
			if "glutao_real" in pw:
				var second: = -1
				var cnt: = 0
				for k in b.ncol:
					if k in cols:
						continue
					var m: = 0
					for i in N * N:
						if b.c[i] == k:
							m += 1
					if m > cnt:
						cnt = m
						second = k
				if second >= 0:
					cols.append(second)
			for k: int in cols:
				fx.append(["porco", N * 3 + 0, k])
				for i in N * N:
					if b.c[i] == k and b.o[i] == O_NONE:
						queue.append(i)
						marked.append(i)
			if "barriga_cheia" in pw:
				moves += 2
		"abelha":
			var k: = want_color(b)
			var cand: = []
			for i in N * N:
				if _is_plain(b, i) and b.c[i] != k:
					var near: = 0
					for j: int in nbrs(b, i):
						if b.c[j] == k:
							near += 1
					cand.append([near * 10 + b.rng.randi() % 7, i])
			cand.sort_custom(func(a: Array, c: Array) -> bool: return a[0] > c[0])
			for t in mini(n, cand.size()):
				var i: int = cand[t][1]
				b.c[i] = k
				marked.append(i)
			if "mel" in pw:
				for t in mini(2, marked.size()):
					b.s[marked[t]] = S_ROW if t % 2 == 0 else S_COL
			if "colmeia" in pw:
				for t in range(2, mini(4, marked.size())):
					b.s[marked[t]] = S_MELANCIA
			fx.append(["abelha", marked[0] if not marked.is_empty() else 27])
		"coelho":
			var cells: = []
			for i in N * N:
				if _is_plain(b, i):
					cells.append(i)
			var cols: = []
			for i: int in cells:
				cols.append(b.c[i])
			for j in range(cols.size() - 1, 0, -1):
				var r: = b.rng.randi() % (j + 1)
				var t: int = cols[j];cols[j] = cols[r];cols[r] = t
			for j in cells.size():
				b.c[cells[j]] = cols[j]
			for i: int in place_rain(b, n):
				marked.append(i)
			fx.append(["coelho", 27])
			if "pulo" in pw:
				moves += 2
			if "toca_magica" in pw:
				var tr: = trouble(b)
				for t in mini(4, tr.size()):
					var i: int = tr.pop_at(b.rng.randi() % tr.size())
					queue.append(i)
					fx.append(["raio", i])
		"pato":
			for i: int in place_rain(b, n):
				marked.append(i)
				queue.append(i)
			fx.append(["chuva", 27])
			if "tempestade" in pw:
				var tr: = trouble(b)
				for t in mini(3, tr.size()):
					var i: int = tr.pop_at(b.rng.randi() % tr.size())
					queue.append(i)
					fx.append(["raio", i])
			if "diluvio" in pw:
				for i in N * N:
					if b.ice[i] > 0:
						b.ice[i] = 0
						b.add("gelo")
					if b.lock[i] == 2:
						b.lock[i] = 0
						b.add("lodo")
		"imperador":
			var sp: = []
			for i in N * N:
				if b.s[i] != S_NONE and b.o[i] == O_NONE:
					sp.append(i)
			var plain: = _plain(b)
			while sp.size() < n and not plain.is_empty():
				var i: int = plain.pop_at(b.rng.randi() % plain.size())
				b.s[i] = S_BOMB
				sp.append(i)
				marked.append(i)
			for i: int in sp.duplicate():
				var cand: = []
				for j: int in nbrs(b, i):
					if _is_plain(b, j):
						cand.append(j)
				if cand.is_empty():
					continue
				var j: int = cand[b.rng.randi() % cand.size()]
				b.s[j] = b.s[i]
				if wild(b.s[j]):
					b.c[j] = -1
				marked.append(j)
				sp.append(j)
			fx.append(["coroa", 27])
			if "decreto" in pw:
				for i: int in sp:
					queue.append(i)
			if "imperio" in pw:
				for i: int in trouble(b):
					if b.o[i] != O_NONE:
						queue.append(i)
				if b.boss != "":
					b.add("chefe", 30)
	if b.record:
		b.steps.append({"t": "hero", "hid": hid, "cells": marked, "fx": fx, "snap": b.snap()})
	if not queue.is_empty() or not find_groups(b).is_empty():
		resolve(b, queue, {}, fx if not queue.is_empty() else [], [])
	b.dmg_mult = keep_mult
	if after_gold > 0:
		var spots: = _plain(b)
		for k in after_gold:
			if not spots.is_empty():
				b.gold[spots.pop_at(b.rng.randi() % spots.size())] = true
		if b.record:
			b.steps.append({"t": "shuffle_soft", "snap": b.snap()})
	if not has_move(b):
		shuffle(b)
	return {"moves": moves}


# Espantalho de Guarda: dá uma vassourada numa praga (ou trava) qualquer.
static func guard_sweep(b: Board) -> int:
	var tr: = []
	for i in N * N:
		if b.o[i] != O_NONE or b.lock[i] != 0:
			tr.append(i)
	if tr.is_empty():
		return -1
	_begin(b)
	var i: int = tr[b.rng.randi() % tr.size()]
	if b.record:
		b.steps.append({"t": "guard", "cells": [i], "snap": b.snap()})
	resolve(b, [i], {}, [], [])
	if not has_move(b):
		shuffle(b)
	return i


# ---------------------------------------------------------------- robô

static func robot_move(b: Board, meta: Dictionary) -> Array:
	var best: = []
	var best_v: = -1.0
	var pests: = []
	var want_ice: = int(meta.get("gelo", 0)) > int(b.got.get("gelo", 0))
	for i in N * N:
		if b.hole[i]:
			continue
		if b.o[i] != O_NONE and (int(meta.get(PEST[b.o[i]], 0)) > int(b.got.get(PEST[b.o[i]], 0)) or b.boss != "" or b.o[i] in [O_FORMIGA, O_LAGARTA, O_LESMA]):
			pests.append(i)
		elif (want_ice and b.ice[i] > 0) or (b.lock[i] != 0 and int(meta.get(LOCK_NAME[b.lock[i]], 0)) > int(b.got.get(LOCK_NAME[b.lock[i]], 0))):
			pests.append(i)
	var near: = []
	for i in N * N:
		var dmin: = 99
		for p: int in pests:
			dmin = mini(dmin, absi(p % N - i % N) + absi(int(p / N) - int(i / N)))
		near.append(2.5 if dmin == 0 else (2.0 / dmin if dmin < 99 else 0.0))
	for mv: Array in moves_list(b):
		var t: Board = b.copy()
		t.record = false
		t.got = {}
		play(t, mv[0], mv[1], 1)
		var v: = 0.0
		for k: String in t.got:
			var need: int = maxi(0, int(meta.get(k, 0)) - int(b.got.get(k, 0)))
			v += mini(need, int(t.got[k])) * 10.0 + int(t.got[k]) * (0.0 if k == "colheitas" else 1.0)
		if not pests.is_empty():
			for i in N * N:
				if t.c[i] < 0 and t.s[i] == S_NONE and t.o[i] == O_NONE:
					v += near[i]
		v += t.spawned * 8.0 + int(mv[1] / N) * 0.05
		if v > best_v:
			best_v = v
			best = mv
	return best


# Configuração da partida a partir de herói/equipamentos/bênçãos (puro: o
# jogo e o robô usam a mesma conta).
#   hero = {id, stats: {carga, forca, jogadas}, powers: []}
#   gear = {gear_id: nível}
static func run_opts(gear: Dictionary) -> Dictionary:
	return {"hex": int(gear.get("gear_hex", 0)) > 0, "holes": int(gear.get("gear_buracos", 0)) > 0,
		"less_goal": 0.15 if int(gear.get("gear_buracos", 0)) > 0 else 0.0}


static func board_opts(hero: Dictionary, gear: Dictionary, bl: Array) -> Dictionary:
	return {"menos_cor": mini(1, FASES.count(bl, "menos_cor")), "bomb4": FASES.count(bl, "bomb4") > 0,
		"p_gir": GEAR_GIRASSOL[clampi(int(gear.get("gear_girassol", 0)), 0, 5)],
		"p_mel": GEAR_MELANCIA[clampi(int(gear.get("gear_melancia", 0)), 0, 5)],
		"dmg_mult": 1.0 + 0.3 * FASES.count(bl, "chefe_dano"),
		"crown": String(hero.get("id", "")) == "imperador",
		"gold": 0.04 if FASES.count(bl, "ouro") > 0 else 0.0}


static func extra_moves(hero: Dictionary, gear: Dictionary, bl: Array) -> int:
	var hs: Dictionary = hero.get("stats", {})
	return int(floor(float(hs.get("jogadas", 0.0)))) + 3 * FASES.count(bl, "jogadas") \
		+ GEAR_REGADOR_J[clampi(int(gear.get("gear_regador", 0)), 0, 5)] \
		+ GEAR_CHAPEU_J[clampi(int(gear.get("gear_chapeu", 0)), 0, 5)] \
		+ GEAR_HEX_J[clampi(int(gear.get("gear_hex", 0)), 0, 5)]


static func charge_need(hero: Dictionary, gear: Dictionary, bl: Array) -> float:
	var hs: Dictionary = hero.get("stats", {})
	var need: = maxf(12.0, float(hs.get("carga", 34.0)))
	need /= 1.0 + 0.3 * FASES.count(bl, "carga") + GEAR_BURACOS[clampi(int(gear.get("gear_buracos", 0)), 0, 5)]
	return need


static func start_charge(gear: Dictionary, bl: Array) -> float:
	return maxf(GEAR_CESTO[clampi(int(gear.get("gear_cesto", 0)), 0, 5)], 0.5 if FASES.count(bl, "carga_cheia") > 0 else 0.0)


static func start_hearts(p: int, gear: Dictionary) -> int:
	return FASES.hearts_for(p) + GEAR_CHAPEU_H[clampi(int(gear.get("gear_chapeu", 0)), 0, 5)]


# Prepara o tabuleiro de uma etapa com os especiais de começo.
static func stage_board(st: Dictionary, hero: Dictionary, gear: Dictionary, bl: Array) -> Board:
	var b: = make_board(st, int(st.get("seed", 1)), board_opts(hero, gear, bl))
	var lvr: = clampi(int(gear.get("gear_regador", 0)), 0, 5)
	var nr: int = GEAR_REGADOR_N[lvr] + FASES.count(bl, "regador")
	if nr > 0:
		place_rain(b, nr)
	if lvr >= 5:
		place_boost(b, S_BOMB)
	if FASES.count(bl, "galinha") > 0:
		place_boost(b, S_GALINHA)
	return b


# Partida inteira jogada pelo robô (testes e balanço). Escolhe a 1ª bênção
# oferecida (ou a que pedir em pick), usa o poder quando a barra enche.
# Quanto a barra do herói enche por jogada: cascatas grandes contam até um teto,
# senão uma boa cascata enche a barra sozinha e o poder vira jogada comum.
const CHARGE_CAP: = 12


static func charge_gain(cleared: int) -> float:
	return float(mini(cleared, CHARGE_CAP))


static func robot_run(seed: int, pimenta: int, minutes: int, hero: Dictionary, gear: = {}, pick: = "") -> Dictionary:
	var run: = FASES.make_run(seed, pimenta, minutes, run_opts(gear))
	var bl: Array = []
	var hearts: = start_hearts(pimenta, gear)
	var hid: = String(hero.get("id", "galinha"))
	var pw: Array = hero.get("powers", [])
	var forca: = int(floor(float((hero.get("stats", {}) as Dictionary).get("forca", 2.0))))
	var out: = {"win": false, "boards": 0, "bosses": [], "powers": 0, "moves": 0, "stages": [], "hearts": 0, "score": 0, "lost": 0}
	var si: = 0
	var stages: Array = run["stages"]
	var boss_got: = 0
	var guard: int = GEAR_ESPANTALHO[clampi(int(gear.get("gear_espantalho", 0)), 0, 5)]
	while si < stages.size() and hearts > 0:
		var st: Dictionary = stages[si]
		var b: = stage_board(st, hero, gear, bl)
		b.record = false
		if String(st["kind"]) == "boss":
			b.got["chefe"] = boss_got
		var left: = int(st["moves"]) + extra_moves(hero, gear, bl)
		var charge: = start_charge(gear, bl) * charge_need(hero, gear, bl)
		var need: = charge_need(hero, gear, bl)
		var mv_n: = 0
		while left > 0 and not goals_met(b.got, st["meta"]):
			if charge >= need:
				charge = 0.0
				var r: = hero_power(b, hid, pw, forca)
				left += int(r["moves"])
				out["powers"] = int(out["powers"]) + 1
				if goals_met(b.got, st["meta"]):
					break
			var mv: = robot_move(b, st["meta"])
			if mv.is_empty():
				break
			play(b, mv[0], mv[1])
			charge += charge_gain(b.cleared)
			left -= 1
			mv_n += 1
			if FASES.count(bl, "praga_jogada") > 0 and b.pests_gone > 0:
				left += mini(b.pests_gone, 4)
			if guard > 0 and mv_n % guard == 0:
				guard_sweep(b)
		out["moves"] = int(out["moves"]) + mv_n
		out["score"] = int(out["score"]) + score_for(b.got)
		var won: = goals_met(b.got, st["meta"])
		(out["stages"] as Array).append({"kind": st["kind"], "theme": st.get("theme", ""), "won": won, "moves": mv_n, "left": left})
		if won:
			boss_got = 0
			if String(st["kind"]) == "boss":
				(out["bosses"] as Array).append(String(st["boss"]))
			else:
				out["boards"] = int(out["boards"]) + 1
			if si == stages.size() - 1:
				out["win"] = true
				break
			var offer: = FASES.offer_for(seed, si, bl)
			var choice: String = pick if pick in offer else String(offer[0])
			bl.append(choice)
			if choice == "coracao":
				hearts += 1
			si += 1
		else:
			hearts -= 1
			out["lost"] = int(out["lost"]) + 1
			if String(st["kind"]) == "boss":
				boss_got = int(b.got.get("chefe", 0))
			else:
				si += 1
	out["hearts"] = hearts
	out["blessings"] = bl
	return out



# ============================================================================
# O JOGO (nó): partida, cartões, entrada, animação dos passos
# ============================================================================

const CELL: = 66.0
const BO: = Vector2(376, 58)
const R: = 25.0
# área (em volta do centro da peça) que contém todo o desenho de uma fruta
const PIECE_RECT: = Rect2(-R * 1.4 - 4.0, -R * 1.4 - 4.0, R * 2.8 + 8.0, R * 2.8 + 8.0)
const PIECE_SHADOW_RECT: = Rect2(-R * 0.8 - 3.0, R * 0.72 - 3.0, R * 1.6 + 6.0, R * 0.4 + 6.0)
# colmeia: altura da casa e passo entre colunas (cabe em 528 x 528)
const HEX_H: = 62.0
const HEX_W: = 71.6
const HEX_DX: = 53.7
const HEX_X0: = 40.0
const COLS: = [Color(0.93, 0.22, 0.17), Color(1.0, 0.6, 0.12), Color(0.5, 0.8, 0.27), Color(1.0, 0.84, 0.2), Color(0.58, 0.3, 0.78), Color(0.93, 0.44, 0.1)]
const PEST_COL: = [Color.WHITE, Color(0.2, 0.2, 0.3), Color(0.5, 0.82, 0.25), Color(0.75, 0.52, 0.28), Color(0.55, 0.75, 0.35), Color(0.5, 0.36, 0.26), Color(0.35, 0.18, 0.14)]
const INK: = Color(0.2, 0.1, 0.07)
const ICE_COL: = Color(0.72, 0.92, 1.0)
const GOLD_COL: = Color(1.0, 0.82, 0.2)
const STAGE_COL: = {"board": Color(0.45, 0.72, 0.3), "boss": Color(0.85, 0.2, 0.18)}

# partida
var run: = {}
var stages: Array = []
var si: = 0
var st6: = {}
var hero: = {}
var gear: = {}
var bl: Array = []
var hearts: = 3
var hearts0: = 3
var boss_got: = 0
var bosses_won: Array = []
var stage_res: Array = []
var total_got: = {}
var col_seen: = {}
var stats6: = {"pragas": 0, "poderes": 0, "especiais": 0, "colheitas": 0, "tabuleiros": 0}
var score_total: = 0
var charge: = 0.0
var need: = 30.0
var guard_every: = 0
var guard_n: = 0
var praga_bonus: = 0
var final_bonus: = 0

var wi: = 0
var bd: Board
var left: = 0
var boost: = -1
var phase: = "intro"
var result: = ""
var busy: = false
var spd: = 1.0
var play_time: = 0.0
var dc: Array = []
var ds: Array = []
var dob: Array = []
var dhp: Array = []
var dice: Array = []
var dgold: Array = []
var dlock: Array = []
var off: Array = []
var fall_k: = 1.0
var pop: = {}
var pop_k: = 0.0
var shake: = {}
var grow: = {}
var grow_k: = 1.0
var swap_a: = -1
var swap_b: = -1
var swap_k: = 0.0
var fxs: Array = []
var sel: = -1
var press_cell: = -1
var press_pos: = Vector2.ZERO
var idle: = 0.0
var hint: Array = []
var tt: = 0.0
var word: = ""
var word_t: = 0.0
var hurt_t: = 0.0
var hero_t: = 0.0
var _fc: = 0
var scene: Control
var hud: Control
var boardc: Control
var hero_btn: Button
var night: = false
var crop_skin: = ""
var item_pick: = {}
var card: PanelContainer
var boost_btns: Array = []
var font: Font
var sb_panel: StyleBoxFlat
var sb_frame: StyleBoxFlat
var sb_g1: StyleBoxFlat
var sb_g2: StyleBoxFlat
var sb_crate: StyleBoxFlat
var sb_row: StyleBoxFlat
var sb_shadow: StyleBoxFlat
var sb_crate2: StyleBoxFlat
var sb_ice: StyleBoxFlat
var sb_ice2: StyleBoxFlat


func build() -> void :
	font = L.font(800)
	# sprites IA (art/ia/combo) aparecem bem menores que o PNG: mipmaps
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	night = equipped("skin") == "skin_noite"
	crop_skin = equipped("colheita")
	_read_run()
	sb_panel = Ui.sbox(Ui.PAPER, INK, 22, 4)
	sb_shadow = _flat(Color(0, 0, 0, 0.22), 24)
	sb_row = _flat(Color(0.93, 0.86, 0.68), 14)
	sb_crate = Ui.sbox(Color(0.8, 0.56, 0.3), INK, 8, 3)
	sb_crate2 = Ui.sbox(Color(0.66, 0.45, 0.24), INK, 8, 3)
	sb_ice = Ui.sbox(Color(ICE_COL, 0.8), Color(0.35, 0.62, 0.85), 10, 2)
	sb_ice2 = Ui.sbox(Color(0.55, 0.8, 0.98, 0.92), Color(0.2, 0.45, 0.75), 10, 4)

	scene = Control.new()
	scene.name = "combo_scene"
	scene.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	scene.mouse_filter = Control.MOUSE_FILTER_IGNORE
	scene.draw.connect(_paint_scene)
	scene.resized.connect(scene.queue_redraw)
	add_child(scene)
	move_child(scene, bg.get_index() + 1)

	hud = add_layer(_paint_hud, false)
	boardc = Control.new()
	boardc.name = "combo_board"
	boardc.position = BO
	boardc.size = Vector2(CELL * N, CELL * N)
	boardc.clip_contents = true
	boardc.mouse_filter = Control.MOUSE_FILTER_STOP
	boardc.draw.connect(_paint_board)
	boardc.gui_input.connect(_input_board)
	body.add_child(boardc)
	hero_btn = Ui.button("Soltar!", Ui.GOLD.darkened(0.1), 22)
	hero_btn.name = "btn_combo_hero"
	hero_btn.position = Vector2(976, 316)
	hero_btn.custom_minimum_size = Vector2(240, 54)
	hero_btn.size = Vector2(240, 54)
	hero_btn.pressed.connect(_use_hero)
	body.add_child(hero_btn)
	_setup_stage()
	_intro_card()
	set_process(true)


# Lê ctx.run (semente, Pimenta, minutos, herói, equipamentos) e sorteia a partida.
func _read_run() -> void :
	var rc: = run_ctx()
	var seed: = int(rc.get("seed", ctx.get("seed", 7)))
	var mins: = int(rc.get("minutes_target", 5))
	hero = run_hero().duplicate(true)
	if not _roster_has(String(hero.get("id", ""))):
		var h0: Dictionary = ROSTER[0]
		hero = {"id": h0["id"], "level": 1, "stats": Prog.hero_stats(h0, 1), "powers": [], "rarity": h0["rarity"]}
	elif not hero.get("stats") is Dictionary or (hero["stats"] as Dictionary).is_empty():
		for h: Dictionary in ROSTER:
			if String(h["id"]) == String(hero["id"]):
				hero["stats"] = Prog.hero_stats(h, int(hero.get("level", 1)))
	gear = {}
	var g: Variant = rc.get("gear", [])
	if g is Array:
		for e: Variant in g:
			if e is Dictionary:
				gear[String(e.get("id", ""))] = int(e.get("level", 0))
	run = FASES.make_run(seed, pimenta(), mins, run_opts(gear))
	stages = run["stages"]
	hearts = start_hearts(pimenta(), gear)
	hearts0 = hearts
	need = charge_need(hero, gear, bl)
	guard_every = GEAR_ESPANTALHO[clampi(int(gear.get("gear_espantalho", 0)), 0, 5)]
	wi = 2 if gear.has("gear_hex") else (1 if gear.has("gear_buracos") else 0)


static func _roster_has(hid: String) -> bool:
	for h: Dictionary in ROSTER:
		if String(h["id"]) == hid:
			return true
	return false


func hero_powers() -> Array:
	var p: Variant = hero.get("powers", [])
	return p if p is Array else []


func hero_forca() -> int:
	return int(floor(float((hero.get("stats", {}) as Dictionary).get("forca", 2.0))))


func cur_stage() -> Dictionary:
	return stages[clampi(si, 0, stages.size() - 1)]


func is_boss() -> bool:
	return String(cur_stage().get("kind", "")) == "boss"


func meta() -> Dictionary:
	return cur_stage()["meta"]


# Monta o tabuleiro da etapa atual.
func _setup_stage() -> void :
	var st: = cur_stage()
	bd = stage_board(st, hero, gear, bl)
	if is_boss():
		bd.got["chefe"] = boss_got
	need = charge_need(hero, gear, bl)
	left = int(st["moves"]) + extra_moves(hero, gear, bl)
	if is_boss() and bool(st.get("final", false)):
		left += final_bonus
	charge = start_charge(gear, bl) * need
	praga_bonus = 0
	guard_n = 0
	off.resize(N * N)
	off.fill(0.0)
	_style_board()
	_sync(bd.snap())
	set_title("Feira do Combo · Etapa %d de %d" % [si + 1, stages.size()])
	if scene:
		scene.queue_redraw()


func _style_board() -> void :
	var frame_col: Color = [Color(0.64, 0.41, 0.22), Color(0.3, 0.52, 0.7), Color(0.9, 0.7, 0.24)][wi]
	if is_boss():
		frame_col = Color(0.55, 0.16, 0.2)
	sb_frame = Ui.sbox(frame_col, INK, 24, 5)
	var g1: Color = [Color(0.82, 0.92, 0.6), Color(0.96, 0.89, 0.68), Color(0.98, 0.88, 0.55)][wi]
	var g2: Color = [Color(0.73, 0.86, 0.5), Color(0.9, 0.81, 0.58), Color(0.95, 0.8, 0.42)][wi]
	if night:
		g1 = Color(0.42, 0.5, 0.72)
		g2 = Color(0.34, 0.42, 0.64)
	sb_g1 = _flat(g1, 9)
	sb_g2 = _flat(g2, 9)


static func _flat(col: Color, radius: int) -> StyleBoxFlat:
	var s: = StyleBoxFlat.new()
	s.bg_color = col
	s.set_corner_radius_all(radius)
	s.anti_aliasing = true
	return s


func _sync(sn: Array) -> void :
	dc = sn[0].duplicate()
	ds = sn[1].duplicate()
	dob = sn[2].duplicate()
	dhp = sn[3].duplicate()
	dice = sn[4].duplicate()
	dgold = sn[5].duplicate()
	dlock = sn[6].duplicate()
	if hud:
		hud.queue_redraw()


func _process(d: float) -> void :
	tt += d
	if phase == "play":
		play_time += d
	if phase == "play" and not busy:
		idle += d
		if idle > 5.0 and hint.is_empty():
			hint = robot_move(bd, meta())
	var n: = 0
	for f: Dictionary in fxs:
		f["t"] += d * spd
		if f["t"] < f["life"]:
			fxs[n] = f
			n += 1
	fxs.resize(n)
	if word_t > 0.0:
		word_t -= d
	if hurt_t > 0.0:
		hurt_t -= d
	if hero_t > 0.0:
		hero_t -= d
	_fc += 1
	if hero_btn:
		var full: = charge >= need
		hero_btn.disabled = not full or busy or phase != "play" or done
		hero_btn.visible = phase != "end"
		hero_btn.text = "Soltar %s!" % _hero_short() if full else "Carregando..."
	if hud and (_fc % 4 == 0 or hurt_t > 0.0 or hero_t > 0.0):
		hud.queue_redraw()
	var moving: = busy or n > 0 or sel >= 0 or word_t > 0.0 or not hint.is_empty()
	if boardc and (moving or _fc % 3 == 0):
		boardc.queue_redraw()


func _hero_short() -> String:
	return {"galinha": "a bomba", "vaca": "o leite", "porco": "o porco", "abelha": "a abelha", "coelho": "o coelho",
		"pato": "a chuva", "imperador": "a coroa"}.get(String(hero.get("id", "")), "o poder")


func _hero_name() -> String:
	for h: Dictionary in ROSTER:
		if String(h["id"]) == String(hero.get("id", "")):
			return String(h["name"])
	return "Herói"


# ---------------------------------------------------------------- textos

func _goal_text(m: Dictionary) -> String:
	var parts: = []
	for k: String in m:
		var verb: = "colha"
		match k:
			"corvo", "formiga", "toupeira":
				verb = "espante"
			"lagarta", "lesma":
				verb = "tire"
			"caixote", "gelo":
				verb = "quebre"
			"cadeado":
				verb = "abra"
			"lodo":
				verb = "lave"
			"joaninha":
				verb = "solte"
			"chefe":
				parts.append("derrote o %s (%d de vida)" % [BOSSES[cur_stage()["boss"]]["name"], int(m[k]) - boss_got])
				continue
		parts.append("%s %d %s" % [verb, m[k], NAMES[k]])
	if parts.is_empty():
		return ""
	var s: = ", ".join(parts.slice(0, parts.size() - 1))
	s = (s + " e " + parts[-1]) if parts.size() > 1 else parts[0]
	return s.substr(0, 1).to_upper() + s.substr(1) + "."


func _tip_text() -> String:
	var st: = cur_stage()
	if is_boss():
		var bo: Dictionary = BOSSES[st["boss"]]
		return "A cada %d jogadas o %s %s. Combinações tiram vida; especiais tiram mais." % [boss_every(bd), bo["name"], bo["act"]]
	match String(st.get("theme", "")):
		"lesmas":
			return "Lesma: se ninguém encostar nela, espalha lodo (a peça gruda)."
		"toupeiras":
			return "Toupeira: a cada 2 jogadas pula e some com uma colheita. Duas batidas."
		"joaninhas":
			return "Joaninha: trava a colheita e voa para a vizinha. Combine a peça para soltar."
		"formigas":
			return "Formiga: rouba uma colheita da meta por jogada. Espante logo!"
		"cadeados":
			return "Cadeado: a colheita presa não troca nem cai. Combine com ela para abrir."
		"ouro":
			return "Colheita de ouro: brilha e cai de vez em quando. Combine para guardar."
		"gelo":
			return "Gelo: combine em cima das casas geladas para quebrar."
		"lagartas":
			return "Lagarta: come uma colheita vizinha por jogada se ninguém bater nela."
	return "Encha a barra do herói com combinações e solte o poder!"


# ---------------------------------------------------------------- cartões

func _stock(res: String) -> int:
	if st == null:
		return 0
	return int(st.res.get(res, 0))


func _can_boost(k: int) -> bool:
	return _stock(BOOSTS[k]["res"]) >= int(BOOSTS[k]["n"])


func _new_card(h: float, w: = 500.0) -> PanelContainer:
	if card:
		card.queue_free()
	card = PanelContainer.new()
	card.name = "combo_card"
	card.add_theme_stylebox_override("panel", sb_panel)
	h = minf(h, CELL * N + 40)
	card.position = BO + Vector2(CELL * N * 0.5 - w * 0.5, CELL * N * 0.5 - h * 0.5)
	card.custom_minimum_size = Vector2(w, h)
	card.size = Vector2(w, h)
	body.add_child(card)
	return card


func _close_card() -> void :
	if card:
		card.queue_free()
		card = null


func _lbl(v: Control, s: String, fs: int, col: Color, w: = 460.0) -> Label:
	var l: = Ui.label(s, fs, col, 800 if fs >= 18 else 700)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(w, 0)
	v.add_child(l)
	return l


# Começo da partida: o caminho sorteado, o herói e os reforços.
func _intro_card() -> void :
	var c: = _new_card(470 + (56 if _has_boost_items() else 0))
	var v: = VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	c.add_child(v)
	_lbl(v, "Partida sorteada!", 34, Ui.WOOD.darkened(0.35))
	var nb: = 0
	for s: Dictionary in stages:
		if String(s["kind"]) == "board":
			nb += 1
	_lbl(v, "%d tabuleiros, o %s no meio e o %s no fim." % [nb, BOSSES[run["mid"]]["name"], BOSSES[run["final"]]["name"]], 18, INK)
	var path: = Control.new()
	path.custom_minimum_size = Vector2(460, 64)
	path.mouse_filter = Control.MOUSE_FILTER_IGNORE
	path.draw.connect(func() -> void : _draw_path(path, Rect2(0, 0, 460, 64), true))
	v.add_child(path)
	_lbl(v, "%s com %d %s. %s" % [_hero_name(), hearts, "coração" if hearts == 1 else "corações", _tip_text() if not is_boss() else ""], 16, Ui.BLUE.darkened(0.35))
	_lbl(v, "Etapa 1: %s. %s" % [cur_stage()["name"], _goal_text(meta())], 17, INK)
	_lbl(v, "Reforço (opcional): começa com um especial", 15, INK)
	var h: = HBoxContainer.new()
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_theme_constant_override("separation", 10)
	v.add_child(h)
	boost_btns.clear()
	for k in BOOSTS.size():
		var bo: Dictionary = BOOSTS[k]
		var col: = VBoxContainer.new()
		col.add_theme_constant_override("separation", 2)
		h.add_child(col)
		var icon: = Control.new()
		icon.custom_minimum_size = Vector2(140, 46)
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var sp: int = bo["s"]
		icon.draw.connect( func() -> void : _piece(icon, Vector2(70, 24), 3 if sp != S_TRATOR else -1, sp, 0, 0, 0.8))
		col.add_child(icon)
		var btn: = Ui.button("%s\n%d %s" % [bo["name"], bo["n"], NAMES[bo["res"]]], Ui.BLUE, 15)
		btn.name = "btn_boost_" + String(bo["id"])
		btn.custom_minimum_size = Vector2(140, 56)
		btn.disabled = not _can_boost(k)
		btn.pressed.connect(_pick_boost.bind(k))
		col.add_child(btn)
		boost_btns.append(btn)
	var owned: = []
	for it: Dictionary in SHOP:
		if it["kind"] == "boost" and item_count(it["id"]) > 0:
			owned.append(it)
	if not owned.is_empty():
		var hi: = HBoxContainer.new()
		hi.alignment = BoxContainer.ALIGNMENT_CENTER
		hi.add_theme_constant_override("separation", 8)
		v.add_child(hi)
		for it: Dictionary in owned:
			var ib: = Ui.button("%s (%d)" % [it["name"], item_count(it["id"])], Ui.WOOD, 16)
			ib.name = "btn_item_" + String(it["id"])
			ib.custom_minimum_size = Vector2(150 if owned.size() > 2 else 200, 48)
			var iid: String = it["id"]
			ib.pressed.connect( func() -> void :
				item_pick[iid] = not item_pick.get(iid, false)
				var col: = Ui.GOLD.darkened(0.1) if item_pick[iid] else Ui.WOOD
				ib.add_theme_stylebox_override("normal", sbox_cached(col, col.darkened(0.45), 14))
				ib.add_theme_stylebox_override("hover", sbox_cached(col.lightened(0.08), col.darkened(0.45), 14)))
			hi.add_child(ib)
	var go: = Ui.button("Jogar!", Ui.GREEN, 26)
	go.name = "btn_combo_play"
	go.custom_minimum_size = Vector2(220, 56)
	go.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	go.pressed.connect(_start)
	v.add_child(go)


func _has_boost_items() -> bool:
	for it: Dictionary in SHOP:
		if it["kind"] == "boost" and item_count(it["id"]) > 0:
			return true
	return false


func _pick_boost(k: int) -> void :
	boost = -1 if boost == k else k
	for i in boost_btns.size():
		var btn: Button = boost_btns[i]
		var col: = Ui.GOLD.darkened(0.1) if i == boost else Ui.BLUE
		btn.add_theme_stylebox_override("normal", sbox_cached(col, col.darkened(0.45), 14))
		btn.add_theme_stylebox_override("hover", sbox_cached(col.lightened(0.08), col.darkened(0.45), 14))


func _start() -> void :
	if phase != "intro":
		return
	_close_card()
	phase = "play"
	idle = 0.0
	if item_pick.get("mais5", false) and use_item("mais5"):
		final_bonus = 5
		_say("+5 jogadas no chefe final!")
	var made: = {}
	if item_pick.get("galinha_bomba", false) and use_item("galinha_bomba"):
		var gb: = place_boost(bd, S_GALINHA)
		if gb >= 0:
			made[gb] = true
			_burst(gb, Color.WHITE)
			_say("Galinha-bomba!")
	if item_pick.get("chuva", false) and use_item("chuva"):
		for i: int in place_rain(bd, 3):
			made[i] = true
		fxs.append({"k": "chuva", "p": Vector2.ZERO, "t": 0.0, "life": 1.4})
		_say("Chuvarada!")
	if boost >= 0:
		var at: = place_boost(bd, BOOSTS[boost]["s"])
		if at >= 0:
			made[at] = true
			_burst(at, Ui.GOLD)
			_say("Reforço: " + String(BOOSTS[boost]["name"]) + "!")
	_sync(bd.snap())
	if not made.is_empty():
		grow = made
		await _tween("grow_k", 0.1, 1.0, 0.35, Tween.TRANS_BACK)
		grow.clear()


# Cartão de etapa: mostra o que vem (nome, meta, dica) e espera o "Vamos!".
func _stage_card(head: String) -> void :
	phase = "card"
	var c: = _new_card(400)
	var v: = VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	c.add_child(v)
	if head != "":
		_lbl(v, head, 20, Ui.RED.darkened(0.2))
	var st: = cur_stage()
	_lbl(v, "Etapa %d de %d" % [si + 1, stages.size()], 18, INK.lightened(0.25))
	_lbl(v, (BOSSES[st["boss"]]["name"] + "!") if is_boss() else String(st["name"]), 34, (Ui.RED.darkened(0.25) if is_boss() else Ui.WOOD.darkened(0.35)))
	if is_boss():
		var art: = Control.new()
		art.custom_minimum_size = Vector2(460, 120)
		art.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var kind: String = st["boss"]
		art.draw.connect(func() -> void : _boss_art(art, kind, Vector2(230, 58), 0.62, false))
		v.add_child(art)
	_lbl(v, _goal_text(meta()), 19, INK)
	_lbl(v, "%d jogadas. %s" % [left, _tip_text()], 15, Ui.BLUE.darkened(0.35))
	var path: = Control.new()
	path.custom_minimum_size = Vector2(460, 56)
	path.mouse_filter = Control.MOUSE_FILTER_IGNORE
	path.draw.connect(func() -> void : _draw_path(path, Rect2(0, 0, 460, 56), true))
	v.add_child(path)
	var go: = Ui.button("Vamos!", Ui.GREEN, 26)
	go.name = "btn_combo_next"
	go.custom_minimum_size = Vector2(220, 56)
	go.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	go.pressed.connect(func() -> void :
		if phase != "card":
			return
		_close_card()
		phase = "play"
		idle = 0.0)
	v.add_child(go)


# Barraca de bênçãos: 3 escolhas entre as etapas.
func _pick_card(offer: Array) -> void :
	phase = "pick"
	var c: = _new_card(470, 560)
	var v: = VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	c.add_child(v)
	_lbl(v, "Barraca das Bênçãos", 32, Ui.WOOD.darkened(0.35), 520)
	_lbl(v, "Escolha um presente para o resto da partida:", 17, INK, 520)
	for k in offer.size():
		var bid: String = offer[k]
		var b: Dictionary = FASES.BENCAOS[bid]
		var row: = HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		v.add_child(row)
		var ic: = Control.new()
		ic.custom_minimum_size = Vector2(70, 70)
		ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ic.draw.connect(func() -> void : ART.draw_bencao(ic, bid, Rect2(0, 0, 70, 70), tt))
		row.add_child(ic)
		var btn: = Ui.button("%s\n%s" % [b["name"], b["desc"]], [Ui.BLUE, Ui.GREEN, Ui.WOOD][k % 3], 16)
		btn.name = "btn_bencao_%d" % k
		btn.custom_minimum_size = Vector2(440, 82)
		btn.pressed.connect(_take_bencao.bind(bid))
		row.add_child(btn)


func _take_bencao(bid: String) -> void :
	if phase != "pick":
		return
	bl.append(bid)
	if bid == "coracao":
		hearts += 1
	_close_card()
	si += 1
	_setup_stage()
	_say(String(FASES.BENCAOS[bid]["name"]) + "!")
	_stage_card("")


# Fim de uma etapa (vencida ou não).
func _stage_end(won: bool) -> void :
	if phase != "play":
		return
	phase = "between"
	var st: = cur_stage()
	score_total += score_for(bd.got)
	for k: String in bd.got:
		total_got[k] = int(total_got.get(k, 0)) + int(bd.got[k])
	for k: String in bd.seen:
		if bd.seen[k]:
			col_seen[k] = true
	stage_res.append(won)
	if won:
		if is_boss():
			var bid: String = st["boss"]
			bosses_won.append(bid)
			col_seen["chefe_" + bid] = true
			boss_got = 0
			_say("%s derrotado!" % BOSSES[bid]["name"])
			for i in 16:
				_burst(rng.randi() % (N * N), COLS[i % 6])
		else:
			stats6["tabuleiros"] += 1
			_say("Tabuleiro vencido!")
			for i in 8:
				_burst(rng.randi() % (N * N), COLS[i % 6])
		await wait(0.9 / spd)
		if si >= stages.size() - 1:
			_end_run(true)
			return
		_pick_card(FASES.offer_for(int(run["seed"]), si, bl))
		return
	hearts -= 1
	hurt_t = 0.6
	_say("Ai! Perdeu um coração")
	await wait(0.9 / spd)
	if hearts <= 0:
		_end_run(false)
		return
	if is_boss():
		boss_got = int(bd.got.get("chefe", 0))
		_setup_stage()
		_stage_card("Faltou pouco! O chefe continua machucado.")
	else:
		si += 1
		_setup_stage()
		_stage_card("Tabuleiro perdido: -1 coração.")


func _end_run(win: bool) -> void :
	if phase == "end":
		return
	phase = "end"
	result = "win" if win else "lose"
	_close_card()
	hud.queue_redraw()
	_say("A feira é sua!" if win else "Fim da feira...")
	if win:
		for i in 20:
			_burst(rng.randi() % (N * N), COLS[i % 6])
	await wait(1.2)
	_take()


func stars_now() -> int:
	if result != "win":
		return 0
	if hearts >= hearts0:
		return 3
	return 2 if hearts >= hearts0 - 1 else 1


func run_score() -> int:
	var pts: = float(score_total + hearts * 100 + (500 if result == "win" else 0) + 250 * bosses_won.size())
	pts *= 1.0 + GEAR_HEX_PTS[clampi(int(gear.get("gear_hex", 0)), 0, 5)]
	return int(pts)


func boss_ids() -> Array:
	return report_bosses(bosses_won, pimenta())


# Chefes para o fim de partida: o Corvo-Rei vencido na Pimenta 2+ vira
# "corvo_rei_p2" (é o que abre o Imperador).
static func report_bosses(won: Array, pim: int) -> Array:
	var out: = []
	for b: Variant in won:
		out.append("corvo_rei_p2" if String(b) == "corvo_rei" and pim >= 2 else String(b))
	return out


func run_rewards(win: bool) -> Dictionary:
	var nb: = int(stats6["tabuleiros"])
	var r: = {"moedas": mini(400, 20 + 12 * nb + 40 * bosses_won.size() + (40 if win else 0))}
	for k: String in META_RES:
		var n: = int(total_got.get(k, 0)) / (8 if win else 16)
		if n > 0:
			var res: String = META_RES[k]
			r[res] = int(r.get(res, 0)) + mini(12, n)
	return r


func run_col() -> Array:
	var out: = []
	for k: String in col_seen:
		if col_seen[k]:
			out.append(k)
	out.sort()
	return out


func _take() -> void :
	var win: = result == "win"
	stats6["colheitas"] = int(total_got.get("colheitas", 0))
	var extra: = {"stars": stars_now(), "bosses": boss_ids(), "col": run_col(), "stats": stats6.duplicate()}
	if win and has_item("bilhete"):
		extra["tickets"] = 1
	finish(win, run_rewards(win), run_score(), extra)


# ---------------------------------------------------------------- tabuleiro: posição das casas

func _center(i: int) -> Vector2:
	var x: = i % N
	var y: = int(i / N)
	if bd != null and bd.hex:
		return Vector2(HEX_X0 + HEX_W * 0.5 + x * HEX_DX, HEX_H * (y + 0.5 + (0.5 if x % 2 == 1 else 0.0)) + 1.0)
	return Vector2(x + 0.5, y + 0.5) * CELL


func _cell_rect(i: int, pad: = 3.0) -> Rect2:
	var c: = _center(i)
	var h: = (HEX_H if bd != null and bd.hex else CELL) * 0.5 - pad
	return Rect2(c - Vector2(h, h), Vector2(h, h) * 2.0)


func _hex_pts(c: Vector2, r: float) -> PackedVector2Array:
	var pts: = PackedVector2Array()
	for k in 6:
		var a: = k * PI / 3.0
		pts.append(c + Vector2(cos(a), sin(a)) * r)
	return pts


func _cell_at(p: Vector2) -> int:
	if bd != null and bd.hex:
		var best: = -1
		var bdist: = HEX_H * 0.6
		for i in N * N:
			var dd: = p.distance_to(_center(i))
			if dd < bdist and not bd.hole[i]:
				bdist = dd
				best = i
		return best
	var x: = int(floor(p.x / CELL))
	var y: = int(floor(p.y / CELL))
	if x < 0 or y < 0 or x >= N or y >= N:
		return -1
	var i: = y * N + x
	return -1 if bd.hole[i] else i


# Vizinha na direção do arrasto (quadrado: 4 direções; colmeia: 6).
func _drag_target(a: int, dv: Vector2) -> int:
	var best: = -1
	var bdot: = -2.0
	for j: int in nbrs(bd, a):
		var dir: = (_center(j) - _center(a)).normalized()
		var dt: = dir.dot(dv.normalized())
		if dt > bdot:
			bdot = dt
			best = j
	return best


func _input_board(ev: InputEvent) -> void :
	if done or phase != "play" or busy:
		return
	if ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT:
		var i: = _cell_at(ev.position)
		if ev.pressed:
			if i < 0 or dob[i] != O_NONE or dlock[i] != 0:
				sel = -1
				return
			if sel >= 0 and sel != i and adj(bd, sel, i):
				var a: = sel
				sel = -1
				_try(a, i)
				return
			press_cell = i
			press_pos = ev.position
		elif press_cell >= 0:
			sel = -1 if sel == press_cell else press_cell
			press_cell = -1
	elif ev is InputEventMouseMotion and press_cell >= 0:
		var dv: Vector2 = ev.position - press_pos
		if dv.length() > CELL * 0.35:
			var a: = press_cell
			press_cell = -1
			sel = -1
			var j: = _drag_target(a, dv)
			if j >= 0:
				_try(a, j)


func _tween(prop: String, from: float, to: float, dur: float, trans: = Tween.TRANS_QUAD, ease: = Tween.EASE_OUT) -> void :
	set(prop, from)
	var tw: = create_tween()
	tw.tween_property(self, prop, to, dur / spd).set_trans(trans).set_ease(ease)
	await tw.finished


func _try(a: int, d: int) -> bool:
	if busy or phase != "play" or done:
		return false
	busy = true
	sel = -1
	hint = []
	idle = 0.0
	swap_a = a
	swap_b = d
	await _tween("swap_k", 0.0, 1.0, 0.17, Tween.TRANS_SINE, Tween.EASE_IN_OUT)
	if not swap_ok(bd, a, d):
		await _tween("swap_k", 1.0, 0.0, 0.2, Tween.TRANS_BACK, Tween.EASE_OUT)
		swap_a = -1
		swap_b = -1
		busy = false
		return false
	var t: int = dc[a];dc[a] = dc[d];dc[d] = t
	t = ds[a];ds[a] = ds[d];ds[d] = t
	var g: bool = dgold[a];dgold[a] = dgold[d];dgold[d] = g
	swap_a = -1
	swap_b = -1
	swap_k = 0.0
	play(bd, a, d)
	left -= 1
	_after_move()
	hud.queue_redraw()
	await _run_steps()
	if FASES.count(bl, "praga_jogada") > 0 and bd.pests_gone > 0 and praga_bonus < 4:
		var add: = mini(bd.pests_gone, 4 - praga_bonus)
		praga_bonus += add
		left += add
		_say("+%d jogada%s (Gato da Feira)" % [add, "" if add == 1 else "s"])
	guard_n += 1
	if guard_every > 0 and guard_n % guard_every == 0 and phase == "play" and not goals_met(bd.got, meta()):
		if guard_sweep(bd) >= 0:
			_after_move()
			_say("Vassourada do Espantalho!")
			await _run_steps()
	busy = false
	_check_end()
	return true


# Conta o que a jogada fez (barra do herói, coleção, missões).
func _after_move() -> void :
	charge = minf(need, charge + charge_gain(bd.cleared))
	stats6["pragas"] += bd.pests_gone
	stats6["especiais"] += bd.made_n


func _check_end() -> void :
	if phase != "play" or done:
		return
	var won: = goals_met(bd.got, meta())
	if won or left <= 0:
		phase = "ending"
		await wait(0.25 / spd)
		phase = "play"
		_stage_end(won)


# Solta o poder do herói (não gasta jogada).
func _use_hero() -> void :
	if busy or phase != "play" or done or charge < need:
		return
	busy = true
	charge = 0.0
	hint = []
	sel = -1
	stats6["poderes"] += 1
	hero_t = 1.2
	var r: = hero_power(bd, String(hero.get("id", "galinha")), hero_powers(), hero_forca())
	if int(r["moves"]) > 0:
		left += int(r["moves"])
	stats6["pragas"] += bd.pests_gone
	stats6["especiais"] += bd.made_n
	charge = minf(need * 0.5, bd.cleared * 0.25)
	_say("%s: %s!" % [_hero_name(), _power_word()])
	await _run_steps()
	busy = false
	_check_end()


func _power_word() -> String:
	return {"galinha": "Có-có-BUM", "vaca": "Muuu-leite", "porco": "Nhac nhac", "abelha": "Zum-zum",
		"coelho": "Embaralhou", "pato": "Quá-chuva", "imperador": "Pela coroa"}.get(String(hero.get("id", "")), "Poder")


func _run_steps() -> void :
	var clears: = 0
	for stp: Dictionary in bd.steps:
		match stp["t"]:
			"clear":
				clears += 1
				pop.clear()
				shake.clear()
				for i: int in stp["cells"]:
					pop[i] = true
					_burst(i, COLS[dc[i]] if dc[i] >= 0 else Ui.GOLD)
					if dgold[i]:
						_burst(i, GOLD_COL)
				for i: int in stp["gone"]:
					pop[i] = true
					_burst(i, PEST_COL[dob[i]])
				for i: int in stp.get("thaw", []):
					fxs.append({"k": "ice", "p": _center(i), "t": 0.0, "life": 0.5, "a": rng.randf() * TAU})
				for i: int in stp.get("freed", []):
					shake[i] = true
					fxs.append({"k": "unlock", "p": _center(i), "t": 0.0, "life": 0.6, "lk": dlock[i]})
				for i: int in stp["hits"]:
					shake[i] = true
				for f: Array in stp["fx"]:
					_fx_from(f)
				if bd.boss != "":
					hurt_t = 0.35
				await _tween("pop_k", 0.0, 1.0, 0.24, Tween.TRANS_QUAD, Tween.EASE_IN)
				pop.clear()
				shake.clear()
				_sync(stp["snap"])
				if not stp["made"].is_empty():
					grow.clear()
					for i: int in stp["made"]:
						grow[i] = true
					await _tween("grow_k", 0.2, 1.0, 0.2, Tween.TRANS_BACK)
					grow.clear()
			"fall":
				_sync(stp["snap"])
				var mx: = 0.0
				for i: int in stp["moves"]:
					off[i] = float(stp["moves"][i])
					mx = maxf(mx, off[i])
				await _tween("fall_k", 0.0, 1.0, 0.16 + 0.04 * mx, Tween.TRANS_BOUNCE, Tween.EASE_OUT)
				off.fill(0.0)
			"eat", "lodo", "bug", "mole":
				shake = {stp["from"]: true}
				_burst(stp["to"], {"eat": PEST_COL[O_LAGARTA], "lodo": Color(0.45, 0.7, 0.25), "bug": Color(0.9, 0.2, 0.18), "mole": Color(0.5, 0.36, 0.26)}[stp["t"]])
				_sync(stp["snap"])
				grow = {stp["to"]: true}
				_say({"eat": "Nhac! A lagarta comeu", "lodo": "Eca! Lodo de lesma", "bug": "A joaninha voou", "mole": "A toupeira sumiu com uma colheita!"}[stp["t"]])
				await _tween("grow_k", 0.2, 1.0, 0.3, Tween.TRANS_BACK)
				grow.clear()
				shake.clear()
			"ant":
				shake.clear()
				for i: int in stp["cells"]:
					shake[i] = true
					fxs.append({"k": "ant", "p": _center(i), "t": 0.0, "life": 0.7})
				_sync(stp["snap"])
				_say("Formigas roubaram %d!" % int(stp["n"]) if bd.boss != "formiga_rainha" else "As formigas curam a rainha!")
				await wait(0.4 / spd)
				shake.clear()
			"boss":
				await _boss_step(stp)
			"hero":
				for f: Array in stp["fx"]:
					_fx_from(f)
				fxs.append({"k": "hero", "hid": String(stp["hid"]), "lv": int(hero.get("level", 1)), "p": Vector2(CELL * N * 0.5, CELL * N * 0.5), "t": 0.0, "life": 1.0})
				await wait(0.35 / spd)
				_sync(stp["snap"])
				grow.clear()
				for i: int in stp["cells"]:
					grow[i] = true
				await _tween("grow_k", 0.2, 1.0, 0.3, Tween.TRANS_BACK)
				grow.clear()
			"guard":
				for i: int in stp["cells"]:
					fxs.append({"k": "vassoura", "p": _center(i), "t": 0.0, "life": 0.6})
				await wait(0.3 / spd)
			"shuffle", "shuffle_soft":
				_sync(stp["snap"])
				if stp["t"] == "shuffle":
					_say("Embaralhando!")
					for i in N * N:
						grow[i] = true
					await _tween("grow_k", 0.1, 1.0, 0.4, Tween.TRANS_BACK)
					grow.clear()
	if clears >= 5:
		_say("Colheita lendária!")
	elif clears >= 3:
		_say("Que fartura!")


func _boss_step(stp: Dictionary) -> void :
	var kind: String = stp["kind"]
	var cells: Array = stp["cells"]
	var y: = 0.0
	for i: int in cells:
		y += _center(i).y
	y /= maxf(1.0, cells.size())
	fxs.append({"k": "boss", "boss": kind, "p": Vector2(0, y), "t": 0.0, "life": 0.9})
	_say({"corvo_rei": "Corvo-Rei: crá-crá!", "porco": "Porco Glutão: nhoc nhoc!", "raposa": "A Raposa passou!",
		"rato_rei": "Rato Rei: roc roc roc!", "formiga_rainha": "Rainha: formigas, ataquem!", "bode": "Bode: BÉÉÉ! Cabeçada!"}[kind])
	await wait(0.45 / spd)
	if kind == "porco":
		pop.clear()
		for i: int in cells:
			pop[i] = true
		await _tween("pop_k", 0.0, 1.0, 0.24, Tween.TRANS_QUAD, Tween.EASE_IN)
		pop.clear()
	for i: int in cells:
		_burst(i, BOSSES[kind]["col"])
	_sync(stp["snap"])
	grow.clear()
	for i: int in cells:
		grow[i] = true
	await _tween("grow_k", 0.2, 1.0, 0.3, Tween.TRANS_BACK)
	grow.clear()


func _say(s: String) -> void :
	word = s
	word_t = 1.1


func _burst(i: int, col: Color) -> void :
	fxs.append({"k": "burst", "p": _center(i), "col": col, "t": 0.0, "life": 0.5, "a": rng.randf() * TAU})


func _fx_from(f: Array) -> void :
	var i: int = f[1]
	match f[0]:
		"row", "col":
			fxs.append({"k": f[0], "p": _center(i), "t": 0.0, "life": 0.45})
		"leite":
			fxs.append({"k": "leite", "p": _center(i), "t": 0.0, "life": 0.7})
		"bomb":
			fxs.append({"k": "bomb", "p": _center(i), "r": float(f[2]), "t": 0.0, "life": 0.45})
		"melancia":
			fxs.append({"k": "bomb", "p": _center(i), "r": 2.0, "t": 0.0, "life": 0.5})
			fxs.append({"k": "sementes", "p": _center(i), "t": 0.0, "life": 0.8, "a": rng.randf() * TAU})
		"girassol":
			fxs.append({"k": "girassol", "p": _center(i), "t": 0.0, "life": 0.6})
		"galinha":
			fxs.append({"k": "bomb", "p": _center(i), "r": float(f[2]), "t": 0.0, "life": 0.5})
			fxs.append({"k": "penas", "p": _center(i), "t": 0.0, "life": 0.8, "a": rng.randf() * TAU})
		"trator":
			fxs.append({"k": "trator", "p": _center(i), "t": 0.0, "life": 0.7})
		"porco":
			fxs.append({"k": "porco", "p": _center(i), "t": 0.0, "life": 0.8})
		"all":
			fxs.append({"k": "bomb", "p": _center(i), "r": 6.0, "t": 0.0, "life": 0.6})
			fxs.append({"k": "trator", "p": _center(i), "t": 0.0, "life": 0.7})
		"chuva":
			fxs.append({"k": "chuva", "p": Vector2.ZERO, "t": 0.0, "life": 1.2})
		"raio":
			fxs.append({"k": "raio", "p": _center(i), "t": 0.0, "life": 0.5})
		"abelha", "coelho", "coroa":
			fxs.append({"k": f[0], "p": _center(i), "t": 0.0, "life": 0.9})


# ---------------------------------------------------------------- robô (autoplay)

func autoplay() -> void :
	await wait(0.8 if ctx.get("preview", false) else 0.6)
	spd = 1.6 if ctx.get("preview", false) else 4.0
	if phase == "intro":
		for k in BOOSTS.size():
			if _can_boost(k):
				_pick_boost(k)
				break
		await wait(0.3)
		await _start()
	var guard: = 0
	while not done and guard < 4000:
		guard += 1
		match phase:
			"play":
				if busy:
					await wait(0.05)
				elif charge >= need:
					await _use_hero()
				else:
					var mv: = robot_move(bd, meta())
					if mv.is_empty():
						await wait(0.1)
						continue
					sel = mv[0]
					await wait(0.12 / spd)
					await _try(mv[0], mv[1])
					await wait(0.08 / spd)
			"pick":
				await wait(0.3)
				var offer: = FASES.offer_for(int(run["seed"]), si, bl)
				var want: = 0
				for k in offer.size():
					if String(offer[k]) in ["jogadas", "coracao"]:
						want = k
						break
				var b: = body.find_child("btn_bencao_%d" % want, true, false) as Button
				if b:
					b.pressed.emit()
				else:
					_take_bencao(String(offer[want]))
			"card":
				await wait(0.3)
				var b: = body.find_child("btn_combo_next", true, false) as Button
				if b:
					b.pressed.emit()
				else:
					phase = "play"
			_:
				await wait(0.1)


# ---------------------------------------------------------------- desenho

func _txt(ci: CanvasItem, p: Vector2, s: String, fs: int, col: Color, al: = 0, w: = -1.0, outline: = 0) -> void :

	var ha: HorizontalAlignment = [HORIZONTAL_ALIGNMENT_LEFT, HORIZONTAL_ALIGNMENT_CENTER, HORIZONTAL_ALIGNMENT_RIGHT][al]
	var pos: Vector2 = p - Vector2([0.0, w * 0.5, w][al], 0)
	if outline > 0:
		ci.draw_string_outline(font, pos, s, ha, w, fs, outline, INK)
	ci.draw_string(font, pos, s, ha, w, fs, col)


func _ell(ci: CanvasItem, c: Vector2, rx: float, ry: float, col: Color, rot: = 0.0) -> void :
	var pts: = PackedVector2Array()
	for k in 24:
		var a: = TAU * k / 24.0
		pts.append(c + Vector2(cos(a) * rx, sin(a) * ry).rotated(rot))
	ci.draw_colored_polygon(pts, col)



func _paint_scene() -> void :
	var k: = body.scale.x if body.scale.x > 0.0 else 1.0
	var o: = body.position
	var x0: = - o.x / k - 4.0
	var x1: = (scene.size.x - o.x) / k + 4.0
	var y0: = - o.y / k - 4.0
	var y1: = (scene.size.y - o.y) / k + 4.0
	scene.draw_set_transform(o, 0.0, Vector2(k, k))
	var bgt: = SPR.tex("combo", "bg_" + ["vila", "porto", "imperial"][clampi(wi, 0, 2)])
	if bgt != null:
		# fundo IA cobrindo a área visível (centro calmo atrás do tabuleiro)
		var area: = Rect2(x0, y0, x1 - x0, y1 - y0)
		var ts: = bgt.get_size()
		var kk: = maxf(area.size.x / ts.x, area.size.y / ts.y)
		scene.draw_texture_rect(bgt, Rect2(area.get_center() - ts * kk * 0.5, ts * kk), false)
	else:
		match wi:
			0:
				_scene_vila(x0, x1, y0, y1)
			1:
				_scene_porto(x0, x1, y0, y1)
			_:
				_scene_imperial(x0, x1, y0, y1)
	if night:
		scene.draw_rect(Rect2(x0, y0, x1 - x0, y1 - y0), Color(0.05, 0.06, 0.2, 0.5))
		var lx: = x0 + 40.0
		var prev: = Vector2(x0, 626)
		while lx < x1:
			var lp: = Vector2(lx, 628 + sin(lx * 0.05) * 6.0)
			scene.draw_line(prev, lp, INK, 2.0, true)
			scene.draw_circle(lp + Vector2(0, 8), 16.0, Color(1, 0.8, 0.3, 0.25))
			scene.draw_circle(lp + Vector2(0, 8), 8.0, [Color(1, 0.85, 0.4), Color(1, 0.5, 0.4), Color(0.6, 0.9, 1)][int(lx / 90.0) % 3])
			prev = lp
			lx += 90.0
		for s in 40:
			var sp: = Vector2(x0 + fmod(s * 173.3, x1 - x0), y0 + fmod(s * 97.1, 60.0) + 2.0)
			scene.draw_circle(sp, 1.5 + (s % 3) * 0.6, Color(1, 1, 0.85, 0.8))
	_bunting(x0, x1, wi)

	var bw: = CELL * N
	scene.draw_style_box(sb_shadow, Rect2(BO - Vector2(16, 8), Vector2(bw + 32, bw + 32)))
	scene.draw_style_box(sb_frame, Rect2(BO - Vector2(16, 16), Vector2(bw + 32, bw + 32)))
	if wi == 0:
		for j in 4:
			var y: = BO.y - 9 + j * (bw + 18) / 3.0
			scene.draw_line(Vector2(BO.x - 12, y), Vector2(BO.x + bw + 12, y), Color(0.5, 0.3, 0.15, 0.5), 2.0)
	elif wi == 1:

		var rr: = Rect2(BO - Vector2(9, 9), Vector2(bw + 18, bw + 18))
		scene.draw_rect(rr, Color(0.92, 0.82, 0.58), false, 5.0)
		var u: = 0.0
		while u < 4.0:
			var p: = _rect_pt(rr, u)
			scene.draw_line(p - Vector2(3, 3), p + Vector2(3, 3), Color(0.6, 0.45, 0.25), 2.0)
			u += 0.04
	else:
		scene.draw_rect(Rect2(BO - Vector2(10, 10), Vector2(bw + 20, bw + 20)), Color(1, 0.92, 0.55), false, 3.0)
	for corner: Vector2 in [Vector2(-8, -8), Vector2(bw + 8, -8), Vector2(-8, bw + 8), Vector2(bw + 8, bw + 8)]:
		if wi == 2:
			_gem(scene, BO + corner, 8.0, [Color(0.9, 0.2, 0.35), Color(0.3, 0.6, 0.95)][int(corner.x > 0) ^ int(corner.y > 0)])
		elif wi == 1:
			scene.draw_circle(BO + corner, 7.0, Color(0.9, 0.3, 0.25))
			scene.draw_circle(BO + corner, 7.0, INK, false, 2.0, true)
			scene.draw_circle(BO + corner, 3.0, Color.WHITE)
		else:
			scene.draw_circle(BO + corner, 4.0, Color(0.85, 0.8, 0.7))
			scene.draw_circle(BO + corner, 4.0, INK, false, 1.5, true)
	scene.draw_rect(Rect2(BO, Vector2(bw, bw)), [Color(0.5, 0.66, 0.33), Color(0.78, 0.66, 0.44), Color(0.72, 0.5, 0.18)][wi] if not night else Color(0.25, 0.3, 0.5))
	if bd != null and bd.hex:
		# colmeia: casas de hexágono
		for i in N * N:
			var c: = BO + _center(i)
			var col: Color = (sb_g1 if (i % N) % 2 == 0 else sb_g2).bg_color
			scene.draw_colored_polygon(_hex_pts(c, HEX_W * 0.5 - 2.5), col)
			var o2: = _hex_pts(c, HEX_W * 0.5 - 2.5)
			o2.append(o2[0])
			scene.draw_polyline(o2, col.darkened(0.25), 2.0, true)
	else:
		for i in N * N:
			var r: = Rect2(BO + Vector2(i % N, int(i / N)) * CELL + Vector2(2, 2), Vector2(CELL - 4, CELL - 4))
			if bd != null and bd.hole[i]:
				# buraco: terra funda com borda de grama
				scene.draw_style_box(flat_cached(Color(0.33, 0.22, 0.13), 14), r.grow(1))
				scene.draw_style_box(flat_cached(Color(0.2, 0.13, 0.08), 18), r.grow(-8))
				scene.draw_circle(r.get_center() + Vector2(-8, 6), 3.0, Color(0.45, 0.32, 0.2))
				scene.draw_circle(r.get_center() + Vector2(9, -5), 2.0, Color(0.45, 0.32, 0.2))
				continue
			scene.draw_style_box(sb_g1 if (i % N + int(i / N)) % 2 == 0 else sb_g2, r)
	scene.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _rect_pt(r: Rect2, u: float) -> Vector2:
	var side: = int(u)
	var f: = u - side
	match side:
		0:
			return r.position + Vector2(r.size.x * f, 0)
		1:
			return r.position + Vector2(r.size.x, r.size.y * f)
		2:
			return r.end - Vector2(r.size.x * f, 0)
		_:
			return r.position + Vector2(0, r.size.y * (1.0 - f))


func _scene_vila(x0: float, x1: float, y0: float, y1: float) -> void :
	scene.draw_rect(Rect2(x0, y0, x1 - x0, y1 - y0), Color(0.46, 0.71, 0.32))
	var k0: = int(floor((x0 - y1 * 0.4) / 70.0)) - 1
	var k1: = int(ceil(x1 / 70.0)) + 1
	for k in range(k0, k1):
		var x: = k * 70.0
		scene.draw_colored_polygon(PackedVector2Array([Vector2(x, y1), Vector2(x + 35, y1), Vector2(x + 35 + (y1 - y0) * 0.4, y0), Vector2(x + (y1 - y0) * 0.4, y0)]), Color(0.5, 0.75, 0.35))

	for tx: float in [-150.0, -330.0, 1430.0, 1610.0]:
		if tx + 90 > x0 and tx - 90 < x1:
			_tent(Vector2(tx, 380), [Color(0.9, 0.25, 0.2), Color(0.25, 0.5, 0.9), Color(0.95, 0.7, 0.15), Color(0.5, 0.75, 0.3)][int(absf(tx)) % 4])
	for hx: float in [-60.0, 1340.0, -240.0, 1520.0]:
		if hx + 50 > x0 and hx - 50 < x1:
			_hay(Vector2(hx, 590))


func _scene_porto(x0: float, x1: float, y0: float, y1: float) -> void :
	scene.draw_rect(Rect2(x0, y0, x1 - x0, y1 - y0), Color(0.2, 0.55, 0.78))

	var y: = y0 + 20.0
	var row: = 0
	while y < y1:
		var x: = x0 - 40.0 + (row % 2) * 30.0
		while x < x1:
			scene.draw_arc(Vector2(x, y), 14.0, PI * 1.1, PI * 1.9, 6, Color(0.55, 0.82, 0.95, 0.7), 3.0, true)
			x += 60.0
		y += 34.0
		row += 1

	var pier: = Rect2(maxf(x0, -40.0), 24, minf(x1, 1320.0) - maxf(x0, -40.0), 610)
	scene.draw_rect(pier, Color(0.62, 0.44, 0.27))
	var px: = pier.position.x
	var plank: = 0
	while px < pier.end.x:
		scene.draw_rect(Rect2(px, pier.position.y, 44, pier.size.y), Color(0.7, 0.5, 0.3) if plank % 2 == 0 else Color(0.64, 0.45, 0.27))
		scene.draw_line(Vector2(px, pier.position.y), Vector2(px, pier.end.y), Color(0.42, 0.28, 0.16), 2.0)
		scene.draw_circle(Vector2(px + 22, pier.position.y + 12), 2.5, Color(0.35, 0.3, 0.3))
		scene.draw_circle(Vector2(px + 22, pier.end.y - 12), 2.5, Color(0.35, 0.3, 0.3))
		px += 44.0
		plank += 1
	scene.draw_rect(pier, INK, false, 3.0)
	for postx: float in [pier.position.x + 8.0, pier.end.x - 8.0]:
		for py: float in [60.0, 330.0, 600.0]:
			scene.draw_circle(Vector2(postx, py), 12.0, Color(0.45, 0.3, 0.18))
			scene.draw_circle(Vector2(postx, py), 12.0, INK, false, 2.5, true)

	for bx: float in [-150.0, 1440.0]:
		if bx + 100 > x0 and bx - 100 < x1:
			_boat(Vector2(bx, 300), bx < 0)
	for bx: float in [-260.0, 1560.0, -90.0, 1380.0]:
		if bx + 20 > x0 and bx - 20 < x1:
			var bp: = Vector2(bx, 520 + int(absf(bx)) % 60)
			scene.draw_circle(bp, 16.0, INK)
			scene.draw_circle(bp, 13.0, Color(0.95, 0.3, 0.25))
			scene.draw_rect(Rect2(bp.x - 13, bp.y - 4, 26, 8), Color.WHITE)

	for gx: float in [x0 + 60.0, 1100.0, x1 - 80.0, 250.0]:
		var gp: = Vector2(gx, 610 + fmod(gx, 17.0))
		scene.draw_arc(gp + Vector2(-8, 0), 8.0, PI * 1.15, PI * 1.85, 6, Color.WHITE, 3.0, true)
		scene.draw_arc(gp + Vector2(8, 0), 8.0, PI * 1.15, PI * 1.85, 6, Color.WHITE, 3.0, true)


func _scene_imperial(x0: float, x1: float, y0: float, y1: float) -> void :
	scene.draw_rect(Rect2(x0, y0, x1 - x0, y1 - y0), Color(0.42, 0.2, 0.42))

	var s: = 48.0
	var y: = y0
	var row: = 0
	while y < y1 + s:
		var x: = x0 - s + (row % 2) * s * 0.5
		while x < x1 + s:
			var c: = Vector2(x, y)
			scene.draw_colored_polygon(PackedVector2Array([c + Vector2(0, - s * 0.5), c + Vector2(s * 0.5, 0), c + Vector2(0, s * 0.5), c + Vector2( - s * 0.5, 0)]), Color(0.5, 0.26, 0.5))
			x += s
		y += s * 0.5
		row += 1

	scene.draw_rect(Rect2(340, y0, 600, y1 - y0), Color(0.75, 0.14, 0.2))
	scene.draw_rect(Rect2(352, y0, 576, y1 - y0), Color(0.85, 0.2, 0.25))
	for ex: float in [346.0, 934.0]:
		scene.draw_line(Vector2(ex, y0), Vector2(ex, y1), Color(1, 0.82, 0.3), 4.0)

	for cx: float in [-90.0, -260.0, 1370.0, 1540.0]:
		if cx + 50 > x0 and cx - 50 < x1:
			_column(Vector2(cx, 0), y1)
	for cx: float in [180.0, 1100.0]:
		_crown(scene, Vector2(cx, 632), 0.6)


func _bunting(x0: float, x1: float, w: int) -> void :
	var seg: = 320.0
	var sx: = floorf(x0 / seg) * seg
	var cols: Array = COLS
	if w == 1:
		cols = [Color(0.2, 0.4, 0.85), Color.WHITE, Color(0.9, 0.25, 0.2), Color(1.0, 0.8, 0.2)]
	elif w == 2:
		cols = [Color(0.98, 0.78, 0.2), Color(0.6, 0.25, 0.7), Color(0.9, 0.2, 0.35), Color(1, 0.95, 0.8)]
	var n: = 0
	while sx < x1:
		var a: = Vector2(sx, 4)
		var c: = Vector2(sx + seg, 4)
		var prev: = a
		for k in 11:
			var u: = (k + 1) / 11.0
			var p: = a.lerp(c, u) + Vector2(0, sin(u * PI) * 16.0)
			scene.draw_line(prev, p, INK if w != 1 else Color(0.85, 0.75, 0.5), 2.0 if w != 1 else 3.0, true)
			prev = p
		for k in 10:
			var u: = (k + 0.5) / 10.0
			var p: = a.lerp(c, u) + Vector2(0, sin(u * PI) * 16.0)
			var col: Color = cols[(n * 10 + k) % cols.size()]
			var tri: PackedVector2Array
			if w == 2:
				tri = PackedVector2Array([p + Vector2(-9, -1), p + Vector2(9, -1), p + Vector2(9, 26), p + Vector2(0, 19), p + Vector2(-9, 26)])
			elif w == 1:
				tri = PackedVector2Array([p + Vector2(-10, -1), p + Vector2(10, -1), p + Vector2(10, 18), p + Vector2(-10, 18)])
			else:
				tri = PackedVector2Array([p + Vector2(-11, -1), p + Vector2(11, -1), p + Vector2(0, 22)])
			scene.draw_colored_polygon(tri, col)
			var closed: = tri.duplicate()
			closed.append(tri[0])
			scene.draw_polyline(closed, INK, 2.0, true)
			if w == 1 and k % 2 == 0:
				scene.draw_rect(Rect2(p + Vector2(-4, 5), Vector2(8, 8)), cols[(n * 10 + k + 2) % cols.size()])
		sx += seg
		n += 1


func _tent(c: Vector2, col: Color) -> void :
	scene.draw_rect(Rect2(c + Vector2(-80, 0), Vector2(160, 150)), Color(0.75, 0.55, 0.32))
	scene.draw_rect(Rect2(c + Vector2(-80, 0), Vector2(160, 150)), INK, false, 3.0)
	scene.draw_rect(Rect2(c + Vector2(-70, 60), Vector2(140, 40)), Color(0.6, 0.4, 0.22))
	for k in 5:
		_crop_mini(c + Vector2(-56 + k * 28, 56), k % 6)
	for k in 6:
		var x: = c.x - 90 + k * 30.0
		var tri: = PackedVector2Array([Vector2(x, c.y - 70), Vector2(x + 30, c.y - 70), Vector2(x + 30, c.y), Vector2(x + 15, c.y + 14), Vector2(x, c.y)])
		scene.draw_colored_polygon(tri, col if k % 2 == 0 else Color.WHITE)
	scene.draw_polyline(PackedVector2Array([Vector2(c.x - 90, c.y - 70), Vector2(c.x + 90, c.y - 70), Vector2(c.x + 90, c.y), Vector2(c.x - 90, c.y), Vector2(c.x - 90, c.y - 70)]), INK, 3.0, true)


func _crop_mini(c: Vector2, k: int) -> void :
	scene.draw_circle(c, 11.0, INK)
	scene.draw_circle(c, 9.0, COLS[k])
	scene.draw_circle(c + Vector2(-3, -3), 3.0, Color(1, 1, 1, 0.6))


func _hay(c: Vector2) -> void :
	scene.draw_rect(Rect2(c + Vector2(-46, -30), Vector2(92, 52)), Color(0.93, 0.78, 0.36))
	for k in 5:
		scene.draw_line(c + Vector2(-40 + k * 20, -26), c + Vector2(-44 + k * 20, 18), Color(0.8, 0.62, 0.25), 2.0)
	scene.draw_line(c + Vector2(-46, -8), c + Vector2(46, -8), Color(0.7, 0.3, 0.2), 4.0)
	scene.draw_rect(Rect2(c + Vector2(-46, -30), Vector2(92, 52)), INK, false, 3.0)


func _boat(c: Vector2, flip: bool) -> void :
	var sg: = -1.0 if flip else 1.0
	var hull: = PackedVector2Array([c + Vector2(-90, 0), c + Vector2(90, 0), c + Vector2(60 * sg, 44), c + Vector2(-60 * sg, 44)])
	scene.draw_colored_polygon(hull, Color(0.85, 0.35, 0.25))
	var h2: = hull.duplicate()
	h2.append(hull[0])
	scene.draw_polyline(h2, INK, 3.0, true)
	scene.draw_line(c + Vector2(0, 0), c + Vector2(0, -150), Color(0.45, 0.3, 0.18), 6.0)
	var sail: = PackedVector2Array([c + Vector2(6, -140), c + Vector2(6, -16), c + Vector2(80, -16)])
	scene.draw_colored_polygon(sail, Color(0.97, 0.95, 0.88))
	var s2: = sail.duplicate()
	s2.append(sail[0])
	scene.draw_polyline(s2, INK, 3.0, true)


func _column(c: Vector2, y1: float) -> void :
	scene.draw_rect(Rect2(c.x - 34, c.y, 68, y1), Color(0.95, 0.9, 0.8))
	for k in 3:
		scene.draw_line(Vector2(c.x - 18 + k * 18, c.y), Vector2(c.x - 18 + k * 18, y1), Color(0.8, 0.74, 0.62), 4.0)
	scene.draw_rect(Rect2(c.x - 44, c.y + 20, 88, 24), Color(1, 0.82, 0.3))
	scene.draw_rect(Rect2(c.x - 44, c.y + 20, 88, 24), INK, false, 3.0)
	scene.draw_rect(Rect2(c.x - 34, c.y, 68, y1), INK, false, 3.0)


func _crown(ci: CanvasItem, c: Vector2, sc: float) -> void :
	var pts: = PackedVector2Array()
	for p: Vector2 in [Vector2(-30, 16), Vector2(-34, -14), Vector2(-16, 0), Vector2(0, -22), Vector2(16, 0), Vector2(34, -14), Vector2(30, 16)]:
		pts.append(c + p * sc)
	ci.draw_colored_polygon(pts, Ui.GOLD)
	var p2: = pts.duplicate()
	p2.append(pts[0])
	ci.draw_polyline(p2, INK, 2.5, true)
	for p: Vector2 in [Vector2(-34, -14), Vector2(0, -22), Vector2(34, -14)]:
		ci.draw_circle(c + p * sc, 4.0 * sc + 1.0, Color(0.9, 0.2, 0.3))


func _gem(ci: CanvasItem, c: Vector2, r: float, col: Color) -> void :
	var pts: = PackedVector2Array([c + Vector2(0, - r), c + Vector2(r, 0), c + Vector2(0, r), c + Vector2( - r, 0)])
	ci.draw_colored_polygon(pts, col)
	pts.append(pts[0])
	ci.draw_polyline(pts, INK, 2.0, true)
	ci.draw_circle(c + Vector2( - r * 0.3, - r * 0.3), r * 0.22, Color(1, 1, 1, 0.7))


func _paint_hud() -> void :
	if bd == null:
		return
	_left_panel()
	_right_panel()


func _left_panel() -> void :
	var r: = Rect2(24, 40, 320, 580)
	hud.draw_style_box(sb_panel, r)
	var cx: = r.position.x + r.size.x * 0.5
	var st: = cur_stage()
	_txt(hud, Vector2(cx, 78), "Etapa %d de %d" % [si + 1, stages.size()], 26, Ui.WOOD.darkened(0.35), 1, 300)
	var nm: String = (String(BOSSES[st["boss"]]["name"]) + (" (final)" if bool(st.get("final", false)) else "")) if is_boss() else String(st["name"])
	_txt(hud, Vector2(cx, 100), nm, 16, Ui.RED.darkened(0.2) if is_boss() else INK.lightened(0.3), 1, 300)
	_draw_path(hud, Rect2(r.position.x + 14, 110, r.size.x - 28, 46), false)
	# corações
	var hn: = maxi(hearts, hearts0)
	for k in hn:
		var hc: = Vector2(cx + (k - (hn - 1) * 0.5) * 34.0, 178)
		var sh: = sin(tt * 40.0) * 3.0 if hurt_t > 0.0 and k == hearts else 0.0
		ART.draw_heart(hud, hc + Vector2(sh, 0), 13.0, k < hearts)
	# jogadas
	var jc: = Vector2(cx, 250)
	var col: = Ui.GREEN if left > 5 else (Color(1.0, 0.6, 0.1) if left > 2 else Ui.RED)
	hud.draw_circle(jc + Vector2(0, 4), 46.0, col.darkened(0.45))
	hud.draw_circle(jc, 46.0, col)
	hud.draw_circle(jc, 46.0, INK, false, 3.0, true)
	hud.draw_circle(jc + Vector2(-14, -18), 10.0, Color(1, 1, 1, 0.35))
	_txt(hud, jc + Vector2(0, 16), str(left), 44, Color.WHITE, 1, 120, 8)
	_txt(hud, jc + Vector2(0, 68), "jogadas", 18, INK, 1, 200)
	_txt(hud, Vector2(r.position.x + 24, 344), "Meta", 24, Ui.WOOD.darkened(0.35))
	var y: = 354.0
	var m: = meta()
	var rh: = 54.0 if m.size() <= 2 else 46.0
	for k: String in m:
		var goal: int = m[k]
		var have: = clampi(int(bd.got.get(k, 0)), 0, goal)
		var row: = Rect2(r.position.x + 18, y, r.size.x - 36, rh)
		hud.draw_style_box(sb_row, row)
		_meta_icon(hud, k, row.position + Vector2(34, rh * 0.5), 0.78)
		if k == "chefe":
			var bar: = Rect2(row.position + Vector2(66, rh * 0.5 - 11), Vector2(row.size.x - 80, 22))
			hud.draw_style_box(flat_cached(Color(0.3, 0.2, 0.2), 11), bar)
			var fr: = 1.0 - float(have) / goal
			if fr > 0.0:
				hud.draw_style_box(flat_cached(Color(0.9, 0.25, 0.2), 11), Rect2(bar.position, Vector2(maxf(22.0, bar.size.x * fr), bar.size.y)))
			hud.draw_style_box(sbox_cached(Color(0, 0, 0, 0), INK, 11, 2), bar)
			_txt(hud, bar.position + Vector2(bar.size.x * 0.5, 17), "%d" % (goal - have), 17, Color.WHITE, 1, bar.size.x, 5)
		else:
			var nm2: String = "ouro" if k == "ouro" else String(NAMES[k])
			_txt(hud, row.position + Vector2(66, rh * 0.5 + 7), nm2.substr(0, 1).to_upper() + nm2.substr(1), 18, INK)
			if have >= goal:
				var c0: = row.position + Vector2(row.size.x - 32, rh * 0.5)
				hud.draw_circle(c0, 15.0, Ui.GREEN)
				hud.draw_circle(c0, 15.0, INK, false, 2.5, true)
				hud.draw_polyline(PackedVector2Array([c0 + Vector2(-7, 0), c0 + Vector2(-2, 6), c0 + Vector2(8, -6)]), Color.WHITE, 4.0, true)
			else:
				_txt(hud, row.position + Vector2(row.size.x - 14, rh * 0.5 + 8), "%d/%d" % [have, goal], 20, Ui.WOOD.darkened(0.4), 2, 100)
		y += rh + 6.0
	_txt(hud, Vector2(cx, 588), "Pontos", 15, INK.lightened(0.3), 1, 300)
	_txt(hud, Vector2(cx, 612), str(score_total + score_for(bd.got)), 24, Ui.GOLD, 1, 300, 6)


func _right_panel() -> void :
	var r: = Rect2(936, 40, 320, 580)
	hud.draw_style_box(sb_panel, r)
	var cx: = r.position.x + r.size.x * 0.5
	var x: = r.position.x + 20
	var hid: = String(hero.get("id", "galinha"))
	_txt(hud, Vector2(cx, 74), _hero_name(), 22, Ui.WOOD.darkened(0.35), 1, 300)
	var hop: = absf(sin(hero_t * 12.0)) * 18.0 if hero_t > 0.0 else 0.0
	var hr: = Rect2(cx - 82, 80 - hop, 164, 164)
	if charge >= need:
		hud.draw_circle(hr.get_center() + Vector2(0, 6), 74.0 + 4.0 * sin(tt * 5.0), Color(1, 0.85, 0.3, 0.35))
	ART.draw_hero(hud, hid, int(hero.get("level", 1)), hr, tt)
	_txt(hud, Vector2(cx, 256), "Nível %d" % int(hero.get("level", 1)), 15, INK.lightened(0.25), 1, 200)
	var bar: = Rect2(x, 266, r.size.x - 40, 30)
	hud.draw_style_box(flat_cached(Color(0.3, 0.22, 0.18), 15), bar)
	var fr: = clampf(charge / need, 0.0, 1.0)
	if fr > 0.0:
		var bc: = Ui.GOLD if fr >= 1.0 else Color(0.98, 0.6, 0.2)
		hud.draw_style_box(flat_cached(bc, 15), Rect2(bar.position, Vector2(maxf(30.0, bar.size.x * fr), bar.size.y)))
	hud.draw_style_box(sbox_cached(Color(0, 0, 0, 0), INK, 15, 3), bar)
	_txt(hud, bar.position + Vector2(bar.size.x * 0.5, 22), "Barra cheia!" if fr >= 1.0 else "%d / %d" % [int(charge), int(ceil(need))], 17, Color.WHITE, 1, bar.size.x, 5)
	var y: = 386.0
	if is_boss():
		var kind: String = cur_stage()["boss"]
		var bo: Dictionary = BOSSES[kind]
		_txt(hud, Vector2(cx, y + 8), String(bo["name"]), 22, Ui.RED.darkened(0.3), 1, 300)
		var shake_x: = sin(tt * 70.0) * 6.0 if hurt_t > 0.0 else 0.0
		_boss_art(hud, kind, Vector2(cx + shake_x, y + 82), 0.62, hurt_t > 0.0)
		var togo: = boss_every(bd) - bd.boss_t
		_txt(hud, Vector2(cx, y + 158), "Em %d %s: %s" % [togo, "jogada" if togo == 1 else "jogadas", bo["act"]], 16, INK, 1, 300)
	else:
		_txt(hud, Vector2(x, y + 8), "Nesta etapa", 20, Ui.WOOD.darkened(0.35))
		y += 18.0
		var rows: = _phase_rows()
		if rows.is_empty():
			_txt(hud, Vector2(x, y + 26), "Nada atrapalha: só colher!", 16, INK.lightened(0.2))
		for pe: Array in rows.slice(0, 3):
			_meta_icon(hud, pe[0], Vector2(x + 22, y + 24), 0.62)
			_txt(hud, Vector2(x + 50, y + 20), pe[1], 17, INK)
			_txt(hud, Vector2(x + 50, y + 38), pe[2], 13, INK.lightened(0.25), 0, 236)
			y += 46.0
	if not bl.is_empty():
		_txt(hud, Vector2(x, 574), "Bênçãos", 15, Ui.WOOD.darkened(0.35))
		var n: = mini(bl.size(), 7)
		for k in n:
			ART.draw_bencao(hud, String(bl[bl.size() - n + k]), Rect2(x + k * 40, 580, 36, 36), tt)


func _phase_rows() -> Array:
	var st: = cur_stage()
	var rows: = []
	var pr: Dictionary = st.get("pragas", {})
	var txt: = {"corvo": ["Corvo", "sai com combinação ao lado"], "lagarta": ["Lagarta", "come uma colheita por jogada"],
		"caixote": ["Caixote", "aguenta duas batidas"], "lesma": ["Lesma de lodo", "espalha lodo se ninguém encostar"],
		"toupeira": ["Toupeira", "pula e some com colheitas"], "formiga": ["Formiga", "rouba colheitas da meta"]}
	for k: String in ["formiga", "toupeira", "lesma", "lagarta", "corvo", "caixote"]:
		if pr.has(k):
			rows.append([k, txt[k][0], txt[k][1]])
	if st.has("joaninha"):
		rows.append(["joaninha", "Joaninha", "trava a colheita e voa"])
	if st.has("lodo"):
		rows.append(["lodo", "Lodo", "gruda a peça: combine para lavar"])
	if st.has("gelo"):
		rows.append(["gelo", "Gelo", "combine em cima para quebrar"])
	if st.has("cadeado"):
		rows.append(["cadeado", "Cadeado", "não troca; combine para abrir"])
	if st.has("ouro"):
		rows.append(["ouro", "Colheita de ouro", "brilha: combine para guardar"])
	return rows


# Caminho da partida: bolinhas dos tabuleiros e coroas dos chefes.
func _draw_path(ci: CanvasItem, r: Rect2, big: bool) -> void :
	var n: = stages.size()
	if n <= 0:
		return
	var y: = r.position.y + r.size.y * 0.5
	var stp: = (r.size.x - 40.0) / maxf(1.0, float(n - 1))
	var rad: = 14.0 if big else 11.0
	ci.draw_line(Vector2(r.position.x + 20, y), Vector2(r.end.x - 20, y), Color(0.55, 0.42, 0.3), 4.0)
	for k in n:
		var c: = Vector2(r.position.x + 20 + k * stp, y)
		var s0: Dictionary = stages[k]
		var boss: = String(s0["kind"]) == "boss"
		var rr: = rad * (1.35 if boss else 1.0)
		if k == si and phase != "end":
			ci.draw_circle(c, rr + 6.0 + 2.0 * sin(tt * 5.0), Color(1, 0.9, 0.35, 0.55))
		var col: Color = STAGE_COL["boss" if boss else "board"]
		if k > si:
			col = col.lerp(Color(0.75, 0.7, 0.62), 0.55)
		ci.draw_circle(c, rr + 2.5, INK)
		ci.draw_circle(c, rr, col)
		if boss:
			_crown(ci, c + Vector2(0, -1), 0.42 if not big else 0.5)
		if k < stage_res.size():
			if stage_res[k]:
				ci.draw_polyline(PackedVector2Array([c + Vector2(-6, 0), c + Vector2(-2, 5), c + Vector2(7, -6)]), Color.WHITE, 3.5, true)
			else:
				ci.draw_line(c + Vector2(-5, -5), c + Vector2(5, 5), Color.WHITE, 3.0, true)
				ci.draw_line(c + Vector2(5, -5), c + Vector2(-5, 5), Color.WHITE, 3.0, true)


func _chest(ci: CanvasItem, c: Vector2, sc: float, open: bool, next: bool) -> void :
	ci.draw_set_transform(c, 0.0, Vector2(sc, sc))
	if next:
		ci.draw_circle(Vector2.ZERO, 30.0, Color(1, 0.9, 0.4, 0.45))
	var sp: = SPR.tex("combo", "m_bau_aberto" if open else ("m_bau" if next else "m_bau_cinza"))
	if sp != null:
		SPR.draw_fit(ci, sp, Rect2(-28, -32, 56, 56))
		ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		return
	var wood: = Color(0.72, 0.45, 0.22) if (open or next) else Color(0.6, 0.55, 0.5)
	ci.draw_rect(Rect2(-22, -4, 44, 26), INK)
	ci.draw_rect(Rect2(-19, -1, 38, 20), wood)
	if open:
		ci.draw_colored_polygon(PackedVector2Array([Vector2(-22, -4), Vector2(22, -4), Vector2(26, -26), Vector2(-18, -26)]), INK)
		ci.draw_colored_polygon(PackedVector2Array([Vector2(-19, -6), Vector2(19, -6), Vector2(23, -23), Vector2(-15, -23)]), wood.lightened(0.15))
		for k in 3:
			ci.draw_circle(Vector2(-8 + k * 8, -6), 5.0, Ui.GOLD)
	else:
		ci.draw_rect(Rect2(-22, -20, 44, 18), INK)
		ci.draw_rect(Rect2(-19, -17, 38, 13), wood.lightened(0.12))
	ci.draw_rect(Rect2(-4, -8, 8, 10), Ui.GOLD if (open or next) else Color(0.75, 0.72, 0.65))
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _star(ci: CanvasItem, c: Vector2, rad: float, on: bool) -> void :
	var sp: = SPR.tex("combo", "m_estrela")
	if sp != null:
		SPR.draw_fit(ci, sp, Rect2(c - Vector2(rad, rad) * 1.15, Vector2(rad, rad) * 2.3), Color.WHITE if on else Color(0.5, 0.47, 0.44, 0.75))
		return
	var pts: = PackedVector2Array()
	for k in 10:
		var a: = - PI / 2 + k * PI / 5.0
		var rr: = rad if k % 2 == 0 else rad * 0.45
		pts.append(c + Vector2(cos(a), sin(a)) * rr)
	ci.draw_colored_polygon(pts, Ui.GOLD if on else Color(0.75, 0.7, 0.62))
	pts.append(pts[0])
	ci.draw_polyline(pts, INK, 2.5, true)
	if on:
		ci.draw_circle(c + Vector2( - rad * 0.2, - rad * 0.25), rad * 0.15, Color(1, 1, 1, 0.6))



func _meta_icon(ci: CanvasItem, k: String, c: Vector2, sc: float) -> void :
	if k in PEST:
		_piece(ci, c, -1, S_NONE, PEST.find(k), 2, sc)
	elif CROPS.has(k):
		_piece(ci, c, CROPS.find(k), S_NONE, 0, 0, sc)
	elif k == "chefe":
		_boss_art(ci, String(cur_stage().get("boss", "corvo_rei")), c + Vector2(0, 2) * sc, 0.34 * sc, false)
	elif k == "joaninha":
		ART.draw_joaninha(ci, c, R * 0.8 * sc, tt)
	elif k == "lodo":
		ART.draw_lodo(ci, c, R * sc, tt)
	else:
		ci.draw_set_transform(c, 0.0, Vector2(sc, sc))
		var mt: Texture2D = null
		match k:
			"gelo":
				mt = SPR.tex("combo", "t_gelo2")
			"ouro":
				mt = SPR.tex("combo", "m_ouro")
			"cadeado":
				mt = SPR.tex("combo", "t_cadeado")
			"relogio":
				mt = SPR.tex("combo", "m_relogio")
		if mt != null:
			SPR.draw_fit(ci, mt, Rect2(-R * 1.15, -R * 1.15, R * 2.3, R * 2.3))
			ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			return
		match k:
			"gelo":
				ci.draw_style_box(sb_ice2, Rect2( - R, - R, R * 2, R * 2))
				ci.draw_line(Vector2( - R * 0.6, - R * 0.2), Vector2( - R * 0.1, - R * 0.7), Color(1, 1, 1, 0.9), 4.0, true)
				ci.draw_line(Vector2( - R * 0.5, R * 0.3), Vector2(R * 0.4, - R * 0.6), Color(1, 1, 1, 0.7), 3.0, true)
			"ouro":
				ci.draw_circle(Vector2.ZERO, R + 2.5, INK)
				ci.draw_circle(Vector2.ZERO, R, GOLD_COL.darkened(0.15))
				ci.draw_circle(Vector2(-1, -1), R * 0.78, GOLD_COL)
				_txt(ci, Vector2(0, R * 0.38), "$", 30, Color(0.75, 0.5, 0.05), 1, R * 2)
				_sparkle(ci, Vector2(R * 0.7, - R * 0.7), 8.0)
			"cadeado":
				_padlock(ci, Vector2.ZERO, 1.3)
			"relogio":
				ci.draw_circle(Vector2.ZERO, R + 2.5, INK)
				ci.draw_circle(Vector2.ZERO, R, Color.WHITE)
				ci.draw_line(Vector2.ZERO, Vector2(0, - R * 0.7), INK, 3.0, true)
				ci.draw_line(Vector2.ZERO, Vector2(R * 0.5, R * 0.1), INK, 3.0, true)
				ci.draw_circle(Vector2(0, - R - 4), 5.0, Ui.RED)
		ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _sparkle(ci: CanvasItem, c: Vector2, r: float) -> void :
	ci.draw_colored_polygon(PackedVector2Array([c + Vector2(0, - r), c + Vector2(r * 0.25, - r * 0.25), c + Vector2(r, 0), c + Vector2(r * 0.25, r * 0.25), c + Vector2(0, r), c + Vector2( - r * 0.25, r * 0.25), c + Vector2( - r, 0), c + Vector2( - r * 0.25, - r * 0.25)]), Color(1, 1, 0.85))


func _padlock(ci: CanvasItem, c: Vector2, sc: float) -> void :
	var s: = sc * 10.0
	var sp: = SPR.tex("combo", "t_cadeado")
	if sp != null:
		SPR.draw_fit(ci, sp, Rect2(c - Vector2(s, s) * 1.6, Vector2(s, s) * 3.2))
		return
	ci.draw_arc(c + Vector2(0, - s * 0.5), s * 0.85, PI, TAU, 10, INK, s * 0.55, true)
	ci.draw_arc(c + Vector2(0, - s * 0.5), s * 0.85, PI, TAU, 10, Color(0.75, 0.75, 0.8), s * 0.3, true)
	ci.draw_rect(Rect2(c + Vector2( - s * 1.25, - s * 0.6), Vector2(s * 2.5, s * 1.9)), INK)
	ci.draw_rect(Rect2(c + Vector2( - s * 1.05, - s * 0.4), Vector2(s * 2.1, s * 1.5)), Color(0.98, 0.76, 0.2))
	ci.draw_circle(c + Vector2(0, s * 0.2), s * 0.28, INK)
	ci.draw_rect(Rect2(c + Vector2( - s * 0.1, s * 0.2), Vector2(s * 0.2, s * 0.6)), INK)


func _paint_board() -> void :
	var hexa: = bd != null and bd.hex
	var ice_t: = [null, SPR.tex("combo", "t_gelo1"), SPR.tex("combo", "t_gelo2")]
	for i in N * N:
		if dice[i] > 0 and ice_t[mini(dice[i], 2)] == null:
			var r: = _cell_rect(i, 3.0)
			if hexa:
				boardc.draw_colored_polygon(_hex_pts(r.get_center(), HEX_W * 0.5 - 3.0), Color(ICE_COL, 0.85) if dice[i] == 1 else Color(0.55, 0.8, 0.98, 0.92))
			else:
				boardc.draw_style_box(sb_ice if dice[i] == 1 else sb_ice2, r)
			boardc.draw_line(r.position + Vector2(8, 22), r.position + Vector2(22, 8), Color(1, 1, 1, 0.8), 3.0, true)
			if dice[i] >= 2:
				boardc.draw_line(r.position + Vector2(10, 40), r.position + Vector2(40, 10), Color(1, 1, 1, 0.6), 3.0, true)
	if sel >= 0:
		var r: = _cell_rect(sel, 3.0)
		boardc.draw_rect(r, Color(1, 0.95, 0.5, 0.45 + 0.2 * sin(tt * 8.0)))
		boardc.draw_rect(r, Color(1, 0.85, 0.2), false, 3.0)
	for i: int in hint:
		boardc.draw_rect(_cell_rect(i, 4.0), Color(1, 1, 1, 0.25 + 0.2 * sin(tt * 6.0)))

	for pass_ in 2:
		for i in N * N:
			var is_pest: bool = dob[i] != O_NONE
			if is_pest != (pass_ == 1):
				continue
			if not is_pest and dc[i] < 0 and ds[i] == S_NONE:
				continue
			var p: = _center(i)
			if i == swap_a:
				p = _center(swap_a).lerp(_center(swap_b), swap_k)
			elif i == swap_b:
				p = _center(swap_b).lerp(_center(swap_a), swap_k)
			if off[i] != 0.0:
				p.y -= off[i] * (1.0 - fall_k) * (HEX_H if hexa else CELL)
			var sc: = 1.0
			if pop.has(i):
				sc = (1.0 + 0.3 * sin(pop_k * PI)) * (1.0 - pop_k)
			elif grow.has(i):
				sc = grow_k
			if shake.has(i):
				p.x += sin(tt * 60.0) * 4.0
			if i == swap_a or i == swap_b:
				sc *= 1.0 + 0.12 * sin(swap_k * PI)
			if sc <= 0.02:
				continue
			if hexa:
				sc *= 0.94
			if dgold[i] and not is_pest:
				boardc.draw_circle(p, R * 1.2 * sc, Color(1, 0.85, 0.25, 0.55 + 0.15 * sin(tt * 4.0 + i)))
			_piece(boardc, p, dc[i], ds[i], dob[i], dhp[i], sc)
			if dgold[i] and not is_pest:
				_sparkle(boardc, p + Vector2(R * 0.75, - R * 0.75) * sc, 7.0 + 2.0 * sin(tt * 6.0 + i))
			match dlock[i]:
				1 when SPR.tex("combo", "t_cadeado") != null:
					SPR.draw_fit(boardc, SPR.tex("combo", "t_cadeado"), Rect2(p + Vector2(0, R * 0.12) - Vector2(R, R) * 0.95, Vector2(R, R) * 1.9), Color(1, 1, 1, 0.9))
				1:
					boardc.draw_line(p + Vector2( - R, - R), p + Vector2(R, R), Color(0.45, 0.45, 0.5), 5.0, true)
					boardc.draw_line(p + Vector2(R, - R), p + Vector2( - R, R), Color(0.45, 0.45, 0.5), 5.0, true)
					_padlock(boardc, p + Vector2(0, R * 0.35), 1.0)
				2:
					ART.draw_lodo(boardc, p, R, tt + i * 0.37)
				3:
					ART.draw_joaninha(boardc, p + Vector2(R * 0.35, - R * 0.45), R * 0.62, tt + i * 0.5)
	# gelo IA: bloco translúcido por cima da peça (a cor da peça continua visível)
	for i in N * N:
		if dice[i] > 0:
			var it: Texture2D = ice_t[mini(dice[i], 2)]
			if it != null:
				var r: = _cell_rect(i, 2.0)
				boardc.draw_texture_rect(it, r, false, Color(1, 1, 1, 0.5 if dice[i] == 1 else 0.6))
	for f: Dictionary in fxs:
		_paint_fx(f)
	if word_t > 0.0:
		var u: = clampf(1.1 - word_t, 0.0, 1.0)
		var sz: = int(40 + 10 * minf(1.0, u * 6.0))
		var a: = clampf(word_t * 3.0, 0.0, 1.0)
		var c: = Vector2(CELL * N * 0.5, CELL * N * 0.5 - u * 30.0)
		_txt(boardc, c + Vector2(0, 14), word, sz if word.length() < 22 else sz - 12, Color(1, 0.9, 0.3, a), 1, CELL * N, 10)


func _paint_fx(f: Dictionary) -> void :
	var u: float = f["t"] / f["life"]
	var p: Vector2 = f["p"]
	match f["k"]:
		"leite", "sementes", "girassol", "porco", "raio", "abelha", "coelho", "coroa", "ant", "vassoura":
			ART.draw_fx(boardc, String(f["k"]), p, u, tt, CELL * N, float(f.get("a", 0.0)))
		"hero":
			ART.draw_hero_pop(boardc, String(f["hid"]), int(f.get("lv", 1)), p, u, tt)
		"unlock" when int(f.get("lk", 1)) == 3:
			ART.draw_joaninha(boardc, p + Vector2(40.0 * u, -70.0 * u), R * 0.62, tt * 3.0)
		"unlock" when int(f.get("lk", 1)) == 2:
			ART.draw_fx(boardc, "splash", p, u, tt, CELL * N, 0.0)
		"burst":
			var col: Color = f["col"]
			boardc.draw_circle(p, 8.0 + 30.0 * u, Color(1, 1, 1, 0.6 * (1.0 - u)), false, 4.0 * (1.0 - u) + 1.0, true)
			for k in 7:
				var a: float = f["a"] + k * TAU / 7.0
				var q: = p + Vector2(cos(a), sin(a)) * (10.0 + 38.0 * u) + Vector2(0, 30.0 * u * u)
				boardc.draw_circle(q, 5.0 * (1.0 - u) + 1.0, col)
		"ice":
			for k in 6:
				var a: float = f["a"] + k * TAU / 6.0
				var q: = p + Vector2(cos(a), sin(a)) * (8.0 + 34.0 * u) + Vector2(0, 40.0 * u * u)
				boardc.draw_colored_polygon(PackedVector2Array([q + Vector2(-5, 0), q + Vector2(0, -7), q + Vector2(5, 2)]), Color(0.8, 0.95, 1.0, 1.0 - u))
		"unlock":
			_padlock(boardc, p + Vector2(0, -40.0 * u), 1.0 + u)
		"penas":
			for k in 8:
				var a: float = f["a"] + k * TAU / 8.0
				var q: = p + Vector2(cos(a), sin(a)) * (14.0 + 70.0 * u) + Vector2(sin(u * 12.0 + k) * 6.0, 30.0 * u * u)
				_ell(boardc, q, 4.0, 9.0, Color(1, 1, 1, 1.0 - u * 0.8), a + u * 3.0)
		"row", "col":
			var w: = CELL * 0.7 * (1.0 - u) + 4.0
			var rr: = Rect2(0, p.y - w * 0.5, CELL * N, w) if f["k"] == "row" else Rect2(p.x - w * 0.5, 0, w, CELL * N)
			boardc.draw_rect(rr, Color(0.55, 0.85, 1.0, 0.75 * (1.0 - u)))
			for k in 8:
				var q: = Vector2(k * CELL + CELL * 0.5, p.y + sin(k * 1.7 + u * 9.0) * 12.0) if f["k"] == "row" else Vector2(p.x + sin(k * 1.7 + u * 9.0) * 12.0, k * CELL + CELL * 0.5)
				_ell(boardc, q, 5.0, 8.0, Color(0.3, 0.6, 1.0, 1.0 - u))
		"bomb":
			var rad: float = CELL * (float(f["r"]) + 0.5) * (0.4 + 0.8 * u)
			boardc.draw_circle(p, rad, Color(1.0, 0.85, 0.4, 0.35 * (1.0 - u)))
			boardc.draw_circle(p, rad, Color(0.85, 0.55, 0.15, 1.0 - u), false, 8.0 * (1.0 - u) + 1.0, true)
		"trator":
			var x: = -60.0 + (CELL * N + 120.0) * u
			_piece(boardc, Vector2(x, p.y), -1, S_TRATOR, 0, 0, 1.4)
			boardc.draw_circle(Vector2(x - 50, p.y + 20), 10.0 + 6.0 * sin(u * 30.0), Color(0.9, 0.9, 0.9, 0.7))
		"chuva":
			for k in 40:
				var x: = fmod(k * 53.7, CELL * N)
				var y: = fmod(k * 91.3 + u * 900.0, CELL * N + 40.0) - 20.0
				boardc.draw_line(Vector2(x, y), Vector2(x - 4, y + 16), Color(0.45, 0.7, 1.0, 0.85 * (1.0 - u * 0.6)), 3.0, true)
			_ell(boardc, Vector2(CELL * N * 0.5, 24), 180.0, 34.0, Color(0.85, 0.88, 0.95, 0.9 * (1.0 - u)))
		"boss":
			var x: = -90.0 + (CELL * N + 180.0) * u
			_boss_art(boardc, f["boss"], Vector2(x, p.y + sin(u * 20.0) * 8.0), 0.6, false)



func _piece(ci: CanvasItem, c: Vector2, k: int, sp: int, o: int, hp: int, sc: float) -> void :
	ci.draw_set_transform(c, 0.0, Vector2(sc, sc))
	if o != O_NONE:
		_pest(ci, o, hp)
	elif sp == S_TRATOR:
		_tractor(ci)
	elif sp == S_GALINHA:
		_galinha(ci)
	elif k >= 0:
		# sombra e fruta (com o chapéu do visual) são sempre iguais: vêm prontas
		# do atlas (1 chamada cada em vez de ~20 primitivas por peça)
		bake().put(ci, "c_sombra", PIECE_SHADOW_RECT, _piece_shadow)
		if sp == S_BOMB:
			ci.draw_circle(Vector2.ZERO, R * 1.18, Color(1.0, 0.85, 0.35, 0.35 + 0.15 * sin(tt * 5.0)))
		if sp == S_GIRASSOL:
			var gs: = SPR.tex("combo", "s_girassol")
			if gs != null:
				# girassol IA girando atrás da colheita
				ci.draw_set_transform(c, tt * 0.8, Vector2(sc, sc))
				SPR.draw_fit(ci, gs, Rect2(-R * 1.3, -R * 1.3, R * 2.6, R * 2.6))
				ci.draw_set_transform(c, 0.0, Vector2(sc, sc))
			else:
				ART.draw_girassol_back(ci, R, tt)
		elif sp == S_MELANCIA:
			ci.draw_circle(Vector2.ZERO, R * 1.2, Color(0.95, 0.35, 0.4, 0.3 + 0.15 * sin(tt * 6.0)))
		var hat: = crop_skin == "visual_chapeu"
		var cs: Texture2D = SPR.tex("combo", "c_" + CROPS[k]) if k < CROPS.size() else null
		if cs != null:
			# colheita IA (PNG com mipmaps: uma draw_texture_rect por peça)
			SPR.draw_fit(ci, cs, Rect2(-R * 1.12, -R * 1.12, R * 2.24, R * 2.24))
			if hat:
				ART.crop_hat(ci, R, k)
		else:
			bake().put(ci, "c_fruta|%d|%d" % [k, int(hat)], PIECE_RECT, func(c: CanvasItem) -> void :
				_crop(c, k)
				if hat:
					ART.crop_hat(c, R, k))
		if crop_skin == "visual_doce":
			ART.crop_doce(ci, R, k, tt)
		if sp == S_ROW or sp == S_COL:
			_regador(ci, sp == S_ROW)
		elif sp == S_BOMB:
			var hs: = SPR.tex("combo", "s_chapeu")
			if hs != null:
				SPR.draw_fit(ci, hs, Rect2(-R * 1.0, -R * 1.42, R * 2.0, R * 1.1))
			else:
				bake().put(ci, "c_chapeu", PIECE_RECT, _hat)
		elif sp == S_MELANCIA:
			var ms: = SPR.tex("combo", "s_melancia")
			if ms != null:
				var mb: = 1.0 + 0.08 * sin(tt * 6.0)
				SPR.draw_fit(ci, ms, Rect2(Vector2(R * 0.58, R * 0.55) - Vector2(R, R) * 0.62 * mb, Vector2(R, R) * 1.24 * mb))
			else:
				ART.draw_melancia_badge(ci, Vector2(R * 0.55, R * 0.5), R * 0.5, tt)
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)



func _piece_shadow(ci: CanvasItem) -> void :
	_ell(ci, Vector2(0, R * 0.92), R * 0.8, R * 0.2, Color(0, 0, 0, 0.18))


func _galinha(ci: CanvasItem) -> void :
	var bob: = sin(tt * 5.0) * 1.5
	_ell(ci, Vector2(0, R * 0.95), R * 0.8, R * 0.18, Color(0, 0, 0, 0.2))
	var gsp: = SPR.tex("combo", "s_galinha")
	if gsp != null:
		SPR.draw_fit(ci, gsp, Rect2(-R * 1.1, -R * 1.15 + bob, R * 2.2, R * 2.2))
		# faísca do pavio piscando por cima
		var fl: = 1.0 + 0.3 * sin(tt * 20.0)
		ci.draw_circle(Vector2(R * 0.5, -R * 0.98 + bob), 4.0 * fl, Color(1.0, 0.85, 0.3, 0.7))
		return
	ci.draw_circle(Vector2(0, R * 0.98 - 2), 1.0, INK)

	for sx: float in [-0.3, 0.3]:
		ci.draw_line(Vector2(R * sx, R * 0.7), Vector2(R * sx, R * 0.98), Color(1.0, 0.6, 0.1), 3.0, true)
		ci.draw_line(Vector2(R * sx, R * 0.98), Vector2(R * (sx + 0.15), R * 1.0), Color(1.0, 0.6, 0.1), 3.0, true)

	ci.draw_circle(Vector2(0, R * 0.1 + bob), R * 0.82 + 2.5, INK)
	ci.draw_circle(Vector2(0, R * 0.1 + bob), R * 0.82, Color(0.98, 0.97, 0.92))

	ci.draw_arc(Vector2(0, R * 0.1 + bob), R * 0.6, 0.3, PI - 0.3, 10, Color(0.25, 0.25, 0.3), 5.0, true)

	_ell(ci, Vector2( - R * 0.45, R * 0.25 + bob), R * 0.32, R * 0.22, Color(0.92, 0.9, 0.84), -0.4)
	ci.draw_arc(Vector2( - R * 0.45, R * 0.25 + bob), R * 0.28, 0.2, 2.6, 8, INK, 2.0, true)

	for k in 3:
		ci.draw_circle(Vector2( - R * 0.18 + k * R * 0.18, - R * 0.68 + bob), R * 0.15 + 1.5, INK)
	for k in 3:
		ci.draw_circle(Vector2( - R * 0.18 + k * R * 0.18, - R * 0.68 + bob), R * 0.15, Color(0.92, 0.2, 0.18))

	var beak: = PackedVector2Array([Vector2(R * 0.5, - R * 0.1 + bob), Vector2(R * 0.95, R * 0.02 + bob), Vector2(R * 0.5, R * 0.16 + bob)])
	ci.draw_colored_polygon(beak, Color(1.0, 0.65, 0.1))
	var b2: = beak.duplicate()
	b2.append(beak[0])
	ci.draw_polyline(b2, INK, 2.0, true)
	_ell(ci, Vector2(R * 0.55, R * 0.28 + bob), R * 0.09, R * 0.15, Color(0.92, 0.2, 0.18))
	_eye(ci, Vector2(R * 0.12, - R * 0.25 + bob), R * 0.22, 1.3)
	_eye(ci, Vector2(R * 0.42, - R * 0.3 + bob), R * 0.18, 4.1)

	var top: = Vector2(R * 0.18, - R * 0.82 + bob)
	ci.draw_polyline(PackedVector2Array([top, top + Vector2(R * 0.15, - R * 0.2), top + Vector2(R * 0.05, - R * 0.38)]), Color(0.4, 0.3, 0.2), 3.0, true)
	var sp: = top + Vector2(R * 0.05, - R * 0.42)
	var fl: = 1.0 + 0.3 * sin(tt * 20.0)
	ci.draw_circle(sp, 5.5 * fl, Color(1.0, 0.55, 0.1, 0.8))
	ci.draw_circle(sp, 3.0 * fl, Color(1.0, 0.95, 0.5))



func _boss_art(ci: CanvasItem, kind: String, c: Vector2, sc: float, hurt: bool) -> void :
	ci.draw_set_transform(c, 0.0, Vector2(sc, sc))
	var bob: = sin(tt * 3.0) * 3.0
	_ell(ci, Vector2(0, 78), 70.0, 12.0, Color(0, 0, 0, 0.2))
	var bs: = SPR.tex("combo", "b_" + kind)
	if bs != null:
		# chefe IA: pé no chão, respira (bob vira squash) e fica vermelho ao apanhar
		var hh: = 172.0 + bob
		SPR.draw(ci, bs, Vector2(0, 82), hh, 1.0, Color(1.0, 0.5, 0.5) if hurt else Color.WHITE)
		ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		return
	match kind:
		"rato_rei", "formiga_rainha", "bode":
			ART.draw_boss(ci, kind, bob, hurt, tt)
		"corvo_rei":
			var plum: = Color(0.2, 0.19, 0.3) if not hurt else Color(0.6, 0.3, 0.35)

			ci.draw_colored_polygon(PackedVector2Array([Vector2(-58, -10 + bob), Vector2(58, -10 + bob), Vector2(74, 72), Vector2(-74, 72)]), INK)
			ci.draw_colored_polygon(PackedVector2Array([Vector2(-54, -6 + bob), Vector2(54, -6 + bob), Vector2(68, 68), Vector2(-68, 68)]), Color(0.75, 0.12, 0.2))
			for k in 7:
				ci.draw_circle(Vector2(-60 + k * 20, 66), 5.0, Color.WHITE)
				ci.draw_circle(Vector2(-60 + k * 20, 66), 2.0, INK)
			_ell(ci, Vector2(0, 14 + bob), 50.0 + 3, 54.0 + 3, INK)
			_ell(ci, Vector2(0, 14 + bob), 50.0, 54.0, plum)
			_ell(ci, Vector2(-34, 30 + bob), 20.0, 30.0, plum.lightened(0.15), 0.3)
			var beak: = PackedVector2Array([Vector2(8, 4 + bob), Vector2(62, 16 + bob), Vector2(8, 30 + bob)])
			ci.draw_colored_polygon(beak, Color(1.0, 0.62, 0.12))
			var b2: = beak.duplicate()
			b2.append(beak[0])
			ci.draw_polyline(b2, INK, 3.0, true)
			_eye(ci, Vector2(-18, -14 + bob), 13.0, 0.0)
			_eye(ci, Vector2(16, -16 + bob), 15.0, 2.0)
			ci.draw_line(Vector2(-32, -32 + bob), Vector2(-6, -26 + bob), INK, 5.0, true)
			ci.draw_line(Vector2(30, -34 + bob), Vector2(4, -28 + bob), INK, 5.0, true)
			_crown(ci, Vector2(0, -50 + bob), 1.0)
		"porco":
			var pink: = Color(0.98, 0.66, 0.72) if not hurt else Color(0.95, 0.4, 0.4)
			_ell(ci, Vector2(0, 26 + bob), 66.0 + 3, 50.0 + 3, INK)
			_ell(ci, Vector2(0, 26 + bob), 66.0, 50.0, pink)

			ci.draw_colored_polygon(PackedVector2Array([Vector2(-30, 28 + bob), Vector2(30, 28 + bob), Vector2(0, 66 + bob)]), Color.WHITE)
			ci.draw_polyline(PackedVector2Array([Vector2(-30, 28 + bob), Vector2(30, 28 + bob), Vector2(0, 66 + bob), Vector2(-30, 28 + bob)]), INK, 2.5, true)
			for k in 3:
				ci.draw_circle(Vector2(-12 + k * 12, 38 + bob), 3.0, Color(0.9, 0.25, 0.25))

			ci.draw_circle(Vector2(0, -16 + bob), 44.0 + 3, INK)
			ci.draw_circle(Vector2(0, -16 + bob), 44.0, pink)
			for sx: float in [-1.0, 1.0]:
				var ear: = PackedVector2Array([Vector2(28 * sx, -50 + bob), Vector2(50 * sx, -66 + bob), Vector2(44 * sx, -36 + bob)])
				ci.draw_colored_polygon(ear, pink.darkened(0.1))
				var e2: = ear.duplicate()
				e2.append(ear[0])
				ci.draw_polyline(e2, INK, 2.5, true)
			_ell(ci, Vector2(0, -2 + bob), 22.0 + 3, 15.0 + 3, INK)
			_ell(ci, Vector2(0, -2 + bob), 22.0, 15.0, pink.darkened(0.15))
			ci.draw_circle(Vector2(-8, -2 + bob), 4.0, INK)
			ci.draw_circle(Vector2(8, -2 + bob), 4.0, INK)
			_eye(ci, Vector2(-17, -30 + bob), 11.0, 0.5)
			_eye(ci, Vector2(17, -30 + bob), 11.0, 2.5)
			ci.draw_arc(Vector2(0, 14 + bob), 14.0, 0.2, PI - 0.2, 10, INK, 3.0, true)

			ci.draw_line(Vector2(62, 60), Vector2(62, -20), Color(0.7, 0.7, 0.75), 5.0, true)
			for k in 3:
				ci.draw_line(Vector2(54 + k * 8, -20), Vector2(54 + k * 8, -40), Color(0.7, 0.7, 0.75), 3.0, true)
		_:
			var orange: = Color(0.95, 0.52, 0.16) if not hurt else Color(0.9, 0.3, 0.25)

			_ell(ci, Vector2(54, 40 + bob), 30.0 + 3, 16.0 + 3, INK, -0.6)
			_ell(ci, Vector2(54, 40 + bob), 30.0, 16.0, orange, -0.6)
			_ell(ci, Vector2(74, 26 + bob), 10.0, 8.0, Color.WHITE, -0.6)
			_ell(ci, Vector2(0, 34 + bob), 42.0 + 3, 40.0 + 3, INK)
			_ell(ci, Vector2(0, 34 + bob), 42.0, 40.0, orange)
			_ell(ci, Vector2(0, 44 + bob), 24.0, 26.0, Color(1, 0.95, 0.88))

			ci.draw_circle(Vector2(-50, 40 + bob), 24.0 + 3, INK)
			ci.draw_circle(Vector2(-50, 40 + bob), 24.0, Color(0.82, 0.72, 0.5))
			_txt(ci, Vector2(-50, 50 + bob), "$", 26, Color(0.5, 0.35, 0.15), 1, 48)

			var head: = PackedVector2Array([Vector2(-44, -40 + bob), Vector2(44, -40 + bob), Vector2(0, 22 + bob)])
			for sx: float in [-1.0, 1.0]:
				var ear: = PackedVector2Array([Vector2(16 * sx, -40 + bob), Vector2(44 * sx, -40 + bob), Vector2(36 * sx, -76 + bob)])
				ci.draw_colored_polygon(ear, INK)
				ci.draw_colored_polygon(PackedVector2Array([Vector2(20 * sx, -42 + bob), Vector2(40 * sx, -42 + bob), Vector2(35 * sx, -68 + bob)]), orange)
			_ell(ci, Vector2(0, -26 + bob), 47.0, 30.0, INK)
			_ell(ci, Vector2(0, -26 + bob), 44.0, 27.0, orange)
			ci.draw_colored_polygon(head, orange)
			ci.draw_polyline(PackedVector2Array([head[1], head[2], head[0]]), INK, 3.0, true)
			ci.draw_colored_polygon(PackedVector2Array([Vector2(-22, -6 + bob), Vector2(22, -6 + bob), Vector2(0, 22 + bob)]), Color(1, 0.95, 0.88))
			ci.draw_circle(Vector2(0, 20 + bob), 6.0, INK)

			ci.draw_rect(Rect2(-40, -36 + bob, 80, 18), Color(0.15, 0.12, 0.15))
			_eye(ci, Vector2(-17, -27 + bob), 9.0, 1.0)
			_eye(ci, Vector2(17, -27 + bob), 9.0, 3.0)
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _crop(ci: CanvasItem, k: int) -> void :
	var col: Color = COLS[k]
	var hi: = Color(1, 1, 1, 0.7)
	match k:
		0:
			ci.draw_circle(Vector2(0, 3), R + 2.5, INK)
			ci.draw_circle(Vector2(0, 3), R, col.darkened(0.22))
			ci.draw_circle(Vector2(-2, 1), R * 0.84, col)
			_ell(ci, Vector2( - R * 0.4, - R * 0.2), R * 0.22, R * 0.13, hi, -0.6)
			for a in 5:
				var ang: = - PI / 2 + a * TAU / 5.0
				_ell(ci, Vector2(0, - R * 0.68) + Vector2(cos(ang), sin(ang) * 0.5) * R * 0.28, R * 0.22, R * 0.09, Color(0.2, 0.55, 0.15), ang)
			ci.draw_line(Vector2(0, - R * 0.7), Vector2(2, - R * 1.02), Color(0.25, 0.45, 0.12), 3.5, true)
		1:
			var pts: = PackedVector2Array()
			for j in 13:
				var a: = PI + PI * j / 12.0
				pts.append(Vector2(cos(a) * R * 0.6, - R * 0.38 + sin(a) * R * 0.32))
			pts.append(Vector2(R * 0.12, R * 0.98))
			pts.append(Vector2( - R * 0.12, R * 0.98))
			for a in [-0.45, 0.0, 0.45]:
				_ell(ci, Vector2(sin(a) * R * 0.3, - R * 0.82), R * 0.13, R * 0.34, INK, a)
				_ell(ci, Vector2(sin(a) * R * 0.3, - R * 0.82), R * 0.09, R * 0.3, Color(0.3, 0.72, 0.2), a)
			ci.draw_colored_polygon(pts, col)
			var closed: = pts.duplicate()
			closed.append(pts[0])
			ci.draw_polyline(closed, INK, 3.0, true)
			for j in 3:
				var y: = - R * 0.1 + j * R * 0.3
				var w: = R * (0.42 - j * 0.11)
				ci.draw_line(Vector2( - w, y), Vector2( - w * 0.2, y + 3), col.darkened(0.3), 2.0, true)
				ci.draw_line(Vector2(w * 0.3, y + 8), Vector2(w, y + 6), col.darkened(0.3), 2.0, true)
			_ell(ci, Vector2( - R * 0.3, - R * 0.4), R * 0.16, R * 0.08, hi, -0.3)
		2:
			ci.draw_circle(Vector2(0, 2), R + 2.5, INK)
			ci.draw_circle(Vector2(0, 2), R, col.darkened(0.25))
			ci.draw_circle(Vector2(0, 0), R * 0.8, col)
			ci.draw_circle(Vector2(0, -1), R * 0.45, col.lightened(0.3))
			for a in [0.0, 2.1, 4.2]:
				ci.draw_arc(Vector2(cos(a), sin(a)) * R * 0.25, R * 0.62, a + 0.7, a + 2.4, 10, col.darkened(0.35), 2.0, true)
			ci.draw_line(Vector2(0, -1), Vector2(0, R * 0.8), col.darkened(0.3), 2.0, true)
			_ell(ci, Vector2( - R * 0.42, - R * 0.42), R * 0.18, R * 0.1, hi, -0.7)
		3:
			for sgn in [-1.0, 1.0]:
				var leaf: = PackedVector2Array([Vector2(0, R * 0.95), Vector2(sgn * R * 0.72, R * 0.2), Vector2(sgn * R * 0.62, - R * 0.45), Vector2(sgn * R * 0.32, R * 0.4)])
				ci.draw_colored_polygon(leaf, Color(0.35, 0.7, 0.2))
				var l2: = leaf.duplicate()
				l2.append(leaf[0])
				ci.draw_polyline(l2, INK, 2.5, true)
			_ell(ci, Vector2(0, - R * 0.08), R * 0.5 + 2.5, R * 0.88 + 2.5, INK)
			_ell(ci, Vector2(0, - R * 0.08), R * 0.5, R * 0.88, col)
			for ry in 5:
				for rx in 3:
					var q: = Vector2((rx - 1) * R * 0.27, - R * 0.65 + ry * R * 0.3)
					if q.x * q.x / (R * R * 0.18) + pow(q.y + R * 0.08, 2) / (R * R * 0.6) < 1.0:
						ci.draw_circle(q, R * 0.1, col.darkened(0.18))
			_ell(ci, Vector2( - R * 0.22, - R * 0.45), R * 0.09, R * 0.2, hi)
			var husk: = PackedVector2Array([Vector2(0, R * 1.0), Vector2( - R * 0.42, R * 0.35), Vector2( - R * 0.1, R * 0.5)])
			ci.draw_colored_polygon(husk, Color(0.4, 0.78, 0.25))
			husk = PackedVector2Array([Vector2(0, R * 1.0), Vector2(R * 0.42, R * 0.35), Vector2(R * 0.1, R * 0.5)])
			ci.draw_colored_polygon(husk, Color(0.4, 0.78, 0.25))
		4:
			var g: = [Vector2(-0.44, -0.3), Vector2(0, -0.34), Vector2(0.44, -0.3), Vector2(-0.22, 0.1), Vector2(0.22, 0.1), Vector2(0, 0.5)]
			ci.draw_line(Vector2(0, - R * 0.55), Vector2(R * 0.1, - R * 0.98), Color(0.45, 0.28, 0.12), 3.5, true)
			_ell(ci, Vector2(R * 0.38, - R * 0.82), R * 0.3 + 2, R * 0.15 + 2, INK, -0.3)
			_ell(ci, Vector2(R * 0.38, - R * 0.82), R * 0.3, R * 0.15, Color(0.35, 0.72, 0.22), -0.3)
			for q: Vector2 in g:
				ci.draw_circle(q * R, R * 0.33 + 2.5, INK)
			for q: Vector2 in g:
				ci.draw_circle(q * R, R * 0.33, col.darkened(0.15))
				ci.draw_circle(q * R + Vector2(-1.5, -1.5), R * 0.25, col)
				ci.draw_circle(q * R + Vector2( - R * 0.12, - R * 0.12), R * 0.07, hi)
		5:
			for q: Vector3 in [Vector3(-0.38, 0.1, 0.48), Vector3(0.38, 0.1, 0.48), Vector3(0, 0.08, 0.5)]:
				_ell(ci, Vector2(q.x, q.y) * R, q.z * R + 2.5, R * 0.78 + 2.5, INK)
			_ell(ci, Vector2(-0.38, 0.1) * R, R * 0.48, R * 0.78, col.darkened(0.15))
			_ell(ci, Vector2(0.38, 0.1) * R, R * 0.48, R * 0.78, col.darkened(0.15))
			_ell(ci, Vector2(0, 0.08) * R, R * 0.5, R * 0.8, col)
			ci.draw_arc(Vector2( - R * 0.15, R * 0.08), R * 0.7, -0.9, 0.9, 10, col.darkened(0.35), 2.0, true)
			ci.draw_arc(Vector2(R * 0.15, R * 0.08), R * 0.7, PI - 0.9, PI + 0.9, 10, col.darkened(0.35), 2.0, true)
			ci.draw_rect(Rect2( - R * 0.1, - R * 0.95, R * 0.2, R * 0.3), Color(0.45, 0.3, 0.12))
			ci.draw_rect(Rect2( - R * 0.1, - R * 0.95, R * 0.2, R * 0.3), INK, false, 2.0)
			_ell(ci, Vector2(R * 0.3, - R * 0.8), R * 0.22, R * 0.1, Color(0.35, 0.7, 0.2), 0.4)
			_ell(ci, Vector2( - R * 0.15, - R * 0.35), R * 0.1, R * 0.2, hi, 0.2)


func _regador(ci: CanvasItem, row: bool) -> void :
	var pulse: = 2.0 * sin(tt * 6.0)
	var ax: = Vector2(1, 0) if row else Vector2(0, 1)
	var nx: = Vector2(ax.y, ax.x)
	for sgn in [-1.0, 1.0]:
		var tip: Vector2 = ax * sgn * (R * 1.0 + pulse)
		var base: Vector2 = ax * sgn * R * 0.55
		var tri: = PackedVector2Array([tip, base + nx * R * 0.28, base - nx * R * 0.28])
		ci.draw_colored_polygon(tri, Color.WHITE)
		var t2: = tri.duplicate()
		t2.append(tri[0])
		ci.draw_polyline(t2, INK, 2.5, true)
	ci.draw_line( - ax * R * 0.55, ax * R * 0.55, Color(1, 1, 1, 0.9), 5.0, true)

	var c: = Vector2(R * 0.6, R * 0.6)
	var sp: = SPR.tex("combo", "s_regador")
	if sp != null:
		SPR.draw_fit(ci, sp, Rect2(c - Vector2(R, R) * 0.55, Vector2(R, R) * 1.1))
		return
	ci.draw_circle(c, R * 0.42, INK)
	ci.draw_circle(c, R * 0.36, Color(0.25, 0.58, 0.95))
	ci.draw_rect(Rect2(c + Vector2( - R * 0.2, - R * 0.1), Vector2(R * 0.3, R * 0.25)), Color.WHITE)
	ci.draw_line(c + Vector2(R * 0.1, 0), c + Vector2(R * 0.28, - R * 0.18), Color.WHITE, 2.5, true)
	ci.draw_arc(c + Vector2( - R * 0.05, - R * 0.1), R * 0.12, PI, TAU, 6, Color.WHITE, 2.0, true)


func _hat(ci: CanvasItem) -> void :
	var straw: = Color(0.97, 0.8, 0.38)
	var crown: = PackedVector2Array([Vector2( - R * 0.38, - R * 0.55), Vector2(R * 0.38, - R * 0.55), Vector2(R * 0.26, - R * 1.02), Vector2( - R * 0.26, - R * 1.02)])
	_ell(ci, Vector2(0, - R * 0.52), R * 0.82 + 2.5, R * 0.2 + 2.5, INK, -0.08)
	_ell(ci, Vector2(0, - R * 0.52), R * 0.82, R * 0.2, straw, -0.08)
	ci.draw_colored_polygon(crown, straw)
	var c2: = crown.duplicate()
	c2.append(crown[0])
	ci.draw_polyline(c2, INK, 2.5, true)
	ci.draw_rect(Rect2( - R * 0.36, - R * 0.7, R * 0.72, R * 0.13), Color(0.85, 0.2, 0.18))
	for j in 3:
		ci.draw_line(Vector2( - R * 0.75 + j * R * 0.05, - R * 0.45 + j * 3), Vector2( - R * 0.95, - R * 0.3 + j * 5), Color(0.85, 0.65, 0.25), 2.0, true)


func _tractor(ci: CanvasItem) -> void :
	for k in 6:
		var a: = tt * 2.0 + k * TAU / 6.0
		ci.draw_arc(Vector2.ZERO, R * 1.15, a, a + TAU / 6.0, 6, COLS[k], 4.0, true)
	var sp: = SPR.tex("combo", "s_trator")
	if sp != null:
		SPR.draw_fit(ci, sp, Rect2(-R * 1.02, -R * 1.02 + sin(tt * 9.0) * 1.0, R * 2.04, R * 2.04))
		return
	var red: = Color(0.88, 0.2, 0.16)
	ci.draw_rect(Rect2( - R * 0.78, - R * 0.22, R * 1.5, R * 0.55), INK)
	ci.draw_rect(Rect2( - R * 0.72, - R * 0.17, R * 1.38, R * 0.45), red)
	ci.draw_rect(Rect2( - R * 0.62, - R * 0.82, R * 0.6, R * 0.66), INK)
	ci.draw_rect(Rect2( - R * 0.56, - R * 0.76, R * 0.48, R * 0.6), red.lightened(0.1))
	ci.draw_rect(Rect2( - R * 0.48, - R * 0.68, R * 0.32, R * 0.3), Color(0.7, 0.9, 1.0))
	ci.draw_rect(Rect2(R * 0.3, - R * 0.62, R * 0.12, R * 0.42), Color(0.4, 0.4, 0.45))
	ci.draw_circle(Vector2(R * 0.42, - R * 0.82), R * 0.12, Color(0.92, 0.92, 0.92, 0.8))
	ci.draw_circle(Vector2( - R * 0.4, R * 0.42), R * 0.48, INK)
	ci.draw_circle(Vector2( - R * 0.4, R * 0.42), R * 0.4, Color(0.2, 0.2, 0.22))
	ci.draw_circle(Vector2( - R * 0.4, R * 0.42), R * 0.17, Ui.GOLD)
	ci.draw_circle(Vector2(R * 0.5, R * 0.55), R * 0.3, INK)
	ci.draw_circle(Vector2(R * 0.5, R * 0.55), R * 0.23, Color(0.2, 0.2, 0.22))
	ci.draw_circle(Vector2(R * 0.5, R * 0.55), R * 0.1, Ui.GOLD)
	_ell(ci, Vector2(R * 0.1, - R * 0.1), R * 0.25, R * 0.06, Color(1, 1, 1, 0.5))


func _eye(ci: CanvasItem, c: Vector2, rad: float, seed_: float) -> void :
	ci.draw_circle(c, rad + 2.0, INK)
	ci.draw_circle(c, rad, Color.WHITE)
	var wob: = Vector2(sin(tt * 2.6 + seed_), cos(tt * 2.1 + seed_ * 1.7)) * rad * 0.35
	ci.draw_circle(c + wob, rad * 0.48, INK)
	ci.draw_circle(c + wob + Vector2( - rad * 0.15, - rad * 0.18), rad * 0.14, Color.WHITE)


func _pest(ci: CanvasItem, o: int, hp: int) -> void :
	var pn: String = PEST[o] if o < PEST.size() else ""
	if o == O_CAIXOTE and hp < 2:
		pn = "caixote2"
	var sp: = SPR.tex("combo", "p_" + pn)
	if sp != null:
		if o == O_CAIXOTE:
			SPR.draw_fit(ci, sp, Rect2(-R * 1.12, -R * 1.12, R * 2.24, R * 2.24))
			return
		_ell(ci, Vector2(0, R * 0.95), R * 0.75, R * 0.18, Color(0, 0, 0, 0.2))
		var bob: = sin(tt * (5.0 if o == O_LAGARTA else 3.0) + o) * 1.5
		var sq: = 1.0 + (0.05 * sin(tt * 5.0) if o in [O_LAGARTA, O_LESMA] else 0.0)
		SPR.draw_fit(ci, sp, Rect2(-R * 1.12 * sq, -R * 1.12 + bob, R * 2.24 * sq, R * 2.24))
		if o == O_TOUPEIRA and hp < 2:
			# curativo: a toupeira já levou uma batida
			ci.draw_rect(Rect2(-R * 0.5, -R * 0.2, R * 0.46, R * 0.16), Color.WHITE)
			ci.draw_rect(Rect2(-R * 0.5, -R * 0.2, R * 0.46, R * 0.16), INK, false, 1.5)
		return
	match o:
		O_LESMA, O_TOUPEIRA, O_FORMIGA:
			ART.draw_pest(ci, PEST[o], hp, R, tt)
		O_CORVO:
			var bob: = sin(tt * 3.0) * 1.5
			var plum: = Color(0.18, 0.18, 0.26)
			_ell(ci, Vector2(0, R * 0.95), R * 0.75, R * 0.18, Color(0, 0, 0, 0.2))
			for j in 3:
				var bx: = (j - 1) * R * 0.22
				ci.draw_colored_polygon(PackedVector2Array([Vector2(bx - 5, - R * 0.6 + bob), Vector2(bx + 5, - R * 0.6 + bob), Vector2(bx + (j - 1) * 4, - R * 1.0 + bob)]), plum)
			_ell(ci, Vector2(0, R * 0.08 + bob), R * 0.82 + 2.5, R * 0.75 + 2.5, INK)
			_ell(ci, Vector2(0, R * 0.08 + bob), R * 0.82, R * 0.75, plum)
			_ell(ci, Vector2( - R * 0.42, R * 0.32 + bob), R * 0.36, R * 0.22, plum.lightened(0.15), 0.5)
			ci.draw_line(Vector2( - R * 0.2, R * 0.8), Vector2( - R * 0.25, R * 1.0), Color(1.0, 0.6, 0.1), 3.0, true)
			ci.draw_line(Vector2(R * 0.2, R * 0.8), Vector2(R * 0.25, R * 1.0), Color(1.0, 0.6, 0.1), 3.0, true)
			var beak: = PackedVector2Array([Vector2(R * 0.05, R * 0.02 + bob), Vector2(R * 0.72, R * 0.2 + bob), Vector2(R * 0.08, R * 0.35 + bob)])
			ci.draw_colored_polygon(beak, Color(1.0, 0.62, 0.12))
			var b2: = beak.duplicate()
			b2.append(beak[0])
			ci.draw_polyline(b2, INK, 2.0, true)
			_eye(ci, Vector2( - R * 0.3, - R * 0.25 + bob), R * 0.27, 0.0)
			_eye(ci, Vector2(R * 0.22, - R * 0.3 + bob), R * 0.3, 2.0)
		O_LAGARTA:
			var g: = PEST_COL[O_LAGARTA]
			var segs: = [Vector3(-0.62, 0.42, 0.27), Vector3(-0.32, 0.3, 0.31), Vector3(0.0, 0.3, 0.33)]
			for q: Vector3 in segs:
				var wy: = sin(tt * 5.0 + q.x * 6.0) * 2.0
				ci.draw_circle(Vector2(q.x, q.y) * R + Vector2(0, wy), q.z * R + 2.5, INK)
				ci.draw_circle(Vector2(q.x, q.y) * R + Vector2(0, wy), q.z * R, g)
				ci.draw_circle(Vector2(q.x, q.y - 0.1) * R + Vector2(0, wy), q.z * R * 0.3, Color(1.0, 0.9, 0.3))
			var hc: = Vector2(R * 0.38, - R * 0.08)
			ci.draw_line(hc + Vector2( - R * 0.1, - R * 0.3), hc + Vector2( - R * 0.25, - R * 0.75), INK, 2.5, true)
			ci.draw_line(hc + Vector2(R * 0.12, - R * 0.3), hc + Vector2(R * 0.3, - R * 0.72), INK, 2.5, true)
			ci.draw_circle(hc + Vector2( - R * 0.25, - R * 0.75), 3.5, Ui.RED)
			ci.draw_circle(hc + Vector2(R * 0.3, - R * 0.72), 3.5, Ui.RED)
			ci.draw_circle(hc, R * 0.46 + 2.5, INK)
			ci.draw_circle(hc, R * 0.46, g.lightened(0.1))
			_eye(ci, hc + Vector2( - R * 0.17, - R * 0.1), R * 0.18, 1.0)
			_eye(ci, hc + Vector2(R * 0.19, - R * 0.12), R * 0.2, 3.0)
			ci.draw_arc(hc + Vector2(0, R * 0.08), R * 0.2, 0.3, PI - 0.3, 8, INK, 2.0, true)
		O_CAIXOTE:
			var rr: = Rect2( - R * 1.05, - R * 1.05, R * 2.1, R * 2.1)
			ci.draw_style_box(sb_crate if hp >= 2 else sb_crate2, rr)
			var dk: = Color(0.5, 0.32, 0.15)
			ci.draw_line(Vector2( - R * 0.9, - R * 0.3), Vector2(R * 0.9, - R * 0.3), dk, 2.0)
			ci.draw_line(Vector2( - R * 0.9, R * 0.35), Vector2(R * 0.9, R * 0.35), dk, 2.0)
			ci.draw_line(Vector2( - R * 0.75, R * 0.75), Vector2(R * 0.75, - R * 0.75), dk, 7.0, true)
			ci.draw_line(Vector2( - R * 0.75, R * 0.75), Vector2(R * 0.75, - R * 0.75), Color(0.88, 0.66, 0.38), 3.0, true)
			for q: Vector2 in [Vector2(-0.78, -0.78), Vector2(0.78, -0.78), Vector2(-0.78, 0.78), Vector2(0.78, 0.78)]:
				ci.draw_circle(q * R, 2.5, Color(0.35, 0.35, 0.4))
			if hp < 2:
				ci.draw_polyline(PackedVector2Array([Vector2( - R * 0.1, - R * 0.95), Vector2(R * 0.05, - R * 0.5), Vector2( - R * 0.15, - R * 0.15), Vector2(R * 0.12, R * 0.2), Vector2( - R * 0.02, R * 0.55)]), INK, 2.5, true)
