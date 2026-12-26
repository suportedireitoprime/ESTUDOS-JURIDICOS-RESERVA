// Padrao unico do Pratique e fixe, regra 538: Flashcards, Questoes e
// Simulados usam os mesmos componentes de atalho, busca, chip de grupo
// e card de area, mudando so a cor da funcao e os nomes proprios.
// Nasceu da correcao de Wesley em 2026-12-23 pelos prints mostrando
// Flashcards diferente de Questoes: icone de area solto sem quadrado
// atras nas duas, regra 387, porcentagem e barra na cor da funcao,
// botao Iniciar Continuar Revisar na cor da funcao nas duas, mesmo
// raio, respiro e tamanho de card e de atalho.
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'tema_estudos.dart';

const raioCardPraticarEstudos = 16.0;
const respiroCardPraticarEstudos = 16.0;
const tamanhoIconeAreaPraticarEstudos = 30.0;
const alturaBarraPraticarEstudos = 6.0;

/// Atalho do hub: icone na cor da funcao e nome, mesmo tamanho nas
/// tres telas. Entra direto numa Row, ja nasce Expanded.
class AtalhoPraticarEstudos extends StatelessWidget {
  const AtalhoPraticarEstudos({
    super.key,
    required this.titulo,
    required this.icone,
    required this.onTap,
  });

  final String titulo;
  final Widget icone;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Expanded(
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(raioCardPraticarEstudos),
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 4),
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 6),
        decoration: BoxDecoration(
          color: corSuperficieLista,
          borderRadius: BorderRadius.circular(raioCardPraticarEstudos),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(width: 28, height: 28, child: Center(child: icone)),
            const SizedBox(height: 9),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                titulo,
                maxLines: 1,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w400,
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

/// Titulo da lista com contagem: risquinho na cor da funcao e texto
/// em caixa alta espacado, igual nas duas telas.
class TituloListaPraticarEstudos extends StatelessWidget {
  const TituloListaPraticarEstudos({
    super.key,
    required this.texto,
    required this.cor,
    this.direita,
  });

  final String texto;
  final Color cor;
  final String? direita;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Container(
        width: 4,
        height: 16,
        decoration: BoxDecoration(
          color: cor,
          borderRadius: BorderRadius.circular(99),
        ),
      ),
      const SizedBox(width: 8),
      Expanded(
        child: Text(
          texto,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            letterSpacing: 1.6,
            color: corMutedTexto,
          ),
        ),
      ),
      if (direita != null) ...[
        const SizedBox(width: 8),
        Flexible(
          child: Text(
            direita!,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.right,
            style: const TextStyle(color: corMutedTexto, fontSize: 11),
          ),
        ),
      ],
    ],
  );
}

/// Busca da lista, mesmo campo nas duas telas, com limpar quando ha
/// texto digitado.
class BuscaPraticarEstudos extends StatelessWidget {
  const BuscaPraticarEstudos({
    super.key,
    required this.dica,
    required this.onChanged,
    this.controller,
    this.mostrarLimpar = false,
    this.onLimpar,
  });

  final String dica;
  final ValueChanged<String> onChanged;
  final TextEditingController? controller;
  final bool mostrarLimpar;
  final VoidCallback? onLimpar;

  @override
  Widget build(BuildContext context) => TextField(
    controller: controller,
    onChanged: onChanged,
    decoration: InputDecoration(
      hintText: dica,
      prefixIcon: const Icon(Icons.search, size: 20),
      suffixIcon: mostrarLimpar
          ? IconButton(
              tooltip: 'Limpar busca',
              icon: const Icon(Icons.close, size: 18),
              onPressed: onLimpar,
            )
          : null,
      filled: true,
      fillColor: corSuperficieLista,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(raioCardPraticarEstudos),
        borderSide: const BorderSide(color: corBordaLista),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(raioCardPraticarEstudos),
        borderSide: const BorderSide(color: corBordaLista),
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
    ),
  );
}

/// Chip de grupo ou aba da lista: selecionado na cor da funcao, os
/// outros na superficie, mesmo desenho em Flashcards e Questoes.
class ChipGrupoPraticarEstudos extends StatelessWidget {
  const ChipGrupoPraticarEstudos({
    super.key,
    required this.rotulo,
    required this.selecionado,
    required this.cor,
    required this.onTap,
  });

  final String rotulo;
  final bool selecionado;
  final Color cor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => ChoiceChip(
    label: Text(rotulo, maxLines: 1),
    selected: selecionado,
    onSelected: (_) => onTap(),
    selectedColor: cor,
    backgroundColor: corSuperficieLista,
    side: const BorderSide(color: corBordaLista),
    labelStyle: TextStyle(
      color: selecionado ? Colors.white : corMutedTexto,
      fontWeight: FontWeight.w400,
      fontSize: 12.5,
    ),
    showCheckmark: false,
    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
  );
}

/// Botao de acao do card de area: pilula na cor da funcao com o
/// rotulo nascendo do progresso real, Iniciar, Continuar ou Revisar.
class BotaoAreaPraticarEstudos extends StatelessWidget {
  const BotaoAreaPraticarEstudos({
    super.key,
    required this.rotulo,
    required this.cor,
    required this.onTap,
  });

  final String rotulo;
  final Color cor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => FilledButton(
    onPressed: onTap,
    style: FilledButton.styleFrom(
      backgroundColor: cor,
      foregroundColor: Colors.white,
      minimumSize: const Size(0, 48),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      tapTargetSize: MaterialTapTargetSize.padded,
      shape: const StadiumBorder(),
      textStyle: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w400),
    ),
    child: Text(rotulo, maxLines: 1),
  );
}

/// Card de materia ou area: icone solto colorido sem quadrado atras,
/// titulo inteiro, linha de progresso, porcentagem e barra na cor da
/// funcao, favorito opcional e botao de acao. Mesmo tamanho e mesma
/// mecanica em Flashcards e Questoes.
class CardAreaPraticarEstudos extends StatelessWidget {
  const CardAreaPraticarEstudos({
    super.key,
    required this.titulo,
    required this.icone,
    required this.corIcone,
    required this.corFuncao,
    required this.linhaProgresso,
    required this.fracao,
    required this.semanticaProgresso,
    required this.onTap,
    this.percentual,
    this.chavePercentual,
    this.chaveBarra,
    this.favorito,
    this.acao,
    this.compacto = false,
  });

  final String titulo;
  final IconData icone;
  final Color corIcone;
  final Color corFuncao;
  final String linhaProgresso;
  final double fracao;
  final String semanticaProgresso;
  final VoidCallback onTap;
  final String? percentual;
  final Key? chavePercentual;
  final Key? chaveBarra;
  final Widget? favorito;
  final Widget? acao;

  /// Card menor de altura, regra 580, usado na lista Leis mais
  /// cobradas: respiro, icone e gaps compactos sem cortar titulo,
  /// linha de progresso nem porcentagem.
  final bool compacto;

  @override
  Widget build(BuildContext context) {
    // Tela estreita, 320px com fonte ampliada: favorito e botao
    // espremem a coluna do meio e a porcentagem estoura a linha
    // do progresso. Respiro, icone e gap menores devolvem
    // largura para a coluna sem cortar titulo nem porcentagem.
    final estreito = MediaQuery.sizeOf(context).width < 340;
    return InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.circular(raioCardPraticarEstudos),
    child: Container(
      padding: compacto
          ? const EdgeInsets.symmetric(horizontal: 14, vertical: 10)
          : estreito
          ? const EdgeInsets.symmetric(
              horizontal: 12, vertical: respiroCardPraticarEstudos)
          : const EdgeInsets.all(respiroCardPraticarEstudos),
      decoration: BoxDecoration(
        color: corSuperficieLista,
        borderRadius: BorderRadius.circular(raioCardPraticarEstudos),
        border: Border.all(color: corBordaLista),
      ),
      child: Row(
        children: [
          Icon(
            icone,
            size: compacto
                ? 24
                : estreito
                ? 26
                : tamanhoIconeAreaPraticarEstudos,
            color: corIcone,
          ),
          SizedBox(width: compacto ? 12 : estreito ? 10 : 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  titulo,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w400,
                  ),
                ),
                SizedBox(height: compacto ? 3 : 5),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        linhaProgresso,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 11,
                          color: corMutedTexto,
                        ),
                      ),
                    ),
                    if (percentual != null) ...[
                      const SizedBox(width: 8),
                      // Porcentagem nunca estoura a linha: em tela
                      // estreita ela encolhe ate caber, inteira,
                      // em vez de empurrar a linha para fora.
                      ConstrainedBox(
                        constraints: BoxConstraints(
                            maxWidth: estreito ? 44 : double.infinity),
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            percentual!,
                            key: chavePercentual,
                            maxLines: 1,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w400,
                              color: corFuncao,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                SizedBox(height: compacto ? 6 : 10),
                Semantics(
                  label: semanticaProgresso,
                  child: LinearProgressIndicator(
                    key: chaveBarra,
                    value: fracao,
                    color: corFuncao,
                    backgroundColor: const Color(0xFF27272A),
                    minHeight: alturaBarraPraticarEstudos,
                    borderRadius: BorderRadius.circular(99),
                  ),
                ),
              ],
            ),
          ),
          if (favorito != null) favorito!,
          if (acao != null) ...[const SizedBox(width: 8), acao!],
        ],
      ),
    ),
    );
  }
}

