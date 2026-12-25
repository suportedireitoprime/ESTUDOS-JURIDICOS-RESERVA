import 'dart:async';
import 'dart:math' as math;

import 'package:just_audio/just_audio.dart';
import 'package:material_ui/material_ui.dart';

import 'design_vacatio.dart' show PesoNormalSemNegritoForcadoEstudos;
import 'r2_compartilhado.dart';
import 'registro_erros.dart';
import 'rolagem_fluida.dart' show MarcaBarraFlutuanteEstudos;
import 'tema_estudos.dart';

/// Animações do Motor 1829 recriadas em Flutter nativo, sem WebView.
///
/// Piloto jogável no admin com duas opções, ordem de Mason em
/// 2026-12-20: Questões, história animada em cenas no Motor 1829,
/// questão da OAB para responder, feedback imediato e revisão
/// alternativa por alternativa, e Definições, um termo explicado em
/// cena, passo a passo, com exemplo, não confunda e base legal. O
/// catálogo nasce como lista de dados para receber as próximas
/// questões e termos sem trocar a mecânica da tela.
class TelaAdminAnimacoesMotor1829 extends StatefulWidget {
  const TelaAdminAnimacoesMotor1829({super.key, this.audioAtivo = true});

  /// Desligado só em teste, onde não existe canal de áudio do aparelho.
  final bool audioAtivo;

  @override
  State<TelaAdminAnimacoesMotor1829> createState() =>
      _TelaAdminAnimacoesMotor1829State();
}

enum _FaseAnimacao { catalogo, historia, pergunta, feedback, revisao, fim }

enum _OpcaoAnimacaoAdmin { questoes, definicoes }

class _TermoAnimado {
  const _TermoAnimado({
    required this.nome,
    required this.area,
    required this.oQueE,
    required this.exemplo,
    required this.naoConfunda,
    required this.base,
  });

  final String nome;
  final String area;
  final String oQueE;
  final String exemplo;
  final String naoConfunda;
  final String base;
}

const _termosAnimados = <_TermoAnimado>[
  _TermoAnimado(
    nome: 'Habeas corpus',
    area: 'Direito Constitucional',
    oQueE:
        'É o remédio que protege a liberdade de ir e vir quando alguém '
        'sofre, ou está ameaçado de sofrer, violência ou coação ilegal.',
    exemplo:
        'A pessoa está presa sem ordem válida ou além do prazo legal. '
        'O habeas corpus pede ao juiz que faça cessar a ilegalidade.',
    naoConfunda:
        'Não confunda com mandado de segurança, que protege direito '
        'líquido e certo não amparado por habeas corpus nem habeas data.',
    base: 'CF, art. 5º, LXVIII.',
  ),
  _TermoAnimado(
    nome: 'Fornecedor imediato',
    area: 'Direito do Consumidor',
    oQueE:
        'É quem entrega o produto direto ao consumidor, por exemplo quem '
        'pesa ou mede na hora da venda.',
    exemplo:
        'O feirante pesa os grãos em balança não aferida e entrega menos '
        'do que o cobrado. Ele responde pelo vício de quantidade.',
    naoConfunda:
        'Não confunda com o fabricante do produto lacrado. No peso '
        'medido na hora, quem responde é quem pesou.',
    base: 'CDC, art. 19, § 2º.',
  ),
  _TermoAnimado(
    nome: 'Presunção de inocência',
    area: 'Direito Processual Penal',
    oQueE:
        'Ninguém é considerado culpado até o trânsito em julgado de '
        'sentença penal condenatória.',
    exemplo:
        'A pessoa responde ao processo e ainda não pode ser tratada como '
        'condenada antes da decisão final.',
    naoConfunda:
        'Não confunda com impunidade. Medidas cautelares fundamentadas '
        'podem existir durante o processo, sem antecipar a culpa.',
    base: 'CF, art. 5º, LVII.',
  ),
];

class _CenaAnimacao {
  const _CenaAnimacao(
    this.titulo,
    this.legenda,
    this.fala,
    this.quemFala, {
    this.audio,
    this.duracao = const Duration(milliseconds: 4500),
  });
  final String titulo;
  final String legenda;
  final String fala;
  final String quemFala;
  final String? audio;
  final Duration duracao;
}

class _RevisaoAnimacao {
  const _RevisaoAnimacao(this.titulo, this.texto, this.base, {this.audio});
  final String titulo;
  final String texto;
  final String base;
  final String? audio;
}

class _QuestaoAnimacao {
  const _QuestaoAnimacao({
    required this.id,
    required this.selo,
    required this.area,
    required this.titulo,
    required this.resumo,
    required this.enunciado,
    required this.gabarito,
    required this.cenas,
    required this.alternativas,
    required this.revisao,
    required this.fim,
  });
  final String id;
  final String selo;
  final String area;
  final String titulo;
  final String resumo;
  final String enunciado;
  final String gabarito;
  final List<_CenaAnimacao> cenas;
  final List<_AlternativaAnimacao> alternativas;
  final List<_RevisaoAnimacao> revisao;
  final String fim;
}

class _AlternativaAnimacao {
  const _AlternativaAnimacao(
    this.letra,
    this.texto,
    this.explicacao, {
    this.base = 'CDC, art. 19, § 2º',
    this.audio,
  });
  final String letra;
  final String texto;
  final String explicacao;
  final String base;
  final String? audio;
}

const _cenasBalanca = <_CenaAnimacao>[
  _CenaAnimacao(
    'A feira acorda',
    'Antônio vende hortifrúti há mais de 40 anos. Os clientes chegam cedo pelas verduras frescas.',
    'Verdura fresquinha, freguesa!',
    'Antônio',
  ),
  _CenaAnimacao(
    'A pesagem',
    'Maria compra grãos pesados na hora, na balança do comerciante.',
    'Um quilo, por favor.',
    'Maria',
  ),
  _CenaAnimacao(
    'A desconfiança em casa',
    'Na balança caseira, Maria percebe uma divergência de peso.',
    'Ué, veio menos do que eu paguei?',
    'Maria',
  ),
  _CenaAnimacao(
    'A fiscalização confirma',
    'O órgão oficial confirma: a balança estava descalibrada e sem aferição oficial.',
    'Instrumento fora do padrão oficial.',
    'Fiscal',
  ),
  _CenaAnimacao(
    'Quem pesou, responde',
    'O vício é de quantidade e nasceu na pesagem feita pelo fornecedor imediato.',
    'Quem pesou foi o Antônio.',
    'Maria',
  ),
  _CenaAnimacao(
    'A pegadinha',
    'Responsabilidade objetiva não significa ausência de excludentes. Guarde isso para responder.',
    'Objetiva não é sem excludentes.',
    'Maria',
  ),
];

const _alternativasBalanca = <_AlternativaAnimacao>[
  _AlternativaAnimacao(
    'A',
    'Trata-se de responsabilidade civil solidária, podendo Maria acionar tanto o comerciante quanto os produtores.',
    'Não é solidária neste caso. O CDC, art. 19, § 2º, concentra a responsabilidade no fornecedor imediato quando ele faz a pesagem com instrumento não aferido.',
  ),
  _AlternativaAnimacao(
    'B',
    'Trata-se de responsabilidade civil subsidiária, pois o comerciante só responde se os demais fornecedores não forem identificados.',
    'Não é subsidiária. A regra do art. 19, § 2º, do CDC não manda esperar os demais fornecedores: quem pesou responde diretamente.',
  ),
  _AlternativaAnimacao(
    'C',
    'Trata-se de responsabilidade civil exclusiva do comerciante, na qualidade de fornecedor imediato.',
    'Correta. Pelo CDC, art. 19, § 2º, no vício de quantidade, o fornecedor imediato que pesa com instrumento não aferido responde exclusivamente.',
  ),
  _AlternativaAnimacao(
    'D',
    'Trata-se de responsabilidade civil objetiva, motivo pelo qual inexistem excludentes de responsabilidade.',
    'A pegadinha está no fim. Mesmo na responsabilidade objetiva existem excludentes, como as do CDC, art. 12, § 3º.',
  ),
];

const _baseAudioJoao =
    '$r2BaseCompartilhado/animacoes/joao-e-a-bicicleta-identica/motor-novo';

_CenaAnimacao _cenaJoao(
  int numero,
  String titulo,
  String legenda,
  String fala,
  String quemFala,
  double segundos,
) => _CenaAnimacao(
  titulo,
  legenda,
  fala,
  quemFala,
  audio: '$_baseAudioJoao/n$numero.mp3',
  duracao: Duration(milliseconds: (segundos * 1000).round()),
);

final _cenasJoao = <_CenaAnimacao>[
  _cenaJoao(1, 'Ele levou a bicicleta dela', 'Ele levou a bicicleta dela, pedalou para casa tranquilo e, dias depois, foi parar na delegacia. Isso foi furto?', '', '', 8.26),
  _cenaJoao(2, 'João sai de casa', 'João mora em Ipanema e, há dois anos, faz futevôlei no Leblon, três vezes por semana.', 'Três vezes por semana, sem falta.', 'João', 9.59),
  _cenaJoao(3, 'A bicicleta dele', 'Ele sempre vai na bicicleta elétrica preta, marca Bike Legal, banco de couro marrom. Conhecia cada detalhe dela.', '', '', 8.34),
  _cenaJoao(4, 'Chegada ao Leblon', 'No Leblon, ele estacionou no bicicletário, travou a roda e entrou para treinar.', 'Bora, João! Hoje tem jogo bom.', 'Rafael', 8.83),
  _cenaJoao(5, 'Treino de futevôlei', 'O treino foi puxado. Corrida na areia, salto na rede e defesa no peito.', 'Sobe firme e volta rápido!', 'Rafael', 8.23),
  _cenaJoao(6, 'Duas idênticas', 'Fernanda chegou e estacionou ao lado uma bicicleta idêntica. Mesma marca, mesma cor, mesmo banco.', '', '', 8.06),
  _cenaJoao(7, 'A troca', 'Cansado, João voltou, destravou a bicicleta idêntica achando que era a dele e montou.', 'Bom treino, João. Até quarta!', 'Rafael', 8.71),
  _cenaJoao(8, 'Volta para casa', 'Sem perceber a troca, ele pedalou sentado para Ipanema, mãos no guidão, bem tranquilo.', '', '', 6.14),
  _cenaJoao(9, 'Fernanda percebe', 'Fernanda voltou e a bicicleta dela tinha sumido. A do João continuava lá.', 'Cadê a minha bicicleta? Essa não é a minha!', 'Fernanda', 8.59),
  _cenaJoao(10, 'A câmera viu', 'A câmera de segurança gravou tudo e mostrou João levando a bicicleta de Fernanda.', 'É ele! Ele levou a minha!', 'Fernanda', 8.43),
  _cenaJoao(11, 'A intimação', 'Dias depois, o policial André bateu na porta com a intimação por possível furto.', 'O senhor precisa comparecer à delegacia.', 'André', 12.44),
  _cenaJoao(12, 'Na delegacia', 'João entrou na delegacia e contou que pegou a bicicleta achando que era a dele.', 'Eu juro, era igualzinha à minha.', 'João', 11.92),
  _cenaJoao(13, 'Você é o advogado', 'Lado a lado, as duas eram iguais. Só mudava o dono. Você é o advogado. O que aconteceu, juridicamente?', '', '', 7.54),
];

const _alternativasJoao = <_AlternativaAnimacao>[
  _AlternativaAnimacao(
    'A',
    'erro de tipo essencial.',
    'Certa. João achou que a bicicleta era dele, então faltou conhecer o elemento coisa alheia, e o dolo caiu.',
    base: 'CP, art. 20, caput, e art. 155',
    audio: '$_baseAudioJoao/feedback-a.mp3',
  ),
  _AlternativaAnimacao(
    'B',
    'erro de tipo acidental.',
    'Não é essa. O erro não foi detalhe secundário. Foi sobre a bicicleta ser de outra pessoa, centro do furto.',
    base: 'CP, art. 20, caput',
    audio: '$_baseAudioJoao/feedback-b.mp3',
  ),
  _AlternativaAnimacao(
    'C',
    'estado de necessidade.',
    'Não é essa. Não havia perigo atual para afastar pegando a bicicleta. Foi só confusão entre iguais.',
    base: 'CP, art. 24',
    audio: '$_baseAudioJoao/feedback-c.mp3',
  ),
  _AlternativaAnimacao(
    'D',
    'erro de proibição direto.',
    'Não é essa. João não achou furtar permitido. Ele errou sobre de quem era a bicicleta.',
    base: 'CP, art. 21',
    audio: '$_baseAudioJoao/feedback-d.mp3',
  ),
];

final _revisaoJoao = <_RevisaoAnimacao>[
  _RevisaoAnimacao('Rebobinando', 'Vamos rebobinar. O decisivo é separar o fato do que João acreditava.', 'CP, art. 20, caput', audio: '$_baseAudioJoao/r0.mp3'),
  _RevisaoAnimacao('Fato contra crença', 'De fato, ele levou uma bicicleta alheia. Na cabeça dele, era a bicicleta dele.', 'CP, art. 155, coisa alheia móvel', audio: '$_baseAudioJoao/r1.mp3'),
  _RevisaoAnimacao('Artigo 155', 'O artigo cento e cinquenta e cinco exige subtrair coisa alheia móvel. Ser alheia é elemento do furto.', 'CP, art. 155', audio: '$_baseAudioJoao/r2.mp3'),
  _RevisaoAnimacao('Artigo 20', 'O artigo vinte, caput, diz que o erro sobre elemento do tipo exclui o dolo. Sem dolo, e sem furto culposo, não há furto.', 'CP, art. 20, caput', audio: '$_baseAudioJoao/r3.mp3'),
  _RevisaoAnimacao('A certa, B errada', 'Letra A certa, erro de tipo essencial. A letra B erra, não foi detalhe secundário, foi o centro do tipo.', 'CP, art. 20, caput', audio: '$_baseAudioJoao/r4.mp3'),
  _RevisaoAnimacao('C e D erradas', 'A letra C erra, sem perigo atual não há estado de necessidade. A letra D erra, ele não achou furtar permitido, errou sobre o dono.', 'CP, arts. 24 e 21', audio: '$_baseAudioJoao/r5.mp3'),
  _RevisaoAnimacao('Regra para guardar', 'Guarde a regra. Errou sobre o fato que forma o crime, pense em erro de tipo essencial. Gabarito, letra A.', 'CP, art. 20, caput', audio: '$_baseAudioJoao/r6.mp3'),
];

final _questoesAnimacao = <_QuestaoAnimacao>[
  _QuestaoAnimacao(
    id: 'balanca',
    selo: 'OAB XIX Q47',
    area: 'Direito do Consumidor',
    titulo: 'Balança da Feira',
    resumo: 'Antônio, Maria, a balança descalibrada e a responsabilidade de quem pesou.',
    enunciado: 'Maria buscou ser ressarcida pelo vício de quantidade dos produtos. Com base na hipótese, assinale a afirmativa correta.',
    gabarito: 'C',
    cenas: _cenasBalanca,
    alternativas: _alternativasBalanca,
    revisao: [
      for (final a in _alternativasBalanca)
        _RevisaoAnimacao(
          a.letra == 'C' ? 'Alternativa correta' : 'Por que não serve',
          '${a.letra}) ${a.texto}\n\n${a.explicacao}',
          a.base,
        ),
    ],
    fim: 'Quem pesa com instrumento não aferido responde exclusivamente pelo vício de quantidade.',
  ),
  _QuestaoAnimacao(
    id: 'joao',
    selo: 'OAB XLIII Q60',
    area: 'Direito Penal',
    titulo: 'João e a Bicicleta Idêntica',
    resumo: 'Duas bicicletas iguais, uma troca sem perceber, a câmera e a delegacia. Foi furto?',
    enunciado: 'João mora em Ipanema e, há dois anos, faz aula de futevôlei na praia do Leblon, três vezes por semana. João sempre realiza tal trajeto em sua bicicleta elétrica, da marca Bike legal, cor preta com banco de couro marrom.\n\nNo mês passado, ao final do treino, João pegou uma bicicleta elétrica idêntica à sua e voltou para casa. Dias depois, João foi intimado a comparecer à Delegacia de Polícia para prestar declarações sobre um possível crime de furto, uma vez que o circuito de câmeras permitiu identificar que João havia levado a bicicleta de uma moça de nome Fernanda.\n\nNo caso narrado, é correto afirmar que João agiu diante de',
    gabarito: 'A',
    cenas: _cenasJoao,
    alternativas: _alternativasJoao,
    revisao: _revisaoJoao,
    fim: 'Errou sobre o fato que forma o crime, pense em erro de tipo essencial.',
  ),
];

