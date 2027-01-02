// Boletins convertidos com paridade total do VACATIO-APP:
// pages/BoletinsJuridicos.tsx, components/boletim/BoletimPlayer.tsx
// e lib/boletimMidia.ts. Painel com imagem à direita, sem card
// duplicado abaixo do toggle, música de fundo news-bg.mp3 com ducking
// (0.12 em norma / 0.18 em intro e outro, regra 641), swoosh.mp3 (0.60) e
// cortina com Brasão da República na troca de cena.
import 'dart:async';

import 'tema_estudos.dart' show BotaoVoltarEstudos;

import 'dart:convert';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:just_audio/just_audio.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

import 'auth_config.dart';
import 'boletim_progresso.dart';
import 'design_vacatio.dart'
    show
        BrilhoAmbiente,
        OndaPainelVacatio,
        SomenteVisivelEstudos,
        alturaPainelImagemEstudos,
        voltarEstudos;
import 'zoom_entrada_capa.dart';
import 'fase2_conta_local.dart';
import 'r2_compartilhado.dart';
import 'paginacao_postgrest.dart';
import 'registro_erros.dart';
import 'motion_estudo_estudos.dart';

const _principal = Color(0xFFE61942);
const _fundo = Color(0xFF181819);
const _muted = Color(0xFF9E9E9E);

// Mídia fixa dos boletins no R2 compartilhado (aplicativo-midias/boletins/).
const boletimR2Base = '$r2BaseCompartilhado/boletins';
const boletimLeiPadraoUrl = '$boletimR2Base/lei-padrao.webp';
const boletimCapaJuridicoUrl = '$boletimR2Base/capa-juridico.webp';
const boletimCapaNoticiasUrl = '$boletimR2Base/capa-noticias.webp';
const boletimSomFundoUrl = '$boletimR2Base/news-bg.mp3';

// Assets locais leves (swoosh.mp3 tem 33 KB e ainda não está no R2 compartilhado).
const boletimSwooshAsset = 'assets/audio/swoosh.mp3';
const boletimHeroJuridicoAsset =
    'assets/images/boletins/boletim-juridico-hero.jpg';
const boletimHeroNoticiasAsset = 'assets/images/boletins/boletim-noticias.webp';
const boletimBrasaoAsset = 'assets/images/brasao-republica.webp';

/// Animacao das imagens do boletim, regra 556, ordem de Wesley
/// em 2026-12-23 as 23:04: zoom lento Ken Burns na imagem da
/// cena e na capa de abertura, alternando aproximar e afastar
/// com deslocamento suave, sincronizado com a duracao da cena,
/// transicao de cena com crossfade e deslize leve, tudo fluido
/// e natural, sem piscar e sem travar a narracao. Reduzir
/// movimento para tudo, player pausado e fora da tela pausam.
const int boletimTransicaoCenaMs = 650;
const int boletimDeckZoomMs = 9000;

Duration duracaoKenBoletimCena(double duracaoS) {
  if (duracaoS <= 0) return const Duration(seconds: 12);
  return Duration(milliseconds: (duracaoS.clamp(8, 60) * 1000).round());
}

/// Cena par aproxima, cena impar afasta, sempre devagar.
double escalaKenBoletim({required int cena, required double t}) {
  final curva = Curves.easeInOut.transform(t.clamp(0, 1));
  return cena.isEven ? 1.04 + curva * 0.12 : 1.16 - curva * 0.12;
}

Alignment alinhamentoKenBoletim({required int cena, required double t}) {
  final curva = Curves.easeInOut.transform(t.clamp(0, 1));
  final de = switch (cena % 4) {
    0 => const Alignment(-0.35, -0.2),
    1 => const Alignment(0.35, -0.2),
    2 => const Alignment(0.35, 0.25),
    _ => const Alignment(-0.35, 0.25),
  };
  final para = Alignment(-de.x, -de.y);
  return Alignment.lerp(de, para, curva)!;
}

/// Capas de abertura proprias por tipo, pedido de Wesley em
/// 2026-12-23 as 21:43 e 21:44, emenda da regra 533: cena
/// desenhada da situacao, mesma serie e moldura, sem texto na
/// imagem para o titulo por cima nao brigar. Noticias e jornal
/// juridico com tribunal e manchetes, Concursos e pessoa
/// estudando com edital, vagas, relogio e prazo, Leis e Diario
/// Oficial sendo impresso com brasao uma vez so na pagina.
/// A mesma capa vai no topo da tela e na abertura do player.
/// Asset local para abrir na hora e copia no storage dos
/// boletins para thumbnail de abertura e conferencia.
const boletimCapaAberturaLeisAsset =
    'assets/images/boletins/capa-abertura-leis.webp';
const boletimCapaAberturaNoticiasAsset =
    'assets/images/boletins/capa-abertura-noticias.webp';
const boletimCapaAberturaConcursosAsset =
    'assets/images/boletins/capa-abertura-concursos.webp';
const boletimStorageBase =
    'https://api-estudos.direitoprime.com.br/storage/v1/object/public/boletins-thumbnails';
const boletimCapaAberturaLeisUrl =
    '$boletimStorageBase/capas-tipo/capa-abertura-leis.webp';
const boletimCapaAberturaNoticiasUrl =
    '$boletimStorageBase/capas-tipo/capa-abertura-noticias.webp';
const boletimCapaAberturaConcursosUrl =
    '$boletimStorageBase/capas-tipo/capa-abertura-concursos.webp';

String capaAberturaAssetBoletim(String tipo) =>
    switch (normalizarTipoBoletim(tipo)) {
      'noticias' => boletimCapaAberturaNoticiasAsset,
      'concursos' => boletimCapaAberturaConcursosAsset,
      _ => boletimCapaAberturaLeisAsset,
    };

String capaAberturaUrlBoletim(String tipo) =>
    switch (normalizarTipoBoletim(tipo)) {
      'noticias' => boletimCapaAberturaNoticiasUrl,
      'concursos' => boletimCapaAberturaConcursosUrl,
      _ => boletimCapaAberturaLeisUrl,
    };

/// Faixa de datas e filtro da tela, desenho de Wesley em
/// 2026-12-23 as 21:45 substituindo o desenho anterior: datas
/// rolando de lado em cima, hoje selecionado por padrao,
/// alternancia Todos, Leis, Noticias e Concursos abaixo.
/// Puro para teste: data recente sempre comeca pela
/// esquerda, hoje primeiro, depois ontem e anteriores,
/// regra 549, sem repetir.
List<String> datasFaixaBoletins({
  required String hojeIso,
  required Set<String> datasComBoletim,
  int dias = 14,
}) {
  final hoje = DateTime.tryParse('${hojeIso}T12:00:00') ?? DateTime.now();
  final conjunto = <String>{
    for (var i = dias - 1; i >= 0; i--)
      _isoData(hoje.subtract(Duration(days: i))),
    ...datasComBoletim.where((d) => d.compareTo(hojeIso) <= 0),
  };
  return conjunto.toList()..sort((a, b) => b.compareTo(a));
}

String _isoData(DateTime d) =>
    '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

/// Tipos que faltam no dia escolhido, para o estado honesto
/// com o horario em que cada um sai, sem misturar outro dia.
List<String> tiposFaltandoNoDiaBoletins({
  required Set<String> tiposPresentes,
  required String filtro,
}) {
  final alvo = filtro == 'todos' ? tiposBoletimEstudos : [filtro];
  return alvo.where((t) => !tiposPresentes.contains(t)).toList();
}

/// Fundo de noticiário do Vacatio (feed-hero-noticias), usado na capa
/// e atrás das cenas do boletim de notícias.
const boletimFundoNoticiarioAsset =
    'assets/images/boletins/fundo-noticiario.webp';
const boletimLaranja = Color(0xFFF97316);

/// Boletins separados em 3 tipos, ordem de Wesley em 2026-12-23,
/// regra 533: Leis (tipo juridico no banco), Noticias e Concursos.
/// O tipo vem do banco, nunca do titulo do boletim.
const tiposBoletimEstudos = ['juridico', 'noticias', 'concursos'];

String normalizarTipoBoletim(String? tipo) => switch (tipo?.trim()) {
  'noticias' => 'noticias',
  'concursos' => 'concursos',
  _ => 'juridico',
};

Color corBoletimPorTipo(String tipo) => switch (normalizarTipoBoletim(tipo)) {
  'noticias' => const Color(0xFFC2410C),
  'concursos' => const Color(0xFF2563EB),
  _ => const Color(0xFFB45309),
};

String nomeBoletimPorTipo(String tipo) => switch (normalizarTipoBoletim(tipo)) {
  'noticias' => 'Boletim de Notícias',
  'concursos' => 'Boletim de Concursos',
  _ => 'Boletim de Leis',
};

String seloBoletimPorTipo(String tipo) =>
    nomeBoletimPorTipo(tipo).toUpperCase();

String rotuloContagemBoletim(String tipo, int total) =>
    switch (normalizarTipoBoletim(tipo)) {
      'noticias' => total == 1 ? '1 notícia' : '$total notícias',
      'concursos' => total == 1 ? '1 concurso' : '$total concursos',
      _ => total == 1 ? '1 norma' : '$total normas',
    };

String rotuloProximaCenaBoletim(String tipo) =>
    switch (normalizarTipoBoletim(tipo)) {
      'noticias' => 'PRÓXIMA NOTÍCIA',
      'concursos' => 'PRÓXIMO CONCURSO',
      _ => 'PRÓXIMA LEI',
    };

/// Horarios fixos dos boletins, pedido de Wesley em 2026-12-23
/// as 21:23, emenda da regra 533: Leis todo dia as 9h, Concursos
/// as 20h e Noticias as 21h, horario de Brasilia. A tela mostra
/// os 3 no alternador, o da aba aberta no selo do painel e o do
/// proximo boletim no estado vazio. Regra 549: alternancia
/// sem horario, tag so no painel do tipo ou no card.
String horarioBoletimPorTipo(String tipo) =>
    switch (normalizarTipoBoletim(tipo)) {
      'noticias' => '21h',
      'concursos' => '20h',
      _ => '9h',
    };

String seloHorarioBoletimPorTipo(String tipo) =>
    'Todo dia às ${horarioBoletimPorTipo(tipo)}, horário de Brasília';

String textoProximoBoletimPorTipo(String tipo) =>
    'O próximo ${nomeBoletimPorTipo(tipo)} chega todo dia às '
    '${horarioBoletimPorTipo(tipo)}, horário de Brasília.';

