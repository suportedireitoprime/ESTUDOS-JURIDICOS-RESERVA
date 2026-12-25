// GenUI do Professor com A2UI e Firebase AI Logic.
//
// O pacote genui foi descontinuado e substituido por a2ui_core,
// a2ui_flutter e a2ui_agent. Este arquivo usa o substituto atual,
// com catalogo fechado: Column, Row, Card, Text, Divider e Button.
// Nenhuma imagem, video, audio, campo livre ou abertura de URL entra
// pelo modelo. Sem Firebase configurado, sem Remote Config ligado e
// sem toque explicito com confirmacao de quota, nenhuma chamada de
// modelo acontece. Os cards locais abaixo nao gastam quota.
import 'dart:async';

import 'package:a2ui_agent/a2ui_agent.dart';
import 'package:a2ui_core/a2ui_core.dart';
import 'package:a2ui_flutter/a2ui_flutter.dart';
import 'package:a2ui_flutter/basic_catalog.dart';
import 'package:firebase_ai/firebase_ai.dart' hide TextPart;
import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'google_servicos.dart';

const catalogoProfessorGenUiId =
    'https://direitoprime.com.br/catalogos/professor-genui-v1.json';
const superficieProfessorGenUiLocal = 'professor-genui-local';
const chaveLimiteFirebaseAiProfessor = 'firebase_ai_professor_chamadas_dia';

typedef GerarTextoFirebaseAiProfessor = Future<String> Function({
  required String instrucaoSistema,
  required String pedido,
});

/// Catalogo fechado do Professor. So componentes de leitura e botoes
/// de acao conhecida. O modelo nao recebe Image, Video, AudioPlayer,
/// TextField nem funcao openUrl.
CatalogImplementation catalogoProfessorGenUi() {
  final base = BasicComponents.api;
  return CatalogImplementation(
    id: catalogoProfessorGenUiId,
    title: 'Professor GenUI Estudos Juridicos',
    description: 'Cards de estudo do Professor: ideia central, exemplo, pegadinha, questao rapida e proximo passo.',
    protocolVersion: A2uiProtocolVersion.v1_0,
    schemaId: base.schemaId,
    definitions: base.definitions,
    instructions: '''
Use somente Column, Row, Card, Text, Divider e Button.
Monte no maximo 5 cards curtos em portugues simples: Ideia central,
Exemplo pratico, Pegadinha, Questao rapida e Proximo passo.
Botoes so podem usar as acoes questao_rapida, exemplo e proximo_passo.
Nunca invente artigo, sumula, banca, precedente ou numero de lei.
Se nao tiver certeza, escreva que precisa conferir na lei.
''',
    components: [
      BasicComponents.column,
      BasicComponents.row,
      BasicComponents.card,
      BasicComponents.text,
      BasicComponents.divider,
      BasicComponents.button,
    ],
  );
}

String _limparTextoGenUi(String texto, int maximo) {
  final limpo = texto.replaceAll(RegExp(r'\s+'), ' ').trim();
  if (limpo.length <= maximo) return limpo;
  return '${limpo.substring(0, maximo - 1).trim()}…';
}

