# Steel & Mana: catálogo de cartas

Fonte: `cartas.xlsx`, com 46 registros: 13 truques, 6 desvantagens, 9 armas, 3 armaduras, 3 escudos e 12 habilidades de Soldado. As 3 cartas de vigor e as 14 habilidades de Mago foram criadas depois, totalizando 63. Depois vieram 6 equipamentos de defesa arcana, chegando a 69, e depois o Cajado e 17 habilidades de nível 4 e 5, chegando a 87, e 18 cartas de vigor melhorado, chegando a 105.

A ortografia foi corrigida e os textos, padronizados. Custos e valores são os da planilha; alguns subtipos mudaram para separar ataque de reação de ataque ([regras](regras.md), seção 11.2). O `id` é novo e servirá de chave nos dados do jogo.

## Vigor

Ao ser jogada, a carta é descartada e soma seu número à reserva. O valor 2 é provisório.

| id | Nome | Gera |
|---|---|---|
| `vigor_forca` | Força | 2F |
| `vigor_destreza` | Destreza | 2D |
| `vigor_inteligencia` | Inteligência | 2I |

**Vigor melhorado.** Cada nível abre um espaço, e a carta escolhida entra no lugar de uma comum. Veja a seção 4.1 das [regras](regras.md).

| ID | Nome | Classe | Espaço do nível | Vigor gerado |
|---|---|---|---|---|
| `vigor_soldado_1_puro` | Força Bruta I | Soldado | 1 e 2 | 3F |
| `vigor_soldado_1_destreza` | Arrancada I | Soldado | 1 e 2 | 2F + 1D |
| `vigor_soldado_1_misto` | Disciplina I | Soldado | 1 e 2 | 2F + 1I |
| `vigor_soldado_2_puro` | Força Bruta II | Soldado | 3 e 4 | 4F |
| `vigor_soldado_2_destreza` | Arrancada II | Soldado | 3 e 4 | 2F + 2D |
| `vigor_soldado_2_misto` | Disciplina II | Soldado | 3 e 4 | 2F + 2I |
| `vigor_soldado_3_puro` | Força Bruta III | Soldado | 5 | 5F |
| `vigor_soldado_3_destreza` | Arrancada III | Soldado | 5 | 3F + 2D |
| `vigor_soldado_3_misto` | Disciplina III | Soldado | 5 | 3F + 2I |
| `vigor_mago_1_puro` | Mente Arcana I | Mago | 1 e 2 | 3I |
| `vigor_mago_1_destreza` | Mente Veloz I | Mago | 1 e 2 | 2I + 1D |
| `vigor_mago_1_misto` | Mana de Combate I | Mago | 1 e 2 | 2I + 1F |
| `vigor_mago_2_puro` | Mente Arcana II | Mago | 3 e 4 | 4I |
| `vigor_mago_2_destreza` | Mente Veloz II | Mago | 3 e 4 | 2I + 2D |
| `vigor_mago_2_misto` | Mana de Combate II | Mago | 3 e 4 | 2I + 2F |
| `vigor_mago_3_puro` | Mente Arcana III | Mago | 5 | 5I |
| `vigor_mago_3_destreza` | Mente Veloz III | Mago | 5 | 3I + 2D |
| `vigor_mago_3_misto` | Mana de Combate III | Mago | 5 | 3I + 2F |

## Truques

