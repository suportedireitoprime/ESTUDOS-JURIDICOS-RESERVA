import 'registro_erros.dart';
import 'r2_compartilhado.dart';
// Modelo leve da Biblioteca usado na abertura, separado de
// biblioteca.dart na leva deferred de 2026-12-23: livro,
// colecoes, favoritos e recentes do aparelho e a capa do card
// ficam no Inicio sem arrastar a tela inteira da Biblioteca.
import 'dart:async';
import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'paginacao_postgrest.dart';
import 'conteudo_remoto.dart'
    show CacheConteudoRemoto, ImagemConteudoRemoto;

const _mutedTexto = Color(0xFF9E9E9E);
const totalReservaBibliotecaModelo = 544;
const _anonKey = String.fromEnvironment('SUPABASE_ANON_KEY');

const titulosEmAltaBiblioteca = <String>[
  'O Caso dos Exploradores de Cavernas',
  'A República',
  'Como as Democracias Morrem',
  'Dos Delitos e das Penas',
  'Introdução ao Estudo do Direito',
  'O Espírito das Leis',
  'O Mundo de Sofia',
  'O Príncipe',
  'O que é Direito',
  'Vigiar e Punir',
];

/// Grafias que o mesmo livro pode ter no acervo. Sem isto, Do
/// Espirito das Leis ou O que e o Direito ficariam fora do Em
/// Alta mesmo estando na colecao.
const _apelidosEmAltaBiblioteca = <String, List<String>>{
  'o caso dos exploradores de cavernas': [
    'o caso dos exploradores de caverna'
  ],
  'o espirito das leis': ['do espirito das leis'],
  'o que e direito': ['o que e o direito'],
};

String _normalizarTituloBiblioteca(String titulo) {
  const acentos = {
    'á': 'a', 'à': 'a', 'â': 'a', 'ã': 'a', 'ä': 'a',
    'é': 'e', 'è': 'e', 'ê': 'e', 'ë': 'e',
    'í': 'i', 'ì': 'i', 'î': 'i', 'ï': 'i',
    'ó': 'o', 'ò': 'o', 'ô': 'o', 'õ': 'o', 'ö': 'o',
    'ú': 'u', 'ù': 'u', 'û': 'u', 'ü': 'u',
    'ç': 'c', 'ñ': 'n',
  };
  final semParenteses =
      titulo.toLowerCase().replaceAll(RegExp(r'\([^)]*\)'), ' ');
  final limpo = StringBuffer();
  for (final letra in semParenteses.split('')) {
    limpo.write(acentos[letra] ?? letra);
  }
  return limpo
      .toString()
      .replaceAll(RegExp(r'[^a-z0-9]+'), ' ')
      .trim()
      .replaceAll(RegExp(r'\s+'), ' ');
}

/// Em Alta curado: devolve os livros pedidos na ordem de
/// titulosEmAltaBiblioteca, so os que existem na colecao e tem
/// capa. Livro faltando nao e trocado por outro qualquer, a
/// secao mostra os que achou e o teste de trava cobra os 10 na
/// reserva embutida.
List<LivroBiblioteca> selecionarEmAltaBiblioteca(
    List<LivroBiblioteca> livros) {
  final porTitulo = <String, LivroBiblioteca>{};
  for (final livro in livros) {
    if (livro.capa.isEmpty) continue;
    porTitulo.putIfAbsent(
        _normalizarTituloBiblioteca(livro.titulo), () => livro);
  }
  final emAlta = <LivroBiblioteca>[];
  for (final titulo in titulosEmAltaBiblioteca) {
    final chave = _normalizarTituloBiblioteca(titulo);
    var livro = porTitulo[chave];
    if (livro == null) {
      for (final apelido in _apelidosEmAltaBiblioteca[chave] ?? const []) {
        livro = porTitulo[apelido];
        if (livro != null) break;
      }
    }
    if (livro != null) emAlta.add(livro);
  }
  return emAlta;
}

String _txt(Object? v) => v?.toString().trim() ?? '';

class ColecaoBiblioteca {
  const ColecaoBiblioteca(
      this.id, this.nome, this.tabela, this.select, this.titulo, this.capa,
      {this.autor, this.area, this.ordem});
  final String id;
  final String nome;
  final String tabela;
  final String select;
  final String titulo;
  final String capa;
  final String? autor;
  final String? area;
  final String? ordem;
}

// COLECOES de src/lib/bibliotecaColecoes.ts, mesmos selects e ordens.
const colecoesBiblioteca = <ColecaoBiblioteca>[
  ColecaoBiblioteca(
      'areas',
      'Áreas do Direito',
      'biblioteca_estudos',
      'id, tema, area, capa_livro, link, download, ordem, capa_horizontal, ano_lancamento, editora, sobre',
      'tema',
      'capa_livro',
      area: 'area',
      ordem: 'ordem'),
  ColecaoBiblioteca(
      'classicos',
      'Clássicos do Direito',
      'biblioteca_classicos',
      'id, livro, autor, imagem, link, download, pdf_claro_url, pdf_escuro_url, capa_horizontal, ano_lancamento, editora, sobre',
      'livro',
      'imagem',
      autor: 'autor',
      ordem: 'livro'),
  ColecaoBiblioteca(
      'lideranca',
      'Liderança',
      'biblioteca_lideranca',
      'id, livro, autor, imagem, link, download, pdf_claro_url, pdf_escuro_url, capa_horizontal, ano_lancamento, editora, sobre',
      'livro',
      'imagem',
      autor: 'autor',
      ordem: 'livro'),
  ColecaoBiblioteca(
      'oab',
      'OAB',
      'biblioteca_oab',
      'id, area, ordem, tema, capa_livro, link, download, capa_horizontal, ano_lancamento, editora, sobre',
      'tema',
      'capa_livro',
      area: 'area',
      ordem: 'ordem'),
  ColecaoBiblioteca(
      'oratoria',
      'Oratória',
      'biblioteca_oratoria',
      'id, area, livro, autor, capa_livro, link, download, capa_horizontal, ano_lancamento, editora, sobre',
      'livro',
      'capa_livro',
      autor: 'autor',
      area: 'area',
      ordem: 'id'),
];

