// flutter_motion_studio 0.5.0 em escala, fatia conta, ordem de
// Wesley em 2026-12-26. Este arquivo e o unico importador do
// pacote nesta fatia: authentication, profile, settings,
// microinteractions, security, publishing, commerce e finance.
// So telas deferred importam este arquivo, direto ou por uma
// tela deferred, para o pacote nao pesar a abertura. Login e
// onboarding ficam fora porque o main importa os dois direto.
//
// Cada wrapper tem nome e parametros em portugues e passa ao
// componente exatamente os tipos conferidos no fonte do pacote
// em lib/src. Nenhuma rota do pacote entra aqui: as rotas tem
// fade e a transicao do Estudos e pagina solida deslizando sem
// fade. Reduzir movimento do aparelho e respeitado pelo
// proprio componente, que vai direto ao estado final.
//
// Fora de proposito, sem uso real nesta fatia: AuroraBackground
// e loop continuo de fundo, FaceScanRing e FingerprintScan
// pedem biometria que o aplicativo nao tem, SwipeDeck,
// CartFlight, CartTarget e ColorwayPicker sao de loja,
// PressReveal e de publicacao de texto, CoinJar, ScanFrame e
// TransferFlow nao tem dado real aqui, ElasticSheet e
// SpringDialog sao rotas do pacote com fade. LikeButton e
// BookmarkButton ja tem wrapper no piloto
// motion_studio_estudos.dart, sem duplicar.
import 'package:flutter_motion_studio/flutter_motion_studio.dart';
import 'package:material_ui/material_ui.dart';

// ----------------------------------------------------------------
// Tipos em portugues
// ----------------------------------------------------------------

/// Modo da tela de acesso, AuthMode do pacote.
enum ModoAcessoMotion { entrar, criarConta }

/// Estado do codigo de verificacao, OtpStatus do pacote.
enum EstadoCodigoMotion { esperando, aceito, recusado }

/// Estado da validacao de um campo, ValidationStatus do pacote.
enum EstadoValidacaoMotion { neutro, erro, sucesso }

/// Fase da conferencia animada, VerificationPhase do pacote.
enum FaseVerificacaoMotion { parado, conferindo, sucesso, falha }

/// Presenca da pessoa, Presence do pacote.
enum PresencaMotion { online, ausente, ocupado, offline }

/// Desenho do icone de linhas, LineGlyph do pacote.
enum GlifoLinhaMotion {
  menu,
  fechar,
  voltar,
  conferir,
  mais,
  menos,
  expandir,
  filtrar,
}

/// Fase do botao de estado, ButtonPhase do pacote.
enum FaseBotaoMotion { pronto, carregando, sucesso, falha }

/// Tom do aviso empilhado, ToastTone do pacote.
enum TomAvisoMotion { informacao, sucesso, erro }

AuthMode _modoAcesso(ModoAcessoMotion modo) => switch (modo) {
  ModoAcessoMotion.entrar => AuthMode.signIn,
  ModoAcessoMotion.criarConta => AuthMode.signUp,
};

ModoAcessoMotion _modoAcessoDe(AuthMode modo) => switch (modo) {
  AuthMode.signIn => ModoAcessoMotion.entrar,
  AuthMode.signUp => ModoAcessoMotion.criarConta,
};

OtpStatus _estadoCodigo(EstadoCodigoMotion estado) => switch (estado) {
  EstadoCodigoMotion.esperando => OtpStatus.idle,
  EstadoCodigoMotion.aceito => OtpStatus.success,
  EstadoCodigoMotion.recusado => OtpStatus.error,
};

ValidationStatus _estadoValidacao(EstadoValidacaoMotion estado) =>
    switch (estado) {
      EstadoValidacaoMotion.neutro => ValidationStatus.idle,
      EstadoValidacaoMotion.erro => ValidationStatus.error,
      EstadoValidacaoMotion.sucesso => ValidationStatus.success,
    };

VerificationPhase _faseVerificacao(FaseVerificacaoMotion fase) =>
    switch (fase) {
      FaseVerificacaoMotion.parado => VerificationPhase.idle,
      FaseVerificacaoMotion.conferindo => VerificationPhase.loading,
      FaseVerificacaoMotion.sucesso => VerificationPhase.success,
      FaseVerificacaoMotion.falha => VerificationPhase.failure,
    };

Presence _presenca(PresencaMotion presenca) => switch (presenca) {
  PresencaMotion.online => Presence.online,
  PresencaMotion.ausente => Presence.away,
  PresencaMotion.ocupado => Presence.busy,
  PresencaMotion.offline => Presence.offline,
};

LineGlyph _glifo(GlifoLinhaMotion glifo) => switch (glifo) {
  GlifoLinhaMotion.menu => LineGlyph.menu,
  GlifoLinhaMotion.fechar => LineGlyph.close,
  GlifoLinhaMotion.voltar => LineGlyph.back,
  GlifoLinhaMotion.conferir => LineGlyph.check,
  GlifoLinhaMotion.mais => LineGlyph.plus,
  GlifoLinhaMotion.menos => LineGlyph.minus,
  GlifoLinhaMotion.expandir => LineGlyph.expand,
  GlifoLinhaMotion.filtrar => LineGlyph.filter,
};

ButtonPhase _faseBotao(FaseBotaoMotion fase) => switch (fase) {
  FaseBotaoMotion.pronto => ButtonPhase.idle,
  FaseBotaoMotion.carregando => ButtonPhase.loading,
  FaseBotaoMotion.sucesso => ButtonPhase.success,
  FaseBotaoMotion.falha => ButtonPhase.failure,
};

ToastTone _tomAviso(TomAvisoMotion tom) => switch (tom) {
  TomAvisoMotion.informacao => ToastTone.info,
  TomAvisoMotion.sucesso => ToastTone.success,
  TomAvisoMotion.erro => ToastTone.error,
};

// ----------------------------------------------------------------
// authentication
// ----------------------------------------------------------------

/// Alternancia entrar e criar conta, AuthModeMorph do pacote.
/// Os campos compartilhados ficam, os de cadastro entram e saem.
class AlternanciaAcessoMotionEstudos extends StatelessWidget {
  const AlternanciaAcessoMotionEstudos({
    super.key,
    required this.modo,
    required this.aoMudarModo,
    required this.camposCompartilhados,
    this.camposCadastroAntes = const [],
    this.camposCadastroDepois = const [],
    this.rotuloEntrar = 'Entrar',
    this.rotuloCriarConta = 'Criar conta',
    this.aoEnviar,
    this.corDestaque,
    this.espacamento = 12,
  });

  final ModoAcessoMotion modo;
  final ValueChanged<ModoAcessoMotion> aoMudarModo;
  final List<Widget> camposCompartilhados;
  final List<Widget> camposCadastroAntes;
  final List<Widget> camposCadastroDepois;
  final String rotuloEntrar;
  final String rotuloCriarConta;
  final VoidCallback? aoEnviar;
  final Color? corDestaque;
  final double espacamento;

  @override
  Widget build(BuildContext context) => AuthModeMorph(
    mode: _modoAcesso(modo),
    onModeChanged: (novo) => aoMudarModo(_modoAcessoDe(novo)),
    sharedFields: camposCompartilhados,
    signUpLeading: camposCadastroAntes,
    signUpTrailing: camposCadastroDepois,
    signInLabel: rotuloEntrar,
    signUpLabel: rotuloCriarConta,
    onSubmit: aoEnviar,
    accentColor: corDestaque,
    spacing: espacamento,
  );
}

/// Formulario que vira envelope e voa, EnvelopeSend do pacote.
class EnvioEnvelopeMotionEstudos extends StatelessWidget {
  const EnvioEnvelopeMotionEstudos({
    super.key,
    required this.enviado,
    required this.formulario,
    required this.confirmacao,
    this.corEnvelope,
    this.corAba,
    this.aoEntregar,
  });

