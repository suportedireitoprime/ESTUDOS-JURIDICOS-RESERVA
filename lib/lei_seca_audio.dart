// Lei Seca em audio, funcao nova do Aprenda em audio, ordem de
// Mason em 2026-12-23: card proprio com animacao e as
// audioaulas da lei seca, artigo por artigo, nas leis mais
// cobradas primeiro. Os artigos vem de vade_mecum_artigos no
// Supabase, com cache local, pela mesma busca do Vade Mecum.
// Os audios entram pelo banco e R2 conforme forem produzidos.
// Ate o audio de um artigo existir, a linha mostra o texto da
// lei e o estado honesto em producao, sem fingir play que nao
// toca.
import 'dart:async';

import 'package:material_ui/material_ui.dart';

import 'conteudo_remoto.dart'
    show buscarArtigosLeiRemota, buscarCatalogoLeisRemoto;
import 'design_vacatio.dart'
    show
        BuscaListaAudioEstudos,
        EsqueletoListaAudioEstudos,
        ExplorarCatalogoVacatio,
        FiltrosListaAudioEstudos,
        GradeDiaADia,
        ItemCatalogoVacatio,
        ItemFolhaAtalhoAprendaAudio,
        ItemListaAudioEstudos,
        PainelAprendaAudioEstudos,
        ProgressoListaAudioEstudos,
        TituloSecaoAudioEstudos,
        acoesPadraoAudioEstudos;
import 'lei_seca_conta.dart';
import 'resumos_contagem_estudos.dart';
import 'lei_seca_cp1a5.dart';
import 'player_modelos.dart'
    show EstudoAudioPlayerEstudos, TermoEstudoPlayerEstudos;
import 'transcricao_modelos.dart'
    show
        FormatoFraseTranscricao,
        FraseTranscricaoEstudos,
        TabelaTranscricaoEstudos;
import 'player_global.dart'
    show FaixaPlayerGlobal, PlayerGlobalVacatio, abrirFolhaPlayerGlobal;
import 'numero_artigo_helper.dart' show numeroArtigoEmbutidoMapaPrime;
import 'peso_cobranca.dart';
import 'rolagem_fluida.dart'
    show AcoesFlutuantesVoltarPesquisarEstudos, subirEFocarBuscaEstudos;
import 'tema_estudos.dart' show BotaoVoltarEstudos, corSuperficieLista;

const _fundo = Color(0xFF181819);
const _muted = Color(0xFF9E9E9E);
const _pagina = 50;

/// Lei da Lei Seca em audio, na ordem das mais cobradas.
class LeiLeiSecaAudio {
  const LeiLeiSecaAudio({
    required this.slug,
    required this.titulo,
    required this.sigla,
    required this.descricao,
    required this.peso,
    required this.cor,
    required this.icone,
    this.categoria = 'Leis Especiais',
    this.totalArtigos = 0,
    this.artigosComAudio,
    this.artigosComAudioaula,
    this.artigosComNarracao,
  });
  final String slug;
  final String titulo;
  final String sigla;
  final String descricao;

  /// Peso de cobranca da lei, 1 baixo, 2 medio, 3 alto.
  final int peso;
  final Color cor;
  final IconData icone;

  /// Categoria do Explorar Catalogo do Vade Mecum.
  final String categoria;

  /// Total real de artigos vindo do catalogo do banco.
  final int totalArtigos;

  /// Artigos com algum audio, da RPC audioaulas_resumo_leis.
  /// Null e contagem ainda nao vinda do banco, a tela omite o
  /// numero em vez do 3 fixo dos pilotos ou zero falso.
  final int? artigosComAudio;
  final int? artigosComAudioaula;
  final int? artigosComNarracao;

  LeiLeiSecaAudio comResumoAudio(ResumoAudioLeiEstudos resumo) =>
      LeiLeiSecaAudio(
        slug: slug,
        titulo: titulo,
        sigla: sigla,
        descricao: descricao,
        peso: peso,
        cor: cor,
        icone: icone,
        categoria: categoria,
        totalArtigos: resumo.totalNumerados > 0
            ? resumo.totalNumerados
            : totalArtigos,
        artigosComAudio: resumo.comAudio,
        artigosComAudioaula: resumo.comAudioaula,
        artigosComNarracao: resumo.comNarracao,
      );
}

/// Leis mais cobradas primeiro, mesma ordem de prioridade das
/// narracoes. Slug igual ao catalogo de leis do aplicativo.
const leisLeiSecaAudioEstudos = <LeiLeiSecaAudio>[
  LeiLeiSecaAudio(
    slug: 'cf88',
    peso: 3,
    categoria: 'Códigos',
    titulo: 'Constituição Federal',
    sigla: 'CF/88',
    descricao: 'A lei maior, direitos e garantias fundamentais',
    cor: Color(0xFFFACC15),
    icone: Icons.account_balance_outlined,
  ),
  LeiLeiSecaAudio(
    slug: 'cp',
    peso: 3,
    categoria: 'Códigos',
    titulo: 'Código Penal',
    sigla: 'CP',
    descricao: 'Crimes e penas, Decreto-Lei nº 2.848/1940',
    cor: Color(0xFFEF4444),
    icone: Icons.gavel_outlined,
  ),
  LeiLeiSecaAudio(
    slug: 'cpc',
    peso: 3,
    categoria: 'Códigos',
    titulo: 'Código de Processo Civil',
    sigla: 'CPC',
    descricao: 'O processo civil do começo ao fim',
    cor: Color(0xFF38BDF8),
    icone: Icons.description_outlined,
  ),
  LeiLeiSecaAudio(
    slug: 'cpp',
    peso: 3,
    categoria: 'Códigos',
    titulo: 'Código de Processo Penal',
    sigla: 'CPP',
    descricao: 'Inquérito, ação penal e julgamento',
    cor: Color(0xFFF97316),
    icone: Icons.balance_outlined,
  ),
  LeiLeiSecaAudio(
    slug: 'cc',
    peso: 2,
    categoria: 'Códigos',
    titulo: 'Código Civil',
    sigla: 'CC',
    descricao: 'Contratos, família, bens e obrigações',
    cor: Color(0xFFF59E0B),
    icone: Icons.handshake_outlined,
  ),
  LeiLeiSecaAudio(
    slug: 'clt',
    peso: 2,
    categoria: 'Códigos',
    titulo: 'CLT',
    sigla: 'CLT',
    descricao: 'Consolidação das Leis do Trabalho',
    cor: Color(0xFF34D399),
    icone: Icons.work_outline,
  ),
  LeiLeiSecaAudio(
    slug: 'cdc',
    peso: 2,
    categoria: 'Códigos',
    titulo: 'Código de Defesa do Consumidor',
    sigla: 'CDC',
    descricao: 'Direitos de quem compra e deveres de quem vende',
    cor: Color(0xFF2DD4BF),
    icone: Icons.shopping_bag_outlined,
  ),
  LeiLeiSecaAudio(
    slug: 'ctn',
    peso: 2,
    categoria: 'Códigos',
    titulo: 'Código Tributário Nacional',
    sigla: 'CTN',
    descricao: 'Impostos, taxas e contribuições',
    cor: Color(0xFFA78BFA),
    icone: Icons.receipt_long_outlined,
  ),
  LeiLeiSecaAudio(
    slug: 'eoab',
    peso: 2,
    categoria: 'OAB',
    titulo: 'Estatuto da OAB',
    sigla: 'EOAB',
    descricao: 'A lei da advocacia, Lei nº 8.906/1994',
    cor: Color(0xFFE61942),
    icone: Icons.school_outlined,
  ),
  LeiLeiSecaAudio(
    slug: 'eca',
    peso: 1,
    categoria: 'Estatutos',
    titulo: 'Estatuto da Criança e do Adolescente',
    sigla: 'ECA',
    descricao: 'Proteção integral de crianças e adolescentes',
    cor: Color(0xFFF472B6),
    icone: Icons.child_care_outlined,
  ),
];

String _txt(Object? v) => v?.toString().trim() ?? '';

/// Categorias do Explorar Catalogo de audio, regra 465.
/// Constituicoes saiu: so a Constituicao Federal tem audio e
/// ela fica no Dia a Dia e em Codigos. Sumulas nao e categoria
/// de leis. Categoria vazia nao aparece na tela.
const categoriasLeiSecaAudioEstudos = <String>[
  'Códigos',
  'Estatutos',
  'Leis Penais',
  'OAB',
  'Ordinárias',
  'Complementares',
  'Decretos',
  'Decretos-Leis',
  'Leis Especiais',
  'Medidas Provisórias',
];

/// Itens proprios do catalogo de audio, sem Constituicoes e
/// sem Sumulas, regra 465.
const itensCatalogoLeiSecaAudioEstudos = <ItemCatalogoVacatio>[
  ItemCatalogoVacatio('Códigos', Icons.menu_book, Color(0xFF3B82F6)),
  ItemCatalogoVacatio(
    'Estatutos',
    Icons.description_outlined,
    Color(0xFFF59E0B),
  ),
  ItemCatalogoVacatio('Leis Penais', Icons.gavel, Color(0xFFEF4444)),
  ItemCatalogoVacatio('OAB', Icons.school_outlined, Color(0xFFEC4899)),
  ItemCatalogoVacatio('Ordinárias', Icons.article_outlined, Color(0xFF06B6D4)),
  ItemCatalogoVacatio(
    'Complementares',
    Icons.bookmark_border,
    Color(0xFF6366F1),
  ),
  ItemCatalogoVacatio('Decretos', Icons.approval_outlined, Color(0xFF14B8A6)),
  ItemCatalogoVacatio(
    'Decretos-Leis',
    Icons.fact_check_outlined,
    Color(0xFFF97316),
  ),
  ItemCatalogoVacatio(
    'Leis Especiais',
    Icons.auto_awesome_outlined,
    Color(0xFFE11D48),
  ),
  ItemCatalogoVacatio('Medidas Provisórias', Icons.schedule, Color(0xFF7C3AED)),
];

/// Principais codigos, o Dia a Dia do Vade Mecum, nesta ordem.
/// A CF continua aqui, slug cf no banco e cf88 no conhecido.
const slugsPrincipaisLeiSecaAudio = <String>[
  'cf88',
  'cpc',
  'cc',
  'clt',
  'cp',
  'cpp',
  'ctn',
  'cdc',
];

/// Slug do banco para o slug conhecido aprovado.
const aliasesSlugLeiSecaAudio = <String, String>{
  'cf': 'cf88',
  'estatuto-oab': 'eoab',
  'estatuto-eca': 'eca',
};

bool ehConstituicaoAntigaLeiSecaAudio(String slug) =>
    slug.startsWith('constituicao-');

int _inteiroCatalogo(Object? v) =>
    v is num ? v.toInt() : int.tryParse('${v ?? ''}') ?? 0;

