import 'design_vacatio.dart' show corPrincipalEstudos;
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
import 'tema_estudos.dart' show BotaoVoltarEstudos;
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
import 'feed_posts_modelo.dart'
    show PostResumidoFeed, carregarPostsResumidosFeed;
import 'rotas_deferred.dart' show VisualizadorPostResumidoVacatio;
import 'login.dart' show TelaLogin;
import 'onboarding.dart' show TelaNovaSenhaVacatio;


import 'deep_links.dart';

enum _FaseDesktopLink {
  verificando,
  pronta,
  confirmando,
  feita,
  expirada,
  erro,
  precisaLogin,
}

/// /desktop-link/:token igual ao DesktopLinkConfirm.tsx: confere o
/// token pendente na funcao desktop-link do mesmo Supabase, pede
/// login se precisar e so libera com o toque em Confirmar login.
class TelaDesktopLinkVacatio extends StatefulWidget {
  const TelaDesktopLinkVacatio({
    super.key,
    required this.token,
    this.consultar,
    this.confirmar,
    this.temSessao,
    this.onFechar,
  });

  final String token;

  /// Injetaveis para teste; no app chamam a funcao desktop-link.
  final Future<Map<String, dynamic>> Function(String token)? consultar;
  final Future<Map<String, dynamic>> Function(String token)? confirmar;
  final bool Function()? temSessao;
  final VoidCallback? onFechar;

  @override
  State<TelaDesktopLinkVacatio> createState() => _TelaDesktopLinkState();
}

class _TelaDesktopLinkState extends State<TelaDesktopLinkVacatio> {
  _FaseDesktopLink _fase = _FaseDesktopLink.verificando;
  String _erro = '';

  bool get _logado =>
      widget.temSessao?.call() ??
      (supabaseAnonKeyVacatio.isNotEmpty &&
          Supabase.instance.client.auth.currentUser != null);

  @override
  void initState() {
    super.initState();
    unawaited(_verificar());
  }

  Future<Map<String, dynamic>> _chamar(String acao) async {
    final resposta = await Supabase.instance.client.functions
        .invoke('desktop-link', body: {'action': acao, 'token': widget.token});
    final dados = resposta.data;
    return dados is Map ? dados.cast<String, dynamic>() : <String, dynamic>{};
  }

  Future<void> _verificar() async {
    if (!_logado) {
      if (mounted) setState(() => _fase = _FaseDesktopLink.precisaLogin);
      return;
    }
    if (mounted) setState(() => _fase = _FaseDesktopLink.verificando);
    try {
      final j = await (widget.consultar?.call(widget.token) ?? _chamar('poll'));
      if (!mounted) return;
      setState(() {
        _fase = switch (j['status']?.toString()) {
          'pending' => _FaseDesktopLink.pronta,
          'expired' || 'not_found' => _FaseDesktopLink.expirada,
          _ => _FaseDesktopLink.erro,
        };
      });
    } catch (_) {
      if (mounted) setState(() => _fase = _FaseDesktopLink.erro);
    }
  }

  Future<void> _confirmar() async {
    if (!_logado) {
      setState(() => _fase = _FaseDesktopLink.precisaLogin);
      return;
    }
    setState(() => _fase = _FaseDesktopLink.confirmando);
    try {
      final j =
          await (widget.confirmar?.call(widget.token) ?? _chamar('claim'));
      if (!mounted) return;
      final erro = j['error']?.toString() ?? '';
      setState(() {
        if (erro.isEmpty) {
          _fase = _FaseDesktopLink.feita;
        } else if (erro == 'token_expired') {
          _fase = _FaseDesktopLink.expirada;
        } else {
          _erro = erro;
          _fase = _FaseDesktopLink.erro;
        }
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _erro = e.toString();
        _fase = _FaseDesktopLink.erro;
      });
    }
  }

  void _fechar() {
    if (widget.onFechar != null) {
      widget.onFechar!();
    } else {
      Navigator.maybePop(context);
    }
  }

