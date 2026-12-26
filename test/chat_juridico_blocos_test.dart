import 'package:estudos_juridicos_flutter/chat_juridico.dart';
import 'package:estudos_juridicos_flutter/chat_praticar.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('regra 541 markdown sem negrito e tabela cabe no celular',
      (tester) async {
    tester.view.physicalSize = const Size(360, 740);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(const MaterialApp(
      home: Scaffold(
        body: SingleChildScrollView(
          child: MarkdownSimplesVacatio(
            '## 1. Resposta direta\n'
            'Texto com **art. 422 do Código Civil** sem negrito.\n\n'
            '## Tabela\n'
            '| Figura | O que é | Exemplo comprido para quebrar de linha |\n'
            '| --- | --- | --- |\n'
            '| Boa-fé objetiva | Regra de conduta | Contrato cumprido com lealdade e cooperação entre as partes |\n',
          ),
        ),
      ),
    ));
    expect(find.text('Resposta direta'), findsOneWidget);
    expect(find.byIcon(Icons.bolt_outlined), findsOneWidget);
    expect(find.byIcon(Icons.table_chart_outlined), findsOneWidget);
    expect(tester.takeException(), isNull);
    for (final elemento in find.byType(SelectableText).evaluate()) {
      final widget = elemento.widget as SelectableText;
      final span = widget.textSpan;
      if (span == null) continue;
      span.visitChildren((filho) {
        if (filho is TextSpan) {
          expect(filho.style?.fontWeight, isNot(FontWeight.w600));
          expect(filho.style?.fontWeight, isNot(FontWeight.w700));
          // Titulo e destaque real, regra 478: w800 so no titulo.
          if (filho.text != 'Resposta direta' &&
              filho.text != 'Tabela') {
            expect(filho.style?.fontWeight, isNot(FontWeight.w800));
          }
        }
        return true;
      });
    }
  });

  testWidgets('regra 541 topo sem chavinha e fontes em folha',
      (tester) async {
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(MaterialApp(
      home: TelaChatJuridico(
        verificarAcesso: () async =>
            const AcessoChatJuridico(logado: true, premium: true),
        enviarMensagem: (historico, analise) async {
          expect(analise, isTrue);
          return const RespostaChatJuridico(
            '## Resposta direta\nVale o art. 422 do Código Civil.',
          );
        },
      ),
    ));
    await tester.pump();
    expect(find.byKey(const Key('chat-analise-tempo-real-selo')),
        findsOneWidget);
    expect(find.byType(Switch), findsNothing);
    expect(
      tester.getTopLeft(find.byKey(const Key('chat-juridico-voltar'))).dx,
      lessThan(tester
          .getTopLeft(find.byKey(const Key('chat-analise-tempo-real-selo')))
          .dx),
    );
    await tester.enterText(find.byType(TextField).last, 'O que é boa-fé?');
    await tester.pump();
    await tester.tap(find.byKey(const Key('chat-juridico-enviar')));
    for (var i = 0; i < 30; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(find.textContaining('Fontes usadas'), findsOneWidget);
    await tester.tap(find.textContaining('Fontes usadas'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Fontes usadas'), findsWidgets);
    expect(find.textContaining('base legal citada'), findsOneWidget);
    expect(find.textContaining('art. 422'), findsWidgets);
  });

  testWidgets('regra 563 fontes e praticar lado a lado geram sessao',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(MaterialApp(
      home: TelaChatJuridico(
        verificarAcesso: () async =>
            const AcessoChatJuridico(logado: true, premium: true),
        enviarMensagem: (historico, analise) async =>
            const RespostaChatJuridico(
          '## Resposta direta\nVale o art. 422 do Código Civil.',
        ),
        gerarPratica: ({
          required tema,
          required questoes,
          required flashcards,
          required quantidade,
          required dificuldade,
        }) async {
          expect(tema.toLowerCase(), contains('boa'));
          expect(questoes, isTrue);
          expect(flashcards, isTrue);
          return const [
            ItemPraticaChat(
              id: 'q1',
              tipo: 'questao',
              pergunta: 'A boa-fé objetiva exige?',
              alternativas: ['Lealdade', 'Silêncio absoluto'],
              gabarito: 0,
              explicacao: 'Exige lealdade e cooperação.',
            ),
            ItemPraticaChat(
              id: 'f1',
              tipo: 'flashcard',
              pergunta: 'O que é boa-fé objetiva?',
              resposta: 'Padrão de conduta leal.',
            ),
          ];
        },
      ),
    ));
    await tester.pump();
    await tester.enterText(find.byType(TextField).last, 'O que é boa-fé objetiva?');
    await tester.pump();
    await tester.tap(find.byKey(const Key('chat-juridico-enviar')));
    for (var i = 0; i < 30; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(find.textContaining('Fontes usadas'), findsOneWidget);
    expect(find.byKey(const Key('chat-praticar')), findsOneWidget);
    expect(find.textContaining('audioaula'), findsNothing);
    expect(
      tester.getTopLeft(find.textContaining('Fontes usadas')).dy,
      closeTo(tester.getTopLeft(find.byKey(const Key('chat-praticar'))).dy, 24),
    );
    await tester.tap(find.byKey(const Key('chat-praticar')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Praticar este tema'), findsOneWidget);
    expect(find.text('Questões e flashcards'), findsOneWidget);
    await tester.tap(find.byKey(const Key('chat-praticar-gerar')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.textContaining('2 itens'), findsOneWidget);
    expect(find.textContaining('A boa-fé objetiva exige'), findsOneWidget);
  });

  test('regra 563 tema e termos da pratica', () {
    expect(temaPraticaChatJuridico('O que é boa-fé objetiva?', ''),
        'boa-fé objetiva');
    expect(termosPraticaChatJuridico('boa-fé objetiva'),
        containsAll(['boa', 'fe', 'objetiva']));
  });

  testWidgets('regra 592 fonte da resposta um numero maior e responsiva',
      (tester) async {
    tester.view.physicalSize = const Size(360, 740);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(MaterialApp(
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(
          textScaler: const TextScaler.linear(1.6),
          boldText: true,
        ),
        child: child!,
      ),
      home: const Scaffold(
        body: SingleChildScrollView(
          child: MarkdownSimplesVacatio(
            '# Titulo principal\n'
            '## Subtitulo da resposta\n'
            'Corpo com **destaque** e `codigo` na mesma linha.\n'
            '- Item da lista\n'
            '1. Item numerado\n\n'
            '| Figura | Regra | Exemplo |\n'
            '| --- | --- | --- |\n'
            '| Boa-fe | Lealdade | Contrato cooperativo |\n\n'
            '```\nart. 422\n```',
          ),
        ),
      ),
    ));
    await tester.pump();

    TextStyle? estiloDe(String trecho) {
      final finder = find.ancestor(
        of: find.textContaining(trecho, findRichText: true),
        matching: find.byType(SelectableText),
      );
      return tester.widget<SelectableText>(finder.first).style;
    }

    expect(tamanhoFonteCorpoRespostaChatJuridico, 16);
    expect(tamanhoFonteTituloRespostaChatJuridico, 19);
    expect(tamanhoFonteSubtituloRespostaChatJuridico, 17);
    expect(tamanhoFonteTabelaRespostaChatJuridico, 14);
    expect(tamanhoFonteCodigoRespostaChatJuridico, 14);
    expect(estiloDe('Titulo principal')?.fontSize, 19);
    expect(estiloDe('Subtitulo da resposta')?.fontSize, 17);
    expect(estiloDe('Corpo com')?.fontSize, 16);
    expect(estiloDe('Figura')?.fontSize, 14);
    expect(estiloDe('Contrato cooperativo')?.fontSize, 14);
    expect(estiloDe('art. 422')?.fontSize, 14);
    // Titulo e destaque real w800, corpo segue w400.
    expect(estiloDe('Titulo principal')?.fontWeight, FontWeight.w800);
    expect(estiloDe('Subtitulo da resposta')?.fontWeight, FontWeight.w800);
    for (final trecho in const [
      'Corpo com',
      'Figura',
      'Contrato cooperativo',
      'art. 422',
    ]) {
      expect(estiloDe(trecho)?.fontWeight, FontWeight.w400);
    }
    final marcador = tester.widget<Text>(find.text('•'));
    expect(marcador.style?.fontSize, 16);
    expect(marcador.style?.fontWeight, FontWeight.w400);
    final caixaMarcador = tester.widget<SizedBox>(find.ancestor(
      of: find.text('•'),
      matching: find.byType(SizedBox),
    ));
    expect(caixaMarcador.width, closeTo(38.4, .01));
    final rolagemTabela = tester.widgetList<SingleChildScrollView>(
      find.ancestor(
        of: find.byType(Table),
        matching: find.byType(SingleChildScrollView),
      ),
    );
    expect(
      rolagemTabela.where((rolagem) =>
          rolagem.scrollDirection == Axis.horizontal),
      hasLength(1),
    );
    expect(tester.takeException(), isNull);
  });
}
