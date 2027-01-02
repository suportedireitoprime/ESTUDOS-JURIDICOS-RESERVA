// Sumulas em audio, funcao nova do Aprenda em audio, ordem de
// Mason em 2026-12-23: card proprio com animacao, categorias na
// ordem de importancia, Vinculantes primeiro, e lista das
// audioaulas de cada tribunal. Os audios entram pelo banco e R2
// conforme forem produzidos, comecando pelo piloto das
// Vinculantes na voz masculina Droll Barge. Ate o audio de uma
// sumula existir, a linha mostra o enunciado e o estado honesto
// em producao, sem fingir play que nao toca.
import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'auth_config.dart';
import 'estrutura_progresso.dart';
import 'sumula_vinculante_14_audio.dart';
import 'design_vacatio.dart'
    show
        BuscaListaAudioEstudos,
        EsqueletoListaAudioEstudos,
        FiltrosListaAudioEstudos,
        ItemFolhaAtalhoAprendaAudio,
        ItemListaAudioEstudos,
        PainelAprendaAudioEstudos,
        ProgressoListaAudioEstudos,
        TituloSecaoAudioEstudos,
        acoesPadraoAudioEstudos;
import 'peso_cobranca.dart';
import 'player_global.dart';
import 'resumos_contagem_estudos.dart';
import 'player_transcricao.dart'
    show EstudoAudioPlayerEstudos, TermoEstudoPlayerEstudos;
import 'rolagem_fluida.dart'
    show
        AcoesFlutuantesVoltarPesquisarEstudos,
        BotaoVoltarTopoEstudos,
        subirEFocarBuscaEstudos;
import 'transcricao_sincronizada.dart'
    show
        FormatoFraseTranscricao,
        FraseTranscricaoEstudos,
        TabelaTranscricaoEstudos;
import 'tema_estudos.dart' show BotaoVoltarEstudos, corSuperficieLista;

const _fundo = Color(0xFF181819);
const _muted = Color(0xFF9E9E9E);
const _pagina = 50;

/// Categoria de sumulas em audio, na ordem de importancia.
class CategoriaSumulasAudio {
  const CategoriaSumulasAudio({
    required this.id,
    required this.titulo,
    required this.descricao,
    required this.tribunal,
    required this.tipos,
    required this.quantidade,
    this.comAudio,
    required this.peso,
    required this.cor,
    required this.icone,
  });
  final String id;
  final String titulo;
  final String descricao;
  final String tribunal;
  final List<String> tipos;

  /// Total da colecao. Reserva datada de 2026-12-22 ate a RPC
  /// sumulas_resumo_tribunais responder, depois total do banco.
  final int quantidade;

  /// Sumulas com audioaula pronta, da mesma RPC. Null e
  /// contagem ainda nao vinda do banco.
  final int? comAudio;

  /// Denominador do progresso: so sumula com audio da para
  /// concluir ouvindo. Sem contagem do banco, total da
  /// colecao como reserva, nunca denominador menor inventado.
  int get denominadorProgresso =>
      comAudio != null && comAudio! > 0 ? comAudio! : quantidade;

  CategoriaSumulasAudio comResumo({
    required int total,
    required int comAudio,
  }) => CategoriaSumulasAudio(
    id: id,
    titulo: titulo,
    descricao: descricao,
    tribunal: tribunal,
    tipos: tipos,
    quantidade: total,
    comAudio: comAudio,
    peso: peso,
    cor: cor,
    icone: icone,
  );

  /// Peso de cobranca da categoria, 1 baixo, 2 medio, 3 alto.
  final int peso;
  final Color cor;
  final IconData icone;
}

/// Ordem de importancia pedida por Mason: Vinculantes primeiro,
/// depois STF, STJ, TST, TSE e STM. Quantidades sao reserva
/// datada conferida na base unica em 2026-12-22, total 2.030
/// com a PSV 150 pendente, e a RPC sumulas_resumo_tribunais
/// substitui total e com audio assim que responde.
const categoriasSumulasAudioEstudos = <CategoriaSumulasAudio>[
  CategoriaSumulasAudio(
    id: 'vinculantes',
    titulo: 'Vinculantes',
    descricao: 'As que obrigam todo o Judiciário e a Administração',
    tribunal: 'STF',
    tipos: ['vinculante', 'proposta_vinculante'],
    quantidade: 64,
    peso: 3,
    cor: Color(0xFFE61942),
    icone: Icons.shield_outlined,
  ),
  CategoriaSumulasAudio(
    id: 'stf',
    titulo: 'STF',
    descricao: 'Supremo Tribunal Federal, matéria constitucional',
    tribunal: 'STF',
    tipos: ['sumula'],
    quantidade: 736,
    peso: 2,
    cor: Color(0xFF10B981),
    icone: Icons.account_balance_outlined,
  ),
  CategoriaSumulasAudio(
    id: 'stj',
    titulo: 'STJ',
    descricao: 'Superior Tribunal de Justiça, lei federal',
    tribunal: 'STJ',
    tipos: ['sumula'],
    quantidade: 676,
    peso: 2,
    cor: Color(0xFF2563EB),
    icone: Icons.balance_outlined,
  ),
  CategoriaSumulasAudio(
    id: 'tst',
    titulo: 'TST',
    descricao: 'Tribunal Superior do Trabalho',
    tribunal: 'TST',
    tipos: ['sumula'],
    quantidade: 463,
    peso: 1,
    cor: Color(0xFFF97316),
    icone: Icons.work_outline,
  ),
  CategoriaSumulasAudio(
    id: 'tse',
    titulo: 'TSE',
    descricao: 'Tribunal Superior Eleitoral',
    tribunal: 'TSE',
    tipos: ['sumula'],
    quantidade: 73,
    peso: 1,
    cor: Color(0xFF14B8A6),
    icone: Icons.how_to_vote_outlined,
  ),
  CategoriaSumulasAudio(
    id: 'stm',
    titulo: 'STM',
    descricao: 'Superior Tribunal Militar',
    tribunal: 'STM',
    tipos: ['sumula'],
    quantidade: 18,
    peso: 1,
    cor: Color(0xFF84CC16),
    icone: Icons.military_tech_outlined,
  ),
];

/// Categorias com total e com audio da RPC
/// sumulas_resumo_tribunais. Categoria sem linha na RPC mantem
/// a reserva datada, sem zero falso.
List<CategoriaSumulasAudio> categoriasSumulasComResumo(
  Map<String, ResumoSumulasTribunalEstudos> resumo,
) => [
  for (final categoria in categoriasSumulasAudioEstudos)
    if (somarResumoSumulas(
          resumo,
          tribunal: categoria.tribunal,
          tipos: categoria.tipos,
        )
        case final soma?)
      categoria.comResumo(total: soma.total, comAudio: soma.comAudio)
    else
      categoria,
];

String _txt(Object? v) => v?.toString().trim() ?? '';
int? _intOuNulo(Object? v) => v is num ? v.toInt() : int.tryParse(_txt(v));

