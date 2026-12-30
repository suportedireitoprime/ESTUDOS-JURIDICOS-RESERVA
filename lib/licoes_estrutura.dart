// Estrutura de Licoes, ordem de Wesley em 2026-12-23: montar
// primeiro a estrutura de todas as leis secas e sumulas para a
// pessoa fazer e acompanhar o progresso, depois disparar o
// conteudo em massa. Catalogo em licoes_catalogo, uma licao
// por artigo e por sumula, etapas texto, audio, questoes,
// flashcards, revisao e conclusao com status honesto do que
// ja existe. Progresso na conta em licoes_progresso_conta,
// sequencia de dias em licoes_atividade_diaria, Em Alta
// agregado de todos os usuarios. Piloto CP 1 a 5 publicado
// abre a trilha real do Praticar do artigo. Nada de conteudo
// inventado: etapa sem conteudo diz aguardando.
import 'dart:async';
import 'dart:convert';

import 'package:material_ui/material_ui.dart';


import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'artigo_praticar_cp.dart' show TelaLicaoCpPlayer, TelaLicoesCpTrilha;
import 'conteudo_remoto.dart' show buscarTextoArtigoLeiRemota;
import 'design_vacatio.dart'
    show
        ItemTituloAudioEstudos,
        PainelAprendaAudioEstudos,
        TituloSecaoAudioEstudos,
        TitulosCapitulosAudioEstudos;
import 'licoes_lei_seca_exercicios.dart' show licaoLeiSecaInterativa;
import 'folha_atalho_estudos.dart';
import 'transicoes_pagina.dart' show RotaPaginaEstudos;
import 'registro_erros.dart' show registrarErroEstudos;
import 'praticar_padrao_estudos.dart';
import 'tema_estudos.dart';
import 'velocidade_percebida_estudos.dart' show EsqueletoListaEstudos;

const etapasLicaoEstudos = <(String, String, IconData)>[
  ('texto', 'Texto', Icons.menu_book_outlined),
  ('audio', 'Áudio', Icons.headphones_outlined),
  ('questoes', 'Questões', Icons.help_outline),
  ('flashcards', 'Flashcards', Icons.layers_outlined),
  ('revisao', 'Revisão', Icons.replay_outlined),
  ('conclusao', 'Conclusão', Icons.emoji_events_outlined),
];

String _s(Object? v) => v?.toString().trim() ?? '';
int _i(Object? v) => v is num ? v.toInt() : int.tryParse(_s(v)) ?? 0;
List<Map<String, dynamic>> _linhas(Object? v) => v is List
    ? v.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList()
    : const [];

/// Tres estrelas da etapa ou do capitulo, regra 542: estrela
/// cheia conforme a fracao feita, nunca inventada.
int estrelasLicoes(double fracao) => fracao <= 0
    ? 0
    : fracao >= 1
    ? 3
    : fracao >= .66
    ? 2
    : 1;

/// Grupo da trilha, regra 568: capitulo real gravado no
/// catalogo a partir dos titulos da lei, nunca texto do artigo
/// fingindo capitulo. Sem capitulo no banco, bloco de 10 pelo
/// numero do artigo, nunca pela ordem interna da linha.
String grupoCapituloLicao(LicaoCatalogo licao) {
  final cap = (licao.capitulo ?? '').trim();
  if (cap.isNotEmpty) return cap;
  final sub = licao.subtitulo.trim();
  final capitulo = RegExp(
    r'^(cap[ií]tulo|t[ií]tulo|se[cç][aã]o)[^·,;]*',
    caseSensitive: false,
  ).firstMatch(sub);
  if (capitulo != null) return capitulo.group(0)!.trim();
  final numero =
      int.tryParse(
        RegExp(r'^\d+').firstMatch(licao.artigoNumero ?? '')?.group(0) ?? '',
      ) ??
      licao.ordem;
  final bloco = (numero - 1) ~/ 10;
  return 'Artigos ${bloco * 10 + 1} a ${bloco * 10 + 10}';
}

/// Ordem da trilha, regra 568: artigo crescente sempre, do
/// artigo 1 ao fim, ordenado no aparelho mesmo se o banco
/// devolver fora de ordem.
List<LicaoCatalogo> ordenarItensTrilhaLicoes(List<LicaoCatalogo> itens) {
  // Fluidez 2026-12-30: numero de cada artigo calculado uma
  // vez so. Antes o comparador criava a expressao e relia o
  // numero dos dois lados a cada comparacao da ordenacao,
  // milhares de vezes num titulo com centenas de artigos.
  final padrao = RegExp(r'^(\d+)\s*[-.]?\s*([A-Za-z]*)');
  final numeros = <LicaoCatalogo, (int, String)?>{
    for (final item in itens)
      item: (() {
        final m = padrao.firstMatch((item.artigoNumero ?? '').trim());
        if (m == null) return null;
        return (int.parse(m.group(1)!), m.group(2)!.toUpperCase());
      })(),
  };

  final ordenados = [...itens]
    ..sort((a, b) {
      // Artigo manda, nunca a ordem interna da linha: no CP o
      // artigo 361 tem ordem interna 517 e abria a trilha no
      // bloco Artigos 511 a 520 mesmo depois da regra 568.
      final na = numeros[a];
      final nb = numeros[b];
      if (na != null && nb != null) {
        final c = na.$1.compareTo(nb.$1);
        if (c != 0) return c;
        final s = na.$2.compareTo(nb.$2);
        if (s != 0) return s;
      } else if (na != null) {
        return -1;
      } else if (nb != null) {
        return 1;
      }
      final cap = (a.capituloOrdem ?? 1 << 30).compareTo(
        b.capituloOrdem ?? 1 << 30,
      );
      if (cap != 0) return cap;
      final c = a.ordem.compareTo(b.ordem);
      return c != 0 ? c : a.chave.compareTo(b.chave);
    });
  return ordenados;
}

class _EstrelasLicoes extends StatelessWidget {
  const _EstrelasLicoes(this.cheias);
  final int cheias;
  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      for (var i = 0; i < 3; i++)
        Icon(
          i < cheias ? Icons.star : Icons.star_border,
          size: 18,
          color: i < cheias ? const Color(0xFFFBBF24) : const Color(0xFF6B7280),
        ),
    ],
  );
}

class TrilhaLicoes {
  const TrilhaLicoes({
    required this.slug,
    required this.nome,
    required this.tipo,
    required this.total,
    this.publicadas = 0,
    this.etapasProntas = 0,
  });
  final String slug;
  final String nome;
  final String tipo;
  final int total;
  final int publicadas;
  final int etapasProntas;
  bool get ehSumula => tipo == 'sumula';
}

class LicaoCatalogo {
  const LicaoCatalogo({
    required this.chave,
    required this.tipo,
    required this.trilhaSlug,
    required this.trilhaNome,
    required this.titulo,
    required this.subtitulo,
    required this.ordem,
    required this.status,
    required this.etapasProntas,
    this.leiSlug,
    this.artigoNumero,
    this.capitulo,
    this.capituloOrdem,
  });
  final String chave;
  final String tipo;
  final String trilhaSlug;
  final String trilhaNome;
  final String titulo;
  final String subtitulo;
  final int ordem;
  final String status;
  final Set<String> etapasProntas;
  final String? leiSlug;
  final String? artigoNumero;
  final String? capitulo;
  final int? capituloOrdem;

  bool get publicada => status == 'publicada';
  int? get artigoCpPiloto {
    if (leiSlug != 'cp') return null;
    final n = int.tryParse(artigoNumero ?? '');
    return n != null && n >= 1 && n <= 5 ? n : null;
  }

  factory LicaoCatalogo.fromJson(Map<String, dynamic> r) {
    final prontas = <String>{};
    for (final e in _linhas(r['etapas'])) {
      if (e['pronta'] == true) prontas.add(_s(e['chave']));
    }
    return LicaoCatalogo(
      chave: _s(r['chave']),
      tipo: _s(r['tipo']),
      trilhaSlug: _s(r['trilha_slug']),
      trilhaNome: _s(r['trilha_nome']),
      titulo: _s(r['titulo']),
      subtitulo: _s(r['subtitulo']),
      ordem: _i(r['ordem']),
      status: _s(r['status']).isEmpty ? 'estrutura' : _s(r['status']),
      etapasProntas: prontas,
      leiSlug: _s(r['lei_slug']).isEmpty ? null : _s(r['lei_slug']),
      artigoNumero: _s(r['artigo_numero']).isEmpty
          ? null
          : _s(r['artigo_numero']),
      capitulo: _s(r['capitulo']).isEmpty ? null : _s(r['capitulo']),
      capituloOrdem: r['capitulo_ordem'] == null
          ? null
          : _i(r['capitulo_ordem']),
    );
  }
}

/// Capitulo da trilha, regra 576: a trilha grande mostra
/// primeiro os capitulos reais com faixa de artigos, contagem
/// e progresso vindos do resumo do servidor, sem baixar a lei
/// inteira. Tocar no capitulo busca so os artigos dele.
class CapituloTrilhaLicoes {
  const CapituloTrilhaLicoes({
    required this.chave,
    required this.nome,
    required this.total,
    this.ordem,
    this.artigoInicio = '',
    this.artigoFim = '',
    this.etapasFeitas = 0,
    this.concluidas = 0,
    this.favoritos = 0,
    this.continuarChave,
    this.continuarTitulo = '',
    this.ultimoAcesso,
  });
  final String chave;
  final String nome;
  final int? ordem;
  final int total;
  final String artigoInicio;
  final String artigoFim;
  final int etapasFeitas;
  final int concluidas;
  final int favoritos;
  final String? continuarChave;
  final String continuarTitulo;
  final DateTime? ultimoAcesso;

  double get fracao => total == 0 ? 0 : etapasFeitas / (total * 6);
  String get faixaArtigos => artigoInicio.isEmpty
      ? '$total lições'
      : artigoInicio == artigoFim
      ? 'Art. $artigoInicio · $total lições'
      : 'Arts. $artigoInicio a $artigoFim · $total lições';

  factory CapituloTrilhaLicoes.fromJson(Map<String, dynamic> r) =>
      CapituloTrilhaLicoes(
        chave: _s(r['capitulo_chave']),
        nome: _s(r['capitulo']),
        ordem: r['capitulo_ordem'] == null ? null : _i(r['capitulo_ordem']),
        total: _i(r['total']),
        artigoInicio: _s(r['artigo_inicio']),
        artigoFim: _s(r['artigo_fim']),
        etapasFeitas: _i(r['etapas_feitas']),
        concluidas: _i(r['concluidas']),
        favoritos: _i(r['favoritos']),
        continuarChave: _s(r['continuar_chave']).isEmpty
            ? null
            : _s(r['continuar_chave']),
        continuarTitulo: _s(r['continuar_titulo']),
        ultimoAcesso: DateTime.tryParse(_s(r['ultimo_acesso'])),
      );
}

class ProgressoLicao {
  const ProgressoLicao({
    required this.chave,
    this.etapasFeitas = const {},
    this.percentual = 0,
    this.concluida = false,
    this.favorito = false,
    this.aberturas = 0,
    this.ultimoAcesso,
  });
  final String chave;
  final Set<String> etapasFeitas;
  final int percentual;
  final bool concluida;
  final bool favorito;
  final int aberturas;
  final DateTime? ultimoAcesso;

  factory ProgressoLicao.fromJson(Map<String, dynamic> r) => ProgressoLicao(
    chave: _s(r['chave']),
    etapasFeitas: {
      for (final e in (r['etapas_concluidas'] as List? ?? const [])) _s(e),
    }..remove(''),
    percentual: _i(r['percentual']),
    concluida: r['concluida'] == true,
    favorito: r['favorito'] == true,
    aberturas: _i(r['aberturas']),
    ultimoAcesso: DateTime.tryParse(_s(r['ultimo_acesso_em'])),
  );

  Map<String, dynamic> toJson() => {
    'chave': chave,
    'etapas_concluidas': etapasFeitas.toList(),
    'percentual': percentual,
    'concluida': concluida,
    'favorito': favorito,
    'aberturas': aberturas,
    'ultimo_acesso_em': ultimoAcesso?.toIso8601String(),
  };

  ProgressoLicao copyWith({
    Set<String>? etapasFeitas,
    bool? favorito,
    int? aberturas,
    DateTime? ultimoAcesso,
  }) {
    final etapas = etapasFeitas ?? this.etapasFeitas;
    return ProgressoLicao(
      chave: chave,
      etapasFeitas: etapas,
      percentual: (etapas.length * 100 / 6).round(),
      concluida: etapas.length >= 6,
      favorito: favorito ?? this.favorito,
      aberturas: aberturas ?? this.aberturas,
      ultimoAcesso: ultimoAcesso ?? this.ultimoAcesso,
    );
  }
}

/// Sequencia de dias seguidos estudando, hoje ou ontem conta
/// como dia vivo para a sequencia nao zerar de manha.
int sequenciaDiasLicoes(Set<DateTime> dias, DateTime hoje) {
  DateTime soDia(DateTime d) => DateTime(d.year, d.month, d.day);
  final conjunto = dias.map(soDia).toSet();
  var cursor = soDia(hoje);
  if (!conjunto.contains(cursor)) {
    cursor = cursor.subtract(const Duration(days: 1));
    if (!conjunto.contains(cursor)) return 0;
  }
  var total = 0;
  while (conjunto.contains(cursor)) {
    total++;
    cursor = cursor.subtract(const Duration(days: 1));
  }
  return total;
}

/// Atividade real de um dia na conta, regra 554: etapas e
/// licoes concluidas gravadas em licoes_atividade_diaria.
class AtividadeDiaLicoes {
  const AtividadeDiaLicoes({
    required this.dia,
    this.etapas = 0,
    this.licoesConcluidas = 0,
  });
  final DateTime dia;
  final int etapas;
  final int licoesConcluidas;
  bool get desafioFeito => etapas >= 6;
  int get pontos => etapas * 10 + licoesConcluidas * 50;
}

const mesesLicoes = [
  'janeiro',
  'fevereiro',
  'março',
  'abril',
  'maio',
  'junho',
  'julho',
  'agosto',
  'setembro',
  'outubro',
  'novembro',
  'dezembro',
];
const semanasLicoes = [
  'segunda-feira',
  'terça-feira',
  'quarta-feira',
  'quinta-feira',
  'sexta-feira',
  'sábado',
  'domingo',
];

/// Categoria do carrossel de decks das Licoes, regras 554 e 566.
/// Sem deck Jurisprudencia: Sumulas ja sao a jurisprudencia.
/// Constituicao e so a de 1988, antigas ficam na lista abaixo.
/// Penais especiais saem de Leis e do Estatuto do Desarmamento
/// para nao contar duas vezes. Categorias reais do banco em
/// 2026-12-23: codigos, estatutos, leis, OAB e constituicao.
const slugsPenaisEspeciaisLicoes = <String>{
  'lei:lei-abuso-autoridade',
  'lei:lei-antiterrorismo',
  'lei:lei-contravencoes',
  'lei:lei-crimes-ambientais',
  'lei:lei-crimes-democraticos',
  'lei:lei-crimes-financeiro',
  'lei:lei-crimes-hediondos',
  'lei:lei-crimes-responsabilidade',
  'lei:lei-crimes-transnacionais',
  'lei:lei-crimes-tributario',
  'lei:lei-drogas',
  'lei:lei-feminicidio',
  'lei:lei-henry-borel',
  'lei:lei-identificacao-criminal',
  'lei:lei-interceptacao-telefonica',
  'lei:lei-lavagem-dinheiro',
  'lei:lei-lep',
  'lei:lei-maria-penha',
  'lei:lei-organizacoes-criminosas',
  'lei:lei-pacote-anticrime',
  'lei:lei-prisao-temporaria',
  'lei:lei-tortura',
  'lei:lrac',
  'lei:estatuto-desarmamento',
};

