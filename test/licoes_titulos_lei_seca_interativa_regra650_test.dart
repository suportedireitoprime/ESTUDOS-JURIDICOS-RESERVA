// Trava regra 650: lei das Licoes em tela inteira com menu
// de alternancia por titulos igual ao das Pilulas, sem tags
// Todos, Concluidos e Favoritos, e clicar para fazer abre a
// Lei Seca interativa, lacunas, ligacao de termos,
// classificar, organizar, qual artigo e caca palavra, nunca
// lista de etapas com Marcar feita.
import 'dart:io';

import 'package:estudos_juridicos_flutter/licoes_lei_seca_exercicios.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('regra 650 exercicios gerados do texto real do artigo', () {
    final licao = licaoLeiSecaInterativa(
      chave: 'lei:cpp:1',
      leiNome: 'Código de Processo Penal',
      numero: '1',
      titulo: 'Art. 1',
      texto:
          'Art. 1º O processo penal reger-se-á, em todo o território '
          'brasileiro, por este Código, ressalvados os tratados, as '
          'convenções e regras de direito internacional. A jurisdição '
          'penal será exercida pelos juízes e tribunais competentes '
          'em todo o território nacional, observadas as garantias do '
          'acusado e o devido processo legal.',
    );
    expect(licao, isNotNull);
    final tipos = licao!.licao.exercicios.map((e) => e.tipo).toList();
    expect(tipos, contains('completar'));
    expect(tipos, contains('ligar'));
    expect(tipos, contains('classificar'));
    expect(tipos, contains('organizar'));
    expect(tipos, contains('qual_artigo'));
    expect(tipos, contains('caca_palavra'));
    final ligar = licao.licao.exercicios.firstWhere((e) => e.tipo == 'ligar');
    expect(ligar.itens.length, ligar.respostas.length);
    expect(ligar.itens.length, greaterThanOrEqualTo(3));
    final completar =
        licao.licao.exercicios.firstWhere((e) => e.tipo == 'completar');
    expect(completar.enunciado, contains('______'));
    expect(completar.opcoes, contains(completar.resposta));
    expect(licao.leiNome, 'Código de Processo Penal');
  });

  test('regra 650 sem texto nao inventa exercicio', () {
    expect(
      licaoLeiSecaInterativa(
        chave: 'lei:cpp:2',
        leiNome: 'Código de Processo Penal',
        numero: '2',
        titulo: 'Art. 2',
        texto: '',
      ),
      isNull,
    );
  });

  test('regra 650 tela inteira, titulos e sem etapas', () {
    final licoes = File('lib/licoes_estrutura.dart').readAsStringSync();
    final player = File('lib/artigo_praticar_cp.dart').readAsStringSync();
    for (final trecho in [
      'TitulosCapitulosAudioEstudos',
      'TituloSecaoAudioEstudos',
      'licoes-titulos',
      'licoes-titulo-',
      '_abrirLicaoInterativa',
      'licaoLeiSecaInterativa',
      'buscarTextoArtigoLeiRemota', // regra 679, so o artigo tocado
      'TelaLicaoCpPlayer',
    ]) {
      expect(licoes, contains(trecho), reason: trecho);
    }
    expect(licoes, isNot(contains('licoes-filtro-concluidos')));
    expect(licoes, isNot(contains('licoes-filtro-favoritos')));
    expect(licoes, isNot(contains('_folhaEtapas')));
    expect(licoes, isNot(contains("child: const Text('Marcar feita')")));
    expect(player, contains("'ligar' => _ligar()"));
    expect(player, contains('licao-ligar-termo-'));
    expect(player, contains('licao-ligar-trecho-'));
  });
}
