import 'dart:convert';
import 'dart:typed_data';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'auth_config.dart';
import 'rotas_deferred.dart';
// Tipos leves do Professor usados na abertura, separados de
// professor.dart na leva deferred de 2026-12-23.

/// Teto do Professor ao vivo, regra 694: mora aqui, arquivo leve
/// da abertura, para professor_modelos nao arrastar
/// professor_live_economia inteiro para a abertura. A economia
/// reexporta os mesmos nomes, valor unico nos dois lugares.
const limiteSegundosProfessorLive = 300;
const alertaCustoProfessorLiveUsd = 0.10;
const tetoCustoProfessorLiveUsd = 0.15;

class FalaProfessor {
  const FalaProfessor({required this.quem, required this.texto, this.em = 0});
  final String quem; // professor ou aluno
  final String texto;
  final int em;
}

enum ModoProfessor { escolha, camera, livre, leis }

class LeiProfessor {
  const LeiProfessor(
      this.id, this.nome, this.sigla, this.descricao, this.tabela,
      [this.tags = const []]);
  final String id;
  final String nome;
  final String sigla;
  final String descricao;
  final String tabela;
  final List<String> tags;
}

const leisPrincipaisProfessor = <LeiProfessor>[
  LeiProfessor('cf88', 'Constituição Federal de 1988', 'CF/88',
      'Constituição Cidadã de 1988', 'cf'),
  LeiProfessor('cp', 'Código Penal', 'CP', 'Decreto-Lei nº 2.848/1940',
      'CP_CODIGO_PENAL'),
  LeiProfessor(
      'cc', 'Código Civil', 'CC', 'Lei nº 10.406/2002', 'CC_CODIGO_CIVIL'),
  LeiProfessor('clt', 'Consolidação das Leis do Trabalho', 'CLT',
      'Decreto-Lei nº 5.452/1943', 'CLT_CONSOLIDACAO_LEIS_TRABALHO'),
  LeiProfessor('cpc', 'Código de Processo Civil', 'CPC', 'Lei nº 13.105/2015',
      'CPC_CODIGO_PROCESSO_CIVIL'),
  LeiProfessor('cpp', 'Código de Processo Penal', 'CPP',
      'Decreto-Lei nº 3.689/1941', 'CPP_CODIGO_PROCESSO_PENAL'),
  LeiProfessor('cdc', 'Código de Defesa do Consumidor', 'CDC',
      'Lei nº 8.078/1990', 'CDC_CODIGO_DEFESA_CONSUMIDOR'),
  LeiProfessor('ctn', 'Código Tributário Nacional', 'CTN', 'Lei nº 5.172/1966',
      'CTN_CODIGO_TRIBUTARIO_NACIONAL'),
  LeiProfessor('eca', 'Estatuto da Criança e do Adolescente', 'ECA',
      'Lei nº 8.069/1990', 'ECA_ESTATUTO_CRIANCA_ADOLESCENTE'),
  LeiProfessor('eoab', 'Estatuto da OAB', 'EOAB',
      'Estatuto da Advocacia e da OAB · Lei 8.906/94', 'EOAB_ESTATUTO_OAB'),
];

const artigosNotaveisProfessor = <String, List<String>>{
  'cf88': ['1º', '5º', '6º', '37', '60', '133', '144'],
  'cp': ['1º', '14', '20', '23', '25', '121', '155', '157', '171'],
  'cc': ['1º', '186', '421', '927', '1228', '1511'],
  'clt': ['2º', '3º', '7º', '442', '468', '477', '482'],
  'cpc': ['1º', '485', '489', '994', '1015'],
  'cpp': ['5º', '158', '310', '312', '386'],
  'cdc': ['2º', '3º', '6º', '12', '14', '18', '26', '39'],
  'ctn': ['3º', '97', '106', '142', '150'],
  'eca': ['1º', '4º', '18', '103', '112'],
  'eoab': ['1º', '7º', '22', '34'],
};

class SelecaoLeiProfessor {
  const SelecaoLeiProfessor(
      {required this.lei, required this.artigoNumero, this.artigoTexto});
  final LeiProfessor lei;
  final String artigoNumero;
  final String? artigoTexto;
}

/// Texto do artigo na mesma tabela da lei aberta no Flutter. Falha vira
/// texto vazio e a sessao segue com o numero, igual ao real.
Future<String> buscarTextoArtigoProfessor(
    LeiProfessor lei, String artigoNumero) async {
  if (supabaseAnonKeyVacatio.isEmpty || lei.tabela.isEmpty) return '';
  try {
    final linhas = await Supabase.instance.client
        .from(lei.tabela)
        .select('*')
        .limit(400)
        .timeout(const Duration(seconds: 15));
    final limpo = artigoNumero.replaceAll(RegExp(r'[^0-9]'), '');
    for (final linha in linhas) {
      final numero =
          '${linha['numero'] ?? linha['artigo'] ?? linha['numero_artigo'] ?? ''}';
      if (numero.replaceAll(RegExp(r'[^0-9]'), '') != limpo) continue;
      final texto =
          '${linha['caput'] ?? linha['texto'] ?? linha['conteudo'] ?? ''}'
              .trim();
      if (texto.isNotEmpty && texto != 'null') return texto;
    }
  } catch (_) {
    return '';
  }
  return '';
}

