// Tela de login convertida elemento por elemento de src/pages/Auth.tsx
// do Vacatio real: imagem fixa da menina segurando a Constituicao em
// tela toda, folha de baixo para cima no mobile e card central no desktop.
// Mesma conta e mesmo Supabase: e-mail e senha, Google nativo no Android
// com o mesmo Client ID Web do Vacatio atual e OAuth do Supabase na web
// e no iOS, igual ao fluxo real.
import 'registro_erros.dart';
import 'tema_estudos.dart'
    show
        AssinaturaRelogioEstudos,
        BotaoVoltarEstudos,
        RelogioCompartilhadoEstudos;

import 'dart:async';
import 'dart:math' as math;

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

import 'auth_config.dart';
import 'conta_servicos.dart' show PushService;
import 'detalhes_design_estudos.dart';
import 'plataforma.dart';
import 'velocidade_percebida_estudos.dart';

const _primaria = Color(0xFFE61942);
const _fundo = Color(0xFF181819);

const _imagemFundoLogin = 'assets/images/auth/capa-3.webp';

enum _Modo { login, cadastro, recuperar, codigoRecuperacao, novaSenha }

/// Codigo numerico de recuperacao, regra 605: validade curta,
/// tentativas limitadas e nova senha dentro do proprio aplicativo.
const duracaoCodigoRecuperacaoVacatio = Duration(minutes: 10);
const maxTentativasCodigoRecuperacaoVacatio = 5;
const esperaReenvioCodigoRecuperacaoVacatio = Duration(seconds: 60);

String? validarCodigoRecuperacaoVacatio(String codigo) {
  final limpo = codigo.trim();
  if (limpo.isEmpty) return 'Informe o código enviado para seu e-mail.';
  if (!RegExp(r'^\d{6}$').hasMatch(limpo)) {
    return 'O código tem 6 números. Confira e tente novamente.';
  }
  return null;
}

/// Traduz erros do Supabase Auth igual ao traduzirErroAuth do real.
String traduzirErroAuthVacatio(String? bruto) {
  // Erro generico chega como AuthException(message: ..., statusCode: ...).
  final brutoLower = (bruto ?? '').toLowerCase();
  if (brutoLower.contains('authretryablefetchexception') ||
      brutoLower.contains('clientexception')) {
    return 'Sem conexão. Verifique sua internet e tente novamente.';
  }
  var limpo = (bruto ?? '').trim();
  final embrulho = RegExp(
    r'^(?:AuthException|AuthRetryableFetchException|PostgrestException)\(message: (.+?)(?:, statusCode:.*)?\)$',
    dotAll: true,
  ).firstMatch(limpo);
  if (embrulho != null) limpo = embrulho.group(1)!.trim();
  final msg = limpo.toLowerCase();
  if (msg.isEmpty) return 'Ocorreu um erro. Tente novamente.';
  if (msg.contains('invalid login credentials') ||
      msg.contains('invalid_credentials')) {
    return 'E-mail ou senha incorretos. Verifique seus dados e tente novamente.';
  }
  if (msg.contains('email not confirmed')) {
    return 'Confirme seu e-mail antes de entrar. Verifique sua caixa de entrada.';
  }
  if (msg.contains('user not found')) {
    return 'Não encontramos uma conta com este e-mail.';
  }
  if (msg.contains('already registered')) {
    return 'Este e-mail já está cadastrado. Faça login ou recupere sua senha.';
  }
  final minimoSenha = RegExp(r'password should be at least (\d+)')
      .firstMatch(msg);
  if (minimoSenha != null) {
    return 'A senha deve ter pelo menos ${minimoSenha.group(1)} caracteres.';
  }
  if (msg.contains('weak password') || msg.contains('password is too weak')) {
    return 'Senha muito fraca. Use letras, números e ao menos 6 caracteres.';
  }
  if (msg.contains('over_email_send_rate_limit') ||
      msg.contains('email rate limit')) {
    return 'Muitos e-mails enviados em pouco tempo. Aguarde alguns minutos e tente novamente.';
  }
  if (msg.contains('rate limit') || msg.contains('too many requests')) {
    return 'Muitas tentativas em pouco tempo. Aguarde alguns minutos e tente novamente.';
  }
  if (msg.contains('token has expired') || msg.contains('otp expired')) {
    return 'O código expirou. Solicite um novo.';
  }
  if (msg.contains('invalid token') || msg.contains('invalid otp')) {
    return 'Código inválido. Verifique e tente novamente.';
  }
  if (msg.contains('timeoutexception') || msg.contains('timed out')) {
    return 'O servidor demorou para responder. Tente novamente.';
  }
  if (msg.contains('network') ||
      msg.contains('failed to fetch') ||
      msg.contains('socket')) {
    return 'Sem conexão. Verifique sua internet e tente novamente.';
  }
  if (msg.contains('email') && msg.contains('invalid')) {
    return 'E-mail inválido.';
  }
  if (msg.contains('same password') ||
      msg.contains('different from the old password')) {
    return 'A nova senha deve ser diferente da senha atual.';
  }
  if (msg.contains('signup') && msg.contains('disabled')) {
    return 'Cadastro temporariamente indisponível. Tente novamente mais tarde.';
  }
  if (msg.contains('provider is not enabled') ||
      msg.contains('unsupported provider')) {
    return 'Este tipo de entrada está indisponível no momento.';
  }
  if (msg.contains('captcha')) {
    return 'Não foi possível confirmar que você não é um robô. Tente novamente.';
  }
  if (msg.contains('user is banned') || msg.contains('user_banned')) {
    return 'Esta conta está suspensa. Fale com o suporte.';
  }
  if (msg.contains('session') &&
      (msg.contains('expired') ||
          msg.contains('not found') ||
          msg.contains('missing'))) {
    return 'Sua sessão expirou. Entre novamente.';
  }
  if (msg.contains('authretryablefetchexception') ||
      msg.contains('clientexception') ||
      msg.contains('connection closed') ||
      msg.contains('connection reset')) {
    return 'Sem conexão. Verifique sua internet e tente novamente.';
  }
  if (msg.contains('google') && msg.contains('cancel')) {
    return 'Login com o Google cancelado.';
  }
  // Texto ja em portugues do proprio app passa como esta.
  if (RegExp(r'[ãõçáéíóúâêôà]').hasMatch(msg)) return limpo;
  return 'Ocorreu um erro. Tente novamente.';
}

/// Decide se a recusa do Google nativo deve cair para o OAuth do
/// Supabase no navegador. No Android, pacote ou SHA-1 de assinatura
/// sem cliente OAuth Android no projeto do serverClientId pode voltar
/// como canceled, igual a pessoa fechar o seletor. A descricao separa
/// o cancelamento explicito da pessoa da recusa de configuracao, como
/// Account reauth failed. Sem descricao tambem usa a reserva, para o
/// login nao morrer com um cancelado falso.
bool googleNativoDeveUsarReservaVacatio(GoogleSignInException e) {
  final descricao = (e.description ?? '').toLowerCase();
  if (e.code == GoogleSignInExceptionCode.clientConfigurationError ||
      e.code == GoogleSignInExceptionCode.providerConfigurationError) {
    return true;
  }
  if (e.code == GoogleSignInExceptionCode.unknownError &&
      (descricao.contains('28444') ||
          descricao.contains('developer console') ||
          descricao.contains('not registered') ||
          descricao.contains('oauth'))) {
    return true;
  }
  if (e.code != GoogleSignInExceptionCode.canceled) return false;
  final cancelouPessoa =
      descricao.contains('cancelled by user') ||
      descricao.contains('canceled by user') ||
      descricao.contains('user cancelled') ||
      descricao.contains('user canceled');
  return !cancelouPessoa;
}

