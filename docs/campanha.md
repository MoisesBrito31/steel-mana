# Steel & Mana: campanha

**Versão 1.6.** Primeira base jogável. Os números ficam em `dados/campanha_db.gd`.

O jogador é o gestor de uma equipe de aventureiros. O dinheiro move tudo: contratar, pagar salários, equipar, treinar e curar custam ouro, e o ouro vem do que se vende na cidade. **Combate não dá experiência, só itens.**

## 1. Ciclo

Cidade, viagem até um calabouço, exploração dos andares, viagem de volta e venda do que foi trazido.

O tempo é contado em dias. Cada viagem, de ida ou de volta, leva 1 dia, e na cidade é possível deixar um dia passar. Curas e treinos continuam enquanto o grupo está fora.

**Campanhas guardadas:** cada campanha tem nome e arquivo próprios, sem limite de quantidade. O botão Campanha do menu principal lista todas, para continuar, apagar ou começar outra. Cada uma é guardada sozinha a cada passo.

## 2. Cidade

| Local | O que faz |
|---|---|
| Guilda | Contratar, equipar, montar o baralho e dispensar |
| Mercado | Vender itens e equipamentos, e comprar equipamentos |
| Centro de Treinamento | Subir de nível, aprender habilidades e truques, e mudar o vigor do baralho |
| Enfermaria | Tratar quem caiu |
| Portão | Mapa da região |

A campanha começa com 260 de ouro.

### 2.1. Guilda

São 4 candidatos, trocados a cada 3 dias. Dois deles são sempre de nível 1, um Soldado e um Mago. Os outros chegam até um nível acima do calabouço mais difícil já selado. Cada um traz equipamento e baralho próprios.

| Nível | 1 | 2 | 3 | 4 | 5 |
|---|---:|---:|---:|---:|---:|
| Contrato | 60 | 140 | 250 | 390 | 560 |

Ao contrato se somam 40% do valor do equipamento. A equipe tem até 8 aventureiros. Dispensar custa uma multa de 25% do contrato, e a pessoa leva o que está usando.

**Salários:** a cada 7 dias (dias 8, 15, 22...) a guilda paga todos. O salário de uma semana é a soma de:

| Parte | Nível 1 | 2 | 3 | 4 | 5 |
|---|---:|---:|---:|---:|---:|
| Base | 25 | 45 | 70 | 100 | 140 |

- 4 x nível da carta, por habilidade no arsenal, esteja ou não no baralho.
- 3 por truque no arsenal.

O valor é combinado com uma semana de antecedência: no dia do pagamento paga-se o que estava combinado, e só então ele é reajustado pelo nível e arsenal do momento, para valer no pagamento seguinte. Quem é contratado no meio da semana recebe, na primeira vez, só pelos dias que faltavam.

**Se faltar ouro**, paga-se quem der, na ordem da equipe. Quem não recebeu fica parado, sem treinar nem partir em expedição, até o atraso ser pago na Guilda. Se faltar de novo no pagamento seguinte, vai embora com o que está usando, a não ser que esteja em uma expedição. Dispensar alguém também exige pagar o atraso.

Ninguém fica desarmado: a arma só pode ser trocada por outra.

### 2.2. Mercado

Itens são vendidos pelo valor deles; equipamentos usados, por 40% do preço.

### 2.3. Centro de Treinamento

| Treino | Preço | Dias |
|---|---|---:|
| Subir de nível, até o 5 | 90 x nível atual | 2 |
| Aprender uma habilidade | 30 + 25 x nível da carta | 1 |
| Aprender um truque | 40 | 1 |
| Vigor: cada carta comum posta ou tirada | 20 | 1 no total |
| Vigor: cada melhoria posta, já com a retirada de uma comum | 40 x grau | 1 no total |

Só dá para aprender habilidades da própria classe, até o nível do aventureiro. A carta entra no arsenal e pode ser posta no baralho. Cada aventureiro chega sabendo os truques e habilidades do próprio baralho.

O treino de vigor junta quantas mudanças o jogador quiser em um só dia. **De graça, só se trocam as cartas de ação do arsenal e o equipamento**; o vigor não muda na montagem do baralho.

**Na campanha, todos os limites de construção do baralho são obrigatórios**, inclusive os que nas partidas avulsas só geram aviso.

