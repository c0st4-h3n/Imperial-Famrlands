extends "res://scripts/minigames/base.gd"

# ============================================================================
# EXPEDIÇÃO (Fase 6): masmorra roguelike de bichos.
# ============================================================================
# Partida sorteada pela semente (RUN_MODE): masmorra (Brejo, Mina, Torre do
# Corvo e, no nível 20 do jogador, o Castelo das Nuvens), clima, mapa de 2
# andares com portas para escolher (luta, elite, evento, tesouro, fogueira),
# chefe intermediário no fim do 1º andar e chefe final no fim do 2º.
# O herói (ROSTER, 7 classes) lidera; até 2 bichos da fazenda vão junto.
# Regras em expedicao_sim.gd, dados em expedicao_dados.gd, desenho em
# expedicao_arte.gd (cenário, bichos, ícones), expedicao_herois.gd (heróis)
# e expedicao_loja.gd (equipamentos da loja).
# ============================================================================

const DADOS = preload("res://scripts/minigames/expedicao_dados.gd")
const SIM = preload("res://scripts/minigames/expedicao_sim.gd")
const ART = preload("res://scripts/minigames/expedicao_arte.gd")
const HEROIS = preload("res://scripts/minigames/expedicao_herois.gd")
const LOJA = preload("res://scripts/minigames/expedicao_loja.gd")
const P = preload("res://scripts/minigames/prog.gd")

const RUN_MODE: = true

const INFO: = {"name": "Expedição", "genre": "masmorra roguelike", "level": 2, "island": "",
	"desc": "Escolha as portas, junte relíquias e derrube os chefes da masmorra. Cada partida é um mapa novo.",
	"cost": {"energia": 1}, "hint": "moedas, ovos, leite, relíquias e, do Jacaré Barão, uma Chave de Ponte"}

const MAX_COMP: = 2
const DELAY: = 0.42

# Sem fases: um "mundo" só, para a moldura.
const WORLDS: = [
	{"name": "Expedição", "from": 1, "to": 1, "stars_needed": 0, "bg": Color(0.24, 0.42, 0.34), "accent": Color(0.55, 0.85, 0.4)},
]
const SHOP: = [
	{"id": "cantil", "name": "Cantil de Leite", "kind": "perm", "price": 10,
		"desc": "Relíquia de partida: fogueira e descanso curam o dobro. Conjunto Leiteria."},
	{"id": "lanterna", "name": "Lanterna de Vagalume", "kind": "perm", "price": 8,
		"desc": "Relíquia de partida: +25% de ouro. Conjunto Explorador."},
	{"id": "mochila", "name": "Mochila de Explorador", "kind": "mecanica", "price": 15,
		"desc": "+1 espaço de relíquia: comece cada expedição com 2 relíquias."},
	{"id": "cinto", "name": "Cinto de Relíquias", "kind": "mecanica", "price": 30,
		"desc": "+1 espaço de relíquia (com a Mochila, 3 por expedição)."},
	{"id": "racao", "name": "Ração Reforçada", "kind": "boost", "price": 3, "n": 2,
		"desc": "Ligue antes de partir: +25% de vida máxima para a equipe numa expedição."},
	{"id": "dado", "name": "Dado de Osso", "kind": "boost", "price": 2, "n": 2,
		"desc": "Sorteia de novo as bênçãos oferecidas depois de uma luta."},
]

# ---------------------------------------------------------------- Fase 6: heróis
const ROSTER: = [
	{"id": "galinha_paladina", "name": "Galinha Paladina", "rarity": "comum", "lock": {},
		"base": {"hp": 72.0, "dano": 7.0, "armor": 0.1, "sorte": 5.0}, "growth": {"hp": 8.0, "dano": 0.9, "armor": 0.01},
		"powers": {5: {"id": "ovo_bento", "name": "Ovo Bento", "desc": "Toda luta começa com um escudo de 15% da vida dela para a equipe."},
			10: {"id": "juizo_galinha", "name": "Juízo da Galinha", "desc": "A cada 4 rodadas, luz sagrada acerta todos os bichos."}},
		"desc": "Tanque com fé: atrai os golpes, se cura toda rodada e bica o bicho mais fraco."},
	{"id": "vaca_guardia", "name": "Vaca Guardiã", "rarity": "comum", "lock": {"lvl": 2},
		"base": {"hp": 100.0, "dano": 6.0, "armor": 0.22, "sorte": 3.0}, "growth": {"hp": 11.0, "dano": 0.7, "armor": 0.01},
		"powers": {5: {"id": "muralha_leite", "name": "Muralha de Leite", "desc": "Enquanto ela está de pé, os outros recebem 20% menos dano."},
			10: {"id": "mugido_atordoante", "name": "Mugido Atordoante", "desc": "A cada 3 rodadas, um MUUU deixa os bichos tontos."}},
		"desc": "Muralha de chifres: puxa quase todos os golpes e mal sente."},
	{"id": "porco_barbaro", "name": "Porco Bárbaro", "rarity": "comum", "lock": {"lvl": 4},
		"base": {"hp": 80.0, "dano": 10.0, "sorte": 6.0}, "growth": {"hp": 7.0, "dano": 1.1},
		"powers": {5: {"id": "furia_suina", "name": "Fúria Suína", "desc": "Com menos de metade da vida, cura 25% do dano que causa."},
			10: {"id": "rodopio_lama", "name": "Rodopio de Lama", "desc": "Cada golpe do machado acerta todos os bichos."}},
		"desc": "Quanto mais apanha, mais forte bate. O machado pega dois bichos de uma vez."},
	{"id": "ovelha_curandeira", "name": "Ovelha Curandeira", "rarity": "raro", "lock": {"lvl": 7},
		"base": {"hp": 70.0, "dano": 6.0, "cura": 11.0, "sorte": 4.0}, "growth": {"hp": 7.0, "dano": 0.6, "cura": 2.0},
		"powers": {5: {"id": "la_revigorante", "name": "Lã Revigorante", "desc": "Uma vez por luta, levanta quem caiu com 40% da vida."},
			10: {"id": "nuvem_la", "name": "Nuvem de Lã", "desc": "A cura respinga em todos e o que sobra vira escudo."}},
		"desc": "Cura o mais machucado toda rodada e bate fraquinho com o cajado."},
	{"id": "raposa_ladina", "name": "Raposa Ladina", "rarity": "raro", "lock": {"pimenta": 2},
		"base": {"hp": 58.0, "dano": 9.0, "sorte": 18.0, "dodge": 0.15}, "growth": {"hp": 5.5, "dano": 1.1, "sorte": 1.0, "dodge": 0.01},
		"powers": {5: {"id": "bolso_fundo", "name": "Bolso Fundo", "desc": "+60% de ouro dos bichos e ninguém rouba as relíquias."},
			10: {"id": "golpe_sombras", "name": "Golpe nas Sombras", "desc": "Some com os bichos que ficam com menos de 25% da vida."}},
		"desc": "Desvia, acerta crítico na 1ª rodada, bate duas vezes e caça o ladrão primeiro."},
	{"id": "coruja_maga", "name": "Coruja Maga", "rarity": "epico", "lock": {"boss": "conde"},
		"base": {"hp": 52.0, "dano": 8.0, "sorte": 5.0}, "growth": {"hp": 5.0, "dano": 1.0},
		"powers": {5: {"id": "bola_fogo", "name": "Bola de Fogo", "desc": "A cada 3 rodadas, dano dobrado no bicho mais forte."},
			10: {"id": "tempo_parado", "name": "Tempo Parado", "desc": "Na 1ª rodada de cada luta, os bichos não se mexem."}},
		"desc": "Magia em todos os bichos de uma vez, sem errar e furando armadura. Pouca vida."},
	{"id": "bode_cacador", "name": "Bode Caçador", "rarity": "epico", "lock": {"col": 12},
		"base": {"hp": 66.0, "dano": 9.0, "sorte": 10.0}, "growth": {"hp": 6.5, "dano": 1.15, "sorte": 0.5},
		"powers": {5: {"id": "armadilha_bode", "name": "Armadilha", "desc": "Toda luta começa com uma armadilha: -25% da vida do alvo (chefe -10%)."},
			10: {"id": "chuva_flechas", "name": "Chuva de Flechas", "desc": "A cada 2 rodadas, flechas em todos os bichos."}},
		"desc": "Mira o bicho certo (bomba, ladrão, curandeira, invocador) e bate +50% em elites e chefes."},
]

