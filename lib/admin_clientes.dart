import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'admin_cadastros.dart';
import 'auth_config.dart';
import 'conta_comum.dart' show ehEmailAdminVacatio;
import 'design_vacatio.dart' show voltarEstudos;
import 'registro_erros.dart';
import 'tema_estudos.dart';

/// Clientes do Admin: somente quem já assinou um plano.
///
/// A lista nunca lê tabela de assinatura direto no cliente. A RPC
/// `admin_clientes_estudos` confere admin no servidor, junta as
/// fontes de plano que existirem na VPS e devolve uma linha por
/// pessoa, com nome, e-mail, telefone, plano, situação, origem,
/// início e renovação. Tocar abre o mesmo dossiê estatístico do
/// Cadastro, com entradas por dia, tempo, questões, flashcards e
/// funções mais usadas. Cadastro continua sendo todas as pessoas.
typedef CarregarClientesAdminEstudos = Future<Map<String, dynamic>> Function(
  String busca,
  int limite,
  int deslocamento,
);

Map<String, dynamic> _mapaCliente(Object? valor) {
  if (valor is Map<String, dynamic>) return valor;
  if (valor is Map) {
    return valor.map((chave, item) => MapEntry('$chave', item));
  }
  return <String, dynamic>{};
}

List<Map<String, dynamic>> _listaCliente(Object? valor) {
  if (valor is! List) return const [];
  return valor.map(_mapaCliente).toList(growable: false);
}

int _inteiroCliente(Object? valor) {
  if (valor is num) return valor.round();
  return int.tryParse('${valor ?? ''}') ?? 0;
}

bool _boolCliente(Object? valor) =>
    valor == true || valor == 1 || '$valor'.toLowerCase() == 'true';

String _textoCliente(Object? valor, [String reserva = '']) {
  final texto = '${valor ?? ''}'.trim();
  return texto.isEmpty || texto == 'null' ? reserva : texto;
}

DateTime? _dataCliente(Object? valor) {
  if (valor is DateTime) return valor.toLocal();
  return DateTime.tryParse('${valor ?? ''}')?.toLocal();
}

String _doisDigitosCliente(int valor) => valor.toString().padLeft(2, '0');

String _dataCurtaCliente(Object? valor) {
  final data = _dataCliente(valor);
  if (data == null) return 'Sem registro';
  return '${_doisDigitosCliente(data.day)}/'
      '${_doisDigitosCliente(data.month)}/${data.year}';
}

String _nomeCliente(Map<String, dynamic> pessoa) {
  final nome = _textoCliente(pessoa['nome']);
  if (nome.isNotEmpty) return nome;
  final email = _textoCliente(pessoa['email']);
  return email.contains('@') ? email.split('@').first : 'Sem nome';
}

String _iniciaisCliente(String nome) {
  final partes = nome.trim().split(RegExp(r'\s+'));
  if (partes.isEmpty || partes.first.isEmpty) return '?';
  if (partes.length == 1) return partes.first[0].toUpperCase();
  return '${partes.first[0]}${partes.last[0]}'.toUpperCase();
}

String rotuloPlanoClienteAdmin(Object? plano) {
  final texto = _textoCliente(plano, 'Premium');
  final baixo = texto.toLowerCase();
  if (baixo.contains('vital')) return 'Vitalício';
  if (baixo.contains('anual') ||
      baixo.contains('annual') ||
      baixo.contains('year')) {
    return 'Anual';
  }
  if (baixo.contains('mensal') ||
      baixo.contains('monthly') ||
      baixo.contains('month')) {
    return 'Mensal';
  }
  if (baixo.contains('trial') || baixo.contains('teste')) return 'Teste';
  return texto.replaceAll('_', ' ');
}