/// Cabecalho do hub abaixo do painel: card com titulo, subtitulo e
/// Filtro Rapido na cor da funcao, igual em Flashcards e Questoes.
class CabecalhoHubPraticarEstudos extends StatelessWidget {
  const CabecalhoHubPraticarEstudos({
    super.key,
    required this.titulo,
    required this.subtitulo,
    required this.cor,
    required this.onFiltroRapido,
    this.chaveFiltro,
    this.filtroCarregando = false,
  });

  final String titulo;
  final String subtitulo;
  final Color cor;
  final VoidCallback? onFiltroRapido;
  final Key? chaveFiltro;
  final bool filtroCarregando;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(18),
    decoration: BoxDecoration(
      color: corSuperficieLista,
      borderRadius: BorderRadius.circular(24),
      border: Border.all(color: corBordaLista),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              width: 4,
              height: 20,
              decoration: BoxDecoration(
                color: cor,
                borderRadius: BorderRadius.circular(99),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                titulo,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Padding(
          padding: const EdgeInsets.only(left: 14),
          child: Text(
            subtitulo,
            style: const TextStyle(color: corMutedTexto, fontSize: 12),
          ),
        ),
        const SizedBox(height: 14),
        SizedBox(
          width: double.infinity,
          height: 60,
          child: FilledButton.icon(
            key: chaveFiltro,
            onPressed: onFiltroRapido,
            style: FilledButton.styleFrom(
              backgroundColor: cor,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(raioCardPraticarEstudos),
              ),
            ),
            icon: const Icon(Icons.filter_alt, size: 26),
            label: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Flexible(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      filtroCarregando ? 'Carregando' : 'Filtro Rápido',
                      maxLines: 1,
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                const Icon(Icons.chevron_right, size: 26),
              ],
            ),
          ),
        ),
      ],
    ),
  );
}

/// Texto de busca sem acento e sem caixa, para filtrar as listas
/// das paginas dedicadas dos atalhos do mesmo jeito em Flashcards,
/// Questoes, Simulados e Aulas.
String normalizarTextoBuscaEstudos(String texto) {
  const mapa = {
    'á': 'a',
    'à': 'a',
    'â': 'a',
    'ã': 'a',
    'ä': 'a',
    'é': 'e',
    'è': 'e',
    'ê': 'e',
    'ë': 'e',
    'í': 'i',
    'ì': 'i',
    'î': 'i',
    'ï': 'i',
    'ó': 'o',
    'ò': 'o',
    'ô': 'o',
    'õ': 'o',
    'ö': 'o',
    'ú': 'u',
    'ù': 'u',
    'û': 'u',
    'ü': 'u',
    'ç': 'c',
    'ñ': 'n',
  };
  return texto.toLowerCase().split('').map((c) => mapa[c] ?? c).join().trim();
}

/// Pagina dedicada de atalho, ordem de Wesley em 2026-12-23: atalho
/// abaixo da busca abre tela nova empurrada, nunca folha nem troca
/// de vista na mesma tela. Titulo proprio, voltar padrao sempre
/// visivel, busca propria no topo e corpo montado por quem chama
/// ja filtrado pela busca. O callback atualizar remonta a pagina
/// depois de uma acao que muda o progresso na tela de origem, como
/// criar deck, excluir caderno ou voltar de uma sessao, sem perder
/// o texto buscado nem fechar a pagina.
class PaginaAtalhoPraticarEstudos extends StatefulWidget {
  const PaginaAtalhoPraticarEstudos({
    super.key,
    required this.titulo,
    required this.dicaBusca,
    required this.builder,
    this.chaveBusca,
    this.fundo = corFundo,
  });

  final String titulo;
  final String dicaBusca;
  final Key? chaveBusca;
  final Color fundo;
  final Widget Function(
    BuildContext context,
    String busca,
    VoidCallback atualizar,
  )
  builder;

  @override
  State<PaginaAtalhoPraticarEstudos> createState() =>
      _PaginaAtalhoPraticarEstudosState();
}

class _PaginaAtalhoPraticarEstudosState
    extends State<PaginaAtalhoPraticarEstudos> {
  final _buscaCtrl = TextEditingController();
  String _busca = '';

  @override
  void dispose() {
    _buscaCtrl.dispose();
    super.dispose();
  }

  void _atualizar() {
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: widget.fundo,
    appBar: AppBar(
      backgroundColor: widget.fundo,
      elevation: 0,
      leadingWidth: larguraLeadingBotaoVoltarEstudos,
      leading: leadingBotaoVoltarEstudos(
        onPressed: () => Navigator.of(context).maybePop(),
      ),
      title: Text(
        widget.titulo,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(
          fontSize: 17,
          fontWeight: FontWeight.w700,
          letterSpacing: 1.2,
        ),
      ),
      centerTitle: true,
      actions: const [SizedBox(width: larguraLeadingBotaoVoltarEstudos)],
    ),
    body: Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1100),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 8, 14, 12),
              child: BuscaPraticarEstudos(
                key: widget.chaveBusca,
                dica: widget.dicaBusca,
                controller: _buscaCtrl,
                mostrarLimpar: _busca.isNotEmpty,
                onLimpar: () => setState(() {
                  _buscaCtrl.clear();
                  _busca = '';
                }),
                onChanged: (v) => setState(() => _busca = v),
              ),
            ),
            Expanded(child: widget.builder(context, _busca, _atualizar)),
          ],
        ),
      ),
    ),
  );
}

/// Estado vazio das paginas dedicadas de atalho: mesmo card nas
/// quatro telas, servindo lista ainda sem item e busca sem
/// resultado, com o texto certo para cada caso vindo de quem chama.
class VazioAtalhoPraticarEstudos extends StatelessWidget {
  const VazioAtalhoPraticarEstudos({
    super.key,
    required this.texto,
    this.icone = Icons.search_off_outlined,
  });

  final String texto;
  final IconData icone;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
    decoration: BoxDecoration(
      color: corSuperficieLista,
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: corBordaLista),
    ),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icone, size: 40, color: corMutedTexto),
        const SizedBox(height: 12),
        Text(
          texto,
          textAlign: TextAlign.center,
          style: const TextStyle(color: corMutedTexto, height: 1.45),
        ),
      ],
    ),
  );
}

/// Respiro responsivo unico de Flashcards e Questoes, regra 557:
/// margem lateral cresce com a largura, secoes respiram mais que
/// blocos e blocos mais que itens, nada grudado nem solto demais.
/// Fonte ampliada aumenta a altura do deck para o texto nao cortar.
double margemPaginaPraticarEstudos(BuildContext context) {
  final largura = MediaQuery.sizeOf(context).width;
  if (largura >= 900) return 28;
  if (largura >= 600) return 22;
  return 16;
}

const respiroSecaoPraticarEstudos = 26.0;
const respiroBlocoPraticarEstudos = 16.0;
const respiroItemPraticarEstudos = 12.0;

double alturaDeckPraticarEstudos(BuildContext context) {
  final escala = MediaQuery.textScalerOf(context).scale(1);
  return (224 * escala.clamp(1.0, 1.45)).toDouble();
}

double larguraDeckPraticarEstudos(BuildContext context) {
  final largura = MediaQuery.sizeOf(context).width;
  if (largura >= 900) return 196;
  if (largura >= 600) return 180;
  return 168;
}

