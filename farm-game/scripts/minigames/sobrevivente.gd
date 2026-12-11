extends "res://scripts/minigames/base.gd"

# ============================================================================
# ESPANTALHO SOBREVIVENTE (Fase 6: partida sorteada, 7 heróis, 8 armas)
# ============================================================================
# Arquivos do jogo:
#   sobrevivente.gd          este: declarações (ROSTER/GEAR/...), controle da
#                            partida (noites em sequência), desenho do mundo/HUD
#   sobrevivente_sim.gd      regras sem desenho (pragas, armas, poderes, chefes)
#   sobrevivente_partida.gd  sorteio da partida pela semente (noites, chefes)
#   sobrevivente_arte.gd     arte estática: heróis por nível e itens da loja
#   sobrevivente_noites.gd   noites antigas (só para levels()/compatibilidade)
# A partida: 2–4 noites sorteadas (mapas, objetivos, modificadores), chefe
# intermediário no meio e chefe final no fim; vitória = vencer o chefe final.
# ============================================================================

const NT = preload("res://scripts/minigames/sobrevivente_noites.gd")
const Sim = preload("res://scripts/minigames/sobrevivente_sim.gd")
const PL = preload("res://scripts/minigames/sobrevivente_partida.gd")
const ART = preload("res://scripts/minigames/sobrevivente_arte.gd")
const SPR = preload("res://scripts/minigames/sprites.gd")
const Prog = preload("res://scripts/minigames/prog.gd")

const RUN_MODE: = true
# itens da loja que este jogo desenha em draw_shop_item (lido por shop_art.has_art)
const SHOP_ART_IDS: = ART.ITEM_IDS

const INFO: = {"name": "Espantalho Sobrevivente", "genre": "sobrevivência", "level": 3, "island": "",
	"desc": "Sobreviva às noites da horta, do milharal e do cemitério e derrote o chefe. O herói atira sozinho!",
	"cost": {"energia": 1}, "hint": "moedas, grãos e milho"}

const WORLDS: = [
	{"name": "Horta", "from": 1, "to": 12, "stars_needed": 0, "bg": Color(0.24, 0.42, 0.18), "accent": Color(0.98, 0.78, 0.2)},
	{"name": "Milharal", "from": 13, "to": 24, "stars_needed": 18, "bg": Color(0.5, 0.42, 0.16), "accent": Color(0.95, 0.6, 0.15)},
	{"name": "Cemitério de Abóboras", "from": 25, "to": 36, "stars_needed": 45, "bg": Color(0.16, 0.14, 0.24), "accent": Color(0.98, 0.5, 0.12)},
	{"name": "Desafio do Dia", "from": 37, "to": 37, "stars_needed": 0, "bg": Color(0.14, 0.24, 0.36), "accent": Color(0.4, 0.8, 0.95)},
]
# Loja antiga (continua à venda; heróis comprados aqui viram heróis nível 1)
const SHOP: = [
	{"id": "heroi_vaca", "name": "Vaca-Tanque", "kind": "skin", "slot": "heroi", "price": 20,
		"desc": "Heroína: 160 de vida e couro grosso (-30% de dano), mas anda devagar. Começa com a Abóbora Rolante."},
	{"id": "heroi_pato", "name": "Pato-Ninja", "kind": "skin", "slot": "heroi", "price": 24,
		"desc": "Herói: muito rápido, ímã grande e desvia de 1 em 4 tiros, mas só 75 de vida. Começa com Espigas Teleguiadas."},
	{"id": "perm_vida", "name": "Chapéu de Couro", "kind": "perm", "price": 8,
		"desc": "+25 de vida máxima em todas as noites."},
	{"id": "perm_ima", "name": "Bolso Imantado", "kind": "perm", "price": 6,
		"desc": "Os grãos de milho vêm de mais longe (+60 de ímã)."},
	{"id": "perm_botas", "name": "Botinas Novas", "kind": "perm", "price": 10,
		"desc": "Anda 10% mais rápido em todas as noites."},
	{"id": "perm_arma", "name": "Arma Afiada", "kind": "perm", "price": 16,
		"desc": "A arma inicial do herói já começa no nível 2."},
]
# atributos dos heróis da loja antiga (a vitrine compara com o equipado)
const HEROES: = {
	"espantalho": {"name": "Espantalho", "hp": 100.0, "speed": 185.0, "magnet": 120.0, "armor": 0.0, "dodge": 0.0, "start": "bodoque"},
	"heroi_vaca": {"name": "Vaca-Tanque", "hp": 160.0, "speed": 158.0, "magnet": 120.0, "armor": 0.3, "dodge": 0.0, "start": "abobora"},
	"heroi_pato": {"name": "Pato-Ninja", "hp": 75.0, "speed": 240.0, "magnet": 175.0, "armor": 0.0, "dodge": 0.25, "start": "espiga"},
}
const PERKS: = ["perm_vida", "perm_ima", "perm_botas", "perm_arma"]

# ---------------------------------------------------------------- Fase 6: heróis
# "dano" é o dano das armas em % (100 = normal). Poderes funcionam no Sim.
const ROSTER: = [
	{"id": "espantalho", "name": "Espantalho", "rarity": "comum", "lock": {},
		"base": {"hp": 100.0, "speed": 185.0, "magnet": 120.0, "dano": 100.0}, "growth": {"hp": 8.0, "speed": 2.0, "magnet": 4.0, "dano": 3.0},
		"powers": {5: {"id": "palha_dupla", "name": "Palha Dupla", "desc": "O bodoque atira um grão a mais."},
			10: {"id": "rei_da_horta", "name": "Rei da Horta", "desc": "Com a vida cheia, as pragas em volta fogem de medo."}},
		"desc": "O guardião da horta. Equilibrado, começa com o Bodoque de Milho."},
	{"id": "heroi_vaca", "name": "Vaca-Tanque", "rarity": "raro", "lock": {"lvl": 3},
		"base": {"hp": 160.0, "speed": 158.0, "magnet": 120.0, "armor": 0.3, "dano": 100.0}, "growth": {"hp": 12.0, "speed": 1.5, "armor": 0.01, "dano": 3.0},
		"powers": {5: {"id": "muu_atordoante", "name": "Muu Atordoante", "desc": "A cada 7 s, um mugido paralisa as pragas por perto."},
			10: {"id": "estouro", "name": "Estouro da Boiada", "desc": "A cada 10 s, dispara numa corrida que atropela tudo."}},
		"desc": "Couro grosso e muita vida, mas anda devagar. Começa com a Abóbora Rolante."},
	{"id": "heroi_pato", "name": "Pato-Ninja", "rarity": "epico", "lock": {"lvl": 6, "pimenta": 1},
		"base": {"hp": 75.0, "speed": 240.0, "magnet": 175.0, "dodge": 0.25, "dano": 100.0}, "growth": {"hp": 5.0, "speed": 3.0, "dodge": 0.01, "dano": 3.0},
		"powers": {5: {"id": "bomba_fumaca", "name": "Bomba de Fumaça", "desc": "Cercado ou machucado, some na fumaça e as pragas se perdem."},
			10: {"id": "mil_penas", "name": "Mil Penas", "desc": "A cada 5 s, uma roda de penas afiadas que atravessam pragas."}},
		"desc": "Rapidíssimo, ímã grande e desvia de tiros. Pouca vida. Começa com Espigas Teleguiadas."},
	{"id": "galinha", "name": "Galinha Bombardeira", "rarity": "comum", "lock": {"lvl": 7},
		"base": {"hp": 90.0, "speed": 195.0, "magnet": 130.0, "dano": 105.0}, "growth": {"hp": 7.0, "speed": 2.0, "magnet": 3.0, "dano": 3.0},
		"powers": {5: {"id": "ovo_duplo", "name": "Ovo Duplo", "desc": "Bota ovos-mina mais depressa e o Ovo-Bomba joga um ovo a mais."},
			10: {"id": "chuva_ovos", "name": "Chuva de Ovos", "desc": "A cada 8 s, dez ovos caem do céu em cima das pragas."}},
		"desc": "Vai botando ovos-mina pelo caminho: corra em círculos e deixe as pragas pisarem. Começa com o Ovo-Bomba."},
	{"id": "porco", "name": "Porco Glutão", "rarity": "comum", "lock": {"col": 6},
		"base": {"hp": 140.0, "speed": 165.0, "magnet": 200.0, "dano": 90.0}, "growth": {"hp": 11.0, "speed": 1.5, "magnet": 8.0, "dano": 3.0},
		"powers": {5: {"id": "arroto", "name": "Arroto Atômico", "desc": "A cada 6 s, um arroto empurra e machuca as pragas em volta."},
			10: {"id": "banquete", "name": "Banquete", "desc": "Cada grão cura o dobro e aumenta a vida máxima (até +150)."}},
		"desc": "Cura comendo os grãos de milho! Ímã enorme e muita vida. Começa com o Garfo Giratório."},
	{"id": "bode", "name": "Bode Chifrudo", "rarity": "raro", "lock": {"boss": "javali_ferro"},
		"base": {"hp": 120.0, "speed": 200.0, "magnet": 120.0, "armor": 0.1, "dano": 110.0}, "growth": {"hp": 9.0, "speed": 2.0, "armor": 0.01, "dano": 4.0},
		"powers": {5: {"id": "chifrada_dupla", "name": "Chifrada Dupla", "desc": "Investe quase o dobro de vezes e atordoa quem acerta."},
			10: {"id": "rolo_compressor", "name": "Rolo Compressor", "desc": "Cada investida termina num tremor que derruba tudo em volta."}},
		"desc": "Investe sozinho contra a praga mais perto, sem levar dano na corrida. Começa com a Foice Bumerangue."},
	{"id": "coruja", "name": "Coruja Feiticeira", "rarity": "epico", "lock": {"lvl": 12},
		"base": {"hp": 85.0, "speed": 190.0, "magnet": 150.0, "dodge": 0.1, "dano": 115.0}, "growth": {"hp": 6.0, "speed": 2.0, "dodge": 0.01, "dano": 5.0},
		"powers": {5: {"id": "corrente", "name": "Corrente Elétrica", "desc": "O raio pula para mais 3 pragas."},
			10: {"id": "tempestade", "name": "Tempestade", "desc": "A cada 9 s, doze raios caem do céu."}},
		"desc": "Solta raios sozinha e enxerga longe nas noites escuras. Começa com o Sino Atordoante."},
]

# ---------------------------------------------------------------- Fase 6: equipamentos
# Armas: equipada = começa a partida com ela, +10% de dano por nível,
# nível 3 = começa no nível 2 + truque, nível 5 = a arma sobe até o nível 4.
const GEAR: = [
	{"id": "arma_garfo", "name": "Garfo Giratório", "rarity": "comum", "lock": {}, "max_level": 5, "slot_kind": "arma",
		"prices": [6, 12, 20, 32, 48], "weapon": "forcado",
		"effects": ["Ganha o garfo, +10% dano", "+20% de dano", "Nv 2, garfos maiores, +30%", "+40% de dano", "+50%, garfo extra (nv 4)"],
		"desc": "Garfos girando em volta do herói. Ótimo contra quem chega perto."},
	{"id": "arma_bodoque", "name": "Bodoque de Milho", "rarity": "comum", "lock": {"lvl": 9}, "max_level": 5, "slot_kind": "arma",
		"prices": [6, 12, 20, 32, 48], "weapon": "bodoque",
		"effects": ["Ganha o bodoque, +10%", "+20% de dano", "Nv 2, grão atravessa, +30%", "+40% de dano", "+50%, 3 grãos (nv 4)"],
		"desc": "Atira grãos de milho na praga mais perto."},
	{"id": "arma_abobora", "name": "Abóbora Rolante", "rarity": "comum", "lock": {"lvl": 11}, "max_level": 5, "slot_kind": "arma",
		"prices": [8, 14, 24, 36, 52], "weapon": "abobora",
		"effects": ["Ganha a abóbora, +10%", "+20% de dano", "Nv 2, abóbora explode, +30%", "+40% de dano", "+50%, 3 abóboras (nv 4)"],
		"desc": "Abóboras que rolam e quicam nas cercas atropelando pragas."},
	{"id": "arma_espiga", "name": "Espigas Teleguiadas", "rarity": "raro", "lock": {"lvl": 14}, "max_level": 5, "slot_kind": "arma",
		"prices": [10, 18, 28, 42, 60], "weapon": "espiga",
		"effects": ["Ganha espigas, +10%", "+20% de dano", "Nv 2, espiga atravessa, +30%", "+40% de dano", "+50%, 4 espigas (nv 4)"],
		"desc": "Espigas que perseguem as pragas sozinhas."},
	{"id": "arma_foice", "name": "Foice Bumerangue", "rarity": "raro", "lock": {"lvl": 16}, "max_level": 5, "slot_kind": "arma",
		"prices": [10, 18, 28, 42, 60], "weapon": "foice",
		"effects": ["Ganha a foice, +10%", "+20% de dano", "Nv 2, vai mais longe, +30%", "+40% de dano", "+50%, 3 foices (nv 4)"],
		"desc": "Arma nova: vai e volta cortando tudo no caminho."},
	{"id": "arma_regador", "name": "Regador de Fogo", "rarity": "raro", "lock": {"lvl": 17}, "max_level": 5, "slot_kind": "arma",
		"prices": [10, 18, 28, 42, 60], "weapon": "regador",
		"effects": ["Ganha o regador, +10%", "+20% de dano", "Nv 2, queima em dobro, +30%", "+40% de dano", "+50%, cone largo (nv 4)"],
		"desc": "Jato de fogo em cone: queima, atrasa as pragas e continua queimando."},
	{"id": "arma_sino", "name": "Sino Atordoante", "rarity": "epico", "lock": {"boss": "corvo_rei"}, "max_level": 5, "slot_kind": "arma",
		"prices": [14, 24, 36, 52, 75], "weapon": "sino",
		"effects": ["Ganha o sino, +10%", "+20% de dano", "Nv 2, atordoa mais, +30%", "+40% de dano", "+50%, badalada (nv 4)"],
		"desc": "Arma nova: dlém! Uma onda que paralisa as pragas em volta."},
	{"id": "arma_pimenta", "name": "Pimenta Lança-Chamas", "rarity": "epico", "lock": {"pimenta": 3}, "max_level": 5, "slot_kind": "arma",
		"prices": [16, 28, 42, 60, 85], "weapon": "pimenta",
		"effects": ["Ganha o lança-chamas, +10%", "+20% de dano", "Nv 2, um jato a mais, +30%", "+40% de dano", "+50%, jatos extras (nv 4)"],
		"desc": "Arma nova: um jato de fogo que mira sozinho e queima tudo na frente."},
	{"id": "gear_chapeu", "name": "Chapéu Remendado", "rarity": "comum", "lock": {}, "max_level": 5,
		"prices": [5, 10, 18, 30, 45], "stats": {"hp": [10.0, 20.0, 32.0, 45.0, 60.0]},
		"effects": ["+10 de vida", "+20 de vida", "+32 de vida", "+45 de vida", "+60 de vida"],
		"desc": "Amuleto: um chapéu cheio de remendos que aguenta bicada de corvo."},
	{"id": "gear_botas", "name": "Botas de Corrida", "rarity": "comum", "lock": {"lvl": 3}, "max_level": 5,
		"prices": [6, 12, 20, 32, 48], "stats": {"speed": [6.0, 12.0, 18.0, 26.0, 34.0]},
		"effects": ["+6 de velocidade", "+12 de velocidade", "+18 de velocidade", "+26 de velocidade", "+34 de velocidade"],
		"desc": "Amuleto: solado de borracha de pneu de trator."},
	{"id": "gear_ima", "name": "Ímã de Ferradura", "rarity": "raro", "lock": {"pimenta": 1}, "max_level": 5,
		"prices": [8, 15, 25, 40, 60], "stats": {"magnet": [20.0, 40.0, 60.0, 85.0, 110.0]},
		"effects": ["+20 de ímã", "+40 de ímã", "+60 de ímã", "+85 de ímã", "+110 de ímã"],
		"desc": "Amuleto: puxa os grãos de milho de bem longe."},
	{"id": "gear_pena", "name": "Pena da Fênix", "rarity": "raro", "lock": {"lvl": 22}, "max_level": 5,
		"prices": [12, 20, 32, 48, 70],
		"effects": ["Revive com 30% da vida", "Volta com 40%", "Volta com 50%", "Volta com 60%", "Volta com 70%"],
		"desc": "Amuleto: quando a vida acaba, o herói levanta de novo (uma vez por partida)."},
	{"id": "gear_ferradura", "name": "Ferradura Dourada", "rarity": "epico", "lock": {"pimenta": 2}, "max_level": 5,
		"prices": [12, 20, 32, 48, 70],
		"effects": ["+10% de XP na partida", "+18% de XP", "+26% de XP", "+33% de XP", "+40% de XP"],
		"desc": "Amuleto: cada grão vale mais, você sobe de nível mais rápido na partida."},
]
const BOSS_NAMES: = {"corvo_rei": "Corvo-Rei", "toupeira_gigante": "Toupeira Gigante", "abobora_assombrada": "Abóbora Assombrada",
	"rei_gafanhoto": "Rei Gafanhoto", "javali_ferro": "Javali de Ferro", "espantalho_sombrio": "Espantalho Sombrio"}

# regras (re-exportadas do Sim para quem lê as constantes do jogo)
const K_NAME: = Sim.K_NAME
const K_R: = Sim.K_R
const K_XP: = Sim.K_XP
const BOSSES: = Sim.BOSSES
const WEAPONS: = Sim.ALL_WEAPONS
const PASSIVES: = Sim.PASSIVES
const UPG: = Sim.UPG
const ARENA: = Sim.ARENA
const PR: = Sim.PR
const CROP_R: = Sim.CROP_R
const DEMO_PACE: = 3.0
const PREVIEW_PACE: = 2.5
const ROBOT_ORDER: = ["forcado", "abobora", "pimenta", "foice", "bodoque", "espiga", "sino", "regador", "vida", "ovo", "cerca", "botas", "ima", "cura"]
const MEDALS: = [25, 100, 400]
const MEDALS_BOSS: = [1, 3, 10]
const COL_COLORS: = [Color(0.32, 0.34, 0.5), Color(0.45, 0.75, 0.3), Color(0.55, 0.8, 0.25), Color(0.5, 0.36, 0.25),
	Color(0.4, 0.2, 0.5), Color(0.6, 0.58, 0.62), Color(0.85, 0.9, 1.0), Color(0.45, 0.3, 0.2), Color(0.95, 0.55, 0.15),
	Color(0.5, 0.75, 0.2), Color(0.7, 0.85, 0.35), Color(0.35, 0.25, 0.45), Color(0.5, 0.35, 0.25), Color(0.45, 0.3, 0.35),
	Color(0.85, 0.8, 0.55), Color(0.4, 0.65, 0.15), Color(0.5, 0.52, 0.58), Color(0.2, 0.15, 0.3)]


static func levels() -> Array:
	return NT.list()


static func is_boss(k: int) -> bool:
	return Sim.is_boss(k)


static func xp_need(l: int) -> int:
	return Sim.xp_need(l)


# ---------------------------------------------------------------- coleção e missões

static func collection() -> Array:
	var out: = []
	for k in K_NAME.size():
		out.append({"id": "praga_%d" % k, "name": String(K_NAME[k]), "color": COL_COLORS[k % COL_COLORS.size()],
			"rare": "chefe" if k in BOSSES else ("rara" if k in [12, 13, 14] else "comum"), "shape": "bicho"})
	return out


static func missions() -> Array:
	return [
		{"id": "sob_pragas", "text": "Espante 300 pragas", "stat": "pragas", "goal": 300, "reward": 3},
		{"id": "sob_noites", "text": "Sobreviva a 6 noites", "stat": "noites", "goal": 6, "reward": 3},
		{"id": "sob_chefes", "text": "Derrote 2 chefes", "stat": "chefes", "goal": 2, "reward": 4},
		{"id": "sob_final", "text": "Vença um chefe final", "stat": "chefe_final", "goal": 1, "reward": 5},
		{"id": "sob_nivel", "text": "Chegue ao nível 15 numa partida", "stat": "nivel", "goal": 15, "mode": "max", "reward": 4},
		{"id": "sob_vencer", "text": "Vença 1 partida", "stat": "vitorias", "goal": 1, "reward": 3},
		{"id": "sob_desafio", "text": "Jogue o Desafio do Dia", "stat": "desafios", "goal": 1, "reward": 3},
	]


# ---------------------------------------------------------------- arte para a moldura

static func draw_hero(ci_: CanvasItem, hero_id_: String, level: int, rect: Rect2, t: float, locked: = false) -> void :
	var k: = minf(rect.size.x, rect.size.y) / 200.0
	if k <= 0.0:
		return
	ART.hero(ci_, hero_id_, level, rect.get_center(), k, t, 1.0, false, false, locked)


