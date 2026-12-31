// Onboarding Jornada Visual, tipo recomendado entre os 3 tipos do
// artefato aprovado por Wesley em 2026-12-24, regra 612. Historia
// visual, triagem de nome, perfil, dor, objetivo, dificuldade,
// rotina e faixa, resumo da jornada, valor com precos da fonte unica
// e teste gratuito de 3 dias ativado no servidor, nunca so no aparelho.
// Portao, notificacoes e nova senha seguem o comportamento ja provado.
import 'registro_erros.dart';
import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'acesso_teste_estudos.dart';
import 'auth_config.dart';
import 'conta_servicos.dart' show LembreteService, PushService;
import 'conta_comum.dart'
    show ehEmailAdminVacatio, planoPerfilPremiumVacatio, valorPremiumVacatio;
import 'triagem_resumo_inicio.dart';
import 'rotas_deferred.dart' show TelaLandingPageEstudos;
import 'login.dart';
import 'precos_planos_estudos.dart';

const _ink = Color(0xFFEFECE4);
const _mut = Color(0xFF9C968A);
const _line = Color(0xFF2B2B31);
const _gold = Color(0xFFD9A82E);
const _paper = Color(0xFF181819);
const _superficie = Color(0xFF2E3036);
const _primaria = Color(0xFFE61942);

/// Resultado da triagem Jornada Visual.
class ResultadoTriagemVacatio {
  const ResultadoTriagemVacatio({
    required this.persona,
    required this.categoria,
    required this.genero,
    required this.personaLabel,
    required this.faixa,
    required this.nome,
    required this.dorId,
    required this.dorLabel,
    required this.dorSolucao,
    this.objetivoId,
    this.objetivoLabel,
    this.dificuldadeId,
    this.dificuldadeLabel,
    this.rotinaId,
    this.rotinaLabel,
    this.planoInteresse = 'anual',
    this.iniciarTrial = false,
  });

  final String persona;
  final String categoria;
  final String genero;
  final String? personaLabel;
  final String? faixa;
  final String nome;
  final String? dorId;
  final String? dorLabel;
  final String? dorSolucao;
  final String? objetivoId;
  final String? objetivoLabel;
  final String? dificuldadeId;
  final String? dificuldadeLabel;
  final String? rotinaId;
  final String? rotinaLabel;
  final String planoInteresse;
  final bool iniciarTrial;

  /// Payload de profiles. A gravacao principal e a RPC do servidor,
  /// este mapa fica como reserva se a RPC nao responder.
  Map<String, dynamic> payloadPerfil(DateTime agora) => {
        'status_perfil': persona,
        'categoria_perfil': categoria,
        'genero_perfil': genero,
        if (faixa != null) 'faixa_etaria': faixa,
        if (nome.isNotEmpty) 'display_name': nome,
        // Reserva nunca apaga o que ja existe: campo sem resposta
        // nao entra no update, em vez de gravar nulo ou lista vazia
        // por cima de whatsapp, areas e interesses ja salvos.
        if (dificuldadeId != null && dificuldadeId != 'nao_sei')
          'areas_interesse': [dificuldadeId!],
        if (dorId != null) 'interesses': [dorId],
        'desktop_onboarding_done_at': agora.toUtc().toIso8601String(),
        'onboarding_tipo': 'jornada_visual',
        if (objetivoId != null) 'objetivo_perfil': objetivoId,
        if (dificuldadeId != null) 'dificuldade_perfil': dificuldadeId,
        if (rotinaId != null) 'rotina_perfil': rotinaId,
        'plano_interesse': planoInteresse,
      };

  /// Payload de triagem_respostas, reserva sem RPC.
  Map<String, dynamic> payloadTriagem(String userId) => {
        'user_id': userId,
        'nome': nome.isEmpty ? null : nome,
        'categoria': categoria,
        'genero': genero,
        'persona_label': personaLabel,
        'faixa_etaria': faixa,
        'dor_id': dorId,
        'dor_label': dorLabel,
        'dor_solucao': dorSolucao,
        'interesses': dorId != null ? [dorId] : <String>[],
        'areas_interesse':
            dificuldadeId == null || dificuldadeId == 'nao_sei'
                ? <String>[]
                : [dificuldadeId!],
        'onboarding_tipo': 'jornada_visual',
        'objetivo_id': objetivoId,
        'objetivo_label': objetivoLabel,
        'dificuldade_id': dificuldadeId,
        'dificuldade_label': dificuldadeLabel,
        'rotina_id': rotinaId,
        'rotina_label': rotinaLabel,
        'plano_interesse': planoInteresse,
        'trial_solicitado': iniciarTrial,
      };

  /// Dados validados de novo no servidor pela RPC idempotente.
  /// Rotulo nenhum do cliente manda no banco, o servidor deriva.
  Map<String, dynamic> payloadRpc() => {
        'nome': nome,
        'categoria': categoria,
        'genero': genero,
        'faixa_etaria': faixa,
        'dor_id': dorId,
        'objetivo_id': objetivoId,
        'dificuldade_id': dificuldadeId,
        'rotina_id': rotinaId,
        'plano_interesse': planoInteresse,
      };
}

/// Prova gravada na propria conta, nos metadados do usuario do
/// Supabase. Vale em qualquer aparelho, mesmo se a tabela de triagem
/// ou alguma coluna do perfil nao existir no banco novo.
bool triagemConcluidaNosMetadados(Map<String, dynamic>? metadados) {
  if (metadados == null) return false;
  if (metadados['triagem_concluida'] == true ||
      metadados['onboarding_completed'] == true) {
    return true;
  }
  final quando = metadados['onboarding_completed_at']?.toString().trim();
  return quando != null && quando.isNotEmpty;
}

/// Perfil so prova triagem com campo que a triagem realmente grava.
/// Nome sozinho nao prova, porque o Google ja entrega o nome no login.
bool perfilProvaTriagem(Map<String, dynamic>? perfil) {
  if (perfil == null) return false;
  bool preenchido(String chave) {
    final valor = perfil[chave];
    if (valor is List) return valor.isNotEmpty;
    return valor != null && valor.toString().trim().isNotEmpty;
  }

  return preenchido('desktop_onboarding_done_at') ||
      preenchido('onboarding_completed_at') ||
      preenchido('onboarding_tipo') ||
      preenchido('status_perfil') ||
      preenchido('categoria_perfil') ||
      preenchido('genero_perfil') ||
      preenchido('faixa_etaria') ||
      preenchido('objetivo_perfil') ||
      preenchido('dificuldade_perfil') ||
      preenchido('rotina_perfil') ||
      preenchido('interesses');
}

/// O sinal de cadastro guarda o instante em que foi criado e expira.
/// O valor antigo '1', sem instante, era o defeito: ficava gravado para
/// sempre, fazia o portao ignorar a conclusao salva no aparelho e, se a
/// leitura do banco falhasse, a triagem voltava a cada login.
bool sinalCadastroRecente(String? valor, DateTime agora) {
  final bruto = valor?.trim();
  if (bruto == null || bruto.isEmpty || bruto == '1') return false;
  final millis = int.tryParse(bruto);
  final criado = millis != null
      ? DateTime.fromMillisecondsSinceEpoch(millis)
      : DateTime.tryParse(bruto);
  if (criado == null) return false;
  final idade = agora.difference(criado);
  return !idade.isNegative && idade <= const Duration(hours: 2);
}

/// Quem ja concluiu nunca repete: vale a conclusao salva no aparelho,
/// a prova na conta, o perfil, a resposta da triagem ou ser admin.
/// Sinal de cadastro nenhum derruba uma conclusao ja gravada.
/// Conta antiga sem prova gravada tambem nao repete, regra 627: a
/// triagem dela pode ter sido feita em versao anterior sem registro
/// neste banco, caso do admin em 2026-12-25, conta de 174 dias sem
/// nenhum campo de triagem. Triagem e so para conta recem-criada.
bool precisaOnboardingVacatio({
  required bool cacheConcluido,
  required bool recemCadastrado,
  required bool temPerfil,
  required bool temTriagem,
  bool admin = false,
  bool metadadosConta = false,
  bool contaNova = false,
}) {
  if (cacheConcluido || admin || metadadosConta) return false;
  if (temPerfil || temTriagem) return false;
  return recemCadastrado || contaNova;
}

const doresTriagemVacatio = <(String, String, String, String)>[
  (
    'desatualizada',
    'Leis desatualizadas',
    'Nunca sei se estou lendo a versão vigente',
    'Suas leis ficam sempre na versão vigente, e o Radar avisa a cada mudança.'
  ),
  (
    'dificil',
    'Lei difícil de entender',
    'O texto é seco e cheio de juridiquês',
    'Cada artigo vem explicado em linguagem simples, com exemplo prático.'
  ),
  (
    'jurisprudencia',
    'Achar jurisprudência demora',
    'Perco tempo caçando decisão e súmula',
    'Súmulas e decisões aparecem ligadas ao artigo, sem caçar em mil sites.'
  ),
  (
    'espalhado',
    'Material espalhado',
    'Lei, livro e resumo cada um num lugar',
    'Lei, explicação, áudio, livros e questões, tudo num só lugar.'
  ),
  (
    'comecar',
    'Não sei por onde começar',
    'Muita legislação e pouca direção',
    'Você recebe trilhas por área, na ordem certa para estudar.'
  ),
];

const momentosTriagemVacatio =
    <(String, String, String, String?, String?)>[
  ('faculdade', 'Faculdade', 'Do 1º ao 6º semestre (Estudante)', null, null),
  ('faculdade-oab', 'OAB', 'Do 7º semestre até o exame da Ordem', null,
      null),
  (
    'concurso',
    'Concurseiro',
    'Magistratura, MP, Delegado e carreiras',
    'Concurseiro',
    'Concurseira'
  ),
  ('advogado', 'Advogado', 'Já atuo na prática jurídica', 'Advogado',
      'Advogada'),
  ('professor', 'Professor', 'Ensino jurídico, faculdade e cursos', 'Professor',
      'Professora'),
];

