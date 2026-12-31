import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import 'conta_servicos.dart';
export 'conta_servicos.dart';
import 'conta_planos.dart'
    show AssinaturaVacatio, OrigemAssinatura, SupabaseContaGateway;
import 'login.dart' show sairVacatio;
import 'motion_conta_estudos.dart';
import 'main.dart' show leadingBotaoVoltarEstudos, larguraLeadingBotaoVoltarEstudos, corPrincipal, margemSeguranca, supabaseAnonKey;
import 'plataforma.dart';
import 'precos_planos_estudos.dart';

class PlanoVacatio {
  const PlanoVacatio({
    required this.id,
    required this.nome,
    required this.preco,
    required this.periodo,
    required this.detalhe,
    required this.beneficios,
  });
  final String id;
  final String nome;
  final String preco;
  final String periodo;
  final String detalhe;
  final List<String> beneficios;
}

const planosVacatio = <PlanoVacatio>[
  PlanoVacatio(
    id: 'mensal',
    nome: 'Mensal',
    preco: precoMensalTextoEstudos,
    periodo: '/mês',
    detalhe: 'Cobrado mensalmente. Cancele quando quiser.',
    beneficios: [
      'Acesso total ao Vade Mecum',
      'Acesso ao desktop',
      'Uso offline',
      'Horus 24h no WhatsApp',
    ],
  ),
  PlanoVacatio(
    id: 'anual',
    nome: 'Anual',
    preco: precoAnualTextoEstudos,
    periodo: '/ano',
    detalhe:
        'Equivalente a $precoAnualEquivalenteMesTextoEstudos/mês, -72%. PIX ou cartão. Cancele quando quiser.',
    beneficios: [
      'Acesso total ao Vade Mecum',
      'Acesso ao desktop',
      'Uso offline',
      'Horus 24h no WhatsApp',
    ],
  ),
  PlanoVacatio(
    id: 'vitalicio',
    nome: 'Vitalício',
    preco: precoVitalicioTextoEstudos,
    periodo: '',
    detalhe:
        'Pagamento único, sem renovação. PIX ou cartão em até 12x.',
    beneficios: [
      'Acesso total ao Vade Mecum',
      'Acesso ao desktop',
      'Uso offline',
      'Horus 24h no WhatsApp',
    ],
  ),
];

class AssinaturaInfo {
  const AssinaturaInfo({
    required this.premium,
    this.plano,
    this.origem,
    this.status,
    this.expiraEm,
  });
  final bool premium;
  final String? plano;
  final String? origem;
  final String? status;
  final String? expiraEm;

  String get resumo {
    if (!premium) return 'Plano gratuito';
    final nome = (plano ?? 'Premium').replaceAll('_', ' ');
    final ate =
        expiraEm == null ? '' : ', válido até ${formatarData(expiraEm!)}';
    return 'Premium ativo, $nome$ate';
  }
}

String formatarData(String iso) {
  final d = DateTime.tryParse(iso)?.toLocal();
  if (d == null) return iso;
  String dois(int v) => v.toString().padLeft(2, '0');
  return '${dois(d.day)}/${dois(d.month)}/${d.year}';
}

class ContaService {
  SupabaseClient get _db => Supabase.instance.client;
  User? get usuario => supabaseAnonKey.isEmpty ? null : _db.auth.currentUser;

  Future<Map<String, dynamic>?> perfil() async {
    final u = usuario;
    if (u == null) return null;
    final dados = await _db
        .from('profiles')
        .select(
            'display_name, nome, email, categoria_perfil, is_premium, plano, '
            'objetivo_perfil, dificuldade_perfil, rotina_perfil')
        .eq('id', u.id)
        .maybeSingle();
    return dados;
  }

  Future<void> salvarNome(String nome) async {
    final u = usuario;
    if (u == null) throw StateError('Entre na conta primeiro.');
    await _db
        .from('profiles')
        .update({'display_name': nome.trim()}).eq('id', u.id);
  }

  Future<AssinaturaInfo> assinatura() async {
    final u = usuario;
    if (u == null) return const AssinaturaInfo(premium: false);
    // Fonte unica: admin, perfil is_premium/plano, vitalicio, Play,
    // Apple, Asaas e trial. A leitura antiga ignorava admin,
    // is_premium e vitalicio e fazia a mesma conta parecer gratuita.
    final gateway = SupabaseContaGateway();
    final AssinaturaVacatio atual =
        await gateway.assinatura(await gateway.perfil());
    return AssinaturaInfo(
      premium: atual.premium,
      plano: atual.plano,
      origem: switch (atual.origem) {
        OrigemAssinatura.play => 'Google Play',
        OrigemAssinatura.apple => 'App Store',
        OrigemAssinatura.asaas => 'Asaas',
        OrigemAssinatura.vitalicio => 'Premium vitalício',
        OrigemAssinatura.admin => 'Acesso administrativo',
        OrigemAssinatura.perfil => 'Perfil da conta',
        OrigemAssinatura.trial => 'Teste de 3 dias',
        OrigemAssinatura.nenhuma => null,
      },
      status: atual.status,
      expiraEm: atual.expiraEm?.toIso8601String(),
    );
  }
}

