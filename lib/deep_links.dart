// Deep links convertidos do Vacatio real: lib/nativeDeepLinks.ts,
// pages/SmartLink.tsx, pages/DesktopLinkConfirm.tsx,
// pages/ResetPassword.tsx, pages/FeedPosts.tsx, pages/FeedPost.tsx
// e a navegacao do push de lib/nativePush.ts (toque na notificacao
// navega pelo deep_link/url do payload, com push-track de abertura
// e conversao). Mesmo Supabase da VPS, design igual ao real.
//
// Rotas cobertas: /ir/*, /desktop-link/:token, /boletins/:id,
// /boletins-noticias/:id, /boletins-concursos/:id, /feed/post/:id,
// /feed/posts, /feed,
// /reset-password e os caminhos internos que o push manda
// (/radar-360, /noticias, /, ...). Sem Aprender e sem Legislacao
// Estadual: esses caminhos caem no inicio, nunca abrem a funcao.
import 'registro_erros.dart';
import 'dart:async';
import 'dart:convert';

import 'package:app_links/app_links.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

import 'auth_config.dart';
import 'inicializacao.dart';
import 'feed_posts_modelo.dart'
    show PostResumidoFeed, carregarPostsResumidosFeed;
import 'rotas_deferred.dart' show VisualizadorPostResumidoVacatio;
import 'login.dart' show TelaLogin;
import 'rotas_canonicas.dart';
import 'onboarding.dart' show TelaNovaSenhaVacatio;

const _principal = Color(0xFFE61942);
const origemSmartLinkVacatio = 'https://vacatio.com.br';

enum TipoRotaVacatio {
  inicio,
  lei,
  noticia,
  radar,
  radarPl,
  radarDeputado,
  novidades,
  buscar,
  chat,
  anotacoes,
  lembretes,
  biblioteca,
  resumos,
  dicionario,
  filme,
  desktopLink,
  boletins,
  boletinsNoticias,
  boletinsConcursos,
  feed,
  feedPosts,
  feedPost,
  resetPassword,
  generica,
  externa,
}

/// Rota interna resolvida de uma URL, igual ao retorno string do
/// parseDeepLink/parseSmartPath do real, com os parametros separados
/// para a tela destino abrir direto no item.
class RotaDeepLinkVacatio {
  const RotaDeepLinkVacatio({
    required this.tipo,
    required this.caminhoInterno,
    this.id,
    this.slug,
    this.artigo,
    this.token,
    this.parametros = const {},
    this.urlExterna,
  });

  final TipoRotaVacatio tipo;

  /// Caminho interno igual ao que o real passaria para navigate().
  final String caminhoInterno;
  final String? id;
  final String? slug;
  final String? artigo;
  final String? token;
  final Map<String, String> parametros;
  final String? urlExterna;

  /// Rotas publicas do App.tsx real, fora do ProtectedRoute.
  bool get publica =>
      tipo == TipoRotaVacatio.desktopLink ||
      tipo == TipoRotaVacatio.resetPassword;

  @override
  String toString() => 'RotaDeepLinkVacatio($tipo, $caminhoInterno)';
}

const _segmentosBloqueados = {
  'aprender',
  'admin-aprender',
  'admin-aprender-aulas',
  'admin-aprender-leis',
  'legislacao-estadual',
};

String _comQuery(String caminho, Map<String, String> params) {
  if (params.isEmpty) return caminho;
  final q = params.entries
      .map((e) =>
          '${Uri.encodeQueryComponent(e.key)}=${Uri.encodeQueryComponent(e.value)}')
      .join('&');
  return '$caminho?$q';
}

