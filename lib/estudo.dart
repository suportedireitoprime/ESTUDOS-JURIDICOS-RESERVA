// Etapa 5: estudo, convertido do Vacatio real, mesmo Supabase e R2.
import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'design_vacatio.dart' show PesoNormalSemNegritoForcadoEstudos;
import 'main.dart';
import 'tela_conteudo_legado.dart';
import 'player_audio.dart';
import 'licoes_estrutura.dart';
import 'flashcards_prime_pagina.dart';
import 'questoes_prime_pagina.dart';

export 'questoes_prime_pagina.dart' show TelaQuestoesPrimePagina;
import 'r2_compartilhado.dart';

export 'questoes_flashcards_prime.dart'
    show FiltroFlashcardsPrime, FiltroQuestoesPrime, FlashcardPrime, QuestaoPrime, QuestoesFlashcardsGateway, SupabaseQuestoesFlashcardsGateway, TelaFlashcardsPrime, TelaQuestoesPrime;

class SecaoEstudo {
  const SecaoEstudo(this.titulo, this.subtitulo, this.icone, this.cor);
  final String titulo;
  final String subtitulo;
  final IconData icone;
  final Color cor;
}

// Aprender removido por decisao de Mason (2026-12-16): sem secao,
// sem tela e sem rota. Flashcards, Questoes e Praticar seguem.
const secoesEstudo = <SecaoEstudo>[
  SecaoEstudo('Flashcards', 'Revisão espaçada', Icons.layers_outlined,
      Color(0xFFC7B3FF)),
  SecaoEstudo(
      'Questões', 'Prática comentada', Icons.help_outline, Color(0xFFF9A8A8)),
  SecaoEstudo(
      'Praticar', 'Desafio com placar', Icons.bolt_outlined, Color(0xFFEAB308)),
  SecaoEstudo('Resumos', 'Resumos jurídicos por área', Icons.summarize_outlined,
      Color(0xFF2DD4BF)),
  SecaoEstudo('Chat Horus', 'Pergunte ao mentor jurídico',
      Icons.auto_awesome_outlined, Color(0xFF25D366)),
  SecaoEstudo('Audioaulas', 'Ouça por área do Direito',
      Icons.headphones_outlined, Color(0xFFEC4899)),
];

Widget _tela(BuildContext c, String titulo, IconData icone, Widget filho) =>
    TelaConteudo(titulo: titulo, icone: icone, child: filho);

Widget telaDaSecao(String t) => switch (t) {
      'Questões' => const TelaQuestoes(),
      'Praticar' => const TelaQuestoes(praticar: true),
      'Resumos' => const TelaResumos(),
      'Chat Horus' => const TelaChatHorus(),
      'Audioaulas' => const TelaAudioaulas(),
      _ => const TelaFlashcards(),
    };

/// Entrada unica de Flashcards: sempre o hub APP.PRIME com Historico,
/// Decks, Revisao e Progresso. A sessao de virar cartao so abre de
/// dentro do hub, nunca direto pelo Praticar ou por outra entrada.
class TelaFlashcards extends StatelessWidget {
  const TelaFlashcards({super.key});
  @override
  Widget build(BuildContext context) => const TelaFlashcardsPrimePagina();
}
typedef TelaQuestoes = TelaQuestoesPrimePagina;

/// Licoes, estrutura completa ordem de Wesley em 2026-12-23:
/// todas as leis e sumulas em trilhas com etapas e progresso
/// na conta, piloto CP 1 a 5 publicado abrindo a trilha real
/// do Praticar do artigo. Conteudo em massa entra depois,
/// etapa sem conteudo diz aguardando, sem inventar.
class TelaLicoes extends StatelessWidget {
  const TelaLicoes({
    super.key,
    this.leiSlugInicial,
    this.artigoInicial,
    this.leiNomeInicial,
    this.materiaInicial,
  });
  final String? leiSlugInicial;
  final int? artigoInicial;
  final String? leiNomeInicial;
  final String? materiaInicial;
  @override
  Widget build(BuildContext context) => TelaLicoesEstrutura(
        leiSlugInicial: leiSlugInicial,
        artigoInicial: artigoInicial,
        leiNomeInicial: leiNomeInicial,
        materiaInicial: materiaInicial,
      );
}

