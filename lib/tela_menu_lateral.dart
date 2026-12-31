import 'tela_lei_aberta.dart' show emailAdminVacatio;
import 'conta_comum.dart';
import 'foto_pessoa_estudos.dart';
import 'google_servicos_base.dart';
import 'registro_erros.dart';
import 'dart:async';
import 'dart:convert';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:pdfrx/pdfrx.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:url_launcher/url_launcher.dart';
import 'fase2_conta_local.dart';
import 'inicializacao.dart';
import 'tema_estudos.dart';
import 'biblioteca_modelo.dart';
import 'meu_espaco_modelos.dart';
import 'modelos_lei.dart';
import 'splash.dart';
import 'transicoes_pagina.dart';
import 'rolagem_fluida.dart';
import 'formula_artefato.dart';
import 'formula_cp1a5.dart';
import 'offline_downloads.dart'
    show ServicoDownloadsOfflineVacatio;
import 'constituicoes_antigas.dart';
import 'artigo_lista_animacao_vacatio.dart';
import 'artigo_micro_animacao.dart';
import 'catalogo_rotas.dart';
import 'conteudo_remoto.dart';
import 'deep_links.dart';
import 'inicio.dart';
import 'pdf_abertura_progressiva.dart';
import 'player_global.dart';
import 'player_notificacao.dart';
import 'numero_artigo_helper.dart';
import 'conta_servicos.dart';
import 'desktop_vacatio.dart';
import 'ferramentas_carrossel.dart';
import 'design_vacatio.dart';
import 'login.dart';
import 'onboarding.dart';
import 'player_audio.dart';
import 'r2_compartilhado.dart';
import 'url_estrategia.dart';
import 'rotas_deferred.dart';
import 'filmes_capas.dart';
import 'icones_lei_pilulas.dart';
import 'versao_app.dart';
import 'main.dart';

import 'conta_planos.dart' hide TelaPerfilVacatio, TelaPlanosVacatio;

class TelaMenuLateral extends StatefulWidget {
  const TelaMenuLateral({super.key, this.gateway});

  /// Injecao para teste. No aplicativo le perfil e assinatura reais
  /// da mesma conta logada, nunca um FREE fixo no codigo.
  final ContaGateway? gateway;

  @override
  State<TelaMenuLateral> createState() => _TelaMenuLateralState();
}

class _TelaMenuLateralState extends State<TelaMenuLateral> {
  late final ContaGateway _gateway = widget.gateway ?? SupabaseContaGateway();
  PerfilVacatio? _perfil;
  AssinaturaVacatio? _assinatura;

  @override
  void initState() {
    super.initState();
    _carregarConta();
  }

  Future<void> _carregarConta() async {
    if (widget.gateway == null && supabaseAnonKey.isEmpty) return;
    try {
      final perfil = await _gateway.perfil();
      final assinatura = await _gateway.assinatura(perfil);
      if (!mounted) return;
      setState(() {
        _perfil = perfil;
        _assinatura = assinatura;
      });
    } catch (_) {
      // Falha de leitura nao prova conta gratuita. O selo fica em
      // conferencia, salvo admin, que ja entra Premium pela lista.
      // Selo removido do topo na regra 510, nada a redesenhar aqui.
    }
  }

