import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'auth_config.dart';
import 'conta_comum.dart' show ehEmailAdminVacatio;
import 'design_vacatio.dart' show voltarEstudos;
import 'horus.dart'
    show
        alertasHorus,
        capacidadesHorus,
        chavesAlertasHorus,
        funcoesHorus,
        mensagemWhatsAppHorus,
        numeroWhatsAppHorus;
import 'registro_erros.dart';
import 'tema_estudos.dart';

/// Horus nas Funções Admin, ordem de Mason em 2026-12-20.
///
/// Mostra as configurações do Horus que o admin pode mexer, a
/// estatística de quem manda mensagem, os usuários cadastrados no
/// Horus e as funções disponíveis. Nada aqui inventa número: os
/// dados vêm da RPC `admin_horus_estudos`, que confere admin no
/// servidor e lê `horus_whatsapp_users`. Enquanto a migration 048
/// não roda na VPS, a tela mostra as funções e o padrão atual do
/// código, com aviso honesto, e salvar fica desligado.
typedef CarregarHorusAdminEstudos = Future<Map<String, dynamic>> Function(
  String busca,
);
typedef SalvarConfigHorusAdminEstudos = Future<Map<String, dynamic>> Function(
  Map<String, dynamic> config,
);

/// Configuração padrão espelhando o código atual do Horus, usada só
/// como reserva honesta antes da migration 048. O banco manda quando
/// a RPC responde.
Map<String, dynamic> configPadraoHorusAdmin() => <String, dynamic>{
      'numero_whatsapp': numeroWhatsAppHorus,
      'mensagem_inicial': mensagemWhatsAppHorus,
      'onboarding_ligado': true,
      'verificacao_ligada': true,
      'capacidades': <String, dynamic>{
        for (final c in capacidadesHorus)
          c.chave: <String, dynamic>{
            'ligada': c.chave == 'texto',
            'premium': c.premium,
          },
      },
      'alertas': <String, dynamic>{
        for (final chave in chavesAlertasHorus) chave: true,
      },
      'opt_ins': <String, dynamic>{
        'leis': true,
        'blog': true,
        'lembretes': true,
      },
    };

Map<String, dynamic> _mapa(Object? valor) {
  if (valor is Map<String, dynamic>) return valor;
  if (valor is Map) {
    return valor.map((chave, item) => MapEntry('$chave', item));
  }
  return <String, dynamic>{};
}

List<Map<String, dynamic>> _lista(Object? valor) {
  if (valor is! List) return const [];
  return valor.map(_mapa).toList(growable: false);
}

int _inteiro(Object? valor) {
  if (valor is num) return valor.round();
  return int.tryParse('${valor ?? ''}') ?? 0;
}

bool _bool(Object? valor, [bool reserva = false]) {
  if (valor == null) return reserva;
  return valor == true || valor == 1 || '$valor'.toLowerCase() == 'true';
}

String _texto(Object? valor, [String reserva = '']) {
  final texto = '${valor ?? ''}'.trim();
  return texto.isEmpty || texto == 'null' ? reserva : texto;
}

String _dataCurta(Object? valor) {
  final data = DateTime.tryParse('${valor ?? ''}')?.toLocal();
  if (data == null) return 'Sem registro';
  String dois(int v) => v.toString().padLeft(2, '0');
  return '${dois(data.day)}/${dois(data.month)}/${data.year}';
}

String _telefoneLegivel(Object? valor) {
  final d = _texto(valor).replaceAll(RegExp(r'\D'), '');
  if (d.length < 10) return _texto(valor, 'Sem telefone');
  final nacional = d.startsWith('55') && d.length > 11 ? d.substring(2) : d;
  if (nacional.length == 11) {
    return '(${nacional.substring(0, 2)}) ${nacional.substring(2, 7)}-'
        '${nacional.substring(7)}';
  }
  if (nacional.length == 10) {
    return '(${nacional.substring(0, 2)}) ${nacional.substring(2, 6)}-'
        '${nacional.substring(6)}';
  }
  return d;
}

class TelaAdminHorusEstudos extends StatefulWidget {
  const TelaAdminHorusEstudos({
    super.key,
    this.carregarHorus,
    this.salvarConfig,
  });

  final CarregarHorusAdminEstudos? carregarHorus;
  final SalvarConfigHorusAdminEstudos? salvarConfig;

