// Dicionario Juridico convertido do Vacatio real:
// pages/DicionarioJuridicoPage.tsx, hooks/useDicionarioJuridico.ts,
// lib/dicionarioCategorias.ts e components/ferramentas/DicionarioTermoSheet.tsx.
// Colunas reais: letra, palavra, significado, exemplo_pratico.
import 'registro_erros.dart';
import 'motion_estudo_estudos.dart';
import 'tema_estudos.dart' show BotaoVoltarEstudos;
import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'auth_config.dart';
import 'fase2_conta_local.dart';
import 'design_vacatio.dart'
    show BrilhoAmbiente, BrilhoDiscretoVacatio, alturaPainelImagemEstudos;
import 'player_global.dart';
import 'rolagem_fluida.dart' show fisicaCarrosselEstudos;
import 'r2_compartilhado.dart';
import 'captura_audio.dart';
import 'voz_vacatio.dart';

const _azul = Color(0xFF2563EB);
const _azulClaro = Color(0xFF60A5FA);
const _fundo = Color(0xFF181819);
const _muted = Color(0xFF9E9E9E);

class TermoDicionario {
  TermoDicionario(
    this.letra,
    this.palavra,
    this.significado,
    this.exemplo, {
    this.categoria = 'civil',
    this.latim = false,
    this.traducaoLatim = '',
    this.popularidade = 0,
    this.audioUrl = '',
  })  : palavraNormalizada = _norm(palavra),
        slug = _norm(palavra)
            .replaceAll(RegExp(r'[^a-z0-9]+'), '-')
            .replaceAll(RegExp(r'^-+|-+$'), ''),
        textoBuscaNormalizado = _norm(
            '$palavra $significado $exemplo $traducaoLatim ${rotuloCategoriaDicionario(categoria)}');
  final String letra;
  final String palavra;
  final String significado;
  final String exemplo;
  final String categoria;
  final bool latim;
  final String traducaoLatim;
  final int popularidade;
  final String audioUrl;

  // Indices prontos uma unica vez na decodificacao do lote. Antes,
  // slug, palavra normalizada e texto de busca eram recalculados com
  // regex dentro de sort, filtro e build sobre os 5.000 termos.
  final String palavraNormalizada;
  final String slug;
  final String textoBuscaNormalizado;

  Map<String, dynamic> toJson() => {
        'letra': letra,
        'palavra': palavra,
        'significado': significado,
        'exemplo_pratico': exemplo,
        'categoria': categoria,
        'latim': latim,
        'traducao_latim': traducaoLatim,
        'popularidade': popularidade,
        'audio_url': audioUrl,
      };

  factory TermoDicionario.fromJson(Map<String, dynamic> j) {
    final palavra = j['palavra']?.toString() ?? '';
    final significado = j['significado']?.toString() ?? '';
    final categoriaBruta = j['categoria']?.toString() ?? '';
    final latimBruto = j['latim'];
    final latim = latimBruto == true ||
        latimBruto?.toString().toLowerCase() == 'true' ||
        significado.startsWith('Expressão latina');
    return TermoDicionario(
      j['letra']?.toString() ?? '',
      palavra,
      significado,
      j['exemplo_pratico']?.toString() ?? '',
      categoria: _categoriasValidas.contains(categoriaBruta)
          ? categoriaBruta
          : _categoriaLegada(significado),
      latim: latim,
      traducaoLatim: j['traducao_latim']?.toString() ?? '',
      popularidade: int.tryParse(j['popularidade']?.toString() ?? '') ?? 0,
      audioUrl: normalizarUrlR2Compartilhado(j['audio_url']?.toString()),
    );
  }
}

String _norm(String s) => s
    .toLowerCase()
    .replaceAll(RegExp(r'[áàâãä]'), 'a')
    .replaceAll(RegExp(r'[éèêë]'), 'e')
    .replaceAll(RegExp(r'[íìîï]'), 'i')
    .replaceAll(RegExp(r'[óòôõö]'), 'o')
    .replaceAll(RegExp(r'[úùûü]'), 'u')
    .replaceAll('ç', 'c');

const categoriasDicionario = <(String, String)>[
  ('em-alta', 'Em alta'),
  ('todas', 'Todas'),
  ('latim', 'Latim'),
  ('constitucional', 'Constitucional'),
  ('civil', 'Civil'),
  ('penal', 'Penal'),
  ('processual-civil', 'Processual Civil'),
  ('processual-penal', 'Processual Penal'),
  ('trabalhista', 'Trabalhista'),
  ('tributario', 'Tributário'),
  ('administrativo', 'Administrativo'),
  ('empresarial', 'Empresarial'),
  ('consumidor', 'Consumidor'),
  ('ambiental', 'Ambiental'),
  ('previdenciario', 'Previdenciário'),
  ('eleitoral', 'Eleitoral'),
  ('internacional', 'Internacional'),
  ('digital', 'Digital'),
];

const _categorias = categoriasDicionario;
const _categoriasValidas = <String>{
  'constitucional',
  'civil',
  'penal',
  'processual-civil',
  'processual-penal',
  'trabalhista',
  'tributario',
  'administrativo',
  'empresarial',
  'consumidor',
  'ambiental',
  'previdenciario',
  'eleitoral',
  'internacional',
  'digital',
};

String rotuloCategoriaDicionario(String categoria) => _categorias
    .firstWhere((c) => c.$1 == categoria, orElse: () => (categoria, 'Direito'))
    .$2;