String categoriaTrilhaLicoes(TrilhaLicoes t) {
  if (t.ehSumula) return 'sumulas';
  if (t.slug == 'lei:cf') return 'constituicao';
  if (slugsPenaisEspeciaisLicoes.contains(t.slug)) {
    return 'penais-especiais';
  }
  final nome = t.nome.toLowerCase();
  if (t.slug.contains('oab') ||
      nome.contains('oab') ||
      t.slug.contains('codigo-etica') ||
      t.slug.contains('provimento-') ||
      t.slug.contains('resolucao-0')) {
    return 'oab';
  }
  if (nome.contains('estatuto') || t.slug.contains('estatuto')) {
    return 'estatutos';
  }
  const codigos = {
    'lei:cp',
    'lei:cpc',
    'lei:cc',
    'lei:clt',
    'lei:cpp',
    'lei:ctn',
    'lei:cdc',
    'lei:ctb',
    'lei:ce',
    'lei:cba',
    'lei:ccom',
    'lei:cpm',
    'lei:cppm',
    'lei:cpi',
    'lei:ca',
    'lei:cbt',
    'lei:cdm',
    'lei:cflorestal',
    'lei:ccaca',
    'lei:cpesca',
    'lei:cdus',
  };
  if (codigos.contains(t.slug) || nome.contains('código')) {
    return 'codigos';
  }
  if (t.slug.startsWith('lei:constituicao-')) return 'leis';
  return 'leis-especiais';
}

class _ServicoLicoes {
  // Cache com prazo e voo unico: reabrir a mesma lei ou o
  // mesmo titulo volta na hora, sem baixar de novo. Vencido
  // revalida na proxima abertura.
  static const _validadeCache = Duration(minutes: 10);
  static final _cacheCapitulos =
      <String, (DateTime, List<CapituloTrilhaLicoes>)>{};
  static final _cacheItens = <String, (DateTime, List<LicaoCatalogo>)>{};
  static final _emVooCapitulos =
      <String, Future<List<CapituloTrilhaLicoes>>>{};
  static final _emVooItens = <String, Future<List<LicaoCatalogo>>>{};

  SupabaseClient? get db {
    try {
      return Supabase.instance.client;
    } catch (_) {
      return null;
    }
  }

  String? get uid => db?.auth.currentUser?.id;

  static (DateTime, List<TrilhaLicoes>)? _cacheTrilhas;
  static Future<List<TrilhaLicoes>>? _emVooTrilhas;

  Future<List<TrilhaLicoes>> trilhas() async {
    final emCache = _cacheTrilhas;
    if (emCache != null &&
        DateTime.now().difference(emCache.$1) < _validadeCache) {
      return emCache.$2;
    }
    // Voo unico igual capitulos e itens: voltar da trilha e
    // recarregar ao mesmo tempo nao dispara a mesma consulta
    // duas vezes.
    return _emVooTrilhas ??= (() async {
      try {
        final banco = db;
        if (banco == null) return emCache?.$2 ?? const <TrilhaLicoes>[];
        final linhas = _linhas(
          await banco
              .rpc('licoes_trilhas_resumo')
              .timeout(const Duration(seconds: 15)),
        );
        final trilhas = [
          for (final r in linhas)
            TrilhaLicoes(
              slug: _s(r['trilha_slug']),
              nome: _s(r['trilha_nome']),
              tipo: _s(r['tipo']),
              total: _i(r['total']),
              publicadas: _i(r['publicadas']),
              etapasProntas: _i(r['etapas_prontas']),
            ),
        ];
        if (trilhas.isNotEmpty) _cacheTrilhas = (DateTime.now(), trilhas);
        return trilhas;
      } finally {
        _emVooTrilhas = null;
      }
    })();
  }

  Future<List<LicaoCatalogo>> itensTrilha(
    String trilhaSlug, {
    String busca = '',
  }) async {
    final banco = db;
    if (banco == null) return const [];
    // Trilha inteira, paginada de 1000 em 1000: o teto antigo
    // de 200 escondia o resto da trilha, a do Codigo Civil tem
    // 2.083 licoes e so as 200 primeiras apareciam. O servidor
    // tambem corta qualquer consulta em 1000 linhas.
    final itens = <LicaoCatalogo>[];
    // Fluidez 2026-12-30: busca usa no maximo 300 resultados,
    // entao a pagina dela pede 300, nao 1000 linhas para
    // descartar 700. Sem busca, pagina de 1000 como antes.
    final tamanhoPagina = busca.trim().isEmpty ? 1000 : 300;
    var inicio = 0;
    while (true) {
      var consulta = banco
          .from('licoes_catalogo')
          .select(
            'chave,tipo,trilha_slug,trilha_nome,lei_slug,artigo_numero,titulo,subtitulo,ordem,status,etapas,capitulo,capitulo_ordem',
          )
          .eq('trilha_slug', trilhaSlug);
      final termo = busca.trim();
      if (termo.isNotEmpty) {
        final seguro = termo.replaceAll(RegExp(r'[%(),*]'), ' ').trim();
        if (seguro.isNotEmpty) {
          consulta = consulta.or(
            'titulo.ilike.%$seguro%,subtitulo.ilike.%$seguro%,artigo_numero.ilike.%$seguro%,capitulo.ilike.%$seguro%',
          );
        }
      }
      final linhas = _linhas(
        await consulta
            .order('ordem')
            .order('chave')
            .range(inicio, inicio + tamanhoPagina - 1)
            .timeout(const Duration(seconds: 15)),
      );
      itens.addAll([for (final r in linhas) LicaoCatalogo.fromJson(r)]);
      if (linhas.length < tamanhoPagina) break;
      // Busca nao pagina a lei inteira atras de trecho comum:
      // 300 resultados ja enchem a lista, refinar o termo acha
      // o resto. Sem busca, a trilha inteira continua vindo.
      if (termo.isNotEmpty && itens.length >= 300) break;
      inicio += tamanhoPagina;
    }
    return itens;
  }

  /// Capitulos da trilha pelo resumo do servidor, regra 576:
  /// uma consulta leve com faixa, contagem e progresso por
  /// capitulo, sem baixar os 2.083 artigos do Codigo Civil.
  Future<List<CapituloTrilhaLicoes>> capitulosTrilha(
    String trilhaSlug,
  ) async {
    final emCache = _cacheCapitulos[trilhaSlug];
    if (emCache != null &&
        DateTime.now().difference(emCache.$1) < _validadeCache) {
      return emCache.$2;
    }
    return _emVooCapitulos.putIfAbsent(trilhaSlug, () async {
      try {
        final banco = db;
        if (banco == null) return const <CapituloTrilhaLicoes>[];
        final linhas = _linhas(
          await banco
              .rpc(
                'licoes_capitulos_resumo',
                params: {'p_trilha_slug': trilhaSlug},
              )
              .timeout(const Duration(seconds: 15)),
        );
        final capitulos = [
          for (final r in linhas) CapituloTrilhaLicoes.fromJson(r),
        ];
        if (capitulos.isNotEmpty) {
          _cacheCapitulos[trilhaSlug] = (DateTime.now(), capitulos);
        }
        return capitulos;
      } finally {
        _emVooCapitulos.remove(trilhaSlug);
      }
    });
  }

  /// Artigos de um capitulo so, paginado de 200 em 200 ate
  /// acabar o capitulo, nunca a lei inteira.
  Future<List<LicaoCatalogo>> itensCapitulo(
    String trilhaSlug,
    String capituloChave, {
    void Function(List<LicaoCatalogo> parcial)? aoChegarParcial,
  }) async {
    final chave = '$trilhaSlug|$capituloChave';
    final emCache = _cacheItens[chave];
    if (emCache != null &&
        DateTime.now().difference(emCache.$1) < _validadeCache) {
      return emCache.$2;
    }
    return _emVooItens.putIfAbsent(chave, () async {
      try {
        final banco = db;
        if (banco == null) return const <LicaoCatalogo>[];
        final itens = <LicaoCatalogo>[];
        var deslocamento = 0;
        while (true) {
          final linhas = _linhas(
            await banco
                .rpc(
                  'licoes_itens_capitulo',
                  params: {
                    'p_trilha_slug': trilhaSlug,
                    'p_capitulo_chave': capituloChave,
                    'p_limite': 200,
                    'p_deslocamento': deslocamento,
                  },
                )
                .timeout(const Duration(seconds: 15)),
          );
          itens.addAll([for (final r in linhas) LicaoCatalogo.fromJson(r)]);
          if (linhas.length < 200) break;
          deslocamento += 200;
          // Fluidez 2026-12-30: titulo gigante pagina de 200
          // em 200 em fila, a primeira pagina ja aparece e o
          // resto entra atras, sem esperar a ultima pagina
          // para mostrar o primeiro artigo.
          aoChegarParcial?.call(ordenarItensTrilhaLicoes([...itens]));
        }
        final prontos = ordenarItensTrilhaLicoes(itens);
        if (prontos.isNotEmpty) {
          _cacheItens[chave] = (DateTime.now(), prontos);
        }
        return prontos;
      } finally {
        _emVooItens.remove(chave);
      }
    });
  }

  /// Uma licao do catalogo pela chave, para o atalho tocavel
  /// de Favoritos, Recentes e Em Alta abrir a licao real.
  static final _cacheItemChave = <String, (DateTime, LicaoCatalogo)>{};
  static final _emVooItemChave = <String, Future<LicaoCatalogo?>>{};

  Future<LicaoCatalogo?> itemPorChave(String chave) async {
    // Fluidez 2026-12-30: Favoritos, Recentes e Em Alta so
    // guardam a chave, tocar de novo na mesma licao nao pode
    // pagar a consulta de novo. Cache de 10 minutos e voo
    // unico, igual trilhas, capitulos e itens.
    final emCache = _cacheItemChave[chave];
    if (emCache != null &&
        DateTime.now().difference(emCache.$1) < _validadeCache) {
      return emCache.$2;
    }
    return _emVooItemChave.putIfAbsent(chave, () async {
      try {
        final banco = db;
        if (banco == null) return null;
        final linhas = _linhas(
          await banco
              .from('licoes_catalogo')
              .select(
                'chave,tipo,trilha_slug,trilha_nome,lei_slug,artigo_numero,titulo,subtitulo,ordem,status,etapas,capitulo,capitulo_ordem',
              )
              .eq('chave', chave)
              .limit(1)
              .timeout(const Duration(seconds: 12)),
        );
        final item =
            linhas.isEmpty ? null : LicaoCatalogo.fromJson(linhas.first);
        if (item != null) _cacheItemChave[chave] = (DateTime.now(), item);
        return item;
      } finally {
        _emVooItemChave.remove(chave);
      }
    });
  }

  Future<List<LicaoCatalogo>> buscar(String termo) async {
    final banco = db;
    if (banco == null || termo.trim().isEmpty) return const [];
    // Regra 570: busca por licao, lei, artigo, capitulo e tema.
    // Virgula e parenteses quebram o or do PostgREST, saem fora.
    final t = termo.trim().replaceAll(RegExp(r'[,()%]'), ' ').trim();
    if (t.isEmpty) return const [];
    final numero = int.tryParse(
      t.toLowerCase().replaceAll('artigo', '').replaceAll('art.', '').trim(),
    );
    final linhas = _linhas(
      await banco
          .from('licoes_catalogo')
          .select(
            'chave,tipo,trilha_slug,trilha_nome,lei_slug,artigo_numero,titulo,subtitulo,ordem,status,etapas,capitulo,capitulo_ordem',
          )
          .or(
            'titulo.ilike.%$t%,subtitulo.ilike.%$t%,trilha_nome.ilike.%$t%,capitulo.ilike.%$t%,lei_slug.ilike.%$t%${numero == null ? '' : ',artigo_numero.eq.$numero'}',
          )
          .order('etapas_prontas', ascending: false)
          .limit(40)
          .timeout(const Duration(seconds: 15)),
    );
    return [for (final r in linhas) LicaoCatalogo.fromJson(r)];
  }

  Future<Map<String, ProgressoLicao>> progresso() async {
    final mapa = <String, ProgressoLicao>{};
    final prefs = await SharedPreferences.getInstance();
    try {
      for (final r in _linhas(
        jsonDecode(prefs.getString('licoes_progresso_v1') ?? '[]'),
      )) {
        final p = ProgressoLicao.fromJson(r);
        if (p.chave.isNotEmpty) mapa[p.chave] = p;
      }
    } catch (_) {}
    final banco = db;
    final usuario = uid;
    if (banco != null && usuario != null) {
      try {
        // Colunas nomeadas e paginado: select sem colunas
        // baixava a linha inteira e o teto de 500 apagava
        // progresso antigo da tela.
        final linhas = <Map<String, dynamic>>[];
        var inicio = 0;
        while (true) {
          final lote = _linhas(
            await banco
                .from('licoes_progresso_conta')
                .select(
                  'chave,etapas_concluidas,percentual,concluida,favorito,aberturas,ultimo_acesso_em',
                )
                .eq('user_id', usuario)
                .order('ultimo_acesso_em', ascending: false)
                .order('chave')
                .range(inicio, inicio + 999)
                .timeout(const Duration(seconds: 12)),
          );
          linhas.addAll(lote);
          if (lote.length < 1000) break;
          inicio += 1000;
        }
        for (final r in linhas) {
          final p = ProgressoLicao.fromJson(r);
          if (p.chave.isEmpty) continue;
          final local = mapa[p.chave];
          mapa[p.chave] = local == null
              ? p
              : p.copyWith(
                  etapasFeitas: {...p.etapasFeitas, ...local.etapasFeitas},
                  favorito: p.favorito || local.favorito,
                );
        }
      } catch (erro, stack) {
        registrarErroEstudos(erro, stack, 'licoes_progresso_conta');
      }
    }
    return mapa;
  }