/// Categoria pela coluna real categoria de vade_mecum_leis,
/// regra 465. A tabela nao tem tipo nem descricao, causa dos
/// zeros de OAB e das contagens erradas do print. Cada lei
/// cai em exatamente uma categoria, constituicao antiga fora.
String categoriaLeiSecaAudioDeLinha(Map<String, dynamic> linha) {
  final categoria = _txt(linha['categoria']).toLowerCase();
  final tipo = _txt(linha['tipo']).toLowerCase();
  final nome = _txt(linha['nome'] ?? linha['titulo']);
  final ementa = _txt(linha['ementa'] ?? linha['descricao']);
  final slug = _txt(linha['slug'] ?? linha['id']).toLowerCase();
  if (categoria == 'constituicao' || ehConstituicaoAntigaLeiSecaAudio(slug)) {
    return '';
  }
  if (slug == 'cf' || slug == 'cf88') return 'Códigos';
  if (categoria == 'codigo' || tipo.contains('codigo')) return 'Códigos';
  if (categoria == 'oab' || tipo.contains('oab') || slug.contains('oab')) {
    return 'OAB';
  }
  if (categoria == 'estatuto' ||
      tipo.contains('estatuto') ||
      nome.startsWith('Estatuto')) {
    return 'Estatutos';
  }
  const penais = {
    'lci',
    'lei-abuso-autoridade',
    'lei-antiterrorismo',
    'lei-contravencoes',
    'lei-crimes-ambientais',
    'lei-crimes-democraticos',
    'lei-crimes-financeiro',
    'lei-crimes-hediondos',
    'lei-crimes-responsabilidade',
    'lei-crimes-transnacionais',
    'lei-crimes-tributario',
    'lei-drogas',
    'lei-feminicidio',
    'lei-henry-borel',
    'lei-identificacao-criminal',
    'lei-interceptacao-telefonica',
    'lei-lavagem-dinheiro',
    'lei-lep',
    'lei-maria-penha',
    'lei-organizacoes-criminosas',
    'lei-pacote-anticrime',
    'lei-prisao-temporaria',
    'lei-tortura',
    'lpt',
    'lrac',
    'estatuto-roma',
    'lep',
    'lmp',
    'ld',
    'loc',
    'laa',
    'lit',
    'lch',
    'ltort',
    'lca',
    'llav',
    'lcp',
    'lat',
    'lcsf',
  };
  if (penais.contains(slug)) return 'Leis Penais';
  if (slug.startsWith('lc-') ||
      slug == 'complementar' ||
      slug == 'lei-lrf' ||
      slug == 'lrt' ||
      slug == 'lei-ficha-limpa' ||
      RegExp(r'Lei Complementar', caseSensitive: false).hasMatch(nome)) {
    return 'Complementares';
  }
  const decretosLeis = {
    'lei-desapropriacao',
    'lei-registros-publicos',
    'lei-legislacao-tributaria',
  };
  if (decretosLeis.contains(slug) || ementa.startsWith('Decreto-Lei')) {
    return 'Decretos-Leis';
  }
  if (slug.startsWith('decreto-') || nome.startsWith('Decreto')) {
    return 'Decretos';
  }
  if (nome.contains('Medida Provisória') ||
      ementa.startsWith('Medida Provisória')) {
    return 'Medidas Provisórias';
  }
  const especiais = {
    'cadh',
    'convencao-belem-para',
    'convencao-cedaw-mulher',
    'convencao-cerd-racial',
    'convencao-contra-tortura',
    'convencao-genocidio',
    'convencao-viena-tratados',
    'declaracao-cartagena',
    'declaracao-universal-direitos-humanos',
    'pidcp',
    'ec-reforma-previdencia',
    'lei-lgpd',
    'lei-marco-civil',
    'lei-falencia',
    'lei-licitacoes',
    'lcade',
    'lda',
    'ldb',
    'lalp',
    'lalim',
    'lbio',
    'lei-acao-civil-publica',
    'lei-acao-popular',
    'lei-acesso-informacao',
    'lei-adi-adc',
    'lei-adpf',
    'lei-anticorrupcao',
    'lei-arbitragem',
    'lei-habeas-data',
    'lei-improbidade',
    'lei-lindb',
    'lei-mandado-seguranca',
    'lei-mediacao',
    'lei-superendividamento',
    'lle',
    'lmi',
    'lmls',
  };
  if (especiais.contains(slug)) return 'Leis Especiais';
  return 'Ordinárias';
}

IconData _iconeCategoriaLeiSeca(String categoria) => switch (categoria) {
  'Códigos' => Icons.menu_book_outlined,
  'Estatutos' => Icons.description_outlined,
  'Leis Penais' => Icons.gavel_outlined,
  'OAB' => Icons.school_outlined,
  'Complementares' => Icons.bookmark_border,
  'Decretos' => Icons.approval_outlined,
  'Decretos-Leis' => Icons.fact_check_outlined,
  _ => Icons.article_outlined,
};

/// Contagem de audio por lei vem da RPC
/// audioaulas_resumo_leis, 14.038 audioaulas em 150 leis e
/// 20.676 artigos com audio em 170 leis na conferencia de
/// 2026-12-29. Sem RPC, reserva datada so no total agregado
/// do desempenho e numero por lei omitido, nunca o 3 fixo
/// dos pilotos de 2026-12-23 nem zero para lei fora de mapa.

/// Linha do catalogo real vade_mecum_leis vira lei da Lei
/// Seca. Principal conhecido mantem cor, icone, descricao e
/// peso ja aprovados, so ganha total real de artigos.
LeiLeiSecaAudio? leiLeiSecaAudioDeLinha(
  Map<String, dynamic> linha, {
  Map<String, ResumoAudioLeiEstudos> resumoAudio = const {},
}) {
  final slug = _txt(linha['slug'] ?? linha['tabela_nome'] ?? linha['id'])
      .toLowerCase();
  final titulo = _txt(linha['nome'] ?? linha['titulo']);
  if (slug.isEmpty || titulo.isEmpty) return null;
  if (ehConstituicaoAntigaLeiSecaAudio(slug) ||
      _txt(linha['categoria']).toLowerCase() == 'constituicao') {
    return null;
  }
  final slugConhecido = aliasesSlugLeiSecaAudio[slug] ?? slug;
  final total = _inteiroCatalogo(
    linha['total_artigos'] ?? linha['artigos_total'] ?? linha['total'],
  );
  for (final conhecida in leisLeiSecaAudioEstudos) {
    if (conhecida.slug == slugConhecido) {
      return LeiLeiSecaAudio(
        // Slug do banco manda nos artigos e na conta.
        slug: slug,
        titulo: conhecida.titulo,
        sigla: conhecida.sigla,
        descricao: conhecida.descricao,
        peso: conhecida.peso,
        cor: conhecida.cor,
        icone: conhecida.icone,
        categoria: categoriaLeiSecaAudioDeLinha(linha),
        totalArtigos: total,
      ).comResumoSeHouver(resumoAudio, slug);
    }
  }
  final categoria = categoriaLeiSecaAudioDeLinha(linha);
  return LeiLeiSecaAudio(
    slug: slug,
    titulo: titulo,
    sigla: _txt(linha['sigla']).isEmpty
        ? slug.toUpperCase()
        : _txt(linha['sigla']),
    descricao: _txt(linha['descricao']).isEmpty
        ? _txt(linha['ementa'])
        : _txt(linha['descricao']),
    peso: 1,
    cor: const Color(0xFF60A5FA),
    icone: _iconeCategoriaLeiSeca(categoria),
    categoria: categoria,
    totalArtigos: total,
  ).comResumoSeHouver(resumoAudio, slug);
}

extension on LeiLeiSecaAudio {
  LeiLeiSecaAudio comResumoSeHouver(
    Map<String, ResumoAudioLeiEstudos> resumoAudio,
    String slug,
  ) {
    final resumo =
        resumoAudio[slug] ?? resumoAudio[aliasesSlugLeiSecaAudio[slug] ?? ''];
    return resumo == null ? this : comResumoAudio(resumo);
  }
}

/// Artigo da lista da Lei Seca em audio. So artigo de verdade
/// entra, na ordem 1, 2, 3, 4 e assim por diante, igual a
/// lista normal do artigo. Linha de titulo, capitulo ou secao
/// da lei nao vira item da lista, ordem de Mason em
/// 2026-12-23, mesmo filtro que as Pilulas ja usam.
class ArtigoLeiSecaAudio {
  const ArtigoLeiSecaAudio({
    required this.numero,
    required this.epigrafe,
    required this.texto,
    this.audioUrl = '',
    this.audioRoteiro = '',
    this.transcricao = const [],
    this.tabelas = const {},
    this.estudo,
  });
  final String numero;
  final String epigrafe;
  final String texto;

  /// Audioaula Lei Seca gravada no banco, pilotos dos codigos
  /// artigos 1 a 3 ordem Wesley 2026-12-23. Vazio e artigo
  /// ainda em producao, sem fingir play.
  final String audioUrl;
  final String audioRoteiro;
  final List<FraseTranscricaoEstudos> transcricao;
  final Map<int, TabelaTranscricaoEstudos> tabelas;
  final EstudoAudioPlayerEstudos? estudo;
  String get rotulo => 'Art. $numero';
  bool get temAudio => audioUrl.trim().isNotEmpty;
}

Map<String, dynamic> _mapaAudio(Object? v) =>
    v is Map ? Map<String, dynamic>.from(v) : const {};

List<String> _listaTextoAudio(Object? v) =>
    v is List ? [for (final e in v) '$e'] : const [];

/// Linha do banco com audio_* vira transcricao, tabela e
/// estudo do player, mesmo desenho do piloto CP 1 a 5.
({
  List<FraseTranscricaoEstudos> frases,
  Map<int, TabelaTranscricaoEstudos> tabelas,
})
transcricaoLeiSecaDeLinha(Map<String, dynamic> linha) {
  final bruto = _mapaAudio(linha['audio_transcricao']);
  final frases = <FraseTranscricaoEstudos>[];
  final lista = bruto['frases'];
  if (lista is List) {
    for (final item in lista.whereType<Map>()) {
      final f = Map<String, dynamic>.from(item);
      frases.add(
        FraseTranscricaoEstudos(
          paragrafo: _inteiroCatalogo(f['paragrafo']),
          inicio: (f['inicio'] as num?)?.toDouble() ?? 0,
          fim: (f['fim'] as num?)?.toDouble() ?? 0,
          texto: _txt(f['texto']),
          formato: switch (_txt(f['formato'])) {
            'titulo' => FormatoFraseTranscricao.titulo,
            'topico' => FormatoFraseTranscricao.topico,
            'citacao' => FormatoFraseTranscricao.citacao,
            'destaque' => FormatoFraseTranscricao.destaque,
            _ => FormatoFraseTranscricao.paragrafo,
          },
        ),
      );
    }
  }
  final tabelas = <int, TabelaTranscricaoEstudos>{};
  final tabela = _mapaAudio(bruto['tabela']);
  if (tabela.isNotEmpty) {
    tabelas[_inteiroCatalogo(tabela['paragrafo'])] = TabelaTranscricaoEstudos(
      titulo: _txt(tabela['titulo']),
      cabecalho: _listaTextoAudio(tabela['cabecalho']),
      linhas: [
        for (final l in (tabela['linhas'] as List? ?? const []))
          _listaTextoAudio(l),
      ],
    );
  }
  return (frases: frases, tabelas: tabelas);
}

