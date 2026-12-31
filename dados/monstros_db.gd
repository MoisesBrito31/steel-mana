class_name MonstrosDB
## Monstros da campanha. Seguem as mesmas regras dos personagens, com três diferenças:
## usam uma energia só, têm armas naturais e contam com traços sempre ativos.

## Nome da energia dos monstros (tipo "M"). Trocar aqui muda o jogo todo.
const ENERGIA := "Miasma"

const TRACOS := {
	"matilha": {"nome": "Matilha", "texto": "Seus ataques com arma causam +2 de dano se outro aliado estiver ao lado do alvo."},
	"covarde": {"nome": "Covarde", "texto": "Depois de acertar um ataque com arma, recua 1 casa sem gastar movimento."},
	"ossos": {"nome": "Só Ossos", "texto": "Reduz 2 do dano físico."},
	"remontar": {"nome": "Remontar", "texto": "Na primeira vez que cair no combate, volta com 5 de vida."},
	"brutamontes": {"nome": "Brutamontes", "texto": "Seus ataques com arma empurram o alvo 1 casa."},
	"furia": {"nome": "Fúria", "texto": "Com metade da vida ou menos, causa +2 de dano e pode atacar com a arma uma vez a mais por turno."},
	"lider": {"nome": "Líder", "texto": "Enquanto estiver de pé, os ataques com arma dos outros aliados causam +1 de dano."},
	"ancestral": {"nome": "Uivo Ancestral", "texto": "Chefe. Uma vez por combate, invoca 3 lobos."},
	"vinganca": {"nome": "Vingança", "texto": "Cada vez que um aliado cai, causa +1 de dano até o fim do combate."},
	"elite": {"nome": "Elite", "texto": "Tem metade a mais de vida, e seus ataques causam +1 de dano."},
	"corrompido": {"nome": "Corrompido", "texto": "Ganha 1 de Miasma a mais por turno. Ao cair, explode: todos nas casas vizinhas perdem 3 de vida, inclusive aliados."},
}

## Versões que qualquer monstro pode ter. Escreve-se "lobo:elite". O traço tem o mesmo id da versão.
const VARIANTES := {
	"elite": {"nome": "%s de Elite", "vida": 1.5},
	"corrompido": {"nome": "%s Corrompido", "vida": 1.0},
}
const EXPLOSAO := 3

const ARMAS := {
	"presas": {"nome": "Presas", "tipo": "corpo", "maos": 1, "dano": 3, "alcance": CorposDB.RETO_1, "modos": [
		{"nome": "Mordida", "custo": {"M": 2}, "por_turno": true}]},
	"presas_alfa": {"nome": "Presas do Alfa", "tipo": "corpo", "maos": 1, "dano": 4, "alcance": CorposDB.RETO_1, "modos": [
		{"nome": "Mordida", "custo": {"M": 2}, "por_turno": true}]},
	"cutelo": {"nome": "Cutelo de Guerra", "tipo": "corpo", "maos": 1, "dano": 4, "alcance": CorposDB.RETO_1, "modos": [
		{"nome": "Cutilada", "custo": {"M": 3}, "por_turno": true}]},
	"cajado_osso": {"nome": "Cajado de Osso", "tipo": "projetil", "maos": 2, "dano": 2, "magico": true, "alcance": CorposDB.DIST_4, "modos": [
		{"nome": "Faísca de Miasma", "custo": {"M": 2}, "por_turno": true}]},
	"lanca_goblin": {"nome": "Lança Torta", "tipo": "corpo", "maos": 2, "dano": 3, "alcance": CorposDB.RETO_2, "modos": [
		{"nome": "Estocada", "custo": {"M": 2}, "por_turno": true}]},
	"arco_goblin": {"nome": "Arco de Tendão", "tipo": "projetil", "maos": 2, "dano": 3, "alcance": CorposDB.DIST_4, "modos": [
		{"nome": "Disparo", "custo": {"M": 2}, "por_turno": true}]},
	"lamina_ossea": {"nome": "Lâmina Óssea", "tipo": "corpo", "maos": 1, "dano": 4, "alcance": CorposDB.RETO_1, "modos": [
		{"nome": "Talho", "custo": {"M": 3}, "por_turno": true}]},
	"clava": {"nome": "Clava de Tronco", "tipo": "corpo", "maos": 2, "dano": 8, "alcance": CorposDB.VIZINHAS, "modos": [
		{"nome": "Esmagar", "custo": {"M": 5}, "por_turno": true}]},
	"garras_dragao": {"nome": "Garras de Dragão", "tipo": "corpo", "maos": 1, "dano": 5, "alcance": CorposDB.VIZINHAS, "modos": [
		{"nome": "Dilacerar", "custo": {"M": 4}, "por_turno": true}]},
}