  Future<void> _fazerLogin() async {
    await Navigator.of(context)
        .push(MaterialPageRoute(builder: (_) => const TelaLogin()));
    if (mounted) unawaited(_verificar());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF181819),
      body: SafeArea(
        child: Column(children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: Row(children: [
              BotaoVoltarEstudos(onPressed: _fechar),
              const SizedBox(width: 12),
              const Text('Login no computador',
                  style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: Colors.white)),
            ]),
          ),
          Expanded(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  Container(
                    width: 80,
                    height: 80,
                    decoration: BoxDecoration(
                      color: corPrincipalEstudos.withValues(alpha: .15),
                      borderRadius: BorderRadius.circular(16),
                      border:
                          Border.all(color: corPrincipalEstudos.withValues(alpha: .40)),
                    ),
                    child: const Icon(Icons.monitor_outlined,
                        size: 40, color: corPrincipalEstudos),
                  ),
                  const SizedBox(height: 24),
                  ..._conteudo(),
                ]),
              ),
            ),
          ),
        ]),
      ),
    );
  }

  List<Widget> _conteudo() {
    const titulo = TextStyle(
        fontSize: 24, fontWeight: FontWeight.w900, color: Colors.white);
    final texto = TextStyle(
        fontSize: 14, height: 1.45, color: Colors.white.withValues(alpha: .70));
    switch (_fase) {
      case _FaseDesktopLink.verificando:
        return [
          const SizedBox(
              width: 24,
              height: 24,
              child: CircularProgressIndicator(
                  strokeWidth: 2.5, color: corPrincipalEstudos)),
          const SizedBox(height: 12),
          Text('Verificando código…', style: texto),
        ];
      case _FaseDesktopLink.precisaLogin:
        return [
          const Text('Entre na sua conta',
              style: titulo, textAlign: TextAlign.center),
          const SizedBox(height: 12),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 384),
            child: Text(
              'Você precisa estar logado no app do celular pra liberar '
              'o login no computador.',
              style: texto,
              textAlign: TextAlign.center,
            ),
          ),
          const SizedBox(height: 24),
          FilledButton(
            onPressed: _fazerLogin,
            style: FilledButton.styleFrom(
              backgroundColor: corPrincipalEstudos,
              foregroundColor: Colors.black,
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12)),
            ),
            child: const Text('Fazer login',
                style: TextStyle(fontWeight: FontWeight.w400)),
          ),
        ];
      case _FaseDesktopLink.pronta:
        return [
          const Text('Liberar login no computador?',
              style: titulo, textAlign: TextAlign.center),
          const SizedBox(height: 12),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 384),
            child: Text.rich(
              TextSpan(children: [
                const TextSpan(
                    text: 'Só confirme se você mesmo está tentando entrar '
                        'agora no '),
                const TextSpan(
                    text: 'app Estudos Jurídicos para desktop',
                    style: TextStyle(
                        color: corPrincipalEstudos, fontWeight: FontWeight.w400)),
                const TextSpan(
                    text: '. Este código só pode ser usado uma vez.'),
              ]),
              style: texto,
              textAlign: TextAlign.center,
            ),
          ),
          const SizedBox(height: 32),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 320),
            child: SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: _confirmar,
                style: FilledButton.styleFrom(
                  backgroundColor: corPrincipalEstudos,
                  foregroundColor: Colors.black,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                ),
                child: const Text('Confirmar login',
                    style:
                        TextStyle(fontSize: 16, fontWeight: FontWeight.w400)),
              ),
            ),
          ),
          const SizedBox(height: 12),
          GestureDetector(
            onTap: _fechar,
            child: Text('Não fui eu, cancelar',
                style: TextStyle(
                    fontSize: 12,
                    color: Colors.white.withValues(alpha: .50),
                    decoration: TextDecoration.underline)),
          ),
        ];
      case _FaseDesktopLink.confirmando:
        return [
          const SizedBox(
              width: 24,
              height: 24,
              child: CircularProgressIndicator(
                  strokeWidth: 2.5, color: corPrincipalEstudos)),
          const SizedBox(height: 12),
          Text('Liberando…', style: texto),
        ];
      case _FaseDesktopLink.feita:
        return [
          const Icon(Icons.check_circle_outline, size: 64, color: corPrincipalEstudos),
          const SizedBox(height: 16),
          const Text('Pronto!', style: titulo),
          const SizedBox(height: 12),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 384),
            child: Text(
              'Volte para o computador, o app deve entrar '
              'automaticamente em alguns segundos.',
              style: texto,
              textAlign: TextAlign.center,
            ),
          ),
          const SizedBox(height: 32),
          OutlinedButton(
            onPressed: _fechar,
            style: OutlinedButton.styleFrom(
              foregroundColor: Colors.white,
              backgroundColor: Colors.white.withValues(alpha: .10),
              side: BorderSide(color: Colors.white.withValues(alpha: .15)),
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12)),
            ),
            child: const Text('Fechar'),
          ),
        ];
      case _FaseDesktopLink.expirada:
        return [
          const Icon(Icons.warning_amber_outlined,
              size: 56, color: Color(0xFFFBBF24)),
          const SizedBox(height: 16),
          const Text('Código expirado',
              style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  color: Colors.white)),
          const SizedBox(height: 8),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 384),
            child: Text(
              'Gere um novo QR-code no computador e escaneie de novo.',
              style: texto.copyWith(color: Colors.white.withValues(alpha: .60)),
              textAlign: TextAlign.center,
            ),
          ),
        ];
      case _FaseDesktopLink.erro:
        return [
          const Icon(Icons.warning_amber_outlined,
              size: 56, color: Color(0xFFF87171)),
          const SizedBox(height: 16),
          const Text('Não deu certo',
              style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  color: Colors.white)),
          const SizedBox(height: 8),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 384),
            child: Text(
              _erro.isEmpty ? 'Tente novamente.' : _erro,
              style: texto.copyWith(color: Colors.white.withValues(alpha: .60)),
              textAlign: TextAlign.center,
            ),
          ),
        ];
    }
  }
}