  Future<void> salvarLocal(Map<String, ProgressoLicao> mapa) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      'licoes_progresso_v1',
      jsonEncode([for (final p in mapa.values) p.toJson()]),
    );
  }

  Future<void> registrarAbertura(String chave) async {
    final banco = db;
    if (banco == null || uid == null) return;
    try {
      await banco
          .rpc('licoes_registrar_abertura', params: {'p_chave': chave})
          .timeout(const Duration(seconds: 10));
    } catch (erro, stack) {
      registrarErroEstudos(erro, stack, 'licoes_registrar_abertura');
    }
  }

  Future<void> registrarEtapa(String chave, String etapa) async {
    final banco = db;
    if (banco == null || uid == null) return;
    try {
      await banco
          .rpc(
            'licoes_registrar_etapa',
            params: {'p_chave': chave, 'p_etapa': etapa},
          )
          .timeout(const Duration(seconds: 10));
    } catch (erro, stack) {
      registrarErroEstudos(erro, stack, 'licoes_registrar_etapa');
    }
  }

  Future<void> salvarFavorito(ProgressoLicao p) async {
    final banco = db;
    final usuario = uid;
    if (banco == null || usuario == null) return;
    try {
      await banco.from('licoes_progresso_conta').upsert({
        'user_id': usuario,
        'chave': p.chave,
        'favorito': p.favorito,
        'etapas_concluidas': p.etapasFeitas.toList(),
        'percentual': p.percentual,
        'concluida': p.concluida,
        'ultimo_acesso_em': DateTime.now().toUtc().toIso8601String(),
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      }, onConflict: 'user_id,chave');
    } catch (erro, stack) {
      registrarErroEstudos(erro, stack, 'licoes_favorito');
    }
  }

  Future<List<AtividadeDiaLicoes>> atividadeDiaria() async {
    final banco = db;
    final usuario = uid;
    if (banco == null || usuario == null) return const [];
    try {
      final linhas = _linhas(
        await banco
            .from('licoes_atividade_diaria')
            .select('dia,etapas,licoes_concluidas')
            .eq('user_id', usuario)
            .order('dia', ascending: false)
            .limit(365)
            .timeout(const Duration(seconds: 10)),
      );
      return [
        for (final r in linhas)
          if (DateTime.tryParse(_s(r['dia'])) != null)
            AtividadeDiaLicoes(
              dia: DateTime.parse(_s(r['dia'])),
              etapas: _i(r['etapas']),
              licoesConcluidas: _i(r['licoes_concluidas']),
            ),
      ];
    } catch (erro, stack) {
      registrarErroEstudos(erro, stack, 'licoes_atividade');
      return const [];
    }
  }

  Future<List<({String chave, String titulo, int alunos, int aberturas})>>
  emAlta() async {
    final banco = db;
    if (banco == null || uid == null) return const [];
    try {
      final linhas = _linhas(
        await banco
            .rpc('licoes_em_alta', params: {'p_limite': 25})
            .timeout(const Duration(seconds: 10)),
      );
      return [
        for (final r in linhas)
          (
            chave: _s(r['chave']),
            titulo: _s(r['titulo']),
            alunos: _i(r['alunos']),
            aberturas: _i(r['aberturas']),
          ),
      ];
    } catch (erro, stack) {
      registrarErroEstudos(erro, stack, 'licoes_em_alta');
      return const [];
    }
  }
}

final _servico = _ServicoLicoes();

final _corteTituloLicoes = RegExp(r'\s[-\u2013\u2014]\s');

const _principais = <String>[
  'lei:cf',
  'lei:cp',
  'lei:cpc',
  'lei:cc',
  'lei:clt',
  'lei:cpp',
  'lei:ctn',
  'lei:cdc',
];

/// Abertura da licao interativa, regra 679: esqueleto
/// imediato com o titulo da licao enquanto o texto leve do
/// artigo chega, player direto quando monta, aviso honesto
/// com tentar de novo sem texto. Pontuacao do player volta
/// para quem chamou pelo pop desta tela.
class _AberturaLicaoInterativa extends StatefulWidget {
  const _AberturaLicaoInterativa({
    required this.licao,
    required this.buscarTexto,
  });
  final LicaoCatalogo licao;
  final Future<(String, String, String)> Function() buscarTexto;
  @override
  State<_AberturaLicaoInterativa> createState() =>
      _AberturaLicaoInterativaState();
}

class _AberturaLicaoInterativaState extends State<_AberturaLicaoInterativa> {
  late Future<(String, String, String)> _futuro;

  @override
  void initState() {
    super.initState();
    _futuro = widget.buscarTexto();
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<(String, String, String)>(
      future: _futuro,
      builder: (context, snap) {
        if (snap.connectionState != ConnectionState.done) {
          return Scaffold(
            key: const Key('licoes-abertura-esqueleto'),
            backgroundColor: const Color(0xFF181819),
            body: SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.licao.titulo,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                    const SizedBox(height: 20),
                    const EsqueletoListaEstudos(linhas: 6),
                  ],
                ),
              ),
            ),
          );
        }
        final (texto, numero, rotulo) = snap.data ?? ('', '', '');
        final montada = licaoLeiSecaInterativa(
          chave: widget.licao.chave,
          leiNome: nomeCompletoLeiEstudos(
            widget.licao.trilhaSlug,
            widget.licao.trilhaNome,
          ),
          numero: numero,
          titulo: widget.licao.titulo,
          texto: texto,
          rotuloBase: rotulo,
        );
        if (montada == null) {
          return Scaffold(
            key: const Key('licoes-sem-texto'),
            backgroundColor: const Color(0xFF181819),
            body: SafeArea(
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text(
                        'Lição ainda sem texto aqui',
                        style: TextStyle(color: Colors.white, fontSize: 18),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'Não consegui carregar o texto de ${widget.licao.titulo} agora para montar os exercícios da Lei Seca. Confira a conexão e tente de novo.',
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: Color(0xFFB8BCC6)),
                      ),
                      const SizedBox(height: 20),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          TextButton(
                            onPressed: () => Navigator.pop(context),
                            child: const Text('Voltar'),
                          ),
                          const SizedBox(width: 12),
                          FilledButton(
                            onPressed: () =>
                                setState(() => _futuro = widget.buscarTexto()),
                            child: const Text('Tentar de novo'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        }
        return TelaLicaoCpPlayer(
          artigo: montada,
          rotuloVoltar: 'Voltar à lista',
        );
      },
    );
  }
}

/// Abertura por chave com esqueleto imediato, fluidez
/// 2026-12-30: Favoritos, Recentes e Em Alta so guardam a
/// chave, tocar esperava a consulta do catalogo sem nada na
/// tela, ate 12 segundos de toque morto. Agora a rota abre
/// no toque com o nome da licao e esqueleto, a consulta roda
/// atras e a licao entra na mesma rota, sem pop e push.
/// Sem licao achada, aviso honesto com tentar de novo na
/// propria tela. Pontuacao do player volta pelo pop da rota.
class _AberturaLicaoPorChave extends StatefulWidget {
  const _AberturaLicaoPorChave({
    required this.chave,
    required this.nome,
    required this.buscarItem,
    required this.buscarTexto,
    required this.aoAchar,
  });
  final String chave;
  final String nome;
  final Future<LicaoCatalogo?> Function() buscarItem;
  final Future<(String, String, String)> Function(LicaoCatalogo) buscarTexto;
  final void Function(LicaoCatalogo) aoAchar;
  @override
  State<_AberturaLicaoPorChave> createState() =>
      _AberturaLicaoPorChaveState();
}

class _AberturaLicaoPorChaveState extends State<_AberturaLicaoPorChave> {
  LicaoCatalogo? _licao;
  bool _falhou = false;
  bool _avisou = false;

  @override
  void initState() {
    super.initState();
    unawaited(_buscar());
  }

  Future<void> _buscar() async {
    if (_falhou && mounted) setState(() => _falhou = false);
    LicaoCatalogo? item;
    try {
      item = await widget.buscarItem();
    } catch (erro, stack) {
      registrarErroEstudos(erro, stack, 'licoes_abrir_por_chave');
    }
    if (!mounted) return;
    if (item == null) {
      setState(() => _falhou = true);
      return;
    }
    if (!_avisou) {
      _avisou = true;
      widget.aoAchar(item);
    }
    setState(() => _licao = item);
  }

  @override
  Widget build(BuildContext context) {
    final licao = _licao;
    if (licao != null) {
      final piloto = licao.artigoCpPiloto;
      if (piloto != null) {
        return TelaLicoesCpTrilha(artigoInicial: piloto);
      }
      return _AberturaLicaoInterativa(
        licao: licao,
        buscarTexto: () => widget.buscarTexto(licao),
      );
    }
    return Scaffold(
      key: _falhou
          ? const Key('licoes-chave-sem-licao')
          : const Key('licoes-abertura-chave-esqueleto'),
      backgroundColor: const Color(0xFF181819),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                widget.nome,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.w400,
                ),
              ),
              const SizedBox(height: 20),
              if (_falhou) ...[
                Text(
                  'Não consegui abrir ${widget.nome} agora. Confira a conexão e tente de novo.',
                  style: const TextStyle(color: Color(0xFFB8BCC6)),
                ),
                const SizedBox(height: 20),
                Row(
                  children: [
                    TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text('Voltar'),
                    ),
                    const SizedBox(width: 12),
                    FilledButton(
                      onPressed: () => unawaited(_buscar()),
                      child: const Text('Tentar de novo'),
                    ),
                  ],
                ),
              ] else
                const EsqueletoListaEstudos(linhas: 6),
            ],
          ),
        ),
      ),
    );
  }
}

class TelaLicoesEstrutura extends StatefulWidget {
  const TelaLicoesEstrutura({
    super.key,
    this.trilhasIniciais,
    this.progressoInicial,
    this.atividadeInicial,
    this.hojeInicial,
    this.leiSlugInicial,
    this.artigoInicial,
    this.leiNomeInicial,
    this.materiaInicial,
  });

  /// Injecao para teste e reserva, sem rede.
  final List<TrilhaLicoes>? trilhasIniciais;
  final Map<String, ProgressoLicao>? progressoInicial;
  final List<AtividadeDiaLicoes>? atividadeInicial;
  final DateTime? hojeInicial;
  final String? leiSlugInicial;
  final int? artigoInicial;
  final String? leiNomeInicial;
  final String? materiaInicial;

  @override
  State<TelaLicoesEstrutura> createState() => _TelaLicoesEstruturaState();
}

class _TelaLicoesEstruturaState extends State<TelaLicoesEstrutura> {
  final _buscaCtrl = TextEditingController();
  final _rolagem = ScrollController();
  bool _mostrarTopo = false;
  int _limiteLeis = 15;
  List<TrilhaLicoes> _trilhas = const [];
  Map<String, ProgressoLicao> _progresso = const {};
  List<LicaoCatalogo> _resultados = const [];
  List<AtividadeDiaLicoes> _atividade = const [];
  Set<DateTime> get _dias => {for (final a in _atividade) a.dia};
  // ignore: unused_element, regra 681 desafios escondidos, vivo por dentro
  Set<DateTime> get _diasDesafioFeito => {
    for (final a in _atividade)
      if (a.desafioFeito) a.dia,
  };
  DateTime get _hoje => widget.hojeInicial ?? DateTime.now();
  bool _carregando = true;
  bool _erroCatalogo = false;
  bool _buscando = false;
  Timer? _debounce;
  Timer? _salvarLocalTimer;
  DateTime? _progressoBuscadoEm;
  String? _avisoAtlas;

