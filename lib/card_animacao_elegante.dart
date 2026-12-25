import 'package:material_ui/material_ui.dart';

/// Padrao visual parado dos cards do Inicio, ordem de Wesley
/// em 2026-12-24: tirar todas as animacoes de dentro dos cards
/// e deixar as imagens prontas sem animar. Sem entrada, sem
/// pressao, sem brilho e sem relogio de cena. Clique e rolagem
/// dos carrosseis continuam iguais.
class AnimacaoCardEleganteEstudos {
  const AnimacaoCardEleganteEstudos._();

  static const duracaoEntrada = Duration.zero;
  static const atrasoPorCard = Duration.zero;
  static const duracaoPressao = Duration.zero;
  static const curva = Curves.easeOutCubic;
  static const escalaPressao = 1.0;
  static const deslocamentoEntrada = 0.0;
  static const escalaEntrada = 1.0;
  static const duracaoCena = Duration.zero;

  // Padrao visual unico dos cards do Inicio, ordem de Mason em
  // 2026-12-21: sem selo ou tag dentro do card, cor vibrante
  // aparecendo, sem contorno claro, so sombra curta igual
  // Ferramentas, ordem de Mason em 2026-12-21. Sombra grande
  // com blur alto em muitos cards derruba FPS no Galaxy.
  static const veuTextoCard = Color(0x33000000);
  static const sombraCard = BoxShadow(
    color: Color(0x38000000),
    blurRadius: 10,
    spreadRadius: -6,
    offset: Offset(0, 7),
  );

  /// Cena desenhada em passos de 30 quadros por segundo. O
  /// relogio continua suave no gesto, mas CustomPaint nao
  /// repinta blur e sombra 60 vezes por segundo em cada card.
  static double tempoCena(double t) => (t * 156).floorToDouble() / 156;
}

/// Envolve um card do Inicio sem animar nada, ordem de Wesley
/// em 2026-12-24. O nome antigo fica para nao trocar todas as
/// chamadas, mas o conteudo nasce pronto e parado, sem entrada
/// em cascata, sem escala de pressao e sem capturar o toque.
class CardAnimadoEleganteEstudos extends StatelessWidget {
  const CardAnimadoEleganteEstudos({
    super.key,
    required this.chaveCard,
    required this.indice,
    required this.raio,
    required this.child,
    this.semAnimacao = true,
  });

  final String chaveCard;
  final int indice;
  final double raio;
  final Widget child;

  /// Mantido por compatibilidade com as chamadas existentes.
  /// Desde a regra 587 todo card do Inicio fica parado.
  final bool semAnimacao;

  @override
  Widget build(BuildContext context) => child;
}
