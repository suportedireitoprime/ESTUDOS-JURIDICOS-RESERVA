import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('regra 548 atalhos abaixo da busca abrem tela dedicada', () {
    final esperado = <String, List<String>>{
      'lib/biblioteca.dart': [
        'tela-atalho-biblioteca-',
        'biblioteca-atalho-voltar-',
      ],
      'lib/audiobooks_telas.dart': ['tela-atalho-audiobooks-'],
      'lib/licoes_estrutura.dart': ['tela-atalho-licoes-'],
      'lib/resumos_atalhos.dart': ['tela-atalho-resumos-'],
      'lib/lei_seca_audio.dart': ['tela-atalho-aprenda-audio-'],
      'lib/pilulas_atalho.dart': ['tela-atalho-aprenda-audio-'],
      'lib/sumulas_audio.dart': ['tela-atalho-aprenda-audio-'],
      'lib/audioaulas.dart': ['tela-atalho-aprenda-audio-'],
      'lib/questoes_comentadas_audio.dart': ['tela-atalho-aprenda-audio-'],
      'lib/praticar_padrao_estudos.dart': ['PaginaAtalhoPraticarEstudos'],
      'lib/mapas_mentais_prime_tela.dart': ['mapas-atalho-tela-'],
      'lib/filmes_juridicos.dart': ['filmes-atalho-tela-'],
      'lib/direito_desenhado_admin.dart': [
        'tela-atalho-\$chave',
      ],
      'lib/main.dart': ['vade-em-alta-tela-dedicada'],
    };
    for (final entrada in esperado.entries) {
      final fonte = File(entrada.key).readAsStringSync();
      for (final trecho in entrada.value) {
        expect(fonte, contains(trecho), reason: '${entrada.key} $trecho');
      }
      expect(
        fonte,
        isNot(contains('abrirFolhaAtalhoAprendaAudioEstudos')),
        reason: '${entrada.key} sem folha de atalho',
      );
    }
    final biblioteca = File('lib/biblioteca.dart').readAsStringSync();
    expect(biblioteca, contains('PDF Personalizado'));
    expect(biblioteca, isNot(contains('_PainelAtalho')));
  });
}