List<FraseTranscricaoEstudos> _frasesTranscricao(Object? v) {
  final lista = v is Map ? v['frases'] : null;
  if (lista is! List) return const [];
  return [
    for (final f in lista)
      if (f is Map)
        FraseTranscricaoEstudos(
          paragrafo: _intOuNulo(f['paragrafo']) ?? 0,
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
  ];
}

Map<int, TabelaTranscricaoEstudos> _tabelasTranscricao(Object? v) {
  final t = v is Map ? v['tabela'] : null;
  if (t is! Map) return const {};
  final paragrafo = _intOuNulo(t['paragrafo']) ?? 5;
  List<String> textos(Object? x) =>
      x is List ? [for (final e in x) _txt(e)] : const [];
  return {
    paragrafo: TabelaTranscricaoEstudos(
      titulo: _txt(t['titulo']),
      cabecalho: textos(t['cabecalho']),
      linhas: [
        if (t['linhas'] is List)
          for (final l in t['linhas'] as List) textos(l),
      ],
    ),
  };
}

List<String> _textos(Object? v) =>
    v is List ? [for (final e in v) _txt(e)] : const [];

/// Ideia central, Cornell, formula e termos gravados no banco
/// a partir do roteiro da audioaula, ordem de Mason em
/// 2026-12-23. Sem as colunas, estudo nulo e o player mostra
/// so Sumula e Transcricao, reserva honesta.
EstudoAudioPlayerEstudos? _estudoDeMapa(Map<String, dynamic> r) {
  final ideia = _txt(r['audio_ideia_central']);
  final cornell = r['audio_resumo_cornell'] is Map
      ? Map<String, dynamic>.from(r['audio_resumo_cornell'] as Map)
      : const <String, dynamic>{};
  final formula = r['audio_formula'] is Map
      ? Map<String, dynamic>.from(r['audio_formula'] as Map)
      : const <String, dynamic>{};
  final termos = <TermoEstudoPlayerEstudos>[
    if (r['audio_termos'] is List)
      for (final t in r['audio_termos'] as List)
        if (t is Map)
          TermoEstudoPlayerEstudos(
            termo: _txt(t['termo']),
            explicacao: _txt(t['explicacao']),
          ),
  ];
  final estudo = EstudoAudioPlayerEstudos(
    ideiaCentral: ideia,
    cornellPerguntas: _textos(cornell['perguntas']),
    cornellAnotacoes: _textos(cornell['anotacoes']),
    cornellSintese: _txt(cornell['sintese']),
    formulaFrase: _txt(formula['frase']),
    formulaExplicacao: _txt(formula['explicacao']),
    formulaPassos: _textos(formula['passos']),
    termos: termos,
  );
  return estudo.vazio ? null : estudo;
}

class _SumulaAudio {
  const _SumulaAudio({
    required this.rotulo,
    required this.enunciado,
    required this.situacao,
    required this.ramo,
    required this.tipo,
    required this.numero,
    this.tribunal = '',
    this.numeroProposta,
    this.audioUrl = '',
    this.audioDuracaoSegundos,
    this.transcricao = const [],
    this.tabelasTranscricao = const {},
    this.roteiro = '',
    this.estudo,
    this.peso = 1,
  });
  final String rotulo;
  final String enunciado;
  final String situacao;
  final String ramo;
  final String tipo;
  final int? numero;
  final String tribunal;
  final int? numeroProposta;
  final String audioUrl;
  final double? audioDuracaoSegundos;
  final List<FraseTranscricaoEstudos> transcricao;
  final Map<int, TabelaTranscricaoEstudos> tabelasTranscricao;
  final String roteiro;
  final EstudoAudioPlayerEstudos? estudo;

  /// Peso de cobranca gravado no banco, coluna peso_cobranca,
  /// 1 baixo, 2 medio, 3 alto, ordem de Mason em 2026-12-23.
  final int peso;

  /// Chave da estrutura e do favorito, com tribunal: sumula
  /// de mesmo numero em STF e STJ nunca colide.
  String get chaveEstrutura =>
      '$tribunal-$tipo-${numero ?? numeroProposta ?? rotulo}';
  String get idFavorito => chaveEstrutura;

  /// Id antigo sem tribunal, so para migrar favorito salvo.
  String get idFavoritoAntigo => '$tipo-${numero ?? rotulo}';

  bool get temAudio =>
      audioUrl.isNotEmpty || (tipo == 'vinculante' && numero == 14);

  factory _SumulaAudio.deMapa(Map<String, dynamic> r) {
    final tipo = _txt(r['tipo']);
    final tribunal = _txt(r['tribunal']);
    final numero = _intOuNulo(r['numero']);
    final proposta = _intOuNulo(r['numero_proposta']);
    return _SumulaAudio(
      rotulo: switch (tipo) {
        'vinculante' => 'Súmula Vinculante ${numero ?? ''}'.trim(),
        'proposta_vinculante' =>
          'PSV ${proposta ?? ''}, proposta aprovada'.trim(),
        _ => 'Súmula ${numero ?? ''} do $tribunal'.trim(),
      },
      enunciado: _txt(r['enunciado']),
      situacao: _txt(r['situacao']),
      ramo: _txt(r['ramo']),
      tipo: tipo,
      numero: numero,
      tribunal: tribunal,
      numeroProposta: proposta,
      audioUrl: _txt(r['audio_url']),
      audioDuracaoSegundos: (r['audio_duracao_segundos'] as num?)?.toDouble(),
      peso: (_intOuNulo(r['peso_cobranca']) ?? 1).clamp(1, 3),
      transcricao: _frasesTranscricao(r['audio_transcricao']),
      tabelasTranscricao: _tabelasTranscricao(r['audio_transcricao']),
      roteiro: _txt(r['audio_roteiro']),
      estudo: _estudoDeMapa(r),
    );
  }
}

/// Faixa da sumula a partir do item leve ou completo.
FaixaPlayerGlobal _faixaSumulaAudio(
  _SumulaAudio item, {
  required String subtitulo,
  required Color cor,
}) => FaixaPlayerGlobal(
  id: 'sumula-audio-${item.chaveEstrutura}',
  titulo: item.rotulo,
  subtitulo: subtitulo,
  url: item.audioUrl.isNotEmpty ? item.audioUrl : audioUrlAudioaulaSv14,
  cor: cor,
  icone: Icons.gavel_rounded,
  transcricao: item.transcricao,
  tabelasTranscricao: item.tabelasTranscricao,
  transcricaoTexto: item.roteiro.isNotEmpty ? item.roteiro : item.enunciado,
  fonteTitulo: 'Súmula',
  fonteTexto: item.enunciado,
  fonteDescricao: [
    if (item.ramo.trim().isNotEmpty) item.ramo.trim(),
    if (item.situacao.trim().isNotEmpty) item.situacao.trim(),
  ].join(' · '),
  estudo: item.estudo,
);

/// Detalhe de uma sumula so, transcricao, roteiro e estudo,
/// buscado ao tocar. Lista e busca sao leves. Cache de
/// memoria com teto, reabrir a mesma nao volta a rede.
final _detalheSumulaCache = <String, _SumulaAudio>{};
final _detalheSumulaEmVoo = <String, Future<_SumulaAudio?>>{};

Future<_SumulaAudio?> buscarDetalheSumulaAudio(_SumulaAudio item) {
  if (item.transcricao.isNotEmpty || item.estudo != null) {
    return Future.value(item);
  }
  final chave = item.chaveEstrutura;
  final pronto = _detalheSumulaCache.remove(chave);
  if (pronto != null) {
    _detalheSumulaCache[chave] = pronto;
    return Future.value(pronto);
  }
  return _detalheSumulaEmVoo.putIfAbsent(chave, () async {
    try {
      var consulta = Supabase.instance.client
          .from('sumulas')
          .select(
            'tribunal,tipo,numero,numero_proposta,enunciado,'
            'situacao,ramo,audio_url,audio_duracao_segundos,peso_cobranca,audio_transcricao,audio_roteiro,audio_ideia_central,audio_resumo_cornell,audio_formula,audio_termos',
          )
          .eq('tribunal', item.tribunal)
          .eq('tipo', item.tipo);
      consulta = item.tipo == 'proposta_vinculante'
          ? consulta.eq('numero_proposta', item.numeroProposta ?? -1)
          : consulta.eq('numero', item.numero ?? -1);
      final linhas = await consulta
          .limit(1)
          .timeout(const Duration(seconds: 12));
      if ((linhas as List).isEmpty) return null;
      final completo = _SumulaAudio.deMapa(
        Map<String, dynamic>.from(linhas.first as Map),
      );
      _detalheSumulaCache[chave] = completo;
      while (_detalheSumulaCache.length > 24) {
        _detalheSumulaCache.remove(_detalheSumulaCache.keys.first);
      }
      return completo;
    } catch (_) {
      return null;
    } finally {
      _detalheSumulaEmVoo.remove(chave);
    }
  });
}

/// Play imediato com o item leve, detalhe entra na folha
/// aberta sem reabrir nem segurar o toque.
void aquecerDetalheSumulaAudio(
  _SumulaAudio item, {
  required String subtitulo,
  required Color cor,
}) {
  if (item.transcricao.isNotEmpty || item.estudo != null) return;
  unawaited(
    buscarDetalheSumulaAudio(item).then((completo) {
      if (completo == null) return;
      PlayerGlobalVacatio.instancia.atualizarFaixa(
        _faixaSumulaAudio(completo, subtitulo: subtitulo, cor: cor),
      );
    }),
  );
}

/// Titulo legivel a partir da chave tribunal-tipo-numero,
/// para Favoritos, Recentes e Em Alta da conta.
String _tituloChaveSumula(String chave) {
  final partes = chave.split('-');
  if (partes.length < 3) return chave;
  final tribunal = partes[0];
  final tipo = partes[1];
  final numero = partes.sublist(2).join('-');
  return switch (tipo) {
    'vinculante' => 'Súmula Vinculante $numero',
    'proposta_vinculante' => 'PSV $numero, proposta aprovada',
    _ => 'Súmula $numero do $tribunal',
  };
}

CategoriaSumulasAudio? _categoriaDaChaveSumula(String chave) {
  final partes = chave.split('-');
  if (partes.length < 3) return null;
  for (final categoria in categoriasSumulasAudioEstudos) {
    if (categoria.tribunal == partes[0] &&
        categoria.tipos.contains(partes[1])) {
      return categoria;
    }
  }
  return null;
}

// Regra 705 B: concluidas agrupadas por categoria em uma
// passagem pelo progresso. Antes cada card de categoria
// varria o progresso inteiro, e a tela da categoria varria
// de novo a cada leitura do mesmo numero no build.
Map<String, int> _agruparConcluidasSumulas(
  Map<String, ProgressoEstruturaEstudos> progresso,
) {
  final agrupadas = <String, int>{};
  for (final entrada in progresso.entries) {
    if (!entrada.value.concluida) continue;
    final categoriaId = _categoriaDaChaveSumula(entrada.key)?.id;
    if (categoriaId == null) continue;
    agrupadas[categoriaId] = (agrupadas[categoriaId] ?? 0) + 1;
  }
  return agrupadas;
}

/// Quantas sumulas tem audio de verdade no banco agora.
/// Null quando a contagem nao responde: desempenho honesto
/// nunca afirma o catalogo inteiro com audio no piloto.
Future<int?> _contarSumulasComAudio() async {
  final resumo = await carregarResumoSumulasTribunais();
  if (resumo.isNotEmpty) {
    return resumo.values.fold<int>(0, (soma, linha) => soma + linha.comAudio);
  }
  try {
    if (supabaseAnonKeyVacatio.isEmpty) return null;
    return await Supabase.instance.client
        .from('sumulas')
        .count(CountOption.exact)
        .not('audio_url', 'is', null)
        .neq('audio_url', '')
        .timeout(const Duration(seconds: 12));
  } catch (_) {
    return null;
  }
}

/// Tela inicial da funcao: categorias por importancia, sem
/// alternancia, igual a primeira tela das Sumulas do Vade Mecum.
class TelaSumulasAudioEstudos extends StatefulWidget {
  const TelaSumulasAudioEstudos({super.key});
  @override
  State<TelaSumulasAudioEstudos> createState() =>
      _TelaSumulasAudioEstudosState();
}

class _TelaSumulasAudioEstudosState extends State<TelaSumulasAudioEstudos> {
  final _buscaCtrl = TextEditingController();
  final _buscaFoco = FocusNode();
  final _rolagem = ScrollController();
  String _busca = '';
  // Campos novos preguiçosos, regra 432.
  Timer? _debounceBuscaCache;
  List<_SumulaAudio>? _resultadosBuscaCache;
  List<_SumulaAudio> get _resultadosBusca => _resultadosBuscaCache ??= const [];
  set _resultadosBusca(List<_SumulaAudio> v) => _resultadosBuscaCache = v;
  bool? _buscandoCache;
  bool get _buscando => _buscandoCache ?? false;
  set _buscando(bool v) => _buscandoCache = v;
  // Progresso da estrutura na conta, funcao sumulas, chave
  // tribunal-tipo-numero. Campos novos preguiçosos, regra 432.
  Map<String, ProgressoEstruturaEstudos>? _progressoEstruturaCache;
  Map<String, ProgressoEstruturaEstudos> get _progressoEstrutura =>
      _progressoEstruturaCache ??= {};
  set _progressoEstrutura(Map<String, ProgressoEstruturaEstudos> v) =>
      _progressoEstruturaCache = v;
  Set<String>? _favoritosAparelhoCache;
  Set<String> get _favoritosAparelho => _favoritosAparelhoCache ??= {};
  set _favoritosAparelho(Set<String> v) => _favoritosAparelhoCache = v;
  String? _ultimaChavePosicaoCache;
  int? _ultimoPercentualSalvoCache;
  bool? _ouvindoPlayerCache;
  // Concluidas por categoria memoizadas pela identidade do
  // mapa de progresso, regra 705 B.
  Map<String, ProgressoEstruturaEstudos>? _concluidasFonteMemo;
  Map<String, int>? _concluidasPorCategoriaMemo;

  Map<String, int> get _concluidasPorCategoria {
    final progresso = _progressoEstrutura;
    if (!identical(_concluidasFonteMemo, progresso) ||
        _concluidasPorCategoriaMemo == null) {
      _concluidasFonteMemo = progresso;
      _concluidasPorCategoriaMemo = _agruparConcluidasSumulas(progresso);
    }
    return _concluidasPorCategoriaMemo!;
  }

  @override
  void initState() {
    super.initState();
    PlayerGlobalVacatio.instancia.addListener(_aoMudarPlayerSumulas);
    _ouvindoPlayerCache = true;
    unawaited(_carregarProgressoEstrutura());
    unawaited(_carregarResumoCategorias());
  }

  List<CategoriaSumulasAudio> _categorias = categoriasSumulasAudioEstudos;

  Future<void> _carregarResumoCategorias() async {
    final resumo = await carregarResumoSumulasTribunais();
    if (!mounted || resumo.isEmpty) return;
    setState(() => _categorias = categoriasSumulasComResumo(resumo));
  }

  Future<void> _carregarProgressoEstrutura() async {
    final progresso = await ServicoEstruturaProgressoEstudos.ler('sumulas');
    final aparelho = await FavoritosAudioEstudos.carregar('sumulas');
    if (mounted) {
      setState(() {
        _progressoEstrutura = progresso;
        _favoritosAparelho = aparelho;
      });
    }
  }

  bool _ehFavoritoBusca(_SumulaAudio item) =>
      _favoritosAparelho.contains(item.idFavorito) ||
      _favoritosAparelho.contains(item.idFavoritoAntigo) ||
      (_progressoEstrutura[item.chaveEstrutura]?.favorito ?? false);

  /// Mesmo favorito da lista aberta, chave tribunal-tipo-numero
  /// na conta e no aparelho, com migracao do id antigo.
  Future<void> _alternarFavoritoBusca(_SumulaAudio item) async {
    final eraFavorito = _ehFavoritoBusca(item);
    final base = {..._favoritosAparelho}..remove(item.idFavoritoAntigo);
    var novo = await FavoritosAudioEstudos.alternar(
      'sumulas',
      item.idFavorito,
      base,
    );
    if (eraFavorito && novo.contains(item.idFavorito)) {
      novo = await FavoritosAudioEstudos.alternar(
        'sumulas',
        item.idFavorito,
        novo,
      );
    }
    if (mounted) {
      setState(() {
        _favoritosAparelho = novo;
        final anterior = _progressoEstrutura[item.chaveEstrutura];
        _progressoEstrutura = {
          ..._progressoEstrutura,
          item.chaveEstrutura: ProgressoEstruturaEstudos(
            percentual: anterior?.percentual ?? 0,
            concluida: anterior?.concluida ?? false,
            favorito: !eraFavorito,
            aberturas: anterior?.aberturas ?? 0,
          ),
        };
      });
    }
    unawaited(
      ServicoEstruturaProgressoEstudos.registrar(
        'sumulas',
        item.chaveEstrutura,
        favorito: !eraFavorito,
      ),
    );
  }

  /// Posicao real do player global vira percentual na conta,
  /// concluida aos 95 por cento, sem apagar conclusao anterior.
  /// Faixa sumula-audio-tribunal-tipo-numero.
  void _aoMudarPlayerSumulas() {
    final player = PlayerGlobalVacatio.instancia;
    final faixa = player.faixaAtual;
    if (faixa == null || !faixa.id.startsWith('sumula-audio-')) return;
    final chave = faixa.id.substring('sumula-audio-'.length);
    final duracao = player.duracao?.inMilliseconds ?? 0;
    if (duracao <= 0) return;
    final percentual = ((player.posicao.inMilliseconds / duracao) * 100)
        .round()
        .clamp(0, 100);
    final anterior = _progressoEstrutura[chave];
    final concluida = (anterior?.concluida ?? false) || percentual >= 95;
    // Regra 673: redesenha a cada 5 por cento ou conclusao,
    // nao a cada aviso do player.
    if (anterior == null ||
        (percentual - anterior.percentual).abs() >= 5 ||
        anterior.concluida != concluida) {
      if (mounted) {
        setState(
          () => _progressoEstrutura = {
            ..._progressoEstrutura,
            chave: ProgressoEstruturaEstudos(
              percentual: percentual,
              concluida: concluida,
              favorito: anterior?.favorito ?? false,
              aberturas: anterior?.aberturas ?? 0,
            ),
          },
        );
      }
    }
    _salvarPosicaoSumula();
  }

  void _salvarPosicaoSumula({bool forcado = false}) {
    final player = PlayerGlobalVacatio.instancia;
    final faixa = player.faixaAtual;
    if (faixa == null || !faixa.id.startsWith('sumula-audio-')) return;
    final chave = faixa.id.substring('sumula-audio-'.length);
    final progresso = _progressoEstrutura[chave];
    if (progresso == null) return;
    final ultimo = _ultimoPercentualSalvoCache;
    if (!forcado &&
        _ultimaChavePosicaoCache == chave &&
        ultimo != null &&
        player.tocando &&
        (progresso.percentual - ultimo).abs() < 5 &&
        !(progresso.concluida && ultimo < 95)) {
      return;
    }
    _ultimaChavePosicaoCache = chave;
    _ultimoPercentualSalvoCache = progresso.percentual;
    unawaited(
      ServicoEstruturaProgressoEstudos.registrar(
        'sumulas',
        chave,
        percentual: progresso.percentual,
        concluida: progresso.concluida,
      ),
    );
  }

  @override
  void dispose() {
    _salvarPosicaoSumula(forcado: true);
    if (_ouvindoPlayerCache ?? false) {
      PlayerGlobalVacatio.instancia.removeListener(_aoMudarPlayerSumulas);
    }
    _debounceBuscaCache?.cancel();
    _buscaCtrl.dispose();
    _buscaFoco.dispose();
    _rolagem.dispose();
    super.dispose();
  }

  /// Busca propria das Sumulas, regra 465: numero, tema, ramo
  /// ou tribunal em todas as sumulas com audio, sem misturar
  /// outra funcao. Resultado tocado toca play direto.
  void _aoBuscar(String valor) {
    setState(() => _busca = valor);
    _debounceBuscaCache?.cancel();
    if (valor.trim().length < 2) {
      setState(() {
        _resultadosBusca = const [];
        _buscando = false;
      });
      return;
    }
    setState(() => _buscando = true);
    _debounceBuscaCache = Timer(const Duration(milliseconds: 450), () async {
      try {
        var consulta = Supabase.instance.client
            .from('sumulas')
            .select(
              'tribunal,tipo,numero,numero_proposta,enunciado,'
              'situacao,ramo,audio_url,audio_duracao_segundos,peso_cobranca',
            )
            .not('audio_url', 'is', null)
            .neq('audio_url', '');
        final limpo = valor.trim().replaceAll(RegExp(r'[%(),*]'), ' ').trim();
        final numero = int.tryParse(limpo);
        consulta = numero != null
            ? consulta.or('numero.eq.$numero,numero_proposta.eq.$numero')
            : consulta.or(
                'enunciado.ilike.%$limpo%,ramo.ilike.%$limpo%,tribunal.ilike.%$limpo%',
              );
        final linhas = await consulta
            .order('peso_cobranca', ascending: false)
            .limit(30)
            .timeout(const Duration(seconds: 12));
        if (!mounted || _busca != valor) return;
        setState(() {
          _resultadosBusca = [
            for (final linha in linhas as List)
              _SumulaAudio.deMapa(Map<String, dynamic>.from(linha as Map)),
          ];
          _buscando = false;
        });
      } catch (_) {
        if (mounted && _busca == valor) {
          setState(() {
            _resultadosBusca = const [];
            _buscando = false;
          });
        }
      }
    });
  }

  Future<void> _tocarResultado(
    _SumulaAudio item, {
    bool registrarAbertura = true,
  }) async {
    if (!item.temAudio) return;
    if (registrarAbertura) {
      unawaited(
        ServicoEstruturaProgressoEstudos.registrar(
          'sumulas',
          item.chaveEstrutura,
          abertura: true,
        ),
      );
    }
    unawaited(
      PlayerGlobalVacatio.instancia.tocarFaixa(
        _faixaSumulaAudio(
          item,
          subtitulo: 'Audioaula · Súmulas',
          cor: const Color(0xFFE61942),
        ),
      ),
    );
    aquecerDetalheSumulaAudio(
      item,
      subtitulo: 'Audioaula · Súmulas',
      cor: const Color(0xFFE61942),
    );
    if (mounted) await abrirFolhaPlayerGlobal(context);
  }

  @override
  Widget build(BuildContext context) {
    final termo = _busca.trim().toLowerCase();
    final itens = _categorias
        .where(
          (e) =>
              termo.isEmpty ||
              e.titulo.toLowerCase().contains(termo) ||
              e.descricao.toLowerCase().contains(termo),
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
                chave: 'sumulas-audio',
                tituloPrimeiraLinha: 'Súmulas',
                tituloSegundaLinha: 'em áudio',
                descricao: 'Ouça cada súmula explicada, da mais importante para a menos cobrada.',
                imagem: 'assets/images/sumulas-painel.webp',
                cor: const Color(0xFFE61942),
                corClara: const Color(0xFFFF5252),
                buscaPlaceholder: 'Buscar número, tema ou tribunal',
                buscaSubtitulo:
                    'Busca só das Súmulas, resultado toca play direto',
                buscaController: _buscaCtrl,
                buscaFocusNode: _buscaFoco,
                onBuscaChanged: _aoBuscar,
                acoes: acoesPadraoAudioEstudos(
                  onEmAlta: () => _abrirAtalho('alta'),
                  onFavoritos: () => _abrirAtalho('favoritos'),
                  onRecentes: () => _abrirAtalho('recentes'),
                  onDesempenho: () => _abrirAtalho('desempenho'),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (termo.isNotEmpty) ...[
                      if (_buscando) ...[
                        const EsqueletoListaAudioEstudos(
                          key: Key('sumulas-busca-esqueleto'),
                        ),
                        const SizedBox(height: 10),
                      ],
                      if (_resultadosBusca.isNotEmpty) ...[
                        const TituloSecaoAudioEstudos(
                          titulo: 'Súmulas com áudio',
                          subtitulo: 'Toque para ouvir',
                          icone: Icons.headphones_outlined,
                          cor: Color(0xFFE61942),
                        ),
                        const SizedBox(height: 12),
                        for (final item in _resultadosBusca) ...[
                          ItemListaAudioEstudos(
                            titulo: item.rotulo,
                            subtitulo: [
                              if (item.ramo.isNotEmpty) item.ramo,
                              rotuloCorPesoCobranca(item.peso).$1,
                              if ((_progressoEstrutura[item.chaveEstrutura]
                                          ?.percentual ??
                                      0) >
                                  0)
                                _progressoEstrutura[item.chaveEstrutura]!
                                        .concluida
                                    ? 'Concluída'
                                    : '${_progressoEstrutura[item.chaveEstrutura]!.percentual}% ouvido',
                              item.enunciado,
                            ].join(' · '),
                            cor:
                                _categoriaDaChaveSumula(item.chaveEstrutura)
                                    ?.cor ??
                                const Color(0xFFE61942),
                            disponivel: item.temAudio,
                            concluido:
                                _progressoEstrutura[item.chaveEstrutura]
                                    ?.concluida ??
                                false,
                            progresso:
                                ((_progressoEstrutura[item.chaveEstrutura]
                                            ?.percentual ??
                                        0) >
                                    0)
                                ? _progressoEstrutura[item.chaveEstrutura]!
                                          .percentual /
                                      100
                                : null,
                            favorito: _ehFavoritoBusca(item),
                            onFavorito: () => _alternarFavoritoBusca(item),
                            onTap: () => _tocarResultado(item),
                            chaveItem: Key(
                              'sumulas-busca-${item.tipo}-${item.numero}',
                            ),
                            chaveFavorito: Key(
                              'sumulas-busca-favorito-${item.chaveEstrutura}',
                            ),
                          ),
                          const SizedBox(height: 8),
                        ],
                        const SizedBox(height: 14),
                      ],
                      if (!_buscando &&
                          _resultadosBusca.isEmpty &&
                          itens.isEmpty)
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 32),
                          child: Text(
                            'Nenhuma súmula com áudio com esse nome.',
                            textAlign: TextAlign.center,
                            style: TextStyle(color: _muted, fontSize: 13.5),
                          ),
                        ),
                    ],
                    if (itens.isNotEmpty) ...[
                      const TituloSecaoAudioEstudos(
                        titulo: 'Categorias',
                        subtitulo: 'Vinculantes primeiro, depois por tribunal',
                        icone: Icons.gavel_outlined,
                        cor: Color(0xFFE61942),
                      ),
                      const SizedBox(height: 12),
                      // Regra 659: categorias como duas capas por
                      // linha, progresso em circulo e sem tag Peso
                      // na capa. Peso so dentro da categoria.
                      LayoutBuilder(
                        builder: (context, restricoes) {
                          final colunas = restricoes.maxWidth >= 900 ? 3 : 2;
                          // Wrap com tamanho calculado no lugar de
                          // GridView shrinkWrap: teto da arquitetura
                          // leve, regra 424, mesmo desenho de capas.
                          final larguraCapa =
                              (restricoes.maxWidth - 10 * (colunas - 1)) /
                              colunas;
                          final alturaCapa =
                              larguraCapa / (colunas == 2 ? .86 : 1.05);
                          return Wrap(
                            spacing: 10,
                            runSpacing: 10,
                            children: [
                              for (final item in itens)
                                SizedBox(
                                  width: larguraCapa,
                                  height: alturaCapa,
                                  child: _LinhaCategoria(
                                    categoria: item,
                                    concluidas: _concluidasCategoria(item),
                                    onTap: () => _abrirCategoriaTelaToda(item),
                                  ),
                                ),
                            ],
                          );
                        },
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
          AcoesFlutuantesVoltarPesquisarEstudos(
            rolagem: _rolagem,
            cor: const Color(0xFFE61942),
            placeholder: 'Buscar número, tema ou tribunal',
            chavePrefixo: 'sumulas-audio',
            onPesquisar: () => subirEFocarBuscaEstudos(_rolagem, _buscaFoco),
          ),
        ],
      ),
    );
  }

  int _concluidasCategoria(CategoriaSumulasAudio categoria) =>
      _concluidasPorCategoria[categoria.id] ?? 0;

  /// Regra 659: clicar na categoria abre tela toda, nunca
  /// folha por cima. A lista de dentro segue o padrao das
  /// Pilulas, com fechar visivel, busca, metas em bolinhas,
  /// colecoes em carrossel e tag Peso so dentro.
  Future<void> _abrirCategoriaTelaToda(CategoriaSumulasAudio categoria) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        settings: RouteSettings(name: 'sumulas-audio-${categoria.id}'),
        builder: (_) => _TelaListaSumulasAudio(categoria: categoria),
      ),
    );
    unawaited(_carregarProgressoEstrutura());
  }

  /// Toca a sumula da chave buscando a linha completa com
  /// transcricao e estudo. Sem audio, avisa honesto.
  Future<void> _tocarPorChave(
    String chave, {
    bool registrarAbertura = true,
  }) async {
    final partes = chave.split('-');
    if (partes.length < 3) return;
    final tribunal = partes[0];
    final tipo = partes[1];
    final numero = int.tryParse(partes.sublist(2).join('-'));
    try {
      var consulta = Supabase.instance.client
          .from('sumulas')
          .select(
            'tribunal,tipo,numero,numero_proposta,enunciado,'
            'situacao,ramo,audio_url,audio_duracao_segundos,peso_cobranca,audio_transcricao,audio_roteiro,audio_ideia_central,audio_resumo_cornell,audio_formula,audio_termos',
          )
          .eq('tribunal', tribunal)
          .eq('tipo', tipo);
      consulta = tipo == 'proposta_vinculante'
          ? consulta.eq('numero_proposta', numero ?? -1)
          : consulta.eq('numero', numero ?? -1);
      final linhas = await consulta
          .limit(1)
          .timeout(const Duration(seconds: 12));
      if (!mounted) return;
      if ((linhas as List).isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Súmula não encontrada agora.')),
        );
        return;
      }
      final item = _SumulaAudio.deMapa(
        Map<String, dynamic>.from(linhas.first as Map),
      );
      if (!item.temAudio) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Audioaula desta súmula ainda em produção.'),
          ),
        );
        return;
      }
      await _tocarResultado(item, registrarAbertura: registrarAbertura);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Não foi possível abrir esta súmula agora.'),
          ),
        );
      }
    }
  }

  Future<void> _abrirAtalho(String chave) async {
    const corAtalho = Color(0xFFE61942);
    switch (chave) {
      case 'desempenho':
        // Desempenho honesto: catalogo de 2.030 sumulas nao e
        // audio pronto. Com audio e a contagem real do banco,
        // concluida e a conta da pessoa, categoria abre a lista.
        final comAudio = await _contarSumulasComAudio();
        if (!mounted) return;
        final concluidas = _progressoEstrutura.values
            .where((p) => p.concluida)
            .length;
        final emAndamento = _progressoEstrutura.values
            .where((p) => !p.concluida && p.percentual > 0)
            .length;
        final aberturas = _progressoEstrutura.values.fold<int>(
          0,
          (soma, p) => soma + p.aberturas,
        );
        final totalCatalogo = _categorias.fold<int>(
          0,
          (soma, c) => soma + c.quantidade,
        );
        await _abrirTelaAtalhoAprendaAudio(
          context,
          chave: 'sumulas-desempenho',
          titulo: 'Desempenho',
          descricao: 'Seu avanço nas Súmulas, salvo na sua conta.',
          icone: Icons.bar_chart_outlined,
          cor: corAtalho,
          itens: [
            ItemFolhaAtalhoAprendaAudio(
              titulo: comAudio == null
                  ? 'Áudios prontos: contagem indisponível agora'
                  : '$comAudio de $totalCatalogo súmulas com audioaula pronta',
              subtitulo: 'O restante entra conforme o áudio for produzido, sem número inventado.',
              icone: Icons.headphones_outlined,
            ),
            ItemFolhaAtalhoAprendaAudio(
              titulo: '$concluidas súmulas concluídas',
              subtitulo: concluidas == 0
                  ? 'Ouça uma audioaula até 95% para concluir a primeira.'
                  : 'Concluída é audioaula ouvida até 95% ou mais.',
              icone: Icons.emoji_events_outlined,
            ),
            ItemFolhaAtalhoAprendaAudio(
              titulo: '$emAndamento em andamento',
              subtitulo: 'Continue pelos Recentes.',
              icone: Icons.headphones,
              onTap: () => _abrirAtalho('recentes'),
            ),
            ItemFolhaAtalhoAprendaAudio(
              titulo: '$aberturas aberturas registradas',
              subtitulo: 'Plays das audioaulas salvos na sua conta.',
              icone: Icons.play_circle_outline,
            ),
            for (final categoria in _categorias)
              ItemFolhaAtalhoAprendaAudio(
                titulo:
                    '${categoria.titulo} · ${_concluidasCategoria(categoria)} de ${categoria.denominadorProgresso} concluídas',
                subtitulo: categoria.descricao,
                icone: categoria.icone,
                cor: categoria.cor,
                onTap: () => _abrirCategoriaTelaToda(categoria),
              ),
          ],
        );
      case 'favoritos':
        final favoritos = _progressoEstrutura.entries
            .where((e) => e.value.favorito)
            .toList();
        await _abrirTelaAtalhoAprendaAudio(
          context,
          chave: 'sumulas-favoritos',
          titulo: 'Favoritos',
          descricao: 'Súmulas que você guardou, toque para ouvir.',
          icone: Icons.favorite_border,
          cor: corAtalho,
          textoVazio:
              'Nenhum favorito ainda. Favorite uma súmula e ela aparece aqui.',
          itens: [
            for (final entrada in favoritos)
              ItemFolhaAtalhoAprendaAudio(
                titulo: _tituloChaveSumula(entrada.key),
                subtitulo: entrada.value.concluida
                    ? 'Concluída'
                    : entrada.value.percentual > 0
                    ? '${entrada.value.percentual}% ouvido'
                    : 'Guardada para ouvir',
                icone: Icons.favorite,
                cor: _categoriaDaChaveSumula(entrada.key)?.cor,
                onTap: () => _tocarPorChave(entrada.key),
              ),
          ],
        );
      case 'recentes':
        // A estrutura guarda aberturas, sem ordem de ultimo
        // acesso exposta: lista pelas mais abertas por voce,
        // rotulo honesto no subtitulo.
        final recentes =
            _progressoEstrutura.entries
                .where((e) => e.value.aberturas > 0)
                .toList()
              ..sort((a, b) => b.value.aberturas.compareTo(a.value.aberturas));
        await _abrirTelaAtalhoAprendaAudio(
          context,
          chave: 'sumulas-recentes',
          titulo: 'Recentes',
          descricao: 'Súmulas que você já abriu, toque para continuar.',
          icone: Icons.history,
          cor: corAtalho,
          textoVazio: 'Nada ouvido ainda. Comece por uma categoria.',
          itens: [
            for (final entrada in recentes.take(25))
              ItemFolhaAtalhoAprendaAudio(
                titulo: _tituloChaveSumula(entrada.key),
                subtitulo:
                    '${entrada.value.aberturas} aberturas suas${entrada.value.concluida
                        ? ' · concluída'
                        : entrada.value.percentual > 0
                        ? ' · ${entrada.value.percentual}% ouvido'
                        : ''}',
                icone: Icons.headphones,
                cor: _categoriaDaChaveSumula(entrada.key)?.cor,
                onTap: () => _tocarPorChave(entrada.key),
              ),
          ],
        );
      case 'alta':
        final alta = await ServicoEstruturaProgressoEstudos.emAlta('sumulas');
        if (!mounted) return;
        await _abrirTelaAtalhoAprendaAudio(
          context,
          chave: 'sumulas-em-alta',
          titulo: 'Em Alta',
          descricao: 'As súmulas mais ouvidas por todos os alunos.',
          icone: Icons.local_fire_department_outlined,
          cor: corAtalho,
          textoVazio: 'Ainda sem súmulas ouvidas registradas. O ranking nasce das ouvidas de verdade.',
          itens: [
            for (final linha in alta)
              ItemFolhaAtalhoAprendaAudio(
                titulo: _tituloChaveSumula('${linha['chave']}'),
                subtitulo:
                    '${linha['aberturas']} aberturas · ${linha['pessoas']} alunos',
                icone: Icons.local_fire_department_outlined,
                cor: _categoriaDaChaveSumula('${linha['chave']}')?.cor,
                onTap: () => _tocarPorChave('${linha['chave']}'),
              ),
          ],
        );
    }
  }
}

