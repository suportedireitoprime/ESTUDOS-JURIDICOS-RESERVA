import 'dart:async';
import 'tema_estudos.dart' show BotaoVoltarEstudos;

import 'package:flutter/painting.dart' show WebHtmlElementStrategy;
import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'auth_config.dart';
import 'conta_comum.dart' show ehEmailAdminVacatio;
import 'suporte_chamados.dart'
    show SupabaseSuporteChamadosGateway, TelaConversaSuporteEstudos, TelaSuporteChamadosEstudos;
import 'design_vacatio.dart' show voltarEstudos;
import 'notificacoes_conta.dart';
import 'notificacoes_modelo.dart';
export 'notificacoes_modelo.dart';
import 'registro_erros.dart';
import 'motion_conta_estudos.dart';

const _principal = Color(0xFFE61942);
const _fundo = Color(0xFF181819);
const _card = Color(0xFF2E3036);

/// Abre a central em tela toda, deslizando da esquerda para a
/// direita, ordem de Wesley em 2026-12-25 a partir do sino do
/// painel. Nao e folha de baixo nem dialogo: e pagina cheia, com
/// fundo solido, igual as outras paginas do aplicativo.
Future<void> abrirCentralNotificacoesEstudos(
  BuildContext context, {
  AbrirItemNotificacaoEstudos? onAbrirItem,
  CarregadorNotificacoesEstudos? carregarItens,
}) {
  return Navigator.of(context).push<void>(
    PageRouteBuilder<void>(
      settings: const RouteSettings(name: '/notificacoes'),
      opaque: true,
      transitionDuration: const Duration(milliseconds: 320),
      reverseTransitionDuration: const Duration(milliseconds: 280),
      pageBuilder: (_, __, ___) =>
          TelaCentralNotificacoes(
            onAbrirItem: onAbrirItem,
            carregarItens: carregarItens,
          ),
      transitionsBuilder: (_, animation, __, child) {
        final curva =
            CurvedAnimation(parent: animation, curve: Curves.easeOutCubic);
        return SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(-1.0, 0.0),
            end: Offset.zero,
          ).animate(curva),
          child: child,
        );
      },
    ),
  );
}

String _texto(Object? valor) => valor?.toString().trim() ?? '';

String _rotuloFonteNoticia(String fonte) => switch (fonte) {
      'gran_oab' => 'Gran OAB',
      'gran_concursos' => 'Gran Concursos',
      'migalhas' => 'Migalhas',
      '' => 'Notícia jurídica',
      _ => fonte,
    };

/// Capa real da noticia: imagem_url normalizada para https e,
/// se vier vazia, a primeira imagem embutida no conteudo que ja
/// veio na linha. O RSS do Gran nem sempre traz thumbnail, a
/// imagem vai dentro do conteudo, igual ao feed de noticias.
/// Sem capa real devolve null, sem inventar imagem.
String? capaNotificacaoDeLinha(Map<dynamic, dynamic> r) {
  String normalizar(Object? valor) {
    var url = _texto(valor).replaceAll('&amp;', '&');
    if (url.startsWith('//')) url = 'https:$url';
    if (url.startsWith('http://')) url = 'https://${url.substring(7)}';
    return url.startsWith('https://') ? url : '';
  }

  final direta = normalizar(r['imagem_url']);
  if (direta.isNotEmpty) return direta;
  final padrao = RegExp(
      r'!\[[^\]]*\]\((https://[^)\s]+)[^)]*\)|<img[^>]+src=["\x27](https://[^"\x27]+)');
  for (final campo in const ['conteudo_md', 'resumo']) {
    final achado = padrao.firstMatch(_texto(r[campo]));
    final capa = normalizar(achado?.group(1) ?? achado?.group(2));
    if (capa.isNotEmpty &&
        !capa.toLowerCase().contains('logo') &&
        !capa.toLowerCase().contains('gravatar')) {
      return capa;
    }
  }
  return null;
}

/// Linha achatada da central: cabecalho de grupo, Hoje, Ontem ou
/// Anteriores, ou um item. O builder monta so o perto da tela em
/// vez dos cerca de 320 cards de uma vez.
class _LinhaNotificacao {
  const _LinhaNotificacao.grupo(this.grupo, {required this.primeira})
      : item = null;
  const _LinhaNotificacao.item(this.item)
      : grupo = null,
        primeira = false;
  final String? grupo;
  final bool primeira;
  final ItemNotificacaoEstudos? item;
}