const CARTAS := {
	"miasma": {"nome": ENERGIA, "tipo": "vigor", "subtipo": "vigor", "classe": "monstro", "gera": {"M": 2},
		"custo": {}, "texto": "Descarte para somar esta energia à reserva. Só monstros a usam."},
	"miasma_denso": {"nome": ENERGIA + " Denso", "tipo": "vigor", "subtipo": "vigor", "classe": "monstro", "gera": {"M": 3},
		"custo": {}, "texto": "Descarte para somar esta energia à reserva. Só monstros a usam."},
	# --- Lobo ---
	"bote": {"nome": "Bote", "tipo": "habilidade", "subtipo": "ataque", "classe": "monstro", "nivel": 1, "custo": {"M": 1},
		"texto": "Avance até 3 casas em linha reta e ataque com a arma, pagando o golpe: +1 de dano por casa.",
		"requisitos": ["arma_corpo", "pode_se_mover"], "alvo": "casa_livre", "avanca": true,
		"alcance": {"tipo": "linha", "direcoes": ["reto"], "alcance_min": 1, "alcance_max": 3},
		"efeitos": [{"tipo": "investida"}]},
	"mordida_dilacerante": {"nome": "Dilacerar", "tipo": "habilidade", "subtipo": "reacao", "classe": "monstro", "nivel": 1, "custo": {"M": 1},
		"texto": "Ao atacar com a arma, o ataque causa +2 de dano.",
		"janelas": ["ataque_escolhido"], "requisitos": ["ataque_arma"], "efeitos": [{"tipo": "reforcar", "valor": 2}]},
	"couro_grosso": {"nome": "Couro Grosso", "tipo": "habilidade", "subtipo": "defesa", "classe": "monstro", "nivel": 1, "custo": {"M": 1},
		"texto": "Em resposta a um ataque contra você, reduza o dano dele em 3.",
		"janelas": ["ataque_declarado"], "efeitos": [{"tipo": "reduzir", "valor": 3}]},
	"uivo": {"nome": "Uivo", "tipo": "habilidade", "subtipo": "tatica", "classe": "monstro", "nivel": 1, "custo": {"M": 2},
		"texto": "Até o final do turno, os ataques de todos os seus aliados e os seus causam +1 de dano.",
		"efeitos": [{"tipo": "temp", "chave": "dano_causado", "valor": 1, "time": true}]},
	"marcar_presa": {"nome": "Marcar a Presa", "tipo": "habilidade", "subtipo": "tatica", "classe": "monstro", "nivel": 1, "custo": {"M": 2},
		"texto": "Alcance 4. Até o final do turno, os ataques contra um inimigo causam +2 de dano.",
		"alvo": "inimigo", "alcance": {"tipo": "distancia", "alcance_min": 1, "alcance_max": 4},
		"efeitos": [{"tipo": "temp", "chave": "exposto", "valor": 2, "no_alvo": true}]},
	# --- Alfa Ancião ---
	"uivo_ancestral": {"nome": "Uivo Ancestral", "tipo": "habilidade", "subtipo": "tatica", "classe": "monstro", "nivel": 1, "custo": {"M": 4}, "unica": true,
		"texto": "Uma vez por combate. Invoque 3 lobos perto de você. Eles já podem se mover, mas só compram cartas no próximo turno.",
		"efeitos": [{"tipo": "invocar", "monstro": "lobo", "quantos": 3}]},
	"rosnar": {"nome": "Rosnar", "tipo": "habilidade", "subtipo": "tatica", "classe": "monstro", "nivel": 1, "custo": {"M": 2},
		"texto": "Até o final do próximo turno, os outros lobos a até 5 casas, em círculo, causam +2 de dano. Não acumula.",
		"efeitos": [{"tipo": "temp", "chave": "rosnado", "valor": 2, "turnos": 2, "acumula": false, "raio": 5, "monstros": ["lobo", "lobo_alfa", "alfa_anciao"]}]},
	"lamber_feridas": {"nome": "Lamber Feridas", "tipo": "habilidade", "subtipo": "tatica", "classe": "monstro", "nivel": 1, "custo": {"M": 2},
		"texto": "Alcance 3. Outro aliado recupera 4 de vida.",
		"alvo": "aliado", "alcance": {"tipo": "distancia", "alcance_min": 1, "alcance_max": 3},
		"efeitos": [{"tipo": "curar", "valor": 4, "no_alvo": true}]},
	# --- Goblins ---
	"remendo_tribal": {"nome": "Remendo Tribal", "tipo": "habilidade", "subtipo": "tatica", "classe": "monstro", "nivel": 2, "custo": {"M": 3},
		"texto": "Alcance 4. Outro aliado recupera 5 de vida.",
		"alvo": "aliado", "alcance": {"tipo": "distancia", "alcance_min": 1, "alcance_max": 4},
		"efeitos": [{"tipo": "curar", "valor": 5, "no_alvo": true}]},
	"tambor_de_guerra": {"nome": "Tambor de Guerra", "tipo": "habilidade", "subtipo": "tatica", "classe": "monstro", "nivel": 2, "custo": {"M": 3},
		"texto": "Até o final do turno, você e todos os seus aliados causam +1 de dano e têm +1 de movimento.",
		"efeitos": [{"tipo": "temp", "chave": "dano_causado", "valor": 1, "time": true}, {"tipo": "temp", "chave": "movimento", "valor": 1, "time": true}]},
	"praga": {"nome": "Praga", "tipo": "habilidade", "subtipo": "tatica", "classe": "monstro", "nivel": 2, "custo": {"M": 3},
		"texto": "Alcance 4. Envenene um inimigo: ele perde 2 de vida no final deste turno e do próximo.",
		"alvo": "inimigo", "alcance": {"tipo": "distancia", "alcance_min": 1, "alcance_max": 4},
		"efeitos": [{"tipo": "condicao", "condicao": "envenenado"}]},
	"escudo_de_sucata": {"nome": "Escudo de Sucata", "tipo": "habilidade", "subtipo": "defesa", "classe": "monstro", "nivel": 2, "custo": {"M": 2},
		"texto": "Em resposta a um ataque contra você, reduza o dano dele em 4.",
		"janelas": ["ataque_declarado"], "efeitos": [{"tipo": "reduzir", "valor": 4}]},
	"estocada_suja": {"nome": "Golpe Sujo", "tipo": "habilidade", "subtipo": "reacao", "classe": "monstro", "nivel": 2, "custo": {"M": 2},
		"texto": "Ao atacar com a arma, o ataque causa +1 de dano e, se acertar, deixa o alvo lento.",
		"janelas": ["ataque_escolhido"], "requisitos": ["ataque_arma"], "efeitos": [{"tipo": "reforcar", "valor": 1, "condicao": "lento"}]},
	"ponta_envenenada": {"nome": "Ponta Envenenada", "tipo": "habilidade", "subtipo": "reacao", "classe": "monstro", "nivel": 2, "custo": {"M": 2},
		"texto": "Ao atacar com a arma, se o ataque acertar, envenena o alvo: ele perde 2 de vida no final deste turno e do próximo.",
		"janelas": ["ataque_escolhido"], "requisitos": ["ataque_arma"], "efeitos": [{"tipo": "reforcar", "condicao": "envenenado"}]},
	"rede": {"nome": "Rede", "tipo": "habilidade", "subtipo": "tatica", "classe": "monstro", "nivel": 2, "custo": {"M": 3},
		"texto": "Alcance 3. Aplique enraizado a um inimigo.",
		"alvo": "inimigo", "alcance": {"tipo": "distancia", "alcance_min": 1, "alcance_max": 3},
		"efeitos": [{"tipo": "condicao", "condicao": "enraizado"}]},
	"esquiva_covarde": {"nome": "Esquiva Covarde", "tipo": "habilidade", "subtipo": "esquiva", "classe": "monstro", "nivel": 2, "custo": {"M": 3},
		"texto": "Anule um ataque corpo a corpo contra você.",
		"janelas": ["ataque_declarado"], "requisitos": ["ataque_corpo"], "efeitos": [{"tipo": "anular"}]},
	# --- Esqueleto ---
	"contragolpe_morto": {"nome": "Contragolpe Morto", "tipo": "habilidade", "subtipo": "ataque", "classe": "monstro", "nivel": 3, "custo": {"M": 3},
		"texto": "Antes de receber o dano de um ataque, ataque o inimigo com sua arma, se ele estiver no alcance.",
		"janelas": ["antes_do_dano"], "requisitos": ["atacante_no_alcance"], "efeitos": [{"tipo": "ataque", "base_de": "arma", "sem_resposta": true}]},
	"mao_da_cova": {"nome": "Mão da Cova", "tipo": "habilidade", "subtipo": "tatica", "classe": "monstro", "nivel": 3, "custo": {"M": 2},
		"texto": "Alcance 4. Aplique lentidão a um inimigo: ele tem -2 de movimento até o final do próximo turno.",
		"alvo": "inimigo", "alcance": {"tipo": "distancia", "alcance_min": 1, "alcance_max": 4},
		"efeitos": [{"tipo": "condicao", "condicao": "lento"}]},
	"toque_sepulcral": {"nome": "Toque Sepulcral", "tipo": "habilidade", "subtipo": "ataque", "classe": "monstro", "nivel": 3, "custo": {"M": 3},
		"texto": "Alcance 1. Cause 3 de dano mágico. Se acertar, recupere 3 de vida.",
		"alvo": "inimigo", "alcance": {"tipo": "linha", "direcoes": ["reto"], "alcance_min": 1, "alcance_max": 1},
		"efeitos": [{"tipo": "ataque", "forma": "corpo", "magico": true, "base": 3, "cura": 3}]},
	"muralha_de_ossos": {"nome": "Muralha de Ossos", "tipo": "habilidade", "subtipo": "defesa", "classe": "monstro", "nivel": 3, "custo": {"M": 2},
		"texto": "Em resposta a um ataque contra você, reduza o dano dele em 4.",
		"janelas": ["ataque_declarado"], "efeitos": [{"tipo": "reduzir", "valor": 4}]},
	"reerguer_ossos": {"nome": "Reerguer Ossos", "tipo": "habilidade", "subtipo": "tatica", "classe": "monstro", "nivel": 3, "custo": {"M": 3},
		"texto": "Alcance 4. Outro aliado recupera 4 de vida. Se já se remontou, pode se remontar mais uma vez.",
		"alvo": "aliado", "alcance": {"tipo": "distancia", "alcance_min": 1, "alcance_max": 4},
		"efeitos": [{"tipo": "curar", "valor": 4, "no_alvo": true}, {"tipo": "refazer"}]},
	# --- Ogro ---
	"pancada_no_chao": {"nome": "Pancada no Chão", "tipo": "habilidade", "subtipo": "ataque", "classe": "monstro", "nivel": 4, "custo": {"M": 5},
		"texto": "Ataque um inimigo vizinho com dano base 4 e atordoe-o: ele não faz mais nada neste turno.",
		"alvo": "inimigo", "alcance": {"tipo": "linha", "direcoes": ["reto", "diagonal"], "alcance_min": 1, "alcance_max": 1},
		"efeitos": [{"tipo": "ataque", "forma": "corpo", "base": 4, "condicao": "atordoado"}]},
	"arremessar_pedra": {"nome": "Arremessar Pedra", "tipo": "habilidade", "subtipo": "ataque", "classe": "monstro", "nivel": 4, "custo": {"M": 4},
		"texto": "Projétil, alcance 5. Cause 6 de dano físico.",
		"alvo": "inimigo", "alcance": {"tipo": "distancia", "alcance_min": 2, "alcance_max": 5},
		"efeitos": [{"tipo": "ataque", "forma": "projetil", "base": 6}]},
	"sede_de_sangue": {"nome": "Sede de Sangue", "tipo": "habilidade", "subtipo": "melhoria", "classe": "monstro", "nivel": 4, "custo": {"M": 3},
		"texto": "Seus ataques causam +2 de dano.", "passivo": {"dano": 2}},
	"carne_que_fecha": {"nome": "Carne que Fecha", "tipo": "habilidade", "subtipo": "defesa", "classe": "monstro", "nivel": 4, "custo": {"M": 3},
		"texto": "Recupere 6 de vida.", "efeitos": [{"tipo": "curar", "valor": 6}]},
	"passada_pesada": {"nome": "Passada Pesada", "tipo": "habilidade", "subtipo": "movimento", "classe": "monstro", "nivel": 4, "custo": {"M": 2},
		"texto": "Ganhe +2 de movimento até o final do turno. Você pode se mover em seguida.", "mover_depois": true,
		"efeitos": [{"tipo": "temp", "chave": "movimento", "valor": 2}]},
	# --- Dragão ---
	"sopro_de_fogo": {"nome": "Sopro de Fogo", "tipo": "habilidade", "subtipo": "ataque", "classe": "monstro", "nivel": 5, "custo": {"M": 6}, "cor_efeito": Color("ff8a3c"),
		"texto": "Linha reta, alcance 5. Cause 8 de dano mágico a todos na linha, inclusive aliados.",
		"alvo": "direcao", "alcance": {"tipo": "linha", "direcoes": ["reto", "diagonal"], "alcance_min": 1, "alcance_max": 5},
		"efeitos": [{"tipo": "ataque", "forma": "magia", "magico": true, "base": 8}]},
	"bater_de_asas": {"nome": "Bater de Asas", "tipo": "habilidade", "subtipo": "tatica", "classe": "monstro", "nivel": 5, "custo": {"M": 3},
		"texto": "Alcance 2. Empurre um inimigo até 2 casas. Pode ser usada quando você é engajado, antes do ataque.",
		"acao": true, "janelas": ["engajado"],
		"alvo": "inimigo", "alcance": {"tipo": "distancia", "alcance_min": 1, "alcance_max": 2},
		"efeitos": [{"tipo": "empurrar", "valor": 2}]},
	"voo": {"nome": "Voo", "tipo": "habilidade", "subtipo": "movimento", "classe": "monstro", "nivel": 5, "custo": {"M": 3},
		"texto": "Voe até uma casa livre a até 4 casas, por cima de tudo. Não ativa Golpe Oportuno.",
		"alvo": "casa_livre", "alcance": {"tipo": "distancia", "alcance_min": 1, "alcance_max": 4, "ignora_obstaculos": true},
		"efeitos": [{"tipo": "teleporte"}]},
	"escamas": {"nome": "Escamas", "tipo": "habilidade", "subtipo": "defesa", "classe": "monstro", "nivel": 5, "custo": {"M": 2},
		"texto": "Em resposta a um ataque contra você, reduza o dano dele em 4.",
		"janelas": ["ataque_declarado"], "efeitos": [{"tipo": "reduzir", "valor": 4}]},
	"varrer_com_a_cauda": {"nome": "Varrer com a Cauda", "tipo": "habilidade", "subtipo": "ataque", "classe": "monstro", "nivel": 5, "custo": {"M": 2},
		"texto": "Quando um inimigo sair do seu alcance, ataque-o com sua arma. Ele não pode usar esquivas.",
		"janelas": ["saiu_do_alcance"], "efeitos": [{"tipo": "ataque", "base_de": "arma", "sem_esquiva": true}]},
	"rugido": {"nome": "Rugido Aterrador", "tipo": "habilidade", "subtipo": "tatica", "classe": "monstro", "nivel": 5, "custo": {"M": 5},
		"texto": "Alcance 3. Atordoe um inimigo: ele não faz mais nada neste turno.",
		"alvo": "inimigo", "alcance": {"tipo": "distancia", "alcance_min": 1, "alcance_max": 3},
		"efeitos": [{"tipo": "condicao", "condicao": "atordoado"}]},
	"coracao_em_brasa": {"nome": "Coração em Brasa", "tipo": "habilidade", "subtipo": "melhoria", "classe": "monstro", "nivel": 5, "custo": {"M": 3},
		"texto": "No final de cada turno, ganhe 1 de energia.", "passivo": {"fim_turno": "M"}},
}