/// Acao do topo em 1 toque, Continuar e Revisao, mesmo desenho
/// em Flashcards azul e Questoes vermelho, regra 557.
class AcaoTopoPraticarEstudos extends StatelessWidget {
  const AcaoTopoPraticarEstudos({
    super.key,
    required this.icone,
    required this.titulo,
    required this.sub,
    required this.cor,
    required this.onTap,
  });
  final IconData icone;
  final String titulo;
  final String sub;
  final Color cor;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.circular(20),
    child: Container(
      constraints: const BoxConstraints(minHeight: 76),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: cor,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        children: [
          Icon(icone, color: Colors.white, size: 26),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  titulo,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 15,
                    height: 1.2,
                    fontWeight: FontWeight.w400,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  sub,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white70,
                    fontSize: 12,
                    height: 1.25,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

/// Tempo ate a meia-noite de Brasilia, regra 564: Brasil sem
/// horario de verao, Brasilia e UTC menos 3 o ano todo. O
/// desafio vira a meia-noite de Brasilia, nao a do aparelho.
Duration duracaoAteMeiaNoiteBrasilia(DateTime agoraUtc) {
  final utc = agoraUtc.toUtc();
  final brasilia = utc.subtract(const Duration(hours: 3));
  final proxima = DateTime.utc(
    brasilia.year,
    brasilia.month,
    brasilia.day + 1,
    3,
  );
  final falta = proxima.difference(utc);
  return falta.isNegative ? Duration.zero : falta;
}

String formatarContagemDesafio(Duration falta) {
  final h = falta.inHours.toString().padLeft(2, '0');
  final m = (falta.inMinutes % 60).toString().padLeft(2, '0');
  final seg = (falta.inSeconds % 60).toString().padLeft(2, '0');
  return '$h:$m:$seg';
}

/// Contagem regressiva viva ate o proximo desafio, regra 564.
class ContagemProximoDesafioEstudos extends StatefulWidget {
  const ContagemProximoDesafioEstudos({super.key});
  @override
  State<ContagemProximoDesafioEstudos> createState() =>
      _ContagemProximoDesafioState();
}

class _ContagemProximoDesafioState
    extends State<ContagemProximoDesafioEstudos> {
  AssinaturaRelogioEstudos? _timer;
  @override
  void initState() {
    super.initState();
    _timer = RelogioCompartilhadoEstudos.aCada(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final agoraUtc = DateTime.now().toUtc();
    final falta = duracaoAteMeiaNoiteBrasilia(agoraUtc);
    final proximaLocal = agoraUtc.add(falta).toLocal();
    final hh = proximaLocal.hour.toString().padLeft(2, '0');
    final mm = proximaLocal.minute.toString().padLeft(2, '0');
    final mesmoHorario = proximaLocal.hour == 0 && proximaLocal.minute == 0;
    return Text(
      mesmoHorario
          ? 'Próximo desafio em ${formatarContagemDesafio(falta)}, à meia-noite'
          : 'Próximo desafio em ${formatarContagemDesafio(falta)}, à meia-noite de Brasília, $hh:$mm no seu horário',
      key: const Key('desafio-proximo-contagem'),
      maxLines: 3,
      overflow: TextOverflow.ellipsis,
      style: const TextStyle(
        color: Colors.white70,
        fontSize: 12.5,
        height: 1.3,
      ),
    );
  }
}

/// Botao principal do desafio com reflexo discreto varrendo,
/// regra 564: maior parte da largura, Ver todos compacto ao
/// lado na mesma linha. Reduzir movimento para o reflexo.
class BotaoDesafioReflexoEstudos extends StatefulWidget {
  const BotaoDesafioReflexoEstudos({
    super.key,
    required this.rotulo,
    required this.fundo,
    required this.texto,
    required this.onPressed,
    this.chaveBotao,
    this.alturaMinima = 48,
  });
  final String rotulo;
  final Color fundo;
  final Color texto;
  final VoidCallback? onPressed;
  final Key? chaveBotao;
  final double alturaMinima;
  @override
  State<BotaoDesafioReflexoEstudos> createState() =>
      _BotaoDesafioReflexoState();
}

class _BotaoDesafioReflexoState extends State<BotaoDesafioReflexoEstudos>
    with SingleTickerProviderStateMixin {
  late final AnimationController _reflexo = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2400),
  );
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _reflexo.stop();
      _reflexo.value = 0;
    } else if (!_reflexo.isAnimating) {
      _reflexo.repeat();
    }
  }

  @override
  void dispose() {
    _reflexo.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final parado = MediaQuery.disableAnimationsOf(context);
    return ClipRRect(
      borderRadius: BorderRadius.circular(14),
      child: Stack(
        children: [
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              key: widget.chaveBotao,
              onPressed: widget.onPressed,
              style: FilledButton.styleFrom(
                backgroundColor: widget.fundo,
                foregroundColor: widget.texto,
                minimumSize: Size.fromHeight(widget.alturaMinima),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
                textStyle: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w400,
                ),
              ),
              icon: const Icon(Icons.play_arrow_rounded, size: 20),
              // Regra 567: rotulo nunca abrevia com reticencias,
              // encolhe a fonte para caber inteiro.
              label: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(widget.rotulo, maxLines: 1, softWrap: false),
              ),
            ),
          ),
          if (!parado)
            Positioned.fill(
              child: IgnorePointer(
                child: AnimatedBuilder(
                  animation: _reflexo,
                  builder: (context, _) {
                    final x = -1.4 + _reflexo.value * 2.8;
                    return DecoratedBox(
                      key: const Key('desafio-botao-reflexo'),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment(x - .35, 0),
                          end: Alignment(x + .35, 0),
                          colors: [
                            Colors.white.withValues(alpha: 0),
                            Colors.white.withValues(alpha: .26),
                            Colors.white.withValues(alpha: 0),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Desafio feito, regra 564: o card grande some e fica so
/// esta faixa compacta com selo Feito, pontuacao, contagem
/// ate a meia-noite de Brasilia e Ver todos acessivel.
class CardDesafioFeitoCompactoEstudos extends StatelessWidget {
  const CardDesafioFeitoCompactoEstudos({
    super.key,
    required this.cor,
    required this.pontos,
    this.onVerTodos,
    this.chaveVerTodos,
    this.decoration,
    this.sequencia,
  });
  final Color cor;
  final int pontos;
  final SequenciaDesafioEstudos? sequencia;
  final VoidCallback? onVerTodos;
  final Key? chaveVerTodos;
  final BoxDecoration? decoration;
  @override
  Widget build(BuildContext context) {
    return Container(
      key: const Key('desafio-feito-compacto'),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration:
          decoration ??
          BoxDecoration(
            gradient: LinearGradient(
              colors: [cor.withValues(alpha: .92), cor.withValues(alpha: .55)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(16),
          ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: const Color(0xFF16A34A),
              borderRadius: BorderRadius.circular(99),
            ),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.check_rounded, color: Colors.white, size: 13),
                SizedBox(width: 3),
                Text(
                  'Feito',
                  style: TextStyle(color: Colors.white, fontSize: 11),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Desafio de hoje feito · $pontos pts',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 13.5,
                    fontWeight: FontWeight.w400,
                  ),
                ),
                const ContagemProximoDesafioEstudos(),
                if (sequencia != null)
                  Text(
                    sequencia!.atual == 1
                        ? '1 dia seguido · recorde ${sequencia!.recorde}'
                        : '${sequencia!.atual} dias seguidos · recorde ${sequencia!.recorde}',
                    key: const Key('desafio-feito-sequencia'),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white70,
                      fontSize: 11.5,
                    ),
                  ),
              ],
            ),
          ),
          if (onVerTodos != null)
            TextButton(
              key: chaveVerTodos,
              onPressed: onVerTodos,
              style: TextButton.styleFrom(
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 8),
                minimumSize: const Size(0, 48),
                tapTargetSize: MaterialTapTargetSize.padded,
              ),
              child: const Text('Ver todos'),
            ),
        ],
      ),
    );
  }
}

/// Desafio diario centralizado, regras 567 e 573: so o
/// card do dia aparece, laterais vazias discretas sem conteudo
/// de ontem ou amanha. Altura cresce com fonte ampliada e em
/// tela estreita para sequencia, semana e botao nao estourarem.
class CarrosselDesafioDiarioEstudos extends StatelessWidget {
  const CarrosselDesafioDiarioEstudos({
    super.key,
    required this.cor,
    required this.hoje,
    required this.alturaBase,
    required this.child,
    this.decorationVizinho,
  });
  final Color cor;
  final DateTime hoje;
  final double alturaBase;
  final Widget child;
  final BoxDecoration? decorationVizinho;

