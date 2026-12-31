# Steel & Mana: regras do jogo

**Versão 2.34.** Regras implementadas no primeiro protótipo.

Marcadores como **[P-21]** apontam para uma decisão em aberto em [pendencias.md](pendencias.md). As cartas estão em [cartas.md](cartas.md).

## 1. Visão geral

RPG tático de cartas em tabuleiro quadriculado. O combate combina movimentação, cartas, gestão de vigor, ataques e respostas defensivas.

**Tema:** *Steel* (aço) representa as classes guerreiras; *Mana* (magia), as classes mágicas.

**Times:** cada jogador controla um time de 1 a 3 personagens. Cada personagem tem seu próprio baralho. O jogador cuida da preparação e das decisões de combate de todo o time.

**Modos:** campanha contra a IA, descrita em [campanha.md](campanha.md), e jogador contra jogador online.

**Protótipo atual:** times de 1 a 3 personagens, contra outro time (da IA ou controlado pelo mesmo jogador) ou contra grupos de monstros (seção 16).

Cada personagem possui classes e níveis, pontos de vida, um arsenal, um baralho montado a partir dele, equipamentos e efeitos persistentes.

As cartas ficam em duas áreas:

- **Mente:** vigor, truques e habilidades de classe.
- **Corpo:** armas, armaduras, escudos, buffs e efeitos persistentes.

## 2. Glossário

| Termo | Significado |
|---|---|
| Nível base | Soma dos níveis de todas as classes do personagem |
| Arsenal | Todas as cartas que o personagem tem disponíveis |
| Baralho | Cartas do arsenal escolhidas para a partida |
| Vigor | Recurso que paga custos: Força (F), Destreza (D) ou Inteligência (I) |
| Reserva | Vigor de um personagem já gerado e ainda não gasto. Acumula entre turnos |
| Mana | Nome temático da magia. Por enquanto é paga com vigor de Inteligência |
| Time | De 1 a 3 personagens controlados pelo mesmo jogador |
| Engajar | Terminar um movimento com um inimigo no alcance da sua arma corpo a corpo |
| Prioridade | Direito de agir. Passa ao adversário quando uma ação termina |
| Turno | Ciclo completo, compartilhado por todos os jogadores. "Seu turno" nas cartas é este mesmo turno |
| Magia | Qualquer habilidade de Mago |
| Dano base | Dano da arma antes de bônus |
| Redução | Valor subtraído do dano recebido |
| Defesa física | Armadura ou escudo que só reduz dano físico |
| Defesa arcana | Armadura ou escudo que só reduz dano mágico |
| Limiar | Dano do tipo que o item defende que, recebido em um único golpe, quebra a armadura ou o escudo |
| X | Quantidade escolhida e paga pelo jogador |

## 3. Classes e níveis

Um personagem pode ter uma ou mais classes, cada uma com progressão e habilidades próprias.

Exemplo: Soldado 3 + Mago 2 = nível base 5.

Soldado e Mago têm habilidades definidas até o nível 5. As de Mago são um rascunho **[P-31]**.

## 4. Construção do baralho

| Categoria | No arsenal | Limite no baralho |
|---|---|---|
| Vigor | Todas | Mínimo de 40% das cartas do baralho |
| Truques | Todos, para qualquer classe e nível | Nível base, com até 3 cópias de cada |
| Habilidades de classe | Livre durante os testes | 1 cópia de cada |

O tamanho total é variável, com mínimo de 5 cartas.

O limite de cópias é obrigatório: um baralho que o ultrapassa não pode ser salvo nem usado. **Durante os testes**, os outros limites (vigor mínimo, total de truques e habilidades acima do nível do personagem) só geram aviso. Ela também permite trocar a classe do personagem: as cartas continuam no baralho, e a tela oferece retirar as habilidades da outra classe.

### 4.1. Vigor

Pelo menos 40% das cartas do baralho devem ser de vigor, arredondando para cima. A divisão entre F, D e I é livre, e a quantidade não depende do nível.

Exemplo: um baralho de 15 cartas precisa de 6 ou mais cartas de vigor.