  @override
  State<TelaAdminHorusEstudos> createState() => _TelaAdminHorusEstudosState();
}

class _TelaAdminHorusEstudosState extends State<TelaAdminHorusEstudos> {
  final _buscaControle = TextEditingController();
  final _numeroControle = TextEditingController();
  final _mensagemControle = TextEditingController();
  Timer? _debounceBusca;

  bool _carregando = true;
  bool _salvando = false;
  bool _doBanco = false;
  Object? _erro;
  String _busca = '';
  Map<String, dynamic> _config = configPadraoHorusAdmin();
  Map<String, dynamic> _stats = const {};
  List<Map<String, dynamic>> _usuarios = const [];
  int _totalUsuarios = 0;

  bool get _semAcesso {
    if (widget.carregarHorus != null) return false;
    if (supabaseAnonKeyVacatio.isEmpty) return true;
    try {
      return !ehEmailAdminVacatio(
        Supabase.instance.client.auth.currentUser?.email,
      );
    } catch (erro, stack) {
      registrarErroEstudos(erro, stack, 'admin_horus');
      return true;
    }
  }

  @override
  void initState() {
    super.initState();
    _aplicarConfigNosCampos();
    if (!_semAcesso) unawaited(_carregar());
  }

  @override
  void dispose() {
    _debounceBusca?.cancel();
    _buscaControle.dispose();
    _numeroControle.dispose();
    _mensagemControle.dispose();
    super.dispose();
  }

  void _aplicarConfigNosCampos() {
    _numeroControle.text = _texto(_config['numero_whatsapp']);
    _mensagemControle.text = _texto(_config['mensagem_inicial']);
  }

  Future<Map<String, dynamic>> _buscar(String busca) async {
    if (widget.carregarHorus != null) return widget.carregarHorus!(busca);
    final resposta = await Supabase.instance.client
        .rpc('admin_horus_estudos', params: {'p_busca': busca})
        .timeout(const Duration(seconds: 15));
    return _mapa(resposta);
  }

  Future<void> _carregar() async {
    setState(() {
      _carregando = true;
      _erro = null;
    });
    try {
      final resposta = await _buscar(_busca);
      if (!mounted) return;
      final configBanco = _mapa(resposta['config']);
      setState(() {
        _doBanco = true;
        if (configBanco.isNotEmpty) {
          _config = {...configPadraoHorusAdmin(), ...configBanco};
          _aplicarConfigNosCampos();
        }
        _stats = _mapa(resposta['stats']);
        _usuarios = _lista(resposta['usuarios']);
        _totalUsuarios = _inteiro(resposta['total_usuarios']);
        _carregando = false;
      });
    } catch (erro, stack) {
      registrarErroEstudos(erro, stack, 'admin_horus');
      if (!mounted) return;
      setState(() {
        _carregando = false;
        _doBanco = false;
        _erro = erro;
        _stats = const {};
        _usuarios = const [];
        _totalUsuarios = 0;
      });
    }
  }

  void _buscaMudou(String valor) {
    _debounceBusca?.cancel();
    _debounceBusca = Timer(const Duration(milliseconds: 450), () {
      if (!mounted) return;
      setState(() => _busca = valor.trim());
      unawaited(_carregar());
    });
  }

  Map<String, dynamic> _configParaSalvar() {
    final config = Map<String, dynamic>.from(_config);
    config['numero_whatsapp'] =
        _numeroControle.text.replaceAll(RegExp(r'\D'), '');
    config['mensagem_inicial'] = _mensagemControle.text.trim();
    return config;
  }

  Future<void> _salvar() async {
    if (_salvando || !_doBanco) return;
    setState(() => _salvando = true);
    try {
      final config = _configParaSalvar();
      final Map<String, dynamic> resposta;
      if (widget.salvarConfig != null) {
        resposta = await widget.salvarConfig!(config);
      } else {
        final bruto = await Supabase.instance.client.rpc(
          'admin_horus_salvar_config_estudos',
          params: {'p_config': config},
        ).timeout(const Duration(seconds: 15));
        resposta = _mapa(bruto);
      }
      if (!mounted) return;
      final salva = _mapa(resposta['config']);
      setState(() {
        if (salva.isNotEmpty) {
          _config = {...configPadraoHorusAdmin(), ...salva};
          _aplicarConfigNosCampos();
        }
        _salvando = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Configurações do Horus salvas e conferidas de volta.'),
        ),
      );
      unawaited(_carregar());
    } catch (erro, stack) {
      registrarErroEstudos(erro, stack, 'admin_horus_salvar');
      if (!mounted) return;
      setState(() => _salvando = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Não salvou: ${_mensagemErro(erro)}')),
      );
    }
  }