  void _tela(BuildContext context, Widget tela) {
    Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => tela));
  }

  @override
  Widget build(BuildContext context) {
    final usuario = supabaseAnonKey.isEmpty
        ? null
        : Supabase.instance.client.auth.currentUser;
    final email = normalizarEmailVacatio(usuario?.email ?? _perfil?.email);
    final nomePerfil = _perfil?.nome.trim() ?? '';
    final nome = nomePerfil.isNotEmpty
        ? nomePerfil
        : (usuario?.userMetadata?['display_name'] ??
                usuario?.userMetadata?['full_name'] ??
                (email.isEmpty ? 'Usuário' : email.split('@').first))
            .toString();
    final avatar = fotoPessoaQueVale(
            fotoPerfil: _perfil?.avatarUrl,
            avatarMetadados: usuario?.userMetadata?['avatar_url'],
            pictureMetadados: usuario?.userMetadata?['picture']);
    final adminConta = emailAdminVacatio(email) || (_perfil?.admin ?? false);
    final assinatura = _assinatura ??
        (adminConta
            ? const AssinaturaVacatio(
                premium: true,
                plano: 'anual',
                origem: OrigemAssinatura.admin,
                status: 'active',
              )
            : null);
    final premium = assinatura?.premium ?? false;
    final iniciais = nome
            .split(' ')
            .where((e) => e.isNotEmpty)
            .take(2)
            .map((e) => e[0].toUpperCase())
            .join()
            .ifEmpty('U');
    final admin = adminConta;

    Widget linha(String icone, String rotulo, VoidCallback onTap,
        {bool perigo = false,
        Color? corIcone,
        bool estrela = false,
        String? subtitulo}) {
      final cor = perigo ? const Color(0xFFF87171) : corTexto.withValues(alpha: .9);
      return Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
            child: Row(children: [
              _IconeLucideMenu(icone,
                  tamanho: 20,
                  cor: corIcone ??
                      (perigo
                          ? const Color(0xFFF87171)
                          : corPrincipal.withValues(alpha: .8)),
                  preenchido: estrela),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(rotulo,
                        style: TextStyle(fontSize: 15, color: cor)),
                    if (subtitulo != null)
                      Text(subtitulo,
                          style: const TextStyle(
                              fontSize: 12, color: corMutedTexto)),
                  ],
                ),
              ),
            ]),
          ),
        ),
      );
    }

    Widget grupo(String? titulo, List<Widget> filhos) => Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (titulo != null)
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 0, 12, 6),
                  child: Text(titulo.toUpperCase(),
                      style: const TextStyle(
                          fontSize: 11,
                          letterSpacing: 0.8,
                          fontWeight: FontWeight.w600,
                          color: corMutedTexto)),
                ),
              Container(
                decoration: BoxDecoration(
                  color: corMuted.withValues(alpha: .6),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: corBorda),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: Column(children: [
                    for (var i = 0; i < filhos.length; i++) ...[
                      filhos[i],
                      if (i < filhos.length - 1)
                        Divider(
                            height: 1,
                            thickness: 1,
                            color: corBorda.withValues(alpha: .6)),
                    ],
                  ]),
                ),
              ),
            ],
          ),
        );

    return Scaffold(
      backgroundColor: corFundo,
      body: SafeArea(
        bottom: false,
        child: Column(children: [
          Container(
            decoration: const BoxDecoration(
              color: corFundo,
              border: Border(bottom: BorderSide(color: corBorda)),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                  minHeight: alturaCabecalhoFixoEstudos),
              child: Row(children: [
                Expanded(
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: BotaoVoltarEstudos(onPressed: () => Navigator.pop(context)),
                  ),
                ),
                const Text('Menu',
                    style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.4,
                        color: corTexto)),
                const Expanded(child: SizedBox()),
              ]),
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
              children: [
                Container(
                  padding: const EdgeInsets.all(16),
                  margin: const EdgeInsets.only(bottom: 16),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        corMuted.withValues(alpha: .8),
                        corMuted.withValues(alpha: .4),
                      ],
                    ),
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(color: corBorda),
                  ),
                  // Regra 510: topo do Menu e so perfil da pessoa,
                  // foto, nome, e-mail e lapis de editar. Sem botao
                  // Assinatura nem selo do plano aqui, a tag fica so
                  // na linha Minha assinatura logo abaixo.
                  child: Row(children: [
                    GestureDetector(
                      onTap: () => _tela(context, const TelaPerfilVacatio()),
                      child: Stack(clipBehavior: Clip.none, children: [
                        FotoPessoaEstudos(
                          nome: nome,
                          email: email,
                          fotoUrl: avatar,
                          tamanho: 56,
                        ),
                        Positioned(
                          bottom: -4,
                          right: -4,
                          child: Container(
                            width: 24,
                            height: 24,
                            decoration: BoxDecoration(
                              color: corPrincipal,
                              shape: BoxShape.circle,
                              border: Border.all(color: corCard, width: 2),
                            ),
                            child: const _IconeLucideMenu('lapis',
                                tamanho: 12, cor: Colors.white),
                          ),
                        ),
                      ]),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () =>
                            _tela(context, const TelaPerfilVacatio()),
                        child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                            Text(nome,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                    fontSize: 16,
                                    height: 1.2,
                                    fontWeight: FontWeight.w400,
                                    color: corTexto)),
                            const SizedBox(height: 2),
                            Text(email,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                    color: corMutedTexto, fontSize: 12)),
                            ]),
                      ),
                    ),
                  ]),
                ),
                grupo(null, [
                  linha('usuario', 'Perfil',
                      () => _tela(context, const TelaPerfilVacatio())),
                  if (premium)
                    _linhaAssinaturaMenu(context, assinatura!,
                        () => _tela(context, const TelaPlanosVacatio()))
                  else
                    _linhaPlanosMenu(context,
                        () => _tela(context, const TelaPlanosVacatio())),
                  linha('estrela', 'Avaliar o app',
                      () => ServicosGoogleEstudos.abrirLojaParaAvaliar(),
                      corIcone: const Color(0xFFFBBF24), estrela: true),
                ]),
                grupo('Conta', [
                  linha('boia', 'Suporte',
                      () => _tela(context, const TelaSuporteVacatio())),
                  // Offline mora no menu lateral esquerdo, ordem
                  // de Wesley em 2026-12-23 pelo print de
                  // Ferramentas, regra 534. Empurrado, nao
                  // substituindo, para o voltar redondinho da
                  // tela Offline devolver a pessoa ao menu.
                  linha(
                    'baixar',
                    'Offline',
                    () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        settings: const RouteSettings(name: '/modo-offline'),
                        builder: (_) => const TelaOfflineVacatioDeferred(),
                      ),
                    ),
                    subtitulo: 'Sem internet',
                    corIcone: const Color(0xFF536DFE),
                  ),
                ]),
                if (admin)
                  grupo('Admin', [
                    linha('cadeado', 'Funções Admin',
                        () => _tela(context, const TelaAdminFuncoesVacatioDeferred())),
                  ]),
                grupo('Sistema', [
                  linha('info', 'Sobre o App',
                      () => _tela(context, const TelaSobreVacatio())),
                  linha('sino', 'Atualizações',
                      () => _tela(context, const TelaNovidades())),
                ]),
                grupo(null, [
                  linha('sair', 'Sair', () async {
                    if (supabaseAnonKey.isNotEmpty) {
                      await PushService.desregistrarAoSair();
                      await Supabase.instance.client.auth.signOut();
                    }
                    if (context.mounted) {
                      Navigator.pushReplacement(context,
                          MaterialPageRoute(builder: (_) => const TelaLogin()));
                    }
                  }, perigo: true),
                ]),
                const Padding(
                  padding: EdgeInsets.only(top: 16, bottom: 8),
                  child: Text('Estudos Jurídicos © 2026',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 12, color: corMutedTexto)),
                ),
              ],
            ),
          ),
        ]),
      ),
    );
  }
}