# ---------------------------------------------------------------- Fase 6: equipamentos
# Armas (uma por classe, rendem muito mais no dono), pergaminhos e mascotes.
const GEAR: = [
	{"id": "arma_espada", "name": "Espada de Pena", "rarity": "comum", "slot": "arma", "lock": {}, "max_level": 5,
		"prices": [5, 10, 18, 30, 45],
		"effects": ["+10% dano, Fé +1%", "+16% dano, Fé +2%", "+22% dano, Fé +3%", "+30% dano, Fé +4%", "+40% dano, Fé +5%"],
		"desc": "Arma da Galinha Paladina: mais dano e mais cura da Fé. Em outro herói: só +4% a +13% de dano."},
	{"id": "arma_sino", "name": "Sino de Guerra", "rarity": "comum", "slot": "arma", "lock": {"lvl": 2}, "max_level": 5,
		"prices": [5, 10, 18, 30, 45],
		"effects": ["+10% dano, +3% couro", "+16% dano, +6% couro", "+22% dano, +9% couro", "+30% dano, +12% couro", "+40% dano, +15% couro"],
		"desc": "Arma da Vaca Guardiã: um sino que bate e protege. Em outro herói: só um pouco de dano."},
	{"id": "arma_machado", "name": "Machado de Sabugo", "rarity": "comum", "slot": "arma", "lock": {"lvl": 4}, "max_level": 5,
		"prices": [5, 10, 18, 30, 45],
		"effects": ["+10% dano, +8% no 2º bicho", "+16% dano, +16% no 2º bicho", "+22% dano, +24% no 2º bicho", "+30% dano, +32% no 2º bicho", "+40% dano, +40% no 2º bicho"],
		"desc": "Arma do Porco Bárbaro: o golpe que pega o segundo bicho fica mais forte."},
	{"id": "arma_cajado", "name": "Cajado de Lã", "rarity": "raro", "slot": "arma", "lock": {"lvl": 7}, "max_level": 5,
		"prices": [6, 12, 20, 32, 48],
		"effects": ["+10% dano, curas +12%", "+16% dano, curas +24%", "+22% dano, curas +36%", "+30% dano, curas +48%", "+40% dano, curas +60%"],
		"desc": "Arma da Ovelha Curandeira: um novelo mágico que cura muito mais."},
	{"id": "arma_adaga", "name": "Adaga de Espinho", "rarity": "raro", "slot": "arma", "lock": {"pimenta": 2}, "max_level": 5,
		"prices": [6, 12, 20, 32, 48],
		"effects": ["+10% dano, +4% crítico", "+16% dano, +8% crítico", "+22% dano, +12% crítico", "+30% dano, +16% crítico", "+40% dano, +20% crítico"],
		"desc": "Arma da Raposa Ladina: espinho de roseira afiadíssimo."},
	{"id": "arma_varinha", "name": "Varinha de Pena", "rarity": "epico", "slot": "arma", "lock": {"boss": "conde"}, "max_level": 5,
		"prices": [8, 15, 24, 38, 55],
		"effects": ["+10% dano, área +8%", "+16% dano, área +16%", "+22% dano, área +24%", "+30% dano, área +32%", "+40% dano, área +40%"],
		"desc": "Arma da Coruja Maga: a pena que solta faíscas em todos os bichos."},
	{"id": "arma_arco", "name": "Arco de Galho", "rarity": "epico", "slot": "arma", "lock": {"col": 12}, "max_level": 5,
		"prices": [8, 15, 24, 38, 55],
		"effects": ["+10% dano, +10% em elites", "+16% dano, +20% em elites", "+22% dano, +30% em elites", "+30% dano, +40% em elites", "+40% dano, +50% em elites"],
		"desc": "Arma do Bode Caçador: flechas de galho que acham o ponto fraco."},
	{"id": "perg_fogo", "name": "Pergaminho de Fogo", "rarity": "comum", "slot": "pergaminho", "lock": {"lvl": 3}, "max_level": 5,
		"prices": [6, 12, 20, 32, 48],
		"effects": ["Queima 8% dos bichos", "Queima 11%", "Queima 14%", "Queima 18%", "Queima 22%"],
		"desc": "Um feitiço que estoura no começo de cada luta, em todos os bichos."},
	{"id": "perg_cura", "name": "Pergaminho de Cura", "rarity": "raro", "slot": "pergaminho", "lock": {"lvl": 5}, "max_level": 5,
		"prices": [8, 15, 24, 38, 55],
		"effects": ["Cura 25% (1x por luta)", "Cura 30%", "Cura 35%", "Cura 42%", "Cura 50%"],
		"desc": "Lê sozinho quando alguém está quase caindo."},
	{"id": "perg_escudo", "name": "Pergaminho de Escudo", "rarity": "raro", "slot": "pergaminho", "lock": {"lvl": 9}, "max_level": 5,
		"prices": [8, 15, 24, 38, 55],
		"effects": ["Escudo de 10", "Escudo de 15", "Escudo de 20", "Escudo de 27", "Escudo de 35"],
		"desc": "Uma bolha de sabão encantada protege a equipe."},
	{"id": "masc_pintinho", "name": "Pintinho Ajudante", "rarity": "comum", "slot": "mascote", "lock": {}, "max_level": 5,
		"prices": [6, 12, 20, 32, 48],
		"effects": ["Bica 3 por rodada", "Bica 5", "Bica 7", "Bica 10", "Bica 13 (cresce)"],
		"desc": "Mascote: corre pela sala bicando o que vê pela frente."},
	{"id": "masc_cachorro", "name": "Cão Farejador", "rarity": "raro", "slot": "mascote", "lock": {"lvl": 11}, "max_level": 5,
		"prices": [10, 18, 30, 45, 65],
		"effects": ["+10% ouro, 6% relíquia", "+17% ouro, 10% relíquia", "+25% ouro, 14% relíquia", "+32% ouro, 19% relíquia", "+40% ouro, 25% relíquia"],
		"desc": "Mascote: fareja ouro e relíquias escondidas nas salas de luta."},
	{"id": "masc_vagalume", "name": "Vagalume Médico", "rarity": "epico", "slot": "mascote", "lock": {"boss": "rei"}, "max_level": 5,
		"prices": [10, 18, 30, 45, 65],
		"effects": ["Cura 2 + 3% por rodada", "Cura 3 + 3%", "Cura 4 + 3%", "Cura 5 + 3%", "Cura 7 + 3%"],
		"desc": "Mascote: uma luzinha que cura quem mais precisa."},
]
const BOSS_NAMES: = {"rei": "Rei Lodão", "jacare": "Jacaré Barão", "golem": "Golem de Carvão", "britadeira": "Toupeira Britadeira",
	"gargula": "Gárgula Fofoqueira", "conde": "Conde Corvão", "rainha_aranha": "Rainha Aranha", "dragao_lama": "Dragão de Lama",
	"lich_corvo": "Lich Corvo"}

const ENEMY_COLOR: = {"lodo": Color(0.48, 0.62, 0.2), "corvo": Color(0.2, 0.2, 0.3), "lagarta": Color(0.55, 0.8, 0.3),
	"sapo_boi": Color(0.35, 0.6, 0.3), "morcego": Color(0.4, 0.3, 0.45), "rato_mina": Color(0.6, 0.55, 0.5),
	"cristal": Color(0.45, 0.8, 0.95), "aranha": Color(0.3, 0.25, 0.3), "fantasma": Color(0.92, 0.92, 0.98),
	"armadura": Color(0.62, 0.66, 0.74), "livro": Color(0.6, 0.25, 0.2), "cogumelo": Color(0.85, 0.25, 0.25),
	"abelha": Color(1.0, 0.8, 0.2), "tatu_bomba": Color(0.65, 0.55, 0.45), "gamba": Color(0.25, 0.22, 0.28),
	"tartaruga": Color(0.4, 0.62, 0.35), "vespa": Color(0.95, 0.65, 0.1), "pavao": Color(0.2, 0.5, 0.75),
	"cabra": Color(0.85, 0.82, 0.75), "nuvem": Color(0.75, 0.78, 0.88), "lesma": Color(0.75, 0.6, 0.85),
	"rei": Color(0.55, 0.35, 0.62), "jacare": Color(0.3, 0.6, 0.3), "golem": Color(0.25, 0.22, 0.22),
	"britadeira": Color(0.55, 0.42, 0.35), "gargula": Color(0.5, 0.52, 0.55), "conde": Color(0.7, 0.1, 0.15),
	"rainha_aranha": Color(0.45, 0.15, 0.45), "dragao_lama": Color(0.5, 0.36, 0.22), "lich_corvo": Color(0.35, 0.8, 0.7)}


static func levels() -> Array:
	return [{"name": "Expedição"}]


static func missions() -> Array:
	return [
		{"id": "exp_inimigos", "text": "Derrote 25 bichos", "stat": "inimigos", "goal": 25, "reward": 4},
		{"id": "exp_reliquias", "text": "Ache 4 relíquias", "stat": "reliquias", "goal": 4, "reward": 4},
		{"id": "exp_chefes", "text": "Derrube 2 chefes", "stat": "chefes", "goal": 2, "reward": 5},
		{"id": "exp_vencer", "text": "Vença 1 expedição", "stat": "vitorias", "goal": 1, "reward": 4},
		{"id": "exp_bombas", "text": "Derrube 2 Tatus-Bomba antes do BUM", "stat": "bombas", "goal": 2, "reward": 4},
		{"id": "exp_salas", "text": "Passe por 20 salas", "stat": "salas", "goal": 20, "reward": 3},
		{"id": "exp_jogar", "text": "Jogue 3 expedições", "stat": "partidas", "goal": 3, "reward": 3},
	]


static func collection() -> Array:
	var out: = []
	for id: String in DADOS.RELIC_ORDER:
		var r: Dictionary = DADOS.RELICS[id]
		out.append({"id": "reliquia_" + id, "name": String(r["name"]), "color": r["color"], "rare": "rara", "shape": "reliquia"})
	for k: String in DADOS.ENEMY_ORDER:
		out.append({"id": "bicho_" + k, "name": String(DADOS.ENEMIES[k]["name"]), "color": ENEMY_COLOR.get(k, Color(0.6, 0.5, 0.5)),
			"rare": "comum", "shape": "bicho"})
	for k: String in DADOS.BOSS_ORDER:
		out.append({"id": "chefe_" + k, "name": String(DADOS.ENEMIES[k]["name"]), "color": ENEMY_COLOR.get(k, Color(0.6, 0.5, 0.5)),
			"rare": "chefe", "shape": "bicho"})
	return out


static func draw_hero(ci: CanvasItem, hero_id: String, level: int, rect: Rect2, t: float) -> void:
	HEROIS.draw(ci, hero_id, level, rect, t)