class LivroBiblioteca {
  const LivroBiblioteca({
    required this.id,
    required this.titulo,
    required this.colecaoId,
    this.autor = '',
    this.area = '',
    this.capa = '',
    this.pdf = '',
    this.ano = '',
    this.editora = '',
    this.capaHorizontal = '',
    this.sobre = '',
  });
  final Object? id;
  final String titulo;
  final String colecaoId;
  final String autor;
  final String area;
  final String capa;
  final String pdf;
  final String ano;
  final String editora;
  final String capaHorizontal;
  final String sobre;

  /// Nome real da colecao, o label de COLECOES no real, resolvido do
  /// colecaoId. Livro do aparelho nao tem colecao do acervo.
  String get colecaoNome =>
      colecoesBiblioteca.where((c) => c.id == colecaoId).firstOrNull?.nome ??
      'Meus PDFs';

  String get chave => '$colecaoId-$id';

  Map<String, dynamic> toJson() => {
        'id': id,
        'titulo': titulo,
        'colecaoId': colecaoId,
        'autor': autor,
        'area': area,
        'capa': capa,
        'pdf': pdf,
        'ano': ano,
        'editora': editora,
        'capaHorizontal': capaHorizontal,
        'sobre': sobre,
      };

  factory LivroBiblioteca.fromJson(Map<String, dynamic> j) => LivroBiblioteca(
        id: j['id'],
        titulo: _txt(j['titulo']),
        colecaoId: _txt(j['colecaoId']),
        autor: _txt(j['autor']),
        area: _txt(j['area']),
        capa: normalizarUrlR2Compartilhado(_txt(j['capa'])),
        pdf: normalizarUrlR2Compartilhado(_txt(j['pdf'])),
        // Cache antigo e linha crua do Supabase usam os nomes da tabela.
        ano: _txt(j['ano'] ?? j['ano_lancamento']),
        editora: _txt(j['editora']),
        capaHorizontal: normalizarUrlR2Compartilhado(
            _txt(j['capaHorizontal'] ?? j['capa_horizontal'])),
        sobre: _txt(j['sobre']),
      );
}

/// Sobre criado na hora quando a linha do Supabase vem sem sinopse
/// ou quando o livro nasce da reserva embutida, caso de hoje: as
/// cinco tabelas biblioteca_* ainda não existem no Supabase
/// Estudos, conferido em 2026-12-18 com 404 nas cinco, então ano e
/// sobre chegavam vazios e o detalhe mostrava traço e sinopse
/// indisponível. O texto usa só título, autor, area e colecao
/// reais do item, sem inventar fato da obra. Quando o banco
/// trouxer sobre de verdade, ele manda e este texto nem aparece.
String sobreReservaLivro(LivroBiblioteca livro) {
  if (livro.sobre.trim().isNotEmpty) return livro.sobre.trim();
  final partes = <String>[
    if (livro.autor.trim().isNotEmpty)
      '"${livro.titulo}", de ${livro.autor.trim()}, faz parte da coleção ${livro.colecaoNome} da Biblioteca.'
    else
      '"${livro.titulo}" faz parte da coleção ${livro.colecaoNome} da Biblioteca.',
    if (livro.area.trim().isNotEmpty)
      'Leitura de ${livro.area.trim()}, indicada para estudar o tema com calma, marcar a página e voltar de onde parou.',
    'Abra em Ler agora e use capítulos, miniaturas, busca no texto, marcador e zoom no leitor.',
  ];
  return partes.join(' ');
}

/// Ano exibido na ficha: ano real da linha quando existe, senão
/// edição do acervo digital, nunca ano inventado.
String anoExibicaoLivro(LivroBiblioteca livro, [String anoBanco = '']) {
  final ano = anoBanco.trim().isNotEmpty ? anoBanco.trim() : livro.ano.trim();
  return ano.isEmpty ? 'Acervo digital' : ano;
}

LivroBiblioteca normalizarLivroBiblioteca(
    Map<String, dynamic> r, ColecaoBiblioteca c) {
  final download = _txt(r['download']);
  final claro = _txt(r['pdf_claro_url']);
  final escuro = _txt(r['pdf_escuro_url']);
  return LivroBiblioteca(
    id: r['id'],
    titulo: _txt(r[c.titulo]),
    colecaoId: c.id,
    autor: c.autor == null ? '' : _txt(r[c.autor]),
    area: c.area == null ? '' : _txt(r[c.area]),
    capa: normalizarUrlR2Compartilhado(_txt(r[c.capa])),
    pdf: normalizarUrlR2Compartilhado(claro.isNotEmpty
        ? claro
        : escuro.isNotEmpty
            ? escuro
            : download.isNotEmpty
                ? download
                : _txt(r['link'])),
    ano: _txt(r['ano_lancamento']),
    editora: _txt(r['editora']),
    capaHorizontal: normalizarUrlR2Compartilhado(_txt(r['capa_horizontal'])),
    sobre: _txt(r['sobre']),
  );
}

/// Sem [limite], a colecao inteira por range em loop: Areas
/// tem 475 livros e limite de 300 ou 400 escondia o resto da
/// busca e da colecao. Com limite, teto assumido de quem
/// chamou, por exemplo o detalhe de um livro so.
Future<List<Map<String, dynamic>>> buscarBiblioteca(String tabela,
    {required String select,
    String? ordem,
    Map<String, Object> filtros = const {},
    int? limite}) async {
  if (_anonKey.isEmpty) {
    throw StateError('Chave publica nao configurada nesta build.');
  }
  return paginarPostgrest(
    (inicio, fim) {
      dynamic q = Supabase.instance.client.from(tabela).select(select);
      filtros.forEach((k, v) => q = q.eq(k, v));
      if (ordem != null) q = q.order(ordem, ascending: true);
      q = q.order('id', ascending: true);
      return q.range(inicio, fim).timeout(const Duration(seconds: 12));
    },
    limiteTotal: limite,
  );
}

Future<List<LivroBiblioteca>> livrosDaColecaoRedeBiblioteca(ColecaoBiblioteca c,
    {int? limite}) async {
  final rows =
      await buscarBiblioteca(c.tabela, select: c.select, ordem: c.ordem, limite: limite);
  final livros = rows
      .map((r) => normalizarLivroBiblioteca(r, c))
      .where((l) => l.titulo.isNotEmpty)
      .toList();
  // Colecao cortada por limite nunca sobrescreve o cache inteiro.
  if (limite == null) {
    BibliotecaCache.guardarColecao(c.id, livros, daRede: true);
  }
  return livros;
}


