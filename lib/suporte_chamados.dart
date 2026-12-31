// Suporte com chamado e conversa em tempo real, regra 516.
// Usuario abre chamado em Menu, Suporte. Admin responde em Funcoes
// Admin, Suporte. Banco e RLS decidem dono e admin, Realtime entrega
// mensagem nova sem recarregar e a funcao suporte-email processa a
// fila de e-mail de recebimento e resposta no servidor.

import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'auth_config.dart';
import 'design_vacatio.dart' show voltarEstudos;
import 'registro_erros.dart';
import 'tema_estudos.dart' show BotaoVoltarEstudos;
import 'motion_conta_estudos.dart';

const _fundo = Color(0xFF181819);
const _card = Color(0xFF2E3036);
const _muted = Color(0xFF34373E);
const _borda = Color(0xFF444852);
const _texto = Color(0xFFFAFAFA);
const _textoMuted = Color(0xFFB8BCC4);
const _principal = Color(0xFFE61942);
const _verde = Color(0xFF22C55E);
const _amarelo = Color(0xFFF59E0B);

String _textoValor(Object? valor) => valor?.toString().trim() ?? '';
int _inteiro(Object? valor) => valor is num ? valor.toInt() : int.tryParse(_textoValor(valor)) ?? 0;
DateTime? _data(Object? valor) => DateTime.tryParse(_textoValor(valor))?.toLocal();

String rotuloStatusSuporteEstudos(String status) => switch (status) {
      'aberto' => 'Aberto',
      'em_atendimento' => 'Em atendimento',
      'aguardando_usuario' => 'Aguardando pessoa',
      'resolvido' => 'Resolvido',
      'fechado' => 'Fechado',
      _ => 'Aberto',
    };

Color corStatusSuporteEstudos(String status) => switch (status) {
      'resolvido' => _verde,
      'fechado' => _textoMuted,
      'aguardando_usuario' => _amarelo,
      'em_atendimento' => const Color(0xFF38BDF8),
      _ => _principal,
    };

String _semAcentoSuporte(String texto) {
  const de = 'áàâãäéèêëíìîïóòôõöúùûüçñ';
  const para = 'aaaaaeeeeiiiiooooouuuucn';
  var saida = texto.toLowerCase();
  for (var i = 0; i < de.length; i++) {
    saida = saida.replaceAll(de[i], para[i]);
  }
  return saida;
}

/// Tag do assunto principal, derivada do texto real do chamado.
String tagAssuntoSuporteEstudos(String assunto, [String resumo = '']) {
  final texto = _semAcentoSuporte('$assunto $resumo');
  bool tem(List<String> termos) => termos.any(texto.contains);
  if (tem(['pagamento', 'pix', 'cartao', 'assinatura', 'premium', 'plano', 'cobranca', 'reembolso', 'estorno'])) return 'Pagamento e plano';
  if (tem(['login', 'senha', 'entrar', 'acesso', 'conta', 'google', 'cadastro'])) return 'Login e conta';
  if (tem(['erro', 'nao abre', 'nao carrega', 'travou', 'bug', 'falha', 'quebrou'])) return 'Erro no aplicativo';
  if (tem(['audio', 'video', 'aula', 'lei', 'artigo', 'questao', 'flashcard', 'conteudo', 'livro'])) return 'Conteúdo';
  if (tem(['sugestao', 'ideia', 'melhoria'])) return 'Sugestão';
  return 'Outro assunto';
}

/// Prioridade de triagem: nao lida, palavra urgente e tempo esperando.
String prioridadeSuporteEstudos(ChamadoSuporteEstudos chamado, {DateTime? agora}) {
  if (!chamado.aberto) return 'Baixa';
  final texto = _semAcentoSuporte('${chamado.assunto} ${chamado.ultimaMensagemResumo}');
  final urgente = ['urgente', 'pagamento', 'pix', 'nao consigo entrar', 'sem acesso', 'cobranca']
      .any(texto.contains);
  final referencia = chamado.ultimaMensagemEm ?? chamado.criadoEm;
  final espera = referencia == null ? Duration.zero : (agora ?? DateTime.now()).difference(referencia);
  if (urgente || chamado.naoLidasAdmin >= 3 || espera.inHours >= 48) return 'Alta';
  if (chamado.naoLidasAdmin > 0 || espera.inHours >= 12) return 'Média';
  return 'Normal';
}

String tempoRelativoSuporteEstudos(DateTime? data, {DateTime? agora}) {
  if (data == null) return 'sem data registrada';
  final diferenca = (agora ?? DateTime.now()).difference(data);
  if (diferenca.isNegative || diferenca.inMinutes < 1) return 'agora mesmo';
  if (diferenca.inMinutes < 60) return 'há ${diferenca.inMinutes} min';
  if (diferenca.inHours < 24) return 'há ${diferenca.inHours} h';
  if (diferenca.inDays < 30) return diferenca.inDays == 1 ? 'há 1 dia' : 'há ${diferenca.inDays} dias';
  final meses = diferenca.inDays ~/ 30;
  return meses == 1 ? 'há 1 mês' : 'há $meses meses';
}

String iniciaisSuporteEstudos(String nome, String email) {
  final base = nome.trim().isNotEmpty ? nome.trim() : email.trim();
  final partes = base.split(RegExp(r'[\s@._-]+')).where((p) => p.isNotEmpty).toList();
  if (partes.isEmpty) return '?';
  if (partes.length == 1) return partes.first.substring(0, 1).toUpperCase();
  return '${partes.first.substring(0, 1)}${partes.last.substring(0, 1)}'.toUpperCase();
}

class ChamadoSuporteEstudos {
  const ChamadoSuporteEstudos({
    required this.id,
    required this.numero,
    required this.userId,
    required this.email,
    required this.nome,
    required this.assunto,
    required this.status,
    required this.ultimaMensagemEm,
    required this.ultimaMensagemResumo,
    required this.naoLidasUsuario,
    required this.naoLidasAdmin,
    required this.criadoEm,
    this.fotoUrl = '',
    this.telefone = '',
    this.plano = '',
  });

