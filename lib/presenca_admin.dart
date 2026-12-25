// Presenca global leve, fora do chunk Admin: o rastreador fica
// acima do navegador desde a abertura, entao nao pode morar em
// admin_cadastros.dart, senao puxa a tela Admin inteira para o
// pacote inicial e anula o deferred. A tela Admin importa e
// reexporta daqui, API igual.
import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'auth_config.dart';
import 'inicializacao.dart';
import 'registro_erros.dart';

const intervaloPresencaAdminEstudos = Duration(seconds: 30);

/// Rastreador global de presença. Fica acima do navegador, ouve a
/// sessão e o ciclo de vida, manda sinal ao entrar, a cada 30
/// segundos com o aplicativo visível e quando a função atual muda.
/// Ao sair da conta ou minimizar, o sinal para. A pessoa some da
/// janela online depois de 5 minutos sem sinal, sem apagar o
/// histórico do dia.
class RastreadorPresencaEstudos extends StatefulWidget {
  const RastreadorPresencaEstudos({
    super.key,
    required this.child,
    this.enviarSinal,
    this.ativo = true,
  });

  final Widget child;
  final Future<void> Function(String rota)? enviarSinal;
  final bool ativo;

  static final ValueNotifier<String> rotaAtual = ValueNotifier<String>('/');

  static void atualizarRota(String? rota) {
    final limpa = (rota ?? '').trim();
    if (limpa.isEmpty || !limpa.startsWith('/')) return;
    if (rotaAtual.value != limpa) rotaAtual.value = limpa;
  }

  @override
  State<RastreadorPresencaEstudos> createState() =>
      _RastreadorPresencaEstudosState();
}

class _RastreadorPresencaEstudosState
    extends State<RastreadorPresencaEstudos> with WidgetsBindingObserver {
  Timer? _relogio;
  Timer? _debounceRota;
  StreamSubscription<AuthState>? _auth;
  bool _visivel = true;
  bool _enviando = false;
  String? _usuarioId;
  DateTime? _ultimoEnvio;

  bool get _configurado =>
      widget.enviarSinal != null || supabaseAnonKeyVacatio.isNotEmpty;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    RastreadorPresencaEstudos.rotaAtual.addListener(_rotaMudou);
    if (!widget.ativo || !_configurado) return;
    // O primeiro quadro nao espera o Supabase: a presenca so le
    // Supabase.instance depois da inicializacao, sem perder a
    // assinatura do auth nem o primeiro sinal.
    unawaited(_iniciarAposInicializacao());
  }

  Future<void> _iniciarAposInicializacao() async {
    await InicializacaoEstudos.pronta;
    if (!mounted || !widget.ativo) return;
    try {
      _usuarioId = Supabase.instance.client.auth.currentUser?.id;
      _auth = Supabase.instance.client.auth.onAuthStateChange.listen((estado) {
        final novoId = estado.session?.user.id;
        if (novoId != _usuarioId) {
          _usuarioId = novoId;
          _ultimoEnvio = null;
          if (novoId != null) unawaited(_enviar(forcar: true));
        }
      });
    } catch (erro, stack) {
      registrarErroEstudos(erro, stack, 'presenca_admin');
    }
    _relogio = Timer.periodic(
      intervaloPresencaAdminEstudos,
      (_) => unawaited(_enviar()),
    );
    unawaited(_enviar(forcar: true));
  }

  @override
  void dispose() {
    _relogio?.cancel();
    _debounceRota?.cancel();
    unawaited(_auth?.cancel());
    RastreadorPresencaEstudos.rotaAtual.removeListener(_rotaMudou);
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final visivel = state == AppLifecycleState.resumed ||
        state == AppLifecycleState.inactive;
    if (visivel == _visivel) return;
    _visivel = visivel;
    if (_visivel) unawaited(_enviar(forcar: true));
  }

  void _rotaMudou() {
    _debounceRota?.cancel();
    _debounceRota = Timer(
      const Duration(seconds: 3),
      () => unawaited(_enviar(forcar: true)),
    );
  }

  Future<void> _enviar({bool forcar = false}) async {
    if (!widget.ativo || !_visivel || _enviando) return;
    final agora = DateTime.now();
    if (!forcar &&
        _ultimoEnvio != null &&
        agora.difference(_ultimoEnvio!) <
            const Duration(seconds: 20)) {
      return;
    }
    try {
      final rota = RastreadorPresencaEstudos.rotaAtual.value;
      if (widget.enviarSinal != null) {
        _enviando = true;
        await widget.enviarSinal!(rota);
      } else {
        final usuario = Supabase.instance.client.auth.currentUser;
        if (usuario == null) return;
        _usuarioId = usuario.id;
        _enviando = true;
        await Supabase.instance.client
            .rpc('registrar_presenca_estudos', params: {'p_rota': rota})
            .timeout(const Duration(seconds: 8));
      }
      _ultimoEnvio = DateTime.now();
    } catch (erro, stack) {
      // Presença nunca derruba o aplicativo. Migration ainda não
      // aplicada, rede fora ou sessão vencida só deixam a pessoa
      // fora da janela online até o próximo sinal.
      registrarErroEstudos(erro, stack, 'presenca_admin');
    } finally {
      _enviando = false;
    }
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