EstudoAudioPlayerEstudos? estudoLeiSecaDeLinha(Map<String, dynamic> linha) {
  final cornell = _mapaAudio(linha['audio_resumo_cornell']);
  final formula = _mapaAudio(linha['audio_formula']);
  final exemplo = _mapaAudio(linha['audio_exemplo']);
  final termosBrutos = linha['audio_termos'];
  final estudo = EstudoAudioPlayerEstudos(
    ideiaTitulo: _txt(linha['audio_ideia_titulo']),
    ideiaCentral: _txt(linha['audio_ideia_central']),
    ideiaComplemento: _txt(linha['audio_ideia_complemento']),
    cornellPerguntas: _listaTextoAudio(cornell['perguntas']),
    cornellAnotacoes: _listaTextoAudio(cornell['anotacoes']),
    cornellSintese: _txt(cornell['sintese']),
    formulaFrase: _txt(formula['frase']),
    formulaExplicacao: _txt(formula['explicacao']),
    formulaPassos: _listaTextoAudio(formula['passos']),
    termos: [
      if (termosBrutos is List)
        for (final t in termosBrutos.whereType<Map>())
          TermoEstudoPlayerEstudos(
            termo: _txt(t['termo']),
            explicacao: _txt(t['explicacao']),
          ),
    ],
    exemploTitulo: _txt(exemplo['titulo']),
    exemploTexto: _txt(exemplo['texto']),
  );
  return estudo.vazio ? null : estudo;
}

/// Linhas da base viram so artigos, sem titulo nem capitulo
/// no meio, sem repetir numero e ordenados pelo numero, com
/// letra depois do numero puro, como 2, 2-A, 3. Na CLT o
/// decreto de aprovacao repete os artigos 1 e 2 antes do
/// Titulo I, vale a ocorrencia ja dentro de um titulo.
List<ArtigoLeiSecaAudio> artigosLeiSecaAudioDeLinhas(
  List<Map<String, dynamic>> linhas,
) {
  final porNumero = <String, (ArtigoLeiSecaAudio, bool)>{};
  var dentroDeTitulo = false;
  for (final linha in linhas) {
    final texto = _txt(linha['texto']);
    if (texto.isEmpty) continue;
    final numero = numeroArtigoEmbutidoMapaPrime(_txt(linha['numero']), texto);
    if (!RegExp(r'^\d').hasMatch(numero)) {
      dentroDeTitulo = true;
      continue;
    }
    final transcricao = transcricaoLeiSecaDeLinha(linha);
    final artigo = ArtigoLeiSecaAudio(
      numero: numero,
      epigrafe: _txt(linha['epigrafe']),
      texto: texto,
      audioUrl: _txt(linha['audio_url']),
      audioRoteiro: _txt(linha['audio_roteiro']),
      transcricao: transcricao.frases,
      tabelas: transcricao.tabelas,
      estudo: estudoLeiSecaDeLinha(linha),
    );
    final existente = porNumero[numero];
    if (existente == null || (!existente.$2 && dentroDeTitulo)) {
      porNumero[numero] = (artigo, dentroDeTitulo);
    }
  }
  int numeroPuro(String n) =>
      int.tryParse(RegExp(r'^\d+').firstMatch(n)?.group(0) ?? '') ?? 0;
  String sufixo(String n) => n.replaceFirst(RegExp(r'^\d+'), '');
  return porNumero.values.map((e) => e.$1).toList()..sort((a, b) {
    final porNumeroArtigo = numeroPuro(a.numero)
        .compareTo(numeroPuro(b.numero));
    return porNumeroArtigo != 0
        ? porNumeroArtigo
        : sufixo(a.numero).compareTo(sufixo(b.numero));
  });
}

/// Tela inicial da funcao: leis mais cobradas primeiro, sem
/// alternancia, igual a primeira tela das Sumulas em audio.
class TelaLeiSecaAudioEstudos extends StatefulWidget {
  const TelaLeiSecaAudioEstudos({
    super.key,
    this.atalhoInicial,
    this.leiSlugInicial,
    this.artigoInicial,
    this.leiNomeInicial,
    this.faixaInicial,
    this.faixaFinal,
  });
  /// Atalho do menu de Audioaulas, regra 702: recentes,
  /// favoritos, continuar ou estatistica, abrindo a tela
  /// real ja nessa secao, uma vez.
  final String? atalhoInicial;
  final String? leiSlugInicial;
  final int? artigoInicial;
  final String? leiNomeInicial;
  // Recorte de Lei Seca do Inicio, regra 644: folha abre ja
  // filtrada na faixa de artigos, Sancoes CP 32 a 95 e
  // Direitos Fundamentais CF 5 a 17.
  final int? faixaInicial;
  final int? faixaFinal;
  @override
  State<TelaLeiSecaAudioEstudos> createState() =>
      _TelaLeiSecaAudioEstudosState();
}

class _TelaLeiSecaAudioEstudosState extends State<TelaLeiSecaAudioEstudos> {
  final _buscaCtrl = TextEditingController();
  final _buscaFoco = FocusNode();
  final _rolagem = ScrollController();
  String _busca = '';
  var _catalogo = <LeiLeiSecaAudio>[];
  var _carregandoCatalogo = true;
  // Campos novos preguiçosos, regra 432.
  Timer? _debounceBuscaCache;
  List<Map<String, dynamic>>? _artigosBuscaCache;
  List<Map<String, dynamic>> get _artigosBusca =>
      _artigosBuscaCache ??= const [];
  set _artigosBusca(List<Map<String, dynamic>> v) => _artigosBuscaCache = v;
  bool? _buscandoArtigosCache;
  bool get _buscandoArtigos => _buscandoArtigosCache ?? false;
  set _buscandoArtigos(bool v) => _buscandoArtigosCache = v;