**Vigor melhorado:** cada nível do personagem, até o 5, abre um espaço de melhoria. Em cada espaço, o jogador pode trocar uma carta comum de vigor (+2) por uma versão melhorada da sua classe. As melhorias se acumulam: um personagem de nível 5 pode ter cinco. O total de cartas não muda, e elas contam para o mínimo de 40%.

| Espaço do nível | Vigor total | Pura | Com Destreza | Mista |
|---|---|---|---|---|
| 1 e 2 | 3 | +3 | +2 e +1D | +2 e +1 |
| 3 e 4 | 4 | +4 | +2 e +2D | +2 e +2 |
| 5 | 5 | +5 | +3 e +2D | +3 e +2 |

O primeiro número é do vigor principal da classe: Força para o Soldado, Inteligência para o Mago. Na mista, o segundo é o contrário: Inteligência para o Soldado, Força para o Mago. Usar o Peso do Corpo só descarta cartas comuns de Força.

### 4.2. Truques

Não precisam ser desbloqueados. Só a quantidade no baralho é limitada.

### 4.3. Habilidades de classe

Nas partidas avulsas, a escolha de habilidades é livre, mas a montagem avisa quando uma delas está acima do nível do personagem. Na campanha, só entram as que o aventureiro já sabe; as outras são aprendidas no Centro de Treinamento.

### 4.4. Fadiga

É a única desvantagem em uso. Quando o baralho de um personagem acaba, o descarte é embaralhado para formar um novo baralho e uma Fadiga é adicionada a ele.

Se estiver na mão no final do turno, a Fadiga é descartada, tira 5 de vida (sem matar) e põe mais uma Fadiga no descarte. Isso acontece antes do descarte opcional, que portanto não evita o efeito.

Pagar 1 de vigor, de qualquer tipo, remove a Fadiga do combate. Isso não passa a prioridade.

Na campanha, a Fadiga que sobra acompanha o personagem até o fim da expedição. Ver [campanha.md](campanha.md).

As outras cinco desvantagens continuam no catálogo, mas estão desativadas.

## 5. Turno e prioridade

O turno é compartilhado: todos os jogadores agem dentro dele, alternando a prioridade.

### 5.1. Ciclo

1. **Início:** recebe a prioridade o time com mais Destreza acumulada na reserva, somando seus personagens vivos. A conta é feita depois do vigor passivo. Em caso de empate, como no primeiro turno, ela é sorteada.
2. **Ações:** quem tem a prioridade escolhe uma jogada com qualquer personagem do seu time. Quando ela termina, a prioridade passa ao adversário.
3. **Encerramento:** quem não pode ou não quer agir passa. O turno acaba quando todos passam em sequência.
4. **Renovação:** resolvem-se os efeitos de final de turno, cada personagem recebe 1 de vigor passivo, do tipo que o jogador escolher, pode descartar cartas da mão e compra até ter 5.

O descarte antes da compra é opcional e de qualquer quantidade. As cartas mantidas continuam na mão. Cartas de vigor descartadas assim não geram vigor. Depois da compra, o ciclo recomeça.

Na preparação da partida, cada personagem compra sua primeira mão de 5 cartas.

### 5.2. Jogadas

| Jogada | Passa a prioridade? | Limite |
|---|---|---|
| Mover-se, usando todo o deslocamento ou parte dele | Sim, exceto ao engajar | Deslocamento do personagem no turno |
| Jogar carta de ação | Sim; Correr e Acrobacia permitem se mover antes | Recursos |
| Atacar | Sim | Recursos e modos "1/turno" da arma |
| Jogar carta de vigor | Não | Cartas na mão |
| Responder a um ataque | Não | Recursos |

O deslocamento não usado continua disponível até o final do turno. Não há limite de ações ou ataques, desde que haja recursos.

O movimento acontece casa a casa. Ao sair do alcance da arma de um inimigo, mesmo que tenha começado e vá terminar fora dele, o personagem para e o inimigo pode responder com Golpe Oportuno. Depois ele segue até o destino, a menos que caia, fique enraizado ou não tenha mais movimento.

Entre os caminhos mais curtos, o personagem usa sempre o que menos sai do alcance de inimigos.