### 2.4. Enfermaria

Quem cai em combate fica fora até ser tratado: 30 de ouro por nível e 2 dias. A outra saída é dispensar e contratar outra pessoa, que fica mais caro, mas é imediato.

### 2.5. Falência e fim de jogo

A campanha acaba quando não há mais como lucrar nem pagar o que se deve. As duas condições precisam valer juntas:

- **Ninguém pode trabalhar:** todos estão fora de combate ou parados por salário atrasado. Quem está em tratamento ou treino, com o salário em dia, ainda conta como alguém que vai voltar.
- **Não há dinheiro para mudar isso:** o ouro, mais a venda de tudo o que está no depósito e do equipamento em uso, não paga a saída mais barata. A saída pode ser curar alguém e quitar o atraso dele, ou contratar o aventureiro mais barato que ainda pode aparecer na guilda.

A tela de fim de jogo mostra quanto faltou, quantos dias a guilda durou e quantos calabouços selou. Dali se recomeça do dia 1 ou se volta ao menu. Na lista de campanhas, ela aparece como falida.

## 3. Região

O mapa mostra os calabouços abertos, até 5 ao mesmo tempo. A campanha começa com 3: dois de nível 1 e um de nível 2. A cada dia há 35% de chance de surgir mais um, até um nível acima do mais difícil já selado. Se não houver nenhum de nível 1 aberto, o próximo será.

**Ladrões:** cada viagem pode ter uma emboscada, com 12% de chance na ida e 30% na volta. O bando depende do nível médio e do número de aventureiros de pé, e do valor da mochila:

| Mochila, por nível médio do grupo | Ladrões | Nível deles |
|---|---|---|
| Menos de 50 | Um a menos que o grupo, no mínimo 1 | Um abaixo do grupo |
| 50 ou mais | Igual ao grupo | Um abaixo do grupo |
| 150 ou mais | Igual ao grupo | Igual ao do grupo |

Exemplo: um grupo de nível 2 passa a chamar atenção com 100 de ouro na mochila, e atrai os mais fortes com 300. Na ida, a mochila está vazia.

O ladrão de nível 0 usa uma adaga e não tem habilidades. Do nível 1 em diante, eles usam os baralhos prontos de soldado do mesmo nível.

| Nível do ladrão | 0 | 1 | 2 | 3 | 4 | 5 |
|---|---:|---:|---:|---:|---:|---:|
| Vida | 8 | 8 | 10 | 11 | 12 | 12 |

- Na ida, o jogador luta ou volta para a cidade.
- Na volta, luta ou entrega a mochila inteira.

Vencer dá Moedas Antigas. Perder tem o mesmo efeito de qualquer derrota.

## 4. Calabouço

Vão de 1 a 3 aventureiros. Os andares descem, cada um com 5 salas fechadas que só se revelam ao entrar. **A escada está escondida em uma delas**, e só dá para descer depois de encontrá-la. No último andar está só o chefe.

| Sala | O que acontece |
|---|---|
| Escada | Libera a descida. Há exatamente uma por andar |
| Encontro | Combate. Há pelo menos dois por andar |
| Tesouro | 1 ou 2 itens de valor |
| Descanso | Quem está de pé recupera 5 de vida e tira 1 Fadiga do baralho |
| Chefe | Combate final |

- **A vida perdida continua** de uma sala para a outra. Ao chegar à cidade, quem está de pé se recupera por completo.
- **A Fadiga também continua:** as que estiverem com o personagem no fim do combate, na mão, no baralho ou no descarte, entram no baralho dele no combate seguinte. Pagar para remover uma Fadiga na luta vale para o resto da expedição. Ao chegar à cidade, todas somem.
- **Quem cai** não volta a lutar nessa expedição.
- **Equipamento quebrado** em combate volta consertado no seguinte.
- **Voltar** é possível a qualquer momento entre as salas, levando a mochila. Na próxima visita, o calabouço recomeça do primeiro andar.
- **Derrota ou desistência:** todos caem, e a mochila é perdida.
- **Chefe derrotado:** o calabouço é selado e sai do mapa. A cidade paga uma recompensa, e o chefe deixa um tesouro.

