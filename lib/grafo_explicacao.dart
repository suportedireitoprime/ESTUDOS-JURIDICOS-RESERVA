// Grafo de Artigos e Explicacao da Lei convertidos do Vacatio real:
// pages/GrafoArtigos.tsx (rota /grafo-artigos e overlay das Funcoes do
// artigo, GrafoOverlay.tsx) e pages/ExplicacaoLei.tsx (rota
// /explicacao-lei) com services/explicacaoWorker.ts. Mesmo Supabase,
// mesmos textos, mesmas cores e mesma ordem de grupos do real.
//
// Diferencas de plataforma, sem mudar a funcao:
// - ReactFlow vira InteractiveViewer com CustomPaint: arrastar, pinca
//   de 0.3 a 3, grade de pontos de 20 em 20, setas animadas na cor
//   principal, no focado preenchido e toque abre a folha de conexoes
//   com as abas E citado por e Cita, igual ao real.
// - O grafo usa primeiro os artigos ja carregados da lei aberta
//   (cache do real, aqui pacote embutido) e so busca no Supabase
//   quando nao recebe artigos, com o mesmo limite de 500 do fallback
//   real depois da busca paginada de ate 2000.
// - O worker de explicacoes e singleton igual ao modulo real: sair da
//   tela nao para o processamento. Modos, RPC contar_cache_por_lei,
//   funcao assistente-juridica e insert em artigo_ai_cache iguais ao
//   explicacaoWorker.ts, com pausa de 1,5s entre geracoes.
// - A tela de explicacoes so libera o botao para e-mail admin, igual
//   ao acesso pelas Funcoes do admin no real. A rota solta do real
//   aceita qualquer logado, aqui nao, para nao gastar cota de IA.
import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'auth_config.dart';
import 'tema_estudos.dart'
    show
        BotaoVoltarEstudos, alturaCabecalhoFixoEstudos;
import 'conta_comum.dart' show ehEmailAdminVacatio;
import 'design_vacatio.dart' show SomenteVisivelEstudos;

const _principal = Color(0xFFE61942);
const _fundo = Color(0xFF181819);
const _card = Color(0xFF2E3036);
const _mutedFundo = Color(0xFF34373E);
const _mutedTexto = Color(0xFF9E9E9E);
const _borda = Color(0xFF444852);
const _texto = Color(0xFFFAFAFA);

String _txt(Object? v) => v?.toString().trim() ?? '';

/// Artigo no formato que o grafo e o worker consomem, igual ao
/// ArtigoLei do legislacaoService real.
class ArtigoGrafoVacatio {
  const ArtigoGrafoVacatio({
    required this.numero,
    this.caput = '',
    this.texto = '',
    this.paragrafos = const [],
    this.incisos = const [],
  });
  final String numero;
  final String caput;
  final String texto;
  final List<String> paragrafos;
  final List<String> incisos;

  factory ArtigoGrafoVacatio.deLinha(Map<String, dynamic> r) {
    List<String> lista(Object? v) => v is List
        ? v
              .map((e) => e is Map ? _txt(e['texto'] ?? e['caput']) : _txt(e))
              .where((t) => t.isNotEmpty)
              .toList()
        : (_txt(v).isEmpty ? const [] : [_txt(v)]);
    return ArtigoGrafoVacatio(
      numero: _txt(r['numero'] ?? r['artigo'] ?? r['numero_artigo']),
      caput: _txt(r['caput']),
      texto: _txt(r['texto'] ?? r['conteudo']),
      paragrafos: lista(r['paragrafos']),
      incisos: lista(r['incisos']),
    );
  }
}

/// Lei no formato da selecao de explicacoes, igual ao LEIS_CATALOG real.
class LeiExplicacaoVacatio {
  const LeiExplicacaoVacatio({
    required this.id,
    required this.nome,
    required this.sigla,
    required this.tipo,
    required this.tabela,
    this.cor = _principal,
  });
  final String id;
  final String nome;
  final String sigla;
  final String tipo;
  final String tabela;
  final Color cor;
}

// ---------------------------------------------------------------------------
// Logica do grafo, mesma do GrafoArtigos.tsx
// ---------------------------------------------------------------------------

final _regexRefArtigo = RegExp(
  r'art(?:igo)?\.?\s*(\d+[\.\d]*(?:-[A-Z])?(?:º|°)?)',
  caseSensitive: false,
);

String normalizarNumeroArtigoGrafo(String numero) => numero
    .replaceFirst(RegExp(r'^art\.?\s*', caseSensitive: false), '')
    .replaceAll(RegExp(r'[º°]'), '')
    .trim();

List<String> extrairReferenciasArtigoGrafo(String texto) {
  final refs = <String>[];
  for (final m in _regexRefArtigo.allMatches(texto)) {
    // Ponto final da frase nao entra no numero: o regex real captura
    // "artigo 3." como "3." e a conexao some. Aqui o ponto sai.
    final limpo = m
        .group(1)!
        .replaceAll(RegExp(r'[º°]'), '')
        .replaceAll(RegExp(r'\.+$$'), '');
    if (!refs.contains(limpo)) refs.add(limpo);
  }
  return refs;
}

String trechoMencaoGrafo(String texto, String refNumero) {
  final regex = RegExp(
    'art(?:igo)?\\.?\\s*${RegExp.escape(refNumero)}[º°]?',
    caseSensitive: false,
  );
  final match = regex.firstMatch(texto);
  if (match == null) return '';
  final inicio = math.max(0, match.start - 60);
  final fim = math.min(texto.length, match.end + 60);
  final trecho = texto.substring(inicio, fim);
  return '${inicio > 0 ? '…' : ''}$trecho${fim < texto.length ? '…' : ''}';
}

class NoGrafoVacatio {
  const NoGrafoVacatio(this.id, this.rotulo, this.posicao, this.focado);
  final String id;
  final String rotulo;
  final Offset posicao;
  final bool focado;
}

class ArestaGrafoVacatio {
  const ArestaGrafoVacatio(this.origem, this.destino, {this.motivo = ''});
  final String origem;
  final String destino;
  final String motivo;
}

/// Conexao curada do grafo dos arts. 1 a 20 do Codigo Penal,
/// ordem de Mason em 2026-12-20. O texto desses artigos quase
/// nao cita outro artigo pelo numero, entao o grafo so por
/// citacao literal nascia com 1 artigo e 0 conexoes no art. 4.
/// Aqui a ligacao e de sentido, com motivo curto para a folha
/// de detalhes explicar por que os dois artigos se conversam.
class ConexaoCuradaGrafoCp {
  const ConexaoCuradaGrafoCp(this.origem, this.destino, this.motivo);
  final String origem;
  final String destino;
  final String motivo;
}

const titulosGrafoCp1a20 = <String, String>{
  '1': 'Anterioridade da Lei',
  '2': 'Lei penal no tempo',
  '3': 'Lei excepcional ou temporária',
  '4': 'Tempo do crime',
  '5': 'Territorialidade',
  '6': 'Lugar do crime',
  '7': 'Extraterritorialidade',
  '8': 'Pena cumprida no estrangeiro',
  '9': 'Eficácia de sentença estrangeira',
  '10': 'Contagem de prazo',
  '11': 'Frações não computáveis da pena',
  '12': 'Legislação especial',
  '13': 'Relação de causalidade',
  '14': 'Crime consumado e tentado',
  '15': 'Desistência voluntária e arrependimento eficaz',
  '16': 'Arrependimento posterior',
  '17': 'Crime impossível',
  '18': 'Crime doloso e culposo',
  '19': 'Agravação pelo resultado',
  '20': 'Erro sobre elementos do tipo',
};