static func draw_shop_item(ci_: CanvasItem, item_id: String, rect: Rect2, t: float) -> bool:
	return ART.item(ci_, item_id, rect, t)


# ---------------------------------------------------------------- prêmios

static func rewards_for(kills: int, clock: float, win: bool, nights: = 0, bosses: = 0) -> Dictionary:
	var r: = {"moedas": mini(300, int(kills / 3.0 + clock / 2.0)), "graos": mini(110, int(kills / 8.0 + clock / 6.0))}
	if win:
		r["moedas"] += 60
		r["milho"] = 6 + 2 * nights
	if bosses > 0:
		r["girassol"] = 3 * bosses
	return r


static func score_for(kills: int, clock: float, win: bool, stars: = 0, bosses: = 0) -> int:
	return kills * 10 + int(clock) * 2 + (1000 if win else 0) + stars * 250 + bosses * 400


static func medals(k: int, n: int) -> int:
	var th: Array = MEDALS_BOSS if is_boss(k) else MEDALS
	var m: = 0
	for x: int in th:
		if n >= x:
			m += 1
	return m


static func almanac_add(old: Dictionary, got: Dictionary) -> Array:
	var out: = old.duplicate()
	var new_m: = 0
	for k: int in got:
		var key: = str(k)
		var before: = int(old.get(key, 0))
		var after: = before + int(got[k])
		out[key] = after
		new_m += medals(k, after) - medals(k, before)
	return [out, new_m]


# ---------------------------------------------------------------- robô

static func robot_pick(s: Sim) -> int:
	var best: = 0
	var best_v: = -999.0
	for i in s.choices.size():
		var id: String = s.choices[i]
		var v: float = 20.0 - ROBOT_ORDER.find(id)
		if id == "vida" and s.hp < s.max_hp * 0.5:
			v += 15.0
		if int(s.lv.get(id, 0)) > 0 and id in WEAPONS:
			v += 3.0
		if v > best_v:
			best_v = v
			best = i
	return best


static func robot_dir(s: Sim) -> Vector2:
	var push: = Vector2.ZERO
	for i in s.e_pos.size():
		if s.e_hp[i] <= 0.0:
			continue
		var d: Vector2 = s.pos - s.e_pos[i]
		var l2: = d.length_squared()
		var k: int = s.e_kind[i]
		if l2 > (90000.0 if k == 7 or k == 16 else 62500.0):
			continue
		var w: = 1.0
		if is_boss(k):
			w = 5.0
			if k == 7 and fmod(s.e_t[i], 7.0) >= 2.6 and fmod(s.e_t[i], 7.0) < 3.8:
				w = 14.0
			elif k == 16:
				w = 9.0
		elif k == 1 or k == 12 or k == 13:
			w = 1.4
		elif k == 3 and s.e_t[i] < 0.0:
			w = 0.6
		elif k == 6 and not s.alive(i):
			w = 0.5
		if s.e_tgt[i] == 1:
			w *= 0.3
		push += d / max(l2, 64.0) * w
	for i in s.b_pos.size():
		var d: Vector2 = s.pos - s.b_pos[i]
		var l2: = d.length_squared()
		if l2 < 14400.0:
			push += d / max(l2, 64.0) * 1.2
	for i in s.h_pos.size():
		var d: Vector2 = s.pos - s.h_pos[i]
		var l2: = d.length_squared()
		if l2 < 4900.0:
			push += d / max(l2, 64.0) * 1.5
	var home: = s.crop_pos if s.crop_on else Vector2.ZERO
	var orbit: = 120.0 if s.crop_on else 320.0
	var rel: = s.pos - home
	var r: float = rel.length()
	var tang: Vector2 = Vector2( - rel.y, rel.x) / r if r > 1.0 else Vector2.RIGHT
	var radial: Vector2 = - rel / max(r, 1.0) * clampf((r - orbit) / 150.0, -1.0, 1.0)
	var dir: Vector2 = tang * 0.7 + radial * 0.7 + push * 110.0
	if s.crop_on:
		dir = tang * 0.4 + radial * 1.6 + push * 60.0
	if push.length() < 0.006:
		var gi: = -1
		var gd: = 240.0 * 240.0
		for j in s.g_pos.size():
			var l: float = (s.g_pos[j] - s.pos).length_squared()
			if l < gd:
				gd = l
				gi = j
		if gi >= 0:
			dir += (s.g_pos[gi] - s.pos).normalized() * 0.8
	return dir.normalized() if dir.length() > 0.01 else Vector2.ZERO


static func hero_def(hid: String) -> Dictionary:
	for h: Dictionary in ROSTER:
		if String(h["id"]) == hid:
			return h
	return ROSTER[0]


# atributos de um herói no nível hlv com os equipamentos (como state.mg_run_hero)
static func hero_stats_for(hid: String, hlv: int, gear: Dictionary) -> Dictionary:
	var s: = Prog.hero_stats(hero_def(hid), hlv)
	for g: Dictionary in GEAR:
		var gl: = int(gear.get(String(g["id"]), 0))
		if gl <= 0 or not g.has("stats"):
			continue
		for st: String in g["stats"]:
			s[st] = float(s.get(st, 0.0)) + float(g["stats"][st][gl - 1])
	return s


static func hero_power_ids(hid: String, hlv: int) -> Array:
	var out: = []
	for p: Dictionary in Prog.hero_powers(hero_def(hid), hlv):
		if bool(p["on"]):
			out.append(String(p["id"]))
	return out


# Partida inteira sem tela (testes e balanço): devolve o resumo.
static func robot_run(seed: int, pimenta: = 0, minutes: = 5, hid: = "espantalho", hlv: = 1, gear: = {},
		pace: = 1.0, dt: = 0.05, limit: = 3000.0) -> Dictionary:
	var plan: = PL.plan(seed, pimenta, minutes)
	var s: = Sim.new(seed, pace)
	s.fx_on = false
	s.setup_hero(hid, hero_stats_for(hid, hlv, gear), hero_power_ids(hid, hlv), gear, [], pimenta, hlv)
	var nights: Array = plan["nights"]
	var i: = 0
	var won: = false
	var reached: = 0
	var times: = []
	for n in nights.size():
		s.start_night(nights[n])
		reached = n
		var c0: = s.total_clock
		while not s.over and s.total_clock < limit:
			if not s.choices.is_empty():
				s.choose(robot_pick(s))
			if i % 2 == 0:
				s.move = robot_dir(s)
			s.step(dt)
			i += 1
		times.append(int(s.total_clock - c0))
		if not s.won:
			break
		won = n == nights.size() - 1
	return {"won": won, "nights": s.nights_won, "reached": reached, "segments": nights.size(), "clock": s.total_clock,
		"kills": s.kills, "level": s.level, "hp": s.hp / s.max_hp, "why": s.why, "bosses": s.bosses_dead.duplicate(),
		"hits": s.hits.duplicate(), "lv": s.lv.duplicate(), "plan": plan, "times": times}


static func robot_night(night_: Dictionary, seed: int, hero: = "espantalho", perks: Array = [], dt: = 0.05, limit: = 400.0) -> Dictionary:
	var s: = Sim.new(seed)
	s.fx_on = false
	s.setup(night_, hero, perks)
	var i: = 0
	while not s.over and s.clock < limit:
		if not s.choices.is_empty():
			s.choose(robot_pick(s))
		if i % 2 == 0:
			s.move = robot_dir(s)
		s.step(dt)
		i += 1
	return {"won": s.won, "clock": s.clock, "kills": s.kills, "level": s.level, "hp": s.hp / s.max_hp, "why": s.why}


const INK: = Color(0.2, 0.1, 0.07)
const WHITE: = Color(1, 1, 1)
const DARK: = Color(0.03, 0.03, 0.1, 0.93)

const MAP_GRASS: = [Color(0.46, 0.73, 0.3), Color(0.76, 0.69, 0.33), Color(0.2, 0.3, 0.31)]
const MAP_SOIL: = [Color(0.6, 0.4, 0.23), Color(0.56, 0.42, 0.25), Color(0.31, 0.23, 0.29)]
const MAP_FURROW: = [Color(0.5, 0.32, 0.18), Color(0.47, 0.34, 0.2), Color(0.24, 0.17, 0.23)]
const MAP_WOOD: = [Color(0.72, 0.5, 0.28), Color(0.7, 0.52, 0.3), Color(0.44, 0.4, 0.46)]
const SOIL_TILE: = Vector2i(760, 640)
const SOIL_OFF: = Vector2(47.5, 40.0)
const GRASS_TILE: = Vector2i(440, 440)
const HUD_SZ: = Vector2(1280, 644)
const LOD_N: = 70

var sim: Sim
var plan: = {}
var night: = {}
var night_i: = 0
var dawn_t: = -1.0
var canvas: Control
var hud: Control
var ci: CanvasItem
var font: Font
var anim: = 0.0
var robot: = false
var time_scale: = 1.0
var cam: = Vector2.ZERO
var shake: = 0.0
var joy_on: = false
var joy_o: = Vector2.ZERO
var joy_p: = Vector2.ZERO
var banner: = ""
var banner2: = ""
var banner_t: = 0.0
var end_t: = -1.0
var phase: = "intro"
var hot: = -1
var card_rects: Array = []
var sb_card: StyleBoxFlat
var sb_panel: StyleBoxFlat
var sb_slot: StyleBoxFlat
var sb_hot: StyleBoxFlat
var sb_new: StyleBoxFlat
var sb_top: = {}
var tex_soil: Texture2D
var tex_grass: Texture2D
var tex_dark: Texture2D
var tile_vps: Array = []
var tile_map: = 0
var intro: Control
var unit: = PackedVector2Array()
var drawn_simple: = 0
var new_medals: = 0
var hero_lv_: = 1


func hero_id() -> String:
	var rh: = String(run_hero().get("id", ""))
	if Sim.HERO_START.has(rh):
		return rh
	var h: = equipped("heroi")
	return h if HEROES.has(h) and has_item(h) else "espantalho"


func perks() -> Array:
	var out: = []
	for id: String in PERKS:
		if has_item(id):
			out.append(id)
	return out


# Equipados na partida: {gear_id: nível} (ctx.run.gear).
func run_gear() -> Dictionary:
	var out: = {}
	var g: Variant = run_ctx().get("gear", [])
	if g is Array:
		for e: Variant in g:
			if e is Dictionary:
				out[String(e.get("id", ""))] = int(e.get("level", 0))
	return out


func build() -> void :
	var rc: = run_ctx()
	var seed: = int(rc.get("seed", ctx.get("seed", 7)))
	var preview: bool = ctx.get("preview", false)
	plan = PL.plan(seed, pimenta(), int(rc.get("minutes_target", 5)), preview)
	sim = Sim.new(seed, 1.0)
	var hid: = hero_id()
	hero_lv_ = maxi(1, hero_level()) if not run_hero().is_empty() else 1
	var stats: Dictionary = run_hero().get("stats", {}) if run_hero().get("stats") is Dictionary else {}
	var pw: Array = []
	var rp: Variant = run_hero().get("powers", [])
	if rp is Array:
		pw = (rp as Array).duplicate()
	sim.setup_hero(hid, stats, pw, run_gear(), perks(), pimenta(), hero_lv_)
	night_i = 0
	night = plan["nights"][0]
	sim.start_night(night)
	font = L.font(800)
	for k in 20:
		unit.append(Vector2(cos(TAU * k / 20.0), sin(TAU * k / 20.0)))
	sb_card = Ui.sbox(Ui.PAPER, INK, 22, 4)
	sb_panel = Ui.sbox(Color(0.2, 0.12, 0.08, 0.82), INK, 14, 3)
	sb_slot = Ui.sbox(Color(1.0, 0.96, 0.84, 0.92), INK, 12, 3)
	sb_hot = Ui.sbox(Ui.GOLD, Ui.GOLD.darkened(0.3), 28, 0)
	sb_new = Ui.sbox(Ui.RED, Ui.RED.darkened(0.4), 12, 2)
	for id: String in UPG:
		var col: Color = UPG[id]["col"]
		sb_top[id] = Ui.sbox(col.lerp(WHITE, 0.45), col.darkened(0.35), 16, 3)
	_tiles()
	tex_dark = _dark_tex()
	canvas = Control.new()
	canvas.name = "sob_world"
	canvas.mouse_filter = Control.MOUSE_FILTER_STOP
	canvas.clip_contents = true
	canvas.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	canvas.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	canvas.size = body.size
	canvas.draw.connect(_paint)
	canvas.gui_input.connect(_input_board)
	body.add_child(canvas)
	hud = add_layer(_paint_hud, true)
	hud.name = "sob_hud"
	_fit()
	_title()
	if preview:
		_start()
	else:
		_intro_card()
	set_process(true)


func _title() -> void :
	set_title("%s · %s" % [PL.night_label(night), String(night.get("name", ""))])


# chão do mapa da noite (refeito quando a noite troca de mapa)
func _tiles() -> void :
	for vp: Variant in tile_vps:
		if is_instance_valid(vp):
			(vp as Node).queue_free()
	tile_vps.clear()
	tile_map = sim.map
	tex_soil = _render_tile(SOIL_TILE, _paint_soil_tile)
	tex_grass = _render_tile(GRASS_TILE, _paint_grass_tile)


func _fit() -> void :
	var k: = maxf(body.scale.x, 0.001)
	var p: = - body.position / k
	var s: = size / k if size.x > 1.0 else body.size
	if size.x <= 1.0:
		p = Vector2.ZERO
	if canvas.position != p:
		canvas.position = p
	if canvas.size != s:
		canvas.size = s



func _render_tile(sz: Vector2i, paint: Callable) -> Texture2D:
	var vp: = SubViewport.new()
	vp.size = sz
	vp.disable_3d = true
	vp.transparent_bg = false
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	var c: = Control.new()
	c.size = Vector2(sz)
	c.draw.connect( func() -> void : paint.call(c))
	vp.add_child(c)
	add_child(vp)
	tile_vps.append(vp)
	return vp.get_texture()


func _dark_tex() -> Texture2D:
	var g: = Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.55, 1.0])
	g.colors = PackedColorArray([Color(DARK, 0.0), Color(DARK, 0.35), DARK])
	var gt: = GradientTexture2D.new()
	gt.gradient = g
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.5)
	gt.fill_to = Vector2(0.5, 0.0)
	gt.width = 256
	gt.height = 256
	return gt



func _intro_card() -> void :
	phase = "intro"
	intro = PanelContainer.new()
	intro.name = "sob_intro"
	intro.add_theme_stylebox_override("panel", sb_card)
	intro.mouse_filter = Control.MOUSE_FILTER_STOP
	body.add_child(intro)
	var v: = VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	intro.add_child(v)
	var t: = Ui.label("Desafio do Dia" if is_daily() else "Partida sorteada", 32, Ui.WOOD.darkened(0.35), 800)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t)
	var hname: = String(hero_def(sim.hero)["name"])
	var sub: = Ui.label("%s nível %d · %d noites · chefe final: %s" % [hname, hero_lv_, (plan["nights"] as Array).size(),
		PL.boss_name(int(plan["final"]))], 18, INK.lightened(0.3), 700)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(sub)
	v.add_child(_plan_strip())
	for line: Array in [[PL.goal_text(night), 24, INK], [String(PL.MOD_TEXT.get(sim.mod, "")), 19, Color(0.45, 0.2, 0.55)],
			["Vença o chefe final para ganhar a partida!", 16, Color(0.5, 0.36, 0.2)]]:
		if String(line[0]) == "":
			continue
		var l: = Ui.label(String(line[0]), int(line[1]), line[2], 800)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size = Vector2(620, 0)
		v.add_child(l)
	var go: = Ui.button("Jogar!", Ui.GREEN, 26)
	go.name = "btn_sob_play"
	go.custom_minimum_size = Vector2(220, 58)
	go.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	go.pressed.connect(_start)
	v.add_child(go)
	intro.size = intro.get_combined_minimum_size()
	intro.position = ((HUD_SZ - intro.size) * 0.5).floor()


# Trilha da partida: uma ficha por noite (cor do mapa), chefes com o retrato.
func _plan_strip() -> Control:
	var nights: Array = plan["nights"]
	var strip: = Control.new()
	strip.name = "sob_plano"
	var w: = 104.0
	strip.custom_minimum_size = Vector2(maxf(620.0, nights.size() * (w + 8.0)), 120)
	strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	strip.draw.connect( func() -> void :
		ci = strip
		var x0: = (strip.size.x - nights.size() * (w + 8.0) + 8.0) * 0.5
		for i in nights.size():
			var nt: Dictionary = nights[i]
			var r: = Rect2(x0 + i * (w + 8.0), 4, w, 108)
			var m: = int(nt["map"])
			var boss: bool = nt["goal"] == "chefe"
			var bg: Color = (MAP_GRASS[m] as Color).darkened(0.15)
			if bool(nt.get("final", false)):
				bg = Color(0.55, 0.15, 0.15)
			ci.draw_style_box(flat_cached(bg, 14), r)
			ci.draw_style_box(sbox_cached(Color(0, 0, 0, 0), INK, 14, 3), r)
			if i < nights.size() - 1:
				ci.draw_line(Vector2(r.end.x, r.get_center().y), Vector2(r.end.x + 8, r.get_center().y), INK, 4.0)
			if boss:
				var k: int = nt["boss"]
				var sc: = 0.42
				_base = Transform2D(0.0, Vector2(sc, sc), 0.0, r.get_center() + Vector2(0, -12))
				_xf(Vector2.ZERO)
				_pest(k, Vector2.ZERO, 1.0, 0.0, Vector2.RIGHT, k, true)
				_base = Transform2D.IDENTITY
				_xf(Vector2.ZERO)
			else:
				_goal_icon(String(nt["goal"]), r.get_center() + Vector2(0, -14))
				if String(nt["mod"]) != "":
					_txt(String(PL.MOD_SHORT[nt["mod"]]), r.get_center().x, r.position.y + 72, 13, Color(1, 0.9, 1), 4, INK, w)
			_txt(PL.night_label(nt), r.get_center().x, r.end.y - 10, 16, WHITE, 5, INK, w))
	return strip


# transformação de desenho relativa a _base (retratos pequenos usam _base)
var _base: = Transform2D.IDENTITY


func _xf(p: Vector2, rot: = 0.0, sc: = Vector2.ONE) -> void:
	ci.draw_set_transform_matrix(_base * Transform2D(rot, sc, 0.0, p))


func _goal_icon(goal_: String, c: Vector2) -> void :
	match goal_:
		"derrote":
			_crow(c, 1.1, 1.0, anim, 0.0, Vector2.RIGHT, false)
		"proteja":
			_disc(c + Vector2(-10, 4), 11.0, Color(0.55, 0.85, 0.35), 2.5)
			_disc(c + Vector2(10, 4), 11.0, Color(0.55, 0.85, 0.35), 2.5)
			_disc(c + Vector2(0, -8), 11.0, Color(0.62, 0.9, 0.4), 2.5)
		_:
			# lua da noite
			_disc(c, 18.0, Color(1, 0.95, 0.7), 2.5)
			ci.draw_circle(c + Vector2(8, -5), 15.0, Color(0.2, 0.25, 0.35))


func _start() -> void :
	if phase == "play" or done:
		return
	phase = "play"
	if intro:
		intro.queue_free()
		intro = null
	_goal_say()


func _goal_say() -> void :
	match sim.goal:
		"derrote":
			_say("Derrote %d pragas!" % sim.goal_n)
		"proteja":
			_say("Proteja a plantação!")
		"chefe":
			_say("Prepare-se: %s vem aí!" % PL.boss_name(sim.boss_kind, true))
		_:
			_say("Aguente até amanhecer!")


