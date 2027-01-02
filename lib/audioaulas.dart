// Audioaulas, acervo completo convertido do Vacatio real.
//
// Fontes auditadas em ~/workspace/VACATIO-APP-audit:
// pages/AudioAulas.tsx, hooks/useAudioaulas.tsx,
// components/audioaulas/home/AudioaulasHero.tsx,
// components/audio/AudioAppBottomNav.tsx, lib/audioaulasHelper.ts,
// lib/audioaulasProgresso.ts e data/audioaulasAcervo.ts.
// O acervo embutido real, AUDIOAULAS_ACERVO_INICIAL, tem 2.234 aulas,
// todas com url_audio no R2. Ele foi convertido sem inventar aula para
// assets/audioaulas/catalogo.json, junto das 22 capas de area e dos
// 6 cenarios do hero reais. Para a build enxergar esses arquivos, o
// pubspec precisa da linha assets/audioaulas/, que nao foi editada
// nesta tarefa por ordem expressa. Sem ela a tela mostra o erro
// honesto de catalogo nao carregado, com tentar de novo.
//
// Player: usa o player existente, FaixaAudioVacatio e
// abrirPlayerAudioVacatio de player_audio.dart. A fila fica nesta
// tela e no mini player, porque o player existente toca uma faixa
// por vez e nao devolve posicao nem fim da faixa. Por isso o
// progresso fino nao e fingido: abrir registra recente, e concluir
// e marcacao local explicita, no mesmo espirito do aa_progresso_v1
// do real, que considera concluida a partir de 95 por cento.
import 'dart:async';
import 'tema_estudos.dart' show BotaoVoltarEstudos;
import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:shared_preferences/shared_preferences.dart';

import 'design_vacatio.dart'
    show
        BuscaListaAudioEstudos,
        EsqueletoListaAudioEstudos,
        ItemFolhaAtalhoAprendaAudio,
        ItemListaAudioEstudos,
        PainelAprendaAudioEstudos,
        ProgressoListaAudioEstudos,
        TituloSecaoAudioEstudos,
        acoesPadraoAudioEstudos,
        voltarEstudos;
import 'estrutura_progresso.dart';
import 'player_global.dart'
    show OcultarMiniplayerEnquantoRotaAtualEstudos, PlayerGlobalVacatio;
import 'json_lotes.dart';
import 'metricas_supabase.dart';
import 'offline_downloads.dart';
import 'player_audio.dart';
import 'r2_compartilhado.dart';
import 'rolagem_fluida.dart'
    show
        AcoesFlutuantesVoltarPesquisarEstudos,
        BotaoVoltarTopoEstudos,
        cacheCarrosselEstudos,
        fisicaCarrosselEstudos;

// Mesmas cores roxas de Mapas Mentais, ordem de Mason em
// 2026-12-19: capa, botoes, chips e progresso na mesma paleta.
const corAudioaulasVacatio = Color(0xFFFF7A00);
const corAudioaulasClaraVacatio = Color(0xFFFFB300);
const _fundo = Color(0xFF181819);
const _card = Color(0xFF2E3036);
const _muted = Color(0xFFA1A1AA);
// Layout no padrao unico de audio a partir das Pilulas,
// ordem de Wesley em 2026-12-24: painel, atalhos, titulos
// de secao, busca, progresso e item dos componentes comuns,
// sem menu de rodape proprio.
const _ambarAudio = Color(0xFFFDE68A);
const caminhoCatalogoAudioaulas = 'assets/audioaulas/catalogo.ndjson';

/// Chunk de lista das Audioaulas, refatoracao de peso de Mason em
/// 2026-12-19: lista longa nasce e cresce de 20 em 20, nunca de 60
/// em 60, para o scroll nao montar nem pintar card demais de uma
/// vez no celular.
const tamanhoChunkAudioaulas = 20;

/// Normaliza busca igual ao normalizar do audioaulasHelper.ts real:
/// minusculas, sem acento, espacos aparados.
String normalizarAudio(String texto) {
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
    'º': '',
    '°': '',
  };
  var saida = texto.toLowerCase();
  mapa.forEach((k, v) => saida = saida.replaceAll(k, v));
  return saida.trim();
}

/// 2234 vira 2.234, como o toLocaleString pt-BR do hero real.
String formatarNumeroVacatio(int valor) {
  final digitos = valor.abs().toString();
  final partes = <String>[];
  for (var i = digitos.length; i > 0; i -= 3) {
    partes.insert(0, digitos.substring(i - 3 < 0 ? 0 : i - 3, i));
  }
  return '${valor < 0 ? '-' : ''}${partes.join('.')}';
}

String _txt(Object? v) => v?.toString().trim() ?? '';

/// Uma aula do acervo, mesmos campos de AulaAudio do real.
class AulaAudioVacatio {
  const AulaAudioVacatio({
    required this.id,
    required this.area,
    required this.tema,
    required this.sequencia,
    required this.titulo,
    required this.descricao,
    required this.urlAudio,
    this.imagem = '',
    this.tag = '',
    this.transcricao = '',
  });

  final int id;
  final String area;
  final String tema;
  final int sequencia;
  final String titulo;
  final String descricao;
  final String urlAudio;
  final String imagem;
  final String tag;

  /// Transcricao da narracao, regra 701: vem da chave
  /// transcricao do catalogo quando existir. Hoje o catalogo
  /// embutido nao traz a chave em nenhuma das 2.234 aulas,
  /// entao fica vazia sem inventar texto e a folha do player
  /// mostra o estado honesto. Quando a producao subir o
  /// texto, ele aparece sem mexer na tela.
  final String transcricao;

  /// Mesma chave do audioIdOf do real.
  String get chave => 'audioaula-$id';

  factory AulaAudioVacatio.fromJson(Map<String, dynamic> j) => AulaAudioVacatio(
        id: (j['id'] as num?)?.toInt() ?? 0,
        area: _txt(j['area']).isEmpty ? 'Geral' : _txt(j['area']),
        tema: _txt(j['tema']),
        sequencia: (j['sequencia'] as num?)?.toInt() ?? 0,
        titulo: _txt(j['titulo']),
        descricao: _txt(j['descricao']),
        urlAudio: normalizarUrlR2Compartilhado(_txt(j['url_audio'])),
        imagem: normalizarUrlR2Compartilhado(_txt(j['imagem_miniatura'])),
        tag: _txt(j['tag']),
        transcricao: _txt(j['transcricao']),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'area': area,
        'tema': tema,
        'sequencia': sequencia,
        'titulo': titulo,
        'descricao': descricao,
        'url_audio': urlAudio,
        'imagem_miniatura': imagem,
        'tag': tag,
        'transcricao': transcricao,
      };

  FaixaAudioVacatio faixa({Color cor = corAudioaulasVacatio, String? url}) =>
      FaixaAudioVacatio(
        id: chave,
        titulo: titulo,
        subtitulo: 'Audioaulas · $area${tema.isEmpty ? '' : ' · $tema'}',
        url: url ?? urlAudio,
        cor: cor,
        icone: Icons.headphones,
        capaUrl: imagem.isEmpty ? null : imagem,
        transcricaoTexto: transcricao.isEmpty ? null : transcricao,
        // Regra 702: transcricao visivel em padrao perfeito,
        // chavinha nasce ligada nas audioaulas de Materias.
        transcricaoLigadaInicial: true,
      );
}

/// Area do catalogo: nome, descricao e capa das 27 areas
/// conhecidas servem de metadado. Disponibilidade nao nasce
/// desta lista: area so aparece na tela com aula de verdade no
/// catalogo carregado. O banco nao tem tabela nem RPC desta
/// frente de audioaulas tematicas por area, a fonte carregada
/// e o catalogo asset de 2.234 aulas, entao area zerada nele
/// nao vira Em breve falso, ela simplesmente nao lista.
class AreaAudioaulasVacatio {
  const AreaAudioaulasVacatio(this.nome, this.descricao, this.capa,
      {this.total = 0});
  final String nome;
  final String descricao;
  final String capa;
  final int total;

  AreaAudioaulasVacatio comTotal(int valor) =>
      AreaAudioaulasVacatio(nome, descricao, capa, total: valor);
}

const catalogoAreasAudioaulas = <AreaAudioaulasVacatio>[
  AreaAudioaulasVacatio('Direito Penal', 'Crimes, penas e tipicidade penal',
      'assets/audioaulas/01-direito-penal.webp'),
  AreaAudioaulasVacatio(
      'Direito Constitucional',
      'Direitos fundamentais e organização do Estado',
      'assets/audioaulas/02-direito-constitucional.webp'),
  AreaAudioaulasVacatio(
      'Teoria e Filosofia do Direito',
      'Filosofia, hermenêutica e teoria da norma',
      'assets/audioaulas/03-teoria-e-filosofia-do-direito.webp'),
  AreaAudioaulasVacatio(
      'Direito Civil',
      'Pessoas, obrigações, contratos e coisas',
      'assets/audioaulas/21-direito-civil.webp'),
  AreaAudioaulasVacatio(
      'Direito Administrativo',
      'Regime jurídico público e atos administrativos',
      'assets/audioaulas/17-direito-administrativo.webp'),
  AreaAudioaulasVacatio(
      'Direito Tributário',
      'Sistema tributário, impostos e execuções',
      'assets/audioaulas/20-direito-tributario.webp'),
  AreaAudioaulasVacatio(
      'Direito do Trabalho',
      'CLT, relações laborais e súmulas do TST',
      'assets/audioaulas/09-direito-do-trabalho.webp'),
  AreaAudioaulasVacatio(
      'Direito Processual Civil',
      'Novo CPC, recursos e tutelas',
      'assets/audioaulas/22-direito-processual-civil.webp'),
  AreaAudioaulasVacatio(
      'Direito Processual Penal',
      'Inquérito, provas, ação e prisões processuais',
      'assets/audioaulas/14-direito-processual-penal.webp'),
  AreaAudioaulasVacatio(
      'Direito Processual do Trabalho',
      'Rito trabalhista, recursos e execução',
      'assets/audioaulas/16-direito-processual-do-trabalho.webp'),
  AreaAudioaulasVacatio(
      'Direito Empresarial',
      'Sociedades, títulos de crédito e falência',
      'assets/audioaulas/12-direito-empresarial.webp'),
  AreaAudioaulasVacatio(
      'Direito Previdenciário',
      'Benefícios, custeio e RGPS/RPPS',
      'assets/audioaulas/11-direito-previdenciario.webp'),
  AreaAudioaulasVacatio(
      'Direito Financeiro',
      'Orçamento público, LRF e dívida ativa',
      'assets/audioaulas/15-direito-financeiro.webp'),
  AreaAudioaulasVacatio(
      'Direito Ambiental',
      'Proteção ecológica, licenciamento e crimes',
      'assets/audioaulas/04-direito-ambiental.webp'),
  AreaAudioaulasVacatio(
      'Direito Urbanístico',
      'Estatuto da Cidade, zoneamento e ordenamento',
      'assets/audioaulas/05-direito-urbanistico.webp'),
  AreaAudioaulasVacatio(
      'Direitos Humanos',
      'Pactos internacionais, tratados e garantias',
      'assets/audioaulas/18-direitos-humanos.webp'),
  AreaAudioaulasVacatio(
      'Lei Penal Especial',
      'Drogas, armas, Maria da Penha e lavagem',
      'assets/audioaulas/19-lei-penal-especial.webp'),
  AreaAudioaulasVacatio(
      'Direito Internacional Privado',
      'LINDB, cooperação internacional e tratados',
      'assets/audioaulas/07-direito-internacional-privado.webp'),
  AreaAudioaulasVacatio(
      'Direito Desportivo',
      'Justiça desportiva, Lei Geral e atletas',
      'assets/audioaulas/08-direito-desportivo.webp'),
  AreaAudioaulasVacatio(
      'Políticas Públicas',
      'Gestão estatal, programas e controle social',
      'assets/audioaulas/13-politicas-publicas.webp'),
  AreaAudioaulasVacatio(
      'Português',
      'Língua portuguesa aplicada e redação jurídica',
      'assets/audioaulas/10-portugues.webp'),
  AreaAudioaulasVacatio('Direito do Consumidor',
      'CDC, práticas abusivas e responsabilidade', ''),
  AreaAudioaulasVacatio(
      'Direito Eleitoral', 'Eleições, partidos e propaganda', ''),
  AreaAudioaulasVacatio('Criança e Adolescente',
      'ECA, proteção integral e medidas socioeducativas', ''),
  AreaAudioaulasVacatio(
      'Direito Militar', 'Justiça militar, crimes e disciplina', ''),
  AreaAudioaulasVacatio('Direito Internacional',
      'Tratados, organizações e relações entre Estados', ''),
  AreaAudioaulasVacatio(
      'Formação Complementar',
      'Soft skills, oratória e prática forense',
      'assets/audioaulas/06-formacao-complementar.webp'),
];

/// Capa da area, mesma ordem de prioridade do CAPAS_MAPPING real,
/// mais especifico primeiro.
String capaDaAreaAudioaulas(String area) {
  final a = normalizarAudio(area);
  String capa(String nome) =>
      catalogoAreasAudioaulas.firstWhere((e) => e.nome == nome).capa;
  if (a.contains('processual penal') || a.contains('processo penal')) {
    return capa('Direito Processual Penal');
  }
  if (a.contains('processual civil') || a.contains('processo civil')) {
    return capa('Direito Processual Civil');
  }
  if (a.contains('processual do trabalho') ||
      a.contains('processo do trabalho')) {
    return capa('Direito Processual do Trabalho');
  }
  if (a.contains('penal especial')) return capa('Lei Penal Especial');
  if (a.contains('internacional')) {
    return capa('Direito Internacional Privado');
  }
  if (a.contains('humanos')) return capa('Direitos Humanos');
  if (a.contains('previdenci')) return capa('Direito Previdenciário');
  if (a.contains('urban')) return capa('Direito Urbanístico');
  if (a.contains('ambient')) return capa('Direito Ambiental');
  if (a.contains('tribut')) return capa('Direito Tributário');
  if (a.contains('financeir')) return capa('Direito Financeiro');
  if (a.contains('administrativ')) return capa('Direito Administrativo');
  if (a.contains('empresari') || a.contains('comercial')) {
    return capa('Direito Empresarial');
  }
  if (a.contains('politicas publicas')) return capa('Políticas Públicas');
  if (a.contains('desportiv')) return capa('Direito Desportivo');
  if (a.contains('formacao complementar')) {
    return capa('Formação Complementar');
  }
  if (a.contains('portugues')) return capa('Português');
  if (a.contains('filosofia')) return capa('Teoria e Filosofia do Direito');
  if (a.contains('trabalh')) return capa('Direito do Trabalho');
  if (a.contains('constitu')) return capa('Direito Constitucional');
  if (a.contains('penal') || a.contains('crime')) {
    return capa('Direito Penal');
  }
  if (a.contains('civil')) return capa('Direito Civil');
  return capa('Direito Penal');
}