  Widget _lateralVazia(Key chave) => Container(
    key: chave,
    width: 6,
    decoration: BoxDecoration(
      color: cor.withValues(alpha: .20),
      borderRadius: BorderRadius.circular(99),
      border: Border.all(color: cor.withValues(alpha: .28)),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final fatorFonte = (MediaQuery.textScalerOf(context).scale(14) / 14).clamp(
      1.0,
      1.6,
    );
    return LayoutBuilder(
      builder: (context, limites) {
        final estreita = limites.maxWidth < 360;
        final altura =
            alturaBase * (1 + (fatorFonte - 1) * .78) + (estreita ? 10 : 0);
        return SizedBox(
          key: const Key('desafio-carrossel'),
          height: altura,
          child: Stack(
            children: [
              Positioned(
                left: 0,
                top: 18,
                bottom: 18,
                child: _lateralVazia(
                  const Key('desafio-lateral-esquerda-vazia'),
                ),
              ),
              Positioned(
                right: 0,
                top: 18,
                bottom: 18,
                child: _lateralVazia(
                  const Key('desafio-lateral-direita-vazia'),
                ),
              ),
              Positioned.fill(
                left: 12,
                right: 12,
                child: KeyedSubtree(
                  key: const Key('desafio-carrossel-hoje'),
                  child: child,
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// Sequencia do desafio diario, regra 571: dias seguidos
/// feitos, recorde, semana e quebra. Nao fazer no dia perde:
/// hoje pendente com sequencia viva fica em risco ate meia-noite,
/// passou um dia sem fazer a sequencia zera e mostra que quebrou.
class SequenciaDesafioEstudos {
  const SequenciaDesafioEstudos({
    required this.atual,
    required this.recorde,
    required this.hojeFeito,
    required this.quebrou,
    required this.semana,
  });
  final int atual;
  final int recorde;
  final bool hojeFeito;
  final bool quebrou;

  /// Segunda a domingo da semana atual, true dia feito.
  final List<bool> semana;
  bool get emRisco => atual > 0 && !hojeFeito;
  String get aviso => hojeFeito
      ? 'Sequência mantida hoje'
      : emRisco
      ? 'Faça hoje até meia-noite para não quebrar'
      : quebrou
      ? 'Sequência quebrou, recomece hoje'
      : 'Comece hoje sua sequência';
}

SequenciaDesafioEstudos calcularSequenciaDesafioEstudos(
  Set<DateTime> diasFeitos,
  DateTime hoje,
) {
  DateTime soDia(DateTime d) => DateTime(d.year, d.month, d.day);
  final dias = diasFeitos.map(soDia).toSet();
  final diaHoje = soDia(hoje);
  final hojeFeito = dias.contains(diaHoje);
  var cursor = hojeFeito ? diaHoje : diaHoje.subtract(const Duration(days: 1));
  var atual = 0;
  while (dias.contains(cursor)) {
    atual++;
    cursor = cursor.subtract(const Duration(days: 1));
  }
  var recorde = 0;
  var corrida = 0;
  final ordenados = dias.toList()..sort();
  DateTime? anterior;
  for (final dia in ordenados) {
    corrida = anterior != null && dia.difference(anterior).inDays == 1
        ? corrida + 1
        : 1;
    if (corrida > recorde) recorde = corrida;
    anterior = dia;
  }
  final quebrou = atual == 0 && recorde > 0;
  final segunda = diaHoje.subtract(Duration(days: diaHoje.weekday - 1));
  final semana = [
    for (var i = 0; i < 7; i++) dias.contains(segunda.add(Duration(days: i))),
  ];
  return SequenciaDesafioEstudos(
    atual: atual,
    recorde: recorde,
    hojeFeito: hojeFeito,
    quebrou: quebrou,
    semana: semana,
  );
}

/// Faixa da sequencia no card do desafio: chama, dias seguidos,
/// recorde, bolinhas da semana e aviso de risco ou quebra.
class FaixaSequenciaDesafioEstudos extends StatelessWidget {
  const FaixaSequenciaDesafioEstudos({
    super.key,
    required this.sequencia,
    this.corTexto = Colors.white,
  });
  final SequenciaDesafioEstudos sequencia;
  final Color corTexto;
  @override
  Widget build(BuildContext context) {
    const letras = ['S', 'T', 'Q', 'Q', 'S', 'S', 'D'];
    final s = sequencia;
    return LayoutBuilder(
      builder: (context, limites) {
        final compacta = limites.maxWidth < 330;
        final bolinha = limites.maxWidth < 200 ? 11.0 : compacta ? 13.0 : 15.0;
        return Column(
          key: const Key('desafio-sequencia'),
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.local_fire_department_rounded,
                  size: 15,
                  color: s.atual > 0
                      ? const Color(0xFFFBBF24)
                      : corTexto.withValues(alpha: .5),
                ),
                const SizedBox(width: 5),
                Expanded(
                  child: Text(
                    s.atual == 1
                        ? '1 dia seguido · recorde ${s.recorde}'
                        : '${s.atual} dias seguidos · recorde ${s.recorde}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: corTexto,
                      fontSize: compacta ? 11 : 11.5,
                    ),
                  ),
                ),
                for (var i = 0; i < 7; i++) ...[
                  Container(
                    width: bolinha,
                    height: bolinha,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: s.semana[i]
                          ? const Color(0xFF16A34A)
                          : corTexto.withValues(alpha: .16),
                    ),
                    child: Text(
                      letras[i],
                      style: TextStyle(
                        color: corTexto.withValues(alpha: .9),
                        fontSize: 9,
                      ),
                    ),
                  ),
                  if (i < 6)
                    SizedBox(width: limites.maxWidth < 200 ? 1 : compacta ? 2 : 3),
                ],
              ],
            ),
            const SizedBox(height: 2),
            Text(
              s.aviso,
              key: const Key('desafio-sequencia-aviso'),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: s.emRisco
                    ? const Color(0xFFFDE68A)
                    : corTexto.withValues(alpha: .75),
                fontSize: 11,
                height: 1.2,
              ),
            ),
          ],
        );
      },
    );
  }
}

/// Desafio de hoje, regra 558: substitui Continuar e Revisao
/// duplicada do topo de Flashcards e Questoes. Data grande na
/// esquerda, meta do dia, progresso real, selo Pendente ou Feito,
/// pontuacao e botao unico para comecar a sessao real.
class DesafioHojePraticarEstudos extends StatelessWidget {
  const DesafioHojePraticarEstudos({
    super.key,
    required this.cor,
    required this.meta,
    required this.feitoHoje,
    required this.unidade,
    required this.onComecar,
    this.onVerTodos,
    this.carregando = false,
    this.sequencia,
  });
  final Color cor;
  final int meta;
  final int feitoHoje;
  final String unidade;
  final VoidCallback? onComecar;
  final VoidCallback? onVerTodos;
  final bool carregando;
  final SequenciaDesafioEstudos? sequencia;

  @override
  Widget build(BuildContext context) {
    final agora = DateTime.now();
    const meses = [
      'jan',
      'fev',
      'mar',
      'abr',
      'mai',
      'jun',
      'jul',
      'ago',
      'set',
      'out',
      'nov',
      'dez',
    ];
    const semanas = [
      'segunda',
      'terça',
      'quarta',
      'quinta',
      'sexta',
      'sábado',
      'domingo',
    ];
    final metaSegura = meta <= 0 ? 20 : meta;
    final feito = feitoHoje.clamp(0, 9999);
    final concluido = feito >= metaSegura;
    final pontos = feito * 10 + (concluido ? 50 : 0);
    if (concluido) {
      return CarrosselDesafioDiarioEstudos(
        cor: cor,
        hoje: agora,
        alturaBase: 126,
        child: Align(
          alignment: Alignment.center,
          child: CardDesafioFeitoCompactoEstudos(
            cor: cor,
            pontos: pontos,
            onVerTodos: onVerTodos,
            sequencia: sequencia,
          ),
        ),
      );
    }
    return CarrosselDesafioDiarioEstudos(
      cor: cor,
      hoje: agora,
      alturaBase: sequencia == null ? 178 : 216,
      child: Container(
        padding: EdgeInsets.all(
          MediaQuery.sizeOf(context).width < 360 ? 11 : 14,
        ),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [cor.withValues(alpha: .92), cor.withValues(alpha: .55)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: cor.withValues(alpha: .35),
              blurRadius: 18,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 64,
              child: Column(
              children: [
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                  '${agora.day}',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 36,
                    height: 1,
                    fontWeight: FontWeight.w600,
                  ),
                  ),
                ),
                const SizedBox(height: 2),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    '${meses[agora.month - 1]} · ${semanas[agora.weekday - 1]}',
                    maxLines: 1,
                    softWrap: false,
                    style:
                        const TextStyle(color: Colors.white70, fontSize: 11),
                  ),
                ),
                const SizedBox(height: 5),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: concluido ? const Color(0xFF16A34A) : Colors.black26,
                    borderRadius: BorderRadius.circular(99),
                  ),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      concluido ? 'Feito' : 'Pendente',
                      maxLines: 1,
                      softWrap: false,
                      style:
                          const TextStyle(color: Colors.white, fontSize: 11),
                    ),
                  ),
                ),
              ],
              ),
            ),
            SizedBox(width: MediaQuery.sizeOf(context).width < 360 ? 9 : 13),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(
                        Icons.local_fire_department_rounded,
                        color: Colors.white,
                        size: 18,
                      ),
                      const SizedBox(width: 6),
                      const Expanded(
                        child: Text(
                          'Desafio de hoje',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.w400,
                          ),
                        ),
                      ),
                      Flexible(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            '$pontos pts',
                            maxLines: 1,
                            softWrap: false,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '$feito de $metaSegura $unidade hoje',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white70,
                      fontSize: 12.5,
                    ),
                  ),
                  const SizedBox(height: 7),
                  LinearProgressIndicator(
                    value: (feito / metaSegura).clamp(0.0, 1.0).toDouble(),
                    minHeight: 6,
                    color: Colors.white,
                    backgroundColor: Colors.white24,
                    borderRadius: BorderRadius.circular(99),
                  ),
                  if (sequencia != null) ...[
                    const SizedBox(height: 7),
                    FaixaSequenciaDesafioEstudos(sequencia: sequencia!),
                  ],
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        flex: 2,
                        child: BotaoDesafioReflexoEstudos(
                          alturaMinima: 44,
                          rotulo: feito == 0
                              ? 'Fazer desafio'
                              : 'Continuar desafio',
                          fundo: Colors.white,
                          texto: cor,
                          onPressed: carregando ? null : onComecar,
                        ),
                      ),
                      if (onVerTodos != null) ...[
                        const SizedBox(width: 4),
                        Flexible(
                          child: TextButton(
                            onPressed: onVerTodos,
                            style: TextButton.styleFrom(
                              foregroundColor: Colors.white,
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 8),
                              minimumSize: const Size(0, 48),
                              tapTargetSize: MaterialTapTargetSize.padded,
                            ),
                            child: const FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                'Ver todos',
                                maxLines: 1,
                                softWrap: false,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Deck de categoria do carrossel, regra 557: so categoria no
/// carrossel inicial, Codigo Penal e outras leis especificas
/// ficam na tela de escolha que o toque abre. Barra de
/// porcentagem no meio, contagem real e acao nomeada.
/// Leis mais cobradas, regra 571, ordem de Wesley em
/// 2026-12-23 pelo print Leis em lista com nome abreviado.
/// Criterio nomeado: ordem pela incidencia de questoes no
/// banco Estudos em 2026-12-23 por area correspondente a lei
/// principal, Civil 5.981, Constitucional 5.840, Processual
/// Civil 5.710, Tributario 4.269, Administrativo 4.159,
/// Processual Penal 3.611, Trabalho 2.765, Empresarial 2.173,
/// Penal 1.898, Previdenciario 1.753, Financeiro 1.487,
/// Direitos Humanos 1.010, Ambiental 902, Consumidor 760,
/// Etica Profissional 582, Eleitoral 564, ECA 453, Transito
/// 450 e Notarial 448, de 63.177 questoes ativas, e depois
/// relevancia conhecida de OAB e concurso. Lei fora da ordem
/// entra depois em ordem alfabetica pelo nome completo, nada
/// some da lista. Nome completo sempre, nunca abreviatura do
/// banco tipo Abuso Aut. ou Acao Pop.
// Descricao de uma linha so, regra 580: texto curto que cabe
// inteiro sem reticencias, criterio completo no AGENTS.md.
const criterioLeisMaisCobradasEstudos = 'Mais cobradas em OAB e concurso.';

const nomesCompletosLeisEstudos = <String, String>{
  'ca': 'Código de Águas',
  'cadh': 'Convenção Americana de Direitos Humanos',
  'cba': 'Código Brasileiro de Aeronáutica',
  'cbt': 'Código Brasileiro de Telecomunicações',
  'cc': 'Código Civil',
  'ccaca': 'Código de Caça',
  'ccom': 'Código Comercial',
  'cdc': 'Código de Defesa do Consumidor',
  'cdm': 'Código de Minas',
  'cdus': 'Código de Defesa do Usuário do Serviço Público',
  'ce': 'Código Eleitoral',
  'cf': 'Constituição Federal de 1988',
  'cflorestal': 'Código Florestal',
  'clt': 'Consolidação das Leis do Trabalho',
  'codigo-etica-oab-1995': 'Código de Ética e Disciplina da OAB de 1995',
  'codigo-etica-oab-2015': 'Código de Ética e Disciplina da OAB de 2015',
  'complementar': 'Lei de Previdência Complementar',
  'constituicao-1824': 'Constituição Imperial de 1824',
  'constituicao-1891': 'Constituição de 1891',
  'constituicao-1934': 'Constituição de 1934',
  'constituicao-1937': 'Constituição de 1937',
  'constituicao-1946': 'Constituição de 1946',
  'constituicao-1967': 'Constituição de 1967',
  'constituicao-1969':
      'Constituição de 1967 com a Emenda Constitucional 1 de 1969',
  'convencao-belem-para': 'Convenção de Belém do Pará',
  'convencao-cedaw-mulher':
      'Convenção sobre a Eliminação da Discriminação contra a Mulher',
  'convencao-cerd-racial':
      'Convenção sobre a Eliminação da Discriminação Racial',
  'convencao-contra-tortura': 'Convenção contra a Tortura',
  'convencao-direitos-crianca': 'Convenção sobre os Direitos da Criança',
  'convencao-refugiados-1951':
      'Convenção sobre o Estatuto dos Refugiados de 1951',
  'convencao-viena-tratados': 'Convenção de Viena sobre o Direito dos Tratados',
  'cp': 'Código Penal',
  'cpc': 'Código de Processo Civil',
  'cpesca': 'Código de Pesca',
  'cpi': 'Código de Propriedade Industrial',
  'cpm': 'Código Penal Militar',
  'cpp': 'Código de Processo Penal',
  'cppm': 'Código de Processo Penal Militar',
  'ctb': 'Código de Trânsito Brasileiro',
  'ctn': 'Código Tributário Nacional',
  'declaracao-universal-direitos-humanos':
      'Declaração Universal dos Direitos Humanos',
  'decreto-ecommerce': 'Decreto do Comércio Eletrônico',
  'decreto-etica': 'Decreto de Ética do Servidor Público',
  'decreto-marco-civil': 'Decreto Regulamentador do Marco Civil da Internet',
  'decreto-migracao': 'Decreto Regulamentador da Lei de Migração',
  'decreto-previdencia': 'Decreto Regulamentador da Previdência Social',
  'ec-reforma-previdencia': 'Emenda Constitucional 103, Reforma da Previdência',
  'emus': 'Estatuto de Museus',
  'estatuto-cancer': 'Estatuto da Pessoa com Câncer',
  'estatuto-cidade': 'Estatuto da Cidade',
  'estatuto-desarmamento': 'Estatuto do Desarmamento',
  'estatuto-desporto': 'Lei Geral do Esporte',
  'estatuto-eca': 'Estatuto da Criança e do Adolescente',
  'estatuto-idoso': 'Estatuto da Pessoa Idosa',
  'estatuto-igualdade-racial': 'Estatuto da Igualdade Racial',
  'estatuto-indio': 'Estatuto do Índio',
  'estatuto-juventude': 'Estatuto da Juventude',
  'estatuto-metropole': 'Estatuto da Metrópole',
  'estatuto-migracao': 'Lei de Migração',
  'estatuto-militares': 'Estatuto dos Militares',
  'estatuto-oab': 'Estatuto da Advocacia e da OAB',
  'estatuto-pessoa-deficiencia': 'Estatuto da Pessoa com Deficiência',
  'estatuto-refugiado': 'Estatuto do Refugiado',
  'estatuto-roma': 'Estatuto de Roma',
  'estatuto-terra': 'Estatuto da Terra',
  'estatuto-torcedor': 'Estatuto de Defesa do Torcedor',
  'lalim': 'Lei de Alimentos',
  'lalp': 'Lei de Alienação Parental',
  'lbio': 'Lei de Biossegurança',
  'lc-domestico': 'Lei Complementar do Empregado Doméstico',
  'lc-inelegibilidades': 'Lei Complementar das Inelegibilidades',
  'lc-iss': 'Lei Complementar do Imposto sobre Serviços',
  'lc-kandir': 'Lei Kandir',
  'lc-loman': 'Lei Orgânica da Magistratura Nacional',
  'lc-previdencia-publica':
      'Lei Complementar 108, Previdência Complementar Pública',
  'lc-simples-nacional': 'Lei Complementar do Simples Nacional',
  'lcade': 'Lei de Defesa da Concorrência',
  'lci': 'Lei de Crimes Informáticos',
  'lda': 'Lei de Direitos Autorais',
  'ldb': 'Lei de Diretrizes e Bases da Educação',
  'lei-abuso-autoridade': 'Lei de Abuso de Autoridade',
  'lei-acao-civil-publica': 'Lei da Ação Civil Pública',
  'lei-acao-popular': 'Lei da Ação Popular',
  'lei-acesso-informacao': 'Lei de Acesso à Informação',
  'lei-adi-adc': 'Lei da Ação Direta de Inconstitucionalidade e da Ação Declaratória de Constitucionalidade',
  'lei-adpf': 'Lei da Arguição de Descumprimento de Preceito Fundamental',
  'lei-anticorrupcao': 'Lei Anticorrupção',
  'lei-antiterrorismo': 'Lei Antiterrorismo',
  'lei-arbitragem': 'Lei de Arbitragem',
  'lei-beneficios': 'Lei de Benefícios da Previdência Social',
  'lei-concessoes': 'Lei de Concessões e Permissões',
  'lei-contravencoes': 'Lei de Contravenções Penais',
  'lei-crimes-ambientais': 'Lei de Crimes Ambientais',
  'lei-crimes-democraticos':
      'Lei de Crimes contra o Estado Democrático de Direito',
  'lei-crimes-financeiro': 'Lei de Crimes contra o Sistema Financeiro Nacional',
  'lei-crimes-hediondos': 'Lei de Crimes Hediondos',
  'lei-crimes-responsabilidade': 'Lei de Crimes de Responsabilidade',
  'lei-crimes-transnacionais': 'Lei de Crimes Transnacionais',
  'lei-crimes-tributario': 'Lei de Crimes Tributários',
  'lei-custeio': 'Lei de Custeio da Previdência Social',
  'lei-defensoria': 'Lei Orgânica da Defensoria Pública',
  'lei-desapropriacao': 'Lei de Desapropriação',
  'lei-drogas': 'Lei de Drogas',
  'lei-escuta-protegida': 'Lei da Escuta Protegida',
  'lei-estatais': 'Lei das Estatais',
  'lei-execucao-fiscal': 'Lei de Execução Fiscal',
  'lei-falencia': 'Lei de Falências e Recuperação de Empresas',
  'lei-feminicidio': 'Lei do Feminicídio',
  'lei-ficha-limpa': 'Lei da Ficha Limpa',
  'lei-governo-digital': 'Lei do Governo Digital',
  'lei-greve': 'Lei de Greve',
  'lei-habeas-data': 'Lei do Habeas Data',
  'lei-henry-borel': 'Lei Henry Borel',
  'lei-identificacao-criminal': 'Lei de Identificação Criminal',
  'lei-improbidade': 'Lei de Improbidade Administrativa',
  'lei-inquilinato': 'Lei do Inquilinato',
  'lei-interceptacao-telefonica': 'Lei de Interceptação Telefônica',
  'lei-inventario-extrajudicial': 'Lei do Inventário Extrajudicial',
  'lei-juizados-fazenda': 'Lei dos Juizados Especiais da Fazenda Pública',
  'lei-juizados-federais': 'Lei dos Juizados Especiais Federais',
  'lei-lavagem-dinheiro': 'Lei de Lavagem de Dinheiro',
  'lei-legislacao-tributaria': 'Lei da Legislação Tributária',
  'lei-lep': 'Lei de Execução Penal',
  'lei-lgpd': 'Lei Geral de Proteção de Dados',
  'lei-licitacoes': 'Nova Lei de Licitações e Contratos',
  'lei-lindb': 'Lei de Introdução às Normas do Direito Brasileiro',
  'lei-lrf': 'Lei de Responsabilidade Fiscal',
  'lei-mandado-seguranca': 'Lei do Mandado de Segurança',
  'lei-marco-civil': 'Marco Civil da Internet',
  'lei-maria-penha': 'Lei Maria da Penha',
  'lei-mata-atlantica': 'Lei da Mata Atlântica',
  'lei-mediacao': 'Lei de Mediação',
  'lei-meio-ambiente': 'Lei da Política Nacional do Meio Ambiente',
  'lei-mpu': 'Lei Orgânica do Ministério Público da União',
  'lei-organizacoes-criminosas': 'Lei de Organizações Criminosas',
  'lei-os': 'Lei das Organizações Sociais',
  'lei-oscip': 'Lei das Organizações da Sociedade Civil de Interesse Público',
  'lei-pacote-anticrime': 'Lei do Pacote Anticrime',
  'lei-ppp': 'Lei das Parcerias Público-Privadas',
  'lei-prisao-temporaria': 'Lei de Prisão Temporária',
  'lei-processo-administrativo': 'Lei de Processo Administrativo Federal',
  'lei-processos-originarios':
      'Lei 8.038 de 1990, Processos Originários nos Tribunais Superiores',
  'lei-recursos-hidricos': 'Lei de Recursos Hídricos',
  'lei-registros-publicos': 'Lei de Registros Públicos',
  'lei-residuos-solidos': 'Lei de Resíduos Sólidos',
  'lei-sa': 'Lei das Sociedades por Ações',
  'lei-servidor': 'Lei do Servidor Público Federal',
  'lei-sinase': 'Lei do Sistema Nacional de Atendimento Socioeducativo',
  'lei-snuc': 'Lei do Sistema Nacional de Unidades de Conservação',
  'lei-superendividamento': 'Lei do Superendividamento',
  'lei-tortura': 'Lei de Tortura',
  'lei-trabalho-rural': 'Lei do Trabalho Rural',
  'lei-trabalho-temporario': 'Lei do Trabalho Temporário',
  'lele': 'Lei das Eleições',
  'lje': 'Lei dos Juizados Especiais',
  'lle': 'Lei de Liberdade Econômica',
  'lmi': 'Lei do Mandado de Injunção',
  'lmls': 'Marco Legal das Startups e do Empreendedorismo Inovador',
  'loas': 'Lei Orgânica da Assistência Social',
  'lomp': 'Lei Orgânica do Ministério Público',
  'lotcu': 'Lei Orgânica do Tribunal de Contas da União',
  'lpp': 'Lei dos Partidos Políticos',
  'lpsu': 'Lei de Parcelamento do Solo Urbano',
  'lpt': 'Lei de Proteção a Vítimas e Testemunhas',
  'lrac': 'Lei de Racismo',
  'lrt': 'Lei de Reforma Tributária',
  'lsus': 'Lei Orgânica do Sistema Único de Saúde',
  'pidcp': 'Pacto Internacional dos Direitos Civis e Políticos',
  'provimento-112-2006-oab': 'Provimento 112 de 2006 da OAB',
  'provimento-144-2011-oab': 'Provimento 144 de 2011 da OAB',
  'provimento-188-2018-oab': 'Provimento 188 de 2018 da OAB',
  'provimento-205-2021-oab': 'Provimento 205 de 2021 da OAB',
  'regulamento-geral-oab': 'Regulamento Geral da OAB',
  'resolucao-01-2011-oab': 'Resolução 1 de 2011 da OAB',
  'resolucao-02-2015-oab': 'Resolução 2 de 2015 da OAB',
};

const ordemLeisMaisCobradasEstudos = <String>[
  'cf',
  'cc',
  'cpc',
  'ctn',
  'lei-servidor',
  'cpp',
  'clt',
  'lei-sa',
  'cp',
  'lei-beneficios',
  'lei-lrf',
  'cadh',
  'lei-meio-ambiente',
  'cdc',
  'estatuto-oab',
  'ce',
  'estatuto-eca',
  'ctb',
  'lei-registros-publicos',
  'codigo-etica-oab-2015',
  'lei-licitacoes',
  'lei-improbidade',
  'lei-lindb',
  'lei-maria-penha',
  'lei-drogas',
  'lei-lep',
  'estatuto-idoso',
  'estatuto-pessoa-deficiencia',
  'lei-lgpd',
  'lei-falencia',
  'lei-juizados-federais',
  'lje',
  'lei-mandado-seguranca',
  'lei-acao-civil-publica',
  'lei-acao-popular',
  'lei-acesso-informacao',
  'lei-adi-adc',
  'lei-adpf',
  'lei-processo-administrativo',
  'lei-lavagem-dinheiro',
  'lei-organizacoes-criminosas',
  'lei-crimes-hediondos',
  'lei-abuso-autoridade',
  'lei-tortura',
  'lrac',
  'estatuto-desarmamento',
  'lei-interceptacao-telefonica',
  'lei-prisao-temporaria',
  'lei-contravencoes',
  'lei-crimes-ambientais',
  'lei-crimes-tributario',
  'lei-execucao-fiscal',
  'lei-custeio',
  'loas',
  'lei-inquilinato',
  'lei-arbitragem',
  'lei-mediacao',
  'lei-anticorrupcao',
  'lei-estatais',
  'lei-concessoes',
  'lei-ppp',
  'lei-desapropriacao',
  'estatuto-cidade',
  'cflorestal',
  'lei-residuos-solidos',
  'lei-recursos-hidricos',
  'cpi',
  'lei-crimes-financeiro',
  'lc-simples-nacional',
  'lei-legislacao-tributaria',
  'lc-iss',
  'lc-kandir',
  'lei-crimes-responsabilidade',
  'lc-loman',
  'lomp',
  'lei-mpu',
  'lei-defensoria',
  'lotcu',
  'estatuto-militares',
  'cpm',
  'cppm',
  'estatuto-igualdade-racial',
  'estatuto-juventude',
  'estatuto-migracao',
  'estatuto-terra',
  'estatuto-indio',
  'estatuto-refugiado',
  'lei-antiterrorismo',
  'lei-crimes-democraticos',
  'lei-pacote-anticrime',
  'lei-feminicidio',
  'lei-henry-borel',
  'lei-escuta-protegida',
  'lei-sinase',
  'ldb',
  'lsus',
  'lei-governo-digital',
  'lei-marco-civil',
  'lei-superendividamento',
  'lalim',
  'lalp',
  'lda',
  'lcade',
  'regulamento-geral-oab',
];

String _slugLeiLimpoEstudos(String slug) =>
    slug.startsWith('lei:') ? slug.substring(4) : slug;

/// Nome completo da lei pelo slug, regra 571. Sem mapa, vale
/// o nome que veio do banco, nunca inventado.
String nomeCompletoLeiEstudos(String slug, String nomeBanco) =>
    nomesCompletosLeisEstudos[_slugLeiLimpoEstudos(slug)] ?? nomeBanco;

/// Posicao no ranking, 1 e a mais cobrada. Fora da ordem
/// nomeada fica depois de todas as nomeadas.
int posicaoLeiMaisCobradaEstudos(String slug) {
  final i = ordemLeisMaisCobradasEstudos.indexOf(_slugLeiLimpoEstudos(slug));
  return i < 0 ? ordemLeisMaisCobradasEstudos.length + 1 : i + 1;
}

/// Comparador do ranking: posicao primeiro, nome completo
/// alfabetico depois, para nenhuma lei sumir da lista.
int compararLeisMaisCobradasEstudos(
  String slugA,
  String nomeA,
  String slugB,
  String nomeB,
) {
  final c = posicaoLeiMaisCobradaEstudos(slugA)
      .compareTo(posicaoLeiMaisCobradaEstudos(slugB));
  if (c != 0) return c;
  return normalizarTextoBuscaEstudos(nomeCompletoLeiEstudos(slugA, nomeA))
      .compareTo(
        normalizarTextoBuscaEstudos(nomeCompletoLeiEstudos(slugB, nomeB)),
      );
}

class DeckCategoriaPraticarEstudos extends StatelessWidget {
  const DeckCategoriaPraticarEstudos({
    super.key,
    required this.titulo,
    required this.sub,
    required this.fracao,
    required this.cores,
    required this.icone,
    required this.rotuloAcao,
    required this.onTap,
    this.detalhe,
  });
  final String titulo;
  final String sub;
  final String? detalhe;
  final double fracao;
  final List<Color> cores;
  final IconData icone;
  final String rotuloAcao;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(right: respiroItemPraticarEstudos),
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        width: larguraDeckPraticarEstudos(context),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: cores,
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icone, color: Colors.white, size: 28),
            const SizedBox(height: 12),
            Text(
              titulo,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 16,
                height: 1.2,
                fontWeight: FontWeight.w400,
              ),
            ),
            const SizedBox(height: 5),
            Text(
              sub,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Colors.white70,
                fontSize: 12,
                height: 1.3,
              ),
            ),
            const Spacer(),
            Row(
              children: [
                Expanded(
                  child: LinearProgressIndicator(
                    value: fracao.clamp(0.0, 1.0).toDouble(),
                    minHeight: 7,
                    color: Colors.white,
                    backgroundColor: Colors.white24,
                    borderRadius: BorderRadius.circular(99),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  '${(fracao.clamp(0.0, 1.0) * 100).round()}%',
                  style: const TextStyle(color: Colors.white, fontSize: 12),
                ),
              ],
            ),
            if (detalhe != null) ...[
              const SizedBox(height: 6),
              Text(
                detalhe!,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: Colors.white70, fontSize: 11),
              ),
            ],
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: Text(
                    rotuloAcao,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 13,
                      fontWeight: FontWeight.w400,
                    ),
                  ),
                ),
                const Icon(
                  Icons.chevron_right,
                  color: Colors.white70,
                  size: 18,
                ),
              ],
            ),
          ],
        ),
      ),
    ),
  );
}