static func draw_shop_item(ci: CanvasItem, item_id: String, rect: Rect2, t: float) -> bool:
	return LOJA.draw(ci, item_id, rect, t)


static func hero_def(hid: String) -> Dictionary:
	for h: Dictionary in ROSTER:
		if String(h["id"]) == hid:
			return h
	return ROSTER[0]


# ================================================================ estado da tela

var phase: = "prep"
var rn: = {}
var prev: = {}
var hero: = {}
var cands: Array = []
var picked: Array = []
var owned: Array = []
var relic_on: Array = []
var slots: = 1
var racao_on: = false
var team: Array = []
var queue: Array = []
var logs: Array = []
var offers: Array = []
var relic_offers: Array = []
var pending_bless: Array = []
var ev_kind: = ""
var ev_opts: Array = []
var room: = {}
var hover: = -1
var rerolled: = false
var step_t: = 0.0
var phase_t: = 0.0
var speed: = 1.0
var auto: = false
var auto_t: = 0.0
var t: = 0.0
var hint_txt: = ""
var end_info: = {}
var start_relics: Array = []

var d_hp: Array = []
var d_max: Array = []
var d_f: = {}
var d_sh: = 0
var d_gold: = 0
var fx_lunge: = PackedFloat32Array([0, 0, 0, 0, 0, 0, 0, 0])
var fx_hit: = PackedFloat32Array([0, 0, 0, 0, 0, 0, 0, 0])
var floaters: Array = []
var canvas: Control
var bg_layer: Control
var bg_dg: = -1
var art: ART
var go_btn: Button
var speed_btn: Button
var take_btn: Button
var dice_btn: Button
var font: Font
var hits: Array = []
var sb_card: StyleBoxFlat
var sb_card_on: StyleBoxFlat
var sb_card_off: StyleBoxFlat
var sb_log: StyleBoxFlat
var sb_shadow: StyleBoxFlat
var sb_chip: StyleBoxFlat
var sb_chip_on: StyleBoxFlat

const INK: = Color(0.2, 0.1, 0.07)


# ================================================================ montagem

func _hero_info() -> Dictionary:
	var rh: = run_hero()
	var hid: = String(rh.get("id", ""))
	var def: = hero_def(hid)
	hid = String(def["id"])
	var lv: = clampi(int(rh.get("level", 1)), 1, 10)
	var stats: Variant = rh.get("stats", {})
	if not stats is Dictionary or (stats as Dictionary).is_empty() or String(rh.get("id", "")) != hid:
		stats = P.hero_stats(def, lv)
	var pw: Array = []
	var rp: Variant = rh.get("powers", null)
	if rp is Array and String(rh.get("id", "")) == hid:
		pw = (rp as Array).duplicate()
	else:
		for p: Dictionary in P.hero_powers(def, lv):
			if p["on"]:
				pw.append(String(p["id"]))
	return {"id": hid, "name": String(def["name"]), "level": lv, "stats": stats, "powers": pw}


func _gear_dict() -> Dictionary:
	var out: = {}
	var g: Variant = run_ctx().get("gear", [])
	if g is Array:
		for e: Variant in g:
			if e is Dictionary:
				out[String(e.get("id", ""))] = int(e.get("level", 0))
	return out


func _plv() -> int:
	return int(progress().get("meta", {}).get("plv", 1))


func _run_opts(comps: Array) -> Dictionary:
	var r: = run_ctx()
	var seed: = int(r.get("seed", ctx.get("seed", 7)))
	return {"seed": seed, "pim": pimenta(), "minutes": int(r.get("minutes_target", 5)), "plv": _plv(), "hero": hero,
		"gear": _gear_dict(), "companions": comps, "relics": relic_on, "racao": racao_on}


static func relic_slots(prog: Dictionary) -> int:
	var un: Array = prog.get("unlocked", [])
	return 1 + (1 if "mochila" in un else 0) + (1 if "cinto" in un else 0)


static func owned_relics(prog: Dictionary) -> Array:
	var un: Array = prog.get("unlocked", [])
	var found: Array = prog.get("meta", {}).get("relics", [])
	var out: = []
	for id: String in DADOS.RELIC_ORDER:
		if id in un or id in found:
			out.append(id)
	return out


static func auto_relics(own: Array, n: int) -> Array:
	var out: = []
	for id: String in SIM.RELIC_PRIO:
		if out.size() < n and id in own:
			out.append(id)
	return out


func build() -> void:
	font = L.font(800)
	art = ART.new()
	art.font = font
	sb_card = sbox_cached(Ui.PAPER, INK, 20, 4)
	sb_card_on = sbox_cached(Color(1.0, 0.93, 0.62), Color(0.7, 0.42, 0.04), 20, 5)
	sb_card_off = sbox_cached(Color(0.78, 0.74, 0.7), INK, 20, 4)
	sb_log = sbox_cached(Color(1.0, 0.97, 0.88), INK, 16, 3)
	sb_shadow = sbox_cached(Color(0, 0, 0, 0.28), Color(0, 0, 0, 0), 20, 0)
	sb_chip = sbox_cached(Color(1.0, 0.97, 0.88), INK, 14, 3)
	sb_chip_on = sbox_cached(Color(1.0, 0.9, 0.5), Color(0.7, 0.42, 0.04), 14, 4)
	hero = _hero_info()
	var st_animals: Array = st.animals if st != null else []
	var st_items: Dictionary = st.items if st != null else {}
	cands = SIM.candidates(st_animals, st_items).slice(0, 8)
	owned = owned_relics(progress())
	slots = relic_slots(progress())
	var lo: Dictionary = progress().get("meta", {}).get("loadout", {})
	for id: String in lo.get("relics", []):
		if id in owned and relic_on.size() < slots:
			relic_on.append(id)
	if relic_on.is_empty():
		relic_on = auto_relics(owned, slots)
	picked = SIM.auto_companions(cands, String(hero["id"]), MAX_COMP)
	prev = SIM.new_run(_run_opts([]))
	art.world = int(DADOS.DUNGEONS[int(prev["dungeon"])]["scen"])
	bg_layer = add_layer(_paint_bg)
	# sprites IA (fase 7) encolhidos: mipmaps para não serrilhar
	bg_layer.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	resized.connect(bg_layer.queue_redraw)
	canvas = Control.new()
	canvas.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	canvas.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	canvas.mouse_filter = Control.MOUSE_FILTER_STOP
	canvas.draw.connect(_paint)
	canvas.gui_input.connect(_on_tap)
	body.add_child(canvas)
	art.cv = canvas
	go_btn = Ui.button("Partir!", Ui.GREEN, 26)
	go_btn.name = "btn_exp_go"
	go_btn.position = Vector2(1036, 568)
	go_btn.size = Vector2(220, 64)
	go_btn.pressed.connect(start_run)
	body.add_child(go_btn)
	speed_btn = Ui.button("Rápido ×3", Ui.BLUE, 20)
	speed_btn.name = "btn_exp_speed"
	speed_btn.anchor_left = 1.0
	speed_btn.anchor_right = 1.0
	speed_btn.offset_left = -364
	speed_btn.offset_right = -194
	speed_btn.offset_top = 8
	speed_btn.offset_bottom = 66
	speed_btn.pressed.connect(func() -> void:
		speed = 1.0 if speed > 1.0 else 3.0
		speed_btn.text = "Normal" if speed > 1.0 else "Rápido ×3")
	speed_btn.visible = false
	bar.add_child(speed_btn)
	dice_btn = Ui.button("Dado de Osso", Ui.WOOD, 20)
	dice_btn.name = "btn_exp_dice"
	dice_btn.position = Vector2(530, 560)
	dice_btn.size = Vector2(220, 56)
	dice_btn.pressed.connect(reroll)
	dice_btn.visible = false
	body.add_child(dice_btn)
	take_btn = Ui.button("Recolher prêmio", Ui.GREEN, 24)
	take_btn.name = "btn_mg_take"
	take_btn.position = Vector2(510, 470)
	take_btn.size = Vector2(260, 60)
	take_btn.pressed.connect(_collect)
	take_btn.visible = false
	body.add_child(take_btn)
	set_title("Expedição · %s" % DADOS.DUNGEONS[int(prev["dungeon"])]["name"])
	set_process(true)
	if ctx.get("preview", false):
		start_run()


# ================================================================ preparação

func toggle(i: int) -> void:
	if phase != "prep" or i < 0 or i >= cands.size():
		return
	if i in picked:
		picked.erase(i)
	elif picked.size() < MAX_COMP:
		picked.append(i)
	var u: Dictionary = cands[i]
	hint_txt = "%s: %s. %s" % [u["name"], DADOS.ROLE_NAME[u["role"]], DADOS.ROLE_DESC.get(u["role"], "")]
	canvas.queue_redraw()


func toggle_relic(id: String) -> void:
	if phase != "prep" or not id in owned:
		return
	if id in relic_on:
		relic_on.erase(id)
	else:
		if relic_on.size() >= slots:
			relic_on.pop_front()
		relic_on.append(id)
	hint_txt = "%s: %s (conjunto %s)" % [DADOS.RELICS[id]["name"], DADOS.RELICS[id]["desc"], DADOS.SETS[DADOS.RELICS[id]["set"]]["name"]]
	canvas.queue_redraw()


func toggle_racao() -> void:
	if phase != "prep":
		return
	racao_on = not racao_on and item_count("racao") > 0
	hint_txt = "Ração Reforçada: +25% de vida máxima nesta expedição." if racao_on else ""
	canvas.queue_redraw()