String _categoriaLegada(String significado) {
  final s = _norm(significado);
  if (s.contains('direito constitucional')) return 'constitucional';
  if (s.contains('direito penal')) return 'penal';
  if (s.contains('direito processual')) return 'processual-civil';
  if (s.contains('direito do trabalho')) return 'trabalhista';
  if (s.contains('direito tributario')) return 'tributario';
  if (s.contains('direito administrativo')) return 'administrativo';
  if (s.contains('direito empresarial')) return 'empresarial';
  if (s.contains('direito do consumidor')) return 'consumidor';
  if (s.contains('direito ambiental')) return 'ambiental';
  return 'civil';
}

bool _naCategoria(TermoDicionario t, String cat) {
  if (cat == 'todas' || cat == 'em-alta') return true;
  if (cat == 'latim') return t.latim;
  return t.categoria == cat;
}

List<TermoDicionario> _decodificarTermos(String raw) =>
    (jsonDecode(raw) as List)
        .cast<Map<String, dynamic>>()
        .map(TermoDicionario.fromJson)
        .where((t) => t.palavra.isNotEmpty)
        .toList();

List<TermoDicionario> _decodificarLinhasBanco(List<dynamic> linhas) => linhas
    .cast<Map<String, dynamic>>()
    .map(TermoDicionario.fromJson)
    .where((t) => t.palavra.isNotEmpty)
    .toList();

String _codificarTermos(List<TermoDicionario> termos) =>
    jsonEncode(termos.map((t) => t.toJson()).toList());

// A reserva de 5.000 termos nao mora mais num JSON unico de 2,6 MB.
// Sao 20 lotes de 250 termos, cerca de 130 KB cada. No web, compute
// roda no mesmo event loop da tela, entao decodificar tudo de uma vez
// travava a transicao; lote pequeno com respiro entre um e outro
// deixa o navegador pintar e a tela deslizar.
const tamanhoLoteTermosDicionario = 250;
const arquivosLotesTermosDicionario = <String>[
  'assets/dicionario/termos-01.json',
  'assets/dicionario/termos-02.json',
  'assets/dicionario/termos-03.json',
  'assets/dicionario/termos-04.json',
  'assets/dicionario/termos-05.json',
  'assets/dicionario/termos-06.json',
  'assets/dicionario/termos-07.json',
  'assets/dicionario/termos-08.json',
  'assets/dicionario/termos-09.json',
  'assets/dicionario/termos-10.json',
  'assets/dicionario/termos-11.json',
  'assets/dicionario/termos-12.json',
  'assets/dicionario/termos-13.json',
  'assets/dicionario/termos-14.json',
  'assets/dicionario/termos-15.json',
  'assets/dicionario/termos-16.json',
  'assets/dicionario/termos-17.json',
  'assets/dicionario/termos-18.json',
  'assets/dicionario/termos-19.json',
  'assets/dicionario/termos-20.json',
];

List<TermoDicionario>? _cacheTermosDicionario;
Future<List<TermoDicionario>>? _carregamentoTermosDicionario;

/// Carrega a reserva lote a lote e guarda em memoria: reabrir o
/// Dicionario ou buscar no Inicio nao decodifica os 5.000 de novo.
Future<List<TermoDicionario>> carregarTermosDicionarioEmLotes({
  void Function(int carregados, int total)? aoProgresso,
}) {
  final cache = _cacheTermosDicionario;
  if (cache != null) {
    aoProgresso?.call(cache.length, cache.length);
    return Future.value(cache);
  }
  return _carregamentoTermosDicionario ??=
      _carregarTermosDicionarioEmLotes(aoProgresso);
}

Future<List<TermoDicionario>> _carregarTermosDicionarioEmLotes(
    void Function(int carregados, int total)? aoProgresso) async {
  try {
    final termos = <TermoDicionario>[];
    final total =
        arquivosLotesTermosDicionario.length * tamanhoLoteTermosDicionario;
    for (var i = 0; i < arquivosLotesTermosDicionario.length; i++) {
      final bruto =
          await rootBundle.loadString(arquivosLotesTermosDicionario[i]);
      termos.addAll(await compute(_decodificarTermos, bruto));
      aoProgresso?.call(termos.length, total);
      if (i + 1 < arquivosLotesTermosDicionario.length) {
        // Respiro de um turno do event loop entre lotes para a
        // transicao e o esqueleto continuarem pintando no web.
        await Future<void>.delayed(Duration.zero);
      }
    }
    final prontos = List<TermoDicionario>.unmodifiable(termos);
    _cacheTermosDicionario = prontos;
    return prontos;
  } catch (_) {
    _carregamentoTermosDicionario = null;
    rethrow;
  }
}

class TelaDicionario extends StatefulWidget {
  const TelaDicionario({super.key, this.ditado, this.buscaInicial = ''});
  final String buscaInicial;

  /// Injetavel para teste. Sem ele, reconhecedor do aparelho.
  final DitadoVozVacatio? ditado;
  @override
  State<TelaDicionario> createState() => _TelaDicionarioState();
}