  final bool enviado;
  final Widget formulario;
  final Widget confirmacao;
  final Color? corEnvelope;
  final Color? corAba;
  final VoidCallback? aoEntregar;

  @override
  Widget build(BuildContext context) => EnvelopeSend(
    sent: enviado,
    form: formulario,
    confirmation: confirmacao,
    envelopeColor: corEnvelope,
    flapColor: corAba,
    onDelivered: aoEntregar,
  );
}

/// Camada da ilustracao de boas-vindas, OnboardingLayer do pacote.
class CamadaBoasVindasMotion {
  const CamadaBoasVindasMotion({
    required this.filho,
    this.profundidade = 0,
    this.giro = 0,
    this.alinhamento = Alignment.center,
  });

  final Widget filho;
  final double profundidade;
  final double giro;
  final Alignment alinhamento;
}

/// Pagina de boas-vindas, OnboardingStep do pacote.
class EtapaBoasVindasMotion {
  const EtapaBoasVindasMotion({
    required this.titulo,
    required this.texto,
    required this.cor,
    required this.camadas,
  });

  final String titulo;
  final String texto;
  final Color cor;
  final List<CamadaBoasVindasMotion> camadas;
}

/// Carrossel de boas-vindas, OnboardingPager do pacote.
class BoasVindasMotionEstudos extends StatelessWidget {
  const BoasVindasMotionEstudos({
    super.key,
    required this.etapas,
    this.aoTerminar,
    this.corTexto = const Color(0xFF14171F),
    this.rotuloProximo = 'Próximo',
    this.rotuloComecar = 'Começar',
    this.espacamento = const EdgeInsets.all(24),
  });

  final List<EtapaBoasVindasMotion> etapas;
  final VoidCallback? aoTerminar;
  final Color corTexto;
  final String rotuloProximo;
  final String rotuloComecar;
  final EdgeInsets espacamento;

  @override
  Widget build(BuildContext context) => OnboardingPager(
    steps: [
      for (final etapa in etapas)
        OnboardingStep(
          title: etapa.titulo,
          body: etapa.texto,
          color: etapa.cor,
          layers: [
            for (final camada in etapa.camadas)
              OnboardingLayer(
                child: camada.filho,
                depth: camada.profundidade,
                spin: camada.giro,
                alignment: camada.alinhamento,
              ),
          ],
        ),
    ],
    onFinished: aoTerminar,
    foregroundColor: corTexto,
    nextLabel: rotuloProximo,
    finishLabel: rotuloComecar,
    padding: espacamento,
  );
}

/// Codigo de verificacao em caixinhas, OtpInput do pacote.
class CampoCodigoMotionEstudos extends StatelessWidget {
  const CampoCodigoMotionEstudos({
    super.key,
    this.tamanho = 6,
    this.estado = EstadoCodigoMotion.esperando,
    this.controlador,
    this.foco,
    this.focoAutomatico = false,
    this.aoMudar,
    this.aoCompletar,
    this.corDestaque,
    this.rotulo = 'Código de verificação',
  });

  final int tamanho;
  final EstadoCodigoMotion estado;
  final TextEditingController? controlador;
  final FocusNode? foco;
  final bool focoAutomatico;
  final ValueChanged<String>? aoMudar;
  final ValueChanged<String>? aoCompletar;
  final Color? corDestaque;
  final String rotulo;

  @override
  Widget build(BuildContext context) => OtpInput(
    length: tamanho,
    status: _estadoCodigo(estado),
    controller: controlador,
    focusNode: foco,
    autofocus: focoAutomatico,
    onChanged: aoMudar,
    onCompleted: aoCompletar,
    accentColor: corDestaque,
    semanticLabel: rotulo,
  );
}

/// Controlador do campo de senha, PasswordRevealController.
class ControladorSenhaMotionEstudos extends PasswordRevealController {
  ControladorSenhaMotionEstudos({super.text});
}

/// Campo de senha que revela decodificando, PasswordRevealField.
class CampoSenhaMotionEstudos extends StatelessWidget {
  const CampoSenhaMotionEstudos({
    super.key,
    this.controlador,
    this.foco,
    this.dica = 'Senha',
    this.aoMudar,
    this.aoEnviar,
    this.corDestaque,
    this.raio = 14,
    this.rotuloMostrar = 'Mostrar senha',
    this.rotuloEsconder = 'Esconder senha',
  });

  final ControladorSenhaMotionEstudos? controlador;
  final FocusNode? foco;
  final String dica;
  final ValueChanged<String>? aoMudar;
  final ValueChanged<String>? aoEnviar;
  final Color? corDestaque;
  final double raio;
  final String rotuloMostrar;
  final String rotuloEsconder;

  @override
  Widget build(BuildContext context) => PasswordRevealField(
    controller: controlador,
    focusNode: foco,
    hintText: dica,
    onChanged: aoMudar,
    onSubmitted: aoEnviar,
    accentColor: corDestaque,
    radius: raio,
    showLabel: rotuloMostrar,
    hideLabel: rotuloEsconder,
  );
}

/// Regra da senha com rotulo visivel, PasswordRule do pacote.
class RegraSenhaMotion {
  const RegraSenhaMotion(this.rotulo, this.teste);

  final String rotulo;
  final bool Function(String senha) teste;
}

/// Medidor de forca da senha, PasswordStrengthMeter do pacote.
/// Sem regras passadas, usa as regras em portugues daqui.
class ForcaSenhaMotionEstudos extends StatelessWidget {
  const ForcaSenhaMotionEstudos({
    super.key,
    required this.senha,
    this.regras,
    this.rotulos = const ['Muito fraca', 'Fraca', 'Quase lá', 'Forte'],
    this.mostrarRegras = true,
  });

  final String senha;
  final List<RegraSenhaMotion>? regras;
  final List<String> rotulos;
  final bool mostrarRegras;

  @override
  Widget build(BuildContext context) => PasswordStrengthMeter(
    password: senha,
    rules: [
      for (final regra
          in regras ??
              [
                RegraSenhaMotion('8 ou mais caracteres', (s) => s.length >= 8),
                RegraSenhaMotion(
                  'Letras maiúsculas e minúsculas',
                  (s) =>
                      s.contains(RegExp('[a-z]')) &&
                      s.contains(RegExp('[A-Z]')),
                ),
                RegraSenhaMotion(
                  'Um número',
                  (s) => s.contains(RegExp('[0-9]')),
                ),
                RegraSenhaMotion(
                  'Um símbolo',
                  (s) => s.contains(RegExp('[^A-Za-z0-9]')),
                ),
              ])
        PasswordRule(regra.rotulo, regra.teste),
    ],
    labels: rotulos,
    showRules: mostrarRegras,
  );
}

/// Provedor de acesso social, SocialProvider do pacote.
class ProvedorAcessoMotion {
  const ProvedorAcessoMotion({
    required this.nome,
    required this.icone,
    required this.cor,
    this.corTexto = Colors.white,
  });

  final String nome;
  final Widget icone;
  final Color cor;
  final Color corTexto;
}

/// Fileira de acesso social, SocialLoginRow do pacote.
class AcessoSocialMotionEstudos extends StatelessWidget {
  const AcessoSocialMotionEstudos({
    super.key,
    required this.provedores,
    required this.selecionado,
    required this.aoSelecionar,
    this.altura = 56,
    this.espacamento = 10,
    this.raio = 16,
  });

  final List<ProvedorAcessoMotion> provedores;
  final int? selecionado;
  final ValueChanged<int?> aoSelecionar;
  final double altura;
  final double espacamento;
  final double raio;

  @override
  Widget build(BuildContext context) => SocialLoginRow(
    providers: [
      for (final provedor in provedores)
        SocialProvider(
          name: provedor.nome,
          icon: provedor.icone,
          color: provedor.cor,
          foreground: provedor.corTexto,
        ),
    ],
    selected: selecionado,
    onSelected: aoSelecionar,
    labelBuilder: (provedor) => 'Continuar com ${provedor.name}',
    height: altura,
    gap: espacamento,
    radius: raio,
  );
}