| id | Nome | Subtipo | Custo | Texto |
|---|---|---|---|---|
| `balancar_corpo` | Balançar o Corpo | Esquiva | 3D | Anule uma instância de dano de projétil da qual só você é alvo. Você não pode estar usando armadura. |
| `evasao` | Evasão | Esquiva | 3D | Anule uma instância de dano corpo a corpo que seria causado a você. Você não pode estar usando armadura. |
| `posicao_defensiva` | Posição Defensiva | Defesa | 4F | Até o final do turno, o dano físico causado a você é reduzido em 2 e o seu dano é reduzido em 2. |
| `recuperar_folego` | Recuperar Fôlego | Defesa | 2F | Recupere 3 de vida. |
| `aparar` | Aparar | Defesa | 3D | Se estiver usando arma corpo a corpo e não tiver atacado neste turno, reduza o próximo dano corpo a corpo em valor igual ao dano base da sua arma. Você não pode atacar neste turno. |
| `correr` | Correr | Movimento | 3D | Ganhe +2 de movimento até o final do turno. Você pode se mover em seguida. |
| `acrobacia` | Acrobacia | Movimento | 4D | Até o final do turno, ganhe +1 de movimento e você pode se mover na diagonal. Você pode se mover em seguida. |
| `peso_do_corpo` | Usar o Peso do Corpo | Reação de ataque | 1F | Ao fazer um ataque corpo a corpo, descarte X cartas comuns de Força da mão. Ele causa +2X de dano. Esse descarte não gera vigor. |
| `posicao_ofensiva` | Posição Ofensiva | Reação de ataque | 2F | Ao atacar com sua arma: até o final do turno, contando este ataque, o dano base dela é dobrado. Até o final do próximo turno, você fica exposto: ataques contra você causam +2 de dano, exceto os feitos como resposta (Contra-atacar e Golpe Oportuno). Usar de novo renova a duração, sem somar. |
| `limpar_mente` | Limpar a Mente | Análise | 3I | Na sua próxima fase de compra, compre até ter 7 cartas na mão. |
| `solucao_instantanea` | Solução Instantânea | Análise | 3I | Compre duas cartas e descarte uma que não seja desvantagem. |
| `aumentar_eficiencia` | Aumentar Eficiência | Tática | 2I | Até o final do turno, suas cartas de ação custam 1 vigor a menos. O custo não pode chegar a zero. |
| `plano_calculado` | Plano Calculado | Tática | 3I | Procure um truque no seu baralho e coloque-o na mão. |

## Desvantagens

Somente a **Fadiga** está em uso. As demais estão desativadas.

| id | Nome | Subtipo | Custo | Texto |
|---|---|---|---|---|
| `fadiga` | Fadiga | Fadiga | 1 (sem tipo) | No final do seu turno, se esta carta estiver na sua mão, descarte-a, perca 5 de vida (sua vida não pode chegar a zero assim) e adicione mais uma Fadiga ao seu descarte. Pagar o custo a remove do combate. |
| `lembranca_traumatica` | Lembrança Traumática | Trauma | 1I | No final do seu turno, se esta carta estiver na sua mão, descarte uma carta aleatória. No próximo turno, sua mão será de 4 cartas. |
| `toque` | Toque (TOC?) | Doença | 4I | Ao ser comprada, entra em campo. Pague o custo para descartá-la. Enquanto estiver em campo, os custos que você paga só podem ser pares; caso contrário, anule os efeitos. |
| `alcoolismo` | Alcoolismo | Doença | 0 | Ao ser comprada, perca toda a Destreza acumulada. Você não pode gerar Destreza até o final do turno. |
| `fraqueza` | Fraqueza | Doença | 0 | Ao ser comprada, perca toda a Força acumulada. Você não pode gerar Força neste turno. |
| `tdah` | TDAH | Doença | 3I | No final do seu turno, se esta carta estiver na sua mão, descarte as 5 cartas do topo do baralho. Se o baralho terminar por esse efeito, adicione uma Fadiga. |

## Armas

"1/turno" indica um modo que só pode ser usado uma vez por turno.