func _process(d: float) -> void :
	if done:
		return
	anim += d
	banner_t = maxf(0.0, banner_t - d)
	shake = maxf(0.0, shake - d)
	_fit()
	sim.view = canvas.size * 0.5
	if end_t >= 0.0:
		end_t -= d
		if end_t < 0.0:
			_end()
		canvas.queue_redraw()
		return
	if dawn_t >= 0.0:
		dawn_t -= d
		if dawn_t < 0.0:
			_next_night()
		canvas.queue_redraw()
		return
	if phase == "play" and sim.choices.is_empty():
		if robot:
			sim.move = robot_dir(sim)
		elif joy_on:
			sim.move = ((joy_p - joy_o) / 60.0).limit_length(1.0)
		else:
			var k: = Vector2(int(Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT)) - int(Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT)),
				int(Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN)) - int(Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP)))
			sim.move = k.normalized()
		var left: = minf(d, 0.1) * time_scale
		while left > 0.0001 and sim.choices.is_empty() and not sim.over:
			var h: = minf(left, 1.0 / 30.0)
			sim.step(h)
			left -= h
		for n: String in sim.news:
			match n:
				"chefe":
					_say("%s chegou!" % PL.boss_name(sim.boss_kind))
				"terremoto":
					shake = 0.45
				"escuro":
					_say("O Espantalho Sombrio apagou a luz!")
				"revive":
					_say("A Pena da Fênix te levantou!")
		sim.news.clear()
		if sim.over:
			var last: = night_i >= (plan["nights"] as Array).size() - 1
			if sim.won and not last:
				_say("Chefe espantado!" if sim.goal == "chefe" else "Amanheceu! Noite vencida!")
				var nx: Dictionary = plan["nights"][night_i + 1]
				banner2 = "Agora: %s · %s" % [PL.night_label(nx), String(nx["name"])]
				dawn_t = 1.2 if robot else 2.6
			else:
				var res: = almanac_add(progress().get("meta", {}).get("alm", {}), sim.kills_by)
				new_medals = int(res[1])
				var msg: = ""
				if sim.won:
					msg = "%s derrotad%s! Vitória!" % [PL.boss_name(sim.boss_kind), "a" if sim.boss_kind in PL.BOSS_FEM else "o"]
				else:
					msg = String({"tempo": "Acabou o tempo!", "plantacao": "Comeram a plantação!"}.get(sim.why, "O herói caiu!"))
				_say(msg)
				banner2 = ""
				end_t = 1.8
	cam = sim.pos
	var half: = canvas.size * 0.5
	cam.x = clampf(cam.x, ARENA.position.x - 90.0 + half.x, ARENA.end.x + 90.0 - half.x) if half.x * 2.0 < ARENA.size.x + 180.0 else 0.0
	cam.y = clampf(cam.y, ARENA.position.y - 90.0 + half.y, ARENA.end.y + 90.0 - half.y) if half.y * 2.0 < ARENA.size.y + 180.0 else 0.0
	if shake > 0.0:
		cam += Vector2(sin(anim * 61.0), cos(anim * 47.0)) * shake * 14.0
	canvas.queue_redraw()


func _next_night() -> void :
	night_i += 1
	night = plan["nights"][night_i]
	sim.start_night(night)
	if sim.map != tile_map:
		_tiles()
	banner2 = ""
	_title()
	_goal_say()


func _say(s: String) -> void :
	banner = s
	banner_t = 2.4


# nomes dos chefes vencidos (ids de BOSS_NAMES) para finish(..., {bosses})
func bosses_won() -> Array:
	var out: = []
	for k: int in sim.bosses_dead:
		out.append(String(Sim.BOSS_IDS[k]))
	return out


func _end() -> void :
	var won: = sim.won and night_i >= (plan["nights"] as Array).size() - 1
	var bs: = bosses_won()
	var stars: = sim.run_stars() if won else 0
	var rw: = rewards_for(sim.kills, sim.total_clock, won, sim.nights_won, bs.size())
	var sc: = score_for(sim.kills, sim.total_clock, won, stars, bs.size())
	var meta: Dictionary = progress().get("meta", {})
	var res: = almanac_add(meta.get("alm", {}), sim.kills_by)
	var pm: = {"alm": res[0]}
	var col: = []
	for k: int in sim.kills_by:
		col.append("praga_%d" % k)
	var stats: = {"pragas": sim.kills, "noites": sim.nights_won, "chefe_final": 1 if won else 0, "nivel": sim.level}
	if ctx.get("preview", false):
		pm = {}
		col = []
	finish(won, rw, sc, {"stars": stars, "tickets": int(res[1]), "progress_meta": pm, "bosses": bs, "col": col, "stats": stats, "time": sim.total_clock})


func pick(i: int) -> void :
	if sim.choices.is_empty():
		return
	sim.choose(i)
	hot = -1
	sim.add_fx(sim.pos, 0.6, 3, 70.0)
	canvas.queue_redraw()


func _input_board(ev: InputEvent) -> void :
	if done or robot or phase != "play":
		return
	if ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT:
		if not sim.choices.is_empty():
			if ev.pressed:
				var hp_: Vector2 = ev.position + canvas.position
				for i in card_rects.size():
					if (card_rects[i] as Rect2).has_point(hp_):
						pick(i)
						return
			return
		joy_on = ev.pressed
		joy_o = ev.position
		joy_p = ev.position
		if not ev.pressed:
			sim.move = Vector2.ZERO
	elif ev is InputEventMouseMotion and joy_on:
		joy_p = ev.position
		if (joy_p - joy_o).length() > 90.0:
			joy_o = joy_p - (joy_p - joy_o).normalized() * 90.0


func autoplay() -> void :
	robot = true
	var preview: bool = ctx.get("preview", false)
	sim.pace = PREVIEW_PACE if preview else DEMO_PACE
	time_scale = 1.0 if preview else 3.0
	await wait(0.4)
	if phase == "intro":
		await wait(0.9)
		_start()
	while not done:
		await get_tree().process_frame
		if done:
			break
		if not sim.choices.is_empty() and end_t < 0.0:
			await wait(0.3 if preview else 0.15)
			hot = robot_pick(sim)
			await wait(0.25 if preview else 0.12)
			pick(hot)


func _w2s(p: Vector2) -> Vector2:
	return p - cam + canvas.size * 0.5


func _txt(s: String, cx: float, y: float, sz: int, col: Color, outline: = 0, ocol: = INK, w: = 900.0) -> void :
	var p: = Vector2(cx - w * 0.5, y)
	if outline > 0:
		ci.draw_string_outline(font, p, s, HORIZONTAL_ALIGNMENT_CENTER, w, sz, outline, ocol)
	ci.draw_string(font, p, s, HORIZONTAL_ALIGNMENT_CENTER, w, sz, col)



func _ell(c: Vector2, rx: float, ry: float, col: Color, line: = 0.0) -> void :
	var pts: = PackedVector2Array()
	pts.resize(unit.size())
	for k in unit.size():
		pts[k] = c + Vector2(unit[k].x * rx, unit[k].y * ry)
	ci.draw_colored_polygon(pts, col)
	if line > 0.0:
		pts.append(pts[0])
		ci.draw_polyline(pts, INK, line, true)


func _disc(c: Vector2, r: float, col: Color, line: = 2.5) -> void :
	ci.draw_circle(c, r, col)
	if line > 0.0:
		ci.draw_arc(c, r, 0.0, TAU, 24, INK, line, true)


func _eye(c: Vector2, r: float, look: Vector2) -> void :
	ci.draw_circle(c, r, WHITE)
	ci.draw_arc(c, r, 0.0, TAU, 16, INK, maxf(1.5, r * 0.28), true)
	ci.draw_circle(c + look * r * 0.4, r * 0.5, INK)
	ci.draw_circle(c + look * r * 0.4 + Vector2( - r * 0.18, - r * 0.2), r * 0.16, WHITE)


static func _hash(x: int, y: int) -> int:
	var h: = (x * 73856093) ^ (y * 19349663)
	return absi(h) % 1000


func _tint(c: Color, fl: float) -> Color:
	return c.lerp(WHITE, fl * 0.8) if fl > 0.0 else c


func _post(p: Vector2, wood: Color) -> void :
	var r: = Rect2(p + Vector2(-6, -24), Vector2(12, 34))
	ci.draw_rect(r.grow(2.5), INK)
	ci.draw_rect(r, wood)
	ci.draw_colored_polygon(PackedVector2Array([p + Vector2(-8.5, -24), p + Vector2(0, -33), p + Vector2(8.5, -24)]), INK)
	ci.draw_colored_polygon(PackedVector2Array([p + Vector2(-6, -24), p + Vector2(0, -30), p + Vector2(6, -24)]), wood.lightened(0.15))



func _paint_soil_tile(c: Control) -> void :
	ci = c
	var m: = tile_map
	var w: = float(SOIL_TILE.x)
	ci.draw_rect(Rect2(Vector2.ZERO, Vector2(SOIL_TILE)), MAP_SOIL[m])
	for row in 8:
		var y: = 40.0 + row * 80.0
		ci.draw_rect(Rect2(0, y - 14.0, w, 28.0), MAP_FURROW[m])
		ci.draw_rect(Rect2(0, y + 10.0, w, 4.0), (MAP_SOIL[m] as Color).lightened(0.12))
	for row in 8:
		for col in 8:
			var h: = _hash(col + m * 13, row + m * 7)
			if h % 5 == 0:
				continue
			var s: = Vector2(47.5 + col * 95.0 + (h % 20) - 10.0, 40.0 + row * 80.0)
			match m:
				0:
					if h % 3 == 0:
						_disc(s + Vector2(0, -4), 9.0, Color(0.55, 0.82, 0.35), 2.0)
						ci.draw_arc(s + Vector2(0, -4), 5.0, 0.4, 2.6, 8, Color(0.36, 0.6, 0.22), 2.0)
					else:
						var lc: = Color(0.3, 0.66, 0.24)
						ci.draw_line(s, s + Vector2(-7, -12), lc, 4.0)
						ci.draw_line(s, s + Vector2(0, -15), lc, 4.0)
						ci.draw_line(s, s + Vector2(7, -12), lc, 4.0)
						ci.draw_circle(s + Vector2(0, 2), 4.0, Color(0.98, 0.55, 0.15))
				1:

					var g: = Color(0.34, 0.62, 0.2)
					ci.draw_line(s + Vector2(0, 4), s + Vector2(0, -34), INK, 6.0)
					ci.draw_line(s + Vector2(0, 4), s + Vector2(0, -33), g, 3.5)
					for k in 3:
						var y: = -6.0 - k * 9.0
						var sx: = -1.0 if (k + h) % 2 == 0 else 1.0
						ci.draw_polyline(PackedVector2Array([s + Vector2(0, y), s + Vector2(sx * 10, y - 6), s + Vector2(sx * 18, y + 1)]), INK, 5.0)
						ci.draw_polyline(PackedVector2Array([s + Vector2(0, y), s + Vector2(sx * 10, y - 6), s + Vector2(sx * 17, y + 1)]), g.lightened(0.1), 2.5)
					if h % 2 == 0:
						var cob: = s + Vector2(5, -18)
						_ell(cob, 4.5, 8.0, Color(1.0, 0.84, 0.25), 2.0)
					ci.draw_line(s + Vector2(0, -34), s + Vector2(-4, -40), Color(0.95, 0.85, 0.5), 2.0)
					ci.draw_line(s + Vector2(0, -34), s + Vector2(4, -41), Color(0.95, 0.85, 0.5), 2.0)
				2:
					if h % 3 == 0:

						var o: = Color(0.95, 0.5, 0.12)
						_ell(s + Vector2(0, -6), 12.0, 9.0, o, 2.5)
						ci.draw_arc(s + Vector2(0, -6), 6.0, -1.2, 1.2, 6, o.darkened(0.3), 2.0)
						ci.draw_arc(s + Vector2(0, -6), 6.0, PI - 1.2, PI + 1.2, 6, o.darkened(0.3), 2.0)
						ci.draw_line(s + Vector2(0, -14), s + Vector2(3, -20), Color(0.3, 0.45, 0.2), 3.5)
					else:

						var g: = Color(0.3, 0.48, 0.26)
						ci.draw_arc(s + Vector2(-6, -4), 8.0, PI, TAU, 8, g, 3.0)
						ci.draw_arc(s + Vector2(8, -4), 6.0, 0.0, PI, 8, g, 3.0)
						_disc(s + Vector2(-12, -6), 4.0, g.lightened(0.15), 1.5)
						_disc(s + Vector2(13, -2), 3.5, g.lightened(0.15), 1.5)


func _paint_grass_tile(c: Control) -> void :
	ci = c
	var m: = tile_map
	var base: Color = MAP_GRASS[m]
	ci.draw_rect(Rect2(Vector2.ZERO, Vector2(GRASS_TILE)), base)
	for gy in 4:
		for gx in 4:
			var h: = _hash(gx + 40 + m * 5, gy + 80)
			var s: = Vector2(gx * 110 + 20 + h % 70, gy * 110 + 25 + (h / 7) % 70)
			var col: = base.darkened(0.2)
			ci.draw_line(s, s + Vector2(-6, -12), col, 3.0)
			ci.draw_line(s, s + Vector2(0, -15), col, 3.0)
			ci.draw_line(s, s + Vector2(6, -11), col, 3.0)
			if m == 1:
				ci.draw_line(s + Vector2(12, 4), s + Vector2(14, -14), base.darkened(0.3), 2.5)
				_ell(s + Vector2(14, -16), 2.5, 5.0, Color(0.95, 0.8, 0.35))
			if h % 9 == 0:
				var fc: Color = [Color(1, 0.95, 0.5), Color(0.92, 0.3, 0.25), Color(0.65, 0.5, 0.9)][m]
				_disc(s + Vector2(0, -16), 4.0, fc, 1.5)
			if m == 2 and h % 4 == 1:

				var p: = s + Vector2(24, -4)
				ci.draw_line(p + Vector2(0, 6), p + Vector2(1, -14), INK, 6.0)
				ci.draw_line(p + Vector2(-6, -7), p + Vector2(7, -8), INK, 6.0)
				ci.draw_line(p + Vector2(0, 5), p + Vector2(1, -13), Color(0.55, 0.52, 0.56), 3.0)
				ci.draw_line(p + Vector2(-5, -7), p + Vector2(6, -8), Color(0.55, 0.52, 0.56), 3.0)



func _paint() -> void :
	ci = canvas
	var sz: = canvas.size
	var view: = Rect2(cam - sz * 0.5, sz)
	var vg: = view.grow(60.0)
	_ground(view)
	_props(view)
	if sim.crop_on:
		_crop_patch(_w2s(sim.crop_pos))
	_fence_ring()
	_puddles(vg)
	_gems(vg)
	_mines(vg)
	var lit: = sim.light_r + 60.0
	for i in sim.e_pos.size():
		var k: int = sim.e_kind[i]
		if (k == 3 and sim.e_t[i] < 0.0) and vg.has_point(sim.e_pos[i]):
			_mound(_w2s(sim.e_pos[i]), sim.e_t[i])
		elif k == 7 and fmod(sim.e_t[i], 7.0) < 3.8:
			_big_mound(_w2s(sim.e_pos[i]), fmod(sim.e_t[i], 7.0))
		elif (k == 12 or k == 16) and vg.has_point(sim.e_pos[i]):
			_charge_warn(i)
		elif k == 15 and vg.has_point(sim.e_pos[i]):
			_leap_warn(i)
	_spray()
	_flames()
	var n_vis: = 0
	for i in sim.e_pos.size():
		if vg.has_point(sim.e_pos[i]):
			n_vis += 1
	var lod: = n_vis > LOD_N
	drawn_simple = 0
	for i in sim.e_pos.size():
		var p: Vector2 = sim.e_pos[i]
		var k: int = sim.e_kind[i]
		if not vg.has_point(p) or (k == 3 and sim.e_t[i] < 0.0) or (k == 7 and fmod(sim.e_t[i], 7.0) < 3.8):
			continue
		var dl: = (p - sim.pos).length()
		if sim.light_r > 0.0 and dl > lit and not is_boss(k):
			continue
		var fl: float = sim.e_flash[i] / 0.12
		var s: = _w2s(p)
		if lod and dl > 300.0 and not is_boss(k):
			_pest_simple(k, s, fl)
			drawn_simple += 1
			continue
		var look: = (sim.pos - p).normalized()
		_pest(k, s, sim.e_t[i], fl, look, i, false, sim.alive(i) or k != 6, sim.e_hp[i] < sim.e_max[i] * 0.5)
		if sim.e_burn[i] > 0.0:
			_burn_mark(s + Vector2(0, - K_R[k] * 0.6), K_R[k])
		if sim.e_stun[i] > 0.0:
			_stun_mark(s + Vector2(0, - K_R[k] - 14.0), i)
	_seeds(vg)
	_hero(_w2s(sim.pos))
	_forks()
	_shots(vg)
	_effects()
	if sim.map == 2:
		_fog()
	if sim.light_r > 0.0:
		_darkness()
	_boss_arrows(view)


func _puddles(view: Rect2) -> void :
	for i in sim.h_pos.size():
		var p: Vector2 = sim.h_pos[i]
		if not view.has_point(p):
			continue
		var s: = _w2s(p)
		var a: = clampf(sim.h_life[i], 0.0, 1.0)
		_ell(s, 30.0, 14.0, Color(0.55, 0.9, 0.2, 0.45 * a))
		_ell(s + Vector2(-6, -2), 16.0, 7.0, Color(0.75, 1.0, 0.35, 0.5 * a))
		var bub: = fmod(anim * 2.0 + i * 0.37, 1.0)
		ci.draw_arc(s + Vector2(8, -2 - bub * 6.0), 3.0 + bub * 2.0, 0.0, TAU, 8, Color(0.85, 1.0, 0.5, a * (1.0 - bub)), 1.5)


func _mines(view: Rect2) -> void :
	for i in sim.p_pos.size():
		if sim.p_kind[i] != 5 or sim.p_life[i] <= 0.0 or not view.has_point(sim.p_pos[i]):
			continue
		var s: = _w2s(sim.p_pos[i])
		var blink: = sim.p_life[i] < 2.0 and fmod(anim, 0.3) < 0.15
		_ell(s + Vector2(0, 10), 11.0, 4.0, Color(0, 0, 0, 0.25))
		if blink:
			_glow(s, 26.0, Color(1, 0.25, 0.15), 0.7)
		_xf(s, sin(anim * 3.0 + i) * 0.12, Vector2(1.0, 1.0))
		_egg(Vector2.ZERO, 9.0, Color(1, 0.45, 0.35) if blink else Color(1.0, 0.96, 0.86))
		# pavio aceso
		ci.draw_line(Vector2(0, -12), Vector2(4, -19), INK, 4.0)
		ci.draw_line(Vector2(0, -12), Vector2(4, -19), Color(0.6, 0.45, 0.3), 2.0)
		_xf(Vector2.ZERO)
		var tip: = s + Vector2(4, -19)
		for q in 4:
			var h: = _hash(q + i * 7, int(anim * 24.0))
			var o: = Vector2((h % 13) - 6.0, - (h / 13 % 9)) * 0.9
			ci.draw_circle(tip + o, 1.5 + (h % 3), Color(1.0, 0.55 + (h % 40) / 100.0, 0.15))
		ci.draw_circle(tip, 2.5, Color(1, 1, 0.8))


# ovo com contorno grosso, pintinhas e brilho (centro em c)
func _egg(c: Vector2, r: float, col: Color) -> void :
	_ell(c, r * 0.95 + 2.5, r * 1.22 + 2.5, INK)
	_ell(c, r * 0.95, r * 1.22, col)
	_ell(c + Vector2(r * 0.15, r * 0.35), r * 0.7, r * 0.75, col.darkened(0.1))
	ci.draw_circle(c + Vector2(r * 0.35, - r * 0.1), r * 0.12, Color(0.75, 0.6, 0.45, 0.8))
	ci.draw_circle(c + Vector2( - r * 0.1, r * 0.5), r * 0.1, Color(0.75, 0.6, 0.45, 0.8))
	_ell(c + Vector2( - r * 0.38, - r * 0.5), r * 0.2, r * 0.32, Color(1, 1, 1, 0.95))


func _charge_warn(i: int) -> void :
	var k: int = sim.e_kind[i]
	var per: = 4.2
	var a0: = 2.6
	var a1: = 3.2
	if k == 16:
		per = 2.7 if sim.e_hp[i] < sim.e_max[i] * 0.5 else 3.6
		a0 = per - 2.2
		a1 = per - 1.4
	var ph: = fmod(maxf(sim.e_t[i], 0.0), per)
	if ph < a0 or ph >= a1:
		return
	var s: = _w2s(sim.e_pos[i])
	var d: Vector2 = (sim.pos - sim.e_pos[i]).normalized()
	var ln: = 330.0 if k == 12 else 560.0
	var w: float = K_R[k] * 1.6
	var blink: = 0.35 + 0.35 * float(fmod(anim, 0.2) < 0.1)
	var side: Vector2 = Vector2( - d.y, d.x) * w * 0.5
	ci.draw_colored_polygon(PackedVector2Array([s + side, s + side + d * ln, s - side + d * ln, s - side]), Color(1, 0.2, 0.15, blink * 0.5))
	ci.draw_line(s, s + d * ln, Color(1, 0.3, 0.2, blink), 3.0)


func _leap_warn(i: int) -> void :
	var ph: = fmod(sim.e_t[i], 6.0)
	if ph < 3.4 or ph >= 4.2:
		return
	var c: = _w2s(sim.e_aux[i])
	var u: = (ph - 3.4) / 0.8
	ci.draw_circle(c, 140.0, Color(1, 0.25, 0.15, 0.12 + 0.12 * u))
	ci.draw_arc(c, 140.0, 0.0, TAU, 40, Color(1, 0.3, 0.2, 0.8), 4.0, true)
	ci.draw_arc(c, 140.0 * u, 0.0, TAU, 40, Color(1, 0.5, 0.3, 0.7), 3.0, true)