/// Entrada escalonada dos filhos, StaggeredEntrance do pacote.
class EntradaEscalonadaMotionEstudos extends StatelessWidget {
  const EntradaEscalonadaMotionEstudos({
    super.key,
    required this.filhos,
    this.visivel = true,
    this.alinhamento = CrossAxisAlignment.stretch,
    this.aoTerminar,
  });

  final List<Widget> filhos;
  final bool visivel;
  final CrossAxisAlignment alinhamento;
  final VoidCallback? aoTerminar;

  @override
  Widget build(BuildContext context) {
    if (filhos.isEmpty) return const SizedBox.shrink();
    return StaggeredEntrance(
      visible: visivel,
      crossAxisAlignment: alinhamento,
      onCompleted: aoTerminar,
      children: filhos,
    );
  }
}

/// Campo com contorno que se desenha, TraceField do pacote.
class CampoContornoMotionEstudos extends StatelessWidget {
  const CampoContornoMotionEstudos({
    super.key,
    required this.rotulo,
    this.controlador,
    this.foco,
    this.prefixo,
    this.sufixo,
    this.esconderTexto = false,
    this.teclado,
    this.acaoTeclado,
    this.dicasPreenchimento,
    this.aoMudar,
    this.aoEnviar,
    this.corDestaque,
    this.raio = 14,
    this.altura = 56,
  });

  final String rotulo;
  final TextEditingController? controlador;
  final FocusNode? foco;
  final Widget? prefixo;
  final Widget? sufixo;
  final bool esconderTexto;
  final TextInputType? teclado;
  final TextInputAction? acaoTeclado;
  final Iterable<String>? dicasPreenchimento;
  final ValueChanged<String>? aoMudar;
  final ValueChanged<String>? aoEnviar;
  final Color? corDestaque;
  final double raio;
  final double altura;

  @override
  Widget build(BuildContext context) => TraceField(
    label: rotulo,
    controller: controlador,
    focusNode: foco,
    prefix: prefixo,
    suffix: sufixo,
    obscureText: esconderTexto,
    keyboardType: teclado,
    textInputAction: acaoTeclado,
    autofillHints: dicasPreenchimento,
    onChanged: aoMudar,
    onSubmitted: aoEnviar,
    accentColor: corDestaque,
    radius: raio,
    height: altura,
  );
}

/// Tremida e selo de validacao do campo, ValidationFeedback.
class ValidacaoCampoMotionEstudos extends StatelessWidget {
  const ValidacaoCampoMotionEstudos({
    super.key,
    required this.estado,
    required this.filho,
    this.mensagem,
    this.tentativa = 0,
    this.corErro,
    this.raio = 14,
  });

  final EstadoValidacaoMotion estado;
  final Widget filho;
  final String? mensagem;
  final int tentativa;
  final Color? corErro;
  final double raio;

  @override
  Widget build(BuildContext context) => ValidationFeedback(
    status: _estadoValidacao(estado),
    message: mensagem,
    attempt: tentativa,
    errorColor: corErro,
    radius: raio,
    child: filho,
  );
}

/// Arco de conferencia que vira certo ou xis, VerificationIndicator.
class IndicadorVerificacaoMotionEstudos extends StatelessWidget {
  const IndicadorVerificacaoMotionEstudos({
    super.key,
    required this.fase,
    this.tamanho = 96,
    this.espessura = 6,
    this.cor,
    this.corSucesso = const Color(0xFF1C9A62),
    this.corFalha,
    this.aoResolver,
  });

  final FaseVerificacaoMotion fase;
  final double tamanho;
  final double espessura;
  final Color? cor;
  final Color corSucesso;
  final Color? corFalha;
  final VoidCallback? aoResolver;

  @override
  Widget build(BuildContext context) => VerificationIndicator(
    phase: _faseVerificacao(fase),
    size: tamanho,
    strokeWidth: espessura,
    color: cor,
    successColor: corSucesso,
    failureColor: corFalha,
    onResolved: aoResolver,
  );
}

// ----------------------------------------------------------------
// profile
// ----------------------------------------------------------------

/// Medalha de conquista, AchievementBadge do pacote. Comeca
/// trancada e destranca na abertura quando ja esta desbloqueada,
/// porque o componente nasce no estado final sem animar.
class MedalhaConquistaMotionEstudos extends StatefulWidget {
  const MedalhaConquistaMotionEstudos({
    super.key,
    required this.desbloqueada,
    required this.icone,
    this.tamanho = 64,
    this.cores = const [Color(0xFFFFD36E), Color(0xFFF08A24)],
    this.rotulo = 'Conquista',
    this.aoRevelar,
  });

  final bool desbloqueada;
  final IconData icone;
  final double tamanho;
  final List<Color> cores;
  final String rotulo;
  final VoidCallback? aoRevelar;

  @override
  State<MedalhaConquistaMotionEstudos> createState() =>
      _MedalhaConquistaMotionEstudosState();
}

class _MedalhaConquistaMotionEstudosState
    extends State<MedalhaConquistaMotionEstudos> {
  bool _mostrar = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) setState(() => _mostrar = widget.desbloqueada);
    });
  }

  @override
  void didUpdateWidget(MedalhaConquistaMotionEstudos oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.desbloqueada != widget.desbloqueada) {
      _mostrar = widget.desbloqueada;
    }
  }

  @override
  Widget build(BuildContext context) => AchievementBadge(
    unlocked: _mostrar,
    icon: widget.icone,
    size: widget.tamanho,
    colors: widget.cores,
    semanticLabel: widget.rotulo,
    onRevealed: widget.aoRevelar,
  );
}

/// Foto com anel que se desenha, AvatarReveal do pacote.
class FotoAnelMotionEstudos extends StatelessWidget {
  const FotoAnelMotionEstudos({
    super.key,
    required this.filho,
    this.tamanho = 120,
    this.espessuraAnel = 4,
    this.respiroAnel = 5,
    this.coresAnel = const [
      Color(0xFFFF7A59),
      Color(0xFFFFC46B),
      Color(0xFFE0529C),
      Color(0xFFFF7A59),
    ],
    this.selo,
    this.aoTerminar,
  });

  final Widget filho;
  final double tamanho;
  final double espessuraAnel;
  final double respiroAnel;
  final List<Color> coresAnel;
  final Widget? selo;
  final VoidCallback? aoTerminar;

  @override
  Widget build(BuildContext context) => AvatarReveal(
    size: tamanho,
    ringWidth: espessuraAnel,
    ringGap: respiroAnel,
    ringColors: coresAnel,
    badge: selo,
    onCompleted: aoTerminar,
    child: filho,
  );
}

/// Cabecalho de perfil que encolhe rolando, CollapsingProfileHeader.
/// E um sliver: entra em CustomScrollView, nao em ListView.
class CabecalhoPerfilMotionEstudos extends StatelessWidget {
  const CabecalhoPerfilMotionEstudos({
    super.key,
    required this.foto,
    required this.nome,
    required this.subtitulo,
    required this.capa,
    this.acao,
    this.alturaAberto = 260,
    this.alturaFechado = 64,
    this.tamanhoFoto = 96,
    this.tamanhoFotoFechado = 38,
    this.corFundo,
  });

  final Widget foto;
  final String nome;
  final String subtitulo;
  final Widget capa;
  final Widget? acao;
  final double alturaAberto;
  final double alturaFechado;
  final double tamanhoFoto;
  final double tamanhoFotoFechado;
  final Color? corFundo;