class _TelaDicionarioState extends State<TelaDicionario> {
  static const _kCacheAntigo = 'dicionario_juridico_v2_5000';
  static const _kCacheDelta = 'dicionario_juridico_delta_v3';
  static const _kCliques = 'dicionario_juridico_cliques_v1';
  // Chunk da lista visivel: nasce e cresce de 24 em 24, nunca 120.
  static const _pagina = 24;
  List<TermoDicionario> _termos = [];
  bool _carregando = true;
  bool _erroCarregar = false;
  late String _busca = widget.buscaInicial;
  String _categoria = 'em-alta';
  int _visiveis = _pagina;
  Map<String, int> _cliquesLocais = {};
  late final _ctrlBusca = TextEditingController(text: widget.buscaInicial);
  late final DitadoVozVacatio _ditado = widget.ditado ?? DitadoVozAparelho();
  bool _ouvindo = false;
  Map<String, int> _contagens = {for (final c in _categorias) c.$1: 0};
  List<TermoDicionario>? _filtradosCache;
  String? _chaveFiltroCache;
  int _versaoTermos = 0;
  int _versaoCliques = 0;
  int _lotesCarregados = 0;
  bool _inicioAgendado = false;
  bool _aberturaIniciada = false;
  Timer? _timerInicio;
  Animation<double>? _animacaoRota;

  @override
  void dispose() {
    _timerInicio?.cancel();
    _animacaoRota?.removeStatusListener(_aoMudarTransicao);
    _ditado.parar();
    _ctrlBusca.dispose();
    super.dispose();
  }