/// Reserva embutida real da Biblioteca. Causa da tela vazia no
/// preview: sem chave publica ou com tabelas ainda nao importadas
/// no Supabase Estudos, a consulta falhava e nao havia catalogo
/// local. O indice de capas ja vem na build com 475 estudos e 69
/// capas do padrao classicos, separadas em 41 classicos, 28 de
/// lideranca e 1 de oratoria ja linkavel, com Comunicacao
/// Nao-Violenta presente em classicos e oratoria na origem.
/// Daqui nascem titulo, area, capa embutida e PDF no R2
/// compartilhado, biblioteca/estudos/<area>/<livro>.pdf, padrao
/// conferido respondendo. Banco novo continua fonte principal e
/// atualiza por cima quando responder com livros.
/// Autor, ano e sobre dos clássicos mais procurados, para a ficha
/// não nascer vazia enquanto a tabela do banco não existe no
/// Supabase Estudos. Ano e o da primeira publicação da obra.
const _classicosConhecidos = <String, (String, String, String)>{
  'a-era-dos-direitos': (
    'Norberto Bobbio',
    '1990',
    'Norberto Bobbio examina como os direitos humanos nasceram, se multiplicaram e passaram a exigir proteção concreta do Estado e da sociedade. Leitura central para entender direitos fundamentais, democracia e cidadania.'
  ),
  'dos-delitos-e-das-penas': (
    'Cesare Beccaria',
    '1764',
    'Cesare Beccaria critica penas cruéis e defende proporcionalidade, legalidade e prevenção do crime. Marco do Direito Penal moderno.'
  ),
  'o-principe': (
    'Nicolau Maquiavel',
    '1532',
    'Nicolau Maquiavel analisa poder, governo e estratégia política com olhar realista sobre como Estados se mantêm e se perdem.'
  ),
  'o-contrato-social': (
    'Jean-Jacques Rousseau',
    '1762',
    'Jean-Jacques Rousseau defende que a autoridade legítima nasce do pacto entre cidadãos livres, base da vontade geral e da soberania popular.'
  ),
  'o-espirito-das-leis': (
    'Montesquieu',
    '1748',
    'Montesquieu estuda leis, costumes e instituições e formula a separação dos poderes, referência para o constitucionalismo moderno.'
  ),
  'o-leviata': (
    'Thomas Hobbes',
    '1651',
    'Thomas Hobbes explica a origem do Estado como pacto para sair da guerra de todos contra todos e garantir segurança e ordem.'
  ),
  'a-republica': (
    'Platão',
    'c. 380 a.C.',
    'Platão discute justiça, educação e a cidade ideal em diálogo, fundamento da filosofia política ocidental.'
  ),
  'etica-a-nicomaco': (
    'Aristóteles',
    'c. 340 a.C.',
    'Aristóteles investiga virtude, hábito e felicidade, com a justiça como virtude central da vida em comum.'
  ),
  'a-riqueza-das-nacoes': (
    'Adam Smith',
    '1776',
    'Adam Smith funda a economia moderna ao estudar trabalho, mercado, preço e o papel do Estado.'
  ),
  'a-luta-pelo-direito': (
    'Rudolf von Ihering',
    '1872',
    'Rudolf von Ihering defende que direito se conquista e se mantêm pela luta de cada pessoa pelos próprios direitos.'
  ),
  'teoria-pura-do-direito': (
    'Hans Kelsen',
    '1934',
    'Hans Kelsen apresenta o Direito como sistema de normas em hierarquia, com a norma fundamental no topo da pirâmide jurídica.'
  ),
  'vigiar-e-punir': (
    'Michel Foucault',
    '1975',
    'Michel Foucault analisa prisão, disciplina e poder, mostrando como instituições moldam corpos e comportamentos.'
  ),
  'o-caso-dos-exploradores-de-cavernas': (
    'Lon L. Fuller',
    '1949',
    'Cinco exploradores presos numa caverna matam um companheiro para sobreviver e o julgamento expõe, voto a voto, o choque entre letra da lei, finalidade da norma e justiça do caso concreto.'
  ),
  'como-as-democracias-morrem': (
    'Steven Levitsky e Daniel Ziblatt',
    '2018',
    'Steven Levitsky e Daniel Ziblatt mostram como democracias podem ruir por dentro, com líderes eleitos enfraquecendo instituições, regras e tolerância entre adversários.'
  ),
  'introducao-ao-estudo-do-direito': (
    'Tercio Sampaio Ferraz Jr.',
    '',
    'Tercio Sampaio Ferraz Jr. apresenta o Direito como técnica, decisão e dominação, ligando norma, interpretação e poder na formação de quem começa a estudar Direito.'
  ),
  'o-mundo-de-sofia': (
    'Jostein Gaarder',
    '1991',
    'Jostein Gaarder conduz Sofia por cartas misteriosas que atravessam a história da filosofia, dos gregos aos pensadores modernos, em forma de romance.'
  ),
  'o-que-e-direito': (
    'Roberto Lyra Filho',
    '1982',
    'Roberto Lyra Filho critica a ideia de Direito como simples conjunto de leis e defende uma visão dialética, ligada à liberdade e às lutas sociais.'
  ),
  '1984': (
    'George Orwell',
    '1949',
    'George Orwell retrata um Estado totalitário que vigia pensamento e linguagem, alerta clássico sobre liberdade e poder.'
  ),
};

