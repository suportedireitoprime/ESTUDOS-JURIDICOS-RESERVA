// Exportacao em PDF dos Mapas Mentais prontos, sem pacote novo.
// Gera um PDF de texto elegante, multipagina, a partir do mesmo
// conteudo JSON que a tela desenha, para compartilhar e imprimir.
import 'dart:convert';
import 'dart:typed_data';

import 'conteudo_remoto.dart';
import 'mapa_palavra_chave.dart';

/// Imagens geradas e caprichadas dos capitulos no R2, com
/// cache local, arquitetura de Mason em 2026-12-21: nada
/// pesado na build. O caminho interno e o mesmo que o arquivo
/// tinha em assets, sem o prefixo. Padrao de
/// Mason em 2026-12-19 a partir de Crimes Contra a Vida e
/// aplicado tambem ao Concurso de Crimes: a cena de cada
/// capitulo e imagem de verdade, nao desenho 2D em codigo,
/// fundo branco, azul vivo, azul-marinho e amarelo, cena
/// clara do tema, como a mae segurando o bebe no
/// infanticidio e as duas condutas separadas no concurso
/// material. A mesma imagem aparece na tela e embutida em
/// JPEG no PDF exportado, com selo amarelo do artigo.
const imagensPersonagemMapa = <String, String>{
  'vida_fundamental':
      'mapas/personagem-crimes-vida-vida_fundamental.jpg',
  'homicidio': 'mapas/personagem-crimes-vida-homicidio.jpg',
  'privilegiado': 'mapas/personagem-crimes-vida-privilegiado.jpg',
  'qualificadoras':
      'mapas/personagem-crimes-vida-qualificadoras.jpg',
  'culposo': 'mapas/personagem-crimes-vida-culposo.jpg',
  'inducao': 'mapas/personagem-crimes-vida-inducao.jpg',
  'infanticidio': 'mapas/personagem-crimes-vida-infanticidio.jpg',
  'aborto': 'mapas/personagem-crimes-vida-aborto.jpg',
  'pluralidade':
      'mapas/personagem-concurso-crimes-pluralidade.jpg',
  'duas_condutas':
      'mapas/personagem-concurso-crimes-duas_condutas.jpg',
  'uma_conduta':
      'mapas/personagem-concurso-crimes-uma_conduta.jpg',
  'continuacao':
      'mapas/personagem-concurso-crimes-continuacao.jpg',
  'fe_moeda_falsa':
      'mapas/personagem-crimes-fe-publica-moeda_falsa.jpg',
  'fe_doc_publico':
      'mapas/personagem-crimes-fe-publica-doc_publico.jpg',
  'fe_doc_particular':
      'mapas/personagem-crimes-fe-publica-doc_particular.jpg',
  'fe_ideologica':
      'mapas/personagem-crimes-fe-publica-ideologica.jpg',
  'fe_certidao': 'mapas/personagem-crimes-fe-publica-certidao.jpg',
  'fe_uso_identidade':
      'mapas/personagem-crimes-fe-publica-uso_identidade.jpg',
  'fe_veiculo': 'mapas/personagem-crimes-fe-publica-veiculo.jpg',
  'fe_certame': 'mapas/personagem-crimes-fe-publica-certame.jpg',
  'honra_introducao':
      'mapas/personagem-crimes-honra-introducao.jpg',
  'honra_calunia_tipo':
      'mapas/personagem-crimes-honra-calunia_tipo.jpg',
  'honra_calunia_formas':
      'mapas/personagem-crimes-honra-calunia_formas.jpg',
  'honra_excecao_verdade':
      'mapas/personagem-crimes-honra-excecao_verdade.jpg',
  'honra_difamacao': 'mapas/personagem-crimes-honra-difamacao.jpg',
  'honra_injuria_1': 'mapas/personagem-crimes-honra-injuria_1.jpg',
  'honra_injuria_2': 'mapas/personagem-crimes-honra-injuria_2.jpg',
  'honra_sujeitos': 'mapas/personagem-crimes-honra-sujeitos.jpg',
  'honra_aumento': 'mapas/personagem-crimes-honra-aumento.jpg',
  'honra_excludentes':
      'mapas/personagem-crimes-honra-excludentes.jpg',
  'honra_acao_penal':
      'mapas/personagem-crimes-honra-acao_penal.jpg',
  'cp_art1_legalidade':
      'mapas/personagem-codigo-penal-art1-legalidade.jpg',
  'cp_art2_tempo': 'mapas/personagem-codigo-penal-art2-tempo.jpg',
};

/// Selo amarelo legivel do artigo ou paragrafo, em espaco
/// proprio abaixo da imagem, regra 67.
const selosPersonagemMapa = <String, String>{
  'vida_fundamental': '5º',
  'homicidio': '121',
  'privilegiado': '1º',
  'qualificadoras': '2º',
  'culposo': '3º',
  'inducao': '122',
  'infanticidio': '123',
  'aborto': '124',
  'pluralidade': '69-71',
  'duas_condutas': '69',
  'uma_conduta': '70',
  'continuacao': '71',
  'fe_moeda_falsa': '289',
  'fe_doc_publico': '297',
  'fe_doc_particular': '298',
  'fe_ideologica': '299',
  'fe_certidao': '301',
  'fe_uso_identidade': '304',
  'fe_veiculo': '311',
  'fe_certame': '311-A',
  'honra_introducao': '5º,X',
  'honra_calunia_tipo': '138',
  'honra_calunia_formas': '138',
  'honra_excecao_verdade': '138',
  'honra_difamacao': '139',
  'honra_injuria_1': '140',
  'honra_injuria_2': '140',
  'honra_sujeitos': '142',
  'honra_aumento': '141',
  'honra_excludentes': '142',
  'honra_acao_penal': '144',
  'cp_art1_legalidade': '1º',
  'cp_art2_tempo': '2º',
};

/// Nomes antigos mantidos como apelido do catalogo unico.
const imagensPersonagemCrimesContraVidaMapa = imagensPersonagemMapa;
const selosPersonagemCrimesContraVidaMapa = selosPersonagemMapa;

/// Caminho interno no R2 da cena propria do personagem.
String? caminhoImagemPersonagemMapa(String personagem) {
  // Catalogo manual dos pilotos antigos primeiro, porque os
  // ids deles nao seguem a convencao dos lotes novos, como
  // cp_art1_legalidade e homicidio.
  final manual = imagensPersonagemMapa[personagem];
  if (manual != null) return manual;
  // Regra 62, lote novo de qualquer lei: convencao unica
  // <sigla>_art_<numero> aponta para
  // mapas/<sigla>/personagem-<sigla>-art-<numero>.jpg no R2,
  // com letra do artigo separada por sublinhado no id e por
  // hifen no arquivo, cp_art_121_a e cp_art_359_m_a. Sigla
  // nova entra so seguindo a convencao e declarando a pasta
  // no pubspec, sem ramo manual novo neste resolvedor, para
  // tela e PDF nunca divergirem de novo. Foi essa divergencia
  // que descartou o JPEG de cp, eoab e ei no PDF: a tela ja
  // resolvia pelo id e o PDF exigia o catalogo manual antigo.
  final padrao = RegExp(
    r'^([a-z][a-z0-9]*)_art_([0-9]+(?:_[a-z]+)*)$',
  ).firstMatch(personagem);
  if (padrao == null) return null;
  final sigla = padrao.group(1)!;
  final numero = padrao.group(2)!.replaceAll('_', '-');
  return 'mapas/$sigla/personagem-$sigla-art-$numero.jpg';
}

