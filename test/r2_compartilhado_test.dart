import 'package:estudos_juridicos_flutter/r2_compartilhado.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('base unica aponta para aplicativo-midias', () {
    expect(
      r2BaseCompartilhado,
      'https://pub-2253df1d9e164219b3c862e4877c6f3f.r2.dev',
    );
  });

  test('URL antiga do banco reaponta preservando caminho', () {
    expect(
      normalizarUrlR2Compartilhado(
        'https://pub-0c1a0e4ebbdd44dfa883dd36c269f19f.r2.dev/'
        'narracoes/codigos/cp/Art.%200001.mp3',
      ),
      '$r2BaseCompartilhado/narracoes/codigos/cp/Art.%200001.mp3',
    );
    expect(
      normalizarUrlR2Compartilhado(
        'https://pub-571d075cadcb4d2196a6545456271ce4.r2.dev/'
        'audiobooks/a-republica/intro.mp3',
      ),
      '$r2BaseCompartilhado/audiobooks/a-republica/intro.mp3',
    );
  });

  test('URL local relativa e externa nao muda', () {
    expect(normalizarUrlR2Compartilhado('file:///tmp/a.mp3'),
        'file:///tmp/a.mp3');
    expect(normalizarUrlR2Compartilhado('/capas/livro.webp'),
        '/capas/livro.webp');
    expect(
      normalizarUrlR2Compartilhado('https://exemplo.com/a.mp3'),
      'https://exemplo.com/a.mp3',
    );
  });

  test('narracao do banco e padrao usam bucket novo', () {
    expect(
      resolverNarracaoArtigoR2(
        narracaoUrlBanco:
            'https://pub-0c1a0e4ebbdd44dfa883dd36c269f19f.r2.dev/'
            'narracoes/codigos/cp/Art.%200001.mp3',
        idLei: 'cp',
        numeroArtigo: '1',
      ),
      '$r2BaseCompartilhado/narracoes/codigos/cp/Art.%200001.mp3',
    );
    expect(
      urlNarracaoArtigoR2(idLei: 'cp', numeroArtigo: '1'),
      '$r2BaseCompartilhado/narracoes/codigos/cp/Art.%200001.mp3',
    );
  });

  test('narracao respeita lei, milhar e sufixo do artigo', () {
    expect(
      urlNarracaoArtigoR2(idLei: 'cdc', numeroArtigo: 'Art. 5º'),
      '$r2BaseCompartilhado/narracoes/codigos/cdc/Art.%200005.mp3',
    );
    expect(
      urlNarracaoArtigoR2(idLei: 'ce', numeroArtigo: '121'),
      '$r2BaseCompartilhado/narracoes/codigos/ce/Art.%200121.mp3',
    );
    expect(
      urlNarracaoArtigoR2(idLei: 'epc', numeroArtigo: '1'),
      '$r2BaseCompartilhado/narracoes/estatutos/estatuto-cancer/Art.%200001.mp3',
    );
    expect(
      urlNarracaoArtigoR2(idLei: 'eme', numeroArtigo: '1'),
      '$r2BaseCompartilhado/narracoes/estatutos/estatuto-mpe/Art.%200001.mp3',
    );
    expect(
      urlNarracaoArtigoR2(idLei: 'lgpd', numeroArtigo: '5'),
      '$r2BaseCompartilhado/narracoes/leis/lei-lgpd/Art.%200005.mp3',
    );
    expect(
      urlNarracaoArtigoR2(idLei: 'cc', numeroArtigo: 'Art. 1.080'),
      '$r2BaseCompartilhado/narracoes/codigos/cc/Art.%201080.mp3',
    );
    expect(
      urlNarracaoArtigoR2(idLei: 'cc', numeroArtigo: 'Art. 1.080-A'),
      '$r2BaseCompartilhado/narracoes/codigos/cc/Art.%201080-A.mp3',
    );
    expect(
      urlNarracaoArtigoR2(idLei: 'cp', numeroArtigo: 'Art. 121-A'),
      '$r2BaseCompartilhado/narracoes/codigos/cp/Art.%200121-A.mp3',
    );
  });

  test('URL do banco de outro artigo nao toca no lugar', () {
    expect(
      resolverNarracaoArtigoR2(
        narracaoUrlBanco:
            'https://pub-0c1a0e4ebbdd44dfa883dd36c269f19f.r2.dev/'
            'narracoes/leis/lei-drogas/Art. 0008.mp3',
        idLei: 'ld',
        numeroArtigo: '8-A',
      ),
      '$r2BaseCompartilhado/narracoes/leis/lei-drogas/Art.%200008-A.mp3',
    );
    expect(
      resolverNarracaoArtigoR2(
        narracaoUrlBanco:
            'https://pub-0c1a0e4ebbdd44dfa883dd36c269f19f.r2.dev/'
            'narracoes/codigos/cc/art_263.mp3',
        idLei: 'cc',
        numeroArtigo: '263',
      ),
      '$r2BaseCompartilhado/narracoes/codigos/cc/art_263.mp3',
    );
  });

  test('auditoria narracao liga pastas que ja existiam no R2', () {
    // Pastas conferidas no bucket na auditoria de 2026-12-20.
    // Sem mapa, o Ouvir caia no aviso mesmo com audio no R2.
    final esperado = <String, String>{
      'ctn': 'codigos/ctn',
      'cba': 'leis/cba',
      'lep': 'leis/lei-lep',
      'laa': 'leis/lei-abuso-autoridade',
      'lit': 'leis/lei-interceptacao-telefonica',
      'lch': 'leis/lei-crimes-hediondos',
      'lca': 'leis/lei-crimes-ambientais',
      'lpaf': 'leis/lei-processo-administrativo',
      'ldb': 'leis/ldb',
      'lda': 'leis/lda',
      'lace': 'leis/lei-anticorrupcao',
      'lcon': 'leis/lei-concessoes',
      'lmi': 'leis/lmi',
      'lpp': 'leis/lei-partidos',
      'lele': 'leis/lei-eleicoes',
      'lfl': 'leis/lei-ficha-limpa',
      'lsus': 'leis/lsus',
      'lle': 'leis/lle',
      'lmls': 'leis/lmls',
      'lei-crimes-tributario': 'leis/lei-crimes-tributario',
      'lei-execucao-fiscal': 'leis/lei-execucao-fiscal',
      'cf88': 'constituicao/cf88',
    };
    for (final entrada in esperado.entries) {
      expect(
        urlNarracaoArtigoR2(idLei: entrada.key, numeroArtigo: '2'),
        '$r2BaseCompartilhado/narracoes/${entrada.value}/Art.%200002.mp3',
        reason: entrada.key,
      );
    }
    expect(
      urlNarracaoArtigoR2(idLei: 'cf88', numeroArtigo: '1', adct: true),
      '$r2BaseCompartilhado/narracoes/constituicao/cf88-adct/Art.%200001.mp3',
    );
    expect(
      urlNarracaoArtigoR2(idLei: 'cp', numeroArtigo: '2'),
      '$r2BaseCompartilhado/narracoes/codigos/cp/Art.%200002.mp3',
    );
  });

  test('classico da reserva e do cache abre no caminho real', () {
    expect(
      normalizarUrlR2Compartilhado(
        'https://pub-0c1a0e4ebbdd44dfa883dd36c269f19f.r2.dev/'
        'biblioteca/classicos/1984.pdf',
      ),
      '$r2BaseCompartilhado/pdfs/classicos/1984/claro.pdf',
    );
    expect(
      normalizarUrlR2Compartilhado(
        '$r2BaseCompartilhado/biblioteca/classicos/a-luta-pelo-direito.pdf',
      ),
      '$r2BaseCompartilhado/pdfs/classicos/a-luta-pelo-direito/claro.pdf',
    );
    expect(
      normalizarUrlR2Compartilhado(
        '$r2BaseCompartilhado/biblioteca/estudos/atualidades/atualidades.pdf',
      ),
      '$r2BaseCompartilhado/biblioteca/estudos/atualidades/atualidades.pdf',
    );
  });

  test('espaco no caminho codifica sem duplicar', () {
    expect(
      normalizarUrlR2Compartilhado(
        '$r2BaseCompartilhado/narracoes/codigos/cp/Art. 0001.mp3',
      ),
      '$r2BaseCompartilhado/narracoes/codigos/cp/Art.%200001.mp3',
    );
  });
}