func start_run() -> void:
	if phase != "prep":
		return
	var comps: = []
	for i: int in picked:
		comps.append(cands[i])
	racao_on = racao_on and use_item("racao")
	start_relics = relic_on.duplicate()
	rn = SIM.new_run(_run_opts(comps))
	team = rn["team"]
	go_btn.visible = false
	speed_btn.visible = not ctx.get("preview", false)
	_sync_display()
	logs.append({"type": "floor", "text": "%s · clima: %s. %s" % [DADOS.DUNGEONS[int(rn["dungeon"])]["name"],
		DADOS.CLIMAS[rn["clima"]]["name"], DADOS.CLIMAS[rn["clima"]]["desc"]]})
	_to_map()


func _sync_display() -> void:
	d_hp.clear()
	d_max.clear()
	for u: Dictionary in team:
		d_hp.append(u["hp"])
		d_max.append(u["max"])
	d_gold = int(rn.get("gold", 0))


static func foe_snap(foes: Array) -> Dictionary:
	var s: = {"fhp": [], "fmax": [], "fk": [], "fn": [], "fsh": [], "fz": [], "fb": []}
	for e: Dictionary in foes:
		s["fhp"].append(e["hp"])
		s["fmax"].append(e["max"])
		s["fk"].append(e["kind"])
		s["fn"].append(e["name"])
		s["fsh"].append(e["sh"])
		s["fz"].append(int(e["fuse"]) if e["ai"] == "bomb" else -1)
		s["fb"].append(2 if e["boss"] else (1 if e["elite"] else 0))
	return s


# ================================================================ fluxo da partida

func _to_map() -> void:
	if rn["over"]:
		_end_run()
		return
	phase = "map"
	hover = -1
	auto_t = 1.0
	d_f = {}
	room = {}
	ev_kind = ""
	set_title("Expedição · %s · andar %d" % [DADOS.DUNGEONS[int(rn["dungeon"])]["name"], int(rn["act"]) + 1])
	canvas.queue_redraw()


func choose_door(i: int) -> void:
	if phase != "map":
		return
	var row: = SIM.cur_row(rn)
	if i < 0 or i >= row.size():
		return
	room = SIM.enter(rn, i)
	var tp: = String(room["type"])
	phase = "banner"
	phase_t = 1.1
	ev_kind = ""
	queue = []
	match tp:
		"luta", "elite", "chefe":
			var foes: = SIM.room_foes(rn, room)
			d_f = foe_snap(foes)
			d_sh = int(rn["mods"]["shield"])
			queue = SIM.fight(rn, foes, rng)
			var names: = []
			for e: Dictionary in foes:
				names.append(e["name"])
			logs.append({"type": "floor", "text": "— Sala %d: %s! —" % [int(rn["rooms"]), ", ".join(names)]})
		"evento":
			ev_kind = SIM.event_kind(room)
			ev_opts = SIM.event_options(rn, ev_kind, rng)
			logs.append({"type": "floor", "text": "— Sala %d: %s —" % [int(rn["rooms"]), _event_title(ev_kind)]})
		"fogueira":
			ev_kind = "fogueira"
			ev_opts = SIM.camp_options(rn)
			logs.append({"type": "floor", "text": "— Sala %d: uma fogueira quentinha —" % int(rn["rooms"])})
		"tesouro":
			ev_kind = "tesouro"
			relic_offers = SIM.relic_offer(rn, rng, 3)
			logs.append({"type": "floor", "text": "— Sala %d: um baú de tesouro! —" % int(rn["rooms"])})


func _event_title(k: String) -> String:
	return {"mercador": "um mercador no caminho!", "santuario": "um santuário esquecido", "armadilha": "armadilha!",
		"fogueira": "fogueira", "tesouro": "baú do tesouro"}.get(k, k)


func _banner_done() -> void:
	hover = -1
	match String(room.get("type", "")):
		"luta", "elite", "chefe":
			phase = "fight"
			step_t = 0.0
		"evento", "fogueira":
			phase = "event"
			auto_t = 1.0
		"tesouro":
			if relic_offers.is_empty():
				logs.append({"type": "bless", "text": SIM.apply_option(rn, {"id": "tesouro_ouro"}, rng)})
				_next_room()
			else:
				pending_bless = []
				phase = "relic"
				auto_t = 1.0


func _after_fight() -> void:
	d_gold = int(rn["gold"])
	if rn["over"]:
		_end_run()
		return
	var rw: = SIM.fight_rewards(rn, room, rng)
	if String(rw["drop"]) != "":
		var id: String = rw["drop"]
		logs.append({"type": "bless", "text": "Relíquia nova: %s! %s" % [DADOS.RELICS[id]["name"], DADOS.RELICS[id]["desc"]]})
		_float(Vector2(640, 160), DADOS.RELICS[id]["name"] + "!", Ui.GOLD, true)
	pending_bless = rw["bless"]
	relic_offers = rw["relics"]
	_sync_display()
	if not relic_offers.is_empty():
		phase = "relic"
		hover = -1
		auto_t = 1.0
	elif not pending_bless.is_empty():
		_offer_pick(pending_bless)
	else:
		_next_room()


func _next_room() -> void:
	SIM.advance(rn)
	_sync_display()
	if rn["over"]:
		_end_run()
	else:
		_to_map()


func _offer_pick(list: Array) -> void:
	offers = list
	hover = -1
	rerolled = false
	phase = "pick"
	auto_t = 0.8
	dice_btn.visible = item_count("dado") > 0
	dice_btn.text = "Dado de Osso (%d)" % item_count("dado")


func reroll() -> void:
	if phase != "pick" or rerolled or not use_item("dado"):
		return
	rerolled = true
	offers = SIM.offer(rng, int(rn["mods"]["offers"]))
	hover = -1
	dice_btn.visible = false
	logs.append({"type": "info", "text": "O Dado de Osso rolou: bênçãos novas!"})


func choose(i: int) -> void:
	if phase != "pick" or i < 0 or i >= offers.size():
		return
	var id: String = offers[i]
	SIM.choose_bless(rn, id)
	logs.append({"type": "bless", "text": "Bênção: %s. %s" % [DADOS.BLESS[id]["name"], DADOS.BLESS[id]["desc"]]})
	dice_btn.visible = false
	_next_room()


func choose_relic(i: int) -> void:
	if phase != "relic" or i < 0 or i >= relic_offers.size():
		return
	var id: String = relic_offers[i]
	SIM.gain_relic(rn, id)
	logs.append({"type": "bless", "text": "Relíquia: %s. %s" % [DADOS.RELICS[id]["name"], DADOS.RELICS[id]["desc"]]})
	_float(Vector2(640, 160), DADOS.RELICS[id]["name"] + "!", Ui.GOLD, true)
	_sync_display()
	if not pending_bless.is_empty():
		_offer_pick(pending_bless)
	else:
		_next_room()


func choose_event(i: int) -> void:
	if phase != "event" or i < 0 or i >= ev_opts.size():
		return
	var opt: Dictionary = ev_opts[i]
	if not SIM.can_take(rn, opt):
		_float(Vector2(640, 120), "Falta ouro!", Color(1.0, 0.5, 0.4), true)
		return
	var txt: = SIM.apply_option(rn, opt, rng)
	logs.append({"type": "bless", "text": txt})
	_float(Vector2(640, 160), String(opt["name"]) + "!", Ui.GOLD, true)
	_next_room()


func _end_run() -> void:
	phase = "end"
	speed_btn.visible = false
	dice_btn.visible = false
	take_btn.visible = true
	auto_t = 2.2
	end_info = SIM.run_result(rn)
	_sync_display()
	set_title("Expedição · %s" % ("vitória!" if rn["won"] else "fim na sala %d" % int(rn["rooms"])))
	canvas.queue_redraw()


func _collect() -> void:
	if phase != "end" or done:
		return
	var meta: Dictionary = progress().get("meta", {})
	finish(rn["won"], end_info["rewards"], end_info["score"], {"stars": end_info["stars"], "tickets": end_info["tickets"],
		"progress_meta": SIM.meta_after(meta, rn, start_relics), "bosses": (rn["bosses"] as Array).duplicate(),
		"col": (rn["col"] as Array).duplicate(), "stats": (rn["stats"] as Dictionary).duplicate()})


func autoplay() -> void:
	auto = true
	auto_t = 0.6
	speed = 3.0 if ctx.get("preview", false) else 8.0


# ================================================================ quadro a quadro