| Calabouço | Nível | Andares | Chefe | Recompensa |
|---|---:|---:|---|---:|
| Toca | 1 | 4 | Alfa Ancião | 80 |
| Mina | 2 | 4 | Rei Goblin | 150 |
| Cripta | 3 | 5 | Senhor da Cripta | 250 |
| Forte | 4 | 5 | Quebra-Muralhas | 400 |
| Covil | 5 | 6 | Dragão das Cinzas | 700 |

### 4.1. Andares mais fundos são mais difíceis

O **Alfa Ancião** tem 30 de vida e começa com um lobo ao lado. Uma vez por combate, uiva e invoca mais três. O Rosnar dele dá +2 de dano aos lobos próximos, então vale separar a matilha ou derrubá-lo cedo.

Cada andar tem a própria lista de grupos, e o mesmo grupo nunca aparece duas vezes seguidas. Em cima estão os monstros comuns. Mais abaixo aparecem os líderes e os grupos maiores:

| Calabouço | Primeiros andares | Últimos andares |
|---|---|---|
| Toca | Lobos | Lobo Alfa com a matilha |
| Mina | Goblins comuns e lobos | Goblin Campeão e Goblin Xamã |
| Cripta | Esqueletos e goblins | Necromante acompanhado, ou três esqueletos |
| Forte | Um ogro, ou goblins com o Campeão | Ogro com Campeão, Lobo Alfa ou dois lobos |
| Covil | Ogro ou esqueletos em grupos mistos | Dois ogros, ou ogro com Necromante e esqueleto |

Além disso, um dos monstros do encontro pode vir em versão **de Elite** ou **Corrompida** (ver [regras.md](regras.md), seção 16). A chance vai de 15% no primeiro andar a 40% no último antes do chefe.

### 4.2. Campos de batalha

Cada encontro sorteia um campo novo entre os estilos do calabouço. O chefe luta sempre no estilo principal, mas em um campo sorteado. Os terrenos estão em [regras.md](regras.md), seção 8.

| Lugar | Estilo principal | Também aparecem |
|---|---|---|
| Toca | Clareira | Margem do Rio, Pântano |
| Mina | Caverna | Margem do Rio, Clareira |
| Cripta | Ruínas | Caverna, Pântano |
| Forte | Ruínas | Clareira, Margem do Rio |
| Covil | Covil | Caverna, Ruínas |
| Estrada (ladrões) | Clareira, Margem do Rio ou Pântano | |

## 5. Itens

Por enquanto só servem para vender. Os de monstro serão ingredientes de armas e artefatos.

Cada monstro deixa sempre o item comum e, em 30% das vezes, também o raro. O chefe sempre deixa os dois.

- **Elite:** deixa o comum em dobro e o raro com certeza.
- **Corrompido:** deixa também uma Essência de Miasma, que vale 25.

| Monstro | Comum | Valor | Raro | Valor |
|---|---|---:|---|---:|
| Lobo | Pele de Lobo | 7 | Presa Afiada | 20 |
| Lobo Alfa | Presa Afiada | 20 | Presa do Alfa | 45 |
| Alfa Ancião | Presa Afiada | 20 | Presa do Alfa | 45 |
| Goblins Lanceiro e Arqueiro | Tendão de Goblin | 11 | Frasco de Veneno | 30 |
| Goblin Xamã | Tendão de Goblin | 11 | Totem Goblin | 45 |
| Goblin Campeão | Tendão de Goblin | 11 | Insígnia do Campeão | 60 |
| Esqueleto | Osso Rúnico | 20 | Pó de Cripta | 50 |
| Necromante | Osso Rúnico | 20 | Crânio Entalhado | 100 |
| Ogro | Ferro Bruto | 55 | Dente de Ogro | 120 |
| Dragão Jovem | Escama de Dragão | 180 | Coração de Dragão | 450 |

| Tesouro | Valor |
|---|---:|
| Moedas Antigas | 25 |
| Cálice de Prata | 50 |
| Joia Lapidada | 100 |
| Coroa Perdida | 220 |

## 6. Próximas partes

- **Invasão:** calabouços abertos por muito tempo atacam a cidade. O jogador cancela a expedição para defendê-la ou a pausa e usa um time reserva. Até lá, deixar os dias passarem não tem custo.
- **Forja:** armas e artefatos feitos com os ingredientes.
