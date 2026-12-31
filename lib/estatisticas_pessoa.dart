import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'motion_estudo_estudos.dart';
import 'tema_estudos.dart'
    show
        AlternanciaDesempenhoEstudos,
        LinhaDesempenhoEstudos,
        ModoDesempenhoEstudos,
        leadingBotaoVoltarEstudos,
        larguraLeadingBotaoVoltarEstudos;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'audiobooks_inicio.dart';
import 'carregamento_honesto.dart';
import 'desempenho_inicio.dart';
import 'estudos_dados.dart' show SessaoEstudoVacatio, SupabaseEstudosGateway;
import 'velocidade_percebida_estudos.dart' show EsqueletoListaEstudos;

const _principal = Color(0xFFE61942);
const _fundo = Color(0xFF181819);
const _card = Color(0xFF2E3036);
const _muted = Color(0xFF9E9E9E);
const _borda = Color(0x1FFFFFFF);

/// Livro que a pessoa esta ouvindo, com progresso real do aparelho.
class AudiobookEstatistica {
  const AudiobookEstatistica({
    required this.titulo,
    required this.autor,
    required this.capitulo,
    required this.capitulos,
    this.capaUrl,
  });
  final String titulo;
  final String autor;
  final int capitulo;
  final int capitulos;
  final String? capaUrl;
  double get fracao =>
      capitulos <= 0 ? 0 : (capitulo / capitulos).clamp(0.0, 1.0);
}

/// Pessoa dona da estatistica: foto e nome reais da conta logada,
/// com iniciais de reserva quando a conta nao tem foto.
class PerfilEstatistica {
  const PerfilEstatistica({required this.nome, this.email = '', this.fotoUrl});
  final String nome;
  final String email;
  final String? fotoUrl;
}

/// Iniciais para o avatar sem foto, no maximo duas letras.
String iniciaisEstatistica(String nome, [String email = '']) {
  final base = nome.trim().isNotEmpty
      ? nome.trim()
      : email.split('@').first.replaceAll(RegExp(r'[._-]+'), ' ').trim();
  final partes = base.split(RegExp(r'\s+')).where((e) => e.isNotEmpty).toList();
  if (partes.isEmpty) return 'E';
  if (partes.length == 1) return partes.first.substring(0, 1).toUpperCase();
  return (partes.first.substring(0, 1) + partes.last.substring(0, 1))
      .toUpperCase();
}

/// Nivel de estudo pelo total real de atividades registradas.
/// E leitura de ritmo, nunca promessa de aprovacao.
String nivelEstatistica(int total) => switch (total) {
      >= 2000 => 'Ritmo de reta final',
      >= 1000 => 'Estudo avancado',
      >= 500 => 'Constancia forte',
      >= 200 => 'Pegando ritmo',
      >= 50 => 'Base em construcao',
      > 0 => 'Primeiros passos',
      _ => 'Jornada comecando',
    };

/// Livro em leitura, progresso real da conta.
class LivroEstatistica {
  const LivroEstatistica({required this.titulo, required this.percentual});
  final String titulo;
  final double percentual;
}

/// Area do Direito derivada do nome gravado na sessao, disciplina ou lei.
String areaDaSessaoEstatistica(String bruto) {
  final t = bruto.toLowerCase();
  if (t.contains('penal') || t == 'cp' || t.contains('cpp')) {
    return t.contains('processo') || t.contains('cpp')
        ? 'Processo Penal'
        : 'Direito Penal';
  }
  if (t.contains('constitucional') || t.contains('cf88') || t == 'cf') {
    return 'Constitucional';
  }
  if (t.contains('civil') || t == 'cc') {
    return t.contains('processo') || t.contains('cpc')
        ? 'Processo Civil'
        : 'Direito Civil';
  }
  if (t.contains('administrativo')) return 'Administrativo';
  if (t.contains('trabalho') || t.contains('clt')) return 'Trabalho';
  if (t.contains('tribut') || t.contains('ctn')) return 'Tributário';
  if (t.contains('consumidor') || t.contains('cdc')) return 'Consumidor';
  if (t.contains('empresarial') || t.contains('comercial')) {
    return 'Empresarial';
  }
  if (t.contains('previdenci')) return 'Previdenciário';
  if (t.contains('crianca') || t.contains('criança') || t.contains('eca')) {
    return 'ECA';
  }
  if (t.contains('etica') || t.contains('ética') || t.contains('oab')) {
    return 'Ética e OAB';
  }
  if (t.trim().isEmpty) return 'Sem área registrada';
  return bruto.trim();
}

/// Agrupa sessoes por area: total praticado e acertos, maior primeiro.
List<({String area, int total, int acertos})> areasEstatistica(
    List<SessaoEstudoVacatio> sessoes) {
  final mapa = <String, ({int total, int acertos})>{};
  for (final s in sessoes) {
    final area = areaDaSessaoEstatistica(s.tabelaNome);
    final atual = mapa[area] ?? (total: 0, acertos: 0);
    mapa[area] = (
      total: atual.total + math.max(0, s.total),
      acertos: atual.acertos + math.max(0, s.correct),
    );
  }
  final lista = [
    for (final e in mapa.entries)
      (area: e.key, total: e.value.total, acertos: e.value.acertos),
  ]..sort((a, b) => b.total.compareTo(a.total));
  return lista;
}

class _Dados {
  const _Dados({
    required this.perfil,
    required this.sessoes,
    required this.funcoes,
    required this.audiobooks,
    required this.livros,
    this.parcial = false,
  });
  final PerfilEstatistica perfil;
  final List<SessaoEstudoVacatio> sessoes;

  /// feature_key uso_* com contagem, maior primeiro.
  final List<({String nome, int usos})> funcoes;
  final List<AudiobookEstatistica> audiobooks;
  final List<LivroEstatistica> livros;

  /// Alguma parte secundaria falhou: a tela avisa que pode estar
  /// incompleta em vez de mostrar zero como se fosse verdade.
  final bool parcial;
}

const _nomesFuncao = <String, String>{
  'questoes': 'Questões',
  'flashcards': 'Flashcards',
  'licoes': 'Lições',
  'resumos': 'Resumos',
  'videoaulas': 'Videoaulas',
  'mapas_mentais': 'Mapas Mentais',
  'filmes-juridicos': 'Filmes Jurídicos',
  'videoaula_artigo': 'Videoaula do artigo',
};