/// URL publica da cena no R2, null sem personagem conhecido.
String? urlImagemPersonagemMapa(String personagem) {
  final caminho = caminhoImagemPersonagemMapa(personagem);
  return caminho == null ? null : urlR2Conteudo(caminho);
}

/// Nome antigo mantido para quem ja chamava, agora devolve a
/// URL do R2 e nao mais um asset empacotado.
String? assetImagemPersonagemMapa(String personagem) =>
    urlImagemPersonagemMapa(personagem);

/// Selo amarelo do artigo sem unwrap forcado: vale o selo do
/// conteudo, depois o catalogo manual dos pilotos antigos,
/// depois o numero derivado do id generico do lote novo,
/// cp_art_121_a vira 121-A. Sem nenhuma fonte, volta vazio e
/// quem desenha nao desenha selo, em vez de quebrar a
/// exportacao de artigo novo sem selo gravado.
String rotuloSeloPersonagemMapa(
  String personagem, {
  String seloConteudo = '',
}) {
  if (seloConteudo.trim().isNotEmpty) return seloConteudo.trim();
  final manual = selosPersonagemMapa[personagem];
  if (manual != null) return manual;
  final padrao = RegExp(
    r'^[a-z][a-z0-9]*_art_([0-9]+(?:_[a-z]+)*)$',
  ).firstMatch(personagem);
  if (padrao == null) return '';
  return padrao.group(1)!.replaceAll('_', '-').toUpperCase();
}

/// Dimensoes reais do JPEG lidas dos bytes, no marcador SOF,
/// para o objeto de imagem do PDF declarar a largura e a
/// altura do arquivo embutido: pilotos antigos tem 640 e os
/// lotes novos tem 448, e declarar 640 fixo mentia sobre os
/// 641 arquivos novos. JPEG sem SOF legivel volta nulo e o
/// PDF cai no desenho em codigo, sem embutir imagem com
/// dimensao inventada.
({int largura, int altura})? dimensoesJpegMapa(Uint8List bytes) {
  if (bytes.length < 4 || bytes[0] != 0xff || bytes[1] != 0xd8) {
    return null;
  }
  var i = 2;
  while (i + 1 < bytes.length) {
    if (bytes[i] != 0xff) return null;
    var marcador = bytes[i + 1];
    // Preenchimento com FF repetido antes do marcador.
    while (marcador == 0xff && i + 2 < bytes.length) {
      i++;
      marcador = bytes[i + 1];
    }
    // Marcadores sem comprimento: SOI, EOI, RSTn e TEM.
    if (marcador == 0xd8 ||
        marcador == 0xd9 ||
        marcador == 0x01 ||
        (marcador >= 0xd0 && marcador <= 0xd7)) {
      i += 2;
      continue;
    }
    if (i + 3 >= bytes.length) return null;
    final comprimento = (bytes[i + 2] << 8) | bytes[i + 3];
    if (comprimento < 2 || i + 2 + comprimento > bytes.length) {
      return null;
    }
    // SOF0 a SOF15, fora DHT, JPG e DAC: depois do
    // comprimento vem precisao de 1 byte, altura de 2 bytes
    // e largura de 2 bytes. Cobre o progressivo dos lotes.
    final ehSof =
        marcador >= 0xc0 &&
        marcador <= 0xcf &&
        marcador != 0xc4 &&
        marcador != 0xc8 &&
        marcador != 0xcc;
    if (ehSof) {
      if (comprimento < 7) return null;
      final altura = (bytes[i + 5] << 8) | bytes[i + 6];
      final largura = (bytes[i + 7] << 8) | bytes[i + 8];
      if (largura <= 0 || altura <= 0) return null;
      return (largura: largura, altura: altura);
    }
    // Inicio da varredura sem SOF antes: nao da para declarar
    // dimensao verdadeira, entao nao embute.
    if (marcador == 0xda) return null;
    i += 2 + comprimento;
  }
  return null;
}

String _limpar(String texto) => texto
    .replaceAll('›', '>')
    .replaceAll('·', '-')
    .replaceAll('—', '-')
    .replaceAll('–', '-')
    .replaceAll('→', '->')
    .replaceAll('“', '"')
    .replaceAll('”', '"')
    .replaceAll('‘', "'")
    .replaceAll('’', "'")
    .replaceAll(RegExp(r'[^\x00-\xFF]'), '');

List<String> _quebrar(String texto, int largura) {
  final linhas = <String>[];
  for (final paragrafo in _limpar(texto).split('\n')) {
    final palavras = paragrafo.trim().split(RegExp(r'\s+'));
    var atual = '';
    for (final palavra in palavras) {
      if (palavra.isEmpty) continue;
      if (atual.isEmpty) {
        atual = palavra;
      } else if (atual.length + 1 + palavra.length <= largura) {
        atual = '$atual $palavra';
      } else {
        linhas.add(atual);
        atual = palavra;
      }
    }
    linhas.add(atual);
  }
  return linhas;
}

String _escaparPdf(String texto) => _limpar(texto)
    .replaceAll('\\', r'\\')
    .replaceAll('(', r'\(')
    .replaceAll(')', r'\)');

/// Linhas do documento: (texto, tamanho da fonte, negrito, espaco antes).
List<(String, int, bool, int)> linhasPdfMapa({
  required String titulo,
  required String formato,
  required String rotulo,
  required Map<String, dynamic> conteudo,
  String fonte = '',
}) {
  final linhas = <(String, int, bool, int)>[];
  void add(String texto, int tamanho, bool negrito, int espaco, int largura) {
    var primeiro = true;
    for (final linha in _quebrar(texto, largura)) {
      linhas.add((linha, tamanho, negrito, primeiro ? espaco : 0));
      primeiro = false;
    }
  }

  String txt(Object? valor) => valor?.toString().trim() ?? '';
  List<Map<String, dynamic>> lista(String chave) {
    final bruto = conteudo[chave];
    if (bruto is! List) return const [];
    return bruto.whereType<Map>().map((e) => e.cast<String, dynamic>()).toList();
  }

  List<String> textos(Object? bruto) =>
      bruto is List ? bruto.map(txt).where((e) => e.isNotEmpty).toList() : const [];

  add(formato.toUpperCase(), 10, true, 0, 92);
  add(titulo, 20, true, 6, 46);
  if (rotulo.isNotEmpty) add(rotulo, 11, false, 4, 84);
  final subtitulo = txt(conteudo['subtitulo']);
  if (subtitulo.isNotEmpty) add(subtitulo, 11, false, 8, 84);

  final central = txt(conteudo['central']).isNotEmpty
      ? txt(conteudo['central'])
      : txt(conteudo['raiz']);
  if (central.isNotEmpty) add(central.replaceAll('\n', ' - '), 14, true, 14, 64);

  void ramo(Map<String, dynamic> item) {
    final tituloRamo = txt(item['titulo']);
    // Titulo do ramo direto, sem prefixo repetido de
    // aprofundamento em cada ramo, correcao de 2026-12-19.
    add(tituloRamo, 13, true, 14, 70);
    for (final texto in textos(item['itens'])) {
      add('- $texto', 11, false, 3, 88);
    }
    final nota = txt(item['nota']);
    if (nota.isNotEmpty) add(nota, 10, false, 5, 92);
  }

  for (final item in lista('ramos')) {
    ramo(item);
  }
  for (final item in lista('grupos')) {
    ramo(item);
  }
  // Cartao de contagem zero nao entra no PDF, mesmo erro do
  // Art. 12 na tela: Paragrafos 0 e Incisos 0 sem sentido.
  final cards = lista(
    'cards',
  ).where((c) => !RegExp(r'^0(\s|$)').hasMatch(txt(c['destaque']))).toList();
  for (var i = 0; i < cards.length; i++) {
    final destaque = txt(cards[i]['destaque']);
    add(
      destaque.isEmpty
          ? '${i + 1}. ${txt(cards[i]['titulo'])}'
          : '${i + 1}. $destaque - ${txt(cards[i]['titulo'])}',
      13,
      true,
      14,
      70,
    );
    add(txt(cards[i]['texto']), 11, false, 3, 88);
  }
  final entrada = txt(conteudo['entrada']);
  if (entrada.isNotEmpty) {
    add('Entrada', 13, true, 14, 70);
    add(entrada, 11, false, 3, 88);
  }
  final decisoes = lista('decisoes');
  for (var i = 0; i < decisoes.length; i++) {
    final decisao = decisoes[i];
    add('Decisao ${i + 1}: ${txt(decisao['pergunta'])}', 13, true, 14, 70);
    final seSim = txt(decisao['seSim']);
    if (seSim.isNotEmpty) add('Se sim: $seSim', 11, false, 3, 88);
    final seNao = txt(decisao['seNao']);
    if (seNao.isNotEmpty) add('Se nao: $seNao', 11, false, 3, 88);
    final base = txt(decisao['base']);
    if (base.isNotEmpty) add('Base: $base', 10, false, 3, 92);
  }
  final resultado = txt(conteudo['resultado']);
  if (resultado.isNotEmpty) {
    add('Resultado', 13, true, 14, 70);
    add(resultado, 11, false, 3, 88);
  }
  final fonteFinal = fonte.isNotEmpty ? fonte : txt(conteudo['fonte']);
  if (fonteFinal.isNotEmpty) add('Fonte: $fonteFinal', 9, false, 18, 100);
  add('Estudos Juridicos - Mapas Mentais', 9, false, 6, 100);
  return linhas;
}