class TelaCentralNotificacoes extends StatefulWidget {
  const TelaCentralNotificacoes({
    super.key,
    this.carregarItens,
    this.onAbrirItem,
    this.agora,
  });

  final CarregadorNotificacoesEstudos? carregarItens;
  final AbrirItemNotificacaoEstudos? onAbrirItem;
  final DateTime? agora;

  @override
  State<TelaCentralNotificacoes> createState() =>
      _TelaCentralNotificacoesState();
}

class _TelaCentralNotificacoesState extends State<TelaCentralNotificacoes> {
  // Ultima lista conhecida na memoria, regra 620: reabrir o
  // sino mostra o conteudo no primeiro quadro, rede atualiza
  // em segundo plano sem spinner.
  static List<ItemNotificacaoEstudos> _cacheMemoria = const [];
  static Set<String> _cacheLidas = const {};
  List<ItemNotificacaoEstudos> _itens = _cacheMemoria;
  Set<String> _lidas = _cacheLidas;
  String _filtro = 'todas';
  bool _carregando = _cacheMemoria.isEmpty;
  bool _erro = false;
  RealtimeChannel? _canal;
  Timer? _atualizacaoAutomatica;
  Timer? _recargaRealtime;
  bool _rotaAtual = true;

  DateTime get _agora => widget.agora ?? DateTime.now();

  // Contagens, visiveis e linhas achatadas memoizados numa
  // passagem so, refeitos apenas quando itens, lidas, filtro ou
  // o dia mudam. Antes cada build varria a lista inteira varias
  // vezes, uma por contagem, e montava todos os cards.
  List<ItemNotificacaoEstudos>? _cacheItens;
  Set<String>? _cacheLidasRef;
  String? _cacheFiltro;
  String? _cacheDia;
  int _naoLidas = 0;
  int _totalNoticias = 0;
  int _totalBoletins = 0;
  int _totalSuporte = 0;
  List<ItemNotificacaoEstudos> _visiveis = const [];
  List<_LinhaNotificacao> _linhas = const [];
  // Limite visual: monta 30 linhas por vez, cabecalhos e cards,
  // com Mostrar mais para o resto. Antes os cerca de 320 cards
  // montavam todos de uma vez na abertura.
  static const _passoLinhas = 30;
  int _limiteLinhas = _passoLinhas;

  void _atualizarMemo() {
    final agora = _agora;
    final dia = '${agora.year}-${agora.month}-${agora.day}';
    if (identical(_cacheItens, _itens) &&
        identical(_cacheLidasRef, _lidas) &&
        _cacheFiltro == _filtro &&
        _cacheDia == dia) {
      return;
    }
    if (!identical(_cacheItens, _itens) || _cacheFiltro != _filtro) {
      _limiteLinhas = _passoLinhas;
    }
    _cacheItens = _itens;
    _cacheLidasRef = _lidas;
    _cacheFiltro = _filtro;
    _cacheDia = dia;
    var naoLidas = 0;
    var noticias = 0;
    var boletins = 0;
    var suporte = 0;
    final tipoFiltro = switch (_filtro) {
      'noticias' => 'noticia',
      'boletins' => 'boletim',
      'suporte' => 'suporte',
      _ => null,
    };
    final visiveis = <ItemNotificacaoEstudos>[];
    for (final item in _itens) {
      if (!_lidas.contains(item.id)) naoLidas++;
      switch (item.tipo) {
        case 'noticia':
          noticias++;
        case 'boletim':
          boletins++;
        case 'suporte':
          suporte++;
      }
      if (tipoFiltro == null || item.tipo == tipoFiltro) {
        visiveis.add(item);
      }
    }
    _naoLidas = naoLidas;
    _totalNoticias = noticias;
    _totalBoletins = boletins;
    _totalSuporte = suporte;
    _visiveis = visiveis;
    final linhas = <_LinhaNotificacao>[];
    String? grupoAtual;
    for (final item in visiveis) {
      final grupo = _grupo(item);
      if (grupo != grupoAtual) {
        linhas.add(
            _LinhaNotificacao.grupo(grupo, primeira: linhas.isEmpty));
        grupoAtual = grupo;
      }
      linhas.add(_LinhaNotificacao.item(item));
    }
    _linhas = linhas;
  }