/// Tela dedicada de estatistica da pessoa, aberta pelo icone de
/// estatistica no painel vermelho, no lugar do coracao de Favoritos.
/// Tudo vem de registro real: sessoes de estudo, uso de funcoes,
/// progresso de leitura da conta e progresso de audiobook do aparelho.
/// Sem registro, a secao diz isso, sem numero inventado.
class TelaEstatisticasPessoa extends StatefulWidget {
  const TelaEstatisticasPessoa({
    super.key,
    this.sessoesInjetadas,
    this.funcoesInjetadas,
    this.audiobooksInjetados,
    this.livrosInjetados,
    this.perfilInjetado,
    this.agora,
  });

  final List<SessaoEstudoVacatio>? sessoesInjetadas;
  final List<({String nome, int usos})>? funcoesInjetadas;
  final List<AudiobookEstatistica>? audiobooksInjetados;
  final List<LivroEstatistica>? livrosInjetados;
  final PerfilEstatistica? perfilInjetado;
  final DateTime? agora;

  @override
  State<TelaEstatisticasPessoa> createState() => _TelaEstatisticasPessoaState();
}

class _TelaEstatisticasPessoaState extends State<TelaEstatisticasPessoa> {
  late Future<_Dados> _futuro;
  // Regra 638: lista primeiro, graficos a direita na alternancia.
  ModoDesempenhoEstudos _modo = ModoDesempenhoEstudos.lista;

  @override
  void initState() {
    super.initState();
    _futuro = _carregar();
  }

  SupabaseClient? get _db {
    try {
      return Supabase.instance.client;
    } catch (_) {
      return null;
    }
  }

  Future<_Dados> _carregar() async {
    // Cinco cargas independentes em paralelo, cada uma com prazo:
    // em fila, a tela esperava a soma de todas as idas ao servidor,
    // e sem prazo o esqueleto podia ficar para sempre. Sessao e a
    // parte principal: falhar nela e erro honesto com tentar de
    // novo, nunca zero falso. Parte secundaria que falha marca
    // parcial e a tela avisa que pode estar incompleta.
    var parcial = false;
    Future<T> secundaria<T>(Future<T> futuro, T reserva) =>
        futuro.comPrazoHonesto().catchError((_) {
          parcial = true;
          return reserva;
        });
    final resultados = await Future.wait<Object?>([
      widget.sessoesInjetadas != null
          ? Future.value(widget.sessoesInjetadas)
          : SupabaseEstudosGateway().sessoesComErroHonesto(),
      widget.perfilInjetado != null
          ? Future.value(widget.perfilInjetado)
          : secundaria(
              _perfil(), const PerfilEstatistica(nome: 'Sua jornada')),
      widget.funcoesInjetadas != null
          ? Future.value(widget.funcoesInjetadas)
          : secundaria(_funcoes(), const <({String nome, int usos})>[]),
      widget.audiobooksInjetados != null
          ? Future.value(widget.audiobooksInjetados)
          : secundaria(_audiobooks(), const <AudiobookEstatistica>[]),
      widget.livrosInjetados != null
          ? Future.value(widget.livrosInjetados)
          : secundaria(_livros(), const <LivroEstatistica>[]),
    ]).comPrazoHonesto();
    return _Dados(
      perfil: resultados[1] as PerfilEstatistica,
      sessoes: resultados[0] as List<SessaoEstudoVacatio>,
      funcoes: resultados[2] as List<({String nome, int usos})>,
      audiobooks: resultados[3] as List<AudiobookEstatistica>,
      livros: resultados[4] as List<LivroEstatistica>,
      parcial: parcial,
    );
  }

  /// Foto e nome da pessoa: primeiro o perfil gravado na conta,
  /// depois os dados da sessao Google. Sem foto, a tela usa as
  /// iniciais, nunca uma imagem inventada de outra pessoa.
  Future<PerfilEstatistica> _perfil() async {
    final db = _db;
    final usuario = db?.auth.currentUser;
    if (db == null || usuario == null) {
      return const PerfilEstatistica(nome: 'Sua jornada');
    }
    final meta = usuario.userMetadata ?? const {};
    String texto(Object? v) => v?.toString().trim() ?? '';
    Map<String, dynamic>? dados;
    for (final colunas in const [
      'display_name, nome, email, avatar_url',
      'nome, email, avatar_url',
      'email',
    ]) {
      try {
        dados = await db
            .from('profiles')
            .select(colunas)
            .eq('id', usuario.id)
            .maybeSingle();
        break;
      } catch (_) {
        dados = null;
      }
    }
    final email = texto(dados?['email']).isNotEmpty
        ? texto(dados?['email'])
        : texto(usuario.email);
    var nome = texto(dados?['display_name']);
    if (nome.isEmpty) nome = texto(dados?['nome']);
    if (nome.isEmpty) nome = texto(meta['display_name']);
    if (nome.isEmpty) nome = texto(meta['full_name']);
    if (nome.isEmpty) {
      nome = email.isEmpty ? 'Sua jornada' : email.split('@').first;
    }
    var foto = texto(dados?['avatar_url']);
    if (foto.isEmpty) foto = texto(meta['avatar_url']);
    if (foto.isEmpty) foto = texto(meta['picture']);
    return PerfilEstatistica(
      nome: nome,
      email: email,
      fotoUrl: foto.isEmpty ? null : foto,
    );
  }

  Future<List<({String nome, int usos})>> _funcoes() async {
    final db = _db;
    final uid = db?.auth.currentUser?.id;
    if (db == null || uid == null) return const [];
    try {
      // Distinct andando pela chave, uma linha por funcao, e
      // count exato por chave: nao baixa todo o historico de
      // uso so para contar no aparelho.
      final chaves = <String>[];
      String? ultima;
      for (var volta = 0; volta < 200; volta++) {
        var consulta = db
            .from('feature_usage')
            .select('feature_key')
            .eq('user_id', uid)
            .like('feature_key', 'uso_%');
        if (ultima != null) consulta = consulta.gt('feature_key', ultima);
        final linhas = await consulta
            .order('feature_key', ascending: true)
            .limit(1);
        if (linhas.isEmpty) break;
        ultima = '${(linhas.first as Map)['feature_key'] ?? ''}';
        if (ultima.isEmpty) break;
        chaves.add(ultima);
      }
      final mapa = <String, int>{};
      for (var i = 0; i < chaves.length; i += 12) {
        final lote = chaves.skip(i).take(12).toList();
        final totais = await Future.wait([
          for (final chaveCompleta in lote)
            db
                .from('feature_usage')
                .count(CountOption.exact)
                .eq('user_id', uid)
                .eq('feature_key', chaveCompleta),
        ]);
        for (var j = 0; j < lote.length; j++) {
          final chave = lote[j].replaceFirst('uso_', '');
          if (chave.isNotEmpty && totais[j] > 0) mapa[chave] = totais[j];
        }
      }
      final lista = [
        for (final e in mapa.entries)
          (nome: _nomesFuncao[e.key] ?? e.key, usos: e.value),
      ]..sort((a, b) => b.usos.compareTo(a.usos));
      return lista;
    } catch (_) {
      rethrow;
    }
  }

