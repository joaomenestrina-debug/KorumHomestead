# Eventos aleatórios (S2, alpha2): especificação para aprovação (T2.1)

*17/11/2026, por Claude. Ideia e regras do dono: eventos de vez em quando (pedido urgente, caravana de troca, mercador
que paga mais, peixe diferente na Lagoa, mineral raro na Mina), avisados no ícone como alerta; quem não atende perde a
oportunidade e o XP do evento, e nada além disso.*

## 1. Quando acontecem

- **Só com o jogo aberto.** Um evento aparece a cada **20 a 45 minutos** de jogo (sorteado; eram 45 a 120 até 30/11, ver §9). Com o jogo fechado não
  surge nenhum: assim ninguém volta e encontra uma fila de eventos perdidos.
- **No máximo 2 ao mesmo tempo.** Com 2 abertos, o próximo espera.
- **O prazo corre pelo relógio**, também com o jogo fechado: quem sai com um evento aberto pode perdê-lo.
- **Ao expirar:** o evento vai embora com a recompensa e o XP dele. Nada do que o jogador já tem é tirado.
- O sorteio usa `KH.Rand` (os testes repetem sempre o mesmo resultado).

## 2. Os tipos

Os valores abaixo são relativos à economia aprovada (`docs/economia.md`): "encomenda normal" = o que uma encomenda de
ervas paga no nível do jogador. Nenhum evento dá mais moedas por hora do que ~20% do que a Horta rende na mesma hora.

| Tipo | O que é | Prazo | Recompensa |
|---|---|---|---|
| **Pedido urgente** | Um NPC pede uma erva ou um item da Oficina do nível do jogador, em quantidade 1,5× uma encomenda normal | 45 min | 2× as moedas de uma encomenda normal desse tamanho e **3× o XP** |
| **Mercador generoso** | Compra **uma** erva ou item específico pelo **dobro** do preço, até 20 unidades | 2 h | as moedas da venda (o dobro do normal) e XP de entrega |
| **Caravana de troca** | Oferece 3 trocas: dê X de uma coisa, receba Y de outra (ervas, minério, peixe, itens da Oficina) | 3 h | o que recebe vale até 30% mais que o que dá; **nunca moedas** |
| **Peixe raro na Lagoa** | Um peixe diferente para recolher (item do jogo: ex. Lagosta-garra-negra, Enguia-pedra-escamosa) | 4 h | o peixe vai para o Celeiro (vale ~12 min de Horta na venda) + XP |
| **Veio raro na Mina** | Um minério raro para recolher (item do jogo: ex. Minério de Prata-real, Minério de Ferro Negro, Cristal Arcano) | 4 h | o minério vai para o Celeiro (vale ~12 min de Horta na venda) + XP |

**Pesos do sorteio:** pedido urgente 30%, mercador 25%, caravana 20%, peixe raro 12,5%, veio raro 12,5%. Peixe raro só
com Lagoa; veio raro só com Mina; pedido de item só com Oficina.

Os peixes e minérios raros também entram no Herbário quando ele chegar (F4).

## 3. Onde aparecem

- **Alerta no ícone** (o que já existe): "Um mercador quer Folha-pálida · 1h 20m", com o tempo que falta. Clique abre o
  evento.
- **Na vila:** um **carrinho** aparece no mapa enquanto há evento aberto (arte nova, Codex); clicar abre a tela
  **Visitantes**.
- **Tela Visitantes:** um cartão por evento aberto, com o retrato de quem veio, o pedido, o prazo, a recompensa e o
  botão de agir (Entregar, Vender, Trocar, Recolher).
