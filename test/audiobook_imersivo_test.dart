import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:estudos_juridicos_flutter/audiobook_imersivo.dart';
import 'package:estudos_juridicos_flutter/livro_audio_resumo.dart'
    show mapearProgressoExploradoresSemIndice;

import 'apoio_mapas_piloto.dart';

void main() {
  // Regra 459: ordem completa do livro em todos os audiobooks,
  // capa, esta edicao, apresentacao, prefacio, capitulos,
  // apendice e notas, sem pular a frente nem o fim e sem narrar
  // indice, sumario nem paginas de referencia.
  test('regra 459: 10 trechos sem indice na ordem do livro', () {
    expect(capitulosAudiobookExploradoresCavernas, hasLength(10));
    expect(capitulosAudiobookExploradoresCavernas.map((c) => c.numero), [
      1,
      2,
      3,
      4,
      5,
      6,
      7,
      8,
      9,
      10,
    ]);
    expect(capitulosAudiobookExploradoresCavernas.map((c) => c.titulo), [
      'Capa',
      'Esta edição',
      'Apresentação de Célio Egídio',
      'Suprema Corte de Newgarth, ano 4300 · Presidente Truepenny',
      'Voto do juiz Foster',
      'Voto do juiz Tatting',
      'Voto do juiz Keen',
      'Voto do juiz Handy',
      'Declaração final de Tatting e pós-escrito',
      'Notas',
    ]);
    expect(capitulosAudiobookExploradoresCavernas.map((c) => c.paginaPdf), [
      2,
      4,
      9,
      28,
      42,
      63,
      82,
      102,
      127,
      131,
    ]);
    expect(
      capitulosAudiobookExploradoresCavernas.map(
        (c) => c.audioAsset.split('/').last,
      ),
      [
        'capa-integral.mp3',
        'esta-edicao-integral.mp3',
        'apresentacao-celio-egidio-integral.mp3',
        'capitulo-1-integral.mp3',
        'capitulo-2-integral.mp3',
        'capitulo-3-integral.mp3',
        'capitulo-4-integral.mp3',
        'capitulo-5-integral.mp3',
        'capitulo-6-integral.mp3',
        'notas-integral.mp3',
      ],
    );
    expect(
      capitulosAudiobookExploradoresCavernas.map(
        (c) => c.duracaoEstimada.inSeconds,
      ),
      [20, 133, 912, 654, 1100, 961, 1017, 1316, 150, 594],
    );
    // Duracao total recalculada sem os 31 segundos do Indice:
    // 6857 segundos, 1h 54min no catalogo.
    expect(
      capitulosAudiobookExploradoresCavernas.fold<int>(
        0,
        (soma, c) => soma + c.duracaoEstimada.inSeconds,
      ),
      6857,
    );
    final tela = File('lib/audiobook_imersivo.dart').readAsStringSync();
    expect(tela, contains('regra 459'));
    expect(tela, contains('sem pular a frente'));
    expect(tela, isNot(contains('indice-integral.mp3')));
    expect(tela, isNot(contains('indice-momento-')));
    final catalogo = File('lib/audiobooks_inicio.dart').readAsStringSync();
    expect(catalogo, contains('capitulos: 10'));
    expect(catalogo, contains("duracao: '1h 54min'"));
    expect(catalogo, contains('capa-integral.mp3'));
  });

  test('integral tem imagem, audio e legenda proprios por trecho', () {
    final imagens = <String>{};
    final audios = <String>{};
    for (final capitulo in capitulosAudiobookExploradoresCavernas) {
      expect(imagens.add(capitulo.imagemAsset), isTrue);
      expect(audios.add(capitulo.audioAsset), isTrue);
      expect(capitulo.legenda.length, greaterThanOrEqualTo(7));
      // Imagem mora no R2, fora do repo: URL propria sempre,
      // arquivo local so conferido quando o original esta no disco.
      expect(
        capitulo.imagemAsset,
        startsWith('https://'),
        reason: capitulo.imagemAsset,
      );
      expect(
        capitulo.imagemAsset,
        contains('/momentos/'),
        reason: capitulo.imagemAsset,
      );
      expect(
        capitulo.imagemAsset,
        endsWith('.webp'),
        reason: capitulo.imagemAsset,
      );
      // Audio integral mora no R2, nada pesado na build nem
      // no repo: a trava e a URL propria de cada trecho.
      expect(
        capitulo.audioAsset,
        startsWith('https://'),
        reason: capitulo.audioAsset,
      );
      expect(
        capitulo.audioAsset,
        contains('/audiobooks/exploradores-cavernas/'),
        reason: capitulo.audioAsset,
      );
      expect(
        capitulo.audioAsset,
        endsWith('-integral.mp3'),
        reason: capitulo.audioAsset,
      );
      final arquivoImagem = File(caminhoDiscoDeUrlR2(capitulo.imagemAsset));
      if (arquivoImagem.existsSync()) {
        expect(
          arquivoImagem.lengthSync(),
          greaterThan(10000),
          reason: capitulo.imagemAsset,
        );
      }
    }
    // Legendas novas conferidas com o JSON de producao.
    expect(capitulosAudiobookExploradoresCavernas[0].legenda, hasLength(7));
    expect(capitulosAudiobookExploradoresCavernas[1].legenda, hasLength(9));
    expect(capitulosAudiobookExploradoresCavernas[2].legenda, hasLength(57));
    expect(capitulosAudiobookExploradoresCavernas[9].legenda, hasLength(37));
    expect(capitulosAudiobookExploradoresCavernas.first.legenda.first, 'Capa.');
    expect(
      capitulosAudiobookExploradoresCavernas.last.legenda.first,
      startsWith('Notas. Nota 1.'),
    );
  });

  test('cada trecho tem 3 imagens de momento 3 por 4 proprias', () {
    final momentos = <String>{};
    for (final capitulo in capitulosAudiobookExploradoresCavernas) {
      expect(capitulo.imagensMomentosAsset, hasLength(3));
      expect(capitulo.imagemAsset, capitulo.imagensMomentosAsset.first);
      for (final asset in capitulo.imagensMomentosAsset) {
        expect(momentos.add(asset), isTrue, reason: asset);
        expect(asset, contains('/momentos/'));
        expect(asset, contains('-momento-'));
        expect(asset, endsWith('.webp'));
        expect(asset, startsWith('https://'), reason: asset);
        final arquivoMomento = File(caminhoDiscoDeUrlR2(asset));
        if (arquivoMomento.existsSync()) {
          expect(
            arquivoMomento.lengthSync(),
            greaterThan(30000),
            reason: asset,
          );
        }
      }
      const total = Duration(minutes: 3);
      expect(capitulo.indiceImagemMomento(Duration.zero, total), 0);
      expect(
        capitulo.indiceImagemMomento(const Duration(seconds: 100), total),
        1,
      );
      expect(
        capitulo.indiceImagemMomento(const Duration(minutes: 3), total),
        2,
      );
    }
    expect(momentos, hasLength(30));
    expect(
      momentos.any((m) => m.endsWith('suprema-corte-newgarth-momento-1.webp')),
      isTrue,
    );
    final tela = File('lib/audiobook_imersivo.dart').readAsStringSync();
    expect(tela, contains('aspectRatio: 3 / 4'));
    expect(tela, contains('imagemMomentoAsset(posicao, duracao)'));
    expect(tela, contains('CacheConteudoRemoto.baixarBytes(url)'));
    expect(
      File('pubspec.yaml').readAsStringSync(),
      isNot(contains('- assets/audiobooks/exploradores-cavernas/')),
    );
  });

  test('legenda acompanha inicio, meio e fim da faixa', () {
    final capitulo = capitulosAudiobookExploradoresCavernas[2];
    const total = Duration(minutes: 2);
    expect(capitulo.indiceLegenda(Duration.zero, total), 0);
    expect(
      capitulo.indiceLegenda(const Duration(minutes: 1), total),
      greaterThan(0),
    );
    expect(
      capitulo.indiceLegenda(const Duration(minutes: 2), total),
      capitulo.legenda.length - 1,
    );
  });

  test('tela dedicada, progresso e card flutuante estao ligados', () {
    final tela = File('lib/audiobook_imersivo.dart').readAsStringSync();
    final biblioteca = File('lib/biblioteca.dart').readAsStringSync();
    final player = File('lib/player_global.dart').readAsStringSync();
    expect(tela, contains("Key('audiobook-imersivo-legenda')"));
    expect(tela, contains("Key('audiobook-imersivo-menu-topo')"));
    expect(tela, contains("Key('audiobook-imersivo-capitulos-topo')"));
    expect(tela, contains("Key('audiobook-imersivo-ler-pdf')"));
    expect(tela, contains('capa-momento-1.webp'));
    expect(tela, contains('suprema-corte-newgarth-momento-1.webp'));
    expect(tela, contains('TRECHO '));
    expect(tela, contains('fontWeight: FontWeight.w400'));
    expect(tela, contains('SlideTransition'));
    expect(tela, isNot(contains('_linhaCapitulo')));
    expect(tela, isNot(contains("'Capítulos',")));
    expect(tela, contains('SharedPreferences.getInstance()'));
    expect(tela, contains('audiobook_exploradores_ordem_versao'));
    expect(tela, contains('OcultarMiniplayerEnquantoRotaAtualEstudos'));
    expect(biblioteca, contains('abrirAudiobookExploradoresCavernas'));
    expect(player, contains("url.startsWith('asset:')"));
    expect(player, contains('faixa.capaAsset'));
    expect(player, contains('faixa.aoAbrir!(context)'));
  });

  test('regra 459: nenhum audiobook narra indice ou sumario', () {
    // Exploradores sem trecho de indice e Dos Delitos sem
    // Sumario Narrado, com imagens fora da rotacao.
    expect(
      capitulosAudiobookExploradoresCavernas.any(
        (c) => c.titulo.toLowerCase().contains('índice'),
      ),
      isFalse,
    );
    final catalogoDelitos = File('lib/audiobook_delitos_penas_catalogo.dart')
        .readAsStringSync();
    expect(catalogoDelitos, isNot(contains("id: 'sumario'")));
    expect(catalogoDelitos, isNot(contains('sumario.mp3')));
    final fundos = File('lib/audiobook_delitos_penas_fundos.dart')
        .readAsStringSync();
    expect(fundos, isNot(contains("'sumario',")));
    // Progresso antigo mapeado: Indice cai na Apresentacao do
    // inicio, depois dele desce um, ordem nova nao mexe.
    expect(mapearProgressoExploradoresSemIndice(2, 2).capitulo, 2);
    expect(mapearProgressoExploradoresSemIndice(2, 2).zerarPosicao, isTrue);
    expect(mapearProgressoExploradoresSemIndice(10, 2).capitulo, 9);
    expect(mapearProgressoExploradoresSemIndice(1, 2).capitulo, 1);
    expect(mapearProgressoExploradoresSemIndice(3, 3).capitulo, 3);
    expect(mapearProgressoExploradoresSemIndice(1, 1).capitulo, 4);
  });
}