/// Entrada unica de Resumos: desktop e celular abrem a mesma tela
/// completa, com painel verde, busca, materias, temas e reserva
/// embutida. A lista generica antiga nao volta por nenhuma entrada.
class TelaResumos extends StatelessWidget {
  const TelaResumos({super.key});
  @override
  Widget build(BuildContext context) => TelaResumosJuridicos(
        onVoltar: () => Navigator.maybePop(context),
        contagensLegislacao: contagensCatalogoVade,
        onAbrirLegislacao: (categoria) =>
            abrirCategoriaLegislacaoEstudos(context, categoria),
        onVerTodaLegislacao: () =>
            abrirCatalogoLegislacaoEstudos(context),
      );
}

class MensagemChat {
  const MensagemChat(this.papel, this.texto);
  final String papel;
  final String texto;
}

class TelaChatHorus extends StatefulWidget {
  const TelaChatHorus({super.key});
  @override
  State<TelaChatHorus> createState() => _ChatState();
}

class _ChatState extends State<TelaChatHorus> {
  final _ctrl = TextEditingController();
  final _rolagem = ScrollController();

  void _descer() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_rolagem.hasClients) {
        _rolagem.animateTo(_rolagem.position.maxScrollExtent,
            duration: const Duration(milliseconds: 300), curve: Curves.easeOut);
      }
    });
  }

  @override
  void dispose() {
    _ctrl.dispose();
    _rolagem.dispose();
    super.dispose();
  }

  final _msgs = <MensagemChat>[
    const MensagemChat('assistant',
        'Olá, eu sou o Horus, mentor jurídico de Estudos Jurídicos. Pergunte sobre uma lei, um artigo ou um tema de estudo.')
  ];
  bool _enviando = false;
  Future<void> _enviar() async {
    final texto = _ctrl.text.trim();
    if (texto.isEmpty || _enviando) return;
    final historico = _msgs
        .skip(_msgs.length > 6 ? _msgs.length - 6 : 0)
        .map((m) => {'role': m.papel, 'content': m.texto})
        .toList();
    setState(() {
      _msgs.add(MensagemChat('user', texto));
      _ctrl.clear();
      _enviando = true;
    });
    _descer();
    try {
      if (supabaseAnonKey.isEmpty)
        throw StateError('Chave publica nao configurada nesta build.');
      final res = await Supabase.instance.client.functions
          .invoke('chat-juridico', body: {
        'messages': [
          ...historico,
          {'role': 'user', 'content': texto},
        ],
        'web_search': true,
      });
      final data = res.data;
      final reply = data is Map
          ? '${data['reply'] ?? data['answer'] ?? data['text'] ?? ''}'
          : '';
      if (mounted)
        setState(() => _msgs.add(MensagemChat('assistant',
            reply.isEmpty ? 'Não consegui responder agora.' : reply)));
    } catch (e) {
      if (mounted)
        setState(() => _msgs
            .add(MensagemChat('assistant', 'Erro ao falar com o Horus: $e')));
    } finally {
      if (mounted) setState(() => _enviando = false);
      _descer();
    }
  }

  @override
  Widget build(BuildContext context) => Column(children: [
        // Etapa 8: chat de verdade, sem painel hero. No Vacatio real
        // /chat-juridico e o AssistenteOverlay em tela cheia, cabecalho
        // compacto, conversa e campo de mandar mensagem embaixo.
        Container(
          padding: const EdgeInsets.fromLTRB(
              margemSeguranca, 12, margemSeguranca, 12),
          decoration: const BoxDecoration(
            color: Color(0xFF2E3036),
            border: Border(bottom: BorderSide(color: corBorda)),
          ),
          child: Row(children: [
            Container(
              width: 44,
              height: 44,
              decoration: const BoxDecoration(
                  color: Color(0xFF25D366), shape: BoxShape.circle),
              child: const Icon(Icons.auto_awesome, color: Colors.white),
            ),
            const SizedBox(width: 12),
            const Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Chat Jurídico · Horus',
                        style: TextStyle(
                            fontFamily: 'PlusJakartaSans',
                            fontSize: 17,
                            fontWeight: FontWeight.w700)),
                    Text('Mentor jurídico de Estudos Jurídicos',
                        style: TextStyle(color: corMutedTexto, fontSize: 12)),
                  ]),
            ),
            IconButton(
              tooltip: 'Nova conversa',
              onPressed: () => setState(() {
                _msgs
                  ..clear()
                  ..add(const MensagemChat('assistant',
                      'Olá, eu sou o Horus, mentor jurídico de Estudos Jurídicos. Pergunte sobre uma lei, um artigo ou um tema de estudo.'));
              }),
              icon: const Icon(Icons.add_comment_outlined),
            ),
          ]),
        ),
        Expanded(
          child: ListView.builder(
              controller: _rolagem,
              padding: const EdgeInsets.fromLTRB(
                  margemSeguranca, 16, margemSeguranca, 16),
              itemCount: _msgs.length + (_enviando ? 1 : 0),
              itemBuilder: (c, i) {
                if (i == _msgs.length) {
                  return const Align(
                    alignment: Alignment.centerLeft,
                    child: Padding(
                      padding: EdgeInsets.only(bottom: 10),
                      child: Text('Horus está escrevendo…',
                          style: TextStyle(color: corMutedTexto)),
                    ),
                  );
                }
                final m = _msgs[i];
                final meu = m.papel == 'user';
                return Align(
                    alignment:
                        meu ? Alignment.centerRight : Alignment.centerLeft,
                    child: Container(
                        constraints: BoxConstraints(
                            maxWidth: MediaQuery.sizeOf(c).width * .82),
                        margin: const EdgeInsets.only(bottom: 10),
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                            color: meu ? corPrincipal : corCard,
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(
                                color: meu ? corPrincipal : corBorda)),
                        child: PesoNormalSemNegritoForcadoEstudos(
                            child: SelectableText(m.texto,
                                style: const TextStyle(
                                    height: 1.45,
                                    fontWeight: FontWeight.w400)))));
              }),
        ),
        if (_msgs.length <= 1)
          SizedBox(
            height: 44,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: margemSeguranca),
              children: [
                for (final sugestao in const [
                  'Explique o art. 121 do Código Penal',
                  'Qual a diferença entre dolo e culpa?',
                  'Me ajude a estudar para a OAB',
                ])
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ActionChip(
                      label: Text(sugestao),
                      onPressed: () {
                        _ctrl.text = sugestao;
                        _enviar();
                      },
                    ),
                  ),
              ],
            ),
          ),
        Container(
          padding: EdgeInsets.fromLTRB(margemSeguranca, 10, margemSeguranca,
              12 + MediaQuery.viewInsetsOf(context).bottom),
          decoration: const BoxDecoration(
            color: Color(0xFF2E3036),
            border: Border(top: BorderSide(color: corBorda)),
          ),
          child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
            Expanded(
                child: TextField(
                    key: const Key('chat-campo-mensagem'),
                    controller: _ctrl,
                    minLines: 1,
                    maxLines: 4,
                    textInputAction: TextInputAction.send,
                    decoration: const InputDecoration(
                        hintText: 'Pergunte sobre leis, artigos...'),
                    onSubmitted: (_) => _enviar())),
            const SizedBox(width: 10),
            IconButton.filled(
                key: const Key('chat-enviar'),
                tooltip: 'Enviar mensagem',
                onPressed: _enviando ? null : _enviar,
                icon: const Icon(Icons.send),
                style: IconButton.styleFrom(backgroundColor: corPrincipal)),
          ]),
        ),
      ]);
}

