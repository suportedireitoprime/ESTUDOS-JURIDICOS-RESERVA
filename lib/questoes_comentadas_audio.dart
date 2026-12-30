// Questoes Comentadas em audio, funcao nova do Aprenda em
// audio, ordem de Mason em 2026-12-23: card proprio com
// animacao, categorias por materia na ordem de importancia e
// lista das questoes comentadas do banco, paginando de 50 em
// 50. O comentario escrito ja vem da tabela questoes
// (gabarito_comentado ou comentario_ia). Os audios entram pelo
// banco e R2 conforme forem produzidos, na voz masculina
// Droll Barge. Ate o audio de uma questao existir, a linha
// mostra o enunciado, o gabarito e o comentario, com o estado
// honesto em producao, sem fingir play que nao toca.
import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'auth_config.dart';
import 'design_vacatio.dart'
    show
        BuscaListaAudioEstudos,
        EsqueletoListaAudioEstudos,
        FiltrosListaAudioEstudos,
        ItemFolhaAtalhoAprendaAudio,
        ItemListaAudioEstudos,
        PainelAprendaAudioEstudos,
        PesoNormalSemNegritoForcadoEstudos,
        TituloSecaoAudioEstudos,
        acoesPadraoAudioEstudos;
import 'peso_cobranca.dart';
import 'player_global.dart';
import 'questao_piloto_penal_audio.dart';
import 'rolagem_fluida.dart'
    show
        AcoesFlutuantesVoltarPesquisarEstudos,
        BotaoVoltarTopoEstudos,
        subirEFocarBuscaEstudos;
import 'tema_estudos.dart' show BotaoVoltarEstudos, corSuperficieLista;

const _fundo = Color(0xFF181819);
const _muted = Color(0xFF9E9E9E);
const _pagina = 50;
const _cor = Color(0xFF65A30D);

/// Categoria de questoes comentadas, materia na ordem de
/// importancia para prova. O filtro casa por trecho da
/// disciplina gravada no banco, sem depender da grafia exata.
class CategoriaQuestoesComentadas {
  const CategoriaQuestoesComentadas({
    required this.id,
    required this.titulo,
    required this.descricao,
    required this.trechoDisciplina,
    required this.peso,
    required this.cor,
    required this.icone,
  });
  final String id;
  final String titulo;
  final String descricao;
  final String? trechoDisciplina;

  /// Peso de cobranca da materia, 1 baixo, 2 medio, 3 alto.
  final int peso;
  final Color cor;
  final IconData icone;
}

/// Ordem de importancia pedida por Mason, igual as Sumulas:
/// o mais cobrado primeiro. Todas abre a lista geral.
const categoriasQuestoesComentadasEstudos = <CategoriaQuestoesComentadas>[
  CategoriaQuestoesComentadas(
    id: 'todas',
    peso: 2,
    titulo: 'Todas as matérias',
    descricao: 'Questões comentadas de todas as áreas',
    trechoDisciplina: null,
    cor: _cor,
    icone: Icons.fact_check_outlined,
  ),
  CategoriaQuestoesComentadas(
    id: 'constitucional',
    peso: 3,
    titulo: 'Direito Constitucional',
    descricao: 'Constituição, direitos e garantias fundamentais',
    trechoDisciplina: 'Constitucional',
    cor: Color(0xFFE61942),
    icone: Icons.account_balance_outlined,
  ),
  CategoriaQuestoesComentadas(
    id: 'penal',
    peso: 3,
    titulo: 'Direito Penal',
    descricao: 'Crimes, penas e parte geral',
    trechoDisciplina: 'Direito Penal',
    cor: Color(0xFF7C3AED),
    icone: Icons.gavel_outlined,
  ),
  CategoriaQuestoesComentadas(
    id: 'processo-penal',
    peso: 3,
    titulo: 'Processo Penal',
    descricao: 'Inquérito, ação penal e procedimentos',
    trechoDisciplina: 'Processo Penal',
    cor: Color(0xFF9333EA),
    icone: Icons.search_outlined,
  ),
  CategoriaQuestoesComentadas(
    id: 'civil',
    peso: 2,
    titulo: 'Direito Civil',
    descricao: 'Pessoas, bens, obrigações e contratos',
    trechoDisciplina: 'Direito Civil',
    cor: Color(0xFF2563EB),
    icone: Icons.handshake_outlined,
  ),
  CategoriaQuestoesComentadas(
    id: 'processo-civil',
    peso: 3,
    titulo: 'Processo Civil',
    descricao: 'CPC, petição inicial, recursos e execução',
    trechoDisciplina: 'Processo Civil',
    cor: Color(0xFF0284C7),
    icone: Icons.description_outlined,
  ),
  CategoriaQuestoesComentadas(
    id: 'administrativo',
    peso: 2,
    titulo: 'Direito Administrativo',
    descricao: 'Administração pública, atos e licitações',
    trechoDisciplina: 'Administrativo',
    cor: Color(0xFFF97316),
    icone: Icons.apartment_outlined,
  ),
  CategoriaQuestoesComentadas(
    id: 'trabalho',
    peso: 2,
    titulo: 'Direito do Trabalho',
    descricao: 'CLT, contrato de trabalho e processo trabalhista',
    trechoDisciplina: 'Trabalho',
    cor: Color(0xFFEA580C),
    icone: Icons.work_outline,
  ),
  CategoriaQuestoesComentadas(
    id: 'tributario',
    peso: 2,
    titulo: 'Direito Tributário',
    descricao: 'Tributos, CTN e sistema tributário',
    trechoDisciplina: 'Tributário',
    cor: Color(0xFF0F766E),
    icone: Icons.receipt_long_outlined,
  ),
  CategoriaQuestoesComentadas(
    id: 'empresarial',
    peso: 1,
    titulo: 'Direito Empresarial',
    descricao: 'Empresas, sociedades e títulos de crédito',
    trechoDisciplina: 'Empresarial',
    cor: Color(0xFFB45309),
    icone: Icons.storefront_outlined,
  ),
];

