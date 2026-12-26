import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:estudos_juridicos_flutter/artigo_estudo_conteudo.dart';
import 'package:estudos_juridicos_flutter/conteudo_remoto.dart';

Map<String, dynamic> linhaAmostra(String slug, String numero) {
  // Amostras reais conferidas na tabela ativada, recortadas para a
  // trava nao depender de pasta fora do projeto no PC de Mason.
  final amostras = <String, Map<String, dynamic>>{
    'cc|2': {
      'titulo': 'Personalidade começa no nascimento com vida.',
      'ideia_central': 'A personalidade civil da pessoa começa do nascimento com vida; mas a lei protege, desde a concepção, os direitos do nascituro.',
      'complemento': 'Personalidade só com nascimento com vida.',
      'explicacao': {
        'titulo': 'Entenda o art. 2',
        'resumo': 'Personalidade começa no nascimento com vida.',
        'passos': ['Regra em linguagem simples: nascimento com vida.'],
      },
      'exemplo': {
        'titulo': 'Exemplo inventado',
        'texto': 'Exemplo inventado: doação ao nascituro vale se ele nascer com vida.',
      },
      'pegadinhas': [
        'Pergunta: qual é a confusão comum? Resposta: personalidade só com nascimento com vida; proteção do nascituro não é personalidade plena.',
      ],
    },
    'cp|2': {
      'titulo': 'Lei penal no tempo',
      'ideia_central': 'Se a lei nova ajuda quem já fez o fato, ela vale também para esse fato antigo.',
      'complemento': 'A punição pode cessar mesmo com condenação definitiva.',
      'explicacao': {
        'passos': ['Caso 1, a lei nova deixou de considerar o fato crime.'],
      },
      'exemplo': {
        'texto': 'Exemplo inventado: Carlos foi condenado por fato de 2020.',
      },
      'pegadinhas': ['Lei nova que piora não volta no tempo.'],
    },
    'cf88|5': {
      'titulo': 'Direitos e garantias de cada pessoa',
      'ideia_central': 'Todas as pessoas são iguais perante a lei.',
      'complemento': 'Vida, liberdade, igualdade, segurança e propriedade.',
      'explicacao': {
        'passos': ['Regra em linguagem simples: igualdade perante a lei.'],
      },
      'exemplo': {'texto': 'Exemplo inventado: Elisa exigiu o direito.'},
      'pegadinhas': ['O próprio artigo traz exceções.'],
    },
    'cf88|adct-1': {
      'titulo': 'Juramento de cumprir a Constituição',
      'ideia_central': 'O Presidente da República, o Presidente do Supremo e os membros do Congresso prestaram compromisso de manter, defender e cumprir a Constituição.',
      'complemento': 'Regra de transição do ADCT.',
      'explicacao': {
        'passos': ['Compromisso de manter, defender e cumprir.'],
      },
      'exemplo': {
        'texto': 'Exemplo inventado: instituição fictícia de Porto Claro.',
      },
      'pegadinhas': ['Quem manda é a regra do art. 1 do ADCT.'],
    },
    'ctn|3': {
      'titulo': 'O que é tributo',
      'ideia_central': 'Tributo é um valor em dinheiro que a pessoa é obrigada a pagar porque uma lei criou essa cobrança, e não como castigo.',
      'complemento': 'Multa por infração não é tributo.',
      'explicacao': {
        'passos': ['Veja a regra central: tributo nasce de lei.'],
      },
      'exemplo': {'texto': 'Exemplo inventado: João paga o IPTU todo ano.'},
      'pegadinhas': ['Multa de trânsito não é tributo.'],
    },
  };
  final linha = amostras['$slug|$numero'];
  if (linha == null) throw StateError('amostra $slug $numero nao encontrada');
  return linha;
}