/// Lideranca real ja no R2 compartilhado, conferida em
/// 2026-12-19: 28 capas e 28 PDFs claros respondendo no padrao
/// capas/classicos/<slug>.webp e pdfs/classicos/<slug>/claro.pdf.
/// Antes esses 28 apareciam dentro de Classicos e a colecao
/// Lideranca abria vazia sem rede. Titulo e autor vem do seed do
/// acervo, nunca derivados do slug, para nao perder acento.
const _liderancaReserva = <String, (String, String)>{
  'a-fascinante-construcao-do-eu': ('A Fascinante Construção do Eu', 'Augusto Cury'),
  'a-coragem-para-liderar': ('A Coragem para Liderar', 'Brené Brown'),
  'a-prova-de-estresse': ('À Prova de Estresse', 'Mithu Storoni'),
  'a-sutil-arte-de-ligar-o-foda-se': ('A Sutil Arte de Ligar o Foda-se', 'Mark Manson'),
  'ansiedade-2': ('Ansiedade 2', 'Augusto Cury'),
  'armadilhas-da-mente': ('Armadilhas da Mente', 'Augusto Cury'),
  'como-se-libertar-das-relacoes-toxicas': ('Como se Libertar das Relações Tóxicas', 'Lucy Beresford'),
  'controle-o-estresse': ('Controle o Estresse', 'Augusto Cury'),
  'deconstruindo-a-ansiedade': ('Deconstruindo a Ansiedade', 'Judson Brewer'),
  'como-lidar-com-pessoas-dificeis-2': ('Como Lidar com Pessoas Difíceis 2', 'Ruthe Rocha'),
  'faca-seu-cerebro-trabalhar-por-voce': ('Faça Seu Cérebro Trabalhar por Você', 'Renato Alves'),
  'foco': ('Foco', 'Daniel Goleman'),
  'inteligencia-do-carisma': ('Inteligência do Carisma', 'Heni Ozi Cukier'),
  'inteligencia-emocional': ('Inteligência Emocional', 'Daniel Goleman'),
  'inteligencia-emocional-na-formacao-do-lider-de-sucesso': ('Inteligência Emocional na Formação do Líder de Sucesso', 'Daniel Goleman'),
  'mentes-ansiosas': ('Mentes Ansiosas', 'Ana Beatriz Barbosa Silva'),
  'mentes-maquiavelicas': ('Mentes Maquiavélicas', 'Tamás Bereczkei'),
  'mentes-perigosas': ('Mentes Perigosas', 'Ana Beatriz Barbosa Silva'),
  'o-corpo-fala': ('O Corpo Fala', 'Pierre Weil e Roland Tompain'),
  'o-poder-da-autorresponsabilidade': ('O Poder da Autorresponsabilidade', 'Paulo Vieira'),
  'organize-suas-emocoes': ('Organize Suas Emoções', 'J. Alasdair Groves'),
  'os-5-desafios-das-equipes': ('Os 5 Desafios das Equipes', 'Patrick Lencioni'),
  'resiliencia': ('Resiliência', 'Christina Berndt'),
  'radical-candor': ('Radical Candor', 'Kim Scott'),
  'responsabilidade-extrema': ('Responsabilidade Extrema', 'Jocko Willink e Leif Babin'),
  'sabe-estudar': ('Sabe Estudar', 'Claudio Moura Castro'),
  'talvez-voce-deva-conversar-com-alguem': ('Talvez Você Deva Conversar com Alguém', 'Lori Gottlieb'),
  'the-concept-of-law': ('The Concept of Law', 'H. L. A. Hart'),
};

/// Oratoria ja linkavel no R2 em 2026-12-19. Os outros 10 livros
/// do Drive foram baixados, com capa extraida da primeira pagina,
/// e aguardam upload ao R2 no pacote
/// estudos-juridicos-supabase/biblioteca-oratoria-drive. Livro sem
/// PDF respondendo nao entra na reserva para nao abrir 404.
const _oratoriaReserva = <String, (String, String)>{
  'comunicacao-nao-violenta': (
    'Comunicação Não-Violenta',
    'Marshall B. Rosenberg'
  ),
};

Future<List<LivroBiblioteca>> livrosReservaEmbutidaBiblioteca(
    ColecaoBiblioteca c) async {
  final indice = await CapasEmbutidas.carregar();
  final livros = <LivroBiblioteca>[];
  String tituloDe(String slug) {
    final limpo = slug.replaceFirst(RegExp(r'^\d+[-_]'), '');
    const minusculas = {'de', 'da', 'do', 'das', 'dos', 'e', 'em', 'a', 'o'};
    final palavras = limpo.split('-').where((w) => w.isNotEmpty).toList();
    return [
      for (var i = 0; i < palavras.length; i++)
        if (i > 0 && minusculas.contains(palavras[i]))
          palavras[i]
        else
          '${palavras[i][0].toUpperCase()}${palavras[i].substring(1)}'
    ].join(' ');
  }

  String areaDe(String slug) => tituloDe(slug)
      .replaceAll('Direito ', 'Direito ')
      .replaceAll('Processual', 'Processual');
  for (final caminho in indice.keys) {
    if (c.id == 'areas' &&
        caminho.startsWith('/images/biblioteca/estudos/')) {
      final arquivo = caminho.split('/').last.replaceAll('.webp', '');
      final partes = arquivo.split('__');
      if (partes.length != 2) continue;
      final areaSlug = partes[0];
      final slug = partes[1];
      livros.add(LivroBiblioteca(
        id: 'reserva-$arquivo',
        titulo: tituloDe(slug),
        colecaoId: c.id,
        area: areaDe(areaSlug),
        capa: caminho,
        pdf: '$r2BibliotecaCompartilhado/estudos/$areaSlug/$slug.pdf',
      ));
    } else if (caminho.contains('/capas/classicos/')) {
      final slug =
          caminho.split('/').last.replaceAll('.webp', '');
      if (c.id == 'lideranca' && _liderancaReserva.containsKey(slug)) {
        final conhecido = _liderancaReserva[slug]!;
        livros.add(LivroBiblioteca(
          id: 'reserva-lideranca-$slug',
          titulo: conhecido.$1,
          colecaoId: c.id,
          autor: conhecido.$2,
          area: 'Liderança',
          capa: caminho,
          pdf: '$r2BaseCompartilhado/pdfs/classicos/$slug/claro.pdf',
        ));
        continue;
      }
      if (c.id == 'oratoria' && _oratoriaReserva.containsKey(slug)) {
        final conhecido = _oratoriaReserva[slug]!;
        livros.add(LivroBiblioteca(
          id: 'reserva-oratoria-$slug',
          titulo: conhecido.$1,
          colecaoId: c.id,
          autor: conhecido.$2,
          area: 'Oratória e Persuasão',
          capa: caminho,
          pdf: '$r2BaseCompartilhado/pdfs/classicos/$slug/claro.pdf',
        ));
        continue;
      }
      if (c.id != 'classicos' || _liderancaReserva.containsKey(slug)) {
        continue;
      }
      final conhecido = _classicosConhecidos[slug];
      livros.add(LivroBiblioteca(
        id: 'reserva-classico-$slug',
        titulo: tituloDe(slug),
        colecaoId: c.id,
        autor: conhecido?.$1 ?? '',
        area: 'Clássicos do Direito',
        capa: caminho,
        ano: conhecido?.$2 ?? '',
        sobre: conhecido?.$3 ?? '',
        // Caminho real no bucket, conferido nos 69 classicos:
        // pdfs/classicos/<livro>/claro.pdf. O caminho antigo,
        // biblioteca/classicos/<livro>.pdf, não existe e dava 404.
        pdf: '$r2BaseCompartilhado/pdfs/classicos/$slug/claro.pdf',
      ));
    }
  }
  livros.sort((a, b) => a.titulo.compareTo(b.titulo));
  return livros;
}