## vida, movimento e mao substituem os valores dos personagens.
## agilidade soma na disputa de quem começa o turno, no lugar da Destreza.
## miasma: quantidade de cartas de energia [comuns, densas].
## inatas: cartas "unica", que já começam na mão, não ocupam o lugar de outra e saem do jogo ao serem usadas.
const FICHAS := {
	"lobo": {"nome": "Lobo", "nivel": 1, "vida": 7, "movimento": 4, "mao": 3, "agilidade": 1, "arma": "presas",
		"tracos": ["matilha"], "miasma": [4, 0], "cartas": ["bote", "mordida_dilacerante", "couro_grosso", "uivo"]},
	"lobo_alfa": {"nome": "Lobo Alfa", "nivel": 1, "vida": 13, "movimento": 4, "mao": 3, "agilidade": 2, "arma": "presas_alfa",
		"tracos": ["matilha", "lider"], "miasma": [4, 0], "cartas": ["bote", "marcar_presa", "couro_grosso", "uivo"]},
	"alfa_anciao": {"nome": "Alfa Ancião", "nivel": 1, "vida": 30, "movimento": 4, "mao": 3, "agilidade": 2, "arma": "presas_alfa",
		"tracos": ["matilha", "ancestral"], "miasma": [4, 1], "cartas": ["rosnar", "rosnar", "marcar_presa", "lamber_feridas", "couro_grosso"], "inatas": ["uivo_ancestral"]},
	"goblin_lanceiro": {"nome": "Goblin Lanceiro", "nivel": 2, "vida": 12, "movimento": 3, "mao": 3, "agilidade": 1, "arma": "lanca_goblin",
		"tracos": ["covarde"], "miasma": [4, 0], "cartas": ["estocada_suja", "rede", "esquiva_covarde", "mordida_dilacerante"]},
	"goblin_arqueiro": {"nome": "Goblin Arqueiro", "nivel": 2, "vida": 10, "movimento": 3, "mao": 3, "agilidade": 1, "arma": "arco_goblin",
		"tracos": ["covarde"], "miasma": [4, 0], "cartas": ["ponta_envenenada", "rede", "esquiva_covarde", "mordida_dilacerante"]},
	"goblin_xama": {"nome": "Goblin Xamã", "nivel": 2, "vida": 10, "movimento": 3, "mao": 3, "agilidade": 1, "arma": "cajado_osso",
		"tracos": ["covarde"], "miasma": [4, 1], "cartas": ["remendo_tribal", "tambor_de_guerra", "praga", "esquiva_covarde"]},
	"goblin_campeao": {"nome": "Goblin Campeão", "nivel": 2, "vida": 17, "movimento": 3, "mao": 3, "agilidade": 1, "arma": "cutelo",
		"tracos": ["vinganca"], "miasma": [4, 1], "cartas": ["bote", "estocada_suja", "escudo_de_sucata", "mordida_dilacerante"]},
	"esqueleto": {"nome": "Esqueleto", "nivel": 3, "vida": 13, "movimento": 3, "mao": 3, "agilidade": 0, "arma": "lamina_ossea",
		"tracos": ["ossos", "remontar"], "miasma": [3, 2], "cartas": ["contragolpe_morto", "mao_da_cova", "toque_sepulcral", "muralha_de_ossos"]},
	"necromante": {"nome": "Necromante", "nivel": 3, "vida": 14, "movimento": 3, "mao": 3, "agilidade": 0, "arma": "cajado_osso",
		"tracos": ["ossos"], "miasma": [3, 2], "cartas": ["reerguer_ossos", "mao_da_cova", "praga", "muralha_de_ossos"]},
	"ogro": {"nome": "Ogro", "nivel": 4, "vida": 37, "movimento": 3, "mao": 4, "agilidade": 0, "arma": "clava",
		"tracos": ["brutamontes"], "miasma": [5, 2], "cartas": ["pancada_no_chao", "arremessar_pedra", "sede_de_sangue", "carne_que_fecha", "passada_pesada", "couro_grosso"]},
	"dragao": {"nome": "Dragão Jovem", "nivel": 5, "vida": 44, "movimento": 3, "mao": 4, "agilidade": 2, "arma": "garras_dragao",
		"tracos": ["furia"], "miasma": [5, 3], "cartas": ["sopro_de_fogo", "bater_de_asas", "voo", "escamas", "varrer_com_a_cauda", "rugido", "coracao_em_brasa"]},
}

