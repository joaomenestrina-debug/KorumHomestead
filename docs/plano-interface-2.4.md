# Plano da 2.4: a interface nova, estilo app

*Aprovado pelo dono em 14/12/2026, com as cinco recomendações da §2. Escrito por Korum. Base: os cinco modelos de [`propostas/interface-app`](propostas/interface-app/README.md),
que o dono aprovou em 14/12. Começa depois da Release 2.3.0 (proposta para 10/01).*

## 1. O que muda

Hoje a janela tem 720 × 600, com uma linha de abas no alto e o mapa como tela inicial. Cada construção abre a sua tela, e
quem quer saber o que está pronto precisa olhar construção por construção.

A 2.4 junta os cinco modelos numa interface só:

| Peça | Vem do modelo | O que faz |
|---|---|---|
| **Menu lateral** | 5 | No lugar das abas, as construções agrupadas por assunto (Vila; Produção: Horta, Mina, Lagoa, Oficina; Comércio: Mercado, Celeiro; Aventura: Masmorras, Livro), cada uma com o número do que espera |
| **Barra "Agora"** | 5 | Embaixo de todas as telas, o que está correndo: Horta, grupos fora, fila da Oficina, obra. Um clique leva à tela de cada um |
| **Tela "Hoje"** | 1 | A nova tela inicial: o que ficou pronto, as encomendas que podem ser entregues, os grupos, o visitante e a fala de um personagem. Um botão **Coletar tudo** |
| **Mapa com avisos** | 2 | O mapa continua no menu ("Vila"), com um aviso curto sobre cada construção ("8 prontos", "Mina cheia"). A construção clicada abre numa gaveta, sem sair do mapa |
| **Estalagem em cartas** | 4 | Os seguidores em cartas (retrato, raridade, nível, onde está), os que faltam encontrar em cinza, e a ficha sempre aberta ao lado |
| **Janela compacta** | 3 | Uma opção nos Ajustes: janela estreita, com cinco abas embaixo, para deixar no canto da tela |

O jogo não muda: as regras, os números e os saves continuam os mesmos. Só a forma de ver e de chegar a cada coisa.

## 2. Decisões do dono (todas aprovadas em 14/12, como recomendado)

| # | Pergunta | Decisão |
|---|---|---|
| 1 | **Tamanho da janela:** 960 × 640 com zoom de 100% (o zoom de 60% a 150% continua) | Sim. Numa tela de 1080p ela ocupa metade da largura; quem achar grande diminui o zoom ou usa a compacta |
| 2 | **O que o "Coletar tudo" faz:** colher a Horta e receber os grupos que voltaram (como já faz o "Enquanto você esteve fora") | Só isso. Entregar encomendas e vender ficam com um botão cada, para ninguém gastar sem querer o que guardava |
| 3 | **Tela inicial:** "Hoje" ou o mapa | "Hoje", com uma opção nos Ajustes para abrir no mapa |
| 4 | **A interface antiga** continua como opção? | Não. Manter as duas dobraria o trabalho de cada novidade. A compacta cobre quem quer uma janela pequena |
| 5 | **A janela compacta** entra na 2.4.0 ou depois? | Na 2.4.0, por último; se atrasar, vira 2.4.1 sem segurar o resto |

## 3. Etapas

Cada etapa termina jogável, com testes e o verificador de textos em 0, e sai numa alpha de domingo.

| Etapa | Conteúdo | Pacote | Data proposta |
|---|---|---|---|
| **I1. Base** ✅ 14/12 no ramo `claude/interface` | Peças novas no `Kit.lua` (menu lateral, cartão, etiqueta, anel de progresso, gaveta, barra "Agora"); janela de 960 × 640; o menu lateral no lugar das abas, com as telas de hoje dentro dele, sem mudar o que cada uma mostra | `v2.4.0-alpha1` | dom 17/01 |
| **I2. "Hoje" e "Agora"** ✅ 15/12 no ramo `claude/interface` | A tela inicial nova; o "Coletar tudo"; a barra "Agora" em todas as telas; o "Enquanto você esteve fora" passa a ser o alto da tela "Hoje" | `v2.4.0-alpha2` | dom 24/01 |
| **I3. Mapa com gaveta** ✅ 15/12 no ramo `claude/interface` | Avisos sobre as construções; Horta, Mina, Lagoa e Celeiro abrem na gaveta; o resto abre a tela inteira, como hoje | `v2.4.0-alpha3` | dom 31/01 |
| **I4. Estalagem em cartas** ✅ 15/12 no ramo `claude/interface` | Cartas dos seguidores com filtros (em casa, fora, trabalhando, com missão) e a ficha ao lado; masmorras em linhas com a chance em barra (modelo 5) | `v2.4.0-alpha4` | dom 07/02 |
| **I5. Janela compacta e acabamento** ✅ 15/12 no ramo `claude/interface` | A compacta nos Ajustes; Guia, ajuda (?) e Novidades revistos para a interface nova; medição com o robô | `v2.4.0-alpha5` | dom 14/02 |
| **I6. Menos cliques** ✅ 23/12 no ramo `claude/interface` | Depois de jogar a alpha1, o dono pediu menos cliques: sem gaveta e sem a barra "Agora", janela abrindo no mapa, colher e plantar no mesmo botão, ficha do seguidor com um clique | `v2.4.0-alpha2` | dom 27/12 |
| **Release** | Só correções do teste | **2.4.0** | dom 21/02 |

## 4. Quem faz o quê

| Quem | O quê |
|---|---|
| **Claude** | Todo o código, os testes, as cenas do verificador de textos e as Novidades de cada etapa |
| **Codex** | **A12:** 12 ícones pequenos para o menu lateral e a barra "Agora" (no estilo do addon, legíveis em 28 px), até 10/01. Revisão dos textos novos antes de cada alpha |
| **Dono** | As decisões da §2, antes de 10/01; testar cada alpha |

## 5. Riscos

| Risco | O que fazer |
|---|---|
| O WoW não tem desfoque nem as sombras dos modelos | Os modelos são a direção, não o desenho exato: painéis lisos e cantos arredondados com as texturas que o `Kit.lua` já usa |
| Quase todos os testes de tela usam os nomes dos botões de hoje | Reescrever os testes junto com cada etapa, e nunca deixar uma etapa com a tela velha e a nova misturadas |
| Textos em inglês mais longos no menu lateral e nas cartas | O verificador de textos ganha as cenas novas em I1, antes do conteúdo |
| Uma janela maior em telas pequenas | Zoom e a janela compacta; a posição salva é ajustada para caber na tela |
| As festas atrasam a Release 2.3.0 | O plano anda junto: cada data da §3 anda uma semana |

## 6. Saves

Nada se perde. A interface nova só acrescenta preferências (tela inicial, janela compacta) e lê os saves como estão.
