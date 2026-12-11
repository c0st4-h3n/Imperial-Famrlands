extends RefCounted

# Dados da Expedição (Fase 6): masmorras, bichos, chefes, bênçãos, relíquias
# com sinergias, salas do mapa e falas. Só dados (sem lógica): a simulação
# fica em expedicao.gd e o desenho em expedicao_arte.gd / expedicao_herois.gd.


# ---------------------------------------------------------------- masmorras
# pool: bichos comuns da masmorra; minis: chefes intermediários (fim do 1º
# andar); finals: chefes finais (fim do 2º andar). base: dificuldade extra.
# plv: nível do jogador que abre a masmorra. scen: cenário (expedicao_arte).
const DUNGEONS: = [
	{"id": "brejo", "name": "Brejo", "pool": ["lodo", "corvo", "lagarta", "sapo_boi", "cogumelo", "lesma", "vespa"],
		"minis": ["rei"], "finals": ["jacare", "dragao_lama"], "base": 0.0, "scen": 0, "plv": 0, "set": "brejo"},
	{"id": "mina", "name": "Mina", "pool": ["morcego", "rato_mina", "cristal", "aranha", "tatu_bomba", "gamba", "tartaruga"],
		"minis": ["golem"], "finals": ["britadeira", "rainha_aranha"], "base": 0.35, "scen": 1, "plv": 0, "set": "mina"},
	{"id": "torre", "name": "Torre do Corvo", "pool": ["fantasma", "armadura", "livro", "corvo", "pavao", "cabra", "abelha"],
		"minis": ["gargula"], "finals": ["conde", "lich_corvo"], "base": 0.7, "scen": 2, "plv": 0, "set": "torre"},
	{"id": "castelo", "name": "Castelo das Nuvens", "pool": ["nuvem", "pavao", "abelha", "cabra", "gamba", "tartaruga", "tatu_bomba", "fantasma"],
		"minis": ["gargula", "golem", "rei"], "finals": ["dragao_lama", "rainha_aranha", "lich_corvo"], "base": 1.3, "scen": 3, "plv": 20, "set": "nuvens"},
]
const CASTELO_PLV: = 20