**Cartas de deslocamento:** depois de Correr ou Acrobacia, o personagem pode se mover na mesma jogada, antes de a prioridade passar. Esse movimento segue as regras normais: pode engajar e pode ativar Golpe Oportuno. Se o jogador não quiser se mover, a prioridade passa e o movimento continua disponível no turno.

### 5.3. Engajar

Se um personagem com arma corpo a corpo termina um movimento com um inimigo no alcance dela, ele pode fazer um ataque antes de passar a prioridade: com essa arma ou com uma carta de ataque, como Golpear com Escudo.

- O ataque paga o custo normal e respeita os modos "1/turno".
- O ataque pode receber reações de ataque normalmente.
- Antes de atacar, ele pode jogar cartas de vigor, mas nenhuma outra.
- Depois do ataque, ou se ele desistir, a prioridade passa ao adversário.
- Se ele não puder pagar nenhum ataque, a prioridade passa direto.
- Quem foi engajado pode responder antes do ataque com cartas como Repulsão. Se o inimigo sair do alcance, o ataque se perde.
- Teleporte não engaja, e armas de projétil também não.

### 5.4. Fim da partida

Um personagem com vida zero sai do combate. Vence quem eliminar o time adversário. Na campanha, quem é eliminado fica fora até ser tratado na enfermaria.

## 6. Vigor e custos

Associação geral entre categoria e atributo:

| Categoria | Atributo | Exceções na planilha |
|---|---|---|
| Esquiva | D | Nenhuma |
| Movimento | D | Nenhuma |
| Defesa | F | Aparar (3D) |
| Ataque | F | Adaga, lança, arcos e bestas (D); cajado (I) |
| Análise | I | Nenhuma |
| Tática | I | Táticas de Soldado (F e D) |
| Reação de ataque | F ou D | Sobrecarga (I) |

A tabela é uma orientação de design. **O custo válido é sempre o escrito na carta.**

**Gerar vigor:** ao jogar uma carta de vigor, ela é descartada e o vigor impresso nela é somado à reserva. As melhoradas podem somar dois tipos de uma vez.

**Reserva:** cada personagem tem a sua, válida durante o combate. Ela acumula entre turnos e não tem limite. Não existe vigor genérico.

**Custo sem tipo:** pode ser pago com qualquer tipo de vigor. Hoje só a Fadiga usa.

### 6.1. Mana

A magia não tem recurso próprio por enquanto: cartas mágicas são pagas com vigor de Inteligência.

### 6.2. Futuro: energias específicas

Fora do primeiro protótipo. Serão energias carregadas durante a batalha que entram no ciclo do baralho. Não fazem parte do arsenal nem da construção do baralho.

Para permitir isso depois, o código deve aceitar novos tipos de recurso e cartas criadas durante o combate. A Fadiga já precisa dessa segunda parte.

## 7. Movimentação

- Somente para casas livres. Duas entidades não ocupam a mesma casa.
- Somente em linha reta, sem diagonal, salvo efeito de carta (Acrobacia).
- Distância: `abs(destino.x - origem.x) + abs(destino.y - origem.y)`.
- Movimento disponível = movimento base + bônus − restrições de equipamento.
- O terreno muda o gasto (seção 8.2).

Fluxo do modo de movimentação:

1. O jogador seleciona seu personagem.
2. A interface de cartas é desabilitada e os tiles disponíveis são destacados.
3. O jogador escolhe uma casa livre e o personagem se move.
4. O jogador encerra o modo. Se o personagem se moveu, a prioridade passa.

## 8. Alcance e área de efeito

São propriedades distintas. O **alcance** diz onde o ataque pode chegar; a **área** diz quais casas são atingidas a partir do ponto de impacto.

```gdscript
"alcance": {
    "tipo": "linha",
    "direcoes": ["reto"],
    "alcance_min": 2,
    "alcance_max": 8
}

"areaEfeito": [
    [0, 1, 0],
    [1, 1, 1],
    [0, 1, 0]
]
```

Na matriz, `1` é casa afetada e `0` não afetada.

| Alcance | Regra |
|---|---|
| Reto | Casas em linha reta, até o limite |
| Reto ou diagonal | As 8 casas vizinhas |
| Projétil e magia à distância | Distância Manhattan, bloqueada por obstáculos, mas não por personagens |

### 8.1. Mapas