/// Capa do cartao do boletim, emenda da regra 533 de Wesley em
/// 2026-12-23 as 21:22: a capa e a imagem da primeira cena de
/// conteudo, kind norma, com http. Noticias mostra a primeira
/// noticia, Concursos a primeira noticia de concursos e Leis a
/// primeira norma, nunca o cartao generico cortado do thumbnail,
/// que hoje e o cartao de abertura com texto cortado. Thumbnail
/// so entra de reserva se nenhuma cena tiver imagem, e a capa
/// generica so como ultimo reserva.
String capaCartaoBoletim({
  required List<BoletimCena> cenas,
  required String thumbnail,
  required String tipo,
}) =>
    cenas
        .where((c) => c.kind == 'norma' && c.imagem.startsWith('http'))
        .map((c) => c.imagem)
        .firstOrNull ??
    (thumbnail.startsWith('http')
        ? thumbnail
        : (normalizarTipoBoletim(tipo) == 'noticias'
              ? boletimCapaNoticiasUrl
              : boletimCapaJuridicoUrl));

// Configurações de áudio idênticas ao BoletimPlayer.tsx do VACATIO-APP.
const boletimVolumeFundoNorma = 0.12;
const boletimVolumeFundoIntroOutro = 0.18;
const boletimVolumeSwoosh = 0.60;

/// Volume da trilha de fundo (news-bg.mp3) conforme o tipo de cena.
double volumeFundoBoletimPorKind(String kind) =>
    kind == 'norma' ? boletimVolumeFundoNorma : boletimVolumeFundoIntroOutro;

String _txt(Object? v) => v?.toString().trim() ?? '';

Color _corHex(String hex, {Color fallback = const Color(0xFF3B82F6)}) {
  final limpo = hex.replaceAll('#', '').trim();
  if (limpo.length == 6) {
    final parsed = int.tryParse('FF$limpo', radix: 16);
    if (parsed != null) return Color(parsed);
  }
  return fallback;
}

String? _hostBonito(String url) {
  if (!url.startsWith('http')) return null;
  final uri = Uri.tryParse(url);
  final host = uri?.host.replaceFirst(RegExp(r'^www\.'), '') ?? '';
  final base = host.split('.').first;
  if (base.isEmpty) return null;
  return base[0].toUpperCase() + base.substring(1);
}

String _formatarDataCurtaPtBr(String dataRef) {
  final dt = DateTime.tryParse('${dataRef}T12:00:00');
  if (dt == null) return dataRef;
  const dias = ['seg', 'ter', 'qua', 'qui', 'sex', 'sáb', 'dom'];
  const meses = [
    'jan',
    'fev',
    'mar',
    'abr',
    'mai',
    'jun',
    'jul',
    'ago',
    'set',
    'out',
    'nov',
    'dez',
  ];
  return '${dias[dt.weekday - 1]}, ${dt.day.toString().padLeft(2, '0')} de ${meses[dt.month - 1]}';
}

String formatarDataLongaBoletim(String dataRef) {
  final dt = DateTime.tryParse('${dataRef}T12:00:00') ?? DateTime.now();
  const meses = [
    'janeiro',
    'fevereiro',
    'março',
    'abril',
    'maio',
    'junho',
    'julho',
    'agosto',
    'setembro',
    'outubro',
    'novembro',
    'dezembro',
  ];
  return '${dt.day.toString().padLeft(2, '0')} de ${meses[dt.month - 1]} de ${dt.year}';
}

String _hojeBrtIso() {
  final brt = DateTime.now().toUtc().subtract(const Duration(hours: 3));
  final m = brt.month.toString().padLeft(2, '0');
  final d = brt.day.toString().padLeft(2, '0');
  return '${brt.year}-$m-$d';
}

bool _erroTabelaAusente(Object erro) {
  final msg = erro.toString();
  return msg.contains('PGRST205') ||
      msg.contains('Could not find the table') ||
      msg.contains('42P01');
}

class BoletimCena {
  const BoletimCena({
    required this.kind,
    required this.tipo,
    required this.tipoLabel,
    required this.titulo,
    required this.texto,
    required this.audio,
    required this.imagem,
    required this.corHex,
    required this.duracaoS,
    required this.fonte,
    this.creditoAutor = '',
    this.creditoLicenca = '',
  });

  final String kind; // 'intro' | 'norma' | 'outro'
  final String tipo;
  final String tipoLabel;
  final String titulo;
  final String texto;
  final String audio;
  final String imagem;
  final String corHex;
  final double duracaoS;
  final String fonte;
  final String creditoAutor;
  final String creditoLicenca;

  factory BoletimCena.fromJson(Map<String, dynamic> j) {
    final kindRaw = _txt(j['kind']);
    final kind =
        (kindRaw == 'intro' || kindRaw == 'outro' || kindRaw == 'norma')
        ? kindRaw
        : 'norma';
    final credito = j['imagem_credito'] is Map
        ? (j['imagem_credito'] as Map).cast<String, dynamic>()
        : const <String, dynamic>{};
    final audioBruto = _txt(j['audio_url']);
    final imagemBruta = _txt(j['imagem_url']);
    return BoletimCena(
      kind: kind,
      tipo: _txt(j['tipo']).isEmpty ? 'generico' : _txt(j['tipo']),
      tipoLabel: _txt(j['tipo_label']).isEmpty
          ? _txt(j['tipo'])
          : _txt(j['tipo_label']),
      titulo: _txt(j['titulo']),
      texto: _txt(j['texto']),
      audio: audioBruto.isEmpty ? '' : normalizarUrlR2Compartilhado(audioBruto),
      imagem: imagemBruta.isEmpty
          ? ''
          : normalizarUrlR2Compartilhado(imagemBruta),
      corHex: _txt(j['cor_hex']).isEmpty ? '#3B82F6' : _txt(j['cor_hex']),
      duracaoS: (j['duracao_s'] as num?)?.toDouble() ?? 8.0,
      fonte: _txt(j['url_fonte']),
      creditoAutor: _txt(credito['autor']),
      creditoLicenca: _txt(credito['licenca']),
    );
  }

  Map<String, dynamic> toJson() => {
    'kind': kind,
    'tipo': tipo,
    'tipo_label': tipoLabel,
    'titulo': titulo,
    'texto': texto,
    'audio_url': audio,
    'imagem_url': imagem,
    'cor_hex': corHex,
    'duracao_s': duracaoS,
    'url_fonte': fonte,
    if (creditoAutor.isNotEmpty || creditoLicenca.isNotEmpty)
      'imagem_credito': {'autor': creditoAutor, 'licenca': creditoLicenca},
  };
}

class _Boletim {
  const _Boletim({
    required this.id,
    required this.dataRef,
    required this.titulo,
    required this.subtitulo,
    required this.status,
    required this.duracao,
    required this.thumbnail,
    required this.cenas,
    this.tipo = 'juridico',
    this.youtubeUrl = '',
    this.somentePreview = false,
  });

  final Object? id;
  final String dataRef;
  final String titulo;
  final String subtitulo;
  final String status;
  final int duracao;
  final String thumbnail;
  final List<BoletimCena> cenas;

  /// Tipo real do banco: juridico (Leis), noticias ou concursos.
  final String tipo;
  final String youtubeUrl;
  final bool somentePreview;

  bool get semLeis => status == 'sem_leis';

  factory _Boletim.fromJson(
    Map<String, dynamic> j, {
    String tipoPadrao = 'juridico',
  }) {
    final thumbBruta = _txt(j['thumbnail_url']);
    return _Boletim(
      id: j['id'],
      tipo: normalizarTipoBoletim(
        _txt(j['tipo']).isEmpty ? tipoPadrao : _txt(j['tipo']),
      ),
      dataRef: _txt(j['data_ref']),
      titulo: _txt(j['titulo']),
      subtitulo: _txt(j['subtitulo']),
      status: _txt(j['status']).isEmpty ? 'pronto' : _txt(j['status']),
      duracao: (j['duracao_s'] as num?)?.toInt() ?? 0,
      thumbnail: thumbBruta.isEmpty
          ? ''
          : normalizarUrlR2Compartilhado(thumbBruta),
      youtubeUrl: _txt(j['youtube_url']),
      cenas: ((j['roteiro_json'] as List?) ?? [])
          .whereType<Map>()
          .map((c) => BoletimCena.fromJson(c.cast<String, dynamic>()))
          .toList(),
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'tipo': tipo,
    'data_ref': dataRef,
    'titulo': titulo,
    'subtitulo': subtitulo,
    'status': status,
    'duracao_s': duracao,
    'thumbnail_url': thumbnail,
    'youtube_url': youtubeUrl,
    'roteiro_json': cenas.map((c) => c.toJson()).toList(),
  };
}

class _ComentarioBoletim {
  const _ComentarioBoletim({
    required this.id,
    required this.autorNome,
    required this.texto,
    required this.criadoEm,
  });

  final String id;
  final String autorNome;
  final String texto;
  final String criadoEm;

  factory _ComentarioBoletim.fromJson(Map<String, dynamic> j) =>
      _ComentarioBoletim(
        id: _txt(j['id']),
        autorNome: _txt(j['autor_nome']).isEmpty
            ? 'Usuário'
            : _txt(j['autor_nome']),
        texto: _txt(j['texto']),
        criadoEm: _txt(j['created_at']),
      );
}

class TelaBoletins extends StatefulWidget {
  const TelaBoletins({
    super.key,
    this.tipoInicial,
    this.boletimIdInicial,
    this.cenaInicial,
  });

  /// Deep link /boletins-noticias e /boletins-concursos abre já
  /// no tipo certo. Sem tipo, abre em Leis.
  final String? tipoInicial;

  /// Deep link /boletins/:id, /boletins-noticias/:id e
  /// /boletins-concursos/:id.
  final String? boletimIdInicial;
  final int? cenaInicial;

  @override
  State<TelaBoletins> createState() => _TelaBoletinsState();
}

class _TelaBoletinsState extends State<TelaBoletins>
    with WidgetsBindingObserver {
  // Desenho de Wesley em 2026-12-23 as 21:45: Todos e o padrao
  // mostrando os boletins da data escolhida. Deep link de tipo
  // abre ja filtrado naquele tipo.
  late String _tipo = widget.tipoInicial == null
      ? 'todos'
      : normalizarTipoBoletim(widget.tipoInicial);
  late String _dataSelecionada = _hojeBrtIso();
  List<_Boletim> _itens = [];
  Map<String, ProgressoBoletim> _progresso = {};
  bool _carregando = true;
  bool _erroCarregar = false;
  bool _tabelaAusente = false;
  bool _abriuInicial = false;

  bool get _todos => _tipo == 'todos';
  String get _tipoCapa => _todos ? 'noticias' : _tipo;
  Color get _cor => corBoletimPorTipo(_tipoCapa);
  String get _subtitulo => switch (_tipo) {
    'noticias' => 'As manchetes que importam, todo dia',
    'concursos' => 'Editais e vagas que importam, todo dia',
    'juridico' => 'Seu vídeo diário de direito',
    _ => 'Leis, concursos e notícias do dia',
  };

  List<_Boletim> get _itensDoDia =>
      _itens
          .where(
            (b) => b.dataRef == _dataSelecionada && (_todos || b.tipo == _tipo),
          )
          .toList()
        ..sort(
          (a, b) => tiposBoletimEstudos
              .indexOf(a.tipo)
              .compareTo(tiposBoletimEstudos.indexOf(b.tipo)),
        );

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _carregar();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Igual ao visibilitychange/focus do BoletinsJuridicos.tsx do VACATIO-APP.
    if (state == AppLifecycleState.resumed) {
      unawaited(_carregar());
    }
  }