String _txt(Object? v) => v?.toString().trim() ?? '';
int? _intOuNulo(Object? v) => v is num ? v.toInt() : int.tryParse(_txt(v));

class _QuestaoComentada {
  const _QuestaoComentada({
    required this.id,
    required this.enunciado,
    required this.alternativas,
    required this.gabarito,
    required this.comentario,
    required this.disciplina,
    required this.assunto,
    required this.banca,
    required this.ano,
    this.audioUrl = '',
    this.audioDuracaoSegundos,
  });
  final String id;
  final String enunciado;
  final Map<String, String> alternativas;
  final String gabarito;
  final String comentario;
  final String disciplina;
  final String assunto;
  final String banca;
  final int? ano;

  /// Audio comentado gravado no banco, quando a coluna
  /// existir. Falta no banco hoje: questoes.audio_url, e
  /// audio_duracao_segundos se quiser duracao na linha. Sem a
  /// coluna, a consulta cai para as colunas atuais e so o
  /// piloto penal tem audio, sem inventar play.
  final String audioUrl;
  final double? audioDuracaoSegundos;

  bool get temAudioBanco => audioUrl.trim().isNotEmpty;

  factory _QuestaoComentada.deMapa(Map<String, dynamic> r) {
    final alternativas = <String, String>{};
    for (final letra in const ['a', 'b', 'c', 'd', 'e']) {
      final texto = _txt(r['alt_$letra']);
      if (texto.isNotEmpty) alternativas[letra] = texto;
    }
    final gabaritoBruto = _txt(r['gabarito_oficial']).toLowerCase();
    final letra = RegExp(r'[a-e]').firstMatch(gabaritoBruto)?.group(0) ?? '';
    final comentario = _txt(r['gabarito_comentado']).isNotEmpty
        ? _txt(r['gabarito_comentado'])
        : _txt(r['comentario_ia']);
    return _QuestaoComentada(
      id: _txt(r['id']),
      enunciado: _txt(r['enunciado']),
      alternativas: alternativas,
      gabarito: letra,
      comentario: comentario,
      disciplina: _txt(r['disciplina']),
      assunto: _txt(r['assunto']).isNotEmpty
          ? _txt(r['assunto'])
          : _txt(r['tema_central']),
      banca: _txt(r['banca']),
      ano: _intOuNulo(r['ano']),
      audioUrl: _txt(
        r['audio_url'] ?? r['audio_comentado_url'] ?? r['comentario_audio_url'],
      ),
      audioDuracaoSegundos: (r['audio_duracao_segundos'] as num?)?.toDouble(),
    );
  }

  bool get valida => enunciado.isNotEmpty && gabarito.isNotEmpty;

  bool get detalheCompleto => alternativas.length >= 2;

  /// Peso pela disciplina, para a lista Todas ordenar por peso.
  int get peso {
    final d = disciplina.toLowerCase();
    if (d.contains('constitucional') ||
        d.contains('penal') ||
        d.contains('processo civil')) {
      return 3;
    }
    if (d.contains('empresarial')) return 1;
    return 2;
  }
}