func _process(d: float) -> void:
	t += d
	art.t = t
	# o cenário de fundo é camada fixa: só redesenha quando a masmorra muda
	var dg: = int((rn if not rn.is_empty() else prev).get("dungeon", 0))
	if dg != bg_dg:
		bg_dg = dg
		bg_layer.queue_redraw()
	var k: = d * speed
	var anim: = false
	for i in fx_lunge.size():
		if fx_lunge[i] > 0.0:
			fx_lunge[i] = maxf(0.0, fx_lunge[i] - k)
			anim = true
		if fx_hit[i] > 0.0:
			fx_hit[i] = maxf(0.0, fx_hit[i] - k)
			anim = true
	for j in range(floaters.size() - 1, -1, -1):
		var f: Dictionary = floaters[j]
		f["t"] += k
		if f["t"] >= 0.9:
			floaters.remove_at(j)
	if not floaters.is_empty():
		anim = true
	if done:
		return
	var ak: = d * (1.0 if speed <= 3.0 else 2.0)
	match phase:
		"prep":
			if auto:
				auto_t -= d
				if auto_t <= 0.0:
					if item_count("racao") > 0 and not racao_on:
						toggle_racao()
					start_run()
		"map":
			if auto:
				auto_t -= ak
				if hover < 0 and auto_t <= 0.45:
					hover = SIM.auto_door(rn, SIM.cur_row(rn))
				if auto_t <= 0.0:
					choose_door(hover)
		"banner":
			phase_t -= k
			if phase_t <= 0.0:
				_banner_done()
		"fight":
			step_t -= k
			if step_t <= 0.0:
				if queue.is_empty():
					_after_fight()
				else:
					_show(queue.pop_front())
					step_t = DELAY
		"pick":
			if auto:
				auto_t -= ak
				if hover < 0 and auto_t <= 0.4:
					hover = SIM.auto_choice(offers, team, rn)
				if auto_t <= 0.0:
					choose(hover)
		"relic":
			if auto:
				auto_t -= ak
				if hover < 0 and auto_t <= 0.45:
					hover = SIM.auto_relic(relic_offers, rn)
				if auto_t <= 0.0:
					choose_relic(hover)
		"event":
			if auto:
				auto_t -= ak
				if hover < 0 and auto_t <= 0.45:
					hover = SIM.auto_option(rn, ev_opts)
				if auto_t <= 0.0:
					choose_event(hover)
		"end":
			if auto:
				auto_t -= d
				if auto_t <= 0.0:
					_collect()
	if anim or phase != "prep":
		canvas.queue_redraw()


func _slot(who: int) -> int:
	if who >= SIM.FOE:
		return 3 + clampi(who - SIM.FOE, 0, 4)
	return clampi(who, 0, 2)


func _show(ev: Dictionary) -> void:
	d_hp = ev["hp"].duplicate()
	d_max = ev["max"].duplicate()
	d_f = {"fhp": ev["fhp"], "fmax": ev["fmax"], "fk": ev["fk"], "fn": ev["fn"], "fsh": ev["fsh"], "fz": ev["fz"], "fb": ev["fb"]}
	d_sh = int(ev["sh"])
	d_gold = int(rn["gold"])
	var src: int = ev["src"]
	var dst: int = ev["dst"]
	match String(ev["type"]):
		"hit", "ehit":
			if src >= 0:
				fx_lunge[_slot(src)] = 0.3
			if dst >= 0:
				fx_hit[_slot(dst)] = 0.3
			var col: = Color(1.0, 0.85, 0.2) if ev["crit"] else (Color(1, 1, 1) if ev["type"] == "hit" else Color(1.0, 0.45, 0.35))
			_float(_pos_of(dst) + Vector2(0, -70), "-%d%s" % [ev["dmg"], "!" if ev["crit"] else ""], col, ev["crit"])
		"miss":
			if src >= 0:
				fx_lunge[_slot(src)] = 0.3
			_float(_pos_of(dst) + Vector2(0, -80), "errou!", Color(0.8, 0.9, 1.0), false)
		"heal", "eheal":
			if src >= 0:
				fx_lunge[_slot(src)] = 0.2
			if dst == -2:
				for i in team.size():
					if i < d_hp.size() and d_hp[i] > 0:
						_float(_pos_of(i) + Vector2(0, -70), "+%d" % ev["dmg"] if ev["dmg"] > 0 else "+", Color(0.5, 1.0, 0.45), false)
			elif dst != -9:
				_float(_pos_of(dst) + Vector2(0, -70), "+%d" % ev["dmg"] if ev["dmg"] > 0 else "+", Color(0.5, 1.0, 0.45), false)
		"summon":
			if dst >= SIM.FOE:
				fx_hit[_slot(dst)] = 0.3
				_float(_pos_of(dst) + Vector2(0, -80), "POF!", Color(0.85, 0.7, 1.0), true)
		"info":
			if src >= 0 and src < SIM.FOE:
				fx_lunge[_slot(src)] = 0.25
			if dst == -2:
				for i in team.size():
					fx_hit[_slot(i)] = 0.25
	logs.append(ev)
	if logs.size() > 30:
		logs.pop_front()


func _float(p: Vector2, s: String, col: Color, big: bool) -> void:
	floaters.append({"p": p, "text": s, "col": col, "t": 0.0, "big": big})


func _on_tap(ev: InputEvent) -> void:
	if done or not (ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT):
		return
	for h: Array in hits:
		if (h[0] as Rect2).has_point(ev.position):
			var idx: int = h[2]
			match String(h[1]):
				"cand": toggle(idx)
				"relic": toggle_relic(owned[idx])
				"racao": toggle_racao()
				"door": choose_door(idx)
				"bless": choose(idx)
				"relic_pick": choose_relic(idx)
				"event": choose_event(idx)
			return


# ================================================================ posições

func _team_pos(i: int) -> Vector2:
	match i:
		0: return Vector2(370, 265)
		1: return Vector2(195, 180)
		_: return Vector2(200, 360)


const FOE_POS: = [
	[Vector2(990, 265)],
	[Vector2(900, 205), Vector2(1090, 310)],
	[Vector2(870, 175), Vector2(1075, 175), Vector2(975, 345)],
	[Vector2(855, 170), Vector2(1060, 150), Vector2(870, 355), Vector2(1080, 340)],
]


func _foe_pos(j: int) -> Vector2:
	var n: = clampi((d_f.get("fhp", []) as Array).size(), 1, 4)
	return FOE_POS[n - 1][clampi(j, 0, n - 1)]


func _pos_of(who: int) -> Vector2:
	if who >= SIM.FOE:
		return _foe_pos(who - SIM.FOE)
	if who == -3:
		return Vector2(980, 260)
	if who < 0 or who >= team.size():
		return _team_pos(0)
	return _team_pos(who)


# ================================================================ desenho

func _paint_bg() -> void:
	var k: = body.scale.x if body.scale.x > 0.0 else 1.0
	var area: = Rect2(-body.position / k, size / k) if size.x > 1.0 else Rect2(Vector2(0, -TOP), LOGICAL)
	area = area.merge(Rect2(Vector2(0, -TOP), LOGICAL))
	var a2: ART = ART.new()
	a2.cv = bg_layer
	a2.font = font
	var dg: int = int((rn if not rn.is_empty() else prev).get("dungeon", 0))
	a2.scenery(area, int(DADOS.DUNGEONS[dg]["scen"]))


func _paint() -> void:
	hits.clear()
	if phase == "prep":
		_paint_prep()
		return
	_map_strip()
	if not d_f.is_empty():
		_paint_foes()
	elif ev_kind != "":
		var ik: = ev_kind
		if ik == "tesouro":
			art.chest(Vector2(990, 280 + sin(t * 2.0) * 6.0), 70.0)
		else:
			art.event_icon(Vector2(990, 270 + sin(t * 2.0) * 6.0), 80.0, "cura" if ik == "fogueira" else ik)
			if ik == "fogueira":
				art.campfire(Vector2(990, 300), 70.0)
	_paint_team()
	_hud()
	_log_panel()
	_relic_panel()
	_reward_panel()
	for f: Dictionary in floaters:
		var a: float = 1.0 - f["t"] / 0.9
		var c2: Color = f["col"]
		c2.a = a
		art.text(f["p"] + Vector2(0, -f["t"] * 50.0), f["text"], 40 if f["big"] else 30, c2, 8, Color(INK, a))
	match phase:
		"banner":
			_paint_banner()
		"map":
			_paint_map()
		"pick":
			_paint_pick()
		"relic":
			_paint_relic_pick()
		"event":
			_paint_event()
		"end":
			_paint_end()


func _paint_team() -> void:
	for i in team.size():
		var p: = _team_pos(i)
		var sl: = _slot(i)
		if fx_lunge[sl] > 0.0:
			p.x += sin((1.0 - fx_lunge[sl] / 0.3) * PI) * 60.0
		if fx_hit[sl] > 0.0:
			p.x += sin(t * 70.0) * 7.0
		var down: bool = i < d_hp.size() and d_hp[i] <= 0
		if not down:
			p.y += sin(t * 4.0 + i * 1.7) * 3.0
		var u: Dictionary = team[i]
		var bp: = _team_pos(i)
		if u["role"] == "heroi":
			var hs: = 170.0
			if down:
				art.ell(bp + Vector2(0, 60), 60, 14, Color(0, 0, 0, 0.3))
				art.tomb(bp + Vector2(0, 20), 40.0, String(u["name"]))
			else:
				HEROIS.draw(canvas, String(u["hid"]), int(u["lvl"]), Rect2(p - Vector2(hs, hs) * 0.5 - Vector2(0, 14), Vector2(hs, hs)), t)
				if fx_hit[sl] > 0.0:
					canvas.draw_circle(p, 60, Color(1, 1, 1, fx_hit[sl] / 0.3 * 0.5))
			art.bar(Rect2(bp.x - 70, bp.y + 78, 140, 16), d_hp[i] if i < d_hp.size() else 0, d_max[i] if i < d_max.size() else 1, Color(0.35, 0.8, 0.3))
			art.text(Vector2(bp.x, bp.y + 116), u["name"], 17, Ui.GOLD, 5)
		else:
			art.beast(p, 40.0, u["kind"], u["color"], 1.0, fx_hit[sl] / 0.3, down)
			art.bar(Rect2(bp.x - 52, bp.y + 60, 104, 13), d_hp[i] if i < d_hp.size() else 0, d_max[i] if i < d_max.size() else 1, Color(0.35, 0.8, 0.3))
			art.text(Vector2(bp.x + 8, bp.y + 56), u["name"], 15, Ui.PAPER, 5)
			art.role_badge(Vector2(bp.x - 56, bp.y + 50), u["role"], 9.0)