const objetivosTriagemVacatio = <(String, String, String)>[
  ('aprovacao', 'Passar na prova', 'Chegar pronto para a OAB ou o concurso'),
  ('base', 'Construir a base', 'Entender a matéria desde o começo'),
  ('fixacao', 'Revisar e fixar', 'Lembrar do que já estudei'),
  ('pratica', 'Atuar com segurança', 'Consultar e decidir no trabalho'),
  ('constancia', 'Criar constância', 'Estudar um pouco todos os dias'),
];

const dificuldadesTriagemVacatio = <(String, String, String)>[
  (
    'constitucional',
    'Direito Constitucional',
    'Direitos fundamentais e organização do Estado'
  ),
  ('penal', 'Penal e Processo Penal', 'Crimes, penas e procedimento'),
  (
    'civil',
    'Civil e Processo Civil',
    'Contratos, família, prazos e recursos'
  ),
  (
    'administrativo_tributario',
    'Administrativo e Tributário',
    'Estado, servidores, impostos e taxas'
  ),
  (
    'trabalho_previdenciario',
    'Trabalho e Previdenciário',
    'CLT, benefícios e processo do trabalho'
  ),
  ('nao_sei', 'Ainda não sei', 'Quero descobrir meu ponto fraco'),
];

const rotinasTriagemVacatio = <(String, String, String)>[
  ('15min', '15 minutos por dia', 'Pouco tempo, todos os dias'),
  ('30min', '30 minutos por dia', 'Um bloco curto e constante'),
  ('60min', '1 hora por dia', 'Tempo para ler, ouvir e praticar'),
  ('120min', '2 horas ou mais por dia', 'Ritmo forte de preparação'),
  (
    'fins_de_semana',
    'Mais nos fins de semana',
    'Blocos maiores quando sobra tempo'
  ),
];

const faixasTriagemVacatio = <(String, String, String)>[
  ('18-24', '18 a 24 anos', 'Início dos estudos jurídicos ou faculdade'),
  ('25-34', '25 a 34 anos', 'Graduação, OAB, pós ou foco em concursos'),
  ('35-44', '35 a 44 anos', 'Carreira jurídica, transição ou concursos de ponta'),
  ('45-54', '45 a 54 anos', 'Prática profissional consolidada e atualização'),
  ('55+', '55 anos ou mais', 'Consultoria, advocacia sênior ou novos objetivos'),
  ('-18', 'Menos de 18 anos', 'Ensino médio ou vestibular para Direito'),
];

const solucaoPadraoTriagemVacatio =
    'Toda a legislação atualizada, com narração, explicação e jurisprudência no mesmo lugar.';

String rotuloPersonaTriagemVacatio(String? momento, String? genero) {
  for (final m in momentosTriagemVacatio) {
    if (m.$1 == momento) {
      // Genero nao presumido: sem escolha, fica o rotulo neutro
      // da categoria, nunca o masculino por padrao.
      if (m.$4 != null && genero == 'f') return m.$5!;
      if (m.$4 != null && genero == 'm') return m.$4!;
      return m.$2;
    }
  }
  return 'Estudante de Direito';
}

/// Nome da triagem normalizado: espacos repetidos somem e as
/// pontas sao cortadas, sem encolher nome completo para o
/// primeiro nome, que era gravado por cima do display_name.
String normalizarNomeTriagemVacatio(String bruto) =>
    bruto.trim().replaceAll(RegExp(r'\s+'), ' ');

/// Valido com pelo menos 2 letras de verdade. Numero, emoji ou
/// pontuacao sozinhos nao passam, e o erro aparece na hora.
bool nomeTriagemValidoVacatio(String bruto) {
  final nome = normalizarNomeTriagemVacatio(bruto);
  final letras = RegExp(r'[A-Za-zÀ-ÖØ-öø-ÿ]').allMatches(nome).length;
  return letras >= 2;
}

/// Jornada Visual em 15 passos, historia, triagem, resumo e valor.
class TelaOnboardingVacatio extends StatefulWidget {
  const TelaOnboardingVacatio({
    super.key,
    required this.onFinished,
    this.nomeInicial = '',
    this.userId,
    this.onPular,
  });

  final ValueChanged<ResultadoTriagemVacatio> onFinished;
  final String nomeInicial;

  /// Conta dona do rascunho. Com ele, fechar o aplicativo no
  /// meio retoma do passo e das respostas salvas no aparelho.
  final String? userId;

  /// Pular a triagem sem inventar resposta e sem ativar teste.
  final VoidCallback? onPular;

  @override
  State<TelaOnboardingVacatio> createState() => _TelaOnboardingState();
}

class _TelaOnboardingState extends State<TelaOnboardingVacatio> {
  static const _total = 15;
  int _passo = 0;
  String? _dor;
  String? _momento;
  String? _genero;
  String? _faixa;
  String? _objetivo;
  String? _dificuldade;
  String? _rotina;
  String _planoInteresse = 'anual';
  bool _enviando = false;
  bool _nomeTocado = false;
  late final _nome = TextEditingController(
      text: normalizarNomeTriagemVacatio(widget.nomeInicial));

  String? get _chaveRascunho =>
      widget.userId == null ? null : 'triagem_rascunho:${widget.userId}';

  @override
  void initState() {
    super.initState();
    unawaited(_restaurarRascunho());
  }

  @override
  void dispose() {
    _nome.dispose();
    super.dispose();
  }