  // Busca por voz igual ao real: parcial aparece no campo ouvindo,
  // final vira a busca. Toque de novo para.
  Future<void> _alternarVoz() async {
    try {
      await _ditado.alternar(
        aoParcial: (parcial) {
          if (!mounted) return;
          setState(() {
            _ouvindo = true;
            _busca = parcial;
            _ctrlBusca.text = parcial;
          });
        },
        aoFinal: (texto) {
          if (!mounted) return;
          setState(() {
            _ouvindo = false;
            _busca = texto;
            _ctrlBusca.text = texto;
          });
        },
        aoErro: (mensagem) {
          if (!mounted) return;
          setState(() => _ouvindo = false);
          ScaffoldMessenger.of(context)
              .showSnackBar(SnackBar(content: Text(mensagem)));
        },
      );
      if (mounted) setState(() => _ouvindo = _ditado.ouvindo);
    } on VozVacatioException catch (e) {
      if (!mounted) return;
      setState(() => _ouvindo = false);
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.mensagem)));
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_inicioAgendado) return;
    _inicioAgendado = true;
    // A tela entra deslizando primeiro, leve, so com painel, busca e
    // esqueleto. Os lotes so comecam quando a transicao da rota
    // termina. Prazo de seguranca porque animacao que nao completa
    // no preview nao pode segurar o carregamento para sempre.
    final animacao = ModalRoute.of(context)?.animation;
    _animacaoRota = animacao;
    if (animacao == null || animacao.isCompleted) {
      WidgetsBinding.instance
          .addPostFrameCallback((_) => _iniciarAbertura());
    } else {
      animacao.addStatusListener(_aoMudarTransicao);
      _timerInicio = Timer(
          const Duration(milliseconds: 520), _iniciarAbertura);
    }
  }

  void _aoMudarTransicao(AnimationStatus status) {
    if (status == AnimationStatus.completed) _iniciarAbertura();
  }

  void _iniciarAbertura() {
    if (!mounted || _aberturaIniciada) return;
    _aberturaIniciada = true;
    _timerInicio?.cancel();
    _animacaoRota?.removeStatusListener(_aoMudarTransicao);
    _abrir();
  }

  void _definirTermos(List<TermoDicionario> termos) {
    _termos = termos;
    _versaoTermos++;
    _filtradosCache = null;
    _chaveFiltroCache = null;
    final contagens = <String, int>{
      for (final c in _categorias) c.$1: 0,
    };
    contagens['todas'] = termos.length;
    contagens['em-alta'] = termos.length < 200 ? termos.length : 200;
    for (final t in termos) {
      contagens[t.categoria] = (contagens[t.categoria] ?? 0) + 1;
      if (t.latim) contagens['latim'] = (contagens['latim'] ?? 0) + 1;
    }
    _contagens = contagens;
  }

  Future<void> _abrir() async {
    List<TermoDicionario> base = const [];
    try {
      final prefs = await SharedPreferences.getInstance();
      final cliquesRaw = prefs.getString(_kCliques);
      if (cliquesRaw != null && cliquesRaw.isNotEmpty) {
        final mapa = jsonDecode(cliquesRaw) as Map<String, dynamic>;
        _cliquesLocais = {
          for (final e in mapa.entries)
            e.key: int.tryParse(e.value.toString()) ?? 0,
        };
      }
      // Cache antigo guardava os 5.000 termos inteiros e era
      // decodificado de novo na abertura. Agora so o delta do banco
      // fica guardado, e o cache antigo sai do aparelho.
      unawaited(prefs.remove(_kCacheAntigo));
      base = await carregarTermosDicionarioEmLotes(
        aoProgresso: (carregados, total) {
          if (!mounted) return;
          if (carregados == total || carregados % 1000 == 0) {
            setState(() => _lotesCarregados = carregados);
          }
        },
      );
      final rawDelta = prefs.getString(_kCacheDelta);
      if (rawDelta != null && rawDelta.isNotEmpty) {
        base = _mesclar(base, await compute(_decodificarTermos, rawDelta));
      }
      if (mounted && base.isNotEmpty) {
        setState(() {
          _definirTermos(base);
          _lotesCarregados = base.length;
          _carregando = false;
          _erroCarregar = false;
        });
      }
    } catch (erro, stack) {
      registrarErroEstudos(erro, stack, 'dicionario');
      if (mounted) {
        setState(() {
          _carregando = false;
          _erroCarregar = _termos.isEmpty;
        });
      }
      return;
    }
    if (supabaseAnonKeyVacatio.isEmpty || base.isEmpty) {
      if (mounted) setState(() => _carregando = false);
      return;
    }
    // Banco e atualizacao em segundo plano, bem depois da entrada:
    // nunca compete com a transicao nem com a primeira lista.
    // Com prazo: delta fresco de menos de 24 horas nao baixa
    // os ate 10 mil termos de novo a cada abertura.
    var fresco = false;
    try {
      final prefs = await SharedPreferences.getInstance();
      final em = prefs.getInt('${_kCacheDelta}_em') ?? 0;
      fresco = DateTime.now().millisecondsSinceEpoch - em <
          const Duration(hours: 24).inMilliseconds;
    } catch (_) {}
    if (!fresco) {
      unawaited(Future<void>.delayed(const Duration(milliseconds: 1200),
          () => _atualizarDoBanco(base)));
    }
  }

  Future<void> _atualizarDoBanco(List<TermoDicionario> base) async {
    if (!mounted) return;
    try {
      final doBanco = <TermoDicionario>[];
      // PostgREST entrega no maximo 1.000 por pagina. Sem paginar, a
      // base viva cortava o dicionario e substituia a reserva inteira.
      for (var inicio = 0; inicio < 10000; inicio += 1000) {
        List<dynamic> data;
        try {
          data = await Supabase.instance.client
              .from('dicionario_juridico')
              .select(
                  'letra,palavra,significado,exemplo_pratico,categoria,latim,traducao_latim,popularidade,audio_url')
              .order('palavra', ascending: true)
              .range(inicio, inicio + 999)
              .timeout(const Duration(seconds: 12));
        } catch (erro, stack) {
          registrarErroEstudos(erro, stack, 'dicionario-banco-colunas');
          data = await Supabase.instance.client
              .from('dicionario_juridico')
              .select('letra,palavra,significado,exemplo_pratico')
              .order('palavra', ascending: true)
              .range(inicio, inicio + 999)
              .timeout(const Duration(seconds: 12));
        }
        final pagina = await compute(_decodificarLinhasBanco, data);
        doBanco.addAll(pagina);
        if (pagina.length < 1000) break;
        await Future<void>.delayed(Duration.zero);
      }
      if (doBanco.isEmpty || !mounted) return;
      final mesclados = _mesclar(_termos.isEmpty ? base : _termos, doBanco);
      // Guarda so o que o banco mudou ou acrescentou, nao os 5.000.
      final basePorPalavra = {
        for (final t in base) t.palavraNormalizada: t,
      };
      final delta = doBanco.where((t) {
        final antigo = basePorPalavra[t.palavraNormalizada];
        return antigo == null ||
            antigo.significado != t.significado ||
            antigo.exemplo != t.exemplo ||
            antigo.audioUrl != t.audioUrl;
      }).toList();
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
          _kCacheDelta, await compute(_codificarTermos, delta));
      await prefs.setInt(
          '${_kCacheDelta}_em', DateTime.now().millisecondsSinceEpoch);
      if (mounted) {
        setState(() {
          _definirTermos(mesclados);
          _carregando = false;
        });
      }
    } catch (erro, stack) {
      registrarErroEstudos(erro, stack, 'dicionario-banco');
      if (mounted && _termos.isEmpty) {
        setState(() {
          _carregando = false;
          _erroCarregar = true;
        });
      }
    }
  }

  List<TermoDicionario> _mesclar(
      List<TermoDicionario> atuais, List<TermoDicionario> novos) {
    final porPalavra = <String, TermoDicionario>{
      for (final t in atuais) t.palavraNormalizada: t,
    };
    for (final t in novos) {
      final chave = t.palavraNormalizada;
      final antigo = porPalavra[chave];
      // Linha antiga do banco sem categoria e audio nao apaga os
      // metadados completos da reserva embutida.
      porPalavra[chave] = antigo == null || t.audioUrl.isNotEmpty
          ? t
          : TermoDicionario(
              t.letra,
              t.palavra,
              t.significado,
              t.exemplo,
              categoria: antigo.categoria,
              latim: antigo.latim,
              traducaoLatim: antigo.traducaoLatim,
              popularidade: antigo.popularidade,
              audioUrl: antigo.audioUrl,
            );
    }
    return porPalavra.values.toList()
      ..sort((a, b) => a.palavraNormalizada.compareTo(b.palavraNormalizada));
  }

  List<TermoDicionario> get _filtrados {
    final q = _norm(_busca.trim());
    final chave = '$_versaoTermos|$_categoria|$q|$_versaoCliques';
    final cache = _filtradosCache;
    if (cache != null && _chaveFiltroCache == chave) return cache;
    // Filtro e ordenacao rodam uma vez por mudanca real, nunca a
    // cada build. Busca usa o texto normalizado pronto do lote.
    final lista = _termos.where((t) {
      if (!_naCategoria(t, _categoria)) return false;
      if (q.isEmpty) return true;
      return t.textoBuscaNormalizado.contains(q);
    }).toList();
    if (_categoria == 'em-alta' && q.isEmpty) {
      lista.sort((a, b) {
        final pontosA = (_cliquesLocais[a.slug] ?? 0) * 1000 + a.popularidade;
        final pontosB = (_cliquesLocais[b.slug] ?? 0) * 1000 + b.popularidade;
        final ordem = pontosB.compareTo(pontosA);
        return ordem != 0
            ? ordem
            : a.palavraNormalizada.compareTo(b.palavraNormalizada);
      });
      final emAlta = lista.take(200).toList();
      _filtradosCache = emAlta;
      _chaveFiltroCache = chave;
      return emAlta;
    }
    _filtradosCache = lista;
    _chaveFiltroCache = chave;
    return lista;
  }

  void _abrirTermo(TermoDicionario termo) {
    _cliquesLocais[termo.slug] = (_cliquesLocais[termo.slug] ?? 0) + 1;
    _versaoCliques++;
    SharedPreferences.getInstance().then(
        (prefs) => prefs.setString(_kCliques, jsonEncode(_cliquesLocais)));
    Supabase.instance.client.rpc('increment_dicionario_click',
        params: {'p_palavra': termo.palavra}).then((_) {}, onError: (_) {});
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF2E3036),
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      builder: (_) => _FolhaTermo(termo, _termos, onRelacionado: (t) {
        Navigator.pop(context);
        _abrirTermo(t);
      }),
    );
  }

  @override
  Widget build(BuildContext context) {
    final desktop = MediaQuery.sizeOf(context).width >= 1024;
    // Margem padrao dos paineis do inicio e do Blog.
    final margem = desktop ? 32.0 : 20.0;
    final filtrados = _filtrados;
    final contagens = _contagens;
    return Container(
      color: _fundo,
      child: CustomScrollView(
          scrollCacheExtent: const ScrollCacheExtent.pixels(180),
          slivers: [
        // Painel azul grudado no topo, sem cabecalho acima.
        SliverToBoxAdapter(child: Container(
          // Altura padrao da capa do inicio: 225 desktop, 250 celular.
          height: alturaPainelImagemEstudos(context),
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF1E3A8A), _azul, Color(0xFF0B1B3A)],
              stops: [0, 0.55, 1],
            ),
            borderRadius: BorderRadius.vertical(bottom: Radius.circular(32)),
          ),
          clipBehavior: Clip.antiAlias,
          child: Stack(children: [
            Positioned(
              right: -64,
              top: -64,
              child: Container(
                width: 256,
                height: 256,
                decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                        color: Colors.white.withValues(alpha: 0.10),
                        width: 34)),
              ),
            ),
            Positioned(
              right: 32,
              top: 28,
              child: Icon(Icons.balance,
                  size: 80, color: Colors.white.withValues(alpha: 0.07)),
            ),
            // Mesmo brilho do painel inicial, na cor azul do
            // Dicionario: luz surgindo por baixo e itens juridicos
            // subindo, balanca, martelo, livro e brasas.
            const Positioned.fill(
                child: BrilhoAmbiente(
                    corDestaque: _azul,
                    veuLeitura: true,
                    protegerTituloEsquerda: true)),
            const Positioned.fill(
                child: BrilhoDiscretoVacatio(
                    alfa: .10, repetir: false)),
            Padding(
              padding: EdgeInsets.fromLTRB(margem, 20, margem, 36),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Voltar padrao: um circulo so com seta, igual Blog.
                    Semantics(
                      button: true,
                      label: 'Voltar',
                      child: BotaoVoltarEstudos(onPressed: () => Navigator.maybePop(context)),
                    ),
                    const Spacer(),
                    const Icon(Icons.menu_book_outlined,
                        size: 30, color: Color(0xFFBFDBFE)),
                    const SizedBox(height: 8), 
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text('Dicionário Jurídico',
                          maxLines: 1,
                          style: TextStyle(
                              fontFamily: 'PlayfairDisplay',
                              fontStyle: FontStyle.italic,
                              fontSize: desktop ? 34 : 26,
                              fontWeight: FontWeight.w400,
                              color: Colors.white,
                              height: 1.05)),
                    ),
                    const SizedBox(height: 12),
                    Row(children: [
                      Container(
                          width: 2,
                          height: 36,
                          decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.70),
                              borderRadius: BorderRadius.circular(999))),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          _termos.isNotEmpty
                              ? '${_termos.length} termos do Direito explicados em linguagem simples, com exemplo prático.'
                              : 'Termos do Direito explicados em linguagem simples, com exemplo prático.',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                              fontFamily: 'PlayfairDisplay',
                              fontStyle: FontStyle.italic,
                              fontSize: 14,
                              color: Colors.white.withValues(alpha: 0.85),
                              height: 1.4),
                        ),
                      ),
                    ]),
                  ]),
            ),
          ]),
        )),
        // Busca so preta, sem faixa cinza atras do campo.
        SliverToBoxAdapter(child: Container(
          margin: const EdgeInsets.only(top: 0),
          padding: EdgeInsets.fromLTRB(margem, 20, margem, 20),
          color: Colors.black,
          child: desktop
              ? Row(children: [
                  const Expanded(child: _TextoBusca()),
                  SizedBox(width: 560, child: _campoBusca()),
                ])
              : Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const _TextoBusca(),
                  const SizedBox(height: 16),
                  _campoBusca(),
                ]),
        )),
        // Alternancia encosta na direita, sem margem final, com o
        // proximo item cortado na borda e sensacao de infinito.
        SliverToBoxAdapter(child: Padding(
          padding: EdgeInsets.fromLTRB(margem, 24, 0, 0),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            SingleChildScrollView(
              key: const Key('dicionario-alternancia-infinita'),
              scrollDirection: Axis.horizontal,
              physics: fisicaCarrosselEstudos,
              child: Row(children: [
                for (final c in _categorias)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: GestureDetector(
                      onTap: () => setState(() {
                              _categoria = c.$1;
                              _visiveis = _pagina;
                            }),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 9),
                        decoration: BoxDecoration(
                            color: _categoria == c.$1
                                ? _azul
                                : Colors.black,
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(
                                color: Colors.white.withValues(alpha: 0.10))),
                        child: Text(
                            '${c.$2} ${contagens[c.$1] ?? 0}',
                            style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w400,
                                color: _categoria == c.$1
                                    ? Colors.white
                                    : _muted)),
                      ),
                    ),
                  ),
              ]),
            ),
            const SizedBox(height: 16),
            // Motion studio: bolhas das categorias reais, peso pela
            // contagem real, toque troca a mesma categoria dos chips.
            BolhasTemasMotion(
              altura: 240,
              raio: 34,
              temas: [
                for (final c in _categorias.take(10))
                  TemaBolhaEstudos(
                    c.$2,
                    _azul,
                    peso: 1 + ((contagens[c.$1] ?? 0) / 500).clamp(0, 1),
                  ),
              ],
              selecionados: {
                for (var i = 0; i < 10 && i < _categorias.length; i++)
                  if (_categorias[i].$1 == _categoria) i,
              },
              onAlternar: (i) => setState(() {
                _categoria = _categorias[i].$1;
                _visiveis = _pagina;
              }),
            ),
            const SizedBox(height: 16),
            Text(
                _carregando && _termos.isEmpty
                    ? 'Carregando termos em lotes... $_lotesCarregados de 5000'
                    : '${filtrados.length} ${filtrados.length == 1 ? 'termo' : 'termos'}',
                style: TextStyle(
                    fontSize: 11, color: Colors.white.withValues(alpha: 0.45))),
            const SizedBox(height: 12),
          ]),
        )),
        if (_carregando && _termos.isEmpty)
          SliverPadding(
            padding: EdgeInsets.fromLTRB(margem, 0, margem, 110),
            sliver: SliverList.builder(
              itemCount: 4,
              itemBuilder: (context, i) => Container(
                  height: 86,
                  margin: const EdgeInsets.only(bottom: 10),
                  decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.06),
                      borderRadius: BorderRadius.circular(20)),
                ),
            ),
          )
        else if (_erroCarregar && _termos.isEmpty)
          SliverToBoxAdapter(
              child: ErroTentarDeNovo(onTentar: _abrir))
        else if (filtrados.isEmpty)
          SliverPadding(
            padding: EdgeInsets.fromLTRB(margem, 0, margem, 110),
            sliver: SliverToBoxAdapter(child: Container(
                width: double.infinity,
                padding:
                    const EdgeInsets.symmetric(horizontal: 24, vertical: 48),
                decoration: BoxDecoration(
                    color: const Color(0xFF2E3036),
                    borderRadius: BorderRadius.circular(28),
                    border: Border.all(
                        color: Colors.white.withValues(alpha: 0.10))),
                child: Column(children: [
                  const Icon(Icons.menu_book_outlined,
                      size: 44, color: _azulClaro),
                  const SizedBox(height: 12),
                  Text(
                      _termos.isEmpty
                          ? 'Os termos estão sendo preparados. Volte daqui a pouco.'
                          : 'Nenhum termo encontrado para essa busca.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                          fontSize: 14,
                          color: Colors.white.withValues(alpha: 0.60))),
                ]),
              )),
          )
        else
          SliverPadding(
            padding: EdgeInsets.fromLTRB(margem, 0, margem, 110),
            sliver: SliverList.builder(
              addAutomaticKeepAlives: false,
              itemCount: (filtrados.length > _visiveis ? _visiveis : filtrados.length) +
                  (filtrados.length > _visiveis ? 1 : 0),
              itemBuilder: (context, i) {
                if (i >= _visiveis) {
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 24),
                    child: OutlinedButton(
                      onPressed: () =>
                          setState(() => _visiveis += _pagina),
                      child: Text(
                          'Mostrar mais termos (${filtrados.length - _visiveis} restantes)'),
                    ),
                  );
                }
                final t = filtrados[i];
                return RepaintBoundary(
                    child: GestureDetector(
                  onTap: () => _abrirTermo(t),
                  child: Container(
                    width: double.infinity,
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                        color: const Color(0xFF2E3036),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                            color: Colors.white.withValues(alpha: 0.08))),
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(children: [
                            Expanded(
                              child: Text(t.palavra,
                                  style: const TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w400,
                                      color: Colors.white)),
                            ),
                            if (t.letra.isNotEmpty)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 8, vertical: 3),
                                decoration: BoxDecoration(
                                    color: _azul.withValues(alpha: 0.18),
                                    borderRadius: BorderRadius.circular(999)),
                                child: Text(t.letra.toUpperCase(),
                                    style: const TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w400,
                                        color: _azulClaro)),
                              ),
                          ]),
                          const SizedBox(height: 6),
                          Text(t.significado,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                  fontSize: 13.5,
                                  height: 1.45,
                                  color: Colors.white.withValues(alpha: 0.65))),
                          const SizedBox(height: 10),
                          Wrap(spacing: 6, runSpacing: 6, children: [
                            _SeloTermo(rotuloCategoriaDicionario(t.categoria)),
                            if (t.latim) const _SeloTermo('Latim'),
                            if (t.audioUrl.isNotEmpty)
                              const _SeloTermo('Com narração'),
                          ]),
                        ]),
                  ),
                ));
              },
            ),
          ),
      ]),
    );
  }

  Widget _campoBusca() => Row(children: [
        Expanded(
          child: Container(
            height: 54,
            decoration: BoxDecoration(
                color: Colors.black,
                borderRadius: BorderRadius.circular(999),
                border:
                    Border.all(color: Colors.white.withValues(alpha: 0.15))),
            child: Row(children: [
              Container(
                width: 40,
                height: 40,
                margin: const EdgeInsets.only(left: 10),
                decoration:
                    const BoxDecoration(shape: BoxShape.circle, color: _azul),
                child: const Icon(Icons.search, size: 20, color: Colors.white),
              ),
              Expanded(
                child: TextField(
                  controller: _ctrlBusca,
                  style: const TextStyle(color: Colors.white, fontSize: 14),
                  decoration: InputDecoration(
                    hintText: _ouvindo
                        ? 'Ouvindo...'
                        : 'Ex.: usucapião, habeas corpus, dolo',
                    hintStyle:
                        TextStyle(color: Colors.white.withValues(alpha: 0.65)),
                    border: InputBorder.none,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 12),
                  ),
                  onChanged: (v) => setState(() {
                        _busca = v;
                        _visiveis = _pagina;
                      }),
                ),
              ),
              if (_busca.isNotEmpty)
                IconButton(
                    tooltip: 'Limpar busca',
                    onPressed: () => setState(() {
                          _busca = '';
                          _ctrlBusca.clear();
                        }),
                    icon: const Icon(Icons.close,
                        size: 18, color: Colors.white70)),
            ]),
          ),
        ),
        if (_ouvindo) ...[
          const SizedBox(width: 8),
          const MedidorNivelVoz(
              cor: Color(0xFF38BDF8), rotulo: 'Ouvindo no Dicionário'),
        ],
        const SizedBox(width: 8),
        GestureDetector(
          key: const Key('dicionario-busca-voz'),
          onTap: _alternarVoz,
          child: Container(
            width: 54,
            height: 54,
            decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: _ouvindo ? const Color(0xFFDC2626) : _azul),
            child: Icon(_ouvindo ? Icons.mic_off : Icons.mic,
                color: Colors.white, size: 22),
          ),
        ),
      ]);
}