/// Nome canonico da area no catalogo de 27, com as equivalencias do
/// useAudioaulas real, Filosofia do Direito cai em Teoria e Filosofia.
String areaCanonicaAudioaulas(String area) {
  final a = normalizarAudio(area);
  for (final item in catalogoAreasAudioaulas) {
    if (normalizarAudio(item.nome) == a) return item.nome;
  }
  if (a.contains('filosofia')) return 'Teoria e Filosofia do Direito';
  if (a.contains('processual civil') || a.contains('processo civil')) {
    return 'Direito Processual Civil';
  }
  if (a.contains('processual penal') || a.contains('processo penal')) {
    return 'Direito Processual Penal';
  }
  if (a.contains('processual do trabalho') ||
      a.contains('processo do trabalho')) {
    return 'Direito Processual do Trabalho';
  }
  return area;
}

/// Cache calculado uma vez por catalogo. Antes, areas, emAlta,
/// busca e porChave recalculavam sobre as 2.234 aulas a cada build
/// e a cada item montado no scroll, normalizando texto de novo e
/// travando a rolagem. Expando preserva o construtor const.
class _CacheCatalogoAudioaulas {
  _CacheCatalogoAudioaulas(this.aulas);
  final List<AulaAudioVacatio> aulas;
  List<AreaAudioaulasVacatio>? areas;
  List<AulaAudioVacatio>? emAlta;
  List<AulaAudioVacatio>? maisOuvidas;
  Map<String, AulaAudioVacatio>? porChave;
  List<String>? indiceBusca;
  final Map<String, List<AulaAudioVacatio>> daArea = {};
  final Map<String, List<MapEntry<String, List<AulaAudioVacatio>>>> temas = {};
}

/// Acervo carregado, com as listas que a pagina real computa.
class CatalogoAudioaulasVacatio {
  const CatalogoAudioaulasVacatio(this.aulas);
  final List<AulaAudioVacatio> aulas;

  static final _caches = Expando<_CacheCatalogoAudioaulas>();
  _CacheCatalogoAudioaulas get _cache =>
      _caches[this] ??= _CacheCatalogoAudioaulas(aulas);

  int get total => aulas.length;

  /// Areas com aula no dado carregado, da maior para a menor.
  /// Area conhecida sem aula no catalogo nao entra, sem Em
  /// breve falso. Area nova no dado entra mesmo fora da lista
  /// de metadados, com capa pela regra da area.
  List<AreaAudioaulasVacatio> get areas =>
      _cache.areas ??= _calcularAreas();

  List<AreaAudioaulasVacatio> _calcularAreas() {
    final contagem = <String, int>{};
    for (final aula in aulas) {
      final nome = areaCanonicaAudioaulas(aula.area);
      contagem[nome] = (contagem[nome] ?? 0) + 1;
    }
    final lista = [
      for (final a in catalogoAreasAudioaulas)
        if ((contagem[a.nome] ?? 0) > 0) a.comTotal(contagem[a.nome]!),
      for (final nome in contagem.keys
          .where((n) => !catalogoAreasAudioaulas.any((a) => a.nome == n)))
        AreaAudioaulasVacatio(nome, '', capaDaAreaAudioaulas(nome),
            total: contagem[nome] ?? 0),
    ];
    lista.sort((a, b) {
      if (b.total != a.total) return b.total.compareTo(a.total);
      return a.nome.compareTo(b.nome);
    });
    return lista;
  }

  List<AulaAudioVacatio> daArea(String area) {
    final alvo = areaCanonicaAudioaulas(area);
    return _cache.daArea.putIfAbsent(
        alvo,
        () => aulas
            .where((a) => areaCanonicaAudioaulas(a.area) == alvo)
            .toList());
  }

  /// Temas da area em ordem, cada tema e um capitulo do album.
  List<MapEntry<String, List<AulaAudioVacatio>>> temasDaArea(String area) =>
      _cache.temas.putIfAbsent(
          areaCanonicaAudioaulas(area), () => _calcularTemas(area));

  List<MapEntry<String, List<AulaAudioVacatio>>> _calcularTemas(String area) {
    final mapa = <String, List<AulaAudioVacatio>>{};
    for (final aula in daArea(area)) {
      mapa
          .putIfAbsent(aula.tema.isEmpty ? 'Aulas' : aula.tema, () => [])
          .add(aula);
    }
    final entradas = mapa.entries.toList()
      ..sort((a, b) => a.key.compareTo(b.key));
    for (final e in entradas) {
      e.value.sort((a, b) => a.sequencia.compareTo(b.sequencia));
    }
    return entradas;
  }

  /// Busca em titulo, descricao, tema e area, igual ao real.
  List<AulaAudioVacatio> buscar(String busca) {
    final q = normalizarAudio(busca);
    if (q.isEmpty) return const [];
    final termos = q.split(RegExp(r'\s+'));
    // Indice normalizado uma vez, nao a cada tecla sobre 2.234 aulas.
    final indice = _cache.indiceBusca ??= [
      for (final a in aulas)
        normalizarAudio(
            '${a.titulo} ${a.descricao} ${a.tema} ${a.area} ${a.tag}'),
    ];
    return [
      for (var i = 0; i < aulas.length; i++)
        if (termos.every(indice[i].contains)) aulas[i],
    ];
  }

  /// Em alta do real: ate 3 por area, teto de 24.
  List<AulaAudioVacatio> get emAlta => _cache.emAlta ??= _calcularEmAlta();

  List<AulaAudioVacatio> _calcularEmAlta() {
    final destaques = <AulaAudioVacatio>[];
    final porArea = <String, int>{};
    for (final a in aulas) {
      final c = porArea[a.area] ?? 0;
      if (c < 3) {
        destaques.add(a);
        porArea[a.area] = c + 1;
      }
      if (destaques.length >= 24) break;
    }
    return destaques.isEmpty ? aulas.take(20).toList() : destaques;
  }

  /// Mais ouvidas do real: primeira aula de cada tema, teto de 25.
  List<AulaAudioVacatio> get maisOuvidas => _cache.maisOuvidas ??= aulas
      .where((a) => a.sequencia == 1 || a.sequencia == 0)
      .take(25)
      .toList();

  AulaAudioVacatio? porChave(String chave) =>
      (_cache.porChave ??= {for (final a in aulas) a.chave: a})[chave];

  /// Le o JSON convertido, aceita objeto com aulas ou lista direta.
  static CatalogoAudioaulasVacatio parse(String bruto) {
    // NDJSON do catalogo embutido, regra 185: uma aula por linha.
    if (bruto.trimLeft().startsWith('{') && bruto.contains('\n{')) {
      return CatalogoAudioaulasVacatio([
        for (final linha in bruto.split('\n'))
          if (linha.trim().isNotEmpty)
            AulaAudioVacatio.fromJson(
                (jsonDecode(linha) as Map).cast<String, dynamic>()),
      ]);
    }
    final dados = jsonDecode(bruto);
    final lista = dados is Map ? dados['aulas'] : dados;
    if (lista is! List) return const CatalogoAudioaulasVacatio([]);
    return CatalogoAudioaulasVacatio([
      for (final item in lista)
        if (item is Map)
          AulaAudioVacatio.fromJson(item.cast<String, dynamic>()),
    ]);
  }

  static Future<CatalogoAudioaulasVacatio>? _emCache;

  /// Catalogo em NDJSON decodificado em lotes com respiro e
  /// cache em memoria, regra 185: antes cada entrada nas
  /// Audioaulas e cada busca geral decodificava os 932 KB de
  /// novo, e compute no web roda no mesmo event loop da tela.
  static Future<CatalogoAudioaulasVacatio> carregarAsset() {
    return _emCache ??= () async {
      try {
        final bruto = await rootBundle.loadString(caminhoCatalogoAudioaulas);
        final linhas =
            await decodificarObjetosEmLotes(bruto, tamanhoLote: 150);
        return CatalogoAudioaulasVacatio([
          for (final linha in linhas) AulaAudioVacatio.fromJson(linha),
        ]);
      } catch (_) {
        _emCache = null;
        rethrow;
      }
    }();
  }
}

/// Estado local das audioaulas, mesmas chaves do real quando existem:
/// aa_favoritos, aa_recentes_v1 e aa_progresso_v1. Baixadas grava o
/// arquivo de verdade pelo ServicoDownloadsOfflineVacatio.
class AudioaulasLocalVacatio {
  AudioaulasLocalVacatio({
    Set<String>? favoritos,
    Set<String>? baixadas,
    List<String>? recentes,
    Map<String, int>? progresso,
    List<String>? buscasRecentes,
  })  : favoritos = favoritos ?? <String>{},
        baixadas = baixadas ?? <String>{},
        recentes = recentes ?? <String>[],
        progresso = progresso ?? <String, int>{},
        buscasRecentes = buscasRecentes ?? <String>[];

  final Set<String> favoritos;
  final Set<String> baixadas;
  final List<String> recentes;
  final Map<String, int> progresso;
  final List<String> buscasRecentes;

  static Future<AudioaulasLocalVacatio> carregar() async {
    final p = await SharedPreferences.getInstance();
    final progresso = <String, int>{};
    try {
      final bruto = p.getString('aa_progresso_v1');
      if (bruto != null) {
        final mapa = jsonDecode(bruto);
        if (mapa is Map) {
          mapa.forEach((k, v) {
            final percent = v is Map
                ? (v['percent'] as num?)?.toInt()
                : (v as num?)?.toInt();
            if (percent != null) progresso['$k'] = percent.clamp(0, 100);
          });
        }
      }
    } catch (_) {
      // Progresso corrompido nao derruba a tela, igual ao real.
    }
    return AudioaulasLocalVacatio(
      favoritos: (p.getStringList('aa_favoritos') ?? []).toSet(),
      baixadas: (p.getStringList('aa_baixadas_v1') ?? []).toSet(),
      recentes: p.getStringList('aa_recentes_v1') ?? [],
      progresso: progresso,
      buscasRecentes: p.getStringList('aa_buscas_recentes_v1') ?? [],
    );
  }

  Future<void> salvar() async {
    final p = await SharedPreferences.getInstance();
    await p.setStringList('aa_favoritos', favoritos.toList());
    await p.setStringList('aa_baixadas_v1', baixadas.toList());
    await p.setStringList('aa_recentes_v1', recentes.take(20).toList());
    await p.setStringList('aa_buscas_recentes_v1', buscasRecentes.take(8).toList());
    await p.setString(
      'aa_progresso_v1',
      jsonEncode({
        for (final e in progresso.entries)
          e.key: {
            'percent': e.value,
            'concluida': e.value >= 95,
            'updatedAt': DateTime.now().millisecondsSinceEpoch,
          },
      }),
    );
  }

  void registrarBusca(String termo) {
    final limpo = termo.trim();
    if (limpo.length < 2) return;
    buscasRecentes.removeWhere(
        (b) => normalizarAudio(b) == normalizarAudio(limpo));
    buscasRecentes.insert(0, limpo);
    if (buscasRecentes.length > 8) {
      buscasRecentes.removeRange(8, buscasRecentes.length);
    }
  }

  void registrarRecente(String chave) {
    recentes.remove(chave);
    recentes.insert(0, chave);
    if (recentes.length > 20) recentes.removeRange(20, recentes.length);
  }
}

/// Abas da plataforma de audio, as mesmas nas duas telas.
enum AbaAudioVacatio { explorar, pesquisar, playlists, favoritos, baixados }

/// Capa normal da area, refatoracao de peso de Mason em
/// 2026-12-19: imagem WebP real ja embutida em assets/audioaulas,
/// decodificada no tamanho do card pelo cacheWidth e reaproveitada
/// do cache de imagem. Saiu a cena 2D desenhada em codigo por card,
/// que pintava personagem detalhado a cada card entrando na tela e
/// travava o scroll. Area sem capa real mostra degrade roxo com
/// icone e nome, sem X vermelho e sem imagem de outra area.
class CapaNormalAudioaula extends StatelessWidget {
  const CapaNormalAudioaula(this.area,
      {super.key, this.nomeNaCapa = false, this.larguraCache = 480});
  final String area;
  final bool nomeNaCapa;

  /// Largura de decodificacao: card grande 480, miniatura 176 a 344.
  /// Nunca o bitmap inteiro de 960 por 1280 num card de 160.
  final int larguraCache;

  String get _capa {
    final canonica = areaCanonicaAudioaulas(area);
    for (final item in catalogoAreasAudioaulas) {
      if (item.nome == canonica) return item.capa;
    }
    return '';
  }

  @override
  Widget build(BuildContext context) {
    final capa = _capa;
    final reserva = DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF241A5E), Color(0xFF3D24B8), Color(0xFF2A1A6E)],
        ),
      ),
      child: const Center(
        child: Icon(Icons.headphones, color: _ambarAudio, size: 36),
      ),
    );
    final imagem = capa.isEmpty
        ? reserva
        : Image.asset(
            capa,
            fit: BoxFit.cover,
            cacheWidth: larguraCache,
            filterQuality: FilterQuality.medium,
            semanticLabel: 'Capa de $area',
            errorBuilder: (_, __, ___) => reserva,
          );
    if (!nomeNaCapa) return imagem;
    final nome = area
        .replaceFirst(RegExp(r'^Direitos?\s+(do\s+|da\s+|de\s+)?'), '')
        .trim();
    return Stack(fit: StackFit.expand, children: [
      imagem,
      const DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Colors.transparent, Color(0xCC000000)],
            stops: [.58, 1],
          ),
        ),
      ),
      Positioned(
        left: 12,
        right: 12,
        bottom: 10,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 28,
              height: 2,
              decoration: BoxDecoration(
                color: const Color(0xFFF5C451),
                borderRadius: BorderRadius.circular(999),
              ),
            ),
            const SizedBox(height: 6),
            // Regra 701: nome da area em uma linha inteira,
            // nunca cortado nem quebrado em duas. Quem nao
            // cabe a 17 encolhe so o necessario.
            SizedBox(
              width: double.infinity,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  nome.toUpperCase(),
                  maxLines: 1,
                  softWrap: false,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 17,
                    height: 1.02,
                    letterSpacing: .7,
                    fontWeight: FontWeight.w700,
                    shadows: [
                      Shadow(color: Colors.black87, blurRadius: 10)
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    ]);
  }
}

