extends RefCounted




const DUNGEONS: = [
	{"name": "Brejo", "enemies": ["lodo", "corvo", "lagarta", "sapo_boi"], "mini": "rei", "boss": "jacare", 
		"levels": ["Poça Rasa", "Taboal", "Lama Funda", "Carroça na Ponte", "Vitória-Régia", "Trono de Lodo", 
			"Neblina", "Charco Escuro", "Carroça Atolada", "Pântano Velho", "Ninho de Sapo", "Toca do Barão"], 
		"variants": {4: "escolta", 9: "escolta"}}, 
	{"name": "Mina", "enemies": ["morcego", "rato_mina", "cristal", "aranha"], "mini": "golem", "boss": "britadeira", 
		"levels": ["Boca da Mina", "Trilho Torto", "Lampião Fraco", "Veio de Cristal", "Poço Escuro", "Forja do Golem", 
			"Carrinho Perdido", "Galeria Funda", "Teia Grande", "Último Óleo", "Rocha Viva", "Toca da Britadeira"], 
		"variants": {3: "lampiao", 5: "lampiao", 7: "escolta", 8: "lampiao", 10: "lampiao"}}, 
	{"name": "Torre do Corvo", "enemies": ["fantasma", "armadura", "livro", "corvo"], "mini": "gargula", "boss": "conde", 
		"levels": ["Portão Rangendo", "Escada Torta", "Biblioteca Escura", "Salão das Armaduras", "Carroça Real", "Telhado da Gárgula", 
			"Corredor Frio", "Vela Apagada", "Sótão Assombrado", "Escolta Final", "Sino da Torre", "Topo da Torre"], 
		"variants": {3: "lampiao", 5: "escolta", 8: "lampiao", 10: "escolta"}}, 
]
const PER_WORLD: = 12
const EVENTS: = ["mercador", "santuario", "armadilha"]
const VARIANT_NAME: = {"normal": "Expedição", "escolta": "Escolta", "lampiao": "No escuro"}
const VARIANT_DESC: = {
	"normal": "Desça todos os andares e vença o último inimigo.", 
	"escolta": "Leve a Carroça do Tesouro até o fim. Se ela quebrar, acabou!", 
	"lampiao": "O óleo do lampião é contado. No escuro, todo mundo tropeça e se machuca.", 
}


const ENEMIES: = {
	"lodo": {"name": "Lodo", "hp": 1.0, "atk": 1.0, "trait": ""}, 
	"corvo": {"name": "Corvo", "hp": 0.8, "atk": 1.15, "trait": "dodge"}, 
	"lagarta": {"name": "Lagarta", "hp": 1.15, "atk": 0.85, "trait": ""}, 
	"sapo_boi": {"name": "Sapo-boi", "hp": 1.25, "atk": 1.0, "trait": ""}, 
	"rei": {"name": "Rei Lodão", "hp": 1.8, "atk": 1.15, "trait": "vamp", "boss": true}, 
	"jacare": {"name": "Jacaré Barão", "hp": 2.3, "atk": 1.3, "trait": "", "boss": true}, 
	"morcego": {"name": "Morcego", "hp": 0.85, "atk": 1.0, "trait": "vamp"}, 
	"rato_mina": {"name": "Rato-mineiro", "hp": 1.0, "atk": 1.05, "trait": ""}, 
	"cristal": {"name": "Gosma de Cristal", "hp": 1.1, "atk": 0.9, "trait": "thorns"}, 
	"aranha": {"name": "Aranha da Mina", "hp": 0.9, "atk": 0.8, "trait": "double"}, 
	"golem": {"name": "Golem de Carvão", "hp": 1.9, "atk": 1.1, "trait": "armor", "boss": true}, 
	"britadeira": {"name": "Toupeira Britadeira", "hp": 2.2, "atk": 1.0, "trait": "double", "boss": true}, 
	"fantasma": {"name": "Fantasma de Lençol", "hp": 0.85, "atk": 1.05, "trait": "dodge"}, 
	"armadura": {"name": "Armadura Vazia", "hp": 1.0, "atk": 0.95, "trait": "armor"}, 
	"livro": {"name": "Livro Mordedor", "hp": 0.9, "atk": 0.8, "trait": "double"}, 
	"gargula": {"name": "Gárgula Fofoqueira", "hp": 1.9, "atk": 1.15, "trait": "thorns", "boss": true}, 
	"conde": {"name": "Conde Corvão", "hp": 2.1, "atk": 1.25, "trait": "vamp", "boss": true}, 
}
const TRAIT_NAME: = {"dodge": "Esquiva", "vamp": "Vampiro", "armor": "Blindado", "thorns": "Espinhos", "double": "Ataque duplo"}


