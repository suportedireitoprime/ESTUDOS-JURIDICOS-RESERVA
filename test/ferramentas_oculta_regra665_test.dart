import 'dart:io';

import 'package:estudos_juridicos_flutter/catalogo_ferramentas.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('regra 665 Ferramentas escondida da interface, viva por dentro', () {
    expect(ferramentasVisivelEstudos, isFalse);
    expect(catalogoFerramentas.length, 8);
    String ler(String p) => File(p).readAsStringSync();
    expect(ler('lib/desktop_vacatio.dart'),
        isNot(contains("'Ferramentas', Icons.build_outlined")));
    expect(ler('lib/main.dart'),
        isNot(contains('child: const FerramentasVacatio()')));
    expect(ler('lib/busca_universal.dart'),
        isNot(contains("titulo: 'Ferramentas'")));
    expect(ler('lib/busca_geral_inicio.dart'),
        isNot(contains("'Ferramentas',\n        'Todas as funções")));
    expect(ler('lib/tela_todas_funcoes.dart'),
        isNot(contains("'Ferramentas'")));
    expect(ler('lib/tutoriais.dart'), isNot(contains('Usar as Ferramentas')));
    expect(ler('lib/tutoriais.dart'),
        isNot(contains('Ferramentas e os três boletins')));
    // Rota interna preservada para voltar quando Wesley mandar.
    expect(ler('lib/main.dart'), contains("'/ferramentas':"));
  });
}