/// Piloto penal, unico audio reconhecido hoje, reserva
/// enquanto o banco nao tem coluna de audio na questao. O
/// reconhecimento por texto fica so para este piloto nomeado,
/// audio novo entra pelo campo do banco, nunca por texto.
bool _ehPilotoPenalQuestao(_QuestaoComentada item) =>
    item.enunciado.contains('cerca elétrica') &&
    item.enunciado.contains('Jaime');

/// Tem audio tocavel: campo do banco quando existir, piloto
/// penal como reserva. As demais mostram EM BREVE no item
/// padrao, sem play falso.
bool _temAudioQuestao(_QuestaoComentada item) =>
    item.temAudioBanco || _ehPilotoPenalQuestao(item);

/// Colunas da consulta, com audio quando o banco tiver a
/// coluna. Consulta com coluna ausente erra inteira no
/// PostgREST, entao quem busca tenta com audio e cai para a
/// lista atual sem derrubar a tela.
/// Lista leve: alternativas e comentario de 50 questoes nao
/// descem para listar. O detalhe de uma questao so desce ao
/// abrir, em _buscarDetalheQuestaoComentada.
const _colunasQuestaoComentada =
    'id,disciplina,assunto,tema_central,ano,banca,enunciado,'
    'gabarito_oficial';
const _colunasDetalheQuestaoComentada =
    'id,disciplina,assunto,tema_central,ano,banca,enunciado,'
    'alt_a,alt_b,alt_c,alt_d,alt_e,gabarito_oficial,'
    'gabarito_comentado,comentario_ia';
const _colunasQuestaoComentadaComAudio =
    '$_colunasQuestaoComentada,audio_url,audio_duracao_segundos';

final _detalheQuestaoComentadaCache = <String, _QuestaoComentada>{};

/// Alternativas e comentario de uma questao so, ao abrir.
/// Cache de memoria com teto, reabrir nao volta a rede.
Future<_QuestaoComentada?> _buscarDetalheQuestaoComentada(
  _QuestaoComentada item,
) async {
  if (item.detalheCompleto) return item;
  final pronto = _detalheQuestaoComentadaCache.remove(item.id);
  if (pronto != null) {
    _detalheQuestaoComentadaCache[item.id] = pronto;
    return pronto;
  }
  try {
    Future<Object?> consulta(String colunas) => Supabase.instance.client
        .from('questoes')
        .select(colunas)
        .eq('id', item.id)
        .limit(1)
        .timeout(const Duration(seconds: 12));
    Object? linhas;
    try {
      linhas = await consulta(
        '$_colunasDetalheQuestaoComentada,audio_url,audio_duracao_segundos',
      );
    } catch (_) {
      linhas = await consulta(_colunasDetalheQuestaoComentada);
    }
    if (linhas is! List || linhas.isEmpty) return null;
    final completo = _QuestaoComentada.deMapa(
      Map<String, dynamic>.from(linhas.first as Map),
    );
    _detalheQuestaoComentadaCache[item.id] = completo;
    while (_detalheQuestaoComentadaCache.length > 24) {
      _detalheQuestaoComentadaCache.remove(
        _detalheQuestaoComentadaCache.keys.first,
      );
    }
    return completo;
  } catch (_) {
    return null;
  }
}

Future<T> _comColunaAudioSeExistir<T>(
  Future<T> Function(String colunas) consulta,
) async {
  try {
    return await consulta(_colunasQuestaoComentadaComAudio);
  } catch (_) {
    return consulta(_colunasQuestaoComentada);
  }
}

/// Subtitulo do item padrao: banca, ano, gabarito e peso na
/// primeira linha, enunciado na segunda, nada apagado.
String _subtituloQuestaoComentada(_QuestaoComentada item) => [
  [
    if (item.banca.isNotEmpty) item.banca,
    if (item.ano != null) '${item.ano}',
    'gabarito ${item.gabarito.toUpperCase()}',
    rotuloCorPesoCobranca(item.peso).$1,
  ].join(' · '),
  item.enunciado,
].join('\n');

String _tituloBuscaQuestaoComentada(_QuestaoComentada item) {
  final titulo = [
    if (item.disciplina.isNotEmpty) item.disciplina,
    if (item.assunto.isNotEmpty) item.assunto,
  ].join(' · ');
  return titulo.isEmpty ? 'Questão comentada' : titulo;
}