/// Desempenho com graficos, regra 561: componente unico de
/// Questoes, Flashcards e Licoes. Cards de metrica sem altura
/// fixa, largura calculada e texto que encolhe, para nunca
/// repetir o overflow de 5.5 pixels da grade antiga.
class MetricaDesempenhoEstudos {
  const MetricaDesempenhoEstudos(this.rotulo, this.valor, this.icone);
  final String rotulo;
  final String valor;
  final IconData icone;
}

class BarraDesempenhoEstudos {
  const BarraDesempenhoEstudos(this.rotulo, this.fracao, this.detalhe);
  final String rotulo;
  final double fracao;
  final String detalhe;
}

class DesempenhoGraficosEstudos extends StatefulWidget {
  const DesempenhoGraficosEstudos({
    super.key,
    required this.cor,
    required this.pct,
    required this.resumo,
    required this.metricas,
    required this.evolucao,
    required this.rotuloEvolucao,
    required this.barras,
    required this.tituloBarras,
    this.certoRotulo,
    this.certo = 0,
    this.erradoRotulo,
    this.errado = 0,
    this.metaHojeFeito,
    this.metaHojeTotal,
    this.metaHojeRotulo,
    this.vazioBarras = 'Sem dados ainda para mostrar aqui.',
  });
  final Color cor;
  final int pct;
  final String resumo;
  final List<MetricaDesempenhoEstudos> metricas;
  final List<int> evolucao;
  final String rotuloEvolucao;
  final List<BarraDesempenhoEstudos> barras;
  final String tituloBarras;
  final String? certoRotulo;
  final int certo;
  final String? erradoRotulo;
  final int errado;
  final int? metaHojeFeito;
  final int? metaHojeTotal;
  final String? metaHojeRotulo;
  final String vazioBarras;
  @override
  State<DesempenhoGraficosEstudos> createState() =>
      _DesempenhoGraficosEstudosState();
}