/// Mini player estilo Spotify do real: capa, titulo, subtitulo,
/// favoritar, tocar, proxima da fila e fechar. Tocar abre o player
/// existente na faixa atual, proxima avanca a fila e abre a seguinte.
class MiniPlayerAudioVacatio extends StatelessWidget {
  const MiniPlayerAudioVacatio({
    super.key,
    required this.titulo,
    required this.subtitulo,
    required this.cor,
    required this.favorito,
    required this.onTocar,
    required this.onProxima,
    required this.onFavorito,
    required this.onFechar,
    this.areaTema,
    this.posicaoFila = '',
    this.onFila,
    this.tocando = false,
    this.onAlternar,
  });

  final String titulo;
  final String subtitulo;
  final Color cor;
  final bool favorito;
  final VoidCallback onTocar;
  final VoidCallback? onProxima;
  final VoidCallback onFavorito;
  final VoidCallback onFechar;
  final String? areaTema;
  final String posicaoFila;
  final VoidCallback? onFila;

  /// Regra 701: estado real do player global, icone e
  /// tooltip nao mentem mais play com a aula tocando.
  final bool tocando;
  final VoidCallback? onAlternar;

  @override
  Widget build(BuildContext context) {
    return Container(
      key: const Key('mini-player-audio'),
      margin: const EdgeInsets.fromLTRB(12, 0, 12, 8),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: const Color(0xFF2E3036),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFF27272A)),
        boxShadow: const [
          BoxShadow(
              color: Colors.black54, blurRadius: 24, offset: Offset(0, 8)),
        ],
      ),
      child: Row(children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: SizedBox(
            width: 44,
            height: 44,
            child: areaTema == null
                ? ColoredBox(
                    color: cor.withValues(alpha: .25),
                    child: Icon(Icons.headphones, color: cor))
                : CapaNormalAudioaula(areaTema!, larguraCache: 176),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: InkWell(
            onTap: onTocar,
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(titulo,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          color: Colors.white,
                          fontSize: 13,
                          fontWeight: FontWeight.w400)),
                  Text(
                      posicaoFila.isEmpty
                          ? subtitulo
                          : '$subtitulo · $posicaoFila',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: _muted, fontSize: 11)),
                ]),
          ),
        ),
        IconButton(
          tooltip: favorito ? 'Remover dos favoritos' : 'Favoritar',
          onPressed: onFavorito,
          icon: Icon(favorito ? Icons.favorite : Icons.favorite_border,
              color: favorito ? const Color(0xFFF43F5E) : _muted, size: 20),
        ),
        IconButton(
          key: const Key('mini-player-tocar'),
          tooltip: tocando ? 'Pausar' : 'Reproduzir',
          onPressed: onAlternar ?? onTocar,
          style: IconButton.styleFrom(
              backgroundColor: Colors.white, foregroundColor: Colors.black),
          icon: Icon(tocando ? Icons.pause : Icons.play_arrow, size: 22),
        ),
        if (onFila != null)
          IconButton(
            tooltip: 'Ver fila',
            onPressed: onFila,
            icon: const Icon(Icons.queue_music, color: Colors.white, size: 21),
          ),
        IconButton(
          tooltip: 'Próxima da fila',
          onPressed: onProxima,
          icon: Icon(Icons.skip_next,
              color: onProxima == null ? _muted : Colors.white, size: 22),
        ),
        IconButton(
          tooltip: 'Encerrar áudio',
          onPressed: onFechar,
          icon: const Icon(Icons.close, color: _muted, size: 20),
        ),
      ]),
    );
  }
}

/// Tela completa de Audioaulas. Nome com sufixo Acervo para nao
/// colidir com a TelaAudioaulas amostra de estudo.dart na fiacao.
class TelaAudioaulasAcervo extends StatefulWidget {
  const TelaAudioaulasAcervo({
    super.key,
    this.carregarCatalogo,
    this.onTocarAula,
    this.areaInicial,
    this.secaoInicial,
  });

  /// Injetavel para teste e para a fiacao trocar a fonte sem mexer
  /// na tela. Padrao: asset convertido do acervo real.
  final Future<CatalogoAudioaulasVacatio> Function()? carregarCatalogo;

  /// Injetavel para teste. Padrao: fila local mais player existente.
  final void Function(AulaAudioVacatio aula, List<AulaAudioVacatio> fila)?
      onTocarAula;
  final String? areaInicial;

  /// Secao pedida pelo menu de Audioaulas, regra 702:
  /// recentes, favoritos, baixados, continuar ou
  /// estatistica. Abre a tela real ja nessa secao, uma vez,
  /// depois do catalogo carregar.
  final String? secaoInicial;

  @override
  State<TelaAudioaulasAcervo> createState() => _TelaAudioaulasAcervoState();
}

class _TelaAudioaulasAcervoState extends State<TelaAudioaulasAcervo> {
  final _rolagem = ScrollController();
  CatalogoAudioaulasVacatio? _catalogo;
  AudioaulasLocalVacatio _local = AudioaulasLocalVacatio();
  Object? _erro;
  AbaAudioVacatio _aba = AbaAudioVacatio.explorar;
  String _filtro = 'todos';
  String _busca = '';
  String _filtroBusca = 'todas';
  String _ordenacaoBusca = 'relevancia';
  Timer? _timerBusca;
  String? _areaAberta;
  String? _temaAberto;
  int _limite = tamanhoChunkAudioaulas;
  List<AulaAudioVacatio> _fila = const [];
  // Revisao da tela dedicada dos atalhos, para favorito,
  // progresso e fila refletirem sem sair da tela nova.
  final _revisaoTelaDedicada = ValueNotifier<int>(0);

  @override
  void setState(VoidCallback fn) {
    super.setState(fn);
    _revisaoTelaDedicada.value++;
  }
  AulaAudioVacatio? _atual;
  // Progresso da estrutura na conta, funcao materias, chave
  // audioaula-<id>, a mesma do favorito local e da faixa.
  // Campos novos preguiçosos, regra 432.
  Map<String, ProgressoEstruturaEstudos>? _progressoEstruturaCache;
  Map<String, ProgressoEstruturaEstudos> get _progressoEstrutura =>
      _progressoEstruturaCache ??= {};
  set _progressoEstrutura(Map<String, ProgressoEstruturaEstudos> v) =>
      _progressoEstruturaCache = v;
  List<Map<String, dynamic>>? _emAltaEstruturaCache;
  List<Map<String, dynamic>> get _emAltaEstrutura =>
      _emAltaEstruturaCache ??= const [];
  set _emAltaEstrutura(List<Map<String, dynamic>> v) =>
      _emAltaEstruturaCache = v;
  String? _ultimaChavePosicaoCache;
  int? _ultimoPercentualSalvoCache;
  bool? _ouvindoPlayerCache;
  TextEditingController? _buscaCtrlCache;
  TextEditingController get _buscaCtrl =>
      _buscaCtrlCache ??= TextEditingController();
  FocusNode? _buscaFocoCache;
  FocusNode get _buscaFoco => _buscaFocoCache ??= FocusNode();
  // Regra 643: aba Pesquisar com foco proprio, sem reusar o
  // do painel em outro layout com o campo focado.
  FocusNode? _buscaFocoPesquisarCache;
  FocusNode get _buscaFocoPesquisar =>
      _buscaFocoPesquisarCache ??= FocusNode();

  @override
  void initState() {
    super.initState();
    _areaAberta = widget.areaInicial;
    PlayerGlobalVacatio.instancia.addListener(_aoMudarPlayerMaterias);
    _ouvindoPlayerCache = true;
    _carregar();
  }

  @override
  void dispose() {
    _salvarPosicaoMateria(forcado: true);
    if (_ouvindoPlayerCache ?? false) {
      PlayerGlobalVacatio.instancia.removeListener(_aoMudarPlayerMaterias);
    }
    _timerBusca?.cancel();
    _revisaoTelaDedicada.dispose();
    _buscaCtrlCache?.dispose();
    _buscaFocoCache?.dispose();
    _buscaFocoPesquisarCache?.dispose();
    _rolagem.dispose();
    super.dispose();
  }

  Future<void> _carregar() async {
    try {
      final resultados = await Future.wait([
        (widget.carregarCatalogo ?? CatalogoAudioaulasVacatio.carregarAsset)(),
        AudioaulasLocalVacatio.carregar(),
      ]);
      if (!mounted) return;
      setState(() {
        _catalogo = resultados[0] as CatalogoAudioaulasVacatio;
        _local = resultados[1] as AudioaulasLocalVacatio;
        _erro = null;
      });
      unawaited(_carregarProgressoEstrutura());
      _abrirSecaoInicial();
    } catch (e) {
      if (mounted) setState(() => _erro = e);
    }
  }

  /// Progresso da conta, funcao materias, mesclado com o
  /// aparelho: favorito e percentual valem o maior dos dois
  /// lados e o que so existe no aparelho sobe para a conta.
  Future<void> _carregarProgressoEstrutura() async {
    final resultados = await Future.wait<dynamic>([
      ServicoEstruturaProgressoEstudos.ler('materias'),
      ServicoEstruturaProgressoEstudos.emAlta('materias'),
    ]);
    if (!mounted) return;
    final progresso = resultados[0] as Map<String, ProgressoEstruturaEstudos>;
    setState(() {
      _progressoEstrutura = progresso;
      _emAltaEstrutura = resultados[1] as List<Map<String, dynamic>>;
      for (final entrada in progresso.entries) {
        if (entrada.value.favorito) _local.favoritos.add(entrada.key);
        final local = _local.progresso[entrada.key] ?? 0;
        if (entrada.value.percentual > local) {
          _local.progresso[entrada.key] = entrada.value.percentual;
        }
      }
    });
    _salvar();
    for (final chave in _local.favoritos) {
      if (progresso[chave]?.favorito != true) {
        unawaited(
          ServicoEstruturaProgressoEstudos.registrar(
            'materias',
            chave,
            favorito: true,
          ),
        );
      }
    }
    for (final entrada in _local.progresso.entries) {
      if (entrada.value > 0 &&
          entrada.value > (progresso[entrada.key]?.percentual ?? 0)) {
        unawaited(
          ServicoEstruturaProgressoEstudos.registrar(
            'materias',
            entrada.key,
            percentual: entrada.value,
            concluida: entrada.value >= 95,
          ),
        );
      }
    }
  }

  /// Posicao real do player global vira percentual na conta,
  /// concluida aos 95 por cento, sem apagar conclusao anterior.
  void _aoMudarPlayerMaterias() {
    final player = PlayerGlobalVacatio.instancia;
    final faixa = player.faixaAtual;
    if (faixa == null || !faixa.id.startsWith('audioaula-')) return;
    final duracao = player.duracao?.inMilliseconds ?? 0;
    if (duracao <= 0) return;
    final percentual = ((player.posicao.inMilliseconds / duracao) * 100)
        .round()
        .clamp(0, 100);
    final anterior = _progressoEstrutura[faixa.id];
    final concluida = (anterior?.concluida ?? false) || percentual >= 95;
    // Freio igual Pilulas: redesenha a cada 5 por cento ou na
    // conclusao, nao a cada por cento ouvido.
    if (anterior == null ||
        (percentual - anterior.percentual).abs() >= 5 ||
        anterior.concluida != concluida) {
      if (mounted) {
        setState(() {
          _progressoEstrutura = {
            ..._progressoEstrutura,
            faixa.id: ProgressoEstruturaEstudos(
              percentual: percentual,
              concluida: concluida,
              favorito:
                  anterior?.favorito ?? _local.favoritos.contains(faixa.id),
              aberturas: anterior?.aberturas ?? 0,
            ),
          };
          if (percentual > (_local.progresso[faixa.id] ?? 0) || concluida) {
            _local.progresso[faixa.id] = percentual;
          }
        });
      }
    }
    _salvarPosicaoMateria();
  }

  void _salvarPosicaoMateria({bool forcado = false}) {
    final player = PlayerGlobalVacatio.instancia;
    final faixa = player.faixaAtual;
    if (faixa == null || !faixa.id.startsWith('audioaula-')) return;
    final progresso = _progressoEstrutura[faixa.id];
    if (progresso == null) return;
    final ultimo = _ultimoPercentualSalvoCache;
    if (!forcado &&
        _ultimaChavePosicaoCache == faixa.id &&
        ultimo != null &&
        player.tocando &&
        (progresso.percentual - ultimo).abs() < 5 &&
        !(progresso.concluida && ultimo < 95)) {
      return;
    }
    _ultimaChavePosicaoCache = faixa.id;
    _ultimoPercentualSalvoCache = progresso.percentual;
    unawaited(
      ServicoEstruturaProgressoEstudos.registrar(
        'materias',
        faixa.id,
        percentual: progresso.percentual,
        concluida: progresso.concluida,
      ),
    );
    _salvar();
  }

  /// Aulas do Em Alta real da conta, na ordem do banco. Sem
  /// abertura registrada volta vazio honesto.
  List<AulaAudioVacatio> get _emAltaReal {
    final catalogo = _catalogo;
    if (catalogo == null) return const [];
    return [
      for (final linha in _emAltaEstrutura)
        if (catalogo.porChave('${linha['chave']}') != null)
          catalogo.porChave('${linha['chave']}')!,
    ];
  }

  void _salvar() => unawaited(_local.salvar());

  void _tocar(AulaAudioVacatio aula, List<AulaAudioVacatio> fila,
      {bool registrarAbertura = true}) {
    if (registrarAbertura) {
      unawaited(
        ServicoEstruturaProgressoEstudos.registrar(
          'materias',
          aula.chave,
          abertura: true,
        ),
      );
    }
    final filaFinal = fila.any((a) => a.chave == aula.chave) ? fila : [aula];
    setState(() {
      _fila = filaFinal;
      _atual = aula;
    });
    _local.registrarRecente(aula.chave);
    _local.progresso.putIfAbsent(aula.chave, () => 0);
    _salvar();
    if (widget.onTocarAula != null) {
      widget.onTocarAula!(aula, filaFinal);
    } else {
      // Aula baixada toca do arquivo local, sem rede.
      ServicoDownloadsOfflineVacatio.instancia
          .uriLocalPorUrl(aula.urlAudio)
          .then((local) {
        if (mounted) {
          abrirPlayerAudioVacatio(context, aula.faixa(url: local));
        }
      }).catchError((_) {
        if (mounted) abrirPlayerAudioVacatio(context, aula.faixa());
      });
    }
  }