class TelaConta extends StatefulWidget {
  const TelaConta({super.key});
  @override
  State<TelaConta> createState() => _TelaContaState();
}

class _TelaContaState extends State<TelaConta> {
  final _service = ContaService();
  final _nome = TextEditingController();
  Map<String, dynamic>? _perfil;
  AssinaturaInfo? _assinatura;
  String? _mensagem;
  String? _pushStatus;
  bool _carregando = true;
  bool _lembreteAtivo = false;
  TimeOfDay _horaLembrete = const TimeOfDay(hour: 19, minute: 0);
  double _fonteLeitura = 17;

  @override
  void initState() {
    super.initState();
    _carregar();
  }

  @override
  void dispose() {
    _nome.dispose();
    super.dispose();
  }

  Future<void> _carregar() async {
    final prefs = await SharedPreferences.getInstance();
    if (mounted) {
      setState(() {
        _lembreteAtivo = prefs.getBool('lembrete_ativo') ?? false;
        _horaLembrete = TimeOfDay(
          hour: prefs.getInt('lembrete_hora') ?? 19,
          minute: prefs.getInt('lembrete_minuto') ?? 0,
        );
        _fonteLeitura = prefs.getDouble('fonte_leitura') ?? 17;
        _pushStatus = prefs.getString('push_status');
      });
    }
    try {
      // Perfil e assinatura em paralelo: em fila somavam as
      // idas a rede atras do carregando da Conta.
      final resultados = await Future.wait<Object?>([
        _service.perfil(),
        _service.assinatura(),
      ]);
      final perfil = resultados[0] as Map<String, dynamic>?;
      final assinatura = resultados[1] as AssinaturaInfo;
      if (!mounted) return;
      setState(() {
        _perfil = perfil;
        _assinatura = assinatura;
        _nome.text =
            (perfil?['display_name'] ?? perfil?['nome'] ?? '').toString();
        _carregando = false;
      });
    } catch (_) {
      if (mounted) {
        setState(() {
          _carregando = false;
          _mensagem = 'Não consegui ler o perfil agora. Confira a conexão.';
        });
      }
    }
  }

  Future<void> _salvarNome() async {
    try {
      await _service.salvarNome(_nome.text);
      if (mounted) setState(() => _mensagem = 'Nome salvo na mesma conta.');
    } catch (_) {
      if (mounted) {
        setState(() =>
            _mensagem = 'Nome não salvou. Entre na conta e tente de novo.');
      }
    }
  }

  Future<void> _alternarLembrete(bool ativo) async {
    final prefs = await SharedPreferences.getInstance();
    if (ativo) {
      final permitido = await LembreteService.pedirPermissao();
      if (!permitido) {
        if (mounted) {
          setState(() => _mensagem =
              'Permissão de notificação negada. Libere nas configurações do aparelho.');
        }
        return;
      }
      await LembreteService.agendarDiario(_horaLembrete);
    } else {
      await LembreteService.cancelar();
    }
    await prefs.setBool('lembrete_ativo', ativo);
    if (mounted) {
      setState(() {
        _lembreteAtivo = ativo;
        _mensagem = ativo
            ? 'Lembrete diário marcado para ${_horaLembrete.format(context)}.'
            : 'Lembrete diário desligado.';
      });
    }
  }

  Future<void> _escolherHora() async {
    final escolhida =
        await showTimePicker(context: context, initialTime: _horaLembrete);
    if (escolhida == null) return;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('lembrete_hora', escolhida.hour);
    await prefs.setInt('lembrete_minuto', escolhida.minute);
    if (mounted) setState(() => _horaLembrete = escolhida);
    if (_lembreteAtivo) await LembreteService.agendarDiario(escolhida);
  }

  Future<void> _prepararPush() async {
    setState(() => _pushStatus = 'Preparando o push neste aparelho.');
    final status = await PushService.preparar();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('push_status', status);
    if (mounted) setState(() => _pushStatus = status);
  }