  factory ChamadoSuporteEstudos.deMapa(Map<dynamic, dynamic> mapa) {
    return ChamadoSuporteEstudos(
      id: _textoValor(mapa['id']),
      numero: _inteiro(mapa['numero']),
      userId: _textoValor(mapa['user_id']),
      email: _textoValor(mapa['email']),
      nome: _textoValor(mapa['nome']),
      assunto: _textoValor(mapa['assunto']),
      status: _textoValor(mapa['status']).isEmpty ? 'aberto' : _textoValor(mapa['status']),
      ultimaMensagemEm: _data(mapa['ultima_mensagem_em']) ?? _data(mapa['created_at']),
      ultimaMensagemResumo: _textoValor(mapa['ultima_mensagem_resumo']),
      naoLidasUsuario: _inteiro(mapa['nao_lidas_usuario']),
      naoLidasAdmin: _inteiro(mapa['nao_lidas_admin']),
      criadoEm: _data(mapa['created_at']),
      fotoUrl: _textoValor(mapa['foto_url']).isNotEmpty
          ? _textoValor(mapa['foto_url'])
          : _textoValor(mapa['avatar_url']),
      telefone: _textoValor(mapa['telefone']).isNotEmpty
          ? _textoValor(mapa['telefone'])
          : _textoValor(mapa['celular']).isNotEmpty
              ? _textoValor(mapa['celular'])
              : _textoValor(mapa['whatsapp']),
      plano: _textoValor(mapa['plano']),
    );
  }

  final String id;
  final int numero;
  final String userId;
  final String email;
  final String nome;
  final String assunto;
  final String status;
  final DateTime? ultimaMensagemEm;
  final String ultimaMensagemResumo;
  final int naoLidasUsuario;
  final int naoLidasAdmin;
  final DateTime? criadoEm;
  final String fotoUrl;
  final String telefone;
  final String plano;

  ChamadoSuporteEstudos comPerfil({String fotoUrl = '', String telefone = '', String plano = ''}) {
    return ChamadoSuporteEstudos(
      id: id, numero: numero, userId: userId, email: email, nome: nome,
      assunto: assunto, status: status, ultimaMensagemEm: ultimaMensagemEm,
      ultimaMensagemResumo: ultimaMensagemResumo,
      naoLidasUsuario: naoLidasUsuario, naoLidasAdmin: naoLidasAdmin,
      criadoEm: criadoEm,
      fotoUrl: fotoUrl.isNotEmpty ? fotoUrl : this.fotoUrl,
      telefone: telefone.isNotEmpty ? telefone : this.telefone,
      plano: plano.isNotEmpty ? plano : this.plano,
    );
  }

  bool get aberto => !const {'resolvido', 'fechado'}.contains(status);
  int naoLidas({required bool admin}) => admin ? naoLidasAdmin : naoLidasUsuario;
}

class MensagemSuporteEstudos {
  const MensagemSuporteEstudos({
    required this.id,
    required this.chamadoId,
    required this.autorTipo,
    required this.mensagem,
    required this.criadaEm,
  });

  factory MensagemSuporteEstudos.deMapa(Map<dynamic, dynamic> mapa) {
    return MensagemSuporteEstudos(
      id: _textoValor(mapa['id']),
      chamadoId: _textoValor(mapa['chamado_id']),
      autorTipo: _textoValor(mapa['autor_tipo']),
      mensagem: _textoValor(mapa['mensagem']),
      criadaEm: _data(mapa['created_at']),
    );
  }

  final String id;
  final String chamadoId;
  final String autorTipo;
  final String mensagem;
  final DateTime? criadaEm;
}

abstract class SuporteChamadosGateway {
  Future<List<ChamadoSuporteEstudos>> listar({required bool admin});
  Future<List<MensagemSuporteEstudos>> mensagens(String chamadoId);
  Future<ChamadoSuporteEstudos> abrir({required String assunto, required String mensagem});
  Future<MensagemSuporteEstudos> enviar({required String chamadoId, required String mensagem});
  Future<void> marcarLido(String chamadoId);
  Future<ChamadoSuporteEstudos> alterarStatus({required String chamadoId, required String status});
  void ouvirChamados(void Function() aoMudar);
  void ouvirConversa(String chamadoId, void Function() aoMudar);
  void pararOuvir();
}

class SupabaseSuporteChamadosGateway implements SuporteChamadosGateway {
  RealtimeChannel? _canal;

  SupabaseClient get _db {
    if (supabaseAnonKeyVacatio.isEmpty) {
      throw StateError('Suporte indisponível nesta versão.');
    }
    return Supabase.instance.client;
  }

  String get _usuarioId {
    final usuario = _db.auth.currentUser;
    if (usuario == null) throw StateError('Entre na sua conta para falar com o suporte.');
    return usuario.id;
  }

  Future<void> _processarEmail(String chamadoId) async {
    try {
      await _db.functions.invoke('suporte-email', body: {'chamado_id': chamadoId});
    } catch (erro, stack) {
      // Chamado ja gravado nao volta atras por e-mail. A fila fica no
      // banco e o cron do servidor tenta de novo.
      registrarErroEstudos(erro, stack, 'suporte_email');
    }
  }

  @override
  Future<List<ChamadoSuporteEstudos>> listar({required bool admin}) async {
    _usuarioId;
    var consulta = _db.from('suporte_chamados').select(
        'id,numero,user_id,email,nome,assunto,status,ultima_mensagem_em,ultima_mensagem_resumo,nao_lidas_usuario,nao_lidas_admin,created_at');
    if (!admin) consulta = consulta.eq('user_id', _usuarioId);
    final linhas = await consulta.order('ultima_mensagem_em', ascending: false).limit(200);
    final chamados = [
      for (final linha in linhas.whereType<Map>())
        ChamadoSuporteEstudos.deMapa(linha),
    ];
    // So admin enriquece com foto, telefone e plano do perfil.
    // Pessoa comum nunca recebe dado de outra pessoa por esta tela.
    if (!admin || chamados.isEmpty) return chamados;
    final ids = chamados.map((c) => c.userId).where((id) => id.isNotEmpty).toSet().toList();
    if (ids.isEmpty) return chamados;
    for (final colunas in const [
      'id,avatar_url,plano,is_premium,celular,whatsapp',
      'id,avatar_url,plano,is_premium,whatsapp',
      'id,avatar_url,plano,is_premium',
      'id,avatar_url,plano',
      'id,avatar_url',
    ]) {
      try {
        final perfis = await _db.from('profiles').select(colunas).inFilter('id', ids).limit(ids.length);
        final porId = <String, Map>{};
        for (final perfil in perfis.whereType<Map>()) {
          porId.putIfAbsent(_textoValor(perfil['id']), () => perfil);
        }
        return [
          for (final chamado in chamados)
            chamado.comPerfil(
              fotoUrl: _textoValor(porId[chamado.userId]?['avatar_url']),
              telefone: _textoValor(porId[chamado.userId]?['celular']).isNotEmpty
                  ? _textoValor(porId[chamado.userId]?['celular'])
                  : _textoValor(porId[chamado.userId]?['whatsapp']),
              plano: _textoValor(porId[chamado.userId]?['plano']).isNotEmpty
                  ? _textoValor(porId[chamado.userId]?['plano'])
                  : porId[chamado.userId]?['is_premium'] == true
                      ? 'Premium'
                      : '',
            ),
        ];
      } catch (_) {
        // Coluna ausente ou RLS sem leitura de perfil: tenta o
        // conjunto menor e, no fim, a lista segue com iniciais.
        continue;
      }
    }
    return chamados;
  }