const ROLE_OF: = {"vaca": "tanque", "porco": "tanque", "ovelha": "tanque", "galinha": "cura", "peru": "cura", 
	"coelho": "dano", "sapo": "dano"}
const ROLE_NAME: = {"tanque": "Tanque", "cura": "Curandeiro", "dano": "Brigão", "carroca": "Carroça"}
const ROLE_DESC: = {"tanque": "Apanha no lugar dos outros (e apanha menos).", "cura": "Cura o mais machucado toda rodada.", 
	"dano": "Bate mais forte e acerta mais críticos."}
const ROLE_COLOR: = {"tanque": Color(0.3, 0.5, 0.85), "cura": Color(0.3, 0.7, 0.3), "dano": Color(0.88, 0.32, 0.22), 
	"carroca": Color(0.7, 0.5, 0.25)}

const STATS: = {"galinha": [32, 6, 6], "vaca": [64, 8, 2], "coelho": [30, 7, 9], "ovelha": [52, 6, 4], 
	"porco": [58, 8, 3], "peru": [40, 7, 5], "sapo": [36, 8, 7]}
const ROLE_STATS: = {"tanque": [56, 7, 3], "cura": [38, 6, 5], "dano": [34, 8, 7]}


const BLESS: = {
	"ovo": {"name": "Ovo Explosivo", "short": "Ovo", "desc": "+30% de dano em todo golpe.", "color": Color(1.0, 0.93, 0.75)}, 
	"leite": {"name": "Leite Quente", "short": "Leite", "desc": "Cura 35% da vida de cada bicho agora.", "color": Color(0.86, 0.93, 1.0)}, 
	"lama": {"name": "Lama Boa", "short": "Lama", "desc": "Escudo de 20 no começo de cada andar.", "color": Color(0.55, 0.38, 0.22)}, 
	"suina": {"name": "Coragem Suína", "short": "Suína", "desc": "+3 de ataque para a equipe toda.", "color": Color(1.0, 0.66, 0.72)}, 
	"pena": {"name": "Pena de Ganso", "short": "Pena", "desc": "+20% de chance de golpe duplo.", "color": Color(0.95, 0.95, 1.0)}, 
	"casca": {"name": "Casca Grossa", "short": "Casca", "desc": "Recebe 20% menos dano.", "color": Color(0.7, 0.55, 0.4)}, 
	"milho": {"name": "Milho Sortudo", "short": "Milho", "desc": "+15% de chance de crítico (dano x2).", "color": Color(1.0, 0.85, 0.2)}, 
	"alface": {"name": "Alface Fresca", "short": "Alface", "desc": "Cada bicho cura 3 por rodada.", "color": Color(0.55, 0.88, 0.35)}, 
	"trufa": {"name": "Trufa Vampira", "short": "Trufa", "desc": "Cura 20% do dano que causa.", "color": Color(0.45, 0.3, 0.25)}, 
	"la": {"name": "Lã Fofa", "short": "Lã", "desc": "+20 de vida máxima (e cura 20).", "color": Color(0.98, 0.97, 0.93)}, 
	"sino": {"name": "Sino da Vaca", "short": "Sino", "desc": "12% de chance do inimigo ficar tonto.", "color": Color(0.98, 0.78, 0.2)}, 
	"pimenta": {"name": "Pimenta Ardida", "short": "Pimenta", "desc": "Devolve 30% do dano recebido.", "color": Color(0.92, 0.18, 0.12)}, 
	"abobora": {"name": "Abóbora Reserva", "short": "Abóbora", "desc": "O próximo bicho que cair volta com meia vida.", "color": Color(1.0, 0.55, 0.12)}, 
	"chifre": {"name": "Chifre de Ferro", "short": "Chifre", "desc": "Tanques: +40% de vida máxima.", "color": Color(0.62, 0.66, 0.74)}, 
	"ninho": {"name": "Ninho Quentinho", "short": "Ninho", "desc": "Curandeiros curam o dobro.", "color": Color(0.85, 0.66, 0.4)}, 
}
const BLESS_ORDER: = ["ovo", "leite", "lama", "suina", "pena", "casca", "milho", "alface", "trufa", "la", "sino", "pimenta", "abobora", "chifre", "ninho"]


