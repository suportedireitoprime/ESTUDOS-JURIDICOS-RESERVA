// Push dos boletins, regra 536, ordem de Wesley em 2026-12-23.
//
// Categoria Boletins na configuracao de notificacao, com um
// interruptor por tipo, Leis 9h, Concursos 20h e Noticias 21h,
// horario de Brasilia. Ligado por padrao para quem permitiu push,
// desligado respeitado. Guardado na conta, em
// user_reminder_preferences, e espelhado no aparelho para a tela
// abrir ja com o estado certo mesmo sem rede. O disparo mora no
// servidor, funcao push-boletins, com trava de um push por pessoa
// por boletim. Aqui so a preferencia e o resumo do ultimo push,
// sem token exposto.
import 'registro_erros.dart';
import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'auth_config.dart';
import 'conta_servicos.dart' show PushService;

/// Um tipo de boletim na categoria de notificacao.
class TipoPushBoletim {
  const TipoPushBoletim({
    required this.tipo,
    required this.nome,
    required this.horario,
    required this.coluna,
    required this.chaveAparelho,
    required this.cor,
    required this.icone,
  });

  /// Tipo no banco: juridico, concursos ou noticias.
  final String tipo;
  final String nome;
  final String horario;

  /// Coluna em user_reminder_preferences.
  final String coluna;

  /// Espelho no aparelho, SharedPreferences.
  final String chaveAparelho;
  final Color cor;
  final IconData icone;
}

const tiposPushBoletim = <TipoPushBoletim>[
  TipoPushBoletim(
    tipo: 'juridico',
    nome: 'Boletim de Leis',
    horario: 'Todo dia às 9h, horário de Brasília',
    coluna: 'boletim_leis_push',
    chaveAparelho: 'push_boletim_leis',
    cor: Color(0xFFB45309),
    icone: Icons.gavel_outlined,
  ),
  TipoPushBoletim(
    tipo: 'concursos',
    nome: 'Boletim de Concursos',
    horario: 'Todo dia às 20h, horário de Brasília',
    coluna: 'boletim_concursos_push',
    chaveAparelho: 'push_boletim_concursos',
    cor: Color(0xFF2563EB),
    icone: Icons.assignment_outlined,
  ),
  TipoPushBoletim(
    tipo: 'noticias',
    nome: 'Boletim de Notícias',
    horario: 'Todo dia às 21h, horário de Brasília',
    coluna: 'boletim_noticias_push',
    chaveAparelho: 'push_boletim_noticias',
    cor: Color(0xFFC2410C),
    icone: Icons.newspaper_outlined,
  ),
];

/// Preferencia dos 3 tipos. Sem nada gravado, tudo ligado, que e
/// o padrao de quem permitiu push.
class PreferenciasPushBoletins {
  const PreferenciasPushBoletins({
    this.leis = true,
    this.concursos = true,
    this.noticias = true,
  });

  final bool leis;
  final bool concursos;
  final bool noticias;

  bool porTipo(String tipo) => switch (tipo) {
        'concursos' => concursos,
        'noticias' => noticias,
        _ => leis,
      };

  PreferenciasPushBoletins copiar({String? tipo, bool? valor}) =>
      PreferenciasPushBoletins(
        leis: tipo == 'juridico' ? (valor ?? leis) : leis,
        concursos: tipo == 'concursos' ? (valor ?? concursos) : concursos,
        noticias: tipo == 'noticias' ? (valor ?? noticias) : noticias,
      );

  factory PreferenciasPushBoletins.deMapa(Map<String, dynamic> m) =>
      PreferenciasPushBoletins(
        leis: m['boletim_leis_push'] != false,
        concursos: m['boletim_concursos_push'] != false,
        noticias: m['boletim_noticias_push'] != false,
      );

  Map<String, dynamic> paraConta() => {
        'boletim_leis_push': leis,
        'boletim_concursos_push': concursos,
        'boletim_noticias_push': noticias,
      };
}

/// Resumo agregado do ultimo push de boletim, sem token.
class ResumoPushBoletim {
  const ResumoPushBoletim({
    required this.tipo,
    required this.titulo,
    required this.ultimoEnvio,
    required this.pessoas,
    required this.entregues,
    required this.falhos,
  });

  final String tipo;
  final String titulo;
  final DateTime? ultimoEnvio;
  final int pessoas;
  final int entregues;
  final int falhos;

  String get nomeTipo => switch (tipo) {
        'concursos' => 'Boletim de Concursos',
        'noticias' => 'Boletim de Notícias',
        _ => 'Boletim de Leis',
      };
}

class ServicoPushBoletins {
  SupabaseClient? get _db =>
      supabaseAnonKeyVacatio.isEmpty ? null : Supabase.instance.client;

  String? get _uid => _db?.auth.currentUser?.id;

  /// Le do aparelho primeiro e confirma na conta. Conta vence,
  /// porque a mesma pessoa pode desligar em outro aparelho.
  Future<PreferenciasPushBoletins> ler() async {
    final prefs = await SharedPreferences.getInstance();
    var atual = PreferenciasPushBoletins(
      leis: prefs.getBool('push_boletim_leis') ?? true,
      concursos: prefs.getBool('push_boletim_concursos') ?? true,
      noticias: prefs.getBool('push_boletim_noticias') ?? true,
    );
    final db = _db;
    final uid = _uid;
    if (db == null || uid == null) return atual;
    try {
      final linhas = await db
          .from('user_reminder_preferences')
          .select(
              'boletim_leis_push,boletim_concursos_push,boletim_noticias_push')
          .eq('user_id', uid)
          .limit(1);
      final lista = linhas as List;
      if (lista.isNotEmpty) {
        atual = PreferenciasPushBoletins.deMapa(
            Map<String, dynamic>.from(lista.first as Map));
        await _espelharAparelho(atual);
      }
    } catch (erro, stack) {
      registrarErroEstudos(erro, stack, 'push_boletins_ler');
    }
    return atual;
  }