const conexoesCuradasGrafoCp1a20 = <ConexaoCuradaGrafoCp>[
  ConexaoCuradaGrafoCp('1', '2', 'A lei anterior do art. 1º encontra no art. 2º a regra da lei penal no tempo e da lei posterior mais benéfica.'),
  ConexaoCuradaGrafoCp('1', '3', 'A lei excepcional ou temporária é a exceção que continua valendo para o fato praticado durante a vigência dela.'),
  ConexaoCuradaGrafoCp('1', '12', 'A legalidade do art. 1º também vale para a lei especial, que recebe as regras gerais do Código.'),
  ConexaoCuradaGrafoCp('1', '14', 'Só há crime consumado ou tentado quando os elementos da definição legal anterior se reúnem.'),
  ConexaoCuradaGrafoCp('2', '3', 'Os dois tratam da lei no tempo: o art. 2º beneficia com a lei nova melhor e o art. 3º preserva a lei temporária.'),
  ConexaoCuradaGrafoCp('2', '4', 'Para saber qual lei vale no tempo, o art. 4º fixa o momento do crime na ação ou omissão.'),
  ConexaoCuradaGrafoCp('3', '4', 'O fato precisa ter sido praticado durante a vigência da lei temporária, e o art. 4º diz quando o crime se considera praticado.'),
  ConexaoCuradaGrafoCp('4', '6', 'Tempo e lugar do crime andam juntos: o art. 4º fixa o quando e o art. 6º fixa o onde.'),
  ConexaoCuradaGrafoCp('4', '13', 'O resultado pode vir depois da ação, e o art. 13 decide se esse resultado é imputável a quem agiu.'),
  ConexaoCuradaGrafoCp('4', '14', 'O momento da ação importa para separar execução, tentativa e consumação.'),
  ConexaoCuradaGrafoCp('5', '6', 'A territorialidade do art. 5º depende do lugar do crime definido no art. 6º.'),
  ConexaoCuradaGrafoCp('5', '7', 'O art. 5º é a regra do território e o art. 7º lista quando a lei brasileira alcança crime no estrangeiro.'),
  ConexaoCuradaGrafoCp('5', '8', 'Quando a lei brasileira alcança fato com pena já cumprida fora, o art. 8º manda atenuar ou computar.'),
  ConexaoCuradaGrafoCp('5', '9', 'A sentença estrangeira pode produzir efeitos no Brasil quando a lei brasileira também alcança o caso.'),
  ConexaoCuradaGrafoCp('6', '7', 'Se o lugar do crime é o estrangeiro, quem decide o alcance da lei brasileira é o art. 7º.'),
  ConexaoCuradaGrafoCp('7', '8', 'Crime no estrangeiro alcançado pelo art. 7º pode já ter pena cumprida lá fora, tratada no art. 8º.'),
  ConexaoCuradaGrafoCp('7', '9', 'Extraterritorialidade e sentença estrangeira tratam do mesmo fato julgado ou punível fora do Brasil.'),
  ConexaoCuradaGrafoCp('8', '9', 'Pena cumprida e sentença estrangeira são os dois efeitos do julgamento fora do Brasil dentro do país.'),
  ConexaoCuradaGrafoCp('10', '11', 'Prazo e fração de pena são contas do tempo: o art. 10 conta o prazo e o art. 11 despreza a fração.'),
  ConexaoCuradaGrafoCp('10', '16', 'O arrependimento posterior tem prazo até o recebimento da denúncia ou da queixa, contado pela regra do art. 10.'),
  ConexaoCuradaGrafoCp('11', '14', 'A redução da tentativa gera fração de pena, e o art. 11 diz quais frações não entram na conta.'),
  ConexaoCuradaGrafoCp('11', '16', 'A redução do arrependimento posterior também passa pela regra das frações não computáveis.'),
  ConexaoCuradaGrafoCp('12', '18', 'As regras gerais do Código, como dolo e culpa do art. 18, valem para a lei especial sem disposição diversa.'),
  ConexaoCuradaGrafoCp('13', '14', 'Sem relação de causalidade com o resultado, não se fecha o crime consumado do art. 14.'),
  ConexaoCuradaGrafoCp('13', '15', 'Impedir o resultado no arrependimento eficaz corta a imputação que o art. 13 ligaria ao agente.'),
  ConexaoCuradaGrafoCp('13', '18', 'Causa do resultado e dolo ou culpa decidem juntos se o resultado é imputável.'),
  ConexaoCuradaGrafoCp('13', '19', 'Resultado que agrava a pena só é imputado a quem o causou ao menos culposamente.'),
  ConexaoCuradaGrafoCp('14', '15', 'Desistir na execução ou impedir o resultado separa a tentativa punível dos atos já praticados.'),
  ConexaoCuradaGrafoCp('14', '17', 'A tentativa do art. 14 não se pune quando o crime impossível do art. 17 aparece.'),
  ConexaoCuradaGrafoCp('14', '18', 'Consumação e tentativa dependem do dolo ou da culpa com que o agente atuou.'),
  ConexaoCuradaGrafoCp('15', '16', 'Desistência e arrependimento eficaz vêm antes do resultado, arrependimento posterior vem depois dele.'),
  ConexaoCuradaGrafoCp('16', '20', 'Reparar o dano reduz a pena, mas erro sobre elemento do tipo pode excluir o dolo antes disso.'),
  ConexaoCuradaGrafoCp('17', '20', 'Meio ineficaz, objeto impróprio e erro sobre elemento do tipo são caminhos diferentes para não punir como crime consumado.'),
  ConexaoCuradaGrafoCp('18', '19', 'O resultado agravante exige ao menos culpa, ligando dolo e culpa do art. 18 à agravação do art. 19.'),
  ConexaoCuradaGrafoCp('18', '20', 'Erro sobre elemento do tipo exclui o dolo e pode deixar só a culpa, se prevista em lei.'),
  ConexaoCuradaGrafoCp('19', '20', 'Agravação pelo resultado e erro sobre o tipo decidem até onde a culpa do agente alcança.'),
];

bool ehGrafoCp1a20(String? leiId, String? artigoNumero) {
  final lei = (leiId ?? '').trim().toUpperCase();
  final numero = int.tryParse(normalizarNumeroArtigoGrafo(artigoNumero ?? ''));
  return (lei == 'CP' || lei == 'CODIGO_PENAL') &&
      numero != null &&
      numero >= 1 &&
      numero <= 20;
}

class ConexaoGrafoVacatio {
  const ConexaoGrafoVacatio({
    required this.numero,
    required this.rotulo,
    required this.caput,
    required this.trecho,
  });
  final String numero;
  final String rotulo;
  final String caput;
  final String trecho;
}

class DetalheNoGrafoVacatio {
  const DetalheNoGrafoVacatio({
    required this.numero,
    required this.rotulo,
    required this.citadoPor,
    required this.cita,
  });
  final String numero;
  final String rotulo;
  final List<ConexaoGrafoVacatio> citadoPor;
  final List<ConexaoGrafoVacatio> cita;
}

class GrafoArtigosDados {
  const GrafoArtigosDados(this.nos, this.arestas, this._detalhes);
  final List<NoGrafoVacatio> nos;
  final List<ArestaGrafoVacatio> arestas;
  final Map<String, DetalheNoGrafoVacatio> _detalhes;
  DetalheNoGrafoVacatio? detalhe(String numero) => _detalhes[numero];
}