func _burn_mark(s: Vector2, r: float) -> void :
	for q in 3:
		var x: = (q - 1) * r * 0.45
		var h: = 10.0 + 6.0 * sin(anim * 14.0 + q * 2.0)
		ci.draw_colored_polygon(PackedVector2Array([s + Vector2(x - 5, 2), s + Vector2(x, - h), s + Vector2(x + 5, 2)]), Color(1, 0.45, 0.1, 0.85))
		ci.draw_colored_polygon(PackedVector2Array([s + Vector2(x - 2.5, 2), s + Vector2(x, - h * 0.55), s + Vector2(x + 2.5, 2)]), Color(1, 0.9, 0.3, 0.9))


func _stun_mark(s: Vector2, i: int) -> void :
	for q in 3:
		var a: = anim * 5.0 + q * TAU / 3.0 + i
		var p: = s + Vector2(cos(a) * 13.0, sin(a) * 4.0)
		_star(p, 5.0, true, false)


# jato da Pimenta Lança-Chamas
func _flames() -> void :
	var nb: = sim.pim_beams()
	if nb <= 0:
		return
	var c: = _w2s(sim.pos)
	var ln: = sim.pim_len()
	for b in nb:
		var dir: = Vector2.RIGHT.rotated(sim.pim_a + TAU * b / nb)
		var side: = Vector2( - dir.y, dir.x)
		var pts: = PackedVector2Array([c + side * 6.0, c + dir * ln + side * 24.0, c + dir * (ln + 16.0), c + dir * ln - side * 24.0, c - side * 6.0])
		ci.draw_colored_polygon(pts, Color(1.0, 0.3, 0.05, 0.22))
		var core: = PackedVector2Array([c + side * 3.0, c + dir * ln * 0.85 + side * 10.0, c + dir * ln * 0.95, c + dir * ln * 0.85 - side * 10.0, c - side * 3.0])
		ci.draw_colored_polygon(core, Color(1.0, 0.85, 0.3, 0.3))
		for q in 16:
			var u: = fmod(anim * 3.2 + q * 0.0625, 1.0)
			var p: = c + dir * ln * u + side * sin(q * 2.3 + anim * 9.0) * 14.0 * u
			_flame_puff(p, 5.0 + 11.0 * u, u)
		var m: = c + dir * 20.0
		_ell(m, 11.0, 7.0, INK)
		_ell(m, 9.0, 5.5, Color(0.9, 0.12, 0.08))
		ci.draw_line(m - dir * 9.0, m - dir * 14.0, Color(0.3, 0.6, 0.2), 3.0)
		ci.draw_circle(m + Vector2(-3, -2), 1.8, Color(1, 0.7, 0.6))


func _ground(view: Rect2) -> void :
	var sz: = canvas.size
	ci.draw_rect(Rect2(Vector2.ZERO, sz), MAP_GRASS[sim.map])
	var chao: = SPR.tex("sobrevivente", CHAO_IA[sim.map])
	if chao != null:
		ci.draw_texture_rect_region(chao, Rect2(Vector2.ZERO, sz), Rect2(view.position / CHAO_ESC, sz / CHAO_ESC), Color(0.62, 0.66, 0.6))
		var ca: = ARENA.intersection(view)
		if ca.size.x > 0.0 and ca.size.y > 0.0:
			ci.draw_texture_rect_region(chao, Rect2(_w2s(ca.position), ca.size), Rect2(ca.position / CHAO_ESC, ca.size / CHAO_ESC))
		return
	else:
		ci.draw_texture_rect_region(tex_grass, Rect2(Vector2.ZERO, sz), Rect2(view.position, sz))
	var a: = ARENA.intersection(view)
	if a.size.x <= 0.0 or a.size.y <= 0.0:
		return
	ci.draw_texture_rect_region(tex_soil, Rect2(_w2s(a.position), a.size), Rect2(a.position + SOIL_OFF, a.size))



const CHAO_IA: = ["chao_horta", "chao_milharal", "chao_cemiterio"]
const CHAO_ESC: = 2.0
const HERO_IA_ESC: = 1.65
const GEM: = [Vector2(0, -1.35), Vector2(0.88, -0.45), Vector2(0.75, 0.55), Vector2(0, 1.15), Vector2(-0.75, 0.55), Vector2(-0.88, -0.45)]
const KERNEL: = [Vector2(8, 0), Vector2(3, -5.5), Vector2(-4.5, -5), Vector2(-7, 0), Vector2(-4.5, 5), Vector2(3, 5.5)]
const KERNEL_OUT: = [Vector2(11, 0), Vector2(4, -8), Vector2(-6, -7.5), Vector2(-9.5, 0), Vector2(-6, 7.5), Vector2(4, 8)]
const FEATHER: = [Vector2(12, 0), Vector2(4, -4.5), Vector2(-6, -5), Vector2(-12, -1.5), Vector2(-9, 0), Vector2(-12, 2), Vector2(-6, 5), Vector2(4, 4.5)]
const FEATHER_OUT: = [Vector2(15, 0), Vector2(5, -6.5), Vector2(-7, -7), Vector2(-15, -2.5), Vector2(-12, 0), Vector2(-15, 3), Vector2(-7, 7), Vector2(5, 6.5)]
# props IA por mapa: [sprite, altura]
const PROP_IA: = [[["prop_5", 80.0], ["prop_1", 64.0], ["prop_8", 66.0], ["prop_7", 46.0]],
	[["prop_0", 120.0], ["prop_6", 70.0], ["prop_3", 64.0], ["prop_0", 110.0]],
	[["prop_2", 84.0], ["prop_4", 70.0], ["prop_3", 64.0], ["prop_2", 76.0]]]


func _props(view: Rect2) -> void :
	var cell: = 300.0
	var x0: = int(floorf(view.position.x / cell)) - 1
	var y0: = int(floorf(view.position.y / cell)) - 1
	var x1: = int(floorf(view.end.x / cell)) + 1
	var y1: = int(floorf(view.end.y / cell)) + 1
	var out: = ARENA.grow(90.0)
	for cy in range(y0, y1 + 1):
		for cx in range(x0, x1 + 1):
			var h: = _hash(cx + 31, cy + 57)
			if h % 3 == 0:
				continue
			var p: = Vector2(cx * cell + 60 + h % 180, cy * cell + 60 + (h / 7) % 180)
			if out.has_point(p) or not view.grow(120.0).has_point(p):
				continue
			var s: = _w2s(p)
			var alt: = (h / 3) % 2 == 0
			var pi: Array = PROP_IA[sim.map][(h / 3) % 4]
			var ps: = SPR.tex("sobrevivente", String(pi[0]))
			if ps != null:
				var ph: float = pi[1]
				_ell(s + Vector2(0, ph * 0.45), ph * 0.42, ph * 0.12, Color(0, 0, 0, 0.2))
				SPR.draw(ci, ps, s + Vector2(0, ph * 0.5), ph, 1.0 if h % 2 == 0 else -1.0)
				continue
			match sim.map:
				0:
					if alt:
						_ell(s + Vector2(0, 36), 40, 12, Color(0, 0, 0, 0.18))
						ci.draw_rect(Rect2(s + Vector2(-9, 0), Vector2(18, 38)).grow(2.5), INK)
						ci.draw_rect(Rect2(s + Vector2(-9, 0), Vector2(18, 38)), Color(0.5, 0.32, 0.18))
						for q: Vector2 in [Vector2(-22, -14), Vector2(22, -14), Vector2(0, -34)]:
							_disc(s + q, 28.0, Color(0.3, 0.6, 0.24), 3.0)
						_disc(s + Vector2(0, -12), 26.0, Color(0.36, 0.68, 0.28), 0.0)
						for q: Vector2 in [Vector2(-12, -24), Vector2(14, -6), Vector2(4, -40)]:
							_disc(s + q, 4.5, Color(0.92, 0.25, 0.22), 1.5)
					else:
						_disc(s + Vector2(-14, 0), 18.0, Color(0.32, 0.62, 0.26), 2.5)
						_disc(s + Vector2(12, 2), 16.0, Color(0.32, 0.62, 0.26), 2.5)
						_disc(s + Vector2(0, -10), 18.0, Color(0.38, 0.7, 0.3), 2.5)
				1:
					if alt:

						_ell(s + Vector2(0, 26), 38, 10, Color(0, 0, 0, 0.18))
						_ell(s, 36.0, 28.0, Color(0.95, 0.8, 0.38), 3.0)
						for q in 3:
							ci.draw_arc(s + Vector2(8, 0), 8.0 + q * 8.0, 0.0, TAU, 18, Color(0.82, 0.64, 0.25), 2.0)
					else:

						for q in 3:
							var b: = s + Vector2(-22 + q * 22, (q % 2) * 8.0)
							ci.draw_line(b, b + Vector2(0, 34), Color(0.3, 0.55, 0.2), 4.0)
							for pt in 8:
								var a: = TAU * pt / 8.0
								_ell(b + Vector2(cos(a), sin(a)) * 10.0, 6.0, 6.0, Color(1, 0.8, 0.15), 1.5)
							_disc(b, 7.0, Color(0.45, 0.28, 0.12), 2.0)
				2:
					if alt:

						_ell(s + Vector2(0, 30), 30, 8, Color(0, 0, 0, 0.25))
						var stone: = Color(0.55, 0.55, 0.62)
						ci.draw_rect(Rect2(s + Vector2(-20, -10), Vector2(40, 40)).grow(3.0), INK)
						_disc(s + Vector2(0, -10), 23.0, INK, 0.0)
						ci.draw_rect(Rect2(s + Vector2(-20, -10), Vector2(40, 40)), stone)
						_disc(s + Vector2(0, -10), 20.0, stone, 0.0)
						_txt("RIP", s.x, s.y + 6, 16, stone.darkened(0.45), 0, INK, 60)
						ci.draw_line(s + Vector2(-14, 22), s + Vector2(14, 22), stone.darkened(0.25), 3.0)
					else:

						var br: = Color(0.3, 0.22, 0.24)
						ci.draw_polyline(PackedVector2Array([s + Vector2(0, 40), s + Vector2(-4, 0), s + Vector2(6, -30), s + Vector2(2, -54)]), INK, 12.0)
						ci.draw_polyline(PackedVector2Array([s + Vector2(0, 40), s + Vector2(-4, 0), s + Vector2(6, -30), s + Vector2(2, -54)]), br, 7.0)
						ci.draw_polyline(PackedVector2Array([s + Vector2(-3, -6), s + Vector2(-26, -24), s + Vector2(-30, -40)]), br, 5.0)
						ci.draw_polyline(PackedVector2Array([s + Vector2(4, -26), s + Vector2(24, -36), s + Vector2(34, -32)]), br, 5.0)
						_disc(s + Vector2(-30, -42), 5.0, Color(0.95, 0.5, 0.12), 1.5)


func _fog() -> void :
	var sz: = canvas.size
	for k in 6:
		var x: = fposmod(k * 260.0 + anim * (14.0 + k * 3.0) - cam.x * 0.3, sz.x + 400.0) - 200.0
		var y: = fposmod(k * 157.0 - cam.y * 0.3, sz.y + 200.0) - 100.0
		_ell(Vector2(x, y), 170.0 + k * 12.0, 46.0, Color(0.75, 0.8, 1.0, 0.07))


func _darkness() -> void :
	var c: = _w2s(sim.pos)
	var r: = sim.light_r + sin(anim * 7.0) * 4.0
	var rect: = Rect2(c - Vector2(r, r), Vector2(r, r) * 2.0)
	var sz: = canvas.size
	ci.draw_texture_rect(tex_dark, rect, false)
	ci.draw_rect(Rect2(0, 0, sz.x, maxf(0.0, rect.position.y)), DARK)
	ci.draw_rect(Rect2(0, rect.end.y, sz.x, maxf(0.0, sz.y - rect.end.y)), DARK)
	ci.draw_rect(Rect2(0, rect.position.y, maxf(0.0, rect.position.x), rect.size.y), DARK)
	ci.draw_rect(Rect2(rect.end.x, rect.position.y, maxf(0.0, sz.x - rect.end.x), rect.size.y), DARK)

	for k in 10:
		var p: = Vector2(fposmod(k * 397.0 + sin(anim * 0.7 + k) * 60.0 - cam.x * 0.5, sz.x), fposmod(k * 233.0 + cos(anim * 0.9 + k) * 40.0 - cam.y * 0.5, sz.y))
		var a: = 0.5 + 0.5 * sin(anim * 3.0 + k * 1.7)
		ci.draw_circle(p, 6.0, Color(1, 0.95, 0.4, 0.18 * a))
		ci.draw_circle(p, 2.5, Color(1, 0.95, 0.5, 0.9 * a))


func _fence_ring() -> void :

	var r: = ARENA
	var sz: = canvas.size
	var wood: Color = MAP_WOOD[sim.map]
	var edges: = [[r.position, Vector2(r.end.x, r.position.y)], [Vector2(r.position.x, r.end.y), r.end], 
		[r.position, Vector2(r.position.x, r.end.y)], [Vector2(r.end.x, r.position.y), r.end]]
	for e: Array in edges:
		var a: = _w2s(e[0])
		var b: = _w2s(e[1])
		if a.x == b.x and (a.x < -20 or a.x > sz.x + 20):
			continue
		if a.y == b.y and (a.y < -40 or a.y > sz.y + 40):
			continue
		var c0: = a.clamp(Vector2(-20, -40), sz + Vector2(20, 40))
		var c1: = b.clamp(Vector2(-20, -40), sz + Vector2(20, 40))
		ci.draw_line(c0 + Vector2(0, -10), c1 + Vector2(0, -10), INK, 9.0)
		ci.draw_line(c0 + Vector2(0, -10), c1 + Vector2(0, -10), wood, 5.0)
		ci.draw_line(c0 + Vector2(0, 4), c1 + Vector2(0, 4), INK, 9.0)
		ci.draw_line(c0 + Vector2(0, 4), c1 + Vector2(0, 4), wood, 5.0)
		var ln: = (c1 - c0).length()
		var dir: = (c1 - c0) / maxf(ln, 1.0)
		var off: = fposmod( - (_w2s(Vector2.ZERO) - c0).dot(dir), 70.0)
		var s: = off
		while s <= ln:
			_post(c0 + dir * s, wood)
			s += 70.0



func _crop_patch(s: Vector2) -> void :
	var m: = sim.map
	_ell(s + Vector2(0, 8), 64, 36, Color(0, 0, 0, 0.2))
	_ell(s + Vector2(0, 4), 60, 32, (MAP_FURROW[m] as Color).darkened(0.15), 3.0)
	var hurt: = sim.crop_hurt > 0.0 and fmod(anim, 0.14) < 0.07
	var spots: = [Vector2(-30, -2), Vector2(0, -10), Vector2(30, -2), Vector2(-15, 14), Vector2(16, 14)]
	var left: = ceili(5.0 * sim.crop_hp / sim.crop_max)
	for q in spots.size():
		var p: Vector2 = s + spots[q]
		if q >= left:
			_ell(p + Vector2(0, 4), 8, 4, INK.lightened(0.2))
			continue
		match m:
			0:
				_disc(p, 12.0, Color(0.55, 0.85, 0.35) if not hurt else Color(1, 0.6, 0.55), 2.5)
				ci.draw_arc(p, 7.0, 0.3, 2.8, 8, Color(0.35, 0.62, 0.22), 2.5)
				ci.draw_arc(p, 4.0, 3.4, 5.9, 8, Color(0.35, 0.62, 0.22), 2.0)
			1:
				ci.draw_line(p + Vector2(0, 6), p + Vector2(0, -26), INK, 6.0)
				ci.draw_line(p + Vector2(0, 6), p + Vector2(0, -25), Color(0.34, 0.62, 0.2), 3.5)
				_ell(p + Vector2(6, -12), 5.0, 10.0, Color(1.0, 0.84, 0.25) if not hurt else Color(1, 0.6, 0.55), 2.0)
			2:
				_ell(p, 14.0, 11.0, Color(0.96, 0.52, 0.12) if not hurt else Color(1, 0.6, 0.55), 2.5)
				ci.draw_line(p + Vector2(0, -10), p + Vector2(3, -17), Color(0.3, 0.45, 0.2), 4.0)

	var sign: = s + Vector2(58, -22)
	ci.draw_line(sign, sign + Vector2(0, 30), INK, 5.0)
	ci.draw_rect(Rect2(sign + Vector2(-20, -16), Vector2(40, 20)).grow(2.0), INK)
	ci.draw_rect(Rect2(sign + Vector2(-20, -16), Vector2(40, 20)), Color(0.95, 0.85, 0.6))
	_heart(sign + Vector2(0, -6), 0.42)


func _gems(view: Rect2) -> void :
	var many: = sim.g_pos.size() > 160
	for i in sim.g_pos.size():
		var p: Vector2 = sim.g_pos[i]
		if not view.has_point(p):
			continue
		var s: = _w2s(p)
		var v: int = sim.g_val[i]
		var fly: = sim.g_fly[i] != 0
		var bob: = 0.0 if fly else sin(anim * 4.0 + i * 0.7) * 3.0
		var pul: = 0.5 + 0.5 * sin(anim * 5.0 + i * 1.3)
		if v >= 5:
			if not many:
				_glow(s + Vector2(0, bob - 4), 30.0, Color(1.0, 0.82, 0.25), 0.3 + 0.2 * pul)
			_ell(s + Vector2(0, 10), 14.0, 4.5, Color(0, 0, 0, 0.22))
			_cob(s + Vector2(0, bob - 4), 0.8, 1.0)
			_twinkle(s + Vector2(10, bob - 14), i, 9.0)
			continue
		var big: = v >= 3
		var r: = 8.5 if not big else 11.0
		var col: = Color(0.36, 0.9, 0.42) if not big else Color(0.3, 0.72, 1.0)
		var c: = s + Vector2(0, bob - r * 0.6)
		if not many:
			_glow(c, r * 2.6, col, 0.25 + 0.2 * pul)
		if not fly:
			_ell(s + Vector2(0, r * 0.7), r * 0.9, r * 0.32, Color(0, 0, 0, 0.22))
		_gem_shape(c, r, col)
		if not many:
			_twinkle(c + Vector2(r * 0.6, - r * 1.1), i, r)


func _gem_shape(c: Vector2, r: float, col: Color) -> void :
	var out: = PackedVector2Array()
	for q in GEM.size():
		out.append(c + GEM[q] * (r + 2.6))
	ci.draw_colored_polygon(out, INK)
	var body: = PackedVector2Array()
	for q in GEM.size():
		body.append(c + GEM[q] * r)
	ci.draw_colored_polygon(body, col)
	ci.draw_colored_polygon(PackedVector2Array([body[0], body[1], body[2], body[3], c + Vector2(0, r * 0.1)]), col.darkened(0.28))
	ci.draw_colored_polygon(PackedVector2Array([body[0], c + Vector2(0, r * 0.1), body[4], body[5]]), col.lightened(0.35))
	ci.draw_colored_polygon(PackedVector2Array([c + Vector2( - r * 0.42, - r * 0.62), c + Vector2( - r * 0.12, - r * 0.95), c + Vector2( - r * 0.2, - r * 0.3)]), Color(1, 1, 1, 0.9))


func _glow(c: Vector2, r: float, col: Color, a: float) -> void :
	ci.draw_circle(c, r, Color(col, a * 0.35))
	ci.draw_circle(c, r * 0.62, Color(col, a * 0.55))


# brilho em estrela que pisca de vez em quando (fase pelo índice)
func _twinkle(c: Vector2, i: int, r: float) -> void :
	var tw: = fmod(anim * 0.7 + i * 0.377, 1.0)
	if tw > 0.18:
		return
	var k: = sin(tw / 0.18 * PI) * r
	var w: = k * 0.22
	ci.draw_colored_polygon(PackedVector2Array([c + Vector2(0, - k), c + Vector2(w, 0), c + Vector2(0, k), c + Vector2( - w, 0)]), Color(1, 1, 0.9))
	ci.draw_colored_polygon(PackedVector2Array([c + Vector2( - k, 0), c + Vector2(0, - w), c + Vector2(k, 0), c + Vector2(0, w)]), Color(1, 1, 0.9))


func _cob(s: Vector2, scale: float, alpha: float, ang: = -0.6) -> void :
	_xf(s, ang, Vector2(scale, scale))
	ci.draw_colored_polygon(PackedVector2Array([Vector2(-14, 0), Vector2(-26, -10), Vector2(-20, 0), Vector2(-26, 10)]), Color(0.36, 0.66, 0.24, alpha))
	_ell(Vector2.ZERO, 17, 8, Color(1.0, 0.82, 0.22, alpha), 2.5)
	for k in 4:
		ci.draw_circle(Vector2(-8 + k * 5.5, -2.5), 1.8, Color(0.9, 0.6, 0.1, alpha))
		ci.draw_circle(Vector2(-5.5 + k * 5.5, 2.5), 1.8, Color(0.9, 0.6, 0.1, alpha))
	_xf(Vector2.ZERO)


