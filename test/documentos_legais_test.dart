import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import '../lib/documentos_legais.dart';
import '../lib/precos_planos_estudos.dart';

// Trava regra 485: Termos e Privacidade proprios do Direito
// Prime em todos os lugares, precos de fonte unica conferida
// com o backend Estudos.
void main() {
  test('documentos sao do Estudos Juridicos, Direito Prime', () {
    final termos =
        secoesTermosEstudos.map((s) => '${s.titulo} ${s.texto}').join(' ');
    final privacidade =
        secoesPrivacidadeEstudos.map((s) => '${s.titulo} ${s.texto}').join(' ');
    expect(termos, contains('Estudos Jurídicos'));
    expect(termos, contains('Direito Prime'));
    expect(privacidade, contains('Estudos Jurídicos'));
    expect(privacidade, contains('Direito Prime'));
    expect(termos.toLowerCase(), isNot(contains('vacatio')));
    expect(privacidade.toLowerCase(), isNot(contains('vacatio')));
    expect(termos, contains(precoMensalTextoEstudos));
    expect(termos, contains(precoAnualTextoEstudos));
    expect(termos, contains(precoVitalicioTextoEstudos));
  });

  test('nenhum lugar abre legal ou suporte do outro produto', () {
    for (final caminho in [
      'lib/login.dart',
      'lib/suporte_sobre.dart',
      'lib/conta_planos.dart',
      'lib/horus.dart',
      'lib/conta_comum.dart',
      'lib/tela_lei_aberta.dart',
      'web/index.html',
    ]) {
      final fonte = File(caminho).readAsStringSync();
      expect(fonte, isNot(contains('vacatio.com.br/\$kind')),
          reason: caminho);
      expect(fonte, isNot(contains('suporte.vacatio@gmail.com')),
          reason: caminho);
    }
    expect(File('lib/login.dart').readAsStringSync(),
        contains("pushNamed('/\$kind')"));
    expect(File('lib/suporte_sobre.dart').readAsStringSync(),
        contains("pushNamed('/\$kind')"));
    final landing = File('lib/landing_page.dart').readAsStringSync();
    expect(landing, contains("texto: 'Termos de Uso'"));
    expect(landing, contains("texto: 'Privacidade'"));
    final main = File('lib/main.dart').readAsStringSync();
    expect(main, contains("nome == '/termos'"));
    expect(main, contains('TelaDocumentoLegalDeferred'));
    final todas = File('lib/tela_todas_funcoes.dart').readAsStringSync();
    expect(todas, contains("TelaDocumentoLegalDeferred(tipo: 'termos')"));
    expect(todas, contains("TelaDocumentoLegalDeferred(tipo: 'privacidade')"));
  });

  test('precos batem com backend Estudos conferido', () {
    expect(valoresPlanosEstudos, {
      'mensal': 29.90,
      'anual': 99.90,
      'vitalicio': 149.90,
    });
    for (final caminho in [
      'lib/landing_page.dart',
      'lib/conta.dart',
      'lib/conta_planos.dart',
      'lib/checkout_vacatio.dart',
    ]) {
      final fonte = File(caminho).readAsStringSync();
      expect(fonte, contains('precos_planos_estudos.dart'), reason: caminho);
    }
    expect(File('lib/checkout_vacatio.dart').readAsStringSync(),
        contains('valoresPlanosVacatio = valoresPlanosEstudos'));
  });

  test('regra 495 Apple mesmo preco Android sem residuo', () {
    // Ordem de Wesley em 2026-12-23: tirar o residuo Apple de
    // 249,90 e 12x 24,90, os tres planos valem igual no Android,
    // na Apple, na Play, no Asaas e na web, fonte unica.
    final arquivos = Directory('lib')
        .listSync(recursive: true)
        .whereType<File>()
        .where((f) => f.path.endsWith('.dart'));
    for (final arquivo in arquivos) {
      final fonte = arquivo.readAsStringSync();
      expect(fonte, isNot(contains('249,90')), reason: arquivo.path);
      expect(fonte, isNot(contains('24,90')), reason: arquivo.path);
    }
    final contaPlanos = File('lib/conta_planos.dart').readAsStringSync();
    expect(contaPlanos, contains('precoMensalTextoEstudos'));
    expect(contaPlanos, contains('precoAnualTextoEstudos'));
    expect(contaPlanos, contains('precoVitalicioTextoEstudos'));
    expect(contaPlanos,
        isNot(contains('origem != OrigemAssinatura.apple')));
  });
}
