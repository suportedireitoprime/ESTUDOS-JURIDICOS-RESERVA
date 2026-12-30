// Resumos Lei Seca por artigo em todos os formatos, regra 656,
// ordem de Wesley em 2026-12-26: leitura da tabela
// public.resumos_lei_seca_metodos (artigo_id, lei_slug,
// numero_canonico, metodo, titulo, frase_guardar, pegadinhas,
// aplicavel, motivo_nao_aplicavel, conteudo, versao_padrao),
// formatos conceituais, cornell, feynman, sq3r, comparativas,
// fluxograma, mapas e palacio. Piloto CP 1 a 5 aprovado vira
// padrao: as folhas do piloto sao reaproveitadas quando o
// conteudo publicado casa com o formato, e o que nao casa cai
// numa folha generica que mostra as secoes do conteudo sem
// inventar texto. Lei Seca nunca tem botao de gerar por IA: o
// conteudo nasce pronto da producao, aqui so se le. Sem linha
// publicada, estado vazio honesto. Nao aplicavel mostra o
// motivo publicado, sem fingir resumo.
import 'dart:async';
import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'artigo_folha_mapa_cp.dart';
import 'auth_config.dart';
import 'conteudo_remoto.dart' show buscarCatalogoLeisRemoto;
import 'modelos_lei.dart' show rotuloArtigoVacatio;
import 'registro_erros.dart';
import 'resumos_cornell_cp.dart';
import 'resumos_feynman_cp.dart';
import 'resumos_fluxograma_cp.dart';
import 'resumos_lei_seca_catalogo.dart';
import 'resumos_sq3r_comparativas_cp.dart';
import 'velocidade_percebida_estudos.dart' show EsqueletoListaEstudos;
import 'tema_estudos.dart'
    show
        corBordaLista,
        corFundo,
        corMutedTexto,
        corSuperficieLista,
        corTexto,
        leadingBotaoVoltarEstudos,
        larguraLeadingBotaoVoltarEstudos;

export 'resumos_lei_seca_catalogo.dart';

/// Os 8 formatos dos Resumos Lei Seca, nesta ordem na
/// alternancia: os 6 da vitrine, Mapas Mentais que era funcao
/// separada e Palacio da Memoria que estava fora do aplicativo
/// e volta so aqui, na Lei Seca, por ordem de Wesley.
const metodosResumosLeiSeca = <String>[
  'conceituais',
  'cornell',
  'feynman',
  'sq3r',
  'comparativas',
  'fluxograma',
  'mapas',
  'palacio',
];

/// Metodo canonico tolerante a apelido vindo da tabela ou da
/// tela: conceitual, conceitos, tabelas comparativas,
/// fluxogramas, mapas mentais e palacio da memoria caem no
/// nome unico. Desconhecido cai em conceituais, igual ao
/// metodoCanonicoResumo das materias.
String metodoCanonicoLeiSeca(String? metodo) {
  final limpo = (metodo ?? '')
      .trim()
      .toLowerCase()
      .replaceAll('á', 'a')
      .replaceAll(' ', '_')
      .replaceAll('-', '_');
  return switch (limpo) {
    'cornell' => 'cornell',
    'feynman' => 'feynman',
    'sq3r' => 'sq3r',
    'comparativas' || 'comparativa' || 'tabelas_comparativas' => 'comparativas',
    'fluxograma' || 'fluxogramas' => 'fluxograma',
    'mapas' || 'mapa' || 'mapas_mentais' || 'mapa_mental' => 'mapas',
    'palacio' || 'palacio_da_memoria' || 'palacio_memoria' => 'palacio',
    _ => 'conceituais',
  };
}

String rotuloMetodoLeiSeca(String? metodo) =>
    switch (metodoCanonicoLeiSeca(metodo)) {
      'cornell' => 'Cornell',
      'feynman' => 'Feynman',
      'sq3r' => 'SQ3R',
      'comparativas' => 'Tabelas Comparativas',
      'fluxograma' => 'Fluxograma',
      'mapas' => 'Mapas Mentais',
      'palacio' => 'Palácio da Memória',
      _ => 'Conceitual',
    };

/// Cor de cada formato, a mesma do painel do metodo nas
/// materias. Mapas usa o roxo do card do Inicio e Palacio
/// ganha roxo escuro proprio, sem capa nova na build.
Color corMetodoLeiSeca(String? metodo) =>
    switch (metodoCanonicoLeiSeca(metodo)) {
      'cornell' => const Color(0xFF2563EB),
      'feynman' => const Color(0xFFF59E0B),
      'sq3r' => const Color(0xFF0891B2),
      'comparativas' => const Color(0xFFDB2777),
      'fluxograma' => const Color(0xFF65A30D),
      'mapas' => const Color(0xFF8A2BE2),
      'palacio' => const Color(0xFF6D28D9),
      _ => const Color(0xFF10B981),
    };

IconData iconeMetodoLeiSeca(String? metodo) =>
    switch (metodoCanonicoLeiSeca(metodo)) {
      'cornell' => Icons.view_column_outlined,
      'feynman' => Icons.record_voice_over_outlined,
      'sq3r' => Icons.travel_explore_outlined,
      'comparativas' => Icons.table_chart_outlined,
      'fluxograma' => Icons.account_tree_outlined,
      'mapas' => Icons.hub_outlined,
      'palacio' => Icons.castle_outlined,
      _ => Icons.menu_book_outlined,
    };

String _txtLS(Object? v) => v?.toString().trim() ?? '';

Map<String, dynamic> _mapaLS(Object? v) {
  if (v is Map) return v.cast<String, dynamic>();
  if (v is String && v.trim().isNotEmpty) {
    try {
      final dec = jsonDecode(v);
      if (dec is Map) return dec.cast<String, dynamic>();
      if (dec is String && dec.trim().isNotEmpty) return {'texto': dec};
    } catch (_) {
      return {'texto': v.trim()};
    }
  }
  return const {};
}

List<dynamic> _listaBrutaLS(Object? v) {
  if (v is List) return v;
  if (v is String && v.trim().isNotEmpty) {
    try {
      final dec = jsonDecode(v);
      if (dec is List) return dec;
    } catch (_) {
      // Texto corrido vira lista por linha, sem perder nada.
      return v
          .split('\n')
          .map((e) => e.replaceFirst(RegExp(r'^[-•*]\s*'), '').trim())
          .where((e) => e.isNotEmpty)
          .toList();
    }
  }
  if (v == null) return const [];
  return [v];
}

/// Textos de uma chave do conteudo, tolerante ao schema do
/// piloto: lista de textos, lista de mapas com texto ou
/// conteudo, texto corrido ou texto unico.
List<String> _textosDe(Object? v) {
  final saida = <String>[];
  for (final item in _listaBrutaLS(v)) {
    if (item is Map) {
      final mapa = item.cast<String, dynamic>();
      final texto = _txtLS(mapa['texto'] ??
          mapa['conteudo'] ??
          mapa['resposta'] ??
          mapa['explicacao'] ??
          mapa['descricao']);
      final titulo = _txtLS(mapa['titulo'] ?? mapa['topico'] ?? mapa['nome']);
      if (titulo.isNotEmpty && texto.isNotEmpty) {
        saida.add('$titulo: $texto');
      } else if (texto.isNotEmpty) {
        saida.add(texto);
      } else if (titulo.isNotEmpty) {
        saida.add(titulo);
      }
    } else if (_txtLS(item).isNotEmpty) {
      saida.add(_txtLS(item));
    }
  }
  return saida;
}

List<Map<String, dynamic>> _mapasDe(Object? v) => [
      for (final item in _listaBrutaLS(v))
        if (item is Map) item.cast<String, dynamic>(),
    ];

/// Uma linha de resumos_lei_seca_metodos. O indice da lei vem
/// leve, sem conteudo, e a folha busca a linha completa do
/// artigo. temConteudo separa os dois estados.
class ResumoLeiSecaMetodo {
  const ResumoLeiSecaMetodo({
    required this.artigoId,
    required this.leiSlug,
    required this.numeroCanonico,
    required this.metodo,
    required this.titulo,
    this.fraseGuardar = '',
    this.pegadinhas = const [],
    this.aplicavel = true,
    this.motivoNaoAplicavel = '',
    this.conteudo = const {},
    this.versaoPadrao = '',
    this.temConteudo = false,
  });

  final String artigoId;
  final String leiSlug;
  final String numeroCanonico;
  final String metodo;
  final String titulo;
  final String fraseGuardar;
  final List<String> pegadinhas;
  final bool aplicavel;
  final String motivoNaoAplicavel;
  final Map<String, dynamic> conteudo;
  final String versaoPadrao;
  final bool temConteudo;

  String get rotulo => rotuloArtigoVacatio(numeroCanonico);