  @override
  Future<List<MensagemSuporteEstudos>> mensagens(String chamadoId) async {
    _usuarioId;
    final linhas = await _db
        .from('suporte_mensagens')
        .select('id,chamado_id,autor_tipo,mensagem,created_at')
        .eq('chamado_id', chamadoId)
        .order('created_at', ascending: true)
        .limit(500);
    return [
      for (final linha in linhas.whereType<Map>())
        MensagemSuporteEstudos.deMapa(linha),
    ];
  }

  @override
  Future<ChamadoSuporteEstudos> abrir({required String assunto, required String mensagem}) async {
    _usuarioId;
    final resposta = await _db.rpc('suporte_abrir_chamado_estudos', params: {
      'p_assunto': assunto,
      'p_mensagem': mensagem,
    });
    final chamado = ChamadoSuporteEstudos.deMapa(Map<dynamic, dynamic>.from(resposta as Map));
    unawaited(_processarEmail(chamado.id));
    return chamado;
  }

  @override
  Future<MensagemSuporteEstudos> enviar({required String chamadoId, required String mensagem}) async {
    _usuarioId;
    final resposta = await _db.rpc('suporte_enviar_mensagem_estudos', params: {
      'p_chamado_id': chamadoId,
      'p_mensagem': mensagem,
    });
    final mapa = Map<dynamic, dynamic>.from(resposta as Map);
    final enviada = MensagemSuporteEstudos.deMapa(
      Map<dynamic, dynamic>.from(mapa['mensagem'] as Map),
    );
    unawaited(_processarEmail(chamadoId));
    return enviada;
  }

  @override
  Future<void> marcarLido(String chamadoId) async {
    _usuarioId;
    await _db.rpc('suporte_marcar_lido_estudos', params: {'p_chamado_id': chamadoId});
  }

  @override
  Future<ChamadoSuporteEstudos> alterarStatus({required String chamadoId, required String status}) async {
    _usuarioId;
    final resposta = await _db.rpc('suporte_alterar_status_estudos', params: {
      'p_chamado_id': chamadoId,
      'p_status': status,
    });
    return ChamadoSuporteEstudos.deMapa(Map<dynamic, dynamic>.from(resposta as Map));
  }

  @override
  void ouvirChamados(void Function() aoMudar) {
    pararOuvir();
    if (supabaseAnonKeyVacatio.isEmpty) return;
    try {
      _canal = _db
          .channel('suporte-chamados-${DateTime.now().microsecondsSinceEpoch}')
          .onPostgresChanges(
            event: PostgresChangeEvent.all,
            schema: 'public',
            table: 'suporte_chamados',
            callback: (_) => aoMudar(),
          )
          .onPostgresChanges(
            event: PostgresChangeEvent.insert,
            schema: 'public',
            table: 'suporte_mensagens',
            callback: (_) => aoMudar(),
          )
          .subscribe();
    } catch (erro, stack) {
      registrarErroEstudos(erro, stack, 'suporte_realtime');
    }
  }

  @override
  void ouvirConversa(String chamadoId, void Function() aoMudar) {
    pararOuvir();
    if (supabaseAnonKeyVacatio.isEmpty) return;
    try {
      _canal = _db
          .channel('suporte-conversa-$chamadoId-${DateTime.now().microsecondsSinceEpoch}')
          .onPostgresChanges(
            event: PostgresChangeEvent.all,
            schema: 'public',
            table: 'suporte_mensagens',
            filter: PostgresChangeFilter(
              type: PostgresChangeFilterType.eq,
              column: 'chamado_id',
              value: chamadoId,
            ),
            callback: (_) => aoMudar(),
          )
          .onPostgresChanges(
            event: PostgresChangeEvent.update,
            schema: 'public',
            table: 'suporte_chamados',
            filter: PostgresChangeFilter(
              type: PostgresChangeFilterType.eq,
              column: 'id',
              value: chamadoId,
            ),
            callback: (_) => aoMudar(),
          )
          .subscribe();
    } catch (erro, stack) {
      registrarErroEstudos(erro, stack, 'suporte_realtime');
    }
  }

  @override
  void pararOuvir() {
    final canal = _canal;
    _canal = null;
    if (canal == null || supabaseAnonKeyVacatio.isEmpty) return;
    try {
      unawaited(Supabase.instance.client.removeChannel(canal));
    } catch (erro, stack) {
      registrarErroEstudos(erro, stack, 'suporte_realtime');
    }
  }
}

String _dataCurta(DateTime? data) {
  if (data == null) return '';
  final hoje = DateTime.now();
  final hora = '${data.hour.toString().padLeft(2, '0')}:${data.minute.toString().padLeft(2, '0')}';
  if (data.year == hoje.year && data.month == hoje.month && data.day == hoje.day) {
    return 'Hoje, $hora';
  }
  return '${data.day.toString().padLeft(2, '0')}/${data.month.toString().padLeft(2, '0')}/${data.year}, $hora';
}

class _CabecalhoSuporte extends StatelessWidget {
  const _CabecalhoSuporte({required this.titulo, this.subtitulo, this.onVoltar, this.acao});

  final String titulo;
  final String? subtitulo;
  final VoidCallback? onVoltar;
  final Widget? acao;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.fromLTRB(16, MediaQuery.paddingOf(context).top + 8, 16, 12),
      decoration: const BoxDecoration(
        color: _fundo,
        border: Border(bottom: BorderSide(color: _borda)),
      ),
      child: Row(
        children: [
          BotaoVoltarEstudos(onPressed: () => voltarEstudos(context, onVoltar: onVoltar)),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(titulo,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        fontFamily: 'Barlow', fontSize: 20, fontWeight: FontWeight.w700, color: _texto)),
                if (subtitulo != null)
                  Text(subtitulo!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontFamily: 'Barlow', fontSize: 13, color: _textoMuted)),
              ],
            ),
          ),
          if (acao != null) acao!,
        ],
      ),
    );
  }
}