const RELICS: = {
	"cantil": {"name": "Cantil de Leite", "desc": "O descanso entre andares cura o dobro.", "color": Color(0.85, 0.92, 1.0)}, 
	"lanterna": {"name": "Lanterna de Vagalume", "desc": "+60% de óleo no escuro e +25% de ouro.", "color": Color(1.0, 0.92, 0.4)}, 
	"gosma": {"name": "Gosma Real", "desc": "Cada bicho cura 2 por rodada.", "color": Color(0.6, 0.4, 0.68), "from": 6}, 
	"monoculo": {"name": "Monóculo do Barão", "desc": "+15% de dano.", "color": Color(0.98, 0.78, 0.2), "from": 12}, 
	"picareta": {"name": "Picareta Velha", "desc": "+2 de ataque para todos.", "color": Color(0.6, 0.6, 0.66), "from": 18}, 
	"capacete": {"name": "Capacete de Mineiro", "desc": "Escudo de 15 em todo andar.", "color": Color(1.0, 0.75, 0.15), "from": 24}, 
	"asa": {"name": "Asa de Gárgula", "desc": "+12% de chance de golpe duplo.", "color": Color(0.55, 0.6, 0.65), "from": 30}, 
	"pena_conde": {"name": "Pena do Conde", "desc": "O primeiro bicho que cair volta com meia vida.", "color": Color(0.25, 0.22, 0.35), "from": 36}, 
}
const RELIC_ORDER: = ["cantil", "lanterna", "gosma", "monoculo", "picareta", "capacete", "asa", "pena_conde"]


const CURSES: = {
	"furia": {"name": "Fúria", "desc": "Inimigos batem 25% mais forte.", "bonus": 0.3}, 
	"couro": {"name": "Couro Grosso", "desc": "Inimigos têm 30% mais vida.", "bonus": 0.3}, 
	"fome": {"name": "Fome", "desc": "Ninguém descansa entre andares.", "bonus": 0.25}, 
	"pobreza": {"name": "Pobreza", "desc": "Só 2 bênçãos para escolher.", "bonus": 0.2}, 
}
const CURSE_ORDER: = ["furia", "couro", "fome", "pobreza"]


