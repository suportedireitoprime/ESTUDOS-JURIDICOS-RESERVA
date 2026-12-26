// Carrossel Resumos e metodos novos, ordem de Mason em
// 2026-12-23: Conceituais, Cornell, Feynman, Mapas Mentais, SQ3R,
// Tabelas Comparativas e Fluxogramas como
// funcoes separadas abaixo do
// Aprenda em audio, sobre o conteudo real do resumo.
import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:estudos_juridicos_flutter/design_vacatio.dart';
import 'package:estudos_juridicos_flutter/resumos.dart';
import 'package:estudos_juridicos_flutter/inicio.dart';
import 'package:estudos_juridicos_flutter/ferramentas_carrossel.dart'
    show tamanhoCardFerramentasEstudos;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({}));

  const resumo = ResumoJuridico(
    id: 'r-metodos',
    area: 'Direito Penal',
    tema: 'Crimes contra o patrimônio',
    subtema: 'Furto',
    markdown: '# Conceito\n'
        'Subtrair coisa alheia móvel, para si ou para outrem.\n\n'
        '# Elementos\n'
        '- Coisa alheia móvel\n'
        '- Intenção de assenhoramento\n\n'
        '# Pena\n'
        'Reclusão de um a quatro anos e multa.',
  );

  for (final (metodo, esperado) in [
    ('sq3r', '1 · Explore'),
    ('comparativas', 'CONCEITO'),
    ('fluxograma', 'Conceito'),
  ]) {
    testWidgets('leitor abre direto no metodo $metodo', (tester) async {
      tester.view.physicalSize = const Size(412, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(MaterialApp(
        home: LeitorResumoJuridico(
          resumo: resumo,
          metodoInicial: metodo,
          carregarMetodologias: (id) async => const MetodologiasResumo(),
        ),
      ));
      await tester.pumpAndSettle();
      expect(find.textContaining(esperado), findsWidgets, reason: metodo);
      expect(find.textContaining('Subtrair coisa alheia'), findsWidgets,
          reason: metodo);
      expect(tester.takeException(), isNull, reason: metodo);
    });
  }

  test('grade Resumos 2 por linha mesmo tamanho regras 494 496 501', () {
    final inicio = File('lib/inicio.dart').readAsStringSync();
    final explorar = File('lib/secoes_inicio.dart').readAsStringSync();
    expect(inicio, contains("TituloSecaoVacatio('Resumos')"));
    expect(inicio, contains("Key('inicio-resumos-grade')"));
    expect(inicio, isNot(contains('inicio-resumos-carrossel')));
    expect(inicio, isNot(contains('CarrosselInicioEstudos.resumos')));
    for (final chave in [
      'inicio-resumos-conceituais',
      'inicio-resumos-cornell',
      'inicio-resumos-feynman',
      'inicio-resumos-mapas',
      'inicio-resumos-comparativas',
      'inicio-resumos-fluxogramas',
    ]) {
      expect(inicio, contains(chave), reason: chave);
    }
    for (final removido in [
      'inicio-resumos-linha-tempo',
      'inicio-resumos-recuperacao',
      'inicio-resumos-pegadinhas',
      // Palacio da Memoria saiu por ordem de Mason em
      // 2026-12-23: nao faz sentido como resumo.
      'inicio-resumos-palacio',
      // SQ3R sacrificado da vitrine na regra 488: duplica
      // Cornell e Feynman, conteudo e rota continuam vivos.
      'inicio-resumos-sq3r',
    ]) {
      expect(inicio, isNot(contains(removido)), reason: removido);
    }
    // Cada metodo com cena propria parada no quadro final
    // completo, sem animacao, ordem de Wesley em
    // 2026-12-23: desenho inteiro ja pronto, sem animar.
    final personagens =
        File('lib/inicio_personagens.dart').readAsStringSync();
    for (final cena in [
      'PersonagemResumos2D',
      'PersonagemCornell2D',
      'PersonagemFeynman2D',
      'PersonagemMapasMentais2D',
      'PersonagemComparativas2D',
      'PersonagemFluxogramas2D',
    ]) {
      expect(inicio, contains(cena), reason: cena);
      expect(personagens, contains('class $cena'), reason: cena);
    }
    // Tres tamanhos no Inicio, ordem de Mason em 2026-12-23:
    // Pratique e fixe normal menor, Resumos medio quase do
    // Aprenda em audio so que menor, Aprenda maior. Cena do
    // metodo vazada 16 acima do topo, zoom central e respiro
    // de Ferramentas mantidos.
    final secaoResumos = inicio.substring(
        inicio.indexOf('class SecaoResumosInicioVacatio'),
        inicio.indexOf('class SecaoAprendaDoSeuJeitoVacatio'));
    // Celular 2 por linha e desktop largo 6 na mesma linha:
    // o passo da grade e porLinha, nunca numero fixo solto.
    expect(secaoResumos, contains('linha += porLinha'));
    expect(secaoResumos, contains('final porLinha = desktop ? metodos.length : 2'));
    expect(secaoResumos, contains('Expanded('));
    expect(secaoResumos, isNot(contains('CarrosselAutomaticoInicioEstudos')));
    // Cena parada completa nos 6 metodos e titulo inteiro
    // sem cortar nem abreviar, regras 498, 501 e 518: cena
    // no lado direito em cima, titulo embaixo, FittedBox encolhe
    // a fonte Barlow ate caber e todos os cards medem igual.
    expect('paradoCompleto: true'.allMatches(secaoResumos).length, 6);
    expect(personagens, contains('class _CenaParadaCompletaInicio'));
    expect(personagens, contains('CustomPaint(painter: painter(1))'));
    expect(secaoResumos, contains('BoxFit.scaleDown'));
    expect(secaoResumos, contains("fontFamily: 'Barlow'"));
    expect(secaoResumos, isNot(contains('TextOverflow.ellipsis')));
    expect(secaoResumos, contains('semAnimacao: true'));
    expect(secaoResumos, contains('right: 8'));
    expect(secaoResumos, contains('top: 6'));
    // Transparente de fundo no lado esquerdo, ordem de
    // Wesley em 2026-12-23 pelo print, regra 521: icone
    // apagado alpha .15 a esquerda em cima nos 6 cards,
    // cena colorida parada continua a direita em cima e
    // titulo inteiro embaixo sem transparente atras.
    expect(secaoResumos, contains('left: -8'));
    expect(secaoResumos, isNot(contains('right: -8')));
    expect(secaoResumos, contains('alpha: .15'));
    // Painel do metodo com o mesmo nome do card, regras
    // 521 e 525: Metodo Conceitual no singular correto e
    // Metodo Fluxogramas mantido por ordem de Wesley,
    // sem Resumos Conceituais nem Resumos em Fluxogramas.
    // Resumos dividido em parts na regra 598: a trava le a
    // biblioteca inteira, nao so o arquivo principal.
    final resumosFonte = [
      'lib/resumos.dart',
      'lib/resumos_tela.dart',
      'lib/resumos_leitor.dart',
      'lib/resumos_dados.dart',
    ].map((arquivo) => File(arquivo).readAsStringSync()).join('\n');
    expect(resumosFonte,
        contains("('Método', 'Conceitual', 'Domine os conceitos"));
    expect(resumosFonte, isNot(contains("'Resumos em',")));
    expect(resumosFonte,
        isNot(contains("('Resumos', 'Conceituais'")));
    expect(secaoResumos, contains('tamanho: 62'));
    expect(secaoResumos, contains('fromLTRB(11, 62, 11, 8)'));
    expect(secaoResumos, contains('height: 36'));
    // Trava do overflow, regras 508 e 518: card mais
    // baixo e mais largo pelo print de Wesley em
    // 2026-12-23, respiro de cima 62 mais titulo 36 mais
    // respiro de baixo 8 somam 106 e a altura precisa
    // passar disso com folga no celular e em tela larga,
    // fonte ampliada com escala travada em 1.3 e
    // FittedBox encolhendo sem cortar o titulo.
    expect(62 + 36 + 8, lessThan(112));
    expect(62 + 36 + 8, lessThan(120));
    expect(secaoResumos, contains('margem - 4'));
    expect(secaoResumos, contains('SizedBox(width: 8)'));
    expect(secaoResumos, contains('maxScaleFactor: 1.3'));
    // So titulo e cena, sem descricao, ordem de Wesley em
    // 2026-12-23 pelo print: descricao poluía e cortava.
    for (final descricao in [
      'O conceito direto, sem enrolação',
      'Perguntas, anotações e síntese',
      'Explique simples para fixar',
      'Veja o tema inteiro de uma vez',
      'Compare lado a lado sem confundir',
      'Se acontecer isso, o caminho é este',
      'texto.toUpperCase()',
    ]) {
      expect(secaoResumos, isNot(contains(descricao)),
          reason: descricao);
    }
    for (final titulo in [
      "'Método\\nConceitual'",
      "'Método\\nCornell'",
      "'Método\\nFeynman'",
      "'Mapas\\nMentais'",
      "'Tabelas\\nComparativas'",
      "'Método\\nFluxogramas'",
    ]) {
      expect(secaoResumos, contains(titulo), reason: titulo);
    }
    // Ordem nova da grade, regra 525: Conceitual, Mapas
    // Mentais, Cornell, Feynman, Tabelas Comparativas e
    // Fluxogramas, conferida pela posicao no codigo.
    final ordem525 = [
      "'Método\\nConceitual'",
      "'Mapas\\nMentais'",
      "'Método\\nCornell'",
      "'Método\\nFeynman'",
      "'Tabelas\\nComparativas'",
      "'Método\\nFluxogramas'",
    ];
    for (var i = 1; i < ordem525.length; i++) {
      expect(secaoResumos.indexOf(ordem525[i - 1]),
          lessThan(secaoResumos.indexOf(ordem525[i])),
          reason: 'ordem 525 ${ordem525[i]}');
    }
    expect(secaoResumos, isNot(contains("'Método\\nConceituais'")));
    expect(resumosFonte, contains("(_MetodoResumo.conceitos, 'Conceitual')"));
    expect(
        resumosFonte.indexOf('(_MetodoResumo.comparativas'),
        lessThan(resumosFonte.indexOf('(_MetodoResumo.fluxograma')));
    expect(resumosFonte.indexOf('(_MetodoResumo.fluxograma'),
        lessThan(resumosFonte.indexOf('(_MetodoResumo.sq3r')));
    for (final larguraTela in [390.0, 800.0]) {
      final pratique = tamanhoCardFerramentasEstudos(larguraTela);
      final resumos = SecaoResumosInicioVacatio.tamanhoCard(larguraTela);
      final aprenda = Size(
        SecaoAprendaDoSeuJeitoVacatio.tamanhoCard(larguraTela).width,
        SecaoAprendaDoSeuJeitoVacatio.tamanhoCard(larguraTela).height,
      );
      expect(resumos.width, greaterThan(pratique.width),
          reason: 'largura Resumos maior que Pratique em $larguraTela');
      expect(resumos.height, larguraTela >= 640 ? 120 : 112,
          reason: 'altura Resumos igual nos 6 cards em $larguraTela');
      expect(resumos.width, greaterThan(aprenda.width),
          reason: 'largura Resumos um pouco maior em $larguraTela');
      expect(resumos.height, lessThan(aprenda.height),
          reason: 'altura Resumos menor que Aprenda em $larguraTela');
    }
    expect(SecaoResumosInicioVacatio.tamanhoCard(390),
        const Size(166, 112));
    expect(SecaoResumosInicioVacatio.tamanhoCard(800),
        const Size(178, 120));
    // Aprenda em audio no tamanho que Resumos tinha antes,
    // ordem de Wesley em 2026-12-23, regra 499: compacto
    // 160 por 184 no celular, expansivo 172 por 192 em
    // tela larga, cena e titulo responsivos sem corte.
    expect(SecaoAprendaDoSeuJeitoVacatio.tamanhoCard(390),
        const Size(160, 184));
    expect(SecaoAprendaDoSeuJeitoVacatio.tamanhoCard(800),
        const Size(172, 192));
    final topo = explorar.substring(
        explorar.indexOf("'topo' =>"), explorar.indexOf("'restante' =>"));
    expect(topo.indexOf('secaoAprenda()'),
        lessThan(topo.indexOf('secaoResumos()')));
    expect(topo, isNot(contains('secaoAudiobooks()')));
  });

  test('painel proprio por metodo e tela igual aos Mapas Mentais', () {
    // Correcao de Mason em 2026-12-23 pelo print do Cornell:
    // capa e cor do painel seguem o card do metodo, nunca a
    // capa verde generica de Resumos.
    final esperado = <String, (Color, String)>{
      'cornell': (const Color(0xFF2563EB), 'cornell-painel.webp'),
      'feynman': (const Color(0xFFF59E0B), 'feynman-painel.webp'),
      'sq3r': (const Color(0xFF0891B2), 'sq3r-painel.webp'),
      'comparativas': (
        const Color(0xFFDB2777),
        'comparativas-painel.webp'
      ),
      'fluxograma': (const Color(0xFF65A30D), 'fluxogramas-painel.webp'),
    };
    final pubspec = File('pubspec.yaml').readAsStringSync();
    for (final entrada in esperado.entries) {
      final visual = visualPainelMetodoResumo(entrada.key);
      expect(visual.$1, entrada.value.$1, reason: entrada.key);
      expect(visual.$3, 'assets/images/${entrada.value.$2}',
          reason: entrada.key);
      expect(File(visual.$3).existsSync(), isTrue, reason: entrada.key);
      expect(pubspec, contains(visual.$3), reason: entrada.key);
    }
    expect(visualPainelMetodoResumo('conceitos').$1, corPainelResumos);
    // Palacio da Memoria fora do aplicativo, ordem de Mason
    // em 2026-12-23: sem painel, sem vista e sem asset.
    expect(pubspec, isNot(contains('palacio-painel.webp')));
    final resumosSemPalacio = [
      'lib/resumos.dart',
      'lib/resumos_tela.dart',
      'lib/resumos_leitor.dart',
      'lib/resumos_dados.dart',
    ].map((arquivo) => File(arquivo).readAsStringSync()).join('\n');
    expect(resumosSemPalacio, isNot(contains('_vistaPalacio')));
    expect(resumosSemPalacio, isNot(contains('_MetodoResumo.palacio')));

    // Ordem igual aos Mapas Mentais, correcao de Mason em
    // 2026-12-23: carrossel de areas com Ver todos abrindo as
    // materias de baixo para cima, depois Explorar Catalogo de
    // legislacao, sem lista Materias de Resumos embaixo.
    final resumos = [
      'lib/resumos.dart',
      'lib/resumos_tela.dart',
      'lib/resumos_leitor.dart',
      'lib/resumos_dados.dart',
    ].map((arquivo) => File(arquivo).readAsStringSync()).join('\n');
    final carrossel = resumos.indexOf('_secaoAreasCarrosselResumos()');
    final catalogo = resumos.indexOf('ExplorarCatalogoVacatio(');
    expect(carrossel, greaterThan(0));
    expect(catalogo, greaterThan(carrossel));
    expect(resumos, isNot(contains("Text('Matérias de Resumos'")));
    expect(resumos, isNot(contains('_chipsAreas()')));
    expect(resumos, contains("Key('resumos-areas-carrossel')"));
    expect(resumos, contains("Key('resumos-areas-ver-todos')"));
    expect(resumos, contains("Key('resumos-areas-todas')"));
    expect(resumos, contains('_mostrarTodasAreasResumos'));
    expect(resumos, contains('contagens: widget.contagensLegislacao'));
    expect(resumos, contains('corDestaque: _corMetodo'));

    // Entrada pelo carrossel Resumos liga contagem real e
    // destino real da legislacao, sem card com 0 leis.
    final explorar = File('lib/secoes_inicio.dart').readAsStringSync();
    expect(explorar, contains('contagensCatalogoVade'));
    expect(explorar, contains('abrirCategoriaLegislacaoEstudos'));
  });

  testWidgets('risquinhos e alternancia seguem a cor do painel do metodo',
      (tester) async {
    // Correcao de Mason em 2026-12-23: risquinho verde fixo no
    // Explorar Catalogo nao combina com o painel do metodo.
    // Feynman ambar e Fluxogramas verde sao o mesmo padrao dos
    // demais, cor do painel no titulo, no Ver todos e nos pontos
    // de alternancia de pagina.
    tester.view.physicalSize = const Size(412, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    for (final metodo in ['cornell', 'feynman', 'fluxograma']) {
      final cor = visualPainelMetodoResumo(metodo).$1;
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: ExplorarCatalogoVacatio(
            corDestaque: cor,
            contagens: const {'Constituições': 8, 'Códigos': 17},
            onVerTodos: () {},
            onItem: (_) {},
          ),
        ),
      ));
      await tester.pump();
      final titulo = tester.widget<TituloSecaoVacatio>(
          find.byType(TituloSecaoVacatio));
      expect(titulo.corRisquinho, cor, reason: metodo);
      final botao = tester.widget<FilledButton>(find.byType(FilledButton));
      expect(botao.style?.backgroundColor?.resolve({}), cor,
          reason: metodo);
      final pontos = tester
          .widgetList<AnimatedContainer>(find.byType(AnimatedContainer))
          .map((w) => (w.decoration as BoxDecoration?)?.color)
          .toList();
      expect(pontos, contains(cor), reason: metodo);
      expect(tester.takeException(), isNull, reason: metodo);
    }
  });
}