  @override
  void initState() {
    super.initState();
    _carregar();
    _ligarAtualizacaoAoVivo();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _rotaAtual = ModalRoute.of(context)?.isCurrent ?? true;
  }

  @override
  void dispose() {
    _atualizacaoAutomatica?.cancel();
    _recargaRealtime?.cancel();
    final canal = _canal;
    if (canal != null) {
      try {
        Supabase.instance.client.removeChannel(canal);
      } catch (erro, stack) {
        registrarErroEstudos(erro, stack, 'notificacoes_realtime');
      }
    }
    super.dispose();
  }

  /// Noticia que chega com a central aberta entra sem fechar a
  /// tela. O canal de tempo real avisa na hora quando a replicacao
  /// das tabelas esta ligada na VPS e a recarga silenciosa de um
  /// minuto cobre o caso em que ela nao esta, sem piscar a tela.
  void _ligarAtualizacaoAoVivo() {
    if (widget.carregarItens != null) return;
    _atualizacaoAutomatica = Timer.periodic(
      const Duration(minutes: 1),
      (_) => _carregar(silencioso: true),
    );
    if (supabaseAnonKeyVacatio.isEmpty) return;
    try {
      void agendarRecarga(PostgresChangePayload _) {
        _recargaRealtime?.cancel();
        _recargaRealtime = Timer(
          const Duration(milliseconds: 600),
          () => _carregar(silencioso: true),
        );
      }

      _canal = Supabase.instance.client
          .channel('central-notificacoes-estudos')
          .onPostgresChanges(
            event: PostgresChangeEvent.all,
            schema: 'public',
            table: 'noticias_juridicas',
            callback: agendarRecarga,
          )
          .onPostgresChanges(
            event: PostgresChangeEvent.all,
            schema: 'public',
            table: 'boletins_juridicos',
            callback: agendarRecarga,
          )
          .onPostgresChanges(
            event: PostgresChangeEvent.all,
            schema: 'public',
            table: 'suporte_chamados',
            callback: agendarRecarga,
          )
          .subscribe();
    } catch (erro, stack) {
      registrarErroEstudos(erro, stack, 'notificacoes_realtime');
    }
  }