  void _proxima() {
    final atual = _atual;
    if (atual == null) return;
    final i = _fila.indexWhere((a) => a.chave == atual.chave);
    if (i < 0 || i + 1 >= _fila.length) return;
    _tocar(_fila[i + 1], _fila);
  }


  void _adicionarFila(AulaAudioVacatio aula, {bool proxima = false}) {
    setState(() {
      final fila = [..._fila];
      fila.removeWhere((a) => a.chave == aula.chave);
      if (_atual == null) {
        _atual = aula;
        fila.insert(0, aula);
      } else if (proxima) {
        final i = fila.indexWhere((a) => a.chave == _atual!.chave);
        fila.insert(i < 0 ? fila.length : i + 1, aula);
      } else {
        fila.add(aula);
      }
      _fila = fila;
    });
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(proxima
            ? 'Aula será a próxima da fila.'
            : 'Aula adicionada ao fim da fila.')));
  }

  void _mostrarFila() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: _fundo,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (contexto) => StatefulBuilder(
        builder: (contexto, atualizar) => SafeArea(
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.sizeOf(contexto).height * .82,
            ),
            // Regra 705 B: fila em ListView.builder com altura
            // maxima da folha, so a linha perto da tela existe.
            // Antes ListView shrinkWrap montava centenas de
            // linhas de uma vez. Cabecalho fixo fora da lista,
            // mesmo desenho, altura da lista pelas linhas de
            // 72 ate o teto da folha.
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Expanded(
                            child: Text(
                              'Fila de reprodução',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 18,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          IconButton(
                            tooltip: 'Fechar fila',
                            onPressed: () => Navigator.pop(contexto),
                            icon: const Icon(Icons.close, color: Colors.white),
                          ),
                        ],
                      ),
                      Text(
                        '${_fila.length} aulas · toque para ouvir agora',
                        style: const TextStyle(color: _muted, fontSize: 12),
                      ),
                      const SizedBox(height: 12),
                    ],
                  ),
                ),
                Flexible(
                  fit: FlexFit.loose,
                  child: SizedBox(
                    height: _fila.length * 72.0 + 16,
                    child: ListView.builder(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                      itemCount: _fila.length,
                      itemBuilder: (contexto, i) {
                        final atual = _atual?.chave == _fila[i].chave;
                        return ListTile(
                          tileColor: atual
                              ? corAudioaulasVacatio.withValues(alpha: .16)
                              : _card,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                          leading: Icon(
                            atual ? Icons.graphic_eq : Icons.play_arrow,
                            color: corAudioaulasClaraVacatio,
                          ),
                          title: Text(
                            _fila[i].titulo,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(color: Colors.white),
                          ),
                          subtitle: Text(
                            '${i + 1} · ${_fila[i].area}',
                            style: const TextStyle(color: _muted),
                          ),
                          trailing: atual
                              ? null
                              : IconButton(
                                  tooltip: 'Remover da fila',
                                  icon: const Icon(
                                    Icons.remove_circle_outline,
                                    color: _muted,
                                  ),
                                  onPressed: () {
                                    setState(
                                      () => _fila = [..._fila]..removeAt(i),
                                    );
                                    atualizar(() {});
                                  },
                                ),
                          onTap: () {
                            Navigator.pop(contexto);
                            _tocar(_fila[i], _fila);
                          },
                        );
                      },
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

  void _detalhesAula(AulaAudioVacatio aula, List<AulaAudioVacatio> fila) {
    final progresso = _local.progresso[aula.chave] ?? 0;
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: _fundo,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (contexto) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
          child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  Expanded(
                      child: Text(aula.titulo,
                          style: const TextStyle(
                              color: Colors.white,
                              fontSize: 20,
                              fontWeight: FontWeight.w700))),
                  IconButton(
                      tooltip: 'Fechar detalhes',
                      onPressed: () => Navigator.pop(contexto),
                      icon: const Icon(Icons.close, color: Colors.white)),
                ]),
                Text(
                    '${aula.area}${aula.tema.isEmpty ? '' : ' · ${aula.tema}'}'
                    '${aula.tag.isEmpty ? '' : ' · ${aula.tag}'}',
                    style: const TextStyle(color: _muted)),
                if (aula.descricao.isNotEmpty) ...[
                  const SizedBox(height: 14),
                  Text(aula.descricao,
                      style: const TextStyle(color: Colors.white70, height: 1.45)),
                ],
                if (progresso > 0) ...[
                  const SizedBox(height: 14),
                  ProgressoListaAudioEstudos(
                    texto:
                        progresso >= 95 ? 'Concluída' : '$progresso% ouvido',
                    fracao: progresso / 100,
                    percentual: progresso,
                    cor: corAudioaulasVacatio,
                  ),
                ],
                const SizedBox(height: 18),
                Wrap(spacing: 8, runSpacing: 8, children: [
                  FilledButton.icon(
                      onPressed: () {
                        Navigator.pop(contexto);
                        _tocar(aula, fila);
                      },
                      icon: const Icon(Icons.play_arrow),
                      label: Text(progresso > 0 && progresso < 95
                          ? 'Continuar ouvindo'
                          : 'Ouvir agora')),
                  OutlinedButton.icon(
                      onPressed: () {
                        Navigator.pop(contexto);
                        _adicionarFila(aula, proxima: true);
                      },
                      icon: const Icon(Icons.skip_next),
                      label: const Text('Ouvir a seguir')),
                  OutlinedButton.icon(
                      onPressed: () {
                        Navigator.pop(contexto);
                        _alternarFavorito(aula);
                      },
                      icon: Icon(_local.favoritos.contains(aula.chave)
                          ? Icons.favorite
                          : Icons.favorite_border),
                      label: Text(_local.favoritos.contains(aula.chave)
                          ? 'Favoritada'
                          : 'Favoritar')),
                  OutlinedButton.icon(
                      onPressed: () {
                        Navigator.pop(contexto);
                        _alternarBaixada(aula);
                      },
                      icon: Icon(_local.baixadas.contains(aula.chave)
                          ? Icons.download_done
                          : Icons.download_outlined),
                      label: Text(_local.baixadas.contains(aula.chave)
                          ? 'Baixada'
                          : 'Baixar offline')),
                ]),
              ]),
        ),
      ),
    );
  }

  void _alternarFavorito(AulaAudioVacatio aula) {
    setState(() {
      _local.favoritos.contains(aula.chave)
          ? _local.favoritos.remove(aula.chave)
          : _local.favoritos.add(aula.chave);
    });
    _salvar();
    gravarFavoritoConta(
        'audioaula', aula.chave, _local.favoritos.contains(aula.chave));
    unawaited(
      ServicoEstruturaProgressoEstudos.registrar(
        'materias',
        aula.chave,
        favorito: _local.favoritos.contains(aula.chave),
      ),
    );
  }

  // Baixada de verdade: o arquivo grava em disco antes de entrar na
  // lista, e remover apaga arquivo e lista juntos. Falha nao finge.
  Future<void> _alternarBaixada(AulaAudioVacatio aula) async {
    final estava = _local.baixadas.contains(aula.chave);
    final servico = ServicoDownloadsOfflineVacatio.instancia;
    try {
      if (estava) {
        await servico.remover(aula.chave);
        if (!mounted) return;
        setState(() => _local.baixadas.remove(aula.chave));
        _salvar();
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text('Removida de Baixados neste aparelho.')));
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Baixando aula para offline…')));
        await servico.baixarAudio(
            id: aula.chave, titulo: aula.titulo, url: aula.urlAudio);
        if (!mounted) return;
        setState(() => _local.baixadas.add(aula.chave));
        _salvar();
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text('Aula disponível offline neste aparelho.')));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Falha ao baixar aula: $e')));
      }
    }
  }

  void _alternarConcluida(AulaAudioVacatio aula) {
    setState(() {
      final atual = _local.progresso[aula.chave] ?? 0;
      _local.progresso[aula.chave] = atual >= 95 ? 0 : 100;
    });
    _salvar();
    final percentual = _local.progresso[aula.chave] ?? 0;
    unawaited(
      ServicoEstruturaProgressoEstudos.registrar(
        'materias',
        aula.chave,
        percentual: percentual,
        concluida: percentual >= 95,
      ),
    );
  }

  List<AulaAudioVacatio> _porChaves(Iterable<String> chaves) {
    final catalogo = _catalogo;
    if (catalogo == null) return const [];
    return [
      for (final chave in chaves)
        if (catalogo.porChave(chave) != null) catalogo.porChave(chave)!,
    ];
  }

  @override
  Widget build(BuildContext context) {
    final catalogo = _catalogo;
    // Regra 701: um miniplayer so nesta tela. O global some
    // enquanto ela e a rota atual, igual as Pilulas, e o
    // local mostra o estado real dele.
    return OcultarMiniplayerEnquantoRotaAtualEstudos(
      child: Scaffold(
      backgroundColor: _fundo,
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1120),
          child: Column(children: [
        Expanded(
          child: Stack(children: [
            Positioned.fill(
              child: catalogo == null
              ? _erro == null
                  ? ListView(
                      padding: const EdgeInsets.fromLTRB(16, 64, 16, 24),
                      children: const [
                          Text(
                            'Audioaulas',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 28,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                          SizedBox(height: 16),
                          EsqueletoListaAudioEstudos(),
                      ],
                    )
                  : _erroCatalogo()
              : _areaAberta != null
                  ? _areaView(catalogo, _areaAberta!)
                  : _aba == AbaAudioVacatio.pesquisar
                      ? _buscaView(catalogo)
                      : CustomScrollView(
                          controller: _rolagem,
                          cacheExtent: cacheCarrosselEstudos,
                          physics: fisicaCarrosselEstudos,
                          slivers: [
                            _caixa(_painelMaterias(catalogo)),
                            if (_aba == AbaAudioVacatio.explorar)
                              ..._explorar(catalogo, filtro: _filtro)
                            else if (_aba == AbaAudioVacatio.playlists)
                              ..._playlists(catalogo)
                            else if (_aba == AbaAudioVacatio.favoritos)
                              ..._listaSimples(
                                'Aulas favoritas',
                                _porChaves(_local.favoritos),
                                'Nenhuma aula favorita ainda. Toque no coração de uma aula para ela aparecer aqui.',
                              )
                            else
                              ..._listaSimples(
                                'Baixados',
                                _porChaves(_local.baixadas),
                                'Nenhuma aula baixada ainda. Use o menu de uma aula para salvar em Baixados neste aparelho.',
                              ),
                            _caixa(const SizedBox(height: 24)),
                          ],
                        ),
            ),
            AcoesFlutuantesVoltarPesquisarEstudos(
              rolagem: _rolagem,
              cor: corAudioaulasVacatio,
              placeholder: 'Digite área, matéria ou tema…',
              chavePrefixo: 'audioaulas',
              onVoltar: () => voltarEstudos(context),
              onPesquisar: () => _irPara(AbaAudioVacatio.pesquisar),
            ),
            BotaoVoltarTopoEstudos(
              rolagem: _rolagem,
              cor: corAudioaulasVacatio,
              chaveBotao: const Key('voltar-topo-audioaulas'),
            ),
          ]),
        ),
        if (_atual != null)
          MiniPlayerAudioVacatio(
            titulo: _atual!.titulo,
            subtitulo: '${_atual!.area} · Áudio-Aula',
            cor: corAudioaulasVacatio,
            areaTema: _atual!.area,
            favorito: _local.favoritos.contains(_atual!.chave),
            posicaoFila: _fila.length > 1
                ? '${_fila.indexWhere((a) => a.chave == _atual!.chave) + 1} de ${_fila.length} na fila'
                : '',
            // Reabrir a folha nao registra abertura nova.
            onTocar: () =>
                _tocar(_atual!, _fila, registrarAbertura: false),
            onProxima: _fila.indexWhere((a) => a.chave == _atual!.chave) + 1 <
                    _fila.length
                ? _proxima
                : null,
            onFavorito: () => _alternarFavorito(_atual!),
            onFila: _fila.length > 1 ? _mostrarFila : null,
            tocando: PlayerGlobalVacatio.instancia.tocando &&
                PlayerGlobalVacatio.instancia.faixaAtual?.id ==
                    _atual!.chave,
            onAlternar: PlayerGlobalVacatio.instancia.faixaAtual?.id ==
                    _atual!.chave
                ? () => PlayerGlobalVacatio.instancia.alternarPlayPause()
                : null,
            onFechar: () {
              // Regra 701: fechar encerra o audio de verdade,
              // nao so some com a barra local.
              if (PlayerGlobalVacatio.instancia.faixaAtual?.id ==
                  _atual!.chave) {
                unawaited(PlayerGlobalVacatio.instancia.fechar());
              }
              setState(() {
                _atual = null;
                _fila = const [];
              });
            },
          ),
          ]),
        ),
      ),
      ),
    );
  }

  Widget _erroCatalogo() => Padding(
        padding: const EdgeInsets.all(24),
        child: Center(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Icon(Icons.headphones,
                color: corAudioaulasClaraVacatio, size: 44),
            const SizedBox(height: 14),
            const Text('Não foi possível carregar as audioaulas',
                textAlign: TextAlign.center,
                style: TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            const Text(
                'O catálogo deste aparelho não abriu. Tente de novo.',
                textAlign: TextAlign.center,
                style: TextStyle(color: _muted, height: 1.4)),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: () {
                setState(() => _erro = null);
                _carregar();
              },
              style:
                  FilledButton.styleFrom(backgroundColor: corAudioaulasVacatio),
              child: const Text('Tentar de novo'),
            ),
          ]),
        ),
      );

  double get _margem {
    final largura = MediaQuery.sizeOf(context).width;
    return largura >= 1024 ? 56.0 : (largura >= 640 ? 32.0 : 24.0);
  }

  void _irPara(AbaAudioVacatio aba, {String filtro = 'todos'}) {
    setState(() {
      _aba = aba;
      _filtro = filtro;
      _areaAberta = null;
      _temaAberto = null;
      _limite = tamanhoChunkAudioaulas;
    });
    if (aba == AbaAudioVacatio.pesquisar) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _buscaFocoPesquisar.requestFocus();
      });
    }
  }

  /// Busca propria das Materias, regra 465: digitar no painel
  /// ja filtra so as audioaulas desta funcao e o resultado
  /// tocado toca play. Sem misturar outra funcao.
  void _aoBuscarMaterias(String valor) {
    _timerBusca?.cancel();
    _timerBusca = Timer(const Duration(milliseconds: 180), () {
      if (!mounted) return;
      setState(() {
        _busca = valor;
        _limite = tamanhoChunkAudioaulas;
        if (valor.trim().isNotEmpty) {
          _aba = AbaAudioVacatio.pesquisar;
          _areaAberta = null;
          _temaAberto = null;
        }
      });
    });
  }

  /// Painel comum do Aprenda em audio, igual Pilulas, Lei
  /// Seca e Sumulas: capa com bordas arredondadas, busca
  /// encaixada atras do painel e atalhos Em Alta, Favoritos,
  /// Recentes e Desempenho abrindo tela nova dedicada.
  Widget _painelMaterias(CatalogoAudioaulasVacatio catalogo) {
    return Column(
      children: [
        PainelAprendaAudioEstudos(
          chave: 'materias',
          tituloPrimeiraLinha: 'Matérias',
          tituloSegundaLinha: 'em áudio',
          descricao:
              'Aprenda ouvindo, onde estiver. ${formatarNumeroVacatio(catalogo.total)} aulas por área e matéria, em áudio.',
          imagem: 'assets/images/materias-painel.webp',
          cor: corAudioaulasVacatio,
          corClara: corAudioaulasClaraVacatio,
          buscaPlaceholder: 'Digite área, matéria ou tema…',
          buscaSubtitulo: 'Busca só das Matérias, resultado toca play direto',
          buscaController: _buscaCtrl,
          buscaFocusNode: _buscaFoco,
          onBuscaChanged: _aoBuscarMaterias,
          onVoltar: () => voltarEstudos(context),
          acoes: acoesPadraoAudioEstudos(
            onEmAlta: () => _abrirAtalhoMaterias('alta', catalogo),
            onFavoritos: () => _abrirAtalhoMaterias('favoritos', catalogo),
            onRecentes: () => _abrirAtalhoMaterias('recentes', catalogo),
            onDesempenho: () => _abrirAtalhoMaterias('desempenho', catalogo),
          ),
        ),
      ],
    );
  }

  /// Folha da area na estrutura generica: todas as aulas da
  /// area, Todos, Concluidos e Favoritos, busca propria e
  /// barra de progresso da conta. Tocar aula pronta toca com
  /// a fila da area, a folha ja registra a abertura.
  Future<void> _abrirFolhaArea(AreaAudioaulasVacatio area) async {
    final catalogo = _catalogo;
    if (catalogo == null || area.total == 0) return;
    final aulas = [...catalogo.daArea(area.nome)]
      ..sort((a, b) {
        final porTema = a.tema.compareTo(b.tema);
        return porTema != 0 ? porTema : a.sequencia.compareTo(b.sequencia);
      });
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (contextoFolha) => FolhaEstruturaEstudos(
        titulo: area.nome,
        funcao: 'materias',
        itens: [
          for (final aula in aulas)
            ItemEstruturaEstudos(
              funcao: 'materias',
              chave: aula.chave,
              titulo: aula.titulo,
              subtitulo: aula.tema.isEmpty ? aula.area : aula.tema,
              pronto: aula.urlAudio.isNotEmpty,
            ),
        ],
        onAbrir: (item) {
          Navigator.of(contextoFolha).pop();
          final aula = catalogo.porChave(item.chave);
          if (aula != null) _tocar(aula, aulas, registrarAbertura: false);
        },
      ),
    );
    unawaited(_carregarProgressoEstrutura());
  }

  /// Atalhos do painel em tela nova dedicada, com numero real da conta:
  /// Em Alta de todos os alunos, Favoritos e Recentes da
  /// pessoa e Desempenho com concluidas e aberturas.
  Future<void> _abrirAtalhoMaterias(
    String chave,
    CatalogoAudioaulasVacatio catalogo,
  ) async {
    const cor = corAudioaulasVacatio;
    ItemFolhaAtalhoAprendaAudio itemAula(
      AulaAudioVacatio aula,
      String subtitulo,
      IconData icone,
    ) => ItemFolhaAtalhoAprendaAudio(
      titulo: aula.titulo,
      subtitulo: subtitulo,
      icone: icone,
      cor: cor,
      onTap: () => _tocar(aula, [aula]),
    );
    switch (chave) {
      case 'alta':
        final alta = await ServicoEstruturaProgressoEstudos.emAlta('materias');
        if (!mounted) return;
        setState(() => _emAltaEstrutura = alta);
        await _abrirTelaAtalhoAprendaAudio(
          context,
          chave: 'materias-em-alta',
          titulo: 'Em Alta',
          descricao: 'As aulas mais ouvidas por todos os alunos.',
          icone: Icons.local_fire_department_outlined,
          cor: cor,
          textoVazio: 'Ainda sem aulas ouvidas registradas. O ranking nasce das ouvidas de verdade.',
          itens: [
            for (final linha in alta)
              if (catalogo.porChave('${linha['chave']}') case final aula?)
                itemAula(
                  aula,
                  '${aula.area} · ${linha['aberturas']} aberturas · ${linha['pessoas']} alunos',
                  Icons.local_fire_department_outlined,
                ),
          ],
        );
      case 'favoritos':
        final favoritas = _porChaves(_local.favoritos);
        await _abrirTelaAtalhoAprendaAudio(
          context,
          chave: 'materias-favoritos',
          titulo: 'Favoritos',
          descricao: 'Aulas que você guardou com o coração.',
          icone: Icons.favorite_border,
          cor: cor,
          textoVazio: 'Nenhum favorito ainda. Toque no coração de uma aula para guardar aqui.',
          itens: [
            for (final aula in favoritas)
              itemAula(aula, aula.area, Icons.favorite),
          ],
        );
      case 'recentes':
        final recentes = _porChaves(_local.recentes);
        await _abrirTelaAtalhoAprendaAudio(
          context,
          chave: 'materias-recentes',
          titulo: 'Recentes',
          descricao: 'O que você ouviu por último nas Matérias.',
          icone: Icons.history,
          cor: cor,
          textoVazio: 'Nada ouvido ainda. Comece por uma área ou pelo Em Alta.',
          itens: [
            for (final aula in recentes)
              itemAula(
                aula,
                '${aula.area}${(_local.progresso[aula.chave] ?? 0) > 0 ? ' · ${_local.progresso[aula.chave]}% ouvido' : ''}',
                Icons.headphones,
              ),
          ],
        );
      case 'desempenho':
        final concluidas = _progressoEstrutura.values
            .where((p) => p.concluida)
            .length;
        final emAndamento = _progressoEstrutura.values
            .where((p) => !p.concluida && p.percentual > 0)
            .length;
        final aberturas = _progressoEstrutura.values.fold<int>(
          0,
          (soma, p) => soma + p.aberturas,
        );
        await _abrirTelaAtalhoAprendaAudio(
          context,
          chave: 'materias-desempenho',
          titulo: 'Desempenho',
          descricao: 'Seu avanço nas Matérias, salvo na sua conta.',
          icone: Icons.bar_chart_outlined,
          cor: cor,
          itens: [
            ItemFolhaAtalhoAprendaAudio(
              titulo:
                  '$concluidas de ${formatarNumeroVacatio(catalogo.total)} aulas concluídas',
              subtitulo: concluidas == 0
                  ? 'Ouça uma aula até 95% para concluir a primeira.'
                  : 'Concluída é aula ouvida até 95% ou mais.',
              icone: Icons.emoji_events_outlined,
            ),
            ItemFolhaAtalhoAprendaAudio(
              titulo: '$emAndamento em andamento',
              subtitulo: 'Continue de onde parou pelos Recentes.',
              icone: Icons.headphones,
              onTap: () => _abrirAtalhoMaterias('recentes', catalogo),
            ),
            ItemFolhaAtalhoAprendaAudio(
              titulo: '$aberturas aberturas registradas',
              subtitulo: 'Plays das aulas salvos na sua conta.',
              icone: Icons.play_circle_outline,
            ),
            ItemFolhaAtalhoAprendaAudio(
              titulo: '${catalogo.areas.length} áreas com aulas',
              subtitulo:
                  '${formatarNumeroVacatio(catalogo.total)} aulas no catálogo carregado.',
              icone: Icons.menu_book_outlined,
            ),
            ItemFolhaAtalhoAprendaAudio(
              titulo: '${_local.favoritos.length} favoritos',
              subtitulo: 'Aulas guardadas para ouvir de novo.',
              icone: Icons.favorite_border,
              onTap: () => _abrirAtalhoMaterias('favoritos', catalogo),
            ),
            ItemFolhaAtalhoAprendaAudio(
              titulo: '${_local.baixadas.length} baixadas',
              subtitulo: 'Aulas offline neste aparelho.',
              icone: Icons.download_outlined,
              onTap: () => _abrirTelaBaixadosMaterias(catalogo),
            ),
            ItemFolhaAtalhoAprendaAudio(
              titulo: 'Explorar',
              subtitulo: 'Em alta, áreas, continuar ouvindo e últimas aulas.',
              icone: Icons.explore_outlined,
              onTap: () => _abrirTelaExplorarMaterias(catalogo),
            ),
            ItemFolhaAtalhoAprendaAudio(
              titulo: 'Mais Ouvidas',
              subtitulo: 'As aulas mais ouvidas por todos os alunos.',
              icone: Icons.headphones,
              onTap: () => _abrirTelaMaisOuvidasMaterias(catalogo),
            ),
            ItemFolhaAtalhoAprendaAudio(
              titulo: 'Playlist',
              subtitulo: 'Uma playlist por área, na ordem das matérias.',
              icone: Icons.queue_music,
              onTap: () => _abrirTelaPlaylistsMaterias(catalogo),
            ),
          ],
        );
    }
  }

  // A fileira de pilulas Explorar, Em alta, Recentes, Mais
  // Ouvidas, Playlist, Favoritos, Baixados e Estatistica
  // saiu em 2026-12-24: duplicava os atalhos do painel no
  // padrao das Pilulas. Explorar, Mais Ouvidas e Playlist
  // moram no Desempenho, Baixados ja morava la e Estatistica
  // era o proprio Desempenho, sem funcao perdida.

  /// Tela nova dedicada reaproveitando o corpo real com
  /// busca propria, ordem de Wesley em 2026-12-23. Explorar,
  /// Mais Ouvidas, Playlist e Baixados abrem por aqui a
  /// partir do Desempenho desde 2026-12-24.
  Future<void> _abrirTelaAtalhoMateriasRica({
    required String chave,
    required String titulo,
    required String descricao,
    required IconData icone,
    required List<Widget> Function(String termo) slivers,
  }) {
    setState(() => _limite = tamanhoChunkAudioaulas);
    return Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        settings: RouteSettings(name: 'atalho-$chave'),
        builder: (_) => _TelaAtalhoMateriasRica(
          chave: chave,
          titulo: titulo,
          descricao: descricao,
          icone: icone,
          revisao: _revisaoTelaDedicada,
          slivers: slivers,
        ),
      ),
    );
  }

  List<Widget> _vazioBuscaTelaAtalho(String titulo, String termo) => [
    _caixa(
      _vazio(
        'Nada encontrado',
        'Nada encontrado para "$termo" em $titulo. Limpe a busca para ver tudo.',
      ),
    ),
  ];

  bool _secaoInicialAberta = false;

  /// Menu de Audioaulas, regra 702: cada funcao abre destino
  /// real desta tela, sem duplicar logica. Estatistica e o
  /// Desempenho real da conta, continuar e a lista de quem
  /// ouviu de 1 a 94 por cento.
  void _abrirSecaoInicial() {
    final secao = widget.secaoInicial;
    final catalogo = _catalogo;
    if (secao == null || catalogo == null || _secaoInicialAberta) return;
    _secaoInicialAberta = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      switch (secao) {
        case 'recentes':
          unawaited(_abrirAtalhoMaterias('recentes', catalogo));
        case 'favoritos':
          unawaited(_abrirAtalhoMaterias('favoritos', catalogo));
        case 'estatistica':
          unawaited(_abrirAtalhoMaterias('desempenho', catalogo));
        case 'baixados':
          _abrirTelaBaixadosMaterias(catalogo);
        case 'continuar':
          _abrirTelaContinuarMaterias(catalogo);
      }
    });
  }

  void _abrirTelaContinuarMaterias(CatalogoAudioaulasVacatio catalogo) {
    _abrirTelaAtalhoMateriasRica(
      chave: 'materias-continuar',
      titulo: 'Continuar ouvindo',
      descricao: 'Retome as aulas que você começou nas Matérias.',
      icone: Icons.play_circle_outline,
      slivers: (termo) {
        final continuar = _porChaves(_local.recentes).where((aula) {
          final p = _local.progresso[aula.chave] ?? 0;
          return p > 0 && p < 95;
        }).toList();
        final lista = termo.isEmpty
            ? continuar
            : continuar
                .where(
                  (aula) => normalizarAudio(
                    '${aula.titulo} ${aula.area} ${aula.tema}',
                  ).contains(normalizarAudio(termo)),
                )
                .toList();
        if (lista.isEmpty) {
          return _listaSimples(
            'Continuar ouvindo',
            const [],
            'Nenhuma aula em andamento ainda. Ouça uma aula e ela aparece aqui para continuar.',
            acaoVazio: () => Navigator.of(context).maybePop(),
          );
        }
        return _listaSimples('Continuar ouvindo', lista, '');
      },
    );
  }

  void _abrirTelaExplorarMaterias(CatalogoAudioaulasVacatio catalogo) {
    _abrirTelaAtalhoMateriasRica(
      chave: 'materias-explorar',
      titulo: 'Explorar',
      descricao: 'Em alta, áreas, continuar ouvindo e últimas aulas.',
      icone: Icons.explore_outlined,
      slivers: (termo) {
        if (termo.isEmpty) return _explorar(catalogo, filtro: 'todos');
        final resultados = catalogo.buscar(termo);
        if (resultados.isEmpty) {
          return _vazioBuscaTelaAtalho('Explorar', termo);
        }
        return [
          _caixa(_tituloSecao('Resultados')),
          _itensSliver(
            resultados.take(_limite).toList(),
            resultados,
          ),
          if (resultados.length > _limite)
            _caixa(
              Padding(
                padding: EdgeInsets.all(_margem),
                child: OutlinedButton(
                  onPressed: () =>
                      setState(() => _limite += tamanhoChunkAudioaulas),
                  child: Text('Mostrar mais ($_limite de ${resultados.length})'),
                ),
              ),
            ),
        ];
      },
    );
  }

  void _abrirTelaMaisOuvidasMaterias(CatalogoAudioaulasVacatio catalogo) {
    _abrirTelaAtalhoMateriasRica(
      chave: 'materias-mais-ouvidas',
      titulo: 'Mais Ouvidas',
      descricao: 'As aulas mais ouvidas por todos os alunos.',
      icone: Icons.headphones,
      slivers: (termo) {
        if (termo.isEmpty) {
          return _explorar(catalogo, filtro: 'mais_ouvidas');
        }
        final alvo = normalizarAudio(termo);
        final resultados = _emAltaReal
            .where(
              (aula) => normalizarAudio(
                '${aula.titulo} ${aula.area} ${aula.tema}',
              ).contains(alvo),
            )
            .toList();
        if (resultados.isEmpty) {
          return _vazioBuscaTelaAtalho('Mais Ouvidas', termo);
        }
        return [
          _caixa(_tituloSecao('Mais Ouvidas')),
          _itensSliver(resultados, _emAltaReal),
        ];
      },
    );
  }

  void _abrirTelaPlaylistsMaterias(CatalogoAudioaulasVacatio catalogo) {
    _abrirTelaAtalhoMateriasRica(
      chave: 'materias-playlists',
      titulo: 'Playlist',
      descricao: 'Uma playlist por área, na ordem das matérias.',
      icone: Icons.queue_music,
      slivers: (termo) => _playlists(
        catalogo,
        termo: termo,
        telaDedicada: true,
      ),
    );
  }

  void _abrirTelaBaixadosMaterias(CatalogoAudioaulasVacatio catalogo) {
    _abrirTelaAtalhoMateriasRica(
      chave: 'materias-baixados',
      titulo: 'Baixados',
      descricao: 'Aulas offline neste aparelho.',
      icone: Icons.download_outlined,
      slivers: (termo) {
        final baixadas = _porChaves(_local.baixadas);
        if (termo.isNotEmpty) {
          final alvo = normalizarAudio(termo);
          final filtradas = baixadas
              .where(
                (aula) => normalizarAudio(
                  '${aula.titulo} ${aula.area} ${aula.tema}',
                ).contains(alvo),
              )
              .toList();
          if (filtradas.isEmpty) {
            return baixadas.isEmpty
                ? _listaSimples(
                    'Baixados',
                    const [],
                    'Nenhuma aula baixada ainda. Use o menu de uma aula para salvar em Baixados neste aparelho.',
                    acaoVazio: () => Navigator.of(context).maybePop(),
                  )
                : _vazioBuscaTelaAtalho('Baixados', termo);
          }
          return _listaSimples(
            'Baixados',
            filtradas,
            '',
            acaoVazio: () => Navigator.of(context).maybePop(),
          );
        }
        return _listaSimples(
          'Baixados',
          baixadas,
          'Nenhuma aula baixada ainda. Use o menu de uma aula para salvar em Baixados neste aparelho.',
          acaoVazio: () => Navigator.of(context).maybePop(),
        );
      },
    );
  }


  List<Widget> _explorar(CatalogoAudioaulasVacatio catalogo,
      {String filtro = 'todos'}) {
    final recentes = _porChaves(_local.recentes);
    final filtradas = switch (filtro) {
      'em_alta' => _emAltaReal,
      'recentes' => recentes,
      'mais_ouvidas' => _emAltaReal,
      'favoritas' => _porChaves(_local.favoritos),
      _ => const <AulaAudioVacatio>[],
    };
    final continuar = recentes
        .where((a) {
          final p = _local.progresso[a.chave] ?? 0;
          // Regra 701: continuar so quem ja ouviu algo e
          // nao concluiu. Aula so aberta nao e continuar.
          return p > 0 && p < 95;
        })
        .take(8)
        .toList();
    if (filtro != 'todos') {
      final titulo = switch (filtro) {
        'em_alta' => 'Em alta',
        'recentes' => 'Recentes',
        'mais_ouvidas' => 'Mais Ouvidas',
        'favoritas' => 'Favoritas',
        _ => 'Audioaulas',
      };
      return [
        _caixa(_tituloSecao(titulo,
            icone: filtro == 'em_alta'
                ? Icons.local_fire_department
                : null)),
        if (filtradas.isEmpty)
          _caixa(_vazio(
              'Nenhuma aula aqui ainda.',
              switch (filtro) {
                'em_alta' || 'mais_ouvidas' =>
                  'Ainda sem aulas ouvidas registradas. O ranking nasce das ouvidas de verdade.',
                'recentes' =>
                  'Nada ouvido ainda. Comece por uma área e o recente aparece aqui.',
                _ => 'Favorite uma aula e ela aparece nesta lista.',
              }))
        else
          _itensSliver(filtradas.take(_limite).toList(), filtradas),
        if (filtradas.length > _limite)
          _caixa(Padding(
            padding: EdgeInsets.all(_margem),
            child: OutlinedButton(
              onPressed: () => setState(() => _limite += tamanhoChunkAudioaulas),
              child: Text('Mostrar mais ($_limite de ${filtradas.length})'),
            ),
          )),
      ];
    }
    final areas = catalogo.areas;
    final emAlta = _emAltaReal;
    return [
      // Em alta primeiro, carrossel encostando na direita sem
      // margem final, igual ao de Pilulas.
      _caixa(Column(children: [
        _tituloSecao('Em alta',
            icone: Icons.local_fire_department,
            subtitulo: 'As mais ouvidas por todos os alunos'),
        if (emAlta.isEmpty)
          Padding(
            padding: EdgeInsets.fromLTRB(_margem, 0, _margem, 8),
            child: const Text(
              'Ainda sem aulas ouvidas registradas. O Em Alta nasce das ouvidas de verdade.',
              style: TextStyle(color: _muted, fontSize: 13, height: 1.4),
            ),
          )
        else
        SizedBox(
          height: 132,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            cacheExtent: cacheCarrosselEstudos,
            physics: fisicaCarrosselEstudos,
            addAutomaticKeepAlives: false,
            padding: EdgeInsets.only(left: _margem),
            itemCount: emAlta.length > 12 ? 12 : emAlta.length,
            separatorBuilder: (_, __) => const SizedBox(width: 12),
            itemBuilder: (_, i) => SizedBox(
              width: 260,
              child: RepaintBoundary(
                  child: _cardAula(emAlta[i], emAlta)),
            ),
          ),
        ),
        _tituloSecao('Áreas do Direito',
            subtitulo: 'Escolha uma área e ouça por matéria',
            acao: TextButton(
              onPressed: () => _todasAreas(catalogo),
              child: const Row(mainAxisSize: MainAxisSize.min, children: [
                Text('Ver todos'),
                Icon(Icons.chevron_right, size: 18),
              ]),
            )),
        SizedBox(
          height: 212,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            // Cache curto, fisica unica e sem keepAlive: card fora
            // da tela sai da arvore e nao segura a rolagem.
            cacheExtent: cacheCarrosselEstudos,
            physics: fisicaCarrosselEstudos,
            addAutomaticKeepAlives: false,
            padding: EdgeInsets.only(left: _margem),
            itemCount: areas.length,
            separatorBuilder: (_, __) => const SizedBox(width: 12),
            itemBuilder: (_, i) =>
                RepaintBoundary(child: _cardArea(areas[i])),
          ),
        ),
        _tituloSecao('Explorar Catálogo',
            subtitulo:
                '${areas.length} áreas, toque para abrir as matérias'),
      ])),
      _gradeAreas(areas),
      if (continuar.isNotEmpty)
        _caixa(Column(children: [
          _tituloSecao('Continuar ouvindo',
              subtitulo: 'Retome de onde você parou neste aparelho'),
          SizedBox(
            height: 132,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              cacheExtent: cacheCarrosselEstudos,
              physics: fisicaCarrosselEstudos,
              addAutomaticKeepAlives: false,
              padding: EdgeInsets.only(left: _margem),
              itemCount: continuar.length,
              separatorBuilder: (_, __) => const SizedBox(width: 12),
              itemBuilder: (_, i) => SizedBox(
                width: 260,
                child: RepaintBoundary(
                    child: _cardAula(continuar[i], continuar)),
              ),
            ),
          ),
        ])),
      if (recentes.isNotEmpty)
        _caixa(Column(children: [
          _tituloSecao('Últimas Aulas Ouvidas',
              acao: TextButton(
                onPressed: () {
                  final antes = [..._local.recentes];
                  setState(() => _local.recentes.clear());
                  _salvar();
                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                    content: const Text('Últimas aulas limpas.'),
                    action: SnackBarAction(
                      label: 'Desfazer',
                      onPressed: () {
                        setState(() => _local.recentes
                          ..clear()
                          ..addAll(antes));
                        _salvar();
                      },
                    ),
                  ));
                },
                child: const Text('Limpar'),
              )),
          SizedBox(
            height: 132,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              cacheExtent: cacheCarrosselEstudos,
              physics: fisicaCarrosselEstudos,
              addAutomaticKeepAlives: false,
              padding: EdgeInsets.only(left: _margem),
              itemCount: recentes.length,
              separatorBuilder: (_, __) => const SizedBox(width: 12),
              itemBuilder: (_, i) => SizedBox(
                width: 220,
                child: RepaintBoundary(
                    child: _cardAula(recentes[i], recentes)),
              ),
            ),
          ),
        ])),
    ];
  }

  /// Grade de todas as areas, o Explorar Catalogo das Audioaulas:
  /// capa parada da area, nome inteiro e total de aulas.
  Widget _gradeAreas(List<AreaAudioaulasVacatio> areas) {
    final largura = MediaQuery.sizeOf(context).width;
    final colunas = largura >= 1024 ? 4 : (largura >= 640 ? 3 : 2);
    return SliverPadding(
      padding: EdgeInsets.fromLTRB(_margem, 0, _margem, 4),
      sliver: SliverGrid.builder(
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: colunas,
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          childAspectRatio: 0.92,
        ),
        addAutomaticKeepAlives: false,
        addRepaintBoundaries: false,
        itemCount: areas.length,
        itemBuilder: (_, i) =>
            RepaintBoundary(child: _cardArea(areas[i], preencher: true)),
      ),
    );
  }

  Widget _tituloSecao(String titulo,
          {String? subtitulo, Widget? acao, IconData? icone}) =>
      Padding(
        padding: EdgeInsets.fromLTRB(_margem, 28, _margem, 12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: TituloSecaoAudioEstudos(
                titulo: titulo,
                subtitulo: subtitulo,
                icone: icone ?? Icons.menu_book,
                cor: corAudioaulasVacatio,
              ),
            ),
            if (acao != null) acao,
          ],
        ),
      );

  Widget _cardArea(AreaAudioaulasVacatio area, {bool preencher = false}) {
    return Semantics(
      label:
          'Abrir ${area.nome}, ${formatarNumeroVacatio(area.total)} aulas',
      button: true,
      child: InkWell(
      key: Key('area-audioaulas-${area.nome}'),
      onTap: () => _abrirFolhaArea(area),
      borderRadius: BorderRadius.circular(20),
      child: Container(
        // Regra 701: na grade o card preenche a celula, sem
        // buraco a direita. No carrossel segue 160.
        width: preencher ? null : 160,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          color: _card,
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(children: [
          // Capa normal WebP, sem cena desenhada, ordem de Mason
          // em 2026-12-19. O nome da area assina a capa por cima.
          Expanded(
              child: CapaNormalAudioaula(area.nome, nomeNaCapa: true)),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(12, 9, 12, 10),
            color: _card,
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                      '${formatarNumeroVacatio(area.total)} aulas',
                      style:
                          const TextStyle(color: _muted, fontSize: 12)),
                ]),
          ),
        ]),
      ),
      ),
    );
  }

  void _todasAreas(CatalogoAudioaulasVacatio catalogo) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      isDismissible: true,
      enableDrag: true,
      showDragHandle: true,
      backgroundColor: _fundo,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (contexto) => SafeArea(
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(contexto).height * .82,
          ),
          child: ListView(
            shrinkWrap: true,
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
            children: [
              Row(children: [
                const Expanded(
                  child: Text('Todas as áreas',
                      style: TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.w700)),
                ),
                IconButton(
                  key: const Key('fechar-todas-areas-audioaulas'),
                  tooltip: 'Fechar',
                  onPressed: () => Navigator.pop(contexto),
                  style: IconButton.styleFrom(
                    fixedSize: const Size(40, 40),
                    backgroundColor: Colors.white.withValues(alpha: .08),
                    foregroundColor: Colors.white,
                  ),
                  icon: const Icon(Icons.close, size: 20),
                ),
              ]),
              const SizedBox(height: 12),
              for (var i = 0; i < catalogo.areas.length; i++) ...[
                ItemListaAudioEstudos(
                  titulo: catalogo.areas[i].nome,
                  subtitulo: catalogo.areas[i].descricao,
                  cor: corAudioaulasVacatio,
                  disponivel: true,
                  trailing: Text(
                    '${formatarNumeroVacatio(catalogo.areas[i].total)} aulas',
                    style: const TextStyle(
                        color: _muted,
                        fontSize: 12,
                        fontWeight: FontWeight.w400),
                  ),
                  chaveItem: Key('todas-areas-${catalogo.areas[i].nome}'),
                  onTap: () {
                    Navigator.pop(contexto);
                    _abrirFolhaArea(catalogo.areas[i]);
                  },
                ),
                const SizedBox(height: 8),
              ],
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _playlists(CatalogoAudioaulasVacatio catalogo,
      {String termo = '', bool telaDedicada = false}) {
    final alvo = normalizarAudio(termo.trim());
    final areas = catalogo.areas
        .where((a) => a.total > 0)
        .where((a) =>
            alvo.isEmpty ||
            normalizarAudio('${a.nome} ${a.descricao}')
                .contains(alvo))
        .toList();
    return [
        _caixa(_tituloSecao('Playlists de Estudo',
            subtitulo: 'Uma playlist por área, na ordem das matérias')),
        if (areas.isEmpty)
          _caixa(_vazio(
              'Nada encontrado',
              termo.trim().isEmpty
                  ? 'Nenhuma playlist pronta ainda.'
                  : 'Nada encontrado para "${termo.trim()}" em Playlist. Limpe a busca para ver tudo.')),
        SliverList.builder(
          addAutomaticKeepAlives: false,
          addRepaintBoundaries: false,
          itemCount: areas.length,
          itemBuilder: (context, i) {
            final area = areas[i];
            return RepaintBoundary(
                child: Padding(
            padding: EdgeInsets.fromLTRB(_margem, 0, _margem, 10),
            child: ListTile(
                tileColor: _card,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16)),
                leading: ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: SizedBox(
                      width: 48,
                      height: 58,
                      child: CapaNormalAudioaula(area.nome, larguraCache: 192)),
                ),
                title: Text(area.nome,
                    style: const TextStyle(
                        color: Colors.white, fontWeight: FontWeight.w400)),
                subtitle: Text(
                    '${formatarNumeroVacatio(area.total)} aulas · ${area.descricao}',
                    style: const TextStyle(color: _muted)),
                trailing: IconButton(
                  tooltip: 'Tocar ${area.nome}',
                  onPressed: () {
                    final aulas = catalogo.daArea(area.nome);
                    if (aulas.isNotEmpty) _tocar(aulas.first, aulas);
                  },
                  style: IconButton.styleFrom(
                      backgroundColor: corAudioaulasVacatio,
                      foregroundColor: Colors.white),
                  icon: const Icon(Icons.play_arrow),
                ),
                onTap: () {
                  if (telaDedicada) Navigator.of(context).pop();
                  setState(() {
                    _areaAberta = area.nome;
                    _temaAberto = null;
                  });
                },
            ),
            ));
          },
        ),
      ];
  }

  List<Widget> _listaSimples(
          String titulo, List<AulaAudioVacatio> aulas, String vazio,
          {VoidCallback? acaoVazio}) =>
      [
        _caixa(_tituloSecao(titulo,
            subtitulo: aulas.isEmpty
                ? null
                : '${formatarNumeroVacatio(aulas.length)} '
                    '${aulas.length == 1 ? 'aula' : 'aulas'} '
                    '${titulo == 'Baixados' ? 'neste aparelho' : titulo == 'Continuar ouvindo' ? 'em andamento' : 'favoritas'}')),
        if (aulas.isEmpty)
          _caixa(_vazio(
              titulo == 'Baixados'
                  ? 'Nenhum áudio baixado'
                  : 'Nenhum favorito ainda',
              vazio,
              acao: acaoVazio ??
                  () => setState(() => _aba = AbaAudioVacatio.explorar),
              rotuloAcao: 'Explorar audioaulas'))
        else ...[
          _itensSliver(aulas.take(_limite).toList(), aulas),
          // Regra 701: Favoritos e Baixados tambem mostram
          // mais, sem parar em 20 sem saida.
          if (aulas.length > _limite)
            _caixa(Padding(
              padding: EdgeInsets.all(_margem),
              child: OutlinedButton(
                onPressed: () =>
                    setState(() => _limite += tamanhoChunkAudioaulas),
                child: Text('Mostrar mais ($_limite de ${aulas.length})'),
              ),
            )),
        ],
      ];

  Widget _vazio(String titulo, String texto, {VoidCallback? acao, String? rotuloAcao}) => Padding(
        padding: const EdgeInsets.all(16),
        child: Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: .03),
              borderRadius: BorderRadius.circular(20)),
          child: Column(children: [
            const Icon(Icons.headphones, color: _muted, size: 36),
            const SizedBox(height: 10),
            Text(titulo,
                style: const TextStyle(
                    color: Colors.white, fontWeight: FontWeight.w700)),
            const SizedBox(height: 6),
            Text(texto,
                textAlign: TextAlign.center,
                style: const TextStyle(color: _muted, height: 1.4)),
            if (acao != null) ...[
              const SizedBox(height: 14),
              FilledButton(
                  onPressed: acao,
                  style: FilledButton.styleFrom(
                      backgroundColor: corAudioaulasVacatio),
                  child: Text(rotuloAcao ?? 'Explorar audioaulas')),
            ],
          ]),
        ),
      );

  Widget _caixa(Widget child) => SliverToBoxAdapter(child: child);

  /// Aulas por builder: so as visiveis e a margem de cache nascem.
  /// Antes, 60 cartoes eram montados de uma vez em cada lista.
  Widget _itensSliver(
          List<AulaAudioVacatio> aulas, List<AulaAudioVacatio> fila) =>
      SliverList.builder(
        addAutomaticKeepAlives: false,
        addRepaintBoundaries: false,
        itemCount: aulas.length,
        itemBuilder: (context, i) => Padding(
          padding: EdgeInsets.fromLTRB(_margem, 0, _margem, 10),
          child: RepaintBoundary(child: _cardAula(aulas[i], fila)),
        ),
      );

  /// Card da aula no item padrao de audio: play ou concluida,
  /// progresso fino, favorito no fim e menu com baixar,
  /// concluir, fila e detalhes preservados. Aula sem audio
  /// diz EM BREVE, sem play falso. Tocar ouve com a fila de
  /// quem chamou, igual antes.
  Widget _cardAula(AulaAudioVacatio aula, List<AulaAudioVacatio> fila) {
    final favorito = _local.favoritos.contains(aula.chave);
    final progresso = _local.progresso[aula.chave] ?? 0;
    final disponivel = aula.urlAudio.isNotEmpty;
    final atual = _atual?.chave == aula.chave;
    return ItemListaAudioEstudos(
      titulo: aula.titulo,
      subtitulo:
          '${aula.area}${aula.tema.isEmpty ? '' : ' · ${aula.tema}'}'
          '${_local.baixadas.contains(aula.chave) ? ' · Baixada' : ''}'
          '${progresso > 0 ? '\n${progresso >= 95 ? 'Concluída' : '$progresso% ouvido'}' : ''}',
      cor: corAudioaulasVacatio,
      disponivel: disponivel,
      concluido: progresso >= 95,
      progresso: progresso > 0 ? progresso / 100 : null,
      icone: atual ? Icons.graphic_eq : null,
      favorito: favorito,
      onFavorito: () => _alternarFavorito(aula),
      trailing: PopupMenuButton<String>(
        tooltip: 'Mais opções',
        color: _card,
        onSelected: (valor) {
          if (valor == 'baixar') _alternarBaixada(aula);
          if (valor == 'concluir') _alternarConcluida(aula);
          if (valor == 'fila') _adicionarFila(aula);
          if (valor == 'proxima') _adicionarFila(aula, proxima: true);
          if (valor == 'detalhes') _detalhesAula(aula, fila);
        },
        itemBuilder: (_) => [
          PopupMenuItem(
              value: 'baixar',
              child: Text(
                  _local.baixadas.contains(aula.chave)
                      ? 'Remover de Baixados'
                      : 'Salvar em Baixados',
                  style: const TextStyle(color: Colors.white))),
          PopupMenuItem(
              value: 'concluir',
              child: Text(
                  progresso >= 95
                      ? 'Desmarcar concluída'
                      : 'Marcar como concluída',
                  style: const TextStyle(color: Colors.white))),
          const PopupMenuItem(
              value: 'proxima',
              child: Text('Ouvir a seguir',
                  style: TextStyle(color: Colors.white))),
          const PopupMenuItem(
              value: 'fila',
              child: Text('Adicionar ao fim da fila',
                  style: TextStyle(color: Colors.white))),
          const PopupMenuItem(
              value: 'detalhes',
              child: Text('Detalhes da aula',
                  style: TextStyle(color: Colors.white))),
        ],
      ),
      onTap: disponivel ? () => _tocar(aula, fila) : null,
    );
  }

  Widget _buscaView(CatalogoAudioaulasVacatio catalogo) {
    var resultados = catalogo.buscar(_busca).where((a) {
      final p = _local.progresso[a.chave] ?? 0;
      return switch (_filtroBusca) {
        'favoritas' => _local.favoritos.contains(a.chave),
        'baixadas' => _local.baixadas.contains(a.chave),
        'nao_ouvidas' => p == 0,
        'em_andamento' => p > 0 && p < 95,
        'concluidas' => p >= 95,
        _ => true,
      };
    }).toList();
    if (_ordenacaoBusca == 'titulo') {
      resultados.sort((a, b) => normalizarAudio(a.titulo)
          .compareTo(normalizarAudio(b.titulo)));
    } else if (_ordenacaoBusca == 'area') {
      resultados.sort((a, b) =>
          '${a.area} ${a.tema} ${a.sequencia.toString().padLeft(6, '0')}'
              .compareTo(
                  '${b.area} ${b.tema} ${b.sequencia.toString().padLeft(6, '0')}'));
    }
    return CustomScrollView(
        controller: _rolagem,
        cacheExtent: cacheCarrosselEstudos,
        physics: fisicaCarrosselEstudos,
        slivers: [
      _caixa(Column(children: [
      SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
          child: Row(children: [
            BotaoVoltarEstudos(
                tooltip: 'Voltar para explorar',
                onPressed: () =>
                    setState(() => _aba = AbaAudioVacatio.explorar)),
            const SizedBox(width: 12),
            const Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Pesquisar Áudio Aulas',
                        style: TextStyle(
                            color: Colors.white,
                            fontSize: 20,
                            fontWeight: FontWeight.w700)),
                    Text('Matérias, temas e aulas do acervo',
                        style: TextStyle(color: _muted, fontSize: 12)),
                  ]),
            ),
          ]),
        ),
      ),
      Padding(
        padding: const EdgeInsets.all(16),
        child: BuscaListaAudioEstudos(
          controller: _buscaCtrl,
          focusNode: _buscaFocoPesquisar,
          dica: 'Buscar por matéria, tema ou aula',
          cor: corAudioaulasVacatio,
          chaveCampo: const Key('busca-audioaulas'),
          onChanged: _aoBuscarMaterias,
          onSubmitted: (valor) {
            _local.registrarBusca(valor);
            setState(() {});
          },
        ),
      ),
      if (_busca.trim().isNotEmpty) ...[
        SizedBox(
          height: 44,
          child: ListView(
            key: const Key('audioaulas-filtros-busca'),
            scrollDirection: Axis.horizontal,
            physics: fisicaCarrosselEstudos,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            children: [
              for (final (id, rotulo) in const [
                ('todas', 'Todas'),
                ('favoritas', 'Favoritas'),
                ('baixadas', 'Baixadas'),
                ('nao_ouvidas', 'Não ouvidas'),
                ('em_andamento', 'Em andamento'),
                ('concluidas', 'Concluídas'),
              ])
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(rotulo),
                    selected: _filtroBusca == id,
                    selectedColor: corAudioaulasVacatio,
                    backgroundColor: _card,
                    side: BorderSide.none,
                    showCheckmark: false,
                    labelStyle: const TextStyle(color: Colors.white),
                    onSelected: (_) => setState(() {
                      _filtroBusca = id;
                      _limite = tamanhoChunkAudioaulas;
                    }),
                  ),
                ),
              PopupMenuButton<String>(
                tooltip: 'Ordenar resultados',
                color: _card,
                initialValue: _ordenacaoBusca,
                onSelected: (v) => setState(() => _ordenacaoBusca = v),
                itemBuilder: (_) => const [
                  PopupMenuItem(
                      value: 'relevancia',
                      child: Text('Relevância',
                          style: TextStyle(color: Colors.white))),
                  PopupMenuItem(
                      value: 'titulo',
                      child: Text('Título de A a Z',
                          style: TextStyle(color: Colors.white))),
                  PopupMenuItem(
                      value: 'area',
                      child: Text('Área e matéria',
                          style: TextStyle(color: Colors.white))),
                ],
                child: const Chip(
                  avatar: Icon(Icons.sort, size: 16, color: Colors.white),
                  label: Text('Ordenar'),
                  backgroundColor: _card,
                  side: BorderSide.none,
                  labelStyle: TextStyle(color: Colors.white),
                ),
              ),
            ],
          ),
        ),
      ],
      if (_busca.trim().isEmpty) ...[
        if (_local.buscasRecentes.isNotEmpty) ...[
          _tituloSecao('Buscas recentes',
              acao: TextButton(
                onPressed: () {
                  setState(() => _local.buscasRecentes.clear());
                  _salvar();
                },
                child: const Text('Limpar'),
              )),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Wrap(spacing: 8, runSpacing: 8, children: [
              for (final termo in _local.buscasRecentes)
                ActionChip(
                  avatar: const Icon(Icons.history, size: 16),
                  label: Text(termo),
                  backgroundColor: _card,
                  side: BorderSide.none,
                  labelStyle: const TextStyle(color: Colors.white),
                  onPressed: () {
                      _buscaCtrl.text = termo;
                      setState(() => _busca = termo);
                    },
                ),
            ]),
          ),
        ],
        _tituloSecao('Pesquisas em alta'),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Wrap(spacing: 8, runSpacing: 8, children: [
            for (final termo in const [
              'Direito Penal',
              'Constitucional',
              'Trabalho',
              'Administrativo',
              'Filosofia',
              'Previdenciário',
            ])
              ActionChip(
                label: Text(termo),
                backgroundColor: _card,
                side: BorderSide.none,
                labelStyle: const TextStyle(color: Colors.white),
                onPressed: () {
                      _buscaCtrl.text = termo;
                      setState(() => _busca = termo);
                    },
              ),
          ]),
        ),
        _tituloSecao('Explorar por Área do Direito'),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Wrap(spacing: 10, runSpacing: 10, children: [
            for (final area
                in catalogo.areas.where((a) => a.total > 0).take(12))
              SizedBox(
                width: 160,
                child: InkWell(
                  onTap: () => _abrirFolhaArea(area),
                  borderRadius: BorderRadius.circular(16),
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                        color: _card,
                        borderRadius: BorderRadius.circular(16)),
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerLeft,
                            child: Text(area.nome,
                                maxLines: 1,
                                softWrap: false,
                                style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w400)),
                          ),
                          const SizedBox(height: 4),
                          Text(
                              '${formatarNumeroVacatio(area.total)} aulas, toque para abrir',
                              style:
                                  const TextStyle(color: _muted, fontSize: 11)),
                        ]),
                  ),
                ),
              ),
          ]),
        ),
      ] else if (resultados.isEmpty)
        _vazio('Nenhuma aula encontrada',
            'Tente termos mais genéricos ou limpe os filtros desta busca.',
            acao: () => setState(() {
                  _buscaCtrl.clear();
                  _busca = '';
                  _filtroBusca = 'todas';
                }),
            rotuloAcao: 'Limpar busca e filtros')
      ])),
      if (_busca.trim().isNotEmpty && resultados.isNotEmpty) ...[
        _caixa(_tituloSecao(
            '${formatarNumeroVacatio(resultados.length)} '
            '${resultados.length == 1 ? 'resultado' : 'resultados'}')),
        _itensSliver(resultados.take(_limite).toList(), resultados),
        if (resultados.length > _limite)
          _caixa(Padding(
            padding: const EdgeInsets.all(16),
            child: OutlinedButton(
              onPressed: () => setState(() => _limite += tamanhoChunkAudioaulas),
              child: Text('Mostrar mais ($_limite de ${resultados.length})'),
            ),
          )),
      ],
      _caixa(const SizedBox(height: 24)),
    ]);
  }

  /// Album da area: materias sao os capitulos, aulas sao as faixas.
  Widget _areaView(CatalogoAudioaulasVacatio catalogo, String area) {
    final temas = catalogo.temasDaArea(area);
    final aulas = catalogo.daArea(area);
    final concluidas =
        aulas.where((a) => (_local.progresso[a.chave] ?? 0) >= 95).length;
    final entradas = <Object>[
      for (final tema in temas) ...[
        tema,
        if (_temaAberto == tema.key) ...tema.value,
      ],
    ];
    return CustomScrollView(
        controller: _rolagem,
        cacheExtent: cacheCarrosselEstudos,
        physics: fisicaCarrosselEstudos,
        slivers: [
      _caixa(Column(children: [
      Container(
        color: const Color(0xFF070F1E),
        child: SafeArea(
          bottom: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 18),
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                BotaoVoltarEstudos(
                    tooltip: 'Voltar para audioaulas',
                    onPressed: () => setState(() {
                          _areaAberta = null;
                          _temaAberto = null;
                        })),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(area,
                            style: const TextStyle(
                                color: Colors.white,
                                fontSize: 21,
                                fontWeight: FontWeight.w700)),
                        Text(
                            '${temas.length} matérias · ${formatarNumeroVacatio(aulas.length)} aulas'
                            '${concluidas > 0 ? ' · $concluidas concluídas' : ''}',
                            style:
                                const TextStyle(color: _muted, fontSize: 12)),
                      ]),
                ),
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: SizedBox(
                      width: 86,
                      height: 68,
                      child: CapaNormalAudioaula(area, larguraCache: 344)),
                ),
              ]),
              const SizedBox(height: 14),
              if (aulas.isNotEmpty) ...[
                ProgressoListaAudioEstudos(
                  texto: concluidas == 0
                      ? 'Nenhuma aula concluída nesta área ainda'
                      : '$concluidas de ${aulas.length} aulas concluídas',
                  fracao: concluidas / aulas.length,
                  percentual: (concluidas / aulas.length * 100).round(),
                  cor: corAudioaulasVacatio,
                ),
                const SizedBox(height: 12),
              ],
              FilledButton.icon(
                onPressed: aulas.isEmpty
                    ? null
                    : () {
                        final proxima = aulas.firstWhere(
                            (a) => (_local.progresso[a.chave] ?? 0) < 95,
                            orElse: () => aulas.first);
                        _tocar(proxima, aulas);
                      },
                style: FilledButton.styleFrom(
                    backgroundColor: corAudioaulasVacatio,
                    foregroundColor: Colors.white),
                icon: const Icon(Icons.play_arrow),
                label: Text(concluidas == 0 ? 'Ouvir a área na ordem' : 'Continuar a área'),
              ),
            ]),
          ),
        ),
      ),
      _tituloSecao('Selecione uma matéria (${temas.length})'),
      ])),
      SliverList.builder(
        addAutomaticKeepAlives: false,
        addRepaintBoundaries: false,
        itemCount: entradas.length,
        itemBuilder: (context, i) {
          final entrada = entradas[i];
          if (entrada is AulaAudioVacatio) {
            final temaAberto = temas.firstWhere((t) => t.key == _temaAberto);
            return Padding(
              padding: EdgeInsets.fromLTRB(_margem, 0, _margem, 10),
              child: RepaintBoundary(
                  child: _cardAula(entrada, temaAberto.value)),
            );
          }
          final tema = entrada as MapEntry<String, List<AulaAudioVacatio>>;
          final concluidasTema = tema.value
              .where((a) => (_local.progresso[a.chave] ?? 0) >= 95)
              .length;
          return Padding(
            padding: EdgeInsets.fromLTRB(_margem, 0, _margem, 8),
            child: ItemListaAudioEstudos(
              titulo: tema.key.replaceFirst(RegExp(r'^\d+\.\s*'), ''),
              subtitulo:
                  '${tema.value.length} aulas'
                  '${concluidasTema == 0 ? '' : ' · $concluidasTema concluídas'}',
              cor: corAudioaulasVacatio,
              icone: _temaAberto == tema.key
                  ? Icons.expand_less
                  : Icons.expand_more,
              concluido:
                  tema.value.isNotEmpty && concluidasTema == tema.value.length,
              progresso: tema.value.isEmpty || concluidasTema == 0
                  ? null
                  : concluidasTema / tema.value.length,
              trailing: IconButton(
                tooltip: 'Ouvir a matéria',
                onPressed: tema.value.isEmpty
                    ? null
                    : () => _tocar(tema.value.first, tema.value),
                icon: const Icon(Icons.play_circle_fill,
                    color: corAudioaulasClaraVacatio, size: 30),
              ),
              onTap: () => setState(() =>
                  _temaAberto = _temaAberto == tema.key ? null : tema.key),
            ),
          );
        },
      ),
      _caixa(const SizedBox(height: 24)),
    ]);
  }
}