func _mound(s: Vector2, et: float) -> void :
	var shake_: = sin(anim * 40.0) * (2.0 if et > -0.5 else 0.6)
	var dirt: = Color(0.45, 0.3, 0.17)
	_ell(s + Vector2(shake_, 4), 22, 11, dirt, 2.5)
	_ell(s + Vector2(shake_, 0), 14, 7, dirt.lightened(0.12))
	for k in 3:
		var a: = k * 2.1 + 0.4
		ci.draw_line(s + Vector2(cos(a), sin(a) * 0.5) * 6.0, s + Vector2(cos(a), sin(a) * 0.5) * 16.0, INK, 2.0)
	if et > -0.4:
		ci.draw_circle(s + Vector2(rng.randf_range(-10, 10), -8 - rng.randf() * 10), 3.0, dirt)



func _big_mound(s: Vector2, ph: float) -> void :
	var dirt: = Color(0.45, 0.3, 0.17)
	if ph >= 2.6:
		var u: = clampf((ph - 2.6) / 1.2, 0.0, 1.0)
		ci.draw_circle(s, 120.0, Color(0.95, 0.2, 0.15, 0.12 + 0.12 * u))
		ci.draw_arc(s, 120.0, 0.0, TAU, 40, Color(1, 0.25, 0.2, 0.5 + 0.5 * float(fmod(anim, 0.2) < 0.1)), 5.0, true)
		ci.draw_arc(s, 120.0 * u, 0.0, TAU, 40, Color(1, 0.4, 0.3, 0.6), 3.0, true)
	var sh: = sin(anim * 50.0) * 3.0
	_ell(s + Vector2(sh, 8), 54, 24, dirt, 3.0)
	_ell(s + Vector2(sh, 0), 36, 15, dirt.lightened(0.12))
	for k in 5:
		var a: = k * 1.3 + anim * 2.0
		ci.draw_circle(s + Vector2(cos(a) * 40.0, -10.0 - absf(sin(anim * 9.0 + k)) * 22.0), 5.0, dirt.lightened(0.05))

	_ell(s + Vector2(sh, -8), 20, 10, Color(1.0, 0.82, 0.15), 2.5)



# altura do sprite IA por tipo de praga (o raio de colisão fica em SIM.K_R)
const PEST_H: = [52.0, 50.0, 40.0, 54.0, 150.0, 40.0, 56.0, 150.0, 160.0, 0.0, 46.0, 44.0, 70.0, 74.0, 50.0, 150.0, 165.0, 160.0]
# para onde o desenho IA olha: 1 direita, -1 esquerda (estático e animado)
const PEST_FACE: = [1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1]
# [olhar, quadros/s, mult. de altura] — 12 quadros por ciclo
const PEST_ANIM: = {0: [1.0, 12.0, 1.0], 1: [1.0, 12.0, 1.0], 2: [1.0, 12.0, 1.0], 3: [1.0, 12.0, 1.0], 4: [1.0, 12.0, 1.0], 5: [1.0, 12.0, 1.0], 6: [1.0, 16.0, 1.0], 7: [1.0, 12.0, 1.0], 8: [1.0, 12.0, 1.0], 10: [1.0, 8.0, 1.0], 11: [1.0, 16.0, 1.0], 12: [1.0, 12.0, 1.0], 13: [1.0, 12.0, 1.0], 14: [1.0, 16.0, 1.0], 15: [1.0, 12.0, 1.0], 16: [1.0, 12.0, 1.0], 17: [1.0, 16.0, 1.0]}
const PEST_FLY: = [false, false, false, false, false, false, true, false, false, false, false, true, false, false, true, false, false, true]


func _pest(k: int, s: Vector2, et: float, fl: float, look: Vector2, i: int, icon: = false, solid: = true, half: = false) -> void :
	var flip: = -1.0 if look.x < 0.0 else 1.0
	var spr: = SPR.tex("sobrevivente", "p_%d" % k)
	if spr != null:
		_pest_sprite(spr, k, s, et, fl, flip, icon, solid, half, i)
		return
	match k:
		0:
			_ell(s + Vector2(0, 18), 13, 5, Color(0, 0, 0, 0.18))
			_crow(s + Vector2(0, sin(et * 6.0) * 3.0), 1.0, flip, et, fl, look, false)
		1:
			_caterpillar(s, look, et, fl)
		2:
			_hopper(s, flip, et, fl, look)
		3:
			_mole(s, maxf(et, 0.31) if icon else et, fl, look)
		4:
			var ph: = fmod(et, 5.0)
			_ell(s + Vector2(0, 50), 40, 13, Color(0, 0, 0, 0.22))
			if not icon and ph > 3.2 and ph < 4.0 and fmod(anim, 0.2) < 0.1:
				ci.draw_arc(s, 62.0, 0.0, TAU, 32, Color(1, 0.2, 0.15, 0.9), 5.0, true)
			_crow(s + Vector2(0, sin(et * 3.0) * 4.0), 2.6, flip, et, fl, look, true)
		5:
			_rat(s, flip, et, fl, look)
		6:
			_ghost(s, et, fl, look, solid)
		7:
			_giant_mole(s, 4.5 if icon else fmod(et, 7.0), fl, look)
		8:
			_pumpkin_boss(s, et, fl, i, half)
		9:
			_swarm_hopper(s, -1.0 if (sim != null and i < sim.e_aux.size() and not icon and sim.e_aux[i].x < 0.0) else 1.0, et, fl, look)
		10:
			_slug(s, flip, et, fl, look)
		11:
			_bat(s, flip, et, fl, look)
		12:
			var angry: = not icon and fmod(maxf(et, 0.0), 4.2) >= 2.6 and fmod(maxf(et, 0.0), 4.2) < 4.0
			_boar(s, flip, et if angry or icon else et * 0.5, fl, look, 1.0, false, angry)
		13:
			_cursed_scarecrow(s, flip, et, fl, look, 1.0, false, false)
		14:
			_moth(s, flip, et, fl, look)
		15:
			_hopper_king(s, flip, et, fl, look, half)
		16:
			_boar(s, flip, et, fl, look, 2.4, true, half or icon)
		17:
			_cursed_scarecrow(s, flip, et, fl, look, 2.4, true, half)



func _pest_sprite(spr: Texture2D, k: int, s: Vector2, et: float, fl: float, flip: float, icon: bool, solid: bool, half: bool, i: = 0) -> void :
	var h: float = PEST_H[k]
	var foot: = s + Vector2(0, h * 0.42)
	var fly: bool = PEST_FLY[k]
	_ell(foot + Vector2(0, 2), h * 0.32, h * 0.1, Color(0, 0, 0, 0.12 if fly else 0.22))
	var hop: = 0.0
	var sq: = 1.0
	if not icon:
		if fly:
			hop = 6.0 + sin(et * 6.0 + k) * 5.0
		else:
			hop = absf(sin(et * 9.0 + k)) * h * 0.07
			sq = 1.0 + sin(et * 18.0 + k) * 0.04
	if k == 4 and not icon:
		var ph: = fmod(et, 5.0)
		if ph > 3.2 and ph < 4.0 and fmod(anim, 0.2) < 0.1:
			ci.draw_arc(s, 62.0, 0.0, TAU, 32, Color(1, 0.2, 0.15, 0.9), 5.0, true)
	var mod: = SPR.flash(fl, 1.0 if solid else 0.35)
	if half:
		mod = Color(mod.r * 1.25, mod.g * 0.8, mod.b * 0.8, mod.a)
	var face: float = PEST_FACE[k]
	if PEST_ANIM.has(k) and not icon:
		var fr: = SPR.frames("sobrevivente", "a_p%d" % k)
		if not fr.is_empty():
			var an: Array = PEST_ANIM[k]
			spr = fr[int(maxf(et, 0.0) * float(an[1]) + i) % fr.size()]
			face = an[0]
			h *= float(an[2])
			hop *= 0.3
			sq = 1.0
	var tr: = _base * Transform2D(0.0, Vector2(1.0 / sqrt(sq), sq), 0.0, foot - Vector2(0, hop))
	ci.draw_set_transform_matrix(tr)
	SPR.draw(ci, spr, Vector2.ZERO, h, flip * face, mod)
	_xf(Vector2.ZERO)


func _pest_simple(k: int, s: Vector2, fl: float) -> void :
	var col: Color = COL_COLORS[k % COL_COLORS.size()]
	if k == 0:
		col = Color(0.17, 0.16, 0.24)
	var r: float = K_R[k] * 0.75
	_disc(s, r, _tint(col, fl), 2.5)
	ci.draw_circle(s + Vector2( - r * 0.35, - r * 0.25), r * 0.3, WHITE)
	ci.draw_circle(s + Vector2(r * 0.35, - r * 0.25), r * 0.3, WHITE)
	ci.draw_circle(s + Vector2( - r * 0.3, - r * 0.2), r * 0.15, INK)
	ci.draw_circle(s + Vector2(r * 0.4, - r * 0.2), r * 0.15, INK)


func _crow(s: Vector2, sc: float, flip: float, et: float, fl: float, look: Vector2, king: bool) -> void :
	_xf(s, 0.0, Vector2(sc * flip, sc))
	var bodyc: = _tint(Color(0.17, 0.16, 0.24) if not king else Color(0.3, 0.16, 0.38), fl)
	var flap: = sin(et * (16.0 if not king else 8.0))
	ci.draw_colored_polygon(PackedVector2Array([Vector2(-2, -4), Vector2(-14, -16 - flap * 10), Vector2(6, -6)]), INK)
	ci.draw_colored_polygon(PackedVector2Array([Vector2(-1, -5), Vector2(-12, -14 - flap * 9), Vector2(5, -6)]), bodyc.lightened(0.15))
	ci.draw_colored_polygon(PackedVector2Array([Vector2(-12, 0), Vector2(-24, -4), Vector2(-22, 6), Vector2(-12, 5)]), INK)
	if king:
		ci.draw_colored_polygon(PackedVector2Array([Vector2(-6, -8), Vector2(-22, 12), Vector2(4, 12)]), _tint(Color(0.85, 0.2, 0.2), fl))
	ci.draw_circle(Vector2.ZERO, 14.5, INK)
	_xf(s, 0.0, Vector2(sc * flip, sc * 0.82))
	ci.draw_circle(Vector2.ZERO, 12.5, bodyc)
	_xf(s, 0.0, Vector2(sc * flip, sc))
	ci.draw_circle(Vector2(2, 4), 6.0, bodyc.lightened(0.18))
	ci.draw_colored_polygon(PackedVector2Array([Vector2(-4, 0), Vector2(-10, -12 + flap * 10), Vector2(8, -2)]), INK)
	ci.draw_colored_polygon(PackedVector2Array([Vector2(-3, -1), Vector2(-8, -10 + flap * 9), Vector2(6, -2)]), bodyc.lightened(0.08))
	ci.draw_colored_polygon(PackedVector2Array([Vector2(10, -3), Vector2(24, 1), Vector2(10, 6)]), INK)
	ci.draw_colored_polygon(PackedVector2Array([Vector2(11, -1), Vector2(21, 1.5), Vector2(11, 4)]), Color(1.0, 0.62, 0.12))
	var lk: = Vector2(look.x * flip, look.y)
	_eye(Vector2(4, -9), 6.0, lk)
	_eye(Vector2(11, -8), 5.0, lk)
	ci.draw_line(Vector2(-3, 12), Vector2(-4, 17), Color(1.0, 0.62, 0.12), 2.5)
	ci.draw_line(Vector2(3, 12), Vector2(4, 17), Color(1.0, 0.62, 0.12), 2.5)
	if king:
		var gold: = Color(1.0, 0.8, 0.15)
		var cr: = PackedVector2Array([Vector2(-9, -12), Vector2(-10, -24), Vector2(-5, -18), Vector2(0, -27), Vector2(5, -18), Vector2(10, -24), Vector2(9, -12)])
		ci.draw_colored_polygon(cr, gold)
		cr.append(cr[0])
		ci.draw_polyline(cr, INK, 1.5, true)
		ci.draw_circle(Vector2(0, -16), 1.8, Color(0.9, 0.2, 0.3))
	_xf(Vector2.ZERO)


func _caterpillar(s: Vector2, look: Vector2, et: float, fl: float) -> void :
	var back: = - look
	var side: = Vector2( - back.y, back.x)
	var col: = _tint(Color(0.52, 0.8, 0.26), fl)
	_ell(s + Vector2(0, 14) + back * 18, 32, 9, Color(0, 0, 0, 0.16))
	for k in range(4, 0, -1):
		var p: = s + back * k * 12.0 + side * sin(et * 6.0 - k * 0.9) * 4.0
		_disc(p, 11.0 - k * 0.6, col if k % 2 == 0 else col.darkened(0.08), 2.5)
		ci.draw_circle(p + Vector2(0, -3), 2.5, Color(1, 0.9, 0.3))
	var h: = s + Vector2(0, sin(et * 6.0) * 1.5)
	ci.draw_line(h + Vector2(-5, -10), h + Vector2(-9, -22), INK, 2.5)
	ci.draw_line(h + Vector2(5, -10), h + Vector2(9, -22), INK, 2.5)
	ci.draw_circle(h + Vector2(-9, -22), 3.5, Color(0.95, 0.35, 0.4))
	ci.draw_circle(h + Vector2(9, -22), 3.5, Color(0.95, 0.35, 0.4))
	_disc(h, 13.0, col, 2.5)
	_eye(h + Vector2(-5, -3), 5.5, look)
	_eye(h + Vector2(5, -3), 5.5, look)
	ci.draw_arc(h + Vector2(0, 5), 4.0, 0.3, PI - 0.3, 8, INK, 2.0)


func _hopper(s: Vector2, flip: float, et: float, fl: float, look: Vector2) -> void :
	var hop: = absf(sin(et * 7.0)) * 10.0
	_ell(s + Vector2(0, 12), 11, 4, Color(0, 0, 0, 0.16))
	_xf(s + Vector2(0, - hop), 0.0, Vector2(flip, 1))
	var col: = _tint(Color(0.66, 0.86, 0.3), fl)
	ci.draw_polyline(PackedVector2Array([Vector2(-4, 0), Vector2(-12, -10), Vector2(-15, 8)]), INK, 3.5)
	ci.draw_polyline(PackedVector2Array([Vector2(-4, 0), Vector2(-12, -10), Vector2(-15, 8)]), col.darkened(0.2), 2.0)
	ci.draw_line(Vector2(4, 4), Vector2(6, 10), INK, 2.0)
	_ell(Vector2(-2, 0), 12.0, 6.6, INK)
	_ell(Vector2(-2, 0), 10.0, 5.5, col)
	ci.draw_colored_polygon(PackedVector2Array([Vector2(-10, -3), Vector2(4, -5), Vector2(-6, -8)]), col.darkened(0.15))
	_disc(Vector2(9, -2), 6.5, col, 2.0)
	ci.draw_line(Vector2(10, -7), Vector2(18, -16), INK, 1.5)
	_eye(Vector2(11, -5), 4.5, Vector2(look.x * flip, look.y))
	_xf(Vector2.ZERO)


func _mole(s: Vector2, et: float, fl: float, look: Vector2) -> void :
	var up: = minf(1.0, et / 0.3)
	_ell(s + Vector2(0, 10), 24, 10, Color(0.45, 0.3, 0.17), 2.5)
	var b: = s + Vector2(0, (1.0 - up) * 14.0 - sin(et * 8.0) * 1.5)
	var col: = _tint(Color(0.5, 0.36, 0.3), fl)
	_disc(b, 17.0 * (0.6 + 0.4 * up), col, 2.5)
	ci.draw_circle(b + Vector2(0, 5), 9.0, col.lightened(0.2))
	_disc(b + Vector2(0, 3), 4.5, Color(0.98, 0.55, 0.62), 2.0)
	_eye(b + Vector2(-6, -6), 4.5, look)
	_eye(b + Vector2(6, -6), 4.5, look)
	for sx in [-1.0, 1.0]:
		var c: Vector2 = b + Vector2(sx * 15.0, 8.0)
		_disc(c, 5.0, Color(0.98, 0.78, 0.7), 2.0)


func _rat(s: Vector2, flip: float, et: float, fl: float, look: Vector2) -> void :
	var run: = sin(et * 22.0)
	_ell(s + Vector2(0, 10), 13, 4, Color(0, 0, 0, 0.16))
	_xf(s + Vector2(0, - absf(run) * 2.0), 0.0, Vector2(flip, 1))
	var col: = _tint(Color(0.6, 0.6, 0.66), fl)
	ci.draw_polyline(PackedVector2Array([Vector2(-11, 2), Vector2(-20, -2 + run * 3), Vector2(-27, 3 - run * 3)]), Color(0.95, 0.6, 0.65), 2.5)
	ci.draw_line(Vector2(-4, 6), Vector2(-6 + run * 3, 11), INK, 2.0)
	ci.draw_line(Vector2(5, 6), Vector2(7 - run * 3, 11), INK, 2.0)
	_ell(Vector2(-2, 1), 13.0, 8.5, col, 2.5)
	_disc(Vector2(4, -8), 5.5, Color(0.95, 0.65, 0.7), 2.0)
	_disc(Vector2(10, -1), 7.5, col, 2.5)
	_disc(Vector2(10, -9), 5.0, Color(0.95, 0.65, 0.7), 2.0)
	ci.draw_circle(Vector2(17, 1), 2.5, Color(0.95, 0.45, 0.55))
	ci.draw_line(Vector2(15, 3), Vector2(22, 6), INK, 1.0)
	ci.draw_line(Vector2(15, 1), Vector2(22, 0), INK, 1.0)
	_eye(Vector2(11, -3), 3.5, Vector2(look.x * flip, look.y))
	_xf(Vector2.ZERO)


func _ghost(s: Vector2, et: float, fl: float, look: Vector2, solid: bool) -> void :
	var a: = 1.0 if solid else 0.32
	var b: = s + Vector2(0, sin(et * 3.0) * 4.0 - 6.0)
	_ell(s + Vector2(0, 16), 13, 4, Color(0, 0, 0, 0.14 * a))
	var col: = _tint(Color(0.94, 0.96, 1.0), fl)
	col.a = a
	var pts: = PackedVector2Array()
	for k in 9:
		var ang: = PI + PI * k / 8.0
		pts.append(b + Vector2(cos(ang) * 16.0, sin(ang) * 16.0))
	for k in 7:
		var x: = 16.0 - k * (32.0 / 6.0)
		pts.append(b + Vector2(x, 16.0 + (5.0 if k % 2 == 0 else 0.0) + sin(et * 8.0 + k) * 2.0))
	ci.draw_colored_polygon(pts, col)
	pts.append(pts[0])
	ci.draw_polyline(pts, Color(INK, a), 2.5, true)
	var lk: = look * 1.5
	_ell(b + Vector2(-6, -3) + lk, 3.5, 5.0, Color(INK, a))
	_ell(b + Vector2(6, -3) + lk, 3.5, 5.0, Color(INK, a))
	_ell(b + Vector2(0, 7) + lk, 3.0, 4.0, Color(0.35, 0.2, 0.3, a))
	ci.draw_circle(b + Vector2(-10, 3), 2.5, Color(1, 0.6, 0.7, 0.6 * a))
	ci.draw_circle(b + Vector2(10, 3), 2.5, Color(1, 0.6, 0.7, 0.6 * a))


func _giant_mole(s: Vector2, ph: float, fl: float, look: Vector2) -> void :
	var et: = ph - 3.8
	_ell(s + Vector2(0, 30), 60, 18, Color(0, 0, 0, 0.22))
	_xf(s, 0.0, Vector2(2.5, 2.5))
	_mole(Vector2.ZERO, et, fl, look)
	var b: = Vector2(0, (1.0 - minf(1.0, et / 0.3)) * 14.0 - sin(et * 8.0) * 1.5)

	var hat: = PackedVector2Array()
	for k in 11:
		var a: = PI + PI * k / 10.0
		hat.append(b + Vector2(0, -10) + Vector2(cos(a) * 14.0, sin(a) * 10.0))
	ci.draw_colored_polygon(hat, _tint(Color(1.0, 0.82, 0.15), fl))
	hat.append(hat[0])
	ci.draw_polyline(hat, INK, 1.5, true)
	ci.draw_rect(Rect2(b + Vector2(-16, -11), Vector2(32, 3)), INK)
	_disc(b + Vector2(0, -16), 3.5, Color(1, 1, 0.7), 1.2)
	_xf(Vector2.ZERO)


