// Tutoriais do Estudos Juridicos, pedido de Mason em 2026-12-18:
// a funcao nasce no rodape, no lugar do Chat. O Chat Juridico
// continua vivo dentro de Ferramentas e no menu. Aqui a pessoa
// aprende a usar cada funcao, passo a passo, sem sair do aplicativo.
import 'dart:async';
import 'dart:math';

import 'package:just_audio/just_audio.dart';
import 'package:material_ui/material_ui.dart';

import 'design_vacatio.dart'
    show
        BrilhoAmbiente,
        BrilhoDiscretoVacatio,
        BuscaVacatio,
        OndaPainelVacatio,
        alturaPainelImagemEstudos,
        topoBuscaEncaixadaPainelEstudos;
import 'gravador_tela_tutorial.dart';
import 'tema_estudos.dart' show corTutoriais;
import 'zoom_entrada_capa.dart';

const _fundo = Color(0xFF181819);
const _card = Color(0xFF2E3036);
const _muted = Color(0xFF9E9E9E);

class _Tutorial {
  const _Tutorial(this.id, this.titulo, this.descricao, this.icone, this.cor,
      this.passos);
  final String id;
  final String titulo;
  final String descricao;
  final IconData icone;
  final Color cor;
  final List<String> passos;
}

const _tutoriais = <_Tutorial>[
  _Tutorial(
      'inicio',
      'Começando pelo Início',
      'Busca, Pratique e fixe no topo e Aprenda do seu jeito',
      // Dia a Dia saiu do Inicio em 2026-12-18: as oito leis ja
      // vivem no Vade Mecum e Ferramentas subiu para o topo.
      Icons.home_outlined,
      Color(0xFFE61942),
      [
        'Toque em Início no rodapé para voltar à tela principal.',
        'Use a busca do topo para achar lei, artigo, questão, livro e função.',
        'Deslize Ferramentas para o lado: ali ficam Dicionário, Notícias, Boletins, Radar Jurídico, Temática, Blog, Locais Jurídicos e Desktop.',
        'Em Aprenda do seu jeito ficam as aulas e os estudos por formato.',
      ]),
  _Tutorial(
      'vade-mecum',
      'Ler uma lei no Vade Mecum',
      'Catálogo, áreas do Direito e artigo aberto',
      Icons.balance_outlined,
      Color(0xFFE61942),
      [
        'Toque em Vade Mecum no rodapé.',
        'No Dia a Dia ficam as oito leis mais usadas. Abra Explorar Catálogo ou escolha uma Área do Direito.',
        'Toque na lei e depois no artigo que quer ler.',
        'Dentro do artigo, use a busca local para ir direto ao número ou à palavra.',
        'Grife o trecho importante e anote: o grifo fica salvo na sua conta.',
      ]),
  _Tutorial(
      'aulas',
      'Estudar nas Aulas',
      'Aulas Interativas por matéria e disciplina',
      Icons.school_outlined,
      Color(0xFF8B5CF6),
      [
        'Toque em Aulas no rodapé para abrir as Aulas Interativas.',
        'Escolha a disciplina e a matéria que quer estudar.',
        'Abra a aula e avance etapa por etapa, no seu ritmo.',
        'O progresso fica guardado para continuar depois.',
      ]),
  _Tutorial(
      'praticar',
      'Praticar questões e flashcards',
      'Questões, Flashcards, Simulado e Lições',
      Icons.fact_check_outlined,
      Color(0xFF8B5CF6),
      [
        'No Início, em Pratique e fixe, escolha Questões, Flashcards, Simulado ou Lições.',
        'Em Questões, preencha o filtro passo a passo até liberar Aplicar filtros.',
        'Responda, confira o gabarito comentado e revise os erros no histórico.',
        'Em Flashcards, filtre por disciplina e assunto e avance nas trilhas em ordem.',
      ]),
  _Tutorial(
      'biblioteca',
      'Ler livros na Biblioteca',
      'Capas, detalhe do livro e leitura do PDF',
      Icons.menu_book_outlined,
      Color(0xFFF59E0B),
      [
        'Toque em Biblioteca no rodapé.',
        'Toque na capa para abrir o detalhe do livro.',
        'Toque em Ler agora: as primeiras páginas abrem na hora e o resto carrega atrás.',
        'No celular o livro rola. No computador dá para folhear, ver capítulos e buscar no texto.',
        'Ao reabrir, o aplicativo pergunta se quer continuar de onde parou.',
      ]),
  _Tutorial(
      'ferramentas',
      'Usar as Ferramentas',
      'Dicionário, Notícias, Boletins, Radar Jurídico e mais',
      Icons.build_outlined,
      Color(0xFF0F766E),
      [
        'No Início, deslize o carrossel Ferramentas.',
        'Dicionário explica o termo jurídico em linguagem simples, com exemplo.',
        'Notícias e Boletins trazem o dia jurídico. Radar Jurídico mostra as leis novas.',
        'Temática reúne filmes e séries jurídicas.',
        'Blog traz artigos completos e Locais Jurídicos acha fóruns, bibliotecas e delegacias perto de você.',
        'Desktop mostra como abrir no computador e entrar com a mesma conta, com tudo sincronizado.',
      ]),
  _Tutorial(
      'chat-juridico',
      'Perguntar no Chat Jurídico',
      'A conversa de IA mora ao lado do Professor',
      Icons.chat_bubble_outline,
      Color(0xFFE61942),
      [
        'O Chat Jurídico fica no Início, ao lado do card do Professor.',
        'Toque em Perguntar agora no card do Chat Jurídico.',
        'Escreva a dúvida ou dite pelo microfone e envie.',
        'A resposta chega na conversa, e o histórico fica salvo para continuar depois.',
      ]),
  _Tutorial(
      'offline',
      'Estudar sem internet',
      'Baixar leis e livros no Modo Offline',
      Icons.cloud_download_outlined,
      Color(0xFF64748B),
      [
        'Abra o menu lateral esquerdo e toque em Offline.',
        'Escolha as leis e os livros que quer baixar.',
        'Depois de baixado, o conteúdo abre mesmo sem internet.',
        'Apague o download quando não precisar mais, para liberar espaço.',
      ]),
];

/// Painel de Tutoriais no padrao das capas de funcao do rodape,
/// ordem de Mason em 2026-12-19: imagem hero propria azul com a
/// estudante tocando no play do celular a direita e esquerda
/// escura livre para o titulo, zoom elegante de entrada, brilho
/// azul surgindo de baixo, onda da Biblioteca na cor da aba e
/// titulo em duas linhas Playfair igual a Aulas e Biblioteca.
/// Sem botao voltar: Tutoriais e aba do rodape, nao pagina
/// empurrada, entao voltar aqui nao faz sentido.
class _PainelTutoriais extends StatelessWidget {
  const _PainelTutoriais({super.key});

  @override
  Widget build(BuildContext context) {
    final desktop = MediaQuery.sizeOf(context).width >= 1024;
    final altura = alturaPainelImagemEstudos(context);
    // Celular preserva a estudante e o play a direita. Desktop e
    // bem mais largo que alto, entao o foco sobe um pouco para o
    // rosto nao sair pelo topo. O zoom usa o mesmo ponto.
    final alinhamento =
        desktop ? const Alignment(0.35, -0.18) : Alignment.centerRight;
    return Container(
      height: altura,
      width: double.infinity,
      decoration: const BoxDecoration(
        color: Color(0xFF0A1633),
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(32)),
        boxShadow: [
          BoxShadow(
            color: Color(0x99000000),
            blurRadius: 24,
            offset: Offset(0, 12),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(children: [
        Positioned.fill(
          child: ZoomEntradaCapa(
            alinhamento: alinhamento,
            child: Image.asset(
              'assets/images/tutoriais-hero.webp',
              key: const Key('tutoriais-capa-hero'),
              fit: BoxFit.cover,
              alignment: alinhamento,
              filterQuality: FilterQuality.high,
              gaplessPlayback: true,
              // Asset novo nao entra no pacote do preview so com
              // hot reload. A reserva azul escura evita X vermelho
              // ate reabrir o preview pelo bat e empacotar.
              errorBuilder: (_, __, ___) => const DecoratedBox(
                key: Key('tutoriais-capa-reserva-sem-x'),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topRight,
                    end: Alignment.bottomLeft,
                    colors: [
                      Color(0xFF2563EB),
                      Color(0xFF12325E),
                      Color(0xFF0A1633),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
        // Efeito azul somente embaixo, igual ao amarelo das Aulas:
        // a parte de cima da capa fica limpa, sem veu sobre a
        // estudante, e o azul surge de baixo combinando com a
        // selecao azul do rodape.
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          height: altura * .52,
          child: const DecoratedBox(
            key: Key('tutoriais-capa-efeito-azul-embaixo'),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color(0x00000000),
                  Color(0x2E2563EB),
                  Color(0x661D4ED8),
                  Color(0xE60A1633),
                ],
                stops: [0, .38, .72, 1],
              ),
            ),
          ),
        ),
        const Positioned.fill(
          child: BrilhoAmbiente(
            key: Key('tutoriais-painel-brilho-azul'),
            corDestaque: corTutoriais,
            veuLeitura: true,
            protegerTituloEsquerda: true,
          ),
        ),
        const Positioned.fill(
          child: BrilhoDiscretoVacatio(
            duracao: Duration(milliseconds: 3200),
            alfa: .10,
            repetir: false,
          ),
        ),
        const Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          child: OndaPainelVacatio(
            key: Key('painel-funcao-onda'),
            cor: corTutoriais,
            corClara: Color(0xFF60A5FA),
          ),
        ),
        Positioned.fill(
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              desktop ? 32 : 16,
              12,
              desktop ? 32 : 16,
              24,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                Semantics(
                  label: 'Tutoriais Guiados',
                  header: true,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(
                          'Tutoriais',
                          key: const Key('tutoriais-titulo-primeira-linha'),
                          maxLines: 1,
                          softWrap: false,
                          style: TextStyle(
                            fontFamily: 'PlayfairDisplay',
                            fontSize: desktop ? 32 : 28,
                            fontWeight: FontWeight.w400,
                            height: 1.02,
                            color: Colors.white,
                            shadows: const [
                              Shadow(
                                color: Color(0xF2000000),
                                blurRadius: 8,
                                offset: Offset(0, 2),
                              ),
                            ],
                          ),
                        ),
                      ),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(
                          'Guiados',
                          key: const Key('tutoriais-titulo-segunda-linha'),
                          maxLines: 1,
                          softWrap: false,
                          style: TextStyle(
                            fontFamily: 'PlayfairDisplay',
                            fontStyle: FontStyle.italic,
                            fontSize: desktop ? 34 : 30,
                            fontWeight: FontWeight.w400,
                            height: 1.02,
                            color: const Color(0xFF60A5FA),
                            shadows: const [
                              Shadow(
                                color: Color(0xB31E3A8A),
                                blurRadius: 14,
                                offset: Offset(0, 2),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Aprenda a usar cada função, passo a passo.',
                  key: Key('tutoriais-titulo-descricao'),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: 'PlayfairDisplay',
                    fontStyle: FontStyle.italic,
                    fontSize: 12.5,
                    height: 1.3,
                    color: Color(0xE6FFFFFF),
                    shadows: [
                      Shadow(
                        color: Color(0xCC000000),
                        blurRadius: 6,
                        offset: Offset(0, 2),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ]),
    );
  }
}

/// Tela Tutoriais: painel com imagem no padrao das outras abas
/// do rodape, busca e passo a passo expansivel de cada funcao
/// principal. Vive no rodape, no lugar do Chat, e por ser aba
/// nao tem botao voltar dentro do painel, ordem de Mason em
/// 2026-12-19, igual a Aulas e Biblioteca.
class TelaTutoriais extends StatefulWidget {
  const TelaTutoriais(
      {super.key, this.telasTutorial, this.telasTutorialVade});

  /// Telas reais vivas de cada etapa da introducao, montadas
  /// pela casca principal. Sem elas o tutorial cai para as
  /// capturas de reserva, que sao recortes e nao mostram o
  /// painel de cima nem o formato de celular inteiro.
  final List<Widget>? telasTutorial;

  /// Telas reais vivas dos 9 capitulos do Vade Mecum
  /// completo, uma tela distinta por capitulo, montadas pela
  /// casca principal: Vade, busca, lei aberta, artigo,
  /// grifo, favoritar, Lei Seca, mapa com questoes e
  /// flashcards e busca universal. Regra 602: nunca repetir
  /// a mesma tela em todos os capitulos.
  final List<Widget>? telasTutorialVade;
  @override
  State<TelaTutoriais> createState() => _TelaTutoriaisState();
}

class _TelaTutoriaisState extends State<TelaTutoriais> {
  String _busca = '';
  final _buscaCtrl = TextEditingController();

  @override
  void dispose() {
    _buscaCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final termo = _busca.trim().toLowerCase();
    final lista = termo.isEmpty
        ? _tutoriais
        : _tutoriais
            .where((t) =>
                t.titulo.toLowerCase().contains(termo) ||
                t.descricao.toLowerCase().contains(termo))
            .toList();
    // Regra 591: os dois tutoriais narrados completos ficam
    // no topo, Introducao e Vade Mecum, antes dos cartoes de
    // passo a passo. A busca tambem acha o Vade pelo nome
    // completo, sem duplicar o cartao antigo da lista.
    final mostrarIntroducao = termo.isEmpty ||
        'introdução primeira vez conhecer funções'.contains(termo);
    final mostrarVade = termo.isEmpty ||
        'vade mecum completo lei artigo grifo lei seca'.contains(termo) ||
        lista.any((t) => t.id == 'vade-mecum');
    final listaPassoAPasso =
        lista.where((t) => t.id != 'vade-mecum').toList();
    return Scaffold(
      backgroundColor: _fundo,
      body: ListView(padding: EdgeInsets.zero, children: [
        // Mesmo padrao das Aulas Interativas: busca branca
        // encaixada 32 atras do painel azul, titulo acima da
        // barra e brilho prata no bloco, ordem de Mason.
        Stack(clipBehavior: Clip.none, children: [
          Padding(
            padding: EdgeInsets.only(
                top: topoBuscaEncaixadaPainelEstudos(context)),
            child: BuscaVacatio(
              titulo: 'Aprenda a usar o aplicativo',
              placeholder: 'Buscar tutorial',
              subtitulo: 'Busque pela função que quer aprender',
              corDestaque: corTutoriais,
              controller: _buscaCtrl,
              chaveCampo: const Key('tutoriais-busca'),
              onChanged: (v) => setState(() => _busca = v),
            ),
          ),
          const _PainelTutoriais(key: Key('tutoriais-painel-azul')),
        ]),
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 860),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 20, 16, 96),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (!mostrarIntroducao &&
                        !mostrarVade &&
                        listaPassoAPasso.isEmpty)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 32),
                        child: Text('Nenhum tutorial com esse nome.',
                            style: TextStyle(color: _muted)),
                      ),
                    if (mostrarIntroducao) ...[
                      _cartaoIntroducao(context),
                      const SizedBox(height: 12),
                    ],
                    if (mostrarVade) ...[
                      _cartaoVadeMecum(context),
                      const SizedBox(height: 12),
                    ],
                    for (final t in listaPassoAPasso) ...[
                      _cartao(t),
                      const SizedBox(height: 12),
                    ],
                  ]),
            ),
          ),
        ),
      ]),
    );
  }