func _paint_foes() -> void:
	var fhp: Array = d_f.get("fhp", [])
	for j in fhp.size():
		var hpj: int = int(fhp[j])
		if hpj <= 0 and not (phase == "fight" and fx_hit[_slot(SIM.FOE + j)] > 0.0):
			continue
		var p: = _foe_pos(j)
		var sl: = _slot(SIM.FOE + j)
		if fx_lunge[sl] > 0.0:
			p.x -= sin((1.0 - fx_lunge[sl] / 0.3) * PI) * 60.0
		if fx_hit[sl] > 0.0:
			p.x += sin(t * 70.0) * 7.0
		var fb: = int(d_f["fb"][j])
		var kind: String = d_f["fk"][j]
		var minion: bool = bool(DADOS.ENEMIES.get(kind, {}).get("minion", false))
		var er: = 84.0 if fb == 2 else (70.0 if fb == 1 else (40.0 if minion else 56.0))
		if (d_f["fhp"] as Array).size() >= 3 and fb < 2:
			er *= 0.88
		art.enemy(p + Vector2(0, sin(t * 3.0 + j) * 4.0), er, kind, fx_hit[sl] / 0.3)
		var bp: = _foe_pos(j)
		var bw: = 170.0 if fb == 2 else 130.0
		art.bar(Rect2(bp.x - bw * 0.5, bp.y + er + 14, bw, 14), hpj, int(d_f["fmax"][j]), Color(0.9, 0.3, 0.25))
		if int(d_f["fsh"][j]) > 0:
			art.text(Vector2(bp.x + bw * 0.5 + 18, bp.y + er + 28), "+%d" % int(d_f["fsh"][j]), 15, Color(0.6, 0.85, 1.0), 4)
		art.text(Vector2(bp.x, bp.y + er + 48), d_f["fn"][j], 16 if fb < 2 else 20, Ui.PAPER if fb < 2 else Ui.GOLD, 5)
		var fz: = int(d_f["fz"][j])
		if fz >= 0 and hpj > 0:
			art.fuse_badge(bp + Vector2(er * 0.7, -er * 0.9), 16.0, fz)
		if fb == 2:
			art.crown(bp + Vector2(0, -er - 18), 16.0)


func _hud() -> void:
	canvas.draw_style_box(flat_cached(Color(0.1, 0.06, 0.04, 0.45), 18), Rect2(8, 100, 236, 52))
	_chip(Vector2(18, 110), "Ouro %d" % d_gold, Color(0.75, 0.55, 0.1))
	if d_sh > 0 and phase == "fight":
		_chip(Vector2(130, 110), "Escudo %d" % d_sh, DADOS.BLESS["lama"]["color"].darkened(0.2))


func _map_strip() -> void:
	var rows: Array = rn["map"][int(rn["act"])]
	var n: = rows.size()
	var gap: = 52.0
	var x0: = 640.0 - (n - 1) * gap * 0.5
	canvas.draw_style_box(flat_cached(Color(0.1, 0.06, 0.04, 0.5), 18), Rect2(x0 - 40, 8, (n - 1) * gap + 80, 84))
	canvas.draw_line(Vector2(x0, 38), Vector2(x0 + (n - 1) * gap, 38), INK, 6.0)
	var cur: = int(rn["step"])
	for i in n:
		var c: = Vector2(x0 + i * gap, 38)
		var boss: = i == n - 1
		var r: = 14.0 if boss else 11.0
		var col: = Color(0.6, 0.6, 0.55)
		var tp: = ""
		if i < cur or (i == cur and phase not in ["map"] and not rn["over"]) or (rn["over"] and rn["won"]):
			col = Ui.GOLD
		if i == cur and phase == "map":
			col = Color(1, 1, 1)
			r += 2.0 + sin(t * 6.0) * 1.5
		if boss:
			tp = "chefe"
			if i > cur:
				col = Color(0.85, 0.3, 0.25)
		canvas.draw_circle(c, r + 3, INK)
		canvas.draw_circle(c, r, col)
		if boss:
			art.crown(c + Vector2(0, -r - 6), 8.0)
	var dd: Dictionary = DADOS.DUNGEONS[int(rn["dungeon"])]
	art.text(Vector2(640, 80), "%s · andar %d de 2 · sala %d de %d" % [dd["name"], int(rn["act"]) + 1, mini(cur + 1, n), n], 18, Ui.PAPER, 6)


func _chip(p: Vector2, s: String, col: Color, centered: = false, fs: = 17) -> float:
	var w: = font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + 24
	if centered:
		p.x -= w * 0.5
	canvas.draw_style_box(sbox_cached(col, INK, 12, 3), Rect2(p, Vector2(w, fs + 15)))
	canvas.draw_string(font, p + Vector2(12, fs + 6), s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(1, 1, 1))
	return w


func _log_panel() -> void:
	var r: = Rect2(330, 452, 620, 180)
	canvas.draw_style_box(sb_log, r)
	var n: = mini(6, logs.size())
	for j in n:
		var ev: Dictionary = logs[logs.size() - n + j]
		var y: = r.position.y + 30 + j * 26
		var newest: = j == n - 1
		var col: = INK
		match ev.get("type", ""):
			"ehit", "fall", "lose": col = Color(0.72, 0.18, 0.12)
			"heal", "eheal": col = Color(0.15, 0.5, 0.15)
			"win", "bless", "kill": col = Color(0.55, 0.38, 0.02)
			"floor", "info", "miss", "summon": col = Color(0.2, 0.36, 0.6)
		col.a = 1.0 if newest else 0.45 + 0.55 * j / float(maxi(1, n - 1))
		canvas.draw_circle(Vector2(r.position.x + 20, y - 6), 4, col)
		canvas.draw_string(font, Vector2(r.position.x + 32, y), ev["text"], HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 44, 17 if newest else 16, col)


func _relic_panel() -> void:
	var r: = Rect2(16, 452, 300, 180)
	canvas.draw_style_box(sb_log, r)
	var rels: Array = rn.get("relics", [])
	canvas.draw_string(font, Vector2(r.position.x + 16, r.position.y + 28), "Relíquias (%d)" % rels.size(), HORIZONTAL_ALIGNMENT_LEFT, -1, 19, INK)
	if rels.is_empty():
		canvas.draw_string(font, Vector2(r.position.x + 16, r.position.y + 62), "Nenhuma ainda.", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(INK, 0.6))
	for k in mini(rels.size(), 14):
		var c: = r.position + Vector2(30 + (k % 7) * 38, 58 + (k / 7) * 38)
		art.relic_icon(c, 14.0, rels[k])
	var sc: = SIM.set_counts(rels)
	var x: = r.position.x + 12
	var y: = r.position.y + 132
	for sid: String in DADOS.SET_ORDER:
		var n: = int(sc.get(sid, 0))
		if n < 2:
			continue
		var s: = "%s %s" % [DADOS.SETS[sid]["name"], "x2" if n >= 3 else ""]
		var w: = font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x + 16
		if x + w > r.end.x - 8:
			x = r.position.x + 12
			y += 22
			if y > r.end.y - 8:
				break
		canvas.draw_style_box(sbox_cached(DADOS.SETS[sid]["color"].darkened(0.25), INK, 9, 2), Rect2(x, y, w, 20))
		canvas.draw_string(font, Vector2(x + 8, y + 15), s, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(1, 1, 1))
		x += w + 6
	var nb: = 0
	for id: String in rn.get("got", {}):
		nb += int(rn["got"][id])
	if nb > 0:
		canvas.draw_string(font, Vector2(r.end.x - 120, r.position.y + 28), "Bênçãos %d" % nb, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(0.55, 0.38, 0.02))


func _reward_panel() -> void:
	var r: = Rect2(966, 452, 298, 180)
	canvas.draw_style_box(sb_log, r)
	canvas.draw_string(font, Vector2(r.position.x + 16, r.position.y + 28), "Prêmio até aqui", HORIZONTAL_ALIGNMENT_LEFT, -1, 19, INK)
	var tmp: = rn.duplicate()
	tmp["won"] = false
	_reward_list(r.position + Vector2(26, 56), SIM.rewards_for(tmp))
	canvas.draw_string(font, r.position + Vector2(16, 168), "Bichos %d · Chefes %d" % [int(rn.get("kills", 0)), (rn.get("bosses", []) as Array).size()],
		HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(INK, 0.7))


func _reward_list(p: Vector2, rw: Dictionary) -> void:
	var j: = 0
	for k: String in ["moedas", "ovos", "leite", "chave"]:
		if not rw.has(k) or rw[k] <= 0:
			continue
		var c: = p + Vector2(0, j * 22)
		canvas.draw_circle(c, 9, INK)
		canvas.draw_circle(c, 7, Ui.RES_COLOR.get(k, Color(0.8, 0.8, 0.8)))
		canvas.draw_string(font, c + Vector2(16, 6), "%s: %d" % [D.RES_NAME[k], rw[k]], HORIZONTAL_ALIGNMENT_LEFT, -1, 17, INK)
		j += 1
	if j == 0:
		canvas.draw_string(font, p + Vector2(-10, 6), "Vença uma sala para ganhar.", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(INK, 0.6))


func _reward_row(p: Vector2, rw: Dictionary, sz: int) -> void:
	var x: = p.x
	for k: String in ["moedas", "ovos", "leite", "chave"]:
		if not rw.has(k) or rw[k] <= 0:
			continue
		var col: Color = Ui.RES_COLOR.get(k, Color(0.8, 0.8, 0.8))
		canvas.draw_circle(Vector2(x, p.y), sz * 0.6 + 2, INK)
		canvas.draw_circle(Vector2(x, p.y), sz * 0.6, col)
		var s: = "%d" % rw[k]
		canvas.draw_string(font, Vector2(x + sz * 0.8, p.y + sz * 0.36), s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz + 2, INK)
		x += sz * 1.6 + font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz + 2).x + 14