Cada combate acontece em um campo novo de 10 × 10 casas. O **estilo** define o cenário e o que costuma aparecer. Entradas, terrenos e obstáculos são sorteados.

| Estilo | O que o marca |
|---|---|
| Clareira | Campo aberto, com lagos pequenos |
| Margem do Rio | Um rio corta o campo, e a trilha o atravessa por uma ponte |
| Pântano | Vários brejos e lagos, árvores mortas |
| Ruínas | Muitos obstáculos: muros e colunas |
| Caverna | Lagos, cristais e, às vezes, um rio subterrâneo |
| Covil | Brejos, ossadas e pedras pontudas |

Todo campo tem uma trilha, e todos sempre se alcançam sem pisar na água. No menu, o jogador escolhe o estilo ou deixa sortear. A Arena de Treino, de desenho fixo, serve aos testes.

### 8.2. Terrenos

| Terreno | Efeito |
|---|---|
| Água | Entrar em cada casa gasta 2 de movimento |
| Trilha | Começar a se mover nela ou pisar nela dá +1 de movimento, uma vez por turno |
| Pântano | Quem começa a se mover nele gasta 1 de movimento a mais, a cada deslocamento. Entrar e atravessar custa o normal |

- Quem só tem 1 de movimento e ainda não andou no turno consegue sair do pântano assim mesmo.
- A trilha não solta quem está enraizado, atordoado ou sem movimento.
- O personagem escolhe sozinho o caminho mais barato até a casa de destino.
- Investida, Salto do Tigre, Voo, empurrões e o recuo do Covarde não são afetados pelo terreno.
- O terreno não muda alcance, linha de visão nem dano.
- Parar o cursor sobre a casa mostra o nome e o efeito.

## 9. Corpo: equipamentos

Tipos: corpo a corpo, projétil, escudo e armadura. Têm banco de dados próprio, separado das cartas de ação.

- **Armas:** um único registro por arma. Se houver vários modos de uso, um popup pergunta qual usar. Alguns modos só podem ser usados uma vez por turno.
- **Defesa física ou arcana:** cada armadura e cada escudo reduz só um tipo de dano. Dá para misturar, por exemplo Couro Reforçado com Broquel Rúnico.
- **Armaduras:** redução passiva, com possível penalidade de movimento e perda de Destreza.
- **Escudos:** redução ativada pagando o custo de uso. Também podem penalizar movimento.
- **Buffs:** habilidades de melhoria e outros efeitos ativos ficam no Corpo. Não há limite de quantidade. Melhorias duram até o fim do combate, e a mesma melhoria não acumula.

Armas de duas mãos impedem o uso de escudo. No protótipo não há troca de equipamento durante o combate: ele é escolhido na montagem do baralho ou na tela inicial.

## 10. Jogar e resolver cartas

**Preparação (`jogarCarta`):** verifica se a carta pode ser jogada e se há vigor, coleta escolhas (alvo, X, modo) e permite confirmar ou cancelar. Nada é pago aqui.

**Resolução (`ResolverCarta`):** valida os alvos de novo, paga os custos, aplica os efeitos e atualiza os estados.

## 11. Ataques

1. O jogador usa uma arma do Corpo e escolhe o modo.
2. O sistema verifica o custo e cria o contexto: atacante, alvo, equipamento, índice da carta (se houver), alcance e área.
3. Os tiles no alcance são destacados. Somente inimigos nesses tiles ficam clicáveis, nunca os tiles.
4. O jogador escolhe o alvo e confirma. O custo é pago.
5. O atacante pode usar reações de ataque.
6. O defensor pode responder, já sabendo do reforço.
7. O dano é calculado e aplicado.

### 11.1. Cálculo do dano

1. Dano base.
2. Multiplicadores.
3. Bônus.
4. Verificação do limiar, com o dano antes das reduções.
5. Reduções, que se somam.
6. Dano mínimo de 1, se o ataque não foi anulado.

**Quebra:** se um único golpe do tipo que o equipamento defende alcança o limiar dele, ele ainda reduz esse golpe e depois quebra até o fim do combate. O dano não se acumula entre golpes. Um escudo só pode quebrar no golpe em que foi ativado.