String rotuloStatusClienteAdmin(Object? status) {
  final texto = _textoCliente(status).toLowerCase();
  return switch (texto) {
    'active' || 'ativo' || 'ativa' || 'paid' || 'pago' => 'Ativo',
    'trialing' || 'trial' => 'Em teste',
    'cancel_at_period_end' => 'Cancelado, acesso até o fim',
    'canceled' || 'cancelled' || 'cancelada' || 'cancelado' => 'Cancelado',
    'expired' || 'expirada' || 'expirado' => 'Expirado',
    'overdue' || 'vencida' || 'vencido' => 'Vencido',
    'refunded' || 'estornada' || 'estornado' => 'Estornado',
    'chargeback' => 'Chargeback',
    'in_grace' || 'subscription_state_in_grace_period' =>
      'Período de tolerância',
    'subscription_state_active' => 'Ativo',
    '' => 'Situação não informada',
    _ => _textoCliente(status).replaceAll('_', ' '),
  };
}

String rotuloOrigemClienteAdmin(Object? origem) {
  final texto = _textoCliente(origem).toLowerCase();
  return switch (texto) {
    'asaas' => 'Asaas',
    'play' || 'google play' || 'play_subscriptions' => 'Google Play',
    'apple' || 'app store' || 'apple_subscriptions' => 'App Store',
    'presente' => 'Presente',
    'vitalicio_pagamento' => 'Vitalício pago',
    'perfil' => 'Premium no perfil',
    'importado' => 'Importado',
    '' => 'Origem não informada',
    _ => _textoCliente(origem).replaceAll('_', ' '),
  };
}

String rotuloRenovacaoClienteAdmin(
  Map<String, dynamic> pessoa, {
  DateTime? agora,
}) {
  final plano = _textoCliente(
    pessoa['cliente_plano'],
    _textoCliente(pessoa['plano']),
  ).toLowerCase();
  if (plano.contains('vital')) return 'Sem renovação, vitalício';
  final renovacao = _dataCliente(
    pessoa['cliente_renovacao_em'] ?? pessoa['cliente_fim_em'],
  );
  if (renovacao == null) return 'Renovação sem registro';
  final data = _dataCurtaCliente(renovacao);
  final cancelado = _boolCliente(pessoa['cliente_cancel_at_period_end']) ||
      _textoCliente(pessoa['cliente_status']).toLowerCase() ==
          'cancel_at_period_end';
  if (cancelado) return 'Não renova, acesso até $data';
  if (renovacao.isBefore(agora ?? DateTime.now())) {
    return 'Período terminou em $data';
  }
  return 'Renova em $data';
}

String _fotoCliente(Map<String, dynamic> pessoa) {
  for (final campo in const [
    'avatar_url',
    'foto_url',
    'photo_url',
    'picture',
    'avatar',
  ]) {
    final foto = _textoCliente(pessoa[campo]);
    if (foto.startsWith('http')) return foto;
  }
  return '';
}

String _provedorCliente(Map<String, dynamic> pessoa) {
  return switch (_textoCliente(pessoa['provider']).toLowerCase()) {
    'google' => 'Google',
    'apple' => 'Apple iOS',
    'phone' => 'Celular',
    _ => 'E-mail',
  };
}

String _mensagemErroCliente(Object erro) {
  final texto = '$erro';
  if (texto.contains('PGRST202') ||
      texto.contains('404') ||
      texto.contains('Could not find the function')) {
    return 'A função Clientes ainda não foi ativada no servidor. '
        'A migration 027 precisa rodar no banco do Estudos.';
  }
  if (texto.contains('admin_required') ||
      texto.contains('Acesso restrito')) {
    return 'Esta conta não tem acesso de administrador no servidor.';
  }
  if (texto.contains('Failed host lookup') ||
      texto.contains('SocketException') ||
      texto.contains('TimeoutException')) {
    return 'Sem conexão com o servidor agora. Tente de novo em instantes.';
  }
  return 'Não foi possível carregar os clientes agora.';
}

class TelaAdminClientesEstudos extends StatefulWidget {
  const TelaAdminClientesEstudos({
    super.key,
    this.carregarClientes,
    this.carregarDossie,
    this.gerenciarUsuario,
  });

  final CarregarClientesAdminEstudos? carregarClientes;
  final CarregarDossieAdminEstudos? carregarDossie;
  final GerenciarUsuarioAdminEstudos? gerenciarUsuario;

