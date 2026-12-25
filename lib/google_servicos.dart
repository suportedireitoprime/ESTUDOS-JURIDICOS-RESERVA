import 'registro_erros.dart';
import 'tema_estudos.dart' show leadingBotaoVoltarEstudos, larguraLeadingBotaoVoltarEstudos;
import 'dart:async';
import 'dart:convert';
import 'dart:ui' as ui;
import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:firebase_remote_config/firebase_remote_config.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:http/http.dart' as http;
import 'package:in_app_review_pro/in_app_review_pro.dart';
import 'package:in_app_update/in_app_update.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';
import 'auth_config.dart';
import 'fase2_conta_local.dart';
import 'inicializacao.dart';
import 'google_leitura.dart';
import 'google_lugares.dart';
import 'google_servicos_base.dart';
export 'google_servicos_base.dart';

class TelaFuncaoDesligadaGoogle extends StatelessWidget {
  const TelaFuncaoDesligadaGoogle({super.key, required this.nome});
  final String nome;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: fundoGoogleEstudos,
      appBar: AppBar(
        leadingWidth: Navigator.canPop(context) ? larguraLeadingBotaoVoltarEstudos : null,
        leading: Navigator.canPop(context)
            ? leadingBotaoVoltarEstudos(
                onPressed: () => Navigator.maybePop(context))
            : null,
        backgroundColor: fundoGoogleEstudos,
        foregroundColor: Colors.white,
        title: Text(nome),
      ),
      body: const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text(
            'Esta função está temporariamente desligada para manutenção. '
            'As outras partes do aplicativo continuam liberadas.',
            textAlign: TextAlign.center,
            style: TextStyle(color: mutedGoogleEstudos, fontSize: 16),
          ),
        ),
      ),
    );
  }
}

Widget _cartaoGoogle({
  required IconData icone,
  required String titulo,
  required String texto,
  required VoidCallback onTap,
}) {
  return Semantics(
    button: true,
    label: '$titulo. $texto',
    child: Material(
      color: cardGoogleEstudos,
      shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: bordaGoogleEstudos)),
      child: ListTile(
        minTileHeight: 76,
        leading: Icon(icone, color: vermelhoGoogleEstudos, size: 30),
        title: Text(titulo,
            style: const TextStyle(
                color: Colors.white, fontWeight: FontWeight.w400)),
        subtitle: Text(texto, style: const TextStyle(color: mutedGoogleEstudos)),
        trailing: const Icon(Icons.chevron_right, color: mutedGoogleEstudos),
        onTap: onTap,
      ),
    ),
  );
}

Future<void> _avisar(BuildContext context, Future<String> acao) async {
  String mensagem;
  try {
    mensagem = await acao;
  } catch (e) {
    mensagem = 'Não foi possível concluir agora. $e';
  }
  if (!context.mounted) return;
  ScaffoldMessenger.of(context)
      .showSnackBar(SnackBar(content: Text(mensagem)));
}