  Widget _cartaoIntroducao(BuildContext context) => Material(
        color: const Color(0xFF12325E),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(color: corTutoriais.withValues(alpha: 0.8)),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          key: const Key('tutorial-introducao-abrir'),
          onTap: () => Navigator.of(context).push(MaterialPageRoute(
              builder: (_) =>
                  TelaTutorialIntroducao(telasReais: widget.telasTutorial))), 
          child: const Padding(
            padding: EdgeInsets.all(16),
            child: Row(children: [
              CircleAvatar(
                radius: 27,
                backgroundColor: corTutoriais,
                child: Icon(Icons.play_arrow,
                    color: Colors.white, size: 32),
              ),
              SizedBox(width: 14),
              Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Introdução: conhecendo o aplicativo',
                          style: TextStyle(
                              color: Colors.white,
                              fontFamily: 'PlayfairDisplay',
                              fontSize: 18,
                              fontWeight: FontWeight.w700)),
                      SizedBox(height: 4),
                      Text(
                          '8 capítulos tocáveis, 1 min 38. Tour guiado na tela real, com dedo, legenda e narração.',
                          style: TextStyle(
                              color: Color(0xFFD6E4F5),
                              fontSize: 13,
                              height: 1.35)),
                    ]),
              ),
              Icon(Icons.chevron_right, color: Colors.white),
            ]),
          ),
        ),
      );


  // Tutorial Vade Mecum completo por fases, ordem de Wesley
  // em 2026-12-23: capa propria, capitulos com nome e tempo,
  // narracao completa sincronizada com a tela real viva e
  // dedo, legenda no topo, play pausa e retomar pelo toque.
  // Piloto caprichado para aprovacao dele antes de escalar
  // o padrao para os outros tutoriais.
  Widget _cartaoVadeMecum(BuildContext context) => Material(
        color: const Color(0xFF12325E),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: Color(0xFF10B981)),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          key: const Key('tutorial-vade-mecum-abrir'),
          onTap: () => Navigator.of(context).push(MaterialPageRoute(
              builder: (_) => TelaTutorialIntroducao(
                    telasReais: _telasVade(),
                    etapas: _etapasVadeMecum,
                    acoes: _acoesVadeMecum,
                    rotulo: 'VADE MECUM COMPLETO',
                  ))),
          child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Image.asset(
                  'assets/tutoriais/introducao/vade-mecum.jpg',
                  key: const Key('tutorial-vade-mecum-capa'),
                  height: 150,
                  width: double.infinity,
                  fit: BoxFit.cover,
                  alignment: Alignment.topCenter,
                  filterQuality: FilterQuality.high,
                  errorBuilder: (_, __, ___) => const SizedBox(
                      height: 150,
                      child: ColoredBox(color: Color(0xFF0A1633))),
                ),
                const Padding(
                  padding: EdgeInsets.all(16),
                  child: Row(children: [
                    CircleAvatar(
                      radius: 27,
                      backgroundColor: Color(0xFF10B981),
                      child: Icon(Icons.play_arrow,
                          color: Colors.white, size: 32),
                    ),
                    SizedBox(width: 14),
                    Expanded(
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Vade Mecum completo',
                                style: TextStyle(
                                    color: Colors.white,
                                    fontFamily: 'PlayfairDisplay',
                                    fontSize: 18,
                                    fontWeight: FontWeight.w700)),
                            SizedBox(height: 4),
                            Text(
                                '9 capítulos tocáveis, 1 min 49: pesquisar lei e artigo, grifar, favoritar, compartilhar, Lei Seca com transcrição e mais.',
                                style: TextStyle(
                                    color: Color(0xFFD6E4F5),
                                    fontSize: 13,
                                    height: 1.35)),
                          ]),
                    ),
                    Icon(Icons.chevron_right, color: Colors.white),
                  ]),
                ),
              ]),
        ),
      );

  List<Widget>? _telasVade() {
    // Regra 602, erro de Wesley em 2026-12-24: aqui repetia
    // a casca viva do Vade Mecum, etapa 5 da introducao, nos
    // 9 capitulos com List.filled. O tutorial so mostrava a
    // primeira tela, artigo, favoritar e o resto nunca
    // apareciam. Agora cada capitulo recebe a tela real dele,
    // montada pela casca em telasTutorialVadeMecum. Sem as 9
    // telas, devolve nulo e o player cai para a captura de
    // reserva, nunca para a mesma tela repetida fingindo ser
    // o capitulo.
    final telas = widget.telasTutorialVade;
    if (telas == null || telas.length < _etapasVadeMecum.length) {
      return null;
    }
    return telas;
  }

  Widget _cartao(_Tutorial t) => Material(
        color: _card,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: Color(0x99333333)),
        ),
        clipBehavior: Clip.antiAlias,
        child: ExpansionTile(
          key: Key('tutorial-${t.id}'),
          leading: Icon(t.icone, size: 30, color: t.cor),
          title: Text(t.titulo,
              style: const TextStyle(
                  fontFamily: 'PlayfairDisplay',
                  fontSize: 16,
                  fontWeight: FontWeight.w400,
                  color: Colors.white)),
          subtitle: Text(t.descricao,
              style: const TextStyle(fontSize: 12, color: _muted)),
          iconColor: Colors.white,
          collapsedIconColor: _muted,
          childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          expandedCrossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (var i = 0; i < t.passos.length; i++)
              Padding(
                padding: const EdgeInsets.only(top: 10),
                child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 24,
                        height: 24,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                            color: t.cor, shape: BoxShape.circle),
                        child: Text('${i + 1}',
                            style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w400,
                                color: Colors.white)),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(t.passos[i],
                            style: const TextStyle(
                                fontSize: 13.5,
                                height: 1.45,
                                color: Color(0xFFE4E4E7))),
                      ),
                    ]),
              ),
          ],
        ),
      );
}

// Tutorial de introducao: tela real viva no molde de
// celular, inteira e nitida, sem zoom, sem veu escuro,
// sem circulo e sem tag no meio da imagem. Atras do molde
// vai imagem de fundo juridica com brilho da cor da etapa,
// e so o botao explicado e o dedo viajando ate o alvo
// guiam o olho. A copy do topo explica o motivo de cada
// funcao e persuade sem listar nome solto. Entre uma
// etapa e outra a tela troca com transicao animada de
// deslize, escala leve e opacidade. A ferramenta propria de
// gravacao em gravador_tela_tutorial.dart continua ligada
// ao palco para gravar quadros reais da tela viva. So o
// palco e a barra de progresso ouvem o relogio.
enum _GestoTutorial { rolar, deslizarLado, tocarRodape }
class _EtapaIntroducao {
  const _EtapaIntroducao({
    required this.titulo,
    required this.paraQueServe,
    required this.imagem,
    required this.audio,
    required this.relevo,
    required this.dedo,
    required this.cor,
    required this.duracao,
    required this.proporcao,
    this.rolagem = 0,
    this.gesto = _GestoTutorial.rolar,
  });
  final String titulo;
  final String paraQueServe;
  final String imagem;
  final String audio;
  final Rect relevo;
  final Offset dedo;
  final Color cor;
  final Duration duracao;

