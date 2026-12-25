import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'auth_config.dart';
import 'conta_comum.dart' show ehEmailAdminVacatio;
import 'design_vacatio.dart' show voltarEstudos;
import 'registro_erros.dart';
import 'tema_estudos.dart';

/// Cadastro admin e visão geral trazidos da mecânica do Vacatio.
///
/// A tela nunca lê `profiles` direto. Cadastro, presença, métricas,
/// banimento e exclusão passam por RPC restrita a admin no servidor,
/// porque a lista de e-mails no cliente é só trava de interface e não
/// protege dado pessoal. A presença nasce de sinal a cada 30 segundos
/// com o aplicativo visível. Online agora é sinal dos últimos 5
/// minutos, igual ao Vacatio.
typedef CarregarMapaAdminEstudos = Future<Map<String, dynamic>> Function();
typedef CarregarListaAdminEstudos = Future<List<Map<String, dynamic>>> Function(
  String tipo,
  DateTime dia,
);
typedef CarregarCadastrosAdminEstudos = Future<Map<String, dynamic>> Function(
  String busca,
  int limite,
  int deslocamento,
);
typedef CarregarDossieAdminEstudos = Future<Map<String, dynamic>> Function(
  String usuarioId,
);
typedef GerenciarUsuarioAdminEstudos = Future<Map<String, dynamic>> Function(
  String usuarioId,
  String acao,
);

const janelaOnlineAdminEstudos = Duration(minutes: 5);
const intervaloPresencaAdminEstudos = Duration(seconds: 30);
const intervaloVisaoGeralAdminEstudos = Duration(seconds: 10);

/// Cor do numero dos cards da Visao geral, regra de Wesley em
/// 2026-12-23: zero fica branco e, de 1 para cima, o numero assume
/// a mesma cor do icone da etapa, por exemplo azul em Viu planos.
/// Vale para todos os cards, online e triagem de assinatura.
Color corNumeroVisaoGeralAdminEstudos(int valor, Color corIcone) =>
    valor > 0 ? corIcone : Colors.white;

bool onlineAgoraAdminEstudos(Object? ultimoSinal, DateTime agora) {
  final instante = _dataAdmin(ultimoSinal);
  if (instante == null) return false;
  final diferenca = agora.difference(instante);
  // Tolerância de 60 segundos para relógio do aparelho adiantado,
  // igual à lista online do Vacatio.
  return diferenca >= const Duration(seconds: -60) &&
      diferenca <= janelaOnlineAdminEstudos;
}

String rotuloRotaPresencaEstudos(String? rota) {
  final caminho = (rota ?? '/').trim().toLowerCase();
  if (caminho.isEmpty || caminho == '/') return 'Início';
  if (caminho.startsWith('/admin-clientes')) return 'Admin, Clientes';
  if (caminho.startsWith('/admin-cadastros')) return 'Admin, Cadastro';
  if (caminho.startsWith('/admin')) return 'Área Admin';
  if (caminho.startsWith('/vade-mecum') || caminho.startsWith('/leis')) {
    return 'Vade Mecum';
  }
  if (caminho.startsWith('/aulas')) return 'Aulas Interativas';
  if (caminho.startsWith('/biblioteca')) return 'Biblioteca';
  if (caminho.startsWith('/tutoriais')) return 'Tutoriais';
  if (caminho.startsWith('/praticar') ||
      caminho.startsWith('/questoes') ||
      caminho.startsWith('/flashcards') ||
      caminho.startsWith('/simulados') ||
      caminho.startsWith('/licoes')) {
    return 'Praticar';
  }
  if (caminho.startsWith('/chat')) return 'Chat Jurídico';
  if (caminho.startsWith('/me-explique') || caminho.startsWith('/professor')) {
    return 'Professor';
  }
  if (caminho.startsWith('/horus')) return 'Horus';
  if (caminho.startsWith('/dicionario')) return 'Dicionário Jurídico';
  if (caminho.startsWith('/mapas')) return 'Mapas Mentais';
  if (caminho.startsWith('/resumos')) return 'Resumos';
  if (caminho.startsWith('/audioaulas')) return 'Audioaulas';
  if (caminho.startsWith('/videoaulas')) return 'Videoaulas';
  if (caminho.startsWith('/pilulas')) return 'Pílulas';
  if (caminho.startsWith('/filmes')) return 'Filmes Jurídicos';
  if (caminho.startsWith('/boletins')) return 'Boletins';
  if (caminho.startsWith('/noticias') || caminho.startsWith('/feed')) {
    return 'Notícias';
  }
  if (caminho.startsWith('/blog')) return 'Blog';
  if (caminho.startsWith('/offline') || caminho.startsWith('/modo-offline')) {
    return 'Offline';
  }
  if (caminho.startsWith('/planos') || caminho.startsWith('/assinatura')) {
    return 'Planos';
  }
  if (caminho.startsWith('/perfil') || caminho.startsWith('/conta')) {
    return 'Conta';
  }
  if (caminho.startsWith('/configuracoes')) return 'Configurações';
  if (caminho.startsWith('/buscar')) return 'Busca';
  if (caminho.startsWith('/desktop')) return 'Desktop';
  final limpo = caminho.replaceAll(RegExp(r'^/+'), '').split('/').first;
  if (limpo.isEmpty) return 'Início';
  final palavras = limpo.replaceAll('-', ' ').split(' ');
  return palavras
      .map((p) => p.isEmpty ? p : '${p[0].toUpperCase()}${p.substring(1)}')
      .join(' ');
}

String formatarTempoPresencaEstudos(num? segundos) {
  final total = math.max(0, (segundos ?? 0).round());
  if (total < 60) return '$total s';
  final minutos = total ~/ 60;
  if (minutos < 60) return '$minutos min';
  final horas = minutos ~/ 60;
  final resto = minutos % 60;
  return resto == 0 ? '${horas}h' : '${horas}h ${resto}min';
}

String normalizarBuscaAdminEstudos(String texto) {
  const de = 'àáâãäåèéêëìíîïòóôõöùúûüçñýÿ';
  const para = 'aaaaaaeeeeiiiiooooouuuucnyy';
  final buffer = StringBuffer();
  for (final caractere in texto.trim().toLowerCase().split('')) {
    final indice = de.indexOf(caractere);
    buffer.write(indice >= 0 ? para[indice] : caractere);
  }
  return buffer.toString().replaceAll(RegExp(r'\s+'), ' ');
}

bool cadastroCorrespondeBuscaAdminEstudos(
  Map<String, dynamic> pessoa,
  String busca,
) {
  final termo = normalizarBuscaAdminEstudos(busca);
  if (termo.isEmpty) return true;
  final alvo = normalizarBuscaAdminEstudos(
    '${pessoa['nome'] ?? ''} ${pessoa['email'] ?? ''}',
  );
  return termo.split(' ').every(alvo.contains);
}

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