const TEAM_LINES: = {
	"galinha": ["{a} bica {b} com desprezo: -{d}", "{a} cacareja e chuta {b}: -{d}", "{a} cospe milho em {b}: -{d}"], 
	"vaca": ["{a} senta em {b} sem pedir licença: -{d}", "{a} dá uma chifrada educada: -{d}", "{a} muge na cara de {b}: -{d}"], 
	"coelho": ["{a} dá 14 coicezinhos em {b}: -{d}", "{a} morde a canela de {b}: -{d}", "{a} pula na cabeça de {b}: -{d}"], 
	"ovelha": ["{a} grita MÉÉÉ no ouvido de {b}: -{d}", "{a} dá uma cabeçada fofa: -{d}", "{a} sufoca {b} de lã: -{d}"], 
	"porco": ["{a} rola por cima de {b}: -{d}", "{a} dá uma focinhada de respeito: -{d}", "{a} joga lama em {b}: -{d}"], 
	"peru": ["{a} faz GLU GLU ameaçador: -{d}", "{a} abre o leque e bate em {b}: -{d}", "{a} bica {b} de lado: -{d}"], 
	"sapo": ["{a} dá uma linguada em {b}: -{d}", "{a} pula de barriga em {b}: -{d}", "{a} coaxa e bate em {b}: -{d}"], 
	"": ["{a} dá uma cabeçada em {b}: -{d}", "{a} morde {b} sem vergonha: -{d}", "{a} empurra {b} na lama: -{d}"], 
}
const HEAL_LINES: = ["{a} bota um ovo quentinho para {b}: +{d}", "{a} faz cafuné em {b}: +{d}", "{a} canta para {b} melhorar: +{d}"]
const ENEMY_LINES: = {
	"lodo": ["{a} faz BLOOP em {b}: -{d}", "{b} pisou no {a}. Nojinho: -{d}", "{a} gruda no pé de {b}: -{d}"], 
	"corvo": ["{a} grita CRÁ e bica {b}: -{d}", "{a} rouba o chapéu imaginário de {b}: -{d}", "{a} bica {b} e ri: -{d}"], 
	"lagarta": ["{a} morde {b} devagarinho: -{d}", "{a} faz cosquinha venenosa: -{d}", "{a} se enrola em {b}: -{d}"], 
	"sapo_boi": ["{a} coaxa tão grave que {b} treme: -{d}", "{a} senta em {b} na vitória-régia: -{d}", "{a} dá uma linguada em {b}: -{d}"], 
	"rei": ["{a} joga a coroa em {b}: -{d}", "{a} decreta que {b} apanhe: -{d}", "{a} engole {b} e cospe: -{d}"], 
	"jacare": ["{a} morde {b} de monóculo: -{d}", "{a} dá uma rabada elegante: -{d}", "{a} cobra imposto de {b}: -{d}"], 
	"morcego": ["{a} chupa o suco de {b}: -{d}", "{a} dá um rasante em {b}: -{d}", "{a} grita no escuro e assusta {b}: -{d}"], 
	"rato_mina": ["{a} joga uma pedrinha em {b}: -{d}", "{a} martela o dedão de {b}: -{d}", "{a} morde {b} de capacete: -{d}"], 
	"cristal": ["{a} brilha na cara de {b}: -{d}", "{a} espeta {b} com uma ponta: -{d}", "{a} faz PLIM em {b}: -{d}"], 
	"aranha": ["{a} amarra {b} com teia: -{d}", "{a} faz cócegas com 8 pernas: -{d}", "{a} morde {b}: -{d}"], 
	"golem": ["{a} cai em cima de {b}: -{d}", "{a} joga carvão em {b}: -{d}", "{a} dá um soco lento em {b}: -{d}"], 
	"britadeira": ["{a} fura o chão embaixo de {b}: -{d}", "{a} faz BRRRRR em {b}: -{d}", "{a} cospe cascalho em {b}: -{d}"], 
	"fantasma": ["{a} faz BUUU para {b}: -{d}", "{a} atravessa {b} gelado: -{d}", "{a} puxa o pé de {b}: -{d}"], 
	"armadura": ["{a} dá uma espadada enferrujada: -{d}", "{a} cai em pedaços em cima de {b}: -{d}", "{a} bate a viseira em {b}: -{d}"], 
	"livro": ["{a} morde {b} com as páginas: -{d}", "{a} lê um spoiler para {b}: -{d}", "{a} dá uma capada em {b}: -{d}"], 
	"gargula": ["{a} conta um segredo de {b}: -{d}", "{a} cospe água de chuva em {b}: -{d}", "{a} pousa em cima de {b}: -{d}"], 
	"conde": ["{a} lança a capa em {b}: -{d}", "{a} dá uma bicada nobre em {b}: -{d}", "{a} ri de {b} com sotaque: -{d}"], 
}




static func build_levels() -> Array:
	var out: = []
	for w in DUNGEONS.size():
		var dg: Dictionary = DUNGEONS[w]
		var andar: = 0
		for j in range(1, PER_WORLD + 1):
			var tier: = w * PER_WORLD + j
			var floors: = 5 + int(round((j - 1) * 4.0 / 11.0))
			var plan: = []
			for i in floors:
				plan.append("luta")
			var n_ev: = 0 if j == 1 else (1 if j < 7 else 2)
			var spots: = [floors / 2, floors - 3]
			if n_ev == 1:
				spots = [floors / 2]
			for k in n_ev:
				plan[spots[k]] = "evento:" + String(EVENTS[(tier + k) % EVENTS.size()])
			var boss: = ""
			if j == PER_WORLD:
				plan[floors - 1] = "chefe"
				boss = dg["boss"]
			elif j == PER_WORLD / 2:
				plan[floors - 1] = "chefe"
				boss = dg["mini"]
			else:
				plan[floors - 1] = "elite"
			var relic: = ""
			for rid: String in RELICS:
				if int(RELICS[rid].get("from", 0)) == tier:
					relic = rid
			out.append({"name": dg["levels"][j - 1], "world": w, "tier": tier, "j": j, "floors": floors, "plan": plan, 
				"variant": String(dg["variants"].get(j, "normal")), "andar0": andar, "boss": boss, "relic": relic})
			andar += floors
	return out
