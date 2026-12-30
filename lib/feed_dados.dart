import 'estudos_dados.dart' show buscarTabela;
import 'registro_erros.dart';
// Dados leves do Feed usados no Inicio, separados de feed.dart
// na leva deferred de 2026-12-23: a noticia do dia do Inicio
// nao arrasta a tela inteira de noticias para a abertura.
import 'dart:convert';

import 'package:flutter/painting.dart' show WebHtmlElementStrategy;
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'main.dart' show supabaseAnonKey;

const _semanas = ['DOM', 'SEG', 'TER', 'QUA', 'QUI', 'SEX', 'SÁB'];
const _meses = [
  'JAN', 'FEV', 'MAR', 'ABR', 'MAI', 'JUN',
  'JUL', 'AGO', 'SET', 'OUT', 'NOV', 'DEZ'
];
const _mesesCurtos = [
  'jan', 'fev', 'mar', 'abr', 'mai', 'jun',
  'jul', 'ago', 'set', 'out', 'nov', 'dez'
];
const _mesesLongos = [
  'Janeiro', 'Fevereiro', 'Março', 'Abril', 'Maio', 'Junho',
  'Julho', 'Agosto', 'Setembro', 'Outubro', 'Novembro', 'Dezembro'
];
const _semanasLongas = [
  'Domingo', 'Segunda-Feira', 'Terça-Feira', 'Quarta-Feira',
  'Quinta-Feira', 'Sexta-Feira', 'Sábado'
];

String _s(Object? v) => v?.toString().trim() ?? '';

/// Host de cada fonte, para resolver capa gravada como caminho
/// relativo, por exemplo /wp-content/uploads/capa.webp.
const _hostsFonteFeed = {
  'migalhas': 'https://www.migalhas.com.br',
  'gran_oab': 'https://oab.grancursosonline.com.br',
  'gran_concursos': 'https://blog.grancursosonline.com.br',
};

String _decodificarEntidadesFeed(String v) {
  var texto = v
      .replaceAll('&amp;', '&')
      .replaceAll('&quot;', '"')
      .replaceAll('&apos;', "'")
      .replaceAll('&lt;', '<')
      .replaceAll('&gt;', '>');
  texto = texto.replaceAllMapped(RegExp(r'&#(\d+);'), (m) {
    final codigo = int.tryParse(m.group(1) ?? '');
    return codigo == null ? m.group(0)! : String.fromCharCode(codigo);
  });
  return texto;
}

Uri? _baseCapaFeed(String link, String fonte) {
  final doLink = Uri.tryParse(link.trim());
  if (doLink != null && doLink.host.isNotEmpty) return doLink;
  final host = _hostsFonteFeed[fonte.trim()];
  return host == null ? null : Uri.parse('$host/');
}

/// Normaliza a capa da noticia para uma URL https exibivel.
///
/// A coluna real da tabela e imagem_url, mas o valor gravado pela
/// funcao do feed pode vir relativo, sem protocolo, em http, com
/// entidade HTML, como srcset, dentro de mapa do tipo enclosure ou
/// media, ou numa lista. Sem normalizar, o desktop descartava tudo
/// que nao comecava com http e o mobile tentava carregar caminho
/// relativo, que nunca resolve. Valor vazio ou invalido devolve
/// null, sem inventar capa.
String? normalizarCapaNoticiaFeed(Object? valor,
    {String link = '', String fonte = ''}) {
  if (valor is List) {
    for (final item in valor) {
      final capa = normalizarCapaNoticiaFeed(item, link: link, fonte: fonte);
      if (capa != null) return capa;
    }
    return null;
  }
  if (valor is Map) {
    for (final chave in const [
      'url', 'src', 'href', '@url', 'link', 'content', 'medium', 'imagem_url',
      'capa_url', 'thumbnail', 'og_image'
    ]) {
      final capa =
          normalizarCapaNoticiaFeed(valor[chave], link: link, fonte: fonte);
      if (capa != null) return capa;
    }
    return null;
  }
  var url = _decodificarEntidadesFeed(_s(valor)).trim();
  if (url.length >= 2 &&
      ((url.startsWith('"') && url.endsWith('"')) ||
          (url.startsWith("'") && url.endsWith("'")))) {
    url = url.substring(1, url.length - 1).trim();
  }
  final minuscula = url.toLowerCase();
  if (url.isEmpty ||
      minuscula == 'null' ||
      minuscula == 'undefined' ||
      minuscula.startsWith('data:') ||
      minuscula.startsWith('javascript:')) {
    return null;
  }
  url = url.replaceAll('\\', '/');
  // Srcset gravado inteiro: fica o primeiro candidato.
  if (RegExp(r'\s+\d+[wx](,|$)').hasMatch(url)) {
    url = url.split(RegExp(r'\s+')).first;
  }
  url = url.replaceAll(' ', '%20');
  if (url.startsWith('//')) {
    url = 'https:$url';
  } else if (minuscula.startsWith('http://')) {
    // http em pagina https e bloqueado como conteudo misto.
    url = 'https://${url.substring(7)}';
  } else if (!minuscula.startsWith('https://')) {
    if (RegExp(r'^[a-zA-Z0-9-]+(\.[a-zA-Z0-9-]+)+(/|$)').hasMatch(url)) {
      url = 'https://$url';
    } else {
      final base = _baseCapaFeed(link, fonte);
      if (base == null) return null;
      url = base.resolve(url).toString();
    }
  }
  final uri = Uri.tryParse(url);
  if (uri == null || uri.scheme != 'https' || !uri.host.contains('.')) {
    return null;
  }
  return url;
}