  String _mensagemErro(Object erro) {
    final texto = '$erro';
    if (texto.contains('admin_required')) {
      return 'esta conta não tem acesso de administrador no servidor.';
    }
    if (texto.contains('admin_horus') ||
        texto.contains('PGRST202') ||
        texto.contains('404')) {
      return 'a migration 048 do Horus ainda não foi ativada na VPS.';
    }
    return 'erro de conexão com o servidor. Tente de novo.';
  }

  void _alternar(String chave, bool valor) {
    setState(() => _config[chave] = valor);
  }

  void _alternarAninhado(String grupo, String chave, bool valor) {
    setState(() {
      final mapa = _mapa(_config[grupo]);
      mapa[chave] = valor;
      _config[grupo] = mapa;
    });
  }

  void _alternarCapacidade(String chave, String campo, bool valor) {
    setState(() {
      final capacidades = _mapa(_config['capacidades']);
      final atual = _mapa(capacidades[chave]);
      atual[campo] = valor;
      capacidades[chave] = atual;
      _config['capacidades'] = capacidades;
    });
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
                          Text('Horus',
                              style: TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.w700,
                                  color: corTexto)),
                          Text(
                            'Configurações, estatísticas, usuários e funções',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style:
                                TextStyle(fontSize: 11.5, color: corMutedTexto),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: 'Atualizar',
                      onPressed: _carregando ? null : _carregar,
                      icon: const Icon(Icons.refresh, color: corTexto),
                    ),
                  ],
                ),
              ),
            ),
            Expanded(child: _corpo()),
          ],
        ),
      ),
    );
  }

  Widget _corpo() {
    if (_semAcesso) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text(
            'Entre com uma conta de administrador para ver o Horus.',
            textAlign: TextAlign.center,
            style: TextStyle(color: corMutedTexto, fontSize: 14),
          ),
        ),
      );
    }
    return ScrollConfiguration(
      behavior: ScrollConfiguration.of(context).copyWith(scrollbars: false),
      child: ListView(
        key: const ValueKey('admin-horus-lista'),
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
        children: [
          if (!_doBanco && !_carregando) _avisoBanco(),
          _secaoEstatisticas(),
          const SizedBox(height: 22),
          _secaoConfiguracoes(),
          const SizedBox(height: 22),
          _secaoFuncoes(),
          const SizedBox(height: 22),
          _secaoUsuarios(),
        ],
      ),
    );
  }

  Widget _avisoBanco() {
    return Container(
      key: const ValueKey('admin-horus-aviso-banco'),
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: corAmbar.withValues(alpha: .12),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: corAmbar.withValues(alpha: .45)),
      ),
      child: Text(
        'O banco ainda não respondeu: ${_mensagemErro(_erro ?? '')} '
        'Abaixo vai o padrão atual do código, sem número inventado. '
        'Estatísticas e usuários aparecem quando a migration 048 '
        'for ativada na VPS.',
        style: const TextStyle(fontSize: 12.5, color: corTexto, height: 1.4),
      ),
    );
  }

  Widget _tituloSecao(String titulo, String descricao) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 0, 4, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(titulo,
              style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w400,
                  color: corTexto)),
          const SizedBox(height: 2),
          Text(descricao,
              style: const TextStyle(fontSize: 12, color: corMutedTexto)),
        ],
      ),
    );
  }

  Widget _caixa(List<Widget> filhos) {
    return Container(
      decoration: BoxDecoration(
        color: corMuted.withValues(alpha: .3),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: corBorda.withValues(alpha: .6)),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: Material(
          color: Colors.transparent,
          child: Column(children: filhos),
        ),
      ),
    );
  }

  Widget _secaoEstatisticas() {
    final itens = <(String, String, IconData)>[
      ('Usuários no Horus', '${_inteiro(_stats['total_usuarios'])}',
          Icons.people_outline),
      ('Verificados', '${_inteiro(_stats['verificados'])}',
          Icons.verified_outlined),
      ('Mensagens recebidas', '${_inteiro(_stats['mensagens_total'])}',
          Icons.chat_bubble_outline),
      ('Ativos em 7 dias', '${_inteiro(_stats['ativos_7d'])}',
          Icons.bolt_outlined),
      ('Ativos em 30 dias', '${_inteiro(_stats['ativos_30d'])}',
          Icons.calendar_month_outlined),
      ('Novos em 7 dias', '${_inteiro(_stats['novos_7d'])}',
          Icons.person_add_alt_outlined),
      ('Bloqueados', '${_inteiro(_stats['bloqueados'])}',
          Icons.block_outlined),
      ('Com alertas ligados', '${_inteiro(_stats['com_opt_in'])}',
          Icons.notifications_active_outlined),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _tituloSecao(
          'Estatísticas',
          _doBanco
              ? 'Contagem real de quem manda mensagem para o Horus'
              : 'Sem contagem até o banco responder, nenhum número inventado',
        ),
        LayoutBuilder(
          builder: (context, constraints) {
            final colunas = constraints.maxWidth >= 720 ? 4 : 2;
            final largura =
                (constraints.maxWidth - (colunas - 1) * 10) / colunas;
            return Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                for (final item in itens)
                  SizedBox(
                    width: largura,
                    child: Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: corMuted.withValues(alpha: .3),
                        borderRadius: BorderRadius.circular(16),
                        border:
                            Border.all(color: corBorda.withValues(alpha: .6)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(item.$3, size: 20, color: corPrincipalClara),
                          const SizedBox(height: 10),
                          Text(
                            _carregando ? '...' : item.$2,
                            style: const TextStyle(
                                fontSize: 22,
                                fontWeight: FontWeight.w700,
                                color: corTexto),
                          ),
                          const SizedBox(height: 2),
                          Text(item.$1,
                              style: const TextStyle(
                                  fontSize: 11.5, color: corMutedTexto)),
                        ],
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ],
    );
  }

  Widget _interruptor({
    required String chave,
    required String titulo,
    required String descricao,
    required bool valor,
    required ValueChanged<bool> aoMudar,
  }) {
    return SwitchListTile(
      key: ValueKey('admin-horus-config-$chave'),
      value: valor,
      onChanged: aoMudar,
      activeThumbColor: corPrincipal,
      title: Text(titulo,
          style: const TextStyle(
              fontSize: 14, fontWeight: FontWeight.w400, color: corTexto)),
      subtitle: Text(descricao,
          style: const TextStyle(fontSize: 11.5, color: corMutedTexto)),
    );
  }

  Widget _separador() =>
      Divider(height: 1, color: corBorda.withValues(alpha: .5));

  Widget _secaoConfiguracoes() {
    final capacidades = _mapa(_config['capacidades']);
    final alertas = _mapa(_config['alertas']);
    final optIns = _mapa(_config['opt_ins']);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _tituloSecao(
          'Configurações',
          'Tudo que dá para mexer no Horus, salvo no servidor',
        ),
        _caixa([
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 6),
            child: TextField(
              key: const ValueKey('admin-horus-numero'),
              controller: _numeroControle,
              keyboardType: TextInputType.phone,
              style: const TextStyle(color: corTexto),
              decoration: const InputDecoration(
                labelText: 'Número do WhatsApp do Horus',
                helperText: 'Só dígitos, com DDI e DDD',
                labelStyle: TextStyle(color: corMutedTexto),
                helperStyle: TextStyle(color: corMutedTexto),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 6, 16, 14),
            child: TextField(
              key: const ValueKey('admin-horus-mensagem'),
              controller: _mensagemControle,
              maxLines: 2,
              style: const TextStyle(color: corTexto),
              decoration: const InputDecoration(
                labelText: 'Mensagem inicial ao abrir o WhatsApp',
                labelStyle: TextStyle(color: corMutedTexto),
              ),
            ),
          ),
          _separador(),
          _interruptor(
            chave: 'onboarding',
            titulo: 'Onboarding do Horus',
            descricao: 'Apresentação animada antes de falar com o Horus',
            valor: _bool(_config['onboarding_ligado'], true),
            aoMudar: (v) => _alternar('onboarding_ligado', v),
          ),
          _separador(),
          _interruptor(
            chave: 'verificacao',
            titulo: 'Verificação de número',
            descricao: 'Código de 6 dígitos para vincular o WhatsApp',
            valor: _bool(_config['verificacao_ligada'], true),
            aoMudar: (v) => _alternar('verificacao_ligada', v),
          ),
          _separador(),
          const Padding(
            padding: EdgeInsets.fromLTRB(16, 14, 16, 4),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text('Capacidades',
                  style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w400,
                      color: corTexto)),
            ),
          ),
          for (final capacidade in capacidadesHorus) ...[
            _interruptor(
              chave: 'capacidade-${capacidade.chave}',
              titulo: capacidade.rotulo,
              descricao: capacidade.descricao,
              valor: _bool(
                  _mapa(capacidades[capacidade.chave])['ligada'],
                  capacidade.chave == 'texto'),
              aoMudar: (v) =>
                  _alternarCapacidade(capacidade.chave, 'ligada', v),
            ),
            _interruptor(
              chave: 'capacidade-${capacidade.chave}-premium',
              titulo: '${capacidade.rotulo} só Premium',
              descricao: 'Trava Premium desta capacidade',
              valor: _bool(
                  _mapa(capacidades[capacidade.chave])['premium'],
                  capacidade.premium),
              aoMudar: (v) =>
                  _alternarCapacidade(capacidade.chave, 'premium', v),
            ),
          ],
          _separador(),
          const Padding(
            padding: EdgeInsets.fromLTRB(16, 14, 16, 4),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text('Alertas oferecidos',
                  style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w400,
                      color: corTexto)),
            ),
          ),
          for (var i = 0; i < alertasHorus.length; i++)
            _interruptor(
              chave: 'alerta-${chavesAlertasHorus[i]}',
              titulo: alertasHorus[i].titulo,
              descricao: alertasHorus[i].descricao,
              valor: _bool(alertas[chavesAlertasHorus[i]], true),
              aoMudar: (v) =>
                  _alternarAninhado('alertas', chavesAlertasHorus[i], v),
            ),
          _separador(),
          const Padding(
            padding: EdgeInsets.fromLTRB(16, 14, 16, 4),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text('Opt-ins oferecidos',
                  style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w400,
                      color: corTexto)),
            ),
          ),
          _interruptor(
            chave: 'opt-in-leis',
            titulo: 'Leis',
            descricao: 'Aviso de leis novas pelo Horus',
            valor: _bool(optIns['leis'], true),
            aoMudar: (v) => _alternarAninhado('opt_ins', 'leis', v),
          ),
          _interruptor(
            chave: 'opt-in-blog',
            titulo: 'Blog',
            descricao: 'Aviso de novos artigos do blog pelo Horus',
            valor: _bool(optIns['blog'], true),
            aoMudar: (v) => _alternarAninhado('opt_ins', 'blog', v),
          ),
          _interruptor(
            chave: 'opt-in-lembretes',
            titulo: 'Lembretes',
            descricao: 'Lembretes de estudo pelo Horus',
            valor: _bool(optIns['lembretes'], true),
            aoMudar: (v) => _alternarAninhado('opt_ins', 'lembretes', v),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                key: const ValueKey('admin-horus-salvar'),
                onPressed: _doBanco && !_salvando ? _salvar : null,
                style: FilledButton.styleFrom(
                  backgroundColor: corPrincipal,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
                icon: Icon(_salvando ? Icons.hourglass_top : Icons.save),
                label: Text(
                  _doBanco
                      ? 'Salvar configurações'
                      : 'Salvar libera com a migration 048 na VPS',
                ),
              ),
            ),
          ),
        ]),
      ],
    );
  }

  Widget _secaoFuncoes() {
    final capacidades = _mapa(_config['capacidades']);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _tituloSecao(
          'Funções disponíveis',
          'O que a pessoa pode pedir ao Horus no WhatsApp',
        ),
        _caixa([
          for (var i = 0; i < funcoesHorus.length; i++) ...[
            ListTile(
              leading: Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: corFundo,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(funcoesHorus[i].icone,
                    size: 20, color: funcoesHorus[i].cor),
              ),
              title: Text(funcoesHorus[i].titulo,
                  style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w400,
                      color: corTexto)),
              subtitle: Text(funcoesHorus[i].descricao,
                  style:
                      const TextStyle(fontSize: 11.5, color: corMutedTexto)),
            ),
            if (i < funcoesHorus.length - 1) _separador(),
          ],
          _separador(),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final capacidade in capacidadesHorus)
                  Chip(
                    avatar: Icon(capacidade.icone,
                        size: 16, color: capacidade.cor),
                    label: Text(
                      '${capacidade.rotulo}: '
                      '${_bool(_mapa(capacidades[capacidade.chave])['ligada'], capacidade.chave == 'texto') ? 'ligada' : 'desligada'}'
                      '${_bool(_mapa(capacidades[capacidade.chave])['premium'], capacidade.premium) ? ', Premium' : ''}',
                      style: const TextStyle(fontSize: 11.5, color: corTexto),
                    ),
                    backgroundColor: corFundo,
                    side: BorderSide(color: corBorda.withValues(alpha: .7)),
                  ),
              ],
            ),
          ),
        ]),
      ],
    );
  }

  Widget _secaoUsuarios() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _tituloSecao(
          'Usuários cadastrados no Horus',
          _doBanco
              ? '$_totalUsuarios no total, mostrando ${_usuarios.length}'
              : 'A lista aparece quando o banco responder',
        ),
        TextField(
          key: const ValueKey('admin-horus-busca'),
          controller: _buscaControle,
          onChanged: _buscaMudou,
          style: const TextStyle(color: corTexto),
          decoration: InputDecoration(
            hintText: 'Buscar por nome, telefone ou e-mail',
            hintStyle: const TextStyle(color: corMutedTexto),
            prefixIcon: const Icon(Icons.search, color: corMutedTexto),
            filled: true,
            fillColor: corMuted.withValues(alpha: .3),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide(color: corBorda.withValues(alpha: .6)),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide(color: corBorda.withValues(alpha: .6)),
            ),
          ),
        ),
        const SizedBox(height: 12),
        if (_carregando)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 24),
            child: Center(child: CircularProgressIndicator(color: corPrincipal)),
          )
        else if (_usuarios.isEmpty)
          _caixa([
            Padding(
              padding: const EdgeInsets.all(20),
              child: Text(
                _doBanco
                    ? 'Nenhum usuário do Horus encontrado.'
                    : 'Nenhum usuário para mostrar ainda. A lista real '
                        'vem de horus_whatsapp_users depois da ativação '
                        'na VPS.',
                style: const TextStyle(fontSize: 13, color: corMutedTexto),
              ),
            ),
          ])
        else
          _caixa([
            for (var i = 0; i < _usuarios.length; i++) ...[
              _linhaUsuario(_usuarios[i]),
              if (i < _usuarios.length - 1) _separador(),
            ],
          ]),
      ],
    );
  }

  Widget _linhaUsuario(Map<String, dynamic> usuario) {
    final nome = _texto(
      usuario['nome_preferido'],
      _texto(usuario['display_name'], 'Sem nome'),
    );
    final verificado = usuario['verified_at'] != null;
    final bloqueado = _bool(usuario['blocked']);
    return ListTile(
      key: ValueKey('admin-horus-usuario-${usuario['id']}'),
      leading: CircleAvatar(
        backgroundColor: corPrincipal.withValues(alpha: .18),
        child: Text(
          nome.isEmpty ? '?' : nome[0].toUpperCase(),
          style: const TextStyle(color: corPrincipalClara),
        ),
      ),
      title: Text(nome,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
              fontSize: 14, fontWeight: FontWeight.w400, color: corTexto)),
      subtitle: Text(
        '${_telefoneLegivel(usuario['phone_e164'])}'
        '${_texto(usuario['email']).isEmpty ? '' : ' · ${_texto(usuario['email'])}'}\n'
        '${_inteiro(usuario['msg_count'])} mensagens · '
        'última vez ${_dataCurta(usuario['last_seen_at'])} · '
        'desde ${_dataCurta(usuario['first_seen_at'])}',
        style: const TextStyle(fontSize: 11.5, color: corMutedTexto),
      ),
      isThreeLine: true,
      trailing: Icon(
        bloqueado
            ? Icons.block
            : verificado
                ? Icons.verified
                : Icons.schedule,
        size: 20,
        color: bloqueado
            ? corVermelho
            : verificado
                ? corVerdeVivo
                : corMutedTexto,
      ),
    );
  }
}