class _SeloStatus extends StatelessWidget {
  const _SeloStatus(this.status);
  final String status;

  @override
  Widget build(BuildContext context) {
    final cor = corStatusSuporteEstudos(status);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: cor.withValues(alpha: .16),
        border: Border.all(color: cor.withValues(alpha: .55)),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        PontoPresencaMotionEstudos(
          presenca: switch (status) {
            'em_atendimento' || 'resolvido' => PresencaMotion.online,
            'aguardando_usuario' => PresencaMotion.ausente,
            'fechado' => PresencaMotion.offline,
            _ => PresencaMotion.ocupado,
          },
          tamanho: 9,
        ),
        const SizedBox(width: 6),
        Text(rotuloStatusSuporteEstudos(status),
            style: TextStyle(fontFamily: 'Barlow', fontSize: 12, fontWeight: FontWeight.w400, color: cor)),
      ]),
    );
  }
}

class _AvatarSuporte extends StatelessWidget {
  const _AvatarSuporte(this.chamado, {this.raio = 24});
  final ChamadoSuporteEstudos chamado;
  final double raio;

  @override
  Widget build(BuildContext context) {
    final foto = chamado.fotoUrl.startsWith('http') ? chamado.fotoUrl : '';
    return FotoAnelMotionEstudos(
      tamanho: raio * 2,
      espessuraAnel: 2.5,
      respiroAnel: 2,
      filho: CircleAvatar(
      radius: raio,
      backgroundColor: _muted,
      foregroundImage: foto.isEmpty ? null : NetworkImage(foto),
      onForegroundImageError: foto.isEmpty ? null : (_, __) {},
      child: Text(
        iniciaisSuporteEstudos(chamado.nome, chamado.email),
        style: TextStyle(
            fontFamily: 'Barlow',
            fontSize: raio * .72,
            fontWeight: FontWeight.w400,
            color: _texto),
      ),
      ),
    );
  }
}

class _TagSuporte extends StatelessWidget {
  const _TagSuporte(this.texto, {this.cor = _textoMuted, this.icone});
  final String texto;
  final Color cor;
  final IconData? icone;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: cor.withValues(alpha: .14),
        border: Border.all(color: cor.withValues(alpha: .5)),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icone != null) ...[
            Icon(icone, size: 13, color: cor),
            const SizedBox(width: 4),
          ],
          Text(texto,
              style: TextStyle(
                  fontFamily: 'Barlow',
                  fontSize: 11.5,
                  fontWeight: FontWeight.w400,
                  color: cor)),
        ],
      ),
    );
  }
}

Color _corPrioridadeSuporte(String prioridade) => switch (prioridade) {
      'Alta' => _principal,
      'Média' => _amarelo,
      _ => _textoMuted,
    };

class TelaSuporteChamadosEstudos extends StatefulWidget {
  const TelaSuporteChamadosEstudos({
    super.key,
    this.admin = false,
    this.gateway,
    this.onVoltar,
  });

  final bool admin;
  final SuporteChamadosGateway? gateway;
  final VoidCallback? onVoltar;

  @override
  State<TelaSuporteChamadosEstudos> createState() => _TelaSuporteChamadosEstudosState();
}

class _TelaSuporteChamadosEstudosState extends State<TelaSuporteChamadosEstudos> {
  late final SuporteChamadosGateway _gateway = widget.gateway ?? SupabaseSuporteChamadosGateway();
  List<ChamadoSuporteEstudos> _chamados = const [];
  bool _carregando = true;
  String? _erro;
  String _filtro = 'abertos';
  final _busca = TextEditingController();
  String _termo = '';
  Timer? _recarga;

  @override
  void initState() {
    super.initState();
    unawaited(_carregar());
    _gateway.ouvirChamados(_agendarRecarga);
  }

  @override
  void dispose() {
    _recarga?.cancel();
    _busca.dispose();
    _gateway.pararOuvir();
    super.dispose();
  }