/// Tela inicial da funcao: materias por importancia, sem
/// alternancia, igual a primeira tela das Sumulas em audio.
class TelaQuestoesComentadasAudioEstudos extends StatefulWidget {
  const TelaQuestoesComentadasAudioEstudos({super.key});
  @override
  State<TelaQuestoesComentadasAudioEstudos> createState() =>
      _TelaQuestoesComentadasAudioEstudosState();
}

class _TelaQuestoesComentadasAudioEstudosState
    extends State<TelaQuestoesComentadasAudioEstudos> {
  final _buscaCtrl = TextEditingController();
  final _buscaFoco = FocusNode();
  final _rolagem = ScrollController();
  String _busca = '';
  Timer? _debounceBuscaCache;
  List<_QuestaoComentada>? _resultadosBuscaCache;
  List<_QuestaoComentada> get _resultadosBusca =>
      _resultadosBuscaCache ??= const [];
  set _resultadosBusca(List<_QuestaoComentada> v) => _resultadosBuscaCache = v;
  bool? _buscandoCache;
  bool get _buscando => _buscandoCache ?? false;
  set _buscando(bool v) => _buscandoCache = v;
  Set<String>? _favoritosCache;
  Set<String> get _favoritos => _favoritosCache ??= {};
  set _favoritos(Set<String> v) => _favoritosCache = v;

  @override
  void initState() {
    super.initState();
    FavoritosAudioEstudos.carregar('questoes-comentadas').then((f) {
      if (mounted) setState(() => _favoritos = f);
    });
  }

  /// Mesmo favorito da lista aberta, chave questoes-comentadas
  /// e id da questao no aparelho.
  Future<void> _alternarFavoritoBusca(_QuestaoComentada item) async {
    // Regra 660, otimista: muda no toque, salvar vem depois.
    final antes = _favoritos;
    final otimista = {...antes};
    if (!otimista.remove(item.id)) otimista.add(item.id);
    setState(() => _favoritos = otimista);
    try {
      final novo = await FavoritosAudioEstudos.alternar(
        'questoes-comentadas',
        item.id,
        antes,
      );
      if (mounted) setState(() => _favoritos = novo);
    } catch (_) {
      if (mounted) setState(() => _favoritos = antes);
    }
  }

  @override
  void dispose() {
    _debounceBuscaCache?.cancel();
    _buscaCtrl.dispose();
    _buscaFoco.dispose();
    _rolagem.dispose();
    super.dispose();
  }

  /// Busca propria das Questoes Comentadas, regra 465:
  /// enunciado, assunto, disciplina ou banca so desta funcao.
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
        final limpo = valor.trim().replaceAll(RegExp(r'[%(),*]'), ' ').trim();
        final linhas = await _comColunaAudioSeExistir(
          (colunas) => Supabase.instance.client
              .from('questoes')
              .select(colunas)
              .or('gabarito_comentado.not.is.null,comentario_ia.not.is.null')
              .or(
                'enunciado.ilike.%$limpo%,assunto.ilike.%$limpo%,'
                'tema_central.ilike.%$limpo%,disciplina.ilike.%$limpo%,'
                'banca.ilike.%$limpo%',
              )
              .limit(30)
              .timeout(const Duration(seconds: 12)),
        );
        if (!mounted || _busca != valor) return;
        setState(() {
          _resultadosBusca = [
            for (final linha in linhas as List)
              _QuestaoComentada.deMapa(Map<String, dynamic>.from(linha as Map)),
          ].where((item) => item.valida).toList();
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

  @override
  Widget build(BuildContext context) {
    final termo = _busca.trim().toLowerCase();
    final itens = categoriasQuestoesComentadasEstudos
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
                chave: 'questoes-comentadas-audio',
                tituloPrimeiraLinha: 'Questões',
                tituloSegundaLinha: 'Comentadas',
                descricao: 'Ouça a questão, o gabarito e o comentário de cada alternativa.',
                imagem: 'assets/images/questoes-comentadas-painel.webp',
                cor: const Color(0xFF65A30D),
                corClara: const Color(0xFF84CC16),
                buscaPlaceholder: 'Buscar questão, assunto ou banca',
                buscaSubtitulo: 'Busca só das Questões Comentadas',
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
                          key: Key('questoes-busca-esqueleto'),
                        ),
                        const SizedBox(height: 10),
                      ],
                      if (_resultadosBusca.isNotEmpty) ...[
                        const TituloSecaoAudioEstudos(
                          titulo: 'Questões encontradas',
                          subtitulo: 'Toque para abrir a questão comentada',
                          icone: Icons.fact_check_outlined,
                          cor: _cor,
                        ),
                        const SizedBox(height: 12),
                        for (final item in _resultadosBusca) ...[
                          ItemListaAudioEstudos(
                            titulo: _tituloBuscaQuestaoComentada(item),
                            subtitulo: _subtituloQuestaoComentada(item),
                            cor: _cor,
                            disponivel: _temAudioQuestao(item),
                            favorito: _favoritos.contains(item.id),
                            onFavorito: () => _alternarFavoritoBusca(item),
                            onTap: () => Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => _TelaListaQuestoesComentadas(
                                  categoria:
                                      categoriasQuestoesComentadasEstudos.first,
                                  buscaInicial: item.assunto.isNotEmpty
                                      ? item.assunto
                                      : _busca,
                                  abrirPrimeira: true,
                                ),
                              ),
                            ),
                            chaveItem: Key('questoes-busca-${item.id}'),
                            chaveFavorito: Key(
                              'questoes-busca-favorito-${item.id}',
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
                            'Nenhuma questão comentada com esse nome.',
                            textAlign: TextAlign.center,
                            style: TextStyle(color: _muted, fontSize: 13.5),
                          ),
                        ),
                    ],
                    if (itens.isNotEmpty) ...[
                      const TituloSecaoAudioEstudos(
                        titulo: 'Matérias',
                        subtitulo: 'Na ordem de importância para a prova',
                        icone: Icons.menu_book_outlined,
                        cor: _cor,
                      ),
                      const SizedBox(height: 12),
                      for (final item in itens) ...[
                        _LinhaCategoria(categoria: item),
                        const SizedBox(height: 10),
                      ],
                    ],
                  ],
                ),
              ),
            ],
          ),
          AcoesFlutuantesVoltarPesquisarEstudos(
            rolagem: _rolagem,
            cor: const Color(0xFF22C55E),
            placeholder: 'Buscar questão, assunto ou banca',
            chavePrefixo: 'questoes-comentadas-audio',
            onPesquisar: () => subirEFocarBuscaEstudos(_rolagem, _buscaFoco),
          ),
        ],
      ),
    );
  }

  Future<void> _abrirAtalho(String chave) async {
    const corAtalho = Color(0xFF65A30D);
    switch (chave) {
      case 'desempenho':
        await _abrirTelaAtalhoAprendaAudio(
          context,
          chave: 'questoes-comentadas-desempenho',
          titulo: 'Desempenho',
          descricao: 'Números reais desta função.',
          icone: Icons.bar_chart_outlined,
          cor: corAtalho,
          itens: [
            ItemFolhaAtalhoAprendaAudio(
              titulo: '${categoriasQuestoesComentadasEstudos.length} matérias',
              subtitulo: 'Questão, gabarito e comentário de cada alternativa.',
              icone: Icons.headphones_outlined,
            ),
            for (final categoria in categoriasQuestoesComentadasEstudos)
              ItemFolhaAtalhoAprendaAudio(
                titulo: categoria.titulo,
                subtitulo: categoria.descricao,
                icone: categoria.icone,
                cor: categoria.cor,
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) =>
                        _TelaListaQuestoesComentadas(categoria: categoria),
                  ),
                ),
              ),
          ],
        );
      case 'favoritos':
        await _abrirTelaAtalhoAprendaAudio(
          context,
          chave: 'questoes-comentadas-favoritos',
          titulo: 'Favoritos',
          descricao: 'O que você marcou para voltar depois.',
          icone: Icons.favorite_border,
          cor: corAtalho,
          textoVazio:
              'Nenhum favorito ainda. Favorite um item e ele aparece aqui.',
        );
      case 'recentes':
        await _abrirTelaAtalhoAprendaAudio(
          context,
          chave: 'questoes-comentadas-recentes',
          titulo: 'Recentes',
          descricao: 'O que você abriu por último aqui.',
          icone: Icons.history,
          cor: corAtalho,
          textoVazio: 'Nada recente ainda. Comece por Em Alta.',
        );
      case 'alta':
        await _abrirTelaAtalhoAprendaAudio(
          context,
          chave: 'questoes-comentadas-em-alta',
          titulo: 'Em Alta',
          descricao: 'Comece pelo mais importante.',
          icone: Icons.local_fire_department_outlined,
          cor: corAtalho,
          itens: [
            for (final categoria in categoriasQuestoesComentadasEstudos)
              ItemFolhaAtalhoAprendaAudio(
                titulo: categoria.titulo,
                subtitulo: categoria.descricao,
                icone: categoria.icone,
                cor: categoria.cor,
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) =>
                        _TelaListaQuestoesComentadas(categoria: categoria),
                  ),
                ),
              ),
          ],
        );
    }
  }
}