# ---------------------------------------------------------------- bichos
# hp/atk: multiplicadores. trait: jeito passivo. ai: jeito de lutar.
# minion: invocado (não conta na coleção). boss: chefe.
const ENEMIES: = {
	"lodo": {"name": "Lodo", "hp": 1.0, "atk": 1.0, "trait": "", "ai": ""},
	"corvo": {"name": "Corvo", "hp": 0.8, "atk": 1.15, "trait": "dodge", "ai": ""},
	"lagarta": {"name": "Lagarta", "hp": 1.15, "atk": 0.85, "trait": "", "ai": ""},
	"sapo_boi": {"name": "Sapo-boi", "hp": 1.25, "atk": 1.0, "trait": "", "ai": ""},
	"morcego": {"name": "Morcego", "hp": 0.85, "atk": 1.0, "trait": "vamp", "ai": ""},
	"rato_mina": {"name": "Rato-mineiro", "hp": 1.0, "atk": 1.05, "trait": "", "ai": ""},
	"cristal": {"name": "Gosma de Cristal", "hp": 1.1, "atk": 0.9, "trait": "thorns", "ai": ""},
	"aranha": {"name": "Aranha da Mina", "hp": 0.9, "atk": 0.8, "trait": "double", "ai": ""},
	"fantasma": {"name": "Fantasma de Lençol", "hp": 0.85, "atk": 1.05, "trait": "dodge", "ai": ""},
	"armadura": {"name": "Armadura Vazia", "hp": 1.0, "atk": 0.95, "trait": "armor", "ai": ""},
	"livro": {"name": "Livro Mordedor", "hp": 0.9, "atk": 0.8, "trait": "double", "ai": ""},
	# os 10 novos, cada um com um jeito de lutar
	"cogumelo": {"name": "Cogumelo Invocador", "hp": 0.9, "atk": 0.7, "trait": "", "ai": "summon"},
	"abelha": {"name": "Abelha Enfermeira", "hp": 0.75, "atk": 0.6, "trait": "", "ai": "healer"},
	"tatu_bomba": {"name": "Tatu-Bomba", "hp": 0.8, "atk": 0.9, "trait": "", "ai": "bomb"},
	"gamba": {"name": "Gambá Ladrão", "hp": 0.85, "atk": 0.8, "trait": "", "ai": "thief"},
	"tartaruga": {"name": "Tartaruga Escudeira", "hp": 1.4, "atk": 0.6, "trait": "armor", "ai": "shield"},
	"vespa": {"name": "Vespa Venenosa", "hp": 0.7, "atk": 0.85, "trait": "", "ai": "poison"},
	"pavao": {"name": "Pavão Hipnotizador", "hp": 0.9, "atk": 0.85, "trait": "", "ai": "hypno"},
	"cabra": {"name": "Cabra Berserker", "hp": 1.1, "atk": 0.85, "trait": "", "ai": "berserk"},
	"nuvem": {"name": "Nuvem Trovejante", "hp": 1.0, "atk": 0.8, "trait": "dodge", "ai": "storm"},
	"lesma": {"name": "Lesma Grudenta", "hp": 1.25, "atk": 0.8, "trait": "", "ai": "sticky"},
	# invocado pelo Cogumelo
	"esporo": {"name": "Esporinho", "hp": 0.35, "atk": 0.5, "trait": "", "ai": "", "minion": true},
	# chefes (6 antigos + 3 novos)
	"rei": {"name": "Rei Lodão", "hp": 2.0, "atk": 1.1, "trait": "vamp", "ai": "rei", "boss": true},
	"jacare": {"name": "Jacaré Barão", "hp": 2.5, "atk": 1.25, "trait": "", "ai": "", "boss": true},
	"golem": {"name": "Golem de Carvão", "hp": 2.1, "atk": 1.05, "trait": "armor", "ai": "", "boss": true},
	"britadeira": {"name": "Toupeira Britadeira", "hp": 2.4, "atk": 1.0, "trait": "double", "ai": "", "boss": true},
	"gargula": {"name": "Gárgula Fofoqueira", "hp": 2.1, "atk": 1.1, "trait": "thorns", "ai": "", "boss": true},
	"conde": {"name": "Conde Corvão", "hp": 2.4, "atk": 1.2, "trait": "vamp", "ai": "conde", "boss": true},
	"rainha_aranha": {"name": "Rainha Aranha", "hp": 2.5, "atk": 1.05, "trait": "", "ai": "rainha", "boss": true},
	"dragao_lama": {"name": "Dragão de Lama", "hp": 2.8, "atk": 1.15, "trait": "", "ai": "dragao", "boss": true},
	"lich_corvo": {"name": "Lich Corvo", "hp": 2.4, "atk": 1.15, "trait": "vamp", "ai": "lich", "boss": true},
}
const ENEMY_ORDER: = ["lodo", "corvo", "lagarta", "sapo_boi", "morcego", "rato_mina", "cristal", "aranha", "fantasma",
	"armadura", "livro", "cogumelo", "abelha", "tatu_bomba", "gamba", "tartaruga", "vespa", "pavao", "cabra", "nuvem", "lesma"]
const BOSS_ORDER: = ["rei", "jacare", "golem", "britadeira", "gargula", "conde", "rainha_aranha", "dragao_lama", "lich_corvo"]
const NEW_KINDS: = ["cogumelo", "abelha", "tatu_bomba", "gamba", "tartaruga", "vespa", "pavao", "cabra", "nuvem", "lesma"]
const TRAIT_NAME: = {"dodge": "Esquiva", "vamp": "Vampiro", "armor": "Blindado", "thorns": "Espinhos", "double": "Ataque duplo"}
const AI_NAME: = {"summon": "Invocador", "healer": "Cura os outros", "bomb": "Explode!", "thief": "Rouba relíquia",
	"shield": "Dá escudo", "poison": "Veneno", "hypno": "Hipnose", "berserk": "Fica bravo", "storm": "Trovão em todos",
	"sticky": "Gruda", "rei": "Chama lodos", "conde": "Chama corvos", "rainha": "Teia e filhotes", "dragao": "Bafo de lama",
	"lich": "Volta da morte"}


# ---------------------------------------------------------------- mapa
# Cada andar tem portas em pares; o jogador escolhe uma. A última sala é o chefe.
const ROOMS: = {
	"luta": {"name": "Luta", "desc": "Bichos no caminho. Vença e ganhe uma bênção.", "color": Color(0.85, 0.35, 0.25)},
	"elite": {"name": "Elite", "desc": "Um bicho grandão. Mais difícil, mas larga relíquia.", "color": Color(0.7, 0.25, 0.6)},
	"evento": {"name": "Evento", "desc": "Um mercador, um santuário ou uma armadilha. Quem sabe?", "color": Color(0.35, 0.6, 0.9)},
	"tesouro": {"name": "Tesouro", "desc": "Um baú com relíquias. Escolha uma.", "color": Color(0.95, 0.72, 0.15)},
	"fogueira": {"name": "Fogueira", "desc": "Descanse ou afie as garras.", "color": Color(0.95, 0.5, 0.15)},
	"chefe": {"name": "Chefe", "desc": "O dono do andar. Vença para seguir.", "color": Color(0.85, 0.15, 0.15)},
}
const ROOM_WEIGHT: = {"luta": 42, "elite": 14, "evento": 18, "tesouro": 10, "fogueira": 14}
const EVENTS: = ["mercador", "santuario", "armadilha"]

