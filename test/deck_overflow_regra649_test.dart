// Trava regra 649: card Leis Penais Especiais das Licoes
// estourava 3 pixels embaixo no Galaxy, titulo em 2 linhas,
// subtitulo, barra, detalhe e acao nao cabiam em 196.
// O deck e unico de Licoes, Flashcards e Questoes, entao a
// trava monta os piores casos dos tres irmaos na altura real.
import 'package:estudos_juridicos_flutter/praticar_padrao_estudos.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  for (final escala in [1.0, 1.3]) {
    testWidgets('deck sem overflow regra 649 fonte $escala', (tester) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        MaterialApp(
          home: MediaQuery(
            data: MediaQueryData(textScaler: TextScaler.linear(escala)),
            child: Scaffold(
              body: Builder(
                builder: (context) => SizedBox(
                  height: alturaDeckPraticarEstudos(context),
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                    children: [
                      DeckCategoriaPraticarEstudos(
                        titulo: 'Leis Penais Especiais',
                        sub: '1029 lições · 24 leis',
                        detalhe: '0 concluídas',
                        fracao: 0,
                        cores: const [Color(0xFFE11D48), Color(0xFF881337)],
                        icone: Icons.gavel_outlined,
                        rotuloAcao: 'Escolher lei',
                        onTap: () {},
                      ),
                      DeckCategoriaPraticarEstudos(
                        titulo: 'Leis Penais Especiais',
                        sub: '12345 flashcards',
                        fracao: 0,
                        cores: const [Color(0xFFE11D48), Color(0xFF881337)],
                        icone: Icons.gavel_outlined,
                        rotuloAcao: 'Escolher tema',
                        onTap: () {},
                      ),
                      DeckCategoriaPraticarEstudos(
                        titulo: 'Leis Penais Especiais',
                        sub: '12345 questões',
                        detalhe: 'Sem respostas ainda',
                        fracao: 0,
                        cores: const [Color(0xFFBE123C), Color(0xFF4C0519)],
                        icone: Icons.menu_book_outlined,
                        rotuloAcao: 'Escolher lei',
                        onTap: () {},
                      ),
                    ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      expect(tester.takeException(), isNull);
      expect(find.text('0 concluídas'), findsOneWidget);
      expect(find.text('Escolher lei'), findsNWidgets(2));
    });
  }
}