bool _capaEmbutidaDescartavel(String url) {
  final u = url.toLowerCase();
  return u.contains('whatsapp') ||
      u.contains('emoji') ||
      u.contains('gravatar') ||
      u.contains('/avatar') ||
      u.contains('spacer') ||
      u.contains('pixel.gif') ||
      u.contains('logo-') ||
      u.contains('/logo');
}

/// Le a capa de uma linha da tabela ou do cache, aceitando a
/// coluna real imagem_url e os nomes alternativos provaveis que a
/// funcao do feed pode gravar. O RSS do Gran nao traz enclosure nem
/// thumbnail, a imagem vai dentro do conteudo, entao a ultima
/// reserva e a primeira imagem real embutida no resumo ou no
/// conteudo que ja veio na linha, pulando logo e icone. Sem capa
/// real, devolve null e a tela mostra a reserva elegante.
String? capaNoticiaFeedDeLinha(Map<String, dynamic> r) {
  final link = _s(r['link'] ?? r['url'] ?? r['permalink']);
  final fonte = _s(r['fonte'] ?? r['source']);
  for (final campo in const [
    'imagem_url', 'imagemUrl', 'imagem', 'capa_url', 'capaUrl', 'capa',
    'thumbnail_url', 'thumbnail', 'thumb_url', 'thumb', 'og_image',
    'ogImage', 'image_url', 'imageUrl', 'image', 'foto_url', 'foto',
    'media_url', 'media', 'enclosure', 'featured_image', 'featured_media'
  ]) {
    final capa = normalizarCapaNoticiaFeed(r[campo], link: link, fonte: fonte);
    if (capa != null) return capa;
  }
  final padrao = RegExp(
      r'!\[[^\]]*\]\(([^)\s]+)[^)]*\)|<img[^>]+src=["\x27]([^"\x27]+)');
  for (final campo in const [
    'resumo', 'descricao', 'description', 'conteudo_md', 'conteudo', 'content'
  ]) {
    final texto = _s(r[campo]);
    if (texto.isEmpty) continue;
    for (final achado in padrao.allMatches(texto)) {
      final capa = normalizarCapaNoticiaFeed(
          achado.group(1) ?? achado.group(2),
          link: link,
          fonte: fonte);
      if (capa != null && !_capaEmbutidaDescartavel(capa)) return capa;
    }
  }
  return null;
}

/// Imagem da capa com reserva enquanto carrega e se falhar.
///
/// Na web, o padrao do Image.network e buscar os bytes, e host
/// externo sem cabecalho CORS, como Migalhas e Gran, bloqueia essa
/// busca e a capa some mesmo existindo. Com fallback, o Flutter
/// mostra a imagem num elemento img do navegador, que nao precisa
/// de CORS, igual ao img do Vacatio real. No Android e no iOS a
/// opcao nao muda nada.
Widget imagemCapaFeed(String? url,
    {required Widget reserva, int larguraCache = 1080}) {
  if (url == null || url.isEmpty) return reserva;
  return Image.network(url,
      cacheWidth: larguraCache,
      fit: BoxFit.cover,
      webHtmlElementStrategy: WebHtmlElementStrategy.fallback,
      loadingBuilder: (_, filho, progresso) =>
          progresso == null ? filho : reserva,
      errorBuilder: (_, __, ___) => reserva);
}

