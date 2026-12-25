import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:estudos_juridicos_flutter/artigo_folha_mapa_cp.dart';
import 'package:estudos_juridicos_flutter/artigo_piloto_cp_1_20.dart';
import 'apoio_mapas_piloto.dart';

void main() {
  test('personagem exclusivo existe para os arts 1 a 20', () {
    for (var numero = 1; numero <= 20; numero++) {
      final asset = assetPersonagemArtigoCp(numero);
      expect(File(caminhoDiscoDeUrlR2(asset)).existsSync(), isTrue, reason: asset);
    }
    // Personagem e a mesma imagem JPG do mapa mental, correcao
    // de Mason em 2026-12-20 as 15:43, nunca variante vazada
    // pixelada nem desenho generico em codigo.
    expect(assetPersonagemArtigoCp(1), contains('art1-legalidade.jpg'));
    expect(assetPersonagemArtigoCp(2), contains('art2-tempo.jpg'));
    expect(assetPersonagemArtigoCp(20), contains('personagem-cp-art-20.jpg'));
  });

  test('entenda unificada e exemplo usam a folha completa nos 1 a 20', () {
    final generico = File('lib/artigo_piloto_cp_1_20.dart').readAsStringSync();
    final piloto = File('lib/artigo_piloto_cp_art1.dart').readAsStringSync();
    final folha = File('lib/artigo_folha_mapa_cp.dart').readAsStringSync();
    expect('return FolhaMapaArtigoCp('.allMatches(generico), hasLength(2));
    expect('return FolhaMapaArtigoCp('.allMatches(piloto), hasLength(4));
    expect(generico, isNot(contains('_AlternanciaPartesCp')));
    expect(piloto, isNot(contains('_AlternanciaPartesArt7')));
    // Mesmo estilo da folha Mapa Mental PDF versao 2, mas sem o
    // papel branco e sem cinza mais claro que o fundo, correcao
    // de Mason em 2026-12-19: o fundo da folha e exatamente o
    // fundo global, token corFundo, texto claro e vermelho claro
    // para o contraste. O azul saiu da folha, ordem de Mason em
    // 2026-12-19: titulo central no vermelho principal para
    // combinar, selo e ramo em vermelho escuro e nenhum titulo
    // acima de w600, para a letra continuar legivel.
    expect(folha, contains('_vermelho = corPrincipal'));
    expect(folha, contains('0xFF701526'));
    expect(folha, contains('0xFFFF8FA3'));
    expect(folha, isNot(contains('0xFF005BFF')));
    expect(folha, isNot(contains('0xFF174EA6')));
    expect(folha, isNot(contains('0xFF062A5E')));
    expect(folha, isNot(contains('0xFF8FB4FF')));
    expect(folha, isNot(contains('_azul')));
    expect(folha, isNot(contains('_marinho')));
    expect(folha, isNot(contains('FontWeight.w700')));
    expect(folha, isNot(contains('FontWeight.w800')));
    expect(folha, isNot(contains('FontWeight.w900')));
    expect(folha, contains('0xFFFFD400'));
    expect(folha, contains('_fundoFolha = corFundo'));
    expect(folha, contains('_bordaFolha = corFundo'));
    expect(folha, isNot(contains('0xFF2E3036')));
    expect(folha, isNot(contains('papel branco')));
    expect(
      folha,
      isNot(contains('decoration: const BoxDecoration(color: Colors.white)')),
    );
    expect(folha, contains('_EspinhaPontilhadaFolhaCp'));
    expect(folha, contains('resumo-folha-\$_id'));
    final exemplo = File('lib/artigo_exemplo_imagem.dart').readAsStringSync();
    expect(exemplo, contains('color: corFundo'));
    expect(exemplo, isNot(contains('color: corCard')));
    expect(exemplo, contains('0xFF2E3036')); // moldura cinza claro, lista diferenciada do fundo
    expect(exemplo, isNot(contains('0xFF34373E')));
    expect(exemplo, isNot(contains('0xFF202127')));
    expect(exemplo, isNot(contains('0xFFF8FAFC')));
    expect(exemplo, isNot(contains('0xFFFFFFFF')));
  });

  Future<void> montar(WidgetTester tester, String numero, String aba) async {
    tester.view.physicalSize = const Size(360, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: const MediaQueryData(
            size: Size(360, 900),
            textScaler: TextScaler.linear(1.3),
            disableAnimations: true,
          ),
          child: Scaffold(
            body: SingleChildScrollView(
              child: ConteudoPilotoCp1a20(
                numeroArtigo: numero,
                aba: aba,
                fonte: 18,
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    expect(
      tester.takeException(),
      isNull,
      reason: 'art $numero aba $aba estreita com fonte ampliada',
    );
  }

  testWidgets('folha completa sem alternancia escondendo parte', (
    tester,
  ) async {
    await montar(tester, '1', 'Entenda');
    expect(
      find.byKey(const Key('folha-mapa-artigo-cp-art1-entenda')),
      findsOneWidget,
    );
    expect(find.text('Sem lei anterior, sem crime'), findsOneWidget);
    expect(find.text('Sem previsão anterior, sem pena'), findsOneWidget);

    // Explicacao unificada: sem aba Raio-X, a folha do art. 7 ja
    // traz as 20 partes com trecho, funcao e ligacoes.
    await montar(tester, '7', 'Entenda');
    expect(
      find.byKey(const Key('folha-mapa-artigo-cp-art7-entenda')),
      findsOneWidget,
    );
    expect(
      find.textContaining('Ficam sujeitos à lei brasileira'),
      findsOneWidget,
    );
    expect(find.textContaining('grupo incondicionado'), findsOneWidget);
    // Todas as 20 partes de uma vez, sem tocar em chip nenhum.
    expect(find.text('Caput'), findsOneWidget);
    expect(find.text('Parágrafo 3º, Alínea b'), findsOneWidget);
    expect(find.text('Ligações diretas'), findsOneWidget);

    await montar(tester, '20', 'Exemplo');
    expect(
      find.byKey(const Key('folha-mapa-artigo-cp-art20-exemplo')),
      findsOneWidget,
    );
    expect(find.text('Aplicação parte por parte'), findsOneWidget);
    expect(find.textContaining('ramos'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('print art 3 selo compacto e caminho sem repetir formato', (
    tester,
  ) async {
    await montar(tester, '3', 'Entenda');
    expect(
      find.byKey(const Key('titulo-central-folha-cp-art3-entenda')),
      findsOneWidget,
    );
    expect(find.text('ENTENDA'), findsOneWidget);
    expect(find.text('Entenda'), findsNothing);
    final selo = tester.getRect(find.byKey(const Key('selo-folha-cp-art3')));
    final personagem = tester.getRect(
      find.byKey(const Key('personagem-folha-cp-art3')),
    );
    final titulo = tester.getRect(
      find.byKey(const Key('titulo-central-folha-cp-art3-entenda')),
    );
    // Regra 298: titulo respirando em largura toda, foto
    // grande emoldurada abaixo dele, legenda curta e selo
    // sem apertar, nunca foto ao lado do titulo.
    expect(titulo.width, greaterThan(300));
    expect(
      find.byKey(const Key('moldura-foto-folha-cp-art3-entenda')),
      findsOneWidget,
    );
    expect(personagem.width, greaterThan(280));
    expect(personagem.top, greaterThan(titulo.bottom));
    expect(find.text('Cena ilustrativa do artigo'), findsOneWidget);
    expect(selo.top, greaterThanOrEqualTo(personagem.bottom));
    expect(selo.width, lessThan(personagem.width));
    expect(selo.width, lessThan(60));
    final folhaFonte = File('lib/artigo_folha_mapa_cp.dart').readAsStringSync();
    expect(folhaFonte, contains('moldura-foto-folha-'));
    expect(folhaFonte, isNot(contains('tamanhoPersonagem')));
    final mapasFonte =
        File('lib/mapas_mentais_prime_folha_pdf.dart').readAsStringSync();
    expect(mapasFonte, contains("Key('moldura-foto-mapa')"));
    expect(mapasFonte, contains('Cena ilustrativa do mapa'));
    final estudoFonte = File('lib/artigo_estudo_conteudo.dart')
        .readAsStringSync();
    // Ideia e Pegadinhas auditadas: sem foto apertada ao lado
    // do titulo, cabecalho com respiro proprio.
    expect(estudoFonte, isNot(contains('Image.asset')));
  });

  testWidgets('folha colada nas bordas sem margem lateral externa', (
    tester,
  ) async {
    // Ordem de Mason em 2026-12-20 a partir do print do art. 2
    // na Explicacao: a folha completa encosta nos dois lados,
    // sem margem lateral externa. A margem de 20 do pai so
    // vale para Artigo, Ideia, Termos e Pegadinhas.
    final main = File('lib/tela_artigo_aberto.dart').readAsStringSync();
    expect(main, contains('folhaColadaNasBordas'));
    expect(main, contains("const {'Entenda', 'Exemplo'}"));
    expect(main, isNot(contains("'Raio-X',")));
    expect(main, contains('folhaColadaNasBordas ? 0 : 20'));
    await montar(tester, '2', 'Entenda');
    final folha = tester.getRect(
      find.byKey(const Key('folha-mapa-artigo-cp-art2-entenda')),
    );
    expect(folha.left, 0);
    expect(folha.width, 360);
    expect(folha.right, 360);
  });

  testWidgets('todas as folhas dos arts 1 a 20 cabem estreitas', (
    tester,
  ) async {
    for (var numero = 1; numero <= 20; numero++) {
      for (final aba in ['Entenda', 'Exemplo']) {
        await montar(tester, '$numero', aba);
        expect(
          find.byType(FolhaMapaArtigoCp),
          findsOneWidget,
          reason: 'art $numero aba $aba',
        );
      }
    }
  });

  testWidgets('texto branco do corpo sem negrito no Entenda mapa', (
    tester,
  ) async {
    // Regra 332, correcao de Mason em 2026-12-21 pelo print do
    // Entenda: palavra-chave rosa continua destaque, texto
    // branco do corpo em peso normal, nunca negrito herdado.
    tester.view.physicalSize = const Size(360, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: FolhaMapaArtigoCp(
              numero: 20,
              formato: 'Entenda',
              tituloCentral: 'Erro de tipo',
              resumoCentral: '',
              fonte: 18,
              mostrarPersonagem: false,
              ramos: [
                RamoFolhaMapaArtigoCp(
                  titulo: 'Central',
                  palavraChave: 'Erro exclui o dolo',
                  resumo: 'Texto branco do corpo',
                  itens: ['Item branco solto'],
                  fluxo: ['Passo branco'],
                  nota: 'Nota branca',
                ),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    expect(tester.takeException(), isNull);
    for (final texto in [
      'Texto branco do corpo',
      'Item branco solto',
      'Nota branca',
    ]) {
      // find.text tambem casa o EditableText interno do
      // SelectableText: procura o SelectableText pelo dado dele.
      final widget = tester.widget<SelectableText>(
        find.byWidgetPredicate(
          (w) => w is SelectableText && w.data == texto,
        ),
      );
      expect(widget.style?.fontWeight, FontWeight.w400, reason: texto);
    }
    final passo = tester.widget<Text>(find.text('Passo branco'));
    expect(passo.style?.fontWeight, FontWeight.w400);
    final palavra = tester.widget<Text>(find.text('Erro exclui o dolo'));
    // Regra 603: palavra-chave rosa e destaque pela cor,
    // peso normal explicito igual ao corpo.
    expect(palavra.style?.fontWeight, FontWeight.w400);
  });
}