# Clima da masmorra: um sorteado por partida (variedade entre partidas).
const CLIMAS: = {
	"neblina": {"name": "Neblina", "desc": "Todo mundo erra mais: +8% de esquiva para os dois lados."},
	"ouro": {"name": "Veio de Ouro", "desc": "+40% de ouro nesta expedição."},
	"lua": {"name": "Lua Brava", "desc": "Bichos +15% de ataque, mas 4 bênçãos para escolher."},
	"festa": {"name": "Festa dos Bichos", "desc": "Mais salas de evento e de tesouro."},
	"brisa": {"name": "Brisa Boa", "desc": "Todo mundo cura 2 por rodada."},
	"sombra": {"name": "Sombras", "desc": "Mais elites no caminho (e mais relíquias)."},
}
const CLIMA_ORDER: = ["neblina", "ouro", "lua", "festa", "brisa", "sombra"]


# ---------------------------------------------------------------- equipe da fazenda
const ROLE_OF: = {"vaca": "tanque", "porco": "tanque", "ovelha": "tanque", "galinha": "cura", "peru": "cura",
	"coelho": "dano", "sapo": "dano"}
const ROLE_NAME: = {"tanque": "Tanque", "cura": "Curandeiro", "dano": "Brigão", "heroi": "Herói"}
const ROLE_DESC: = {"tanque": "Apanha no lugar dos outros (e apanha menos).", "cura": "Cura o mais machucado toda rodada.",
	"dano": "Bate mais forte e acerta mais críticos.", "heroi": "Lidera a expedição."}
const ROLE_COLOR: = {"tanque": Color(0.3, 0.5, 0.85), "cura": Color(0.3, 0.7, 0.3), "dano": Color(0.88, 0.32, 0.22),
	"heroi": Color(0.95, 0.7, 0.15)}
const STATS: = {"galinha": [32, 6, 6], "vaca": [64, 8, 2], "coelho": [30, 7, 9], "ovelha": [52, 6, 4],
	"porco": [58, 8, 3], "peru": [40, 7, 5], "sapo": [36, 8, 7]}
const ROLE_STATS: = {"tanque": [56, 7, 3], "cura": [38, 6, 5], "dano": [34, 8, 7]}


# ---------------------------------------------------------------- bênçãos (uma por luta vencida)
const BLESS: = {
	"ovo": {"name": "Ovo Explosivo", "short": "Ovo", "desc": "+30% de dano em todo golpe.", "color": Color(1.0, 0.93, 0.75)},
	"leite": {"name": "Leite Quente", "short": "Leite", "desc": "Cura 35% da vida de cada bicho agora.", "color": Color(0.86, 0.93, 1.0)},
	"lama": {"name": "Lama Boa", "short": "Lama", "desc": "Escudo de 20 no começo de cada luta.", "color": Color(0.55, 0.38, 0.22)},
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
	"chifre": {"name": "Chifre de Ferro", "short": "Chifre", "desc": "Tanques e o herói: +30% de vida máxima.", "color": Color(0.62, 0.66, 0.74)},
	"ninho": {"name": "Ninho Quentinho", "short": "Ninho", "desc": "Toda cura vale o dobro.", "color": Color(0.85, 0.66, 0.4)},
}
const BLESS_ORDER: = ["ovo", "leite", "lama", "suina", "pena", "casca", "milho", "alface", "trufa", "la", "sino", "pimenta", "abobora", "chifre", "ninho"]