class Audioaula {
  const Audioaula(this.area, this.tema, this.titulo, this.url);
  final String area;
  final String tema;
  final String titulo;
  final String url;
}

// Amostra real do acervo embutido do Vacatio atual, 2234 aulas, audio no R2.
// Carga completa do acervo fica para a ligacao fina, sem fingir catalogo inteiro.
const audioaulasAmostra = <Audioaula>[
  Audioaula(
      'Filosofia do Direito',
      '01. Filosofia do Direito',
      'Começando pelo Começo',
      '$r2BaseCompartilhado/narracoes/filosofia-do-direito/01.%20Filosofia%20do%20Direito/01.%20Come%C3%A7ando%20pelo%20Come%C3%A7o.mp3'),
  Audioaula(
      'Direito Penal',
      '01. Crimes contra a Família',
      'Crimes Contra a Família',
      '$r2BaseCompartilhado/narracoes/direito-penal/01.%20Crimes%20contra%20a%20Fam%C3%ADlia/01.%20Crimes%20Contra%20a%20Fam%C3%ADlia.mp3'),
  Audioaula(
      'Direito Constitucional',
      '01. História Constitucional do Brasil',
      'Da Independência à Constituição de 1824',
      '$r2BaseCompartilhado/narracoes/direito-constitucional/01.%20Hist%C3%B3ria%20Constitucional%20do%20Brasil/01.%20Da%20Independ%C3%AAncia%20%C3%A0%20Constitui%C3%A7%C3%A3o%20de%201824.mp3'),
  Audioaula(
      'Direito do Trabalho',
      '01. Introdução ao Direito do Trabalho',
      'O que É Direito do Trabalho?',
      '$r2BaseCompartilhado/narracoes/direito-do-trabalho/01.%20Introdu%C3%A7%C3%A3o%20ao%20Direito%20do%20Trabalho/01.%20O%20que%20%C3%89%20Direito%20do%20Trabalho%3F.mp3'),
  Audioaula(
      'Direito Ambiental',
      '01. Introdução ao Direito Ambiental',
      'Conceitos Preliminares',
      '$r2BaseCompartilhado/narracoes/direito-ambiental/01.%20Introdu%C3%A7%C3%A3o%20ao%20Direito%20Ambiental/01.%20Conceitos%20Preliminares.mp3'),
  Audioaula(
      'Direito Urbanístico',
      '01. Direito Urbanístico - Parte Geral',
      'O que é Município?',
      '$r2BaseCompartilhado/narracoes/direito-urbanistico/01.%20Direito%20Urban%C3%ADstico%20-%20Parte%20Geral/01.%20O%20que%20%C3%A9%20Munic%C3%ADpio%3F.mp3'),
  Audioaula(
      'Formação Complementar',
      '01. Direito, Psicologia e Neurociência',
      'Introdução',
      '$r2BaseCompartilhado/narracoes/formacao-complementar/01.%20Direito%2C%20Psicologia%20e%20Neuroci%C3%AAncia/01.%20Introdu%C3%A7%C3%A3o.mp3'),
  Audioaula(
      'Direito Processual do Trabalho',
      '01. Introdução ao Processo do Trabalho',
      'Princípios do Processo do Trabalho',
      '$r2BaseCompartilhado/narracoes/direito-processual-do-trabalho/01.%20Introdu%C3%A7%C3%A3o%20ao%20Processo%20do%20Trabalho/01.%20Princ%C3%ADpios%20do%20Processo%20do%20Trabalho.mp3'),
  Audioaula('Português', '01. Pontuação', 'Uso da Vírgula',
      '$r2BaseCompartilhado/narracoes/portugues/01.%20Pontua%C3%A7%C3%A3o/01.%20Uso%20da%20V%C3%ADrgula.mp3'),
  Audioaula(
      'Direito Internacional Privado',
      '01. Direito Internacional Privado',
      'Definição',
      '$r2BaseCompartilhado/narracoes/direito-internacional-privado/01.%20Direito%20Internacional%20Privado/01.%20Defini%C3%A7%C3%A3o.mp3'),
  Audioaula(
      'Direito Desportivo',
      '01. Direito Desportivo',
      'Paradigma Constitucional da Justiça Desportiva',
      '$r2BaseCompartilhado/narracoes/direito-desportivo/01.%20Direito%20Desportivo/01.%20Paradigma%20Constitucional%20da%20Justi%C3%A7a%20Desportiva.mp3'),
  Audioaula(
      'Direito Financeiro',
      '01. Sistema Financeiro Nacional',
      'Noções Gerais sobre o Sistema Financeiro Nacional',
      '$r2BaseCompartilhado/narracoes/direito-financeiro/01.%20Sistema%20Financeiro%20Nacional/01.%20No%C3%A7%C3%B5es%20Gerais%20sobre%20o%20Sistema%20Financeiro%20Nacional.mp3'),
  Audioaula(
      'Direito Empresarial',
      '01. Teoria Geral do Direito Empresarial',
      'Evolução Histórica do Direito Empresarial',
      '$r2BaseCompartilhado/narracoes/direito-empresarial/01.%20Teoria%20Geral%20do%20Direito%20Empresarial/01.%20Evolu%C3%A7%C3%A3o%20Hist%C3%B3rica%20do%20Direito%20Empresarial.mp3'),
  Audioaula(
      'Lei Penal Especial',
      '02. Estatuto do Desarmamento',
      'Generalidades',
      '$r2BaseCompartilhado/narracoes/lei-penal-especial/02.%20Estatuto%20do%20Desarmamento/01.%20Generalidades.mp3'),
  Audioaula(
      'Políticas Públicas',
      '01. 14. Responsabilidade Ambiental',
      'Aspectos Gerais da Responsabilidade Ambiental',
      '$r2BaseCompartilhado/narracoes/politicas-publicas/01.%2014.%20Responsabilidade%20Ambiental/01.%20Aspectos%20Gerais%20da%20Responsabilidade%20Ambiental.mp3'),
  Audioaula(
      'Direito Administrativo',
      '01. Origens e Definições do Direito Administrativo',
      'Origens',
      '$r2BaseCompartilhado/narracoes/direito-administrativo/01.%20Origens%20e%20Defini%C3%A7%C3%B5es%20do%20Direito%20Administrativo/01.%20Origens.mp3'),
  Audioaula(
      'Direito Previdenciário',
      '01. Introdução à Seguridade Social',
      'Definição e Elementos',
      '$r2BaseCompartilhado/narracoes/direito-previdenciario/01.%20Introdu%C3%A7%C3%A3o%20%C3%A0%20Seguridade%20Social/01.%20Defini%C3%A7%C3%A3o%20e%20Elementos.mp3'),
  Audioaula(
      'Direitos Humanos',
      '01. Sistema Interamericano de Direitos Humanos',
      'Sistema Interamericano de Direitos Humanos - Considerações Iniciais',
      '$r2BaseCompartilhado/narracoes/direitos-humanos/01.%20Sistema%20Interamericano%20de%20Direitos%20Humanos/01.%20Sistema%20Interamericano%20de%20Direitos%20Humanos%20-%20Considera%C3%A7%C3%B5es%20Iniciais.mp3'),
  Audioaula(
      'Direito Processual Penal',
      '01. Princípios e Garantias do Processo Penal',
      'Dignidade da Pessoa Humana',
      '$r2BaseCompartilhado/narracoes/direito-processual-penal/01.%20Princ%C3%ADpios%20e%20Garantias%20do%20Processo%20Penal/01.%20Dignidade%20da%20Pessoa%20Humana.mp3'),
];