/// Mensagens A2UI locais, sem modelo e sem quota. Servem como estado
/// inicial honesto e como reserva quando Firebase AI esta desligado.
List<Map<String, Object?>> mensagensLocaisProfessorGenUi({
  required String tema,
  String contexto = '',
}) {
  final temaLimpo = _limparTextoGenUi(
    tema.trim().isEmpty ? 'Tema do Professor' : tema,
    90,
  );
  final contextoLimpo = _limparTextoGenUi(contexto, 420);
  final ideia = contextoLimpo.isEmpty
      ? 'Comece separando a regra, a excecao e a consequencia de $temaLimpo.'
      : contextoLimpo;
  Map<String, Object?> card(
    String id,
    String titulo,
    String texto, {
    String? acao,
    String? rotuloAcao,
  }) {
    return {
      'id': id,
      'component': 'Card',
      'child': '${id}Coluna',
      '_titulo': titulo,
      '_texto': texto,
      if (acao != null) '_acao': acao,
      if (rotuloAcao != null) '_rotuloAcao': rotuloAcao,
    };
  }

  final cards = <Map<String, Object?>>[
    card('cardIdeia', 'Ideia central', ideia),
    card(
      'cardExemplo',
      'Exemplo pratico',
      'Troque os nomes por pessoas comuns e pergunte: quem fez, o que fez, qual regra entra e o que acontece depois.',
      acao: 'exemplo',
      rotuloAcao: 'Ver caminho do exemplo',
    ),
    card(
      'cardPegadinha',
      'Pegadinha',
      'Nao confunda a regra geral com a excecao. Em prova, uma palavra como sempre, nunca ou somente pode mudar a resposta.',
    ),
    card(
      'cardQuestao',
      'Questao rapida',
      'Explique $temaLimpo em uma frase, depois diga uma excecao e uma consequencia.',
      acao: 'questao_rapida',
      rotuloAcao: 'Responder mentalmente',
    ),
    card(
      'cardPasso',
      'Proximo passo',
      'Volte ao texto da lei, marque os verbos principais e compare com uma questao comentada.',
      acao: 'proximo_passo',
      rotuloAcao: 'Marcar caminho',
    ),
  ];

  final componentes = <Map<String, Object?>>[
    {
      'id': 'root',
      'component': 'Column',
      'children': [for (final c in cards) c['id']],
    },
  ];
  for (final c in cards) {
    final id = c['id']! as String;
    final filhos = <String>['${id}Titulo', '${id}Texto'];
    if (c['_acao'] != null) filhos.add('${id}Botao');
    componentes.addAll([
      {'id': id, 'component': 'Card', 'child': '${id}Coluna'},
      {'id': '${id}Coluna', 'component': 'Column', 'children': filhos},
      {
        'id': '${id}Titulo',
        'component': 'Text',
        'text': '## ${c['_titulo']}',
        'variant': 'body',
      },
      {'id': '${id}Texto', 'component': 'Text', 'text': c['_texto']},
      if (c['_acao'] != null) ...[
        {
          'id': '${id}Botao',
          'component': 'Button',
          'child': '${id}BotaoTexto',
          'action': {
            'event': {'name': c['_acao']},
          },
        },
        {
          'id': '${id}BotaoTexto',
          'component': 'Text',
          'text': c['_rotuloAcao'],
        },
      ],
    ]);
  }

  return [
    {
      'version': '1.0',
      'createSurface': {
        'surfaceId': superficieProfessorGenUiLocal,
        'catalogId': catalogoProfessorGenUiId,
      },
    },
    {
      'version': '1.0',
      'updateComponents': {
        'surfaceId': superficieProfessorGenUiLocal,
        'components': componentes,
      },
    },
  ];
}

/// Motivo de bloqueio do Firebase AI. Vazio significa liberado para
/// pedir confirmacao. A chamada real ainda exige confirmacao na tela.
String bloqueioFirebaseAiProfessor({
  required bool funcaoAtiva,
  required bool firebasePronto,
  required String modelo,
  required int chamadasHoje,
  required int limiteDia,
}) {
  if (!funcaoAtiva) {
    return 'Firebase AI desligado no Remote Config. Padrao seguro: desligado para nao gastar quota.';
  }
  if (!firebasePronto) {
    return 'Firebase ainda nao configurado nesta build. Falta google-services.json no Android ou GoogleService-Info.plist no iOS.';
  }
  if (modelo.trim().isEmpty) {
    return 'Modelo Firebase AI nao definido no Remote Config. Defina firebase_ai_modelo_professor com o modelo vigente.';
  }
  if (limiteDia <= 0) {
    return 'Limite diario do Firebase AI zerado no Remote Config.';
  }
  if (chamadasHoje >= limiteDia) {
    return 'Limite diario local atingido: $chamadasHoje de $limiteDia chamadas hoje neste aparelho.';
  }
  return '';
}

Future<int> chamadasFirebaseAiProfessorHoje([DateTime? agora]) async {
  final prefs = await SharedPreferences.getInstance();
  final dia = _diaChave(agora ?? DateTime.now());
  if (prefs.getString('${chaveLimiteFirebaseAiProfessor}_dia') != dia) {
    return 0;
  }
  return prefs.getInt(chaveLimiteFirebaseAiProfessor) ?? 0;
}