/// Tela nova dedicada de atalho do Aprenda em audio, ordem de
/// Wesley em 2026-12-23: atalho abaixo da busca abre tela nova
/// com titulo, voltar e busca propria, nunca a mesma tela nem
/// folha. Conteudo e estado vazio honesto vem de quem chama,
/// com os mesmos dados reais de conta, progresso e player.
/// Tocar num item volta para a tela de origem e so entao roda
/// a acao, igual ao comportamento anterior, para o player e a
/// navegacao de destino nascerem da origem.
Future<void> _abrirTelaAtalhoAprendaAudio(
  BuildContext context, {
  required String chave,
  required String titulo,
  required String descricao,
  required IconData icone,
  required Color cor,
  List<ItemFolhaAtalhoAprendaAudio> itens = const [],
  String textoVazio = '',
}) {
  return Navigator.of(context).push<void>(
    MaterialPageRoute<void>(
      settings: RouteSettings(name: 'atalho-$chave'),
      builder: (_) => _TelaAtalhoAprendaAudio(
        chave: chave,
        titulo: titulo,
        descricao: descricao,
        icone: icone,
        cor: cor,
        itens: itens,
        textoVazio: textoVazio,
      ),
    ),
  );
}

String _normalizarBuscaTelaAtalho(String texto) {
  const trocas = {
    'á': 'a', 'à': 'a', 'â': 'a', 'ã': 'a', 'ä': 'a',
    'é': 'e', 'è': 'e', 'ê': 'e', 'ë': 'e',
    'í': 'i', 'ì': 'i', 'î': 'i', 'ï': 'i',
    'ó': 'o', 'ò': 'o', 'ô': 'o', 'õ': 'o', 'ö': 'o',
    'ú': 'u', 'ù': 'u', 'û': 'u', 'ü': 'u',
    'ç': 'c', 'ñ': 'n',
  };
  final limpo = StringBuffer();
  for (final letra in texto.toLowerCase().split('')) {
    limpo.write(trocas[letra] ?? letra);
  }
  return limpo.toString();
}

