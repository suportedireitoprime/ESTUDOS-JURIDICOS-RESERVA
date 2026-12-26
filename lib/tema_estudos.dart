import 'dart:async';

import 'package:material_ui/material_ui.dart';

import 'auth_config.dart';
import 'r2_compartilhado.dart';

/// Constantes visuais e de configuracao compartilhadas.
/// Extraidas do main.dart na refatoracao de peso: o main reexporta
/// este arquivo, entao nenhuma tela muda o import nem o visual.
const supabaseUrl = supabaseUrlVacatio;
const supabaseAnonKey = supabaseAnonKeyVacatio;
const margemSeguranca = 16.0;
// Cabecalho fixo padrao unico, ordem de Mason em 2026-12-21:
// Material 3 top app bar pequena de 64dp e alvo de toque de
// 48dp, acima dos 44pt da Apple HIG, com margem lateral de 16.
// A area segura do aparelho soma por cima, nunca entra nos 64.
// Fonte ampliada pode fazer a faixa crescer alem de 64, sem corte.
const alturaCabecalhoFixoEstudos = 64.0;
const alvoToqueCabecalhoEstudos = 48.0;
const iconeCabecalhoEstudos = 24.0;
const tituloCabecalhoEstudos = 17.0;
const corPrincipal = Color(0xFFE61942);
const corPrincipalClara = Color(0xFFEB4768);
// Cor por funcao regra 529: Flashcards azul claro, Questoes vermelho.
const corFlashcardsEstudos = Color(0xFF38BDF8);
const corQuestoesEstudos = Color(0xFFE11D48);
const corLicoesEstudos = Color(0xFF4338CA);
const corLicoesClaraEstudos = Color(0xFFA5B4FC);
// Regra permanente: cor da lei so na capa painel hero. Lista, titulos,
// capitulos, numeros, abas, recentes e elementos internos usam o
// vermelho Vacatio em todas as leis, sem amarelo ou dourado.
const corTituloEstruturalLei = corPrincipalClara;
const corNumeroArtigoFundo1 = Color(0x40E61942);
const corNumeroArtigoFundo2 = Color(0x1A9F1239);
const corNumeroArtigoBorda = Color(0x4DEB4768);
const corNumeroArtigoTexto = Color(0xFFFECDD3);
const corNumeroArtigoRotulo = Color(0xCCEB4768);
// Fundo global das paginas, correcao de Mason em 2026-12-19 com
// print da tonalidade: cinza bem escuro 0xFF181819 amostrado do
// print, substituindo o tom anterior que lia claro demais.
// Superficies ficam no tom atual para o card se separar do fundo.
const corFundo = Color(0xFF181819);
const corTexto = Color(0xFFFAFAFA);
const corCard = Color(0xFF2E3036);
// Regra de Mason em 2026-12-21: lista e funcao nunca na cor do
// fundo #181819. Superficie cinza mais clara e combinando, token
// unico corSuperficieLista, borda corBordaLista, texto claro com
// contraste sobre ela em todas as listas do aplicativo.
const corSuperficieLista = corCard;
const corBordaLista = Color(0xFF444852);
const corMuted = Color(0xFF34373E);
const corMutedTexto = Color(0xFFB8BCC4);
const corBorda = Color(0xFF444852);
const corDock = Color(0xFF2A2C31);

// Botao voltar padrao unico, ordem de Wesley em 2026-12-23 pelos
// prints do Praticar e do Menu lateral: o voltar do Menu e o
// padrao, circulo completo redondinho de 48 por 48 em corMuted
// com seta de 22 em corTexto, e o do Praticar estava amassado
// oval porque um Container de 48 dentro do IconButton do AppBar
// era espremido pelo padding do botao no espaco de 56 do leading.
// Regra: voltar de pagina ou de passo usa BotaoVoltarEstudos,
// nunca Container circular solto dentro de IconButton, nunca
// IconButton sem fundo e nunca tamanho diferente de 48. No
// AppBar, leadingWidth e larguraLeadingBotaoVoltarEstudos, 64,
// margem de 16 mais o circulo de 48, igual ao Menu lateral.
const tamanhoBotaoVoltarEstudos = 48.0;
const iconeBotaoVoltarEstudos = 22.0;
const larguraLeadingBotaoVoltarEstudos = 64.0;

