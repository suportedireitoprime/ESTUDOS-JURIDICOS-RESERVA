import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

// Trava das regras 94 e 176 de Mason, 2026-12-19: fundo global
// no cinza bem escuro 0xFF181819 amostrado do print dele. Preto so
// onde nao e fundo de pagina: camera, video, sombra, veu, texto
// sobre fundo claro, gradiente de capa e busca preta pedida.
void main() {
  test('token global e superficies sao cinza escuro, nunca preto', () {
    final tema = File('lib/tema_estudos.dart').readAsStringSync();
    expect(tema, contains('const corFundo = Color(0xFF181819);'));
    expect(tema, contains('const corCard = Color(0xFF2E3036);'));
    expect(tema, contains('const corCardEscuro = Color(0xFF2E3036);'));
    final main = File('lib/main.dart').readAsStringSync();
    expect(main, contains('scaffoldBackgroundColor: corFundo'));
    expect(main, contains('backgroundColor: corCardEscuro'));
  });

  test('toda constante local de fundo vale o cinza global', () {
    final constante = RegExp(
      r'const (_fundo|corFundo\w*) = (Color\(0xFF[0-9A-Fa-f]{6}\)|corFundo|corSuperficieLista);',
    );
    // Duas constantes nomeadas nao sao fundo de pagina: o botao do
    // catalogo usa a superficie corCard para se destacar da pagina
    // e o fundo do Praticar e o cinza proprio das areas de
    // Questoes e Flashcards. Qualquer outra constante fora do
    // cinza global continua errada, e estas duas so valem com o
    // valor exato conferido abaixo.
    const permitidas = {
      'const corFundoPraticar = corSuperficieLista;',
      'const corFundoBotaoCatalogoAreaVacatio = Color(0xFF2E3036);',
    };
    final achadasPermitidas = <String>{};
    final erradas = <String>[];
    var total = 0;
    for (final entidade
        in Directory('lib').listSync(recursive: true, followLinks: false)) {
      if (entidade is! File || !entidade.path.endsWith('.dart')) continue;
      final texto = entidade.readAsStringSync();
      for (final achado in constante.allMatches(texto)) {
        total++;
        final valor = achado.group(2)!;
        if (permitidas.contains(achado.group(0))) {
          achadasPermitidas.add(achado.group(0)!);
        } else if (valor != 'Color(0xFF181819)' && valor != 'corFundo' && valor != 'corSuperficieLista') {
          erradas.add('${entidade.path}: ${achado.group(0)}');
        }
      }
    }
    expect(total, greaterThanOrEqualTo(30),
        reason: 'a varredura precisa achar as constantes de fundo');
    expect(erradas, isEmpty,
        reason: 'Fundo de pagina fora do cinza global: $erradas');
    expect(achadasPermitidas, permitidas,
        reason: 'as duas constantes nomeadas existem com o valor '
            'exato, sem virar brecha para outra cor');
  });

  test('nenhum fundo de pagina direto nasce preto ou quase preto', () {
    final proibidos = <String>[];
    final padrao = RegExp(
      r'backgroundColor: (Colors\.black,|const Color\(0xFF'
      r'(09090B|0B0B0D|0B0B0F|0C0F12|0A0A0A|0A0A0D|0A0B10|0D0D0D|'
      r'0E0E0C|0B0508)\))',
    );
    // Unica excecao: a camera do Chat Juridico, que nao e fundo de
    // pagina e sim o visor da camera.
    const excecoes = {'lib/chat_juridico.dart'};
    for (final entidade
        in Directory('lib').listSync(recursive: true, followLinks: false)) {
      if (entidade is! File || !entidade.path.endsWith('.dart')) continue;
      final caminho = entidade.path.replaceAll('\\', '/');
      if (excecoes.contains(caminho)) continue;
      final texto = entidade.readAsStringSync();
      for (final achado in padrao.allMatches(texto)) {
        proibidos.add('$caminho: ${achado.group(0)}');
      }
    }
    expect(proibidos, isEmpty,
        reason: 'Fundo preto direto em pagina: $proibidos');
  });
}