/// PDF A4 com margens, titulo e secoes. Texto em WinAnsi, acentos
/// do portugues preservados.
Uint8List gerarPdfMapa({
  required String titulo,
  required String formato,
  required String rotulo,
  required Map<String, dynamic> conteudo,
  String fonte = '',
  Uint8List? imagemPersonagemJpeg,
}) {
  // Todos os formatos exportam na folha versao 2, ordem de
  // Mason em 2026-12-19: mapa, infografico, fluxograma e
  // diagrama na mesma folha azul com personagem. A versao 1
  // saiu da tela e do exportador.
  if (const {
    'Mapa Mental',
    'Infográfico',
    'Fluxograma',
    'Diagrama',
  }.contains(formato)) {
    return _gerarPdfFolhaMapaV2(
      titulo: titulo,
      formato: formato,
      rotulo: rotulo,
      conteudo: conteudo,
      fonte: fonte,
      imagemPersonagemJpeg: imagemPersonagemJpeg,
    );
  }
  final linhas = linhasPdfMapa(
    titulo: titulo,
    formato: formato,
    rotulo: rotulo,
    conteudo: conteudo,
    fonte: fonte,
  );
  const topo = 792.0;
  const margem = 48.0;
  const rodape = 52.0;
  final paginas = <List<(String, int, bool, double)>>[];
  var pagina = <(String, int, bool, double)>[];
  var y = topo - margem;
  for (final (texto, tamanho, negrito, espaco) in linhas) {
    final altura = tamanho * 1.45 + espaco;
    if (y - altura < rodape && pagina.isNotEmpty) {
      paginas.add(pagina);
      pagina = [];
      y = topo - margem;
    }
    y -= espaco + tamanho;
    pagina.add((texto, tamanho, negrito, y));
    y -= tamanho * 0.45;
  }
  if (pagina.isNotEmpty || paginas.isEmpty) paginas.add(pagina);

  final objetos = <String>[];
  // 1 catalogo, 2 paginas, 3 fonte normal, 4 fonte negrito,
  // depois pares pagina e conteudo.
  final idsPaginas = [for (var i = 0; i < paginas.length; i++) 5 + i * 2];
  objetos.add('<< /Type /Catalog /Pages 2 0 R >>');
  objetos.add(
    '<< /Type /Pages /Kids [${idsPaginas.map((id) => '$id 0 R').join(' ')}] '
    '/Count ${paginas.length} >>',
  );
  objetos.add(
    '<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica '
    '/Encoding /WinAnsiEncoding >>',
  );
  objetos.add(
    '<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica-Bold '
    '/Encoding /WinAnsiEncoding >>',
  );
  for (var i = 0; i < paginas.length; i++) {
    final idPagina = idsPaginas[i];
    objetos.add(
      '<< /Type /Page /Parent 2 0 R /MediaBox [0 0 595 842] '
      '/Resources << /Font << /F1 3 0 R /F2 4 0 R >> >> '
      '/Contents ${idPagina + 1} 0 R >>',
    );
    final fluxo = StringBuffer()
      ..writeln('0.08 0.08 0.10 rg 0 800 595 42 re f')
      ..writeln('0.66 0.33 0.97 rg 0 796 595 4 re f');
    for (final (texto, tamanho, negrito, posY) in paginas[i]) {
      if (texto.isEmpty) continue;
      fluxo.writeln(
        'BT /${negrito ? 'F2' : 'F1'} $tamanho Tf 0.10 0.10 0.12 rg '
        '$margem ${posY.toStringAsFixed(1)} Td (${_escaparPdf(texto)}) Tj ET',
      );
    }
    fluxo.writeln(
      'BT /F1 8 Tf 0.45 0.45 0.50 rg $margem 34 Td '
      '(Pagina ${i + 1} de ${paginas.length}) Tj ET',
    );
    final bytesFluxo = latin1.encode(fluxo.toString());
    objetos.add(
      '<< /Length ${bytesFluxo.length} >>\nstream\n${fluxo}endstream',
    );
  }

  final saida = BytesBuilder();
  void escrever(String texto) => saida.add(latin1.encode(texto));
  escrever('%PDF-1.4\n');
  final deslocamentos = <int>[];
  for (var i = 0; i < objetos.length; i++) {
    deslocamentos.add(saida.length);
    escrever('${i + 1} 0 obj\n${objetos[i]}\nendobj\n');
  }
  final inicioXref = saida.length;
  escrever('xref\n0 ${objetos.length + 1}\n');
  escrever('0000000000 65535 f \n');
  for (final deslocamento in deslocamentos) {
    escrever('${deslocamento.toString().padLeft(10, '0')} 00000 n \n');
  }
  escrever(
    'trailer\n<< /Size ${objetos.length + 1} /Root 1 0 R >>\n'
    'startxref\n$inicioXref\n%%EOF\n',
  );
  return saida.toBytes();
}