/// Converte URL ou caminho em rota interna. Aceita os formatos do
/// real: vacatio://lei/{slug}/art-{n}, br.com.vacatio.app://...,
/// https://vacatio.com.br/ir/... (App Links), caminho puro
/// (/boletins/123, como vem no deep_link do push) e sem barra
/// (boletins/123). OAuth (auth-callback) devolve null: quem cuida
/// e o login, nunca duplica, igual ao nativeDeepLinks.ts.
RotaDeepLinkVacatio? analisarDeepLinkVacatio(String? bruto) {
  final texto = bruto?.trim() ?? '';
  if (texto.isEmpty) return null;
  if (texto.contains('auth-callback')) return null;

  final uri = Uri.tryParse(texto);
  if (uri == null) return null;

  final esquema = uri.scheme.toLowerCase();
  final parametros = <String, String>{
    ...uri.queryParameters,
    // Reset de senha do real le type/access_token do hash.
    if (uri.fragment.contains('=')) ...Uri.splitQueryString(uri.fragment),
  };

  List<String> segmentos;
  if (esquema == 'vacatio' ||
      esquema == 'br.com.vacatio.app' ||
      esquema == 'br.com.vacatio.flutter') {
    // vacatio://lei/xyz: o host vira o primeiro segmento.
    segmentos = [
      if (uri.host.isNotEmpty) uri.host,
      ...uri.pathSegments,
    ];
  } else if (esquema == 'http' || esquema == 'https') {
    final host = uri.host.toLowerCase();
    if (host != 'vacatio.com.br' &&
        host != 'www.vacatio.com.br' &&
        host != 'direitoprime.com.br' &&
        host != 'www.direitoprime.com.br') {
      return null;
    }
    segmentos = uri.pathSegments;
  } else if (esquema.isEmpty) {
    segmentos = uri.pathSegments;
  } else {
    return null;
  }
  segmentos = segmentos.where((s) => s.isNotEmpty).toList();

  // Smart link /ir/... trata como deep link direto, igual ao real.
  var veioIr = false;
  if (segmentos.isNotEmpty && segmentos.first == 'ir') {
    veioIr = true;
    segmentos = segmentos.sublist(1);
  }
  if (segmentos.isEmpty) {
    return const RotaDeepLinkVacatio(
        tipo: TipoRotaVacatio.inicio, caminhoInterno: '/');
  }

  final tipo = segmentos.first.toLowerCase();
  final resto = segmentos.sublist(1);

  // Sem Aprender, sem Legislacao Estadual: cai no inicio.
  if (_segmentosBloqueados.contains(tipo)) {
    return const RotaDeepLinkVacatio(
        tipo: TipoRotaVacatio.inicio, caminhoInterno: '/');
  }

  switch (tipo) {
    case 'lei':
      final slug = resto.isEmpty ? null : resto[0];
      if (slug == null || slug.isEmpty) {
        return const RotaDeepLinkVacatio(
            tipo: TipoRotaVacatio.inicio, caminhoInterno: '/');
      }
      final art = resto.length > 1
          ? RegExp(r'^art-?(.+)$', caseSensitive: false)
              .firstMatch(resto[1])
              ?.group(1)
          : null;
      return RotaDeepLinkVacatio(
        tipo: TipoRotaVacatio.lei,
        slug: slug,
        artigo: art,
        caminhoInterno: art == null
            ? '/legislacao/$slug'
            : '/legislacao/$slug?artigo=${Uri.encodeQueryComponent(art)}',
      );
    case 'legislacao':
      // /legislacao/:tipo/:slug/:artigo e a CF canonica de um
      // segmento so, /legislacao/constituicao.
      if (resto.isEmpty) {
        return const RotaDeepLinkVacatio(
            tipo: TipoRotaVacatio.generica, caminhoInterno: '/legislacao');
      }
      final slug = resto.length > 1 ? resto[1] : resto[0];
      final artigo = resto.length > 2 ? resto[2] : parametros['artigo'];
      return RotaDeepLinkVacatio(
        tipo: TipoRotaVacatio.lei,
        slug: slug,
        artigo: artigo,
        parametros: parametros,
        caminhoInterno: _comQuery('/${segmentos.join('/')}', parametros),
      );
    case 'noticia':
    case 'noticias':
      final id = resto.isNotEmpty ? resto[0] : parametros['id'];
      return RotaDeepLinkVacatio(
        tipo: TipoRotaVacatio.noticia,
        id: id,
        parametros: parametros,
        caminhoInterno: id == null
            ? '/noticias'
            : '/noticias?id=${Uri.encodeQueryComponent(id)}',
      );
    case 'radar':
      if (resto.length > 1 && resto[0] == 'pl') {
        return RotaDeepLinkVacatio(
          tipo: TipoRotaVacatio.radarPl,
          id: resto[1],
          caminhoInterno: '/radar/pl/${resto[1]}',
        );
      }
      if (resto.length > 1 && resto[0] == 'deputado') {
        return RotaDeepLinkVacatio(
          tipo: TipoRotaVacatio.radarDeputado,
          id: resto[1],
          caminhoInterno: '/radar/deputado/${resto[1]}',
        );
      }
      return RotaDeepLinkVacatio(
        tipo: TipoRotaVacatio.radar,
        caminhoInterno: veioIr ? '/radar-360' : '/radar',
      );
    case 'radar-360':
    case 'radar-legislativo':
    case 'radares':
      return RotaDeepLinkVacatio(
        tipo: TipoRotaVacatio.radar,
        caminhoInterno: '/$tipo',
      );
    case 'novidades':
      return const RotaDeepLinkVacatio(
          tipo: TipoRotaVacatio.novidades, caminhoInterno: '/novidades');
    case 'buscar':
    case 'search':
      return const RotaDeepLinkVacatio(
          tipo: TipoRotaVacatio.buscar, caminhoInterno: '/buscar');
    case 'chat':
    case 'evelyn':
    case 'assistente':
    case 'chat-juridico':
      return RotaDeepLinkVacatio(
        tipo: TipoRotaVacatio.chat,
        parametros: parametros,
        caminhoInterno: _comQuery('/chat-juridico', parametros),
      );
    case 'audio':
      return const RotaDeepLinkVacatio(
          tipo: TipoRotaVacatio.anotacoes, caminhoInterno: '/anotacoes/audio');
    case 'anotacoes':
      return RotaDeepLinkVacatio(
        tipo: TipoRotaVacatio.anotacoes,
        caminhoInterno: '/${segmentos.join('/')}',
      );
    case 'lembretes':
    case 'meus-lembretes':
      return const RotaDeepLinkVacatio(
          tipo: TipoRotaVacatio.lembretes, caminhoInterno: '/ajustes/lembretes');
    case 'leitura':
    case 'continuar':
      return const RotaDeepLinkVacatio(
        tipo: TipoRotaVacatio.biblioteca,
        parametros: {'continuar': '1'},
        caminhoInterno: '/biblioteca?continuar=1',
      );
    case 'livro':
    case 'biblioteca':
    case 'bibliotecas':
    case 'frase':
      final id = resto.isNotEmpty ? resto[0] : null;
      final chave = tipo == 'frase' ? 'frase' : 'livro';
      return RotaDeepLinkVacatio(
        tipo: TipoRotaVacatio.biblioteca,
        id: id,
        parametros: parametros,
        caminhoInterno: id == null
            ? '/biblioteca'
            : '/biblioteca?$chave=${Uri.encodeQueryComponent(id)}',
      );
    case 'resumo':
    case 'resumos-juridicos':
      final id = resto.isNotEmpty ? resto[0] : parametros['id'];
      return RotaDeepLinkVacatio(
        tipo: TipoRotaVacatio.resumos,
        id: id,
        caminhoInterno: id == null
            ? '/resumos-juridicos'
            : '/resumos-juridicos?id=${Uri.encodeQueryComponent(id)}',
      );
    case 'dicionario':
      final termo = resto.isNotEmpty ? resto[0] : parametros['termo'];
      return RotaDeepLinkVacatio(
        tipo: TipoRotaVacatio.dicionario,
        id: termo,
        caminhoInterno: termo == null
            ? '/dicionario'
            : '/dicionario?termo=${Uri.encodeQueryComponent(termo)}',
      );
    case 'filme':
    case 'filmes':
    case 'tematica-juridica':
    case 'filmes-juridicos':
      final id = resto.isNotEmpty ? resto[0] : parametros['id'];
      return RotaDeepLinkVacatio(
        tipo: TipoRotaVacatio.filme,
        id: id,
        parametros: parametros,
        caminhoInterno: id == null
            ? '/filmes-juridicos'
            : '/filmes-juridicos?id=${Uri.encodeQueryComponent(id)}',
      );
    case 'ferramentas':
      if (resto.isNotEmpty && resto[0] == 'dicionario') {
        return const RotaDeepLinkVacatio(
            tipo: TipoRotaVacatio.dicionario, caminhoInterno: '/dicionario');
      }
      return RotaDeepLinkVacatio(
        tipo: TipoRotaVacatio.generica,
        caminhoInterno: '/${segmentos.join('/')}',
      );
    case 'shortcut':
      if (resto.isEmpty) {
        return const RotaDeepLinkVacatio(
            tipo: TipoRotaVacatio.inicio, caminhoInterno: '/');
      }
      return analisarDeepLinkVacatio('/${resto.join('/')}');
    case 'desktop-link':
      final token = resto.isEmpty ? '' : resto[0];
      return RotaDeepLinkVacatio(
        tipo: TipoRotaVacatio.desktopLink,
        token: token,
        caminhoInterno: '/desktop-link/$token',
      );
    case 'boletins':
      final id = resto.isEmpty ? null : resto[0];
      return RotaDeepLinkVacatio(
        tipo: TipoRotaVacatio.boletins,
        id: id,
        caminhoInterno: id == null ? '/boletins' : '/boletins/$id',
      );
    case 'boletins-noticias':
      final id = resto.isEmpty ? null : resto[0];
      return RotaDeepLinkVacatio(
        tipo: TipoRotaVacatio.boletinsNoticias,
        id: id,
        caminhoInterno:
            id == null ? '/boletins-noticias' : '/boletins-noticias/$id',
      );
    case 'boletins-concursos':
      final id = resto.isEmpty ? null : resto[0];
      return RotaDeepLinkVacatio(
        tipo: TipoRotaVacatio.boletinsConcursos,
        id: id,
        caminhoInterno:
            id == null ? '/boletins-concursos' : '/boletins-concursos/$id',
      );
    case 'feed':
      if (resto.isEmpty) {
        return const RotaDeepLinkVacatio(
            tipo: TipoRotaVacatio.feed, caminhoInterno: '/feed');
      }
      if (resto[0] == 'posts') {
        return const RotaDeepLinkVacatio(
            tipo: TipoRotaVacatio.feedPosts, caminhoInterno: '/feed/posts');
      }
      if (resto[0] == 'post' && resto.length > 1) {
        return RotaDeepLinkVacatio(
          tipo: TipoRotaVacatio.feedPost,
          id: resto[1],
          caminhoInterno: '/feed/post/${resto[1]}',
        );
      }
      return RotaDeepLinkVacatio(
        tipo: TipoRotaVacatio.generica,
        caminhoInterno: '/${segmentos.join('/')}',
      );
    case 'reset-password':
      return RotaDeepLinkVacatio(
        tipo: TipoRotaVacatio.resetPassword,
        parametros: parametros,
        caminhoInterno: '/reset-password',
      );
    default:
      return RotaDeepLinkVacatio(
        tipo: TipoRotaVacatio.generica,
        parametros: parametros,
        caminhoInterno:
            canonicalizarRotaEstudos(_comQuery('/${segmentos.join('/')}', parametros)),
      );
  }
}