  Future<void> _carregar({bool forcar = false}) async {
    unawaited(
      progressoBoletinsEstudos().then((p) {
        if (mounted) setState(() => _progresso = p);
      }),
    );
    const tipoAtual = 'todos';
    if (mounted && _itens.isEmpty) {
      setState(() {
        _carregando = true;
        _erroCarregar = false;
      });
    }
    final chave = 'boletins_snapshot_v2_todos';
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(chave);
      if (raw != null && raw.isNotEmpty && mounted) {
        setState(() {
          _itens = (jsonDecode(raw) as List)
              .whereType<Map>()
              .map(
                (e) => _Boletim.fromJson(
                  e.cast<String, dynamic>(),
                  tipoPadrao: 'juridico',
                ),
              )
              .toList();
          _carregando = false;
        });
        _abrirInicialSeAchou();
      }
      // Snapshot com prazo de 30 minutos: retomar o aplicativo
      // nao baixa os 90 boletins com roteiro integral de novo.
      // Puxar para atualizar forca a revalidacao.
      final em = prefs.getInt('${chave}_em');
      if (!forcar &&
          _itens.isNotEmpty &&
          em != null &&
          DateTime.now().difference(
                  DateTime.fromMillisecondsSinceEpoch(em)) <
              const Duration(minutes: 30)) {
        if (mounted) setState(() => _carregando = false);
        return;
      }
    } catch (erro, stack) {
      registrarErroEstudos(erro, stack, 'boletins_cache_$tipoAtual');
    }

    if (supabaseAnonKeyVacatio.isEmpty) {
      if (mounted) {
        setState(() => _carregando = false);
      }
      return;
    }

