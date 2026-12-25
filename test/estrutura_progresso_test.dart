// Estrutura generica de progresso, ordem de Wesley em
// 2026-12-23: servico com reserva do aparelho sem sessao e
// folha de baixo para cima com busca, alternancia Todos,
// Concluidos e Favoritos, barra geral e do item, coracao e
// aguardando conteudo honesto.
import 'package:estudos_juridicos_flutter/estrutura_progresso.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('registrar e ler pela reserva, sem inventar', () async {
    expect(await ServicoEstruturaProgressoEstudos.ler('teste'), isEmpty);
    await ServicoEstruturaProgressoEstudos.registrar(
      'teste',
      'item-1',
      percentual: 40,
      favorito: true,
      abertura: true,
    );
    await ServicoEstruturaProgressoEstudos.registrar(
      'teste',
      'item-1',
      abertura: true,
    );
    final progresso = await ServicoEstruturaProgressoEstudos.ler('teste');
    expect(progresso.keys, ['item-1']);
    expect(progresso['item-1']!.percentual, 40);
    expect(progresso['item-1']!.concluida, isFalse);
    expect(progresso['item-1']!.favorito, isTrue);
    expect(progresso['item-1']!.aberturas, 2);
  });

  test('concluida fecha 100 e percentual limita em 0 a 100', () async {
    await ServicoEstruturaProgressoEstudos.registrar(
      'teste',
      'item-2',
      concluida: true,
    );
    await ServicoEstruturaProgressoEstudos.registrar(
      'teste',
      'item-3',
      percentual: 250,
    );
    final progresso = await ServicoEstruturaProgressoEstudos.ler('teste');
    expect(progresso['item-2']!.percentual, 100);
    expect(progresso['item-2']!.concluida, isTrue);
    expect(progresso['item-3']!.percentual, 100);
    expect(progresso['item-3']!.concluida, isTrue);
  });

  test('emAlta sem sessao devolve vazio honesto', () async {
    expect(await ServicoEstruturaProgressoEstudos.emAlta('teste'), isEmpty);
  });

  testWidgets('folha busca, filtra, favorita e so abre pronto', (tester) async {
    await ServicoEstruturaProgressoEstudos.registrar(
      'teste',
      'pronto-1',
      percentual: 100,
      concluida: true,
    );
    ItemEstruturaEstudos? aberto;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: FolhaEstruturaEstudos(
            titulo: 'Estrutura de teste',
            funcao: 'teste',
            itens: const [
              ItemEstruturaEstudos(
                funcao: 'teste',
                chave: 'pronto-1',
                titulo: 'Artigo pronto',
                subtitulo: 'Com conteudo',
                pronto: true,
              ),
              ItemEstruturaEstudos(
                funcao: 'teste',
                chave: 'espera-1',
                titulo: 'Artigo em espera',
                subtitulo: 'Sem conteudo ainda',
              ),
            ],
            onAbrir: (item) => aberto = item,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Estrutura de teste'), findsOneWidget);
    expect(find.text('1 de 2 concluídos'), findsOneWidget);
    expect(find.text('50%'), findsOneWidget);
    expect(find.text('Aguardando conteúdo'), findsOneWidget);
    expect(find.byKey(const Key('estrutura-geral-barra')), findsOneWidget);
    expect(find.byKey(const Key('estrutura-barra-pronto-1')), findsOneWidget);

    // Item aguardando nao abre.
    await tester.tap(find.byKey(const Key('estrutura-item-espera-1')));
    await tester.pumpAndSettle();
    expect(aberto, isNull);

    // Busca propria filtra pelo titulo, sem acento.
    await tester.enterText(find.byKey(const Key('estrutura-busca')), 'espera');
    await tester.pumpAndSettle();
    expect(find.text('Artigo em espera'), findsOneWidget);
    expect(find.text('Artigo pronto'), findsNothing);
    await tester.enterText(find.byKey(const Key('estrutura-busca')), '');
    await tester.pumpAndSettle();

    // Coracao favorita e a alternancia Favoritos mostra so ele.
    await tester.tap(find.byKey(const Key('estrutura-favorito-espera-1')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('estrutura-filtro-favoritos')));
    await tester.pumpAndSettle();
    expect(find.text('Artigo em espera'), findsOneWidget);
    expect(find.text('Artigo pronto'), findsNothing);
    final progresso = await ServicoEstruturaProgressoEstudos.ler('teste');
    expect(progresso['espera-1']!.favorito, isTrue);

    // Alternancia Concluidos mostra so o concluido, que abre
    // e registra a abertura.
    await tester.tap(find.byKey(const Key('estrutura-filtro-concluidos')));
    await tester.pumpAndSettle();
    expect(find.text('Artigo pronto'), findsOneWidget);
    expect(find.text('Artigo em espera'), findsNothing);
    await tester.tap(find.byKey(const Key('estrutura-item-pronto-1')));
    await tester.pumpAndSettle();
    expect(aberto?.chave, 'pronto-1');
    final depois = await ServicoEstruturaProgressoEstudos.ler('teste');
    expect(depois['pronto-1']!.aberturas, 1);
  });
}
