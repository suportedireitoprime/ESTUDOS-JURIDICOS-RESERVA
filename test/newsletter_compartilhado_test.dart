import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:estudos_juridicos_flutter/compartilhado.dart';
import 'package:estudos_juridicos_flutter/main.dart' show TelaBuscaLeis;
import 'package:estudos_juridicos_flutter/newsletter.dart';
import 'package:estudos_juridicos_flutter/tela_busca_leis.dart';

void main() {
  test('preferencias padrao e leitura iguais ao real', () {
    const padrao = PreferenciasNewsletter();
    expect(padrao.noticias, isTrue);
    expect(padrao.leisDoDia, isTrue);
    expect(padrao.radarLegislativo, isTrue);
    expect(padrao.leisMonitoradas, isEmpty);
    expect(PreferenciasNewsletter.fromJson(null).noticias, isTrue);

    final lidas = PreferenciasNewsletter.fromJson({
      'noticias': false,
      'leis_do_dia': true,
      // radar_legislativo ausente conta como desligado, igual ao real.
      'leis_monitoradas': ['CP_CODIGO_PENAL', 'cf'],
    });
    expect(lidas.noticias, isFalse);
    expect(lidas.leisDoDia, isTrue);
    expect(lidas.radarLegislativo, isFalse);
    expect(lidas.leisMonitoradas, ['CP_CODIGO_PENAL', 'cf']);
    expect(lidas.toJson(), {
      'noticias': false,
      'leis_do_dia': true,
      'radar_legislativo': false,
      'leis_monitoradas': ['CP_CODIGO_PENAL', 'cf'],
    });

    final alternadas = lidas.alternarLei('cf').alternarLei('CC_CODIGO_CIVIL');
    expect(alternadas.leisMonitoradas, ['CP_CODIGO_PENAL', 'CC_CODIGO_CIVIL']);
  });

  test('leis monitoradas saem do catalogo completo de 138', () {
    expect(leisPrincipaisNewsletter.length, 25);
    expect(leisEspeciaisNewsletter.length, 113);
    expect(leisPrincipaisNewsletter.first.sigla, 'CF/88');
    expect(leisPrincipaisNewsletter.first.tabela, 'cf');
    expect(
      leisPrincipaisNewsletter.every(
        (l) => l.tipo == 'constituicao' || l.tipo == 'codigo',
      ),
      isTrue,
    );
    expect(leisEspeciaisNewsletter.any((l) => l.sigla == 'ECA'), isTrue);
  });

  testWidgets('newsletter mobile igual ao real e salva no mesmo formato', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    String? idSalvo;
    String? emailSalvo;
    bool? ativoSalvo;
    PreferenciasNewsletter? prefsSalvas;

    await tester.pumpWidget(
      MaterialApp(
        home: TelaNewsletterVacatio(
          carregar: () async => const AssinaturaNewsletter(
            id: 'assinatura-1',
            ativo: true,
            email: 'mason@exemplo.com',
            preferencias: PreferenciasNewsletter(
              noticias: false,
              leisMonitoradas: ['CP_CODIGO_PENAL'],
            ),
          ),
          salvar:
              ({
                String? id,
                required String email,
                required bool ativo,
                required PreferenciasNewsletter preferencias,
              }) async {
                idSalvo = id;
                emailSalvo = email;
                ativoSalvo = ativo;
                prefsSalvas = preferencias;
              },
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.text('Newsletter Diário'), findsOneWidget);
    expect(
      find.text('Receba um resumo jurídico no seu e-mail todo dia'),
      findsOneWidget,
    );
    expect(find.text('Newsletter Ativo'), findsOneWidget);
    expect(find.text('Receber e-mail diário às 7h'), findsOneWidget);
    expect(find.text('E-mail de envio'), findsOneWidget);
    expect(find.text('mason@exemplo.com'), findsOneWidget);
    expect(find.text('Tópicos do Newsletter'), findsOneWidget);
    expect(find.text('Notícias Jurídicas'), findsOneWidget);
    expect(find.text('Leis do Dia'), findsOneWidget);
    expect(find.text('Radar Legislativo'), findsOneWidget);

    // Liga Noticias, que veio desligada da assinatura.
    await tester.tap(find.text('Notícias Jurídicas'));
    await tester.pump();

    await tester.drag(find.byType(ListView), const Offset(0, -700));
    await tester.pump();
    expect(find.text('Leis Monitoradas'), findsOneWidget);
    expect(find.text('CF/88'), findsOneWidget);
    expect(find.text('CP'), findsOneWidget);

    // Estatutos e leis especiais ficam atras do details do real.
    expect(find.text('ECA'), findsNothing);
    await tester.ensureVisible(find.text('Ver Estatutos e Leis Especiais ▸'));
    await tester.pump();
    await tester.tap(find.text('Ver Estatutos e Leis Especiais ▸'));
    await tester.pump();
    await tester.drag(find.byType(ListView), const Offset(0, -500));
    await tester.pump();
    expect(find.text('ECA'), findsOneWidget);
    await tester.tap(find.text('ECA'));
    await tester.pump();

    await tester.ensureVisible(find.text('Salvar Preferências'));
    await tester.pump();
    await tester.tap(find.text('Salvar Preferências'));
    await tester.pump(const Duration(milliseconds: 100));

    expect(idSalvo, 'assinatura-1');
    expect(emailSalvo, 'mason@exemplo.com');
    expect(ativoSalvo, isTrue);
    expect(prefsSalvas?.noticias, isTrue);
    expect(prefsSalvas?.leisMonitoradas, [
      'CP_CODIGO_PENAL',
      'ECA_ESTATUTO_CRIANCA_ADOLESCENTE',
    ]);
    expect(find.text('Newsletter ativado!'), findsOneWidget);
  });

  testWidgets('newsletter sem e-mail nao salva, igual ao real', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    var salvou = false;
    await tester.pumpWidget(
      MaterialApp(
        home: TelaNewsletterVacatio(
          emailInicial: '',
          carregar: () async => null,
          salvar:
              ({
                String? id,
                required String email,
                required bool ativo,
                required PreferenciasNewsletter preferencias,
              }) async {
                salvou = true;
              },
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 100));
    await tester.ensureVisible(find.text('Salvar Preferências'));
    await tester.pump();
    await tester.tap(find.text('Salvar Preferências'));
    await tester.pump();
    expect(salvou, isFalse);
  });

  testWidgets('compartilhado vazio igual ao real', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: TelaCompartilhadoVacatio()),
    );
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('Compartilhado'), findsOneWidget);
    expect(find.text('Nenhum conteúdo recebido.'), findsOneWidget);
    expect(
      find.text(
        'Selecione um texto em outro app e escolha "Estudos Jurídicos" no menu de compartilhar.',
      ),
      findsOneWidget,
    );
    expect(find.text('Buscar nas leis'), findsNothing);
  });

  testWidgets('compartilhado com texto e url, acoes com corte do real', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, (call) async {
          return null;
        });
    addTearDown(
      () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, null),
    );

    final texto = 'a' * 600;
    String? busca;
    String? pergunta;
    await tester.pumpWidget(
      MaterialApp(
        home: TelaCompartilhadoVacatio(
          texto: texto,
          url: 'https://exemplo.com/noticia',
          onBuscar: (v) => busca = v,
          onPerguntar: (v) => pergunta = v,
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.text('CONTEÚDO RECEBIDO'), findsOneWidget);
    expect(find.text('https://exemplo.com/noticia'), findsOneWidget);
    expect(find.text('Buscar nas leis'), findsOneWidget);
    expect(find.text('Encontre artigos relacionados'), findsOneWidget);
    expect(find.text('Perguntar à IA'), findsOneWidget);
    expect(find.text('Análise jurídica com IA'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.content_copy_outlined));
    await tester.pump();
    expect(find.byIcon(Icons.check), findsOneWidget);

    await tester.ensureVisible(find.text('Buscar nas leis'));
    await tester.pump();
    await tester.tap(find.text('Buscar nas leis'));
    await tester.pump();
    expect(busca?.length, 300);

    await tester.ensureVisible(find.text('Perguntar à IA'));
    await tester.pump();
    await tester.tap(find.text('Perguntar à IA'));
    await tester.pump();
    expect(pergunta?.length, 500);
  });

  testWidgets('compartilhado desktop acoes lado a lado', (tester) async {
    tester.view.physicalSize = const Size(1366, 768);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      const MaterialApp(
        home: TelaCompartilhadoVacatio(texto: 'Art. 121 do Código Penal'),
      ),
    );
    await tester.pump(const Duration(milliseconds: 100));
    final buscar = tester.getTopLeft(find.text('Buscar nas leis'));
    final perguntar = tester.getTopLeft(find.text('Perguntar à IA'));
    expect(perguntar.dy, buscar.dy);
    expect(perguntar.dx, greaterThan(buscar.dx));
  });

  testWidgets('busca abre com a palavra do compartilhado', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: TelaBuscaLeis(buscaInicial: 'furto')),
    );
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('Palavra-chave'), findsWidgets);
    final campo = tester.widget<TextField>(find.byType(TextField));
    expect(campo.controller?.text, 'furto');
  });
}