  @override
  Widget build(BuildContext context) => CollapsingProfileHeader(
    avatar: foto,
    name: nome,
    subtitle: subtitulo,
    cover: capa,
    trailing: acao,
    expandedHeight: alturaAberto,
    collapsedHeight: alturaFechado,
    avatarSize: tamanhoFoto,
    collapsedAvatarSize: tamanhoFotoFechado,
    backgroundColor: corFundo,
  );
}

/// Foto que amplia ao tocar, ExpandableAvatar do pacote. Abre
/// rota propria do pacote, por isso fica so no wrapper nesta
/// fatia: tocar na foto do perfil ja troca a foto.
class FotoAmpliavelMotionEstudos extends StatelessWidget {
  const FotoAmpliavelMotionEstudos({
    super.key,
    required this.filho,
    this.tamanho = 84,
    this.raioAmpliado = 28,
    this.legenda,
    this.rotulo = 'Foto do perfil',
  });

  final Widget filho;
  final double tamanho;
  final double raioAmpliado;
  final Widget? legenda;
  final String rotulo;

  @override
  Widget build(BuildContext context) => ExpandableAvatar(
    size: tamanho,
    expandedRadius: raioAmpliado,
    caption: legenda,
    semanticLabel: rotulo,
    child: filho,
  );
}

/// Botao seguir e seguindo, FollowButton do pacote.
class BotaoSeguirMotionEstudos extends StatelessWidget {
  const BotaoSeguirMotionEstudos({
    super.key,
    required this.seguindo,
    required this.aoMudar,
    this.rotuloSeguir = 'Seguir',
    this.rotuloSeguindo = 'Seguindo',
    this.cor,
    this.altura = 48,
  });

  final bool seguindo;
  final ValueChanged<bool>? aoMudar;
  final String rotuloSeguir;
  final String rotuloSeguindo;
  final Color? cor;
  final double altura;

  @override
  Widget build(BuildContext context) => FollowButton(
    following: seguindo,
    onChanged: aoMudar,
    followLabel: rotuloSeguir,
    followingLabel: rotuloSeguindo,
    color: cor,
    height: altura,
  );
}

/// Detalhe editavel do perfil, EditableDetail do pacote.
class DetalheEditavelMotion {
  const DetalheEditavelMotion({
    required this.rotulo,
    required this.controlador,
    this.icone,
    this.teclado,
  });

  final String rotulo;
  final TextEditingController controlador;
  final IconData? icone;
  final TextInputType? teclado;
}

/// Detalhes que viram formulario no lugar, InlineEditMorph.
class EdicaoPerfilMotionEstudos extends StatelessWidget {
  const EdicaoPerfilMotionEstudos({
    super.key,
    required this.detalhes,
    required this.editando,
    this.corDestaque,
    this.raio = 14,
  });

  final List<DetalheEditavelMotion> detalhes;
  final bool editando;
  final Color? corDestaque;
  final double raio;

  @override
  Widget build(BuildContext context) => InlineEditMorph(
    details: [
      for (final detalhe in detalhes)
        EditableDetail(
          label: detalhe.rotulo,
          controller: detalhe.controlador,
          icon: detalhe.icone,
          keyboardType: detalhe.teclado,
        ),
    ],
    editing: editando,
    accentColor: corDestaque,
    radius: raio,
  );
}

/// Bolinha de presenca, PresenceDot do pacote.
class PontoPresencaMotionEstudos extends StatelessWidget {
  const PontoPresencaMotionEstudos({
    super.key,
    required this.presenca,
    this.tamanho = 14,
    this.pulsar = true,
    this.corBorda,
    this.espessuraBorda = 0,
  });

  final PresencaMotion presenca;
  final double tamanho;
  final bool pulsar;
  final Color? corBorda;
  final double espessuraBorda;

  @override
  Widget build(BuildContext context) => PresenceDot(
    presence: _presenca(presenca),
    size: tamanho,
    // Reduzir movimento do aparelho para o pulso infinito.
    pulse: pulsar && !MediaQuery.disableAnimationsOf(context),
    borderColor: corBorda,
    borderWidth: espessuraBorda,
  );
}

/// Anel de progresso, ProgressRing do pacote. Valor de 0 a 1.
class AnelProgressoMotionEstudos extends StatelessWidget {
  const AnelProgressoMotionEstudos({
    super.key,
    required this.valor,
    this.tamanho = 96,
    this.espessura = 10,
    this.cores = const [Color(0xFF5AA9E6), Color(0xFF3657E0)],
    this.corTrilha,
    this.conteudo,
    this.rotulo = 'Progresso',
  });

  final double valor;
  final double tamanho;
  final double espessura;
  final List<Color> cores;
  final Color? corTrilha;
  final Widget Function(BuildContext context, double valor)? conteudo;
  final String rotulo;

  @override
  Widget build(BuildContext context) => ProgressRing(
    value: valor.clamp(0.0, 1.0).toDouble(),
    size: tamanho,
    strokeWidth: espessura,
    colors: cores,
    trackColor: corTrilha,
    builder: conteudo,
    semanticLabel: rotulo,
  );
}

/// Texto longo com ler mais, ReadMoreText do pacote.
class TextoLerMaisMotionEstudos extends StatelessWidget {
  const TextoLerMaisMotionEstudos(
    this.texto, {
    super.key,
    this.linhasFechado = 3,
    this.estilo,
    this.rotuloMais = 'Ler mais',
    this.rotuloMenos = 'Mostrar menos',
    this.corAcao,
    this.aoMudar,
  });

  final String texto;
  final int linhasFechado;
  final TextStyle? estilo;
  final String rotuloMais;
  final String rotuloMenos;
  final Color? corAcao;
  final ValueChanged<bool>? aoMudar;

  @override
  Widget build(BuildContext context) => ReadMoreText(
    texto,
    collapsedLines: linhasFechado,
    style: estilo,
    moreLabel: rotuloMais,
    lessLabel: rotuloMenos,
    actionColor: corAcao,
    onChanged: aoMudar,
  );
}

/// Contador que rola os digitos, RollingCounter do pacote.
class ContadorRolanteMotionEstudos extends StatelessWidget {
  const ContadorRolanteMotionEstudos({
    super.key,
    required this.valor,
    this.estilo,
    this.prefixo = '',
    this.sufixo = '',
    this.separador = '.',
    this.rolarNaAbertura = true,
  });

  final int valor;
  final TextStyle? estilo;
  final String prefixo;
  final String sufixo;
  final String separador;
  final bool rolarNaAbertura;

  @override
  Widget build(BuildContext context) => RollingCounter(
    value: valor,
    style: estilo,
    prefix: prefixo,
    suffix: sufixo,
    separator: separador,
    rollOnFirstBuild: rolarNaAbertura,
  );
}

// ----------------------------------------------------------------
// settings
// ----------------------------------------------------------------

/// Controle deslizante com balao do valor, BalloonSlider.
class ControleBalaoMotionEstudos extends StatelessWidget {
  const ControleBalaoMotionEstudos({
    super.key,
    required this.valor,
    required this.aoMudar,
    this.minimo = 0,
    this.maximo = 100,
    this.rotuloValor,
    this.cor,
    this.rotulo = 'Controle deslizante',
  });

  final double valor;
  final ValueChanged<double> aoMudar;
  final double minimo;
  final double maximo;
  final String Function(double valor)? rotuloValor;
  final Color? cor;
  final String rotulo;

  @override
  Widget build(BuildContext context) => BalloonSlider(
    value: valor.clamp(minimo, maximo).toDouble(),
    onChanged: aoMudar,
    min: minimo,
    max: maximo,
    labelBuilder: rotuloValor,
    color: cor,
    semanticLabel: rotulo,
  );
}

/// Estado de erro de conexao com tentar de novo,
/// ConnectionErrorState do pacote.
class ErroConexaoMotionEstudos extends StatelessWidget {
  const ErroConexaoMotionEstudos({
    super.key,
    required this.tentando,
    required this.aoTentarDeNovo,
    this.titulo = 'Você está sem conexão',
    this.mensagem = 'Confira a conexão e tente de novo.',
    this.rotuloTentar = 'Tentar de novo',
    this.rotuloTentando = 'Reconectando',
    this.cor,
    this.larguraIlustracao = 220,
  });