/// Destino do toque no push, igual ao nativePush.ts: o payload manda
/// deep_link (cronograma) ou url (send-push); caminho interno navega
/// dentro do app, http de fora abre fora, http do vacatio.com.br
/// resolve como deep link.
RotaDeepLinkVacatio? destinoPushVacatio(Map<String, dynamic> dados) {
  for (final chave in const ['deep_link', 'url', 'route', 'path', 'link']) {
    final valor = dados[chave]?.toString().trim() ?? '';
    if (valor.isEmpty) continue;
    final uri = Uri.tryParse(valor);
    if (uri != null &&
        (uri.scheme == 'http' || uri.scheme == 'https') &&
        uri.host.toLowerCase() != 'vacatio.com.br' &&
        uri.host.toLowerCase() != 'www.vacatio.com.br' &&
        uri.host.toLowerCase() != 'direitoprime.com.br' &&
        uri.host.toLowerCase() != 'www.direitoprime.com.br') {
      return RotaDeepLinkVacatio(
        tipo: TipoRotaVacatio.externa,
        caminhoInterno: valor,
        urlExterna: valor,
      );
    }
    final rota = analisarDeepLinkVacatio(
        valor.startsWith('/') || valor.contains('://') ? valor : '/$valor');
    if (rota != null) return rota;
  }
  return null;
}