Future<void> registrarChamadaFirebaseAiProfessor([DateTime? agora]) async {
  final prefs = await SharedPreferences.getInstance();
  final dia = _diaChave(agora ?? DateTime.now());
  final atual = await chamadasFirebaseAiProfessorHoje(agora);
  await prefs.setString('${chaveLimiteFirebaseAiProfessor}_dia', dia);
  await prefs.setInt(chaveLimiteFirebaseAiProfessor, atual + 1);
}

String _diaChave(DateTime data) =>
    '${data.year}-${data.month.toString().padLeft(2, '0')}-${data.day.toString().padLeft(2, '0')}';

/// Painel GenUI do Professor. Abre com cards locais e so chama o
/// Firebase AI depois de toque, bloqueio livre e confirmacao.
class PainelProfessorGenUi extends StatefulWidget {
  const PainelProfessorGenUi({
    super.key,
    required this.temaInicial,
    this.contextoInicial = '',
    this.gerarTextoTeste,
    this.funcaoAtivaTeste,
    this.firebaseProntoTeste,
    this.modeloTeste,
    this.limiteDiaTeste,
  });

  final String temaInicial;
  final String contextoInicial;

  /// Injecao so para teste automatizado. Producao usa Firebase AI.
  final GerarTextoFirebaseAiProfessor? gerarTextoTeste;
  final bool? funcaoAtivaTeste;
  final bool? firebaseProntoTeste;
  final String? modeloTeste;
  final int? limiteDiaTeste;

  @override
  State<PainelProfessorGenUi> createState() => _PainelProfessorGenUiState();
}

class _PainelProfessorGenUiState extends State<PainelProfessorGenUi> {
  late final CatalogImplementation _catalogo;
  late final MessageProcessor<ComponentImplementation> _processor;
  late final A2uiRequestProcessor _agente;
  final _superficies = <SurfaceModel<ComponentImplementation>>[];
  late final TextEditingController _tema;
  String _aviso =
      'Cards locais prontos. Nenhuma quota foi gasta para montar esta tela.';
  bool _gerando = false;
  int _chamadasHoje = 0;

  @override
  void initState() {
    super.initState();
    _tema = TextEditingController(text: widget.temaInicial);
    _catalogo = catalogoProfessorGenUi();
    _processor = MessageProcessor<ComponentImplementation>(
      catalogs: [_catalogo],
      defaultVersion: A2uiProtocolVersion.v1_0,
      validationConfig: ValidationConfig.relaxed,
    );
    _agente =
        A2uiGenerator(
          catalogs: [CatalogConfig(_catalogo)],
          inferenceFormatFactory: const DirectJsonFormatFactory(
            progressiveKeys: {'text', 'label'},
          ),
        ).createProcessor(
          A2uiRendererCapabilities.forCatalogIds([
            catalogoProfessorGenUiId,
          ], version: A2uiProtocolVersion.v1_0),
        );
    _processor.model.onSurfaceCreated.subscribe((superficie) {
      if (!mounted) return;
      setState(() {
        _superficies.removeWhere((s) => s.id == superficie.id);
        _superficies.add(superficie);
      });
    });
    _processor.model.onSurfaceDeleted.subscribe((id) {
      if (!mounted) return;
      setState(() => _superficies.removeWhere((s) => s.id == id));
    });
    _processor.model.onAction.subscribe(_aoAgir);
    _processor.processMessages(
      mensagensLocaisProfessorGenUi(
        tema: widget.temaInicial,
        contexto: widget.contextoInicial,
      ),
    );
    unawaited(_carregarLimite());
  }

  @override
  void dispose() {
    _tema.dispose();
    _processor.dispose();
    super.dispose();
  }

  Future<void> _carregarLimite() async {
    final chamadas = await chamadasFirebaseAiProfessorHoje();
    if (mounted) setState(() => _chamadasHoje = chamadas);
  }

  void _aoAgir(dynamic acao) {
    final nome = acao.name?.toString() ?? '';
    final texto = switch (nome) {
      'questao_rapida' => 'Responda em voz alta: regra, excecao e consequencia. Se travar em uma parte, volte ao card Ideia central.',
      'exemplo' => 'Monte assim: pessoa, conduta, regra aplicavel, excecao possivel e consequencia.',
      'proximo_passo' => 'Proximo passo marcado: reler a lei, sublinhar verbos e fazer uma questao comentada.',
      _ => 'Acao recebida dos cards: $nome.',
    };
    if (mounted) setState(() => _aviso = texto);
  }