func _pumpkin_boss(s: Vector2, et: float, fl: float, i: int, half: bool) -> void :
	var f: = s + Vector2(0, sin(et * 2.0) * 8.0 - 20.0)
	_ell(s + Vector2(0, 34), 44, 12, Color(0, 0, 0, 0.25))

	var g: = Color(0.3, 0.5, 0.22)
	for sx in [-1.0, 1.0]:
		var w: = sin(et * 4.0 + sx) * 10.0
		var arm: = PackedVector2Array([f + Vector2(sx * 40, 4), f + Vector2(sx * 62, -6 + w), f + Vector2(sx * 74, 10 + w), f + Vector2(sx * 66, 20 + w)])
		ci.draw_polyline(arm, INK, 9.0)
		ci.draw_polyline(arm, g, 5.0)
	var o: = _tint(Color(0.96, 0.5, 0.1), fl)
	_ell(f, 50.0, 42.0, o, 4.0)
	for x in [-24.0, 0.0, 24.0]:
		ci.draw_arc(f + Vector2(x * 0.4, 0), 40.0, PI * 0.5 - 0.6 + x * 0.01, PI * 0.5 + 0.6 + x * 0.01, 10, o.darkened(0.25), 3.0)
	ci.draw_line(f + Vector2(-14, -38), f + Vector2(-14, 36), o.darkened(0.22), 3.0)
	ci.draw_line(f + Vector2(14, -38), f + Vector2(14, 36), o.darkened(0.22), 3.0)
	var glow: = Color(1.0, 0.92, 0.3) if not half else Color(1.0, 0.35, 0.25)
	var flick: = 0.8 + 0.2 * sin(anim * 17.0 + i)
	for sx in [-1.0, 1.0]:
		var e: = PackedVector2Array([f + Vector2(sx * 22, -16), f + Vector2(sx * 8, -10), f + Vector2(sx * 22, -2)])
		if sx > 0:
			e = PackedVector2Array([f + Vector2(8, -16), f + Vector2(22, -10), f + Vector2(8, -2)])
		ci.draw_colored_polygon(e, Color(glow, flick))
		e.append(e[0])
		ci.draw_polyline(e, INK, 2.5, true)
	var mouth: = PackedVector2Array([f + Vector2(-26, 10), f + Vector2(-16, 16), f + Vector2(-10, 10), f + Vector2(-2, 18), f + Vector2(6, 10), 
		f + Vector2(14, 18), f + Vector2(26, 10), f + Vector2(16, 28), f + Vector2(-16, 28)])
	ci.draw_colored_polygon(mouth, Color(glow, flick))
	mouth.append(mouth[0])
	ci.draw_polyline(mouth, INK, 2.5, true)

	var hat: = PackedVector2Array([f + Vector2(-30, -34), f + Vector2(30, -40), f + Vector2(14, -48), f + Vector2(10, -86), f + Vector2(-8, -50)])
	ci.draw_colored_polygon(hat, Color(0.36, 0.2, 0.5))
	hat.append(hat[0])
	ci.draw_polyline(hat, INK, 3.0, true)
	ci.draw_line(f + Vector2(-12, -46), f + Vector2(14, -50), Color(0.98, 0.78, 0.2), 5.0)



# ---------------------------------------------------------------- pragas novas (Fase 6)

func _swarm_hopper(s: Vector2, flip: float, et: float, fl: float, look: Vector2) -> void :
	_xf(s + Vector2(0, sin(et * 9.0) * 2.0), 0.0, Vector2(flip * 0.8, 0.8))
	var col: = _tint(Color(0.55, 0.62, 0.2), fl)
	var wing: = absf(sin(et * 40.0))
	ci.draw_colored_polygon(PackedVector2Array([Vector2(-2, -4), Vector2(-18, -14 - wing * 6), Vector2(-14, 0)]), Color(0.95, 1.0, 0.85, 0.55))
	ci.draw_colored_polygon(PackedVector2Array([Vector2(0, -4), Vector2(-10, -20 - wing * 4), Vector2(-4, -2)]), Color(0.95, 1.0, 0.85, 0.45))
	_ell(Vector2(-2, 0), 12.0, 6.6, INK)
	_ell(Vector2(-2, 0), 10.0, 5.2, col)
	for q in 3:
		ci.draw_line(Vector2(-8 + q * 5, -4), Vector2(-8 + q * 5, 4), col.darkened(0.3), 1.5)
	_disc(Vector2(9, -2), 6.0, col.lightened(0.1), 2.0)
	ci.draw_line(Vector2(10, -7), Vector2(18, -14), INK, 1.5)
	_eye(Vector2(11, -4), 4.0, Vector2(look.x * flip, look.y))
	ci.draw_circle(Vector2(12, -4), 1.2, Color(0.9, 0.1, 0.1))
	_xf(Vector2.ZERO)


func _slug(s: Vector2, flip: float, et: float, fl: float, look: Vector2) -> void :
	_xf(s, 0.0, Vector2(flip, 1))
	var col: = _tint(Color(0.62, 0.86, 0.25), fl)
	var w: = sin(et * 4.0) * 2.5
	_ell(Vector2(-2, 10), 26, 6, Color(0.6, 1.0, 0.3, 0.35))
	var pts: = PackedVector2Array([Vector2(-26, 8), Vector2(-18, 0 + w), Vector2(0, -4), Vector2(14, -10), Vector2(22, -6), Vector2(24, 6), Vector2(0, 10)])
	ci.draw_colored_polygon(pts, col)
	pts.append(pts[0])
	ci.draw_polyline(pts, INK, 2.5, true)
	for q in 3:
		ci.draw_circle(Vector2(-14 + q * 9, 2 + w * 0.5), 2.5, col.darkened(0.25))
	for sx in [0.0, 7.0]:
		ci.draw_line(Vector2(14 + sx, -8), Vector2(12 + sx * 1.4, -24), INK, 2.5)
		_eye(Vector2(12 + sx * 1.4, -25), 4.0, Vector2(look.x * flip, look.y))
	var drip: = fmod(et * 1.5, 1.0)
	ci.draw_circle(Vector2(18, 8 + drip * 8.0), 2.5 * (1.0 - drip) + 0.5, Color(0.7, 1.0, 0.3, 0.9))
	ci.draw_arc(Vector2(20, 0), 4.0, 0.2, PI - 0.2, 6, INK, 1.5)
	_xf(Vector2.ZERO)


func _bat(s: Vector2, flip: float, et: float, fl: float, look: Vector2) -> void :
	var flap: = sin(et * 18.0)
	_ell(s + Vector2(0, 22), 10, 3, Color(0, 0, 0, 0.14))
	_xf(s + Vector2(0, -8 + flap * 2.0), 0.0, Vector2(flip, 1))
	var col: = _tint(Color(0.38, 0.26, 0.5), fl)
	for sx in [-1.0, 1.0]:
		var wing: = PackedVector2Array([Vector2(sx * 6, -2), Vector2(sx * 22, -10 - flap * 10), Vector2(sx * 30, -2 - flap * 6),
			Vector2(sx * 24, 2), Vector2(sx * 18, 0), Vector2(sx * 14, 6)])
		ci.draw_colored_polygon(wing, col.darkened(0.15))
		wing.append(wing[0])
		ci.draw_polyline(wing, INK, 2.0, true)
	_disc(Vector2(0, 0), 10.0, col, 2.5)
	ci.draw_colored_polygon(PackedVector2Array([Vector2(-8, -6), Vector2(-6, -16), Vector2(-2, -8)]), col)
	ci.draw_colored_polygon(PackedVector2Array([Vector2(8, -6), Vector2(6, -16), Vector2(2, -8)]), col)
	_eye(Vector2(-4, -2), 3.5, Vector2(look.x * flip, look.y))
	_eye(Vector2(4, -2), 3.5, Vector2(look.x * flip, look.y))
	ci.draw_colored_polygon(PackedVector2Array([Vector2(-3, 4), Vector2(-1.5, 8), Vector2(0, 4)]), WHITE)
	ci.draw_colored_polygon(PackedVector2Array([Vector2(1, 4), Vector2(2.5, 8), Vector2(4, 4)]), WHITE)
	_xf(Vector2.ZERO)


func _boar(s: Vector2, flip: float, et: float, fl: float, look: Vector2, sc: float, iron: bool, angry: bool) -> void :
	var run: = sin(et * 16.0)
	_ell(s + Vector2(0, 16 * sc), 24 * sc, 6 * sc, Color(0, 0, 0, 0.2))
	_xf(s + Vector2(0, - absf(run) * 2.0 * sc), 0.0, Vector2(flip * sc, sc))
	var col: = _tint(Color(0.48, 0.32, 0.22) if not iron else Color(0.42, 0.36, 0.34), fl)
	for q in 4:
		var x: = -14.0 + q * 9.0
		ci.draw_line(Vector2(x, 6), Vector2(x + run * (3.0 if q % 2 == 0 else -3.0), 15), INK, 4.0)
	_ell(Vector2(-2, 0), 22.0, 13.0, col, 2.5)
	for q in 5:
		ci.draw_line(Vector2(-16 + q * 6, -11), Vector2(-18 + q * 6, -17), INK, 2.0)
	if iron:
		var metal: = Color(0.7, 0.74, 0.8)
		for q in 3:
			var r: = Rect2(-18 + q * 11, -10, 10, 14)
			ci.draw_rect(r, metal)
			ci.draw_rect(r, INK, false, 1.5)
			ci.draw_circle(r.get_center(), 1.5, metal.darkened(0.4))
	_disc(Vector2(16, -2), 11.0, col.lightened(0.05), 2.5)
	_ell(Vector2(26, 1), 6.0, 5.0, Color(0.85, 0.55, 0.55), 2.0)
	ci.draw_circle(Vector2(25, 0), 1.2, INK)
	ci.draw_circle(Vector2(28, 0), 1.2, INK)
	ci.draw_polyline(PackedVector2Array([Vector2(22, 5), Vector2(27, 9), Vector2(30, 4)]), WHITE, 3.0)
	ci.draw_polyline(PackedVector2Array([Vector2(22, 5), Vector2(27, 9), Vector2(30, 4)]), INK, 1.0)
	ci.draw_colored_polygon(PackedVector2Array([Vector2(10, -10), Vector2(8, -20), Vector2(16, -12)]), col.darkened(0.2))
	if iron:
		ci.draw_colored_polygon(PackedVector2Array([Vector2(6, -12), Vector2(10, -16), Vector2(24, -12), Vector2(24, -6), Vector2(8, -6)]), Color(0.7, 0.74, 0.8))
		ci.draw_polyline(PackedVector2Array([Vector2(6, -12), Vector2(10, -16), Vector2(24, -12), Vector2(24, -6), Vector2(8, -6), Vector2(6, -12)]), INK, 1.5)
	if angry:
		ci.draw_circle(Vector2(17, -4), 3.2, Color(1, 0.15, 0.1))
		ci.draw_line(Vector2(12, -9), Vector2(21, -6), INK, 2.0)
	else:
		_eye(Vector2(17, -4), 3.5, Vector2(look.x * flip, look.y))
	_xf(Vector2.ZERO)


func _cursed_scarecrow(s: Vector2, flip: float, et: float, fl: float, look: Vector2, sc: float, boss: bool, half: bool) -> void :
	var sway: = sin(et * 2.0) * 0.12
	_ell(s + Vector2(0, 24 * sc), 18 * sc, 5 * sc, Color(0, 0, 0, 0.25))
	if boss:
		var a: = 0.18 + 0.08 * sin(anim * 4.0)
		ci.draw_circle(s + Vector2(0, -6 * sc), 30.0 * sc, Color(0.45, 0.15, 0.7, a))
	_xf(s + Vector2(0, sin(et * 3.0) * 2.0 * sc), sway, Vector2(flip * sc, sc))
	var wood: = Color(0.3, 0.22, 0.2)
	ci.draw_line(Vector2(0, 4), Vector2(0, 24), INK, 5.0)
	ci.draw_line(Vector2(0, 4), Vector2(0, 23), wood, 2.5)
	ci.draw_line(Vector2(-22, -4), Vector2(22, -4), INK, 6.0)
	ci.draw_line(Vector2(-21, -4), Vector2(21, -4), wood, 3.0)
	var cloth: = _tint(Color(0.22, 0.2, 0.28) if boss else Color(0.35, 0.3, 0.28), fl)
	var sh: = PackedVector2Array([Vector2(-12, -10), Vector2(12, -10), Vector2(15, 12), Vector2(8, 8), Vector2(3, 14), Vector2(-3, 8), Vector2(-9, 14), Vector2(-15, 10)])
	ci.draw_colored_polygon(sh, cloth)
	sh.append(sh[0])
	ci.draw_polyline(sh, INK, 2.0, true)
	if boss:
		# capa esfarrapada
		var cape: = PackedVector2Array([Vector2(-12, -10), Vector2(-26, 18), Vector2(-18, 14), Vector2(-12, 22), Vector2(-6, 14)])
		ci.draw_colored_polygon(cape, Color(0.12, 0.08, 0.16))
	for sx in [-1.0, 1.0]:
		for q in 3:
			var a: = (q - 1) * 0.45
			ci.draw_line(Vector2(sx * 22, -4), Vector2(sx * 22, -4) + Vector2(sx * cos(a), sin(a)) * 7.0, Color(0.45, 0.38, 0.25), 1.5)
	var head: = Vector2(0, -18)
	var sack: = _tint(Color(0.62, 0.5, 0.36) if not boss else Color(0.25, 0.22, 0.3), fl)
	_disc(head, 10.0, sack, 2.0)
	var glow: = Color(1.0, 0.85, 0.2) if not boss else (Color(0.85, 0.3, 1.0) if not half else Color(1, 0.25, 0.25))
	var fk: = 0.75 + 0.25 * sin(anim * 13.0 + et)
	for sx in [-1.0, 1.0]:
		ci.draw_colored_polygon(PackedVector2Array([head + Vector2(sx * 6, -4), head + Vector2(sx * 2, -1), head + Vector2(sx * 7, 1)]), Color(glow, fk))
	ci.draw_line(head + Vector2(-5, 5), head + Vector2(5, 5), INK, 1.5)
	for q in 4:
		ci.draw_line(head + Vector2(-4.5 + q * 3, 3), head + Vector2(-4.5 + q * 3, 7), INK, 1.0)
	var hat: = PackedVector2Array([head + Vector2(-14, -6), head + Vector2(14, -8), head + Vector2(4, -12), head + Vector2(6, -26), head + Vector2(-4, -12)])
	ci.draw_colored_polygon(hat, Color(0.18, 0.14, 0.2) if boss else Color(0.4, 0.3, 0.22))
	hat.append(hat[0])
	ci.draw_polyline(hat, INK, 1.5, true)
	if boss:
		# foice nas costas
		ci.draw_line(Vector2(14, 18), Vector2(20, -30), INK, 3.5)
		ci.draw_line(Vector2(14, 18), Vector2(20, -30), Color(0.4, 0.3, 0.25), 2.0)
		ci.draw_arc(Vector2(10, -28), 11.0, -0.4, 1.6, 8, Color(0.85, 0.88, 0.95), 3.0)
	_xf(Vector2.ZERO)


func _moth(s: Vector2, flip: float, et: float, fl: float, look: Vector2) -> void :
	var flap: = absf(sin(et * 14.0))
	_ell(s + Vector2(0, 22), 12, 3, Color(0, 0, 0, 0.14))
	_xf(s + Vector2(0, -10 + sin(et * 3.0) * 3.0), 0.0, Vector2(flip, 1))
	var wing: = _tint(Color(0.86, 0.78, 0.55), fl)
	for sx in [-1.0, 1.0]:
		var w1: = PackedVector2Array([Vector2(sx * 3, -2), Vector2(sx * (10 + 10 * flap), -18), Vector2(sx * (24 * (0.4 + 0.6 * flap)), -10), Vector2(sx * 6, 2)])
		ci.draw_colored_polygon(w1, wing)
		w1.append(w1[0])
		ci.draw_polyline(w1, INK, 1.8, true)
		var w2: = PackedVector2Array([Vector2(sx * 3, 1), Vector2(sx * (16 * (0.4 + 0.6 * flap)), 8), Vector2(sx * (10 * (0.4 + 0.6 * flap)), 14), Vector2(sx * 2, 5)])
		ci.draw_colored_polygon(w2, wing.darkened(0.12))
		w2.append(w2[0])
		ci.draw_polyline(w2, INK, 1.5, true)
		ci.draw_circle(Vector2(sx * (12 * (0.4 + 0.6 * flap) + 2), -10), 3.0, Color(0.55, 0.35, 0.7))
	_ell(Vector2(0, 2), 4.5, 10.0, _tint(Color(0.7, 0.58, 0.4), fl), 1.8)
	ci.draw_line(Vector2(-2, -8), Vector2(-7, -18), INK, 1.5)
	ci.draw_line(Vector2(2, -8), Vector2(7, -18), INK, 1.5)
	_eye(Vector2(-2.5, -6), 2.6, look)
	_eye(Vector2(2.5, -6), 2.6, look)
	if fmod(et, 0.5) < 0.25:
		ci.draw_circle(Vector2(rng.randf_range(-12, 12), 14), 1.5, Color(1, 0.95, 0.7, 0.7))
	_xf(Vector2.ZERO)


func _hopper_king(s: Vector2, flip: float, et: float, fl: float, look: Vector2, half: bool) -> void :
	var ph: = fmod(et, 6.0)
	var hop: = 0.0
	if ph >= 3.4 and ph < 4.2:
		hop = sin((ph - 3.4) / 0.8 * PI) * 70.0
	_ell(s + Vector2(0, 40), 50, 14, Color(0, 0, 0, 0.25))
	var b: = s + Vector2(0, - hop)
	# capa real
	var cape: = PackedVector2Array([b + Vector2(-20 * flip, -20), b + Vector2(-70 * flip, 26 + sin(anim * 4.0) * 6.0), b + Vector2(-30 * flip, 30)])
	ci.draw_colored_polygon(cape, _tint(Color(0.75, 0.15, 0.2), fl))
	cape.append(cape[0])
	ci.draw_polyline(cape, INK, 3.0, true)
	_hopper(b + Vector2(0, 0), flip * 1.0, et, fl, look)
	_xf(Vector2.ZERO)
	# o _hopper desenha pequeno: redesenha grande por cima
	_xf(b, 0.0, Vector2(flip * 3.2, 3.2))
	var col: = _tint(Color(0.45, 0.78, 0.25) if not half else Color(0.75, 0.7, 0.2), fl)
	ci.draw_polyline(PackedVector2Array([Vector2(-4, 0), Vector2(-12, -12), Vector2(-16, 9)]), INK, 3.5)
	ci.draw_polyline(PackedVector2Array([Vector2(-4, 0), Vector2(-12, -12), Vector2(-16, 9)]), col.darkened(0.2), 2.0)
	_ell(Vector2(-2, 0), 13.0, 7.0, INK)
	_ell(Vector2(-2, 0), 11.2, 5.8, col)
	ci.draw_colored_polygon(PackedVector2Array([Vector2(-11, -3), Vector2(4, -6), Vector2(-6, -9)]), col.darkened(0.15))
	_disc(Vector2(9, -2), 7.0, col, 1.5)
	ci.draw_line(Vector2(10, -8), Vector2(18, -18), INK, 1.2)
	ci.draw_line(Vector2(7, -8), Vector2(10, -19), INK, 1.2)
	_eye(Vector2(11, -4), 4.0, Vector2(look.x * flip, look.y))
	var gold: = Color(1.0, 0.8, 0.15)
	var cr: = PackedVector2Array([Vector2(2, -8), Vector2(1, -16), Vector2(5, -12), Vector2(8, -18), Vector2(11, -12), Vector2(15, -16), Vector2(14, -8)])
	ci.draw_colored_polygon(cr, gold)
	cr.append(cr[0])
	ci.draw_polyline(cr, INK, 0.8, true)
	_xf(Vector2.ZERO)