  @override
  void initState() {
    super.initState();
    _carregarCatalogo();
    final atalho = widget.atalhoInicial;
    if (atalho != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) unawaited(_abrirAtalhoLeiSeca(atalho));
      });
    }
    if (widget.leiSlugInicial != null &&
        (widget.artigoInicial != null || widget.faixaInicial != null)) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) unawaited(_abrirArtigoAtlas());
      });
    }
  }

  /// Atlas, regra 588: Lei Seca abre a folha da lei já filtrada
  /// no artigo escolhido. A folha mostra a contagem real e, se
  /// não houver áudio, o vazio honesto do próprio artigo.
  Future<void> _abrirArtigoAtlas() async {
    final slug = widget.leiSlugInicial!;
    final lei =
        _leiPorSlug(slug) ??
        LeiLeiSecaAudio(
          slug: slug,
          titulo: widget.leiNomeInicial ?? slug.toUpperCase(),
          sigla: slug.toUpperCase(),
          descricao: '',
          peso: 1,
          cor: const Color(0xFF2563EB),
          icone: Icons.menu_book_outlined,
          categoria: 'Códigos',
        );
    await abrirFolhaArtigosLeiSeca(
      context,
      lei: lei,
      artigoInicial: widget.artigoInicial,
      faixaInicial: widget.faixaInicial,
      faixaFinal: widget.faixaFinal,
    );
  }

  Future<void> _carregarCatalogo() async {
    final resultados = await Future.wait<Object>([
      buscarCatalogoLeisRemoto(),
      carregarResumoAudioLeis(),
    ]);
    if (!mounted) return;
    final linhas = resultados[0] as List<Map<String, dynamic>>;
    final resumoAudio = resultados[1] as Map<String, ResumoAudioLeiEstudos>;
    final porSlug = <String, LeiLeiSecaAudio>{};
    for (final linha in linhas) {
      final lei = leiLeiSecaAudioDeLinha(linha, resumoAudio: resumoAudio);
      if (lei != null) porSlug[lei.slug] = lei;
    }
    setState(() {
      _catalogo = porSlug.values.toList();
      _carregandoCatalogo = false;
    });
  }

  @override
  void dispose() {
    _debounceBuscaCache?.cancel();
    _buscaCtrl.dispose();
    _buscaFoco.dispose();
    _rolagem.dispose();
    super.dispose();
  }

  /// Catalogo real quando carregou, principais conhecidos
  /// enquanto carrega ou sem rede, sem fingir catalogo completo.
  List<LeiLeiSecaAudio> get _todas =>
      _catalogo.isEmpty ? leisLeiSecaAudioEstudos : _catalogo;

  List<LeiLeiSecaAudio> get _principais => [
    for (final slug in slugsPrincipaisLeiSecaAudio)
      ..._todas.where(
        (lei) => (aliasesSlugLeiSecaAudio[lei.slug] ?? lei.slug) == slug,
      ),
  ];

  Map<String, int> get _contagens => {
    for (final categoria in categoriasLeiSecaAudioEstudos)
      categoria: _todas.where((lei) => lei.categoria == categoria).length,
  };

  /// Codigo ou lei abre folha de baixo para cima com todos
  /// os artigos, busca propria, progresso e alternancia
  /// Todos, Concluidos e Favoritos, regra 465.
  Future<void> _abrirLei(LeiLeiSecaAudio lei) =>
      abrirFolhaArtigosLeiSeca(context, lei: lei);

  void _aoBuscar(String valor) {
    setState(() => _busca = valor);
    _debounceBuscaCache?.cancel();
    if (valor.trim().length < 2) {
      setState(() {
        _artigosBusca = const [];
        _buscandoArtigos = false;
      });
      return;
    }
    setState(() => _buscandoArtigos = true);
    _debounceBuscaCache = Timer(const Duration(milliseconds: 450), () async {
      final linhas = await buscarArtigosLeiSecaAudio(valor);
      if (!mounted || _busca != valor) return;
      setState(() {
        _artigosBusca = linhas;
        _buscandoArtigos = false;
      });
    });
  }

  Future<void> _tocarArtigoBusca(Map<String, dynamic> linha) async {
    final leiMapa = linha['vade_mecum_leis'];
    final slug = leiMapa is Map ? _txt(leiMapa['slug']) : '';
    final nome = leiMapa is Map ? _txt(leiMapa['nome']) : '';
    final lei =
        _leiPorSlug(slug) ??
        LeiLeiSecaAudio(
          slug: slug,
          titulo: nome,
          sigla: slug.toUpperCase(),
          descricao: '',
          peso: 1,
          cor: const Color(0xFF2563EB),
          icone: Icons.menu_book_outlined,
          categoria: categoriaLeiSecaAudioDeLinha({
            'slug': slug,
            'nome': nome,
            'categoria': leiMapa is Map ? leiMapa['categoria'] : '',
          }),
        );
    final artigo = artigosLeiSecaAudioDeLinhas([linha]).firstOrNull;
    if (artigo == null || !artigo.temAudio) return;
    await tocarArtigoLeiSeca(context, lei: lei, artigo: artigo);
  }

  void _abrirCategoria(String categoria) {
    final leis = _todas.where((lei) => lei.categoria == categoria).toList()
      ..sort((a, b) {
        final peso = b.peso.compareTo(a.peso);
        return peso != 0 ? peso : a.titulo.compareTo(b.titulo);
      });
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => _TelaListaLeisLeiSeca(titulo: categoria, leis: leis),
      ),
    );
  }

  LeiLeiSecaAudio? _leiPorSlug(String slug) {
    for (final lei in _todas) {
      if (lei.slug == slug ||
          (aliasesSlugLeiSecaAudio[lei.slug] ?? lei.slug) == slug) {
        return lei;
      }
    }
    for (final lei in leisLeiSecaAudioEstudos) {
      if (lei.slug == slug) return lei;
    }
    return null;
  }

  /// Atalhos do painel igual Pilulas, ordem de Wesley em
  /// 2026-12-23: tela nova dedicada com conta real.
  /// Favorito, recente e desempenho vem da tabela
  /// lei_seca_audio_progresso, aparelho so reserva offline,
  /// e Em Alta soma todos os usuarios, sem lista fixa.
  Future<void> _abrirAtalhoLeiSeca(String chave) async {
    const cor = Color(0xFF2563EB);
    final favoritosAparelho = await FavoritosAudioEstudos.carregar('lei-seca');
    await subirFavoritosLeiSecaDoAparelho(favoritosAparelho);
    final conta = await carregarLeiSecaConta();
    if (!mounted) return;
    final favoritos = {...favoritosAparelho, ...conta.favoritos};
    switch (chave) {
      case 'desempenho':
      case 'estatistica':
        final contagensConhecidas = _todas
            .where((lei) => lei.artigosComAudio != null)
            .toList();
        final comAudio = contagensConhecidas.fold<int>(
          0,
          (soma, lei) => soma + (lei.artigosComAudio ?? 0),
        );
        final audioaulas = contagensConhecidas.fold<int>(
          0,
          (soma, lei) => soma + (lei.artigosComAudioaula ?? 0),
        );
        await _abrirTelaAtalhoAprendaAudio(
          context,
          chave: 'lei-seca-desempenho',
          titulo: 'Desempenho',
          descricao: conta.logado
              ? 'Seu avanço na Lei Seca em áudio, salvo na sua conta.'
              : 'Seu avanço na Lei Seca em áudio, com número real.',
          icone: Icons.bar_chart_outlined,
          cor: cor,
          itens: [
            ItemFolhaAtalhoAprendaAudio(
              titulo: '${conta.recentes.length} artigos ouvidos',
              subtitulo: conta.recentes.isEmpty
                  ? 'Ouça uma audioaula e ela aparece aqui.'
                  : '${conta.totalPlays} plays em ${conta.leisOuvidas} '
                        '${conta.leisOuvidas == 1 ? 'lei' : 'leis'}, salvo na conta.',
              icone: Icons.headphones_outlined,
              onTap: () => _abrirAtalhoLeiSeca('recentes'),
            ),
            ItemFolhaAtalhoAprendaAudio(
              titulo: '${favoritos.length} favoritos',
              subtitulo: favoritos.isEmpty
                  ? 'Toque no marcador de um artigo para favoritar.'
                  : 'Artigos que você marcou para voltar depois.',
              icone: Icons.bookmark_border,
              onTap: () => _abrirAtalhoLeiSeca('favoritos'),
            ),
            ItemFolhaAtalhoAprendaAudio(
              titulo: contagensConhecidas.isEmpty
                  ? '20.676 artigos com áudio'
                  : '$comAudio artigos com áudio',
              subtitulo: contagensConhecidas.isEmpty
                  ? 'Reserva conferida em $dataReservaContagensEstudos: '
                        '14.038 audioaulas em '
                        '$leisComAudioaulaReservaEstudos leis, contagem '
                        'por lei aguardando o banco.'
                  : '$audioaulas audioaulas prontas nas leis do '
                        'catálogo, contagem do banco.',
              icone: Icons.play_circle_outline,
              onTap: () => _abrirLei(
                _principais.firstWhere(
                  (lei) => lei.slug == 'cp',
                  orElse: () => leisLeiSecaAudioEstudos[1],
                ),
              ),
            ),
            ItemFolhaAtalhoAprendaAudio(
              titulo: '${_todas.length} leis no catálogo',
              subtitulo: _catalogo.isEmpty
                  ? 'Catálogo completo ainda carregando, principais na tela.'
                  : 'Principais primeiro, depois as categorias do Vade Mecum.',
              icone: Icons.menu_book_outlined,
            ),
          ],
        );
      case 'favoritos':
        await _abrirTelaAtalhoAprendaAudio(
          context,
          chave: 'lei-seca-favoritos',
          titulo: 'Favoritos',
          descricao: 'Artigos da Lei Seca que você marcou, salvos na conta.',
          icone: Icons.bookmark_border,
          cor: cor,
          textoVazio: 'Nenhum favorito ainda. Abra uma lei e toque no marcador de um artigo.',
          itens: [
            for (final id in favoritos)
              ItemFolhaAtalhoAprendaAudio(
                titulo: id.replaceFirst('-Art. ', ' · Art. '),
                subtitulo: 'Toque para abrir a lei deste artigo.',
                icone: Icons.bookmark,
                cor: _leiPorSlug(id.split('-Art. ').first)?.cor,
                onTap: () {
                  final lei = _leiPorSlug(id.split('-Art. ').first);
                  if (lei != null) _abrirLei(lei);
                },
              ),
          ],
        );
      case 'recentes':
        await _abrirTelaAtalhoAprendaAudio(
          context,
          chave: 'lei-seca-recentes',
          titulo: 'Recentes',
          descricao: 'O que você ouviu por último na Lei Seca, salvo na conta.',
          icone: Icons.history,
          cor: cor,
          textoVazio: 'Nada ouvido ainda nesta função. Comece pelos principais códigos.',
          itens: [
            for (final item in conta.recentes)
              ItemFolhaAtalhoAprendaAudio(
                titulo:
                    '${_leiPorSlug(item.slug)?.sigla ?? item.slug} · Art. ${item.artigo}',
                subtitulo:
                    '${_leiPorSlug(item.slug)?.titulo ?? item.slug} · ${item.plays} ${item.plays == 1 ? 'play' : 'plays'}',
                icone: Icons.headphones,
                cor: _leiPorSlug(item.slug)?.cor,
                onTap: () => _tocarItemContaLeiSeca(item),
              ),
          ],
        );
      case 'continuar':
        // Continuar ouvindo da Lei Seca, regra 702: posicao
        // em segundos salva em lei_seca_audio_progresso,
        // so quem comecou e nao concluiu, tocar retoma do
        // segundo salvo.
        final continuar = conta.itens
            .where(
              (item) =>
                  item.posicaoSegundos > 0 &&
                  !item.concluido &&
                  item.fracao < .95,
            )
            .toList();
        await _abrirTelaAtalhoAprendaAudio(
          context,
          chave: 'lei-seca-continuar',
          titulo: 'Continuar ouvindo',
          descricao:
              'Retome do segundo salvo na sua conta, artigo por artigo.',
          icone: Icons.play_circle_outline,
          cor: cor,
          textoVazio:
              'Nenhum artigo em andamento ainda. Ouça um artigo e ele aparece aqui para continuar.',
          itens: [
            for (final item in continuar)
              ItemFolhaAtalhoAprendaAudio(
                titulo:
                    '${_leiPorSlug(item.slug)?.sigla ?? item.slug} · Art. ${item.artigo}',
                subtitulo:
                    '${_leiPorSlug(item.slug)?.titulo ?? item.slug} · ${(item.fracao * 100).round()}% ouvido, toque para retomar',
                icone: Icons.play_circle_outline,
                cor: _leiPorSlug(item.slug)?.cor,
                onTap: () => _tocarItemContaLeiSeca(item),
              ),
          ],
        );
      case 'alta':
        await _abrirTelaAtalhoAprendaAudio(
          context,
          chave: 'lei-seca-em-alta',
          titulo: 'Em Alta',
          descricao: 'Artigos mais ouvidos por todos os usuários.',
          icone: Icons.local_fire_department_outlined,
          cor: cor,
          textoVazio: 'Nenhum play registrado ainda. O Em Alta nasce dos plays reais de todos os usuários.',
          itens: [
            for (final item in conta.emAlta)
              ItemFolhaAtalhoAprendaAudio(
                titulo:
                    '${_leiPorSlug(item.slug)?.sigla ?? item.slug} · Art. ${item.artigo}',
                subtitulo:
                    '${_leiPorSlug(item.slug)?.titulo ?? item.slug} · ${item.plays} plays de ${item.ouvintes} ${item.ouvintes == 1 ? 'ouvinte' : 'ouvintes'}',
                icone: Icons.local_fire_department,
                cor: _leiPorSlug(item.slug)?.cor,
                onTap: () {
                  final lei = _leiPorSlug(item.slug);
                  if (lei != null) _abrirLei(lei);
                },
              ),
          ],
        );
    }
  }

  /// Tocar em Recentes ou Continuar ouve de verdade e
  /// retoma do segundo salvo na conta, regra 702. Sem a
  /// linha do artigo no banco, abre a lei do artigo.
  Future<void> _tocarItemContaLeiSeca(ItemLeiSecaConta item) async {
    final lei = _leiPorSlug(item.slug);
    if (lei == null) return;
    final linha = await buscarEstudoArtigoLeiSeca(
      slug: item.slug,
      numero: item.artigo,
    );
    if (!mounted) return;
    final artigo = linha == null
        ? null
        : artigosLeiSecaAudioDeLinhas([linha]).firstOrNull;
    if (artigo == null || !artigoLeiSecaTemAudio(lei, artigo)) {
      await _abrirLei(lei);
      return;
    }
    await tocarArtigoLeiSeca(
      context,
      lei: lei,
      artigo: artigo,
      posicaoInicialSegundos: item.posicaoSegundos,
    );
  }

  @override
  Widget build(BuildContext context) {
    final termo = _busca.trim().toLowerCase();
    final resultados = termo.isEmpty
        ? const <LeiLeiSecaAudio>[]
        : _todas
              .where(
                (lei) =>
                    lei.titulo.toLowerCase().contains(termo) ||
                    lei.sigla.toLowerCase().contains(termo) ||
                    lei.descricao.toLowerCase().contains(termo) ||
                    lei.categoria.toLowerCase().contains(termo),
              )
              .toList();
    return Scaffold(
      backgroundColor: _fundo,
      body: Stack(
        children: [
          ListView(
            controller: _rolagem,
            padding: const EdgeInsets.only(bottom: 28),
            children: [
              PainelAprendaAudioEstudos(
                chave: 'lei-seca-audio',
                tituloPrimeiraLinha: 'Lei Seca',
                tituloSegundaLinha: 'em áudio',
                descricao: 'Ouça a lei seca artigo por artigo, principais códigos primeiro.',
                imagem: 'assets/images/lei-seca-painel.webp',
                cor: const Color(0xFF2563EB),
                corClara: const Color(0xFF60A5FA),
                buscaPlaceholder: 'Buscar lei, sigla ou artigo com áudio',
                buscaSubtitulo:
                    'Busca só da Lei Seca, resultado de artigo toca play',
                buscaController: _buscaCtrl,
                buscaFocusNode: _buscaFoco,
                onBuscaChanged: _aoBuscar,
                // Padrao unico de audio, regra nova de
                // 2026-12-24 a partir das Pilulas: Em Alta,
                // Favoritos, Recentes e Desempenho nesta
                // ordem. Antes era Desempenho, Favoritos,
                // Recentes e Em Alta, com marcador no
                // Favoritos do painel.
                acoes: acoesPadraoAudioEstudos(
                  onEmAlta: () => _abrirAtalhoLeiSeca('alta'),
                  onFavoritos: () => _abrirAtalhoLeiSeca('favoritos'),
                  onRecentes: () => _abrirAtalhoLeiSeca('recentes'),
                  onDesempenho: () => _abrirAtalhoLeiSeca('desempenho'),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
                child: termo.isNotEmpty
                    ? Column(
                        children: [
                          if (_buscandoArtigos)
                            const EsqueletoListaAudioEstudos(
                              key: Key('lei-seca-esqueleto-busca-artigos'),
                              linhas: 4,
                            ),
                          if (_artigosBusca.isNotEmpty) ...[
                            const TituloSecaoAudioEstudos(
                              titulo: 'Artigos com áudio, toque para ouvir',
                              icone: Icons.headphones,
                              cor: Color(0xFF2563EB),
                            ),
                            const SizedBox(height: 10),
                            for (final linha in _artigosBusca) ...[
                              _LinhaArtigoBuscaLeiSeca(
                                linha: linha,
                                onTap: () => _tocarArtigoBusca(linha),
                              ),
                              const SizedBox(height: 10),
                            ],
                            const SizedBox(height: 14),
                          ],
                          if (resultados.isEmpty && _artigosBusca.isEmpty)
                            const Padding(
                              padding: EdgeInsets.symmetric(vertical: 32),
                              child: Text(
                                'Nenhuma lei ou artigo com áudio com esse nome.',
                                style: TextStyle(color: _muted, fontSize: 13.5),
                              ),
                            )
                          else
                            for (final lei in resultados) ...[
                              _LinhaLei(lei: lei),
                              const SizedBox(height: 10),
                            ],
                        ],
                      )
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Principais codigos igual ao Dia a Dia do
                          // Vade Mecum, ordem de Wesley em 2026-12-23.
                          // Fica GradeDiaADia no padrao novo: a
                          // GradeCodigosAudioEstudos nao tem titulo
                          // Dia a Dia, animacao, semantica nem os
                          // oito fixos quando o catalogo falha, e
                          // trocar perderia isso. Contagens do
                          // Explorar Catalogo abaixo intactas.
                          GradeDiaADia(
                            onItem: (item) {
                              final lei = _principais.where(
                                (l) => l.sigla == item.sigla,
                              );
                              if (lei.isNotEmpty) _abrirLei(lei.first);
                            },
                          ),
                          const SizedBox(height: 24),
                          const Divider(color: Color(0x1AFFFFFF), height: 1),
                          const SizedBox(height: 24),
                          // Depois as categorias, Explorar Catalogo
                          // igual ao Vade, contagem real do catalogo.
                          ExplorarCatalogoVacatio(
                            itens: [
                              for (final item
                                  in itensCatalogoLeiSecaAudioEstudos)
                                if ((_contagens[item.nome] ?? 0) > 0) item,
                            ],
                            contagens: _contagens,
                            corDestaque: const Color(0xFF2563EB),
                            onVerTodos: () => Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => _TelaListaLeisLeiSeca(
                                  titulo: 'Todas as leis',
                                  leis: [..._todas]
                                    ..sort((a, b) {
                                      final peso = b.peso.compareTo(a.peso);
                                      return peso != 0
                                          ? peso
                                          : a.titulo.compareTo(b.titulo);
                                    }),
                                ),
                              ),
                            ),
                            onItem: (item) => _abrirCategoria(item.nome),
                          ),
                          if (_carregandoCatalogo)
                            const Padding(
                              padding: EdgeInsets.only(top: 18),
                              child: Text(
                                'Carregando o catálogo completo de leis...',
                                style: TextStyle(color: _muted, fontSize: 12.5),
                              ),
                            )
                          else if (_catalogo.isEmpty)
                            const Padding(
                              padding: EdgeInsets.only(top: 18),
                              child: Text(
                                'Catálogo completo não carregou agora. '
                                'Os principais códigos continuam aqui.',
                                style: TextStyle(color: _muted, fontSize: 12.5),
                              ),
                            ),
                        ],
                      ),
              ),
            ],
          ),
          AcoesFlutuantesVoltarPesquisarEstudos(
            rolagem: _rolagem,
            cor: const Color(0xFF2563EB),
            placeholder: 'Buscar lei, sigla ou artigo com áudio',
            chavePrefixo: 'lei-seca-audio',
            onPesquisar: () => subirEFocarBuscaEstudos(_rolagem, _buscaFoco),
          ),
        ],
      ),
    );
  }
}