  Future<List<LivroEstatistica>> _livros() async {
    final db = _db;
    final uid = db?.auth.currentUser?.id;
    if (db == null || uid == null) return const [];
    try {
      // Select leve nomeado, reserva integral so se alguma
      // coluna nao existir neste banco.
      dynamic linhas;
      try {
        linhas = await db
            .from('biblioteca_leitura_progresso')
            .select(
              'titulo,livro_key,livro_id,percentual,pagina_atual,total_paginas,updated_at',
            )
            .eq('user_id', uid)
            .order('updated_at', ascending: false)
            .limit(50);
      } catch (_) {
        linhas = await db
            .from('biblioteca_leitura_progresso')
            .select('*')
            .eq('user_id', uid)
            .order('updated_at', ascending: false)
            .limit(50);
      }
      final livros = <LivroEstatistica>[];
      for (final linha in linhas as List) {
        final m = Map<String, dynamic>.from(linha as Map);
        double percentual;
        if (m['percentual'] is num) {
          percentual = (m['percentual'] as num).toDouble();
        } else {
          final pagina = (m['pagina_atual'] as num?)?.toDouble() ?? 0;
          final total = (m['total_paginas'] as num?)?.toDouble() ?? 0;
          percentual = total > 0 ? pagina / total * 100 : 0;
        }
        final titulo = (m['titulo'] ??
                '${m['livro_key'] ?? m['livro_id'] ?? 'Livro'}')
            .toString()
            .replaceAll(RegExp(r'[-_]+'), ' ')
            .trim();
        livros.add(LivroEstatistica(
            titulo: titulo.isEmpty ? 'Livro' : titulo,
            percentual: percentual.clamp(0, 100)));
      }
      return livros;
    } catch (_) {
      rethrow;
    }
  }