| id | Nome | Tipo | Mãos | Dano base | Modos de ataque | Alcance |
|---|---|---|---|---:|---|---|
| `espada` | Espada | Corpo a corpo | 1 | 4 | 3F + XF: base + X (1/turno)<br>3D: 3 de dano | 1, reto |
| `adaga` | Adaga | Corpo a corpo | 1 | 2 | 2D: base<br>2D + XD: base + X (1/turno) | 1, reto |
| `machado` | Machado | Corpo a corpo | 2 | 6 | 3F + XF: base + X (1/turno) | 1, reto ou diagonal |
| `martelo` | Martelo | Corpo a corpo | 2 | 10 | 6F: base (1/turno) | 1, reto ou diagonal |
| `lanca` | Lança | Corpo a corpo | 2 | 3 | 3D + XF: base + X (1/turno)<br>3D: base | 2, reto |
| `arco_curto` | Arco Curto | Projétil | 2 | 4 | 4D: base | 4 |
| `arco_longo` | Arco Longo | Projétil | 2 | 6 | 5D: base | 6 |
| `besta_leve` | Besta Leve | Projétil | 1 | 4 | 4D: base (1/turno)<br>XD: X de dano (1/turno) | 4 |
| `besta_pesada` | Besta Pesada | Projétil | 2 | 6 | 4D: base (1/turno) | 6 |
| `cajado` | Cajado | Projétil, dano mágico | 1 | 5 | 4I: base (1/turno)<br>2I: 2 de dano | 5 |

## Armaduras

A defesa diz qual dano o item reduz. Só um golpe desse mesmo tipo pode quebrá-lo.

| id | Nome | Defesa | Classe | Redução | Limiar | Movimento | Texto |
|---|---|---|---|---:|---:|---:|---|
| `couro_reforcado` | Couro Reforçado | Física | Leve | 2 | 10 | 0 | Sem texto |
| `cota_de_malha` | Cota de Malha | Física | Média | 4 | 14 | −1 | Sempre que receber 15 ou mais de dano, perca 1 vigor de Destreza. |
| `placas` | Placas | Física | Pesada | 6 | 18 | −2 | Sempre que receber 5 ou mais de dano, perca 1 vigor de Destreza. |
| `manto_runico` | Manto Rúnico | Arcana | Leve | 2 | 9 | 0 | Sem texto |
| `cota_de_prata` | Cota de Prata | Arcana | Média | 3 | 12 | −1 | Sem texto |
| `placas_runicas` | Placas Rúnicas | Arcana | Pesada | 5 | 15 | −2 | Sempre que receber 5 ou mais de dano, perca 1 vigor de Destreza. |

## Escudos

| id | Nome | Defesa | Classe | Redução | Limiar | Movimento | Custo de uso |
|---|---|---|---|---:|---:|---:|---|
| `escudo_madeira` | Escudo de Madeira | Física | Leve | 2 | 8 | 0 | 2F |
| `escudo_metal` | Escudo de Metal | Física | Médio | 3 | 12 | −1 | 4F |
| `escudo_torre` | Escudo Torre | Física | Pesado | 4 | 16 | −1 | 6F |
| `broquel_runico` | Broquel Rúnico | Arcana | Leve | 2 | 7 | 0 | 2F |
| `escudo_espelhado` | Escudo Espelhado | Arcana | Médio | 4 | 12 | −1 | 4F |
| `orbe_protetor` | Orbe Protetor | Arcana | Leve | 3 | 9 | 0 | 2I |

## Habilidades de Soldado