class TelaAudioaulas extends StatefulWidget {
  const TelaAudioaulas({super.key});
  @override
  State<TelaAudioaulas> createState() => _AudioState();
}

class _AudioState extends State<TelaAudioaulas> {
  String _busca = '';

  void _abrir(Audioaula a) => abrirPlayerAudioVacatio(
        context,
        FaixaAudioVacatio(
          titulo: a.titulo,
          subtitulo: 'Audioaulas · ${a.area} · ${a.tema}',
          url: a.url,
          cor: const Color(0xFFDB2777),
          icone: Icons.headphones_outlined,
        ),
      );

  @override
  Widget build(BuildContext context) {
    final termo = _busca.toLowerCase();
    final lista = audioaulasAmostra
        .where((a) =>
            termo.isEmpty ||
            '${a.area} ${a.tema} ${a.titulo}'.toLowerCase().contains(termo))
        .toList();
    return _tela(
        context,
        'Audioaulas',
        Icons.headphones_outlined,
        Column(children: [
          TextField(
              decoration: const InputDecoration(
                  hintText: 'Buscar audioaula', prefixIcon: Icon(Icons.search)),
              onChanged: (v) => setState(() => _busca = v)),
          const SizedBox(height: 8),
          const Align(
              alignment: Alignment.centerLeft,
              child: Text('Audioaulas do acervo de Estudos Jurídicos.',
                  style: TextStyle(color: corMutedTexto, fontSize: 12))),
          const SizedBox(height: 12),
          Expanded(
              child: ListView.separated(
                  itemCount: lista.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 12),
                  itemBuilder: (c, i) {
                    final a = lista[i];
                    return Card(
                        child: ListTile(
                            leading: Container(
                                width: 48,
                                height: 48,
                                decoration: BoxDecoration(
                                    color: const Color(0xFFEC4899)
                                        .withValues(alpha: .16),
                                    borderRadius: BorderRadius.circular(14)),
                                child: const Icon(Icons.play_arrow,
                                    color: Color(0xFFEC4899))),
                            title: Text(a.titulo,
                                style: const TextStyle(
                                    fontWeight: FontWeight.w400)),
                            subtitle: Text('${a.area}\n${a.tema}',
                                style: const TextStyle(color: corMutedTexto)),
                            isThreeLine: true,
                            onTap: () => _abrir(a)));
                  })),
        ]));
  }
}
