import 'dart:io';
// Trava do bug de 2026-12-19: o PDF descartava o JPEG dos
// lotes novos, cp_art, eoab_art e ei_art, porque exigia a
// chave no catalogo manual antigo, e caia no desenho em
// codigo, quebrando a mesma imagem na tela e no PDF das
// regras 62 e 67. Tambem trava dimensao real dos bytes,
// selo fora da imagem sem unwrap e sem rotulo de versao.
import 'dart:convert';
import 'dart:typed_data';

import 'package:estudos_juridicos_flutter/mapa_pdf_export.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'apoio_mapas_piloto.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Map<String, dynamic> conteudo(String personagem, {String selo = ''}) => {
    'central': 'Tema do artigo\nArtigo de teste',
    'personagem': personagem,
    if (selo.isNotEmpty) 'selo': selo,
    'ramos': [
      {
        'titulo': 'Regra',
        'palavra_chave': 'IDEIA CENTRAL',
        'resumo': 'Resumo curto do ramo.',
        'itens': ['Item completo do ramo.'],
        'nota': 'Nota de atencao do ramo.',
      },
    ],
  };

  test('resolvedor generico sem prefixo manual novo, regra 62', () {
    expect(
      assetImagemPersonagemMapa('cp_art_121_a'),
      'https://pub-2253df1d9e164219b3c862e4877c6f3f.r2.dev/mapas/cp/personagem-cp-art-121-a.jpg',
    );
    expect(
      assetImagemPersonagemMapa('cp_art_359_m_a'),
      'https://pub-2253df1d9e164219b3c862e4877c6f3f.r2.dev/mapas/cp/personagem-cp-art-359-m-a.jpg',
    );
    expect(
      assetImagemPersonagemMapa('eoab_art_7_b'),
      'https://pub-2253df1d9e164219b3c862e4877c6f3f.r2.dev/mapas/eoab/personagem-eoab-art-7-b.jpg',
    );
    expect(
      assetImagemPersonagemMapa('ei_art_10'),
      'https://pub-2253df1d9e164219b3c862e4877c6f3f.r2.dev/mapas/ei/personagem-ei-art-10.jpg',
    );
    // Sigla de lote futuro resolve pela convencao, sem ramo
    // manual novo no resolvedor.
    expect(
      assetImagemPersonagemMapa('xyz_art_9_a'),
      'https://pub-2253df1d9e164219b3c862e4877c6f3f.r2.dev/mapas/xyz/personagem-xyz-art-9-a.jpg',
    );
    // Pilotos antigos continuam no catalogo manual.
    expect(
      assetImagemPersonagemMapa('cp_art1_legalidade'),
      'https://pub-2253df1d9e164219b3c862e4877c6f3f.r2.dev/mapas/personagem-codigo-penal-art1-legalidade.jpg',
    );
    expect(assetImagemPersonagemMapa('homicidio'), isNotNull);
    // Id fora da convencao nao inventa caminho.
    expect(assetImagemPersonagemMapa('cp_art_'), isNull);
    expect(assetImagemPersonagemMapa('../cp_art_1'), isNull);
    expect(assetImagemPersonagemMapa('personagem_desconhecido'), isNull);
  });

  test('selo derivado do id generico, sem unwrap forcado', () {
    expect(rotuloSeloPersonagemMapa('cp_art_121_a'), '121-A');
    expect(rotuloSeloPersonagemMapa('cp_art_359_m_a'), '359-M-A');
    expect(rotuloSeloPersonagemMapa('eoab_art_7_b'), '7-B');
    expect(
      rotuloSeloPersonagemMapa('cp_art_121_a', seloConteudo: '121-A'),
      '121-A',
    );
    expect(rotuloSeloPersonagemMapa('homicidio'), '121');
    expect(rotuloSeloPersonagemMapa('personagem_desconhecido'), '');
  });

  test('PDF de CP, EOAB e EI embute o JPEG proprio de 448', () async {
    const amostras = <(String, String, String)>[
      (
        'cp_art_121_a',
        'https://pub-2253df1d9e164219b3c862e4877c6f3f.r2.dev/mapas/cp/personagem-cp-art-121-a.jpg',
        '121-A',
      ),
      (
        'eoab_art_7_b',
        'https://pub-2253df1d9e164219b3c862e4877c6f3f.r2.dev/mapas/eoab/personagem-eoab-art-7-b.jpg',
        '7-B',
      ),
      ('ei_art_10', 'https://pub-2253df1d9e164219b3c862e4877c6f3f.r2.dev/mapas/ei/personagem-ei-art-10.jpg', '10'),
    ];
    for (final (personagem, asset, selo) in amostras) {
      expect(assetImagemPersonagemMapa(personagem), asset, reason: personagem);
      final imagem = await File(caminhoDiscoDeUrlR2(asset)).readAsBytes();
      expect(imagem.length, greaterThan(8000), reason: asset);
      // Dimensao real dos bytes do lote novo, nao 640 fixo.
      expect(
        dimensoesJpegMapa(imagem),
        (largura: 448, altura: 448),
        reason: asset,
      );
      // Sem selo no conteudo de proposito: o PDF deriva do id
      // em vez de forcar unwrap no catalogo manual antigo.
      final bytes = gerarPdfMapa(
        titulo: 'Artigo de teste',
        formato: 'Mapa Mental',
        rotulo: 'Lei > Artigo de teste',
        conteudo: conteudo(personagem),
        imagemPersonagemJpeg: imagem,
      );
      final texto = latin1.decode(bytes);
      expect(texto.startsWith('%PDF-1.4'), isTrue, reason: personagem);
      expect(texto, contains('/Subtype /Image'), reason: personagem);
      expect(texto, contains('/Filter /DCTDecode'), reason: personagem);
      expect(texto, contains('/Width 448'), reason: personagem);
      expect(texto, contains('/Height 448'), reason: personagem);
      expect(texto, isNot(contains('/Width 640')), reason: personagem);
      expect(texto, contains('/Im1 Do'), reason: personagem);
      // O JPEG embutido e exatamente o arquivo da tela.
      expect(
        texto.contains(latin1.decode(imagem)),
        isTrue,
        reason: 'JPEG proprio embutido em $personagem',
      );
      // Selo fora da imagem: base da imagem em 431, selo
      // desenhado depois dela com o rotulo derivado, e sem
      // rotulo de versao no topo, regra 67.
      expect(texto, contains('431.0 cm /Im1 Do'), reason: personagem);
      expect(
        texto.indexOf('($selo) Tj'),
        greaterThan(texto.indexOf('/Im1 Do')),
        reason: 'selo $selo de $personagem',
      );
      expect(texto, isNot(contains('PDF - versao')), reason: personagem);
      expect(texto, isNot(contains('versao 2')), reason: personagem);
    }
  });

  test('PDF de piloto antigo declara 640 real, nao 448 fixo', () async {
    final asset = assetImagemPersonagemMapa('homicidio')!;
    final imagem = await File(caminhoDiscoDeUrlR2(asset)).readAsBytes();
    expect(dimensoesJpegMapa(imagem), (largura: 640, altura: 640));
    final bytes = gerarPdfMapa(
      titulo: 'Homicidio',
      formato: 'Mapa Mental',
      rotulo: 'Direito Penal > Crimes Contra a Vida > Homicidio',
      conteudo: conteudo('homicidio', selo: '121'),
      imagemPersonagemJpeg: imagem,
    );
    final texto = latin1.decode(bytes);
    expect(texto, contains('/Width 640'));
    expect(texto, contains('/Height 640'));
    expect(texto.contains(latin1.decode(imagem)), isTrue);
  });

  test('bytes que nao sao JPEG nao embutem imagem inventada', () {
    expect(dimensoesJpegMapa(Uint8List.fromList([1, 2, 3, 4])), isNull);
    expect(
      dimensoesJpegMapa(Uint8List.fromList([0xff, 0xd8, 0xff, 0xd9])),
      isNull,
    );
    final bytes = gerarPdfMapa(
      titulo: 'Artigo de teste',
      formato: 'Mapa Mental',
      rotulo: 'Lei > Artigo de teste',
      conteudo: conteudo('cp_art_121_a'),
      imagemPersonagemJpeg: Uint8List.fromList([1, 2, 3, 4]),
    );
    final texto = latin1.decode(bytes);
    expect(texto, isNot(contains('/Subtype /Image')));
    expect(texto, isNot(contains('/Im1 Do')));
  });
}