  /// Rascunho no aparelho, por conta. Voltar, fechar e reabrir
  /// nao perde o preenchido. Falha de leitura comeca do zero.
  Future<void> _restaurarRascunho() async {
    final chave = _chaveRascunho;
    if (chave == null) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      final bruto = prefs.getString(chave);
      if (bruto == null || !mounted) return;
      final dados = jsonDecode(bruto);
      if (dados is! Map) return;
      String? texto(String campo) {
        final valor = dados[campo]?.toString().trim();
        return valor == null || valor.isEmpty ? null : valor;
      }

      setState(() {
        _passo = (dados['passo'] as num?)?.toInt().clamp(0, _total - 1) ?? 0;
        _dor = texto('dor');
        _momento = texto('momento');
        _genero = texto('genero');
        _faixa = texto('faixa');
        _objetivo = texto('objetivo');
        _dificuldade = texto('dificuldade');
        _rotina = texto('rotina');
        _planoInteresse = texto('plano') ?? 'anual';
        final nome = texto('nome');
        if (nome != null) _nome.text = nome;
      });
    } catch (erro, stack) {
      registrarErroEstudos(erro, stack, 'onboarding_rascunho');
    }
  }

  void _salvarRascunho() {
    final chave = _chaveRascunho;
    if (chave == null) return;
    unawaited(() async {
      try {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString(
          chave,
          jsonEncode({
            'passo': _passo,
            'nome': _nome.text,
            'momento': _momento,
            'genero': _genero,
            'dor': _dor,
            'objetivo': _objetivo,
            'dificuldade': _dificuldade,
            'rotina': _rotina,
            'faixa': _faixa,
            'plano': _planoInteresse,
          }),
        );
      } catch (erro, stack) {
        registrarErroEstudos(erro, stack, 'onboarding_rascunho');
      }
    }());
  }

  void _irPara(int passo) {
    setState(() => _passo = passo.clamp(0, _total - 1));
    _salvarRascunho();
  }

  void _escolher(VoidCallback mudanca) {
    setState(mudanca);
    _salvarRascunho();
  }

  void _concluir({required bool iniciarTrial}) {
    if (_enviando) return;
    setState(() => _enviando = true);
    final dor = doresTriagemVacatio.where((d) => d.$1 == _dor).firstOrNull;
    final faixa =
        faixasTriagemVacatio.where((f) => f.$1 == _faixa).firstOrNull;
    final objetivo =
        objetivosTriagemVacatio.where((o) => o.$1 == _objetivo).firstOrNull;
    final dificuldade = dificuldadesTriagemVacatio
        .where((d) => d.$1 == _dificuldade)
        .firstOrNull;
    final rotina =
        rotinasTriagemVacatio.where((r) => r.$1 == _rotina).firstOrNull;
    widget.onFinished(ResultadoTriagemVacatio(
      persona: _momento ?? 'faculdade',
      categoria: _momento ?? 'faculdade',
      genero: _genero ?? 'unissex',
      personaLabel: rotuloPersonaTriagemVacatio(_momento, _genero),
      faixa: faixa?.$2,
      nome: normalizarNomeTriagemVacatio(_nome.text),
      dorId: _dor,
      dorLabel: dor?.$2,
      dorSolucao: dor?.$4 ?? solucaoPadraoTriagemVacatio,
      objetivoId: _objetivo,
      objetivoLabel: objetivo?.$2,
      dificuldadeId: _dificuldade,
      dificuldadeLabel: dificuldade?.$2,
      rotinaId: _rotina,
      rotinaLabel: rotina?.$2,
      planoInteresse: _planoInteresse,
      iniciarTrial: iniciarTrial,
    ));
  }
  @override
  Widget build(BuildContext context) {
    return PopScope(
      // Voltar do aparelho anda um passo para tras, sem sair
      // da triagem nem perder o preenchido.
      canPop: false,
      onPopInvokedWithResult: (saiu, _) {
        if (!saiu && _passo > 0) _irPara(_passo - 1);
      },
      child: Scaffold(
        backgroundColor: _paper,
        body: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: Column(children: [
              SafeArea(
                bottom: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(8, 8, 8, 4),
                  child: Row(children: [
                    SizedBox(
                      width: 48,
                      height: 48,
                      child: _passo > 0
                          ? IconButton(
                              tooltip: 'Voltar',
                              onPressed: () => _irPara(_passo - 1),
                              icon: const Icon(Icons.arrow_back,
                                  size: 22, color: _ink),
                            )
                          : null,
                    ),
                    Text('${_passo + 1} de $_total',
                        style: const TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w400,
                            color: _mut)),
                    const SizedBox(width: 12),
                    Expanded(
                      child: LinearProgressIndicator(
                        value: _passo / (_total - 1),
                        minHeight: 2.5,
                        backgroundColor: _line,
                        color: _gold,
                        borderRadius: BorderRadius.circular(99),
                      ),
                    ),
                    const SizedBox(width: 4),
                    if (widget.onPular != null && _passo < 14)
                      TextButton(
                        onPressed: _enviando ? null : widget.onPular,
                        style: TextButton.styleFrom(
                          foregroundColor: _mut,
                          minimumSize: const Size(64, 48),
                        ),
                        child: const Text('Pular',
                            style: TextStyle(fontSize: 13.5)),
                      )
                    else
                      const SizedBox(width: 64),
                  ]),
                ),
              ),
              const Divider(color: Color(0x0AFFFFFF), height: 1),
              Expanded(
                child: SingleChildScrollView(
                  key: ValueKey(_passo),
                  padding: const EdgeInsets.fromLTRB(28, 20, 28, 20),
                  child: _conteudo(),
                ),
              ),
              SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    _botaoRodape(),
                    if (_passo == 0) ...[
                      const SizedBox(height: 8),
                      const Text('Leva menos de 1 minuto.',
                          style: TextStyle(fontSize: 12, color: _mut)),
                    ],
                    if (_passo == 13 || _passo == 14)
                      TextButton(
                        onPressed:
                            _enviando ? null : () => _irPara(6),
                        style: TextButton.styleFrom(
                          foregroundColor: _mut,
                          minimumSize: const Size(0, 48),
                        ),
                        child: const Text('Revisar respostas',
                            style: TextStyle(fontSize: 13.5)),
                      ),
                  ]),
                ),
              ),
            ]),
          ),
        ),
      ),
    );
  }

  Widget _botaoRodape() {
    final nomeValido = nomeTriagemValidoVacatio(_nome.text);
    final (texto, ativo, acao) = switch (_passo) {
      0 => ('Começar', true, () => _irPara(1)),
      4 => ('Ver o que tem dentro', true, () => _irPara(5)),
      5 => ('Montar minha jornada', true, () => _irPara(6)),
      6 => ('Continuar', nomeValido, () => _irPara(7)),
      7 => ('Continuar', _momento != null, () => _irPara(8)),
      8 => ('Continuar', _dor != null, () => _irPara(9)),
      9 => ('Continuar', _objetivo != null, () => _irPara(10)),
      10 => (
          'Continuar',
          _dificuldade != null,
          () => _irPara(11)
        ),
      11 => ('Continuar', _rotina != null, () => _irPara(12)),
      12 => (
          'Ver minha jornada',
          _faixa != null,
          () => _irPara(13)
        ),
      13 => (
          'Ver planos e teste grátis',
          true,
          () => _irPara(14)
        ),
      14 => (
          _enviando
              ? 'Ativando seus 3 dias gratuitos…'
              : 'Começar 3 dias gratuitos',
          !_enviando,
          () => _concluir(iniciarTrial: true)
        ),
      _ => ('Continuar', true, () => _irPara(_passo + 1)),
    };
    return Column(mainAxisSize: MainAxisSize.min, children: [
      SizedBox(
        width: double.infinity,
        child: FilledButton(
          onPressed: ativo ? acao : null,
          style: FilledButton.styleFrom(
            backgroundColor: _passo == 14 ? _primaria : _ink,
            foregroundColor:
                _passo == 14 ? Colors.white : const Color(0xFF141310),
            disabledBackgroundColor: _line,
            disabledForegroundColor: const Color(0xFF6E6A5E),
            padding: const EdgeInsets.symmetric(vertical: 16),
            shape: const StadiumBorder(),
          ),
          child: Text(texto,
              style:
                  const TextStyle(fontSize: 16, fontWeight: FontWeight.w400)),
        ),
      ),
      if (_passo == 14)
        TextButton(
          onPressed: _enviando ? null : () => _concluir(iniciarTrial: false),
          child: const Text('Agora não, entrar grátis',
              style: TextStyle(
                  fontSize: 13.5, fontWeight: FontWeight.w600, color: _mut)),
        ),
    ]);
  }

  Widget _rotulo(String texto) => Text(texto,
      style: const TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          letterSpacing: 3.85,
          color: _gold));

  Widget _tituloSerifado(List<TextSpan> trechos) => Text.rich(
        TextSpan(children: trechos),
        style: const TextStyle(
            fontFamily: 'PlayfairDisplay',
            fontSize: 32,
            fontWeight: FontWeight.w700,
            height: 1.15,
            color: _ink),
      );

  TextSpan _dourado(String texto) => TextSpan(
      text: texto,
      style: const TextStyle(fontStyle: FontStyle.italic, color: _gold));

  Widget _historia(String rotulo, List<TextSpan> titulo, String texto,
          String imagem, String descricaoImagem) =>
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        _rotulo(rotulo),
        const SizedBox(height: 12),
        _tituloSerifado(titulo),
        const SizedBox(height: 14),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 310),
          child: Text(texto,
              style: const TextStyle(fontSize: 14.5, height: 1.6, color: _mut)),
        ),
        const SizedBox(height: 14),
        SizedBox(
          height: 190,
          width: double.infinity,
          child: Image.asset(imagem,
              height: 180,
              cacheWidth: 720,
              fit: BoxFit.contain,
              semanticLabel: descricaoImagem),
        ),
      ]);

  Widget _pergunta(String rotulo, String titulo, String texto) =>
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        _rotulo(rotulo),
        const SizedBox(height: 6),
        Text(titulo,
            style: const TextStyle(
                fontSize: 24, fontWeight: FontWeight.w800, color: _ink)),
        const SizedBox(height: 4),
        Text(texto,
            style: const TextStyle(fontSize: 13.5, height: 1.45, color: _mut)),
        const SizedBox(height: 16),
      ]);

  Widget _linhaOpcao({
    required String titulo,
    required String descricao,
    required bool selecionada,
    required VoidCallback onTap,
    Widget? abaixo,
  }) =>
      Column(children: [
        Semantics(
          button: true,
          selected: selecionada,
          label: titulo,
          child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 56),
            child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 14),
            child: Row(children: [
              Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(titulo,
                          style: TextStyle(
                              fontSize: 15.5,
                              fontWeight: selecionada
                                  ? FontWeight.w400
                                  : FontWeight.w400,
                              color: selecionada ? Colors.white : _ink)),
                      const SizedBox(height: 4),
                      Text(descricao,
                          style: const TextStyle(
                              fontSize: 13, height: 1.35, color: _mut)),
                    ]),
              ),
              Container(
                width: 22,
                height: 22,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                      color: selecionada ? _gold : const Color(0xFF4A4A52),
                      width: 1.8),
                ),
                child: selecionada
                    ? Center(
                        child: Container(
                          width: 12,
                          height: 12,
                          decoration: const BoxDecoration(
                              shape: BoxShape.circle, color: _gold),
                        ),
                      )
                    : null,
              ),
            ]),
            ),
          ),
          ),
        ),
        if (abaixo != null) abaixo,
        const Divider(color: _line, height: 1),
      ]);

  Widget _conteudo() {
    switch (_passo) {
      case 0:
        return Padding(
          padding: const EdgeInsets.only(top: 32),
          child: Column(children: [
            CustomPaint(
                size: const Size(80, 80), painter: _BrasaoTriagemPainter()),
            const SizedBox(height: 16),
            const Text('ESTUDOS JURÍDICOS',
                style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 3.2,
                    color: _ink)),
            const SizedBox(height: 32),
            Text.rich(
              TextSpan(children: [
                const TextSpan(text: 'A lei, '),
                _dourado('sempre'),
                const TextSpan(text: ' ao seu lado.'),
              ]),
              textAlign: TextAlign.center,
              style: const TextStyle(
                  fontFamily: 'PlayfairDisplay',
                  fontSize: 32,
                  fontWeight: FontWeight.w700,
                  height: 1.18,
                  color: _ink),
            ),
            const SizedBox(height: 16),
            ConstrainedBox(
              constraints: BoxConstraints(maxWidth: 285),
              child: Text(
                'O vade mecum completo do Brasil, atualizado, narrado e explicado. Antes de entrar, uma história rápida.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 14, height: 1.65, color: _mut),
              ),
            ),
          ]),
        );
      case 1:
        return _historia(
          'A ORIGEM',
          [
            const TextSpan(text: 'As leis nasceram há '),
            _dourado('milhares de anos'),
            const TextSpan(text: '.'),
          ],
          'Escritas na pedra, elas organizaram as primeiras cidades, protegeram pessoas e atravessaram os séculos até chegar a você.',
          'assets/images/onboarding/triagem-origem.webp',
          'Pedra antiga com as primeiras leis gravadas',
        );
      case 2:
        return _historia(
          'A MUDANÇA',
          [
            const TextSpan(text: 'E elas '),
            _dourado('nunca'),
            const TextSpan(text: ' pararam de mudar.'),
          ],
          'Constituições, códigos e estatutos são escritos e reescritos o tempo todo. A lei de ontem já pode não ser a lei de hoje.',
          'assets/images/onboarding/triagem-mudanca.webp',
          'Pergaminho, livro antigo, livro moderno e tablet',
        );
      case 3:
        return _historia(
          'O RISCO',
          [
            const TextSpan(text: 'Quem não se atualiza, '),
            _dourado('fica para trás'),
            const TextSpan(text: '.'),
          ],
          'Material parado no tempo vira risco de verdade: na prova, no concurso, na audiência e no parecer.',
          'assets/images/onboarding/triagem-risco.webp',
          'Livro velho e empoeirado esquecido numa prateleira',
        );
      case 4:
        return _historia(
          'A SOLUÇÃO',
          [
            const TextSpan(text: 'Por isso, os Estudos Jurídicos se atualizam '),
            _dourado('por você'),
            const TextSpan(text: '.'),
          ],
          'Toda a legislação brasileira, revisada, organizada e pronta para ler ou ouvir, num só lugar.',
          'assets/images/onboarding/triagem-solucao.webp',
          'Livro novo e celular sobre a mesa na luz da manhã',
        );
      case 5:
        const funcoes = <(IconData, String, String)>[
          (Icons.play_circle_outline, 'Ouvir a lei',
              'Narração de cada artigo em áudio, para estudar em qualquer lugar'),
          (Icons.headphones_outlined, 'Audioaulas',
              'Aulas completas e dinâmicas em áudio, com explicação direta'),
          (Icons.menu_book_outlined, 'Leis explicadas',
              'Artigo por artigo, em linguagem simples e com exemplo prático'),
          (Icons.fact_check_outlined, 'Questões e flashcards',
              'Prática de OAB e de concursos com milhares de questões e cartões de memória'),
          (Icons.article_outlined, 'Blog Jurídico',
              'Mais de 500 artigos explicativos, didáticos e sem juridiquês'),
          (Icons.balance_outlined, 'Jurisprudência e súmulas',
              'STF, STJ e TST ligados ao artigo que você está lendo'),
          (Icons.radar_outlined, 'Radar de leis novas',
              'Lei nova e súmula nova chegam com resumo pronto'),
          (Icons.local_library_outlined, 'Biblioteca completa',
              'Códigos, estatutos, livros e doutrina sempre à mão'),
          (Icons.chat_bubble_outline, 'Horus no WhatsApp',
              'Tire dúvidas por texto, foto ou áudio, a qualquer hora'),
          (Icons.download_for_offline_outlined, 'Modo offline',
              'Baixe as leis e estude sem internet'),
        ];
        return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          _rotulo('O APLICATIVO'),
          const SizedBox(height: 6),
          const Text('O que tem dentro',
              style: TextStyle(
                  fontSize: 25, fontWeight: FontWeight.w800, color: _ink)),
          const SizedBox(height: 4),
          const Text('As funções que vão trabalhar por você, todos os dias.',
              style: TextStyle(fontSize: 13.5, height: 1.45, color: _mut)),
          const SizedBox(height: 16),
          const Divider(color: _line, height: 1),
          for (final f in funcoes) ...[
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 14),
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Icon(f.$1, size: 26, color: _ink),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(f.$2,
                            style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w400,
                                color: _ink)),
                        const SizedBox(height: 4),
                        Text(f.$3,
                            style: const TextStyle(
                                fontSize: 13, height: 1.35, color: _mut)),
                      ]),
                ),
              ]),
            ),
            const Divider(color: _line, height: 1),
          ],
        ]);
      case 6:
        return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          _pergunta('SUA JORNADA', 'Como posso te chamar?',
              'Seu nome personaliza a jornada desde o primeiro passo.'),
          TextField(
            controller: _nome,
            maxLength: 60,
            autofocus: true,
            textCapitalization: TextCapitalization.words,
            textInputAction: TextInputAction.next,
            autofillHints: const [AutofillHints.name],
            style: const TextStyle(
                fontFamily: 'PlayfairDisplay', fontSize: 22, color: _ink),
            decoration: const InputDecoration(
              hintText: 'Seu nome',
              hintStyle: TextStyle(
                  fontFamily: 'PlayfairDisplay',
                  fontSize: 22,
                  color: Color(0xFF55534C)),
              counterText: '',
              enabledBorder: UnderlineInputBorder(
                  borderSide: BorderSide(color: _ink, width: 2)),
              focusedBorder: UnderlineInputBorder(
                  borderSide: BorderSide(color: _gold, width: 2)),
            ),
            onChanged: (_) {
              setState(() => _nomeTocado = true);
              _salvarRascunho();
            },
            onSubmitted: (_) {
              if (nomeTriagemValidoVacatio(_nome.text)) {
                _irPara(7);
              } else {
                setState(() => _nomeTocado = true);
              }
            },
          ),
          const SizedBox(height: 10),
          if (_nomeTocado && !nomeTriagemValidoVacatio(_nome.text))
            const Text('Escreva seu nome com pelo menos 2 letras.',
                style: TextStyle(fontSize: 12.5, color: Color(0xFFF87171)))
          else
            const Text('Só para o app falar com você pelo nome.',
                style: TextStyle(fontSize: 12.5, color: _mut)),
        ]);
      case 7:
        return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          _pergunta(
              'SEU PERFIL',
              _nome.text.trim().isEmpty
                  ? 'Onde você está agora?'
                  : '${_nome.text.trim().split(' ').first}, onde você está agora?',
              'Faculdade, OAB, concurso ou advocacia. Fica no seu resumo e na sua Conta.'),
          const Divider(color: _line, height: 1),
          for (final m in momentosTriagemVacatio)
            _linhaOpcao(
              titulo: m.$2,
              descricao: m.$3,
              selecionada: _momento == m.$1,
              onTap: () => _escolher(() {
                _momento = m.$1;
                if (m.$4 == null) _genero = 'unissex';
              }),
              abaixo: (_momento == m.$1 && m.$4 != null)
                  ? Padding(
                      padding: const EdgeInsets.only(bottom: 14),
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('COMO PREFERE SER CHAMADO(A)? OPCIONAL',
                                style: TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w600,
                                    letterSpacing: 1,
                                    color: _gold)),
                            const SizedBox(height: 10),
                            Row(children: [
                              Expanded(child: _botaoGenero('m', '👨‍⚖️ ${m.$4}')),
                              const SizedBox(width: 10),
                              Expanded(child: _botaoGenero('f', '👩‍⚖️ ${m.$5}')),
                            ]),
                          ]),
                    )
                  : null,
            ),
        ]);
      case 8:
        return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          _pergunta('SUA DOR', 'O que mais te atrapalha hoje?',
              'Escolha a maior. Ela entra no resumo da sua jornada.'),
          const Divider(color: _line, height: 1),
          for (final d in doresTriagemVacatio)
            _linhaOpcao(
              titulo: d.$2,
              descricao: d.$3,
              selecionada: _dor == d.$1,
              onTap: () => _escolher(() => _dor = d.$1),
            ),
        ]);
      case 9:
        return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          _pergunta('SEU OBJETIVO', 'Aonde você quer chegar?',
              'Ele aparece na sua jornada e nas Lições do dia.'),
          const Divider(color: _line, height: 1),
          for (final o in objetivosTriagemVacatio)
            _linhaOpcao(
              titulo: o.$2,
              descricao: o.$3,
              selecionada: _objetivo == o.$1,
              onTap: () => _escolher(() => _objetivo = o.$1),
            ),
        ]);
      case 10:
        return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          _pergunta('SUA DIFICULDADE', 'Qual matéria mais te trava?',
              'Ela vira o reforço nas Lições do dia e nos Resumos.'),
          const Divider(color: _line, height: 1),
          for (final d in dificuldadesTriagemVacatio)
            _linhaOpcao(
              titulo: d.$2,
              descricao: d.$3,
              selecionada: _dificuldade == d.$1,
              onTap: () => _escolher(() => _dificuldade = d.$1),
            ),
        ]);
      case 11:
        return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          _pergunta('SUA ROTINA', 'Quanto tempo você tem?',
              'Ela vira sua meta nas Lições do dia, sem promessa impossível.'),
          const Divider(color: _line, height: 1),
          for (final r in rotinasTriagemVacatio)
            _linhaOpcao(
              titulo: r.$2,
              descricao: r.$3,
              selecionada: _rotina == r.$1,
              onTap: () => _escolher(() => _rotina = r.$1),
            ),
        ]);
      case 12:
        return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          _pergunta('SUA IDADE', 'Qual é a sua faixa de idade?',
              'Opcional. Serve só para adaptar a comunicação com você.'),
          const Divider(color: _line, height: 1),
          for (final f in faixasTriagemVacatio)
            _linhaOpcao(
              titulo: f.$2,
              descricao: f.$3,
              selecionada: _faixa == f.$1,
              onTap: () => _escolher(() => _faixa = f.$1),
            ),
          _linhaOpcao(
            titulo: 'Prefiro não dizer',
            descricao: 'Seguir sem informar a idade',
            selecionada: _faixa == 'nao_dizer',
            onTap: () => _escolher(() => _faixa = 'nao_dizer'),
          ),
        ]);
      case 13:
        final primeiroNome = _nome.text.trim().split(' ').first;
        final dor = doresTriagemVacatio.where((d) => d.$1 == _dor).firstOrNull;
        final objetivo =
            objetivosTriagemVacatio.where((o) => o.$1 == _objetivo).firstOrNull;
        final dificuldade = dificuldadesTriagemVacatio
            .where((d) => d.$1 == _dificuldade)
            .firstOrNull;
        final rotina =
            rotinasTriagemVacatio.where((r) => r.$1 == _rotina).firstOrNull;
        return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          _rotulo('SUA JORNADA VISUAL'),
          const SizedBox(height: 8),
          Text(
              primeiroNome.isEmpty
                  ? 'Sua jornada está pronta.'
                  : '$primeiroNome, sua jornada está pronta.',
              style: const TextStyle(
                  fontFamily: 'PlayfairDisplay',
                  fontSize: 34,
                  fontWeight: FontWeight.w700,
                  height: 1.15,
                  color: _ink)),
          const SizedBox(height: 10),
          const Text(
              'Olha o caminho que montamos com as suas respostas:',
              style: TextStyle(fontSize: 14.5, height: 1.55, color: _mut)),
          const SizedBox(height: 22),
          _etapaJornada(Icons.person_outline, 'Você está aqui',
              rotuloPersonaTriagemVacatio(_momento, _genero), true),
          _etapaJornada(Icons.healing_outlined, 'Dor que vamos resolver',
              dor?.$2 ?? 'Leis desatualizadas', true),
          _etapaJornada(Icons.flag_outlined, 'Seu objetivo',
              objetivo?.$2 ?? 'Passar na prova', true),
          _etapaJornada(Icons.psychology_outlined, 'Ponto de reforço',
              dificuldade?.$2 ?? 'Ainda não sei', true),
          _etapaJornada(Icons.schedule_outlined, 'Sua rotina',
              rotina?.$2 ?? '30 minutos por dia', true),
          _etapaJornada(Icons.workspace_premium_outlined, 'Próximo passo',
              '3 dias gratuitos para viver a jornada completa', false),
          const SizedBox(height: 8),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: _superficie,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: _line),
            ),
            child: Text(dor?.$4 ?? solucaoPadraoTriagemVacatio,
                style: const TextStyle(
                    fontSize: 14, height: 1.5, color: _ink)),
          ),
        ]);
      default:
        final primeiroNome = _nome.text.trim().split(' ').first;
        final objetivo =
            objetivosTriagemVacatio.where((o) => o.$1 == _objetivo).firstOrNull;
        final rotina =
            rotinasTriagemVacatio.where((r) => r.$1 == _rotina).firstOrNull;
        return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          _rotulo('VALOR PARA VOCÊ'),
          const SizedBox(height: 8),
          Text(
              primeiroNome.isEmpty
                  ? 'Teste tudo por 3 dias.'
                  : '$primeiroNome, teste tudo por 3 dias.',
              style: const TextStyle(
                  fontFamily: 'PlayfairDisplay',
                  fontSize: 34,
                  fontWeight: FontWeight.w700,
                  height: 1.15,
                  color: _ink)),
          const SizedBox(height: 10),
          Text(
              'Objetivo: ${objetivo?.$2 ?? 'Passar na prova'}. Rotina: ${rotina?.$2 ?? '30 minutos por dia'}. '
              'Nos 3 dias gratuitos você usa o Premium completo, sem cartão agora e sem cobrança automática no fim.',
              style: const TextStyle(fontSize: 14.5, height: 1.55, color: _mut)),
          const SizedBox(height: 18),
          _beneficioValor(Icons.menu_book_outlined,
              'Lei atualizada e explicada, artigo por artigo'),
          _beneficioValor(Icons.headphones_outlined,
              'Áudio, audioaulas e questões para fixar no seu ritmo'),
          _beneficioValor(Icons.radar_outlined,
              'Radar avisa quando a lei ou a súmula muda'),
          const SizedBox(height: 18),
          const Text('Depois do teste, você escolhe se continua:',
              style: TextStyle(
                  fontSize: 13, fontWeight: FontWeight.w400, color: _ink)),
          const SizedBox(height: 10),
          _planoValor(
            codigo: 'mensal',
            titulo: 'Mensal',
            preco: precoMensalTextoEstudos,
            periodo: 'por mês',
            detalhe: 'Para testar mês a mês',
          ),
          _planoValor(
            codigo: 'anual',
            titulo: 'Anual',
            preco: precoAnualTextoEstudos,
            periodo: 'por ano',
            detalhe:
                'Equivale a $precoAnualEquivalenteMesTextoEstudos por mês',
            recomendado: true,
          ),
          _planoValor(
            codigo: 'vitalicio',
            titulo: 'Vitalício',
            preco: precoVitalicioTextoEstudos,
            periodo: 'pagamento único',
            detalhe: 'Sem renovação, para sempre',
          ),
          const SizedBox(height: 6),
          const Text(
              'O teste de 3 dias fica gravado na sua conta no servidor. '
              'Se você já usou o teste antes, ele não recomeça. '
              'Entrando sem ativar, o acesso completo vale por 3 dias '
              'desde o cadastro e depois é preciso assinar.',
              style: TextStyle(fontSize: 12, height: 1.45, color: _mut)),
        ]);
    }
  }


  Widget _etapaJornada(
      IconData icone, String rotulo, String valor, bool temLinha) {
    return IntrinsicHeight(
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Column(children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: _gold.withValues(alpha: .14),
              border: Border.all(color: _gold.withValues(alpha: .55)),
            ),
            child: Icon(icone, size: 19, color: _gold),
          ),
          if (temLinha)
            Expanded(
              child: Container(
                width: 2,
                margin: const EdgeInsets.symmetric(vertical: 4),
                color: _line,
              ),
            ),
        ]),
        const SizedBox(width: 14),
        Expanded(
          child: Padding(
            padding: EdgeInsets.only(bottom: temLinha ? 18 : 4, top: 2),
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(rotulo.toUpperCase(),
                      style: const TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 1.8,
                          color: _gold)),
                  const SizedBox(height: 3),
                  Text(valor,
                      style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          height: 1.35,
                          color: _ink)),
                ]),
          ),
        ),
      ]),
    );
  }

  Widget _beneficioValor(IconData icone, String texto) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Icon(icone, size: 20, color: _gold),
          const SizedBox(width: 10),
          Expanded(
            child: Text(texto,
                style: const TextStyle(
                    fontSize: 13.5, height: 1.4, color: _ink)),
          ),
        ]),
      );

  Widget _planoValor({
    required String codigo,
    required String titulo,
    required String preco,
    required String periodo,
    required String detalhe,
    bool recomendado = false,
  }) {
    final selecionado = _planoInteresse == codigo;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: InkWell(
        onTap: () => _escolher(() => _planoInteresse = codigo),
        borderRadius: BorderRadius.circular(16),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: selecionado
                ? _gold.withValues(alpha: .12)
                : _superficie,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
                color: selecionado ? _gold : _line,
                width: selecionado ? 1.6 : 1),
          ),
          child: Row(children: [
            Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                        spacing: 8,
                        runSpacing: 4,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(titulo,
                          style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w400,
                              color: _ink)),
                          if (recomendado)
                            Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: _primaria,
                            borderRadius: BorderRadius.circular(99),
                          ),
                          child: const Text('RECOMENDADO',
                              style: TextStyle(
                                  fontSize: 9,
                                  fontWeight: FontWeight.w600,
                                  letterSpacing: .8,
                                  color: Colors.white)),
                            ),
                        ]),
                    const SizedBox(height: 4),
                    Text(detalhe,
                        style: const TextStyle(fontSize: 12.5, color: _mut)),
                  ]),
            ),
            const SizedBox(width: 12),
            Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
              Text(preco,
                  style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                      color: _ink)),
              Text(periodo,
                  style: const TextStyle(fontSize: 11.5, color: _mut)),
            ]),
          ]),
        ),
      ),
    );
  }

  Widget _botaoGenero(String genero, String texto) {
    final sel = _genero == genero;
    return OutlinedButton(
      onPressed: () => _escolher(() => _genero = genero),
      style: OutlinedButton.styleFrom(
        backgroundColor:
            sel ? _gold.withValues(alpha: .15) : _superficie,
        foregroundColor: sel ? Colors.white : _mut,
        side: BorderSide(color: sel ? _gold : const Color(0xFF383840)),
        padding: const EdgeInsets.symmetric(vertical: 12),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      child: Text(texto, style: const TextStyle(fontWeight: FontWeight.w400)),
    );
  }

}

