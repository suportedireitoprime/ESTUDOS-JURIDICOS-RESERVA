import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

String ler(String caminho) => File(caminho).readAsStringSync();

void main() {
  test('regra 691 selects sem coluna inexistente', () {
    expect(ler('lib/busca_geral_inicio.dart'), isNot(contains('habilidades')));
    expect(ler('lib/pessoal.dart'),
        isNot(contains('poster_url, categoria_juridica,')));
    expect(ler('lib/jurisprudencia_profunda.dart'),
        isNot(contains('tabela_nome.eq')));
    final videoaulas = ler('lib/videoaulas.dart');
    expect(videoaulas, isNot(contains("'tags': _tagsOpiniao")));
    expect(videoaulas, isNot(contains("'feedback': feedback,")));
  });

  test('regra 691 botoes mortos ligados', () {
    final estudos = ler('lib/estudos.dart');
    expect(estudos, contains('TelaVideoaulasDeferred'));
    expect(estudos, isNot(contains("id: 'videoaulas',\n        label: 'Videoaulas',\n        icone: Icons.videocam_outlined,\n        cor: const Color(0xFFEF4444),\n        onTap: null")));
    expect(ler('lib/horus.dart'), isNot(contains('onPressed: () {}')));
  });

  test('regra 691 onboarding sem Record generico', () {
    final onboarding = ler('lib/onboarding.dart');
    expect(onboarding, isNot(contains('leituras[0].prova')));
    expect(onboarding, contains('final perfil = await leituraPerfil;'));
  });
}