/// Livros ja guardados na memoria da sessao, sem esperar
/// rede nem disco. Serve para abrir Ver todos na hora com o
/// que ja existe e completar quando a carga termina.
List<LivroBiblioteca> livrosBibliotecaCacheMemoria() {
  final vistos = <String>{};
  return [
    for (final colecao in colecoesBiblioteca)
      for (final livro
          in BibliotecaCache.colecoes[colecao.id] ?? const <LivroBiblioteca>[])
        if (vistos.add(livro.pdf.isNotEmpty ? livro.pdf : livro.chave))
          livro,
  ];
}

final _revalidacoesBiblioteca = <String, Future<void>>{};
final _ultimaRevalidacaoBiblioteca = <String, DateTime>{};
Future<List<LivroBiblioteca>>? _cargaCatalogoBiblioteca;

void _revalidarColecaoBiblioteca(ColecaoBiblioteca colecao) {
  final ultima = _ultimaRevalidacaoBiblioteca[colecao.id];
  if (BibliotecaCache.colecaoFresca(colecao.id) ||
      _revalidacoesBiblioteca.containsKey(colecao.id) ||
      (ultima != null &&
          DateTime.now().difference(ultima) <
              BibliotecaCache.prazoRevalidacao)) {
    return;
  }
  _ultimaRevalidacaoBiblioteca[colecao.id] = DateTime.now();
  late final Future<void> futuro;
  futuro = () async {
    try {
      await livrosDaColecaoRedeBiblioteca(colecao);
    } catch (_) {
      // Cache continua valendo sem rede.
    } finally {
      if (identical(_revalidacoesBiblioteca[colecao.id], futuro)) {
        _revalidacoesBiblioteca.remove(colecao.id);
      }
    }
  }();
  _revalidacoesBiblioteca[colecao.id] = futuro;
}

Future<List<LivroBiblioteca>> _livrosColecaoCachePrimeiro(
    ColecaoBiblioteca colecao) async {
  final memoria = BibliotecaCache.colecoes[colecao.id];
  if (memoria != null && memoria.isNotEmpty) {
    _revalidarColecaoBiblioteca(colecao);
    return memoria;
  }
  final persistida = await BibliotecaCache.colecaoPersistida(colecao.id);
  if (persistida != null && persistida.isNotEmpty) {
    _revalidarColecaoBiblioteca(colecao);
    return persistida;
  }
  try {
    final rede = await livrosDaColecaoRedeBiblioteca(colecao);
    if (rede.isNotEmpty) return rede;
  } catch (_) {
    // Sem chave, sem tabela ou sem rede cai na reserva.
  }
  final reserva = await livrosReservaEmbutidaBiblioteca(colecao);
  if (reserva.isNotEmpty) {
    BibliotecaCache.guardarColecao(colecao.id, reserva);
    return reserva;
  }
  return const [];
}

/// Livros de todas as colecoes para a busca geral do Inicio e
/// para os audiobooks. Regra 705: cache primeiro, com o
/// frescor de 30 minutos que a Biblioteca ja tinha. Antes
/// cada montagem da secao baixava as 5 colecoes inteiras de
/// novo. Colecao guardada volta na hora e revalida em
/// segundo plano so com o prazo vencido. O select completo
/// fica, porque sobre aparece na descricao do audiobook e
/// na ficha do livro, entao tirar a coluna nao era seguro.
/// Cargas ao mesmo tempo dividem o mesmo futuro.
Future<List<LivroBiblioteca>> carregarLivrosBibliotecaVacatio() {
  final emAndamento = _cargaCatalogoBiblioteca;
  if (emAndamento != null) return emAndamento;
  late final Future<List<LivroBiblioteca>> futuro;
  futuro = () async {
    try {
      final listas = await Future.wait([
        for (final colecao in colecoesBiblioteca)
          _livrosColecaoCachePrimeiro(colecao)
              .catchError((_) => <LivroBiblioteca>[]),
      ]);
      final vistos = <String>{};
      return [
        for (final livro in listas.expand((l) => l))
          if (vistos.add(livro.pdf.isNotEmpty ? livro.pdf : livro.chave))
            livro,
      ];
    } finally {
      if (identical(_cargaCatalogoBiblioteca, futuro)) {
        _cargaCatalogoBiblioteca = null;
      }
    }
  }();
  _cargaCatalogoBiblioteca = futuro;
  return futuro;
}

/// Cache da Biblioteca igual ao real, que hidrata do cache persistido
/// e atualiza em segundo plano: memoria da sessao, aparelho entre
/// aberturas e capas embutidas na build. Abrir nunca espera a rede
/// com spinner, a tela nasce com cache ou skeleton instantaneo.
/// Estado local igual ao real: favoritos, recentes e leitura em andamento
/// persistem no aparelho, sem fingir sincronizacao que não existe aqui.
class BibliotecaLocal {
  static const _kFav = 'biblioteca_favoritos_v1';
  static const _kRec = 'biblioteca_recentes_v1';
  static const _kMeus = 'biblioteca_meus_pdfs_v1';