class _BrasaoTriagemPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 150;
    final ouro = Paint()
      ..color = _gold
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5 * s;
    canvas.drawCircle(Offset(75 * s, 75 * s), 66 * s, ouro);
    final tinta = Paint()
      ..color = _ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3 * s
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final teto = Path()
      ..moveTo(75 * s, 38 * s)
      ..lineTo(106 * s, 56 * s)
      ..lineTo(44 * s, 56 * s)
      ..close();
    canvas.drawPath(teto, tinta);
    for (final x in [53, 75, 97]) {
      canvas.drawLine(Offset(x * s, 66 * s), Offset(x * s, 96 * s), tinta);
    }
    canvas.drawLine(Offset(46 * s, 106 * s), Offset(104 * s, 106 * s), tinta);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Passo de notificacoes do fim da triagem, igual ao real.
class PassoNotificacoesVacatio extends StatefulWidget {
  const PassoNotificacoesVacatio({
    super.key,
    required this.onDone,
    this.pedirPermissao,
  });

  final ValueChanged<bool> onDone;

  /// Injetavel para teste; no app pede permissao local e registra push.
  final Future<bool> Function()? pedirPermissao;

  @override
  State<PassoNotificacoesVacatio> createState() =>
      _PassoNotificacoesState();
}

class _PassoNotificacoesState extends State<PassoNotificacoesVacatio> {
  bool _carregando = false;