  @override
  State<TelaAdminClientesEstudos> createState() =>
      _TelaAdminClientesEstudosState();
}

class _TelaAdminClientesEstudosState extends State<TelaAdminClientesEstudos> {
  static const _pagina = 50;
  final _buscaControle = TextEditingController();
  Timer? _debounceBusca;
  List<Map<String, dynamic>> _clientes = const [];
  int _total = 0;
  String _busca = '';
  String _filtro = 'todos';
  Object? _erro;
  bool _carregando = true;
  bool _carregandoMais = false;
  bool _filtrando = false;

  List<Map<String, dynamic>> get _clientesFiltrados =>
      _clientes.where(_correspondeFiltro).toList(growable: false);

  bool _correspondeFiltro(Map<String, dynamic> pessoa) {
    final plano = _textoCliente(
      pessoa['cliente_plano'],
      _textoCliente(pessoa['plano']),
    ).toLowerCase();
    final status = _textoCliente(
      pessoa['cliente_status'],
      _textoCliente(pessoa['plano_status']),
    ).toLowerCase();
    return switch (_filtro) {
      'ativos' => _boolCliente(pessoa['cliente_ativo']) ||
          status == 'active' ||
          status == 'ativo' ||
          status == 'ativa',
      'vitalicios' => plano.contains('vital'),
      'renova30' => _renovaEm30Dias(pessoa),
      'online' => _boolCliente(pessoa['online_agora']),
      'sem_telefone' => _textoCliente(pessoa['celular']).isEmpty &&
          _textoCliente(pessoa['whatsapp']).isEmpty,
      _ => true,
    };
  }

  bool _renovaEm30Dias(Map<String, dynamic> pessoa) {
    final plano = _textoCliente(pessoa['cliente_plano']).toLowerCase();
    if (plano.contains('vital')) return false;
    if (_boolCliente(pessoa['cliente_cancel_at_period_end'])) return false;
    final data = _dataCliente(
      pessoa['cliente_renovacao_em'] ?? pessoa['cliente_fim_em'],
    );
    if (data == null) return false;
    final agora = DateTime.now();
    return !data.isBefore(agora) &&
        data.difference(agora) <= const Duration(days: 30);
  }

  Future<void> _aplicarFiltro(String filtro) async {
    if (_filtro == filtro) return;
    setState(() => _filtro = filtro);
    if (filtro == 'todos') return;
    // O filtro vale para a lista inteira, não só para a página
    // aberta: busca as próximas páginas até fechar uma tela cheia
    // de resultados ou acabar o total do servidor.
    setState(() => _filtrando = true);
    var paginas = 0;
    while (mounted &&
        _clientesFiltrados.length < _pagina &&
        _clientes.length < _total &&
        paginas < 20) {
      final antes = _clientes.length;
      await _carregar(mais: true);
      paginas++;
      if (_clientes.length == antes) break;
    }
    if (mounted) setState(() => _filtrando = false);
  }