  /// Progresso de audiobook guardado no aparelho. Aceita a chave do
  /// Exploradores e qualquer chave audiobook_*_capitulo que as telas
  /// imersivas gravem, casando com o catalogo pelo id quando der.
  Future<List<AudiobookEstatistica>> _audiobooks() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final achados = <AudiobookEstatistica>[];
      for (final chave in prefs.getKeys()) {
        if (!chave.startsWith('audiobook') || !chave.endsWith('_capitulo')) {
          continue;
        }
        final capitulo = prefs.getInt(chave) ?? 0;
        if (capitulo <= 0) continue;
        final meio = chave
            .replaceFirst('audiobook_', '')
            .replaceFirst('audiobook-', '')
            .replaceAll('_capitulo', '')
            .replaceAll('_', '-');
        AudiobookClassicoInicio? obra;
        for (final a in audiobooksClassicosInicio) {
          if (a.id.contains(meio) || meio.contains(a.id)) obra = a;
        }
        obra ??= meio.contains('exploradores')
            ? audiobooksClassicosInicio.first
            : null;
        if (obra == null) continue;
        achados.add(AudiobookEstatistica(
          titulo: obra.titulo,
          autor: obra.autor,
          capitulo: capitulo.clamp(0, obra.capitulos),
          capitulos: obra.capitulos,
          capaUrl: obra.capaUrl,
        ));
      }
      return achados;
    } catch (_) {
      return const [];
    }
  }

  int _total(List<SessaoEstudoVacatio> s, String modo) => s
      .where((x) => x.mode == modo)
      .fold(0, (soma, x) => soma + math.max(0, x.total));
  int _acertos(List<SessaoEstudoVacatio> s, String modo) => s
      .where((x) => x.mode == modo)
      .fold(0, (soma, x) => soma + math.max(0, x.correct));

  @override
  Widget build(BuildContext context) {
    final agora = widget.agora ?? DateTime.now();
    return Scaffold(
      key: const Key('tela-estatisticas-pessoa'),
      backgroundColor: _fundo,
      appBar: AppBar(
        leadingWidth: Navigator.canPop(context) ? larguraLeadingBotaoVoltarEstudos : null,
        leading: Navigator.canPop(context)
            ? leadingBotaoVoltarEstudos(
                onPressed: () => Navigator.maybePop(context))
            : null,
        backgroundColor: _fundo,
        foregroundColor: Colors.white,
        title: const Text('Sua estatística',
            style: TextStyle(fontWeight: FontWeight.w400)),
      ),
      body: FutureBuilder<_Dados>(
        future: _futuro,
        builder: (context, snap) {
          if (snap.connectionState != ConnectionState.done) {
            return const Padding(
              padding: EdgeInsets.fromLTRB(16, 12, 16, 0),
              child: EsqueletoListaEstudos(linhas: 5),
            );
          }
          if (snap.hasError) {
            return ErroCarregamentoHonestoEstudos(
              mensagem:
                  'Não consegui ler sua estatística agora. Confira a conexão.',
              aoTentarDeNovo: () => setState(() => _futuro = _carregar()),
            );
          }
          final dados = snap.data ??
              const _Dados(
                  perfil: PerfilEstatistica(nome: 'Sua jornada'),
                  sessoes: [],
                  funcoes: [],
                  audiobooks: [],
                  livros: []);
          return _conteudo(dados, agora);
        },
      ),
    );
  }

  Widget _conteudo(_Dados dados, DateTime agora) {
    final sessoes = dados.sessoes;
    final questoes = _total(sessoes, 'questoes');
    final acertosQ = _acertos(sessoes, 'questoes');
    final flashcards = _total(sessoes, 'flashcards');
    final licoes = _total(sessoes, 'licoes');
    final total = sessoes.fold(0, (s, x) => s + math.max(0, x.total));
    final acertos = sessoes.fold(0, (s, x) => s + math.max(0, x.correct));
    final dias = sessoes
        .map((s) => DateTime(s.createdAt.year, s.createdAt.month, s.createdAt.day))
        .toSet();
    var sequencia = 0;
    var cursor = DateTime(agora.year, agora.month, agora.day);
    if (!dias.contains(cursor)) {
      cursor = cursor.subtract(const Duration(days: 1));
    }
    while (dias.contains(cursor)) {
      sequencia++;
      cursor = cursor.subtract(const Duration(days: 1));
    }
    final areas = areasEstatistica(sessoes);
    final maiorArea = areas.isEmpty ? 1 : math.max(1, areas.first.total);
    // Radar de pontas com as areas mais usadas, no minimo tres pontas.
    final eixosRadar = <EixoDesempenhoInicio>[
      for (final a in areas.take(7))
        EixoDesempenhoInicio(
          a.area.replaceFirst('Direito ', ''),
          a.total / maiorArea * 100,
          '${a.total} atividades',
        ),
    ];
    final segunda = DateTime(agora.year, agora.month, agora.day)
        .subtract(Duration(days: agora.weekday - 1));
    // Uma passagem so: antes eram 7 varreduras das sessoes,
    // uma por dia da semana, a cada quadro.
    final semana = List<int>.filled(7, 0);
    for (final sessao in sessoes) {
      final dia = DateTime(
        sessao.createdAt.year,
        sessao.createdAt.month,
        sessao.createdAt.day,
      ).difference(segunda).inDays;
      if (dia >= 0 && dia < 7) {
        semana[dia] += math.max(1, sessao.total);
      }
    }
    final maxSemana = math.max(1, semana.reduce(math.max));
    const rotulosSemana = ['SEG', 'TER', 'QUA', 'QUI', 'SEX', 'SÁB', 'DOM'];
    final recentes = [...sessoes]
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    final precisao = total == 0 ? 0.0 : acertos / total;
    final diasSemana = semana.where((v) => v > 0).length;
    final melhorDia = semana.indexOf(semana.reduce(math.max));
    final mediaDiaAtivo = dias.isEmpty ? 0 : (total / dias.length).round();
    final areasComBase = areas.where((a) => a.total >= 5).toList()
      ..sort((a, b) =>
          (a.acertos / a.total).compareTo(b.acertos / b.total));
    final areaFoco = areasComBase.isEmpty ? null : areasComBase.first;

    return ListView(
      key: const Key('estatisticas-rolagem'),
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 48),
      children: [
        if (dados.parcial) ...[
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Parte da estatística não carregou agora. Os números abaixo podem estar incompletos.',
                  style: TextStyle(color: _muted),
                ),
              ),
              TextButton(
                onPressed: () => setState(() => _futuro = _carregar()),
                child: const Text('Tentar de novo'),
              ),
            ],
          ),
          const SizedBox(height: 12),
        ],
        _cabecalho(
          dados.perfil,
          sequencia: sequencia,
          precisao: precisao,
          total: total,
          diasSemana: diasSemana,
        ),
        const SizedBox(height: 16),
        AlternanciaDesempenhoEstudos(
          modo: _modo,
          onChanged: (m) => setState(() => _modo = m),
        ),
        const SizedBox(height: 16),
        // Motion studio em escala: chama da sequencia real, nivel
        // pelos acertos reais e carimbos dos dias da semana.
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          ChamaSequenciaMotion(
              acesa: sequencia > 0, quantidade: sequencia, tamanho: 92),
          const SizedBox(width: 12),
          Expanded(
            child: Column(children: [
              BarraNivelMotion(pontos: acertos, pontosPorNivel: 50),
              const SizedBox(height: 12),
              CartaoCarimbosMotion(
                espacos: 7,
                carimbados: diasSemana,
                colunas: 7,
                tamanhoCarimbo: 34,
                rotulos: rotulosSemana,
                corCartao: const Color(0xFF232428),
                corLinha: Colors.white24,
              ),
            ]),
          ),
        ]),
        const SizedBox(height: 16),
        LayoutBuilder(builder: (context, caixa) {
          // Cards compactos, sempre 3 por linha, tambem no celular:
          // os 6 numeros cabem em 2 linhas e o detalhe de cada um
          // abre em folha animada ao tocar, sem card gigante.
          final acertosF = _acertos(sessoes, 'flashcards');
          final metricas = <_MetricaEstatistica>[
            _MetricaEstatistica(
              chave: 'questoes',
              rotulo: 'Questões praticadas',
              rotuloCurto: 'Questões',
              valor: questoes.toDouble(),
              icone: Icons.quiz_outlined,
              cor: const Color(0xFF38BDF8),
              explicacao:
                  'Tudo que você já respondeu em listas e trilhas de questões.',
              linhas: [
                ('Acertos', '$acertosQ'),
                ('Erros', '${questoes - acertosQ}'),
                (
                  'Precisão',
                  questoes == 0
                      ? 'sem questões ainda'
                      : '${(acertosQ / questoes * 100).round()}%'
                ),
              ],
            ),
            _MetricaEstatistica(
              chave: 'acertos',
              rotulo: 'Acertos em questões',
              rotuloCurto: 'Acertos',
              valor: questoes == 0 ? 0 : acertosQ / questoes * 100,
              sufixo: '%',
              icone: Icons.check_circle_outline,
              cor: const Color(0xFF22C55E),
              explicacao:
                  'De cada 100 questões respondidas, quantas você acertou.',
              linhas: [
                ('Acertou', '$acertosQ de $questoes'),
                ('Errou', '${questoes - acertosQ} de $questoes'),
                (
                  'Leitura',
                  questoes == 0
                      ? 'comece uma lista para medir'
                      : 'quanto maior, mais firme o conteúdo'
                ),
              ],
            ),
            _MetricaEstatistica(
              chave: 'flashcards',
              rotulo: 'Flashcards revisados',
              rotuloCurto: 'Flashcards',
              valor: flashcards.toDouble(),
              icone: Icons.style_outlined,
              cor: const Color(0xFFF472B6),
              explicacao:
                  'Cards que você já revisou para fixar a matéria na memória.',
              linhas: [
                ('Lembrou', '$acertosF'),
                ('Para rever', '${flashcards - acertosF}'),
                (
                  'Memória',
                  flashcards == 0
                      ? 'sem revisão ainda'
                      : '${(acertosF / flashcards * 100).round()}% de lembrança'
                ),
              ],
            ),
            _MetricaEstatistica(
              chave: 'licoes',
              rotulo: 'Lições feitas',
              rotuloCurto: 'Lições',
              valor: licoes.toDouble(),
              icone: Icons.school_outlined,
              cor: const Color(0xFFFB923C),
              explicacao:
                  'Lições de lei seca que você concluiu passo a passo.',
              linhas: [
                ('Concluídas', '$licoes'),
                ('Atividades no total', '$total'),
                (
                  'Parte do seu estudo',
                  total == 0
                      ? 'sem atividades ainda'
                      : '${(licoes / total * 100).round()}% das atividades'
                ),
              ],
            ),
            _MetricaEstatistica(
              chave: 'sequencia',
              rotulo: 'Dias de sequência',
              rotuloCurto: 'Sequência',
              valor: sequencia.toDouble(),
              icone: Icons.local_fire_department_outlined,
              cor: const Color(0xFFF59E0B),
              explicacao:
                  'Dias seguidos estudando, contando hoje ou ontem como último dia.',
              linhas: [
                ('Sequência atual', '$sequencia dias'),
                ('Dias com estudo', '${dias.length}'),
                ('Nesta semana', '$diasSemana de 7 dias'),
              ],
            ),
            _MetricaEstatistica(
              chave: 'atividades',
              rotulo: 'Atividades no total',
              rotuloCurto: 'Atividades',
              valor: total.toDouble(),
              icone: Icons.insights_outlined,
              cor: const Color(0xFF2DD4BF),
              explicacao:
                  'Questões, flashcards e lições somados em um número só.',
              linhas: [
                ('Acertos no total', '$acertos'),
                (
                  'Precisão geral',
                  total == 0
                      ? 'sem atividades ainda'
                      : '${(precisao * 100).round()}%'
                ),
                ('Dias com estudo', '${dias.length}'),
              ],
            ),
          ];
          if (_modo == ModoDesempenhoEstudos.lista) {
            return Column(
              key: const Key('estatisticas-lista-metricas'),
              children: [
                for (final m in metricas)
                  LinhaDesempenhoEstudos(
                    key: Key('estatisticas-card-${m.chave}'),
                    icone: m.icone,
                    cor: m.cor,
                    titulo: m.rotulo,
                    detalhe: m.explicacao,
                    valor: '${m.valor.round()}${m.sufixo}',
                    onTap: () => _abrirDetalheMetrica(context, m),
                  ),
              ],
            );
          }
          return GridView.builder(
            key: const Key('estatisticas-cards-3-por-linha'),
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: metricas.length,
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3,
              crossAxisSpacing: 8,
              mainAxisSpacing: 8,
              mainAxisExtent: caixa.maxWidth >= 760 ? 128 : 118,
            ),
            itemBuilder: (_, i) => _cardMetrica(context, metricas[i]),
          );
        }),
        const SizedBox(height: 16),
        _bloco(
          'Leitura do seu ritmo',
          [
            if (total == 0)
              const _Vazio(
                  'Responda a primeira questão ou revise um flashcard. '
                  'A leitura do seu ritmo nasce do seu estudo real, '
                  'sem número inventado.')
            else ...[
              _insight(
                Icons.emoji_events_outlined,
                'Sua área mais forte no volume',
                areas.isEmpty
                    ? 'Ainda sem área registrada.'
                    : '${areas.first.area}, com ${areas.first.total} '
                        'atividades e ${areas.first.acertos} acertos.',
                const Color(0xFFF59E0B),
              ),
              _insight(
                Icons.my_location_outlined,
                'Onde vale focar agora',
                areaFoco == null
                    ? 'Pratique um pouco mais em cada área para a '
                        'comparação ficar justa.'
                    : '${areaFoco.area} está com '
                        '${(areaFoco.acertos / areaFoco.total * 100).round()}% '
                        'de acertos em ${areaFoco.total} atividades. '
                        'É o melhor lugar para a próxima revisão.',
                _principal,
              ),
              _insight(
                Icons.calendar_month_outlined,
                'Seu melhor dia desta semana',
                semana[melhorDia] == 0
                    ? 'Nenhum estudo registrado nesta semana ainda.'
                    : '${rotulosSemana[melhorDia]} concentrou '
                        '${semana[melhorDia]} atividades. '
                        'Sua média é de $mediaDiaAtivo por dia ativo.',
                const Color(0xFF38BDF8),
              ),
              _insight(
                Icons.favorite_outline,
                'Função que você mais usa',
                dados.funcoes.isEmpty
                    ? 'Conforme você estuda, sua função favorita '
                        'aparece aqui.'
                    : '${dados.funcoes.first.nome}, com '
                        '${dados.funcoes.first.usos} usos registrados.',
                const Color(0xFFF472B6),
              ),
            ],
          ],
          icone: Icons.auto_graph_outlined,
          subtitulo: 'O que os seus números dizem, em português simples',
        ),
        _bloco('Áreas que você mais usa', [
          if (_modo == ModoDesempenhoEstudos.graficos &&
              eixosRadar.length >= 3)
            SizedBox(
              key: const Key('estatisticas-radar-areas'),
              height: 300,
              child: GraficoRadarDesempenho(eixos: eixosRadar),
            ),
          if (_modo == ModoDesempenhoEstudos.graficos &&
              eixosRadar.length >= 3)
            Center(
              child: RadarAreasMotion(
                eixos: [for (final e in eixosRadar) e.rotulo],
                valores: [for (final e in eixosRadar) e.valor / 100],
                cor: _principal,
                rotuloSemantico: 'Radar das áreas mais usadas',
              ),
            ),
          if (areas.isEmpty)
            const _Vazio(
                'Pratique questões ou flashcards e suas áreas aparecem aqui.')
          else if (_modo == ModoDesempenhoEstudos.lista)
            for (final a in areas)
              LinhaDesempenhoEstudos(
                icone: Icons.menu_book_outlined,
                cor: _principal,
                titulo: a.area,
                detalhe: '${a.acertos} acertos',
                valor: '${a.total}',
                fracao: a.total / maiorArea,
              )
          else
            for (final a in areas)
              _linhaBarra(
                a.area,
                a.total / maiorArea,
                '${a.total} atividades · ${a.acertos} acertos',
              ),
        ]),
        if (_modo == ModoDesempenhoEstudos.lista)
          LinhaDesempenhoEstudos(
            icone: Icons.calendar_month_outlined,
            cor: _principal,
            titulo: 'Sua semana',
            detalhe:
                '$sequencia dias de sequência · ${dias.length} dias com estudo registrados',
            valor: '${semana.fold(0, (a, b) => a + b)}',
            fracao: diasSemana / 7,
          ),
        if (_modo == ModoDesempenhoEstudos.graficos)
        _bloco('Sua semana', [
          SizedBox(
            height: 172,
            child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
              for (var i = 0; i < 7; i++)
                Expanded(
                  child: Column(mainAxisAlignment: MainAxisAlignment.end, children: [
                    Text('${semana[i]}',
                        style: const TextStyle(
                            color: Colors.white,
                            fontSize: 11,
                            fontWeight: FontWeight.w400)),
                    const SizedBox(height: 6),
                    TweenAnimationBuilder<double>(
                      tween: Tween(
                          begin: 0,
                          end: 18 + 92 * semana[i] / maxSemana),
                      duration: const Duration(milliseconds: 650),
                      curve: Curves.easeOutCubic,
                      builder: (_, altura, __) => Container(
                        width: 24,
                        height: altura,
                        decoration: BoxDecoration(
                          gradient: i == agora.weekday - 1
                              ? const LinearGradient(
                                  begin: Alignment.bottomCenter,
                                  end: Alignment.topCenter,
                                  colors: [
                                    Color(0xFF9F1239),
                                    _principal,
                                    Color(0xFFFB7185),
                                  ],
                                )
                              : null,
                          color: i == agora.weekday - 1
                              ? null
                              : Colors.white.withValues(alpha: .22),
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                    ),
                    const SizedBox(height: 7),
                    Text(rotulosSemana[i],
                        style: const TextStyle(
                            color: _muted,
                            fontSize: 10,
                            fontWeight: FontWeight.w400)),
                  ]),
                ),
            ]),
          ),
          const SizedBox(height: 10),
          Text(
              '$sequencia dias de sequência · ${dias.length} dias com estudo registrados',
              style: const TextStyle(color: _muted)),
          const SizedBox(height: 16),
          GraficoFormaMotion(
            valores: [for (final v in semana) v.toDouble()],
            rotulos: rotulosSemana,
            forma: FormaGraficoEstudos.barras,
            cor: _principal,
            altura: 180,
            rotuloSemantico: 'Atividades por dia da semana',
          ),
          const SizedBox(height: 16),
          GraficoTendenciaMotion(
            valores: [for (final v in semana) v.toDouble()],
            rotulos: rotulosSemana,
            cor: _principal,
            cabecalho: (contexto, i) => Text(
              '${rotulosSemana[i]}: ${semana[i]} atividades',
              style: const TextStyle(color: Colors.white),
            ),
            rotuloSemantico: 'Tendência da semana',
          ),
          const SizedBox(height: 16),
          GradeCalorMotion(
            valores: [for (final v in semana) v / maxSemana],
            linhas: 1,
            corBaixa: const Color(0xFF7F1D2D),
            corAlta: _principal,
            rotuloSemantico: 'Calor de estudo da semana',
          ),
        ]),
        if (_modo == ModoDesempenhoEstudos.graficos)
        _bloco('Questões, flashcards e lições', [
          _linhaBarra('Questões',
              questoes == 0 ? 0 : acertosQ / questoes,
              '$acertosQ de $questoes acertos'),
          _linhaBarra(
              'Flashcards',
              flashcards == 0
                  ? 0
                  : _acertos(sessoes, 'flashcards') / flashcards,
              '${_acertos(sessoes, 'flashcards')} de $flashcards acertos'),
          _linhaBarra('Lições', licoes == 0 ? 0 : 1, '$licoes lições feitas'),
          _linhaBarra('Precisão geral', total == 0 ? 0 : acertos / total,
              '$acertos de $total acertos'),
        ]),
        _bloco('Livros que você está escutando', [
          if (dados.audiobooks.isEmpty)
            const _Vazio(
                'Nenhum audiobook começado ainda. Abra um clássico e ele aparece aqui com o progresso.')
          else
            for (final a in dados.audiobooks) ...[
              Row(children: [
                if (a.capaUrl != null)
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: Image.network(a.capaUrl!,
                        width: 44,
                        height: 66,
                        fit: BoxFit.cover,
                        cacheWidth: 132,
                        errorBuilder: (_, __, ___) => const SizedBox(
                            width: 44,
                            height: 66,
                            child: Icon(Icons.headphones_outlined,
                                color: _muted))),
                  ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(a.titulo,
                            style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w400)),
                        const SizedBox(height: 2),
                        Text(
                            '${a.autor} · capítulo ${a.capitulo} de ${a.capitulos}',
                            style: const TextStyle(color: _muted, fontSize: 12)),
                      ]),
                ),
                Text('${(a.fracao * 100).round()}%',
                    style: const TextStyle(
                        color: Colors.white, fontWeight: FontWeight.w400)),
              ]),
              const SizedBox(height: 8),
              _barra(a.fracao),
              const SizedBox(height: 16),
            ],
        ]),
        _bloco('Livros que você está lendo', [
          if (dados.livros.isEmpty)
            const _Vazio(
                'Nenhuma leitura em andamento registrada na sua conta.')
          else
            for (final l in dados.livros)
              _linhaBarra(l.titulo, l.percentual / 100,
                  '${l.percentual.round()}% lido'),
          if (dados.livros.isNotEmpty)
            Center(
              child: TorreLivrosMotion(
                livros: [
                  for (final l in dados.livros.take(8))
                    LivroTorreEstudos(l.titulo, _principal),
                ],
                altura: 240,
                rotuloSemantico: 'Livros que você está lendo',
              ),
            ),
        ]),
        _bloco('Funções que você mais usa', [
          if (dados.funcoes.isEmpty)
            const _Vazio(
                'O uso das funções aparece aqui conforme você estuda.')
          else if (_modo == ModoDesempenhoEstudos.lista)
            for (final f in dados.funcoes)
              LinhaDesempenhoEstudos(
                icone: Icons.apps_outlined,
                cor: _principal,
                titulo: f.nome,
                valor: '${f.usos} usos',
                fracao: f.usos / dados.funcoes.first.usos,
              )
          else
            for (final f in dados.funcoes)
              _linhaBarra(f.nome, f.usos / dados.funcoes.first.usos,
                  '${f.usos} usos'),
          if (_modo == ModoDesempenhoEstudos.graficos &&
              dados.funcoes.isNotEmpty)
            Center(
              child: GraficoRoscaMotion(
                fatias: [
                  for (var i = 0; i < dados.funcoes.length; i++)
                    FatiaGraficoEstudos(
                      dados.funcoes[i].nome,
                      dados.funcoes[i].usos.toDouble(),
                      [
                        _principal,
                        const Color(0xFFF472B6),
                        const Color(0xFF38BDF8),
                        const Color(0xFFFBBF24),
                        const Color(0xFF34D399),
                      ][i % 5],
                    ),
                ],
                selecionada: null,
                onSelecionar: (_) {},
                centro: (contexto, fatia) => Text(
                  fatia == null
                      ? '${dados.funcoes.fold(0, (s, f) => s + f.usos)} usos'
                      : '${fatia.rotulo}\n${fatia.valor.round()} usos',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.white),
                ),
                rotuloSemantico: 'Funções que você mais usa',
              ),
            ),
        ]),
        _bloco('Histórico recente', [
          if (recentes.isEmpty)
            const _Vazio('Nenhuma atividade registrada ainda.')
          else
            for (final s in recentes.take(30))
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Row(children: [
                  const Icon(Icons.history, color: _muted, size: 18),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      '${_nomeModo(s.mode)} · ${areaDaSessaoEstatistica(s.tabelaNome)}',
                      style: const TextStyle(color: Colors.white),
                    ),
                  ),
                  Text(
                    '${s.correct} de ${s.total} · '
                    '${s.createdAt.day.toString().padLeft(2, '0')}/'
                    '${s.createdAt.month.toString().padLeft(2, '0')}',
                    style: const TextStyle(color: _muted, fontSize: 12),
                  ),
                ]),
              ),
        ]),
      ],
    );
  }

  String _nomeModo(String modo) => switch (modo) {
        'questoes' => 'Questões',
        'flashcards' => 'Flashcards',
        'licoes' => 'Lições',
        _ => modo.isEmpty ? 'Estudo' : modo,
      };

  /// Topo com foto e nome da pessoa, nivel, sequencia, precisao e
  /// ritmo da semana. Foto real da conta; sem foto, iniciais.
  Widget _cabecalho(
    PerfilEstatistica perfil, {
    required int sequencia,
    required double precisao,
    required int total,
    required int diasSemana,
  }) {
    final foto = perfil.fotoUrl?.trim() ?? '';
    return Container(
      key: const Key('estatisticas-cabecalho-perfil'),
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: _principal.withValues(alpha: .45)),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF4C0519), Color(0xFF881337), Color(0xFF1C1C1E)],
          stops: [0, .55, 1],
        ),
      ),
      child: Stack(children: [
        Positioned(
          right: -42,
          top: -58,
          child: Container(
            width: 170,
            height: 170,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: _principal.withValues(alpha: .20),
            ),
          ),
        ),
        Positioned(
          right: 54,
          bottom: -72,
          child: Container(
            width: 132,
            height: 132,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: const Color(0xFFF59E0B).withValues(alpha: .13),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  Container(
                    padding: const EdgeInsets.all(3),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 2),
                    ),
                    child: CircleAvatar(
                      key: const Key('estatisticas-foto-perfil'),
                      radius: 38,
                      backgroundColor: _principal,
                      foregroundImage:
                          foto.isEmpty
                              ? null
                              : ResizeImage(NetworkImage(foto), width: 228),
                      onForegroundImageError:
                          foto.isEmpty ? null : (_, __) {},
                      child: Text(
                        iniciaisEstatistica(perfil.nome, perfil.email),
                        style: const TextStyle(
                            color: Colors.white,
                            fontSize: 26,
                            fontWeight: FontWeight.w900),
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('SUA JORNADA NO DIREITO',
                              style: TextStyle(
                                  color: Color(0xFFFDA4AF),
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  letterSpacing: 1.1)),
                          const SizedBox(height: 4),
                          Text(perfil.nome,
                              key: const Key('estatisticas-nome-perfil'),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 24,
                                  height: 1.05,
                                  fontWeight: FontWeight.w900)),
                          if (perfil.email.trim().isNotEmpty) ...[
                            const SizedBox(height: 3),
                            Text(perfil.email,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                    color: Color(0xFFFECDD3), fontSize: 12)),
                          ],
                          const SizedBox(height: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 5),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: .14),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(nivelEstatistica(total),
                                style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w400)),
                          ),
                        ]),
                  ),
                ]),
                const SizedBox(height: 18),
                Wrap(spacing: 8, runSpacing: 8, children: [
                  _chipPerfil(Icons.local_fire_department_outlined,
                      '$sequencia dias de sequência'),
                  _chipPerfil(Icons.gps_fixed_outlined,
                      '${(precisao * 100).round()}% de precisão geral'),
                  _chipPerfil(Icons.insights_outlined,
                      '$total atividades registradas'),
                ]),
                const SizedBox(height: 16),
                Row(children: [
                  const Expanded(
                    child: Text('Ritmo desta semana',
                        style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w400)),
                  ),
                  Text('$diasSemana de 7 dias com estudo',
                      style: const TextStyle(
                          color: Color(0xFFFECDD3), fontSize: 12)),
                ]),
                const SizedBox(height: 8),
                TweenAnimationBuilder<double>(
                    tween: Tween(begin: 0, end: diasSemana / 7),
                    duration: const Duration(milliseconds: 700),
                    curve: Curves.easeOutCubic,
                    builder: (_, valor, __) => LinearProgressIndicator(
                      value: valor.clamp(0.0, 1.0),
                      minHeight: 9,
                      backgroundColor: Colors.white.withValues(alpha: .16),
                      valueColor:
                          const AlwaysStoppedAnimation(Color(0xFFFBBF24)),
                      borderRadius: BorderRadius.circular(999),
                    ),
                ),
              ]),
        ),
      ]),
    );
  }

  Widget _chipPerfil(IconData icone, String texto) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: .24),
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: Colors.white.withValues(alpha: .18)),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(icone, color: const Color(0xFFFBBF24), size: 16),
          const SizedBox(width: 6),
          Text(texto,
              style: const TextStyle(
                  color: Colors.white,
                  fontSize: 12,
                  fontWeight: FontWeight.w400)),
        ]),
      );

  Widget _insight(
          IconData icone, String titulo, String texto, Color cor) =>
      Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: cor.withValues(alpha: .16),
              borderRadius: BorderRadius.circular(13),
            ),
            child: Icon(icone, color: cor, size: 21),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(titulo,
                      style: const TextStyle(
                          color: Colors.white, fontWeight: FontWeight.w400)),
                  const SizedBox(height: 3),
                  Text(texto,
                      style: const TextStyle(
                          color: _muted, fontSize: 13, height: 1.35)),
                ]),
          ),
        ]),
      );

  /// Card compacto da grade 3 por linha. Tocar abre a folha de
  /// detalhe animada com a explicacao e os numeros da metrica.
  Widget _cardMetrica(BuildContext context, _MetricaEstatistica m) =>
      Material(
        color: _card,
        borderRadius: BorderRadius.circular(18),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          key: Key('estatisticas-card-${m.chave}'),
          onTap: () => _abrirDetalheMetrica(context, m),
          child: Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: m.cor.withValues(alpha: .30)),
            ),
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(children: [
                    Container(
                      width: 28,
                      height: 28,
                      decoration: BoxDecoration(
                        color: m.cor.withValues(alpha: .16),
                        borderRadius: BorderRadius.circular(9),
                      ),
                      child: Icon(m.icone, color: m.cor, size: 16),
                    ),
                    const Spacer(),
                    Icon(Icons.keyboard_arrow_up,
                        color: m.cor, size: 16),
                  ]),
                  const Spacer(),
                  TweenAnimationBuilder<double>(
                    tween: Tween(begin: 0, end: m.valor),
                    duration: const Duration(milliseconds: 650),
                    curve: Curves.easeOutCubic,
                    builder: (_, atual, __) => FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text('${atual.round()}${m.sufixo}',
                          maxLines: 1,
                          style: const TextStyle(
                              color: Colors.white,
                              fontSize: 22,
                              height: 1,
                              fontWeight: FontWeight.w700)),
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(m.rotuloCurto,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          color: Colors.white,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w400)),
                  const Text('toque para detalhe',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: _muted, fontSize: 9.5)),
                ]),
          ),
        ),
      );

  void _abrirDetalheMetrica(
      BuildContext context, _MetricaEstatistica m) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black.withValues(alpha: .62),
      builder: (_) => _FolhaDetalheMetrica(metrica: m),
    );
  }

  Widget _bloco(String titulo, List<Widget> filhos,
          {IconData? icone, String? subtitulo}) =>
      Container(
        margin: const EdgeInsets.only(bottom: 16),
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: _card,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: _borda),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            if (icone != null) ...[
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: _principal.withValues(alpha: .16),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icone, color: _principal, size: 20),
              ),
              const SizedBox(width: 11),
            ],
            Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(titulo,
                        style: const TextStyle(
                            color: Colors.white,
                            fontSize: 17,
                            fontWeight: FontWeight.w700)),
                    if (subtitulo != null)
                      Text(subtitulo,
                          style:
                              const TextStyle(color: _muted, fontSize: 12)),
                  ]),
            ),
          ]),
          const SizedBox(height: 16),
          ...filhos,
        ]),
      );

  Widget _barra(double fracao) => TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: fracao.clamp(0.0, 1.0)),
          duration: const Duration(milliseconds: 650),
          curve: Curves.easeOutCubic,
          builder: (_, valor, __) => LinearProgressIndicator(
            value: valor,
            minHeight: 8,
            backgroundColor: Colors.white.withValues(alpha: .08),
            valueColor: const AlwaysStoppedAnimation(_principal),
            borderRadius: BorderRadius.circular(999),
          ),
        );

  Widget _linhaBarra(String rotulo, double fracao, String detalhe) => Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Expanded(
                child: Text(rotulo,
                    style: const TextStyle(
                        color: Colors.white, fontWeight: FontWeight.w400))),
            Text(detalhe,
                style: const TextStyle(color: _muted, fontSize: 12)),
          ]),
          const SizedBox(height: 7),
          _barra(fracao),
        ]),
      );
}

