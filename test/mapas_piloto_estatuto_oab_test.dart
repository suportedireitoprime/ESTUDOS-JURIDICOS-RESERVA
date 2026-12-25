import 'dart:convert';
import 'dart:io';

import 'package:estudos_juridicos_flutter/mapa_palavra_chave.dart';
import 'package:estudos_juridicos_flutter/mapa_pdf_export.dart';
import 'package:estudos_juridicos_flutter/mapas_mentais_prime.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'apoio_mapas_piloto.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('Estatuto da OAB inteiro: 96 artigos, 384 visuais, sem narracao',
      () async {
    final prontos = (await carregarMapasPilotoDoDisco())
        .where((v) => v.itemKey.startsWith('lei:eoab#'))
        .toList();
    expect(prontos, hasLength(384));
    final chaves = prontos.map((v) => v.itemKey).toSet();
    expect(chaves, hasLength(96));
    for (final tipo in const [
      'mapa_mental',
      'infografico',
      'fluxograma',
      'diagrama',
    ]) {
      expect(prontos.where((v) => v.tipo == tipo), hasLength(96),
          reason: tipo);
    }
    // Artigos com letra que a base gravava com numero repetido.
    for (final chave in const [
      'lei:eoab#art-2-a',
      'lei:eoab#art-3-a',
      'lei:eoab#art-7-a',
      'lei:eoab#art-7-b',
      'lei:eoab#art-17-a',
      'lei:eoab#art-24-a',
      'lei:eoab#art-87',
    ]) {
      expect(chaves, contains(chave), reason: chave);
    }
    // Sem narracao nesta rodada, ordem de Mason.
    for (final visual in prontos) {
      expect(visual.conteudo.toString(), isNot(contains('narracao')),
          reason: visual.itemKey);
      expect(visual.categoria, 'estatutos', reason: visual.itemKey);
    }
  });

  test('cada artigo do Estatuto tem imagem propria, regra 62', () async {
    final prontos = (await carregarMapasPilotoDoDisco())
        .where((v) => v.itemKey.startsWith('lei:eoab#'))
        .toList();
    final personagens = prontos
        .map((v) => v.conteudo['personagem'].toString())
        .toSet();
    expect(personagens, hasLength(96));
    final arquivos = <String>{};
    final assinaturas = <String>{};
    for (final personagem in personagens) {
      final asset = assetImagemPersonagemMapa(personagem);
      expect(asset, isNotNull, reason: personagem);
      expect(asset, startsWith('https://pub-2253df1d9e164219b3c862e4877c6f3f.r2.dev/mapas/eoab/'), reason: personagem);
      arquivos.add(asset!);
      final bytes = await File(caminhoDiscoDeUrlR2(asset)).readAsBytes();
      expect(bytes.length, greaterThan(8000), reason: asset);
      assinaturas.add(base64Encode(bytes));
    }
    expect(arquivos, hasLength(96));
    expect(assinaturas, hasLength(96));
  });

  test('infografico sem cartao zero e mapa principal completo', () async {
    final prontos = (await carregarMapasPilotoDoDisco())
        .where((v) => v.itemKey.startsWith('lei:eoab#'))
        .toList();
    for (final visual in prontos.where((v) => v.tipo == 'infografico')) {
      final cards = (visual.conteudo['cards'] as List).whereType<Map>();
      expect(cards.length, greaterThanOrEqualTo(4), reason: visual.itemKey);
      for (final card in cards) {
        expect(card['destaque'].toString().trim(), isNot(startsWith('0')),
            reason: visual.itemKey);
      }
    }
    for (final visual in prontos.where((v) => v.tipo == 'mapa_mental')) {
      final ramos = (visual.conteudo['ramos'] as List).whereType<Map>();
      expect(ramos.length, greaterThanOrEqualTo(7), reason: visual.itemKey);
    }
  });

  test('numero com letra sai do cabecalho, nao repete o anterior', () {
    expect(
      numeroArtigoEmbutidoMapaPrime(
        '7',
        'Art. 7º. -B Constitui crime violar direito ou prerrogativa',
      ),
      '7-B',
    );
    expect(
      numeroArtigoEmbutidoMapaPrime('2', 'Art. 2º. -A. O advogado pode'),
      '2-A',
    );
    expect(numeroArtigoEmbutidoMapaPrime('34', 'Art. 34. Constitui'), '34');
    // Hifen separador antes do caput nao e letra do artigo,
    // print de Mason em 2026-12-19: Art. 13. - O resultado
    // aparecia 13-O e Art. 15. - O agente aparecia 15-O, com
    // Gerar no lugar do Ver porque a chave nao casava o mapa.
    expect(
      numeroArtigoEmbutidoMapaPrime('13', 'Art. 13. - O resultado, de que'),
      '13',
    );
    expect(
      numeroArtigoEmbutidoMapaPrime('15', 'Art. 15. - O agente que,'),
      '15',
    );
    expect(
      numeroArtigoEmbutidoMapaPrime('3', 'Art. 3º. - A lei excepcional'),
      '3',
    );
    expect(
      numeroArtigoEmbutidoMapaPrime('10', 'Art. 10. - O dia do comeco'),
      '10',
    );
    // Letra de verdade colada no hifen continua valendo,
    // inclusive letra dupla e artigo terminado em O.
    expect(
      numeroArtigoEmbutidoMapaPrime('359-M', 'Art. 359-M. -A. Quando'),
      '359-M-A',
    );
    expect(
      numeroArtigoEmbutidoMapaPrime('337-O', 'Art. 337-O. Omitir'),
      '337-O',
    );
    expect(
      numeroArtigoEmbutidoMapaPrime('121-A', 'Art. 121-A. Matar mulher'),
      '121-A',
    );
    expect(
      chaveMapaArtigoLeiPrime(leiId: 'cp', numeroArtigo: 'Art. 13'),
      'lei:cp#art-13',
    );
    expect(
      chaveMapaArtigoLeiPrime(leiId: 'eoab', numeroArtigo: 'Art. 7º-B'),
      'lei:eoab#art-7-b',
    );
  });

  test('seed 017 com 384 linhas e ligada no instalador', () {
    final seed = File(
      '../estudos-juridicos-supabase/migrations/'
      '017_mapas_estatuto_oab_todos_artigos.sql',
    );
    if (!seed.existsSync()) return;
    final texto = seed.readAsStringSync();
    expect("'lei:eoab#art-".allMatches(texto).length, 384);
    expect(texto, contains('on conflict (item_key, tipo)'));
    final instalador = File(
      '../estudos-juridicos-supabase/aplicar-migrations-estudos.sh',
    ).readAsStringSync();
    expect(instalador, contains('017_mapas_estatuto_oab_todos_artigos.sql'));
  });

  testWidgets('amostra do Estatuto sem overflow em tela estreita',
      (tester) async {
    // Piloto em NDJSON com respiro entre lotes usa timer de
    // verdade: aguardar no relogio falso do testWidgets trava
    // ate o timeout e contamina os testes seguintes do arquivo
    // com guarded function conflict. runAsync le no relogio real.
    final prontos = (await tester.runAsync(carregarMapasPilotoDoDisco))!
        .where(
          (v) =>
              v.tipo == 'mapa_mental' &&
              const {
                'lei:eoab#art-1',
                'lei:eoab#art-7',
                'lei:eoab#art-7-b',
                'lei:eoab#art-34',
                'lei:eoab#art-87',
              }.contains(v.itemKey),
        )
        .toList();
    expect(prontos, hasLength(5));
    for (final visual in prontos) {
      await tester.pumpWidget(
        MaterialApp(
          builder: (contexto, filho) => MediaQuery(
            data: MediaQuery.of(
              contexto,
            ).copyWith(textScaler: const TextScaler.linear(1.3)),
            child: filho!,
          ),
          home: VisualizadorMapaPrime(visual: visual),
        ),
      );
      await tester.pump();
      expect(tester.takeException(), isNull, reason: visual.itemKey);
      expect(find.textContaining('PDF - versao'), findsNothing);
    }
  });

  test('piloto palavra-chave e curadoria dos artigos principais', () async {
    final prontos = (await carregarMapasPilotoDoDisco())
        .where((v) => v.tipo == 'mapa_mental' && v.itemKey.startsWith('lei:eoab#'))
        .toList();
    expect(prontos, hasLength(96));
    // Todo ramo do Estatuto nasce compacto: palavra-chave e
    // resumo curto na folha, detalhe inteiro ao tocar.
    for (final visual in prontos) {
      final ramos = (visual.conteudo['ramos'] as List).whereType<Map>();
      for (final ramo in ramos) {
        expect(ramo['palavra_chave'].toString().trim(), isNotEmpty,
            reason: visual.itemKey);
        final resumo = ramo['resumo'].toString().trim();
        expect(resumo, isNotEmpty, reason: visual.itemKey);
        expect(resumo.length, lessThanOrEqualTo(130),
            reason: visual.itemKey);
        // Palavra exibida nunca repete o titulo, correcao do
        // print do Art. 5 do CP: Nao confunda na pilula e NAO
        // CONFUNDA em azul grande era a mesma coisa duas vezes.
        final palavraExibida =
            palavraChaveRamoMapaPrime(ramo.cast<String, dynamic>());
        expect(palavraExibida, isNotEmpty, reason: visual.itemKey);
        expect(
          chaveTextoMapaPalavraChave(palavraExibida),
          isNot(chaveTextoMapaPalavraChave(ramo['titulo'].toString())),
          reason: visual.itemKey,
        );
        expect(resumoRamoMapaPrime(ramo.cast<String, dynamic>()), resumo);
      }
    }
    // Artigos principais curados a mao: exemplo pratico,
    // pegadinha especifica e ligacao com outro artigo, nunca a
    // pegadinha generica do lote mecanico.
    const curados = {
      '1', '2', '3', '6', '7', '7-b', '8', '15', '22', '27', '28',
      '31', '34', '37', '44', '57', '63', '68', '71',
    };
    final achados = <String>{};
    for (final visual in prontos) {
      final numero = visual.itemKey.split('art-')[1];
      if (!curados.contains(numero)) continue;
      achados.add(numero);
      expect(visual.conteudo['curado'], isTrue, reason: visual.itemKey);
      final ramos = (visual.conteudo['ramos'] as List).whereType<Map>();
      final titulos = ramos.map((r) => r['titulo'].toString()).toList();
      expect(titulos.any((t) => t.contains('Exemplo')), isTrue,
          reason: visual.itemKey);
      expect(titulos.any((t) => t.contains('Pegadinha')), isTrue,
          reason: visual.itemKey);
      expect(titulos.any((t) => t.contains('Ligação')), isTrue,
          reason: visual.itemKey);
      final texto = visual.conteudo.toString();
      expect(texto, isNot(contains('Trocar o sujeito da regra inverte')),
          reason: visual.itemKey);
      expect(texto, isNot(contains('Como ler este artigo')),
          reason: visual.itemKey);
    }
    expect(achados, curados);
  });

  test('palavra-chave nao repete o titulo do ramo', () {
    // Casos exatos do print do Art. 5 do CP.
    expect(
      palavraChaveRamoMapaPrime({
        'titulo': 'Não confunda',
        'palavra_chave': 'NÃO CONFUNDA',
      }),
      'ERRO COMUM',
    );
    expect(
      palavraChaveRamoMapaPrime({
        'titulo': 'Parágrafos, incisos e desdobramentos',
      }),
      'DETALHES',
    );
    expect(
      palavraChaveRamoMapaPrime({'titulo': 'Regra do caput', 'palavra_chave': 'REGRA'}),
      'IDEIA CENTRAL',
    );
    // Titulo de conteudo sem palavra distinta nao ganha linha
    // repetida em azul: fica so titulo e resumo.
    expect(palavraChaveRamoMapaPrime({'titulo': 'Anterioridade'}), isEmpty);
    expect(
      palavraChaveRamoMapaPrime({
        'titulo': 'Anterioridade',
        'palavra_chave': 'ANTERIORIDADE',
      }),
      isEmpty,
    );
    // Palavra curada de verdade continua.
    expect(
      palavraChaveRamoMapaPrime({
        'titulo': 'Atividades privativas',
        'palavra_chave': 'PRIVATIVO',
      }),
      'PRIVATIVO',
    );
  });

  testWidgets('ramo compacto abre detalhe completo ao tocar', (tester) async {
    tester.view.physicalSize = const Size(360, 740);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final visual =
        (await tester.runAsync(carregarMapasPilotoDoDisco))!.firstWhere(
      (v) => v.tipo == 'mapa_mental' && v.itemKey == 'lei:eoab#art-1',
    );
    await tester.pumpWidget(
      MaterialApp(
        builder: (contexto, filho) => MediaQuery(
          data: MediaQuery.of(
            contexto,
          ).copyWith(textScaler: const TextScaler.linear(1.3)),
          child: filho!,
        ),
        home: VisualizadorMapaPrime(visual: visual),
      ),
    );
    await tester.pump();
    expect(tester.takeException(), isNull);
    // Folha compacta: palavra-chave grande e resumo, sem despejar
    // o detalhe inteiro do ramo.
    await tester.ensureVisible(find.text('PRIVATIVO'));
    await tester.pump();
    expect(find.text('PRIVATIVO'), findsOneWidget);
    expect(
      find.textContaining('Consultoria, assessoria e direção jurídicas'),
      findsNothing,
    );
    await tester.ensureVisible(
      find.textContaining('Toque para o detalhe').first,
    );
    await tester.pump();
    // Dedo tocando com onda chamando atencao para o clicavel,
    // ordem de Mason no print do Estatuto da Pessoa Idosa.
    expect(find.byType(ToqueDetalheAnimadoMapaPrime), findsWidgets);
    await tester.pump(const Duration(milliseconds: 700));
    expect(tester.takeException(), isNull);
    await tester.tap(find.textContaining('Toque para o detalhe').first);
    await tester.pumpAndSettle();
    expect(
      find.textContaining('Consultoria, assessoria e direção jurídicas'),
      findsWidgets,
    );
    // Botao fechar visivel no topo da folha de detalhe, ordem
    // de Mason: nao depender de arrastar para sair.
    expect(find.byKey(const Key('fechar-detalhe-ramo')), findsOneWidget);
    expect(find.byTooltip('Fechar'), findsOneWidget);
    await tester.tap(find.byKey(const Key('fechar-detalhe-ramo')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('fechar-detalhe-ramo')), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('toque para o detalhe estatico com reducao de movimento',
      (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: MediaQuery(
          data: MediaQueryData(disableAnimations: true),
          child: Scaffold(body: ToqueDetalheAnimadoMapaPrime()),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(ToqueDetalheAnimadoMapaPrime), findsOneWidget);
    expect(find.byIcon(Icons.touch_app), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