func _hero(s: Vector2) -> void :
	var moving: = sim.move.length() > 0.1 or sim.dash_t > 0.0
	var flip: = -1.0 if sim.face.x < -0.1 else 1.0
	var dir: = 1
	if absf(sim.face.y) > absf(sim.face.x) * 1.2:
		dir = 0 if sim.face.y > 0.0 else 2
	var hurt: = sim.hurt_t > 0.0 and fmod(anim, 0.12) < 0.06
	if sim.dash_t > 0.0:
		for q in 3:
			var o: = - sim.dash_dir * (18.0 + q * 18.0)
			ci.draw_circle(s + o, 22.0 - q * 5.0, Color(1, 1, 1, 0.3 - q * 0.08))
	if sim.invis_t > 0.0:
		_ell(s + Vector2(0, -6), 34, 30, Color(0.7, 0.7, 0.75, 0.35 + 0.1 * sin(anim * 9.0)))
	var blink: = sim.invuln_t > 0.0 and sim.dash_t <= 0.0 and sim.invis_t <= 0.0 and fmod(anim, 0.16) < 0.08
	var hk: = 0.42 * HERO_IA_ESC if SPR.enabled else 0.42
	# anel no chão marcando o jogador
	var ft: = s + Vector2(0, -6 + 88.0 * hk)
	var pu: = 0.5 + 0.5 * sin(anim * 4.0)
	_ell(ft, 46.0 * hk + 8.0, 16.0 * hk + 4.0, Color(1.0, 0.95, 0.55, 0.16 + 0.08 * pu))
	var ring: = PackedVector2Array()
	for q in 33:
		var a: = q * TAU / 32.0
		ring.append(ft + Vector2(cos(a) * (46.0 * hk + 8.0), sin(a) * (16.0 * hk + 4.0)))
	ci.draw_polyline(ring, Color(1.0, 0.92, 0.45, 0.65 + 0.25 * pu), 3.0, true)
	if not blink:
		ART.hero(ci, sim.hero, hero_lv_, s + Vector2(0, -6), hk, anim, flip, moving, hurt, false, dir, true)
	if sim.invis_t > 0.0:
		# fumaça do Pato-Ninja por cima
		for q in 6:
			var a: = anim * 2.0 + q * TAU / 6.0
			_disc(s + Vector2(cos(a) * 18.0, -8 + sin(a) * 14.0), 16.0, Color(0.78, 0.78, 0.84, 0.7), 0.0)


func _forks() -> void :
	var l: int = sim.lv.get("forcado", 0)
	if l == 0:
		return
	var c: = _w2s(sim.pos)
	var fr: = sim.fork_r()
	ci.draw_arc(c, fr, 0.0, TAU, 56, Color(1, 1, 1, 0.1), 18.0, true)
	for f in l:
		var a: float = sim.fork_a + TAU * f / l
		var fp: = c + Vector2.RIGHT.rotated(a) * fr
		var tang: = Vector2.RIGHT.rotated(a + PI * 0.5)
		var rad: = Vector2.RIGHT.rotated(a)
		# rastro de vento atrás do garfo
		for q in 4:
			var a1: = a - 0.08 - q * 0.16
			ci.draw_arc(c, fr + (q - 1.5) * 3.0, a1 - 0.2, a1, 6, Color(0.85, 0.95, 1.0, 0.45 - q * 0.1), 10.0 - q * 2.0, true)
		var h0: = fp - tang * 24.0
		var h1: = fp + tang * 8.0
		ci.draw_line(h0, h1, INK, 8.0)
		ci.draw_line(h0, h1, Color(0.72, 0.5, 0.28), 4.5)
		ci.draw_line(h0 + rad * 1.2, h1 + rad * 1.2, Color(0.88, 0.68, 0.42), 1.5)
		var metal: = Color(0.8, 0.84, 0.9)
		ci.draw_line(h1 - rad * 10.0, h1 + rad * 10.0, INK, 7.0)
		ci.draw_line(h1 - rad * 9.0, h1 + rad * 9.0, metal, 3.5)
		for k in 3:
			var b: = h1 + rad * (k - 1) * 8.5
			ci.draw_line(b, b + tang * 18.0, INK, 6.0)
			ci.draw_line(b, b + tang * 17.0, metal, 3.0)
			ci.draw_line(b + tang * 3.0 - rad * 0.6, b + tang * 14.0 - rad * 0.6, Color(1, 1, 1, 0.85), 1.0)
		var gl: = fmod(anim * 1.5 + f * 0.31, 1.0)
		if gl < 0.12:
			_twinkle(h1 + tang * 18.0, 0, 10.0)


func _spray() -> void :
	if sim.spray_t <= 0.0:
		return
	var c: = _w2s(sim.pos)
	var rr: = sim.spray_range()
	var d: = sim.spray_dir
	var pts: = PackedVector2Array([c])
	for k in 9:
		pts.append(c + d.rotated(-0.55 + k * 0.1375) * rr)
	ci.draw_colored_polygon(pts, Color(1.0, 0.45, 0.1, 0.18))
	var pts2: = PackedVector2Array([c])
	for k in 9:
		pts2.append(c + d.rotated(-0.3 + k * 0.075) * rr * 0.8)
	ci.draw_colored_polygon(pts2, Color(1.0, 0.75, 0.2, 0.2))
	for k in 26:
		var h: = _hash(k, int(anim * 20.0))
		var a: = (h % 100) / 100.0 * 1.1 - 0.55
		var dist: = fmod(anim * 400.0 + k * 37.0, rr)
		var u: = dist / rr
		var p: = c + d.rotated(a * (0.4 + u * 0.6)) * dist
		_flame_puff(p, 4.0 + (h % 4) + u * 9.0, u)
	var hp_: = c + d * 26.0 + Vector2(0, -6)
	_disc(hp_, 9.0, Color(0.3, 0.55, 0.85), 2.5)
	ci.draw_line(hp_, hp_ + d * 18.0, INK, 6.0)
	ci.draw_line(hp_, hp_ + d * 17.0, Color(0.3, 0.55, 0.85), 3.0)


# bola de fogo em camadas: fumaça no fim, vermelho por fora, amarelo no miolo
func _flame_puff(p: Vector2, r: float, u: float) -> void :
	if u > 0.8:
		ci.draw_circle(p + Vector2(0, - u * 10.0), r * 1.1, Color(0.35, 0.3, 0.3, 0.35 * (1.0 - u) * 5.0))
		return
	ci.draw_circle(p, r * 1.25, Color(0.95, 0.22, 0.08, 0.55 * (1.0 - u * 0.5)))
	ci.draw_circle(p, r * 0.85, Color(1.0, 0.55, 0.1, 0.85 * (1.0 - u * 0.4)))
	ci.draw_circle(p, r * 0.42, Color(1.0, 0.95, 0.55, 0.95 * (1.0 - u)))


func _seeds(view: Rect2) -> void :
	for i in sim.b_pos.size():
		var p: Vector2 = sim.b_pos[i]
		if not view.has_point(p):
			continue
		var s: = _w2s(p)
		_glow(s, 17.0, Color(0.75, 0.3, 1.0), 0.55 + 0.2 * sin(anim * 12.0 + i))
		_disc(s, 7.5, Color(0.6, 0.25, 0.85), 2.5)
		ci.draw_circle(s + Vector2(-2, -2), 3.0, Color(0.95, 0.8, 1.0))


func _shots(view: Rect2) -> void :
	var wood: = Color(0.72, 0.5, 0.28)
	for i in sim.f_pos.size():
		var life: float = sim.f_life[i]
		if life <= 0.0:
			continue
		var j: = (i + 1) % sim.f_pos.size()
		var a: = _w2s(sim.f_pos[i])
		var b: = _w2s(sim.f_pos[j])
		ci.draw_line(a + Vector2(0, -12), b + Vector2(0, -12), INK, 7.0)
		ci.draw_line(a + Vector2(0, -12), b + Vector2(0, -12), wood, 3.5)
	for i in sim.f_pos.size():
		if sim.f_life[i] <= 0.0:
			continue
		var up: = minf(1.0, (sim.f_max[i] - sim.f_life[i]) * 6.0) * minf(1.0, sim.f_life[i] * 3.0)
		var p: = _w2s(sim.f_pos[i]) + Vector2(0, (1.0 - up) * 20.0)
		_post(p, wood)
	for i in sim.p_pos.size():
		var p: Vector2 = sim.p_pos[i]
		if not view.has_point(p):
			continue
		var s: = _w2s(p)
		var vel: Vector2 = sim.p_vel[i]
		var d: = vel.normalized() if vel.length() > 1.0 else Vector2.RIGHT
		match sim.p_kind[i]:
			0:
				# grão do bodoque: rastro + grão de milho brilhante
				ci.draw_line(s - d * 26.0, s, Color(1, 0.85, 0.35, 0.22), 10.0)
				ci.draw_line(s - d * 16.0, s, Color(1, 0.95, 0.7, 0.5), 5.0)
				_xf(s, d.angle(), Vector2(1.1, 1.1))
				ci.draw_colored_polygon(KERNEL_OUT, INK)
				ci.draw_colored_polygon(KERNEL, Color(1.0, 0.8, 0.18))
				ci.draw_colored_polygon(PackedVector2Array([Vector2(-5, 1), Vector2(6, 1), Vector2(2.5, 4.5), Vector2(-4, 4)]), Color(0.92, 0.6, 0.1))
				ci.draw_circle(Vector2(1.5, -2.0), 1.8, Color(1, 1, 0.9))
				_xf(Vector2.ZERO)
			1:
				var u: float = 1.0 - sim.p_life[i] / sim.p_max[i]
				var hgt: = sin(u * PI) * 90.0
				_ell(s + Vector2(0, 6), 9.0 * (0.6 + u * 0.4), 3.5, Color(0, 0, 0, 0.15 + 0.15 * u))
				_xf(s + Vector2(0, - hgt), u * 9.0, Vector2(1.0, 1.0))
				_egg(Vector2.ZERO, 8.0, Color(1.0, 0.97, 0.88))
				_xf(Vector2.ZERO)
			2:
				# espiga-foguete: chama e fumaça saindo de trás
				for q in 6:
					var h: = _hash(q + i * 5, int(anim * 30.0))
					var back: = s - d * (16.0 + q * 6.0) + Vector2(d.y, - d.x) * ((h % 9) - 4.0)
					if q < 3:
						_flame_puff(back, 7.0 - q * 1.2, q * 0.2)
					else:
						ci.draw_circle(back, 4.0 + q, Color(0.8, 0.78, 0.75, 0.35 - (q - 3) * 0.1))
				_ell(s + Vector2(0, 14), 12.0, 3.5, Color(0, 0, 0, 0.18))
				_cob(s, 0.95, 1.0, d.angle())
			4:
				var a: = anim * 18.0 + i
				# borrão do giro
				for q in 3:
					ci.draw_arc(s, 24.0 - q * 3.0, a + 1.6 - q * 0.5, a + 3.0 - q * 0.5, 10, Color(0.85, 0.92, 1.0, 0.45 - q * 0.12), 7.0 - q * 1.5, true)
				_xf(s, a, Vector2(1.3, 1.3))
				ci.draw_line(Vector2(0, 0), Vector2(0, 15), INK, 6.0)
				ci.draw_line(Vector2(0, 0), Vector2(0, 14), Color(0.6, 0.4, 0.22), 3.0)
				var bl: = PackedVector2Array()
				for q in 9:
					var u: = q / 8.0
					bl.append(Vector2(-18 * sin(u * PI * 0.8) - 2, -u * 20 + 2))
				for q in 9:
					var u: = 1.0 - q / 8.0
					bl.append(Vector2(-10 * sin(u * PI * 0.8), -u * 17 + 1))
				var ol: = bl.duplicate()
				ol.append(ol[0])
				ci.draw_polyline(ol, INK, 5.0, true)
				ci.draw_colored_polygon(bl, Color(0.82, 0.86, 0.94))
				var edge: = PackedVector2Array()
				for q in 7:
					var u: = 0.1 + q / 8.0
					edge.append(Vector2(-18 * sin(u * PI * 0.8) - 1, -u * 20 + 2))
				ci.draw_polyline(edge, Color(1, 1, 1), 2.0, true)
				_xf(Vector2.ZERO)
			6:
				# pena da Coruja
				ci.draw_line(s - d * 22.0, s, Color(0.85, 0.75, 1.0, 0.35), 6.0)
				_xf(s, d.angle(), Vector2(1.2, 1.2))
				ci.draw_colored_polygon(FEATHER_OUT, INK)
				ci.draw_colored_polygon(FEATHER, Color(0.96, 0.93, 1.0))
				ci.draw_colored_polygon(PackedVector2Array([Vector2(-10, 0), Vector2(-2, 3.5), Vector2(8, 1), Vector2(10, 0)]), Color(0.75, 0.62, 0.95))
				ci.draw_line(Vector2(-14, 0), Vector2(11, 0), Color(0.5, 0.35, 0.75), 1.4)
				_xf(Vector2.ZERO)
			3:
				var r: float = sim.p_r[i]
				var roll: float = sim.p_life[i] * 8.0
				for q in 3:
					var h: = _hash(q + i * 3, int(anim * 8.0))
					var du: = fmod(anim * 3.0 + q * 0.33, 1.0)
					ci.draw_circle(s - d * (r + 6.0 + du * 18.0) + Vector2((h % 11) - 5.0, r * 0.6 - du * 8.0), 4.0 + du * 6.0, Color(0.7, 0.58, 0.4, 0.5 * (1.0 - du)))
				_ell(s + Vector2(0, r * 0.85), r * 1.05, r * 0.3, Color(0, 0, 0, 0.22))
				_pumpkin(s, r, roll)


func _pumpkin(s: Vector2, r: float, roll: float) -> void :
	var col: = Color(0.98, 0.55, 0.15)
	_ell(s, r * 1.08 + 3.0, r * 0.95 + 3.0, INK)
	_ell(s, r * 1.08, r * 0.95, col)
	_ell(s + Vector2(r * 0.25, r * 0.2), r * 0.8, r * 0.7, col.darkened(0.08))
	var sh: = sin(roll) * r * 0.18
	for k in 3:
		var x: = (k - 1) * r * 0.48 + sh
		var rib: = PackedVector2Array()
		for q in 9:
			var v: = -0.85 + q * 0.2125
			rib.append(s + Vector2(x * cos(v * 1.2), v * r * 0.92))
		ci.draw_polyline(rib, Color(0.78, 0.33, 0.05), 2.5, true)
	_ell(s + Vector2( - r * 0.4, - r * 0.42), r * 0.2, r * 0.12, Color(1, 0.85, 0.6, 0.9))
	var sa: = Vector2(cos(roll), sin(roll))
	ci.draw_line(s + sa * r * 0.6, s + sa * r * 1.1, INK, 7.0)
	ci.draw_line(s + sa * r * 0.6, s + sa * r * 1.05, Color(0.36, 0.6, 0.22), 4.0)


func _effects() -> void :
	for f: Array in sim.fx:
		var s: = _w2s(f[0])
		var u: float = f[1] / f[2]
		var r: float = f[4]
		match int(f[3]):
			0:
				for k in 6:
					var a: = k * 1.05 + r
					var p: = s + Vector2(cos(a), sin(a)) * (6.0 + u * r * 1.6)
					ci.draw_circle(p, 5.0 * (1.0 - u), Color(1, 1, 1, 0.85 * (1.0 - u)))
				for k in 4:
					var a: = k * 1.571 + r * 0.7
					var dv: = Vector2(cos(a), sin(a))
					ci.draw_line(s + dv * (4.0 + u * 14.0), s + dv * (10.0 + u * 22.0), Color(1, 0.95, 0.6, 1.0 - u), 3.0 * (1.0 - u) + 0.5)
				ci.draw_circle(s + Vector2(0, - u * 20.0), 4.0 * (1.0 - u), Color(1, 0.84, 0.2, 1.0 - u))
			1:
				if u < 0.25:
					ci.draw_circle(s, r * (0.5 + u * 1.5), Color(1, 1, 0.9, 0.8 * (1.0 - u * 4.0)))
				ci.draw_circle(s, r * (0.4 + u * 0.6), Color(1, 0.7, 0.2, 0.35 * (1.0 - u)))
				for k in 7:
					var a: = k * 0.9 + r
					var rp: = s + Vector2(cos(a), sin(a) * 0.8) * r * 0.45 * (0.3 + u) - Vector2(0, u * 18.0)
					var rr2: = r * 0.32 * (1.0 - u * 0.6)
					ci.draw_circle(rp, rr2, Color(0.95, 0.3, 0.08, 0.8 * (1.0 - u)))
					ci.draw_circle(rp, rr2 * 0.6, Color(1, 0.75, 0.25, 0.9 * (1.0 - u)))
				ci.draw_arc(s, r * (0.4 + u * 0.75), 0.0, TAU, 36, Color(1, 0.95, 0.75, 1.0 - u), 7.0 * (1.0 - u) + 1.0, true)
				for k in 8:
					var a: = k * 0.785 + 0.3
					var dp: = s + Vector2(cos(a), sin(a)) * r * u * 1.05 - Vector2(0, sin(u * PI) * 16.0)
					_disc(dp, 4.5 * (1.0 - u) + 0.5, Color(0.45, 0.32, 0.2, 1.0 - u), 0.0)
			2:
				ci.draw_circle(s, 9.0 * (1.0 - u), Color(1, 1, 0.8, 1.0 - u))
			3:
				ci.draw_arc(s, r * u + 20.0, 0.0, TAU, 32, Color(1, 0.85, 0.2, 1.0 - u), 8.0 * (1.0 - u) + 1.0, true)
			4:
				ci.draw_circle(s, r * u * 1.5, Color(1, 0.9, 0.4, 0.5 * (1.0 - u)))
				for k in 12:
					var a: = k * 0.52
					ci.draw_circle(s + Vector2(cos(a), sin(a)) * r * u * 1.8, 9.0 * (1.0 - u), Color(0.25, 0.2, 0.3, 1.0 - u))
			6:
				# raio da Coruja: zigue-zague do céu até a praga
				var to: = _w2s(f[5])
				var pts: = PackedVector2Array([s])
				var n: = 6
				for q in range(1, n):
					var h: = _hash(q, int(f[1] * 30.0) + int(r))
					pts.append(s.lerp(to, float(q) / n) + Vector2((h % 30) - 15.0, (h / 30 % 20) - 10.0))
				pts.append(to)
				ci.draw_polyline(pts, Color(0.5, 0.7, 1.0, 0.6 * (1.0 - u)), 9.0, true)
				ci.draw_polyline(pts, Color(1, 1, 1, 1.0 - u), 3.0, true)
				ci.draw_circle(to, 14.0 * (1.0 - u), Color(0.7, 0.85, 1.0, 0.8 * (1.0 - u)))
			7:
				# badalada do sino
				ci.draw_circle(s, r * u, Color(1, 0.85, 0.3, 0.18 * (1.0 - u)))
				ci.draw_arc(s, r * u, 0.0, TAU, 48, Color(1, 0.8, 0.2, 1.0 - u), 10.0 * (1.0 - u) + 2.0, true)
				ci.draw_arc(s, r * u * 0.75, 0.0, TAU, 40, Color(1, 1, 0.8, 0.7 * (1.0 - u)), 3.0, true)
			8:
				# mugido / arroto: ondas
				for q in 3:
					var rr: = r * clampf(u * 1.2 - q * 0.15, 0.0, 1.0)
					ci.draw_arc(s, rr, 0.0, TAU, 40, Color(0.95, 0.95, 1.0, 0.7 * (1.0 - u)), 6.0, true)
				_txt("MUUU!" if sim.hero == "heroi_vaca" else "BUURP!", s.x, s.y - 50 - u * 30, 26, Color(1, 1, 1, 1.0 - u), 6, Color(INK, 1.0 - u), 200)
			9, 10:
				var col: = Color(0.5, 0.25, 0.7, 0.6 * (1.0 - u)) if int(f[3]) == 9 else Color(0.8, 0.8, 0.85, 0.75 * (1.0 - u))
				for q in 7:
					var a: = q * 0.9 + r
					ci.draw_circle(s + Vector2(cos(a), sin(a) * 0.7) * r * (0.3 + u * 0.7), r * 0.4 * (1.0 - u * 0.5), col)
			5:
				ci.draw_arc(s, r * (0.3 + u), 0.0, TAU, 40, Color(0.55, 0.38, 0.2, 1.0 - u), 14.0 * (1.0 - u) + 2.0, true)
				for k in 10:
					var a: = k * 0.63
					ci.draw_circle(s + Vector2(cos(a), sin(a) * 0.6) * r * u - Vector2(0, sin(u * PI) * 30.0), 7.0 * (1.0 - u), Color(0.45, 0.3, 0.17, 1.0 - u))



func _boss_arrows(view: Rect2) -> void :
	var area: = Rect2( - canvas.position, HUD_SZ)
	for i in sim.e_pos.size():
		if not is_boss(sim.e_kind[i]) or view.grow(-60).has_point(sim.e_pos[i]):
			continue
		var d: = (sim.e_pos[i] - cam).normalized()
		var c: = area.get_center()
		var p: = c + d * minf((area.size.x * 0.5 - 40.0) / maxf(absf(d.x), 0.01), (area.size.y * 0.5 - 40.0) / maxf(absf(d.y), 0.01))
		p = p.clamp(area.position + Vector2(40, 130), area.end - Vector2(40, 90))
		var tri: = PackedVector2Array([p + d * 22.0, p + d.rotated(2.4) * 18.0, p + d.rotated(-2.4) * 18.0])
		ci.draw_colored_polygon(tri, Color(0.9, 0.2, 0.2))
		tri.append(tri[0])
		ci.draw_polyline(tri, INK, 3.0, true)