  static Future<List<LivroBiblioteca>> _ler(String chave) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(chave);
    if (raw == null || raw.isEmpty) return [];
    try {
      return (jsonDecode(raw) as List)
          .cast<Map<String, dynamic>>()
          .map(LivroBiblioteca.fromJson)
          .toList();
    } catch (_) {
      return [];
    }
  }

  static Future<void> _gravar(
      String chave, List<LivroBiblioteca> livros) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
        chave, jsonEncode(livros.map((l) => l.toJson()).toList()));
  }

  static Future<List<LivroBiblioteca>> favoritos() => _ler(_kFav);
  static Future<List<LivroBiblioteca>> recentes() => _ler(_kRec);
  static Future<List<LivroBiblioteca>> meusPdfs() => _ler(_kMeus);

  static Future<bool> ehFavorito(LivroBiblioteca livro) async =>
      (await favoritos()).any((l) => l.chave == livro.chave);

  static Future<bool> alternarFavorito(LivroBiblioteca livro) async {
    final lista = await favoritos();
    final existe = lista.any((l) => l.chave == livro.chave);
    if (existe) {
      lista.removeWhere((l) => l.chave == livro.chave);
    } else {
      lista.insert(0, livro);
    }
    await _gravar(_kFav, lista);
    if (_anonKey.isNotEmpty) {
      try {
        final db = Supabase.instance.client;
        final uid = db.auth.currentUser?.id;
        if (uid != null) {
          if (existe) {
            await db.from('biblioteca_favoritos').delete().eq('user_id', uid).eq('livro_key', livro.chave);
          } else {
            await db.from('biblioteca_favoritos').insert({
              'user_id': uid,
              'livro_key': livro.chave,
              'categoria': livro.colecaoNome,
            });
          }
        }
      } catch (erro, stack) { registrarErroEstudos(erro, stack, 'biblioteca'); }
    }
    return !existe;
  }

  static Future<void> registrarRecente(LivroBiblioteca livro) async {
    final lista = await recentes();
    lista.removeWhere((l) => l.chave == livro.chave);
    lista.insert(0, livro);
    await _gravar(_kRec, lista.take(30).toList());
  }

  static Future<void> adicionarMeuPdf(String titulo, String url) async {
    final lista = await meusPdfs();
    lista.insert(
        0,
        LivroBiblioteca(
            id: DateTime.now().millisecondsSinceEpoch,
            titulo: titulo,
            colecaoId: 'meus-pdfs',
            pdf: url));
    await _gravar(_kMeus, lista);
  }
}

/// Icone Biblioteca do rodape: livro aberto, pedido de Mason.
class IconeBiblioteca extends StatelessWidget {
  const IconeBiblioteca({super.key, this.size = 24, this.color = Colors.white});
  final double size;
  final Color color;
  @override
  Widget build(BuildContext context) => Icon(
        Icons.menu_book_outlined,
        key: const Key('rodape-icone-biblioteca'),
        size: size,
        color: color,
      );
}

typedef AbrirPdf = void Function(String titulo, String url);

/// Abrir o leitor levando o livro. A pagina continua no deslize
/// solido global e so a capa do livro voa com o Hero padrao do
/// Flutter, do detalhe para a miniatura do leitor.
typedef AbrirPdfLivro = void Function(
    String titulo, String url, LivroBiblioteca livro,
    {Object? heroTagCapa});

/// Abrir o detalhe do livro tocado. A tag identifica a capa
/// tocada, porque o mesmo livro pode aparecer em varias secoes
/// da Biblioteca ao mesmo tempo e Hero nao aceita tag repetida
/// na mesma rota.
typedef AbrirLivroBiblioteca = void Function(LivroBiblioteca livro,
    {Object? heroTagCapa});

/// Tag unica da capa por origem e posicao na lista. Origem sem
/// posicao repetiria a tag quando o mesmo livro aparece duas
/// vezes na mesma secao.
Object tagHeroCapaBiblioteca(String origem, LivroBiblioteca livro) =>
    'capa-biblioteca:$origem:${livro.colecaoId}:${livro.id ?? livro.titulo}';

/// Capa do livro com o Hero padrao do Flutter. E a unica
/// excecao de Hero do aplicativo, ordem de Mason em 2026-12-19:
/// so capa de livro da Biblioteca voa, lista para detalhe e
/// detalhe para leitor. Pagina, aba e o resto continuam no
/// deslize solido global, sem Hero.
class CapaHeroBiblioteca extends StatelessWidget {
  const CapaHeroBiblioteca(this.livro,
      {super.key, required this.tag, this.raio = 12});
  final LivroBiblioteca livro;
  final Object tag;
  final double raio;
  @override
  Widget build(BuildContext context) => Hero(
        tag: tag,
        child: Material(
          type: MaterialType.transparency,
          child: CapaLivroBiblioteca(livro, raio: raio),
        ),
      );
}

/// Capa publica do livro, a mesma resolucao de asset e rede do
/// cartao. Com [heroTag], voa igual as capas da Biblioteca.
class CapaLivroBiblioteca extends StatelessWidget {
  const CapaLivroBiblioteca(this.livro,
      {super.key, this.raio = 12, this.heroTag});
  final LivroBiblioteca livro;
  final double raio;
  final Object? heroTag;
  @override
  Widget build(BuildContext context) => heroTag == null
      ? CapaLivroInternaBiblioteca(livro, raio: raio)
      : CapaHeroBiblioteca(livro, tag: heroTag!, raio: raio);
}

/// Capas dos livros mini dentro da build, ordem de Wesley
/// em 2026-12-23 regra 489: as 544 capas em 220px e o indice
/// moram em assets/capas-mini e abrem na hora, sem rede e
/// sem esperar indice do servidor. A capa cheia 400px segue
/// no R2 aplicativo-midias em capas/ e entra por cima da
/// mini quando baixa, com cache local pelo conteudo_remoto.
/// Capa relativa (/images/...) resolve pelo indice embutido,
/// era o erro dos cards vazios. Os originais continuam no
/// disco em assets/capas para a subida, sem declarar a pasta
/// pesada no pubspec. Indice embutido falhando, tenta o do
/// R2 como reserva honesta. Indice vazio nao fica guardado.
String assetCapaMiniLivro(String arquivo) =>
    'assets/capas-mini/$arquivo';

class CapasEmbutidas {
  static Future<Map<String, String>>? _futuro;
  static Map<String, String>? _indicePronto;

  /// Indice ja resolvido nesta sessao, para capa nova nao
  /// nascer em FutureBuilder depois que ele ja chegou.
  static Map<String, String>? get indicePronto => _indicePronto;
  static Future<Map<String, String>> carregar() async {
    final futuro = _futuro ??= () async {
      try {
        final txt =
            await rootBundle.loadString('assets/capas-mini/indice.json');
        if (txt.isNotEmpty) {
          return (jsonDecode(txt) as Map)
              .map((k, v) => MapEntry(k.toString(), v.toString()));
        }
      } catch (_) {}
      try {
        final txt =
            await CacheConteudoRemoto.baixarTexto('capas/indice.json');
        if (txt == null || txt.isEmpty) return <String, String>{};
        return (jsonDecode(txt) as Map)
            .map((k, v) => MapEntry(k.toString(), v.toString()));
      } catch (_) {
        return <String, String>{};
      }
    }();
    final indice = await futuro;
    if (indice.isEmpty && identical(_futuro, futuro)) {
      _futuro = null;
    } else if (indice.isNotEmpty) {
      _indicePronto = indice;
    }
    return indice;
  }
}