  final bool tentando;
  final VoidCallback aoTentarDeNovo;
  final String titulo;
  final String mensagem;
  final String rotuloTentar;
  final String rotuloTentando;
  final Color? cor;
  final double larguraIlustracao;

  @override
  Widget build(BuildContext context) => ConnectionErrorState(
    retrying: tentando,
    onRetry: aoTentarDeNovo,
    title: titulo,
    message: mensagem,
    retryLabel: rotuloTentar,
    retryingLabel: rotuloTentando,
    color: cor,
    illustrationWidth: larguraIlustracao,
  );
}

/// Interruptor dia e noite, DayNightToggle do pacote. O
/// aplicativo e escuro sempre, sem ajuste de tema para ligar:
/// fica so no wrapper ate existir essa escolha.
class InterruptorDiaNoiteMotionEstudos extends StatelessWidget {
  const InterruptorDiaNoiteMotionEstudos({
    super.key,
    required this.noite,
    required this.aoMudar,
    this.largura = 148,
    this.rotulo = 'Modo escuro',
  });

  final bool noite;
  final ValueChanged<bool> aoMudar;
  final double largura;
  final String rotulo;

  @override
  Widget build(BuildContext context) => DayNightToggle(
    isNight: noite,
    onChanged: aoMudar,
    width: largura,
    semanticLabel: rotulo,
  );
}

/// Estado vazio ilustrado, EmptyState do pacote.
class EstadoVazioMotionEstudos extends StatelessWidget {
  const EstadoVazioMotionEstudos({
    super.key,
    required this.titulo,
    this.mensagem,
    this.acao,
    this.cor = const Color(0xFFF0A95B),
    this.corDestaque,
    this.tamanhoIlustracao = 130,
  });

  final String titulo;
  final String? mensagem;
  final Widget? acao;
  final Color cor;
  final Color? corDestaque;
  final double tamanhoIlustracao;

  @override
  Widget build(BuildContext context) => EmptyState(
    title: titulo,
    message: mensagem,
    action: acao,
    color: cor,
    accentColor: corDestaque,
    illustrationSize: tamanhoIlustracao,
  );
}

/// Linha que expande, ExpandableTile do pacote.
class LinhaExpansivelMotionEstudos extends StatelessWidget {
  const LinhaExpansivelMotionEstudos({
    super.key,
    required this.titulo,
    required this.filhos,
    this.subtitulo,
    this.inicio,
    this.abertoNoInicio = false,
    this.aoMudar,
    this.cor,
    this.corAberto,
    this.raio = 18,
  });

  final String titulo;
  final List<Widget> filhos;
  final String? subtitulo;
  final Widget? inicio;
  final bool abertoNoInicio;
  final ValueChanged<bool>? aoMudar;
  final Color? cor;
  final Color? corAberto;
  final double raio;

  @override
  Widget build(BuildContext context) => ExpandableTile(
    title: titulo,
    subtitle: subtitulo,
    leading: inicio,
    initiallyExpanded: abertoNoInicio,
    onChanged: aoMudar,
    color: cor,
    expandedColor: corAberto,
    radius: raio,
    children: filhos,
  );
}

/// Caixinha de marcar desenhada a tinta, InkCheckbox do pacote.
class CaixaMarcacaoMotionEstudos extends StatelessWidget {
  const CaixaMarcacaoMotionEstudos({
    super.key,
    required this.marcado,
    required this.aoMudar,
    this.rotulo,
    this.tamanho = 26,
    this.cor,
    this.corMarca = Colors.white,
    this.riscarRotulo = false,
    this.estiloRotulo,
  });

  final bool marcado;
  final ValueChanged<bool>? aoMudar;
  final String? rotulo;
  final double tamanho;
  final Color? cor;
  final Color corMarca;
  final bool riscarRotulo;
  final TextStyle? estiloRotulo;

  @override
  Widget build(BuildContext context) => InkCheckbox(
    value: marcado,
    onChanged: aoMudar,
    label: rotulo,
    size: tamanho,
    color: cor,
    checkColor: corMarca,
    strikeLabel: riscarRotulo,
    labelStyle: estiloRotulo,
  );
}

/// Sino de notificacoes com selo, NotificationBell do pacote.
class SinoNotificacoesMotionEstudos extends StatelessWidget {
  const SinoNotificacoesMotionEstudos({
    super.key,
    required this.quantidade,
    this.aoTocar,
    this.tamanho = 34,
    this.cor,
    this.corSelo,
    this.maximo = 99,
  });

  final int quantidade;
  final VoidCallback? aoTocar;
  final double tamanho;
  final Color? cor;
  final Color? corSelo;
  final int maximo;

  @override
  Widget build(BuildContext context) => NotificationBell(
    count: quantidade,
    onPressed: aoTocar,
    size: tamanho,
    color: cor,
    badgeColor: corSelo,
    maxCount: maximo,
  );
}

/// Interruptor que estica, StretchToggle do pacote.
class InterruptorMotionEstudos extends StatelessWidget {
  const InterruptorMotionEstudos({
    super.key,
    required this.ligado,
    required this.aoMudar,
    this.largura = 58,
    this.altura = 34,
    this.corLigado,
    this.corDesligado,
    this.rotulo,
  });

  final bool ligado;
  final ValueChanged<bool>? aoMudar;
  final double largura;
  final double altura;
  final Color? corLigado;
  final Color? corDesligado;
  final String? rotulo;

  @override
  Widget build(BuildContext context) {
    // O rotulo vai no semanticLabel do pacote e o container
    // isola o no: sem isso o nome fundia com os textos do
    // cartao ao redor e sumia da arvore de semantica.
    return Semantics(
      container: true,
      explicitChildNodes: true,
      child: StretchToggle(
        value: ligado,
        onChanged: aoMudar,
        width: largura,
        height: altura,
        activeColor: corLigado,
        inactiveColor: corDesligado,
        semanticLabel: rotulo,
      ),
    );
  }
}

/// Tela de sucesso que toma o lugar do conteudo, SuccessTakeover.
class SucessoTelaMotionEstudos extends StatelessWidget {
  const SucessoTelaMotionEstudos({
    super.key,
    required this.concluido,
    required this.filho,
    required this.titulo,
    this.mensagem,
    this.acao,
    this.origem = Alignment.bottomCenter,
    this.cor = const Color(0xFF12734A),
    this.corTexto = Colors.white,
    this.aoTerminar,
  });

  final bool concluido;
  final Widget filho;
  final String titulo;
  final String? mensagem;
  final Widget? acao;
  final Alignment origem;
  final Color cor;
  final Color corTexto;
  final VoidCallback? aoTerminar;

  @override
  Widget build(BuildContext context) => SuccessTakeover(
    completed: concluido,
    title: titulo,
    message: mensagem,
    action: acao,
    origin: origem,
    color: cor,
    foregroundColor: corTexto,
    onCompleted: aoTerminar,
    child: filho,
  );
}

/// Aviso da pilha, ToastData do pacote.
class AvisoMotion {
  const AvisoMotion({
    required this.mensagem,
    this.tom = TomAvisoMotion.informacao,
    this.rotuloAcao,
    this.aoAcionar,
    this.duracao = const Duration(seconds: 4),
  });

  final String mensagem;
  final TomAvisoMotion tom;
  final String? rotuloAcao;
  final VoidCallback? aoAcionar;
  final Duration duracao;
}

/// Pilha de avisos, ToastStack do pacote. Mostrar com
/// PilhaAvisosMotionEstudos.mostrar a partir de um contexto
/// abaixo dela. Nesta fatia fica so no wrapper: os avisos das
/// telas seguem no SnackBar empilhado ja aprovado.
class PilhaAvisosMotionEstudos extends StatelessWidget {
  const PilhaAvisosMotionEstudos({
    super.key,
    required this.filho,
    this.visiveis = 3,
    this.alinhamento = Alignment.bottomCenter,
    this.margem = const EdgeInsets.all(16),
  });

