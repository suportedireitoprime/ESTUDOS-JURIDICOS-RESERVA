# Checklist Flutter oficial, Estudos Jurídicos, 2026-12-23

Fontes oficiais pedidas por Wesley:
1. Performance best practices, https://docs.flutter.dev/perf/best-practices
2. Measuring your app's size, https://docs.flutter.dev/perf/app-size
3. Debug performance for web apps, https://docs.flutter.dev/perf/web-performance

Ressalva honesta: a leitura direta das páginas falhou na ferramenta nesta rodada. Os tópicos foram montados dos trechos oficiais retornados pela busca, com os links acima para conferir. Não inventar citação literal.

Total: 36 tópicos. Best practices 14, app size 11, web performance 11. 14 + 11 + 11 = 36.

Fases:
- Fase 1, medir e travar: tópicos 15, 16, 26, 27, 36.
- Fase 2, tela fluida: tópicos 1 a 14.
- Fase 3, tamanho da build: tópicos 17 a 25.
- Fase 4, web rápida: tópicos 28 a 35.
- Fase 5, prova no aparelho e no site: repetir 26 a 36 depois de cada correção, PageSpeed e Galaxy.

Estados usados: Conforme, Parcial, Não conforme, Não se aplica, A provar.
Provas medidas no clone em 2026-12-23: lib 223 arquivos Dart, deferred as 74, ListView.builder 24, GridView.builder 16, shrinkWrap true 45, IntrinsicHeight/Width 15, Opacity( 65 contando AnimatedOpacity, ClipRRect 125, cacheWidth 99, precacheImage 7, RepaintBoundary 66, shouldRepaint 40, compute/Isolate.run 5, StringBuffer 26, saveLayer 2, const 18320, setState 1437, dispose 159, assets declarados 68 caminhos, 311 arquivos, 24805248 bytes, teto 42000000, fontes 10 arquivos somando cerca de 513 KB, maior Cormorant Garamond recortada 2888 bytes.
Workflows: web build wasm release optimization-level 4 tree-shake-icons enable-wasm-deferred-loading no-web-resources-cdn, confere canvaskit.wasm e módulos deferred. Android apk release split-per-abi target android-arm64 e appbundle release. Gradle minify e shrinkResources ligados. Sem analyze-size, sem obfuscate, sem split-debug-info nos workflows.
Web: index preload splash-bg e splash-logo fetchpriority high, preconnect api-estudos, R2 e accounts.google, bootstrap wasmAllowList blink webkit gecko, headers cache no-cache index bootstrap main.dart, assets 1 dia, canvaskit 7 dias. PageSpeed 2026-12-23 celular desempenho 62 LCP 9,2 s logo splash peso 7642 KiB com wasm listados 2 vezes, computador 85. Frente PageSpeed separada investigando download dobrado, termos e preços.
Build 173: APK 75557111 bytes, AAB 166661096 bytes, site 1.51.0.

Correção segura fase inicial aplicada nesta rodada, sem build: os 4 comentários que citavam o widget de desfoque de fundo faziam a trava contar 4 contra teto 3, sendo 0 uso real. Comentários reescritos sem o nome do widget nos dois clones, contagem real 0, teto da trava apertado para 0. Deferred mínimo apertado de 73 para 74 e shrinkWrap de 47 para 45, medidos. Um comentário citando o controlador de animação também reescrito, contagem volta a 104 do teto. Arquivos: lib/busca_geral_inicio.dart, lib/tela_catalogo_completo.dart, lib/tela_lei_aberta.dart, lib/detalhes_design_estudos.dart, lib/design_vacatio.dart, test/arquitetura_leve_test.dart, clone e cópia de envio. PC e GitHub ficam para a reconciliação geral, sem build sem ordem.

## Best practices, 14 tópicos
1. build() barato, sem trabalho repetido pesado. Parcial. Prova: main separado e deferred, mas setState 1437 e arquivos grandes ainda existem. Correção fase 2: auditar build das telas quentes Início, listas e player.
2. setState localizado e widget pequeno em vez de função. Parcial. Prova: componentes únicos existem, setState 1437. Correção: localizar estado nas telas quentes.
3. const onde dá. Conforme. Prova: 18320 ocorrências const. Correção: manter lint.
4. StringBuffer em montagem de texto em laço. Conforme. Prova: 26 usos. Correção: conferir laços novos.
5. saveLayer com cuidado, desfoque e máscara caros. Conforme depois da correção. Prova: saveLayer 2, desfoque de fundo 0 uso real, trava teto 0. Correção feita nesta rodada.
6. Listas e grades preguiçosas builder. Conforme. Prova: ListView.builder 24, GridView.builder 16, fila do player janela de 21. Correção: manter.
7. Evitar shrinkWrap em lista longa. Parcial. Prova: 45 ocorrências, teto apertado para 45. Correção fase 2: baixar onde a lista é longa de verdade.
8. Evitar intrinsic, IntrinsicHeight e IntrinsicWidth. Parcial. Prova: 15 ocorrências. Correção fase 2: trocar por tamanho fixo onde der.
9. Opacity com cuidado, preferir AnimatedOpacity ou cor com alfa. Parcial. Prova: Opacity( 65 contando AnimatedOpacity, vizinhos de carrossel ainda com transparência. Correção fase 2: medir no Galaxy antes de tirar visual aprovado.
10. Clipping barato e pré-recortar antes de animar. Parcial. Prova: ClipRRect 125. Correção fase 2: auditar recorte dentro de lista e animação.
11. Animação só visível e central, filho caro passado pronto. Conforme. Prova: maestro um carrossel por vez, só card central anima, fora do Início 0 animação, folha elástica 620 ms com reduzir movimento. Correção: manter.
12. Imagem no tamanho de exibição, cacheWidth e precache. Parcial. Prova: cacheWidth 99, precacheImage 7, capas R2 com cache. Correção: capas na build é frente separada pedida por Wesley.
13. RepaintBoundary e shouldRepaint. Conforme. Prova: RepaintBoundary 66, shouldRepaint 40. Correção: manter em cena animada.
14. Trabalho pesado fora da tela, isolate, e dispose. Parcial. Prova: compute/Isolate.run 5, dispose 159. Correção fase 2: JSON grande e catálogo para isolate onde travar, web não tem isolate de verdade, paginar.

## App size, 11 tópicos
15. Medir tamanho com analyze-size. Preparado, prova na próxima build ordenada. Etapa analyze-size no workflow Android guardando JSON como artefato por 90 dias, web com JSON de peso por arquivo. Detalhe na correção de 2026-12-23 no fim.
16. DevTools app size, treemap e diff entre builds. Preparado, prova na próxima build ordenada. JSON por build guardado, instrução de treemap e diff no workflow e no fim deste documento.
17. Release e tree-shake de ícones e código morto. Conforme. Prova: web tree-shake-icons, Android e web release. Correção: conferir Android também com a flag explícita se faltar.
18. App bundle e split por ABI. Conforme. Prova: APK split-per-abi arm64 e AAB Play. Correção: manter 1 APK arm64 e 1 AAB.
19. Assets enxutos, formato, dimensão e órfão fora. Parcial. Prova: declarados 311 arquivos e 24805248 bytes, teto 42000000, mídia pesada no R2, mas pasta assets no disco tem 479 MB e 5333 arquivos, só declarado entra. Correção fase 3: auditar declarado órfão e decisão capas na build.
20. Fontes poucas e recortadas. Conforme. Prova: 10 arquivos cerca de 513 KB, Cormorant recortada 2888 bytes. Correção: manter, fonte nova recortada.
21. Deferred, código pesado fora da abertura. Conforme. Prova: 74 deferred, abertura 74 arquivos, web wasm deferred ligado. Correção: manter trava mínimo 74.
22. Obfuscate com split-debug-info guardando símbolos. Não conforme por decisão pendente de Wesley. Proposta exata e risco dos símbolos no fim deste documento, flags fora do workflow com trava em teste.
23. R8, minify e shrinkResources no Android. Conforme. Prova: isMinifyEnabled e isShrinkResources true no Gradle. Correção: manter.
24. Dependência pesada e de uso único fora da abertura. Parcial. Prova: 45 dependências e pacotes de uso único mapas, câmera, ML Kit, voz e YouTube já mapeados. Correção fase 3: deferred por pacote e trocar antigo por novo já em andamento.
25. iOS, app thinning e variantes. Não se aplica agora. Prova: foco Android e web, sem prova iOS. Correção: quando houver build iOS.

## Web performance, 11 tópicos
26. Medir em profile ou release, nunca debug. Conforme. Prova: PageSpeed no site publicado release e build web release. Correção: repetir depois de cada fase.
27. Chrome DevTools, trace da interação lenta. A provar, preparado em 2026-12-23 sem build. Prova: marcas estudos:abertura e estudos:primeiro-quadro no index, leitura local __estudosMetricasResumo() no console. Falta o trace guardado depois da próxima build, roteiro no fim deste arquivo.
28. LCP, maior conteúdo pintado. Não conforme até PageSpeed novo. Prova antiga: celular LCP 9,2 s logo da splash, desempenho 62. Já corrigido no código: primeira instalação do service worker sem recarga, guarda tinhaControlador, splash completa sem pular, preload da splash uma vez cada. Medição LCP preparada no navegador. Número novo só depois da próxima build publicada.
29. INP, resposta ao toque. A provar, preparado em 2026-12-23 sem build. Prova: observador de interacao guardando a maior duracao local em piorInteracaoMs, sem numero inventado. Falta medir toque Lei Seca e troca de aba no trace e no PageSpeed depois da próxima build.
30. CLS, conteúdo pulando. A provar, preparado em 2026-12-23 sem build. Prova: casca igual à splash some no mesmo quadro sem sair do DOM, logo com caixa reservada 148 por 148, observador layout-shift somando CLS local sem toque recente. Falta número do PageSpeed novo.
31. Abertura fria, bootstrap, engine e main baixando em paralelo sem cascata. Parcial. Prova: bootstrap inline sem viagem extra, wasmAllowList, preload da splash uma vez cada, nenhum preload de wasm ou CanvasKit que dobraria ou baixaria a toa no navegador sem WasmGC, service worker só depois do load fora da disputa da abertura, trava contando 2 preloads. Prova final é o trace da próxima build mostrando uma baixa de cada arquivo.
32. Wasm com deferred loading. Conforme. Prova: build web wasm, enable-wasm-deferred-loading, módulos conferidos no workflow. Correção: manter.
33. Download inicial pequeno e tetos. Parcial. Prova: tetos abertura gzip 6,80 MB, assets 42 MB e site 85 MB no medidor, workflow parando antes de publicar se estourar. Correção em 2026-12-23 sem build: abertura conta o maior entre wasm e JS, nunca os dois, inclui splash da casca, e o JSON da medição vira artefato guardado da rodada. Medição fechada só na próxima build ordenada.
34. Preload e preconnect do essencial. Conforme. Prova: preload splash-bg e splash-logo, preconnect API, R2 e Google. Correção: não preload pesado.
35. Cache certo sem segurar versão velha nem baixar dobrado. Parcial. Prova: headers no-cache no index, bootstrap e main, assets 1 dia, canvaskit 7 dias, service worker próprio versionado por build com código em cache primeiro, navegação rede primeiro, API e mídia fora. Correção em 2026-12-23 sem build: splash-bg e splash-logo ganharam cache explícito de 1 dia, antes caíam na regra geral sem Cache-Control. Prova final é segunda visita no PageSpeed e no Galaxy.
36. Marcas de abertura, primeiro quadro e PageSpeed guardado. Parcial. Prova: version.json e PageSpeed de 2026-12-23 guardados na conversa, marcas estudos:abertura e estudos:primeiro-quadro e medida entre elas no index desde 2026-12-23, conferidas pelo workflow na próxima build. Falta repetir PageSpeed depois de publicar.

Resumo contagem: Conforme 14, Parcial 14, Não conforme 4, A provar 3, Não se aplica 1. Total 36.
Conforme: 3, 4, 5, 6, 11, 13, 17, 18, 20, 21, 23, 26, 32, 34.
Parcial: 1, 2, 7, 8, 9, 10, 12, 14, 19, 24, 31, 33, 35, 36.
Não conforme: 15, 16, 22, 28. A provar: 27, 29, 30. Não se aplica: 25.

## Roteiro do trace e da medição, tópicos 27 a 30 e 36

Preparado em 2026-12-23, sem build. Vale depois da próxima build
ordenada e publicada, no site oficial.

1. Abrir direitoprime.com.br em janela anônima, DevTools, aba
   Performance, CPU 4 vezes mais lenta, rede Slow 4G.
2. Gravar recarregando a página até a splash sair e a primeira
   tela aparecer. Na faixa Timings conferir as marcas
   estudos:abertura e estudos:primeiro-quadro e a medida entre
   elas. Na aba Network conferir main e CanvasKit baixando uma
   vez cada, sem duplicar.
3. Sem parar a gravação, tocar em Lei Seca, abrir um artigo e
   trocar de aba. Parar e guardar o trace com nome da build.
4. No console, rodar __estudosMetricasResumo() e anotar lcpMs,
   lcpElemento, cls, piorInteracaoMs e primeiroQuadroMs. Valor
   nulo quer dizer ainda não medido, nunca preencher na mão.
5. Repetir PageSpeed celular e computador e guardar desempenho,
   LCP, INP e CLS junto do trace. Só aí os tópicos 27 a 30 e 36
   mudam de estado, e o 28 só sai de não conforme com número novo.
6. No Galaxy, abrir o aplicativo e conferir splash completa,
   sem pular, e toque respondendo. Galaxy prova fluidez do
   aplicativo, PageSpeed prova o site, um não substitui o outro.

## Correcao topicos 15, 16, 19, 24 e proposta 22, 2026-12-23

Sem build disparada, sem commit, sem PC. Clone e copia de envio iguais
nos arquivos tocados. Frentes paralelas preservadas.

15. Medir tamanho com analyze-size. Preparado, prova na proxima build
ordenada. O workflow Android ganhou etapa separada depois do APK e do
AAB de entrega conferidos e renomeados: flutter build appbundle
--release --analyze-size --target-platform android-arm64, com os mesmos
defines da build. Etapa separada porque a compilacao de analise registra
uso de codigo e nao deve virar o arquivo entregue. Ela recria so o
app-release.aab generico, sem tocar no APK nem no AAB com versao.
O JSON code-size-analysis e copiado para
tamanho-android-build-<numero>.json e guardado como artefato do Actions
por 90 dias, com resumo no passo. Custo honesto: uma compilacao Android
a mais por build ordenada, com cache quente do Gradle.
Web: a lista oficial do analyze-size cobre apk, appbundle, ios, linux,
macos e windows, sem web. Flag inventada quebraria a build web. O
equivalente web e o JSON peso-web.json ja guardado como artefato por 30
dias, agora com arquivos_maiores, os 80 maiores arquivos com bytes,
comparavel entre builds. Trava no teste de arquitetura leve.

16. DevTools app size, treemap e diff. Preparado, prova na proxima build
ordenada. Com o JSON do topico 15 guardado por build: dart devtools,
Open app size tool, abrir o JSON para treemap de uma build. Diff: abrir
o JSON desta build e o da build anterior na aba Diff. Instrucao tambem
no resumo do workflow Android. Sem JSON de build real ainda, nada
declarado medido.

19. Assets enxutos. Auditoria refeita no estado atual, que cresceu com
a regra 489: 70 declaracoes, 858 arquivos unicos, 25159513 bytes,
0 declaracao sobreposta, 0 declaracao faltando. Capas mini nao sao
orfas: indice.json referencia as 544 capas, 0 sem indice e 0 indice sem
arquivo. Capas de leis mini e de audiobooks mini sao caminho montado
por chave e slug no codigo. Capas de areas sao caminho montado por id
da disciplina. Duplicados por hash: 30 grupos, 30 arquivos extras,
293936 bytes, sendo capas de audiobook iguais a capa do mesmo livro em
capas-mini e livros diferentes com a mesma capa. Nao deduplicado: e a
decisao de capas da regra 489 e o indice aponta para os dois caminhos,
economia de 293936 bytes nao paga o risco de quebrar indice e slug.
Orfao provado retirado da build, original preservado no disco: pasta
assets/images/auth declarada inteira, so capa-3.webp tem referencia no
login, outras 10 imagens somando 702308 bytes sem referencia. Pasta
assets/images/boletins declarada inteira, boletim-juridico.webp com
69056 bytes sem referencia, os 3 fundos usados declarados arquivo a
arquivo. Economia na build: 11 arquivos e 771364 bytes. Depois: 72
declaracoes, 847 arquivos, 24388149 bytes, teto 42000000.
Ressalva nomeada: 21 imagens de Direito Desenhado artigos 1, 2 e 5,
2207976 bytes, sem referencia no codigo nem no index.html de cada aula,
que referencia 1 imagem por aula. Nao retiradas nesta frente: aula
admin de frente paralela, retirar declaracao sem prova visual da aula
pode quebrar cena em producao. Decisao com a frente Direito Desenhado.

24. Dependencia pesada e de uso unico fora da abertura. Medido pelo
grafo de imports a partir do main sem deferred: lib 223 arquivos,
abertura 75 arquivos, 74 deferred. Ja fora da abertura, so em tela
deferred: camera, google_maps_flutter, youtube_player_flutter,
google_mlkit_text_recognition, google_mlkit_translation, record,
speech_to_text, geolocator, firebase_ai, firebase_app_check,
a2ui_flutter, a2ui_core, a2ui_agent, webview_flutter, file_picker,
path_provider, web e flutter_web_plugins, 18 pacotes. Correcao feita:
pdfrx era importado no main sem uso direto de simbolo no main, unico
arquivo da abertura com pdfrx. Import retirado do main nos dois lados,
uso real segue nas telas de PDF deferred. Pacotes de uso unico que
seguem na abertura por funcao de abertura, sem mexer sem prova:
audio_service e audio_session pelo player, app_links e timezone pela
conta e deep link, share_plus, in_app_review_pro, in_app_update,
firebase_analytics, firebase_crashlytics e firebase_remote_config pelo
google_servicos_base que o main importa. Tirar esses pede separar o
google_servicos_base, frente propria com prova no Galaxy. Trava nova no
teste: 13 pacotes pesados nao voltam pelo main. 45 dependencias
declaradas, 0 sem uso, 0 import de pacote nao declarado.

22. Obfuscate com split-debug-info. Nao ativado, decisao de Wesley.
Proposta exata, so depois do primeiro JSON do topico 15 mostrar quanto
o codigo Dart pesa: acrescentar nos dois comandos Android, APK e AAB,
--obfuscate --split-debug-info=build/simbolos-android-${{ vars.BUILD_NUMERO }}
e guardar build/simbolos-android-<numero> como artefato por 90 dias e
junto da Release da build, sem apagar simbolo de build entregue.
Alternativa menor: so --split-debug-info, sem obfuscate, reduz tamanho
mantendo nomes legiveis. Risco dos simbolos: com obfuscate, stack trace
de erro e crash chega com nome trocado e so volta a ser legivel com o
arquivo de simbolos daquela build exata. Perdeu o simbolo, perdeu a
leitura do erro daquela versao para sempre. Crashlytics precisa receber
os simbolos da build para simbolizar. Nome buscado por texto e reflexao
pode quebrar com nome trocado. Ganho de tamanho desconhecido ate medir
no topico 15, por isso nada ativado. Trava no teste garante que as
flags nao entram sem decisao registrada.

## Fechamento topico por topico em 2026-12-23, regra 491
Vermelho, amarelo e roxo corrigidos no viavel sem build: Opacity 65 para 58, ClipRRect 124 para 93, shrinkWrap 45 para 44, setState 1438 para 1436, isolate 5 para 6, Intrinsic 15 mantido onde depende do conteudo. Assets declarados 847 arquivos e 24388149 bytes depois de 11 orfaos fora da build somando 771364 bytes. pdfrx fora da abertura. Analyze-size Android e JSON web preparados nos workflows, prova na proxima build ordenada. Obfuscate segue decisao de Wesley. LCP, INP, CLS e trace preparados com marcas e observadores locais, sem numero inventado, prova no PageSpeed e no Galaxy depois de publicar. Splash completa intacta.