  Future<List<ItemNotificacaoEstudos>> _buscarNoBanco() async {
    final lista = <ItemNotificacaoEstudos>[];
    if (supabaseAnonKeyVacatio.isEmpty) return lista;
    final cliente = Supabase.instance.client;

    try {
      List<dynamic> noticias;
      try {
        noticias = await cliente
            .from('noticias_juridicas')
            .select(
                'id,titulo,resumo,imagem_url,categoria,link,fonte,data_publicacao')
            .not('titulo', 'is', null)
            .order('data_publicacao', ascending: false)
            .limit(60);
      } catch (_) {
        // Banco ainda sem a coluna fonte: repete sem ela em vez de
        // esvaziar a central, igual ao feed de noticias.
        noticias = await cliente
            .from('noticias_juridicas')
            .select(
                'id,titulo,resumo,imagem_url,categoria,link,data_publicacao')
            .not('titulo', 'is', null)
            .order('data_publicacao', ascending: false)
            .limit(60);
      }
      final corte = _agora.subtract(const Duration(days: 15));
      final linksVistos = <String>{};
      for (final r in noticias.whereType<Map>()) {
        final titulo = _texto(r['titulo']);
        final dataIso = _texto(r['data_publicacao']);
        final data = DateTime.tryParse(dataIso)?.toLocal();
        if (titulo.isEmpty || data == null || data.isBefore(corte)) continue;
        final link = _texto(r['link']);
        if (link.isNotEmpty && !linksVistos.add(link)) continue;
        final fonte = _texto(r['fonte']);
        final categoria = _texto(r['categoria']);
        final resumo = _texto(r['resumo']);
        lista.add(ItemNotificacaoEstudos(
          id: 'noticia:${r['id']}',
          tipo: 'noticia',
          titulo: titulo,
          subtitulo: resumo.isNotEmpty
              ? resumo
              : (categoria.isEmpty ? 'Nova notícia jurídica' : categoria),
          dataIso: dataIso,
          destinoId: _texto(r['id']),
          imagemUrl: capaNotificacaoDeLinha(r),
          fonteLabel: _rotuloFonteNoticia(fonte),
        ));
      }
      // Noticia antiga sem imagem_url mas com imagem dentro do
      // conteudo: busca so o conteudo dessas linhas, sem pesar
      // a abertura com o conteudo das 60.
      final semCapa = lista
          .where((e) => e.tipo == 'noticia' && e.imagemUrl == null)
          .map((e) => e.destinoId)
          .where((id) => id.isNotEmpty)
          .toList();
      if (semCapa.isNotEmpty) {
        try {
          final linhas = await cliente
              .from('noticias_juridicas')
              .select('id,imagem_url,conteudo_md')
              .inFilter('id', semCapa)
              .limit(semCapa.length);
          final capas = <String, String?>{};
          for (final r in linhas.whereType<Map>()) {
            capas[_texto(r['id'])] = capaNotificacaoDeLinha(r);
          }
          for (var i = 0; i < lista.length; i++) {
            final item = lista[i];
            final capa = capas[item.destinoId];
            if (item.tipo == 'noticia' &&
                item.imagemUrl == null &&
                capa != null) {
              lista[i] = ItemNotificacaoEstudos(
                id: item.id,
                tipo: item.tipo,
                titulo: item.titulo,
                subtitulo: item.subtitulo,
                dataIso: item.dataIso,
                destinoId: item.destinoId,
                imagemUrl: capa,
                fonteLabel: item.fonteLabel,
                variante: item.variante,
              );
            }
          }
        } catch (_) {
          // Sem conteudo, a reserva elegante continua valendo.
        }
      }
    } catch (erro, stack) {
      registrarErroEstudos(erro, stack, 'notificacoes_noticias');
      rethrow;
    }

    try {
      // Boletins separados por tipo, regra 533: 20 de Leis, 20 de
      // Noticias e 20 de Concursos, sem misturar nem um tipo
      // empurrar o outro para fora da central.
      final boletins = <dynamic>[];
      // Os 3 tipos em paralelo, regra 620: em fila somavam 3
      // idas a rede no caminho da abertura.
      await Future.wait([
        for (final tipoBoletim in const ['juridico', 'noticias', 'concursos'])
          () async {
        try {
          boletins.addAll(await cliente
              .from('boletins_juridicos')
              .select(
                  'id,titulo,subtitulo,data_ref,tipo,status,thumbnail_url,created_at')
              .inFilter('status',
                  tipoBoletim == 'juridico' ? ['pronto', 'sem_leis'] : ['pronto'])
              .eq('tipo', tipoBoletim)
              .order('data_ref', ascending: false)
              .limit(20));
        } catch (_) {
          boletins.addAll(await cliente
              .from('boletins_juridicos')
              .select('id,titulo,subtitulo,data_ref,tipo')
              .inFilter('status', ['pronto'])
              .eq('tipo', tipoBoletim)
              .order('data_ref', ascending: false)
              .limit(20));
        }
          }(),
      ]);
      for (final r in boletins.whereType<Map>()) {
        final titulo = _texto(r['titulo']);
        if (titulo.isEmpty) continue;
        final tipo = _texto(r['tipo']);
        final criado = _texto(r['created_at']);
        final dataRef = _texto(r['data_ref']);
        lista.add(ItemNotificacaoEstudos(
          id: 'boletim:${r['id']}',
          tipo: 'boletim',
          titulo: titulo,
          subtitulo: _texto(r['subtitulo']).isEmpty
              ? 'Novo boletim disponível'
              : _texto(r['subtitulo']),
          // Ordem pela data do boletim, nao pela hora em que foi
          // gerado: gerar 20, 22, 21 e 23 de uma vez nao pode
          // embaralhar a lista, mais recente primeiro de verdade.
          dataIso: dataRef.isNotEmpty ? dataRef : criado,
          destinoId: _texto(r['id']),
          imagemUrl: _texto(r['thumbnail_url']).isEmpty
              ? null
              : _texto(r['thumbnail_url']),
          fonteLabel: switch (tipo) {
            'noticias' => 'Boletim de Notícias',
            'concursos' => 'Boletim de Concursos',
            _ => 'Boletim de Leis',
          },
          variante: switch (tipo) {
            'noticias' => 'noticias',
            'concursos' => 'concursos',
            _ => 'juridico',
          },
        ));
      }
    } catch (erro, stack) {
      // Boletim ainda nao publicado ou tabela ausente nao apaga as
      // noticias que ja chegaram na central.
      registrarErroEstudos(erro, stack, 'notificacoes_boletins');
    }

    try {
      final usuario = cliente.auth.currentUser;
      if (usuario != null) {
        final admin = ehEmailAdminVacatio(usuario.email);
        final chamados = await SupabaseSuporteChamadosGateway().listar(admin: admin);
        for (final chamado in chamados) {
          final naoLidas = chamado.naoLidas(admin: admin);
          if (naoLidas <= 0) continue;
          lista.add(ItemNotificacaoEstudos(
            id: 'suporte:${chamado.id}:${chamado.ultimaMensagemEm?.toIso8601String() ?? ''}',
            tipo: 'suporte',
            titulo: admin
                ? 'Chamado #${chamado.numero} de ${chamado.nome}'
                : 'Resposta no chamado #${chamado.numero}',
            subtitulo: chamado.ultimaMensagemResumo.isEmpty
                ? chamado.assunto
                : chamado.ultimaMensagemResumo,
            dataIso: chamado.ultimaMensagemEm?.toIso8601String() ?? '',
            destinoId: chamado.id,
            fonteLabel: 'Suporte',
            variante: admin ? 'admin' : 'usuario',
          ));
        }
      }
    } catch (erro, stack) {
      registrarErroEstudos(erro, stack, 'notificacoes_suporte');
    }

    lista.sort((a, b) {
      final dataA = a.data ?? DateTime.fromMillisecondsSinceEpoch(0);
      final dataB = b.data ?? DateTime.fromMillisecondsSinceEpoch(0);
      final ordem = dataB.compareTo(dataA);
      return ordem != 0 ? ordem : b.id.compareTo(a.id);
    });
    return lista;
  }