| id | Nome | Nível | Subtipo | Custo | Texto |
|---|---|---:|---|---|---|
| `dominio_defensivo` | Domínio Defensivo | 1 | Melhoria | 1F | Sempre que você jogar uma carta de defesa, ganhe +1 de redução de dano até o final do turno (máximo de +4). |
| `dominio_ofensivo` | Domínio Ofensivo | 1 | Melhoria | 1F | Sempre que você jogar uma carta de ataque ou reação de ataque, seus ataques recebem +1 de dano até o final do turno (máximo de +4). |
| `golpear_escudo` | Golpear com Escudo | 1 | Ataque | 3F | Se estiver usando um escudo, realize um ataque cujo dano base é a redução do escudo e atordoe o alvo: ele não faz mais nada neste turno. |
| `golpe_oportuno` | Golpe Oportuno | 1 | Ataque | 2F | Quando um inimigo sair do seu alcance, mesmo no meio de um movimento, realize um ataque com sua arma. Ele não pode usar esquivas. |
| `combate_proximo` | Combate Próximo | 2 | Melhoria | 1F | Seus ataques de alcance 1 ignoram 2 de redução de dano. |
| `contra_atacar` | Contra-atacar | 2 | Ataque | 1D + 1F | Após receber um ataque e antes de o dano ser aplicado, realize um ataque contra o inimigo. Ele não pode ser esquivado nem defendido. |
| `desequilibrar` | Desequilibrar | 2 | Tática | 1D + 1F | Aplique enraizado a um inimigo a até 1 quadrado. |
| `forca_de_vontade` | Força de Vontade | 2 | Tática | 2F | Anule uma condição que você receberia. |
| `explosao_de_vigor` | Explosão de Vigor | 3 | Reação de ataque | 2F | Depois de um ataque seu com arma corpo a corpo, acertando ou não, ataque com ela de novo, sem passar a prioridade. Esse golpe custa 2 a menos (mínimo de 1), ignora o limite por turno e não é dobrado por Posição Ofensiva. |
| `diminuir_espaco` | Diminuir Espaço | 3 | Reação de ataque | 1D | Ao fazer um ataque, reduza X do seu movimento disponível. Ele causa +2X de dano. |
| `combo` | Combo | 3 | Melhoria | 2F | No final do turno, se um ataque seu causou dano, ganhe 1 vigor de Força. |
| `transpassar` | Transpassar | 3 | Reação de ataque | 2D | Após um ataque bem-sucedido, distribua o dano entre todos os inimigos no alcance da sua arma. Eles não podem responder com esquiva ou defesa. O ataque recebe +3 de dano. |
| `forca_interior` | Força Interior | 4 | Tática | 3F | Só se você não atacou. Você não ataca neste turno, e seu primeiro ataque com arma no próximo turno causa +8 de dano. |
| `golpe_no_joelho` | Golpe no Joelho | 4 | Reação de ataque | 3F | Ao atacar com arma corpo a corpo, o ataque causa +2 de dano e, se acertar, deixa o alvo enraizado. |
| `investida` | Investida | 4 | Ataque | 2D + XF | Avance até 4 casas em linha reta e ataque com a arma, pagando o golpe: +1 de dano por casa e +X (máximo 6). Se não puder atacar ao chegar, o ataque é perdido. |
| `emboscada` | Emboscada | 4 | Tática | 3F | Até o fim do próximo turno, o primeiro inimigo que entrar ou começar o turno no seu engajamento sofre um ataque da sua arma, sem resposta. Com 8 ou mais de dano, fica atordoado. |
| `ritmo_de_batalha` | Ritmo de Batalha | 4 | Melhoria | 2F + 1I | Uma vez por turno, quando um ataque seu causar dano, você pode pagar 2I para comprar 1 carta. |
| `patada_de_urso` | Patada de Urso | 5 | Reação de ataque | 2F | Ao atacar, some ao dano a Força que restou na sua reserva, sem gastá-la. No próximo turno, você não pode pagar custos de Força. |
| `nocaute` | Nocaute | 5 | Reação de ataque | 1F | Ao atacar: se o ataque causar 10 ou mais de dano, o alvo fica atordoado. Quando o atordoamento acaba, ele fica enraizado. |
| `salto_do_tigre` | Salto do Tigre | 5 | Movimento | 4F + 2D | Avance até 5 casas em linha reta, sem gastar movimento. Ao chegar, enraíze um inimigo no seu engajamento. |
| `devolver_golpe` | Devolver o Golpe | 5 | Defesa | 4F | Em resposta a um ataque corpo a corpo contra você, anule-o e cause ao atacante o dano que ele causaria. |
| `mestre_de_armas` | Mestre de Armas | 5 | Melhoria | 3F + 2I | Seus ataques com arma custam 3F a menos (mínimo de 1F) e podem ser usados uma vez a mais por turno. |