    try {
      final data = await Supabase.instance.client
          .from('boletins_juridicos')
          .select(
            'id,tipo,data_ref,titulo,subtitulo,status,duracao_s,roteiro_json,youtube_url,thumbnail_url,created_at',
          )
          .inFilter('status', ['pronto', 'sem_leis'])
          .order('data_ref', ascending: false)
          .limit(90)
          .timeout(const Duration(seconds: 12));
      final itens = (data as List)
          .whereType<Map>()
          .map(
            (e) => _Boletim.fromJson(
              e.cast<String, dynamic>(),
              tipoPadrao: 'juridico',
            ),
          )
          .where(
            (b) => b.titulo.isNotEmpty && (!b.semLeis || b.tipo == 'juridico'),
          )
          .toList();
      final prefs = await SharedPreferences.getInstance();
      if (itens.isNotEmpty) {
        await prefs.setString(
          chave,
          jsonEncode(itens.map((b) => b.toJson()).toList()),
        );
        await prefs.setInt(
            '${chave}_em', DateTime.now().millisecondsSinceEpoch);
      } else {
        await prefs.remove(chave);
      }
      if (mounted) {
        setState(() {
          _itens = itens;
          _carregando = false;
          _tabelaAusente = false;
          _erroCarregar = false;
        });
        _abrirInicialSeAchou();
      }
    } catch (erro, stack) {
      registrarErroEstudos(erro, stack, 'boletins_carregar_$tipoAtual');
      if (_erroTabelaAusente(erro)) {
        // Quando boletins_juridicos ainda não foi criada na VPS,
        // montamos um preview honesto com as notícias reais existentes
        // em noticias_juridicas (sem inventar leis nem gastar TTS pago).
        final fallback = await _carregarPreviewNoticiasReais('noticias');
        if (mounted) {
          setState(() {
            _tabelaAusente = true;
            _itens = fallback;
            _carregando = false;
            _erroCarregar = false;
          });
        }
        return;
      }
      if (mounted) {
        setState(() {
          _carregando = false;
          _erroCarregar = _itens.isEmpty;
        });
      }
    }
  }

  Future<List<_Boletim>> _carregarPreviewNoticiasReais(String tipoAtual) async {
    final dataRef = _hojeBrtIso();
    if (tipoAtual == 'concursos') {
      // Sem tabela ou sem boletim de concursos ainda: vazio honesto,
      // nunca manchete de noticia disfarcada de concurso.
      return const [];
    }
    if (tipoAtual == 'juridico') {
      // Sem resenha_diaria na VPS e sem inventar leis falsas: estado honesto.
      return [
        _Boletim(
          id: 'sem-leis-$dataRef',
          tipo: 'juridico',
          dataRef: dataRef,
          titulo: 'Boletim de Leis, ${_formatarDataCurtaPtBr(dataRef)}',
          subtitulo:
              'Aguardando carga oficial de leis (resenha_diaria) na base',
          status: 'sem_leis',
          duracao: 0,
          thumbnail: '',
          cenas: const [],
          somentePreview: true,
        ),
      ];
    }
    try {
      final rows = await Supabase.instance.client
          .from('noticias_juridicas')
          .select('id,titulo,resumo,link,imagem_url,fonte,data_publicacao')
          .not('titulo', 'is', null)
          .order('data_publicacao', ascending: false)
          .limit(10)
          .timeout(const Duration(seconds: 12));
      final lista = (rows as List)
          .whereType<Map>()
          .map((m) => m.cast<String, dynamic>())
          .where((m) => _txt(m['titulo']).length > 10)
          .toList();
      if (lista.isEmpty) return const [];

      final cenas = <BoletimCena>[
        BoletimCena(
          kind: 'intro',
          tipo: 'noticia',
          tipoLabel: 'Boletim',
          titulo: 'Boletim de Notícias',
          texto:
              'Boa noite. As ${lista.length} manchetes jurídicas mais recentes da base para você conferir agora. Modo prévia sem narração, com trilha de jornal.',
          audio: '',
          imagem: boletimCapaNoticiasUrl,
          corHex: '#DC2626',
          duracaoS: 8,
          fonte: '',
        ),
        for (final n in lista)
          BoletimCena(
            kind: 'norma',
            tipo: 'noticia',
            tipoLabel: 'Notícia',
            titulo: _txt(n['titulo']),
            texto: _txt(n['resumo']).isEmpty
                ? _txt(n['titulo'])
                : _txt(n['resumo']),
            audio: '',
            imagem: _txt(n['imagem_url']).startsWith('http')
                ? _txt(n['imagem_url'])
                : boletimCapaNoticiasUrl,
            corHex: '#DC2626',
            duracaoS: 10,
            fonte: _txt(n['link']),
          ),
        const BoletimCena(
          kind: 'outro',
          tipo: 'noticia',
          tipoLabel: 'Encerramento',
          titulo: 'Encerramento',
          texto: 'É isso por hoje. Toque em qualquer fonte para ler a matéria completa.',
          audio: '',
          imagem: boletimCapaNoticiasUrl,
          corHex: '#DC2626',
          duracaoS: 6,
          fonte: '',
        ),
      ];
      final durTotal = cenas
          .fold<double>(0, (acc, c) => acc + c.duracaoS)
          .round();
      return [
        _Boletim(
          id: 'preview-noticias-$dataRef',
          tipo: 'noticias',
          dataRef: dataRef,
          titulo: 'Boletim de Notícias, prévia do dia',
          subtitulo:
              '${lista.length} manchetes reais, texto e trilha de jornal, sem narração',
          status: 'pronto',
          duracao: durTotal,
          thumbnail: '',
          cenas: cenas,
          somentePreview: true,
        ),
      ];
    } catch (erro, stack) {
      registrarErroEstudos(erro, stack, 'boletins_preview_noticias');
      return const [];
    }
  }

  void _abrirInicialSeAchou() {
    final id = widget.boletimIdInicial;
    if (id == null || id.isEmpty || _abriuInicial) return;
    for (final b in _itens) {
      if ('${b.id}' == id && !b.semLeis) {
        _abriuInicial = true;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _abrir(b, cena: widget.cenaInicial, entradaEspaconave: true);
        });
        return;
      }
    }
  }

  void _abrir(
    _Boletim b, {
    int? cena,
    bool entradaEspaconave = false,
  }) {
    if (b.semLeis) return;
    // Player tela toda ate em cima, regra 533. Vindo do card
    // flutuante, deck pousa no player em 420 ms, total 720 ms
    // com o lancamento do card, regra 549. Reduzir movimento
    // abre seco. Swoosh discreto ja toca na cena do player.
    final semMovimento = MediaQuery.disableAnimationsOf(context);
    Navigator.of(context)
        .push(
          PageRouteBuilder<void>(
            fullscreenDialog: true,
            transitionDuration: entradaEspaconave && !semMovimento
                ? const Duration(milliseconds: 420)
                : const Duration(milliseconds: 300),
            reverseTransitionDuration: const Duration(milliseconds: 260),
            pageBuilder: (_, _, _) => Scaffold(
              backgroundColor: const Color(0xFF181819),
              body: _PlayerBoletim(
                b,
                progressoInicial: _progresso['${b.id}'],
                cenaInicial: cena,
              ),
            ),
            transitionsBuilder: (_, animacao, _, filho) {
              if (semMovimento) return filho;
              final curva = CurvedAnimation(
                parent: animacao,
                curve: Curves.easeOutCubic,
              );
              return FadeTransition(
                opacity: curva,
                child: SlideTransition(
                  position: Tween(
                    begin: const Offset(0, .07),
                    end: Offset.zero,
                  ).animate(curva),
                  child: ScaleTransition(
                    scale: Tween(begin: .94, end: 1.0).animate(curva),
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        filho,
                        IgnorePointer(
                          child: AnimatedBuilder(
                            animation: curva,
                            builder: (_, _) => DecoratedBox(
                              key: const Key('boletim-entrada-luz'),
                              decoration: BoxDecoration(
                                gradient: RadialGradient(
                                  colors: [
                                    Colors.white.withValues(
                                      alpha: .28 * (1 - curva.value),
                                    ),
                                    Colors.transparent,
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        )
        .then((_) async {
          final p = await progressoBoletinsEstudos();
          if (mounted) setState(() => _progresso = p);
        });
  }

  Widget _buildPainelSuperior(
    BuildContext context,
    bool desktop,
    double margem,
  ) {
    final altura = alturaPainelImagemEstudos(context);
    final topoSeguro = desktop ? 0.0 : MediaQuery.paddingOf(context).top;
    // Capa propria por tipo, regra 533 emenda 21:44: cena
    // desenhada da situacao, nunca fundo generico com icones
    // soltos. Todos usa a capa geral do jornal juridico.
    final String assetHero = capaAberturaAssetBoletim(_tipoCapa);
    final corClaraTipo = switch (_tipoCapa) {
      'noticias' => const Color(0xFFFB923C),
      'concursos' => const Color(0xFF7DD3FC),
      _ => const Color(0xFFFBBF24),
    };
    final fundoEscuro = Color.lerp(_cor, Colors.black, 0.72)!;

    return ClipRRect(
      borderRadius: const BorderRadius.vertical(bottom: Radius.circular(32)),
      child: Container(
        height: altura,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
            colors: [_cor, Color.lerp(_cor, Colors.black, 0.52)!, fundoEscuro],
            stops: const [0.0, 0.52, 1.0],
          ),
        ),
        child: Stack(
          fit: StackFit.expand,
          children: [
            // Capa impactante de tela cheia, padrão Tutoriais: imagem
            // inteira com zoom de entrada, brilho laranja surgindo de
            // baixo e onda laranja na base.
            Positioned.fill(
              child: ZoomEntradaCapa(
                alinhamento: Alignment.centerRight,
                child: Image.asset(
                  assetHero,
                  key: const Key('boletins-capa-hero'),
                  // Decodifica perto do tamanho da tela, com folga
                  // para o zoom de entrada, nao no tamanho
                  // integral do arquivo.
                  cacheWidth: (MediaQuery.sizeOf(context).width *
                          MediaQuery.devicePixelRatioOf(context) *
                          1.2)
                      .round()
                      .clamp(720, 1920),
                  fit: BoxFit.cover,
                  alignment: Alignment.centerRight,
                  gaplessPlayback: true,
                  errorBuilder: (_, __, ___) => const DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topRight,
                        end: Alignment.bottomLeft,
                        colors: [
                          Color(0xFFF97316),
                          Color(0xFF7C2D12),
                          Color(0xFF1A0E05),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.centerLeft,
                    end: Alignment.centerRight,
                    colors: [
                      Colors.black.withValues(alpha: 0.62),
                      Colors.black.withValues(alpha: 0.25),
                      Colors.transparent,
                    ],
                    stops: const [0.0, 0.55, 1.0],
                  ),
                ),
              ),
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              height: altura * .52,
              child: DecoratedBox(
                key: const Key('boletins-capa-efeito-laranja-embaixo'),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.transparent,
                      _cor.withValues(alpha: 0.18),
                      _cor.withValues(alpha: 0.40),
                      Color.lerp(_cor, Colors.black, 0.88)!,
                    ],
                    stops: const [0, .38, .72, 1],
                  ),
                ),
              ),
            ),
            Positioned.fill(
              child: BrilhoAmbiente(
                corDestaque: corClaraTipo,
                veuLeitura: true,
                protegerTituloEsquerda: true,
              ),
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: OndaPainelVacatio(
                key: const Key('boletins-painel-onda'),
                cor: _cor,
                corClara: corClaraTipo,
              ),
            ),
            Padding(
              padding: EdgeInsets.fromLTRB(margem, topoSeguro + 16, margem, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  BotaoVoltarEstudos(onPressed: () => voltarEstudos(context)),
                  const Spacer(),
                  ConstrainedBox(
                    constraints: BoxConstraints(maxWidth: desktop ? 460 : 230),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Boletins',
                          maxLines: 1,
                          style: TextStyle(
                            fontFamily: 'PlayfairDisplay',
                            fontSize: desktop ? 32 : 28,
                            fontWeight: FontWeight.w400,
                            color: Colors.white,
                            height: 1.02,
                          ),
                        ),
                        Text(
                          switch (_tipo) {
                            'noticias' => 'de Notícias',
                            'concursos' => 'de Concursos',
                            'juridico' => 'de Leis',
                            _ => 'do dia',
                          },
                          maxLines: 1,
                          style: TextStyle(
                            fontFamily: 'PlayfairDisplay',
                            fontStyle: FontStyle.italic,
                            fontSize: desktop ? 34 : 30,
                            fontWeight: FontWeight.w400,
                            color: corClaraTipo,
                            height: 1.02,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          _subtitulo,
                          maxLines: 2,
                          style: TextStyle(
                            fontFamily: 'PlayfairDisplay',
                            fontStyle: FontStyle.italic,
                            fontSize: 13.5,
                            color: Colors.white.withValues(alpha: 0.92),
                          ),
                        ),
                        if (!_todos) ...[
                          const SizedBox(height: 8),
                          Container(
                            key: const Key('boletins-selo-horario'),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.35),
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(
                              color: corClaraTipo.withValues(alpha: 0.65),
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.schedule_outlined,
                                size: 13,
                                color: corClaraTipo,
                              ),
                              const SizedBox(width: 5),
                              Flexible(
                                child: Text(
                                  seloHorarioBoletimPorTipo(_tipo),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w400,
                                    color: Colors.white,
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
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildToggle() {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: const Color(0xFF2E3036),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: Colors.white.withValues(alpha: 0.10)),
      ),
      child: Row(
        children: [
          for (final t in const [
            ('todos', 'Todos', Icons.grid_view_rounded),
            ('juridico', 'Leis', Icons.balance_outlined),
            ('noticias', 'Notícias', Icons.newspaper_outlined),
            ('concursos', 'Concursos', Icons.school_outlined),
          ])
            Expanded(
              child: GestureDetector(
                key: Key('boletins-toggle-${t.$1}'),
                onTap: () {
                  if (_tipo == t.$1) return;
                  setState(() => _tipo = t.$1);
                },
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 250),
                  padding: const EdgeInsets.symmetric(vertical: 11),
                  decoration: BoxDecoration(
                    color: _tipo == t.$1
                        ? (t.$1 == 'todos'
                              ? const Color(0xFF374151)
                              : corBoletimPorTipo(t.$1))
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        t.$3,
                        size: 16,
                        color: _tipo == t.$1 ? Colors.white : _muted,
                      ),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          t.$2,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w400,
                            color: _tipo == t.$1 ? Colors.white : _muted,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildCartaoBoletim(_Boletim b) {
    if (b.semLeis) {
      return Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: const Color(0xFF2E3036).withValues(alpha: 0.65),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
        ),
        child: Row(
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.06),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(
                Icons.nights_stay_outlined,
                color: _muted,
                size: 28,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (b.dataRef.isNotEmpty)
                    Text(
                      _formatarDataCurtaPtBr(b.dataRef).toUpperCase(),
                      style: const TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 1.1,
                        color: _muted,
                      ),
                    ),
                  const SizedBox(height: 4),
                  Container(
                    key: Key('boletim-tag-horario-${b.id}'),
                    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                    decoration: BoxDecoration(
                      color: corBoletimPorTipo(b.tipo).withValues(alpha: 0.22),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      'Leis às ${horarioBoletimPorTipo(b.tipo)}',
                      style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w400, color: Colors.white),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    b.titulo,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w400,
                      color: Color(0xFFD4D4D8),
                    ),
                  ),
                  if (b.subtitulo.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      b.subtitulo,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12,
                        fontStyle: FontStyle.italic,
                        color: _muted,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      );
    }

    final corTipo = corBoletimPorTipo(b.tipo);
    final progresso = _progresso['${b.id}'];
    final visto = progresso?.completo ?? false;
    final retomar =
        !visto &&
        progresso != null &&
        progresso.cenaAtual > 0 &&
        progresso.cenasConcluidas.isNotEmpty;
    final totalItens = b.cenas.where((c) => c.kind == 'norma').length;
    // Capa igual a primeira noticia ou primeira norma, regra 533:
    // thumbnail generico cortado nunca passa na frente da cena.
    final cover = capaCartaoBoletim(
      cenas: b.cenas,
      thumbnail: b.thumbnail,
      tipo: b.tipo,
    );
    final corCapa = _corHex(
      b.cenas
              .where((c) => c.kind == 'norma')
              .map((c) => c.corHex)
              .firstOrNull ??
          '',
      fallback: corTipo,
    );

    return GestureDetector(
      onTap: () => _abrir(b),
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: const Color(0xFF2E3036),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
        ),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: SizedBox(
                width: 84,
                height: 72,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    Image.network(
                      cover,
                      cacheWidth: 276,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => Image.asset(
                        capaAberturaAssetBoletim(b.tipo),
                        cacheWidth: 276,
                        fit: BoxFit.cover,
                      ),
                    ),
                    DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [
                            corCapa.withValues(alpha: 0.35),
                            Colors.transparent,
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        nomeBoletimPorTipo(b.tipo).toUpperCase(),
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 1.0,
                          color: corTipo,
                        ),
                      ),
                      Container(
                        key: Key('boletim-tag-horario-${b.id}'),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: corTipo.withValues(alpha: 0.22),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          'às ${horarioBoletimPorTipo(b.tipo)}',
                          style: const TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w400,
                            color: Colors.white,
                          ),
                        ),
                      ),
                      if (visto)
                        Container(
                          key: Key('boletim-selo-visto-${b.id}'),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFF14532D),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.check_circle,
                                size: 12,
                                color: Color(0xFF4ADE80),
                              ),
                              SizedBox(width: 3),
                              Text(
                                'Visto',
                                style: TextStyle(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w400,
                                  color: Color(0xFFBBF7D0),
                                ),
                              ),
                            ],
                          ),
                        )
                      else if (retomar)
                        Container(
                          key: Key('boletim-selo-retomar-${b.id}'),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: corTipo.withValues(alpha: 0.22),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            'Continuar da cena ${progresso.cenaAtual + 1}',
                            style: const TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w400,
                              color: Colors.white,
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    b.titulo,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w400,
                      height: 1.25,
                      color: Colors.white,
                    ),
                  ),
                  if (b.subtitulo.isNotEmpty) ...[
                    const SizedBox(height: 3),
                    Text(
                      b.subtitulo,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12.5,
                        height: 1.35,
                        color: _muted,
                      ),
                    ),
                  ],
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      const Icon(Icons.schedule, size: 13.5, color: _muted),
                      const SizedBox(width: 4),
                      Flexible(
                        child: Text(
                          '${(b.duracao / 60).ceil()} min · ${b.cenas.length} cenas · ${rotuloContagemBoletim(b.tipo, totalItens)}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 11.5, color: _muted),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(shape: BoxShape.circle, color: corTipo),
              child: const Icon(
                Icons.play_arrow,
                color: Colors.white,
                size: 24,
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Faixa de datas rolando de lado, desenho de Wesley em
  /// 2026-12-23 as 21:45: hoje marcado e selecionado por
  /// padrao, ponto no dia com boletim pronto, tocar mostra
  /// aquele dia sem misturar outro.
  Widget _buildFaixaDatas() {
    final hoje = _hojeBrtIso();
    final comBoletim = _itens
        .where((b) => !b.semLeis)
        .map((b) => b.dataRef)
        .toSet();
    final datas = datasFaixaBoletins(
      hojeIso: hoje,
      datasComBoletim: comBoletim,
    );
    const diasSemana = ['seg', 'ter', 'qua', 'qui', 'sex', 'sáb', 'dom'];
    return SizedBox(
      key: const Key('boletins-faixa-datas'),
      height: 76,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: datas.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (context, i) {
          final data = datas[i];
          final dt = DateTime.tryParse('${data}T12:00:00');
          final selecionada = data == _dataSelecionada;
          final ehHoje = data == hoje;
          return GestureDetector(
            key: Key('boletins-data-$data'),
            onTap: () => setState(() => _dataSelecionada = data),
            child: Container(
              width: 56,
              padding: const EdgeInsets.symmetric(vertical: 7),
              decoration: BoxDecoration(
                color: selecionada ? _cor : const Color(0xFF2E3036),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: ehHoje
                      ? Colors.white.withValues(alpha: 0.75)
                      : Colors.white.withValues(alpha: 0.10),
                  width: ehHoje ? 1.6 : 1,
                ),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    ehHoje
                        ? 'HOJE'
                        : (dt == null
                              ? ''
                              : diasSemana[dt.weekday - 1].toUpperCase()),
                    maxLines: 1,
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 0.8,
                      color: selecionada ? Colors.white : _muted,
                    ),
                  ),
                  Text(
                    dt == null ? data : '${dt.day}',
                    maxLines: 1,
                    style: const TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.w700,
                      height: 1.1,
                      color: Colors.white,
                    ),
                  ),
                  Container(
                    width: 6,
                    height: 6,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: comBoletim.contains(data)
                          ? (selecionada
                                ? Colors.white
                                : const Color(0xFF4ADE80))
                          : Colors.transparent,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildTipoFaltando(String tipo) {
    final cor = corBoletimPorTipo(tipo);
    final ehHoje = _dataSelecionada == _hojeBrtIso();
    return Container(
      key: Key('boletins-faltando-$tipo'),
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFF2E3036).withValues(alpha: 0.6),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: cor.withValues(alpha: 0.45)),
      ),
      child: Row(
        children: [
          Icon(Icons.schedule_outlined, color: cor, size: 26),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  nomeBoletimPorTipo(tipo),
                  style: const TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w400,
                    color: Colors.white,
                  ),
                ),
                Text(
                  ehHoje
                      ? 'Ainda não saiu hoje. Ele chega todo dia às ${horarioBoletimPorTipo(tipo)}, horário de Brasília.'
                      : 'Sem boletim neste dia. Ele sai todo dia às ${horarioBoletimPorTipo(tipo)}, horário de Brasília.',
                  style: const TextStyle(
                    fontSize: 12.5,
                    height: 1.35,
                    color: _muted,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final desktop = MediaQuery.sizeOf(context).width >= 1024;
    final margem = desktop ? 56.0 : 24.0;
    return Container(
      color: _fundo,
      child: RefreshIndicator.adaptive(
        onRefresh: () => _carregar(forcar: true),
        child: ListView(
          padding: const EdgeInsets.only(bottom: 110),
          children: [
            _buildPainelSuperior(context, desktop, margem),
            Padding(
              padding: EdgeInsets.fromLTRB(margem, 20, margem, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildFaixaDatas(),
                  const SizedBox(height: 14),
                  _buildToggle(),
                  const SizedBox(height: 18),
                  if (_tabelaAusente)
                    Container(
                      margin: const EdgeInsets.only(bottom: 14),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF59E0B).withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: const Color(0xFFF59E0B)
                              .withValues(alpha: 0.35),
                        ),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.info_outline_rounded,
                            size: 18,
                            color: Color(0xFFFBBF24),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'Modo prévia com as manchetes reais de noticias_juridicas. Aplique docs/sql/boletins_juridicos_schema.sql na base para publicar com narração.',
                              style: const TextStyle(
                                fontSize: 12,
                                height: 1.35,
                                color: Color(0xFFFDE68A),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  if (_carregando && _itens.isEmpty)
                    for (var i = 0; i < 3; i++)
                      Container(
                        height: 104,
                        margin: const EdgeInsets.only(bottom: 12),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.06),
                          borderRadius: BorderRadius.circular(18),
                        ),
                      )
                  else if (_erroCarregar && _itens.isEmpty)
                    ErroTentarDeNovo(onTentar: _carregar)
                  else ...[
                    for (final b in _itensDoDia) _buildCartaoBoletim(b),
                    for (final tipo in tiposFaltandoNoDiaBoletins(
                      tiposPresentes: _itensDoDia.map((b) => b.tipo).toSet(),
                      filtro: _tipo,
                    ))
                      _buildTipoFaltando(tipo),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PlayerBoletim extends StatefulWidget {
  const _PlayerBoletim(this.boletim, {this.progressoInicial, this.cenaInicial});
  final _Boletim boletim;
  final ProgressoBoletim? progressoInicial;
  final int? cenaInicial;
  @override
  State<_PlayerBoletim> createState() => _PlayerBoletimState();
}

class _PlayerBoletimState extends State<_PlayerBoletim>
    with TickerProviderStateMixin {
  final _playerNarracao = AudioPlayer();
  final _playerFundo = AudioPlayer();
  final _playerSwoosh = AudioPlayer();

  late final AnimationController _ken = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 12),
  );
  late final AnimationController _transicao = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  );

  // Nasce parado: so liga com o aviso do SomenteVisivel,
  // nunca repetindo abaixo da dobra antes da conferencia.
  bool _naTela = false;
  bool _tickerAtivo = true;
  bool _reduzirMovimento = false;
  bool _mostrarTransicao = false;
  int _idx = 0;
  final Set<int> _concluidas = {};
  bool _tocando = true;
  bool _fundoPronto = false;
  bool _swooshPronto = false;

  StreamSubscription<PlayerState>? _subNarracao;
  // Trava contra repetir a cena anterior: cada troca de cena
  // ganha um numero novo e evento atrasado da cena velha,
  // inclusive o completed repetido, e ignorado.
  int _geracaoCena = 0;
  int _geracaoTocando = -1;
  Timer? _timerSemAudio;
  Timer? _timerFimTransicao;

  String? _userId;
  final Map<int, ({int count, bool mine})> _likes = {};
  final Map<int, int> _countComentarios = {};

  BoletimCena? get _cena =>
      widget.boletim.cenas.isEmpty ? null : widget.boletim.cenas[_idx];

  void _sincronizarKen([bool? visivel]) {
    if (visivel != null) _naTela = visivel;
    // Pausado, fora da tela, ticker segurado ou reduzir
    // movimento: imagem parada onde esta, regra 556.
    if (!_naTela || _reduzirMovimento || !_tickerAtivo || !_tocando) {
      _ken.stop();
    } else if (!_ken.isAnimating && _ken.value < 1) {
      _ken.forward();
    }
  }

  /// Recomeca o Ken Burns do zero a cada cena, com a duracao
  /// da propria cena, para o zoom acompanhar a narracao e
  /// assentar junto do fim dela, regra 556.
  void _reiniciarKen() {
    final cena = _cena;
    _ken.duration = duracaoKenBoletimCena(cena?.duracaoS ?? 0);
    _ken.stop();
    _ken.value = _reduzirMovimento ? 1 : 0;
    _sincronizarKen();
  }

  Widget _imagemKen(Widget filho, {double intensidade = 1}) {
    return AnimatedBuilder(
      animation: _ken,
      builder: (context, child) {
        if (_reduzirMovimento) return child!;
        final escala = escalaKenBoletim(cena: _idx, t: _ken.value);
        return Transform.scale(
          key: const Key('boletim-ken-burns'),
          scale: 1 + (escala - 1) * intensidade,
          alignment: alinhamentoKenBoletim(cena: _idx, t: _ken.value),
          child: child,
        );
      },
      child: filho,
    );
  }

  /// Entrada da cena nova: fade com deslize leve de baixo,
  /// 650 ms, sem manter a cena velha montada, regra 556.
  Widget _entradaCena(Widget filho) {
    if (_reduzirMovimento) return filho;
    return TweenAnimationBuilder<double>(
      key: ValueKey('boletim-entrada-cena-$_idx'),
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: boletimTransicaoCenaMs),
      curve: Curves.easeOutCubic,
      builder: (context, t, child) => Opacity(
        opacity: t,
        child: Transform.translate(
          offset: Offset(0, (1 - t) * 18),
          child: child,
        ),
      ),
      child: filho,
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _tickerAtivo = TickerMode.valuesOf(context).enabled;
    _reduzirMovimento = MediaQuery.disableAnimationsOf(context);
    _sincronizarKen();
  }

  void _registrarProgresso({bool concluiuAtual = false}) {
    if (concluiuAtual) _concluidas.add(_idx);
    final total = widget.boletim.cenas.length;
    final completo = boletimVistoCompleto(
      cenasConcluidas: _concluidas,
      totalCenas: total,
    );
    unawaited(
      gravarProgressoBoletim(
        ProgressoBoletim(
          boletimId: '${widget.boletim.id}',
          cenaAtual: _idx,
          totalCenas: total,
          cenasConcluidas: {..._concluidas},
          completo: completo,
          atualizadoEm: DateTime.now(),
        ),
      ),
    );
  }

  @override
  void initState() {
    super.initState();
    // Retomar onde parou se nao terminou, regra 533 emenda
    // 21:43. Visto completo recomeca do inicio para rever.
    final inicial = widget.progressoInicial;
    if (widget.cenaInicial != null) {
      _idx = widget.cenaInicial!.clamp(
        0,
        widget.boletim.cenas.isEmpty ? 0 : widget.boletim.cenas.length - 1,
      );
      if (inicial != null) _concluidas.addAll(inicial.cenasConcluidas);
    } else if (inicial != null) {
      _concluidas.addAll(inicial.cenasConcluidas);
      _idx = inicial.cenaRetomar.clamp(
        0,
        widget.boletim.cenas.isEmpty ? 0 : widget.boletim.cenas.length - 1,
      );
    }
    _subNarracao = _playerNarracao.playerStateStream.listen((s) {
      if (s.processingState == ProcessingState.completed &&
          _geracaoTocando == _geracaoCena) {
        _geracaoTocando = -1;
        _registrarProgresso(concluiuAtual: true);
        if (_idx < widget.boletim.cenas.length - 1) {
          _ir(_idx + 1);
        } else if (mounted) {
          setState(() => _tocando = false);
          _sincronizarKen();
          unawaited(_sincronizarFundo());
        }
      }
    });
    unawaited(_inicializarAudiosAuxiliares());
    unawaited(_carregarSessaoEEngajamento());
    unawaited(_iniciarCena(comTransicao: false));
  }

  @override
  void dispose() {
    _timerSemAudio?.cancel();
    _timerFimTransicao?.cancel();
    _subNarracao?.cancel();
    _ken.dispose();
    _transicao.dispose();
    unawaited(_playerNarracao.stop());
    unawaited(_playerFundo.stop());
    unawaited(_playerSwoosh.stop());
    _playerNarracao.dispose();
    _playerFundo.dispose();
    _playerSwoosh.dispose();
    super.dispose();
  }

  Future<void> _inicializarAudiosAuxiliares() async {
    try {
      await _playerFundo.setUrl(boletimSomFundoUrl);
      await _playerFundo.setLoopMode(LoopMode.one);
      _fundoPronto = true;
      await _sincronizarFundo();
    } catch (erro, stack) {
      registrarErroEstudos(erro, stack, 'boletim_som_fundo');
    }
    try {
      await _playerSwoosh.setAudioSource(AudioSource.asset(boletimSwooshAsset));
      await _playerSwoosh.setVolume(boletimVolumeSwoosh);
      _swooshPronto = true;
    } catch (erro, stack) {
      registrarErroEstudos(erro, stack, 'boletim_swoosh');
    }
  }

  Future<void> _sincronizarFundo() async {
    if (!_fundoPronto) return;
    final cena = _cena;
    final volume = volumeFundoBoletimPorKind(cena?.kind ?? 'intro');
    try {
      await _playerFundo.setVolume(volume);
      if (_tocando) {
        await _playerFundo.play();
      } else {
        await _playerFundo.pause();
      }
    } catch (erro, stack) {
      registrarErroEstudos(erro, stack, 'boletim_fundo_sync');
    }
  }

  Future<void> _tocarSwoosh() async {
    if (!_swooshPronto) return;
    try {
      await _playerSwoosh.seek(Duration.zero);
      await _playerSwoosh.setVolume(boletimVolumeSwoosh);
      await _playerSwoosh.play();
    } catch (erro, stack) {
      registrarErroEstudos(erro, stack, 'boletim_swoosh_play');
    }
  }

  Future<void> _iniciarCena({required bool comTransicao}) async {
    _timerSemAudio?.cancel();
    final cena = _cena;
    if (cena == null) return;
    final geracao = ++_geracaoCena;
    _reiniciarKen();

    if (comTransicao && _idx > 0 && cena.kind != 'intro') {
      unawaited(_tocarSwoosh());
      _timerFimTransicao?.cancel();
      if (mounted) {
        setState(() => _mostrarTransicao = true);
      }
      _transicao.forward(from: 0);
      _timerFimTransicao = Timer(const Duration(milliseconds: 900), () {
        if (mounted) setState(() => _mostrarTransicao = false);
      });
    }

    unawaited(_sincronizarFundo());

    if (cena.audio.isEmpty) {
      try {
        await _playerNarracao.stop();
      } catch (erro, stack) {
        registrarErroEstudos(erro, stack, 'boletim_narracao_stop');
      }
      _agendarAvancoSemAudio(cena);
      return;
    }

    try {
      // Para a cena anterior antes de trocar a fonte. Sem isto
      // o player web pode repetir o audio do card anterior
      // quando a cena nova comeca, erro visto por Wesley em
      // 2026-12-23 na cena 2 de Leis e nas Noticias.
      await _playerNarracao.stop();
      if (geracao != _geracaoCena) return;
      await _playerNarracao.setUrl(cena.audio);
      if (geracao != _geracaoCena) return;
      await _playerNarracao.seek(Duration.zero);
      _geracaoTocando = geracao;
      if (_tocando) {
        await _playerNarracao.play();
      }
    } catch (erro, stack) {
      registrarErroEstudos(erro, stack, 'boletim_narracao_play');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('O áudio desta cena não conseguiu começar.'),
          ),
        );
        _agendarAvancoSemAudio(cena);
      }
    }
  }

  void _agendarAvancoSemAudio(BoletimCena cena) {
    _timerSemAudio?.cancel();
    if (!_tocando) return;
    final esperaS = cena.duracaoS < 3 ? 8 : cena.duracaoS.round();
    _timerSemAudio = Timer(Duration(seconds: esperaS), () {
      if (!mounted || !_tocando) return;
      _registrarProgresso(concluiuAtual: true);
      if (_idx + 1 < widget.boletim.cenas.length) {
        _ir(_idx + 1);
      } else {
        setState(() => _tocando = false);
        unawaited(_sincronizarFundo());
      }
    });
  }

  void _ir(int i) {
    if (i < 0 || i >= widget.boletim.cenas.length) return;
    setState(() => _idx = i);
    // Pular nao conclui cena, so guarda onde parou.
    _registrarProgresso();
    unawaited(_iniciarCena(comTransicao: true));
  }

  Future<void> _alternar() async {
    final cena = _cena;
    setState(() => _tocando = !_tocando);
    _sincronizarKen();
    if (!_tocando) {
      _timerSemAudio?.cancel();
      try {
        await _playerNarracao.pause();
      } catch (erro, stack) {
        registrarErroEstudos(erro, stack, 'boletim_narracao_pause');
      }
      await _sincronizarFundo();
      return;
    }
    await _sincronizarFundo();
    if (cena == null) return;
    if (cena.audio.isEmpty) {
      _agendarAvancoSemAudio(cena);
    } else {
      try {
        await _playerNarracao.play();
      } catch (erro, stack) {
        registrarErroEstudos(erro, stack, 'boletim_narracao_resume');
      }
    }
  }

  Future<void> _carregarSessaoEEngajamento() async {
    if (widget.boletim.somentePreview || supabaseAnonKeyVacatio.isEmpty) return;
    final boletimId = '${widget.boletim.id ?? ''}';
    if (boletimId.isEmpty) return;
    try {
      final user = Supabase.instance.client.auth.currentUser;
      _userId = user?.id;
      // Contagem por cena completa por range, sem corte em
      // 1000 likes ou comentarios do boletim.
      final resLikes = await paginarPostgrest(
        (inicio, fim) => Supabase.instance.client
            .from('boletim_likes')
            .select('scene_index,user_id')
            .eq('boletim_id', boletimId)
            .order('scene_index', ascending: true)
            .order('user_id', ascending: true)
            .range(inicio, fim),
      );
      final resCom = await paginarPostgrest(
        (inicio, fim) => Supabase.instance.client
            .from('boletim_comentarios')
            .select('id,scene_index')
            .eq('boletim_id', boletimId)
            .order('scene_index', ascending: true)
            .order('id', ascending: true)
            .range(inicio, fim),
      );

      final mapaLikes = <int, ({int count, bool mine})>{};
      for (final r in (resLikes as List).whereType<Map>()) {
        final sIdx = (r['scene_index'] as num?)?.toInt() ?? 0;
        final atual = mapaLikes[sIdx] ?? (count: 0, mine: false);
        final mine = _userId != null && _txt(r['user_id']) == _userId;
        mapaLikes[sIdx] = (count: atual.count + 1, mine: atual.mine || mine);
      }
      final mapaCom = <int, int>{};
      for (final r in (resCom as List).whereType<Map>()) {
        final sIdx = (r['scene_index'] as num?)?.toInt() ?? 0;
        mapaCom[sIdx] = (mapaCom[sIdx] ?? 0) + 1;
      }
      if (mounted) {
        setState(() {
          _likes
            ..clear()
            ..addAll(mapaLikes);
          _countComentarios
            ..clear()
            ..addAll(mapaCom);
        });
      }
    } catch (erro, stack) {
      registrarErroEstudos(erro, stack, 'boletim_engajamento');
    }
  }

  Future<void> _alternarLike() async {
    final atual = _likes[_idx] ?? (count: 0, mine: false);
    if (widget.boletim.somentePreview || supabaseAnonKeyVacatio.isEmpty) {
      setState(() {
        _likes[_idx] = (
          count: atual.mine ? atual.count - 1 : atual.count + 1,
          mine: !atual.mine,
        );
      });
      return;
    }
    if (_userId == null) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Entre para curtir.')));
      return;
    }
    final boletimId = '${widget.boletim.id ?? ''}';
    setState(() {
      _likes[_idx] = (
        count: atual.mine ? atual.count - 1 : atual.count + 1,
        mine: !atual.mine,
      );
    });
    try {
      if (atual.mine) {
        await Supabase.instance.client
            .from('boletim_likes')
            .delete()
            .eq('boletim_id', boletimId)
            .eq('scene_index', _idx)
            .eq('user_id', _userId!);
      } else {
        await Supabase.instance.client.from('boletim_likes').insert({
          'boletim_id': boletimId,
          'scene_index': _idx,
          'user_id': _userId!,
        });
      }
    } catch (erro, stack) {
      registrarErroEstudos(erro, stack, 'boletim_like_toggle');
      if (mounted) {
        setState(() => _likes[_idx] = atual);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Não foi possível salvar a curtida.')),
        );
      }
    }
  }

  Future<void> _abrirFonte(String url) async {
    if (!url.startsWith('http')) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Fonte não disponível para esta cena.')),
      );
      return;
    }
    final uri = Uri.tryParse(url);
    if (uri == null) return;
    try {
      await launchUrl(
        uri,
        mode: kIsWeb ? LaunchMode.platformDefault : LaunchMode.inAppBrowserView,
      );
    } catch (erro, stack) {
      registrarErroEstudos(erro, stack, 'boletim_abrir_fonte');
    }
  }

  void _abrirComentarios() {
    if (widget.boletim.somentePreview) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Comentários disponíveis após aplicar o schema na base.',
          ),
        ),
      );
      return;
    }
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF2E3036),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => _SheetComentariosBoletim(
        boletimId: '${widget.boletim.id ?? ''}',
        sceneIndex: _idx,
        userId: _userId,
        aoComentar: () {
          if (mounted) {
            setState(() {
              _countComentarios[_idx] = (_countComentarios[_idx] ?? 0) + 1;
            });
          }
        },
      ),
    );
  }

  Widget _buildConteudoCena(BoletimCena cena, Color cor, bool desktop) {
    final imagemCena = cena.imagem.startsWith('http')
        ? cena.imagem
        : boletimLeiPadraoUrl;
    final fonteLabel = _hostBonito(cena.fonte);
    final tipoBoletim = normalizarTipoBoletim(widget.boletim.tipo);
    final corTipo = corBoletimPorTipo(tipoBoletim);
    final totalItens = widget.boletim.cenas
        .where((c) => c.kind == 'norma')
        .length;
    final durTotalS = widget.boletim.cenas.fold<double>(
      0,
      (acc, c) => acc + (c.duracaoS <= 0 ? 8 : c.duracaoS),
    );
    final totalMin = durTotalS ~/ 60;
    final totalSeg = (durTotalS % 60).round();
    final textoDuracao = totalMin > 0
        ? '${totalMin}m ${totalSeg.toString().padLeft(2, '0')}s'
        : '${totalSeg}s';

    if (cena.kind == 'intro' && _idx == 0) {
      return Center(
        child: SingleChildScrollView(
          // Respiro so para o progresso sobre o gradiente da
          // abertura tela toda, sem faixa vazia em cima.
          padding: const EdgeInsets.fromLTRB(24, 72, 24, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Sem brasao solto: a capa do tipo ja traz a cena,
              // e em Leis o brasao esta uma vez na pagina do
              // Diario Oficial desenhada na capa.
              const SizedBox(height: 20),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: corTipo,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  seloBoletimPorTipo(tipoBoletim),
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 3.0,
                    color: Colors.white,
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Text(
                formatarDataLongaBoletim(widget.boletim.dataRef),
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: desktop ? 44 : 30,
                  fontWeight: FontWeight.w400,
                  height: 1.05,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 12),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 460),
                child: Text(
                  cena.texto,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: desktop ? 17 : 15,
                    fontWeight: FontWeight.w400,
                    height: 1.45,
                    color: Colors.white.withValues(alpha: 0.86),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: corTipo.withValues(alpha: 0.85),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.schedule, size: 15, color: Colors.white),
                    const SizedBox(width: 6),
                    Text(
                      '$textoDuracao · ${rotuloContagemBoletim(tipoBoletim, totalItens)}',
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w400,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    }

    final colunaTexto = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (cena.kind == 'norma') ...[
          Row(
            children: [
              if (cena.tipoLabel.isNotEmpty)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: cor,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    cena.tipoLabel.toUpperCase(),
                    style: const TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 1.2,
                      color: Colors.white,
                    ),
                  ),
                ),
              if (fonteLabel != null) ...[
                const SizedBox(width: 8),
                GestureDetector(
                  onTap: () => _abrirFonte(cena.fonte),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      'via $fonteLabel',
                      style: const TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 0.8,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 14),
        ],
        Text(
          cena.titulo,
          style: TextStyle(
            fontSize: desktop ? 38 : 25,
            fontWeight: FontWeight.w400,
            height: 1.15,
            color: Colors.white,
          ),
        ),
        const SizedBox(height: 10),
        Text(
          cena.texto,
          style: TextStyle(
            fontSize: desktop ? 17 : 14.5,
            fontWeight: FontWeight.w400,
            height: 1.5,
            color: Colors.white.withValues(alpha: 0.88),
          ),
        ),
      ],
    );

    // Imagem da cena ocupando o topo da tela toda, sem margem e
    // sem cartao arredondado flutuando, regra 533 emenda 21:25.
    // Progresso e fechar ficam sobre ela, titulo e texto embaixo
    // rolando sem cortar, celular e desktop.
    final alturaImagemTopo =
        MediaQuery.sizeOf(context).height * (desktop ? 0.44 : 0.38);
    final imagemTopo = SizedBox(
      key: const Key('boletim-cena-imagem-topo'),
      width: double.infinity,
      height: alturaImagemTopo,
      child: Stack(
        fit: StackFit.expand,
        children: [
          SomenteVisivelEstudos(
            aoMudar: _sincronizarKen,
            child: AnimatedSwitcher(
              duration: _reduzirMovimento
                  ? Duration.zero
                  : const Duration(milliseconds: boletimTransicaoCenaMs),
              switchInCurve: Curves.easeOutCubic,
              switchOutCurve: Curves.easeInCubic,
              layoutBuilder: (atual, anteriores) => Stack(
                fit: StackFit.expand,
                children: [...anteriores, ?atual],
              ),
              child: SizedBox.expand(
                key: ValueKey('boletim-cena-imagem-$_idx-$imagemCena'),
                child: _imagemKen(
                  Image.network(
                    imagemCena,
                    cacheWidth: 960,
                    fit: BoxFit.cover,
                    gaplessPlayback: true,
                    errorBuilder: (_, __, ___) => Image.network(
                      boletimLeiPadraoUrl,
                      cacheWidth: 960,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) =>
                          Container(color: const Color(0xFF1A1305)),
                    ),
                  ),
                ),
              ),
            ),
          ),
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.bottomCenter,
                end: Alignment.topCenter,
                colors: [
                  Colors.black.withValues(alpha: 0.42),
                  Colors.transparent,
                ],
              ),
            ),
          ),
        ],
      ),
    );

    // Celular e desktop iguais: imagem no topo de ponta a ponta,
    // titulo e texto embaixo rolando sem cortar. No celular o
    // texto mantem respiro a direita para o rail lateral.
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        imagemTopo,
        Expanded(
          child: SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(
              desktop ? 48 : 20,
              18,
              desktop ? 48 : 68,
              24,
            ),
            child: desktop
                ? Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 860),
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: colunaTexto,
                      ),
                    ),
                  )
                : colunaTexto,
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final cena = _cena;
    final cor = _corHex(cena?.corHex ?? '#3B82F6');
    final desktop = MediaQuery.sizeOf(context).width >= 1024;
    final isNorma = cena?.kind == 'norma';
    final tipoBoletim = normalizarTipoBoletim(widget.boletim.tipo);
    final corTipo = corBoletimPorTipo(tipoBoletim);
    final ehNoticia = tipoBoletim == 'noticias';
    final ehAbertura = cena?.kind == 'intro' && _idx == 0;
    final imagemFundo = (cena != null && cena.imagem.startsWith('http'))
        ? cena.imagem
        : boletimLeiPadraoUrl;
    final progresso = widget.boletim.cenas.isEmpty
        ? 0
        : (((_idx + 1) / widget.boletim.cenas.length) * 100).round();
    final likeAtual = _likes[_idx] ?? (count: 0, mine: false);
    final totalCom = _countComentarios[_idx] ?? 0;

    return SizedBox.expand(
      key: const Key('boletim-player-tela-toda'),
      child: Stack(
        fit: StackFit.expand,
        children: [
          // Fundo da abertura: capa propria do tipo, cena
          // desenhada igual a do topo da tela, regra 533
          // emendas 21:43 e 21:44. Sem brasao solto repetido:
          // em Leis o brasao aparece uma vez so, na pagina do
          // Diario Oficial da propria capa. Gradiente escuro
          // por cima so para o titulo e a data lerem bem.
          if (ehAbertura) ...[
            _imagemKen(
              Image.asset(
              capaAberturaAssetBoletim(tipoBoletim),
              key: const Key('boletim-abertura-capa-tipo'),
              cacheWidth: 1280,
              fit: BoxFit.cover,
              alignment: Alignment.centerRight,
              errorBuilder: (_, __, ___) => DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Color.lerp(corTipo, Colors.black, 0.35)!,
                      const Color(0xFF181819),
                    ],
                  ),
                ),
              ),
              ),
            ),
            DecoratedBox(
              key: const Key('boletim-abertura-gradiente-tipo'),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.black.withValues(alpha: 0.38),
                    Colors.black.withValues(alpha: 0.55),
                    const Color(0xFF181819),
                  ],
                  stops: const [0, 0.55, 1],
                ),
              ),
            ),
          ] else if (isNorma) ...[
            if (ehNoticia)
              _imagemKen(
                Image.asset(
                boletimFundoNoticiarioAsset,
                key: const Key('boletim-fundo-noticiario'),
                cacheWidth: 1080,
                fit: BoxFit.cover,
                alignment: Alignment.centerRight,
                errorBuilder: (_, __, ___) =>
                    Container(color: const Color(0xFF14110B)),
                ),
                intensidade: 0.55,
              )
            else
              Opacity(
                opacity: 0.28,
                child: _imagemKen(
                  Image.network(
                    imagemFundo,
                    cacheWidth: 720,
                    fit: BoxFit.cover,
                    gaplessPlayback: true,
                    errorBuilder: (_, __, ___) =>
                        Container(color: const Color(0xFF14110B)),
                  ),
                  intensidade: 0.55,
                ),
              ),
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    cor.withValues(alpha: 0.22),
                    Colors.black.withValues(alpha: 0.85),
                    Colors.black.withValues(alpha: 0.98),
                  ],
                  stops: const [0, 0.55, 1],
                ),
              ),
            ),
          ] else ...[
            SomenteVisivelEstudos(
              aoMudar: _sincronizarKen,
              child: _imagemKen(
                Image.network(
                  imagemFundo,
                  cacheWidth: 1080,
                  fit: BoxFit.cover,
                  gaplessPlayback: true,
                  errorBuilder: (_, __, ___) =>
                      Container(color: const Color(0xFF1A1305)),
                ),
              ),
            ),
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    cor.withValues(alpha: 0.15),
                    Colors.black.withValues(alpha: 0.55),
                    Colors.black.withValues(alpha: 0.94),
                  ],
                  stops: const [0, 0.5, 1],
                ),
              ),
            ),
          ],

          // Conteudo principal encostando no topo: imagem da cena
          // ou gradiente da abertura ate em cima, sem SafeArea no
          // topo empurrando faixa vazia. Progresso e fechar vao
          // sobre a imagem, respeitando a barra de status, e a
          // area segura de baixo protege os controles.
          SafeArea(
            top: false,
            child: Column(
              children: [
                // Cena ocupando o topo
                Expanded(
                  child: cena == null
                      ? const Center(
                          child: Text(
                            'Este boletim ainda não tem cenas.',
                            style: TextStyle(color: Colors.white),
                          ),
                        )
                      : _entradaCena(_buildConteudoCena(cena, cor, desktop)),
                ),

                // Aviso honesto quando a cena não tem narração TTS
                if (cena != null && cena.audio.isEmpty)
                  Container(
                    margin: const EdgeInsets.fromLTRB(16, 6, 16, 4),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 7,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF59E0B).withValues(alpha: 0.20),
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(
                        color: const Color(0xFFFCD34D).withValues(alpha: 0.45),
                      ),
                    ),
                    child: const Text(
                      'Esta cena está sem narração. O texto segue na tela e avança sozinho.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w400,
                        color: Color(0xFFFEF3C7),
                      ),
                    ),
                  ),

                // Controles inferiores (círculo branco com ícone preto, igual VACATIO-APP)
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          IconButton(
                            tooltip: 'Cena anterior',
                            onPressed: _idx > 0 ? () => _ir(_idx - 1) : null,
                            icon: Icon(
                              Icons.skip_previous,
                              color: Colors.white.withValues(
                                alpha: _idx > 0 ? 1.0 : 0.3,
                              ),
                              size: 30,
                            ),
                          ),
                          const SizedBox(width: 18),
                          GestureDetector(
                            onTap: _alternar,
                            child: Container(
                              width: 64,
                              height: 64,
                              decoration: const BoxDecoration(
                                shape: BoxShape.circle,
                                color: Colors.white,
                              ),
                              child: Icon(
                                _tocando ? Icons.pause : Icons.play_arrow,
                                color: Colors.black,
                                size: 32,
                              ),
                            ),
                          ),
                          const SizedBox(width: 18),
                          IconButton(
                            tooltip: 'Próxima cena',
                            onPressed: _idx < widget.boletim.cenas.length - 1
                                ? () => _ir(_idx + 1)
                                : null,
                            icon: Icon(
                              Icons.skip_next,
                              color: Colors.white.withValues(
                                alpha: _idx < widget.boletim.cenas.length - 1
                                    ? 1.0
                                    : 0.3,
                              ),
                              size: 30,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Text(
                        '${_idx + 1} de ${widget.boletim.cenas.length} · $progresso%',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.white.withValues(alpha: 0.65),
                        ),
                      ),
                      if (cena != null && cena.creditoAutor.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(
                          '${cena.creditoAutor}${cena.creditoLicenca.isNotEmpty ? ' · ${cena.creditoLicenca}' : ''} · Openverse',
                          style: TextStyle(
                            fontSize: 10.5,
                            color: Colors.white.withValues(alpha: 0.65),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),

          // Progresso segmentado e fechar sobre a imagem do topo,
          // respeitando a area segura da barra de status, regra
          // 533 emenda 21:25. Gradiente escuro so para leitura.
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: DecoratedBox(
              key: const Key('boletim-progresso-sobre-imagem'),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.black.withValues(alpha: 0.45),
                    Colors.transparent,
                  ],
                ),
              ),
              child: SafeArea(
                bottom: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 10, 8, 14),
                  child: Row(
                    children: [
                      for (var i = 0; i < widget.boletim.cenas.length; i++) ...[
                        Expanded(
                          child: Container(
                            height: 3.5,
                            decoration: BoxDecoration(
                              color: i < _idx
                                  ? Colors.white
                                  : i == _idx
                                  ? Colors.white.withValues(alpha: 0.72)
                                  : Colors.white.withValues(alpha: 0.35),
                              borderRadius: BorderRadius.circular(999),
                            ),
                          ),
                        ),
                        const SizedBox(width: 4),
                      ],
                      Container(
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: Colors.black.withValues(alpha: 0.35),
                        ),
                        child: IconButton(
                          tooltip: 'Fechar boletim',
                          onPressed: () => voltarEstudos(context),
                          icon: const Icon(Icons.close, color: Colors.white),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),

          // Motion studio: regua das cenas reais, tamanho pela
          // duracao real de cada cena, arrastar vai para a cena.
          if (widget.boletim.cenas.length > 1)
            Positioned(
              left: 16,
              right: 16,
              bottom: 108,
              child: ReguaCapitulosMotion(
                capitulos: [
                  for (final c in widget.boletim.cenas)
                    CapituloLeituraEstudos(
                        c.titulo.isEmpty ? c.tipoLabel : c.titulo,
                        c.duracaoS <= 0 ? 8 : c.duracaoS),
                ],
                posicao: widget.boletim.cenas.length <= 1
                    ? 0
                    : _idx / (widget.boletim.cenas.length - 1),
                onMudar: (v) => _ir(
                    (v * (widget.boletim.cenas.length - 1)).round()),
                cor: Colors.white,
                corTrilha: Colors.white24,
                rotuloSemantico: 'Cenas do boletim',
              ),
            ),

          // Rail lateral direita: Curtir / Comentários / Ver fonte
          if (cena != null && cena.kind != 'intro')
            Positioned(
              right: 12,
              bottom: 132,
              child: Column(
                children: [
                  _BotaoRailBoletim(
                    icone: likeAtual.mine
                        ? Icons.favorite
                        : Icons.favorite_border,
                    corIcone: likeAtual.mine
                        ? const Color(0xFFEF4444)
                        : Colors.white,
                    rotulo: '${likeAtual.count}',
                    onTap: _alternarLike,
                  ),
                  const SizedBox(height: 14),
                  _BotaoRailBoletim(
                    icone: Icons.chat_bubble_outline,
                    corIcone: Colors.white,
                    rotulo: '$totalCom',
                    onTap: _abrirComentarios,
                  ),
                  if (cena.kind == 'norma' &&
                      cena.fonte.startsWith('http')) ...[
                    const SizedBox(height: 14),
                    _BotaoRailBoletim(
                      icone: Icons.open_in_new,
                      corIcone: Colors.black,
                      fundo: Colors.white,
                      rotulo: 'Ver',
                      onTap: () => _abrirFonte(cena.fonte),
                    ),
                  ],
                ],
              ),
            ),

          // Cortina de transição sem brasão repetido (900 ms), regra 530
          if (_mostrarTransicao)
            IgnorePointer(
              child: AnimatedBuilder(
                animation: _transicao,
                builder: (context, _) {
                  final t = _transicao.value;
                  final curva = const Cubic(0.7, 0.0, 0.3, 1.0).transform(t);
                  final largura = MediaQuery.sizeOf(context).width;
                  final offsetX = (-1.0 + 2.0 * curva) * largura;
                  final opacidadeFlash = t < 0.3
                      ? t / 0.3
                      : (t > 0.7 ? (1.0 - t) / 0.3 : 1.0);
                  return Stack(
                    fit: StackFit.expand,
                    children: [
                      Transform.translate(
                        offset: Offset(offsetX, 0),
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [
                                Colors.transparent,
                                corTipo,
                                corTipo,
                                Colors.transparent,
                              ],
                              stops: const [0.0, 0.4, 0.6, 1.0],
                            ),
                          ),
                        ),
                      ),
                      Center(
                        child: Opacity(
                          opacity: opacidadeFlash.clamp(0.0, 1.0),
                          child: Transform.scale(
                            scale: 0.6 + 0.4 * curva,
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  rotuloProximaCenaBoletim(tipoBoletim),
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    letterSpacing: 4.0,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
        ],
      ),
    );
  }
}

class _BotaoRailBoletim extends StatelessWidget {
  const _BotaoRailBoletim({
    required this.icone,
    required this.corIcone,
    required this.rotulo,
    required this.onTap,
    this.fundo,
  });

  final IconData icone;
  final Color corIcone;
  final String rotulo;
  final VoidCallback onTap;
  final Color? fundo;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: fundo ?? Colors.white.withValues(alpha: 0.14),
            ),
            child: Icon(icone, color: corIcone, size: 21),
          ),
          const SizedBox(height: 4),
          Text(
            rotulo,
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w400,
              color: Colors.white,
            ),
          ),
        ],
      ),
    );
  }
}