  Future<void> _carregar({bool silencioso = false}) async {
    // Recarga automatica nao roda com a central coberta por
    // noticia ou boletim aberto: consultava duas tabelas e
    // reconstruia a lista escondida a cada minuto.
    if (silencioso && !_rotaAtual) return;
    if (!silencioso && mounted && _itens.isEmpty) {
      setState(() {
        _carregando = true;
        _erro = false;
      });
    }
    try {
      if (_itens.isEmpty && widget.carregarItens == null) {
        final cache = await cacheItensNotificacoesEstudos();
        if (cache.isNotEmpty && mounted) {
          setState(() {
            _itens = cache;
            _carregando = false;
          });
        }
      }
      final futuroEstado = estadoNotificacoesEstudos();
      final futuroBuscados =
          widget.carregarItens?.call() ?? _buscarNoBanco();
      final estado = await futuroEstado;
      final apagadas = estado.apagadas;
      // Boletim visto completo entra como lido na central,
      // regra 533 emenda 21:43, sem depender de abrir a central.
      final lidas = {
        ...estado.lidas,
        for (final id in estado.lidas)
          if (id.startsWith('boletim-visto:'))
            'boletim:${id.substring('boletim-visto:'.length)}',
      };
      final buscados = await futuroBuscados;
      final lista = buscados.where((e) => !apagadas.contains(e.id)).toList()
        ..sort((a, b) {
          final dataA = a.data ?? DateTime.fromMillisecondsSinceEpoch(0);
          final dataB = b.data ?? DateTime.fromMillisecondsSinceEpoch(0);
          final ordem = dataB.compareTo(dataA);
          return ordem != 0 ? ordem : b.id.compareTo(a.id);
        });
      if (!mounted) return;
      _cacheMemoria = lista;
      _cacheLidas = lidas;
      setState(() {
        _itens = lista;
        _lidas = lidas;
        _carregando = false;
        _erro = false;
      });
      if (widget.carregarItens == null) {
        unawaited(gravarCacheItensNotificacoesEstudos(lista));
      }
      _atualizarMemo();
      await definirQuantidadeNotificacoesEstudos(_naoLidas);
    } catch (erro, stack) {
      registrarErroEstudos(erro, stack, 'notificacoes_carregar');
      if (!mounted) return;
      setState(() {
        _carregando = false;
        _erro = _itens.isEmpty;
      });
    }
  }