- **"Enquanto você esteve fora":** mostra os eventos que **expiraram** enquanto a janela estava fechada ("O mercador foi
  embora") e os que ainda estão abertos.
- **Novidades:** linhas da alpha2 sobre os eventos.

## 4. Arte (Codex, você aprova)

- Um carrinho de visitante para o mapa da vila (mesmo estilo e tamanho das construções).
- Três retratos: mercador, caravaneiro, mensageiro do pedido urgente (mesmo estilo dos seguidores).
- Os itens (peixes e minérios raros, ervas, poções) usam os ícones do jogo, como sempre.

## 5. Dados salvos

`db.events = {open = {...}, nextAt = hora do próximo, seen = contagem por tipo}`, preenchido pelos padrões (não precisa
de migração).

## 6. O que vai ser testado

- Com o relógio adiantado: aparece só com o jogo aberto, no máximo 2, expira no prazo e some sem tirar nada.
- Cada tipo: a ação funciona e paga o que diz; a caravana nunca cria moedas; o mercador respeita o limite de 20.
- Economia: o ganho médio dos eventos por hora fica abaixo de 20% da Horta, em todos os níveis.
- Telas: `conferir_textos.py` limpo em português e em inglês.

## 7. Ajuste na implementação (17/11)

O teste de economia mostrou que, no nível 50, os achados valendo ~30 min de Horta levavam os eventos a 24% da Horta.
Os achados passaram a valer ~12 min de Horta; pedido urgente (2×) e mercador (até 20) ficaram como aprovados. Resultado:
abaixo de 20% em todos os níveis (teste `tests/test_events.py`).

## 8. Conferência de economia (T2.10, 18/11)

A medição nova joga as respostas de verdade (`Deliver`, `Sell`, `Trade`, `Collect`) em cada nível, com a vila que o
jogador pode ter ali (cada construção no nível mais alto que o portão abre, e os canteiros que isso dá). Conta o que os
eventos pagam **além** de vender as mesmas coisas no Mercado, e à parte o valor que as caravanas acrescentam (em bens).

Antes do ajuste, o pedido urgente e o mercador passavam do limite nos níveis altos: as quantidades eram fixas (até 20
unidades; 1,5× uma encomenda) e uma erva tardia ou um item da Oficina vale horas de um canteiro. No nível 60 os eventos
davam **42%** da Horta em moedas.

**Ajuste:** cada pedido urgente ou mercador acrescenta no máximo **20 minutos do que a Horta rende agora**
(`B.EVENTS.capMinutes`); passando disso, pede ou compra menos unidades (no mínimo 1). O preço continua o dobro.

| Nível | Canteiros | Moedas | Moedas + caravana | XP (% de um nível por hora) |
|---|---|---|---|---|
| 1 | 2 | 15% | 16% | 72% |
| 5 | 3 | 11% | 12% | 16% |
| 10 | 3 | 11% | 12% | 7% |
| 20 | 5 | 10% | 11% | 6% |
| 30 | 6 | 9% | 11% | 4% |
| 42 | 7 | 11% | 12% | 5% |
| 50 | 7 | 12% | 13% | 5% |
| 60 | 8 | 12% | 14% | 6% |

(moedas em % do que a Horta rende por hora; 2000 eventos sorteados por nível.) O XP não tinha limite na especificação;
fica registrado. O nível 1 é alto porque um nível ali custa pouco XP e o primeiro evento só chega depois de 45 min de
jogo, quando o jogador já passou dele. Testes: `tests/test_events.py` (`Economy`).

## 9. Mais visitantes (30/11, pedido do dono: "não recebo quase nada de eventos")

- **A espera não recomeça.** Até aqui, cada login e cada `/reload` sorteava uma espera inteira de novo, então quem recarrega
  a interface ou joga sessões curtas quase não via visitante. Agora o tempo fora do jogo continua sem contar, mas o tempo
  já jogado conta: a espera segue de onde parou (`Events:OnLogin`, `events.last`).
- **Com 2 abertos, o próximo espera a vaga** em vez de perder a vez: chega assim que um é atendido ou vai embora.
- **20 a 45 min** entre eventos (média ~32 min, eram ~82): cerca de 2,5× mais visitantes. Para o total continuar abaixo
  de 20% da Horta, cada um paga menos: teto do pedido urgente e do mercador de 20 para **5 min** de Horta (`capMinutes`),
  peixe e minério raros com peso 5 (eram 12,5) e a caravana dando 1,05–1,15× (era 1,1–1,3×).

| Vila | Moedas | Moedas + valor |
|---|---|---|
| 1 | 16% | 17% |
| 10 | 13% | 14% |
| 30 | 12% | 14% |
| 50 | 13% | 14% |
| 60 | 16% | 19% |

(em % do que a Horta rende por hora; 2000 eventos sorteados por nível.)

**Revisão de 12/12.** Com a Oficina pagando mais, uma única unidade de um item já passava do limite. Agora o acréscimo de
**cada unidade** também para em 20 minutos de Horta (o preço é *até* o dobro), a caravana inverte a troca quando o item vale
mais que todas as ervas pedidas, e o sorteio pede um item em 1 de cada 4 vezes (era 1 de cada 2). Medido com 3.000 visitas
por nível: de 11% a 17% da Horta em moedas, e de 14% a 19% contando o que as caravanas acrescentam.