/// Validacao local igual aos campos required do real, sem gastar rede.
String? validarEmailVacatio(String email) {
  // Regra 660, Lei de Postel: arruma sozinho espacos, caixa e
  // virgula do dominio, e o erro diz o que falta, na hora.
  final e = normalizarEmailEstudos(email);
  if (e.isEmpty) return 'Informe seu e-mail.';
  if (e.length > 254 ||
      e.contains('..') ||
      e.startsWith('.') ||
      e.split('@').first.length > 64) {
    return 'Confira o e-mail. Exemplo: voce@gmail.com';
  }
  return erroEmailEstudos(e);
}

String? validarSenhaVacatio(String senha) {
  if (senha.isEmpty) return 'Informe sua senha.';
  if (senha.length < 6) return 'A senha deve ter pelo menos 6 caracteres.';
  return null;
}

/// Sair igual ao real: limpa tambem a sessao do Google nativo no Android
/// para a proxima entrada mostrar o seletor de conta. Falha no Google
/// nao bloqueia a saida da conta.
Future<void> sairVacatio() async {
  if (!kIsWeb && ehAndroid) {
    try {
      await _TelaLoginState._inicializarGoogle();
      await GoogleSignIn.instance.signOut();
    } catch (erro, stack) {
      registrarErroEstudos(erro, stack, 'login');
    }
  }
  if (supabaseAnonKeyVacatio.isNotEmpty) {
    await PushService.desregistrarAoSair();
    await Supabase.instance.client.auth.signOut();
  }
}

class TelaLogin extends StatefulWidget {
  const TelaLogin({
    super.key,
    this.cadastroInicial = false,
    this.abrirFormularioInicial = false,
    this.onVoltar,
  });

  /// Vindo da landing page, Iniciar jornada abre direto no cadastro e
  /// Ja tenho conta abre direto no login, sem uma tela intermediaria.
  final bool cadastroInicial;
  final bool abrirFormularioInicial;
  final VoidCallback? onVoltar;

  @override
  State<TelaLogin> createState() => _TelaLoginState();
}

class _TelaLoginState extends State<TelaLogin> {
  final _email = TextEditingController();
  final _senha = TextEditingController();
  final _codigo = TextEditingController();
  final _novaSenha = TextEditingController();
  final _confirmarNovaSenha = TextEditingController();
  late _Modo _modo;
  bool _formularioInicialAberto = false;
  bool _verSenha = false;
  bool _enviando = false;
  bool _googleCarregando = false;
  bool _verNovaSenha = false;
  bool _recuperandoSenha = false;
  int _tentativasCodigo = 0;
  int _segundosReenvio = 0;
  DateTime? _codigoExpiraEm;
  AssinaturaRelogioEstudos? _timerReenvio;
  bool _jaEntrou = false;
  String? _erroFormulario;
  bool _erroFormularioEhErro = true;
  bool _tentouEnviar = false;
  StreamSubscription<AuthState>? _authSub;
  final _revisao = ValueNotifier<int>(0);

  @override
  void setState(VoidCallback fn) {
    super.setState(fn);
    _revisao.value++;
  }

  bool get _configurado => supabaseAnonKeyVacatio.isNotEmpty;
  User? get _usuario =>
      _configurado ? Supabase.instance.client.auth.currentUser : null;