  int get numeroInteiro {
    final m = RegExp(r'\d+').firstMatch(numeroCanonico);
    final numero = m == null ? 0 : int.tryParse(m.group(0)!) ?? 0;
    // ADCT vem depois do corpo da lei, nao junto do artigo 1.
    if (numeroCanonico.toUpperCase().startsWith('ADCT')) {
      return 100000 + numero;
    }
    return numero;
  }

  String get sufixoNumero =>
      numeroCanonico.replaceFirst(RegExp(r'^\D*\d+'), '').trim();

  String get leiNome =>
      leiResumoLeiSecaPorSlug(leiSlug)?.nome ?? leiSlug.toUpperCase();

  factory ResumoLeiSecaMetodo.deLinha(Map<String, dynamic> r,
      {bool completo = true}) {
    final conteudo = _mapaLS(r['conteudo']);
    bool aplicavelDe(Object? v) {
      if (v is bool) return v;
      final t = _txtLS(v).toLowerCase();
      if (t == 'false' || t == 'f' || t == '0' || t == 'nao' || t == 'não') {
        return false;
      }
      return true;
    }

    return ResumoLeiSecaMetodo(
      artigoId: _txtLS(r['artigo_id'] ?? r['id']),
      leiSlug: _txtLS(r['lei_slug'] ?? r['slug']).toLowerCase(),
      numeroCanonico:
          _txtLS(r['numero_canonico'] ?? r['numero'] ?? r['artigo_numero']),
      metodo: metodoCanonicoLeiSeca(_txtLS(r['metodo'])),
      titulo: _txtLS(r['titulo']),
      fraseGuardar:
          _txtLS(r['frase_guardar'] ?? r['frase_para_guardar'] ?? r['frase']),
      pegadinhas: _textosDe(r['pegadinhas']),
      aplicavel: aplicavelDe(r['aplicavel']),
      motivoNaoAplicavel: _txtLS(
          r['motivo_nao_aplicavel'] ?? r['motivo'] ?? r['nao_aplicavel_motivo']),
      conteudo: conteudo,
      versaoPadrao: _txtLS(r['versao_padrao'] ?? r['versao']),
      temConteudo: completo && conteudo.isNotEmpty,
    );
  }

  Map<String, dynamic> paraJson() => {
        'artigo_id': artigoId,
        'lei_slug': leiSlug,
        'numero_canonico': numeroCanonico,
        'metodo': metodo,
        'titulo': titulo,
        'frase_guardar': fraseGuardar,
        'pegadinhas': pegadinhas,
        'aplicavel': aplicavel,
        'motivo_nao_aplicavel': motivoNaoAplicavel,
        'conteudo': conteudo,
        'versao_padrao': versaoPadrao,
      };

  /// Texto da lei dentro do conteudo, quando a producao grava.
  // Sem a chave lei: no lote Feynman ela guarda o nome da
  // lei, nao o texto do artigo.
  String get textoLei => _primeiroTexto(const [
        'texto_lei',
        'texto_artigo',
        'artigo_texto',
        'texto_integral',
      ]);

  String _primeiroTexto(List<String> chaves) {
    for (final chave in chaves) {
      final v = conteudo[chave];
      if (v is Map) {
        final mapa = v.cast<String, dynamic>();
        final texto = _txtLS(mapa['texto'] ?? mapa['conteudo']);
        if (texto.isNotEmpty) return texto;
      } else if (_txtLS(v).isNotEmpty) {
        return _txtLS(v);
      }
    }
    return '';
  }

  List<String> _primeirosTextos(List<String> chaves) {
    for (final chave in chaves) {
      if (!conteudo.containsKey(chave)) continue;
      final textos = _textosDe(conteudo[chave]);
      if (textos.isNotEmpty) return textos;
    }
    return const [];
  }

  List<Map<String, dynamic>> _primeirosMapas(List<String> chaves) {
    for (final chave in chaves) {
      if (!conteudo.containsKey(chave)) continue;
      final mapas = _mapasDe(conteudo[chave]);
      if (mapas.isNotEmpty) return mapas;
    }
    return const [];
  }

  String get _frase => fraseGuardar.isNotEmpty
      ? fraseGuardar
      : _primeiroTexto(const ['frase_guardar', 'frase_para_guardar', 'frase']);

  List<String> get _pegadinhas => pegadinhas.isNotEmpty
      ? pegadinhas
      : _primeirosTextos(const ['pegadinhas', 'armadilhas']);

  String get _tituloFolha =>
      titulo.isNotEmpty ? titulo : _primeiroTexto(const ['titulo', 'tema']);

  /// Cornell do piloto: perguntas, anotacoes, sintese e frase.
  /// Pergunta com resposta vira anotacao pareada quando a
  /// producao grava no schema de resumo_metodologias.
  ArtigoCornellCp? paraCornell() {
    final perguntasBrutas =
        _primeirosMapas(const ['perguntas', 'perguntas_revisao']);
    final perguntas = <String>[];
    final respostas = <String>[];
    for (final p in perguntasBrutas) {
      final pergunta = _txtLS(p['pergunta'] ?? p['titulo'] ?? p['texto']);
      if (pergunta.isEmpty) continue;
      perguntas.add(pergunta);
      final resposta = _txtLS(p['resposta'] ?? p['conteudo']);
      if (resposta.isNotEmpty) respostas.add(resposta);
    }
    if (perguntas.isEmpty) {
      perguntas.addAll(_primeirosTextos(const ['perguntas']));
    }
    var anotacoes = _primeirosTextos(
        const ['anotacoes', 'notas', 'conteudo_principal', 'explicacao']);
    if (anotacoes.isEmpty && respostas.isNotEmpty) anotacoes = respostas;
    final sintese = _primeiroTexto(
        const ['sintese', 'resumo_geral', 'resumo', 'ideia_central']);
    if (perguntas.isEmpty && anotacoes.isEmpty && sintese.isEmpty) return null;
    return ArtigoCornellCp(
      numero: numeroInteiro,
      rotuloArtigo: rotulo,
      titulo: _tituloFolha,
      textoLei: textoLei,
      perguntas: perguntas,
      anotacoes: anotacoes,
      pegadinhas: _pegadinhas,
      sintese: sintese,
      fraseGuardar: _frase,
    );
  }

  ArtigoFeynmanCp? paraFeynman() {
    final explique = _primeiroTexto(const [
      'explique_simples',
      'explicacao_simples',
      'explicacao',
      'ideia_central',
      'conceito',
    ]);
    final analogias = _primeirosTextos(const ['analogia', 'analogias']);
    final exemplo = _primeiroTexto(const ['exemplo', 'exemplo_texto', 'caso']);
    final lacunasBrutas = _primeirosMapas(const ['lacunas']);
    final lacunas = <String>[
      for (final l in lacunasBrutas)
        if (_txtLS(l['ponto'] ?? l['titulo']).isNotEmpty ||
            _txtLS(l['explicacao'] ?? l['texto']).isNotEmpty)
          [
            _txtLS(l['ponto'] ?? l['titulo']),
            _txtLS(l['explicacao'] ?? l['texto']),
          ].where((e) => e.isNotEmpty).join(': '),
    ];
    if (lacunas.isEmpty) {
      lacunas.addAll(_primeirosTextos(const ['lacunas', 'onde_trava']));
    }
    final ensine = _primeirosTextos(
        const ['ensine_de_volta', 'ensinar_de_volta', 'perguntas']);
    if (explique.isEmpty && analogias.isEmpty && exemplo.isEmpty) return null;
    return ArtigoFeynmanCp(
      numero: numeroInteiro,
      rotuloArtigo: rotulo,
      titulo: _tituloFolha,
      textoLei: textoLei,
      expliqueSimples: explique,
      analogia: analogias.join('\n\n'),
      exemplo: exemplo,
      lacunas: lacunas,
      ensineDeVolta: ensine,
      pegadinhas: _pegadinhas,
      fraseGuardar: _frase,
    );
  }

  ArtigoSq3rCp? paraSq3r() {
    final explorar =
        _primeiroTexto(const ['explorar', 'survey', 'visao_geral', 'exploracao']);
    final perguntas = _primeirosTextos(const ['perguntas', 'question', 'questoes']);
    final leitura =
        _primeirosTextos(const ['leitura', 'read', 'ler', 'anotacoes']);
    final recitar =
        _primeirosTextos(const ['recitar', 'recite', 'recitacao']);
    final revisar =
        _primeirosTextos(const ['revisar', 'review', 'revisao']);
    if (explorar.isEmpty && perguntas.isEmpty && leitura.isEmpty) return null;
    return ArtigoSq3rCp(
      numero: numeroInteiro,
      rotuloArtigo: rotulo,
      titulo: _tituloFolha,
      textoLei: textoLei,
      explorar: explorar,
      perguntas: perguntas,
      leitura: leitura,
      recitar: recitar,
      revisar: revisar,
      pegadinhas: _pegadinhas,
      fraseGuardar: _frase,
    );
  }