class _RastreadorPresencaEstudosState extends State<RastreadorPresencaEstudos>
    with WidgetsBindingObserver {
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
    final visivel =
        state == AppLifecycleState.resumed ||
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
        agora.difference(_ultimoEnvio!) < const Duration(seconds: 20)) {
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

Map<String, dynamic> _mapaAdmin(Object? valor) {
  if (valor is Map<String, dynamic>) return valor;
  if (valor is Map) {
    return valor.map((chave, item) => MapEntry('$chave', item));
  }
  return <String, dynamic>{};
}

List<Map<String, dynamic>> _listaAdmin(Object? valor) {
  if (valor is! List) return const [];
  return valor.map(_mapaAdmin).toList(growable: false);
}

int _inteiroAdmin(Object? valor) {
  if (valor is num) return valor.round();
  return int.tryParse('${valor ?? ''}') ?? 0;
}

bool _boolAdmin(Object? valor) =>
    valor == true || valor == 1 || '$valor'.toLowerCase() == 'true';

String _textoAdmin(Object? valor, [String reserva = '']) {
  final texto = '${valor ?? ''}'.trim();
  return texto.isEmpty || texto == 'null' ? reserva : texto;
}

DateTime? _dataAdmin(Object? valor) {
  if (valor is DateTime) return valor.toLocal();
  return DateTime.tryParse('${valor ?? ''}')?.toLocal();
}

String _doisDigitos(int valor) => valor.toString().padLeft(2, '0');

String _dataHoraAdmin(Object? valor) {
  final data = _dataAdmin(valor);
  if (data == null) return 'Sem registro';
  return '${_doisDigitos(data.day)}/${_doisDigitos(data.month)}/${data.year} '
      'às ${_doisDigitos(data.hour)}:${_doisDigitos(data.minute)}';
}

String _horaAdmin(Object? valor) {
  final data = _dataAdmin(valor);
  if (data == null) return '';
  return '${_doisDigitos(data.hour)}:${_doisDigitos(data.minute)}';
}

/// Diagnóstico curto da presença, com os campos que a migration 026
/// já devolve. Zero online sem nenhum sinal de usuário comum é
/// diferente de zero com gente registrada fora da janela: a tela diz
/// qual dos dois é, em vez de deixar o zero parecendo erro.
String diagnosticoPresencaAdminEstudos(Map<String, dynamic> metricas) {
  final total = _inteiroAdmin(metricas['presenca_nao_admin_total']);
  if (total <= 0) {
    return 'Nenhum sinal de usuário comum ainda no aplicativo novo. '
        'Quem está no aplicativo antigo/Cloud não aparece aqui.';
  }
  final hora = _horaAdmin(metricas['ultimo_sinal_presenca_em']);
  return 'Presença registrada de $total pessoa${total == 1 ? '' : 's'} '
      'sem admin${hora.isEmpty ? '' : ', último sinal às $hora'}.';
}

String _tempoDesdeAdmin(Object? valor, DateTime agora) {
  final data = _dataAdmin(valor);
  if (data == null) return 'sem sinal';
  final diferenca = agora.difference(data);
  if (diferenca.inSeconds < 45) return 'agora';
  if (diferenca.inMinutes < 60) return 'há ${diferenca.inMinutes} min';
  if (diferenca.inHours < 24) return 'há ${diferenca.inHours}h';
  return 'há ${diferenca.inDays} d';
}

String _nomePessoaAdmin(Map<String, dynamic> pessoa) {
  final nome = _textoAdmin(pessoa['nome']);
  if (nome.isNotEmpty) return nome;
  final email = _textoAdmin(pessoa['email']);
  return email.contains('@') ? email.split('@').first : 'Sem nome';
}

String _iniciaisAdmin(String nome) {
  final partes = nome.trim().split(RegExp(r'\s+'));
  if (partes.isEmpty || partes.first.isEmpty) return '?';
  if (partes.length == 1) return partes.first[0].toUpperCase();
  return '${partes.first[0]}${partes.last[0]}'.toUpperCase();
}

String _rotuloProviderAdmin(Object? provider) =>
    switch (_textoAdmin(provider).toLowerCase()) {
      'google' => 'Google',
      'apple' => 'Apple iOS',
      'phone' => 'Celular',
      _ => 'E-mail',
    };

String _mensagemErroAdmin(Object erro) {
  final texto = '$erro';
  if (texto.contains('PGRST202') ||
      texto.contains('404') ||
      texto.contains('Could not find the function')) {
    return 'A tabela de presença e as funções do Cadastro ainda não '
        'foram ativadas no servidor. A migration 024 precisa rodar '
        'no banco do Estudos.';
  }
  if (texto.contains('admin_required') || texto.contains('Acesso restrito')) {
    return 'Esta conta não tem acesso de administrador no servidor.';
  }
  if (texto.contains('Failed host lookup') ||
      texto.contains('SocketException') ||
      texto.contains('TimeoutException')) {
    return 'Sem conexão com o servidor agora. Tente de novo em instantes.';
  }
  return 'Não foi possível carregar os cadastros agora.';
}

Future<Map<String, dynamic>> _rpcMapaAdmin(
  String nome, [
  Map<String, dynamic>? parametros,
]) async {
  final resposta = await Supabase.instance.client
      .rpc(nome, params: parametros)
      .timeout(const Duration(seconds: 15));
  return _mapaAdmin(resposta);
}

Future<List<Map<String, dynamic>>> _rpcListaAdmin(
  String nome, [
  Map<String, dynamic>? parametros,
]) async {
  final resposta = await Supabase.instance.client
      .rpc(nome, params: parametros)
      .timeout(const Duration(seconds: 15));
  if (resposta is List) return _listaAdmin(resposta);
  return _listaAdmin(_mapaAdmin(resposta)['itens']);
}

String _diaSqlAdmin(DateTime dia) =>
    '${dia.year}-${_doisDigitos(dia.month)}-${_doisDigitos(dia.day)}';

class _PontoOnlineAdmin extends StatefulWidget {
  const _PontoOnlineAdmin({this.ativo = true});
  final bool ativo;

  @override
  State<_PontoOnlineAdmin> createState() => _PontoOnlineAdminState();
}

class _PontoOnlineAdminState extends State<_PontoOnlineAdmin>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controle;

  @override
  void initState() {
    super.initState();
    _controle = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _ajustarPulso();
  }

  @override
  void didUpdateWidget(_PontoOnlineAdmin antigo) {
    super.didUpdateWidget(antigo);
    _ajustarPulso();
  }

  void _ajustarPulso() {
    // Ponto parado ou com reducao de movimento nao mantem o
    // controlador girando escondido, regra 613.
    if (!widget.ativo || MediaQuery.disableAnimationsOf(context)) {
      _controle.stop();
      _controle.value = 1;
    } else if (!_controle.isAnimating) {
      _controle.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _controle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduzir = MediaQuery.disableAnimationsOf(context);
    final ponto = Container(
      width: 10,
      height: 10,
      decoration: BoxDecoration(
        color: widget.ativo ? corVerdeVivo : corMutedTexto,
        shape: BoxShape.circle,
      ),
    );
    if (!widget.ativo || reduzir) return ponto;
    return FadeTransition(
      opacity: Tween<double>(begin: .45, end: 1).animate(_controle),
      child: ponto,
    );
  }
}

class _AvatarPessoaAdmin extends StatelessWidget {
  const _AvatarPessoaAdmin({required this.pessoa, this.raio = 22});
  final Map<String, dynamic> pessoa;
  final double raio;

  @override
  Widget build(BuildContext context) {
    var avatar = '';
    for (final campo in const [
      'avatar_url',
      'foto_url',
      'photo_url',
      'picture',
      'avatar',
    ]) {
      final foto = _textoAdmin(pessoa[campo]);
      if (foto.startsWith('http')) {
        avatar = foto;
        break;
      }
    }
    final nome = _nomePessoaAdmin(pessoa);
    return CircleAvatar(
      key: ValueKey('admin-cadastro-avatar-${pessoa['id']}'),
      radius: raio,
      backgroundColor: corMuted,
      foregroundImage: avatar.isEmpty ? null : NetworkImage(avatar),
      onForegroundImageError: avatar.isEmpty ? null : (_, __) {},
      child: Text(
        _iniciaisAdmin(nome),
        style: TextStyle(
          color: corTexto,
          fontSize: raio * .72,
          fontWeight: FontWeight.w400,
        ),
      ),
    );
  }
}

class _SeloAdmin extends StatelessWidget {
  const _SeloAdmin(this.texto, {this.cor = corPrincipal});
  final String texto;
  final Color cor;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
    decoration: BoxDecoration(
      color: cor.withValues(alpha: .16),
      borderRadius: BorderRadius.circular(999),
      border: Border.all(color: cor.withValues(alpha: .55)),
    ),
    child: Text(
      texto,
      style: TextStyle(
        color: cor,
        fontSize: 10,
        fontWeight: FontWeight.w600,
        letterSpacing: .4,
      ),
    ),
  );
}

/// Seis cards de visão geral e funil, ordem de Wesley em
/// 2026-12-23: online nos últimos 5 minutos, cadastrados hoje, viu
/// planos, abriu checkout para preencher os dados, enviou pagamento
/// e assinou ou iniciou teste. Cada número conta pessoas distintas
/// no dia e abre a lista real da etapa.
/// Atualiza a cada 10 segundos e também quando a tabela de presença
/// muda em tempo real. O selo ao vivo só aparece com o canal de
/// tempo real confirmado; sem ele, o texto avisa a reconexão e a
/// atualização de 10 em 10 segundos continua valendo.
class VisaoGeralAdminEstudos extends StatefulWidget {
  const VisaoGeralAdminEstudos({
    super.key,
    this.carregarMetricas,
    this.carregarLista,
    this.carregarTotais,
    this.carregarDossie,
    this.gerenciarUsuario,
    this.tempoReal = true,
  });

  final CarregarMapaAdminEstudos? carregarMetricas;
  final CarregarListaAdminEstudos? carregarLista;
  final CarregarMapaAdminEstudos? carregarTotais;
  final CarregarDossieAdminEstudos? carregarDossie;
  final GerenciarUsuarioAdminEstudos? gerenciarUsuario;
  final bool tempoReal;

  @override
  State<VisaoGeralAdminEstudos> createState() => _VisaoGeralAdminEstudosState();
}

class _VisaoGeralAdminEstudosState extends State<VisaoGeralAdminEstudos> {
  Map<String, dynamic>? _metricas;
  Object? _erro;
  bool _carregando = true;
  int _novosCadastros = 0;
  Timer? _relogio;
  Timer? _debounceRealtime;
  Timer? _reconexaoRealtime;
  RealtimeChannel? _canal;
  bool _aoVivo = false;
  bool _descartado = false;
  DateTime? _ultimaAtualizacao;

  @override
  void initState() {
    super.initState();
    unawaited(_carregar());
    _relogio = Timer.periodic(
      intervaloVisaoGeralAdminEstudos,
      (_) => unawaited(_carregar(silencioso: true)),
    );
    _ligarRealtime();
  }

  @override
  void dispose() {
    _descartado = true;
    _relogio?.cancel();
    _debounceRealtime?.cancel();
    _reconexaoRealtime?.cancel();
    final canal = _canal;
    if (canal != null) {
      try {
        Supabase.instance.client.removeChannel(canal);
      } catch (erro, stack) {
        registrarErroEstudos(erro, stack, 'admin_visao_geral');
      }
    }
    super.dispose();
  }

  void _ligarRealtime() {
    if (!widget.tempoReal ||
        widget.carregarMetricas != null ||
        supabaseAnonKeyVacatio.isEmpty) {
      return;
    }
    try {
      void agendar(PostgresChangePayload _) {
        _debounceRealtime?.cancel();
        _debounceRealtime = Timer(
          const Duration(milliseconds: 700),
          () => unawaited(_carregar(silencioso: true)),
        );
      }

      _canal = Supabase.instance.client
          .channel('admin-presenca-estudos')
          .onPostgresChanges(
            event: PostgresChangeEvent.all,
            schema: 'public',
            table: 'user_activity_log',
            callback: agendar,
          )
          .onPostgresChanges(
            event: PostgresChangeEvent.all,
            schema: 'public',
            table: 'user_daily_activity',
            callback: agendar,
          )
          .subscribe((estado, erro) {
            if (_descartado || !mounted) return;
            final vivo = estado == RealtimeSubscribeStatus.subscribed;
            if (vivo != _aoVivo) setState(() => _aoVivo = vivo);
            if (!vivo) _agendarReconexaoRealtime();
          });
    } catch (erro, stack) {
      registrarErroEstudos(erro, stack, 'admin_visao_geral');
    }
  }

  void _agendarReconexaoRealtime() {
    _reconexaoRealtime?.cancel();
    _reconexaoRealtime = Timer(const Duration(seconds: 5), () {
      if (_descartado || !mounted) return;
      final antigo = _canal;
      _canal = null;
      if (antigo != null) {
        try {
          Supabase.instance.client.removeChannel(antigo);
        } catch (erro, stack) {
          registrarErroEstudos(erro, stack, 'admin_visao_geral');
        }
      }
      _ligarRealtime();
    });
  }

  Future<void> _carregar({bool silencioso = false}) async {
    if (!silencioso && mounted) {
      setState(() {
        _carregando = true;
        _erro = null;
      });
    }
    try {
      final metricas = widget.carregarMetricas != null
          ? await widget.carregarMetricas!()
          : await _rpcMapaAdmin('admin_metricas_dia_estudos');
      if (!mounted) return;
      // Regra 519: numero real entra na tela assim que a RPC
      // responde. A leitura de cadastros vistos no aparelho roda
      // depois, sem segurar os cards em placeholder.
      setState(() {
        _metricas = metricas;
        _ultimaAtualizacao = DateTime.now();
        _carregando = false;
        _erro = null;
      });
      final cadastrados = _inteiroAdmin(metricas['cadastrados_hoje']);
      var novos = 0;
      try {
        final prefs = await SharedPreferences.getInstance();
        final chave =
            'admin_cadastrados_vistos:${_diaSqlAdmin(DateTime.now())}';
        final vistos = prefs.getInt(chave);
        if (vistos == null) {
          await prefs.setInt(chave, cadastrados);
        } else if (cadastrados > vistos) {
          novos = cadastrados - vistos;
        }
      } catch (erro, stack) {
        registrarErroEstudos(erro, stack, 'admin_visao_geral');
      }
      if (!mounted) return;
      setState(() => _novosCadastros = novos);
    } catch (erro, stack) {
      registrarErroEstudos(erro, stack, 'admin_visao_geral');
      if (!mounted) return;
      setState(() {
        _carregando = false;
        if (_metricas == null) _erro = erro;
      });
    }
  }