  @override
  void initState() {
    super.initState();
    _trilhas = widget.trilhasIniciais ?? const [];
    _progresso = widget.progressoInicial ?? const {};
    _atividade = widget.atividadeInicial ?? const [];
    _carregando = widget.trilhasIniciais == null;
    if (widget.trilhasIniciais == null) unawaited(_carregar());
    if (widget.leiSlugInicial != null && widget.artigoInicial != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) unawaited(_abrirArtigoAtlas());
      });
    }
    _rolagem.addListener(() {
      final mostrar = _rolagem.hasClients && _rolagem.offset > 600;
      if (mostrar != _mostrarTopo && mounted) {
        setState(() => _mostrarTopo = mostrar);
      }
    });
  }

  @override
  void dispose() {
    _debounce?.cancel();
    if (_salvarLocalTimer?.isActive ?? false) {
      _salvarLocalTimer?.cancel();
      unawaited(_servico.salvarLocal(_progresso));
    }
    _buscaCtrl.dispose();
    _rolagem.dispose();
    super.dispose();
  }

  Future<void> _carregar({bool forcarProgresso = false}) async {
    // Regra 679: progressivo, nunca esperar o mais lento.
    // Antes Future.wait segurava a tela ate trilhas,
    // progresso paginado inteiro e 365 dias de atividade
    // chegarem juntos. Agora cada parte aparece quando
    // chega e o esqueleto sai com as trilhas.
    // Fluidez 2026-12-30: trilhas primeiro, sozinhas, que e
    // o que a pessoa ve e toca. Progresso paginado e 365
    // dias de atividade disputavam a rede com as trilhas na
    // abertura e voltavam a baixar inteiros a cada volta da
    // trilha, mesmo com o progresso ja atualizado na tela.
    // Agora progresso e atividade buscam depois das trilhas
    // e no maximo de 30 em 30 segundos, tentar de novo forca.
    try {
      final trilhas = await _servico.trilhas();
      if (!mounted) return;
      setState(() {
        _trilhas = trilhas;
        _carregando = false;
        _erroCatalogo = _trilhas.isEmpty;
      });
    } catch (erro, stack) {
      registrarErroEstudos(erro, stack, 'licoes_catalogo');
      if (!mounted) return;
      setState(() {
        _carregando = false;
        _erroCatalogo = true;
      });
    }
    final buscadoEm = _progressoBuscadoEm;
    if (!forcarProgresso &&
        buscadoEm != null &&
        DateTime.now().difference(buscadoEm) <
            const Duration(seconds: 30)) {
      return;
    }
    _progressoBuscadoEm = DateTime.now();
    unawaited(
      _servico
          .progresso()
          .then((p) {
            if (mounted) setState(() => _progresso = p);
          })
          .catchError((Object erro, StackTrace stack) {
            registrarErroEstudos(erro, stack, 'licoes_progresso');
          }),
    );
    unawaited(
      _servico
          .atividadeDiaria()
          .then((a) {
            if (mounted) setState(() => _atividade = a);
          })
          .catchError((Object erro, StackTrace stack) {
            registrarErroEstudos(erro, stack, 'licoes_atividade_tela');
          }),
    );
  }

  void _buscar(String termo) {
    _debounce?.cancel();
    if (termo.trim().isEmpty) {
      setState(() {
        _resultados = const [];
        _buscando = false;
      });
      return;
    }
    if (!_buscando) setState(() => _buscando = true);
    _debounce = Timer(const Duration(milliseconds: 350), () async {
      try {
        final achados = await _servico.buscar(termo);
        if (mounted && _buscaCtrl.text == termo) {
          setState(() {
            _resultados = achados;
            _buscando = false;
          });
        }
      } catch (erro, stack) {
        registrarErroEstudos(erro, stack, 'licoes_busca');
        if (mounted && _buscaCtrl.text == termo) {
          setState(() => _buscando = false);
        }
      }
    });
  }

  // Indice memoizado por identidade do progresso: cada card
  // varria o progresso inteiro com startsWith, 180 trilhas
  // vezes milhares de licoes a cada quadro e tecla.
  Map<String, ProgressoLicao>? _progressoMemoFonte;
  Map<String, int> _concluidasPorTrilhaMemo = const {};
  int _concluidasTotalMemo = 0;
  List<ProgressoLicao>? _recentesMemo;

  void _invalidarMemoProgresso() {
    if (identical(_progressoMemoFonte, _progresso)) return;
    _progressoMemoFonte = _progresso;
    final mapa = <String, int>{};
    var total = 0;
    for (final p in _progresso.values) {
      if (!p.concluida) continue;
      total++;
      final corte = p.chave.lastIndexOf(':');
      if (corte <= 0) continue;
      final trilha = p.chave.substring(0, corte);
      mapa[trilha] = (mapa[trilha] ?? 0) + 1;
    }
    _concluidasPorTrilhaMemo = mapa;
    _concluidasTotalMemo = total;
    _recentesMemo = null;
  }

  // Categorias, mais cobradas e total memoizados por
  // identidade das trilhas, fluidez 2026-12-30: cada build
  // categorizava as cerca de 180 trilhas 8 vezes, com
  // minuscula e busca de trecho em cada uma, e reordenava as
  // mais cobradas, a cada tecla da busca e a cada volta do
  // botao de topo. Uma passada so quando as trilhas mudam.
  List<TrilhaLicoes>? _trilhasMemoFonte;
  Map<String, List<TrilhaLicoes>> _categoriasMemo = const {};
  List<TrilhaLicoes> _maisCobradasMemo = const [];
  int _totalLicoesMemo = 0;
  List<AtividadeDiaLicoes>? _atividadeMemoFonte;
  int _sequenciaMemo = 0;
  int _sequenciaMemoDia = 0;

  void _memoTrilhas() {
    if (identical(_trilhasMemoFonte, _trilhas)) return;
    _trilhasMemoFonte = _trilhas;
    final categorias = <String, List<TrilhaLicoes>>{};
    final maisCobradas = <TrilhaLicoes>[];
    var total = 0;
    for (final t in _trilhas) {
      total += t.total;
      final categoria = categoriaTrilhaLicoes(t);
      categorias.putIfAbsent(categoria, () => []).add(t);
      // Constituicoes antigas fora da lista principal, regra
      // 580, busca do catalogo ainda acha. Leis mais cobradas,
      // regra 571, ordem do ranking compartilhado.
      if (!t.ehSumula && categoria != 'leis') maisCobradas.add(t);
    }
    categorias['codigos']?.sort((a, b) {
      final ia = _principais.indexOf(a.slug);
      final ib = _principais.indexOf(b.slug);
      return (ia < 0 ? 99 : ia).compareTo(ib < 0 ? 99 : ib);
    });
    maisCobradas.sort(
      (a, b) =>
          compararLeisMaisCobradasEstudos(a.slug, a.nome, b.slug, b.nome),
    );
    _categoriasMemo = categorias;
    _maisCobradasMemo = maisCobradas;
    _totalLicoesMemo = total;
  }

  int get _sequencia {
    final hoje = _hoje;
    final dia = hoje.year * 10000 + hoje.month * 100 + hoje.day;
    if (!identical(_atividadeMemoFonte, _atividade) ||
        _sequenciaMemoDia != dia) {
      _atividadeMemoFonte = _atividade;
      _sequenciaMemoDia = dia;
      _sequenciaMemo = sequenciaDiasLicoes(_dias, hoje);
    }
    return _sequenciaMemo;
  }

  int _concluidasTrilha(String slug) {
    _invalidarMemoProgresso();
    return _concluidasPorTrilhaMemo[slug] ?? 0;
  }

  String _prefixoChave(String trilhaSlug) {
    // lei:cp -> lei:cp: ; sumula:STF -> sumula:STF:
    return '$trilhaSlug:';
  }

  List<ProgressoLicao> get _recentes {
    _invalidarMemoProgresso();
    final pronta = _recentesMemo;
    if (pronta != null) return pronta;
    final lista =
        _progresso.values
            .where((p) => p.ultimoAcesso != null || p.aberturas > 0)
            .toList()
          ..sort(
            (a, b) => (b.ultimoAcesso ?? DateTime(2000)).compareTo(
              a.ultimoAcesso ?? DateTime(2000),
            ),
          );
    return _recentesMemo = lista;
  }

  String _nomeChave(String chave) {
    final partes = chave.split(':');
    if (partes.length >= 3 && partes.first == 'lei') {
      return '${partes[1].toUpperCase()} · Art. ${partes.sublist(2).join(':')}';
    }
    if (partes.length >= 4 && partes.first == 'sumula') {
      return 'Súmula ${partes[3]} ${partes[1]}';
    }
    return chave;
  }

  Future<void> _atualizarProgresso(
    ProgressoLicao p, {
    bool redesenhar = true,
  }) async {
    // Fluidez 2026-12-30: abertura nao redesenha a tela
    // inteira atras da transicao, aberturas e ultimo acesso
    // nao mudam contagem visivel. Salvar local coalescido:
    // codificar o mapa inteiro de progresso a cada toque
    // disputava o quadro da abertura, agora uma gravacao so
    // 600 ms depois da ultima mudanca, remoto ja disparado.
    _progresso = {..._progresso, p.chave: p};
    if (redesenhar && mounted) setState(() {});
    _salvarLocalTimer?.cancel();
    _salvarLocalTimer = Timer(const Duration(milliseconds: 600), () {
      unawaited(_servico.salvarLocal(_progresso));
    });
  }

  void _registrarAberturaLicao(LicaoCatalogo licao) {
    final atual = _progresso[licao.chave] ?? ProgressoLicao(chave: licao.chave);
    unawaited(
      _atualizarProgresso(
        atual.copyWith(
          aberturas: atual.aberturas + 1,
          ultimoAcesso: DateTime.now(),
        ),
        redesenhar: false,
      ),
    );
    unawaited(_servico.registrarAbertura(licao.chave));
  }

  void _registrarConclusaoLicao(LicaoCatalogo licao) {
    final atual = _progresso[licao.chave] ?? ProgressoLicao(chave: licao.chave);
    final novo = atual.copyWith(
      etapasFeitas: {for (final etapa in etapasLicaoEstudos) etapa.$1},
      ultimoAcesso: DateTime.now(),
    );
    unawaited(_atualizarProgresso(novo));
    for (final etapa in etapasLicaoEstudos) {
      unawaited(_servico.registrarEtapa(licao.chave, etapa.$1));
    }
  }

  /// Aquece so o texto da licao provavel seguinte, em
  /// silencio, cache por artigo da regra 679. Sumula tem
  /// consulta propria e nao aquece por aqui.
  void _aquecerTextoLicao(LicaoCatalogo? licao) {
    if (licao == null || licao.tipo == 'sumula') return;
    final slug = (licao.leiSlug ?? '').trim();
    if (slug.isEmpty) return;
    unawaited(
      buscarTextoArtigoLeiRemota(
        slug: slug == 'cf' ? 'cf88' : slug,
        numero: licao.artigoNumero ?? '',
        nome: licao.trilhaNome,
      ).then((_) {}, onError: (Object _) {}),
    );
  }

  Future<void> _abrirLicao(LicaoCatalogo licao) async {
    // Regra 679: toque reage na hora, salvar progresso local
    // nao segura a abertura. Antes o await codificava o mapa
    // inteiro de progresso antes de navegar.
    _registrarAberturaLicao(licao);
    if (!mounted) return;
    final piloto = licao.artigoCpPiloto;
    if (piloto != null) {
      await Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => TelaLicoesCpTrilha(artigoInicial: piloto),
        ),
      );
      if (mounted) unawaited(_carregar());
      return;
    }
    await _abrirLicaoInterativa(licao);
  }

  /// Abrir pela chave real do catalogo, regra 651: Favoritos,
  /// Recentes, Em Alta e Continuar desafio so guardam a chave
  /// no progresso, a licao volta de licoes_catalogo por
  /// itemPorChave e abre pelo mesmo _abrirLicao da lista, Lei
  /// Seca interativa regra 650. A folha de etapas excluida na
  /// regra 650 levou este metodo junto e deixou 4 chamadas sem
  /// definicao, preview nao compilava. Sem licao achada, aviso
  /// honesto com tentar de novo, nunca toque morto.
  Future<void> _abrirLicaoPorChave(String chave) async {
    // Fluidez 2026-12-30: esqueleto imediato no toque, a
    // consulta da chave roda atras dele na mesma rota.
    LicaoCatalogo? achada;
    final pontuacao = await Navigator.of(context).push<int>(
      RotaPaginaEstudos<int>(
        builder: (_) => _AberturaLicaoPorChave(
          chave: chave,
          nome: _nomeChave(chave),
          buscarItem: () => _servico.itemPorChave(chave),
          buscarTexto: _buscarTextoLicao,
          aoAchar: (licao) {
            achada = licao;
            _registrarAberturaLicao(licao);
          },
        ),
      ),
    );
    if (!mounted || achada == null) return;
    if (achada!.artigoCpPiloto != null) {
      unawaited(_carregar());
      return;
    }
    if (pontuacao != null) _registrarConclusaoLicao(achada!);
  }

  /// Atlas, regra 588 com correcao 651: tocar num no do globo
  /// abre a Licao pela chave real lei:slug:artigo. Constituicao
  /// chega como cf88 e a trilha dela e lei:cf, os dois jeitos
  /// sao tentados. Sem licao no catalogo, aviso honesto na
  /// propria tela em _avisoAtlas, nunca toque morto. Este
  /// metodo tambem sumiu com a folha de etapas da regra 650.
  Future<void> _abrirArtigoAtlas() async {
    final slug = (widget.leiSlugInicial ?? '').trim();
    final artigo = widget.artigoInicial;
    if (slug.isEmpty || artigo == null) return;
    final candidatos = <String>{
      'lei:$slug:$artigo',
      if (slug == 'cf88') 'lei:cf:$artigo',
      if (slug == 'cf') 'lei:cf88:$artigo',
    };
    for (final chave in candidatos) {
      LicaoCatalogo? licao;
      try {
        licao = await _servico.itemPorChave(chave);
      } catch (erro, stack) {
        registrarErroEstudos(erro, stack, 'licoes_atlas');
      }
      if (!mounted) return;
      if (licao != null) {
        await _abrirLicao(licao);
        return;
      }
    }
    if (!mounted) return;
    setState(
      () => _avisoAtlas =
          'A lição do artigo $artigo de ${widget.leiNomeInicial ?? slug.toUpperCase()} ainda não está no catálogo de Lições. Escolha uma trilha abaixo para praticar.',
    );
  }

  /// Licao Lei Seca interativa, regra 650: clicar para fazer
  /// abre direto os exercicios do artigo, preencher lacunas,
  /// ligacao de termos, classificar, organizar e caca
  /// palavra montados do texto oficial vindo de
  /// vade_mecum_artigos, mesmo player da trilha piloto CP 1
  /// a 5. Sem texto carregado, aviso honesto com tentar de
  /// novo, nunca lista de etapas com Marcar feita.
  Future<void> _abrirLicaoInterativa(LicaoCatalogo licao) async {
    // Regra 679: esqueleto imediato no toque e consulta leve
    // so do artigo tocado. Antes nada aparecia ate a lei
    // inteira baixar paginada de 400 em 400 com texto e
    // estudo de todos os artigos.
    final pontuacao = await Navigator.of(context).push<int>(
      RotaPaginaEstudos<int>(
        builder: (_) => _AberturaLicaoInterativa(
          licao: licao,
          buscarTexto: () => _buscarTextoLicao(licao),
        ),
      ),
    );
    if (!mounted || pontuacao == null) return;
    _registrarConclusaoLicao(licao);
  }

  Future<(String, String, String)> _buscarTextoLicao(
    LicaoCatalogo licao,
  ) async {
    final slugBruto = (licao.leiSlug ?? '').trim();
    final slug = slugBruto == 'cf' ? 'cf88' : slugBruto;
    var texto = '';
    var numeroLicao = (licao.artigoNumero ?? '').trim();
    var rotuloLicao = '';
    if (licao.tipo == 'sumula') {
      final partesChave = licao.chave.split(':');
      if (partesChave.length >= 4) {
        final tribunal = partesChave[1].trim();
        final tipoSumula = partesChave[2].trim();
        final numeroSumula = partesChave[3].replaceAll(RegExp(r'[^0-9]'), '');
        numeroLicao = numeroSumula;
        rotuloLicao = tipoSumula == 'vinculante' ||
                tipoSumula == 'proposta_vinculante'
            ? 'Súmula Vinculante $numeroSumula'
            : 'Súmula $numeroSumula';
        try {
          final banco = _servico.db;
          if (banco != null && numeroSumula.isNotEmpty) {
            final linhas = _linhas(
              await banco
                  .from('sumulas')
                  .select('enunciado')
                  .eq('tribunal', tribunal)
                  .eq('tipo', tipoSumula)
                  .or(
                    'numero.eq.$numeroSumula,numero_proposta.eq.$numeroSumula',
                  )
                  .limit(1)
                  .timeout(const Duration(seconds: 12)),
            );
            if (linhas.isNotEmpty) texto = _s(linhas.first['enunciado']);
          }
        } catch (erro, stack) {
          registrarErroEstudos(erro, stack, 'licoes_texto_sumula');
        }
      }
    } else if (slug.isNotEmpty) {
      texto = await buscarTextoArtigoLeiRemota(
        slug: slug,
        numero: licao.artigoNumero ?? '',
        nome: licao.trilhaNome,
      );
    }
    final subtitulo = licao.subtitulo.trim();
    final letrasSubtitulo = RegExp(r'[A-Za-zÀ-ÖØ-öø-ÿ]')
        .allMatches(subtitulo)
        .length;
    if (texto.length < 80 && subtitulo.length >= 80 && letrasSubtitulo >= 50) {
      texto = subtitulo;
    }
    return (texto, numeroLicao, rotuloLicao);
  }

  Widget _deckCategoriaLicoes({
    required String chave,
    required String titulo,
    required List<TrilhaLicoes> trilhas,
    required IconData icone,
    required List<Color> cores,
  }) {
    final total = trilhas.fold(0, (soma, t) => soma + t.total);
    final feitas = trilhas.fold(
      0,
      (soma, t) => soma + _concluidasTrilha(t.slug),
    );
    return DeckCategoriaPraticarEstudos(
      key: Key('licoes-deck-$chave'),
      titulo: titulo,
      sub: total == 0
          ? 'Sem lições ainda'
          : '$total lições · ${trilhas.length} leis',
      detalhe: '$feitas concluídas',
      fracao: total == 0 ? 0 : feitas / total,
      cores: cores,
      icone: icone,
      rotuloAcao: 'Escolher lei',
      onTap: () => _escolhaLeiLicoes(titulo.toUpperCase(), chave, trilhas),
    );
  }

  // Tela de escolha da lei, regra 557: categoria no carrossel,
  // lei especifica so aqui com contagem e porcentagem, e a lei
  // escolhida abre as trilhas dela.
  void _escolhaLeiLicoes(
    String titulo,
    String chave,
    List<TrilhaLicoes> trilhas,
  ) {
    // Fluidez 2026-12-30: ordem e nome normalizado calculados
    // uma vez ao abrir a categoria. Antes cada tecla
    // normalizava o nome de todas as leis, reordenava a lista
    // inteira e a lista montava todas as linhas de uma vez,
    // categoria grande com mais de cem leis.
    final ordenadas = [...trilhas]
      ..sort(
        (a, b) =>
            compararLeisMaisCobradasEstudos(a.slug, a.nome, b.slug, b.nome),
      );
    final nomesBusca = [
      for (final t in ordenadas)
        normalizarTextoBuscaEstudos(nomeCompletoLeiEstudos(t.slug, t.nome)),
    ];
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => PaginaAtalhoPraticarEstudos(
          titulo: titulo,
          dicaBusca: 'Buscar lei',
          chaveBusca: Key('licoes-escolha-$chave-busca'),
          builder: (contexto, busca, atualizar) {
            final termo = normalizarTextoBuscaEstudos(busca);
            final visiveis = [
              for (var i = 0; i < ordenadas.length; i++)
                if (termo.isEmpty || nomesBusca[i].contains(termo))
                  ordenadas[i],
            ];
            if (visiveis.isEmpty) {
              return const Padding(
                padding: EdgeInsets.all(16),
                child: VazioAtalhoPraticarEstudos(
                  texto: 'Sem lições nesta categoria ainda.',
                ),
              );
            }
            return ListView.builder(
              key: Key('licoes-escolha-$chave'),
              padding: EdgeInsets.fromLTRB(
                margemPaginaPraticarEstudos(contexto),
                respiroBlocoPraticarEstudos,
                margemPaginaPraticarEstudos(contexto),
                40,
              ),
              itemCount: visiveis.length,
              itemBuilder: (contexto, i) => Padding(
                padding: const EdgeInsets.only(
                  bottom: respiroItemPraticarEstudos,
                ),
                child: _LinhaTrilha(
                  trilha: visiveis[i],
                  concluidas: _concluidasTrilha(visiveis[i].slug),
                  onTap: () => _abrirTrilha(visiveis[i]),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  /// Lei aberta em tela inteira, regra 650, ordem de Wesley
  /// em 2026-12-25 as 23h20 com prints do Codigo de Processo
  /// Penal: nada de folha por cima nem tags Todos, Concluidos
  /// e Favoritos. Menu de alternancia por titulos igual ao
  /// das Pilulas, Titulo I e demais no carrossel de cards, e
  /// o titulo selecionado mostra a lista de artigos dele na
  /// mesma tela para praticar em lista. Busca filtra os
  /// titulos e a faixa de artigos.
  Future<void> _abrirTrilha(TrilhaLicoes trilha) async {
    List<CapituloTrilhaLicoes> capitulos = const [];
    var estado = 'carregando';
    var busca = '';
    var selecionado = '';
    var iniciou = false;
    final buscaCtrl = TextEditingController();
    final itensPorCapitulo = <String, List<LicaoCatalogo>>{};
    final carregandoCapitulo = <String>{};
    final erroCapitulo = <String>{};
    var resultadosBusca = const <LicaoCatalogo>[];
    var termoBuscado = '';
    var limiteItens = 60;
    Timer? debounceBusca;
    await Navigator.of(context).push(
      RotaPaginaEstudos<void>(
        builder: (contextoPagina) => StatefulBuilder(
          builder: (contexto, setPagina) {
            Future<void> carregarItens(
              CapituloTrilhaLicoes cap, {
              bool silencioso = false,
            }) async {
              if (itensPorCapitulo.containsKey(cap.chave) ||
                  carregandoCapitulo.contains(cap.chave)) {
                return;
              }
              carregandoCapitulo.add(cap.chave);
              erroCapitulo.remove(cap.chave);
              var aqueceuPrimeira = false;
              try {
                itensPorCapitulo[cap.chave] = await _servico.itensCapitulo(
                  trilha.slug,
                  cap.chave,
                  // Fluidez 2026-12-30: primeira pagina do
                  // titulo gigante aparece sem esperar as
                  // paginas seguintes em fila.
                  aoChegarParcial: (parcial) {
                    itensPorCapitulo[cap.chave] = parcial;
                    if (!aqueceuPrimeira) {
                      aqueceuPrimeira = true;
                      _aquecerTextoLicao(parcial.firstOrNull);
                    }
                    if (!silencioso && contexto.mounted) {
                      setPagina(() {});
                    }
                  },
                );
                // Regra 679: aquece so o texto da primeira
                // licao do titulo aberto, provavel proximo
                // toque, em silencio e sem baixar a lei.
                if (!aqueceuPrimeira) {
                  _aquecerTextoLicao(
                    itensPorCapitulo[cap.chave]?.firstOrNull,
                  );
                }
                // Aquecido so do provavel proximo passo: o
                // titulo seguinte, em silencio, sem redesenhar.
                final indice = capitulos.indexWhere(
                  (c) => c.chave == cap.chave,
                );
                if (!silencioso &&
                    indice >= 0 &&
                    indice + 1 < capitulos.length) {
                  unawaited(
                    carregarItens(capitulos[indice + 1], silencioso: true),
                  );
                }
              } catch (erro, stack) {
                registrarErroEstudos(erro, stack, 'licoes_itens_capitulo');
                if (!silencioso) erroCapitulo.add(cap.chave);
              }
              carregandoCapitulo.remove(cap.chave);
              if (!silencioso && contexto.mounted) setPagina(() {});
            }

            Future<void> carregar() async {
              setPagina(() => estado = 'carregando');
              try {
                capitulos = await _servico.capitulosTrilha(trilha.slug);
                estado = 'pronto';
                if (capitulos.isNotEmpty && selecionado.isEmpty) {
                  // Continuar onde parou: titulo com abertura
                  // mais recente, senao o primeiro titulo.
                  CapituloTrilhaLicoes? continuarCap;
                  for (final cap in capitulos) {
                    if (cap.continuarChave == null) continue;
                    if (continuarCap == null ||
                        (cap.ultimoAcesso ?? DateTime(2000)).isAfter(
                          continuarCap.ultimoAcesso ?? DateTime(2000),
                        )) {
                      continuarCap = cap;
                    }
                  }
                  selecionado = (continuarCap ?? capitulos.first).chave;
                }
              } catch (erro, stack) {
                registrarErroEstudos(erro, stack, 'licoes_capitulos');
                estado = 'erro';
              }
              if (contexto.mounted) setPagina(() {});
              final atual = capitulos
                  .where((c) => c.chave == selecionado)
                  .firstOrNull;
              if (atual != null) unawaited(carregarItens(atual));
            }

            if (!iniciou) {
              iniciou = true;
              unawaited(carregar());
            }
            final termo = busca.trim().toLowerCase();
            final visiveis = capitulos.where((cap) {
              if (termo.isEmpty) return true;
              return cap.nome.toLowerCase().contains(termo) ||
                  cap.faixaArtigos.toLowerCase().contains(termo) ||
                  cap.artigoInicio == termo ||
                  cap.artigoFim == termo;
            }).toList();
            final capAtual = capitulos
                .where((c) => c.chave == selecionado)
                .firstOrNull;
            final itens = capAtual == null
                ? const <LicaoCatalogo>[]
                : itensPorCapitulo[capAtual.chave] ?? const <LicaoCatalogo>[];
            // Busca atravessa todos os titulos, igual as
            // Pilulas: artigo achado em outro titulo aparece
            // na lista sem trocar de menu na mao.
            final itensVisiveis = termo.isEmpty
                ? itens
                : termoBuscado == termo
                ? resultadosBusca
                : itens
                      .where(
                        (item) =>
                            item.titulo.toLowerCase().contains(termo) ||
                            item.subtitulo.toLowerCase().contains(termo) ||
                            (item.artigoNumero ?? '').toLowerCase() == termo,
                      )
                      .toList();
            final mostrarCards = estado == 'pronto' &&
                visiveis.isNotEmpty &&
                capAtual != null &&
                itensVisiveis.isNotEmpty;
            final cardsVisiveis = !mostrarCards
                ? 0
                : limiteItens < itensVisiveis.length
                ? limiteItens
                : itensVisiveis.length;
            String rotuloTitulo(CapituloTrilhaLicoes cap) {
              final nome = cap.nome.trim();
              final corte = nome.indexOf(_corteTituloLicoes);
              return corte > 0 ? nome.substring(0, corte).trim() : nome;
            }

            return Scaffold(
              key: Key('licoes-trilha-${trilha.slug}'),
              backgroundColor: const Color(0xFF181819),
              body: SafeArea(
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 900),
                    // Fluidez 2026-12-30: lista preguicosa de
                    // verdade. Antes a lista de filhos montava
                    // os 60 cards do titulo de uma vez e a
                    // cada tecla da busca, mesmo fora da tela.
                    // Agora cabecalho numa faixa e cards em
                    // SliverList.builder, so monta o visivel.
                    child: CustomScrollView(
                      key: const Key('licoes-titulos'),
                      slivers: [
                        SliverPadding(
                          padding: const EdgeInsets.fromLTRB(20, 10, 20, 0),
                          sliver: SliverToBoxAdapter(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                        Row(
                          children: [
                            BotaoVoltarEstudos(
                              onPressed: () =>
                                  Navigator.of(contextoPagina).pop(),
                            ),
                            const SizedBox(width: 4),
                            Expanded(
                              child: Text(
                                nomeCompletoLeiEstudos(
                                  trilha.slug,
                                  trilha.nome,
                                ),
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 21,
                                  fontWeight: FontWeight.w400,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        _BarraProgressoLicao(
                          percentual: trilha.total == 0
                              ? 0
                              : (_concluidasTrilha(trilha.slug) *
                                        100 /
                                        trilha.total)
                                    .round(),
                          rotulo:
                              '${_concluidasTrilha(trilha.slug)} de ${trilha.total} lições concluídas nesta trilha',
                        ),
                        const SizedBox(height: 14),
                        TextField(
                          key: Key('licoes-busca-trilha-${trilha.slug}'),
                          controller: buscaCtrl,
                          style: const TextStyle(color: Colors.white),
                          decoration: InputDecoration(
                            hintText: 'Buscar título, capítulo ou artigo',
                            hintStyle: const TextStyle(
                              color: Color(0xFF8E939F),
                            ),
                            prefixIcon: const Icon(
                              Icons.search,
                              color: Color(0xFF8E939F),
                            ),
                            filled: true,
                            fillColor: const Color(0xFF0A0A0C),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(999),
                              borderSide: BorderSide.none,
                            ),
                          ),
                          onChanged: (v) {
                            setPagina(() {
                              busca = v;
                              limiteItens = 60;
                            });
                            debounceBusca?.cancel();
                            final t = v.trim();
                            if (t.length < 2) return;
                            debounceBusca = Timer(
                              const Duration(milliseconds: 350),
                              () async {
                                try {
                                  final achados = await _servico.itensTrilha(
                                    trilha.slug,
                                    busca: t,
                                  );
                                  if (!contexto.mounted ||
                                      buscaCtrl.text.trim() != t) {
                                    return;
                                  }
                                  setPagina(() {
                                    resultadosBusca = ordenarItensTrilhaLicoes(
                                      achados,
                                    );
                                    termoBuscado = t.toLowerCase();
                                  });
                                } catch (erro, stack) {
                                  registrarErroEstudos(
                                    erro,
                                    stack,
                                    'licoes_busca_trilha',
                                  );
                                }
                              },
                            );
                          },
                        ),
                        const SizedBox(height: 20),
                        if (estado == 'carregando')
                          const EsqueletoListaEstudos(linhas: 5)
                        else if (estado == 'erro')
                          Padding(
                            padding: const EdgeInsets.all(24),
                            child: Column(
                              children: [
                                const Text(
                                  'Não foi possível carregar os títulos agora.',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(color: Color(0xFFB8BCC6)),
                                ),
                                const SizedBox(height: 12),
                                FilledButton(
                                  key: const Key('licoes-capitulos-tentar'),
                                  onPressed: () => unawaited(carregar()),
                                  child: const Text('Tentar de novo'),
                                ),
                              ],
                            ),
                          )
                        else if (visiveis.isEmpty)
                          const Padding(
                            padding: EdgeInsets.all(24),
                            child: Text(
                              'Nenhum título com essa busca.',
                              textAlign: TextAlign.center,
                              style: TextStyle(color: Color(0xFFB8BCC6)),
                            ),
                          )
                        else ...[
                          const TituloSecaoAudioEstudos(
                            titulo: 'Títulos',
                            cor: corLicoesClaraEstudos,
                          ),
                          const SizedBox(height: 12),
                          TitulosCapitulosAudioEstudos(
                            cor: corLicoesEstudos,
                            margemEsquerda: 20,
                            margemDireita: 20,
                            itens: [
                              for (final cap in visiveis)
                                ItemTituloAudioEstudos(
                                  chave: Key('licoes-titulo-${cap.chave}'),
                                  nome: rotuloTitulo(cap),
                                  faixa: cap.faixaArtigos,
                                  ativo: cap.chave == selecionado,
                                  onTap: () {
                                    setPagina(() {
                                      selecionado = cap.chave;
                                      limiteItens = 60;
                                    });
                                    unawaited(carregarItens(cap));
                                  },
                                ),
                            ],
                          ),
                          const SizedBox(height: 20),
                          if (capAtual != null) ...[
                            Text(
                              termo.isEmpty
                                  ? capAtual.nome
                                  : 'Artigos encontrados',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 16,
                                fontWeight: FontWeight.w400,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              termo.isEmpty
                                  ? '${capAtual.faixaArtigos} · toque num artigo para praticar a Lei Seca'
                                  : '${itensVisiveis.length} artigos em todos os títulos · toque para praticar a Lei Seca',
                              style: const TextStyle(
                                color: Color(0xFFB8BCC6),
                                fontSize: 13,
                              ),
                            ),
                            const SizedBox(height: 14),
                            if (carregandoCapitulo.contains(capAtual.chave) &&
                                itensVisiveis.isEmpty)
                              const EsqueletoListaEstudos(linhas: 5)
                            else if (erroCapitulo.contains(capAtual.chave) &&
                                itensVisiveis.isEmpty)
                              Padding(
                                padding: const EdgeInsets.all(24),
                                child: Column(
                                  children: [
                                    const Text(
                                      'Não foi possível carregar os artigos agora.',
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                        color: Color(0xFFB8BCC6),
                                      ),
                                    ),
                                    const SizedBox(height: 12),
                                    FilledButton(
                                      key: const Key('licoes-capitulo-tentar'),
                                      onPressed: () =>
                                          unawaited(carregarItens(capAtual)),
                                      child: const Text('Tentar de novo'),
                                    ),
                                  ],
                                ),
                              )
                            else if (itensVisiveis.isEmpty)
                              const Padding(
                                padding: EdgeInsets.all(24),
                                child: Text(
                                  'Nenhum artigo aqui com essa busca.',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(color: Color(0xFFB8BCC6)),
                                ),
                              )
                            else
                              const SizedBox.shrink(),
                          ],
                        ],
                              ],
                            ),
                          ),
                        ),
                        if (mostrarCards)
                          SliverPadding(
                            padding: const EdgeInsets.symmetric(horizontal: 20),
                            sliver: SliverList.builder(
                              itemCount: cardsVisiveis,
                              itemBuilder: (contexto, i) =>
                                  _CartaoArtigoTrilhaLicoes(
                                licao: itensVisiveis[i],
                                progresso: _progresso[itensVisiveis[i].chave],
                                esquerda: i.isEven,
                                trancado: false,
                                onTap: () async {
                                  // Aquece so a proxima licao da
                                  // lista, provavel toque ao
                                  // voltar desta.
                                  if (i + 1 < itensVisiveis.length) {
                                    _aquecerTextoLicao(itensVisiveis[i + 1]);
                                  }
                                  await _abrirLicao(itensVisiveis[i]);
                                  if (contexto.mounted) {
                                    setPagina(() {});
                                  }
                                },
                              ),
                            ),
                          ),
                        SliverPadding(
                          padding: const EdgeInsets.fromLTRB(20, 8, 20, 48),
                          sliver: SliverToBoxAdapter(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                if (mostrarCards &&
                                    itensVisiveis.length > limiteItens)
                                  OutlinedButton(
                                    key: const Key(
                                      'licoes-artigos-mostrar-mais',
                                    ),
                                    onPressed: () =>
                                        setPagina(() => limiteItens += 100),
                                    child: Text(
                                      'Mostrar mais artigos (${itensVisiveis.length - limiteItens} restantes)',
                                    ),
                                  ),
                                if (capAtual != null &&
                                    erroCapitulo.contains(capAtual.chave) &&
                                    itensVisiveis.isNotEmpty)
                                  OutlinedButton(
                                    key: const Key(
                                      'licoes-capitulo-tentar-restante',
                                    ),
                                    onPressed: () {
                                      final cap = capAtual!;
                                      itensPorCapitulo.remove(cap.chave);
                                      unawaited(carregarItens(cap));
                                    },
                                    child: const Text(
                                      'Tentar carregar o restante dos artigos',
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
    debounceBusca?.cancel();
    buscaCtrl.dispose();
    if (mounted) unawaited(_carregar());
  }

  /// Etapas registradas hoje pelo ultimo acesso real da conta.
  int get _etapasHoje {
    final hoje = _hoje;
    final doBanco = _atividade
        .where(
          (a) =>
              a.dia.year == hoje.year &&
              a.dia.month == hoje.month &&
              a.dia.day == hoje.day,
        )
        .fold(0, (soma, a) => soma + a.etapas);
    if (doBanco > 0) return doBanco;
    return _progresso.values
        .where(
          (p) =>
              p.ultimoAcesso != null &&
              p.ultimoAcesso!.year == hoje.year &&
              p.ultimoAcesso!.month == hoje.month &&
              p.ultimoAcesso!.day == hoje.day,
        )
        .fold(0, (soma, p) => soma + p.etapasFeitas.length);
  }

  Future<void> _continuarDesafio() async {
    final pendente = _recentes.where((p) => !p.concluida).firstOrNull;
    if (pendente != null) {
      await _abrirLicaoPorChave(pendente.chave);
      return;
    }
    final cf = _trilhas.where((t) => t.slug == 'lei:cf').firstOrNull;
    if (cf != null) await _abrirTrilha(cf);
  }

  // ignore: unused_element, regra 681 desafios escondidos, vivo por dentro
  void _abrirTodosDesafios() {
    Navigator.of(context).push(
      RotaPaginaEstudos<void>(
        builder: (_) => _TelaDesafiosLicoes(
          atividade: _atividade,
          hoje: _hoje,
          etapasHoje: _etapasHoje,
          sequencia: sequenciaDiasLicoes(_dias, _hoje),
          onContinuar: () {
            Navigator.of(context).pop();
            unawaited(_continuarDesafio());
          },
        ),
      ),
    );
  }

  /// Conteudo dedicado dos 4 atalhos abaixo da busca em folha
  /// de baixo para cima ate 90%, fundo ofuscado e botao abaixar
  /// a direita, regra 569 de Wesley em 2026-12-23 as 23:30,
  /// emenda a regra 548: Desempenho, Favoritos, Recentes e Em
  /// Alta nunca abrem em 100%. Titulo, busca e rolagem seguem
  /// os mesmos e os dados carregam dentro da folha.
  void _abrirAtalho(String chave) {
    if (chave == 'desempenho') {
      _abrirDesempenho();
      return;
    }
    final (titulo, icone) = switch (chave) {
      'favoritos' => ('Favoritos', Icons.bookmark_border),
      'recentes' => ('Recentes', Icons.history),
      'alta' => ('Em Alta', Icons.local_fire_department_outlined),
      _ => ('Desempenho', Icons.bar_chart_outlined),
    };
    abrirFolhaAtalhoEstudos(
      context,
      builder: (_) => _TelaAtalhoLicoes(
        atalho: chave,
        titulo: titulo,
        icone: icone,
        carregar: () => _dadosAtalho(chave),
      ),
    );
  }

  /// Desempenho das Licoes com graficos, regra 561: mesmo
  /// componente de Questoes e Flashcards, dados reais da conta.
  void _abrirDesempenho() {
    final concluidas = _progresso.values.where((p) => p.concluida).length;
    final emAndamento = _progresso.values
        .where((p) => !p.concluida && p.percentual > 0)
        .length;
    final etapas = _progresso.values.fold(
      0,
      (soma, p) => soma + p.etapasFeitas.length,
    );
    final totalLicoes = _trilhas.fold(0, (soma, t) => soma + t.total);
    final hoje = DateTime(_hoje.year, _hoje.month, _hoje.day);
    final evolucao = List<int>.filled(30, 0);
    var etapasHoje = 0;
    for (final a in _atividade) {
      final dia = DateTime(a.dia.year, a.dia.month, a.dia.day);
      final atras = hoje.difference(dia).inDays;
      if (atras >= 0 && atras < 30) evolucao[29 - atras] += a.etapas;
      if (atras == 0) etapasHoje += a.etapas;
    }
    final barras = [
      for (final t in _trilhas)
        if (t.total > 0)
          BarraDesempenhoEstudos(
            t.nome,
            (_concluidasTrilha(t.slug) / t.total).clamp(0.0, 1.0),
            '${_concluidasTrilha(t.slug)} de ${t.total} lições concluídas',
          ),
    ]..sort((a, b) => b.fracao.compareTo(a.fracao));
    abrirFolhaAtalhoEstudos(
      context,
      builder: (_) => _TelaDesempenhoLicoes(
        pct: totalLicoes == 0 ? 0 : (concluidas * 100 / totalLicoes).round(),
        resumo: concluidas == 0
            ? 'Conclua uma lição para ver seu progresso aqui.'
            : '$concluidas lições concluídas de $totalLicoes no catálogo.',
        metricas: [
          MetricaDesempenhoEstudos(
            'Concluídas',
            '$concluidas',
            Icons.emoji_events_outlined,
          ),
          MetricaDesempenhoEstudos(
            'Etapas feitas',
            '$etapas',
            Icons.check_circle_outline,
          ),
          MetricaDesempenhoEstudos(
            'Sequência',
            '${sequenciaDiasLicoes(_dias, _hoje)} dias',
            Icons.local_fire_department_outlined,
          ),
          MetricaDesempenhoEstudos(
            'Em andamento',
            '$emAndamento',
            Icons.play_circle_outline,
          ),
          MetricaDesempenhoEstudos(
            'Favoritos',
            '${_progresso.values.where((p) => p.favorito).length}',
            Icons.bookmark_border,
          ),
          MetricaDesempenhoEstudos(
            'Hoje',
            '$etapasHoje etapas',
            Icons.calendar_today_outlined,
          ),
        ],
        evolucao: evolucao,
        barras: barras,
        concluidas: concluidas,
        emAndamento: emAndamento,
        etapasHoje: etapasHoje,
      ),
    );
  }

  Future<(String, List<_ItemAtalhoLicoes>, String)> _dadosAtalho(
    String chave,
  ) async {
    switch (chave) {
      case 'favoritos':
        final favoritos = _progresso.values.where((p) => p.favorito).toList();
        return (
          'Lições que você guardou.',
          [
            for (final p in favoritos)
              _ItemAtalhoLicoes(
                titulo: _nomeChave(p.chave),
                subtitulo: '${p.percentual}% feito, toque para abrir',
                icone: Icons.school_outlined,
                onTap: () => _abrirLicaoPorChave(p.chave),
              ),
          ],
          'Nenhuma lição favoritada ainda.',
        );
      case 'recentes':
        return (
          'Continue de onde parou.',
          [
            for (final p in _recentes.take(25))
              _ItemAtalhoLicoes(
                titulo: _nomeChave(p.chave),
                subtitulo: p.concluida
                    ? 'Concluída, toque para abrir'
                    : '${p.percentual}% feito, toque para continuar',
                icone: Icons.play_circle_outline,
                onTap: () => _abrirLicaoPorChave(p.chave),
              ),
          ],
          'Nenhuma lição aberta ainda.',
        );
      case 'alta':
        final alta = await _servico.emAlta();
        return (
          'Lições mais abertas por todos os alunos.',
          [
            for (final item in alta)
              _ItemAtalhoLicoes(
                titulo: '${_nomeChave(item.chave)} · ${item.titulo}',
                subtitulo:
                    '${item.aberturas} aberturas · ${item.alunos} alunos, toque para abrir',
                icone: Icons.trending_up,
                onTap: () => _abrirLicaoPorChave(item.chave),
              ),
          ],
          'Ainda sem aberturas registradas. O ranking nasce dos alunos de verdade.',
        );
      default:
        final concluidas = _progresso.values.where((p) => p.concluida).length;
        final etapas = _progresso.values.fold(
          0,
          (soma, p) => soma + p.etapasFeitas.length,
        );
        final sequencia = sequenciaDiasLicoes(_dias, _hoje);
        return (
          'Seu progresso nas lições, salvo na sua conta.',
          [
            _ItemAtalhoLicoes(
              titulo: '$concluidas lições concluídas',
              subtitulo: '$etapas etapas feitas no total',
              icone: Icons.emoji_events_outlined,
            ),
            _ItemAtalhoLicoes(
              titulo: sequencia == 1
                  ? '1 dia de sequência'
                  : '$sequencia dias de sequência',
              subtitulo: 'Dias seguidos fazendo lição',
              icone: Icons.local_fire_department_outlined,
            ),
            _ItemAtalhoLicoes(
              titulo:
                  '${_progresso.values.where((p) => p.favorito).length} favoritos',
              subtitulo: 'Lições guardadas por você, toque para abrir',
              icone: Icons.bookmark_border,
              onTap: () async => _abrirAtalho('favoritos'),
            ),
          ],
          '',
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    _memoTrilhas();
    _invalidarMemoProgresso();
    final codigos = _categoriasMemo['codigos'] ?? const <TrilhaLicoes>[];
    final estatutos = _categoriasMemo['estatutos'] ?? const <TrilhaLicoes>[];
    final sumulas = _categoriasMemo['sumulas'] ?? const <TrilhaLicoes>[];
    final constituicao =
        _categoriasMemo['constituicao'] ?? const <TrilhaLicoes>[];
    final penaisEspeciais =
        _categoriasMemo['penais-especiais'] ?? const <TrilhaLicoes>[];
    final leisEspeciais =
        _categoriasMemo['leis-especiais'] ?? const <TrilhaLicoes>[];
    final oab = _categoriasMemo['oab'] ?? const <TrilhaLicoes>[];
    final maisCobradas = _maisCobradasMemo;
    final maisCobradasVisiveis = maisCobradas.take(_limiteLeis).toList();
    final totalLicoes = _totalLicoesMemo;
    final concluidas = _concluidasTotalMemo;
    final sequencia = _sequencia;
    return Scaffold(
      backgroundColor: corFundo,
      floatingActionButton: _mostrarTopo
          ? FloatingActionButton.small(
              key: const Key('licoes-voltar-topo'),
              tooltip: 'Voltar ao topo',
              backgroundColor: corLicoesEstudos,
              foregroundColor: Colors.white,
              onPressed: () => _rolagem.animateTo(
                0,
                duration: const Duration(milliseconds: 300),
                curve: Curves.easeOut,
              ),
              child: const Icon(Icons.arrow_upward),
            )
          : null,
      body: ListView(
        controller: _rolagem,
        padding: const EdgeInsets.only(bottom: 32),
        children: [
          PainelAprendaAudioEstudos(
            chave: 'licoes',
            tituloPrimeiraLinha: 'Lições',
            tituloSegundaLinha: 'passo a passo',
            descricao:
                'Todas as leis e súmulas em lições, com seu progresso salvo.',
            imagem: 'assets/images/licoes-painel.webp',
            cor: corLicoesEstudos,
            corClara: corLicoesClaraEstudos,
            buscaPlaceholder: 'Buscar lição, lei ou artigo',
            buscaSubtitulo: 'Busca própria das lições',
            buscaController: _buscaCtrl,
            onBuscaChanged: _buscar,
            acoes: [
              (
                Icons.bar_chart_outlined,
                'Desempenho',
                () => _abrirAtalho('desempenho'),
                false,
              ),
              (
                Icons.bookmark_border,
                'Favoritos',
                () => _abrirAtalho('favoritos'),
                false,
              ),
              (
                Icons.history,
                'Recentes',
                () => _abrirAtalho('recentes'),
                false,
              ),
              (
                Icons.local_fire_department_outlined,
                'Em Alta',
                () => _abrirAtalho('alta'),
                false,
              ),
            ],
          ),
          if (_avisoAtlas != null)
            Padding(
              padding: EdgeInsets.fromLTRB(
                margemPaginaPraticarEstudos(context),
                12,
                margemPaginaPraticarEstudos(context),
                0,
              ),
              child: Container(
                key: const Key('licoes-atlas-vazio'),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: const Color(0xFF2E3036),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Text(
                  _avisoAtlas!,
                  style: const TextStyle(color: Colors.white, height: 1.4),
                ),
              ),
            ),
          Padding(
            padding: EdgeInsets.fromLTRB(
              margemPaginaPraticarEstudos(context),
              8,
              margemPaginaPraticarEstudos(context),
              0,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (_buscaCtrl.text.trim().isNotEmpty) ...[
                  _TituloSecaoLicoes(
                    _buscando
                        ? 'Buscando...'
                        : 'Resultados da busca (${_resultados.length})',
                  ),
                  if (_buscando)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 24),
                      child: Center(child: CircularProgressIndicator()),
                    )
                  else if (_resultados.isEmpty)
                    const _TextoVazioLicoes(
                      'Nenhuma lição, lei, artigo ou capítulo com esse nome. Limpe a busca e tente outro termo.',
                    )
                  else
                    for (final item in _resultados) ...[
                      _LinhaLicao(
                        licao: item,
                        progresso: _progresso[item.chave],
                        mostrarTrilha: true,
                        onTap: () => _abrirLicao(item),
                      ),
                      const SizedBox(height: 10),
                    ],
                ] else ...[
                  _BarraProgressoLicao(
                    percentual: totalLicoes == 0
                        ? 0
                        : (concluidas * 100 / totalLicoes).round(),
                    rotulo:
                        '$concluidas de $totalLicoes lições concluídas · sequência de $sequencia ${sequencia == 1 ? 'dia' : 'dias'}',
                  ),
                  const SizedBox(height: respiroBlocoPraticarEstudos),
                  if (_carregando)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 28),
                      child: Center(child: CircularProgressIndicator()),
                    )
                  else if (_erroCatalogo) ...[
                    const _TextoVazioLicoes(
                      'O catálogo de lições não carregou agora.',
                    ),
                    Center(
                      child: FilledButton(
                        onPressed: () {
                          setState(() => _carregando = true);
                          unawaited(_carregar(forcarProgresso: true));
                        },
                        child: const Text('Tentar de novo'),
                      ),
                    ),
                  ] else ...[
                    const _TituloSecaoLicoes('Decks por categoria'),
                    SizedBox(
                      height: alturaDeckPraticarEstudos(context),
                      child: ListView(
                        key: const Key('licoes-carrossel-categorias'),
                        scrollDirection: Axis.horizontal,
                        children: [
                          _deckCategoriaLicoes(
                            chave: 'constituicao',
                            titulo: 'Constituição',
                            trilhas: constituicao,
                            icone: Icons.account_balance_outlined,
                            cores: const [Color(0xFF0EA5E9), Color(0xFF0C4A6E)],
                          ),
                          _deckCategoriaLicoes(
                            chave: 'codigos',
                            titulo: 'Códigos',
                            trilhas: codigos,
                            icone: Icons.menu_book_outlined,
                            cores: const [Color(0xFF6366F1), Color(0xFF312E81)],
                          ),
                          _deckCategoriaLicoes(
                            chave: 'estatutos',
                            titulo: 'Estatutos',
                            trilhas: estatutos,
                            icone: Icons.gavel_outlined,
                            cores: const [Color(0xFF059669), Color(0xFF064E3B)],
                          ),
                          _deckCategoriaLicoes(
                            chave: 'sumulas',
                            titulo: 'Súmulas',
                            trilhas: sumulas,
                            icone: Icons.balance_outlined,
                            cores: const [Color(0xFF7C3AED), Color(0xFF4C1D95)],
                          ),
                          _deckCategoriaLicoes(
                            chave: 'penais-especiais',
                            titulo: 'Leis Penais Especiais',
                            trilhas: penaisEspeciais,
                            icone: Icons.gavel_outlined,
                            cores: const [Color(0xFFE11D48), Color(0xFF881337)],
                          ),
                          _deckCategoriaLicoes(
                            chave: 'leis-especiais',
                            titulo: 'Leis Especiais',
                            trilhas: leisEspeciais,
                            icone: Icons.description_outlined,
                            cores: const [Color(0xFFD97706), Color(0xFF78350F)],
                          ),
                          _deckCategoriaLicoes(
                            chave: 'oab',
                            titulo: 'OAB',
                            trilhas: oab,
                            icone: Icons.school_outlined,
                            cores: const [Color(0xFF0891B2), Color(0xFF164E63)],
                          ),
                        ],
                      ),
                    ),
                    const _TituloSecaoLicoes('Leis mais cobradas'),
                    const Padding(
                      padding: EdgeInsets.only(bottom: 8),
                      child: Text(
                        criterioLeisMaisCobradasEstudos,
                        maxLines: 1,
                        style: TextStyle(color: corMutedTexto, height: 1.25),
                      ),
                    ),
                    for (final trilha in maisCobradasVisiveis) ...[
                      _LinhaTrilha(
                        trilha: trilha,
                        concluidas: _concluidasTrilha(trilha.slug),
                        posicao: posicaoLeiMaisCobradaEstudos(trilha.slug),
                        compacta: true,
                        onTap: () => _abrirTrilha(trilha),
                      ),
                      const SizedBox(height: 8),
                    ],
                    if (maisCobradas.length > 15)
                      OutlinedButton(
                        key: const Key('licoes-leis-mais-cobradas-todas'),
                        // Fluidez 2026-12-30: de 45 em 45, mostrar
                        // todas montava cerca de 180 linhas de
                        // uma vez dentro da coluna da tela.
                        onPressed: () => setState(
                          () => _limiteLeis = _limiteLeis >= maisCobradas.length
                              ? 15
                              : _limiteLeis + 45,
                        ),
                        child: Text(
                          _limiteLeis >= maisCobradas.length
                              ? 'Mostrar menos'
                              : 'Mostrar mais leis (${maisCobradas.length - _limiteLeis} restantes)',
                        ),
                      ),
                  ],
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Item da tela dedicada de atalho das Licoes.
class _ItemAtalhoLicoes {
  const _ItemAtalhoLicoes({
    required this.titulo,
    required this.subtitulo,
    required this.icone,
    this.onTap,
  });
  final String titulo;
  final String subtitulo;
  final IconData icone;
  final Future<void> Function()? onTap;
}

/// Tela dedicada de cada atalho abaixo da busca das Licoes,
/// ordem de Wesley em 2026-12-23 as 22:15: Desempenho, Favoritos,
/// Recentes e Em Alta abrem tela nova com titulo proprio e
/// voltar padrao, nunca folha. Conteudo so da funcao, busca
/// propria filtrando a lista, vazio honesto, indigo das Licoes
/// e texto sem negrito, regra 542.
class _TelaAtalhoLicoes extends StatefulWidget {
  const _TelaAtalhoLicoes({
    required this.atalho,
    required this.titulo,
    required this.icone,
    required this.carregar,
  });
  final String atalho;
  final String titulo;
  final IconData icone;
  final Future<(String, List<_ItemAtalhoLicoes>, String)> Function() carregar;
  @override
  State<_TelaAtalhoLicoes> createState() => _TelaAtalhoLicoesState();
}

class _TelaAtalhoLicoesState extends State<_TelaAtalhoLicoes> {
  late Future<(String, List<_ItemAtalhoLicoes>, String)> _futuro;
  final _buscaCtrl = TextEditingController();
  String _busca = '';
  List<_ItemAtalhoLicoes>? _itensMemoFonte;
  List<String> _itensBuscaMemo = const [];

  @override
  void initState() {
    super.initState();
    _futuro = widget.carregar();
  }

  @override
  void dispose() {
    _buscaCtrl.dispose();
    super.dispose();
  }

  String _normalizar(String texto) {
    var saida = texto.toLowerCase();
    const trocas = {
      'á': 'a',
      'à': 'a',
      'â': 'a',
      'ã': 'a',
      'é': 'e',
      'ê': 'e',
      'í': 'i',
      'ó': 'o',
      'ô': 'o',
      'õ': 'o',
      'ú': 'u',
      'ç': 'c',
    };
    trocas.forEach((de, para) => saida = saida.replaceAll(de, para));
    return saida.trim();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      key: Key('tela-atalho-licoes-${widget.atalho}'),
      backgroundColor: corFundo,
      appBar: AppBar(
        leadingWidth: larguraLeadingBotaoVoltarEstudos,
        leading: leadingBotaoVoltarEstudos(
          key: Key('licoes-atalho-voltar-${widget.atalho}'),
          onPressed: () => Navigator.maybePop(context),
        ),
        backgroundColor: corFundo,
        title: Row(
          children: [
            Icon(widget.icone, color: corLicoesClaraEstudos, size: 24),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                widget.titulo,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.w400,
                ),
              ),
            ),
          ],
        ),
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: FutureBuilder<(String, List<_ItemAtalhoLicoes>, String)>(
        future: _futuro,
        builder: (context, snap) {
          final dados = snap.data;
          if (dados == null) {
            return const Center(
              child: CircularProgressIndicator(color: corLicoesClaraEstudos),
            );
          }
          final (descricao, itens, vazio) = dados;
          final termo = _normalizar(_busca);
          // Fluidez 2026-12-30: texto de busca de cada item
          // normalizado uma vez, Favoritos sem teto nao
          // renormaliza a lista inteira a cada tecla, e a
          // lista monta so o visivel.
          if (!identical(_itensMemoFonte, itens)) {
            _itensMemoFonte = itens;
            _itensBuscaMemo = [
              for (final item in itens)
                _normalizar('${item.titulo} ${item.subtitulo}'),
            ];
          }
          final visiveis = termo.isEmpty
              ? itens
              : [
                  for (var i = 0; i < itens.length; i++)
                    if (_itensBuscaMemo[i].contains(termo)) itens[i],
                ];
          return ListView.builder(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 110),
            itemCount: visiveis.isEmpty ? 2 : visiveis.length + 1,
            itemBuilder: (context, indice) {
              if (indice == 0) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      descricao,
                      style: const TextStyle(
                        color: Color(0xFFB8BCC6),
                        fontSize: 13.5,
                        fontWeight: FontWeight.w400,
                        height: 1.45,
                      ),
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      key: Key('licoes-atalho-busca-${widget.atalho}'),
                      controller: _buscaCtrl,
                      onChanged: (v) => setState(() => _busca = v),
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w400,
                      ),
                      decoration: InputDecoration(
                        hintText: 'Buscar em ${widget.titulo}',
                        hintStyle: const TextStyle(color: Color(0xFF8E939F)),
                        prefixIcon: const Icon(
                          Icons.search,
                          color: Color(0xFF8E939F),
                        ),
                        suffixIcon: _busca.isEmpty
                            ? null
                            : IconButton(
                                tooltip: 'Limpar busca',
                                onPressed: () {
                                  _buscaCtrl.clear();
                                  setState(() => _busca = '');
                                },
                                icon: const Icon(
                                  Icons.clear,
                                  color: Colors.white70,
                                ),
                              ),
                        filled: true,
                        fillColor: const Color(0xFF0A0A0C),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(999),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],
                );
              }
              if (visiveis.isEmpty) {
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 28),
                  child: Text(
                    itens.isEmpty
                        ? vazio
                        : 'Nenhuma lição de ${widget.titulo} com esse nome.',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: Color(0xFFB8BCC6),
                      fontWeight: FontWeight.w400,
                      height: 1.45,
                    ),
                  ),
                );
              }
              final i = indice - 1;
              return Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Material(
                  color: corSuperficieLista,
                  borderRadius: BorderRadius.circular(16),
                  child: InkWell(
                    key: Key('licoes-atalho-item-${widget.atalho}-$i'),
                    borderRadius: BorderRadius.circular(16),
                    onTap: visiveis[i].onTap == null
                        ? null
                        : () async {
                            await visiveis[i].onTap!();
                            if (mounted) {
                              setState(() => _futuro = widget.carregar());
                            }
                          },
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Row(
                        children: [
                          Icon(
                            visiveis[i].icone,
                            color: corLicoesClaraEstudos,
                            size: 26,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  visiveis[i].titulo,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 15.5,
                                    fontWeight: FontWeight.w400,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  visiveis[i].subtitulo,
                                  style: const TextStyle(
                                    color: Color(0xFFB8BCC6),
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w400,
                                    height: 1.35,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (visiveis[i].onTap != null)
                            const Icon(
                              Icons.chevron_right,
                              color: Color(0xFF8E939F),
                              size: 20,
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}

/// Fundo brilho indigo transparente igual ao painel das
/// Licoes, regra 554: gradiente indigo translucido com luz
/// no canto, sem caixa cinza chapada.
BoxDecoration fundoBrilhoLicoes({double raio = 20}) => BoxDecoration(
  borderRadius: BorderRadius.circular(raio),
  gradient: LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      corLicoesEstudos.withValues(alpha: .55),
      const Color(0xFF1E1B4B).withValues(alpha: .72),
      corSuperficieLista.withValues(alpha: .82),
    ],
  ),
  border: Border.all(color: corLicoesClaraEstudos.withValues(alpha: .35)),
  boxShadow: [
    BoxShadow(
      color: corLicoesEstudos.withValues(alpha: .35),
      blurRadius: 24,
      offset: const Offset(0, 8),
    ),
  ],
);

// ignore: unused_element, regra 681 desafios escondidos, vivo por dentro
class _CartaoDesafioDiarioLicoes extends StatelessWidget {
  const _CartaoDesafioDiarioLicoes({
    required this.etapasHoje,
    required this.sequencia,
    required this.sequenciaDesafio,
    required this.hoje,
    required this.onContinuar,
    required this.onVerTodos,
  });
  final int etapasHoje;
  final int sequencia;
  final SequenciaDesafioEstudos sequenciaDesafio;
  final DateTime hoje;
  final VoidCallback onContinuar;
  final VoidCallback onVerTodos;
  static const meta = 6;
  @override
  Widget build(BuildContext context) {
    final feitas = etapasHoje.clamp(0, meta);
    final completo = feitas >= meta;
    if (completo) {
      return CarrosselDesafioDiarioEstudos(
        cor: corLicoesEstudos,
        hoje: hoje,
        alturaBase: 138,
        decorationVizinho: fundoBrilhoLicoes(raio: 20),
        child: Align(
          alignment: Alignment.center,
          child: CardDesafioFeitoCompactoEstudos(
            key: const Key('licoes-desafio-diario'),
            cor: corLicoesEstudos,
            pontos: feitas * 10 + 50,
            onVerTodos: onVerTodos,
            sequencia: sequenciaDesafio,
            chaveVerTodos: const Key('licoes-desafio-ver-todos'),
            decoration: fundoBrilhoLicoes(raio: 16),
          ),
        ),
      );
    }
    return CarrosselDesafioDiarioEstudos(
      cor: corLicoesEstudos,
      hoje: hoje,
      alturaBase: 238,
      decorationVizinho: fundoBrilhoLicoes(raio: 20),
      child: Container(
        key: const Key('licoes-desafio-diario'),
        decoration: fundoBrilhoLicoes(),
        child: LayoutBuilder(
          builder: (context, limites) {
            final compacto = limites.maxWidth < 360;
            return Padding(
              padding: EdgeInsets.all(compacto ? 11 : 14),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Column(
                    children: [
                      Text(
                        '${hoje.day}',
                        key: const Key('licoes-desafio-data-dia'),
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: compacto ? 34 : 38,
                          height: 1,
                          fontWeight: FontWeight.w400,
                        ),
                      ),
                      Text(
                        mesesLicoes[hoje.month - 1],
                        style: const TextStyle(
                          color: corLicoesClaraEstudos,
                          fontSize: 12,
                          fontWeight: FontWeight.w400,
                        ),
                      ),
                      Text(
                        semanasLicoes[hoje.weekday - 1],
                        style: const TextStyle(
                          color: Color(0xFFB8BCC6),
                          fontSize: 10.5,
                          fontWeight: FontWeight.w400,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: completo
                              ? const Color(0xFF14532D)
                              : const Color(0xFF7C2D12),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          completo ? 'Feito' : 'Pendente',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 11,
                            fontWeight: FontWeight.w400,
                          ),
                        ),
                      ),
                    ],
                  ),
                  SizedBox(width: compacto ? 9 : 13),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Icon(
                              Icons.flag_outlined,
                              color: corLicoesClaraEstudos,
                              size: 20,
                            ),
                            const SizedBox(width: 7),
                            const Expanded(
                              child: Text(
                                'Desafio diário',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 15.5,
                                  fontWeight: FontWeight.w400,
                                ),
                              ),
                            ),
                            _EstrelasLicoes(estrelasLicoes(feitas / meta)),
                          ],
                        ),
                        const SizedBox(height: 5),
                        Text(
                          completo
                              ? 'Meta de hoje cumprida. Sequência de $sequencia ${sequencia == 1 ? 'dia' : 'dias'}.'
                              : 'Meta de hoje: fazer $meta etapas de uma lição. Você fez $feitas de $meta.',
                          style: const TextStyle(
                            color: Color(0xFFD6DAE6),
                            fontSize: 13.5,
                            height: 1.28,
                            fontWeight: FontWeight.w400,
                          ),
                        ),
                        const SizedBox(height: 6),
                        _BarraProgressoLicao(
                          compacta: true,
                          percentual: (feitas * 100 / meta).round(),
                          rotulo: '$feitas de $meta etapas hoje',
                        ),
                        const SizedBox(height: 7),
                        FaixaSequenciaDesafioEstudos(
                          sequencia: sequenciaDesafio,
                        ),
                        const SizedBox(height: 8),
                        // Regra 564: Continuar e Ver todos na mesma
                        // linha, Continuar grande com reflexo e a
                        // maior parte da largura, Ver todos os
                        // desafios compacto so texto ao lado.
                        Row(
                          children: [
                            Expanded(
                              flex: 3,
                              child: BotaoDesafioReflexoEstudos(
                                alturaMinima: 44,
                                chaveBotao: const Key(
                                  'licoes-desafio-continuar',
                                ),
                                rotulo: feitas == 0
                                    ? 'Fazer desafio'
                                    : 'Continuar desafio',
                                fundo: corLicoesEstudos,
                                texto: Colors.white,
                                onPressed: onContinuar,
                              ),
                            ),
                            const SizedBox(width: 4),
                            Semantics(
                              label: 'Ver todos os desafios',
                              button: true,
                              child: TextButton(
                                key: const Key('licoes-desafio-ver-todos'),
                                onPressed: onVerTodos,
                                style: TextButton.styleFrom(
                                  foregroundColor: corLicoesClaraEstudos,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                  ),
                                  minimumSize: const Size(0, 44),
                                  tapTargetSize:
                                      MaterialTapTargetSize.shrinkWrap,
                                ),
                                child: const Text('Ver todos'),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

/// Tela dedicada de todos os desafios, regra 554: calendario
/// do mes, feitos e pendentes, pontuacao total e por dia da
/// atividade real da conta. Pontos: 10 por etapa e 50 por
/// licao concluida no dia.
class _TelaDesafiosLicoes extends StatelessWidget {
  const _TelaDesafiosLicoes({
    required this.atividade,
    required this.hoje,
    required this.etapasHoje,
    required this.sequencia,
    required this.onContinuar,
  });
  final List<AtividadeDiaLicoes> atividade;
  final DateTime hoje;
  final int etapasHoje;
  final int sequencia;
  final VoidCallback onContinuar;
  @override
  Widget build(BuildContext context) {
    final ordenada = [...atividade]..sort((a, b) => b.dia.compareTo(a.dia));
    final pontosTotal = ordenada.fold(0, (s, a) => s + a.pontos);
    final feitos = ordenada.where((a) => a.desafioFeito).length;
    final porDia = {
      for (final a in ordenada) DateTime(a.dia.year, a.dia.month, a.dia.day): a,
    };
    final primeiro = DateTime(hoje.year, hoje.month, 1);
    final diasMes = DateTime(hoje.year, hoje.month + 1, 0).day;
    final vazios = primeiro.weekday - 1;
    return Scaffold(
      key: const Key('tela-desafios-licoes'),
      backgroundColor: corFundo,
      appBar: AppBar(
        leadingWidth: larguraLeadingBotaoVoltarEstudos,
        leading: leadingBotaoVoltarEstudos(
          key: const Key('licoes-desafios-voltar'),
          onPressed: () => Navigator.maybePop(context),
        ),
        backgroundColor: corFundo,
        title: const Text(
          'Todos os desafios',
          style: TextStyle(
            color: Colors.white,
            fontSize: 18,
            fontWeight: FontWeight.w400,
          ),
        ),
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 110),
        children: [
          Container(
            decoration: fundoBrilhoLicoes(),
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '$pontosTotal pontos',
                  key: const Key('licoes-desafios-pontos'),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 26,
                    fontWeight: FontWeight.w400,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  '$feitos desafios feitos · sequência de $sequencia ${sequencia == 1 ? 'dia' : 'dias'} · hoje $etapasHoje de 6 etapas${etapasHoje >= 6 ? ', feito' : ', pendente'}',
                  style: const TextStyle(
                    color: Color(0xFFD6DAE6),
                    height: 1.4,
                    fontWeight: FontWeight.w400,
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Pontuação: 10 pontos por etapa e 50 por lição concluída no dia.',
                  style: TextStyle(
                    color: Color(0xFFB8BCC6),
                    fontSize: 12.5,
                    fontWeight: FontWeight.w400,
                  ),
                ),
                const SizedBox(height: 12),
                FilledButton.icon(
                  key: const Key('licoes-desafios-continuar'),
                  style: FilledButton.styleFrom(
                    backgroundColor: corLicoesEstudos,
                    foregroundColor: Colors.white,
                  ),
                  onPressed: onContinuar,
                  icon: const Icon(Icons.play_arrow),
                  label: const Text('Continuar desafio de hoje'),
                ),
              ],
            ),
          ),
          _TituloSecaoLicoes('${mesesLicoes[hoje.month - 1]} de ${hoje.year}'),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 7,
              mainAxisSpacing: 8,
              crossAxisSpacing: 8,
            ),
            itemCount: vazios + diasMes,
            itemBuilder: (_, i) {
              if (i < vazios) return const SizedBox.shrink();
              final dia = i - vazios + 1;
              final data = DateTime(hoje.year, hoje.month, dia);
              final a = porDia[data];
              final ehHoje = dia == hoje.day;
              final feito = a?.desafioFeito == true;
              return Container(
                key: Key('licoes-desafio-dia-$dia'),
                decoration: BoxDecoration(
                  color: feito
                      ? corLicoesEstudos.withValues(alpha: .65)
                      : corSuperficieLista,
                  borderRadius: BorderRadius.circular(12),
                  border: ehHoje
                      ? Border.all(color: corLicoesClaraEstudos, width: 2)
                      : null,
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      '$dia',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                    if (a != null)
                      Text(
                        '${a.pontos} pts',
                        style: const TextStyle(
                          color: Color(0xFFD6DAE6),
                          fontSize: 9,
                          fontWeight: FontWeight.w400,
                        ),
                      ),
                  ],
                ),
              );
            },
          ),
          const _TituloSecaoLicoes('Dias registrados'),
          if (ordenada.isEmpty)
            const _TextoVazioLicoes(
              'Nenhum desafio registrado ainda. Faça as 6 etapas de hoje para pontuar.',
            )
          else
            for (final a in ordenada) ...[
              Material(
                color: corSuperficieLista,
                borderRadius: BorderRadius.circular(16),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Row(
                    children: [
                      Icon(
                        a.desafioFeito
                            ? Icons.check_circle
                            : Icons.flag_outlined,
                        color: corLicoesClaraEstudos,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${a.dia.day} de ${mesesLicoes[a.dia.month - 1]} de ${a.dia.year}',
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w400,
                              ),
                            ),
                            Text(
                              '${a.etapas} etapas · ${a.licoesConcluidas} lições concluídas · ${a.desafioFeito ? 'desafio feito' : 'meta não fechada'}',
                              style: const TextStyle(
                                color: Color(0xFFB8BCC6),
                                fontSize: 12.5,
                                fontWeight: FontWeight.w400,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Text(
                        '${a.pontos} pts',
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w400,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 10),
            ],
        ],
      ),
    );
  }
}

class _TituloSecaoLicoes extends StatelessWidget {
  const _TituloSecaoLicoes(this.texto);
  final String texto;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(2, 22, 2, 12),
    child: Text(
      texto.toUpperCase(),
      style: const TextStyle(
        color: Colors.white,
        fontSize: 15,
        fontWeight: FontWeight.w400,
        letterSpacing: .6,
      ),
    ),
  );
}

class _TextoVazioLicoes extends StatelessWidget {
  const _TextoVazioLicoes(this.texto);
  final String texto;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 24),
    child: Text(
      texto,
      textAlign: TextAlign.center,
      style: const TextStyle(color: corMutedTexto, height: 1.45),
    ),
  );
}

class _BarraProgressoLicao extends StatelessWidget {
  const _BarraProgressoLicao({
    required this.percentual,
    required this.rotulo,
    this.compacta = false,
  });
  final int percentual;
  final String rotulo;
  final bool compacta;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        rotulo,
        style: TextStyle(
          color: Colors.white,
          fontSize: compacta ? 13 : null,
          fontWeight: FontWeight.w400,
        ),
      ),
      SizedBox(height: compacta ? 5 : 8),
      LinearProgressIndicator(
        value: percentual.clamp(0, 100) / 100,
        minHeight: compacta ? 6 : 8,
        borderRadius: BorderRadius.circular(99),
        backgroundColor: const Color(0xFF34373E),
        color: corLicoesClaraEstudos,
      ),
    ],
  );
}

class _LinhaTrilha extends StatelessWidget {
  const _LinhaTrilha({
    required this.trilha,
    required this.concluidas,
    required this.onTap,
    this.posicao,
    this.compacta = false,
  });
  final TrilhaLicoes trilha;
  final int concluidas;
  final VoidCallback onTap;
  final int? posicao;

  /// Linha menor de altura, regra 580, lista Leis mais cobradas.
  final bool compacta;
  @override
  Widget build(BuildContext context) {
    final percentual = trilha.total == 0
        ? 0
        : (concluidas * 100 / trilha.total).round();
    return Material(
      color: corSuperficieLista,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        key: Key('licoes-trilha-linha-${trilha.slug}'),
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: compacta
              ? const EdgeInsets.symmetric(horizontal: 14, vertical: 10)
              : const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    trilha.ehSumula
                        ? Icons.balance_outlined
                        : Icons.menu_book_outlined,
                    size: compacta ? 22 : null,
                    color: corLicoesClaraEstudos,
                  ),
                  const SizedBox(width: 12),
                  if (posicao != null) ...[
                    Text(
                      '$posicao',
                      style: const TextStyle(
                        color: corLicoesClaraEstudos,
                        fontSize: 15.5,
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                    const SizedBox(width: 12),
                  ],
                  Expanded(
                    child: Text(
                      nomeCompletoLeiEstudos(trilha.slug, trilha.nome),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 15.5,
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                  ),
                  const Icon(Icons.chevron_right, color: Color(0xFF9E9E9E)),
                ],
              ),
              SizedBox(height: compacta ? 5 : 8),
              _BarraProgressoLicao(
                compacta: compacta,
                percentual: percentual,
                rotulo:
                    '${trilha.total} lições · $concluidas concluídas · $percentual%',
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Card do capitulo na trilha, regra 576: nome real do
/// capitulo, faixa de artigos do tal ao tal, contagem,
/// estrelas e progresso, tocar abre os artigos do capitulo.
/// Card do artigo na trilha, regra 568 e 574: todos do mesmo
/// tamanho na mesma tela, altura responsiva que cresce com a
/// fonte ampliada e em tela estreita para o titulo do artigo
/// quebrar de linha completo sem cortar, mesma largura em
/// zigzag esquerda e direita, artigo em destaque, estrelas,
/// porcentagem e progresso, sem texto de quantidade.
class _CartaoArtigoTrilhaLicoes extends StatelessWidget {
  const _CartaoArtigoTrilhaLicoes({
    required this.licao,
    required this.esquerda,
    required this.trancado,
    required this.onTap,
    this.progresso,
  });
  final LicaoCatalogo licao;
  final ProgressoLicao? progresso;
  final bool esquerda;
  final bool trancado;
  final VoidCallback onTap;

  /// Altura unica de todos os cards da tela, regra 574: base
  /// com respiro para titulo em duas linhas, tres em tela
  /// estreita, multiplicada pela escala da fonte.
  static double alturaCard(BuildContext context) {
    final escala = MediaQuery.textScalerOf(context).scale(1).clamp(1.0, 1.6);
    final estreita = MediaQuery.sizeOf(context).width < 380;
    return (estreita ? 132.0 : 116.0) * escala;
  }

  @override
  Widget build(BuildContext context) {
    final p = progresso ?? ProgressoLicao(chave: licao.chave);
    final largura = MediaQuery.sizeOf(context).width;
    final larguraCard = (largura - 40) * .84;
    final linhasTitulo = largura < 380 ? 3 : 2;
    return Align(
      alignment: esquerda ? Alignment.centerLeft : Alignment.centerRight,
      child: Container(
        width: larguraCard,
        height: alturaCard(context),
        margin: const EdgeInsets.only(bottom: 10),
        child: Material(
          color: corSuperficieLista,
          borderRadius: BorderRadius.circular(16),
          child: InkWell(
            key: Key('licoes-linha-${licao.chave}'),
            borderRadius: BorderRadius.circular(16),
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        p.concluida
                            ? Icons.check_circle
                            : trancado
                            ? Icons.lock_outline
                            : Icons.school_outlined,
                        color: corLicoesClaraEstudos,
                        size: 20,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          licao.titulo,
                          maxLines: 2,
                          softWrap: true,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 15,
                            fontWeight: FontWeight.w400,
                          ),
                        ),
                      ),
                      _EstrelasLicoes(estrelasLicoes(p.percentual / 100)),
                      if (p.favorito)
                        const Icon(
                          Icons.bookmark,
                          color: corLicoesClaraEstudos,
                          size: 18,
                        ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Expanded(
                    child: Text(
                      licao.subtitulo,
                      maxLines: linhasTitulo,
                      softWrap: true,
                      style: const TextStyle(
                        color: Color(0xFFB8BCC6),
                        fontSize: 12.5,
                        height: 1.3,
                      ),
                    ),
                  ),
                  _BarraProgressoLicao(
                    percentual: p.percentual,
                    rotulo: '${p.percentual}%',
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

class _LinhaLicao extends StatelessWidget {
  const _LinhaLicao({
    required this.licao,
    required this.onTap,
    this.progresso,
    this.mostrarTrilha = false,
  });
  final LicaoCatalogo licao;
  final ProgressoLicao? progresso;
  final bool mostrarTrilha;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    final p = progresso ?? ProgressoLicao(chave: licao.chave);
    return Material(
      color: corSuperficieLista,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        key: Key('licoes-linha-${licao.chave}'),
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    p.concluida ? Icons.check_circle : Icons.school_outlined,
                    color: corLicoesClaraEstudos,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          mostrarTrilha
                              ? '${licao.trilhaNome} · ${licao.titulo}'
                              : licao.titulo,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w400,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          licao.subtitulo,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Color(0xFFB8BCC6),
                            fontSize: 12.5,
                            height: 1.35,
                          ),
                        ),
                      ],
                    ),
                  ),
                  _EstrelasLicoes(estrelasLicoes(p.percentual / 100)),
                  if (p.favorito)
                    const Icon(
                      Icons.bookmark,
                      color: corLicoesClaraEstudos,
                      size: 20,
                    ),
                  const Icon(Icons.chevron_right, color: Color(0xFF9E9E9E)),
                ],
              ),
              const SizedBox(height: 10),
              _BarraProgressoLicao(
                percentual: p.percentual,
                rotulo:
                    '${p.etapasFeitas.length} de 6 etapas · ${p.percentual}%${licao.publicada ? '' : ' · conteúdo em produção'}',
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Tela de Desempenho das Licoes, regra 561, com busca propria
/// filtrando as barras por trilha.
class _TelaDesempenhoLicoes extends StatefulWidget {
  const _TelaDesempenhoLicoes({
    required this.pct,
    required this.resumo,
    required this.metricas,
    required this.evolucao,
    required this.barras,
    required this.concluidas,
    required this.emAndamento,
    required this.etapasHoje,
  });
  final int pct;
  final String resumo;
  final List<MetricaDesempenhoEstudos> metricas;
  final List<int> evolucao;
  final List<BarraDesempenhoEstudos> barras;
  final int concluidas;
  final int emAndamento;
  final int etapasHoje;
  @override
  State<_TelaDesempenhoLicoes> createState() => _TelaDesempenhoLicoesState();
}

class _TelaDesempenhoLicoesState extends State<_TelaDesempenhoLicoes> {
  final _buscaCtrl = TextEditingController();
  String _busca = '';
  @override
  void dispose() {
    _buscaCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final termo = _busca.toLowerCase().trim();
    final barras = termo.isEmpty
        ? widget.barras
        : widget.barras
              .where((b) => b.rotulo.toLowerCase().contains(termo))
              .toList();
    return Scaffold(
      key: const Key('tela-atalho-licoes-desempenho'),
      backgroundColor: corFundo,
      appBar: AppBar(
        leadingWidth: larguraLeadingBotaoVoltarEstudos,
        leading: leadingBotaoVoltarEstudos(
          key: const Key('licoes-atalho-voltar-desempenho'),
          onPressed: () => Navigator.maybePop(context),
        ),
        backgroundColor: corFundo,
        title: const Row(
          children: [
            Icon(
              Icons.bar_chart_outlined,
              color: corLicoesClaraEstudos,
              size: 24,
            ),
            SizedBox(width: 10),
            Expanded(
              child: Text(
                'Desempenho',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.w400,
                ),
              ),
            ),
          ],
        ),
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 110),
        children: [
          const Text(
            'Seu progresso nas lições, salvo na sua conta.',
            style: TextStyle(
              color: Color(0xFFB8BCC6),
              fontSize: 13.5,
              fontWeight: FontWeight.w400,
              height: 1.45,
            ),
          ),
          const SizedBox(height: 16),
          TextField(
            key: const Key('licoes-atalho-busca-desempenho'),
            controller: _buscaCtrl,
            onChanged: (v) => setState(() => _busca = v),
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w400,
            ),
            decoration: InputDecoration(
              hintText: 'Buscar trilha ou lei',
              hintStyle: const TextStyle(color: Color(0xFF8E939F)),
              prefixIcon: const Icon(Icons.search, color: Color(0xFF8E939F)),
              filled: true,
              fillColor: const Color(0xFF0A0A0C),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(999),
                borderSide: BorderSide.none,
              ),
            ),
          ),
          const SizedBox(height: 16),
          DesempenhoGraficosEstudos(
            cor: corLicoesEstudos,
            pct: widget.pct,
            resumo: widget.resumo,
            metricas: widget.metricas,
            evolucao: widget.evolucao,
            rotuloEvolucao: 'Etapas por dia',
            tituloBarras: 'Por trilha, do maior progresso ao menor',
            barras: barras,
            vazioBarras: widget.barras.isEmpty
                ? 'Nenhuma trilha carregada ainda.'
                : 'Nenhuma trilha encontrada para essa busca.',
            certoRotulo: 'Concluídas',
            certo: widget.concluidas,
            erradoRotulo: 'Em andamento',
            errado: widget.emAndamento,
          ),
        ],
      ),
    );
  }
}