  @override
  void initState() {
    super.initState();
    // Regra 660: validacao na hora, cada tecla redesenha o
    // formulario para o check verde e o erro do campo aparecerem
    // antes de a pessoa sair dele.
    for (final controlador in [
      _email,
      _senha,
      _codigo,
      _novaSenha,
      _confirmarNovaSenha,
    ]) {
      controlador.addListener(_aoDigitarFormulario);
    }
    _modo = widget.cadastroInicial ? _Modo.cadastro : _Modo.login;
    if (widget.abrirFormularioInicial) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || _formularioInicialAberto) return;
        _formularioInicialAberto = true;
        if ((context
                    .getInheritedWidgetOfExactType<MediaQuery>()
                    ?.data
                    .size
                    .width ??
                0) <
            1024) {
          unawaited(_abrirFolha(_modo));
        }
      });
    }
    if (_configurado) {
      _authSub = Supabase.instance.client.auth.onAuthStateChange.listen((e) {
        if (e.session != null &&
            e.event != AuthChangeEvent.passwordRecovery &&
            !_recuperandoSenha &&
            mounted) {
          _entrarNoApp();
        }
      });
      if (!kIsWeb && ehAndroid) {
        // Google pronto antes do toque: entrar direto no seletor nativo,
        // sem tela intermediaria nem espera de inicializacao.
        unawaited(_inicializarGoogle().catchError((Object _) {}));
      }
    }
  }

  void _aoDigitarFormulario() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    for (final controlador in [
      _email,
      _senha,
      _codigo,
      _novaSenha,
      _confirmarNovaSenha,
    ]) {
      controlador.removeListener(_aoDigitarFormulario);
    }
    _authSub?.cancel();
    _revisao.dispose();
    _timerReenvio?.cancel();
    _email.dispose();
    _senha.dispose();
    _codigo.dispose();
    _novaSenha.dispose();
    _confirmarNovaSenha.dispose();
    super.dispose();
  }

  void _entrarNoApp() {
    if (!mounted || _jaEntrou) return;
    _jaEntrou = true;
    final nav = Navigator.of(context);
    if (nav.canPop()) nav.popUntil((r) => r.isFirst);
  }

  void _aviso(String texto, {bool erro = true}) {
    if (!mounted) return;
    // Erro dentro do formulario: no celular a folha modal fica por cima
    // do Scaffold e o SnackBar sozinho some atras dela, parecendo que
    // apertar Entrar nao fez nada.
    setState(() {
      _erroFormulario = texto;
      _erroFormularioEhErro = erro;
    });
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(
          content: Text(texto),
          behavior: SnackBarBehavior.floating,
          margin: const EdgeInsets.fromLTRB(16, 0, 16, 24),
          backgroundColor: const Color(0xF2171717),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(
              color: erro ? const Color(0x66F87171) : const Color(0x6622C55E),
            ),
          ),
          duration: const Duration(seconds: 5),
        ),
      );
  }

  /// Tempo minimo do carregamento visivel ao apertar Entrar.
  /// Sem ele, validacao e falta de chave ligavam e desligavam o
  /// _enviando no mesmo instante sincrono e nenhum quadro com o
  /// CircularProgressIndicator era pintado: apertar parecia nao
  /// fazer nada. 300 ms pinta o carregamento e o aviso vem logo
  /// depois, sem segurar o login de verdade.
  Future<void> _aguardarCarregamentoVisivel() =>
      Future<void>.delayed(const Duration(milliseconds: 300));

  Future<void> _entrarEmail() async {
    if (_enviando || _googleCarregando) return;
    // Carregamento imediato ao apertar: validacao e falta de chave
    // tambem precisam de resposta visivel, nunca silencio.
    setState(() {
      _enviando = true;
      _tentouEnviar = true;
      _erroFormulario = null;
    });
    await _aguardarCarregamentoVisivel();
    if (!mounted) return;
    final erroEmail = validarEmailVacatio(_email.text);
    if (erroEmail != null) {
      setState(() => _enviando = false);
      _aviso(erroEmail);
      return;
    }
    final erroSenha = validarSenhaVacatio(_senha.text);
    if (erroSenha != null) {
      setState(() => _enviando = false);
      _aviso(erroSenha);
      return;
    }
    if (!_configurado) {
      setState(() => _enviando = false);
      _aviso(
        'Este preview abriu sem a chave pública do Supabase, '
        'por isso o login não sai do lugar. Feche a janela preta e '
        'abra de novo pelo bat atualizado do preview.',
      );
      return;
    }
    // Entrar com e-mail e conta que ja existe: nenhum sinal antigo de
    // cadastro pode mandar essa conta de volta para a triagem.
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove('just_signed_up');
    } catch (erro, stack) {
      registrarErroEstudos(erro, stack, 'login');
    }
    try {
      await Supabase.instance.client.auth
          .signInWithPassword(
            email: normalizarEmailEstudos(_email.text),
            password: _senha.text,
          )
          .timeout(const Duration(seconds: 20));
      _entrarNoApp();
    } on AuthException catch (e) {
      _aviso(traduzirErroAuthVacatio(e.message));
    } catch (e) {
      _aviso(traduzirErroAuthVacatio(e.toString()));
    } finally {
      if (mounted) setState(() => _enviando = false);
    }
  }

  void _iniciarEsperaReenvio() {
    _timerReenvio?.cancel();
    _segundosReenvio = esperaReenvioCodigoRecuperacaoVacatio.inSeconds;
    _timerReenvio = RelogioCompartilhadoEstudos.aCada(
      const Duration(seconds: 1),
      (timer) {
        if (!mounted || _segundosReenvio <= 0) {
          timer.cancel();
          return;
        }
        setState(() => _segundosReenvio--);
        if (_segundosReenvio <= 0) timer.cancel();
      },
    );
  }

  Future<void> _recuperar({bool reenvio = false}) async {
    if (_enviando || _googleCarregando) return;
    if (reenvio && _segundosReenvio > 0) return;
    setState(() {
      _enviando = true;
      _erroFormulario = null;
    });
    await _aguardarCarregamentoVisivel();
    if (!mounted) return;
    final erroEmail = validarEmailVacatio(_email.text);
    if (erroEmail != null) {
      setState(() => _enviando = false);
      _aviso(erroEmail);
      return;
    }
    if (!_configurado) {
      setState(() => _enviando = false);
      _aviso(
        'Este preview abriu sem a chave pública do Supabase, '
        'por isso o login não sai do lugar. Feche a janela preta e '
        'abra de novo pelo bat atualizado do preview.',
      );
      return;
    }
    try {
      // Sem redirectTo: o e-mail traz somente o codigo numerico
      // {{ .Token }} do template, nunca link para abrir fora.
      await Supabase.instance.client.auth
          .resetPasswordForEmail(normalizarEmailEstudos(_email.text))
          .timeout(const Duration(seconds: 20));
      if (!mounted) return;
      setState(() {
        _recuperandoSenha = true;
        _tentativasCodigo = 0;
        _codigo.clear();
        _codigoExpiraEm = DateTime.now().add(duracaoCodigoRecuperacaoVacatio);
        _modo = _Modo.codigoRecuperacao;
      });
      _iniciarEsperaReenvio();
      _aviso(
        'Código enviado para seu e-mail. Ele vale por 10 minutos.',
        erro: false,
      );
    } on AuthException catch (e) {
      _aviso(traduzirErroAuthVacatio(e.message));
    } catch (e) {
      _aviso(traduzirErroAuthVacatio(e.toString()));
    } finally {
      if (mounted) setState(() => _enviando = false);
    }
  }

  Future<void> _confirmarCodigo() async {
    if (_enviando) return;
    final erroCodigo = validarCodigoRecuperacaoVacatio(_codigo.text);
    if (erroCodigo != null) {
      _aviso(erroCodigo);
      return;
    }
    if (_codigoExpiraEm != null && DateTime.now().isAfter(_codigoExpiraEm!)) {
      _aviso('O código expirou. Solicite um novo.');
      return;
    }
    if (_tentativasCodigo >= maxTentativasCodigoRecuperacaoVacatio) {
      _aviso('Muitas tentativas com este código. Solicite um novo.');
      return;
    }
    setState(() {
      _enviando = true;
      _erroFormulario = null;
      _recuperandoSenha = true;
    });
    try {
      await Supabase.instance.client.auth
          .verifyOTP(
            email: normalizarEmailEstudos(_email.text),
            token: _codigo.text.trim(),
            type: OtpType.recovery,
          )
          .timeout(const Duration(seconds: 20));
      if (!mounted) return;
      setState(() {
        _modo = _Modo.novaSenha;
        _codigo.clear();
      });
      _aviso('Código confirmado. Agora crie sua nova senha.', erro: false);
    } on AuthException catch (e) {
      _tentativasCodigo++;
      final restantes =
          maxTentativasCodigoRecuperacaoVacatio - _tentativasCodigo;
      _aviso(
        restantes > 0
            ? '${traduzirErroAuthVacatio(e.message)} Tentativas restantes: $restantes.'
            : 'Muitas tentativas com este código. Solicite um novo.',
      );
    } catch (e) {
      _aviso(traduzirErroAuthVacatio(e.toString()));
    } finally {
      if (mounted) setState(() => _enviando = false);
    }
  }

  Future<void> _salvarNovaSenha() async {
    if (_enviando) return;
    final erroSenha = validarSenhaVacatio(_novaSenha.text);
    if (erroSenha != null) {
      _aviso(erroSenha);
      return;
    }
    if (_novaSenha.text != _confirmarNovaSenha.text) {
      _aviso('As senhas não conferem. Digite a mesma senha nos dois campos.');
      return;
    }
    setState(() {
      _enviando = true;
      _erroFormulario = null;
    });
    try {
      await Supabase.instance.client.auth
          .updateUser(UserAttributes(password: _novaSenha.text))
          .timeout(const Duration(seconds: 20));
      if (!mounted) return;
      _novaSenha.clear();
      _confirmarNovaSenha.clear();
      _senha.clear();
      setState(() {
        _recuperandoSenha = false;
        _modo = _Modo.login;
      });
      _aviso('Senha atualizada. Você já entrou na sua conta.', erro: false);
      _entrarNoApp();
    } on AuthException catch (e) {
      _aviso(traduzirErroAuthVacatio(e.message));
    } catch (e) {
      _aviso(traduzirErroAuthVacatio(e.toString()));
    } finally {
      if (mounted) setState(() => _enviando = false);
    }
  }

  // Nonce igual ao real: Google recebe o SHA-256, Supabase o valor bruto.
  // O google_sign_in inicializa uma vez por abertura do app.
  static Future<void>? _googleInit;
  static String? _nonceBruto;

  static Future<void> _inicializarGoogle() {
    return _googleInit ??=
        () async {
          final bytes = List<int>.generate(
            32,
            (_) => math.Random.secure().nextInt(256),
          );
          _nonceBruto = bytes
              .map((b) => b.toRadixString(16).padLeft(2, '0'))
              .join();
          final hash = sha256.convert(_nonceBruto!.codeUnits).toString();
          await GoogleSignIn.instance.initialize(
            serverClientId: googleWebClientIdVacatio,
            nonce: hash,
          );
        }().catchError((Object e) {
          _googleInit = null;
          throw e;
        });
  }

  /// Retorno OAuth do pacote instalado: oficial e Estudos Teste
  /// (.teste) nao podem dividir o mesmo esquema, senao o navegador
  /// devolve a sessao para o aplicativo errado.
  static String? _authRedirectCache;

  static Future<String> _authRedirectAtual() async {
    if (_authRedirectCache != null) return _authRedirectCache!;
    try {
      final info = await PackageInfo.fromPlatform();
      return _authRedirectCache = authRedirectParaPacoteVacatio(
        info.packageName,
      );
    } catch (_) {
      return _authRedirectCache = authRedirectVacatio;
    }
  }

  Future<void> _entrarGoogle() async {
    if (_googleCarregando || _enviando) return;
    setState(() {
      _googleCarregando = true;
      _erroFormulario = null;
    });
    if (!_configurado) {
      setState(() => _googleCarregando = false);
      _aviso(
        'Este preview abriu sem a chave pública do Supabase, '
        'por isso o login não sai do lugar. Feche a janela preta e '
        'abra de novo pelo bat atualizado do preview.',
      );
      return;
    }
    final cadastro = _modo == _Modo.cadastro;
    // Cadastro pelo Google sinaliza conta nova para a triagem, com o
    // instante gravado para o sinal expirar. Entrar numa conta que ja
    // existe apaga qualquer sinal antigo, para a triagem nao voltar
    // para quem ja fez. Erro de cadastro tambem limpa a sinalizacao.
    try {
      final prefs = await SharedPreferences.getInstance();
      if (cadastro) {
        await prefs.setString(
          'just_signed_up',
          DateTime.now().millisecondsSinceEpoch.toString(),
        );
      } else {
        await prefs.remove('just_signed_up');
      }
    } catch (erro, stack) {
      registrarErroEstudos(erro, stack, 'login');
    }
    try {
      if (!kIsWeb && ehAndroid) {
        // Android: seletor de conta nativo, sem navegador, igual ao real.
        // O idToken do mesmo Client ID Web vira sessao do mesmo Supabase.
        await _inicializarGoogle();
        final conta = await GoogleSignIn.instance.authenticate();
        final idToken = conta.authentication.idToken;
        if (idToken == null || idToken.isEmpty) {
          throw const AuthException(
            'O Google não retornou o token de login. Tente de novo.',
          );
        }
        try {
          await Supabase.instance.client.auth.signInWithIdToken(
            provider: OAuthProvider.google,
            idToken: idToken,
            nonce: _nonceBruto,
          );
        } on AuthException catch (e) {
          // Audiencia divergente entre o cliente do app e o provedor do
          // Supabase: a conta foi escolhida, mas o token nao entra.
          // Reserva pelo OAuth do navegador, que usa o cliente do
          // proprio Supabase e volta pelo deep link.
          registrarErroEstudos(e, null, 'login-google-supabase');
          if (!e.message.toLowerCase().contains('audience')) rethrow;
          await _oauthGoogleReserva(cadastro);
          return;
        }
        _entrarNoApp();
      } else {
        // Web e iOS: OAuth do Supabase, mesmo provedor ja configurado.
        // Web volta para esta pagina, iOS volta pelo deep link.
        final abriu = await Supabase.instance.client.auth.signInWithOAuth(
          OAuthProvider.google,
          redirectTo: kIsWeb ? null : await _authRedirectAtual(),
          queryParams: const {'prompt': 'select_account'},
          authScreenLaunchMode: kIsWeb
              ? LaunchMode.platformDefault
              : LaunchMode.externalApplication,
        );
        if (!abriu) {
          throw const AuthException(
            'Não consegui abrir a entrada com o Google. Tente de novo.',
          );
        }
      }
    } on GoogleSignInException catch (e) {
      if (googleNativoDeveUsarReservaVacatio(e)) {
        // Sem cliente Android no Google Cloud para pacote e SHA-1 da
        // assinatura, o Credential Manager pode recusar como canceled.
        // Reserva: OAuth do Supabase pelo navegador, voltando pelo deep
        // link do aplicativo. Cancelamento explicito da pessoa nao entra.
        registrarErroEstudos(e, null, 'login-google-configuracao');
        await _oauthGoogleReserva(cadastro);
        return;
      }
      await _limparRecemCadastrado(cadastro);
      _aviso(switch (e.code) {
        GoogleSignInExceptionCode.canceled => 'Login com o Google cancelado.',
        _ => e.description ?? 'Não consegui entrar com o Google.',
      });
    } on AuthException catch (e) {
      await _limparRecemCadastrado(cadastro);
      _aviso(traduzirErroAuthVacatio(e.message));
    } catch (e) {
      await _limparRecemCadastrado(cadastro);
      _aviso(traduzirErroAuthVacatio(e.toString()));
    } finally {
      if (mounted) setState(() => _googleCarregando = false);
    }
  }

  /// Reserva OAuth do navegador. Falha aqui nao pode virar erro solto:
  /// limpa a sinalizacao de cadastro e avisa em portugues.
  Future<void> _oauthGoogleReserva(bool cadastro) async {
    try {
      final abriu = await Supabase.instance.client.auth.signInWithOAuth(
        OAuthProvider.google,
        redirectTo: await _authRedirectAtual(),
        queryParams: const {'prompt': 'select_account'},
        authScreenLaunchMode: LaunchMode.externalApplication,
      );
      if (!abriu) {
        throw const AuthException(
          'Não consegui abrir a entrada com o Google. Tente de novo.',
        );
      }
    } catch (e) {
      await _limparRecemCadastrado(cadastro);
      _aviso(traduzirErroAuthVacatio(e.toString()));
    }
  }

  Future<void> _limparRecemCadastrado(bool cadastro) async {
    if (!cadastro) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove('just_signed_up');
    } catch (erro, stack) {
      registrarErroEstudos(erro, stack, 'login');
    }
  }

  Future<void> _abrirLegal(String kind) async {
    if (kind != 'termos' && kind != 'privacidade') return;
    await Navigator.of(context).pushNamed('/$kind');
  }

  @override
  Widget build(BuildContext context) {
    if (_usuario != null && !_jaEntrou) {
      // Igual ao real: logado nao ve a tela de login.
      WidgetsBinding.instance.addPostFrameCallback((_) => _entrarNoApp());
    }
    final desktop = MediaQuery.sizeOf(context).width >= 1024;
    return Scaffold(
      backgroundColor: _fundo,
      body: desktop ? _desktop(context) : _mobile(context),
    );
  }

  Widget _avisoFormulario() {
    final texto = _erroFormulario;
    if (texto == null) return const SizedBox.shrink();
    // Reel 20 animacoes regra 507: erro colado no formulario entra
    // deslizando curto, tile Entrar da capa conferida.
    return KeyedSubtree(
      key: const ValueKey('aviso-login'),
      child: ErroInlineEstudos(texto: texto, erro: _erroFormularioEhErro),
    );
  }

  // ── Formulario compartilhado, igual ao renderFormBody do real ──
  Widget _formulario() {
    if (_modo == _Modo.cadastro) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _avisoFormulario(),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 48),
            child: Text(
              'Criar sua conta',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: 'PlayfairDisplay',
                fontSize: 24,
                fontWeight: FontWeight.w700,
                color: Colors.white,
              ),
            ),
          ),
          const SizedBox(height: 6),
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 360),
              child: Text(
                'Use sua conta Google para criar seu acesso e começar a estudar.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w400,
                  color: Color(0xFFB8BCC4),
                  height: 1.45,
                ),
              ),
            ),
          ),
          const SizedBox(height: 20),
          _botaoGoogle(),
          const SizedBox(height: 14),
          _blocoLegalCadastro(),
          _rodapeForm('Já tem conta?', 'Entrar', _Modo.login),
        ],
      );
    }
    if (_modo == _Modo.recuperar ||
        _modo == _Modo.codigoRecuperacao ||
        _modo == _Modo.novaSenha) {
      final codigo = _modo == _Modo.codigoRecuperacao;
      final nova = _modo == _Modo.novaSenha;
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _avisoFormulario(),
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: _primaria.withValues(alpha: .15),
              shape: BoxShape.circle,
            ),
            child: Icon(
              nova
                  ? Icons.lock_reset_outlined
                  : codigo
                  ? Icons.pin_outlined
                  : Icons.key_outlined,
              color: _primaria,
              size: 24,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            nova
                ? 'Criar nova senha'
                : codigo
                ? 'Digite o código'
                : 'Recuperar senha',
            style: const TextStyle(
              fontFamily: 'PlayfairDisplay',
              fontSize: 20,
              fontWeight: FontWeight.w700,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            nova
                ? 'Código confirmado. Crie uma senha nova para sua conta.'
                : codigo
                ? 'Enviamos um código de 6 números para ${_email.text.trim()}. Ele vale por 10 minutos.'
                : 'Informe seu e-mail cadastrado. Enviaremos um código numérico para você digitar aqui no aplicativo.',
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 12,
              color: Color(0xFFA3A3A3),
              height: 1.45,
            ),
          ),
          const SizedBox(height: 16),
          if (!codigo && !nova) ...[
            _campo(
              controller: _email,
              hint: 'Seu e-mail cadastrado',
              icone: Icons.mail_outline,
              teclado: TextInputType.emailAddress,
              autofill: const [AutofillHints.email],
              aoEnviar: (_) => _recuperar(),
              erro: _erroEmailNaHora(),
              certo: emailValidoEstudos(_email.text),
            ),
            const SizedBox(height: 14),
            _botaoPrimario(
              _enviando ? 'Enviando código...' : 'Enviar código',
              () => _recuperar(),
            ),
          ],
          if (codigo) ...[
            _campo(
              controller: _codigo,
              hint: 'Código de 6 números',
              icone: Icons.pin_outlined,
              teclado: TextInputType.number,
              autofill: const [AutofillHints.oneTimeCode],
              maxLength: 6,
              somenteNumeros: true,
              aoEnviar: (_) => _confirmarCodigo(),
              erro: _codigo.text.isNotEmpty && _codigo.text.length < 6
                  ? 'Faltam ${6 - _codigo.text.length} números do código.'
                  : null,
              certo: _codigo.text.length == 6,
            ),
            const SizedBox(height: 14),
            _botaoPrimario(
              _enviando ? 'Confirmando...' : 'Confirmar código',
              _confirmarCodigo,
            ),
            const SizedBox(height: 8),
            TextButton(
              onPressed: (_enviando || _segundosReenvio > 0)
                  ? null
                  : () => _recuperar(reenvio: true),
              style: TextButton.styleFrom(
                minimumSize: const Size(48, 48),
                tapTargetSize: MaterialTapTargetSize.padded,
              ),
              child: Text(
                _segundosReenvio > 0
                    ? 'Reenviar código em $_segundosReenvio s'
                    : 'Reenviar código',
                style: const TextStyle(fontSize: 13, color: _primaria),
              ),
            ),
          ],
          if (nova) ...[
            _campo(
              controller: _novaSenha,
              hint: 'Nova senha',
              icone: Icons.lock_outline,
              obscure: !_verNovaSenha,
              autofill: const [AutofillHints.newPassword],
              erro: _novaSenha.text.isNotEmpty &&
                      _novaSenha.text.length < 6
                  ? 'A senha precisa de pelo menos 6 caracteres.'
                  : null,
              certo: _novaSenha.text.length >= 6,
              sufixo: IconButton(
                tooltip: _verNovaSenha ? 'Ocultar senha' : 'Ver senha',
                onPressed: () => setState(() => _verNovaSenha = !_verNovaSenha),
                icon: Icon(
                  _verNovaSenha
                      ? Icons.visibility_off_outlined
                      : Icons.visibility_outlined,
                  size: 16,
                  color: const Color(0x66FFFFFF),
                ),
              ),
            ),
            const SizedBox(height: 14),
            _campo(
              controller: _confirmarNovaSenha,
              hint: 'Confirmar nova senha',
              icone: Icons.lock_outline,
              obscure: !_verNovaSenha,
              autofill: const [AutofillHints.newPassword],
              aoEnviar: (_) => _salvarNovaSenha(),
              erro: _confirmarNovaSenha.text.isNotEmpty &&
                      _confirmarNovaSenha.text != _novaSenha.text
                  ? 'As senhas não são iguais. Confira a segunda.'
                  : null,
              certo: _confirmarNovaSenha.text.isNotEmpty &&
                  _confirmarNovaSenha.text == _novaSenha.text &&
                  _novaSenha.text.length >= 6,
            ),
            const SizedBox(height: 14),
            _botaoPrimario(
              _enviando ? 'Salvando...' : 'Salvar nova senha',
              _salvarNovaSenha,
            ),
          ],
          const SizedBox(height: 8),
          TextButton(
            onPressed: () => setState(() {
              _modo = _Modo.login;
              _recuperandoSenha = false;
              _codigo.clear();
              _timerReenvio?.cancel();
              _segundosReenvio = 0;
            }),
            style: TextButton.styleFrom(
              minimumSize: const Size(48, 48),
              tapTargetSize: MaterialTapTargetSize.padded,
            ),
            child: const Text(
              '← Voltar para entrar',
              style: TextStyle(fontSize: 12, color: _primaria),
            ),
          ),
        ],
      );
    }
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _avisoFormulario(),
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 48),
          child: Text(
            'Acesse sua conta',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: 'PlayfairDisplay',
              fontSize: 24,
              fontWeight: FontWeight.w700,
              color: Colors.white,
            ),
          ),
        ),
        const SizedBox(height: 4),
        const Text(
          'Entre com o Google ou com e-mail e senha.',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w400,
            color: Color(0xFFB8BCC4),
            height: 1.45,
          ),
        ),
        const SizedBox(height: 20),
        _botaoGoogle(),
        const Padding(
          padding: EdgeInsets.symmetric(vertical: 16),
          child: Row(
            children: [
              Expanded(child: Divider(color: Color(0x1AFFFFFF), height: 1)),
              Padding(
                padding: EdgeInsets.symmetric(horizontal: 12),
                child: Text(
                  'OU COM E-MAIL',
                  style: TextStyle(
                    fontSize: 11,
                    letterSpacing: .8,
                    color: Color(0xFFA3A3A3),
                  ),
                ),
              ),
              Expanded(child: Divider(color: Color(0x1AFFFFFF), height: 1)),
            ],
          ),
        ),
        _campo(
          controller: _email,
          hint: 'Seu e-mail',
          icone: Icons.mail_outline,
          teclado: TextInputType.emailAddress,
          autofill: const [AutofillHints.email, AutofillHints.username],
          erro: _erroEmailNaHora(),
          certo: emailValidoEstudos(_email.text),
        ),
        const SizedBox(height: 14),
        _campo(
          controller: _senha,
          hint: 'Sua senha',
          icone: Icons.lock_outline,
          obscure: !_verSenha,
          autofill: const [AutofillHints.password],
          aoEnviar: (_) => _entrarEmail(),
          erro: _tentouEnviar ? erroSenhaEstudos(_senha.text) : null,
          certo: _senha.text.length >= 6,
          sufixo: IconButton(
            tooltip: _verSenha ? 'Ocultar senha' : 'Ver senha',
            onPressed: () => setState(() => _verSenha = !_verSenha),
            icon: Icon(
              _verSenha
                  ? Icons.visibility_off_outlined
                  : Icons.visibility_outlined,
              size: 16,
              color: const Color(0x66FFFFFF),
            ),
          ),
        ),
        Align(
          alignment: Alignment.centerRight,
          child: TextButton(
            onPressed: () => setState(() {
              _modo = _Modo.recuperar;
            }),
            style: TextButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
              minimumSize: const Size(48, 48),
              tapTargetSize: MaterialTapTargetSize.padded,
            ),
            child: const Text(
              'Esqueci minha senha',
              style: TextStyle(fontSize: 13, color: Color(0xFFC9CDD6)),
            ),
          ),
        ),
        const SizedBox(height: 6),
        _botaoPrimario(_enviando ? 'Entrando...' : 'Entrar', _entrarEmail, seta: true),
        _rodapeForm('Ainda não tem conta?', 'Criar conta', _Modo.cadastro),
      ],
    );
  }

  Widget _rodapeForm(String texto, String acao, _Modo destino) => Container(
    margin: const EdgeInsets.only(top: 14),
    padding: const EdgeInsets.only(top: 14),
    decoration: const BoxDecoration(
      border: Border(top: BorderSide(color: Color(0x1AFFFFFF))),
    ),
    child: Wrap(
      alignment: WrapAlignment.center,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Text(
          texto,
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w400,
            color: Color(0xFFB8BCC4),
          ),
        ),
        TextButton(
          onPressed: () => setState(() => _modo = destino),
          style: TextButton.styleFrom(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 12),
            minimumSize: const Size(48, 48),
            tapTargetSize: MaterialTapTargetSize.padded,
          ),
          child: Text(
            acao,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w400,
              color: _primaria,
            ),
          ),
        ),
      ],
    ),
  );

  // Regra 606: frase legal e links em linhas proprias, centradas.
  // Link como TextButton dentro da frase tem caixa minima de 48 e
  // quebrava a linha desalinhada no Galaxy. Aqui a frase fica inteira
  // numa linha que quebra sozinha e os dois links ficam lado a lado,
  // com alvo de toque de 48 e quebra limpa em fonte ampliada.
  Widget _blocoLegalCadastro() => Column(
    key: const ValueKey('legal-cadastro'),
    mainAxisSize: MainAxisSize.min,
    children: [
      const Text(
        'Ao continuar, você concorda com',
        textAlign: TextAlign.center,
        style: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w400,
          color: Color(0xFFB8BCC4),
          height: 1.45,
        ),
      ),
      Wrap(
        alignment: WrapAlignment.center,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          _linkLegal('Termos de Uso', 'termos'),
          const Text(
            '•',
            style: TextStyle(fontSize: 13, color: Color(0xFF6E727C)),
          ),
          _linkLegal('Política de Privacidade', 'privacidade'),
        ],
      ),
    ],
  );

  Widget _linkLegal(String texto, String kind) => TextButton(
    onPressed: () => _abrirLegal(kind),
    style: TextButton.styleFrom(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
      minimumSize: const Size(48, 48),
      tapTargetSize: MaterialTapTargetSize.padded,
    ),
    child: Text(
      texto,
      textAlign: TextAlign.center,
      style: const TextStyle(
        fontSize: 13,
        height: 1.3,
        fontWeight: FontWeight.w400,
        color: _primaria,
        decoration: TextDecoration.underline,
        decorationColor: _primaria,
      ),
    ),
  );

  String? _erroEmailNaHora() {
    // So reclama depois do @ digitado ou da primeira tentativa,
    // para nao gritar erro em campo ainda sendo preenchido.
    if (!_tentouEnviar && !_email.text.contains('@')) return null;
    return erroEmailEstudos(_email.text);
  }

  Widget _campo({
    required TextEditingController controller,
    required String hint,
    required IconData icone,
    TextInputType? teclado,
    bool obscure = false,
    List<String>? autofill,
    Widget? sufixo,
    ValueChanged<String>? aoEnviar,
    int? maxLength,
    bool somenteNumeros = false,
    String? erro,
    bool certo = false,
  }) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    mainAxisSize: MainAxisSize.min,
    children: [
      TextField(
        controller: controller,
        keyboardType: teclado,
        obscureText: obscure,
        maxLength: maxLength,
        inputFormatters: somenteNumeros
            ? [FilteringTextInputFormatter.digitsOnly]
            : null,
        autofillHints: autofill,
        autocorrect: false,
        enableSuggestions: false,
        textInputAction: aoEnviar == null
            ? TextInputAction.next
            : TextInputAction.done,
        onSubmitted: aoEnviar,
        style: const TextStyle(fontSize: 16, color: Colors.white),
        decoration: InputDecoration(
          labelText: hint,
          floatingLabelBehavior: FloatingLabelBehavior.never,
          hintText: hint,
          hintStyle: const TextStyle(
            fontSize: 16,
            color: Color(0x66FFFFFF),
          ),
          counterText: '',
          prefixIcon: Icon(
            icone,
            size: 16,
            color: const Color(0x66FFFFFF),
          ),
          // Regra 660: check verde na hora em que o campo passa,
          // sem tirar o olho da senha quando ele existe.
          suffixIcon: sufixo ??
              (certo
                  ? const Padding(
                      padding: EdgeInsets.only(right: 12),
                      child: CheckCampoEstudos(),
                    )
                  : null),
          suffixIconConstraints: const BoxConstraints(
            minWidth: 40,
            minHeight: 40,
          ),
          filled: true,
          fillColor: const Color(0x0DFFFFFF),
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 14,
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(
              color: erro != null
                  ? corErroCampoEstudos
                  : const Color(0x1AFFFFFF),
            ),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(
              color: erro != null
                  ? corErroCampoEstudos
                  : _primaria.withValues(alpha: .6),
              width: 2,
            ),
          ),
        ),
      ),
      if (erro != null) ErroCampoEstudos(texto: erro),
    ],
  );

  Widget _botaoGoogle() => SizedBox(
    width: double.infinity,
    child: FilledButton(
      onPressed: _googleCarregando ? null : _entrarGoogle,
      style: FilledButton.styleFrom(
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF171717),
        disabledBackgroundColor: Colors.white.withValues(alpha: .5),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        minimumSize: const Size(48, 56),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        elevation: 8,
      ),
      child: _googleCarregando
          ? const SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: Color(0xFF171717),
              ),
            )
          : const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                _LogoGoogle(),
                SizedBox(width: 12),
                Flexible(
                  child: Text(
                    'Continuar com o Google',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w400),
                  ),
                ),
              ],
            ),
    ),
  );

  // Botao primario no detalhe do reel, regra 476: pulsar para
  // confirmar, elastico ao apertar e Lei de Fitts, grande e perto,
  // igual ao antes e depois do video no botao Entrar.
  Widget _botaoPrimario(
    String texto,
    VoidCallback acao, {
    bool seta = false,
  }) => BotaoConfirmarPulsoEstudos(
    texto: texto,
    // Regra 660, 0,1 segundo: o botao muda de texto na hora do
    // toque, Entrando, Salvando, Enviando, e trava o segundo toque.
    onPressed: _enviando ? null : acao,
    cor: _primaria,
    icone: seta && !_enviando ? Icons.arrow_forward : null,
    carregando: _enviando,
  );

  // Imagem unica e fixa da menina segurando a Constituicao, de cima
  // a baixo e de ponta a ponta. Cover preenche a tela sem faixa vazia,
  // sem rotacao, sem zoom e sem troca ao abrir Cadastrar ou Entrar.
  Widget _fundoFixoLogin() => Positioned.fill(
    child: Image.asset(
      _imagemFundoLogin,
      key: const ValueKey('imagem-fixa-login'),
      cacheWidth: 1080,
      excludeFromSemantics: true,
      fit: BoxFit.cover,
      alignment: const Alignment(0, -.18),
      width: double.infinity,
      height: double.infinity,
    ),
  );

  // ── Mobile com imagem fixa em tela toda ──
  Widget _mobile(BuildContext context) {
    final topo = MediaQuery.paddingOf(context).top;
    final baixo = MediaQuery.paddingOf(context).bottom;
    return Stack(
      children: [
        _fundoFixoLogin(),
        const Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color(0xA805060A),
                  Color(0x2E05060A),
                  Color(0x3805060A),
                  Color(0xF205060A),
                ],
                stops: [0, .30, .55, .88],
              ),
            ),
          ),
        ),
        if (widget.onVoltar != null)
          Positioned(
            top: math.max(topo + 12, 20),
            left: 16,
            child: BotaoVoltarEstudos(
              key: const ValueKey('login-voltar-landing'),
              onPressed: widget.onVoltar,
              tooltip: 'Voltar para a apresentação',
            ),
          ),
        SafeArea(
          bottom: false,
          child: Column(
            children: [
              Padding(
                padding: EdgeInsets.only(top: math.max(topo + 40, 56)),
                // Encolhe em tela estreita ou fonte ampliada,
                // sem estourar a direita.
                child: const FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      _BrasaoVacatio(),
                      SizedBox(width: 10),
                      Text(
                        'ESTUDOS JURÍDICOS',
                        style: TextStyle(
                          fontFamily: 'PlayfairDisplay',
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 2.4,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              // Bloco de baixo rola em tela baixa ou fonte
              // ampliada, ancorado embaixo, sem estourar.
              Expanded(
                child: Align(
                  alignment: Alignment.bottomCenter,
                  child: SingleChildScrollView(
                    reverse: true,
                    child: Padding(
                      padding: EdgeInsets.fromLTRB(
                        24,
                        12,
                        24,
                        math.max(baixo + 24, 32),
                      ),
                      child: Center(
                        child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 400),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text.rich(
                          TextSpan(
                            children: [
                              TextSpan(text: 'O Direito inteiro,\n'),
                              TextSpan(
                                text: 'no seu bolso.',
                                style: TextStyle(
                                  fontStyle: FontStyle.italic,
                                  color: Color(0xFFE8C766),
                                ),
                              ),
                            ],
                          ),
                          style: TextStyle(
                            fontFamily: 'PlayfairDisplay',
                            fontSize: 32,
                            fontWeight: FontWeight.w600,
                            height: 1.16,
                            color: Colors.white,
                            shadows: [
                              Shadow(color: Color(0x99000000), blurRadius: 18),
                            ],
                          ),
                        ),
                        const SizedBox(height: 10),
                        const SizedBox(
                          width: 300,
                          child: Text(
                            'Toda a legislação brasileira, atualizada, narrada e explicada em um só lugar.',
                            style: TextStyle(
                              fontSize: 14.5,
                              height: 1.55,
                              color: Color(0xFFE4DECF),
                            ),
                          ),
                        ),
                        const SizedBox(height: 24),
                        _botaoCadastrar(),
                        const SizedBox(height: 12),
                        SizedBox(
                          width: double.infinity,
                          child: OutlinedButton(
                            onPressed: () => _abrirFolha(_Modo.login),
                            style: OutlinedButton.styleFrom(
                              backgroundColor: Colors.white.withValues(
                                alpha: .08,
                              ),
                              foregroundColor: Colors.white,
                              side: BorderSide(
                                color: Colors.white.withValues(alpha: .4),
                              ),
                              padding: const EdgeInsets.symmetric(vertical: 16),
                              shape: const StadiumBorder(),
                            ),
                            child: const Text(
                              'Entrar',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                        ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _botaoCadastrar() => SizedBox(
    width: double.infinity,
    child: FilledButton(
      onPressed: () => _abrirFolha(_Modo.cadastro),
      style: FilledButton.styleFrom(
        backgroundColor: _primaria,
        foregroundColor: Colors.white,
        padding: const EdgeInsets.symmetric(vertical: 16),
        shape: const StadiumBorder(),
        elevation: 8,
        shadowColor: _primaria.withValues(alpha: .3),
      ),
      child: const Text(
        'Cadastrar',
        style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
      ),
    ),
  );

  Future<void> _abrirFolha(_Modo modo) async {
    setState(() => _modo = modo);
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF2E3036),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (sheetContext) => StatefulBuilder(
        builder: (sheetContext, setSheet) {
          final largura = MediaQuery.sizeOf(sheetContext).width;
          final respiro = largura < 360 ? 20.0 : 28.0;
          return Padding(
            padding: EdgeInsets.only(
              bottom: MediaQuery.viewInsetsOf(sheetContext).bottom,
            ),
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxHeight: MediaQuery.sizeOf(sheetContext).height * .92,
              ),
              child: Stack(
                children: [
                  SingleChildScrollView(
                    padding: EdgeInsets.fromLTRB(
                      respiro,
                      18,
                      respiro,
                      MediaQuery.paddingOf(sheetContext).bottom + 24,
                    ),
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 520),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 44,
                              height: 4,
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: .22),
                                borderRadius: BorderRadius.circular(999),
                              ),
                            ),
                            const SizedBox(height: 22),
                            ValueListenableBuilder<int>(
                              valueListenable: _revisao,
                              builder: (context, _, __) => _formulario(),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    top: 12,
                    right: 12,
                    child: IconButton(
                      tooltip: 'Fechar',
                      onPressed: () => Navigator.pop(sheetContext),
                      style: IconButton.styleFrom(
                        backgroundColor: Colors.white.withValues(alpha: .1),
                        minimumSize: const Size(48, 48),
                        tapTargetSize: MaterialTapTargetSize.padded,
                      ),
                      icon: const Icon(
                        Icons.close,
                        size: 20,
                        color: Colors.white,
                      ),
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

  // ── Desktop com a mesma imagem fixa em tela toda ──
  Widget _desktop(BuildContext context) {
    final largura = MediaQuery.sizeOf(context).width;
    return Stack(
      children: [
        _fundoFixoLogin(),
        const Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color(0x5905060A),
                  Color(0x1F05060A),
                  Color(0xB805060A),
                ],
                stops: [0, .45, 1],
              ),
            ),
          ),
        ),
        Row(
          children: [
            Expanded(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Positioned(
                    left: largura >= 1280 ? 48 : 32,
                    bottom: MediaQuery.sizeOf(context).height * .12,
                    width: math
                        .min(420.0, largura / 2 - 250)
                        .clamp(220.0, 420.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            ClipRRect(
                              borderRadius: BorderRadius.circular(12),
                              child: Image.asset(
                                'assets/images/logo-estudos-juridicos.webp',
                                width: 44,
                                height: 44,
                                cacheWidth: 132,
                                fit: BoxFit.contain,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Container(
                                height: 1,
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    colors: [
                                      _primaria.withValues(alpha: .6),
                                      Colors.transparent,
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'ESTUDOS JURÍDICOS',
                          style: TextStyle(
                            fontFamily: 'PlayfairDisplay',
                            fontSize: (largura * .036).clamp(35, 56),
                            fontWeight: FontWeight.w400,
                            height: .92,
                            color: _primaria,
                          ),
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          'USO PROFISSIONAL',
                          style: TextStyle(
                            fontFamily: 'PlayfairDisplay',
                            fontSize: 20,
                            fontWeight: FontWeight.w700,
                            color: Color(0xD9FFFFFF),
                          ),
                        ),
                        const SizedBox(height: 16),
                        const Text.rich(
                          TextSpan(
                            children: [
                              TextSpan(
                                text: 'Domine a legislação brasileira como um ',
                              ),
                              TextSpan(
                                text: 'verdadeiro profissional do Direito',
                                style: TextStyle(
                                  color: _primaria,
                                  fontWeight: FontWeight.w400,
                                ),
                              ),
                              TextSpan(text: '.'),
                            ],
                          ),
                          style: TextStyle(
                            fontFamily: 'PlayfairDisplay',
                            fontSize: 15,
                            height: 1.35,
                            color: Color(0xE6FFFFFF),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Positioned(
                    top: 40,
                    left: largura * .225,
                    right: 40,
                    child: Column(
                      children: [
                        Image.asset(
                          'assets/images/brasao-republica.webp',
                          width: largura >= 1280 ? 80 : 64,
                          cacheWidth: 240,
                        ),
                        const SizedBox(height: 12),
                        const Text.rich(
                          TextSpan(
                            children: [
                              TextSpan(text: 'Toda a '),
                              TextSpan(
                                text: 'legislação brasileira',
                                style: TextStyle(color: _primaria),
                              ),
                            ],
                          ),
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontFamily: 'PlayfairDisplay',
                            fontSize: 19,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(height: 4),
                        const Text(
                          'em um só lugar, comentada e atualizada',
                          style: TextStyle(
                            fontSize: 13,
                            color: Color(0x99FFFFFF),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Positioned(
                    top: MediaQuery.sizeOf(context).height * .42,
                    bottom: 32,
                    left: largura * .225,
                    right: 40,
                    child: const _CascataLeis(),
                  ),
                ],
              ),
            ),
          ],
        ),
        Positioned(
          top: 24,
          left: 24,
          child: BotaoVoltarEstudos(
            onPressed: widget.onVoltar ?? () => Navigator.maybePop(context),
          ),
        ),
        Center(
          child: Container(
            width: math.min(440.0, largura - 32),
            constraints: BoxConstraints(
              maxHeight: MediaQuery.sizeOf(context).height - 32,
            ),
            margin: const EdgeInsets.all(16),
            padding: const EdgeInsets.all(28),
            decoration: BoxDecoration(
              color: const Color(0xE60A0A0A),
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: _primaria.withValues(alpha: .25)),
              boxShadow: const [
                BoxShadow(
                  color: Color(0xE6000000),
                  blurRadius: 80,
                  offset: Offset(0, 25),
                ),
              ],
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: Image.asset(
                          'assets/images/logo-estudos-juridicos.webp',
                          width: 40,
                          height: 40,
                          cacheWidth: 120,
                          fit: BoxFit.contain,
                        ),
                      ),
                      const SizedBox(width: 12),
                      const Flexible(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            'Estudos Jurídicos',
                            maxLines: 1,
                            style: TextStyle(
                              fontFamily: 'PlayfairDisplay',
                              fontSize: 20,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 1.2,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  if (_modo == _Modo.login || _modo == _Modo.cadastro) ...[
                    Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: .06),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: .1),
                        ),
                      ),
                      child: Row(
                        children: [
                          _abaDesktop('Cadastrar', _Modo.cadastro),
                          _abaDesktop('Entrar', _Modo.login),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),
                  ],
                  _formulario(),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _abaDesktop(String texto, _Modo modo) => Expanded(
    child: FilledButton(
      onPressed: () => setState(() => _modo = modo),
      style: FilledButton.styleFrom(
        backgroundColor: _modo == modo ? _primaria : Colors.transparent,
        foregroundColor: _modo == modo
            ? Colors.white
            : Colors.white.withValues(alpha: .6),
        elevation: 0,
        padding: const EdgeInsets.symmetric(vertical: 10),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      child: Text(
        texto,
        style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w400),
      ),
    ),
  );
}

class _LogoGoogle extends StatelessWidget {
  const _LogoGoogle();
  @override
  Widget build(BuildContext context) =>
      CustomPaint(size: const Size(22, 22), painter: _LogoGooglePainter());
}

class _LogoGooglePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 24;
    void arco(Color cor, double inicio, double varredura) {
      final p = Paint()
        ..color = cor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4.6 * s;
      canvas.drawArc(
        Rect.fromCircle(center: Offset(12 * s, 12 * s), radius: 8.7 * s),
        inicio,
        varredura,
        false,
        p,
      );
    }

    arco(const Color(0xFFEA4335), -2.75, 1.85);
    arco(const Color(0xFFFBBC05), 2.45, 1.55);
    arco(const Color(0xFF34A853), .75, 1.75);
    arco(const Color(0xFF4285F4), -.35, 1.15);
    final barra = Paint()..color = const Color(0xFF4285F4);
    canvas.drawRect(Rect.fromLTWH(12 * s, 10.2 * s, 10.2 * s, 3.6 * s), barra);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _BrasaoVacatio extends StatelessWidget {
  const _BrasaoVacatio();
  @override
  Widget build(BuildContext context) =>
      CustomPaint(size: const Size(28, 28), painter: _BrasaoPainter());
}

class _BrasaoPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 150;
    final ouro = Paint()
      ..color = const Color(0xFFD9A82E)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5 * s;
    canvas.drawCircle(Offset(75 * s, 75 * s), 64 * s, ouro);
    final branco = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5 * s
      ..strokeCap = StrokeCap.round;
    final teto = Path()
      ..moveTo(75 * s, 40 * s)
      ..lineTo(104 * s, 55 * s)
      ..lineTo(46 * s, 55 * s)
      ..close();
    canvas.drawPath(teto, branco);
    for (final x in [55, 75, 95]) {
      canvas.drawLine(Offset(x * s, 65 * s), Offset(x * s, 94 * s), branco);
    }
    canvas.drawLine(Offset(48 * s, 103 * s), Offset(102 * s, 103 * s), branco);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _CascataLeis extends StatefulWidget {
  const _CascataLeis();
  @override
  State<_CascataLeis> createState() => _CascataLeisState();
}

class _CascataLeisState extends State<_CascataLeis>
    with SingleTickerProviderStateMixin {
  static const _leis = <(String, String)>[
    ('CF/88', 'Constituição Federal de 1988'),
    ('CP', 'Código Penal'),
    ('CC', 'Código Civil'),
    ('CPC', 'Código de Processo Civil'),
    ('CPP', 'Código de Processo Penal'),
    ('CLT', 'Consolidação das Leis do Trabalho'),
    ('CDC', 'Código de Defesa do Consumidor'),
    ('CTN', 'Código Tributário Nacional'),
    ('ECA', 'Estatuto da Criança e do Adolescente'),
    ('EOAB', 'Estatuto da OAB'),
    ('CTB', 'Código de Trânsito Brasileiro'),
    ('LEP', 'Lei de Execução Penal'),
    ('LMP', 'Lei Maria da Penha'),
    ('LGPD', 'Lei Geral de Proteção de Dados'),
    ('NLL', 'Nova Lei de Licitações'),
    ('LIA', 'Lei de Improbidade Administrativa'),
    ('LINDB', 'Lei de Introdução às Normas do Direito Brasileiro'),
    ('LJE', 'Lei dos Juizados Especiais'),
  ];
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 28),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _c.stop();
    } else if (!_c.isAnimating) {
      _c.repeat();
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final itens = [..._leis, ..._leis];
    return ShaderMask(
      shaderCallback: (rect) => const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          Colors.transparent,
          Colors.black,
          Colors.black,
          Colors.transparent,
        ],
        stops: [0, .15, .85, 1],
      ).createShader(rect),
      blendMode: BlendMode.dstIn,
      child: AnimatedBuilder(
        animation: _c,
        // Filho montado uma vez: so o deslocamento muda a cada quadro.
        child: OverflowBox(
          alignment: Alignment.topCenter,
          maxHeight: double.infinity,
          child: Column(
            children: [
              for (final lei in itens)
                Container(
                  height: 38,
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: .55),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: _primaria.withValues(alpha: .2)),
                  ),
                  child: Row(
                    children: [
                      SizedBox(
                        width: 70,
                        child: Text(
                          lei.$1,
                          style: const TextStyle(
                            fontFamily: 'PlayfairDisplay',
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            letterSpacing: 1,
                            color: _primaria,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          lei.$2,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 14,
                            color: Color(0xD9FFFFFF),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
        builder: (context, child) {
          const total = 46.0 * 18;
          return ClipRect(
            child: Transform.translate(
              offset: Offset(0, -total * _c.value),
              child: child,
            ),
          );
        },
      ),
    );
  }
}