/// Metrica dos cards compactos: numero, rotulo curto da grade e
/// detalhe real que abre na folha animada ao tocar.
class _MetricaEstatistica {
  const _MetricaEstatistica({
    required this.chave,
    required this.rotulo,
    required this.rotuloCurto,
    required this.valor,
    this.sufixo = '',
    required this.icone,
    required this.cor,
    required this.explicacao,
    required this.linhas,
  });
  final String chave;
  final String rotulo;
  final String rotuloCurto;
  final double valor;
  final String sufixo;
  final IconData icone;
  final Color cor;
  final String explicacao;
  final List<(String, String)> linhas;
}

/// Folha de detalhe que sobe de baixo para cima com entrada
/// animada, numero contando e linhas de detalhe da metrica.
class _FolhaDetalheMetrica extends StatelessWidget {
  const _FolhaDetalheMetrica({required this.metrica});
  final _MetricaEstatistica metrica;

  @override
  Widget build(BuildContext context) {
    final m = metrica;
    return SafeArea(
      top: false,
      child: Align(
        alignment: Alignment.bottomCenter,
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: 1),
          duration: const Duration(milliseconds: 420),
          curve: Curves.easeOutCubic,
          builder: (_, v, filho) => Opacity(
            opacity: v.clamp(0.0, 1.0),
            child: Transform.translate(
              offset: Offset(0, 44 * (1 - v)),
              child: Transform.scale(
                scale: .97 + .03 * v,
                alignment: Alignment.bottomCenter,
                child: filho,
              ),
            ),
          ),
          child: Container(
            key: Key('estatisticas-folha-detalhe-${m.chave}'),
            constraints: const BoxConstraints(maxWidth: 560),
            margin: const EdgeInsets.fromLTRB(12, 0, 12, 12),
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 22),
            decoration: BoxDecoration(
              color: _card,
              borderRadius: BorderRadius.circular(28),
              border: Border.all(color: m.cor.withValues(alpha: .45)),
            ),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Container(
                width: 44,
                height: 5,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: .28),
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
              const SizedBox(height: 16),
              Row(children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: m.cor.withValues(alpha: .16),
                    borderRadius: BorderRadius.circular(15),
                  ),
                  child: Icon(m.icone, color: m.cor, size: 26),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(m.rotulo,
                            style: const TextStyle(
                                color: Colors.white,
                                fontSize: 19,
                                fontWeight: FontWeight.w700)),
                        Text(m.explicacao,
                            style: const TextStyle(
                                color: _muted, fontSize: 12.5, height: 1.3)),
                      ]),
                ),
                IconButton(
                  tooltip: 'Fechar',
                  key: const Key('estatisticas-folha-fechar'),
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close, color: Colors.white),
                ),
              ]),
              const SizedBox(height: 18),
              TweenAnimationBuilder<double>(
                tween: Tween(begin: 0, end: m.valor),
                duration: const Duration(milliseconds: 700),
                curve: Curves.easeOutCubic,
                builder: (_, atual, __) => Text(
                    '${atual.round()}${m.sufixo}',
                    style: TextStyle(
                        color: m.cor,
                        fontSize: 52,
                        height: 1,
                        fontWeight: FontWeight.w900)),
              ),
              if (m.sufixo == '%') ...[
                const SizedBox(height: 12),
                TweenAnimationBuilder<double>(
                    tween: Tween(begin: 0, end: m.valor / 100),
                    duration: const Duration(milliseconds: 700),
                    curve: Curves.easeOutCubic,
                    builder: (_, valor, __) => LinearProgressIndicator(
                      value: valor.clamp(0.0, 1.0),
                      minHeight: 10,
                      backgroundColor: Colors.white.withValues(alpha: .10),
                      valueColor: AlwaysStoppedAnimation(m.cor),
                      borderRadius: BorderRadius.circular(999),
                    ),
                ),
              ],
              const SizedBox(height: 18),
              for (final (rotulo, valor) in m.linhas)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Row(children: [
                    Expanded(
                      child: Text(rotulo,
                          style: const TextStyle(
                              color: _muted, fontWeight: FontWeight.w400)),
                    ),
                    Text(valor,
                        style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w400)),
                  ]),
                ),
            ]),
          ),
        ),
      ),
    );
  }
}

class _Vazio extends StatelessWidget {
  const _Vazio(this.texto);
  final String texto;
  @override
  Widget build(BuildContext context) => Text(texto,
      style: const TextStyle(color: _muted, fontSize: 13, height: 1.4));
}