class _TelaAdminAnimacoesMotor1829State
    extends State<TelaAdminAnimacoesMotor1829>
    with SingleTickerProviderStateMixin {
  late final AnimationController _relogio;
  Timer? _avanco;
  Timer? _avancoDefinicao;
  _OpcaoAnimacaoAdmin _opcaoEscolhida = _OpcaoAnimacaoAdmin.questoes;
  int _termo = 0;
  int _passoDefinicao = 0;
  bool _tocandoDefinicao = false;
  _FaseAnimacao _fase = _FaseAnimacao.catalogo;
  int _cena = 0;
  int _revisao = 0;
  bool _tocando = false;
  String? _resposta;
  int _tentativas = 0;
  int _acertos = 0;
  int _questao = 0;
  bool _mudo = false;
  bool _transcricao = false;
  double _velocidade = 1.05;
  AudioPlayer? _player;
  AudioPlayer? _sfx;
  double _segundosAcumuladosCena = 0;
  Duration? _ultimoElapsedRelogio;
  double get _segundosCena => _segundosAcumuladosCena;
  void _reiniciarRelogioCena() {
    _segundosAcumuladosCena = 0;
    _ultimoElapsedRelogio = _relogio.lastElapsedDuration;
  }
  void _congelarRelogioCena() {
    _ultimoElapsedRelogio = null;
  }
  void _avancarRelogioCena() {
    if (!_tocando || _fase != _FaseAnimacao.historia) return;
    final atual = _relogio.lastElapsedDuration;
    final anterior = _ultimoElapsedRelogio;
    _ultimoElapsedRelogio = atual;
    if (atual == null || anterior == null) return;
    var delta = atual - anterior;
    if (delta.isNegative) delta += _relogio.duration ?? Duration.zero;
    _segundosAcumuladosCena +=
        delta.inMicroseconds / 1000000 * _velocidade;
  }
  _QuestaoAnimacao get _q => _questoesAnimacao[_questao];

  bool get _reduzMovimento => MediaQuery.disableAnimationsOf(context);

  @override
  void initState() {
    super.initState();
    _relogio = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3600),
    )..addListener(_avancarRelogioCena);
  }

  @override
  void dispose() {
    _avanco?.cancel();
    _avancoDefinicao?.cancel();
    _player?.dispose();
    _sfx?.dispose();
    _relogio.dispose();
    super.dispose();
  }

  void _agendarAvanco() {
    _avanco?.cancel();
    if (!_tocando || _fase != _FaseAnimacao.historia) return;
    final cena = _q.cenas[_cena];
    _avanco = Timer(
      Duration(
        milliseconds: (cena.duracao.inMilliseconds / _velocidade).round(),
      ),
      () {
        if (mounted && _tocando) _proximaCena();
      },
    );
  }

  List<(String, String, IconData)> get _passosDefinicao {
    final termo = _termosAnimados[_termo];
    return [
      ('O que é', termo.oQueE, Icons.lightbulb_outline),
      ('Exemplo', termo.exemplo, Icons.play_circle_outline),
      ('Não confunda', termo.naoConfunda, Icons.warning_amber_outlined),
      ('Base legal', termo.base, Icons.gavel_outlined),
    ];
  }

  void _agendarAvancoDefinicao() {
    _avancoDefinicao?.cancel();
    if (!_tocandoDefinicao ||
        _opcaoEscolhida != _OpcaoAnimacaoAdmin.definicoes) {
      return;
    }
    _avancoDefinicao = Timer(const Duration(milliseconds: 3600), () {
      if (!mounted || !_tocandoDefinicao) return;
      if (_passoDefinicao < _passosDefinicao.length - 1) {
        setState(() => _passoDefinicao++);
        _agendarAvancoDefinicao();
      } else {
        setState(() => _tocandoDefinicao = false);
        _relogio.stop();
      }
    });
  }

  Future<void> _tocarAudio(String? url) async {
    if (!widget.audioAtivo || url == null) return;
    try {
      final player = _player ??= AudioPlayer();
      await player.setUrl(url, preload: false);
      await player.setSpeed(_velocidade);
      await player.setVolume(_mudo ? 0 : 1);
      unawaited(player.play());
    } catch (_) {
      // Sem rede o palco continua e a legenda conta a cena.
    }
  }

  Future<void> _tocarSfx(String nome) async {
    if (!widget.audioAtivo || _mudo || _q.id != 'joao') return;
    try {
      final player = _sfx ??= AudioPlayer();
      await player.setUrl('$r2BaseCompartilhado/animacoes/joao-e-a-bicicleta-identica/$nome', preload: false);
      await player.setVolume(0.35);
      unawaited(player.play());
    } catch (erro, stack) {
      registrarErroEstudos(erro, stack, 'admin_animacoes-sfx');
    }
  }

  Future<void> _pararAudio() async {
    try {
      await _player?.pause();
    } catch (erro, stack) {
      registrarErroEstudos(erro, stack, 'admin_animacoes-pause');
    }
  }

  void _escolherOpcao(_OpcaoAnimacaoAdmin opcao) {
    setState(() => _opcaoEscolhida = opcao);
    if (opcao == _OpcaoAnimacaoAdmin.definicoes) {
      _tocandoDefinicao = !_reduzMovimento;
      if (_tocandoDefinicao) {
        _relogio.repeat();
        _agendarAvancoDefinicao();
      }
    } else {
      _tocandoDefinicao = false;
      _avancoDefinicao?.cancel();
      _relogio.stop();
    }
  }

  void _alternarPlayDefinicao() {
    setState(() => _tocandoDefinicao = !_tocandoDefinicao);
    if (_tocandoDefinicao) {
      if (_passoDefinicao >= _passosDefinicao.length - 1) {
        _passoDefinicao = 0;
      }
      if (!_reduzMovimento) _relogio.repeat();
      _agendarAvancoDefinicao();
    } else {
      _relogio.stop();
      _avancoDefinicao?.cancel();
    }
  }

  void _comecar([int questao = 0]) {
    _avancoDefinicao?.cancel();
    _tocandoDefinicao = false;
    setState(() {
      _questao = questao;
      _fase = _FaseAnimacao.historia;
      _cena = 0;
      _resposta = null;
      _tocando = !_reduzMovimento;
    });
    _reiniciarRelogioCena();
    if (_tocando) {
      _relogio.repeat();
      _agendarAvanco();
    }
    unawaited(_tocarAudio(_q.cenas.first.audio));
    unawaited(_tocarSfx('sfx-whoosh.mp3'));
  }

  void _alternarPlay() {
    if (_tocando) _congelarRelogioCena();
    setState(() => _tocando = !_tocando);
    if (_tocando) {
      _ultimoElapsedRelogio = _relogio.lastElapsedDuration;
      if (!_reduzMovimento) _relogio.repeat();
      _agendarAvanco();
      unawaited(_player?.play() ?? Future.value());
    } else {
      _relogio.stop();
      _avanco?.cancel();
      unawaited(_pararAudio());
    }
  }

  void _proximaCena() {
    if (_cena >= _q.cenas.length - 1) {
      _avanco?.cancel();
      _relogio.stop();
      setState(() {
        _fase = _FaseAnimacao.pergunta;
        _tocando = false;
      });
      unawaited(_pararAudio());
      unawaited(_tocarSfx('sfx-pop.mp3'));
      return;
    }
    setState(() => _cena++);
    _reiniciarRelogioCena();
    _agendarAvanco();
    unawaited(_tocarAudio(_q.cenas[_cena].audio));
    unawaited(_tocarSfx('sfx-passo.mp3'));
  }

  void _cenaAnterior() {
    if (_cena == 0) return;
    setState(() => _cena--);
    _reiniciarRelogioCena();
    _agendarAvanco();
    unawaited(_tocarAudio(_q.cenas[_cena].audio));
  }

  void _conferir() {
    if (_resposta == null) return;
    setState(() {
      _tentativas++;
      if (_resposta == _q.gabarito) _acertos++;
      _fase = _FaseAnimacao.feedback;
    });
    final escolhida = _q.alternativas.firstWhere((a) => a.letra == _resposta);
    unawaited(_tocarAudio(escolhida.audio));
    unawaited(
      _tocarSfx(_resposta == _q.gabarito ? 'sfx-ding.mp3' : 'sfx-erro.mp3'),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: corFundo,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            const MarcaBarraFlutuanteEstudos.cabecalhoFixo(),
            _cabecalho(context),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
                children: [
                  if (_fase == _FaseAnimacao.catalogo)
                    _catalogo()
                  else ...[
                    _palco(),
                    const SizedBox(height: 14),
                    if (_fase == _FaseAnimacao.historia) _controlesHistoria(),
                    if (_fase == _FaseAnimacao.pergunta) _pergunta(),
                    if (_fase == _FaseAnimacao.feedback) _feedback(),
                    if (_fase == _FaseAnimacao.revisao) _revisaoWidget(),
                    if (_fase == _FaseAnimacao.fim) _fim(),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _cabecalho(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: corFundo,
        border: Border(bottom: BorderSide(color: corBorda)),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 64),
        child: Row(
          children: [
            BotaoVoltarEstudos(onPressed: () => Navigator.pop(context)),
            const Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Animações',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w600,
                      color: corTexto,
                    ),
                  ),
                  Text(
                    'Motor 1829 em Flutter',
                    style: TextStyle(fontSize: 11.5, color: corMutedTexto),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 48),
          ],
        ),
      ),
    );
  }

  Widget _catalogo() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Duas formas de praticar',
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w600,
            color: corTexto,
          ),
        ),
        const SizedBox(height: 6),
        const Text(
          'Questões para responder dentro da história, ou Definições '
          'explicadas em cena, passo a passo.',
          style: TextStyle(fontSize: 13.5, height: 1.4, color: corMutedTexto),
        ),
        const SizedBox(height: 12),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: _opcaoAnimacao(
                chave: const Key('animacao-opcao-questoes'),
                icone: Icons.quiz_outlined,
                titulo: 'Questões',
                descricao: 'Motor 1829, responder e praticar',
                opcao: _OpcaoAnimacaoAdmin.questoes,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _opcaoAnimacao(
                chave: const Key('animacao-opcao-definicoes'),
                icone: Icons.menu_book_outlined,
                titulo: 'Definições',
                descricao: 'Um termo explicado em cena',
                opcao: _OpcaoAnimacaoAdmin.definicoes,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        if (_opcaoEscolhida == _OpcaoAnimacaoAdmin.questoes)
          _catalogoQuestoes()
        else
          _definicoes(),
      ],
    );
  }

  Widget _opcaoAnimacao({
    required Key chave,
    required IconData icone,
    required String titulo,
    required String descricao,
    required _OpcaoAnimacaoAdmin opcao,
  }) {
    final selecionada = _opcaoEscolhida == opcao;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        key: chave,
        borderRadius: BorderRadius.circular(16),
        onTap: () => _escolherOpcao(opcao),
        child: AnimatedContainer(
          duration: _reduzMovimento
              ? Duration.zero
              : const Duration(milliseconds: 220),
          constraints: const BoxConstraints(minHeight: 88),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: selecionada ? corPrincipal.withValues(alpha: 0.16) : corCard,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: selecionada ? corPrincipal : corBorda,
              width: selecionada ? 1.6 : 1,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                icone,
                size: 26,
                color: selecionada ? corPrincipalClara : corMutedTexto,
              ),
              const SizedBox(height: 8),
              Text(
                titulo,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: corTexto,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                descricao,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 11.5, color: corMutedTexto),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _catalogoQuestoes() {
    // Contagem real do catalogo na abertura, com todas as questoes
    // visiveis juntas na primeira tela, sem rolar para cacar a nova.
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 2,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(
              '${_questoesAnimacao.length} questões animadas',
              key: const Key('animacao-contagem-questoes'),
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: corTexto,
              ),
            ),
            const Text(
              'Todas aqui, sem rolar',
              style: TextStyle(fontSize: 12, color: corMutedTexto),
            ),
          ],
        ),
        const SizedBox(height: 10),
        for (var i = 0; i < _questoesAnimacao.length; i++) ...[
          _cartaoQuestao(i),
          if (i < _questoesAnimacao.length - 1) const SizedBox(height: 10),
        ],
      ],
    );
  }

  Widget _cartaoQuestao(int indice) {
    final q = _questoesAnimacao[indice];
    return Container(
      key: Key('animacao-cartao-${q.id}'),
      decoration: BoxDecoration(
        color: corCard,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: corBorda),
      ),
      padding: const EdgeInsets.all(14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  q.area,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: corPrincipalClara,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  q.titulo,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 20,
                    height: 1.15,
                    fontWeight: FontWeight.w600,
                    color: corTexto,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  q.resumo,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13,
                    height: 1.4,
                    color: corMutedTexto,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    _SeloAnimacao(q.selo),
                    _SeloAnimacao('${q.cenas.length} cenas'),
                    if (q.id == 'joao') const _SeloAnimacao('Narrado 1,05x'),
                  ],
                ),
                if (_tentativas > 0 && indice == 0) ...[
                  const SizedBox(height: 8),
                  Text(
                    'Histórico nesta abertura: $_acertos de $_tentativas acertos.',
                    style: const TextStyle(
                      fontSize: 12.5,
                      color: corVerdeClaro,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 12),
          Semantics(
            button: true,
            label: 'Assistir e praticar ${q.titulo}',
            child: FilledButton(
              key: Key(
                q.id == 'balanca'
                    ? 'animacao-assistir-praticar'
                    : 'animacao-assistir-${q.id}',
              ),
              onPressed: () => _comecar(indice),
              style: FilledButton.styleFrom(
                minimumSize: const Size(64, 64),
                padding: const EdgeInsets.symmetric(
                  horizontal: 8,
                  vertical: 8,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              child: const Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.play_arrow, size: 26),
                  SizedBox(height: 2),
                  Text('Assistir', style: TextStyle(fontSize: 11.5)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _definicoes() {
    final termo = _termosAnimados[_termo];
    final passos = _passosDefinicao;
    final passo = passos[_passoDefinicao];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (var i = 0; i < _termosAnimados.length; i++)
              ChoiceChip(
                key: Key('animacao-termo-$i'),
                label: Text(_termosAnimados[i].nome),
                selected: _termo == i,
                onSelected: (_) {
                  setState(() {
                    _termo = i;
                    _passoDefinicao = 0;
                  });
                  _agendarAvancoDefinicao();
                },
                selectedColor: corPrincipal,
                backgroundColor: corCard,
                labelStyle: TextStyle(
                  color: _termo == i ? Colors.white : corTexto,
                  fontWeight: FontWeight.w600,
                ),
                side: BorderSide(color: _termo == i ? corPrincipal : corBorda),
              ),
          ],
        ),
        const SizedBox(height: 14),
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: Column(
              children: [
                const _FitaAtencaoAnimacao(),
                const SizedBox(height: 6),
                AspectRatio(
                  aspectRatio: 5 / 7,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(24),
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        // Palco isolado: repintar a cena nao
                        // repinta selo e titulo, regra 613.
                        RepaintBoundary(
                          child: AnimatedBuilder(
                            animation: _relogio,
                            builder: (context, _) => CustomPaint(
                              painter: _PalcoDefinicaoPainter(
                                tempo: _reduzMovimento ? 0.35 : _relogio.value,
                              ),
                            ),
                          ),
                        ),
                        Positioned(
                          left: 16,
                          right: 16,
                          top: 24,
                          child: Column(
                            children: [
                              _SeloAnimacao(termo.area, escuro: true),
                              const SizedBox(height: 12),
                              Text(
                                termo.nome,
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  fontSize: 34,
                                  height: 1.1,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.white,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Positioned(
                          left: 14,
                          right: 14,
                          bottom: 14,
                          child: AnimatedSwitcher(
                            duration: _reduzMovimento
                                ? Duration.zero
                                : const Duration(milliseconds: 320),
                            child: Container(
                              key: ValueKey(
                                'animacao-definicao-$_termo-$_passoDefinicao',
                              ),
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                color: const Color(0xE61B1B1F),
                                borderRadius: BorderRadius.circular(16),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Row(
                                    children: [
                                      Icon(
                                        passo.$3,
                                        size: 20,
                                        color: corAmareloClaro,
                                      ),
                                      const SizedBox(width: 8),
                                      Text(
                                        passo.$1,
                                        style: const TextStyle(
                                          fontSize: 15,
                                          fontWeight: FontWeight.w700,
                                          color: Colors.white,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    passo.$2,
                                    style: const TextStyle(
                                      fontSize: 14,
                                      height: 1.4,
                                      color: Colors.white,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                const _FitaAtencaoAnimacao(),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        LinearProgressIndicator(
          value: (_passoDefinicao + 1) / passos.length,
          minHeight: 6,
          borderRadius: BorderRadius.circular(99),
          color: corPrincipal,
          backgroundColor: corMuted,
        ),
        const SizedBox(height: 12),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            IconButton.filledTonal(
              key: const Key('animacao-definicao-anterior'),
              onPressed: _passoDefinicao == 0
                  ? null
                  : () {
                      setState(() => _passoDefinicao--);
                      _agendarAvancoDefinicao();
                    },
              icon: const Icon(Icons.skip_previous),
              tooltip: 'Passo anterior',
            ),
            const SizedBox(width: 12),
            FilledButton.icon(
              key: const Key('animacao-definicao-play-pause'),
              onPressed: _alternarPlayDefinicao,
              icon: Icon(_tocandoDefinicao ? Icons.pause : Icons.play_arrow),
              label: Text(_tocandoDefinicao ? 'Pausar' : 'Continuar'),
            ),
            const SizedBox(width: 12),
            IconButton.filledTonal(
              key: const Key('animacao-definicao-proximo'),
              onPressed: _passoDefinicao >= passos.length - 1
                  ? null
                  : () {
                      setState(() => _passoDefinicao++);
                      _agendarAvancoDefinicao();
                    },
              icon: const Icon(Icons.skip_next),
              tooltip: 'Próximo passo',
            ),
          ],
        ),
        const SizedBox(height: 6),
        Text(
          'Passo ${_passoDefinicao + 1} de ${passos.length}',
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 12, color: corMutedTexto),
        ),
        const SizedBox(height: 14),
        for (var i = 0; i < passos.length; i++) ...[
          Material(
            color: Colors.transparent,
            child: InkWell(
              key: Key('animacao-definicao-passo-$i'),
              borderRadius: BorderRadius.circular(14),
              onTap: () {
                setState(() => _passoDefinicao = i);
                _agendarAvancoDefinicao();
              },
              child: AnimatedContainer(
                duration: _reduzMovimento
                    ? Duration.zero
                    : const Duration(milliseconds: 220),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: _passoDefinicao == i
                      ? corPrincipal.withValues(alpha: 0.14)
                      : corCard,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: _passoDefinicao == i ? corPrincipal : corBorda,
                  ),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      passos[i].$3,
                      size: 22,
                      color: _passoDefinicao == i
                          ? corPrincipalClara
                          : corMutedTexto,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            passos[i].$1,
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: corTexto,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            passos[i].$2,
                            style: const TextStyle(
                              fontSize: 13,
                              height: 1.4,
                              color: corMutedTexto,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 10),
        ],
      ],
    );
  }

  Widget _palco() {
    final cena = _q.cenas[_cena];
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 520),
        child: Column(
          children: [
            const _FitaAtencaoAnimacao(),
            const SizedBox(height: 6),
            RepaintBoundary(
              key: const Key('animacao-palco-boundary'),
              child: AspectRatio(
              key: const Key('animacao-palco'),
              aspectRatio: 5 / 7,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(24),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    AnimatedBuilder(
                      animation: _relogio,
                      builder: (context, _) => CustomPaint(
                        painter: _q.id == 'joao'
                            ? _PalcoJoaoPainter(
                                cena: _cena,
                                tempo: _reduzMovimento
                                    ? _q.cenas[_cena].duracao.inMilliseconds /
                                          2000
                                    : _segundosCena,
                              )
                            : _PalcoBalancaPainter(
                                cena: _cena,
                                tempo: _reduzMovimento
                                    ? 0.35
                                    : (_segundosCena % 3.6) / 3.6,
                              ),
                      ),
                    ),
                  ],
                ),
              ),
              ),
            ),
            const SizedBox(height: 6),
            const _FitaAtencaoAnimacao(),
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xFF2E3036),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          cena.titulo,
                          style: const TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                      ),
                      _SeloAnimacao(
                        'Cena ${_cena + 1} de ${_q.cenas.length}',
                        escuro: true,
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  AnimatedBuilder(
                    animation: _relogio,
                    builder: (context, _) {
                      final palavras = cena.legenda.split(' ');
                      final total = cena.duracao.inMilliseconds / 1000;
                      final atual = total <= 0
                          ? 0
                          : (_segundosCena / total * palavras.length)
                                .floor()
                                .clamp(0, palavras.length - 1);
                      return RichText(
                        key: const Key('animacao-legenda-palavra'),
                        text: TextSpan(
                          style: const TextStyle(
                            fontSize: 15,
                            height: 1.45,
                            color: Color(0xFFE4E4E7),
                          ),
                          children: [
                            for (var i = 0; i < palavras.length; i++)
                              TextSpan(
                                text: '${palavras[i]} ',
                                style: i == atual
                                    ? const TextStyle(
                                        color: Color(0xFFFACC15),
                                        fontWeight: FontWeight.w800,
                                        backgroundColor: Color(0xFF3A2E00),
                                      )
                                    : null,
                              ),
                          ],
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _controlesHistoria() {
    return Column(
      children: [
        LinearProgressIndicator(
          value: (_cena + 1) / _q.cenas.length,
          minHeight: 6,
          borderRadius: BorderRadius.circular(99),
          color: corPrincipal,
          backgroundColor: corMuted,
        ),
        const SizedBox(height: 12),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            IconButton.filledTonal(
              key: const Key('animacao-cena-anterior'),
              onPressed: _cena == 0 ? null : _cenaAnterior,
              icon: const Icon(Icons.skip_previous),
              tooltip: 'Cena anterior',
            ),
            const SizedBox(width: 12),
            FilledButton.icon(
              key: const Key('animacao-play-pause'),
              onPressed: _alternarPlay,
              icon: Icon(_tocando ? Icons.pause : Icons.play_arrow),
              label: Text(_tocando ? 'Pausar' : 'Continuar'),
            ),
            const SizedBox(width: 12),
            IconButton.filledTonal(
              key: const Key('animacao-proxima-cena'),
              onPressed: _proximaCena,
              icon: const Icon(Icons.skip_next),
              tooltip: _cena == _q.cenas.length - 1
                  ? 'Responder questão'
                  : 'Próxima cena',
            ),
          ],
        ),
        if (_cena == _q.cenas.length - 1) ...[
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton(
              key: const Key('animacao-responder'),
              onPressed: _proximaCena,
              child: const Text('Responder a questão'),
            ),
          ),
        ],
        const SizedBox(height: 12),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final v in [0.75, 1.0, 1.05, 1.25, 1.5])
              ChoiceChip(
                key: Key('animacao-velocidade-$v'),
                label: Text('${v.toStringAsFixed(2).replaceAll('.', ',')}x'),
                selected: _velocidade == v,
                onSelected: (_) {
                  setState(() => _velocidade = v);
                  unawaited(_player?.setSpeed(v) ?? Future.value());
                  _agendarAvanco();
                },
              ),
            IconButton.filledTonal(
              key: const Key('animacao-mudo'),
              onPressed: () {
                setState(() => _mudo = !_mudo);
                unawaited(_player?.setVolume(_mudo ? 0 : 1) ?? Future.value());
              },
              icon: Icon(_mudo ? Icons.volume_off : Icons.volume_up),
              tooltip: _mudo ? 'Ativar som' : 'Silenciar',
            ),
            OutlinedButton.icon(
              key: const Key('animacao-transcricao'),
              onPressed: () => setState(() => _transcricao = !_transcricao),
              icon: const Icon(Icons.subtitles_outlined),
              label: const Text('Transcrição'),
            ),
          ],
        ),
        if (_transcricao) ...[
          const SizedBox(height: 12),
          for (var i = 0; i < _q.cenas.length; i++)
            ListTile(
              key: Key('animacao-transcricao-cena-$i'),
              dense: true,
              selected: i == _cena,
              title: Text('${i + 1}. ${_q.cenas[i].titulo}'),
              subtitle: Text(_q.cenas[i].legenda),
              onTap: () {
                setState(() => _cena = i);
                _agendarAvanco();
                unawaited(_tocarAudio(_q.cenas[i].audio));
              },
            ),
        ],
      ],
    );
  }

  Widget _pergunta() {
    return _cartao(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _SeloAnimacao(_q.selo),
          const SizedBox(height: 12),
          PesoNormalSemNegritoForcadoEstudos(
            child: Text(
              _q.enunciado,
              style: TextStyle(
                fontFamily: 'Barlow',
                fontSize: 15,
                height: 1.5,
                fontWeight: FontWeight.w400,
                color: corTexto,
              ),
            ),
          ),
          const SizedBox(height: 14),
          for (final alternativa in _q.alternativas) ...[
            _opcao(alternativa),
            const SizedBox(height: 10),
          ],
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              key: const Key('animacao-conferir'),
              onPressed: _resposta == null ? null : _conferir,
              child: const Text('Responder'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _opcao(_AlternativaAnimacao alternativa) {
    final selecionada = _resposta == alternativa.letra;
    return Material(
      color: selecionada ? corPrincipal.withValues(alpha: 0.18) : corMuted,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        key: Key('animacao-alternativa-${alternativa.letra}'),
        borderRadius: BorderRadius.circular(16),
        onTap: () => setState(() => _resposta = alternativa.letra),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: selecionada ? corPrincipal : corBorda,
              width: selecionada ? 2 : 1,
            ),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CircleAvatar(
                radius: 17,
                backgroundColor: selecionada ? corPrincipal : corCard,
                child: Text(
                  alternativa.letra,
                  style: const TextStyle(color: Colors.white),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: PesoNormalSemNegritoForcadoEstudos(
                  child: Text(
                    alternativa.texto,
                    style: const TextStyle(
                      fontFamily: 'Barlow',
                      fontSize: 14,
                      height: 1.45,
                      fontWeight: FontWeight.w400,
                      color: corTexto,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _feedback() {
    final acertou = _resposta == _q.gabarito;
    final escolhida = _q.alternativas.firstWhere(
      (item) => item.letra == _resposta,
    );
    return _cartao(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            acertou ? Icons.check_circle : Icons.cancel,
            size: 42,
            color: acertou ? corVerdeVivo : corPrincipal,
          ),
          const SizedBox(height: 10),
          Text(
            acertou ? 'Você acertou.' : 'Não foi dessa vez.',
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w600,
              color: corTexto,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Sua resposta foi ${escolhida.letra}. ${escolhida.explicacao}',
            style: const TextStyle(
              fontSize: 14,
              height: 1.5,
              color: corMutedTexto,
            ),
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              key: const Key('animacao-ver-revisao'),
              onPressed: () {
                setState(() {
                  _revisao = 0;
                  _fase = _FaseAnimacao.revisao;
                });
                unawaited(_tocarAudio(_q.revisao.first.audio));
                unawaited(_tocarSfx('sfx-carimbo.mp3'));
              },
              icon: const Icon(Icons.replay),
              label: const Text('Ver a revisão'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _revisaoWidget() {
    final item = _q.revisao[_revisao];
    return _cartao(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Revisão ${_revisao + 1} de ${_q.revisao.length}',
            style: const TextStyle(fontSize: 12, color: corMutedTexto),
          ),
          const SizedBox(height: 10),
          Text(
            item.titulo,
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w600,
              color: corTexto,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            item.texto,
            style: const TextStyle(
              fontSize: 14,
              height: 1.5,
              color: corMutedTexto,
            ),
          ),
          const SizedBox(height: 12),
          _SeloAnimacao('Base legal: ${item.base}'),
          const SizedBox(height: 16),
          Row(
            children: [
              OutlinedButton(
                onPressed: _revisao == 0
                    ? null
                    : () {
                        setState(() => _revisao--);
                        unawaited(_tocarAudio(_q.revisao[_revisao].audio));
                      },
                child: const Text('Anterior'),
              ),
              const Spacer(),
              FilledButton(
                key: const Key('animacao-revisao-proxima'),
                onPressed: () {
                  if (_revisao >= _q.revisao.length - 1) {
                    setState(() => _fase = _FaseAnimacao.fim);
                    unawaited(_pararAudio());
                  } else {
                    setState(() => _revisao++);
                    unawaited(_tocarAudio(_q.revisao[_revisao].audio));
                  }
                },
                child: Text(
                  _revisao >= _q.revisao.length - 1 ? 'Concluir' : 'Próxima',
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _fim() {
    return _cartao(
      child: Column(
        children: [
          const Icon(Icons.emoji_events, size: 48, color: corAmareloClaro),
          const SizedBox(height: 12),
          const Text(
            'Agora você já sabe',
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w600,
              color: corTexto,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '${_q.fim} Histórico: $_acertos de $_tentativas acertos.',
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 14,
              height: 1.5,
              color: corMutedTexto,
            ),
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            alignment: WrapAlignment.center,
            children: [
              FilledButton.icon(
                onPressed: () => _comecar(_questao),
                icon: const Icon(Icons.replay),
                label: const Text('Praticar de novo'),
              ),
              OutlinedButton(
                onPressed: () => setState(() => _fase = _FaseAnimacao.catalogo),
                child: const Text('Voltar ao catálogo'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _cartao({required Widget child}) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: corCard,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: corBorda),
      ),
      child: child,
    );
  }
}

class _SeloAnimacao extends StatelessWidget {
  const _SeloAnimacao(this.texto, {this.escuro = false});
  final String texto;
  final bool escuro;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: escuro ? const Color(0xCC1B1B1F) : corMuted,
        borderRadius: BorderRadius.circular(99),
        border: Border.all(color: corBorda),
      ),
      child: Text(
        texto,
        style: const TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: Colors.white,
        ),
      ),
    );
  }
}

class _PalcoBalancaPainter extends CustomPainter {
  const _PalcoBalancaPainter({required this.cena, required this.tempo});
  final int cena;
  final double tempo;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final pulso = math.sin(tempo * math.pi * 2);
    final fundo = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFF7DD3FC), Color(0xFFFEF3C7), Color(0xFFFDE68A)],
      ).createShader(Offset.zero & size);
    canvas.drawRect(Offset.zero & size, fundo);

    final sol = Paint()..color = const Color(0xFFFACC15);
    canvas.drawCircle(Offset(w * 0.82, h * 0.13), w * 0.075, sol);
    _nuvem(canvas, Offset(w * (0.16 + 0.03 * pulso), h * 0.12), w * 0.11);
    _nuvem(canvas, Offset(w * (0.58 - 0.02 * pulso), h * 0.09), w * 0.09);

    final chao = Paint()..color = const Color(0xFFD6A15D);
    canvas.drawRect(Rect.fromLTWH(0, h * 0.72, w, h * 0.28), chao);
    final linhaChao = Paint()
      ..color = const Color(0xFF92400E)
      ..strokeWidth = 3;
    canvas.drawLine(Offset(0, h * 0.72), Offset(w, h * 0.72), linhaChao);

    _barraca(canvas, size);
    final mariaX = switch (cena) {
      0 => w * 0.88,
      1 => w * 0.68,
      2 => w * 0.72,
      _ => w * 0.70,
    };
    _personagem(
      canvas,
      Offset(w * 0.30, h * 0.72),
      escala: w / 360,
      pele: const Color(0xFFB7794C),
      roupa: const Color(0xFF2563EB),
      calca: const Color(0xFF1F2937),
      cabelo: const Color(0xFF374151),
      nome: 'Antônio',
      braco: -0.7 + pulso * 0.18,
      bigode: true,
    );
    _personagem(
      canvas,
      Offset(mariaX, h * 0.72),
      escala: w / 360,
      pele: const Color(0xFFD99A68),
      roupa: const Color(0xFFB03A5B),
      calca: const Color(0xFF31456E),
      cabelo: const Color(0xFF3B2314),
      nome: 'Maria',
      braco: 0.55 - pulso * 0.14,
      cabeloLongo: true,
    );
    if (cena >= 3) {
      _personagem(
        canvas,
        Offset(w * 0.52, h * 0.72),
        escala: w / 360,
        pele: const Color(0xFF8D5524),
        roupa: const Color(0xFFF2B705),
        calca: const Color(0xFF111827),
        cabelo: const Color(0xFF111827),
        nome: 'Fiscal',
        braco: -0.35,
      );
    }

    _balanca(canvas, size, pulso);
    final fala = _cenasBalanca[cena];
    final balaoX = fala.quemFala == 'Maria'
        ? w * 0.57
        : fala.quemFala == 'Fiscal'
        ? w * 0.43
        : w * 0.08;
    _balao(canvas, Offset(balaoX, h * 0.25), w * 0.42, fala.fala);

    // Um selo por cena, sem vazamento nem desenho duplicado.
    switch (cena) {
      case 2:
        _seloTexto(canvas, Offset(w * 0.08, h * 0.46), 'Menos de 1 kg', w);
      case 3:
        _seloTexto(
            canvas, Offset(w * 0.08, h * 0.46), 'Sem aferição oficial', w);
      case 4:
        _seloTexto(canvas, Offset(w * 0.08, h * 0.46),
            'Fornecedor imediato', w);
      case 5:
        _seloTexto(canvas, Offset(w * 0.08, h * 0.46),
            'Objetiva tem excludentes', w);
    }
  }

  void _nuvem(Canvas canvas, Offset centro, double raio) {
    final paint = Paint()..color = Colors.white.withValues(alpha: 0.92);
    canvas.drawCircle(centro, raio, paint);
    canvas.drawCircle(
      centro + Offset(raio * 0.9, raio * 0.15),
      raio * 0.75,
      paint,
    );
    canvas.drawCircle(
      centro - Offset(raio * 0.85, -raio * 0.1),
      raio * 0.65,
      paint,
    );
  }

  void _barraca(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final madeira = Paint()..color = const Color(0xFF92400E);
    canvas.drawRect(
      Rect.fromLTWH(w * 0.08, h * 0.55, w * 0.48, h * 0.17),
      madeira,
    );
    canvas.drawRect(
      Rect.fromLTWH(w * 0.11, h * 0.72, w * 0.035, h * 0.18),
      madeira,
    );
    canvas.drawRect(
      Rect.fromLTWH(w * 0.50, h * 0.72, w * 0.035, h * 0.18),
      madeira,
    );
    for (var i = 0; i < 6; i++) {
      final cor = i.isEven ? const Color(0xFFDC2626) : Colors.white;
      final path = Path()
        ..moveTo(w * (0.04 + i * 0.09), h * 0.43)
        ..lineTo(w * (0.13 + i * 0.09), h * 0.43)
        ..lineTo(w * (0.58 - i * 0.015), h * 0.34)
        ..lineTo(w * (0.10 + i * 0.07), h * 0.34)
        ..close();
      canvas.drawPath(path, Paint()..color = cor);
    }
    final cores = [
      const Color(0xFF22C55E),
      const Color(0xFFF97316),
      const Color(0xFFEF4444),
      const Color(0xFFFACC15),
    ];
    for (var i = 0; i < 12; i++) {
      canvas.drawCircle(
        Offset(w * (0.13 + (i % 6) * 0.07), h * (0.52 + (i ~/ 6) * 0.045)),
        w * 0.028,
        Paint()..color = cores[i % cores.length],
      );
    }
  }

  void _balanca(Canvas canvas, Size size, double pulso) {
    final w = size.width;
    final h = size.height;
    final centro = Offset(w * 0.43, h * 0.55);
    final metal = Paint()
      ..color = const Color(0xFF334155)
      ..strokeWidth = math.max(3, w * 0.012)
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(centro, Offset(centro.dx, h * 0.68), metal);
    final inclinacao = (cena >= 2 ? 0.16 : 0.04) + pulso * 0.025;
    final esquerda = Offset(
      centro.dx - w * 0.16,
      centro.dy + math.sin(inclinacao) * w * 0.16,
    );
    final direita = Offset(
      centro.dx + w * 0.16,
      centro.dy - math.sin(inclinacao) * w * 0.16,
    );
    canvas.drawLine(esquerda, direita, metal);
    for (final ponta in [esquerda, direita]) {
      canvas.drawLine(ponta, ponta + Offset(-w * 0.045, h * 0.045), metal);
      canvas.drawLine(ponta, ponta + Offset(w * 0.045, h * 0.045), metal);
      final prato = Rect.fromCenter(
        center: ponta + Offset(0, h * 0.055),
        width: w * 0.13,
        height: h * 0.025,
      );
      canvas.drawOval(prato, Paint()..color = const Color(0xFFF59E0B));
    }
    canvas.drawCircle(centro, w * 0.025, Paint()..color = corPrincipal);
  }

  void _personagem(
    Canvas canvas,
    Offset pe, {
    required double escala,
    required Color pele,
    required Color roupa,
    required Color calca,
    required Color cabelo,
    required String nome,
    required double braco,
    bool bigode = false,
    bool cabeloLongo = false,
  }) {
    final s = escala;
    canvas.drawOval(
      Rect.fromCenter(
        center: pe + Offset(0, 4 * s),
        width: 62 * s,
        height: 13 * s,
      ),
      Paint()..color = Colors.black.withValues(alpha: 0.22),
    );
    final perna = Paint()
      ..color = calca
      ..strokeWidth = 13 * s
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(
      pe + Offset(-8 * s, -58 * s),
      pe + Offset(-15 * s, 0),
      perna,
    );
    canvas.drawLine(pe + Offset(8 * s, -58 * s), pe + Offset(16 * s, 0), perna);
    final tronco = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: pe + Offset(0, -86 * s),
        width: 48 * s,
        height: 64 * s,
      ),
      Radius.circular(16 * s),
    );
    canvas.drawRRect(tronco, Paint()..color = roupa);
    final bracoPaint = Paint()
      ..color = pele
      ..strokeWidth = 11 * s
      ..strokeCap = StrokeCap.round;
    final ombro = pe + Offset(20 * s, -104 * s);
    final mao =
        ombro + Offset(math.cos(braco) * 42 * s, math.sin(braco) * 42 * s);
    canvas.drawLine(ombro, mao, bracoPaint);
    canvas.drawLine(
      pe + Offset(-20 * s, -104 * s),
      pe + Offset(-34 * s, -68 * s),
      bracoPaint,
    );
    if (cabeloLongo) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: pe + Offset(0, -126 * s),
            width: 48 * s,
            height: 78 * s,
          ),
          Radius.circular(22 * s),
        ),
        Paint()..color = cabelo,
      );
    }
    canvas.drawCircle(pe + Offset(0, -140 * s), 27 * s, Paint()..color = pele);
    canvas.drawArc(
      Rect.fromCircle(center: pe + Offset(0, -143 * s), radius: 28 * s),
      math.pi,
      math.pi,
      true,
      Paint()..color = cabelo,
    );
    final olho = Paint()..color = const Color(0xFF111827);
    canvas.drawCircle(pe + Offset(-9 * s, -140 * s), 2.6 * s, olho);
    canvas.drawCircle(pe + Offset(9 * s, -140 * s), 2.6 * s, olho);
    final boca = Paint()
      ..color = const Color(0xFF7F1D1D)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.4 * s
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(
      Rect.fromCenter(
        center: pe + Offset(0, -128 * s),
        width: 22 * s,
        height: 14 * s,
      ),
      0.15,
      math.pi - 0.3,
      false,
      boca,
    );
    if (bigode) {
      canvas.drawLine(
        pe + Offset(-13 * s, -128 * s),
        pe + Offset(13 * s, -128 * s),
        Paint()
          ..color = cabelo
          ..strokeWidth = 5 * s
          ..strokeCap = StrokeCap.round,
      );
    }
    _texto(
      canvas,
      nome,
      pe + Offset(-30 * s, 10 * s),
      60 * s,
      12 * s,
      const Color(0xFF422006),
    );
  }

  void _balao(Canvas canvas, Offset posicao, double largura, String texto) {
    final rect = RRect.fromRectAndRadius(
      Rect.fromLTWH(posicao.dx, posicao.dy, largura, 58),
      const Radius.circular(16),
    );
    canvas.drawRRect(
      rect,
      Paint()..color = Colors.white.withValues(alpha: 0.96),
    );
    canvas.drawRRect(
      rect,
      Paint()
        ..color = const Color(0xFF111827)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
    _texto(
      canvas,
      texto,
      posicao + const Offset(10, 10),
      largura - 20,
      15,
      const Color(0xFF111827),
    );
  }

  void _seloTexto(
    Canvas canvas,
    Offset posicao,
    String texto,
    double larguraPalco,
  ) {
    final largura = larguraPalco * 0.42;
    final rect = RRect.fromRectAndRadius(
      Rect.fromLTWH(posicao.dx, posicao.dy, largura, 38),
      const Radius.circular(99),
    );
    canvas.drawRRect(rect, Paint()..color = const Color(0xFF111827));
    _texto(
      canvas,
      texto,
      posicao + const Offset(12, 9),
      largura - 24,
      14,
      Colors.white,
    );
  }

  void _texto(
    Canvas canvas,
    String texto,
    Offset posicao,
    double largura,
    double tamanho,
    Color cor,
  ) {
    final painter = TextPainter(
      text: TextSpan(
        text: texto,
        style: TextStyle(
          fontFamily: 'Barlow',
          fontSize: tamanho,
          fontWeight: FontWeight.w700,
          color: cor,
        ),
      ),
      textAlign: TextAlign.center,
      textDirection: TextDirection.ltr,
      maxLines: 2,
    )..layout(maxWidth: largura);
    painter.paint(canvas, posicao + Offset((largura - painter.width) / 2, 0));
  }

  @override
  bool shouldRepaint(covariant _PalcoBalancaPainter oldDelegate) =>
      oldDelegate.cena != cena || oldDelegate.tempo != tempo;
}

/// Palco do João em Flutter nativo: praia, ciclovia, bicicletário,
/// Palco do João refeito a partir da fonte literal do artefato aprovado
/// (ts-spaces/joao-e-a-bicicleta-animacao-oab/index.html): mundo lógico
/// 910x1274, GY=1010, guarda-roupa fixo, placas placaSeq nos segundos
/// medidos, balões BAL nos offsets medidos, abertura polêmica com faixa
/// gigante e carimbo, destaques com círculo pulsante e resto cinza,
/// zoom no detalhe e personagens ao pé da letra da narração.
class _PalcoJoaoPainter extends CustomPainter {
  const _PalcoJoaoPainter({required this.cena, required this.tempo});
  final int cena;
  final double tempo; // segundos dentro da cena, sincronizado ao áudio

  static const _ink = Color(0xFF1B2432);
  static const _gy = 1010.0;
  // Motor novo enxuto: 13 cenas reaproveitando a coreografia fiel das
  // cenas antigas correspondentes, com o relógio escalado para a
  // duração medida do áudio novo, sem corte nem sobra.
  static const _mapaCenas = [1, 2, 3, 5, 6, 8, 10, 11, 12, 13, 15, 17, 18];
  static const _durAntiga = [12.24, 18.41, 14.28, 9.52, 15.93, 9.6, 15.16, 9.56, 17.17, 16.93, 25.06, 24.58, 14.68];
  static const _durNova = [8.26, 9.59, 8.34, 8.83, 8.23, 8.06, 8.71, 6.14, 8.59, 8.43, 12.44, 11.92, 7.54];
  double get _t => tempo * _durAntiga[cena] / _durNova[cena];

  double _clamp(double v, double a, double b) => v < a ? a : (v > b ? b : v);
  double _lerp(double a, double b, double t) => a + (b - a) * t;
  double _seg(double a, double b) => _clamp((_t - a) / (b - a), 0, 1);
  double _ease(double t) =>
      t < .5 ? 2 * t * t : 1 - math.pow(-2 * t + 2, 2) / 2;
  double _spring(double a, double b) {
    final p = _clamp((_t - a) / math.min(b - a, 0.3), 0, 1);
    if (p <= 0) return 0;
    return 1 - math.exp(-9 * p) * math.cos(7 * p);
  }

  Paint _fill(Color c) => Paint()..color = c;
  Paint _stroke(Color c, double w) => Paint()
    ..color = c
    ..style = PaintingStyle.stroke
    ..strokeWidth = w
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round;

  void _rr(Canvas c, double x, double y, double w, double h, double r,
      Color cor,
      {Color? borda, double bw = 3}) {
    final rect = RRect.fromRectAndRadius(
        Rect.fromLTWH(x, y, w, h), Radius.circular(r));
    c.drawRRect(rect, _fill(cor));
    if (borda != null) c.drawRRect(rect, _stroke(borda, bw));
  }

  void _line(Canvas c, Offset a, Offset b, Color cor, double w) =>
      c.drawLine(a, b, _stroke(cor, w));

  void _circ(Canvas c, double x, double y, double r, Color cor,
      {Color? borda, double bw = 3}) {
    c.drawCircle(Offset(x, y), r, _fill(cor));
    if (borda != null) c.drawCircle(Offset(x, y), r, _stroke(borda, bw));
  }

  void _ell(Canvas c, double x, double y, double rx, double ry, Color cor) =>
      c.drawOval(
          Rect.fromCenter(center: Offset(x, y), width: rx * 2, height: ry * 2),
          _fill(cor));

  void _sombra(Canvas c, double x, double y, double rx) =>
      _ell(c, x, y, rx, rx * 0.14, const Color(0x3D0A1428));

  void _txt(Canvas c, String texto, double x, double y, double largura,
      double tamanho, Color cor,
      {FontWeight peso = FontWeight.w900, int linhas = 2}) {
    final p = TextPainter(
      text: TextSpan(
          text: texto,
          style: TextStyle(
              fontFamily: 'Barlow',
              fontSize: tamanho,
              fontWeight: peso,
              color: cor,
              height: 1.05)),
      textAlign: TextAlign.center,
      textDirection: TextDirection.ltr,
      maxLines: linhas,
    )..layout(maxWidth: largura);
    p.paint(c, Offset(x - p.width / 2, y - p.height / 2));
  }

  void _placa(Canvas c, String texto, Color fundo, Color cor,
      {double y = 1150, double w = 680, double tamanho = 24, double pop = 1}) {
    if (pop <= 0.02) return;
    c.save();
    c.translate(455, y);
    final s = 0.7 + 0.3 * _clamp(pop, 0, 1);
    c.scale(s, s);
    _rr(c, -w / 2 + 5, -27, w, 64, 14, const Color(0x66050A12));
    _rr(c, -w / 2, -32, w, 64, 14, fundo, borda: Colors.white, bw: 3.5);
    _txt(c, texto, 0, 0, w - 36, tamanho, cor);
    c.restore();
  }

  void _placaSeq(Canvas c, List<(double, String, Color, Color, double, double, double)> itens) {
    (double, String, Color, Color, double, double, double)? atual;
    for (final i in itens) {
      if (_t >= i.$1) atual = i;
    }
    if (atual == null) return;
    _placa(c, atual.$2, atual.$3, atual.$4,
        y: atual.$5, w: atual.$6, tamanho: atual.$7, pop: _spring(atual.$1, atual.$1 + 0.7));
  }

  static const _azulPlaca = Color(0xFF12294D);
  static const _vermelho = Color(0xFFD92B3A);
  static const _amarelo = Color(0xFFFFD21F);
  static const _azulMedio = Color(0xFF31517D);
  static const _escuro = Color(0xFF14213A);

  void _titulo(Canvas c, String texto) {
    // kineticWord: letras entram em cascata com spring, sombra dura.
    final pop = _spring(0.12, 0.75);
    if (pop <= 0.02) return;
    c.save();
    c.translate(455, 110);
    c.rotate(-0.012);
    final s = 0.82 + 0.18 * _clamp(pop, 0, 1);
    c.scale(s, s);
    _txt(c, texto, 4, 5, 850, 44, const Color(0xFF7A1E28));
    _txt(c, texto, 0, 0, 850, 44, const Color(0xFFFFD94D));
    c.restore();
  }

  void _anel(Canvas c, double x, double y, double rx, double ry,
      [Color cor = _vermelho]) {
    final pulso = 1 + 0.07 * math.sin(_t * 6);
    c.drawOval(
        Rect.fromCenter(
            center: Offset(x, y), width: rx * 2 * pulso, height: ry * 2 * pulso),
        _stroke(cor, 7));
    c.drawOval(
        Rect.fromCenter(
            center: Offset(x, y),
            width: (rx + 12) * 2 * pulso,
            height: (ry + 12) * 2 * pulso),
        _stroke(cor.withValues(alpha: 0.35), 4));
  }

  /// Resto do cenário cinza: véu cinza sobre tudo, com janela limpa
  /// elíptica no detalhe e quadro explicativo embaixo.
  void _focoCinza(Canvas c, double x, double y, double rx, double ry,
      String quadro) {
    c.save();
    final caminho = Path()
      ..addRect(const Rect.fromLTWH(0, 0, 910, 1274))
      ..addOval(Rect.fromCenter(
          center: Offset(x, y), width: rx * 2.6, height: ry * 2.6))
      ..fillType = PathFillType.evenOdd;
    c.drawPath(caminho, _fill(const Color(0x8C3A4149)));
    c.restore();
    _anel(c, x, y, rx, ry);
    _placa(c, quadro, _escuro, Colors.white, y: 1150, w: 720, tamanho: 23);
  }

  void _balao(Canvas c, double x, double y, String texto, double inicio) {
    final pop = _spring(inicio, inicio + 0.45);
    if (pop <= 0.02) return;
    c.save();
    c.translate(x, y - 26 * (1 - _clamp(pop, 0, 1)));
    final s = 0.75 + 0.25 * _clamp(pop, 0, 1);
    c.scale(s, s);
    const w = 430.0;
    _rr(c, -w / 2 + 5, -52, w, 118, 26, const Color(0x40050A12));
    _rr(c, -w / 2, -58, w, 118, 26, Colors.white, borda: _ink, bw: 4);
    final rabo = Path()
      ..moveTo(-26, 56)
      ..lineTo(0, 96)
      ..lineTo(30, 56)
      ..close();
    c.drawPath(rabo, _fill(Colors.white));
    c.drawPath(rabo, _stroke(_ink, 4));
    _txt(c, texto, 0, 0, w - 44, 27, _ink, peso: FontWeight.w800, linhas: 3);
    c.restore();
  }

  // ---------- bicicleta idêntica, detalhada como drawBikeJ ----------
  void _bike(Canvas c, double x, double gy, double s,
      {double rot = 0, bool kick = false, bool rotulo = false, int dir = 1}) {
    final wr = 34 * s, wy = gy - wr;
    _sombra(c, x, gy + 7, 120 * s);
    c.save();
    c.translate(x, 0);
    c.scale(dir.toDouble(), 1);
    c.translate(-x, 0);
    void roda(double wx) {
      c.drawCircle(Offset(wx, wy), wr, _stroke(const Color(0xFF22262B), 7 * s));
      for (var i = 0; i < 6; i++) {
        final a = rot + i * math.pi / 3;
        _line(c, Offset(wx, wy),
            Offset(wx + math.cos(a) * (wr - 4 * s), wy + math.sin(a) * (wr - 4 * s)),
            const Color(0xFF9AA4AE), 2.4 * s);
      }
      _circ(c, wx, wy, 7 * s, const Color(0xFF39424C));
      c.drawArc(
          Rect.fromCircle(center: Offset(wx, wy), radius: wr + 7 * s),
          math.pi * 1.05, math.pi * 0.9, false,
          _stroke(const Color(0xFF22262B), 5 * s));
    }

    roda(x - 72 * s);
    roda(x + 72 * s);
    final quadro = const Color(0xFF15181C);
    _line(c, Offset(x - 72 * s, wy), Offset(x - 18 * s, wy - 58 * s), quadro, 9 * s);
    _line(c, Offset(x - 18 * s, wy - 58 * s), Offset(x + 40 * s, wy - 52 * s), quadro, 9 * s);
    _line(c, Offset(x + 40 * s, wy - 52 * s), Offset(x + 72 * s, wy), quadro, 9 * s);
    _line(c, Offset(x - 18 * s, wy - 58 * s), Offset(x + 14 * s, wy - 12 * s), quadro, 9 * s);
    _line(c, Offset(x + 14 * s, wy - 12 * s), Offset(x + 40 * s, wy - 52 * s), quadro, 9 * s);
    _line(c, Offset(x - 18 * s, wy - 58 * s), Offset(x - 24 * s, wy - 92 * s), quadro, 8 * s);
    _line(c, Offset(x + 40 * s, wy - 52 * s), Offset(x + 52 * s, wy - 98 * s), quadro, 8 * s);
    // banco de couro marrom
    _rr(c, x - 46 * s, wy - 100 * s, 46 * s, 15 * s, 7 * s,
        const Color(0xFF6E4A26), borda: _ink, bw: 3 * s);
    _rr(c, x - 46 * s, wy - 100 * s, 46 * s, 6 * s, 3 * s,
        const Color(0xFF8A5A30));
    _line(c, Offset(x + 38 * s, wy - 98 * s), Offset(x + 68 * s, wy - 98 * s), quadro, 6 * s);
    // bateria da elétrica com sinal de carga
    c.save();
    c.translate(x + 27 * s, wy - 32 * s);
    c.rotate(-0.98);
    _rr(c, -17 * s, -8 * s, 34 * s, 16 * s, 4 * s, const Color(0xFF2B6CB0),
        borda: _ink, bw: 2.4 * s);
    _circ(c, 0, 0, 4 * s, const Color(0xFFFFD94D));
    c.restore();
    // corrente, pedivela e pedais girando
    _line(c, Offset(x - 72 * s, wy - 4 * s), Offset(x + 12 * s, wy - 22 * s),
        const Color(0xFF5A646E), 3.4 * s);
    _line(c, Offset(x - 72 * s, wy + 5 * s), Offset(x + 12 * s, wy - 2 * s),
        const Color(0xFF5A646E), 3.4 * s);
    _circ(c, x + 14 * s, wy - 12 * s, 11 * s, const Color(0xFF39424C));
    final pa = rot * 1.6;
    _line(
        c,
        Offset(x + 14 * s - math.cos(pa) * 19 * s, wy - 12 * s - math.sin(pa) * 19 * s),
        Offset(x + 14 * s + math.cos(pa) * 19 * s, wy - 12 * s + math.sin(pa) * 19 * s),
        const Color(0xFF22262B), 5 * s);
    _rr(c, x + 14 * s + math.cos(pa) * 19 * s - 11 * s,
        wy - 12 * s + math.sin(pa) * 19 * s - 3 * s, 22 * s, 7 * s, 3 * s,
        const Color(0xFF22262B));
    _rr(c, x + 14 * s - math.cos(pa) * 19 * s - 11 * s,
        wy - 12 * s - math.sin(pa) * 19 * s - 3 * s, 22 * s, 7 * s, 3 * s,
        const Color(0xFF22262B));
    _circ(c, x + 60 * s, wy - 84 * s, 8 * s, const Color(0xFFFFE9A8),
        borda: _ink, bw: 2.6 * s);
    _rr(c, x - 108 * s, wy - 52 * s, 9 * s, 16 * s, 3 * s,
        const Color(0xFFE2483D));
    if (kick) {
      _line(c, Offset(x - 30 * s, wy - 8 * s), Offset(x - 44 * s, gy - 1),
          const Color(0xFF39424C), 5 * s);
    }
    c.restore();
    if (rotulo) {
      _line(c, Offset(x, wy - 108 * s), Offset(x, wy - 92 * s),
          const Color(0xD90F141A), 4 * s);
      _circ(c, x, wy - 90 * s, 4.6 * s, const Color(0xFFC9A24D));
      _rr(c, x - 62 * s, wy - 140 * s, 124 * s, 32 * s, 8 * s,
          const Color(0xD90F141A));
      _txt(c, 'Bike legal', x, wy - 124 * s, 120 * s, 17 * s, Colors.white,
          peso: FontWeight.w800, linhas: 1);
    }
  }

  // ---------- pessoa detalhada, guarda-roupa fixo do artefato ----------
  void _pessoa(Canvas c,
      {required double x,
      double y = _gy,
      double s = 1.05,
      int dir = 1,
      required Color camisa,
      required Color calca,
      required Color pele,
      required Color cabelo,
      bool longo = false,
      bool vestido = false,
      String expr = 'normal',
      String pose = 'stand', // stand | walk | run | bike | jump | dive
      double fase = 0,
      String braco = 'down', // down|up|point|face|shrug|grip|hold|carry|cross|protect
      String? rotulo,
      bool bolsa = false,
      bool suor = false,
      double monta = 1}) {
    final andando = pose == 'walk' || pose == 'run';
    final bob = andando
        ? -math.sin(fase * 2).abs() * (pose == 'run' ? 12 : 7) * s
        : math.sin(_t * 2.2 + x) * 2.5 * s;
    final baseY = y + bob;
    _sombra(c, x, y + 6, 58 * s);
    c.save();
    c.translate(x, 0);
    c.scale(dir.toDouble(), 1);
    c.translate(-x, 0);
    final quadril = Offset(x, baseY - 118 * s);
    final ombro = Offset(x, baseY - 196 * s);
    // pernas
    final perna = calca;
    if (pose == 'bike') {
      // sentado no banco, pés nos pedais girando, joelhos dobrados
      final assento = Offset(x - 24 * s, baseY - 128 * s * monta - 6 * s);
      for (final lado in [0.0, math.pi]) {
        final pe = Offset(x + 14 * s + math.cos(fase + lado) * 19 * s,
            baseY - 46 * s + math.sin(fase + lado) * 19 * s);
        final joelho = Offset((assento.dx + pe.dx) / 2 + 26 * s,
            (assento.dy + pe.dy) / 2 - 8 * s);
        _line(c, assento, joelho, perna, 17 * s);
        _line(c, joelho, pe, pele, 13 * s);
        _rr(c, pe.dx - 14 * s, pe.dy - 5 * s, 30 * s, 11 * s, 5 * s,
            Colors.white, borda: _ink, bw: 2.4 * s);
      }
      // tronco inclinado para o guidão
      final ombroB = Offset(x + 26 * s, baseY - 216 * s);
      _line(c, assento, ombroB, camisa, 46 * s);
      _line(c, ombroB, Offset(x + 52 * s, baseY - 132 * s), pele, 14 * s);
      _line(c, ombroB + Offset(-8 * s, 6 * s),
          Offset(x + 44 * s, baseY - 130 * s), pele, 13 * s);
      _cabeca(c, ombroB + Offset(10 * s, -34 * s), s, pele, cabelo, longo, expr);
      c.restore();
      if (rotulo != null) _rotulo(c, x, y, rotulo);
      return;
    }
    final passo = andando ? math.sin(fase * 2) * (pose == 'run' ? 44 : 32) * s : 20 * s;
    final levanta = andando ? math.cos(fase * 2).abs() * 16 * s : 0.0;
    for (final sinal in [-1.0, 1.0]) {
      final pe = Offset(x + sinal * passo, baseY - (sinal > 0 ? levanta : 0));
      final joelho = Offset(
          (quadril.dx + pe.dx) / 2 + (andando ? 10 * s : 2 * s),
          (quadril.dy + pe.dy) / 2);
      _line(c, quadril + Offset(sinal * 10 * s, 0), joelho,
          vestido ? pele : perna, 17 * s);
      _line(c, joelho, pe, pele, 13 * s);
      _rr(c, pe.dx - 8 * s, pe.dy - 9 * s, 34 * s, 12 * s, 6 * s, Colors.white,
          borda: _ink, bw: 2.4 * s);
    }
    if (vestido) {
      final saia = Path()
        ..moveTo(x - 26 * s, baseY - 196 * s)
        ..lineTo(x + 26 * s, baseY - 196 * s)
        ..lineTo(x + 48 * s, baseY - 104 * s)
        ..lineTo(x - 48 * s, baseY - 104 * s)
        ..close();
      c.drawPath(saia, _fill(camisa));
      c.drawPath(saia, _stroke(_ink, 3 * s));
    } else {
      _rr(c, x - 30 * s, baseY - 208 * s, 60 * s, 102 * s, 20 * s, camisa,
          borda: _ink, bw: 3.2 * s);
      _rr(c, x - 30 * s, baseY - 138 * s, 60 * s, 32 * s, 8 * s, calca);
    }
    // braços por pose
    Offset mao(String lado) {
      final sgn = lado == 'R' ? 1.0 : -1.0;
      switch (braco) {
        case 'up':
          return Offset(x + sgn * 52 * s, baseY - 262 * s);
        case 'point':
          return lado == 'R'
              ? Offset(x + 78 * s, baseY - 196 * s)
              : Offset(x - 44 * s, baseY - 128 * s);
        case 'face':
          return lado == 'R'
              ? Offset(x + 30 * s, baseY - 238 * s)
              : Offset(x - 44 * s, baseY - 128 * s);
        case 'shrug':
          return Offset(x + sgn * 66 * s, baseY - 196 * s);
        case 'hold':
          return Offset(x + sgn * 30 * s, baseY - 150 * s);
        case 'carry':
          return lado == 'R'
              ? Offset(x + 48 * s, baseY - 116 * s)
              : Offset(x - 44 * s, baseY - 128 * s);
        case 'cross':
          return Offset(x - sgn * 26 * s, baseY - 168 * s);
        case 'protect':
          return Offset(x + sgn * 34 * s, baseY - 232 * s);
        default:
          final bal = andando ? math.sin(fase * 2) * 22 * s * sgn : 6 * s;
          return Offset(x + sgn * 46 * s, baseY - 124 * s + bal);
      }
    }

    for (final lado in ['L', 'R']) {
      final sgn = lado == 'R' ? 1.0 : -1.0;
      final om = ombro + Offset(sgn * 26 * s, 8 * s);
      final m = mao(lado);
      final cotovelo = Offset((om.dx + m.dx) / 2 + sgn * 8 * s,
          (om.dy + m.dy) / 2 + 10 * s);
      _line(c, om, cotovelo, camisa, 16 * s);
      _line(c, cotovelo, m, pele, 13 * s);
      _circ(c, m.dx, m.dy, 9 * s, pele, borda: _ink, bw: 2.2 * s);
    }
    if (bolsa) {
      _rr(c, x + 34 * s, baseY - 118 * s, 52 * s, 62 * s, 10 * s,
          const Color(0xFF31517D), borda: _ink, bw: 3 * s);
      _line(c, Offset(x + 48 * s, baseY - 118 * s),
          Offset(x + 48 * s, baseY - 140 * s), _ink, 5 * s);
    }
    if (suor) {
      for (var i = 0; i < 4; i++) {
        final dx = (i - 1.5) * 30 * s;
        final dy = -268 * s + (( _t * 90 + i * 37) % 46) * s;
        _circ(c, x + dx, baseY + dy, 5 * s, const Color(0xFF7DD3FC));
      }
    }
    _cabeca(c, Offset(x, baseY - 242 * s), s, pele, cabelo, longo, expr);
    c.restore();
    if (rotulo != null) _rotulo(c, x, y, rotulo);
  }

  void _cabeca(Canvas c, Offset centro, double s, Color pele, Color cabelo,
      bool longo, String expr) {
    if (longo) {
      _rr(c, centro.dx - 31 * s, centro.dy - 34 * s, 62 * s, 96 * s, 28 * s,
          cabelo, borda: _ink, bw: 3 * s);
    }
    _circ(c, centro.dx, centro.dy, 34 * s, pele, borda: _ink, bw: 3.2 * s);
    // cabelo
    c.drawArc(Rect.fromCircle(center: centro + Offset(0, -4 * s), radius: 35 * s),
        math.pi * 1.02, math.pi * 0.96, true, _fill(cabelo));
    _ell(c, centro.dx - 18 * s, centro.dy - 26 * s, 16 * s, 9 * s, cabelo);
    // olhos e sobrancelhas por expressão
    final olhoY = centro.dy + 2 * s;
    for (final sgn in [-1.0, 1.0]) {
      _circ(c, centro.dx + sgn * 13 * s, olhoY, expr == 'surprise' ? 4.6 * s : 3.6 * s, _ink);
      final sobY = olhoY - (expr == 'surprise' ? 15 : 11) * s;
      final incl = expr == 'angry' ? -sgn * 6 * s : (expr == 'worried' ? sgn * 5 * s : 0.0);
      _line(c, Offset(centro.dx + sgn * 6 * s, sobY + incl),
          Offset(centro.dx + sgn * 20 * s, sobY - incl), _ink, 3.4 * s);
    }
    _ell(c, centro.dx - 22 * s, centro.dy + 13 * s, 7 * s, 4.5 * s,
        const Color(0x55E2483D));
    _ell(c, centro.dx + 22 * s, centro.dy + 13 * s, 7 * s, 4.5 * s,
        const Color(0x55E2483D));
    // boca sincronizada simples: abre e fecha no ritmo da fala
    final abre = 3 + 4 * math.sin(_t * 11).abs();
    switch (expr) {
      case 'happy':
        c.drawArc(
            Rect.fromCenter(
                center: centro + Offset(0, 12 * s), width: 30 * s, height: 20 * s),
            0.15, math.pi - 0.3, false, _stroke(const Color(0xFF7F1D1D), 3.4 * s));
        break;
      case 'surprise':
        _ell(c, centro.dx, centro.dy + 18 * s, 7 * s, abre * s,
            const Color(0xFF7F1D1D));
        break;
      case 'sad':
      case 'worried':
        c.drawArc(
            Rect.fromCenter(
                center: centro + Offset(0, 26 * s), width: 26 * s, height: 16 * s),
            math.pi + 0.3, math.pi - 0.6, false,
            _stroke(const Color(0xFF7F1D1D), 3.4 * s));
        break;
      case 'angry':
        _line(c, centro + Offset(-11 * s, 19 * s),
            centro + Offset(11 * s, 16 * s), const Color(0xFF7F1D1D), 3.6 * s);
        break;
      default:
        _ell(c, centro.dx, centro.dy + 17 * s, 8 * s, abre * 0.7 * s,
            const Color(0xFF7F1D1D));
    }
  }

  void _rotulo(Canvas c, double x, double y, String nome) {
    _rr(c, x - 62, y + 16, 124, 34, 17, const Color(0xD90F141A));
    _txt(c, nome, x, y + 33, 116, 20, Colors.white,
        peso: FontWeight.w800, linhas: 1);
  }

  void _joao(Canvas c, double x,
          {double y = _gy, double s = 1.05, int dir = 1, String expr = 'normal',
          String pose = 'stand', double fase = 0, String braco = 'down',
          bool bolsa = false, bool suor = false, bool rotulo = true}) =>
      _pessoa(c,
          x: x, y: y, s: s, dir: dir,
          camisa: const Color(0xFF2470C9), calca: const Color(0xFF20242A),
          pele: const Color(0xFFE8B08A), cabelo: const Color(0xFF5A3A22),
          expr: expr, pose: pose, fase: fase, braco: braco,
          rotulo: rotulo ? 'João' : null, bolsa: bolsa, suor: suor);

  void _fernanda(Canvas c, double x,
          {double y = _gy, double s = 1.04, int dir = -1, String expr = 'normal',
          String pose = 'stand', double fase = 0, String braco = 'down'}) =>
      _pessoa(c,
          x: x, y: y, s: s, dir: dir,
          camisa: const Color(0xFFF0654A), calca: const Color(0xFF5B7FA6),
          pele: const Color(0xFFD99E73), cabelo: const Color(0xFF181818),
          longo: true, expr: expr, pose: pose, fase: fase, braco: braco,
          rotulo: 'Fernanda');

  void _rafael(Canvas c, double x,
          {double s = 1.06, int dir = 1, String expr = 'happy', String braco = 'down'}) =>
      _pessoa(c,
          x: x, s: s, dir: dir,
          camisa: const Color(0xFFF5C518), calca: const Color(0xFF2456A6),
          pele: const Color(0xFFC98D5F), cabelo: const Color(0xFFC9C9C9),
          expr: expr, braco: braco, rotulo: 'Rafael');

  void _marina(Canvas c, double x, {String braco = 'hold'}) => _pessoa(c,
      x: x, s: 1.02, dir: -1,
      camisa: const Color(0xFF5A6068), calca: const Color(0xFF1C1E22),
      pele: const Color(0xFFEEC39C), cabelo: const Color(0xFF2C1C12),
      longo: true, braco: braco, rotulo: 'Marina');

  void _andre(Canvas c, double x,
          {double s = 1.05, int dir = -1, String pose = 'stand', double fase = 0, String braco = 'cross'}) =>
      _pessoa(c,
          x: x, s: s, dir: dir,
          camisa: const Color(0xFF1D2F57), calca: const Color(0xFF16233F),
          pele: const Color(0xFF8A5A38), cabelo: const Color(0xFF14100C),
          pose: pose, fase: fase, braco: braco, rotulo: 'André');

  double _anda(double x0, double x1, double a, double b) =>
      _lerp(x0, x1, _ease(_seg(a, b)));
  double _fase(double a, double b, {double dist = 300}) =>
      _seg(a, b) * dist / 54 * math.pi;

  // ---------- cenários completos ----------
  void _ceu(Canvas c, {bool entardecer = false}) {
    final rect = const Rect.fromLTWH(0, 0, 910, 1274);
    c.drawRect(
        rect,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: entardecer
                ? const [Color(0xFF7C5CBF), Color(0xFFFFB37A), Color(0xFFFFE3B3)]
                : const [Color(0xFF4AA3DF), Color(0xFF9ED8F5), Color(0xFFE8F7FF)],
            stops: const [0, 0.45, 0.75],
          ).createShader(rect));
    // sol em camadas com brilho
    _circ(c, 770, 215, 120, const Color(0x33FFD94D));
    _circ(c, 770, 215, 82, const Color(0x55FFD94D));
    _circ(c, 770, 215, 54, const Color(0xFFFFD94D), borda: _ink, bw: 3.5);
    // nuvens com volume andando
    for (var i = 0; i < 4; i++) {
      final nx = ((i * 280 + _t * 14) % 1080) - 90;
      final ny = 185.0 + i * 62;
      for (final d in const [(-52.0, 8.0, 42.0), (0.0, -12.0, 56.0), (54.0, 8.0, 44.0)]) {
        _ell(c, nx + d.$1, ny + d.$2, d.$3, d.$3 * 0.52, Colors.white);
      }
      _ell(c, nx, ny + 18, 78, 18, const Color(0xFFDCEEF8));
    }
    // pássaros
    for (var i = 0; i < 3; i++) {
      final bx = 150.0 + i * 210 + math.sin(_t * 0.7 + i * 2) * 18;
      final by = 300.0 + (i % 2) * 36;
      final flap = math.sin(_t * 6 + i * 1.7) * 6;
      final p = Path()
        ..moveTo(bx - 14, by + flap)
        ..quadraticBezierTo(bx - 5, by - 7, bx, by)
        ..quadraticBezierTo(bx + 5, by - 7, bx + 14, by + flap);
      c.drawPath(p, _stroke(const Color(0x8C1E2D46), 3));
    }
  }

  void _predios(Canvas c, double baseY) {
    const cores = [0xFFF2E3C9, 0xFFE8D8E8, 0xFFD8E8F2, 0xFFF5D5C0, 0xFFE2EFD8];
    var x = -10.0;
    for (var i = 0; i < 6; i++) {
      final w = 140.0 + (i % 3) * 26;
      final h = 250.0 + ((i * 67) % 150);
      _rr(c, x, baseY - h, w, h, 6, Color(cores[i % cores.length]),
          borda: _ink, bw: 3);
      _rr(c, x - 4, baseY - h - 16, w + 8, 20, 6, const Color(0xFF8A5A44),
          borda: _ink, bw: 3);
      for (var fy = 0; fy < 4; fy++) {
        for (var fx = 0; fx < 3; fx++) {
          final acesa = (i + fy + fx) % 4 == 0;
          _rr(c, x + 16 + fx * (w - 40) / 3, baseY - h + 26 + fy * (h - 60) / 4,
              26, 34, 4, acesa ? const Color(0xFFFFE9A8) : const Color(0xFF9ED8F5),
              borda: _ink, bw: 2.2);
        }
      }
      x += w + 8;
    }
  }

  void _palmeira(Canvas c, double x, double gy, double s) {
    final tronco = Path()
      ..moveTo(x, gy)
      ..quadraticBezierTo(x + 18 * s, gy - 150 * s, x + 44 * s, gy - 262 * s);
    c.drawPath(tronco, _stroke(const Color(0xFF8A5A30), 17 * s));
    c.drawPath(tronco, _stroke(const Color(0xFF6E4A26), 7 * s));
    for (var i = 0; i < 7; i++) {
      final a = -0.25 - i * 0.42;
      final ponta = Offset(x + 44 * s + math.cos(a) * 128 * s,
          gy - 262 * s + math.sin(a) * 74 * s + 34 * s);
      final folha = Path()
        ..moveTo(x + 44 * s, gy - 262 * s)
        ..quadraticBezierTo(x + 44 * s + math.cos(a) * 80 * s,
            gy - 262 * s + math.sin(a) * 96 * s, ponta.dx, ponta.dy);
      c.drawPath(folha, _stroke(const Color(0xFF2E9E5B), 11 * s));
    }
    _circ(c, x + 34 * s, gy - 250 * s, 11 * s, const Color(0xFF6E4A26));
    _circ(c, x + 56 * s, gy - 246 * s, 10 * s, const Color(0xFF8A5A30));
  }

  void _bgPraia(Canvas c, {bool entardecer = false}) {
    _ceu(c, entardecer: entardecer);
    _predios(c, 560);
    // mar com ondas
    c.drawRect(const Rect.fromLTWH(0, 540, 910, 150),
        _fill(entardecer ? const Color(0xFF2B6CB0) : const Color(0xFF1D8FC4)));
    for (var i = 0; i < 9; i++) {
      final wx = (i * 118 + _t * 26) % 980 - 40;
      c.drawArc(Rect.fromLTWH(wx, 566 + (i % 3) * 38, 76, 22), 0, math.pi,
          false, _stroke(Colors.white.withValues(alpha: 0.8), 4));
    }
    // areia com textura
    c.drawRect(const Rect.fromLTWH(0, 690, 910, 330), _fill(const Color(0xFFF2D492)));
    for (var i = 0; i < 60; i++) {
      final sx = (i * 149) % 910.0;
      final sy = 710.0 + (i * 83) % 290;
      _ell(c, sx, sy, 7, 2.6, const Color(0xFFE3BE78));
    }
    _palmeira(c, 62, 880, 0.92);
    _palmeira(c, 812, 880, 0.8);
    // quiosque e guarda-sóis
    _rr(c, 668, 742, 168, 96, 10, const Color(0xFFB45309), borda: _ink, bw: 3.5);
    final telhado = Path()
      ..moveTo(650, 748)
      ..lineTo(752, 692)
      ..lineTo(854, 748)
      ..close();
    c.drawPath(telhado, _fill(const Color(0xFF7C2D12)));
    c.drawPath(telhado, _stroke(_ink, 3.5));
    _txt(c, 'LEBLON', 752, 786, 150, 27, Colors.white);
    for (final g in const [(210.0, Color(0xFFE2483D)), (470.0, Color(0xFF2B6CB0))]) {
      _line(c, Offset(g.$1, 880), Offset(g.$1, 772), _ink, 6);
      c.drawArc(Rect.fromCenter(center: Offset(g.$1, 772), width: 190, height: 84),
          math.pi, math.pi, true, _fill(g.$2));
      c.drawArc(Rect.fromCenter(center: Offset(g.$1, 772), width: 190, height: 84),
          math.pi, math.pi, false, _stroke(_ink, 3.5));
    }
    // multidão ao fundo, variada
    for (var i = 0; i < 5; i++) {
      final mx = 120.0 + i * 170 + math.sin(_t * 0.9 + i * 2.4) * 22;
      _pessoa(c,
          x: mx, y: 872, s: 0.52, dir: i.isEven ? 1 : -1,
          camisa: Color([0xFFE8B13C, 0xFFC65B7C, 0xFF4E9E6A, 0xFF3F7FBF, 0xFFE07B39][i]),
          calca: const Color(0xFF31456E), pele: const Color(0xFFD99E73),
          cabelo: const Color(0xFF2E1C10), longo: i.isOdd,
          vestido: i == 1, pose: 'walk', fase: _t * 2.4 + i);
    }
  }

  void _calcadao(Canvas c) {
    c.drawRect(const Rect.fromLTWH(0, 880, 910, 394), _fill(const Color(0xFFD8D2C8)));
    // padrão de ondas do calçadão em preto e branco
    for (var faixa = 0; faixa < 3; faixa++) {
      final y = 930.0 + faixa * 118;
      final p = Path()..moveTo(-20, y);
      for (var x = -20.0; x < 950; x += 60) {
        p.quadraticBezierTo(x + 30, y - 44, x + 60, y);
      }
      c.drawPath(p, _stroke(const Color(0xFF3A4149), 26));
    }
    for (var i = 0; i < 8; i++) {
      _line(c, Offset(i * 130.0, 880), Offset(i * 130.0 - 46, 1274),
          const Color(0xFFB8B0A2), 3);
    }
    _line(c, const Offset(0, 880), const Offset(910, 880), _ink, 4);
  }

  void _rack(Canvas c, double x0, double gy) {
    for (var i = 0; i < 6; i++) {
      final x = x0 + i * 118;
      _line(c, Offset(x, gy), Offset(x, gy - 92), const Color(0xFF475569), 9);
      _line(c, Offset(x, gy - 92), Offset(x + 66, gy - 92),
          const Color(0xFF475569), 9);
      _circ(c, x, gy - 92, 7, const Color(0xFF94A3B8));
    }
    _placa(c, 'BICICLETÁRIO', _azulMedio, Colors.white,
        y: gy - 168, w: 300, tamanho: 24, pop: 1);
  }

  void _bgRua(Canvas c, {bool volta = false}) {
    _ceu(c);
    _predios(c, 700);
    _palmeira(c, 96, 900, 1.0);
    _palmeira(c, 790, 900, 0.9);
    // ciclovia vermelha e asfalto com faixa
    c.drawRect(const Rect.fromLTWH(0, 880, 910, 150), _fill(const Color(0xFFB3372C)));
    for (var i = 0; i < 7; i++) {
      final x = (i * 150 - _t * 130) % 1050 - 70;
      _rr(c, x, 946, 82, 13, 6, Colors.white);
    }
    c.drawRect(const Rect.fromLTWH(0, 1030, 910, 244), _fill(const Color(0xFF3A4149)));
    for (var i = 0; i < 6; i++) {
      final x = (i * 180 - _t * 190) % 1080 - 80;
      _rr(c, x, 1136, 104, 16, 8, const Color(0xFFFFD94D));
    }
    _placa(c, volta ? 'VOLTA PARA IPANEMA' : 'ORLA · IPANEMA → LEBLON',
        _azulPlaca, Colors.white, y: 300, w: 560, tamanho: 26, pop: _spring(0.15, 0.8));
  }

  void _bgPortaria(Canvas c) {
    _ceu(c);
    _predios(c, 640);
    // prédio do João com portaria, porta de vidro e porteiro
    _rr(c, 90, 300, 470, 710, 12, const Color(0xFFF5EFE2), borda: _ink, bw: 4);
    for (var fy = 0; fy < 4; fy++) {
      for (var fx = 0; fx < 4; fx++) {
        _rr(c, 126 + fx * 108, 340 + fy * 108, 76, 80, 8,
            (fx + fy) % 3 == 0 ? const Color(0xFFFFE9A8) : const Color(0xFF9ED8F5),
            borda: _ink, bw: 3);
        _line(c, Offset(126 + fx * 108, 380 + fy * 108),
            Offset(202 + fx * 108, 380 + fy * 108), _ink, 3);
      }
    }
    _rr(c, 90, 762, 470, 54, 8, _azulPlaca, borda: _ink, bw: 3.5);
    _txt(c, 'EDIFÍCIO IPANEMA', 325, 789, 430, 30, Colors.white);
    // porta de vidro abrindo na dobradiça, girando no batente
    final abre = _seg(0.4, 2.2);
    _rr(c, 236, 816, 180, 196, 6, const Color(0xFF2B3A4A), borda: _ink, bw: 4);
    c.save();
    c.translate(236, 816);
    c.transform((Matrix4.identity()
          ..setEntry(3, 2, 0.0016)
          ..rotateY(-abre * 1.15))
        .storage);
    _rr(c, 0, 0, 180, 196, 6, const Color(0xAA9ED8F5), borda: _ink, bw: 4);
    _line(c, const Offset(150, 70), const Offset(150, 126), _ink, 7);
    c.restore();
    _rr(c, 600, 816, 220, 196, 10, const Color(0xFFE8DCC8), borda: _ink, bw: 3.5);
    _txt(c, 'PORTARIA', 710, 852, 200, 25, _escuro);
    _pessoa(c,
        x: 710, y: 1012, s: 0.62, dir: -1,
        camisa: const Color(0xFF31517D), calca: const Color(0xFF20242A),
        pele: const Color(0xFF8A5A38), cabelo: const Color(0xFF14100C),
        braco: 'up', rotulo: null);
    c.drawRect(const Rect.fromLTWH(0, 1010, 910, 264), _fill(const Color(0xFFCFC8BA)));
    for (var i = 0; i < 7; i++) {
      _line(c, Offset(i * 150.0, 1010), Offset(i * 150.0 - 40, 1274),
          const Color(0xFFB0A894), 3);
    }
    _palmeira(c, 806, 1010, 0.86);
  }

  void _bgQuadra(Canvas c, {bool fim = false}) {
    _bgPraia(c, entardecer: fim);
    // areia da quadra em primeiro plano
    c.drawRect(const Rect.fromLTWH(0, 880, 910, 394), _fill(const Color(0xFFF2D492)));
    for (var i = 0; i < 46; i++) {
      _ell(c, (i * 167) % 910.0, 900.0 + (i * 71) % 340, 9, 3,
          const Color(0xFFE3BE78));
    }
    // rede de futevôlei com malha
    _line(c, const Offset(70, 1010), const Offset(70, 700), _ink, 10);
    _line(c, const Offset(840, 1010), const Offset(840, 700), _ink, 10);
    _rr(c, 70, 700, 770, 34, 8, _vermelho, borda: _ink, bw: 3.5);
    _txt(c, 'FUTEVÔLEI · LEBLON', 455, 717, 500, 24, Colors.white);
    for (var i = 0; i <= 14; i++) {
      _line(c, Offset(70 + i * 55.0, 734), Offset(70 + i * 55.0, 852),
          Colors.white.withValues(alpha: 0.85), 2.6);
    }
    for (var i = 0; i < 4; i++) {
      _line(c, Offset(70, 764.0 + i * 30), Offset(840, 764.0 + i * 30),
          Colors.white.withValues(alpha: 0.7), 2.4);
    }
    _line(c, const Offset(70, 852), const Offset(840, 852), _ink, 4);
  }

  void _bola(Canvas c, double x, double y, double r) {
    _circ(c, x, y, r, Colors.white, borda: _ink, bw: 3.5);
    _circ(c, x, y, r * 0.34, _ink);
    for (var i = 0; i < 5; i++) {
      final a = i * math.pi * 2 / 5 + _t * 2;
      _line(c, Offset(x + math.cos(a) * r * 0.34, y + math.sin(a) * r * 0.34),
          Offset(x + math.cos(a) * r, y + math.sin(a) * r), _ink, 2.6);
    }
  }

  void _bgDelegaciaExt(Canvas c, {double luz = 0}) {
    _ceu(c, entardecer: true);
    _rr(c, 70, 380, 770, 632, 14, const Color(0xFFEDE6D8), borda: _ink, bw: 4.5);
    _rr(c, 70, 380, 770, 96, 14, _azulPlaca, borda: _ink, bw: 4);
    _txt(c, 'DELEGACIA DE POLÍCIA', 455, 428, 720, 42, Colors.white);
    for (var fx = 0; fx < 5; fx++) {
      _rr(c, 116 + fx * 146, 520, 104, 128, 8,
          fx.isEven ? const Color(0xFFFFE9A8) : const Color(0xFF9ED8F5),
          borda: _ink, bw: 3.5);
      _line(c, Offset(168 + fx * 146, 520), Offset(168 + fx * 146, 648), _ink, 3);
    }
    // porta central abrindo na dobradiça com perspectiva
    _rr(c, 365, 716, 180, 296, 8, const Color(0xFF2B3A4A), borda: _ink, bw: 4.5);
    final abre = _seg(1.6, 3.2);
    c.save();
    c.translate(365, 716);
    c.transform((Matrix4.identity()
          ..setEntry(3, 2, 0.0018)
          ..rotateY(-abre * 1.2))
        .storage);
    _rr(c, 0, 0, 180, 296, 8, const Color(0xFF5B4632), borda: _ink, bw: 4.5);
    _rr(c, 24, 28, 132, 104, 8, const Color(0xAA9ED8F5), borda: _ink, bw: 3.5);
    _circ(c, 152, 168, 9, const Color(0xFFC9A24D), borda: _ink, bw: 3);
    c.restore();
    // viatura com luz piscando
    _rr(c, 596, 884, 268, 92, 22, Colors.white, borda: _ink, bw: 4);
    _rr(c, 656, 824, 150, 72, 18, const Color(0xFF9ED8F5), borda: _ink, bw: 4);
    _rr(c, 596, 922, 268, 30, 8, _azulPlaca);
    _txt(c, 'POLÍCIA', 730, 937, 200, 24, Colors.white);
    _circ(c, 656, 982, 34, _ink);
    _circ(c, 656, 982, 15, const Color(0xFF9AA4AE));
    _circ(c, 806, 982, 34, _ink);
    _circ(c, 806, 982, 15, const Color(0xFF9AA4AE));
    final pisca = math.sin(_t * 9) > 0;
    _circ(c, 700, 812, 17, pisca ? _vermelho : const Color(0xFF7A1E28),
        borda: _ink, bw: 3);
    _circ(c, 762, 812, 17, pisca ? const Color(0xFF31517D) : const Color(0xFF2B6CF0),
        borda: _ink, bw: 3);
    if (luz > 0) {
      c.drawRect(const Rect.fromLTWH(0, 0, 910, 1274),
          _fill((pisca ? _vermelho : const Color(0xFF2B6CF0))
              .withValues(alpha: 0.13 * luz)));
    }
    c.drawRect(const Rect.fromLTWH(0, 1010, 910, 264), _fill(const Color(0xFFB8B0A2)));
    for (var i = 0; i < 7; i++) {
      _line(c, Offset(i * 150.0, 1010), Offset(i * 150.0 - 40, 1274),
          const Color(0xFF9A9284), 3);
    }
  }

  void _bgDelegaciaInt(Canvas c) {
    c.drawRect(const Rect.fromLTWH(0, 0, 910, 1274), _fill(const Color(0xFFE9E2D2)));
    for (var i = 0; i < 6; i++) {
      _line(c, Offset(i * 182.0, 180), Offset(i * 182.0, 1010),
          const Color(0xFFD8CFBA), 3);
    }
    _rr(c, 0, 180, 910, 84, 0, _azulPlaca);
    _txt(c, 'DELEGACIA · SALA DE DECLARAÇÕES', 455, 222, 840, 34, Colors.white);
    // janela com persiana, relógio, quadro de avisos, brasão
    _rr(c, 618, 316, 232, 252, 10, const Color(0xFF9ED8F5), borda: _ink, bw: 4);
    for (var i = 0; i < 7; i++) {
      _line(c, Offset(618, 348.0 + i * 32), Offset(850, 348.0 + i * 32),
          Colors.white.withValues(alpha: 0.75), 7);
    }
    _circ(c, 150, 360, 52, Colors.white, borda: _ink, bw: 4.5);
    _line(c, const Offset(150, 360), const Offset(150, 326), _ink, 5);
    final ang = _t * 0.5;
    _line(c, const Offset(150, 360),
        Offset(150 + math.sin(ang) * 38, 360 - math.cos(ang) * 38), _vermelho, 4);
    _rr(c, 286, 316, 252, 190, 10, const Color(0xFF8A5A30), borda: _ink, bw: 4);
    for (var i = 0; i < 6; i++) {
      _rr(c, 306 + (i % 3) * 78, 336 + (i ~/ 3) * 82, 62, 68, 5, Colors.white,
          borda: _ink, bw: 2.4);
      _circ(c, 337 + (i % 3) * 78, 344 + (i ~/ 3) * 82, 6, _vermelho);
    }
    // mesa com papéis, computador e luminária
    _rr(c, 330, 884, 430, 42, 10, const Color(0xFF6E4A26), borda: _ink, bw: 4);
    _rr(c, 356, 926, 34, 86, 6, const Color(0xFF5B3A1E));
    _rr(c, 700, 926, 34, 86, 6, const Color(0xFF5B3A1E));
    _rr(c, 600, 742, 150, 104, 10, _ink);
    _rr(c, 612, 754, 126, 80, 6, const Color(0xFFBFE8FF));
    _txt(c, 'CAM 02', 675, 782, 116, 22, _vermelho);
    _bike(c, 675, 828, 0.34);
    _rr(c, 392, 846, 120, 40, 5, Colors.white, borda: _ink, bw: 3);
    _line(c, const Offset(406, 860), const Offset(498, 860), const Color(0xFF9AA4AE), 3);
    _line(c, const Offset(406, 874), const Offset(482, 874), const Color(0xFF9AA4AE), 3);
    c.drawRect(const Rect.fromLTWH(0, 1010, 910, 264), _fill(const Color(0xFFC9BFA8)));
    for (var i = 0; i < 6; i++) {
      _line(c, Offset(i * 182.0, 1010), Offset(i * 182.0 - 60, 1274),
          const Color(0xFFB0A48C), 3);
    }
  }

  void _bgCorredor(Canvas c) {
    c.drawRect(const Rect.fromLTWH(0, 0, 910, 1274), _fill(const Color(0xFFEFE6D4)));
    _rr(c, 0, 180, 910, 70, 0, const Color(0xFF8A5A30));
    _txt(c, 'CORREDOR · APARTAMENTO DO JOÃO', 455, 215, 820, 30, Colors.white);
    // porta do apartamento abrindo na dobradiça
    _rr(c, 520, 400, 250, 612, 10, const Color(0xFF2B3A4A), borda: _ink, bw: 5);
    final abre = _seg(4.2, 5.6);
    c.save();
    c.translate(520, 400);
    c.transform((Matrix4.identity()
          ..setEntry(3, 2, 0.0018)
          ..rotateY(-abre * 1.25))
        .storage);
    _rr(c, 0, 0, 250, 612, 10, const Color(0xFF7A4A28), borda: _ink, bw: 5);
    _rr(c, 34, 44, 182, 220, 10, const Color(0xFF8A5A30), borda: _ink, bw: 3.5);
    _rr(c, 34, 320, 182, 240, 10, const Color(0xFF8A5A30), borda: _ink, bw: 3.5);
    _circ(c, 216, 330, 13, const Color(0xFFC9A24D), borda: _ink, bw: 3.5);
    _circ(c, 125, 150, 22, const Color(0xFFC9A24D), borda: _ink, bw: 3.5);
    _txt(c, '602', 125, 150, 60, 22, _escuro);
    c.restore();
    // quadros e luminária no corredor
    _rr(c, 96, 360, 190, 250, 10, const Color(0xFF9ED8F5), borda: _ink, bw: 4);
    _bike(c, 191, 560, 0.62, kick: true);
    _txt(c, 'BIKE LEGAL', 191, 404, 170, 24, _escuro);
    _circ(c, 455, 330, 30, const Color(0xFFFFE9A8), borda: _ink, bw: 3.5);
    _circ(c, 455, 330, 62, const Color(0x33FFE9A8));
    c.drawRect(const Rect.fromLTWH(0, 1010, 910, 264), _fill(const Color(0xFFB8A888)));
    _rr(c, 250, 1060, 420, 150, 16, const Color(0xFFB3372C), borda: _ink, bw: 3.5);
    _rr(c, 282, 1086, 356, 98, 12, const Color(0xFFD92B3A));
  }

  void _bgMonitor(Canvas c) {
    c.drawRect(const Rect.fromLTWH(0, 0, 910, 1274), _fill(const Color(0xFF232A33)));
    _rr(c, 0, 180, 910, 80, 0, const Color(0xFF141A21));
    _txt(c, 'CIRCUITO DE CÂMERAS DA PRAIA', 455, 220, 840, 34, Colors.white);
    // monitor grande com a gravação: João saindo com a bicicleta
    _rr(c, 56, 300, 798, 470, 22, const Color(0xFF0E1319), borda: Colors.white, bw: 4);
    c.save();
    c.clipRRect(RRect.fromRectAndRadius(
        const Rect.fromLTWH(76, 320, 758, 430), const Radius.circular(14)));
    c.translate(76 + (758 - 910 * 430 / 1274) / 2, 320);
    c.scale(430 / 1274, 430 / 1274);
    _bgPraia(c);
    _calcadao(c);
    _rack(c, 60, 980);
    final mx = _anda(300, 760, 3.2, 10.5);
    _bike(c, mx, 1016, 1.0, rot: _fase(3.2, 10.5, dist: 460));
    _joao(c, mx, y: 1016, s: 1.0, pose: 'bike', fase: _fase(3.2, 10.5, dist: 460),
        rotulo: false);
    c.restore();
    // scanlines e REC piscando
    for (var i = 0; i < 12; i++) {
      _line(c, Offset(76, 340.0 + i * 36), Offset(834, 340.0 + i * 36),
          Colors.white.withValues(alpha: 0.06), 5);
    }
    if (math.sin(_t * 4) > -0.2) _circ(c, 122, 356, 13, _vermelho);
    _txt(c, 'REC · CAM 02', 232, 356, 220, 26, Colors.white);
    _txt(c, 'LEBLON · BICICLETÁRIO', 660, 722, 330, 24, const Color(0xFF7DFFB0));
    c.drawRect(const Rect.fromLTWH(0, 1010, 910, 264), _fill(const Color(0xFF2E3742)));
  }

  void _bgPatio(Canvas c) {
    _ceu(c, entardecer: true);
    _rr(c, 40, 360, 830, 430, 14, const Color(0xFFEDE6D8), borda: _ink, bw: 4);
    _rr(c, 40, 360, 830, 84, 14, _azulPlaca, borda: _ink, bw: 4);
    _txt(c, 'PÁTIO DA DELEGACIA', 455, 402, 700, 38, Colors.white);
    for (var fx = 0; fx < 5; fx++) {
      _rr(c, 92 + fx * 158, 486, 112, 150, 8, const Color(0xFF9ED8F5),
          borda: _ink, bw: 3.5);
    }
    c.drawRect(const Rect.fromLTWH(0, 790, 910, 484), _fill(const Color(0xFFCFC8BA)));
    for (var i = 0; i < 7; i++) {
      _line(c, Offset(i * 150.0, 790), Offset(i * 150.0 - 70, 1274),
          const Color(0xFFB0A894), 3);
    }
    _line(c, const Offset(0, 1010), const Offset(910, 1010),
        const Color(0xFFFFD21F), 10);
  }

  void _calendario(Canvas c, double x, double y, double pop) {
    if (pop <= 0.02) return;
    c.save();
    c.translate(x, y);
    final s = 0.7 + 0.3 * _clamp(pop, 0, 1);
    c.scale(s, s);
    _rr(c, -104, -84, 208, 172, 14, const Color(0xFFFDF8EC), borda: _ink, bw: 4);
    _rr(c, -104, -84, 208, 44, 14, _vermelho);
    _txt(c, '2 ANOS DE ROTINA', 0, -62, 196, 21, Colors.white);
    const dias = ['SEG', 'TER', 'QUA', 'QUI', 'SEX', 'SÁB', 'DOM'];
    for (var i = 0; i < 7; i++) {
      final dx = -78.0 + (i % 4) * 52;
      final dy = -6.0 + (i ~/ 4) * 52;
      final on = i == 0 || i == 2 || i == 4;
      _rr(c, dx - 23, dy - 21, 46, 42, 8,
          on ? _amarelo : const Color(0xFFE8E2D2),
          borda: const Color(0x6620302D), bw: 2.4);
      _txt(c, dias[i], dx, dy, 44, 16, _escuro, linhas: 1);
      if (on) _circ(c, dx + 15, dy - 13, 6, _vermelho);
    }
    c.restore();
  }

  void _pensamento(Canvas c, double x, double y, String texto) {
    for (var i = 0; i < 3; i++) {
      _circ(c, x - 90 + i * 34, y + 96 - i * 30, 12.0 + i * 8, Colors.white,
          borda: _ink, bw: 3);
    }
    _ell(c, x, y, 190, 104, Colors.white);
    c.drawOval(Rect.fromCenter(center: Offset(x, y), width: 380, height: 208),
        _stroke(_ink, 4));
    _txt(c, texto, x, y, 320, 27, _ink, peso: FontWeight.w800, linhas: 3);
  }

  void _abertura(Canvas c) {
    final pisca = math.sin(_t * 7.5) > 0;
    c.drawRect(const Rect.fromLTWH(0, 0, 300, 1274),
        _fill(_vermelho.withValues(alpha: pisca ? 0.30 : 0.05)));
    c.drawRect(const Rect.fromLTWH(610, 0, 300, 1274),
        _fill(const Color(0xFF2B6CF0).withValues(alpha: pisca ? 0.05 : 0.30)));
    _placa(c, 'OAB XLIII · QUESTÃO 60', _azulPlaca, Colors.white,
        y: 196, w: 700, tamanho: 38, pop: _spring(0.1, 0.8));
    (String, Color, Color, double)? faixa;
    if (_t < 2.73) {
      faixa = ('ELE LEVOU A BICICLETA DELA!', _vermelho, Colors.white, 0.12);
    } else if (_t < 7.06) {
      faixa = ('COMO SE NADA TIVESSE ACONTECIDO', const Color(0xFF101820),
          const Color(0xFFFFD94D), 2.85);
    } else if (_t < 9.65) {
      faixa = ('DIAS DEPOIS: DELEGACIA', _azulMedio, Colors.white, 7.15);
    }
    if (faixa != null) {
      final pop = _spring(faixa.$4, faixa.$4 + 0.6);
      c.save();
      c.translate(455, 448);
      c.rotate(-0.028);
      final s = 0.7 + 0.3 * _clamp(pop, 0, 1);
      c.scale(s, s);
      _rr(c, -400, -48, 800, 96, 18, faixa.$2, borda: Colors.white, bw: 4.5);
      _txt(c, faixa.$1, 0, 0, 760, faixa.$1.length > 26 ? 37 : 47, faixa.$3);
      c.restore();
    } else {
      final pop = _spring(9.75, 10.45);
      final beat = 1 + 0.03 * math.sin(_t * 6);
      c.save();
      c.translate(455, 448);
      c.rotate(-0.05);
      final s = (0.55 + 0.45 * _clamp(pop, 0, 1)) * beat;
      c.scale(s, s);
      _rr(c, -342, -70, 684, 140, 18, _amarelo, borda: _vermelho, bw: 7);
      _txt(c, 'ISSO FOI FURTO?', 0, 0, 650, 76, _escuro);
      c.restore();
      if (_t > 11.0) {
        _placa(c, 'ELE JURA QUE ERA A DELE', const Color(0xFF101820),
            Colors.white, y: 580, w: 640, tamanho: 27, pop: _spring(11.0, 11.6));
      }
    }
  }

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 910, size.height / 1274);
    final n = _mapaCenas[cena];
    switch (n) {
      case 1:
        _bgPraia(canvas);
        _calcadao(canvas);
        _rack(canvas, 36, 970);
        _bike(canvas, 150, 976, 0.92, kick: true);
        _fernanda(canvas, 640,
            expr: _t < 2.73 ? 'normal' : (_t < 7.06 ? 'surprise' : 'worried'),
            braco: _t < 2.73 ? 'hold' : (_t < 7.06 ? 'point' : 'face'));
        if (_t < 1.1) {
          _bike(canvas, 252, 980, 0.98, kick: true);
          _joao(canvas, _anda(420, 330, 0, 1.1),
              pose: 'walk', fase: _fase(0, 1.1, dist: 90));
        } else if (_t < 2.73) {
          final x = _anda(330, 430, 1.1, 2.73);
          _bike(canvas, x + 76, 1014, 0.98, rot: _fase(1.1, 2.73, dist: 100));
          _joao(canvas, x, pose: 'walk', fase: _fase(1.1, 2.73, dist: 100),
              braco: 'hold');
        } else if (_t < 9.65) {
          final x = _t < 3.55 ? 512.0 : _anda(512, 806, 3.55, 9.65);
          _bike(canvas, x, 1016, 1.02, rot: _fase(2.73, 9.65, dist: 394));
          _joao(canvas, x, y: 1016, s: 1.02, pose: 'bike',
              fase: _fase(2.73, 9.65, dist: 394),
              expr: _t < 7.06 ? 'happy' : 'worried');
        } else {
          _bike(canvas, 806, 1016, 1.02, rot: 394 / 34);
          _joao(canvas, 806, y: 1016, s: 1.02, dir: -1, pose: 'bike',
              fase: 394 / 54 * math.pi, expr: 'worried');
        }
        _abertura(canvas);
        break;
      case 2:
        _bgPortaria(canvas);
        if (_t < 5.58) {
          _joao(canvas, _anda(292, 330, 0, 5.58), s: 1.02, expr: 'happy',
              braco: 'up');
          _bike(canvas, 446, 1014, 1.0, kick: true);
        } else if (_t < 8.31) {
          final x = _anda(330, 446, 5.58, 8.31);
          _bike(canvas, x + 76, 1014, 1.0, rot: _fase(5.58, 8.31, dist: 116));
          _joao(canvas, x, s: 1.02, expr: 'happy', pose: 'walk',
              fase: _fase(5.58, 8.31, dist: 116), braco: 'hold');
        } else if (_t < 9.2) {
          _bike(canvas, 522, 1016, 1.02);
          _joao(canvas, _anda(446, 522, 8.31, 9.2), y: 1016, s: 1.02,
              pose: 'bike', fase: 0, expr: 'happy');
        } else {
          final x = _anda(522, 852, 9.2, 18.1);
          _bike(canvas, x, 1016, 1.02, rot: _fase(9.2, 18.1, dist: 330));
          _joao(canvas, x, y: 1016, s: 1.02, pose: 'bike',
              fase: _fase(9.2, 18.1, dist: 330), expr: 'happy');
        }
        _calendario(canvas, 706, 580, _spring(1.68, 2.4));
        _placaSeq(canvas, [
          (0.15, 'JOÃO MORA EM IPANEMA', _azulPlaca, Colors.white, 240, 560, 25),
          (2.7, 'AULA DE FUTEVÔLEI NA PRAIA DO LEBLON', _azulPlaca, Colors.white, 240, 700, 23),
          (5.7, 'TRÊS VEZES POR SEMANA, ELE SAI DE CASA', _vermelho, Colors.white, 240, 700, 22),
          (8.4, 'ATRAVESSA A ORLA E CHEGA PARA TREINAR', _azulPlaca, Colors.white, 1150, 700, 22),
          (11.1, 'SEMPRE NO MESMO HORÁRIO E CAMINHO', _amarelo, _escuro, 1150, 700, 23),
        ]);
        if (_t >= 14.49 && _t < 18.41) {
          _balao(canvas, 560, 560, 'Três vezes por semana, há dois anos, sem falta.', 14.49);
        }
        _titulo(canvas, 'JOÃO SAI DE CASA');
        break;
      case 3:
        _bgRua(canvas);
        // detalhe ampliado à direita, como no artefato
        _rr(canvas, 560, 400, 320, 300, 22, Colors.white.withValues(alpha: 0.92),
            borda: _ink, bw: 4);
        _bike(canvas, 720, 640, 1.05, kick: true, rotulo: _t > 3.71);
        if (_t > 0.7 && _t < 3.71) {
          _txt(canvas, 'Elétrica', 720, 452, 260, 30, _escuro);
          _anel(canvas, 748, 560, 44, 34, const Color(0xFF2B6CB0));
        } else if (_t >= 3.71 && _t < 5.18) {
          _txt(canvas, 'Marca: Bike Legal', 720, 452, 290, 28, _escuro);
        } else if (_t >= 5.18 && _t < 6.5) {
          _txt(canvas, 'Cor: preta', 720, 452, 260, 30, _escuro);
          _anel(canvas, 720, 560, 130, 84, const Color(0xFF22303A));
        } else if (_t >= 6.5 && _t < 8.12) {
          _txt(canvas, 'Banco de couro marrom', 720, 452, 300, 27, _escuro);
          _anel(canvas, 696, 536, 52, 30, const Color(0xFF8A5A30));
        }
        final ida = _t < 7;
        final x = ida ? _anda(150, 430, 0, 7) : _anda(430, 170, 7, 14);
        _bike(canvas, x, 1016, 1.06,
            rot: ida ? _fase(0, 7, dist: 280) : -_fase(7, 14, dist: 260),
            dir: ida ? 1 : -1);
        _joao(canvas, x, y: 1016, s: 1.06, dir: ida ? 1 : -1, pose: 'bike',
            fase: ida ? _fase(0, 7, dist: 280) : -_fase(7, 14, dist: 260),
            expr: ida ? 'happy' : 'normal');
        _placaSeq(canvas, [
          (8.2, 'ELE CONHECIA O MODELO DE COR', _amarelo, _escuro, 1150, 620, 24),
          (10.9, 'O DETALHE QUE AINDA IA CONFUNDIR TUDO', _vermelho, Colors.white, 1150, 700, 22),
        ]);
        _titulo(canvas, 'A BICICLETA DELE');
        break;
      case 4:
        _bgPraia(canvas);
        _calcadao(canvas);
        _rafael(canvas, 706, s: 1.08, dir: -1, braco: 'up');
        _pessoa(canvas, x: 590, s: 0.95, dir: -1,
            camisa: const Color(0xFF4E9E6A), calca: const Color(0xFF31456E),
            pele: const Color(0xFF8A5A34), cabelo: const Color(0xFF1D1D22),
            expr: 'happy', braco: 'up', rotulo: null);
        if (_t < 2.6) {
          final x = _anda(150, 310, 0, 2.6);
          _bike(canvas, x, 1016, 1.04, rot: _fase(0, 2.6, dist: 160));
          _joao(canvas, x, y: 1016, s: 1.04, pose: 'bike',
              fase: _fase(0, 2.6, dist: 160), expr: 'happy');
        } else if (_t < 5.4) {
          _bike(canvas, 310, 1014, 1.04, kick: true);
          _joao(canvas, _anda(310, 420, 2.6, 5.4), s: 1.05, expr: 'happy',
              pose: 'walk', fase: _fase(2.6, 5.4, dist: 110), braco: 'up');
        } else {
          _bike(canvas, 310, 1014, 1.04, kick: true);
          _joao(canvas, _anda(420, 560, 5.4, 12.2), s: 1.05, expr: 'happy',
              pose: 'walk', fase: _fase(5.4, 12.2, dist: 140));
        }
        if (_t >= 9.29) {
          _balao(canvas, 620, 560, 'Bora, João. Hoje o jogo vai ser bom.', 9.29);
        }
        _placaSeq(canvas, [
          (0.9, 'CHEGOU AO LEBLON PARA MAIS UM TREINO', _azulPlaca, Colors.white, 1150, 700, 22),
          (3.7, 'CUMPRIMENTOU A TURMA NA AREIA', _azulPlaca, Colors.white, 1150, 640, 23),
          (5.5, 'E FOI DIRETO PARA A QUADRA', _amarelo, _escuro, 1150, 620, 24),
        ]);
        _titulo(canvas, 'CHEGADA AO LEBLON');
        break;
      case 5:
        _bgPraia(canvas);
        _calcadao(canvas);
        _rack(canvas, 60, 980);
        _bike(canvas, 150, 986, 0.9, kick: true);
        if (_t < 3.4) {
          final x = _anda(560, 330, 0, 3.4);
          _bike(canvas, x - 76, 1014, 1.0, rot: -_fase(0, 3.4, dist: 230), dir: -1);
          _joao(canvas, x, dir: -1, pose: 'walk',
              fase: _fase(0, 3.4, dist: 230), braco: 'hold');
        } else if (_t < 6.9) {
          _bike(canvas, 254, 1014, 1.05, kick: true, dir: -1);
          _joao(canvas, 316, dir: -1, braco: 'point');
          if (_t > 4.46 && _t < 5.67) {
            _focoCinza(canvas, 254, 916, 130, 88, 'TRAVOU A RODA DA BICICLETA');
          }
          if (_t >= 5.67) {
            // cadeado fechando
            _rr(canvas, 226, 940, 56, 48, 10, const Color(0xFF39424C),
                borda: _ink, bw: 3.5);
            canvas.drawArc(Rect.fromCenter(center: const Offset(254, 940), width: 44, height: 44),
                math.pi, math.pi, false, _stroke(_ink, 8));
            _circ(canvas, 254, 962, 8, _amarelo);
          }
        } else {
          _bike(canvas, 254, 1014, 1.05, kick: true, dir: -1);
          _joao(canvas, _anda(316, 742, 6.9, 9.45), expr: 'happy', pose: 'walk',
              fase: _fase(6.9, 9.45, dist: 426));
        }
        _placaSeq(canvas, [
          (1.8, 'DEIXOU A BICICLETA NO BICICLETÁRIO', _azulPlaca, Colors.white, 1150, 680, 23),
          (4.5, 'JUNTO DAS OUTRAS', _azulMedio, Colors.white, 1150, 520, 24),
          (5.75, 'TRAVOU A RODA E ENTROU PARA TREINAR', _amarelo, _escuro, 1150, 700, 22),
          (8.2, 'SEM OLHAR PARA TRÁS', _azulPlaca, Colors.white, 1150, 560, 24),
        ]);
        _titulo(canvas, 'BICICLETA ESTACIONADA');
        break;
      case 6:
        _bgQuadra(canvas);
        _rafael(canvas, 128, s: 1.06, braco: 'point');
        _pessoa(canvas, x: 790, s: 1.0, dir: -1,
            camisa: const Color(0xFF3F7FBF), calca: const Color(0xFF31456E),
            pele: const Color(0xFFE0AA7E), cabelo: const Color(0xFF4A3220),
            expr: 'happy', braco: 'protect', rotulo: null);
        double jx;
        var pose = 'run';
        var expr = 'normal';
        var braco = 'down';
        double jy = _gy;
        if (_t < 2.81) {
          jx = _anda(360, 430, 0.2, 2.81);
        } else if (_t < 4.8) {
          jx = _anda(430, 300, 2.81, 4.8);
        } else if (_t < 6.4) {
          final p = _seg(4.8, 6.4);
          jx = _lerp(300, 440, p);
          jy = _gy - math.sin(p * math.pi) * 150;
          pose = 'jump';
          braco = 'up';
        } else if (_t < 8.7) {
          jx = 440;
          pose = 'stand';
          expr = 'surprise';
          braco = 'protect';
        } else if (_t < 11.5) {
          final p = _seg(8.7, 11.5);
          jx = _lerp(440, 580, p);
          jy = _gy - math.sin(p * math.pi) * 52;
          pose = 'run';
        } else {
          jx = 580;
          pose = 'stand';
          expr = 'happy';
          braco = 'up';
        }
        // areia levantando nos pés
        for (var i = 0; i < 14; i++) {
          final ax = jx - 60 + (i * 37 + _t * 160) % 130;
          final ay = _gy - ((i * 53 + _t * 220) % 70);
          _circ(canvas, ax, ay, 4.5, const Color(0xFFE3BE78));
        }
        _joao(canvas, jx, y: jy, s: 1.08, pose: pose, expr: expr, braco: braco,
            fase: _t * 3.2, suor: _t > 8.7);
        final bolaX = 455 + math.sin(_t * 1.55) * 300;
        final bolaY = 640 - math.sin(_t * 3.1).abs() * 170;
        _bola(canvas, bolaX, bolaY, 30);
        if (_t >= 11.25) {
          _balao(canvas, 330, 470,
              'Isso, João. Sobe firme, ataca e volta rápido para a defesa.', 11.25);
        }
        _placaSeq(canvas, [
          (0.2, 'O TREINO FOI PUXADO DO COMEÇO AO FIM', _azulPlaca, Colors.white, 1150, 700, 22),
          (2.9, 'CORRIDA NA AREIA FOFA', _azulMedio, Colors.white, 1150, 560, 24),
          (4.9, 'SALTO ALTO NA REDE', _vermelho, Colors.white, 1150, 560, 25),
          (6.4, 'DEFESA NO PEITO', _azulPlaca, Colors.white, 1150, 520, 25),
          (8.7, 'MUITA AREIA LEVANTANDO A CADA BOLA', _amarelo, _escuro, 1150, 680, 22),
        ]);
        _titulo(canvas, 'TREINO DE FUTEVÔLEI');
        break;
      case 7:
        _bgPraia(canvas);
        _calcadao(canvas);
        _rack(canvas, 300, 980);
        _bike(canvas, 428, 986, 0.95, kick: true, rotulo: _t > 9.49);
        if (_t < 5.2) {
          final x = _anda(110, 464, 0.92, 5.2);
          _bike(canvas, x + 76, 1014, 1.0, rot: _fase(0.92, 5.2, dist: 354));
          _fernanda(canvas, x, dir: 1, pose: 'walk',
              fase: _fase(0.92, 5.2, dist: 354), braco: 'hold');
        } else if (_t < 10.55) {
          _bike(canvas, 540, 1014, 1.04, kick: true, rotulo: _t > 9.49);
          _fernanda(canvas, 464, dir: 1, expr: 'happy',
              braco: _t < 6.39 ? 'point' : 'up');
        } else {
          _bike(canvas, 540, 1014, 1.04, kick: true, rotulo: true);
          _fernanda(canvas, _anda(464, 852, 10.55, 14.1), dir: 1, expr: 'happy',
              pose: 'walk', fase: _fase(10.55, 14.1, dist: 388));
        }
        if (_t > 6.39 && _t < 9.49) {
          _anel(canvas, 428, 916, 112, 86);
          _anel(canvas, 540, 916, 112, 86);
        }
        if (_t > 10.55) {
          _anel(canvas, 405, 886, 42, 28, const Color(0xFF8A5A30));
          _anel(canvas, 517, 886, 42, 28, const Color(0xFF8A5A30));
        }
        _placaSeq(canvas, [
          (1.0, 'FERNANDA ESTACIONOU NO MESMO BICICLETÁRIO', _azulPlaca, Colors.white, 1150, 740, 21),
          (6.5, 'UMA BICICLETA IDÊNTICA À DO JOÃO', _vermelho, Colors.white, 1150, 680, 23),
          (9.6, 'MESMA MARCA', _azulMedio, Colors.white, 1150, 480, 25),
          (10.65, 'MESMA COR PRETA E MESMO BANCO MARROM', _amarelo, _escuro, 1150, 720, 21),
        ]);
        _titulo(canvas, 'FERNANDA CHEGA');
        break;
      case 8:
        _bgPraia(canvas);
        _calcadao(canvas);
        _bike(canvas, 228, 1000, 1.25, kick: true, rotulo: true);
        _bike(canvas, 682, 1000, 1.25, kick: true, rotulo: true);
        _anel(canvas, 228, 920, 158, 98);
        _anel(canvas, 682, 920, 158, 98);
        _txt(canvas, '=', 455, 900, 80, 72, _vermelho);
        if (_t >= 3.27 && _t < 6.92) {
          _joao(canvas, _anda(120, 760, 3.27, 6.92), y: 1044, s: 0.98,
              expr: 'sad', pose: 'run', fase: _fase(3.27, 6.92, dist: 640),
              suor: true);
        } else if (_t >= 6.92) {
          _joao(canvas, 455, y: 1044, s: 0.98, expr: 'surprise', braco: 'shrug');
          _txt(canvas, '?', 548, 742, 70, 64, _vermelho);
        }
        _placaSeq(canvas, [
          (0.15, 'AS DUAS FICARAM LADO A LADO', _azulPlaca, Colors.white, 1150, 640, 24),
          (1.95, 'PRATICAMENTE GÊMEAS', _vermelho, Colors.white, 1150, 580, 26),
          (3.35, 'QUEM OLHASSE RÁPIDO, CANSADO E COM PRESSA', _azulMedio, Colors.white, 1150, 740, 20),
          (7.0, 'NÃO CONSEGUIRIA DISTINGUIR UMA DA OUTRA', _amarelo, _escuro, 1150, 720, 21),
        ]);
        _titulo(canvas, 'DUAS LADO A LADO');
        break;
      case 9:
        _bgQuadra(canvas, fim: true);
        _rafael(canvas, 190, s: 1.06, braco: _t < 4.3 ? 'up' : 'down');
        _pessoa(canvas, x: 640, s: 0.98, dir: -1,
            camisa: const Color(0xFF4E9E6A), calca: const Color(0xFF31456E),
            pele: const Color(0xFF8A5A34), cabelo: const Color(0xFF1D1D22),
            expr: 'happy', braco: 'up', rotulo: null);
        if (_t < 4.3) {
          _joao(canvas, 420, s: 1.06, dir: -1,
              expr: _t < 1.31 ? 'sad' : 'happy',
              braco: _t < 1.31 ? 'hold' : 'up', suor: true);
        } else {
          _joao(canvas, _anda(420, 806, 4.3, 11.6), s: 1.06, expr: 'happy',
              pose: 'walk', fase: _fase(4.3, 11.6, dist: 386),
              braco: 'carry', bolsa: true);
        }
        if (_t >= 8.89) {
          _balao(canvas, 330, 500, 'Bom treino, João. Até a próxima aula.', 8.89);
        }
        _placaSeq(canvas, [
          (0.15, 'AO FINAL DO TREINO', _azulPlaca, Colors.white, 1150, 540, 25),
          (1.4, 'JOÃO SE DESPEDIU DA TURMA', _azulMedio, Colors.white, 1150, 620, 24),
          (3.15, 'PEGOU AS COISAS DELE', _azulPlaca, Colors.white, 1150, 560, 24),
          (5.2, 'FOI AO BICICLETÁRIO BUSCAR A BICICLETA', _amarelo, _escuro, 1150, 700, 22),
        ]);
        _titulo(canvas, 'FIM DO TREINO');
        break;
      case 10:
        _bgPraia(canvas);
        _calcadao(canvas);
        _rack(canvas, 120, 980);
        _bike(canvas, 250, 986, 0.97, kick: true);
        if (_t < 5.36) {
          _bike(canvas, 348, 986, 0.97, kick: true);
          _joao(canvas, _anda(700, 436, 0.2, 5.36), dir: -1, expr: 'sad',
              pose: 'walk', fase: _fase(0.2, 5.36, dist: 264),
              braco: 'carry', bolsa: true, suor: true);
        } else if (_t < 7.39) {
          _bike(canvas, 348, 1014, 1.02, kick: _t < 6.22);
          _joao(canvas, _anda(436, 348, 5.36, 7.39), y: 1014, dir: _t < 6.22 ? -1 : 1,
              expr: 'sad', pose: _t < 6.22 ? 'stand' : 'bike',
              braco: 'point', suor: true);
          if (_t > 5.45 && _t < 6.3) {
            _focoCinza(canvas, 348, 916, 120, 84, 'DESTRAVOU SEM CONFERIR');
          }
        } else {
          final x = _anda(348, 836, 7.39, 15.0);
          _bike(canvas, x, 1016, 1.04, rot: _fase(7.39, 15.0, dist: 488));
          _joao(canvas, x, y: 1016, s: 1.04, pose: 'bike',
              fase: _fase(7.39, 15.0, dist: 488), expr: 'happy');
          if (_t > 9.64 && _t < 13.4) {
            _pensamento(canvas, 560, 430, 'Essa é a minha bicicleta.');
          }
        }
        _placaSeq(canvas, [
          (0.15, 'CANSADO E SUADO', _azulMedio, Colors.white, 1150, 520, 25),
          (1.4, 'FOI DIRETO À BICICLETA QUE PARECIA A DELE', _azulPlaca, Colors.white, 1150, 740, 20),
          (5.45, 'DESTRAVOU', _azulMedio, Colors.white, 1150, 440, 26),
          (6.3, 'MONTOU E SAIU', _azulPlaca, Colors.white, 1150, 500, 26),
          (7.5, 'SEM CONFERIR NENHUM DETALHE', _vermelho, Colors.white, 1150, 640, 23),
          (12.95, 'AQUELA ERA A BICICLETA DELE, NA CABEÇA DELE', _amarelo, _escuro, 1150, 740, 20),
        ]);
        _titulo(canvas, 'A TROCA');
        break;
      case 11:
        _bgRua(canvas, volta: true);
        // inset: a verdadeira dele ficou no Leblon
        _rr(canvas, 566, 300, 316, 226, 20, Colors.white.withValues(alpha: 0.94),
            borda: _ink, bw: 4);
        _txt(canvas, 'NO LEBLON FICOU A DELE', 724, 338, 300, 23, _vermelho);
        _bike(canvas, 724, 492, 0.92, kick: true, rotulo: true);
        final x = _anda(140, 836, 0, 9.5);
        _bike(canvas, x, 1016, 1.04, rot: _fase(0, 9.5, dist: 696));
        _joao(canvas, x, y: 1016, s: 1.04, pose: 'bike',
            fase: _fase(0, 9.5, dist: 696), expr: 'happy');
        _placaSeq(canvas, [
          (0.15, 'SEM PERCEBER A TROCA', _azulPlaca, Colors.white, 1150, 600, 24),
          (1.6, 'PEDALOU DE VOLTA PARA IPANEMA, TRANQUILO', _azulMedio, Colors.white, 1150, 740, 20),
          (4.85, 'A VERDADEIRA DELE FICOU ESTACIONADA NO LEBLON', _vermelho, Colors.white, 1150, 760, 19),
        ]);
        _titulo(canvas, 'VOLTA PARA CASA');
        break;
      case 12:
        _bgPraia(canvas);
        _calcadao(canvas);
        _rack(canvas, 120, 980);
        _bike(canvas, 250, 986, 0.97, kick: true);
        // vaga vazia onde estava a dela
        _rr(canvas, 322, 856, 190, 130, 16, Colors.white.withValues(alpha: 0.25),
            borda: _vermelho, bw: 4);
        _txt(canvas, 'VAZIO', 417, 900, 170, 30, _vermelho);
        if (_t < 2.61) {
          _fernanda(canvas, _anda(860, 560, 0.2, 2.61), pose: 'walk',
              fase: _fase(0.2, 2.61, dist: 300));
        } else if (_t < 6.33) {
          _fernanda(canvas, 560, expr: 'surprise', braco: 'point');
        } else if (_t < 9.5) {
          _fernanda(canvas, _anda(560, 400, 6.33, 9.5), expr: 'worried',
              pose: 'walk', fase: _fase(6.33, 9.5, dist: 160), braco: 'face');
        } else {
          _fernanda(canvas, 400, expr: 'worried', braco: 'face');
          _txt(canvas, '?', 492, 720, 70, 66, _vermelho);
        }
        if (_t >= 12.65) {
          _balao(canvas, 560, 500,
              'Cadê a minha bicicleta? Essa que ficou aqui não é a minha.', 12.65);
        }
        _placaSeq(canvas, [
          (0.15, 'FERNANDA VOLTOU AO BICICLETÁRIO', _azulPlaca, Colors.white, 1150, 680, 22),
          (2.7, 'A BICICLETA DELA NÃO ESTAVA MAIS LÁ', _vermelho, Colors.white, 1150, 700, 22),
          (5.1, 'ELA OLHOU EM VOLTA', _azulMedio, Colors.white, 1150, 560, 24),
          (6.45, 'VIU OUTRA PARECIDA CONTINUANDO NO LUGAR', _azulPlaca, Colors.white, 1150, 740, 20),
          (9.6, 'ALGUÉM TINHA LEVADO A DELA', _vermelho, Colors.white, 1150, 640, 23),
        ]);
        _titulo(canvas, 'FERNANDA PERCEBE');
        break;
      case 13:
        _bgMonitor(canvas);
        if (_t < 3.22) {
          _fernanda(canvas, _anda(760, 640, 0.2, 3.22), s: 1.06, expr: 'angry',
              pose: 'walk', fase: _fase(0.2, 3.22, dist: 120));
        } else {
          _fernanda(canvas, 640, s: 1.06, expr: 'angry', braco: 'point');
        }
        _andre(canvas, 838, s: 1.02, braco: 'hold');
        if (_t >= 12.81) {
          _balao(canvas, 520, 880, 'É ele nas imagens. Ele levou a minha bicicleta.', 12.81);
        }
        _placaSeq(canvas, [
          (0.15, 'O CIRCUITO DE CÂMERAS GRAVOU TUDO', _azulPlaca, Colors.white, 1150, 700, 22),
          (3.35, 'JOÃO SAINDO COM A BICICLETA DE FERNANDA', _azulMedio, Colors.white, 1150, 740, 20),
          (7.25, 'FOI ASSIM QUE ELE FOI IDENTIFICADO', _vermelho, Colors.white, 1150, 700, 22),
          (9.65, 'SEM MARGEM PARA DÚVIDA SOBRE QUEM LEVOU', _amarelo, _escuro, 1150, 740, 20),
        ]);
        _titulo(canvas, 'A CÂMERA VIU');
        break;
      case 14:
        if (_t < 3.2) {
          _bgDelegaciaExt(canvas, luz: _seg(1.2, 2.0) * (1 - _seg(2.7, 3.2)));
          _fernanda(canvas, _anda(150, 455, 0.1, 3.0), dir: 1, expr: 'worried',
              pose: _t < 1.94 ? 'walk' : 'stand',
              fase: _fase(0.1, 1.94, dist: 270));
          _placa(canvas, 'FERNANDA ENTROU NA DELEGACIA', _azulPlaca, Colors.white,
              w: 620, tamanho: 23, pop: _spring(0.15, 0.85));
        } else {
          _bgDelegaciaInt(canvas);
          _marina(canvas, 548);
          _fernanda(canvas, 238, s: 1.06, dir: 1, expr: 'worried', braco: 'point');
          _andre(canvas, 792, braco: 'hold');
          if (_t >= 9.65) {
            _balao(canvas, 420, 500,
                'Levaram a minha bicicleta depois do treino, e a câmera gravou.', 9.65);
          }
          _placaSeq(canvas, [
            (3.3, 'CONTOU O QUE TINHA ACONTECIDO NO LEBLON', _azulMedio, Colors.white, 1150, 740, 20),
            (4.7, 'MOSTROU AS IMAGENS DAS CÂMERAS', _azulPlaca, Colors.white, 1150, 680, 22),
            (7.6, 'REGISTROU O CASO COMO POSSÍVEL FURTO', _vermelho, Colors.white, 1150, 720, 21),
          ]);
        }
        _titulo(canvas, 'FERNANDA NA DELEGACIA');
        break;
      case 15:
        _bgCorredor(canvas);
        if (_t < 4.2) {
          _andre(canvas, _anda(170, 452, 0.79, 4.2), dir: 1, pose: 'walk',
              fase: _fase(0.79, 4.2, dist: 282), braco: 'hold');
        } else {
          _andre(canvas, 452, dir: 1, braco: _t < 13.65 ? 'point' : 'hold');
        }
        // envelope da intimação na mão do André, depois entregue
        final envX = _t < 13.65 ? 520.0 : _anda(520, 640, 13.65, 15.5);
        _rr(canvas, envX, 800, 128, 84, 10, Colors.white, borda: _ink, bw: 4);
        final aba = Path()
          ..moveTo(envX, 800)
          ..lineTo(envX + 64, 848)
          ..lineTo(envX + 128, 800);
        canvas.drawPath(aba, _stroke(_ink, 3.5));
        _txt(canvas, 'INTIMAÇÃO', envX + 64, 868, 120, 19, _vermelho, linhas: 1);
        if (_t >= 5.6) {
          _joao(canvas, _anda(700, 700, 5.6, 6), s: 1.06, dir: -1,
              expr: _t < 13.65 ? 'normal' : 'surprise',
              braco: _t < 20.1 ? 'down' : 'face');
        }
        if (_t >= 13.65 && _t < 20.1) {
          _balao(canvas, 430, 500,
              'O senhor João precisa comparecer à delegacia para prestar declarações.', 13.65);
        }
        if (_t >= 20.1) {
          _balao(canvas, 620, 500,
              'Eu? Intimado por causa da bicicleta? Mas ela era minha.', 20.1);
        }
        _placaSeq(canvas, [
          (0.85, 'A INTIMAÇÃO CHEGOU À CASA DO JOÃO', _vermelho, Colors.white, 240, 680, 22),
          (4.3, 'BATEU NA PORTA DO APARTAMENTO', _azulMedio, Colors.white, 240, 640, 22),
          (7.7, 'PRESTAR DECLARAÇÕES SOBRE POSSÍVEL FURTO', _azulPlaca, Colors.white, 1150, 740, 20),
          (9.5, 'JUSTAMENTE A BICICLETA QUE ELE ACHAVA DELE', _amarelo, _escuro, 1150, 740, 20),
        ]);
        _titulo(canvas, 'A INTIMAÇÃO');
        break;
      case 16:
        if (_t < 4.35) {
          _bgDelegaciaExt(canvas, luz: _seg(2.2, 3.0) * (1 - _seg(3.8, 4.35)));
          _joao(canvas, _anda(130, 455, 0.1, 4.1), s: 1.06, expr: 'worried',
              pose: _t < 2.8 ? 'walk' : 'stand',
              fase: _fase(0.1, 2.8, dist: 290), braco: 'face');
          _placa(canvas, 'JOÃO ENTROU NA DELEGACIA PREOCUPADO', _azulPlaca,
              Colors.white, w: 700, tamanho: 23, pop: _spring(0.15, 0.85));
        } else {
          _bgDelegaciaInt(canvas);
          _marina(canvas, 548);
          _joao(canvas, 238, s: 1.08, expr: 'worried', braco: 'shrug');
          _andre(canvas, 792, braco: 'cross');
          if (_t < 8.09) {
            _pensamento(canvas, 300, 470, 'Como isso virou caso de polícia?');
          }
          _placaSeq(canvas, [
            (4.45, 'UMA ROTINA DE TREINO DE DOIS ANOS, SEMPRE IGUAL', _azulMedio, Colors.white, 1150, 760, 19),
            (8.2, 'TINHA VIRADO CASO DE POLÍCIA', _vermelho, Colors.white, 1150, 640, 24),
          ]);
        }
        _titulo(canvas, 'JOÃO NA DELEGACIA');
        break;
      case 17:
        _bgDelegaciaInt(canvas);
        _marina(canvas, 548);
        _joao(canvas, 238, s: 1.08, expr: 'worried',
            braco: _t < 14.73 ? 'point' : 'shrug');
        _fernanda(canvas, 688, s: 1.06, expr: 'sad', braco: 'face');
        _andre(canvas, 800, s: 1.0, braco: 'cross');
        // quadro da explicação passo a passo
        _rr(canvas, 96, 400, 330, 250, 18, Colors.white.withValues(alpha: 0.94),
            borda: _ink, bw: 4);
        _txt(canvas, 'PASSO A PASSO', 261, 438, 300, 25, _escuro);
        _bike(canvas, 196, 596, 0.66, kick: true);
        _bike(canvas, 322, 596, 0.66, kick: true);
        _txt(canvas, '=', 259, 540, 50, 44, _vermelho);
        if (_t > 6.5 && _t < 10.95) {
          _anel(canvas, 196, 520, 76, 58);
          _anel(canvas, 322, 520, 76, 58);
        }
        if (_t >= 14.73 && _t < 20.1) {
          _balao(canvas, 400, 330,
              'Eu juro. Para mim, aquela era a minha bicicleta, igualzinha.', 14.73);
        }
        if (_t >= 20.1) {
          _balao(canvas, 560, 330,
              'Eu entendo a confusão, mas a que você levou era a minha.', 20.1);
        }
        _placaSeq(canvas, [
          (0.7, 'JOÃO CONTOU TUDO PASSO A PASSO', _azulPlaca, Colors.white, 1150, 660, 22),
          (10.95, 'FERNANDA OUVIU', _azulMedio, Colors.white, 1150, 500, 24),
          (12.1, 'MAS A BICICLETA LEVADA ERA A DELA', _vermelho, Colors.white, 1150, 680, 22),
        ]);
        _titulo(canvas, 'A EXPLICAÇÃO');
        break;
      case 18:
        _bgPatio(canvas);
        if (_t < 2.31) {
          final jx = _anda(120, 224, 0.1, 2.31);
          _bike(canvas, jx + 76, 1014, 1.05, rot: _fase(0.1, 2.31, dist: 104));
          _joao(canvas, jx, s: 1.04, pose: 'walk',
              fase: _fase(0.1, 2.31, dist: 104), braco: 'hold');
          final fx = _anda(800, 696, 0.1, 2.31);
          _bike(canvas, fx - 86, 1014, 1.05, rot: -_fase(0.1, 2.31, dist: 104), dir: -1);
          _fernanda(canvas, fx, s: 1.04, pose: 'walk',
              fase: _fase(0.1, 2.31, dist: 104), braco: 'hold');
        } else {
          _bike(canvas, 300, 1004, 1.2, kick: true, rotulo: _t > 5.57);
          _bike(canvas, 610, 1004, 1.2, kick: true, rotulo: _t > 5.57);
          _joao(canvas, 118, s: 1.04, expr: 'surprise', braco: 'point');
          _fernanda(canvas, 800, s: 1.04, expr: 'surprise', braco: 'point');
          _anel(canvas, 300, 920, 158, 98);
          _anel(canvas, 610, 920, 158, 98);
          if (_t > 6.51 && _t < 8.32) {
            _anel(canvas, 272, 862, 48, 30, const Color(0xFF8A5A30));
            _anel(canvas, 582, 862, 48, 30, const Color(0xFF8A5A30));
          }
          if (_t > 8.32 && _t < 11.64) {
            // lupa varrendo as duas, zoom no detalhe com resto cinza
            final lx = 455 + math.sin(_t * 1.6) * 180;
            _focoCinza(canvas, lx, 900, 120, 86,
                'A DIFERENÇA NÃO ESTAVA NO DESENHO');
            _circ(canvas, lx, 900, 62, const Color(0x4DB4E1FA),
                borda: const Color(0xFF22303A), bw: 8);
            _line(canvas, Offset(lx + 44, 944), Offset(lx + 92, 992),
                const Color(0xFF22303A), 15);
          }
        }
        _placaSeq(canvas, [
          (0.15, 'COLOCADAS LADO A LADO NO PÁTIO', _azulPlaca, Colors.white, 742, 640, 23),
          (2.4, 'AS DUAS ERAM PRATICAMENTE IGUAIS', _azulPlaca, Colors.white, 742, 660, 23),
          (5.65, 'MESMA MARCA', _azulMedio, Colors.white, 1150, 480, 25),
          (6.6, 'MESMA COR E MESMO BANCO', _amarelo, _escuro, 1150, 620, 24),
          (8.45, 'A DIFERENÇA NÃO ESTAVA NO DESENHO', _azulMedio, Colors.white, 1150, 680, 22),
          (11.75, 'ESTAVA SÓ EM QUEM ERA O DONO DE CADA UMA', _vermelho, Colors.white, 1150, 740, 20),
        ]);
        _titulo(canvas, 'COMPARAÇÃO');
        break;
      case 19:
        _bgPraia(canvas);
        _calcadao(canvas);
        // cartões da recapitulação acendendo em sequência
        const cartoes = ['2 ANOS', 'IGUAIS', 'TROCA', 'CÂMERA', 'INTIMAÇÃO'];
        const tempos = [2.5, 4.15, 7.2, 9.05, 10.55];
        var ativo = -1;
        for (var i = 0; i < tempos.length; i++) {
          if (_t >= tempos[i]) ativo = i;
        }
        for (var i = 0; i < 5; i++) {
          final cx = 112.0 + i * 172;
          final on = i == ativo;
          final feito = i < ativo;
          _rr(canvas, cx - 78, 330, 156, 190, 18,
              on ? _amarelo : Colors.white.withValues(alpha: feito ? 0.95 : 0.72),
              borda: on ? _vermelho : _ink, bw: on ? 6 : 3.5);
          if (i == 0) {
            _bola(canvas, cx - 34, 420, 24);
            _bike(canvas, cx + 30, 478, 0.42);
          } else if (i == 1) {
            _bike(canvas, cx - 30, 478, 0.44, kick: true);
            _bike(canvas, cx + 34, 478, 0.44, kick: true);
          } else if (i == 2) {
            _bike(canvas, cx, 478, 0.52, kick: true);
            _txt(canvas, '?', cx + 48, 408, 50, 48, _vermelho);
          } else if (i == 3) {
            _rr(canvas, cx - 52, 392, 104, 72, 10, _ink);
            _circ(canvas, cx, 428, 22, const Color(0xFF9ED8F5), borda: Colors.white, bw: 3.5);
            if (math.sin(_t * 4) > 0) _circ(canvas, cx - 38, 406, 8, _vermelho);
          } else {
            _rr(canvas, cx - 54, 396, 108, 72, 9, Colors.white, borda: _ink, bw: 3.5);
            _txt(canvas, 'INTIMAÇÃO', cx, 452, 104, 17, _vermelho, linhas: 1);
          }
          _txt(canvas, cartoes[i], cx, 548, 150, 23, _escuro, linhas: 1);
          if (on) _anel(canvas, cx, 425, 88, 104);
        }
        if (_t < 2.42) {
          _joao(canvas, _anda(250, 340, 0.2, 2.42), s: 1.05, pose: 'walk',
              fase: _fase(0.2, 2.42, dist: 90));
          _fernanda(canvas, _anda(680, 590, 0.2, 2.42), s: 1.03, pose: 'walk',
              fase: _fase(0.2, 2.42, dist: 90));
        } else {
          final alvo = ativo < 0 ? 455.0 : 112.0 + ativo * 172;
          _joao(canvas, 340, s: 1.05, dir: alvo >= 340 ? 1 : -1, braco: 'point');
          _fernanda(canvas, 590, s: 1.03, dir: alvo >= 590 ? 1 : -1, braco: 'point');
        }
        _placaSeq(canvas, [
          (0.15, 'RECAPITULANDO COM CALMA', _azulPlaca, Colors.white, 1150, 600, 24),
          (2.5, 'DOIS ANOS DE ROTINA', _azulMedio, Colors.white, 1150, 580, 24),
          (4.15, 'DUAS BICICLETAS IDÊNTICAS LADO A LADO', _azulPlaca, Colors.white, 1150, 720, 21),
          (7.2, 'UMA TROCA SEM PERCEBER', _vermelho, Colors.white, 1150, 620, 24),
          (9.05, 'A CÂMERA GRAVANDO', const Color(0xFF39424E), Colors.white, 1150, 560, 24),
          (10.55, 'A INTIMAÇÃO CHEGANDO E JOÃO EXPLICANDO', _amarelo, _escuro, 1150, 740, 20),
        ]);
        _titulo(canvas, 'RECAPITULANDO');
        break;
      default: // 20, você é o advogado
        _bgDelegaciaInt(canvas);
        _marina(canvas, 716, braco: 'point');
        _joao(canvas, 455, y: 1018, s: 1.22, expr: 'worried', braco: 'shrug');
        _fernanda(canvas, 196, s: 1.06, dir: 1, expr: 'sad', braco: 'face');
        _bike(canvas, 196, 1010, 0.72, kick: true);
        _placa(canvas, 'VOCÊ É O ADVOGADO', _azulPlaca, Colors.white,
            y: 300, w: 560, tamanho: 38, pop: _spring(0.15, 0.85));
        if (_t > 4.35 && _t < 6.25) {
          _pensamento(canvas, 455, 560, 'Ele pensava que era a dele.');
        }
        _placaSeq(canvas, [
          (0.9, 'ELE LEVOU A BICICLETA DE OUTRA PESSOA', _vermelho, Colors.white, 1150, 720, 22),
          (3.4, 'MAS PENSAVA QUE ERA A DELE', _azulMedio, Colors.white, 1150, 640, 24),
          (6.4, 'O QUE ACONTECEU, JURIDICAMENTE?', _amarelo, _escuro, 1150, 700, 24),
          (8.6, 'PENSE BEM ANTES DE RESPONDER', _azulPlaca, Colors.white, 1150, 680, 23),
        ]);
        _titulo(canvas, 'VOCÊ É O ADVOGADO');
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _PalcoJoaoPainter oldDelegate) =>
      oldDelegate.cena != cena || oldDelegate.tempo != tempo;
}

/// Fita amarela de atenção do Motor 1829, em cima e embaixo do palco.
class _FitaAtencaoAnimacao extends StatelessWidget {
  const _FitaAtencaoAnimacao();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 22,
      width: double.infinity,
      child: ClipRect(
        child: CustomPaint(
          painter: const _FitaAtencaoPainter(),
          child: const Center(
            child: Text(
              'ATENÇÃO  ·  ATENÇÃO  ·  ATENÇÃO  ·  ATENÇÃO',
              maxLines: 1,
              overflow: TextOverflow.clip,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w800,
                letterSpacing: 2,
                color: Color(0xFF1C1603),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _FitaAtencaoPainter extends CustomPainter {
  const _FitaAtencaoPainter();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = const Color(0xFFFACC15),
    );
    final faixa = Paint()..color = const Color(0xFF1C1603);
    for (var x = -size.height; x < size.width; x += 28) {
      final caminho = Path()
        ..moveTo(x, size.height)
        ..lineTo(x + 12, 0)
        ..lineTo(x + 22, 0)
        ..lineTo(x + 10, size.height)
        ..close();
      canvas.drawPath(caminho, faixa);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Palco das Definições: livro aberto, balança da justiça flutuando e
/// brilhos subindo atrás do termo, no mesmo espírito do Motor 1829.
class _PalcoDefinicaoPainter extends CustomPainter {
  const _PalcoDefinicaoPainter({required this.tempo});

  final double tempo;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF312E81), Color(0xFF7C2D12), Color(0xFF181819)],
        ).createShader(Offset.zero & size),
    );
    for (var i = 0; i < 18; i++) {
      final x = ((i * 0.173) % 1) * w;
      final y = h * (1 - ((tempo + i * 0.11) % 1));
      canvas.drawCircle(
        Offset(x, y),
        2 + (i % 3),
        Paint()..color = const Color(0xFFFDE68A).withValues(alpha: 0.5),
      );
    }
    final centro = Offset(w * 0.50, h * 0.52);
    final flutua = math.sin(tempo * math.pi * 2) * h * 0.008;
    final livro = Rect.fromCenter(
      center: Offset(centro.dx, centro.dy + flutua),
      width: w * 0.62,
      height: h * 0.20,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(livro, const Radius.circular(14)),
      Paint()..color = Colors.white,
    );
    canvas.drawLine(
      Offset(centro.dx, livro.top + 8),
      Offset(centro.dx, livro.bottom - 8),
      Paint()
        ..color = const Color(0xFFCBD5E1)
        ..strokeWidth = 3,
    );
    final linha = Paint()
      ..color = const Color(0xFF94A3B8)
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < 4; i++) {
      final y = livro.top + h * 0.045 + i * h * 0.035;
      canvas.drawLine(
        Offset(livro.left + w * 0.06, y),
        Offset(centro.dx - w * 0.05, y),
        linha,
      );
      canvas.drawLine(
        Offset(centro.dx + w * 0.05, y),
        Offset(livro.right - w * 0.06, y),
        linha,
      );
    }
    final dourado = Paint()
      ..color = const Color(0xFFF59E0B)
      ..strokeWidth = w * 0.014
      ..strokeCap = StrokeCap.round;
    final topo = Offset(centro.dx, centro.dy - h * 0.20 + flutua);
    canvas.drawLine(topo, Offset(centro.dx, livro.top - h * 0.02), dourado);
    final inclinacao = math.sin(tempo * math.pi * 2) * 0.06;
    final esquerda = Offset(
      topo.dx - w * 0.20,
      topo.dy + math.sin(inclinacao) * w * 0.20,
    );
    final direita = Offset(
      topo.dx + w * 0.20,
      topo.dy - math.sin(inclinacao) * w * 0.20,
    );
    canvas.drawLine(esquerda, direita, dourado);
    for (final ponta in [esquerda, direita]) {
      canvas.drawLine(ponta, Offset(ponta.dx, ponta.dy + h * 0.045), dourado);
      canvas.drawArc(
        Rect.fromCenter(
          center: Offset(ponta.dx, ponta.dy + h * 0.045),
          width: w * 0.18,
          height: h * 0.045,
        ),
        0,
        math.pi,
        false,
        Paint()
          ..color = const Color(0xFFF59E0B)
          ..style = PaintingStyle.stroke
          ..strokeWidth = w * 0.016,
      );
    }
    canvas.drawCircle(topo, w * 0.02, Paint()..color = const Color(0xFFFDE68A));
  }

  @override
  bool shouldRepaint(covariant _PalcoDefinicaoPainter oldDelegate) =>
      oldDelegate.tempo != tempo;
}