  Future<void> _marcarCadastrosVistos() async {
    final total = _inteiroAdmin(_metricas?['cadastrados_hoje']);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(
        'admin_cadastrados_vistos:${_diaSqlAdmin(DateTime.now())}',
        total,
      );
    } catch (erro, stack) {
      registrarErroEstudos(erro, stack, 'admin_visao_geral');
    }
    if (mounted) setState(() => _novosCadastros = 0);
  }

  void _abrirLista(String tipo, String titulo) {
    if (tipo == 'cadastrados') unawaited(_marcarCadastrosVistos());
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: corFundo,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => _FolhaListaDiaAdmin(
        tipo: tipo,
        titulo: titulo,
        carregarLista: widget.carregarLista,
        carregarTotais: widget.carregarTotais,
        carregarDossie: widget.carregarDossie,
        gerenciarUsuario: widget.gerenciarUsuario,
      ),
    );
  }

  Widget _card({
    required String tipo,
    required String titulo,
    required IconData icone,
    required Color cor,
    required int valor,
    required bool compacto,
    int selo = 0,
  }) {
    // Regra 517: card compacto da Visao geral mostra so icone,
    // numero e titulo. Descricao, seta e selo visual nao entram;
    // o selo de novos continua apenas na semantica de acessibilidade.
    return Semantics(
      button: true,
      label:
          '$titulo, $valor${selo > 0 ? '. $selo novo${selo == 1 ? '' : 's'}' : ''}. Toque para ver as pessoas',
      child: Material(
        color: corCard,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          key: ValueKey('admin-visao-$tipo'),
          borderRadius: BorderRadius.circular(14),
          onTap: () => _abrirLista(tipo, titulo),
          child: Container(
            padding: EdgeInsets.all(compacto ? 8 : 10),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: corBorda),
            ),
            child: LayoutBuilder(
              builder: (context, constraints) => Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(icone, color: cor, size: compacto ? 18 : 20),
                  SizedBox(height: compacto ? 4 : 5),
                  SizedBox(
                    height: compacto ? 22 : 26,
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        '$valor',
                        key: ValueKey('admin-visao-numero-$tipo'),
                        maxLines: 1,
                        style: TextStyle(
                          color: corNumeroVisaoGeralAdminEstudos(valor, cor),
                          fontSize: compacto ? 21 : 25,
                          fontWeight: FontWeight.w400,
                          height: 1,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 2),
                  SizedBox(
                    height: compacto ? 32 : 34,
                    width: constraints.maxWidth,
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.topLeft,
                      child: SizedBox(
                        width: constraints.maxWidth,
                        child: Text(
                          titulo,
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: corTexto,
                            fontSize: compacto ? 10.5 : 12.5,
                            fontWeight: FontWeight.w400,
                            height: 1.12,
                          ),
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
    );
  }

  @override
  Widget build(BuildContext context) {
    final metricas = _metricas ?? const <String, dynamic>{};
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Expanded(
              child: Text(
                'Visão geral',
                style: TextStyle(
                  color: corTexto,
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            IconButton(
              tooltip: 'Atualizar visão geral',
              onPressed: () => unawaited(_carregar()),
              icon: const Icon(Icons.refresh, color: corMutedTexto),
            ),
          ],
        ),
        Text(
          _aoVivo
              ? 'Ao vivo agora'
                    '${_ultimaAtualizacao == null ? '' : ', atualizado às ${_doisDigitos(_ultimaAtualizacao!.hour)}:${_doisDigitos(_ultimaAtualizacao!.minute)}:${_doisDigitos(_ultimaAtualizacao!.second)}'}'
                    '. Toque num card para ver as pessoas.'
              : 'Atualiza a cada 10 segundos enquanto o tempo real '
                    'reconecta. Toque num card para ver as pessoas.',
          key: const ValueKey('admin-visao-tempo-real'),
          style: TextStyle(
            color: _aoVivo ? corVerdeVivo : corMutedTexto,
            fontSize: 12,
          ),
        ),
        // Fonte em linha discreta, nunca caixa âmbar de alerta: o
        // escopo continua dito, sem parecer erro na tela. O texto
        // longo do servidor fica no diagnóstico da RPC, não na tela.
        if (_textoAdmin(metricas['fonte']).isNotEmpty) ...[
          const SizedBox(height: 6),
          Row(
            key: const ValueKey('admin-visao-fonte'),
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(Icons.info_outline, size: 14, color: corMutedTexto),
              const SizedBox(width: 6),
              const Expanded(
                child: Text(
                  'Fonte: VPS, aplicativo novo, sem contar admin. '
                  'Aplicativo antigo/Cloud ainda não entra aqui.',
                  style: TextStyle(
                    color: corMutedTexto,
                    fontSize: 11.5,
                    height: 1.3,
                  ),
                ),
              ),
            ],
          ),
        ],
        const SizedBox(height: 12),
        if (_erro != null)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: corCard,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: corPrincipal.withValues(alpha: .55)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _mensagemErroAdmin(_erro!),
                  style: const TextStyle(color: corTexto, height: 1.4),
                ),
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  onPressed: () => unawaited(_carregar()),
                  icon: const Icon(Icons.refresh),
                  label: const Text('Tentar de novo'),
                ),
              ],
            ),
          )
        else
          LayoutBuilder(
            builder: (context, constraints) {
              final compacto = constraints.maxWidth < 760;

              Widget secao({
                required String chave,
                required String titulo,
                required List<Widget> cards,
              }) {
                // Regra 517: cada secao e uma unica fileira, tambem
                // no celular. Presenca tem 4 cards e triagem tem 5.
                return Column(
                  key: ValueKey(chave),
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      titulo,
                      style: const TextStyle(
                        color: corMutedTexto,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        letterSpacing: .8,
                      ),
                    ),
                    const SizedBox(height: 8),
                    SizedBox(
                      height: compacto ? 96 : 108,
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          for (var i = 0; i < cards.length; i++) ...[
                            if (i > 0)
                              SizedBox(width: compacto ? 6 : 10),
                            Expanded(child: cards[i]),
                          ],
                        ],
                      ),
                    ),
                  ],
                );
              }

              // Presenca e cadastro nunca misturam com a triagem da
              // assinatura: sao duas perguntas diferentes do Wesley.
              final presencaCadastro = [
                _card(
                  tipo: 'online_5min',
                  titulo: 'Online 5 min',
                  icone: Icons.circle,
                  cor: corVerdeVivo,
                  valor: _inteiroAdmin(metricas['online_5min']),
                  compacto: compacto,
                ),
                _card(
                  tipo: 'online_30min',
                  titulo: 'Online 30 min',
                  icone: Icons.schedule_outlined,
                  cor: corVerdeVivo,
                  valor: _inteiroAdmin(metricas['online_30min']),
                  compacto: compacto,
                ),
                _card(
                  tipo: 'online_hoje',
                  titulo: 'Online hoje',
                  icone: Icons.groups_outlined,
                  cor: const Color(0xFF38BDF8),
                  valor: _inteiroAdmin(metricas['online_hoje']),
                  compacto: compacto,
                ),
                _card(
                  tipo: 'cadastrados',
                  titulo: 'Cadastrados hoje',
                  icone: Icons.person_add_alt_1_outlined,
                  cor: corPrincipalClara,
                  valor: _inteiroAdmin(metricas['cadastrados_hoje']),
                  compacto: compacto,
                  selo: _novosCadastros,
                ),
              ];
              final triagemAssinatura = [
                _card(
                  tipo: 'viu_planos',
                  titulo: 'Viu planos',
                  icone: Icons.visibility_outlined,
                  cor: const Color(0xFF38BDF8),
                  valor: _inteiroAdmin(metricas['viu_planos_hoje']),
                  compacto: compacto,
                ),
                _card(
                  tipo: 'abriu_checkout',
                  titulo: 'Abriu checkout',
                  icone: Icons.shopping_cart_outlined,
                  cor: const Color(0xFFA78BFA),
                  valor: _inteiroAdmin(metricas['abriu_checkout_hoje']),
                  compacto: compacto,
                ),
                _card(
                  tipo: 'preencheu_informacoes',
                  titulo: 'Preencheu informações',
                  icone: Icons.edit_note_outlined,
                  cor: const Color(0xFF34D399),
                  valor: _inteiroAdmin(metricas['preencheu_informacoes_hoje']),
                  compacto: compacto,
                ),
                _card(
                  tipo: 'enviou_pagamento',
                  titulo: 'Enviou pagamento',
                  icone: Icons.payments_outlined,
                  cor: const Color(0xFFFB923C),
                  valor: _inteiroAdmin(metricas['enviou_pagamento_hoje']),
                  compacto: compacto,
                ),
                _card(
                  tipo: 'plano',
                  titulo: 'Assinou ou teste',
                  icone: Icons.workspace_premium_outlined,
                  cor: corAmbar,
                  valor: _inteiroAdmin(
                    metricas['assinou_ou_teste_hoje'] ??
                        metricas['iniciou_plano'],
                  ),
                  compacto: compacto,
                ),
              ];
              return Column(
                key: const ValueKey('admin-visao-funil-separado'),
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  secao(
                    chave: 'admin-visao-presenca-cadastro',
                    titulo: 'PRESENÇA E CADASTRO',
                    cards: presencaCadastro,
                  ),
                  const SizedBox(height: 14),
                  secao(
                    chave: 'admin-visao-triagem-assinatura',
                    titulo: 'TRIAGEM DA ASSINATURA',
                    cards: triagemAssinatura,
                  ),
                ],
              );
            },
          ),
        if (_erro == null && _textoAdmin(metricas['fonte']).isNotEmpty) ...[
          const SizedBox(height: 8),
          Text(
            diagnosticoPresencaAdminEstudos(metricas),
            key: const ValueKey('admin-visao-diagnostico-presenca'),
            style: const TextStyle(
              color: corMutedTexto,
              fontSize: 11.5,
              height: 1.3,
            ),
          ),
        ],
      ],
    );
  }
}

class _FolhaListaDiaAdmin extends StatefulWidget {
  const _FolhaListaDiaAdmin({
    required this.tipo,
    required this.titulo,
    this.carregarLista,
    this.carregarTotais,
    this.carregarDossie,
    this.gerenciarUsuario,
  });