  final Widget filho;
  final int visiveis;
  final Alignment alinhamento;
  final EdgeInsets margem;

  static void mostrar(BuildContext context, AvisoMotion aviso) {
    ToastStack.of(context).show(
      ToastData(
        message: aviso.mensagem,
        tone: _tomAviso(aviso.tom),
        actionLabel: aviso.rotuloAcao,
        onAction: aviso.aoAcionar,
        duration: aviso.duracao,
      ),
    );
  }

  @override
  Widget build(BuildContext context) => ToastStack(
    visibleToasts: visiveis,
    alignment: alinhamento,
    margin: margem,
    child: filho,
  );
}

/// Opcao da escolha unica, TravelRadioOption do pacote.
class OpcaoEscolhaMotion<T> {
  const OpcaoEscolhaMotion({
    required this.valor,
    required this.rotulo,
    this.dica,
  });

  final T valor;
  final String rotulo;
  final String? dica;
}

/// Escolha unica com ponto que viaja, TravelRadioGroup.
class EscolhaUnicaMotionEstudos<T> extends StatelessWidget {
  const EscolhaUnicaMotionEstudos({
    super.key,
    required this.opcoes,
    required this.valor,
    required this.aoMudar,
    this.alturaLinha = 52,
    this.tamanhoPonto = 24,
    this.cor,
  });

  final List<OpcaoEscolhaMotion<T>> opcoes;
  final T valor;
  final ValueChanged<T> aoMudar;
  final double alturaLinha;
  final double tamanhoPonto;
  final Color? cor;

  @override
  Widget build(BuildContext context) => TravelRadioGroup<T>(
    options: [
      for (final opcao in opcoes)
        TravelRadioOption<T>(
          value: opcao.valor,
          label: opcao.rotulo,
          hint: opcao.dica,
        ),
    ],
    value: valor,
    onChanged: aoMudar,
    rowHeight: alturaLinha,
    radioSize: tamanhoPonto,
    color: cor,
  );
}

/// Lista suspensa que desdobra, UnfoldDropdown do pacote.
class ListaSuspensaMotionEstudos<T> extends StatelessWidget {
  const ListaSuspensaMotionEstudos({
    super.key,
    required this.itens,
    required this.valor,
    required this.aoMudar,
    required this.rotuloDe,
    this.iconeDe,
    this.dica = 'Selecione',
    this.altura = 54,
    this.raio = 16,
    this.corDestaque,
    this.corMenu,
  });

  final List<T> itens;
  final T? valor;
  final ValueChanged<T> aoMudar;
  final String Function(T item) rotuloDe;
  final IconData Function(T item)? iconeDe;
  final String dica;
  final double altura;
  final double raio;
  final Color? corDestaque;
  final Color? corMenu;

  @override
  Widget build(BuildContext context) => UnfoldDropdown<T>(
    items: itens,
    value: valor,
    onChanged: aoMudar,
    labelOf: rotuloDe,
    iconOf: iconeDe,
    hint: dica,
    height: altura,
    radius: raio,
    accentColor: corDestaque,
    menuColor: corMenu,
  );
}

// ----------------------------------------------------------------
// microinteractions
// ----------------------------------------------------------------

/// Botao copiar com confirmacao, CopyButton do pacote.
class BotaoCopiarMotionEstudos extends StatelessWidget {
  const BotaoCopiarMotionEstudos({
    super.key,
    required this.texto,
    this.rotulo = 'Copiar',
    this.rotuloCopiado = 'Copiado',
    this.cor,
    this.aoCopiar,
    this.aoFalhar,
  });

  final String texto;
  final String rotulo;
  final String rotuloCopiado;
  final Color? cor;
  final VoidCallback? aoCopiar;
  final ValueChanged<Object>? aoFalhar;

  @override
  Widget build(BuildContext context) => CopyButton(
    text: texto,
    label: rotulo,
    copiedLabel: rotuloCopiado,
    color: cor,
    onCopied: aoCopiar,
    onFailed: aoFalhar,
  );
}

/// Selo de contagem sobre o filho, CountBadge do pacote.
class SeloContagemMotionEstudos extends StatelessWidget {
  const SeloContagemMotionEstudos({
    super.key,
    required this.quantidade,
    required this.filho,
    this.maximo = 99,
    this.mostrarZero = false,
    this.cor,
    this.corTexto = Colors.white,
    this.alinhamento = Alignment.topRight,
    this.deslocamento = const Offset(8, -8),
    this.altura = 22,
  });

  final int quantidade;
  final Widget filho;
  final int maximo;
  final bool mostrarZero;
  final Color? cor;
  final Color corTexto;
  final Alignment alinhamento;
  final Offset deslocamento;
  final double altura;

  @override
  Widget build(BuildContext context) => CountBadge(
    count: quantidade,
    maxCount: maximo,
    showZero: mostrarZero,
    color: cor,
    textColor: corTexto,
    alignment: alinhamento,
    offset: deslocamento,
    height: altura,
    child: filho,
  );
}

/// Busca que expande da lupa, ExpandingSearch do pacote.
class BuscaExpansivelMotionEstudos extends StatelessWidget {
  const BuscaExpansivelMotionEstudos({
    super.key,
    this.controlador,
    this.dica = 'Buscar',
    this.aoMudar,
    this.aoEnviar,
    this.aoExpandir,
    this.largura = 320,
    this.altura = 50,
    this.cor,
    this.corIcone,
    this.alinhamento = Alignment.centerRight,
  });

  final TextEditingController? controlador;
  final String dica;
  final ValueChanged<String>? aoMudar;
  final ValueChanged<String>? aoEnviar;
  final ValueChanged<bool>? aoExpandir;
  final double largura;
  final double altura;
  final Color? cor;
  final Color? corIcone;
  final Alignment alinhamento;

  @override
  Widget build(BuildContext context) => ExpandingSearch(
    controller: controlador,
    hintText: dica,
    onChanged: aoMudar,
    onSubmitted: aoEnviar,
    onExpandedChanged: aoExpandir,
    width: largura,
    height: altura,
    color: cor,
    iconColor: corIcone,
    alignment: alinhamento,
  );
}

/// Segurar para confirmar acao seria, HoldToConfirm do pacote.
class SegurarConfirmarMotionEstudos extends StatelessWidget {
  const SegurarConfirmarMotionEstudos({
    super.key,
    required this.rotulo,
    required this.aoConfirmar,
    this.rotuloConfirmado = 'Pronto',
    this.icone = Icons.delete_outline_rounded,
    this.tempoSegurar = const Duration(milliseconds: 1400),
    this.cor,
    this.altura = 54,
    this.largura = 320,
  });

  final String rotulo;
  final VoidCallback aoConfirmar;
  final String rotuloConfirmado;
  final IconData icone;
  final Duration tempoSegurar;
  final Color? cor;
  final double altura;
  final double largura;

  @override
  Widget build(BuildContext context) => HoldToConfirm(
    label: rotulo,
    onConfirmed: aoConfirmar,
    confirmedLabel: rotuloConfirmado,
    icon: icone,
    holdDuration: tempoSegurar,
    color: cor,
    height: altura,
    width: largura,
  );
}

/// Icone de linhas que muda de desenho, LineMorphIcon.
class IconeLinhaMotionEstudos extends StatelessWidget {
  const IconeLinhaMotionEstudos({
    super.key,
    required this.glifo,
    this.tamanho = 24,
    this.cor,
    this.espessura,
    this.rotulo,
  });

  final GlifoLinhaMotion glifo;
  final double tamanho;
  final Color? cor;
  final double? espessura;
  final String? rotulo;