## Habilidades de Mago (rascunho)

Criadas para o protótipo, com 6 habilidades de nível 1, 4 em cada um dos níveis 2, 3 e 4, e 3 de nível 5. Todas são magias. Magias de projétil podem ser anuladas por Balançar o Corpo.

| id | Nome | Nível | Subtipo | Custo | Texto |
|---|---|---:|---|---|---|
| `dardo_de_mana` | Dardo de Mana | 1 | Ataque | 2I | Projétil, alcance 5. Cause 3 de dano mágico. |
| `barreira_de_mana` | Barreira de Mana | 1 | Defesa | 2I | Em resposta a um ataque contra você, reduza o dano dele em 4, seja físico ou mágico. |
| `foco_arcano` | Foco Arcano | 1 | Melhoria | 1I | Sua primeira magia de ataque em cada turno causa +2 de dano. |
| `passo_arcano` | Passo Arcano | 1 | Movimento | 3I | Teleporte-se para uma casa livre a até 3 casas. Isso não ativa Golpe Oportuno. |
| `repulsao` | Repulsão | 1 | Tática | 4I | Alcance 2. Empurre um inimigo 1 casa, se ela estiver livre. Pode ser usada em resposta a ser engajado, antes do ataque. Não ativa Golpe Oportuno. |
| `passos_pesados` | Passos Pesados | 1 | Tática | 3I | Alcance 5. Aplique lentidão a um inimigo: −2 de movimento até o final do próximo turno. |
| `explosao_arcana` | Explosão Arcana | 2 | Ataque | 4I | Alcance 4, área em cruz. Cause 4 de dano mágico a todos na área, inclusive aliados. |
| `raizes_de_mana` | Raízes de Mana | 2 | Tática | 3I | Alcance 4. Aplique enraizado a um inimigo. |
| `contramagica` | Contramágica | 2 | Tática | 3I | Em resposta a uma magia inimiga, anule-a. O custo dela continua pago. |
| `fluxo_de_mana` | Fluxo de Mana | 2 | Melhoria | 2I | No final de cada turno, ganhe 1 vigor de Inteligência. |
| `lanca_arcana` | Lança Arcana | 3 | Ataque | 4I + XI | Linha reta, alcance 6. Cause 5 + X de dano mágico a todos na linha, inclusive aliados. |
| `choque_mental` | Choque Mental | 3 | Tática | 4I | Alcance 4. Atordoe um inimigo: ele não faz mais nada neste turno. |
| `sobrecarga` | Sobrecarga | 3 | Reação de ataque | 2I | Ao conjurar uma magia de ataque, dobre o dano base dela. Perca 3 de vida. |
| `egide_arcana` | Égide Arcana | 3 | Defesa | 3I | Em resposta a um ataque contra um aliado a até 3 casas, anule o dano causado a ele. |
| `tempestade_arcana` | Tempestade Arcana | 4 | Ataque | 6I | Alcance 5, área de 3 x 3. Cause 7 de dano mágico a todos na área, inclusive aliados. |
| `drenar_vigor` | Drenar Vigor | 4 | Tática | 3I | Alcance 4. Um inimigo perde até 3 de vigor do tipo que mais tem, e você ganha o mesmo em Inteligência. |
| `reflexo_arcano` | Reflexo Arcano | 4 | Defesa | 3I | Em resposta a um ataque contra você, reduza o dano dele em 4 e cause 3 de dano mágico ao atacante. |
| `mente_expandida` | Mente Expandida | 4 | Melhoria | 2I | Na fase de compra, compre até ter 1 carta a mais na mão. |
| `desintegrar` | Desintegrar | 5 | Ataque | 6I | Projétil, alcance 5. Cause 9 de dano mágico e destrua a armadura do alvo, física ou arcana. |
| `passo_etereo` | Passo Etéreo | 5 | Defesa | 4I | Em resposta a um ataque contra você, anule o dano que ele causaria a você e teleporte-se para uma casa livre a até 2 casas. |
| `ascensao_arcana` | Ascensão Arcana | 5 | Melhoria | 4I | Seus ataques de dano mágico causam +2 de dano. |

