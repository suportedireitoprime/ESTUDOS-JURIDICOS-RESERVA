import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:estudos_juridicos_flutter/landing_page.dart';
import 'package:estudos_juridicos_flutter/login.dart';

// Landing 100% igual a do Vacatio (ordem de Mason em 2026-12-23):
// mesmos textos e secoes, so nome Estudos Juridicos, logo e planos
// do Estudos. Este teste trava os textos do Vacatio e a ausencia
// dos textos inventados da landing antiga.
void main() {
  testWidgets('landing mobile igual Vacatio, palavra rotativa e secoes', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    var iniciou = 0;
    var entrou = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: TelaLandingPageEstudos(
          onIniciarJornada: () => iniciou++,
          onEntrar: () => entrou++,
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.byKey(const ValueKey('landing-page')), findsOneWidget);
    expect(find.text('ESTUDOS JURÍDICOS'), findsWidgets);
    expect(find.text('VADE MECUM 2026'), findsOneWidget);
    expect(find.text('TODAS AS LEIS'), findsOneWidget);
    expect(find.text('DO BRASIL'), findsOneWidget);
    expect(find.text('COMENTADA'), findsOneWidget);
    expect(find.text('A BÍBLIA JURÍDICA DIGITAL'), findsOneWidget);
    expect(find.textContaining('juristas estudam aqui'), findsOneWidget);

    // Palavra rotativa troca a cada 2200ms, igual ao Vacatio.
    await tester.pump(const Duration(milliseconds: 2200));
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.text('NARRADA'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('landing-iniciar-jornada')));
    await tester.pump();
    expect(iniciou, 1);

    // Secoes e textos exatos do Vacatio, na ordem.
    for (final texto in const [
      '— Alunos ativos',
      '— Leis catalogadas',
      '— Radar legislativo',
      'VADE MECUM COMENTADO',
      'LEI SECA?',
      'NUNCA MAIS.',
      'Grifos coloridos com anotações salvas por artigo',
      'IA JURÍDICA',
      'SUA TUTORA',
      'BIBLIOTECA DIGITAL',
      'CLÁSSICOS DO DIREITO',
      'VIDEOAULAS + TRANSCRIÇÃO IA',
      'ASSISTE,',
      '+500 aulas indexadas',
      'PL 2338/2023',
      'Marco legal da IA',
      'NARRAÇÃO EM ÁUDIO',
      'OUÇA A LEI',
      'COMO FUNCIONA',
      'CONSULTE A LEI.',
      'ABRA QUALQUER LEI',
      'DEPOIMENTOS',
      'QUEM ESTUDA,',
      'RAFAELA M.',
      'PLANOS',
      'UM PREÇO',
      'PARA DOMINAR TUDO.',
      'RECOMENDADO',
      'DÚVIDAS FREQUENTES',
      'PERGUNTAS',
      'COMECE HOJE.',
      'CHEGUE LÁ.',
    ]) {
      expect(find.text(texto), findsWidgets, reason: texto);
    }

    // Planos do Estudos na estrutura do Vacatio.
    expect(find.text('R\$ 29,90'), findsOneWidget);
    expect(find.text('R\$ 99,90'), findsOneWidget);
    expect(find.text('R\$ 149,90'), findsOneWidget);
    expect(find.text('ASSINAR MENSAL'), findsOneWidget);
    expect(find.text('ASSINAR ANUAL'), findsOneWidget);
    expect(find.text('ASSINAR VITALÍCIO'), findsOneWidget);

    // Textos inventados da landing antiga nao voltam.
    for (final texto in const [
      'Feito para a sua fase',
      'Recursos para dominar o Direito',
      'Veja por dentro',
      'Estude no celular, continue no computador',
      'Você entra sabendo por onde começar',
      'Da matéria da faculdade à prova',
      'Antes de começar',
      'Já tenho conta',
      'Faculdade, OAB, concursos e advocacia',
      'Nenhuma função abre sem login',
    ]) {
      expect(find.text(texto), findsNothing, reason: texto);
    }

    // FAQ abre e fecha.
    await tester.scrollUntilVisible(
      find.text('A LEGISLAÇÃO FICA ATUALIZADA?'),
      700,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pump(const Duration(milliseconds: 400));
    await tester.tap(find.text('A LEGISLAÇÃO FICA ATUALIZADA?'));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.textContaining('Sincronizamos com o Planalto'), findsOneWidget);

    // Rodape igual ao Vacatio, Entrar chama onEntrar.
    await tester.scrollUntilVisible(
      find.byKey(const ValueKey('landing-rodape')),
      700,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Vade Mecum Jurídico · 2026'), findsOneWidget);
    expect(
      find.text('© 2026 Estudos Jurídicos · Todos os direitos reservados'),
      findsOneWidget,
    );
    await tester.ensureVisible(find.text('Entrar'));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.text('Entrar'));
    await tester.pump();
    expect(entrou, 1);

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('landing desktop igual Vacatio, nav e hero duplo', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1366, 768);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    var iniciou = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: TelaLandingPageEstudos(
          onIniciarJornada: () => iniciou++,
          onEntrar: () {},
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('EST. 2026'), findsOneWidget);
    expect(find.text('TODAS AS LEIS'), findsOneWidget);
    expect(find.text('COMENTADA'), findsOneWidget);
    expect(find.text('COMEÇAR AGORA'), findsOneWidget);
    expect(find.text('Ver como funciona'), findsOneWidget);
    expect(find.text('Recursos'), findsWidgets);
    expect(find.text('Como funciona'), findsOneWidget);
    expect(find.text('FAQ'), findsWidgets);
    expect(
      find.textContaining('juristas, estudantes e concurseiros'),
      findsOneWidget,
    );

    await tester.tap(find.text('COMEÇAR AGORA'));
    await tester.pump();
    expect(iniciou, 1);

    await tester.scrollUntilVisible(
      find.text('R\$ 99,90'),
      700,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('R\$ 29,90'), findsOneWidget);
    expect(find.text('R\$ 149,90'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('Iniciar jornada abre a folha de cadastro no celular', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      const MaterialApp(
        home: TelaLogin(cadastroInicial: true, abrirFormularioInicial: true),
      ),
    );
    await tester.pump(const Duration(milliseconds: 900));
    expect(find.text('Criar sua conta'), findsOneWidget);
    expect(find.textContaining('Termos de Uso'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('Ja tenho conta abre a folha de login no celular', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      const MaterialApp(home: TelaLogin(abrirFormularioInicial: true)),
    );
    await tester.pump(const Duration(milliseconds: 900));
    expect(find.text('Acesse sua conta'), findsOneWidget);
    expect(find.byType(TextField), findsNWidgets(2));
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