String ymdFeed(DateTime d) =>
    '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

/// Faixa de dias: hoje e os 6 dias anteriores (7 dias simétricos).
List<DateTime> diasFeed(DateTime agora) =>
    [for (var i = 0; i < 7; i++) DateTime(agora.year, agora.month, agora.day - i)];

String rotuloDiaFeed(DateTime dia, DateTime agora) =>
    ymdFeed(dia) == ymdFeed(agora) ? 'HOJE' : _semanas[dia.weekday % 7];

String dataCompletaFeed(DateTime d) =>
    '${_semanasLongas[d.weekday % 7]}, ${d.day} de ${_mesesLongos[d.month - 1]} de ${d.year}';

String horaFeed(DateTime d) =>
    '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';

/// Formato do destaque: "16 dez · 14:32".
String dataHoraFeed(DateTime d) =>
    '${d.day} ${_mesesCurtos[d.month - 1]} · ${horaFeed(d)}';

class NoticiaFeed {
  const NoticiaFeed({
    required this.id,
    required this.titulo,
    this.resumo = '',
    this.imagemUrl,
    this.categoria = 'Notícia Jurídica',
    this.link = '',
    this.fonte = 'migalhas',
    required this.dataPublicacao,
  });

  /// Id no formato do real: "<fonte>:<uuid>".
  final String id;
  final String titulo;
  final String resumo;
  final String? imagemUrl;
  final String categoria;
  final String link;

  /// migalhas, gran_oab ou gran_concursos, como no APP.PRIME.
  final String fonte;
  final DateTime dataPublicacao;

  String get idBanco => id.contains(':') ? id.split(':').last : id;

  /// Capa pronta para exibir, normalizada mesmo quando a noticia
  /// foi montada direto ou veio de cache antigo sem normalizar.
  String? get capa =>
      normalizarCapaNoticiaFeed(imagemUrl, link: link, fonte: fonte);

  Map<String, dynamic> paraCache() => {
        'id': idBanco,
        'titulo': titulo,
        'resumo': resumo,
        'imagem_url': capa,
        'categoria': categoria,
        'link': link,
        'fonte': fonte,
        'data_publicacao': dataPublicacao.toIso8601String(),
      };

  String get rotuloFonte => switch (fonte) {
        'gran_oab' => 'OAB',
        'gran_concursos' => 'Concursos',
        _ => 'Jurídica',
      };

  factory NoticiaFeed.deLinha(Map<String, dynamic> r) => NoticiaFeed(
        id: '${_s(r['fonte']).isEmpty ? 'migalhas' : _s(r['fonte'])}:${_s(r['id'])}',
        titulo: _s(r['titulo']),
        resumo: _s(r['resumo']),
        imagemUrl: capaNoticiaFeedDeLinha(r),
        categoria: _s(r['categoria']).isEmpty
            ? 'Notícia Jurídica'
            : _s(r['categoria']),
        link: _s(r['link']),
        fonte: _s(r['fonte']).isEmpty ? 'migalhas' : _s(r['fonte']),
        dataPublicacao:
            DateTime.tryParse(_s(r['data_publicacao']))?.toLocal() ??
                DateTime.now(),
      );
}

/// Janela do feed: no maximo 15 dias, ordem de Mason. A funcao no
/// Supabase Estudos apaga as antigas, aqui a lista tambem corta.
const janelaFeedDias = 15;

/// Alternancia abaixo da data, igual ao Vacatio: Todas mostra o
/// conjunto inteiro e cada area mostra so a sua fonte. Juridicas
/// e o Migalhas, Concursos e o Gran Concursos e OAB e o Gran OAB.
enum AreaNoticiaFeed { todas, juridicas, concursos, oab }

extension AreaNoticiaFeedX on AreaNoticiaFeed {
  String get rotulo => switch (this) {
        AreaNoticiaFeed.todas => 'Todas',
        AreaNoticiaFeed.juridicas => 'Jurídicas',
        AreaNoticiaFeed.concursos => 'Concursos',
        AreaNoticiaFeed.oab => 'OAB',
      };

  String? get fonte => switch (this) {
        AreaNoticiaFeed.todas => null,
        AreaNoticiaFeed.juridicas => 'migalhas',
        AreaNoticiaFeed.concursos => 'gran_concursos',
        AreaNoticiaFeed.oab => 'gran_oab',
      };

  bool aceita(NoticiaFeed noticia) =>
      fonte == null || noticia.fonte == fonte;
}