  ArtigoComparativasCp? paraComparativas() {
    final linhasBrutas = _primeirosMapas(const ['linhas', 'tabela', 'comparacao']);
    final linhas = <LinhaComparativaCp>[];
    for (final l in linhasBrutas) {
      final criterio = _txtLS(l['criterio'] ?? l['item'] ?? l['aspecto']);
      final primeira =
          _txtLS(l['primeira'] ?? l['a'] ?? l['coluna_a'] ?? l['primeiro']);
      final segunda =
          _txtLS(l['segunda'] ?? l['b'] ?? l['coluna_b'] ?? l['segundo']);
      if (criterio.isEmpty && primeira.isEmpty && segunda.isEmpty) continue;
      linhas.add(LinhaComparativaCp(criterio, primeira, segunda));
    }
    if (linhas.isEmpty) {
      for (final item in _listaBrutaLS(conteudo['linhas'])) {
        if (item is List && item.length >= 3) {
          linhas.add(LinhaComparativaCp(
              _txtLS(item[0]), _txtLS(item[1]), _txtLS(item[2])));
        }
      }
    }
    if (linhas.isEmpty) return null;
    return ArtigoComparativasCp(
      numero: numeroInteiro,
      rotuloArtigo: rotulo,
      titulo: _tituloFolha,
      textoLei: textoLei,
      primeiraColuna: _primeiroTexto(
          const ['primeira_coluna', 'coluna_a', 'primeiro_lado', 'lado_a']),
      segundaColuna: _primeiroTexto(
          const ['segunda_coluna', 'coluna_b', 'segundo_lado', 'lado_b']),
      linhas: linhas,
      conclusao: _primeiroTexto(const ['conclusao', 'sintese', 'resumo']),
      pegadinhas: _pegadinhas,
      fraseGuardar: _frase,
    );
  }

  ArtigoFluxogramaCp? paraFluxograma() {
    final passosBrutos =
        _primeirosMapas(const ['passos', 'decisoes', 'fluxo', 'etapas']);
    final passos = <PassoFluxoCp>[];
    for (final p in passosBrutos) {
      final pergunta = _txtLS(p['pergunta'] ?? p['decisao'] ?? p['titulo']);
      if (pergunta.isEmpty) continue;
      String? ouNulo(Object? v) => _txtLS(v).isEmpty ? null : _txtLS(v);
      passos.add(PassoFluxoCp(
        pergunta: pergunta,
        sim: _txtLS(p['sim'] ?? p['caminho_sim']).isEmpty
            ? 'Segue'
            : _txtLS(p['sim'] ?? p['caminho_sim']),
        nao: _txtLS(p['nao'] ?? p['não'] ?? p['caminho_nao']).isEmpty
            ? 'Para aqui'
            : _txtLS(p['nao'] ?? p['não'] ?? p['caminho_nao']),
        resultadoSim: ouNulo(p['resultado_sim'] ?? p['resultadoSim']),
        resultadoNao: ouNulo(p['resultado_nao'] ?? p['resultadoNao']),
      ));
    }
    if (passos.isEmpty) return null;
    final inicio = _primeiroTexto(const ['inicio', 'comeco', 'fato']);
    return ArtigoFluxogramaCp(
      numero: numeroInteiro,
      rotuloArtigo: rotulo,
      titulo: _tituloFolha,
      textoLei: textoLei,
      inicio: inicio.isEmpty ? 'INÍCIO: fato do $rotulo' : inicio,
      passos: passos,
      exemplo: _primeiroTexto(const ['exemplo', 'exemplo_texto', 'caso']),
      pegadinhas: _pegadinhas,
      fraseGuardar: _frase,
    );
  }

  /// Ramos do mapa no schema da folha aprovada do piloto.
  List<RamoFolhaMapaArtigoCp> ramosMapa() {
    final ramosBrutos =
        _primeirosMapas(const ['ramos', 'galhos', 'topicos', 'secoes']);
    final ramos = <RamoFolhaMapaArtigoCp>[];
    for (final r in ramosBrutos) {
      final tituloRamo = _txtLS(r['titulo'] ?? r['nome'] ?? r['topico']);
      final resumo = _txtLS(r['resumo'] ?? r['texto'] ?? r['conteudo']);
      if (tituloRamo.isEmpty && resumo.isEmpty) continue;
      TabelaFolhaMapaArtigoCp? tabela;
      final tabelaBruta = r['tabela'];
      if (tabelaBruta is Map) {
        final tm = tabelaBruta.cast<String, dynamic>();
        final colunas = _textosDe(tm['colunas']);
        final linhas = <List<String>>[
          for (final linha in _listaBrutaLS(tm['linhas']))
            if (linha is List) [for (final c in linha) _txtLS(c)],
        ];
        if (colunas.isNotEmpty && linhas.isNotEmpty) {
          tabela = TabelaFolhaMapaArtigoCp(
            titulo: _txtLS(tm['titulo']),
            colunas: colunas,
            linhas: linhas,
          );
        }
      }
      ramos.add(RamoFolhaMapaArtigoCp(
        titulo: tituloRamo,
        palavraChave:
            _txtLS(r['palavra_chave'] ?? r['palavraChave'] ?? r['chave']),
        resumo: resumo,
        itens: _textosDe(r['itens'] ?? r['pontos']),
        nota: _txtLS(r['nota'] ?? r['observacao']),
        destaques: _textosDe(r['destaques']),
        tabela: tabela,
        fluxo: _textosDe(r['fluxo']),
      ));
    }
    return ramos;
  }

  String get imagemMapa => _primeiroTexto(
      const ['imagem_url', 'imagem', 'cena_url', 'personagem_url']);

  /// Secoes da folha generica: conceituais, palacio e qualquer
  /// formato cujo conteudo nao casou com a folha do piloto.
  /// Le o conteudo como ele veio, sem inventar nem esconder.
  List<(String, List<String>)> secoesGenericas() {
    final secoes = <(String, List<String>)>[];
    void add(String tituloSecao, List<String> itens) {
      final limpos = itens.where((e) => e.trim().isNotEmpty).toList();
      if (limpos.isNotEmpty) secoes.add((tituloSecao, limpos));
    }

    if (metodo == 'conceituais') {
      add('Ideia central', [
        _primeiroTexto(const ['ideia_central', 'ideia', 'conceito']),
        _primeiroTexto(const ['complemento', 'explicacao']),
      ]);
      for (final bloco
          in _primeirosMapas(const ['blocos', 'secoes', 'topicos'])) {
        add(
          _txtLS(bloco['titulo'] ?? bloco['nome']).isEmpty
              ? 'Bloco'
              : _txtLS(bloco['titulo'] ?? bloco['nome']),
          [_txtLS(bloco['texto'] ?? bloco['conteudo'])],
        );
      }
      final exemplo = conteudo['exemplo'];
      if (exemplo is Map) {
        final em = exemplo.cast<String, dynamic>();
        add('Exemplo', [
          _txtLS(em['titulo']),
          _txtLS(em['texto'] ?? em['conteudo']),
        ]);
      } else {
        add('Exemplo', [_txtLS(exemplo)]);
      }
      add('Termos', [
        for (final termo in _primeirosMapas(const ['termos']))
          [
            _txtLS(termo['titulo'] ?? termo['termo']),
            _txtLS(termo['texto'] ?? termo['definicao']),
          ].where((e) => e.isNotEmpty).join(': '),
      ]);
    }
    if (metodo == 'palacio') {
      add('O palácio', [
        _primeiroTexto(const ['palacio', 'cenario', 'descricao', 'ideia_central']),
      ]);
      final comodos = _primeirosMapas(
          const ['comodos', 'lugares', 'estacoes', 'paradas', 'rota']);
      for (var i = 0; i < comodos.length; i++) {
        final c = comodos[i];
        final nome = _txtLS(c['nome'] ?? c['lugar'] ?? c['comodo'] ?? c['titulo']);
        add(nome.isEmpty ? 'Parada ${i + 1}' : '${i + 1}. $nome', [
          _txtLS(c['imagem'] ?? c['cena']),
          _txtLS(c['associacao'] ?? c['texto'] ?? c['conteudo']),
          _txtLS(c['item'] ?? c['regra']),
        ]);
      }
      add('Percurso de revisão', _primeirosTextos(const ['percurso', 'revisao']));
    }
    if (secoes.isEmpty) {
      // Reserva honesta: mostra cada chave do conteudo com
      // nome legivel, menos as que ja tem caixa propria.
      const fora = {
        'texto_lei',
        'lei',
        'texto_artigo',
        'pegadinhas',
        'frase_guardar',
        'frase_para_guardar',
        'titulo',
        'imagem_url',
        'imagem',
      };
      for (final entrada in conteudo.entries) {
        if (fora.contains(entrada.key)) continue;
        final nome = entrada.key
            .replaceAll('_', ' ')
            .replaceFirstMapped(
                RegExp(r'^\w'), (m) => m.group(0)!.toUpperCase());
        final valor = entrada.value;
        if (valor is Map) {
          final vm = valor.cast<String, dynamic>();
          add(nome, [
            _txtLS(vm['titulo']),
            _txtLS(vm['texto'] ?? vm['conteudo'] ?? vm['resumo']),
          ]);
        } else {
          add(nome, _textosDe(valor));
        }
      }
    }
    return secoes;
  }
}

