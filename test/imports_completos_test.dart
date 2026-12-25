import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

// Regra 473: nenhum import relativo pode apontar para arquivo
// que nao existe, em lib e em test. Foi assim que o preview do
// PC quebrou com biblioteca_modelo, audiobook_catalogo_obras,
// audiobook_legenda_srt, audiobooks_conta, player_modelos,
// transcricao_modelos e notificacoes_modelo faltando.
void main() {
  test('regra 473 imports relativos existem em lib e test', () {
    final faltando = <String>[];
    // So diretiva de verdade, no inicio da linha: texto de
    // teste citando import dentro de contains nao e import e
    // apontava arquivo vizinho inexistente (build 173.7).
    final padrao =
        RegExp(r"^[ \t]*(?:import|export|part)\s+'([^']+)'", multiLine: true);
    for (final pasta in ['lib', 'test']) {
      for (final entidade in Directory(pasta).listSync(recursive: true)) {
        if (entidade is! File || !entidade.path.endsWith('.dart')) continue;
        for (final achado in padrao.allMatches(entidade.readAsStringSync())) {
          final imp = achado.group(1)!;
          if (imp.startsWith('dart:') || imp.startsWith('package:')) continue;
          final alvo = File(
            '${entidade.parent.path}${Platform.pathSeparator}$imp',
          );
          if (!alvo.existsSync()) {
            faltando.add('${entidade.path} importa $imp');
          }
        }
      }
    }
    expect(faltando, isEmpty, reason: faltando.join('\n'));
  });
}