class _SheetComentariosBoletim extends StatefulWidget {
  const _SheetComentariosBoletim({
    required this.boletimId,
    required this.sceneIndex,
    required this.userId,
    required this.aoComentar,
  });

  final String boletimId;
  final int sceneIndex;
  final String? userId;
  final VoidCallback aoComentar;

  @override
  State<_SheetComentariosBoletim> createState() =>
      _SheetComentariosBoletimState();
}

class _SheetComentariosBoletimState extends State<_SheetComentariosBoletim> {
  final _ctrl = TextEditingController();
  List<_ComentarioBoletim> _lista = [];
  bool _carregando = true;
  bool _enviando = false;

  @override
  void initState() {
    super.initState();
    unawaited(_carregar());
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  Future<void> _carregar() async {
    try {
      final data = await paginarPostgrest(
        (inicio, fim) => Supabase.instance.client
            .from('boletim_comentarios')
            .select('id,autor_nome,texto,created_at')
            .eq('boletim_id', widget.boletimId)
            .eq('scene_index', widget.sceneIndex)
            .order('created_at', ascending: false)
            .order('id', ascending: false)
            .range(inicio, fim),
      );
      if (mounted) {
        setState(() {
          _lista = (data as List)
              .whereType<Map>()
              .map(
                (e) => _ComentarioBoletim.fromJson(e.cast<String, dynamic>()),
              )
              .toList();
          _carregando = false;
        });
      }
    } catch (erro, stack) {
      registrarErroEstudos(erro, stack, 'boletim_comentarios_carregar');
      if (mounted) setState(() => _carregando = false);
    }
  }

  Future<void> _enviar() async {
    final texto = _ctrl.text.trim();
    if (texto.isEmpty || widget.userId == null) return;
    setState(() => _enviando = true);
    try {
      final user = Supabase.instance.client.auth.currentUser;
      final nome = _txt(user?.userMetadata?['full_name']).isNotEmpty
          ? _txt(user?.userMetadata?['full_name'])
          : 'Usuário';
      final data = await Supabase.instance.client
          .from('boletim_comentarios')
          .insert({
            'boletim_id': widget.boletimId,
            'scene_index': widget.sceneIndex,
            'user_id': widget.userId!,
            'autor_nome': nome,
            'texto': texto,
          })
          .select('id,autor_nome,texto,created_at')
          .single();
      _ctrl.clear();
      widget.aoComentar();
      if (mounted) {
        setState(() {
          _lista.insert(
            0,
            _ComentarioBoletim.fromJson(data.cast<String, dynamic>()),
          );
          _enviando = false;
        });
      }
    } catch (erro, stack) {
      registrarErroEstudos(erro, stack, 'boletim_comentarios_enviar');
      if (mounted) {
        setState(() => _enviando = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Não foi possível enviar o comentário.'),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final teclado = MediaQuery.viewInsetsOf(context).bottom;
    return Padding(
      padding: EdgeInsets.only(bottom: teclado),
      child: SizedBox(
        height: MediaQuery.sizeOf(context).height * 0.72,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 8, 10),
              child: Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Comentários',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w400,
                        color: Colors.white,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Fechar',
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close, color: Colors.white),
                  ),
                ],
              ),
            ),
            Divider(height: 1, color: Colors.white.withValues(alpha: 0.1)),
            Expanded(
              child: _carregando
                  ? const Center(
                      child: Text(
                        'Carregando...',
                        style: TextStyle(color: _muted),
                      ),
                    )
                  : _lista.isEmpty
                  ? const Center(
                      child: Text(
                        'Seja o primeiro a comentar.',
                        style: TextStyle(color: _muted),
                      ),
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.all(16),
                      itemCount: _lista.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 12),
                      itemBuilder: (_, i) {
                        final c = _lista[i];
                        return Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            CircleAvatar(
                              radius: 18,
                              backgroundColor: _principal.withValues(
                                alpha: 0.25,
                              ),
                              child: Text(
                                c.autorNome[0].toUpperCase(),
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w400,
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    c.autorNome,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.w400,
                                      fontSize: 13,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    c.texto,
                                    style: const TextStyle(
                                      color: Color(0xFFE4E4E7),
                                      fontSize: 13.5,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        );
                      },
                    ),
            ),
            SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _ctrl,
                        enabled: widget.userId != null && !_enviando,
                        style: const TextStyle(color: Colors.white),
                        decoration: InputDecoration(
                          hintText: widget.userId != null
                              ? 'Escreva um comentário…'
                              : 'Entre para comentar',
                          hintStyle: const TextStyle(color: _muted),
                          filled: true,
                          fillColor: Colors.white.withValues(alpha: 0.08),
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 10,
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(999),
                            borderSide: BorderSide.none,
                          ),
                        ),
                        onSubmitted: (_) => _enviar(),
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton.filled(
                      tooltip: 'Enviar comentário',
                      style: IconButton.styleFrom(backgroundColor: _principal),
                      onPressed: (widget.userId != null && !_enviando)
                          ? _enviar
                          : null,
                      icon: const Icon(
                        Icons.send_rounded,
                        color: Colors.white,
                        size: 18,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