  Future<void> _ativar() async {
    setState(() => _carregando = true);
    var concedida = false;
    try {
      if (widget.pedirPermissao != null) {
        concedida = await widget.pedirPermissao!();
      } else {
        concedida = await LembreteService.pedirPermissao();
        final resultado = await PushService.preparar();
        concedida = concedida ||
            resultado.startsWith('Push registrado') ||
            resultado.startsWith('Push pronto');
        if (concedida) unawaited(_boasVindas());
      }
    } catch (_) {
      concedida = false;
    }
    if (mounted) widget.onDone(concedida);
  }

  Future<void> _boasVindas() async {
    try {
      await Future<void>.delayed(const Duration(milliseconds: 2500));
      final userId = Supabase.instance.client.auth.currentUser?.id;
      if (userId == null) return;
      await Supabase.instance.client.functions.invoke('send-push', body: {
        'title': 'Tudo certo! 🔔',
        'body':
            'A partir de agora você recebe as novidades jurídicas da sua área por aqui.',
        'url': '/',
        'audience': {
          'user_ids': [userId]
        },
        'mirror_canal': false,
        'personalize': true,
        'data': {'automation_key': 'boas_vindas_push'},
      });
    } catch (erro, stack) { registrarErroEstudos(erro, stack, 'onboarding'); }
  }

  @override
  Widget build(BuildContext context) {
    const beneficios = <(IconData, String, String)>[
      (Icons.gavel_outlined, 'Mudou a lei, você sabe na hora',
          'Alterações em leis, súmulas e teses da sua área.'),
      (Icons.newspaper_outlined, 'As notícias que importam',
          'Um resumo curto por dia, nada de spam.'),
      (Icons.calendar_month_outlined, 'Seus estudos em dia',
          'Lembretes de revisão, prazos e metas.'),
    ];
    return Scaffold(
      backgroundColor: const Color(0xF20C0F12),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 448),
            child: Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: const Color(0xFF2E3036),
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: const Color(0xFF333333)),
              ),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Container(
                  width: 64,
                  height: 64,
                  decoration: BoxDecoration(
                    color: _primaria.withValues(alpha: .15),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: const Icon(Icons.notifications_none,
                      size: 32, color: _primaria),
                ),
                const SizedBox(height: 16),
                const Text('Não perca nada do Direito',
                    textAlign: TextAlign.center,
                    style:
                        TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
                const SizedBox(height: 8),
                const Text(
                  'Ative os avisos e receba só o essencial: o que mudou na lei, a notícia do dia e os seus lembretes de estudo.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 14, color: Color(0xFF9E9E9E)),
                ),
                const SizedBox(height: 20),
                for (final b in beneficios)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Row(children: [
                      Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          color: const Color(0xFF2E3036),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(b.$1, size: 16, color: _primaria),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(b.$2,
                                  style: const TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w400)),
                              Text(b.$3,
                                  style: const TextStyle(
                                      fontSize: 12,
                                      color: Color(0xFF9E9E9E))),
                            ]),
                      ),
                    ]),
                  ),
                const SizedBox(height: 8),
                const Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                  Icon(Icons.shield_outlined,
                      size: 14, color: Color(0xFF9E9E9E)),
                  SizedBox(width: 6),
                  Flexible(
                    child: Text(
                        'Você pode desativar quando quiser nas configurações.',
                        style:
                            TextStyle(fontSize: 11, color: Color(0xFF9E9E9E))),
                  ),
                ]),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: _carregando ? null : _ativar,
                    style: FilledButton.styleFrom(
                      backgroundColor: _primaria,
                      padding: const EdgeInsets.symmetric(vertical: 18),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12)),
                    ),
                    child: Text(_carregando ? 'Ativando…' : 'Quero ser avisado',
                        style: const TextStyle(
                            fontSize: 16, fontWeight: FontWeight.w400)),
                  ),
                ),
                TextButton(
                  onPressed:
                      _carregando ? null : () => widget.onDone(false),
                  child: const Text('Agora não',
                      style: TextStyle(color: Color(0xFF9E9E9E))),
                ),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}