/// URL compartilhavel de artigo, igual ao buildArtigoShareUrl.
String urlArtigoCompartilhavelVacatio(String slug, [String? numero]) {
  final base = '$origemSmartLinkVacatio/ir/lei/$slug';
  return numero == null || numero.isEmpty
      ? base
      : '$base/art-${Uri.encodeComponent(numero)}';
}

/// Smart link universal, igual ao buildSmartLink, sem Aprender.
String urlSmartLinkVacatio(String tipo,
    {String? slug, String? id, String? artigo}) {
  const base = '$origemSmartLinkVacatio/ir';
  switch (tipo) {
    case 'lei':
      if (slug == null || slug.isEmpty) return '$base/lei';
      final caminho = '$base/lei/$slug';
      return artigo == null || artigo.isEmpty
          ? caminho
          : '$caminho/art-${Uri.encodeComponent(artigo)}';
    case 'filme':
      return id == null || id.isEmpty
          ? 'https://direitoprime.com.br/ir/filme'
          : 'https://direitoprime.com.br/ir/filme/${Uri.encodeComponent(id)}';
    case 'noticia':
    case 'livro':
    case 'frase':
    case 'resumo':
    case 'dicionario':
      return id == null || id.isEmpty
          ? '$base/$tipo'
          : '$base/$tipo/${Uri.encodeComponent(id)}';
    case 'radar/pl':
    case 'radar/deputado':
      return id == null || id.isEmpty
          ? '$base/radar-360'
          : '$base/$tipo/${Uri.encodeComponent(id)}';
    default:
      return base;
  }
}