class _LinhaCategoria extends StatelessWidget {
  const _LinhaCategoria({required this.categoria});
  final CategoriaQuestoesComentadas categoria;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: corSuperficieLista,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        key: Key('questoes-comentadas-categoria-${categoria.id}'),
        borderRadius: BorderRadius.circular(16),
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => _TelaListaQuestoesComentadas(categoria: categoria),
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              // Regra 387: icone da lista sem fundo atras, so a cor.
              SizedBox(
                width: 48,
                height: 48,
                child: Icon(categoria.icone, color: categoria.cor, size: 26),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      categoria.titulo,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 16.5,
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      categoria.descricao,
                      style: const TextStyle(
                        color: _muted,
                        fontSize: 12.5,
                        height: 1.3,
                      ),
                    ),
                    const SizedBox(height: 5),
                    TagPesoCobranca(nivel: categoria.peso),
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

/// Lista das questoes comentadas de uma materia, paginando de
/// 50 em 50 no servidor, busca por tema, assunto ou banca.
/// So entra questao com comentario escrito no banco.
class _TelaListaQuestoesComentadas extends StatefulWidget {
  const _TelaListaQuestoesComentadas({
    required this.categoria,
    this.buscaInicial = '',
    this.abrirPrimeira = false,
  });
  final CategoriaQuestoesComentadas categoria;
  final String buscaInicial;
  final bool abrirPrimeira;

