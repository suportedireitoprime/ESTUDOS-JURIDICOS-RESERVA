import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

// Trava da regra 565, refatoracao aprofundada do Inicio em
// 2026-12-23: codigo morto provado fora, comportamento visual
// aprovado preservado, maestro dos carrosseis intacto.
void main() {
  test('personagens mortos fora, vivos preservados', () {
    final cena = File('lib/inicio_personagens.dart').readAsStringSync();
    expect(cena, isNot(contains('PersonagemSq3r2D')));
    expect(cena, isNot(contains('_Sq3rPainter')));
    expect(cena, isNot(contains('PersonagemAulasInterativas2D')));
    expect(cena, isNot(contains('_AulasInterativasPainter')));
    for (final vivo in [
      'PersonagemPilulas2D',
      'PersonagemAudioaulas2D',
      'PersonagemSumulas2D',
      'PersonagemLeiSeca2D',
      'PersonagemBiblioteca2D',
      'PersonagemChatJuridico2D',
      'PersonagemCornell2D',
      'PersonagemFeynman2D',
      'PersonagemComparativas2D',
      'PersonagemFluxogramas2D',
      'PersonagemResumos2D',
      'PersonagemMapasMentais2D',
    ]) {
      expect(cena, contains('class $vivo'), reason: vivo);
    }
  });

  test('busca geral sem import morto nem duplicado', () {
    final busca = File('lib/busca_geral_inicio.dart').readAsStringSync();
    final imports = RegExp(r"^import '[^']+'[^;]*;", multiLine: true)
        .allMatches(busca)
        .map((m) => m.group(0))
        .toList();
    expect(imports.toSet(), hasLength(imports.length),
        reason: 'import duplicado voltou');
    for (final morto in [
      "import 'inicio.dart';",
      "import 'secoes_inicio.dart';",
      "import 'login.dart';",
      "import 'onboarding.dart';",
      "import 'splash.dart';",
      "import 'formula_cp1a5.dart';",
      "import 'busca_universal.dart';",
    ]) {
      expect(busca, isNot(contains(morto)), reason: morto);
    }
  });

  test('inicio mantem secoes e maestro aprovados', () {
    final inicio = File('lib/inicio.dart').readAsStringSync();
    expect(inicio, contains('CarrosselAutomaticoInicioEstudos'));
    expect(inicio, contains('CarrosselInicioEstudos.aprenda'));
    expect(inicio, contains("TituloSecaoVacatio('Aprenda em áudio')"));
    expect(inicio, isNot(contains('respiroCardFerramentasEstudos')));
  });
}