class _TelaAtalhoAprendaAudio extends StatefulWidget {
  const _TelaAtalhoAprendaAudio({
    required this.chave,
    required this.titulo,
    required this.descricao,
    required this.icone,
    required this.cor,
    required this.itens,
    required this.textoVazio,
  });

  final String chave;
  final String titulo;
  final String descricao;
  final IconData icone;
  final Color cor;
  final List<ItemFolhaAtalhoAprendaAudio> itens;
  final String textoVazio;

  @override
  State<_TelaAtalhoAprendaAudio> createState() =>
      _TelaAtalhoAprendaAudioState();
}

class _TelaAtalhoAprendaAudioState extends State<_TelaAtalhoAprendaAudio> {
  final _buscaCtrl = TextEditingController();
  String _termo = '';

  @override
  void dispose() {
    _buscaCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final termo = _normalizarBuscaTelaAtalho(_termo.trim());
    final filtrados = termo.isEmpty
        ? widget.itens
        : widget.itens
              .where(
                (item) => _normalizarBuscaTelaAtalho(
                  '${item.titulo} ${item.subtitulo}',
                ).contains(termo),
              )
              .toList();
    return Scaffold(
      key: Key('tela-atalho-aprenda-audio-${widget.chave}'),
      backgroundColor: _fundo,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 860),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 20, 0),
                  child: Row(
                    children: [
                      BotaoVoltarEstudos(
                        key: Key('voltar-tela-atalho-${widget.chave}'),
                        onPressed: () => Navigator.of(context).maybePop(),
                      ),
                      const SizedBox(width: 12),
                      Icon(widget.icone, color: widget.cor, size: 28),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          widget.titulo,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 22,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      if (widget.itens.isNotEmpty)
                        Text(
                          '${filtrados.length} de ${widget.itens.length}',
                          style: const TextStyle(
                            color: _muted,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w400,
                          ),
                        ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
                  child: Text(
                    widget.descricao,
                    style: const TextStyle(
                      color: _muted,
                      fontSize: 13.5,
                      height: 1.45,
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 4),
                  child: BuscaListaAudioEstudos(
                    controller: _buscaCtrl,
                    dica: 'Buscar em ${widget.titulo}',
                    cor: widget.cor,
                    chaveCampo: Key('busca-tela-atalho-${widget.chave}'),
                    chaveLimpar:
                        Key('limpar-busca-tela-atalho-${widget.chave}'),
                    onChanged: (valor) => setState(() => _termo = valor),
                  ),
                ),
                Expanded(
                  child: filtrados.isEmpty
                      ? Padding(
                          padding: const EdgeInsets.fromLTRB(20, 36, 20, 20),
                          child: Text(
                            widget.itens.isEmpty
                                ? (widget.textoVazio.isEmpty
                                      ? 'Nada aqui ainda.'
                                      : widget.textoVazio)
                                : 'Nada encontrado para "${_termo.trim()}" em ${widget.titulo}. Limpe a busca para ver tudo.',
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              color: _muted,
                              height: 1.45,
                            ),
                          ),
                        )
                      : ListView.builder(
                          padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
                          itemCount: filtrados.length,
                          itemBuilder: (contexto, i) {
                            final item = filtrados[i];
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 8),
                              child: ItemListaAudioEstudos(
                                titulo: item.titulo,
                                subtitulo: item.subtitulo,
                                cor: item.cor ?? widget.cor,
                                icone: item.icone,
                                trailing: item.onTap == null
                                    ? const SizedBox.shrink()
                                    : const Icon(
                                        Icons.chevron_right,
                                        color: _muted,
                                      ),
                                onTap: item.onTap == null
                                    ? null
                                    : () {
                                        Navigator.of(contexto).pop();
                                        item.onTap!();
                                      },
                              ),
                            );
                          },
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

/// Tela nova dedicada de Explorar, Mais Ouvidas, Playlist e
/// Baixados, ordem de Wesley em 2026-12-23: abrem tela nova
/// a partir do Desempenho com titulo, voltar e
/// busca propria, nunca trocam a aba da mesma tela. O corpo
/// reaproveita os cartoes reais da origem e a revisao faz a
/// tela acompanhar favorito, progresso e fila sem perder o
/// player que mora na origem.
class _TelaAtalhoMateriasRica extends StatefulWidget {
  const _TelaAtalhoMateriasRica({
    required this.chave,
    required this.titulo,
    required this.descricao,
    required this.icone,
    required this.revisao,
    required this.slivers,
  });

  final String chave;
  final String titulo;
  final String descricao;
  final IconData icone;
  final ValueNotifier<int> revisao;
  final List<Widget> Function(String termo) slivers;

  @override
  State<_TelaAtalhoMateriasRica> createState() =>
      _TelaAtalhoMateriasRicaState();
}

class _TelaAtalhoMateriasRicaState extends State<_TelaAtalhoMateriasRica> {
  final _buscaCtrl = TextEditingController();
  String _termo = '';

  @override
  void dispose() {
    _buscaCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      key: Key('tela-atalho-aprenda-audio-${widget.chave}'),
      backgroundColor: _fundo,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1120),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 20, 0),
                  child: Row(
                    children: [
                      BotaoVoltarEstudos(
                        key: Key('voltar-tela-atalho-${widget.chave}'),
                        onPressed: () => Navigator.of(context).maybePop(),
                      ),
                      const SizedBox(width: 12),
                      Icon(
                        widget.icone,
                        color: corAudioaulasVacatio,
                        size: 28,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          widget.titulo,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 22,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
                  child: Text(
                    widget.descricao,
                    style: const TextStyle(
                      color: _muted,
                      fontSize: 13.5,
                      height: 1.45,
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 4),
                  child: BuscaListaAudioEstudos(
                    controller: _buscaCtrl,
                    dica: 'Buscar em ${widget.titulo}',
                    cor: corAudioaulasVacatio,
                    chaveCampo: Key('busca-tela-atalho-${widget.chave}'),
                    chaveLimpar:
                        Key('limpar-busca-tela-atalho-${widget.chave}'),
                    onChanged: (valor) => setState(() => _termo = valor),
                  ),
                ),
                Expanded(
                  child: ListenableBuilder(
                    listenable: widget.revisao,
                    builder: (_, _) => CustomScrollView(
                      scrollCacheExtent: const ScrollCacheExtent.pixels(
                        cacheCarrosselEstudos,
                      ),
                      physics: fisicaCarrosselEstudos,
                      slivers: [
                        ...widget.slivers(_termo.trim()),
                        _caixaTelaAtalhoMaterias(const SizedBox(height: 24)),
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
  }
}

Widget _caixaTelaAtalhoMaterias(Widget child) =>
    SliverToBoxAdapter(child: child);