  @override
  Widget build(BuildContext context) => LineMorphIcon(
    glyph: _glifo(glifo),
    size: tamanho,
    color: cor,
    strokeWidth: espessura,
    semanticLabel: rotulo,
  );
}

/// Filho que afunda com mola ao tocar, SpringPressable.
class ToqueMolaMotionEstudos extends StatelessWidget {
  const ToqueMolaMotionEstudos({
    super.key,
    required this.filho,
    required this.aoTocar,
    this.aoSegurar,
    this.escalaPressionado = 0.97,
    this.inclinacao = 0.08,
    this.rotulo,
  });

  final Widget filho;
  final VoidCallback? aoTocar;
  final VoidCallback? aoSegurar;
  final double escalaPressionado;
  final double inclinacao;
  final String? rotulo;

  @override
  Widget build(BuildContext context) => SpringPressable(
    onPressed: aoTocar,
    onLongPress: aoSegurar,
    pressedScale: escalaPressionado,
    tilt: inclinacao,
    semanticLabel: rotulo,
    child: filho,
  );
}

/// Botao com fases pronto, carregando, sucesso e falha,
/// StatusButton do pacote.
class BotaoEstadoMotionEstudos extends StatelessWidget {
  const BotaoEstadoMotionEstudos({
    super.key,
    required this.fase,
    required this.rotulo,
    required this.aoTocar,
    this.rotuloSucesso = 'Pronto',
    this.rotuloFalha = 'Tentar de novo',
    this.largura = 320,
    this.altura = 54,
    this.cor,
    this.corTexto,
    this.corSucesso = const Color(0xFF1C9A62),
    this.corFalha,
  });

  final FaseBotaoMotion fase;
  final String rotulo;
  final VoidCallback? aoTocar;
  final String rotuloSucesso;
  final String rotuloFalha;
  final double largura;
  final double altura;
  final Color? cor;
  final Color? corTexto;
  final Color corSucesso;
  final Color? corFalha;

  @override
  Widget build(BuildContext context) => StatusButton(
    phase: _faseBotao(fase),
    label: rotulo,
    onPressed: aoTocar,
    successLabel: rotuloSucesso,
    failureLabel: rotuloFalha,
    width: largura,
    height: altura,
    color: cor,
    foregroundColor: corTexto,
    successColor: corSucesso,
    failureColor: corFalha,
  );
}

/// Acao do deslize, SwipeAction do pacote.
class AcaoDeslizarMotion {
  const AcaoDeslizarMotion({
    required this.icone,
    required this.rotulo,
    required this.cor,
    required this.aoAcionar,
    this.removeItem = false,
  });

  final IconData icone;
  final String rotulo;
  final Color cor;
  final VoidCallback aoAcionar;
  final bool removeItem;
}

/// Linha com acao ao deslizar, SwipeActionTile do pacote.
class LinhaDeslizarMotionEstudos extends StatelessWidget {
  const LinhaDeslizarMotionEstudos({
    super.key,
    required this.filho,
    this.acaoInicio,
    this.acaoFim,
    this.distancia = 84,
    this.corTrilha,
    this.corSuperficie,
    this.raio = 16,
  });

  final Widget filho;
  final AcaoDeslizarMotion? acaoInicio;
  final AcaoDeslizarMotion? acaoFim;
  final double distancia;
  final Color? corTrilha;
  final Color? corSuperficie;
  final double raio;

  SwipeAction? _acao(AcaoDeslizarMotion? acao) => acao == null
      ? null
      : SwipeAction(
          icon: acao.icone,
          label: acao.rotulo,
          color: acao.cor,
          onTriggered: acao.aoAcionar,
          removesTile: acao.removeItem,
        );

  @override
  Widget build(BuildContext context) => SwipeActionTile(
    startAction: _acao(acaoInicio),
    endAction: _acao(acaoFim),
    threshold: distancia,
    idleColor: corTrilha,
    surfaceColor: corSuperficie,
    radius: raio,
    child: filho,
  );
}

// ----------------------------------------------------------------
// security
// ----------------------------------------------------------------

/// Cadeado que abre e fecha, PadlockMorph do pacote.
class CadeadoMotionEstudos extends StatelessWidget {
  const CadeadoMotionEstudos({
    super.key,
    required this.trancado,
    this.recusas = 0,
    this.aoTocar,
    this.tamanho = 84,
    this.corTrancado,
    this.corAberto = const Color(0xFF16875A),
    this.rotulo = 'Cadeado',
  });

  final bool trancado;
  final int recusas;
  final VoidCallback? aoTocar;
  final double tamanho;
  final Color? corTrancado;
  final Color corAberto;
  final String rotulo;

  @override
  Widget build(BuildContext context) => PadlockMorph(
    locked: trancado,
    refusals: recusas,
    onTap: aoTocar,
    size: tamanho,
    lockedColor: corTrancado,
    unlockedColor: corAberto,
    semanticLabel: rotulo,
  );
}

/// Veu de segredo que revela ao tocar, SpoilerVeil do pacote.
/// O estado revelado mora aqui, quem usa so entrega o filho.
class VeuSegredoMotionEstudos extends StatefulWidget {
  const VeuSegredoMotionEstudos({
    super.key,
    required this.filho,
    this.reveladoNoInicio = false,
    this.cor,
    this.raio = 8,
    this.rotuloEscondido = 'Escondido. Toque duas vezes para mostrar',
  });

  final Widget filho;
  final bool reveladoNoInicio;
  final Color? cor;
  final double raio;
  final String rotuloEscondido;

  @override
  State<VeuSegredoMotionEstudos> createState() =>
      _VeuSegredoMotionEstudosState();
}

class _VeuSegredoMotionEstudosState extends State<VeuSegredoMotionEstudos> {
  late bool _revelado = widget.reveladoNoInicio;

  @override
  Widget build(BuildContext context) => SpoilerVeil(
    revealed: _revelado,
    onChanged: (novo) => setState(() => _revelado = novo),
    color: widget.cor,
    radius: widget.raio,
    hiddenLabel: widget.rotuloEscondido,
    child: widget.filho,
  );
}

// ----------------------------------------------------------------
// publishing
// ----------------------------------------------------------------

/// Cartao de membro que enche de cor, MembershipCard do pacote.
/// Comeca apagado e enche na abertura quando ja esta ativo.
class CartaoMembroMotionEstudos extends StatefulWidget {
  const CartaoMembroMotionEstudos({
    super.key,
    required this.ativo,
    required this.titulo,
    required this.estado,
    this.titular,
    this.cor = const Color(0xFF4B2F8F),
    this.corDestaque = const Color(0xFFF0B95B),
    this.largura = 320,
    this.aoAtivar,
  });

  final bool ativo;
  final String titulo;
  final String estado;
  final String? titular;
  final Color cor;
  final Color corDestaque;
  final double largura;
  final VoidCallback? aoAtivar;

  @override
  State<CartaoMembroMotionEstudos> createState() =>
      _CartaoMembroMotionEstudosState();
}

class _CartaoMembroMotionEstudosState extends State<CartaoMembroMotionEstudos> {
  bool _mostrar = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) setState(() => _mostrar = widget.ativo);
    });
  }

  @override
  void didUpdateWidget(CartaoMembroMotionEstudos oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.ativo != widget.ativo) _mostrar = widget.ativo;
  }

  @override
  Widget build(BuildContext context) => MembershipCard(
    active: _mostrar,
    title: widget.titulo,
    status: widget.estado,
    holder: widget.titular,
    color: widget.cor,
    accentColor: widget.corDestaque,
    width: widget.largura,
    onActivated: widget.aoAtivar,
  );
}

/// Linha do recibo, ReceiptLine do pacote.
class LinhaReciboMotion {
  const LinhaReciboMotion({
    required this.rotulo,
    required this.valor,
    this.destaque = false,
  });

  final String rotulo;
  final String valor;
  final bool destaque;
}