  bool get _semAcesso {
    if (widget.carregarClientes != null) return false;
    if (supabaseAnonKeyVacatio.isEmpty) return true;
    try {
      return !ehEmailAdminVacatio(
        Supabase.instance.client.auth.currentUser?.email,
      );
    } catch (erro, stack) {
      registrarErroEstudos(erro, stack, 'admin_clientes');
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
  ) async {
    if (widget.carregarClientes != null) {
      return widget.carregarClientes!(busca, limite, deslocamento);
    }
    final resposta = await Supabase.instance.client
        .rpc('admin_clientes_estudos', params: {
          'p_busca': busca,
          'p_limite': limite,
          'p_deslocamento': deslocamento,
        })
        .timeout(const Duration(seconds: 15));
    return _mapaCliente(resposta);
  }

  Future<void> _carregar({bool mais = false}) async {
    if (mais && (_carregandoMais || _clientes.length >= _total)) return;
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
        mais ? _clientes.length : 0,
      );
      final novos = _listaCliente(resposta['itens']);
      if (!mounted) return;
      setState(() {
        _clientes = mais ? [..._clientes, ...novos] : novos;
        _total = _inteiroCliente(resposta['total']);
        _carregando = false;
        _carregandoMais = false;
        _erro = null;
      });
    } catch (erro, stack) {
      registrarErroEstudos(erro, stack, 'admin_clientes');
      if (!mounted) return;
      setState(() {
        _carregando = false;
        _carregandoMais = false;
        if (!mais) _erro = erro;
      });
      if (mais) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(_mensagemErroCliente(erro))),
        );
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

  Future<void> _abrirCliente(Map<String, dynamic> pessoa) async {
    await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        settings: const RouteSettings(name: '/admin-clientes/usuario'),
        builder: (_) => TelaDossieUsuarioAdminEstudos(
          pessoaInicial: pessoa,
          carregarDossie: widget.carregarDossie,
          gerenciarUsuario: widget.gerenciarUsuario,
        ),
      ),
    );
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
            Container(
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
                    const Expanded(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Clientes',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: corTexto,
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          Text(
                            'Quem já assinou um plano',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: corMutedTexto,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: 'Atualizar clientes',
                      onPressed: () => unawaited(_carregar()),
                      icon: const Icon(Icons.refresh, color: corMutedTexto),
                    ),
                  ],
                ),
              ),
            ),
            Expanded(
              child: _semAcesso
                  ? const _VazioCliente(
                      titulo: 'Acesso restrito',
                      texto:
                          'Entre com uma conta de administrador para ver os clientes.',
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
    final filtrados = _clientesFiltrados;
    final mostrarRodape = _clientes.length < _total;
    return ListView.builder(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
      itemCount: 2 + filtrados.length + (mostrarRodape ? 1 : 0),
      itemBuilder: (context, indice) {
        if (indice == 0) {
          return Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1100),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextField(
                    key: const ValueKey('admin-clientes-busca'),
                    controller: _buscaControle,
                    onChanged: _buscaMudou,
                    textInputAction: TextInputAction.search,
                    decoration: InputDecoration(
                      hintText: 'Procurar nome, e-mail, telefone ou plano',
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
                          ('ativos', 'Ativos'),
                          ('vitalicios', 'Vitalícios'),
                          ('renova30', 'Renova em 30 dias'),
                          ('online', 'Online'),
                          ('sem_telefone', 'Sem telefone'),
                        ]) ...[
                          ChoiceChip(
                            key: ValueKey(
                              'admin-clientes-filtro-${filtro.$1}',
                            ),
                            label: Text(filtro.$2),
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
                          ? 'Filtrando clientes...'
                          : '${filtrados.length} de $_total '
                              '${_total == 1 ? 'cliente' : 'clientes'}',
                      style: const TextStyle(
                        color: corMutedTexto,
                        fontSize: 12,
                        fontWeight: FontWeight.w400,
                      ),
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
              child: _ErroCliente(
                erro: _erro!,
                aoTentar: () => unawaited(_carregar()),
              ),
            );
          }
          if (filtrados.isEmpty) {
            return SizedBox(
              height: 280,
              child: _VazioCliente(
                titulo: 'Nenhum cliente encontrado',
                texto: _filtro == 'todos'
                    ? 'Confira a procura ou a sincronização das '
                        'assinaturas na VPS.'
                    : 'Nenhum cliente neste filtro. Toque em Todos '
                        'para ver a lista inteira.',
              ),
            );
          }
          return const SizedBox.shrink();
        }
        final indiceCliente = indice - 2;
        if (indiceCliente < filtrados.length) {
          final pessoa = filtrados[indiceCliente];
          return Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1100),
              child: Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: _CartaoClienteAdmin(
                  pessoa: pessoa,
                  aoTocar: () => unawaited(_abrirCliente(pessoa)),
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
                  'Mostrar mais clientes (${_clientes.length} de $_total)',
                ),
              ),
            ),
          ),
        );
      },
    );
  }

}

class _CartaoClienteAdmin extends StatelessWidget {
  const _CartaoClienteAdmin({required this.pessoa, required this.aoTocar});