  void _avisoCheckout(PlanoVacatio plano) {
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Plano ${plano.nome}'),
        content: const Text(
          'Nenhum pagamento '
          'real será testado aqui. Quem já assina Estudos Jurídicos entra com '
          'a mesma conta e o Premium é reconhecido nesta tela.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Entendi'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final usuario = _service.usuario;
    return Scaffold(
      appBar: AppBar(
        leadingWidth: Navigator.canPop(context) ? larguraLeadingBotaoVoltarEstudos : null,
        leading: Navigator.canPop(context)
            ? leadingBotaoVoltarEstudos(
                onPressed: () => Navigator.maybePop(context))
            : null,title: const Text('Conta e planos')),
      body: Padding(
        padding: const EdgeInsets.symmetric(horizontal: margemSeguranca),
        child: ListView(
          children: [
            const SizedBox(height: 16),
            Text('Perfil', style: Theme.of(context).textTheme.headlineSmall),
            const SizedBox(height: 12),
            if (_carregando)
              const LinearProgressIndicator()
            else if (usuario == null)
              const Text(
                  'Entre com e-mail na tela anterior para ver perfil e assinatura da mesma conta.')
            else ...[
              Text(usuario.email ?? ''),
              // Jornada da triagem com rotulo bonito, regra 684,
              // nunca codigo cru na tela da pessoa.
              if ((_perfil?['categoria_perfil'] ?? '').toString().isNotEmpty)
                Text(
                    'Perfil de estudo: ${rotuloCategoriaTriagemConta(_perfil!['categoria_perfil'].toString())}'),
              if ((_perfil?['objetivo_perfil'] ?? '').toString().isNotEmpty)
                Text(
                    'Objetivo: ${rotuloObjetivoTriagemConta(_perfil!['objetivo_perfil'].toString())}'),
              if ((_perfil?['dificuldade_perfil'] ?? '')
                  .toString()
                  .isNotEmpty)
                Text(
                    'Matéria de reforço: ${rotuloDificuldadeTriagemConta(_perfil!['dificuldade_perfil'].toString())}'),
              if ((_perfil?['rotina_perfil'] ?? '').toString().isNotEmpty)
                Text(
                    'Rotina: ${rotuloRotinaTriagemConta(_perfil!['rotina_perfil'].toString())}'),
              const SizedBox(height: 12),
              CampoContornoMotionEstudos(
                rotulo: 'Nome de exibição',
                controlador: _nome,
                corDestaque: corPrincipal,
                prefixo: const Icon(Icons.person_outline),
              ),
              const SizedBox(height: 12),
              LayoutBuilder(
                builder: (context, limites) => BotaoEstadoMotionEstudos(
                  fase: FaseBotaoMotion.pronto,
                  rotulo: 'Salvar nome',
                  aoTocar: _salvarNome,
                  largura: limites.maxWidth,
                  cor: corPrincipal,
                ),
              ),
              const SizedBox(height: 12),
              OutlinedButton(
                onPressed: () async {
                  await sairVacatio();
                  if (mounted)
                    setState(
                        () => _mensagem = 'Sessão encerrada neste aparelho.');
                },
                child: const Text('Sair da conta'),
              ),
            ],
            const SizedBox(height: 28),
            Text('Minha assinatura',
                style: Theme.of(context).textTheme.headlineSmall),
            const SizedBox(height: 12),
            LayoutBuilder(
              builder: (context, limites) => Center(
                child: CartaoMembroMotionEstudos(
                  ativo: _assinatura?.premium ?? false,
                  titulo: _assinatura?.resumo ?? 'Conferindo a assinatura',
                  estado: _assinatura?.origem == null
                      ? 'Banco de Estudos Jurídicos na VPS.'
                      : 'Origem: ${_assinatura!.origem}. Banco de Estudos Jurídicos.',
                  titular: usuario?.email,
                  cor: corPrincipal,
                  largura: limites.maxWidth.clamp(0, 380).toDouble(),
                ),
              ),
            ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: _carregar,
              icon: const Icon(Icons.refresh),
              label: const Text('Atualizar assinatura'),
            ),
            const SizedBox(height: 20),
            Text('Planos', style: Theme.of(context).textTheme.headlineSmall),
            const SizedBox(height: 12),
            for (final plano in planosVacatio) ...[
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(plano.nome,
                          style: Theme.of(context).textTheme.titleLarge),
                      const SizedBox(height: 6),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Expanded(
                            child: PrecoQuedaMotionEstudos(
                              preco: plano.id == 'anual'
                                  ? precoMensalEstudos * 12
                                  : valoresPlanosEstudos[plano.id] ?? 0,
                              precoPromocao: plano.id == 'anual'
                                  ? precoAnualEstudos
                                  : null,
                              estilo:
                                  Theme.of(context).textTheme.headlineMedium,
                              corPromocao: corPrincipal,
                            ),
                          ),
                          if (plano.periodo.isNotEmpty)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 8),
                              child: Text(plano.periodo),
                            ),
                        ],
                      ),
                      Text(plano.detalhe),
                      const SizedBox(height: 12),
                      for (final beneficio in plano.beneficios)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 6),
                          child: Row(children: [
                            const CaixaMarcacaoMotionEstudos(
                              marcado: true,
                              aoMudar: null,
                              tamanho: 20,
                              cor: corPrincipal,
                            ),
                            const SizedBox(width: 8),
                            Expanded(child: Text(beneficio)),
                          ]),
                        ),
                      const SizedBox(height: 8),
                      FilledButton(
                        onPressed: () => _avisoCheckout(plano),
                        child: Text('Assinar ${plano.nome}'),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
            ],
            const SizedBox(height: 16),
            Text('Ajustes', style: Theme.of(context).textTheme.headlineSmall),
            const SizedBox(height: 12),
            Text('Tamanho da fonte de leitura: ${_fonteLeitura.round()}'),
            ControleBalaoMotionEstudos(
              valor: _fonteLeitura,
              minimo: 14,
              maximo: 24,
              cor: corPrincipal,
              rotulo: 'Tamanho da fonte de leitura',
              rotuloValor: (v) => '${v.round()}',
              aoMudar: (v) async {
                final inteiro = v.roundToDouble();
                setState(() => _fonteLeitura = inteiro);
                final prefs = await SharedPreferences.getInstance();
                await prefs.setDouble('fonte_leitura', inteiro);
              },
            ),
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Lembrete diário de estudo'),
                      Text(
                        'Todos os dias às ${_horaLembrete.format(context)}',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                InterruptorMotionEstudos(
                  ligado: _lembreteAtivo,
                  aoMudar: _alternarLembrete,
                  corLigado: corPrincipal,
                  rotulo: 'Lembrete diário de estudo',
                ),
              ],
            ),
            OutlinedButton.icon(
              onPressed: _escolherHora,
              icon: const Icon(Icons.schedule),
              label: const Text('Escolher horário do lembrete'),
            ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: () async {
                final permitido = await LembreteService.pedirPermissao();
                if (!permitido) {
                  if (mounted) {
                    setState(() => _mensagem =
                        'Permissão de notificação negada neste aparelho.');
                  }
                  return;
                }
                await LembreteService.testarAgora();
              },
              icon: const Icon(Icons.notifications_active_outlined),
              label: const Text('Testar notificação agora'),
            ),
            const SizedBox(height: 20),
            Text('Push', style: Theme.of(context).textTheme.headlineSmall),
            const SizedBox(height: 12),
            Text(_pushStatus ??
                'Push preparado para registrar o aparelho na tabela device_tokens de Estudos Jurídicos.'),
            const SizedBox(height: 12),
            FilledButton.icon(
              onPressed: _prepararPush,
              icon: const Icon(Icons.notifications_outlined),
              label: const Text('Ativar push neste aparelho'),
            ),
            if (_mensagem != null) ...[
              const SizedBox(height: 20),
              Text(_mensagem!),
            ],
            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }
}