/// Ordem da aba Todas, regra 522 de Wesley: ciclo de 4, duas
/// Juridicas mais recentes, uma de Concursos mais recente, uma
/// da OAB mais recente se tiver, depois recomeça. Dentro de cada
/// tipo sempre da mais recente para a mais antiga, sem repetir.
/// Tipo que acaba ou nao tem naquele dia e pulado e o ciclo
/// continua com os que restam, sem buraco na lista.
List<NoticiaFeed> ordenarNoticiasTodasFeed(List<NoticiaFeed> lista) {
  int recentePrimeiro(NoticiaFeed a, NoticiaFeed b) {
    final d = b.dataPublicacao.compareTo(a.dataPublicacao);
    return d != 0 ? d : b.id.compareTo(a.id);
  }

  final filas = <String, List<NoticiaFeed>>{
    'migalhas': [],
    'gran_concursos': [],
    'gran_oab': [],
  };
  for (final noticia in lista) {
    // Fonte desconhecida cai em Juridicas, mesmo rotulo da tela.
    final chave = filas.containsKey(noticia.fonte)
        ? noticia.fonte
        : 'migalhas';
    filas[chave]!.add(noticia);
  }
  for (final fila in filas.values) {
    fila.sort(recentePrimeiro);
  }
  const ciclo = ['migalhas', 'migalhas', 'gran_concursos', 'gran_oab'];
  final ordenadas = <NoticiaFeed>[];
  var restam = lista.length;
  while (restam > 0) {
    for (final fonte in ciclo) {
      final fila = filas[fonte]!;
      if (fila.isEmpty) continue;
      ordenadas.add(fila.removeAt(0));
      restam--;
    }
  }
  return ordenadas;
}

/// Filtro por dia: '' = todas as datas dentro da janela de 15 dias.
/// Aba Todas sai no ciclo da regra 522, abas puras saem so do
/// proprio tipo, mais recente primeiro. alternarTodas false e
/// para quem quer a mais recente pura, como a noticia do Inicio.
List<NoticiaFeed> filtrarNoticiasFeed(List<NoticiaFeed> todas, String dia,
    {DateTime? agora,
    AreaNoticiaFeed area = AreaNoticiaFeed.todas,
    bool alternarTodas = true}) {
  final corte = (agora ?? DateTime.now())
      .subtract(const Duration(days: janelaFeedDias));
  final recentes = todas
      .where((n) => !n.dataPublicacao.isBefore(corte))
      .where(area.aceita)
      .toList();
  final lista = dia.isEmpty
      ? recentes
      : recentes.where((n) => ymdFeed(n.dataPublicacao) == dia).toList();
  lista.sort((a, b) {
    final d = b.dataPublicacao.compareTo(a.dataPublicacao);
    return d != 0 ? d : b.id.compareTo(a.id);
  });
  if (area == AreaNoticiaFeed.todas && alternarTodas) {
    return ordenarNoticiasTodasFeed(lista);
  }
  return lista;
}

/// Select da listagem mobile. conteudo_md entra porque imagem_url
/// pode vir vazia e a capa estar na primeira imagem do conteudo,
/// caso real das 30 linhas conferidas. Sem ele, capaNoticiaFeedDeLinha
/// nao tem de onde extrair e a miniatura esquerda cai no icone.
const selectNoticiasFeed =
    'id, titulo, resumo, imagem_url, categoria, link, data_publicacao, fonte, conteudo_md';

/// Reserva para banco ainda sem a coluna fonte, mantendo conteudo_md
/// para a capa continuar saindo do conteudo.
const selectNoticiasFeedSemFonte =
    'id, titulo, resumo, imagem_url, categoria, link, data_publicacao, conteudo_md';

/// Teto da listagem mobile. Caiu de 120 para 60 porque agora cada
/// linha traz conteudo_md: 60 e o dobro das 30 linhas atuais da
/// tabela, cobre a faixa de 5 dias com folga e corta pela metade
/// o peso da resposta. O conteudo e descartado apos extrair a
/// capa, e o cache guarda so a URL dela.
const limiteNoticiasFeed = 60;

/// Teto por fonte na consulta separada. Tres consultas de 20
/// mantem o mesmo total de 60, mas nenhuma fonte frequente ocupa
/// a lista inteira e empurra Migalhas ou OAB para fora.
const limiteNoticiasFeedPorFonte = 20;
const fontesNoticiasFeed = ['migalhas', 'gran_concursos', 'gran_oab'];

