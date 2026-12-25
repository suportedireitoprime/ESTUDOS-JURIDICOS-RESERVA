import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

// Trava da velocidade do direitoprime.com.br, ordem de Mason em
// 2026-12-19: casca leve na abertura, cache que nao prende versao
// velha, manifesto completo e peso fora da primeira tela.
void main() {
  test('index abre com casca leve, viewport e bootstrap inline', () {
    final index = File('web/index.html').readAsStringSync();
    expect(index, contains('name="viewport"'));
    expect(index, contains('viewport-fit=cover'));
    expect(index, contains('id="carregando"'));
    // Casca de carregamento nunca tampa clique nem rolagem do
    // aplicativo por baixo dela, erro de Mason em 2026-12-19.
    expect(index, contains('pointer-events:none'));
    expect(index, contains('Estudos Jurídicos'));
    expect(index, contains('flutter-first-frame'));
    expect(index, contains('{{flutter_bootstrap_js}}'));
    expect(index, contains('name="theme-color" content="#07090D"'));
    expect(index, isNot(contains('vacatio-sw-limpo')));
    // Recuperacao da tela cinza 2026-12-21: so depois de 20s
    // sem primeiro quadro, toque limpa cache e SW e recarrega.
    expect(index, contains('Demorou para abrir'));
    expect(index, contains('caches.delete'));
    expect(index, contains("register('service_worker.js'"));
    expect(index, contains("updateViaCache: 'none'"));
    // Casca continua no DOM escondida para o titulo contar como
    // LCP, e sem sondagem HEAD sujando o console fora do dominio.
    expect(index, contains("visibility = 'hidden'"));
    expect(index, isNot(contains('casca.remove')));
    expect(index, isNot(contains("method: 'HEAD'")));
    expect(index, contains('direitoprime'));
    expect(index, isNot(contains('vacatio')));
    // Peso dobrado PageSpeed 2026-12-23: primeira instalacao do
    // service worker nao recarrega a pagina, senao wasm e
    // CanvasKit baixam duas vezes. Recarregar so em troca de
    // versao, com controlador anterior.
    expect(index, contains('tinhaControlador'));
    expect(index, contains('if (!tinhaControlador)'));
    // Casca igual a splash aprovada em toda largura, ordem de
    // Mason em 2026-12-23: nada de titulo grande, subtitulo,
    // anel ou texto de carregando antes do primeiro quadro.
    expect(index, isNot(contains('@media (min-width:1024px)')));
    expect(index, isNot(contains('#carregando{display:none}')));
    expect(index, isNot(contains('Carregando o aplicativo...')));
    expect(index, isNot(contains('class="anel"')));
    expect(index, contains('USO PROFISSIONAL'));
    expect(index, contains('Domine as leis'));
    expect(index, contains('rel="preload" as="image" href="splash-bg.webp"'));
    expect(index, contains('rel="preload" as="image" href="splash-logo.webp"'));
    // Download em paralelo sem duplicar, topico 31: preload da
    // splash uma vez cada, nenhum preload de wasm ou CanvasKit
    // que o navegador sem WasmGC baixaria a toa ou dobrado, e
    // service worker so depois do load, fora da disputa da
    // abertura.
    expect('rel="preload"'.allMatches(index).length, 2);
    expect(index, isNot(contains('rel="preload" as="fetch"')));
    expect(index, isNot(contains('main.dart.wasm"')));
    expect(index, isNot(contains('dns-prefetch')));
    expect(index, contains("window.addEventListener('load'"));
    // Medicao preparada sem numero inventado, topicos 27 a 30
    // e 36: marcas de abertura e primeiro quadro, observadores
    // LCP, CLS e interacao, leitura local no console.
    expect(index, contains("performance.mark('estudos:abertura')"));
    expect(index, contains("performance.mark('estudos:primeiro-quadro')"));
    expect(index, contains('largest-contentful-paint'));
    expect(index, contains('layout-shift'));
    expect(index, contains('hadRecentInput'));
    expect(index, contains('interactionId'));
    expect(index, contains('__estudosMetricasResumo'));
    expect(index, contains('width="148" height="148"'));
    final headersSplash = File('web/_headers').readAsStringSync();
    expect(headersSplash, contains('/splash-bg.webp'));
    expect(headersSplash, contains('/splash-logo.webp'));
  });

  test('service worker nao prende versao nem guarda API e login', () {
    final sw = File('web/service_worker.js').readAsStringSync();
    expect(sw, contains("request.mode === 'navigate'"));
    expect(sw, contains('redePrimeiro'));
    expect(sw, contains('cachePrimeiro'));
    expect(sw, contains('staleWhileRevalidate'));
    expect(sw, contains("request.method !== 'GET'"));
    expect(sw, contains('auth|rest|functions|storage|realtime'));
    expect(sw, contains('SKIP_WAITING'));
    // Fase 4 2026-12-21: segunda visita instantanea. Codigo
    // versionado por build em cache primeiro, teto que cabe o
    // wasm, midia fora e atualizacao limpa automatica.
    expect(sw, contains('__ESTUDOS_BUILD__'));
    expect(sw, contains('CACHE_CODIGO'));
    expect(sw, contains('TETO_CODIGO_BYTES'));
    expect(sw, contains('main\\.dart(_module'));
    expect(sw, contains('ehMidia'));
    expect(sw, contains('skipWaiting'));
    final workflowFase4 = File('.github/workflows/build-web.yml')
        .readAsStringSync();
    expect(workflowFase4, contains('s/__ESTUDOS_BUILD__/'));
    expect(
      File('web/index.html').readAsStringSync(),
      contains('Atualizando...'),
    );
    expect(sw, isNot(contains('serviceWorkerSettings')));
  });

  test('manifesto, robots e headers de cache estao completos', () {
    final manifesto = jsonDecode(
      File('web/manifest.json').readAsStringSync(),
    ) as Map<String, dynamic>;
    // Titulo da aba so Estudos Juridicos, ordem de Mason em
    // 2026-12-21: nada de sufixo Flutter no index, no manifesto
    // nem no MaterialApp, que e quem troca o titulo da aba.
    expect(manifesto['name'], 'Estudos Jurídicos');
    expect(manifesto['short_name'], 'Estudos Jurídicos');
    final indexTitulo = File('web/index.html').readAsStringSync();
    expect(indexTitulo, contains('<title>Estudos Jurídicos</title>'));
    expect(indexTitulo, isNot(contains('Estudos Jurídicos Flutter')));
    final mainTitulo = File('lib/main.dart').readAsStringSync();
    expect(mainTitulo, contains("title: 'Estudos Jurídicos',"));
    expect(mainTitulo, isNot(contains('Estudos Jurídicos Flutter')));
    expect(manifesto['id'], '/');
    expect(manifesto['scope'], '/');
    expect(manifesto['lang'], 'pt-BR');
    expect(manifesto['dir'], 'ltr');
    expect(manifesto['orientation'], 'any');
    expect(manifesto['background_color'], '#181819');
    expect(manifesto['theme_color'], '#181819');
    expect(manifesto['categories'], contains('education'));
    final robots = File('web/robots.txt').readAsStringSync();
    expect(robots, contains('User-agent: *'));
    expect(robots, contains('Allow: /'));
    expect(
      robots,
      contains('Sitemap: https://direitoprime.com.br/sitemap.xml'),
    );
    expect(
      File('web/sitemap.xml').readAsStringSync(),
      contains('<loc>https://direitoprime.com.br/</loc>'),
    );
    final headers = File('web/_headers').readAsStringSync();
    expect(headers, contains('/assets/*'));
    expect(headers, isNot(contains('max-age=31536000, immutable')));
    expect(headers, contains('/service_worker.js'));
    expect(headers, contains('no-cache, must-revalidate'));
    expect(headers, contains('api-estudos.direitoprime.com.br'));
    expect(headers, contains('/sitemap.xml'));
    expect(headers, contains('Content-Type: text/plain'));
  });

  test('build web fase 1 deferred sem hash incompativel', () {
    final workflow = File('.github/workflows/build-web.yml').readAsStringSync();
    expect(workflow, contains('flutter build web --wasm --release'));
    expect(workflow, contains('--enable-wasm-deferred-loading'));
    expect(workflow, isNot(contains('--web-content-hash')));
    expect(workflow, contains('main.dart_module'));
    expect(workflow, contains('service_worker.js'));
    expect(workflow, contains('robots.txt'));
    expect(workflow, contains('--optimization-level=4'));
    expect(workflow, contains('--tree-shake-icons'));
    expect(workflow, contains("find build/web -name '*.symbols'"));
    // Console limpo em release: login nao usa debugPrint direto.
    expect(
      File('lib/login.dart').readAsStringSync(),
      isNot(contains('debugPrint')),
    );
  });

  test('super leve 2026-12-21: wasm Safari e Firefox, teto SW', () {
    final bootstrap = File('web/flutter_bootstrap.js').readAsStringSync();
    expect(bootstrap, contains('wasmAllowList'));
    expect(bootstrap, contains('webkit: true'));
    expect(bootstrap, contains('gecko: true'));
    final sw = File('web/service_worker.js').readAsStringSync();
    expect(sw, contains('TETO_CACHE_BYTES'));
    expect(sw, contains('mp3|mp4|m4a|wav|ogg|webm|mov|ndjson'));
    final workflow = File('.github/workflows/build-web.yml').readAsStringSync();
    expect(workflow, contains('Medir peso do site'));
    expect(workflow, contains('GITHUB_STEP_SUMMARY'));
    // Hash de conteudo e deferred sao incompativeis no Flutter
    // 3.50, fase 1 de Mason em 2026-12-21: fica o deferred por
    // rotas, main e assets revalidando nos headers.
    expect(workflow, contains('--enable-wasm-deferred-loading'));
    expect(workflow, isNot(contains('--web-content-hash')));
    final main = File('lib/main.dart').readAsStringSync();
    // Correcao de 2026-12-23: audio_service pede init
    // completo antes da primeira tela, aguardado com teto
    // de 1,5 segundo para nao segurar a splash. Sem await
    // nenhuma notificacao aparecia ao sair do aplicativo.
    expect(main, contains('await iniciarNotificacaoPlayerGlobal().timeout('));
    expect(main, contains('Duration(milliseconds: 1500)'));
    expect(main,
        isNot(contains('unawaited(iniciarNotificacaoPlayerGlobal())')));
    expect(File('assets/images/audioaulas-hero.webp').existsSync(), isTrue);
    expect(
      File('pubspec.yaml').readAsStringSync(),
      isNot(contains('audioaulas-hero.jpg')),
    );
  });

  test('icones web otimizados e maskable com respiro', () {
    var total = 0;
    for (final nome in [
      'Icon-192.png',
      'Icon-512.png',
      'Icon-maskable-192.png',
      'Icon-maskable-512.png',
    ]) {
      total += File('web/icons/$nome').lengthSync();
    }
    expect(
      total,
      lessThan(300000),
      reason: 'Icones web somando $total bytes, teto de 300000',
    );
    expect(
      File('web/icons/Icon-512.png').readAsBytesSync(),
      isNot(File('web/icons/Icon-maskable-512.png').readAsBytesSync()),
    );
  });

  test('splash restaurada desktop e celular sem pulo por largura', () {
    final splash = File('lib/splash.dart').readAsStringSync();
    expect(splash, contains('duration: const Duration(milliseconds: 1400)'));
    expect(splash, contains('duration: const Duration(milliseconds: 600)'));
    expect(splash, isNot(contains('width >= 1024')));
    expect(splash, isNot(contains('kIsWeb ? 950')));
    final main = File('lib/main.dart').readAsStringSync();
    expect(main, contains('firebaseInicial'));
    expect(main, contains('travado nao segurar a splash'));
    final portao = File('lib/onboarding.dart').readAsStringSync();
    expect(portao, contains('landing nasce no primeiro'));
    final login = File('lib/login.dart').readAsStringSync();
    expect(login, isNot(contains('Duration(milliseconds: 350)')));
    final index = File('web/index.html').readAsStringSync();
    expect(index, contains('preconnect" href="https://accounts.google.com"'));
    expect(index, contains('api-estudos.direitoprime.com.br'));
  });

  test('fase 5 SEO publico leis e blog indexaveis sem abrir login', () {
    final sitemap = File('web/sitemap.xml').readAsStringSync();
    expect('<loc>'.allMatches(sitemap).length, greaterThanOrEqualTo(145));
    expect(sitemap, contains('https://direitoprime.com.br/leis/cp/'));
    expect(
      sitemap,
      contains('https://direitoprime.com.br/blog/caso-richthofen/'),
    );
    final gerador = File('tool/gerar_seo_publico.py').readAsStringSync();
    expect(gerador, contains('rel="canonical"'));
    expect(gerador, contains('og:title'));
    expect(gerador, contains('ninguem entra no conteudo sem login'));
    expect(gerador, contains('caso-richthofen'));
    final workflow = File('.github/workflows/build-web.yml').readAsStringSync();
    expect(workflow, contains('gerar_seo_publico.py --dest build/web'));
    final index = File('web/index.html').readAsStringSync();
    expect(index, contains('rel="canonical"'));
    expect(index, contains('application/ld+json'));
    final robots = File('web/robots.txt').readAsStringSync();
    expect(robots, contains('Disallow: /reset-password'));
    final headers = File('web/_headers').readAsStringSync();
    expect(headers, contains('/leis/*'));
    expect(headers, contains('/blog/*'));
  });

  test('fase 6 medir e travar peso no workflow', () {
    final medidor = File('tool/medir_peso_web.py').readAsStringSync();
    expect(medidor, contains('abertura_gzip'));
    expect(medidor, contains('deferred_modulos'));
    expect(medidor, contains('Regressao de peso fase 6'));
    expect(medidor, contains('TETOS'));
    final workflow = File('.github/workflows/build-web.yml').readAsStringSync();
    expect(workflow, contains('medir_peso_web.py --dest build/web'));
    expect(workflow, contains('travar regressao fase 6'));
    expect(workflow, contains('peso-web.json'));
    // Topico 33: medicao da proxima build guardada como
    // artefato da rodada, nao so no resumo, e marcas da
    // abertura conferidas no index publicado.
    expect(workflow, contains('actions/upload-artifact@v4'));
    expect(workflow, contains('peso-web-build-'));
    expect(workflow, contains('estudos:primeiro-quadro'));
    // Abertura conta o maior entre wasm e JS, nunca os dois:
    // navegador baixa um so, contar os dois inflava o teto.
    expect(medidor, contains('principal = max'));
    expect(medidor, contains('splash-bg.webp'));
  });
}