## Grupos enfrentados juntos. "nivel" é o recomendado para o herói.
const ENCONTROS := {
	"lobos": {"nome": "Matilha Faminta", "nivel": 1, "monstros": ["lobo", "lobo", "lobo"],
		"texto": "Três lobos rápidos e frágeis. Lado a lado, mordem mais forte: não se deixe cercar."},
	"goblins": {"nome": "Emboscada Goblin", "nivel": 2, "monstros": ["goblin_lanceiro", "goblin_lanceiro", "goblin_arqueiro"],
		"texto": "Dois prendem, o outro envenena de longe. Recuam depois de cada acerto."},
	"esqueletos": {"nome": "Cripta Aberta", "nivel": 3, "monstros": ["esqueleto", "esqueleto"],
		"texto": "Lâminas arranham osso, magia não. Cada um precisa ser derrubado duas vezes."},
	"ogro": {"nome": "Ponte do Ogro", "nivel": 4, "monstros": ["ogro"],
		"texto": "Lento e brutal. Cada golpe da clava joga você uma casa para trás."},
	"dragao": {"nome": "Covil do Dragão", "nivel": 5, "monstros": ["dragao"],
		"texto": "Chefe. Queima em linha reta, voa sobre obstáculos e fica furioso com metade da vida."},
}


