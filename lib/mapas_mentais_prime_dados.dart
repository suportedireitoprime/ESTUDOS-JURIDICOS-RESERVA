// Parte de mapas_mentais_prime.dart, regra 598: arquivo gigante quebrado por
// tela, lista, player e dados, mesma biblioteca, sem mudar
// comportamento. Nao importar direto, importar mapas_mentais_prime.dart.

part of 'mapas_mentais_prime.dart';

const _fundo = Color(0xFF181819);
const _card = Color(0xFF2E3036);
const _borda = Color(0x1FFFFFFF);
const _muted = Color(0xFF9E9E9E);
const _roxo = Color(0xFFA855F7);
const _roxoClaro = Color(0xFFC084FC);

/// Mapas Mentais na estrutura generica, metodo Mapas dos
/// Resumos: concluido, favorito e abertura por chave do mapa,
/// mesma chave ja usada em favoritos e recentes.
const funcaoEstruturaMapas = 'resumo_mapas';

String _txt(Object? valor) => valor?.toString().trim() ?? '';

/// Cartao de infografico com destaque zero nao entra, erro de
/// Mason em 2026-12-19 no Art. 12 do CP: o lote gerava cartao
/// Paragrafos 0 e Incisos 0, zero gigante sem sentido para quem
/// estuda. Contagem que nao existe nao vira cartao, nem vindo
/// do banco antigo. O que existe continua com o numero real.
bool cartaoInfograficoZeroMapaPrime(Map<String, dynamic> cartao) =>
    RegExp(r'^0(\s|$)').hasMatch(_txt(cartao['destaque']));

/// Palavra-chave grande do ramo sem repetir o titulo, ordem de
/// Mason em 2026-12-19 nos itens 5 e 1 e correcao do print do
/// Art. 5 do CP no mesmo dia: a pilula dizia Nao confunda e o
/// azul grande repetia NAO CONFUNDA. A fonte unica e
/// palavraChaveRamoMapa em lib/mapa_palavra_chave.dart, usada
/// igual na tela, no diagrama, no aprofundamento e no PDF.
/// Vazia significa nao mostrar a linha repetida.
String palavraChaveRamoMapaPrime(Map<String, dynamic> ramo) =>
    palavraChaveRamoMapa(ramo);

String resumoRamoMapaPrime(Map<String, dynamic> ramo) {
  final pronto = _txt(ramo['resumo']);
  if (pronto.isNotEmpty) return pronto;
  final titulo = _txt(ramo['titulo'])
      .replaceAll(RegExp(r', parte \d+$'), '')
      .trim()
      .toLowerCase();
  final generico = switch (titulo) {
    'como ler este artigo' =>
      'Rota curta para não perder sujeito, condição e consequência.',
    'não confunda' => 'O erro de leitura mais comum neste tema.',
    'pegadinhas da banca' => 'A troca que a banca faz para derrubar a questão.',
    'atenção' => 'O cuidado final antes de fechar o tema.',
    'localização' => 'O lugar deste tema dentro do material.',
    _ => '',
  };
  if (generico.isNotEmpty) return generico;
  final bruto = ramo['itens'];
  final itens = bruto is List
      ? bruto.map(_txt).where((e) => e.isNotEmpty).toList()
      : const <String>[];
  if (itens.isEmpty) return 'Toque para abrir o detalhe deste ramo.';
  var texto = itens.first
      .replaceAll(
        RegExp(
          r'^(I|II|III|IV|V|VI|VII|VIII|IX|X|XI|XII|XIII|XIV|XV|XVI|XVII|XVIII|XIX|XX|XXI|XXII|XXIII|XXIV|XXV|XXVI|XXVII|XXVIII|XXIX|XXX)\s*-\s*',
        ),
        '',
      )
      .replaceAll(RegExp(r'^§\s*\d+º(?:-[A-Z])?\s*'), '')
      .trim();
  for (final separador in const ['. ', '; ', ': ']) {
    final corte = texto.indexOf(separador);
    if (corte >= 35 && corte <= 118) {
      texto = texto.substring(0, corte).trim();
      break;
    }
  }
  if (texto.length > 118) {
    texto = texto.split(RegExp(r'\s+')).take(16).join(' ');
    texto = texto.replaceAll(RegExp(r'[,;:]+$'), '');
  }
  if (texto.isEmpty) return 'Toque para abrir o detalhe deste ramo.';
  final frase = '${texto[0].toUpperCase()}${texto.substring(1)}';
  return frase.endsWith('.') ? frase : '$frase.';
}

/// Convite animado do ramo compacto, ordem de Mason em
/// 2026-12-19 a partir do print do Estatuto da Pessoa Idosa:
/// onde esta escrito Toque para o detalhe, um dedo tocando
/// com onda chamando atencao para a pessoa saber que e
/// clicavel. O dedo aperta e duas ondas azuis se abrem em
/// volta dele, escalonadas pela ordem do ramo para nao
/// pulsar tudo junto. Sao quatro ondas e para, sem animacao
/// infinita gastando bateria fora da tela nem travando teste
/// que espera a tela assentar. Com reducao de movimento fica
/// pose estatica, dedo e circulo parados. Decorativo fora da
/// semantica, porque o ramo ja se anuncia como botao com a
/// dica de abrir o detalhe.
class ToqueDetalheAnimadoMapaPrime extends StatefulWidget {
  const ToqueDetalheAnimadoMapaPrime({
    super.key,
    this.ordem = 0,
    this.cor = const Color(0xFF005BFF),
  });

  final int ordem;
  final Color cor;

  @override
  State<ToqueDetalheAnimadoMapaPrime> createState() =>
      _ToqueDetalheAnimadoMapaPrimeState();
}