/// Largura de decodificacao da capa pelo tamanho exibido,
/// regra 705, em faixas. Mini de 36 pontos em tela de
/// densidade 3 decodifica em 120 pixels e a de 52 em 180,
/// nao nos 420 fixos de antes. Faixa evita variante nova a
/// cada quadro do voo Hero, quando a largura muda sem parar.
/// Sem largura limitada, volta ao teto antigo de 420.
int larguraCacheCapaBiblioteca(double larguraExibida, double densidade) {
  if (!larguraExibida.isFinite || larguraExibida <= 0) return 420;
  final alvo = (larguraExibida * densidade).ceil();
  for (final faixa in const [120, 180, 270, 420, 630, 900]) {
    if (alvo <= faixa) return faixa;
  }
  return 900;
}

class CapaLivroInternaBiblioteca extends StatelessWidget {
  const CapaLivroInternaBiblioteca(this.livro, {this.raio = 16});
  final LivroBiblioteca livro;
  final double raio;

  Widget _capaResolvida(Map<String, String>? indice, int larguraCache) {
    final arquivo = indice?[livro.capa];
    if (arquivo != null) {
      // Mini embutida na hora, regra 489, e capa cheia do R2
      // por cima quando baixa, com cache local. Sem rede, a
      // mini fica. As duas decodificam no tamanho exibido.
      final mini = Image.asset(assetCapaMiniLivro(arquivo),
          fit: BoxFit.cover,
          cacheWidth: larguraCache,
          gaplessPlayback: true,
          errorBuilder: (_, _, _) => _semCapa());
      return ImagemConteudoRemoto(
          url: 'capas/$arquivo',
          fit: BoxFit.cover,
          cacheWidth: larguraCache,
          carregando: mini,
          erro: mini);
    }
    final url = livro.capa.startsWith('http')
        ? livro.capa
        : 'https://vacatio.com.br${livro.capa}';
    return ImagemConteudoRemoto(
        url: url,
        fit: BoxFit.cover,
        cacheWidth: larguraCache,
        carregando: _semCapa(),
        erro: _semCapa());
  }

  @override
  Widget build(BuildContext context) {
    final capa = livro.capa;
    return ClipRRect(
      borderRadius: BorderRadius.circular(raio),
      child: Container(
        color: const Color(0xFF2E3036),
        child: capa.isEmpty
            ? _semCapa()
            : LayoutBuilder(builder: (context, limites) {
                final larguraCache = larguraCacheCapaBiblioteca(
                  limites.maxWidth,
                  MediaQuery.devicePixelRatioOf(context),
                );
                final pronto = CapasEmbutidas.indicePronto;
                if (pronto != null) {
                  return _capaResolvida(pronto, larguraCache);
                }
                return FutureBuilder<Map<String, String>>(
                  future: CapasEmbutidas.carregar(),
                  builder: (context, snap) =>
                      _capaResolvida(snap.data, larguraCache),
                );
              }),
      ),
    );
  }

  Widget _semCapa() => Container(
        decoration: const BoxDecoration(
            gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFF2A0710), Color(0xFF121214)])),
        alignment: Alignment.center,
        padding: const EdgeInsets.all(8),
        child: Text(livro.titulo,
            textAlign: TextAlign.center,
            maxLines: 4,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
                fontSize: 10, color: _mutedTexto, height: 1.25)),
      );
}


class BibliotecaCache {
  static DadosBiblioteca? home;
  static final colecoes = <String, List<LivroBiblioteca>>{};
  // v3: Em Alta curado de Mason, cache antigo guardava os 12
  // primeiros classicos em ordem alfabetica.
  static const _kHome = 'biblioteca_home_cache_v3';
  // v3 em Classicos, Lideranca e Oratoria: a reserva separou os
  // 28 de Lideranca que antes moravam em Classicos e cache velho
  // venceria a reserva nova para sempre sem rede.
  // v4: cache antigo guardava colecao cortada em 300 ou 400
  // livros e venceria a paginacao completa na busca.
  static String _kColecao(String id) => 'biblioteca_colecao_cache_v4_$id';

  // Prazo do cache: abertura instantanea sempre, revalidacao da
  // colecao inteira so depois de 30 minutos. Antes toda abertura
  // da Biblioteca baixava as colecoes de novo em segundo plano.
  static const prazoRevalidacao = Duration(minutes: 30);
  static final _colecaoEm = <String, DateTime>{};
  static DateTime? _homeEm;

  static bool colecaoFresca(String id) {
    final em = _colecaoEm[id];
    return em != null &&
        DateTime.now().difference(em) < prazoRevalidacao;
  }

  static bool get homeFresca =>
      _homeEm != null &&
      DateTime.now().difference(_homeEm!) < prazoRevalidacao;

  static void guardarColecao(String id, List<LivroBiblioteca> livros,
      {bool daRede = false}) {
    if (livros.isEmpty) return;
    colecoes[id] = livros;
    if (daRede) _colecaoEm[id] = DateTime.now();
    unawaited(() async {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
          _kColecao(id), jsonEncode(livros.map((l) => l.toJson()).toList()));
      if (daRede) {
        await prefs.setInt(
            '${_kColecao(id)}_em', DateTime.now().millisecondsSinceEpoch);
      }
    }());
  }

  static Future<List<LivroBiblioteca>?> colecaoPersistida(String id) async {
    final prefs = await SharedPreferences.getInstance();
    final em = prefs.getInt('${_kColecao(id)}_em');
    if (em != null) {
      _colecaoEm[id] = DateTime.fromMillisecondsSinceEpoch(em);
    }
    final raw = prefs.getString(_kColecao(id));
    if (raw == null || raw.isEmpty) return null;
    try {
      final livros = (jsonDecode(raw) as List)
          .cast<Map<String, dynamic>>()
          .map(LivroBiblioteca.fromJson)
          .where((l) => l.titulo.isNotEmpty)
          .toList();
      if (livros.isEmpty) return null;
      colecoes[id] = livros;
      return livros;
    } catch (_) {
      return null;
    }
  }

  static void guardarHome(DadosBiblioteca dados) {
    home = dados;
    _homeEm = DateTime.now();
    unawaited(() async {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_kHome, jsonEncode(dados.toJson()));
      await prefs.setInt(
          '${_kHome}_em', DateTime.now().millisecondsSinceEpoch);
    }());
  }

  static Future<DadosBiblioteca?> homePersistida() async {
    if (home != null) return home;
    final prefs = await SharedPreferences.getInstance();
    final em = prefs.getInt('${_kHome}_em');
    if (em != null) _homeEm = DateTime.fromMillisecondsSinceEpoch(em);
    final raw = prefs.getString(_kHome);
    if (raw == null || raw.isEmpty) return null;
    try {
      home = DadosBiblioteca.fromJson(
          (jsonDecode(raw) as Map).cast<String, dynamic>());
      return home;
    } catch (_) {
      return null;
    }
  }
}