/// Lista de leis de uma categoria, ou de todas, tocando abre
/// os artigos da lei em ordem, so artigos.
class _TelaListaLeisLeiSeca extends StatelessWidget {
  const _TelaListaLeisLeiSeca({required this.titulo, required this.leis});
  final String titulo;
  final List<LeiLeiSecaAudio> leis;

  @override
  Widget build(BuildContext context) {
    final topo = MediaQuery.paddingOf(context).top;
    return Scaffold(
      backgroundColor: _fundo,
      body: ListView(
        padding: EdgeInsets.fromLTRB(16, topo + 8, 16, 28),
        children: [
          Row(
            children: [
              BotaoVoltarEstudos(
                onPressed: () => Navigator.of(context).maybePop(),
              ),
              Expanded(
                child: Text(
                  titulo,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 19,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Text(
                '${leis.length} ${leis.length == 1 ? 'lei' : 'leis'}',
                style: const TextStyle(color: _muted, fontSize: 12.5),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (leis.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 32),
              child: Text(
                'Nenhuma lei nesta categoria no catálogo.',
                textAlign: TextAlign.center,
                style: TextStyle(color: _muted),
              ),
            )
          else
            for (final lei in leis) ...[
              _LinhaLei(lei: lei),
              const SizedBox(height: 10),
            ],
        ],
      ),
    );
  }
}

class _LinhaLei extends StatelessWidget {
  const _LinhaLei({required this.lei});
  final LeiLeiSecaAudio lei;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: corSuperficieLista,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        key: Key('lei-seca-audio-lei-${lei.slug}'),
        borderRadius: BorderRadius.circular(16),
        onTap: () => abrirFolhaArtigosLeiSeca(context, lei: lei),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              // Regra 387: icone da lista sem fundo atras, so a cor.
              SizedBox(
                width: 48,
                height: 48,
                child: Icon(lei.icone, color: lei.cor, size: 26),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      lei.titulo,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 16.5,
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      lei.descricao,
                      style: const TextStyle(
                        color: _muted,
                        fontSize: 12.5,
                        height: 1.3,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Text(
                          lei.sigla,
                          style: TextStyle(
                            color: lei.cor,
                            fontSize: 12,
                            fontWeight: FontWeight.w400,
                          ),
                        ),
                        const SizedBox(width: 8),
                        TagPesoCobranca(nivel: lei.peso),
                        if (lei.totalArtigos > 0) ...[
                          const SizedBox(width: 8),
                          Text(
                            '${lei.totalArtigos} artigos',
                            style: const TextStyle(
                              color: _muted,
                              fontSize: 11.5,
                            ),
                          ),
                        ],
                        const SizedBox(width: 8),
                        if (lei.artigosComAudio != null)
                          Text(
                            lei.artigosComAudio! > 0
                                ? '${lei.artigosComAudio} com áudio'
                                : 'áudio em produção',
                            style: const TextStyle(
                              color: _muted,
                              fontSize: 11.5,
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right, color: _muted),
            ],
          ),
        ),
      ),
    );
  }
}

String _normalizarBuscaLeiSeca(String texto) {
  const mapa = {
    'á': 'a',
    'à': 'a',
    'â': 'a',
    'ã': 'a',
    'é': 'e',
    'ê': 'e',
    'í': 'i',
    'ó': 'o',
    'ô': 'o',
    'õ': 'o',
    'ú': 'u',
    'ç': 'c',
  };
  var saida = texto.toLowerCase();
  mapa.forEach((k, v) => saida = saida.replaceAll(k, v));
  return saida.trim();
}

FaixaPlayerGlobal _faixaArtigoLeiSeca(
  LeiLeiSecaAudio lei,
  ArtigoLeiSecaAudio item,
) {
  final reserva = lei.slug == 'cp' ? audiosLeiSecaCp1a5[item.rotulo] : null;
  return FaixaPlayerGlobal(
    id: 'lei-seca-${lei.slug}-artigo-${item.numero}',
    titulo: 'Art. ${item.numero}º · ${lei.titulo}',
    subtitulo: item.epigrafe.isEmpty
        ? 'Lei Seca em áudio · ${lei.sigla}'
        : 'Lei Seca em áudio · ${item.epigrafe}',
    url: item.temAudio ? item.audioUrl : reserva!.url,
    cor: lei.cor,
    icone: lei.icone,
    transcricao: item.transcricao.isNotEmpty
        ? item.transcricao
        : reserva?.transcricao ?? const [],
    tabelasTranscricao: item.tabelas.isNotEmpty
        ? item.tabelas
        : reserva?.tabelas ?? const {},
    transcricaoTexto: item.audioRoteiro.isNotEmpty
        ? item.audioRoteiro
        : reserva?.roteiro,
    fonteTitulo: 'Artigo',
    fonteTexto: item.texto,
    fonteDescricao: item.epigrafe.isEmpty
        ? lei.titulo
        : '${item.epigrafe} · ${lei.titulo}',
    fonteEhArtigo: true,
    estudo: item.estudo ?? reserva?.estudo,
    mostrarFila: false,
    // Regra 702: transcricao visivel em padrao perfeito,
    // chavinha nasce ligada na Lei Seca.
    transcricaoLigadaInicial: true,
  );
}

bool artigoLeiSecaTemAudio(LeiLeiSecaAudio lei, ArtigoLeiSecaAudio item) =>
    item.temAudio ||
    (lei.slug == 'cp' && audiosLeiSecaCp1a5.containsKey(item.rotulo));

/// Tocar no artigo toca play direto e abre o player padrao
/// subindo de baixo, so aquele artigo, sem fila embaixo,
/// ordem de Wesley em 2026-12-23, regra 484. Nada espera rede
/// no caminho do toque: registro do play, carga do audio e
/// transcricao e estudo do artigo clicado andam em paralelo
/// com a subida da folha, que abre no mesmo quadro.
Future<void> tocarArtigoLeiSeca(
  BuildContext context, {
  required LeiLeiSecaAudio lei,
  required ArtigoLeiSecaAudio artigo,
  double posicaoInicialSegundos = 0,
}) async {
  if (!artigoLeiSecaTemAudio(lei, artigo)) return;
  unawaited(registrarPlayLeiSecaConta(lei.slug, artigo.numero));
  final player = PlayerGlobalVacatio.instancia;
  // Continuar ouvindo, regra 702: retoma do segundo salvo
  // em lei_seca_audio_progresso, sem recomecar do zero.
  unawaited(
    player.tocarFila(
      [_faixaArtigoLeiSeca(lei, artigo)],
      posicaoInicial: Duration(
        milliseconds: (posicaoInicialSegundos * 1000).round(),
      ),
    ),
  );
  // Lista leve nao traz transcricao nem estudo: buscar so do
  // artigo clicado e entrar na folha aberta, sem reabrir.
  if (artigo.transcricao.isEmpty && artigo.estudo == null) {
    unawaited(() async {
      final linha = await buscarEstudoArtigoLeiSeca(
        slug: lei.slug,
        numero: artigo.numero,
      );
      if (linha == null) return;
      final completo = artigosLeiSecaAudioDeLinhas([linha]).firstOrNull;
      if (completo == null) return;
      player.atualizarFaixa(_faixaArtigoLeiSeca(lei, completo));
    }());
  }
  if (context.mounted) await abrirFolhaPlayerGlobal(context);
}

/// Folha de baixo para cima da lei, regra 465: Dia a Dia,
/// categorias, busca, favoritos, recentes e Em Alta abrem a
/// mesma folha, arrastavel, com busca propria da lei.
Future<void> abrirFolhaArtigosLeiSeca(
  BuildContext context, {
  required LeiLeiSecaAudio lei,
  int? artigoInicial,
  int? faixaInicial,
  int? faixaFinal,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: _fundo,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (context) => DraggableScrollableSheet(
      key: Key('folha-artigos-lei-seca-${lei.slug}'),
      expand: false,
      initialChildSize: .92,
      minChildSize: .55,
      maxChildSize: .96,
      builder: (context, rolagem) => _FolhaArtigosLeiSeca(
        lei: lei,
        rolagem: rolagem,
        artigoInicial: artigoInicial,
        faixaInicial: faixaInicial,
        faixaFinal: faixaFinal,
      ),
    ),
  );
}

class _LinhaArtigoBuscaLeiSeca extends StatelessWidget {
  const _LinhaArtigoBuscaLeiSeca({required this.linha, required this.onTap});
  final Map<String, dynamic> linha;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final leiMapa = linha['vade_mecum_leis'];
    final nomeLei = leiMapa is Map ? _txt(leiMapa['nome']) : '';
    // Item padrao de audio: play, Ouvir e toque direto no
    // player, titulo e epigrafe ou texto iguais aos de antes.
    return ItemListaAudioEstudos(
      titulo: 'Art. ${_txt(linha['numero'])} · $nomeLei',
      subtitulo: _txt(linha['epigrafe']).isNotEmpty
          ? _txt(linha['epigrafe'])
          : _txt(linha['texto']),
      cor: const Color(0xFF2563EB),
      onTap: onTap,
    );
  }
}