String montarTranscricaoProfessor(List<FalaProfessor> falas) {
  String hora(int em) {
    final d = DateTime.fromMillisecondsSinceEpoch(em);
    return '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';
  }

  final corpo = falas
      .map((f) =>
          '[${hora(f.em)}] ${f.quem == 'professor' ? 'Professor' : 'Você'}: ${f.texto}')
      .join('\n\n');
  return 'ME EXPLIQUE · Direito Prime\nExplicação registrada em ${DateTime.now().toLocal()}\n\n$corpo\n';
}

/// PDF A4 da transcricao, mesmo desenho do TranscricaoSheet real:
/// titulo Me Explique, subtitulo cinza, rotulo da fala em negrito e
/// texto quebrado em linhas, paginando quando enche. Gerado a mao em
/// Helvetica WinAnsi, sem pacote novo e sem sair do aparelho.
Uint8List pdfTranscricaoProfessor(List<FalaProfessor> falas,
    {DateTime? agora}) {
  final momento = agora ?? DateTime.now();
  String dois(int n) => n.toString().padLeft(2, '0');
  String hora(int em) {
    final d = DateTime.fromMillisecondsSinceEpoch(em);
    return '${dois(d.hour)}:${dois(d.minute)}';
  }

  String escapar(String texto) => texto
      .replaceAll('\\', '\\\\')
      .replaceAll('(', '\\(')
      .replaceAll(')', '\\)')
      .replaceAll('·', '-')
      .replaceAll('—', '-')
      .replaceAll('–', '-')
      .replaceAll('…', '...')
      .replaceAll('“', '"')
      .replaceAll('”', '"')
      .replaceAll('‘', "'")
      .replaceAll('’', "'");

  List<String> quebrar(String texto, int largura) {
    final linhas = <String>[];
    for (final paragrafo in texto.split('\n')) {
      var atual = '';
      for (final palavra in paragrafo.split(RegExp(r'\s+'))) {
        if (palavra.isEmpty) continue;
        if (atual.isEmpty) {
          atual = palavra;
        } else if (atual.length + 1 + palavra.length <= largura) {
          atual = '$atual $palavra';
        } else {
          linhas.add(atual);
          atual = palavra;
        }
        while (atual.length > largura) {
          linhas.add(atual.substring(0, largura));
          atual = atual.substring(largura);
        }
      }
      linhas.add(atual);
    }
    return linhas;
  }

  // Pagina A4 em pt, margem 48, iguais aos do jsPDF do real.
  const margem = 48.0;
  const alturaPagina = 842.0;
  final paginas = <List<String>>[<String>[]];
  var y = margem;
  void novaPagina() {
    paginas.add(<String>[]);
    y = margem;
  }

  void linha(String texto,
      {bool negrito = false, double tamanho = 11.5, int cinza = 25}) {
    paginas.last
        .add('BT /${negrito ? 'F2' : 'F1'} $tamanho Tf ${cinza / 255} g '
            '$margem ${alturaPagina - y} Td (${escapar(texto)}) Tj ET');
  }

  linha('Me Explique', negrito: true, tamanho: 18, cinza: 0);
  y += 20;
  linha(
      'Direito Prime, registrado em ${dois(momento.day)}/${dois(momento.month)}/${momento.year}, ${dois(momento.hour)}:${dois(momento.minute)}',
      tamanho: 10,
      cinza: 120);
  y += 26;
  for (final fala in falas) {
    final professor = fala.quem == 'professor';
    if (y > alturaPagina - margem - 40) novaPagina();
    linha('${professor ? 'PROFESSOR' : 'VOCÊ'} - ${hora(fala.em)}',
        negrito: true, tamanho: 10, cinza: professor ? 130 : 40);
    y += 14;
    for (final pedaco in quebrar(fala.texto, 88)) {
      if (y > alturaPagina - margem) novaPagina();
      linha(pedaco);
      y += 16;
    }
    y += 12;
  }

  final objetos = <List<int>>[];
  void objeto(String conteudo) => objetos.add(latin1.encode(conteudo));
  final totalPaginas = paginas.length;
  // 1 catalogo, 2 paginas, 3 e 4 fontes, depois pagina e conteudo.
  final filhos =
      [for (var i = 0; i < totalPaginas; i++) '${5 + i * 2} 0 R'].join(' ');
  objeto('<< /Type /Catalog /Pages 2 0 R >>');
  objeto('<< /Type /Pages /Kids [$filhos] /Count $totalPaginas >>');
  objeto(
      '<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica /Encoding /WinAnsiEncoding >>');
  objeto(
      '<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica-Bold /Encoding /WinAnsiEncoding >>');
  for (var i = 0; i < totalPaginas; i++) {
    final conteudo = paginas[i].join('\n');
    objeto('<< /Type /Page /Parent 2 0 R /MediaBox [0 0 595 842] '
        '/Resources << /Font << /F1 3 0 R /F2 4 0 R >> >> '
        '/Contents ${6 + i * 2} 0 R >>');
    objeto('<< /Length ${latin1.encode(conteudo).length} >>\nstream\n'
        '$conteudo\nendstream');
  }

  final saida = BytesBuilder();
  void escrever(String texto) => saida.add(latin1.encode(texto));
  escrever('%PDF-1.4\n');
  final posicoes = <int>[];
  for (var i = 0; i < objetos.length; i++) {
    posicoes.add(saida.length);
    escrever('${i + 1} 0 obj\n');
    saida.add(objetos[i]);
    escrever('\nendobj\n');
  }
  final xref = saida.length;
  escrever('xref\n0 ${objetos.length + 1}\n');
  escrever('0000000000 65535 f \n');
  for (final posicao in posicoes) {
    escrever('${posicao.toString().padLeft(10, '0')} 00000 n \n');
  }
  escrever('trailer\n<< /Size ${objetos.length + 1} /Root 1 0 R >>\n'
      'startxref\n$xref\n%%EOF\n');
  return saida.takeBytes();
}