class _DesempenhoGraficosEstudosState extends State<DesempenhoGraficosEstudos> {
  int _dias = 7;
  // Regra 638: lista primeiro, graficos a direita na alternancia.
  ModoDesempenhoEstudos _modo = ModoDesempenhoEstudos.lista;
  Widget _card(Widget filho) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(respiroBlocoPraticarEstudos),
    decoration: BoxDecoration(
      color: corSuperficieLista,
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: corBordaLista),
    ),
    child: filho,
  );
  Widget _titulo(String texto) => Text(
    texto,
    style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
  );
  @override
  Widget build(BuildContext context) {
    final cor = widget.cor;
    final totalDonut = widget.certo + widget.errado;
    final evolucao = widget.evolucao.length <= _dias
        ? widget.evolucao
        : widget.evolucao.sublist(widget.evolucao.length - _dias);
    final maxEvolucao = evolucao.isEmpty
        ? 1
        : evolucao.reduce(math.max).clamp(1, 1 << 30);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AlternanciaDesempenhoEstudos(
          modo: _modo,
          cor: cor,
          onChanged: (m) => setState(() => _modo = m),
        ),
        const SizedBox(height: respiroBlocoPraticarEstudos),
        if (_modo == ModoDesempenhoEstudos.lista) ...[
          LinhaDesempenhoEstudos(
            icone: Icons.insights_outlined,
            cor: cor,
            titulo: 'Aproveitamento',
            detalhe: widget.resumo,
            valor: '${widget.pct}%',
            fracao: widget.pct / 100,
          ),
          if (widget.metaHojeTotal != null)
            LinhaDesempenhoEstudos(
              icone: Icons.flag_outlined,
              cor: cor,
              titulo: widget.metaHojeRotulo ?? 'Meta de hoje',
              detalhe:
                  '${widget.metaHojeFeito ?? 0} de ${widget.metaHojeTotal} hoje',
              valor: widget.metaHojeTotal == 0
                  ? '0%'
                  : '${(((widget.metaHojeFeito ?? 0) / widget.metaHojeTotal!) * 100).round()}%',
              fracao: widget.metaHojeTotal == 0
                  ? 0
                  : (widget.metaHojeFeito ?? 0) / widget.metaHojeTotal!,
            ),
          for (final m in widget.metricas)
            LinhaDesempenhoEstudos(
              icone: m.icone,
              cor: cor,
              titulo: m.rotulo,
              valor: m.valor,
            ),
          if (totalDonut > 0) ...[
            LinhaDesempenhoEstudos(
              icone: Icons.check_circle_outline,
              cor: cor,
              titulo: widget.certoRotulo ?? 'Acertos',
              detalhe: '${widget.certo} de $totalDonut',
              valor: '${(widget.certo * 100 / totalDonut).round()}%',
              fracao: widget.certo / totalDonut,
            ),
            LinhaDesempenhoEstudos(
              icone: Icons.cancel_outlined,
              cor: const Color(0xFF6B7280),
              titulo: widget.erradoRotulo ?? 'Erros',
              detalhe: '${widget.errado} de $totalDonut',
              valor: '${(widget.errado * 100 / totalDonut).round()}%',
              fracao: widget.errado / totalDonut,
            ),
          ],
          LinhaDesempenhoEstudos(
            icone: Icons.calendar_month_outlined,
            cor: cor,
            titulo: widget.rotuloEvolucao,
            detalhe: 'Últimos $_dias dias',
            valor: '${evolucao.fold(0, (a, b) => a + b)}',
          ),
          const SizedBox(height: 6),
          _titulo(widget.tituloBarras),
          const SizedBox(height: respiroItemPraticarEstudos),
          if (widget.barras.isEmpty)
            _card(Text(widget.vazioBarras,
                style:
                    const TextStyle(color: corMutedTexto, height: 1.35)))
          else
            for (final b in widget.barras)
              LinhaDesempenhoEstudos(
                icone: Icons.menu_book_outlined,
                cor: cor,
                titulo: b.rotulo,
                detalhe: b.detalhe,
                valor: '${(b.fracao.clamp(0.0, 1.0) * 100).round()}%',
                fracao: b.fracao,
              ),
        ] else ...[
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                Color.lerp(cor, Colors.black, .55)!,
                cor,
                Color.lerp(cor, Colors.white, .25)!,
              ],
            ),
            borderRadius: BorderRadius.circular(26),
          ),
          child: Wrap(
            spacing: 18,
            runSpacing: 14,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              SizedBox(
                width: 112,
                height: 112,
                child: CustomPaint(
                  painter: _AnelDesempenho(widget.pct / 100, Colors.white),
                  child: Center(
                    child: Text(
                      '${widget.pct}%',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 26,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
              ),
              ConstrainedBox(
                constraints: const BoxConstraints(minWidth: 180, maxWidth: 420),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text(
                      'APROVEITAMENTO',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: Colors.white70, fontSize: 11),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      widget.resumo,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 15,
                        height: 1.35,
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                    if (widget.metaHojeTotal != null) ...[
                      const SizedBox(height: 14),
                      Text(
                        '${widget.metaHojeRotulo ?? 'Meta de hoje'}: '
                        '${widget.metaHojeFeito ?? 0} de ${widget.metaHojeTotal}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w400,
                        ),
                      ),
                      const SizedBox(height: 6),
                      LinearProgressIndicator(
                        value: widget.metaHojeTotal == 0
                            ? 0
                            : ((widget.metaHojeFeito ?? 0) /
                                      widget.metaHojeTotal!)
                                  .clamp(0.0, 1.0),
                        color: Colors.white,
                        backgroundColor: Colors.white24,
                        minHeight: 8,
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: respiroBlocoPraticarEstudos),
        LayoutBuilder(
          builder: (context, caixa) {
            final colunas = caixa.maxWidth >= 640 ? 4 : 2;
            final largura =
                (caixa.maxWidth - respiroItemPraticarEstudos * (colunas - 1)) /
                colunas;
            return Wrap(
              spacing: respiroItemPraticarEstudos,
              runSpacing: respiroItemPraticarEstudos,
              children: [
                for (final m in widget.metricas)
                  SizedBox(
                    width: largura,
                    child: Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: corSuperficieLista,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: corBordaLista),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(m.icone, color: cor, size: 22),
                          const SizedBox(height: 8),
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerLeft,
                            child: Text(
                              m.valor,
                              maxLines: 1,
                              style: const TextStyle(
                                fontSize: 23,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            m.rotulo,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: corMutedTexto,
                              fontSize: 12.5,
                              height: 1.25,
                              fontWeight: FontWeight.w400,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
        if (totalDonut > 0) ...[
          const SizedBox(height: respiroSecaoPraticarEstudos),
          _titulo('Acertos e erros'),
          const SizedBox(height: respiroItemPraticarEstudos),
          _card(
            Wrap(
              spacing: 20,
              runSpacing: 14,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                SizedBox(
                  width: 124,
                  height: 124,
                  child: CustomPaint(
                    painter: _DonutDesempenho(
                      widget.certo / totalDonut,
                      cor,
                      const Color(0xFF6B7280),
                    ),
                    child: Center(
                      child: Text(
                        '${(widget.certo * 100 / totalDonut).round()}%',
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ),
                ConstrainedBox(
                  constraints: const BoxConstraints(
                    minWidth: 170,
                    maxWidth: 360,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _legenda(
                        cor,
                        widget.certoRotulo ?? 'Acertos',
                        widget.certo,
                      ),
                      const SizedBox(height: 10),
                      _legenda(
                        const Color(0xFF6B7280),
                        widget.erradoRotulo ?? 'Erros',
                        widget.errado,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
        const SizedBox(height: respiroSecaoPraticarEstudos),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            _titulo(widget.rotuloEvolucao),
            for (final d in const [7, 30])
              ChoiceChip(
                label: Text('$d dias'),
                selected: _dias == d,
                onSelected: (_) => setState(() => _dias = d),
              ),
          ],
        ),
        const SizedBox(height: respiroItemPraticarEstudos),
        _card(
          evolucao.every((v) => v == 0)
              ? const Text(
                  'Sem atividade registrada ainda neste período.',
                  style: TextStyle(color: corMutedTexto, height: 1.35),
                )
              : SizedBox(
                  height: 132,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      for (var i = 0; i < evolucao.length; i++)
                        Expanded(
                          child: Tooltip(
                            message: '${evolucao[i]}',
                            child: Container(
                              margin: const EdgeInsets.symmetric(
                                horizontal: 1.5,
                              ),
                              height: 10 + 104 * (evolucao[i] / maxEvolucao),
                              decoration: BoxDecoration(
                                color: i == evolucao.length - 1
                                    ? cor
                                    : cor.withValues(alpha: .45),
                                borderRadius: const BorderRadius.vertical(
                                  top: Radius.circular(5),
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
        ),
        const SizedBox(height: respiroSecaoPraticarEstudos),
        _titulo(widget.tituloBarras),
        const SizedBox(height: respiroItemPraticarEstudos),
        if (widget.barras.isEmpty)
          _card(
            Text(
              widget.vazioBarras,
              style: const TextStyle(color: corMutedTexto, height: 1.35),
            ),
          )
        else
          _card(
            Column(
              children: [
                for (var i = 0; i < widget.barras.length; i++) ...[
                  if (i > 0) const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          widget.barras[i].rotulo,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontWeight: FontWeight.w400,
                            height: 1.25,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Flexible(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            '${(widget.barras[i].fracao.clamp(0.0, 1.0) * 100).round()}%',
                            maxLines: 1,
                            softWrap: false,
                            style:
                                const TextStyle(fontWeight: FontWeight.w400),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 7),
                  LinearProgressIndicator(
                    value: widget.barras[i].fracao.clamp(0.0, 1.0),
                    color: cor,
                    backgroundColor: corBordaLista,
                    minHeight: 7,
                  ),
                  const SizedBox(height: 5),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      widget.barras[i].detalhe,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: corMutedTexto,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _legenda(Color cor, String rotulo, int valor) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Container(
        width: 12,
        height: 12,
        decoration: BoxDecoration(color: cor, shape: BoxShape.circle),
      ),
      const SizedBox(width: 8),
      Flexible(
        child: Text(
          '$rotulo: $valor',
          style: const TextStyle(fontWeight: FontWeight.w400),
        ),
      ),
    ],
  );
}

class _AnelDesempenho extends CustomPainter {
  const _AnelDesempenho(this.fracao, this.cor);
  final double fracao;
  final Color cor;
  @override
  void paint(Canvas canvas, Size size) {
    final centro = Offset(size.width / 2, size.height / 2);
    final raio = size.shortestSide / 2 - 7;
    final fundo = Paint()
      ..color = Colors.white24
      ..style = PaintingStyle.stroke
      ..strokeWidth = 11;
    final frente = Paint()
      ..color = cor
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 11;
    canvas.drawCircle(centro, raio, fundo);
    canvas.drawArc(
      Rect.fromCircle(center: centro, radius: raio),
      -math.pi / 2,
      math.pi * 2 * fracao.clamp(0.0, 1.0),
      false,
      frente,
    );
  }

  @override
  bool shouldRepaint(_AnelDesempenho antigo) =>
      antigo.fracao != fracao || antigo.cor != cor;
}

class _DonutDesempenho extends CustomPainter {
  const _DonutDesempenho(this.fracao, this.corCerto, this.corErrado);
  final double fracao;
  final Color corCerto;
  final Color corErrado;
  @override
  void paint(Canvas canvas, Size size) {
    final centro = Offset(size.width / 2, size.height / 2);
    final raio = size.shortestSide / 2 - 10;
    Paint pincel(Color cor) => Paint()
      ..color = cor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 17;
    final retangulo = Rect.fromCircle(center: centro, radius: raio);
    canvas.drawArc(
      retangulo,
      -math.pi / 2,
      math.pi * 2,
      false,
      pincel(corErrado),
    );
    canvas.drawArc(
      retangulo,
      -math.pi / 2,
      math.pi * 2 * fracao.clamp(0.0, 1.0),
      false,
      pincel(corCerto),
    );
  }

  @override
  bool shouldRepaint(_DonutDesempenho antigo) =>
      antigo.fracao != fracao ||
      antigo.corCerto != corCerto ||
      antigo.corErrado != corErrado;
}

/// Regra 572: folha e trilha da lei com fechar vermelho flutuante
/// fixo e voltar ao topo depois de rolar muito, igual nas tres
/// telas, Licoes, Flashcards e Questoes.
const limiteVoltarTopoTrilhaEstudos = 900.0;

class BotaoFecharVermelhoFlutuanteEstudos extends StatelessWidget {
  const BotaoFecharVermelhoFlutuanteEstudos({
    super.key,
    required this.onPressed,
  });
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: const Color(0xFFE11D48),
      shape: const CircleBorder(),
      elevation: 6,
      shadowColor: const Color(0x99E11D48),
      child: IconButton(
        tooltip: 'Fechar',
        constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
        icon: const Icon(Icons.close, color: Colors.white),
        onPressed: onPressed,
      ),
    );
  }
}

class BotaoVoltarTopoFlutuanteEstudos extends StatelessWidget {
  const BotaoVoltarTopoFlutuanteEstudos({
    super.key,
    required this.visivel,
    required this.onPressed,
  });
  final bool visivel;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final reduzir = MediaQuery.disableAnimationsOf(context);
    return IgnorePointer(
      ignoring: !visivel,
      child: AnimatedSlide(
        offset: visivel ? Offset.zero : const Offset(0, .6),
        duration: Duration(milliseconds: reduzir ? 0 : 260),
        curve: Curves.easeOutCubic,
        child: AnimatedOpacity(
          opacity: visivel ? 1 : 0,
          duration: Duration(milliseconds: reduzir ? 0 : 260),
          child: Material(
            color: const Color(0xFF2E3036),
            shape: const CircleBorder(
              side: BorderSide(color: Color(0xFF444852)),
            ),
            elevation: 6,
            child: IconButton(
              tooltip: 'Voltar ao topo',
              constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
              icon: const Icon(Icons.arrow_upward, color: Colors.white),
              onPressed: onPressed,
            ),
          ),
        ),
      ),
    );
  }
}
