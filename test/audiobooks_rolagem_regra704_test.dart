// Trava da regra 704, relato de Wesley em 2027-01-01 com
// print da lista de audiobooks: rolar para baixo travava e a
// grade de bolinhas 1 a 25 no topo sai. Causa medida: cada
// card varria o catalogo inteiro da Biblioteca recalculando
// slug, cerca de 23 ms por card com 544 livros, acima do
// quadro de 16,7 ms. Correcao: indice de livros montado uma
// vez, fronteira de pintura por card, cache de rolagem maior
// e capas mini aquecidas depois do primeiro quadro.
import 'dart:async';
import 'dart:io';

import 'package:estudos_juridicos_flutter/audiobooks_telas.dart';
import 'package:estudos_juridicos_flutter/biblioteca.dart'
    show LivroBiblioteca;
import 'package:estudos_juridicos_flutter/livro_audio_resumo.dart';
import 'package:estudos_juridicos_flutter/motion_estudo_estudos.dart'
    show CartaoCarimbosMotion;
import 'package:estudos_juridicos_flutter/player_global.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _MotorFalso extends MotorAudioVacatio {
  final _posicao = StreamController<Duration>.broadcast();
  final _duracao = StreamController<Duration?>.broadcast();
  final _tocando = StreamController<bool>.broadcast();
  final _terminou = StreamController<void>.broadcast();
  @override
  Stream<Duration> get posicao => _posicao.stream;
  @override
  Stream<Duration?> get duracao => _duracao.stream;
  @override
  Stream<bool> get tocando => _tocando.stream;
  @override
  Stream<void> get terminou => _terminou.stream;
  @override
  Future<void> carregar(
    String url, {
    Duration posicaoInicial = Duration.zero,
  }) async {
    _duracao.add(const Duration(minutes: 10));
    _posicao.add(posicaoInicial);
  }

  @override
  Future<void> tocar() async => _tocando.add(true);
  @override
  Future<void> pausar() async => _tocando.add(false);
  @override
  Future<void> buscar(Duration destino) async => _posicao.add(destino);
  @override
  Future<void> definirVelocidade(double velocidade) async {}
  @override
  Future<void> parar() async => _tocando.add(false);
  @override
  Future<void> dispose() async {}
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('fonte sem varredura por card e sem grade de bolinhas', () {
    final fonte = File('lib/audiobooks_telas.dart').readAsStringSync();
    expect(fonte.contains('livroDoAudiobookInicio(widget.livros'), isFalse);
    expect(fonte.contains('CartaoCarimbosMotion('), isFalse);
    expect(fonte.contains('_montarIndiceLivros()'), isTrue);
    expect(fonte.contains("ValueKey('audiobooks-todos-card-"), isTrue);
    expect(fonte.contains('ScrollCacheExtent.pixels(900)'), isTrue);
    final slug = File('lib/livro_audio_resumo.dart').readAsStringSync();
    expect(slug.contains('_slugsConhecidos.contains'), isTrue);
    expect(slug.contains('_reJaSlug'), isTrue);
  });

  test('slug do livro igual ao comportamento antigo', () {
    expect(
      slugDoLivroBiblioteca(
        titulo: 'Dos Delitos e das Penas',
        pdf: 'https://r2.dev/pdfs/classicos/dos-delitos-e-das-penas/claro.pdf',
      ),
      'dos-delitos-e-das-penas',
    );
    expect(
      slugDoLivroBiblioteca(
        titulo: 'Justiça',
        pdf: 'https://r2.dev/pdfs/justica-o-que-e-fazer-a-coisa-certa.pdf',
      ),
      'justica',
    );
    expect(
      slugDoLivroBiblioteca(
        titulo: 'Livro Qualquer de Direito',
        pdf: 'https://r2.dev/pdfs/livro-qualquer/claro.pdf',
      ),
      'livro-qualquer-de-direito',
    );
  });

  testWidgets('lista rola ate o fim, sem bolinhas, livro ligado',
      (tester) async {
    tester.view.physicalSize = const Size(360, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    // Catalogo grande igual ao real, com a obra casada no fim
    // da lista: pior caso da varredura antiga.
    final livros = <LivroBiblioteca>[
      for (var i = 0; i < 543; i++)
        LivroBiblioteca(
          id: i,
          titulo: 'Livro Número $i de Direito',
          colecaoId: 'areas',
          pdf: 'https://exemplo.invalid/pdfs/livro-numero-$i/claro.pdf',
        ),
      const LivroBiblioteca(
        id: 'delitos',
        titulo: 'Dos Delitos e das Penas',
        colecaoId: 'classicos',
        pdf:
            'https://exemplo.invalid/pdfs/classicos/dos-delitos-e-das-penas/claro.pdf',
      ),
    ];
    final player = PlayerGlobalVacatio(motor: _MotorFalso());
    await tester.pumpWidget(
      MaterialApp(
        home: TelaAudiobooksTodosInicio(
          livros: livros,
          player: player,
          abrirLivro: (_) {},
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.byType(CartaoCarimbosMotion), findsNothing);
    expect(find.text('Todos os audiobooks'), findsOneWidget);
    // Card com livro casado pelo indice mostra Ver o livro.
    expect(
      find.byKey(const Key("[<'audiobooks-todos-item-0'>]-ver-livro")),
      findsWidgets,
    );

    // Rola ate o fim sem travar nem estourar quadro no teste.
    final lista = find.byKey(const Key('audiobooks-todos-lista'));
    expect(lista, findsOneWidget);
    for (var i = 0; i < 12; i++) {
      await tester.fling(
        find.byType(CustomScrollView),
        const Offset(0, -1200),
        3000,
      );
      await tester.pump(const Duration(milliseconds: 120));
    }
    await tester.pump(const Duration(milliseconds: 600));
    expect(tester.takeException(), isNull);
    // Ultimo audiobook do catalogo aparece no fim da rolagem.
    final ultimo = audiobooksLivrosClassicos.last.titulo;
    expect(find.text(ultimo), findsWidgets);
  });
}