  Future<void> _marcarTodasLidas() async {
    _atualizarMemo();
    if (_naoLidas == 0) return;
    final novas = {..._lidas, ..._itens.map((e) => e.id)};
    setState(() => _lidas = novas);
    await gravarEstadoNotificacoesEstudos(
        lidas: _itens.map((e) => e.id).toSet());
    await definirQuantidadeNotificacoesEstudos(0);
  }

  Future<void> _apagarTudo() async {
    if (_itens.isEmpty) return;
    await gravarEstadoNotificacoesEstudos(
        apagadas: _itens.map((e) => e.id).toSet());
    await definirQuantidadeNotificacoesEstudos(0);
    if (mounted) setState(() => _itens = const []);
  }

  IconData _icone(String tipo) => switch (tipo) {
        'boletim' => Icons.campaign_outlined,
        'push' => Icons.notifications_active_outlined,
        'suporte' => Icons.support_agent_outlined,
        _ => Icons.newspaper_outlined,
      };

  Color _cor(String tipo) => switch (tipo) {
        'boletim' => const Color(0xFFF59E0B),
        'push' => _principal,
        'suporte' => _principal,
        _ => const Color(0xFF38BDF8),
      };

  String _quando(ItemNotificacaoEstudos item) {
    final data = item.data;
    if (data == null) return '';
    final diferenca = _agora.difference(data);
    if (diferenca.inMinutes < 1) return 'agora';
    if (diferenca.inMinutes < 60) return 'há ${diferenca.inMinutes} min';
    if (diferenca.inHours < 24) return 'há ${diferenca.inHours} h';
    const meses = [
      'jan', 'fev', 'mar', 'abr', 'mai', 'jun',
      'jul', 'ago', 'set', 'out', 'nov', 'dez',
    ];
    final hora = data.hour.toString().padLeft(2, '0');
    final minuto = data.minute.toString().padLeft(2, '0');
    return '${data.day} ${meses[data.month - 1]} · $hora:$minuto';
  }

  String _grupo(ItemNotificacaoEstudos item) {
    final data = item.data;
    if (data == null) return 'Anteriores';
    final hoje = DateTime(_agora.year, _agora.month, _agora.day);
    final dia = DateTime(data.year, data.month, data.day);
    if (dia == hoje) return 'Hoje';
    if (dia == hoje.subtract(const Duration(days: 1))) return 'Ontem';
    return 'Anteriores';
  }