  /// Largura dividida pela altura da captura real. O palco
  /// nasce nesta proporcao, sem o 0,66 fixo antigo que
  /// cortava captura larga e esticava captura estreita.
  final double proporcao;

  /// Quanto a tela real viva rola dentro do molde de celular
  /// para a secao explicada aparecer, sem cortar o painel de
  /// cima nas etapas que comecam no topo. Zero e o topo, com
  /// o painel inteiro visivel.
  final double rolagem;
  final _GestoTutorial gesto;
}

// Linha do tempo de acoes do tutorial, ordem de Mason em
// 2026-12-19: a tela reproduz exatamente o que a narracao
// esta falando, no instante falado. Se ela diz deslize para
// o lado, o carrossel de Ferramentas desliza de verdade na
// tela real viva, junto com o dedo, nao so o dedo fingindo
// por cima de uma tela parada. Cada acao tem inicio e fim
// como fracao da narracao da etapa e o motor abaixo aplica
// a posicao real de rolagem a cada quadro do relogio da
// narracao: pausou, a tela congela junto; continuou, ela
// segue do mesmo ponto.
enum _TipoAcaoTutorial { rolar, carrossel, tocar }

class _AcaoTutorial {
  const _AcaoTutorial(this.inicio, this.fim, this.tipo, this.valor,
      {this.grupo = 0, this.alvo, this.textoAlvo, this.iconeAlvo});
  final double inicio;
  final double fim;
  final _TipoAcaoTutorial tipo;

  /// Rolar: deslocamento vertical final em pixels do molde.
  /// Carrossel: fracao final do fim do carrossel, 0 a 1.
  final double valor;

  /// Carrosseis diferentes na mesma etapa, como Aprenda e
  /// Mergulhe, tem grupos diferentes e cada um comeca do 0.
  final int grupo;

  /// Onde o dedo toca, nas acoes de tocar. E so a reserva:
  /// quando textoAlvo ou iconeAlvo existem, o motor mede o
  /// elemento real renderizado dentro do molde e a ponta
  /// do dedo vai no centro dele, regra 621. Coordenada
  /// chutada sozinha foi o erro de Wesley em 2026-12-25,
  /// dedo fora do botao a partir da segunda etapa.
  final Offset? alvo;

  /// Texto real do elemento tocado, medido na tela viva.
  final String? textoAlvo;

  /// Icone real do elemento tocado, medido na tela viva.
  final IconData? iconeAlvo;
}

// Mesma ordem das etapas atuais de _etapasIntroducao, uma
// lista de acoes por etapa: Cinco atalhos, Busca universal,
// Ferramentas, Pratique e fixe, Vade Mecum, Aulas, Sino e
// Tutoriais. A ordem antiga tinha Ferramentas logo depois do
// rodape e etapas que nao existem mais, entao o dedo e a
// rolagem andavam numa secao diferente da narrada.
const _acoesIntroducao = <List<_AcaoTutorial>>[
  // Cinco atalhos: o dedo toca aba por aba do rodape, na
  // ordem falada, Inicio, Vade Mecum, Aulas, Biblioteca e
  // Tutoriais.
  [
    _AcaoTutorial(0.12, 0.24, _TipoAcaoTutorial.tocar, 0,
        alvo: Offset(0.10, 0.925), textoAlvo: 'Início'),
    _AcaoTutorial(0.28, 0.40, _TipoAcaoTutorial.tocar, 0,
        alvo: Offset(0.30, 0.925), textoAlvo: 'Vade Mecum'),
    _AcaoTutorial(0.44, 0.56, _TipoAcaoTutorial.tocar, 0,
        alvo: Offset(0.50, 0.925), textoAlvo: 'Aulas'),
    _AcaoTutorial(0.60, 0.72, _TipoAcaoTutorial.tocar, 0,
        alvo: Offset(0.70, 0.925), textoAlvo: 'Biblioteca'),
    _AcaoTutorial(0.76, 0.88, _TipoAcaoTutorial.tocar, 0,
        alvo: Offset(0.90, 0.925), textoAlvo: 'Tutoriais'),
  ],
  // Busca universal: o dedo toca na busca do topo e depois
  // no campo dela, sem descer a tela, porque a busca abre
  // limpa ali em cima.
  [
    _AcaoTutorial(0.15, 0.35, _TipoAcaoTutorial.tocar, 0,
        alvo: Offset(0.78, 0.35)),
    _AcaoTutorial(0.55, 0.80, _TipoAcaoTutorial.tocar, 0,
        alvo: Offset(0.50, 0.20)),
  ],
  // Ferramentas: desce ate o carrossel e desliza ele para o
  // lado em tres empurroes, um para cada grupo de funcoes
  // citado, com o carrossel andando junto com o dedo.
  [
    _AcaoTutorial(0.06, 0.22, _TipoAcaoTutorial.rolar, 340),
    _AcaoTutorial(0.28, 0.46, _TipoAcaoTutorial.carrossel, 0.38),
    _AcaoTutorial(0.52, 0.70, _TipoAcaoTutorial.carrossel, 0.72),
    _AcaoTutorial(0.76, 0.90, _TipoAcaoTutorial.carrossel, 1),
  ],
  // Pratique e fixe: desce e desliza o carrossel dele.
  [
    _AcaoTutorial(0.06, 0.24, _TipoAcaoTutorial.rolar, 580),
    _AcaoTutorial(0.30, 0.50, _TipoAcaoTutorial.carrossel, 0.55),
    _AcaoTutorial(0.56, 0.76, _TipoAcaoTutorial.carrossel, 1),
    _AcaoTutorial(0.82, 0.92, _TipoAcaoTutorial.tocar, 0),
  ],
  // Vade Mecum: desce ate Favoritos, Recentes e Radar,
  // toca neles e segue descendo pelo catalogo.
  [
    _AcaoTutorial(0.08, 0.26, _TipoAcaoTutorial.rolar, 260),
    _AcaoTutorial(0.34, 0.46, _TipoAcaoTutorial.tocar, 0),
    _AcaoTutorial(0.54, 0.72, _TipoAcaoTutorial.rolar, 520),
    _AcaoTutorial(0.80, 0.90, _TipoAcaoTutorial.tocar, 0),
  ],
  // Aulas: desce ate as areas, toca numa e segue descendo.
  [
    _AcaoTutorial(0.08, 0.28, _TipoAcaoTutorial.rolar, 520),
    _AcaoTutorial(0.38, 0.52, _TipoAcaoTutorial.tocar, 0),
    _AcaoTutorial(0.60, 0.82, _TipoAcaoTutorial.rolar, 820),
  ],
  // Sino: o dedo toca no sino do topo e a tela desce ate os
  // boletins e noticias citados, tocando num deles.
  [
    _AcaoTutorial(0.10, 0.30, _TipoAcaoTutorial.tocar, 0,
        alvo: Offset(0.90, 0.10)),
    _AcaoTutorial(0.38, 0.58, _TipoAcaoTutorial.rolar, 380),
    _AcaoTutorial(0.68, 0.88, _TipoAcaoTutorial.tocar, 0,
        alvo: Offset(0.25, 0.45)),
  ],
  // Tutoriais: o dedo vai ate a aba e toca nela.
  [
    _AcaoTutorial(0.18, 0.38, _TipoAcaoTutorial.tocar, 0),
    _AcaoTutorial(0.55, 0.78, _TipoAcaoTutorial.tocar, 0),
  ],
];

const _etapasIntroducao = <_EtapaIntroducao>[
  _EtapaIntroducao(
    titulo: 'Cinco atalhos, tudo a um toque',
    paraQueServe:
        'Início, Vade Mecum, Aulas, Biblioteca e Tutoriais: as portas que você mais abre, sem caçar menu.',
    imagem: 'assets/tutoriais/introducao/inicio-pratique.jpg',
    audio: 'assets/tutoriais/introducao/narracao-2026-01.mp3',
    relevo: Rect.fromLTRB(0.02, 0.85, 0.98, 0.995),
    dedo: Offset(0.50, 0.925),
    cor: Color(0xFFE61942),
    duracao: Duration(milliseconds: 12844),
    proporcao: 401 / 549,
    gesto: _GestoTutorial.tocarRodape,
  ),
  _EtapaIntroducao(
    titulo: 'Busca universal limpa',
    paraQueServe:
        'Abre sem lista misturada. Digitou, ela separa funções, leis, artigos e conteúdos.',
    imagem: 'assets/tutoriais/introducao/inicio-ferramentas.jpg',
    audio: 'assets/tutoriais/introducao/narracao-2026-02.mp3',
    relevo: Rect.fromLTRB(0.015, 0.015, 0.985, 0.32),
    dedo: Offset(0.78, 0.35),
    rolagem: 340,
    cor: Color(0xFFE61942),
    duracao: Duration(milliseconds: 11339),
    proporcao: 404 / 551,
    gesto: _GestoTutorial.deslizarLado,
  ),
  _EtapaIntroducao(
    titulo: 'Ferramentas e os três boletins',
    paraQueServe:
        'Dicionário, Notícias, Radar Jurídico e mais. Boletins separados: Leis às 9h, Concursos às 20h e Notícias às 21h.',
    imagem: 'assets/tutoriais/introducao/inicio-pratique.jpg',
    audio: 'assets/tutoriais/introducao/narracao-2026-03.mp3',
    relevo: Rect.fromLTRB(0.015, 0.06, 0.985, 0.56),
    dedo: Offset(0.30, 0.38),
    rolagem: 580,
    cor: Color(0xFF38BDF8),
    duracao: Duration(milliseconds: 16725),
    proporcao: 401 / 549,
    gesto: _GestoTutorial.deslizarLado,
  ),
  _EtapaIntroducao(
    titulo: 'Pratique e fixe no padrão novo',
    paraQueServe:
        'Questões em vermelho e Flashcards em azul claro, mesmo padrão e abertura direta, com Simulados e Lições.',
    imagem: 'assets/tutoriais/introducao/inicio-pratique.jpg',
    audio: 'assets/tutoriais/introducao/narracao-2026-04.mp3',
    relevo: Rect.fromLTRB(0.015, 0.57, 0.985, 0.86),
    dedo: Offset(0.72, 0.40),
    rolagem: 830,
    cor: Color(0xFFE61942),
    duracao: Duration(milliseconds: 12765),
    proporcao: 401 / 549,
  ),
  _EtapaIntroducao(
    titulo: 'Vade Mecum Comentado',
    paraQueServe:
        'Lei artigo por artigo, pesquisa pelo nome ou número, grifo salvo e Lei Seca com transcrição.',
    imagem: 'assets/tutoriais/introducao/vade-mecum.jpg',
    audio: 'assets/tutoriais/introducao/narracao-2026-05.mp3',
    relevo: Rect.fromLTRB(0.015, 0.53, 0.985, 0.94),
    dedo: Offset(0.18, 0.52), 
    cor: Color(0xFF10B981),
    duracao: Duration(milliseconds: 10032),
    proporcao: 370 / 608,
  ),
  _EtapaIntroducao(
    titulo: 'Aulas, Biblioteca e seu menu',
    paraQueServe:
        'Progresso salvo nas aulas e nos livros. No menu lateral: foto do perfil, assinatura, suporte e Offline.',
    imagem: 'assets/tutoriais/introducao/aulas.jpg',
    audio: 'assets/tutoriais/introducao/narracao-2026-06.mp3',
    relevo: Rect.fromLTRB(0.015, 0.47, 0.985, 0.83),
    dedo: Offset(0.50, 0.45),
    rolagem: 520,
    cor: Color(0xFFFACC15),
    duracao: Duration(milliseconds: 11220),
    proporcao: 371 / 637,
  ),
  _EtapaIntroducao(
    titulo: 'Sino e boletim novo',
    paraQueServe:
        'Notícias e boletins com capa de verdade. Boletim novo chega com aviso e play, e marca visto ao terminar.',
    imagem: 'assets/tutoriais/introducao/biblioteca.jpg',
    audio: 'assets/tutoriais/introducao/narracao-2026-07.mp3',
    relevo: Rect.fromLTRB(0.015, 0.015, 0.985, 0.64),
    dedo: Offset(0.25, 0.45),
    rolagem: 650,
    cor: Color(0xFFE61942),
    duracao: Duration(milliseconds: 11141),
    proporcao: 401 / 598,
  ),
  _EtapaIntroducao(
    titulo: 'Tutoriais, quando precisar',
    paraQueServe:
        'Esqueceu onde fica algo? Volte aqui e veja o caminho na tela real, com narração, como este aqui.',
    imagem: 'assets/tutoriais/introducao/aulas.jpg',
    audio: 'assets/tutoriais/introducao/narracao-2026-08.mp3',
    relevo: Rect.fromLTRB(0.79, 0.85, 0.99, 0.995),
    dedo: Offset(0.895, 0.925),
    cor: corTutoriais,
    duracao: Duration(milliseconds: 11775),
    proporcao: 371 / 637,
    gesto: _GestoTutorial.tocarRodape,
  ),
];