  final String tipo;
  final String titulo;
  final CarregarListaAdminEstudos? carregarLista;
  final CarregarMapaAdminEstudos? carregarTotais;
  final CarregarDossieAdminEstudos? carregarDossie;
  final GerenciarUsuarioAdminEstudos? gerenciarUsuario;

  @override
  State<_FolhaListaDiaAdmin> createState() => _FolhaListaDiaAdminState();
}

class _FolhaListaDiaAdminState extends State<_FolhaListaDiaAdmin> {
  late DateTime _dia;
  List<Map<String, dynamic>> _pessoas = const [];
  Object? _erro;
  bool _carregando = true;
  Timer? _relogioLista;

  bool get _onlineAgora =>
      widget.tipo == 'online_5min' || widget.tipo == 'online_30min';

  int get _minutosOnline => widget.tipo == 'online_30min' ? 30 : 5;

  @override
  void initState() {
    super.initState();
    final agora = DateTime.now();
    _dia = DateTime(agora.year, agora.month, agora.day);
    unawaited(_carregar());
    // Lista aberta também é tempo real: recarrega calada de 10 em 10
    // segundos, sem piscar carregando nem apagar quem já está na tela.
    _relogioLista = Timer.periodic(
      intervaloVisaoGeralAdminEstudos,
      (_) => unawaited(_carregar(silencioso: true)),
    );
  }

  @override
  void dispose() {
    _relogioLista?.cancel();
    super.dispose();
  }

  Future<void> _carregar({bool silencioso = false}) async {
    if (!silencioso && mounted) {
      setState(() {
        _carregando = true;
        _erro = null;
      });
    }
    try {
      final pessoas = widget.carregarLista != null
          ? await widget.carregarLista!(widget.tipo, _dia)
          : await _rpcListaAdmin('admin_lista_dia_estudos', {
              'p_tipo': widget.tipo,
              'p_dia': _diaSqlAdmin(_dia),
            });
      if (!mounted) return;
      setState(() {
        _pessoas = pessoas;
        _carregando = false;
        _erro = null;
      });
    } catch (erro, stack) {
      registrarErroEstudos(erro, stack, 'admin_lista_dia');
      if (!mounted) return;
      // Recarga calada que falha mantém a lista atual na tela.
      if (silencioso && _pessoas.isNotEmpty) return;
      setState(() {
        _erro = erro;
        _carregando = false;
      });
    }
  }

  void _abrirTotais() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: corFundo,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => _FolhaTotaisAdmin(
        tipo: widget.tipo,
        dia: _dia,
        carregarTotais: widget.carregarTotais,
        carregarDossie: widget.carregarDossie,
        gerenciarUsuario: widget.gerenciarUsuario,
      ),
    );
  }

  void _abrirPessoa(Map<String, dynamic> pessoa) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        settings: const RouteSettings(name: '/admin-cadastros/usuario'),
        builder: (_) => TelaDossieUsuarioAdminEstudos(
          pessoaInicial: pessoa,
          carregarDossie: widget.carregarDossie,
          gerenciarUsuario: widget.gerenciarUsuario,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final altura = MediaQuery.sizeOf(context).height * .88;
    final hoje = DateTime.now();
    return SafeArea(
      child: SizedBox(
        key: ValueKey('admin-visao-folha-${widget.tipo}'),
        height: altura,
        child: Column(
          children: [
            const SizedBox(height: 10),
            Container(
              width: 44,
              height: 5,
              decoration: BoxDecoration(
                color: corBorda,
                borderRadius: BorderRadius.circular(999),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 8, 8),
              child: Row(
                children: [
                  if (_onlineAgora) ...[
                    const _PontoOnlineAdmin(),
                    const SizedBox(width: 8),
                  ],
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.titulo,
                          style: const TextStyle(
                            color: corTexto,
                            fontSize: 19,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Text(
                          '${_onlineAgora ? '${_pessoas.length} pessoas com sinal nos últimos $_minutosOnline minutos, atualizando ao vivo' : '${_pessoas.length} pessoas em ${_doisDigitos(_dia.day)}/${_doisDigitos(_dia.month)}/${_dia.year}'}. Toque numa pessoa para abrir o dossiê.',
                          style: const TextStyle(
                            color: corMutedTexto,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (!_onlineAgora)
                    TextButton(
                      onPressed: _abrirTotais,
                      child: const Text('Totais'),
                    ),
                  IconButton(
                    tooltip: 'Atualizar lista',
                    onPressed: () => unawaited(_carregar()),
                    icon: const Icon(Icons.refresh, color: corMutedTexto),
                  ),
                  IconButton(
                    tooltip: 'Fechar',
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close, color: corTexto),
                  ),
                ],
              ),
            ),
            if (!_onlineAgora)
              SizedBox(
                height: 48,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: 14,
                  separatorBuilder: (_, __) => const SizedBox(width: 8),
                  itemBuilder: (context, indice) {
                    final dia = DateTime(
                      hoje.year,
                      hoje.month,
                      hoje.day,
                    ).subtract(Duration(days: indice));
                    final selecionado = dia == _dia;
                    return ChoiceChip(
                      label: Text(
                        indice == 0
                            ? 'Hoje'
                            : '${_doisDigitos(dia.day)}/${_doisDigitos(dia.month)}',
                      ),
                      selected: selecionado,
                      onSelected: (_) {
                        setState(() => _dia = dia);
                        unawaited(_carregar());
                      },
                    );
                  },
                ),
              ),
            Expanded(child: _conteudo()),
          ],
        ),
      ),
    );
  }

  Widget _conteudo() {
    if (_carregando) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_erro != null) {
      return _ErroAdmin(erro: _erro!, aoTentar: () => unawaited(_carregar()));
    }
    if (_pessoas.isEmpty) {
      return const _VazioAdmin(
        titulo: 'Ninguém aqui ainda',
        texto: 'Quando houver movimento, as pessoas aparecem nesta lista.',
      );
    }
    final agora = DateTime.now();
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      itemCount: _pessoas.length,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (context, indice) {
        final pessoa = _pessoas[indice];
        final online =
            _boolAdmin(pessoa['online_agora']) ||
            onlineAgoraAdminEstudos(pessoa['ultimo_sinal_em'], agora);
        final funcao = _textoAdmin(
          pessoa['funcao_atual'],
          rotuloRotaPresencaEstudos(_textoAdmin(pessoa['rota_atual'])),
        );
        final acessos = _inteiroAdmin(pessoa['acessos_hoje']);
        final segundos = _inteiroAdmin(pessoa['segundos_hoje']);
        return Material(
          color: corCard,
          borderRadius: BorderRadius.circular(16),
          child: InkWell(
            key: ValueKey(
              'admin-visao-pessoa-${pessoa['id'] ?? indice}',
            ),
            borderRadius: BorderRadius.circular(16),
            onTap: () => _abrirPessoa(pessoa),
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: corBorda),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Stack(
                    children: [
                      _AvatarPessoaAdmin(pessoa: pessoa),
                      if (online)
                        const Positioned(
                          right: 0,
                          bottom: 0,
                          child: _PontoOnlineAdmin(),
                        ),
                    ],
                  ),
                  const SizedBox(width: 12),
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
                              _nomePessoaAdmin(pessoa),
                              style: const TextStyle(
                                color: corTexto,
                                fontSize: 15,
                                fontWeight: FontWeight.w400,
                              ),
                            ),
                            if (_boolAdmin(pessoa['admin']))
                              const _SeloAdmin('ADMIN'),
                            if (_boolAdmin(pessoa['premium']))
                              const _SeloAdmin('PREMIUM', cor: corAmbar),
                            if (_boolAdmin(pessoa['novo_hoje']))
                              const _SeloAdmin('NOVO', cor: corVerdeVivo),
                          ],
                        ),
                        Text(
                          _textoAdmin(pessoa['email'], 'Sem e-mail'),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: corMutedTexto,
                            fontSize: 12,
                          ),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          [
                            _textoAdmin(
                              pessoa['evento_rotulo'],
                              widget.titulo,
                            ),
                            if (online) 'Online, $funcao',
                            if (!online && funcao.isNotEmpty) funcao,
                            _rotuloProviderAdmin(pessoa['provider']),
                            if (acessos > 0) '$acessos acessos hoje',
                            if (segundos > 0)
                              formatarTempoPresencaEstudos(segundos),
                          ].join(' · '),
                          style: const TextStyle(
                            color: corMutedTexto,
                            fontSize: 12,
                            height: 1.35,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        _horaAdmin(
                          pessoa['evento_em'] ??
                              pessoa['ultimo_sinal_em'] ??
                              pessoa['criado_em'],
                        ),
                        style: const TextStyle(
                          color: corTexto,
                          fontSize: 12,
                          fontWeight: FontWeight.w400,
                        ),
                      ),
                      Text(
                        _tempoDesdeAdmin(
                          pessoa['evento_em'] ??
                              pessoa['ultimo_sinal_em'] ??
                              pessoa['criado_em'],
                          agora,
                        ),
                        style: const TextStyle(
                          color: corMutedTexto,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(width: 2),
                  const Icon(
                    Icons.chevron_right,
                    color: corMutedTexto,
                    size: 18,
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _FolhaTotaisAdmin extends StatefulWidget {
  const _FolhaTotaisAdmin({
    required this.tipo,
    required this.dia,
    this.carregarTotais,
    this.carregarDossie,
    this.gerenciarUsuario,
  });

  final String tipo;
  final DateTime dia;
  final CarregarMapaAdminEstudos? carregarTotais;
  final CarregarDossieAdminEstudos? carregarDossie;
  final GerenciarUsuarioAdminEstudos? gerenciarUsuario;

  @override
  State<_FolhaTotaisAdmin> createState() => _FolhaTotaisAdminState();
}

class _FolhaTotaisAdminState extends State<_FolhaTotaisAdmin> {
  Map<String, dynamic>? _totais;
  Object? _erro;
  bool _carregando = true;

  @override
  void initState() {
    super.initState();
    unawaited(_carregar());
  }

  Future<void> _carregar() async {
    try {
      final totais = widget.carregarTotais != null
          ? await widget.carregarTotais!()
          : await _rpcMapaAdmin('admin_totais_estudos', {
              'p_tipo': widget.tipo,
              'p_dia': _diaSqlAdmin(widget.dia),
            });
      if (!mounted) return;
      setState(() {
        _totais = totais;
        _carregando = false;
      });
    } catch (erro, stack) {
      registrarErroEstudos(erro, stack, 'admin_totais');
      if (!mounted) return;
      setState(() {
        _erro = erro;
        _carregando = false;
      });
    }
  }

  void _abrirProvider(String provider) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: corFundo,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => _FolhaListaDiaAdmin(
        tipo: 'provider:$provider:${widget.tipo}',
        titulo: 'Contas ${_rotuloProviderAdmin(provider)}',
        carregarDossie: widget.carregarDossie,
        gerenciarUsuario: widget.gerenciarUsuario,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final totais = _totais ?? const <String, dynamic>{};
    final provedores = _listaAdmin(totais['provedores']);
    final maiorProvider = provedores.fold<int>(
      1,
      (maior, item) => math.max(maior, _inteiroAdmin(item['total'])),
    );
    return SafeArea(
      child: SizedBox(
        height: MediaQuery.sizeOf(context).height * .82,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 8, 8),
              child: Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Totais',
                      style: TextStyle(
                        color: corTexto,
                        fontSize: 19,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Fechar',
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close, color: corTexto),
                  ),
                ],
              ),
            ),
            Expanded(
              child: _carregando
                  ? const Center(child: CircularProgressIndicator())
                  : _erro != null
                  ? _ErroAdmin(
                      erro: _erro!,
                      aoTentar: () => unawaited(_carregar()),
                    )
                  : ListView(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                      children: [
                        _linhaTotal('Total acumulado', totais['total']),
                        _linhaTotal('Hoje', totais['hoje']),
                        _linhaTotal('Últimos 7 dias', totais['ultimos_7']),
                        _linhaTotal('Últimos 30 dias', totais['ultimos_30']),
                        _linhaTotal('Premium', totais['premium']),
                        _linhaTotal(
                          'Com celular ou WhatsApp',
                          totais['com_celular'],
                        ),
                        _linhaTotal(
                          'Triagem concluída',
                          totais['triagem_concluida'],
                        ),
                        const SizedBox(height: 18),
                        const Text(
                          'Origem da conta',
                          style: TextStyle(
                            color: corTexto,
                            fontSize: 16,
                            fontWeight: FontWeight.w400,
                          ),
                        ),
                        const SizedBox(height: 10),
                        for (final item in provedores) ...[
                          Material(
                            color: corCard,
                            borderRadius: BorderRadius.circular(14),
                            child: InkWell(
                              borderRadius: BorderRadius.circular(14),
                              onTap: () => _abrirProvider(
                                _textoAdmin(item['provider'], 'email'),
                              ),
                              child: Padding(
                                padding: const EdgeInsets.all(12),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Expanded(
                                          child: Text(
                                            _rotuloProviderAdmin(
                                              item['provider'],
                                            ),
                                            style: const TextStyle(
                                              color: corTexto,
                                              fontWeight: FontWeight.w400,
                                            ),
                                          ),
                                        ),
                                        Text(
                                          '${_inteiroAdmin(item['total'])}',
                                          style: const TextStyle(
                                            color: corTexto,
                                            fontWeight: FontWeight.w400,
                                          ),
                                        ),
                                        const Icon(
                                          Icons.chevron_right,
                                          color: corMutedTexto,
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 8),
                                    LinearProgressIndicator(
                                      value:
                                          _inteiroAdmin(item['total']) /
                                          maiorProvider,
                                      minHeight: 7,
                                      borderRadius: BorderRadius.circular(999),
                                      backgroundColor: corMuted,
                                      color: corPrincipalClara,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 10),
                        ],
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _linhaTotal(String rotulo, Object? valor) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: corCard,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: corBorda),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(rotulo, style: const TextStyle(color: corMutedTexto)),
          ),
          Text(
            '${_inteiroAdmin(valor)}',
            style: const TextStyle(
              color: corTexto,
              fontSize: 18,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    ),
  );
}

class _ErroAdmin extends StatelessWidget {
  const _ErroAdmin({required this.erro, required this.aoTentar});
  final Object erro;
  final VoidCallback aoTentar;

  @override
  Widget build(BuildContext context) => Center(
    child: SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.cloud_off_outlined,
            color: corPrincipalClara,
            size: 42,
          ),
          const SizedBox(height: 14),
          Text(
            _mensagemErroAdmin(erro),
            textAlign: TextAlign.center,
            style: const TextStyle(color: corTexto, height: 1.45),
          ),
          const SizedBox(height: 10),
          Text(
            '$erro',
            textAlign: TextAlign.center,
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: corMutedTexto, fontSize: 11),
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: aoTentar,
            icon: const Icon(Icons.refresh),
            label: const Text('Tentar de novo'),
          ),
        ],
      ),
    ),
  );
}