/// Entrega da rota: com o app ja dentro da conta, navega na hora;
/// antes do login, guarda e a TelaPrincipal consome ao montar,
/// igual ao ProtectedRoute segurar a rota ate entrar.
class EntregaDeepLinkVacatio {
  static void Function(RotaDeepLinkVacatio rota)? _aoAbrir;
  static RotaDeepLinkVacatio? _pendente;

  static void registrar(void Function(RotaDeepLinkVacatio rota) aoAbrir) {
    _aoAbrir = aoAbrir;
    final pendente = _pendente;
    if (pendente != null) {
      _pendente = null;
      scheduleMicrotask(() => aoAbrir(pendente));
    }
  }

  static void desregistrar(void Function(RotaDeepLinkVacatio rota) aoAbrir) {
    if (_aoAbrir == aoAbrir) _aoAbrir = null;
  }

  /// Casca principal viva e ouvindo. Rota nomeada com a casca
  /// viva entrega para ela e nao monta uma segunda casca.
  static bool get temDestino => _aoAbrir != null;

  static void entregar(RotaDeepLinkVacatio rota) {
    final aoAbrir = _aoAbrir;
    if (aoAbrir != null) {
      aoAbrir(rota);
    } else {
      _pendente = rota;
    }
  }

  @visibleForTesting
  static void limpar() {
    _aoAbrir = null;
    _pendente = null;
  }
}

/// Bootstrap igual ao DeepLinkBootstrap + PushNavListener do real:
/// escuta appUrlOpen (app_links), o link inicial, o toque no push
/// (app aberto, em segundo plano ou fechado) e o deferred deep
/// link da primeira abertura apos instalar.
class DeepLinkBootstrapVacatio extends StatefulWidget {
  const DeepLinkBootstrapVacatio({super.key, required this.child});

  final Widget child;

  @override
  State<DeepLinkBootstrapVacatio> createState() => _DeepLinkBootstrapState();
}

class _DeepLinkBootstrapState extends State<DeepLinkBootstrapVacatio> {
  StreamSubscription<Uri>? _links;
  StreamSubscription<RemoteMessage>? _pushAberto;
  bool _urlAberta = false;
  Timer? _dwell;

  @override
  void initState() {
    super.initState();
    if (!kIsWeb) unawaited(_iniciar());
  }

  @override
  void dispose() {
    _links?.cancel();
    _pushAberto?.cancel();
    _dwell?.cancel();
    super.dispose();
  }

  Future<void> _iniciar() async {
    final appLinks = AppLinks();
    runZonedGuarded(() {
      _links = appLinks.uriLinkStream.listen(_aoReceberUrl,
          onError: (_) {}, cancelOnError: false);
    }, (_, __) {});
    try {
      final inicial = await appLinks.getInitialLink();
      if (inicial != null) _aoReceberUrl(inicial);
    } catch (erro, stack) { registrarErroEstudos(erro, stack, 'deep_links'); }
    try {
      // Auditoria 2026-12-31, proxima build: sem esperar o
      // sinal, o bootstrap lia FirebaseMessaging no initState
      // antes de o main terminar o Firebase.initializeApp e o
      // erro caia no catch sem nova tentativa, perdendo o
      // clique fechado e o ouvinte de segundo plano.
      await InicializacaoEstudos.pronta;
      _pushAberto = FirebaseMessaging.onMessageOpenedApp.listen(_aoAbrirPush);
      final inicial = await FirebaseMessaging.instance.getInitialMessage();
      if (inicial != null) _aoAbrirPush(inicial);
    } catch (_) {
      // Sem Firebase configurado nesta build, push nao navega.
    }
    unawaited(_consumirDeferred());
  }

  void _aoReceberUrl(Uri uri) {
    final rota = analisarDeepLinkVacatio(uri.toString());
    if (rota == null) return;
    _urlAberta = true;
    EntregaDeepLinkVacatio.entregar(rota);
  }