  @override
  State<_TelaListaQuestoesComentadas> createState() =>
      _TelaListaQuestoesComentadasState();
}

class _TelaListaQuestoesComentadasState
    extends State<_TelaListaQuestoesComentadas> {
  final _rolagem = ScrollController();
  final _buscaCtrl = TextEditingController();
  final _buscaFoco = FocusNode();
  final _itens = <_QuestaoComentada>[];
  var _busca = '';
  var _carregando = true;
  var _carregandoMais = false;
  var _erro = false;
  var _acabou = false;
  var _ordenacao = OrdenacaoListaAudio.todos;
  var _favoritos = <String>{};
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    _rolagem.addListener(_aoRolar);
    FavoritosAudioEstudos.carregar('questoes-comentadas').then((f) {
      if (mounted) setState(() => _favoritos = f);
    });
    if (widget.buscaInicial.isNotEmpty) {
      _busca = widget.buscaInicial;
      _buscaCtrl.text = widget.buscaInicial;
    }
    _carregar(primeira: true);
  }

  Future<void> _alternarFavorito(_QuestaoComentada item) async {
    // Regra 660, otimista: muda no toque, salvar vem depois.
    final antes = _favoritos;
    final otimista = {...antes};
    if (!otimista.remove(item.id)) otimista.add(item.id);
    setState(() => _favoritos = otimista);
    try {
      final novo = await FavoritosAudioEstudos.alternar(
        'questoes-comentadas',
        item.id,
        antes,
      );
      if (mounted) setState(() => _favoritos = novo);
    } catch (_) {
      if (mounted) setState(() => _favoritos = antes);
    }
  }