/// Todos os artigos da lei na folha: busca propria filtrando
/// so esta lei, barra de progresso real da conta, alternancia
/// Todos, Concluidos e Favoritos, tocar no artigo com audio
/// toca play, favorito na linha, regra 465.
class _FolhaArtigosLeiSeca extends StatefulWidget {
  const _FolhaArtigosLeiSeca({
    required this.lei,
    required this.rolagem,
    this.artigoInicial,
    this.faixaInicial,
    this.faixaFinal,
  });
  final LeiLeiSecaAudio lei;
  final ScrollController rolagem;
  final int? artigoInicial;
  final int? faixaInicial;
  final int? faixaFinal;

  @override
  State<_FolhaArtigosLeiSeca> createState() => _FolhaArtigosLeiSecaState();
}

class _FolhaArtigosLeiSecaState extends State<_FolhaArtigosLeiSeca> {
  final _buscaCtrl = TextEditingController();
  final _buscaFoco = FocusNode();
  var _todos = <ArtigoLeiSecaAudio>[];
  var _busca = '';
  var _mostrando = _pagina;
  var _carregando = true;
  var _erro = false;
  var _favoritos = <String>{};
  // Campos novos preguiçosos, regra 432.
  String? _filtroCache;
  String get _filtro => _filtroCache ?? 'todos';
  set _filtro(String v) => _filtroCache = v;
  Map<String, ItemLeiSecaConta>? _progressoCache;
  Map<String, ItemLeiSecaConta> get _progresso => _progressoCache ??= {};
  String? _ultimaFaixaRegistradaCache;
  double? _ultimaPosicaoSalvaCache;
  bool? _ouvindoPlayerCache;
  List<ArtigoLeiSecaAudio>? _filtradosCache;
  String? _filtradosChaveCache;
  Map<String, String>? _buscaProntaCache;
  int? _buscaProntaTotalCache;

  PlayerGlobalVacatio get _player => PlayerGlobalVacatio.instancia;

  @override
  void initState() {
    super.initState();
    if (widget.artigoInicial != null) {
      _busca = '${widget.artigoInicial}';
      _buscaCtrl.text = _busca;
    }
    widget.rolagem.addListener(_aoRolar);
    _player.addListener(_aoMudarPlayer);
    _ouvindoPlayerCache = true;
    _carregarConta();
    _carregar();
  }

  Future<void> _carregarConta() async {
    final aparelho = await FavoritosAudioEstudos.carregar('lei-seca');
    if (mounted) setState(() => _favoritos = aparelho);
    await subirFavoritosLeiSecaDoAparelho(aparelho);
    final itens = await carregarProgressoLeiSecaConta(widget.lei.slug);
    if (!mounted) return;
    setState(() {
      for (final item in itens) {
        _progresso[item.artigo] = item;
        if (item.favorito) _favoritos.add(item.id);
      }
    });
  }

  String _idFavorito(ArtigoLeiSecaAudio item) =>
      '${widget.lei.slug}-${item.rotulo}';

  Future<void> _alternarFavorito(ArtigoLeiSecaAudio item) async {
    // Regra 660, otimista: muda na tela no toque, aparelho e
    // conta salvam depois, erro volta ao estado anterior.
    final antes = _favoritos;
    final otimista = {...antes};
    if (!otimista.remove(_idFavorito(item))) {
      otimista.add(_idFavorito(item));
    }
    setState(() => _favoritos = otimista);
    try {
      final novo = await FavoritosAudioEstudos.alternar(
        'lei-seca',
        _idFavorito(item),
        antes,
      );
      if (mounted) setState(() => _favoritos = novo);
      await gravarFavoritoLeiSecaConta(
        widget.lei.slug,
        item.numero,
        novo.contains(_idFavorito(item)),
      );
    } catch (_) {
      if (mounted) setState(() => _favoritos = antes);
    }
  }

  @override
  void dispose() {
    _salvarProgressoAtual(forcado: true);
    if (_ouvindoPlayerCache ?? false) {
      _player.removeListener(_aoMudarPlayer);
    }
    widget.rolagem.removeListener(_aoRolar);
    _buscaCtrl.dispose();
    _buscaFoco.dispose();
    super.dispose();
  }

  void _aoRolar() {
    if (!widget.rolagem.hasClients) return;
    if (widget.rolagem.position.pixels >
        widget.rolagem.position.maxScrollExtent - 600) {
      final total = _filtrados.length;
      if (_mostrando < total) {
        setState(() => _mostrando = (_mostrando + _pagina).clamp(0, total));
      }
    }
  }

  Future<void> _carregar() async {
    setState(() {
      _carregando = true;
      _erro = false;
    });
    // Lista leve primeiro, regra 484: so numero, epigrafe,
    // texto e audio de cada artigo. A busca completa, com
    // transcricao e estudo de todos, so entra de reserva sem
    // rede, pelo cache do aparelho.
    var primeiraPagina = true;
    var linhas = await buscarArtigosLeiSecaLeve(
      slug: widget.lei.slug,
      nome: widget.lei.titulo,
      aoChegarPagina: (pagina) {
        if (!mounted || pagina.isEmpty) return;
        final novos = artigosLeiSecaAudioDeLinhas(pagina);
        setState(() {
          if (primeiraPagina) {
            _todos = novos;
            _carregando = false;
            _mostrando = _pagina;
          } else {
            final vistos = {for (final a in _todos) a.numero};
            _todos = [
              ..._todos,
              for (final a in novos)
                if (vistos.add(a.numero)) a,
            ];
          }
        });
        primeiraPagina = false;
      },
    );
    if (linhas.isEmpty) {
      linhas = await buscarArtigosLeiRemota(
        slug: widget.lei.slug,
        nome: widget.lei.titulo,
      );
    }
    if (!mounted) return;
    setState(() {
      _todos = artigosLeiSecaAudioDeLinhas(linhas);
      _carregando = false;
      _erro = _todos.isEmpty;
      _mostrando = _pagina;
    });
  }

  bool _concluido(ArtigoLeiSecaAudio item) =>
      _progresso[item.numero]?.concluido ?? false;

