import 'dart:io';

import 'package:estudos_juridicos_flutter/catalogo_ferramentas.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('catalogo unico de ferramentas, 9 ids na ordem de Wesley', () {
    expect(catalogoFerramentas.map((f) => f.id), [
      'dicionario',
      'documentos',
      'noticias',
      'boletins',
      'radar-juridico',
      'tematica',
      'blog',
      'locais-juridicos',
      'desktop',
    ]);
    // Rotulo curto e o que o carrossel manda ao destino hoje.
    expect(catalogoFerramentas.map((f) => f.labelCurto), [
      'Dicionário',
      'Documentos',
      'Notícias',
      'Boletins',
      'Radar Jurídico',
      'Temática',
      'Blog',
      'Locais Jurídicos',
      'Desktop',
    ]);
    for (final f in catalogoFerramentas) {
      expect(f.label, isNotEmpty);
      expect(f.desc, isNotEmpty);
      expect(f.descCurta, isNotEmpty);
    }
  });

  test('cada ferramenta tem cena e icone proprios, sem repetir', () {
    // Erro do print de Mason em 2026-12-19: Tematica, Locais e
    // Chat nao tinham cena no pintor e caiam no documento do
    // Blog, quatro cards com a mesma animacao.
    final fonte =
        File('lib/ferramentas_carrossel.dart').readAsStringSync();
    for (final f in catalogoFerramentas) {
      expect(fonte, contains("case '${f.id}':"),
          reason: 'sem cena propria: ${f.id}');
    }
    expect(
        catalogoFerramentas.map((f) => f.icone).toSet(), hasLength(9));
    final tematica =
        catalogoFerramentas.singleWhere((f) => f.id == 'tematica');
    expect(tematica.icone, Icons.theaters_outlined);
  });

  test('dicionario parece dicionario, sem lupa e com pagina virando', () {
    // Erro do print de Mason em 2026-12-19: a cena era um
    // trapezio branco parado com lupa, nao parecia dicionario.
    final fonte =
        File('lib/ferramentas_carrossel.dart').readAsStringSync();
    final inicio = fonte.indexOf("case 'dicionario':");
    final fim = fonte.indexOf("case 'resumos':", inicio);
    expect(inicio, greaterThanOrEqualTo(0));
    expect(fim, greaterThan(inicio));
    final cena = fonte.substring(inicio, fim);
    expect(cena, contains("'Aa'"));
    expect(cena, contains('abas de indice'));
    expect(cena, contains('pagina virando'));
    expect(cena, contains('Marcador de fita'));
    // A lupa antiga nao volta na cena do Dicionario.
    expect(cena, isNot(contains('circulo(52, 58')));
  });

  test('desktop aparece em Ferramentas com animacao e destino real', () {
    // Ordem de Mason em 2026-12-19: nova funcao Desktop em
    // Ferramentas, com animacao para a pessoa saber que pode
    // estudar no computador. A tela ja existia escondida no
    // icone do painel e o endereco estava sem o .br.
    final carrossel =
        File('lib/ferramentas_carrossel.dart').readAsStringSync();
    final inicio = carrossel.indexOf("case 'desktop':");
    final fim = carrossel.indexOf("case 'blog':", inicio);
    expect(inicio, greaterThanOrEqualTo(0));
    expect(fim, greaterThan(inicio));
    final cena = carrossel.substring(inicio, fim);
    expect(cena, contains('Desktop so o computador, sem celular'));
    expect(cena, isNot(contains('Celular a esquerda')));
    expect(cena, isNot(contains('Pontos viajando')));
    expect(cena, contains('Monitor grande'));
    expect(cena, contains('Cursor clicando'));
    expect(cena, contains('Selo de confirmacao'));
    final desktop =
        catalogoFerramentas.singleWhere((f) => f.id == 'desktop');
    expect(desktop.label, 'Versão Desktop');
    expect(desktop.labelCurto, 'Desktop');
    expect(desktop.icone, Icons.monitor_outlined);
    final ferramentas = File('lib/ferramentas.dart').readAsStringSync();
    expect(ferramentas,
        contains("'desktop': (_) => const TelaDesktopPromoVacatio()"));
    final main = File('lib/main.dart').readAsStringSync();
    expect(main, contains("case 'Desktop':"));
    expect(main, contains("RouteSettings(name: '/desktop')"));
    final busca =
        File('lib/busca_geral_inicio.dart').readAsStringSync();
    expect(busca, contains("'Versão Desktop'"));
    expect(busca, contains('desktop computador pc notebook'));
    final promo = File('lib/desktop_promo.dart').readAsStringSync();
    expect(promo, contains('direitoprime.com.br'));
    expect(promo, isNot(contains("const _site = 'www.direitoprime.com';")));
    expect(promo, isNot(contains("const _site = 'direitoprime.com';")));
  });

  test('chat juridico fora de Ferramentas, ao lado do Professor', () {
    // Ordem de Mason em 2026-12-19: tirar o Chat Juridico de
    // Ferramentas porque ele ja fica ao lado do Professor no
    // Inicio, e melhorar a animacao do card ao lado do
    // Professor. A funcao e a rota continuam existindo.
    expect(catalogoFerramentas.map((f) => f.id),
        isNot(contains('chat-juridico')));
    final carrossel =
        File('lib/ferramentas_carrossel.dart').readAsStringSync();
    expect(carrossel, isNot(contains("case 'chat-juridico':")));
    final ferramentas = File('lib/ferramentas.dart').readAsStringSync();
    expect(ferramentas, isNot(contains("'chat-juridico':")));
    final tutoriais = File('lib/tutoriais.dart').readAsStringSync();
    expect(tutoriais, contains('ao lado do Professor'));
    expect(tutoriais, isNot(contains('toque em Chat Jurídico')));
    // Animacao melhorada do card ao lado do Professor: pergunta
    // surge, pontinhos digitam, resposta se escreve, balanca
    // balanca e o certo se desenha, com brilhos no fim.
    final cena = File('lib/inicio_personagens.dart').readAsStringSync();
    final inicio = cena.indexOf('class _ChatJuridicoPainter');
    final fim = cena.indexOf('class _SumulasPainter', inicio);
    final chat = cena.substring(inicio, fim);
    expect(chat, contains('pergunta surge'));
    expect(chat, contains('pontinhos digitando'));
    expect(chat, contains('resposta se escreve'));
    expect(chat, contains('balanca balanca'));
    expect(chat, contains('certo se desenha'));
    expect(chat, contains('brilhos de duvida tirada'));
  });

  test('desktop escondido em qualquer largura, regra 678', () {
    // Ordem de Wesley em 2026-12-30 pelos prints da build
    // 185: card fora do carrossel tambem no celular, 7
    // visiveis, catalogo de 8 vivo por dentro.
    expect(ferramentasVisiveis(1366).map((f) => f.id),
        isNot(contains('desktop')));
    expect(ferramentasVisiveis(1024), hasLength(8));
    expect(ferramentasVisiveis(412).map((f) => f.id),
        isNot(contains('desktop')));
    expect(ferramentasVisiveis(390), hasLength(8));
    final design = File('lib/design_vacatio.dart').readAsStringSync();
    expect(design, isNot(contains("'Versão para Computador'")));
    final carrossel =
        File('lib/ferramentas_carrossel.dart').readAsStringSync();
    expect(carrossel, contains('ferramentasCarrosselAbertura('));
    final ferramentas = File('lib/ferramentas.dart').readAsStringSync();
    expect(ferramentas, contains('ferramentasVisiveis('));
    final busca =
        File('lib/busca_geral_inicio.dart').readAsStringSync();
    expect(busca, contains("f.\$1 != 'Versão Desktop'"));
  });
}
