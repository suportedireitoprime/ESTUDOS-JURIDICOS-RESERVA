import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:estudos_juridicos_flutter/cabecalho_pagina_vacatio.dart';
import 'package:estudos_juridicos_flutter/tema_estudos.dart';

void main() {
// Regra 598: arquivo gigante quebrado em partes da mesma
// biblioteca. A trava le a biblioteca inteira, cabecalho mais
// partes, nunca so o arquivo principal.
String _lerComPartes(String caminho) {
  final fonte = File(caminho).readAsStringSync();
  final buffer = StringBuffer(fonte);
  for (final parte
      in RegExp(r"^part '([^']+)';", multiLine: true).allMatches(fonte)) {
    buffer.writeln(
      File('${File(caminho).parent.path}/${parte.group(1)}')
          .readAsStringSync(),
    );
  }
  return buffer.toString();
}

  test('regua do cabecalho fixo: Material 3 e Apple HIG', () {
    expect(alturaCabecalhoFixoEstudos, 64);
    expect(alvoToqueCabecalhoEstudos, 48);
    expect(alvoToqueCabecalhoEstudos, greaterThanOrEqualTo(44));
    expect(iconeCabecalhoEstudos, 24);
    expect(margemSeguranca, 16);
  });

  testWidgets('cabecalho 64 mais area segura, voltar 48', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: MediaQuery(
          data: MediaQueryData(
            size: Size(390, 844),
            padding: EdgeInsets.only(top: 24),
          ),
          child: Scaffold(
            body: Column(
              children: [
                CabecalhoPaginaVacatio(
                  titulo: 'Titulo da pagina',
                  subtitulo: 'Subtitulo',
                ),
              ],
            ),
          ),
        ),
      ),
    );
    final cabecalho = tester.getSize(find.byType(CabecalhoPaginaVacatio));
    // 64 da faixa mais 24 de area segura mais 1 de borda.
    expect(cabecalho.height, 89);
    final voltar = tester.getSize(
      find.byKey(const Key('cabecalho-pagina-voltar')),
    );
    expect(voltar, const Size(48, 48));
    expect(tester.takeException(), isNull);
  });

  testWidgets('fonte ampliada cresce sem cortar', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: MediaQuery(
          data: MediaQueryData(
            size: Size(320, 640),
            textScaler: TextScaler.linear(2),
          ),
          child: Scaffold(
            body: Column(
              children: [
                CabecalhoPaginaVacatio(
                  titulo: 'Titulo bem longo da pagina',
                  subtitulo: 'Subtitulo tambem longo',
                ),
              ],
            ),
          ),
        ),
      ),
    );
    final cabecalho = tester.getSize(find.byType(CabecalhoPaginaVacatio));
    expect(cabecalho.height, greaterThanOrEqualTo(65));
    expect(tester.takeException(), isNull);
  });

  test('tema global e desvios fora da regua nao voltam', () {
    final main = File('lib/main.dart').readAsStringSync();
    expect(main, contains('toolbarHeight: alturaCabecalhoFixoEstudos'));
    for (final arquivo in [
      'lib/boletins.dart',
      'lib/deep_links.dart',
      'lib/lembretes.dart',
      'lib/mapas_mentais_prime.dart',
    ]) {
      final fonte = File(arquivo).readAsStringSync();
      expect(fonte, isNot(contains('width: 44,\n                      height: 44')),
          reason: arquivo);
    }
    final conta = File('lib/conta_planos.dart').readAsStringSync();
    expect(conta, contains('BotaoVoltarEstudos'));
  });

  // Regra 511, ordem de Wesley em 2026-12-23 pelos prints do
  // Praticar e do Menu lateral: voltar padrao e o do Menu,
  // circulo completo de 48 em corMuted com seta de 22. O do
  // Praticar estava amassado oval porque Container de 48 dentro
  // do IconButton do AppBar era espremido no leading de 56.
  test('regua do botao voltar padrao do Menu lateral', () {
    expect(tamanhoBotaoVoltarEstudos, 48);
    expect(iconeBotaoVoltarEstudos, 22);
    expect(larguraLeadingBotaoVoltarEstudos, 64);
  });

  testWidgets('voltar 48 por 48 redondo, toque e leading sem amassar',
      (tester) async {
    var toques = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          appBar: AppBar(
            leadingWidth: larguraLeadingBotaoVoltarEstudos,
            leading: leadingBotaoVoltarEstudos(
              key: const Key('voltar-padrao-teste'),
              onPressed: () => toques++,
            ),
            title: const Text('PRATICAR'),
          ),
          body: const SizedBox(),
        ),
      ),
    );
    final voltar = find.byKey(const Key('voltar-padrao-teste'));
    expect(tester.getSize(voltar), const Size(48, 48));
    expect(tester.getTopLeft(voltar).dx, 16);
    final material = tester.widget<Material>(
      find.descendant(of: voltar, matching: find.byType(Material)),
    );
    expect(material.color, corMuted);
    expect(material.shape, isA<CircleBorder>());
    final icone = tester.widget<Icon>(
      find.descendant(of: voltar, matching: find.byType(Icon)),
    );
    expect(icone.icon, Icons.arrow_back);
    expect(icone.size, 22);
    await tester.tap(voltar);
    expect(toques, 1);
    expect(tester.takeException(), isNull);
  });

  test('auditoria global: seta de voltar fora do componente nao volta', () {
    // Seta fora do BotaoVoltarEstudos so onde nao e voltar de
    // pagina: anterior de carrossel, pagina, slide ou etapa,
    // botao com rotulo de texto, flutuante em par com pesquisar
    // e seta decorativa de citacao.
    const permitidos = {
      'lib/tema_estudos.dart',
      'lib/aulas_interativas.dart',
      'lib/catalogo_rotas.dart',
      'lib/estudar.dart',
      'lib/feed_desktop.dart',
      'lib/ferramentas_carrossel.dart',
      'lib/ferramentas_painel.dart',
      'lib/explorar.dart',
      'lib/grafo_explicacao.dart',
      'lib/internas_normas.dart',
      'lib/novidades.dart',
      'lib/player_global.dart',
      'lib/radar_comum.dart',
      'lib/rolagem_fluida.dart',
      'lib/tela_artigo_aberto.dart',
      // Tutorial so cita a seta como alvo medido do dedo,
      // regra 621, nao desenha botao de voltar.
      'lib/tutoriais.dart',
    };
    var usos = 0;
    for (final entidade in Directory('lib').listSync()) {
      if (entidade is! File || !entidade.path.endsWith('.dart')) continue;
      final fonte = entidade.readAsStringSync();
      usos += 'BotaoVoltarEstudos('.allMatches(fonte).length;
      usos += 'leadingBotaoVoltarEstudos('.allMatches(fonte).length;
      if (permitidos.contains(entidade.path)) continue;
      expect(
        fonte,
        isNot(contains('Icons.arrow_back')),
        reason: '${entidade.path} com seta de voltar fora do padrao',
      );
      expect(
        fonte,
        isNot(contains('Icons.chevron_left')),
        reason: '${entidade.path} com chevron de voltar fora do padrao',
      );
    }
    expect(usos, greaterThanOrEqualTo(100));
    for (final arquivo in [
      'lib/questoes_prime_pagina.dart',
      'lib/flashcards_prime_pagina.dart',
      'lib/simulados_prime_pagina.dart',
    ]) {
      final fonte = _lerComPartes(arquivo);
      expect(fonte, contains('leading: leadingBotaoVoltarEstudos'),
          reason: arquivo);
      // Circulo amassado antigo banido na biblioteca inteira,
      // regra 624: o fechar filtro dos Flashcards tambem
      // trocou white10 por corMuted com alvo de 48.
      expect(fonte, isNot(contains('color: Colors.white10')),
          reason: '$arquivo com circulo amassado antigo');
    }
  });
}