  String _buscaPronta(ArtigoLeiSecaAudio a) {
    if (_buscaProntaCache == null ||
        _buscaProntaTotalCache != _todos.length) {
      _buscaProntaTotalCache = _todos.length;
      _buscaProntaCache = {
        for (final artigo in _todos)
          artigo.numero: _normalizarBuscaLeiSeca(
            '${artigo.rotulo} ${artigo.numero} ${artigo.epigrafe} ${artigo.texto}',
          ),
      };
    }
    return _buscaProntaCache![a.numero] ?? '';
  }

  List<ArtigoLeiSecaAudio> get _filtrados {
    final concluidos = _progresso.values.where((p) => p.concluido).length;
    final chave =
        '$_busca|$_filtro|${_todos.length}|${_favoritos.length}|$concluidos|'
        '${widget.faixaInicial}|${widget.faixaFinal}|${widget.artigoInicial}';
    final pronto = _filtradosCache;
    if (pronto != null && _filtradosChaveCache == chave) return pronto;
    final resultado = _calcularFiltrados();
    _filtradosCache = resultado;
    _filtradosChaveCache = chave;
    return resultado;
  }

  List<ArtigoLeiSecaAudio> _calcularFiltrados() {
    final termo = _normalizarBuscaLeiSeca(_busca);
    final artigoAtlas = widget.artigoInicial;
    if (artigoAtlas != null && termo == '$artigoAtlas') {
      return _todos.where((a) {
        final numero = int.tryParse(
          RegExp(r'^\d+').firstMatch(a.numero.trim())?.group(0) ?? '',
        );
        return numero == artigoAtlas;
      }).toList();
    }
    var base = [..._todos];
    if (widget.faixaInicial != null && widget.faixaFinal != null) {
      base = base.where((a) {
        final numero = int.tryParse(
          RegExp(r'^\d+').firstMatch(a.numero.trim())?.group(0) ?? '',
        );
        return numero != null &&
            numero >= widget.faixaInicial! &&
            numero <= widget.faixaFinal!;
      }).toList();
    }
    var lista = termo.isEmpty
        ? base
        : base.where((a) => _buscaPronta(a).contains(termo)).toList();
    lista = switch (_filtro) {
      'concluidos' => lista.where(_concluido).toList(),
      'favoritos' =>
        lista.where((a) => _favoritos.contains(_idFavorito(a))).toList(),
      _ => lista,
    };
    return lista;
  }

  void _aoMudarPlayer() {
    final faixa = _player.faixaAtual;
    final prefixo = 'lei-seca-${widget.lei.slug}-artigo-';
    if (faixa == null || !faixa.id.startsWith(prefixo)) return;
    final numero = faixa.id.substring(prefixo.length);
    if (_ultimaFaixaRegistradaCache != faixa.id) {
      final primeira = _ultimaFaixaRegistradaCache == null;
      _ultimaFaixaRegistradaCache = faixa.id;
      _ultimaPosicaoSalvaCache = null;
      // A faixa tocada ja registrou play ao tocar. Faixa que
      // entrou sozinha pela fila registra aqui.
      if (!primeira) {
        unawaited(registrarPlayLeiSecaConta(widget.lei.slug, numero));
      }
    }
    final posicao = _player.posicao.inMilliseconds / 1000;
    final duracao = (_player.duracao?.inMilliseconds ?? 0) / 1000;
    if (duracao <= 0) return;
    final anterior = _progresso[numero];
    final concluido =
        (anterior?.concluido ?? false) ||
        posicao >= duracao * .95 ||
        duracao - posicao <= 5;
    // Freio igual Pilulas e Sumulas: a folha redesenha a cada
    // 5 por cento ou na conclusao, nao a cada aviso do player.
    final percentual = (posicao / duracao * 100).round().clamp(0, 100);
    final percentualAnterior = anterior == null || anterior.duracaoSegundos <= 0
        ? null
        : (anterior.posicaoSegundos / anterior.duracaoSegundos * 100)
              .round()
              .clamp(0, 100);
    final mudouNaTela =
        anterior == null ||
        percentualAnterior == null ||
        (percentual - percentualAnterior).abs() >= 5 ||
        anterior.concluido != concluido;
    if (mounted && mudouNaTela) {
      setState(() {
        _progresso[numero] = ItemLeiSecaConta(
          slug: widget.lei.slug,
          artigo: numero,
          favorito: anterior?.favorito ?? false,
          plays: anterior?.plays ?? 1,
          ultimoPlayEm: DateTime.now(),
          posicaoSegundos: posicao,
          duracaoSegundos: duracao,
          concluido: concluido,
        );
      });
    }
    _salvarProgressoAtual();
  }

  void _salvarProgressoAtual({bool forcado = false}) {
    final faixa = _player.faixaAtual;
    final prefixo = 'lei-seca-${widget.lei.slug}-artigo-';
    if (faixa == null || !faixa.id.startsWith(prefixo)) return;
    final posicao = _player.posicao.inMilliseconds / 1000;
    final duracao = (_player.duracao?.inMilliseconds ?? 0) / 1000;
    if (duracao <= 0) return;
    final ultima = _ultimaPosicaoSalvaCache;
    final pausadoOuFim = !_player.tocando || duracao - posicao <= 5;
    if (!forcado &&
        !pausadoOuFim &&
        ultima != null &&
        (posicao - ultima).abs() < 5) {
      return;
    }
    _ultimaPosicaoSalvaCache = posicao;
    unawaited(
      registrarProgressoLeiSecaConta(
        slug: widget.lei.slug,
        artigo: faixa.id.substring(prefixo.length),
        posicaoSegundos: posicao,
        duracaoSegundos: duracao,
      ),
    );
  }

  Future<void> _tocar(ArtigoLeiSecaAudio item) async {
    _ultimaFaixaRegistradaCache =
        'lei-seca-${widget.lei.slug}-artigo-${item.numero}';
    await tocarArtigoLeiSeca(context, lei: widget.lei, artigo: item);
  }

  void _abrirDetalhe(ArtigoLeiSecaAudio item) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF24262B),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 44,
                  height: 5,
                  decoration: BoxDecoration(
                    color: Colors.white24,
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                '${item.rotulo} · ${widget.lei.sigla}',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                ),
              ),
              if (item.epigrafe.isNotEmpty) ...[
                const SizedBox(height: 4),
                Text(
                  item.epigrafe,
                  style: TextStyle(
                    color: widget.lei.cor,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w400,
                  ),
                ),
              ],
              const SizedBox(height: 12),
              Flexible(
                child: SingleChildScrollView(
                  child: Text(
                    item.texto,
                    style: const TextStyle(
                      color: Color(0xFFE4E4E7),
                      fontSize: 14.5,
                      height: 1.45,
                      fontWeight: FontWeight.w400,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 18),
              if (artigoLeiSecaTemAudio(widget.lei, item)) ...[
                FilledButton.icon(
                  key: Key(
                    'lei-seca-audio-ouvir-${widget.lei.slug}-${item.rotulo}',
                  ),
                  style: FilledButton.styleFrom(
                    backgroundColor: widget.lei.cor,
                    foregroundColor: Colors.white,
                    minimumSize: const Size.fromHeight(52),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  onPressed: () async {
                    Navigator.of(context).pop();
                    await _tocar(item);
                  },
                  icon: const Icon(Icons.play_arrow_rounded),
                  label: const Text(
                    'Ouvir audioaula do artigo',
                    style: TextStyle(fontWeight: FontWeight.w400),
                  ),
                ),
                const SizedBox(height: 12),
              ],
              if (!artigoLeiSecaTemAudio(widget.lei, item))
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: widget.lei.cor.withValues(alpha: .14),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.headphones_outlined,
                        color: widget.lei.cor,
                        size: 20,
                      ),
                      const SizedBox(width: 10),
                      const Expanded(
                        child: Text(
                          'Audioaula deste artigo em produção. '
                          'Ela aparece aqui assim que o áudio ficar pronto.',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 12.5,
                            height: 1.35,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final lei = widget.lei;
    final total = _todos.length;
    final concluidos = _todos.where(_concluido).length;
    final comAudio = _todos.where((a) => artigoLeiSecaTemAudio(lei, a)).length;
    final fracao = total == 0 ? 0.0 : concluidos / total;
    return SafeArea(
      top: false,
      child: CustomScrollView(
        controller: widget.rolagem,
        slivers: [
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 44,
                      height: 5,
                      decoration: BoxDecoration(
                        color: Colors.white24,
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              lei.titulo,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 21,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              '$total artigos · $comAudio com áudio · '
                              '$concluidos concluídos',
                              style: const TextStyle(
                                color: _muted,
                                fontSize: 12.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        key: Key('fechar-folha-artigos-${lei.slug}'),
                        tooltip: 'Fechar',
                        constraints: const BoxConstraints(
                          minWidth: 48,
                          minHeight: 48,
                        ),
                        icon: const Icon(Icons.close, color: Colors.white),
                        onPressed: () => Navigator.of(context).maybePop(),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  // Progresso, busca e filtros no padrao unico
                  // de audio das Pilulas. Contagens, chaves,
                  // artigo inicial do Atlas e limpar busca
                  // iguais: limpar chama onChanged(''), que
                  // zera a busca e volta a primeira pagina.
                  ProgressoListaAudioEstudos(
                    texto: total == 0
                        ? 'Carregando os artigos desta lei'
                        : '$concluidos de $total artigos concluídos',
                    fracao: fracao,
                    cor: lei.cor,
                    percentual: total == 0 ? null : (fracao * 100).round(),
                    chaveBarra: Key('progresso-folha-lei-seca-${lei.slug}'),
                  ),
                  const SizedBox(height: 14),
                  BuscaListaAudioEstudos(
                    controller: _buscaCtrl,
                    focusNode: _buscaFoco,
                    dica: 'Buscar artigo em ${lei.sigla}',
                    cor: lei.cor,
                    chaveCampo: Key('lei-seca-audio-busca-${lei.slug}'),
                    onChanged: (valor) => setState(() {
                      _busca = valor;
                      _mostrando = _pagina;
                    }),
                  ),
                  const SizedBox(height: 12),
                  KeyedSubtree(
                    key: Key('alternancia-folha-lei-seca-${lei.slug}'),
                    child: FiltrosListaAudioEstudos(
                      selecionado: _filtro,
                      cor: lei.cor,
                      chavePrefixo: 'folha-lei-seca',
                      rotulos: const [
                        ('todos', 'Todos'),
                        ('concluidos', 'Concluídos'),
                        ('favoritos', 'Favoritos'),
                      ],
                      onSelecionar: (id) => setState(() {
                        _filtro = id;
                        _mostrando = _pagina;
                      }),
                    ),
                  ),
                  const SizedBox(height: 14),
                ],
              ),
            ),
          ),
          _corpoSliver(),
        ],
      ),
    );
  }

  Widget _corpoSliver() {
    if (_carregando) {
      // Esqueleto imediato do padrao de audio, sem spinner
      // sozinho no vazio enquanto os artigos vem do banco.
      return SliverPadding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 28),
        sliver: SliverToBoxAdapter(
          child: EsqueletoListaAudioEstudos(
            key: Key('lei-seca-esqueleto-artigos-${widget.lei.slug}'),
          ),
        ),
      );
    }
    if (_erro) {
      return SliverFillRemaining(
        hasScrollBody: false,
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.cloud_off_outlined,
                color: Colors.white70,
                size: 40,
              ),
              const SizedBox(height: 12),
              const Text(
                'Não foi possível carregar os artigos desta lei.',
                style: TextStyle(color: Colors.white),
              ),
              const SizedBox(height: 14),
              FilledButton(
                onPressed: _carregar,
                child: const Text('Tentar de novo'),
              ),
            ],
          ),
        ),
      );
    }
    final filtrados = _filtrados;
    if (filtrados.isEmpty) {
      return SliverFillRemaining(
        hasScrollBody: false,
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text(
              switch (_filtro) {
                'concluidos' => 'Nenhum artigo concluído ainda nesta lei. Ouça até o fim e ele aparece aqui.',
                'favoritos' => 'Nenhum favorito ainda. Toque no marcador de um artigo para ele aparecer aqui.',
                _ => 'Nenhum artigo encontrado nesta lei.',
              },
              textAlign: TextAlign.center,
              style: const TextStyle(color: _muted),
            ),
          ),
        ),
      );
    }
    final visiveis = filtrados.take(_mostrando).toList();
    return SliverPadding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 28),
      sliver: SliverList.separated(
        itemCount: visiveis.length,
        separatorBuilder: (_, _) => const SizedBox(height: 10),
        itemBuilder: (context, i) {
          final item = visiveis[i];
          final progresso = _progresso[item.numero];
          final concluido = progresso?.concluido ?? false;
          final iniciado =
              !concluido &&
              ((progresso?.plays ?? 0) > 0 ||
                  (progresso?.posicaoSegundos ?? 0) > 0);
          final temAudio = artigoLeiSecaTemAudio(widget.lei, item);
          final estado = concluido
              ? 'Concluído'
              : iniciado
              ? 'Escutando, ${(progresso!.fracao * 100).round()} por cento'
              : temAudio
              ? 'Não escutado, toque para ouvir'
              : 'Áudio em produção';
          // Item padrao de audio das Pilulas: play e Ouvir
          // com audio, relogio e EM BREVE sem audio, check
          // verde no concluido e favorito no fim. Epigrafe,
          // estado, peso e texto seguem no subtitulo, nesta
          // ordem para caber nas duas linhas do componente.
          // Sem audio o toque continua abrindo o detalhe com
          // o texto inteiro, e o favorito continua o mesmo
          // dado, so o icone vira o coracao do padrao.
          return ItemListaAudioEstudos(
            chaveItem: Key(
              'lei-seca-audio-artigo-${widget.lei.slug}-${item.numero}',
            ),
            titulo: item.rotulo,
            subtitulo: [
              if (item.epigrafe.isNotEmpty) item.epigrafe,
              estado,
              rotuloCorPesoCobranca(widget.lei.peso).$1,
              if (item.texto.isNotEmpty) item.texto,
            ].join(' · '),
            cor: widget.lei.cor,
            disponivel: temAudio,
            concluido: concluido,
            progresso: iniciado && progresso!.fracao > 0
                ? progresso.fracao
                : null,
            onTap: () => temAudio ? _tocar(item) : _abrirDetalhe(item),
            favorito: _favoritos.contains(_idFavorito(item)),
            onFavorito: () => _alternarFavorito(item),
          );
        },
      ),
    );
  }
}