  void _agendarRecarga() {
    _recarga?.cancel();
    _recarga = Timer(const Duration(milliseconds: 350), () {
      if (mounted) unawaited(_carregar(silencioso: true));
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
      final chamados = await _gateway.listar(admin: widget.admin);
      if (!mounted) return;
      setState(() {
        _chamados = chamados;
        _carregando = false;
        _erro = null;
      });
    } catch (erro, stack) {
      registrarErroEstudos(erro, stack, 'suporte_lista');
      if (!mounted) return;
      setState(() {
        _carregando = false;
        _erro = 'Não foi possível carregar os chamados. Toque para tentar de novo.';
      });
    }
  }

  int _contagemFiltro(String filtro) => switch (filtro) {
        'abertos' => _chamados.where((c) => c.aberto).length,
        'resolvido' => _chamados.where((c) => !c.aberto).length,
        'todos' => _chamados.length,
        _ => _chamados.where((c) => c.status == filtro).length,
      };

  List<ChamadoSuporteEstudos> get _visiveis {
    var lista = switch (_filtro) {
      'abertos' => _chamados.where((c) => c.aberto).toList(),
      'resolvido' => _chamados.where((c) => !c.aberto).toList(),
      'todos' => List<ChamadoSuporteEstudos>.of(_chamados),
      _ => _chamados.where((c) => c.status == _filtro).toList(),
    };
    final termo = _semAcentoSuporte(_termo.trim());
    if (termo.isNotEmpty) {
      lista = lista.where((c) {
        final texto = _semAcentoSuporte(
            '#${c.numero} ${c.nome} ${c.email} ${c.telefone} ${c.assunto} '
            '${tagAssuntoSuporteEstudos(c.assunto, c.ultimaMensagemResumo)} ${c.plano}');
        return texto.contains(termo);
      }).toList();
    }
    if (widget.admin) {
      int peso(ChamadoSuporteEstudos c) =>
          switch (prioridadeSuporteEstudos(c)) { 'Alta' => 0, 'Média' => 1, _ => 2 };
      lista.sort((a, b) {
        final porPrioridade = peso(a).compareTo(peso(b));
        if (porPrioridade != 0) return porPrioridade;
        final porNaoLidas = b.naoLidasAdmin.compareTo(a.naoLidasAdmin);
        if (porNaoLidas != 0) return porNaoLidas;
        return (b.ultimaMensagemEm ?? DateTime(2000))
            .compareTo(a.ultimaMensagemEm ?? DateTime(2000));
      });
    }
    return lista;
  }

  int get _naoLidas => _chamados.fold(0, (soma, c) => soma + c.naoLidas(admin: widget.admin));

  Future<void> _novoChamado() async {
    final chamado = await Navigator.of(context).push<ChamadoSuporteEstudos>(
      MaterialPageRoute(builder: (_) => _TelaNovoChamadoSuporte(gateway: _gateway)),
    );
    if (chamado == null || !mounted) return;
    await _carregar(silencioso: true);
    if (!mounted) return;
    await _abrirConversa(chamado);
  }

  Future<void> _abrirConversa(ChamadoSuporteEstudos chamado) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => TelaConversaSuporteEstudos(
          chamado: chamado,
          admin: widget.admin,
          gateway: _gateway,
        ),
      ),
    );
    if (mounted) await _carregar(silencioso: true);
  }

  @override
  Widget build(BuildContext context) {
    final visiveis = _visiveis;
    return Scaffold(
      backgroundColor: _fundo,
      floatingActionButton: widget.admin
          ? null
          : FloatingActionButton.extended(
              key: const Key('suporte-novo-chamado'),
              onPressed: _novoChamado,
              backgroundColor: _principal,
              foregroundColor: Colors.white,
              icon: const Icon(Icons.add_comment_outlined),
              label: const Text('Novo chamado'),
            ),
      body: Column(
        children: [
          _CabecalhoSuporte(
            titulo: widget.admin ? 'Suporte' : 'Fale com o Suporte',
            subtitulo: widget.admin
                ? '${_chamados.where((c) => c.aberto).length} abertos, $_naoLidas não lidas'
                : 'Chamados e conversa com a equipe',
            onVoltar: widget.onVoltar,
            acao: IconButton(
              tooltip: 'Atualizar',
              onPressed: () => unawaited(_carregar()),
              icon: const Icon(Icons.refresh, color: _texto),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 4),
            child: TextField(
              key: const Key('suporte-busca'),
              controller: _busca,
              onChanged: (valor) => setState(() => _termo = valor),
              style: const TextStyle(fontFamily: 'Barlow', color: _texto),
              decoration: InputDecoration(
                hintText: widget.admin
                    ? 'Buscar nome, e-mail, telefone, assunto ou número'
                    : 'Buscar nos meus chamados',
                prefixIcon: const Icon(Icons.search, color: _textoMuted),
                suffixIcon: _termo.isEmpty
                    ? null
                    : IconButton(
                        tooltip: 'Limpar busca',
                        onPressed: () => setState(() {
                          _busca.clear();
                          _termo = '';
                        }),
                        icon: const Icon(Icons.close, color: _textoMuted),
                      ),
                filled: true,
                fillColor: _card,
                hintStyle: const TextStyle(fontFamily: 'Barlow', color: _textoMuted),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: const BorderSide(color: _borda),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: const BorderSide(color: _borda),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: const BorderSide(color: _principal, width: 2),
                ),
              ),
            ),
          ),
          SizedBox(
            height: 52,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
              children: [
                for (final filtro in const [
                  ('abertos', 'Em aberto'),
                  ('aberto', 'Aberto'),
                  ('em_atendimento', 'Em atendimento'),
                  ('aguardando_usuario', 'Aguardando pessoa'),
                  ('resolvido', 'Resolvido'),
                  ('todos', 'Todos'),
                ]) ...[
                  ChoiceChip(
                    key: Key('suporte-triagem-${filtro.$1}'),
                    label: Text('${filtro.$2} (${_contagemFiltro(filtro.$1)})'),
                    selected: _filtro == filtro.$1,
                    onSelected: (_) => setState(() => _filtro = filtro.$1),
                    selectedColor: _principal,
                    backgroundColor: _card,
                    labelStyle: TextStyle(
                      fontFamily: 'Barlow',
                      color: _filtro == filtro.$1 ? Colors.white : _texto,
                      fontWeight: FontWeight.w400,
                    ),
                    side: const BorderSide(color: _borda),
                  ),
                  const SizedBox(width: 8),
                ],
              ],
            ),
          ),
          Expanded(
            child: _carregando
                ? const Center(child: CircularProgressIndicator(color: _principal))
                : _erro != null
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: ErroConexaoMotionEstudos(
                            tentando: _carregando,
                            aoTentarDeNovo: () => unawaited(_carregar()),
                            titulo: _erro!,
                            mensagem: 'Confira a conexão e tente de novo.',
                            cor: _principal,
                          ),
                        ),
                      )
                    : visiveis.isEmpty
                        ? Center(
                            child: Padding(
                              padding: const EdgeInsets.all(28),
                              child: EstadoVazioMotionEstudos(
                                titulo: widget.admin
                                    ? 'Nenhum chamado aqui.'
                                    : 'Nenhum chamado ainda.',
                                mensagem: widget.admin
                                    ? 'Quando alguém pedir ajuda, o chamado aparece aqui na hora.'
                                    : 'Toque em Novo chamado, conte o problema e acompanhe a conversa aqui.',
                                corDestaque: _principal,
                                tamanhoIlustracao: 120,
                              ),
                            ),
                          )
                        : RefreshIndicator(
                            onRefresh: _carregar,
                            child: ListView.separated(
                              padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
                              itemCount: visiveis.length,
                              separatorBuilder: (_, __) => const SizedBox(height: 10),
                              itemBuilder: (context, indice) {
                                final chamado = visiveis[indice];
                                final naoLidas = chamado.naoLidas(admin: widget.admin);
                                final prioridade = prioridadeSuporteEstudos(chamado);
                                return Material(
                                  color: _card,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(16),
                                    side: const BorderSide(color: _borda),
                                  ),
                                  child: InkWell(
                                    borderRadius: BorderRadius.circular(16),
                                    onTap: () => unawaited(_abrirConversa(chamado)),
                                    child: Padding(
                                      padding: const EdgeInsets.all(16),
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Row(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            children: [
                                              if (widget.admin) ...[
                                                _AvatarSuporte(chamado),
                                                const SizedBox(width: 12),
                                              ],
                                              Expanded(
                                                child: Column(
                                                  crossAxisAlignment: CrossAxisAlignment.start,
                                                  children: [
                                                    Text(
                                                      widget.admin && chamado.nome.isNotEmpty
                                                          ? chamado.nome
                                                          : '#${chamado.numero} ${chamado.assunto}',
                                                      maxLines: 1,
                                                      overflow: TextOverflow.ellipsis,
                                                      style: const TextStyle(
                                                          fontFamily: 'Barlow',
                                                          fontSize: 16.5,
                                                          fontWeight: FontWeight.w400,
                                                          color: _texto),
                                                    ),
                                                    if (widget.admin) ...[
                                                      const SizedBox(height: 2),
                                                      Text(chamado.email,
                                                          maxLines: 1,
                                                          overflow: TextOverflow.ellipsis,
                                                          style: const TextStyle(
                                                              fontFamily: 'Barlow', fontSize: 13, color: _textoMuted)),
                                                      if (chamado.telefone.isNotEmpty)
                                                        Text(chamado.telefone,
                                                            maxLines: 1,
                                                            overflow: TextOverflow.ellipsis,
                                                            style: const TextStyle(
                                                                fontFamily: 'Barlow', fontSize: 13, color: _textoMuted)),
                                                    ],
                                                  ],
                                                ),
                                              ),
                                              const SizedBox(width: 8),
                                              Column(
                                                crossAxisAlignment: CrossAxisAlignment.end,
                                                children: [
                                                  _SeloStatus(chamado.status),
                                                  if (naoLidas > 0) ...[
                                                    const SizedBox(height: 6),
                                                    SeloContagemMotionEstudos(
                                                      quantidade: naoLidas,
                                                      cor: _principal,
                                                      filho: const Icon(
                                                        Icons
                                                            .notifications_active_outlined,
                                                        size: 22,
                                                        color: _texto,
                                                      ),
                                                    ),
                                                    const SizedBox(height: 2),
                                                    Text('$naoLidas não lidas',
                                                        style: const TextStyle(
                                                            fontFamily: 'Barlow',
                                                            fontSize: 11,
                                                            color: _textoMuted)),
                                                  ],
                                                ],
                                              ),
                                            ],
                                          ),
                                          const SizedBox(height: 10),
                                          Text('#${chamado.numero} ${chamado.assunto}',
                                              maxLines: 2,
                                              overflow: TextOverflow.ellipsis,
                                              style: const TextStyle(
                                                  fontFamily: 'Barlow',
                                                  fontSize: 15,
                                                  fontWeight: FontWeight.w400,
                                                  color: _texto)),
                                          const SizedBox(height: 8),
                                          Wrap(
                                            spacing: 6,
                                            runSpacing: 6,
                                            children: [
                                              _TagSuporte(
                                                  tagAssuntoSuporteEstudos(
                                                      chamado.assunto, chamado.ultimaMensagemResumo),
                                                  cor: const Color(0xFF38BDF8),
                                                  icone: Icons.sell_outlined),
                                              if (widget.admin)
                                                _TagSuporte('Prioridade $prioridade',
                                                    cor: _corPrioridadeSuporte(prioridade),
                                                    icone: Icons.flag_outlined),
                                              if (widget.admin && chamado.plano.isNotEmpty)
                                                _TagSuporte(chamado.plano,
                                                    cor: _amarelo,
                                                    icone: Icons.workspace_premium_outlined),
                                            ],
                                          ),
                                          if (chamado.ultimaMensagemResumo.isNotEmpty) ...[
                                            const SizedBox(height: 8),
                                            Text(chamado.ultimaMensagemResumo,
                                                maxLines: 2,
                                                overflow: TextOverflow.ellipsis,
                                                style: const TextStyle(fontFamily: 'Barlow', color: _textoMuted)),
                                          ],
                                          const SizedBox(height: 10),
                                          Wrap(
                                            spacing: 14,
                                            runSpacing: 4,
                                            children: [
                                              Text(
                                                  'Aberto em ${_dataCurta(chamado.criadoEm)} (${tempoRelativoSuporteEstudos(chamado.criadoEm)})',
                                                  style: const TextStyle(
                                                      fontFamily: 'Barlow',
                                                      fontSize: 12.5,
                                                      fontWeight: FontWeight.w400,
                                                      color: _texto)),
                                              Text(
                                                  'Última mensagem ${tempoRelativoSuporteEstudos(chamado.ultimaMensagemEm)}',
                                                  style: const TextStyle(
                                                      fontFamily: 'Barlow', fontSize: 12.5, color: _textoMuted)),
                                            ],
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
          ),
        ],
      ),
    );
  }
}

class _TelaNovoChamadoSuporte extends StatefulWidget {
  const _TelaNovoChamadoSuporte({required this.gateway});
  final SuporteChamadosGateway gateway;

  @override
  State<_TelaNovoChamadoSuporte> createState() => _TelaNovoChamadoSuporteState();
}

class _TelaNovoChamadoSuporteState extends State<_TelaNovoChamadoSuporte> {
  final _assunto = TextEditingController();
  final _mensagem = TextEditingController();
  bool _enviando = false;

  @override
  void dispose() {
    _assunto.dispose();
    _mensagem.dispose();
    super.dispose();
  }

  InputDecoration _decoracao(String dica) => InputDecoration(
        hintText: dica,
        counterText: '',
        filled: true,
        fillColor: _card,
        hintStyle: const TextStyle(fontFamily: 'Barlow', color: _textoMuted),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: _borda),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: _borda),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: _principal, width: 2),
        ),
      );

  Future<void> _enviar() async {
    final assunto = _assunto.text.trim();
    final mensagem = _mensagem.text.trim();
    if (assunto.isEmpty || mensagem.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Preencha todos os campos')),
      );
      return;
    }
    setState(() => _enviando = true);
    try {
      final chamado = await widget.gateway.abrir(assunto: assunto, mensagem: mensagem);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Chamado #${chamado.numero} aberto. Enviamos a confirmação para seu e-mail.')),
      );
      Navigator.of(context).pop(chamado);
    } catch (erro, stack) {
      registrarErroEstudos(erro, stack, 'suporte_abrir');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Erro ao abrir chamado. Tente de novo.')),
        );
      }
    } finally {
      if (mounted) setState(() => _enviando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _fundo,
      body: Column(
        children: [
          const _CabecalhoSuporte(titulo: 'Novo chamado', subtitulo: 'A equipe responde nesta conversa'),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 672),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Text('Assunto',
                          style: TextStyle(fontFamily: 'Barlow', fontWeight: FontWeight.w400, color: _texto)),
                      const SizedBox(height: 6),
                      TextField(
                        controller: _assunto,
                        maxLength: 100,
                        style: const TextStyle(fontFamily: 'Barlow', color: _texto),
                        decoration: _decoracao('Ex: Problema ao carregar artigos'),
                      ),
                      const SizedBox(height: 16),
                      const Text('Mensagem',
                          style: TextStyle(fontFamily: 'Barlow', fontWeight: FontWeight.w400, color: _texto)),
                      const SizedBox(height: 6),
                      TextField(
                        controller: _mensagem,
                        maxLength: 4000,
                        minLines: 7,
                        maxLines: 10,
                        style: const TextStyle(fontFamily: 'Barlow', color: _texto),
                        decoration: _decoracao('Descreva seu problema ou sugestão...'),
                      ),
                      const SizedBox(height: 16),
                      LayoutBuilder(
                        builder: (context, limites) =>
                            BotaoEstadoMotionEstudos(
                          fase: _enviando
                              ? FaseBotaoMotion.carregando
                              : FaseBotaoMotion.pronto,
                          rotulo: 'Abrir chamado',
                          aoTocar: _enviando ? null : _enviar,
                          largura: limites.maxWidth,
                          altura: 52,
                          cor: _principal,
                        ),
                      ),
                      const SizedBox(height: 12),
                      const Text(
                        'Você recebe um e-mail confirmando o chamado e outro quando a equipe responder.',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontFamily: 'Barlow', fontSize: 12, color: _textoMuted),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class TelaConversaSuporteEstudos extends StatefulWidget {
  const TelaConversaSuporteEstudos({
    super.key,
    required this.chamado,
    required this.admin,
    this.gateway,
  });

  final ChamadoSuporteEstudos chamado;
  final bool admin;
  final SuporteChamadosGateway? gateway;

  @override
  State<TelaConversaSuporteEstudos> createState() => _TelaConversaSuporteEstudosState();
}

class _TelaConversaSuporteEstudosState extends State<TelaConversaSuporteEstudos> {
  late final SuporteChamadosGateway _gateway = widget.gateway ?? SupabaseSuporteChamadosGateway();
  final _textoMensagem = TextEditingController();
  final _rolagem = ScrollController();
  late ChamadoSuporteEstudos _chamado = widget.chamado;
  List<MensagemSuporteEstudos> _mensagens = const [];
  bool _carregando = true;
  bool _enviando = false;
  String? _erro;
  Timer? _recarga;

  @override
  void initState() {
    super.initState();
    unawaited(_carregar());
    _gateway.ouvirConversa(_chamado.id, _agendarRecarga);
  }

  @override
  void dispose() {
    _recarga?.cancel();
    _gateway.pararOuvir();
    _textoMensagem.dispose();
    _rolagem.dispose();
    super.dispose();
  }

  void _agendarRecarga() {
    _recarga?.cancel();
    _recarga = Timer(const Duration(milliseconds: 300), () {
      if (mounted) unawaited(_carregar(silencioso: true));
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
      final mensagens = await _gateway.mensagens(_chamado.id);
      final chamados = await _gateway.listar(admin: widget.admin);
      if (!mounted) return;
      setState(() {
        _mensagens = mensagens;
        for (final chamado in chamados) {
          if (chamado.id == _chamado.id) _chamado = chamado;
        }
        _carregando = false;
        _erro = null;
      });
      unawaited(_gateway.marcarLido(_chamado.id).catchError((Object erro, StackTrace stack) {
        registrarErroEstudos(erro, stack, 'suporte_marcar_lido');
      }));
      _rolarFim();
    } catch (erro, stack) {
      registrarErroEstudos(erro, stack, 'suporte_conversa');
      if (!mounted) return;
      setState(() {
        _carregando = false;
        _erro = 'Não foi possível carregar a conversa.';
      });
    }
  }

  void _rolarFim() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_rolagem.hasClients) return;
      _rolagem.animateTo(
        _rolagem.position.maxScrollExtent,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
      );
    });
  }

  Future<void> _enviar() async {
    final mensagem = _textoMensagem.text.trim();
    if (mensagem.isEmpty || _enviando) return;
    setState(() => _enviando = true);
    try {
      await _gateway.enviar(chamadoId: _chamado.id, mensagem: mensagem);
      _textoMensagem.clear();
      await _carregar(silencioso: true);
    } catch (erro, stack) {
      registrarErroEstudos(erro, stack, 'suporte_enviar');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Erro ao enviar mensagem. Tente de novo.')),
        );
      }
    } finally {
      if (mounted) setState(() => _enviando = false);
    }
  }

  Future<void> _alterarStatus(String status) async {
    try {
      final chamado = await _gateway.alterarStatus(chamadoId: _chamado.id, status: status);
      if (!mounted) return;
      setState(() => _chamado = chamado);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Chamado #${chamado.numero}: ${rotuloStatusSuporteEstudos(status)}.')),
      );
    } catch (erro, stack) {
      registrarErroEstudos(erro, stack, 'suporte_status');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Erro ao mudar o status.')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _fundo,
      body: Column(
        children: [
          _CabecalhoSuporte(
            titulo: '#${_chamado.numero} ${_chamado.assunto}',
            subtitulo: widget.admin ? '${_chamado.nome} • ${_chamado.email}${_chamado.telefone.isEmpty ? '' : ' • ${_chamado.telefone}'}' : 'Conversa com a equipe',
            acao: widget.admin
                ? PopupMenuButton<String>(
                    tooltip: 'Status do chamado',
                    icon: const Icon(Icons.more_vert, color: _texto),
                    onSelected: (status) => unawaited(_alterarStatus(status)),
                    itemBuilder: (_) => [
                      for (final status in const [
                        'aberto',
                        'em_atendimento',
                        'aguardando_usuario',
                        'resolvido',
                        'fechado',
                      ])
                        PopupMenuItem(
                          value: status,
                          child: Row(
                            children: [
                              if (_chamado.status == status) const Icon(Icons.check, size: 18),
                              if (_chamado.status == status) const SizedBox(width: 8),
                              Text(rotuloStatusSuporteEstudos(status)),
                            ],
                          ),
                        ),
                    ],
                  )
                : null,
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    _SeloStatus(_chamado.status),
                    _TagSuporte(
                        tagAssuntoSuporteEstudos(
                            _chamado.assunto, _chamado.ultimaMensagemResumo),
                        cor: const Color(0xFF38BDF8),
                        icone: Icons.sell_outlined),
                    if (widget.admin)
                      _TagSuporte('Prioridade ${prioridadeSuporteEstudos(_chamado)}',
                          cor: _corPrioridadeSuporte(prioridadeSuporteEstudos(_chamado)),
                          icone: Icons.flag_outlined),
                    if (widget.admin && _chamado.plano.isNotEmpty)
                      _TagSuporte(_chamado.plano,
                          cor: _amarelo, icone: Icons.workspace_premium_outlined),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  'Aberto em ${_dataCurta(_chamado.criadoEm)} (${tempoRelativoSuporteEstudos(_chamado.criadoEm)}). '
                  '${_chamado.status == 'fechado' && !widget.admin ? 'Chamado fechado. Abra um novo chamado se precisar.' : 'Mensagens novas aparecem aqui na hora.'}',
                  style: const TextStyle(fontFamily: 'Barlow', fontSize: 12.5, color: _textoMuted),
                ),
                if (widget.admin) ...[
                  const SizedBox(height: 10),
                  const Text('Triagem interna',
                      style: TextStyle(
                          fontFamily: 'Barlow',
                          fontSize: 12,
                          fontWeight: FontWeight.w400,
                          color: _textoMuted)),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      for (final status in const [
                        'aberto',
                        'em_atendimento',
                        'aguardando_usuario',
                        'resolvido',
                      ])
                        ChoiceChip(
                          key: Key('suporte-triagem-interna-$status'),
                          label: Text(rotuloStatusSuporteEstudos(status)),
                          selected: _chamado.status == status,
                          onSelected: (_) => unawaited(_alterarStatus(status)),
                          selectedColor: _principal,
                          backgroundColor: _card,
                          labelStyle: TextStyle(
                            fontFamily: 'Barlow',
                            fontSize: 12.5,
                            color: _chamado.status == status ? Colors.white : _texto,
                            fontWeight: FontWeight.w400,
                          ),
                          side: const BorderSide(color: _borda),
                        ),
                    ],
                  ),
                ],
              ],
            ),
          ),
          Expanded(
            child: _carregando
                ? const Center(child: CircularProgressIndicator(color: _principal))
                : _erro != null
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: ErroConexaoMotionEstudos(
                            tentando: _carregando,
                            aoTentarDeNovo: () => unawaited(_carregar()),
                            titulo: _erro!,
                            mensagem: 'Confira a conexão e tente de novo.',
                            cor: _principal,
                          ),
                        ),
                      )
                    : ListView.builder(
                        controller: _rolagem,
                        padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
                        itemCount: _mensagens.length,
                        itemBuilder: (context, indice) {
                          final mensagem = _mensagens[indice];
                          final minha = widget.admin
                              ? mensagem.autorTipo == 'admin'
                              : mensagem.autorTipo == 'usuario';
                          final autor = mensagem.autorTipo == 'admin'
                              ? 'Equipe Estudos Jurídicos'
                              : widget.admin
                                  ? _chamado.nome
                                  : 'Você';
                          return EntradaEscalonadaMotionEstudos(
                            filhos: [
                              Align(
                                alignment: minha
                                    ? Alignment.centerRight
                                    : Alignment.centerLeft,
                                child: Container(
                              constraints: BoxConstraints(
                                maxWidth: MediaQuery.sizeOf(context).width * .82,
                              ),
                              margin: const EdgeInsets.only(bottom: 10),
                              padding: const EdgeInsets.fromLTRB(14, 10, 14, 9),
                              decoration: BoxDecoration(
                                color: minha ? _principal : _card,
                                border: Border.all(color: minha ? _principal : _borda),
                                borderRadius: BorderRadius.only(
                                  topLeft: const Radius.circular(16),
                                  topRight: const Radius.circular(16),
                                  bottomLeft: Radius.circular(minha ? 16 : 4),
                                  bottomRight: Radius.circular(minha ? 4 : 16),
                                ),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(autor,
                                      style: TextStyle(
                                          fontFamily: 'Barlow',
                                          fontSize: 12,
                                          fontWeight: FontWeight.w400,
                                          color: minha ? Colors.white70 : _textoMuted)),
                                  const SizedBox(height: 3),
                                  SelectableText(mensagem.mensagem,
                                      style: const TextStyle(fontFamily: 'Barlow', fontSize: 15, color: _texto)),
                                  const SizedBox(height: 4),
                                  Text(_dataCurta(mensagem.criadaEm),
                                      style: TextStyle(
                                          fontFamily: 'Barlow',
                                          fontSize: 11,
                                          color: minha ? Colors.white70 : _textoMuted)),
                                ],
                              ),
                                ),
                              ),
                            ],
                          );
                        },
                      ),
          ),
          SafeArea(
            top: false,
            child: Container(
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
              decoration: const BoxDecoration(
                color: _fundo,
                border: Border(top: BorderSide(color: _borda)),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: TextField(
                      key: const Key('suporte-campo-mensagem'),
                      controller: _textoMensagem,
                      enabled: widget.admin || _chamado.status != 'fechado',
                      maxLength: 4000,
                      minLines: 1,
                      maxLines: 5,
                      textInputAction: TextInputAction.newline,
                      style: const TextStyle(fontFamily: 'Barlow', color: _texto),
                      decoration: InputDecoration(
                        hintText: widget.admin ? 'Responder como equipe...' : 'Escreva sua mensagem...',
                        counterText: '',
                        filled: true,
                        fillColor: _muted,
                        hintStyle: const TextStyle(fontFamily: 'Barlow', color: _textoMuted),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(18),
                          borderSide: const BorderSide(color: _borda),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(18),
                          borderSide: const BorderSide(color: _borda),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(18),
                          borderSide: const BorderSide(color: _principal, width: 2),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  BotaoEstadoMotionEstudos(
                    key: const Key('suporte-enviar-mensagem'),
                    fase: _enviando
                        ? FaseBotaoMotion.carregando
                        : FaseBotaoMotion.pronto,
                    rotulo: 'Enviar',
                    aoTocar: _enviando ? null : _enviar,
                    largura: 104,
                    altura: 50,
                    cor: _principal,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