void main() {
  test('chave do artigo casa com a tabela, ADCT separado', () {
    expect(chaveNumeroArtigoEstudo('Art. 2º'), '2');
    expect(chaveNumeroArtigoEstudo('Art. 121-A'), '121-a');
    expect(chaveNumeroArtigoEstudo('Art. 1.000'), '1.000');
    expect(chaveNumeroArtigoEstudo('Art. 1º', ehAdct: true), 'adct-1');
    expect(chaveNumeroArtigoEstudo('Art. 1º'), '1');
  });

  test('amostras reais CC CP Constituicao ADCT e CTN tem conteudo', () {
    final amostras = <(String, String)>[
      ('cc', '2'),
      ('cp', '2'),
      ('cf88', '5'),
      ('cf88', 'adct-1'),
      ('ctn', '3'),
    ];
    for (final (slug, numero) in amostras) {
      final conteudo = ConteudoEstudoArtigo.deMapa(linhaAmostra(slug, numero));
      expect(conteudo.ideiaCentral, isNotEmpty, reason: '$slug $numero ideia');
      expect(conteudo.passos, isNotEmpty, reason: '$slug $numero entenda');
      expect(
        conteudo.exemploTexto,
        isNotEmpty,
        reason: '$slug $numero exemplo',
      );
      expect(
        conteudo.pegadinhas,
        isNotEmpty,
        reason: '$slug $numero pegadinhas',
      );
    }
    final cc2 = ConteudoEstudoArtigo.deMapa(linhaAmostra('cc', '2'));
    expect(cc2.ideiaCentral, contains('nascimento com vida'));
    expect(cc2.ideiaCentral, contains('nascituro'));
  });

  test('main liga a folha na tabela sem texto generico', () {
    final main = File('lib/tela_artigo_aberto.dart').readAsStringSync();
    expect(main, contains("import 'artigo_estudo_conteudo.dart';"));
    expect(main, contains('buscarConteudoEstudoArtigo('));
    expect(main, contains('ConteudoEstudoArtigoView('));
    expect(main, isNot(contains('fixe a regra principal')));
    expect(main, isNot(contains('Em linguagem simples:')));
    expect(main, contains('leiSlug: widget.lei.id'));
    final view = File('lib/artigo_estudo_conteudo.dart').readAsStringSync();
    expect(view, contains('FolhaMapaArtigoCp('));
    expect(view, contains('ImagemExemploArtigoCp('));
    expect(view, contains('BrilhoAmbiente('));
    // Cena e personagem usam a imagem do mapa mental do artigo,
    // correcao de Mason em 2026-12-20 as 15:43. Lei sem lote
    // volta vazio para aviso honesto, nunca capa da lei nem
    // personagem pixelada generica.
    expect(
      assetImagemArtigoEstudo('cc', '2'),
      'https://pub-2253df1d9e164219b3c862e4877c6f3f.r2.dev/mapas/cc/personagem-cc-art-2.jpg',
    );
    expect(
      assetImagemArtigoEstudo('cp', '1'),
      'https://pub-2253df1d9e164219b3c862e4877c6f3f.r2.dev/mapas/personagem-codigo-penal-art1-legalidade.jpg',
    );
    expect(assetImagemArtigoEstudo('ctn', '3'), isEmpty);
    expect(view, isNot(contains('assetCapaLeiVacatio')));
    // Regra 598: mapas quebrados em partes da mesma biblioteca.
    final mapas = Directory('lib')
        .listSync()
        .whereType<File>()
        .where((f) => f.path.contains('mapas_mentais_prime'))
        .map((f) => f.readAsStringSync())
        .join('\n');
    expect(mapas, isNot(contains('_PersonagemMapaV2')));
    expect(mapas, contains('personagem-mapa-sem-imagem'));
  });

  Future<void> montar(
    WidgetTester tester,
    ConteudoEstudoArtigo conteudo,
    String aba, {
    String leiSlug = 'cc',
    String numero = '2º',
  }) async {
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
              padding: const EdgeInsets.all(20),
              child: ConteudoEstudoArtigoView(
                conteudo: conteudo,
                aba: aba,
                fonte: 18,
                leiSlug: leiSlug,
                leiNome: leiSlug == 'cpc'
                    ? 'Código de Processo Civil'
                    : 'Código Civil',
                artigoNumero: numero,
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    expect(tester.takeException(), isNull, reason: 'aba $aba estreita');
  }

  testWidgets('art 2 do CC mostra ideia real em tela estreita', (tester) async {
    final conteudo = ConteudoEstudoArtigo.deMapa(linhaAmostra('cc', '2'));
    await montar(tester, conteudo, 'Ideia');
    expect(find.textContaining('nascimento com vida'), findsWidgets);
    expect(find.textContaining('fixe a regra principal'), findsNothing);
    // Brilho animado do painel vermelho restaurado, chave do
    // BrilhoAmbiente atras do conteudo da Ideia.
    expect(
      find.byKey(const Key('ideia-brilho-painel-cc-art2')),
      findsOneWidget,
    );
    await montar(tester, conteudo, 'Entenda');
    // Folha igual ao mapa mental, nao texto corrido: folha,
    // personagem com imagem e ramo Passo a passo na espinha.
    expect(
      find.byKey(const Key('folha-mapa-artigo-cc-art2-entenda')),
      findsOneWidget,
    );
    expect(find.byKey(const Key('personagem-folha-cc-art2')), findsOneWidget);
    // Regra 298: foto emoldurada abaixo do titulo.
    expect(
      find.byKey(const Key('moldura-foto-folha-cc-art2-entenda')),
      findsOneWidget,
    );
    expect(find.text('Cena ilustrativa do artigo'), findsOneWidget);
    expect(find.byType(ImagemConteudoRemoto), findsWidgets);
    expect(find.text('Passo a passo'), findsOneWidget);
    await montar(tester, conteudo, 'Exemplo');
    expect(find.textContaining('Exemplo inventado'), findsNothing);
    expect(find.textContaining('ao nascituro vale'), findsWidgets);
    // Cena do Exemplo com a imagem da pessoa, fundo branco
    // completo, na mesma folha aprovada.
    expect(
      find.byKey(const Key('folha-mapa-artigo-cc-art2-exemplo')),
      findsOneWidget,
    );
    expect(find.byKey(const Key('exemplo-imagem-cc-art2')), findsOneWidget);
    expect(
      find.byKey(const Key('moldura-cena-exemplo-cc-art2')),
      findsOneWidget,
    );
    expect(
      find.byKey(const Key('exemplo-fundo-branco-cc-art2')),
      findsOneWidget,
    );
    expect(find.text('CENA DO EXEMPLO'), findsOneWidget);
    final cena = tester.widget<ImagemConteudoRemoto>(
      find.descendant(
        of: find.byKey(const Key('exemplo-imagem-cc-art2')),
        matching: find.byType(ImagemConteudoRemoto),
      ),
    );
    expect(
      cena.url,
      'https://pub-2253df1d9e164219b3c862e4877c6f3f.r2.dev/mapas/cc/personagem-cc-art-2.jpg',
    );
    await montar(tester, conteudo, 'Pegadinhas');
    expect(
      find.textContaining('personalidade só com nascimento'),
      findsWidgets,
    );
    expect(find.text('PEGADINHAS DO ARTIGO'), findsOneWidget);
    expect(find.text('Onde a banca tenta confundir'), findsOneWidget);
  });
  test('piloto CPC art 2 completo sem generico', () {
    final c = conteudoPilotoLocalArtigo('cpc', 'Art. 2º');
    expect(c, isNotNull);
    expect(c!.ideiaCentral, contains('primeiro passo'));
    expect(c.complemento, contains('própria lei autoriza'));
    expect(c.passos.length, greaterThanOrEqualTo(6));
    expect(c.exemploTexto, startsWith('Marina pagou'));
    expect(c.exemploTitulo, 'Marina cobra o conserto do carro');
    expect(c.exemploTexto, contains('R\$ 8.400'));
    expect(c.exemploTexto, isNot(contains('Imagine uma situação concreta')));
    expect(c.pegadinhas.length, 5);
    expect(conteudoPilotoLocalArtigo('cpc', '29'), isNull);
    expect(
      assetImagemArtigoEstudo('cpc', '2'),
      'https://pub-2253df1d9e164219b3c862e4877c6f3f.r2.dev/mapas/cpc/personagem-cpc-art-2.jpg',
    );
    // Regra 296: cena nova premium da Marina na oficina,
    // arquivo grande de cena real, nunca miniatura generica.
    expect(
      File('assets/mapas/cpc/personagem-cpc-art-2.jpg').lengthSync(),
      greaterThan(150000),
    );
    // Regra 297: exemplo uma vez so, sem repetir topo e ramo.
    final fonteTabela = File('lib/artigo_estudo_conteudo.dart')
        .readAsStringSync();
    final fontePiloto = File('lib/artigo_piloto_cp_1_20.dart')
        .readAsStringSync();
    expect(
      fonteTabela,
      isNot(contains('resumoCentral: conteudo.exemploTexto')),
    );
    expect(
      fontePiloto,
      isNot(contains('resumoCentral: conteudo.exemploTexto')),
    );
    expect('resumo: conteudo.exemploTexto'.allMatches(fonteTabela).length, 1);
    expect('resumo: conteudo.exemploTexto'.allMatches(fontePiloto).length, 1);
  });

  test('pilotos CPC arts 1 3 4 completos sem generico', () {
    final casos = {'1': 'Constituição', '3': 'ameaça', '4': 'prazo razoável'};
    casos.forEach((numero, trecho) {
      final c = conteudoPilotoLocalArtigo('cpc', numero);
      expect(c, isNotNull, reason: 'art $numero');
      expect(c!.ideiaCentral, contains(trecho));
      expect(c.passos.length, greaterThanOrEqualTo(6));
      expect(c.exemploTexto, isNot(contains('Exemplo inventado')));
      expect(c.exemploTitulo, isNot(contains('Exemplo inventado')));
      expect(c.exemploTexto, isNot(contains('Imagine uma situação concreta')));
      expect(c.pegadinhas.length, 5);
      expect(
        File('assets/mapas/cpc/personagem-cpc-art-$numero.jpg').lengthSync(),
        greaterThan(150000),
        reason: 'cena premium art $numero',
      );
    });
  });

  test('lote CPC arts 5 a 28 completo na reserva local', () {
    for (var numero = 5; numero <= 28; numero++) {
      final c = conteudoPilotoLocalArtigo('cpc', '$numero');
      expect(c, isNotNull, reason: 'art $numero');
      expect(c!.titulo, isNotEmpty, reason: 'art $numero');
      expect(c.ideiaCentral, isNotEmpty, reason: 'art $numero');
      expect(c.complemento, isNotEmpty, reason: 'art $numero');
      expect(c.passos.length, greaterThanOrEqualTo(6), reason: 'art $numero');
      expect(c.partes, isNotEmpty, reason: 'art $numero');
      expect(c.ramos.length, 3, reason: 'art $numero');
      expect(
        c.exemploTitulo,
        isNot(contains('Exemplo inventado')),
        reason: 'art $numero',
      );
      expect(
        c.exemploTexto,
        isNot(contains('Exemplo inventado')),
        reason: 'art $numero',
      );
      expect(
        c.exemploTexto,
        isNot(contains('Imagine uma situação concreta')),
        reason: 'art $numero',
      );
      expect(c.pegadinhas.length, 5, reason: 'art $numero');
      expect(
        assetImagemArtigoEstudo('cpc', '$numero'),
        'https://pub-2253df1d9e164219b3c862e4877c6f3f.r2.dev/mapas/cpc/personagem-cpc-art-$numero.jpg',
      );
      expect(
        File('assets/mapas/cpc/personagem-cpc-art-$numero.jpg').lengthSync(),
        greaterThan(150000),
        reason: 'cena premium art $numero',
      );
    }
  });

  test('regra 300 CPC arts 1 a 28 sem meta e com grifo tabela fluxo', () {
    for (var n = 1; n <= 28; n++) {
      final numero = '$n';
      final c = conteudoPilotoLocalArtigo('cpc', numero)!;
      expect(c.exemploTexto, isNot(contains('Exemplo inventado')));
      expect(c.exemploTitulo, isNot(contains('Exemplo inventado')));
      expect(c.destaques.length, greaterThanOrEqualTo(3), reason: numero);
      expect(c.fluxo.length, 4, reason: numero);
      expect(c.tabela, isNotNull, reason: numero);
      expect(c.tabela!.colunas.length, 2, reason: numero);
      expect(c.tabela!.linhas.length, 3, reason: numero);
      expect(c.exemploDestaques.length, 3, reason: numero);
      expect(c.exemploFluxo.length, 4, reason: numero);
      expect(c.exemploTabela, isNotNull, reason: numero);
      expect(c.exemploTabela!.colunas.length, 2, reason: numero);
      expect(c.exemploTabela!.linhas.length, 3, reason: numero);
      // Conteudo proprio, sem peca repetida entre artigos.
      expect(c.destaques.toSet().length, c.destaques.length, reason: numero);
      expect(c.fluxo.toSet().length, 4, reason: numero);
      expect(c.exemploFluxo.toSet().length, 4, reason: numero);
    }
    // Pecas especificas do lote 5 a 12, nao genericas.
    expect(
      conteudoPilotoLocalArtigo('cpc', '5')!.exemploFluxo.join(' '),
      contains('R\$ 1.900'),
    );
    expect(
      conteudoPilotoLocalArtigo('cpc', '9')!.fluxo.join(' '),
      contains('ouvir'),
    );
    expect(
      conteudoPilotoLocalArtigo('cpc', '12')!.exemploTabela!.linhas.last.last,
      contains('Primeiro lugar'),
    );
    expect(limparMetaExemplo('Exemplo inventado: Lúcia tem'), 'Lúcia tem');
    final fontes = [
      'lib/artigo_estudo_conteudo.dart',
      'lib/artigo_piloto_cp_1_20.dart',
    ].map((f) => File(f).readAsStringSync()).join();
    expect(fontes, isNot(contains('sem repetir a legenda')));
    expect(fontes, isNot(contains('O caso inteiro')));
  });

  testWidgets('regra 300 folha com grifo tabela flecha e zoom', (tester) async {
    final c = conteudoPilotoLocalArtigo('cpc', '1')!;
    await montar(tester, c, 'Entenda', leiSlug: 'cpc', numero: '1');
    expect(
      find.byKey(const Key('grifos-folha-cpc-art1-entenda')),
      findsOneWidget,
    );
    expect(
      find.byKey(const Key('fluxo-folha-cpc-art1-entenda')),
      findsOneWidget,
    );
    expect(
      find.byKey(const Key('tabela-folha-cpc-art1-entenda')),
      findsOneWidget,
    );
    expect(
      find.byKey(const Key('zoom-foto-folha-cpc-art1-entenda')),
      findsOneWidget,
    );
    expect(find.byIcon(Icons.arrow_downward), findsWidgets);
    await montar(tester, c, 'Exemplo', leiSlug: 'cpc', numero: '1');
    expect(find.textContaining('Exemplo inventado'), findsNothing);
    expect(find.textContaining('sem repetir'), findsNothing);
    expect(find.text('Lúcia quer ser ouvida na sua causa'), findsWidgets);
    expect(find.textContaining('Lúcia tem uma lojinha'), findsOneWidget);
    expect(find.byKey(const Key('zoom-cena-exemplo-cpc-art1')), findsOneWidget);
    expect(
      find.byKey(const Key('tabela-folha-cpc-art1-exemplo')),
      findsOneWidget,
    );
    // Lote 5 a 12 ligado na folha, ponta a ponta do lote.
    for (final numero in ['5', '12']) {
      final lote = conteudoPilotoLocalArtigo('cpc', numero)!;
      await montar(tester, lote, 'Entenda', leiSlug: 'cpc', numero: numero);
      expect(
        find.byKey(Key('grifos-folha-cpc-art$numero-entenda')),
        findsOneWidget,
        reason: 'grifos art $numero',
      );
      expect(
        find.byKey(Key('fluxo-folha-cpc-art$numero-entenda')),
        findsOneWidget,
        reason: 'fluxo art $numero',
      );
      expect(
        find.byKey(Key('tabela-folha-cpc-art$numero-entenda')),
        findsOneWidget,
        reason: 'tabela art $numero',
      );
      await montar(tester, lote, 'Exemplo', leiSlug: 'cpc', numero: numero);
      expect(
        find.byKey(Key('grifos-folha-cpc-art$numero-exemplo')),
        findsOneWidget,
        reason: 'grifos exemplo art $numero',
      );
      expect(
        find.byKey(Key('fluxo-folha-cpc-art$numero-exemplo')),
        findsOneWidget,
        reason: 'fluxo exemplo art $numero',
      );
      expect(
        find.byKey(Key('tabela-folha-cpc-art$numero-exemplo')),
        findsOneWidget,
        reason: 'tabela exemplo art $numero',
      );
      expect(find.byIcon(Icons.arrow_downward), findsWidgets);
    }
  });
}