// Tutorial Vade Mecum completo por fases, ordem de Wesley
// em 2026-12-23 as 22:12: pesquisar leis, grifar e demais
// funcoes, bem caprichado e tudo narrado, piloto para ele
// aprovar antes de escalar para os outros tutoriais.
// Narracao Placid Sandbar a 1,01, legenda curta por fase,
// capitulo tocavel com nome e tempo no topo do player e
// a tela real viva do Vade Mecum andando junto com a fala.
const _etapasVadeMecum = <_EtapaIntroducao>[
  _EtapaIntroducao(
    titulo: 'Abrir o Vade Mecum',
    paraQueServe: 'Categorias e leis do Dia a Dia para escolher a lei em segundos.',
    imagem: 'assets/tutoriais/introducao/vade-mecum.jpg',
    audio: 'assets/tutoriais/vade/narracao-01.mp3',
    relevo: Rect.fromLTRB(0.02, 0.85, 0.98, 0.995),
    dedo: Offset(0.30, 0.925),
    cor: Color(0xFF10B981),
    duracao: Duration(milliseconds: 12210),
    proporcao: 370 / 608,
    gesto: _GestoTutorial.tocarRodape,
  ),
  _EtapaIntroducao(
    titulo: 'Pesquisar lei e artigo',
    paraQueServe: 'Busca pelo nome da lei sem acento e pelo número ou palavra do artigo.',
    imagem: 'assets/tutoriais/introducao/vade-mecum.jpg',
    audio: 'assets/tutoriais/vade/narracao-02.mp3',
    relevo: Rect.fromLTRB(0.02, 0.10, 0.98, 0.30),
    dedo: Offset(0.50, 0.20),
    cor: Color(0xFF10B981),
    duracao: Duration(milliseconds: 11893),
    proporcao: 370 / 608,
  ),
  _EtapaIntroducao(
    titulo: 'Lei aberta e progresso',
    paraQueServe: 'Painel com progresso e alternância Artigos, Capítulos e Favoritos.',
    imagem: 'assets/tutoriais/introducao/vade-mecum.jpg',
    audio: 'assets/tutoriais/vade/narracao-03.mp3',
    relevo: Rect.fromLTRB(0.02, 0.30, 0.98, 0.60),
    dedo: Offset(0.50, 0.45),
    rolagem: 260,
    cor: Color(0xFF10B981),
    duracao: Duration(milliseconds: 12923),
    proporcao: 370 / 608,
  ),
  _EtapaIntroducao(
    titulo: 'Artigo completo',
    paraQueServe: 'Ideia, Entenda, Exemplo, Pegadinhas e o texto oficial no mesmo lugar.',
    imagem: 'assets/tutoriais/introducao/vade-mecum.jpg',
    audio: 'assets/tutoriais/vade/narracao-04.mp3',
    relevo: Rect.fromLTRB(0.02, 0.40, 0.98, 0.80),
    dedo: Offset(0.50, 0.55),
    rolagem: 420,
    cor: Color(0xFF10B981),
    duracao: Duration(milliseconds: 12369),
    proporcao: 370 / 608,
  ),
  _EtapaIntroducao(
    titulo: 'Grifar o trecho',
    paraQueServe: 'Selecione, escolha a cor e o grifo fica salvo na conta. Grifo pronto já vem marcado.',
    imagem: 'assets/tutoriais/introducao/vade-mecum.jpg',
    audio: 'assets/tutoriais/vade/narracao-05.mp3',
    relevo: Rect.fromLTRB(0.02, 0.40, 0.98, 0.80),
    dedo: Offset(0.45, 0.55),
    rolagem: 520,
    cor: Color(0xFFFACC15),
    duracao: Duration(milliseconds: 14309),
    proporcao: 370 / 608,
  ),
  _EtapaIntroducao(
    titulo: 'Favoritar, compartilhar e copiar',
    paraQueServe: 'Coração favorita. Compartilhar e copiar ficam dentro de Funções, embaixo.',
    imagem: 'assets/tutoriais/introducao/vade-mecum.jpg',
    audio: 'assets/tutoriais/vade/narracao-06.mp3',
    relevo: Rect.fromLTRB(0.02, 0.30, 0.98, 0.60),
    dedo: Offset(0.82, 0.40),
    rolagem: 320,
    cor: Color(0xFFE61942),
    duracao: Duration(milliseconds: 12923),
    proporcao: 370 / 608,
  ),
  _EtapaIntroducao(
    titulo: 'Lei Seca do artigo',
    paraQueServe: 'Play narrado, velocidade, transcrição na chavinha e miniplayer sem parar.',
    imagem: 'assets/tutoriais/introducao/vade-mecum.jpg',
    audio: 'assets/tutoriais/vade/narracao-07.mp3',
    relevo: Rect.fromLTRB(0.02, 0.50, 0.98, 0.90),
    dedo: Offset(0.50, 0.70),
    rolagem: 620,
    cor: Color(0xFF38BDF8),
    duracao: Duration(milliseconds: 12131),
    proporcao: 370 / 608,
  ),
  _EtapaIntroducao(
    titulo: 'Mapa, questões e flashcards',
    paraQueServe: 'Quando o artigo tem, aparecem ali mesmo para fixar sem sair da lei.',
    imagem: 'assets/tutoriais/introducao/vade-mecum.jpg',
    audio: 'assets/tutoriais/vade/narracao-08.mp3',
    relevo: Rect.fromLTRB(0.02, 0.50, 0.98, 0.90),
    dedo: Offset(0.50, 0.65),
    rolagem: 720,
    cor: Color(0xFF8B5CF6),
    duracao: Duration(milliseconds: 10824),
    proporcao: 370 / 608,
  ),
  _EtapaIntroducao(
    titulo: 'Voltar e achar de novo',
    paraQueServe: 'Voltar redondinho, voltar ao topo flutuante e busca universal achando lei e artigo.',
    imagem: 'assets/tutoriais/introducao/vade-mecum.jpg',
    audio: 'assets/tutoriais/vade/narracao-09.mp3',
    relevo: Rect.fromLTRB(0.02, 0.02, 0.98, 0.25),
    dedo: Offset(0.12, 0.10),
    cor: Color(0xFF10B981),
    duracao: Duration(milliseconds: 12844),
    proporcao: 370 / 608,
  ),
];

const _acoesVadeMecum = <List<_AcaoTutorial>>[
  [
    _AcaoTutorial(0.15, 0.35, _TipoAcaoTutorial.tocar, 0,
        alvo: Offset(0.30, 0.925), textoAlvo: 'Vade Mecum'),
    _AcaoTutorial(0.55, 0.85, _TipoAcaoTutorial.rolar, 260),
  ],
  [
    _AcaoTutorial(0.12, 0.30, _TipoAcaoTutorial.tocar, 0,
        alvo: Offset(0.50, 0.20), iconeAlvo: Icons.search),
    _AcaoTutorial(0.55, 0.85, _TipoAcaoTutorial.rolar, 320),
  ],
  [
    _AcaoTutorial(0.10, 0.35, _TipoAcaoTutorial.rolar, 260),
    _AcaoTutorial(0.50, 0.68, _TipoAcaoTutorial.tocar, 0,
        alvo: Offset(0.50, 0.45), textoAlvo: 'Favoritos'),
    _AcaoTutorial(0.75, 0.92, _TipoAcaoTutorial.rolar, 460),
  ],
  [
    _AcaoTutorial(0.10, 0.40, _TipoAcaoTutorial.rolar, 420),
    _AcaoTutorial(0.55, 0.75, _TipoAcaoTutorial.tocar, 0,
        alvo: Offset(0.50, 0.55), textoAlvo: 'Ideia'),
    _AcaoTutorial(0.80, 0.95, _TipoAcaoTutorial.rolar, 620),
  ],
  [
    _AcaoTutorial(0.10, 0.35, _TipoAcaoTutorial.rolar, 520),
    _AcaoTutorial(0.45, 0.65, _TipoAcaoTutorial.tocar, 0,
        alvo: Offset(0.45, 0.55), textoAlvo: 'Não há crime'),
    _AcaoTutorial(0.75, 0.92, _TipoAcaoTutorial.tocar, 0,
        alvo: Offset(0.65, 0.55), textoAlvo: 'pena'),
  ],
  [
    _AcaoTutorial(0.15, 0.35, _TipoAcaoTutorial.tocar, 0,
        alvo: Offset(0.08, 0.06), iconeAlvo: Icons.favorite_border),
    _AcaoTutorial(0.50, 0.70, _TipoAcaoTutorial.tocar, 0,
        alvo: Offset(0.18, 0.93), textoAlvo: 'Funções'),
    _AcaoTutorial(0.78, 0.92, _TipoAcaoTutorial.rolar, 460),
  ],
  [
    _AcaoTutorial(0.12, 0.32, _TipoAcaoTutorial.tocar, 0,
        alvo: Offset(0.50, 0.85), iconeAlvo: Icons.play_arrow),
    _AcaoTutorial(0.50, 0.75, _TipoAcaoTutorial.rolar, 760),
    _AcaoTutorial(0.82, 0.95, _TipoAcaoTutorial.tocar, 0,
        alvo: Offset(0.50, 0.85), iconeAlvo: Icons.play_arrow),
  ],
  [
    _AcaoTutorial(0.10, 0.40, _TipoAcaoTutorial.rolar, 720),
    _AcaoTutorial(0.55, 0.80, _TipoAcaoTutorial.tocar, 0,
        alvo: Offset(0.38, 0.93), textoAlvo: 'Praticar'),
  ],
  [
    _AcaoTutorial(0.15, 0.35, _TipoAcaoTutorial.tocar, 0,
        alvo: Offset(0.12, 0.10), iconeAlvo: Icons.arrow_back),
    _AcaoTutorial(0.55, 0.80, _TipoAcaoTutorial.tocar, 0,
        alvo: Offset(0.50, 0.20), iconeAlvo: Icons.search_rounded),
  ],
];