class DadosBiblioteca {
  const DadosBiblioteca(
      {required this.emAlta,
      required this.selecionados,
      required this.materias,
      required this.total,
      this.contagensColecoes = const {}});
  final List<LivroBiblioteca> emAlta;
  final List<LivroBiblioteca> selecionados;
  final List<AreaResumoBiblioteca> materias;
  final int total;
  final Map<String, int> contagensColecoes;

  Map<String, dynamic> toJson() => {
        'emAlta': emAlta.map((l) => l.toJson()).toList(),
        'selecionados': selecionados.map((l) => l.toJson()).toList(),
        'materias': materias.map((m) => m.toJson()).toList(),
        'total': total,
        'contagensColecoes': contagensColecoes,
      };

  factory DadosBiblioteca.fromJson(Map<String, dynamic> j) => DadosBiblioteca(
        emAlta: ((j['emAlta'] as List?) ?? [])
            .cast<Map<String, dynamic>>()
            .map(LivroBiblioteca.fromJson)
            .toList(),
        selecionados: ((j['selecionados'] as List?) ?? [])
            .cast<Map<String, dynamic>>()
            .map(LivroBiblioteca.fromJson)
            .toList(),
        materias: ((j['materias'] as List?) ?? [])
            .cast<Map<String, dynamic>>()
            .map(AreaResumoBiblioteca.fromJson)
            .toList(),
        total: ((j['total'] as num?)?.toInt() ?? totalReservaBibliotecaModelo) ==
                2000
            ? totalReservaBibliotecaModelo
            : (j['total'] as num?)?.toInt() ?? totalReservaBibliotecaModelo,
        // Cache antigo sem contagens abre com mapa vazio e a
        // atualizacao grava os numeros por cima, sem versionar a
        // home e perder a abertura instantanea.
        contagensColecoes: ((j['contagensColecoes'] as Map?) ?? const {})
            .map((k, v) => MapEntry(k.toString(), (v as num?)?.toInt() ?? 0)),
      );
}

class AreaResumoBiblioteca {
  const AreaResumoBiblioteca(this.nome, this.count, this.capa);
  final String nome;
  final int count;
  final String capa;
  Map<String, dynamic> toJson() => {'nome': nome, 'count': count, 'capa': capa};
  factory AreaResumoBiblioteca.fromJson(Map<String, dynamic> j) => AreaResumoBiblioteca(
      _txt(j['nome']), (j['count'] as num?)?.toInt() ?? 0, _txt(j['capa']));
}

/// Concursos de src/lib/bibliotecaConcursos.ts: mesmas capas, cores e
/// areas reais de cada prova. Contagem e soma real das areas no acervo.

class ZoomRapidoBiblioteca extends StatefulWidget {
  const ZoomRapidoBiblioteca({
    super.key,
    required this.child,
    this.ativo = true,
    this.habilitado = true,
    this.alinhamento = Alignment.center,
    this.chaveEscala,
  });
  final Widget child;
  final bool ativo;
  final bool habilitado;
  final Alignment alinhamento;
  final Key? chaveEscala;
  @override
  State<ZoomRapidoBiblioteca> createState() => _ZoomRapidoBibliotecaState();
}

class _ZoomRapidoBibliotecaState extends State<ZoomRapidoBiblioteca>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controle = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 460),
    value: 1,
  );
  late final Animation<double> _escala = TweenSequence<double>([
    TweenSequenceItem(
      tween: Tween(begin: 1.0, end: 1.08)
          .chain(CurveTween(curve: Curves.easeOutCubic)),
      weight: 45,
    ),
    TweenSequenceItem(
      tween: Tween(begin: 1.08, end: 0.985)
          .chain(CurveTween(curve: Curves.easeInOutCubic)),
      weight: 30,
    ),
    TweenSequenceItem(
      tween: Tween(begin: 0.985, end: 1.0)
          .chain(CurveTween(curve: Curves.easeOutCubic)),
      weight: 25,
    ),
  ]).animate(_controle);
  bool _primeiroQuadro = true;

  void _pulsar() {
    if (!widget.habilitado ||
        !widget.ativo ||
        MediaQuery.disableAnimationsOf(context)) {
      _controle.value = 1;
      return;
    }
    _controle.forward(from: 0);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_primeiroQuadro) {
      _primeiroQuadro = false;
      if (widget.ativo) _pulsar();
    }
  }

  @override
  void didUpdateWidget(ZoomRapidoBiblioteca oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.ativo && !oldWidget.ativo) _pulsar();
  }

  @override
  void dispose() {
    _controle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.habilitado || MediaQuery.disableAnimationsOf(context)) {
      return widget.child;
    }
    return RepaintBoundary(
      child: AnimatedBuilder(
        animation: _escala,
        child: widget.child,
        builder: (context, child) => Transform.scale(
          key: widget.chaveEscala,
          scale: _escala.value,
          alignment: widget.alinhamento,
          child: child,
        ),
      ),
    );
  }
}

/// BibliotecaHero: imagem do filosofo, altura 250, cantos de baixo 32,
/// voltar redondo e titulo no mesmo tamanho das Aulas Interativas,
/// ordem de Mason em 2026-12-19: Biblioteca na primeira linha,
/// Juridica em italico vermelho embaixo e descricao abaixo, tudo na
/// mesma tipografia elegante das Aulas. Sem botoes de atalho no
/// painel: as funcoes ficam na fileira rotulada abaixo da busca.

String txtBiblioteca(Object? v) => v == null ? '' : '$v';