typedef ObterTokenProfessor = Future<TokenProfessor> Function();
typedef VerificarAcessoProfessor = Future<AcessoChatJuridicoDeferred>
    Function();
typedef BuscarTextoArtigoProfessor = Future<String> Function(
    LeiProfessor lei, String artigoNumero);

/// Tela do Professor: abre direto na conversa, sem tela de escolha entre
/// camera e livre. Camera, imagem ou PDF e leis sao funcoes laterais que
/// nao bloqueiam a abertura. O professor comeca falando e ouvindo.

class TokenProfessor {
  const TokenProfessor({
    required this.token,
    required this.modelo,
    this.setup,
    this.sessaoId = '',
    this.limiteSegundos = limiteSegundosProfessorLive,
    this.alertaCustoUsd = alertaCustoProfessorLiveUsd,
    this.tetoCustoUsd = tetoCustoProfessorLiveUsd,
  });
  final String token;
  final String modelo;
  final Map<String, dynamic>? setup;
  final String sessaoId;
  final int limiteSegundos;
  final double alertaCustoUsd;
  final double tetoCustoUsd;

  factory TokenProfessor.deJson(Object? dados) {
    var mapa = dados;
    if (mapa is String) {
      try {
        mapa = jsonDecode(mapa);
      } catch (_) {
        mapa = null;
      }
    }
    if (mapa is! Map) {
      throw const ProfessorException(
          'Não foi possível autorizar a sessão ao vivo.');
    }
    final token = '${mapa['token'] ?? ''}'.trim();
    final modelo = '${mapa['modelo'] ?? mapa['model'] ?? ''}'.trim();
    if (token.isEmpty || modelo.isEmpty) {
      throw const ProfessorException(
          'Não foi possível autorizar a sessão ao vivo.');
    }
    final setupBruto = mapa['setup'];
    double numero(Object? valor, double padrao) {
      final n = valor is num ? valor.toDouble() : double.tryParse('$valor');
      return n != null && n > 0 ? n : padrao;
    }

    final limite = (mapa['limiteSegundos'] as num?)?.toInt() ??
        limiteSegundosProfessorLive;
    // Trava local do teto: servidor nao levanta o teto de custo
    // acima da constante da regra, e alerta nunca passa do teto.
    final tetoServidor = numero(mapa['tetoCustoUsd'], tetoCustoProfessorLiveUsd);
    final teto = tetoServidor < tetoCustoProfessorLiveUsd
        ? tetoServidor
        : tetoCustoProfessorLiveUsd;
    final alertaServidor =
        numero(mapa['alertaCustoUsd'], alertaCustoProfessorLiveUsd);
    return TokenProfessor(
      token: token,
      modelo: modelo,
      setup: setupBruto is Map ? Map<String, dynamic>.from(setupBruto) : null,
      sessaoId: '${mapa['sessaoId'] ?? ''}'.trim(),
      limiteSegundos: limite.clamp(30, limiteSegundosProfessorLive),
      alertaCustoUsd: alertaServidor < teto ? alertaServidor : teto,
      tetoCustoUsd: teto,
    );
  }
}

class ProfessorException implements Exception {
  const ProfessorException(this.mensagem);
  final String mensagem;
  @override
  String toString() => mensagem;
}