  @override
  void dispose() {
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
      final trecho = categoria.trechoDisciplina;
      final termo = _busca.trim();
      final inicio = _itens.length;
      final data = await _comColunaAudioSeExistir((colunas) {
        var q = Supabase.instance.client.from('questoes').select(colunas);
        // So questao comentada de verdade: comentario escrito
        // no banco, em qualquer uma das duas colunas.
        q = q.or('gabarito_comentado.not.is.null,comentario_ia.not.is.null');
        if (trecho != null) {
          q = q.ilike('disciplina', '%$trecho%');
        }
        if (termo.isNotEmpty) {
          final seguro = termo.replaceAll(RegExp(r'[%(),*]'), ' ').trim();
          if (seguro.isNotEmpty) {
            q = q.or(
              'enunciado.ilike.%$seguro%,assunto.ilike.%$seguro%,'
              'tema_central.ilike.%$seguro%,banca.ilike.%$seguro%',
            );
          }
        }
        return q
            .order('id')
            .range(inicio, inicio + _pagina - 1)
            .timeout(const Duration(seconds: 15));
      });
      final lote = (data as List)
          .cast<Map<String, dynamic>>()
          .map(_QuestaoComentada.deMapa)
          .where((item) => item.valida)
          .toList();
      if (!mounted) return;
      setState(() {
        _itens.addAll(lote);
        _acabou = lote.length < _pagina;
        _carregando = false;
        _carregandoMais = false;
      });
      if (primeira && widget.abrirPrimeira && _itens.isNotEmpty) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _abrirDetalhe(_itens.first);
        });
      }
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

  void _abrirDetalhe(_QuestaoComentada itemInicial) {
    // Folha abre no toque com o enunciado leve e esqueleto das
    // alternativas, detalhe de uma linha entra quando chega.
    final itemNotifier = ValueNotifier<_QuestaoComentada>(itemInicial);
    unawaited(
      _buscarDetalheQuestaoComentada(itemInicial).then((completo) {
        if (completo != null) itemNotifier.value = completo;
      }),
    );
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF24262B),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) => ValueListenableBuilder<_QuestaoComentada>(
        valueListenable: itemNotifier,
        builder: (context, item, _) => SafeArea(
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(context).height * .88,
          ),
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
                  [
                    if (item.disciplina.isNotEmpty) item.disciplina,
                    if (item.banca.isNotEmpty) item.banca,
                    if (item.ano != null) '${item.ano}',
                  ].join(' · '),
                  style: TextStyle(
                    color: widget.categoria.cor,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w400,
                  ),
                ),
                const SizedBox(height: 12),
                Flexible(
                  child: SingleChildScrollView(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        PesoNormalSemNegritoForcadoEstudos(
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
                        const SizedBox(height: 16),
                        if (!item.detalheCompleto)
                          const EsqueletoListaAudioEstudos(
                            key: Key('questao-detalhe-esqueleto'),
                          ),
                        for (final entrada in item.alternativas.entries) ...[
                          _LinhaAlternativa(
                            letra: entrada.key,
                            texto: entrada.value,
                            correta: entrada.key == item.gabarito,
                            cor: widget.categoria.cor,
                          ),
                          const SizedBox(height: 8),
                        ],
                        const SizedBox(height: 8),
                        Text(
                          'Gabarito: ${item.gabarito.toUpperCase()}',
                          style: TextStyle(
                            color: widget.categoria.cor,
                            fontSize: 14,
                            fontWeight: FontWeight.w400,
                          ),
                        ),
                        if (item.comentario.isNotEmpty) ...[
                          const SizedBox(height: 10),
                          const Text(
                            'Comentário',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 14,
                              fontWeight: FontWeight.w400,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            item.comentario,
                            style: const TextStyle(
                              color: Color(0xFFE4E4E7),
                              fontSize: 14,
                              height: 1.45,
                              fontWeight: FontWeight.w400,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                if (_temAudioQuestao(item)) ...[
                  FilledButton.icon(
                    key: const Key('questoes-comentadas-piloto-penal'),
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
                      'Ouvir questão comentada',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                    onPressed: () async {
                      final contextoRaiz = Navigator.of(
                        context,
                        rootNavigator: true,
                      ).context;
                      Navigator.of(context).pop();
                      final piloto = !item.temAudioBanco;
                      unawaited(
                        PlayerGlobalVacatio.instancia.tocarFaixa(
                          FaixaPlayerGlobal(
                            id: piloto
                                ? 'questao-comentada-oab13-q61-penal'
                                : 'questao-comentada-${item.id}',
                            titulo: piloto
                                ? 'OAB 13 · Questão 61'
                                : item.assunto.isNotEmpty
                                ? item.assunto
                                : item.disciplina,
                            subtitulo: piloto
                                ? 'Direito Penal · Droll Barge'
                                : item.disciplina,
                            url: piloto
                                ? audioUrlQuestaoPilotoPenal
                                : item.audioUrl,
                            cor: widget.categoria.cor,
                            icone: Icons.gavel_rounded,
                            transcricao: piloto
                                ? transcricaoQuestaoPilotoPenal
                                : const [],
                            questaoVisual: piloto
                                ? questaoVisualPilotoPenal
                                : null,
                            transcricaoTexto: item.comentario,
                          ),
                        ),
                      );
                      if (contextoRaiz.mounted) {
                        await abrirFolhaPlayerGlobal(contextoRaiz);
                      }
                    },
                  ),
                  const SizedBox(height: 12),
                ],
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
                      Expanded(
                        child: Text(
                          _ehPilotoPenalQuestao(item) && !item.temAudioBanco
                              ? 'Piloto com questão visível, destaque sincronizado e certa por último. Ative a Transcrição no player.'
                              : _temAudioQuestao(item)
                              ? 'Áudio comentado pronto. Ative a Transcrição no player para acompanhar o comentário.'
                              : 'Áudio comentado desta questão em produção. '
                                    'Ele aparece aqui assim que o áudio ficar pronto.',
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
        ),
      ),
    ).whenComplete(itemNotifier.dispose);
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
                          titulo: categoria.titulo,
                          subtitulo: categoria.descricao,
                          icone: categoria.icone,
                          cor: categoria.cor,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                  child: BuscaListaAudioEstudos(
                    controller: _buscaCtrl,
                    focusNode: _buscaFoco,
                    dica: 'Buscar tema, assunto ou banca',
                    cor: categoria.cor,
                    onChanged: _aoBuscar,
                    chaveCampo: const Key('questoes-comentadas-busca'),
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
                    // padrao: a ordenacao por peso ja existia e nao
                    // ha concluida registrada nesta funcao.
                    rotulos: const [
                      ('todos', 'Todos'),
                      ('peso', 'Por peso'),
                      ('favoritos', 'Favoritos'),
                    ],
                    chavePrefixo: 'questoes-comentadas-audio-ordenar',
                    onSelecionar: (valor) => setState(
                      () =>
                          _ordenacao = OrdenacaoListaAudio.values.byName(valor),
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
            placeholder: 'Buscar tema, assunto ou banca',
            chavePrefixo: 'questoes-comentadas-audio-lista',
            distancia: 180,
            onPesquisar: () => subirEFocarBuscaEstudos(_rolagem, _buscaFoco),
          ),
          BotaoVoltarTopoEstudos(
            rolagem: _rolagem,
            cor: categoria.cor,
            chaveBotao: const Key('voltar-topo-questoes-comentadas-audio'),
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
            key: Key('questoes-comentadas-esqueleto-lista'),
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
                'Não foi possível carregar as questões.',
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
    final visiveis = switch (_ordenacao) {
      OrdenacaoListaAudio.favoritos =>
        _itens.where((e) => _favoritos.contains(e.id)).toList(),
      OrdenacaoListaAudio.peso => [
        ..._itens,
      ]..sort((a, b) => b.peso.compareTo(a.peso)),
      OrdenacaoListaAudio.todos => _itens,
    };
    if (visiveis.isEmpty) {
      return SliverFillRemaining(
        hasScrollBody: false,
        child: Center(
          child: Text(
            _ordenacao == OrdenacaoListaAudio.favoritos
                ? 'Nenhum favorito ainda. Toque no coração de uma questão para ela aparecer aqui.'
                : 'Nenhuma questão comentada encontrada.',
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
        separatorBuilder: (_, __) => const SizedBox(height: 10),
        itemBuilder: (context, i) {
          if (i >= visiveis.length) {
            return const EsqueletoListaAudioEstudos(linhas: 2);
          }
          final item = visiveis[i];
          return ItemListaAudioEstudos(
            titulo: item.assunto.isNotEmpty ? item.assunto : item.disciplina,
            subtitulo: _subtituloQuestaoComentada(item),
            cor: widget.categoria.cor,
            disponivel: _temAudioQuestao(item),
            favorito: _favoritos.contains(item.id),
            onFavorito: () => _alternarFavorito(item),
            onTap: () => _abrirDetalhe(item),
            chaveItem: Key('questoes-comentadas-item-${item.id}'),
            chaveFavorito: Key('questoes-comentadas-favorito-${item.id}'),
          );
        },
      ),
    );
  }
}

class _LinhaAlternativa extends StatelessWidget {
  const _LinhaAlternativa({
    required this.letra,
    required this.texto,
    required this.correta,
    required this.cor,
  });
  final String letra;
  final String texto;
  final bool correta;
  final Color cor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: correta ? cor.withValues(alpha: .16) : corSuperficieLista,
        borderRadius: BorderRadius.circular(12),
        border: correta ? Border.all(color: cor.withValues(alpha: .55)) : null,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 26,
            height: 26,
            decoration: BoxDecoration(
              color: correta ? cor : Colors.white12,
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: Text(
              letra.toUpperCase(),
              style: const TextStyle(
                color: Colors.white,
                fontSize: 12.5,
                fontWeight: FontWeight.w400,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: PesoNormalSemNegritoForcadoEstudos(
              child: Text(
                texto,
                style: const TextStyle(
                  color: Color(0xFFE4E4E7),
                  fontSize: 13.5,
                  height: 1.4,
                  fontWeight: FontWeight.w400,
                ),
              ),
            ),
          ),
          if (correta) ...[
            const SizedBox(width: 8),
            Icon(Icons.check_circle, color: cor, size: 20),
          ],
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