**Dano físico e mágico:** armas e habilidades de Soldado causam dano físico; o Cajado e as habilidades de Mago causam dano mágico. O ataque do Cajado não é uma magia: Foco Arcano, Sobrecarga e Contramágica não valem para ele. Defesas físicas e efeitos que citam dano físico não reduzem dano mágico, e defesas arcanas não reduzem dano físico.

### 11.2. Ataque e reação de ataque

| Subtipo | O que é | Quando se joga | Cartas |
|---|---|---|---|
| Ataque | A carta faz um ataque por si só | Com a prioridade ou ao engajar | Golpear com Escudo, Dardo de Mana, Explosão Arcana, Lança Arcana |
| Ataque em resposta | Também faz um ataque, mas só em sua janela | Na janela da carta | Golpe Oportuno, Contra-atacar |
| Reação de ataque | Reforça ou emenda um ataque seu | Depois de escolher o ataque ou de ele ser resolvido | Usar o Peso do Corpo, Posição Ofensiva, Diminuir Espaço, Sobrecarga, Transpassar, Explosão de Vigor, Golpe no Joelho, Patada de Urso, Nocaute |

- Uma reação de ataque nunca é jogada sozinha e não passa a prioridade.
- Vale para ataques de arma e de carta, conforme o texto dela.
- Várias reações podem reforçar o mesmo ataque, mas o dano base só dobra uma vez.
- Em ataques de área, ela vale para todos os alvos.
- Se o ataque for esquivado, a reação foi gasta do mesmo jeito.
- Transpassar é usada depois da defesa, se o ataque acertar. Explosão de Vigor é usada depois do dano e dá um segundo golpe, que o alvo pode defender normalmente. As outras vêm antes da defesa.
- O segundo golpe aceita outras reações, menos Posição Ofensiva, e não vale para ataques feitos como resposta.

### 11.3. Investida e Emboscada

**Investida:** o jogador escolhe quanta Força pagar (X, até 6) e em que casa parar. O avanço não gasta movimento nem ativa Golpe Oportuno. Ao chegar, ele escolhe o alvo e o golpe da arma e paga o custo normal desse golpe. O golpe conta para o limite por turno, e o X próprio da arma não vale, porque o dano extra já é o X da carta. O ataque aceita respostas e reações normalmente. Se ele não puder atacar (sem inimigo no alcance, sem vigor para o golpe, golpe já usado no turno ou atordoado no caminho), o ataque e o custo da carta se perdem.

**Emboscada:** vale para arma corpo a corpo e dispara uma vez, de graça, quando um inimigo:

- entra no alcance da arma, andando, investindo, por teleporte ou empurrado; ou
- começa o próximo turno já dentro dele.

O alvo não pode responder ao ataque. Se o dano, depois das reduções, for 8 ou mais, ele fica atordoado. Força de Vontade ainda pode anular o atordoamento. Quem já está ao lado quando a carta é jogada só é atacado no começo do turno seguinte. A Emboscada não dispara em um turno em que seu dono não pode atacar.

### 11.4. Habilidades de nível 5 do Soldado

- **Patada de Urso:** a Força da reserva é contada depois de pagar o ataque e a carta, e não é gasta. No turno seguinte, a Força continua na reserva e pode crescer, mas não paga nada: nem ataques, nem cartas, nem escudo, nem Fadiga.
- **Nocaute:** conta o dano depois das reduções. O atordoamento dura até o fim do turno, e o enraizamento, até o fim do turno seguinte. Força de Vontade evita os dois.
- **Salto do Tigre:** é um movimento, não um ataque. Não ativa Golpe Oportuno, mas ativa Emboscada. Se terminar engajando, o personagem pode atacar pagando o custo normal. Com mais de um inimigo no alcance, enraíza o de menos vida.
- **Devolver o Golpe:** o dano devolvido é o do ataque antes das defesas de quem o recebeu. As defesas do atacante o reduzem, e ele pode responder.
- **Mestre de Armas:** o desconto vale para a parte fixa em Força do ataque, com mínimo de 1F. O X e os custos em Destreza não mudam.

### 11.5. Janelas de resposta

O alvo de um ataque pode responder com defesa, esquiva ou escudo. Algumas habilidades respondem em outros momentos:

| Janela | Cartas que a usam |
|---|---|
| Ataque escolhido (quem decide é o atacante) | Usar o Peso do Corpo, Posição Ofensiva, Diminuir Espaço, Sobrecarga, Golpe no Joelho, Patada de Urso, Nocaute |
| Ataque declarado | Esquivas, defesas e escudos |
| Antes de aplicar o dano | Contra-atacar |
| Após ataque bem-sucedido | Transpassar |
| Ataque com arma corpo a corpo resolvido, acertando ou não (quem decide é o atacante) | Explosão de Vigor |
| Inimigo sai do alcance, inclusive no meio de um movimento | Golpe Oportuno |
| Ao receber condição | Força de Vontade |
| Magia declarada | Contramágica |
| Engajado por um inimigo | Repulsão |

Cada carta de resposta deve declarar sua janela nos dados.

## 12. Condições

| Condição | Aplicada por | Efeito | Duração |
|---|---|---|---|
| Atordoamento | Golpear com Escudo, Choque Mental, Emboscada, Nocaute | Seu turno se encerra: não age, não joga cartas (nem de vigor) e não responde a nada | Fim do turno atual |
| Enraizado | Desequilibrar, Golpe no Joelho, Nocaute, Salto do Tigre, Raízes de Mana | Não pode se mover | Fim do turno seguinte |
| Lento | Passos Pesados, Golpe Sujo, Mão da Cova | −2 de movimento | Fim do turno seguinte |
| Envenenado | Ponta Envenenada | Perde 2 de vida no fim de cada turno, sem redução | Fim do turno seguinte |

Se todos os personagens de um time estão atordoados, o time passa automaticamente. O adversário pode agir em sequência, e o turno acaba quando ele passar. O personagem atordoado ainda recebe o vigor passivo, descarta e compra normalmente no fim do turno.

## 13. Interface

O jogador alterna entre **Mente** (vigor, truques, habilidades) e **Corpo** (armas, armaduras, escudos, buffs), sem misturar os bancos de dados.

A tela mostra a mão do personagem selecionado e um resumo dos demais. Cartas e vigor não são compartilhados entre personagens. Para trocar de personagem, o jogador clica no retrato ou no boneco dele, ou usa as teclas 1 a 3. A prioridade é do time, e o jogo oferece a vez em rodízio: depois que um personagem age e a prioridade volta, o próximo do time é selecionado. **Passar** vale para o personagem selecionado e leva ao seguinte; o time só passa quando todos passarem ou quando o jogador escolhe **Passar o time todo**. Quando o time pode responder, o jogo seleciona sozinho quem tem resposta, mas o jogador pode trocar se mais de um tiver.

**Personagens:** antes da partida, cada time recebe de 1 a 3 personagens, que podem ser repetidos, escolhidos em uma galeria que mostra classe, nível e equipamento. O jogador pode criar os seus, de nível 1 a 5, e depois editar, copiar ou apagar. Os 11 personagens prontos têm cinco versões cada, do nível 1 ao 5: o estilo e o equipamento são os mesmos, e mudam as habilidades, os truques e o vigor melhorado. O personagem novo recebe um baralho inicial dentro das regras:

| Nível | Cartas | Vigor | Truques | Habilidades |
|---|---:|---:|---:|---:|
| 1 | 10 | 5 | 1 | 4 |
| 2 | 12 | 6 | 2 | 4 |
| 3 | 15 | 7 | 3 | 5 |
| 4 | 18 | 9 | 3 | 6 |
| 5 | 20 | 10 | 3 | 7 |

O estilo é fantasia medieval. O tabuleiro é um campo de batalha 3D com a grade marcada no chão, e cada personagem é um boneco que veste a arma, a armadura e o escudo escolhidos. Quando a armadura ou o escudo quebra, some do boneco.