class _SeloTermo extends StatelessWidget {
  const _SeloTermo(this.texto);
  final String texto;
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: _azul.withValues(alpha: 0.14),
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: _azul.withValues(alpha: 0.28)),
        ),
        child: Text(texto,
            style: const TextStyle(
                fontSize: 11, fontWeight: FontWeight.w400, color: _azulClaro)),
      );
}

class _TextoBusca extends StatelessWidget {
  const _TextoBusca();
  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Buscar termo',
              style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w400,
                  color: Colors.white.withValues(alpha: 0.95))),
          const SizedBox(height: 2),
          Text('Digite a palavra ou fale, a gente explica sem juridiquês',
              style: TextStyle(
                  fontSize: 12.5, color: Colors.white.withValues(alpha: 0.50))),
        ],
      );
}

class _FolhaTermo extends StatelessWidget {
  const _FolhaTermo(this.termo, this.todos, {required this.onRelacionado});
  final TermoDicionario termo;
  final List<TermoDicionario> todos;
  final void Function(TermoDicionario) onRelacionado;

  @override
  Widget build(BuildContext context) {
    final relacionados = todos
        .where((t) =>
            t.palavra != termo.palavra &&
            (t.categoria == termo.categoria ||
                (termo.latim && t.latim)))
        .take(6)
        .toList();
    return _SemMiniplayerGlobalDuplicado(
        child: SizedBox(
      height: MediaQuery.sizeOf(context).height * 0.88,
      child: Column(children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(24, 22, 24, 22),
          decoration: const BoxDecoration(
            gradient: LinearGradient(
                colors: [Color(0xFF1E3A8A), _azul, Color(0xFF0B1B3A)]),
            borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
          ),
          child: Row(children: [
            Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('DICIONÁRIO JURÍDICO',
                        style: TextStyle(
                            fontSize: 10,
                            letterSpacing: 2,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFFBFDBFE))),
                    const SizedBox(height: 6),
                    Text(termo.palavra,
                        style: const TextStyle(
                            fontFamily: 'PlayfairDisplay',
                            fontStyle: FontStyle.italic,
                            fontSize: 30,
                            fontWeight: FontWeight.w700,
                            color: Colors.white)),
                  ]),
            ),
            IconButton(
                tooltip: 'Copiar termo',
                onPressed: () async {
                  await Clipboard.setData(ClipboardData(
                      text: '${termo.palavra}\n\n${termo.significado}'));
                  if (context.mounted) {
                    ScaffoldMessenger.of(context)
                        .showSnackBar(const SnackBar(content: Text('Copiado')));
                  }
                },
                icon: const Icon(Icons.copy, color: Colors.white)),
            IconButton(
                tooltip: 'Fechar',
                onPressed: () => Navigator.pop(context),
                icon: const Icon(Icons.close, color: Colors.white)),
          ]),
        ),
        Expanded(
          child: ListView(
              padding: const EdgeInsets.fromLTRB(24, 22, 24, 40),
              children: [
                Wrap(spacing: 6, runSpacing: 6, children: [
                  _SeloTermo(rotuloCategoriaDicionario(termo.categoria)),
                  if (termo.latim) const _SeloTermo('Latim'),
                  if (termo.audioUrl.isNotEmpty)
                    const _SeloTermo('Narração Placid Sandbar'),
                ]),
                if (termo.traducaoLatim.isNotEmpty) ...[
                  const SizedBox(height: 14),
                  Text('Tradução: ${termo.traducaoLatim}',
                      style: TextStyle(
                          fontSize: 15,
                          fontStyle: FontStyle.italic,
                          color: Colors.white.withValues(alpha: 0.82))),
                ],
                const SizedBox(height: 16),
                if (termo.audioUrl.isNotEmpty)
                  _OuvirTermoPlayer(termo: termo)
                else
                  const Text('Narração deste termo em produção.',
                      style: TextStyle(fontSize: 13, color: _muted)),
                const SizedBox(height: 24),
                const Text('Definição',
                    style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 1,
                        color: _azulClaro)),
                const SizedBox(height: 10),
                Text(termo.significado,
                    style: TextStyle(
                        fontSize: 16,
                        height: 1.65,
                        color: Colors.white.withValues(alpha: 0.90))),
                if (termo.exemplo.isNotEmpty) ...[
                  const SizedBox(height: 26),
                  const Text('Exemplo prático',
                      style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 1,
                          color: _azulClaro)),
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                        color: _azul.withValues(alpha: 0.10),
                        borderRadius: BorderRadius.circular(18),
                        border:
                            Border.all(color: _azul.withValues(alpha: 0.25))),
                    child: TextoGrifadoMotion(
                        texto: termo.exemplo,
                        marcas: [
                          if (termo.exemplo
                                  .toLowerCase()
                                  .indexOf(termo.palavra.toLowerCase()) >=
                              0)
                            MarcaTextoEstudos(
                              termo.exemplo
                                  .toLowerCase()
                                  .indexOf(termo.palavra.toLowerCase()),
                              termo.exemplo
                                      .toLowerCase()
                                      .indexOf(termo.palavra.toLowerCase()) +
                                  termo.palavra.length,
                              _azulClaro,
                            ),
                        ],
                        estilo: TextStyle(
                            fontSize: 15,
                            height: 1.6,
                            color: Colors.white.withValues(alpha: 0.88)),
                      ),
                  ),
                ],
                if (relacionados.isNotEmpty) ...[
                  const SizedBox(height: 26),
                  const Text('Termos relacionados',
                      style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 1,
                          color: _azulClaro)),
                  const SizedBox(height: 12),
                  Wrap(spacing: 8, runSpacing: 8, children: [
                    for (final r in relacionados)
                      GestureDetector(
                        onTap: () => onRelacionado(r),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 14, vertical: 9),
                          decoration: BoxDecoration(
                              color: Colors.black,
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(
                                  color: Colors.white.withValues(alpha: 0.10))),
                          child: Text(r.palavra,
                              style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w400,
                                  color: Colors.white)),
                        ),
                      ),
                  ]),
                ],
              ]),
        ),
      ]),
        ));
  }
}