class _VazioAdmin extends StatelessWidget {
  const _VazioAdmin({required this.titulo, required this.texto});
  final String titulo;
  final String texto;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.people_outline, color: corMutedTexto, size: 42),
          const SizedBox(height: 14),
          Text(
            titulo,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: corTexto,
              fontSize: 17,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            texto,
            textAlign: TextAlign.center,
            style: const TextStyle(color: corMutedTexto, height: 1.45),
          ),
        ],
      ),
    ),
  );
}

/// Tela nova do item Cadastros. Mostra pesquisar no topo, filtros,
/// escolhas da triagem recolhidas e a lista de pessoas recentes,
/// sem repetir a visão geral das Funções Admin.
class TelaAdminCadastrosEstudos extends StatefulWidget {
  const TelaAdminCadastrosEstudos({
    super.key,
    this.carregarCadastros,
    this.carregarMetricas,
    this.carregarLista,
    this.carregarTotais,
    this.carregarDossie,
    this.gerenciarUsuario,
    this.tempoReal = true,
  });

  final CarregarCadastrosAdminEstudos? carregarCadastros;
  final CarregarMapaAdminEstudos? carregarMetricas;
  final CarregarListaAdminEstudos? carregarLista;
  final CarregarMapaAdminEstudos? carregarTotais;
  final CarregarDossieAdminEstudos? carregarDossie;
  final GerenciarUsuarioAdminEstudos? gerenciarUsuario;
  final bool tempoReal;

  @override
  State<TelaAdminCadastrosEstudos> createState() =>
      _TelaAdminCadastrosEstudosState();
}

class _TelaAdminCadastrosEstudosState extends State<TelaAdminCadastrosEstudos> {
  static const _pagina = 50;
  final _buscaControle = TextEditingController();
  Timer? _debounceBusca;
  List<Map<String, dynamic>> _pessoas = const [];
  Map<String, dynamic> _distribuicao = const {};
  int _total = 0;
  String _busca = '';
  String _filtro = 'todos';
  Object? _erro;
  bool _carregando = true;
  bool _carregandoMais = false;
  bool _filtrando = false;

  List<Map<String, dynamic>> get _pessoasFiltradas =>
      _pessoas.where(_correspondeFiltro).toList(growable: false);

  bool _correspondeFiltro(Map<String, dynamic> pessoa) {
    final provider = _textoAdmin(pessoa['provider']).toLowerCase();
    return switch (_filtro) {
      'online' =>
        _boolAdmin(pessoa['online_agora']) ||
            onlineAgoraAdminEstudos(pessoa['ultimo_sinal_em'], DateTime.now()),
      'premium' => _boolAdmin(pessoa['premium']),
      'google' => provider == 'google',
      'apple' => provider == 'apple',
      'email' => provider.isEmpty || provider == 'email',
      'telefone' =>
        _textoAdmin(pessoa['celular']).isNotEmpty ||
            _textoAdmin(pessoa['whatsapp']).isNotEmpty,
      'banidos' =>
        _dataAdmin(pessoa['banido_ate'])?.isAfter(DateTime.now()) ?? false,
      _ => true,
    };
  }

  Future<void> _aplicarFiltro(String filtro) async {
    if (_filtro == filtro) return;
    setState(() => _filtro = filtro);
    if (filtro == 'todos') return;
    setState(() => _filtrando = true);
    var paginas = 0;
    while (mounted &&
        _pessoasFiltradas.length < _pagina &&
        _pessoas.length < _total &&
        paginas < 10) {
      final antes = _pessoas.length;
      await _carregar(mais: true);
      paginas++;
      if (_pessoas.length == antes) break;
    }
    if (mounted) setState(() => _filtrando = false);
  }

  bool get _semAcesso {
    if (widget.carregarCadastros != null) return false;
    if (supabaseAnonKeyVacatio.isEmpty) return true;
    try {
      return !ehEmailAdminVacatio(
        Supabase.instance.client.auth.currentUser?.email,
      );
    } catch (erro, stack) {
      registrarErroEstudos(erro, stack, 'admin_cadastros');
      return true;
    }
  }

  @override
  void initState() {
    super.initState();
    if (!_semAcesso) unawaited(_carregar());
  }

  @override
  void dispose() {
    _debounceBusca?.cancel();
    _buscaControle.dispose();
    super.dispose();
  }

  Future<Map<String, dynamic>> _buscar(
    String busca,
    int limite,
    int deslocamento,
  ) {
    if (widget.carregarCadastros != null) {
      return widget.carregarCadastros!(busca, limite, deslocamento);
    }
    return _rpcMapaAdmin('admin_cadastros_estudos', {
      'p_busca': busca,
      'p_limite': limite,
      'p_deslocamento': deslocamento,
    });
  }