/// Ordena por numero do artigo e depois sufixo, para o 10 nao
/// vir antes do 2 e o 121-A ficar depois do 121.
int compararResumosLeiSeca(ResumoLeiSecaMetodo a, ResumoLeiSecaMetodo b) {
  if (a.numeroInteiro != b.numeroInteiro) {
    return a.numeroInteiro.compareTo(b.numeroInteiro);
  }
  if (a.sufixoNumero.isEmpty && b.sufixoNumero.isNotEmpty) return -1;
  if (a.sufixoNumero.isNotEmpty && b.sufixoNumero.isEmpty) return 1;
  return a.numeroCanonico.compareTo(b.numeroCanonico);
}

class ErroResumosLeiSeca implements Exception {
  const ErroResumosLeiSeca(this.mensagem);
  final String mensagem;
  @override
  String toString() => mensagem;
}

/// Pagina da tabela, injetavel para teste sem banco.
typedef PaginaResumosLeiSeca = Future<List<Map<String, dynamic>>> Function(
  String leiSlug,
  String metodo,
  bool completo,
  int de,
  int ate,
);

/// Linha completa de um artigo, injetavel para teste.
typedef ArtigoResumoLeiSecaFonte = Future<Map<String, dynamic>?> Function(
  String leiSlug,
  String numeroCanonico,
  String metodo,
);

/// Linha completa pelo artigo_id, chave real da tabela.
typedef ArtigoResumoLeiSecaPorIdFonte = Future<Map<String, dynamic>?> Function(
  String artigoId,
  String metodo,
);

/// Leitura paginada com cache por lei_slug e metodo e por
/// artigo. Indice leve primeiro, conteudo so do artigo aberto,
/// para lei grande nao baixar tudo de uma vez. Cache de
/// memoria com validade e cache no aparelho como reserva sem
/// rede. So leitura, nunca grava na tabela.
class ServicoResumosLeiSeca {
  ServicoResumosLeiSeca(
      {this.buscarPagina, this.buscarArtigo, this.buscarArtigoPorId});

  final PaginaResumosLeiSeca? buscarPagina;
  final ArtigoResumoLeiSecaFonte? buscarArtigo;
  final ArtigoResumoLeiSecaPorIdFonte? buscarArtigoPorId;

  static const tabela = 'resumos_lei_seca_metodos';
  static const _passo = 500;
  static const _validade = Duration(minutes: 30);
  static final _cacheIndice = <String, (DateTime, List<ResumoLeiSecaMetodo>)>{};
  static final _cacheArtigo = <String, (DateTime, ResumoLeiSecaMetodo)>{};

  static void limparCacheMemoria() {
    _cacheIndice.clear();
    _cacheArtigo.clear();
  }

  String _chaveIndice(String leiSlug, String metodo) =>
      '${metodoCanonicoLeiSeca(metodo)}:${leiSlug.trim().toLowerCase()}';

  String _chaveArtigo(String leiSlug, String numero, String metodo) =>
      '${_chaveIndice(leiSlug, metodo)}:$numero';

  Future<List<ResumoLeiSecaMetodo>> listarArtigos(
    String leiSlug,
    String metodo, {
    bool forcar = false,
  }) async {
    final slug = leiSlug.trim().toLowerCase();
    final metodoCanonico = metodoCanonicoLeiSeca(metodo);
    final chave = _chaveIndice(slug, metodoCanonico);
    final emMemoria = _cacheIndice[chave];
    if (!forcar &&
        emMemoria != null &&
        DateTime.now().difference(emMemoria.$1) < _validade) {
      return emMemoria.$2;
    }
    try {
      final linhas = <Map<String, dynamic>>[];
      var de = 0;
      while (true) {
        final pagina = await _pagina(
            slug, metodoCanonico, false, de, de + _passo - 1);
        linhas.addAll(pagina);
        if (pagina.length < _passo) break;
        de += _passo;
        if (de > 60000) break;
      }
      final artigos = linhas
          .map((r) => ResumoLeiSecaMetodo.deLinha(r, completo: false))
          .where((a) => a.numeroCanonico.isNotEmpty)
          .toList()
        ..sort(compararResumosLeiSeca);
      _cacheIndice[chave] = (DateTime.now(), artigos);
      unawaited(_guardarIndiceAparelho(chave, artigos));
      return artigos;
    } catch (erro, stack) {
      registrarErroEstudos(erro, stack, 'resumos_lei_seca_indice');
      final reserva = await _lerIndiceAparelho(chave);
      if (reserva != null) return reserva;
      if (emMemoria != null) return emMemoria.$2;
      throw const ErroResumosLeiSeca(
          'Não foi possível consultar os resumos da Lei Seca agora. Confira a conexão e tente de novo.');
    }
  }

  /// Linha completa do artigo no formato, com cache. Nulo
  /// quando a producao ainda nao publicou esse artigo.
  Future<ResumoLeiSecaMetodo?> carregarArtigo(
    String leiSlug,
    String numeroCanonico,
    String metodo, {
    bool forcar = false,
    String artigoId = '',
  }) async {
    final slug = leiSlug.trim().toLowerCase();
    final metodoCanonico = metodoCanonicoLeiSeca(metodo);
    // artigo_id e a chave real: numero repetido na mesma lei,
    // como os artigos 1 a 3 da CADH, nao pode abrir a linha
    // do decreto no lugar da linha da Convencao.
    final chave = artigoId.trim().isNotEmpty
        ? '${metodoCanonico}:id:${artigoId.trim()}'
        : _chaveArtigo(slug, numeroCanonico, metodoCanonico);
    final emMemoria = _cacheArtigo[chave];
    if (!forcar &&
        emMemoria != null &&
        DateTime.now().difference(emMemoria.$1) < _validade) {
      return emMemoria.$2;
    }
    try {
      final linha = artigoId.trim().isNotEmpty
          ? await _artigoPorId(artigoId.trim(), metodoCanonico) ??
              await _artigo(slug, numeroCanonico, metodoCanonico)
          : await _artigo(slug, numeroCanonico, metodoCanonico);
      if (linha == null) return null;
      final artigo = ResumoLeiSecaMetodo.deLinha(linha);
      _cacheArtigo[chave] = (DateTime.now(), artigo);
      unawaited(_guardarArtigoAparelho(chave, artigo));
      return artigo;
    } catch (erro, stack) {
      registrarErroEstudos(erro, stack, 'resumos_lei_seca_artigo');
      final reserva = await _lerArtigoAparelho(chave);
      if (reserva != null) return reserva;
      if (emMemoria != null) return emMemoria.$2;
      throw const ErroResumosLeiSeca(
          'Não foi possível abrir este resumo agora. Confira a conexão e tente de novo.');
    }
  }

  /// Todos os formatos publicados de um artigo, para quem
  /// chama de fora da tela de Resumos, como o artigo aberto.
  Future<List<ResumoLeiSecaMetodo>> carregarFormatosDoArtigo(
    String leiSlug,
    String numeroCanonico,
  ) async {
    final saida = <ResumoLeiSecaMetodo>[];
    for (final metodo in metodosResumosLeiSeca) {
      try {
        final artigo = await carregarArtigo(leiSlug, numeroCanonico, metodo);
        if (artigo != null) saida.add(artigo);
      } catch (_) {
        // Um formato fora do ar nao esconde os outros.
      }
    }
    return saida;
  }

  Future<List<Map<String, dynamic>>> _pagina(
      String slug, String metodo, bool completo, int de, int ate) async {
    if (buscarPagina != null) return buscarPagina!(slug, metodo, completo, de, ate);
    _exigirChave();
    final colunas = completo
        ? 'artigo_id, lei_slug, numero_canonico, metodo, titulo, frase_guardar, pegadinhas, aplicavel, motivo_nao_aplicavel, conteudo, versao_padrao'
        : 'artigo_id, lei_slug, numero_canonico, metodo, titulo, aplicavel, motivo_nao_aplicavel, versao_padrao';
    final data = await Supabase.instance.client
        .from(tabela)
        .select(colunas)
        .eq('lei_slug', slug)
        .eq('metodo', metodo)
        .range(de, ate)
        .timeout(const Duration(seconds: 15));
    return (data as List).cast<Map<String, dynamic>>();
  }