  Future<void> _espelharAparelho(PreferenciasPushBoletins prefs) async {
    final aparelho = await SharedPreferences.getInstance();
    await aparelho.setBool('push_boletim_leis', prefs.leis);
    await aparelho.setBool('push_boletim_concursos', prefs.concursos);
    await aparelho.setBool('push_boletim_noticias', prefs.noticias);
  }

  /// Grava no aparelho na hora e na conta em seguida. Ligar um
  /// tipo tambem garante o token registrado, se a permissao ja
  /// foi dada, para o push ter para onde ir.
  Future<void> gravar(PreferenciasPushBoletins prefs) async {
    await _espelharAparelho(prefs);
    final db = _db;
    final uid = _uid;
    if (db == null || uid == null) return;
    try {
      await db.from('user_reminder_preferences').upsert({
        'user_id': uid,
        ...prefs.paraConta(),
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      });
    } catch (erro, stack) {
      registrarErroEstudos(erro, stack, 'push_boletins_gravar');
    }
    if (prefs.leis || prefs.concursos || prefs.noticias) {
      unawaited(PushService.registrarSePermitido());
    }
  }

  Future<ResumoPushBoletim?> resumoUltimoPush() async {
    final db = _db;
    if (db == null || _uid == null) return null;
    try {
      final dados = await db.rpc('boletim_push_resumo');
      final lista = dados as List;
      if (lista.isEmpty) return null;
      final m = Map<String, dynamic>.from(lista.first as Map);
      return ResumoPushBoletim(
        tipo: '${m['tipo'] ?? 'juridico'}',
        titulo: '${m['titulo'] ?? ''}',
        ultimoEnvio: DateTime.tryParse('${m['ultimo_envio'] ?? ''}'),
        pessoas: (m['pessoas'] as num?)?.toInt() ?? 0,
        entregues: (m['entregues'] as num?)?.toInt() ?? 0,
        falhos: (m['falhos'] as num?)?.toInt() ?? 0,
      );
    } catch (erro, stack) {
      registrarErroEstudos(erro, stack, 'push_boletins_resumo');
      return null;
    }
  }
}

/// Categoria Boletins da configuracao de notificacao, com os 3
/// interruptores e o resumo do ultimo push enviado.
class CategoriaPushBoletins extends StatefulWidget {
  const CategoriaPushBoletins({super.key, this.servico});

  /// Injetavel para teste.
  final ServicoPushBoletins? servico;

  @override
  State<CategoriaPushBoletins> createState() => _CategoriaPushBoletinsState();
}

class _CategoriaPushBoletinsState extends State<CategoriaPushBoletins> {
  PreferenciasPushBoletins _prefs = const PreferenciasPushBoletins();
  ResumoPushBoletim? _resumo;
  bool _carregou = false;

  ServicoPushBoletins get _servico => widget.servico ?? ServicoPushBoletins();

  @override
  void initState() {
    super.initState();
    _carregar();
  }

  Future<void> _carregar() async {
    final prefs = await _servico.ler();
    final resumo = await _servico.resumoUltimoPush();
    if (!mounted) return;
    setState(() {
      _prefs = prefs;
      _resumo = resumo;
      _carregou = true;
    });
  }

  Future<void> _alternar(TipoPushBoletim tipo, bool valor) async {
    final novo = _prefs.copiar(tipo: tipo.tipo, valor: valor);
    setState(() => _prefs = novo);
    await _servico.gravar(novo);
  }

  String _quando(DateTime? quando) {
    if (quando == null) return '';
    final local = quando.toLocal();
    String dois(int v) => v.toString().padLeft(2, '0');
    return '${dois(local.day)}/${dois(local.month)} às '
        '${dois(local.hour)}h${dois(local.minute)}';
  }

  @override
  Widget build(BuildContext context) {
    final resumo = _resumo;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Boletins',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w400),
        ),
        const SizedBox(height: 4),
        const Text(
          'Push com capa e chamada para ouvir assim que cada '
          'boletim ficar pronto, com o áudio completo.',
          style: TextStyle(color: Color(0xFF9E9E9E), fontSize: 12),
        ),
        const SizedBox(height: 8),
        for (final tipo in tiposPushBoletim)
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            activeThumbColor: tipo.cor,
            secondary: Icon(tipo.icone, color: tipo.cor),
            title: Text(tipo.nome),
            subtitle: Text(tipo.horario),
            value: _prefs.porTipo(tipo.tipo),
            onChanged:
                _carregou ? (v) => _alternar(tipo, v) : null,
          ),
        const SizedBox(height: 8),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: const Color(0xFF232428),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0xFF444852)),
          ),
          child: resumo == null
              ? const Text(
                  'Último push de boletim: nenhum enviado ainda.',
                  style: TextStyle(fontSize: 12),
                )
              : Text(
                  'Último push: ${resumo.nomeTipo}'
                  '${resumo.ultimoEnvio == null ? '' : ', ${_quando(resumo.ultimoEnvio)}'}. '
                  '${resumo.pessoas} pessoas, ${resumo.entregues} '
                  'entregues, ${resumo.falhos} falhos.',
                  style: const TextStyle(fontSize: 12),
                ),
        ),
      ],
    );
  }
}