static func baralho(id: String) -> Array:
	var ficha: Dictionary = FICHAS[id]
	var cartas: Array = []
	for i in ficha.miasma[0]:
		cartas.append("miasma")
	for i in ficha.miasma[1]:
		cartas.append("miasma_denso")
	return cartas + ficha.cartas


## "lobo:elite" -> "lobo".
static func base(ref: String) -> String:
	return ref.get_slice(":", 0)


## "lobo:elite" -> "elite". Sem versão, "".
static func variante(ref: String) -> String:
	return ref.get_slice(":", 1) if ":" in ref else ""


static func nome(ref: String) -> String:
	var comum: String = FICHAS[base(ref)].nome
	return comum if variante(ref) == "" else VARIANTES[variante(ref)].nome % comum


static func tracos(ref: String) -> Array:
	return FICHAS[base(ref)].tracos + ([] if variante(ref) == "" else [variante(ref)])


static func vida(ref: String) -> int:
	return ceili(FICHAS[base(ref)].vida * (1.0 if variante(ref) == "" else VARIANTES[variante(ref)].vida))


static func config(ref: String, apelido := "") -> Dictionary:
	var id := base(ref)
	var ficha: Dictionary = FICHAS[id]
	return {"nome": nome(ref) if apelido == "" else apelido, "classe": "monstro", "monstro": id, "variante": variante(ref), "nivel": ficha.nivel,
		"vida": vida(ref), "vida_max": vida(ref), "arma": ficha.arma, "armadura": "", "escudo": "", "baralho": baralho(id), "time": 1, "ia": true}


## Configurações de um encontro pronto.
static func configs(encontro: String) -> Array:
	return configs_de(ENCONTROS[encontro].monstros)


## Configurações de um grupo qualquer. Monstros iguais são numerados.
static func configs_de(ids: Array) -> Array:
	var lista: Array = []
	for i in ids.size():
		var apelido := nome(ids[i])
		if ids.count(ids[i]) > 1:
			apelido += " %d" % (ids.slice(0, i).count(ids[i]) + 1)
		lista.append(config(ids[i], apelido))
	return lista