/// Nova senha do link de recuperacao, igual ao ResetPassword do real.
class TelaNovaSenhaVacatio extends StatefulWidget {
  const TelaNovaSenhaVacatio({
    super.key,
    required this.onConcluido,
    this.linkValido = true,
    this.atualizarSenha,
  });

  final VoidCallback onConcluido;
  final bool linkValido;

  /// Injetavel para teste; no app usa updateUser do mesmo Supabase.
  final Future<void> Function(String senha)? atualizarSenha;

  @override
  State<TelaNovaSenhaVacatio> createState() => _TelaNovaSenhaState();
}

class _TelaNovaSenhaState extends State<TelaNovaSenhaVacatio> {
  final _senha = TextEditingController();
  bool _verSenha = false;
  bool _enviando = false;
  bool _sucesso = false;

  @override
  void dispose() {
    _senha.dispose();
    super.dispose();
  }

  Future<void> _enviar() async {
    final erro = validarSenhaVacatio(_senha.text);
    if (erro != null) {
      _aviso(erro);
      return;
    }
    setState(() => _enviando = true);
    try {
      if (widget.atualizarSenha != null) {
        await widget.atualizarSenha!(_senha.text);
      } else {
        await Supabase.instance.client.auth
            .updateUser(UserAttributes(password: _senha.text));
      }
      if (!mounted) return;
      setState(() => _sucesso = true);
      _aviso('Senha atualizada com sucesso!', erro: false);
      await Future<void>.delayed(const Duration(seconds: 2));
      if (mounted) widget.onConcluido();
    } catch (e) {
      _aviso(traduzirErroAuthVacatio(e.toString()));
    } finally {
      if (mounted) setState(() => _enviando = false);
    }
  }

  void _aviso(String texto, {bool erro = true}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(texto),
      behavior: SnackBarBehavior.floating,
      backgroundColor: const Color(0xF2171717),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
            color: erro ? const Color(0x66F87171) : const Color(0x6622C55E)),
      ),
      duration: const Duration(seconds: 5),
    ));
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.linkValido) {
      return Scaffold(
        body: Center(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Text('Link inválido ou expirado.',
                style: TextStyle(fontSize: 14, color: Color(0xFF9E9E9E))),
            const SizedBox(height: 16),
            TextButton(
              onPressed: widget.onConcluido,
              child: const Text('Voltar ao login',
                  style: TextStyle(color: _primaria)),
            ),
          ]),
        ),
      );
    }
    return Scaffold(
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 384),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  color: _primaria.withValues(alpha: .15),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const Icon(Icons.balance_outlined,
                    size: 32, color: _primaria),
              ),
              const SizedBox(height: 16),
              const Text('Nova Senha',
                  style: TextStyle(
                      fontFamily: 'PlayfairDisplay',
                      fontSize: 20,
                      fontWeight: FontWeight.w700)),
              const SizedBox(height: 32),
              if (_sucesso) ...[
                const Icon(Icons.check_circle_outline,
                    size: 48, color: Color(0xFF22C55E)),
                const SizedBox(height: 12),
                const Text('Senha atualizada! Redirecionando...',
                    style: TextStyle(fontSize: 14)),
              ] else ...[
                TextField(
                  controller: _senha,
                  obscureText: !_verSenha,
                  autofillHints: const [AutofillHints.newPassword],
                  onSubmitted: (_) => _enviar(),
                  decoration: InputDecoration(
                    hintText: 'Nova senha (mínimo 6 caracteres)',
                    prefixIcon: const Icon(Icons.lock_outline, size: 16),
                    suffixIcon: IconButton(
                      tooltip: _verSenha ? 'Ocultar senha' : 'Ver senha',
                      onPressed: () => setState(() => _verSenha = !_verSenha),
                      icon: Icon(_verSenha
                          ? Icons.visibility_off_outlined
                          : Icons.visibility_outlined),
                    ),
                    filled: true,
                    fillColor: const Color(0xFF2E3036),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: _enviando ? null : _enviar,
                    style: FilledButton.styleFrom(
                      backgroundColor: _primaria,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12)),
                    ),
                    child: _enviando
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                                strokeWidth: 2, color: Colors.white))
                        : const Text('Atualizar Senha',
                            style: TextStyle(fontWeight: FontWeight.w400)),
                  ),
                ),
              ],
            ]),
          ),
        ),
      ),
    );
  }
}

/// Geracao da conferencia do portao. Cada conferencia nasce amarrada
/// a conta que comecou: sair, trocar de conta ou recuperar senha
/// invalida a geracao antiga, e conferencia velha nunca libera o
/// aplicativo, a triagem nem grava prova na conta nova.
class ConferenciaPortaoVacatio {
  int _geracao = 0;
  String? _userId;

  int iniciar(String userId) {
    if (_userId != userId) {
      _geracao++;
      _userId = userId;
    }
    return _geracao;
  }

  void invalidar() {
    _geracao++;
    _userId = null;
  }

  bool valida(int geracao, String userId, String? usuarioAtualId) =>
      geracao == _geracao && _userId == userId && usuarioAtualId == userId;
}

enum _EstadoPortao {
  conferindo,
  landing,
  login,
  onboarding,
  salvando,
  notificacoes,
  app,
  novaSenha,
  configuracao,
  // Regra 643: valor novo sempre no fim do enum. Inserir no
  // meio desloca os indices no hot reload do preview e o
  // estado guardado cai na tela errada, derrubando a arvore.
  testeAcabou
}

/// Portao igual ao ProtectedRoute do real: sem conta ve a landing page
/// e so entra no cadastro ou login ao tocar em Iniciar jornada ou Entrar,
/// conta nova passa pela triagem, conta pronta entra direto.
/// Sem chave publica na build, bloqueia. A unica liberacao sem login e
/// o define explicito dos testes automatizados, nunca usado em release.
class PortaoAuthVacatio extends StatefulWidget {
  const PortaoAuthVacatio({
    super.key,
    required this.child,
    this.testeSemLogin = const bool.fromEnvironment(
      'ESTUDOS_TESTE_SEM_LOGIN',
    ),
  });

  final Widget child;
  final bool testeSemLogin;

  @override
  State<PortaoAuthVacatio> createState() => _PortaoAuthState();
}

class _PortaoAuthState extends State<PortaoAuthVacatio> {
  _EstadoPortao _estado = _EstadoPortao.conferindo;
  StreamSubscription<AuthState>? _sub;
  String? _userIdConferido;
  String? _conferenciaEmAndamento;
  final _conferencia = ConferenciaPortaoVacatio();
  bool? _cadastroInicialLanding;
  bool? _abrirFormularioInicialLanding;

  bool _aindaValida(int geracao, String userId) =>
      mounted &&
      _conferencia.valida(
        geracao,
        userId,
        Supabase.instance.client.auth.currentUser?.id,
      );

  /// Regra 639: depois da triagem, confere assinatura e teste
  /// antes de liberar o conteudo. Admin e assinante nunca caem
  /// na tela de teste acabado, falha de leitura libera.
  Future<void> _entrarConferindoAcesso(User user, int geracao) async {
    final decisao = await conferirAcessoEstudos(user);
    if (!_aindaValida(geracao, user.id)) return;
    setState(() => _estado = decisao == DecisaoAcessoEstudos.testeAcabou
        ? _EstadoPortao.testeAcabou
        : _EstadoPortao.app);
  }

  bool get _configurado => supabaseAnonKeyVacatio.isNotEmpty;

  void _abrirContaDaLanding(bool cadastro) {
    setState(() {
      _cadastroInicialLanding = cadastro;
      _abrirFormularioInicialLanding = true;
      _estado = _EstadoPortao.login;
    });
  }

  Widget _landing() => TelaLandingPageEstudos(
        onIniciarJornada: () => _abrirContaDaLanding(true),
        onEntrar: () => _abrirContaDaLanding(false),
      );

  @override
  void initState() {
    super.initState();
    // Trava de release: o define de teste nunca libera build publicada,
    // mesmo se entrar por engano nos defines da build.
    if (widget.testeSemLogin && !kReleaseMode) {
      _estado = _EstadoPortao.app;
      return;
    }
    if (!_configurado) {
      // Regra permanente: nenhuma tela sem login. Build sem a chave
      // publica mostra o bloqueio, nunca libera o aplicativo.
      _estado = _EstadoPortao.configuracao;
      return;
    }
    final auth = Supabase.instance.client.auth;
    // Fase 3: sem sessao conhecida, a landing nasce no primeiro
    // quadro, sem spinner esperando a conferencia. Se a sessao
    // voltar, o ouvinte e a conferencia inicial promovem para o
    // aplicativo. Nenhuma funcao abre sem login.
    if (auth.currentUser == null) _estado = _EstadoPortao.landing;
    _sub = auth.onAuthStateChange.listen((e) {
      if (!mounted) return;
      if (e.event == AuthChangeEvent.passwordRecovery) {
        _conferencia.invalidar();
        _conferenciaEmAndamento = null;
        setState(() => _estado = _EstadoPortao.novaSenha);
        return;
      }
      final user = e.session?.user;
      if (user == null) {
        // Sair invalida qualquer conferencia em voo: ela nao pode
        // terminar depois e liberar o aplicativo sem sessao.
        _conferencia.invalidar();
        _conferenciaEmAndamento = null;
        _userIdConferido = null;
        setState(() => _estado = _EstadoPortao.landing);
      } else if (_estado == _EstadoPortao.login ||
          _estado == _EstadoPortao.landing ||
          _estado == _EstadoPortao.conferindo ||
          _userIdConferido != user.id) {
        unawaited(_conferirOnboarding(user));
      }
    });
    unawaited(_conferirSessaoInicial());
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }

  Future<void> _conferirSessaoInicial() async {
    try {
      final resposta = await Supabase.instance.client.auth
          .getSession()
          .timeout(const Duration(seconds: 4));
      final user = resposta?.user;
      if (!mounted) return;
      // Sessao inicial velha nao disputa com o ouvinte: se a conta
      // atual ja e outra, quem manda e a conferencia dela.
      if (user != null &&
          Supabase.instance.client.auth.currentUser?.id != user.id) {
        return;
      }
      if (user == null) {
        if (_estado == _EstadoPortao.conferindo) {
          setState(() => _estado = _EstadoPortao.landing);
        }
      } else if (_estado == _EstadoPortao.app &&
          _userIdConferido == user.id) {
        // O ouvinte de auth ja conferiu e liberou o Inicio: a
        // sessao inicial chegando depois nao reconfere nem
        // remonta a tela principal.
        return;
      } else {
        await _conferirOnboarding(user);
      }
    } catch (_) {
      if (mounted &&
          (_estado == _EstadoPortao.conferindo ||
              _estado == _EstadoPortao.landing)) {
        final user = Supabase.instance.client.auth.currentUser;
        if (user == null) {
          setState(() => _estado = _EstadoPortao.landing);
        } else {
          unawaited(_conferirOnboarding(user));
        }
      }
    }
  }

  Future<void> _conferirOnboarding(User user) async {
    // A sessao inicial e o ouvinte de auth disparam juntos. Sem esta
    // trava, duas conferencias correm ao mesmo tempo e a que falhar na
    // rede pode sobrescrever a que achou a prova, jogando para a triagem.
    if (_conferenciaEmAndamento == user.id) return;
    final geracao = _conferencia.iniciar(user.id);
    _conferenciaEmAndamento = user.id;
    _userIdConferido = user.id;
    try {
      final prefs = await SharedPreferences.getInstance();
      if (!_aindaValida(geracao, user.id)) return;
      final cache =
          prefs.getString('onboarding_completed:${user.id}') == '1' ||
              prefs.getString('triagem_concluida:${user.id}') == '1';
      final metadados = triagemConcluidaNosMetadados(user.userMetadata);
      final admin = ehEmailAdminVacatio(user.email);
      if (cache || metadados || admin) {
        await _liberarSemTriagem(prefs, user,
            gravarNaConta: !metadados, geracao: geracao);
        return;
      }
      final agora = DateTime.now();
      final contaCriada = DateTime.tryParse(user.createdAt);
      final contaNova = contaCriada != null &&
          agora.difference(contaCriada.toLocal()) <=
              const Duration(hours: 2);
      final recem = sinalCadastroRecente(
              prefs.getString('just_signed_up'), agora) &&
          contaNova;
      // Perfil e triagem sao lidos separados, cada um com suas tentativas.
      // Antes as duas leituras iam juntas: se uma falhasse, por exemplo
      // coluna ou tabela ausente no banco novo, a prova da outra era
      // descartada e a triagem voltava mesmo ja tendo sido feita.
      final leituraPerfil = _conferirPerfil(user.id);
      final leituraTriagem = _conferirRespostaTriagem(user.id);
      final perfil = await leituraPerfil;
      final triagem = await leituraTriagem;
      if (!_aindaValida(geracao, user.id)) return;
      final temPerfil = perfil.prova;
      final temTriagem = triagem.prova;
      // Quem ja pagou nao e barrado pela triagem nem recebe
      // oferta de teste: entra direto, com prova gravada.
      if (perfil.premium) {
        await _liberarSemTriagem(prefs, user,
            gravarNaConta: true, geracao: geracao);
        return;
      }
      final precisa = precisaOnboardingVacatio(
        cacheConcluido: cache,
        recemCadastrado: recem,
        temPerfil: temPerfil,
        temTriagem: temTriagem,
        admin: admin,
        metadadosConta: metadados,
        contaNova: contaNova,
      );
      if (!precisa) {
        await _liberarSemTriagem(prefs, user,
            gravarNaConta: true, geracao: geracao);
        return;
      }
      final leuTudo = perfil.respondeu && triagem.respondeu;
      if (!leuTudo && !recem) {
        // Falha de leitura nao e prova de que a triagem nao foi feita.
        // Conta existente entra e a conferencia se repete no proximo
        // login, em vez de repetir a triagem a cada entrada.
        await prefs.remove('just_signed_up');
        if (_aindaValida(geracao, user.id)) {
          await _entrarConferindoAcesso(user, geracao);
        }
        return;
      }
      if (_aindaValida(geracao, user.id)) {
        setState(() => _estado = _EstadoPortao.onboarding);
      }
    } finally {
      if (_conferenciaEmAndamento == user.id) {
        _conferenciaEmAndamento = null;
      }
    }
  }

  Future<({bool respondeu, bool prova, bool premium})> _conferirPerfil(
      String userId) async {
    final db = Supabase.instance.client;
    // Login nao pode esperar a triagem por segundos: 2 tentativas
    // com teto de 2 s cada, so as colunas que provam a triagem
    // (conferidas no estudos-db em 2026-12-23). Antes eram 3
    // tentativas de 4 s com select('*'), pior caso de 12,8 s
    // segurando a tela de login antes do Inicio.
    for (var i = 0; i < 2; i++) {
      try {
        final perfil = await db
            .from('profiles')
            .select(
                'desktop_onboarding_done_at,onboarding_completed_at,onboarding_tipo,status_perfil,categoria_perfil,genero_perfil,faixa_etaria,objetivo_perfil,dificuldade_perfil,rotina_perfil,interesses,is_premium,plano')
            .eq('id', userId)
            .maybeSingle()
            .timeout(const Duration(seconds: 2));
        return (
          respondeu: true,
          prova: perfilProvaTriagem(perfil),
          premium: valorPremiumVacatio(perfil?['is_premium']) ||
              planoPerfilPremiumVacatio(perfil?['plano']?.toString()),
        );
      } catch (_) {
        if (i < 1) {
          await Future<void>.delayed(const Duration(milliseconds: 250));
        }
      }
    }
    return (respondeu: false, prova: false, premium: false);
  }

  Future<({bool respondeu, bool prova})> _conferirRespostaTriagem(
      String userId) async {
    final db = Supabase.instance.client;
    for (var i = 0; i < 2; i++) {
      try {
        final resposta = await db
            .from('triagem_respostas')
            .select('id')
            .eq('user_id', userId)
            .limit(1)
            .maybeSingle()
            .timeout(const Duration(seconds: 2));
        return (respondeu: true, prova: resposta != null);
      } catch (_) {
        if (i < 1) {
          await Future<void>.delayed(const Duration(milliseconds: 250));
        }
      }
    }
    return (respondeu: false, prova: false);
  }

  Future<void> _liberarSemTriagem(
    SharedPreferences prefs,
    User user, {
    required bool gravarNaConta,
    required int geracao,
  }) async {
    if (!_aindaValida(geracao, user.id)) return;
    // Regra 639: confere acesso antes do Inicio, sem mostrar o
    // conteudo para quem terminou o teste e nao assinou. Gravar
    // o cache no aparelho roda em segundo plano, sem segurar.
    unawaited(_entrarConferindoAcesso(user, geracao));
    unawaited(() async {
      try {
        await Future.wait([
          prefs.setString('onboarding_completed:${user.id}', '1'),
          prefs.setString('triagem_concluida:${user.id}', '1'),
          prefs.remove('just_signed_up'),
        ]);
      } catch (erro, stack) {
        registrarErroEstudos(erro, stack, 'onboarding');
      }
    }());
    if (gravarNaConta) {
      // Sem travar a entrada: a prova sobe para a conta em segundo plano
      // e passa a valer em qualquer aparelho no proximo login.
      unawaited(_persistirConclusaoNaConta(user, geracao));
    }
    unawaited(_reenviarTriagemPendente(prefs, user, geracao));
  }

  Future<void> _persistirConclusaoNaConta(User user, int geracao,
      {String? nome}) async {
    // updateUser grava na sessao atual: sem esta trava, a prova da
    // conta antiga marcaria a triagem da conta nova como concluida.
    if (!_aindaValida(geracao, user.id)) return;
    try {
      await Supabase.instance.client.auth
          .updateUser(UserAttributes(data: {
            ...?user.userMetadata,
            if (nome != null && nome.isNotEmpty) 'display_name': nome,
            'triagem_concluida': true,
            'onboarding_completed': true,
            'onboarding_completed_at':
                DateTime.now().toUtc().toIso8601String(),
          }))
          .timeout(const Duration(seconds: 6));
    } catch (erro, stack) { registrarErroEstudos(erro, stack, 'onboarding'); }
  }

