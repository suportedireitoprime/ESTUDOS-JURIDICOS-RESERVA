import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Direito Desenhado mancha, esquerda, um voltar e inicio sem capa', () {
    const aulas = [
      'artigo-1-cp',
      'artigo-2-cp',
      'artigo-5-cp',
      'penal-nocoes-gerais-aula-1',
      'penal-nocoes-gerais-aula-2',
      'penal-nocoes-gerais-aula-3',
      'penal-nocoes-gerais-aula-4',
      'penal-nocoes-gerais-aula-5',
      'penal-nocoes-gerais-aula-6',
      'penal-nocoes-gerais-aula-7',
      'penal-nocoes-gerais-aula-8',
      'penal-nocoes-gerais-aula-9',
      'penal-nocoes-gerais-aula-10',
    ];
    for (final aula in aulas) {
      final html =
          File('assets/direito-desenhado/$aula/index.html').readAsStringSync();
      expect(html, contains('Mancha propria atras da imagem vazada'));
      expect(html, contains('--grid-major:calc(var(--grid-cell)*5)'));
      expect(html, contains('text-align:left'));
      expect(html, contains('clip-path:inset(-48% 112% -48% -14%)'));
      expect(html, contains('font-size:clamp(33px,8.4vw,44px)'));
      expect(html, contains('Fundo novo do capitulo'));
      expect(html, contains('Retomar a aula'));
      expect(html, isNot(contains('Voltar para a aula')));
      expect(html, contains('#cover.gone{display:none!important}'));
      expect(html, contains('coverEl.classList.add("gone")'));
    }
    for (final tela in [
      'lib/direito_desenhado_admin.dart',
      'lib/direito_desenhado_artigo5.dart',
      'lib/direito_desenhado_artigos12.dart',
    ]) {
      final dart = File(tela).readAsStringSync();
      expect(dart, contains('body: Column'));
      expect(dart, isNot(contains('body: Stack')));
      // Voltar pelo componente comum, sem tooltip solto.
      expect(dart, isNot(contains("tooltip: 'Voltar'")));
      expect(
        'leadingBotaoVoltarEstudos('.allMatches(dart).length +
            'BotaoVoltarEstudos('.allMatches(dart).length,
        greaterThan(0),
      );
    }
  });
}
