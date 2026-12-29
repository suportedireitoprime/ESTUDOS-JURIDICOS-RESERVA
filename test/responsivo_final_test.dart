import 'dart:ui' show PointerDeviceKind;

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:estudos_juridicos_flutter/audioaulas.dart';
import 'package:estudos_juridicos_flutter/biblioteca.dart';
import 'package:estudos_juridicos_flutter/secoes_inicio.dart';
import 'package:estudos_juridicos_flutter/ferramentas.dart';
import 'package:estudos_juridicos_flutter/filmes_juridicos.dart';
import 'package:estudos_juridicos_flutter/flashcards_prime_pagina.dart';
import 'package:estudos_juridicos_flutter/inicio.dart';
import 'package:estudos_juridicos_flutter/praticar_opcoes.dart';
import 'package:estudos_juridicos_flutter/questoes_flashcards_prime.dart';
import 'package:estudos_juridicos_flutter/questoes_prime_pagina.dart';
import 'package:estudos_juridicos_flutter/resumos.dart';
import 'package:estudos_juridicos_flutter/resumos_catalogo_prime.dart';
import 'package:estudos_juridicos_flutter/rolagem_fluida.dart'
    show ComportamentoRolagemVacatio;
import 'package:estudos_juridicos_flutter/tutoriais.dart';
import 'package:estudos_juridicos_flutter/videoaulas.dart';

class _GatewayFake implements QuestoesFlashcardsGateway {
  @override
  Future<Map<String, dynamic>> contagensFiltroFlashcards({
    String? segmento,
    String? area,
    String? materia,
  }) async => const {};
  @override
  Future<List<String>> areasQuestoes() async => ['Direito Penal'];
  @override
  Future<List<QuestaoPrime>> questoes(FiltroQuestoesPrime filtro) async =>
      const [];
  @override
  Future<void> registrarQuestao(
      QuestaoPrime q, String alternativa, bool acertou, int tempoMs) async {}
  @override
  Future<List<String>> areasFlashcards() async => ['Direito Penal'];
  @override
  Future<List<String>> temasFlashcards(String area) async => ['Crimes'];
  Future<List<String>> temasFlashcardsLei(String leiSlug) async => const [];
  @override
  Future<List<FlashcardPrime>> flashcards(FiltroFlashcardsPrime filtro) async =>
      const [];
  @override
  Future<void> registrarFlashcard(FlashcardPrime c, String status) async {}
  @override
  Future<void> salvarCaderno(String nome, FiltroQuestoesPrime filtro,
      {String descricao = 'Caderno personalizado', String cor = '#8B5CF6'}) async {}
}

Widget _app(Widget tela) => MaterialApp(
      scrollBehavior: const ComportamentoRolagemVacatio(),
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(
          textScaler: const TextScaler.linear(1.30),
          disableAnimations: true,
        ),
        child: child!,
      ),
      // As telas sao corpos de aba: no aplicativo real vivem
      // dentro do Scaffold da casca, que fornece o Material
      // dos InkWell (BuscaVacatio da Biblioteca, por exemplo).
      // Sem ele o teste media a falta da casca, nao overflow.
      home: Scaffold(body: tela),
    );

TelaInicio _inicio() => TelaInicio(
      agora: DateTime(2026, 12, 18, 20),
      nomeUsuario: 'Mason',
      carregarSessoes: () async => const [],
      carregarNoticia: () async => null,
      carregarLivroRecente: () async => null,
      onBuscar: (_) {},
      onMenu: (_) {},
      onNotificacoes: (_) {},
      onProfessor: (_) {},
      onChatJuridico: (_) {},
      onAudioaulas: (_) {},
      onResumos: (_) {},
      onQuestoes: (_) {},
      onFlashcards: (_) {},
      onLicoes: (_) {},
      onLeis: (_) {},
      onBiblioteca: (_) {},
      onAulasInterativas: (_) {},
      onPilulas: (_) {},
      onPraticar: (_) {},
    );

void _nada(BuildContext context) {}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('rolagem aceita dedo mouse trackpad e caneta', () {
    expect(const ComportamentoRolagemVacatio().dragDevices, containsAll([
      PointerDeviceKind.touch,
      PointerDeviceKind.mouse,
      PointerDeviceKind.trackpad,
      PointerDeviceKind.stylus,
    ]));
  });

  // Mobile estreito, mobile comum, Galaxy, tablet em pe, tablet
  // deitado, tablet largo, notebook de Mason e desktop largo.
  const tamanhos = <Size>[
    Size(320, 568),
    Size(360, 640),
    Size(412, 915),
    Size(768, 1024),
    Size(834, 1112),
    Size(1024, 768),
    Size(1180, 820),
    Size(1366, 768),
  ];

  for (final tamanho in tamanhos) {
    testWidgets('telas principais sem overflow em $tamanho', (tester) async {
      SharedPreferences.setMockInitialValues({});
      tester.view.physicalSize = tamanho;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      // Biblioteca e Resumos nascem de asset real. Precarregar fora
      // da zona falsa evita auditar so o esqueleto de carregamento.
      await tester.runAsync(() async {
        await CapasEmbutidas.carregar();
        await carregarCatalogoResumosPrime();
      });

      final telas = <Widget>[
        _inicio(),
        const Scaffold(
          body: SingleChildScrollView(
            child: SecoesInicioVacatio(
              abrirBiblioteca: _nada,
              abrirAulas: _nada,
            ),
          ),
        ),
        TelaFerramentasVacatio(
          abrirBiblioteca: (_) => const SizedBox.shrink(),
        ),
        const TelaTutoriais(),
        TelaQuestoesPrimePagina(gateway: _GatewayFake()),
        TelaFlashcardsPrimePagina(gateway: _GatewayFake()),
        const TelaVideoaulas(),
        TelaAudioaulasAcervo(
          carregarCatalogo: () async => const CatalogoAudioaulasVacatio([]),
        ),
        const TelaPraticarOpcoesVacatio(),
        const TelaFilmesJuridicos(),
        const TelaResumosJuridicos(),
        TelaBiblioteca(onVoltar: () {}, abrirPdf: (_, __) {}),
      ];

      for (final tela in telas) {
        await tester.pumpWidget(_app(tela));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 350));
        await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 50)));
        await tester.pump();
        expect(tester.takeException(), isNull,
            reason: '${tela.runtimeType} em $tamanho com fonte 1.30');
      }
    });
  }
}