/// Folha paisagem no estilo do PDF de Mapas Mentais que Mason
/// enviou do Drive em 2026-12-19, versao 2: papel branco, titulo
/// central em pilula azul vivo com personagem desenhado ao lado,
/// ramos em pilula azul-marinho, conectores pontilhados com no
/// amarelo e caixa Atencao com selo amarelo. Uma pagina.
Uint8List _gerarPdfFolhaMapaV2({
  required String titulo,
  required String formato,
  required String rotulo,
  required Map<String, dynamic> conteudo,
  String fonte = '',
  Uint8List? imagemPersonagemJpeg,
}) {
  String txt(Object? valor) => valor?.toString().trim() ?? '';
  List<Map<String, dynamic>> listaDe(String chave) {
    final bruto = conteudo[chave];
    return bruto is List
        ? bruto
              .whereType<Map>()
              .map((e) => e.cast<String, dynamic>())
              .toList()
        : <Map<String, dynamic>>[];
  }

  // Cada mecanica vira ramo da folha sem perder o conteudo:
  // infografico entra pelos cartoes, diagrama pelos grupos e
  // fluxograma pelas decisoes com Sim, Nao e resultado.
  final ramos = switch (formato) {
    'Infográfico' => [
      for (final cartao in listaDe(
        'cards',
      ).where((c) => !RegExp(r'^0(\s|$)').hasMatch(txt(c['destaque']))))
        <String, dynamic>{
          'titulo': txt(cartao['titulo']),
          'itens': [
            if (txt(cartao['destaque']).isNotEmpty)
              'Destaque: ${txt(cartao['destaque'])}',
            txt(cartao['texto']),
          ],
        },
    ],
    'Diagrama' => listaDe('grupos'),
    'Fluxograma' => [
      <String, dynamic>{
        'titulo': 'Entrada',
        'itens': [txt(conteudo['entrada'])],
      },
      for (var i = 0; i < listaDe('decisoes').length; i++)
        <String, dynamic>{
          'titulo': 'Decisao ${i + 1}: ${txt(listaDe('decisoes')[i]['pergunta'])}',
          'itens': [
            'Se sim: ${txt(listaDe('decisoes')[i]['seSim'])}',
            'Se nao: ${txt(listaDe('decisoes')[i]['seNao'])}',
          ],
          'nota': txt(listaDe('decisoes')[i]['base']),
        },
      <String, dynamic>{
        'titulo': 'Resultado',
        'itens': [txt(conteudo['resultado'])],
      },
    ],
    _ => listaDe('ramos'),
  };
  final central = txt(conteudo['central']).isNotEmpty
      ? txt(conteudo['central'])
      : txt(conteudo['raiz']).isNotEmpty
      ? txt(conteudo['raiz'])
      : titulo;
  final personagem = txt(conteudo['personagem']);
  final seloConteudo = txt(conteudo['selo']);
  final imagemJpeg = imagemPersonagemJpeg;
  final dimensoesImagem = imagemJpeg == null
      ? null
      : dimensoesJpegMapa(imagemJpeg);
  // Mesma fonte da tela: o resolvedor generico decide se o
  // personagem tem imagem propria, regra 62. Antes o PDF
  // exigia a chave no catalogo manual antigo, entao cp_art,
  // eoab_art e ei_art carregavam o JPEG e descartavam aqui,
  // caindo no desenho em codigo e quebrando a mesma imagem
  // na tela e no PDF. Dimensao ilegivel tambem nao embute.
  final usarImagemPersonagem =
      imagemJpeg != null &&
      dimensoesImagem != null &&
      assetImagemPersonagemMapa(personagem) != null;
  const largura = 842.0;
  const altura = 595.0;
  const margem = 44.0;
  const azul = '0.00 0.36 1.00';
  const marinho = '0.02 0.16 0.37';
  const amarelo = '1.00 0.83 0.00';
  String num(double v) => v.toStringAsFixed(1);
  String textoPdf(
    String texto,
    double x,
    double y,
    int tamanho,
    bool negrito,
    String cor,
  ) =>
      'BT /${negrito ? 'F2' : 'F1'} $tamanho Tf $cor rg '
      '${num(x)} ${num(y)} Td (${_escaparPdf(texto)}) Tj ET';
  String pilula(double x, double y, double w, double h, String cor) {
    final r = h / 2 > 12 ? 12.0 : h / 2;
    final caminho =
        '${num(x + r)} ${num(y)} m ${num(x + w - r)} ${num(y)} l '
        '${num(x + w)} ${num(y)} ${num(x + w)} ${num(y + r)} '
        '${num(x + w)} ${num(y + r)} c ${num(x + w)} ${num(y + h - r)} l '
        '${num(x + w)} ${num(y + h)} ${num(x + w - r)} ${num(y + h)} '
        '${num(x + w - r)} ${num(y + h)} c ${num(x + r)} ${num(y + h)} l '
        '${num(x)} ${num(y + h)} ${num(x)} ${num(y + h - r)} '
        '${num(x)} ${num(y + h - r)} c ${num(x)} ${num(y + r)} l '
        '${num(x)} ${num(y)} ${num(x + r)} ${num(y)} '
        '${num(x + r)} ${num(y)} c h';
    return '$cor rg $caminho f';
  }

  String circulo(double cx, double cy, double r, String cor, {bool borda = false}) {
    const k = 0.5523;
    final c = r * k;
    final caminho =
        '${num(cx + r)} ${num(cy)} m '
        '${num(cx + r)} ${num(cy + c)} ${num(cx + c)} ${num(cy + r)} ${num(cx)} ${num(cy + r)} c '
        '${num(cx - c)} ${num(cy + r)} ${num(cx - r)} ${num(cy + c)} ${num(cx - r)} ${num(cy)} c '
        '${num(cx - r)} ${num(cy - c)} ${num(cx - c)} ${num(cy - r)} ${num(cx)} ${num(cy - r)} c '
        '${num(cx + c)} ${num(cy - r)} ${num(cx + r)} ${num(cy - c)} ${num(cx + r)} ${num(cy)} c h';
    return borda
        ? '$cor RG 2 w $caminho S'
        : '$cor rg $caminho f';
  }

  // Sem rotulo de versao no topo, correcao de Mason em
  // 2026-12-19: a folha mostra so o formato.
  var fluxo = StringBuffer()
    ..writeln('1 1 1 rg 0 0 ${num(largura)} ${num(altura)} re f')
    ..writeln(pilula(margem, altura - 52, 118, 20, marinho))
    ..writeln(
      textoPdf(formato.toUpperCase(), margem + 12, altura - 45, 10, true, '1 1 1'),
    );

  // Titulo central em pilula azul vivo, personagem ao lado.
  final linhasCentral = central.split('\n');
  final larguraCentral = 330.0;
  fluxo.writeln(pilula(margem, altura - 122, larguraCentral, 46, azul));
  fluxo.writeln(
    textoPdf(linhasCentral.first, margem + 20, altura - 108, 24, true, '1 1 1'),
  );
  if (linhasCentral.length > 1) {
    fluxo.writeln(
      textoPdf(
        linhasCentral.skip(1).join(' - '),
        margem + 4,
        altura - 140,
        12,
        true,
        marinho,
      ),
    );
  }
  // Caminho com setinha no PDF: materia, tema e capitulo,
  // para saber qual mapa e fora do aplicativo.
  fluxo.writeln(
    textoPdf(
      rotulo.isEmpty ? titulo : rotulo,
      margem + 4,
      altura - 156,
      11,
      true,
      marinho,
    ),
  );

  // Personagem em traco azul: busto com prop do capitulo.
  final px = largura - margem - 150;
  final py = altura - 150;
  void busto(double cx, double cy, double escala) {
    fluxo.writeln(circulo(cx, cy, 21 * escala, '0.86 0.91 1.00'));
    fluxo.writeln(circulo(cx, cy, 21 * escala, azul, borda: true));
    fluxo.writeln(
      '$azul RG 2 w ${num(cx - 15 * escala)} ${num(cy + 12 * escala)} m '
      '${num(cx)} ${num(cy + 30 * escala)} ${num(cx + 15 * escala)} '
      '${num(cy + 12 * escala)} v S',
    );
    fluxo.writeln(circulo(cx - 6 * escala, cy + 2 * escala, 1.8, marinho));
    fluxo.writeln(circulo(cx + 6 * escala, cy + 2 * escala, 1.8, marinho));
    fluxo.writeln(
      '$azul RG 2 w ${num(cx - 5 * escala)} ${num(cy - 9 * escala)} m '
      '${num(cx)} ${num(cy - 13 * escala)} ${num(cx + 5 * escala)} '
      '${num(cy - 9 * escala)} v S',
    );
    fluxo.writeln(
      '0.86 0.91 1.00 rg $azul RG 2 w '
      '${num(cx - 27 * escala)} ${num(cy - 48 * escala)} m '
      '${num(cx - 24 * escala)} ${num(cy - 24 * escala)} '
      '${num(cx - 8 * escala)} ${num(cy - 20 * escala)} '
      '${num(cx)} ${num(cy - 32 * escala)} '
      '${num(cx + 8 * escala)} ${num(cy - 20 * escala)} '
      '${num(cx + 24 * escala)} ${num(cy - 24 * escala)} '
      '${num(cx + 27 * escala)} ${num(cy - 48 * escala)} l h B',
    );
  }

  // Selo amarelo numerado do crime ou do resultado, igual a
  // tela. Nada de pegada, ordem de Mason em 2026-12-19.
  void seloCrime(double cx, double cy, String rotulo) {
    if (rotulo.isEmpty) return;
    final raio = rotulo.length > 1 ? 11.0 : 9.0;
    // Pilula com largura do rotulo, nao circulo fixo: selo
    // longo de artigo com letra, como 359-M-A, estourava o
    // circulo de 22 e vazava para cima da cena.
    final larguraSelo = (rotulo.length * 7.0 + 14)
        .clamp(raio * 2, 92.0)
        .toDouble();
    fluxo.writeln(
      pilula(
        cx - larguraSelo / 2 - 1.5,
        cy - raio - 1.5,
        larguraSelo + 3,
        raio * 2 + 3,
        marinho,
      ),
    );
    fluxo.writeln(
      pilula(cx - larguraSelo / 2, cy - raio, larguraSelo, raio * 2, amarelo),
    );
    fluxo.writeln(
      textoPdf(rotulo, cx - rotulo.length * 3.2, cy - 4, 11, true, marinho),
    );
  }

  void setaPontilhada(
    double x1,
    double y1,
    double x2,
    double y2, {
    String rotulo = '',
  }) {
    fluxo.writeln(
      '$marinho RG 2 w [2 4] 0 d ${num(x1)} ${num(y1)} m '
      '${num(x2)} ${num(y2)} l S [] 0 d',
    );
    if (rotulo.isNotEmpty) seloCrime(x2, y2, rotulo);
  }

  const vermelho = '0.84 0.10 0.25';
  const cinza = '0.41 0.45 0.51';
  void linhaPdf(double x1, double y1, double x2, double y2,
      {String cor = azul, double largura = 3}) {
    fluxo.writeln(
      '$cor RG ${num(largura)} w 1 J ${num(x1)} ${num(y1)} m '
      '${num(x2)} ${num(y2)} l S',
    );
  }

  void chaoPdf() {
    linhaPdf(px + 2, py + 8, px + 148, py + 8, cor: cinza, largura: 2);
    for (var i = 0; i < 5; i++) {
      final x = px + 18 + i * 28;
      linhaPdf(x, py + 5, x - 5, py, cor: cinza, largura: 1.4);
    }
  }

  void pessoaPdf(double cx, double peY, double escala,
      {String cor = azul,
      double? maoEsquerdaX,
      double? maoEsquerdaY,
      double? maoDireitaX,
      double? maoDireitaY,
      bool mascara = false,
      bool gestante = false,
      bool sentada = false,
      bool triste = false}) {
    final cabecaY = peY + 62 * escala;
    fluxo.writeln(circulo(cx, cabecaY, 11 * escala, '0.86 0.91 1.00'));
    fluxo.writeln(circulo(cx, cabecaY, 11 * escala, cor, borda: true));
    if (mascara) {
      fluxo.writeln(
        '$marinho rg ${num(cx - 11 * escala)} ${num(cabecaY - 4 * escala)} '
        '${num(22 * escala)} ${num(9 * escala)} re f',
      );
    } else {
      fluxo.writeln(circulo(cx - 4 * escala, cabecaY + escala, 1.4, marinho));
      fluxo.writeln(circulo(cx + 4 * escala, cabecaY + escala, 1.4, marinho));
      linhaPdf(cx - 4 * escala, cabecaY - (triste ? 7 : 5) * escala,
          cx + 4 * escala, cabecaY - (triste ? 7 : 5) * escala,
          cor: marinho, largura: 1.7);
    }
    final ombroY = peY + 49 * escala;
    final quadrilY = peY + (sentada ? 24 : 27) * escala;
    linhaPdf(cx, ombroY, cx, quadrilY, cor: cor, largura: 5 * escala);
    if (gestante) {
      fluxo.writeln(circulo(cx + 8 * escala, peY + 32 * escala,
          14 * escala, '0.86 0.91 1.00'));
      fluxo.writeln(circulo(cx + 8 * escala, peY + 32 * escala,
          14 * escala, cor, borda: true));
    }
    linhaPdf(cx, ombroY, maoEsquerdaX ?? cx - 18 * escala,
        maoEsquerdaY ?? peY + 30 * escala,
        cor: cor, largura: 4 * escala);
    linhaPdf(cx, ombroY, maoDireitaX ?? cx + 18 * escala,
        maoDireitaY ?? peY + 30 * escala,
        cor: cor, largura: 4 * escala);
    if (sentada) {
      linhaPdf(cx, quadrilY, cx + 17 * escala, peY + 15 * escala,
          cor: marinho, largura: 4 * escala);
      linhaPdf(cx + 17 * escala, peY + 15 * escala,
          cx + 17 * escala, peY,
          cor: marinho, largura: 4 * escala);
      linhaPdf(cx, quadrilY, cx - 13 * escala, peY + 13 * escala,
          cor: marinho, largura: 4 * escala);
      linhaPdf(cx - 13 * escala, peY + 13 * escala,
          cx - 13 * escala, peY,
          cor: marinho, largura: 4 * escala);
    } else {
      linhaPdf(cx, quadrilY, cx - 11 * escala, peY,
          cor: marinho, largura: 4.5 * escala);
      linhaPdf(cx, quadrilY, cx + 12 * escala, peY,
          cor: marinho, largura: 4.5 * escala);
    }
  }

  void pessoaDeitadaPdf(double cabecaX, double cabecaY, double escala) {
    fluxo.writeln(circulo(cabecaX, cabecaY, 9 * escala, '0.86 0.91 1.00'));
    fluxo.writeln(circulo(cabecaX, cabecaY, 9 * escala, marinho, borda: true));
    final quadrilX = cabecaX + 34 * escala;
    final quadrilY = cabecaY - 5 * escala;
    linhaPdf(cabecaX + 8 * escala, cabecaY - 3 * escala,
        quadrilX, quadrilY,
        cor: marinho, largura: 6 * escala);
    linhaPdf(cabecaX + 14 * escala, cabecaY - 5 * escala,
        cabecaX + 25 * escala, cabecaY - 13 * escala,
        cor: marinho, largura: 3.5 * escala);
    linhaPdf(quadrilX, quadrilY, cabecaX + 54 * escala,
        cabecaY - escala,
        cor: marinho, largura: 4 * escala);
    linhaPdf(quadrilX, quadrilY, cabecaX + 55 * escala,
        cabecaY - 12 * escala,
        cor: marinho, largura: 4 * escala);
  }

  void armaPdf(double x, double y, double escala) {
    fluxo.writeln(
      '$marinho rg ${num(x - 3 * escala)} ${num(y + 5 * escala)} m '
      '${num(x + 25 * escala)} ${num(y + 8 * escala)} l '
      '${num(x + 27 * escala)} ${num(y + 2 * escala)} l '
      '${num(x + 8 * escala)} ${num(y)} l '
      '${num(x + 5 * escala)} ${num(y - 13 * escala)} l '
      '${num(x - 3 * escala)} ${num(y - 12 * escala)} l h f',
    );
    fluxo.writeln(circulo(x, y, 4 * escala, '0.86 0.91 1.00'));
    fluxo.writeln(circulo(x, y, 4 * escala, azul, borda: true));
  }

  void coracaoPdf(double cx, double cy, double escala,
      {bool partido = false}) {
    fluxo.writeln(
      '$vermelho rg ${num(cx)} ${num(cy - 13 * escala)} m '
      '${num(cx - 20 * escala)} ${num(cy)} '
      '${num(cx - 14 * escala)} ${num(cy + 16 * escala)} '
      '${num(cx)} ${num(cy + 6 * escala)} c '
      '${num(cx + 14 * escala)} ${num(cy + 16 * escala)} '
      '${num(cx + 20 * escala)} ${num(cy)} '
      '${num(cx)} ${num(cy - 13 * escala)} c h f',
    );
    if (partido) {
      linhaPdf(cx, cy + 7 * escala, cx - 4 * escala, cy + escala,
          cor: '1 1 1', largura: 2);
      linhaPdf(cx - 4 * escala, cy + escala, cx + 3 * escala,
          cy - 4 * escala,
          cor: '1 1 1', largura: 2);
      linhaPdf(cx + 3 * escala, cy - 4 * escala, cx - 2 * escala,
          cy - 12 * escala,
          cor: '1 1 1', largura: 2);
    }
  }

  void alertaPdf(double cx, double cy, double escala) {
    fluxo.writeln(
      '$amarelo rg ${num(cx)} ${num(cy + 15 * escala)} m '
      '${num(cx + 16 * escala)} ${num(cy - 12 * escala)} l '
      '${num(cx - 16 * escala)} ${num(cy - 12 * escala)} l h f',
    );
    fluxo.writeln(
      '$marinho RG 2 w ${num(cx)} ${num(cy + 15 * escala)} m '
      '${num(cx + 16 * escala)} ${num(cy - 12 * escala)} l '
      '${num(cx - 16 * escala)} ${num(cy - 12 * escala)} l h S',
    );
    linhaPdf(cx, cy + 6 * escala, cx, cy - 4 * escala,
        cor: marinho, largura: 3);
    fluxo.writeln(circulo(cx, cy - 8 * escala, 1.8, marinho));
  }


  if (usarImagemPersonagem) {
    // Mesma imagem gerada da tela, embutida em JPEG no PDF.
    // Selo amarelo em espaco proprio abaixo da imagem,
    // correcao de Mason em 2026-12-19: nunca por cima da
    // cena, porque cobria o personagem, acima dos ramos que
    // comecam em altura - 196. Caixa de 110 com a proporcao
    // real do arquivo, sem esticar imagem nao quadrada.
    // Base em
    // altura - 164 e selo centrado em altura - 178, topo do
    // selo abaixo da base da imagem, regra 67.
    final dimensoes = dimensoesImagem!;
    const caixa = 110.0;
    final escala =
        caixa /
        (dimensoes.largura > dimensoes.altura
            ? dimensoes.largura
            : dimensoes.altura);
    final larguraImagem = dimensoes.largura * escala;
    final alturaImagem = dimensoes.altura * escala;
    fluxo.writeln(
      'q ${num(larguraImagem)} 0 0 ${num(alturaImagem)} '
      '${num(largura - margem - 62 - larguraImagem / 2)} '
      '${num(altura - 164)} cm /Im1 Do Q',
    );
    seloCrime(
      largura - margem - 62,
      altura - 178,
      rotuloSeloPersonagemMapa(personagem, seloConteudo: seloConteudo),
    );
  } else switch (personagem) {
    case 'duas_condutas':
      // Duas condutas separadas, crimes 1 e 2.
      busto(px + 40, py + 40, 1);
      setaPontilhada(px + 72, py + 52, px + 132, py + 78, rotulo: '1');
      setaPontilhada(px + 72, py + 30, px + 132, py + 8, rotulo: '2');
    case 'uma_conduta':
      // Uma conduta que se abre em dois resultados, crimes 1 e 2.
      busto(px + 34, py + 40, 1);
      setaPontilhada(px + 66, py + 42, px + 96, py + 42);
      fluxo.writeln(circulo(px + 96, py + 42, 4, marinho));
      setaPontilhada(px + 96, py + 42, px + 136, py + 80, rotulo: '1');
      setaPontilhada(px + 96, py + 42, px + 136, py + 4, rotulo: '2');
    case 'continuacao':
      // Conduta repetida na cadeia numerada 1, 2 e 3.
      busto(px + 30, py + 44, 0.95);
      for (var i = 0; i < 3; i++) {
        final cx = px + 82 + i * 26;
        final cy = py + 72 - i * 30;
        if (i < 2) {
          setaPontilhada(cx + 8, cy - 8, cx + 18, cy - 22);
        }
        seloCrime(cx, cy, '${i + 1}');
      }
    case 'vida_fundamental':
      // Pessoa protegida por escudo, coracao e art. 5o.
      fluxo.writeln(
        '0.89 0.94 1.00 rg $azul RG 3 w '
        '${num(px + 54)} ${num(py + 96)} m '
        '${num(px + 96)} ${num(py + 84)} l '
        '${num(px + 96)} ${num(py + 48)} l '
        '${num(px + 96)} ${num(py + 22)} ${num(px + 54)} ${num(py + 6)} '
        '${num(px + 54)} ${num(py + 6)} c '
        '${num(px + 12)} ${num(py + 22)} ${num(px + 12)} ${num(py + 48)} '
        '${num(px + 12)} ${num(py + 48)} c '
        '${num(px + 12)} ${num(py + 84)} l h B',
      );
      pessoaPdf(px + 54, py + 16, 0.82);
      coracaoPdf(px + 120, py + 72, 0.82);
      seloCrime(px + 126, py + 24, '5o');
    case 'homicidio':
      // Pessoa apontando a arma e outra deitada no chao.
      chaoPdf();
      pessoaPdf(px + 32, py + 10, 0.96,
          maoDireitaX: px + 60, maoDireitaY: py + 58);
      armaPdf(px + 60, py + 58, 0.92);
      pessoaDeitadaPdf(px + 88, py + 22, 0.82);
      seloCrime(px + 134, py + 86, '121');
    case 'privilegiado':
      // Coracao partido, arma abaixada e pessoa no chao.
      chaoPdf();
      pessoaPdf(px + 32, py + 10, 0.94,
          maoDireitaX: px + 58, maoDireitaY: py + 40, triste: true);
      armaPdf(px + 58, py + 40, 0.82);
      coracaoPdf(px + 72, py + 82, 0.78, partido: true);
      pessoaDeitadaPdf(px + 92, py + 22, 0.80);
      seloCrime(px + 136, py + 86, '1o');
    case 'qualificadoras':
      // Pessoa mascarada, alerta e pessoa deitada no chao.
      chaoPdf();
      pessoaPdf(px + 32, py + 10, 0.96,
          maoDireitaX: px + 60, maoDireitaY: py + 58, mascara: true);
      armaPdf(px + 60, py + 58, 0.92);
      alertaPdf(px + 84, py + 80, 0.78);
      pessoaDeitadaPdf(px + 92, py + 22, 0.80);
      seloCrime(px + 136, py + 86, '2o');
    case 'culposo':
      // Carro, alerta de imprudencia e pessoa no chao.
      chaoPdf();
      fluxo.writeln(pilula(px + 4, py + 24, 78, 22, azul));
      fluxo.writeln(
        '0.75 0.84 1.00 rg $marinho RG 2 w '
        '${num(px + 20)} ${num(py + 46)} m '
        '${num(px + 34)} ${num(py + 64)} l '
        '${num(px + 62)} ${num(py + 64)} l '
        '${num(px + 76)} ${num(py + 46)} l h B',
      );
      fluxo.writeln(circulo(px + 48, py + 54, 7, '0.86 0.91 1.00'));
      fluxo.writeln(circulo(px + 48, py + 54, 7, marinho, borda: true));
      for (final x in [px + 22, px + 66]) {
        fluxo.writeln(circulo(x, py + 18, 9, marinho));
        fluxo.writeln(circulo(x, py + 18, 3.5, '1 1 1'));
      }
      alertaPdf(px + 42, py + 84, 0.72);
      pessoaDeitadaPdf(px + 94, py + 22, 0.78);
      seloCrime(px + 136, py + 86, '3o');
    case 'inducao':
      // Uma pessoa falando e outra sentada e triste.
      chaoPdf();
      pessoaPdf(px + 32, py + 10, 0.94,
          maoDireitaX: px + 62, maoDireitaY: py + 58);
      fluxo.writeln(pilula(px + 52, py + 76, 52, 24, '1 1 1'));
      for (var i = 0; i < 3; i++) {
        fluxo.writeln(circulo(px + 66 + i * 12, py + 88, 2.6, marinho));
      }
      setaPontilhada(px + 98, py + 72, px + 114, py + 56);
      pessoaPdf(px + 126, py + 10, 0.88,
          cor: marinho, sentada: true, triste: true);
      seloCrime(px + 138, py + 90, '122');
    case 'infanticidio':
      // Mae sentada segurando o bebe, nuvem puerperal.
      chaoPdf();
      pessoaPdf(px + 52, py + 10, 0.96,
          sentada: true,
          triste: true,
          maoEsquerdaX: px + 70,
          maoEsquerdaY: py + 42,
          maoDireitaX: px + 98,
          maoDireitaY: py + 42);
      fluxo.writeln(circulo(px + 86, py + 42, 17, '1.00 0.89 0.93'));
      fluxo.writeln(circulo(px + 86, py + 42, 17, azul, borda: true));
      fluxo.writeln(circulo(px + 78, py + 48, 8, '0.86 0.91 1.00'));
      fluxo.writeln(circulo(px + 78, py + 48, 8, marinho, borda: true));
      fluxo.writeln(circulo(px + 104, py + 82, 18, '0.91 0.93 0.96'));
      fluxo.writeln(circulo(px + 122, py + 82, 15, '0.91 0.93 0.96'));
      seloCrime(px + 22, py + 86, '123');
    case 'aborto':
      // Gestante com a mao na barriga e calendario.
      chaoPdf();
      pessoaPdf(px + 44, py + 10, 0.96,
          gestante: true,
          maoEsquerdaX: px + 20,
          maoEsquerdaY: py + 40,
          maoDireitaX: px + 62,
          maoDireitaY: py + 38);
      fluxo.writeln(
        '1 1 1 rg $marinho RG 2 w ${num(px + 92)} ${num(py + 34)} '
        '46 48 re B',
      );
      fluxo.writeln('$vermelho rg ${num(px + 92)} ${num(py + 70)} 46 12 re f');
      coracaoPdf(px + 115, py + 52, 0.62);
      seloCrime(px + 136, py + 90, '124');
    default:
      busto(px + 34, py + 34, 0.88);
      busto(px + 106, py + 34, 0.88);
      fluxo.writeln(
        '$marinho RG 2 w ${num(px + 70)} ${num(py + 92)} m '
        '${num(px + 70)} ${num(py + 76)} l '
        '${num(px + 34)} ${num(py + 86)} m ${num(px + 106)} '
        '${num(py + 86)} l S',
      );
      // Dois ou mais crimes: selo 2+ embaixo da balanca.
      seloCrime(px + 70, py - 2, '2+');
  }

  // Ramos em duas colunas com espinha pontilhada e no amarelo.
  // Mapa principal completo nao cabe numa folha so: o PDF
  // continua em paginas seguintes sem cortar ramo, item nem
  // nota, ordem de Mason em 2026-12-19 ao pedir mapa mais
  // completo. Nada de limite de linhas escondendo conteudo.
  final fluxoPrimeiraPagina = fluxo;
  final fluxosPaginas = <StringBuffer>[fluxoPrimeiraPagina];
  StringBuffer bufferPagina(int indice) {
    while (fluxosPaginas.length <= indice) {
      final numero = fluxosPaginas.length + 1;
      final continuacao = StringBuffer()
        ..writeln('1 1 1 rg 0 0 ${num(largura)} ${num(altura)} re f')
        ..writeln(pilula(margem, altura - 52, 118, 20, marinho))
        ..writeln(
          textoPdf(
            formato.toUpperCase(),
            margem + 12,
            altura - 45,
            10,
            true,
            '1 1 1',
          ),
        )
        ..writeln(
          textoPdf(
            'continuacao - pagina $numero',
            largura - margem - 150,
            altura - 45,
            11,
            true,
            azul,
          ),
        )
        ..writeln(
          textoPdf(
            linhasCentral.first,
            margem + 4,
            altura - 76,
            16,
            true,
            marinho,
          ),
        )
        ..writeln(
          textoPdf(
            rotulo.isEmpty ? titulo : rotulo,
            margem + 4,
            altura - 92,
            10,
            true,
            azul,
          ),
        );
      fluxosPaginas.add(continuacao);
    }
    return fluxosPaginas[indice];
  }

  const base = 56.0;
  const colunas = 2;
  final larguraColuna = (largura - margem * 2 - 28) / colunas;
  double topoPagina(int pagina) =>
      pagina == 0 ? altura - 196 : altura - 112;

  List<String> itensRamo(Map<String, dynamic> ramo) {
    final bruto = ramo['itens'];
    return bruto is List
        ? bruto.map(txt).where((e) => e.isNotEmpty).toList()
        : <String>[];
  }

  double alturaRamo(Map<String, dynamic> ramo) {
    var linhasItens = 0;
    for (final item in itensRamo(ramo)) {
      linhasItens += _quebrar('- $item', 56).length;
    }
    final nota = txt(ramo['nota']);
    final linhasNota = nota.isEmpty ? 0 : _quebrar(nota, 58).length;
    // Palavra-chave grande e resumo curto tambem no PDF, regra
    // 72, sem esconder item nem nota: o detalhe continua inteiro
    // embaixo, em paginas de continuacao quando nao couber.
    final palavra = palavraChaveRamoMapa(ramo);
    final resumo = txt(ramo['resumo']);
    final linhasResumo = resumo.isEmpty ? 0 : _quebrar(resumo, 54).length;
    return 52 +
        (palavra.isEmpty ? 0 : 17) +
        (resumo.isEmpty ? 0 : linhasResumo * 11 + 5) +
        linhasItens * 11.5 +
        (nota.isEmpty ? 0 : 20 + linhasNota * 11) +
        16;
  }

  // Empacota ramo a ramo nas colunas, pagina a pagina, na
  // ordem do mapa. Ramo maior que a coluna vai para a pagina
  // de continuacao, onde a area util e maior.
  final posicoes =
      <({int pagina, int coluna, double x, double yTopo, double altura})>[];
  var paginaAtual = 0;
  var colunaAtual = 0;
  var cursorY = topoPagina(0);
  for (final ramo in ramos) {
    final alturaDoRamo = alturaRamo(ramo);
    if (cursorY - alturaDoRamo < base) {
      if (colunaAtual == 0) {
        colunaAtual = 1;
        cursorY = topoPagina(paginaAtual);
      }
      if (cursorY - alturaDoRamo < base) {
        paginaAtual++;
        colunaAtual = 0;
        cursorY = topoPagina(paginaAtual);
      }
    }
    posicoes.add((
      pagina: paginaAtual,
      coluna: colunaAtual,
      x: margem + colunaAtual * (larguraColuna + 28),
      yTopo: cursorY,
      altura: alturaDoRamo,
    ));
    cursorY -= alturaDoRamo;
  }

  for (var i = 0; i < ramos.length; i++) {
    final ramo = ramos[i];
    final posicao = posicoes[i];
    fluxo = bufferPagina(posicao.pagina);
    final x = posicao.x;
    final yTopo = posicao.yTopo;
    fluxo.writeln(
      '$marinho RG 2 w [2 4] 0 d ${num(x + 8)} ${num(yTopo - 6)} m '
      '${num(x + 8)} ${num(yTopo - posicao.altura + 16)} l S [] 0 d',
    );
    // No amarelo numerado do ramo, igual a tela, sem pegada.
    seloCrime(x + 8, yTopo - 14, (i + 1).toString());
    final tituloRamo = txt(ramo['titulo']);
    final fonteTitulo = tituloRamo.length > 34
        ? 10
        : tituloRamo.length > 26
        ? 11
        : 12;
    final larguraPilula =
        (tituloRamo.length * fonteTitulo * 0.62 + 28).clamp(
          90,
          larguraColuna - 44,
        );
    fluxo.writeln(
      pilula(x + 30, yTopo - 30, larguraPilula.toDouble(), 26, marinho),
    );
    fluxo.writeln(
      textoPdf(tituloRamo, x + 44, yTopo - 21, fonteTitulo, true, '1 1 1'),
    );
    var y = yTopo - 48;
    final palavraRamo = palavraChaveRamoMapa(ramo);
    if (palavraRamo.isNotEmpty) {
      fluxo.writeln(textoPdf(palavraRamo, x + 34, y, 13, true, azul));
      y -= 17;
    }
    final resumoRamo = txt(ramo['resumo']);
    if (resumoRamo.isNotEmpty) {
      for (final linhaResumo in _quebrar(resumoRamo, 54)) {
        fluxo.writeln(
          textoPdf(linhaResumo, x + 34, y, 10, false, '0.10 0.10 0.10'),
        );
        y -= 11;
      }
      y -= 5;
    }
    // Sem selo amarelo repetido em cada ramo de aprofundamento
    // no PDF, mesma correcao da tela em 2026-12-19.
    for (final item in itensRamo(ramo)) {
      for (final linhaTexto in _quebrar('- $item', 56)) {
        fluxo.writeln(
          textoPdf(linhaTexto, x + 34, y, 10, false, '0.10 0.10 0.10'),
        );
        y -= 11.5;
      }
    }
    final nota = txt(ramo['nota']);
    if (nota.isNotEmpty) {
      y -= 4;
      fluxo.writeln(pilula(x + 34, y - 4, 64, 15, amarelo));
      fluxo.writeln(textoPdf('Atencao!', x + 42, y, 9, true, marinho));
      y -= 16;
      for (final linhaTexto in _quebrar(nota, 58)) {
        fluxo.writeln(textoPdf(linhaTexto, x + 34, y, 10, false, marinho));
        y -= 11;
      }
    }
  }

  final fonteFinal = fonte.isNotEmpty ? fonte : txt(conteudo['fonte']);
  final totalPaginas = fluxosPaginas.length;
  for (var pagina = 0; pagina < totalPaginas; pagina++) {
    fluxo = fluxosPaginas[pagina];
    if (fonteFinal.isNotEmpty) {
      fluxo.writeln(
        textoPdf('Fonte: $fonteFinal', margem, 38, 8, false, '0.47 0.47 0.47'),
      );
    }
    fluxo.writeln(
      textoPdf(
        'Estudos Juridicos - Mapas Mentais - pagina '
        '${pagina + 1} de $totalPaginas',
        margem,
        26,
        8,
        false,
        '0.47 0.47 0.47',
      ),
    );
  }
  fluxo = fluxoPrimeiraPagina;

  final idImagem = 5 + totalPaginas * 2;
  final recursosImagem = usarImagemPersonagem
      ? '/XObject << /Im1 $idImagem 0 R >> '
      : '';
  final objetos = <String>[
    '<< /Type /Catalog /Pages 2 0 R >>',
    '<< /Type /Pages /Kids ['
        '${[for (var i = 0; i < totalPaginas; i++) '${5 + i * 2} 0 R'].join(' ')}'
        '] /Count $totalPaginas >>',
    '<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica '
        '/Encoding /WinAnsiEncoding >>',
    '<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica-Bold '
        '/Encoding /WinAnsiEncoding >>',
    for (var pagina = 0; pagina < totalPaginas; pagina++) ...[
      '<< /Type /Page /Parent 2 0 R /MediaBox [0 0 842 595] '
          '/Resources << /Font << /F1 3 0 R /F2 4 0 R >> '
          '$recursosImagem>> '
          '/Contents ${6 + pagina * 2} 0 R >>',
      '<< /Length ${latin1.encode(fluxosPaginas[pagina].toString()).length} >>\n'
          'stream\n${fluxosPaginas[pagina]}endstream',
    ],
    if (usarImagemPersonagem)
      '<< /Type /XObject /Subtype /Image '
          '/Width ${dimensoesImagem!.largura} '
          '/Height ${dimensoesImagem!.altura} '
          '/ColorSpace /DeviceRGB /BitsPerComponent 8 '
          '/Filter /DCTDecode /Length ${imagemJpeg!.length} >>\n'
          'stream\n${latin1.decode(imagemJpeg!)}\nendstream',
  ];
  final saida = BytesBuilder();
  void escrever(String texto) => saida.add(latin1.encode(texto));
  escrever('%PDF-1.4\n');
  final deslocamentos = <int>[];
  for (var i = 0; i < objetos.length; i++) {
    deslocamentos.add(saida.length);
    escrever('${i + 1} 0 obj\n${objetos[i]}\nendobj\n');
  }
  final inicioXref = saida.length;
  escrever('xref\n0 ${objetos.length + 1}\n');
  escrever('0000000000 65535 f \n');
  for (final deslocamento in deslocamentos) {
    escrever('${deslocamento.toString().padLeft(10, '0')} 00000 n \n');
  }
  escrever(
    'trailer\n<< /Size ${objetos.length + 1} /Root 1 0 R >>\n'
    'startxref\n$inicioXref\n%%EOF\n',
  );
  return saida.toBytes();
}