# ---------------------------------------------------------------- relíquias (24, em 7 conjuntos)
# set: conjunto da sinergia. where: só cai nessa masmorra ("" = em qualquer).
# shop: a loja vende (as outras se acham na partida e ficam para as próximas).
const RELICS: = {
	"cantil": {"name": "Cantil de Leite", "desc": "Fogueira e descanso curam o dobro.", "color": Color(0.85, 0.92, 1.0), "set": "leiteria", "shop": true},
	"queijo": {"name": "Queijo Curado", "desc": "+15 de vida máxima para todos.", "color": Color(1.0, 0.85, 0.35), "set": "leiteria"},
	"sininho": {"name": "Sininho de Vaca", "desc": "10% de chance de deixar o bicho tonto.", "color": Color(0.98, 0.78, 0.2), "set": "leiteria"},
	"gosma": {"name": "Gosma Real", "desc": "Cada bicho cura 2 por rodada.", "color": Color(0.6, 0.4, 0.68), "set": "brejo"},
	"sapo_pelucia": {"name": "Sapo de Pelúcia", "desc": "+10% de esquiva para a equipe.", "color": Color(0.45, 0.75, 0.35), "set": "brejo"},
	"torrao": {"name": "Torrão de Lama", "desc": "Recebe 10% menos dano.", "color": Color(0.5, 0.35, 0.2), "set": "brejo"},
	"picareta": {"name": "Picareta Velha", "desc": "+2 de ataque para todos.", "color": Color(0.6, 0.6, 0.66), "set": "mina"},
	"capacete": {"name": "Capacete de Mineiro", "desc": "Escudo de 15 em toda luta.", "color": Color(1.0, 0.75, 0.15), "set": "mina"},
	"carvao": {"name": "Carvão Aceso", "desc": "+10% de chance de crítico.", "color": Color(0.3, 0.28, 0.3), "set": "mina"},
	"cristal_canta": {"name": "Cristal Cantante", "desc": "Devolve 20% do dano recebido.", "color": Color(0.55, 0.88, 1.0), "set": "mina"},
	"asa": {"name": "Asa de Gárgula", "desc": "+12% de chance de golpe duplo.", "color": Color(0.55, 0.6, 0.65), "set": "torre"},
	"pena_conde": {"name": "Pena do Conde", "desc": "O primeiro bicho que cair volta com meia vida.", "color": Color(0.25, 0.22, 0.35), "set": "torre"},
	"vela": {"name": "Vela Eterna", "desc": "+25% de dano em chefes e elites.", "color": Color(0.98, 0.95, 0.85), "set": "torre"},
	"grimorio": {"name": "Grimório Mordido", "desc": "Abre toda luta com um feitiço em todos os bichos.", "color": Color(0.5, 0.3, 0.6), "set": "torre"},
	"monoculo": {"name": "Monóculo do Barão", "desc": "+15% de dano.", "color": Color(0.98, 0.78, 0.2), "set": "nobreza"},
	"coroa_lata": {"name": "Coroa de Lata", "desc": "+20% de ouro e +5% de dano.", "color": Color(0.8, 0.82, 0.85), "set": "nobreza"},
	"anel": {"name": "Anel do Barão", "desc": "Cura 10% do dano que causa.", "color": Color(0.9, 0.2, 0.3), "set": "nobreza"},
	"lanterna": {"name": "Lanterna de Vagalume", "desc": "+25% de ouro.", "color": Color(1.0, 0.92, 0.4), "set": "explorador", "shop": true},
	"mapa": {"name": "Mapa Rasgado", "desc": "+1 opção de bênção.", "color": Color(0.92, 0.85, 0.65), "set": "explorador"},
	"bussola": {"name": "Bússola Tonta", "desc": "Cada luta vencida cura 8% da vida.", "color": Color(0.85, 0.55, 0.25), "set": "explorador"},
	"ovo_ouro": {"name": "Ovo de Ouro", "desc": "+50% de ouro, mas -10 de vida máxima.", "color": Color(1.0, 0.8, 0.1), "set": "explorador"},
	"algodao": {"name": "Algodão de Nuvem", "desc": "Escudo de 10 em toda luta e +5% de esquiva.", "color": Color(0.95, 0.97, 1.0), "set": "nuvens", "where": "castelo"},
	"pena_dourada": {"name": "Pena Dourada", "desc": "+8% de golpe duplo e +8% de crítico.", "color": Color(1.0, 0.82, 0.3), "set": "nuvens", "where": "castelo"},
	"harpa": {"name": "Harpa do Vento", "desc": "Curas +50%.", "color": Color(0.75, 0.88, 1.0), "set": "nuvens", "where": "castelo"},
}
const RELIC_ORDER: = ["cantil", "queijo", "sininho", "gosma", "sapo_pelucia", "torrao", "picareta", "capacete", "carvao",
	"cristal_canta", "asa", "pena_conde", "vela", "grimorio", "monoculo", "coroa_lata", "anel", "lanterna", "mapa", "bussola",
	"ovo_ouro", "algodao", "pena_dourada", "harpa"]