class _LinhaCategoria extends StatelessWidget {
  const _LinhaCategoria({
    required this.categoria,
    this.concluidas = 0,
    this.onTap,
  });
  final CategoriaSumulasAudio categoria;
  final int concluidas;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final fracao = categoria.denominadorProgresso == 0
        ? 0.0
        : (concluidas / categoria.denominadorProgresso).clamp(0.0, 1.0);
    final percentual = (fracao * 100).round();
    return Material(
      color: corSuperficieLista,
      borderRadius: BorderRadius.circular(18),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        key: Key('sumulas-audio-categoria-${categoria.id}'),
        borderRadius: BorderRadius.circular(18),
        onTap:
            onTap ??
            () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => _TelaListaSumulasAudio(categoria: categoria),
              ),
            ),
        child: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                categoria.cor.withValues(alpha: .34),
                corSuperficieLista,
              ],
            ),
          ),
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Regra 387: icone da lista sem fundo atras, so a cor.
                  Icon(categoria.icone, color: categoria.cor, size: 30),
                  const Spacer(),
                  // Regra 659: progresso em circulo na capa.
                  SizedBox(
                    width: 52,
                    height: 52,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        CircularProgressIndicator(
                          key: Key('sumulas-audio-progresso-${categoria.id}'),
                          value: fracao == 0 ? .001 : fracao,
                          strokeWidth: 5,
                          backgroundColor: Colors.white.withValues(alpha: .14),
                          valueColor: AlwaysStoppedAnimation(categoria.cor),
                        ),
                        Text(
                          '$percentual%',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w400,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const Spacer(),
              Text(
                categoria.titulo,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 19,
                  fontWeight: FontWeight.w400,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                categoria.comAudio == null
                    ? '${categoria.quantidade} súmulas'
                    : '${categoria.quantidade} súmulas · '
                          '${categoria.comAudio} com áudio',
                style: TextStyle(
                  color: categoria.cor,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w400,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                '$concluidas de ${categoria.denominadorProgresso} concluídas',
                style: const TextStyle(color: _muted, fontSize: 11.5),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Lista das audioaulas de uma categoria, paginando de 50 em 50
/// no servidor, busca por numero ou tema.
class _TelaListaSumulasAudio extends StatefulWidget {
  const _TelaListaSumulasAudio({required this.categoria});
  final CategoriaSumulasAudio categoria;

  @override
  State<_TelaListaSumulasAudio> createState() => _TelaListaSumulasAudioState();
}

class _TelaListaSumulasAudioState extends State<_TelaListaSumulasAudio> {
  final _rolagem = ScrollController();
  final _buscaCtrl = TextEditingController();
  final _buscaFoco = FocusNode();
  final _itens = <_SumulaAudio>[];
  var _busca = '';
  var _carregando = true;
  var _carregandoMais = false;
  var _erro = false;
  var _acabou = false;
  var _ordenacao = OrdenacaoListaAudio.todos;
  var _favoritos = <String>{};
  Timer? _debounce;
  // Progresso da estrutura na conta, funcao sumulas.
  // Campos novos preguiçosos, regra 432.
  Map<String, ProgressoEstruturaEstudos>? _progressoEstruturaCache;
  Map<String, ProgressoEstruturaEstudos> get _progressoEstrutura =>
      _progressoEstruturaCache ??= {};
  set _progressoEstrutura(Map<String, ProgressoEstruturaEstudos> v) =>
      _progressoEstruturaCache = v;
  bool? _ouvindoPlayerCache;

  bool _ehFavorito(_SumulaAudio item) =>
      _favoritos.contains(item.idFavorito) ||
      _favoritos.contains(item.idFavoritoAntigo) ||
      (_progressoEstrutura[item.chaveEstrutura]?.favorito ?? false);

  Map<String, ProgressoEstruturaEstudos>? _concluidasFonteMemo;
  Map<String, int>? _concluidasPorCategoriaMemo;

  int get _concluidasCategoria {
    final progresso = _progressoEstrutura;
    if (!identical(_concluidasFonteMemo, progresso) ||
        _concluidasPorCategoriaMemo == null) {
      _concluidasFonteMemo = progresso;
      _concluidasPorCategoriaMemo = _agruparConcluidasSumulas(progresso);
    }
    return _concluidasPorCategoriaMemo![widget.categoria.id] ?? 0;
  }

  @override
  void initState() {
    super.initState();
    _rolagem.addListener(_aoRolar);
    PlayerGlobalVacatio.instancia.addListener(_aoMudarPlayerLista);
    _ouvindoPlayerCache = true;
    unawaited(_carregarProgressoLista());
    unawaited(_carregarResumoColecoes());
    _carregar(primeira: true);
  }

  List<CategoriaSumulasAudio> _colecoes = categoriasSumulasAudioEstudos;

  Future<void> _carregarResumoColecoes() async {
    final resumo = await carregarResumoSumulasTribunais();
    if (!mounted || resumo.isEmpty) return;
    setState(() => _colecoes = categoriasSumulasComResumo(resumo));
  }

  /// Favorito da conta e do aparelho juntos, com migracao do
  /// id antigo sem tribunal para a chave com tribunal.
  Future<void> _carregarProgressoLista() async {
    final aparelho = await FavoritosAudioEstudos.carregar('sumulas');
    final progresso = await ServicoEstruturaProgressoEstudos.ler('sumulas');
    if (!mounted) return;
    setState(() {
      _progressoEstrutura = progresso;
      _favoritos = {
        ...aparelho,
        for (final entrada in progresso.entries)
          if (entrada.value.favorito) entrada.key,
      };
    });
  }

  /// So espelha a posicao na lista. Quem grava na conta e a
  /// tela inicial, que segue montada embaixo desta lista.
  void _aoMudarPlayerLista() {
    final player = PlayerGlobalVacatio.instancia;
    final faixa = player.faixaAtual;
    if (faixa == null || !faixa.id.startsWith('sumula-audio-')) return;
    final chave = faixa.id.substring('sumula-audio-'.length);
    final duracao = player.duracao?.inMilliseconds ?? 0;
    if (duracao <= 0 || !mounted) return;
    final percentual = ((player.posicao.inMilliseconds / duracao) * 100)
        .round()
        .clamp(0, 100);
    final anterior = _progressoEstrutura[chave];
    // Regra 673: mesmo freio de 5 por cento na lista.
    if (anterior != null &&
        (percentual - anterior.percentual).abs() < 5 &&
        percentual < 95) {
      return;
    }
    setState(
      () => _progressoEstrutura = {
        ..._progressoEstrutura,
        chave: ProgressoEstruturaEstudos(
          percentual: percentual,
          concluida: (anterior?.concluida ?? false) || percentual >= 95,
          favorito: anterior?.favorito ?? false,
          aberturas: anterior?.aberturas ?? 0,
        ),
      },
    );
  }

  @override
  void dispose() {
    if (_ouvindoPlayerCache ?? false) {
      PlayerGlobalVacatio.instancia.removeListener(_aoMudarPlayerLista);
    }
    _debounce?.cancel();
    _buscaCtrl.dispose();
    _buscaFoco.dispose();
    _rolagem.dispose();
    super.dispose();
  }

  void _aoRolar() {
    if (!_rolagem.hasClients || _carregandoMais || _acabou) return;
    if (_rolagem.position.pixels > _rolagem.position.maxScrollExtent - 600) {
      _carregar();
    }
  }

  Future<void> _alternarFavorito(_SumulaAudio item) async {
    final eraFavorito = _ehFavorito(item);
    // Migra o id antigo sem tribunal: sai do conjunto e vale
    // so a chave tribunal-tipo-numero, na conta e no aparelho.
    final base = {..._favoritos}..remove(item.idFavoritoAntigo);
    var novo = await FavoritosAudioEstudos.alternar(
      'sumulas',
      item.idFavorito,
      base,
    );
    if (eraFavorito && novo.contains(item.idFavorito)) {
      // Favorito so existia no id antigo: o primeiro alternar
      // ligou a chave nova, o segundo desliga de verdade.
      novo = await FavoritosAudioEstudos.alternar(
        'sumulas',
        item.idFavorito,
        novo,
      );
    }
    if (mounted) {
      setState(() {
        _favoritos = novo;
        final anterior = _progressoEstrutura[item.chaveEstrutura];
        _progressoEstrutura = {
          ..._progressoEstrutura,
          item.chaveEstrutura: ProgressoEstruturaEstudos(
            percentual: anterior?.percentual ?? 0,
            concluida: anterior?.concluida ?? false,
            favorito: !eraFavorito,
            aberturas: anterior?.aberturas ?? 0,
          ),
        };
      });
    }
    unawaited(
      ServicoEstruturaProgressoEstudos.registrar(
        'sumulas',
        item.chaveEstrutura,
        favorito: !eraFavorito,
      ),
    );
  }

  void _mudarOrdenacao(OrdenacaoListaAudio valor) {
    if (valor == _ordenacao) return;
    setState(() => _ordenacao = valor);
    // Por peso e Todos mudam a ordem no servidor, recarrega.
    if (valor != OrdenacaoListaAudio.favoritos) {
      _carregar(primeira: true);
    }
  }

  Future<void> _carregar({bool primeira = false}) async {
    if (primeira) {
      setState(() {
        _carregando = true;
        _erro = false;
        _acabou = false;
        _itens.clear();
      });
    } else {
      setState(() => _carregandoMais = true);
    }
    try {
      if (supabaseAnonKeyVacatio.isEmpty) {
        throw StateError('sem supabase');
      }
      final categoria = widget.categoria;
      var q = Supabase.instance.client
          .from('sumulas')
          .select(
            'tribunal,tipo,numero,numero_proposta,enunciado,'
            'situacao,ramo,audio_url,audio_duracao_segundos,peso_cobranca',
          )
          .eq('tribunal', categoria.tribunal);
      q = categoria.tipos.length == 1
          ? q.eq('tipo', categoria.tipos.first)
          : q.inFilter('tipo', categoria.tipos);
      final termo = _busca.trim();
      if (termo.isNotEmpty) {
        final numero = int.tryParse(termo);
        if (numero != null) {
          q = q.or('numero.eq.$numero,numero_proposta.eq.$numero');
        } else {
          final seguro = termo.replaceAll(RegExp(r'[%(),*]'), ' ').trim();
          if (seguro.isNotEmpty) {
            q = q.or('enunciado.ilike.%$seguro%,ramo.ilike.%$seguro%');
          }
        }
      }
      final inicio = _itens.length;
      final ordenada = _ordenacao == OrdenacaoListaAudio.peso
          ? q.order('peso_cobranca', ascending: false)
          : q;
      final data = await ordenada
          .order('numero', ascending: true, nullsFirst: false)
          .order('numero_proposta', ascending: true, nullsFirst: false)
          .range(inicio, inicio + _pagina - 1)
          .timeout(const Duration(seconds: 15));
      final lote = (data as List)
          .cast<Map<String, dynamic>>()
          .map(_SumulaAudio.deMapa)
          .toList();
      if (!mounted) return;
      setState(() {
        _itens.addAll(lote);
        _acabou = lote.length < _pagina;
        _carregando = false;
        _carregandoMais = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _erro = _itens.isEmpty;
        _carregando = false;
        _carregandoMais = false;
      });
    }
  }

  void _aoBuscar(String valor) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 450), () {
      _busca = valor;
      _carregar(primeira: true);
    });
  }

  Future<void> _tocarDireto(_SumulaAudio item) async {
    unawaited(
      ServicoEstruturaProgressoEstudos.registrar(
        'sumulas',
        item.chaveEstrutura,
        abertura: true,
      ),
    );
    unawaited(
      PlayerGlobalVacatio.instancia.tocarFaixa(
        _faixaSumulaAudio(
          item,
          subtitulo: 'Audioaula · ${widget.categoria.titulo}',
          cor: widget.categoria.cor,
        ),
      ),
    );
    aquecerDetalheSumulaAudio(
      item,
      subtitulo: 'Audioaula · ${widget.categoria.titulo}',
      cor: widget.categoria.cor,
    );
    if (mounted) await abrirFolhaPlayerGlobal(context);
  }

  void _abrirDetalhe(_SumulaAudio item) {
    showModalBottomSheet<void>(
      context: context,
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
                item.rotulo,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              TagPesoCobranca(nivel: item.peso),
              if (item.ramo.isNotEmpty) ...[
                const SizedBox(height: 4),
                Text(
                  item.ramo,
                  style: TextStyle(
                    color: widget.categoria.cor,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w400,
                  ),
                ),
              ],
              const SizedBox(height: 12),
              Flexible(
                child: SingleChildScrollView(
                  child: Text(
                    item.enunciado,
                    style: const TextStyle(
                      color: Color(0xFFE4E4E7),
                      fontSize: 14.5,
                      height: 1.45,
                      fontWeight: FontWeight.w400,
                    ),
                  ),
                ),
              ),
              if (item.audioUrl.isNotEmpty ||
                  (item.tipo == 'vinculante' && item.numero == 14)) ...[
                const SizedBox(height: 18),
                FilledButton.icon(
                  key: const Key('sumulas-audio-ouvir'),
                  style: FilledButton.styleFrom(
                    backgroundColor: widget.categoria.cor,
                    minimumSize: const Size.fromHeight(52),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  icon: const Icon(
                    Icons.play_arrow_rounded,
                    color: Colors.white,
                  ),
                  label: const Text(
                    'Ouvir audioaula',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w400,
                    ),
                  ),
                  onPressed: () async {
                    // Player padrao de todo audio: folha subindo de
                    // baixo para cima, com a opcao Transcrição
                    // dentro para a pessoa ativar.
                    final ehSv14 =
                        item.tipo == 'vinculante' && item.numero == 14;
                    final contextoRaiz = Navigator.of(
                      context,
                      rootNavigator: true,
                    ).context;
                    Navigator.of(context).pop();
                    unawaited(
                      ServicoEstruturaProgressoEstudos.registrar(
                        'sumulas',
                        item.chaveEstrutura,
                        abertura: true,
                      ),
                    );
                    unawaited(
                      PlayerGlobalVacatio.instancia.tocarFaixa(
                        FaixaPlayerGlobal(
                          id: 'sumula-audio-${item.chaveEstrutura}',
                          titulo: item.rotulo,
                          subtitulo: 'Audioaula · ${widget.categoria.titulo}',
                          url: item.audioUrl.isNotEmpty
                              ? item.audioUrl
                              : audioUrlAudioaulaSv14,
                          cor: widget.categoria.cor,
                          icone: Icons.gavel_rounded,
                          transcricao: item.transcricao.isNotEmpty
                              ? item.transcricao
                              : (ehSv14 ? transcricaoSv14Estudos : const []),
                          tabelasTranscricao: item.tabelasTranscricao.isNotEmpty
                              ? item.tabelasTranscricao
                              : (ehSv14 ? tabelasSv14Estudos : const {}),
                          transcricaoTexto: item.roteiro.isNotEmpty
                              ? item.roteiro
                              : item.enunciado,
                          fonteTitulo: 'Súmula',
                          fonteTexto: item.enunciado,
                          fonteDescricao: [
                            if (item.ramo.trim().isNotEmpty) item.ramo.trim(),
                            if (item.situacao.trim().isNotEmpty)
                              item.situacao.trim(),
                          ].join(' · '),
                          estudo: item.estudo,
                        ),
                      ),
                    );
                    if (contextoRaiz.mounted) {
                      await abrirFolhaPlayerGlobal(contextoRaiz);
                    }
                  },
                ),
              ],
              if (item.audioUrl.isEmpty &&
                  !(item.tipo == 'vinculante' && item.numero == 14)) ...[
                const SizedBox(height: 18),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: widget.categoria.cor.withValues(alpha: .14),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.headphones_outlined,
                        color: widget.categoria.cor,
                        size: 20,
                      ),
                      const SizedBox(width: 10),
                      const Expanded(
                        child: Text(
                          'Audioaula desta súmula em produção. '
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
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final categoria = widget.categoria;
    final topo = MediaQuery.paddingOf(context).top;
    return Scaffold(
      backgroundColor: _fundo,
      body: Stack(
        children: [
          CustomScrollView(
            controller: _rolagem,
            slivers: [
              SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.fromLTRB(8, topo + 8, 16, 0),
                  child: Row(
                    children: [
                      BotaoVoltarEstudos(
                        onPressed: () => Navigator.of(context).maybePop(),
                      ),
                      Expanded(
                        child: TituloSecaoAudioEstudos(
                          titulo: '${categoria.titulo} em áudio',
                          subtitulo: categoria.descricao,
                          icone: categoria.icone,
                          cor: categoria.cor,
                        ),
                      ),
                      // Regra 659: tela toda com fechar bem visivel.
                      IconButton(
                        key: const Key('sumulas-audio-fechar'),
                        tooltip: 'Fechar',
                        constraints: const BoxConstraints(
                          minWidth: 48,
                          minHeight: 48,
                        ),
                        onPressed: () => Navigator.of(context).maybePop(),
                        icon: const Icon(Icons.close, color: Colors.white),
                      ),
                    ],
                  ),
                ),
              ),
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                  child: ProgressoListaAudioEstudos(
                    texto:
                        '$_concluidasCategoria de ${categoria.denominadorProgresso} concluídas nesta categoria',
                    fracao: categoria.denominadorProgresso == 0
                        ? 0
                        : _concluidasCategoria / categoria.denominadorProgresso,
                    percentual: categoria.denominadorProgresso == 0
                        ? 0
                        : (_concluidasCategoria *
                                  100 /
                                  categoria.denominadorProgresso)
                              .round(),
                    cor: categoria.cor,
                    chaveBarra: Key(
                      'sumulas-audio-lista-progresso-${categoria.id}',
                    ),
                  ),
                ),
              ),
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                  child: _CardMetasSumulasAudio(
                    categoria: categoria,
                    concluidas: _concluidasCategoria,
                  ),
                ),
              ),
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 0, 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Coleções',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 15,
                          fontWeight: FontWeight.w400,
                        ),
                      ),
                      const SizedBox(height: 8),
                      SizedBox(
                        height: 76,
                        child: ListView.separated(
                          scrollDirection: Axis.horizontal,
                          itemCount: _colecoes.length,
                          separatorBuilder: (_, _) => const SizedBox(width: 10),
                          itemBuilder: (context, i) {
                            final outra = _colecoes[i];
                            final atual = outra.id == categoria.id;
                            return Material(
                              color: atual
                                  ? outra.cor.withValues(alpha: .85)
                                  : corSuperficieLista,
                              borderRadius: BorderRadius.circular(14),
                              child: InkWell(
                                key: Key('sumulas-audio-colecao-${outra.id}'),
                                borderRadius: BorderRadius.circular(14),
                                onTap: atual
                                    ? null
                                    : () => Navigator.of(context)
                                          .pushReplacement(
                                            MaterialPageRoute<void>(
                                              builder: (_) =>
                                                  _TelaListaSumulasAudio(
                                                    categoria: outra,
                                                  ),
                                            ),
                                          ),
                                child: Container(
                                  width: 132,
                                  padding: const EdgeInsets.all(12),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Text(
                                        outra.titulo,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 14.5,
                                          fontWeight: FontWeight.w400,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        '${outra.quantidade} súmulas',
                                        style: TextStyle(
                                          color: Colors.white.withValues(
                                            alpha: .75,
                                          ),
                                          fontSize: 11.5,
                                        ),
                                      ),
                                    ],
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
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                  child: BuscaListaAudioEstudos(
                    controller: _buscaCtrl,
                    focusNode: _buscaFoco,
                    dica: 'Buscar número ou tema',
                    cor: categoria.cor,
                    onChanged: _aoBuscar,
                    chaveCampo: const Key('sumulas-audio-busca'),
                  ),
                ),
              ),
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                  child: FiltrosListaAudioEstudos(
                    selecionado: _ordenacao.name,
                    cor: categoria.cor,
                    // Por peso preservado no lugar de Concluidos do
                    // padrao: a ordenacao por peso ja existia e a
                    // concluida aparece no item, com check e barra.
                    rotulos: const [
                      ('todos', 'Todos'),
                      ('peso', 'Por peso'),
                      ('favoritos', 'Favoritos'),
                    ],
                    chavePrefixo: 'sumulas-audio-ordenar',
                    onSelecionar: (valor) => _mudarOrdenacao(
                      OrdenacaoListaAudio.values.byName(valor),
                    ),
                  ),
                ),
              ),
              _corpoSliver(),
            ],
          ),
          AcoesFlutuantesVoltarPesquisarEstudos(
            rolagem: _rolagem,
            cor: categoria.cor,
            placeholder: 'Buscar número ou tema',
            chavePrefixo: 'sumulas-audio-lista',
            distancia: 180,
            onPesquisar: () => subirEFocarBuscaEstudos(_rolagem, _buscaFoco),
          ),
          BotaoVoltarTopoEstudos(
            rolagem: _rolagem,
            cor: categoria.cor,
            chaveBotao: const Key('voltar-topo-sumulas-audio'),
          ),
        ],
      ),
    );
  }

  Widget _corpoSliver() {
    if (_carregando) {
      return const SliverPadding(
        padding: EdgeInsets.fromLTRB(16, 0, 16, 28),
        sliver: SliverToBoxAdapter(
          child: EsqueletoListaAudioEstudos(
            key: Key('sumulas-audio-esqueleto-lista'),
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
                'Não foi possível carregar as súmulas.',
                style: TextStyle(color: Colors.white),
              ),
              const SizedBox(height: 14),
              FilledButton(
                onPressed: () => _carregar(primeira: true),
                child: const Text('Tentar de novo'),
              ),
            ],
          ),
        ),
      );
    }
    final visiveis = _ordenacao == OrdenacaoListaAudio.favoritos
        ? _itens.where(_ehFavorito).toList()
        : _itens;
    if (visiveis.isEmpty) {
      return SliverFillRemaining(
        hasScrollBody: false,
        child: Center(
          child: Text(
            _ordenacao == OrdenacaoListaAudio.favoritos
                ? 'Nenhum favorito ainda. Toque no coração de uma súmula para ela aparecer aqui.'
                : 'Nenhuma súmula encontrada.',
            textAlign: TextAlign.center,
            style: const TextStyle(color: _muted),
          ),
        ),
      );
    }
    return SliverPadding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 28),
      sliver: SliverList.separated(
        itemCount: visiveis.length + (_carregandoMais ? 1 : 0),
        separatorBuilder: (_, _) => const SizedBox(height: 10),
        itemBuilder: (context, i) {
          if (i >= visiveis.length) {
            return const EsqueletoListaAudioEstudos(linhas: 2);
          }
          final item = visiveis[i];
          final progresso = _progressoEstrutura[item.chaveEstrutura];
          return ItemListaAudioEstudos(
            titulo: item.rotulo,
            subtitulo: [
              if ((item.audioDuracaoSegundos ?? 0) > 0)
                _duracaoSumula(item.audioDuracaoSegundos!),
              if (item.ramo.isNotEmpty) item.ramo,
              // Regra 659: tag Peso so dentro da categoria.
              rotuloCorPesoCobranca(item.peso).$1,
              if ((progresso?.percentual ?? 0) > 0)
                progresso!.concluida
                    ? 'Concluída'
                    : '${progresso.percentual}% ouvido',
              item.enunciado,
            ].join(' · '),
            cor: widget.categoria.cor,
            disponivel: item.temAudio,
            concluido: progresso?.concluida ?? false,
            progresso: (progresso?.percentual ?? 0) > 0
                ? progresso!.percentual / 100
                : null,
            favorito: _ehFavorito(item),
            onFavorito: () => _alternarFavorito(item),
            onTap: () => item.audioUrl.isEmpty
                ? _abrirDetalhe(item)
                : _tocarDireto(item),
            chaveItem: Key('sumulas-audio-item-${item.chaveEstrutura}'),
            chaveFavorito: Key('sumulas-audio-favorito-${item.chaveEstrutura}'),
            alturaMinima: 64,
          );
        },
      ),
    );
  }
}

