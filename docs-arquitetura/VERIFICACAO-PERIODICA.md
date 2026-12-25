# Verificação periódica, roteiro e horários sugeridos

Ordem de Mason em 2026-12-23: verificar em certos horários se está
tudo ok. Este documento é o roteiro. Nenhum agendamento automático
foi criado ainda, os horários abaixo são proposta para Mason aprovar.
Só vira cron ou vigia com ordem expressa dele, nomeando o horário.

## Proposta de horários

| Quando | Verificação | Duração |
|---|---|---|
| Todo dia às 9h | Verificação rápida do dia | Cerca de 10 minutos |
| Toda segunda às 9h | Verificação da semana, contagens e tetos | Cerca de 30 minutos |
| Todo dia 1 do mês às 9h | Verificação do mês, peso, pacotes e fila de enxugamento | Cerca de 1 hora |
| Antes de cada build | Checklist de build, item por item | Junto da build |
| Depois de cada build verde | Peso medido da build contra os tetos | Junto da entrega |

Horário em America/Sao_Paulo. Se Mason preferir outro horário,
trocar aqui e no agendamento aprovado, no mesmo trabalho.

## Verificação rápida do dia, cerca de 10 minutos

1. Site publicado abre e `version.json` mostra a versão esperada?
2. Build mais recente verde nos dois lados, Android e Pages?
   Com Android vermelho, nenhum Pages novo dispara.
3. Alguma frente declarou pronto sem prova no destino real?
4. Preview do PC abre e o disco tem espaço livre conferido?
   Pasta `flutter_tools` antiga do Temp limpa, mantendo só a da
   execução atual.
5. Algum prazo vencendo em 7 dias, conta, saldo, certificado,
   domínio ou cota?
6. Resultado: silêncio se estiver tudo ok, aviso curto com número
   e decisão se algo saiu do lugar.

## Verificação da semana, toda segunda

1. Contagens do código contra `ESTADO-E-TETOS.md`: arquivos no
   `lib`, deferred, linhas do maior arquivo, assets declarados em
   bytes e arquivos, animações, opacidade, blur, lista encolhida,
   consulta sem coluna e timer. Número que subiu sem ordem de Mason
   vira correção na mesma semana.
2. Nenhuma tela deferred importada direto por arquivo da abertura?
3. Mídia nova da semana no R2 conferida de volta, objetos e bytes?
4. Trava `test/arquitetura_leve_test.dart` passando na última build?
5. Fila de enxugamento andando: deferred em levas, separar
   `main.dart`, zerar consulta sem coluna, reduzir lista encolhida.
6. Atualizar `ESTADO-E-TETOS.md` com as contagens novas e a data.

## Verificação do mês, todo dia 1

1. Peso real da última build verde: abertura web gzip contra
   6,80 MB, assets contra 42 MB, site total contra 85 MB, APK e
   AAB em bytes. Medido, nunca estimado como se fosse medido.
2. Pacotes: algum desatualizado, abandonado ou de uso único pesando
   na abertura? Alternativa leve existe?
3. Flutter e Dart: saiu versão nova? Troca de pin só com teste e
   decisão de Mason.
4. Banco: consulta lenta, índice faltando, tabela crescendo sem
   paginação no aplicativo?
5. R2: objetos órfãos, mídia duplicada, custo e saldo da conta?
6. Backup: último backup conferido e restauração provada quando?
7. Revisar esta documentação: regra nova entrou, teto mudou,
   exemplo novo de certo ou errado para registrar?

## Antes de cada build

Build só com ordem expressa de Mason. Antes de disparar:

1. Checklist de `CRIAR-FUNCAO-NOVA.md` declarado em cada frente que
   entra na build, com número.
2. Título da build Android lista funções e correções que entram.
3. Escopo congela ao disparar: ajuste depois fica local para a
   próxima, na build em andamento só correção dos erros dela,
   numerada por erro.
4. Com Android vermelho, Pages novo só depois do Android verde.

## Depois de cada build verde

1. Peso medido e comparado com os tetos, número no relatório.
2. Site publicado conferido no endereço real e `version.json` lido.
3. APK entregue no WhatsApp de Mason com link direto e anexo de
   reserva, entrega conferida, nunca só enviado.
4. Arquivos locais novos sobem ao GitHub com `[skip ci]`, sem
   disparar build nova.
5. Planilha de controle do Drive atualizada, verde só com prova no
   destino real.
6. O que falta Mason provar no Galaxy, lista numerada e passo a
   passo do que abrir e conferir.

## Como registrar cada verificação

1. Data, horário e qual verificação foi feita.
2. Números medidos, nunca número de memória.
3. O que estava errado, causa e ajuste, mesmo quando Mason não viu.
4. O que ficou faltando, lista numerada, e de quem é a parte,
   Mason ou só Muse.
5. Atualizar `ESTADO-E-TETOS.md` quando a contagem mudar.