  void _aoAbrirPush(RemoteMessage mensagem) {
    final dados = mensagem.data;
    final rota = destinoPushVacatio(dados);
    // Boletim nao traz campaign_id, traz boletim_id. Sem derivar
    // a campanha, abertura de boletim nunca chegava no
    // push-track nem marcava opened_at, preparo de 2026-12-24.
    final boletimId = dados['boletim_id']?.toString() ?? '';
    var campanha = dados['campaign_id']?.toString() ?? '';
    if (campanha.isEmpty && boletimId.isNotEmpty) {
      campanha = 'boletim:$boletimId';
    }
    if (campanha.isNotEmpty) {
      unawaited(_trackPush(campanha, 'opened', {
        'url': rota?.caminhoInterno,
        'source': 'action',
        'content_type': dados['content_type']?.toString(),
        'content_id': dados['content_id']?.toString(),
        'boletim_id': boletimId.isEmpty ? null : boletimId,
      }));
      _iniciarDwell(campanha, dados);
    }
    if (rota == null) return;
    if (rota.tipo == TipoRotaVacatio.externa) {
      final url = Uri.tryParse(rota.urlExterna ?? '');
      if (url != null) {
        unawaited(launchUrl(url, mode: LaunchMode.externalApplication));
      }
    } else {
      EntregaDeepLinkVacatio.entregar(rota);
    }
    if (campanha.isNotEmpty) {
      Future<void>.delayed(const Duration(milliseconds: 500), () {
        unawaited(
            _trackPush(campanha, 'converted', {'url': rota.caminhoInterno}));
      });
    }
  }

  void _iniciarDwell(String campanha, Map<String, dynamic> dados) {
    _dwell?.cancel();
    final inicio = DateTime.now();
    var ticks = 0;
    _dwell = Timer.periodic(const Duration(seconds: 30), (timer) {
      ticks++;
      final segundos = DateTime.now().difference(inicio).inSeconds;
      final fim = ticks >= 20;
      unawaited(_trackPush(campanha, fim ? 'completed' : 'dwell', {
        'content_type': dados['content_type']?.toString(),
        'content_id': dados['content_id']?.toString(),
        'dwell_seconds': segundos,
      }));
      if (fim) timer.cancel();
    });
  }

  Future<String> _installId() async {
    final prefs = await SharedPreferences.getInstance();
    var id = prefs.getString('oab_na_risca_install_id');
    if (id == null || id.isEmpty) {
      id = 'inst_${DateTime.now().millisecondsSinceEpoch}';
      await prefs.setString('oab_na_risca_install_id', id);
    }
    return id;
  }

  Future<void> _trackPush(
      String campanha, String evento, Map<String, Object?> extra) async {
    if (supabaseAnonKeyVacatio.isEmpty) return;
    try {
      await Supabase.instance.client.functions.invoke('push-track', body: {
        'campaign_id': campanha,
        'event_type': evento,
        if (extra['boletim_id'] != null) 'boletim_id': extra['boletim_id'],
        'metadata': {
          'install_id': await _installId(),
          'platform': defaultTargetPlatform.name,
          ...extra,
        },
      });
    } catch (erro, stack) { registrarErroEstudos(erro, stack, 'deep_links'); }
  }

  /// Deferred da primeira abertura, igual ao real: espera o link
  /// quente chegar, no iOS consome o claim do smart-link-claim e
  /// marca consumido mesmo sem destino, para nao repetir.
  Future<void> _consumirDeferred() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      const chave = 'vacatio.deferred_deep_link_consumed';
      if (prefs.getString(chave) == '1') return;
      await Future<void>.delayed(const Duration(milliseconds: 800));
      if (_urlAberta) {
        await prefs.setString(chave, '1');
        return;
      }
      if (defaultTargetPlatform == TargetPlatform.iOS &&
          supabaseAnonKeyVacatio.isNotEmpty) {
        try {
          final resposta = await Supabase.instance.client.functions
              .invoke('smart-link-claim', body: {'action': 'consume'});
          final dados = resposta.data;
          final destino =
              dados is Map ? dados['target_path']?.toString() : null;
          if (destino != null && destino.startsWith('/')) {
            final rota = analisarDeepLinkVacatio(destino);
            if (rota != null) EntregaDeepLinkVacatio.entregar(rota);
          }
        } catch (erro, stack) { registrarErroEstudos(erro, stack, 'deep_links'); }
      }
      await prefs.setString(chave, '1');
    } catch (erro, stack) { registrarErroEstudos(erro, stack, 'deep_links'); }
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