class BotaoVoltarEstudos extends StatelessWidget {
  const BotaoVoltarEstudos({
    super.key,
    required this.onPressed,
    this.tooltip = 'Voltar',
  });

  final VoidCallback? onPressed;
  final String tooltip;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Semantics(
        button: true,
        label: tooltip,
        child: Material(
          color: corMuted,
          shape: const CircleBorder(),
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: onPressed,
            child: const SizedBox(
              width: tamanhoBotaoVoltarEstudos,
              height: tamanhoBotaoVoltarEstudos,
              child: Icon(
                Icons.arrow_back,
                size: iconeBotaoVoltarEstudos,
                color: corTexto,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Leading do AppBar no padrao do Menu lateral: margem de 16 a
/// esquerda e o circulo de 48 inteiro, sem espremer. Usar junto
/// de leadingWidth: larguraLeadingBotaoVoltarEstudos.
Widget leadingBotaoVoltarEstudos({
  Key? key,
  required VoidCallback? onPressed,
  String tooltip = 'Voltar',
}) {
  return Padding(
    padding: const EdgeInsets.only(left: margemSeguranca),
    child: Align(
      alignment: Alignment.centerLeft,
      child: BotaoVoltarEstudos(
        key: key,
        onPressed: onPressed,
        tooltip: tooltip,
      ),
    ),
  );
}

// Praticar e Flashcards usam a superficie de lista acima do fundo,
// nunca corFundo. Nome antigo mantido para nao quebrar chamadas.
const corFundoPraticar = corSuperficieLista;
const corBordaPraticar = corBordaLista;
// Identidade das cinco abas do rodape, ordem de Mason em
// 2026-12-19: a selecao combina com a capa de cada area, nunca
// vermelho unico para todas. Inicio e Biblioteca vermelhos,
// Vade Mecum no mesmo verde do icone CF/88 do Dia a Dia,
// ordem de Mason em 2026-12-19, Aulas amarelo e Tutoriais azul.
const corVadeMecum = Color(0xFF10B981);
const corAulas = Color(0xFFFACC15);
const corTutoriais = Color(0xFF2563EB);
const coresRodapeEstudos = <Color>[
  corPrincipal,
  corVadeMecum,
  corAulas,
  corPrincipal,
  corTutoriais,
];
const gradientePainel = LinearGradient(
  begin: Alignment.topLeft,
  end: Alignment.bottomRight,
  colors: [Color(0xFFB12F40), corPrincipal, Color(0xFF772237)],
  stops: [0, 0.55, 1],
);
const r2Pilulas = r2PilulasCompartilhado;

/// Tokens de cor repetidos em dezenas de telas. Valor identico ao
/// literal que substitui: migrar tela para token nao muda visual.
const corAmbar = Color(0xFFF59E0B);
const corVerde = Color(0xFF10B981);
const corAmareloClaro = Color(0xFFFDE68A);
const corVerdeClaro = Color(0xFF34D399);
const corDourado = Color(0xFFFBBF24);
const corRosa = Color(0xFFE11D48);
// Folha e dialogo na mesma superficie cinza dos cards,
// regra de Mason em 2026-12-21: lista e funcao nunca quase
// na cor do fundo #181819, sempre o cinza padrao corCard.
const corCardEscuro = Color(0xFF2E3036);
const corVermelho = Color(0xFFEF4444);
const corRosaClaro = Color(0xFFF43F5E);
const corRoxo = Color(0xFF7C3AED);
const corVerdeVivo = Color(0xFF22C55E);

/// Larguras de quebra usadas nas telas: celular, tablet e desktop.
const larguraTablet = 768.0;
const larguraDesktop = 1024.0;
const larguraDesktopLargo = 1280.0;

/// Relogio compartilhado regra 623, ordem de Wesley em
/// 2026-12-25: contagens de 1 segundo iguais nao criam um
/// timer periodico cada uma. Um unico Timer interno acorda
/// no vencimento mais proximo e reagenda, preservando o
/// prazo de cada assinatura. Cancelar remove so a propria.
class AssinaturaRelogioEstudos {
  AssinaturaRelogioEstudos._(this._aoCancelar);
  final void Function() _aoCancelar;
  bool _ativa = true;
  bool get ativa => _ativa;
  void cancel() {
    if (!_ativa) return;
    _ativa = false;
    _aoCancelar();
  }
}

class _EntradaRelogioEstudos {
  _EntradaRelogioEstudos(
    this.intervalo,
    this.aoVencer,
    this.proximo,
    this.assinatura,
  );
  final Duration intervalo;
  final void Function(AssinaturaRelogioEstudos) aoVencer;
  DateTime proximo;
  final AssinaturaRelogioEstudos assinatura;
}

class RelogioCompartilhadoEstudos {
  static final _entradas = <_EntradaRelogioEstudos>[];
  static Timer? _timer;

  static int get assinaturasAtivas => _entradas.length;

  static AssinaturaRelogioEstudos aCada(
    Duration intervalo,
    void Function(AssinaturaRelogioEstudos) aoVencer,
  ) {
    assert(intervalo > Duration.zero);
    late final _EntradaRelogioEstudos entrada;
    final assinatura = AssinaturaRelogioEstudos._(() {
      _entradas.remove(entrada);
      _reagendar();
    });
    entrada = _EntradaRelogioEstudos(
      intervalo,
      aoVencer,
      DateTime.now().add(intervalo),
      assinatura,
    );
    _entradas.add(entrada);
    _reagendar();
    return assinatura;
  }

  static void _reagendar() {
    _timer?.cancel();
    _timer = null;
    if (_entradas.isEmpty) return;
    var proximo = _entradas.first.proximo;
    for (final entrada in _entradas) {
      if (entrada.proximo.isBefore(proximo)) proximo = entrada.proximo;
    }
    final espera = proximo.difference(DateTime.now());
    _timer = Timer(espera.isNegative ? Duration.zero : espera, _vencer);
  }

  static void _vencer() {
    _timer = null;
    final agora = DateTime.now();
    final vencidas = _entradas.where((e) => !e.proximo.isAfter(agora)).toList();
    for (final entrada in vencidas) {
      if (!entrada.assinatura.ativa) continue;
      // Avanca antes da chamada: cancelar dentro dela e seguro
      // e batida perdida em segundo plano nao dispara em rajada,
      // igual ao comportamento agrupado do periodico antigo.
      do {
        entrada.proximo = entrada.proximo.add(entrada.intervalo);
      } while (!entrada.proximo.isAfter(agora));
      entrada.aoVencer(entrada.assinatura);
    }
    _reagendar();
  }
}

/// Regra 638: desempenho padronizado, ordem de Wesley em
/// 2026-12-25 as 18:51. Todas as funcoes de desempenho aparecem
/// em lista igual as materias das Aulas, icone solto colorido sem
/// quadrado atras, titulo inteiro, detalhe, valor a direita e
/// barra de progresso. No topo, menu de alternancia unico:
/// Estatisticas em lista a esquerda e Graficos a direita, a
/// pessoa alterna entre os dois jeitos de ver o mesmo numero
/// real, sem inventar dado. Componente unico usado na tela de
/// estatisticas da pessoa, na tela de desempenho do Inicio e no
/// desempenho de Questoes, Flashcards e Licoes.
enum ModoDesempenhoEstudos { lista, graficos }

class AlternanciaDesempenhoEstudos extends StatelessWidget {
  const AlternanciaDesempenhoEstudos({
    super.key,
    required this.modo,
    required this.onChanged,
    this.cor = corPrincipal,
  });

  final ModoDesempenhoEstudos modo;
  final ValueChanged<ModoDesempenhoEstudos> onChanged;
  final Color cor;

  @override
  Widget build(BuildContext context) {
    final graficos = modo == ModoDesempenhoEstudos.graficos;
    return Container(
      key: const Key('desempenho-alternancia'),
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: corSuperficieLista,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: corBordaLista),
      ),
      child: Stack(children: [
        Positioned.fill(
          child: AnimatedAlign(
            duration: const Duration(milliseconds: 260),
            curve: Curves.easeOutCubic,
            alignment:
                graficos ? Alignment.centerRight : Alignment.centerLeft,
            child: FractionallySizedBox(
              widthFactor: .5,
              heightFactor: 1,
              child: Container(
                decoration: BoxDecoration(
                  color: cor,
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
            ),
          ),
        ),
        Row(children: [
          _opcao(
            chave: const Key('desempenho-alternancia-lista'),
            icone: Icons.view_list_outlined,
            rotulo: 'Estatísticas',
            selecionado: !graficos,
            onTap: () => onChanged(ModoDesempenhoEstudos.lista),
          ),
          _opcao(
            chave: const Key('desempenho-alternancia-graficos'),
            icone: Icons.bar_chart_outlined,
            rotulo: 'Gráficos',
            selecionado: graficos,
            onTap: () => onChanged(ModoDesempenhoEstudos.graficos),
          ),
        ]),
      ]),
    );
  }

  Widget _opcao({
    required Key chave,
    required IconData icone,
    required String rotulo,
    required bool selecionado,
    required VoidCallback onTap,
  }) =>
      Expanded(
        child: Semantics(
          button: true,
          selected: selecionado,
          label: rotulo,
          child: InkWell(
            key: chave,
            onTap: onTap,
            borderRadius: BorderRadius.circular(999),
            child: SizedBox(
              height: 48,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(icone,
                      size: 19,
                      color: selecionado ? Colors.white : corMutedTexto),
                  const SizedBox(width: 7),
                  Flexible(
                    child: Text(
                      rotulo,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: selecionado ? Colors.white : corMutedTexto,
                        fontSize: 14,
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
}

/// Linha de funcao de desempenho em lista, igual a lista de
/// materias das Aulas: icone solto na cor da funcao, titulo,
/// detalhe embaixo, valor a direita, barra inteira e seta so
/// quando tocar abre detalhe de verdade.
class LinhaDesempenhoEstudos extends StatelessWidget {
  const LinhaDesempenhoEstudos({
    super.key,
    required this.icone,
    required this.cor,
    required this.titulo,
    this.detalhe = '',
    this.valor = '',
    this.fracao,
    this.onTap,
  });

  final IconData icone;
  final Color cor;
  final String titulo;
  final String detalhe;
  final String valor;
  final double? fracao;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final conteudo = Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Icon(icone, color: cor, size: 30),
          const SizedBox(width: 13),
          Expanded(
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(titulo,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          color: corTexto,
                          fontSize: 15.5,
                          height: 1.25,
                          fontWeight: FontWeight.w400)),
                  if (detalhe.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(detalhe,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            color: corMutedTexto,
                            fontSize: 12.5,
                            height: 1.3,
                            fontWeight: FontWeight.w400)),
                  ],
                ]),
          ),
          if (valor.isNotEmpty) ...[
            const SizedBox(width: 10),
            Text(valor,
                maxLines: 1,
                style: const TextStyle(
                    color: corTexto,
                    fontSize: 15,
                    fontWeight: FontWeight.w400)),
          ],
          if (onTap != null) ...[
            const SizedBox(width: 4),
            const Icon(Icons.chevron_right, color: corMutedTexto, size: 20),
          ],
        ]),
        if (fracao != null) ...[
          const SizedBox(height: 11),
          LinearProgressIndicator(
            value: fracao!.clamp(0.0, 1.0),
            minHeight: 7,
            backgroundColor: Colors.white.withValues(alpha: .08),
            valueColor: AlwaysStoppedAnimation(cor),
            borderRadius: BorderRadius.circular(999),
          ),
        ],
      ]),
    );
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: corSuperficieLista,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: corBordaLista),
      ),
      child: onTap == null
          ? conteudo
          : Material(
              color: Colors.transparent,
              borderRadius: BorderRadius.circular(16),
              clipBehavior: Clip.antiAlias,
              child: InkWell(onTap: onTap, child: conteudo),
            ),
    );
  }
}
