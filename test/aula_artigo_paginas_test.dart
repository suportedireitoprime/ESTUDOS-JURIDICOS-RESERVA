import 'package:estudos_juridicos_flutter/aula_artigo_paginas.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('interpretarAulaArtigo', () {
    test('le linha de aulas_artigo com conteudo, imagens e audio', () {
      final aula = interpretarAulaArtigo({
        'lei_slug': 'codigo-penal',
        'artigo_numero': '2º',
        'titulo': 'Aula do artigo 2',
        'audio_url':
            'aulas-artigo/codigo-penal/cp-art-2-placid-sandbar.mp3',
        'imagens': [
          {
            'cena': 'capa',
            'arquivo': 'cp-art-2-capa.jpg',
            'url': 'https://exemplo.r2.dev/aulas-artigo/'
                'codigo-penal/cp-art-2-capa.jpg',
          },
        ],
        'conteudo': {
          'lei_slug': 'codigo-penal',
          'artigo_numero': '2º',
          'titulo': 'Titulo de dentro',
          'cenas': [
            {
              'id': 'capa',
              'tipo': 'capa',
              'narracao': 'Texto falado da capa.',
              'imagem_arquivo': 'cp-art-2-capa.jpg',
            },
            {
              'id': 'exemplo',
              'tipo': 'exemplo',
              'titulo': 'O exemplo',
              'narracao': 'Texto falado do exemplo.',
              'imagem_arquivo': 'cp-art-2-exemplo.jpg',
            },
          ],
        },
      }, fonte: 'supabase');

      expect(aula.temConteudo, isTrue);
      expect(aula.fonte, 'supabase');
      // Titulo da linha vence o de dentro do conteudo.
      expect(aula.titulo, 'Aula do artigo 2');
      expect(aula.paginas, hasLength(2));
      expect(aula.paginas.first.texto, 'Texto falado da capa.');
      // Imagem da capa vem da coluna imagens, por cena.
      expect(aula.paginas.first.imagemUrl,
          endsWith('/aulas-artigo/codigo-penal/cp-art-2-capa.jpg'));
      // Sem entrada em imagens, imagem_arquivo vira caminho do R2.
      expect(aula.paginas.last.imagemUrl,
          endsWith('/aulas-artigo/codigo-penal/cp-art-2-exemplo.jpg'));
      // Audio da aula inteira resolvido no R2.
      expect(aula.audioUrl,
          endsWith('/aulas-artigo/codigo-penal/cp-art-2-placid-sandbar.mp3'));
    });

    test('le aula_json da reserva artigo_estudo_conteudo', () {
      final aula = interpretarAulaArtigo({
        'lei_slug': 'cp',
        'artigo_numero': '1',
        'aula_json': {
          'titulo': 'Aula do artigo 1',
          'paginas': [
            {
              'titulo': 'A ideia',
              'texto': 'Texto da primeira pagina.',
              'destaque': 'Trecho em foco.',
              'imagem_url': 'aulas-artigo/cp/art-1/pagina-1.webp',
              'audio_url': 'aulas-artigo/cp/art-1/pagina-1.mp3',
            },
          ],
        },
      });
      expect(aula.paginas.single.destaque, 'Trecho em foco.');
      expect(aula.paginas.single.imagemUrl,
          endsWith('/aulas-artigo/cp/art-1/pagina-1.webp'));
    });

    test('aceita lista pura, cenas e JSON em texto', () {
      final lista = interpretarAulaArtigo([
        {'titulo': 'Um', 'corpo': 'Corpo um.'},
      ]);
      expect(lista.paginas.single.texto, 'Corpo um.');

      final cenas = interpretarAulaArtigo({
        'cenas': [
          {'titulo': 'Cena', 'conteudo': 'Conteudo da cena.'},
        ],
      });
      expect(cenas.paginas.single.texto, 'Conteudo da cena.');

      final texto = interpretarAulaArtigo(
          '{"paginas":[{"titulo":"T","texto":"X"}]}');
      expect(texto.paginas.single.titulo, 'T');
    });

    test('sem pagina devolve aula vazia, sem lancar erro', () {
      expect(interpretarAulaArtigo(null).temConteudo, isFalse);
      expect(interpretarAulaArtigo({'paginas': []}).temConteudo, isFalse);
      expect(interpretarAulaArtigo('nao e json').temConteudo, isFalse);
      expect(
          interpretarAulaArtigo({'lei_slug': 'cp'}).temConteudo, isFalse);
    });
  });

  group('caminhoFallbackLocalAula', () {
    test('reserva local somente CP artigos 1 a 10', () {
      expect(caminhoFallbackLocalAula('cp', 'Art. 1º'),
          'assets/aulas-artigo/cp/cp-art-1.json');
      expect(caminhoFallbackLocalAula('cp', '10'),
          'assets/aulas-artigo/cp/cp-art-10.json');
      expect(caminhoFallbackLocalAula('cp', '11'), isEmpty);
      expect(caminhoFallbackLocalAula('cpc', '1'), isEmpty);
    });
  });

  testWidgets('tela mostra paginas e navega com Proxima', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: TelaAulaArtigoPaginas(
          leiNome: 'Codigo Penal',
          leiSlug: 'cp',
          artigoNumero: '1',
          buscador: () async => const AulaArtigo(
            titulo: 'Aula do artigo 1',
            fonte: 'local',
            paginas: [
              PaginaAulaArtigo(titulo: 'Primeira', texto: 'Texto um.'),
              PaginaAulaArtigo(titulo: 'Segunda', texto: 'Texto dois.'),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Aula do artigo 1'), findsOneWidget);
    expect(find.text('Primeira'), findsOneWidget);
    expect(find.text('Página 1 de 2'), findsOneWidget);

    await tester.tap(find.byKey(const Key('aula-artigo-proxima')));
    await tester.pumpAndSettle();

    expect(find.text('Segunda'), findsOneWidget);
    expect(find.text('Página 2 de 2'), findsOneWidget);
    expect(find.text('Concluir aula'), findsOneWidget);
  });

  testWidgets('sem conteudo mostra aula em preparo', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: TelaAulaArtigoPaginas(
          leiNome: 'Codigo Penal',
          leiSlug: 'cp',
          artigoNumero: '2',
          buscador: () async => const AulaArtigo(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('aula-artigo-vazia')), findsOneWidget);
    expect(find.textContaining('em preparo'), findsOneWidget);
  });
}