/// Tela nova dedicada de atalho do Aprenda em audio, ordem de
/// Wesley em 2026-12-23: atalho abaixo da busca abre tela nova
/// com titulo, voltar e busca propria, nunca a mesma tela nem
/// folha. Conteudo e estado vazio honesto vem de quem chama,
/// com os mesmos dados reais de conta, progresso e player.
/// Tocar num item volta para a tela de origem e so entao roda
/// a acao, igual ao comportamento anterior, para o player e a
/// navegacao de destino nascerem da origem.
Future<void> _abrirTelaAtalhoAprendaAudio(
  BuildContext context, {
  required String chave,
  required String titulo,
  required String descricao,
  required IconData icone,
  required Color cor,
  List<ItemFolhaAtalhoAprendaAudio> itens = const [],
  String textoVazio = '',
}) {
  return Navigator.of(context).push<void>(
    MaterialPageRoute<void>(
      settings: RouteSettings(name: 'atalho-$chave'),
      builder: (_) => _TelaAtalhoAprendaAudio(
        chave: chave,
        titulo: titulo,
        descricao: descricao,
        icone: icone,
        cor: cor,
        itens: itens,
        textoVazio: textoVazio,
      ),
    ),
  );
}

String _normalizarBuscaTelaAtalho(String texto) {
  const trocas = {
    'á': 'a',
    'à': 'a',
    'â': 'a',
    'ã': 'a',
    'ä': 'a',
    'é': 'e',
    'è': 'e',
    'ê': 'e',
    'ë': 'e',
    'í': 'i',
    'ì': 'i',
    'î': 'i',
    'ï': 'i',
    'ó': 'o',
    'ò': 'o',
    'ô': 'o',
    'õ': 'o',
    'ö': 'o',
    'ú': 'u',
    'ù': 'u',
    'û': 'u',
    'ü': 'u',
    'ç': 'c',
    'ñ': 'n',
  };
  final limpo = StringBuffer();
  for (final letra in texto.toLowerCase().split('')) {
    limpo.write(trocas[letra] ?? letra);
  }
  return limpo.toString();
}

class _TelaAtalhoAprendaAudio extends StatefulWidget {
  const _TelaAtalhoAprendaAudio({
    required this.chave,
    required this.titulo,
    required this.descricao,
    required this.icone,
    required this.cor,
    required this.itens,
    required this.textoVazio,
  });

  final String chave;
  final String titulo;
  final String descricao;
  final IconData icone;
  final Color cor;
  final List<ItemFolhaAtalhoAprendaAudio> itens;
  final String textoVazio;

  @override
  State<_TelaAtalhoAprendaAudio> createState() =>
      _TelaAtalhoAprendaAudioState();
}

class _TelaAtalhoAprendaAudioState extends State<_TelaAtalhoAprendaAudio> {
  final _buscaCtrl = TextEditingController();
  String _termo = '';

  @override
  void dispose() {
    _buscaCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final termo = _normalizarBuscaTelaAtalho(_termo.trim());
    final filtrados = termo.isEmpty
        ? widget.itens
        : widget.itens
              .where(
                (item) => _normalizarBuscaTelaAtalho(
                  '${item.titulo} ${item.subtitulo}',
                ).contains(termo),
              )
              .toList();
    return Scaffold(
      key: Key('tela-atalho-aprenda-audio-${widget.chave}'),
      backgroundColor: _fundo,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 860),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 20, 0),
                  child: Row(
                    children: [
                      BotaoVoltarEstudos(
                        key: Key('voltar-tela-atalho-${widget.chave}'),
                        onPressed: () => Navigator.of(context).maybePop(),
                      ),
                      const SizedBox(width: 12),
                      Icon(widget.icone, color: widget.cor, size: 28),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          widget.titulo,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 22,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      if (widget.itens.isNotEmpty)
                        Text(
                          '${filtrados.length} de ${widget.itens.length}',
                          style: const TextStyle(
                            color: _muted,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w400,
                          ),
                        ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
                  child: Text(
                    widget.descricao,
                    style: const TextStyle(
                      color: _muted,
                      fontSize: 13.5,
                      height: 1.45,
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 4),
                  child: TextField(
                    key: Key('busca-tela-atalho-${widget.chave}'),
                    controller: _buscaCtrl,
                    textInputAction: TextInputAction.search,
                    style: const TextStyle(color: Colors.white),
                    onChanged: (valor) => setState(() => _termo = valor),
                    decoration: InputDecoration(
                      hintText: 'Buscar em ${widget.titulo}',
                      hintStyle: const TextStyle(color: _muted),
                      prefixIcon: const Icon(Icons.search, color: _muted),
                      suffixIcon: _termo.isEmpty
                          ? null
                          : IconButton(
                              key: Key(
                                'limpar-busca-tela-atalho-${widget.chave}',
                              ),
                              tooltip: 'Limpar busca',
                              icon: const Icon(Icons.close, color: _muted),
                              onPressed: () {
                                _buscaCtrl.clear();
                                setState(() => _termo = '');
                              },
                            ),
                      filled: true,
                      fillColor: corSuperficieLista,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: BorderSide.none,
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: BorderSide.none,
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: BorderSide(color: widget.cor),
                      ),
                    ),
                  ),
                ),
                Expanded(
                  child: filtrados.isEmpty
                      ? Padding(
                          padding: const EdgeInsets.fromLTRB(20, 36, 20, 20),
                          child: Text(
                            widget.itens.isEmpty
                                ? (widget.textoVazio.isEmpty
                                      ? 'Nada aqui ainda.'
                                      : widget.textoVazio)
                                : 'Nada encontrado para "${_termo.trim()}" em ${widget.titulo}. Limpe a busca para ver tudo.',
                            textAlign: TextAlign.center,
                            style: const TextStyle(color: _muted, height: 1.45),
                          ),
                        )
                      : ListView.builder(
                          padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
                          itemCount: filtrados.length,
                          itemBuilder: (contexto, i) {
                            final item = filtrados[i];
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 10),
                              child: Material(
                                color: corSuperficieLista,
                                borderRadius: BorderRadius.circular(16),
                                child: InkWell(
                                  borderRadius: BorderRadius.circular(16),
                                  onTap: item.onTap == null
                                      ? null
                                      : () {
                                          Navigator.of(contexto).pop();
                                          item.onTap!();
                                        },
                                  child: Padding(
                                    padding: const EdgeInsets.all(14),
                                    child: Row(
                                      children: [
                                        Icon(
                                          item.icone,
                                          color: item.cor ?? widget.cor,
                                          size: 26,
                                        ),
                                        const SizedBox(width: 12),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                item.titulo,
                                                style: const TextStyle(
                                                  color: Colors.white,
                                                  fontSize: 15.5,
                                                  fontWeight: FontWeight.w400,
                                                ),
                                              ),
                                              const SizedBox(height: 2),
                                              Text(
                                                item.subtitulo,
                                                style: const TextStyle(
                                                  color: _muted,
                                                  fontSize: 12.5,
                                                  height: 1.35,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                        if (item.onTap != null)
                                          const Icon(
                                            Icons.chevron_right,
                                            color: _muted,
                                          ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