  Future<Map<String, dynamic>?> _artigo(
      String slug, String numero, String metodo) async {
    if (buscarArtigo != null) return buscarArtigo!(slug, numero, metodo);
    if (buscarPagina != null) {
      // Fonte injetada sem busca por artigo: varre a lei
      // completa paginada e filtra, mesmo caminho do teste.
      var de = 0;
      while (true) {
        final pagina =
            await buscarPagina!(slug, metodo, true, de, de + _passo - 1);
        for (final linha in pagina) {
          if (_txtLS(linha['numero_canonico'] ?? linha['numero']) == numero) {
            return linha;
          }
        }
        if (pagina.length < _passo) return null;
        de += _passo;
        if (de > 60000) return null;
      }
    }
    _exigirChave();
    final linha = await Supabase.instance.client
        .from(tabela)
        .select(
            'artigo_id, lei_slug, numero_canonico, metodo, titulo, frase_guardar, pegadinhas, aplicavel, motivo_nao_aplicavel, conteudo, versao_padrao')
        .eq('lei_slug', slug)
        .eq('metodo', metodo)
        .eq('numero_canonico', numero)
        .limit(1)
        .maybeSingle()
        .timeout(const Duration(seconds: 15));
    if (linha == null) return null;
    return (linha as Map).cast<String, dynamic>();
  }

  Future<Map<String, dynamic>?> _artigoPorId(
      String artigoId, String metodo) async {
    if (buscarArtigoPorId != null) return buscarArtigoPorId!(artigoId, metodo);
    if (buscarPagina != null || buscarArtigo != null) return null;
    _exigirChave();
    final linha = await Supabase.instance.client
        .from(tabela)
        .select(
            'artigo_id, lei_slug, numero_canonico, metodo, titulo, frase_guardar, pegadinhas, aplicavel, motivo_nao_aplicavel, conteudo, versao_padrao')
        .eq('artigo_id', artigoId)
        .eq('metodo', metodo)
        .limit(1)
        .maybeSingle()
        .timeout(const Duration(seconds: 15));
    if (linha == null) return null;
    return (linha as Map).cast<String, dynamic>();
  }

  void _exigirChave() {
    if (supabaseAnonKeyVacatio.isEmpty) {
      throw const ErroResumosLeiSeca(
          'Chave publica nao configurada nesta build.');
    }
  }

  Future<void> _guardarIndiceAparelho(
      String chave, List<ResumoLeiSecaMetodo> artigos) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        'resumos_lei_seca_indice_v1:$chave',
        jsonEncode([for (final a in artigos) a.paraJson()]),
      );
    } catch (erro, stack) {
      registrarErroEstudos(erro, stack, 'resumos_lei_seca_cache');
    }
  }

  Future<List<ResumoLeiSecaMetodo>?> _lerIndiceAparelho(String chave) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final bruto = prefs.getString('resumos_lei_seca_indice_v1:$chave');
      if (bruto == null || bruto.isEmpty) return null;
      final lista = (jsonDecode(bruto) as List)
          .whereType<Map>()
          .map((e) =>
              ResumoLeiSecaMetodo.deLinha(e.cast<String, dynamic>(),
                  completo: false))
          .toList()
        ..sort(compararResumosLeiSeca);
      return lista.isEmpty ? null : lista;
    } catch (_) {
      return null;
    }
  }

  Future<void> _guardarArtigoAparelho(
      String chave, ResumoLeiSecaMetodo artigo) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
          'resumos_lei_seca_artigo_v1:$chave', jsonEncode(artigo.paraJson()));
    } catch (erro, stack) {
      registrarErroEstudos(erro, stack, 'resumos_lei_seca_cache');
    }
  }

  Future<ResumoLeiSecaMetodo?> _lerArtigoAparelho(String chave) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final bruto = prefs.getString('resumos_lei_seca_artigo_v1:$chave');
      if (bruto == null || bruto.isEmpty) return null;
      final mapa = (jsonDecode(bruto) as Map).cast<String, dynamic>();
      return ResumoLeiSecaMetodo.deLinha(mapa);
    } catch (_) {
      return null;
    }
  }
}

/// Secao Lei Seca dentro da tela de cada metodo: alternancia
/// dos 8 formatos, busca de lei e lista de leis do catalogo.
/// Tocar numa lei abre os artigos publicados naquele formato.
/// Palacio e Mapas entram por esta alternancia, sem card novo
/// no Inicio e sem tirar Mapas Mentais da funcao separada.
class SecaoResumosLeiSeca extends StatefulWidget {
  const SecaoResumosLeiSeca({super.key, this.metodoInicial, this.servico});
  final String? metodoInicial;
  final ServicoResumosLeiSeca? servico;

  @override
  State<SecaoResumosLeiSeca> createState() => _SecaoResumosLeiSecaState();
}

class _SecaoResumosLeiSecaState extends State<SecaoResumosLeiSeca> {
  // Campos preguicosos, regra do hot reload em tela aberta.
  String? _metodoCache;
  String get _metodo =>
      _metodoCache ??= metodoCanonicoLeiSeca(widget.metodoInicial);
  set _metodo(String valor) => _metodoCache = valor;
  bool? _verTodasCache;
  bool get _verTodas => _verTodasCache ??= false;
  set _verTodas(bool valor) => _verTodasCache = valor;
  TextEditingController? _buscaControllerCache;
  TextEditingController get _buscaController =>
      _buscaControllerCache ??= TextEditingController();
  String _busca = '';

  ServicoResumosLeiSeca get _servico =>
      widget.servico ?? ServicoResumosLeiSeca();

  // Leis do banco fora do catalogo embutido, como a CADH,
  // entram pela mescla com vade_mecum_leis. Sem rede, fica
  // so o catalogo embutido, sem fingir lei que nao existe.
  List<LeiResumoLeiSeca>? _leisExtrasCache;
  List<LeiResumoLeiSeca> get _leisExtras => _leisExtrasCache ??= const [];
  set _leisExtras(List<LeiResumoLeiSeca> valor) => _leisExtrasCache = valor;

  @override
  void initState() {
    super.initState();
    _carregarLeisExtras();
  }

  Future<void> _carregarLeisExtras() async {
    try {
      final linhas = await buscarCatalogoLeisRemoto();
      if (!mounted || linhas.isEmpty) return;
      final conhecidas = {
        for (final lei in catalogoLeisResumosLeiSeca) lei.slug,
      };
      final extras = <LeiResumoLeiSeca>[];
      for (final linha in linhas) {
        final slug = _txtLS(linha['slug']).toLowerCase();
        final nome = _txtLS(linha['nome']);
        if (slug.isEmpty || nome.isEmpty || conhecidas.contains(slug)) {
          continue;
        }
        // Constituicao antiga fora, mesma regra da Lei Seca.
        if (slug.startsWith('constituicao-')) continue;
        conhecidas.add(slug);
        final sigla = _txtLS(linha['sigla'] ?? linha['abreviacao']);
        extras.add(LeiResumoLeiSeca(
          slug: slug,
          nome: nome,
          sigla: sigla.isEmpty ? slug.toUpperCase() : sigla,
          tipo: _txtLS(linha['categoria'] ?? linha['tipo']),
        ));
      }
      if (extras.isNotEmpty && mounted) {
        setState(() => _leisExtras = extras);
      }
    } catch (erro, stack) {
      registrarErroEstudos(erro, stack, 'resumos_lei_seca_leis');
    }
  }

  @override
  void dispose() {
    _buscaControllerCache?.dispose();
    super.dispose();
  }

  String _normalizar(String s) {
    const de = 'àáâãäåèéêëìíîïòóôõöùúûüçñýÿ';
    const para = 'aaaaaaeeeeiiiiooooouuuucnyy';
    var r = s.toLowerCase();
    for (var i = 0; i < de.length; i++) {
      r = r.replaceAll(de[i], para[i]);
    }
    return r;
  }