  Future<void> _carregar({bool mais = false}) async {
    if (mais && (_carregandoMais || _pessoas.length >= _total)) return;
    if (mounted) {
      setState(() {
        if (mais) {
          _carregandoMais = true;
        } else {
          _carregando = true;
          _erro = null;
        }
      });
    }
    try {
      final resposta = await _buscar(
        _busca,
        _pagina,
        mais ? _pessoas.length : 0,
      );
      final novas = _listaAdmin(resposta['itens']);
      if (!mounted) return;
      setState(() {
        _pessoas = mais ? [..._pessoas, ...novas] : novas;
        _total = _inteiroAdmin(resposta['total']);
        if (!mais) _distribuicao = _mapaAdmin(resposta['distribuicao']);
        _carregando = false;
        _carregandoMais = false;
        _erro = null;
      });
    } catch (erro, stack) {
      registrarErroEstudos(erro, stack, 'admin_cadastros');
      if (!mounted) return;
      setState(() {
        _carregando = false;
        _carregandoMais = false;
        if (!mais) _erro = erro;
      });
      if (mais) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(_mensagemErroAdmin(erro))));
      }
    }
  }

  void _buscaMudou(String valor) {
    if (mounted) setState(() {});
    _debounceBusca?.cancel();
    _debounceBusca = Timer(const Duration(milliseconds: 450), () {
      if (!mounted) return;
      setState(() => _busca = valor.trim());
      unawaited(_carregar());
    });
  }

  Future<void> _abrirPessoa(Map<String, dynamic> pessoa) async {
    await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        settings: const RouteSettings(name: '/admin-cadastros/usuario'),
        builder: (_) => TelaDossieUsuarioAdminEstudos(
          pessoaInicial: pessoa,
          carregarDossie: widget.carregarDossie,
          gerenciarUsuario: widget.gerenciarUsuario,
        ),
      ),
    );
    // Recarrega sempre ao voltar: banir ou desbanir muda o selo da
    // lista mesmo sem excluir a conta.
    if (mounted) unawaited(_carregar());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: corFundo,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            _cabecalhoAdmin(
              context,
              titulo: 'Cadastros',
              subtitulo: 'Todas as pessoas cadastradas',
            ),
            Expanded(
              child: _semAcesso
                  ? const _VazioAdmin(
                      titulo: 'Acesso restrito',
                      texto: 'Entre com uma conta de administrador para ver os cadastros.',
                    )
                  : RefreshIndicator(
                      onRefresh: () => _carregar(),
                      child: _lista(),
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _lista() {
    final filtradas = _pessoasFiltradas;
    final mostrarRodape = _pessoas.length < _total;
    return ListView.builder(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
      itemCount: 2 + filtradas.length + (mostrarRodape ? 1 : 0),
      itemBuilder: (context, indice) {
        if (indice == 0) {
          return Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1100),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextField(
                    key: const ValueKey('admin-cadastro-busca'),
                    controller: _buscaControle,
                    onChanged: _buscaMudou,
                    textInputAction: TextInputAction.search,
                    decoration: InputDecoration(
                      hintText: 'Procurar por nome ou e-mail',
                      prefixIcon: const Icon(Icons.search),
                      suffixIcon: _buscaControle.text.isEmpty
                          ? null
                          : IconButton(
                              tooltip: 'Limpar procura',
                              onPressed: () {
                                _buscaControle.clear();
                                setState(() => _busca = '');
                                unawaited(_carregar());
                              },
                              icon: const Icon(Icons.close),
                            ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        for (final filtro in const [
                          ('todos', 'Todos'),
                          ('online', 'Online'),
                          ('premium', 'Premium'),
                          ('google', 'Google'),
                          ('apple', 'Apple iOS'),
                          ('email', 'E-mail'),
                          ('telefone', 'Com telefone'),
                          ('banidos', 'Banidos'),
                        ]) ...[
                          ChoiceChip(
                            key: ValueKey('admin-cadastro-filtro-${filtro.$1}'),
                            label: Text(filtro.$2),
                            labelStyle: const TextStyle(
                              fontWeight: FontWeight.w400,
                            ),
                            selected: _filtro == filtro.$1,
                            onSelected: (_) =>
                                unawaited(_aplicarFiltro(filtro.$1)),
                          ),
                          const SizedBox(width: 8),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                  if (!_carregando && _erro == null)
                    Text(
                      _filtrando
                          ? 'Filtrando pessoas...'
                          : '${filtradas.length} de $_total '
                                '${_total == 1 ? 'pessoa' : 'pessoas'}',
                      style: const TextStyle(
                        color: corMutedTexto,
                        fontSize: 12,
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                  ExpansionTile(
                    tilePadding: EdgeInsets.zero,
                    childrenPadding: const EdgeInsets.only(bottom: 8),
                    title: const Text(
                      'Escolhas da triagem',
                      style: TextStyle(
                        color: corTexto,
                        fontSize: 14,
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                    children: [
                      _DistribuicaoTriagemAdmin(distribuicao: _distribuicao),
                    ],
                  ),
                  const SizedBox(height: 10),
                ],
              ),
            ),
          );
        }
        if (indice == 1) {
          if (_carregando) {
            return const Padding(
              padding: EdgeInsets.symmetric(vertical: 48),
              child: Center(child: CircularProgressIndicator()),
            );
          }
          if (_erro != null) {
            return SizedBox(
              height: 320,
              child: _ErroAdmin(
                erro: _erro!,
                aoTentar: () => unawaited(_carregar()),
              ),
            );
          }
          if (_pessoas.isEmpty) {
            return SizedBox(
              height: 280,
              child: _VazioAdmin(
                titulo: 'Nenhuma pessoa encontrada',
                texto: _filtro == 'todos'
                    ? 'Confira o nome ou o e-mail procurado e '
                          'tente de novo.'
                    : 'Nenhuma pessoa neste filtro nas páginas '
                          'carregadas. Toque em Todos para ver a '
                          'lista inteira.',
              ),
            );
          }
          return const SizedBox.shrink();
        }
        final indicePessoa = indice - 2;
        if (indicePessoa < filtradas.length) {
          return Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1100),
              child: Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _CartaoCadastroAdmin(
                  pessoa: filtradas[indicePessoa],
                  aoTocar: () =>
                      unawaited(_abrirPessoa(filtradas[indicePessoa])),
                ),
              ),
            ),
          );
        }
        return Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1100),
            child: Padding(
              padding: const EdgeInsets.only(top: 8),
              child: OutlinedButton.icon(
                onPressed: _carregandoMais
                    ? null
                    : () => unawaited(_carregar(mais: true)),
                icon: _carregandoMais
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.expand_more),
                label: Text(
                  'Mostrar mais pessoas (${_pessoas.length} de $_total)',
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

Widget _cabecalhoAdmin(
  BuildContext context, {
  required String titulo,
  required String subtitulo,
  List<Widget> acoes = const [],
}) {
  return Container(
    decoration: const BoxDecoration(
      color: corFundo,
      border: Border(bottom: BorderSide(color: corBorda)),
    ),
    padding: const EdgeInsets.symmetric(horizontal: 16),
    child: SizedBox(
      height: 68,
      child: Row(
        children: [
          BotaoVoltarEstudos(onPressed: () => voltarEstudos(context)),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  titulo,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: corTexto,
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  subtitulo,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: corMutedTexto, fontSize: 12),
                ),
              ],
            ),
          ),
          ...acoes,
        ],
      ),
    ),
  );
}

class _DistribuicaoTriagemAdmin extends StatefulWidget {
  const _DistribuicaoTriagemAdmin({required this.distribuicao});
  final Map<String, dynamic> distribuicao;

  @override
  State<_DistribuicaoTriagemAdmin> createState() =>
      _DistribuicaoTriagemAdminState();
}

class _DistribuicaoTriagemAdminState extends State<_DistribuicaoTriagemAdmin> {
  String _grupo = 'categoria';

  @override
  Widget build(BuildContext context) {
    final grupos = <String, String>{
      'categoria': 'Momento',
      'faixa_etaria': 'Idade',
      'dor': 'Dor principal',
    };
    final itens = _listaAdmin(widget.distribuicao[_grupo]);
    final maior = itens.fold<int>(
      1,
      (atual, item) => math.max(atual, _inteiroAdmin(item['total'])),
    );
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: corCard,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: corBorda),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Distribuição das respostas mais recentes de cada pessoa.',
            style: TextStyle(color: corMutedTexto, fontSize: 12),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final grupo in grupos.entries)
                ChoiceChip(
                  label: Text(grupo.value),
                  selected: _grupo == grupo.key,
                  onSelected: (_) => setState(() => _grupo = grupo.key),
                ),
            ],
          ),
          const SizedBox(height: 14),
          if (itens.isEmpty)
            const Text(
              'Sem respostas para mostrar ainda.',
              style: TextStyle(color: corMutedTexto),
            )
          else
            for (final item in itens.take(8)) ...[
              Row(
                children: [
                  Expanded(
                    child: Text(
                      _textoAdmin(item['rotulo'], 'Não informado'),
                      maxLines: 2,
                      style: const TextStyle(
                        color: corTexto,
                        fontSize: 13,
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Text(
                    '${_inteiroAdmin(item['total'])}',
                    style: const TextStyle(
                      color: corTexto,
                      fontWeight: FontWeight.w400,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              LinearProgressIndicator(
                value: _inteiroAdmin(item['total']) / maior,
                minHeight: 8,
                borderRadius: BorderRadius.circular(999),
                backgroundColor: corMuted,
                color: corPrincipalClara,
              ),
              const SizedBox(height: 12),
            ],
        ],
      ),
    );
  }
}

class _CartaoCadastroAdmin extends StatelessWidget {
  const _CartaoCadastroAdmin({required this.pessoa, required this.aoTocar});
  final Map<String, dynamic> pessoa;
  final VoidCallback aoTocar;

  @override
  Widget build(BuildContext context) {
    final agora = DateTime.now();
    final online =
        _boolAdmin(pessoa['online_agora']) ||
        onlineAgoraAdminEstudos(pessoa['ultimo_sinal_em'], agora);
    final celular = _textoAdmin(
      pessoa['celular'],
      _textoAdmin(pessoa['whatsapp']),
    );
    final areas = pessoa['areas_interesse'] is List
        ? (pessoa['areas_interesse'] as List)
              .map((item) => '$item'.trim())
              .where((item) => item.isNotEmpty)
              .toList()
        : const <String>[];
    final escolhas = <String>[
      _textoAdmin(pessoa['persona_label'], _textoAdmin(pessoa['categoria'])),
      _textoAdmin(pessoa['faixa_etaria']),
      _textoAdmin(pessoa['dor_label']),
      if (celular.isNotEmpty) 'Celular $celular',
      if (_boolAdmin(pessoa['premium']))
        _textoAdmin(pessoa['plano'], 'Premium'),
    ].where((item) => item.isNotEmpty).toList();

    final detalhes = <String>[
      _rotuloProviderAdmin(pessoa['provider']),
      if (celular.isNotEmpty) 'Celular $celular' else 'Sem telefone',
      'Cadastro ${_dataHoraAdmin(pessoa['criado_em'])}',
      if (online)
        'online em ${_textoAdmin(pessoa['funcao_atual'], rotuloRotaPresencaEstudos(_textoAdmin(pessoa['rota_atual'])))}'
      else if (_dataAdmin(pessoa['ultimo_sinal_em']) != null)
        'último sinal ${_tempoDesdeAdmin(pessoa['ultimo_sinal_em'], agora)}',
    ].join(' · ');
    final escolhasTexto = [
      ...escolhas,
      if (areas.isNotEmpty) areas.join(', '),
    ].join(' · ');

    return Material(
      key: ValueKey('admin-cadastro-card-${pessoa['id']}'),
      color: corCard,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: aoTocar,
        child: Container(
          height: 112,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: corBorda),
          ),
          child: Row(
            children: [
              Stack(
                children: [
                  _AvatarPessoaAdmin(pessoa: pessoa, raio: 24),
                  if (online)
                    const Positioned(
                      right: 0,
                      bottom: 0,
                      child: _PontoOnlineAdmin(),
                    ),
                ],
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            _nomePessoaAdmin(pessoa),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: corTexto,
                              fontSize: 15,
                              fontWeight: FontWeight.w400,
                            ),
                          ),
                        ),
                        if (_boolAdmin(pessoa['premium'])) ...[
                          const SizedBox(width: 6),
                          const _SeloAdmin('PREMIUM', cor: corAmbar),
                        ],
                        if (online) ...[
                          const SizedBox(width: 6),
                          const _SeloAdmin('ONLINE', cor: corVerdeVivo),
                        ],
                        if (_dataAdmin(pessoa['banido_ate']) != null &&
                            _dataAdmin(pessoa['banido_ate'])!
                                .isAfter(agora)) ...[
                          const SizedBox(width: 6),
                          const _SeloAdmin('BANIDO', cor: corVermelho),
                        ],
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      _textoAdmin(pessoa['email'], 'Sem e-mail'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: corMutedTexto,
                        fontSize: 12.5,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      detalhes,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: corTexto,
                        fontSize: 12,
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      escolhasTexto.isEmpty
                          ? 'Sem escolhas da triagem'
                          : escolhasTexto,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: corMutedTexto,
                        fontSize: 11.5,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 4),
              const Icon(Icons.chevron_right, color: corMutedTexto),
            ],
          ),
        ),
      ),
    );
  }
}

