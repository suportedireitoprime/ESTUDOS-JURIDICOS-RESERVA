import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:estudos_juridicos_flutter/design_vacatio.dart'
    show
        EsqueletoListaAudioEstudos,
        FiltrosListaAudioEstudos,
        GradeCodigosAudioEstudos,
        ItemCodigoAudioEstudos,
        ItemListaAudioEstudos,
        ItemTituloAudioEstudos,
        ProgressoListaAudioEstudos,
        TitulosCapitulosAudioEstudos,
        acoesPadraoAudioEstudos;

/// Trava da regra 595, ordem de Wesley em 2026-12-24: todas
/// as telas de audio seguem o formato das Pilulas para a
/// pessoa nao se perder ao abrir a lista.
void main() {
  test('atalhos na ordem das Pilulas', () {
    final acoes = acoesPadraoAudioEstudos(
      onEmAlta: () {},
      onFavoritos: () {},
      onRecentes: () {},
      onDesempenho: () {},
    );
    expect(acoes.map((a) => a.$2).toList(), [
      'Em Alta',
      'Favoritos',
      'Recentes',
      'Desempenho',
    ]);
  });

  testWidgets('componentes da lista aberta no padrao das Pilulas', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(412, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ListView(
            children: [
              GradeCodigosAudioEstudos(
                itens: [
                  ItemCodigoAudioEstudos(
                    sigla: 'CP',
                    rotulo: 'Penal',
                    cor: Colors.red,
                    destaquePlay: true,
                    onTap: () {},
                  ),
                ],
              ),
              const ProgressoListaAudioEstudos(
                texto: '0 de 10 pílulas concluídas nesta lei',
                fracao: 0,
                percentual: 0,
                cor: Colors.blue,
                rotuloEstrutura: 'Estrutura da lei',
                onEstrutura: _nada,
              ),
              TitulosCapitulosAudioEstudos(
                cor: Colors.blue,
                itens: [
                  ItemTituloAudioEstudos(
                    nome: 'Das pessoas naturais',
                    faixa: 'Arts. 1º a 39',
                    ativo: true,
                    onTap: () {},
                  ),
                ],
              ),
              FiltrosListaAudioEstudos(
                selecionado: 'todos',
                cor: Colors.blue,
                onSelecionar: (_) {},
              ),
              const ItemListaAudioEstudos(
                titulo: 'Art. 1º · Capacidade',
                subtitulo: '2 min 27 s · Só escutar',
                cor: Colors.blue,
                favorito: false,
              ),
              const ItemListaAudioEstudos(
                titulo: 'Art. 1.000',
                cor: Colors.blue,
                disponivel: false,
              ),
              const EsqueletoListaAudioEstudos(linhas: 2),
            ],
          ),
        ),
      ),
    );
    expect(find.text('CP'), findsOneWidget);
    expect(find.text('Penal'), findsOneWidget);
    expect(find.text('Estrutura da lei'), findsOneWidget);
    expect(find.text('TÍTULO I'), findsNothing);
    expect(find.text('Das pessoas naturais'), findsOneWidget);
    expect(find.text('Arts. 1º a 39'), findsOneWidget);
    expect(find.text('Todos'), findsOneWidget);
    expect(find.text('Concluídos'), findsOneWidget);
    expect(find.text('Favoritos'), findsOneWidget);
    expect(find.text('Ouvir'), findsOneWidget);
    expect(find.text('EM BREVE'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  test('oito telas usam o componente unico', () {
    const telas = [
      'lib/pilulas.dart',
      'lib/lei_seca_audio.dart',
      'lib/sumulas_audio.dart',
      'lib/audiobooks_telas.dart',
      'lib/audioaulas.dart',
      'lib/questoes_comentadas_audio.dart',
      'lib/resumos.dart',
      'lib/biblioteca.dart',
    ];
    for (final tela in telas) {
      final fonte = File(tela).readAsStringSync();
      expect(fonte, contains('ItemListaAudioEstudos'), reason: tela);
      expect(fonte, contains('EsqueletoListaAudioEstudos'), reason: tela);
    }
    // Regra 707: Resumos saiu do painel de audio para a tela do
    // metodo igual ao print do APP.PRIME, sem painel nem atalhos
    // do padrao de audio no topo.
    for (final tela in telas.take(7).where((t) => t != 'lib/resumos.dart')) {
      final fonte = File(tela).readAsStringSync();
      expect(fonte, contains('acoesPadraoAudioEstudos'), reason: tela);
      expect(fonte, contains('PainelAprendaAudioEstudos'), reason: tela);
    }
    final pilulas = _fonteComPartes('lib/pilulas.dart');
    expect(pilulas, contains('GradeCodigosAudioEstudos'));
    expect(pilulas, contains('TitulosCapitulosAudioEstudos'));
    // Regra 642: metas por etapas no lugar do progresso em lista.
    expect(pilulas, contains('_CardMetasEtapasPilulas'));
  });
}

void _nada() {}

// Fonte com as parts: a biblioteca foi dividida em arquivos
// part nas regras 640 a 657, a trava le a biblioteca inteira.
String _fonteComPartes(String caminho) {
  final fonte = File(caminho).readAsStringSync();
  final pasta = caminho.substring(0, caminho.lastIndexOf('/') + 1);
  final partes = RegExp(r"^part '([^']+)';", multiLine: true)
      .allMatches(fonte)
      .map((m) => File('$pasta${m.group(1)}').readAsStringSync());
  return [fonte, ...partes].join('\n');
}