# Sinergias: com 2 do conjunto ganha o bônus; com 3 ou mais, o bônus dobra.
const SETS: = {
	"leiteria": {"name": "Leiteria", "desc": "Curas +25%.", "color": Color(0.86, 0.93, 1.0)},
	"brejo": {"name": "Brejo", "desc": "Todo mundo cura 2 por rodada.", "color": Color(0.45, 0.62, 0.3)},
	"mina": {"name": "Mina", "desc": "+3 de ataque.", "color": Color(1.0, 0.75, 0.15)},
	"torre": {"name": "Torre", "desc": "+10% de dano.", "color": Color(0.55, 0.45, 0.75)},
	"nobreza": {"name": "Nobreza", "desc": "+15% de ouro e +5% de crítico.", "color": Color(0.9, 0.2, 0.3)},
	"explorador": {"name": "Explorador", "desc": "+15% de ouro e cura 5% ao vencer.", "color": Color(0.85, 0.6, 0.3)},
	"nuvens": {"name": "Nuvens", "desc": "+8% de esquiva.", "color": Color(0.75, 0.88, 1.0)},
}
const SET_ORDER: = ["leiteria", "brejo", "mina", "torre", "nobreza", "explorador", "nuvens"]


# ---------------------------------------------------------------- falas
const HERO_LINES: = {
	"galinha_paladina": ["{a} dá uma bicada sagrada em {b}: -{d}", "{a} grita CÓ-CÓ-JUSTIÇA em {b}: -{d}", "{a} bate em {b} com o escudo: -{d}"],
	"vaca_guardia": ["{a} dá uma chifrada de guarda: -{d}", "{a} senta em {b} com honra: -{d}", "{a} empurra {b} com o escudo: -{d}"],
	"porco_barbaro": ["{a} gira o machado em {b}: -{d}", "{a} grita OINC e esmaga {b}: -{d}", "{a} dá uma focinhada bárbara: -{d}"],
	"ovelha_curandeira": ["{a} dá uma cajadada fofa em {b}: -{d}", "{a} joga lã nos olhos de {b}: -{d}"],
	"raposa_ladina": ["{a} aparece atrás de {b}: -{d}", "{a} dá uma facadinha esperta: -{d}", "{a} rouba o fôlego de {b}: -{d}"],
	"coruja_maga": ["{a} solta faíscas em {b}: -{d}", "{a} lê um feitiço chato para {b}: -{d}"],
	"bode_cacador": ["{a} acerta uma flecha em {b}: -{d}", "{a} mira bem e acerta {b}: -{d}", "{a} dá uma cabeçada de caçador: -{d}"],
}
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
	"cogumelo": ["{a} solta pó de esporo em {b}: -{d}", "{a} dá uma chapelada em {b}: -{d}"],
	"abelha": ["{a} dá uma ferroada de enfermeira: -{d}", "{a} zumbe no ouvido de {b}: -{d}"],
	"tatu_bomba": ["{a} rola em cima de {b}. Tic-tac: -{d}", "{a} chuta {b} com o pavio aceso: -{d}"],
	"gamba": ["{a} solta um cheirinho em {b}: -{d}", "{a} passa a mão no bolso de {b}: -{d}"],
	"tartaruga": ["{a} dá uma cascada em {b}: -{d}", "{a} morde {b} bem devagar: -{d}"],
	"vespa": ["{a} pica {b} com veneno: -{d}", "{a} faz ZZZT em {b}: -{d}"],
	"pavao": ["{a} abre o leque e bica {b}: -{d}", "{a} se exibe e chuta {b}: -{d}"],
	"cabra": ["{a} dá uma cabeçada furiosa: -{d}", "{a} berra MÉÉÉ e chifra {b}: -{d}"],
	"nuvem": ["{a} chove em cima de {b}: -{d}", "{a} faz granizo em {b}: -{d}"],
	"lesma": ["{a} lambuza {b} de gosma: -{d}", "{a} escorrega em cima de {b}: -{d}"],
	"esporo": ["{a} pula em {b}: -{d}", "{a} faz puf em {b}: -{d}"],
	"rainha_aranha": ["{a} pica {b} com o ferrão real: -{d}", "{a} chicoteia {b} com teia: -{d}"],
	"dragao_lama": ["{a} morde {b} com dentes de barro: -{d}", "{a} pisa em {b}. SPLASH: -{d}"],
	"lich_corvo": ["{a} congela {b} com o olhar: -{d}", "{a} bica {b} com o bico de osso: -{d}"],
}