/// Dossiê da pessoa, igual à mecânica do Vacatio e com as fontes do
/// Estudos. Métrica de tabela ainda não aplicada aparece como fonte
/// indisponível, nunca como zero falso.
class TelaDossieUsuarioAdminEstudos extends StatefulWidget {
  const TelaDossieUsuarioAdminEstudos({
    super.key,
    required this.pessoaInicial,
    this.carregarDossie,
    this.gerenciarUsuario,
  });

  final Map<String, dynamic> pessoaInicial;
  final CarregarDossieAdminEstudos? carregarDossie;
  final GerenciarUsuarioAdminEstudos? gerenciarUsuario;

  @override
  State<TelaDossieUsuarioAdminEstudos> createState() =>
      _TelaDossieUsuarioAdminEstudosState();
}

class _TelaDossieUsuarioAdminEstudosState
    extends State<TelaDossieUsuarioAdminEstudos> {
  Map<String, dynamic> _dossie = const {};
  Object? _erro;
  bool _carregando = true;
  bool _agindo = false;

  String get _usuarioId => _textoAdmin(widget.pessoaInicial['id']);
  Map<String, dynamic> get _pessoa => {
    ...widget.pessoaInicial,
    ..._mapaAdmin(_dossie['usuario']),
  };
  Map<String, dynamic> get _metricas => _mapaAdmin(_dossie['metricas']);

  @override
  void initState() {
    super.initState();
    unawaited(_carregar());
  }

  Future<void> _carregar() async {
    if (mounted) {
      setState(() {
        _carregando = true;
        _erro = null;
      });
    }
    try {
      final dossie = widget.carregarDossie != null
          ? await widget.carregarDossie!(_usuarioId)
          : await _rpcMapaAdmin('admin_dossie_usuario_estudos', {
              'p_user_id': _usuarioId,
            });
      if (!mounted) return;
      setState(() {
        _dossie = dossie;
        _carregando = false;
      });
    } catch (erro, stack) {
      registrarErroEstudos(erro, stack, 'admin_dossie');
      if (!mounted) return;
      setState(() {
        _erro = erro;
        _carregando = false;
      });
    }
  }

  bool get _ehAdminAlvo =>
      _boolAdmin(_pessoa['admin']) ||
      ehEmailAdminVacatio(_textoAdmin(_pessoa['email']));

  bool get _ehPropriaConta {
    try {
      return Supabase.instance.client.auth.currentUser?.id == _usuarioId;
    } catch (erro, stack) {
      registrarErroEstudos(erro, stack, 'admin_dossie');
      return false;
    }
  }

  bool get _banido {
    final ate = _dataAdmin(_pessoa['banido_ate']);
    return ate != null && ate.isAfter(DateTime.now());
  }

  Future<void> _confirmarAcao(String acao) async {
    final pessoa = _pessoa;
    final nome = _nomePessoaAdmin(pessoa);
    final email = _textoAdmin(pessoa['email'], 'sem e-mail');
    final titulo = switch (acao) {
      'ban' => 'Banir esta conta?',
      'unban' => 'Desbanir esta conta?',
      _ => 'Excluir esta conta?',
    };
    final texto = switch (acao) {
      'ban' =>
        '$nome, $email, não conseguirá entrar com este e-mail até ser desbanido. As sessões atuais serão encerradas no servidor.',
      'unban' => '$nome, $email, voltará a poder entrar com este e-mail.',
      _ =>
        '$nome, $email, será excluído de forma definitiva, junto com os dados ligados à conta. Registros que a lei obriga guardar podem ficar anonimizados. Esta ação não tem volta.',
    };
    final confirmou = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(titulo),
        content: Text(texto),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: acao == 'unban' ? corVerde : corPrincipal,
            ),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(switch (acao) {
              'ban' => 'Banir conta',
              'unban' => 'Desbanir conta',
              _ => 'Excluir definitivamente',
            }),
          ),
        ],
      ),
    );
    if (confirmou != true || !mounted) return;
    setState(() => _agindo = true);
    try {
      final resposta = widget.gerenciarUsuario != null
          ? await widget.gerenciarUsuario!(_usuarioId, acao)
          : await _rpcMapaAdmin('admin_gerenciar_usuario_estudos', {
              'p_user_id': _usuarioId,
              'p_acao': acao,
            });
      if (!mounted) return;
      final mensagem = _textoAdmin(resposta['mensagem'], switch (acao) {
        'ban' => 'Conta banida.',
        'unban' => 'Conta desbanida.',
        _ => 'Conta excluída.',
      });
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(mensagem)));
      if (acao == 'delete') {
        Navigator.pop(context, true);
      } else {
        await _carregar();
      }
    } catch (erro, stack) {
      registrarErroEstudos(erro, stack, 'admin_gerenciar_usuario');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Não foi possível concluir. ${_mensagemErroAdmin(erro)}',
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => _agindo = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: corFundo,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            _cabecalhoAdmin(
              context,
              titulo: 'Usuário',
              subtitulo: 'Cadastro, presença e métricas',
              acoes: [
                IconButton(
                  tooltip: 'Atualizar dossiê',
                  onPressed: () => unawaited(_carregar()),
                  icon: const Icon(Icons.refresh, color: corMutedTexto),
                ),
              ],
            ),
            Expanded(child: _conteudo()),
          ],
        ),
      ),
    );
  }

  Widget _conteudo() {
    if (_carregando && _dossie.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_erro != null && _dossie.isEmpty) {
      return _ErroAdmin(erro: _erro!, aoTentar: () => unawaited(_carregar()));
    }
    final pessoa = _pessoa;
    final metricas = _metricas;
    final agora = DateTime.now();
    final online =
        _boolAdmin(pessoa['online_agora']) ||
        onlineAgoraAdminEstudos(pessoa['ultimo_sinal_em'], agora);
    final celular = _textoAdmin(
      pessoa['celular'],
      _textoAdmin(pessoa['whatsapp']),
    );
    final areas = pessoa['areas_interesse'] is List
        ? (pessoa['areas_interesse'] as List)
              .map((item) => '$item'.trim())
              .where((item) => item.isNotEmpty)
              .join(', ')
        : _textoAdmin(pessoa['areas_interesse']);
    final interesses = pessoa['interesses'] is List
        ? (pessoa['interesses'] as List)
              .map((item) => '$item'.trim())
              .where((item) => item.isNotEmpty)
              .join(', ')
        : _textoAdmin(pessoa['interesses']);
    final funcoes = _listaAdmin(_dossie['funcoes']);
    final eventos = _listaAdmin(_dossie['eventos']);
    final assinatura = _mapaAdmin(_dossie['assinatura']);
    final indisponiveis = _dossie['fontes_indisponiveis'] is List
        ? (_dossie['fontes_indisponiveis'] as List)
              .map((item) => '$item'.trim())
              .where((item) => item.isNotEmpty)
              .toList()
        : const <String>[];

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
      children: [
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 960),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: corCard,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: corBorda),
                  ),
                  child: Wrap(
                    spacing: 16,
                    runSpacing: 14,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Stack(
                        children: [
                          _AvatarPessoaAdmin(pessoa: pessoa, raio: 34),
                          if (online)
                            const Positioned(
                              right: 0,
                              bottom: 0,
                              child: _PontoOnlineAdmin(),
                            ),
                        ],
                      ),
                      ConstrainedBox(
                        constraints: const BoxConstraints(minWidth: 220),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Wrap(
                              spacing: 6,
                              runSpacing: 5,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                Text(
                                  _nomePessoaAdmin(pessoa),
                                  style: const TextStyle(
                                    color: corTexto,
                                    fontSize: 22,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                if (_ehAdminAlvo) const _SeloAdmin('ADMIN'),
                                if (_boolAdmin(pessoa['premium']))
                                  const _SeloAdmin('PREMIUM', cor: corAmbar),
                                if (online)
                                  const _SeloAdmin(
                                    'ONLINE AGORA',
                                    cor: corVerdeVivo,
                                  ),
                                if (_banido)
                                  const _SeloAdmin('BANIDO', cor: corVermelho),
                              ],
                            ),
                            const SizedBox(height: 5),
                            Text(
                              _textoAdmin(pessoa['email'], 'Sem e-mail'),
                              style: const TextStyle(
                                color: corMutedTexto,
                                fontSize: 14,
                              ),
                            ),
                            const SizedBox(height: 5),
                            Text(
                              online
                                  ? 'Agora em ${_textoAdmin(pessoa['funcao_atual'], rotuloRotaPresencaEstudos(_textoAdmin(pessoa['rota_atual'])))}'
                                  : 'Último sinal ${_tempoDesdeAdmin(pessoa['ultimo_sinal_em'], agora)}',
                              style: const TextStyle(
                                color: corMutedTexto,
                                fontSize: 12.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                _gradeMetricas([
                  (
                    'Tempo hoje',
                    formatarTempoPresencaEstudos(
                      _inteiroAdmin(metricas['segundos_hoje']),
                    ),
                    Icons.timer_outlined,
                  ),
                  (
                    'Entradas hoje',
                    '${_inteiroAdmin(metricas['acessos_hoje'])}',
                    Icons.login_outlined,
                  ),
                  (
                    'Tempo em 30 dias',
                    formatarTempoPresencaEstudos(
                      _inteiroAdmin(metricas['segundos_30d']),
                    ),
                    Icons.calendar_month_outlined,
                  ),
                  (
                    'Dias ativos em 30 dias',
                    '${_inteiroAdmin(metricas['dias_ativos_30d'])}',
                    Icons.event_available_outlined,
                  ),
                  (
                    'Questões respondidas',
                    '${_inteiroAdmin(metricas['questoes_respondidas'])}',
                    Icons.quiz_outlined,
                  ),
                  (
                    'Acertos em questões',
                    '${_inteiroAdmin(metricas['questoes_acertos'])}',
                    Icons.check_circle_outline,
                  ),
                  (
                    'Flashcards revisados',
                    '${_inteiroAdmin(metricas['flashcards_revisados'])}',
                    Icons.style_outlined,
                  ),
                  (
                    'Sessões de estudo',
                    '${_inteiroAdmin(metricas['sessoes_estudo'])}',
                    Icons.school_outlined,
                  ),
                  (
                    'Favoritos',
                    '${_inteiroAdmin(metricas['favoritos'])}',
                    Icons.favorite_border,
                  ),
                  (
                    'Grifos',
                    '${_inteiroAdmin(metricas['grifos'])}',
                    Icons.highlight_outlined,
                  ),
                  (
                    'Anotações',
                    '${_inteiroAdmin(metricas['anotacoes'])}',
                    Icons.note_alt_outlined,
                  ),
                  (
                    'Mapas favoritos',
                    '${_inteiroAdmin(metricas['mapas_favoritos'])}',
                    Icons.account_tree_outlined,
                  ),
                ]),
                const SizedBox(height: 16),
                _secaoAdmin('Cadastro e triagem', [
                  _linhaDossie('E-mail', pessoa['email']),
                  _linhaDossie(
                    'Celular ou WhatsApp',
                    celular.isEmpty ? 'Não informado' : celular,
                  ),
                  _linhaDossie(
                    'Origem da conta',
                    _rotuloProviderAdmin(pessoa['provider']),
                  ),
                  _linhaDossie('Cadastro', _dataHoraAdmin(pessoa['criado_em'])),
                  _linhaDossie(
                    'Último login',
                    _dataHoraAdmin(pessoa['ultimo_acesso_em']),
                  ),
                  _linhaDossie(
                    'Momento escolhido',
                    _textoAdmin(
                      pessoa['persona_label'],
                      _textoAdmin(pessoa['categoria'], 'Não informado'),
                    ),
                  ),
                  _linhaDossie(
                    'Categoria',
                    _textoAdmin(pessoa['categoria'], 'Não informado'),
                  ),
                  _linhaDossie(
                    'Gênero informado',
                    _textoAdmin(pessoa['genero'], 'Não informado'),
                  ),
                  _linhaDossie(
                    'Faixa etária',
                    _textoAdmin(pessoa['faixa_etaria'], 'Não informado'),
                  ),
                  _linhaDossie(
                    'Dor principal',
                    _textoAdmin(pessoa['dor_label'], 'Não informado'),
                  ),
                  _linhaDossie(
                    'Áreas de interesse',
                    areas.isEmpty ? 'Não informado' : areas,
                  ),
                  _linhaDossie(
                    'Interesses',
                    interesses.isEmpty ? 'Não informado' : interesses,
                  ),
                  _linhaDossie(
                    'Triagem respondida em',
                    _dataHoraAdmin(pessoa['triagem_em']),
                  ),
                ]),
                const SizedBox(height: 16),
                _secaoAdmin('Presença e plano', [
                  _linhaDossie(
                    'Função atual',
                    _textoAdmin(
                      pessoa['funcao_atual'],
                      rotuloRotaPresencaEstudos(
                        _textoAdmin(pessoa['rota_atual']),
                      ),
                    ),
                  ),
                  _linhaDossie(
                    'Primeiro acesso hoje',
                    _dataHoraAdmin(metricas['primeiro_acesso_hoje']),
                  ),
                  _linhaDossie(
                    'Último acesso hoje',
                    _dataHoraAdmin(metricas['ultimo_acesso_hoje']),
                  ),
                  _linhaDossie(
                    'Plano',
                    _boolAdmin(pessoa['premium']) ||
                            _textoAdmin(pessoa['cliente_plano']).isNotEmpty
                        ? _textoAdmin(
                            pessoa['cliente_plano'],
                            _textoAdmin(pessoa['plano'], 'Premium'),
                          )
                        : 'Gratuito',
                  ),
                  _linhaDossie(
                    'Situação do plano',
                    _textoAdmin(
                      pessoa['cliente_status'],
                      _textoAdmin(
                        assinatura['status'],
                        _textoAdmin(pessoa['plano_status'], 'Sem assinatura'),
                      ),
                    ),
                  ),
                  _linhaDossie(
                    'Início do plano',
                    _dataHoraAdmin(
                      pessoa['cliente_inicio_em'] ??
                          assinatura['inicio_em'] ??
                          pessoa['plano_inicio_em'],
                    ),
                  ),
                  _linhaDossie(
                    'Renovação',
                    _textoAdmin(pessoa['cliente_plano'])
                            .toLowerCase()
                            .contains('vital')
                        ? 'Sem renovação, vitalício'
                        : _dataHoraAdmin(
                            pessoa['cliente_renovacao_em'] ??
                                pessoa['cliente_fim_em'] ??
                                assinatura['fim_em'],
                          ),
                  ),
                  _linhaDossie(
                    'Fim do período',
                    _dataHoraAdmin(
                      pessoa['cliente_fim_em'] ?? assinatura['fim_em'],
                    ),
                  ),
                  _linhaDossie(
                    'Origem do plano',
                    _textoAdmin(
                      pessoa['cliente_origem'],
                      _textoAdmin(assinatura['origem'], 'Não informado'),
                    ),
                  ),
                  if (funcoes.isNotEmpty)
                    _linhaDossie(
                      'Função mais acessada',
                      '${_textoAdmin(funcoes.first['rotulo'], 'Função')}, '
                          '${_inteiroAdmin(funcoes.first['acessos'])} acessos',
                    ),
                ]),
                if (funcoes.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  _secaoAdmin('Funções mais usadas', [
                    for (final funcao in funcoes)
                      _linhaDossie(
                        _textoAdmin(funcao['rotulo'], 'Função'),
                        '${_inteiroAdmin(funcao['acessos'])} acessos'
                        '${_dataAdmin(funcao['ultimo_em']) == null ? '' : ', último ${_dataHoraAdmin(funcao['ultimo_em'])}'}',
                      ),
                  ]),
                ],
                if (eventos.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  _secaoAdmin('Atividade recente', [
                    for (final evento in eventos)
                      _linhaDossie(
                        _textoAdmin(evento['rotulo'], 'Atividade'),
                        [
                          _dataHoraAdmin(evento['criado_em']),
                          _textoAdmin(evento['detalhe']),
                        ].where((item) => item.isNotEmpty).join(' · '),
                      ),
                  ]),
                ],
                if (indisponiveis.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: corCard,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: corAmbar.withValues(alpha: .55),
                      ),
                    ),
                    child: Text(
                      'Fontes ainda não ativadas no servidor: '
                      '${indisponiveis.join(', ')}. '
                      'Elas não foram contadas como zero.',
                      style: const TextStyle(color: corTexto, height: 1.45),
                    ),
                  ),
                ],
                const SizedBox(height: 20),
                _acoesConta(),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _gradeMetricas(List<(String, String, IconData)> metricas) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final colunas = constraints.maxWidth >= 760
            ? 4
            : constraints.maxWidth >= 480
            ? 3
            : 2;
        final largura = (constraints.maxWidth - (colunas - 1) * 10) / colunas;
        return Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            for (final metrica in metricas)
              SizedBox(
                width: largura,
                child: Container(
                  constraints: const BoxConstraints(minHeight: 104),
                  padding: const EdgeInsets.all(13),
                  decoration: BoxDecoration(
                    color: corCard,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: corBorda),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(metrica.$3, color: corPrincipalClara, size: 21),
                      const SizedBox(height: 9),
                      Text(
                        metrica.$2,
                        maxLines: 2,
                        style: const TextStyle(
                          color: corTexto,
                          fontSize: 20,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        metrica.$1,
                        maxLines: 2,
                        style: const TextStyle(
                          color: corMutedTexto,
                          fontSize: 11.5,
                          height: 1.25,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        );
      },
    );
  }

  Widget _secaoAdmin(String titulo, List<Widget> linhas) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: corCard,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: corBorda),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            titulo,
            style: const TextStyle(
              color: corTexto,
              fontSize: 16,
              fontWeight: FontWeight.w400,
            ),
          ),
          const SizedBox(height: 8),
          ...linhas,
        ],
      ),
    );
  }

  Widget _linhaDossie(String rotulo, Object? valor) {
    final texto = _textoAdmin(valor, 'Não informado');
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: LayoutBuilder(
        builder: (context, constraints) {
          if (constraints.maxWidth < 520) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  rotulo,
                  style: const TextStyle(
                    color: corMutedTexto,
                    fontSize: 12,
                    fontWeight: FontWeight.w400,
                  ),
                ),
                const SizedBox(height: 3),
                SelectableText(
                  texto,
                  style: const TextStyle(color: corTexto, height: 1.35),
                ),
              ],
            );
          }
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: 210,
                child: Text(
                  rotulo,
                  style: const TextStyle(
                    color: corMutedTexto,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w400,
                  ),
                ),
              ),
              Expanded(
                child: SelectableText(
                  texto,
                  style: const TextStyle(color: corTexto, height: 1.35),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _acoesConta() {
    final bloqueado = _ehAdminAlvo || _ehPropriaConta;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: corCard,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: corPrincipal.withValues(alpha: .5)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Gerenciar conta',
            style: TextStyle(
              color: corTexto,
              fontSize: 16,
              fontWeight: FontWeight.w400,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            bloqueado
                ? 'Conta de administrador ou a sua própria conta não pode ser banida nem excluída por aqui.'
                : 'Banir impede entrar com este e-mail e pode ser desfeito. Excluir é definitivo.',
            style: const TextStyle(color: corMutedTexto, height: 1.4),
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              OutlinedButton.icon(
                key: const ValueKey('admin-usuario-banir'),
                onPressed: bloqueado || _agindo
                    ? null
                    : () =>
                          unawaited(_confirmarAcao(_banido ? 'unban' : 'ban')),
                icon: Icon(_banido ? Icons.lock_open_outlined : Icons.block),
                label: Text(_banido ? 'Desbanir conta' : 'Banir conta'),
              ),
              FilledButton.icon(
                key: const ValueKey('admin-usuario-excluir'),
                style: FilledButton.styleFrom(backgroundColor: corPrincipal),
                onPressed: bloqueado || _agindo
                    ? null
                    : () => unawaited(_confirmarAcao('delete')),
                icon: _agindo
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.delete_outline),
                label: const Text('Excluir conta'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