  @override
  Widget build(BuildContext context) {
    final cor = corMetodoLeiSeca(_metodo);
    final termo = _normalizar(_busca.trim());
    final leis = [
      for (final lei in [...catalogoLeisResumosLeiSeca, ..._leisExtras])
        if (termo.isEmpty ||
            _normalizar('${lei.nome} ${lei.sigla} ${lei.slug}')
                .contains(termo))
          lei,
    ];
    final visiveis =
        (termo.isNotEmpty || _verTodas) ? leis : leis.take(10).toList();
    return Column(
      key: const Key('resumos-lei-seca-secao'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(children: [
          Container(
            width: 3,
            height: 18,
            decoration: BoxDecoration(
              color: cor,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(width: 8),
          const Expanded(
            child: Text('Lei Seca, artigo por artigo',
                style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: Colors.white)),
          ),
        ]),
        const SizedBox(height: 4),
        Text(
          'Resumos prontos de cada artigo em ${rotuloMetodoLeiSeca(_metodo)}. '
          'Escolha a lei e toque no artigo.',
          style: const TextStyle(fontSize: 12.5, color: corMutedTexto),
        ),
        const SizedBox(height: 12),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(children: [
            for (final metodo in metodosResumosLeiSeca) ...[
              Material(
                color: metodo == _metodo
                    ? corMetodoLeiSeca(metodo)
                    : corSuperficieLista,
                borderRadius: BorderRadius.circular(999),
                child: InkWell(
                  key: Key('resumos-lei-seca-formato-$metodo'),
                  borderRadius: BorderRadius.circular(999),
                  onTap: () => setState(() => _metodo = metodo),
                  child: Padding(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 13, vertical: 9),
                    child: Row(mainAxisSize: MainAxisSize.min, children: [
                      Icon(iconeMetodoLeiSeca(metodo),
                          size: 15,
                          color:
                              metodo == _metodo ? Colors.white : corMutedTexto),
                      const SizedBox(width: 6),
                      Text(rotuloMetodoLeiSeca(metodo),
                          style: TextStyle(
                              fontSize: 12.5,
                              color: metodo == _metodo
                                  ? Colors.white
                                  : corMutedTexto)),
                    ]),
                  ),
                ),
              ),
              const SizedBox(width: 8),
            ],
          ]),
        ),
        const SizedBox(height: 12),
        TextField(
          key: const Key('resumos-lei-seca-busca-lei'),
          controller: _buscaController,
          onChanged: (valor) => setState(() => _busca = valor),
          style: const TextStyle(color: corTexto, fontSize: 14),
          decoration: InputDecoration(
            hintText: 'Buscar lei, por exemplo Código Penal ou CDC',
            hintStyle: const TextStyle(color: corMutedTexto, fontSize: 13),
            prefixIcon: const Icon(Icons.search, color: corMutedTexto),
            filled: true,
            fillColor: corSuperficieLista,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: corBordaLista),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: corBordaLista),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide(color: cor),
            ),
          ),
        ),
        const SizedBox(height: 12),
        if (visiveis.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 20),
            child: Text('Nenhuma lei com esse nome no catálogo.',
                key: Key('resumos-lei-seca-lei-vazia'),
                style: TextStyle(color: corMutedTexto, fontSize: 13)),
          )
        else
          for (final lei in visiveis) ...[
            Material(
              color: corSuperficieLista,
              borderRadius: BorderRadius.circular(16),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                key: Key('resumos-lei-seca-lei-${lei.slug}'),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => TelaArtigosResumoLeiSeca(
                      lei: lei,
                      metodo: _metodo,
                      servico: _servico,
                    ),
                  ),
                ),
                child: Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: corBordaLista),
                  ),
                  child: Row(children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(
                        color: cor,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(lei.sigla,
                          style: const TextStyle(
                              fontSize: 12, color: Colors.white)),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(lei.nome,
                              style: const TextStyle(
                                  fontSize: 15, color: corTexto)),
                          const SizedBox(height: 2),
                          Text(
                              'Artigos em ${rotuloMetodoLeiSeca(_metodo)}',
                              style: const TextStyle(
                                  fontSize: 12, color: corMutedTexto)),
                        ],
                      ),
                    ),
                    const Icon(Icons.chevron_right,
                        size: 20, color: corMutedTexto),
                  ]),
                ),
              ),
            ),
            const SizedBox(height: 10),
          ],
        if (termo.isEmpty && !_verTodas && leis.length > visiveis.length)
          OutlinedButton(
            key: const Key('resumos-lei-seca-ver-todas'),
            onPressed: () => setState(() => _verTodas = true),
            style: OutlinedButton.styleFrom(
              foregroundColor: cor,
              side: BorderSide(color: cor.withValues(alpha: .6)),
              minimumSize: const Size(48, 44),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(999)),
            ),
            child: Text('Ver todas as ${leis.length} leis'),
          ),
      ],
    );
  }
}

/// Artigos publicados de uma lei num formato. Vazio honesto
/// quando a producao ainda nao publicou, sem botao de gerar.
class TelaArtigosResumoLeiSeca extends StatefulWidget {
  const TelaArtigosResumoLeiSeca({
    super.key,
    required this.lei,
    required this.metodo,
    this.servico,
  });
  final LeiResumoLeiSeca lei;
  final String metodo;
  final ServicoResumosLeiSeca? servico;

  @override
  State<TelaArtigosResumoLeiSeca> createState() =>
      _TelaArtigosResumoLeiSecaState();
}

class _TelaArtigosResumoLeiSecaState extends State<TelaArtigosResumoLeiSeca> {
  List<ResumoLeiSecaMetodo> _artigos = const [];
  bool _carregando = true;
  String? _erro;
  String _busca = '';
  int _limiteArtigos = 60;
  // Indice de busca e contagem memoizados por lista: a tecla
  // remontava o texto de cada artigo da lei inteira.
  List<ResumoLeiSecaMetodo>? _indiceFonte;
  List<String> _indiceBusca = const [];
  int _aplicaveisMemo = 0;

  void _garantirIndice() {
    if (identical(_indiceFonte, _artigos)) return;
    _indiceFonte = _artigos;
    _indiceBusca = [
      for (final artigo in _artigos)
        '${artigo.rotulo} ${artigo.numeroCanonico} ${artigo.titulo}'
            .toLowerCase(),
    ];
    _aplicaveisMemo = _artigos.where((a) => a.aplicavel).length;
  }
  TextEditingController? _buscaControllerCache;
  TextEditingController get _buscaController =>
      _buscaControllerCache ??= TextEditingController();

  ServicoResumosLeiSeca get _servico =>
      widget.servico ?? ServicoResumosLeiSeca();
  String get _metodo => metodoCanonicoLeiSeca(widget.metodo);
  Color get _cor => corMetodoLeiSeca(_metodo);

  @override
  void initState() {
    super.initState();
    _carregar();
  }

  @override
  void dispose() {
    _buscaControllerCache?.dispose();
    super.dispose();
  }

  Future<void> _carregar({bool forcar = false}) async {
    setState(() {
      _carregando = true;
      _erro = null;
    });
    try {
      final artigos =
          await _servico.listarArtigos(widget.lei.slug, _metodo, forcar: forcar);
      if (!mounted) return;
      setState(() {
        _artigos = artigos;
        _carregando = false;
      });
    } on ErroResumosLeiSeca catch (e) {
      if (!mounted) return;
      setState(() {
        _carregando = false;
        _erro = e.mensagem;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _carregando = false;
        _erro =
            'Não foi possível consultar os resumos da Lei Seca agora. Confira a conexão e tente de novo.';
      });
    }
  }