- **Jogar carta:** arraste até o alvo, ou até o tabuleiro se ela não tiver alvo. Clicar também funciona e pede confirmação.
- **Mover:** clique no seu personagem e depois na casa.
- **Atacar:** clique em um inimigo no alcance da arma e, com o dano previsto à vista, clique nele de novo para confirmar.
- **Jogar vigor:** o botão joga de uma vez todas as cartas de vigor do personagem selecionado.
- **Teclas:** V joga o vigor, M move, A ataca, Espaço aciona o botão dourado (confirmar, passar ou não responder), 1 a 3 trocam de personagem. No fim do turno, 1 a 3 escolhem o vigor passivo.
- **Câmera:** arrastar com o botão direito gira, roda do mouse aproxima.
- **Esc ou um clique com o botão direito** cancela a jogada em preparação.
- **Opções:** o botão no canto superior direito ajusta os sons, a velocidade do combate e a aproximação da câmera nos golpes.

O motor informa o que aconteceu, em ordem, e a interface anima. As animações não alteram as regras.

## 14. Dados e arquitetura

| Banco | Conteúdo |
|---|---|
| VigorDB | Cartas de vigor |
| TruquesDB | Truques |
| HabilidadesDB | Habilidades de classe |
| CorposDB | Armas, armaduras e escudos |
| DesvantagensDB | Desvantagens |
| MonstrosDB | Monstros, traços, armas naturais, cartas e encontros |
| MapasDB | Terrenos, estilos de campo e mapas fixos |

Princípios:

1. Separar dados de cartas da lógica de combate.
2. Separar arsenal de baralho, e equipamentos de cartas de ação.
3. Definir alvo, janela de resposta e efeitos nos dados da carta.
4. Não pagar custos durante a preparação.
5. Reutilizar o mesmo fluxo de preparação e resolução.
6. Não limitar buffs.
7. Evitar regras de cartas específicas no código geral.
8. Manter os valores de balanceamento em dados, fora do código.
9. Separar as regras da interface. Jogador, IA e rede enviam os mesmos comandos ao motor de combate.
10. No online, o servidor valida as jogadas e sorteia as compras. Cada jogador só recebe o que pode ver.

### 14.1. IA

A IA simula sequências de até três jogadas em cópias do combate e escolhe a de melhor resultado. Ela não vê a mão do adversário nem a ordem dos baralhos, e usa os mesmos comandos do jogador.

Quando seu personagem ataca de longe, ela evita ser engajada: mantém distância do avanço inimigo, guarda movimento enquanto o inimigo ainda pode andar e foge quando ele encosta.

## 15. Valores de balanceamento

Valores provisórios, para ajustar conforme os testes. Ficam em um único arquivo de dados.

| Valor | Inicial |
|---|---:|
| Número impresso nas cartas de vigor | 2 |
| Vigor passivo por turno | 1 |
| Dano mínimo | 1 |
| Perda de movimento por lentidão | 2 |
| Vigor mínimo no baralho | 40% |
| Cartas na mão após a compra | 5 |
| Pontos de vida | 30 |
| Movimento base | 3 |
| Nível base inicial | 3 |
| Personagens por time | 1 a 3 |
| Monstros por grupo | 1 a 4 |

## 16. Monstros

São controlados sempre pela IA e seguem as mesmas regras dos personagens: baralho próprio, mão, prioridade, engajamento e respostas. As diferenças:

- **Miasma (M):** uma energia só paga todas as cartas e ataques deles. Vem das cartas Miasma (2M) e Miasma Denso (3M) e do ganho passivo de 1M por turno. Não é magia humana: a Contramágica não anula cartas de monstro. O nome fica em `ENERGIA`, em `dados/monstros_db.gd`.
- **Ficha própria:** vida, movimento e tamanho da mão variam por monstro. Quem anda em grupo tem mão menor, para o grupo não agir várias vezes mais que o herói.
- **Agilidade:** soma na disputa de quem começa o turno, no lugar da Destreza.
- **Armas naturais e traços:** a arma faz parte do corpo, e os traços estão sempre ativos.
- As cartas de monstro não entram em baralho de jogador.