/// Recibo que imprime linha a linha, ReceiptPrint do pacote.
/// Comeca recolhido e imprime na abertura quando ja impresso.
class ReciboMotionEstudos extends StatefulWidget {
  const ReciboMotionEstudos({
    super.key,
    required this.impresso,
    required this.titulo,
    required this.linhas,
    this.rodape,
    this.largura = 300,
    this.aoImprimir,
  });

  final bool impresso;
  final String titulo;
  final List<LinhaReciboMotion> linhas;
  final Widget? rodape;
  final double largura;
  final VoidCallback? aoImprimir;

  @override
  State<ReciboMotionEstudos> createState() => _ReciboMotionEstudosState();
}

class _ReciboMotionEstudosState extends State<ReciboMotionEstudos> {
  bool _mostrar = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) setState(() => _mostrar = widget.impresso);
    });
  }

  @override
  void didUpdateWidget(ReciboMotionEstudos oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.impresso != widget.impresso) _mostrar = widget.impresso;
  }

  @override
  Widget build(BuildContext context) => SizedBox(
        width: widget.largura,
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: ReceiptPrint(
    printed: _mostrar,
    title: widget.titulo,
    lines: [
      for (final linha in widget.linhas)
        ReceiptLine(linha.rotulo, linha.valor, strong: linha.destaque),
    ],
    footer: widget.rodape,
    width: 560,
    onPrinted: widget.aoImprimir,
          ),
        ),
      );
}

/// Texto trancado que destranca, UnlockText do pacote.
class TextoTrancadoMotionEstudos extends StatelessWidget {
  const TextoTrancadoMotionEstudos({
    super.key,
    required this.texto,
    required this.destrancado,
    this.livres = 0,
    this.portao,
    this.estilo,
    this.corCobertura,
    this.rotuloTrancado = 'O restante está trancado',
  });

  final String texto;
  final bool destrancado;
  final int livres;
  final Widget? portao;
  final TextStyle? estilo;
  final Color? corCobertura;
  final String rotuloTrancado;

  @override
  Widget build(BuildContext context) => UnlockText(
    text: texto,
    unlocked: destrancado,
    free: livres,
    gate: portao,
    style: estilo,
    coverColor: corCobertura,
    lockedLabel: rotuloTrancado,
  );
}

// ----------------------------------------------------------------
// commerce
// ----------------------------------------------------------------

/// Cupom que rasga a ponta, CouponTear do pacote.
class CupomRasgarMotionEstudos extends StatelessWidget {
  const CupomRasgarMotionEstudos({
    super.key,
    required this.rasgado,
    required this.aoRasgar,
    required this.filho,
    required this.ponta,
    this.altura = 116,
    this.larguraPonta = 96,
    this.cor,
    this.corPonta,
    this.raio = 18,
    this.rotulo = 'Rasgar cupom',
  });

  final bool rasgado;
  final VoidCallback aoRasgar;
  final Widget filho;
  final Widget ponta;
  final double altura;
  final double larguraPonta;
  final Color? cor;
  final Color? corPonta;
  final double raio;
  final String rotulo;

  @override
  Widget build(BuildContext context) => CouponTear(
    torn: rasgado,
    onTorn: aoRasgar,
    height: altura,
    stubWidth: larguraPonta,
    color: cor,
    stubColor: corPonta,
    radius: raio,
    semanticLabel: rotulo,
    stub: ponta,
    child: filho,
  );
}

/// Etapas com pacote pulando de uma a outra, ParcelTracker.
class EtapasPacoteMotionEstudos extends StatelessWidget {
  const EtapasPacoteMotionEstudos({
    super.key,
    required this.etapas,
    required this.atual,
    this.cor,
    this.corTrilha,
    this.corPacote = const Color(0xFFD9A066),
    this.tamanhoPacote = 30,
    this.alturaPulo = 22,
  });

  final List<String> etapas;
  final int atual;
  final Color? cor;
  final Color? corTrilha;
  final Color corPacote;
  final double tamanhoPacote;
  final double alturaPulo;

  @override
  Widget build(BuildContext context) => ParcelTracker(
    stages: etapas,
    current: atual.clamp(0, etapas.length - 1).toInt(),
    color: cor,
    trackColor: corTrilha,
    parcelColor: corPacote,
    parcelSize: tamanhoPacote,
    hopHeight: alturaPulo,
  );
}

/// Preco que cai do antigo para o novo, PriceDrop do pacote.
/// A formatacao padrao daqui e real brasileiro.
class PrecoQuedaMotionEstudos extends StatelessWidget {
  const PrecoQuedaMotionEstudos({
    super.key,
    required this.preco,
    this.precoPromocao,
    this.formatar,
    this.estilo,
    this.corPromocao,
    this.corAntigo,
    this.mostrarEconomia = true,
  });

  final double preco;
  final double? precoPromocao;
  final String Function(double valor)? formatar;
  final TextStyle? estilo;
  final Color? corPromocao;
  final Color? corAntigo;
  final bool mostrarEconomia;

  static String _reais(double valor) =>
      'R\$ ${valor.toStringAsFixed(2).replaceAll('.', ',')}';

  @override
  Widget build(BuildContext context) => Semantics(
    // Preco pintado em canvas pelo pacote: rotulo para leitor
    // de tela e para a trava enxergar o valor real.
    container: true,
    label: (formatar ?? _reais)(precoPromocao ?? preco),
    child: PriceDrop(
    price: preco,
    salePrice: precoPromocao,
    format: formatar ?? _reais,
    style: estilo,
    saleColor: corPromocao,
    oldColor: corAntigo,
    showSaving: mostrarEconomia,
    ),
  );
}

// ----------------------------------------------------------------
// finance
// ----------------------------------------------------------------

/// Parte do valor dividido, BudgetShare do pacote.
class ParteValorMotion {
  const ParteValorMotion({
    required this.rotulo,
    required this.valor,
    required this.cor,
  });

  final String rotulo;
  final double valor;
  final Color cor;
}

/// Barra de valor dividido que abre em linhas, BudgetSplit.
/// Sem divisao de dinheiro real nesta fatia, fica no wrapper.
class ValorDivididoMotionEstudos extends StatelessWidget {
  const ValorDivididoMotionEstudos({
    super.key,
    required this.partes,
    required this.aberto,
    this.aoTocar,
    this.formatar,
    this.rotulo = 'Valores',
  });

  final List<ParteValorMotion> partes;
  final bool aberto;
  final VoidCallback? aoTocar;
  final String Function(double valor)? formatar;
  final String rotulo;

  @override
  Widget build(BuildContext context) => BudgetSplit(
    shares: [
      for (final parte in partes)
        BudgetShare(parte.rotulo, parte.valor, parte.cor),
    ],
    expanded: aberto,
    onTap: aoTocar,
    format: formatar,
    semanticLabel: rotulo,
  );
}

/// Pilha de cartoes da carteira, WalletStack do pacote. Os
/// cartoes de plano nao cabem na altura dele, fica no wrapper.
class PilhaCartoesMotionEstudos extends StatelessWidget {
  const PilhaCartoesMotionEstudos({
    super.key,
    required this.cartoes,
    required this.selecionado,
    required this.aoSelecionar,
    this.rotulos = const [],
    this.altura = 330,
    this.espiada = 54,
    this.proporcao = 1.6,
    this.raio = 20,
  });

  final List<Widget> cartoes;
  final int? selecionado;
  final ValueChanged<int?> aoSelecionar;
  final List<String> rotulos;
  final double altura;
  final double espiada;
  final double proporcao;
  final double raio;

  @override
  Widget build(BuildContext context) => WalletStack(
    cards: cartoes,
    selected: selecionado,
    onSelected: aoSelecionar,
    labels: rotulos,
    height: altura,
    peek: espiada,
    aspectRatio: proporcao,
    radius: raio,
  );
}
