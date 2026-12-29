import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

// Regra 613, lote invisivel de acessibilidade e performance:
// todo IconButton tem tooltip para leitor de tela, animacao
// repetida para de verdade com reducao de movimento, imagem
// de rede decodifica no tamanho da tela e FutureBuilder nao
// cria futuro novo a cada reconstrucao.
List<String> _chamadas(String fonte, String nome) {
  final chamadas = <String>[];
  var inicio = 0;
  while (true) {
    final pos = fonte.indexOf('$nome(', inicio);
    if (pos < 0) break;
    var profundidade = 0;
    var fim = pos + nome.length;
    for (; fim < fonte.length; fim++) {
      if (fonte[fim] == '(') profundidade++;
      if (fonte[fim] == ')') {
        profundidade--;
        if (profundidade == 0) break;
      }
    }
    chamadas.add(fonte.substring(pos, fim + 1));
    inicio = fim + 1;
  }
  return chamadas;
}

void main() {
  final arquivos = Directory('lib')
      .listSync()
      .whereType<File>()
      .where((f) => f.path.endsWith('.dart'))
      .toList();

  test('regra 613 todo IconButton tem tooltip', () {
    final semTooltip = <String>[];
    for (final arquivo in arquivos) {
      final fonte = arquivo.readAsStringSync();
      for (final nome in ['IconButton', 'IconButton.filled']) {
        for (final chamada in _chamadas(fonte, nome)) {
          if (nome == 'IconButton' &&
              (chamada.startsWith('IconButton.filled(') ||
                  chamada.startsWith('IconButton.styleFrom('))) {
            continue;
          }
          if (!chamada.contains('tooltip:')) {
            semTooltip.add('${arquivo.path}: ${chamada.split('\n').first}');
          }
        }
      }
    }
    expect(semTooltip, isEmpty, reason: semTooltip.join('\n'));
  });

  test('regra 613 toda Image.network tem cacheWidth', () {
    final semCache = <String>[];
    for (final arquivo in arquivos) {
      final fonte = arquivo.readAsStringSync();
      for (final chamada in _chamadas(fonte, 'Image.network')) {
        if (!chamada.contains('cacheWidth')) semCache.add(arquivo.path);
      }
    }
    expect(semCache, isEmpty, reason: semCache.join('\n'));
  });

  test('regra 613 professor sem repeat sem guarda de movimento', () {
    final professor = File('lib/professor.dart').readAsStringSync();
    expect(professor.contains('..repeat('), isFalse);
    expect('disableAnimationsOf'.allMatches(professor).length,
        greaterThanOrEqualTo(3));
  });

  test('regra 613 futuro guardado fora do build', () {
    final remoto = File('lib/conteudo_remoto.dart').readAsStringSync();
    expect(remoto.contains('future: _futuro'), isTrue);
    final sumulas = File('lib/sumulas_audio.dart').readAsStringSync();
    // Regra 659: sumulas carrega no initState guardado, sem FutureBuilder
    // criando futuro novo a cada build.
    expect(sumulas.contains('unawaited(_carregarProgressoEstrutura())'),
        isTrue);
    expect(sumulas.contains('unawaited(_carregarProgressoLista())'), isTrue);
    expect(sumulas.contains('future:'), isFalse);
  });
}