extension _TextoVazioMenu on String {
  String ifEmpty(String reserva) => isEmpty ? reserva : this;
}

/// Linha de quem ja e Premium: sem convite de upgrade, abre a
/// Minha Assinatura com o selo real do plano.
Widget _linhaAssinaturaMenu(
    BuildContext context, AssinaturaVacatio assinatura, VoidCallback onTap) {
  return Material(
    color: Colors.transparent,
    child: InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
        child: Row(children: [
          _IconeLucideMenu('gema',
              tamanho: 20,
              cor: const Color(0xFFF5B50A),
              traco: 2.4),
          const SizedBox(width: 12),
          const Expanded(
            child: Text('Minha assinatura',
                style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w400,
                    color: corTexto)),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            decoration: BoxDecoration(
              color: const Color(0xFFF5B50A),
              borderRadius: BorderRadius.circular(999),
            ),
            child: Text(assinatura.tag,
                style: const TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 1.2,
                    color: Color(0xFF3D2E0A))),
          ),
          const SizedBox(width: 8),
          const _IconeLucideMenu('chevron',
              tamanho: 16, cor: corMutedTexto, traco: 2.6),
        ]),
      ),
    ),
  );
}

/// Linha Planos do real para quem nao e Premium: degradê amarelo,
/// texto marrom escuro, selo Pro e chevron.
Widget _linhaPlanosMenu(BuildContext context, VoidCallback onTap) {
  const marrom = Color(0xFF3D2E0A);
  return Material(
    color: Colors.transparent,
    child: InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFFFBD03E), Color(0xFFF5B50A), Color(0xFFE89B06)],
          ),
        ),
        child: Row(children: [
          const _IconeLucideMenu('gema', tamanho: 20, cor: marrom, traco: 2.4),
          const SizedBox(width: 12),
          const Expanded(
            child: Text('Planos',
                style: TextStyle(
                    fontSize: 15, fontWeight: FontWeight.w400, color: marrom)),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            decoration: BoxDecoration(
              color: marrom.withValues(alpha: .15),
              borderRadius: BorderRadius.circular(999),
            ),
            child: const Text('PRO',
                style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 1.2,
                    color: marrom)),
          ),
          const SizedBox(width: 8),
          const _IconeLucideMenu('chevron',
              tamanho: 16, cor: marrom, traco: 2.6),
        ]),
      ),
    ),
  );
}

