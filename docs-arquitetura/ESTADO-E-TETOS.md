# Estado medido e tetos

Contagens medidas no código real. Atualizar a cada verificação da
semana e a cada frente que mexer nesses números, com data e como foi
medido. Número novo entra do lado do antigo quando a mudança importa,
para dar para ver a evolução. Teto só cai, nunca sobe sem ordem de
Mason registrada no `AGENTS.md`.

## Medição de 2026-12-25, cerca de 9h, horário de São Paulo

Verificação diária rápida, só leitura, no clone
`estudos-juridicos-flutter` com frentes paralelas em andamento
(768 arquivos alterados sem commit). Contagem pelo mesmo método
da trava `test/arquitetura_leve_test.dart`, que foi apertada em
2026-12-24 depois da medição anterior.

| O que | Medido | Teto da trava | Situação |
|---|---|---|---|
| Arquivos Dart no `lib` | 263 | Sem teto | Subiu 1 desde 2026-12-24 |
| Tamanho do `lib` | 10.729.638 bytes, 263.732 linhas | Só cai por arquivo | Subiu 127.790 bytes e 3.458 linhas |
| Maior arquivo | `conta_planos.dart`, 4.896 linhas | 4.900 | Ok, folga de 4 linhas |
| Bibliotecas deferred | 76 | Mínimo 76 | Ok, igual |
| Assets declarados | 1.091 arquivos, 49.757.380 bytes | 50.000.000 bytes, regra 611 | Ok, folga de 242.620 bytes, subiu 48.000 bytes desde a medição anotada na trava |
| `AnimationController(` | 57 | 57 | Ok, no teto |
| `Opacity(` sem `AnimatedOpacity(` | 54 | 54 | Ok, no teto |
| `BackdropFilter` | 0 | 0 | Ok |
| `ClipRRect` | 93 | 93 | Ok, no teto |
| `IntrinsicHeight` | 14 | 15 | Ok |
| `MediaQuery.of(` | 6 | 6 | Ok, no teto |
| `shrinkWrap: true` | 42 | 42 | Ok, no teto |
| `Timer.periodic` | 17 | 18 | Ok, folga de 1, regra 623 sobre a base verde |
| `.select()` sem coluna | 22 | 22 | Ok, no teto, subiu de 20 |
| `setState` | 1.560 | Sem teto | Subiu de 1.538 |

`Timer.periodic` voltou ao teto em 2026-12-25, regra 623:
reenvio do login, reenvio do Horus e contagem do próximo
desafio dividem o RelogioCompartilhadoEstudos, 17 de 18 sobre a base verde.
Assets, deferred, animações e consultas estão dentro dos tetos,
vários exatamente no limite, sem folga para código novo nesses
itens. Sem build disparada, sem ordem de Mason.

## Medição de 2026-12-24, cerca de 9h, horário de São Paulo

Verificação diária rápida, só leitura, no clone
`estudos-juridicos-flutter` com frentes paralelas em andamento
(745 arquivos alterados sem commit). Contagem pelo mesmo método
da trava `test/arquitetura_leve_test.dart`.

| O que | Medido | Teto da trava | Situação |
|---|---|---|---|
| Arquivos Dart no `lib` | 262 | Sem teto | Subiu de 184 |
| Tamanho do `lib` | 10.601.848 bytes, 260.274 linhas | Só cai por arquivo | Subiu |
| Maior arquivo | `conta_planos.dart`, 4.856 linhas | 12.529 | Ok, `main.dart` caiu para 3.711 |
| Bibliotecas deferred | 76 | Mínimo 74 | Ok, só cresce |
| Assets declarados | 952 arquivos, 35.860.782 bytes | 42.000.000 bytes | Ok, subiu de 24.805.248 |
| `AnimationController` | 115 | 104 | Acima em 11 |
| `Opacity(` | 67 | 58 | Acima em 9 |
| `BackdropFilter` | 0 | 0 | Ok |
| `ClipRRect` | 95 | 94 | Acima em 1 |
| `IntrinsicHeight` | 15 | 15 | Ok |
| `MediaQuery.of(` | 12 | 10 | Acima em 2 |
| `shrinkWrap: true` | 45 | 44 | Acima em 1 |
| `Timer.periodic` | 21 | 18 | Acima em 3 |
| `.select()` sem coluna | 20 | 23 | Ok, caiu |
| `setState` | 1.538 | Sem teto | Subiu de 1.421 |