  final Map<String, dynamic> pessoa;
  final VoidCallback aoTocar;

  @override
  Widget build(BuildContext context) {
    final nome = _nomeCliente(pessoa);
    final telefone = _textoCliente(
      pessoa['celular'],
      _textoCliente(pessoa['whatsapp'], 'Telefone não informado'),
    );
    final plano = rotuloPlanoClienteAdmin(
      pessoa['cliente_plano'] ?? pessoa['plano'],
    );
    final status = rotuloStatusClienteAdmin(
      pessoa['cliente_status'] ?? pessoa['plano_status'],
    );
    final origem = rotuloOrigemClienteAdmin(pessoa['cliente_origem']);
    final inicio = _dataCurtaCliente(
      pessoa['cliente_inicio_em'] ?? pessoa['plano_inicio_em'],
    );
    final renovacao = rotuloRenovacaoClienteAdmin(pessoa);
    final acessosHoje = _inteiroCliente(pessoa['acessos_hoje']);
    final online = _boolCliente(pessoa['online_agora']);
    final foto = _fotoCliente(pessoa);
    final provedor = _provedorCliente(pessoa);

    return Material(
      key: ValueKey('admin-cliente-card-${pessoa['id']}'),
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
                  CircleAvatar(
                    key: ValueKey('admin-cliente-avatar-${pessoa['id']}'),
                    radius: 24,
                    backgroundColor: corMuted,
                    foregroundImage:
                        foto.isEmpty ? null : NetworkImage(foto),
                    onForegroundImageError:
                        foto.isEmpty ? null : (_, __) {},
                    child: Text(
                      _iniciaisCliente(nome),
                      style: const TextStyle(
                        color: corTexto,
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                  ),
                  if (online)
                    Positioned(
                      right: 0,
                      bottom: 0,
                      child: Container(
                        width: 11,
                        height: 11,
                        decoration: BoxDecoration(
                          color: corVerdeVivo,
                          shape: BoxShape.circle,
                          border: Border.all(color: corCard, width: 2),
                        ),
                      ),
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
                            nome,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: corTexto,
                              fontSize: 15,
                              fontWeight: FontWeight.w400,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        _seloCliente(plano, corAmbar),
                        if (online) ...[
                          const SizedBox(width: 6),
                          _seloCliente('Online', corVerdeVivo),
                        ],
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      _textoCliente(pessoa['email'], 'Sem e-mail'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: corMutedTexto,
                        fontSize: 12.5,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Plano $plano · $status · $renovacao',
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
                      '$telefone · $provedor · $origem · '
                      '$acessosHoje ${acessosHoje == 1 ? 'acesso' : 'acessos'} hoje · '
                      'desde $inicio',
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

  Widget _seloCliente(String texto, Color cor) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: cor.withValues(alpha: .16),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: cor.withValues(alpha: .55)),
      ),
      child: Text(
        texto.toUpperCase(),
        style: TextStyle(
          color: cor,
          fontSize: 10,
          fontWeight: FontWeight.w400,
        ),
      ),
    );
  }

}

class _ErroCliente extends StatelessWidget {
  const _ErroCliente({required this.erro, required this.aoTentar});

  final Object erro;
  final VoidCallback aoTentar;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.cloud_off_outlined,
              color: corMutedTexto,
              size: 42,
            ),
            const SizedBox(height: 14),
            Text(
              _mensagemErroCliente(erro),
              textAlign: TextAlign.center,
              style: const TextStyle(color: corTexto, height: 1.45),
            ),
            const SizedBox(height: 16),
            OutlinedButton.icon(
              onPressed: aoTentar,
              icon: const Icon(Icons.refresh),
              label: const Text('Tentar de novo'),
            ),
          ],
        ),
      ),
    );
  }
}

class _VazioCliente extends StatelessWidget {
  const _VazioCliente({required this.titulo, required this.texto});

  final String titulo;
  final String texto;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.workspace_premium_outlined,
              color: corMutedTexto,
              size: 42,
            ),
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
            const SizedBox(height: 6),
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
}