/// /reset-password igual ao ResetPassword.tsx: confere o link
/// (code na query ou type=recovery com access_token no hash),
/// troca o codigo pela sessao no mesmo Supabase e mostra a tela
/// de nova senha que o Flutter ja tem. Link sem recuperacao
/// mostra "Link inválido ou expirado." com volta ao login.
class TelaResetSenhaDeepLinkVacatio extends StatefulWidget {
  const TelaResetSenhaDeepLinkVacatio({
    super.key,
    required this.parametros,
    this.onConcluido,
    this.prepararSessao,
  });

  final Map<String, String> parametros;
  final VoidCallback? onConcluido;

  /// Injetavel para teste; no app troca code/token pela sessao.
  final Future<bool> Function(Map<String, String> parametros)? prepararSessao;

  @override
  State<TelaResetSenhaDeepLinkVacatio> createState() =>
      _TelaResetSenhaDeepLinkState();
}

class _TelaResetSenhaDeepLinkState
    extends State<TelaResetSenhaDeepLinkVacatio> {
  bool _conferindo = true;
  bool _recuperacao = false;
  StreamSubscription<AuthState>? _sub;

  bool get _temParametroRecuperacao =>
      (widget.parametros['code']?.isNotEmpty ?? false) ||
      (widget.parametros['type'] == 'recovery' &&
          (widget.parametros['access_token']?.isNotEmpty ?? false));

  @override
  void initState() {
    super.initState();
    _recuperacao = _temParametroRecuperacao;
    if (supabaseAnonKeyVacatio.isNotEmpty) {
      _sub = Supabase.instance.client.auth.onAuthStateChange.listen((e) {
        if (!mounted) return;
        setState(() {
          if (e.event == AuthChangeEvent.passwordRecovery) {
            _recuperacao = true;
          }
          _conferindo = false;
        });
      });
    }
    unawaited(_preparar());
    // Mesmo teto do real: 1,6s conferindo o link.
    Future<void>.delayed(const Duration(milliseconds: 1600), () {
      if (mounted) setState(() => _conferindo = false);
    });
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }

  Future<void> _preparar() async {
    try {
      final ok = await (widget.prepararSessao?.call(widget.parametros) ??
          _prepararSessaoReal());
      if (!mounted) return;
      setState(() {
        if (ok) _recuperacao = true;
        _conferindo = false;
      });
    } catch (_) {
      if (mounted) setState(() => _conferindo = false);
    }
  }

  Future<bool> _prepararSessaoReal() async {
    if (supabaseAnonKeyVacatio.isEmpty) return _temParametroRecuperacao;
    final auth = Supabase.instance.client.auth;
    final code = widget.parametros['code'] ?? '';
    if (code.isNotEmpty) {
      await auth.exchangeCodeForSession(code);
      return true;
    }
    final refresh = widget.parametros['refresh_token'] ?? '';
    if (refresh.isNotEmpty) {
      await auth.setSession(refresh);
      return true;
    }
    return _temParametroRecuperacao && auth.currentSession != null;
  }

  void _concluir() {
    if (widget.onConcluido != null) {
      widget.onConcluido!();
    } else {
      Navigator.maybePop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_conferindo) {
      return const Scaffold(
        body: Center(
          child: SizedBox(
              width: 28,
              height: 28,
              child: CircularProgressIndicator(
                  strokeWidth: 2.5, color: corPrincipalEstudos)),
        ),
      );
    }
    return TelaNovaSenhaVacatio(
      linkValido: _recuperacao,
      onConcluido: _concluir,
    );
  }
}