| Monstro | Vida | Mover | Mão | Agilidade | Arma | Traços |
|---|---:|---:|---:|---:|---|---|
| Lobo | 7 | 4 | 3 | 1 | Presas: 3 de dano, alcance 1, 2M | Matilha |
| Lobo Alfa | 13 | 4 | 3 | 2 | Presas do Alfa: 4 de dano, alcance 1, 2M | Matilha, Líder |
| Alfa Ancião (chefe) | 30 | 4 | 3 | 2 | Presas do Alfa: 4 de dano, alcance 1, 2M | Matilha, Uivo Ancestral |
| Goblin Lanceiro | 12 | 3 | 3 | 1 | Lança Torta: 3 de dano, alcance 2, 2M | Covarde |
| Goblin Arqueiro | 10 | 3 | 3 | 1 | Arco de Tendão: 3 de dano, alcance 4, 2M | Covarde |
| Goblin Xamã | 10 | 3 | 3 | 1 | Cajado de Osso: 2 de dano mágico, alcance 4, 2M | Covarde |
| Goblin Campeão | 17 | 3 | 3 | 1 | Cutelo de Guerra: 4 de dano, alcance 1, 3M | Vingança |
| Esqueleto | 13 | 3 | 3 | 0 | Lâmina Óssea: 4 de dano, alcance 1, 3M | Só Ossos, Remontar |
| Necromante | 14 | 3 | 3 | 0 | Cajado de Osso: 2 de dano mágico, alcance 4, 2M | Só Ossos |
| Ogro | 37 | 3 | 4 | 0 | Clava de Tronco: 8 de dano, alcance 1, com diagonais, 5M | Brutamontes |
| Dragão Jovem | 44 | 3 | 4 | 2 | Garras de Dragão: 5 de dano, alcance 1, com diagonais, 4M | Fúria |

| Traço | Efeito |
|---|---|
| Matilha | Seus ataques com arma causam +2 de dano se outro aliado estiver ao lado do alvo. |
| Covarde | Depois de acertar um ataque com arma, recua 1 casa sem gastar movimento. |
| Só Ossos | Reduz 2 do dano físico. |
| Remontar | Na primeira vez que cair no combate, volta com 5 de vida. |
| Brutamontes | Seus ataques com arma empurram o alvo 1 casa. |
| Fúria | Com metade da vida ou menos, causa +2 de dano e pode atacar com a arma uma vez a mais por turno. |
| Líder | Enquanto estiver de pé, os ataques com arma dos outros aliados causam +1 de dano. |
| Uivo Ancestral | Chefe. Uma vez por combate, invoca 3 lobos. |
| Vingança | Cada vez que um aliado cai, causa +1 de dano até o fim do combate. |

**Versões:** qualquer monstro pode vir em uma delas, que se soma aos traços dele.

| Versão | Efeito | Como reconhecer |
|---|---|---|
| De Elite | Metade a mais de vida, e +1 de dano em todos os ataques | Maior, com coleira de ouro e olhos vermelhos |
| Corrompido | Ganha 1M a mais por turno. Ao cair, explode: todos nas casas vizinhas perdem 3 de vida, inclusive aliados dele | Arroxeado, com cristais de Miasma |

Uma explosão pode derrubar outro corrompido, que explode também. Se ela levar os últimos dos dois lados, é empate.

**Na tela:** ao mirar, cada alvo mostra o dano previsto, se ninguém reagir. Os ícones sobre o boneco mostram bônus e condições do turno, e o cursor sobre ele explica cada um. O painel e o campo destacam o mesmo personagem.

**Invocação:** os monstros invocados ocupam as casas livres mais próximas de quem os chamou e entram no time dele. Chegam sem cartas nem energia: podem se mover no mesmo turno e compram a mão no turno seguinte. Para vencer, é preciso derrubá-los também. Na campanha, não deixam espólio.

**Cartas de uso único:** o Uivo Ancestral já começa na mão, não ocupa o lugar de outra carta e sai do jogo depois de usado.

No menu, o jogador monta o grupo com 1 a 4 monstros, iguais ou misturados, ou usa um encontro pronto, e escolhe a versão do grupo: comum, elite ou corrompido.

**Encontros prontos** (o nível é o recomendado para um herói sozinho):

| Nível | Encontro | Monstros |
|---|---|---|
| 1 | Matilha Faminta | 3 Lobos |
| 2 | Emboscada Goblin | 2 Goblins Lanceiros e 1 Arqueiro |
| 3 | Cripta Aberta | 2 Esqueletos |
| 4 | Ponte do Ogro | 1 Ogro |
| 5 | Covil do Dragão | 1 Dragão Jovem |