class TelaTutorialIntroducao extends StatefulWidget {
  const TelaTutorialIntroducao(
      {super.key,
      this.autoplay = true,
      this.telasReais,
      this.etapas,
      this.acoes,
      this.rotulo = 'INTRODUÇÃO'});
  final bool autoplay;

  /// Etapas e acoes do tutorial. Sem elas, o padrao e a
  /// introducao refeita. O Vade Mecum completo passa as 9
  /// fases dele no mesmo motor aprovado, sem duplicar player.
  final List<_EtapaIntroducao>? etapas;
  final List<List<_AcaoTutorial>>? acoes;
  final String rotulo;

  /// Uma tela real viva por etapa, no formato de celular
  /// inteiro, com o painel de cima e o rodape reais. E o
  /// conserto do recorte antigo, que comecava no carrossel
  /// de Pratique e fixe, sem o painel, e expandia a foto
  /// fora do formato de celular.
  final List<Widget>? telasReais;
  @override
  State<TelaTutorialIntroducao> createState() =>
      _TelaTutorialIntroducaoState();
}

class _TelaTutorialIntroducaoState extends State<TelaTutorialIntroducao>
    with SingleTickerProviderStateMixin {
  final _narracao = AudioPlayer();
  final _fundoAudio = AudioPlayer();

  /// Ferramenta propria de gravacao ligada ao palco. Parada
  /// ela nao custa nada e o palco fica pronto para gravar
  /// os quadros reais desta tela quando o tour for refeito.
  final _gravador = GravadorTelaTutorial();
  late final AnimationController _movimento;
  StreamSubscription<void>? _fim;
  // Sem player no rodape, se o audio falhar a etapa avanca
  // sozinha no tempo dela, para ninguem ficar preso na tela.
  Timer? _avancoSemAudio;
  int _etapa = 0;
  // Direcao da troca de etapa: 1 avancando, a tela nova
  // entra da direita; -1 voltando, entra da esquerda.
  int _direcao = 1;
  bool _tocando = false;
  // Pausa explicita pelo toque: so ela mostra o botao de
  // player sobre o molde. Nullable pelo hot reload do
  // preview, igual aos outros campos novos de State ja
  // montado. Sem autoplay, nasce pausado e o botao aparece.
  bool? _pausadoGuardado;
  bool get _pausado => _pausadoGuardado ?? !_tocando;
  set _pausado(bool valor) => _pausadoGuardado = valor;
  bool _terminou = false;
  bool _audioFalhou = false;
  // Molde de celular e rolagem ja aplicada na etapa atual,
  // para a tela real viva rolar uma vez por etapa ate a
  // secao explicada, sem lutar com a transicao.
  // Uma chave por etapa: na transicao a etapa antiga e a
  // nova ficam montadas juntas e chave global repetida
  // derrubaria a tela.
  late final _moldeKeys =
      List.generate(_etapas.length, (_) => GlobalKey());
  // Posicoes reais de rolagem dentro do molde, achadas na
  // tela viva e reaplicadas a cada quadro da narracao pela
  // linha do tempo de acoes. Nullable e limpo a cada troca
  // de etapa, tambem pelo hot reload do preview.
  ScrollPosition? _posicaoVertical;
  // Alvos medidos no elemento real da etapa atual, por
  // indice da acao, regra 621. Nullable pelo hot reload.
  Map<int, Offset>? _alvosMedidosGuardado;
  Map<int, Offset> get _alvosMedidos =>
      _alvosMedidosGuardado ??= <int, Offset>{};
  List<ScrollPosition>? _posicoesHorizontais;
  List<double>? _centrosHorizontais;
  int? _acaoAplicada;
  // FPS do tutorial, ordem de Mason em 2026-12-19 depois de
  // travar: a descoberta das rolagens varre a arvore inteira
  // da tela viva, entao ela roda uma vez por acao e no
  // maximo algumas tentativas espacadas enquanto os dados
  // carregam, nunca a cada quadro. Antes, etapa sem
  // rolagem vertical descoberta varria a arvore 60 vezes
  // por segundo e derrubava o FPS. Nullable pelo hot
  // reload do preview, igual aos outros campos novos.
  bool? _posicoesDescobertasGuardado;
  bool get _posicoesDescobertas => _posicoesDescobertasGuardado ?? false;
  set _posicoesDescobertas(bool valor) =>
      _posicoesDescobertasGuardado = valor;
  int? _tentativasDescobertaGuardado;
  int get _tentativasDescoberta => _tentativasDescobertaGuardado ?? 0;
  set _tentativasDescoberta(int valor) =>
      _tentativasDescobertaGuardado = valor;
  double? _ultimaDescobertaT;
  double? _ultimoTAplicado;
  // Tempo do topo so muda uma vez por segundo: notificador
  // proprio para o texto nao reconstruir a cada quadro do
  // relogio da narracao.
  ValueNotifier<int>? _segundoTempoGuardado;
  ValueNotifier<int> get _segundoTempo =>
      _segundoTempoGuardado ??= ValueNotifier<int>(0);
  // Balde de rolagem proprio por etapa, isolado da casca de
  // verdade atras do tutorial. Sem isto a tela embutida
  // herdava a posicao guardada da tela real e ja nascia
  // rolada no Pratique e fixe, sem o painel de cima.
  // Nullable pelo hot reload do preview, igual aos outros
  // campos novos de State ja montado.
  List<PageStorageBucket>? _baldesGuardados;
  List<PageStorageBucket> get _baldes => _baldesGuardados ??=
      List.generate(_etapas.length, (_) => PageStorageBucket());

  List<_EtapaIntroducao> get _etapas =>
      widget.etapas ?? _etapasIntroducao;
  _EtapaIntroducao get _atual => _etapas[_etapa];

  // Tempo do tutorial para a pessoa verificar, ordem de
  // Mason em 2026-12-19: decorrido sobre o total, somando
  // as narracoes de todas as etapas, andando junto com o
  // relogio da narracao e congelando na pausa.
  Duration get _tempoTotal => _etapas.fold(
      Duration.zero, (soma, etapa) => soma + etapa.duracao);
  Duration get _tempoDecorrido {
    if (_terminou) return _tempoTotal;
    var soma = Duration.zero;
    for (var i = 0; i < _etapa; i++) {
      soma += _etapas[i].duracao;
    }
    return soma + _atual.duracao * _movimento.value;
  }

  void _atualizarSegundoTempo() {
    final segundo = _tempoDecorrido.inSeconds;
    if (_segundoTempo.value != segundo) _segundoTempo.value = segundo;
  }

  String _formatarTempo(Duration tempo) {
    final segundos = tempo.inSeconds;
    return '${segundos ~/ 60}:${(segundos % 60).toString().padLeft(2, '0')}';
  }

  @override
  void initState() {
    super.initState();
    // Sem listener com setState: antes cada quadro
    // reconstruia a pagina inteira, legenda e tudo, e era
    // isso que tirava a fluidez. Agora so o palco ouve o
    // relogio, pelo AnimatedBuilder dele. Sem player nem
    // rodape embaixo, ordem de Mason em 2026-12-19.
    _movimento =
        AnimationController(vsync: this, duration: _atual.duracao);
    // A tela reproduz o que a narracao fala: cada quadro do
    // relogio aplica a acao daquele instante na rolagem
    // real dentro do molde.
    _movimento.addListener(_aplicarAcoesNaTela);
    _fim = _narracao.processingStateStream
        .where((estado) => estado == ProcessingState.completed)
        .listen((_) => _proxima(auto: true));
    if (widget.autoplay) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _tocarEtapa());
    }
  }

  @override
  void dispose() {
    _avancoSemAudio?.cancel();
    _fim?.cancel();
    _movimento.dispose();
    _segundoTempoGuardado?.dispose();
    _gravador.limpar();
    _narracao.dispose();
    _fundoAudio.dispose();
    super.dispose();
  }

  Future<void> _tocarEtapa() async {
    _avancoSemAudio?.cancel();
    if (!mounted) return;
    setState(() {
      _tocando = true;
      _pausado = false;
      _terminou = false;
      _audioFalhou = false;
    });
    // FPS, ordem de Mason em 2026-12-19: o gravador nao
    // captura mais durante a reproducao. Capturar o molde
    // inteiro 6 vezes por segundo forcava raster e leitura
    // de volta da GPU no meio da animacao e travava o
    // tutorial, e nenhum quadro gravado era usado na tela.
    // A ferramenta continua ligada ao palco pelo
    // RepaintBoundary, que isola a pintura do molde, e
    // volta a gravar so quando houver uso real dos quadros.
    _posicaoVertical = null;
    _alvosMedidos.clear();
    _posicoesHorizontais = null;
    _centrosHorizontais = null;
    _acaoAplicada = null;
    _posicoesDescobertas = false;
    _tentativasDescoberta = 0;
    _ultimaDescobertaT = null;
    _ultimoTAplicado = null;
    _gravador.limpar();
    _movimento
      ..duration = _atual.duracao
      ..forward(from: 0);
    try {
      await _fundoAudio.setAsset(
          'assets/tutoriais/introducao/fundo.mp3');
      await _fundoAudio.setLoopMode(LoopMode.one);
      await _fundoAudio.setVolume(0.055);
      unawaited(_fundoAudio.play());
      await _narracao.setAsset(_atual.audio);
      await _narracao.play();
    } catch (_) {
      // Sem audio e sem player no rodape, o dedo continua no
      // tempo da etapa e ela avanca sozinha no fim do tempo.
      // Nunca tela morta nem pessoa presa sem botao.
      if (!mounted) return;
      setState(() {
        _tocando = false;
        // Avancando sem audio nao e pausa: sem botao de
        // player ate a pessoa tocar e pausar de verdade.
        _pausado = false;
        _audioFalhou = true;
      });
      final restante = _atual.duracao * (1 - _movimento.value);
      _avancoSemAudio?.cancel();
      _avancoSemAudio = Timer(restante, () => _proxima(auto: true));
    }
  }

  Future<void> _pausarOuContinuar() async {
    if (_terminou) {
      setState(() {
        _direcao = -1;
        _etapa = 0;
      });
      await _tocarEtapa();
      return;
    }
    if (_avancoSemAudio?.isActive ?? false) {
      // Tocou para pausar durante o avanco sem audio: para o
      // relogio junto. O proximo toque retoma e reagenda.
      _avancoSemAudio?.cancel();
      _movimento.stop();
      if (mounted) {
        setState(() {
          _tocando = false;
          _pausado = true;
        });
      }
      return;
    }
    if (_tocando) {
      _avancoSemAudio?.cancel();
      _gravador.parar();
      await _narracao.pause();
      await _fundoAudio.pause();
      _movimento.stop();
      if (mounted) {
        setState(() {
          _tocando = false;
          _pausado = true;
        });
      }
    } else {
      if (_movimento.value == 0) {
        await _tocarEtapa();
      } else {
        _movimento.forward();
        unawaited(_fundoAudio.play());
        unawaited(_narracao.play());
        if (_audioFalhou) {
          final restante = _atual.duracao * (1 - _movimento.value);
          _avancoSemAudio?.cancel();
          _avancoSemAudio = Timer(restante, () => _proxima(auto: true));
        }
        if (mounted) {
          setState(() {
            _tocando = true;
            _pausado = false;
          });
        }
      }
    }
  }

  Future<void> _irPara(int etapa) async {
    _avancoSemAudio?.cancel();
    _gravador.parar();
    // Cada entrada na etapa grava do comeco: topo primeiro,
    // painel inteiro, e so depois a rolagem ate a secao.
    // Sem resetar, voltar para uma etapa ja visitada nunca
    // rolava de novo e a tela ficava onde tinha parado.
    _posicaoVertical = null;
    _posicoesHorizontais = null;
    _centrosHorizontais = null;
    _acaoAplicada = null;
    _posicoesDescobertas = false;
    _tentativasDescoberta = 0;
    _ultimaDescobertaT = null;
    _ultimoTAplicado = null;
    await _narracao.stop();
    if (!mounted) return;
    setState(() {
      final destino = etapa.clamp(0, _etapas.length - 1);
      _direcao = destino >= _etapa ? 1 : -1;
      _etapa = destino;
      _terminou = false;
      _tocando = false;
      _pausado = !widget.autoplay;
    });
    _movimento
      ..duration = _atual.duracao
      ..value = 0;
    _atualizarSegundoTempo();
    if (widget.autoplay) await _tocarEtapa();
  }

  Future<void> _proxima({bool auto = false}) async {
    if (!mounted) return;
    if (_etapa >= _etapas.length - 1) {
      _gravador.parar();
      await _fundoAudio.stop();
      _movimento.stop();
      _atualizarSegundoTempo();
      if (mounted) {
        setState(() {
          _tocando = false;
          _pausado = true;
          _terminou = true;
        });
      }
      return;
    }
    await _irPara(_etapa + 1);
  }

  @override
  Widget build(BuildContext context) {
    final etapa = _atual;
    final reduzido = MediaQuery.disableAnimationsOf(context);
    // Texto direto e responsivo, ordem de Mason em
    // 2026-12-19: em tela baixa, estreita ou com fonte
    // ampliada o topo encolhe e sobra altura para o molde.
    final tamanhoTela = MediaQuery.sizeOf(context);
    final compacto = tamanhoTela.height < 760 ||
        tamanhoTela.width < 380 ||
        MediaQuery.textScalerOf(context).scale(1) > 1.15;
    return Scaffold(
      backgroundColor: const Color(0xFF17181C),
      body: Stack(children: [
        // Imagem de fundo juridica atras do molde, ordem de
        // Mason em 2026-12-19: nada de fundo preto morto. A
        // imagem entra em cover, escurecida so atras do
        // molde para o titulo e a legenda lerem bem, e
        // desliza de leve a cada etapa, sem zoom na tela do
        // aplicativo dentro do molde.
        Positioned.fill(
          child: AnimatedScale(
            key: const Key('tutorial-introducao-fundo-animado'),
            scale: reduzido ? 1 : 1.04 + _etapa * 0.004,
            duration: reduzido
                ? Duration.zero
                : const Duration(milliseconds: 900),
            curve: Curves.easeOutCubic,
            child: Image.asset(
              'assets/images/hero-pillars-desktop.webp',
              key: const Key('tutorial-introducao-fundo-imagem'),
              fit: BoxFit.cover,
              alignment: Alignment(-0.35 + _etapa * 0.10, 0),
              filterQuality: FilterQuality.medium,
              cacheWidth: 900,
              errorBuilder: (_, __, ___) =>
                  const ColoredBox(color: Color(0xFF17181C)),
            ),
          ),
        ),
        Positioned.fill(
          child: AnimatedContainer(
            key: const Key('tutorial-introducao-fundo-brilho'),
            duration: reduzido
                ? Duration.zero
                : const Duration(milliseconds: 700),
            curve: Curves.easeOutCubic,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Colors.black.withValues(alpha: 0.62),
                  etapa.cor.withValues(alpha: 0.20),
                  Colors.black.withValues(alpha: 0.78),
                ],
                stops: const [0, 0.45, 1],
              ),
            ),
          ),
        ),
        SafeArea(
          child: Column(children: [
          Padding(
            padding: EdgeInsets.fromLTRB(
                12, compacto ? 2 : 8, 12, compacto ? 2 : 6),
            child: Row(children: [
              IconButton(
                key: const Key('tutorial-introducao-fechar'),
                tooltip: 'Fechar tutorial',
                visualDensity: VisualDensity.compact,
                onPressed: () => Navigator.of(context).maybePop(),
                icon: const Icon(Icons.close, color: Colors.white),
              ),
              Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('${widget.rotulo} · ${_etapa + 1} DE ${_etapas.length}',
                          style: TextStyle(
                              color: etapa.cor,
                              fontSize: compacto ? 10 : 11,
                              fontWeight: FontWeight.w600,
                              letterSpacing: 1.4)),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(etapa.titulo,
                            maxLines: 1,
                            style: TextStyle(
                              color: Colors.white,
                              fontFamily: 'PlayfairDisplay',
                              fontSize: compacto ? 19 : 22,
                              fontWeight: FontWeight.w400)),
                      ),
                      SizedBox(height: compacto ? 4 : 7),
                      // Pontos dinamicos no topo: a etapa atual
                      // estica na cor dela. Nao e player nem
                      // rodape, so mostra onde a pessoa esta.
                      Row(children: [
                        Row(
                        key: const Key(
                            'tutorial-introducao-pontos'),
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          for (var i = 0;
                              i < _etapas.length;
                              i++)
                            AnimatedContainer(
                              duration: reduzido
                                  ? Duration.zero
                                  : const Duration(
                                      milliseconds: 420),
                              curve: Curves.easeOutCubic,
                              margin:
                                  const EdgeInsets.only(right: 5),
                              width: i == _etapa ? 22 : 7,
                              height: 7,
                              decoration: BoxDecoration(
                                color: i == _etapa
                                    ? etapa.cor
                                    : Colors.white
                                        .withValues(alpha: 0.32),
                                borderRadius:
                                    BorderRadius.circular(999),
                              ),
                            ),
                        ],
                        ),
                        const Spacer(),
                        ValueListenableBuilder<int>(
                          valueListenable: _segundoTempo,
                          builder: (context, segundo, _) => Text(
                            '${_formatarTempo(Duration(seconds: segundo))} / ${_formatarTempo(_tempoTotal)}',
                            key: const Key(
                                'tutorial-introducao-tempo'),
                            style: TextStyle(
                                color: Colors.white
                                    .withValues(alpha: 0.85),
                                fontSize: compacto ? 11 : 12,
                                fontWeight: FontWeight.w400,
                                fontFeatures: const [
                                  FontFeature.tabularFigures()
                                ]),
                          ),
                        ),
                      ]),
                    ]),
              ),
            ]),
          ),
          // Legenda no topo, sempre dizendo para que serve.
          Container(
            key: const Key('tutorial-introducao-legenda-topo'),
            margin: EdgeInsets.fromLTRB(
                12, 0, 12, compacto ? 6 : 8),
            padding: EdgeInsets.fromLTRB(
                11, compacto ? 7 : 9, 11, compacto ? 8 : 10),
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.72),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: etapa.cor.withValues(alpha: 0.65)),
            ),
            child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.lightbulb_outline,
                      color: etapa.cor, size: compacto ? 17 : 19),
                  const SizedBox(width: 7),
                  Expanded(
                    child: AnimatedSwitcher(
                      duration: reduzido
                          ? Duration.zero
                          : const Duration(milliseconds: 420),
                      switchInCurve: Curves.easeOutCubic,
                      switchOutCurve: Curves.easeInCubic,
                      transitionBuilder: (child, animation) =>
                          FadeTransition(
                        opacity: animation,
                        child: SlideTransition(
                          position: Tween<Offset>(
                                  begin: Offset(
                                      0.04 * _direcao, 0),
                                  end: Offset.zero)
                              .animate(animation),
                          child: child,
                        ),
                      ),
                      child: Text(
                        etapa.paraQueServe,
                        key: ValueKey<int>(_etapa),
                        maxLines: compacto ? 3 : 4,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                            color: Colors.white,
                            fontSize: compacto ? 12.5 : 13.5,
                            height: 1.25),
                      ),
                    ),
                  ),
                ]),
          ),

          // Capitulos tocaveis com nome e tempo de inicio,
          // ordem de Wesley em 2026-12-23: a pessoa pula
          // direto para a fase que quer rever, sem assistir
          // tudo de novo. Rolando de lado, sem roubar a
          // altura do molde alem de uma fileira fina.
          SizedBox(
            height: compacto ? 30 : 34,
            child: ListView.separated(
              key: const Key('tutorial-capitulos'),
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              itemCount: _etapas.length,
              separatorBuilder: (_, __) => const SizedBox(width: 6),
              itemBuilder: (context, i) {
                var inicio = Duration.zero;
                for (var j = 0; j < i; j++) {
                  inicio += _etapas[j].duracao;
                }
                final atual = i == _etapa;
                return Semantics(
                  button: true,
                  label:
                      'Capítulo ${i + 1}: ${_etapas[i].titulo}, começa em ${_formatarTempo(inicio)}',
                  child: Material(
                    color: atual
                        ? _etapas[i].cor
                        : Colors.black.withValues(alpha: 0.62),
                    shape: StadiumBorder(
                      side: BorderSide(
                          color: _etapas[i].cor.withValues(alpha: 0.8)),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: InkWell(
                      key: Key('tutorial-capitulo-$i'),
                      onTap: () => _irPara(i),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 6),
                        child: Text(
                          '${i + 1}. ${_etapas[i].titulo} · ${_formatarTempo(inicio)}',
                          style: TextStyle(
                              color: Colors.white,
                              fontSize: compacto ? 11 : 12,
                              fontWeight: atual
                                  ? FontWeight.w400
                                  : FontWeight.w400),
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 6),
          Expanded(
            // Sem player nem rodape embaixo tocando, ordem de
            // Mason em 2026-12-19: nada ocupando a base. Toque
            // na tela pausa e so entao o botao de player
            // aparece sobre o molde; tocar nele continua e o
            // botao some. Arrastar de lado troca de etapa.
            child: Semantics(
              button: true,
              onTap: _pausarOuContinuar,
              label: _terminou
                  ? 'Assistir ao tutorial de novo'
                  : _tocando
                      ? 'Pausar tutorial'
                      : 'Continuar tutorial',
              child: GestureDetector(
                key: const Key('tutorial-introducao-toque-tela'),
                behavior: HitTestBehavior.opaque,
                onTap: _pausarOuContinuar,
                onHorizontalDragEnd: (detalhes) {
                  final velocidade = detalhes.primaryVelocity ?? 0;
                  if (velocidade < -250) {
                    _proxima();
                  } else if (velocidade > 250 && _etapa > 0) {
                    _irPara(_etapa - 1);
                  }
                },
                child: Stack(fit: StackFit.expand, children: [
                Positioned.fill(
                // Transicao animada entre etapas: a tela nova
            // desliza entrando na direcao do avanco ou da
            // volta e a antiga desliza saindo, com opacidade
            // cruzada. Durante a etapa a tela fica parada e
            // nitida, sem zoom e sem circulo por cima. Com
            // reducao de movimento a troca e instantanea.
            child: AnimatedSwitcher(
              key: const Key('tutorial-introducao-transicao'),
              duration: MediaQuery.disableAnimationsOf(context)
                  ? Duration.zero
                  : const Duration(milliseconds: 450),
              switchInCurve: Curves.easeOutCubic,
              switchOutCurve: Curves.easeInCubic,
              transitionBuilder: (child, animation) {
                final entrando =
                    child.key == ValueKey<int>(_etapa);
                final inicio = Offset(
                    (entrando ? 0.12 : -0.08) * _direcao, 0);
                return FadeTransition(
                  opacity: animation,
                  child: SlideTransition(
                    position: Tween<Offset>(
                            begin: inicio, end: Offset.zero)
                        .animate(animation),
                    child: ScaleTransition(
                      scale: Tween<double>(
                              begin: entrando ? 0.965 : 1.02,
                              end: 1)
                          .animate(animation),
                      child: child,
                    ),
                  ),
                );
              },
                child: KeyedSubtree(
                  key: ValueKey<int>(_etapa),
                  child: _telaReal(etapa, _etapa),
                ),
              ),
                ),
                // Botao de player so na pausa pelo toque, ou
                // no fim para assistir de novo. Tocando, ele
                // some e nao rouba altura nem toque do molde.
                Positioned.fill(
                  child: IgnorePointer(
                    ignoring: !_pausado && !_terminou,
                    child: AnimatedOpacity(
                      opacity: _pausado || _terminou ? 1 : 0,
                      duration: reduzido
                          ? Duration.zero
                          : const Duration(milliseconds: 220),
                      curve: Curves.easeOutCubic,
                      child: Center(
                        child: AnimatedScale(
                          scale: _pausado || _terminou ? 1 : 0.88,
                          duration: reduzido
                              ? Duration.zero
                              : const Duration(milliseconds: 260),
                          curve: Curves.easeOutBack,
                          child: Semantics(
                            button: true,
                            label: _terminou
                                ? 'Assistir ao tutorial de novo'
                                : 'Continuar tutorial',
                            child: Material(
                              color: Colors.black
                                  .withValues(alpha: 0.82),
                              shape: StadiumBorder(
                                side: BorderSide(
                                    color: etapa.cor, width: 1.4),
                              ),
                              child: InkWell(
                                key: const Key(
                                    'tutorial-introducao-player-pausado'),
                                customBorder: const StadiumBorder(),
                                onTap: _pausarOuContinuar,
                                child: Padding(
                                  padding: const EdgeInsets.fromLTRB(
                                      18, 12, 22, 12),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        _terminou
                                            ? Icons.replay
                                            : Icons.play_arrow,
                                        color: etapa.cor,
                                        size: 30,
                                      ),
                                      const SizedBox(width: 6),
                                      Text(
                                        _terminou
                                            ? 'Assistir de novo'
                                            : 'Continuar',
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 16,
                                          fontWeight: FontWeight.w400,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                ]),
            ),
          ),
          ),
          ]),
        ),
      ]),
    );
  }

  double _trecho(double t, double inicio, double fim,
      [Curve curva = Curves.easeInOut]) {
    if (fim <= inicio) return t >= fim ? 1 : 0;
    return curva.transform(((t - inicio) / (fim - inicio)).clamp(0.0, 1.0));
  }

  List<_AcaoTutorial> get _acoes =>
      (widget.acoes ?? _acoesIntroducao)[_etapa];

  double _progressoAcao(_AcaoTutorial acao, double t) =>
      _trecho(t, acao.inicio, acao.fim, Curves.easeInOut);

  // Valor acumulado de um tipo de acao no instante t da
  // narracao: antes da acao vale o alvo anterior, durante
  // ela interpola ate o alvo e depois segura o alvo. E
  // assim que a tela anda junto com a frase falada.
  double _valorAcumulado(_TipoAcaoTutorial tipo, int grupo, double t) {
    var anterior = 0.0;
    for (final acao in _acoes) {
      if (acao.tipo != tipo || acao.grupo != grupo) continue;
      if (t < acao.inicio) return anterior;
      if (t <= acao.fim) {
        return anterior +
            (acao.valor - anterior) * _progressoAcao(acao, t);
      }
      anterior = acao.valor;
    }
    return anterior;
  }

  int _indiceAcaoAtual(double t) {
    var atual = -1;
    for (var i = 0; i < _acoes.length; i++) {
      if (t >= _acoes[i].inicio) atual = i;
    }
    return atual;
  }

  // Acha as rolagens reais dentro do molde: a vertical
  // maior e todos os carrosseis horizontais, com o centro
  // de cada um em fracao da altura do molde para escolher
  // o carrossel que esta na altura do dedo.
  void _descobrirPosicoes() {
    final contexto = _moldeKeys[_etapa].currentContext;
    if (contexto == null) return;
    final molde = contexto.findRenderObject();
    if (molde is! RenderBox || !molde.hasSize) return;
    final topoMolde = molde.localToGlobal(Offset.zero).dy;
    ScrollPosition? vertical;
    final horizontais = <ScrollPosition>[];
    final centros = <double>[];
    void visitar(Element elemento) {
      final estado = elemento is StatefulElement ? elemento.state : null;
      if (estado is ScrollableState &&
          estado.position.hasContentDimensions &&
          estado.position.maxScrollExtent > 50) {
        if (estado.position.axis == Axis.vertical) {
          if (vertical == null ||
              estado.position.maxScrollExtent >
                  vertical!.maxScrollExtent) {
            vertical = estado.position;
          }
        } else {
          final caixa = estado.context.findRenderObject();
          if (caixa is RenderBox && caixa.hasSize) {
            final centro = caixa.localToGlobal(
                Offset(caixa.size.width / 2, caixa.size.height / 2));
            horizontais.add(estado.position);
            centros.add((centro.dy - topoMolde) / molde.size.height);
          }
        }
      }
      elemento.visitChildElements(visitar);
    }

    contexto.visitChildElements(visitar);
    // currentContext e BuildContext, o elemento vivo e ele mesmo,
    // regra 624: converter antes de medir, sem cast forcado.
    if (contexto is Element) _medirAlvos(contexto, molde);
    _posicaoVertical = vertical;
    _posicoesHorizontais = horizontais;
    _centrosHorizontais = centros;
  }

  // Mede o centro real de cada elemento tocado da etapa,
  // regra 621: procura o texto ou icone da acao na arvore
  // viva dentro do molde e guarda a posicao em fracao do
  // molde. Entre ocorrencias repetidas vale a mais perto
  // da reserva, para o rotulo do rodape nao casar com um
  // titulo igual no meio da tela. Fora do molde nao conta.
  void _medirAlvos(Element contexto, RenderBox molde) {
    final origemMolde = molde.localToGlobal(Offset.zero);
    final candidatos = <int, List<Offset>>{};
    void visitar(Element elemento) {
      final widget = elemento.widget;
      for (var i = 0; i < _acoes.length; i++) {
        final acao = _acoes[i];
        if (acao.tipo != _TipoAcaoTutorial.tocar) continue;
        final casaTexto = acao.textoAlvo != null &&
            widget is Text &&
            (widget.data ?? '')
                .toLowerCase()
                .contains(acao.textoAlvo!.toLowerCase());
        final casaIcone = acao.iconeAlvo != null &&
            widget is Icon &&
            widget.icon == acao.iconeAlvo;
        if (!casaTexto && !casaIcone) continue;
        final caixa = elemento.findRenderObject();
        if (caixa is! RenderBox || !caixa.hasSize) continue;
        final centro = caixa.localToGlobal(
            Offset(caixa.size.width / 2, caixa.size.height / 2));
        final fracao = Offset(
            (centro.dx - origemMolde.dx) / molde.size.width,
            (centro.dy - origemMolde.dy) / molde.size.height);
        if (fracao.dx < 0.02 ||
            fracao.dx > 0.98 ||
            fracao.dy < 0.02 ||
            fracao.dy > 0.98) {
          continue;
        }
        (candidatos[i] ??= []).add(fracao);
      }
      elemento.visitChildElements(visitar);
    }

    contexto.visitChildElements(visitar);
    candidatos.forEach((i, lista) {
      final reserva = _acoes[i].alvo ?? _atual.dedo;
      lista.sort((a, b) =>
          (a - reserva).distance.compareTo((b - reserva).distance));
      _alvosMedidos[i] = lista.first;
    });
  }

  // Motor da reproducao: a cada quadro do relogio da
  // narracao, aplica na tela real viva a acao daquele
  // instante. Deslize para o lado desliza o carrossel de
  // verdade, descer desce a pagina de verdade, tudo junto
  // com o dedo e com a frase. Pausar congela o relogio e
  // a tela congela junto, no mesmo ponto.
  void _aplicarAcoesNaTela() {
    if (!mounted) return;
    _atualizarSegundoTempo();
    if (widget.telasReais == null) return;
    final reduzido = MediaQuery.disableAnimationsOf(context);
    final t = reduzido ? 0.60 : _movimento.value;
    // Mesmo instante ja aplicado, por exemplo pausado: nada
    // de trabalho por quadro.
    if (_ultimoTAplicado == t && _posicoesDescobertas) return;
    final indice = _indiceAcaoAtual(t);
    if (_acaoAplicada != indice) {
      _acaoAplicada = indice;
      _posicoesDescobertas = false;
      _tentativasDescoberta = 0;
      _ultimaDescobertaT = null;
    }
    if (!_posicoesDescobertas &&
        _tentativasDescoberta < 8 &&
        (_ultimaDescobertaT == null ||
            // Build 176 erro 4: em movimento reduzido t e
            // fixo, entao esperar t mudar nunca repetia a
            // descoberta e a tela viva ficava parada se a
            // primeira tentativa pegasse o molde sem layout.
            reduzido ||
            (t - _ultimaDescobertaT!).abs() > 0.025)) {
      _ultimaDescobertaT = t;
      _tentativasDescoberta++;
      _descobrirPosicoes();
      _posicoesDescobertas = _posicaoVertical != null ||
          (_posicoesHorizontais?.isNotEmpty ?? false);
    }
    _ultimoTAplicado = t;
    final vertical = _posicaoVertical;
    if (vertical != null && vertical.hasPixels) {
      final alvo = min(
          _valorAcumulado(_TipoAcaoTutorial.rolar, 0, t),
          vertical.maxScrollExtent);
      if ((vertical.pixels - alvo).abs() > 0.5) {
        vertical.jumpTo(alvo);
      }
    }
    // Carrossel da acao mais recente: o que esta na altura
    // do dedo dentro do molde e o que a narracao cita.
    _AcaoTutorial? ultima;
    for (final acao in _acoes) {
      if (acao.tipo == _TipoAcaoTutorial.carrossel && t >= acao.inicio) {
        ultima = acao;
      }
    }
    final horizontais = _posicoesHorizontais;
    final centros = _centrosHorizontais;
    if (ultima != null &&
        horizontais != null &&
        centros != null &&
        horizontais.isNotEmpty) {
      var escolhido = 0;
      var menorDistancia = double.infinity;
      for (var i = 0; i < horizontais.length; i++) {
        final distancia = (centros[i] - _atual.dedo.dy).abs();
        if (distancia < menorDistancia) {
          menorDistancia = distancia;
          escolhido = i;
        }
      }
      final posicao = horizontais[escolhido];
      if (posicao.hasPixels) {
        final fracao =
            _valorAcumulado(_TipoAcaoTutorial.carrossel, ultima.grupo, t);
        final alvo = fracao * posicao.maxScrollExtent;
        if ((posicao.pixels - alvo).abs() > 0.5) {
          posicao.jumpTo(alvo);
        }
      }
    }
  }

  // Posicao do dedo dentro de uma acao, andando junto com
  // a tela: arrastando para cima a pagina desce, arrastando
  // para a esquerda o carrossel desliza, tocando ele para
  // no alvo e achata na pressao.
  Offset _posicaoDedoAcao(_EtapaIntroducao etapa, _AcaoTutorial acao,
      double progresso,
      [int indice = -1]) {
    switch (acao.tipo) {
      case _TipoAcaoTutorial.rolar:
        return Offset(0.72, 0.80 - 0.34 * progresso);
      case _TipoAcaoTutorial.carrossel:
        return Offset(
            0.84 - 0.54 * progresso, etapa.dedo.dy.clamp(0.20, 0.72));
      case _TipoAcaoTutorial.tocar:
        // Ponta no elemento real medido, reserva so sem medida.
        return _alvosMedidos[indice] ?? acao.alvo ?? etapa.dedo;
    }
  }

  Offset _dedoGravacao(_EtapaIntroducao etapa, double t) {
    final acoes = _acoes;
    if (acoes.isEmpty) return etapa.dedo;
    for (var i = 0; i < acoes.length; i++) {
      final acao = acoes[i];
      if (t < acao.inicio) {
        // Entre uma acao e outra o dedo viaja do fim da
        // anterior ate o comeco da proxima, sem teleporte.
        final destino = _posicaoDedoAcao(etapa, acao, 0, i);
        if (i == 0) {
          final entrada = _trecho(t, 0, acao.inicio, Curves.easeOut);
          final partida =
              Offset(destino.dx, min(0.97, destino.dy + 0.18));
          return Offset.lerp(partida, destino, entrada)!;
        }
        final anterior = acoes[i - 1];
        final origem = _posicaoDedoAcao(etapa, anterior, 1, i - 1);
        final viagem =
            _trecho(t, anterior.fim, acao.inicio, Curves.easeInOut);
        return Offset.lerp(origem, destino, viagem)!;
      }
      if (t <= acao.fim) {
        return _posicaoDedoAcao(etapa, acao, _progressoAcao(acao, t), i);
      }
    }
    return _posicaoDedoAcao(etapa, acoes.last, 1, acoes.length - 1);
  }

  // Pressao do dedo so dentro da acao de tocar, achatando
  // no meio do toque igual ao tutorial do Vade.
  double _pressaoToque(double t) {
    for (final acao in _acoes) {
      if (acao.tipo == _TipoAcaoTutorial.tocar &&
          t >= acao.inicio &&
          t <= acao.fim) {
        return sin(pi * _progressoAcao(acao, t));
      }
    }
    return 0;
  }

  Widget _telaReal(_EtapaIntroducao etapa, int indice) {
    return LayoutBuilder(builder: (context, caixa) {
      // Molde de celular de verdade, ordem de Mason em
      // 2026-12-19 depois do print comecando no carrossel
      // de Pratique e fixe: formato fixo de celular, 390
      // por 844, igual em todas as etapas, sem expandir a
      // captura recortada para a largura toda. Dentro do
      // molde vai a tela real viva inteira, com o painel
      // de cima e o rodape, rolando ate a secao explicada.
      final palco = tamanhoProporcional(
          Size(caixa.maxWidth, caixa.maxHeight), 390 / 844);
      final largura = palco.width;
      final altura = palco.height;
      final reduzido = MediaQuery.disableAnimationsOf(context);
      return Center(
        child: Semantics(
          label: 'Tour guiado na tela do aplicativo',
          child: PalcoGravacaoTutorial(
            gravador: _gravador,
            child: Container(
              key: _moldeKeys[indice],
              width: largura,
              height: altura,
              decoration: BoxDecoration(
                color: _fundo,
                borderRadius: BorderRadius.circular(36), 
                border:
                    Border.all(color: const Color(0xFF454A57), width: 2),
                boxShadow: const [
                  BoxShadow(
                      color: Color(0x99000000),
                      blurRadius: 28,
                      offset: Offset(0, 14)),
                ],
              ),
              clipBehavior: Clip.antiAlias,
              child: AnimatedBuilder(
                key: const Key('tutorial-introducao-gravacao'),
                animation: _movimento,
                // FPS: a tela real viva vai como child em
                // cache e constroi uma vez por etapa. Antes
                // ela nascia dentro do builder e a casca
                // inteira do aplicativo reconstruia a cada
                // quadro do relogio, que era o travamento.
                // So dedo e rastro ouvem o relogio agora, e o
                // RepaintBoundary proprio da tela viva impede
                // o dedo de repintar a tela toda ao viajar.
                child: RepaintBoundary(
                  child: SizedBox.expand(
                        key: const Key(
                            'tutorial-introducao-tela-sem-zoom'),
                        child: (widget.telasReais != null &&
                                indice < widget.telasReais!.length)
                            ? IgnorePointer(
                                child: ExcludeSemantics(
                                  child: FittedBox(
                                    fit: BoxFit.contain,
                                    child: SizedBox(
                                      width: 390,
                                      height: 844,
                                      child: PageStorage(
                                        bucket: _baldes[indice],
                                        child: MediaQuery(
                                          data: MediaQuery.of(context)
                                              .copyWith(
                                            size: const Size(390, 844),
                                            padding: EdgeInsets.zero,
                                            viewPadding: EdgeInsets.zero,
                                            disableAnimations: true,
                                          ),
                                          child: KeyedSubtree(
                                            key: ValueKey(
                                                'tutorial-tela-real-$indice'),
                                            child: widget
                                                .telasReais![indice],
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              )
                            : SizedBox.expand(
                                child: Image.asset(
                                  etapa.imagem,
                                  key: Key(
                                      'tutorial-introducao-tela-$indice'),
                                  fit: BoxFit.cover,
                                  alignment: Alignment.topCenter,
                                  filterQuality: FilterQuality.high,
                                  cacheWidth: (largura *
                                          MediaQuery.devicePixelRatioOf(
                                              context))
                                      .round()
                                      .clamp(360, 900),
                                  errorBuilder: (_, __, ___) =>
                                      const ColoredBox(
                                          color: Color(0xFF181819),
                                          child: Icon(Icons.phone_iphone,
                                              color: Colors.white54,
                                              size: 54)),
                                ),
                              ),
                      ),
                ),
                builder: (context, telaViva) {
                  final t = reduzido ? 0.60 : _movimento.value;
                  // Tela nitida no tamanho real: sem zoom,
                  // sem veu e sem circulo, anel ou onda
                  // dentro da imagem. So o botao explicado
                  // aparece, sem tag no meio da
                  // imagem, so o dedo viajando ate ele.
                  final dedo =
                      reduzido ? etapa.dedo : _dedoGravacao(etapa, t);
                  final toque = reduzido ? 0.0 : _pressaoToque(t);
                  return Stack(fit: StackFit.expand, children: [
                      telaViva!,
                      // Rastro do dedo em fantasmas do proprio
                      // dedo, sem bolinha nem circulo: mostra o
                      // caminho da animacao sem desenhar nada
                      // por cima do botao explicado.
                      if (!reduzido)
                        for (var i = 3; i >= 1; i--)
                          Builder(builder: (context) {
                            final anterior = _dedoGravacao(
                                etapa, max(0.0, t - 0.016 * i));
                            return Positioned(
                              // Ancora na ponta, regra 621:
                              // a ponta do indicador fica no
                              // alvo, nao o centro do icone.
                              left: (anterior.dx * largura - 17)
                                  .clamp(0.0, max(0.0, largura - 34)),
                              top: (anterior.dy * altura - 3)
                                  .clamp(0.0, max(0.0, altura - 34)),
                              child: IgnorePointer(
                                // Alfa na cor, sem Opacity:
                                // Opacity forca saveLayer a
                                // cada quadro e custa FPS.
                                child: Icon(Icons.touch_app,
                                      key: i == 3
                                          ? const Key(
                                              'tutorial-introducao-rastro')
                                          : null,
                                      color: etapa.cor.withValues(
                                          alpha: 0.30 - 0.08 * i),
                                      size: 34),
                              ),
                            );
                          }),
                      Positioned(
                        // Ancora na ponta, regra 621, correcao
                        // de Wesley em 2026-12-25: antes o
                        // centro do icone ia no alvo e a
                        // rotacao de -0,35 jogava a ponta
                        // para cima e para o lado errado do
                        // botao. Agora a ponta do indicador,
                        // x 0,50 e y 0,08 da caixa de 40,
                        // pousa exatamente no alvo medido e
                        // a mao fica embaixo, lado certo.
                        left: (dedo.dx * largura - 20)
                            .clamp(0.0, max(0.0, largura - 40)),
                        top: (dedo.dy * altura - 3)
                            .clamp(0.0, max(0.0, altura - 40)),
                        child: IgnorePointer(
                          child: Transform.scale(
                            // Pressao do dedo igual ao tutorial
                            // do Vade: achata no toque e volta,
                            // sem onda nem circulo em volta.
                            // Escala ancorada na ponta para a
                            // pressao nao tirar a ponta do alvo.
                            scale: 1 - 0.14 * toque,
                            alignment: const Alignment(0, -0.84),
                            child: Icon(Icons.touch_app,
                                  key: const Key(
                                      'tutorial-introducao-dedo'),
                                  color: Colors.white,
                                  size: 40,
                                  shadows: const [
                                    Shadow(
                                        color: Colors.black87,
                                        blurRadius: 8)
                                  ]),
                          ),
                        ),
                      ),
                    ]);
                },
              ),
            ),
          ),
        ),
      );
    });
  }
}