## Monstros

Usadas só pela IA e pagas com Miasma (M). As regras dos monstros estão na seção 16 das [regras](regras.md).

| id | Nome | Tipo | Nível | Custo | Efeito |
|---|---|---|---|---|---|
| `miasma` | Miasma | Vigor | | | Gera 2M |
| `miasma_denso` | Miasma Denso | Vigor | | | Gera 3M |
| `bote` | Bote | Ataque | 1 | 1M | Avance até 3 casas em linha reta e ataque com a arma, pagando o golpe: +1 de dano por casa. |
| `mordida_dilacerante` | Dilacerar | Reação de ataque | 1 | 1M | Ao atacar com a arma, o ataque causa +2 de dano. |
| `couro_grosso` | Couro Grosso | Defesa | 1 | 1M | Em resposta a um ataque contra você, reduza o dano dele em 3. |
| `uivo` | Uivo | Tática | 1 | 2M | Até o final do turno, os ataques de todos os seus aliados e os seus causam +1 de dano. |
| `uivo_ancestral` | Uivo Ancestral | Tática | 1 | 4M | Uma vez por combate. Invoque 3 lobos perto de você. Eles já podem se mover, mas só compram cartas no próximo turno. |
| `rosnar` | Rosnar | Tática | 1 | 2M | Até o final do próximo turno, os outros lobos a até 5 casas, em círculo, causam +2 de dano. Não acumula. |
| `lamber_feridas` | Lamber Feridas | Tática | 1 | 2M | Alcance 3. Outro aliado recupera 4 de vida. |
| `estocada_suja` | Golpe Sujo | Reação de ataque | 2 | 2M | Ao atacar com a arma, o ataque causa +1 de dano e, se acertar, deixa o alvo lento. |
| `ponta_envenenada` | Ponta Envenenada | Reação de ataque | 2 | 2M | Ao atacar com a arma, se o ataque acertar, envenena o alvo: ele perde 2 de vida no final deste turno e do próximo. |
| `rede` | Rede | Tática | 2 | 3M | Alcance 3. Aplique enraizado a um inimigo. |
| `esquiva_covarde` | Esquiva Covarde | Esquiva | 2 | 3M | Anule um ataque corpo a corpo contra você. |
| `contragolpe_morto` | Contragolpe Morto | Ataque | 3 | 3M | Antes de receber o dano de um ataque, ataque o inimigo com sua arma, se ele estiver no alcance. |
| `mao_da_cova` | Mão da Cova | Tática | 3 | 2M | Alcance 4. Aplique lentidão a um inimigo: ele tem -2 de movimento até o final do próximo turno. |
| `toque_sepulcral` | Toque Sepulcral | Ataque | 3 | 3M | Alcance 1. Cause 3 de dano mágico. Se acertar, recupere 3 de vida. |
| `muralha_de_ossos` | Muralha de Ossos | Defesa | 3 | 2M | Em resposta a um ataque contra você, reduza o dano dele em 4. |
| `pancada_no_chao` | Pancada no Chão | Ataque | 4 | 5M | Ataque um inimigo vizinho com dano base 4 e atordoe-o: ele não faz mais nada neste turno. |
| `arremessar_pedra` | Arremessar Pedra | Ataque | 4 | 4M | Projétil, alcance 5. Cause 6 de dano físico. |
| `sede_de_sangue` | Sede de Sangue | Melhoria | 4 | 3M | Seus ataques causam +2 de dano. |
| `carne_que_fecha` | Carne que Fecha | Defesa | 4 | 3M | Recupere 6 de vida. |
| `passada_pesada` | Passada Pesada | Movimento | 4 | 2M | Ganhe +2 de movimento até o final do turno. Você pode se mover em seguida. |
| `sopro_de_fogo` | Sopro de Fogo | Ataque | 5 | 6M | Linha reta, alcance 5. Cause 8 de dano mágico a todos na linha, inclusive aliados. |
| `bater_de_asas` | Bater de Asas | Tática | 5 | 3M | Alcance 2. Empurre um inimigo até 2 casas. Pode ser usada quando você é engajado, antes do ataque. |
| `voo` | Voo | Movimento | 5 | 3M | Voe até uma casa livre a até 4 casas, por cima de tudo. Não ativa Golpe Oportuno. |
| `escamas` | Escamas | Defesa | 5 | 2M | Em resposta a um ataque contra você, reduza o dano dele em 4. |
| `varrer_com_a_cauda` | Varrer com a Cauda | Ataque | 5 | 2M | Quando um inimigo sair do seu alcance, ataque-o com sua arma. Ele não pode usar esquivas. |
| `rugido` | Rugido Aterrador | Tática | 5 | 5M | Alcance 3. Atordoe um inimigo: ele não faz mais nada neste turno. |
| `coracao_em_brasa` | Coração em Brasa | Melhoria | 5 | 3M | No final de cada turno, ganhe 1 de energia. |
| `marcar_presa` | Marcar a Presa | Tática | 1 | 2M | Alcance 4. Até o final do turno, os ataques contra um inimigo causam +2 de dano. |
| `remendo_tribal` | Remendo Tribal | Tática | 2 | 3M | Alcance 4. Outro aliado recupera 5 de vida. |
| `tambor_de_guerra` | Tambor de Guerra | Tática | 2 | 3M | Até o final do turno, você e todos os seus aliados causam +1 de dano e têm +1 de movimento. |
| `praga` | Praga | Tática | 2 | 3M | Alcance 4. Envenene um inimigo: ele perde 2 de vida no final deste turno e do próximo. |
| `escudo_de_sucata` | Escudo de Sucata | Defesa | 2 | 2M | Em resposta a um ataque contra você, reduza o dano dele em 4. |
| `reerguer_ossos` | Reerguer Ossos | Tática | 3 | 3M | Alcance 4. Outro aliado recupera 4 de vida. Se já se remontou, pode se remontar mais uma vez. |