func _paint_hud() -> void :
	ci = hud
	var sz: = HUD_SZ
	if phase != "play":
		return
	var xb: = Rect2(78, 10, sz.x - 96, 24)
	ci.draw_style_box(sb_slot, xb)
	var need: = xp_need(sim.level)
	var f: = clampf(float(sim.xp) / need, 0.0, 1.0)
	if f > 0.0:
		ci.draw_rect(Rect2(xb.position + Vector2(5, 5), Vector2((xb.size.x - 10) * f, xb.size.y - 12)), Color(1.0, 0.8, 0.18))
		ci.draw_rect(Rect2(xb.position + Vector2(5, 5), Vector2((xb.size.x - 10) * f, 4)), Color(1, 0.95, 0.6))
	_disc(Vector2(50, 24), 24.0, Color(0.3, 0.72, 0.25), 3.5)
	_txt(str(sim.level), 50, 34, 26, WHITE, 6)
	var cx: = sz.x * 0.5
	ci.draw_style_box(sb_panel, Rect2(cx - 110, 42, 220, 54))
	var big: = ""
	var small: = ""
	var hurry: = false
	match sim.goal:
		"derrote":
			big = "%d / %d" % [mini(sim.night_kills, sim.goal_n), sim.goal_n]
			small = "pragas · faltam %s" % PL.clock_txt(sim.time_left())
			hurry = sim.time_left() < 15.0
		"chefe":
			if sim.boss_t0 < 0.0:
				big = PL.clock_txt(maxf(0.0, sim.goal_t - sim.clock))
				small = "até %s chegar" % PL.boss_name(sim.boss_kind, true)
			else:
				big = PL.clock_txt(sim.clock - sim.boss_t0)
				small = "derrote %s!" % PL.boss_name(sim.boss_kind, true)
		"proteja":
			big = PL.clock_txt(sim.time_left())
			small = "proteja a plantação"
			hurry = sim.time_left() < 10.0
		_:
			big = PL.clock_txt(sim.time_left())
			small = "até amanhecer"
			hurry = sim.time_left() < 10.0
	_txt(big, cx, 84, 36, WHITE if not hurry or fmod(anim, 0.6) < 0.4 else Color(1, 0.85, 0.3), 8)
	_txt(small, cx, 118, 19, Color(1, 0.95, 0.8), 6, INK, 500)
	var y: = 128.0
	if sim.crop_on:
		_bar(Rect2(cx - 140, y, 280, 26), sim.crop_hp / sim.crop_max, Color(0.4, 0.8, 0.3), "Plantação", sim.crop_hurt > 0.0)
		y += 34.0
	var bi: = sim.boss_index()
	if bi >= 0:
		_bar(Rect2(cx - 230, y, 460, 28), sim.e_hp[bi] / sim.e_max[bi], Color(0.9, 0.25, 0.25), K_NAME[sim.e_kind[bi]], sim.e_flash[bi] > 0.0)
	var hb: = Rect2(20, 48, 240, 30)
	ci.draw_style_box(sb_panel, hb)
	var hf: = clampf(sim.hp / sim.max_hp, 0.0, 1.0)
	ci.draw_rect(Rect2(hb.position + Vector2(36, 7), Vector2((hb.size.x - 46) * hf, 13)), Color(0.92, 0.28, 0.28))
	ci.draw_rect(Rect2(hb.position + Vector2(36, 7), Vector2((hb.size.x - 46) * hf, 4)), Color(1, 0.6, 0.6))
	_heart(hb.position + Vector2(19, 14), 1.0)
	_txt("%d / %d" % [ceili(sim.hp), int(sim.max_hp)], hb.position.x + 36 + (hb.size.x - 46) * 0.5, hb.position.y + 21, 15, WHITE, 5, INK, 200)
	if sim.revive > 0:
		ART.item(ci, "gear_pena", Rect2(hb.end.x + 2, hb.position.y - 4, 38, 38), anim)
	# trilha da partida (noite atual acesa)
	_run_trail(Vector2(20, 88))
	var kb: = Rect2(sz.x - 200, 48, 180, 30)
	ci.draw_style_box(sb_panel, kb)
	_crow(kb.position + Vector2(22, 16), 0.65, 1.0, anim, 0.0, Vector2.RIGHT, false)
	_txt("%d pragas" % sim.kills, kb.position.x + 108, kb.position.y + 23, 19, WHITE, 5, INK, 140)
	if sim.mod != "":
		_txt(String(PL.MOD_SHORT.get(sim.mod, "")), kb.get_center().x, kb.end.y + 24, 17, Color(0.85, 0.7, 1.0), 5, INK, 200)
	if sim.pim > 0:
		_txt("Pimenta %d" % sim.pim, kb.get_center().x, kb.end.y + (46 if sim.mod != "" else 24), 17, Color(1, 0.55, 0.4), 5, INK, 200)
	var x: = 20.0
	for id: String in WEAPONS + PASSIVES:
		var l: int = sim.lv.get(id, 0)
		if l == 0:
			continue
		var ml: = sim.max_lv(id)
		var r: = Rect2(x, sz.y - 70, 56 + (ml - 3) * 12, 56)
		ci.draw_style_box(sb_slot, r)
		_icon(id, r.get_center() + Vector2(0, -4), 0.5)
		for k in ml:
			_disc(Vector2(r.position.x + 14 + k * 14, r.end.y - 7), 4.5, Color(1, 0.8, 0.15) if k < l else Color(0.7, 0.66, 0.6), 1.5)
		x += r.size.x + 6.0
	var off: = canvas.position
	if joy_on:
		ci.draw_circle(joy_o + off, 62.0, Color(1, 1, 1, 0.18))
		ci.draw_arc(joy_o + off, 62.0, 0.0, TAU, 40, Color(1, 1, 1, 0.6), 4.0, true)
		var kp: = joy_o + off + (joy_p - joy_o).limit_length(60.0)
		_disc(kp, 26.0, Color(1, 1, 1, 0.75), 3.0)
	elif robot:
		var o: = Vector2(sz.x - 110, sz.y - 100)
		ci.draw_circle(o, 62.0, Color(1, 1, 1, 0.18))
		ci.draw_arc(o, 62.0, 0.0, TAU, 40, Color(1, 1, 1, 0.6), 4.0, true)
		_disc(o + sim.move * 50.0, 26.0, Color(1, 1, 1, 0.75), 3.0)
		_txt("robô", o.x, o.y + 88, 16, WHITE, 5, INK, 200)
	elif sim.t < 4.0:
		_txt("Arraste o dedo para andar", sz.x * 0.5, sz.y - 40, 26, WHITE, 8)
	if not sim.choices.is_empty():
		_cards()
	if dawn_t >= 0.0:
		var u: = 1.0 - clampf(dawn_t / 1.2, 0.0, 1.0)
		ci.draw_rect(Rect2( - canvas.position, canvas.size), Color(1.0, 0.85, 0.55, 0.25 + 0.35 * u))
	if banner_t > 0.0:
		var a: = minf(1.0, banner_t * 2.0)
		var by: = 210.0 + (1.0 - minf(1.0, (2.4 - banner_t) * 6.0)) * -30.0
		_txt(banner, sz.x * 0.5, by, 44, Color(1, 0.92, 0.4, a), 10, Color(INK, a))
		if banner2 != "":
			_txt(banner2, sz.x * 0.5, by + 48, 28, Color(1, 1, 1, a), 7, Color(INK, a))
		elif end_t >= 0.0 and new_medals > 0:
			_txt("Medalha nova no Almanaque!", sz.x * 0.5, by + 48, 26, Color(1, 1, 1, a), 7, Color(INK, a))
	if end_t >= 0.0:
		ci.draw_rect(Rect2( - canvas.position, canvas.size), Color(0, 0, 0, 0.25 * (1.0 - end_t / 1.8)))


# bolinhas das noites da partida; chefes com caveira-abóbora, a atual pulsa
func _run_trail(o: Vector2) -> void :
	var nights: Array = plan["nights"]
	var step: = 30.0
	for i in nights.size():
		var c: = o + Vector2(14 + i * step, 12)
		if i < nights.size() - 1:
			ci.draw_line(c, c + Vector2(step, 0), INK if i >= night_i else Color(1, 0.8, 0.2), 4.0)
	for i in nights.size():
		var nt: Dictionary = nights[i]
		var c: = o + Vector2(14 + i * step, 12)
		var boss: bool = nt["goal"] == "chefe"
		var r: = 11.0 if boss else 8.0
		if i == night_i:
			r += 2.0 + sin(anim * 6.0) * 1.5
		var col: Color = (MAP_GRASS[int(nt["map"])] as Color)
		if i < night_i:
			col = Color(1, 0.8, 0.2)
		elif bool(nt.get("final", false)):
			col = Color(0.85, 0.2, 0.2)
		elif boss:
			col = Color(0.95, 0.5, 0.15)
		_disc(c, r, col, 2.5)
		if boss:
			ci.draw_circle(c + Vector2(-3, -1), 2.0, INK)
			ci.draw_circle(c + Vector2(3, -1), 2.0, INK)
			ci.draw_line(c + Vector2(-4, 4), c + Vector2(4, 4), INK, 1.5)


func _bar(r: Rect2, f: float, col: Color, label: String, flash: bool) -> void :
	ci.draw_style_box(sb_panel, r)
	var inner: = Rect2(r.position + Vector2(6, 6), Vector2((r.size.x - 12) * clampf(f, 0.0, 1.0), r.size.y - 12))
	ci.draw_rect(inner, col if not flash else col.lightened(0.5))
	ci.draw_rect(Rect2(inner.position, Vector2(inner.size.x, 3)), col.lightened(0.35))
	_txt(label, r.get_center().x, r.position.y + r.size.y * 0.5 + 6, 16, WHITE, 5, INK, r.size.x)


func _heart(c: Vector2, sc: float) -> void :
	_xf(c, 0.0, Vector2(sc, sc))
	var pts: = PackedVector2Array()
	for k in 24:
		var t: = k / 24.0 * TAU
		pts.append(Vector2(16 * pow(sin(t), 3), - (13 * cos(t) - 5 * cos(2 * t) - 2 * cos(3 * t) - cos(4 * t))) * 0.7)
	ci.draw_colored_polygon(pts, Color(0.92, 0.28, 0.28))
	pts.append(pts[0])
	ci.draw_polyline(pts, INK, 2.5, true)
	_xf(Vector2.ZERO)



func _icon(id: String, c: Vector2, sc: float) -> void :
	if id in ["foice", "sino", "pimenta"]:
		ART.weapon_icon(ci, id, c, sc, anim)
		return
	_xf(c, 0.0, Vector2(sc, sc))
	var z: = Vector2.ZERO
	match id:
		"bodoque":
			ci.draw_polyline(PackedVector2Array([Vector2(0, 40), Vector2(0, 5), Vector2(-20, -30)]), INK, 12.0)
			ci.draw_line(Vector2(0, 5), Vector2(20, -30), INK, 12.0)
			ci.draw_polyline(PackedVector2Array([Vector2(0, 40), Vector2(0, 5), Vector2(-20, -30)]), Color(0.72, 0.5, 0.28), 7.0)
			ci.draw_line(Vector2(0, 5), Vector2(20, -30), Color(0.72, 0.5, 0.28), 7.0)
			ci.draw_polyline(PackedVector2Array([Vector2(-20, -30), Vector2(0, -8), Vector2(20, -30)]), Color(0.9, 0.3, 0.3), 3.0)
			_disc(Vector2(0, -12), 8.0, Color(1.0, 0.84, 0.2), 3.0)
		"forcado":
			ci.draw_line(Vector2(0, 42), Vector2(0, -10), INK, 10.0)
			ci.draw_line(Vector2(0, 40), Vector2(0, -10), Color(0.72, 0.5, 0.28), 6.0)
			ci.draw_line(Vector2(-18, -10), Vector2(18, -10), INK, 9.0)
			for k in 3:
				ci.draw_line(Vector2(-16 + k * 16, -10), Vector2(-16 + k * 16, -40), INK, 8.0)
				ci.draw_line(Vector2(-16 + k * 16, -10), Vector2(-16 + k * 16, -38), Color(0.82, 0.85, 0.9), 4.0)
			ci.draw_line(Vector2(-16, -10), Vector2(16, -10), Color(0.82, 0.85, 0.9), 5.0)
		"ovo":
			_xf(c, 0.0, Vector2(sc, sc * 1.25))
			_disc(z, 26.0, Color(1.0, 0.97, 0.88), 4.0)
			ci.draw_circle(Vector2(-8, -8), 6.0, WHITE)
			_xf(c, 0.0, Vector2(sc, sc))
			ci.draw_polyline(PackedVector2Array([Vector2(-22, 6), Vector2(-12, -2), Vector2(-4, 8), Vector2(4, -2), Vector2(12, 8), Vector2(22, 0)]), Color(0.9, 0.5, 0.15), 4.0)
		"regador":
			ci.draw_line(Vector2(14, -4), Vector2(44, -26), INK, 11.0)
			ci.draw_line(Vector2(14, -4), Vector2(43, -25), Color(0.85, 0.3, 0.15), 6.0)
			var can: = Rect2(-30, -20, 46, 44)
			ci.draw_rect(can.grow(3.5), INK)
			ci.draw_rect(can, Color(0.85, 0.3, 0.15))
			ci.draw_rect(Rect2(-30, -20, 46, 8), Color(0.95, 0.55, 0.25))
			ci.draw_arc(Vector2(-7, -22), 16.0, PI, TAU, 12, INK, 5.0)
			for k in 3:
				ci.draw_circle(Vector2(48 + k * 5, -26 + k * 9), 6.0 - k, Color(1.0, 0.6 - k * 0.15, 0.1))
		"espiga":
			_xf(Vector2.ZERO)
			_cob(c + Vector2(4, 4) * sc, 2.0 * sc, 1.0, -0.7)
			_xf(c, 0.0, Vector2(sc, sc))
			ci.draw_arc(Vector2(-6, 14), 32.0, 1.6, 3.0, 10, Color(1, 1, 1, 0.8), 3.0)
		"cerca":
			var wood: = Color(0.72, 0.5, 0.28)
			ci.draw_line(Vector2(-40, -6), Vector2(40, -6), INK, 9.0)
			ci.draw_line(Vector2(-40, -6), Vector2(40, -6), wood, 5.0)
			ci.draw_line(Vector2(-40, 14), Vector2(40, 14), INK, 9.0)
			ci.draw_line(Vector2(-40, 14), Vector2(40, 14), wood, 5.0)
			for k in 3:
				_post(Vector2(-28 + k * 28, 26), wood)
		"abobora":
			_disc(Vector2(0, 6), 32.0, Color(0.98, 0.55, 0.15), 4.0)
			for o in [-14.0, 0.0, 14.0]:
				ci.draw_line(Vector2(o, -22), Vector2(o * 1.3, 34), Color(0.82, 0.4, 0.08), 3.0)
			ci.draw_line(Vector2(0, -24), Vector2(6, -38), INK, 9.0)
			ci.draw_line(Vector2(0, -24), Vector2(6, -37), Color(0.36, 0.6, 0.22), 5.0)
			for k in 3:
				ci.draw_line(Vector2(-46 - k * 4, -6 + k * 12), Vector2(-36, -6 + k * 12), Color(1, 1, 1, 0.8), 3.0)
		"vida", "cura":
			var bowl: = PackedVector2Array([Vector2(-36, -4), Vector2(36, -4), Vector2(22, 26), Vector2(-22, 26)])
			ci.draw_colored_polygon(bowl, Color(0.92, 0.3, 0.3) if id == "vida" else Color(0.95, 0.75, 0.3))
			bowl.append(bowl[0])
			ci.draw_polyline(bowl, INK, 4.0, true)
			_ell(Vector2(0, -4), 36, 8, Color(1.0, 0.75, 0.4) if id == "vida" else WHITE, 3.0)
			_xf(c, 0.0, Vector2(sc, sc))
			for k in 3:
				var x: = -14.0 + k * 14.0
				ci.draw_polyline(PackedVector2Array([Vector2(x, -16), Vector2(x - 5, -26), Vector2(x + 4, -36)]), Color(1, 1, 1, 0.8), 3.5)
		"botas":
			var boot: = PackedVector2Array([Vector2(-14, -36), Vector2(8, -36), Vector2(8, 10), Vector2(34, 14), Vector2(34, 30), Vector2(-16, 30)])
			ci.draw_colored_polygon(boot, Color(0.6, 0.42, 0.25))
			boot.append(boot[0])
			ci.draw_polyline(boot, INK, 4.0, true)
			ci.draw_rect(Rect2(-14, -36, 22, 10), Color(0.98, 0.84, 0.36))
			for k in 3:
				ci.draw_line(Vector2(-42, -10 + k * 14), Vector2(-24, -10 + k * 14), Color(1, 1, 1, 0.8), 3.0)
		"ima":
			ci.draw_arc(Vector2(0, 4), 24.0, PI, TAU, 16, INK, 22.0)
			ci.draw_arc(Vector2(0, 4), 24.0, PI, TAU, 16, Color(0.85, 0.25, 0.3), 15.0)
			for sx in [-1.0, 1.0]:
				ci.draw_rect(Rect2(sx * 24.0 - 9.0, 2, 18, 22).grow(3.0), INK)
				ci.draw_rect(Rect2(sx * 24.0 - 7.5, 2, 15, 20), Color(0.85, 0.25, 0.3))
				ci.draw_rect(Rect2(sx * 24.0 - 7.5, 14, 15, 8), Color(0.85, 0.87, 0.9))
			for k in 3:
				var p: = Vector2(-16 + k * 16, 42)
				ci.draw_circle(p, 5.0, INK)
				ci.draw_circle(p, 3.5, Color(1, 0.84, 0.2))
	_xf(Vector2.ZERO)


func _cards() -> void :
	var sz: = HUD_SZ
	ci.draw_rect(Rect2( - canvas.position, canvas.size), Color(0.1, 0.06, 0.04, 0.72))
	_txt("Subiu de nível! Escolha uma melhoria", sz.x * 0.5, 96, 40, Color(1, 0.88, 0.35), 10)
	var w: = 320.0
	var h: = 420.0
	var gap: = 36.0
	var x0: = sz.x * 0.5 - (w * 3 + gap * 2) * 0.5
	var y0: = 122.0
	card_rects.clear()
	for i in sim.choices.size():
		var id: String = sim.choices[i]
		var u: Dictionary = UPG[id]
		var lift: = -10.0 if i == hot else 0.0
		var r: = Rect2(x0 + i * (w + gap), y0 + lift, w, h)
		card_rects.append(r)
		if i == hot:
			ci.draw_style_box(sb_hot, r.grow(10))
		ci.draw_style_box(sb_card, r)
		var top: = Rect2(r.position + Vector2(14, 14), Vector2(w - 28, 170))
		ci.draw_style_box(sb_top[id], top)
		_icon(id, top.get_center() + Vector2(0, 2), 1.3)
		var cur: int = sim.lv.get(id, 0)
		var ml: = sim.max_lv(id)
		var nxt: = mini(ml, cur + 1)
		if cur == 0 and id != "cura":
			var tag: = Rect2(r.position + Vector2(w - 106, 22), Vector2(84, 30))
			ci.draw_style_box(sb_new, tag)
			_txt("NOVO!", tag.get_center().x, tag.position.y + 22, 18, WHITE, 4, Ui.RED.darkened(0.5), 84)
		_txt(u["name"], r.get_center().x, r.position.y + 226, 28, INK, 0, INK, w - 20)
		if id != "cura":
			var step: = 34.0 if ml <= 3 else 28.0
			for k in ml:
				_star(Vector2(r.get_center().x - step * (ml - 1) * 0.5 + k * step, r.position.y + 258), 13.0, k < nxt, k == nxt - 1)
		var descs: Array = u["desc"]
		var desc: String = descs[clampi(nxt - 1, 0, descs.size() - 1)]
		ci.draw_multiline_string(font, r.position + Vector2(24, 312), desc, HORIZONTAL_ALIGNMENT_CENTER, w - 48, 22, 3, Color(0.35, 0.22, 0.14))
		var kind: = "Arma" if id in WEAPONS else "Ajuda"
		_txt(kind + (" · nível %d" % nxt if id != "cura" else ""), r.get_center().x, r.end.y - 24, 18, Color(0.5, 0.36, 0.24), 0, INK, w - 20)


func _star(c: Vector2, r: float, on: bool, fresh: bool) -> void :
	var pts: = PackedVector2Array()
	for k in 10:
		var a: = - PI * 0.5 + k * PI / 5.0
		pts.append(c + Vector2(cos(a), sin(a)) * (r if k % 2 == 0 else r * 0.45))
	var col: = Color(1.0, 0.78, 0.15) if on else Color(0.8, 0.76, 0.68)
	if fresh and fmod(anim, 0.5) < 0.25:
		col = col.lightened(0.35)
	ci.draw_colored_polygon(pts, col)
	pts.append(pts[0])
	ci.draw_polyline(pts, INK, 2.5, true)