Piorou em 6 tetos da trava. Correção não foi feita nesta
verificação porque mexer em animação, opacidade e timer muda
visual ou comportamento e há frentes paralelas nos mesmos
arquivos. Precisa de leva de enxugamento própria, com prova
visual, antes da próxima build para a trava voltar a passar.
Sem build disparada, sem ordem de Mason.

## Medição de 2026-12-23, cerca de 11h32, horário de São Paulo

Medido no clone `estudos-juridicos-flutter`, contando arquivos e
ocorrências no `lib` e somando os assets declarados no
`pubspec.yaml`.

| O que | Medido | Teto ou direção |
|---|---|---|
| Arquivos Dart no `lib` | 184 | Sem teto, arquivo pequeno |
| Tamanho do `lib` | 8.879.895 bytes de fonte | Só cai por arquivo |
| Maior arquivo, `main.dart` | 12.488 linhas | Só cai, separar por função |
| Bibliotecas deferred | 25 | Só cresce |
| Arquivos entrando na abertura | 138 de 184, auditoria de 2026-12-23 | Só cai, levas deferred |
| Assets declarados | 311 arquivos, 24.805.248 bytes | Teto 42.000.000 bytes |
| `AnimationController` | 104 | Só cai |
| `Opacity` | 65 | Só cai |
| `BackdropFilter` | 3 | Só cai |
| `shrinkWrap: true` | 47 | Só cai |
| `Timer.periodic` | 17 | Só cai |
| `setState` | 1.421 | Estado pequeno e perto |

Observação honesta: depois das capas no R2 os assets declarados
foram relatados em 19.134.355 bytes em 238 arquivos, e nesta medição
estão em 24.805.248 bytes em 311 arquivos. Alguma frente paralela
declarou asset novo depois. Conferir na próxima verificação da
semana o que entrou e se pode ir para o R2, sem declarar resolvido
antes de medir de novo.

## Histórico curto

1. 2026-12-23, regra 424: `lib` com 179 arquivos e 223.666 linhas,
   `main.dart` com 12.529 linhas, 18 deferred, assets declarados
   907 arquivos e 41.897.897 bytes, perto do teto de 42 MB.
2. 2026-12-23, regra 425: deferred de 18 para 25, capas de livros e
   leis no R2, 596 objetos e 11.375.842 bytes conferidos, assets
   declarados relatados em 19.134.355 bytes em 238 arquivos.
3. 2026-12-23, esta medição: 184 arquivos, 25 deferred, assets
   311 arquivos e 24.805.248 bytes, divergência para conferir.

## Tetos fixos

| O que | Teto |
|---|---|
| Abertura web gzip | 6,80 MB |
| Assets declarados | 50.000.000 bytes crus desde a regra 611, textos das 138 leis dentro da build por ordem de Mason em 2026-12-24 |
| Site total | 85 MB |
| Consulta `select()` sem coluna | 22 e só cai, código novo zero |
| Deferred | 76 e só cresce |

A trava automática é `test/arquitetura_leve_test.dart`. Ela guarda
os tetos da regra 424 e roda na build. Quando uma leva deferred ou
de enxugamento fechar, apertar a trava para o número novo no mesmo
trabalho, para o estado não voltar atrás.

## Fila de enxugamento conhecida

1. Deferred em levas até só o essencial ficar na abertura, segunda
   leva aprovada por Mason em 2026-12-23 e seguintes até fechar os
   184 arquivos no que pode sair.
2. Separar o `main.dart` por função e camada.
3. Zerar as consultas `select()` sem coluna.
4. Reduzir as listas encolhidas com `shrinkWrap`.
5. Conteúdo embutido em código para banco ou R2.
6. Pacotes de uso único carregando junto da tela que usa.

## Como medir de novo

1. Contar arquivos Dart no `lib` e somar os bytes.
2. Contar linhas do maior arquivo.
3. Contar imports deferred em `lib/rotas_deferred.dart` e conferir
   que nenhum arquivo da abertura importa tela deferred direto.
4. Somar os assets declarados no `pubspec.yaml`, arquivos e bytes.
5. Contar ocorrências de `AnimationController`, `Opacity`,
   `BackdropFilter`, `shrinkWrap: true`, `Timer.periodic`,
   `setState` e `select()` sem coluna no `lib`.
6. Escrever a medição nova aqui com data, horário e divergência
   explicada, erro, causa e ajuste quando houver.