/// Central das funcoes Google para a pessoa: Lugares, foto, Drive,
/// voz, compartilhamento, avaliacao e acessibilidade.
class TelaGoogleEstudos extends StatelessWidget {
  const TelaGoogleEstudos({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: fundoGoogleEstudos,
      appBar: AppBar(
        leadingWidth: Navigator.canPop(context) ? larguraLeadingBotaoVoltarEstudos : null,
        leading: Navigator.canPop(context)
            ? leadingBotaoVoltarEstudos(
                onPressed: () => Navigator.maybePop(context))
            : null,
        backgroundColor: fundoGoogleEstudos,
        foregroundColor: Colors.white,
        title: const Text('Google e acessibilidade'),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 40),
            children: [
              const Text('Recursos do aparelho e da sua conta Google',
                  style: TextStyle(color: mutedGoogleEstudos, fontSize: 15)),
              const SizedBox(height: 16),
              _cartaoGoogle(
                icone: Icons.place_outlined,
                titulo: 'Fóruns, bibliotecas e delegacias perto',
                texto: 'Encontre lugares jurídicos perto de você no Maps.',
                onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) => const TelaLugaresPertoEstudos())),
              ),
              const SizedBox(height: 12),
              _cartaoGoogle(
                icone: Icons.document_scanner_outlined,
                titulo: 'Ler foto e traduzir',
                texto: 'Texto de documento ou livro, tradução, voz e leitura.',
                onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) => const TelaLerFotoEstudos())),
              ),
              const SizedBox(height: 12),
              _cartaoGoogle(
                icone: Icons.cloud_upload_outlined,
                titulo: 'Salvar backup no Google Drive',
                texto: 'Progresso, grifos e favoritos em arquivo do app no Drive.',
                onTap: () => _avisar(context, BackupDriveEstudos.salvar()),
              ),
              const SizedBox(height: 12),
              _cartaoGoogle(
                icone: Icons.cloud_download_outlined,
                titulo: 'Restaurar backup do Drive',
                texto: 'Traga progresso, grifos e favoritos deste Drive.',
                onTap: () => _avisar(context, BackupDriveEstudos.restaurar()),
              ),
              const SizedBox(height: 12),
              _cartaoGoogle(
                icone: Icons.share_outlined,
                titulo: 'Compartilhar o aplicativo',
                texto: 'Envie o link do Estudos Jurídicos para quem estuda.',
                onTap: () => ServicosGoogleEstudos.compartilhar(
                    'Estude Direito com leis, questões, flashcards e aulas: $urlPublicaEstudos'),
              ),
              const SizedBox(height: 12),
              _cartaoGoogle(
                icone: Icons.star_outline,
                titulo: 'Avaliar o aplicativo',
                texto: 'Sua avaliação ajuda outros estudantes. Sem recompensa.',
                onTap: ServicosGoogleEstudos.abrirLojaParaAvaliar,
              ),
              const SizedBox(height: 24),
              const Text('Acessibilidade',
                  style: TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
              ValueListenableBuilder<double>(
                valueListenable: ServicosGoogleEstudos.fonteEscala,
                builder: (context, escala, _) => Column(children: [
                  Row(children: [
                    const Expanded(
                        child: Text('Tamanho da fonte',
                            style: TextStyle(color: Colors.white))),
                    Text('${(escala * 100).round()}%',
                        style: const TextStyle(color: mutedGoogleEstudos)),
                  ]),
                  Slider(
                    value: escala,
                    min: .9,
                    max: 1.3,
                    divisions: 8,
                    activeColor: vermelhoGoogleEstudos,
                    label: '${(escala * 100).round()}%',
                    onChanged: (v) {
                      ServicosGoogleEstudos.fonteEscala.value = v;
                      unawaited(ServicosGoogleEstudos.salvarAcessibilidade());
                    },
                  ),
                ]),
              ),
              ValueListenableBuilder<bool>(
                valueListenable: ServicosGoogleEstudos.reduzirMovimento,
                builder: (context, valor, _) => SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Reduzir movimento',
                      style: TextStyle(color: Colors.white)),
                  subtitle: const Text(
                      'Diminui animações e transições do aplicativo.',
                      style: TextStyle(color: mutedGoogleEstudos)),
                  value: valor,
                  activeThumbColor: vermelhoGoogleEstudos,
                  onChanged: (v) {
                    ServicosGoogleEstudos.reduzirMovimento.value = v;
                    unawaited(ServicosGoogleEstudos.salvarAcessibilidade());
                  },
                ),
              ),
              ValueListenableBuilder<bool>(
                valueListenable: ServicosGoogleEstudos.textoNegrito,
                builder: (context, valor, _) => SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Texto em negrito',
                      style: TextStyle(color: Colors.white)),
                  subtitle: const Text('Deixa a leitura mais forte.',
                      style: TextStyle(color: mutedGoogleEstudos)),
                  value: valor,
                  activeThumbColor: vermelhoGoogleEstudos,
                  onChanged: (v) {
                    ServicosGoogleEstudos.textoNegrito.value = v;
                    unawaited(ServicosGoogleEstudos.salvarAcessibilidade());
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Admin Google: Analytics, Crashlytics, Remote Config, push,
/// atualizacao e avaliacao, com estado honesto da configuracao.
class TelaAdminGoogleEstudos extends StatefulWidget {
  const TelaAdminGoogleEstudos({super.key});

  @override
  State<TelaAdminGoogleEstudos> createState() =>
      _TelaAdminGoogleEstudosState();
}

class _TelaAdminGoogleEstudosState extends State<TelaAdminGoogleEstudos> {
  String _versao = '';
  int _entradas = 0;

  @override
  void initState() {
    super.initState();
    unawaited(_carregar());
  }

  Future<void> _carregar() async {
    await ServicosGoogleEstudos.iniciar();
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      _entradas = prefs.getInt('google_entradas_app') ?? 0;
    });
    _versao = await ServicosGoogleEstudos.versaoAtual();
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: fundoGoogleEstudos,
      appBar: AppBar(
        leadingWidth: Navigator.canPop(context) ? larguraLeadingBotaoVoltarEstudos : null,
        leading: Navigator.canPop(context)
            ? leadingBotaoVoltarEstudos(
                onPressed: () => Navigator.maybePop(context))
            : null,
        backgroundColor: fundoGoogleEstudos,
        foregroundColor: Colors.white,
        title: const Text('Admin Google e Firebase'),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
          child: ValueListenableBuilder<ConfigGoogleEstudos>(
            valueListenable: ServicosGoogleEstudos.config,
            builder: (context, config, _) => ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 40),
              children: [
                _linhaAdmin('Firebase', ServicosGoogleEstudos.estadoFirebase),
                _linhaAdmin('Push', ServicosGoogleEstudos.estadoPush),
                _linhaAdmin('Versão instalada', _versao),
                _linhaAdmin('Entradas neste aparelho', '$_entradas'),
                _linhaAdmin('Versão mínima remota', config.versaoMinima),
                _linhaAdmin('Versão mais nova remota', config.versaoMaisNova),
                _linhaAdmin('Atualização obrigatória',
                    config.atualizacaoObrigatoria ? 'Ligada' : 'Desligada'),
                _linhaAdmin(
                    'Manutenção', config.manutencao ? 'Ligada' : 'Desligada'),
                const SizedBox(height: 16),
                const Text('Funções pelo Remote Config',
                    style: TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.w700)),
                const SizedBox(height: 8),
                for (final nome in funcoesRemotasGoogle)
                  _linhaAdmin('funcao_$nome',
                      config.funcaoAtiva(nome) ? 'Ligada' : 'Desligada'),
                _linhaAdmin(
                    'firebase_ai_modelo_professor',
                    config.modeloFirebaseAiProfessor.isEmpty
                        ? 'Nao definido, sem chamada e sem quota'
                        : config.modeloFirebaseAiProfessor),
                _linhaAdmin('firebase_ai_limite_dia_professor',
                    '${config.limiteFirebaseAiProfessorDia} por dia neste aparelho'),
                const SizedBox(height: 20),
                FilledButton.icon(
                  onPressed: () async {
                    await ServicosGoogleEstudos.recarregarRemoteConfig();
                    await _carregar();
                  },
                  icon: const Icon(Icons.refresh),
                  label: const Text('Recarregar Remote Config'),
                ),
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  onPressed: () => _avisar(
                      context,
                      ServicosGoogleEstudos.registrarEvento(
                              'admin_teste_analytics')
                          .then((_) => 'Evento de teste enviado ao Analytics.')),
                  icon: const Icon(Icons.analytics_outlined),
                  label: const Text('Enviar evento de teste ao Analytics'),
                ),
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  onPressed: () => _avisar(
                      context,
                      ServicosGoogleEstudos.registrarErroNaoFatal(
                              StateError('Teste admin Crashlytics'),
                              StackTrace.current)
                          .then((_) =>
                              'Erro de teste não fatal enviado ao Crashlytics.')),
                  icon: const Icon(Icons.bug_report_outlined),
                  label: const Text('Enviar erro de teste ao Crashlytics'),
                ),
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  onPressed: () => launchUrl(
                      Uri.parse('https://console.firebase.google.com'),
                      mode: LaunchMode.externalApplication),
                  icon: const Icon(Icons.open_in_new),
                  label: const Text('Abrir console do Firebase'),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Para ligar de verdade: google-services.json no Android, '
                  'GoogleService-Info.plist no iOS, parâmetros versao_minima, '
                  'versao_mais_nova, atualizacao_obrigatoria, manutencao e '
                  'funcao_nome no Remote Config. Assinatura continua no Asaas, '
                  'sem Play Billing.',
                  style: TextStyle(color: mutedGoogleEstudos),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _linhaAdmin(String rotulo, String valor) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Expanded(
            child: Text(rotulo, style: const TextStyle(color: mutedGoogleEstudos))),
        const SizedBox(width: 16),
        Flexible(
          child: Text(valor.isEmpty ? '—' : valor,
              textAlign: TextAlign.end,
              style: const TextStyle(
                  color: Colors.white, fontWeight: FontWeight.w400)),
        ),
      ]),
    );
  }
}