/// Monta nos e arestas igual ao useMemo do GrafoArtigos.tsx: so artigos
/// conectados, ou so as conexoes diretas do artigo focado. Grade de ate
/// 3 colunas, xGap 160 e yGap 80, comecando em 20,20.
GrafoArtigosDados montarGrafoArtigosVacatio(
  List<ArtigoGrafoVacatio> artigos, {
  String? artigoFoco,
  bool grafoCp1a20 = false,
}) {
  final mapa = <String, ArtigoGrafoVacatio>{};
  final rotulos = <String, String>{};
  if (grafoCp1a20) {
    for (final entrada in titulosGrafoCp1a20.entries) {
      mapa[entrada.key] = ArtigoGrafoVacatio(
        numero: 'Art. ${entrada.key}${int.parse(entrada.key) <= 9 ? 'º' : ''}',
        caput: entrada.value,
        texto: entrada.value,
      );
      rotulos[entrada.key] = mapa[entrada.key]!.numero;
    }
  }
  for (final a in artigos) {
    final norm = normalizarNumeroArtigoGrafo(a.numero);
    if (norm.isEmpty || !RegExp(r'^\d').hasMatch(norm)) continue;
    final atual = mapa[norm];
    if (atual == null || a.texto.length > atual.texto.length) {
      mapa[norm] = a;
    }
    rotulos[norm] = a.numero.startsWith('Art') ? a.numero : 'Art. $norm';
  }
  final foco = artigoFoco == null
      ? null
      : normalizarNumeroArtigoGrafo(artigoFoco);
  final todasArestas = <ArestaGrafoVacatio>[];
  final conectados = <String>{};
  for (final art in mapa.values) {
    final origem = normalizarNumeroArtigoGrafo(art.numero);
    final base = [art.texto, art.caput].where((t) => t.isNotEmpty).join('\n');
    for (final ref in extrairReferenciasArtigoGrafo(base)) {
      if (ref != origem && mapa.containsKey(ref)) {
        todasArestas.add(ArestaGrafoVacatio(origem, ref));
        conectados.addAll([origem, ref]);
      }
    }
  }
  if (grafoCp1a20) {
    for (final conexao in conexoesCuradasGrafoCp1a20) {
      final jaTem = todasArestas.any(
        (e) =>
            (e.origem == conexao.origem && e.destino == conexao.destino) ||
            (e.origem == conexao.destino && e.destino == conexao.origem),
      );
      if (!jaTem) {
        todasArestas.add(
          ArestaGrafoVacatio(
            conexao.origem,
            conexao.destino,
            motivo: conexao.motivo,
          ),
        );
      }
      conectados.addAll([conexao.origem, conexao.destino]);
    }
  }
  // Com artigo aberto, o grafo e so dele: o foco e as ligacoes
  // diretas de quem cita ele e de quem ele cita. Isso vale tambem
  // para as conexoes curadas do CP 1 a 20, que sao a fonte das
  // ligacoes, nunca o desenho inteiro dos 20 artigos.
  final relevantes = <String>{};
  if (foco != null) {
    relevantes.add(foco);
    for (final e in todasArestas) {
      if (e.origem == foco) relevantes.add(e.destino);
      if (e.destino == foco) relevantes.add(e.origem);
    }
  } else if (grafoCp1a20) {
    relevantes.addAll(titulosGrafoCp1a20.keys);
  } else {
    relevantes.addAll(conectados);
  }
  int compararNumeros(String a, String b) {
    final na = int.tryParse(a);
    final nb = int.tryParse(b);
    if (na != null && nb != null) return na.compareTo(nb);
    return a.compareTo(b);
  }

  final numeros = relevantes.where(mapa.containsKey).toList()
    ..sort(compararNumeros);
  final arestas = foco == null
      ? todasArestas
            .where(
              (e) =>
                  relevantes.contains(e.origem) &&
                  relevantes.contains(e.destino),
            )
            .toList()
      : todasArestas
            .where((e) => e.origem == foco || e.destino == foco)
            .toList();
  NoGrafoVacatio montarNo(String numero, Offset posicao) => NoGrafoVacatio(
    numero,
    rotulos[numero] ?? 'Art. $numero',
    posicao,
    numero == foco,
  );
  final nos = <NoGrafoVacatio>[];
  if (foco != null && mapa.containsKey(foco)) {
    final citadoPor = <String>{
      for (final e in arestas)
        if (e.destino == foco) e.origem,
    };
    final cita = <String>{
      for (final e in arestas)
        if (e.origem == foco) e.destino,
    };
    final ambos = citadoPor.intersection(cita).toList()
      ..sort(compararNumeros);
    final soCitadoPor = citadoPor.difference(cita).toList()
      ..sort(compararNumeros);
    final soCita = cita.difference(citadoPor).toList()
      ..sort(compararNumeros);
    final centro = <String>[foco, ...ambos];
    final linhas = math.max(
      soCitadoPor.length,
      math.max(centro.length, soCita.length),
    );
    double topoColuna(int quantidade) =>
        20 + ((linhas - quantidade).clamp(0, linhas) * 80.0) / 2;
    void adicionarColuna(List<String> coluna, double x) {
      final topo = topoColuna(coluna.length);
      for (var i = 0; i < coluna.length; i++) {
        nos.add(montarNo(coluna[i], Offset(x, topo + i * 80.0)));
      }
    }

    // Quem cita fica a esquerda, o artigo aberto no centro e quem
    // ele cita a direita. Ligacao nos dois sentidos fica no centro,
    // junto do foco, sem duplicar o artigo.
    adicionarColuna(soCitadoPor, 12);
    adicionarColuna(centro, 142);
    adicionarColuna(soCita, 272);
  } else {
    final colunas = math.max(1, math.min(3, math.sqrt(numeros.length).ceil()));
    for (var i = 0; i < numeros.length; i++) {
      nos.add(
        montarNo(
          numeros[i],
          Offset((i % colunas) * 160.0 + 20, (i ~/ colunas) * 80.0 + 20),
        ),
      );
    }
  }

  String textoBase(ArtigoGrafoVacatio a) =>
      [a.texto, a.caput].where((t) => t.isNotEmpty).join('\n');
  final detalhes = <String, DetalheNoGrafoVacatio>{};
  for (final numero in numeros) {
    final art = mapa[numero]!;
    detalhes[numero] = DetalheNoGrafoVacatio(
      numero: numero,
      rotulo: rotulos[numero] ?? 'Art. $numero',
      citadoPor: [
        for (final e in arestas.where((e) => e.destino == numero))
          ConexaoGrafoVacatio(
            numero: e.origem,
            rotulo: rotulos[e.origem] ?? 'Art. ${e.origem}',
            caput: mapa[e.origem]?.caput.isNotEmpty == true
                ? mapa[e.origem]!.caput
                : _primeiraLinha(mapa[e.origem]?.texto ?? ''),
            trecho: e.motivo.isNotEmpty
                  ? e.motivo
                  : trechoMencaoGrafo(textoBase(mapa[e.origem]!), numero),
          ),
      ],
      cita: [
        for (final e in arestas.where((e) => e.origem == numero))
          ConexaoGrafoVacatio(
            numero: e.destino,
            rotulo: rotulos[e.destino] ?? 'Art. ${e.destino}',
            caput: mapa[e.destino]?.caput.isNotEmpty == true
                ? mapa[e.destino]!.caput
                : _primeiraLinha(mapa[e.destino]?.texto ?? ''),
            trecho: e.motivo.isNotEmpty
                  ? e.motivo
                  : trechoMencaoGrafo(textoBase(art), e.destino),
          ),
      ],
    );
  }
  return GrafoArtigosDados(nos, arestas, detalhes);
}

String _primeiraLinha(String texto) => texto
    .split('\n')
    .map((l) => l.trim())
    .firstWhere((l) => l.isNotEmpty, orElse: () => '');

// ---------------------------------------------------------------------------
// Cabecalho igual ao PageHeader real: voltar circular 48, titulo 17
// centralizado, subtitulo 12, faixa fixa com borda embaixo.
// ---------------------------------------------------------------------------