  ConfigGoogleEstudos get _config => ServicosGoogleEstudos.config.value;

  String get _bloqueio => bloqueioFirebaseAiProfessor(
    funcaoAtiva:
        widget.funcaoAtivaTeste ?? _config.funcaoAtiva('firebase_ai_professor'),
    firebasePronto:
        widget.firebaseProntoTeste ?? ServicosGoogleEstudos.firebasePronto,
    modelo: widget.modeloTeste ?? _config.modeloFirebaseAiProfessor,
    chamadasHoje: _chamadasHoje,
    limiteDia: widget.limiteDiaTeste ?? _config.limiteFirebaseAiProfessorDia,
  );

  Future<void> _gerarComFirebaseAi() async {
    if (_gerando) return;
    final bloqueio = _bloqueio;
    if (bloqueio.isNotEmpty) {
      setState(() => _aviso = bloqueio);
      return;
    }
    final modelo = (widget.modeloTeste ?? _config.modeloFirebaseAiProfessor)
        .trim();
    final limite =
        widget.limiteDiaTeste ?? _config.limiteFirebaseAiProfessorDia;
    final confirmou = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Gerar cards com Firebase AI?'),
        content: Text(
          'Isso chama o modelo $modelo pelo Firebase AI Logic e pode gastar quota ou custo do projeto Google. '
          'Limite local: $_chamadasHoje de $limite chamadas hoje neste aparelho. '
          'Os cards locais continuam disponiveis sem gastar quota.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Gerar e gastar quota'),
          ),
        ],
      ),
    );
    if (confirmou != true || !mounted) return;

    setState(() {
      _gerando = true;
      _aviso = 'Chamando Firebase AI com confirmacao. Aguarde os cards.';
    });
    try {
      final instrucao =
          '''
Você é o Professor Jurídico do Estudos Jurídicos. Responda em português simples, com acentuação completa e correta em todas as palavras, nunca sem acentos.
${_agente.promptSnippet}
Crie uma superficie A2UI nova com surfaceId professor-genui-ia e catalogId $catalogoProfessorGenUiId.
Use no máximo 5 cards curtos. Não invente artigo, súmula, banca, precedente ou número de lei.
''';
      final pedido =
          'Tema: ${_tema.text.trim()}\nContexto da conversa: ${_limparTextoGenUi(widget.contextoInicial, 900)}';
      final gerar = widget.gerarTextoTeste ?? _gerarTextoReal;
      final resposta = await gerar(instrucaoSistema: instrucao, pedido: pedido);
      if (widget.gerarTextoTeste == null) {
        await registrarChamadaFirebaseAiProfessor();
        await _carregarLimite();
      }
      final partes = _agente.parseResponse(resposta);
      var superficies = 0;
      final textos = <String>[];
      for (final parte in partes) {
        switch (parte) {
          case TextPart(:final String text):
            if (text.trim().isNotEmpty) textos.add(text.trim());
          case A2uiPart(:final List<AgentToRendererMessage> a2ui):
            for (final mensagem in a2ui) {
              _processor.processMessages(
                AgentToRendererMessagePayload.of(mensagem),
              );
              superficies++;
            }
        }
      }
      if (!mounted) return;
      setState(() {
        _aviso = superficies == 0
            ? 'O modelo respondeu sem cards A2UI validos. Mantive os cards locais. ${textos.join(' ')}'
            : 'Cards gerados pelo Firebase AI e renderizados pelo A2UI. Confira o conteudo na lei antes de confiar.';
      });
    } catch (erro) {
      if (!mounted) return;
      setState(() {
        _aviso =
            'Erro detalhado no Firebase AI: $erro. Nenhum card local foi apagado. Confira Firebase, App Check, modelo no Remote Config e quota do projeto.';
      });
    } finally {
      if (mounted) setState(() => _gerando = false);
    }
  }

  Future<String> _gerarTextoReal({
    required String instrucaoSistema,
    required String pedido,
  }) async {
    final modeloNome = _config.modeloFirebaseAiProfessor.trim();
    await FirebaseAppCheck.instance.activate(
      providerAndroid: kDebugMode
          ? const AndroidDebugProvider()
          : const AndroidPlayIntegrityProvider(),
      providerApple: kDebugMode
          ? const AppleDebugProvider()
          : const AppleDeviceCheckProvider(),
    );
    final token = await FirebaseAppCheck.instance.getToken();
    if (token == null || token.isEmpty) {
      throw StateError(
        'App Check nao entregou token. Configure Play Integrity, DeviceCheck ou reCAPTCHA web e registre o aplicativo no Firebase.',
      );
    }
    final modelo = FirebaseAI.googleAI(useLimitedUseAppCheckTokens: true)
        .generativeModel(
          model: modeloNome,
          systemInstruction: Content.system(instrucaoSistema),
          generationConfig: GenerationConfig(
            maxOutputTokens: 1400,
            temperature: .35,
          ),
        );
    final resposta = await modelo
        .generateContent([Content.text(pedido)])
        .timeout(const Duration(seconds: 45));
    final texto = resposta.text?.trim() ?? '';
    if (texto.isEmpty) {
      throw StateError(
        'Firebase AI respondeu vazio para o modelo $modeloNome.',
      );
    }
    return texto;
  }

  @override
  Widget build(BuildContext context) {
    final bloqueio = _bloqueio;
    return Material(
      color: const Color(0xFF181819),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  const Icon(
                    Icons.auto_awesome_outlined,
                    color: Color(0xFFE61942),
                  ),
                  const SizedBox(width: 8),
                  const Expanded(
                    child: Text(
                      'Cards do Professor',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Fechar cards',
                    onPressed: () => Navigator.maybePop(context),
                    icon: const Icon(Icons.close, color: Colors.white),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              const Text(
                'GenUI com A2UI: a interface vem em cards seguros do aplicativo. Firebase AI e opcional, desligado por padrao e so chama com confirmacao de quota.',
                style: TextStyle(color: Color(0xFFA1A1AA), height: 1.35),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _tema,
                style: const TextStyle(color: Colors.white),
                decoration: const InputDecoration(
                  labelText: 'Tema dos cards',
                  labelStyle: TextStyle(color: Color(0xFFA1A1AA)),
                  filled: true,
                  fillColor: Color(0xFF2E3036),
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 10),
              FilledButton.icon(
                onPressed: _gerando ? null : _gerarComFirebaseAi,
                icon: _gerando
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.psychology_outlined),
                label: Text(
                  _gerando
                      ? 'Gerando cards'
                      : 'Gerar com Firebase AI, com aviso de quota',
                ),
              ),
              const SizedBox(height: 8),
              Text(
                bloqueio.isEmpty
                    ? 'Firebase AI liberado pelo Remote Config. A chamada ainda pede confirmacao.'
                    : bloqueio,
                style: const TextStyle(
                  color: Color(0xFFFBBF24),
                  fontSize: 12,
                  height: 1.35,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                _aviso,
                style: const TextStyle(
                  color: Color(0xFFE4E4E7),
                  fontSize: 12.5,
                  height: 1.35,
                ),
              ),
              const SizedBox(height: 14),
              Theme(
                data: Theme.of(context).copyWith(
                  brightness: Brightness.dark,
                  cardTheme: const CardThemeData(
                    color: Color(0xFF2E3036),
                    margin: EdgeInsets.only(bottom: 10),
                  ),
                  textTheme: Theme.of(context).textTheme.apply(
                    bodyColor: Colors.white,
                    displayColor: Colors.white,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (final superficie in _superficies)
                      A2uiSurface(
                        key: ObjectKey(superficie),
                        surface: superficie,
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Abre o painel GenUI como folha inferior, sem substituir a conversa
/// ao vivo do Professor.
Future<void> abrirPainelProfessorGenUi(
  BuildContext context, {
  required String tema,
  String contexto = '',
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: const Color(0xFF181819),
    builder: (_) => FractionallySizedBox(
      heightFactor: .92,
      child: PainelProfessorGenUi(temaInicial: tema, contextoInicial: contexto),
    ),
  );
}