  Future<void> _abrirArtigo(ResumoLeiSecaMetodo artigo) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => TelaFolhaResumoLeiSeca(
          lei: widget.lei,
          metodo: _metodo,
          artigoIndice: artigo,
          servico: _servico,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    _garantirIndice();
    final termo = _busca.trim().toLowerCase();
    final visiveis = [
      for (var i = 0; i < _artigos.length; i++)
        if (termo.isEmpty || _indiceBusca[i].contains(termo)) _artigos[i],
    ];
    final aplicaveis = _aplicaveisMemo;
    return Scaffold(
      backgroundColor: corFundo,
      appBar: AppBar(
        leadingWidth:
            Navigator.canPop(context) ? larguraLeadingBotaoVoltarEstudos : null,
        leading: Navigator.canPop(context)
            ? leadingBotaoVoltarEstudos(
                onPressed: () => Navigator.maybePop(context))
            : null,
        backgroundColor: _cor,
        foregroundColor: Colors.white,
        title: Text('${rotuloMetodoLeiSeca(_metodo)}, ${widget.lei.nome}',
            style: const TextStyle(fontSize: 16)),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 48),
        children: [
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 860),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (!_carregando && _erro == null)
                    Text(
                      _artigos.isEmpty
                          ? 'Nenhum artigo publicado ainda'
                          : '$aplicaveis de ${_artigos.length} artigos com resumo em ${rotuloMetodoLeiSeca(_metodo)}',
                      key: const Key('resumos-lei-seca-contagem'),
                      style:
                          const TextStyle(fontSize: 12.5, color: corMutedTexto),
                    ),
                  const SizedBox(height: 12),
                  TextField(
                    key: const Key('resumos-lei-seca-busca-artigo'),
                    controller: _buscaController,
                    onChanged: (valor) => setState(() {
                      _busca = valor;
                      _limiteArtigos = 60;
                    }),
                    style: const TextStyle(color: corTexto, fontSize: 14),
                    decoration: InputDecoration(
                      hintText: 'Buscar artigo, por exemplo 121 ou furto',
                      hintStyle:
                          const TextStyle(color: corMutedTexto, fontSize: 13),
                      prefixIcon:
                          const Icon(Icons.search, color: corMutedTexto),
                      filled: true,
                      fillColor: corSuperficieLista,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: const BorderSide(color: corBordaLista),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: const BorderSide(color: corBordaLista),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide(color: _cor),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  if (_carregando)
                    const EsqueletoListaEstudos(linhas: 5)
                  else if (_erro != null)
                    _estadoLeiSeca(
                      _erro!,
                      chave: 'resumos-lei-seca-erro',
                      tentarDeNovo: () => _carregar(forcar: true),
                    )
                  else if (_artigos.isEmpty)
                    _estadoLeiSeca(
                      'Nenhum resumo de ${rotuloMetodoLeiSeca(_metodo)} publicado ainda para ${widget.lei.nome}. '
                      'Assim que a produção publicar, ele aparece aqui, artigo por artigo.',
                      chave: 'resumos-lei-seca-vazio',
                    )
                  else if (visiveis.isEmpty)
                    _estadoLeiSeca(
                      'Nenhum artigo com esse nome ou número aqui.',
                      chave: 'resumos-lei-seca-busca-vazia',
                    )
                  else ...[
                    // Aos poucos: lei grande nao monta mais de
                    // 2.000 cards de uma vez na abertura.
                    for (final artigo in visiveis.take(_limiteArtigos)) ...[
                      Material(
                        color: corSuperficieLista,
                        borderRadius: BorderRadius.circular(16),
                        clipBehavior: Clip.antiAlias,
                        child: InkWell(
                          key: Key(
                              'resumos-lei-seca-artigo-${widget.lei.slug}-${artigo.numeroCanonico}-${artigo.artigoId}'),
                          onTap: () => _abrirArtigo(artigo),
                          child: Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(color: corBordaLista),
                            ),
                            child: Row(children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 10, vertical: 6),
                                decoration: BoxDecoration(
                                  color: artigo.aplicavel
                                      ? _cor
                                      : corBordaLista,
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: Text(artigo.rotulo,
                                    style: const TextStyle(
                                        fontSize: 12, color: Colors.white)),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                        artigo.titulo.isEmpty
                                            ? artigo.rotulo
                                            : artigo.titulo,
                                        style: const TextStyle(
                                            fontSize: 15, color: corTexto)),
                                    const SizedBox(height: 2),
                                    Text(
                                      artigo.aplicavel
                                          ? '${widget.lei.nome} · ${rotuloMetodoLeiSeca(_metodo)}'
                                          : 'Não se aplica neste formato',
                                      style: const TextStyle(
                                          fontSize: 12, color: corMutedTexto),
                                    ),
                                  ],
                                ),
                              ),
                              const Icon(Icons.chevron_right,
                                  size: 20, color: corMutedTexto),
                            ]),
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                    ],
                    if (visiveis.length > _limiteArtigos)
                      OutlinedButton(
                        key: const Key('resumos-lei-seca-mostrar-mais'),
                        onPressed: () =>
                            setState(() => _limiteArtigos += 100),
                        child: Text(
                          'Mostrar mais artigos (${visiveis.length - _limiteArtigos} restantes)',
                        ),
                      ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _estadoLeiSeca(String texto,
          {required String chave, VoidCallback? tentarDeNovo}) =>
      Padding(
        padding: const EdgeInsets.symmetric(vertical: 48, horizontal: 16),
        child: Column(children: [
          Icon(iconeMetodoLeiSeca(_metodo),
              size: 40, color: corMutedTexto.withValues(alpha: .6)),
          const SizedBox(height: 12),
          Text(texto,
              key: Key(chave),
              textAlign: TextAlign.center,
              style: const TextStyle(
                  color: corMutedTexto, fontSize: 14, height: 1.45)),
          if (tentarDeNovo != null) ...[
            const SizedBox(height: 16),
            OutlinedButton(
              key: const Key('resumos-lei-seca-tentar-de-novo'),
              onPressed: tentarDeNovo,
              style: OutlinedButton.styleFrom(
                foregroundColor: _cor,
                side: BorderSide(color: _cor.withValues(alpha: .6)),
                minimumSize: const Size(48, 44),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(999)),
              ),
              child: const Text('Tentar de novo'),
            ),
          ],
        ]),
      );
}

/// Folha do artigo: busca a linha completa e abre o formato.
/// Nao aplicavel explica o motivo publicado, sem resumo falso.
class TelaFolhaResumoLeiSeca extends StatefulWidget {
  const TelaFolhaResumoLeiSeca({
    super.key,
    required this.lei,
    required this.metodo,
    required this.artigoIndice,
    this.servico,
  });
  final LeiResumoLeiSeca lei;
  final String metodo;
  final ResumoLeiSecaMetodo artigoIndice;
  final ServicoResumosLeiSeca? servico;

  @override
  State<TelaFolhaResumoLeiSeca> createState() => _TelaFolhaResumoLeiSecaState();
}

class _TelaFolhaResumoLeiSecaState extends State<TelaFolhaResumoLeiSeca> {
  ResumoLeiSecaMetodo? _artigo;
  bool _carregando = true;
  String? _erro;

  ServicoResumosLeiSeca get _servico =>
      widget.servico ?? ServicoResumosLeiSeca();
  String get _metodo => metodoCanonicoLeiSeca(widget.metodo);

  @override
  void initState() {
    super.initState();
    if (!widget.artigoIndice.aplicavel) {
      _artigo = widget.artigoIndice;
      _carregando = false;
    } else if (widget.artigoIndice.temConteudo) {
      _artigo = widget.artigoIndice;
      _carregando = false;
    } else {
      _carregar();
    }
  }

  Future<void> _carregar() async {
    setState(() {
      _carregando = true;
      _erro = null;
    });
    try {
      final artigo = await _servico.carregarArtigo(
        widget.lei.slug,
        widget.artigoIndice.numeroCanonico,
        _metodo,
        artigoId: widget.artigoIndice.artigoId,
      );
      if (!mounted) return;
      setState(() {
        _artigo = artigo;
        _carregando = false;
      });
    } on ErroResumosLeiSeca catch (e) {
      if (!mounted) return;
      setState(() {
        _carregando = false;
        _erro = e.mensagem;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _carregando = false;
        _erro =
            'Não foi possível abrir este resumo agora. Confira a conexão e tente de novo.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_carregando) {
      return Scaffold(
        backgroundColor: corFundo,
        appBar: AppBar(
          leadingWidth: Navigator.canPop(context)
              ? larguraLeadingBotaoVoltarEstudos
              : null,
          leading: Navigator.canPop(context)
              ? leadingBotaoVoltarEstudos(
                  onPressed: () => Navigator.maybePop(context))
              : null,
          backgroundColor: corMetodoLeiSeca(_metodo),
          foregroundColor: Colors.white,
          title: Text(
              '${rotuloMetodoLeiSeca(_metodo)}, ${widget.lei.nome} ${widget.artigoIndice.rotulo}',
              style: const TextStyle(fontSize: 16)),
        ),
        body: const Center(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            CircularProgressIndicator(),
            SizedBox(height: 14),
            Text('Carregando o resumo do artigo...',
                style: TextStyle(color: corMutedTexto, fontSize: 13)),
          ]),
        ),
      );
    }
    if (_erro != null || _artigo == null) {
      return FolhaGenericaResumoLeiSeca(
        leiNome: widget.lei.nome,
        metodo: _metodo,
        rotulo: widget.artigoIndice.rotulo,
        titulo: widget.artigoIndice.titulo.isEmpty
            ? widget.artigoIndice.rotulo
            : widget.artigoIndice.titulo,
        secoes: [
          (
            'Resumo ainda não publicado',
            [
              _erro ??
                  'Este artigo ainda não tem resumo de ${rotuloMetodoLeiSeca(_metodo)} publicado. Assim que a produção publicar, ele aparece aqui.'
            ],
          ),
        ],
        chaveEstado: 'resumos-lei-seca-folha-vazia',
        onTentarDeNovo: _erro == null ? null : _carregar,
      );
    }
    return FolhaResumoLeiSeca(resumo: _artigo!, leiNome: widget.lei.nome);
  }
}

/// Despacha para a folha do formato, reaproveitando as folhas
/// aprovadas do piloto CP 1 a 5 quando o conteudo casa.
class FolhaResumoLeiSeca extends StatelessWidget {
  const FolhaResumoLeiSeca(
      {super.key, required this.resumo, required this.leiNome});
  final ResumoLeiSecaMetodo resumo;
  final String leiNome;