class _CabecalhoPaginaVacatio extends StatelessWidget {
  const _CabecalhoPaginaVacatio({
    required this.titulo,
    this.subtitulo,
    this.acaoDireita,
  });
  final String titulo;
  final String? subtitulo;
  final Widget? acaoDireita;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: _fundo,
        border: Border(bottom: BorderSide(color: _borda)),
      ),
      child: SafeArea(
        bottom: false,
        child: ConstrainedBox(
          constraints:
              const BoxConstraints(minHeight: alturaCabecalhoFixoEstudos),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                Expanded(
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: BotaoVoltarEstudos(onPressed: () => Navigator.maybePop(context)),
                  ),
                ),
                Flexible(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        titulo,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                          color: _texto,
                        ),
                      ),
                      if (subtitulo != null && subtitulo!.isNotEmpty)
                        Text(
                          subtitulo!,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 12,
                            color: _mutedTexto,
                          ),
                        ),
                    ],
                  ),
                ),
                Expanded(
                  child: Align(
                    alignment: Alignment.centerRight,
                    child: acaoDireita ?? const SizedBox(width: 48),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Tela do grafo, rota /grafo-artigos e overlay do artigo
// ---------------------------------------------------------------------------

typedef CarregarArtigosGrafo = Future<List<ArtigoGrafoVacatio>> Function(
  String tabela,
);

Future<List<ArtigoGrafoVacatio>> carregarArtigosGrafoSupabase(
  String tabela,
) async {
  if (tabela.isEmpty || supabaseAnonKeyVacatio.isEmpty) return const [];
  final db = Supabase.instance.client;
  try {
    final artigos = <ArtigoGrafoVacatio>[];
    for (var offset = 0; offset < 2000; offset += 1000) {
      final data = await db
          .from(tabela)
          .select('numero,caput,texto,paragrafos,incisos')
          .range(offset, offset + 999)
          .timeout(const Duration(seconds: 20));
      final linhas = (data as List).cast<Map<String, dynamic>>();
      artigos.addAll(linhas.map(ArtigoGrafoVacatio.deLinha));
      if (linhas.length < 1000) break;
    }
    return artigos;
  } catch (_) {
    // Fallback igual ao real: select tudo com limite de 500.
    final data = await db
        .from(tabela)
        .select('*')
        .limit(500)
        .timeout(const Duration(seconds: 20));
    return (data as List)
        .cast<Map<String, dynamic>>()
        .map(ArtigoGrafoVacatio.deLinha)
        .toList();
  }
}

class TelaGrafoArtigos extends StatefulWidget {
  const TelaGrafoArtigos({
    super.key,
    this.leiId,
    this.tabelaNome,
    this.leiNome,
    this.artigoNumero,
    this.artigosIniciais,
    this.carregarArtigos,
  });
  final String? leiId;
  final String? tabelaNome;
  final String? leiNome;
  final String? artigoNumero;
  final List<ArtigoGrafoVacatio>? artigosIniciais;
  final CarregarArtigosGrafo? carregarArtigos;

  @override
  State<TelaGrafoArtigos> createState() => _TelaGrafoArtigosState();
}

class _TelaGrafoArtigosState extends State<TelaGrafoArtigos>
    with SingleTickerProviderStateMixin {
  bool _carregando = true;
  GrafoArtigosDados? _grafo;
  bool _bannerFechado = false;
  String? _selecionado;
  late final AnimationController _fluxo = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  );
  // Nasce parado: so liga com o aviso do SomenteVisivel,
  // nunca repetindo abaixo da dobra antes da conferencia.
  bool _naTela = false;
  bool _tickerAtivo = true;
  bool _reduzirMovimento = false;

  void _sincronizarFluxo([bool? visivel]) {
    if (visivel != null) _naTela = visivel;
    if (!_naTela ||
        _reduzirMovimento || !_tickerAtivo) {
      _fluxo.stop();
      if (_fluxo.value == 0) _fluxo.value = .25;
    } else if (!_fluxo.isAnimating) {
      _fluxo.repeat();
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _tickerAtivo = TickerMode.valuesOf(context).enabled;
    _reduzirMovimento = MediaQuery.disableAnimationsOf(context);
    _sincronizarFluxo();
  }

  @override
  void initState() {
    super.initState();
    _carregar();
  }

  @override
  void dispose() {
    _fluxo.dispose();
    super.dispose();
  }

  Future<void> _carregar() async {
    final prefs = await SharedPreferences.getInstance();
    if (mounted) {
      setState(
        () => _bannerFechado = prefs.getString('grafo-banner-dismissed') == '1',
      );
    }
    var artigos = widget.artigosIniciais ?? const <ArtigoGrafoVacatio>[];
    final curadoCp = ehGrafoCp1a20(widget.leiId, widget.artigoNumero);
    if (!curadoCp &&
        artigos.length <= 1 &&
        (widget.tabelaNome?.isNotEmpty ?? false)) {
      try {
        artigos =
            await (widget.carregarArtigos ?? carregarArtigosGrafoSupabase)(
              widget.tabelaNome!,
            );
      } catch (_) {
        artigos = const [];
      }
    }
    if (!mounted) return;
    setState(() {
      _grafo = montarGrafoArtigosVacatio(
        artigos,
        artigoFoco: widget.artigoNumero,
        grafoCp1a20: curadoCp,
      );
      _carregando = false;
    });
  }

  Future<void> _fecharBanner() async {
    setState(() => _bannerFechado = true);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('grafo-banner-dismissed', '1');
  }

  void _abrirDetalhe(NoGrafoVacatio no) {
    final detalhe = _grafo?.detalhe(no.id);
    if (detalhe == null) return;
    setState(() => _selecionado = no.id);
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black.withValues(alpha: .3),
      builder: (_) => _FolhaConexoesGrafo(detalhe: detalhe),
    ).whenComplete(() {
      if (mounted) setState(() => _selecionado = null);
    });
  }

  @override
  Widget build(BuildContext context) {
    final grafo = _grafo;
    NoGrafoVacatio? noFocado;
    if (grafo != null) {
      for (final no in grafo.nos) {
        if (no.focado) {
          noFocado = no;
          break;
        }
      }
    }
    final rotuloFoco = noFocado?.rotulo;
    final semConexaoDoFoco =
        rotuloFoco != null && (grafo?.arestas.isEmpty ?? false);
    return Scaffold(
      backgroundColor: _fundo,
      body: Column(
        children: [
          _CabecalhoPaginaVacatio(
            titulo: 'Grafo de Conexões',
            subtitulo: widget.leiNome?.isNotEmpty == true
                ? rotuloFoco == null
                      ? widget.leiNome
                      : '${widget.leiNome} · $rotuloFoco'
                : rotuloFoco ?? 'Artigos conectados',
            acaoDireita: grafo != null && grafo.nos.isNotEmpty
                ? Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: _mutedFundo.withValues(alpha: .6),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      rotuloFoco == null
                          ? '${grafo.nos.length} arts · ${grafo.arestas.length} conexões'
                          : '${grafo.arestas.length} conexões',
                      style: const TextStyle(fontSize: 12, color: _mutedTexto),
                    ),
                  )
                : null,
          ),
          if (!_bannerFechado &&
              !_carregando &&
              grafo != null &&
              grafo.nos.isNotEmpty)
            Container(
              margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: _principal.withValues(alpha: .1),
                border: Border.all(color: _principal.withValues(alpha: .2)),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.info_outline, size: 20, color: _principal),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text.rich(
                      TextSpan(
                        children: rotuloFoco == null
                            ? const [
                                TextSpan(
                                  text:
                                      'Este mapa mostra como os artigos desta lei ',
                                ),
                                TextSpan(
                                  text: 'se citam entre si',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w400,
                                  ),
                                ),
                                TextSpan(
                                  text:
                                      '. Cada ponto é um artigo e as setas mostram referências cruzadas. Toque em qualquer artigo para ver os detalhes da conexão.',
                                ),
                              ]
                            : [
                                TextSpan(
                                  text: 'Este mapa mostra só o $rotuloFoco: ',
                                ),
                                const TextSpan(
                                  text: 'quem cita ele',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w400,
                                  ),
                                ),
                                const TextSpan(text: ' à esquerda e '),
                                const TextSpan(
                                  text: 'quem ele cita',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w400,
                                  ),
                                ),
                                const TextSpan(
                                  text:
                                      ' à direita. Toque em um artigo ligado para ver o motivo da conexão.',
                                ),
                              ],
                      ),
                      style: const TextStyle(
                        fontSize: 12,
                        height: 1.6,
                        color: Color(0xCCFAFAFA),
                      ),
                    ),
                  ),
                  Material(
                    color: _mutedFundo.withValues(alpha: .6),
                    shape: const CircleBorder(),
                    child: InkWell(
                      customBorder: const CircleBorder(),
                      onTap: _fecharBanner,
                      child: const SizedBox(
                        width: 24,
                        height: 24,
                        child: Icon(Icons.close, size: 14, color: _mutedTexto),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          Expanded(
            child: _carregando
                ? const Center(
                    child: CircularProgressIndicator(color: _principal),
                  )
                : grafo == null || grafo.nos.isEmpty || semConexaoDoFoco
                ? Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 32),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(
                          Icons.link,
                          size: 40,
                          color: Color(0x669E9E9E),
                        ),
                        const SizedBox(height: 12),
                        const Text(
                          'Nenhuma conexão encontrada',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w400,
                            color: Color(0xCCFAFAFA),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          rotuloFoco == null
                              ? 'Este artigo não cita outros dispositivos, ou a lei não possui referências cruzadas detectadas.'
                              : 'O $rotuloFoco não cita outro artigo e nenhum artigo cita ele nas referências detectadas.',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 12,
                            height: 1.6,
                            color: _mutedTexto,
                          ),
                        ),
                      ],
                    ),
                  )
                : Stack(
                    children: [
                      Positioned.fill(child: _lienzo(grafo)),
                      if (_selecionado == null)
                        Positioned(
                          top: 12,
                          left: 0,
                          right: 0,
                          child: Center(
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: _card.withValues(alpha: .9),
                                border: Border.all(
                                  color: _borda.withValues(alpha: .5),
                                ),
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Text(
                                rotuloFoco == null
                                    ? 'Toque em um artigo para ver suas conexões'
                                    : 'Toque em um artigo ligado ao $rotuloFoco',
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: _mutedTexto,
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }

  Widget _lienzo(GrafoArtigosDados grafo) {
    final larguraNos =
        grafo.nos.map((n) => n.posicao.dx).reduce(math.max) + 180;
    final alturaNos = grafo.nos.map((n) => n.posicao.dy).reduce(math.max) + 100;
    return LayoutBuilder(
      builder: (context, limites) {
        final largura = math.max(larguraNos, limites.maxWidth);
        final altura = math.max(alturaNos, limites.maxHeight);
        final dx = (largura - larguraNos) / 2;
        final dy = (altura - alturaNos) / 2;
        Offset centro(NoGrafoVacatio n) =>
            Offset(n.posicao.dx + dx + 34, n.posicao.dy + dy + 15);
        final centros = {for (final n in grafo.nos) n.id: centro(n)};
        return InteractiveViewer(
          minScale: 0.3,
          maxScale: 3,
          boundaryMargin: const EdgeInsets.all(240),
          child: SizedBox(
            width: largura,
            height: altura,
            child: Stack(
              children: [
                Positioned.fill(
                  child: SomenteVisivelEstudos(
                    aoMudar: _sincronizarFluxo,
                    // Fluxo isolado: repintar as arestas nao
                    // repinta os nos do grafo, regra 613.
                    child: RepaintBoundary(
                      child: AnimatedBuilder(
                        animation: _fluxo,
                        builder: (_, __) => CustomPaint(
                          painter: _PintorGrafo(
                            grafo.arestas,
                            centros,
                            _fluxo.value,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                for (final no in grafo.nos)
                  Positioned(
                    left: no.posicao.dx + dx,
                    top: no.posicao.dy + dy,
                    child: Material(
                      color: no.focado ? _principal : _card,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                        side: BorderSide(
                          color: no.focado ? _principal : _borda,
                          width: no.focado ? 2 : 1,
                        ),
                      ),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(12),
                        onTap: () => _abrirDetalhe(no),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 6,
                          ),
                          child: Text(
                            no.rotulo,
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w400,
                              color: no.focado ? Colors.white : _texto,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _PintorGrafo extends CustomPainter {
  const _PintorGrafo(this.arestas, this.centros, this.fase);
  final List<ArestaGrafoVacatio> arestas;
  final Map<String, Offset> centros;
  final double fase;

  @override
  void paint(Canvas canvas, Size size) {
    final ponto = Paint()..color = _borda.withValues(alpha: .55);
    for (var x = 0.0; x < size.width; x += 20) {
      for (var y = 0.0; y < size.height; y += 20) {
        canvas.drawCircle(Offset(x, y), 1, ponto);
      }
    }
    final linha = Paint()
      ..color = _principal
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke;
    final seta = Paint()..color = _principal;
    for (final e in arestas) {
      final a = centros[e.origem];
      final b = centros[e.destino];
      if (a == null || b == null) continue;
      final vetor = b - a;
      final distancia = vetor.distance;
      if (distancia == 0) continue;
      final direcao = vetor / distancia;
      final fim = b - direcao * 42;
      // Traco animado igual ao animated do ReactFlow.
      const traco = 7.0;
      const vao = 6.0;
      var percorrido = -fase * (traco + vao);
      while (percorrido < distancia - 42) {
        final inicio = math.max(percorrido, 0.0);
        final termino = math.min(percorrido + traco, distancia - 42);
        if (termino > inicio) {
          canvas.drawLine(a + direcao * inicio, a + direcao * termino, linha);
        }
        percorrido += traco + vao;
      }
      final perpendicular = Offset(-direcao.dy, direcao.dx);
      final caminho = Path()
        ..moveTo(fim.dx, fim.dy)
        ..lineTo(
          (fim - direcao * 10 + perpendicular * 5).dx,
          (fim - direcao * 10 + perpendicular * 5).dy,
        )
        ..lineTo(
          (fim - direcao * 10 - perpendicular * 5).dx,
          (fim - direcao * 10 - perpendicular * 5).dy,
        )
        ..close();
      canvas.drawPath(caminho, seta);
    }
  }

  @override
  bool shouldRepaint(_PintorGrafo antigo) =>
      antigo.fase != fase ||
      antigo.arestas != arestas ||
      antigo.centros != centros;
}

class _FolhaConexoesGrafo extends StatefulWidget {
  const _FolhaConexoesGrafo({required this.detalhe});
  final DetalheNoGrafoVacatio detalhe;
  @override
  State<_FolhaConexoesGrafo> createState() => _FolhaConexoesGrafoState();
}

class _FolhaConexoesGrafoState extends State<_FolhaConexoesGrafo> {
  String _aba = 'citado-por';

  @override
  Widget build(BuildContext context) {
    final d = widget.detalhe;
    final altura = MediaQuery.sizeOf(context).height * .8;
    return Container(
      height: altura,
      decoration: const BoxDecoration(
        color: _card,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        border: Border(top: BorderSide(color: _borda)),
      ),
      child: Column(
        children: [
          Container(
            width: 40,
            height: 4,
            margin: const EdgeInsets.only(top: 12, bottom: 4),
            decoration: BoxDecoration(
              color: _mutedTexto.withValues(alpha: .2),
              borderRadius: BorderRadius.circular(999),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    d.rotulo,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w400,
                      color: _principal,
                    ),
                  ),
                ),
                Material(
                  color: _mutedFundo.withValues(alpha: .6),
                  shape: const CircleBorder(),
                  child: InkWell(
                    customBorder: const CircleBorder(),
                    onTap: () => Navigator.pop(context),
                    child: const SizedBox(
                      width: 32,
                      height: 32,
                      child: Icon(Icons.close, size: 16, color: _mutedTexto),
                    ),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
            child: Row(
              children: [
                _abaBotao('citado-por', 'É citado por', d.citadoPor.length),
                const SizedBox(width: 4),
                _abaBotao('cita', 'Cita', d.cita.length),
              ],
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
              children: _aba == 'citado-por'
                  ? (d.citadoPor.isEmpty
                        ? const [
                            _VazioConexao(
                              'Nenhum artigo cita este dispositivo.',
                            ),
                          ]
                        : [
                            for (final c in d.citadoPor) ...[
                              _cartaoConexao(c, citadoPor: true),
                              const SizedBox(height: 12),
                            ],
                          ])
                  : (d.cita.isEmpty
                        ? const [
                            _VazioConexao(
                              'Este artigo não cita outros dispositivos.',
                            ),
                          ]
                        : [
                            for (final c in d.cita) ...[
                              _cartaoConexao(c, citadoPor: false),
                              const SizedBox(height: 12),
                            ],
                          ]),
            ),
          ),
        ],
      ),
    );
  }

  Widget _abaBotao(String chave, String rotulo, int total) {
    final ativa = _aba == chave;
    return Expanded(
      child: Material(
        color: ativa ? _principal : _mutedFundo.withValues(alpha: .5),
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () => setState(() => _aba = chave),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Text(
              '$rotulo${total > 0 ? ' ($total)' : ''}',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w400,
                color: ativa ? Colors.white : _mutedTexto,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _cartaoConexao(ConexaoGrafoVacatio c, {required bool citadoPor}) {
    final d = widget.detalhe;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: citadoPor
            ? _mutedFundo.withValues(alpha: .4)
            : _principal.withValues(alpha: .1),
        border: Border.all(
          color: citadoPor
              ? _borda.withValues(alpha: .5)
              : _principal.withValues(alpha: .2),
        ),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                citadoPor ? Icons.arrow_back : Icons.arrow_forward,
                size: 14,
                color: citadoPor ? _mutedTexto : _principal,
              ),
              const SizedBox(width: 8),
              Text(
                c.rotulo,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w400,
                  color: _texto,
                ),
              ),
            ],
          ),
          if (c.trecho.isNotEmpty) ...[
            const SizedBox(height: 12),
            Container(
              margin: const EdgeInsets.only(left: 20),
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
              decoration: BoxDecoration(
                color: _fundo.withValues(alpha: .6),
                border: Border.all(color: _borda.withValues(alpha: .3)),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Trecho da menção:',
                    style: TextStyle(fontSize: 10, color: _mutedTexto),
                  ),
                  const SizedBox(height: 4),
                  _trechoDestacado(c.trecho, citadoPor ? d.numero : c.numero),
                ],
              ),
            ),
          ],
          const SizedBox(height: 12),
          Container(
            margin: const EdgeInsets.only(left: 20),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: _principal.withValues(alpha: .05),
              border: Border.all(color: _principal.withValues(alpha: .1)),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  '💡 O que isso significa?',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w400,
                    color: _principal,
                  ),
                ),
                const SizedBox(height: 4),
                Text.rich(
                  citadoPor
                      ? TextSpan(
                          children: [
                            const TextSpan(text: 'O '),
                            TextSpan(
                              text: c.rotulo,
                              style: const TextStyle(
                                fontWeight: FontWeight.w400,
                              ),
                            ),
                            const TextSpan(text: ' faz referência direta ao '),
                            TextSpan(
                              text: d.rotulo,
                              style: const TextStyle(
                                fontWeight: FontWeight.w400,
                              ),
                            ),
                            TextSpan(
                              text:
                                  '. Isso significa que o conteúdo do ${c.rotulo} depende ou complementa o que está disposto no ${d.rotulo}. Para compreensão completa, ambos devem ser lidos em conjunto.',
                            ),
                          ],
                        )
                      : TextSpan(
                          children: [
                            const TextSpan(text: 'O '),
                            TextSpan(
                              text: d.rotulo,
                              style: const TextStyle(
                                fontWeight: FontWeight.w400,
                              ),
                            ),
                            const TextSpan(text: ' menciona o '),
                            TextSpan(
                              text: c.rotulo,
                              style: const TextStyle(
                                fontWeight: FontWeight.w400,
                              ),
                            ),
                            TextSpan(
                              text:
                                  ' em seu texto. Isso indica que o conteúdo do ${d.rotulo} se baseia, remete ou condiciona algo ao que está previsto no ${c.rotulo}.',
                            ),
                          ],
                        ),
                  style: const TextStyle(
                    fontSize: 12,
                    height: 1.6,
                    color: Color(0xB3FAFAFA),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Padding(
            padding: const EdgeInsets.only(left: 20),
            child: Text(
              c.caput.isEmpty ? 'Sem texto disponível' : c.caput,
              style: const TextStyle(
                fontSize: 12,
                height: 1.6,
                color: Color(0x99FAFAFA),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _trechoDestacado(String trecho, String refNumero) {
    final regex = RegExp(
      '(art(?:igo)?\\.?\\s*${RegExp.escape(refNumero)}[º°]?)',
      caseSensitive: false,
    );
    final partes = <TextSpan>[];
    var ultimo = 0;
    for (final m in regex.allMatches(trecho)) {
      if (m.start > ultimo) {
        partes.add(TextSpan(text: trecho.substring(ultimo, m.start)));
      }
      partes.add(
        TextSpan(
          text: trecho.substring(m.start, m.end),
          style: const TextStyle(
            color: _texto,
            backgroundColor: Color(0x99FDE047),
          ),
        ),
      );
      ultimo = m.end;
    }
    if (ultimo < trecho.length) {
      partes.add(TextSpan(text: trecho.substring(ultimo)));
    }
    return Text.rich(
      TextSpan(children: partes),
      style: const TextStyle(
        fontSize: 12,
        fontStyle: FontStyle.italic,
        color: Color(0x99FAFAFA),
      ),
    );
  }
}

class _VazioConexao extends StatelessWidget {
  const _VazioConexao(this.texto);
  final String texto;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 24),
    child: Text(
      texto,
      textAlign: TextAlign.center,
      style: const TextStyle(fontSize: 14, color: _mutedTexto),
    ),
  );
}

// ---------------------------------------------------------------------------
// Explicacao da Lei, rota /explicacao-lei e explicacaoWorker.ts
// ---------------------------------------------------------------------------

const modosExplicacaoVacatio = <String>[
  'explicacao',
  'exemplo',
  'termos',
  'sugerir_perguntas',
];

const gruposExplicacaoVacatio = <(String, String)>[
  ('Constituição', 'constituicao'),
  ('Códigos', 'codigo'),
  ('Estatutos', 'estatuto'),
  ('Leis Especiais', 'lei-especial'),
  ('Previdenciário', 'previdenciario'),
];

/// Mesma ordem do ALL_LAWS real: constituicao, codigos, estatutos,
/// leis especiais e previdenciario. OAB e demais tipos ficam fora.
List<LeiExplicacaoVacatio> ordenarLeisExplicacaoVacatio(
  List<LeiExplicacaoVacatio> leis,
) => [
  for (final grupo in gruposExplicacaoVacatio)
    ...leis.where((l) => l.tipo == grupo.$2),
];

class LogExplicacaoVacatio {
  const LogExplicacaoVacatio(this.hora, this.texto, this.tipo);
  final String hora;
  final String texto;
  final String tipo; // info, success, error, skip
}

class EstadoExplicacaoVacatio {
  const EstadoExplicacaoVacatio({
    this.rodando = false,
    this.leiAtual = '',
    this.artigoAtual = '',
    this.modoAtual = '',
    this.progressoLei = 0,
    this.totalLei = 0,
    this.feitas = 0,
    this.totalGeral = 0,
    this.gerados = 0,
    this.existentes = 0,
    this.erros = 0,
    this.logs = const [],
  });
  final bool rodando;
  final String leiAtual;
  final String artigoAtual;
  final String modoAtual;
  final int progressoLei;
  final int totalLei;
  final int feitas;
  final int totalGeral;
  final int gerados;
  final int existentes;
  final int erros;
  final List<LogExplicacaoVacatio> logs;

  EstadoExplicacaoVacatio copiar({
    bool? rodando,
    String? leiAtual,
    String? artigoAtual,
    String? modoAtual,
    int? progressoLei,
    int? totalLei,
    int? feitas,
    int? totalGeral,
    int? gerados,
    int? existentes,
    int? erros,
    List<LogExplicacaoVacatio>? logs,
  }) => EstadoExplicacaoVacatio(
    rodando: rodando ?? this.rodando,
    leiAtual: leiAtual ?? this.leiAtual,
    artigoAtual: artigoAtual ?? this.artigoAtual,
    modoAtual: modoAtual ?? this.modoAtual,
    progressoLei: progressoLei ?? this.progressoLei,
    totalLei: totalLei ?? this.totalLei,
    feitas: feitas ?? this.feitas,
    totalGeral: totalGeral ?? this.totalGeral,
    gerados: gerados ?? this.gerados,
    existentes: existentes ?? this.existentes,
    erros: erros ?? this.erros,
    logs: logs ?? this.logs,
  );
}

typedef CarregarArtigosExplicacao = Future<List<ArtigoGrafoVacatio>> Function(
  LeiExplicacaoVacatio lei,
);
typedef CacheExplicacao = Future<Map<String, Set<String>>> Function(
  LeiExplicacaoVacatio lei,
);
typedef GerarExplicacao = Future<String> Function(
  String modo,
  String texto,
  String artigoNumero,
  String leiNome,
);
typedef GravarExplicacao = Future<void> Function(
  LeiExplicacaoVacatio lei,
  String artigoNumero,
  String modo,
  String texto,
);

/// Worker singleton igual ao explicacaoWorker real. Dependencias
/// injetaveis para teste sem rede, padrao no mesmo Supabase.
class ExplicacaoLeiWorkerVacatio {
  ExplicacaoLeiWorkerVacatio({
    CarregarArtigosExplicacao? carregarArtigos,
    CacheExplicacao? cache,
    GerarExplicacao? gerar,
    GravarExplicacao? gravar,
    Duration pausa = const Duration(milliseconds: 1500),
  }) : _carregarArtigos = carregarArtigos ?? _artigosSupabase,
       _cache = cache ?? _cacheSupabase,
       _gerar = gerar ?? _gerarSupabase,
       _gravar = gravar ?? _gravarSupabase,
       _pausa = pausa;

  static final instancia = ExplicacaoLeiWorkerVacatio();

  final CarregarArtigosExplicacao _carregarArtigos;
  final CacheExplicacao _cache;
  final GerarExplicacao _gerar;
  final GravarExplicacao _gravar;
  final Duration _pausa;
  final estado = ValueNotifier<EstadoExplicacaoVacatio>(
    const EstadoExplicacaoVacatio(),
  );
  bool _cancelado = false;

  void _atualizar(EstadoExplicacaoVacatio novo) => estado.value = novo;

  void _log(String texto, [String tipo = 'info']) {
    final agora = DateTime.now();
    String dois(int n) => n.toString().padLeft(2, '0');
    final hora =
        '${dois(agora.hour)}:${dois(agora.minute)}:${dois(agora.second)}';
    _atualizar(
      estado.value.copiar(
        logs: [...estado.value.logs, LogExplicacaoVacatio(hora, texto, tipo)],
      ),
    );
  }

  void parar() {
    _cancelado = true;
    _atualizar(estado.value.copiar(rodando: false));
    _log('⏹️ Processamento interrompido pelo usuário.');
  }

  Future<void> iniciar(
    List<LeiExplicacaoVacatio> todas,
    Set<String> selecionadas,
  ) async {
    if (estado.value.rodando) return;
    final leis = ordenarLeisExplicacaoVacatio(todas)
        .where((l) => selecionadas.contains(l.id))
        .toList();
    if (leis.isEmpty) return;
    _cancelado = false;
    _atualizar(EstadoExplicacaoVacatio(rodando: true, totalGeral: leis.length));
    _log('🚀 Iniciando processamento de ${leis.length} lei(s)...');

    for (var li = 0; li < leis.length; li++) {
      if (_cancelado) break;
      final lei = leis[li];
      _atualizar(
        estado.value.copiar(leiAtual: '${lei.nome} (${lei.sigla})', feitas: li),
      );
      _log('📖 Processando: ${lei.nome} (${lei.sigla})');

      List<ArtigoGrafoVacatio> artigos;
      try {
        artigos = await _carregarArtigos(lei);
      } catch (_) {
        _log('❌ Erro ao carregar artigos de ${lei.sigla}', 'error');
        _atualizar(estado.value.copiar(erros: estado.value.erros + 1));
        continue;
      }

      var cacheMap = <String, Set<String>>{};
      try {
        cacheMap = await _cache(lei);
      } catch (_) {
        _log('⚠️ Fallback: verificação individual para ${lei.sigla}');
      }

      _atualizar(
        estado.value.copiar(totalLei: artigos.length, progressoLei: 0),
      );
      for (var ai = 0; ai < artigos.length; ai++) {
        if (_cancelado) break;
        final art = artigos[ai];
        final numero = art.numero;
        _atualizar(
          estado.value.copiar(artigoAtual: numero, progressoLei: ai + 1),
        );
        final emCache = cacheMap[numero] ?? const <String>{};
        final faltantes = modosExplicacaoVacatio
            .where((m) => !emCache.contains(m))
            .toList();
        if (faltantes.isEmpty) {
          _atualizar(
            estado.value.copiar(existentes: estado.value.existentes + 1),
          );
          _log('⏭️ ${lei.sigla}, $numero [já completo]', 'skip');
          continue;
        }
        for (final modo in faltantes) {
          if (_cancelado) break;
          _atualizar(estado.value.copiar(modoAtual: modo));
          try {
            var textoEnvio = art.caput.isNotEmpty ? art.caput : art.texto;
            if (modo == 'sugerir_perguntas') {
              textoEnvio = [
                art.caput.isNotEmpty ? art.caput : art.texto,
                ...art.incisos,
                ...art.paragrafos,
              ].where((t) => t.isNotEmpty).join('\n\n');
            }
            final resposta = await _gerar(modo, textoEnvio, numero, lei.nome);
            if (resposta.trim().isEmpty) {
              throw StateError('Resposta vazia');
            }
            await _gravar(lei, numero, modo, resposta);
            _atualizar(estado.value.copiar(gerados: estado.value.gerados + 1));
            _log('✅ ${lei.sigla}, $numero [$modo]', 'success');
          } catch (e) {
            _atualizar(estado.value.copiar(erros: estado.value.erros + 1));
            _log(
              '❌ ${lei.sigla}, $numero [$modo]: ${_mensagemErro(e)}',
              'error',
            );
          }
          if (_pausa > Duration.zero) await Future<void>.delayed(_pausa);
        }
      }
      _log('✅ ${lei.sigla} finalizado!', 'success');
    }

    _atualizar(estado.value.copiar(feitas: leis.length, rodando: false));
    _log('🎉 Processamento concluído!');
  }

  static String _mensagemErro(Object e) {
    if (e is FunctionException) {
      final detalhes = e.details;
      if (detalhes is Map && detalhes['error'] != null) {
        return '${detalhes['error']}';
      }
      return e.reasonPhrase ?? 'Erro ${e.status}';
    }
    if (e is PostgrestException) return e.message;
    return '$e'.replaceFirst('Bad state: ', '');
  }

  static Future<List<ArtigoGrafoVacatio>> _artigosSupabase(
    LeiExplicacaoVacatio lei,
  ) async {
    final db = Supabase.instance.client;
    final artigos = <ArtigoGrafoVacatio>[];
    for (var offset = 0; offset < 2000; offset += 1000) {
      final data = await db
          .from(lei.tabela)
          .select('numero,caput,texto,incisos,paragrafos')
          .range(offset, offset + 999)
          .timeout(const Duration(seconds: 20));
      final linhas = (data as List).cast<Map<String, dynamic>>();
      artigos.addAll(
        linhas
            .map(ArtigoGrafoVacatio.deLinha)
            .where((a) => a.numero.isNotEmpty),
      );
      if (linhas.length < 1000) break;
    }
    return artigos;
  }

  static Future<Map<String, Set<String>>> _cacheSupabase(
    LeiExplicacaoVacatio lei,
  ) async {
    final data = await Supabase.instance.client
        .rpc('contar_cache_por_lei', params: {'p_tabela': lei.tabela})
        .timeout(const Duration(seconds: 20));
    final mapa = <String, Set<String>>{};
    for (final linha in (data as List).cast<Map<String, dynamic>>()) {
      final modos = linha['modos_cached'];
      mapa[_txt(linha['artigo_numero'])] = modos is List
          ? modos.map((m) => '$m').toSet()
          : <String>{};
    }
    return mapa;
  }

  static Future<String> _gerarSupabase(
    String modo,
    String texto,
    String artigoNumero,
    String leiNome,
  ) async {
    // So o modo viaja: destino, modelo, admin e cota sao do servidor.
    // A sessao vai explicita para o servidor conferir quem pede.
    final sessao = Supabase.instance.client.auth.currentSession;
    if (sessao == null) {
      throw StateError('Entre na sua conta para gerar explicações.');
    }
    final res = await Supabase.instance.client.functions
        .invoke(
          'assistente-juridica',
          headers: {'Authorization': 'Bearer ${sessao.accessToken}'},
          body: {
            'mode': modo,
            'artigoTexto': texto,
            'artigoNumero': artigoNumero,
            'leiNome': leiNome,
          },
        )
        .timeout(const Duration(seconds: 90));
    final dados = res.data;
    if (dados is Map) {
      if (dados['error'] != null) throw StateError('${dados['error']}');
      return _txt(dados['reply']);
    }
    return '';
  }

  static Future<void> _gravarSupabase(
    LeiExplicacaoVacatio lei,
    String artigoNumero,
    String modo,
    String texto,
  ) async {
    await Supabase.instance.client
        .from('artigo_ai_cache')
        .insert({
          'tabela_codigo': lei.tabela,
          'numero_artigo': artigoNumero,
          'tipo': modo,
          'conteudo': texto,
        })
        .timeout(const Duration(seconds: 20));
  }
}

class TelaExplicacaoLei extends StatefulWidget {
  const TelaExplicacaoLei({
    super.key,
    required this.leis,
    this.worker,
    this.emailUsuario,
  });
  final List<LeiExplicacaoVacatio> leis;
  final ExplicacaoLeiWorkerVacatio? worker;

  /// Injecao para teste. Sem valor, le a sessao do Supabase.
  final String? emailUsuario;

  @override
  State<TelaExplicacaoLei> createState() => _TelaExplicacaoLeiState();
}

class _TelaExplicacaoLeiState extends State<TelaExplicacaoLei> {
  final _selecionadas = <String>{};
  final _rolagemLog = ScrollController();

  ExplicacaoLeiWorkerVacatio get _worker =>
      widget.worker ?? ExplicacaoLeiWorkerVacatio.instancia;

  bool get _admin {
    final email =
        widget.emailUsuario ??
        (supabaseAnonKeyVacatio.isEmpty
            ? null
            : Supabase.instance.client.auth.currentUser?.email);
    return ehEmailAdminVacatio(email);
  }

  @override
  void dispose() {
    _rolagemLog.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final leis = ordenarLeisExplicacaoVacatio(widget.leis);
    return Scaffold(
      backgroundColor: _fundo,
      body: Column(
        children: [
          const _CabecalhoPaginaVacatio(
            titulo: 'Gerar Explicações (IA)',
            subtitulo: 'IA gera explicações artigo por artigo',
          ),
          Expanded(
            child: ValueListenableBuilder<EstadoExplicacaoVacatio>(
              valueListenable: _worker.estado,
              builder: (context, estado, _) {
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  if (_rolagemLog.hasClients) {
                    _rolagemLog.jumpTo(_rolagemLog.position.maxScrollExtent);
                  }
                });
                final pctGeral = estado.totalGeral > 0
                    ? (estado.feitas / estado.totalGeral * 100).round()
                    : 0;
                final pctLei = estado.totalLei > 0
                    ? (estado.progressoLei / estado.totalLei * 100).round()
                    : 0;
                return ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    if (!estado.rodando) ...[
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Expanded(
                            child: Text(
                              'Selecione as leis',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w400,
                                color: _texto,
                              ),
                            ),
                          ),
                          TextButton(
                            onPressed: () => setState(() {
                              final todas = leis.map((l) => l.id).toSet();
                              if (todas.every(_selecionadas.contains)) {
                                _selecionadas.clear();
                              } else {
                                _selecionadas
                                  ..clear()
                                  ..addAll(todas);
                              }
                            }),
                            style: TextButton.styleFrom(
                              foregroundColor: _texto,
                              textStyle: const TextStyle(fontSize: 12),
                            ),
                            child: Text(
                              leis.every((l) => _selecionadas.contains(l.id))
                                  ? 'Desmarcar todas'
                                  : 'Selecionar todas',
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      for (final grupo in gruposExplicacaoVacatio) ...[
                        _grupoLeis(
                          grupo.$1,
                          leis.where((l) => l.tipo == grupo.$2).toList(),
                        ),
                        const SizedBox(height: 12),
                      ],
                      const SizedBox(height: 8),
                    ],
                    if (!estado.rodando)
                      FilledButton.icon(
                        onPressed: _selecionadas.isEmpty || !_admin
                            ? null
                            : () => _worker.iniciar(leis, {..._selecionadas}),
                        icon: const Icon(Icons.play_arrow, size: 16),
                        label: Text(
                          'Iniciar (${_selecionadas.length} selecionada${_selecionadas.length != 1 ? 's' : ''})',
                        ),
                        style: FilledButton.styleFrom(
                          backgroundColor: _principal,
                          foregroundColor: Colors.white,
                          minimumSize: const Size.fromHeight(44),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                      )
                    else
                      FilledButton.icon(
                        onPressed: _worker.parar,
                        icon: const Icon(Icons.stop, size: 16),
                        label: const Text('Parar'),
                        style: FilledButton.styleFrom(
                          backgroundColor: const Color(0xFFDC2626),
                          foregroundColor: Colors.white,
                          minimumSize: const Size.fromHeight(44),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                      ),
                    if (!_admin && !estado.rodando) ...[
                      const SizedBox(height: 8),
                      const Text(
                        'Geração restrita a conta administrativa, igual ao acesso pelas Funções do admin em Estudos Jurídicos.',
                        style: TextStyle(fontSize: 12, color: _mutedTexto),
                      ),
                    ],
                    if (estado.rodando ||
                        estado.gerados > 0 ||
                        estado.erros > 0 ||
                        estado.existentes > 0) ...[
                      const SizedBox(height: 20),
                      Row(
                        children: [
                          _cartaoStat(
                            Icons.check_circle_outline,
                            const Color(0xFF22C55E),
                            estado.gerados,
                            'Gerados',
                          ),
                          const SizedBox(width: 12),
                          _cartaoStat(
                            Icons.check,
                            _principal,
                            estado.existentes,
                            'Já existentes',
                          ),
                          const SizedBox(width: 12),
                          _cartaoStat(
                            Icons.error_outline,
                            const Color(0xFFEF4444),
                            estado.erros,
                            'Erros',
                          ),
                        ],
                      ),
                    ],
                    if (estado.rodando) ...[
                      const SizedBox(height: 20),
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: _caixa(),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                const SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: _principal,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    estado.leiAtual,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w400,
                                      color: _texto,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            if (estado.artigoAtual.isNotEmpty) ...[
                              const SizedBox(height: 12),
                              Text.rich(
                                TextSpan(
                                  children: [
                                    const TextSpan(text: 'Artigo: '),
                                    TextSpan(
                                      text: estado.artigoAtual,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w400,
                                        color: _texto,
                                      ),
                                    ),
                                    if (estado.modoAtual.isNotEmpty) ...[
                                      const TextSpan(text: ', '),
                                      TextSpan(
                                        text: estado.modoAtual,
                                        style: const TextStyle(
                                          color: _principal,
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: _mutedTexto,
                                ),
                              ),
                            ],
                            const SizedBox(height: 12),
                            _barraProgresso(
                              'Lei atual',
                              '${estado.progressoLei}/${estado.totalLei} ($pctLei%)',
                              pctLei / 100,
                            ),
                            const SizedBox(height: 12),
                            _barraProgresso(
                              'Progresso geral',
                              '${estado.feitas}/${estado.totalGeral} ($pctGeral%)',
                              pctGeral / 100,
                            ),
                          ],
                        ),
                      ),
                    ],
                    if (estado.logs.isNotEmpty) ...[
                      const SizedBox(height: 20),
                      Container(
                        decoration: _caixa(),
                        clipBehavior: Clip.antiAlias,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 8,
                              ),
                              decoration: const BoxDecoration(
                                color: Color(0x4D242424),
                                border: Border(
                                  bottom: BorderSide(color: _borda),
                                ),
                              ),
                              child: const Text(
                                'Log de atividade',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w400,
                                  color: _mutedTexto,
                                ),
                              ),
                            ),
                            SizedBox(
                              height: 256,
                              child: ListView.builder(
                                controller: _rolagemLog,
                                padding: const EdgeInsets.all(12),
                                itemCount: estado.logs.length,
                                itemBuilder: (_, i) {
                                  final log = estado.logs[i];
                                  final cor = switch (log.tipo) {
                                    'success' => const Color(0xFF22C55E),
                                    'error' => const Color(0xFFEF4444),
                                    'skip' => _mutedTexto,
                                    _ => _texto,
                                  };
                                  return Padding(
                                    padding: const EdgeInsets.only(bottom: 4),
                                    child: Text.rich(
                                      TextSpan(
                                        children: [
                                          TextSpan(
                                            text: '[${log.hora}] ',
                                            style: const TextStyle(
                                              color: _mutedTexto,
                                            ),
                                          ),
                                          TextSpan(text: log.texto),
                                        ],
                                      ),
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontFamily: 'monospace',
                                        color: cor,
                                      ),
                                    ),
                                  );
                                },
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                    const SizedBox(height: 24),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  BoxDecoration _caixa() => BoxDecoration(
    color: _card,
    border: Border.all(color: _borda),
    borderRadius: BorderRadius.circular(8),
  );

  Widget _grupoLeis(String rotulo, List<LeiExplicacaoVacatio> leis) {
    if (leis.isEmpty) return const SizedBox.shrink();
    final ids = leis.map((l) => l.id).toList();
    final marcadas = ids.where(_selecionadas.contains).length;
    final todas = marcadas == ids.length;
    final algumas = marcadas > 0 && !todas;
    return Container(
      decoration: _caixa(),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          InkWell(
            onTap: () => setState(() {
              if (todas) {
                _selecionadas.removeAll(ids);
              } else {
                _selecionadas.addAll(ids);
              }
            }),
            child: Container(
              color: _mutedFundo.withValues(alpha: .3),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Row(
                children: [
                  _caixaSelecao(todas ? true : (algumas ? null : false)),
                  const SizedBox(width: 12),
                  Text(
                    rotulo,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w400,
                      color: _texto,
                    ),
                  ),
                  const Spacer(),
                  Text(
                    '$marcadas/${ids.length}',
                    style: const TextStyle(fontSize: 12, color: _mutedTexto),
                  ),
                ],
              ),
            ),
          ),
          for (var i = 0; i < leis.length; i++) ...[
            if (i > 0) const Divider(height: 1, color: Color(0x80333333)),
            InkWell(
              onTap: () => setState(() {
                _selecionadas.contains(leis[i].id)
                    ? _selecionadas.remove(leis[i].id)
                    : _selecionadas.add(leis[i].id);
              }),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 10,
                ),
                child: Row(
                  children: [
                    _caixaSelecao(_selecionadas.contains(leis[i].id)),
                    const SizedBox(width: 12),
                    Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: leis[i].cor,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        leis[i].nome,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 14, color: _texto),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Text(
                      leis[i].sigla,
                      style: const TextStyle(
                        fontSize: 12,
                        fontFamily: 'monospace',
                        color: _mutedTexto,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _caixaSelecao(bool? valor) => SizedBox(
    width: 16,
    height: 16,
    child: Checkbox(
      value: valor,
      tristate: true,
      onChanged: null,
      activeColor: _principal,
      checkColor: Colors.white,
      side: const BorderSide(color: _principal),
      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
      visualDensity: VisualDensity.compact,
    ),
  );

  Widget _cartaoStat(IconData icone, Color cor, int valor, String rotulo) =>
      Expanded(
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: _caixa(),
          child: Column(
            children: [
              Icon(icone, size: 20, color: cor),
              const SizedBox(height: 4),
              Text(
                '$valor',
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  color: _texto,
                ),
              ),
              Text(
                rotulo,
                style: const TextStyle(fontSize: 12, color: _mutedTexto),
              ),
            ],
          ),
        ),
      );

  Widget _barraProgresso(String rotulo, String valor, double fracao) => Column(
    children: [
      Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            rotulo,
            style: const TextStyle(fontSize: 12, color: _mutedTexto),
          ),
          Text(valor, style: const TextStyle(fontSize: 12, color: _mutedTexto)),
        ],
      ),
      const SizedBox(height: 4),
      ClipRRect(
        borderRadius: BorderRadius.circular(999),
        child: LinearProgressIndicator(
          value: fracao.clamp(0, 1),
          minHeight: 8,
          backgroundColor: _mutedFundo,
          color: _principal,
        ),
      ),
    ],
  );
}