/// Rotulos da triagem na Conta, regra 684.
String rotuloCategoriaTriagemConta(String codigo) => switch (codigo) {
      'faculdade' => 'Faculdade',
      'faculdade-oab' => 'OAB',
      'concurso' => 'Concurseiro',
      'advogado' => 'Advogado',
      'professor' => 'Professor',
      _ => codigo,
    };

String rotuloObjetivoTriagemConta(String codigo) => switch (codigo) {
      'aprovacao' => 'Passar na prova',
      'base' => 'Construir a base',
      'fixacao' => 'Revisar e fixar',
      'pratica' => 'Atuar com segurança',
      'constancia' => 'Criar constância',
      _ => codigo,
    };

String rotuloDificuldadeTriagemConta(String codigo) => switch (codigo) {
      'constitucional' => 'Direito Constitucional',
      'penal' => 'Penal e Processo Penal',
      'civil' => 'Civil e Processo Civil',
      'administrativo_tributario' => 'Administrativo e Tributário',
      'trabalho_previdenciario' => 'Trabalho e Previdenciário',
      'nao_sei' => 'Ainda descobrindo',
      _ => codigo,
    };

String rotuloRotinaTriagemConta(String codigo) => switch (codigo) {
      '15min' => '15 minutos por dia',
      '30min' => '30 minutos por dia',
      '60min' => '1 hora por dia',
      '120min' => '2 horas ou mais por dia',
      'fins_de_semana' => 'Mais nos fins de semana',
      _ => codigo,
    };