func _dim() -> void:
	canvas.draw_rect(Rect2(Vector2(-400, -TOP), Vector2(2080, 800)), Color(0.05, 0.03, 0.02, 0.55))


func _cards(n: int, w: float) -> Array:
	var gap: = 18.0
	var x0: = 640.0 - (n * w + (n - 1) * gap) * 0.5
	var out: = []
	for i in n:
		out.append(x0 + i * (w + gap))
	return out


func _paint_banner() -> void:
	var a2: = clampf(phase_t * 3.0, 0.0, 1.0)
	var tp: = String(room.get("type", ""))
	var title: = String(DADOS.ROOMS.get(tp, {}).get("name", "Sala")).to_upper()
	var sub: = ""
	if tp in ["luta", "elite", "chefe"] and not d_f.is_empty():
		sub = " e ".join(PackedStringArray(d_f["fn"])) + (" aparece!" if (d_f["fn"] as Array).size() == 1 else " aparecem!")
		if tp == "chefe":
			title = "CHEFE!" if int(rn["act"]) == SIM.ACTS - 1 else "CHEFE DO ANDAR!"
	else:
		sub = _event_title(ev_kind).capitalize()
	art.text(Vector2(640, 250), title, 72, Color(Ui.GOLD, a2), 12, Color(INK, a2))
	art.text(Vector2(640, 300), sub, 28, Color(Ui.PAPER, a2), 8, Color(INK, a2))


func _paint_map() -> void:
	_dim()
	var boss_row: = SIM.is_boss_row(rn)
	var title: = "Escolha uma porta" if not boss_row else ("O chefe final espera!" if int(rn["act"]) == SIM.ACTS - 1 else "O chefe do andar espera!")
	art.text(Vector2(640, 128), title, 36, Ui.GOLD, 9)
	art.text(Vector2(640, 158), "Andar %d de 2 · sala %d de %d" % [int(rn["act"]) + 1, int(rn["step"]) + 1, int(rn["steps"]) + 1], 19, Ui.PAPER, 5)
	var row: = SIM.cur_row(rn)
	var w: = 300.0
	var xs: = _cards(row.size(), w)
	for i in row.size():
		var d: Dictionary = row[i]
		var tp: = String(d["type"])
		var on: = i == hover
		var rect: = Rect2(xs[i], 176 - (12 if on else 0), w, 262)
		hits.append([rect, "door", i])
		canvas.draw_style_box(sb_shadow, Rect2(rect.position + Vector2(6, 12), rect.size))
		canvas.draw_style_box(sb_card_on if on else sb_card, rect)
		var rc: Dictionary = DADOS.ROOMS[tp]
		art.door(rect.position + Vector2(w * 0.5, 104), 70.0, tp, rc["color"])
		if tp == "chefe":
			var bk: = String(d["boss"])
			art.enemy(rect.position + Vector2(w * 0.5, 104), 44.0, bk, 0.0)
			art.text(rect.position + Vector2(w * 0.5, 196), String(DADOS.ENEMIES[bk]["name"]), 24, INK)
			art.wrap(rect.position + Vector2(16, 222), String(DADOS.AI_NAME.get(DADOS.ENEMIES[bk]["ai"], DADOS.TRAIT_NAME.get(DADOS.ENEMIES[bk]["trait"], "Chefão"))), w - 32, 17, Color(INK, 0.75))
		else:
			art.text(rect.position + Vector2(w * 0.5, 196), rc["name"], 26, INK)
			art.wrap(rect.position + Vector2(16, 220), rc["desc"], w - 32, 17, Color(INK, 0.75))


func _paint_pick() -> void:
	_dim()
	art.text(Vector2(640, 128), "Sala vencida! Escolha uma bênção", 34, Ui.GOLD, 9)
	var w: = 300.0 if offers.size() <= 3 else 240.0
	var xs: = _cards(offers.size(), w)
	for i in offers.size():
		var id: String = offers[i]
		var on: = i == hover
		var rect: = Rect2(xs[i], 150 - (12 if on else 0), w, 290)
		hits.append([rect, "bless", i])
		canvas.draw_style_box(sb_shadow, Rect2(rect.position + Vector2(6, 12), rect.size))
		canvas.draw_style_box(sb_card_on if on else sb_card, rect)
		var b: Dictionary = DADOS.BLESS[id]
		var band: = Rect2(rect.position + Vector2(10, 10), Vector2(rect.size.x - 20, 130))
		canvas.draw_rect(band, Color(b["color"], 0.35))
		var cc: = band.get_center()
		for k in 12:
			var a: = k * TAU / 12.0 + t * 0.4
			canvas.draw_line(cc + Vector2.from_angle(a) * 46, cc + Vector2.from_angle(a) * 64, Color(1, 1, 1, 0.55), 4.0)
		art.bless_icon(cc, 40.0, id)
		art.text(rect.position + Vector2(w * 0.5, 180), b["name"], 24, INK)
		art.wrap(rect.position + Vector2(18, 214), b["desc"], w - 36, 19, Color(INK, 0.8))
		var got: Dictionary = rn["got"]
		if got.has(id):
			art.text(rect.position + Vector2(w * 0.5, 272), "Você já tem: %d" % got[id], 16, Color(INK, 0.55))


func _paint_relic_pick() -> void:
	_dim()
	var title: = "Baú do tesouro! Escolha uma relíquia" if String(room.get("type", "")) == "tesouro" else "O chefe largou relíquias! Escolha uma"
	art.text(Vector2(640, 128), title, 34, Ui.GOLD, 9)
	var sc: = SIM.set_counts(rn["relics"])
	var w: = 300.0
	var xs: = _cards(relic_offers.size(), w)
	for i in relic_offers.size():
		var id: String = relic_offers[i]
		var on: = i == hover
		var rect: = Rect2(xs[i], 150 - (12 if on else 0), w, 290)
		hits.append([rect, "relic_pick", i])
		canvas.draw_style_box(sb_shadow, Rect2(rect.position + Vector2(6, 12), rect.size))
		canvas.draw_style_box(sb_card_on if on else sb_card, rect)
		var rl: Dictionary = DADOS.RELICS[id]
		var sid: String = rl["set"]
		var band: = Rect2(rect.position + Vector2(10, 10), Vector2(w - 20, 124))
		canvas.draw_rect(band, Color(DADOS.SETS[sid]["color"], 0.4))
		var cc: = band.get_center()
		for k in 10:
			var a: = k * TAU / 10.0 - t * 0.5
			canvas.draw_line(cc + Vector2.from_angle(a) * 42, cc + Vector2.from_angle(a) * 58, Color(1, 1, 0.8, 0.6), 4.0)
		art.relic_icon(cc, 36.0, id)
		art.text(rect.position + Vector2(w * 0.5, 172), rl["name"], 23, INK)
		art.wrap(rect.position + Vector2(18, 200), rl["desc"], w - 36, 18, Color(INK, 0.8), 2)
		var have: = int(sc.get(sid, 0))
		var s: = "Conjunto %s: %d/2 para a sinergia" % [DADOS.SETS[sid]["name"], have + 1] if have + 1 < 2 else \
			"Sinergia %s! %s" % [DADOS.SETS[sid]["name"], DADOS.SETS[sid]["desc"]]
		art.wrap(rect.position + Vector2(14, 250), s, w - 28, 15, Color(0.45, 0.2, 0.55) if have + 1 >= 2 else Color(INK, 0.55), 2)


func _paint_event() -> void:
	_dim()
	art.text(Vector2(640, 128), _event_title(ev_kind).capitalize(), 36, Ui.GOLD, 9)
	art.text(Vector2(640, 156), "Ouro: %d" % int(rn["gold"]), 20, Ui.PAPER, 5)
	var n: = ev_opts.size()
	var w: = 280.0 if n <= 3 else 236.0
	var xs: = _cards(n, w)
	for i in n:
		var o: Dictionary = ev_opts[i]
		var ok: = SIM.can_take(rn, o)
		var on: = i == hover
		var rect: = Rect2(xs[i], 172 - (12 if on else 0), w, 266)
		hits.append([rect, "event", i])
		canvas.draw_style_box(sb_shadow, Rect2(rect.position + Vector2(6, 12), rect.size))
		canvas.draw_style_box(sb_card_on if on else (sb_card if ok else sb_card_off), rect)
		var band: = Rect2(rect.position + Vector2(10, 10), Vector2(w - 20, 104))
		canvas.draw_rect(band, Color(1, 1, 1, 0.3))
		match String(o.get("icon", "")):
			"bless":
				art.bless_icon(band.get_center(), 34.0, o["bless"])
			"relic":
				art.relic_icon(band.get_center(), 34.0, o["relic"])
			"sopa":
				art.soup(band.get_center(), 38.0)
			_:
				art.event_icon(band.get_center(), 38.0, o.get("icon", ""))
		art.text(rect.position + Vector2(w * 0.5, 148), o["name"], 22, INK)
		art.wrap(rect.position + Vector2(14, 176), o["desc"], w - 28, 16, Color(INK, 0.8))
		var price: = int(o.get("price", 0))
		if price > 0:
			art.text(rect.position + Vector2(w * 0.5, 252), "Custa %d de ouro" % price, 18, Color(0.55, 0.38, 0.02) if ok else Color(0.7, 0.2, 0.15))