  @override
  Widget build(BuildContext context) {
    if (!resumo.aplicavel) {
      return FolhaGenericaResumoLeiSeca(
        leiNome: leiNome,
        metodo: resumo.metodo,
        rotulo: resumo.rotulo,
        titulo: resumo.titulo.isEmpty ? resumo.rotulo : resumo.titulo,
        secoes: [
          (
            'Este formato não se aplica a este artigo',
            [
              resumo.motivoNaoAplicavel.isEmpty
                  ? 'A produção marcou este artigo como não aplicável em ${rotuloMetodoLeiSeca(resumo.metodo)}.'
                  : resumo.motivoNaoAplicavel,
            ],
          ),
        ],
        chaveEstado: 'resumos-lei-seca-nao-aplicavel',
      );
    }
    switch (resumo.metodo) {
      case 'cornell':
        final artigo = resumo.paraCornell();
        if (artigo != null) {
          return FolhaCornellArtigoCp(artigo: artigo, leiNome: leiNome);
        }
      case 'feynman':
        final artigo = resumo.paraFeynman();
        if (artigo != null) {
          return FolhaFeynmanArtigoCp(artigo: artigo, leiNome: leiNome);
        }
      case 'sq3r':
        final artigo = resumo.paraSq3r();
        if (artigo != null) {
          return FolhaSq3rArtigoCp(artigo: artigo, leiNome: leiNome);
        }
      case 'comparativas':
        final artigo = resumo.paraComparativas();
        if (artigo != null) {
          return FolhaComparativasArtigoCp(artigo: artigo, leiNome: leiNome);
        }
      case 'fluxograma':
        final artigo = resumo.paraFluxograma();
        if (artigo != null) {
          return FolhaFluxogramaArtigoCp(artigo: artigo, leiNome: leiNome);
        }
      case 'mapas':
        final ramos = resumo.ramosMapa();
        if (ramos.isNotEmpty) {
          return Scaffold(
            backgroundColor: corFundo,
            appBar: AppBar(
              leadingWidth: Navigator.canPop(context)
                  ? larguraLeadingBotaoVoltarEstudos
                  : null,
              leading: Navigator.canPop(context)
                  ? leadingBotaoVoltarEstudos(
                      onPressed: () => Navigator.maybePop(context))
                  : null,
              backgroundColor: corMetodoLeiSeca('mapas'),
              foregroundColor: Colors.white,
              title: Text('Mapas Mentais, $leiNome ${resumo.rotulo}',
                  style: const TextStyle(fontSize: 16)),
            ),
            body: SingleChildScrollView(
              child: FolhaMapaArtigoCp(
                numero: resumo.numeroInteiro,
                formato: 'Mapa Mental',
                tituloCentral:
                    resumo.titulo.isEmpty ? resumo.rotulo : resumo.titulo,
                resumoCentral: resumo.fraseGuardar,
                ramos: ramos,
                fonte: 15,
                leiNome: leiNome,
                rotuloArtigo: resumo.rotulo,
                seloTexto: resumo.numeroCanonico,
                assetPersonagem: resumo.imagemMapa,
                identificador:
                    '${resumo.leiSlug}-${resumo.numeroCanonico}-mapas',
              ),
            ),
          );
        }
    }
    return FolhaGenericaResumoLeiSeca(
      leiNome: leiNome,
      metodo: resumo.metodo,
      rotulo: resumo.rotulo,
      titulo: resumo.titulo.isEmpty ? resumo.rotulo : resumo.titulo,
      textoLei: resumo.textoLei,
      secoes: resumo.secoesGenericas(),
      pegadinhas: resumo.pegadinhas,
      fraseGuardar: resumo.fraseGuardar,
    );
  }
}

/// Folha generica no mesmo padrao escuro das folhas do piloto:
/// faixa da cor do formato, lei em caixa escura, secoes,
/// pegadinhas em caixa vermelha e frase para guardar. Serve
/// conceituais, palacio, nao aplicavel, vazio honesto e
/// conteudo que nao casou com a folha propria do formato.
class FolhaGenericaResumoLeiSeca extends StatelessWidget {
  const FolhaGenericaResumoLeiSeca({
    super.key,
    required this.leiNome,
    required this.metodo,
    required this.rotulo,
    required this.titulo,
    required this.secoes,
    this.textoLei = '',
    this.pegadinhas = const [],
    this.fraseGuardar = '',
    this.chaveEstado,
    this.onTentarDeNovo,
  });
  final String leiNome;
  final String metodo;
  final String rotulo;
  final String titulo;
  final List<(String, List<String>)> secoes;
  final String textoLei;
  final List<String> pegadinhas;
  final String fraseGuardar;
  final String? chaveEstado;
  final VoidCallback? onTentarDeNovo;

  @override
  Widget build(BuildContext context) {
    final cor = corMetodoLeiSeca(metodo);
    final textoFaixa = metodo == 'feynman' || metodo == 'fluxograma'
        ? const Color(0xFF181819)
        : Colors.white;
    return Scaffold(
      backgroundColor: corFundo,
      appBar: AppBar(
        leadingWidth:
            Navigator.canPop(context) ? larguraLeadingBotaoVoltarEstudos : null,
        leading: Navigator.canPop(context)
            ? leadingBotaoVoltarEstudos(
                onPressed: () => Navigator.maybePop(context))
            : null,
        backgroundColor: cor,
        foregroundColor: textoFaixa,
        title: Text('${rotuloMetodoLeiSeca(metodo)}, $leiNome $rotulo',
            style: const TextStyle(fontSize: 16)),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 860),
            child: Container(
              key: Key(
                  'resumos-lei-seca-folha-$metodo-${rotulo.replaceAll(' ', '-')}'),
              decoration: BoxDecoration(
                color: corSuperficieLista,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: corBordaLista),
              ),
              clipBehavior: Clip.antiAlias,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(20),
                    color: cor,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                            '${leiNome.toUpperCase()}, ${rotulo.toUpperCase()}',
                            style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                letterSpacing: 1.2,
                                color: textoFaixa.withValues(alpha: .85))),
                        const SizedBox(height: 6),
                        Text(titulo,
                            style: TextStyle(
                                fontSize: 26,
                                height: 1.15,
                                fontWeight: FontWeight.w900,
                                color: textoFaixa)),
                        const SizedBox(height: 4),
                        Text(rotuloMetodoLeiSeca(metodo),
                            style: TextStyle(
                                fontSize: 13,
                                color: textoFaixa.withValues(alpha: .9))),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (textoLei.isNotEmpty) ...[
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: const Color(0xFF22242A),
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(color: corBordaLista),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text('TEXTO DA LEI',
                                    style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w600,
                                        letterSpacing: 1.1,
                                        color: corMutedTexto)),
                                const SizedBox(height: 6),
                                Text(textoLei,
                                    style: const TextStyle(
                                        fontSize: 14,
                                        height: 1.5,
                                        color: corTexto)),
                              ],
                            ),
                          ),
                          const SizedBox(height: 16),
                        ],
                        if (secoes.isEmpty)
                          Text(
                            'Conteúdo ainda não publicado para este artigo neste formato.',
                            key: chaveEstado == null
                                ? null
                                : Key(chaveEstado!),
                            style: const TextStyle(
                                color: corMutedTexto,
                                fontSize: 14,
                                height: 1.45),
                          )
                        else
                          for (final (tituloSecao, itens) in secoes) ...[
                            Text(tituloSecao,
                                key: chaveEstado == null
                                    ? null
                                    : Key(chaveEstado!),
                                style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w700,
                                    color: cor)),
                            const SizedBox(height: 8),
                            for (final item in itens) ...[
                              Text(item,
                                  style: const TextStyle(
                                      fontSize: 14.5,
                                      height: 1.55,
                                      color: corTexto)),
                              const SizedBox(height: 8),
                            ],
                            const SizedBox(height: 8),
                          ],
                        if (pegadinhas.isNotEmpty) ...[
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: const Color(0xFF3A1420),
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                  color: const Color(0xFF7A1220)),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text('PEGADINHAS',
                                    style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w600,
                                        letterSpacing: 1.1,
                                        color: Color(0xFFFCA5A5))),
                                const SizedBox(height: 8),
                                for (final pegadinha in pegadinhas) ...[
                                  Text(pegadinha,
                                      style: const TextStyle(
                                          fontSize: 14,
                                          height: 1.5,
                                          color: corTexto)),
                                  const SizedBox(height: 6),
                                ],
                              ],
                            ),
                          ),
                          const SizedBox(height: 16),
                        ],
                        if (fraseGuardar.isNotEmpty)
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: cor.withValues(alpha: .14),
                              borderRadius: BorderRadius.circular(14),
                              border:
                                  Border.all(color: cor.withValues(alpha: .5)),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('FRASE PARA GUARDAR',
                                    style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w600,
                                        letterSpacing: 1.1,
                                        color: cor)),
                                const SizedBox(height: 6),
                                Text(fraseGuardar,
                                    style: const TextStyle(
                                        fontSize: 15,
                                        height: 1.45,
                                        color: corTexto)),
                              ],
                            ),
                          ),
                        if (onTentarDeNovo != null) ...[
                          const SizedBox(height: 16),
                          OutlinedButton(
                            key: const Key(
                                'resumos-lei-seca-folha-tentar-de-novo'),
                            onPressed: onTentarDeNovo,
                            style: OutlinedButton.styleFrom(
                              foregroundColor: cor,
                              side:
                                  BorderSide(color: cor.withValues(alpha: .6)),
                              minimumSize: const Size(48, 44),
                              shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(999)),
                            ),
                            child: const Text('Tentar de novo'),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
