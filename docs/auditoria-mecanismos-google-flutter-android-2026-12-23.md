# Auditoria de mecanismos Google, Flutter e Android, 2026-12-23

Base: Flutter fixado 3.50.3, Dart 3.14.3, documentacao oficial atual
Flutter e Android Developers. Sem build, sem FPS inventado, sem
quota Gemini. Codigo conferido no clone, 223 arquivos Dart em lib.

## Ja feito, contagem conferida

1. Deferred: 74 imports deferred em lib/rotas_deferred.dart, fora da
   abertura, beneficio direto na web Wasm com modulos por rota.
2. Listas: ListView.builder 24, ListView.separated 45,
   GridView.builder 16, CustomScrollView 18. ListView com children
   so em tela curta e fixa. shrinkWrap true 45, conferir caso a caso
   em frente propria, nao trocar no escuro.
3. Imagens: Image.network 42, 38 com cacheWidth perto, 2 fundos em
   tela cheia sem cacheWidth por decisao de qualidade, 2 miniaturas
   corrigidas nesta auditoria. Image.asset 74, 38 com cacheWidth,
   restante em tamanho grande ou fundo. Cache de imagem com teto
   240 itens e 72 MB na abertura, precacheImage 7.
4. Pintura: RepaintBoundary 66 em 29 arquivos, const 18.328 usos,
   cacheExtent 22, itemExtent ou prototypeItem 2.
5. Cache local: conteudo remoto do R2 com memoria ate 80 itens,
   disco por hash, deduplicacao de download em voo e fallback
   honesto. Service worker proprio versionado por build, codigo
   cache primeiro, navegacao rede primeiro, midia fora da cota.
   Cabecalhos web com no-cache no bootstrap e cache longo so em
   icone, CanvasKit e estatico com stale-while-revalidate.
6. Android: Impeller padrao sem desligamento, HCPP ligado, R8 com
   isMinifyEnabled e isShrinkResources no release, edge-to-edge
   sem opt-out, SafeArea 121, atalhos ao segurar o icone 4,
   App Links e deep links pelo app_links, seletor do sistema sem
   leitura ampla da galeria, sessao de midia com servico
   mediaPlayback, Play in-app update imediato e in-app review com
   trava por versao.
7. Acessibilidade: Semantics 90, ExcludeSemantics 33, tooltip 254,
   textScaler 29, disableAnimations 119, WillPopScope 0 e
   PopScope 2. Falta prova com TalkBack e fonte grande no Galaxy,
   contagem nao prova leitura.

## Aplicado agora, seguro e sem visual novo

1. Predictive back ligado no manifesto,
   android:enableOnBackInvokedCallback true. Erro: suporte do
   Flutter e PopScope ja existiam, faltava a chave oficial.
   Causa: manifesto sem a chave. Ajuste: 1 linha, prova final no
   Galaxy na proxima build ordenada.
2. cacheWidth 132 na miniatura 44 das Estatisticas e 246 na capa
   82 da Biblioteca. Erro: decodificava a capa inteira para
   miniatura. Causa: Image.network sem cacheWidth nesses 2 pontos.
3. Regra 486 no AGENTS.md e trava em test/android_nativo_test.dart
   exigindo predictive back, Impeller nao desligado, HCPP, sem
   opt-out de edge-to-edge, R8 ligado, zero WillPopScope e
   deferred de 74 para cima. Dart format nos 3 arquivos Dart
   mexidos. Analyze dos arquivos novos sem erro, so 9 infos
   antigos de underscore em estatisticas_pessoa. Flutter test do
   arquivo parou no ambiente, native assets do pdfium com clang,
   antes de rodar a trava, nao e falha da trava.

## Erro conferido, falta decisao ou prova

1. App Links nao verifica hoje: assetlinks.json de
   direitoprime.com.br, www, vacatio.com.br e www responde 200
   com a pagina do site, nao com JSON. Causa: arquivo nao
   publicado e rota do site devolve a casca. Ajuste pede publicar
   /.well-known/assetlinks.json com pacote e SHA-256 da
   assinatura da Play, sem redirect, e provar no Galaxy e na
   Play Console. Fingerprint nao se inventa.
2. R2 publico sem Cache-Control: capa conferida respondeu 200
   com ETag e Last-Modified, sem Cache-Control. Causa: objeto ou
   regra do Cloudflare sem cabecalho. Ajuste pede regra de cache
   ou metadado no Cloudflare, com decisao de prazo por tipo,
   audio e capa imutaveis por caminho podem ter prazo longo.
   Cache local do aplicativo ja segura a segunda abertura.
3. Deferred components Android nao configurado: sem
   deferred-components no pubspec e sem Play Feature Delivery,
   o deferred atual divide a web e nao reduz o AAB inicial.
   Ligar pede modularizacao, AAB de prova e Play, decisao.
4. Baseline Profiles nao existe no projeto: gerar pede
   macrobenchmark em aparelho real e build de prova, Galaxy.
5. Shader warmup manual nao se aplica: Impeller precompila os
   shaders do motor, warmup antigo era da era Skia. Nao adicionar.

## Fila com decisao de Wesley, nao ligar no escuro

Credential Manager e passkeys com backend e recuperacao de conta,
idioma por aplicativo se houver segundo idioma, widget Glance,
bloco Quick Settings, PiP de video, Live Updates, WorkManager
para trabalho adiavel real como download offline agendado, photo
picker nativo no lugar do seletor atual, cacheWidth de fundo em
tela cheia com prova visual, e revisao dos 45 shrinkWrap e das
36 Image.asset sem cacheWidth caso a caso com tamanho real.

## Sincronizacao

Clone editado e conferido. PC nao sincronizado por esta frente:
a pasta do PC nao abriu pela rota de arquivos do aparelho,
acesso negado e Desktop direto inexistente. GitHub nao subido:
a arvore tem 639 arquivos alterados de frentes paralelas e os
arquivos desta auditoria ja estavam alterados ou novos, subir
agora varreria trabalho de outra frente. Integrador sincroniza
PC, clone, copia e GitHub com skip ci, sem build, preservando as
frentes paralelas. Preview pede reabrir pelo bat ou R maiusculo,
botao atualizar nao funciona para mudanca de manifesto.

## Fontes oficiais

- https://docs.flutter.dev/platform-integration/android/predictive-back
- https://docs.flutter.dev/perf/deferred-components
- https://docs.flutter.dev/perf/impeller
- https://docs.flutter.dev/perf/rendering-performance
- https://docs.flutter.dev/ui/accessibility
- https://docs.flutter.dev/deployment/web
- https://developer.android.com/training/app-links/about
- https://developer.android.com/about/versions/16/behavior-changes-16?authuser=2
- https://developer.android.com/identity/credential-manager
- https://developer.android.com/guide/playcore/in-app-updates
- https://developer.android.com/develop/background-work/background-tasks/persistent
- https://developer.android.com/develop/ui/compose/glance/create-app-widget