  Widget _miniatura(ItemNotificacaoEstudos item) {
    final cor = _cor(item.tipo);
    final reserva = Container(
      width: 58,
      height: 58,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            cor.withValues(alpha: 0.38),
            cor.withValues(alpha: 0.14),
          ],
        ),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Icon(_icone(item.tipo), color: cor, size: 26),
    );
    final url = item.imagemUrl;
    if (url == null || url.isEmpty) return reserva;
    return ClipRRect(
      borderRadius: BorderRadius.circular(14),
      child: Image.network(
        url,
        width: 58,
        height: 58,
        cacheWidth: 174,
        fit: BoxFit.cover,
        // Na web o host da capa, Gran e Migalhas, nao manda CORS
        // e a busca dos bytes falha mesmo a capa existindo. Com
        // fallback o navegador mostra a imagem num elemento img,
        // igual ao feed de noticias. No celular nao muda nada.
        webHtmlElementStrategy: WebHtmlElementStrategy.fallback,
        loadingBuilder: (_, filho, progresso) =>
            progresso == null ? filho : reserva,
        errorBuilder: (_, __, ___) => reserva,
      ),
    );
  }

  Widget _cartao(ItemNotificacaoEstudos item) {
    final naoLida = !_lidas.contains(item.id);
    final cor = _cor(item.tipo);
    final rotuloTipo = switch (item.tipo) {
      'boletim' => 'BOLETIM',
      'suporte' => 'SUPORTE',
      _ => 'NOTÍCIA',
    };
    final fonte = item.fonteLabel.isEmpty ? rotuloTipo : item.fonteLabel;
    return Material(
      color: _card,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        key: Key('notificacao-${item.id}'),
        borderRadius: BorderRadius.circular(18),
        onTap: () {
          if (item.tipo == 'suporte') {
            unawaited(_abrirSuporte(item));
            return;
          }
          widget.onAbrirItem?.call(context, item);
        },
        child: Container(
          padding: const EdgeInsets.all(14),
          // Sem contorno, ordem de Wesley em 2026-12-23: card
          // destacado so pela superficie, nao lida indicada pela
          // bolinha vermelha e pelo peso do titulo.
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _miniatura(item),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        if (naoLida) ...[
                          const PontoPresencaMotionEstudos(
                            presenca: PresencaMotion.ocupado,
                            tamanho: 9,
                          ),
                          const SizedBox(width: 6),
                        ],
                        Expanded(
                          child: Text(
                            '$rotuloTipo · $fonte',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: cor,
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              letterSpacing: 0.4,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          _quando(item),
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.5),
                            fontSize: 11,
                            fontWeight: FontWeight.w400,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 5),
                    Text(
                      item.titulo,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 14,
                        fontWeight:
                            naoLida ? FontWeight.w400 : FontWeight.w400,
                        height: 1.25,
                      ),
                    ),
                    if (item.subtitulo.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      TextoLerMaisMotionEstudos(
                        item.subtitulo,
                        linhasFechado: 2,
                        corAcao: _principal,
                        estilo: TextStyle(
                          color: Colors.white.withValues(alpha: 0.58),
                          fontSize: 12,
                          height: 1.3,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 4),
              Icon(
                Icons.chevron_right_rounded,
                color: Colors.white.withValues(alpha: 0.4),
                size: 20,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _abrirSuporte(ItemNotificacaoEstudos item) async {
    final admin = item.variante == 'admin';
    setState(() => _lidas = {..._lidas, item.id});
    await gravarEstadoNotificacoesEstudos(lidas: {item.id});
    _atualizarMemo();
    await definirQuantidadeNotificacoesEstudos(_naoLidas);
    if (!mounted) return;
    try {
      final gateway = SupabaseSuporteChamadosGateway();
      final chamados = await gateway.listar(admin: admin);
      if (!mounted) return;
      for (final chamado in chamados) {
        if (chamado.id == item.destinoId) {
          await Navigator.of(context).push<void>(
            MaterialPageRoute(
              settings: const RouteSettings(name: '/suporte'),
              builder: (_) => TelaConversaSuporteEstudos(
                chamado: chamado,
                admin: admin,
                gateway: gateway,
              ),
            ),
          );
          if (mounted) await _carregar(silencioso: true);
          return;
        }
      }
    } catch (erro, stack) {
      registrarErroEstudos(erro, stack, 'notificacoes_abrir_suporte');
    }
    if (!mounted) return;
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        settings: const RouteSettings(name: '/suporte'),
        builder: (_) => TelaSuporteChamadosEstudos(admin: admin),
      ),
    );
  }

  Widget _filtroChip(String chave, String rotulo, int total) {
    final escolhido = _filtro == chave;
    return ChoiceChip(
      key: Key('notificacoes-filtro-$chave'),
      label: Text('$rotulo · $total'),
      selected: escolhido,
      showCheckmark: false,
      onSelected: (_) => setState(() => _filtro = chave),
      labelStyle: TextStyle(
        color: escolhido ? Colors.white : Colors.white.withValues(alpha: 0.72),
        fontWeight: FontWeight.w400,
        fontSize: 13,
      ),
      selectedColor: _principal,
      backgroundColor: _card,
      side: BorderSide(color: Colors.white.withValues(alpha: 0.08)),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
    );
  }

  Widget _esqueleto() {
    return ListView.builder(
      key: const Key('notificacoes-esqueleto'),
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
      itemCount: 6,
      itemBuilder: (_, __) => Container(
        height: 86,
        margin: const EdgeInsets.only(bottom: 10),
        decoration: BoxDecoration(
          color: _card,
          borderRadius: BorderRadius.circular(18),
        ),
      ),
    );
  }

  Widget _lista() {
    if (_visiveis.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: EstadoVazioMotionEstudos(
            titulo: _filtro == 'boletins'
                ? 'Nenhum boletim novo por enquanto.'
                : _filtro == 'noticias'
                    ? 'Nenhuma notícia nova por enquanto.'
                    : 'Nenhuma notificação por enquanto.',
            mensagem:
                'Quando uma notícia, um boletim ou uma resposta do suporte chegar, aparece aqui.',
            corDestaque: _principal,
            tamanhoIlustracao: 120,
          ),
        ),
      );
    }

    final visiveisLinhas = _linhas.take(_limiteLinhas).toList();
    final restantes = _linhas.length - visiveisLinhas.length;
    return RefreshIndicator.adaptive(
      onRefresh: () => _carregar(),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          EntradaEscalonadaMotionEstudos(filhos: [
            for (final linha in visiveisLinhas)
              if (linha.item != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: _cartao(linha.item!),
                )
              else
                Padding(
                  padding:
                      EdgeInsets.fromLTRB(2, linha.primeira ? 2 : 18, 2, 10),
                  child: Text(
                    linha.grupo!.toUpperCase(),
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.55),
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 1.1,
                    ),
                  ),
                ),
          ]),
          if (restantes > 0)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Center(
                child: TextButton(
                  key: const Key('notificacoes-mostrar-mais'),
                  onPressed: () =>
                      setState(() => _limiteLinhas += _passoLinhas),
                  child: Text('Mostrar mais ($restantes restantes)'),
                ),
              ),
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    _atualizarMemo();
    return Scaffold(
      key: const Key('central-notificacoes'),
      backgroundColor: _fundo,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 10, 12, 6),
              child: Row(
                children: [
                  BotaoVoltarEstudos(onPressed: () => voltarEstudos(context)),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Notificações',
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                        Text(
                          _naoLidas == 0
                              ? 'Notícias, boletins e suporte'
                              : '$_naoLidas não lida${_naoLidas == 1 ? '' : 's'}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.55),
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                  SinoNotificacoesMotionEstudos(
                    quantidade: _naoLidas,
                    tamanho: 30,
                    cor: Colors.white,
                    corSelo: _principal,
                  ),
                  if (_naoLidas > 0)
                    TextButton(
                      key: const Key('notificacoes-ver-todas'),
                      onPressed: _marcarTodasLidas,
                      child: const Text('Ver todas'),
                    ),
                  if (_itens.isNotEmpty)
                    TextButton(
                      key: const Key('notificacoes-limpar'),
                      onPressed: _apagarTudo,
                      child: const Text('Limpar'),
                    ),
                ],
              ),
            ),
            Stack(
              children: [
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                  child: Row(
                children: [
                  _filtroChip('todas', 'Todas', _itens.length),
                  const SizedBox(width: 8),
                  _filtroChip('noticias', 'Notícias', _totalNoticias),
                  const SizedBox(width: 8),
                  _filtroChip('boletins', 'Boletins', _totalBoletins),
                  const SizedBox(width: 8),
                  _filtroChip('suporte', 'Suporte', _totalSuporte),
                    ],
                  ),
                ),
                // Indicacao de que a fileira rola: veu na direita
                // sobre a aba cortada, sem bloquear o toque.
                Positioned(
                  right: 0,
                  top: 0,
                  bottom: 0,
                  width: 36,
                  child: IgnorePointer(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            _fundo.withValues(alpha: 0),
                            _fundo,
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            Divider(height: 1, color: Colors.white.withValues(alpha: 0.08)),
            Expanded(
              child: _carregando
                  ? _esqueleto()
                  : _erro
                      ? Center(
                          child: Padding(
                            padding: const EdgeInsets.all(28),
                            child: ErroConexaoMotionEstudos(
                              tentando: _carregando,
                              aoTentarDeNovo: () => _carregar(),
                              titulo:
                                  'Não foi possível carregar as notificações agora.',
                              mensagem:
                                  'Confira a conexão e tente de novo.',
                              cor: _principal,
                            ),
                          ),
                        )
                      : _lista(),
            ),
          ],
        ),
      ),
    );
  }
}
