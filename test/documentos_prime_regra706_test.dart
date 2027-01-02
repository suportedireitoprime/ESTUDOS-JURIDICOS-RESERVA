import 'dart:io';
import 'dart:typed_data';

import 'package:estudos_juridicos_flutter/catalogo_ferramentas.dart';
import 'package:estudos_juridicos_flutter/documentos_prime.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

class _ServicoFalso implements ServicoDocumentosPrime {
  @override
  Future<PaginaDocumentosPrime> listar({
    String? pastaId,
    String busca = '',
    String? pageToken,
  }) async {
    if (pastaId == null) {
      return const PaginaDocumentosPrime(itens: [
        ItemDocumentoPrime(
          id: 'peticoes',
          nome: '01 - Petições Iniciais',
          pasta: true,
        ),
        ItemDocumentoPrime(id: 'contratos', nome: 'Contratos', pasta: true),
      ]);
    }
    return const PaginaDocumentosPrime(itens: [
      ItemDocumentoPrime(id: 'civel', nome: '02 - Cível', pasta: true),
      ItemDocumentoPrime(
        id: 'doc1',
        nome: 'Petição de cobrança.docx',
        pasta: false,
        mime:
            'application/vnd.openxmlformats-officedocument.wordprocessingml.document',
        tamanho: 2048,
      ),
    ]);
  }

  @override
  Future<Uint8List> baixar(String id, {String? formato}) async =>
      Uint8List.fromList([37, 80, 68, 70]);
}

void main() {
  test('ajudantes iguais ao documentosTipos e a raiz do APP.PRIME', () {
    final estilo = estiloPastaDocumentos('01 - Petições Iniciais');
    expect(estilo.label, 'Petições Iniciais');
    expect(estilo.cor, const Color(0xFFD4A62A));
    expect(estiloPastaDocumentos('Contratos').cor, const Color(0xFF63C98F));
    expect(quantidadeModelosPasta('Petições'), '1.240');
    expect(quantidadeModelosPasta('Contratos'), '850');
    expect(quantidadeModelosPasta('Jurisprudência'), '+10.000');
    expect(quantidadeModelosPasta('Outros'), '+1.000');
    expect(formatarTamanhoDocumento(2048), '2 KB');
    expect(extensaoDocumento('modelo.docx', ''), 'DOCX');
    expect(nomeSemExtensaoDocumento('modelo.docx'), 'modelo');
  });

  test('entradas ligadas, rota, catalogo, buscas e Todas as funcoes', () {
    final item =
        catalogoFerramentas.singleWhere((f) => f.id == 'documentos');
    expect(item.label, 'Documentos Prontos');
    expect(item.labelCurto, 'Documentos');
    expect(item.desc, 'Petições, Contratos e mais');
    expect(item.cor, const Color(0xFFF59E0B));
    final main = File('lib/main.dart').readAsStringSync();
    expect(main, contains("'/documentos': TelaDocumentosPrime.new"));
    expect(main, contains("case 'documentos':"));
    expect(main, contains("case 'Documentos':"));
    expect(
      File('lib/busca_universal.dart').readAsStringSync(),
      contains("id: 'documentos'"),
    );
    expect(
      File('lib/busca_geral_inicio.dart').readAsStringSync(),
      contains("'Documentos Prontos'"),
    );
    expect(
      File('lib/tela_todas_funcoes.dart').readAsStringSync(),
      contains("'Documentos Prontos', '/documentos'"),
    );
    expect(
      File('lib/ferramentas.dart').readAsStringSync(),
      contains("'documentos': (_) => const TelaDocumentosPrime()"),
    );
    expect(
      File('lib/ferramentas_carrossel.dart').readAsStringSync(),
      contains("case 'documentos':"),
    );
    final fonte = File('lib/documentos_prime.dart').readAsStringSync();
    expect(fonte, contains('documentos-listar'));
    expect(fonte, contains('documentos_download'));
    // Regra 705: lista preguicosa, sem shrinkWrap novo.
    expect(fonte, isNot(contains('shrinkWrap')));
    expect(fonte, contains('ListView.builder'));
  });

  testWidgets('raiz, pasta e card de acoes iguais ao APP.PRIME',
      (tester) async {
    await tester.pumpWidget(
      MaterialApp(home: TelaDocumentosPrime(servico: _ServicoFalso())),
    );
    await tester.pumpAndSettle();
    expect(find.text('Documentos'), findsOneWidget);
    expect(find.text('Mais de 30 mil modelos prontos para uso'),
        findsOneWidget);
    expect(find.text('01 - Petições Iniciais'), findsOneWidget);
    expect(find.text('1.240 Modelos'), findsOneWidget);
    expect(find.text('850 Modelos'), findsOneWidget);

    await tester.tap(find.byKey(const Key('documentos-pasta-peticoes')));
    await tester.pumpAndSettle();
    expect(find.text('Petições Iniciais'), findsOneWidget);
    expect(find.text('1 subpastas · 1 modelos'), findsOneWidget);
    expect(find.text('Cível'), findsOneWidget);
    expect(find.text('Petição de cobrança'), findsOneWidget);
    expect(find.text('DOCX · 2 KB'), findsOneWidget);

    await tester.tap(find.byKey(const Key('documentos-arquivo-doc1')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('documentos-acao-ver')), findsOneWidget);
    expect(find.byKey(const Key('documentos-acao-word')), findsOneWidget);
    expect(find.byKey(const Key('documentos-acao-pdf')), findsOneWidget);
    expect(find.text('Ver'), findsOneWidget);
    expect(find.text('Word'), findsOneWidget);
    expect(find.text('PDF'), findsOneWidget);
  });

  testWidgets('busca da raiz filtra categoria e vazio e honesto',
      (tester) async {
    await tester.pumpWidget(
      MaterialApp(home: TelaDocumentosPrime(servico: _ServicoFalso())),
    );
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('documentos-busca-raiz')),
      'contrato',
    );
    await tester.pump();
    expect(find.text('Contratos'), findsOneWidget);
    expect(find.text('01 - Petições Iniciais'), findsNothing);
    await tester.enterText(
      find.byKey(const Key('documentos-busca-raiz')),
      'nadaaqui',
    );
    await tester.pump();
    expect(find.text('Nenhuma pasta encontrada'), findsOneWidget);
  });
}