/// Enquanto a folha do termo esta aberta, a capsula global some:
/// a barra do termo mora no lugar do botao Ouvir termo, sem duplicar
/// nem cobrir a definicao. Fechou a folha, a capsula global volta
/// se o audio continuar tocando atras.
class _SemMiniplayerGlobalDuplicado extends StatelessWidget {
  const _SemMiniplayerGlobalDuplicado({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) =>
      OcultarMiniplayerEnquantoRotaAtualEstudos(child: child);
}

/// O botao Ouvir termo se transforma na propria barra flutuante do
/// player, no mesmo lugar, ordem de Mason em 2026-12-19 a partir do
/// print com o botao vermelho e a capsula cobrindo a definicao.
/// Tocou, o botao vira a capsula com titulo, subtitulo, progresso,
/// play e pausa e fechar. Fechou no X, volta a ser botao. Reabriu o
/// termo com o audio tocando, ja nasce barra, sem botao duplicado.
class _OuvirTermoPlayer extends StatelessWidget {
  const _OuvirTermoPlayer({required this.termo});
  final TermoDicionario termo;

  @override
  Widget build(BuildContext context) {
    final player = PlayerGlobalVacatio.instancia;
    final semAnimacao = MediaQuery.disableAnimationsOf(context);
    return ListenableBuilder(
      listenable: player,
      builder: (context, _) {
        final tocandoEsteTermo =
            player.faixaAtual?.id == 'dicionario:${termo.slug}';
        return AnimatedSwitcher(
          duration: semAnimacao
              ? Duration.zero
              : const Duration(milliseconds: 320),
          switchInCurve: Curves.easeOutCubic,
          switchOutCurve: Curves.easeInCubic,
          transitionBuilder: (child, animation) => FadeTransition(
            opacity: animation,
            child: ScaleTransition(
              scale: Tween<double>(begin: 0.96, end: 1).animate(animation),
              child: child,
            ),
          ),
          child: tocandoEsteTermo
              ? const MiniplayerGlobalVacatio(
                  key: ValueKey('dicionario-player-termo'),
                  ignorarOcultacaoGlobal: true,
                  recuoHorizontal: 0,
                )
              : SizedBox(
                  key: const ValueKey('dicionario-botao-ouvir'),
                  width: double.infinity,
                  height: 56,
                  child: FilledButton.icon(
                    key: const Key('dicionario-ouvir-termo'),
                    style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(56),
                    ),
                    onPressed: () => player.tocarFaixa(
                      FaixaPlayerGlobal(
                        id: 'dicionario:${termo.slug}',
                        titulo: termo.palavra,
                        subtitulo:
                            'Dicionário Jurídico, ${rotuloCategoriaDicionario(termo.categoria)}',
                        url: termo.audioUrl,
                        cor: _azul,
                        icone: Icons.translate_outlined,
                        resumo: termo.significado,
                      ),
                    ),
                    icon: const Icon(Icons.play_arrow),
                    label: const Text('Ouvir termo'),
                  ),
                ),
        );
      },
    );
  }
}