**Baralhos:**

| Monstro | Miasma | Miasma Denso | Cartas |
|---|---:|---:|---|
| Lobo | 4 | 0 | Bote, Dilacerar, Couro Grosso, Uivo |
| Lobo Alfa | 4 | 0 | Bote, Marcar a Presa, Couro Grosso, Uivo |
| Alfa Ancião | 4 | 1 | 2 × Rosnar, Marcar a Presa, Lamber Feridas, Couro Grosso, e o Uivo Ancestral já na mão |
| Goblin Lanceiro | 4 | 0 | Golpe Sujo, Rede, Esquiva Covarde, Dilacerar |
| Goblin Arqueiro | 4 | 0 | Ponta Envenenada, Rede, Esquiva Covarde, Dilacerar |
| Goblin Xamã | 4 | 1 | Remendo Tribal, Tambor de Guerra, Praga, Esquiva Covarde |
| Goblin Campeão | 4 | 1 | Bote, Golpe Sujo, Escudo de Sucata, Dilacerar |
| Esqueleto | 3 | 2 | Contragolpe Morto, Mão da Cova, Toque Sepulcral, Muralha de Ossos |
| Necromante | 3 | 2 | Reerguer Ossos, Mão da Cova, Praga, Muralha de Ossos |
| Ogro | 5 | 2 | Pancada no Chão, Arremessar Pedra, Sede de Sangue, Carne que Fecha, Passada Pesada, Couro Grosso |
| Dragão Jovem | 5 | 3 | Sopro de Fogo, Bater de Asas, Voo, Escamas, Varrer com a Cauda, Rugido Aterrador, Coração em Brasa |