/// Icones Lucide do menu real, traco 2 em grade 24: User, Gem, Star,
/// LifeBuoy, Lock, Info, Bell, LogOut, Pencil, ChevronRight e
/// CloudDownload do Offline, regra 534.
class _IconeLucideMenu extends StatelessWidget {
  const _IconeLucideMenu(this.nome,
      {required this.tamanho,
      required this.cor,
      this.traco = 2,
      this.preenchido = false});
  final String nome;
  final double tamanho;
  final Color cor;
  final double traco;
  final bool preenchido;
  @override
  Widget build(BuildContext context) => SizedBox(
      width: tamanho,
      height: tamanho,
      child: CustomPaint(
          painter: _PintorLucideMenu(nome, cor, traco, preenchido)));
}

class _PintorLucideMenu extends CustomPainter {
  _PintorLucideMenu(this.nome, this.cor, this.traco, this.preenchido);
  final String nome;
  final Color cor;
  final double traco;
  final bool preenchido;
  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 24, size.height / 24);
    final tinta = Paint()
      ..color = cor
      ..style = PaintingStyle.stroke
      ..strokeWidth = traco
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    Path caminho(List<List<double>> pontos, {bool fechar = false}) {
      final p = Path()..moveTo(pontos.first[0], pontos.first[1]);
      for (final pt in pontos.skip(1)) {
        p.lineTo(pt[0], pt[1]);
      }
      if (fechar) p.close();
      return p;
    }

    switch (nome) {
      case 'usuario':
        canvas.drawCircle(const Offset(12, 7), 4, tinta);
        canvas.drawPath(
            Path()
              ..moveTo(19, 21)
              ..lineTo(19, 19)
              ..arcToPoint(const Offset(15, 15),
                  radius: const Radius.circular(4))
              ..lineTo(9, 15)
              ..arcToPoint(const Offset(5, 19),
                  radius: const Radius.circular(4))
              ..lineTo(5, 21),
            tinta);
      case 'gema':
        canvas.drawPath(
            caminho([
              [6, 3], [18, 3], [22, 9], [12, 22], [2, 9]
            ], fechar: true),
            tinta);
        canvas.drawPath(
            caminho([
              [11, 3], [8, 9], [12, 22], [16, 9], [13, 3]
            ]),
            tinta);
        canvas.drawLine(const Offset(2, 9), const Offset(22, 9), tinta);
      case 'estrela':
        final estrela = caminho([
          [12, 2], [15.09, 8.26], [22, 9.27], [17, 14.14], [18.18, 21.02],
          [12, 17.77], [5.82, 21.02], [7, 14.14], [2, 9.27], [8.91, 8.26]
        ], fechar: true);
        if (preenchido) {
          canvas.drawPath(
              estrela,
              Paint()
                ..color = cor.withValues(alpha: .2)
                ..style = PaintingStyle.fill);
        }
        canvas.drawPath(estrela, tinta);
      case 'boia':
        canvas.drawCircle(const Offset(12, 12), 10, tinta);
        canvas.drawCircle(const Offset(12, 12), 4, tinta);
        for (final l in [
          [4.93, 4.93, 9.17, 9.17],
          [14.83, 9.17, 19.07, 4.93],
          [14.83, 14.83, 19.07, 19.07],
          [14.83, 9.17, 18.36, 5.64],
          [4.93, 19.07, 9.17, 14.83],
        ]) {
          canvas.drawLine(Offset(l[0], l[1]), Offset(l[2], l[3]), tinta);
        }
      case 'cadeado':
        canvas.drawRRect(
            RRect.fromRectAndRadius(
                const Rect.fromLTWH(3, 11, 18, 11), const Radius.circular(2)),
            tinta);
        canvas.drawPath(
            Path()
              ..moveTo(7, 11)
              ..lineTo(7, 7)
              ..arcToPoint(const Offset(17, 7),
                  radius: const Radius.circular(5))
              ..lineTo(17, 11),
            tinta);
      case 'info':
        canvas.drawCircle(const Offset(12, 12), 10, tinta);
        canvas.drawLine(const Offset(12, 16), const Offset(12, 12), tinta);
        canvas.drawCircle(
            const Offset(12, 8), 0.5, tinta..style = PaintingStyle.fill);
      case 'sino':
        canvas.drawPath(
            Path()
              ..moveTo(6, 8)
              ..arcToPoint(const Offset(18, 8),
                  radius: const Radius.circular(6))
              ..cubicTo(18, 15, 21, 17, 21, 17)
              ..lineTo(3, 17)
              ..cubicTo(3, 17, 6, 15, 6, 8),
            tinta);
        canvas.drawPath(
            Path()
              ..moveTo(10.3, 21)
              ..arcToPoint(const Offset(13.7, 21),
                  radius: const Radius.circular(1.94)),
            tinta);
      case 'sair':
        canvas.drawPath(
            Path()
              ..moveTo(9, 21)
              ..lineTo(5, 21)
              ..arcToPoint(const Offset(3, 19),
                  radius: const Radius.circular(2))
              ..lineTo(3, 5)
              ..arcToPoint(const Offset(5, 3),
                  radius: const Radius.circular(2))
              ..lineTo(9, 3),
            tinta);
        canvas.drawPath(
            caminho([
              [16, 17], [21, 12], [16, 7]
            ]),
            tinta);
        canvas.drawLine(const Offset(21, 12), const Offset(9, 12), tinta);
      case 'lapis':
        canvas.drawPath(
            caminho([
              [17, 3], [21, 7], [8, 20], [3, 21], [4, 16]
            ], fechar: true),
            tinta);
      case 'baixar':
        // Nuvem Lucide com seta baixando para a bandeja.
        canvas.drawPath(
            Path()
              ..moveTo(6, 18)
              ..arcToPoint(const Offset(4, 14),
                  radius: const Radius.circular(4))
              ..arcToPoint(const Offset(8, 8),
                  radius: const Radius.circular(5))
              ..arcToPoint(const Offset(17, 9),
                  radius: const Radius.circular(5))
              ..arcToPoint(const Offset(18, 18),
                  radius: const Radius.circular(4))
              ..lineTo(6, 18),
            tinta);
        canvas.drawLine(const Offset(12, 11), const Offset(12, 17), tinta);
        canvas.drawPath(
            caminho([
              [8.5, 13.5], [12, 17], [15.5, 13.5]
            ]),
            tinta);
      case 'chevron':
        canvas.drawPath(
            caminho([
              [9, 18], [15, 12], [9, 6]
            ]),
            tinta);
    }
  }

  @override
  bool shouldRepaint(_PintorLucideMenu old) =>
      old.nome != nome || old.cor != cor || old.traco != traco;
}
// Etapa 4: conteudo real do mesmo Supabase da VPS e midias do R2.
