import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:estudos_juridicos_flutter/design_vacatio.dart'
    show PainelAprendaAudioEstudos;

/// Trava da regra 635, ordem de Wesley em 2026-12-25 as 18:03:
/// Pilulas sem capa direto no codigo, Constituicao como piloto,
/// painel limpo verde sem imagem, busca e titulo continuam.
void main() {
  testWidgets('painel sem capa nao mostra imagem', (tester) async {
    tester.view.physicalSize = const Size(412, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: PainelAprendaAudioEstudos(
            chave: 'pilulas',
            tituloPrimeiraLinha: 'Constituição Federal de 1988',
            tituloSegundaLinha: 'em áudio',
            descricao: 'Constituição Cidadã de 1988 · Pílulas em áudio',
            imagem: '',
            semCapa: true,
            cor: Color(0xFF10B981),
            corClara: Color(0xFF6EE7B7),
            buscaPlaceholder: 'Digite o número do artigo…',
            buscaSubtitulo: 'Artigos de Constituição Federal de 1988',
          ),
        ),
      ),
    );
    expect(find.byKey(const Key('pilulas-capa')), findsNothing);
    expect(find.text('Pílulas em áudio'), findsOneWidget);
    expect(find.text('Constituição Federal de 1988'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  test('piloto so na Constituicao, outras leis com capa', () {
    final tela = File('lib/pilulas_tela.dart').readAsStringSync();
    // Regra 636 substituiu o painel sem capa: Constituicao
    // sem painel nenhum, outras leis seguem com capa.
    expect(tela, contains("lei.id == 'cf88'"));
    expect(tela, contains('brilhoAtivo'));
    expect(tela, contains('assetCapaLeiMini(lei.id)'));
  });
}