/// /feed/posts no mobile igual ao FeedPosts.tsx, e /feed/post/:id
/// abrindo o visualizador do post, igual ao FeedPost.tsx (id que
/// nao existe cai no primeiro post, como no real). Visto usa a
/// mesma chave local e a mesma tabela posts_resumidos_vistos.
class TelaPostsResumidosVacatio extends StatefulWidget {
  const TelaPostsResumidosVacatio({
    super.key,
    this.postIdInicial,
    this.carregarPosts,
  });

  final String? postIdInicial;
  final Future<List<PostResumidoFeed>> Function()? carregarPosts;

  @override
  State<TelaPostsResumidosVacatio> createState() => _TelaPostsResumidosState();
}

class _TelaPostsResumidosState extends State<TelaPostsResumidosVacatio> {
  static const _kVistos = 'vacatio:posts_resumidos_vistos';
  List<PostResumidoFeed> _posts = const [];
  Map<String, bool> _vistos = {};
  bool _carregando = true;
  bool _abriuInicial = false;

  @override
  void initState() {
    super.initState();
    unawaited(_carregar());
  }

  Future<void> _carregar() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final bruto = prefs.getString(_kVistos);
      if (bruto != null && bruto.isNotEmpty) {
        _vistos =
            (jsonDecode(bruto) as Map).map((k, v) => MapEntry('$k', v == true));
      }
    } catch (erro, stack) { registrarErroEstudos(erro, stack, 'deep_links'); }
    try {
      final posts =
          await (widget.carregarPosts ?? carregarPostsResumidosFeed)();
      if (!mounted) return;
      setState(() {
        _posts = posts;
        _carregando = false;
      });
    } catch (_) {
      if (mounted) setState(() => _carregando = false);
    }
    unawaited(_sincronizarVistos());
    final inicial = widget.postIdInicial;
    if (inicial != null && !_abriuInicial && _posts.isNotEmpty) {
      _abriuInicial = true;
      final post =
          _posts.firstWhere((p) => p.id == inicial, orElse: () => _posts.first);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _abrirPost(post);
      });
    }
  }

  Future<void> _sincronizarVistos() async {
    if (supabaseAnonKeyVacatio.isEmpty) return;
    try {
      final usuario = Supabase.instance.client.auth.currentUser;
      if (usuario == null) return;
      final data = await Supabase.instance.client
          .from('posts_resumidos_vistos')
          .select('post_id, visto')
          .eq('user_id', usuario.id)
          .limit(1000)
          .timeout(const Duration(seconds: 12));
      final mesclado = {..._vistos};
      for (final linha in (data as List).cast<Map<String, dynamic>>()) {
        mesclado['${linha['post_id']}'] = linha['visto'] == true;
      }
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_kVistos, jsonEncode(mesclado));
      if (mounted) setState(() => _vistos = mesclado);
    } catch (erro, stack) { registrarErroEstudos(erro, stack, 'deep_links'); }
  }

  Future<void> _alternarVisto(PostResumidoFeed post) async {
    final proximo = !(_vistos[post.id] ?? false);
    setState(() => _vistos = {..._vistos, post.id: proximo});
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_kVistos, jsonEncode(_vistos));
      if (supabaseAnonKeyVacatio.isEmpty) return;
      final usuario = Supabase.instance.client.auth.currentUser;
      if (usuario == null) return;
      await Supabase.instance.client.from('posts_resumidos_vistos').upsert({
        'user_id': usuario.id,
        'post_id': post.id,
        'visto': proximo,
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      }, onConflict: 'user_id,post_id');
    } catch (erro, stack) { registrarErroEstudos(erro, stack, 'deep_links'); }
  }

  void _abrirPost(PostResumidoFeed post) {
    if (!(_vistos[post.id] ?? false)) unawaited(_alternarVisto(post));
    showGeneralDialog<void>(
      context: context,
      barrierDismissible: false,
      barrierLabel: 'Fechar post',
      barrierColor: const Color(0xFF0B0B0D),
      pageBuilder: (contexto, _, __) => VisualizadorPostResumidoVacatio(
        post: post,
        onFechar: () => Navigator.of(contexto).pop(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF181819),
      body: SafeArea(
        bottom: false,
        child: Column(children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            decoration: BoxDecoration(
              color: const Color(0xFF0B0B0D).withValues(alpha: .95),
              border: Border(
                  bottom:
                      BorderSide(color: Colors.white.withValues(alpha: .10))),
            ),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 768),
                child: Row(children: [
                  BotaoVoltarEstudos(onPressed: () => Navigator.maybePop(context)),
                  const SizedBox(width: 12),
                  Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('POSTS RESUMIDOS',
                            style: TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.w700,
                                letterSpacing: .8,
                                color: Colors.white)),
                        Text('${_posts.length} conteúdos disponíveis',
                            style: TextStyle(
                                fontSize: 12,
                                color: Colors.white.withValues(alpha: .55))),
                      ]),
                ]),
              ),
            ),
          ),
          Expanded(
            child: _carregando
                ? const Center(
                    child: CircularProgressIndicator(color: corPrincipalEstudos))
                : _posts.isEmpty
                    ? Center(
                        child: Text('Nenhum post resumido na base agora.',
                            style: TextStyle(
                                fontSize: 14,
                                color: Colors.white.withValues(alpha: .55))))
                    : ListView.builder(
                        padding: const EdgeInsets.fromLTRB(16, 16, 16, 48),
                        itemCount: _posts.length,
                        itemBuilder: (context, i) => Center(
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 768),
                            child: Padding(
                              padding: const EdgeInsets.only(bottom: 10),
                              child: _cardPost(_posts[i]),
                            ),
                          ),
                        ),
                      ),
          ),
        ]),
      ),
    );
  }

  Widget _cardPost(PostResumidoFeed post) {
    final visto = _vistos[post.id] ?? false;
    return GestureDetector(
      onTap: () => _abrirPost(post),
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: const Color(0xFF2E3036),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.white.withValues(alpha: .10)),
        ),
        child: Row(children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: SizedBox(
              width: 64,
              height: 80,
              child: post.capaUrl.startsWith('http')
                  ? Image.network(post.capaUrl,
                      cacheWidth: 192,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) =>
                          Container(color: const Color(0xFF18181B)))
                  : Container(color: const Color(0xFF18181B)),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(post.titulo,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w400,
                      color: Colors.white)),
              if (post.subtitulo.isNotEmpty) ...[
                const SizedBox(height: 2),
                Text(post.subtitulo,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                        fontSize: 12,
                        color: Colors.white.withValues(alpha: .55))),
              ],
            ]),
          ),
          const SizedBox(width: 8),
          GestureDetector(
            onTap: () => unawaited(_alternarVisto(post)),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: visto
                    ? const Color(0xFF10B981).withValues(alpha: .20)
                    : Colors.white.withValues(alpha: .05),
                borderRadius: BorderRadius.circular(999),
                border: Border.all(
                    color: visto
                        ? const Color(0xFF34D399).withValues(alpha: .50)
                        : Colors.white.withValues(alpha: .15)),
              ),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                Icon(visto ? Icons.check_circle_outline : Icons.circle_outlined,
                    size: 14,
                    color: visto
                        ? const Color(0xFF34D399)
                        : Colors.white.withValues(alpha: .45)),
                const SizedBox(width: 6),
                Text(visto ? 'Visto' : 'Não visto',
                    style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w400,
                        color: visto
                            ? const Color(0xFF6EE7B7)
                            : Colors.white.withValues(alpha: .55))),
              ]),
            ),
          ),
        ]),
      ),
    );
  }
}