/// Consulta na tabela noticias_juridicas, deduplicadas por link.
/// Pede a coluna fonte para separar Migalhas, Gran OAB e Gran
/// Concursos; se o banco atual ainda nao tiver a coluna, repete
/// sem ela em vez de quebrar.
class FeedSemChavePublica implements Exception {
  const FeedSemChavePublica();
}

/// Noticia do Inicio: so a manchete mais recente, consulta leve
/// sem conteudo_md. Antes o Inicio baixava as 60 noticias com o
/// conteudo integral para mostrar um titulo de uma linha.
Future<NoticiaFeed?> carregarNoticiaMaisRecenteFeed() async {
  if (supabaseAnonKey.isEmpty) throw const FeedSemChavePublica();
  const leve =
      'id, titulo, resumo, imagem_url, categoria, link, data_publicacao, fonte';
  const leveSemFonte =
      'id, titulo, resumo, imagem_url, categoria, link, data_publicacao';
  List<Map<String, dynamic>> rows;
  try {
    rows = await buscarTabela('noticias_juridicas',
        select: leve,
        ordem: 'data_publicacao',
        descendente: true,
        limite: 10);
  } catch (_) {
    rows = await buscarTabela('noticias_juridicas',
        select: leveSemFonte,
        ordem: 'data_publicacao',
        descendente: true,
        limite: 10);
  }
  final lista = filtrarNoticiasFeed(
      rows.map(NoticiaFeed.deLinha).where((n) => n.titulo.isNotEmpty).toList(),
      '',
      alternarTodas: false);
  if (lista.isEmpty) return null;
  final hoje = DateTime.now();
  return lista.firstWhere(
    (n) =>
        n.dataPublicacao.year == hoje.year &&
        n.dataPublicacao.month == hoje.month &&
        n.dataPublicacao.day == hoje.day,
    orElse: () => lista.first,
  );
}

Future<List<NoticiaFeed>> carregarNoticiasFeed() async {
  if (supabaseAnonKey.isEmpty) throw const FeedSemChavePublica();
  List<Map<String, dynamic>> rows;
  try {
    final porFonte = await Future.wait([
      for (final fonte in fontesNoticiasFeed)
        buscarTabela('noticias_juridicas',
            select: selectNoticiasFeed,
            ordem: 'data_publicacao',
            descendente: true,
            filtros: {'fonte': fonte},
            limite: limiteNoticiasFeedPorFonte),
    ]);
    rows = [for (final parte in porFonte) ...parte];
  } catch (_) {
    rows = await buscarTabela('noticias_juridicas',
        select: selectNoticiasFeedSemFonte,
        ordem: 'data_publicacao',
        descendente: true,
        limite: limiteNoticiasFeed);
  }
  final vistos = <String>{};
  return rows
      .map(NoticiaFeed.deLinha)
      .where((n) => n.titulo.isNotEmpty)
      .where((n) => n.link.isEmpty || vistos.add(n.link))
      .toList();
}

// v2: cache antigo podia guardar noticia sem capa normalizada.
const _chaveCacheFeed = 'noticias_cache_v2';

Future<void> salvarCacheFeed(List<NoticiaFeed> lista) async {
  try {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
        _chaveCacheFeed, jsonEncode(lista.map((n) => n.paraCache()).toList()));
  } catch (erro, stack) { registrarErroEstudos(erro, stack, 'feed'); }
}

Future<List<NoticiaFeed>> lerCacheFeed() async {
  try {
    final prefs = await SharedPreferences.getInstance();
    final bruto = prefs.getString(_chaveCacheFeed);
    if (bruto == null || bruto.isEmpty) return const [];
    return (jsonDecode(bruto) as List)
        .whereType<Map>()
        .map((e) => NoticiaFeed.deLinha(Map<String, dynamic>.from(e)))
        .where((n) => n.titulo.isNotEmpty)
        .toList();
  } catch (_) {
    return const [];
  }
}

typedef CarregadorFeed = Future<List<NoticiaFeed>> Function();


Future<List<Map<String, dynamic>>> buscarTabelaFeed(String tabela,{required String select,String? ordem,bool descendente=false,Map<String,Object> filtros=const{},int limite=60}) => buscarTabela(tabela,select:select,ordem:ordem,descendente:descendente,filtros:filtros,limite:limite);
String sFeed(Object? v)=>v==null?'':'$v';
const mesesFeed=['jan','fev','mar','abr','mai','jun','jul','ago','set','out','nov','dez'];