  Future<void> _finalizarTriagem(ResultadoTriagemVacatio r) async {
    final user = Supabase.instance.client.auth.currentUser;
    if (user == null) {
      setState(() => _estado = _EstadoPortao.landing);
      return;
    }
    final geracao = _conferencia.iniciar(user.id);
    setState(() => _estado = _EstadoPortao.salvando);
    final prefs = await SharedPreferences.getInstance();
    if (!_aindaValida(geracao, user.id)) return;
    await prefs.setString('onboarding_completed:${user.id}', '1');
    await prefs.setString('triagem_concluida:${user.id}', '1');
    await prefs.remove('just_signed_up');
    await prefs.remove('triagem_rascunho:${user.id}');
    await salvarResumoTriagemInicio(
      user.id,
      ResumoTriagemInicio(
        categoria: r.categoria,
        dorId: r.dorId,
        objetivoId: r.objetivoId,
        dificuldadeId: r.dificuldadeId,
        rotinaId: r.rotinaId,
      ),
    );

    // Fila de reenvio: se a rede cair, as respostas e o teste
    // ficam pendentes no aparelho e sobem no proximo login,
    // em vez de se perderem com a prova ja marcada.
    await prefs.setString(
      'triagem_pendente:${user.id}',
      jsonEncode({
        'dados': r.payloadRpc(),
        'iniciar_trial': r.iniciarTrial,
      }),
    );
    final salvar = () async {
      final db = Supabase.instance.client;
      // Primeiro a prova na conta, que nao depende de tabela nem de
      // coluna do perfil. E ela que impede a triagem de voltar em outro
      // aparelho, mesmo se o restante falhar.
      await _persistirConclusaoNaConta(user, geracao, nome: r.nome);
      // Jornada Visual grava triagem, perfil e teste numa RPC so.
      // Ela e idempotente no servidor: repetir nao duplica a triagem
      // nem estende os 3 dias. Por isso a segunda tentativa e segura.
      var gravouServidor = false;
      for (var tentativa = 0; tentativa < 2 && !gravouServidor; tentativa++) {
        try {
          final resposta = await db.rpc(
            'concluir_onboarding_jornada_visual_estudos',
            params: {
              'p_dados': r.payloadRpc(),
              'p_iniciar_trial': r.iniciarTrial,
            },
          ).timeout(const Duration(seconds: 4));
          gravouServidor = true;
          final mapa = resposta is Map ? resposta : const {};
          final trial = mapa['trial'] is Map ? mapa['trial'] as Map : const {};
          if (trial['ativo'] == true &&
              trial['iniciado_em'] != null &&
              trial['expira_em'] != null) {
            // Cache local so espelha o servidor, para a tela de planos
            // reconhecer na hora. Quem manda e assinatura_trials_estudos.
            await prefs.setString(
              'vacatio:trial:v2:${user.id}',
              jsonEncode({
                'startedAt': trial['iniciado_em'].toString(),
                'expiresAt': trial['expira_em'].toString(),
              }),
            );
          }
        } catch (erro, stack) {
          registrarErroEstudos(erro, stack, 'onboarding_jornada_visual');
          if (tentativa == 0) {
            await Future<void>.delayed(const Duration(milliseconds: 350));
          }
        }
      }
      if (gravouServidor) {
        await prefs.remove('triagem_pendente:${user.id}');
        return;
      }
      // Reserva sem RPC: grava perfil e triagem direto, como antes.
      // Teste gratuito nunca nasce so no aparelho nesta reserva.
      // profiles.id nao e unico no banco real, upsert criaria
      // linha duplicada. Reserva atualiza e so insere se nao
      // houver linha nenhuma da conta.
      final payload = r.payloadPerfil(DateTime.now());
      try {
        final atualizadas = await db
            .from('profiles')
            .update(payload)
            .eq('id', user.id)
            .select('id');
        if (atualizadas.isEmpty) {
          await db.from('profiles').insert({'id': user.id, ...payload});
        }
      } catch (_) {
        try {
          await db.from('profiles').update({
            'categoria_perfil': r.categoria,
            if (r.nome.isNotEmpty) 'display_name': r.nome,
          }).eq('id', user.id);
        } catch (erro, stack) {
          registrarErroEstudos(erro, stack, 'onboarding');
        }
      }
      try {
        final existente = await db
            .from('triagem_respostas')
            .select('id')
            .eq('user_id', user.id)
            .eq('onboarding_tipo', 'jornada_visual')
            .maybeSingle();
        if (existente == null) {
          await db.from('triagem_respostas').insert(r.payloadTriagem(user.id));
        } else {
          await db
              .from('triagem_respostas')
              .update(r.payloadTriagem(user.id)..remove('user_id'))
              .eq('id', existente['id']);
        }
      } catch (erro, stack) {
        registrarErroEstudos(erro, stack, 'onboarding');
      }
    }();
    await Future.any([
      salvar,
      Future<void>.delayed(
          Duration(milliseconds: r.iniciarTrial ? 9000 : 3500)),
    ]);
    if (!mounted || !_aindaValida(geracao, user.id)) return;
    final desktopWeb =
        kIsWeb && MediaQuery.sizeOf(context).width >= 1024;
    if (desktopWeb) {
      await _entrarConferindoAcesso(user, geracao);
    } else {
      setState(() => _estado = _EstadoPortao.notificacoes);
    }
  }

  /// Respostas que nao subiram por falha de rede tentam de
  /// novo a cada login, ate o servidor confirmar. A RPC e
  /// idempotente, repetir nao duplica nem estende o teste.
  Future<void> _reenviarTriagemPendente(
      SharedPreferences prefs, User user, int geracao) async {
    final chave = 'triagem_pendente:${user.id}';
    final bruto = prefs.getString(chave);
    if (bruto == null || !_aindaValida(geracao, user.id)) return;
    try {
      final dados = jsonDecode(bruto);
      if (dados is! Map) return;
      await Supabase.instance.client.rpc(
        'concluir_onboarding_jornada_visual_estudos',
        params: {
          'p_dados': dados['dados'],
          'p_iniciar_trial': dados['iniciar_trial'] == true,
        },
      ).timeout(const Duration(seconds: 6));
      await prefs.remove(chave);
    } catch (erro, stack) {
      registrarErroEstudos(erro, stack, 'onboarding_pendente');
    }
  }

  /// Pular nao inventa resposta, nao ativa teste e nao grava
  /// triagem. So a prova de conclusao, para nao voltar a cada
  /// login, e a conferencia de acesso normal da regra 639.
  Future<void> _pularTriagem() async {
    final user = Supabase.instance.client.auth.currentUser;
    if (user == null) {
      setState(() => _estado = _EstadoPortao.landing);
      return;
    }
    final geracao = _conferencia.iniciar(user.id);
    final prefs = await SharedPreferences.getInstance();
    if (!_aindaValida(geracao, user.id)) return;
    await Future.wait([
      prefs.setString('onboarding_completed:${user.id}', '1'),
      prefs.setString('triagem_concluida:${user.id}', '1'),
      prefs.remove('just_signed_up'),
      prefs.remove('triagem_rascunho:${user.id}'),
    ]);
    unawaited(_persistirConclusaoNaConta(user, geracao));
    await _entrarConferindoAcesso(user, geracao);
  }

  @override
  Widget build(BuildContext context) {
    switch (_estado) {
      case _EstadoPortao.conferindo:
        return const Scaffold(
          backgroundColor: Color(0xFF0A0B10),
          body: Center(
            child: CircularProgressIndicator(color: _primaria),
          ),
        );
      case _EstadoPortao.landing:
        return _landing();
      case _EstadoPortao.login:
        return TelaLogin(
          cadastroInicial: _cadastroInicialLanding ?? false,
          abrirFormularioInicial: _abrirFormularioInicialLanding ?? false,
          onVoltar: () => setState(() => _estado = _EstadoPortao.landing),
        );
      case _EstadoPortao.configuracao:
        return const Scaffold(
          backgroundColor: Color(0xFF0A0B10),
          body: Center(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Icon(Icons.lock_outline, size: 44, color: _primaria),
                SizedBox(height: 16),
                Text('Entre na sua conta',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w700,
                        color: Colors.white)),
                SizedBox(height: 10),
                Text(
                    'Esta build abriu sem a chave pública do Supabase. '
                    'Por segurança, nenhuma função fica liberada sem login. '
                    'Feche e abra de novo pelo preview atualizado ou use a build publicada.',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 14, height: 1.45, color: _mut)),
              ]),
            ),
          ),
        );
      case _EstadoPortao.onboarding:
        final user = Supabase.instance.client.auth.currentUser;
        if (user == null) return _landing();
        final meta = user.userMetadata;
        return TelaOnboardingVacatio(
          nomeInicial:
              (meta?['full_name'] ?? meta?['name'] ?? '').toString(),
          userId: user.id,
          onFinished: _finalizarTriagem,
          onPular: () => unawaited(_pularTriagem()),
        );
      case _EstadoPortao.salvando:
        return const Scaffold(
          backgroundColor: _paper,
          body: Center(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              CircularProgressIndicator(color: _primaria),
              SizedBox(height: 12),
              Text('Personalizando seus Estudos Jurídicos…',
                  style: TextStyle(fontSize: 14, color: Color(0xFFD4D4D8))),
            ]),
          ),
        );
      case _EstadoPortao.notificacoes:
        return PassoNotificacoesVacatio(
          onDone: (aceitou) {
            final user = Supabase.instance.client.auth.currentUser;
            unawaited(() async {
              try {
                final prefs = await SharedPreferences.getInstance();
                if (user != null) {
                  await prefs.setBool(
                      'notificacoes_escolha:${user.id}', aceitou);
                }
                if (aceitou) {
                  await prefs.setBool('lembrete_ativo', true);
                  final hora = prefs.getInt('lembrete_hora') ?? 19;
                  final minuto = prefs.getInt('lembrete_minuto') ?? 0;
                  await LembreteService.agendarDiario(
                      TimeOfDay(hour: hora, minute: minuto));
                }
              } catch (erro, stack) {
                registrarErroEstudos(erro, stack, 'onboarding_notificacoes');
              }
            }());
            if (user == null) {
              setState(() => _estado = _EstadoPortao.landing);
            } else {
              unawaited(
                  _entrarConferindoAcesso(user, _conferencia.iniciar(user.id)));
            }
          },
        );
      case _EstadoPortao.novaSenha:
        return TelaNovaSenhaVacatio(
          onConcluido: () {
            final user = Supabase.instance.client.auth.currentUser;
            if (user == null) {
              setState(() => _estado = _EstadoPortao.landing);
            } else {
              _userIdConferido = null;
              unawaited(_conferirOnboarding(user));
            }
          },
        );
      case _EstadoPortao.testeAcabou:
        return TelaTesteAcabouEstudos(
          onConferirDeNovo: () {
            final user = Supabase.instance.client.auth.currentUser;
            if (user == null) {
              setState(() => _estado = _EstadoPortao.landing);
            } else {
              setState(() => _estado = _EstadoPortao.conferindo);
              unawaited(
                  _entrarConferindoAcesso(user, _conferencia.iniciar(user.id)));
            }
          },
        );
      case _EstadoPortao.app:
        return widget.child;
    }
  }
}