String _duracaoSumula(double segundos) {
  final total = segundos.round();
  final minutos = total ~/ 60;
  final resto = total % 60;
  return minutos == 0
      ? '$resto s · Só escutar'
      : '$minutos min ${resto.toString().padLeft(2, '0')} s · Só escutar';
}

/// Metas em bolinhas igual Pilulas, regra 659: etapas
/// proporcionais ao tamanho da categoria, feitas cheias
/// na cor dela, atual destacada, sem numero inventado.
class _CardMetasSumulasAudio extends StatelessWidget {
  const _CardMetasSumulasAudio({
    required this.categoria,
    required this.concluidas,
  });
  final CategoriaSumulasAudio categoria;
  final int concluidas;

  @override
  Widget build(BuildContext context) {
    final total = categoria.denominadorProgresso;
    final etapas = total <= 0 ? 1 : (total < 17 ? total : 17);
    final porEtapa = total / etapas;
    final feitas = porEtapa <= 0
        ? 0
        : (concluidas / porEtapa).floor().clamp(0, etapas);
    final atual = feitas >= etapas ? etapas : feitas + 1;
    final percentual = total == 0 ? 0 : (concluidas * 100 / total).round();
    return Container(
      key: Key('sumulas-audio-metas-${categoria.id}'),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: .05),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Suas metas',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 15,
                    fontWeight: FontWeight.w400,
                  ),
                ),
              ),
              Text(
                '$percentual%',
                style: const TextStyle(color: Colors.white, fontSize: 13.5),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (var i = 0; i < etapas; i++)
                Container(
                  key: Key('sumulas-audio-etapa-meta-$i'),
                  width: 22,
                  height: 22,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: i < feitas
                        ? categoria.cor
                        : Colors.white.withValues(alpha: .08),
                    border: Border.all(
                      color: i == feitas
                          ? categoria.cor
                          : Colors.white.withValues(alpha: .18),
                      width: i == feitas ? 2 : 1,
                    ),
                  ),
                  child: i < feitas
                      ? const Icon(Icons.check, size: 13, color: Colors.white)
                      : null,
                ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            'Meta $atual de $etapas · $concluidas feitas',
            style: TextStyle(
              color: Colors.white.withValues(alpha: .75),
              fontSize: 13,
            ),
          ),
        ],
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
                  child: BuscaListaAudioEstudos(
                    controller: _buscaCtrl,
                    dica: 'Buscar em ${widget.titulo}',
                    cor: widget.cor,
                    onChanged: (valor) => setState(() => _termo = valor),
                    chaveCampo: Key('busca-tela-atalho-${widget.chave}'),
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
                              padding: const EdgeInsets.only(bottom: 8),
                              child: ItemListaAudioEstudos(
                                titulo: item.titulo,
                                subtitulo: item.subtitulo,
                                cor: item.cor ?? widget.cor,
                                disponivel: item.onTap != null,
                                icone: item.icone,
                                trailing: item.onTap == null
                                    ? const SizedBox.shrink()
                                    : const Icon(
                                        Icons.chevron_right,
                                        color: _muted,
                                      ),
                                onTap: item.onTap == null
                                    ? null
                                    : () {
                                        Navigator.of(contexto).pop();
                                        item.onTap!();
                                      },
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