func _paint_end() -> void:
	canvas.draw_rect(Rect2(Vector2(-400, -TOP), Vector2(2080, 800)), Color(0.05, 0.03, 0.02, 0.5))
	var won: bool = rn["won"]
	var r: = Rect2(370, 40, 540, 420)
	canvas.draw_style_box(sb_shadow, Rect2(r.position + Vector2(6, 12), r.size))
	canvas.draw_style_box(sb_card_on if won else sb_card, r)
	if won:
		art.text(Vector2(640, 98), "VITÓRIA!", 56, Ui.GOLD, 10)
		var sub: = "%s derrotado!" % DADOS.ENEMIES[rn["final"]]["name"]
		if String(rn["final"]) == "jacare":
			sub = "O Jacaré Barão entregou a Chave de Ponte!"
		art.text(Vector2(640, 132), sub, 20, INK)
	else:
		art.text(Vector2(640, 98), "A equipe caiu!", 48, Color(0.85, 0.3, 0.22), 9)
		art.text(Vector2(640, 132), "Chegou à sala %d (andar %d)." % [int(rn["rooms"]), int(rn["act"]) + 1], 22, INK)
	var stars: int = end_info.get("stars", 0)
	for s in 3:
		_star(Vector2(580 + s * 60, 172), 24.0, Ui.GOLD if s < stars else Color(0.7, 0.66, 0.6))
	art.text(Vector2(640, 212), "vencer · ninguém desmaiar · Pimenta 2+", 14, Color(INK, 0.6))
	var hp0: = Vector2(560, 268)
	HEROIS.draw(canvas, String(team[0]["hid"]), int(team[0]["lvl"]), Rect2(hp0 - Vector2(48, 52), Vector2(96, 96)), t)
	for i in range(1, team.size()):
		art.beast(Vector2(640 + i * 70, 272), 24.0, team[i]["kind"], team[i]["color"], 1.0, 0.0, team[i]["hp"] <= 0)
	var bs: Array = rn["bosses"]
	var bx: = 640.0 - (bs.size() - 1) * 34.0
	for k in bs.size():
		art.enemy(Vector2(bx + k * 68, 336), 22.0, bs[k], 0.0)
		art.crown(Vector2(bx + k * 68, 306), 8.0)
	var rw: Dictionary = end_info.get("rewards", {})
	var w: = 0.0
	for k: String in rw:
		if rw[k] > 0:
			w += 20 * 1.6 + font.get_string_size(str(rw[k]), HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x + 14
	art.text(Vector2(640, 378), "Prêmio:" if w > 0.0 else "Nada desta vez...", 20, Color(INK, 0.75))
	_reward_row(Vector2(640 - w * 0.5 + 12, 402), rw, 20)
	var fnd: Array = rn["found"]
	if not fnd.is_empty():
		var fx: = 640.0 - (mini(fnd.size(), 10) - 1) * 18.0
		for k in mini(fnd.size(), 10):
			art.relic_icon(Vector2(fx + k * 36, 438), 13.0, fnd[k])


func _star(c: Vector2, r: float, col: Color) -> void:
	var pts: = PackedVector2Array()
	for k in 10:
		var a: = -PI / 2 + k * PI / 5.0
		pts.append(c + Vector2.from_angle(a) * (r if k % 2 == 0 else r * 0.45))
	art.poly(pts, col, 3.0)


# ---------------------------------------------------------------- tela de preparação

func _paint_prep() -> void:
	canvas.draw_rect(Rect2(Vector2(-400, -TOP), Vector2(2080, 800)), Color(0, 0, 0, 0.3))
	var dd: Dictionary = DADOS.DUNGEONS[int(prev["dungeon"])]
	art.text(Vector2(640, 32), "%s · clima %s" % [dd["name"], DADOS.CLIMAS[prev["clima"]]["name"]], 28, Ui.GOLD, 8)
	art.text(Vector2(640, 60), "Chefe do meio: %s · Chefe final: %s · %d salas · %s" % [DADOS.ENEMIES[prev["mini"]]["name"],
		DADOS.ENEMIES[prev["final"]]["name"], (int(prev["steps"]) + 1) * 2, DADOS.CLIMAS[prev["clima"]]["desc"]], 16, Ui.PAPER, 5)
	# herói
	var hr: = Rect2(30, 84, 300, 360)
	canvas.draw_style_box(sb_shadow, Rect2(hr.position + Vector2(5, 9), hr.size))
	canvas.draw_style_box(sb_card_on, hr)
	HEROIS.draw(canvas, String(hero["id"]), int(hero["level"]), Rect2(hr.position + Vector2(55, 6), Vector2(190, 190)), t)
	art.text(hr.position + Vector2(150, 222), String(hero["name"]), 24, INK)
	art.text(hr.position + Vector2(150, 244), "Nível %d · Herói" % int(hero["level"]), 16, Color(0.6, 0.38, 0.04))
	var s: Dictionary = hero["stats"]
	art.text(hr.position + Vector2(150, 268), "Vida %d · Dano %d" % [roundi(float(s.get("hp", 0))), roundi(float(s.get("dano", 0)))], 16, Color(INK, 0.8))
	art.wrap(hr.position + Vector2(14, 290), String(hero_def(String(hero["id"]))["desc"]), 272, 14, Color(INK, 0.75), 3)
	var pw: Array = hero["powers"]
	art.text(hr.position + Vector2(150, 350), "Poderes: %d de 2" % pw.size(), 14, Color(0.45, 0.2, 0.55))
	# companheiros
	art.text(Vector2(800, 96), "Bichos da fazenda que vão junto (até 2)", 18, Ui.PAPER, 5)
	if cands.is_empty():
		art.text(Vector2(800, 190), "A fazenda ainda não tem bichos: o herói vai sozinho!", 18, Ui.PAPER, 6)
	var cw: = 104.0
	var ch: = 122.0
	var per: = 8
	var n: = mini(cands.size(), per)
	var x0: = 800.0 - (n * cw + (n - 1) * 8) * 0.5
	for i in n:
		var rect: = Rect2(x0 + i * (cw + 8), 108, cw, ch)
		hits.append([rect, "cand", i])
		var on: = i in picked
		canvas.draw_style_box(sb_card_on if on else sb_card, rect)
		var u: Dictionary = cands[i]
		art.beast(rect.position + Vector2(cw * 0.5, 44), 24.0, u["kind"], u["color"], 1.0, 0.0, false)
		art.text(rect.position + Vector2(cw * 0.5, 90), String(u["name"]).left(12), 14, INK)
		art.text(rect.position + Vector2(cw * 0.5, 108), "%s · Nv%d" % [DADOS.ROLE_NAME[u["role"]], u["lvl"]], 12, DADOS.ROLE_COLOR[u["role"]].darkened(0.3))
		if on:
			var cc: = rect.position + Vector2(cw - 14, 14)
			canvas.draw_circle(cc, 14, INK)
			canvas.draw_circle(cc, 11, Ui.GREEN)
			art.text(cc + Vector2(0, 6), str(picked.find(i) + 1), 16, Color(1, 1, 1))
	# relíquias de partida
	art.text(Vector2(800, 262), "Relíquias de partida: leve %d (%d de %d achadas)" % [slots, owned.size(), DADOS.RELIC_ORDER.size()], 17, Ui.PAPER, 5)
	if owned.is_empty():
		art.text(Vector2(800, 300), "Ache relíquias na masmorra ou compre na loja.", 16, Color(Ui.PAPER, 0.8), 4)
	var rw: = 150.0
	var per_r: = 5
	for k in mini(owned.size(), 15):
		var id: String = owned[k]
		var row: = k / per_r
		var in_row: = mini(per_r, owned.size() - row * per_r)
		var rx0: = 800.0 - (in_row * rw + (in_row - 1) * 8) * 0.5
		var r: = Rect2(rx0 + (k % per_r) * (rw + 8), 274 + row * 48, rw, 42)
		hits.append([r, "relic", k])
		canvas.draw_style_box(sb_chip_on if id in relic_on else sb_chip, r)
		art.relic_icon(r.position + Vector2(22, 21), 13.0, id)
		canvas.draw_multiline_string(font, r.position + Vector2(40, 18), DADOS.RELICS[id]["name"], HORIZONTAL_ALIGNMENT_LEFT, rw - 44, 13, 2, INK)
	# ração e castelo
	var rr: = Rect2(30, 456, 250, 48)
	hits.append([rr, "racao", 0])
	var nr: = item_count("racao")
	canvas.draw_style_box(sb_chip_on if racao_on else (sb_chip if nr > 0 else sb_card_off), rr)
	art.event_icon(rr.position + Vector2(24, 24), 15.0, "cura")
	canvas.draw_string(font, rr.position + Vector2(44, 21), "Ração Reforçada", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, INK)
	canvas.draw_string(font, rr.position + Vector2(44, 40), ("Ligada! (tem %d)" % nr) if racao_on else ("Você tem %d" % nr if nr > 0 else "Na loja"), HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(INK, 0.7))
	if _plv() < DADOS.CASTELO_PLV:
		art.text(Vector2(640, 540), "Castelo das Nuvens: abre no nível %d do jogador" % DADOS.CASTELO_PLV, 16, Color(0.8, 0.9, 1.0), 4)
	var hint: = hint_txt
	if hint == "":
		hint = "Toque nos bichos para levar (até 2) e nas relíquias de partida. Depois, Partir!"
	canvas.draw_multiline_string(font, Vector2(300, 592), hint, HORIZONTAL_ALIGNMENT_LEFT, 700, 17, 2, Ui.PAPER)
