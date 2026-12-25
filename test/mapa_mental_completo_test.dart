import 'dart:convert';

import 'package:estudos_juridicos_flutter/mapa_mental_aprofundamento.dart';
import 'package:estudos_juridicos_flutter/mapa_pdf_export.dart';
import 'package:estudos_juridicos_flutter/mapas_mentais_prime.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'apoio_mapas_piloto.dart';

List<Map<String, dynamic>> _ramos(VisualMapaPrime visual) =>
    (visual.conteudo['ramos'] as List)
        .whereType<Map>()
        .map((item) => item.cast<String, dynamic>())
        .toList();

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'mapa mental principal completo em todos os pilotos, sem ramo curto',
    () async {
      final prontos = await carregarMapasPilotoDoDisco();
      final mapas = prontos.where((v) => v.tipo == 'mapa_mental').toList();
      expect(mapas.length, greaterThanOrEqualTo(460));
      for (final visual in mapas) {
        final ramos = _ramos(visual);
        final titulos = ramos.map((ramo) => ramo['titulo'].toString()).toList();
        expect(
          ramos.length,
          greaterThanOrEqualTo(7),
          reason: '${visual.itemKey} ${visual.titulo}',
        );
        expect(titulos, contains('Destaques para memorizar'));
        expect(titulos, contains('Rota de decisão'));
        expect(titulos, contains('Ligações e organização'));
        expect(titulos.last, 'Revisão ativa');
        final aprofundados = ramos
            .where((ramo) => ramo['aprofundamento'] == true)
            .toList();
        expect(aprofundados, hasLength(4), reason: visual.itemKey);
        expect(
          aprofundados.every((ramo) => ramo['narrar'] == false),
          isTrue,
          reason: visual.itemKey,
        );
        expect(
          totalElementosMapaMental(visual.conteudo),
          greaterThanOrEqualTo(20),
          reason: '${visual.itemKey} ${visual.titulo}',
        );
      }
    },
  );

  test('aprofundamento e idempotente e nao duplica ramo', () async {
    final prontos = await carregarMapasPilotoDoDisco();
    final umaVez = aprofundarVisuaisMapaPrime(prontos);
    final duasVezes = aprofundarVisuaisMapaPrime(umaVez);
    final mapaUma = umaVez.firstWhere((v) => v.tipo == 'mapa_mental');
    final mapaDuas = duasVezes.firstWhere(
      (v) => v.itemKey == mapaUma.itemKey && v.tipo == 'mapa_mental',
    );
    expect(_ramos(mapaDuas).length, _ramos(mapaUma).length);
  });

  test('mapa sem formatos irmaos tambem aprofunda', () {
    final conteudo = aprofundarConteudoMapaMentalPrincipal({
      'central': 'Tema curto',
      'ramos': [
        {
          'titulo': 'Conceito',
          'itens': ['Ideia: ponto de partida'],
          'nota': 'Guarde a ideia.',
        },
        {
          'titulo': 'Efeito',
          'itens': ['Resultado: consequencia direta'],
          'nota': '',
        },
      ],
    });
    final ramos = (conteudo['ramos'] as List)
        .whereType<Map>()
        .map((item) => item.cast<String, dynamic>())
        .toList();
    final titulos = ramos.map((ramo) => ramo['titulo'].toString()).toList();
    expect(titulos, contains('Ligações e organização'));
    expect(titulos, contains('Palavras-chave do mapa'));
    expect(titulos.last, 'Revisão ativa');
  });

  test('PDF do mapa completo continua em paginas sem cortar ramo', () async {
    final prontos = await carregarMapasPilotoDoDisco();
    final visual = prontos.firstWhere(
      (v) => v.tipo == 'mapa_mental' && v.itemKey == 'lei:cp#art-121',
    );
    final bytes = gerarPdfMapa(
      titulo: visual.titulo,
      formato: 'Mapa Mental',
      rotulo: caminhoMapaPrime(visual),
      conteudo: visual.conteudo,
      fonte: visual.fonte,
    );
    final texto = latin1.decode(bytes);
    expect(texto, startsWith('%PDF-1.4'));
    expect(texto, contains('/Count '));
    expect(texto, isNot(contains('/Count 1 >>')));
    expect(texto, contains('Destaques para memorizar'));
    expect(texto, contains('Rota de decis'));
    expect(texto, contains('Revis'));
    // Selo amarelo repetido removido da tela e do PDF em
    // 2026-12-19: aprofundamento nao se anuncia ramo a ramo.
    expect(texto, isNot(contains('APROFUNDANDO O MAPA')));
    expect(texto, isNot(contains('Aprofundando o mapa principal')));
    expect(texto, contains('continuacao - pagina 2'));
  });

  testWidgets(
    'folha mostra resumo e ramos de aprofundamento sem overflow',
    (tester) async {
      // Carga dos pilotos em tempo real: a decodificacao em lotes
      // respira com timer entre lotes, e timer nao avanca sozinho
      // no relogio falso enquanto o teste espera o await.
      final prontos = await tester.runAsync(
        () => carregarMapasPilotoDoDisco(),
      );
      final visual = prontos!.firstWhere(
        (v) => v.tipo == 'mapa_mental' && v.itemKey == 'lei:cp#art-121',
      );
      tester.view.physicalSize = const Size(360, 740);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          builder: (contexto, filho) => MediaQuery(
            data: MediaQuery.of(
              contexto,
            ).copyWith(
              textScaler: const TextScaler.linear(1.3),
              disableAnimations: true,
            ),
            child: filho!,
          ),
          home: VisualizadorMapaPrime(visual: visual),
        ),
      );
      await tester.pump();
      // Resumo em uma linha so, correcao de Mason em
      // 2026-12-19: nada de Mapa principal completo nem de
      // chip quebrando para a segunda linha. Mapa, ramos e
      // elementos dividem a mesma pilula e a mesma altura,
      // mesmo em 360 com fonte ampliada 1,3.
      expect(find.text('Mapa principal completo'), findsNothing);
      expect(
        find.byKey(const Key('resumo-mapa-uma-linha')),
        findsOneWidget,
      );
      final totalRamos = _ramos(visual).length;
      final totalElementos = totalElementosMapaMental(visual.conteudo);
      expect(find.text('Mapa'), findsOneWidget);
      expect(find.text('$totalRamos ramos'), findsOneWidget);
      expect(find.text('$totalElementos elementos'), findsOneWidget);
      final alturaMapa = tester.getTopLeft(find.text('Mapa')).dy;
      expect(
        tester.getTopLeft(find.text('$totalRamos ramos')).dy,
        alturaMapa,
      );
      expect(
        tester.getTopLeft(find.text('$totalElementos elementos')).dy,
        alturaMapa,
      );
      expect(tester.takeException(), isNull);

      await tester.scrollUntilVisible(
        find.text('Revisão ativa'),
        500,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pump();
      expect(find.text('Revisão ativa'), findsOneWidget);
      // Os ramos de aprofundamento continuam na folha, como a
      // Revisao ativa conferida acima, so o selo amarelo
      // repetido saiu.
      expect(find.text('APROFUNDANDO O MAPA PRINCIPAL'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );
}