class _ToqueDetalheAnimadoMapaPrimeState
    extends State<ToqueDetalheAnimadoMapaPrime>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controle;
  bool _iniciou = false;

  @override
  void initState() {
    super.initState();
    _controle = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 7600),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _controle.stop();
      _controle.value = 1;
      _iniciou = false;
      return;
    }
    if (_iniciou) return;
    _iniciou = true;
    _controle.forward(from: 0);
  }

  @override
  void dispose() {
    _controle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final estatico = MediaQuery.disableAnimationsOf(context);
    return ExcludeSemantics(
      child: RepaintBoundary(
        child: SizedBox(
          width: 32,
          height: 32,
          child: AnimatedBuilder(
            animation: _controle,
            builder: (contexto, _) {
              final atraso = (widget.ordem % 8) * 0.035;
              final local = ((_controle.value - atraso) / 0.72).clamp(0.0, 1.0);
              final fase = (local * 4) % 1;
              final envelope = local <= 0 || local >= 1
                  ? 0.0
                  : local < 0.85
                  ? 1.0
                  : (1 - local) / 0.15;
              final aperto = fase < 0.34
                  ? (fase / 0.34 < 0.5
                        ? fase / 0.34 * 2
                        : (1 - fase / 0.34) * 2)
                  : 0.0;
              return Stack(
                alignment: Alignment.center,
                children: [
                  Positioned.fill(
                    child: CustomPaint(
                      painter: _OndaToqueDetalhePainter(
                        fase: fase,
                        envelope: envelope,
                        cor: widget.cor,
                        estatico: estatico,
                      ),
                    ),
                  ),
                  Transform.translate(
                    offset: Offset(0, 1.6 * aperto),
                    child: Transform.scale(
                      scale: 1 - 0.12 * aperto,
                      child: Icon(Icons.touch_app, size: 19, color: widget.cor),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _OndaToqueDetalhePainter extends CustomPainter {
  const _OndaToqueDetalhePainter({
    required this.fase,
    required this.envelope,
    required this.cor,
    required this.estatico,
  });

  final double fase;
  final double envelope;
  final Color cor;
  final bool estatico;

  @override
  void paint(Canvas canvas, Size size) {
    final centro = Offset(size.width / 2, size.height / 2);
    if (estatico) {
      canvas.drawCircle(
        centro,
        11,
        Paint()
          ..color = cor.withValues(alpha: 0.32)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
      );
      return;
    }
    if (envelope <= 0) return;
    for (final deslocamento in const [0.0, 0.5]) {
      final t = (fase + deslocamento) % 1;
      canvas.drawCircle(
        centro,
        5 + 10 * t,
        Paint()
          ..color = cor.withValues(alpha: (1 - t) * 0.55 * envelope)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.7,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _OndaToqueDetalhePainter oldDelegate) =>
      oldDelegate.fase != fase ||
      oldDelegate.envelope != envelope ||
      oldDelegate.cor != cor ||
      oldDelegate.estatico != estatico;
}

class ItemMapaPrime {
  const ItemMapaPrime({
    required this.key,
    required this.label,
    required this.categoria,
    this.sub = '',
    this.contexto = '',
    this.leiId = '',
    this.slug = '',
    this.tabela = '',
    this.area = '',
  });

  final String key;
  final String label;
  final String categoria;
  final String sub;
  final String contexto;
  final String leiId;
  final String slug;
  final String tabela;
  final String area;

  ItemMapaPrime copiar({String? leiId, String? categoria}) => ItemMapaPrime(
    key: key,
    label: label,
    categoria: categoria ?? this.categoria,
    sub: sub,
    contexto: contexto,
    leiId: leiId ?? this.leiId,
    slug: slug,
    tabela: tabela,
    area: area,
  );
}

class ArtigoMapaPrime {
  const ArtigoMapaPrime({
    required this.id,
    required this.numero,
    this.texto = '',
    this.epigrafe = '',
    this.ordem = 0,
    this.busca = '',
    this.capitulo = '',
  });

  final String id;
  final String numero;
  final String texto;
  final String epigrafe;
  final int ordem;

  /// Caminho estrutural da lei ate o artigo, por exemplo
  /// Titulo I, Da Advocacia, depois Capitulo I, Da Atividade de
  /// Advocacia, separado por setinha. Nasce dos titulos
  /// estruturais da base embutida ou do banco, ordem de Mason em
  /// 2026-12-19 para a aba Capitulos separar a lista. Vazio
  /// quando a lei nao traz estrutura.
  final String capitulo;

  ArtigoMapaPrime comCapitulo(String novoCapitulo) => ArtigoMapaPrime(
    id: id,
    numero: numero,
    texto: texto,
    epigrafe: epigrafe,
    ordem: ordem,
    busca: busca,
    capitulo: novoCapitulo,
  );

  /// Busca normalizada precalculada uma vez na carga, para digitar
  /// na lista de 429 artigos nao normalizar o texto inteiro de
  /// todos a cada tecla.
  final String busca;

  factory ArtigoMapaPrime.deJson(Map<String, dynamic> json) {
    final numero = _txt(json['numero']);
    final texto = _txt(json['texto']);
    final epigrafe = _txt(json['epigrafe']);
    return ArtigoMapaPrime(
      id: _txt(json['id']),
      numero: numero,
      texto: texto,
      epigrafe: epigrafe,
      ordem: inteiroCatalogoPrime(json['ordem']),
      capitulo: _txt(json['capitulo']),
      busca: normalizarCatalogoPrime('art $numero $epigrafe $texto'),
    );
  }
}

class VisualMapaPrime {
  const VisualMapaPrime({
    required this.id,
    required this.tipo,
    required this.categoria,
    required this.itemKey,
    required this.label,
    required this.titulo,
    required this.conteudo,
    this.fonte = '',
    this.views = 0,
    this.prontoSemConteudo = false,
  });

  final String id;
  final String tipo;
  final String categoria;
  final String itemKey;
  final String label;
  final String titulo;
  final Map<String, dynamic> conteudo;
  final String fonte;
  final int views;

  /// Indice leve da abertura: o visual existe no banco, mas o
  /// conteudo so baixa quando a pessoa abre este item.
  final bool prontoSemConteudo;

  VisualMapaPrime copiarConteudo(Map<String, dynamic> novoConteudo) =>
      VisualMapaPrime(
        id: id,
        tipo: tipo,
        categoria: categoria,
        itemKey: itemKey,
        label: label,
        titulo: titulo,
        conteudo: novoConteudo,
        fonte: fonte,
        views: views,
        prontoSemConteudo: prontoSemConteudo && novoConteudo.isEmpty,
      );

  factory VisualMapaPrime.deJson(Map<String, dynamic> json) {
    var conteudo = <String, dynamic>{};
    final bruto = json['conteudo'];
    if (bruto is Map) {
      conteudo = bruto.cast<String, dynamic>();
    } else if (bruto is String && bruto.isNotEmpty) {
      try {
        final dec = jsonDecode(bruto);
        if (dec is Map) conteudo = dec.cast<String, dynamic>();
      } catch (erro, stack) {
        registrarErroEstudos(erro, stack, 'mapas_mentais_prime');
      }
    }
    return VisualMapaPrime(
      id: _txt(json['id']),
      tipo: _txt(json['tipo']).isEmpty ? 'mapa_mental' : _txt(json['tipo']),
      categoria: _txt(json['categoria']),
      itemKey: _txt(json['item_key']),
      label: _txt(json['item_label']),
      titulo: _txt(json['titulo']).isEmpty
          ? _txt(conteudo['titulo'])
          : _txt(json['titulo']),
      conteudo: conteudo,
      fonte: _txt(json['fonte']).isEmpty
          ? _txt(conteudo['fonte'])
          : _txt(json['fonte']),
      views: inteiroCatalogoPrime(json['views']),
      prontoSemConteudo: json['pronto_sem_conteudo'] == true,
    );
  }
}

/// Mapa Mental principal completo, ordem de Mason em
/// 2026-12-19: o formato principal estava muito curto. Cada
/// mapa mental e aprofundado em memoria com os destaques do
/// infografico, a rota de decisao do fluxograma e as ligacoes
/// do diagrama do mesmo item, mais revisao ativa, sem
/// duplicar conteudo no asset nem na tabela e sem inventar
/// fato fora do material ja pronto.
List<VisualMapaPrime> aprofundarVisuaisMapaPrime(
  List<VisualMapaPrime> visuais,
) {
  final irmaosPorItem = <String, Map<String, Map<String, dynamic>>>{};
  for (final visual in visuais) {
    if (visual.tipo == 'mapa_mental') continue;
    irmaosPorItem.putIfAbsent(visual.itemKey, () => {})[visual.tipo] =
        visual.conteudo;
  }
  return [
    for (final visual in visuais)
      if (visual.tipo == 'mapa_mental')
        visual.copiarConteudo(
          aprofundarConteudoMapaMentalPrincipal(
            visual.conteudo,
            irmaos: irmaosPorItem[visual.itemKey] ?? const {},
          ),
        )
      else
        visual,
  ];
}

/// Mesmo aprofundamento, em lotes com respiro, regra 185: sao
/// 2.757 mapas principais aprofundados de uma vez na entrada.
Future<List<VisualMapaPrime>> aprofundarVisuaisMapaPrimeEmLotes(
  List<VisualMapaPrime> visuais,
) async {
  final irmaosPorItem = <String, Map<String, Map<String, dynamic>>>{};
  for (final visual in visuais) {
    if (visual.tipo == 'mapa_mental') continue;
    irmaosPorItem.putIfAbsent(visual.itemKey, () => {})[visual.tipo] =
        visual.conteudo;
  }
  final saida = <VisualMapaPrime>[];
  var noLote = 0;
  for (final visual in visuais) {
    saida.add(
      visual.tipo == 'mapa_mental'
          ? visual.copiarConteudo(
              aprofundarConteudoMapaMentalPrincipal(
                visual.conteudo,
                irmaos: irmaosPorItem[visual.itemKey] ?? const {},
              ),
            )
          : visual,
    );
    noLote++;
    if (noLote >= 200) {
      noLote = 0;
      await respiroEntreLotes();
    }
  }
  return saida;
}

const categoriasMapaPrime = <String, String>{
  'materias': 'Matérias',
  'constituicoes': 'Constituições',
  'codigos': 'Códigos',
  'estatutos': 'Estatutos',
  'leis_penais': 'Leis Penais',
  'leis_especiais': 'Leis Especiais',
  'oab': 'OAB',
  'ordinarias': 'Ordinárias',
  'complementares': 'Complementares',
  'decretos': 'Decretos',
  'decretos_leis': 'Decretos-Leis',
  'sumulas': 'Súmulas',
  'previdenciario': 'Previdenciário',
  'leis': 'Leis',
  'jurisprudencia': 'Jurisprudência',
};

/// Quatro formatos, todos no design da folha Mapa Mental PDF
/// versao 2, ordem de Mason em 2026-12-19: a versao 1 saiu e o
/// mapa classico escuro tambem. Cada formato mantem a mecanica
/// propria, mapa com ramos, infografico com cartoes de destaque,
/// fluxograma Sim e Nao e diagrama em arvore, todos vestidos na
/// folha branca azul com personagem. Descricao diz para que
/// serve e quando usar, em uma linha, sem Pronto toque para abrir.
/// A folha de escolha fica na paleta escura normal do aplicativo,
/// ordem de Mason em 2026-12-19: branco so dentro do formato
/// aberto. Por isso o icone da escolha usa os roxos da tela de
/// Mapas, legiveis no escuro, e nao o azul-marinho da folha.
const formatosMapaPrime = <String, (String, String, Color, IconData)>{
  'mapa_mental': (
    'Mapa Mental',
    'Para enxergar o tema inteiro e suas ligacoes',
    _roxoClaro,
    Icons.psychology_outlined,
  ),
  'infografico': (
    'Infográfico',
    'Para memorizar números, prazos e destaques',
    _roxo,
    Icons.layers_outlined,
  ),
  'fluxograma': (
    'Fluxograma',
    'Para decidir passo a passo com Sim ou Não',
    _roxoClaro,
    Icons.account_tree_outlined,
  ),
  'diagrama': (
    'Diagrama',
    'Para organizar do gênero às espécies',
    _roxo,
    Icons.hub_outlined,
  ),
};

String limparNomeMapaPrime(String label) {
  var nome = label.trim();
  nome = nome.replaceFirst(
    RegExp(
      r'^Estatuto\s+(da\s+Pessoa\s+com\s+Câncer|da\s+Pessoa\s+com\s+Deficiência|da\s+Criança\s+e\s+do\s+Adolescente|da\s+Igualdade\s+Racial|Nacional\s+da\s+Microempresa|do\s+|da\s+|de\s+|dos\s+|das\s+)?',
      caseSensitive: false,
    ),
    '',
  );
  if (label.toLowerCase().contains('criança')) return 'Criança e Adolescente';
  if (label.toLowerCase().contains('deficiência')) {
    return 'Pessoa com Deficiência';
  }
  if (label.toLowerCase().contains('câncer')) return 'Pessoa com Câncer';
  if (label.toLowerCase().contains('igualdade')) return 'Igualdade Racial';
  if (label.toLowerCase().contains('microempresa')) return 'Microempresa';
  nome = nome
      .replaceFirst(
        RegExp(r'^Direito\s+Processual\s+Civil', caseSensitive: false),
        'Processo Civil',
      )
      .replaceFirst(
        RegExp(r'^Direito\s+Processual\s+Penal', caseSensitive: false),
        'Processo Penal',
      )
      .replaceFirst(
        RegExp(
          r'^Direito\s+(do\s+|da\s+|de\s+|dos\s+|das\s+)?',
          caseSensitive: false,
        ),
        '',
      )
      .trim();
  return nome.isEmpty ? label : nome;
}

String chaveMapaPrime(
  ItemMapaPrime item, [
  String sub = '',
  String kind = 'artigo',
]) {
  final limpo = sub.trim().replaceFirst(
    RegExp(r'^art\.?\s*', caseSensitive: false),
    '',
  );
  if (limpo.isEmpty) return item.key;
  return '${item.key}#${kind == 'tema' ? 'tema' : 'art'}-${slugCatalogoPrime(limpo)}';
}

/// Titulo do subtema para exibicao na lista numerada dos Mapas.
/// O catalogo guarda a enumeracao no titulo, por exemplo
/// "01. Introducao" e "1. Nocoes Introdutorias", mas a linha ja
/// mostra o numero no circulo roxo. Tirar so da exibicao evita
/// duplicidade em todos os temas sem mudar chave, busca, favorito
/// nem geracao, que continuam usando o titulo original completo.
String tituloSubtemaMapaSemNumero(String titulo) {
  final limpo = titulo.trim().replaceFirst(RegExp(r'^\d{1,3}\s*[.)]\s+'), '');
  return limpo.isEmpty ? titulo.trim() : limpo;
}

/// Caminho do mapa com setinha, ordem de Mason em 2026-12-19:
/// area e materia, tema e capitulo, por exemplo Direito Penal,
/// Concurso de Crimes e o capitulo, para a pessoa saber qual
/// mapa e ao abrir, exportar e enviar. O rotulo guardado usa
/// ponto do meio como separador e aqui vira setinha.
String caminhoMapaPrime(VisualMapaPrime visual) {
  final partes = visual.label
      .split(RegExp(r'\s*[·›>]\s*'))
      .map((parte) => parte.trim())
      .where((parte) => parte.isNotEmpty)
      .toList();
  if (visual.titulo.isNotEmpty && !partes.contains(visual.titulo)) {
    partes.add(visual.titulo);
  }
  if (partes.isEmpty) return visual.titulo;
  return partes.join(' › ');
}

/// Nome legivel do PDF exportado, ordem de Mason em 2026-12-19:
/// lei ou area, artigo ou capitulo e formato por extenso, por
/// exemplo Codigo Penal - Art. 121 - Mapa Mental.pdf. Nunca
/// slug com hifen, nunca tipo interno mapa_mental e nunca
/// codigo aleatorio. A limpeza tira so caractere proibido em
/// nome de arquivo, preservando acento, espaco e o numero do
/// artigo como a pessoa le na tela.
String nomeArquivoPdfMapaPrime(VisualMapaPrime visual, String formato) {
  String limpar(String texto) => texto
      .replaceAll(RegExp(r'[\\/:*?"<>|\u0000-\u001F]'), ' ')
      .replaceAll(RegExp(r'\s+'), ' ')
      .replaceAll(RegExp(r'\s+-\s+'), ' - ')
      .replaceAll(RegExp(r'( - )+'), ' - ')
      .trim()
      .replaceAll(RegExp(r'^[. -]+|[. -]+$'), '');

  final formatoLimpo = limpar(formatosMapaPrime[formato.trim()]?.$1 ?? formato);
  var base = limpar(caminhoMapaPrime(visual).replaceAll(' › ', ' - '));
  if (base.isEmpty) base = limpar(visual.titulo);
  if (base.isEmpty) base = 'Mapa Jurídico';
  final formatoFinal = formatoLimpo.isEmpty ? 'Mapa Mental' : formatoLimpo;
  if (!base.toLowerCase().endsWith(formatoFinal.toLowerCase())) {
    base = '$base - $formatoFinal';
  }
  // Nome muito longo pode ser cortado pelo aplicativo que
  // recebe. Cortar o meio preservando lei, artigo e formato
  // no fim, nunca a extensao.
  const limite = 180;
  if (base.length > limite) {
    final sufixo = ' - $formatoFinal';
    final espaco = limite - sufixo.length;
    base = '${base.substring(0, espaco).trimRight()}$sufixo';
  }
  return '$base.pdf';
}

bool artigoRealMapaPrime(ArtigoMapaPrime artigo) {
  final numero = artigo.numero.trim();
  if (numero.isEmpty || !RegExp(r'\d').hasMatch(numero)) return false;
  return !RegExp(
    r'^(parte|livro|t[ií]tulo|cap[ií]tulo|se[çc][ãa]o|subse[çc][ãa]o|disposi)',
    caseSensitive: false,
  ).hasMatch(numero);
}

/// Nivel do titulo estrutural na hierarquia da lei: parte e livro
/// por cima, depois titulo, capitulo, secao e subsecao. Nulo
/// quando o registro nao e titulo estrutural.
int? nivelEstruturalMapaPrime(String numero) {
  final limpo = normalizarCatalogoPrime(numero.trim());
  if (limpo.startsWith('parte')) return 0;
  if (limpo.startsWith('livro')) return 1;
  if (limpo.startsWith('titulo')) return 2;
  if (limpo.startsWith('capitulo')) return 3;
  if (limpo.startsWith('subsecao')) return 5;
  if (limpo.startsWith('secao')) return 4;
  if (limpo.startsWith('anexo')) return 0;
  return null;
}

String _palavraEstruturalMapaPrime(String palavra, bool primeira) {
  const pequenas = {'de', 'da', 'do', 'das', 'dos', 'e', 'a', 'o', 'em'};
  const siglas = {'OAB', 'CF', 'CP', 'CC', 'CPC', 'CPP', 'CLT', 'CDC', 'CTN'};
  final maiuscula = palavra.toUpperCase();
  if (siglas.contains(maiuscula)) return maiuscula;
  // Numeral romano do titulo fica maiusculo: Capitulo I, Titulo IV.
  if (RegExp(r'^[IVXLCDM]+$').hasMatch(maiuscula) &&
      palavra == maiuscula &&
      palavra.length <= 6) {
    return maiuscula;
  }
  final minuscula = palavra.toLowerCase();
  if (!primeira && pequenas.contains(minuscula)) return minuscula;
  if (minuscula.isEmpty) return palavra;
  return minuscula[0].toUpperCase() + minuscula.substring(1);
}

String _tituloEstruturalMapaPrime(String texto) {
  final palavras = texto.trim().split(RegExp(r'\s+'));
  return [
    for (var i = 0; i < palavras.length; i++)
      _palavraEstruturalMapaPrime(palavras[i], i == 0),
  ].join(' ');
}

/// Rotulo legivel do titulo estrutural: Capitulo I, Da Atividade
/// de Advocacia. O nome vem da segunda linha do texto gravado ou
/// da epigrafe, sem gritar em caixa alta.
String rotuloEstruturalMapaPrime(ArtigoMapaPrime registro) {
  final numero = _tituloEstruturalMapaPrime(registro.numero.trim());
  var nome = registro.epigrafe.trim();
  if (nome.isEmpty) {
    final linhas = registro.texto
        .split('\n')
        .map((linha) => linha.trim())
        .where((linha) => linha.isNotEmpty)
        .toList();
    if (linhas.length > 1) nome = linhas.sublist(1).join(' ');
  }
  nome = nome.replaceAll(RegExp(r'\s+'), ' ').trim();
  if (nome.isEmpty ||
      normalizarCatalogoPrime(nome) ==
          normalizarCatalogoPrime(registro.numero)) {
    return numero;
  }
  final nomeLegivel = nome == nome.toUpperCase()
      ? _tituloEstruturalMapaPrime(nome)
      : nome;
  return '$numero · $nomeLegivel';
}

/// Atribui o caminho estrutural a cada artigo e tira os titulos
/// estruturais da lista, ordem de Mason em 2026-12-19: a aba
/// Capitulos separa os artigos pelo capitulo da propria lei,
/// nunca por faixa inventada. Vale para a base embutida e para o
/// banco, que gravam os titulos na mesma ordem dos artigos.
List<ArtigoMapaPrime> atribuirCapitulosMapaPrime(
  List<ArtigoMapaPrime> registros,
) {
  final pilha = <(int, String)>[];
  final artigos = <ArtigoMapaPrime>[];
  for (final registro in registros) {
    final nivel = nivelEstruturalMapaPrime(registro.numero);
    if (nivel != null && !artigoRealMapaPrime(registro)) {
      pilha.removeWhere((item) => item.$1 >= nivel);
      pilha.add((nivel, rotuloEstruturalMapaPrime(registro)));
      continue;
    }
    if (!artigoRealMapaPrime(registro)) continue;
    artigos.add(
      registro.capitulo.isNotEmpty
          ? registro
          : registro.comCapitulo(pilha.map((item) => item.$2).join(' › ')),
    );
  }
  return artigos;
}

List<ItemMapaPrime> filtrarItensMapaPrime(
  List<ItemMapaPrime> itens,
  String busca,
) {
  final alvo = normalizarCatalogoPrime(busca);
  if (alvo.isEmpty) return itens;
  return itens
      .where(
        (item) =>
            normalizarCatalogoPrime('${item.label} ${item.sub}').contains(alvo),
      )
      .toList();
}

List<ItemMapaPrime> sugeridosMapaPrime(
  List<ItemMapaPrime> itens,
  DateTime hoje,
) {
  final copia = [...itens];
  final semente = hoje.day;
  int peso(ItemMapaPrime item) {
    if (item.key.isEmpty) return 0;
    return ((item.key.codeUnitAt(0) +
                item.key.codeUnitAt(item.key.length - 1)) *
            semente) %
        100;
  }

  copia.sort((a, b) => peso(a).compareTo(peso(b)));
  return copia.take(15).toList();
}

const _materiasBaseMapa = <(String, String)>[
  ('Direito Penal', 'Crime, pena, tipicidade'),
  ('Direito Civil', 'Contratos, família, sucessões'),
  ('Direito Constitucional', 'CF/88, direitos fundamentais'),
  ('Direito Processual Civil', 'CPC, recursos, sentença'),
  ('Direito Processual Penal', 'CPP, inquérito, prisões'),
  ('Direito Administrativo', 'Atos, licitações, improbidade'),
  ('Direito Tributário', 'Tributos, obrigação, lançamento'),
  ('Direito do Trabalho', 'CLT, contrato de trabalho'),
  ('Direito Empresarial', 'Sociedades, títulos, falência'),
  ('Direito do Consumidor', 'CDC, responsabilidade'),
  ('Direito Previdenciário', 'Benefícios, custeio'),
  ('Direito Ambiental', 'Licenciamento, crimes ambientais'),
  ('Direito Eleitoral', 'Elegibilidade, propaganda'),
  ('Direito Internacional', 'Tratados, migração'),
  ('Ética Profissional (OAB)', 'Estatuto e Código de Ética'),
  ('Teoria Geral do Direito', 'Fontes, norma, interpretação'),
];

/// Nome da materia na tela para o nome da area no catalogo real
/// de resumos, correcao de Wesley em 2026-12-24: a lista reserva
/// acima aparece clicavel enquanto o catalogo carrega e tres
/// nomes dela nao casam com o catalogo, Teoria Geral do Direito
/// e Teoria E Filosofia Do Direito no catalogo, Direito
/// Internacional e Direito Internacional Privado. Sem o alias a
/// busca de temas voltava vazia e a materia abria sem nada.
/// Consumidor, Eleitoral e Etica nao tem area no catalogo e
/// voltam vazias de proposito, a tela mostra vazio honesto sem
/// consulta longa no banco.
String areaCatalogoMapaPrime(String nome) {
  final alvo = normalizarCatalogoPrime(nome);
  return switch (alvo) {
    'teoria geral do direito' ||
    'teoria e filosofia do direito' ||
    'filosofia do direito' => 'Teoria E Filosofia Do Direito',
    'direito internacional' => 'Direito Internacional Privado',
    _ => nome,
  };
}

const _sumulasMapa = <(String, String, String)>[
  (
    'sumulas-vinculantes',
    'Súmulas Vinculantes do STF',
    'Efeito vinculante para todo o Judiciário',
  ),
  ('sumulas-stf', 'Súmulas do STF', 'Entendimento consolidado do Supremo'),
  (
    'sumulas-stj',
    'Súmulas do STJ',
    'Entendimento consolidado do Superior Tribunal de Justiça',
  ),
  (
    'repercussao-geral',
    'Repercussão Geral (STF)',
    'Requisitos, efeitos e processamento',
  ),
  (
    'recursos-repetitivos',
    'Recursos Repetitivos (STJ)',
    'Tema, afetação e suspensão',
  ),
  ('controle-concentrado', 'Controle Concentrado', 'ADI, ADC, ADO e ADPF'),
  (
    'habeas-corpus',
    'Habeas Corpus na jurisprudência',
    'Cabimento e hipóteses firmadas',
  ),
  (
    'precedentes-obrigatorios',
    'Precedentes Obrigatórios',
    'Art. 927 do CPC e sua aplicação',
  ),
];

SupabaseClient? get _dbMapas {
  if (supabaseAnonKeyVacatio.isEmpty) return null;
  try {
    return Supabase.instance.client;
  } catch (_) {
    return null;
  }
}

/// Mesmos ids de Leis Penais do Explorar Catálogo do Vade Mecum.
/// Separar aqui evita Constituições caírem em Códigos e leis penais
/// sumirem dentro de Leis Especiais na tela de Mapas.
const _leisPenaisMapa = <String>{
  'lep',
  'lmp',
  'ld',
  'loc',
  'laa',
  'lit',
  'lat',
  'lch',
  'ltort',
  'lca',
  'lrac',
  'llav',
  'lcsf',
  'lci',
  'lcp',
  'lei-identificacao-criminal',
  'lei-crimes-responsabilidade',
  'lei-crimes-tributario',
  'lei-prisao-temporaria',
  'lei-pacote-anticrime',
  'lei-henry-borel',
  'lei-escuta-protegida',
  'lpt',
};

/// Mesma regra de categoriaCatalogoLei do Vade Mecum, para a
/// contagem do Explorar Catálogo dos Mapas bater com a de lá:
/// Constituições 8, Códigos 17, Estatutos 19, Leis Penais 23,
/// OAB 9, Ordinárias 23, Complementares 8, Decretos 1,
/// Decretos-Leis 2 e Leis Especiais 28 nas 138 leis da reserva.
/// Antes tudo que não era constituição, código ou estatuto caía
/// em Leis Especiais e a contagem mostrava 72, errada.
String categoriaLeiMapaPrime({
  required String id,
  required String nome,
  required String descricao,
  required String tipo,
}) {
  const especiais = {
    'lgpd',
    'mci',
    'lf',
    'la',
    'li',
    'lrp',
    'lai',
    'ldb',
    'lsa',
    'lpi',
    'lda',
    'lcon',
    'lppp',
    'lbio',
    'lsus',
    'lpsu',
    'lalp',
    'lalim',
    'lcade',
    'lle',
    'lei-residuos-solidos',
    'lei-superendividamento',
    'lei-greve',
    'lei-meio-ambiente',
    'lei-recursos-hidricos',
    'lei-mediacao',
    'lei-oscip',
    'lei-governo-digital',
  };
  if (tipo == 'constituicao') {
    return 'constituicoes';
  }
  if (tipo == 'codigo') return 'codigos';
  if (tipo == 'oab') return 'oab';
  if (tipo == 'estatuto' || nome.startsWith('Estatuto')) {
    return 'estatutos';
  }
  if (_leisPenaisMapa.contains(id)) return 'leis_penais';
  if (RegExp(
    r'^LC\b|Lei Complementar',
    caseSensitive: false,
  ).hasMatch(descricao)) {
    return 'complementares';
  }
  if (descricao.startsWith('Decreto-Lei')) return 'decretos_leis';
  if (descricao.startsWith('Decreto')) return 'decretos';
  if (especiais.contains(id)) return 'leis_especiais';
  return 'ordinarias';
}

/// Catalogo de leis dos Mapas Mentais fora da build, regra de
/// Mason em 2026-12-21: mapas mentais no Supabase e no R2,
/// build so com o que a pessoa ve na hora e toda hora. O
/// catalogo de 138 leis com categoria, sigla e descricao mora
/// no R2 em mapas/leis_catalogo_reserva.json com cache local,
/// e vade_mecum_leis no Supabase completa com o id real de
/// cada lei. Sem rede e sem cache, a lista volta so com o que
/// o banco trouxer, e vazia se nada responder, com o aviso
/// honesto da tela, nunca catalogo inventado.
Future<List<ItemMapaPrime>> carregarLeisMapaPrime() async {
  final bruto = await CacheConteudoRemoto.baixarTexto(
    'mapas/leis_catalogo_reserva.json',
  );
  final lista = bruto == null || bruto.isEmpty
      ? const <Map<String, dynamic>>[]
      : (jsonDecode(bruto) as List).cast<Map<String, dynamic>>();
  final itens = <ItemMapaPrime>[];
  for (final lei in lista) {
    final categoria = categoriaLeiMapaPrime(
      id: _txt(lei['id']),
      nome: _txt(lei['nome']),
      descricao: _txt(lei['descricao']),
      tipo: _txt(lei['tipo']),
    );
    itens.add(
      ItemMapaPrime(
        key: 'lei:${_txt(lei['id'])}',
        label: _txt(lei['nome']),
        sub: '${_txt(lei['sigla'])} · ${_txt(lei['descricao'])}',
        contexto:
            '${_txt(lei['nome'])} (${_txt(lei['sigla'])}) · ${_txt(lei['descricao'])}. Legislação brasileira vigente.',
        categoria: categoria,
        slug: _txt(lei['id']),
        tabela: _txt(lei['tabela']),
      ),
    );
  }
  final db = _dbMapas;
  if (db != null) {
    try {
      final linhas = await db
          .from('vade_mecum_leis')
          .select('id, nome, slug')
          .order('nome', ascending: true)
          .limit(500)
          .timeout(const Duration(seconds: 12));
      final porSlug = <String, Map<String, dynamic>>{};
      final porNome = <String, Map<String, dynamic>>{};
      for (final linha in linhas.cast<Map<String, dynamic>>()) {
        porSlug[normalizarCatalogoPrime(_txt(linha['slug']))] = linha;
        porNome[normalizarCatalogoPrime(_txt(linha['nome']))] = linha;
      }
      for (var i = 0; i < itens.length; i++) {
        final linha =
            porSlug[normalizarCatalogoPrime(itens[i].slug)] ??
            porNome[normalizarCatalogoPrime(itens[i].label)];
        if (linha != null) itens[i] = itens[i].copiar(leiId: _txt(linha['id']));
      }
      final conhecidos = itens
          .map((i) => normalizarCatalogoPrime(i.label))
          .toSet();
      final slugsConhecidos = itens
          .map((i) => normalizarCatalogoPrime(i.slug))
          .toSet();
      for (final linha in linhas.cast<Map<String, dynamic>>()) {
        final nome = _txt(linha['nome']);
        final slug = _txt(linha['slug']).isEmpty
            ? slugCatalogoPrime(nome)
            : _txt(linha['slug']);
        // Sem conferir o slug, a mesma lei voltava do banco com
        // nome levemente diferente e a contagem da categoria
        // inflava com duplicada.
        if (nome.isEmpty ||
            conhecidos.contains(normalizarCatalogoPrime(nome)) ||
            slugsConhecidos.contains(normalizarCatalogoPrime(slug))) {
          continue;
        }
        conhecidos.add(normalizarCatalogoPrime(nome));
        slugsConhecidos.add(normalizarCatalogoPrime(slug));
        itens.add(
          ItemMapaPrime(
            key: 'lei:$slug',
            label: nome,
            sub: 'Lei do Vade Mecum',
            contexto: '$nome. Legislação brasileira vigente.',
            categoria: categoriaLeiMapaPrime(
              id: slug,
              nome: nome,
              descricao: '',
              tipo: '',
            ),
            leiId: _txt(linha['id']),
            slug: slug,
          ),
        );
      }
    } catch (_) {
      // Catalogo do R2 em cache continua valendo.
    }
  }
  return itens;
}

/// Artigos da lei fora da build, igual ao Vade Mecum, regra
/// de Mason em 2026-12-21: texto em vade_mecum_artigos no
/// Supabase, cache local por lei no aparelho e nada pesado no
/// pacote. Primeira abertura de uma lei baixa numero,
/// epigrafe e texto, para a descricao nao sumir da lista, e
/// as seguintes abrem do cache sem rede e sem spinner. Sem
/// rede e sem cache a lista volta vazia e a tela avisa, nunca
/// amostra fingindo a lei completa. Pedidos repetidos da
/// mesma lei dividem o mesmo futuro.
final _cacheArtigosMapaPrime = <String, List<ArtigoMapaPrime>>{};
final _carregandoArtigosMapaPrime = <String, Future<List<ArtigoMapaPrime>>>{};

/// Carimbo do cache de artigos por lei. Sem TTL, artigo
/// corrigido ou mapa novo no banco nunca chegava a quem ja
/// tinha aberto a lei na sessao.
final _carimboArtigosMapaPrime = <String, DateTime>{};
const _ttlArtigosMapaPrime = Duration(minutes: 30);

String _chaveCacheArtigosMapaPrime(ItemMapaPrime item) =>
    item.slug.isNotEmpty ? item.slug : item.key;

List<ArtigoMapaPrime>? artigosMapaPrimeEmCache(ItemMapaPrime item) =>
    _cacheArtigosMapaPrime[_chaveCacheArtigosMapaPrime(item)];

/// Descricao do artigo na lista, como era antes: texto do artigo
/// sem repetir o cabecalho Art. numero e sem nota editorial de
/// redacao, inclusao ou revogacao entre parenteses.
String trechoArtigoMapaPrime(String texto) {
  var trecho = texto.replaceAll(RegExp(r'\s+'), ' ').trim();
  trecho = trecho.replaceFirst(
    RegExp(
      r'^Art(?:igo)?\.?\s*\d+(?:[.-][A-Za-z0-9]+)*\s*[º°o]?\s*\.?\s*[-–—]?\s*',
      caseSensitive: false,
    ),
    '',
  );
  trecho = trecho.replaceAll(
    RegExp(
      r'\s*\((?:Redação dada|Incluíd[oa]|Acrescid[oa]|Revogad[oa]|Alterad[oa]|Vide|Regulamento|Nova redação|Renumerad[oa])[^)]*\)',
      caseSensitive: false,
    ),
    '',
  );
  // Residuo do cabecalho duplicado na base, erro de Mason em
  // 2026-12-19 no Codigo Civil arts. 1 a 5: o texto gravado e
  // "Art. 1º. º Toda pessoa..." e o segundo ordinal ficava solto
  // antes da descricao. Limpa ordinal, pontuacao e separador
  // soltos no comeco, sem tirar parenteses de revogado ou
  // vetado, aspas nem paragrafo do texto de verdade.
  trecho = trecho.replaceFirst(RegExp(r'^[\sº°ª.\-–—:;·•|/\\]+'), '');
  trecho = trecho.trim();
  if (trecho.isEmpty) {
    // Artigo inteiro e a nota, revogado ou vetado: a descricao
    // mostra a nota, nunca nasce vazia.
    final nota = RegExp(
      r'\((?:Revogad[oa]|Vetad[oa])[^)]*\)',
      caseSensitive: false,
    ).firstMatch(texto);
    if (nota != null) return nota.group(0)!;
  }
  return trecho;
}

Future<List<ArtigoMapaPrime>> carregarArtigosMapaPrime(
  ItemMapaPrime item,
) async {
  final chave = _chaveCacheArtigosMapaPrime(item);
  final emCache = _cacheArtigosMapaPrime[chave];
  if (emCache != null) {
    final carimbo = _carimboArtigosMapaPrime[chave];
    final vencido =
        carimbo == null ||
        DateTime.now().difference(carimbo) > _ttlArtigosMapaPrime;
    if (vencido && !_carregandoArtigosMapaPrime.containsKey(chave)) {
      // Vencido volta na hora e revalida em segundo plano para
      // a proxima abertura, sem segurar a tela nem quebrar o
      // offline se a rede falhar.
      final futuro = _carregarArtigosMapaPrimeSemCache(item);
      _carregandoArtigosMapaPrime[chave] = futuro;
      unawaited(
        futuro
            .catchError((_) => emCache)
            .whenComplete(() => _carregandoArtigosMapaPrime.remove(chave)),
      );
    }
    return emCache;
  }
  final futuro = _carregandoArtigosMapaPrime.putIfAbsent(
    chave,
    () => _carregarArtigosMapaPrimeSemCache(item),
  );
  try {
    return await futuro;
  } finally {
    if (identical(_carregandoArtigosMapaPrime[chave], futuro)) {
      _carregandoArtigosMapaPrime.remove(chave);
    }
  }
}

Future<List<ArtigoMapaPrime>> _carregarArtigosMapaPrimeSemCache(
  ItemMapaPrime item,
) async {
  final slug = item.slug.trim();
  if (!RegExp(r'^[a-z0-9_-]+$').hasMatch(slug)) return const [];
  var linhas = await buscarArtigosLeiRemota(
    slug: slug,
    tabela: item.tabela,
    nome: item.label,
  );
  if (linhas.isEmpty) {
    // Regra 611: texto da lei na build abre sem rede, igual
    // ao Vade Mecum, em vez de lista vazia nos Mapas.
    try {
      final bruto = await rootBundle.loadString('assets/leis/$slug.json');
      final mapa = jsonDecode(bruto);
      final registros = mapa is Map ? mapa['artigos'] : null;
      if (registros is List) {
        linhas = [
          for (var i = 0; i < registros.length; i++)
            if (registros[i] is List && (registros[i] as List).length >= 3)
              <String, dynamic>{
                'id': '$slug-$i',
                'numero': '${(registros[i] as List)[0]}',
                'epigrafe': '${(registros[i] as List)[1]}',
                'texto': '${(registros[i] as List)[2]}',
                'ordem': i,
                'capitulo': '',
              },
        ];
      }
    } catch (_) {
      linhas = const [];
    }
  }
  final artigos = <ArtigoMapaPrime>[];
  for (var i = 0; i < linhas.length; i++) {
    final linha = linhas[i];
    final texto = _txt(linha['texto']);
    // A base pode gravar artigo com letra, como 2-A, 3-A, 7-A
    // e 7-B do Estatuto da OAB, com o numero repetido do
    // artigo anterior. Sem corrigir pelo cabecalho do texto,
    // dois artigos dividem a mesma chave de mapa e o segundo
    // abre o mapa do primeiro.
    final numero = numeroArtigoEmbutidoMapaPrime(_txt(linha['numero']), texto);
    // Titulo estrutural entra na carga so para marcar o
    // capitulo dos artigos seguintes, aba Capitulos de Mason
    // em 2026-12-19. Ele nao vira card na lista.
    final estrutural = nivelEstruturalMapaPrime(numero) != null;
    if ((!RegExp(r'^\d').hasMatch(numero) && !estrutural) || texto.isEmpty) {
      continue;
    }
    artigos.add(
      ArtigoMapaPrime(
        id: _txt(linha['id']).isEmpty ? '$slug-$numero' : _txt(linha['id']),
        numero: numero,
        texto: texto,
        epigrafe: _txt(linha['epigrafe']),
        ordem: inteiroCatalogoPrime(linha['ordem']) == 0
            ? i
            : inteiroCatalogoPrime(linha['ordem']),
        capitulo: _txt(linha['capitulo']),
        busca: normalizarCatalogoPrime(
          'art $numero ${_txt(linha['epigrafe'])} $texto',
        ),
      ),
    );
  }
  final prontos = atribuirCapitulosMapaPrime(artigos);
  if (prontos.isNotEmpty) {
    _cacheArtigosMapaPrime[_chaveCacheArtigosMapaPrime(item)] = prontos;
    _carimboArtigosMapaPrime[_chaveCacheArtigosMapaPrime(item)] =
        DateTime.now();
  }
  return prontos;
}

/// Numero real do artigo embutido: quando o texto comeca com
/// artigo com letra, por exemplo Art. 7o. -B, o numero e 7-B,
/// mesmo que a base grave so 7 repetido. A letra so vale colada
/// no hifen, -B ou 121-A: o hifen separador antes do caput, como
/// Art. 13. - O resultado e Art. 15. - O agente, nao e letra do
/// artigo, e o artigo de letra dupla, Art. 359-M. -A, mantem as
/// duas letras na chave.
String numeroArtigoEmbutidoMapaPrime(String numero, String texto) {
  final cabecalho = RegExp(
    r'^Art\.?\s*(\d+)\s*[º°o]?\s*(?:-([A-Za-z]))?\s*\.?\s*(?:-([A-Za-z]))?(?=[\s.:\-]|$)',
  ).firstMatch(texto.trim());
  final letras = [
    cabecalho?.group(2),
    cabecalho?.group(3),
  ].whereType<String>().toList();
  if (cabecalho != null && letras.isNotEmpty) {
    return '${cabecalho.group(1)}-${letras.map((l) => l.toUpperCase()).join('-')}';
  }
  return numero.trim();
}

/// Texto de um artigo so, buscado ao tocar em Gerar para a lista
/// nao precisar baixar o texto de todos os artigos da lei.
Future<String> carregarTextoArtigoMapaPrime(String artigoId) async {
  final db = _dbMapas;
  if (db == null || artigoId.isEmpty) return '';
  try {
    final linha = await db
        .from('vade_mecum_artigos')
        .select('texto')
        .eq('id', artigoId)
        .maybeSingle()
        .timeout(const Duration(seconds: 8));
    return _txt(linha?['texto']);
  } catch (erro, stack) {
    registrarErroEstudos(erro, stack, 'mapas_mentais_prime');
    return '';
  }
}

/// Normaliza uma linha de mapas_conteudo para o mesmo
/// formato de visuais_juridicos que a tela ja desenha. A
/// tabela nova pode gravar item_key direto ou lei_slug com
/// artigo_numero e formato, e as coordenadas e a midia podem
/// vir em colunas proprias, imagem_url e audio_url no R2.
/// Sem chave ou sem conteudo a linha nao vira mapa.
Map<String, dynamic>? normalizarLinhaMapaConteudo(
  Map<String, dynamic> linha, {
  bool exigirConteudo = true,
}) {
  var conteudo = linha['conteudo'];
  if (conteudo is String && conteudo.isNotEmpty) {
    try {
      conteudo = jsonDecode(conteudo);
    } catch (_) {
      conteudo = null;
    }
  }
  final mapaConteudo = conteudo is Map
      ? Map<String, dynamic>.from(conteudo)
      : <String, dynamic>{};
  // Coordenadas e midia em coluna propria entram no conteudo
  // que a tela le, sem apagar o que ja veio dentro dele.
  for (final campo in const [
    'coordenadas',
    'imagem_url',
    'audio_url',
    'personagem',
    'selo',
  ]) {
    if (linha[campo] != null && mapaConteudo[campo] == null) {
      mapaConteudo[campo] = linha[campo];
    }
  }
  var itemKey = _txt(linha['item_key']).isNotEmpty
      ? _txt(linha['item_key'])
      : _txt(linha['chave']);
  if (itemKey.isEmpty) {
    final slug = _txt(linha['lei_slug']);
    final numero = _txt(linha['artigo_numero']);
    if (slug.isNotEmpty && numero.isNotEmpty) {
      itemKey = 'lei:$slug#art-${slugCatalogoPrime(numero)}';
    }
  }
  if (itemKey.isEmpty || (exigirConteudo && mapaConteudo.isEmpty)) {
    return null;
  }
  return <String, dynamic>{
    'id': _txt(linha['id']),
    'tipo': _txt(linha['tipo']).isNotEmpty
        ? _txt(linha['tipo'])
        : (_txt(linha['formato']).isNotEmpty
              ? _txt(linha['formato'])
              : 'mapa_mental'),
    'categoria': _txt(linha['categoria']),
    'item_key': itemKey,
    'item_label': _txt(linha['item_label']).isNotEmpty
        ? _txt(linha['item_label'])
        : _txt(linha['label']),
    'titulo': _txt(linha['titulo']),
    'conteudo': mapaConteudo,
    'fonte': _txt(linha['fonte']),
    'views': linha['views'] ?? 0,
    'pronto_sem_conteudo': !exigirConteudo && mapaConteudo.isEmpty,
  };
}

/// Indice leve de mapas_conteudo: chave e formato de cada
/// visual pronto, sem baixar o conteudo dos mais de 11 mil.
/// O conteudo vem so do item aberto, em
/// carregarConteudoVisualMapaPrime.
List<VisualMapaPrime> indiceDeLinhasMapaConteudo(
  Iterable<Map<String, dynamic>> linhas,
) => [
  for (final linha in linhas)
    if (normalizarLinhaMapaConteudo(linha, exigirConteudo: false)
        case final normalizada?)
      VisualMapaPrime.deJson(normalizada),
].where((v) => v.itemKey.isNotEmpty).toList();

List<VisualMapaPrime> visuaisDeLinhasMapaConteudo(
  Iterable<Map<String, dynamic>> linhas,
) => [
  for (final linha in linhas)
    if (normalizarLinhaMapaConteudo(linha) case final normalizada?)
      VisualMapaPrime.deJson(normalizada),
].where((v) => v.itemKey.isNotEmpty && v.conteudo.isNotEmpty).toList();

/// Indice leve dos prontos em visuais_juridicos, segunda
/// fonte depois de mapas_conteudo: chave, formato e titulo,
/// sem o conteudo. A tela so precisa saber o que esta pronto
/// para mostrar Ver; o conteudo baixa ao abrir o item.
/// Sem banco volta vazio.
Future<List<VisualMapaPrime>> carregarProntosMapaPrime() async {
  final db = _dbMapas;
  if (db == null) return const [];
  try {
    final todas = <Map<String, dynamic>>[];
    while (true) {
      final linhas = await db
          .from('visuais_juridicos')
          .select(
            'id, tipo, categoria, item_key, item_label, titulo, fonte, views, created_at',
          )
          .order('created_at', ascending: false)
          .range(todas.length, todas.length + 999)
          .timeout(const Duration(seconds: 20));
      final lote = linhas.cast<Map<String, dynamic>>();
      if (lote.isEmpty) break;
      todas.addAll(lote);
      if (lote.length < 1000) break;
    }
    return [
      for (final linha in todas)
        VisualMapaPrime.deJson({...linha, 'pronto_sem_conteudo': true}),
    ].where((v) => v.itemKey.isNotEmpty).toList();
  } catch (erro, stack) {
    registrarErroEstudos(erro, stack, 'visuais_juridicos_mapas');
    return const [];
  }
}
