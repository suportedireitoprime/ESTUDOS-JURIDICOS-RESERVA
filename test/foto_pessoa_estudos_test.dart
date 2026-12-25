import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:estudos_juridicos_flutter/foto_pessoa_estudos.dart';

void main() {
  test('foto trocada vence foto do Google', () {
    expect(
      fotoPessoaQueVale(
        fotoPerfil: 'https://exemplo.com/minha.png',
        avatarMetadados: 'https://googleusercontent.com/foto',
        pictureMetadados: 'https://googleusercontent.com/outra',
      ),
      'https://exemplo.com/minha.png',
    );
    expect(
      fotoPessoaQueVale(fotoPerfil: '', avatarMetadados: 'g', pictureMetadados: 'p'),
      'g',
    );
    expect(fotoPessoaQueVale(), '');
  });

  testWidgets('sem foto mostra iniciais, nunca circulo vazio', (tester) async {
    await tester.pumpWidget(const MaterialApp(
      home: Scaffold(body: FotoPessoaEstudos(nome: 'WN7 Corporation')),
    ));
    expect(find.text('WC'), findsOneWidget);
  });

  testWidgets('foto quebrada cai para iniciais', (tester) async {
    await tester.pumpWidget(const MaterialApp(
      home: Scaffold(
        body: FotoPessoaEstudos(
          nome: 'Wesley Nunes',
          fotoUrl: 'https://invalido.exemplo/foto.png',
        ),
      ),
    ));
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('WN'), findsOneWidget);
  });
}
